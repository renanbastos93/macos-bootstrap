#!/usr/bin/env bash
#
# bootstrap.sh — setup de 1 comando para um MacBook novo
# ----------------------------------------------------------
# Instala Homebrew + tudo do Brewfile, configura git/SSH/GitHub, ajusta o zsh,
# aplica preferências do macOS, sobe Docker e Tailscale, configura o Claude Code
# e copia o .env. Valida tudo no fim.
#
# Uso (interativo — abre um menu pra escolher as etapas):
#   ./bootstrap.sh
#
# Uso (sem perguntas — ótimo pra CI ou re-rodar):
#   NONINTERACTIVE=1 GIT_NAME="Seu Nome" GIT_EMAIL="voce@exemplo.com" ENV_SOURCE=skip ./bootstrap.sh
#
# Tudo é idempotente: pode rodar de novo sem medo.
set -euo pipefail

# ===========================================================================
# CONFIG — ajuste aqui ou passe como variável de ambiente
# ===========================================================================
GIT_NAME="${GIT_NAME:-}"                       # nome no git (vazio = usa o atual ou pergunta)
GIT_EMAIL="${GIT_EMAIL:-}"                     # e-mail no git (vazio = usa o atual ou pergunta)

# De onde copiar o .env e para onde. Vazio = pergunta; "skip" = pula a etapa.
ENV_SOURCE="${ENV_SOURCE:-}"                    # ex: ~/secrets/api.env
ENV_DEST="${ENV_DEST:-}"                        # ex: ~/code/api/.env

# Liga/desliga etapas no modo SEM menu (true/false).
# No modo interativo, o menu do gum decide e estes valores são só o padrão pré-marcado.
DO_BREW="${DO_BREW:-true}"
DO_VSCODE="${DO_VSCODE:-true}"
DO_GIT_SSH="${DO_GIT_SSH:-true}"
DO_SIGNING="${DO_SIGNING:-true}"                # assinatura SSH de commits (reusa a chave)
DO_OHMYZSH="${DO_OHMYZSH:-true}"
DO_ZSH="${DO_ZSH:-true}"
DO_CLAUDE="${DO_CLAUDE:-true}"
DO_DOCKER="${DO_DOCKER:-true}"
DO_TAILSCALE="${DO_TAILSCALE:-true}"
DO_ENV="${DO_ENV:-true}"
DO_MACOS="${DO_MACOS:-false}"                   # mexe no sistema — desligado por padrão

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BREWFILE="${BREWFILE:-$SCRIPT_DIR/Brewfile}"

# ===========================================================================
# Helpers de log
# ===========================================================================
BOLD=$'\033[1m'; GREEN=$'\033[0;32m'; YELLOW=$'\033[0;33m'; RED=$'\033[0;31m'; BLUE=$'\033[0;34m'; NC=$'\033[0m'
step()  { printf "\n${BLUE}${BOLD}==> %s${NC}\n" "$1"; }
ok()    { printf "${GREEN}  ✓ %s${NC}\n" "$1"; }
warn()  { printf "${YELLOW}  ! %s${NC}\n" "$1"; }
err()   { printf "${RED}  ✗ %s${NC}\n" "$1"; }
have()  { command -v "$1" >/dev/null 2>&1; }

# Flags de linha de comando
AUTO=false
for arg in "$@"; do
  case "$arg" in
    --auto|-y|--yes) AUTO=true ;;
    --help|-h) echo "Uso: ./bootstrap.sh [--auto]  (--auto = instala tudo sem menu/perguntas)"; exit 0 ;;
  esac
done

# Modo interativo? (tem terminal, não foi forçado NONINTERACTIVE e não é --auto)
INTERACTIVE=true
if [[ ! -t 0 || "${NONINTERACTIVE:-}" == "1" || "$AUTO" == true ]]; then INTERACTIVE=false; fi
# Sem terminal/sem perguntas: se não definiram a origem do .env, pula a etapa
if [[ "$INTERACTIVE" == false && -z "$ENV_SOURCE" ]]; then ENV_SOURCE="skip"; fi

# Resultado da verificação final
declare -a CHECKS=()
check() { # check "nome" comando de versão...
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then
    CHECKS+=("ok|$name|$("$@" 2>&1 | head -n1)")
  else
    CHECKS+=("fail|$name|não encontrado")
  fi
}

