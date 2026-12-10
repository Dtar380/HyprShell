# HyprShell Architecture

**HyprShell** is a modular, CLI-first, idempotent Arch Linux ricing environment built around **Hyprland** (Lua config), **Quickshell** and **Zsh**, paired with an extensible local and remote marketplace for color themes, cursor packs and wallpapers.

> **Status legend.** This document describes both what exists today and the target design. Anything marked **`[planned X.Y.Z]`** does not exist yet and is scheduled for that release in [ROADMAP.md](ROADMAP.md). Everything unmarked is implemented in the repository.

---

## 1. Core Principles

1. **CLI-first execution, UI-driven presentation.**
   Every state change (switching themes, setting wallpapers, activating cursors, syncing the catalog, verifying downloads) is done by standalone shell utilities in `~/.local/bin/hyprshell*`. Quickshell is a reactive frontend: it reads local JSON/symlinks and invokes `hyprshell` subcommands. Nothing important may be possible *only* through the UI.
2. **A theme is data, not a bundle of config files.**
   A theme is a `colors.json` plus a `manifest.json`. The per-application files (Hyprland, Alacritty, Oh My Posh, ...) are **rendered from templates shipped with HyprShell** when a theme is applied. Adding support for a new application means adding one template, and every existing theme gets it for free.
3. **Offline-ready defaults, externalized registry.**
   The core repository ships a small starter pack (`defaults/`) so a fresh install works with no network after cloning. Heavy assets (4K wallpapers, cursor archives, community themes) live in the companion `HyprShell-Registry` repository and its GitHub Releases.
4. **Separation of concerns.**
   - **Runtime (`src/`)**: everything deployed to the target machine. Runtime dependencies are **bash and `jq` only**.
   - **Authoring and validation (`tools/`, `schemas/`)**: Python tooling and JSON Schemas for contributors and CI. Never deployed.
   - **Documentation (`docs/`)**: Sphinx, built for Read the Docs.
   - **CI (`ci/`, `.github/`)**: test harnesses and workflows.
5. **Idempotent, resumable installation.**
   Provisioning is a list of named steps with checkpoints. Re-running is safe, `--check` makes no changes, and `--resume` skips steps already completed.
6. **Config and theme are separate layers.**
   Static application settings (fonts, keybinds, padding) live in `src/dotfiles/`. Anything a theme controls (colors) is rendered into `state/generated/` and pulled in from there. Switching themes never rewrites user dotfiles.

---

## 2. Repository Layout (`HyprShell`)

