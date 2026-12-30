-- SPDX-License-Identifier: GPL-2.0-only
-- The sequencer selects only one slot at a time. DROP_SLOT already
-- inserts a deselect clock before switching to the next controller.
-- The ordinary ports and the digital tap still use their own logic.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.pJoypad.all;

entity joypad_pocket_tap_ds is
   port (
      clk1x, ce, reset : in std_logic;
      dock_tap : in std_logic_vector(2 downto 0); -- analog enable, port 2, port 1
      snac1, snac2 : in std_logic;
      joypad1, joypad2, joypad3, joypad4 : in joypad_t;
      portNr : in integer range 0 to 1;
      selected, actionNext, transmitting, slotIdle : in std_logic;
      transmitValue : in std_logic_vector(7 downto 0);
      directSelected, isActive, receiveValid, ack : out std_logic;
      receiveBuffer : out std_logic_vector(7 downto 0)
   );
end entity;

architecture rtl of joypad_pocket_tap_ds is
   subtype octet is std_logic_vector(7 downto 0);
   subtype route_t is std_logic_vector(1 downto 0);
   type words_t is array (0 to 31) of octet;
   type phase_t is (address, manual, command, request, blocks, finished);
   signal phase : phase_t := address;
   signal topology, requested, digital_mode : route_t := "00";
   signal dig_select, dig_direct, dig_active, dig_valid, dig_ack : std_logic;
   signal dig_data, own_data, manual_data : octet;
   signal own_active, own_valid, own_ack, manual_valid, manual_ack : std_logic := '0';
   signal next_full, previous_ok, use_cmd, bad_command, bad_slot : std_logic := '0';
   signal command_present : std_logic_vector(3 downto 0) := "0000";
   signal manual_sent : std_logic := '0';
   signal manual_end : std_logic;
   signal index : unsigned(4 downto 0) := "00000";
   signal manual_slot : unsigned(1 downto 0) := "00";
   signal source_slot : unsigned(1 downto 0);
   signal pair_a, pair_b, live_pad : joypad_t;
   signal attached, present, clear_slot : std_logic_vector(3 downto 0);
   signal chosen, fire, banks_reset : std_logic;
   signal bank_tx, bank_data : octet;
   signal bank_fire, bank_live, bank_valid_now, bank_ack_now : std_logic;
   signal pad_no : integer range 0 to 3;
   signal bank_slot : unsigned(1 downto 0);
   -- There are at least 2 * 8 * JOY_BAUD clocks from the long command
   -- to the first block byte. One byte in the pad tables takes five clocks
   -- (class ROM, response ROM, setup, action, capture). One deselect clock
   -- ends each slot. Check every command before applying any payload:
   -- 4 * (2*5 + 1) + 4 * (9*5 + 1) = 228 clocks worst case.
   constant FIRE_BYTE : natural := 3;
   constant TAKE_BYTE : natural := 4;
   constant DROP_SLOT : natural := 5;
   signal commands, replies : words_t;
   signal command_rd, reply_rd : unsigned(4 downto 0);
   signal reply_in : octet;
   signal run, probe, address_step, stopped : std_logic := '0';
   signal subphase : unsigned(2 downto 0) := "000";
   signal step : unsigned(4 downto 0) := "00000";
   signal prime : unsigned(2 downto 0) := "000";
   signal queued : octet;
   attribute ramstyle : string;
   attribute ramstyle of commands : signal is "MLAB, no_rw_check";
   attribute ramstyle of replies : signal is "MLAB, no_rw_check";

   function as_ds(p : joypad_t; plug : std_logic) return joypad_t is
      variable result : joypad_t := p;
   begin
      result.PadPortDigital := '0';
      result.PadPortDS := '1';
      result.ToggleDS := '1';
      result.PadPortEnable := plug;
      return result;
   end function;
