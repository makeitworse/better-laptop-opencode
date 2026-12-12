
---

```bash
#!/usr/bin/env bash
# OpenCode toolchain installer for Linux, macOS, and WSL2.
# Native Windows users: run setup.ps1 from PowerShell.
set -Eeuo pipefail

readonly OPENCODE_INSTALL_URL="https://opencode.ai/v2/install"
readonly UV_INSTALL_URL="https://astral.sh/uv/install.sh"
readonly RTK_INSTALL_URL="https://raw.githubusercontent.com/rtk-ai/rtk/master/install.sh"
readonly OBSCURA_INSTALL_URL="https://github.com/epicsagas/obscura-plugin/releases/latest/download/obscura-plugin-installer.sh"
readonly SPEC_KIT_GIT="git+https://github.com/github/spec-kit.git"

DRY_RUN=false
ASSUME_YES=false
SKIP_OPENCODE=false
SKIP_UV=false
SKIP_RTK=false
SKIP_OBSCURA=false
SKIP_GRAPHIFY=false
SKIP_SPECKIT=false
SKIP_PLUGINS=false

log()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
warn() { printf '\n\033[1;33mWARNING: %s\033[0m\n' "$*" >&2; }
die()  { printf '\n\033[1;31mERROR: %s\033[0m\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
OpenCode toolchain installer for Linux, macOS, and WSL2.

Usage:
  bash setup.sh [OPTIONS]

Options:
  --help                 Show this help and exit.
  --dry-run              Print what would be done without changing the system.
  --yes                  Do not prompt for confirmation.
  --skip-opencode        Skip OpenCode installation.
  --skip-uv              Skip uv installation.
  --skip-rtk             Skip RTK installation and integration.
  --skip-obscura         Skip Obscura installation.
  --skip-graphify        Skip Graphify CLI installation.
  --skip-speckit         Skip Spec Kit CLI installation.
  --skip-plugins         Skip OpenCode plugin installation.

Native Windows users must use setup.ps1 from PowerShell.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --help|-h) usage; exit 0 ;;
    --dry-run) DRY_RUN=true; shift ;;
    --yes|-y) ASSUME_YES=true; shift ;;
    --skip-opencode) SKIP_OPENCODE=true; shift ;;
    --skip-uv) SKIP_UV=true; shift ;;
    --skip-rtk) SKIP_RTK=true; shift ;;
    --skip-obscura) SKIP_OBSCURA=true; shift ;;
    --skip-graphify) SKIP_GRAPHIFY=true; shift ;;
    --skip-speckit) SKIP_SPECKIT=true; shift ;;
    --skip-plugins) SKIP_PLUGINS=true; shift ;;
    *) die "Unknown option: $1. Use --help for usage." ;;
  esac
done

trap 'status=$?; printf "\nERROR: command failed (exit %s) near line %s.\n" "$status" "${BASH_LINENO[0]:-unknown}" >&2; exit "$status"' ERR

case "$(uname -s)" in
  Linux*)  PLATFORM="linux" ;;
  Darwin*) PLATFORM="macos" ;;
  MINGW*|MSYS*|CYGWIN*) die "Use setup.ps1 in native Windows PowerShell. This script is for Linux, macOS, and WSL2." ;;
  *) die "Unsupported operating system: $(uname -s)" ;;
esac

if [[ "$PLATFORM" == "linux" ]] && grep -qi microsoft /proc/version 2>/dev/null; then
  PLATFORM="wsl2"
fi

command -v curl >/dev/null 2>&1 || die "curl is required. Install curl with your OS package manager and rerun this script."

refresh_path() {
  local dir
  for dir in "$HOME/.opencode/bin" "$HOME/.local/bin" "$HOME/.cargo/bin" "$HOME/.bun/bin"; do
    if [[ -d "$dir" ]]; then
      case ":$PATH:" in
        *":$dir:"*) ;;
        *) PATH="$dir:$PATH" ;;
      esac
    fi
  done
  export PATH
  hash -r 2>/dev/null || true
}

backup_file() {
  local file="$1"
  [[ -f "$file" ]] || return 0
  local backup="${file}.bak.$(date +%Y%m%d%H%M%S)"
  cp -a "$file" "$backup"
  log "Backed up $file to $backup"
}

run_installer() {
  local url="$1" interpreter="$2" tmp
  if [[ "$DRY_RUN" == true ]]; then
    printf 'DRY-RUN: would download %s and execute with %s\n' "$url" "$interpreter"
    return 0
  fi
  tmp="$(mktemp)"
  if ! curl --proto '=https' --tlsv1.2 -fsSL "$url" -o "$tmp"; then
    rm -f "$tmp"
    die "Could not download installer: $url"
  fi
  if "$interpreter" "$tmp"; then
    rm -f "$tmp"
  else
    local status=$?
    rm -f "$tmp"
    return "$status"
  fi
}

require_command() {
  local name="$1" help="$2"
  command -v "$name" >/dev/null 2>&1 || die "$name is not available. $help"
}

is_opencode_v2_or_newer() {
  local version major
  version="$(opencode --version 2>/dev/null || true)"
  [[ "$version" =~ ^([0-9]+)\. ]] || return 1
  major="${BASH_REMATCH[1]}"
  (( major >= 2 ))
}

ask_yes_no() {
  local prompt="$1" answer
  [[ "$ASSUME_YES" == true ]] && return 0
  [[ -t 0 ]] || return 1
  read -r -p "$prompt [y/N] " answer
  [[ "$answer" =~ ^([yY]|[yY][eE][sS])$ ]]
}

install_opencode_plugin() {
  local package="$1" installed
  installed="$(opencode plugin list 2>/dev/null || true)"
  if [[ "$installed" == *"$package"* ]]; then
    log "Plugin already installed: $package"
    return 0
  fi
  if [[ "$DRY_RUN" == true ]]; then
    printf 'DRY-RUN: opencode plugin add %s\n' "$package"
  else
    opencode plugin add "$package"
  fi
}

refresh_path

if [[ "$SKIP_OPENCODE" == false ]]; then
  log "Installing OpenCode CLI (v2 or newer)"
  if ! is_opencode_v2_or_newer; then
    run_installer "$OPENCODE_INSTALL_URL" bash
    refresh_path
  fi
  require_command opencode "Restart your terminal or add the OpenCode install directory to PATH."
  opencode --version
else
  warn "Skipping OpenCode installation as requested."
fi

if [[ "$SKIP_UV" == false ]]; then
  log "Installing uv"
  if ! command -v uv >/dev/null 2>&1; then
    run_installer "$UV_INSTALL_URL" sh
    refresh_path
  fi
  require_command uv "Check the uv installer output and your PATH."
  uv --version
else
  warn "Skipping uv installation as requested."
fi

if [[ "$SKIP_RTK" == false ]]; then
  log "Installing RTK (Rust Token Killer)"
  if ! command -v rtk >/dev/null 2>&1; then
    run_installer "$RTK_INSTALL_URL" sh
    refresh_path
  fi
  require_command rtk "Check the RTK installer output and your PATH."
  rtk --version
  if ! rtk gain >/dev/null 2>&1; then
    die "The installed 'rtk' is not Rust Token Killer (rtk-ai/rtk). Resolve the RTK name conflict, then rerun."
  fi
  if [[ "$DRY_RUN" == true ]]; then
    printf 'DRY-RUN: rtk init --global --opencode\n'
  else
    rtk init --global --opencode
  fi
else
  warn "Skipping RTK installation as requested."
fi

if [[ "$SKIP_OBSCURA" == false ]]; then
  log "Installing Obscura plugin CLI"
  install_obscura=true
  if [[ "$PLATFORM" == "linux" ]]; then
    glibc_info="$(getconf GNU_LIBC_VERSION 2>/dev/null || true)"
    if [[ "$glibc_info" == glibc\ * ]]; then
      glibc_version="${glibc_info#glibc }"
      glibc_major="${glibc_version%%.*}"
      glibc_minor="${glibc_version#*.}"
      glibc_minor="${glibc_minor%%.*}"
      if (( glibc_major < 2 || (glibc_major == 2 && glibc_minor < 35) )); then
        warn "Obscura requires glibc 2.35 or newer; detected $glibc_version. Skipping Obscura."
        install_obscura=false
      fi
    else
      warn "Could not verify glibc 2.35+. Obscura does not support musl/Alpine. Skipping Obscura."
      install_obscura=false
    fi
  fi
  if [[ "$install_obscura" == true ]]; then
    if ! command -v obscura-plugin >/dev/null 2>&1; then
      run_installer "$OBSCURA_INSTALL_URL" sh
      refresh_path
    fi
    require_command obscura-plugin "Check the Obscura installer output and your PATH."
    obscura-plugin --version
    if [[ "$DRY_RUN" == true ]]; then
      printf 'DRY-RUN: obscura-plugin install opencode\n'
    else
      obscura-plugin install opencode
    fi
  fi
else
  warn "Skipping Obscura installation as requested."
fi

if [[ "$SKIP_GRAPHIFY" == false || "$SKIP_SPECKIT" == false ]]; then
  log "Installing Graphify and Spec Kit command-line tools"
  if [[ "$SKIP_GRAPHIFY" == false ]]; then
    if [[ "$DRY_RUN" == true ]]; then
      printf 'DRY-RUN: uv tool install --upgrade graphifyy\n'
    else
      uv tool install --upgrade graphifyy
    fi
  fi
  if [[ "$SKIP_SPECKIT" == false ]]; then
    if [[ "$DRY_RUN" == true ]]; then
      printf 'DRY-RUN: uv tool install --upgrade specify-cli --from %s\n' "$SPEC_KIT_GIT"
    else
      uv tool install --upgrade specify-cli --from "$SPEC_KIT_GIT"
    fi
  fi
  refresh_path
  [[ "$SKIP_GRAPHIFY" == false ]] && require_command graphify "The uv tool bin directory (usually ~/.local/bin) must be on PATH."
  [[ "$SKIP_SPECKIT" == false ]] && require_command specify "The uv tool bin directory (usually ~/.local/bin) must be on PATH."
  [[ "$SKIP_GRAPHIFY" == false ]] && graphify --version
  [[ "$SKIP_SPECKIT" == false ]] && specify --version
fi

if [[ "$SKIP_PLUGINS" == false ]]; then
  log "Installing OpenCode plugins"
  backup_file "${XDG_CONFIG_HOME:-$HOME/.config}/opencode/opencode.json"
  backup_file "${XDG_CONFIG_HOME:-$HOME/.config}/opencode/opencode.jsonc"

  install_opencode_plugin "@dietrichgebert/ponytail"
  install_opencode_plugin "@pfoundation/ocadvisor"
else
  warn "Skipping OpenCode plugins as requested."
fi

if [[ "$SKIP_GRAPHIFY" == false ]]; then
  log "Graphify OpenCode integration"
  printf 'Graphify CLI is installed.\n'
  printf 'To enable Graphify in a project, run from that project directory:\n'
  printf '  graphify install --platform opencode\n'
  if ask_yes_no "Run 'graphify install --platform opencode' in the current directory?"; then
    if [[ "$DRY_RUN" == true ]]; then
      printf 'DRY-RUN: graphify install --platform opencode\n'
    else
      graphify install --platform opencode || warn "Graphify integration did not complete. Review the output and run it manually later."
    fi
  else
    printf 'Skipped. Run it later from your project directory.\n'
  fi
fi

log "Setup finished"
printf 'OpenCode: %s\n' "$(opencode --version 2>/dev/null || echo 'not installed')"
printf 'RTK:      %s\n' "$(rtk --version 2>/dev/null || echo 'not installed')"
printf 'uv:       %s\n' "$(uv --version 2>/dev/null || echo 'not installed')"
cat <<'NOTICE'

Next steps:
  1. Restart your terminal so PATH changes persist.
  2. Launch OpenCode with: opencode
  3. Run /connect to configure a model provider.
  4. Verify plugins with: /ponytail and /advisor
  5. For Graphify, run from your project: graphify install --platform opencode
  6. For Spec Kit, initialise your own project with:
       specify init --here --ai opencode

Spec Kit project initialisation is intentionally not run automatically.
NOTICE
