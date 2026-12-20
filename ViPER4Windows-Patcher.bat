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
set "DllPath="
set "DllSource="
set "AppDir="
for /f "tokens=2,*" %%X in ('reg query "HKLM\SOFTWARE\ViPER4Windows" /v ConfigPath 2^>nul') do set "PAppDir=%%Y"
if not defined PAppDir for /f "tokens=2,*" %%X in ('reg query "HKLM\SOFTWARE\WOW6432Node\ViPER4Windows" /v ConfigPath 2^>nul') do set "PAppDir=%%Y"
if not defined PAppDir for /f "tokens=2,*" %%X in ('reg query "HKCU\SOFTWARE\ViPER4Windows" /v ConfigPath 2^>nul') do set "PAppDir=%%Y"
if not defined PAppDir for /f "tokens=2,*" %%X in ('reg query "HKCU\SOFTWARE\WOW6432Node\ViPER4Windows" /v ConfigPath 2^>nul') do set "PAppDir=%%Y"
if defined PAppDir set "AppDir=%PAppDir:\DriverComm=%"
if defined AppDir if not exist "%AppDir%\ViPER4WindowsCtrlPanel.exe" set "AppDir="
if not defined AppDir if exist "%~dp0ViPER4WindowsCtrlPanel.exe" set "AppDir=%~dp0"
if defined AppDir if "%AppDir:~-1%"=="\" set "AppDir=%AppDir:~0,-1%"
if not defined AppDir for /f "tokens=2,*" %%X in ('reg query "HKLM\SOFTWARE\Classes\CLSID\{DA2FB532-3014-4B93-AD05-21B2C620F9C2}\InprocServer32" /ve 2^>nul') do set "DllPath=%%Y"
if not defined AppDir if defined DllPath for %%X in ("%DllPath%") do if exist "%%~fX" set "AppDir=%%~dpX"
if defined AppDir if "%AppDir:~-1%"=="\" set "AppDir=%AppDir:~0,-1%"
if defined AppDir if not exist "%AppDir%\ViPER4WindowsCtrlPanel.exe" set "AppDir="
if not defined AppDir if exist "%ProgramFiles%\ViPER4Windows\ViPER4WindowsCtrlPanel.exe" set "AppDir=%ProgramFiles%\ViPER4Windows"
if not defined AppDir if exist "%ProgramFiles(x86)%\ViPER4Windows\ViPER4WindowsCtrlPanel.exe" set "AppDir=%ProgramFiles(x86)%\ViPER4Windows"
if not defined AppDir if exist "%ProgramW6432%\ViPER4Windows\ViPER4WindowsCtrlPanel.exe" set "AppDir=%ProgramW6432%\ViPER4Windows"
if not defined AppDir for /f "delims=" %%X in ('powershell -NoProfile -Command "$roots=@($env:ProgramFiles,[Environment]::GetEnvironmentVariable('ProgramFiles(x86)'),$env:ProgramW6432,$env:LOCALAPPDATA,'C:\')^|Where-Object{$_}^|Select-Object -Unique; foreach($r in $roots){$p=Join-Path $r 'ViPER4Windows\ViPER4WindowsCtrlPanel.exe'; if(Test-Path -LiteralPath $p){(Split-Path -Parent $p); break}}" 2^>nul') do set "AppDir=%%X"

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
if not defined AppDir (
	echo  [FAIL] ViPER4Windows install location not found on this machine.
	echo  Install ViPER4Windows, or make sure its registry/files exist.
	pause
	goto :CHOICE_MENU
)
echo  [..] Checking ViPER4Windows.dll...
if not exist "%AppDir%\ViPER4Windows.dll" (
	set "DllSource="
	if exist "%ProgramFiles%\ViPER4Windows\ViPER4Windows.dll" set "DllSource=%ProgramFiles%\ViPER4Windows\ViPER4Windows.dll"
	if not defined DllSource if exist "%ProgramFiles(x86)%\ViPER4Windows\ViPER4Windows.dll" set "DllSource=%ProgramFiles(x86)%\ViPER4Windows\ViPER4Windows.dll"
	if not defined DllSource if exist "%ProgramW6432%\ViPER4Windows\ViPER4Windows.dll" set "DllSource=%ProgramW6432%\ViPER4Windows\ViPER4Windows.dll"
	if not defined DllSource for /f "delims=" %%X in ('powershell -NoProfile -Command "$roots=@($env:ProgramFiles,[Environment]::GetEnvironmentVariable('ProgramFiles(x86)'),$env:ProgramW6432,$env:LOCALAPPDATA,'C:\')^|Where-Object{$_}^|Select-Object -Unique; foreach($r in $roots){$p=Join-Path $r 'ViPER4Windows\ViPER4Windows.dll'; if(Test-Path -LiteralPath $p){$p; break}}" 2^>nul') do set "DllSource=%%X"
	if defined DllSource (
		copy /Y "%DllSource%" "%AppDir%\ViPER4Windows.dll" >nul
		if errorlevel 1 (echo  [FAIL] Could not copy ViPER4Windows.dll.& pause & goto :CHOICE_MENU)
		echo  [DONE] ViPER4Windows.dll copied from %DllSource%.
	) else (
		echo  [FAIL] ViPER4Windows.dll not found on this machine.
		pause
		goto :CHOICE_MENU
	)
) else echo  [OK] ViPER4Windows.dll already present.
echo  [..] Registering ViPER APO COM class...
reg add "HKLM\SOFTWARE\Classes\CLSID\{DA2FB532-3014-4B93-AD05-21B2C620F9C2}" /ve /t REG_SZ /d "ViPER4WindowsAPO Class" /f >nul 2>&1
reg add "HKLM\SOFTWARE\Classes\CLSID\{DA2FB532-3014-4B93-AD05-21B2C620F9C2}\InprocServer32" /ve /t REG_SZ /d "%AppDir%\ViPER4Windows.dll" /f >nul 2>&1
reg add "HKLM\SOFTWARE\Classes\CLSID\{DA2FB532-3014-4B93-AD05-21B2C620F9C2}\InprocServer32" /v ThreadingModel /t REG_SZ /d Both /f >nul 2>&1
echo  [..] Applying ViPER APO to render endpoints...
set "V4W_APPDIR=%AppDir%"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText('%~f0'); $m=[regex]::Match($t,'(?s)###PS_PATCH_START###\r?\n(.*?)\r?\n###PS_PATCH_END###'); if(-not $m.Success){Write-Host '[FAIL] Embedded patch script missing.'; exit 2}; $p=Join-Path $env:TEMP 'v4w-patch.ps1'; [IO.File]::WriteAllText($p,$m.Groups[1].Value); & $p -AppDir $env:V4W_APPDIR; exit $LASTEXITCODE"
if errorlevel 1 echo  [WARN] Patch script reported an error; inspect output above.
echo  [..] Setting run-as-admin for ViPER4WindowsCtrlPanel.exe...
reg add "HKLM\%CompatLayers%" /v "%AppDir%\ViPER4WindowsCtrlPanel.exe" /t REG_SZ /d "RUNASADMIN" /f >nul 2>&1
reg add "HKCU\%CompatLayers%" /v "%AppDir%\ViPER4WindowsCtrlPanel.exe" /t REG_SZ /d "RUNASADMIN" /f >nul 2>&1
echo  Patch operation finished. Use option 3 to inspect current registry state.
call :RESTART_AUDIO_SERVICE
goto :CHOICE_MENU

