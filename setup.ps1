#requires -Version 5.1
# Native Windows installer. Run from PowerShell, not Command Prompt.
# Linux, macOS, and WSL users: use setup-opencode-unix.sh instead.

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$OpenCodePackage = '@opencode/cli'
$UvInstaller = 'https://astral.sh/uv/install.ps1'
$RtkPackageId = 'rtk-ai.rtk'
$ObscuraInstaller = 'https://github.com/epicsagas/obscura-plugin/releases/latest/download/obscura-plugin-installer.ps1'

function Write-Step([string]$Message) {
    Write-Host "`n==> $Message" -ForegroundColor Cyan
}

function Add-PathIfPresent([string]$Directory) {
    if ([string]::IsNullOrWhiteSpace($Directory)) { return }

    if (Test-Path -LiteralPath $Directory -PathType Container) {
        $parts = @($env:Path -split ';' | Where-Object { $_ })
        $alreadyPresent = $false

        foreach ($part in $parts) {
            if ($part.TrimEnd('\') -ieq $Directory.TrimEnd('\')) {
                $alreadyPresent = $true
                break
            }
        }

        if (-not $alreadyPresent) {
            $env:Path = "$Directory;$env:Path"
        }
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

    foreach ($candidate in $candidates) {
        Add-PathIfPresent $candidate
    }

    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    $machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')

    $combinedPath = @($machinePath, $userPath) -join ';'

    foreach ($directory in ($combinedPath -split ';')) {
        Add-PathIfPresent $directory
    }
}

function Require-Command([string]$Name, [string]$Help) {
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        throw "$Name is not available. $Help"
    }
}

function Invoke-Native([string]$Command, [string[]]$Arguments) {
    & $Command @Arguments

    $exitCode = $LASTEXITCODE

    if ($null -ne $exitCode -and $exitCode -ne 0) {
        throw "Command failed with exit code $exitCode`: $Command $($Arguments -join ' ')"
    }
}

function Invoke-DownloadedPowerShellScript([string]$Uri) {
    $temporaryScript = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString() + '.ps1')

    try {
        Invoke-WebRequest -UseBasicParsing -Uri $Uri -OutFile $temporaryScript

        $global:LASTEXITCODE = 0

        & $temporaryScript

        if ($null -ne $LASTEXITCODE -and $LASTEXITCODE -ne 0) {
            throw "Installer returned exit code $LASTEXITCODE`: $Uri"
        }
    }
    finally {
        Remove-Item -LiteralPath $temporaryScript -Force -ErrorAction SilentlyContinue
    }
}

function Confirm-Action([string]$Prompt) {
    $answer = Read-Host "$Prompt [y/N]"
    return ($answer -match '^(y|yes)$')
}

Refresh-UserPath

# Prerequisites
Write-Step 'Checking prerequisites'

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw 'Windows Package Manager (winget) is required for automatic RTK installation and for installing Node.js when needed. Install or update App Installer from Microsoft Store, then rerun this script.'
}

# Node.js
Write-Step 'Installing Node.js LTS if needed'

if (
    -not (Get-Command node -ErrorAction SilentlyContinue) -or
    -not (Get-Command npm -ErrorAction SilentlyContinue)
) {
    Invoke-Native 'winget' @(
        'install',
        '--id',
        'OpenJS.NodeJS.LTS',
        '--exact',
        '--accept-source-agreements',
        '--accept-package-agreements'
    )

    Refresh-UserPath
}

Require-Command 'node' 'Install the current Node.js LTS release, then reopen PowerShell.'
Require-Command 'npm' 'Install the current Node.js LTS release, then reopen PowerShell.'

# OpenCode
Write-Step 'Installing OpenCode CLI (v2 or newer)'

$openCodeNeedsInstall = $true

if (Get-Command opencode -ErrorAction SilentlyContinue) {
    $existingVersion = (& opencode --version 2>$null | Out-String).Trim()

    if ($LASTEXITCODE -eq 0 -and $existingVersion -match '(?:^|\D)(\d+)\.') {
        if ([int]$Matches[1] -ge 2) {
            $openCodeNeedsInstall = $false
        }
    }
    elseif ($existingVersion) {
        Write-Warning "Found OpenCode $existingVersion; updating to v2 or newer."
    }
}

