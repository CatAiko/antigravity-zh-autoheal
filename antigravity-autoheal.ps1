<#
.SYNOPSIS
  Antigravity 简体中文语言包 — 全自动随更自愈与安全审计安装器 (Aiko Enhanced Edition)
.DESCRIPTION
  1. 优先绑定系统独立 Node.js (C:\Program Files\nodejs\node.exe) 或便携版 .runtime\node\node.exe，彻底脱离第三方宿主环境。
  2. 内置零管理员权限的常驻看门狗 (src\aiko-watchdog.mjs)：
     - 守护进程掉线 5 秒内自动拉起；
     - 实时监测 Antigravity.exe 版本升级，一旦检测到软件更新：
       a) 自动修复被更新器覆盖的桌面/开始菜单快捷方式 (--remote-debugging-port=0)；
       b) 自动从 GitHub 拉取最新词库至隔离区，执行 4 道静态安全审计（零二进制、零依赖、零外发网络请求、语法自检）；
       c) 审计通过后热更新本地词库，并自动重放用户自定义补丁词条 (dict\user-patches.zh-CN.json)，触发界面毫秒级热重载！
.AUTHOR
  Aiko
.VERSION
  1.1.0
#>
param(
    [ValidateSet('heal', 'install', 'uninstall', 'status', 'force-update')]
    [string]$Action = 'heal',
    [string]$Locale = 'zh-CN'
)

$ErrorActionPreference = 'Stop'
$RepoUrl = 'https://github.com/CHANPAJN/antigravity-langpack.git'
$ZipUrl  = 'https://codeload.github.com/CHANPAJN/antigravity-langpack/zip/refs/heads/main'
$InstallDir = Join-Path $HOME '.antigravity-langpack'
$StateFile  = Join-Path $InstallDir 'dict\autoheal-state.json'
$UserPatchFile = Join-Path $InstallDir 'dict\user-patches.zh-CN.json'
$WatchdogScript = Join-Path $InstallDir 'src\aiko-watchdog.mjs'
$WatchdogPidFile = Join-Path ([System.IO.Path]::GetTempPath()) 'antigravity-aiko-watchdog.pid'

function Write-Log([string]$Msg) {
    $ts = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    Write-Output "[$ts] [AutoHeal] $Msg"
}

function Test-NodeBinary([string]$ExePath) {
    if (-not $ExePath -or -not (Test-Path -LiteralPath $ExePath -PathType Leaf)) { return $false }
    try {
        $ver = & $ExePath -v 2>$null
        if ($LASTEXITCODE -ne 0 -or -not $ver) { return $false }
        if (([string]$ver).Trim() -match '^v?(\d+)\.(\d+)') {
            $maj = [int]$Matches[1]; $min = [int]$Matches[2]
            return ($maj -gt 22 -or ($maj -eq 22 -and $min -ge 13))
        }
    } catch {}
    return $false
}

