#!/usr/bin/env bash
set -e

if ! command -v opencode &> /dev/null; then
  echo "Installing OpenCode..."
  curl -fsSL https://opencode.ai | bash
  export PATH="$HOME/.opencode/bin:$PATH"
fi

if ! command -v uv &> /dev/null; then
  echo "Installing uv..."
  curl -LsSf https://astral.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
fi

if ! command -v rtk &> /dev/null; then
  echo "Installing RTK..."
  curl -fsSL https://githubusercontent.com | sh
  export PATH="$HOME/.local/bin:$PATH"
fi
rtk init -g --opencode

if ! command -v obscura-plugin &> /dev/null; then
  echo "Installing Obscura..."
  curl --proto '=https' --tlsv1.2 -LsSf https://github.com | sh
  export PATH="$HOME/.cargo/bin:$HOME/.local/bin:$PATH"
fi
obscura-plugin install opencode

echo "Installing Graphify & Spec Kit..."
uv tool install --upgrade graphifyy
uv tool install --upgrade specify-cli
graphify install --platform opencode
specify init --here --integration opencode --force

echo "Registering Ponytail & oc-advisor..."
opencode plugin add @dietrichgebert/ponytail
opencode plugin add oc-advisor

echo "Setup complete! Run 'opencode' to launch."
