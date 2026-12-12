#!/usr/bin/env bash
# OpenCode toolchain installer for Linux, macOS, and WSL.
# Native Windows users: use setup-opencode-windows.ps1 instead.

set -Eeuo pipefail

readonly OPENCODE_INSTALL_URL="https://opencode.ai/v2/install"
readonly UV_INSTALL_URL="https://astral.sh/uv/install.sh"
readonly RTK_INSTALL_URL="https://raw.githubusercontent.com/rtk-ai/rtk/master/install.sh"
readonly OBSCURA_INSTALL_URL="https://github.com/epicsagas/obscura-plugin/releases/latest/download/obscura-plugin-installer.sh"

log()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
warn() { printf '\n\033[1;33mWARNING: %s\033[0m\n' "$*" >&2; }
die()  { printf '\n\033[1;31mERROR: %s\033[0m\n' "$*" >&2; exit 1; }

trap 'status=$?; printf "\nERROR: command failed (exit %s) near line %s.\n" "$status" "${BASH_LINENO[0]:-unknown}" >&2; exit "$status"' ERR

case "$(uname -s)" in
  Linux*)  PLATFORM="linux" ;;
  Darwin*) PLATFORM="macos" ;;
  MINGW*|MSYS*|CYGWIN*) die "Use setup-opencode-windows.ps1 in native Windows PowerShell. This script is for Linux/macOS/WSL." ;;
  *) die "Unsupported operating system: $(uname -s)" ;;
esac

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

# Download installers over HTTPS to temporary files.
run_installer() {
  local url="$1" interpreter="$2" tmp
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
  [[ "$version" =~ ([0-9]+)\. ]] || return 1
  major="${BASH_REMATCH[1]}"
  (( major >= 2 ))
}

ask_yes_no() {
  local prompt="$1" answer
  [[ -t 0 ]] || return 1
  read -r -p "$prompt [y/N] " answer
  [[ "$answer" =~ ^([yY]|[yY][eE][sS])$ ]]
}

refresh_path

# OpenCode
log "Installing OpenCode CLI (v2 or newer)"

if ! is_opencode_v2_or_newer; then
  run_installer "$OPENCODE_INSTALL_URL" bash
  refresh_path
fi

require_command opencode "Restart your terminal or add the OpenCode install directory to PATH."
opencode --version

# uv
log "Installing uv"

if ! command -v uv >/dev/null 2>&1; then
  run_installer "$UV_INSTALL_URL" sh
  refresh_path
fi

require_command uv "Check the uv installer output and your PATH."
uv --version

# RTK
log "Installing RTK (Rust Token Killer)"

if ! command -v rtk >/dev/null 2>&1; then
  run_installer "$RTK_INSTALL_URL" sh
  refresh_path
fi

require_command rtk "Check the RTK installer output and your PATH."
rtk --version

if ! rtk gain >/dev/null 2>&1; then
  die "The installed 'rtk' is not Rust Token Killer (rtk-ai/rtk). Resolve the RTK name conflict, then rerun this script."
fi

rtk init --global --opencode

# Obscura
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
  obscura-plugin install opencode
else
  warn "Obscura was skipped because this Linux environment is not confirmed as supported."
fi

# Graphify and Spec Kit
log "Installing Graphify and Spec Kit command-line tools"

uv tool install --upgrade graphifyy
uv tool install --upgrade specify-cli

refresh_path

require_command graphify "The uv tool bin directory (usually ~/.local/bin) must be on PATH."
require_command specify "The uv tool bin directory (usually ~/.local/bin) must be on PATH."

graphify --version
specify version

cat <<'NOTICE'

Graphify's CLI is installed. Its OpenCode integration is not run automatically
because an upstream-reported issue may place global integration files in the
wrong OpenCode configuration directory. Check the Graphify issue tracker and
review its output before running:
  graphify install --platform opencode

NOTICE

# OpenCode plugins
log "Installing OpenCode plugins"

install_opencode_plugin() {
  local package="$1" installed

  installed="$(opencode plugin list 2>/dev/null || true)"

  if [[ "$installed" == *"$package"* ]]; then
    printf 'Already installed: %s\n' "$package"
  else
    opencode plugin add "$package"
  fi
}

install_opencode_plugin "@dietrichgebert/ponytail"
install_opencode_plugin "oc-advisor"

# Optional Spec Kit project initialization
log "Optional: initialize Spec Kit in the current project"

printf 'Spec Kit is initialized with the agent-neutral integration because OpenCode is not currently listed as an official Spec Kit integration.\n'

if ask_yes_no "Initialize Spec Kit in $PWD?"; then
  specify init --here --integration none
else
  printf 'Skipped. Later, run from your project directory: specify init --here --integration none\n'
fi

# Complete
log "Setup finished"

printf 'OpenCode: '
opencode --version

printf 'RTK: '
rtk --version

printf 'uv: '
uv --version

printf '\nRestart OpenCode if it was already running. Launch it with: opencode\n'
