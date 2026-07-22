


set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]


###################################################################################################
# User Clock/rst Constraints
#################################################################################################






set_property PACKAGE_PIN P24 [get_ports clk_50M_in]




set_property PACKAGE_PIN D24 [get_ports clk_125M_p]
set_property PACKAGE_PIN C24 [get_ports clk_125M_n]



set_property PACKAGE_PIN T25 [get_ports o_CLK_RST]
set_property PACKAGE_PIN M20 [get_ports o_CLK_DATA]
set_property PACKAGE_PIN L20 [get_ports o_CLK_LE]
set_property PACKAGE_PIN T24 [get_ports o_CLK_Clk]

set_property PACKAGE_PIN M21 [get_ports o_TP389]
set_property PACKAGE_PIN R27 [get_ports o_TP388]



#set_property PACKAGE_PIN K27  [get_ports o_rf_tx_sw[0]  ]
#set_property PACKAGE_PIN K26  [get_ports o_rf_tx_bp[0]  ]
#set_property PACKAGE_PIN J25  [get_ports o_rf_tx_sw[1]  ]
#set_property PACKAGE_PIN J24  [get_ports o_rf_tx_bp[1]  ]
#set_property PACKAGE_PIN H26  [get_ports o_rf_tx_sw[2]  ]
#set_property PACKAGE_PIN J26  [get_ports o_rf_tx_bp[2]  ]
#set_property PACKAGE_PIN H24  [get_ports o_rf_tx_sw[3]  ]
#set_property PACKAGE_PIN J23  [get_ports o_rf_tx_bp[3]  ]
#set_property PACKAGE_PIN L27  [get_ports o_rf_tx_sw[4]  ]
#set_property PACKAGE_PIN M27  [get_ports o_rf_tx_bp[4]  ]
#set_property PACKAGE_PIN L24  [get_ports o_rf_tx_sw[5]  ]
#set_property PACKAGE_PIN L23  [get_ports o_rf_tx_bp[5]  ]
#set_property PACKAGE_PIN K25  [get_ports o_rf_tx_sw[6]  ]
#set_property PACKAGE_PIN L25  [get_ports o_rf_tx_bp[6]  ]
#set_property PACKAGE_PIN K23  [get_ports o_rf_tx_sw[7]  ]
#set_property PACKAGE_PIN L22  [get_ports o_rf_tx_bp[7]  ]
#set_property PACKAGE_PIN AN11 [get_ports o_rf_tx_sw[8]  ]
#set_property PACKAGE_PIN AM11 [get_ports o_rf_tx_bp[8]  ]
#set_property PACKAGE_PIN AN12 [get_ports o_rf_tx_sw[9]  ]
#set_property PACKAGE_PIN AM12 [get_ports o_rf_tx_bp[9]  ]
#set_property PACKAGE_PIN AL12 [get_ports o_rf_tx_sw[10] ]
#set_property PACKAGE_PIN AK12 [get_ports o_rf_tx_bp[10] ]
#set_property PACKAGE_PIN AL13 [get_ports o_rf_tx_sw[11] ]
#set_property PACKAGE_PIN AK13 [get_ports o_rf_tx_bp[11] ]
#
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_sw[0]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_bp[0]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_sw[1]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_bp[1]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_sw[2]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_bp[2]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_sw[3]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_bp[3]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_sw[4]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_bp[4]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_sw[5]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_bp[5]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_sw[6]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_bp[6]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_sw[7]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_bp[7]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_sw[8]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_bp[8]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_sw[9]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_bp[9]  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_sw[10] ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_bp[10] ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_sw[11] ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_rf_tx_bp[11] ]
#
#set_property PACKAGE_PIN AF12 [get_ports o_PLL_Txdata ]
#set_property PACKAGE_PIN AJ13 [get_ports i_PLL_MUXOUT ]
#
#set_property PACKAGE_PIN AE11 [get_ports o_PLL_DATA   ]
#set_property PACKAGE_PIN AD11 [get_ports o_PLL_LE     ]
#set_property PACKAGE_PIN AH12 [get_ports o_PLL_Clk    ]
#
#
#set_property IOSTANDARD LVCMOS33 [get_ports o_PLL_Txdata ]
#set_property IOSTANDARD LVCMOS33 [get_ports i_PLL_MUXOUT ]
#
#set_property IOSTANDARD LVCMOS33 [get_ports o_PLL_DATA  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_PLL_LE    ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_PLL_Clk   ]
#
#
#
#set_property PACKAGE_PIN P20 [get_ports i_7044B_gpio1 ]
#set_property PACKAGE_PIN P21 [get_ports o_7044B_gpio2 ]
#
#set_property IOSTANDARD LVCMOS33 [get_ports i_7044B_gpio1 ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_7044B_gpio2 ]
#
#
#
#
#
#set_property PACKAGE_PIN AD10 [get_ports o_if_pa_en[7] ]
#set_property PACKAGE_PIN AD8  [get_ports o_if_pa_en[6] ]
#set_property PACKAGE_PIN AD9  [get_ports o_if_pa_en[5] ]
#set_property PACKAGE_PIN AH8  [get_ports o_if_pa_en[4] ]
#set_property PACKAGE_PIN AH9  [get_ports o_if_pa_en[3] ]
#set_property PACKAGE_PIN AM10 [get_ports o_if_pa_en[2] ]
#set_property PACKAGE_PIN AL10 [get_ports o_if_pa_en[1] ]
#set_property PACKAGE_PIN AP9  [get_ports o_if_pa_en[0] ]
#
#set_property IOSTANDARD LVCMOS33 [get_ports o_if_pa_en[7]]
#set_property IOSTANDARD LVCMOS33 [get_ports o_if_pa_en[6]]
#set_property IOSTANDARD LVCMOS33 [get_ports o_if_pa_en[5]]
#set_property IOSTANDARD LVCMOS33 [get_ports o_if_pa_en[4]]
#set_property IOSTANDARD LVCMOS33 [get_ports o_if_pa_en[3]]
#set_property IOSTANDARD LVCMOS33 [get_ports o_if_pa_en[2]]
#set_property IOSTANDARD LVCMOS33 [get_ports o_if_pa_en[1]]
#set_property IOSTANDARD LVCMOS33 [get_ports o_if_pa_en[0]]
#
#
#set_property PACKAGE_PIN AF10 [get_ports o_DAC_SPI_SCLK 	]
#set_property PACKAGE_PIN AJ9  [get_ports o_DAC_SPI_RESET ]
#set_property PACKAGE_PIN AK8  [get_ports o_DAC_SPI_SDIN 	]
#set_property PACKAGE_PIN AG10 [get_ports o_DAC_SPI_SYNC 	]
#set_property PACKAGE_PIN AM9  [get_ports o_DAC_SPI_LDAC 	]
#set_property PACKAGE_PIN AL8  [get_ports i_DAC_SPI_SDO 	]
#
#set_property IOSTANDARD LVCMOS33 [get_ports o_DAC_SPI_SCLK 	]
#set_property IOSTANDARD LVCMOS33 [get_ports o_DAC_SPI_RESET ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_DAC_SPI_SDIN 	]
#set_property IOSTANDARD LVCMOS33 [get_ports o_DAC_SPI_SYNC 	]
#set_property IOSTANDARD LVCMOS33 [get_ports o_DAC_SPI_LDAC 	]
#set_property IOSTANDARD LVCMOS33 [get_ports i_DAC_SPI_SDO 	]
#
#
#set_property PACKAGE_PIN AJ10 [get_ports i_ARM_SPI_CS   ]
#set_property PACKAGE_PIN AF9  [get_ports i_ARM_SPI_CLK  ]
#set_property PACKAGE_PIN AE8  [get_ports o_ARM_SPI_MISO ]
#set_property PACKAGE_PIN AF8  [get_ports i_ARM_SPI_MOSI ]
#
#set_property PACKAGE_PIN R23  [get_ports i_ARM_IO_0     ]
#set_property PACKAGE_PIN P23  [get_ports i_ARM_IO_1     ]
#set_property PACKAGE_PIN P26  [get_ports o_ARM_IO_2     ]
#set_property PACKAGE_PIN N26  [get_ports o_ARM_IO_3     ]
#
#set_property IOSTANDARD LVCMOS33 [get_ports i_ARM_SPI_CS   ]
#set_property IOSTANDARD LVCMOS33 [get_ports i_ARM_SPI_CLK  ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_ARM_SPI_MISO ]
#set_property IOSTANDARD LVCMOS33 [get_ports i_ARM_SPI_MOSI ]
#
#set_property IOSTANDARD LVCMOS33 [get_ports i_ARM_IO_0     ]
#set_property IOSTANDARD LVCMOS33 [get_ports i_ARM_IO_1     ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_ARM_IO_2     ]
#set_property IOSTANDARD LVCMOS33 [get_ports o_ARM_IO_3     ]
#
#
#
#set_property PACKAGE_PIN N21  [get_ports i_gps_1pps     ]
#set_property IOSTANDARD LVCMOS33 [get_ports i_gps_1pps   ]