```text
HyprShell/
├── README.md
├── ARCHITECTURE.md               # This file
├── ROADMAP.md                    # Release plan to 1.0.0
├── CHANGELOG.md                  # One entry per tagged release
├── SECURITY.md
├── LICENSE                       # MIT
├── .gitignore
├── .gitattributes                # LF line endings, binary rules
├── .shellcheckrc                 # shell=bash, external-sources, source-path
├── .readthedocs.yaml
├── install                       # CLI entrypoint (--check | --run | --resume)
│
├── .github/
│   ├── FUNDING.yml
│   ├── ISSUE_TEMPLATE/
│   └── workflows/
│       ├── issues.yml
│       ├── test-install.yml      # lint (bash -n, shellcheck, STEPS) + Arch-container install + resume
│       ├── validate-tools.yml    # [planned 0.2.0] schemas + sample themes + render tests
│       ├── release.yml           # [planned 0.2.0] builds <tag>-install.zip
│       └── docs.yml              # [planned 0.7.0] Sphinx build check
│
├── assets/logo/
│
├── ci/                           # Test harnesses used by workflows
│   ├── arch-test.sh              # Runs the installer inside archlinux:latest
│   ├── check-steps.sh            # STEPS in globals.sh <-> modules/ consistency
│   ├── test-render.sh            # [planned 0.2.0] golden-file tests for the renderer
│   └── fixtures/                 # [planned 0.2.0]
│       ├── themes/nord-alt/      # throwaway second theme (never shipped)
│       └── golden/               # expected rendered output per template
│
├── docs/                         # Sphinx documentation
│   ├── Makefile / make.bat
│   ├── requirements.txt
│   └── source/
│       ├── conf.py
│       ├── index.rst
│       ├── getting-started.rst   # [planned 0.2.0]
│       ├── configuration.rst     # [planned 0.2.0]
│       ├── authoring-themes.rst  # [planned 0.2.0] colors.json roles, validation
│       ├── writing-templates.rst # [planned 0.2.0] placeholder + filter syntax
│       ├── terminal-stack.rst    # [planned 0.3.0]
│       └── cli-reference.rst     # [planned 0.5.0]
│
├── tools/                        # Python authoring tooling (not deployed)
│   ├── requirements.txt          # jsonschema, pillow, ...
│   ├── validate-registry.py      # [planned 0.2.0]
│   └── new-theme.py              # [planned 0.2.0]
│
├── schemas/                      # [planned 0.2.0] JSON Schema, Draft 2020-12
│   ├── colors.schema.json            # 0.2.0
│   ├── theme-manifest.schema.json    # 0.2.0
│   ├── active-state.schema.json      # 0.2.0
│   ├── item-manifest.schema.json     # 0.5.0
│   └── registry-index.schema.json    # 0.5.0
│
└── src/                          # Runtime and installer implementation
    ├── lib/                      # Shared Bash libraries (sourced by `install`)
    │   ├── globals.sh            # Constants, paths, STEPS, mutable run state
    │   ├── log.sh                # Leveled, colored logging + log file
    │   ├── state.sh              # Checkpoints: state_init, step_is_done, run_step
    │   ├── fs.sh                 # sync_dir: rsync wrapper with optional backup (used by modules 09, 10)
    │   └── sudo.sh               # Elevation and keep-alive helpers
    ├── modules/                  # One file per installation step (see §3)
    │   ├── 01-preflight.sh
    │   ├── 02-base-system.sh
    │   ├── 03-aur-helper.sh
    │   ├── 04-gpu-drivers.sh
    │   ├── 05-zsh.sh
    │   ├── 06-services.sh
    │   ├── 07-packages.sh
    │   ├── 08-patches.sh
    │   ├── 09-dotfiles.sh
    │   ├── 10-rice-state.sh      # [planned 0.2.0]
    │   ├── 11-keyboard.sh        # [planned 0.4.0]
    │   ├── 12-greeter.sh         # [planned 0.4.0]
    │   └── 13-finalize.sh        # 10-finalize.sh today; 11 after 0.2.0; 13 after 0.4.0
    ├── packages/                 # Flat, declarative package lists
    │   ├── apps.txt
    │   ├── desktop.txt
    │   ├── fonts.txt
    │   ├── terminal.txt
    │   └── utils.txt
    ├── patches/                  # Upstream patches with attribution
    │   └── ueberzugpp/
    │       ├── meta.env
    │       └── pr293.patch
    ├── templates/                # [planned 0.2.0] Per-app templates rendered from colors.json
    │   ├── hyprland/hypr.lua.tpl         # 0.2.0
    │   ├── alacritty/alacritty.toml.tpl  # 0.3.0
    │   ├── oh-my-posh/oh-my-posh.toml.tpl# 0.3.0
    │   ├── fastfetch/fastfetch.jsonc.tpl # 0.3.0
    │   ├── yazi/ btop/ hyprlock/ gtk/ qt/# 0.6.0
    │   └── ...
    ├── defaults/                     # [planned 0.2.0] Offline starter pack
    │   ├── themes/
    │   │   └── nord/
    │   │       ├── manifest.json
    │   │       └── colors.json
    │   ├── cursors/bibata-modern-ice/
    │   └── wallpapers/nord-peaks.png
    ├── dotfiles/                 # [planned 0.2.0] User config, deployed to ~/.config/<app>/ by 09-dotfiles
    │   ├── hypr/                 # 0.2.0 minimal hyprland.lua; modular Lua in 0.4.0
    │   ├── alacritty/            # 0.3.0
    │   ├── zsh/                  # 0.3.0 (ZDOTDIR target)
    │   ├── fastfetch/            # 0.3.0
    │   ├── quickshell/           # 0.4.0
    │   └── yazi/ btop/ ...       # 0.6.0
    └── bin/                      # [planned 0.2.0] HyprShell CLI, deployed to ~/.local/bin/ by 10-rice-state
        ├── hyprshell             # Dispatcher                              0.2.0
        ├── hyprshell-theme       # apply / list / current                  0.2.0
        ├── hyprshell-render      # Renders templates from colors.json      0.2.0
        ├── hyprshell-wall        #                                         0.2.0
        ├── hyprshell-cursor      #                                         0.2.0
        └── hyprshell-market      #                                         0.5.0
```