:RESTART_AUDIO_SERVICE
title ViPER4Windows Patcher
echo  [..] Restarting Windows Audio services...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$j=Start-Job -ScriptBlock { $ErrorActionPreference='SilentlyContinue'; foreach($n in 'Audiosrv','AudioEndpointBuilder'){ $s=Get-Service -Name $n -ErrorAction SilentlyContinue; if($s -and $s.Status -ne 'Stopped'){ Stop-Service -Name $n -Force -ErrorAction SilentlyContinue } }; Start-Sleep -Seconds 2; foreach($n in 'AudioEndpointBuilder','Audiosrv'){ Start-Service -Name $n -ErrorAction SilentlyContinue }; Start-Sleep -Seconds 3 }; $done=Wait-Job $j -Timeout 30; if(-not $done){ Stop-Job $j -Force; Remove-Job $j -Force; $ok=$false } else { Receive-Job $j -ErrorAction SilentlyContinue | Out-Null; Remove-Job $j -Force; $ok=((Get-Service Audiosrv -ErrorAction SilentlyContinue).Status -eq 'Running' -and (Get-Service AudioEndpointBuilder -ErrorAction SilentlyContinue).Status -eq 'Running') }; if($ok){exit 0}else{exit 1}"
if errorlevel 1 (echo  [WARN] Audio service did not restart in time. Sign out or reboot instead.) else echo  [DONE] Audio services restarted.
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
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText('%~f0'); $m=[regex]::Match($t,'(?s)###PS_CLEAN_START###\r?\n(.*?)\r?\n###PS_CLEAN_END###'); if(-not $m.Success){Write-Host '[FAIL] Embedded clean script missing.'; exit 2}; $p=Join-Path $env:TEMP 'v4w-clean.ps1'; [IO.File]::WriteAllText($p,$m.Groups[1].Value); & $p; exit $LASTEXITCODE"
if errorlevel 1 echo  [WARN] Clean script reported an error; inspect output above.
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
exit /B 0

