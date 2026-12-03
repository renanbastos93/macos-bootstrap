# macos-bootstrap

**English** | [Português (Brasil)](README.pt-BR.md)

Set up a new MacBook with one command: Homebrew plus all your apps and CLIs, git + SSH/GitHub, zsh, macOS preferences, Docker, Tailscale (VPN), Claude Code, and your `.env`.

## TL;DR

```bash
# 1. clone this repo (or copy the folder) on the new Mac
git clone https://github.com/renanbastos93/macos-bootstrap.git && cd macos-bootstrap

# 2a. interactive mode (menu to pick the steps)
./bootstrap.sh

# 2b. or automatic mode (installs everything, no questions)
./bootstrap.sh --auto

# 3. open a new terminal when it's done (loads the updated ~/.zshrc)
```

> The script is **idempotent**: run it as many times as you like. Anything already installed is skipped.

## How to use (step by step)

1. Clone or copy the repo files to a folder on the new Mac.
2. In the terminal:

   ```bash
   cd macos-bootstrap
   chmod +x bootstrap.sh
   ./bootstrap.sh
   ```

3. Open a new terminal at the end to load the updated `~/.zshrc`.

When run interactively, it opens a **menu** (powered by [`gum`](https://github.com/charmbracelet/gum)) where you toggle each step with the space bar and confirm with Enter.

## Install everything automatically (no menu, no questions)

The `--auto` flag skips the menu and runs **every** step (except `DO_MACOS`, which is opt-in) without asking anything:

```bash
./bootstrap.sh --auto
```

In automatic mode the script installs Homebrew, applies the whole Brewfile, sets up git/SSH/commit signing, zsh and Claude Code, and starts Docker, all on its own. It does **not** ask for your git name or email (it reuses your current `git config`), it **skips** the `.env` step (unless you pass `ENV_SOURCE`), and it does **not** sign you in to GitHub or Tailscale (those need you in the browser).

> To include the macOS preferences in automatic mode: `DO_MACOS=true ./bootstrap.sh --auto`
> (it will ask for your admin password; there's no way around that).

`NONINTERACTIVE=1` works the same as `--auto` and honors the `DO_*` toggles to turn steps on or off:

```bash
NONINTERACTIVE=1 GIT_NAME="Your Name" GIT_EMAIL="you@example.com" ENV_SOURCE="skip" ./bootstrap.sh
```

> **Heads-up:** Docker and Tailscale install binaries into `/usr/local/bin`, which requires your **admin password**. So even with `--auto` the terminal may stop once to ask for it. That's macOS behavior and can't be avoided in an unattended run.

## What the script does

| Step | What happens |
|------|--------------|
| Pre-check | Detects Apple Silicon vs. Intel and installs the Xcode Command Line Tools if missing |
| Homebrew | Installs it if missing, fixes the PATH, and installs `gum` (for the menu) |
| Brewfile | `brew bundle` with all the apps, CLIs, and VS Code extensions |
| VS Code | Creates the `code <path>` shortcut (symlink in `$(brew --prefix)/bin`, works in bash and zsh) and installs the extensions listed in the `Brewfile` (failure-tolerant) |
| Git + SSH | Name/email (asked interactively, prefilled from your current `git config`, email validated), global gitignore, aliases, `ed25519` key, GitHub login (`gh`, installed here if the Brewfile didn't bring it), uploads the key, and enables **SSH commit signing** |
| Oh My Zsh | Installs Oh My Zsh into `~/.oh-my-zsh` (official installer, non-interactive; doesn't change your shell or overwrite `~/.zshrc`) |
| zsh | Makes sure `~/.zshrc` loads Oh My Zsh and appends PATH entries (Go, pnpm, code), `zoxide`/`fzf` init, and aliases |
| Claude Code | Copies/merges `claude-code/settings.json` into `~/.claude/` (notification hooks) |
| Docker | Starts Docker Desktop and waits for the daemon |
| Tailscale | Opens the app and runs `tailscale up` (browser login) |
| macOS | Applies system preferences (`macos.sh`), **off by default** |
| .env | Copies it from a path or private repo to your project's destination |
| Verification | Prints a table with each tool's version |

## The `code <path>` shortcut

The setup **always** makes sure the `code` command works in the terminal (bash and zsh), so you can open any folder or file directly:

```bash
code .                  # open the current folder in VS Code
code ~/git/my-project   # open a project
code file.go            # open a file
```

How it works: the VS Code step symlinks the app's bundled binary
(`/Applications/Visual Studio Code.app/.../bin/code`) into `$(brew --prefix)/bin/code`,
which is already on your `PATH`. That's why the shortcut works in any shell, without relying on
the `~/.zshrc` PATH or on opening VS Code and running *"Shell Command: Install 'code' command in PATH"*.

> If VS Code isn't installed yet when this step runs, the script tells you to open the app
> once and run it again (remember, it's idempotent).

## Repo layout

```
bootstrap.sh           # Interactive installer (gum menu) + no-questions mode
Brewfile               # CLIs, apps (casks), and VS Code extensions — single source of truth
macos.sh               # macOS preferences (defaults write) — curated
gitignore_global       # Global .gitignore (goes to ~/.gitignore_global)
claude-code/
  settings.json        # Claude Code settings (notification hooks)
README.md              # English docs
README.pt-BR.md        # Portuguese (Brazil) docs
```

## Configuration

Edit the top of `bootstrap.sh` or pass these as environment variables:

- `GIT_NAME`, `GIT_EMAIL` — your git identity (empty = reuse the current `git config`; in interactive mode it asks, prefilled, and validates the email)
- `ENV_SOURCE` — where to copy the `.env` from (use `skip` to skip this step)
- `ENV_DEST` — where to copy the `.env` to
- `NONINTERACTIVE=1` — skips the menu and uses the toggles below
- `DO_BREW`, `DO_VSCODE`, `DO_GIT_SSH`, `DO_SIGNING`, `DO_OHMYZSH`, `DO_ZSH`, `DO_CLAUDE`, `DO_DOCKER`, `DO_TAILSCALE`, `DO_ENV` — `true`/`false` (default `true`)
- `DO_MACOS` — `true`/`false` (default **`false`**, since it changes system settings)
- `BREWFILE` — path to the Brewfile (default: next to the script)

## Modern CLIs included

Beyond the essentials (git, gh, go, node, pnpm, jq, tree, wget), the `Brewfile` adds some terminal quality of life:

- **ripgrep** (`rg`) — content search, grep on steroids
- **fd** — file search, a friendlier find
- **bat** — `cat` with syntax highlighting
- **fzf** — fuzzy finder (Ctrl-R for history, Ctrl-T for files)
- **zoxide** (`z`) — smarter `cd`
- **lazygit** (`lg`) — git TUI
- **rtk** — CLI proxy that cuts the tokens AI agents spend (enable it in Claude Code with `rtk init -g`)
- **herdr** — terminal agent multiplexer: keeps Claude Code/Codex sessions alive, with per-task sessions and worktrees
- **gum** — nice menus and prompts (used by the bootstrap itself)

## macOS preferences (`macos.sh`)

A curated set: dark mode, fast key repeat, Finder (extensions/path bar/list view), screenshots in `~/Screenshots`, Dock auto-hide, clock with day and AM/PM, en + pt-BR languages, and the `America/Sao_Paulo` time zone. It only runs if you check it in the menu (or set `DO_MACOS=true`), and it asks for confirmation first. You can also run it on its own:

```bash
bash macos.sh
```

> The language and time zone are set for Brazil. Edit `macos.sh` to match your own.

## Notes

- **Docker and Tailscale**: the casks link binaries into `/usr/local/bin`, which needs your **admin password (sudo)**. So run `bootstrap.sh`/`brew bundle` in an interactive terminal where you can type it.
- **Tailscale**: on first install, macOS may ask you to approve the extension under *System Settings → Privacy & Security*.
- **Claude Code**: the merge keeps your existing `~/.claude/settings.json` and only replaces the `hooks` key.
- **Commit signing**: we use **SSH signing** (not GPG). It reuses `~/.ssh/id_ed25519`, registers the key on GitHub as a *signing key* too, and sets up `allowed_signers` for local verification. Toggle it with `DO_SIGNING`. To turn it off on a single machine: `git config --global commit.gpgsign false`.
- **`.env`**: the script only copies from a file you point it to; the repo never contains secrets.

## Capture ALL extensions from your current Mac

```bash
code --list-extensions | sed 's/^/vscode "/; s/$/"/'
```

Each line comes out in the right format (`vscode "publisher.extension"`), ready to paste into the `Brewfile`.
