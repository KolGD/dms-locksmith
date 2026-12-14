#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: bash install.sh [--plugin-only | --with-adapter [--systemd] | --uninstall]

  --plugin-only   Register the local DMS plugin (default).
  --with-adapter   Also prepare a separate patched checkout of DMS 2.1.2.
  --systemd        Save the patched UI path for the dms.service user unit.
  --uninstall      Remove the plugin link and the Locksmith service drop-in.

Run as your desktop user. The script does not restart DMS.
EOF
}

die() {
    printf 'Locksmith: %s\n' "$*" >&2
    exit 1
}

mode=${1:---plugin-only}
systemd=false
if [[ "$mode" == --with-adapter && "${2:-}" == --systemd ]]; then
    systemd=true
    shift
fi
if (( $# > 1 )); then
    usage >&2
    exit 2
fi
case "$mode" in
    --help|-h) usage; exit 0 ;;
    --plugin-only|--with-adapter|--uninstall) ;;
    *) usage >&2; exit 2 ;;
esac

(( EUID != 0 )) || die "Run without sudo."
repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
config_dir=${XDG_CONFIG_HOME:-"$HOME/.config"}
data_dir=${XDG_DATA_HOME:-"$HOME/.local/share"}/locksmith
plugin_dir=$config_dir/dms/plugins
plugin_link=$plugin_dir/Locksmith
checkout=$data_dir/dux-shell-v2.1.2
shell_dir=$checkout/quickshell
drop_in=$config_dir/systemd/user/dms.service.d/90-locksmith.conf

