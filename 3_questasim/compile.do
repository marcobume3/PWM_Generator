# Run from 3_questasim directory.
if {![file isdirectory work]} {vlib work}
vmap work work
foreach f {pwm_pkg reset_sync input_ctrl pwm_core display_ctrl pwm_top} {vcom -2008 -work work ../2_vhdl/$f.vhd}