# ===========================================================================
# 0. Pré-checagens
# ===========================================================================
step "Pré-checagens"
if [[ "$(uname -s)" != "Darwin" ]]; then
  err "Este script é só para macOS."; exit 1
fi

ARCH="$(uname -m)"
if [[ "$ARCH" == "arm64" ]]; then BREW_PREFIX="/opt/homebrew"; else BREW_PREFIX="/usr/local"; fi
ok "macOS $(sw_vers -productVersion) ($ARCH) — Homebrew em $BREW_PREFIX"

if ! xcode-select -p >/dev/null 2>&1; then
  warn "Command Line Tools não instalado. Abrindo instalador da Apple..."
  xcode-select --install || true
  warn "Conclua a instalação na janela que abriu e rode o script de novo."
  exit 1
fi
ok "Xcode Command Line Tools presente"

# ===========================================================================
# 1. Homebrew (+ gum, pro menu interativo)
# ===========================================================================
step "Homebrew"
if ! have brew; then
  warn "Instalando Homebrew..."
  NONINTERACTIVE=1 /bin/bash -c \
    "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$("$BREW_PREFIX/bin/brew" shellenv)"
ok "brew $(brew --version | head -n1 | awk '{print $2}')"

# gum é o que desenha o menu. Só precisamos dele cedo no modo interativo.
if [[ "$INTERACTIVE" == true ]] && ! have gum; then
  warn "Instalando gum (menu interativo)..."
  brew install gum >/dev/null 2>&1 || warn "Não consegui instalar o gum — seguindo sem menu."
fi

# ===========================================================================
# Definição das etapas (funções)
# ===========================================================================
step_brew() {
  step "Instalando pacotes do Brewfile"
  [[ -f "$BREWFILE" ]] || { err "Brewfile não encontrado em $BREWFILE"; return; }
  brew update
  if brew bundle --file="$BREWFILE"; then
    ok "Brewfile aplicado"
  else
    warn "Alguns itens falharam — veja os avisos acima (o passo de extensões garante o VS Code)."
  fi
}

step_vscode() {
  step "VS Code (atalho 'code' + extensões)"

  local VSCODE_BIN="/Applications/Visual Studio Code.app/Contents/Resources/app/bin"
  local code_src="$VSCODE_BIN/code"

  # Garante o atalho 'code <path>' em qualquer shell (bash e zsh), sem depender
  # do PATH do ~/.zshrc: cria um symlink em $BREW_PREFIX/bin (já no PATH).
  if [[ -x "$code_src" ]]; then
    local code_link="$BREW_PREFIX/bin/code"
    if [[ "$(readlink "$code_link" 2>/dev/null)" == "$code_src" ]]; then
      ok "atalho 'code' já instalado em $code_link"
    elif ln -sf "$code_src" "$code_link" 2>/dev/null; then
      ok "atalho 'code' instalado em $code_link"
    else
      warn "sem permissão para criar $code_link — usando PATH temporário"
    fi
    export PATH="$VSCODE_BIN:$PATH"
  fi

  if ! have code; then
    warn "Comando 'code' não encontrado. Abra o VS Code uma vez e rode o script de novo."; return
  fi
  local installed_exts; installed_exts="$(code --list-extensions 2>/dev/null || true)"
  while IFS= read -r ext; do
    [[ -z "$ext" ]] && continue
    if grep -qix "$ext" <<< "$installed_exts"; then
      ok "$ext (já instalada)"
    elif code --install-extension "$ext" --force >/dev/null 2>&1; then
      ok "$ext"
    else
      warn "falhou: $ext"
    fi
  done < <(grep '^vscode "' "$BREWFILE" | sed -E 's/^vscode "([^"]+)".*/\1/')
}

# Pergunta um valor ao usuário, pré-preenchido com o padrão (gum se houver, senão read).
# Uso: ask "Rótulo" "padrão" "placeholder"  → imprime a resposta (ou o padrão, se Enter)
ask() {
  local label="$1" default="$2" placeholder="$3" answer
  if have gum; then
    answer="$(gum input --prompt "$label: " --value "$default" --placeholder "$placeholder")"
  elif [[ -n "$default" ]]; then
    read -r -p "  $label [$default]: " answer
  else
    read -r -p "  $label (ex: $placeholder): " answer
  fi
  printf '%s' "${answer:-$default}"
}

