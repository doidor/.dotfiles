#!/usr/bin/env bash

set -e

# Run Homebrew unattended. Modern Homebrew enables "ask mode" by default, which
# prompts for confirmation before every `brew install`. HOMEBREW_NO_ASK disables
# that prompt so all dependency installs run without manual confirmation.
export HOMEBREW_NO_ASK=1

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Helper functions
print_header() {
    echo -e "\n${BLUE}==>${NC} ${1}"
}

print_success() {
    echo -e "${GREEN}✓${NC} ${1}"
}

print_warning() {
    echo -e "${YELLOW}!${NC} ${1}"
}

print_error() {
    echo -e "${RED}✗${NC} ${1}"
}

command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Detect OS
detect_os() {
    case "$(uname -s)" in
        Darwin)
            OS="macos"
            print_success "Detected macOS"
            ;;
        Linux)
            OS="linux"
            print_success "Detected Linux"
            ;;
        *)
            print_error "Unsupported operating system"
            exit 1
            ;;
    esac
}

# Install Homebrew
install_homebrew() {
    if command_exists brew; then
        print_success "Homebrew already installed"
    else
        print_header "Installing Homebrew..."
        # NONINTERACTIVE=1 skips Homebrew's "Press RETURN to continue" confirmation
        # prompt so the install runs unattended (e.g. when scripted on Linux).
        NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

        # Add Homebrew to PATH for this session
        if [ "$OS" = "macos" ]; then
            if [ -d "/opt/homebrew" ]; then
                eval "$(/opt/homebrew/bin/brew shellenv)"
            else
                eval "$(/usr/local/bin/brew shellenv)"
            fi
        else
            eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
        fi
        print_success "Homebrew installed"
    fi
}

# Install required tools
install_required_tools() {
    print_header "Installing required tools..."

    # Git (usually pre-installed)
    if command_exists git; then
        print_success "git already installed"
    else
        brew install git
        print_success "git installed"
    fi

    # Stow
    if command_exists stow; then
        print_success "stow already installed"
    else
        brew install stow
        print_success "stow installed"
    fi

    # Zsh (usually pre-installed)
    if command_exists zsh; then
        print_success "zsh already installed"
    else
        brew install zsh
        print_success "zsh installed"
    fi

    # Set zsh as default shell if not already
    # Compare basename to handle different zsh paths (e.g., /bin/zsh vs /usr/bin/zsh)
    if [ "$(basename "$SHELL")" != "zsh" ]; then
        print_header "Setting zsh as default shell..."
        ZSH_PATH=$(command -v zsh)

        # Add zsh to /etc/shells if not present
        if ! grep -q "$ZSH_PATH" /etc/shells 2>/dev/null; then
            echo "$ZSH_PATH" | sudo tee -a /etc/shells >/dev/null
        fi

        # Change default shell
        if command_exists chsh; then
            chsh -s "$ZSH_PATH" || print_warning "Could not change default shell. Try: chsh -s $ZSH_PATH"
            print_success "Default shell set to zsh (will take effect on next login)"
        else
            print_warning "chsh not available. Default shell not changed."
        fi
    else
        print_success "zsh is already the default shell"
    fi

    # Oh-my-zsh
    if [ -d "$HOME/.oh-my-zsh" ]; then
        print_success "oh-my-zsh already installed"
    else
        print_header "Installing oh-my-zsh..."
        sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
        print_success "oh-my-zsh installed"
    fi
}

