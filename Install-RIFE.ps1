#requires -Version 5.1
# SPDX-FileCopyrightText: 2026 Coffecient
# SPDX-License-Identifier: GPL-3.0-only
[CmdletBinding()]
param(
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'PotPlayer-RIFE'),
    [string]$PipIndexUrl = 'https://pypi.org/simple',
    [string]$GitHubProxy = '',
    [switch]$NoRegister,
    [switch]$ReplaceRegistration
)

$ErrorActionPreference = 'Stop'
if (-not [Environment]::Is64BitProcess -or $env:OS -ne 'Windows_NT') {
    throw '请使用 64 位 Windows PowerShell 或 PowerShell 7。'
}

function Test-HttpsBase([string]$Address) {
    $uri = $Address -as [uri]
    if (-not $uri.IsAbsoluteUri -or $uri.Scheme -ne 'https' -or $uri.Query -or $uri.Fragment -or $uri.UserInfo) {
        throw "请填写 HTTPS 基址（不含凭据、查询或片段）：$Address"
    }
}

function Get-PipWheelUrl([string]$WheelName) {
    # PEP 503 indexes may return relative links (as on Tsinghua) or absolute ones.
    $index = [uri]($PipIndexUrl.TrimEnd('/') + '/pip/')
    $html = & $curl -q -fsSL --proto '=https' --proto-redir '=https' --max-time 90 $index.AbsoluteUri
    if ($LASTEXITCODE -ne 0) { throw "无法访问 pip 索引：$index" }
    $pattern = '(?i)href\s*=\s*["'']([^"''#?]*' + [regex]::Escape($WheelName) + '(?:[?#][^"'']*)?)["'']'
    $link = [regex]::Match(($html -join "`n"), $pattern)
    if (-not $link.Success) { throw "镜像未提供 $WheelName，请换用其他 -PipIndexUrl。" }
    return [uri]::new($index, [Net.WebUtility]::HtmlDecode($link.Groups[1].Value)).AbsoluteUri
}

function Get-Package([string]$Name, [string]$Url, [string]$Sha256) {
    $file = Join-Path $cache $Name
    if ([IO.File]::Exists($file)) {
        if ((Get-FileHash -LiteralPath $file).Hash -eq $Sha256) { return $file }
        throw "缓存校验失败，请移除或替换此文件后重试：$file"
    }
    $partial = "$file.part"
    if ([IO.File]::Exists($partial) -and (Get-FileHash -LiteralPath $partial).Hash -eq $Sha256) {
        [IO.File]::Move($partial, $file)
        return $file
    }
    if (-not $Url) { $Url = Get-PipWheelUrl $Name }
    if ($GitHubProxy -and $Url.StartsWith('https://github.com/')) {
        $Url = $GitHubProxy.TrimEnd('/') + '/' + $Url
    }
    Write-Host "下载 $Name（中断后可重跑）"
    $progressFlag = if ([Console]::IsErrorRedirected) { '--silent' } else { '--progress-bar' }
    $options = @('-q', '-fL', $progressFlag, '--show-error', '--proto', '=https', '--proto-redir', '=https',
        '--retry', '2', '--connect-timeout', '20', '--speed-limit', '512', '--speed-time', '120')
    & $curl @options -C - -o $partial $Url
    if ($LASTEXITCODE -eq 33) {
        # Some proxies do not implement HTTP Range. Restart just this file.
        & $curl @options -o $partial $Url
    }
    if ($LASTEXITCODE -ne 0) { throw "下载失败：$Url；可重试，或将同名完整原包放入 $cache。" }
    if ((Get-FileHash -LiteralPath $partial).Hash -ne $Sha256) {
        [IO.File]::Delete($partial)
        throw "$Name 的 SHA-256 与锁定值不符，未使用该文件。请检查镜像或改用直连。"
    }
    [IO.File]::Move($partial, $file)
    return $file
}

function Expand-SevenZip([string]$Archive, [string]$Destination, [string[]]$Members) {
    & $sevenZip x -y "-o$Destination" $Archive @Members
    if ($LASTEXITCODE -ne 0) { throw "解压失败：$Archive；请检查剩余空间和分卷。" }
}

