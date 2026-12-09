# HyprShell Architecture

**HyprShell** is a modular, CLI-first, idempotent Arch Linux ricing environment built around **Hyprland**, **Quickshell** and **Zsh**, paired with an extensible local and remote marketplace for color themes, cursor packs and wallpapers.

> **Status legend.** This document describes both what exists today and the target design. Anything marked **`[planned X.Y.Z]`** does not exist yet and is scheduled for that release in [ROADMAP.md](ROADMAP.md). Everything unmarked is implemented in the repository.

---

## 1. Core Principles

1. **CLI-first execution, UI-driven presentation.**
   Every state change (switching themes, setting wallpapers, activating cursors, syncing the catalog, verifying downloads) is done by standalone shell utilities in `~/.local/bin/hyprshell*`. Quickshell is a reactive frontend: it reads local JSON/symlinks and invokes `hyprshell` subcommands. Nothing important may be possible _only_ through the UI.
2. **Offline-ready defaults, externalized registry.**
   The core repository ships a small built-in starter pack (`defaults/`) so a fresh install works with no network after cloning. Heavy assets (4K wallpapers, cursor archives, community themes) live in the companion `HyprShell-Registry` repository and its GitHub Releases.
3. **Separation of concerns.**
   - **Runtime (`src/`)**: everything deployed to the target machine.
   - **Authoring and validation (`tools/`, `schemas/`)**: Python tooling and JSON Schemas for contributors and CI. Never deployed.
   - **Documentation (`docs/`)**: Sphinx, built for Read the Docs.
   - **CI (`ci/`, `.github/`)**: test harnesses and workflows.
4. **Idempotent, resumable installation.**
   Provisioning is a list of named steps with checkpoints. Re-running is safe, `--check` makes no changes, and `--resume` skips steps already completed.
5. **Config and theme are separate layers.**
   Static application settings (fonts, keybinds, padding) live in `src/dotfiles/`. Anything a theme controls (colors, prompt segments, fastfetch accents) lives in the theme folder and is pulled in through a stable symlink. Switching themes never rewrites user dotfiles.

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
├── .readthedocs.yaml
├── install                       # CLI entrypoint (--check | --run | --resume)
│
├── .github/
│   ├── FUNDING.yml
│   ├── ISSUE_TEMPLATE/           # bug report, feature request, question
│   └── workflows/
│       ├── issues.yml
│       ├── test-install.yml      # lint + full Arch-container install + resume
│       ├── validate-tools.yml    # [planned 0.5.0] schemas + sample themes
│       ├── docs.yml              # [planned 0.8.0] Sphinx build check
│       └── release.yml           # [planned 0.1.0] builds <tag>-install.zip
│
├── assets/logo/                  # Logo and README banner
│
├── ci/                           # Test harnesses used by workflows
│   ├── arch-test.sh              # Runs the installer inside archlinux:latest
│   └── check-steps.sh            # STEPS in globals.sh <-> modules/ consistency
│
├── docs/                         # Sphinx documentation
│   ├── Makefile / make.bat
│   ├── requirements.txt
│   └── source/
│       ├── conf.py
│       ├── index.rst
│       ├── getting-started.rst   # [planned 0.1.0]
│       ├── configuration.rst     # [planned 0.2.0]
│       ├── terminal-stack.rst    # [planned 0.3.0]
│       ├── cli-reference.rst     # [planned 0.6.0]
│       └── authoring-themes.rst  # [planned 0.5.0]
│
├── tools/                        # Python authoring and validation tooling
│   ├── requirements.txt          # jsonschema, pillow, ...
│   ├── validate-registry.py      # [planned 0.5.0]
│   ├── build-palette.py          # [planned 0.5.0]
│   └── new-theme.py              # [planned 0.5.0]
│
├── schemas/                      # [planned 0.5.0] JSON Schema (Draft 2020-12)
│   ├── colors.schema.json
│   ├── theme-manifest.schema.json
│   ├── active-state.schema.json
│   ├── item-manifest.schema.json
│   └── registry-index.schema.json
│
├── defaults/                     # [planned 0.2.0] Offline starter pack
│   ├── themes/
│   │   └── nord/
│   │       ├── manifest.json
│   │       ├── colors.json
│   │       ├── hypr.lua              # 0.2.0 (Hyprland >= 0.55 Lua config)
│   │       ├── alacritty.toml        # 0.3.0
│   │       ├── oh-my-posh.toml       # 0.3.0
│   │       ├── fastfetch.jsonc       # 0.3.0
│   │       ├── quickshell.json       # 0.4.0
│   │       ├── yazi.toml             # 0.7.0
│   │       └── btop.theme            # 0.7.0
│   ├── cursors/bibata-modern-ice/
│   └── wallpapers/nord-peaks.png
│
└── src/                          # Runtime and installer implementation
    ├── lib/                      # Shared Bash libraries (sourced by `install`)
    │   ├── globals.sh            # Constants, paths, STEPS, mutable run state
    │   ├── log.sh                # Leveled, colored logging + log file
    │   ├── state.sh              # Checkpoints: state_init, step_is_done, run_step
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
    │   └── 13-finalize.sh        # currently 10-finalize.sh; renumbers automatically
    ├── packages/                 # Flat, declarative package lists
    │   ├── apps.txt
    │   ├── desktop.txt
    │   ├── fonts.txt
    │   ├── terminal.txt
    │   └── utils.txt
    ├── patches/                  # Upstream patches with attribution
    │   └── ueberzugpp/
    │       ├── meta.env          # Upstream repo, ref, patch metadata
    │       └── pr293.patch
    ├── dotfiles/                 # [planned 0.2.0] Deployed to ~/.config/<app>/
    │   ├── hypr/                 # 0.2.0 minimal hyprland.lua that requires the theme; modular Lua in 0.4.0
    │   ├── alacritty/            # 0.3.0
    │   ├── zsh/                  # 0.3.0 (ZDOTDIR target)
    │   ├── fastfetch/            # 0.3.0
    │   ├── quickshell/           # 0.4.0
    │   ├── yazi/                 # 0.7.0
    │   └── btop/                 # 0.7.0
    └── bin/                      # [planned 0.2.0] Deployed to ~/.local/bin/
        ├── hyprshell             # Dispatcher
        ├── hyprshell-theme       # 0.2.0
        ├── hyprshell-wall        # 0.2.0
        ├── hyprshell-cursor      # 0.2.0
        └── hyprshell-market      # 0.6.0