if ($openCodeNeedsInstall) {
    Invoke-Native 'npm' @('install', '--global', $OpenCodePackage)
    Refresh-UserPath
}

Require-Command 'opencode' 'Install OpenCode using npm, then reopen PowerShell if needed.'
Invoke-Native 'opencode' @('--version')

# uv
Write-Step 'Installing uv'

if (-not (Get-Command uv -ErrorAction SilentlyContinue)) {
    Invoke-DownloadedPowerShellScript $UvInstaller
    Refresh-UserPath
}

Require-Command 'uv' 'Check the uv installer output and your user PATH.'
Invoke-Native 'uv' @('--version')

# RTK
Write-Step 'Installing RTK (Rust Token Killer)'

if (-not (Get-Command rtk -ErrorAction SilentlyContinue)) {
    Invoke-Native 'winget' @(
        'install',
        '--id',
        $RtkPackageId,
        '--exact',
        '--accept-source-agreements',
        '--accept-package-agreements'
    )

    Refresh-UserPath
}

Require-Command 'rtk' 'Check the RTK installer output and your PATH.'
Invoke-Native 'rtk' @('--version')

try {
    Invoke-Native 'rtk' @('gain')
}
catch {
    throw "The installed 'rtk' is not Rust Token Killer (rtk-ai/rtk). Resolve the RTK name conflict, then rerun this script."
}

Invoke-Native 'rtk' @('init', '--global', '--opencode')

# Obscura
Write-Step 'Installing Obscura plugin CLI'

if (-not (Get-Command obscura-plugin -ErrorAction SilentlyContinue)) {
    Invoke-DownloadedPowerShellScript $ObscuraInstaller
    Refresh-UserPath
}

Require-Command 'obscura-plugin' 'Check the Obscura installer output and your PATH.'
Invoke-Native 'obscura-plugin' @('--version')
Invoke-Native 'obscura-plugin' @('install', 'opencode')

# Graphify and Spec Kit
Write-Step 'Installing Graphify and Spec Kit command-line tools'

Invoke-Native 'uv' @('tool', 'install', '--upgrade', 'graphifyy')
Invoke-Native 'uv' @('tool', 'install', '--upgrade', 'specify-cli')

Refresh-UserPath

Require-Command 'graphify' 'The uv tool directory (usually %USERPROFILE%\.local\bin) must be on PATH.'
Require-Command 'specify' 'The uv tool directory (usually %USERPROFILE%\.local\bin) must be on PATH.'

Invoke-Native 'graphify' @('--version')
Invoke-Native 'specify' @('version')

Write-Host @'

Graphify's CLI is installed. Its OpenCode integration is not run automatically
because an upstream-reported issue may place global integration files in the
wrong OpenCode configuration directory. Check the Graphify issue tracker and
review its output before running:
  graphify install --platform opencode
'@

# OpenCode plugins
Write-Step 'Installing OpenCode plugins'

$pluginList = (& opencode plugin list 2>$null | Out-String)

if ($pluginList -notmatch [regex]::Escape('@dietrichgebert/ponytail')) {
    Invoke-Native 'opencode' @('plugin', 'add', '@dietrichgebert/ponytail')
}

$pluginList = (& opencode plugin list 2>$null | Out-String)

if ($pluginList -notmatch [regex]::Escape('oc-advisor')) {
    Invoke-Native 'opencode' @('plugin', 'add', 'oc-advisor')
}

# Optional Spec Kit initialization
Write-Step 'Optional: initialize Spec Kit in the current project'

Write-Host 'Spec Kit uses the agent-neutral integration because OpenCode is not currently listed as an official Spec Kit integration.'

if (Confirm-Action "Initialize Spec Kit in $PWD?") {
    Invoke-Native 'specify' @('init', '--here', '--integration', 'none')
}
else {
    Write-Host 'Skipped. Later, run from your project directory: specify init --here --integration none'
}

# Complete
Write-Step 'Setup finished'

Write-Host "OpenCode: $(& opencode --version)"
Write-Host "RTK: $(& rtk --version)"
Write-Host "uv: $(& uv --version)"

Write-Host 'Restart OpenCode if it was already running. Launch it with: opencode'
