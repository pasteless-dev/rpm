# Maintenance instructions

This repository has its own signing key and its own token. It does not use those of the apt repository.

## Publish a release

1. In `pasteless`, push a tag `vX.Y.Z`. The workflow of that repository makes the release.
2. Its last steps start the workflow "Publish" here and in the apt repository (each has its own token). You do nothing more.

To run it by hand, for example after a failed run, open Actions here, choose "Publish", and click
"Run workflow". Or run `gh workflow run publish.yml -R pasteless-dev/rpm`.

The site has the `.rpm` files of the newest 10 releases. A release adds about 13 MB, and a Pages site is limited to about 1 GB, so the script takes the newest 10 (`--limit` in `build.sh`). The older files stay on the releases of `pasteless`. The script checks each one against
`SHA256SUMS` before it builds the index.

## Set up (once)

1. **Make the key.** Use a key for this purpose only, in a directory of its own, so that your
   normal keyring is not touched. The key has no passphrase, because it is a secret of the
   workflow. It expires after two years:
   ```
   K=$HOME/.gnupg-pasteless-rpm
   mkdir -m 700 "$K"
   GNUPGHOME=$K gpg --batch --passphrase '' --quick-generate-key 'Pasteless rpm <admin@pasteless.dev>' ed25519 sign 2y
   GNUPGHOME=$K gpg --armor --export-secret-keys FINGERPRINT
   ```
   Make the backup of the key (see "The backup of the key").
2. **Make the environment.** In Settings, Environments, make `signing`. Allow only the branch `main`.
   Add the secret `GPG_PRIVATE_KEY` to it, with the output of the second command.
3. **Make a token for the releases** (while `pasteless` is private). In your GitHub settings, Developer
   settings, make a fine-grained token. The owner is `pasteless-dev`, the only repository is
   `pasteless`, and the only permission is "Contents: read-only". Add it to the environment
   `signing` as the secret `RELEASES_TOKEN`. When `pasteless` is public, delete the secret and the
   line `GH_TOKEN` in the workflow, and use `github.token`.
4. **Make the token that starts the workflow.** In `pasteless`, add the secret `RPM_TRIGGER_TOKEN`. It is a
   fine-grained token, with the owner `pasteless-dev`, the only repository `rpm`, and the only
   permission "Actions: read and write". It expires: make a new one before that date. When it
   has expired, the release works and its last step fails. Then run the workflow by hand.
5. **Turn on Pages.** In Settings, Pages, set the source to "GitHub Actions". Set the custom
   domain to `rpm.pasteless.dev`, and turn on "Enforce HTTPS".
6. **Add the DNS record.** `rpm.pasteless.dev` is a `CNAME` to `pasteless-dev.github.io`.
7. **Run the workflow** as in "Publish a release".

## The backup of the key

The signing key must not exist only as a secret of GitHub, because GitHub does not show a secret
again. The maintainer keeps a copy in `pass`, in the entry `code/pasteless/rpm-signing-key`. The
entry has a short header, then three blocks of text: the secret key, the public key and the
revocation certificate. The revocation certificate has a colon before its first line, so an import
does not use it by mistake.

In the commands below, `K` is the directory of the key. Each `gpg` command has `GNUPGHOME=$K` in
front of it. Do not `export` it. The command `pass` also runs `gpg`, and it needs your normal
keyring.

Make the entry once. `K` is the directory where the key was made:

```
K=$HOME/.gnupg-pasteless-rpm
fpr=$(GNUPGHOME=$K gpg --list-secret-keys --with-colons | awk -F: '/^fpr/ {print $10; exit}')
{
  printf 'Read the section "The backup of the key" of the README of the dnf repository.\n\n'
  GNUPGHOME=$K gpg --armor --export-secret-keys "$fpr"
  GNUPGHOME=$K gpg --armor --export "$fpr"
  cat "$K/openpgp-revocs.d/$fpr.rev"
} | pass insert -m code/pasteless/rpm-signing-key
```

### Restore the key

Use a new, empty directory for `K`. Do not use `~/.gnupg`.

```
K=$(mktemp -d)
pass show code/pasteless/rpm-signing-key | GNUPGHOME=$K gpg --import
GNUPGHOME=$K gpg --list-secret-keys --fingerprint
```

The fingerprint must be the one in the secret `GPG_PRIVATE_KEY` and in the key on the site.

### Renew the key before it expires

1. Restore the key as above.
2. Run `GNUPGHOME=$K gpg --edit-key FINGERPRINT`, then `expire`, a new length, `save`. The
   fingerprint does not change.
3. Save the new export in `pass`, with the command of the entry above. It is the same command, and
   `K` is the directory of the restored key.
4. Replace the secret `GPG_PRIVATE_KEY` of the environment `signing` with the export:
   `GNUPGHOME=$K gpg --armor --export-secret-keys FINGERPRINT`.
5. Run the workflow "Publish". The site gets the new `pasteless.asc`. The testers do nothing: the
   fingerprint does not change, and dnf5 accepts the metadata that the renewed key signs, even when
   the copy of the key of the tester has expired. We tested this on 2026-12-03 with a simulated date.
   We did not test dnf 4.

### The key is lost or stolen

1. Restore the key as above. Take the third block of the entry, remove the colon at the start of
   the line `:-----BEGIN PGP PUBLIC KEY BLOCK-----`, and import it with `GNUPGHOME=$K gpg --import`.
2. Make a new key as in "Set up (once)". Replace the secret `GPG_PRIVATE_KEY`. Run the workflow.
3. Tell the users to remove the old key (`sudo rpm -e gpg-pubkey-ID`, the ID is in `rpm -qa gpg-pubkey*`)
   and to run `sudo dnf clean all`. The next `dnf` command asks to confirm the new key. Until they do,
   `dnf` refuses the metadata, which is the safe result.
