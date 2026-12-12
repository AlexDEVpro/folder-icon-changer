# Folder Icon Changer for Windows 11

![Vibe Coded with Gemini](https://shields.io/badge/Vibe_Coded_with-Gemini-4285F4?logo=googlegemini&logoColor=white)
![License: MIT](https://shields.io/badge/License-MIT-yellow.svg)

A lightweight, silent utility for Windows 11 that fixes folder icon display issues and lets you change icons for any folder, including protected system directories like `C:\Users`, `C:\Windows`, `C:\Program Files`, and `C:\inetpub`.

## Why This Exists

In Windows 11, changing a folder icon often fails or doesn't update immediately due to:
1. Missing `+S` (System) and `+H` (Hidden) attributes on `desktop.ini` or `+R` (Read-Only) on the target folder.
2. Encoding issues (Windows requires `UTF-16 LE` when paths contain non-ASCII characters).
3. Permission errors in protected directories where the standard **Properties → Customize** dialog fails silently.
4. Aggressive Explorer icon caching in Windows 11.

This tool handles all of these automatically without leaving temporary files behind.

## Features

- **Native Windows Icon Picker (`PickIconDlg`):** Opens the standard system icon dialog directly at your mouse cursor position (multi-monitor aware).
- **Safe `desktop.ini` Merging:** Updates only the `IconResource` entry inside `[.ShellClassInfo]` in `UTF-16 LE`, preserving existing keys such as `LocalizedResourceName` (e.g., in `C:\Users`).
- **Smart UAC Elevation:** Runs without admin rights on standard folders. Automatically requests elevation only when writing to protected directories, passing parameters securely in memory via Base64.
- **Intelligent Explorer Refresh:**
  - **Standard folders:** Updates the icon immediately via native Shell API (`SHGetSetFolderCustomSettings` + PIDL `SHChangeNotify`) without restarting Explorer.
  - **Protected folders (after UAC):** Restarts `explorer.exe` and automatically reopens your previously open File Explorer windows.
- **Completely Silent Execution:** Uses a minimal VBScript wrapper (`SilentLaunch.vbs`) so no console windows flash on screen.

## Project Files

- `FolderIconChanger.bat` — Main hybrid Batch/PowerShell script.
- `SilentLaunch.vbs` — Windowless launcher wrapper.
- `Context menu item - Add.bat` — One-click installer for the File Explorer context menu (`HKCU`, no admin rights required).
- `Context menu item - Remove.bat` — Clean uninstaller that removes the context menu entries.

## Installation & Usage

1. Place all four files into a permanent folder (e.g., `C:\Tools\FolderIconChanger`).
2. Run **`Context menu item - Add.bat`** to register the context menu items for your user account.
3. Right-click any folder (or the empty background inside an open folder) and select **Change folder icon...**
   *(Note: If you use the default Windows 11 compact context menu and don't see the option right away, click **Show more options** or use `Shift + Right-Click`.)*
4. Choose your icon and click **OK**.

> **Tip:** If you move the folder containing these scripts to a different path later, simply run `Context menu item - Add.bat` again to update the registry paths.

### Alternative Ways to Run
- **Drag-and-drop a folder** onto `FolderIconChanger.bat` to change its icon.
- **Drag-and-drop an `.ico`, `.exe`, or `.dll` file** onto `FolderIconChanger.bat` to open the icon picker pre-loaded with that file for the script's current directory.

## Uninstallation

Run **`Context menu item - Remove.bat`** to remove the context menu entries from the registry, then delete the script folder.

## License

This project is licensed under the [MIT License](LICENSE).

---
*Vibe coded with [Gemini](https://google.com).*