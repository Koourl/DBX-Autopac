# DBX-Autopac

English | [简体中文](README.zh-CN.md)

Arch Linux packaging repository for the official prebuilt binaries of [DBX](https://github.com/t8y2/dbx) (`dbx-autopac`). Install it from the pacman repository published on the GitHub Release. The package provides `dbx` and conflicts with `dbx` and `dbx-bin`.

## Install from the pacman repository

Repository URL:

`https://github.com/Koourl/DBX-Autopac/releases/download/repo`

Add this section to `/etc/pacman.conf`:

```ini
[dbx-autopac]
SigLevel = Never
Server = https://github.com/Koourl/DBX-Autopac/releases/download/repo
```

Install:

```bash
sudo pacman -Syu
sudo pacman -S dbx-autopac
```

The packages are not signed. `SigLevel = Never` in the repository section overrides the global `Required`, and only then will pacman install them.

The asset names pacman requests are the same as the filenames on the `repo` Release, for example:

- `dbx-autopac.db`
- `dbx-autopac.files`
- `dbx-autopac-<pkgver>-<pkgrel>-x86_64.pkg.tar.zst`

Only `x86_64` is built. Each new release overwrites these assets on the same Release.

## Upstream release sources

- Upstream repository: `https://github.com/t8y2/dbx`
- Latest stable release: `https://github.com/t8y2/dbx/releases/latest`
- Binary package: `https://github.com/t8y2/dbx/releases/download/v<version>/DBX_<version>_amd64.deb`

Beta releases (`-beta.*`) are ignored; only stable GitHub releases are packaged.

## Automation workflows

- **Automatic updates (`.github/workflows/update-package.yml`)**
  - Runs every 6 hours on a schedule (`0 */6 * * *`), and can also be triggered manually from the GitHub Actions page with `workflow_dispatch` (optionally check `force_recheck` to force a fresh download and verification, or `force_publish` to force a rebuild and overwrite the pacman repository).
  - When a new stable version is found, it downloads and validates the `x86_64` `.deb`, updates `PKGBUILD` and `.SRCINFO`, and writes them back to the GitHub repository.
  - Using the current `PKGBUILD`, it builds the `x86_64` package, generates the pacman database (`.db` and `.files`), and uploads them to the Release tag `repo`. Assets on that tag are overwritten in place; `.pkg.tar.zst` files from older versions are deleted after the new database is confirmed usable. If assets for the current version already exist, the build is skipped.
- **Manual `pkgrel` bump (`.github/workflows/bump-patch.yml`)**
  - Through `workflow_dispatch`, manually increments `pkgrel` by 1, republishes the pacman repository, and writes the change back to GitHub.
- **Automatic retry on failure (`.github/workflows/retry-package.yml`)**
  - When the workflows above fail because of network instability or similar causes, they are retried automatically, up to the 3rd attempt.
