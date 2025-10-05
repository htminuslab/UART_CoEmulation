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
--  13/09/2025 Modified for co-simulate, default to 115200bps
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
		clk        : IN     std_logic;
		din        : IN     std_logic_vector (127 DOWNTO 0);
		enc_dec    : IN     std_logic;
		ld_data    : IN     std_logic;
		ld_key     : IN     std_logic;
		resetn     : IN     std_logic;
		busy       : OUT    std_logic;
		data_valid : OUT    std_logic;
		dout       : OUT    std_logic_vector (127 DOWNTO 0);
		key_valid  : OUT    std_logic 
	);
	END COMPONENT;
	COMPONENT AES_coemu_ctrl
	PORT (
		CLK        : IN     std_logic;
		SRESETN    : IN     std_logic;
		data_valid : IN     std_logic;
		dout       : IN     std_logic_vector (127 DOWNTO 0);
		key_valid  : IN     std_logic;
		rdrf       : IN     std_logic;
		tdre       : IN     std_logic;
		uart_dbuso : IN     std_logic_vector (7 DOWNTO 0);
		din        : OUT    std_logic_vector (127 DOWNTO 0);
		ld_data    : OUT    std_logic;
		ld_key     : OUT    std_logic;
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


BEGIN

   -- Instance port mappings.
   U_ECB : AES_ecb_top
      PORT MAP (
         clk        => CLK,
         din        => din,
         enc_dec    => ENCDEC,
         ld_data    => ld_data,
         ld_key     => ld_key,
         resetn     => RESETN,
         busy       => OPEN,
         data_valid => data_valid,
         dout       => dout,
         key_valid  => key_valid
      );
   U_SCIMI_CTRL : AES_coemu_ctrl
      PORT MAP (
         CLK        => CLK,
         SRESETN    => RESETN,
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
         --CLK16UART => 192				-- 29.491MHz/9600/16
		 CLK16UART => 16				-- 29.491MHz/115200/16
      )
      PORT MAP (
         CLK    => CLK,
         RESETN => RESETN,
         WR     => wr_uart,
         DBUSO  => uart_dbuso,
         DBUSI  => uart_dbusi,
         RDRF   => rdrf,
         TDRE   => tdre,
         TX     => TX,
         RX     => RX
      );

END struct;
