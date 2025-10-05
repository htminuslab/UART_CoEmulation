---------------------------------------------------------------------------------------------------
-- Questa UART interface
--
-- Connect 8bits I/O port to PC UART function calls
--
-- https://github.com/htminuslab            
--  
---------------------------------------------------------------------------------------------------
-- Version   Author          Date          Changes
-- 0.1       Hans Tiggeler   28 Sep 2025   
---------------------------------------------------------------------------------------------------
LIBRARY ieee;
USE ieee.std_logic_1164.all;
USE ieee.numeric_std.all;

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