```

---

## 3. Installer Design

### Entrypoint and modes

`./install` supports three modes:

| Flag              | Behavior                                                                                          |
| :---------------- | :------------------------------------------------------------------------------------------------ |
| `--check`         | Runs only the `preflight` step. No changes.                                                       |
| `--run` (default) | Runs every step from scratch and truncates the state file.                                        |
| `--resume`        | Skips steps already recorded in the state file. If no state file exists it falls back to `--run`. |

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

So `base_system` at index 1 is `02-base-system.sh` and defines `module_base_system()`. **Inserting a step shifts every later file number**; the later files must be renamed with `git mv`. This is why `finalize` becomes `13-finalize.sh` once `rice_state`, `keyboard` and `greeter` are inserted before it. `ci/check-steps.sh` fails the build if any module file is missing, unlisted, or does not define its function.

### Module contract

Every module file must:

1. Start with the repetition guard (`[[ -n "${_HYPRSHELL_MOD_<NAME>_LOADED:-}" ]] && return 0`, then mark it `readonly`).
2. Define exactly one entry function named `module_<step>()`.
3. Use the logging helpers (`log_info`, `log_ok`, `log_warn`, `log_error`, `log_step`) rather than `echo`.
4. Be idempotent. Running it twice must be safe.
5. Record recoverable failures in `FAILED_PACKAGES` / `FAILED_SERVICES` instead of aborting when a retry hint is more useful than a crash.

`run_step` executes the function without an `if` wrapper, so **any failing command aborts the install** through the `ERR` trap. Typos in function names are therefore fatal, which is exactly what the CI install job exists to catch.

### State, logs and backups

| What                                       | Location                                           |
| :----------------------------------------- | :------------------------------------------------- |
| Install checkpoints (one step id per line) | `~/.local/state/hyprshell/install.state`           |
| Install logs                               | `~/.local/state/hyprshell/install-<timestamp>.log` |
| Overwritten dotfiles                       | `~/.dotfiles_backup/<timestamp>/`                  |
| Package cache                              | `~/.cache/hyprshell/`                              |

Checkpoints store step **names**, not file names, so renumbering module files never invalidates a state file. Paths can be overridden with `HYPRSHELL_STATE_FILE` and `HYPRSHELL_LOG_FILE` (used by CI).

### Step reference

| #   | Step          | Responsibility                                                                                                       |
| :-- | :------------ | :------------------------------------------------------------------------------------------------------------------- |
| 01  | `preflight`   | Pure Arch check, network, disk (min 12 GB), non-root guard                                                           |
| 02  | `base_system` | multilib, parallel downloads, base-devel, Rust                                                                       |
| 03  | `aur_helper`  | Installs `paru`                                                                                                      |
| 04  | `gpu_drivers` | Detects AMD / Intel / NVIDIA / VM and installs matching drivers                                                      |
| 05  | `zsh`         | Installs Zsh, sets `ZDOTDIR=$HOME/.config/zsh` via `/etc/zsh/zshenv`, sets default shell                             |
| 06  | `services`    | NetworkManager, PipeWire, Bluetooth, power profiles                                                                  |
| 07  | `packages`    | Installs `src/packages/*.txt`; failures are collected and reported                                                   |
| 08  | `patches`     | Builds packages that need unmerged upstream patches (see `src/patches/`)                                             |
| 09  | `dotfiles`    | Backs up and copies `src/dotfiles/*` to `~/.config/*` and `src/bin/*` to `~/.local/bin/`                             |
| 10  | `rice_state`  | `[planned 0.2.0]` Creates `~/.local/share/hyprshell/`, seeds `defaults/`, creates initial symlinks and `active.json` |
| 11  | `keyboard`    | `[planned 0.4.0]` XKB layout and console keymap                                                                      |
| 12  | `greeter`     | `[planned 0.4.0]` greetd + tuigreet, session entry                                                                   |
| 13  | `finalize`    | Cleans caches, creates XDG user dirs, post-install verification, reboot prompt                                       |

### Packages and patches

- **Packages** are plain text lists, one package per line, installed by `07-packages.sh`. Prefer repo packages; AUR packages go through `paru`. The terminal stack adds `alacritty`, `fastfetch` and `oh-my-posh-bin`.
- **Patches** live in `src/patches/<name>/` with a `meta.env` describing the upstream source and ref, plus one or more `.patch` files with explicit attribution. Module 08 clones, patches and builds them. Patches should be removed once merged upstream.

---

## 4. Runtime State (`~/.local/share/hyprshell/`) `[planned 0.2.0]`

Created by `10-rice-state.sh`. All CLI tools and Quickshell read and mutate state only through this hierarchy:

```text
~/.local/share/hyprshell/
├── registry/
│   └── index.json                # Cached catalog from `hyprshell market sync`
├── library/                      # Installed assets
│   ├── themes/<id>/
│   ├── cursors/<id>/
│   └── wallpapers/<file>
└── state/                        # Active selections
    ├── current_theme  -> ../library/themes/<id>
    ├── current_cursor -> ../library/cursors/<id>
    ├── current_wall   -> ../library/wallpapers/<file>
    └── active.json               # Consolidated active IDs + metadata
```

**Rules for state writes**

- Switch a symlink atomically: create a temp link, then `mv -T` over the old one.
- Write `active.json` atomically: write to a temp file in the same directory, then `mv`.
- `active.json` always carries a `schema_version` field so Quickshell and the CLI can detect incompatible formats.
- `library/` is only ever written by `hyprshell-market` and the installer. `state/` is only ever written by `hyprshell-theme`, `-wall` and `-cursor`.

### How applications consume themes

Application configs in `~/.config/` reference the stable `state/current_theme` symlink instead of hard-coded theme paths.

| Application      | Static config (dotfiles)                                                           | Theme-controlled file                                                                            | Picks up a switch by                                                                     |
| :--------------- | :--------------------------------------------------------------------------------- | :----------------------------------------------------------------------------------------------- | :--------------------------------------------------------------------------------------- |
| Hyprland         | `hypr/hyprland.lua` (+ modules)                                                    | `hypr.lua`, loaded with `pcall(require, <HOME>/.local/share/hyprshell/state/current_theme/hypr)` | `hyprctl reload` (verify; see note below)                                                |
| Alacritty        | `alacritty/alacritty.toml` (font, padding, keybinds)                               | `alacritty.toml` via `general.import`                                                            | Live reload on config change; verify it follows symlinked imports on the shipped version |
| Zsh + Oh My Posh | `zsh/.zshrc` runs `oh-my-posh init zsh --config .../current_theme/oh-my-posh.toml` | `oh-my-posh.toml`                                                                                | Next prompt                                                                              |
| fastfetch        | `fastfetch/config.jsonc` or `-c` flag in `.zshrc`                                  | `fastfetch.jsonc`                                                                                | Next run                                                                                 |
| Quickshell       | `quickshell/`                                                                      | `quickshell.json` + `active.json`                                                                | `FileView` hot reload                                                                    |
| Yazi, btop       | symlinks into `state/current_theme/`                                               | `yazi.toml`, `btop.theme`                                                                        | App restart or its own reload                                                            |

**Hyprland uses Lua.** Since Hyprland 0.55 the config is `~/.config/hypr/hyprland.lua`, and the old hyprlang format (`hyprland.conf`) is deprecated and scheduled for removal. HyprShell targets Lua only and requires Hyprland >= 0.55. The theme's `hypr.lua` calls `hl.config({ ... })` with colors only (`general.col.*`, shadow color, and so on); `hl.config` calls merge, so the static config and the theme never overwrite each other's settings. The static config loads the theme with `pcall(require, ...)` so a missing or broken theme logs an error instead of killing the whole config. The other `hypr*` tools (hyprlock, hypridle, hyprpaper) still use hyprlang, so their theme files stay `.conf` and are loaded with `source =`.

---

## 5. The `hyprshell` CLI `[planned 0.2.0 – 0.6.0]`

`src/bin/hyprshell` is the single entry point for keybinds, terminals and Quickshell `Process` calls. It dispatches to `hyprshell-<subcommand>`.

| Command                            | Handler            | Release | Responsibility                                                                                                                                           |
| :--------------------------------- | :----------------- | :------ | :------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `hyprshell theme apply <id>`       | `hyprshell-theme`  | 0.2.0   | Swap `current_theme`, write `active.json`, reload Hyprland and other live-reloadable apps, optionally apply the theme's recommended wallpaper and cursor |
| `hyprshell theme list` / `current` | `hyprshell-theme`  | 0.2.0   | List installed themes / print the active one                                                                                                             |
| `hyprshell wall apply <id>`        | `hyprshell-wall`   | 0.2.0   | Swap `current_wall`, update `active.json`, transition via `awww img`                                                                                     |
| `hyprshell cursor apply <id>`      | `hyprshell-cursor` | 0.2.0   | Link into `~/.local/share/icons/`, run `hyprctl setcursor`, update GTK/Qt settings                                                                       |
| `hyprshell market sync`            | `hyprshell-market` | 0.6.0   | Download `index.json` into `registry/` (validate before replacing the cache)                                                                             |
| `hyprshell market search <term>`   | `hyprshell-market` | 0.6.0   | Search the cached catalog                                                                                                                                |
| `hyprshell market install <id>`    | `hyprshell-market` | 0.6.0   | Download the `.tar.zst`, **verify sha256 against `index.json`**, extract into `library/<type>/<id>/`                                                     |
| `hyprshell market remove <id>`     | `hyprshell-market` | 0.6.0   | Remove an installed asset (refuses if active)                                                                                                            |

All subcommands support `--help`, exit non-zero on failure, and print machine-readable output with `--json` where Quickshell needs it.

---

## 6. Theme Anatomy and the Palette Pipeline `[planned 0.2.0 / 0.5.0]`

A theme is a folder containing a `manifest.json`, a canonical `colors.json`, and one generated or hand-written file per themed application (see `defaults/themes/nord/` in §2).

- `colors.json` is the **single source of truth** for color. It defines background, foreground, accents, and the ANSI palette in `#RRGGBB`.
- `tools/build-palette.py` (0.5.0) compiles `colors.json` into every app file. Until then, the Nord theme is hand-written, and the generator is considered correct when its output for Nord matches those hand-written files.
- Themes may recommend a wallpaper and cursor in `manifest.json`; applying them is optional.

---

## 7. JSON Schemas `[planned 0.5.0]`

All schemas target **JSON Schema Draft 2020-12** and live in `schemas/`. They sit between authoring tools, registry CI and the runtime so a malformed file is rejected before it can affect a desktop.

| Schema                       | Validates                                                                                              | Used by                                                      |
| :--------------------------- | :----------------------------------------------------------------------------------------------------- | :----------------------------------------------------------- |
| `colors.schema.json`         | `colors.json` in a theme: required keys and `#RRGGBB` format                                           | `build-palette.py`, `validate-registry.py`                   |
| `theme-manifest.schema.json` | Theme `manifest.json`: id, name, author, version, license, recommended wallpaper/cursor, shipped files | `new-theme.py`, `validate-registry.py`                       |
| `active-state.schema.json`   | `state/active.json` on the user's machine, with `schema_version`                                       | CLI writers, Quickshell reader                               |
| `item-manifest.schema.json`  | Registry `items/**/manifest.json`: type, release URL, `sha256`, preview, tags, per-item license        | Registry CI, `build-index.py`                                |
| `registry-index.schema.json` | Generated `index.json`: schema version, timestamp, array of item manifests (`$ref`)                    | `build-index.py`, `verify-index.py`, `hyprshell market sync` |

Authoring order: `colors` → `theme-manifest` → `active-state` → `item-manifest` → `registry-index`.

---

## 8. Marketplace and Companion Registry (`HyprShell-Registry`) `[planned 0.6.0]`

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
│   ├── themes/<id>.webp
│   ├── cursors/<id>.webp
│   └── wallpapers/<id>.webp
└── scripts/
    ├── build-index.py            # items/**/manifest.json -> index.json
    ├── package-item.sh           # Creates .tar.zst, prints sha256
    └── verify-index.py           # Validates against HyprShell schemas
```

