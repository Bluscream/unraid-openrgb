#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
readonly SCRIPT_DIR

version=""
repository=""
release_tag=""
package_path=""
plugin_url=""
upstream_ref=""
upstream_commit=""
upstream_url=""
output_dir="${SCRIPT_DIR}/out"
plugin_title="OpenRGB"
plugin_author="Unraid"
plugin_support_url=""
plugin_icon="lightbulb-o"
plugin_min_unraid="7.0.0"

die() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

usage() {
    cat <<'EOF'
Usage: build-plugin.sh --version VERSION --repository OWNER/REPOSITORY \
    --release-tag TAG --package PATH [options]

Generate the Unraid OpenRGB plugin file and package checksum.

Options:
  --version VALUE       OpenRGB version written to the plugin file.
  --repository VALUE    GitHub repository that hosts the release assets.
  --release-tag VALUE   GitHub release tag that hosts the package assets.
  --package PATH        Generic Unraid .txz package to install.
  --plugin-url URL      URL used by Unraid for plugin updates.
  --upstream-ref VALUE  Upstream OpenRGB tag or selector the package was built from.
  --upstream-commit SHA Exact upstream OpenRGB commit the package was built from.
  --upstream-url URL    Upstream release or commit page.
  --output-dir PATH     Directory for openrgb.plg. (default: packaging/slackware/out)
  -h, --help            Show this help.
EOF
}

valid_value() {
    [[ "$1" =~ ^[A-Za-z0-9._-]+$ ]]
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --version)
            [ "$#" -ge 2 ] || die "--version needs a value"
            version="$2"
            shift 2
            ;;
        --repository)
            [ "$#" -ge 2 ] || die "--repository needs a value"
            repository="$2"
            shift 2
            ;;
        --release-tag)
            [ "$#" -ge 2 ] || die "--release-tag needs a value"
            release_tag="$2"
            shift 2
            ;;
        --package)
            [ "$#" -ge 2 ] || die "--package needs a path"
            package_path="$2"
            shift 2
            ;;
        --plugin-url)
            [ "$#" -ge 2 ] || die "--plugin-url needs a URL"
            plugin_url="$2"
            shift 2
            ;;
        --upstream-ref)
            [ "$#" -ge 2 ] || die "--upstream-ref needs a value"
            upstream_ref="$2"
            shift 2
            ;;
        --upstream-commit)
            [ "$#" -ge 2 ] || die "--upstream-commit needs a value"
            upstream_commit="$2"
            shift 2
            ;;
        --upstream-url)
            [ "$#" -ge 2 ] || die "--upstream-url needs a URL"
            upstream_url="$2"
            shift 2
            ;;
        --output-dir)
            [ "$#" -ge 2 ] || die "--output-dir needs a path"
            output_dir="$2"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            die "unknown option: $1"
            ;;
    esac
done

