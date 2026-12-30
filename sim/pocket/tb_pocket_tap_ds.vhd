-- SPDX-License-Identifier: GPL-2.0-only
-- Functional byte interface. Use shortened inter-byte gaps except for the
-- four controllers' ROM lookups, which run in the real clk1x domain.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.tap_test.all;
use work.pJoypad.all;

entity tb_pocket_tap_ds is
   generic (TRACE : string := ""; BUTTONS : string := ""; TAP_PORT : positive range 1 to 2 := 1);
end entity;
architecture sim of tb_pocket_tap_ds is
   signal clk, reset, selected, actionNext, snac1, snac2 : std_logic := '0';
   signal ce, idle : std_logic := '1';
   signal active, direct, valid, ack : std_logic;
   signal tx, rx : octet_t := x"00";
   signal pads : joypads_t := (others => controller(x"FFFF", '1','1'));
   signal mode : std_logic_vector(2 downto 0) := "101";
   signal portNr : integer range 0 to 1 := 0;
   type sticks_t is array (1 to 4) of std_logic_vector(31 downto 0);
   function pad(word : word_t; plug : std_logic; axes : std_logic_vector(31 downto 0)) return joypad_t is
      variable p : joypad_t := controller(word,plug,'1');
   begin
      p.Analog1X := signed(axes( 7 downto  0) xor x"80");
      p.Analog1Y := signed(axes(15 downto  8) xor x"80");
      p.Analog2X := signed(axes(23 downto 16) xor x"80");
      p.Analog2Y := signed(axes(31 downto 24) xor x"80");
      return p;
   end function;
