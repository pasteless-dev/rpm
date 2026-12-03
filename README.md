# rpm

For Fedora and systems that use `.rpm` packages.
It is at [rpm.pasteless.dev](https://rpm.pasteless.dev/). The packages
come from the releases of Pasteless.

This repository has no program code. It has the script that builds the
repository (`build.sh`) and the workflow that signs it and publishes it
(`.github/workflows/publish.yml`).

## Setup

Install the repository file, and install the package

```
sudo dnf config-manager addrepo --from-repofile=https://rpm.pasteless.dev/pasteless.repo
sudo dnf install pasteless
```

The first time, dnf shows the key of the repository and asks you to confirm it. The
fingerprint must be this one (if not, answer no)

```
89BF 09BA E58F 4875 F1BC  3EED 699A 25AB 7423 A3B4
```

The repository signs its metadata. The metadata has the SHA-256 of each package. The
packages have no signature of their own, so dnf warns that it skipped the OpenPGP
checks of the package. This is expected.

With dnf 4, use `sudo dnf config-manager --add-repo https://rpm.pasteless.dev/pasteless.repo`.
