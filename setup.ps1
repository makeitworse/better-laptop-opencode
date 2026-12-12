$ErrorActionPreference = "Stop"

if (-not (Get-Command opencode -ErrorAction SilentlyContinue)) {
    if (-not (Get-Command npm -ErrorAction SilentlyContinue)) {
        Write-Error "Install Node.js LTS (https://nodejs.org) first, then re-run this script."
        exit 1
    }
    Write-Host "Installing OpenCode..."
    npm install -g opencode-ai
}

if (-not (Get-Command uv -ErrorAction SilentlyContinue)) {
    Write-Host "Installing uv..."
    powershell -ExecutionPolicy ByPass -c "irm https://astral.sh | iex"
    $env:Path = "$env:USERPROFILE\.local\bin;$env:Path"
}

if (-not (Get-Command rtk -ErrorAction SilentlyContinue)) {
    Write-Host "Installing RTK..."
    winget install rtk-ai.rtk --accept-source-agreements --accept-package-agreements
}
rtk init -g --opencode

Write-Host "Installing Graphify & Spec Kit..."
uv tool install --upgrade graphifyy
uv tool install --upgrade specify-cli
graphify install --platform opencode
specify init --here --integration opencode --force

if (Get-Command cargo -ErrorAction SilentlyContinue) {
    cargo install obscura-plugin
    obscura-plugin install opencode
} else {
    Write-Warning "Skipping Obscura: Rust/Cargo not found. Install Rust or download obscura-plugin.exe from GitHub Releases."
}

Write-Host "Registering Ponytail & oc-advisor..."
opencode plugin add @dietrichgebert/ponytail
opencode plugin add oc-advisor

Write-Host "Setup complete! Run 'opencode' to launch."
