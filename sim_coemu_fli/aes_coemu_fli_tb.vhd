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
--  13/09/2025 Modified for co-simulate using the FLI                        --
-------------------------------------------------------------------------------
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY AES_coemu_fli_tb IS
	GENERIC(DATACOM : integer := 3);								-- comport connected to IP core
END AES_coemu_fli_tb ;

ARCHITECTURE struct OF AES_coemu_fli_tb IS

    -- Internal signal declarations
    SIGNAL CLK    : std_logic;
    SIGNAL ENCDEC : std_logic;
    SIGNAL RESETN : std_logic;
    SIGNAL TXCLK  : std_logic:='0';
	SIGNAL DBUSO  : std_logic_vector(7 downto 0);
	SIGNAL RD     : std_logic;
	SIGNAL RDRF   : std_logic;
	SIGNAL DBUSI  : std_logic_vector(7 downto 0);
	SIGNAL WR     : std_logic;
	
	
	--constant BIT_PERIOD : time := 8680 ns; 						-- 1/115200 ≈ 8.68μs    
    constant BIT_PERIOD : time := 833.3334 us; 						-- 1/1200
	
	-- Component Declarations
    COMPONENT AES_coemu_tester_fli
    PORT (
       CLK     : OUT std_logic;       
       RESETN  : OUT std_logic;
	   ENCDEC  : OUT std_logic;
       DBUSI   : IN  std_logic_vector(7 downto 0);
	   DBUSO   : OUT std_logic_vector(7 downto 0);					-- receive char
	   RD      : OUT std_logic;            							-- read strobe, clears RDRF
	   RDRF    : IN  std_logic;										-- Character available for reading	
	   WR      : OUT std_logic);            						-- write strobe	   
    END COMPONENT;
    
    COMPONENT uart2par_fli
	   GENERIC(
		  DATACOM : integer := 3);
    PORT (
       CLK    : IN  std_logic;  
       RESETN : IN  std_logic;										-- Async active low reset	 
       DBUSO  : OUT std_logic_vector(7 downto 0);					-- receive char
	   RD     : IN  std_logic;            							-- read strobe, clears RDRF
	   RDRF   : OUT std_logic;										-- Character available for reading		  
	   DBUSI  : IN  std_logic_vector(7 downto 0);					-- transmit char
	   WR     : IN  std_logic);            							-- write strobe
    END COMPONENT;
   	
BEGIN

	TXCLK <= NOT TXCLK after BIT_PERIOD/2;							-- Clock generation 115200
   
    U_TEST : AES_coemu_tester_fli
      PORT MAP (
         CLK    => CLK,    
         RESETN => RESETN, 
	     ENCDEC => ENCDEC,
         DBUSI  => DBUSO,  
	     DBUSO  => DBUSI,  
	     RD     => RD,     
	     RDRF   => RDRF,   
	     WR     => WR);     
		 
	U_FLI : uart2par_fli
	  GENERIC MAP (
	     DATACOM => DATACOM		
	  )
      PORT MAP (
         CLK    => CLK,
         RESETN => RESETN,
		 DBUSO  => DBUSO,											-- receive char
		 RD     => RD,												-- read strobe, clears RDRF
		 RDRF   => RDRF,											-- Character available for reading		  
		 DBUSI  => DBUSI,											-- transmit char
		 WR     => WR);

END struct;
