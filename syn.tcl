# Name of the top module in your design
set TOP_MODULE $env(top_module)
# Name of your clock signal, if you don't have a clock, check further below which line to un/comment
set CLK_NAME $env(clk_name)

# The clock period defines the longest signal time allowed in the circuit (in nano seconds).
# A clock period of 0 cannot be achieved but can be interpreted as "put maximum emphasis on speed".
# If the clock period is more relaxed, the synthesis tool will start to optimize power and area while ensuring that the timing is met.
set clock_period $env(clk_period)

# Other options
set_host_options -max_cores 16

# Specify libraries
set libraries "$env(std_cell_db) $env(macro_db)"
set_app_var target_library ${libraries}
set_app_var link_library ${libraries}

# Read design files
set filelist_path [file normalize "$env(rtl_file_list)"]
set filelist_dir  [file dirname $filelist_path]
set f [open $filelist_path r]
set file_lines [split [read $f] "\n"]
close $f
set abs_file_list {}
foreach line $file_lines {
    set trimmed [string trim $line]
    if {$trimmed ne ""} {
        lappend abs_file_list [file join $filelist_dir $trimmed]
    }
}
puts $abs_file_list
analyze -format sverilog $abs_file_list -vcs "+incdir+../../../vsrc/cpu/prim+../../../vsrc/"

elaborate ${TOP_MODULE}

# if {[llength [get_port -quiet ${CLK_NAME}]]} {
# 	# Constrain the existing clock signal
# 	create_clock -name clock -period ${clock_period} [get_port -quiet ${CLK_NAME}]
# } else {
# 	# Setup a "virtual" clock to contraint the timing.
# 	# The clock is considered virtual, if it is not connected to any ports.
# 	# Envision it as a clock that exists outside the circuit and clocks flip-flops on the input and output ports.
# 	create_clock -name clock -period ${clock_period}
# }

create_clock -name clk -period ${clock_period} [get_port -quiet clk]
create_clock -name spi_clk -period  ${clock_period} [get_port -quiet spi_clk]
set_clock_groups -asynchronous -group "clk" -group "spi_clk"

# Optional delay on input and output ports, relative to the clock.
set_input_delay 0.1 -clock spi_clk [all_inputs]
set_output_delay 0.1 -clock spi_clk [all_outputs]

# Define transition time for the input signals.
set_max_transition 0.2472 [current_design]
set_max_fanout 50 [current_design]

#identify_clock_gating
#report_clock_gating

# Important: make the clock gating signal ideal to avoid timing violations
set_ideal_network [get_nets gclk] -no_propagate
# set_propagated_clock [all_clocks]
# set_fix_hold [all_clocks]
# Define capacitance connected to the output pin.
set_load -pin_load 0.005 [all_outputs]

# 1. 先手動在 Top module 建立一個真實的 Input Port
create_port -direction "in" test_mode
# 1. 宣告這是一個預計要長出來的 TestMode 控制訊號 (test_mode)
set_dft_signal -view spec -type TestMode -port test_mode -active_state 1

# 2. 告訴工具：在插入 Clock Gating 時，把 test_mode 腳位接到 TE上
set_clock_gating_style -control_point before -control_signal test_mode

# Synthesize and optimize the design
compile_ultra -no_autoungroup -no_boundary_optimization -scan -gate_clock

identify_clock_gating
report_clock_gating



set output_name "${TOP_MODULE}"

# Write out gate-level netlist
write_file -format verilog -hierarchy -output "../outputs/${output_name}_netlist.v"
write_sdf "../outputs/${output_name}_netlist.sdf"
write_sdc "../outputs/${output_name}_netlist.sdc"
write -format ddc -hierarchy -output ../outputs/${output_name}_netlist.ddc
# ungroup -all -flatten
write_file -format verilog -output "../outputs/${output_name}_netlist_flat.v"

# Write out reports
report_timing -nosplit -significant_digits 4 -max_paths 10 > "../reports/${output_name}_timing.txt"
report_power  -nosplit  > "../reports/${output_name}_power.txt"
report_area   -nosplit  -hier > "../reports/${output_name}_area.txt"
report_constraint -nosplit -verbose -significant_digits 4 > "../reports/${output_name}_constraint.txt"

print_message_info -ids * -summary
#exit