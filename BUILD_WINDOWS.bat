@echo off
setlocal
cd /d "%~dp0"
if not exist "builds" mkdir "builds"
set "GODOT_CMD="
if not "%~1"=="" set "GODOT_CMD=%~1"
if "%GODOT_CMD%"=="" if not "%GODOT_EXE%"=="" set "GODOT_CMD=%GODOT_EXE%"
if "%GODOT_CMD%"=="" for %%I in (godot.exe godot4.exe Godot_v4.3-stable_win64_console.exe Godot_v4.4-stable_win64_console.exe) do (
  if "%GODOT_CMD%"=="" (
    where %%I >nul 2>&1
    if not errorlevel 1 set "GODOT_CMD=%%I"
  )
)
if "%GODOT_CMD%"=="" (
  echo Could not locate Godot.
  echo Run: BUILD_WINDOWS.bat "C:\path\to\Godot_v4.3-stable_win64_console.exe"
  echo Or define GODOT_EXE to the full path of your Godot executable.
  pause
  exit /b 1
)
echo Checking project with "%GODOT_CMD%" ...
"%GODOT_CMD%" --headless --path "%CD%" --editor --quit
if errorlevel 1 (
  echo Godot project validation failed. See errors above.
  pause
  exit /b 1
)
echo Exporting IdleWorld.exe ...
"%GODOT_CMD%" --headless --path "%CD%" --export-release "Windows Desktop" "builds\IdleWorld.exe"
if errorlevel 1 (
  echo Export failed. Install matching Godot export templates via Editor ^> Manage Export Templates.
  pause
  exit /b 1
)
echo.
echo SUCCESS: %CD%\builds\IdleWorld.exe
pause