**Schema sourcing.** Schemas are owned by `HyprShell`. Registry CI checks out `HyprShell` at a **pinned tag** and validates against `schemas/` there, so the two repos cannot silently drift.

### End-to-end flow

1. **Authoring.** A creator runs `new-theme.py` and `build-palette.py`, then `validate-registry.py`.
2. **Publishing.** The item's `manifest.json` and `.webp` preview go into `HyprShell-Registry/items/` and previews; the `.tar.zst` is attached to a GitHub Release and its `sha256` recorded in the manifest.
3. **Catalog build.** `build-index.py` merges manifests into `index.json`; `verify-index.py` validates it.
4. **Consumption.** `hyprshell market sync` (or **Refresh** in Quickshell) caches `index.json`. Quickshell renders previews and compares against `library/` to offer **Install**, **Update** or **Apply**. **Install** runs `hyprshell market install <id>`, which verifies the checksum before extracting.

**Trust model.** The catalog is plain JSON over HTTPS and every archive is pinned by `sha256`. A checksum mismatch aborts the install and leaves `library/` untouched. Extraction rejects absolute paths and `..` components, and never runs scripts from an archive.

---

## 9. CI/CD and Release Process

### Workflows

| Workflow             | Trigger                                                                            | What it does                                                                                                                                                                                                                                                |
| :------------------- | :--------------------------------------------------------------------------------- | :---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `test-install.yml`   | PRs, pushes to `main` touching `defaults/`, `src/`, `install`, weekly cron, manual | **lint**: `bash -n` on all scripts and `ci/check-steps.sh`. **arch-install**: runs `./install --check`, `--run`, `--resume` in an `archlinux:latest` container as a non-root user, asserts all packages installed and every step recorded in the state file |
| `issues.yml`         | Issue events                                                                       | Issue housekeeping                                                                                                                                                                                                                                          |
| `validate-tools.yml` | `[planned 0.5.0]`                                                                  | Runs `validate-registry.py` against `defaults/`                                                                                                                                                                                                             |
| `docs.yml`           | `[planned 0.8.0]`                                                                  | Builds Sphinx with warnings as errors                                                                                                                                                                                                                       |
| `release.yml`        | `[planned 0.1.0]`                                                                  | On tag push, builds `<tag>-install.zip` and publishes a GitHub Release from the CHANGELOG entry                                                                                                                                                             |

