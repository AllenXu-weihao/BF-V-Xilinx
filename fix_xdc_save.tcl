set root     [file normalize [file dirname [info script]]]
set proj_xpr [file join $root vivado_proj BF_V_Xilinx.xpr]
open_project $proj_xpr
set xdc_in_proj [get_files -quiet -of_objects [get_filesets constrs_1] *.xdc]
puts "XDC count: [llength $xdc_in_proj]"
foreach f $xdc_in_proj { puts "  $f" }
# Vivado 2018: project autosaves on close after file ops; force write via project property
set_property target_constrs_file [lindex $xdc_in_proj 0] [current_fileset -constrset]
close_project
puts DONE
