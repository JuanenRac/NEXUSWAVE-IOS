@echo off
REM NEXUSWAVE-IOS. Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>. GPL-3.0-or-later.
cd /d "%~dp0"
swift build
if errorlevel 1 exit /b 1
swift test
if errorlevel 1 exit /b 1
