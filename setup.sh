#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
STOW_DIR="$(dirname "$REPO_DIR")"
STOW_PKG="$(basename "$REPO_DIR")"

# Submodules (tmux plugins)
git -C "$REPO_DIR" submodule init
git -C "$REPO_DIR" submodule update

# Ensure GNU Stow is available
if ! command -v stow >/dev/null 2>&1; then
  if command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update
    sudo apt-get install -y stow
  else
    echo "Please install GNU Stow manually" >&2
    exit 1
  fi
fi

# Symlink all dotfiles into $HOME
stow -d "$STOW_DIR" -t "$HOME" "$STOW_PKG"

# Copy (not symlink) .local, including bundled fonts
cp -R "$REPO_DIR/.local" "$HOME"

# Install JetBrainsMono Nerd Fonts if missing
NF_DIR="$HOME/.local/share/fonts/JetBrainsMonoNF"
if [ ! -d "$NF_DIR" ] || [ -z "$(ls -A "$NF_DIR" 2>/dev/null)" ]; then
  mkdir -p "$NF_DIR"
  tmpzip="$(mktemp)"
  curl -fsSL -o "$tmpzip" \
    https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip
  unzip -q "$tmpzip" -d "$NF_DIR"
  rm -f "$tmpzip"
fi

fc-cache -vf "$HOME/.local/share/fonts/"
