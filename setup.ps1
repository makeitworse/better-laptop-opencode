#requires -Version 5.1
<#
.SYNOPSIS
Installs OpenCode V2 and the better-laptop-opencode toolchain on native Windows.

.DESCRIPTION
Installs OpenCode (via WinGet or the official install script), uv, RTK, Obscura,
Graphify, Spec Kit, and the OpenCode plugins Ponytail and Advisor.
#>
[CmdletBinding()]
param(
    [switch]$Help,
    [switch]$DryRun,
    [switch]$Yes,
    [switch]$SkipOpenCode,
    [switch]$SkipUv,
    [switch]$SkipRtk,
    [switch]$SkipObscura,
    [switch]$SkipGraphify,
    [switch]$SkipSpecKit,
    [switch]$SkipPlugins
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$OpenCodeWingetId = 'Anomaly.OpenCode'
$OpenCodeInstallScript = 'https://opencode.ai/install.ps1'
$UvInstaller = 'https://astral.sh/uv/install.ps1'
$RtkWingetId = 'rtk-ai.rtk'
$ObscuraInstaller = 'https://github.com/epicsagas/obscura-plugin/releases/latest/download/obscura-plugin-installer.ps1'
$SpecKitGit = 'git+https://github.com/github/spec-kit.git'

function Write-Step([string]$Message) { Write-Host "`n==> $Message" -ForegroundColor Cyan }
function Write-Warn([string]$Message) { Write-Warning $Message }

function Add-PathIfPresent([string]$Directory) {
    if ([string]::IsNullOrWhiteSpace($Directory)) { return }
    if (Test-Path -LiteralPath $Directory -PathType Container) {
        $parts = @($env:Path -split ';' | Where-Object { $_ })
        $alreadyPresent = $false
        foreach ($part in $parts) {
            if ($part.TrimEnd('\') -ieq $Directory.TrimEnd('\')) { $alreadyPresent = $true; break }
        }
        if (-not $alreadyPresent) { $env:Path = "$Directory;$env:Path" }
    }
}

function Refresh-UserPath {
    $candidates = @(
        (Join-Path $HOME '.local\bin'),
        (Join-Path $HOME '.cargo\bin'),
        (Join-Path $HOME '.bun\bin'),
        (Join-Path $env:APPDATA 'npm'),
        (Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links'),
        (Join-Path $env:ProgramFiles 'nodejs')
    )
    foreach ($candidate in $candidates) { Add-PathIfPresent $candidate }
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    $machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $combinedPath = @($machinePath, $userPath) -join ';'
    foreach ($directory in ($combinedPath -split ';')) { Add-PathIfPresent $directory }
}

function Require-Command([string]$Name, [string]$Help) {
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) { throw "$Name is not available. $Help" }
}

function Invoke-Native([string]$Command, [string[]]$Arguments) {
    if ($DryRun) {
        Write-Host ("DRY-RUN: {0} {1}" -f $Command, ($Arguments -join ' '))
        return
    }
    & $Command @Arguments
    $exitCode = $LASTEXITCODE
    if ($null -ne $exitCode -and $exitCode -ne 0) {
        throw "Command failed with exit code $exitCode`: $Command $($Arguments -join ' ')"
    }
}

function Invoke-DownloadedPowerShellScript([string]$Uri) {
    if ($DryRun) { Write-Host "DRY-RUN: download and execute $Uri"; return }
    $temporaryScript = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString() + '.ps1')
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $Uri -OutFile $temporaryScript
        $global:LASTEXITCODE = 0
        & $temporaryScript
        if ($null -ne $LASTEXITCODE -and $LASTEXITCODE -ne 0) {
            throw "Installer returned exit code $LASTEXITCODE`: $Uri"
        }
    } finally {
        Remove-Item -LiteralPath $temporaryScript -Force -ErrorAction SilentlyContinue
    }
}

function Confirm-Action([string]$Prompt) {
    if ($Yes) { return $true }
    $answer = Read-Host "$Prompt [y/N]"
    return ($answer -match '^(y|yes)$')
}

function Backup-File([string]$Path) {
    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        $backup = "$Path.bak.$(Get-Date -Format 'yyyyMMddHHmmss')"
        Copy-Item -LiteralPath $Path -Destination $backup -Force
        Write-Host "Backed up $Path to $backup"
    }
}

function Install-OpenCodePlugin([string]$Package) {
    $pluginList = (& opencode plugin list 2>$null | Out-String)
    if ($pluginList -notmatch [regex]::Escape($Package)) {
        Invoke-Native 'opencode' @('plugin', 'add', $Package)
    } else {
        Write-Host "Plugin already installed: $Package"
    }
}

if ($Help) {
    Get-Help $PSCommandPath -Detailed
    exit 0
}

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw 'Windows Package Manager (winget) is required. Install or update App Installer from Microsoft Store, then rerun this script.'
}

Refresh-UserPath

