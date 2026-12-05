#!/usr/bin/env python3
"""Execute connected PSX BIOS/disc RTL with local sector delivery and media capture."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import time

from prepare_system_verilator import prepare
from prepare_resource_targets import digest
from psx_disc_host import DiscHost
from system_disc_bench import write_bench
from tool_paths import ROOT,find_tool


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--bios',type=Path,required=True)
    parser.add_argument('--cue',type=Path,required=True)
    parser.add_argument('--output',type=Path,default=ROOT/'build/sim/system-disc')
    parser.add_argument('--max-cycles',type=int,default=160000000)
    parser.add_argument('--stop-pc',help='Stop when the CPU pc first equals this hex address (same dumps as at max-cycles)')
    parser.add_argument('--timeout',type=int,default=2400)
    parser.add_argument('--reset',type=int,action='append',default=[],help='Pulse the core reset at this clk1x cycle (up to two; Restart game repro)')
    parser.add_argument('--fastboot',action='store_true',help='Enable upstream read-time BIOS logo skip; original file retained')
    parser.add_argument('--reuse',action='store_true')
    parser.add_argument('--trace-cd-detail',action='store_true',help='With --trace-devices: also every CD register read and each CD IRQ flag / pending-slot change')
    parser.add_argument('--trace-devices',action='store_true',help='Record CD/DMA/IRQ activity and final main RAM locally')
    parser.add_argument('--expected',type=Path,help='2648-word table for an authored reset diagnostic; otherwise run BIOS mode')
    parser.add_argument('--capture-interval',type=int,default=0,help='Periodically capture primary VRAM and display metadata (cycles)')
    parser.add_argument('--apf-loader',action='store_true',help='Serve sectors through the Pocket SD loader (psx_cd_stream) and pinned APF handler')
    parser.add_argument('--save-states',type=Path,metavar='ROM40_HEX',help='Apply the save-state RTL transforms; EXP1 reads return this handler ROM')
    parser.add_argument('--pad-file',type=Path,help='Mutable active-high digital pad mask in a local hexadecimal text file')
    parser.add_argument('--extra',action='append',default=[],help='Extra source [LIB=]PATH: .vhd analysed first (into LIB, default work), .sv/.v given to Verilator (modules a --swap file needs)')
    parser.add_argument('--override',action='append',default=[],metavar='NAME=PATH',help='Read prepared source NAME from PATH before the sim transforms (unlike --swap, which replaces the prepared text)')
    parser.add_argument('--swap',action='append',default=[],metavar='NAME=PATH',help='Replace prepared source NAME (e.g. cd_top.vhd) with PATH (a release project copy); Pocket RAM entities map to the sim models')
    args=parser.parse_args()
    if args.max_cycles<=0 or args.max_cycles>0x7fffffff or args.timeout<=0 or not 0<=args.capture_interval<=0x7fffffff:
        parser.error('Execution bounds must be positive 32-bit values and capture interval nonnegative')
    bios=args.bios.read_bytes()
    if len(bios)!=524288:parser.error('BIOS must be exactly 512 KiB')
    directory=args.output.resolve();directory.mkdir(parents=True,exist_ok=True)
    if directory.is_relative_to(ROOT) and subprocess.run(['git','check-ignore','--quiet',str(directory/'boot.hex8')],cwd=ROOT).returncode:
        parser.error('Private BIOS/discs/media must use a Git-ignored directory')
    with DiscHost(args.cue) as host:disc=host.prepare(directory)
    if (disc['index_sector']+disc['sectors'])*2352>0x7fffffff:parser.error('Current SV file API supports offsets below 2 GiB')
    ghdl=find_tool('ghdl');verilator=find_tool('verilator') or str(ROOT/'build/tools/oss-cad-suite/bin/verilator')
    if not ghdl or not Path(verilator).is_file():parser.error('GHDL synthesis and Verilator required')
    models=ROOT/'sim/reference/mister_memory_models.sv';host_rtl=ROOT/'sim/reference/psx_disc_host.sv'
    from run_cd_controller import APF_HOST
    host_rtls=APF_HOST if args.apf_loader else [host_rtl]
    verilog=directory/'system.v';build_file=directory/'build-manifest.json';executable=directory/'obj/Vtb_psx_fast'
    if args.reuse:
        build=json.loads(build_file.read_text());manifest=build['preparation'];bench=Path(build['bench'])
        identity=manifest.get('fast_boot',False)==args.fastboot
        identity &= build.get('trace_devices',False)==args.trace_devices
        identity &= build.get('apf_loader',False)==args.apf_loader
        identity &= all(digest(Path(p))==h for p,h in build.get('apf_loader_sha256',{}).items())
        if (args.capture_interval or args.pad_file) and not build.get('interactive_capture',False):
            parser.error('Recorded build lacks periodic capture/pad support; rebuild required')
        for path,key in ((models,'models_sha256'),(host_rtl,'host_sha256'),(verilog,'verilog_sha256'),(bench,'bench_sha256'),(executable,'executable_sha256')):
            identity &= digest(path)==build[key]
        identity &= all(digest(Path(s['path']))==s['sha256'] and digest(Path(s['original']))==s['original_sha256'] for s in manifest['sources'])
        identity &= all('selected' not in s or digest(Path(s['selected']))==s['selected_sha256'] for s in manifest['sources'])
        if not identity:parser.error('Recorded build changed; rebuild required')
    else:
        ss=None
        if args.save_states:
            import prepare_save_states as pss
            from prepare_system_verilator import save_state_exp1_rom
            ss={'transforms':{'cpu.vhd':pss.cpu_trap_text,'memorymux.vhd':pss.memorymux_exp1_text,'psx_top.vhd':pss.psx_top_text,
                'irq.vhd':pss.irq_set_text,'dma.vhd':pss.dma_set_text,'timer.vhd':pss.timer_tap_text,'gpu.vhd':pss.gpu_tap_text,
                'spu.vhd':pss.spu_build_text,'cd_top.vhd':pss.cd_tap_text},'exp1':save_state_exp1_rom(args.save_states)}
        manifest=prepare(directory/'sources',fast_reset=False,fast_boot=args.fastboot,save_states=ss,overrides=dict(o.split('=',1) for o in args.override));bench=write_bench(directory,args.trace_devices,args.trace_cd_detail)
        for item in reversed(args.extra):
            lib,_,extra=item.rpartition('=');extra=Path(extra);lib=lib or 'work'
            if extra.suffix in ('.vhd','.vhdl'):
                from prepare_resource_targets import digest as _digest
                manifest['sources'].insert(0,{'path':str(extra.resolve()),'library':lib,'sha256':_digest(extra),'original':str(extra.resolve()),'original_sha256':_digest(extra)})
        if args.swap:
            import re
            from prepare_resource_targets import digest as _digest
            swapdir=directory/'sources'/'swap';swapdir.mkdir(parents=True,exist_ok=True)
            for item in args.swap:
                name,src=item.split('=',1);rows=[s for s in manifest['sources'] if Path(s['path']).name==name]
                if len(rows)!=1:parser.error(f'--swap: {len(rows)} prepared sources named {name}')
                text=Path(src).read_text()
                text=re.sub(r'entity (?:work|mem)\.(?:pocket_dpram_sdp(?:_reverse)?|dpram)\b','entity ramip.dpram',text,flags=re.I)
                text=re.sub(r'entity (?:work|mem)\.(RamMLAB|dpram_dif)\b',r'entity ramip.\1',text,flags=re.I)
                from prepare_system_verilator import gpu_transcode_source,split_divider_ports
                from prepare_resource_targets import hardware_text
                if name.startswith(('gpu','pGPU')):text=hardware_text(text)
                if name in ('gpu.vhd','gpu_line.vhd','gpu_poly.vhd'):   # as tools/ps1-hwtest/run_exe_test.py --release-gpu
                    text=re.sub(r'\nbegin[ \t]*\n','\nbegin \n',text,count=1)
                    if name=='gpu_poly.vhd':
                        text=text.replace('abs(','magnitude(').replace('begin \n','   function magnitude(value : integer) return integer is\n   begin\n      if value < 0 then return -value; else return value; end if;\n   end function;\n\nbegin \n',1)
                        text=text.replace('x"100000000"','signed\'("000000000" & x"100000000")')
                        text=text.replace('to_integer(xStart(43 downto 32)) > drawingAreaRight','xStart(43 downto 32) > signed(resize(drawingAreaRight, 12))')
                        text=split_divider_ports(text)
                    else:
                        try:text=gpu_transcode_source(Path(name).stem,text)
                        except ValueError:text=split_divider_ports(text) if name=='gpu_line.vhd' else text
                if name=='gpu_videoout_async.vhd':
                    for e in ('lineMax - 1','lineMax - 2'):text=text.replace(f'to_unsigned(({e}), 9)',f'resize(unsigned(to_signed({e}, 10)), 9)')
                    for v in ('((vdispNew - vDisplayStart) * 2) + 1','(vdispNew - vDisplayStart) * 2','vdispNew - vDisplayStart'):
                        text=text.replace(f'to_unsigned({v}, 9)',f'resize(unsigned(to_signed({v}, 12)), 9)')
                if name=='gpu_videoout.vhd':   # the GHDL integer qualifications prepare_system_verilator gives the pinned copy
                    for expression in ('to_integer(videoout_request_clkvid.lineDisp)','to_integer(Gun1Y_screen)','to_integer(Gun2Y_screen)'):
                        text=text.replace(expression,"integer'("+expression+")")
                    text=re.sub(r'(i_pixel_out_x\s*=> )videoout_request_clkvid.xpos,',r"\1integer'(videoout_request_clkvid.xpos),",text)
                if 'ramip.' in text and not re.search(r'library\s+ramip\s*;',text,re.I):text='library ramip;\n'+text
                out=swapdir/name;out.write_text(text)
                rows[0].update(path=str(out),sha256=_digest(out),swapped_from=str(Path(src).resolve()))
                rows[0].pop('selected',None);rows[0].pop('selected_sha256',None)
        with (directory/'build.log').open('w') as log:
            for source in manifest['sources']:
                subprocess.run([ghdl,'-a','--std=08','-frelaxed',f'--work={source["library"]}',source['path']],cwd=directory,
                    stdout=log,stderr=subprocess.STDOUT,timeout=60,check=True)
            with verilog.open('w') as out:
                subprocess.run([ghdl,'--synth','--std=08','-frelaxed','--vendor-library=ramip','--out=verilog',
                    'psx_mister_psx_top_resource'],cwd=directory,stdout=out,stderr=log,timeout=120,check=True)
            from ghdl_verilog import normalize_generated_verilog
            manifest['verilog_normalization']=normalize_generated_verilog(verilog)
            print('Building connected BIOS/disc system.',flush=True)
            subprocess.run([verilator,'--binary','--timing','-O3','-j','4','-Wno-fatal','--max-num-width','262144','--output-split','20000',
                '--top-module','tb_psx_fast','--Mdir',str(directory/'obj'),str(verilog),str(models),*map(str,host_rtls),*[str(Path(e.rpartition('=')[2]).resolve()) for e in args.extra if Path(e.rpartition('=')[2]).suffix in ('.sv','.v')],str(bench)],
                cwd=directory,stdout=log,stderr=subprocess.STDOUT,timeout=300,check=True)
        build={'preparation':manifest,'trace_devices':args.trace_devices,'apf_loader':args.apf_loader,
            'apf_loader_sha256':{str(p):digest(p) for p in host_rtls} if args.apf_loader else {},'trace_schema':2 if args.trace_devices else None,
            'interactive_capture':True,
            'models_sha256':digest(models),'host_sha256':digest(host_rtl),
            'verilog_sha256':digest(verilog),'bench':str(bench),'bench_sha256':digest(bench),'executable_sha256':digest(executable)}
        build_file.write_text(json.dumps(build,indent=2)+'\n')
    from ghdl_verilog import normalize_signed_shifts
    if normalize_signed_shifts(verilog.read_text())[1]:
        parser.error('Recorded build contains logical signed shifts; rebuild with the conversion fix')
    image=directory/'boot.hex8';image.write_text(''.join(f'{b:02x}\n' for b in bios))
    protected={str(path):digest(path) for path in (models,host_rtl,verilog,bench,executable,image,disc['metadata'],args.bios.resolve(),args.cue.resolve(),build_file)}
    for source in manifest['sources']:
        for key in ('path','original','selected'):
            if key in source:protected[source[key]]=digest(Path(source[key]))
    # Hash the actual local image without copying it into the fixture.
    protected[str(args.bios.resolve())]=hashlib.sha256(bios).hexdigest()
    if args.expected:
        values=args.expected.read_text().splitlines()
        if len(values)!=2648 or any(not 0<=int(value,16)<=0xffffffff for value in values):
            parser.error('Authored diagnostic needs exactly 2648 expected 32-bit words')
        expected=directory/'expected.hex';expected.write_bytes(args.expected.read_bytes())
        protected[str(expected)]=digest(expected)
        protected[str(args.expected.resolve())]=digest(args.expected.resolve())
    disc_image=Path(disc['image']);image_stat=disc_image.stat()
    image_hash=hashlib.sha256()
    with disc_image.open('rb') as file:
        for chunk in iter(lambda:file.read(4*1024*1024),b''):image_hash.update(chunk)
    started=time.monotonic();timed_out=False
    command=[str(executable),*(['+bios'] if args.expected is None else []),f'+max_cycles={args.max_cycles}',*([f'+stop_pc={args.stop_pc}'] if args.stop_pc else []),f'+disc_file={disc["image"]}',
        f'+disc_metadata={disc["metadata"]}',f'+disc_sectors={disc["sectors"]}',f'+disc_index={disc["index_sector"]}']
    command.append(f'+capture_interval={args.capture_interval}')
    if args.pad_file:command.append(f'+pad_file={args.pad_file.resolve()}')
    command+=[f'+reset1={r}' for r in args.reset[:1]]+[f'+reset2={r}' for r in args.reset[1:2]]
    mode='authored reset diagnostic' if args.expected else 'private BIOS/disc'
    print(f'Running {mode}: cycles={args.max_cycles}, fastboot={args.fastboot}',flush=True)
    with (directory/'run.log').open('w') as log:
        try:code=subprocess.run(command,cwd=directory,stdout=log,stderr=subprocess.STDOUT,timeout=args.timeout).returncode
        except subprocess.TimeoutExpired:timed_out=True;code=None
    output=(directory/'run.log').read_text(errors='replace')
    identity=all(digest(Path(path))==sha for path,sha in protected.items())
    stat_after=Path(disc['image']).stat();identity &= (image_stat.st_size,image_stat.st_mtime_ns)==(stat_after.st_size,stat_after.st_mtime_ns)
    report={'build_manifest_sha256':digest(build_file),'protected_sha256':protected,
        'disc':{key:value for key,value in disc.items() if key!='metadata'},'disc_image_sha256':image_hash.hexdigest(),
        'bios_sha256':hashlib.sha256(bios).hexdigest(),'bios_file_modified':False,'upstream_logo_skip_enabled':args.fastboot,
        'trace_devices':args.trace_devices,'sector_host':'APF loader psx_cd_stream' if args.apf_loader else 'reference simulation host',
        'input_mode':mode,
        'capture_interval_cycles':args.capture_interval,
        'dynamic_pad_file':str(args.pad_file.resolve()) if args.pad_file else None,
        'pad_events_sha256':digest(directory/'pad-events.csv') if (directory/'pad-events.csv').exists() else None,
        'trace_schema':build.get('trace_schema',1 if args.trace_devices else None),
        'source_and_fixed_input_identity_verified':identity,
        'source_and_input_identity_verified':identity and args.pad_file is None,
        'max_cycles':args.max_cycles,'elapsed_seconds':time.monotonic()-started,
        'ghdl_version':subprocess.check_output([ghdl,'--version'],text=True),
        'verilator_version':subprocess.check_output([verilator,'--version'],text=True).strip(),
        'exit_code':code,'wall_timeout':timed_out,'stdout':output,
        'bounded_execution_completed':code==0 and identity and 'BIOS/DISC BOUNDED STOP' in output,
        'authored_diagnostic_completed':args.expected is not None and code==0 and identity and 'PASS FAST SYSTEM' in output,
        'bios_boot_verified':False,'game_verified':False,'audio_verified':False,'fmv_verified':False,'hardware_verified':False}
    (directory/'report.json').write_text(json.dumps(report,indent=2)+'\n')
    print('\n'.join(output.splitlines()[-14:]),flush=True)
    if not (report['bounded_execution_completed'] or report['authored_diagnostic_completed']):raise SystemExit(f'BIOS/disc execution failed its bounded check; see {directory}/run.log')


if __name__=='__main__':main()