is_email() { [[ "$1" =~ ^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$ ]]; }

step_git() {
  step "Git, SSH, GitHub e gitignore global"

  # --- git config (nome/email) ---
  # Ordem: variável de ambiente > o que já está no git > pergunta (modo interativo).
  local cur_name cur_email
  cur_name="$(git config --global user.name 2>/dev/null || true)"
  cur_email="$(git config --global user.email 2>/dev/null || true)"
  if [[ "$INTERACTIVE" == true ]]; then
    [[ -z "$GIT_NAME" ]] && GIT_NAME="$(ask "Seu nome para o git" "$cur_name" "Seu Nome")"
    until is_email "$GIT_EMAIL"; do
      [[ -n "$GIT_EMAIL" ]] && warn "E-mail inválido: $GIT_EMAIL"
      GIT_EMAIL="$(ask "Seu e-mail para o git" "${GIT_EMAIL:-$cur_email}" "voce@exemplo.com")"
    done
  else
    GIT_NAME="${GIT_NAME:-$cur_name}"
    GIT_EMAIL="${GIT_EMAIL:-$cur_email}"
    [[ -z "$GIT_NAME" ]]  && warn "GIT_NAME não definido — user.name não configurado."
    if [[ -n "$GIT_EMAIL" ]] && ! is_email "$GIT_EMAIL"; then
      warn "GIT_EMAIL inválido ($GIT_EMAIL) — user.email não configurado."; GIT_EMAIL=""
    elif [[ -z "$GIT_EMAIL" ]]; then
      warn "GIT_EMAIL não definido — user.email não configurado."
    fi
  fi
  [[ -n "$GIT_NAME" ]]  && git config --global user.name  "$GIT_NAME"
  [[ -n "$GIT_EMAIL" ]] && git config --global user.email "$GIT_EMAIL"
  git config --global init.defaultBranch main
  git config --global pull.rebase true
  git config --global push.autoSetupRemote true
  git config --global fetch.prune true
  git config --global core.editor "vim"   # editor do git (commit/rebase) — independe de $EDITOR

  # --- gitignore global ---
  local gi_src="$SCRIPT_DIR/gitignore_global"
  if [[ -f "$gi_src" ]]; then
    cp "$gi_src" "$HOME/.gitignore_global"
    git config --global core.excludesfile "$HOME/.gitignore_global"
    ok "gitignore global instalado em ~/.gitignore_global"
  fi

  # --- aliases de git ---
  git config --global alias.st  "status -sb"
  git config --global alias.co  "checkout"
  git config --global alias.br  "branch"
  git config --global alias.ci  "commit"
  git config --global alias.last "log -1 HEAD"
  git config --global alias.lg  "log --graph --oneline --decorate --all"
  git config --global alias.unstage "reset HEAD --"
  ok "git config: $(git config --global user.name) <$(git config --global user.email)> + aliases"

  # --- chave SSH (ed25519) ---
  local SSH_KEY="$HOME/.ssh/id_ed25519"
  if [[ ! -f "$SSH_KEY" ]]; then
    mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
    ssh-keygen -t ed25519 -C "$GIT_EMAIL" -f "$SSH_KEY" -N ""
    ok "Chave SSH criada"
  else
    ok "Chave SSH já existe"
  fi

  # --- ssh config + agent (Keychain do macOS) ---
  local SSH_CFG="$HOME/.ssh/config"
  if ! grep -q "github.com" "$SSH_CFG" 2>/dev/null; then
    cat >> "$SSH_CFG" <<EOF
Host github.com
  AddKeysToAgent yes
  UseKeychain yes
  IdentityFile $SSH_KEY
EOF
    chmod 600 "$SSH_CFG"
  fi
  eval "$(ssh-agent -s)" >/dev/null 2>&1 || true
  ssh-add --apple-use-keychain "$SSH_KEY" >/dev/null 2>&1 || ssh-add "$SSH_KEY" >/dev/null 2>&1 || true

  # --- GitHub: login + sobe a chave ---
  # Garante o gh mesmo se o Brewfile falhou ou foi pulado (DO_BREW=false)
  if ! have gh; then
    warn "Instalando gh (GitHub CLI)..."
    brew install gh >/dev/null 2>&1 || warn "Não consegui instalar o gh — login no GitHub e envio da chave pulados."
  fi
  if have gh; then
    if ! gh auth status >/dev/null 2>&1; then
      if [[ "$INTERACTIVE" == true ]]; then
        warn "Abrindo login do GitHub (siga as instruções)..."
        gh auth login -p ssh -h github.com || warn "Login não concluído — rode 'gh auth login' depois."
      else
        warn "GitHub não autenticado — modo automático pula o login. Rode 'gh auth login' depois."
      fi
    fi
    if gh auth status >/dev/null 2>&1; then
      if ! gh ssh-key list 2>/dev/null | grep -q "$(awk '{print $2}' "${SSH_KEY}.pub")"; then
        gh ssh-key add "${SSH_KEY}.pub" -t "$(scutil --get ComputerName 2>/dev/null || hostname)" \
          && ok "Chave SSH enviada ao GitHub" || warn "Não consegui subir a chave automaticamente."
      else
        ok "Chave SSH já cadastrada no GitHub"
      fi
    fi
  fi
  pbcopy < "${SSH_KEY}.pub" 2>/dev/null && ok "Chave pública copiada para a área de transferência" || true

  # --- Assinatura de commits via SSH (reaproveita a chave ed25519 acima) ---
  if [[ "$DO_SIGNING" == "true" ]]; then
    git config --global gpg.format ssh
    git config --global user.signingkey "${SSH_KEY}.pub"
    git config --global commit.gpgsign true
    git config --global tag.gpgsign true
    # allowed_signers: permite verificar assinaturas localmente (git log --show-signature)
    local ALLOWED="$HOME/.config/git/allowed_signers"
    mkdir -p "$(dirname "$ALLOWED")"
    local pubkey; pubkey="$(cat "${SSH_KEY}.pub")"
    if [[ -z "$GIT_EMAIL" ]]; then
      warn "GIT_EMAIL vazio — allowed_signers não atualizado."
    elif ! grep -qsF "$pubkey" "$ALLOWED" 2>/dev/null; then
      printf '%s %s\n' "$GIT_EMAIL" "$pubkey" >> "$ALLOWED"
    fi
    git config --global gpg.ssh.allowedSignersFile "$ALLOWED"
    # Registra a mesma chave como "signing key" no GitHub (idempotente: ignora se já existe)
    if have gh && gh auth status >/dev/null 2>&1; then
      gh ssh-key add "${SSH_KEY}.pub" --type signing \
        -t "$(scutil --get ComputerName 2>/dev/null || hostname) (signing)" >/dev/null 2>&1 \
        && ok "Chave de assinatura registrada no GitHub" \
        || warn "Chave de assinatura: já existe no GitHub ou não foi possível registrar."
    fi
    ok "Assinatura SSH de commits ativada (commit.gpgsign + tag.gpgsign)"
  fi
}

