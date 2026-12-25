# OpenRGB Unraid plugin

This repository contains the Unraid plugin and Slackware packaging files for
OpenRGB. It does not contain a copy or fork of the OpenRGB source code.

This is a fork of [unraid/unraid-openrgb](https://github.com/unraid/unraid-openrgb).
It packages any upstream OpenRGB version chosen at build time, not only the
newest stable release.

## Choosing the OpenRGB version (`OPENRGB_VERSION`)

Every build resolves one selector to one exact upstream OpenRGB build
(`packaging/slackware/resolve-openrgb.sh`):

| `OPENRGB_VERSION` | Resolves to | Artifact source |
| :--- | :--- | :--- |
| `latest` (default) | newest stable release: a `release_*` tag that is not `release_candidate_*` | Codeberg release AppImage |
| `beta` | newest release of any kind, stable or release candidate, by publish date. While no candidate is newer than the last stable release, `beta` equals `latest`. | Codeberg release AppImage |
| `alpha` | newest `master` commit whose GitLab CI pipeline built the amd64 AppImage, which upstream keeps for 30 days | GitLab CI job artifact (CalcProgrammer1/OpenRGB) |
| exact tag: `release_1.1`, `release_candidate_1.0rc2`, or a bare `1.1` / `1.0rc2` | that release. A bare version tries `release_` first, then `release_candidate_`. | Codeberg release AppImage |
| commit hash, 7–40 hex characters | the release built from that commit if there is one; otherwise that commit's GitLab CI AppImage, if it has not expired | Codeberg or GitLab |

Codeberg (`OpenRGB/OpenRGB`) hosts the release AppImages. GitLab
(`CalcProgrammer1/OpenRGB`, same commits) hosts the per-commit CI builds. Upstream
publishes no prerelease flag: candidates are only told apart by their tag name.
GitLab rate-limits anonymous API calls per IP. Set `GITLAB_TOKEN` (a `read_api`
token) if `alpha` or commit lookups fail with HTTP 429.

Each build records what it resolved:

- **Package name**: `openrgb-<version>-x86_64-1_unraid.txz`. For a CI build,
  `<version>` is `<last release>.git<YYYYMMDD>.<short sha>`, for example
  `1.1.git20261222.a4d6ce27`.
- **Package file** `/usr/share/doc/openrgb-<version>/BUILDINFO`: the selector,
  tag, full commit, artifact URL and the AppImage SHA-256.
- **`.plg`**: the `upstreamRef`, `upstreamCommit` and `upstreamURL` entities, the
  same note in the description and changes, and the package MD5.
- **`openrgb-build.env`** in the output directory: everything above as `KEY=VALUE`.

Only a `latest` build's plugin uses the `releases/latest/download/openrgb.plg`
update URL. Every other selector pins its plugin to its own release, so an
installed `beta`, `alpha` or pinned build is never moved by a plugin update.

## Build locally

```sh
packaging/slackware/build-release.sh latest
packaging/slackware/build-release.sh --output-dir packaging/slackware/out/pinned release_1.0
OPENRGB_VERSION=beta packaging/slackware/build-release.sh
```

This writes the `.txz`, `.txz.md5`, `openrgb.plg` and `openrgb-build.env` to
`packaging/slackware/out/`. `--repository OWNER/REPO` sets the GitHub repository
named in the plugin URLs (default `Bluscream/unraid-openrgb`). `--appimage PATH`
packages a locally built AppImage, such as one with the MSI patch applied.

Packaging runs OpenRGB once to print its udev rules. The AppImage takes libusb,
libEGL, libOpenGL, X11 and fontconfig from the host. Unraid has them, but a
minimal build container may not. There, fetch them without root first:

```sh
export OPENRGB_EXTRA_LIBRARY_PATH="$(packaging/slackware/fetch-host-libs.sh /tmp/openrgb-hostlibs)"
```

The plugin fetches release assets from GitHub. To test a local build on Unraid,
copy the `.txz` to `/boot/config/plugins/openrgb/` before running
`plugin install /path/to/openrgb.plg`. The plugin checks the cached file
against its MD5 and only downloads it if the file is missing.

## GitHub workflow

`.github/workflows/check-openrgb-updates.yml` runs the same build and uploads
the `.txz`, `.md5` and `.plg` to the release `openrgb-package-<tag>`
(`openrgb-package-git-<sha>` for CI builds). Its schedule is commented out in
this fork, so it runs only by manual dispatch, with these inputs:

- `openrgb_version`: the selector above.
- `apply_msi_patch`: build the resolved commit from source with
  `patches/msi-z890-carbon-wifi.patch` and publish it as a separate prerelease
  (`…-msi-patch`). The patch was written against the 1.0 candidates and may not
  apply to newer commits.

Releases that are not `latest` are created with `--latest=false`, so the
stable update URL keeps pointing at a stable build.

## Install on Unraid

```text
https://github.com/Bluscream/unraid-openrgb/releases/latest/download/openrgb.plg
```

The plugin installs the OpenRGB runtime, command wrapper, udev rule, and the
post-install udev reload. It does not install SSH files or replace system
libraries. Unraid re-runs the installed `.plg` at every boot and reinstalls
the package from the copy cached in `/boot/config/plugins/openrgb/`.

## SDK server (Settings › User Utilities › OpenRGB)

The settings page (`/usr/local/emhttp/plugins/openrgb/OpenRGB.page`) saves to
`/boot/config/plugins/openrgb/openrgb.cfg`:

| Key | Default | Meaning |
| :--- | :--- | :--- |
| `SERVICE` | `disable` | `enable` runs the headless SDK server, also at boot |
| `PORT` | `6742` | SDK port, 1024–65535 |
| `HOST` | `0.0.0.0` | bind address (an IP; the SDK protocol has no authentication) |
| `I2C` | `no` | `yes` loads `i2c-dev` plus `i2c-piix4` (AMD) or `i2c-i801` (Intel) before start |

The page shows whether the server runs, its PID and listening socket. The
service script `/etc/rc.d/rc.openrgb start|stop|restart|status` runs
`openrgb --server --server-host HOST --server-port PORT` and logs to
`/var/log/openrgb.log`. The plugin starts it after install and at boot when
enabled, and stops it before an upgrade and on removal.

The package build and verifier documentation is in
`packaging/slackware/README.md`.

## Upstream project

OpenRGB source and release information are available at
[OpenRGB on Codeberg](https://codeberg.org/OpenRGB/OpenRGB).
