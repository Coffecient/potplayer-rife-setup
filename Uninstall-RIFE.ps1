#requires -Version 5.1
[CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
param([string]$InstallDir)

$ErrorActionPreference = 'Stop'
$markerName = '.potplayer-rife-v1'
if (-not $InstallDir) {
    if ([IO.File]::Exists((Join-Path $PSScriptRoot $markerName))) {
        $InstallDir = $PSScriptRoot
    } else {
        $defaultDir = Join-Path $env:LOCALAPPDATA 'PotPlayer-RIFE'
        $InstallDir = Read-Host "输入安装目录，或按回车选择 $defaultDir"
        if (-not $InstallDir) { $InstallDir = $defaultDir }
    }
}
$dir = Get-Item -LiteralPath $InstallDir.Trim('"') -Force
$root = $dir.FullName
$marker = Join-Path $root $markerName
if (-not $dir.PSIsContainer -or -not $dir.Parent -or -not [IO.File]::Exists($marker)) {
    throw "不是本工具的安装目录，未删除任何内容：$root"
}

function Assert-NotLink($Item) {
    if ($Item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw "安装路径中有链接，未继续卸载：$($Item.FullName)"
    }
}

function Test-RemovalTree($Folder) {
    # Inspect each level without following junctions (including on Windows PowerShell 5.1).
    foreach ($item in $Folder.EnumerateFileSystemInfos()) {
        Assert-NotLink $item
        if ($item -is [IO.DirectoryInfo]) { Test-RemovalTree $item }
    }
}

Assert-NotLink $dir
Assert-NotLink (Get-Item -LiteralPath $marker -Force)
if (-not $PSCmdlet.ShouldProcess($root, '卸载 PotPlayer-RIFE（包括已安装的播放脚本）')) { return }
$lock = [IO.File]::Open($marker, 'Open', 'ReadWrite', 'Delete')
try {
    $trees = @()
    foreach ($name in 'runtime', 'SynthFilter') {
        $path = Join-Path $root $name
        if ([IO.Directory]::Exists($path)) {
            $folder = Get-Item -LiteralPath $path -Force
            Assert-NotLink $folder
            Test-RemovalTree $folder
            $trees += $folder
        }
    }
    foreach ($name in 'scripts', 'downloads') {
        $path = Join-Path $root $name
        if ([IO.Directory]::Exists($path)) { Assert-NotLink (Get-Item -LiteralPath $path -Force) }
    }
    $backup = Join-Path $root 'previous-VSSCRIPT_PATH.txt'
    $dll = Join-Path $root 'runtime\Lib\site-packages\vapoursynth\vsscript.dll'
    if ([Environment]::GetEnvironmentVariable('VSSCRIPT_PATH', 'User') -eq $dll) {
        $previous = [NullString]::Value
        if ([IO.File]::Exists($backup)) {
            Assert-NotLink (Get-Item -LiteralPath $backup -Force)
            $previous = [IO.File]::ReadAllText($backup)
        }
        [Environment]::SetEnvironmentVariable('VSSCRIPT_PATH', $previous, 'User')
    }
    # Remove the ready flag first so a failed uninstall can also be repaired by reinstalling.
    [IO.File]::Delete((Join-Path $root '.runtime-ready-v1'))
    foreach ($folder in $trees) {
        Remove-Item -LiteralPath $folder.FullName -Recurse -Force -Confirm:$false
    }
    $downloads = Join-Path $root 'downloads'
    if ([IO.Directory]::Exists($downloads)) {
        foreach ($name in 'python-3.13.12-embed-amd64.zip', 'VapourSynth64-Portable-R79.zip',
            'pip-25.3-py3-none-any.whl', 'SynthFilters.zip', '7zr.exe', 'rife_v4.25_lite.7z',
            'vsmlrt-windows-x64-tensorrt.v15.16.7z.001', 'vsmlrt-windows-x64-tensorrt.v15.16.7z.002') {
            [IO.File]::Delete((Join-Path $downloads $name))
            [IO.File]::Delete((Join-Path $downloads "$name.part"))
        }
    }
    $scripts = Join-Path $root 'scripts'
    if ([IO.Directory]::Exists($scripts)) {
        foreach ($name in 'RIFE_TRT.vpy', 'test.vpy', 'RIFE_TRT_config.html') {
            [IO.File]::Delete((Join-Path $scripts $name))
        }
    }
    foreach ($path in $scripts, $downloads) {
        if ([IO.Directory]::Exists($path) -and -not [IO.Directory]::GetFileSystemEntries($path).Count) {
            [IO.Directory]::Delete($path)
        }
    }
    [IO.File]::Delete($backup)
    [IO.File]::Delete((Join-Path $root 'Uninstall-RIFE.cmd'))
    [IO.File]::Delete((Join-Path $root 'Uninstall-RIFE.ps1'))
    [IO.File]::Delete($marker)
} finally {
    $lock.Dispose()
}
if (-not [IO.Directory]::GetFileSystemEntries($root).Count) {
    try { [IO.Directory]::Delete($root) }
    catch [IO.IOException] { Write-Host "空目录仍被占用，稍后可以手动删除：$root" }
}
Write-Host '已卸载 PotPlayer-RIFE。未删除共享引擎缓存。'