step_ohmyzsh() {
  step "Oh My Zsh"
  if [[ -d "$HOME/.oh-my-zsh" ]]; then
    ok "Oh My Zsh já instalado (pulando)"; return
  fi
  # Baixa antes de executar: se o curl falhar, não roda um 'sh -c ""' vazio que "passa".
  local installer
  if ! installer="$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"; then
    warn "Não consegui baixar o instalador do Oh My Zsh — rode o script de novo depois."; return
  fi
  # Não interativo: não troca o shell, não abre o zsh e preserva o ~/.zshrc existente
  if RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$installer" "" --unattended; then
    ok "Oh My Zsh instalado em ~/.oh-my-zsh"
  else
    warn "Falha ao instalar o Oh My Zsh — veja os avisos acima."
  fi
}

step_zsh() {
  step "Configurando zsh"
  local ZSHRC="$HOME/.zshrc"
  touch "$ZSHRC"

  # Oh My Zsh: o macOS (ou o instalador com KEEP_ZSHRC=yes) pode deixar um ~/.zshrc
  # que não carrega o framework. Checa pelo conteúdo e, se faltar, insere no TOPO,
  # antes das customizações abaixo (que assim têm precedência sobre os aliases do OMZ).
  if grep -q "oh-my-zsh.sh" "$ZSHRC"; then
    ok "Oh My Zsh já carregado no ~/.zshrc"
  else
    local tmp; tmp="$(mktemp)"
    {
      cat <<'EOF'
# >>> oh-my-zsh >>>
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
plugins=(git)
[[ -f "$ZSH/oh-my-zsh.sh" ]] && source "$ZSH/oh-my-zsh.sh"
# <<< oh-my-zsh <<<

EOF
      cat "$ZSHRC"
    } > "$tmp"
    # 'cat >' em vez de 'mv' preserva permissões e symlinks (ex.: dotfiles)
    cat "$tmp" > "$ZSHRC" && rm -f "$tmp"
    ok "Oh My Zsh adicionado ao topo do ~/.zshrc"
  fi

  if grep -q ">>> macos-bootstrap >>>" "$ZSHRC"; then
    ok "zsh (~/.zshrc) já configurado (pulando)"; return
  fi
  cat >> "$ZSHRC" <<EOF

# >>> macos-bootstrap >>>
# Homebrew
eval "\$($BREW_PREFIX/bin/brew shellenv)"
# Go
export GOPATH="\$HOME/go"
export PATH="\$GOPATH/bin:\$PATH"
# pnpm
export PNPM_HOME="\$HOME/Library/pnpm"
export PATH="\$PNPM_HOME:\$PATH"
# VS Code CLI (comando 'code')
export PATH="/Applications/Visual Studio Code.app/Contents/Resources/app/bin:\$PATH"
# zoxide (cd inteligente, comando 'z') — ativa se instalado
command -v zoxide >/dev/null 2>&1 && eval "\$(zoxide init zsh)"
# fzf (Ctrl-R no histórico, Ctrl-T em arquivos) — ativa se instalado
command -v fzf >/dev/null 2>&1 && source <(fzf --zsh) 2>/dev/null || true
# Aliases úteis
alias ll='ls -lah'
alias gs='git status'
alias gp='git pull'
alias gco='git checkout'
alias dc='docker compose'
alias ts='tailscale'
alias lg='lazygit'
alias cat='bat --paging=never'
# <<< macos-bootstrap <<<
EOF
  ok "Bloco adicionado ao ~/.zshrc"
}

