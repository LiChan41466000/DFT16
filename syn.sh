#!/bin/tcsh
source /usr/cad/synopsys/CIC/synthesis.cshrc

set curr_dir = `pwd`
# User-defined parameters #####################################################
# Please change the parameters to your own design
setenv top_module "top"
setenv clk_name "clk"
setenv clk_period 0
# Please change the path to your own standard cell library
setenv std_cell_db "/mnt2/TN16_V2/PDK/IP/CBTK_TSMC16FFC_core_TSMC_v2.0/orig_lib/TSMCHOME/digital/Front_End/timing_power_noise/CCS/tcbn16ffcllbwp16p90_100a/tcbn16ffcllbwp16p90tt0p8v25c_ccs.db"
setenv macro_db "${curr_dir}/../../mem/SPSRAM_4096X128M4/CCS/SPSRAM_4096X128M4_tt0p8v25c.db ${curr_dir}/../../mem/SPSRAM_1024X64M4/CCS/SPSRAM_1024X64M4_tt0p8v25c.db"
# Please change the path to your own RTL file list
setenv rtl_file_list "${curr_dir}/rtl_files.file_list"

# Remove all existing directories #############################################
rm -rf work
rm -rf reports
rm -rf outputs

# Create new directories #####################################################
mkdir -p work
mkdir -p reports
mkdir -p outputs

# Run the synthesis script #####################################################
cd work
dc_shell -f ../syn.tcl | tee ../syn.log
cd ..
