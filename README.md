# Arch Linux Dotfiles

Personal Arch Linux configuration files, installation scripts, and package lists.

Managed with [GNU Stow](https://www.gnu.org/software/stow/) and Git.

## Contents

### Desktop Configuration

Configurations included:

- i3 — window manager
- Polybar — status bar
- Picom — compositor
- Rofi — application launcher
- Kitty — terminal emulator
- CAVA — audio visualizer
- Redshift — screen color temperature
- GTK / Qt — application appearance
- Yazi — file manager
- Other desktop-related configurations

### Installation Scripts

| Script | Description |
|---|---|
| `install.sh` | Installs regular applications and utilities |
| `install-hardware.sh` | Installs hardware-specific drivers and packages |

Both scripts support `--dry-run` to preview installation actions without modifying the system.

### Package Lists

Located in `packages/`:

| File | Description |
|---|---|
| `official.txt` | Packages from official Arch Linux repositories |
| `aur.txt` | Packages from the Arch User Repository (AUR) |
| `flatpak.txt` | Flatpak applications |
| `hardware.txt` | Reference list of hardware-specific packages |

Hardware packages are installed separately using predefined profiles to avoid installing unnecessary or incompatible drivers.

## Installation

### 1. Clone the Repository

```bash
git clone https://github.com/Planetaro/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

### 2. Install Applications

Run the regular installation script:

```bash
./install.sh
```

Preview installation actions without making changes:

```bash
./install.sh --dry-run
```

The script handles:

- Official repository packages using `pacman`
- AUR packages using `yay`
- Flatpak applications using Flathub

If `yay` is not installed, the script can bootstrap it.

### 3. Install Hardware Drivers

Run the hardware installation script with the appropriate profile:

```bash
./install-hardware.sh PROFILE
```

Available profiles:

| Profile | Description |
|---|---|
| `intel` | Intel graphics |
| `intel-legacy` | Older Intel graphics |
| `amd` | AMD graphics |
| `amd-legacy` | Older AMD graphics |
| `nvidia-open` | NVIDIA open kernel modules |
| `nouveau` | Open-source NVIDIA driver |
| `tablet-otd` | OpenTabletDriver |
| `tablet-xppen` | XP-Pen tablet driver |

Preview a profile before installation:

```bash
./install-hardware.sh intel --dry-run
```

**Important:**
- Choose the profile according to your actual hardware.
- Check driver compatibility before installation.
- Do not install conflicting graphics drivers.
- NVIDIA profiles may require kernel headers matching your installed kernel.
- Tablet drivers should be selected according to the device model.

### 4. Apply Configurations

Install GNU Stow if it is not already installed:

```bash
sudo pacman -S stow
```

Create configuration symlinks:

```bash
stow config
```

GNU Stow links the contents of `config/` into your home directory.

**Note:** Existing configuration files may conflict with Stow. Back them up before installation.

## Updating

Pull the latest repository changes:

```bash
cd ~/dotfiles
git pull --ff-only origin main
```

After modifying configurations or package lists, commit and push your changes:

```bash
git add -A
git commit -m "Update dotfiles"
git push origin main
```

Check synchronization status:

```bash
git fetch origin
git status -sb
```

## Repository Structure

```text
dotfiles/
├── .gitignore
├── README.md
├── install.sh
├── install-hardware.sh
├── packages/
│   ├── official.txt
│   ├── aur.txt
│   ├── flatpak.txt
│   └── hardware.txt
└── config/
    └── .config/
        ├── i3/
        ├── polybar/
        ├── picom/
        ├── rofi/
        ├── kitty/
        └── ...
```

## Requirements

- Arch Linux
- Bash
- Git
- GNU Stow
- Internet connection

Additional tools such as `yay` and Flatpak are handled by the installation script when needed.

## Notes

- Review package lists before installation.
- Hardware drivers are installed separately from regular applications.
- Use `--dry-run` to inspect planned changes.
- Back up existing configurations before applying Stow.

## License

Personal configuration files. Use and modify them as needed.