step_claude() {
  step "Claude Code (settings/hooks)"
  local src="$SCRIPT_DIR/claude-code/settings.json"
  [[ -f "$src" ]] || { warn "claude-code/settings.json não encontrado"; return; }
  mkdir -p "$HOME/.claude"
  local dst="$HOME/.claude/settings.json"
  if [[ -f "$dst" ]]; then
    # Mescla SÓ os hooks, preservando o resto do seu settings.json
    local tmp; tmp="$(mktemp)"
    if python3 - "$dst" "$src" "$tmp" <<'PY'
import json, sys
dst, src, out = sys.argv[1], sys.argv[2], sys.argv[3]
with open(dst) as f: existing = json.load(f)
with open(src) as f: incoming = json.load(f)
existing["hooks"] = incoming.get("hooks", existing.get("hooks", {}))
with open(out, "w") as f: json.dump(existing, f, indent=2, ensure_ascii=False)
PY
    then mv "$tmp" "$dst"; ok "Hooks mesclados no ~/.claude/settings.json existente"
    else rm -f "$tmp"; warn "Não consegui mesclar — settings.json mantido como estava"
    fi
  else
    cp "$src" "$dst" && ok "settings.json copiado para ~/.claude/"
  fi
}

step_docker() {
  step "Docker Desktop"
  if [[ -d "/Applications/Docker.app" ]]; then
    open -a Docker || true
    warn "Aguardando o daemon do Docker subir (até 90s)..."
    for _ in $(seq 1 45); do docker info >/dev/null 2>&1 && break; sleep 2; done
    if docker info >/dev/null 2>&1; then ok "Docker rodando"; else warn "Docker ainda iniciando — verifique a app."; fi
  else
    warn "Docker.app não encontrado (o brew bundle pode ter falhado)."
  fi
}

