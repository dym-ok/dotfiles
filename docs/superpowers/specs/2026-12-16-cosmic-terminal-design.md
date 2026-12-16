# COSMIC Terminal: mirror the Alacritty config

**Intent.** COSMIC Terminal on Linux should behave like the Alacritty setup, and follow it to other machines through
chezmoi. Source of truth: `casa/dot_config/alacritty/`.

**Approaches.** (1) chezmoi-managed cosmic-config files, one per setting: reproducible. Picked. (2) Set it in the
COSMIC settings screen: does not reach other machines. No other sensible way: cosmic-term does not read Alacritty's config.

**Design.** Files under `casa/dot_config/cosmic/com.system76.CosmicTerm/v1/`, ignored on non-Linux.

- Solarized Dark scheme (keep the existing Selenized Dark one), `use_bright_bold` false.
- `Iosevka Nerd Font Mono` (the non-Mono family is not flagged monospace, so cosmic-term does not list it), size 20
  (= 15 pt), weights 400 normal and dim, 800 bold.
- Shortcuts: Ctrl+Shift+D side by side, Ctrl+Shift+E top/bottom, Ctrl+Shift+] / [ next/previous tab. Both `]`/`}` and
  `[`/`{` are bound so us, ua and ru layouts work. Ctrl+Shift+N/T/W are already the defaults.

**Non-goals / cannot do.** Window size (135x40), real italic face, sending tmux key sequences. Profiles stay unmanaged.
