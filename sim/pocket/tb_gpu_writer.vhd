-- SPDX-License-Identifier: GPL-2.0-only
-- run_gpu_writer.py inserts the release process and its state declarations.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_gpu_writer is end entity;

architecture test of tb_gpu_writer is
   signal clk2x, reset, ce, pipeline_busy, pixelWrite : std_logic := '0';
   signal pipeline_pixelWrite, GPUSTAT_DrawPixelsMask : std_logic := '0';
   signal pixelColor : std_logic_vector(15 downto 0) := x"0000";
   signal pixelAddr : unsigned(19 downto 0) := (others => '0');
   -- Pocket routes GP0(02h) through the pending-fill port.
   constant vramFill_pixelWrite : std_logic := '0';
   constant vramFill_pixelAddr : unsigned(19 downto 0) := (others => '0');
   constant vramFill_pixelColor : std_logic_vector(15 downto 0) := x"0000";
   -- writer declarations
begin
   -- writer process

   process
      procedure tick(wr : std_logic := '0') is
      begin
         wait for 5 ns;
         clk2x <= '1';
         wait for 5 ns;
         clk2x <= '0';
         assert fifoOut_Wr = wr report "unexpected write enable" severity failure;
      end procedure;

      procedure send(addr, color : natural; wr : std_logic := '0') is
      begin
         pixelWrite <= '1';
         pixelAddr <= to_unsigned(addr, 20);
         pixelColor <= std_logic_vector(to_unsigned(color, 16));
         tick(wr);
         pixelWrite <= '0';
      end procedure;

      procedure packet(header : std_logic_vector(5 downto 0); addr : natural;
                       color : std_logic_vector(63 downto 0)) is
      begin
         assert fifoOut_Din(86 downto 81) = header and
                unsigned(fifoOut_Din(80 downto 64)) = addr / 8
            report "wrong source, mask, strobes or address" severity failure;
         for i in 0 to 3 loop
            if header(i) = '1' then
               assert fifoOut_Din(16*i+15 downto 16*i) = color(16*i+15 downto 16*i)
                  report "wrong enabled pixel" severity failure;
            end if;
         end loop;
      end procedure;

      variable count : natural := 0;
   begin
      reset <= '1';
      tick;
      reset <= '0';
      ce <= '1';
      pipeline_busy <= '1';
      -- Merge into an existing word, force the previous word out with
      -- a different address, stall with one clock left, then expire.
      send(16#110#, 16#aaaa#);
      send(16#114#, 16#bbbb#);
      send(16#110#, 16#1234#);
      send(16#118#, 16#cccc#, '1');
      packet("000101", 16#110#, x"0000bbbb00001234");
      for n in 1 to 14 loop tick; end loop;
      ce <= '0';
      for n in 1 to 16 loop tick; end loop;
      ce <= '1';
      tick('1');
      packet("000001", 16#118#, x"000000000000cccc");
      tick;
      report "PASS normal merging, replacement, CE stall and expiry";

      for remaining in 1 to 15 loop
         for lane in 0 to 3 loop
            for enable in std_logic range '0' to '1' loop
               for busy in std_logic range '0' to '1' loop
                  for hold in 1 to 2 loop
                     pipeline_busy <= '1';
                     pipeline_pixelWrite <= '1';
                     GPUSTAT_DrawPixelsMask <= '0';
                     send(16#168e8# + 2 * lane, 16#0ffb#);
                     for n in 1 to 15-remaining loop tick; end loop;
                     assert pixel64filled = '1' and pixel64timeout = remaining
                        report "did not interrupt a live timer" severity failure;
                     reset <= '1';
                     ce <= enable;
                     for n in 1 to hold loop tick; end loop;
                     reset <= '0';
                     pipeline_busy <= busy;
                     for n in 1 to 3 loop tick; end loop;
                     ce <= '1';
                     for n in 1 to 16 loop tick; end loop;
                     assert pixel64filled = '0' and pixel64timeout = 0 severity failure;
                     -- A new partial word may retire exactly once. A stale
                     -- payload in disabled lanes is immaterial.
                     pipeline_pixelWrite <= '0';
                     GPUSTAT_DrawPixelsMask <= '1';
                     send(16#2046#, 16#ca5e#);
                     pipeline_busy <= '0';
                     tick('1');
                     packet("101000", 16#2046#, x"ca5e000000000000");
                     tick;
                     count := count + 1;
                  end loop;
               end loop;
            end loop;
         end loop;
      end loop;
      assert count = 480 severity failure;
      report "PASS " & integer'image(count) & " interrupted timers and new writes";
      finish;
   end process;
end architecture;
