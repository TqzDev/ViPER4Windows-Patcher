:: ViPER4Windows Patcher.
:: Version: 2.6
:: Uses ViPER4Windows install in C:\Program Files\ViPER4Windows
:: Based on Metaspook v2.1 (MIT).
::
@echo off
setlocal EnableExtensions

>nul 2>&1 net session
if errorlevel 1 (
	(echo.Set UAC = CreateObject^("Shell.Application"^)&echo.UAC.ShellExecute "%~s0", "", "", "runas", 1)>"%temp%\getadmin.vbs"
	"%temp%\getadmin.vbs"
	>nul 2>&1 del "%temp%\getadmin.vbs"
	exit /B
)

title ViPER4Windows Patcher
pushd "%~dp0"
set "APPVAR=26H2"
set "PAppDir="
set "AppDir="
for /f "tokens=2,*" %%X in ('reg query "HKLM\SOFTWARE\ViPER4Windows" /v ConfigPath 2^>nul') do set "PAppDir=%%Y"
if not defined PAppDir for /f "tokens=2,*" %%X in ('reg query "HKLM\SOFTWARE\WOW6432Node\ViPER4Windows" /v ConfigPath 2^>nul') do set "PAppDir=%%Y"
if defined PAppDir set "AppDir=%PAppDir:\DriverComm=%"
if not exist "%AppDir%\ViPER4WindowsCtrlPanel.exe" set "AppDir="
if not defined AppDir if exist "%ProgramFiles%\ViPER4Windows\ViPER4WindowsCtrlPanel.exe" set "AppDir=%ProgramFiles%\ViPER4Windows"
set "APOSubPath=AudioEngine\AudioProcessingObjects\{DA2FB532-3014-4B93-AD05-21B2C620F9C2}"
set "CLSIDPath=CLSID\{DA2FB532-3014-4B93-AD05-21B2C620F9C2}"
set "CompatLayers=SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers"
set "PSX=%~dp0psexec.exe"
set "USEPSX=0"
if exist "%PSX%" set "USEPSX=1"
>nul 2>&1 mode con: cols=64 lines=26

:CHOICE_MENU
call :BANNER
echo    [1] Patch registry + attach to audio
echo    [2] Open Configurator
echo    [3] Restart audio service
echo    [4] Show status
echo    [0] Exit
echo.
echo  ------------------------------------------------------------
echo    Install : %AppDir%
echo    Tip     : Close media players before option 3.
echo  ------------------------------------------------------------
echo.
set "CMVAR="
set /p "CMVAR=  Select option: "
if "%CMVAR%"=="0" exit /B
if "%CMVAR%"=="1" goto :PATCH_REGISTRY
if "%CMVAR%"=="2" goto :LAUNCH_CONFIGURATOR
if "%CMVAR%"=="3" call :RESTART_AUDIO_SERVICE
if "%CMVAR%"=="4" goto :SHOW_STATUS
goto :CHOICE_MENU

:PATCH_REGISTRY
call :BANNER
echo  [..] Checking ViPER4Windows.dll...
if not exist "%AppDir%\ViPER4Windows.dll" (
	if exist "%~dp0ViPER4Windows.dll" (
		copy /y "%~dp0ViPER4Windows.dll" "%AppDir%\ViPER4Windows.dll" >nul
		echo  [OK] Copied ViPER4Windows.dll to install folder.
	) else (
		echo  [FAIL] ViPER4Windows.dll not found in install or patcher folder.
		>nul 2>&1 timeout /t 6
		goto :CHOICE_MENU
	)
) else (
	echo  [OK] ViPER4Windows.dll found.
)
echo  [..] Setting run-as-admin for ViPER4WindowsCtrlPanel.exe...
>nul 2>&1 reg add "HKLM\%CompatLayers%" /v "%AppDir%\ViPER4WindowsCtrlPanel.exe" /t REG_SZ /d "RUNASADMIN" /f
>nul 2>&1 reg add "HKCU\%CompatLayers%" /v "%AppDir%\ViPER4WindowsCtrlPanel.exe" /t REG_SZ /d "RUNASADMIN" /f

