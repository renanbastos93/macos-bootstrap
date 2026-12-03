# macos-bootstrap

[English](README.md) | **Português (Brasil)**

Provisiona um MacBook novo em um comando: Homebrew + todos os apps/CLIs, git + SSH/GitHub, zsh, preferências do macOS, Docker, Tailscale (VPN), Claude Code e o `.env`.

## TL;DR

```bash
# 1. clone este repo (ou copie a pasta) no Mac novo
git clone https://github.com/renanbastos93/macos-bootstrap.git && cd macos-bootstrap

# 2a. modo interativo (menu para escolher etapas)
./bootstrap.sh

# 2b. ou modo automático (instala tudo, sem perguntas)
./bootstrap.sh --auto

# 3. abra um terminal novo no final (carrega o ~/.zshrc atualizado)
```

> O script é **idempotente** — pode rodar de novo quantas vezes quiser. Itens já instalados são pulados.

## Como usar (passo a passo)

1. Copie/clone os arquivos do repo para uma pasta no Mac novo.
2. No terminal:

   ```bash
   cd pasta-do-setup
   chmod +x bootstrap.sh
   ./bootstrap.sh
   ```

3. Abra um terminal novo no final para carregar o `~/.zshrc` atualizado.

Ao rodar de forma interativa, abre um **menu** (via [`gum`](https://github.com/charmbracelet/gum)) onde você marca/desmarca cada etapa com a barra de espaço e confirma com Enter.

## Instalar tudo automaticamente (sem menu, sem perguntas)

A flag `--auto` pula o menu e instala **todas** as etapas (exceto `DO_MACOS`, que é opt-in) sem nenhuma pergunta:

```bash
./bootstrap.sh --auto
```

Em modo automático o script: instala o Homebrew, aplica o Brewfile inteiro, configura git/SSH/assinatura, zsh e Claude Code, e sobe o Docker — tudo sozinho. Ele **não** pede nome nem e-mail do git (reaproveita o `git config` atual), **pula** o `.env` (a menos que você passe `ENV_SOURCE`) e **não** faz login no GitHub/Tailscale (esses exigem você no navegador).

> Para incluir as preferências do macOS no modo automático: `DO_MACOS=true ./bootstrap.sh --auto`
> (vai pedir a senha de admin, que é inevitável).

`NONINTERACTIVE=1` tem o mesmo efeito de `--auto` e aceita os toggles `DO_*` para ligar/desligar etapas:

```bash
NONINTERACTIVE=1 GIT_NAME="Seu Nome" GIT_EMAIL="voce@exemplo.com" ENV_SOURCE="skip" ./bootstrap.sh
```

> **Atenção:** Docker e Tailscale instalam binários em `/usr/local/bin`, o que pede **senha de admin** — então mesmo no `--auto` o terminal pode parar uma vez pedindo a senha. Isso é do macOS, não dá pra evitar de forma desatendida.

## O que o script faz

| Etapa | O que acontece |
|-------|----------------|
| Pré-checagem | Detecta Apple Silicon/Intel e instala o Xcode Command Line Tools se faltar |
| Homebrew | Instala se não existir, ajusta o PATH e instala o `gum` (pro menu) |
| Brewfile | `brew bundle` com todos os apps, CLIs e extensões do VS Code |
| VS Code | Cria o atalho `code <path>` (symlink em `$(brew --prefix)/bin`, funciona em bash e zsh) e instala as extensões listadas no `Brewfile` (à prova de falha) |
| Git + SSH | Nome/email, gitignore global, aliases, chave `ed25519`, login no GitHub (`gh`, instalado aqui se o Brewfile não o trouxe), sobe a chave e ativa **assinatura SSH de commits** |
| Oh My Zsh | Instala o Oh My Zsh em `~/.oh-my-zsh` (instalador oficial, não interativo; não troca o shell nem sobrescreve o `~/.zshrc`) |
| zsh | Garante que o `~/.zshrc` carrega o Oh My Zsh e adiciona PATH (Go, pnpm, code), init de `zoxide`/`fzf` e aliases ao `~/.zshrc` |
| Claude Code | Copia/mescla `claude-code/settings.json` em `~/.claude/` (hooks de notificação) |
| Docker | Inicia o Docker Desktop e espera o daemon |
| Tailscale | Abre a app e roda `tailscale up` (login no navegador) |
| macOS | Aplica preferências do sistema (`macos.sh`) — **desligado por padrão** |
| .env | Copia de um caminho/repo privado para o destino do projeto |
| Verificação | Mostra uma tabela com a versão de cada ferramenta |

## Atalho `code <path>` no terminal

O setup **sempre** garante o comando `code` no terminal (bash e zsh), para você abrir qualquer pasta/arquivo direto:

```bash
code .                 # abre a pasta atual no VS Code
code ~/git/meu-projeto # abre um projeto
code arquivo.go        # abre um arquivo
```

Como funciona: o passo do VS Code cria um symlink do binário embutido do app
(`/Applications/Visual Studio Code.app/.../bin/code`) em `$(brew --prefix)/bin/code`,
que já está no `PATH`. Por isso o atalho funciona em qualquer shell, sem depender do
PATH do `~/.zshrc` nem de abrir o VS Code e rodar *"Shell Command: Install 'code' command in PATH"*.

> Se o VS Code ainda não estiver instalado na hora desse passo, o script avisa para abrir o app
> uma vez e rodar de novo (lembre que ele é idempotente).

## Arquivos do repo

```
bootstrap.sh           # Instalador interativo (menu gum) + modo sem perguntas
Brewfile               # CLIs, apps (casks) e extensões do VS Code — fonte única
macos.sh               # Preferências do macOS (defaults write) — curado
gitignore_global       # .gitignore global (vai pra ~/.gitignore_global)
claude-code/
  settings.json        # Settings do Claude Code (hooks de notificação)
README.md              # Documentação em inglês
README.pt-BR.md        # Documentação em português
```

## Variáveis configuráveis

Edite o topo do `bootstrap.sh` ou passe como variável de ambiente:

- `GIT_NAME`, `GIT_EMAIL` — identidade do git (vazio = reaproveita o `git config` atual; no modo interativo pergunta, já pré-preenchido, e valida o e-mail)
- `ENV_SOURCE` — origem do `.env` (use `skip` para pular esta etapa)
- `ENV_DEST` — destino do `.env`
- `NONINTERACTIVE=1` — pula o menu e usa os toggles abaixo
- `DO_BREW`, `DO_VSCODE`, `DO_GIT_SSH`, `DO_SIGNING`, `DO_OHMYZSH`, `DO_ZSH`, `DO_CLAUDE`, `DO_DOCKER`, `DO_TAILSCALE`, `DO_ENV` — `true`/`false` (padrão `true`)
- `DO_MACOS` — `true`/`false` (padrão **`false`**, porque altera o sistema)
- `BREWFILE` — caminho do Brewfile (padrão: ao lado do script)

## CLIs modernas incluídas

Além do essencial (git, gh, go, node, pnpm, jq, tree, wget), o `Brewfile` traz qualidade de vida no terminal:

- **ripgrep** (`rg`) — busca em conteúdo, turbo do grep
- **fd** — busca de arquivos, alternativa ao find
- **bat** — `cat` com syntax highlight
- **fzf** — fuzzy finder (Ctrl-R no histórico, Ctrl-T em arquivos)
- **zoxide** (`z`) — `cd` inteligente
- **lazygit** (`lg`) — TUI pro git
- **rtk** — proxy de CLI que reduz os tokens gastos por agentes de IA (ative no Claude Code com `rtk init -g`)
- **herdr** — multiplexador de agentes no terminal: mantém as sessões do Claude Code/Codex vivas, com sessões e worktrees por tarefa
- **gum** — menus/prompts bonitos (usado pelo próprio bootstrap)

## Preferências do macOS (`macos.sh`)

Conjunto curado: modo escuro, repetição de tecla rápida, Finder (extensões/path bar/lista), screenshots em `~/Screenshots`, Dock auto-hide, relógio com dia/AM-PM, idioma en+pt-BR e fuso `America/Sao_Paulo`. Roda só se você marcar no menu (ou `DO_MACOS=true`), e pede confirmação antes. Pode rodar isolado:

```bash
bash macos.sh
```

## Notas

- **Docker e Tailscale**: os casks linkam binários em `/usr/local/bin`, o que pede **senha de admin (sudo)**. Por isso rode o `bootstrap.sh`/`brew bundle` num terminal interativo, onde dá pra digitar a senha.
- **Tailscale**: na primeira instalação o macOS pode pedir para aprovar a extensão em *Ajustes → Privacidade e Segurança*.
- **Claude Code**: o merge preserva o seu `~/.claude/settings.json` existente — só substitui a chave `hooks`.
- **Assinatura de commits**: usamos **assinatura SSH** (não GPG) — reaproveita a `~/.ssh/id_ed25519`, registra a chave no GitHub também como *signing key* e configura `allowed_signers` pra verificação local. Ative/desative com `DO_SIGNING`. Para desligar pontualmente numa máquina: `git config --global commit.gpgsign false`.
- **`.env`**: o script só copia de um arquivo que você indicar; ele nunca contém segredos.

## Capturar TODAS as extensões do seu Mac atual

```bash
code --list-extensions | sed 's/^/vscode "/; s/$/"/'
```

Cada linha já sai no formato certo (`vscode "publisher.extensão"`) pra colar no `Brewfile`.
