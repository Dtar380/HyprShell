<!-- omit in toc -->
<p align="center">
    <img src="https://raw.githubusercontent.com/Dtar380/HyprShell/main/assets/logo/HyprShell-Card.svg" width="720" height="360" alt="banner">
</p>

<div align="center">
    <img alt="license" title="License" src="https://custom-icon-badges.demolab.com/github/license/Dtar380/HyprShell?style=for-the-badge&logo=law&logoColor=white&labelColor=1155BA&color=236AD3" height=30>
    <img alt="stars" title="stars" src="https://custom-icon-badges.demolab.com/github/stars/Dtar380/HyprShell?style=for-the-badge&logo=star&logoColor=white&label=STARS&labelColor=9133D4&color=A444E0" height=30>
    <img alt="release" title="release" src="https://img.shields.io/github/v/release/Dtar380/HyprShell?include_prereleases&display_name=tag&style=for-the-badge&label=Release&labelColor=488207&color=55960c" height=30>
    <img alt="Visitors" title="Visitors" src="https://viewcounterpython.onrender.com/Dtar380/HyprShell" height=30>
    <img alt="open issues" title="open issues" src="https://custom-icon-badges.demolab.com/github/issues/Dtar380/HyprShell?style=for-the-badge&logo=issue-opened&logoColor=white&label=open%20issues&labelColor=CE4630&color=E05D44" height=30>
</div>

<!-- omit in toc -->
## A terminal first Hyprland + Quickshell auto installable rice

**HyprShell** is a idempotent auto installable rice that uses Hyprland as its window manager and Quickshell for widget display with a terminal first philosophy. <br>
**HyprShell** is orientated towards any Arch user that doesn't want to spend time tinkering with their configs giving an out of the box cozy and intuitive desktop environment.

<!-- omit in toc -->
## :bookmark_tabs: **Table of Contents**

- [:blue\_heart: **Main Features**](#blue_heart-main-features)
- [:arrow\_down: **Installation**](#arrow_down-installation)
- [:memo:  **Working On**](#memo--working-on)
- [:open\_file\_folder: **Known Issues**](#open_file_folder-known-issues)
- [:scroll: **License**](#scroll-license)
- [:money\_with\_wings: **Sponsorship**](#money_with_wings-sponsorship)

## :blue_heart: **Main Features**

- **Full configuration of all applications**
- **Quickshell widgets and tools**
- **Easy config menus and intuitive files**
- **Theme and wallpaper switchers**
- **[Marketplace](https://github.com/Dtar380/HyprShell-Registry) for themes and wallpapers**

## :arrow_down: **Installation**

**Prerequisites**:
- Arch Linux freshly installed with a non root user.
- Internet connection on the system.
- Git, curl, pacman and sudo.

**Recomended instalation. Download release**:
```shell
# Download release zip file
curl -LO https://github.com/Dtar380/HyprShell/releases/download/<version-tag>/<version-tag>-install.zip
# Unzip and move into directory
unzip <version-tag>-install.zip -d /tmp/HyprShell
cd /tmp/HyprShell

# Make the install script executable and execute it
sudo chmod +x ./install
./install --run
```

**Cloning the repo and running the install**:
```shell
# Clone the repo
git clone https://github.com/Dtar380/HyprShell.git /tmp/HyprShell
cd /tmp/HyprShell

# Make the install script executable and execute it
sudo chmod +x ./install
./install --run
```

> [!NOTE]
> The install script will do preflight checks, if any of them fail you'll be prompted with the error and the steps you'll need to follow to fix it

## :memo:  **Working On**

Already Planned releases

| VERSION | INCLUDES                                                            |
|---------|---------------------------------------------------------------------|
| 0.1.0   | Base installer (preflight → dotfiles, shared libs)                  |
| 0.2.0   | Theme engine: `hyprshell` CLI, rice state, Nord (Hyprland colors)   |
| 0.3.0   | Terminal stack: Alacritty, Zsh, Oh My Posh, fastfetch (all themed)  |
| 0.4.0   | Installer complete: keyboard + greeter modules, Quickshell UI       |
| 0.5.0   | JSON schemas + authoring tools (validate, build-palette, new-theme) |
| 0.6.0   | Marketplace: `HyprShell-Registry`, `hyprshell market`, CI           |
| 0.7.0   | Remaining app configs (Yazi, btop, ...)                             |
| 1.0.0   | Docs polish + bugfixes (stable release)                             |

Feel free to open Feature Requests at [issues](https://github.com/Dtar380/WorkspaceAutomation/issues/new/choose).

## :open_file_folder: **Known Issues**

There is no known issues on the project, you can submit yours to [issues](https://github.com/Dtar380/MinecraftDockerCLI/issues/new/choose).

## :scroll: **License**

This project is distributed under the MIT license.
See the [LICENSE](LICENSE).

## :money_with_wings: **Sponsorship**

You can support me and the project with a donation to my Ko-Fi.
