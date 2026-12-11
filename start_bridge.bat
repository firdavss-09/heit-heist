@echo off
REM HEAT & HEIST — one-click bridge launcher (Windows laptop).
REM Starts the Godot 4 editor for this project AND a Cloudflare Tunnel
REM pointing at the Godot MCP Bridge on localhost:8765.
REM No password or token is stored in this file.
setlocal EnableDelayedExpansion

REM --- Locate the project folder (folder of this .bat file) ---
set "PROJECT_DIR=%~dp0"
if "%PROJECT_DIR:~-1%"=="\" set "PROJECT_DIR=%PROJECT_DIR:~0,-1%"
echo [HEAT & HEIST] Project folder: %PROJECT_DIR%

if not exist "%PROJECT_DIR%\project.godot" (
    echo [ERROR] project.godot not found in %PROJECT_DIR%
    echo         Copy start_bridge.bat into the heat-heist project root and run it again.
    pause
    exit /b 1
)

REM --- Find godot.exe: GODOT_PATH env var first, then PATH ---
set "GODOT_EXE="
if defined GODOT_PATH (
    if exist "%GODOT_PATH%" set "GODOT_EXE=%GODOT_PATH%"
)
if "%GODOT_EXE%"=="" (
    for /f "delims=" %%G in ('where godot.exe 2^>nul') do set "GODOT_EXE=%%G"
)
if "%GODOT_EXE%"=="" (
    echo [ERROR] godot.exe not found.
    echo         Install Godot 4.7.2-stable and either add it to PATH
    echo         or set the GODOT_PATH environment variable to godot.exe.
    pause
    exit /b 1
)
echo [HEAT & HEIST] Godot: %GODOT_EXE%

REM --- Find cloudflared.exe: same folder as this bat, then PATH ---
set "CLOUDFLARED_EXE="
if exist "%PROJECT_DIR%\cloudflared.exe" set "CLOUDFLARED_EXE=%PROJECT_DIR%\cloudflared.exe"
if "%CLOUDFLARED_EXE%"=="" (
    for /f "delims=" %%C in ('where cloudflared.exe 2^>nul') do set "CLOUDFLARED_EXE=%%C"
)
if "%CLOUDFLARED_EXE%"=="" (
    echo [ERROR] cloudflared.exe not found.
    echo         Download it from https://developers.cloudflare.com/cloudflare-one/connections/connect/downloads/
    echo         and place cloudflared.exe next to this .bat file or add it to PATH.
    pause
    exit /b 1
)
echo [HEAT & HEIST] cloudflared: %CLOUDFLARED_EXE%

REM --- Start the Godot editor (MCP plugin opens port 8765 on editor start) ---
echo [HEAT & HEIST] Starting Godot editor...
start "HEAT & HEIST - Godot Editor" "%GODOT_EXE%" --editor --path "%PROJECT_DIR%"

REM --- Start the Cloudflare Tunnel to localhost:8765 ---
echo [HEAT & HEIST] Starting Cloudflare Tunnel to http://localhost:8765 ...
start "HEAT & HEIST - Cloudflare Tunnel" "%CLOUDFLARED_EXE%" tunnel --url http://localhost:8765

echo.
echo [HEAT & HEIST] Both processes started.
echo   1. Godot Editor - wait for it to open, then open the project scene.
echo   2. Cloudflare Tunnel - the public trycloudflare.com URL appears in its window.
echo      Share that URL with the MCP client to reach the Godot MCP Bridge.
echo   3. The bridge listens on localhost:8765 inside this machine.
echo.
echo Press any key to close this window (Godot and the tunnel keep running).
pause >nul
endlocal
