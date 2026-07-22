
# ====================================================================
# AD9083 JESD Constraints — only active when AD9083_JESD is defined
# Disable this file (right-click → Disable File) if JESD is not used
# ====================================================================
# Set Reference to 250MHz by default
create_clock -period 4.000 -name jesd204_rx_refclk [get_ports i_jesd_clk_p]

set_property PACKAGE_PIN K6 [get_ports i_jesd_clk_p]
set_property PACKAGE_PIN K5 [get_ports i_jesd_clk_n]


# Set Device Clock  375 MHz
create_clock -period 2.667 -name jesd204_rx_glblclk [get_ports i_glblclk_p]

set_property PACKAGE_PIN E16 [get_ports i_glblclk_p]
set_property PACKAGE_PIN D16 [get_ports i_glblclk_n]

set_property IOSTANDARD LVDS [get_ports i_glblclk_p]
set_property IOSTANDARD LVDS [get_ports i_glblclk_n]


# Set DRP Clock to 100MHz
#create_clock -period 10.000 -name jesd204_rx_drpclk [get_ports drpclk]

# Set AXI-Lite Clock to 100.0MHz by default
#create_clock -period 10.000 -name jesd204_rx_axi_aclk [get_ports s_axi_aclk]

# At linerates > 12.5Gb/s the succesful capture of SYSREF poses a system design issue that must be overcome.
# The recomended approach, to ensure the successful capture of SYSREF, is to run the report_datasheet command
# in Vivado to obtain the required setup and hold timing values of SYSREF relative to the clock used to capture 
# it (refclk or core_clk) and adjust the output delay of the clock generator tha is used to generate SYSREF
# to match. See PG066 for  an illustrated example of the setup and hold timings

########################
# Waivers
########################
#
# CDC-11
#
create_waiver -quiet -user JESD204 -type CDC -id CDC-11 -description {It is safe to feed the same reset to both TX and RX channels in the PHY when the clock domains are tied} \
  -from [get_pins -filter {REF_PIN_NAME=~C}   -of [get_cells -hier -filter {name=~*stretch_reg*}] ] \
  -to   [get_pins -filter {REF_PIN_NAME=~PRE} -of [get_cells -hier -filter {name=~*xpm_cdc_async_rst_inst/arststages_ff_reg[0]}] ]


################################################################################################
#bank228  JESD  PHY1 X1Y4
################################################################################################
set_property PACKAGE_PIN E4 [get_ports {i_jesd_rxp[0]}]
set_property PACKAGE_PIN E3 [get_ports {i_jesd_rxn[0]}]

set_property PACKAGE_PIN D2 [get_ports {i_jesd_rxp[1]}]
set_property PACKAGE_PIN D1 [get_ports {i_jesd_rxn[1]}]

set_property PACKAGE_PIN B2 [get_ports {i_jesd_rxp[2]}]
set_property PACKAGE_PIN B1 [get_ports {i_jesd_rxn[2]}]

set_property PACKAGE_PIN A4 [get_ports {i_jesd_rxp[3]}]
set_property PACKAGE_PIN A3 [get_ports {i_jesd_rxn[3]}]




set_property PACKAGE_PIN G9  [get_ports {o_jesd_rx_sync_p}]
set_property PACKAGE_PIN F9  [get_ports {o_jesd_rx_sync_n}]

set_property IOSTANDARD LVDS [get_ports {o_jesd_rx_sync_p}]
set_property IOSTANDARD LVDS [get_ports {o_jesd_rx_sync_n}]

set_property PACKAGE_PIN Y23  [get_ports i_jesd_rx_sysref_p]
set_property PACKAGE_PIN AA23 [get_ports i_jesd_rx_sysref_n]

set_property IOSTANDARD LVDS [get_ports i_jesd_rx_sysref_p]
set_property IOSTANDARD LVDS [get_ports i_jesd_rx_sysref_n]



set_property PACKAGE_PIN G10 [get_ports {o_jesd_rx_trig_p}]
set_property PACKAGE_PIN F10 [get_ports {o_jesd_rx_trig_n}]

set_property IOSTANDARD LVDS [get_ports {o_jesd_rx_trig_p}]
set_property IOSTANDARD LVDS [get_ports {o_jesd_rx_trig_n}]


set_property PACKAGE_PIN T22 [get_ports o_9083_rstn]
set_property IOSTANDARD LVCMOS18 [get_ports o_9083_rstn]
