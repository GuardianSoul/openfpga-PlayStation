# SPDX-License-Identifier: GPL-2.0-only
# Point at a routed copy. Report the worst incoming and outgoing setup
# and hold paths for the new register groups at all four PVT corners.
package require ::quartus::project
package require ::quartus::sta
project_open apf_top
create_timing_netlist
read_sdc
update_timing_netlist

proc reads_feature {source pattern} {
    set f [open $source r]
    set text [read $f]
    close $f
    return [string match $pattern $text]
}
set names {
    {projection {*|capture|s0[*] *|capture|s1[*] *|capture|s2[*]}}
    {readback {*|gte_depth[*] *|depth_held[*]}}
    {sdram {*|vertex_park[*] *|vertex_selected[*]}}
    {invalidate {*|vertex_tag[*] *|vertex_cursor[*]}}
    {delay {*|vertex_pipe[*]}}
    {dma {*|dma_depth[*] *|DMA_GPU_depth[*] *|vertex_forward[*] *|vertex_head[*]}}
    {command {*|igpu_poly|depth_command *|geometry|present[*] *|geometry|codes*}}
    {shader {*|geometry|shader|*}}
    {coordinate {*|igpu_poly|pipeline_u[*] *|igpu_poly|pipeline_v[*]}}
}
if {[reads_feature lwlr-bytes/cpu.vhd {*signal gpr_live*}]} {
    lappend names {copies {*|gpr_live[*] *|gpr_result[*] *|gpr_wb[*]}}
}
if {[reads_feature lwlr-bytes/cpu.vhd {*signal sc_walk*}]} {
    lappend names {scratch {*|sc_walk[*] *|sc_forward[*] *|sc_recent[*] *|sc_wd[*]}}
}
if {[reads_feature psx_vertex_sampler.sv {*psx_vertex_gate size_gate*}]} {
    lappend names {gate {*|size_gate|*}}
}
if {[reads_feature save-states/gpu.vhd {*done_reg <= done_q and not start*}]} {
    lappend names {guard {*|igpu|*idivider*|done_reg*}}
}
if {[reads_feature psx_vertex_sampler.sv {*input wire*phase*}] &&
    [reads_feature psx_vertex_sampler.sv {*phase0(raw*}]} {
    lappend names {phase {*|capture|s0[19] *|capture|s1[19] *|capture|s2[19] *|capture|s0[23] *|capture|s1[23] *|capture|s2[23]}}
}
if {[reads_feature psx_vertex_sampler.sv {*psx_phase_rows rows*}]} {
    lappend names {rows {*|geometry|rows|*}}
}
if {[reads_feature gpu-recip/gpu_poly.vhd {*pfNz(k) or lDivGo*}]} {
    lappend names {line_divide {*|igpu|*idivider*|work_q*}}
}
if {[reads_feature save-states/core_top.sv {*wire projected_edges*}]} {
    lappend names {edges_input {*|edges_cdc[0]}}
    lappend names {edges_sync {*|edges_cdc[1]}}
    lappend names {edges_packet {*|igpu_poly|edge_command}}
}

set count 0
set failures 0
set total 0
foreach_in_collection condition [get_available_operating_conditions] {
    set_operating_conditions $condition
    update_timing_netlist
    set corner [string map {" " _} [get_operating_conditions_info -display_name $condition]]
    foreach check {setup hold} {
        foreach_in_collection p [get_timing_paths -$check -npaths 5] {
            set a [get_node_info -name [get_path_info -from $p]]
            set b [get_node_info -name [get_path_info -to $p]]
            puts "WORST $corner $check [get_path_info -slack $p] $a -> $b"
        }
        foreach pair $names {
            lassign $pair label pattern
            set regs [get_registers -nowarn $pattern]
            set size [get_collection_size $regs]
            foreach direction {-from -to} {
                if {$size == 0} {
                    puts "MISSING $corner $check $direction $label REGISTERS"
                    incr failures
                    continue
                }
                set paths [get_timing_paths -$check $direction $regs -npaths 1]
                if {[get_collection_size $paths] != 1} {
                    puts "MISSING $corner $check $direction $label PATH"
                    incr failures
                    continue
                }
                foreach_in_collection path $paths {
                    set slack [get_path_info -slack $path]
                    set f [get_clock_info -name [get_path_info -from_clock $path]]
                    set t [get_clock_info -name [get_path_info -to_clock $path]]
                    set a [get_node_info -name [get_path_info -from $path]]
                    set b [get_node_info -name [get_path_info -to $path]]
                    puts "VERTEX $corner $check $direction $label $size $slack $f -> $t $a -> $b"
                    incr total
                    if {$slack < 0} {incr failures}
                }
            }
        }
    }
    incr count
}
puts "VERTEX_TOTAL $count [llength $names] $total $failures"
delete_timing_netlist
project_close -dont_export_assignments
if {$count != 4 || $failures || $total != [llength $names] * 16} {
    error "Missing or negative paths"
}