###PS_PATCH_START###
param([string]$AppDir = '')
$ErrorActionPreference = 'SilentlyContinue'

$viper = '{DA2FB532-3014-4B93-AD05-21B2C620F9C2}'
$pfx   = '{d04e05a6-594b-4fb6-a80d-01af5eed7d1d}'
$base  = 'SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render'
# Resolve ViPER4Windows install location (handles custom install paths).
function Resolve-V4WAppDir {
    param([string]$Hint)
    $candidates = @()
    if ($Hint) { $candidates += $Hint }
    foreach ($reg in @(
        'HKLM:\SOFTWARE\ViPER4Windows',
        'HKLM:\SOFTWARE\WOW6432Node\ViPER4Windows',
        'HKCU:\SOFTWARE\ViPER4Windows',
        'HKCU:\SOFTWARE\WOW6432Node\ViPER4Windows'
    )) {
        $cp = (Get-ItemProperty -Path $reg -Name ConfigPath -ErrorAction SilentlyContinue).ConfigPath
        if ($cp) { $candidates += ($cp -replace '\\DriverComm\\?$','') }
    }
    $clsid = 'HKLM:\SOFTWARE\Classes\CLSID\{DA2FB532-3014-4B93-AD05-21B2C620F9C2}\InprocServer32'
    $dll = (Get-Item -LiteralPath $clsid -ErrorAction SilentlyContinue).GetValue('')
    if ($dll) { $candidates += (Split-Path -Parent $dll) }
    foreach ($root in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramW6432, $env:LOCALAPPDATA, 'C:\')) {
        if ($root) { $candidates += (Join-Path $root 'ViPER4Windows') }
    }
    foreach ($c in $candidates | Where-Object { $_ } | Select-Object -Unique) {
        $d = $c.Trim().TrimEnd('\')
        if (Test-Path -LiteralPath (Join-Path $d 'ViPER4WindowsCtrlPanel.exe')) { return $d }
    }
    return $null
}

$resolvedAppDir = Resolve-V4WAppDir $AppDir
if ($resolvedAppDir) { Write-Output "appDir=$resolvedAppDir" } else { Write-Output "appDir=NOT_FOUND" }

function Enable-Privilege {
    param([string]$Name)
    $src = @'
using System;
using System.Runtime.InteropServices;
public static class V4WPrivPatch {
    [DllImport("advapi32.dll", SetLastError=true)]
    public static extern bool OpenProcessToken(IntPtr h, uint access, out IntPtr token);
    [DllImport("advapi32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
    public static extern bool LookupPrivilegeValue(string sys, string name, out long luid);
    [DllImport("advapi32.dll", SetLastError=true)]
    public static extern bool AdjustTokenPrivileges(IntPtr token, bool disableAll, ref LuidState state, int len, IntPtr prev, IntPtr ret);
    [StructLayout(LayoutKind.Sequential, Pack=1)]
    public struct LuidState { public int Count; public long Luid; public int Attr; }
    public static bool Enable(string name) {
        IntPtr tok;
        if (!OpenProcessToken(System.Diagnostics.Process.GetCurrentProcess().Handle, 0x28, out tok)) return false;
        LuidState s; s.Count = 1; s.Luid = 0; s.Attr = 2;
        if (!LookupPrivilegeValue(null, name, out s.Luid)) return false;
        return AdjustTokenPrivileges(tok, false, ref s, 0, IntPtr.Zero, IntPtr.Zero);
    }
}
'@
    Add-Type -TypeDefinition $src -ErrorAction SilentlyContinue | Out-Null
    [V4WPrivPatch]::Enable($Name) | Out-Null
}

Enable-Privilege 'SeTakeOwnershipPrivilege'
Enable-Privilege 'SeRestorePrivilege'

$admin = New-Object System.Security.Principal.NTAccount('BUILTIN', 'Administrators')
$rule  = New-Object System.Security.AccessControl.RegistryAccessRule($admin, 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow')

function Grant-FxWrite {
    param([string]$FxPath)
    try {
        $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey(
            $FxPath,
            [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree,
            [System.Security.AccessControl.RegistryRights]::TakeOwnership)
        if ($k) { $acl = $k.GetAccessControl(); $acl.SetOwner($admin); $k.SetAccessControl($acl); $k.Close() }

        $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey(
            $FxPath,
            [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree,
            [System.Security.AccessControl.RegistryRights]::ChangePermissions)
        if ($k) { $acl = $k.GetAccessControl(); $acl.ResetAccessRule($rule); $k.SetAccessControl($acl); $k.Close() }
    } catch { }
}

function Has-Viper {
    param([string]$FxPath)
    $p = Get-ItemProperty -Path "HKLM:\$FxPath" -ErrorAction SilentlyContinue
    if ($null -eq $p) { return $false }
    return [bool]($p.PSObject.Properties | Where-Object {
        $_.Name -notmatch '^PS' -and [string]$_.Value -ieq $viper
    })
}

$targets = @()
Get-ChildItem -Path "HKLM:\$base" -ErrorAction SilentlyContinue | ForEach-Object {
    $sub = $_.Name -replace '^HKEY_LOCAL_MACHINE\\', ''
    $fx  = Join-Path $sub 'FxProperties'
    if (Has-Viper $fx) { $targets += $fx }
}

if ($targets.Count -eq 0) {
    Get-ChildItem -Path "HKLM:\$base" -ErrorAction SilentlyContinue | ForEach-Object {
        $sub = $_.Name -replace '^HKEY_LOCAL_MACHINE\\', ''
        $fx  = Join-Path $sub 'FxProperties'
        $p   = Get-ItemProperty -Path "HKLM:\$fx" -ErrorAction SilentlyContinue
        if ($null -ne $p -and ($p.PSObject.Properties | Where-Object { [string]$_.Value -match 'REALTEKAPO' })) {
            $targets += $fx
        }
    }
}

if ($targets.Count -eq 0) {
    Get-ChildItem -Path "HKLM:\$base" -ErrorAction SilentlyContinue | ForEach-Object {
        $sub = $_.Name -replace '^HKEY_LOCAL_MACHINE\\', ''
        $targets += (Join-Path $sub 'FxProperties')
    }
}

$patched = 0
$cleaned = 0
Get-ChildItem -Path "HKLM:\$base" -ErrorAction SilentlyContinue | ForEach-Object {
    $sub = $_.Name -replace '^HKEY_LOCAL_MACHINE\\', ''
    $fx  = Join-Path $sub 'FxProperties'
    Grant-FxWrite $fx

    if ($targets -contains $fx) {
        try {
            New-ItemProperty -Path "HKLM:\$fx" -Name ($pfx + ',5') -PropertyType String -Value $viper -Force -ErrorAction Stop | Out-Null
            $patched++
        } catch { }

        foreach ($n in 6, 7) {
            try {
                Remove-ItemProperty -Path "HKLM:\$fx" -Name ($pfx + ',' + $n) -Force -ErrorAction Stop
                $cleaned++
            } catch { }
        }
    } else {
        $p = Get-ItemProperty -Path "HKLM:\$fx" -ErrorAction SilentlyContinue
        if ($null -ne $p) {
            $p.PSObject.Properties |
                Where-Object { $_.Name -notmatch '^PS' -and [string]$_.Value -ieq $viper } |
                ForEach-Object {
                    try {
                        Remove-ItemProperty -Path "HKLM:\$fx" -Name $_.Name -Force -ErrorAction Stop
                        $cleaned++
                    } catch { }
                }
        }
    }
}

Write-Output "patched=$patched cleaned=$cleaned"
###PS_PATCH_END###

###PS_CLEAN_START###
$ErrorActionPreference = 'SilentlyContinue'

$viper = '{DA2FB532-3014-4B93-AD05-21B2C620F9C2}'
$base  = 'SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render'

function Enable-Privilege {
    param([string]$Name)
    $src = @'
using System;
using System.Runtime.InteropServices;
public static class V4WPriv {
    [DllImport("advapi32.dll", SetLastError=true)]
    public static extern bool OpenProcessToken(IntPtr h, uint access, out IntPtr token);
    [DllImport("advapi32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
    public static extern bool LookupPrivilegeValue(string sys, string name, out long luid);
    [DllImport("advapi32.dll", SetLastError=true)]
    public static extern bool AdjustTokenPrivileges(IntPtr token, bool disableAll, ref LuidState state, int len, IntPtr prev, IntPtr ret);
    [StructLayout(LayoutKind.Sequential, Pack=1)]
    public struct LuidState { public int Count; public long Luid; public int Attr; }
    public static bool Enable(string name) {
        IntPtr tok;
        if (!OpenProcessToken(System.Diagnostics.Process.GetCurrentProcess().Handle, 0x28, out tok)) return false;
        LuidState s; s.Count = 1; s.Luid = 0; s.Attr = 2;
        if (!LookupPrivilegeValue(null, name, out s.Luid)) return false;
        return AdjustTokenPrivileges(tok, false, ref s, 0, IntPtr.Zero, IntPtr.Zero);
    }
}
'@
    Add-Type -TypeDefinition $src -ErrorAction SilentlyContinue | Out-Null
    [V4WPriv]::Enable($Name) | Out-Null
}

Enable-Privilege 'SeTakeOwnershipPrivilege'
Enable-Privilege 'SeRestorePrivilege'

$admin = New-Object System.Security.Principal.NTAccount('BUILTIN', 'Administrators')
$rule  = New-Object System.Security.AccessControl.RegistryAccessRule($admin, 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow')

$removed = 0
Get-ChildItem -Path "HKLM:\$base" -ErrorAction SilentlyContinue | ForEach-Object {
    $sub = $_.Name -replace '^HKEY_LOCAL_MACHINE\\', ''
    $fx  = Join-Path $sub 'FxProperties'

    try {
        $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey(
            $fx,
            [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree,
            [System.Security.AccessControl.RegistryRights]::TakeOwnership)
        if ($k) { $acl = $k.GetAccessControl(); $acl.SetOwner($admin); $k.SetAccessControl($acl); $k.Close() }

        $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey(
            $fx,
            [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree,
            [System.Security.AccessControl.RegistryRights]::ChangePermissions)
        if ($k) { $acl = $k.GetAccessControl(); $acl.ResetAccessRule($rule); $k.SetAccessControl($acl); $k.Close() }
    } catch { }

    $props = Get-ItemProperty -Path "HKLM:\$fx" -ErrorAction SilentlyContinue
    if ($null -eq $props) { return }

    $props.PSObject.Properties |
        Where-Object { $_.Name -notmatch '^PS' -and [string]$_.Value -ieq $viper } |
        ForEach-Object {
            try {
                Remove-ItemProperty -Path "HKLM:\$fx" -Name $_.Name -Force -ErrorAction Stop
                $removed++
            } catch { }
        }
}

Write-Output "removed=$removed"
###PS_CLEAN_END###