function Install-Runtime {
    $release = 'https://github.com/AmusementClub/vs-mlrt/releases/download'
    $bundle = 'vsmlrt-windows-x64-tensorrt.v15.16.7z'
    $pyZip = Get-Package 'python-3.13.12-embed-amd64.zip' 'https://www.python.org/ftp/python/3.13.12/python-3.13.12-embed-amd64.zip' '76f238f606250c87c6beac75dccd35ee99070a13490555936abb6cb64ecce3d0'
    # vstrt v15.16 is an API 3 plugin. VapourSynth removed API 3 in R80.
    $vsZip = Get-Package 'VapourSynth64-Portable-R79.zip' 'https://github.com/vapoursynth/vapoursynth/releases/download/R79/VapourSynth64-Portable-R79.zip' '625b3410d903943107291592e90d6f521f829ebb8291d952ee91b8d674bbb153'
    $pip = Get-Package 'pip-25.3-py3-none-any.whl' '' '9655943313a94722b7774661c21049070f6bbb0a1516bf02f7c8d5d9201514cd'
    $filterZip = Get-Package 'SynthFilters.zip' 'https://github.com/CrendKing/avisynth_filter/releases/download/v1.4.10/SynthFilters.zip' '5684c36f185a70e495dcddf630899c280f4afe37aab941b282206b735cde1a03'
    $sevenZip = Get-Package '7zr.exe' 'https://github.com/ip7z/7zip/releases/download/26.06/7zr.exe' 'e80db2dad715a6c5adabe292d31ed54e11f4e9b99ca349827b50573b175891bc'
    $model = Get-Package 'rife_v4.25_lite.7z' "$release/external-models/rife_v4.25_lite.7z" '7d53e29fff5e67345b19f4ce97dfd1e34b490eedc752df2236904fda1a13842c'
    $part1 = Get-Package "$bundle.001" "$release/v15.16/$bundle.001" '9fe674f62b9d33a369e7bd6584052986af4c81b12a82b75e5d82aad7c06733cb'
    $null = Get-Package "$bundle.002" "$release/v15.16/$bundle.002" '387b295726bd159f5b4965d0ee8d55bb377f1d8a2add7f623324c60cece44a16'

    Write-Host '部署便携 Python、VapourSynth 和 64 位滤镜…'
    Expand-Archive -LiteralPath $pyZip -DestinationPath $runtime -Force
    Expand-Archive -LiteralPath $vsZip -DestinationPath $runtime -Force
    $pth = Join-Path $runtime 'python313._pth'
    if ('Lib\site-packages' -notin [IO.File]::ReadAllLines($pth)) {
        [IO.File]::AppendAllText($pth, "`r`nLib\site-packages`r`n")
    }
    $vsWheel = Get-Item -LiteralPath (Join-Path $runtime 'wheel\vapoursynth-79-cp312-abi3-win_amd64.whl')
    # Bootstrap from the verified pure-Python wheel, without get-pip.py or global Python.
    $bootstrap = "import runpy, sys; sys.path.insert(0, sys.argv.pop(1)); runpy.run_module('pip', run_name='__main__')"
    & $python -c $bootstrap $pip --isolated --disable-pip-version-check install --no-index --no-deps --force-reinstall --no-warn-script-location $pip $vsWheel.FullName
    if ($LASTEXITCODE -ne 0) { throw '便携 Python 安装 wheel 失败。' }
    Expand-Archive -LiteralPath $filterZip -DestinationPath (Split-Path $filter) -Force

    Write-Host '展开 TensorRT 运行库与 RIFE 模型…'
    Expand-SevenZip $part1 $plugins @('vsmlrt-cuda', 'vstrt.dll', 'vsmlrt.py')
    Move-Item -LiteralPath (Join-Path $plugins 'vsmlrt.py') -Destination (Join-Path $site 'vsmlrt.py') -Force
    Expand-SevenZip $model (Join-Path $plugins 'models') @('rife', 'rife_v2')
}

function Test-Runtime {
    foreach ($file in @($filter, $dll, "$plugins\vstrt.dll", "$plugins\vsmlrt-cuda\trtexec.exe",
            "$plugins\models\rife\rife_v4.25_lite.onnx", "$plugins\models\rife_v2\rife_v4.25_lite.onnx")) {
        if (-not [IO.File]::Exists($file)) { throw "部署不完整，找不到 $file" }
    }
    & $python -c "import sys, os, vapoursynth as vs, vsmlrt; assert os.path.samefile(vs.core.trt.Version()['path'].decode(), sys.argv[1]); print('OK: vs-mlrt', vsmlrt.__version__, vsmlrt.RIFEModel.v4_25_lite.name)" "$plugins\vstrt.dll"
    if ($LASTEXITCODE -ne 0) { throw 'TensorRT 插件自检失败。请核对 NVIDIA 驱动与 VC++ x64 运行库。' }
}