[ -n "$version" ] || die "--version is required"
[ -n "$repository" ] || die "--repository is required"
[ -n "$release_tag" ] || die "--release-tag is required"
[ -n "$package_path" ] || die "--package is required"
valid_value "$version" || die "invalid OpenRGB version: $version"
[[ "$repository" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] \
    || die "invalid GitHub repository: $repository"
[[ "$release_tag" =~ ^[A-Za-z0-9._/-]+$ ]] \
    || die "invalid GitHub release tag: $release_tag"
if [ -n "$plugin_url" ]; then
    [[ "$plugin_url" =~ ^https://[^[:space:]]+$ ]] \
        || die "invalid plugin URL: $plugin_url"
else
    plugin_url="https://github.com/${repository}/releases/latest/download/openrgb.plg"
fi

[ -z "$upstream_ref" ] || valid_value "$upstream_ref" || die "invalid upstream ref: $upstream_ref"
[ -z "$upstream_commit" ] || [[ "$upstream_commit" =~ ^[0-9a-f]{40}$ ]] \
    || die "invalid upstream commit: $upstream_commit"
[ -z "$upstream_url" ] || [[ "$upstream_url" =~ ^https://[A-Za-z0-9._~/%:?=+-]+$ ]] \
    || die "invalid upstream URL: $upstream_url"
upstream_note="OpenRGB ${version}"
[ -z "$upstream_ref" ] || upstream_note+=" from ${upstream_ref}"
[ -z "$upstream_commit" ] || upstream_note+=" (commit ${upstream_commit})"

plugin_support_url="https://github.com/${repository}/issues"
[ -f "$package_path" ] || die "package does not exist: $package_path"

package_name="$(basename "$package_path")"
expected_package="openrgb-${version}-x86_64-1_unraid.txz"
[ "$package_name" = "$expected_package" ] \
    || die "package name must be ${expected_package}: $package_name"

mkdir -p "$output_dir"
if command -v md5sum >/dev/null 2>&1; then
    package_md5="$(md5sum "$package_path" | awk '{print $1}')"
elif command -v md5 >/dev/null 2>&1; then
    package_md5="$(md5 -q "$package_path")"
else
    die "required command is missing: md5sum or md5"
fi
package_url="https://github.com/${repository}/releases/download/${release_tag}/${package_name}"
plugin_path="${output_dir}/openrgb.plg"
checksum_path="${output_dir}/${package_name}.md5"

cat > "$plugin_path" <<EOF
<?xml version='1.0' standalone='yes'?>
<!DOCTYPE PLUGIN [
<!ENTITY name "openrgb">
<!ENTITY title "${plugin_title}">
<!ENTITY author "${plugin_author}">
<!ENTITY version "${version}">
<!ENTITY package "${package_name}">
<!ENTITY packageMD5 "${package_md5}">
<!ENTITY packageURL "${package_url}">
<!ENTITY pluginURL "${plugin_url}">
<!ENTITY upstreamRef "${upstream_ref}">
<!ENTITY upstreamCommit "${upstream_commit}">
<!ENTITY upstreamURL "${upstream_url}">
]>
<PLUGIN name="&name;" Title="&title;" author="&author;" version="&version;" pluginURL="&pluginURL;" min="${plugin_min_unraid}" support="${plugin_support_url}" icon="${plugin_icon}">

<DESCRIPTION>
<![CDATA[
OpenRGB controls supported RGB lighting devices from Unraid.
This plugin installs the OpenRGB command-line runtime, udev rules, and wrapper command,
plus an optional headless SDK server configured under Settings > OpenRGB.
It does not install kernel modules or replace system libraries.
Built from ${upstream_note}.
Project: https://openrgb.org/
]]>
</DESCRIPTION>

<CHANGES>
<![CDATA[
###&version;
- Install ${upstream_note}.
- Add plugin metadata and support links.
- Add Settings > OpenRGB: SDK server service (rc.openrgb), port, bind address, optional I2C drivers.
]]>
</CHANGES>

<FILE Run="/bin/bash">
<INLINE>
# Remove old cached OpenRGB packages before the new package is installed.
mkdir -p /boot/config/plugins/&name;
find /boot/config/plugins/&name; -maxdepth 1 -type f -name 'openrgb-*.txz' \\
  ! -name '&package;' -delete

# Stop a running SDK server before its package is replaced.
if [ -x /etc/rc.d/rc.openrgb ]; then /etc/rc.d/rc.openrgb stop >/dev/null 2>&amp;1; fi

# OpenRGB contains no shared system libraries and no kernel modules.
for installed in /var/log/packages/openrgb-*; do
  [ -f "\$installed" ] || continue
  /sbin/removepkg "\$(basename "\$installed")" >/dev/null 2>&amp;1 || true
done
</INLINE>
</FILE>

<FILE Name="/boot/config/plugins/&name;/&package;" Run="upgradepkg --install-new">
<URL>&packageURL;</URL>
<MD5>&packageMD5;</MD5>
</FILE>

<FILE Run="/bin/bash">
<INLINE>
# Start the SDK server (at boot and after install) when enabled in Settings > OpenRGB.
/etc/rc.d/rc.openrgb boot
</INLINE>
</FILE>

<FILE Run="/bin/bash" Method="remove">
<INLINE>
if [ -x /etc/rc.d/rc.openrgb ]; then /etc/rc.d/rc.openrgb stop; fi
for installed in /var/log/packages/openrgb-*; do
  [ -f "\$installed" ] || continue
  /sbin/removepkg "\$(basename "\$installed")" >/dev/null 2>&amp;1 || true
done
rm -f /boot/config/plugins/&name;/openrgb-*.txz
rm -f /boot/config/plugins/&name;/openrgb-*.txz.md5
</INLINE>
</FILE>

</PLUGIN>
EOF

printf '%s  %s\n' "$package_md5" "$package_name" > "$checksum_path"
printf 'built %s\n' "$plugin_path"
printf 'built %s\n' "$checksum_path"
