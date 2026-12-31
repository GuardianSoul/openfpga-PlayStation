-- SPDX-License-Identifier: GPL-2.0-only
-- Two instances, both four 32-bit words. Byte writes, old data on collision.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity altsyncram is
    generic (
        operation_mode, intended_device_family, ram_block_type, address_reg_b,
        rdcontrol_reg_b, outdata_reg_b, read_during_write_mode_mixed_ports,
        power_up_uninitialized : string;
        width_a, widthad_a, numwords_a, width_byteena_a, byte_size,
        width_b, widthad_b, numwords_b : natural
    );
    port (
        clock0, wren_a, rden_b : in std_logic;
        address_a, address_b : in std_logic_vector(1 downto 0);
        byteena_a : in std_logic_vector(3 downto 0);
        data_a : in std_logic_vector(31 downto 0);
        q_b : out std_logic_vector(31 downto 0) := (others => '0')
    );
end entity;

architecture model of altsyncram is
    type storage is array(0 to 3) of std_logic_vector(31 downto 0);
    signal data : storage := (others => (others => '0'));
begin
    assert operation_mode = "DUAL_PORT" and width_a = 32 and width_b = 32 and
           numwords_a = 4 and numwords_b = 4 and widthad_a = 2 and widthad_b = 2 and
           byte_size = 8 and width_byteena_a = 4 and outdata_reg_b = "UNREGISTERED" and
           read_during_write_mode_mixed_ports = "OLD_DATA" and address_reg_b = "CLOCK0" and
           rdcontrol_reg_b = "CLOCK0" and power_up_uninitialized = "FALSE" severity failure;
    process(clock0) begin
        if rising_edge(clock0) then
            if wren_a = '1' then
                for j in 0 to 3 loop
                    if byteena_a(j) = '1' then
                        data(to_integer(unsigned(address_a)))(8*j+7 downto 8*j) <= data_a(8*j+7 downto 8*j);
                    end if;
                end loop;
            end if;
            if rden_b = '1' then q_b <= data(to_integer(unsigned(address_b))); end if;
        end if;
    end process;
end architecture;