step_tailscale() {
  step "Tailscale (VPN)"
  local TS_BIN=""
  if have tailscale; then TS_BIN="tailscale"
  elif [[ -x "/usr/local/bin/tailscale" ]]; then TS_BIN="/usr/local/bin/tailscale"
  elif [[ -x "/Applications/Tailscale.app/Contents/MacOS/Tailscale" ]]; then
    TS_BIN="/Applications/Tailscale.app/Contents/MacOS/Tailscale"
  fi
  [[ -d "/Applications/Tailscale.app" ]] && open -a Tailscale || true
  if [[ -n "$TS_BIN" ]]; then
    if "$TS_BIN" status >/dev/null 2>&1; then
      ok "Tailscale já conectado"
    elif [[ "$INTERACTIVE" == true ]]; then
      warn "Conectando à VPN (pode abrir o navegador para login)..."
      "$TS_BIN" up || warn "Faça login na janela do Tailscale e rode 'tailscale up' se precisar."
    else
      warn "Tailscale instalado — abra a app e faça login (modo automático não conecta sozinho)."
    fi
  else
    warn "CLI do Tailscale não encontrado — abra a app e faça login manualmente."
  fi
}

step_macos() {
  step "Preferências do macOS"
  local script="$SCRIPT_DIR/macos.sh"
  [[ -f "$script" ]] || { warn "macos.sh não encontrado"; return; }
  if [[ "$INTERACTIVE" == true ]] && have gum; then
    gum confirm "Isto altera preferências do sistema (Finder, Dock, teclado, fuso...). Continuar?" \
      || { warn "Preferências do macOS puladas"; return; }
  fi
  if bash "$script"; then ok "Preferências do macOS aplicadas"; else warn "Algumas preferências falharam"; fi
}

step_env() {
  step "Arquivo .env"
  if [[ "$ENV_SOURCE" == "skip" ]]; then warn "Cópia do .env pulada (ENV_SOURCE=skip)."; return; fi
  if [[ -z "$ENV_SOURCE" ]]; then
    [[ "$INTERACTIVE" == true ]] || { warn "ENV_SOURCE não definido — pulando .env."; return; }
    read -r -p "  Caminho de ORIGEM do .env (Enter para pular): " ENV_SOURCE
  fi
  [[ -z "$ENV_SOURCE" ]] && { warn "Nenhuma origem informada — pulando."; return; }
  ENV_SOURCE="${ENV_SOURCE/#\~/$HOME}"
  if [[ -z "$ENV_DEST" ]]; then
    [[ "$INTERACTIVE" == true ]] || { warn "ENV_DEST não definido — pulando .env."; return; }
    read -r -p "  Caminho de DESTINO (ex: ~/code/api/.env): " ENV_DEST
  fi
  ENV_DEST="${ENV_DEST/#\~/$HOME}"
  if [[ -f "$ENV_SOURCE" && -n "$ENV_DEST" ]]; then
    mkdir -p "$(dirname "$ENV_DEST")"
    cp "$ENV_SOURCE" "$ENV_DEST" && ok ".env copiado para $ENV_DEST"
  else
    warn "Origem inválida ou destino vazio — copie o .env manualmente."
  fi
}

# ===========================================================================
# 2. Seleção de etapas (menu gum no modo interativo; senão, toggles DO_*)
# ===========================================================================
# Catálogo: chave -> rótulo
declare -a STEP_KEYS=(brew vscode git ohmyzsh zsh claude docker tailscale macos env)
label_for() {
  case "$1" in
    brew)      echo "Pacotes do Brewfile (CLIs + apps)";;
    vscode)    echo "VS Code (atalho 'code' + extensões)";;
    git)       echo "Git, SSH, GitHub + gitignore global";;
    ohmyzsh)   echo "Instalar Oh My Zsh";;
    zsh)       echo "Configurar zsh (PATH + aliases)";;
    claude)    echo "Claude Code (settings/hooks)";;
    docker)    echo "Iniciar Docker Desktop";;
    tailscale) echo "Tailscale (VPN)";;
    macos)     echo "Preferências do macOS (altera o sistema)";;
    env)       echo "Copiar .env do projeto";;
  esac
}
default_on() { # 1 = pré-marcado no menu / roda no modo não-interativo
  case "$1" in
    brew)      [[ "$DO_BREW" == true ]];;
    vscode)    [[ "$DO_VSCODE" == true ]];;
    git)       [[ "$DO_GIT_SSH" == true ]];;
    ohmyzsh)   [[ "$DO_OHMYZSH" == true ]];;
    zsh)       [[ "$DO_ZSH" == true ]];;
    claude)    [[ "$DO_CLAUDE" == true ]];;
    docker)    [[ "$DO_DOCKER" == true ]];;
    tailscale) [[ "$DO_TAILSCALE" == true ]];;
    macos)     [[ "$DO_MACOS" == true ]];;
    env)       [[ "$DO_ENV" == true ]];;
  esac
}

