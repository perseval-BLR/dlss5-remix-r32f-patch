@echo off
setlocal
title Painkiller RTX - DLSS 5 Neural Rendering

set "GAME=E:\Games\Painkiller RTX"

if not exist "%GAME%\Bin\.trex\reshade-layer\ReShade64.json" (
  echo ERROR: reshade-layer is missing. Reinstall.
  pause
  exit /b 1
)
if not exist "%GAME%\Bin\.trex\nvngx_dlssnr.dll" (
  echo ERROR: .trex\nvngx_dlssnr.dll is missing.
  pause
  exit /b 1
)
if not exist "%GAME%\Bin\.trex\renodx-dlss5.addon64" (
  echo ERROR: .trex\renodx-dlss5.addon64 is missing.
  pause
  exit /b 1
)

rem Disable stock ProgramData ReShade (crashes Remix)
set "DISABLE_VK_LAYER_reshade_1=1"
rem Enable the isolated patched layer for this game only
set "ENABLE_VK_LAYER_reshade_pk=1"

echo Starting Painkiller RTX...
echo ReShade: Home
echo RTX Remix: Alt+X
echo.

start "" /D "%GAME%" "%GAME%\Bin\Painkiller.exe"
exit /b %ERRORLEVEL%
