# SPDX-License-Identifier: GPL-2.0-only
# Run from project/ in a copy of a routed build. Keep all existing constraints.
package require ::quartus::project
package require ::quartus::sta
project_open apf_top
create_timing_netlist
read_sdc
update_timing_netlist
set quad [file exists psx_perspective.sv]
set count 0
foreach_in_collection condition [get_available_operating_conditions] {
    set_operating_conditions $condition
    update_timing_netlist
    set name [string map {" " _} [get_operating_conditions_info -display_name $condition]]
    foreach check {setup hold} {
        set bound [expr {$check eq "setup" ? 13.0 : -13.0}]
        set paths [get_timing_paths -$check -from [get_registers {*|smooth_sync[0]}] \
                                    -to [get_registers {*|smooth_sync[1]}] -npaths 1]
        if {[get_collection_size $paths] != 1} {error "Missing smooth synchronizer path"}
        foreach_in_collection path $paths {
            set slack [get_path_info -slack $path]
            puts "GPU_VIDEO $name $check sync_slack=$slack"
            if {$slack < 0.0} {error "Smooth synchronizer timing"}
        }
        if {$quad} {
            # Independent verification of the asynchronous menu path AND
            # the synchronous second stage, with existing constraints only.
            set first [get_registers {*|quad_cdc[0]}]
            set second [get_registers {*|quad_cdc[1]}]
            set paths [get_timing_paths -$check -from [get_registers {*|quad_menu}] -to $first -npaths 1]
            if {[get_collection_size $paths] != 1} {error "Missing quad option path"}
            foreach_in_collection path $paths {
                set slack [get_path_info -slack $path]
                set delay [get_path_info -data_delay $path]
                set rel [get_path_info -clock_relationship $path]
                if {$slack < 0 || $delay > 13.0 || $rel != $bound} {error "Quad menu timing"}
            }
            set paths [get_timing_paths -$check -from $first -to $second -npaths 1]
            if {[get_collection_size $paths] != 1} {error "Missing quad synchronizer"}
            foreach_in_collection path $paths {
                set sync [get_path_info -slack $path]
                puts "GPU_QUAD $name $check sync_slack=$sync menu_slack=$slack delay=$delay constraint=$rel"
                if {$sync < 0} {error "Quad synchronization timing"}
            }
        }
    }
    incr count
}
if {$count != 4} {error "Operating condition count"}
puts "GPU_PHYSICAL_PASS $count"
delete_timing_netlist
project_close -dont_export_assignments
