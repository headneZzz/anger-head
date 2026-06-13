@echo off
setlocal
set GODOT="D:\Programs\Godot_v4.6.3-stable\Godot_v4.6.3-stable_win64_console.exe"
set PROJECT=%~dp0.
set OUT=%~dp0build\linux\AngerHead.x86_64

if not exist "%~dp0build\linux" mkdir "%~dp0build\linux"

echo Building ANGER HEAD for Linux...
%GODOT% --headless --path "%PROJECT%" --export-release "Linux" "%OUT%"

if %ERRORLEVEL% neq 0 (
    echo.
    echo BUILD FAILED ^(error %ERRORLEVEL%^)
    pause
    exit /b %ERRORLEVEL%
)

echo.
echo BUILD OK -^> %OUT%
echo Linux x86_64 executable with embedded PCK.
echo On Linux run:  chmod +x AngerHead.x86_64 ^&^& ./AngerHead.x86_64
pause
