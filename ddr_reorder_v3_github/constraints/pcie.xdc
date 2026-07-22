###############################################################################
# User Time Names / User Time Groups / Time Specs
###############################################################################
create_clock -name sys_clk -period 10 [get_ports pcie_clk_p]

set_false_path -through [get_pins u_pcie/u_xdma/inst/pcie3_ip_i/inst/pcie3_uscale_top_inst/pcie3_uscale_wrapper_inst/PCIE_3_1_inst/CFGMAX*]

set_false_path -from [get_ports pcie_rstn]

# ============================================================================
# CDC: DDR clock domain (300MHz, from MIG MMCM CLKOUT0) → XDMA clock domain
# (125MHz axi_aclk from XDMA GT PLL).  These two clock trees are completely
# asynchronous — no common oscillator, no phase relationship.
#
# Error data crossing is functionally safe: static after test_done asserts.
#
# Pin references work in both synthesis and implementation because the
# MIG MMCM primitive is pre-synthesized (OOC IP).
# ============================================================================
set_false_path \
    -from [get_clocks -of_objects [get_pins {u_ddr4_axi4_ip/inst/u_ddr4_infrastructure/gen_mmcme3.u_mmcme_adv_inst/CLKOUT0}]] \
    -to   [get_clocks {sys_clk u_xdma_n_9}]

	
###############################################################################
# User Physical Constraints
###############################################################################

###############################################################################
# Pinout and Related I/O Constraints
###############################################################################
##### SYS RESET###########
#set_property LOC [get_package_pins -filter {PIN_FUNC == IO_T3U_N12_PERSTN0_65}] [get_ports pcie_rstn]

set_property PACKAGE_PIN K22 [get_ports pcie_rstn]
set_property PULLUP true [get_ports pcie_rstn]
#set_property IOSTANDARD LVCMOS18 [get_ports pcie_rstn]
set_property IOSTANDARD LVCMOS33 [get_ports pcie_rstn]


#set_property CONFIG_VOLTAGE 1.8 [current_design]
#set_property CFGBVS GND [current_design]

##### REFCLK_IBUF###########


set_property LOC AF6 [get_ports pcie_clk_p]
set_property LOC AF5 [get_ports pcie_clk_n]

set_property PACKAGE_PIN AN4 [get_ports {pcie_txp[0]}]
set_property PACKAGE_PIN AN3 [get_ports {pcie_txn[0]}]
set_property PACKAGE_PIN AP2 [get_ports {pcie_rxp[0]}]
set_property PACKAGE_PIN AP1 [get_ports {pcie_rxn[0]}]

set_property PACKAGE_PIN AM6 [get_ports {pcie_txp[1]}]
set_property PACKAGE_PIN AM5 [get_ports {pcie_txn[1]}]
set_property PACKAGE_PIN AM2 [get_ports {pcie_rxp[1]}]
set_property PACKAGE_PIN AM1 [get_ports {pcie_rxn[1]}]

set_property PACKAGE_PIN AL4 [get_ports {pcie_txp[2]}]
set_property PACKAGE_PIN AL3 [get_ports {pcie_txn[2]}]
set_property PACKAGE_PIN AK2 [get_ports {pcie_rxp[2]}]
set_property PACKAGE_PIN AK1 [get_ports {pcie_rxn[2]}]

set_property PACKAGE_PIN AK6 [get_ports {pcie_txp[3]}]
set_property PACKAGE_PIN AK5 [get_ports {pcie_txn[3]}]
set_property PACKAGE_PIN AJ4 [get_ports {pcie_rxp[3]}]
set_property PACKAGE_PIN AJ3 [get_ports {pcie_rxn[3]}]
