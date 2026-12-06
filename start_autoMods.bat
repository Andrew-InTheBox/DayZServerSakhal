@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0" || exit /b 1
set "GAME_INSTALL_DIR=%CD%"

if exist ".env" (
  for /f "usebackq tokens=1,* delims==" %%A in (" .env") do rem
  for /f "usebackq tokens=1,* delims==" %%A in (`findstr /R /C:"^[A-Z_][A-Z0-9_]*=" ".env"`) do set "%%A=%%B"
)

if not defined SERVER_PORT set "SERVER_PORT=2302"
if not defined ENABLE_SERVER_UPDATE set "ENABLE_SERVER_UPDATE=1"
if not defined ENABLE_WORKSHOP_UPDATES set "ENABLE_WORKSHOP_UPDATES=1"
if not defined UPDATE_ON_RESTART set "UPDATE_ON_RESTART=1"
if not defined ENABLE_SPATIAL_AI set "ENABLE_SPATIAL_AI=0"
if not defined USE_STEAMCMD set "USE_STEAMCMD=0"
if not defined SERVER_SOURCE_PATH set "SERVER_SOURCE_PATH=%~dp0..\DayZServer"
if not defined SERVER_STEAMCMD_PATH set "SERVER_STEAMCMD_PATH=%GAME_INSTALL_DIR%\.steamcmd-server"
if not defined WORKSHOP_PATH set "WORKSHOP_PATH=E:\SteamLibrary\steamapps\workshop\content\221100"
if not defined STEAMCMD set "STEAMCMD=C:\steamcmd\steamcmd.exe"
if not defined STEAM_LOGIN set "STEAM_LOGIN=anonymous"
if not defined VALIDATE_SERVER_FILES set "VALIDATE_SERVER_FILES=0"

set "WORKSHOP_APPID=221100"
set "SERVER_APPID=223350"
title SakhalLocal batch

:loop
if /i "%~1"=="--update-only" echo Updating Sakhal without launching it...
if "%ENABLE_SERVER_UPDATE%"=="1" (
  call :update_server
  if errorlevel 1 exit /b 1
)
if "%ENABLE_WORKSHOP_UPDATES%"=="1" (
  call :update_mods
  if errorlevel 1 exit /b 1
)

setlocal EnableDelayedExpansion
set "mods="
set "serverMods="
set "missingPayload="
set "inactiveServerMod="
if not "%ENABLE_SPATIAL_AI%"=="1" set "inactiveServerMod=_@DayZ-Dynamic-AI-Addon"
for /d %%D in (@* _@*) do if /i not "%%D"=="!inactiveServerMod!" (
  if not exist "%%D\addons\*.pbo" (
    echo ERROR: "%%D" has no Addons PBOs. Restore the mod payload or enable its update source.
    set "missingPayload=1"
  )
  set "modFolder=%%D"
  if "!modFolder:~0,2!"=="_@" (
    if defined serverMods (set "serverMods=!serverMods!;%%D") else set "serverMods=%%D"
  ) else (
    if defined mods (set "mods=!mods!;%%D") else set "mods=%%D"
  )
)
if defined missingPayload exit /b 1
endlocal & set "mods=%mods%" & set "serverMods=%serverMods%"
call :sync_mod_keys
if errorlevel 1 exit /b 1
powershell.exe -NoProfile -NonInteractive -File "%~dp0sync_permissions_admins.ps1"
if errorlevel 1 exit /b 1

echo Client mods: %mods%
echo Server-side mods: %serverMods%
if /i "%~1"=="--update-only" exit /b 0

set "serverModArg="
if defined serverMods set serverModArg="-serverMod=%serverMods%"
echo (%time%) Starting SakhalLocal on port %SERVER_PORT%...
start "DayZ Server" /min /wait "%GAME_INSTALL_DIR%\DayZServer_x64.exe" ^
  -config=serverDZ.cfg "-mod=%mods%" %serverModArg% ^
  -port=%SERVER_PORT% -profiles=config -cpuCount=4 ^
  -adminlog -netlog -freezecheck
if /i "%~1"=="--once" exit /b %errorlevel%

echo (%time%) Server exited. Restarting in 10 seconds...
timeout /t 10 /nobreak >nul
if "%UPDATE_ON_RESTART%"=="0" (
  set "ENABLE_SERVER_UPDATE=0"
  set "ENABLE_WORKSHOP_UPDATES=0"
)
goto loop

:update_server
set "SERVER_VENDOR_PATH=%SERVER_SOURCE_PATH%"
if "%USE_STEAMCMD%"=="1" goto update_server_steamcmd
:copy_server_files
if not exist "%SERVER_VENDOR_PATH%\DayZServer_x64.exe" (
  echo ERROR: DayZServer_x64.exe is missing from "%SERVER_VENDOR_PATH%".
  exit /b 1
)
echo Syncing DayZ Server files from "%SERVER_VENDOR_PATH%"...
robocopy "%SERVER_VENDOR_PATH%" "%GAME_INSTALL_DIR%" DayZServer_x64.exe *.dll *.gproj /W:2 /R:2 /NJH /NJS /NFL /NDL /NP
if errorlevel 8 exit /b 1
for %%D in (dta addons battleye keys sakhal nasdara bliss) do (
  if exist "%SERVER_VENDOR_PATH%\%%D\" (
    robocopy "%SERVER_VENDOR_PATH%\%%D" "%GAME_INSTALL_DIR%\%%D" /E /W:2 /R:2 /NJH /NJS /NFL /NDL /NP
    if errorlevel 8 exit /b 1
  )
)
exit /b 0