---

## 3. Installer Design

### Entrypoint and modes

`./install` supports three modes:

| Flag | Behavior |
| :--- | :--- |
| `--check` | Runs only the `preflight` step. No changes. |
| `--run` (default) | Runs every step from scratch and truncates the state file. |
| `--resume` | Skips steps already recorded in the state file. If no state file exists it falls back to `--run`. |

`install` sets `set -Eeuo pipefail`, installs an `ERR` trap that reports the failing line, command and exit code plus the log path, and an `EXIT` trap that stops the sudo keep-alive. At the end it prints a summary of completed and skipped steps, failed packages, failed services, and the log, state and backup locations.

### The `STEPS` array is the single source of truth

Steps are declared **in order** in `src/lib/globals.sh`:

```bash
readonly -a STEPS=( preflight base_system aur_helper gpu_drivers zsh
                    services packages patches dotfiles finalize )
```

A step's module file is derived from its position and name:

```text
file   = printf '%02d' (index + 1) + "-" + step with "_" replaced by "-" + ".sh"
func   = module_<step>
```

So `base_system` at index 1 is `02-base-system.sh` and defines `module_base_system()`. **Inserting a step shifts every later file number**; the later files must be renamed with `git mv`. `ci/check-steps.sh` fails the build if any module file is missing, unlisted, or does not define its function.

### Module contract

Every module file must:

1. Start with the repetition guard (`[[ -n "${_HYPRSHELL_MOD_<NAME>_LOADED:-}" ]] && return 0`, then mark it `readonly`).
2. Define exactly one entry function named `module_<step>()`.
3. Use the logging helpers (`log_info`, `log_ok`, `log_warn`, `log_error`, `log_step`) rather than `echo`.
4. Be idempotent. Running it twice must be safe.
5. Record recoverable failures in `FAILED_PACKAGES` / `FAILED_SERVICES` instead of aborting when a retry hint is more useful than a crash.

`run_step` executes the function without an `if` wrapper, so **any failing command aborts the install** through the `ERR` trap. Typos in function names are therefore fatal, which is exactly what the CI install job exists to catch. All scripts must pass `shellcheck -x --severity=warning`.

### State, logs and backups

| What | Location |
| :--- | :--- |
| Install checkpoints (one step id per line) | `~/.local/state/hyprshell/install.state` |
| Install logs | `~/.local/state/hyprshell/install-<timestamp>.log` |
| Overwritten dotfiles | `~/.dotfiles_backup/<timestamp>/` |
| Package cache | `~/.cache/hyprshell/` |

Checkpoints store step **names**, not file names, so renumbering module files never invalidates a state file. Paths can be overridden with `HYPRSHELL_STATE_FILE` and `HYPRSHELL_LOG_FILE` (used by CI).

### Step reference

| # | Step | Responsibility |
| :-- | :--- | :--- |
| 01 | `preflight` | Pure Arch check, network, disk (min 12 GB), non-root guard |
| 02 | `base_system` | multilib, parallel downloads, base-devel, Rust, plus `rsync`, `jq`, `lua`, `python` |
| 03 | `aur_helper` | Installs `paru` |
| 04 | `gpu_drivers` | Detects AMD / Intel / NVIDIA / VM and installs matching drivers |
| 05 | `zsh` | Installs Zsh, sets `ZDOTDIR=$HOME/.config/zsh` via `/etc/zsh/zshenv`, sets default shell |
| 06 | `services` | NetworkManager, PipeWire, Bluetooth, power profiles |
| 07 | `packages` | Installs `src/packages/*.txt`; failures are collected and reported |
| 08 | `patches` | Builds packages that need unmerged upstream patches |
| 09 | `dotfiles` | Backs up and copies `src/dotfiles/*` to `~/.config/*`. **Only user-facing application config**; `[planned 0.2.0]` the `src/bin/` deployment moves out to `rice_state` |
| 10 | `rice_state` | `[planned 0.2.0]` Everything HyprShell itself owns: deploys `src/bin/*` to `~/.local/bin/` (and sets the executable bit), creates `~/.local/share/hyprshell/`, deploys `src/templates/` to `templates/`, seeds `defaults/` into `library/`, renders the initial theme, creates symlinks and `active.json` |
| 11 | `keyboard` | `[planned 0.4.0]` XKB layout and console keymap |
| 12 | `greeter` | `[planned 0.4.0]` greetd + tuigreet, session entry |
| 13 | `finalize` | Cleans caches, creates XDG user dirs, post-install verification (including Hyprland >= 0.55), reboot prompt |

