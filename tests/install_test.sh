#!/usr/bin/env bash
set -euo pipefail

project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
installer="$project_dir/scripts/install.sh"
temp_dir=$(mktemp -d)
addons_dir="$temp_dir/Interface/Add Ons"
cleanup() {
    rm -f -- "$addons_dir/MatteUI" "$temp_dir/conflict/MatteUI"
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
[[ -L "$addons_dir/MatteUI" ]]
[[ "$addons_dir/MatteUI/MatteUI.toc" -ef "$project_dir/MatteUI/MatteUI.toc" ]]
"$installer" "$addons_dir"

printf 'existing data\n' > "$temp_dir/conflict/MatteUI"
if "$installer" "$temp_dir/conflict" > /dev/null 2>&1; then
    echo "Expected an existing target to be preserved" >&2
    exit 1
fi
[[ $(< "$temp_dir/conflict/MatteUI") == "existing data" ]]
rm -- "$temp_dir/conflict/MatteUI"
ln -s -- "$temp_dir/missing" "$temp_dir/conflict/MatteUI"
if "$installer" "$temp_dir/conflict" > /dev/null 2>&1; then
    echo "Expected a broken symlink to be preserved" >&2
    exit 1
fi
[[ -L "$temp_dir/conflict/MatteUI" ]]
echo "Installer checks passed"
