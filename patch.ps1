$ErrorActionPreference = 'SilentlyContinue'

$viper = '{DA2FB532-3014-4B93-AD05-21B2C620F9C2}'
$pfx   = '{d04e05a6-594b-4fb6-a80d-01af5eed7d1d}'
$base  = 'SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render'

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
