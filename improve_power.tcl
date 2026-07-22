# improve_power.tcl
# Method A: add clock XDC into project
# Method B: set lower switching activity, re-report power on current impl
#
# Usage (Vivado Tcl / batch):
#   cd D:/BF-V-Xilinx
#   D:/vivado2018/Vivado/2018.3/bin/vivado -mode batch -source improve_power.tcl
#
# Or GUI: Tools -> Run Tcl Script -> this file

set root      [file normalize [file dirname [info script]]]
set proj_xpr  [file join $root vivado_proj BF_V_Xilinx.xpr]
set xdc_file  [file join $root constr bf_fpga_host.xdc]
set out_dir   [file join $root DOC power_runs]
file mkdir $out_dir

if {![file exists $proj_xpr]} {
    error "Project not found: $proj_xpr"
}
if {![file exists $xdc_file]} {
    error "XDC not found: $xdc_file"
}

open_project $proj_xpr

# ---- Method A: ensure XDC is in constrs_1 ----
set already [get_files -quiet -of_objects [get_filesets constrs_1] *.xdc]
if {[llength $already] == 0} {
    puts "INFO: Adding XDC to constrs_1: $xdc_file"
    add_files -fileset constrs_1 -norecurse $xdc_file
    set_property used_in_synthesis true  [get_files $xdc_file]
    set_property used_in_implementation true [get_files $xdc_file]
} else {
    puts "INFO: constrs_1 already has: $already"
}
update_compile_order -fileset sources_1

# ---- Open implemented design (current routed run) ----
open_run impl_1

# Apply clock if missing in this session (A, for power freq)
if {[llength [get_clocks -quiet]] == 0} {
    puts "INFO: No clocks in design; creating clk 100 MHz on port clk"
    create_clock -period 10.000 -name clk -waveform {0.000 5.000} [get_ports clk]
} else {
    puts "INFO: Clocks present: [get_clocks]"
}

# Baseline power (still default activity, but with clock)
report_power -file [file join $out_dir power_A_with_clock.rpt]
report_timing_summary -file [file join $out_dir timing_A_with_clock.rpt]

# ---- Method B: reduce default / design-wide toggle ----
# Busy MAC is real, but default Vivado activity often overstates
# host I/O and random nets. Use moderate rates for sensitivity check.
puts "INFO: Method B — set_switching_activity (moderate)"
set_switching_activity -default_toggle_rate 12.5
set_switching_activity -default_static_probability 0.5

# Host bus toggles rarely vs MAC datapath
set host_ports [get_ports -quiet {we re addr[*] wdata[*] rdata[*] rst_n}]
if {[llength $host_ports] > 0} {
    set_switching_activity -toggle_rate 1.0 -static_probability 0.5 $host_ports
}

report_power -file [file join $out_dir power_B_manual_activity.rpt]

# Stronger derate (sanity: is Dynamic collapsing?)
puts "INFO: Method B2 — lower toggle_rate 5%"
set_switching_activity -default_toggle_rate 5.0
set_switching_activity -default_static_probability 0.5
if {[llength $host_ports] > 0} {
    set_switching_activity -toggle_rate 0.5 -static_probability 0.5 $host_ports
}
report_power -file [file join $out_dir power_B2_toggle5.rpt]

puts "INFO: Done. Reports in $out_dir"
puts "INFO: Next (optional full A): reset_run impl_1; launch_runs impl_1 -jobs 8; wait_on_run impl_1"
puts "INFO: Then re-run this script or report_power again after re-impl with XDC."

close_project