if (-not $SkipOpenCode) {
    Write-Step 'Installing OpenCode CLI (v2 or newer)'
    $openCodeNeedsInstall = $true
    if (Get-Command opencode -ErrorAction SilentlyContinue) {
        $existingVersion = (& opencode --version 2>$null | Out-String).Trim()
        if ($LASTEXITCODE -eq 0 -and $existingVersion -match '(?:^|\D)(\d+)\.') {
            if ([int]$Matches[1] -ge 2) { $openCodeNeedsInstall = $false }
        } elseif ($existingVersion) {
            Write-Warn "Found OpenCode $existingVersion; updating to v2 or newer."
        }
    }
    if ($openCodeNeedsInstall) {
        try {
            Invoke-Native 'winget' @(
                'install', '--id', $OpenCodeWingetId, '--exact',
                '--accept-source-agreements', '--accept-package-agreements'
            )
        } catch {
            Write-Warn "WinGet installation failed. Falling back to the official OpenCode install script."
            Invoke-DownloadedPowerShellScript $OpenCodeInstallScript
        }
        Refresh-UserPath
    }
    Require-Command 'opencode' 'Install OpenCode using WinGet or the official script, then reopen PowerShell.'
    Invoke-Native 'opencode' @('--version')
} else {
    Write-Warn 'Skipping OpenCode installation as requested.'
}

if (-not $SkipUv) {
    Write-Step 'Installing uv'
    if (-not (Get-Command uv -ErrorAction SilentlyContinue)) {
        Invoke-DownloadedPowerShellScript $UvInstaller
        Refresh-UserPath
    }
    Require-Command 'uv' 'Check the uv installer output and your user PATH.'
    Invoke-Native 'uv' @('--version')
} else {
    Write-Warn 'Skipping uv installation as requested.'
}

if (-not $SkipRtk) {
    Write-Step 'Installing RTK (Rust Token Killer)'
    if (-not (Get-Command rtk -ErrorAction SilentlyContinue)) {
        Invoke-Native 'winget' @(
            'install', '--id', $RtkWingetId, '--exact',
            '--accept-source-agreements', '--accept-package-agreements'
        )
        Refresh-UserPath
    }
    Require-Command 'rtk' 'Check the RTK installer output and your PATH.'
    Invoke-Native 'rtk' @('--version')
    try { Invoke-Native 'rtk' @('gain') } catch {
        throw "The installed 'rtk' is not Rust Token Killer (rtk-ai/rtk). Resolve the RTK name conflict, then rerun this script."
    }
    Invoke-Native 'rtk' @('init', '--global', '--opencode')
} else {
    Write-Warn 'Skipping RTK installation as requested.'
}

if (-not $SkipObscura) {
    Write-Step 'Installing Obscura plugin CLI'
    if (-not (Get-Command obscura-plugin -ErrorAction SilentlyContinue)) {
        Invoke-DownloadedPowerShellScript $ObscuraInstaller
        Refresh-UserPath
    }
    Require-Command 'obscura-plugin' 'Check the Obscura installer output and your PATH.'
    Invoke-Native 'obscura-plugin' @('--version')
    Invoke-Native 'obscura-plugin' @('install', 'opencode')
} else {
    Write-Warn 'Skipping Obscura installation as requested.'
}

if (-not $SkipGraphify -or -not $SkipSpecKit) {
    Write-Step 'Installing Graphify and Spec Kit command-line tools'
    if (-not $SkipGraphify) {
        Invoke-Native 'uv' @('tool', 'install', '--upgrade', 'graphifyy')
    }
    if (-not $SkipSpecKit) {
        Invoke-Native 'uv' @('tool', 'install', '--upgrade', 'specify-cli', '--from', $SpecKitGit)
    }
    Refresh-UserPath
    if (-not $SkipGraphify) {
        Require-Command 'graphify' 'The uv tool directory (usually %USERPROFILE%\.local\bin) must be on PATH.'
        Invoke-Native 'graphify' @('--version')
    }
    if (-not $SkipSpecKit) {
        Require-Command 'specify' 'The uv tool directory (usually %USERPROFILE%\.local\bin) must be on PATH.'
        Invoke-Native 'specify' @('--version')
    }
}

if (-not $SkipPlugins) {
    Write-Step 'Installing OpenCode plugins'
    $globalConfigDir = Join-Path $HOME '.config\opencode'
    
    # BUG FIX: Ensure the directory exists before modifying it
    if (-not (Test-Path -LiteralPath $globalConfigDir)) {
        New-Item -ItemType Directory -Path $globalConfigDir -Force | Out-Null
    }

    Backup-File (Join-Path $globalConfigDir 'opencode.json')
    Backup-File (Join-Path $globalConfigDir 'opencode.jsonc')

    Install-OpenCodePlugin '@dietrichgebert/ponytail'
    Install-OpenCodePlugin '@pfoundation/ocadvisor'
} else {
    Write-Warn 'Skipping OpenCode plugins as requested.'
}

if (-not $SkipGraphify) {
    Write-Step 'Graphify OpenCode integration'
    Write-Host 'Graphify CLI is installed.'
    Write-Host 'To enable Graphify in a project, run from that project directory:'
    Write-Host '  graphify install --platform opencode'
    if (Confirm-Action "Run 'graphify install --platform opencode' in the current directory?") {
        Invoke-Native 'graphify' @('install', '--platform', 'opencode')
    } else {
        Write-Host 'Skipped. Run it later from your project directory.'
    }
}

Write-Step 'Setup finished'
Write-Host "OpenCode: $(& opencode --version 2>$null)"
Write-Host "RTK:      $(& rtk --version 2>$null)"
Write-Host "uv:       $(& uv --version 2>$null)"
Write-Host @'

Next steps:
  1. Restart PowerShell so PATH changes persist.
  2. Launch OpenCode with: opencode
  3. Run /connect to configure a model provider.
  4. Verify plugins with: /ponytail and /advisor
  5. For Graphify, run from your project: graphify install --platform opencode
  6. For Spec Kit, initialise your own project with:
       specify init --here --ai opencode

Spec Kit project initialisation is intentionally not run automatically.
'@
