onerror resume
wave tags  sim
wave update off
wave zoom range 0 110000000
wave group aes_coemu_fli_tb.U_TEST -backgroundcolor #004466
wave add -group aes_coemu_fli_tb.U_TEST aes_coemu_fli_tb.U_TEST.clk_int -tag sim -radix hexadecimal
wave add -group aes_coemu_fli_tb.U_TEST aes_coemu_fli_tb.U_TEST.RESETN -tag sim -radix hexadecimal
wave add -group aes_coemu_fli_tb.U_TEST aes_coemu_fli_tb.U_TEST.rx_buffer -tag sim -radix hexadecimal
wave add -group aes_coemu_fli_tb.U_TEST aes_coemu_fli_tb.U_TEST.key_buffer -tag sim -radix hexadecimal
wave add -group aes_coemu_fli_tb.U_TEST aes_coemu_fli_tb.U_TEST.sync_received -tag sim -radix mnemonic
wave add -group aes_coemu_fli_tb.U_TEST aes_coemu_fli_tb.U_TEST.frame_received -tag sim -radix hexadecimal
wave insertion [expr [wave index insertpoint] + 1]
wave update on
wave top 0
wave marker add {Cursor 1} 200937ns Yellow