# Install oh-my-zsh custom plugins
install_omz_plugins() {
    print_header "Installing oh-my-zsh custom plugins..."

    local plugin_dir="$HOME/.oh-my-zsh/custom/plugins"

    # zsh-autosuggestions
    if [ -d "$plugin_dir/zsh-autosuggestions" ]; then
        print_success "zsh-autosuggestions already installed"
    else
        git clone https://github.com/zsh-users/zsh-autosuggestions.git "$plugin_dir/zsh-autosuggestions"
        print_success "zsh-autosuggestions installed"
    fi

    # zsh-syntax-highlighting
    if [ -d "$plugin_dir/zsh-syntax-highlighting" ]; then
        print_success "zsh-syntax-highlighting already installed"
    else
        git clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$plugin_dir/zsh-syntax-highlighting"
        print_success "zsh-syntax-highlighting installed"
    fi

    # zsh-dircolors-solarized.
    #
    # This must be joel-porquet's repository, not seebi's. seebi/dircolors-solarized
    # is a collection of LS_COLORS theme files with no .plugin.zsh entry point, so
    # oh-my-zsh clones it happily and then reports "plugin zsh-dircolors-solarized
    # not found" on every shell start. joel-porquet's is the actual zsh plugin, and
    # it carries seebi's repository as a submodule, which holds the theme files
    # `setupsolarized` reads, hence --recurse-submodules.
    if [ -f "$plugin_dir/zsh-dircolors-solarized/zsh-dircolors-solarized.plugin.zsh" ]; then
        print_success "zsh-dircolors-solarized already installed"
    else
        # Existing directories are replaced rather than skipped, so a machine
        # that already cloned seebi's repository is repaired instead of being
        # left broken by the plain directory check the other plugins use.
        if [ -d "$plugin_dir/zsh-dircolors-solarized" ]; then
            print_warning "Replacing zsh-dircolors-solarized: no plugin entry point found"
            rm -rf "$plugin_dir/zsh-dircolors-solarized"
        fi
        git clone --recurse-submodules \
            https://github.com/joel-porquet/zsh-dircolors-solarized.git \
            "$plugin_dir/zsh-dircolors-solarized"
        print_success "zsh-dircolors-solarized installed"
    fi
}

# Install core development tools
install_core_tools() {
    print_header "Installing core development tools..."

    # Entries are "formula|command it provides". nvim-treesitter's `main` branch
    # shells out to the tree-sitter CLI to build parsers, and that formula
    # installs as `tree-sitter` (the `tree-sitter` formula is the library only).
    local tools=(
        "neovim|nvim"
        "go|go"
        "tmux|tmux"
        "herdr|herdr"
        "fzf|fzf"
        "ripgrep|rg"
        "tree-sitter-cli|tree-sitter"
    )

    for entry in "${tools[@]}"; do
        local formula="${entry%%|*}"
        local cmd="${entry##*|}"

        if command_exists "$cmd"; then
            print_success "$formula already installed"
        elif brew install "$formula"; then
            print_success "$formula installed"
        else
            print_warning "$formula failed to install; install it manually"
        fi
    done

    # WezTerm (GUI app on macOS, different install)
    if [ "$OS" = "macos" ]; then
        if [ -d "/Applications/WezTerm.app" ]; then
            print_success "WezTerm already installed"
        else
            brew install --cask wezterm
            print_success "WezTerm installed"
        fi
    else
        print_warning "WezTerm installation on Linux varies by distro. Please install manually if needed."
    fi
}

# Install fonts referenced by terminal/editor configs
install_fonts() {
    print_header "Installing fonts..."

    # Nerd Font casks backing the families hardcoded in wezterm/.wezterm.lua
    # and zed/.config/zed/settings.json. Without these the configs silently
    # fall back to a default font on a fresh machine.
    local fonts=("font-hack-nerd-font" "font-profont-nerd-font")

    # Homebrew casks are macOS-only; `brew install --cask` fails on Linux.
    if [ "$OS" != "macos" ]; then
        print_warning "Font casks are macOS-only. On Linux, install Hack and ProFont IIx"
        print_warning "manually from https://github.com/ryanoasis/nerd-fonts"
        return
    fi

    for font in "${fonts[@]}"; do
        if brew list --cask "$font" >/dev/null 2>&1; then
            print_success "$font already installed"
        else
            brew install --cask "$font"
            print_success "$font installed"
        fi
    done
}

# Install optional shell enhancements
install_shell_enhancements() {
    print_header "Installing shell enhancements..."

    # chafa renders images as sixel, which is the one graphics protocol tmux
    # understands; see the note in tmux/.tmux.conf.
    local tools=("zoxide" "direnv" "lazygit" "hunk" "chafa")

    for tool in "${tools[@]}"; do
        if command_exists "$tool"; then
            print_success "$tool already installed"
        else
            brew install "$tool"
            print_success "$tool installed"
        fi
    done
}

