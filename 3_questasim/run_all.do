onerror {abort}
do compile.do
foreach name {reset_sync input_ctrl display_ctrl pwm_core pwm_top} {
    do run_one.do $name
    quit -sim
}
puts "All five tests passed"
