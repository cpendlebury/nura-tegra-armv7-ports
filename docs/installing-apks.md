# Installing the APKs

These are Alpine v2 packages (`.apk`), not Android APKs. They are signed by
the maintainer; the matching public keys are in [`../keys/`](../keys/).

| Key | Used by |
| --- | --- |
| `localsend.rsa.pub` | `localsend` |
| `chris-6b269424.rsa.pub` | `bitwarden-cli` |
| `pmos@local-6b2bde57.rsa.pub` | `coolreader` |

The key file name must match the name embedded in the package signature
(`.SIGN.RSA.<key name>`), so do not rename the keys.

## Install

Replace `USER@HOST` with your tablet's SSH login (for example
`user@192.168.1.50`):

```sh
scp <pkg>.apk keys/*.rsa.pub USER@HOST:/tmp/
ssh USER@HOST
sudo mkdir -p /etc/apk/keys
sudo cp /tmp/*.rsa.pub /etc/apk/keys/
sudo apk add --force-non-repository /tmp/<pkg>.apk
```

Copying every key from `keys/` covers all packages; if you copy only one,
it must be the key that signed that package (see the table above).

`--force-non-repository` avoids the "package is not from a trusted
repository" error when no apk cache/index is set up; the package is still
signature-verified.

## Verify

```sh
apk verify <pkg>.apk     # with the key in /etc/apk/keys
sha256sum <pkg>.apk      # compare against the release notes
```

## Upgrade / remove

```sh
sudo apk add --force-non-repository /tmp/<pkg>-<newver>.apk
sudo apk del localsend      # or bitwarden-cli
```

User data (`~/.local/share/localsend`, `~/.config/Bitwarden CLI`) is
preserved.

## Firewall (LocalSend)

Nura's default-deny nftables ruleset blocks LocalSend's ports. Create
`/etc/nftables.d/50_localsend.nft`:

```
table inet filter {
	chain input {
		tcp dport 53317 accept comment "accept LocalSend"
		udp dport 53317 accept comment "accept LocalSend discovery"
	}
}
```

then `sudo nft -f /etc/nftables.d/50_localsend.nft` (the main ruleset
includes `/etc/nftables.d/*.nft` at boot).
