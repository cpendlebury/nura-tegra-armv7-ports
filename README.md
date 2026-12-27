# Rationale
The Nexus 7 (grouper, 2012) is an attractive, if venerable piece of hardware. 
Working within its hardware limitations, it is possible (with the help of [Nura](https://nura.eco/) [postmarketOS])
to recreate a computing environment that does everything I personally need a tablet form computer to do,
despite Android support for this hardware being a distant memory.

See [Nura Nexus 7 devices wiki](https://wiki.nura.eco/wiki/Google_Nexus_7_2012_(asus-grouper)) for details on how to get that running.

# Nura OS ARMv7 ports for the Nexus 7 (2012)

Native packages for the ASUS Nexus 7 (2012, `grouper`) running **Nura OS** v26.06
(formerly postmarketOS), based on Alpine Linux + musl, `armv7`).

This repository documents each port and hosts the signed `.apk` builds.

## Ports

| Port | Upstream | Version | Package | Download |
| --- | --- | --- | --- | --- |
| LocalSend (GTK) | [localsend/localsend](https://github.com/localsend/localsend) | 1.19.2 | `localsend-1.19.2-r0.apk` (~29 MB) | [release](https://github.com/cpendlebury/nura-tegra-armv7-ports/releases/tag/localsend-1.19.2-r0) |
| Bitwarden CLI | [bitwarden/clients](https://github.com/bitwarden/clients) | 2026.11.2 | `bitwarden-cli-2026.11.2-r0.apk` (~19 MB) | [release](https://github.com/cpendlebury/nura-tegra-armv7-ports/releases/tag/bitwarden-cli-2026.11.2-r0) |
| CoolReader (Qt5) | [buggins/coolreader](https://github.com/buggins/coolreader) | 3.2.59_git20261224 | `coolreader-3.2.59_git20261224-r1.apk` (~2.4 MB) | [release](https://github.com/cpendlebury/nura-tegra-armv7-ports/releases/tag/coolreader-3.2.59_git20261224-r1) |

Checksums (also in the release notes):

```
fb5b4e508b4be93076b54198926b446cd22f62e078b5909d066e0ec99162ec75  localsend-1.19.2-r0.apk
15acccb45fcb7f8c397e67fa26904a92f20aba7ec65ea00f1d9efe752a1ea4c5  bitwarden-cli-2026.11.2-r0.apk
f847b59bca8167635722f72249e78859064b0104138978ecebed7a5d295d5357  coolreader-3.2.59_git20261224-r1.apk
```

## Install

These are Alpine v2 packages, not Android APKs. They are signed, so the
tablet must trust the matching public key from [`keys/`](keys/) first.
Replace `USER@HOST` with your tablet's SSH login (for example
`user@192.168.1.50`):

```sh
scp <pkg>.apk keys/*.rsa.pub USER@HOST:/tmp/
ssh USER@HOST
sudo mkdir -p /etc/apk/keys
sudo cp /tmp/*.rsa.pub /etc/apk/keys/
sudo apk add --force-non-repository /tmp/<pkg>.apk
```

Copying every key from `keys/` lets the tablet install either package.

See [docs/installing-apks.md](docs/installing-apks.md) for verification,
upgrades, removal and the LocalSend firewall rule.

## Device

Nexus 7 (2012), NVIDIA Tegra 3, 1 GB RAM, Nura OS 26.06 on Alpine 3.24/musl
armv7. Details in [docs/device.md](docs/device.md).

+-+

CoolReader3 and LocalSend confirmed working on Samsung Galaxy SII running Nura 26.12.

## Repository layout

| Path | Contents |
| --- | --- |
| `docs/device.md` | Hardware and OS details |
| `docs/installing-apks.md` | Installing, verifying and removing the packages |
| `camera/` | Front camera bring-up: kernel patches, build notes, current status |
| `scripts/` | Device helper scripts for the tablet |
| `ports/localsend/` | LocalSend build/packaging scripts, engine patch, notes |
| `ports/bitwarden-cli/` | Bitwarden CLI APKBUILD, npm wrapper and notes |
| `ports/coolreader/` | CoolReader Qt5 APKBUILD and notes |
| `keys/` | Public apk signing keys |
| Releases | Signed `.apk` builds |

## License

MIT for this repository's documentation and scripts. Each port keeps its
upstream license (LocalSend: Apache-2.0; Bitwarden CLI: GPL-3.0-only as
declared in its APKBUILD; CoolReader: GPL-2.0-or-later).
