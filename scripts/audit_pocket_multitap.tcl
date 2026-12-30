# SPDX-License-Identifier: GPL-2.0-only
# Use a routed project COPY. This checks every retained pad2_analog held
# launch bit through its existing max/min delay constraints. No timing constraints are added.
package require ::quartus::project
package require ::quartus::sta
project_open apf_top
create_timing_netlist
read_sdc
update_timing_netlist
set data [get_registers {*|pad2_analog|hold[*]}]
set expected [get_collection_size $data]
puts "TAP_WIDTH $expected"
# Expect 101 config bits plus presence and the 32-bit pad 2 stick word.
if {$expected != 134} {error "Missing physical tap payload registers"}
set count 0
foreach_in_collection condition [get_available_operating_conditions] {
    set_operating_conditions $condition
    update_timing_netlist
    set name [string map {" " _} [get_operating_conditions_info -display_name $condition]]
    foreach check {setup hold} {
        set bits [dict create]
        set worst 1000
        set peak 0
        set lo 1000
        set hi -1000
        foreach_in_collection path [get_timing_paths -$check -from $data -npaths 2048] {
            set src [get_node_info -name [get_path_info -from $path]]
            set launch [get_clock_info -name [get_path_info -from_clock $path]]
            set latch [get_clock_info -name [get_path_info -to_clock $path]]
            if {$launch eq $latch} {continue}
            set slack [get_path_info -slack $path]
            set delay [get_path_info -data_delay $path]
            set rel [get_path_info -clock_relationship $path]
            dict set bits $src 1
            set worst [expr {min($worst,$slack)}]
            set peak [expr {max($peak,$delay)}]
            set lo [expr {min($lo,$rel)}]
            set hi [expr {max($hi,$rel)}]
        }
        puts "TAP_DATA $name $check [dict size $bits] slack=$worst peak_delay=$peak constraint=$lo..$hi"
        set bound [expr {$check eq "setup" ? 13.0 : -13.0}]
        if {[dict size $bits] != $expected || $lo != $bound || $hi != $bound || $worst < 0.0 || $peak > 13.0} {
            error "Incomplete or failing tap payload"
        }
    }
    incr count
}
if {$count != 4} {error "Operating condition count"}
puts "TAP_PHYSICAL_PASS $count"
delete_timing_netlist
project_close -dont_export_assignments