The weekly cron exists to catch AUR and package rot with no commits.

### Releasing

1. Branch is green, including the `arch-install` job.
2. Bump `SCRIPT_VERSION` in `src/lib/globals.sh`. It must equal the tag.
3. Add the `CHANGELOG.md` entry (Added / Modified / Fixed).
4. Merge to `main`, then tag **without a `v` prefix** (`git tag -a 0.1.0 -m "..."`).
5. `release.yml` publishes the release. Mark every `0.x` release as a **pre-release**.

---

## 10. Development Workflow

- **Target baseline.** Pure Arch Linux first. Other distributions (Arch derivatives, Debian/Ubuntu, Fedora, Gentoo) arrive after 1.0.0 as isolated layers (`src/packages/<distro>/`, `src/modules/distro/<distro>.sh`) without touching `src/dotfiles/` or `src/bin/`.
- **Branching.** One long-lived `main`. Short-lived topic branches `feat/<name>`, `fix/<name>`, `docs/<name>`, `tools/<name>`, `ci/<name>`, merged with scoped Conventional Commits (`feat(src): ...`, `fix(modules): ...`, `docs(arch): ...`, `ci(test): ...`).
- **Testing.** Develop module changes against a VM snapshot taken after step 09 so later steps can be re-run quickly with `--resume`. The greeter step in particular must be tested in a VM, because a mistake can leave no login screen.
- **Python.** Virtual environments (`.venv/`) in `docs/` and `tools/` are git-ignored; dependencies are pinned in `docs/requirements.txt` and `tools/requirements.txt`.
- **Shell style.** Bash with `set -Eeuo pipefail`, no unquoted expansions, helpers from `src/lib/`. Run `shellcheck` on every script before committing.
