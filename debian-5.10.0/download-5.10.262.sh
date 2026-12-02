#!/bin/sh
set -eu

archive=$1
mirror_url=$2
case "$archive" in
    linux_5.10.262.orig.tar.xz)
        expected=e03766e4b2c246a20c9e2770aa599ee25c336d33b31c0980950230634e195339
        snapshot_id=955144ec5724befb21c6aaae639e3d0a109dcbbe
        ;;
    linux_5.10.262-1.debian.tar.xz)
        expected=117a1e100275833b98b14b0af5babf9f5996190c87fe489f00cc5ec9f953ce3a
        snapshot_id=90c7b54f1902cf731e91b973b828e8256a060d24
        ;;
    *) echo "Unsupported archive: $archive" >&2; exit 1 ;;
esac

verify() {
    printf '%s  %s\n' "$expected" "$1" | sha256sum --check --status
}

if [ -f "$archive" ] && verify "$archive"; then
    exit 0
fi

temporary=$(mktemp "./${archive}.XXXXXX")
trap 'rm -f "$temporary"' EXIT HUP INT TERM
for url in "$mirror_url" "https://snapshot.debian.org/file/$snapshot_id"; do
    echo "Downloading $archive from $url"
    if curl --fail --location --retry 2 --connect-timeout 30 --max-time 600 \
        --output "$temporary" "$url" && verify "$temporary"; then
        mv "$temporary" "$archive"
        exit 0
    fi
    echo "Download failed or SHA256 mismatch: $url" >&2
done

echo "No verified source available for $archive" >&2
exit 1