echo  [..] Rebuilding ViPER4Windows APO registration...
for %%a in (HKLM\SOFTWARE\Classes HKCR) do (
	if "%USEPSX%"=="1" (
		if "%%a"=="HKLM\SOFTWARE\Classes" (
			>nul 2>&1 "%PSX%" -s -accepteula -nobanner reg.exe delete "%%a\%APOSubPath%" /f
		)
	) else (
		if "%%a"=="HKLM\SOFTWARE\Classes" (
			>nul 2>&1 reg.exe delete "%%a\%APOSubPath%" /f
		)
	)
	>nul 2>&1 reg add "%%a\%APOSubPath%" /v FriendlyName /t REG_SZ /d "ViPER4Windows" /f
	>nul 2>&1 reg add "%%a\%APOSubPath%" /v Copyright /t REG_SZ /d "Copyright (C) 2013, vipercn.com" /f
	>nul 2>&1 reg add "%%a\%APOSubPath%" /v MajorVersion /t REG_DWORD /d "1" /f
	>nul 2>&1 reg add "%%a\%APOSubPath%" /v MinorVersion /t REG_DWORD /d "0" /f
	>nul 2>&1 reg add "%%a\%APOSubPath%" /v Flags /t REG_DWORD /d "13" /f
	>nul 2>&1 reg add "%%a\%APOSubPath%" /v MinInputConnections /t REG_DWORD /d "1" /f
	>nul 2>&1 reg add "%%a\%APOSubPath%" /v MaxInputConnections /t REG_DWORD /d "1" /f
	>nul 2>&1 reg add "%%a\%APOSubPath%" /v MinOutputConnections /t REG_DWORD /d "1" /f
	>nul 2>&1 reg add "%%a\%APOSubPath%" /v MaxOutputConnections /t REG_DWORD /d "1" /f
	>nul 2>&1 reg add "%%a\%APOSubPath%" /v MaxInstances /t REG_DWORD /d "4294967295" /f
	>nul 2>&1 reg add "%%a\%APOSubPath%" /v NumAPOInterfaces /t REG_DWORD /d "1" /f
	>nul 2>&1 reg add "%%a\%APOSubPath%" /v APOInterface0 /t REG_SZ /d "{FD7F2B29-24D0-4B5C-B177-592C39F9CA10}" /f
	>nul 2>&1 reg add "%%a\%CLSIDPath%\InprocServer32" /ve /t REG_SZ /d "%AppDir%\ViPER4Windows.dll" /f
	>nul 2>&1 reg add "%%a\%CLSIDPath%\InprocServer32" /v ThreadingModel /t REG_SZ /d "Both" /f
)

>nul 2>&1 reg query "HKLM\SOFTWARE\Classes\%APOSubPath%" /v "FriendlyName"
if errorlevel 1 (
	call :BANNER
	echo  [FAIL] Registry patch did not stick.
	echo         Run this bat as Administrator.
	>nul 2>&1 timeout /t 6
	goto :CHOICE_MENU
)

echo  [..] Attaching ViPER4Windows to render endpoints...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$v='{DA2FB532-3014-4B93-AD05-21B2C620F9C2}'; $base='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render'; $pfx='{d04e05a6-594b-4fb6-a80d-01af5eed7d1d}'; $mfx='{d3993a3f-99c2-4402-b5ec-a92a0367664b}'; $def='{C18E2F7E-933D-4965-B7D1-1EEF228D2AF3}'; Get-ChildItem $base -ErrorAction SilentlyContinue | ForEach-Object { $fx=Join-Path $_.PSPath 'FxProperties'; if(-not (Test-Path $fx)){ New-Item -Path $fx -Force | Out-Null }; New-ItemProperty -Path $fx -Name ($pfx+',5') -PropertyType String -Value $v -Force | Out-Null; New-ItemProperty -Path $fx -Name ($pfx+',6') -PropertyType String -Value $v -Force | Out-Null; New-ItemProperty -Path $fx -Name ($pfx+',7') -PropertyType String -Value $v -Force | Out-Null; foreach($n in 5,6,7){ $prop=$mfx+','+$n; $cur=(Get-ItemProperty -Path $fx -Name $prop -ErrorAction SilentlyContinue).$prop; if(-not $cur){ New-ItemProperty -Path $fx -Name $prop -PropertyType MultiString -Value @($def) -Force | Out-Null } }; $dev=(Get-ItemProperty (Join-Path $_.PSPath 'Properties') -ErrorAction SilentlyContinue).'{a45c254e-df1c-4efd-8020-67d146a850e0},2'; Write-Host ('  [OK] ' + $dev) }"
title ViPER4Windows Patcher

