

#set_false_path -from [get_ports s_sys_rst]

# jesd204_rx_glblclk removed — JESD module no longer in design
#set_false_path -from [get_clocks -of_objects [get_pins u_clocking_top/u_clk_wiz_50M_in/inst/mmcme3_adv_inst/CLKOUT0]] -to [get_clocks jesd204_rx_glblclk]
#set_false_path -from [get_clocks -of_objects [get_pins u_clocking_top/u_clk_wiz_125M_in/inst/mmcme3_adv_inst/CLKOUT0]] -to [get_clocks jesd204_rx_glblclk]

# sys_rst_reg_replica_5 removed
#set_false_path -from [get_pins u_clocking_top/sys_rst_reg_replica_5/C]





####################################################################################
# Constraints from file : 'bd_c89f_microblaze_I_0.xdc'
####################################################################################

set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]


####################################################################################
# Constraints from file : 'bd_c89f_microblaze_I_0.xdc'
####################################################################################


set_false_path -from [get_clocks -of_objects [get_pins u_clocking_top/u_clk_wiz_50M_in/inst/mmcme3_adv_inst/CLKOUT4]] -to [get_clocks -of_objects [get_pins u_ddr4_axi4_ip/inst/u_ddr4_infrastructure/gen_mmcme3.u_mmcme_adv_inst/CLKOUT0]]
set_false_path -from [get_clocks -of_objects [get_pins u_ddr4_axi4_ip/inst/u_ddr4_infrastructure/gen_mmcme3.u_mmcme_adv_inst/CLKOUT0]] -to [get_clocks -of_objects [get_pins u_clocking_top/u_clk_wiz_50M_in/inst/mmcme3_adv_inst/CLKOUT2]]

# ---------------------------------------------------------------------------
# CDC: error-log capture registers, DDR UI clock (300MHz) -> PCIe AXI clock
# (125MHz).  u_ddr_reorder_test/first_err_* registers are static after
# test_done asserts, and test_done crosses into the PCIe domain through a
# 3-FF synchronizer before any AXI-Lite read, so these paths are safe to
# cut.  (Fixes 79 failing endpoints, WNS -2.375ns, impl_1 @2026-07-20.)
# NOTE: constrain by destination CELLS, not "get_clocks pcie_axi_aclk" —
# that generated clock is created by the XDMA IP's own XDC and does not
# exist yet when this file is evaluated (CRITICAL WARNING 12-4739).
# ---------------------------------------------------------------------------
set_false_path -from [get_clocks -of_objects [get_pins u_ddr4_axi4_ip/inst/u_ddr4_infrastructure/gen_mmcme3.u_mmcme_adv_inst/CLKOUT0]] -to [get_cells {u_pcie/u_error_log/*}]

####################################################################################
# Constraints from file : 'bd_c89f_microblaze_I_0.xdc'
####################################################################################

set_property C_CLK_INPUT_FREQ_HZ 300000000 [get_debug_cores dbg_hub]
set_property C_ENABLE_CLK_DIVIDER false [get_debug_cores dbg_hub]
set_property C_USER_SCAN_CHAIN 1 [get_debug_cores dbg_hub]
# clk net removed — use actual clock net name
#connect_debug_port dbg_hub/clk [get_nets clk]
