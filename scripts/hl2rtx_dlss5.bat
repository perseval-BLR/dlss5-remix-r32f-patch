@echo off
setlocal
title Half-Life 2 RTX - DLSS 5 Neural Rendering

set "GAME=E:\Games\Half.Life.2.RTX-GoldBerg"

if not exist "%GAME%\bin\.trex\reshade-layer\ReShade64.json" (
  echo ERROR: reshade-layer is missing. Reinstall.
  pause
  exit /b 1
)

if not exist "%GAME%\bin\.trex\nvngx_dlssnr.dll" (
  echo ERROR: .trex\nvngx_dlssnr.dll is missing.
  pause
  exit /b 1
)

if not exist "%GAME%\bin\.trex\renodx-dlss5.addon64" (
  echo ERROR: .trex\renodx-dlss5.addon64 is missing.
  pause
  exit /b 1
)

rem Отключаем стоковый ReShade из ProgramData (крашит Remix)
set "DISABLE_VK_LAYER_reshade_1=1"
rem Патченный слой зарегистрирован в HKLM ImplicitLayers (имя VK_LAYER_reshade_hl2),
rem активируем его только для этой игры через enable_environment
set "ENABLE_VK_LAYER_reshade_hl2=1"

echo Starting Half-Life 2 RTX...
echo ReShade: Home
echo RTX Remix: Alt+X
echo.

start "" /D "%GAME%" "%GAME%\hl2.exe" -game hl2rtx
exit /b %ERRORLEVEL%