### What gets deployed where

The installer draws a hard line between **user config** and **HyprShell-owned files**:

| Source | Destination | Step | On re-install |
| :--- | :--- | :--- | :--- |
| `src/dotfiles/<app>/` | `~/.config/<app>/` | `dotfiles` (09) | Existing files are backed up to `~/.dotfiles_backup/<timestamp>/` first, because users edit them |
| `src/bin/*` | `~/.local/bin/` | `rice_state` (10) | Always overwritten, no backup: they are HyprShell's own tools, not user config |
| `src/templates/` | `~/.local/share/hyprshell/templates/` | `rice_state` (10) | Always overwritten, same reason |
| `defaults/` | `~/.local/share/hyprshell/library/` | `rice_state` (10) | Never overwrites an existing item: it is user data |

Rule of thumb: if a user is expected to edit it, it is a dotfile and goes through `09-dotfiles.sh`; if HyprShell owns it, `10-rice-state.sh` deploys it.

Every row is implemented with the same helper, `sync_dir` in `src/lib/fs.sh`: `sync_dir [--no-backup] <label> <src> <dest> [rsync args...]`. Backups are the default and go to `$BACKUP_DIR/<label>`; `--no-backup` is for HyprShell-owned files; extra arguments go straight to rsync (`--delete` for managed directories such as `templates/`, `--ignore-existing` for seeding `library/`, `--chmod=F755` for `bin/`). Never use `--delete` on `~/.local/bin/`, which holds other programs' files.

### Packages and patches

- **Packages** are plain text lists, one package per line, installed by `07-packages.sh`. Prefer repo packages; AUR packages go through `paru`.
- **Patches** live in `src/patches/<name>/` with a `meta.env` describing the upstream source and ref, plus one or more `.patch` files with explicit attribution. Remove a patch once it is merged upstream.

---

## 4. Runtime State (`~/.local/share/hyprshell/`) `[planned 0.2.0]`

Created by `10-rice-state.sh`. All CLI tools and Quickshell read and mutate state only through this hierarchy:

```text
~/.local/share/hyprshell/
├── registry/
│   └── index.json                # Cached catalog (0.5.0)
├── templates/                    # Deployed from src/templates/. Managed by HyprShell:
│   └── <app>/<file>.tpl          # overwritten on install/update, never user-edited
├── library/                      # Installed assets (user data; never overwritten by installs)
│   ├── themes/<id>/              #   manifest.json + colors.json
│   ├── cursors/<id>/
│   └── wallpapers/<file>
└── state/
    ├── current_theme  -> ../library/themes/<id>
    ├── current_cursor -> ../library/cursors/<id>
    ├── current_wall   -> ../library/wallpapers/<file>
    ├── generated      -> .generated/<stamp>      # rendered app files for the active theme
    ├── .generated/<stamp>/                       # one directory per render; old ones pruned
    │   ├── hypr.lua
    │   ├── alacritty.toml
    │   └── ...
    └── active.json               # Active IDs + metadata, schema_version
```

**Rules for state writes**

- Switch a symlink atomically: create a temp link, then `mv -T` over the old one.
- Write `active.json` atomically: temp file in the same directory, then `mv`. It always carries a `schema_version` field.
- `library/` is written only by `hyprshell-market` and `rice_state` (which never overwrites an existing item). `templates/` and `~/.local/bin/hyprshell*` are written only by `rice_state`. `state/` is written only by `hyprshell-theme`, `-wall` and `-cursor`.

---

## 5. Theme Model and Rendering `[planned 0.2.0]`

### What a theme is

```text
library/themes/<id>/
├── manifest.json     # id, name, version, author, license, variant (dark|light),
│                     # recommended wallpaper and cursor
└── colors.json       # the whole palette; the only thing a theme contributes
```

There are no per-application files in a theme. A theme with just these two files is complete.

### `colors.json` roles

`colors.json` is the **entire contract** between themes and templates, so its roles are append-only.

