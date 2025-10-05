# UART_CoEmulation

Co-Emulation is a methodology where part of the design is executed in hardware. The reasons are simple, you need more simulation speed. 

<p align="center">
  <img src="coemulate.png"/>
</p>

EDA vendors are working hard to provide faster simulators by adding profilers, parallel simulation, higher level language constructs, optimised behavioural models, etc. but FPGA and ASIC sizes are winning this race. It is not unusual for a regression test to take a week to simulate on a large simulation farm.

Co-Emulation is decades old and you can buy some impressive emulation boxes but you need a healthy EDA budget. In this example I go the extreme simple route and show you that it is relative easy to move part of your (working) design onto an FPGA and communicate with your simulator (Questa Base in this example).

The interface used is slow compared to modern communication speed but never the less the results are good.

There is an official standard called SCI-MI which has been available since 2007, you can [download the standard here](https://accellera.org/downloads/standards/sce-mi). SCI-MI will not be used in this example.

The point of this demo is to show that it is relative easy to move part of your simulation onto an FPGA and the speed advantage it might provide. However, in this particular case a behaviour C-model would most likely be a faster solution (co-simulations vs co-emulation).

## Demo Design

For the demo I will be using an old 128bits AES core I wrote many years ago. Adding this AES core as a CoProcessor to a RISC-V core slowed down the simulation to a crippling speed. This is not surprising as the AES core requires a lot of simulation cycles and it was not written with speed in mind. 

The verification of this core was done by simply comparing the output results to some [NIST published tables](https://csrc.nist.gov/Projects/Cryptographic-Algorithm-Validation-Program/Block-Ciphers#AES) (see nist/ebc_e_m.txt file) 

To run the demo without the co-emulation navigate to the **sim directory** and execute run.bat in a CMD prompt (or Linux terminal).

<p align="center">
  <img src="sim.png"/>
</p>

The simulation will take about half an hour on a modern desktop with Questa Base, the result should be the same as the nist/ebc_e_m.txt file. Note this test is only verifying the encoding part.

```
H:\GitHub\UART_CoEmulation\Simulate>vsim -c -do run.do
Reading pref.tcl

# 2025.1

# do run.do
# ** Warning: (vlib-34) Library already exists at "work".
# Errors: 0, Warnings: 1
# QuestaSim Base Edition-64 vopt 2025.1 Compiler 2025.01 Jan 17 2025
# Start time: 15:53:31 on Sep 27,2025
# vopt AES_ecb_top_tb -o AES_ecb_top_tb_vopt
#
# Top level modules:
#       AES_ecb_top_tb
#
# Analyzing design...
# -- Loading architecture behaviour of AES_ecb_top_tester
# Incremental compilation check found no design-units have changed.
# Optimized design name is AES_ecb_top_tb_vopt
# End time: 15:53:31 on Sep 27,2025, Elapsed time: 0:00:00
# Errors: 0, Warnings: 0
# vsim -qbase_tune AES_ecb_top_tb_vopt
# Start time: 15:53:32 on Sep 27,2025
# //  QuestaSim Base Edition-64
# //  Version 2025.1 win64 Jan 17 2025
# 1
# Note: This testbench may take several hours to complete!
# Note: To complete the Monte Carlo Test, the AES core is iterated 8 million times!
# ****** Start Monte Carlo AES Encrypt test ******
# I=0
# Key=00000000000000000000000000000000
# PT =00000000000000000000000000000000
# CT =C34C052CC0DA8D73451AFE5F03BE297F
#
# I=1
# Key=C34C052CC0DA8D73451AFE5F03BE297F
# PT =C34C052CC0DA8D73451AFE5F03BE297F
# CT =0AC15A9AFBB24D54AD99E987208272E2
#
# .....
#
# I=398
# Key=F306CC6B96FAC8B1D41C34388B216BC4
# PT =D87ADD68CBCAEA46DFFF99AE3723BC94
# CT =2C290AE7C65B6E5BBAA32DE577DBA343
#
# I=399
# Key=DF2FC68C50A1A6EA6EBF19DDFCFAC887
# PT =2C290AE7C65B6E5BBAA32DE577DBA343
# CT =A04377ABE259B0D0B5BA2D40A501971B
#
# ** Failure: ************** End of Test **************
#    Time: 71210066350 ns  Iteration: 0  Process: /aes_ecb_top_tb/I1/line__105 File: AES_top_tester_behaviour.vhd
# Break in Process line__105 at AES_top_tester_behaviour.vhd line 315
# Stopped at AES_top_tester_behaviour.vhd line 315
#
# End time: 10:39:03 on Sep 27,2025, Elapsed time: 0:34:49
# Errors: 1, Warnings: 0
```

## Transaction interface

One of the difficulties with co-emulation is not to find which part of the design is consuming most of the simulation cycles but to find the area which can be separated by a transaction interface. 
You cannot move a clock with all the signals between simulation and the FPGA as it would simply be too slow. You need to wrap the sequence of signals into a transaction (effectively a function call) and move the function call between hardware and software domain. This also means you will loose visibility of the I/O and internal signal, this is not the case with a commercial co-emulation box.

For the AES core the transaction interface is very simple as the core uses a 128bits databus with read/write strobes. 

## Co-Emulation hardware interface

For this example I used a UART to implement the simulator/hardware interface. The reason for doing so is purely simplicity as everybody knows how a UART works and interfacing it to a PC is very simple. In addition, as UART data is now routed over USB the speed can be relative high (at least a few megabits) and the communication is close to error free. Latency is still an issue as it takes quit some time to get the first byte out of PC USB-UART. Also the simulator interface is obviously slow so it is better to do as much processing the C/C++ domain than in the RTL domain. 

For the transaction interface the 128bits vector (databus) is split into 16 bytes and send via the UART to the hardware. For good measure I includes a SYNC byte (0x7E) to mark the start of the frame. No CRC is included as the USB provides error detection and automatic retransmission. When the 17 bytes have been received and stored it is transferred to the AES core and the calculation begins. Once the results is available the core sends the resulting vector back in 17 bytes again started with a SYNC byte.

## Demo Design with Co-Emulation Interface

The demo design was updated with a UART interface. Both the AES core (sim_coemu/aes_ecb_coemu.vhd) and the stimulus block (sim_coemu/AES_ecb_coemu_tester.vhd) now have a UART interface. 

<p align="center">
  <img src="sim_coemu.png"/>
</p>

To simulate the design navigate to the **sim_coemu Directory** in a cmd prompt and execute run.bat. The simulation will take roughly 40 minutes. The stimulus block writes 17 bytes via the UART to the receiving UART on the ECB core. After some time the ECB Core will send the respond back in a 17 bytes frame, the stimulus block will then displays the results (CT).


```
# I=397
# KEY=2B7C11035D3022F70BE3AD96BC02D750
# PT=E83ED303F4B0ABF675C7BBC470B924FE
# CT=D87ADD68CBCAEA46DFFF99AE3723BC94
#
# I=398
# KEY=F306CC6B96FAC8B1D41C34388B216BC4
# PT=D87ADD68CBCAEA46DFFF99AE3723BC94
# CT=2C290AE7C65B6E5BBAA32DE577DBA343
#
# I=399
# KEY=DF2FC68C50A1A6EA6EBF19DDFCFAC887
# PT=2C290AE7C65B6E5BBAA32DE577DBA343
# CT=A04377ABE259B0D0B5BA2D40A501971B
#
# ** Failure: ************** End of Encoding Test **************
#    Time: 38812920387 ns  Iteration: 1  Process: /aes_ecb_coemu_tb/U_TEST/line__79 File: AES_ecb_coemu_tester.vhd
# Break in Process line__79 at AES_ecb_coemu_tester.vhd line 133
# Stopped at AES_ecb_coemu_tester.vhd line 133
#
# End time: 10:43:52 on Sep 27,2025, Elapsed time: 0:39:38
# Errors: 1, Warnings: 0
```

The AES core + UART can now be synthesised.

## Synthesizing the design

For the target hardware we use a low-cost [Efinix T20 Development board](https://github.com/htminuslab/Efinix_T20_Dev_Board). The design requires 21% of the available luts, 8% of the memory blocks and runs at about 40MHz (Push button synthesis). No effort was made to make it run faster.

```
Inputs :  5 / 163 (3.07%)
Outputs:  2 / 347 (0.58%)
Clocks :  1 / 16  (6.25%)
Logic Elements: 4255 / 19728 (21.57%)
Memory Blocks : 16 / 204 (7.84%)

Maximum possible analyzed clocks frequency
      Clock Name        Period (ns)  Frequency (MHz)     Edge
EFX_PLL_V2_inst~CLKOUT0    25.261        39.587         (R-R)
```

You can find the design in the Efinix directory. 

The following pin assignments where used (RESETN=PA15, ENCDEC=PC15):
```
Set resource assignment
design.assign_pkg_pin("CLK","54")
design.assign_pkg_pin("ENCDEC","23")
design.assign_pkg_pin("LED1","29")
design.assign_pkg_pin("LED2","33")
design.assign_pkg_pin("LED3","35")
design.assign_pkg_pin("RESETN","4")
design.assign_pkg_pin("RX","3")
design.assign_pkg_pin("TX","22")
```
The LED's are connected for debugging so that I can see frames are being received and results transmitted back (see sim_coemu/aes_coemu_ctrl.vhd and video at the end).

Before loading the design onto the development board it is always good practice to do "quick" gatelevel simuation.  


<p align="center">
  <img src="sim_coemu_gate.png"/>
</p>


Navigate to the **sim_gate_level directory** in a cmd prompt and execute run.bat. I let it run for about 300ms to get 3 calculations this took more than **2 hours**. The full 400 steps for just the 128bits encode would take more than **12 days!** Note that the PLL contributes a large part of the stimulation time, this is generally the case with PLL/DCM simulation models.

```
# N =  1, M =  86, O = 1, DIV0 =  35, DIV1 =   2, DIV2 =   2
# Using internal feedback
# CLKIN reference clock period = 83.3320 ns (12.00 MHz)
# VCO period = 0.9690 ns (1032.02 MHz)
# PLL period = 0.9690 ns (1032.02 MHz)
# CLKOUT0 period = 33.9142 ns (29.49 MHz), shift = 0.0000 ns
# CLKOUT1 period = 1.9380 ns (516.01 MHz), shift = 0.0000 ns
# CLKOUT2 period = 1.9380 ns (516.01 MHz), shift = 0.0000 ns
# Reached Lock @ 958.32 ns
# 
# I=0
# KEY=00000000000000000000000000000000
# PT=00000000000000000000000000000000
# CT=C34C052CC0DA8D73451AFE5F03BE297F
#
# I=1
# Key=C34C052CC0DA8D73451AFE5F03BE297F
# PT=C34C052CC0DA8D73451AFE5F03BE297F
# CT=0AC15A9AFBB24D54AD99E987208272E2
# 
# I=2
# KEY=C98D5FB63B68C027E88317D8233C5B9D
# PT=0AC15A9AFBB24D54AD99E987208272E2
# CT=A3D43BFFA65D0E80092F67A314857870
# 
# I=3
# KEY=6A5964499D35CEA7E1AC707B37B923ED
# PT=A3D43BFFA65D0E80092F67A314857870

```

## FLI

The final step is to connect the PC UART to the simulator, we can do this with a bit of C-code that implements a basic UART and routes the data to the real PC UART. We use the FLI for this but you can also use the DPI, VPI, PLI, SystemC or even Tcl. The VHDL UART interface looks as follows:

```VHDL
ENTITY uart2par_fli IS
   GENERIC(
		DATACOM : integer := 5);
   PORT( 
      CLK    : in  std_logic;  
      RESETN : in  std_logic;										-- Async active low reset	  
	  DBUSO  : out std_logic_vector(7 downto 0);					-- receive char
	  RD     : in  std_logic;            							-- read strobe, clears RDRF
	  RDRF   : out std_logic;										-- Character available for reading		  
	  DBUSI  : in  std_logic_vector(7 downto 0);					-- transmit char
	  WR     : in  std_logic);            							-- write strobe
END ENTITY uart2par_fli ;


architecture rtl of uart2par_fli is

	attribute foreign : string;
	attribute foreign of rtl: architecture is "cif_init ./uart2par_fli.dll";

begin	
 	assert false report "*** uart2par_fli failure ***" severity failure;	-- never called
end rtl;
```
The operation is simply, on the rising edge of WR the DBUSI data is written to the real PC UART by the FLI. Speed control (for example TDRE) is not required. On the receiving side (real PC UART writes data to simulation) we do need speed control, this is accomplished by the RD strobe. As soon as data is available RDRF signal is asserted and remains asserted until the simulation issues a RD strobe. After the RD strobe the FLI will issue the next byte on the DBUSO bus. 

The FLI code is compiled into a DLL which is loaded by Questa during elaboration. To create the DLL navigate to the fli directory and execute build.bat. This uses the gcc version as supplied with Questa. You can also use mingw64 gcc or Microsoft Visual C++ (requires different commands).

## Final Results

<p align="center">
  <img src="sim_coemu_fli.png"/>
</p>

The prototype board used has 2 UARTs, one is connected to the FPGA(FLI) and is used to transfer the 128bits Key and CT vectors and the second UART is connected to the boards microcontroller and can be used to toggle/change FPGA pins. 

We use the second UART to toggle the RESETN pin (see beginning of the videlo below) and to change the ENCDEC pin. It is probably a nicer solution to incorporate these commands into the first UART but this requires some protocol and byte stuffing to distinguish between data and commands. 

Using the second UART in this case (as it is available on the prototype board) is easier as you can add a bit of Tcl to your script to send the commands from the Questa transcript window or call from your script during simulation. For example, in Questa core run.do file I use:

```TCL
proc reset {} {  
	global com    
    catch {exec H:/GitHub/Efinix_T20_Dev_Board/EfinixLoader/Efinixloader -q -com $com -setdira 15 0 -d 1}
    catch {exec H:/GitHub/Efinix_T20_Dev_Board/EfinixLoader/Efinixloader -q -com $com -setpina 15 0 -d 1}
    catch {exec H:/GitHub/Efinix_T20_Dev_Board/EfinixLoader/Efinixloader -q -com $com -setpina 15 1 -d 1}
}
```
This first changes the pin PA15 to output and then send 2 commands to toggle it. The [T20 Prototype board](https://github.com/htminuslab/Efinix_T20_Dev_Board) has more info on how this is done.

The co-emulation design runs **32x faster** than the RTL simulation which is not bad for a weekend.

<p align="center">
  <img src="results.gif"/>
</p>
<p align="center">
A short run using the co-emulation interface
</p>

## A few notes
- For this example using a behavioural C/C++ Model would probably run even faster than this co-emulation example.
- No AI was used for the FLI code as it made too many mistakes. I guess there isn't much code available to train on. Luckily the FLI manual is pretty good with lots of examples.
- In this example the RTL is processing each received byte, you can improve the speed by letting the C code combine the bytes into a 128bits vector and pass that to the RTL in one go. The rule is to do as much processing in the C/C++ domain as you can.

## License

See the LICENSE file for details.

 
## Notice
All logos, trademarks and graphics used herein are the property of their respective owners.
