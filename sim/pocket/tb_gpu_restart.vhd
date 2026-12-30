-- SPDX-License-Identifier: GPL-2.0-only
-- The polygon FSM samples done on the same rising edge as a new start.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_gpu_restart is
   generic (EXPECT_STALE : boolean := false);
end entity;

architecture test of tb_gpu_restart is
   signal clk, start, done : std_logic := '0';
   signal dividend, quotient : signed(44 downto 0) := (others => '0');
   signal divisor, remain : signed(10 downto 0) := (others => '0');

   -- This lane takes and returns a sign bit and an unsigned magnitude.
   function packed(n : integer) return signed is
      variable v : signed(44 downto 0) := to_signed(abs(n), 45);
   begin
      if n < 0 then v(44) := '1'; end if;
      return v;
   end function;
begin
   dut : entity work.gpu_lane_divider(packed)
      port map (clk => clk, start => start, done => done, busy => open,
                dividend => dividend, divisor => divisor, quotient => quotient, remainder => remain);

   process
      constant latency : positive := 48;
      variable stale : natural := 0;
      variable numerator, denominator : integer;
      variable valid : boolean;
   begin
      for gap in 1 to 52 loop
         for t in 0 to gap + latency + 2 loop
            start <= '0';
            if t = 0 or t = gap then
               start <= '1';
               if t = 0 then
                  numerator := -7654321;
                  denominator := 13;
               else
                  numerator := 1234567 + gap;
                  denominator := -19;
               end if;
               dividend <= packed(numerator);
               divisor <= to_signed(denominator, divisor'length);
            end if;
            wait for 1 ns;
            valid := (t = latency and gap > latency) or t = gap + latency;
            if valid then
               assert done = '1' and quotient = packed(numerator / denominator)
                  and remain = to_signed(numerator rem denominator, remain'length)
                  report "Missing or incorrect division at gap " & integer'image(gap) severity failure;
            elsif t = latency and (gap = latency - 1 or gap = latency) and done = '1' then
               report "Stale done at restart + " & integer'image(t - gap) &
                      " clocks, start-to-start gap " & integer'image(gap);
               stale := stale + 1;
            else
               assert done = '0' report "Unexpected done at gap " & integer'image(gap) severity failure;
            end if;
            clk <= '1'; wait for 1 ns;
            clk <= '0'; wait for 1 ns;
         end loop;
      end loop;
      assert (EXPECT_STALE and stale = 2) or (not EXPECT_STALE and stale = 0)
         report "Unexpected number of stale completions " & integer'image(stale) severity failure;
      report "PASS GPU divider restart, 52 start gaps, 56 valid completions, stale=" & integer'image(stale);
      wait;
   end process;
end architecture;
