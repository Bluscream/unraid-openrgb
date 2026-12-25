#!/usr/bin/env bash
# Download (without root) the Debian system libraries the OpenRGB AppImage expects from the
# host, so a minimal Debian build container can run OpenRGB to print its udev rules.
# Prints the directory to use as OPENRGB_EXTRA_LIBRARY_PATH. Unraid itself needs none of this.
#
# Usage: fetch-host-libs.sh DIR

set -Eeuo pipefail
IFS=$'\n\t'

readonly PACKAGES=(
    libusb-1.0-0 libegl1 libopengl0 libglvnd0 libglx0 libgl1
    libx11-6 libx11-xcb1 libxcb1 libxau6 libxdmcp6 libice6 libsm6 libbsd0 libmd0
    libfontconfig1 libfreetype6 libharfbuzz0b libpng16-16t64 libbrotli1 libgraphite2-3
    libglib2.0-0t64 libpcre2-8-0 libexpat1 libuuid1
)

dir="${1:?usage: fetch-host-libs.sh DIR}"
mkdir -p "$dir/lists/partial" "$dir/archives/partial" "$dir/debs" "$dir/root"
dir="$(cd "$dir" && pwd -P)"
apt_opts=(
    -o "Dir::State::Lists=${dir}/lists" -o "Dir::Cache=${dir}"
    -o "Dir::Cache::Archives=${dir}/archives" -o Debug::NoLocking=1
    -o "APT::Sandbox::User=$(id -un)"
)
apt-get "${apt_opts[@]}" update >&2
(cd "$dir/debs" && apt-get "${apt_opts[@]}" download "${PACKAGES[@]}" >&2)
for deb in "$dir"/debs/*.deb; do
    dpkg-deb -x "$deb" "$dir/root"
done
printf '%s\n' "$dir/root/usr/lib/x86_64-linux-gnu"
