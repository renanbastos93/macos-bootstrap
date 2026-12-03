# Brewfile — setup de MacBook
# Uso: brew bundle --file=Brewfile   (o bootstrap.sh já faz isso por você)
# Nomes de cask verificados em jun/2026 (docker-desktop e tailscale-app são os nomes atuais).

# ---------------------------------------------------------------------------
# CLI / ferramentas de terminal
# ---------------------------------------------------------------------------
brew "git"            # controle de versão
brew "git-lfs"        # arquivos grandes no git
brew "gh"             # GitHub CLI (auth, PRs, etc.)
brew "go"             # linguagem Go
brew "node"           # Node.js
brew "pnpm"           # gerenciador de pacotes JS
brew "jq"             # processar JSON no terminal
brew "tree"           # visualizar árvore de diretórios
brew "wget"           # download via terminal

# ---------------------------------------------------------------------------
# CLI modernas (qualidade de vida) — usadas pelo bootstrap e no dia a dia
# ---------------------------------------------------------------------------
brew "gum"            # menus/prompts bonitos no terminal (bootstrap usa)
brew "ripgrep"        # busca em conteúdo de arquivos (rg) — turbo do grep
brew "fd"             # busca de arquivos por nome — alternativa ao find
brew "bat"            # cat com syntax highlight e paginação
brew "fzf"            # fuzzy finder (Ctrl-R no histórico, Ctrl-T em arquivos)
brew "zoxide"         # cd inteligente (comando 'z' aprende seus diretórios)
brew "lazygit"        # TUI pro git (commits, branches, stash visualmente)
brew "rtk"            # proxy de CLI que reduz tokens gastos por agentes de IA (Claude Code)
brew "herdr"          # multiplexador de agentes no terminal (sessões persistentes do Claude Code/Codex)

# ---------------------------------------------------------------------------
# Apps (casks)
# ---------------------------------------------------------------------------
cask "visual-studio-code"   # editor
cask "claude"               # Claude desktop
cask "claude-code"          # Claude Code CLI (binário: claude)
cask "tailscale-app"        # VPN mesh (CLI em /usr/local/bin/tailscale)
cask "dbeaver-community"    # cliente de banco (Postgres)
cask "docker-desktop"       # containers
cask "postman"              # cliente de APIs (requests, collections, ambientes)

# ---------------------------------------------------------------------------
# Extensões do VS Code
# ---------------------------------------------------------------------------
vscode "golang.go"
vscode "anthropic.claude-code"
vscode "eamodio.gitlens"
vscode "github.vscode-github-actions"
vscode "ms-azuretools.vscode-containers"
vscode "ms-vscode-remote.remote-containers"
vscode "ms-ossdata.vscode-pgsql"
vscode "redhat.vscode-yaml"
# Team communication and collaboration software
cask "slack"
