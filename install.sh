#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_DIR="$SCRIPT_DIR/packages"

OFFICIAL_FILE="$PACKAGE_DIR/official.txt"
AUR_FILE="$PACKAGE_DIR/aur.txt"
FLATPAK_FILE="$PACKAGE_DIR/flatpak.txt"

DRY_RUN=0
YAY_READY=0

usage() {
    echo "Використання: ./install.sh [--dry-run]"
}

for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=1 ;;
        -h|--help) usage; exit 0 ;;
        *)
            echo "Невідомий аргумент: $arg" >&2
            usage
            exit 1
            ;;
    esac
done

if (( EUID == 0 )); then
    echo "Не запускай скрипт від root. Він сам використовує sudo."
    exit 1
fi

for file in "$OFFICIAL_FILE" "$AUR_FILE" "$FLATPAK_FILE"; do
    if [[ ! -f "$file" ]]; then
        echo "Не знайдено файл: $file" >&2
        exit 1
    fi
done

confirm() {
    local answer
    read -r -p "$1 [y/N] " answer
    [[ "$answer" =~ ^[YyДд]$ ]]
}

load_packages() {
    local file="$1"
    local -n result="$2"
    local package

    result=()

    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line//$'\r'/}"
        line="${line#"${line%%[![:space:]]*}"}"

        [[ -z "$line" || "$line" == \#* ]] && continue

        package="${line%%[[:space:]]*}"

        if [[ ! "$package" =~ ^[A-Za-z0-9@._+-]+$ ]]; then
            echo "Некоректна назва пакета у $file: $package" >&2
            exit 1
        fi

        result+=("$package")
    done < "$file"

    # Видаляємо дублікати, зберігаючи порядок.
    local -A seen=()
    local unique=()

    for package in "${result[@]}"; do
        [[ -n "${seen[$package]:-}" ]] && continue
        seen["$package"]=1
        unique+=("$package")
    done

    result=("${unique[@]}")
}

is_installed() {
    pacman -Qq "$1" &>/dev/null
}

install_official() {
    local packages=()
    local missing=()
    local package

    load_packages "$OFFICIAL_FILE" packages

    for package in "${packages[@]}"; do
        # base-devel — група, а не окремий пакет.
	if ! is_installed "$package"; then
	    missing+=("$package")
	fi
    done

    if ((${#missing[@]} == 0)); then
        echo "Усі офіційні пакети вже встановлені."
        return 0
    fi

    echo
    echo "Офіційні пакети для встановлення:"
    printf '  %s\n' "${missing[@]}"

    if ((DRY_RUN)); then
        echo
        printf 'План: sudo pacman -Syu --needed'
        printf ' %q' "${missing[@]}"
        echo
        return 0
    fi

    if confirm "Встановити відсутні офіційні пакети?"; then
        sudo pacman -Syu --needed "${missing[@]}"
    else
        echo "Встановлення офіційних пакетів пропущено."
    fi
}

install_yay() {
    if command -v yay &>/dev/null; then
        YAY_READY=1
        echo "yay уже встановлений."
        return 0
    fi

    echo
    echo "yay не знайдено."

    if ((DRY_RUN)); then
        echo "План: встановити yay через офіційний AUR-репозиторій."
        echo "Після цього можна буде встановити пакети з aur.txt."
        return 0
    fi

    if ! confirm "Встановити yay?"; then
        echo "AUR-етап буде пропущено."
        return 0
    fi

    if ! command -v git &>/dev/null; then
        echo "Не знайдено git. Спочатку встанови його через pacman."
        return 1
    fi

    if ! pacman -Qqg base-devel &>/dev/null; then
        echo "Переконайся, що група base-devel встановлена."
        if ! confirm "Встановити групу base-devel?"; then
            echo "Неможливо зібрати yay без base-devel."
            return 1
        fi
        sudo pacman -Syu --needed base-devel
    fi

    local build_dir
    build_dir="$(mktemp -d)"
    trap 'rm -rf "$build_dir"' RETURN

    git clone https://aur.archlinux.org/yay.git "$build_dir/yay"
    (
        cd "$build_dir/yay"
        makepkg -si
    )

    if ! command -v yay &>/dev/null; then
        echo "Не вдалося встановити yay." >&2
        return 1
    fi

    YAY_READY=1
    echo "yay успішно встановлений."
}

install_aur() {
    local packages=()
    local missing=()
    local package

    load_packages "$AUR_FILE" packages

    if ((${#packages[@]} == 0)); then
        echo "Список AUR-пакетів порожній."
        return 0
    fi

    for package in "${packages[@]}"; do
        if ! is_installed "$package"; then
            missing+=("$package")
        fi
    done

    if ((${#missing[@]} == 0)); then
        echo "Усі AUR-пакети вже встановлені."
        return 0
    fi

    echo
    echo "AUR-пакети для встановлення:"
    printf '  %s\n' "${missing[@]}"

    if ((DRY_RUN)); then
        echo "План: yay -S --needed ${missing[*]}"
        return 0
    fi

    if (( ! YAY_READY )); then
        echo "yay недоступний. AUR-етап пропущено."
        return 0
    fi

    if confirm "Встановити AUR-пакети?"; then
        yay -S --needed "${missing[@]}"
    else
        echo "Встановлення AUR-пакетів пропущено."
    fi
}

install_flatpak() {
    local packages=()
    local installed=()
    local missing=()
    local package

    load_packages "$FLATPAK_FILE" packages

    if ((${#packages[@]} == 0)); then
        echo "Список Flatpak-пакетів порожній."
        return 0
    fi

    if ! command -v flatpak &>/dev/null; then
        echo "Flatpak не встановлений. Переконайся, що пакет flatpak є в official.txt."
        return 0
    fi

    mapfile -t installed < <(
        flatpak list --app --columns=application 2>/dev/null || true
    )

    for package in "${packages[@]}"; do
        if ! printf '%s\n' "${installed[@]}" | grep -Fxq -- "$package"; then
            missing+=("$package")
        fi
    done

    if ((${#missing[@]} == 0)); then
        echo "Усі Flatpak-застосунки вже встановлені."
        return 0
    fi

    echo
    echo "Flatpak-застосунки для встановлення:"
    printf '  %s\n' "${missing[@]}"

    if ((DRY_RUN)); then
        echo "План: додати Flathub за потреби та встановити наведені застосунки."
        return 0
    fi

    if ! flatpak remotes --columns=name | grep -Fxq flathub; then
        if confirm "Додати репозиторій Flathub?"; then
            sudo flatpak remote-add --if-not-exists flathub \
                https://flathub.org/repo/flathub.flatpakrepo
        else
            echo "Flatpak-етап пропущено."
            return 0
        fi
    fi

    if confirm "Встановити Flatpak-застосунки?"; then
        flatpak install --assumeyes flathub "${missing[@]}"
    else
        echo "Встановлення Flatpak-застосунків пропущено."
    fi
}

echo "=================================="
echo " Arch Linux — встановлення пакетів"
echo "=================================="

if ((DRY_RUN)); then
    echo "РЕЖИМ ПЕРЕВІРКИ: жодних змін у системі."
else
    if ! confirm "Почати встановлення?"; then
        exit 0
    fi
fi

install_official
install_yay
install_aur
install_flatpak

echo
echo "Роботу install.sh завершено."
