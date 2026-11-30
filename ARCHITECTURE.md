# HyprShell Architecture & Repository Scaffolding

**HyprShell** is a modular, CLI-first Arch Linux ricing environment built around **Hyprland**, **Quickshell**, and **Zsh**, paired with an extensible local and remote marketplace for color themes, cursor packs, and wallpapers.

---

## 1. Core Architectural Principles

1. **CLI-First Execution, UI-Driven Presentation:**
   All state mutations—switching themes, setting wallpapers, activating cursor packs, syncing catalogs, and verifying downloads—are handled by standalone shell utilities in `~/.local/bin/hyprshell*`. **Quickshell** acts strictly as a reactive frontend that reads local JSON/symlinks and invokes `hyprshell` subcommands.
2. **Offline-Ready Defaults + Externalized Registry:**
   The core `HyprShell` repository ships with a lightweight built-in starter pack (`defaults/`) so a fresh install works completely offline. Heavy marketplace assets (4K wallpapers, cursor archives, community themes) live in a companion repository (`HyprShell-Registry`) and GitHub Releases.
3. **Clear Separation of Concerns:**
   - **Runtime Implementation (`src/`):** Everything deployed to the target Arch system (`lib/`, `modules/`, `packages/`, `dotfiles/`, `bin/`, `patches/`).
   - **Authoring & Validation (`tools/` & `schemas/`):** Python utilities and JSON Schemas used by contributors and CI to generate and validate themes and registry manifests.
   - **Documentation (`docs/`):** Sphinx documentation built for Read the Docs.
4. **Idempotent, Resumable Installation:**
   System provisioning is split into numbered, checkpointed phases (`src/modules/01-*.sh` … `13-*.sh`) backed by shared helpers (`src/lib/`), allowing safe `--check` dry runs and `--resume` recovery.

---

## 2. Repository Scaffolding (`HyprShell`)

```text
HyprShell/
├── README.md                     # Project overview, quickstart, and MIT license badge
├── ARCHITECTURE.md               # System design, directory layout, and data flow
├── LICENSE                       # MIT License
├── .gitignore                    # Python/Sphinx/venv, installer logs, and local state
├── .gitattributes                # Enforces LF line endings across WSL/Linux and binary rules
├── .readthedocs.yaml             # Read the Docs build specification
├── install                       # Thin CLI entrypoint (--check, --run, --resume)
│
├── docs/                         # Sphinx documentation source
│   ├── conf.py
│   ├── index.rst
│   ├── requirements.txt
│   ├── getting-started.rst
│   ├── configuration.rst
│   ├── cli-reference.rst
│   └── authoring-themes.rst
│
├── tools/                        # Python creator & validation tooling
│   ├── requirements.txt          # jsonschema, pillow, etc.
│   ├── new-theme.py              # Scaffolds a new theme folder + manifest.json + colors.json
│   ├── build-palette.py          # Compiles canonical colors.json into app-specific configs
│   └── validate-registry.py      # Validates manifests, colors, schemas, and sha256 hashes
│
├── schemas/                      # JSON Schema definitions (Draft 2020-12 / Draft-07)
│   ├── theme-manifest.schema.json
│   ├── colors.schema.json
│   ├── item-manifest.schema.json
│   ├── registry-index.schema.json
│   └── active-state.schema.json
│
├── defaults/                     # Built-in offline starter pack (copied on initial install)
│   ├── themes/
│   │   └── nord/
│   │       ├── manifest.json
│   │       ├── colors.json
│   │       ├── hypr.conf
│   │       ├── quickshell.json
│   │       ├── oh-my-posh.toml
│   │       ├── yazi.toml
│   │       └── btop.theme
│   ├── cursors/
│   │   └── bibata-modern-ice/
│   └── wallpapers/
│       └── nord-peaks.png
│
└── src/                          # Core system runtime & installer implementation
    ├── lib/                      # Shared POSIX/Bash helper libraries
    │   ├── log.sh                # Structured colored logging & file output
    │   ├── state.sh              # Checkpoint tracking (phase_run, phase_is_done)
    │   └── sudo.sh               # Privilege elevation & keep-alive helpers
    ├── modules/                  # Ordered Arch Linux installation phases
    │   ├── 01-preflight.sh       # OS check (pure Arch), network, disk, non-root guard
    │   ├── 02-base-system.sh     # multilib, parallel downloads, base-devel, rust
    │   ├── 03-aur-helper.sh      # paru installation
    │   ├── 04-gpu-drivers.sh     # Hardware detection (AMD / Intel / NVIDIA / VM)
    │   ├── 05-zsh.sh             # Zsh installation & ZDOTDIR setup (/etc/zsh/zshenv)
    │   ├── 06-services.sh        # NetworkManager, PipeWire, Bluetooth, power profiles
    │   ├── 07-packages.sh        # Installs packages/{base,desktop,fonts}.txt
    │   ├── 08-patches.sh         # Applies source patches (e.g., ueberzugpp)
    │   ├── 09-dotfiles.sh        # Deploys src/dotfiles/* -> ~/.config/*
    │   ├── 10-rice-state.sh      # Initializes ~/.local/share/hyprshell & starter defaults
    │   ├── 11-keyboard.sh        # XKB / console keymap setup
    │   ├── 12-greeter.sh         # greetd + tuigreet / session configuration
    │   └── 13-finalize.sh        # Summary, verification checks, reboot prompt
    ├── packages/                 # Declarative package lists
    │   ├── base.txt
    │   ├── desktop.txt
    │   ├── fonts.txt
    │   └── optional/
    │       └── apps.txt
    ├── dotfiles/                 # User configuration templates deployed to ~/.config/
    │   ├── hypr/
    │   ├── quickshell/
    │   ├── yazi/
    │   └── zsh/
    ├── bin/                      # Executable CLI tools deployed to ~/.local/bin/
    │   ├── hyprshell             # Unified top-level dispatcher
    │   ├── hyprshell-theme       # Theme switcher & live app reloader
    │   ├── hyprshell-wall        # Wallpaper switcher (awww integration)
    │   ├── hyprshell-cursor      # Hyprcursor + Xcursor + GTK/Qt cursor switcher
    │   └── hyprshell-market      # Registry sync, search, checksum verify & install
    └── patches/                  # Upstream patches with explicit attribution
        └── ueberzugpp-pr293.patch
```

