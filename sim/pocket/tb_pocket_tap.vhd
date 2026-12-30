-- SPDX-License-Identifier: GPL-2.0-only
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.pJoypad.all;

package tap_test is
   subtype word_t is std_logic_vector(15 downto 0);
   subtype octet_t is std_logic_vector(7 downto 0);
   type words_t is array (1 to 4) of word_t;
   type joypads_t is array (1 to 4) of joypad_t;
   function controller(word : word_t; plugged : std_logic; analog : std_logic := '0') return joypad_t;
end package;

package body tap_test is
   function controller(word : word_t; plugged : std_logic; analog : std_logic := '0') return joypad_t is
      variable b : word_t := not word;
   begin
      return (PadPortEnable => plugged, PadPortDigital => '0', PadPortAnalog => '0',
         PadPortMouse => '0', PadPortGunCon => '0', PadPortNeGcon => '0', PadPortJustif => '0',
         PadPortDS => '1', PadPortStick => '0', PadPortPopn => '0', WheelMap => '0', ToggleDS => analog,
         KeySelect => b(0), KeyL3 => b(1), KeyR3 => b(2), KeyStart => b(3), KeyUp => b(4),
         KeyRight => b(5), KeyDown => b(6), KeyLeft => b(7), KeyL2 => b(8), KeyR2 => b(9),
         KeyL1 => b(10), KeyR1 => b(11), KeyTriangle => b(12), KeyCircle => b(13),
         KeyCross => b(14), KeySquare => b(15), Analog1X => x"00", Analog1Y => x"00",
         Analog2X => x"00", Analog2Y => x"00");
   end function;
end package body;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.tap_test.all;

entity tb_pocket_tap is
   generic (TRACE : string := ""; BUTTONS : string := ""; TAP_PORT : positive range 1 to 2 := 1);
end entity;

architecture sim of tb_pocket_tap is
   signal clk, reset, selected, actionNext, transmitting, snac1, snac2 : std_logic := '0';
   signal ce, idle : std_logic := '1';
   signal active, direct, valid, ack : std_logic;
   signal tx, rx : octet_t := x"00";
   signal pads : joypads_t := (others => controller(x"FFFF", '1'));
   signal mode : std_logic_vector(1 downto 0) := "01";
   signal portNr : integer range 0 to 1 := 0;