# s_clk_100M_freerun removed
#connect_debug_port dbg_hub/clk [get_nets s_clk_100M_freerun]



####################################################################################
# Constraints from file : 'ddr4.xdc'
####################################################################################


####################################################################################
# Constraints from file : 'timing.xdc'
####################################################################################



####################################################################################
# Constraints from file : 'ddr4.xdc'
####################################################################################


####################################################################################
# Constraints from file : 'timing.xdc'
####################################################################################


set_property PACKAGE_PIN AK17 [get_ports c0_sys_clk_p]
set_property PACKAGE_PIN AK16 [get_ports c0_sys_clk_n]

####################################################################################
# Constraints from file : 'ddr4.xdc'
####################################################################################

set_property IOSTANDARD LVDS [get_ports c0_sys_clk_p]
set_property IOSTANDARD LVDS [get_ports c0_sys_clk_n]
create_clock -period 20.000 -name clk_50M_in -waveform {0.000 10.000} [get_ports clk_50M_in]
set_property IOSTANDARD LVCMOS33 [get_ports clk_50M_in]
create_clock -period 8.000 -name clk_125M_p -waveform {0.000 4.000} [get_ports clk_125M_p]
set_property IOSTANDARD LVDS [get_ports clk_125M_p]
set_property IOSTANDARD LVDS [get_ports clk_125M_n]
set_property IOSTANDARD LVCMOS33 [get_ports o_CLK_RST]
set_property IOSTANDARD LVCMOS33 [get_ports o_CLK_DATA]
set_property IOSTANDARD LVCMOS33 [get_ports o_CLK_LE]
set_property IOSTANDARD LVCMOS33 [get_ports o_CLK_Clk]
set_property IOSTANDARD LVCMOS33 [get_ports o_TP389]
set_property IOSTANDARD LVCMOS33 [get_ports o_TP388]
set_false_path -from [get_clocks -of_objects [get_pins u_clocking_top/u_clk_wiz_50M_in/inst/mmcme3_adv_inst/CLKOUT0]] -to [get_clocks -of_objects [get_pins u_clocking_top/u_clk_wiz_50M_in/inst/mmcme3_adv_inst/CLKOUT2]]
set_false_path -from [get_clocks -of_objects [get_pins u_clocking_top/u_clk_wiz_50M_in/inst/mmcme3_adv_inst/CLKOUT0]] -to [get_clocks clk_out4_clk_wiz_50M_in]
set_false_path -from [get_clocks -of_objects [get_pins u_clocking_top/u_clk_wiz_50M_in/inst/mmcme3_adv_inst/CLKOUT2]] -to [get_clocks clk_out4_clk_wiz_50M_in]
set_false_path -from [get_clocks clk_out4_clk_wiz_50M_in] -to [get_clocks -of_objects [get_pins u_clocking_top/u_clk_wiz_50M_in/inst/mmcme3_adv_inst/CLKOUT2]]
set_false_path -from [get_clocks -of_objects [get_pins u_clocking_top/u_clk_wiz_50M_in/inst/mmcme3_adv_inst/CLKOUT0]] -to [get_clocks -of_objects [get_pins u_clocking_top/u_clk_wiz_50M_in/inst/mmcme3_adv_inst/CLKOUT4]]

####################################################################################
# Constraints from file : 'timing.xdc'
####################################################################################

