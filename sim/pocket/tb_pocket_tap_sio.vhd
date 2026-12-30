-- SPDX-License-Identifier: GPL-2.0-only
-- Behavioral substitute for the signed, enabled multiply/accumulate timers
-- in project/psx_gpu_work_dsp.sv. The SIO and card use the actual release RTL.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity psx_dsp_mac2 is
   generic (W : integer := 27);
   port (clk, ena, keep : in std_logic; a0, b0, a1, b1 : in std_logic_vector(17 downto 0);
         value : out std_logic_vector(W-1 downto 0));
end entity;
architecture model of psx_dsp_mac2 is
   signal acc : signed(W-1 downto 0) := (others => '0');
begin
   process (clk)
      variable t : signed(35 downto 0);
   begin
      if rising_edge(clk) and ena = '1' then
         t := signed(a0) * signed(b0) + signed(a1) * signed(b1);
         if keep = '1' then acc <= acc + t(W-1 downto 0);
         else acc <= t(W-1 downto 0); end if;
      end if;
   end process;
   value <= std_logic_vector(acc);
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.tap_test.all;
entity tb_pocket_tap_sio is
   generic (TAP_BITS : positive range 2 to 3 := 2; CARD_ONLY : boolean := false);
end entity;
architecture sim of tb_pocket_tap_sio is
   signal clk, clk2, reset, irq, rd, wr, ss_idle, busy, mem_req : std_logic := '0';
   signal card_ack, card_ready, card_we, card_rd : std_logic := '0';
   signal card_din, card_dout : std_logic_vector(63 downto 0) := (others => '0');
   signal card_addr : std_logic_vector(19 downto 0);
   signal card_be, card_count : octet_t;
   signal write_beats, read_bursts : natural := 0;
   constant sector : natural := 16#123#;
   signal addr : unsigned(3 downto 0) := (others => '0');
   signal mask : std_logic_vector(3 downto 0) := "0000";
   signal wdata, rdata : std_logic_vector(31 downto 0) := (others => '0');
   signal mode : std_logic_vector(TAP_BITS-1 downto 0) := (others => '0');
   constant words : words_t := (x"FDEF", x"FEDF", x"F7BF", x"FB7F");
   signal pads : joypads_t;
   signal snac1, snac2, mc_only, phys1, phys2 : std_logic := '0';
   signal analog, p2 : std_logic := '0';