:update_server_steamcmd
if not exist "%STEAMCMD%" goto steamcmd_missing
set "VALIDATE_ARG="
if "%VALIDATE_SERVER_FILES%"=="1" set "VALIDATE_ARG=validate"
echo Updating DayZ Server app %SERVER_APPID% via SteamCMD...
for %%I in ("%SERVER_STEAMCMD_PATH%") do set "SERVER_VENDOR_PATH=%%~fI"
if /i "%SERVER_VENDOR_PATH%"=="%GAME_INSTALL_DIR%" (
  echo ERROR: SERVER_STEAMCMD_PATH must be a separate stock server directory.
  exit /b 1
)
"%STEAMCMD%" +force_install_dir "%SERVER_VENDOR_PATH%" +login "%STEAM_LOGIN%" %STEAM_PASS% %STEAM_GUARD% +app_update %SERVER_APPID% %VALIDATE_ARG% +quit
if errorlevel 1 exit /b 1
goto copy_server_files

:update_mods
if "%USE_STEAMCMD%"=="1" goto download_mods
set "WORKSHOP_DIR=%WORKSHOP_PATH%"
if exist "%WORKSHOP_DIR%\%WORKSHOP_APPID%\" set "WORKSHOP_DIR=%WORKSHOP_DIR%\%WORKSHOP_APPID%"
if exist "%WORKSHOP_DIR%\content\%WORKSHOP_APPID%\" set "WORKSHOP_DIR=%WORKSHOP_DIR%\content\%WORKSHOP_APPID%"
goto sync_workshop

:download_mods
if not exist "%STEAMCMD%" goto steamcmd_missing
for %%I in ("%STEAMCMD%") do set "WORKSHOP_DIR=%%~dpIsteamapps\workshop\content\%WORKSHOP_APPID%"
set "STEAMCMD_SCRIPT=%TEMP%\sakhal-workshop-%RANDOM%-%RANDOM%.txt"
type nul > "%STEAMCMD_SCRIPT%" || exit /b 1
set "QUEUED="
for /d %%D in (@* _@*) do (
  call :get_workshop_id "%%D"
  if not errorlevel 1 call :queue_download
)
if not defined QUEUED (
  del "%STEAMCMD_SCRIPT%"
  exit /b 0
)
>> "%STEAMCMD_SCRIPT%" echo quit
"%STEAMCMD%" +login "%STEAM_LOGIN%" %STEAM_PASS% %STEAM_GUARD% +runscript "%STEAMCMD_SCRIPT%"
set "DOWNLOAD_RESULT=%errorlevel%"
del "%STEAMCMD_SCRIPT%"
if not "%DOWNLOAD_RESULT%"=="0" exit /b 1

:sync_workshop
if not exist "%WORKSHOP_DIR%\" (
  echo WARNING: Workshop cache is missing at "%WORKSHOP_DIR%". Using installed mods.
  exit /b 0
)
echo Syncing Workshop mods from "%WORKSHOP_DIR%"...
for /d %%D in (@* _@*) do (
  call :get_workshop_id "%%D"
  if not errorlevel 1 (
    call :copy_mod "%%D"
    if errorlevel 1 exit /b 1
  )
)
exit /b 0

:get_workshop_id
set "MOD_ID="
if /i "%~1"=="_@Heatmap" goto local_mod
if /i "%~1"=="@Heatmap" goto local_mod
if not exist "%~1\meta.cpp" exit /b 1
for /f "tokens=2 delims==; " %%I in ('findstr /R /I /C:"^publishedid *=" "%~1\meta.cpp"') do set "MOD_ID=%%I"
if "%MOD_ID%"=="2854246756" goto local_mod
if not defined MOD_ID exit /b 1
for /f "delims=0123456789" %%I in ("%MOD_ID%") do exit /b 1
for %%I in (%SKIP_MOD_IDS%) do if "%%~I"=="%MOD_ID%" exit /b 1
for %%I in (%SKIP_MODS%) do if /i "%%~I"=="%~1" exit /b 1
exit /b 0

:local_mod
echo Keeping local Heatmap "%~1" out of Workshop updates.
exit /b 1

:queue_download
>> "%STEAMCMD_SCRIPT%" echo workshop_download_item %WORKSHOP_APPID% %MOD_ID% validate
set "QUEUED=1"
exit /b 0

:copy_mod
set "MOD_SOURCE=%WORKSHOP_DIR%\%MOD_ID%"
if not exist "%MOD_SOURCE%\addons\*.pbo" (
  echo WARNING: Workshop payload is missing for "%~1" ^(%MOD_ID%^). Using installed files.
  exit /b 0
)
echo Syncing "%~1" ^(%MOD_ID%^)...
set "COPY_EXCLUSIONS="
rem Keep the legacy Dynamic AI examples and changelog already tracked in this repo.
if /i "%~1"=="_@DayZ-Dynamic-AI-Addon" set "COPY_EXCLUSIONS=/XD files /XF ChangeLog.txt"
robocopy "%MOD_SOURCE%" "%GAME_INSTALL_DIR%\%~1" /MIR /W:2 /R:2 /NJH /NJS /NFL /NDL /NP %COPY_EXCLUSIONS%
if errorlevel 8 exit /b 1
exit /b 0

:sync_mod_keys
if not exist "keys\" (
  mkdir "keys" || exit /b 1
)
for /d %%D in (@* _@*) do (
  for /f "delims=" %%K in ('dir /s /b /a-d "%%D\*.bikey" 2^>nul') do (
    copy /y "%%K" "keys\%%~nxK" >nul || exit /b 1
  )
)
exit /b 0

:steamcmd_missing
echo ERROR: SteamCMD was selected but "%STEAMCMD%" does not exist.
exit /b 1
