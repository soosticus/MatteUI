#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
    printf 'Usage: %s /path/to/World\\ of\\ Warcraft/<client>/Interface/AddOns\n' "$0" >&2
    exit 2
fi

if [[ ! -d "$1" ]]; then
    printf 'AddOns directory does not exist: %s\n' "$1" >&2
    exit 1
fi

project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
addon_dir="$project_dir/MatteUI"
addons_dir=$(cd -- "$1" && pwd -P)
target="$addons_dir/MatteUI"

if [[ ! -f "$addon_dir/MatteUI.toc" ]]; then
    printf 'Addon source not found: %s\n' "$addon_dir" >&2
    exit 1
fi

if [[ -L "$target" && -d "$target" && "$(cd -- "$target" && pwd -P)" == "$addon_dir" ]]; then
    printf 'Already linked: %s -> %s\n' "$target" "$addon_dir"
    exit 0
fi

if [[ -e "$target" || -L "$target" ]]; then
    printf 'Refusing to replace existing path: %s\n' "$target" >&2
    exit 1
fi

ln -sT -- "$addon_dir" "$target"
printf 'Linked: %s -> %s\n' "$target" "$addon_dir"
printf 'Restart WoW or use /reload after editing addon files.\n'