---

## 3. Target System Runtime State (`~/.local/share/hyprshell/`)

During installation (`10-rice-state.sh`), HyprShell provisions a dedicated XDG data directory on the user's machine. All CLI tools and Quickshell widgets read and mutate state exclusively through this hierarchy:

```text
~/.local/share/hyprshell/
├── registry/
│   └── index.json                # Cached remote catalog fetched via `hyprshell market sync`
├── library/                      # Persistent storage of installed assets
│   ├── themes/
│   │   ├── nord/                 # Seeded from defaults/
│   │   └── catppuccin-mocha/     # Installed from marketplace
│   ├── cursors/
│   │   └── bibata-modern-ice/
│   └── wallpapers/
│       └── nord-peaks.png
└── state/                        # Active symlinks & atomic JSON state
    ├── current_theme  -> ../library/themes/nord
    ├── current_cursor -> ../library/cursors/bibata-modern-ice
    ├── current_wall   -> ../library/wallpapers/nord-peaks.png
    └── active.json               # Consolidated active IDs & metadata watched by Quickshell
```

### App Config Integration via Symlinks
Application configs inside `~/.config/` reference the stable symlinks in `~/.local/share/hyprshell/state/` rather than hardcoded theme paths:
- **Hyprland:** `source = ~/.local/share/hyprshell/state/current_theme/hypr.conf`
- **Quickshell:** Watches `~/.local/share/hyprshell/state/active.json` and `current_theme/quickshell.json` via `FileView` for hot-reloading colors without restarting the shell.
- **Oh My Posh:** `--config ~/.local/share/hyprshell/state/current_theme/oh-my-posh.toml`
- **Yazi & btop:** Symlinked theme files pointing into `state/current_theme/`.

---

## 4. How the `hyprshell` CLI Dispatcher Works

`src/bin/hyprshell` is the single entry point exposed to keybinds, terminals, and Quickshell `Process` calls:

