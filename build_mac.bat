@echo off
setlocal
set GODOT="D:\Programs\Godot_v4.6.3-stable\Godot_v4.6.3-stable_win64_console.exe"
set PROJECT=%~dp0.
set OUT=%~dp0build\macos\AngerHead.zip

if not exist "%~dp0build\macos" mkdir "%~dp0build\macos"

echo Building ANGER HEAD for macOS...
%GODOT% --headless --path "%PROJECT%" --export-release "macOS" "%OUT%"

if %ERRORLEVEL% neq 0 (
    echo.
    echo BUILD FAILED ^(error %ERRORLEVEL%^)
    pause
    exit /b %ERRORLEVEL%
)

echo.
echo BUILD OK -^> %OUT%
echo Unsigned universal .app inside the zip.
echo On the Mac, after unzip run:  xattr -dr com.apple.quarantine "ANGER HEAD.app"
pause
