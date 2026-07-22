# BF-V-Xilinx — create Vivado project
# Device: xc7a100tfgg484-2L  (Artix-7; match your Vivado wizard choice)
# Top:  bf_fpga_host_top
#
# IMPORTANT: Do NOT create this project under D:/BF-V715/BF-V (Gowin).
#            Always use this folder: D:/BF-V-Xilinx
#            Do NOT use D:/BF-V715/BF-V (that is Gowin only).
#
# Usage (Vivado Tcl Console or batch):
#   cd D:/BF-V-Xilinx
#   source create_project.tcl
#
# After MATLAB BF-M2 export, refresh mem/:
#   copy BF-M2/mem/f_*.mem and f_*.coe into this project's mem/

set proj_name "BF_V_Xilinx"
set proj_dir  [file normalize [file join [pwd] vivado_proj]]
set root      [file normalize [pwd]]
set src_dir   [file join $root src]
set mem_dir   [file join $root mem]
set constr_dir [file join $root constr]

create_project $proj_name $proj_dir -part xc7a100tfgg484-2L -force

set_property target_language Verilog [current_project]
set_property XPM_LIBRARIES {XPM_MEMORY} [current_project]

# RTL
set rtl_files [glob -nocomplain [file join $src_dir *.v]]
add_files -norecurse $rtl_files
set_property top bf_fpga_host_top [current_fileset]
update_compile_order -fileset sources_1

# Codebook init for XPM (also keep .coe for optional BMG)
foreach f {f_re.mem f_im.mem f_re.coe f_im.coe} {
    set p [file join $mem_dir $f]
    if {[file exists $p]} {
        add_files -norecurse $p
        set_property file_type {Memory Initialization Files} [get_files $p]
    }
}

# Constraints (REQUIRED for meaningful timing/power clock)
set xdc [file join $constr_dir bf_fpga_host.xdc]
if {[file exists $xdc]} {
    add_files -fileset constrs_1 -norecurse $xdc
    set_property used_in_synthesis true  [get_files $xdc]
    set_property used_in_implementation true [get_files $xdc]
    puts "Added XDC: $xdc"
} else {
    puts "WARNING: missing XDC $xdc"
}

puts "Project ready: $proj_dir"
puts "Top: bf_fpga_host_top  Part: xc7a100tfgg484-2L"
puts "Next: launch_runs synth_1 -jobs 4"
