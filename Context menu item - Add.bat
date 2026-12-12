@echo off
chcp 65001 >nul
setlocal
title Folder Icon Changer - Add Context Menu Item

set "BASE_DIR=%~dp0"
set "VBS_PATH=%BASE_DIR%SilentLaunch.vbs"
set "BAT_PATH=%BASE_DIR%FolderIconChanger.bat"

set "KEY_DIR=HKCU\Software\Classes\Directory\shell\FolderIconChanger"
set "KEY_BG=HKCU\Software\Classes\Directory\Background\shell\FolderIconChanger"

if not exist "%VBS_PATH%" (
    echo [ERROR] SilentLaunch.vbs not found in:
    echo         "%BASE_DIR%"
    echo.
    echo Please keep all project files in the same folder before running this installer.
    echo.
    pause
    exit /b 1
)

if not exist "%BAT_PATH%" (
    echo [ERROR] FolderIconChanger.bat not found in:
    echo         "%BASE_DIR%"
    echo.
    echo Please keep all project files in the same folder before running this installer.
    echo.
    pause
    exit /b 1
)

echo [INFO] Adding context menu items for:
echo        "%BASE_DIR%"
echo.

:: Right-click on a folder
reg add "%KEY_DIR%" /ve /t REG_SZ /d "Change folder icon..." /f >nul
reg add "%KEY_DIR%" /v "Icon" /t REG_SZ /d "shell32.dll,43" /f >nul
reg add "%KEY_DIR%\command" /ve /t REG_SZ /d "wscript.exe \"%VBS_PATH%\" \"%%1\"" /f >nul

:: Right-click on empty background inside an open folder
reg add "%KEY_BG%" /ve /t REG_SZ /d "Change folder icon..." /f >nul
reg add "%KEY_BG%" /v "Icon" /t REG_SZ /d "shell32.dll,43" /f >nul
reg add "%KEY_BG%\command" /ve /t REG_SZ /d "wscript.exe \"%VBS_PATH%\" \"%%V\"" /f >nul

echo [OK] Context menu items installed successfully!
echo.
echo Note: If you move this folder to another location later,
echo simply run "Context menu item - Add.bat" again to update the paths.
echo.
pause