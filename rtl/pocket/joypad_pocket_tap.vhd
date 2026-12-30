-- SPDX-License-Identifier: GPL-2.0-only
-- SCPH-1070 digital-pad protocol for the Pocket Dock. The normal two-port
-- pad table, card and physical SNAC still own their original transactions.
-- Protocol: PSX-SPX, "Controller and Memory Card Multitap Adaptor".
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.pJoypad.all;

entity joypad_pocket_tap is
   port (
      clk1x, ce, reset : in std_logic;
      dock_tap : in std_logic_vector(1 downto 0); -- bit 0 = port 1, bit 1 = port 2
      snac1, snac2 : in std_logic;
      joypad1, joypad2, joypad3, joypad4 : in joypad_t;
      portNr : in integer range 0 to 1;
      selected, actionNext, transmitting, slotIdle : in std_logic;
      transmitValue : in std_logic_vector(7 downto 0);
      directSelected, isActive, receiveValid, ack : out std_logic;
      receiveBuffer : out std_logic_vector(7 downto 0)
   );
end entity;

architecture rtl of joypad_pocket_tap is
   subtype buttons_t is std_logic_vector(15 downto 0);
   type pads_t is array (0 to 3) of buttons_t;

   function buttons(p : joypad_t) return buttons_t is
      variable b : buttons_t;
   begin
      -- SCPH-1080: active low, no thumbstick buttons.
      b := not (p.KeySquare & p.KeyCross & p.KeyCircle & p.KeyTriangle &
                p.KeyR1 & p.KeyL1 & p.KeyR2 & p.KeyL2 &
                p.KeyLeft & p.KeyDown & p.KeyRight & p.KeyUp &
                p.KeyStart & "00" & p.KeySelect);
      if p.Analog1X <= -64 then b(7) := '0'; end if;
      if p.Analog1X >=  64 then b(5) := '0'; end if;
      if p.Analog1Y <= -64 then b(4) := '0'; end if;
      if p.Analog1Y >=  64 then b(6) := '0'; end if;
      return b;
   end function;

   type phase_t is (address_byte, command_byte, request_byte, pad_bytes, finished);
   signal phase : phase_t := address_byte;
   signal topology, requested : std_logic_vector(1 downto 0) := "00";
   signal present, attached : std_logic_vector(3 downto 0);
   signal pads : pads_t;
   signal slot : unsigned(1 downto 0) := "00";
   signal pos : unsigned(2 downto 0) := "000";
   signal full, next_full, bad_command : std_logic := '0';
   signal bad_poll, abort_poll : std_logic := '0';
   signal active : std_logic := '0';
