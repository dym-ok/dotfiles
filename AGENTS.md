# AGENTS.md

Guidance for AI agents (and humans) working in this repository.

## What this is

A [chezmoi](https://www.chezmoi.io/) source repository for personal dotfiles. The goal is **roughly the same
environment on every machine**, across three targets:

| Target | How it is detected in templates |
| --- | --- |
| macOS (Apple Silicon and Intel) | `.chezmoi.os == "darwin"` (`.chezmoi.arch == "arm64"` for Apple Silicon) |
| Ubuntu / Debian-like | `.chezmoi.os == "linux"` and os-release `ID=debian` or `ID_LIKE` contains `debian` |
| Arch-based, **CachyOS is the primary** (also Arch, EndeavourOS, Manjaro) | `.chezmoi.os == "linux"` and os-release `ID=arch` or `ID_LIKE` contains `arch` (CachyOS: `ID=cachyos`, `ID_LIKE=arch`) |

Read `ID`/`ID_LIKE` with `get .chezmoi.osRelease "id"` / `"idLike"` (plus `| default ""`), never with
`.chezmoi.osRelease.idLike`: the key is absent on plain Arch/Debian and chezmoi treats a missing key as an error.
`.chezmoi.osRelease` does not exist at all on macOS, so test `.chezmoi.os` first.

Everything that differs per OS is handled with Go-template conditionals inside `*.tmpl` files. There are no
per-OS directories and no OS-suffixed filenames that chezmoi understands.

## Layout

`.chezmoiroot` contains `casa`, so **the chezmoi source directory is `casa/`**, not the repository root.
Files at the root (`README.md`, `AGENTS.md`, `.chezmoiroot`) are repo metadata and are never
deployed to `$HOME`.

```
.chezmoiroot                 -> "casa"
casa/
  .chezmoi.toml.tmpl         per-machine config + prompts (email, name, user) -> template data
  .chezmoiexternal.toml      archives pulled from GitHub (oh-my-zsh, zsh-syntax-highlighting, Cursor skills)
  .chezmoiignore             ignore rules (also a template, even without the .tmpl suffix)
  dot_zshrc.tmpl             -> ~/.zshrc        (aliases, plugins, tool init; OS branches for darwin/linux)
  dot_zprofile.tmpl          -> ~/.zprofile     (PATH, fnm, brew on macOS, API keys from 1Password)
  private_dot_gitconfig.tmpl -> ~/.gitconfig    (mode 0600; SSH commit signing via 1Password on macOS only)
  dot_ssh/config.tmpl        -> ~/.ssh/config   (1Password SSH agent socket differs per OS)
  dot_condarc, dot_gitignore
  .chezmoiremove             targets chezmoi deletes from $HOME on apply (the old powerlevel10k files)
  dot_config/
    nvim/                    LazyVim-based Neovim config (lua/config, lua/plugins, lazy-lock.json, lazyvim.json)
    alacritty/ direnv/ git/ private_karabiner/
    cosmic/                  COSMIC Terminal settings, one file per key (Linux only, mirrors alacritty/)
  run_once_00_install_packages.arch.tmpl        pacman + AUR (paru/yay) packages (CachyOS/Arch)
  run_once_00_install_packages_ubuntu.sh.tmpl   apt packages + extra apt repos (Ubuntu/Debian)
  run_once_01_install_python.sh                 micromamba, uv (fallback installer), poethepoet (poetry was dropped)
  run_once_02__install_fnm.sh                   fnm + a pinned Node version
  run_once_after_setup_shell.sh.tmpl            pynvim venv, zoxide, starship, fonts, awscli, lazygit, kitty, rustup;
                                                macOS `defaults write` tweaks
  run_onchange_before_install-brew-packages.sh.tmpl   Homebrew taps/brews/casks/VS Code extensions (macOS only)
```

### chezmoi naming rules used here

- `dot_` -> leading `.`; `private_` -> mode 0600/0700; `.tmpl` suffix -> rendered as a Go template.
- The package scripts wrap their whole body in an OS check and render to **nothing** on other systems, which makes
  chezmoi skip them. Keep that pattern for any new OS-specific script.
- `run_once_*` scripts execute once per unique script content (chezmoi records a content hash). **Editing a
  `run_once_` script makes it run again** on the next `chezmoi apply`.
- `run_onchange_*` scripts run whenever their *rendered* content changes.
- `before_` / `after_` control ordering relative to file updates; otherwise scripts run in alphabetical order.
- `.chezmoi.toml.tmpl` is only evaluated by `chezmoi init`. After editing it, run `chezmoi init` to regenerate
  `~/.config/chezmoi/chezmoi.toml` (chezmoi prints "config file template has changed" until you do).

## Template data

Defined in `casa/.chezmoi.toml.tmpl` (values come from `promptStringOnce`, so they are asked once per machine):

- `.email`, `.name` — used in `private_dot_gitconfig.tmpl` and `dot_config/git/allowed_signers.tmpl`
- `.home` — `/home/<user>` on Linux, `/Users/<user>` on macOS. **It is undefined on any other OS.** Prefer `$HOME` in
  scripts, and `{{ .chezmoi.homeDir }}` in templates when an absolute path is needed (it is always correct).
  `.home` is still used in `options.lua.tmpl` and `dot_zshrc.tmpl`. It is only as good as the machine's
  `~/.config/chezmoi/chezmoi.toml`: a config generated before the `.home` fix holds just the user name, so run
  `chezmoi init` after pulling changes to `.chezmoi.toml.tmpl`.
- Built-ins in use: `.chezmoi.os`, `.chezmoi.arch`, `.chezmoi.osRelease.id`, `.chezmoi.osRelease.idLike`,
  `.chezmoi.pathListSeparator`.

## Secrets (important)

Secrets are **never stored in the repo**. They are fetched at apply time with `onepasswordRead "op://Private/..."`
in `dot_zprofile.tmpl` (API keys), `private_dot_gitconfig.tmpl` and `dot_config/git/allowed_signers.tmpl`
(SSH signing public key). Consequences:

- `chezmoi apply` needs the 1Password CLI (`op`) installed and signed in.
- **Rendered output contains live secrets.** Do not run `chezmoi diff`, `chezmoi apply -v`, `chezmoi cat ~/.zprofile`,
  or `chezmoi execute-template < casa/dot_zprofile.tmpl` in a context where output is logged or shared. To check
  that a secret-bearing template still renders, discard stdout: `chezmoi execute-template < FILE >/dev/null`.
- Never paste a literal key/token into a template. Add a new `onepasswordRead` reference instead.
- Do not leave rendered files or `.env`-style files in the repo.

## Working on the repo

Day-to-day commands (run from anywhere; the source dir is resolved via `.chezmoiroot`):

```bash
chezmoi source-path          # -> .../chezmoi/casa
chezmoi edit ~/.zshrc --apply   # edit the source for a target and apply (what the `zshconfig` alias does)
chezmoi apply ~/.config/nvim    # apply a subset only
chezmoi status                  # what would change (does not print file contents)
chezmoi re-add <target>         # copy edits made directly in $HOME back into the source (plain files only)
```

Verification checklist before committing:

1. **Templates**: `chezmoi execute-template < casa/<file>.tmpl >/dev/null` must succeed. Only the branch for the
   *current* OS is exercised; the other OS branches must be reviewed by reading them carefully, because they cannot
   be rendered locally.
2. **Scripts**: render then syntax check, e.g.
   `chezmoi execute-template < casa/run_once_after_setup_shell.sh.tmpl | bash -n` (note: the file's shebang says
   zsh, so use `zsh -n` where appropriate).
3. **Keep OS parity**: when adding a tool, add it to *all three* package lists (pacman/AUR, apt, brew) or document
   why it is absent. Names differ (`fd` vs `fd-find`, `python-pipx` vs `pipx`, `github-cli` vs `gh`, ...). See
   "Package parity" below. Verify Arch names with `pacman -Si <pkg>` and AUR names with `paru -Si <pkg>`.
4. **Idempotency**: install scripts guard with `type <tool>` / `command -v` / existence checks. Keep that pattern,
   since `run_once_` scripts may re-run when edited.
5. Commit messages in history are short and lowercase-ish, sometimes Conventional-Commit style (`fix:`, `feat:`).

### Neovim config

`casa/dot_config/nvim/` is a LazyVim starter customized with extras listed in `lazyvim.json`. Plugin specs live in
`lua/plugins/*.lua`; options/keymaps/autocmds in `lua/config/`. Stylua settings are in `stylua.toml`
(2 spaces, 120 cols).

- `lua/config/options.lua.tmpl` is the only templated nvim file (needs `.home` for `python3_host_prog`, which points to
  a `uv` venv at `~/.uvenv/pynvim` created by `run_once_after_setup_shell.sh.tmpl`). Because it is a template,
  `chezmoi re-add` will not update it; edit the source file.
- `lazy-lock.json` and `lazyvim.json` are rewritten by Neovim itself (`:Lazy update`, `:LazyExtras`). After doing that on
  a machine, bring them back with `chezmoi re-add ~/.config/nvim/lazy-lock.json ~/.config/nvim/lazyvim.json`.
- `colorscheme.lua` is the single place to set the colorscheme.

### Other notes

- The prompt is **starship** (initialised near the end of `dot_zshrc.tmpl`, no `starship.toml` yet, so defaults apply).
  powerlevel10k was removed; keep only one prompt manager, since they all fight over `PROMPT` and `precmd`.
  oh-my-zsh runs with `ZSH_THEME=""` for the same reason.
- `dot_config/private_karabiner/` is macOS-only software but is **not** OS-gated in `.chezmoiignore`, so it is also
  deployed on Linux (harmless). If this matters, add an OS conditional to `.chezmoiignore`.
- `.chezmoiexternal.toml` entries use `exact = true` and refresh weekly (`168h`), so chezmoi deletes anything in those
  directories that is not in the archive. If a tool writes runtime files into such a directory (powerlevel10k used to
  create `.zwc` files), list them in `.chezmoiignore` so they do not show up in `chezmoi status`.
- `dot_config/alacritty/alacritty.toml.tmpl` has OS-gated `[keyboard]` bindings for iTerm2 migrants: macOS gets
  "natural text editing" (Cmd/Option + arrows/backspace) and `Cmd+Enter` fullscreen; Linux gets `Ctrl+Shift+N` plus tmux
  bridges (`Ctrl+Shift+T/D/E/W/[/]` send the default `Ctrl+B` prefix sequences). Alacritty has native tabs on macOS only
  and no splits anywhere. The Linux bindings use **evdev scancodes** (`key = 20`, ...), not characters, so they work in
  every keyboard layout (us/ua/ru) and ignore Shift changing `]` into `}`; look codes up in
  `/usr/include/linux/input-event-codes.h`. Other key names follow winit (`ArrowLeft`, `Backspace`, `Enter`).
  The colour scheme is `dot_config/alacritty/themes/Solarized-Dark.toml`, pulled in via `[general] import`.
  Validate with `alacritty --config-file <rendered> -e sleep 1` and read stderr (it prints deprecation warnings).
- `dot_config/cosmic/com.system76.CosmicTerm/v1/` mirrors the Alacritty setup; keep the two in step. The files are RON
  without a trailing newline, as COSMIC writes them. COSMIC rewrites them when you change settings in its UI, so bring
  changes back with `chezmoi re-add`. The font must be a `Mono` Nerd Font variant (others are not listed). Shortcuts
  match the logical key, so bracket bindings list both `]` and `}`.
- Alacritty is the default terminal on Arch-based Linux, set in three places because different apps look in different
  ones: `dot_config/cosmic/com.system76.CosmicSettings.Shortcuts/v1/system_actions` (Super+T, COSMIC app menus),
  `dot_config/xdg-terminals.list` (GLib apps, through `xdg-terminal-exec`) and
  `run_onchange_after_default_terminal.sh.tmpl` (`x-scheme-handler/terminal` in `mimeapps.list`). `.chezmoiignore`
  skips the first two elsewhere. CachyOS Hello and Kernel Manager already try Alacritty first.
- `casa/dot_config/alacritty/alacritty.toml.1717842828309.bak` is a stray backup that gets deployed; it can be removed.
- Node is pinned in `run_once_02__install_fnm.sh` (currently v24.15.0); bump it there.

## Package parity

CachyOS is the primary Linux target, so its package set is a **superset** of the other two. Everything Ubuntu installs
is on CachyOS, plus the CLI formulas from the Homebrew list that exist for Arch. Source of truth per OS:

| OS | Where | Notes |
| --- | --- | --- |
| CachyOS/Arch | `run_once_00_install_packages.arch.tmpl` (`repo_packages`, `aur_packages`) | pacman for official repos; AUR via `paru`/`yay`, failures only warn |
| Ubuntu/Debian | `run_once_00_install_packages_ubuntu.sh.tmpl` (`packages`) | adds the eza and 1Password apt repos on demand |
| macOS | `run_onchange_before_install-brew-packages.sh.tmpl` (`taps`, `brews`, `casks`, `extensions`) | `brew bundle`, idempotent |

Tools that every OS gets, through whichever route is native:

| Tool | CachyOS | Ubuntu | macOS |
| --- | --- | --- | --- |
| zoxide, starship, lazygit, kitty, aws cli | pacman | `run_once_after_setup_shell` installers | zoxide/lazygit via brew; others via installers |
| alacritty + `xdg-terminal-exec` | pacman | not installed (default-terminal setup is Arch-only) | not installed |
| 1Password app + `op` CLI | AUR `1password`, `1password-cli` | apt `1password`, `1password-cli` | casks |
| rust toolchain | `rustup` pkg, then `rustup default stable` + `rust-analyzer` component in setup script | `rustup` pkg, same | brew `rust`, `rust-analyzer` |
| uv | pacman `uv` | `run_once_01` installer | brew `uv` |
| fnm, micromamba, poe | `run_once_01/02` (all Linux) | same | fnm via brew |
| `fd`, `pipx` | `fd`, `python-pipx` | `fd-find` (symlinked to `~/.local/bin/fd`), `pipx` | `fd`, `pipx` |

Deliberately **not** mirrored on Linux: macOS casks (GUI apps), VS Code extensions, `docker-credential-helper*`,
`rust` (rustup is used instead). The extra Homebrew CLI tools (`actionlint bat cmake colordiff gh gnupg jq lua luajit
lynx minicom neovide protobuf ruby wget yq`, plus AUR `aws-iam-authenticator-bin aws-sso-util ookla-speedtest-bin`)
are installed on CachyOS but **not** on Ubuntu, where several have no apt package (`yq`, `neovide`, ...).

## Known gotchas

Previously found and now **fixed**:

- CachyOS skipped the Arch package script (it matched `ID=arch` only). Detection now uses `ID`/`ID_LIKE` safely.
- Brew list changes never took effect because of a `~/.brew-packages-installed` marker; the marker is gone
  (`brew bundle` is idempotent). The file may still exist in `$HOME`; it is harmless.
- `run_once_01_install_python.sh` typos (`[[!`, `mldir`).
- `.zshrc` sourced oh-my-zsh before defining `plugins`, so no plugin ever loaded. oh-my-zsh is now
  sourced right after the plugin lists. Plugin aliases (e.g. `gst`) now exist; later aliases in `.zshrc` still win.
- darwin-only content in `.zshrc` (`PNPM_HOME`, `pyenv-doctor`, `mark`, `date2epoch`) is now OS-gated.
- Commit signing (1Password SSH) is now configured on Linux as well as macOS
  (`/opt/1Password/op-ssh-sign` on Linux). It requires the 1Password app, which both Linux package scripts install.
- Ubuntu script: 1Password apt repo was hardcoded to amd64 (now `dpkg --print-architecture`), repo registration is
  checked per repo, `python3-zombie-imp` no longer breaks Debian (no `/etc/lsb-release`), `1password-cli` added.
- `run_once_after_setup_shell.sh.tmpl`: awscli and lazygit downloads pick the CPU architecture, use temp dirs, and
  rustup gets a default toolchain before `rustup component add`.

Still open:

1. The setup script still pipes remote installers into `sh` (`zoxide`, `starship`, `kitty`, `rustup`, `uv`,
   `micromamba`, `fnm`) on distros where no package is installed first. Review any new URL you add there.
2. `dot_zshrc.tmpl` initialises `zoxide` twice (via the omz plugin and an explicit `eval`); harmless.
