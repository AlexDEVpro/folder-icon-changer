<# :
@echo off
chcp 65001 >nul
title Folder Icon Changer
set "SCRIPT_PATH=%~f0"
set "TARGET_ARG=%~1"
set "ELEVATED_DIR=%~2"
set "ELEVATED_PAYLOAD=%~3"
powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command "Get-Content -LiteralPath $env:SCRIPT_PATH -Raw -Encoding UTF8 | Invoke-Expression"
exit /b
#>

$ErrorActionPreference = 'Stop'
$scriptPath = $env:SCRIPT_PATH

# Resolve target directory: from elevated argument, command-line path (context menu/drag-and-drop), or script's own folder
if ($env:TARGET_ARG -eq 'admin') {
    $targetDir = $env:ELEVATED_DIR.TrimEnd('\')
} elseif ($env:TARGET_ARG -and (Test-Path -LiteralPath $env:TARGET_ARG -PathType Container)) {
    $targetDir = $env:TARGET_ARG.TrimEnd('\')
} else {
    $targetDir = (Split-Path -Parent $scriptPath).TrimEnd('\')
}
$iniPath = Join-Path $targetDir 'desktop.ini'

function Show-ErrorBox($message) {
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.MessageBox]::Show($message, 'Folder Icon Changer - Error', 'OK', 'Error') | Out-Null
}

function Update-DesktopIni($filePath, $iconPath, $iconIndex) {
    if (Test-Path -LiteralPath $filePath) {
        [System.IO.File]::SetAttributes($filePath, [System.IO.FileAttributes]::Normal)
    }
    $newIconLine = "IconResource=$iconPath,$iconIndex"
    $lines = New-Object 'System.Collections.Generic.List[string]'
    if (Test-Path -LiteralPath $filePath) {
        $rawLines = [System.IO.File]::ReadAllLines($filePath)
        if ($rawLines) { $lines.AddRange([string[]]$rawLines) }
    }

    $inShellSection = $false
    $foundShellSection = $false
    $isUpdated = $false

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $trimmed = $lines[$i].Trim()
        if ($trimmed -match '^\[.+\]$') {
            if ($inShellSection -and -not $isUpdated) {
                $lines.Insert($i, $newIconLine)
                $isUpdated = $true
                $i++
            }
            $inShellSection = ($trimmed -ieq '[.ShellClassInfo]')
            if ($inShellSection) { $foundShellSection = $true }
        } elseif ($inShellSection) {
            if ($trimmed -match '^(?i)IconResource\s*=') {
                if (-not $isUpdated) {
                    $lines[$i] = $newIconLine
                    $isUpdated = $true
                } else {
                    $lines.RemoveAt($i)
                    $i--
                }
            } elseif ($trimmed -match '^(?i)(IconFile|IconIndex)\s*=') {
                $lines.RemoveAt($i)
                $i--
            }
        }
    }

    if (-not $foundShellSection) {
        if ($lines.Count -gt 0 -and $lines[$lines.Count - 1] -ne '') { $lines.Add('') }
        $lines.Add('[.ShellClassInfo]')
        $lines.Add($newIconLine)
    } elseif (-not $isUpdated) {
        $lines.Add($newIconLine)
    }

    [System.IO.File]::WriteAllLines($filePath, $lines, [System.Text.Encoding]::Unicode)
    [System.IO.File]::SetAttributes($filePath, [System.IO.FileAttributes]([int][System.IO.FileAttributes]::Hidden -bor [int][System.IO.FileAttributes]::System))
    $dirInfo = [System.IO.DirectoryInfo]::new($targetDir)
    $dirInfo.Attributes = [System.IO.FileAttributes]([int]$dirInfo.Attributes -bor [int][System.IO.FileAttributes]::ReadOnly)
}

# Elevated execution branch (decodes Base64 icon payload without temporary files)
if ($env:TARGET_ARG -eq 'admin') {
    try {
        $base64 = $env:ELEVATED_PAYLOAD
        $padding = $base64.Length % 4
        if ($padding -gt 0) { $base64 += '=' * (4 - $padding) }
        $decoded = [System.Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($base64))
        $iconParts = $decoded -split '\|', 2
        Update-DesktopIni $iniPath $iconParts[0] $iconParts[1]
    } catch {
        Show-ErrorBox $_.Exception.Message
        exit 1
    }
    exit 0
}

Add-Type -ReferencedAssemblies 'System.Windows.Forms' -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;
using System.Windows.Forms;

public class ShellNative {
    [StructLayout(LayoutKind.Sequential)]
    public struct POINT {
        public int X;
        public int Y;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct SHFOLDERCUSTOMSETTINGS {
        public uint dwSize;
        public uint dwMask;
        public IntPtr pvid;
        public string pszWebViewTemplate;
        public uint cchWebViewTemplate;
        public string pszWebViewTemplateVersion;
        public string pszInfoTip;
        public uint cchInfoTip;
        public IntPtr pclsid;
        public uint dwFlags;
        public string pszIconFile;
        public uint cchIconFile;
        public int iIconIndex;
        public string pszLogo;
        public uint cchLogo;
    }

    [DllImport("user32.dll")]
    public static extern bool GetCursorPos(out POINT lpPoint);

    [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
    public static extern int PickIconDlg(IntPtr hwnd, StringBuilder pszIconPath, int cchIconPath, ref int piIconIndex);

    [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
    public static extern int SHGetSetFolderCustomSettings(ref SHFOLDERCUSTOMSETTINGS pfcs, string pszPath, uint dwReadWrite);

    [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
    public static extern IntPtr ILCreateFromPathW(string pszPath);

    [DllImport("shell32.dll")]
    public static extern void ILFree(IntPtr pidl);

    [DllImport("shell32.dll")]
    public static extern void SHChangeNotify(int wEventId, uint uFlags, IntPtr dwItem1, IntPtr dwItem2);

    public static int ShowIconDialogAtCursor(StringBuilder pathBuffer, ref int iconIndex) {
        POINT pt;
        GetCursorPos(out pt);

        NativeWindow owner = new NativeWindow();
        CreateParams cp = new CreateParams();
        cp.X = pt.X;
        cp.Y = pt.Y;
        cp.Width = 0;
        cp.Height = 0;
        cp.Style = unchecked((int)0x80000000); // WS_POPUP
        owner.CreateHandle(cp);

        try {
            return PickIconDlg(owner.Handle, pathBuffer, pathBuffer.Capacity, ref iconIndex);
        } finally {
            owner.DestroyHandle();
        }
    }
}
'@

# Use dragged-and-drop icon file if provided, otherwise default to SHELL32.dll
$initialIcon = if ($env:TARGET_ARG -and (Test-Path -LiteralPath $env:TARGET_ARG -PathType Leaf)) {
    $env:TARGET_ARG
} else {
    "$env:SystemRoot\System32\SHELL32.dll"
}

$pathBuffer = [System.Text.StringBuilder]::new(260)
$pathBuffer.Append($initialIcon) | Out-Null
$iconIndex = 0

if ([ShellNative]::ShowIconDialogAtCursor($pathBuffer, [ref]$iconIndex) -ne 1) {
    if (Test-Path -LiteralPath $iniPath) {
        try {
            [System.IO.File]::SetAttributes($iniPath, [System.IO.FileAttributes]([int][System.IO.FileAttributes]::Hidden -bor [int][System.IO.FileAttributes]::System))
            $dirInfo = [System.IO.DirectoryInfo]::new($targetDir)
            $dirInfo.Attributes = [System.IO.FileAttributes]([int]$dirInfo.Attributes -bor [int][System.IO.FileAttributes]::ReadOnly)
        } catch {}
    }
    exit 0
}

$selectedIconPath = $pathBuffer.ToString()
$elevationNeeded = $false

try {
    Update-DesktopIni $iniPath $selectedIconPath $iconIndex
} catch {
    $elevationNeeded = $true
    $encodedPayload = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes("$selectedIconPath|$iconIndex"))
    $elevatedCmd = "`"`"$scriptPath`" admin `"$targetDir`" `"$encodedPayload`"`""
    try {
        Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', $elevatedCmd -Verb RunAs -WindowStyle Hidden -Wait
    } catch {
        # User canceled UAC prompt
        exit 0
    }
}

if ($elevationNeeded) {
    $shellApp = New-Object -ComObject Shell.Application
    $openPaths = @($shellApp.Windows() | ForEach-Object { try { ([Uri]$_.LocationURL).LocalPath } catch {} } | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique)
    Stop-Process -Name explorer -Force
    Start-Sleep -Seconds 1
    if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
    Start-Sleep -Seconds 2
    foreach ($path in $openPaths) { Invoke-Item -LiteralPath $path }
} else {
    $fcs = New-Object ShellNative+SHFOLDERCUSTOMSETTINGS
    $fcs.dwSize = [System.Runtime.InteropServices.Marshal]::SizeOf($fcs)
    $fcs.dwMask = 0x10
    $fcs.pszIconFile = $selectedIconPath
    $fcs.iIconIndex = $iconIndex
    [ShellNative]::SHGetSetFolderCustomSettings([ref]$fcs, $targetDir, 2) | Out-Null

    $pidl = [ShellNative]::ILCreateFromPathW($targetDir)
    if ($pidl -ne [IntPtr]::Zero) {
        [ShellNative]::SHChangeNotify(0x00000800, 0x0000, $pidl, [IntPtr]::Zero)
        [ShellNative]::SHChangeNotify(0x00001000, 0x0000, $pidl, [IntPtr]::Zero)
        [ShellNative]::SHChangeNotify(0x00002000, 0x0000, $pidl, [IntPtr]::Zero)
        [ShellNative]::ILFree($pidl)
    }
    Start-Process -FilePath 'ie4uinit.exe' -ArgumentList '-show' -WindowStyle Hidden -Wait
}