declare -a RUN=()
if [[ "$INTERACTIVE" == true ]] && have gum; then
  # Monta lista de rótulos e os pré-selecionados
  declare -a LABELS=() PRE=()
  for k in "${STEP_KEYS[@]}"; do
    LABELS+=("$(label_for "$k")")
    default_on "$k" && PRE+=("$(label_for "$k")")
  done
  preselected="$(IFS=,; echo "${PRE[*]}")"
  step "Escolha o que instalar/configurar"
  SELECTION="$(gum choose --no-limit --height 12 --selected "$preselected" "${LABELS[@]}" || true)"
  # Mapeia rótulos escolhidos de volta pras chaves
  while IFS= read -r sel; do
    [[ -z "$sel" ]] && continue
    for k in "${STEP_KEYS[@]}"; do
      [[ "$(label_for "$k")" == "$sel" ]] && RUN+=("$k")
    done
  done <<< "$SELECTION"
else
  for k in "${STEP_KEYS[@]}"; do default_on "$k" && RUN+=("$k"); done
fi

# ===========================================================================
# 3. Executa as etapas selecionadas (na ordem do catálogo)
# ===========================================================================
in_run() { local x; for x in "${RUN[@]:-}"; do [[ "$x" == "$1" ]] && return 0; done; return 1; }
for k in "${STEP_KEYS[@]}"; do
  in_run "$k" || continue
  case "$k" in
    brew)      step_brew ;;
    vscode)    step_vscode ;;
    git)       step_git ;;
    ohmyzsh)   step_ohmyzsh ;;
    zsh)       step_zsh ;;
    claude)    step_claude ;;
    docker)    step_docker ;;
    tailscale) step_tailscale ;;
    macos)     step_macos ;;
    env)       step_env ;;
  esac
done

# ===========================================================================
# 4. Verificação final
# ===========================================================================
step "Verificação final"
check "git"        git --version
check "gh"         gh --version
check "go"         go version
check "node"       node --version
check "pnpm"       pnpm --version
check "jq"         jq --version
check "tree"       tree --version
check "wget"       wget --version
check "rg"         rg --version
check "fzf"        fzf --version
check "lazygit"    lazygit --version
check "rtk"        rtk --version
check "herdr"      herdr --version
check "docker"     docker --version
check "claude"     claude --version
have tailscale && check "tailscale" tailscale --version
[[ -d "$HOME/.oh-my-zsh" ]] && CHECKS+=("ok|Oh My Zsh|instalado") || CHECKS+=("fail|Oh My Zsh|ausente")
[[ -d "/Applications/Visual Studio Code.app" ]] && CHECKS+=("ok|VS Code|instalado") || CHECKS+=("fail|VS Code|ausente")
have code && CHECKS+=("ok|code (atalho)|$(command -v code)") || CHECKS+=("fail|code (atalho)|ausente")
[[ -d "/Applications/DBeaver.app" ]] && CHECKS+=("ok|DBeaver|instalado") || CHECKS+=("fail|DBeaver|ausente")
[[ -d "/Applications/Claude.app" ]] && CHECKS+=("ok|Claude app|instalado") || CHECKS+=("fail|Claude app|ausente")
[[ -d "/Applications/Postman.app" ]] && CHECKS+=("ok|Postman|instalado") || CHECKS+=("fail|Postman|ausente")

printf "\n  %-14s %s\n" "FERRAMENTA" "STATUS"
printf "  %-14s %s\n" "----------" "------"
fail_count=0
for line in "${CHECKS[@]}"; do
  IFS='|' read -r status name detail <<< "$line"
  if [[ "$status" == "ok" ]]; then
    printf "  ${GREEN}%-14s ✓ %s${NC}\n" "$name" "$detail"
  else
    printf "  ${RED}%-14s ✗ %s${NC}\n" "$name" "$detail"
    fail_count=$((fail_count+1))
  fi
done

echo
if [[ "$fail_count" -eq 0 ]]; then
  ok "Tudo pronto! 🎉  Abra um novo terminal para carregar o zsh atualizado."
else
  warn "$fail_count item(ns) com problema. Rode o script de novo ou veja os avisos acima."
fi
