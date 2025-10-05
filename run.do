# file delete -force .visualizer
 
vlib work
vmap AES_Web_lib work

# Compile
vcom -2008 -quiet -f flist.txt

# Optimise
vopt -spyaccess -access=rw+/.  -debug,livesim +designfile  AES_cpu_top_tb -o AES_cpu_top_tb_vopt 

# Simulate
vsim -visualizer -qbase_tune +no_fastread -qwavedb=+signal+memory+vhdlvariable  AES_cpu_top_tb_vopt 

set StdArithNoWarnings 1

do wave0.do

run 500 ms
simstats
quit -f