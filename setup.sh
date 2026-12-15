#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
STOW_DIR="$(dirname "$REPO_DIR")"
STOW_PKG="$(basename "$REPO_DIR")"

# Submodules (tmux plugins) - best effort
git -C "$REPO_DIR" submodule init || true
git -C "$REPO_DIR" submodule update --init --recursive || \
  echo "Warning: tmux submodule update failed; tmux plugins may be missing" >&2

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

# Back up pre-existing (non-symlink) targets that would conflict with Stow
backup_if_needed() {
  local target="$1"
  if [ -L "$target" ]; then
    rm -f "$target"
    echo "Removed existing symlink $target"
  elif [ -e "$target" ]; then
    mv "$target" "$target.dotfiles-backup"
    echo "Backed up existing $target -> $target.dotfiles-backup"
  fi
}

for p in \
  .zshrc .zimrc .zsh_aliases .bash_aliases .gitconfig .xsessionrc \
  .tmux.conf .vim .emacs.d .tmux .tmux-themes .tmux-powerlinerc bin \
  .config/fontconfig .config/omp; do
  backup_if_needed "$HOME/$p"
done

# Remove stale zim generated files so the new .zimrc takes effect
rm -f "$HOME/.zim/init.zsh" "$HOME/.zim/login_init.zsh"
rm -f "$HOME"/.zcompdump* 2>/dev/null || true

# Symlink all dotfiles into $HOME
stow -d "$STOW_DIR" -t "$HOME" "$STOW_PKG"

# Copy (not symlink) .local, including bundled fonts
cp -R "$REPO_DIR/.local" "$HOME"

# Install oh-my-posh if missing
if ! command -v oh-my-posh >/dev/null 2>&1; then
  if curl -fsSL https://ohmyposh.dev/install.sh | bash -s -- -d "$HOME/.local/bin"; then
    echo "oh-my-posh installed"
  else
    echo "Warning: oh-my-posh installation failed" >&2
  fi
fi

# Install JetBrainsMono Nerd Fonts if missing
NF_DIR="$HOME/.local/share/fonts/JetBrainsMonoNF"
if [ ! -d "$NF_DIR" ] || [ -z "$(ls -A "$NF_DIR" 2>/dev/null)" ]; then
  mkdir -p "$NF_DIR"
  tmpzip="$(mktemp)"
  if curl -fsSL -o "$tmpzip" \
      https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip; then
    unzip -q "$tmpzip" -d "$NF_DIR"
  else
    echo "Warning: failed to download JetBrainsMono Nerd Fonts" >&2
  fi
  rm -f "$tmpzip"
fi

fc-cache -vf "$HOME/.local/share/fonts/" >/dev/null 2>&1 || true

# Offer to switch the default shell to zsh
if [ "$(basename "${SHELL:-}")" != "zsh" ]; then
  if command -v chsh >/dev/null 2>&1; then
    chsh -s "$(command -v zsh)" "$(whoami)" 2>/dev/null || true
    echo "Default shell change attempted; log out and back in to use zsh."
  fi
fi

echo "Setup complete. Restart your shell to apply changes."
