vlib work
vmap Efinix Efinix

# Compile
#vlog -quiet ../Efinix/outflow/aes_coemu.map.core.v
#vlog -quiet ../Efinix/outflow/aes_coemu.map.peri.v
# For github only
vlog -quiet ../Efinix/aes_coemu.map.core.v
vlog -quiet ../Efinix/aes_coemu.map.peri.v

vcom -2008 -quiet AES_ecb_coemu_tester.vhd
vcom -2008 -quiet aes_ecb_coemu_tb.vhd

# Optimise
vopt -L Efinix AES_ecb_coemu_tb -o AES_ecb_coemu_tb_vopt 

# Simulate
vsim -t ps -L Efinix -qbase_tune AES_ecb_coemu_tb_vopt 
set StdArithNoWarnings 1
# do wave.do

# Long enough....
run 100 ms
simstats