| Command | Handler | Responsibility |
| :--- | :--- | :--- |
| `hyprshell theme apply <id>` | `hyprshell-theme` | Updates `state/current_theme`, writes `state/active.json`, reloads Hyprland (`hyprctl reload`), and optionally applies the theme's recommended wallpaper/cursor. |
| `hyprshell wall apply <id>` | `hyprshell-wall` | Updates `state/current_wall`, updates `state/active.json`, and transitions the wallpaper via `awww img`. |
| `hyprshell cursor apply <id>` | `hyprshell-cursor` | Links cursor assets into `~/.local/share/icons/`, runs `hyprctl setcursor`, and updates Hyprland/GTK/Qt cursor settings. |
| `hyprshell market sync` | `hyprshell-market` | Downloads the latest `index.json` from `HyprShell-Registry` into `registry/index.json`. |
| `hyprshell market install <id>` | `hyprshell-market` | Fetches the release `.tar.zst` archive, verifies its `sha256` checksum against `index.json`, and extracts it into `library/<type>/<id>/`. |

---

## 5. Marketplace & Companion Registry (`HyprShell-Registry`)

To keep `HyprShell` fast to clone and free of large binary blobs, marketplace assets live in a separate companion repository (`HyprShell-Registry`):

```text
HyprShell-Registry/
├── README.md
├── LICENSE                       # MIT for scripts/metadata; per-item licenses in manifests
├── CONTRIBUTING.md
├── .github/workflows/
│   ├── validate.yml              # Runs schema + sha256 validation on PRs
│   └── build-release.yml         # Compiles index.json & packages release archives
├── index.json                    # Auto-generated master catalog (never hand-edited)
├── items/                        # Source-of-truth per-item manifests
│   ├── themes/<id>/manifest.json
│   ├── cursors/<id>/manifest.json
│   └── wallpapers/<id>/manifest.json
├── previews/                     # Lightweight WebP thumbnails (<150 KB) for Quickshell
│   ├── themes/<id>.webp
│   ├── cursors/<id>.webp
│   └── wallpapers/<id>.webp
└── scripts/
    ├── build-index.py            # Compiles items/**/manifest.json -> index.json
    ├── package-item.sh           # Creates .tar.zst archives + prints sha256
    └── verify-index.py           # Validates against HyprShell/schemas/*.schema.json
```

### End-to-End Marketplace Flow
1. **Authoring:** A creator runs `tools/new-theme.py` and `tools/build-palette.py` in `HyprShell` to generate a theme from `colors.json`, then validates it with `tools/validate-registry.py`.
2. **Publishing:** The item's `manifest.json` and `.webp` preview are added to `HyprShell-Registry/items/`, and its packaged `.tar.zst` archive is attached to a GitHub Release with its `sha256` hash recorded in the manifest.
3. **Catalog Compilation:** `scripts/build-index.py` merges all item manifests into the root `index.json`.
4. **Client Consumption:**
   - The user runs `hyprshell market sync` (or clicks **Refresh** in Quickshell).
   - Quickshell reads `~/.local/share/hyprshell/registry/index.json`, renders `previews/` thumbnails, and cross-checks `library/` to show **Install**, **Update**, or **Apply**.
   - Clicking **Install** invokes `hyprshell market install <id>`, which verifies the `sha256` digest before extracting into `library/`.

---

## 6. Development & Branching Workflow

- **Target Baseline:** Pure Arch Linux first. Multi-distro adapters (Arch derivatives, Debian/Ubuntu, Fedora, Gentoo) will be introduced later via isolated `src/packages/<distro>/` and `src/modules/distro/<distro>.sh` layers without altering `dotfiles/` or `src/bin/`.
- **Git Strategy:**
  - Single long-lived `main` branch keeping `src/`, `tools/`, `docs/`, `schemas/`, and `defaults/` synchronized.
  - Short-lived topic branches (`feat/<name>`, `fix/<name>`, `docs/<name>`, `tools/<name>`) merged via scoped Conventional Commits (e.g., `feat(src): ...`, `feat(tools): ...`, `docs(arch): ...`).
- **Python Environments:** Local virtual environments (`.venv/`) inside `docs/` and `tools/` are ignored via the root `.gitignore`, with explicit dependencies pinned in `docs/requirements.txt` and `tools/requirements.txt`.
