-- SPDX-License-Identifier: MIT
-- Control when settings arrive at scanout, including halfway through a pixel.
-- The format test models the receiver. It does not exercise CDC timing.
library ieee;
use ieee.std_logic_1164.all;
entity psx_video_config_cdc is
   port (
      src_clk,dst_clk,reset_async,src_valid : in std_logic;
      src_data : in std_logic_vector(83 downto 0);
      src_ready : out std_logic;
      dst_data : out std_logic_vector(83 downto 0);
      dst_update,dst_initialized,src_fault : out std_logic
   );
end entity;
architecture test of psx_video_config_cdc is
begin
   src_ready <= '1';
   dst_update <= src_valid;
   dst_initialized <= not reset_async;
   src_fault <= '0';
   dst_data <= src_data;
end architecture;
