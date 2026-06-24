# Specofy ATE timing
set test_default_delay 0
set test_default_bidir_dealy 0
set test_default_strobe 40
set test_default_period 100

# ==========================================================================
# 1. 環境與 Library 設定 (必須從 Shell 繼承)
# ==========================================================================
set TOP_MODULE $env(top_module)

# 指定 libraries，這步不可省略，否則 DDC 讀入後會找不到實體 cell
set libraries "$env(std_cell_db) $env(macro_db)"
set_app_var target_library ${libraries}
set_app_var link_library ${libraries}

# ==========================================================================
# 2. 讀取 Phase 1 的 DDC 檔案並連結
# ==========================================================================
# 讀取合成後含有 test-ready scan cells 的 DDC
read_ddc "../outputs/${TOP_MODULE}_netlist.ddc"
current_design ${TOP_MODULE}

# 重新連結 Netlist 與 db，這一步非常關鍵，確保沒有 Unresolved references
link

# ==========================================================================
# 3. 定義現有的控制訊號 (Existing Design)
# ==========================================================================

# DFT signal setting
set_dft_signal -view existing_dft -type ScanClock -port [get_ports {clk spi_clk}] -timing [ list 45 55] 
set_dft_signal -view existing_dft -type Reset -port [get_ports rst] -active_state 1
set_dft_signal -view existing_dft -type TestMode -port [get_ports test_mode] -active_state 1

set_dft_signal -view spec -type TestData  -port [get_ports {clk rst}] 

create_port -direction "in" SCAN_IN
create_port -direction "in" scan_en
create_port -direction "out" SCAN_OUT_1
set_dft_signal -view spec -type ScanDataIn -port SCAN_IN 
set_dft_signal -view spec -type ScanEnable -port scan_en -active_state 1
set_dft_signal -view spec -type ScanDataOut -port SCAN_OUT_1


#使DC可以Auto Fix 所有內部reset，以及內部clock
set_dft_configuration -fix_reset enable \
  -connect_clock_gating enable \
  -fix_bus enable\
  -fix_set enable \
  -fix_clock enable 

set_autofix_configuration -type internal_bus \
 -method enable_one ;# 測試時強制將 Bus 拉低，避免浮接

#1. 詳細設定auto fix reset，使用mux的方式，由TM控制，且允許修正latch
set_autofix_configuration -type reset \
  -method mux \
  -fix_latch enable \
  -test_data [get_ports rst] \
  -control_signal [get_ports test_mode]

#2. 詳細設定 set 的修復方式 (跟 reset 一模一樣)
set_autofix_configuration -type set \
 -method mux \
 -control_signal [get_ports test_mode] \
 -test_data rst

#3. 針對 Clock 也指定使用 Mux 方式修復
set_autofix_configuration -type clock \
  -method mux \
  -control_signal [get_ports test_mode] \
  -test_data clk


# Specify the number of scan chains and the type of scan cell
set_scan_configuration -chain_count 1
set_scan_configuration -clock_mixing mix_clocks
set_scan_configuration -add_lockup true 

set_scan_configuration -style multiplexed_flip_flop -internal_clocks multi
#-internal_clocks none single multi


create_test_protocol -infer_asynch -infer_clock -capture_procedure multi_clock
#create_test_protocol -infer_asynch -capture_procedure multi_clock
dft_drc -verbose > ../DFT/drc/report_drc_pre.rpt

preview_dft -verbose -show {scan_summary scan_clocks} > ../DFT/drc/preview_compression.rpt
insert_dft

set_fix_hold [all_clocks]
compile_ultra -incremental  ;# 執行增量合成，專門修復時序

###輸出檔案
write_file -format verilog -hierarchy -output "../DFT/outputs/${TOP_MODULE}_DFT.v"
write_sdf "../DFT/outputs/${TOP_MODULE}_DFT.sdf" -version 2.1
write_test_protocol -output ../DFT/outputs/${TOP_MODULE}_DFT.spf
write_sdc -version 1.5 ../DFT/outputs/${TOP_MODULE}_DFT.sdc
write -format ddc   -hierarchy -output ../DFT/outputs/${TOP_MODULE}_DFT.ddc
write_scan_def -output ../DFT/outputs/${TOP_MODULE}.def

########################################################
## Write out reports
redirect -tee -file "../DFT/reports/report_timing.min.rpt" {report_timing -delay_type min -nosplit -significant_digits 4 -max_paths 10 -input_pins -nets}
redirect -tee -file "../DFT/reports/report_timing.max.rpt" {report_timing -delay_type max -nosplit -significant_digits 4 -max_paths 10 -input_pins -nets}
redirect -tee -file "../DFT/reports/report_power.rpt" {report_power -nosplit}
redirect -tee -file "../DFT/reports/report_area.rpt" {report_area -hier -nosplit}
redirect -tee -file "../DFT/reports/report_constraint.rpt" {report_constraint -nosplit -verbose -significant_digits 4}

##########################################################
## Write out dft file
dft_drc -verbose -coverage_estimate > ../DFT/drc/report_dFT_drc_.rpt
report_dft_signal -test_mode all > ../DFT/drc/mode.rpt
report_scan_path -view existing -chain all -test_mode all > ../DFT/drc/path.rpt
report_scan_path -view existing -cell all -test_mode all > ../DFT/drc/cell.rpt





# 強迫在每個時鐘域（Clock Domain）的輸出端加上 Lockup Latch (好像沒差)
#set_scan_configuration -insert_terminal_lockup true

# 2) 允許 SE 對 set/reset 的修正（Pre-DFT DRC 特別重要）
#set_dft_drc_configuration -allow_se_set_reset_fix true

#set_dft_signal -view spec -type TestMode -port [get_port i_TM] -active_state 1

#set_dft_signal -view spec -type ScanEnable -port [get_port i_scan_en] -usage {scan} -active_state 1