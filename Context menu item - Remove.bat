@echo off
chcp 65001 >nul
setlocal
title Folder Icon Changer - Remove Context Menu Item

set "KEY_DIR=HKCU\Software\Classes\Directory\shell\FolderIconChanger"
set "KEY_BG=HKCU\Software\Classes\Directory\Background\shell\FolderIconChanger"

echo [INFO] Removing Folder Icon Changer from context menu...
echo.

reg delete "%KEY_DIR%" /f >nul 2>&1
reg delete "%KEY_BG%" /f >nul 2>&1

echo [OK] Context menu items removed.
echo.
pause