# Install developer CLIs
install_cli_tools() {
    print_header "Installing developer CLIs..."

    # Entries are "formula|command it provides". azure-cli installs as `az`,
    # so the binary name is tracked separately for the idempotency check.
    local tools=(
        "azure-cli|az"
        "gh|gh"
    )

    for entry in "${tools[@]}"; do
        local formula="${entry%%|*}"
        local cmd="${entry##*|}"

        if command_exists "$cmd"; then
            print_success "$formula already installed"
        elif brew install "$formula"; then
            print_success "$formula installed"
        else
            print_warning "$formula failed to install; install it manually"
        fi
    done
}

install_container_tools() {
    [ "$OS" = "macos" ] || return 0
    print_header "Installing local container tools..."
    local formula
    for formula in colima qemu; do
        if command_exists "$formula" || brew list --formula "$formula" >/dev/null 2>&1; then
            print_success "$formula already installed"
        elif brew install "$formula"; then
            print_success "$formula installed"
        else
            print_error "$formula failed to install"
            return 1
        fi
    done

    local docker_app="/Applications/Docker.app"
    if [ ! -d "$docker_app" ] && [ -d "$HOME/Applications/Docker.app" ]; then
        docker_app="$HOME/Applications/Docker.app"
    fi
    if [ -d "$docker_app" ]; then
        print_success "Docker Desktop already installed"
    else
        # Desktop's CLI and shell completions conflict with these formulae.
        for formula in docker docker-compose; do
            if brew list --formula "$formula" >/dev/null 2>&1; then
                brew unlink "$formula"
            fi
        done
        if brew install --cask docker-desktop; then
            print_success "Docker Desktop installed"
        else
            print_error "Docker Desktop failed to install; standalone CLI packages can be restored with brew link"
            return 1
        fi
    fi

    # Discover plugins without rewriting Docker's potentially credential-bearing config.
    local plugin link plugin_name
    for plugin_name in docker-buildx docker-compose; do
        plugin="$docker_app/Contents/Resources/cli-plugins/$plugin_name"
        link="$HOME/.docker/cli-plugins/$plugin_name"
        if [ -x "$plugin" ] && [ ! -e "$link" ] && [ ! -L "$link" ]; then
            mkdir -p "$HOME/.docker/cli-plugins"
            ln -s "$plugin" "$link"
        elif [ -x "$plugin" ] && [ -L "$link" ] &&
            [ "$(readlink "$link")" = "$(brew --prefix)/lib/docker/cli-plugins/$plugin_name" ]; then
            # Migrate links from the previous setup without replacing custom plugins.
            ln -sfn "$plugin" "$link"
        fi
    done
    if ! docker buildx version >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1; then
        print_error "Docker Buildx or Compose is unavailable; inspect the CLI plugin installation"
        return 1
    fi
    print_success "Container tools provisioned; open Docker Desktop to complete first-run setup, or start Colima explicitly"
}

# Install version managers
install_version_managers() {
    print_header "Installing version managers..."

    # NVM
    if [ -d "$HOME/.nvm" ]; then
        print_success "nvm already installed"
    else
        print_header "Installing nvm..."
        curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash
        print_success "nvm installed"
    fi

    # Pyenv
    if command_exists pyenv; then
        print_success "pyenv already installed"
    else
        brew install pyenv
        print_success "pyenv installed"
    fi

    # Bun
    if command_exists bun; then
        print_success "bun already installed"
    else
        curl -fsSL https://bun.sh/install | bash
        print_success "bun installed"
    fi
}

