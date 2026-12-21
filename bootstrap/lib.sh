#!/usr/bin/env bash
# Shared by bootstrap and capture: paths, output helpers and the edits to
# files that belong to a package.
# shellcheck disable=SC2034

export LC_ALL=C

BOOT_DIR=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)
REPO_DIR=$(dirname "$BOOT_DIR")
PKG_DIR=${BOOTSTRAP_PKG_DIR:-$BOOT_DIR/packages}
UNIT_DIR=$BOOT_DIR/units

# test hook: prefix for every system path; nothing runs through sudo then
ROOT=${BOOTSTRAP_ROOT:-}

LADYBIRD_KEY=550627EF1D1AC4D98BE05171A91E4BECC1DB2672
HARDWARE_BOARD="MAG X870E TOMAHAWK WIFI (MS-7E59)"
KERNEL_PARAMS=(nowatchdog quiet loglevel=3 zswap.enabled=0 nvme_core.default_ps_max_latency_us=0)
KERNEL_PARAMS_HW=(nvidia_drm.modeset=1 nvidia_drm.fbdev=1)

WARNINGS=()
CHANGED=()

say() { printf '\n\033[1m== %s\033[0m\n' "$*"; }
info() { printf '   %s\n' "$*"; }
warn() {
    printf '\033[33m !! %s\033[0m\n' "$*" >&2
    WARNINGS+=("$*")
}
die() {
    printf '\033[31m xx %s\033[0m\n' "$*" >&2
    exit 1
}

# a list file without comments and blank lines
list() {
    [[ -r $1 ]] || return 0
    grep -vE '^[[:space:]]*(#|$)' "$1" || true
}

same_board() {
    [[ $(cat /sys/class/dmi/id/board_name 2>/dev/null) == "$HARDWARE_BOARD" ]]
}

# Edits to files that belong to a package. One line per edit: the file, a
# regex that matches once the edit is in place, and the sed -E program that
# puts it in place. "$1" is called for every edit (apply_edit or check_edit).
edits_pacman() {
    local f=/etc/pacman.conf
    "$1" $f '^Color$' 's/^#Color$/Color/'
    "$1" $f '^ILoveCandy$' '/^Color$/a ILoveCandy'
    "$1" $f '^VerbosePkgLists$' 's/^#VerbosePkgLists$/VerbosePkgLists/'
    "$1" $f '^\[multilib\]$' '/^#\[multilib\]$/,/^#Include/ s/^#//'
    # shellcheck disable=SC2016
    "$1" $f '^\[ladybird\]$' '$ s|$|\n\n[ladybird]\nSigLevel = Required DatabaseRequired\nServer = https://pacman.ladybird.org/$arch|'
}

edits_system() {
    "$1" /etc/locale.gen '^en_US\.UTF-8 UTF-8' 's/^#(en_US\.UTF-8 UTF-8)/\1/'
    "$1" /etc/locale.gen '^de_DE\.UTF-8 UTF-8' 's/^#(de_DE\.UTF-8 UTF-8)/\1/'
    "$1" /etc/updatedb.conf '^PRUNENAMES = ".*node_modules target"' \
        's/^(PRUNENAMES = "[^"]*)"/\1 node_modules target"/'
    "$1" /etc/default/earlyoom \
        '^EARLYOOM_ARGS="-m 5 -s 50 -r 3600 --sort-by-rss --avoid \^\(Hyprland\|tmux:\.server\)\$"$' \
        's#^EARLYOOM_ARGS=.*#EARLYOOM_ARGS="-m 5 -s 50 -r 3600 --sort-by-rss --avoid ^(Hyprland|tmux:.server)$"#'
}

edits_hardware() {
    "$1" /etc/makepkg.conf '-march=znver4 -mtune=znver4' \
        's/-march=x86-64 -mtune=generic/-march=znver4 -mtune=znver4/'
    "$1" /etc/mkinitcpio.conf '^MODULES=\(nvidia nvidia_modeset nvidia_uvm nvidia_drm\)$' \
        's/^MODULES=\(\)$/MODULES=(nvidia nvidia_modeset nvidia_uvm nvidia_drm)/'
}
