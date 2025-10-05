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
--  13/09/2025 Modified for co-simulate                                      --
--  Result should be the same as nist/ecb_e_m.txt,nist/ecb_d_m.txt,          --
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use ieee.std_logic_textio.all;

ENTITY AES_coemu_tester_fli IS
	PORT( 
       CLK     : OUT std_logic;       
       RESETN  : OUT std_logic;
	   ENCDEC  : OUT std_logic;
       DBUSO   : OUT std_logic_vector(7 downto 0);
	   DBUSI   : IN  std_logic_vector(7 downto 0);					-- receive char
	   RD      : OUT  std_logic;            						-- read strobe, clears RDRF
	   RDRF    : IN std_logic;										-- Character available for reading	
	   WR      : OUT  std_logic);            						-- write strobe	  
END AES_coemu_tester_fli ;

ARCHITECTURE rtl OF AES_coemu_tester_fli IS

    signal clk_int : std_logic := '0';
    signal reset_counter : natural := 0;
    
    signal rx_data : std_logic_vector(7 downto 0);
    signal rx_valid : std_logic := '0';
    signal cnt : natural range 0 to 16 := 0;
    signal rx_buffer  : std_logic_vector(135 downto 0) := (others => '0'); 	
	signal key_buffer : std_logic_vector(127 downto 0) := (others => '0'); 
	
    signal sync_received : boolean := false;	
	signal frame_received : std_logic := '0';
    
	
    type rx_state_type is (WAIT_SYNC,READ_DATA,NEXT_BYTE,DISP_FRAME);   
    signal rx_state : rx_state_type;	
	
	
    constant CLK_PERIOD : time := 33.908 ns; -- 1/29.491MHz ≈ 33.908ns
  --constant CLK_PERIOD : time := 83.333 ns; -- 1/12MHz No PLL
	
  --constant UART_BIT_PERIOD : time := 8680 ns; -- 1/115200 ≈ 8.68μs
  --constant UART_BIT_PERIOD : time := 104.1667 us; -- 1/9600
	constant UART_BIT_PERIOD : time := 833.3334 us; -- 1/1200
	
begin

	clk_int <= NOT clk_int after CLK_PERIOD/2;
    CLK <= clk_int;
	
	process
	begin
		RESETN <= '0';
		wait for 520 ns;
		RESETN <= '1';
		wait;
	end process;

	process
        procedure uart_send_byte(data : std_logic_vector(7 downto 0)) is
        begin           
			DBUSO <= data;
			wait until rising_edge(CLK);			
			WR    <= '1';
			wait until rising_edge(CLK);
			WR    <= '0';			
        end procedure;
		variable line_out,NL : line;
    begin
		ENCDEC <= '0';												-- Encoding test (external command to prototype board)
        DBUSO  <= (others => '0');
		WR     <= '0';
  	    wait until RESETN = '1';
        wait for 100 us; 											-- Wait for system to stabilise
		
		for j in 0 to 399 loop										-- NIST results

			writeline(output,NL);			
			
			write(line_out, string'("I=") & to_string(j));
            writeline(output,line_out);			
				
			write(line_out, string'("KEY=") & to_hstring(key_buffer));
            writeline(output,line_out);	

			write(line_out, string'("PT=") & to_hstring(rx_buffer(127 downto 0)));
            writeline(output,line_out);	
			
			wait until rising_edge(CLK);			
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
			wait until rising_edge(frame_received);					-- CT key received
		end loop;
		
		assert FALSE report "************** End of Encoding Test **************" severity FAILURE;
        wait;
    end process;


	process(CLK, RESETN) is
		variable line_out : line;
    begin
        if RESETN = '0' then
			sync_received <= false;
			cnt <= 0;
            rx_state <= WAIT_SYNC;  
			RD <= '0';			
        elsif rising_edge(CLK) then
			sync_received <= false;
			frame_received <= '0';
			RD <= '0';
			case rx_state is
                when WAIT_SYNC =>
					if RDRF='1' then
						RD <= '1';
						if DBUSI=X"7E" then
							sync_received <= true;
							cnt <= 0;
							rx_state <= READ_DATA;  
						end if;
					end if;
					
				when READ_DATA =>	
					if RDRF='1' then
						RD <= '1';
						rx_buffer(135 - cnt*8 downto 128 - cnt*8) <= DBUSI;
						if cnt = 16 then							
							rx_state <= DISP_FRAME;  
						else
							rx_state <= NEXT_BYTE;  
						end if;						
					end if;
				
				when NEXT_BYTE =>				
					cnt <= cnt + 1;
					rx_state <= READ_DATA; 

				when DISP_FRAME =>
					write(line_out, string'("CT=") & to_hstring(rx_buffer(127 downto 0)));
					writeline(output,line_out);
					key_buffer <= key_buffer XOR rx_buffer(127 downto 0);
					frame_received <= '1';
					rx_state <= WAIT_SYNC;  				
						
            end case;
        end if;
    end process;
    
END ARCHITECTURE rtl;