begin
   -- SNAC takes precedence on its configured controller port. A real
   -- card alone does not exclude a virtual tap. Never duplicate P2.
   requested <= "01" when dock_tap = "01" and snac1 = '0' else
                "10" when dock_tap = "10" and snac2 = '0' else "00";
   directSelected <= selected when topology = "00" or
                     (topology = "10" and portNr = 0) else '0';
   attached <= joypad4.PadPortEnable & joypad3.PadPortEnable &
               joypad2.PadPortEnable & (joypad1.PadPortEnable and not topology(1));
   isActive <= active;

   process (clk1x)
      variable address_slot, player : unsigned(1 downto 0);
      variable n, s : integer range 0 to 3;
      variable data : std_logic_vector(7 downto 0);
   begin
      if rising_edge(clk1x) then
         -- The SIO ORs all device outputs, including during a card read.
         receiveValid <= '0';
         receiveBuffer <= x"00";
         ack <= '0';
         if reset = '1' then
            topology <= requested;
            active <= '0';
            phase <= address_byte;
            next_full <= '0';
            bad_poll <= '0';
         elsif ce = '1' then
            if selected = '0' then
               -- Freeze the routing through an entire selection. Keep the
               -- queued long poll across deselect, SIO reset and card reads.
               topology <= requested;
               if topology /= requested then
                  next_full <= '0';
                  bad_poll <= '0';
               end if;
               active <= '0';
               phase <= address_byte;
            elsif topology(portNr) = '1' and actionNext = '1' and transmitting = '1' then
               case phase is
                  when address_byte =>
                     -- For port 2, A..C are players 2..4. D wraps to
                     -- player 1's index, which attached masks to absent.
                     address_slot := unsigned(transmitValue(1 downto 0)) - 1;
                     player := address_slot + unsigned'('0' & topology(1));
                     if slotIdle = '1' and unsigned(transmitValue) >= 1 and
                        unsigned(transmitValue) <= 4 and attached(to_integer(player)) = '1' then
                        slot <= address_slot;
                        full <= next_full and not (address_slot(0) or address_slot(1));
                        -- Snapshot once, so a hot-unplug cannot tear a reply.
                        present <= attached;
                        pads <= (buttons(joypad1), buttons(joypad2), buttons(joypad3), buttons(joypad4));
                        active <= '1';
                        receiveValid <= '1';
                        receiveBuffer <= x"FF";
                        ack <= '1';
                        phase <= command_byte;
                     else
                        phase <= finished;
                     end if;
                  when command_byte =>
                     bad_command <= '0';
                     -- The ID shifts out concurrently with the command,
                     -- including rejected digital configuration commands.
                     receiveValid <= '1';
                     if full = '1' then receiveBuffer <= x"80";
                     else receiveBuffer <= x"41"; end if;
                     if full = '1' or transmitValue = x"42" then
                        if transmitValue /= x"42" then bad_command <= '1'; end if;
                        ack <= '1';
                        phase <= request_byte;
                     else
                        phase <= finished; -- no ACK, no 5A
                     end if;
                  when request_byte =>
                     next_full <= transmitValue(0);
                     receiveValid <= '1';
                     receiveBuffer <= x"5A";
                     ack <= '1';
                     abort_poll <= bad_poll;
                     bad_poll <= '0';
                     if full = '0' then
                        pos <= "010"; -- direct read, ID already sent
                     else
                        pos <= "000";
                     end if;
                     phase <= pad_bytes;
                  when pad_bytes =>
                     s := to_integer(slot);
                     n := to_integer(slot + unsigned'('0' & topology(1)));
                     data := x"FF";
                     if present(n) = '1' then
                        case to_integer(pos) is
                           when 0 => data := x"41";
                           when 1 => data := x"5A";
                           when 2 => data := pads(n)(7 downto 0);
                           when 3 => data := pads(n)(15 downto 8);
                           when others => null; -- fixed eight-byte blocks
                        end case;
                     end if;
                     receiveValid <= '1';
                     receiveBuffer <= data;
                     ack <= '1';
                     pos <= pos + 1;
                     if pos = 0 then
                        -- All four slots see their buffered commands in
                        -- parallel. A failed digital probe (e.g. CTR's 43)
                        -- breaks the NEXT poll at A's ID, even for B..D.
                        -- Use Mednafen's fourth-byte stop for an invalid
                        -- outer command too. The replacement 42 recovers.
                        if present(n) = '1' and transmitValue /= x"42" then
                           bad_poll <= '1';
                        end if;
                        if bad_command = '1' then
                           receiveBuffer <= x"FF";
                           ack <= '0';
                           phase <= finished;
                           bad_poll <= '0';
                        elsif s = 0 and abort_poll = '1' then
                           ack <= '0';
                           phase <= finished;
                        end if;
                     elsif full = '0' and pos = 3 then
                        ack <= '0';
                        phase <= finished;
                     elsif pos = 7 then
                        slot <= slot + 1;
                        if slot = 3 then
                           ack <= '0';
                           phase <= finished;
                        end if;
                     end if;
                  when finished =>
                     null; -- protect the card until the host deselects
               end case;
            end if;
         end if;
      end if;
   end process;
end architecture;
