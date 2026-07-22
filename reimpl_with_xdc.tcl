# reimpl_with_xdc.tcl — Method A full: re-implement with clock XDC
set root     [file normalize [file dirname [info script]]]
set proj_xpr [file join $root vivado_proj BF_V_Xilinx.xpr]
set out_dir  [file join $root DOC power_runs]
file mkdir $out_dir

open_project $proj_xpr

# Ensure XDC present
set xdc_file [file join $root constr bf_fpga_host.xdc]
set already [get_files -quiet -of_objects [get_filesets constrs_1] *.xdc]
if {[llength $already] == 0} {
    add_files -fileset constrs_1 -norecurse $xdc_file
}

reset_run impl_1
launch_runs impl_1 -jobs 8
wait_on_run impl_1

open_run impl_1
report_timing_summary -file [file join $out_dir timing_after_reimpl.rpt]
report_power -file [file join $out_dir power_after_reimpl.rpt]

puts "INFO: impl_1 complete. See $out_dir"
close_project
