#!/usr/bin/env bash
set -euo pipefail

log() { echo "[bootstrap] $*"; }

if ! command -v sudo >/dev/null 2>&1; then
  echo "sudo is required"
  exit 1
fi

log "apt update"
sudo apt update

log "Install base packages (zsh, git, fzf, kitty, fonts, tools)"
sudo apt install -y \
  zsh git curl wget unzip \
  fzf \
  kitty \
  fontconfig \
  fonts-firacode \
  build-essential \
  ca-certificates

# -------------------------
# Zsh as default shell
# -------------------------
if [ "${SHELL:-}" != "$(command -v zsh)" ]; then
  log "Set zsh as default shell (may ask password)"
  chsh -s "$(command -v zsh)" || true
fi

# -------------------------
# Oh My Zsh
# -------------------------
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  log "Install Oh My Zsh"
  RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
else
  log "Oh My Zsh already installed"
fi

ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

# -------------------------
# Plugins: autosuggestions, syntax-highlighting, completions
# -------------------------
log "Install zsh plugins"
if [ ! -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ]; then
  git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
fi

if [ ! -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ]; then
  git clone https://github.com/zsh-users/zsh-syntax-highlighting "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
fi

# zsh-completions (auto command completion for many tools)
if [ ! -d "$ZSH_CUSTOM/plugins/zsh-completions" ]; then
  git clone https://github.com/zsh-users/zsh-completions "$ZSH_CUSTOM/plugins/zsh-completions"
fi

# -------------------------
# Theme: Powerlevel10k (pretty + fast)
# -------------------------
log "Install powerlevel10k theme"
if [ ! -d "$ZSH_CUSTOM/themes/powerlevel10k" ]; then
  git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$ZSH_CUSTOM/themes/powerlevel10k"
fi

# -------------------------
# FZF: install key-bindings and completion scripts
# -------------------------
log "Configure fzf (key-bindings/completion)"
# Ubuntu 的 fzf 包自带这些脚本，放在 /usr/share/doc/fzf/examples
FZF_EXAMPLES="/usr/share/doc/fzf/examples"
if [ -d "$FZF_EXAMPLES" ]; then
  mkdir -p "$HOME/.config/fzf"
  cp -f "$FZF_EXAMPLES/key-bindings.zsh" "$HOME/.config/fzf/key-bindings.zsh"
  cp -f "$FZF_EXAMPLES/completion.zsh" "$HOME/.config/fzf/completion.zsh"
fi

# Optional: better preview with bat (Ubuntu里叫 batcat) and fd/rg if you want later
# 我这里不强制装 bat/fd/rg，避免你想精简；你要我可以加上。

# -------------------------
# Git sensible defaults (safe baseline)
# -------------------------
log "Git baseline config (non-destructive)"
if ! git config --global user.name >/dev/null 2>&1; then
  log "NOTE: git user.name not set (you can set later)"
fi
if ! git config --global user.email >/dev/null 2>&1; then
  log "NOTE: git user.email not set (you can set later)"
fi

git config --global init.defaultBranch main || true
git config --global pull.rebase false || true
git config --global core.editor "vim" || true

# -------------------------
# Update ~/.zshrc
# -------------------------
log "Update ~/.zshrc"

ZSHRC="$HOME/.zshrc"
touch "$ZSHRC"

# Make a backup once
if [ ! -f "$HOME/.zshrc.bootstrap.bak" ]; then
  cp "$ZSHRC" "$HOME/.zshrc.bootstrap.bak"
fi

# Ensure theme
if grep -q '^ZSH_THEME=' "$ZSHRC"; then
  sed -i 's|^ZSH_THEME=.*|ZSH_THEME="powerlevel10k/powerlevel10k"|' "$ZSHRC"
else
  echo 'ZSH_THEME="powerlevel10k/powerlevel10k"' >> "$ZSHRC"
fi

# Ensure plugins line includes required plugins
# We'll set a curated set, but keep it simple and reliable
if grep -q '^plugins=' "$ZSHRC"; then
  sed -i 's|^plugins=.*|plugins=(git fzf zsh-autosuggestions zsh-syntax-highlighting zsh-completions)|' "$ZSHRC"
else
  echo 'plugins=(git fzf zsh-autosuggestions zsh-syntax-highlighting zsh-completions)' >> "$ZSHRC"
fi

# Add zsh-completions to fpath before compinit
if ! grep -q 'zsh-completions.*fpath' "$ZSHRC"; then
  cat >> "$ZSHRC" <<'EOF'

# --- zsh-completions ---
fpath+=${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-completions/src
EOF
fi

# Ensure compinit is run (Oh My Zsh usually does, but we also improve completion behavior)
if ! grep -q 'autoload -Uz compinit' "$ZSHRC"; then
  cat >> "$ZSHRC" <<'EOF'

# --- completion tuning ---
autoload -Uz compinit
# re-run completion initialization (safe)
compinit
EOF
fi

# Source fzf scripts (key bindings + completion)
if [ -d "$HOME/.config/fzf" ] && ! grep -q '\.config/fzf/key-bindings.zsh' "$ZSHRC"; then
  cat >> "$ZSHRC" <<'EOF'

# --- fzf key-bindings & completion ---
[ -f "$HOME/.config/fzf/key-bindings.zsh" ] && source "$HOME/.config/fzf/key-bindings.zsh"
[ -f "$HOME/.config/fzf/completion.zsh" ] && source "$HOME/.config/fzf/completion.zsh"
EOF
fi

# Useful zsh options (quality-of-life)
if ! grep -q 'setopt.*auto_cd' "$ZSHRC"; then
  cat >> "$ZSHRC" <<'EOF'

# --- zsh quality-of-life ---
setopt auto_cd
setopt correct
setopt interactive_comments
EOF
fi

log "Done."
log "Next steps:"
log "1) Log out and log back in (or run: exec zsh)"
log "2) Then run: p10k configure  (to finish the beauty setup)"
log "3) Terminal: open Kitty (installed) and set font to 'FiraCode Nerd Font' if you later install Nerd Font"
