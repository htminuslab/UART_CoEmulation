-------------------------------------------------------------------------------
--                                                                           --
--  AES86 - VHDL 128bits AES IP Core                                         --
--  Copyright (C) 2005 HT-LAB                                                --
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
--  Top level + Efinix PLL                                                   --
--  Baudrate is 115200                                                         --
-------------------------------------------------------------------------------
LIBRARY ieee;
USE ieee.std_logic_1164.all;
USE ieee.std_logic_arith.all;
USE ieee.numeric_std.all;

ENTITY AES_ecb_coemu IS
   PORT( 
      CLK     : in  std_logic;
      ENCDEC  : in  std_logic;
      RX      : in  std_logic;
      RESETN  : in  std_logic;
      TX      : out std_logic;
	  LED1    : out std_logic;
	  LED2    : out std_logic;
	  LED3    : out std_logic
   );
END AES_ecb_coemu ;


ARCHITECTURE struct OF AES_ecb_coemu IS

	-- Architecture declarations
	
	-- Internal signal declarations
	SIGNAL data_valid : std_logic;
	SIGNAL din        : std_logic_vector(127 DOWNTO 0);
	SIGNAL dout       : std_logic_vector(127 DOWNTO 0);
	SIGNAL key_valid  : std_logic;
	SIGNAL ld_data    : std_logic;
	SIGNAL ld_key     : std_logic;
	SIGNAL rdrf       : std_logic;
	SIGNAL tdre       : std_logic;
	SIGNAL uart_dbusi : std_logic_vector(7 DOWNTO 0);
	SIGNAL uart_dbuso : std_logic_vector(7 DOWNTO 0);
	SIGNAL wr_uart    : std_logic;
	
	
	-- Component Declarations
	COMPONENT AES_ecb_top
	PORT (
		clk        : IN     std_logic ;
		din        : IN     std_logic_vector (127 DOWNTO 0);
		enc_dec    : IN     std_logic ;
		ld_data    : IN     std_logic ;
		ld_key     : IN     std_logic ;
		resetn     : IN     std_logic ;
		busy       : OUT    std_logic ;
		data_valid : OUT    std_logic ;
		dout       : OUT    std_logic_vector (127 DOWNTO 0);
		key_valid  : OUT    std_logic 
	);
	END COMPONENT;
	COMPONENT AES_coemu_ctrl
	PORT (
		CLK        : IN     std_logic ;
		SRESETN    : IN     std_logic ;
		data_valid : IN     std_logic ;
		dout       : IN     std_logic_vector (127 DOWNTO 0);
		key_valid  : IN     std_logic ;
		rdrf       : IN     std_logic ;
		tdre       : IN     std_logic ;
		uart_dbuso : IN     std_logic_vector (7 DOWNTO 0);
		din        : OUT    std_logic_vector (127 DOWNTO 0);
		ld_data    : OUT    std_logic ;
		ld_key     : OUT    std_logic ;
		uart_dbusi : OUT    std_logic_vector (7 DOWNTO 0);
		wr_uart    : OUT    std_logic;
	    LED1       : out    std_logic;
	    LED2       : out    std_logic;
	    LED3       : out    std_logic	
	);
	END COMPONENT;
	COMPONENT uart
	GENERIC (
		CLK16UART : integer := 313
	);
	PORT (
		CLK    : IN     std_logic;
		DBUSI  : IN     std_logic_vector (7 DOWNTO 0);
		RX     : IN     std_logic;
		RESETN : IN     std_logic;
		WR     : IN     std_logic;
		DBUSO  : OUT    std_logic_vector (7 DOWNTO 0);
		RDRF   : OUT    std_logic;
		TDRE   : OUT    std_logic;
		TX     : OUT    std_logic
	);
	END COMPONENT;
   
   
	component EFX_PLL_V2 is
	generic ( N, M, O        : integer := 1;
			  CLKOUT0_DIV    : integer := 1;
			  CLKOUT1_DIV    : integer := 1;
			  CLKOUT2_DIV    : integer := 1;
			  CLKOUT0_PHASE  : integer := 0;
			  CLKOUT1_PHASE  : integer := 0;
			  CLKOUT2_PHASE  : integer := 0;
			  FEEDBACK_CLK   : string := "INTERNAL";
			  FEEDBACK_MODE  : string := "INTERNAL";
			  REFCLK_FREQ    : real := 25.0);
	port ( CLKOUT0, CLKOUT1, CLKOUT2, LOCKED : out std_logic;
		   RSTN, FBK                         : in  std_logic;
		   CLKIN                             : in  std_logic_vector(3 downto 0);
		   CLKSEL                            : in  std_logic_vector(1 downto 0));
	end component EFX_PLL_V2;
   
   	signal CLKOUT0_s     : std_logic;
	signal LOCK_s        : std_logic;	-- PLL lock used as reset

BEGIN

    -----------------------------------------------------------------------------------------------
    -- PLL to generate 100MHz from 12MHz input clock, requires Unified netlist mode
	-- Also don't use Interface Designer until after the first run, then correct pin numbers on the 
	-- second run.
    -----------------------------------------------------------------------------------------------
    EFX_PLL_V2_inst : EFX_PLL_V2					
	generic map (
		M => 86,
		N => 1,
		O => 1,
		CLKOUT0_DIV   => 35,
		CLKOUT1_DIV   => 2,
		CLKOUT2_DIV   => 2,
		CLKOUT0_PHASE => 0,
		CLKOUT1_PHASE => 0,
		CLKOUT2_PHASE => 0,
		FEEDBACK_CLK  => "INTERNAL",
		FEEDBACK_MODE => "INTERNAL",
		REFCLK_FREQ   => 12.0	
	)
	port map (
		CLKOUT0 => CLKOUT0_s,             
		CLKOUT1 => open,
		CLKOUT2 => open,
		LOCKED  => LOCK_s,
		RSTN    => RESETN,
		FBK     => '0',
		CLKIN   => "000"&CLK,
		CLKSEL  => "00"
	);


   -- Instance port mappings.
   U_ECB : AES_ecb_top
      PORT MAP (
         clk        => CLKOUT0_s,
         din        => din,
         enc_dec    => ENCDEC,
         ld_data    => ld_data,
         ld_key     => ld_key,
         resetn     => LOCK_s,
         busy       => OPEN,
         data_valid => data_valid,
         dout       => dout,
         key_valid  => key_valid
      );
   U_COEMU_CTRL : AES_coemu_ctrl
      PORT MAP (
         CLK        => CLKOUT0_s,
         SRESETN    => LOCK_s,
         data_valid => data_valid,
         dout       => dout,
         key_valid  => key_valid,
         rdrf       => rdrf,
         tdre       => tdre,
         uart_dbuso => uart_dbuso,
         din        => din,
         ld_data    => ld_data,
         ld_key     => ld_key,
         uart_dbusi => uart_dbusi,
         wr_uart    => wr_uart,
		 LED1       => LED1,
		 LED2       => LED2,
		 LED3       => LED3
      );
   U_UART : uart
      GENERIC MAP (
         -- CLK16UART => 192				-- 29.491MHz/9600/16
		 CLK16UART => 16				-- 29.491MHz/115200/16
         -- CLK16UART => 1536				-- 29.491MHz/1200/16
      )
      PORT MAP (
         CLK    => CLKOUT0_s,
         RESETN => LOCK_s,
         WR     => wr_uart,
         DBUSO  => uart_dbuso,
         DBUSI  => uart_dbusi,
         RDRF   => rdrf,
         TDRE   => tdre,
         TX     => TX,
         RX     => RX
      );

END struct;
