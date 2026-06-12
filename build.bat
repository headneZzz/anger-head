@echo off
setlocal
set GODOT="D:\Programs\Godot_v4.6.3-stable\Godot_v4.6.3-stable_win64_console.exe"
set PROJECT=%~dp0.
set OUT=%~dp0build\windows\AngerHead.exe

if not exist "%~dp0build\windows" mkdir "%~dp0build\windows"

echo Building ANGER HEAD...
%GODOT% --headless --path "%PROJECT%" --export-release "Windows Desktop" "%OUT%"

if %ERRORLEVEL% neq 0 (
    echo.
    echo BUILD FAILED ^(error %ERRORLEVEL%^)
    pause
    exit /b %ERRORLEVEL%
)

echo.
echo BUILD OK -^> %OUT%
pause
