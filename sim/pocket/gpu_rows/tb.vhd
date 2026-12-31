-- SPDX-License-Identifier: GPL-2.0-only
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Low 20 bits of the five accumulating DSPs in the release core.
entity psx_gpu_poly_dsp is
    port(clk, enable, load, subtract : in std_logic;
         operand : in std_logic_vector(19 downto 0);
         value : out std_logic_vector(19 downto 0) := (others => '0'));
end entity;

architecture model of psx_gpu_poly_dsp is
begin
    process(clk)
        variable sum : unsigned(19 downto 0);
    begin
        if rising_edge(clk) and enable = '1' then
            if load = '1' then sum := (others => '0'); else sum := unsigned(value); end if;
            if subtract = '1' then sum := sum - unsigned(operand);
            else sum := sum + unsigned(operand); end if;
            value <= std_logic_vector(sum);
        end if;
    end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.pGPU.all;
use std.textio.all;

entity tb is
    generic(expect_bug, turbo, expire, gaps : boolean := false);
end entity;

architecture test of tb is
    signal clk, phase, reset, ce, issue, valid, ready, reply : std_logic := '0';
    signal want, done, failed, pixel, read_request, raw, gate : std_logic;
    signal pace, stall, mask : std_logic := '0';
    signal x, rx : unsigned(9 downto 0);
    signal y, ry : unsigned(8 downto 0);
    signal size : unsigned(10 downto 0);
    signal red, green, blue, u, v, fu, fv : unsigned(7 downto 0);
    signal texture, blend : std_logic;
    signal word : std_logic_vector(31 downto 0) := (others => '0');
    signal start, finish, sending, result : std_logic;
    signal divisor, n : signed(20 downto 0);
    signal q : signed(31 downto 0);
    signal tag, dest : unsigned(3 downto 0);
    type lanes is array(1 to 6) of div_type;
    signal d, din : lanes;
    type packet is array(natural range <>) of std_logic_vector(31 downto 0);
    constant flat : packet := (x"22665544", x"00090009", x"000a0041", x"001f000c");
    constant shaded : packet := (x"324481dc", x"00090009", x"00ff4100", x"000a0041", x"0000feba", x"001f000c");
    constant opaque : packet := (x"304481dc", x"00090009", x"00ff4100", x"000a0041", x"0000feba", x"001f000c");
    constant textured : packet := (x"242668bc", x"00090009", x"00000387", x"000a0041", x"010d19eb",
                                  x"001f000c", x"0000defc");
    constant both : packet := (x"364481dc", x"00090009", x"00000387", x"00ff4100", x"000a0041",
                              x"010d19eb", x"0000feba", x"001f000c", x"0000defc");
    constant quad : packet := (x"3c4481dc", x"00090009", x"00000387", x"00ff4100", x"000a0041",
                              x"010d19eb", x"0000feba", x"001f000c", x"0000defc",
                              x"00895631", x"0024003c", x"00005a02");
