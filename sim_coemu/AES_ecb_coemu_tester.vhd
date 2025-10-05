-------------------------------------------------------------------------------
--                                                                           --
--  AES86 - VHDL 128bits AES IP Core                                         --
--  Copyright (C) 2004 HT-LAB                                                --
--                                                                           --
-------------------------------------------------------------------------------
--                                                                           --
--  This library is free software; you can redistribute it and/or            --
--  modify it under the terms of the GNU Lesser General Public               --
--  License as published by the Free Software Foundation; either             --
--  version 2.1 of the License, or (at your option) any later version.       --
--                                                                           --
--  This library is distributed in the hope that it will be useful,          --
--  but WITHOUT ANY WARRANTY; without even the implied warranty of           --
--  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU        --
--  Lesser General Public License for more details.                          --
--                                                                           --
--  Full details of the license can be found in the file "copying.txt".      --
--                                                                           --
--  You should have received a copy of the GNU Lesser General Public         --
--  License along with this library; if not, write to the Free Software      --
--  Foundation, Inc., 59 Temple Place, Suite 330, Boston, MA 02111-1307 USA  --
--                                                                           --
-------------------------------------------------------------------------------
--  13/09/2025 Modified for co-simulate, encoding test only!                 --
--  Result should be the same as nist/ecb_e_m.txt                            --
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use ieee.std_logic_textio.all;

ENTITY AES_ecb_coemu_tester IS
	PORT( 
		CLK     : OUT  std_logic;
		TX      : OUT  std_logic;
        RX      : IN   std_logic;
		ENCDEC  : OUT  std_logic;
		SRESETN : OUT  std_logic
   );
END AES_ecb_coemu_tester ;

ARCHITECTURE rtl OF AES_ecb_coemu_tester IS

    signal clk_int : std_logic := '0';
    signal reset_counter : natural := 0;
    
    signal rx_data : std_logic_vector(7 downto 0);
    signal rx_valid : std_logic := '0';
    signal rx_byte_counter : natural range 0 to 16 := 0;
    signal rx_buffer  : std_logic_vector(135 downto 0) := (others => '0'); 	
	signal key_buffer : std_logic_vector(127 downto 0) := (others => '0'); 
	
    signal sync_received : boolean := false;
	
	signal frame_received : std_logic := '0';
    
    constant CLK_PERIOD : time := 33.908 ns; -- 1/29.491MHz ≈ 33.908ns
  --constant CLK_PERIOD : time := 83.333 ns; -- 1/12MHz No PLL
	
    constant UART_BIT_PERIOD : time := 8680 ns; -- 1/115200 ≈ 8.68μs
  --constant UART_BIT_PERIOD : time := 104.1667 us; -- 1/9600
  --constant UART_BIT_PERIOD : time := 833.3334 us; -- 1/1200
	
begin

	clk_int <= NOT clk_int after CLK_PERIOD/2;
    CLK <= clk_int;
	
	process
	begin
		SRESETN <= '0';
		wait for 520 ns;
		wait until rising_edge(clk_int);
		SRESETN <= '1';
		wait;
	end process;

	process
        procedure uart_send_byte(data : std_logic_vector(7 downto 0)) is
        begin           
            TX <= '0';												-- Start bit
            wait for UART_BIT_PERIOD;
            for i in 0 to 7 loop									-- Data bits (LSB first)
                TX <= data(i);
                wait for UART_BIT_PERIOD;
            end loop;               
            TX <= '1';												-- Stop bit
            wait for UART_BIT_PERIOD;
        end procedure;
		variable line_out,NL : line;
    begin
        TX <= '1';
		
        wait until SRESETN = '1';
        wait for 100 us; 											-- Wait for system to stabilize
		
		ENCDEC <= '0';

		for j in 0 to 399 loop										-- Encoding test
			TX <= '1';
			
			writeline(output,NL);			
			
			write(line_out, string'("I=") & to_string(j));
            writeline(output,line_out);			
				
			write(line_out, string'("KEY=") & to_hstring(key_buffer));
            writeline(output,line_out);	

			write(line_out, string'("PT=") & to_hstring(rx_buffer(135 downto 8)));
            writeline(output,line_out);		
						
			uart_send_byte(x"7E");         
			uart_send_byte(key_buffer(127 downto 120));
			uart_send_byte(key_buffer(119 downto 112));
			uart_send_byte(key_buffer(111 downto 104));
			uart_send_byte(key_buffer(103 downto 96));		
			uart_send_byte(key_buffer(95 downto 88));
			uart_send_byte(key_buffer(87 downto 80));		
			uart_send_byte(key_buffer(79 downto 72));
			uart_send_byte(key_buffer(71 downto 64));		
			uart_send_byte(key_buffer(63 downto 56));
			uart_send_byte(key_buffer(55 downto 48));				
			uart_send_byte(key_buffer(47 downto 40));
			uart_send_byte(key_buffer(39 downto 32));
			uart_send_byte(key_buffer(31 downto 24));
			uart_send_byte(key_buffer(23 downto 16));
			uart_send_byte(key_buffer(15 downto 8));
			uart_send_byte(key_buffer(7 downto 0));			
			wait until rising_edge(frame_received);
		end loop;
		
		assert FALSE report "************** End of Encoding Test **************" severity FAILURE;
        wait;
    end process;

    
	process															-- UART Receiver Process (monitors RX input)
        variable rx_bit_counter : natural := 0;
        variable rx_shift_reg : std_logic_vector(7 downto 0);
        variable line_out : line;
    begin
        wait until SRESETN = '1';
        wait for 1 ms; -- Wait for transmission to complete and system to be ready

        
        main_loop: loop
            -- Wait for start bit
            wait until RX = '0';
         
            wait for UART_BIT_PERIOD/2; 							-- Sample in middle of start bit to verify
            if RX /= '0' then										-- Not a start bit
				next main_loop; 
            end if;
            
            for i in 0 to 7 loop									-- Sample data bits (LSB first)
                wait for UART_BIT_PERIOD;
                rx_shift_reg(i) := RX;
            end loop;
                      
            wait for UART_BIT_PERIOD;								-- Sample stop bit
            if RX /= '1' then
                report "UART framing error detected!" severity warning;
            end if;
            
            rx_data <= rx_shift_reg;
            rx_valid <= '1';
            wait for CLK_PERIOD;
            rx_valid <= '0';
            
            -- Process received byte
            if not sync_received then
                if rx_shift_reg = x"7E" then
                    sync_received <= true;
                    rx_byte_counter <= 0;
                end if;
            else
                -- Store received data byte
                rx_buffer(135 - rx_byte_counter*8 downto 128 - rx_byte_counter*8) <= rx_shift_reg;
                
                if rx_byte_counter = 16 then

                    write(line_out, string'("CT=") & to_hstring(rx_buffer(135 downto 8)));
                    writeline(output,line_out);
                    
					key_buffer <= key_buffer XOR rx_buffer(135 downto 8);
				
					frame_received <='1';
					wait for CLK_PERIOD;
					frame_received <='0';
					
					wait for CLK_PERIOD;
					rx_byte_counter <= 0;
					sync_received <= false;
					
					
                    next main_loop;
                else
                    rx_byte_counter <= rx_byte_counter + 1;
                end if;
            end if;
        end loop;
        
        wait;
    end process;

END ARCHITECTURE rtl;