# Install runtime languages (Node.js, Python)
install_languages() {
    print_header "Installing runtime languages..."

    # Install Node.js via nvm (needed for Mason LSPs)
    if command_exists node; then
        print_success "Node.js already installed ($(node --version))"
    else
        if [ -d "$HOME/.nvm" ]; then
            print_header "Installing Node.js via nvm..."
            # Source nvm to use it in this script
            export NVM_DIR="$HOME/.nvm"
            # shellcheck source=/dev/null
            [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

            nvm install --lts
            nvm use --lts
            print_success "Node.js installed via nvm"
        else
            print_warning "nvm not found, installing Node.js via Homebrew..."
            brew install node
            print_success "Node.js installed via Homebrew"
        fi
    fi

    # Install Python through pyenv so both `python` and `python3` are available.
    if command_exists pyenv; then
        export PYENV_ROOT="${PYENV_ROOT:-$HOME/.pyenv}"
        eval "$(pyenv init - bash)"

        if pyenv which python >/dev/null 2>&1 &&
            pyenv exec python -c 'import sys; raise SystemExit(sys.version_info.major != 3)'; then
            print_success "Python already available through pyenv ($(pyenv exec python --version))"
        else
            local python_version
            python_version="$(pyenv latest 3 2>/dev/null || true)"
            if [ -z "$python_version" ]; then
                python_version="$(pyenv latest -k 3)"
                print_header "Installing Python $python_version via pyenv..."
                pyenv install --skip-existing "$python_version"
            fi

            pyenv global "$python_version"
            pyenv rehash
            print_success "Python $python_version configured as the pyenv global"
        fi
    elif command_exists python3; then
        print_success "Python3 already installed ($(python3 --version))"
    else
        print_header "Installing Python3..."
        if command_exists brew; then
            brew install python3
            print_success "Python3 installed via Homebrew"
        elif command_exists apt-get; then
            sudo apt-get install -y python3 python3-pip
            print_success "Python3 installed via apt"
        else
            print_warning "Could not install Python3 automatically"
        fi
    fi
}

# Install AI coding tools
install_ai_tools() {
    print_header "Installing AI coding tools..."

    # OpenCode - AI coding assistant
    if command_exists opencode; then
        print_success "opencode already installed"
    else
        brew install opencode
        print_success "opencode installed"
    fi

    # GitHub Copilot CLI. Use the `copilot-cli` cask: the similarly named
    # `copilot` formula is the unrelated (and deprecated) AWS Copilot for ECS.
    # The cask is macOS-only, so fall back to npm elsewhere.
    if command_exists copilot; then
        print_success "GitHub Copilot CLI already installed"
    elif [ "$OS" = "macos" ]; then
        if brew install --cask copilot-cli; then
            print_success "GitHub Copilot CLI installed"
        else
            print_warning "GitHub Copilot CLI failed to install; install it manually"
        fi
    elif command_exists npm; then
        if npm install -g @github/copilot; then
            print_success "GitHub Copilot CLI installed"
        else
            print_warning "GitHub Copilot CLI failed to install; install it manually"
        fi
    else
        print_warning "npm not found; skipping GitHub Copilot CLI"
    fi

    # ccmux - tracks every agent session running in tmux; prefix + Ctrl+O in
    # .tmux.conf opens its picker. Its hooks live in ~/.copilot and
    # ~/.config/opencode, outside this repo, so install them here too.
    if command_exists ccmux; then
        print_success "ccmux already installed"
    elif brew install epilande/tap/ccmux; then
        print_success "ccmux installed"
    else
        print_warning "ccmux failed to install; install it manually"
    fi

    if command_exists ccmux; then
        # Only configures agents found on PATH, and is safe to re-run.
        if ccmux setup >/dev/null 2>&1; then
            print_success "ccmux agent hooks installed"
        else
            print_warning "ccmux hook setup failed; run 'ccmux setup' manually"
        fi
    fi
}

# Install the ccmux relay skill for GitHub Copilot
install_ccmux_relay_skill() {
    print_header "Installing ccmux relay skill..."

    if [ -f "$HOME/.agents/skills/relay/SKILL.md" ] ||
        [ -f "$HOME/.copilot/skills/relay/SKILL.md" ]; then
        print_success "relay skill already present; leaving it unchanged"
        return
    fi

    if ! command_exists ccmux || ! command_exists copilot || ! command_exists npx; then
        print_warning "ccmux, Copilot CLI and npx are required for the relay skill; skipping"
        return
    fi

    local ccmux_version
    if ! ccmux_version=$(ccmux --version); then
        print_warning "Could not determine the ccmux version; skipping relay skill"
        return
    fi

    # Keep the skill's instructions compatible with the installed CLI release.
    if npx --yes -- skills add \
        "https://github.com/epilande/ccmux/tree/v${ccmux_version}/plugins/ccmux/skills/relay" \
        --global --agent github-copilot --skill relay --yes; then
        print_success "ccmux relay skill installed for GitHub Copilot"
    else
        print_warning "ccmux relay skill installation failed; rerun ./setup.sh to retry"
    fi
}

# Install selected pstack skills for GitHub Copilot
install_pstack_skills() {
    print_header "Installing pstack skills..."

    local skill
    local missing_skills=()
    for skill in unslop bro show-me-your-work teach why how; do
        if [ -f "$HOME/.agents/skills/$skill/SKILL.md" ] ||
            [ -f "$HOME/.copilot/skills/$skill/SKILL.md" ]; then
            print_success "$skill skill already present; leaving it unchanged"
        else
            missing_skills+=("$skill")
        fi
    done

    if [ "${#missing_skills[@]}" -eq 0 ]; then
        return
    fi

    if ! command_exists copilot || ! command_exists npx; then
        print_warning "Copilot CLI and npx are required for pstack skills; rerun ./setup.sh after installing them"
        return
    fi

    if npx --yes -- skills add \
        "https://github.com/cursor/plugins/tree/main/pstack" \
        --global --agent github-copilot --skill "${missing_skills[@]}" --yes; then
        print_success "pstack skills installed for GitHub Copilot: ${missing_skills[*]}"
    else
        print_warning "pstack skill installation failed; rerun ./setup.sh to retry"
    fi
}

# Install macOS-specific tools
install_macos_tools() {
    if [ "$OS" != "macos" ]; then
        return
    fi

    print_header "Installing macOS-specific tools..."

    # The unqualified spaceman cask installs a different app.
    if [ -d "/Applications/Spaceman.app" ] || [ -d "$HOME/Applications/Spaceman.app" ]; then
        print_success "Spaceman already installed"
    elif [ "$(uname -m)" != arm64 ] || [ "$(sw_vers -productVersion | cut -d. -f1)" -lt 14 ]; then
        print_warning "Skipping Spaceman: requires Apple silicon and macOS 14 or later"
    elif brew install --cask anomalyco/tap/spaceman; then
        print_success "Spaceman installed (grant Accessibility on first launch)"
    else
        print_warning "Spaceman failed to install; retry with brew install --cask anomalyco/tap/spaceman"
    fi
    if [ -d "/Applications/AeroSpace.app" ]; then
        print_warning "Disable AeroSpace at login and quit it before starting Spaceman"
    fi

    # Rectangle
    if [ -d "/Applications/Rectangle.app" ]; then
        print_success "Rectangle already installed"
    else
        brew install --cask rectangle
        print_success "Rectangle installed"
    fi

    # Alt-Tab
    if [ -d "/Applications/AltTab.app" ]; then
        print_success "Alt-Tab already installed"
    else
        brew install --cask alt-tab
        print_success "Alt-Tab installed"
    fi

    # Thaw: shows menu bar icons hidden behind the MacBook notch in a second
    # bar. The stable cask needs macOS 26+; macOS 27 needs the thaw@beta cask.
    if [ -d "/Applications/Thaw.app" ]; then
        print_success "Thaw already installed"
    elif brew install --cask thaw; then
        print_success "Thaw installed (grant Accessibility and enable the Thaw Bar on first launch)"
    else
        print_warning "Thaw failed to install; install it manually: brew install --cask thaw"
    fi

    # Zed's terminal launcher is named "cli" inside the app bundle.
    local zed_cli="/Applications/Zed.app/Contents/MacOS/cli"
    if [ -x "$zed_cli" ]; then
        print_success "Zed already installed"
    elif [ -x "$HOME/Applications/Zed.app/Contents/MacOS/cli" ]; then
        zed_cli="$HOME/Applications/Zed.app/Contents/MacOS/cli"
        print_success "Zed already installed"
    else
        brew install --cask zed
        print_success "Zed installed"
    fi

    if ! command_exists zed && [ ! -x "$HOME/.local/bin/zed" ]; then
        if [ ! -x "$zed_cli" ]; then
            print_error "Zed's CLI launcher was not found in its app bundle"
            return 1
        fi
        mkdir -p "$HOME/.local/bin"
        ln -s "$zed_cli" "$HOME/.local/bin/zed"
        print_success "Zed CLI linked into ~/.local/bin"
    fi
}

# Install Mac App Store-only apps
install_mas_apps() {
    # Amphetamine (keeps the Mac awake) - App Store ID 937984704
    if [ -d "/Applications/Amphetamine.app" ]; then
        print_success "Amphetamine already installed"
        return
    fi

    # Amphetamine is not distributed as a Homebrew cask, so it needs `mas`.
    if ! command_exists mas; then
        brew install mas || {
            print_warning "Could not install mas; skipping App Store apps"
            return
        }
    fi

    if mas install 937984704 2>/dev/null; then
        print_success "Amphetamine installed"
    else
        print_warning "Could not install Amphetamine automatically."
        print_warning "Sign in to the App Store, then run: mas install 937984704"
    fi
}

# Point the default browser at OpenIn so it can route links
set_default_browser() {
    if ! command_exists defaultbrowser; then
        brew install defaultbrowser || {
            print_warning "Could not install defaultbrowser; set OpenIn manually"
            return
        }
    fi

    # macOS always shows a confirmation dialog for this change; it cannot be
    # approved programmatically, so accept the prompt when it appears.
    if defaultbrowser openin >/dev/null 2>&1; then
        print_success "OpenIn set as default browser (confirm the macOS dialog)"
    else
        print_warning "Could not set OpenIn as default browser."
        print_warning "Run 'defaultbrowser' to list tokens, then 'defaultbrowser <token>'"
    fi
}

# Install apps that run at login/startup
install_startup_apps() {
    if [ "$OS" != "macos" ]; then
        return
    fi

    print_header "Installing startup apps..."

    # Entries are "cask token|installed app bundle". The bundle check keeps this
    # idempotent when an app was installed manually rather than through brew.
    # displaylink and logitech-g-hub use pkg installers and will prompt for
    # your password.
    local apps=(
        "1password|1Password.app"
        "cotypist|Cotypist.app"
        "displaylink|DisplayLink Manager.app"
        "logitech-g-hub|lghub.app"
        "openin|OpenIn.app"
        "wispr-flow|Wispr Flow.app"
    )

    for entry in "${apps[@]}"; do
        local cask="${entry%%|*}"
        local app="${entry##*|}"

        if brew list --cask "$cask" >/dev/null 2>&1 || [ -d "/Applications/$app" ]; then
            print_success "$cask already installed"
        elif brew install --cask "$cask"; then
            print_success "$cask installed"
        else
            print_warning "$cask failed to install; install it manually"
        fi
    done

    install_mas_apps
    set_default_browser
}

# Install tmux plugin manager
install_tpm() {
    print_header "Installing tmux plugin manager..."

    if [ -d "$HOME/.tmux/plugins/tpm" ]; then
        print_success "tpm already installed"
    else
        git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
        print_success "tpm installed"
    fi
}

# Install every plugin declared with @plugin after the tmux config is stowed.
install_tmux_plugins() {
    print_header "Installing tmux plugins..."

    if ! command_exists tmux; then
        print_warning "tmux is not installed; install it and rerun ./setup.sh to add its plugins"
        return
    fi

    local installer="$HOME/.tmux/plugins/tpm/bin/install_plugins"
    if [ ! -x "$installer" ]; then
        print_error "TPM plugin installer not found at $installer"
        return 1
    fi

    # Stowing the config does not initialize an already-running server.
    if ! tmux start-server \; set-environment -g TMUX_PLUGIN_MANAGER_PATH "$HOME/.tmux/plugins"; then
        print_error "Could not initialize tmux plugin path"
        return 1
    fi

    if "$installer"; then
        print_success "tmux plugins installed"
    else
        print_error "Failed to install one or more tmux plugins"
        return 1
    fi
}

# Install the optional Herdr plugin after its keybindings are stowed.
install_herdr_nvim_plugin() {
    print_header "Installing herdr-nvim..."

    if ! command_exists herdr; then
        print_warning "Herdr is not installed; install it and rerun ./setup.sh to add herdr-nvim"
        return
    fi

    if ! command_exists python3; then
        print_error "python3 is required to check installed Herdr plugins"
        return 1
    fi

    local installed state
    if ! installed=$(herdr plugin list --plugin chmarax.herdr-nvim --json); then
        print_error "Could not list Herdr plugins; herdr-nvim was not installed"
        return 1
    fi
    if ! state=$(python3 -c '
import json
import sys

plugins = json.load(sys.stdin)["result"]["plugins"]
if not plugins:
    print("missing")
elif (
    len(plugins) == 1
    and plugins[0]["plugin_id"] == "chmarax.herdr-nvim"
    and isinstance(plugins[0]["enabled"], bool)
):
    print("enabled" if plugins[0]["enabled"] else "disabled")
else:
    raise ValueError("Unexpected Herdr plugin list response")
' <<< "$installed"); then
        print_error "Could not read herdr-nvim installation status"
        return 1
    fi

    case "$state" in
        enabled)
            print_success "herdr-nvim already installed"
            ;;
        disabled)
            print_warning "herdr-nvim is disabled; run 'herdr plugin enable chmarax.herdr-nvim' to use its shortcuts"
            ;;
        missing)
            if herdr plugin install ChmaraX/herdr-nvim --yes; then
                print_success "herdr-nvim installed"
            else
                print_error "herdr-nvim installation failed; rerun ./setup.sh to retry"
                return 1
            fi
            ;;
        *)
            print_error "Unrecognized herdr-nvim installation status: $state"
            return 1
            ;;
    esac
}

