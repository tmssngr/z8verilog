@echo off
setlocal

rem Use the tools from PATH, or initialize them from OSS_CAD_SUITE.
where yosys >nul 2>&1
if not errorlevel 1 goto :tools_ready

if not defined OSS_CAD_SUITE (
    echo Yosys was not found in PATH and OSS_CAD_SUITE is not set.
    exit /b 1
)

call "%OSS_CAD_SUITE%\environment.bat"
if errorlevel 1 (
    echo Failed to initialize OSS CAD Suite from "%OSS_CAD_SUITE%".
    exit /b 1
)

:tools_ready

set variant=es40_hdmi
rem Build from src so includes and ROM initialization files resolve correctly.
pushd "%~dp0src" || exit /b 1
if not exist "..\build" mkdir "..\build"
if errorlevel 1 goto :error
if exist "..\build\project.fs" del "..\build\project.fs"
if exist "..\build\project.fs" goto :error

yosys -l ../build/jtc_%variant%-synth.log -p "read_verilog -sv -I. SoC_%variant%.v top_%variant%.v gowin_rpll/gowin_rpll.v display_signal.v hdmi.v; synth_gowin -top top -json ../build/jtc_%variant%-synth.json"
if errorlevel 1 goto :error

nextpnr-himbaechel --json ..\build\jtc_%variant%-synth.json --write ..\build\jtc_%variant%-pnr.json --device GW1NR-LV9QN88PC6/I5 --vopt family=GW1N-9C --vopt cst=../build/jtc_%variant%.cst --pre-pack constraints_%variant%.py --freq 25.2 --log ..\build\jtc_%variant%-pnr.log
if errorlevel 1 goto :error

gowin_pack -d GW1N-9C -o ..\build\project.fs ..\build\jtc_%variant%-pnr.json
if errorlevel 1 goto :error

popd
echo.
echo Bitstream ready: "%~dp0build\project.fs"
echo Run flash_sram.cmd for a temporary SRAM load.
echo Run flash_embedded_flash.cmd to program embedded flash.
exit /b 0

:error
if exist "..\build\project.fs" del "..\build\project.fs"
popd
echo Build failed.
exit /b 1