| Group | Roles | Required |
| :--- | :--- | :--- |
| Core | `background`, `surface`, `foreground`, `foreground_muted`, `accent`, `border`, `border_active` | yes |
| Status | `error`, `warning`, `success`, `info` | yes |
| Terminal | `ansi.{black,red,green,yellow,blue,magenta,cyan,white}` and `ansi_bright.*` | yes |
| Extended | `accent_secondary`, `surface_variant`, `selection_background`, `selection_foreground`, `cursor` | no, with renderer fallbacks (for example `cursor` → `accent`, `surface_variant` → `surface`) |

This is the initial set. It is finalized together with `colors.schema.json` in 0.2.0. After that:

- The **required** set is frozen. Removing or renaming a required role is a breaking change (major version).
- New roles may only be added as **optional**, with a fallback defined in the renderer, so older themes (including marketplace themes) keep rendering.

All values are `#RRGGBB`.

### Templates and the renderer

Templates live in `src/templates/<app>/<file>.<ext>.tpl` and contain `{{ role }}` placeholders:

| Placeholder | Output for `accent = #88C0D0` |
| :--- | :--- |
| `{{accent}}` | `#88c0d0` |
| `{{accent\|nohash}}` | `88c0d0` |
| `{{accent\|rgb}}` | `rgb(136,192,208)` |
| `{{accent\|rgba:ff}}` | `rgba(88c0d0ff)` (Hyprland, with alpha) |
| `{{ansi.red}}` | `#bf616a` |

`hyprshell-render` (bash + `jq`) loads `colors.json`, applies fallbacks for missing optional roles, and substitutes every placeholder. It is **strict**: an unknown role or filter, or a missing required role, makes the render fail. This is also the runtime validation of a theme, so an incomplete theme can never produce a half-themed desktop. Template files are the unit of extension: adding an app is adding a template (plus its dotfile).

### The apply pipeline

`hyprshell theme apply <id>`:

1. Check that `library/themes/<id>/` exists and that `manifest.json` and `colors.json` are valid JSON (`jq empty`).
2. Render every template into a fresh `state/.generated/<stamp>/`. On any error, delete it and exit; **the active theme stays untouched**.
3. Atomically repoint `state/current_theme`, then `state/generated`.
4. Atomically update `active.json`.
5. Run the per-app reload hooks (see below). Hooks are skipped with a warning when the target app is not running.
6. Prune old `.generated/` directories.

### How applications consume themes

| Application | Static config (dotfiles) | Theme input | Picks up a switch by |
| :--- | :--- | :--- | :--- |
| Hyprland | `hypr/hyprland.lua` (+ modules) | `state/generated/hypr.lua`, loaded with `pcall(require, ...)` | `hyprctl reload` (see Hyprland note) |
| Quickshell | `quickshell/` | `state/current_theme/colors.json`, read directly in QML; `active.json` triggers reload | `FileView` hot reload |
| Alacritty | `alacritty/alacritty.toml` (font, padding, keybinds) | `state/generated/alacritty.toml` via `general.import` | Live reload; verify it follows the repointed symlink, else touch the main config |
| Zsh + Oh My Posh | `zsh/.zshrc` runs `oh-my-posh init zsh --config .../state/generated/oh-my-posh.toml` | `oh-my-posh.toml` | Next prompt |
| fastfetch | `fastfetch/config.jsonc` | `fastfetch.jsonc` (colors) | Next run |
| hyprlock, hypridle | `hypr/*.conf` (hyprlang) | `hyprlock.conf` included with `source =` | Next lock |
| Yazi, btop, GTK, Qt | respective dotfiles | `yazi.toml`, `btop.theme`, `gtk.css`, Qt colors | App restart or its own reload |

### Hyprland uses Lua

Since Hyprland 0.55 the config is `~/.config/hypr/hyprland.lua`, and the old hyprlang format (`hyprland.conf`) is deprecated and scheduled for removal. HyprShell targets Lua only and requires Hyprland >= 0.55. The generated `hypr.lua` calls `hl.config({ ... })` with colors only; `hl.config` calls merge, so the static config and the theme never overwrite each other's settings. The static config loads it with `pcall(require, <HOME>/.local/share/hyprshell/state/generated/hypr)` so a missing or broken file logs an error instead of aborting the whole config.

The other `hypr*` tools (hyprlock, hypridle, hyprpaper) still use hyprlang, so templates for them render to `.conf` and are loaded with `source =`.

