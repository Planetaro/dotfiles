#!/usr/bin/env bash
set -Eeuo pipefail

DRY_RUN=0
PROFILE=""

usage() {
    cat <<'EOF'
Використання:
  ./install-hardware.sh [--dry-run] <профіль>

Профілі:
  intel          Intel: мікрокод, медіадрайвер, Vulkan
  intel-legacy   Intel: мікрокод, старіший VA-API драйвер
  amd            AMD: Vulkan, AMDGPU для Xorg
  amd-legacy     Старіші AMD/ATI: Vulkan, ATI для Xorg
  nvidia-open    NVIDIA: відкритий модуль DKMS
  nouveau        NVIDIA: відкритий драйвер Nouveau
  tablet-otd     OpenTabletDriver
  tablet-xppen   XP-Pen

Приклади:
  ./install-hardware.sh --dry-run intel
  ./install-hardware.sh amd
  ./install-hardware.sh nvidia-open
  ./install-hardware.sh tablet-otd
EOF
}

while (($#)); do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        -h|--help) usage; exit 0 ;;
        intel|intel-legacy|amd|amd-legacy|nvidia-open|nouveau|tablet-otd|tablet-xppen)
            if [[ -n "$PROFILE" ]]; then
                echo "Вкажи лише один профіль." >&2
                exit 1
            fi
            PROFILE="$1"
            ;;
        *)
            echo "Невідомий аргумент: $1" >&2
            usage
            exit 1
            ;;
    esac
    shift
done

if [[ -z "$PROFILE" ]]; then
    usage
    exit 1
fi

if (( EUID == 0 )); then
    echo "Не запускай скрипт від root. Він сам використовує sudo."
    exit 1
fi

OFFICIAL=()
AUR=()

case "$PROFILE" in
    intel)
        OFFICIAL=(intel-ucode intel-media-driver vulkan-intel)
        ;;
    intel-legacy)
        OFFICIAL=(intel-ucode libva-intel-driver vulkan-intel)
        ;;
    amd)
        OFFICIAL=(vulkan-radeon lib32-vulkan-radeon xf86-video-amdgpu)
        ;;
    amd-legacy)
        OFFICIAL=(vulkan-radeon lib32-vulkan-radeon xf86-video-ati)
        ;;
    nvidia-open)
        OFFICIAL=(linux-headers nvidia-open-dkms nvidia-utils lib32-nvidia-utils)
        ;;
    nouveau)
        OFFICIAL=(vulkan-nouveau xf86-video-nouveau)
        ;;
    tablet-otd)
        OFFICIAL=(dotnet-runtime-10.0)
        AUR=(opentabletdriver-git)
        ;;
    tablet-xppen)
        AUR=(xp-pen-tablet)
        ;;
esac

confirm() {
    local answer
    read -r -p "$1 [y/N] " answer
    [[ "$answer" =~ ^[YyДд]$ ]]
}

is_installed() {
    pacman -Qq "$1" &>/dev/null
}

install_official() {
    local missing=()
    local package

    for package in "${OFFICIAL[@]}"; do
        if ! is_installed "$package"; then
            missing+=("$package")
        fi
    done

    if ((${#missing[@]} == 0)); then
        echo "Усі офіційні пакети профілю вже встановлені."
        return 0
    fi

    echo
    echo "Офіційні пакети:"
    printf '  %s\n' "${missing[@]}"

    if ((DRY_RUN)); then
        printf 'План: sudo pacman -Syu --needed'
        printf ' %q' "${missing[@]}"
        echo
        return 0
    fi

    if confirm "Встановити ці пакети?"; then
        sudo pacman -Syu --needed "${missing[@]}"
    else
        echo "Офіційні пакети пропущено."
    fi
}

install_aur() {
    local missing=()
    local package

    for package in "${AUR[@]}"; do
        if ! is_installed "$package"; then
            missing+=("$package")
        fi
    done

    if ((${#missing[@]} == 0)); then
        echo "Усі AUR-пакети профілю вже встановлені."
        return 0
    fi

    echo
    echo "AUR-пакети:"
    printf '  %s\n' "${missing[@]}"

    if ((DRY_RUN)); then
        echo "План: yay -S --needed ${missing[*]}"
        if ! command -v yay &>/dev/null; then
            echo "Увага: для цього етапу спочатку потрібен yay."
        fi
        return 0
    fi

    if ! command -v yay &>/dev/null; then
        echo "yay не встановлений. Спочатку запусти install.sh."
        return 0
    fi

    if confirm "Встановити AUR-пакети?"; then
        yay -S --needed "${missing[@]}"
    else
        echo "AUR-пакети пропущено."
    fi
}

echo "=================================="
echo " Arch Linux — драйвери та обладнання"
echo "=================================="
echo "Обраний профіль: $PROFILE"

if ((DRY_RUN)); then
    echo "РЕЖИМ ПЕРЕВІРКИ: жодних змін у системі."
fi

case "$PROFILE" in
    nvidia-open)
        echo
        echo "Увага: перевір сумісність GPU з nvidia-open."
        echo "Потрібні заголовки ядра, яке фактично використовується."
        echo "linux-headers у цьому профілі підходить для стандартного ядра linux."
        ;;
    nouveau)
        echo
        echo "Увага: Nouveau — альтернативний відкритий драйвер NVIDIA."
        echo "Не перемикайся з пропрієтарного драйвера без перевірки конфліктів."
        ;;
    tablet-otd|tablet-xppen)
        echo
        echo "Перевір сумісність драйвера з точною моделлю планшета."
        echo "Не встановлюй обидва драйвери одночасно без перевірки."
        ;;
esac

if ((DRY_RUN == 0)); then
    if ! confirm "Продовжити з профілем $PROFILE?"; then
        exit 0
    fi
fi

if ((${#OFFICIAL[@]})); then
    install_official
fi

if ((${#AUR[@]})); then
    install_aur
fi

echo
echo "Роботу install-hardware.sh завершено."