Test-HttpsBase $PipIndexUrl
if ($GitHubProxy) { Test-HttpsBase $GitHubProxy }
$InstallDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($InstallDir)
$cache = Join-Path $InstallDir 'downloads'
$runtime = Join-Path $InstallDir 'runtime'
$site = Join-Path $runtime 'Lib\site-packages'
$plugins = Join-Path $site 'vapoursynth\plugins'
$dll = Join-Path $site 'vapoursynth\vsscript.dll'
$python = Join-Path $runtime 'python.exe'
$filter = Join-Path $InstallDir 'SynthFilter\vapoursynth_filter_64.ax'
$scripts = Join-Path $InstallDir 'scripts'
$scriptNames = 'RIFE_TRT.vpy', 'RIFE_TRT_config.html', 'test.vpy'
$uninstallFiles = 'Uninstall-RIFE.cmd', 'Uninstall-RIFE.ps1'
$lockFile = Join-Path $InstallDir '.potplayer-rife-v1'
$ready = Join-Path $InstallDir '.runtime-ready-v1'
$curl = (Get-Command curl.exe -CommandType Application | Select-Object -First 1).Source
foreach ($name in $scriptNames) {
    if (-not [IO.File]::Exists("$PSScriptRoot\vs-scripts\$name")) { throw "缺少 $name，请先解压完整项目。" }
}

[IO.Directory]::CreateDirectory($InstallDir) | Out-Null
$lockMode = [IO.FileMode]::Open
if (-not [IO.File]::Exists($lockFile)) {
    $entries = @([IO.Directory]::EnumerateFileSystemEntries($InstallDir))
    $onlyCache = $entries.Count -eq 1 -and $entries[0] -eq $cache -and [IO.Directory]::Exists($cache)
    if ($entries.Count -gt 0 -and -not $onlyCache) {
        throw "不会覆盖已有目录：$InstallDir。请指定空目录，或仅预置了 downloads 缓存的目录。"
    }
    $lockMode = [IO.FileMode]::CreateNew
}
# Also serializes retries in the same directory; closing the handle releases the lock.
$lock = [IO.File]::Open($lockFile, $lockMode, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
try {
    foreach ($name in $uninstallFiles) {
        [IO.File]::Copy((Join-Path $PSScriptRoot $name), (Join-Path $InstallDir $name), $true)
    }
    if ([IO.File]::Exists($ready)) {
        try { Test-Runtime } catch {
            Write-Warning "自检未通过，将从已校验的包修复运行环境：$_"
            [IO.File]::Delete($ready)
        }
    }
    if (-not [IO.File]::Exists($ready)) {
        [IO.Directory]::CreateDirectory($cache) | Out-Null
        Install-Runtime
        Test-Runtime
        [IO.File]::WriteAllText($ready, 'R79 / v15.16 / v4.25_lite')
    }
    [IO.Directory]::CreateDirectory($scripts) | Out-Null
    foreach ($name in $scriptNames) {
        $target = Join-Path $scripts $name
        if (-not [IO.File]::Exists($target)) { [IO.File]::Copy("$PSScriptRoot\vs-scripts\$name", $target) }
    }
    if (-not $NoRegister) {
        $old = [Environment]::GetEnvironmentVariable('VSSCRIPT_PATH', 'User')
        if ($old -and $old -ne $dll) {
            if (-not $ReplaceRegistration) {
                throw "已部署；未覆盖原用户 VSSCRIPT_PATH：$old。如需切换，请在同一安装命令后加 -ReplaceRegistration。"
            }
            [IO.File]::WriteAllText((Join-Path $InstallDir 'previous-VSSCRIPT_PATH.txt'), $old)
        } elseif (-not $old) {
            [IO.File]::Delete((Join-Path $InstallDir 'previous-VSSCRIPT_PATH.txt'))
        }
        if ($old -ne $dll) {
            & $python -m vapoursynth register-install
            if ($LASTEXITCODE -ne 0 -or [Environment]::GetEnvironmentVariable('VSSCRIPT_PATH', 'User') -ne $dll) {
                throw '用户级 VSSCRIPT_PATH 注册失败。'
            }
        }
    }
    Write-Host "自检通过。安装目录：$InstallDir`n滤镜：$filter`n连通测试：$scripts\test.vpy`n插帧脚本：$scripts\RIFE_TRT.vpy"
    if ($NoRegister) { Write-Host '已跳过用户环境注册。' }
    else { Write-Host '请彻底退出并重新打开 PotPlayer，按快速指南挂接滤镜。' }
} finally {
    $lock.Dispose()
}
