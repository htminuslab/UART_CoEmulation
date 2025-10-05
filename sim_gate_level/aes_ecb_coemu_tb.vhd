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
--  13/09/2025 Modified for co-simulate
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

ENTITY AES_ecb_coemu_tb IS
END AES_ecb_coemu_tb ;

ARCHITECTURE struct OF AES_ecb_coemu_tb IS

   -- Architecture declarations

   -- Internal signal declarations
   SIGNAL CLK     : std_logic;
   SIGNAL ENCDEC  : std_logic;
   SIGNAL RX      : std_logic;
   SIGNAL RESETN  : std_logic;
   SIGNAL TX      : std_logic;


   -- Component Declarations
   COMPONENT AES_ecb_coemu
   PORT (
      CLK     : IN  std_logic;
      ENCDEC  : IN  std_logic;
      RX      : IN  std_logic;
      RESETN  : IN  std_logic;
      TX      : out std_logic;
	  LED1    : out std_logic;
	  LED2    : out std_logic;
	  LED3    : out std_logic
   );
   END COMPONENT;
   COMPONENT AES_ecb_coemu_tester
   PORT (
      RX      : IN     std_logic;
      CLK     : OUT    std_logic;
      ENCDEC  : OUT    std_logic;
      SRESETN : OUT    std_logic;
      TX      : OUT    std_logic
   );
   END COMPONENT;

BEGIN

   -- Instance port mappings.
   U_DUT : AES_ecb_coemu
      PORT MAP (
         CLK     => CLK,
         ENCDEC  => ENCDEC,
         RX      => RX,
         RESETN  => RESETN,
         TX      => TX
      );
   U_TEST : AES_ecb_coemu_tester
      PORT MAP (
         CLK     => CLK,
         TX      => RX,
         RX      => TX,
         ENCDEC  => ENCDEC,
         SRESETN => RESETN
      );

END struct;