begin
   clk <= not clk after 5 ns;
   dut : entity work.joypad_pocket_tap
      port map (clk, ce, reset, mode, snac1, snac2, pads(1), pads(2), pads(3), pads(4),
                portNr, selected, actionNext, transmitting, idle, tx, direct, active, valid, ack, rx);

   process
      variable count, frames, errors, selections : natural := 0;
      variable data : words_t := (x"FDEF", x"FEDF", x"F7BF", x"FB7F");
      variable connected : std_logic_vector(3 downto 0);
      file stream, controls : text;
      variable ln : line;
      variable first, port_num, want_ack : integer;
      variable vin, vout : octet_t;
      procedure cycle is
      begin
         wait until rising_edge(clk); wait for 1 ns;
      end procedure;
      procedure quiet is
      begin
         assert valid = '0' and ack = '0' and rx = x"00" report "tap drove idle bus" severity failure;
      end procedure;
      procedure off_bus is
      begin
         selected <= '0'; cycle; quiet;
         assert active = '0' and direct = '0' severity failure;
      end procedure;
      procedure select_port(num : integer; expect_direct : std_logic := '0') is
      begin
         off_bus;
         portNr <= num-1; selected <= '1'; cycle;
         assert direct = expect_direct report "incorrect port routing" severity failure;
         selections := selections + 1;
      end procedure;
      procedure exchange(a, expected : octet_t; reply_ack : std_logic := '1'; driven : std_logic := '1') is
         variable got : octet_t;
      begin
         count := count + 1;
         tx <= a; transmitting <= '1'; actionNext <= '1';
         if count mod 11 = 0 then ce <= '0'; cycle; quiet; ce <= '1'; end if;
         cycle;
         got := rx; if valid = '0' then got := x"FF"; end if;
         if got /= expected or ack /= reply_ack or (TRACE = "" and valid /= driven) then
            errors := errors + 1;
            if errors <= 12 then
               report "byte " & integer'image(count) & ", tx " & to_hstring(a) & ", rx " & to_hstring(got) &
                  " ack " & std_logic'image(ack) & ", expected " & to_hstring(expected) &
                  " ack " & std_logic'image(reply_ack) severity warning;
            end if;
         end if;
         if valid = '1' then assert active = '1' and direct = '0' severity failure;
         else assert rx = x"00" and ack = '0' severity failure; end if;
         actionNext <= '0'; transmitting <= '0'; cycle; quiet;
      end procedure;
      procedure ignored(address_byte : octet_t) is
      begin
         exchange(address_byte, x"FF", '0', '0');
         assert active = '0' severity failure;
      end procedure;
      procedure single(p, slot : positive; word : word_t; req : octet_t := x"00") is
      begin
         select_port(p);
         exchange(std_logic_vector(to_unsigned(slot, 8)), x"FF");
         exchange(x"42", x"41"); exchange(req, x"5A");
         exchange(x"00", word(7 downto 0)); exchange(x"00", word(15 downto 8), '0');
         assert active = '1' severity failure;
      end procedure;
      procedure all_pads(p : positive; expected : words_t; req : octet_t := x"01"; bad : natural := 0) is
         variable i : natural;
      begin
         select_port(p);
         exchange(x"01", x"FF"); exchange(x"42", x"80"); exchange(req, x"5A");
         for s in 1 to 4 loop
            i := p + s - 1;
            if i > 4 or connected(i-1) = '0' then
               for j in 0 to 3 loop exchange(x"00", x"FF"); end loop;
            else
               if s = bad then exchange(x"43", x"41"); else exchange(x"42", x"41"); end if;
               exchange(x"00", x"5A");
               exchange(x"00", expected(i)(7 downto 0)); exchange(x"00", expected(i)(15 downto 8));
            end if;
            for j in 4 to 6 loop exchange(x"00", x"FF"); end loop;
            if s = 4 then exchange(x"00", x"FF", '0'); else exchange(x"00", x"FF"); end if;
         end loop;
      end procedure;
   begin
      reset <= '1'; cycle; reset <= '0'; cycle;
      if TRACE /= "" then
         -- Mednafen frame inputs are external test data, never part of the core.
         mode <= std_logic_vector(to_unsigned(TAP_PORT, 2));
         file_open(stream, TRACE, read_mode);
         file_open(controls, BUTTONS, read_mode);
         while not endfile(stream) loop
            readline(stream, ln);
            read(ln, first); read(ln, port_num); hread(ln, vin); hread(ln, vout); read(ln, want_ack);
            if first = 1 then
               readline(controls, ln); read(ln, frames);
               for i in 1 to 4 loop hread(ln, data(i)); pads(i) <= controller(data(i), '1'); end loop;
               select_port(port_num);
            end if;
            if want_ack = 1 then exchange(vin, vout); else exchange(vin, vout, '0'); end if;
         end loop;
         assert endfile(controls) and selections > 0 severity failure;
      else
         -- Direct, absent and long reads on every physically possible topology.
         for p in 1 to 2 loop
            mode <= std_logic_vector(to_unsigned(p, 2));
            for mask in 0 to 15 loop
               connected := std_logic_vector(to_unsigned(mask, 4));
               for i in 1 to 4 loop pads(i) <= controller(data(i), connected(i-1)); end loop;
               for i in 1 to 4 loop
                  if i+p > 5 or connected(i+p-2) = '0' then
                     select_port(p); ignored(std_logic_vector(to_unsigned(i, 8)));
                  else single(p, i, data(i+p-1)); end if;
               end loop;
               if connected(p-1) = '1' then
                  single(p, 1, data(p), x"01");
                  select_port(p); ignored(x"81");
                  all_pads(p, data);
                  all_pads(p, data, x"00");
                  single(p, 1, data(p));
               end if;
            end loop;
         end loop;
         select_port(1,'1'); ignored(x"01"); -- normal P1 when the tap is on P2
         mode <= "01"; select_port(2); ignored(x"01"); -- never duplicate P2
         -- The topology and buttons in flight are frozen until deselect.
         select_port(1); exchange(x"01", x"FF"); pads(1) <= controller(x"FFFF", '0'); mode <= "00";
         exchange(x"42", x"41"); exchange(x"01", x"5A");
         exchange(x"00", x"EF"); exchange(x"00", x"FD", '0');
         exchange(x"81", x"FF", '0', '0'); -- active tap can't hand off to a card
         select_port(1,'1'); ignored(x"01"); select_port(2,'1'); ignored(x"01");
         mode <= "01"; pads(1) <= controller(data(1), '1');
         select_port(1); idle <= '0'; ignored(x"01"); idle <= '1';
         for i in 0 to 255 loop
            if i = 0 or i > 4 then select_port(1); ignored(std_logic_vector(to_unsigned(i,8))); end if;
         end loop;
         snac1 <= '1'; select_port(1,'1'); ignored(x"01"); snac1 <= '0';
         -- A physical controller on the other port must leave the tap alone.
         snac2 <= '1'; single(1,1,data(1)); snac2 <= '0';
         mode <= "10"; snac1 <= '1'; single(2,1,data(2)); snac1 <= '0';
         snac2 <= '1'; select_port(2,'1'); ignored(x"01"); snac2 <= '0';
         mode <= "01";
         -- Direct configuration probes have already clocked the digital ID.
         for i in 1 to 4 loop
            select_port(1); exchange(std_logic_vector(to_unsigned(i,8)), x"FF");
            exchange(x"43",x"41",'0'); exchange(x"00",x"FF",'0','0');
            single(1,i,data(i));
         end loop;
         single(1, 1, data(1), x"01");
         for i in 1 to 4 loop
            all_pads(1, data, x"01", i);
            select_port(1); exchange(x"01", x"FF"); exchange(x"42", x"80");
            exchange(x"01", x"5A"); exchange(x"42", x"41", '0');
         end loop;
         all_pads(1, data);
         -- Direct B overrides a pending all-pads read. Drop a poll halfway.
         single(1, 2, data(2)); select_port(1); exchange(x"01", x"FF");
         single(1, 1, data(1), x"01"); select_port(1); exchange(x"01", x"FF");
         exchange(x"43", x"80"); exchange(x"00", x"5A"); exchange(x"01", x"FF", '0');
         single(1, 1, data(1), x"01"); reset <= '1'; cycle; reset <= '0';
         single(1, 1, data(1));
         -- All digital buttons, including reserved L3/R3, then the stick boundaries.
         for i in 0 to 15 loop
            data(1) := not std_logic_vector(shift_left(to_unsigned(1, 16), i));
            pads(1) <= controller(data(1), '1');
            single(1, 1, data(1) or x"0006");
         end loop;
         pads(1) <= controller(x"FFFF",'1'); cycle;
         pads(1).Analog1X <= to_signed(-64,8); pads(1).Analog1Y <= to_signed(64,8); single(1,1,x"FF3F");
         pads(1).Analog1X <= to_signed(64,8); pads(1).Analog1Y <= to_signed(-64,8); single(1,1,x"FFCF");
         pads(1).Analog1X <= to_signed(63,8); pads(1).Analog1Y <= to_signed(-63,8); single(1,1,x"FFFF");
      end if;
      off_bus;
      assert errors = 0 report integer'image(errors) & " mismatches" severity failure;
      report "PASS tap, " & integer'image(count) & " bytes in " & integer'image(selections) & " selections";
      std.env.finish;
   end process;
end architecture;
