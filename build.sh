#!/bin/sh
# Build the signed dnf repository.
#
# Usage: build.sh SITE KEY
#
# SITE is a new directory. KEY is the fingerprint of the signing key. gpg must
# hold the secret key. The script takes the .rpm files of the newest 10 releases of
# pasteless-dev/pasteless, and it checks each file against SHA256SUMS.
set -eu

site=${1:?usage: build.sh SITE KEY}
key=${2:?usage: build.sh SITE KEY}
repo=pasteless-dev/pasteless

mkdir "$site"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

for tag in $(gh release list -R "$repo" --limit 10 --json tagName --jq '.[].tagName'); do
	mkdir "$tmp/$tag"
	gh release download "$tag" -R "$repo" -D "$tmp/$tag"
	(cd "$tmp/$tag" && sha256sum -c SHA256SUMS)
	# The first releases have no .rpm file.
	for f in "$tmp/$tag"/*.rpm; do
		if [ -e "$f" ]; then cp "$f" "$site/"; fi
	done
done
ls "$site"/*.rpm >/dev/null # at least one .rpm file

cp "$(dirname "$0")/index.html" "$(dirname "$0")/pasteless.repo" "$site/"
createrepo_c --quiet "$site"
gpg --batch --yes --local-user "$key" --armor --detach-sign -o "$site/repodata/repomd.xml.asc" "$site/repodata/repomd.xml"
gpg --armor --export "$key" >"$site/pasteless.asc"
