# Brewfile — MacBook setup
# Usage: brew bundle --file=Brewfile   (bootstrap.sh already does this for you)
# Cask names checked in Jun 2026 (docker-desktop and tailscale-app are the current names).

# ---------------------------------------------------------------------------
# CLI / terminal tools
# ---------------------------------------------------------------------------
brew "git"            # version control
brew "git-lfs"        # large files in git
brew "gh"             # GitHub CLI (auth, PRs, etc.)
brew "go"             # Go language
brew "node"           # Node.js
brew "pnpm"           # JS package manager
brew "jq"             # process JSON in the terminal
brew "tree"           # show directory trees
brew "wget"           # downloads from the terminal

# ---------------------------------------------------------------------------
# Modern CLIs (quality of life) — used by the bootstrap and day to day
# ---------------------------------------------------------------------------
brew "gum"            # nice terminal menus/prompts (used by the bootstrap)
brew "ripgrep"        # search file contents (rg) — grep on steroids
brew "fd"             # find files by name — a friendlier find
brew "bat"            # cat with syntax highlighting and paging
brew "fzf"            # fuzzy finder (Ctrl-R for history, Ctrl-T for files)
brew "zoxide"         # smart cd ('z' learns your directories)
brew "lazygit"        # git TUI (commits, branches, stash, visually)
brew "rtk"            # CLI proxy that cuts the tokens AI agents spend (Claude Code)
brew "herdr"          # terminal agent multiplexer (persistent Claude Code/Codex sessions)

# ---------------------------------------------------------------------------
# Apps (casks)
# ---------------------------------------------------------------------------
cask "visual-studio-code"   # editor
cask "claude"               # Claude desktop
cask "claude-code"          # Claude Code CLI (binary: claude)
cask "tailscale-app"        # mesh VPN (CLI at /usr/local/bin/tailscale)
cask "dbeaver-community"    # database client (Postgres)
cask "docker-desktop"       # containers
cask "postman"              # API client (requests, collections, environments)
cask "slack"                # team chat

# ---------------------------------------------------------------------------
# VS Code extensions
# ---------------------------------------------------------------------------
vscode "golang.go"
vscode "anthropic.claude-code"
vscode "eamodio.gitlens"
vscode "github.vscode-github-actions"
vscode "ms-azuretools.vscode-containers"
vscode "ms-vscode-remote.remote-containers"
vscode "ms-ossdata.vscode-pgsql"
vscode "redhat.vscode-yaml"
