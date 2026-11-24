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

if not exist "%~dp0build\project.fs" (
    echo Bitstream not found: "%~dp0build\project.fs"
    echo Run a build script first.
    exit /b 1
)

echo Programming embedded flash (retained after power-off)...
openFPGALoader -b tangnano9k -f "%~dp0build\project.fs"
exit /b %errorlevel%