begin
   clk <= not clk after 5 ns;
   dut : entity work.joypad_pocket_tap_ds port map (
       clk,ce,reset,mode,snac1,snac2,pads(1),pads(2),pads(3),pads(4),
       portNr,selected,actionNext,actionNext,idle,tx,direct,active,valid,ack,rx);

   process
      variable count, frame, errors, selections, pos : natural := 0;
      variable data : words_t := (x"FDEF", x"FEDF", x"F7BF", x"FB7F");
      variable axes : sticks_t := (others => x"80808080");
      variable connected : std_logic_vector(3 downto 0) := x"F";
      file stream, controls : text;
      variable ln : line;
      variable first, port_num, want_ack : integer;
      variable vin, vout : octet_t;
      procedure tick(n : natural := 1) is
      begin
         for i in 1 to n loop wait until rising_edge(clk); end loop;
         wait for 1 ns;
      end procedure;
      procedure select_port(num : integer; expect_direct : std_logic := '0') is
      begin
         selected <= '0'; tick(2);
         assert valid = '0' and active = '0' and direct = '0' severity failure;
         portNr <= num-1; selected <= '1'; tick(2);
         assert direct = expect_direct report "incorrect routing" severity failure;
         selections := selections + 1; pos := 0;
      end procedure;
      procedure exchange(a, expected : octet_t; reply_ack : std_logic := '1') is
         variable got : octet_t;
      begin
         count := count+1;
         tx <= a;
         -- Data must be stable for the ROM. Launch the complete queued
         -- polling job between bytes two and four.
         if pos=1 then tick(14);
         elsif pos=2 or pos=3 then tick(135);
         else tick(5); end if;
         if count mod 29=0 then ce <= '0'; actionNext <= '1'; tick;
            assert valid = '0' and ack = '0' and rx=x"00" severity failure;
            ce <= '1';
         end if;
         actionNext <= '1'; tick;
         got := rx; if valid = '0' then got := x"FF"; end if;
         if got /= expected or ack /= reply_ack then
            errors := errors + 1;
            if errors <= 16 then
               report "frame " & integer'image(frame) & " byte " & integer'image(count) & " pos " &
               integer'image(pos) & " TX " & to_hstring(a) & " RX " & to_hstring(got) & " ACK " &
               std_logic'image(ack) & " expected " & to_hstring(expected) & " " & std_logic'image(reply_ack)
               severity warning;
            end if;
         end if;
         assert direct = '0' severity failure;
         if valid = '1' then assert active = '1' severity failure;
         else assert rx = x"00" and ack = '0' severity failure; end if;
         actionNext <= '0'; tick;
         assert valid = '0' and ack = '0' and rx=x"00" report "output held too long" severity failure;
         pos := pos+1;
      end procedure;
      procedure direct_read(p,slot : positive; word : word_t; req : octet_t := x"00") is
      begin
         select_port(p);
         exchange(std_logic_vector(to_unsigned(slot,8)),x"FF"); exchange(x"42",x"73");
         exchange(req,x"5A"); exchange(x"00",word(7 downto 0)); exchange(x"00",word(15 downto 8));
         for i in 1 to 3 loop exchange(x"00",x"80"); end loop;
         exchange(x"00",x"80",'0');
      end procedure;
      procedure full_read(p : positive; req : octet_t := x"01"; rejected_slot : natural := 0;
                          config_slot : natural := 0; padding : octet_t := x"42") is
         variable i : positive;
      begin
         select_port(p); exchange(x"01",x"FF"); exchange(x"42",x"80"); exchange(req,x"5A");
         for s in 1 to 4 loop
            i := p+s-1;
            if i>4 or connected(i-1)='0' then
               exchange(padding,x"FF"); for j in 2 to 7 loop exchange(x"00",x"FF"); end loop;
               if s=4 then exchange(x"00",x"FF",'0'); else exchange(x"00",x"FF"); end if;
            else
               if s = rejected_slot then exchange(x"00",x"73");
               elsif s = config_slot then exchange(x"43",x"73");
               else exchange(x"42",x"73"); end if;
               exchange(x"00",x"5A");
               if s = config_slot then exchange(x"01",data(i)(7 downto 0));
               else exchange(x"00",data(i)(7 downto 0)); end if;
               exchange(x"00",data(i)(15 downto 8));
               for j in 1 to 3 loop exchange(x"00",x"80"); end loop;
               if s=4 then exchange(x"00",x"80",'0'); else exchange(x"00",x"80"); end if;
            end if;
         end loop;
      end procedure;
      procedure reconnect is
         variable player : positive;
      begin
         for p in 1 to 2 loop
            mode <= std_logic_vector(to_unsigned(4+p,3));
            -- Once ACK stops, extra bytes must not arm a full poll or
            -- restart a manual selection, even after an invalid command.
            select_port(p); exchange(x"01",x"FF"); exchange(x"00",x"73",'0');
            exchange(x"01",x"FF",'0'); exchange(x"42",x"FF",'0');
            direct_read(p,1,data(p));
            exchange(x"01",x"FF",'0'); exchange(x"42",x"FF",'0');
            for s in 1 to 5-p loop
               player := p+s-1;
               direct_read(p,1,data(p),x"01");
               -- Queue a 43 command, unplug, insert a different pad.
               full_read(p,x"01",0,s);
               selected <= '0'; tick;
               pads(player) <= pad(data(player),'0',axes(player)); tick(3);
               pads(player) <= pad(data(player),'1',axes(player)); tick(3);
               full_read(p,x"00");
               direct_read(p,s,data(player));
               if s>1 then
                  -- Software sometimes sends zeroes to the empty slots.
                  selected <= '0'; connected(player-1) := '0';
                  pads(player) <= pad(data(player),'0',axes(player)); tick(3);
                  direct_read(p,1,data(p),x"01");
                  full_read(p,x"01",0,0,x"00");
                  selected <= '0'; connected(player-1) := '1';
                  pads(player) <= pad(data(player),'1',axes(player)); tick(3);
                  full_read(p,x"00");
               end if;
            end loop;
         end loop;
         mode <= "101";
      end procedure;
      procedure rejected_config is
         variable cfg : positive;
      begin
         -- All four real controllers receive a command concurrently.
         -- A rejection at any slot must prevent every following payload.
         for bad in 1 to 4 loop
            if bad=1 then cfg:=4; else cfg:=1; end if;
            mode <= "000"; select_port(1,'1'); mode <= "101";
            direct_read(1,1,data(1),x"01");
            full_read(1,x"01",bad,cfg);
            select_port(1); exchange(x"01",x"FF"); exchange(x"42",x"80");
            exchange(x"00",x"5A"); exchange(x"42",x"73",'0');
            direct_read(1,cfg,data(cfg));
         end loop;
         mode <= "000"; select_port(1,'1'); mode <= "101";
         -- The ID was already shifted out before classification of the bad command.
         select_port(1); exchange(x"01",x"FF"); exchange(x"00",x"73",'0');
      end procedure;
      -- Program and re-read every pad's private six-byte vibration map.
      -- 44 changes only the even slots to locked digital mode.
      procedure private_configs is
         function map_byte(slot, offset : natural) return octet_t is
         begin return std_logic_vector(to_unsigned(16*slot+offset,8)); end function;
         procedure start(s : positive; cmd, id : octet_t) is
         begin
            select_port(1); exchange(std_logic_vector(to_unsigned(s,8)),x"FF");
            exchange(cmd,id); exchange(x"00",x"5A");
         end procedure;
         procedure zeros(n : positive) is
         begin
            for i in 1 to n-1 loop exchange(x"00",x"00"); end loop;
            exchange(x"00",x"00",'0');
         end procedure;
      begin
         for s in 1 to 4 loop
            start(s,x"43",x"73"); exchange(x"01",data(s)(7 downto 0)); exchange(x"00",data(s)(15 downto 8));
            for j in 1 to 3 loop exchange(x"00",x"80"); end loop;
            exchange(x"00",x"80",'0');
            start(s,x"4D",x"F3");
            for i in 0 to 4 loop exchange(map_byte(s,i),x"FF"); end loop;
            exchange(map_byte(s,5),x"FF",'0');
         end loop;
         for s in 1 to 4 loop
            start(s,x"4D",x"F3");
            for i in 0 to 4 loop exchange(map_byte(s,i),map_byte(s,i)); end loop;
            exchange(map_byte(s,5),map_byte(s,5),'0');
            if s mod 2 = 0 then
               start(s,x"44",x"F3"); exchange(x"00",x"00"); exchange(x"03",x"00"); zeros(4);
            end if;
            start(s,x"43",x"F3"); zeros(6);
         end loop;
         for s in 1 to 4 loop
            if s mod 2 = 0 then
               start(s,x"42",x"41");
               exchange(x"00",data(s)(7 downto 0)); exchange(x"00",data(s)(15 downto 8),'0');
            else
               direct_read(1,s,data(s));
            end if;
         end loop;

         -- B leaves while locked digital, C while in configuration mode.
         -- A and D keep their old configuration, including D's analog lock.
         start(3,x"43",x"73"); exchange(x"01",data(3)(7 downto 0)); exchange(x"00",data(3)(15 downto 8));
         for i in 1 to 3 loop exchange(x"00",x"80"); end loop;
         exchange(x"00",x"80",'0');
         selected <= '0'; tick(3);
         pads(2) <= pad(data(2),'0',axes(2)); pads(3) <= pad(data(3),'0',axes(3)); tick(3);
         for s in 2 to 3 loop
            select_port(1); exchange(std_logic_vector(to_unsigned(s,8)),x"FF",'0');
         end loop;
         selected <= '0'; tick(3);
         pads(2) <= pad(data(2),'1',axes(2)); pads(3) <= pad(data(3),'1',axes(3)); tick(3);
         for s in 1 to 3 loop direct_read(1,s,data(s)); end loop;
         start(4,x"42",x"41"); exchange(x"00",data(4)(7 downto 0)); exchange(x"00",data(4)(15 downto 8),'0');
         for s in 1 to 3 loop
            start(s,x"43",x"73"); exchange(x"01",data(s)(7 downto 0)); exchange(x"00",data(s)(15 downto 8));
            for j in 1 to 3 loop exchange(x"00",x"80"); end loop;
            exchange(x"00",x"80",'0');
            start(s,x"4D",x"F3");
            if s = 1 then
               for i in 0 to 4 loop exchange(x"FF",map_byte(s,i)); end loop;
               exchange(x"FF",map_byte(s,5),'0');
            else
               for i in 0 to 4 loop exchange(x"FF",x"FF"); end loop;
               exchange(x"FF",x"FF",'0');
            end if;
            start(s,x"43",x"F3"); zeros(6);
         end loop;
      end procedure;
   begin
      reset <= '1'; tick(6); reset <= '0'; tick;
      if TRACE /= "" then
         mode <= std_logic_vector(to_unsigned(4+TAP_PORT,3));
         file_open(stream,TRACE,read_mode);
         file_open(controls,BUTTONS,read_mode);
         while not endfile(stream) loop
            readline(stream,ln);
            read(ln,first); read(ln,port_num); hread(ln,vin); hread(ln,vout); read(ln,want_ack);
            if first=1 then
               readline(controls,ln); read(ln,frame);
               for i in 1 to 4 loop hread(ln,data(i)); end loop;
               for i in 1 to 4 loop hread(ln,axes(i)); pads(i) <= pad(data(i),'1',axes(i)); end loop;
               select_port(port_num);
            end if;
            if want_ack=1 then exchange(vin,vout); else exchange(vin,vout,'0'); end if;
         end loop;
         assert endfile(controls) and selections>0 severity failure;
      else
         for p in 1 to 2 loop
            mode <= std_logic_vector(to_unsigned(4+p,3));
            for mask in 0 to 15 loop
               connected := std_logic_vector(to_unsigned(mask,4));
               for i in 1 to 4 loop pads(i) <= pad(data(i),connected(i-1),axes(i)); end loop;
               for i in 1 to 4 loop
                  if i+p>5 or connected(i+p-2)='0' then
                     select_port(p); exchange(std_logic_vector(to_unsigned(i,8)),x"FF",'0');
                  else direct_read(p,i,data(i+p-1)); end if;
               end loop;
               if connected(p-1)='1' then
                  direct_read(p,1,data(p),x"01"); select_port(p); exchange(x"81",x"FF",'0');
                  full_read(p); full_read(p,x"00");
               end if;
            end loop;
         end loop;
         select_port(1,'1');
         snac2 <= '1'; select_port(2,'1'); snac2 <= '0';
         snac1 <= '1'; direct_read(2,1,data(2)); snac1 <= '0';
         mode <= "101"; select_port(2); exchange(x"01",x"FF",'0');
         select_port(1); idle <= '0'; exchange(x"01",x"FF",'0'); idle <= '1';
         direct_read(1,1,data(1),x"01");
         full_read(1,x"01",3);
         select_port(1); exchange(x"01",x"FF"); exchange(x"42",x"80");
         exchange(x"01",x"5A"); exchange(x"42",x"73",'0');
         full_read(1,x"00");
         report "probe mixed command aborts";
         rejected_config;
         report "probe manual termination and slot replacement";
         reconnect;
         report "probe independent lock/map reset on unplug";
         private_configs;
         -- Switch to the digital tap, then to the regular pad table.
         mode <= "001"; select_port(1);
         exchange(x"01",x"FF"); exchange(x"42",x"41"); exchange(x"00",x"5A");
         exchange(x"00",x"EF"); exchange(x"00",x"FD",'0');
         mode <= "000"; select_port(1,'1'); select_port(2,'1');
      end if;
      selected <= '0'; tick;
      assert errors=0 report integer'image(errors)&" analog tap mismatches" severity failure;
      report "PASS analog tap, " & integer'image(count) & " bytes in " & integer'image(selections) & " selections";
      std.env.finish;
   end process;
end architecture;
