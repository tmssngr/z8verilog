@echo off
setlocal

:repeat
pushd "%~dp0"
cls
call "%~dp0simulate.cmd"
set RESULT=%ERRORLEVEL%
popd
if not "%RESULT%"=="0" (
    echo.
    echo Simulation failed with exit code %RESULT%.
)

pause
goto :repeat
