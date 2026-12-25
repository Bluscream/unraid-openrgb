# Slackware package build

This directory builds the OpenRGB AppImage into a Slackware `.txz` package.
The package keeps OpenRGB libraries under `/usr/libexec/openrgb`. It does not
install OpenSSL, SSH, or other system libraries.

The build sets every archive entry to `root:root`. This is required because
Slackware package installation preserves archive ownership. A package built on
macOS must not carry the macOS user's numeric UID or GID into the Unraid host.

## Requirements

Run the package build on a Linux host when an AppImage is not already
available. The package step also runs on macOS when an extracted AppDir is
supplied. The package step needs:

- Bash
- `tar` with ownership override support
- `xz`
- `mktemp`
- `md5sum` or macOS `md5` when generating the Unraid plugin file

## Build the Unraid package

Build the AppImage first, then create the generic Unraid package:

```sh
packaging/slackware/build-package.sh \
  --source-root /path/to/OpenRGB \
  --appimage OpenRGB-x86_64.AppImage
```

The package is written to `packaging/slackware/out/`:

```text
openrgb-1.1-x86_64-1_unraid.txz
```

The package script can also build the AppImage as part of the same command:

```sh
packaging/slackware/build-package.sh \
  --source-root /path/to/OpenRGB \
  --build-appimage
```

OpenRGB is a user-space application. The package does not contain a kernel
module and does not depend on a particular Unraid kernel. Its name therefore
does not include a kernel version.

## Generate the plugin file

Generate the plugin file after the package exists:

```sh
packaging/slackware/build-plugin.sh \
  --version 1.1 \
  --repository OWNER/REPOSITORY \
  --release-tag OPENRGB_RELEASE_TAG \
  --package packaging/slackware/out/openrgb-1.1-x86_64-1_unraid.txz
```

The generated `openrgb.plg` uses the OpenRGB version as its plugin version. It
installs only the OpenRGB package. The package contains the OpenRGB runtime,
wrapper, udev rule, and post-install udev reload. It does not install system
libraries or declare plugin dependencies.

## Verify before installation

Run the verifier for every package:

```sh
packaging/slackware/verify-package.sh \
  packaging/slackware/out/openrgb-1.1-x86_64-1_unraid.txz
```

The verifier fails if an archive entry is not owned by UID 0 and GID 0. It
also fails if the package contains top-level system library directories, SSH
files, absolute paths, or parent-directory traversal.

Install only a package that passes this check.

## Build a release in one step

`build-release.sh [SELECTOR]` resolves `OPENRGB_VERSION` (`latest`, `beta`,
`alpha`, an exact tag or version, or a commit hash) with `resolve-openrgb.sh`.
It then downloads that exact upstream AppImage and runs `build-package.sh`
(with `--build-info`, which adds `BUILDINFO` to the package) and
`build-plugin.sh` (with the `--upstream-*` metadata). The top-level README
says what each selector resolves to.

## GitHub release action

The workflow at `.github/workflows/check-openrgb-updates.yml` runs
`build-release.sh` for the `openrgb_version` input. It uploads the `.txz`,
checksum and `.plg` files to the GitHub release `openrgb-package-<tag>`. In
this fork it runs only by manual dispatch; the schedule is commented out.

A `latest` build's plugin uses the stable
`releases/latest/download/openrgb.plg` URL. Builds for any other selector
point to their own release asset.

With `apply_msi_patch`, the workflow builds the resolved commit from source.
It applies `patches/msi-z890-carbon-wifi.patch` and publishes a separate
prerelease.

The workflow skips a release when its package already exists.