Two behaviors must be verified in 0.2.0 on a real system, because the documentation does not state them: that `require` with an absolute path works through the repointed symlinks, and that `hyprctl reload` re-runs the module instead of serving a cached copy. Fallbacks: clear `package.loaded[...]` first, use `dofile`, or keep a stable symlink inside `~/.config/hypr/` and `require` it by relative name.

---

## 6. The `hyprshell` CLI `[planned 0.2.0 – 0.5.0]`

`src/bin/hyprshell` is the single entry point for keybinds, terminals and Quickshell `Process` calls. It dispatches to `hyprshell-<subcommand>`.

| Command | Handler | Release | Responsibility |
| :--- | :--- | :--- | :--- |
| `hyprshell theme apply <id>` | `hyprshell-theme` | 0.2.0 | The apply pipeline above; optionally applies the theme's recommended wallpaper and cursor |
| `hyprshell theme list` / `current` | `hyprshell-theme` | 0.2.0 | List installed themes / print the active one |
| `hyprshell render <id> <outdir>` | `hyprshell-render` | 0.2.0 | Render templates for a theme into a directory (used by `apply` and by CI golden tests) |
| `hyprshell wall apply <id>` | `hyprshell-wall` | 0.2.0 | Swap `current_wall`, update `active.json`, transition via `awww img` |
| `hyprshell cursor apply <id>` | `hyprshell-cursor` | 0.2.0 | Link into `~/.local/share/icons/`, run `hyprctl setcursor`, update GTK/Qt settings |
| `hyprshell market sync` | `hyprshell-market` | 0.5.0 | Download `index.json` into `registry/` (validated before replacing the cache) |
| `hyprshell market search <term>` | `hyprshell-market` | 0.5.0 | Search the cached catalog |
| `hyprshell market install <id>` | `hyprshell-market` | 0.5.0 | Download the archive, **verify sha256 against `index.json`**, extract into `library/<type>/<id>/` |
| `hyprshell market remove <id>` | `hyprshell-market` | 0.5.0 | Remove an installed asset (refuses if active) |

All subcommands support `--help` and exit non-zero on failure. Commands Quickshell calls support `--json` output.

---

## 7. JSON Schemas `[planned 0.2.0 / 0.5.0]`

All schemas target **JSON Schema Draft 2020-12** and live in `schemas/`. They are for authoring and CI only; the runtime uses the renderer's strictness and small `jq` checks instead. They are written **from real files**, after the corresponding code exists.

| Schema | Validates | Release |
| :--- | :--- | :--- |
| `colors.schema.json` | `colors.json`: required roles, optional roles, `#RRGGBB` format | 0.2.0 |
| `theme-manifest.schema.json` | Theme `manifest.json`: id, name, version, author, license, `variant`, recommended wallpaper/cursor. No file list. | 0.2.0 |
| `active-state.schema.json` | `state/active.json`, with `schema_version` | 0.2.0 |
| `item-manifest.schema.json` | Registry item manifests: type, release URL, `sha256`, preview, tags, per-item license | 0.5.0 |
| `registry-index.schema.json` | Generated `index.json`: schema version, timestamp, array of item manifests (`$ref`) | 0.5.0 |

**Tools** (`tools/`, Python, authoring only):

- `validate-registry.py`: validates themes (and, from 0.5.0, registry items and the index) against the schemas.
- `new-theme.py`: scaffolds a theme folder (`manifest.json` + a `colors.json` stub) that already passes validation.

---

## 8. Marketplace and Companion Registry (`HyprShell-Registry`) `[planned 0.5.0]`

Because a theme is only `colors.json` + `manifest.json`, theme archives are tiny. Cursors and wallpapers are the heavy assets.

```text
HyprShell-Registry/
├── README.md
├── LICENSE                       # MIT for scripts/metadata; per-item licenses in manifests
├── CONTRIBUTING.md
├── .github/workflows/
│   ├── validate.yml              # Schema + sha256 validation on PRs
│   └── build-release.yml         # Compiles index.json, packages archives
├── index.json                    # Generated, never hand-edited
├── items/
│   ├── themes/<id>/manifest.json
│   ├── cursors/<id>/manifest.json
│   └── wallpapers/<id>/manifest.json
├── previews/                     # WebP thumbnails (< 150 KB)
└── scripts/
    ├── build-index.py            # items/**/manifest.json -> index.json
    ├── package-item.sh           # Creates .tar.zst, prints sha256
    └── verify-index.py           # Validates against HyprShell schemas
```