render_drop_in() {
    local path=$shell_dir
    path=${path//\\/\\\\}
    path=${path//\"/\\\"}
    path=${path//%/%%}
    printf '# Managed by the Locksmith installer\n[Service]\nEnvironment="DMS_SHELL_DIR=%s"\n' "$path"
}

if "$systemd"; then
    [[ "$shell_dir" == /* && "$shell_dir" != *$'\n'* && "$shell_dir" != *$'\r'* ]] \
        || die "The DMS UI path must be absolute and fit on one line."
    if [[ -e "$drop_in" || -L "$drop_in" ]]; then
        [[ ! -L "$drop_in" && -f "$drop_in" ]] && render_drop_in | cmp -s -- "$drop_in" - \
            || die "Already exists with different content: $drop_in"
    fi
fi

if [[ -L "$plugin_link" && "$plugin_link" -ef "$repo_dir" ]]; then
    if [[ "$mode" == --uninstall ]]; then
        unlink -- "$plugin_link"
        printf 'Removed plugin link: %s\n' "$plugin_link"
    fi
elif [[ -e "$plugin_link" || -L "$plugin_link" ]]; then
    die "Already exists and is not a symlink to this repository: $plugin_link"
elif [[ "$mode" == --uninstall ]]; then
    printf 'No plugin link at %s\n' "$plugin_link"
fi
if [[ "$mode" == --uninstall ]]; then
    if [[ ! -L "$drop_in" && -f "$drop_in" ]] && render_drop_in | cmp -s -- "$drop_in" -; then
        rm -- "$drop_in"
        printf 'Removed Locksmith service drop-in: %s\n' "$drop_in"
        printf 'To apply, run: systemctl --user daemon-reload\n'
    fi
    printf 'Presets and any patched DMS checkout are still on disk. See docs/install.md for rollback.\n'
    exit 0
fi

command -v dms >/dev/null || die "DMS is required. Install DMS for your desktop session first."
[[ -f "$repo_dir/plugin.json" && -f "$repo_dir/Settings.qml" ]] || die "Keep install.sh in the full Locksmith repository."

if [[ "$mode" == --with-adapter ]]; then
    command -v git >/dev/null || die "Git is required to prepare the DMS adapter."
    command -v python3 >/dev/null || die "Python 3 is required to check the DMS source."

    version=$(dms version)
    [[ "$version" =~ ^dms[[:space:]]v2\.1\.2([[:space:]]|$) ]] || die "The adapter requires DMS 2.1.2. Installed: $version"

    upstream_commit=43255a46ea01e9d0de1fe8ce9897c0d71566b2a8
    common_commit=0877466a25b8e191a865bf75d0e500de6351ae04
    patch_file=$repo_dir/integration/dms-v2.1.2.patch
    [[ -f "$patch_file" ]] || die "Missing adapter patch: $patch_file"

    mkdir -p -- "$data_dir"
    temporary=$(mktemp -d "$data_dir/.install.XXXXXXXX")
    trap 'rm -rf -- "$temporary"' EXIT

    source_dir=$checkout
    if [[ ! -e "$checkout" && ! -L "$checkout" ]]; then
        source_dir=$temporary/dux-shell
        git clone --branch v2.1.2 --depth 1 --recurse-submodules --shallow-submodules \
            https://github.com/duxlabs-dev/dux-shell.git "$source_dir"
    fi

    [[ ! -L "$source_dir" && -e "$source_dir/.git" && -f "$source_dir/quickshell/shell.qml" ]] \
        || die "Expected a separate DMS checkout at $source_dir"
    [[ $(git -C "$source_dir" rev-parse HEAD) == "$upstream_commit" ]] \
        || die "This checkout is not the pinned DMS 2.1.2 revision: $source_dir"
    common_status=$(git -C "$source_dir" submodule status -- dux-qml-common)
    [[ "$common_status" == " $common_commit dux-qml-common"* && -d "$source_dir/quickshell/DCommon" ]] \
        || die "The dux-qml-common submodule is missing or points at another revision in $source_dir"

    if git -C "$source_dir" apply --reverse --check "$patch_file" >/dev/null 2>&1; then
        printf 'DMS adapter already applied.\n'
    else
        if ! python3 "$repo_dir/tools/prepare-dms-adapter.py" "$source_dir" --upgrade --output "$temporary/patch"; then
            die "The adapter needs original DMS 2.1.2 files or the previous Locksmith patch."
        fi
        cmp -s -- "$temporary/patch/locksmith.patch" "$patch_file" \
            || die "The supplied adapter patch differs from the generated patch."
        upgrade_patch=$temporary/patch/upgrade.patch
        git -C "$source_dir" apply --check "$upgrade_patch"
        git -C "$source_dir" apply "$upgrade_patch"
    fi

    if [[ "$source_dir" != "$checkout" ]]; then
        mv -T --no-clobber -- "$source_dir" "$checkout"
        [[ ! -e "$source_dir" ]] || die "Another checkout appeared at $checkout. Run the installer again."
    fi
    printf 'Patched DMS UI: %s/quickshell\n' "$checkout"
fi

mkdir -p -- "$plugin_dir"
if [[ ! -L "$plugin_link" || ! "$plugin_link" -ef "$repo_dir" ]]; then
    ln -sT -- "$repo_dir" "$plugin_link"
fi
printf 'Plugin link: %s\n' "$plugin_link"

if "$systemd"; then
    if [[ ! -e "$drop_in" ]]; then
        mkdir -p -- "$(dirname -- "$drop_in")"
        staged_drop_in=$(mktemp "${drop_in}.XXXXXXXX")
        trap 'rm -rf -- "$temporary"; rm -f -- "$staged_drop_in"' EXIT
        render_drop_in > "$staged_drop_in"
        mv -T --no-clobber -- "$staged_drop_in" "$drop_in"
    fi
    [[ ! -L "$drop_in" && -f "$drop_in" ]] && render_drop_in | cmp -s -- "$drop_in" - \
        || die "Service drop-in changed while installing: $drop_in"
    printf 'DMS service drop-in: %s\n' "$drop_in"
    printf 'To apply from an unlocked desktop, run: systemctl --user daemon-reload && systemctl --user restart dms.service\n'
elif [[ "$mode" == --with-adapter ]]; then
    printf 'Follow docs/install.md to launch this UI with your current DMS startup method.\n'
else
    printf 'For the native password field, run this installer again with --with-adapter.\n'
fi
if [[ "$mode" == --with-adapter ]]; then
    printf 'After launching the patched UI, open plugin settings with: dms -c %q ipc call settings openWith plugin:locksmith\n' "$shell_dir"
else
    printf 'Refresh the plugin list with: dms ipc call plugin-scan scan\n'
    printf 'Open plugin settings with: dms ipc call settings openWith plugin:locksmith\n'
fi
