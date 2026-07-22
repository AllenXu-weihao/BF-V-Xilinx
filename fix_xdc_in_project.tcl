# fix_xdc_in_project.tcl ? put XDC inside project so GUI can open it
set root     [file normalize [file dirname [info script]]]
set proj_xpr [file join $root vivado_proj BF_V_Xilinx.xpr]
set xdc_src  [file join $root constr bf_fpga_host.xdc]

open_project $proj_xpr

set old [get_files -quiet -of_objects [get_filesets constrs_1] *.xdc]
if {[llength $old] > 0} {
    puts "INFO: Removing old XDC refs: $old"
    remove_files -fileset constrs_1 $old
}

puts "INFO: Importing $xdc_src into constrs_1"
import_files -fileset constrs_1 -norecurse $xdc_src
set xdc_in_proj [get_files -of_objects [get_filesets constrs_1] *.xdc]
set_property used_in_synthesis true  $xdc_in_proj
set_property used_in_implementation true $xdc_in_proj

puts "INFO: XDC now in project:"
foreach f $xdc_in_proj {
    puts "  $f"
}

save_project
close_project
puts "INFO: Done."
