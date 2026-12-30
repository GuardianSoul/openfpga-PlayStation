-- SPDX-License-Identifier: GPL-2.0-only
-- Change virtual pad routes and hotplug state during real SIO and card transactions.
-- Uses the timer model from tb_pocket_tap_sio and the shared tap_test package.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.tap_test.all;
entity tb_pocket_tap_card is
   generic (LAYOUT : positive range 1 to 6 := 1; EDGES_ONLY : boolean := false);
end entity;
architecture sim of tb_pocket_tap_card is
   signal clk, clk2, reset, irq, rd, wr, ss_idle, busy, mem_req : std_logic := '0';
   signal card_ack, card_ready, card_we, card_rd : std_logic := '0';
   signal card_din, card_dout : std_logic_vector(63 downto 0) := (others => '0');
   signal card_addr : std_logic_vector(19 downto 0);
   signal card_be, card_count : octet_t;
   signal write_beats, read_bursts : natural := 0;
   constant sector : natural := 16#181#;
   constant TAP_BITS : positive := 3;
   constant target : positive range 1 to 2 := LAYOUT mod 4;
   constant ds : boolean := LAYOUT > 4;
   constant opposite : natural := 7 - LAYOUT;
   signal front, hot3, hot4, churn, tune, open3, open4 : std_logic := '0';
   signal menu : std_logic_vector(2 downto 0) := (others=>'0');
   signal alt : std_logic_vector(2 downto 0) := "000";
   signal allow_read, allow_write, second, rd2, we2, slow : std_logic := '0';
   signal swaps, toggles, live_changes : natural := 0;
   signal task_phase : natural := 0;
   function byte(n : natural) return octet_t is
   begin return std_logic_vector(to_unsigned(n mod 256,8)); end function;
   function pattern(i : natural) return octet_t is
   begin
      case i mod 16 is
         when 0 to 3 => return byte(i mod 16 + 1);
         when 4 to 7 => return byte(i mod 16 - 4 + 16#81#);
         when 8 => return x"42";
         when 9 => return x"43";
         when 10 => return x"57";
         when 11 => return x"52";
         when others => return byte(i*53 + LAYOUT*37);
      end case;
   end function;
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
   pads(3) <= controller(words(3), hot3, analog);
   pads(4) <= controller(words(4), hot4, analog);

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
      mem1_request => mem_req, mem1_ack => card_ack, mem2_request => second, mem2_WE => we2, mem2_RD => rd2, mem2_ack => '0',
      mem1_DIN => card_din, mem1_ADDR => card_addr, mem1_BE => card_be,
      mem1_RD => card_rd, mem1_WE => card_we, mem1_BURSTCNT => card_count,
      mem_DOUT => card_dout, mem_DOUT_READY => card_ready,
      bus_addr => addr, bus_dataWrite => wdata, bus_read => rd, bus_write => wr,
      bus_writeMask => mask, bus_size => "00", bus_dataRead => rdata,
      SS_reset => reset, SS_DataWrite => (others=>'0'), SS_Adr => (others=>'0'),
      SS_wren => '0', SS_rden => '0', SS_idle => ss_idle, sio_busy => busy);


   -- All menu changes are synchronous after APF sampling. Cover all routes
   -- before a transaction ends, including the fully direct setting.
   mode <= alt when churn='1' else menu;
   analog <= '1' when mode(2)='1' else '0';
   hot3 <= not open3 when tune='0' else front;
   hot4 <= not open4 when tune='0' else not front;
   process(clk)
      variable tick : natural := 0;
      variable prev : std_logic_vector(2 downto 0) := "000";
      variable p : std_logic := '0';
   begin
      if rising_edge(clk) then
         tick := tick + 1;
         if tick mod 29 = 0 then
            case (tick / 29) mod 5 is
               when 0 => alt <= "000";
               when 1 => alt <= "110";
               when 2 => alt <= "001";
               when 3 => alt <= "010";
               when others => alt <= "101";
            end case;
         end if;
         if tick mod 37 = 0 then front <= not front; end if;
         if mode /= prev then
            swaps <= swaps+1;
            if mem_req='1' then live_changes <= live_changes+1; end if;
         end if;
         if hot3 /= p then toggles <= toggles+1; end if;
         p:=hot3; prev:=mode;
         assert second='0' and rd2='0' and we2='0' report "unexpected slot 2" severity failure;
         assert phys1='0' and phys2='0' report "unexpected physical selection" severity failure;
      end if;
   end process;

   -- Unrelated requests are fatal, even if the resulting byte would be FF.
   process
      type sector_t is array(0 to 15) of std_logic_vector(63 downto 0);
      variable store : sector_t := (others => (others => '0'));
   begin
      wait until rising_edge(clk2) and mem_req = '1';
      assert unsigned(card_addr(19 downto 7)) = sector and card_be=x"FF"
         report "wrong location or byte enables" severity failure;
      if card_we = '1' then
         assert allow_write='1' and card_rd='0' and card_count=x"01" and write_beats<16
            and unsigned(card_addr(6 downto 0))=8*write_beats
            report "unexpected card write phase " & integer'image(task_phase) severity failure;
         for j in 0 to 7 loop
            assert card_din(j*8+7 downto j*8)=pattern(8*write_beats+j)
               report "wrong data in physical beat " & integer'image(write_beats) severity failure;
         end loop;
         store(write_beats) := card_din;
         if slow='1' then
            for i in 1 to 248 loop
               wait until rising_edge(clk2);
               assert mem_req='1' and card_we='1' and card_din=store(write_beats) and
                  unsigned(card_addr)=128*sector+8*write_beats
                  report "unstable card data while memory busy" severity failure;
            end loop;
         end if;
         write_beats <= write_beats+1;
         card_ack <= '1'; wait until rising_edge(clk2); card_ack <= '0';
      else
         assert allow_read='1' and card_rd='1' and card_count=x"10"
            and unsigned(card_addr(6 downto 0))=0
            report "unexpected card fetch phase " & integer'image(task_phase) severity failure;
         read_bursts <= read_bursts + 1;
         card_ack <= '1'; wait until rising_edge(clk2); card_ack <= '0';
         for i in store'range loop
            for j in 1 to 7 loop wait until rising_edge(clk2); end loop;
            card_ready <= '1'; card_dout <= store(i);
            wait until rising_edge(clk2); card_ready <= '0';
         end loop;
      end if;
      wait until rising_edge(clk2) and mem_req = '0';
   end process;

   process
      variable count : integer := 0;
      variable ctrl : word_t;
      variable check, last, data : octet_t;
      variable changes, flips, interleaved : natural;
      constant high_byte : octet_t := byte(sector/256);
      constant low_byte : octet_t := byte(sector);
      constant expect_id : octet_t := byte(16#41# + 50*boolean'pos(ds));
      procedure ticks(n : natural := 1) is
      begin
         for i in 1 to n loop wait until rising_edge(clk); end loop;
         wait for 1 ns;
      end procedure;
      procedure write_reg(a : natural; payload : std_logic_vector(31 downto 0); lanes : std_logic_vector(3 downto 0)) is
      begin
         addr <= to_unsigned(a,4); wdata <= payload; mask <= lanes; wr <= '1'; ticks;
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
         menu <= std_logic_vector(to_unsigned(n,TAP_BITS));
      end procedure;
      procedure long_poll(num : positive; is_analog : boolean := false) is
         variable i : natural;
         variable axis : octet_t;
      begin
         select_port(num); send(x"01", x"FF"); send(x"42", x"80"); send(x"01", x"5A");
         for slot in 1 to 4 loop
            i := num+slot-1;
            axis := x"FF";
            if i <= 4 and (i /= 3 or hot3='1') and (i /= 4 or hot4='1') then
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
      procedure card_header(cmd, flags : octet_t) is
      begin
         select_port(1);
         allow_read <= '1'; tune <= '1'; churn <= '1';
         send(x"81",x"FF"); send(cmd,flags);
         send(x"01",x"5A"); send(x"81",x"5D");
         send(high_byte,x"00"); send(low_byte,high_byte);
      end procedure;
      procedure stable is
      begin
         churn <= '0'; tune <= '0'; ticks(4);
      end procedure;
      procedure absent_cards is
      begin
         for port_id in 1 to 2 loop
            for address in 16#81# to 16#84# loop
               if port_id=2 or address/=16#81# then
                  select_port(port_id);
                  churn <= '1'; tune <= '1';
                  send(byte(address),x"FF",'0');
                  send(x"52",x"FF",'0');
                  stable;
               end if;
            end loop;
         end loop;
      end procedure;
      procedure begin_long is
      begin
         select_port(target);
         send(x"01",x"FF"); send(x"42",x"80"); send(x"01",x"5A");
      end procedure;
   begin
      assert target=1 or target=2 severity failure;
      reset <= '1'; p2 <= '1'; change_mode(LAYOUT);
      ticks(8); reset <= '0'; ticks(5); configure;
      if EDGES_ONLY then
         -- Both extra pads are explicitly addressed and then unplugged.
         -- Retain DTR and TX enable when changing port, so the one-cycle
         -- port gap in joypad_card1 is the only break in the pad selection.
         for player in 3 to 4 loop
            change_mode(LAYOUT); open3 <= '0'; open4 <= '0';
            select_port(target);
            send(byte(player+1-target),x"FF");
            change_mode(opposite);
            if player=3 then open3 <= '1'; else open4 <= '1'; end if;
            send(x"42",expect_id); send(x"81",x"5A");
            send(x"57",words(player)(7 downto 0));
            if target=1 then
               ctrl:=x"3003"; write_reg(8,ctrl & x"0000","1100");
               send(x"81",x"FF",'0'); send(x"52",x"FF",'0');
            end if;
            ctrl:=x"1003"; write_reg(8,ctrl & x"0000","1100");
            send(x"81",x"FF"); send(x"52",x"08");
            send(x"03",x"5A"); send(x"04",x"5D");
            deselect;
         end loop;
         assert read_bursts=0 and write_beats=0 severity failure;
         report "PASS manually addressed P3 and P4, unplug, mode change and direct port switch";
         change_mode(LAYOUT); open3 <= '0'; open4 <= '0';
         card_header(x"52",x"08");
         -- Read 5C before its long /ACK. Switch to port 2 while the card
         -- delay is active. No stale interrupt is allowed on either port.
         send(x"81",x"5C",'0');
         assert read_bursts=1 and write_beats=0 severity failure;
         ctrl:=x"3003"; write_reg(8,ctrl & x"0000","1100");
         send(x"81",x"FF",'0'); send(x"52",x"FF",'0');
         stable; deselect; ticks(33000);
         assert irq='0' and ss_idle='1' and busy='0' severity failure;
         allow_read <= '0';
         select_port(1); send(x"81",x"FF"); send(x"52",x"08"); deselect;
         assert read_bursts=1 and write_beats=0 and mem_req='0' severity failure;
         report "PASS edge layout " & integer'image(LAYOUT) & " bytes " & integer'image(count) &
            ", canceled card read during long ACK and recovered slot A";
         std.env.finish;
      end if;
      -- Prime a full poll. Stop abruptly after shifting a 42 command, while
      -- the analog tap may still be filling its 4 individual reply blocks.
      task_phase <= 1;
      direct_pad(target,ds,x"01");
      select_port(target); send(x"01",x"FF");
      write_reg(0, x"00000042","0001");
      for t in 1 to 1900 loop
         addr <= x"4"; rd <= '1'; ticks;
         exit when rdata(1)='1';
      end loop;
      rd <= '0';
      assert rdata(1)='1' and irq='0' report "expected pending ACK" severity failure;
      -- Reset only the SIO. Keep peripheral power, change inputs and topology.
      change_mode(opposite); open3 <= '1'; open4 <= '1';
      configure;
      assert irq='0' severity failure;
      select_port(1); send(x"81",x"FF"); send(x"52",x"08"); send(x"00",x"5A");
      deselect;
      assert read_bursts=0 and write_beats=0 severity failure;
      report "PASS interrupted poll, reset before ACK and partial card command";

      -- Restore the requested topology. Interleave an invisible-card probe,
      -- illegal command, partial full poll and an extra 81 inside a pad slot.
      task_phase <= 2;
      change_mode(LAYOUT); open3 <= '0'; open4 <= '0';
      absent_cards;
      direct_pad(target,ds,x"01");
      begin_long;
      tune <= '1'; churn <= '1';
      send(x"42",expect_id); send(x"81",x"5A");
      send(x"57",words(target)(7 downto 0));
      stable;
      -- Abort by releasing ATT without completing this slot. Keep the next
      -- full poll queued across a sector write with menu and hotplug churn.
      task_phase <= 3;
      changes:=swaps; flips:=toggles; interleaved:=live_changes;
      slow <= '1';
      card_header(x"57",x"08");
      check:=high_byte xor low_byte; last:=low_byte;
      for i in 0 to 127 loop
         data:=pattern(i); send(data,last); last:=data; check:=check xor data;
      end loop;
      assert write_beats=0 and read_bursts=1 severity failure;
      allow_read <= '0'; allow_write <= '1';
      send(check,last);
      assert write_beats>0 and write_beats<16 report "missing delayed backend overlap" severity failure;
      stable;
      if target=1 then
         -- Finish the command normally with a delayed backend.
         send(x"00",x"5C"); send(x"00",x"5D"); send(x"00",x"47",'0');
      else
         -- After accepting the checksum, the card must finish the save even
         -- if the host immediately addresses a controller on the other port.
         deselect;
         assert mem_req='1' or write_beats<16 severity failure;
      end if;
      open3 <= '1'; open4 <= '1';
      long_poll(target,ds);
      assert write_beats=16 and read_bursts=1 and mem_req='0' severity failure;
      assert swaps>changes+1000 and toggles>flips+1000 and live_changes>interleaved severity failure;
      allow_write <= '0'; slow<='0';
      report "PASS 16 checked 64-bit save writes, delayed ACK, preserved full poll and hot-unplug";

      -- Abandon a different write before checksum. Leave a new mode selected
      -- after ATT drops. No physical store is permitted.
      task_phase <= 4;
      open3 <= '0'; open4 <= '0';
      card_header(x"57",x"00"); last:=low_byte;
      for i in 0 to 22 loop
         data:=not pattern(i); send(data,last); last:=data;
      end loop;
      change_mode(opposite); stable; deselect;
      allow_read <= '0';
      assert write_beats=16 and read_bursts=2 severity failure;
      -- Abort a pending controller start during serial transmission.
      select_port(opposite mod 4);
      write_reg(0,x"00000001","0001"); ticks(577);
      change_mode(LAYOUT); tune <= '1'; configure; stable;
      report "PASS canceled write and half-sent controller address";

      -- Reload the same sector, checking all 128 bytes and the card checksum.
      -- Exercise the long card ACK with route and presence changes.
      task_phase <= 5;
      card_header(x"52",x"00");
      send(x"01",x"5C",'1',33000); send(x"81",x"5D");
      send(x"02",high_byte); send(x"82",low_byte);
      for i in 0 to 127 loop send(pattern(127-i),pattern(i)); end loop;
      send(x"81",check); send(x"01",x"47",'0');
      allow_read <= '0'; stable; deselect;
      assert write_beats=16 and read_bursts=3 and mem_req='0' severity failure;
      -- Verify the post-selection route and all plugged controllers.
      direct_pad(target,ds,x"01"); long_poll(target,ds); deselect;
      report "PASS layout " & integer'image(LAYOUT) & " bytes " & integer'image(count) &
         " mode changes " & integer'image(swaps) & " hotplug edges " & integer'image(toggles) &
         " changes during memory request " & integer'image(live_changes);
      std.env.finish;
   end process;
end architecture;
