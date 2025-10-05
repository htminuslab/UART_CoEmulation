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
--  13/09/2025 Modified for co-simulate
-------------------------------------------------------------------------------
LIBRARY ieee;
USE ieee.std_logic_1164.all;
USE ieee.numeric_std.all;

ENTITY AES_coemu_ctrl IS
   PORT( 
      CLK        : in  std_logic;
      SRESETN    : in  std_logic;
      data_valid : in  std_logic;
      dout       : in  std_logic_vector (127 downto 0);
      key_valid  : in  std_logic;
      rdrf       : in  std_logic;
      tdre       : in  std_logic;
      uart_dbuso : in  std_logic_vector (7 downto 0);
      din        : out std_logic_vector (127 downto 0);
      ld_data    : out std_logic;
      ld_key     : out std_logic;
      uart_dbusi : out std_logic_vector (7 downto 0);
      wr_uart    : out std_logic;
	  LED1       : out std_logic;
	  LED2       : out std_logic;
	  LED3       : out std_logic
   );
END AES_coemu_ctrl ;


architecture behavioral of AES_coemu_ctrl is

    type state_type is (
        WAIT_SYNC,
		WAIT_RDRF0,
        READ_DATA,
		LOAD_DATA,
        LOOP_HOLD,
		WAIT_KEYVALID,
		WAIT_DATAVALID,
        LOOP_WAIT3,
        SEND_SYNC,
        WAIT_TDRE_LOW,
        WAIT_TDRE_HIGH,
        SEND_DATA,
        WAIT_TX_TDRE_LOW,
        WAIT_TX_TDRE_HIGH
    );   
    signal current_state : state_type;
    
    signal data_reg : std_logic_vector(127 downto 0); 				-- 16 bytes
    signal byte_counter : natural range 0 to 16;
    signal loop_counter : natural range 0 to 9999;
    signal hold_counter : natural range 0 to 4;
    signal tdre_prev : std_logic := '0';

begin

	din <= data_reg when current_state=READ_DATA OR current_state=LOOP_HOLD else dout; -- Load Key/Data or feedback

	process(CLK, SRESETN) is
    begin
        if SRESETN = '0' then
            current_state <= WAIT_SYNC;
            data_reg      <= (others => '0');
            byte_counter  <= 0;
            loop_counter  <= 0;
            tdre_prev     <= '0';
            ld_data       <= '0';
            ld_key        <= '0';
            uart_dbusi    <= (others => '0');
            wr_uart       <= '0';
			LED1          <= '1';									-- Off
			LED2          <= '1';									-- Off
			LED3          <= '1';									-- Off
            
        elsif rising_edge(CLK) then

            tdre_prev <= tdre;
            wr_uart <= '0';
            uart_dbusi <= (others => '0');

            case current_state is
			
				when WAIT_SYNC =>
				    ld_data <= '0';
					ld_key  <= '0';
                    if rdrf = '1' then  						
                        if uart_dbuso = x"7E" then
							LED1 <= NOT LED1;						-- Toggle
							current_state <= WAIT_RDRF0;
							byte_counter  <= 0;
						end if;
					end if;
			
				when WAIT_RDRF0 =>
					
					LED3 <= '0';									-- On
					if rdrf = '0' then
						current_state <= READ_DATA;
					end if;
				 
                when READ_DATA =>
                    if rdrf = '1' then  							-- Store byte in MSB first order
                        data_reg(127 - byte_counter*8 downto 120 - byte_counter*8) <= uart_dbuso;
                        if byte_counter = 15 then						
							ld_key        <= '1';                   
							loop_counter  <= 0;							
                            byte_counter  <= 0;
							hold_counter  <= 4;
							current_state <= LOOP_HOLD;
                        else
                            byte_counter  <= byte_counter + 1;
							current_state <= WAIT_RDRF0;
                        end if;
                    end if;
					
                when LOOP_HOLD => 
					if hold_counter=0 then
						ld_key  <= '0';
						current_state <= WAIT_KEYVALID;
					else
						hold_counter <= hold_counter-1;
					end if;				
                    
                when WAIT_KEYVALID =>
					hold_counter  <= 4;
                    if key_valid='1' then
						current_state <= LOAD_DATA;
					end if;
                    
                when LOAD_DATA =>
					if hold_counter=0 then						
						ld_key  <= '0';						
						current_state <= WAIT_DATAVALID;
					else
						ld_data <= '1';
						hold_counter <= hold_counter-1;
					end if;				
					
                when WAIT_DATAVALID =>
					ld_data <= '0';
                    if data_valid='1' then
						current_state <= LOOP_WAIT3;
					end if;

                when LOOP_WAIT3 =>
					hold_counter  <= 4;
                    if loop_counter = 9999 then
						loop_counter  <= 0;					
                        current_state <= SEND_SYNC;                        
                    else
                        loop_counter  <= loop_counter + 1;					
                        current_state <= LOAD_DATA;
                    end if;
                                   
                when SEND_SYNC =>									-- Send sync character 0x7E
                    uart_dbusi <= x"7E";					
                    wr_uart <= '1';
					LED2 <= NOT LED2;								-- Toggle
                    current_state <= WAIT_TDRE_LOW;
                                   
                when WAIT_TDRE_LOW =>								-- Wait for tdre to go low
                    if tdre = '0' then
                        current_state <= WAIT_TDRE_HIGH;
                    end if;
                                   
                when WAIT_TDRE_HIGH =>								-- Wait for tdre to go high again
                    if tdre = '1' and tdre_prev = '0' then  		-- Rising edge
                        current_state <= SEND_DATA;
                        byte_counter <= 0;
                    end if;
                    
                -- Send data bytes
                when SEND_DATA =>
                    if byte_counter <= 15 then
                        uart_dbusi <= dout(127 - byte_counter*8 downto 120 - byte_counter*8);
                    else
                        uart_dbusi <= "000000" & data_valid & key_valid;
                    end if;
                    wr_uart <= '1';
                    current_state <= WAIT_TX_TDRE_LOW;
                    
                
                when WAIT_TX_TDRE_LOW =>							-- Wait for tdre to go low after transmission
                    if tdre = '0' then
                        current_state <= WAIT_TX_TDRE_HIGH;
                    end if;
                    
                
                when WAIT_TX_TDRE_HIGH =>							-- Wait for tdre to go high again
                    if tdre = '1' and tdre_prev = '0' then  		-- Rising edge
                        if byte_counter = 16 then
							LED3 <= '1';							-- Off
                            current_state <= WAIT_SYNC;
                            byte_counter  <= 0;
                        else
                            byte_counter  <= byte_counter + 1;
                            current_state <= SEND_DATA;
                        end if;
                    end if;
                    
            end case;
        end if;
    end process;

end architecture behavioral;
