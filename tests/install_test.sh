#!/usr/bin/env bash
set -euo pipefail

project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
installer="$project_dir/scripts/install.sh"
temp_dir=$(mktemp -d)
addons_dir="$temp_dir/Interface/Add Ons"
cleanup() {
    rm -f -- "$addons_dir/SlateUI" "$temp_dir/conflict/SlateUI"
    rmdir -- "$addons_dir" "$temp_dir/Interface" "$temp_dir/conflict" "$temp_dir"
}
trap cleanup EXIT
mkdir -p -- "$addons_dir" "$temp_dir/conflict"

if "$installer" > /dev/null 2>&1; then
    echo "Expected missing arguments to fail" >&2
    exit 1
fi
if "$installer" "$temp_dir/missing" > /dev/null 2>&1; then
    echo "Expected a missing AddOns directory to fail" >&2
    exit 1
fi

"$installer" "$addons_dir"
[[ -L "$addons_dir/SlateUI" ]]
[[ "$addons_dir/SlateUI/SlateUI.toc" -ef "$project_dir/SlateUI/SlateUI.toc" ]]
"$installer" "$addons_dir"

printf 'existing data\n' > "$temp_dir/conflict/SlateUI"
if "$installer" "$temp_dir/conflict" > /dev/null 2>&1; then
    echo "Expected an existing target to be preserved" >&2
    exit 1
fi
[[ $(< "$temp_dir/conflict/SlateUI") == "existing data" ]]
rm -- "$temp_dir/conflict/SlateUI"
ln -s -- "$temp_dir/missing" "$temp_dir/conflict/SlateUI"
if "$installer" "$temp_dir/conflict" > /dev/null 2>&1; then
    echo "Expected a broken symlink to be preserved" >&2
    exit 1
fi
[[ -L "$temp_dir/conflict/SlateUI" ]]
echo "Installer checks passed"