begin
    slopes: for i in 1 to 3 generate
        signal rem11 : signed(10 downto 0);
    begin
        divider: entity work.gpu_lane_divider
            port map(clk, d(i).start, din(i).done, open, d(i).dividend, d(i).divisor(10 downto 0),
                     din(i).quotient, rem11);
        din(i).remainder <= resize(rem11,25);
    end generate;
    grad: entity work.psx_gpu_recip_unit
        port map(clk, ce, reset, start, divisor, finish, sending, n, tag, result, dest, q);
    poly: entity work.gpu_poly port map(
        clk2x=>clk, clk2xIndex=>phase, ce=>ce, reset=>reset,
        -- PACE_PORT
        REPRODUCIBLEGPUTIMING=>'0', textureFilter=>"00", textureFilterStrength=>"00", textureFilter2DOff=>'0',
        drawPixelsMask=>mask, interlacedDrawing=>'0', activeLineLSB=>'0', error=>failed,
        drawingOffsetX=>(others=>'0'), drawingOffsetY=>(others=>'0'),
        vtxX=>resize(signed(word(10 downto 0)),12), vtxY=>resize(signed(word(26 downto 16)),12),
        drawingAreaLeft=>(others=>'0'), drawingAreaTop=>(others=>'0'),
        drawingAreaRight=>to_unsigned(127,10), drawingAreaBottom=>to_unsigned(127,9),
        div1=>d(1), div2=>d(2), div3=>d(3), div4=>d(4), div5=>d(5), div6=>d(6),
        recipStart=>start, recipDivisor=>divisor, recipReady=>finish,
        gradValid=>sending, gradN=>n, gradIdx=>tag, gradOutValid=>result, gradOutIdx=>dest, gradOutQ=>q,
        fifoOut_idle=>'1', pipeline_busy=>'0', pipeline_stall=>stall, pipeline_new=>pixel,
        pipeline_x=>x, pipeline_y=>y, pipeline_cr=>red, pipeline_cg=>green, pipeline_cb=>blue,
        pipeline_u=>u, pipeline_v=>v, pipeline_uAcc=>fu, pipeline_vAcc=>fv,
        pipeline_texture=>texture, pipeline_transparent=>blend,
        proc_idle=>issue, fifo_valid=>valid, fifo_data=>word, requestFifo=>want, done=>done,
        requestVRAMIdle=>ready, requestVRAMDone=>reply, requestVRAMDoneNow=>reply,
        requestVRAMEnable=>read_request, requestVRAMRaw=>raw, requestVRAMGateNL=>gate,
        requestVRAMXPos=>rx, requestVRAMYPos=>ry, requestVRAMSize=>size,
        lineEmpty=>'1', lineDout=>(others=>'0'));

    process
        file trace : text open write_mode is "trace.txt";
        file timing : text open write_mode is "cycles.txt";
        variable l : line;
        constant window : integer := 2**20-1;
        variable premature : natural;
        procedure tick is
        begin
            wait for 1 ns;
            clk <= '1';
            wait for 2 ns;
            clk <= '0'; phase <= not phase;
            wait for 1 ns;
        end;
        procedure draw(p : packet; fault : integer; variable length, reads, samples, pulses, late : out natural) is
            variable idx : natural := 0;
            variable busy : natural := 0;
            variable send, accept : boolean;
            variable pause : boolean;
        begin
            length:=0; reads:=0; samples:=0; pulses:=0; late:=0; premature:=0;
            issue <= '0'; valid <= '0'; ready <= '1'; reply <= '0';
            pace <= '0' when turbo else '1';
            ce<='1'; stall<='0';
            for i in 1 to 4 loop tick; end loop;
            for k in 0 to window+128 loop
                issue <= '1' when k=0 else '0';
                if gaps and k>5 then pace <= not pace; end if;
                -- Pause after the first read or output, outside the
                -- independently clocked setup dividers.
                pause := gaps and p'length/=12 and (reads>0 or samples>0) and k mod 7 < 2;
                ce <= '0' when pause else '1';
                stall <= '1' when gaps and k mod 9 < 3 else '0';
                send := k=0 or want='1';
                if send then
                    assert idx < p'length report "unexpected FIFO read" severity failure;
                    valid <= '1'; word <= p(idx); idx:=idx+1;
                else
                    valid <= '0';
                end if;
                -- 1 holds the second request through expiry, 2 releases it
                -- just in time to reach the row multiplier before expiry.
                ready <= '1' when busy=0 and (fault=0 or reads=0 or (fault=2 and k>=window-5)) else '0';
                reply <= '1' when busy=1 else '0';
                wait for 1 ns;
                accept := read_request='1' and not pause;
                if accept then
                    assert ready='1' and raw='1' and gate='1' severity failure;
                    reads:=reads+1;
                    write(l, 'R' & to_hstring(rx & ry & size));
                    writeline(trace,l);
                end if;
                tick;
                if busy>0 then busy:=busy-1; end if;
                if accept then
                    if p'length=4 then busy:=22; else busy:=1; end if;
                end if;
                if pixel='1' and not pause then
                    samples:=samples+1;
                    assert texture=p(0)(26) and blend=p(0)(25) severity failure;
                    write(l, 'P' & to_hstring(x & y));
                    if p(0)(28)='1' then write(l, to_hstring(red & green & blue)); end if;
                    if texture='1' then write(l, to_hstring(u & fu & v & fv)); end if;
                    writeline(trace,l);
                    if busy>0 then premature:=premature+1; end if;
                    if pulses>0 then late:=late+1; end if;
                end if;
                if done='1' and not pause then
                    assert idx=p'length and ((failed='1')=(fault/=0)) severity failure;
                    if pulses=0 then length:=k+1; end if;
                    pulses:=pulses+1;
                end if;
                if fault=0 then
                    assert k<4000 report "ordinary polygon stalled" severity failure;
                    exit when pulses=1;
                elsif pulses>0 and k>length+36 then exit;
                end if;
            end loop;
            report "draw" & integer'image(fault) & " clocks" & integer'image(length) & " reads" & integer'image(reads) &
                   " premature" & integer'image(premature) &
                   " samples" & integer'image(samples) & " done" & integer'image(pulses) & " late" & integer'image(late);
            assert samples>0 and pulses>0 severity failure;
            write(l,length); write(l,string'(" ")); write(l,reads); write(l,string'(" ")); write(l,samples);
            writeline(timing,l);
            if fault/=0 then
                assert abs(length-window)<8 and reads=fault severity failure;
            end if;
        end;
        variable ref_time, ref_reads, ref_samples, t, r, s, pulses, late : natural;
    begin
        ce<='1'; reset<='1';
        for i in 1 to 4 loop tick; end loop;
        reset<='0';
        if not expire then
            for i in 0 to 1 loop
                mask <= '1' when i=1 else '0';
                draw(flat,0,t,r,s,pulses,late);
                draw(opaque,0,t,r,s,pulses,late);
                draw(shaded,0,t,r,s,pulses,late);
                draw(textured,0,t,r,s,pulses,late);
                draw(both,0,t,r,s,pulses,late);
                draw(quad,0,t,r,s,pulses,late);
                assert premature=0 severity failure;
            end loop;
            report "PASS ordinary polygon matrix";
            std.env.finish;
        end if;
        draw(flat,0,ref_time,ref_reads,ref_samples,pulses,late);
        assert premature=0 and ref_reads=21 and ref_samples=614 severity failure;
        draw(shaded,1,t,r,s,pulses,late);
        -- This opaque triangle changes lineNextState to PROCPIXELS, but
        -- does not need any read. A leaked earlyRd skips the next wait.
        draw(opaque,0,t,r,s,pulses,late);
        assert r=0 and s=ref_samples severity failure;
        draw(flat,0,t,r,s,pulses,late);
        assert ref_reads=r and ref_samples=s and (expect_bug=(ref_time/=t)) and (expect_bug=(premature>0))
            report "following polygon duration" severity failure;
        draw(shaded,2,t,r,s,pulses,late);
        assert expect_bug=(pulses>1) and expect_bug=(late>0)
            report "watchdog must finish once with no later pixels" severity failure;
        draw(flat,0,t,r,s,pulses,late);
        assert ref_reads=r and ref_samples=s and ref_time=t and premature=0 severity failure;
        report "PASS two real watchdog expirations and four complete control polygons";
        std.env.finish;
    end process;
end architecture;
