@echo off
del *.bak *.o *.dll

@ECHO make sure QUESTA_HOME is pointing to the Questa root directory (1 level above win64)
@rem pause
@REM Build DLL
%QUESTA_HOME%\gcc-7.4.0-mingw64vc16\bin\gcc -g -c -Wall -I. -I%QUESTA_HOME%/include comport.c
%QUESTA_HOME%\gcc-7.4.0-mingw64vc16\bin\gcc -g -c -Wall -I. -I%QUESTA_HOME%/include uart2par_fli.c
%QUESTA_HOME%\gcc-7.4.0-mingw64vc16\bin\gcc -shared -lm -o  uart2par_fli.dll uart2par_fli.o comport.o -L%QUESTA_HOME%/win64 -lmtipli

del *.o
copy /Y uart2par_fli.dll ..\sim_coemu_fli