call :BANNER
echo  [DONE] APO registration restored.
echo  [DONE] ViPER attached to render endpoints (SFX/MFX/EFX).
echo  [NOTE] If sound breaks, disable audio enhancements in
echo         Windows Sound settings or reinstall audio driver.
call :RESTART_AUDIO_SERVICE
goto :CHOICE_MENU

:LAUNCH_CONFIGURATOR
if exist "%AppDir%\Configurator.exe" (
	start "" "%AppDir%\Configurator.exe"
	goto :CHOICE_MENU
)
call :BANNER
echo  [FAIL] Configurator.exe not found in %AppDir%
>nul 2>&1 timeout /t 4
goto :CHOICE_MENU

:RESTART_AUDIO_SERVICE
echo  [..] Restarting Windows Audio services...
>nul 2>&1 powershell -NoProfile -ExecutionPolicy Bypass -Command "Stop-Service Audiosrv -Force -ErrorAction Stop; Stop-Service AudioEndpointBuilder -Force -ErrorAction Stop; Start-Service AudioEndpointBuilder -ErrorAction Stop; Start-Service Audiosrv -ErrorAction Stop"
title ViPER4Windows Patcher
if errorlevel 1 (
	echo  [WARN] Service restart failed. Sign out or reboot instead.
) else (
	echo  [DONE] Audio services restarted.
)
>nul 2>&1 timeout /t 2
goto :eof

:SHOW_STATUS
call :BANNER
echo  Install : %AppDir%
echo  psexec  : %USEPSX%
echo.
echo  Run-as-admin flag:
reg query "HKLM\%CompatLayers%" /v "%AppDir%\ViPER4WindowsCtrlPanel.exe" 2>nul | find "RUNASADMIN"
echo.
echo  APO registration:
reg query "HKLM\SOFTWARE\Classes\%APOSubPath%" /v FriendlyName 2>nul | find "ViPER4Windows"
reg query "HKCR\%CLSIDPath%\InprocServer32" /ve 2>nul | find "ViPER4Windows.dll"
echo.
echo  Endpoint attachment (should show ViPER CLSID):
powershell -NoProfile -Command "$b='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render'; $p='{d04e05a6-594b-4fb6-a80d-01af5eed7d1d}'; Get-ChildItem $b -EA SilentlyContinue | ForEach-Object { $n=(Get-ItemProperty (Join-Path $_.PSPath 'Properties') -EA SilentlyContinue).'{a45c254e-df1c-4efd-8020-67d146a850e0},2'; $fx=Join-Path $_.PSPath 'FxProperties'; $s=(Get-ItemProperty $fx -EA SilentlyContinue).($p+',5'); Write-Host ('  ' + $n + ' => ' + $s) }"
echo.
echo  Audio services:
powershell -NoProfile -Command "Get-Service Audiosrv,AudioEndpointBuilder | Select-Object Name,Status | Format-Table -AutoSize"
echo.
pause
goto :CHOICE_MENU

:BANNER
cls
title ViPER4Windows Patcher
echo.
echo  ============================================================
echo    ViPER4Windows Patcher                          Win11 %APPVAR%
echo  ============================================================
echo.
goto :eof