**Schema sourcing.** Schemas are owned by `HyprShell`. Registry CI checks out `HyprShell` at a **pinned tag** and validates against `schemas/` there, so the two repos cannot drift silently.

### End-to-end flow

1. **Authoring.** A creator runs `new-theme.py`, edits `colors.json`, and runs `validate-registry.py`. Theme previews can be generated from the palette.
2. **Publishing.** The item's manifest and preview go into `HyprShell-Registry`; the archive is attached to a GitHub Release with its `sha256` recorded in the manifest.
3. **Catalog build.** `build-index.py` merges manifests into `index.json`; `verify-index.py` validates it.
4. **Consumption.** `hyprshell market sync` caches `index.json`. Quickshell shows previews and compares with `library/` to offer **Install**, **Update** or **Apply**. **Install** runs `hyprshell market install <id>`, which verifies the checksum before extracting.

**Trust model.** The catalog is plain JSON over HTTPS and every archive is pinned by `sha256`. A mismatch aborts the install and leaves `library/` untouched. Extraction rejects absolute paths and `..` components and never executes anything from an archive. Because themes carry **no executable or config content**, only colors, a malicious theme cannot inject shell or Lua into a user's config; the worst it can do is look bad, and a bad `colors.json` fails strict rendering before anything is applied.

---

## 9. CI/CD and Release Process

### Workflows

| Workflow | Trigger | What it does |
| :--- | :--- | :--- |
| `test-install.yml` | PRs, pushes to `main` touching `defaults/`, `src/`, `install`, weekly cron, manual | **lint**: `bash -n`, `shellcheck -x --severity=warning`, `ci/check-steps.sh`. **arch-install**: `./install --check`, `--run`, `--resume` in an `archlinux:latest` container as a non-root user; asserts packages installed, every step recorded, and (from 0.2.0) that applying Nord and the `nord-alt` fixture changes `current_theme`, `generated` and `active.json` |
| `issues.yml` | Issue events | Issue housekeeping |
| `validate-tools.yml` | `[planned 0.2.0]` | Runs `validate-registry.py` on `defaults/` and fixtures; runs `ci/test-render.sh` (renderer output must match `ci/fixtures/golden/`) |
| `release.yml` | `[planned 0.2.0]` | On tag push, builds `<tag>-install.zip` and publishes a GitHub Release from the CHANGELOG entry |
| `docs.yml` | `[planned 0.7.0]` | Builds Sphinx with warnings as errors |

The weekly cron exists to catch AUR and package rot with no commits.

### Releasing

1. Branch is green, including the `arch-install` job.
2. Bump `SCRIPT_VERSION` in `src/lib/globals.sh`. It must equal the tag.
3. Add the `CHANGELOG.md` entry (Added / Modified / Fixed).
4. Merge to `main`, then tag **without a `v` prefix** (`git tag -a 0.2.0 -m "..."`).
5. `release.yml` publishes the release. Mark every `0.x` release as a **pre-release**.

---

## 10. Development Workflow

- **Target baseline.** Pure Arch Linux first. Other distributions arrive after 1.0.0 as isolated layers (`src/packages/<distro>/`, `src/modules/distro/<distro>.sh`) without touching `src/dotfiles/`, `src/templates/` or `src/bin/`.
- **Branching.** One long-lived `main`. Short-lived topic branches `feat/<name>`, `fix/<name>`, `docs/<name>`, `tools/<name>`, `ci/<name>`, merged with scoped Conventional Commits (`feat(src): ...`, `fix(modules): ...`, `docs(arch): ...`, `ci(lint): ...`).
- **Testing.** Develop against a VM snapshot taken after step 09 so later steps can be re-run quickly with `--resume`. Test the greeter step only in a VM, because a mistake can leave no login screen. Changing a template means updating its golden file in `ci/fixtures/golden/` in the same commit.
- **Python.** Virtual environments (`.venv/`) in `docs/` and `tools/` are git-ignored; dependencies are pinned in `docs/requirements.txt` and `tools/requirements.txt`.
- **Shell style.** Bash with `set -Eeuo pipefail`, no unquoted expansions, helpers from `src/lib/`. Run `shellcheck -x --severity=warning` before committing.
