@REM Modify comport setting before executing this batchfile
@REM pause
@REM PA15 is connected to RESETN signal
..\..\Efinix_T20_Dev_Board\EfinixLoader\Efinixloader -q -com 5 -setdira 15 0 -d 1
..\..\Efinix_T20_Dev_Board\EfinixLoader\Efinixloader -q -com 5 -setpina 15 0 -d 1
..\..\Efinix_T20_Dev_Board\EfinixLoader\Efinixloader -q -com 5 -setpina 15 1 -d 1