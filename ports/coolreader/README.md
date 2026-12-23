# CoolReader on Nura OS armv7 (Nexus 7 2012 `grouper`)

Native armv7 + musl build of the CoolReader Qt5 desktop GUI (`cr3`).

Port source: <https://github.com/cpendlebury/coolreader>, branch
`nura-armv7` (fork of <https://github.com/buggins/coolreader>).

## Status

Verified on 2026-12-24 on an ASUS Nexus 7 (2012) running Nura OS 26.06
(postmarketOS v26.06 base, Alpine/musl, armv7, XFCE on X11):

- `cr3` launches and renders its full Qt5 UI.
- Opens and renders an FB2 document (title/author shown, pagination works).
- Touchscreen drag turns pages (page view) and scrolls lines (scroll view),
  tested with an ebook. Taps work as clicks (links, menus).
- Peak memory: `VmHWM` 57,648 kB, RSS ~57 MB - comfortable on the 1 GB device.
- The APK verifies with `apk verify` and extracts cleanly.

## Port details

| Item | Value |
| --- | --- |
| Upstream | `buggins/coolreader` master snapshot (`dcc2d4c88b`, 2026-07-25) |
| Fork commit | `dd660f7c4bac057cc9bb024d7b5f55699eb71de3` (`nura-armv7`) |
| Engine version | `3.2.59-1` (`crengine/include/cr3version.h`) |
| Package | `coolreader-3.2.59_git20261224-r1.apk` |
| Frontend | Qt5 Widgets (`-DGUI=QT5`), binary `/usr/bin/cr3` |
| Data | `/usr/share/cr3` (styles, hyphenation, textures, i18n) |
| User data | `~/.cr3` |

### Patches

Two patches on the `nura-armv7` branch:

- `cr3qt: link libintl when available` - musl libc does not provide
  gettext, so `-lintl` must be linked explicitly. Upstream only links it
  transitively on glibc.
- `cr3qt: support touchscreen drag for page turning and scrolling` -
  left-button drags from a touchscreen flip pages in page view and scroll
  lines in scroll view. Real mouse drags still select text; modifier-held
  drags are untouched.

Everything else builds unmodified against system libraries (CoolReader's
bundled `thirdparty/` downloads are not needed).

## Prerequisites

- `pmbootstrap` configured for the Nexus 7 (`nvidia-tegra-armv7`) with the
  Nura/Alpine 3.24 armv7 repositories.
- The pmaports checkout used by pmbootstrap, with this APKBUILD placed in
  `main/coolreader/`.
- Host-side note: pmbootstrap 3.13.0's APKINDEX parser rejects the repeated
  `p:` (provides) fields found in the Alpine 3.24 index (e.g.
  `ocaml-compiler-libs`). Merge repeated `depends`/`provides` fields instead
  of raising, as apk-tools does.

## Build

From the tablet's configured pmbootstrap environment:

```sh
pmbootstrap --details-to-stdout build coolreader
```

The Qt5 GUI needs `samurai` (provides `ninja`) because abuild exports
`CMAKE_GENERATOR=Ninja`.

If a package with a higher apk version already exists in
`$work/packages` (for example an earlier `--src` test build whose version
has a `_p<timestamp>` suffix), use `--force`:

```sh
pmbootstrap build coolreader --force
```

For development against a local checkout:

```sh
pmbootstrap build coolreader --src /path/to/coolreader
```

## Install

The package is signed with `pmos@local-6b2bde57.rsa.pub`
([`keys/`](../../keys/)). Copy the apk and key to the tablet, then:

```sh
sudo mkdir -p /etc/apk/keys
sudo cp ~/bin/pmos@local-6b2bde57.rsa.pub /etc/apk/keys/
sudo apk add ~/bin/coolreader-3.2.59_git20261224-r0.apk
```

`--force-non-repository` can be added if apk complains about a missing
repository index; the signature is still verified.

Removal: `sudo apk del coolreader` (user data in `~/.cr3` is preserved).

## Touch controls

On the touchscreen, an unmodified left-button drag is treated as a gesture:

- Page view: drag up/down turns one page per gesture (80 px threshold).
- Scroll view: drag up/down scrolls lines continuously (24 px per line).
- A drag must exceed 20 px before it becomes a gesture, so taps still work
  as clicks (links, menus).
- Real mouse drags keep selecting text. When a touchscreen is present, hold
  Shift/Ctrl to force selection, or use edit mode.

The gesture handling lives in `cr3qt/src/cr3widget.cpp` on the
`nura-armv7` fork branch.

## Known issues

- The EGL/DRI3 warning on startup is expected on the Tegra 3; rendering
  falls back to software.
- `cr3_C` translation is missing for the `C` locale (cosmetic).
- `~/.cr3/fb2.css` is reported missing on first start; the built-in styles in
  `/usr/share/cr3` are used instead.
- The default window is not maximized; maximize it (or use the WM) for a
  full-screen reading experience.
- In page view one page is turned per drag gesture; switch to scroll view
  for continuous line scrolling.
- When a touchscreen is present, an unmodified left-button drag scrolls
  instead of selecting text (this also applies to a mouse plugged into the
  tablet). Hold Shift/Ctrl to keep the selection behavior, or use edit mode.

## License

CoolReader is GPL-2.0-or-later. This port's packaging files follow the
repository's MIT license.