function Resolve-StandaloneNode([string]$BaseDir) {
    $candidates = @()
    if ($env:ProgramFiles) { $candidates += (Join-Path $env:ProgramFiles 'nodejs\node.exe') }
    if ($env:LOCALAPPDATA) { $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\nodejs\node.exe') }
    $candidates += (Join-Path $BaseDir '.runtime\node\node.exe')
    $sysCmd = Get-Command node -ErrorAction SilentlyContinue
    if ($sysCmd -and $sysCmd.Source) { $candidates += $sysCmd.Source }

    foreach ($c in ($candidates | Select-Object -Unique)) {
        if (Test-NodeBinary $c) { return $c }
    }

    $NodeVersion = 'v22.14.0'
    $arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' }
    $zipName = "node-$NodeVersion-win-$arch.zip"
    $baseUrl = "https://nodejs.org/dist/$NodeVersion"
    $rtDir = Join-Path $BaseDir '.runtime'
    New-Item -ItemType Directory -Force -Path $rtDir | Out-Null
    $zipFile = Join-Path $rtDir $zipName
    $sumsFile = Join-Path $rtDir 'SHASUMS256.txt'
    $extTmp = Join-Path $rtDir ("extract_" + [Guid]::NewGuid().ToString('N'))

    $prevProg = $ProgressPreference
    try {
        $ProgressPreference = 'SilentlyContinue'
        Write-Log "未检测到系统 Node.js >= 22.13，正在下载官方便携版 $zipName (含 SHA-256 校验)..."
        Invoke-WebRequest -Uri "$baseUrl/SHASUMS256.txt" -OutFile $sumsFile -UseBasicParsing
        Invoke-WebRequest -Uri "$baseUrl/$zipName" -OutFile $zipFile -UseBasicParsing

        $expected = $null
        foreach ($line in (Get-Content -LiteralPath $sumsFile)) {
            if ($line -match "^([0-9a-fA-F]{64})\s+\*?$([Regex]::Escape($zipName))$") {
                $expected = $Matches[1].ToLowerInvariant()
                break
            }
        }
        if (-not $expected) { throw "未在官方 SHASUMS256.txt 中找到 $zipName 校验值" }
        $actual = (Get-FileHash -LiteralPath $zipFile -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($actual -ne $expected) { throw "SHA-256 校验失败: 期望 $expected，实际 $actual" }

        $nodeDir = Join-Path $rtDir 'node'
        Expand-Archive -LiteralPath $zipFile -DestinationPath $extTmp -Force
        $inner = Get-ChildItem -LiteralPath $extTmp -Directory | Select-Object -First 1
        New-Item -ItemType Directory -Force -Path $nodeDir | Out-Null
        Copy-Item -Path (Join-Path $inner.FullName '*') -Destination $nodeDir -Recurse -Force
        return (Join-Path $nodeDir 'node.exe')
    } finally {
        $ProgressPreference = $prevProg
    }
}

function Test-RepoSecurityAudit([string]$RepoPath, [string]$NodeExe) {
    $forbiddenExts = @('.exe', '.dll', '.so', '.dylib', '.node', '.bin', '.asar')
    $files = Get-ChildItem -LiteralPath $RepoPath -Recurse -File | Where-Object {
        $_.FullName -notmatch '\\(\.git|\.runtime|node_modules)\\'
    }
    foreach ($f in $files) {
        if ($forbiddenExts -contains $f.Extension.ToLowerInvariant()) {
            Write-Log "安全审计拦截：发现非预期二进制文件 $($f.FullName)"
            return $false
        }
    }

    $pkgPath = Join-Path $RepoPath 'package.json'
    if (-not (Test-Path -LiteralPath $pkgPath)) { return $false }
    $pkg = Get-Content -LiteralPath $pkgPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($pkg.PSObject.Properties['dependencies'] -or $pkg.PSObject.Properties['optionalDependencies']) {
        Write-Log "安全审计拦截：package.json 出现外部依赖项"
        return $false
    }

    $injPath = Join-Path $RepoPath 'src\injector.js'
    if (-not (Test-Path -LiteralPath $injPath)) { return $false }
    $injText = Get-Content -LiteralPath $injPath -Raw -Encoding UTF8
    $stripped = $injText -replace 'http://www\.w3\.org/2000/svg', ''
    if ($stripped -match '(?i)\b(fetch\s*\(|XMLHttpRequest|sendBeacon|WebSocket\s*\(|eval\s*\(|new\s+Function\s*\(|https?://)') {
        Write-Log "安全审计拦截：injector.js 检测到可疑网络调用或动态执行特征"
        return $false
    }

    $chkOut = & $NodeExe --disable-warning=ExperimentalWarning (Join-Path $RepoPath 'cli.mjs') check 2>$null
    if ($LASTEXITCODE -ne 0) {
        Write-Log "安全审计拦截：cli.mjs check 自检未通过"
        return $false
    }
    return $true
}

function Ensure-InitialRepo {
    if ((Test-Path -LiteralPath (Join-Path $InstallDir 'cli.mjs')) -and (Test-Path -LiteralPath (Join-Path $InstallDir 'dict'))) {
        return
    }
    Write-Log "首次初始化语言包目录: $InstallDir"
    if (Get-Command git -ErrorAction SilentlyContinue) {
        & git clone --depth 1 $RepoUrl $InstallDir
        if ($LASTEXITCODE -eq 0) { return }
    }
    New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
    $tmpZip = Join-Path ([System.IO.Path]::GetTempPath()) ("agy-lp-" + [Guid]::NewGuid().ToString('N') + ".zip")
    $tmpExt = Join-Path ([System.IO.Path]::GetTempPath()) ("agy-lp-ext-" + [Guid]::NewGuid().ToString('N'))
    Invoke-WebRequest -Uri $ZipUrl -OutFile $tmpZip -UseBasicParsing
    Expand-Archive -LiteralPath $tmpZip -DestinationPath $tmpExt -Force
    $inner = Get-ChildItem -LiteralPath $tmpExt -Directory | Select-Object -First 1
    Copy-Item -Path (Join-Path $inner.FullName '*') -Destination $InstallDir -Recurse -Force
}

function Ensure-UserPatches([string]$NodeExe) {
    $defaultPatches = @{
        translations = @{
            "Analyze user trends and retention cohorts" = "分析用户趋势与留存群组"
            "Build a dashboard from my sheet"           = "根据我的表格构建数据看板"
            "Check a BigQuery table for anomalies"      = "检查 BigQuery 表中的异常数据"
        }
    }
    if (-not (Test-Path -LiteralPath $UserPatchFile)) {
        $defaultPatches | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $UserPatchFile -Encoding UTF8
    }
    & $NodeExe --disable-warning=ExperimentalWarning (Join-Path $InstallDir 'cli.mjs') apply-dict --lang=zh-CN $UserPatchFile | Out-Null
    & $NodeExe --disable-warning=ExperimentalWarning (Join-Path $InstallDir 'cli.mjs') apply-dict --lang=zh-SG $UserPatchFile | Out-Null
}

function Write-WatchdogModule {
    $watchdogCode = @'
/**
 * src/aiko-watchdog.mjs — Zero-Admin Auto-Update & Self-Healing Supervisor (Aiko Enhanced Edition)
 * 1. Ensures src/daemon.mjs is always alive using the standalone Node runtime.
 * 2. Watches Antigravity.exe mtime/size & periodically checks upstream dictionary updates with static security audit.
 * 3. Re-applies shortcut flags (--remote-debugging-port=0) and user patches automatically after every Antigravity update.
 */
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { PROJECT_ROOT, resolveActiveChannels } from './paths.mjs';
import { readDaemonPid, startBackgroundDaemon } from './service.mjs';
import { ensureWindowsShortcutsFlag } from './relaunch.mjs';

const WATCHDOG_PID_FILE = path.join(os.tmpdir(), 'antigravity-aiko-watchdog.pid');
const AUTOHEAL_PS1 = path.join(PROJECT_ROOT, 'auto-heal.ps1');
const CHECK_INTERVAL_MS = 15000;
const REMOTE_SYNC_INTERVAL_MS = 6 * 60 * 60 * 1000;

function isPidAlive(pid) {
  if (!Number.isInteger(pid) || pid <= 0 || pid === process.pid) return false;
  try {
    process.kill(pid, 0);
    return true;
  } catch {
    return false;
  }
}

// Single-instance lock for watchdog
if (fs.existsSync(WATCHDOG_PID_FILE)) {
  const existing = Number.parseInt(fs.readFileSync(WATCHDOG_PID_FILE, 'utf8').trim(), 10);
  if (isPidAlive(existing)) {
    process.exit(0);
  }
}
fs.writeFileSync(WATCHDOG_PID_FILE, String(process.pid), 'utf8');
const cleanup = () => {
  try {
    if (fs.existsSync(WATCHDOG_PID_FILE) && fs.readFileSync(WATCHDOG_PID_FILE, 'utf8').trim() === String(process.pid)) {
      fs.unlinkSync(WATCHDOG_PID_FILE);
    }
  } catch {}
};
process.on('exit', cleanup);
process.on('SIGINT', () => { cleanup(); process.exit(0); });
process.on('SIGTERM', () => { cleanup(); process.exit(0); });

let lastExeSig = '';
let lastRemoteSyncMs = Date.now();

function getExeSignature() {
  const channels = resolveActiveChannels('auto').filter((c) => c.installed && c.exePath);
  return channels
    .map((c) => {
      try {
        const st = fs.statSync(c.exePath);
        return `${c.channel}:${st.mtimeMs}:${st.size}`;
      } catch {
        return `${c.channel}:0:0`;
      }
    })
    .join('|');
}

function triggerPowerShellHeal() {
  if (process.platform !== 'win32' || !fs.existsSync(AUTOHEAL_PS1)) return;
  const psExe = path.join(process.env.SystemRoot || 'C:\\Windows', 'System32', 'WindowsPowerShell', 'v1.0', 'powershell.exe');
  spawnSync(psExe, ['-NoProfile', '-NonInteractive', '-WindowStyle', 'Hidden', '-ExecutionPolicy', 'Bypass', '-File', AUTOHEAL_PS1, '-Action', 'heal'], {
    windowsHide: true,
    stdio: 'ignore',
    timeout: 60000
  });
}

function tick() {
  try {
    // 1. Ensure CDP daemon is alive
    const dPid = readDaemonPid();
    if (!dPid || dPid <= 0) {
      startBackgroundDaemon();
    }

    // 2. Detect Antigravity binary update or scheduled remote dictionary check
    const curSig = getExeSignature();
    const now = Date.now();
    if ((lastExeSig && curSig && curSig !== lastExeSig) || now - lastRemoteSyncMs >= REMOTE_SYNC_INTERVAL_MS) {
      const channels = resolveActiveChannels('auto').filter((c) => c.installed && c.exePath);
      ensureWindowsShortcutsFlag(channels.map((c) => c.exePath));
      triggerPowerShellHeal();
      lastRemoteSyncMs = now;
    }
    if (curSig) lastExeSig = curSig;
  } catch {}
}

lastExeSig = getExeSignature();
tick();
setInterval(tick, CHECK_INTERVAL_MS);
'@
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($WatchdogScript, $watchdogCode, $utf8NoBom)
}

function Start-WatchdogIfNeeded([string]$NodeExe) {
    Write-WatchdogModule
    $alive = $false
    if (Test-Path -LiteralPath $WatchdogPidFile) {
        $wpid = 0
        [void][int]::TryParse((Get-Content -LiteralPath $WatchdogPidFile -Raw -ErrorAction SilentlyContinue).Trim(), [ref]$wpid)
        if ($wpid -gt 0) {
            $proc = Get-Process -Id $wpid -ErrorAction SilentlyContinue
            if ($proc -and $proc.ProcessName -match '^node') { $alive = $true }
        }
    }
    if (-not $alive) {
        $conhost = Join-Path $env:SystemRoot 'System32\conhost.exe'
        $cmdLine = "`"$conhost`" --headless `"$NodeExe`" --disable-warning=ExperimentalWarning `"$WatchdogScript`""
        $res = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmdLine }
        if ($res.ReturnValue -eq 0) {
            Start-Sleep -Milliseconds 400
        }
    }
    # Write Startup shortcut for Watchdog (Zero-Admin user startup)
    $startupDir = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'
    $wdLnk = Join-Path $startupDir 'Antigravity-AutoHeal-Watchdog.lnk'
    $sh = New-Object -ComObject WScript.Shell
    $sc = $sh.CreateShortcut($wdLnk)
    $sc.TargetPath = (Join-Path $env:SystemRoot 'System32\conhost.exe')
    $sc.Arguments = "--headless `"$NodeExe`" --disable-warning=ExperimentalWarning `"$WatchdogScript`""
    $sc.WorkingDirectory = $InstallDir
    $sc.WindowStyle = 7
    $sc.Save()
}

function Stop-Watchdog {
    $startupDir = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'
    $wdLnk = Join-Path $startupDir 'Antigravity-AutoHeal-Watchdog.lnk'
    if (Test-Path -LiteralPath $WatchdogPidFile) {
        $wpid = 0
        [void][int]::TryParse((Get-Content -LiteralPath $WatchdogPidFile -Raw -ErrorAction SilentlyContinue).Trim(), [ref]$wpid)
        if ($wpid -gt 0) { Stop-Process -Id $wpid -Force -ErrorAction SilentlyContinue }
    }
    Get-CimInstance Win32_Process -Filter "Name='node.exe'" -ErrorAction SilentlyContinue | Where-Object {
        $_.CommandLine -match 'aiko-watchdog\.mjs'
    } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}

function Sync-UpstreamIfNeeded([string]$NodeExe, [bool]$Force = $false) {
    $agExe = 'C:\Users\Administrator\AppData\Local\Programs\antigravity\Antigravity.exe'
    if (-not (Test-Path -LiteralPath $agExe)) {
        $agExe = Join-Path $env:LOCALAPPDATA 'Programs\antigravity\Antigravity.exe'
    }
    $curAgVer = if (Test-Path -LiteralPath $agExe) { [string](Get-Item -LiteralPath $agExe).VersionInfo.FileVersion } else { 'unknown' }

    $state = @{ lastAgVersion = ''; lastCheckEpoch = 0; lastCommit = '' }
    if (Test-Path -LiteralPath $StateFile) {
        try {
            $loaded = Get-Content -LiteralPath $StateFile -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($loaded.lastAgVersion) { $state.lastAgVersion = [string]$loaded.lastAgVersion }
            if ($loaded.lastCheckEpoch) { $state.lastCheckEpoch = [long]$loaded.lastCheckEpoch }
            if ($loaded.lastCommit) { $state.lastCommit = [string]$loaded.lastCommit }
        } catch {}
    }

    $nowEpoch = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $versionChanged = ($curAgVer -ne 'unknown' -and $curAgVer -ne $state.lastAgVersion)
    $shouldCheckRemote = $Force -or $versionChanged -or (($nowEpoch - $state.lastCheckEpoch) -ge 43200)

    if ($shouldCheckRemote -and (Test-Path -LiteralPath (Join-Path $InstallDir '.git')) -and (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Log "检测到版本变化或巡检周期 (Antigravity=$curAgVer)，正在检查上游词库安全更新..."
        $prevEap = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'Continue'
            $curHead = (& git -C $InstallDir rev-parse HEAD 2>$null).Trim()
            & git -C $InstallDir fetch origin main 2>$null
            $remoteHead = (& git -C $InstallDir rev-parse origin/main 2>$null).Trim()

            if ($remoteHead -and $remoteHead -ne $curHead) {
                $stageDir = Join-Path ([System.IO.Path]::GetTempPath()) ("agy-audit-" + [Guid]::NewGuid().ToString('N').Substring(0, 8))
                & git clone --quiet $InstallDir $stageDir 2>$null
                & git -C $stageDir checkout --quiet $remoteHead 2>$null

                if (Test-RepoSecurityAudit -RepoPath $stageDir -NodeExe $NodeExe) {
                    Write-Log "上游新词库 ($($remoteHead.Substring(0,7))) 4道静态安全审计通过，正在热更新..."
                    & git -C $InstallDir reset --hard $remoteHead | Out-Null
                    Ensure-UserPatches -NodeExe $NodeExe
                    $curHead = $remoteHead
                } else {
                    Write-Log "警告：上游提交 $remoteHead 未通过安全审计，已自动拦截并保持本地安全版本 $curHead"
                }
            }
            $state.lastCommit = $curHead
        } catch {
            Write-Log "远端更新检查跳过: $($_.Exception.Message)"
        } finally {
            $ErrorActionPreference = $prevEap
        }
    }

    $state.lastAgVersion = $curAgVer
    $state.lastCheckEpoch = $nowEpoch
    $state | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $StateFile -Encoding UTF8
}

# ================= 主流程 =================
if ($Action -eq 'uninstall') {
    Stop-Watchdog
    if (Test-Path -LiteralPath (Join-Path $InstallDir 'cli.mjs')) {
        $nodeExe = Resolve-StandaloneNode $InstallDir
        & $nodeExe --disable-warning=ExperimentalWarning (Join-Path $InstallDir 'cli.mjs') uninstall
    }
    Write-Log "已停止自愈看门狗并恢复 Antigravity 原版英文状态。"
    exit 0
}

Ensure-InitialRepo
$NodeExe = Resolve-StandaloneNode $InstallDir
$CliMjs  = Join-Path $InstallDir 'cli.mjs'

$PersistedScript = Join-Path $InstallDir 'auto-heal.ps1'
if ($MyInvocation.MyCommand.Path) {
    if ((Resolve-Path $MyInvocation.MyCommand.Path).Path -ne $PersistedScript) {
        $utf8Bom = New-Object System.Text.UTF8Encoding($true)
        $selfText = Get-Content -LiteralPath $MyInvocation.MyCommand.Path -Raw -Encoding UTF8
        [System.IO.File]::WriteAllText($PersistedScript, $selfText, $utf8Bom)
    }
} elseif ($MyInvocation.MyCommand.Definition) {
    $utf8Bom = New-Object System.Text.UTF8Encoding($true)
    [System.IO.File]::WriteAllText($PersistedScript, [string]$MyInvocation.MyCommand.Definition, $utf8Bom)
}

if ($Action -eq 'status') {
    & $NodeExe --disable-warning=ExperimentalWarning $CliMjs status
    $wdPid = if (Test-Path -LiteralPath $WatchdogPidFile) { (Get-Content -LiteralPath $WatchdogPidFile -Raw).Trim() } else { '0' }
    Write-Log ("StandaloneNode = {0}" -f $NodeExe)
    Write-Log ("WatchdogPid    = {0}" -f $wdPid)
    exit 0
}

Sync-UpstreamIfNeeded -NodeExe $NodeExe -Force:($Action -eq 'force-update' -or $Action -eq 'install')
Ensure-UserPatches -NodeExe $NodeExe

$statusRaw = & $NodeExe --disable-warning=ExperimentalWarning $CliMjs status 2>$null
$statusObj = $statusRaw | ConvertFrom-Json

$startupLnk = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup\Antigravity-langpack.lnk'
$needRebindNode = $false
if (Test-Path -LiteralPath $startupLnk) {
    $sh = New-Object -ComObject WScript.Shell
    $sc = $sh.CreateShortcut($startupLnk)
    if ($sc.Arguments -notlike "*$NodeExe*") { $needRebindNode = $true }
} else {
    $needRebindNode = $true
}

if ($Action -eq 'install' -or $statusObj.daemonPid -le 0 -or $statusObj.locale -ne $Locale -or $needRebindNode) {
    Write-Log "正在通过系统独立 Node ($NodeExe) 绑定守护进程与快捷方式..."
    & $NodeExe --disable-warning=ExperimentalWarning $CliMjs install "--lang=$Locale" | Out-Null
}

Start-WatchdogIfNeeded -NodeExe $NodeExe
& $NodeExe --disable-warning=ExperimentalWarning $CliMjs status
$wdPidNow = if (Test-Path -LiteralPath $WatchdogPidFile) { (Get-Content -LiteralPath $WatchdogPidFile -Raw).Trim() } else { '0' }
Write-Log ("自愈看门狗已激活: WatchdogPid={0}, StandaloneNode={1}" -f $wdPidNow, $NodeExe)
