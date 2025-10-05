vlib work

# Compile
vcom -2008 -quiet -f files.f

# Optimise
vopt AES_ecb_top_tb -o AES_ecb_top_tb_vopt 

# Simulate
vsim -qbase_tune AES_ecb_top_tb_vopt 
set StdArithNoWarnings 1
run -all
simstats
quit -f
