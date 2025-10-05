@REM Encode(0) Decode(1) is connected to PC15 (GPIO04, Pin 23)
..\..\Efinix_T20_Dev_Board\EfinixLoader\Efinixloader -q -com 5 -setdirc 15 0 -d 1
..\..\Efinix_T20_Dev_Board\EfinixLoader\Efinixloader -q -com 5 -setpinc 15 0 -d 1
@REM ..\..\Efinix_T20_Dev_Board\EfinixLoader\Efinixloader -q -com 5 -setpina 15 1