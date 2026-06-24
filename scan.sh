#!/bin/tcsh
source /usr/cad/synopsys/CIC/synthesis.cshrc

set curr_dir = `pwd`
setenv top_module "top"

# 這些 DB 路徑必須保留
setenv std_cell_db "/mnt2/TN16_V2/PDK/IP/CBTK_TSMC16FFC_core_TSMC_v2.0/orig_lib/TSMCHOME/digital/Front_End/timing_power_noise/CCS/tcbn16ffcllbwp16p90_100a/tcbn16ffcllbwp16p90tt0p8v25c_ccs.db"
setenv macro_db "${curr_dir}/../../mem/SPSRAM_4096X128M4/CCS/SPSRAM_4096X128M4_tt0p8v25c.db ${curr_dir}/../../mem/SPSRAM_1024X64M4/CCS/SPSRAM_1024X64M4_tt0p8v25c.db"

# Remove all existing directories #############################################
rm -rf work
rm -rf ./DFT


# Create new directories #####################################################
mkdir -p work
mkdir -p ./DFT
mkdir -p ./DFT/reports
mkdir -p ./DFT/outputs
mkdir -p ./DFT/drc

# 啟動 DFT Tcl
cd work
dc_shell -f ../scan_autofix.tcl | tee ../scan_autofix.log
cd ..