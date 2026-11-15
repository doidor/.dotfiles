# AGENTS.md

This repository contains personal dotfiles for macOS and Linux systems. The configurations are managed using GNU Stow for symlink management.

## Project Structure

```
.dotfiles/
├── aerospace/          # AeroSpace tiling window manager config (macOS)
├── copilot/            # Personal agents, build-crew skill, and reply preferences
├── git/                # Git configuration
├── herdr/              # Optional Herdr multiplexer config and helpers
├── nvim/               # Neovim configuration (Lua-based)
├── qmk/                # QMK keyboard firmware mappings
├── tmux/               # Tmux terminal multiplexer config
├── vial/               # Vial keyboard configuration
├── wezterm/            # WezTerm terminal emulator config
├── zed/                # Zed editor configuration
├── zsh/                # Zsh shell configuration
├── setup.sh            # Main installation script
└── test.sh             # Configuration validation script
```

## Key Files

- `setup.sh` - Installs all dependencies via Homebrew and stows dotfiles
- `test.sh` - Validates syntax of all configuration files
- `copilot/.copilot/` - Global Copilot reply preferences and custom agent profiles
- `copilot/.agents/skills/build-crew/SKILL.md` - Plan implementation/review skill
- `zsh/.zshrc` - Main shell configuration with oh-my-zsh
- `nvim/.config/nvim/init.lua` - Neovim entry point
- `nvim/.config/nvim/lua/plugins.lua` - Plugin definitions (lazy.nvim)
- `tmux/.tmux.conf` - Tmux configuration with TPM plugins
- `herdr/.config/herdr/config.toml` - Herdr-native tmux-style keybindings
- `wezterm/.wezterm.lua` - WezTerm terminal configuration
- `git/.gitconfig` - Git aliases and settings

## Conventions

- All configurations are organized by tool in top-level directories
- Each directory is structured for GNU Stow (files mirror home directory structure)
- The `copilot` package uses `stow --no-folding` for file-only links. Keep
  `~/.copilot` and `~/.agents` as real directories; never put login data,
  sessions, caches, or personal runtime settings in the package. Setup backs
  up conflicting regular files but refuses unexpected target symlinks.
- Neovim plugins are in `nvim/.config/nvim/lua/plugins/` as individual Lua files
- tmux helpers live in `tmux/.config/tmux/scripts/`:
  `prefix + w` opens the fzf window finder, `prefix + Ctrl+O` opens ccmux,
  and `prefix + S` toggles its sidebar
- In tmux, `prefix + x` closes the current pane, `prefix + &` closes the current
  window, and `prefix + X` closes the current session, all without confirmation.
- Herdr's optional profile has a separate tmux-style keymap.
  Helpers live in `herdr/.config/herdr/scripts/` and are shellchecked by
  `./test.sh`. Do not route Herdr picker bindings through ccmux: it only
  controls tmux panes. Keep the existing tmux and WezTerm setup independent.
- The tmux status bar is hand-rolled in `.tmux.conf`, with no theme plugin. Keep
  it to BMP characters: Nerd Font icons above U+FFFF render as empty boxes in
  this WezTerm build. Box-drawing characters are safe, WezTerm draws those
  itself. Status bar helpers also go in `tmux/.config/tmux/scripts/`, where
  `./test.sh` shellchecks everything.
- Copilot runs one session per tmux window; `prefix + A` opens a new one
- The setup script is idempotent - safe to run multiple times
- Never commit secrets. Machine-local secrets and overrides go in `~/.zshrc.local`
  (git-ignored, sourced by `.zshrc`) and are referenced via env vars. `./test.sh`
  fails if a known secret pattern appears in the repo.

## Making Changes

1. Edit files directly in this repository
2. Run `./test.sh` to validate syntax before committing
3. Run `stow <folder>` to apply changes (`stow --no-folding copilot` for Copilot),
   or `./setup.sh` for full reinstall

## Dependencies

The setup script automatically installs:
- Homebrew (package manager)
- Core tools: neovim, Go, tmux, fzf, ripgrep, tree-sitter-cli (builds nvim-treesitter
  parsers), WezTerm
- Shell: zsh, oh-my-zsh, zsh-autosuggestions, zsh-syntax-highlighting
- Enhancements: zoxide, direnv, lazygit, hunk (diff review in ccmux), chafa
  (sixel image viewer for tmux)
- Developer CLIs: azure-cli (`az`), gh
- macOS container tools: Docker Desktop (including Docker CLI, Buildx and Compose),
  plus Colima and QEMU as an alternative; provisioning does not start a VM or
  accept Docker's license
- Version managers: nvm, pyenv, bun
- AI tools: opencode, GitHub Copilot CLI (`copilot-cli` cask on macOS, npm elsewhere),
  ccmux and its `relay` skill for Copilot (`prefix + Ctrl+O` opens ccmux)
- Global Copilot skills from pstack: `unslop`, `bro`, `show-me-your-work`, `teach`,
  `why`, and `how`; existing skills are preserved
- Fonts: Hack Nerd Font, ProFont Nerd Font (required by WezTerm and Zed configs)
- macOS apps: AeroSpace, Rectangle, Alt-Tab, Thaw (menu bar manager with a
  notch-friendly overflow bar)
- macOS startup apps: 1Password, Cotypist, DisplayLink, Logitech G Hub, OpenIn
  (set as default browser), Wispr Flow, and Amphetamine (via `mas`, App Store only)
