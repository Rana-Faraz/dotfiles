#!/usr/bin/env bash

set -Eeuo pipefail

echo "🚀 Starting dotfiles installation..."

OS="$(uname -s)"
IS_WSL=false
if [[ -r /proc/version ]] && grep -qiE "microsoft|wsl" /proc/version; then
  IS_WSL=true
  echo "💻 Detected WSL environment."
fi

has() {
  command -v "$1" >/dev/null 2>&1
}

install_packages() {
  echo "📦 Installing required packages..."

  if has apt-get; then
    sudo apt-get update
    sudo apt-get install -y \
      apt-transport-https \
      ca-certificates \
      curl \
      git \
      make \
      tig \
      tree \
      zip \
      unzip \
      zsh \
      fzf \
      build-essential \
      fontconfig
  elif has brew; then
    brew install git make tig tree zip unzip zsh fzf
  elif has dnf; then
    sudo dnf install -y git make tig tree zip unzip zsh fzf gcc gcc-c++ fontconfig
  elif has pacman; then
    sudo pacman -Syu --needed git make tig tree zip unzip zsh fzf base-devel fontconfig
  else
    echo "⚠️  No supported package manager found."
    echo "   Please install: git, make, tig, tree, zip, unzip, zsh, fzf, curl"
  fi
}

install_packages

# Install zoxide (https://github.com/ajeetdsouza/zoxide)
if ! has zoxide; then
  echo "⬇️ Installing zoxide..."
  curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh
fi

# Install Node Version Manager (NVM)
if [ ! -d "$HOME/.nvm" ]; then
  echo "⬇️ Installing NVM..."
  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
fi

# Install pnpm
if ! has pnpm; then
  echo "⬇️ Installing pnpm..."
  curl -fsSL https://get.pnpm.io/install.sh | sh -
fi

# Copy dotfiles
echo "📂 Setting up dotfiles..."
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$SCRIPT_DIR/files"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d%H%M%S)"

# Create symlinks for all files in the files directory
for file in "$DOTFILES_DIR"/.*; do
    # Skip if it's the current directory (.) or parent directory (..)
    if [[ "$file" == "$DOTFILES_DIR/." || "$file" == "$DOTFILES_DIR/.." ]]; then
        continue
    fi
    
    # Extract just the filename (including the dot)
    filename=$(basename "$file")
    target="$HOME/$filename"
    
    if [ -L "$target" ] && [ "$(readlink "$target")" = "$file" ]; then
        echo "✅ $filename already linked."
        continue
    fi

    # Back up existing files before replacing them.
    if [ -e "$target" ] || [ -L "$target" ]; then
        echo "📦 Backing up existing $filename..."
        mkdir -p "$BACKUP_DIR"
        mv "$target" "$BACKUP_DIR/$filename"
    fi
    
    # Create the symlink
    echo "🔗 Creating symlink for $filename..."
    ln -s "$file" "$target"
done

# Change default shell to zsh
ZSH_PATH="$(command -v zsh || true)"
if [ -n "$ZSH_PATH" ] && [ "${SHELL:-}" != "$ZSH_PATH" ]; then
  echo "🔄 Changing default shell to zsh..."
  if [ -w /etc/shells ] && ! grep -qx "$ZSH_PATH" /etc/shells; then
    echo "$ZSH_PATH" >> /etc/shells
  elif [ ! -w /etc/shells ] && ! grep -qx "$ZSH_PATH" /etc/shells; then
    echo "   $ZSH_PATH is not listed in /etc/shells; you may need to add it with sudo."
  fi
  chsh -s "$ZSH_PATH" || echo "⚠️  Could not change shell automatically. Run: chsh -s $ZSH_PATH"
fi

# Install Powerlevel10k recommended fonts (Meslo Nerd Font)
case "$OS" in
  Darwin) FONTS_DIR="$HOME/Library/Fonts" ;;
  *) FONTS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/fonts" ;;
esac
mkdir -p "$FONTS_DIR"

echo "🔤 Downloading Meslo Nerd Fonts..."
curl -fsSL https://github.com/romkatv/powerlevel10k-media/raw/master/MesloLGS%20NF%20Regular.ttf -o "$FONTS_DIR/MesloLGS NF Regular.ttf"
curl -fsSL https://github.com/romkatv/powerlevel10k-media/raw/master/MesloLGS%20NF%20Bold.ttf -o "$FONTS_DIR/MesloLGS NF Bold.ttf"
curl -fsSL https://github.com/romkatv/powerlevel10k-media/raw/master/MesloLGS%20NF%20Italic.ttf -o "$FONTS_DIR/MesloLGS NF Italic.ttf"
curl -fsSL https://github.com/romkatv/powerlevel10k-media/raw/master/MesloLGS%20NF%20Bold%20Italic.ttf -o "$FONTS_DIR/MesloLGS NF Bold Italic.ttf"

# Refresh font cache on non-WSL Linux.
if [ "$OS" != "Darwin" ] && [ "$IS_WSL" = false ] && has fc-cache; then
  fc-cache -fv "$FONTS_DIR"
fi

# WSL-specific hints
if [ "$IS_WSL" = true ]; then
  echo "⚠️  NOTE: You're on WSL."
  echo "👉 Please install 'MesloLGS NF' fonts manually on Windows:"
  echo "   They are saved in: $FONTS_DIR"
  echo "   Copy them to Windows and set in Windows Terminal > Settings > Profiles > Appearance."
fi


echo "✅ Installation complete! Open a new terminal or run 'zsh'."