# Stow dotfiles
stow_dotfiles() {
    print_header "Stowing dotfiles..."

    cd "$(dirname "$0")" || {
        print_error "Could not enter the dotfiles directory"
        return 1
    }

    # If this script is sourced rather than executed, $0 is the shell, so
    # dirname gives "." and the cd above is a no-op. The loop below would then
    # treat every directory in the current folder as a stow package, which in
    # $HOME means trying to stow Library, Documents and friends and failing on
    # permissions. Refuse instead of producing a confusing error.
    if [ ! -f setup.sh ] || [ ! -d nvim ]; then
        print_error "$(pwd -P) does not look like the dotfiles repository."
        print_error "Run the script directly, for example ~/.dotfiles/setup.sh,"
        print_error "rather than sourcing it with . or source."
        return 1
    fi

    # Physical path of this repository, used below to tell a genuine conflict
    # apart from a file this repository already owns.
    local repo_root
    repo_root="$(pwd -P)"

    # Remove only the broken link left by the retired Stow package.
    local old_config="$HOME/.aerospace.toml"
    if [ -L "$old_config" ] && [ ! -e "$old_config" ]; then
        local target
        target=$(readlink "$old_config")
        [[ "$target" = /* ]] || target="$HOME/$target"
        if [ "$target" = "$repo_root/aerospace/.aerospace.toml" ]; then
            unlink "$old_config"
        fi
    fi

    # Backup existing dotfiles that might conflict
    backup_dir="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
    local needs_backup=false
    local stow_failed=false
    local failed_folders=()

    for folder in */; do
        folder="${folder%/}"
        # Skip directories that are not stow packages (deploy/build assets)
        case "$folder" in
            bootstrap)
                echo "  Skipping $folder (not a stow package)"
                continue
                ;;
        esac

        local stow_options=()
        if [ "$folder" = "copilot" ]; then
            # Keep runtime data out of the repo, including during unstow.
            stow_options=(--no-folding)
            while IFS= read -r rel; do
                local target="$HOME/$rel"
                if [ -L "$target" ] &&
                    { [ -d "$folder/$rel" ] || [ ! "$target" -ef "$folder/$rel" ]; }; then
                    print_error "Refusing to stow copilot through symlink: $target"
                    print_error "Keep Copilot directories local and resolve this link before retrying"
                    return 1
                fi
            done < <(find "$folder" -mindepth 1 \( -type d -o -type f \) | sed "s|^$folder/||")
        fi

        # stow aborts the entire run on a single conflict, so move any real
        # (non-symlink) file out of the way first. This walks the package tree
        # so nested targets like .config/**/* are covered, not just top-level
        # dotfiles.
        while IFS= read -r rel; do
            local target="$HOME/$rel"
            [ -e "$target" ] || continue
            [ -L "$target" ] && continue

            # A file can be non-symlink and still already be ours, because stow
            # links directories when it can: ~/.config/nvim is the symlink, so
            # ~/.config/nvim/init.lua looks like a plain file even though it
            # lives in this repository. Resolving the parent catches that.
            # Without this, a second run moves the repository's own files into
            # the backup directory and empties the packages.
            local resolved
            resolved="$(cd "$(dirname "$target")" 2>/dev/null && pwd -P)" || continue
            case "$resolved/" in
                "$repo_root"/*) continue ;;
            esac

            if [ "$needs_backup" = false ]; then
                mkdir -p "$backup_dir"
                print_warning "Backing up conflicting files to $backup_dir"
                needs_backup=true
            fi
            mkdir -p "$backup_dir/$(dirname "$rel")"
            mv "$target" "$backup_dir/$rel"
            echo "  Backed up $rel"
        done < <(find "$folder" -type f | sed "s|^$folder/||")

        echo "  Stowing $folder..."
        stow -D "${stow_options[@]}" -t ~ "$folder" 2>/dev/null || true
        # Keep going on failure rather than letting `set -e` kill the whole run
        # part way through, so one bad package cannot leave the rest unstowed.
        if ! stow "${stow_options[@]}" -t ~ "$folder"; then
            print_error "Failed to stow $folder"
            stow_failed=true
            failed_folders+=("$folder")
        fi
    done

    if [ "$stow_failed" = true ]; then
        # stow says "permission denied" without naming the directory it could
        # not write to, which makes this painful to diagnose by hand. Print the
        # ownership of every directory the failed packages actually needed.
        print_error "Failed to stow: ${failed_folders[*]}"
        echo
        print_error "Ownership of the paths involved, running as $(id -un):"
        {
            local f d p
            for p in "$HOME" "$repo_root"; do
                printf '%s\n' "$p"
            done
            for f in "${failed_folders[@]}"; do
                while IFS= read -r d; do
                    [ -e "$HOME/$d" ] && printf '%s\n' "$HOME/$d"
                done < <(find "$f" -mindepth 1 -type d | sed "s|^$f/||")
            done
        } | sort -u | while IFS= read -r p; do
            if [ -w "$p" ]; then
                printf '    %s\n' "$(ls -ld "$p" 2>&1)"
            else
                printf '    %s   <-- NOT WRITABLE BY YOU\n' "$(ls -ld "$p" 2>&1)"
            fi
        done
        echo
        print_error "A directory owned by root is the usual cause, normally left"
        print_error "behind by an installer run with sudo. Fix whichever path"
        print_error "above is not yours, then re-run:"
        print_error "  sudo chown -R \"\$(id -un)\" <path>"
        return 1
    fi

    print_success "Dotfiles stowed"

    if [ "$needs_backup" = true ]; then
        print_warning "Your original dotfiles have been backed up to: $backup_dir"
    fi
}

# Main installation flow
main() {
    echo -e "${BLUE}"
    echo "╔════════════════════════════════════════╗"
    echo "║     Dotfiles Setup & Installation     ║"
    echo "╔════════════════════════════════════════╗"
    echo -e "${NC}"

    detect_os
    install_homebrew
    install_required_tools
    install_omz_plugins
    install_core_tools
    install_fonts
    install_shell_enhancements
    install_cli_tools
    install_container_tools
    install_version_managers
    install_languages
    install_ai_tools
    install_ccmux_relay_skill
    install_pstack_skills
    install_macos_tools
    install_startup_apps
    install_tpm
    stow_dotfiles
    install_tmux_plugins
    install_herdr_nvim_plugin

    echo -e "\n${GREEN}╔════════════════════════════════════════╗"
    echo "║         Installation Complete!         ║"
    echo "╚════════════════════════════════════════╝${NC}"
    echo
    print_warning "Please restart your terminal or run: source ~/.zshrc"
    echo
    print_header "Optional manual installations:"
    echo "  - Nix: https://nixos.org/download.html"
    echo "  - pkgx: https://pkgx.sh/"
    echo "  - Fig: https://fig.io/"
    echo "  - LM Studio: https://lmstudio.ai/"
    echo "  - MeetingBar: brew install --cask meetingbar"
    echo
}

# Run main function
main
