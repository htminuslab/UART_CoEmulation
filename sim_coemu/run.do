vlib work

# Compile
vcom -2008 -quiet -f files.f

# Optimise
#vopt -debug,livesim +designfile  AES_ecb_coemu_tb -o AES_ecb_coemu_tb_vopt 
vopt AES_ecb_coemu_tb -o AES_ecb_coemu_tb_vopt 

# Simulate
#vsim -qwavedb=+signal+memory+vhdlvariable  AES_ecb_coemu_tb_vopt 
vsim -quiet AES_ecb_coemu_tb_vopt 

set StdArithNoWarnings 1
#do wave0.do
run -all
simstats
quit -f

