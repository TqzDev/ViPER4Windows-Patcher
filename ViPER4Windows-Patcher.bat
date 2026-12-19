:: ViPER4Windows Patcher.
:: Version: 2.6
:: Uses ViPER4Windows install in C:\Program Files\ViPER4Windows
:: Based on Metaspook v2.1 (MIT).
::
@echo off
setlocal EnableExtensions

>nul 2>&1 net session
if errorlevel 1 (
	(echo.Set UAC = CreateObject^("Shell.Application"^)&echo.UAC.ShellExecute "%~s0", "", "", "runas", 1) >"%temp%\getadmin.vbs"
	"%temp%\getadmin.vbs"
	>nul 2>&1 del "%temp%\getadmin.vbs"
	exit /B
)

title ViPER4Windows Patcher
color 0F
pushd "%~dp0"
set "APPVAR=26H2"
set "PAppDir="
set "AppDir="
for /f "tokens=2,*" %%X in ('reg query "HKLM\SOFTWARE\ViPER4Windows" /v ConfigPath 2^>nul') do set "PAppDir=%%Y"
if not defined PAppDir for /f "tokens=2,*" %%X in ('reg query "HKLM\SOFTWARE\WOW6432Node\ViPER4Windows" /v ConfigPath 2^>nul') do set "PAppDir=%%Y"
if defined PAppDir set "AppDir=%PAppDir:\DriverComm=%"
if not exist "%AppDir%\ViPER4WindowsCtrlPanel.exe" set "AppDir="
if not defined AppDir if exist "%ProgramFiles%\ViPER4Windows\ViPER4WindowsCtrlPanel.exe" set "AppDir=%ProgramFiles%\ViPER4Windows"
set "CompatLayers=SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers"
>nul 2>&1 mode con: cols=72 lines=34

goto :CHOICE_MENU

:CHOICE_MENU
call :BANNER
echo    [1] Patch registry
echo    [2] Restart audio service
echo    [3] Show status
echo    [4] Remove patch
echo    [0] Exit
echo.
echo  ----------------------------------------------------------------------
echo    Install : %AppDir%
echo  ----------------------------------------------------------------------
echo.
set "CMVAR="
set /p "CMVAR=  Select option: "
if "%CMVAR%"=="0" exit /B
if "%CMVAR%"=="1" goto :PATCH_REGISTRY
if "%CMVAR%"=="2" call :RESTART_AUDIO_SERVICE
if "%CMVAR%"=="2" goto :CHOICE_MENU
if "%CMVAR%"=="3" goto :SHOW_STATUS
if "%CMVAR%"=="4" goto :REMOVE_PATCH
goto :CHOICE_MENU

:PATCH_REGISTRY
call :BANNER
echo  [..] Checking ViPER4Windows.dll...
if not exist "%AppDir%\ViPER4Windows.dll" (
	if exist "%~dp0ViPER4Windows.dll" (
		copy /Y "%~dp0ViPER4Windows.dll" "%AppDir%\ViPER4Windows.dll" >nul
		if errorlevel 1 (echo  [FAIL] Could not copy ViPER4Windows.dll.& pause & goto :CHOICE_MENU)
		echo  [DONE] ViPER4Windows.dll copied to install folder.
	) else (
		echo  [FAIL] ViPER4Windows.dll missing from install and patcher folders.
		pause
		goto :CHOICE_MENU
	)
) else echo  [OK] ViPER4Windows.dll already present.
echo  [..] Registering ViPER APO COM class...
reg add "HKLM\SOFTWARE\Classes\CLSID\{DA2FB532-3014-4B93-AD05-21B2C620F9C2}" /ve /t REG_SZ /d "ViPER4WindowsAPO Class" /f >nul 2>&1
reg add "HKLM\SOFTWARE\Classes\CLSID\{DA2FB532-3014-4B93-AD05-21B2C620F9C2}\InprocServer32" /ve /t REG_SZ /d "%AppDir%\ViPER4Windows.dll" /f >nul 2>&1
reg add "HKLM\SOFTWARE\Classes\CLSID\{DA2FB532-3014-4B93-AD05-21B2C620F9C2}\InprocServer32" /v ThreadingModel /t REG_SZ /d Both /f >nul 2>&1
if not exist "%~dp0patch.ps1" (
	echo  [FAIL] patch.ps1 missing; no endpoint patch was applied.
	pause
	goto :CHOICE_MENU
)
echo  [..] Applying ViPER APO to render endpoints...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0patch.ps1"
if errorlevel 1 echo  [WARN] patch.ps1 reported an error; inspect output above.
echo  [..] Setting run-as-admin for ViPER4WindowsCtrlPanel.exe...
reg add "HKLM\%CompatLayers%" /v "%AppDir%\ViPER4WindowsCtrlPanel.exe" /t REG_SZ /d "RUNASADMIN" /f >nul 2>&1
reg add "HKCU\%CompatLayers%" /v "%AppDir%\ViPER4WindowsCtrlPanel.exe" /t REG_SZ /d "RUNASADMIN" /f >nul 2>&1
echo  Patch operation finished. Use option 3 to inspect current registry state.
call :RESTART_AUDIO_SERVICE
goto :CHOICE_MENU