begin
   requested <= "01" when dock_tap = "101" and snac1 = '0' else
                "10" when dock_tap = "110" and snac2 = '0' else "00";
   digital_mode <= dock_tap(1 downto 0) when dock_tap(2) = '0' else "00";
   dig_select <= selected when topology = "00" else '0';
   digital : entity work.joypad_pocket_tap port map (
      clk1x,ce,reset,digital_mode,snac1,snac2,joypad1,joypad2,joypad3,joypad4,
      portNr,dig_select,actionNext,transmitting,slotIdle,transmitValue,
      dig_direct,dig_active,dig_valid,dig_ack,dig_data);
   directSelected <= selected when topology = "10" and portNr = 0 else dig_direct;
   isActive <= dig_active or own_active;
   receiveValid <= dig_valid or own_valid or manual_valid;
   ack <= dig_ack or own_ack or manual_ack;
   receiveBuffer <= dig_data or own_data or manual_data;

   chosen <= selected and topology(portNr);
   fire <= chosen and actionNext and transmitting;
   attached <= joypad4.PadPortEnable & joypad3.PadPortEnable & joypad2.PadPortEnable & joypad1.PadPortEnable
               when topology = "01" else
               '0' & joypad4.PadPortEnable & joypad3.PadPortEnable & joypad2.PadPortEnable;
   -- Don't disturb an already selected controller. A disconnected pad
   -- loses its private analog mode, lock and 4D map between transactions.
   clear_slot <= not attached when selected = '0' else "0000";
   -- Port 2 skips controller 1. Keep the fourth, absent slot clamped to
   -- controller 4 as in the two-bank design. Mode state uses the virtual slot.
   source_slot <= bank_slot when topology = "01" or bank_slot = 3 else bank_slot + 1;
   pair_a <= joypad1 when source_slot(0) = '0' else joypad2;
   pair_b <= joypad3 when source_slot(0) = '0' else joypad4;
   live_pad <= as_ds(pair_a, present(pad_no)) when source_slot(1) = '0' else
               as_ds(pair_b, present(pad_no));

   -- Manual reads relay the real serial bytes after priming the table
   -- with a synthetic address 01. Polling all slots runs each controller
   -- through its queued 8-byte command and stores the resulting replies.
   bank_slot <= manual_slot when phase = manual else step(4 downto 3);
   pad_no <= to_integer(bank_slot);
   banks_reset <= '1' when reset = '1' or topology = "00" or
                    (selected = '0' and topology /= requested) else '0';
   bank_live <= chosen when phase = manual or (run = '1' and subphase /= DROP_SLOT and stopped = '0') else '0';
   -- An empty slot can receive arbitrary padding. A new controller must
   -- begin with a read, never a command meant for the previous occupant.
   queued <= commands(to_integer(command_rd)) when use_cmd = '1' and command_present(to_integer(step(4 downto 3))) = '1' else
             x"42" when step(2 downto 0) = 0 else x"00";
   bank_tx <= x"01" when prime /= 0 or (run = '1' and address_step = '1') else
              transmitValue when phase = manual else queued;
   manual_end <= manual_sent and not bank_ack_now;
   bank_fire <= '1' when (phase = manual and prime = 2) or (run = '1' and subphase = FIRE_BYTE) else
                fire and ce and not manual_end when phase = manual and prime = 0 else '0';
   manual_valid <= bank_valid_now when chosen = '1' and phase = manual and prime = 0 else '0';
   manual_ack <= bank_ack_now and manual_valid;
   manual_data <= bank_data when manual_valid = '1' else x"00";

   pad : entity work.joypad_tap4_pad generic map (TAP_PAD => true) port map (
         tap_clear => clear_slot,
         clk1x => clk1x, ce => '1', reset => banks_reset, DSAltSwitchMode => '0',
         isMultitap => '0', multitapDigital => '0', multitapAnalog => '0',
         joypad1 => live_pad, joypad2 => live_pad, joypad3 => live_pad, joypad4 => live_pad,
         neGconRumble => '0', portNr => pad_no, isPal => '0',
         selected => bank_live, actionNext => bank_fire, transmitting => '1',
         transmitValue => bank_tx, slotIdle => '1',
         receiveValid => bank_valid_now, receiveBuffer => bank_data, ack => bank_ack_now,
         MouseEvent => '0', MouseLeft => '0', MouseRight => '0',
         MouseX => (others=>'0'), MouseY => (others=>'0'),
         GunX => (others=>'0'), GunY_scanlines => (others=>'0'), GunAimOffscreen => '0',
         ss_in => (others=>'0'));

   -- The internal poll reads commands and writes replies. Only after it
   -- finishes can the host read replies and queue the next set of commands.
   -- Park each unused read port opposite its write address. No result ever
   -- consumes a simultaneous read of the word being written.
   command_rd <= step when run = '1' else not index;
   reply_rd <= index when run = '0' else not step;
   reply_in <= bank_data when bank_valid_now = '1' and stopped = '0' else x"FF";
   process(clk1x)
   begin
      if rising_edge(clk1x) then
         -- A premature host byte aborts this poll with previous_ok cleared.
         -- Discard that byte so even the abort cannot overwrite a live command.
         if ce = '1' and fire = '1' and phase = blocks and run = '0' then
            commands(to_integer(index)) <= transmitValue;
         end if;
         if run = '1' and subphase = TAKE_BYTE and address_step = '0' then
            replies(to_integer(step)) <= reply_in;
         end if;
      end if;
   end process;

   process(clk1x)
      variable slot : unsigned(1 downto 0);
   begin
      if rising_edge(clk1x) then
         own_valid <= '0'; own_ack <= '0'; own_data <= x"00";
         manual_sent <= '0';
         if selected = '0' then command_present <= command_present and attached; end if;
         if prime /= 0 then prime <= prime - 1; end if;
         if run = '1' then
            subphase <= subphase + 1;
            if subphase = TAKE_BYTE then
               if bank_ack_now = '0' then stopped <= '1'; end if;
               if address_step = '1' then
                  address_step <= '0'; subphase <= "000";
               else
                  if step(2 downto 0) = 0 and bank_ack_now = '0' and present(to_integer(bank_slot)) = '1' then
                     bad_slot <= '1';
                  end if;
                  if probe = '0' and step(2 downto 0) /= 7 then
                     step <= step + 1; subphase <= "000";
                  end if;
               end if;
            elsif subphase = DROP_SLOT then
               -- Deselect for one clock between subcontrollers.
               subphase <= "000"; address_step <= '1'; stopped <= '0';
               if probe = '1' then
                  -- A real tap sends all first command bytes in parallel.
                  -- Aborting at A's ID must leave mode/lock/map untouched.
                  step <= step + 8;
                  if step = 24 then
                     probe <= '0';
                     if bad_slot = '1' then run <= '0'; end if;
                  end if;
               else
                  step <= step + 1;
                  if step = 31 then run <= '0'; end if;
               end if;
            end if;
         end if;
         if reset = '1' or (ce = '1' and selected = '0') then
            topology <= requested;
            phase <= address;
            own_active <= '0'; prime <= "000"; run <= '0';
            if reset = '1' or topology /= requested then
               next_full <= '0'; previous_ok <= '0';
               command_present <= "0000";
            end if;
         elsif manual_end = '1' then
            -- The table returned the terminal byte this clock. Ignore
            -- any subsequent host bytes until ATT is released.
            phase <= finished;
         elsif ce = '1' and fire = '1' then
            case phase is
               when address =>
                  slot := unsigned(transmitValue(1 downto 0)) - 1;
                  if slotIdle = '1' and unsigned(transmitValue) >= 1 and unsigned(transmitValue) <= 4
                        and attached(to_integer(slot)) = '1' then
                     present <= attached;
                     own_active <= '1'; own_valid <= '1'; own_data <= x"FF"; own_ack <= '1';
                     index <= "00000";
                     use_cmd <= previous_ok; previous_ok <= '0';
                     if slot = 0 and next_full = '1' then
                        phase <= command;
                     else
                        manual_slot <= slot; prime <= "111"; phase <= manual;
                     end if;
                  else phase <= finished; end if;
               when manual =>
                  if prime = 0 then manual_sent <= '1'; end if;
                  if index = 1 then next_full <= transmitValue(0); end if;
                  index <= index + 1;
               when command =>
                  own_valid <= '1'; own_data <= x"80"; own_ack <= '1';
                  bad_command <= '0'; bad_slot <= '0';
                  if transmitValue = x"42" then
                     run <= '1'; probe <= use_cmd; address_step <= '1'; stopped <= '0';
                     step <= "00000"; subphase <= "000";
                  else bad_command <= '1'; end if;
                  phase <= request;
               when request =>
                  own_valid <= '1'; own_data <= x"5A"; own_ack <= '1';
                  next_full <= transmitValue(0); phase <= blocks;
               when blocks =>
                  own_valid <= '1'; own_data <= replies(to_integer(reply_rd));
                  if bad_command = '1' or run = '1' then
                     -- Also fail closed on an unrealistically short byte period.
                     own_data <= x"FF"; phase <= finished; run <= '0';
                  elsif bad_slot = '1' then
                     phase <= finished;
                  elsif index = 31 then
                     phase <= finished; previous_ok <= '1';
                     command_present <= present and attached;
                  else
                     index <= index + 1; own_ack <= '1';
                  end if;
               when finished => null;
            end case;
         end if;
      end if;
   end process;
end architecture;