begin
   clk <= not clk after 10 ns;
   clk2 <= not clk2 after 5 ns;
   pads(1) <= controller(words(1), '1', analog);
   pads(2) <= controller(words(2), p2, analog);
   pads(3) <= controller(words(3), '1');
   pads(4) <= controller(words(4), '1');

   dut : entity work.joypad port map (
      clk1x => clk, clk2x => clk2, clk2xIndex => clk, ce => '1', reset => reset, isPal => '0',
      DSAltSwitchMode => '0', joypad1 => pads(1), joypad2 => pads(2), joypad3 => pads(3), joypad4 => pads(4),
      dock_tap => mode, neGconRumble => '0', memcard1_available => '1', memcard2_available => '0',
      irqRequest => irq, MouseEvent => '0', MouseLeft => '0', MouseRight => '0',
      MouseX => (others=>'0'), MouseY => (others=>'0'), Gun1X => (others=>'0'), Gun2X => (others=>'0'),
      Gun1Y_scanlines => (others=>'0'), Gun2Y_scanlines => (others=>'0'),
      Gun1AimOffscreen => '0', Gun2AimOffscreen => '0', snacPort1_in => snac1, snacPort2_in => snac2,
      selectedPort1Snac => phys1, selectedPort2Snac => phys2,
      actionNextSnac => '0', receiveValidSnac => '0', ackSnac => '0', snacMC => mc_only, receiveBufferSnac => x"00",
      mem1_request => mem_req, mem1_ack => card_ack, mem2_ack => '0',
      mem1_DIN => card_din, mem1_ADDR => card_addr, mem1_BE => card_be,
      mem1_RD => card_rd, mem1_WE => card_we, mem1_BURSTCNT => card_count,
      mem_DOUT => card_dout, mem_DOUT_READY => card_ready,
      bus_addr => addr, bus_dataWrite => wdata, bus_read => rd, bus_write => wr,
      bus_writeMask => mask, bus_size => "00", bus_dataRead => rdata,
      SS_reset => reset, SS_DataWrite => (others=>'0'), SS_Adr => (others=>'0'),
      SS_wren => '0', SS_rden => '0', SS_idle => ss_idle, sio_busy => busy);

   -- One in-memory sector on the unmodified card backend. Check every
   -- bus address and byte enable. Nothing is backed by a file or SD card.
   process
      type sector_t is array(0 to 15) of std_logic_vector(63 downto 0);
      variable store : sector_t := (others => (others => '0'));
   begin
      wait until rising_edge(clk2) and mem_req = '1';
      assert unsigned(card_addr(19 downto 7)) = sector and card_be = x"FF"
         report "unexpected card location" severity failure;
      card_ack <= '1';
      if card_we = '1' then
         assert card_rd = '0' and card_count = x"01" and write_beats < 16
            and unsigned(card_addr(6 downto 0)) = 8 * write_beats severity failure;
         store(write_beats) := card_din; write_beats <= write_beats + 1;
         wait until rising_edge(clk2); card_ack <= '0';
      else
         assert card_rd = '1' and card_count = x"10" and unsigned(card_addr(6 downto 0)) = 0 severity failure;
         read_bursts <= read_bursts + 1;
         wait until rising_edge(clk2); card_ack <= '0';
         for i in store'range loop
            card_ready <= '1'; card_dout <= store(i);
            wait until rising_edge(clk2);
         end loop;
         card_ready <= '0';
      end if;
      wait until rising_edge(clk2) and mem_req = '0';
   end process;

   process
      variable count : integer := 0;
      variable ctrl : word_t;
      procedure ticks(n : natural := 1) is
      begin
         for i in 1 to n loop wait until rising_edge(clk); end loop;
         wait for 1 ns;
      end procedure;
      procedure write_reg(a : natural; data : std_logic_vector(31 downto 0); lanes : std_logic_vector(3 downto 0)) is
      begin
         addr <= to_unsigned(a,4); wdata <= data; mask <= lanes; wr <= '1'; ticks;
         wr <= '0'; ticks;
      end procedure;
      procedure configure is
      begin
         write_reg(8, x"00400000", "1100"); -- reset SIO, leaving peripherals powered
         write_reg(8, x"0000000D", "0011"); -- 8-bit
         write_reg(12, x"00880000", "1100");
      end procedure;
      procedure deselect is
      begin
         write_reg(8, x"00100000", "1100"); ticks(5);
         assert ss_idle = '1' and busy = '0' report "selection left SIO busy" severity failure;
      end procedure;
      procedure select_port(num : positive) is
      begin
         deselect;
         if num = 1 then ctrl := x"1003"; else ctrl := x"3003"; end if;
         write_reg(8, ctrl & x"0000", "1100"); ticks(5);
      end procedure;
      procedure send(a, expected : octet_t; reply_ack : std_logic := '1'; delay : natural := 2300) is
      begin
         count := count + 1;
         write_reg(0, x"000000" & a, "0001");
         ticks(delay); -- receive tail and /ACK delay, 0x88 baud divider
         addr <= x"4"; rd <= '1'; ticks;
         assert rdata(1) = '1' report "RX timeout at " & integer'image(count) severity failure;
         assert irq = reply_ack and rdata(9) = reply_ack
            report "wrong IRQ on byte " & integer'image(count) & " TX " & to_hstring(a) severity failure;
         addr <= x"0"; ticks; rd <= '0';
         assert rdata(7 downto 0) = expected report "wrong data on byte " & integer'image(count) &
            " TX " & to_hstring(a) & " RX " & to_hstring(rdata(7 downto 0)) &
            " expected " & to_hstring(expected) severity failure;
         write_reg(8, (ctrl or x"0010") & x"0000", "1100");
         assert irq = '0' report "IRQ clear" severity failure;
      end procedure;
      procedure direct_pad(num : positive; is_analog : boolean := false; request : octet_t := x"00") is
      begin
         select_port(num); send(x"01", x"FF");
         if is_analog then send(x"42", x"73"); else send(x"42", x"41"); end if;
         send(request, x"5A"); send(x"00", words(num)(7 downto 0));
         if is_analog then
            send(x"00", words(num)(15 downto 8));
            for j in 1 to 3 loop send(x"00", x"80"); end loop;
            send(x"00", x"80", '0');
         else send(x"00", words(num)(15 downto 8), '0'); end if;
      end procedure;
      procedure change_mode(n : natural) is
      begin
         mode <= std_logic_vector(to_unsigned(n,TAP_BITS));
      end procedure;
      procedure long_poll(num : positive; is_analog : boolean := false) is
         variable i : natural;
         variable axis : octet_t;
      begin
         select_port(num); send(x"01", x"FF"); send(x"42", x"80"); send(x"01", x"5A");
         for slot in 1 to 4 loop
            i := num+slot-1;
            axis := x"FF";
            if i <= 4 then
               if is_analog then
                  send(x"42", x"73"); axis := x"80";
               else send(x"42", x"41"); end if;
               send(x"00", x"5A"); send(x"00", words(i)(7 downto 0));
               send(x"00", words(i)(15 downto 8));
            else
               send(x"42", x"FF"); for j in 1 to 3 loop send(x"00", x"FF"); end loop;
            end if;
            -- 81 inside a block must not be claimed by the memory card.
            send(x"81", axis); send(x"00", axis); send(x"00", axis);
            if slot = 4 then send(x"00", axis, '0'); else send(x"00", axis); end if;
         end loop;
      end procedure;
      procedure card_roundtrip is
         constant high_byte : octet_t := std_logic_vector(to_unsigned(sector/256,8));
         constant low_byte : octet_t := std_logic_vector(to_unsigned(sector mod 256,8));
         variable check, last, data : octet_t;
         function pattern(i : natural) return octet_t is
         begin
            if i = 1 then return x"01"; end if;
            return std_logic_vector(to_unsigned((i*37+129) mod 256,8));
         end function;
      begin
         -- Put a pending 35-byte read on port 1. An 81 in the data
         -- (or a 01 inside the sector) must never change its routing.
         if TAP_BITS = 3 then
            change_mode(5); analog <= '1'; direct_pad(1,true,x"01");
         else
            change_mode(1); direct_pad(1,false,x"01");
         end if;
         select_port(1); send(x"81",x"FF"); send(x"57",x"08");
         send(x"00",x"5A"); send(x"00",x"5D"); send(high_byte,x"00"); send(low_byte,high_byte);
         check := high_byte xor low_byte;
         last := low_byte;
         for i in 0 to 127 loop
            data := pattern(i);
            send(data,last);
            last := data; check := check xor data;
         end loop;
         send(check,last); send(x"00",x"5C"); send(x"00",x"5D"); send(x"00",x"47",'0');
         assert write_beats=16 and read_bursts=1 report "incorrect card write bursts" severity failure;
         long_poll(1,TAP_BITS=3);
         select_port(1); send(x"81",x"FF"); send(x"52",x"00");
         send(x"00",x"5A"); send(x"00",x"5D"); send(high_byte,x"00"); send(low_byte,high_byte);
         send(x"00",x"5C",'1',33000); send(x"00",x"5D");
         send(x"00",high_byte); send(x"00",low_byte);
         for i in 0 to 127 loop send(x"00",pattern(i)); end loop;
         send(x"00",check); send(x"00",x"47",'0');
         long_poll(1,TAP_BITS=3);
         assert write_beats=16 and read_bursts=2 report "incorrect card read bursts" severity failure;
         deselect;
         report "PASS slot A readback, 128 bytes with checksum and interleaved tap polls";
      end procedure;
   begin
      reset <= '1'; ticks(8); reset <= '0'; ticks(5); configure;
      if not CARD_ONLY then
         direct_pad(1); select_port(2); send(x"01", x"FF", '0');
         p2 <= '1'; direct_pad(2);
         analog <= '1'; direct_pad(1,true); direct_pad(2,true);
         analog <= '0'; change_mode(1);
         for i in 1 to 2 loop
            select_port(1); send(std_logic_vector(to_unsigned(i,8)), x"FF"); send(x"43", x"41", '0');
         end loop;
         direct_pad(1,false,x"01");
         select_port(2); send(x"01", x"FF", '0');
         -- Stock slot A survives. No B/C/D aliases, even while full mode is queued.
         select_port(1); send(x"81", x"FF"); send(x"52", x"08"); send(x"00", x"5A"); send(x"00", x"5D");
         for i in 130 to 132 loop select_port(1); send(std_logic_vector(to_unsigned(i,8)), x"FF", '0'); end loop;
         configure; long_poll(1);
         change_mode(2); direct_pad(1); direct_pad(2,false,x"01"); long_poll(2);
         select_port(2); send(x"81", x"FF", '0');
         -- A SNAC on port 1 leaves the port 2 tap live and selects
         -- the physical port only when addressed.
         snac1 <= '1'; deselect; select_port(1);
         assert phys1 = '1' and phys2 = '0' report "SNAC P1 select" severity failure;
         long_poll(2);  -- opposite SNAC does not reset the queued poll
         snac1 <= '0'; snac2 <= '1'; change_mode(1); deselect; select_port(2);
         assert phys2 = '1' and phys1 = '0' report "SNAC P2 select" severity failure;
         direct_pad(1,false,x"01"); long_poll(1);
         -- The physical-card-only setting routes controller reads to the tap.
         snac2 <= '0'; mc_only <= '1'; deselect; long_poll(1);
         assert phys1 = '0' and phys2 = '0' report "physical card stolen pad" severity failure;
         select_port(1); write_reg(0, x"00000081", "0001"); ticks(4);
         assert phys1 = '1' report "physical card missing" severity failure;
         if TAP_BITS = 3 then
            mc_only <= '0'; analog <= '1'; change_mode(5);
            direct_pad(1,true,x"01"); long_poll(1,true);
            select_port(2); send(x"01", x"FF", '0');
            select_port(1); send(x"81", x"FF"); send(x"52", x"08"); send(x"00", x"5A"); send(x"00", x"5D");
            long_poll(1,true);
            change_mode(6); direct_pad(1,true); direct_pad(2,true,x"01"); long_poll(2,true);
            change_mode(1); analog <= '0'; direct_pad(1,false,x"01"); long_poll(1);
         end if;
         reset <= '1'; mc_only <= '0'; change_mode(0); ticks(8); reset <= '0'; ticks(5); configure;
         direct_pad(1); direct_pad(2); deselect;
      end if;
      p2 <= '1'; card_roundtrip;
      assert mem_req = '0' severity failure;
      report "PASS SIO, " & integer'image(count) & " RX bytes and ACK interrupts";
      std.env.finish;
   end process;
end architecture;
