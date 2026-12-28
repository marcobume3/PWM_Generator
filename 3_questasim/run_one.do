# Run from 3_questasim directory; argument is module name.
set name $1
vcom -2008 -work work tb/${name}_tb.vhd
vsim -voptargs=+acc work.${name}_tb
set BreakOnAssertion 3
run -all
if {![string equal -nocase [string trim [examine sim:/${name}_tb/passed]] true]} {error "FAIL or incomplete: $name"}
puts "PASS confirmed: $name"
