# Arch Linux Dotfiles

Personal desktop environment configuration files for Arch Linux.

Managed with [GNU Stow](https://www.gnu.org/software/stow/) and Git.

## Contents

Configurations included:

- i3 — window manager
- Polybar — status bar
- Picom — compositor
- Rofi — application launcher
- Kitty — terminal emulator
- CAVA — audio visualizer
- Redshift — screen color temperature
- GTK / Qt — application appearance
- Thunar — file manager
- Other desktop-related configurations

## Installation

Install Git and GNU Stow:

```bash
sudo pacman -S git stow
```

Clone the repository:

```bash
git clone YOUR_REPOSITORY_URL ~/dotfiles
cd ~/dotfiles
```

Create configuration symlinks:

```bash
stow config
```

GNU Stow will link the contents of `config/.config/` into `~/.config/`.

**Note:** Existing configuration files may conflict with Stow. Back them up before installation.

## Updating

After changing configurations:

```bash
cd ~/dotfiles
git add -A
git commit -m "Update desktop configurations"
```

## Structure

```text
dotfiles/
├── .gitignore
├── README.md
└── config/
    └── .config/
        ├── i3/
        ├── polybar/
        ├── picom/
        ├── rofi/
        ├── kitty/
        └── ...
```
