@echo off
rem SPDX-FileCopyrightText: 2026 Coffecient
rem SPDX-License-Identifier: GPL-3.0-only
setlocal
rem Let Windows PowerShell load its own built-in modules when launched from pwsh 7.
set "PSModulePath="
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-RIFE.ps1" %*
set "install_result=%errorlevel%"
if "%~1"=="" pause
exit /b %install_result%
