-- SPDX-License-Identifier: GPL-2.0-only
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.pGPU.all;

entity tb_format is end;
architecture test of tb_format is
   signal clk1, clk2, vid, overlay, pause : std_logic := '0';
   signal reset : std_logic := '1';
   signal mode : tvideoout_settings := (
      '0','0','0','0',"01",'0','0', (others=>'0'), x"C60260", x"40010",
      '0','0','0','0',"00",'0','0','0'
   );
   constant state0 : tvideoout_ss := ('0',x"000",(others=>'0'),(others=>'0'),'1','0','0','0');
   signal o, ref : tvideoout_out;
   signal a, ref_a : unsigned(10 downto 0);
   signal v, ref_v : tvideoout_reports;
   signal rq, ref_rq, rq2, ref_rq2 : tvideoout_request;
   signal ss, ref_ss : tvideoout_ss;
   signal dpx : std_logic_vector(18 downto 0);
   signal old : std_logic_vector(17 downto 0);
   constant raw : std_logic_vector(15 downto 0) := x"34BD";
   function expand(component5 : std_logic_vector(4 downto 0)) return std_logic_vector is
   begin return component5 & component5(4 downto 2); end;
   constant color555 : std_logic_vector(23 downto 0) :=
      expand(raw(4 downto 0)) & expand(raw(9 downto 5)) & expand(raw(14 downto 10));
begin
   clk1 <= not clk1 after 14 ns;
   clk2 <= not clk2 after 7 ns;
   vid  <= not vid after 9 ns;
   dut : entity work.gpu_videoout_async port map (
      clk1,clk2,vid,'1',reset,'0',pause,'0',open,mode,v,rq2,open,rq,a,raw,x"0000",
      dpx,x"A95AF3",overlay,o,state0,ss);
   orig : entity work.reference_videoout port map (
      clk1,clk2,vid,'1',reset,'0',pause,'0',open,mode,ref_v,ref_rq2,open,ref_rq,ref_a,raw,x"0000",
      old,x"A95AF3",overlay,ref,state0,ref_ss);
   process
      variable rgb : std_logic_vector(23 downto 0);
      variable n,active,other,eligible,transitions : integer := 0;
      variable phase : integer := 0;
      variable after_switch : boolean := false;
      procedure tick is
      begin
         wait until falling_edge(vid);
         n:=n+1;
         assert n < 1250000 report "video watchdog, pixels=" & integer'image(active) severity failure;
         assert o=ref and a=ref_a and dpx(17 downto 0)=old and rq=ref_rq and rq2=ref_rq2 and v=ref_v and ss=ref_ss
            report "stock video mismatch at cycle " & integer'image(n) severity failure;
      end;
   begin
      for k in 1 to 20 loop tick; end loop;
      reset<='0';
      while active<6400 loop
         tick;
         if o.ce='1' and o.hblank='0' and o.vblank='0' and o.dispblank='0' then
            if active=0 and (o.r & o.g & o.b)/=color555 then next; end if;
            active:=active+1;
            rgb:=o.r & o.g & o.b;
            if dpx(18)='1' then
               eligible:=eligible+1;
               assert rgb=color555 and dpx(16)='0' and mode.GPUSTAT_ColorDepth24='0'
                  and mode.render24='0' and overlay='0' and pause='0' and mode.GPUSTAT_DisplayDisable='0'
                  and (mode.GPUSTAT_VerRes and mode.GPUSTAT_VertInterlace)='0'
                  report "unsafe RGB555 tag at pixel " & integer'image(active) & " rgb " & to_hstring(rgb) severity failure;
            else
               other:=other+1;
               assert dpx(18)='0' severity failure;
            end if;
            if after_switch and (rgb=x"BD34BD" or rgb=x"34BD34") then
               transitions:=transitions+1;
               assert dpx(18)='0' report "24-bit read reclassified by new mode" severity failure;
            end if;
            after_switch:=false;
            if active mod 320>8 and active mod 320<310 then
               case (active-1)/320 is
                  when 0 | 8 | 19 =>
                     assert dpx(18)='1' and rgb=color555 report "eligible RGB555 lost pixel=" & integer'image(active) & " rgb=" & to_hstring(rgb) & " expected=" & to_hstring(color555) & " tag=" & to_hstring(dpx) severity failure;
                  when 1 =>
                     assert dpx(18)='0' and (rgb=x"BD34BD" or rgb=x"34BD34") report "packed RGB888" severity failure;
                  when 2 =>
                     assert dpx(18)='0' and rgb/=color555 report "split RGB888" severity failure;
                  when 3 =>
                     assert dpx(18)='0' and dpx(16)='1' report "480i" severity failure;
                  when 4 =>
                     assert dpx(18)='0' and rgb=x"F35AA9" report "overlay" severity failure;
                  when 5 | 6 =>
                     assert dpx(18)='0' and rgb=x"000000" report "disabled or paused" severity failure;
                  when 7 =>
                     assert dpx(18)='0' report "24-bit dither" severity failure;
                  when others => null;
               end case;
            end if;
            if active mod 320=0 then
               mode.GPUSTAT_ColorDepth24<='0'; mode.render24<='0'; mode.dither24<='0';
               mode.GPUSTAT_VertInterlace<='0'; mode.GPUSTAT_VerRes<='0'; overlay<='0';
               mode.GPUSTAT_DisplayDisable<='0'; pause<='0';
               case active/320 is
                  when 1 => mode.GPUSTAT_ColorDepth24<='1';
                  when 2 => mode.render24<='1';
                  when 3 => mode.GPUSTAT_VerRes<='1'; mode.GPUSTAT_VertInterlace<='1';
                  when 4 => overlay<='1';
                  when 5 => mode.GPUSTAT_DisplayDisable<='1';
                  when 6 => pause<='1';
                  when 7 => mode.GPUSTAT_ColorDepth24<='1'; mode.dither24<='1';
                  when others => null;
               end case;
            elsif active>=9*320 and active<19*320 and active mod 320<315 then
               phase:=(active/2) mod 8;
               for k in 1 to phase loop tick; end loop;
               if active mod 2=0 then
                  mode.GPUSTAT_ColorDepth24<='1';
               else
                  mode.GPUSTAT_ColorDepth24<='0'; after_switch:=true;
               end if;
            end if;
         end if;
      end loop;
      assert transitions>300 and other>3000 and eligible>900 severity failure;
      report "PASS stock video and tags, cycles=" & integer'image(n) & " pixels=" & integer'image(active)
         & " RGB555=" & integer'image(eligible) & " bypass=" & integer'image(other)
         & " depth changes within 24-bit pixel=" & integer'image(transitions);
      std.env.finish;
   end process;
end;
