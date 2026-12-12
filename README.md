# better-laptop-opencode

Cross-platform installer for a professional OpenCode workstation.

This repository installs and configures:

- **OpenCode CLI V2**
- **Ponytail** (`@dietrichgebert/ponytail`)
- **Advisor** (`@pfoundation/ocadvisor`) — replaces the outdated `oc-advisor` package
- **RTK — Rust Token Killer** (`rtk-ai/rtk`)
- **Graphify** (`graphifyy`)
- **Obscura** (`obscura-plugin`)
- **GitHub Spec Kit** (`specify-cli`)

The installer is idempotent, backs up your existing OpenCode configuration before changing it, and provides `--help` and `--dry-run` modes.

---

## Compatibility

| Component | Supported environment | Notes |
|---|---|---|
| OpenCode CLI | Linux, macOS, WSL2, native Windows | Windows uses WinGet `Anomaly.OpenCode` or the official `install.ps1`. |
| Ponytail | OpenCode V2 | Tested upstream with OpenCode 2. |
| Advisor | OpenCode V2 | Replaces `oc-advisor`. Requires a configured advisor provider. |
| RTK | OpenCode ≥ 1.18.29 | Requires `rtk` on the same `PATH` OpenCode sees. |
| Graphify | OpenCode ≥ 1.18.29 | CLI installed via `uv`; integration installed with `graphify install --platform opencode`. |
| Obscura | Linux glibc ≥ 2.35, macOS, Windows | Skipped automatically on musl/Alpine and old glibc. |
| Spec Kit | Any platform with `uv` | CLI installed from the official GitHub repository. |

**Windows:** Native Windows PowerShell 5.1 and PowerShell 7+ are supported. WSL2 is also supported and should use `setup.sh`.

---

## Quick start

### Linux / macOS / WSL2

```bash
git clone https://github.com/makeitworse/better-laptop-opencode.git
cd better-laptop-opencode
bash setup.sh
opencode
git clone https://github.com/makeitworse/better-laptop-opencode.git
Set-Location better-laptop-opencode
Set-ExecutionPolicy -Scope Process Bypass -Force
.\setup.ps1
opencode
git clone https://github.com/makeitworse/better-laptop-opencode.git
Set-Location better-laptop-opencode
Set-ExecutionPolicy -Scope Process Bypass -Force
.\setup.ps1
opencode