:RESTART_AUDIO_SERVICE
title ViPER4Windows Patcher
echo  [..] Restarting Windows Audio services...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$a='Audiosrv'; $b='AudioEndpointBuilder'; if((Get-Service $a).Status -eq 'Running'){Stop-Service $a -Force}; if((Get-Service $b).Status -eq 'Running'){Stop-Service $b -Force}; Start-Sleep -Seconds 2; Start-Service $b; Start-Service $a; Start-Sleep -Seconds 2; if((Get-Service $a).Status -ne 'Running' -or (Get-Service $b).Status -ne 'Running'){exit 1}else{exit 0}"
if errorlevel 1 (echo  [WARN] Audio service did not start. Sign out or reboot instead.) else echo  [DONE] Audio services restarted.
timeout /t 2 >nul
goto :eof

:SHOW_STATUS
call :BANNER
echo  Install : %AppDir%
echo.
echo  ViPER APO status on render devices:
powershell -NoProfile -ExecutionPolicy Bypass -Command "$v='{DA2FB532-3014-4B93-AD05-21B2C620F9C2}'; $base='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render'; $found=0; $devices=@(Get-ChildItem $base -ErrorAction SilentlyContinue); if(!$devices.Count){Write-Host '  No render devices found.'}; foreach($d in $devices){$fx=Join-Path $d.PSPath 'FxProperties'; $x=Get-ItemProperty $fx -ErrorAction SilentlyContinue; $hits=@($x.PSObject.Properties | Where-Object {$_.Name -notmatch '^PS' -and [string]$_.Value -ieq $v}); if($hits.Count){$found++; Write-Host ('  PATCHED  '+$d.PSChildName); foreach($h in $hits){Write-Host ('    Registry slot '+$h.Name+' = ViPER APO')}}}; if(!$found){Write-Host '  NOT PATCHED: No render device has ViPER APO.'} else {Write-Host ('  RESULT: Patched on '+$found+' render device(s).')}; $cls='HKLM:\SOFTWARE\Classes\CLSID\'+$v+'\InprocServer32'; $key=Get-Item -LiteralPath $cls -ErrorAction SilentlyContinue; if($key){Write-Host ('COM registration: '+$key.GetValue(''))}else{Write-Host 'COM registration: Missing'}"
echo.
echo  ViPER DLL:
if exist "%AppDir%\ViPER4Windows.dll" (echo    Present) else (echo    Missing)
echo.
echo  Run-as-admin flag:
reg query "HKLM\%CompatLayers%" /v "%AppDir%\ViPER4WindowsCtrlPanel.exe" 2>nul | find "RUNASADMIN"
if errorlevel 1 echo    Not set in HKLM.
echo.
echo  Audio services:
powershell -NoProfile -Command "Get-Service Audiosrv,AudioEndpointBuilder | Select-Object Name,Status | Format-Table -AutoSize"
echo.
pause
goto :CHOICE_MENU

:REMOVE_PATCH
call :BANNER
echo  [..] Removing ViPER APO from render endpoints...
if exist "%~dp0clean.ps1" (
	powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0clean.ps1"
	if errorlevel 1 echo  [WARN] clean.ps1 reported an error.
) else echo  [FAIL] clean.ps1 missing; no removal was performed.
call :RESTART_AUDIO_SERVICE
goto :CHOICE_MENU

:BANNER
cls
title ViPER4Windows Patcher
echo.
echo  ======================================================================
echo    ViPER4Windows Patcher                                  Win11 %APPVAR%
echo  ======================================================================
echo.
goto :eof