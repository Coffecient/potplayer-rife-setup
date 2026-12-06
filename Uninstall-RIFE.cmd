@echo off
rem SPDX-FileCopyrightText: 2026 Coffecient
rem SPDX-License-Identifier: GPL-3.0-only
setlocal
set "PSModulePath="
set "uninstaller=%~dp0Uninstall-RIFE.ps1"
if /i "%CD%\"=="%~dp0" cd /d "%TEMP%"
rem End this batch context before PowerShell removes the launcher itself.
if "%~1"=="" goto interactive
(goto) 2>nul & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%uninstaller%" %*
:interactive
(goto) 2>nul & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%uninstaller%" || pause
