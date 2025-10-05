echo "Commmand comport set to COM5"
set com 5
proc reset {} {  
	global com    
    catch {exec H:/GitHub/Efinix_T20_Dev_Board/EfinixLoader/Efinixloader -q -com $com -setdira 15 0 -d 1}
    catch {exec H:/GitHub/Efinix_T20_Dev_Board/EfinixLoader/Efinixloader -q -com $com -setpina 15 0 -d 1}
    catch {exec H:/GitHub/Efinix_T20_Dev_Board/EfinixLoader/Efinixloader -q -com $com -setpina 15 1 -d 1}
}
proc encode {} {
	global com  
    catch {exec H:/GitHub/Efinix_T20_Dev_Board/EfinixLoader/Efinixloader -q -com $com -setdirc 15 0 -d 1}
	catch {exec H:/GitHub/Efinix_T20_Dev_Board/EfinixLoader/Efinixloader -q -com $com -setpinc 15 0 -d 1}
}
proc decode {} {
	global com  
    catch {exec H:/GitHub/Efinix_T20_Dev_Board/EfinixLoader/Efinixloader -q -com $com -setdirc 15 0 -d 1}
	catch {exec H:/GitHub/Efinix_T20_Dev_Board/EfinixLoader/Efinixloader -q -com $com -setpinc 15 1 -d 1}
}

vlib work

# Compile
vcom -2008 -quiet aes_coemu_tester_fli.vhd
vcom -2008 -quiet ../fli/uart2par_fli.vhd
vcom -2008 -quiet aes_coemu_fli_tb.vhd

# Optimise
vopt -debug,livesim +designfile  AES_coemu_fli_tb -o AES_coemu_fli_tb_vopt 

# Simulate
vsim -qwavedb=+signal+memory+vhdlvariable AES_coemu_fli_tb_vopt 
#vsim AES_coemu_fli_tb_vopt 
set StdArithNoWarnings 1
do wave0.do

echo "Available commands: toggle_reset, enable_encode, enable_decode"

#run -all
#simstats

