#!/bin/sh
# Builds the Navidrome deploy in Homedroid (runs inside Alpine, in the deploy folder).
# Compiles nothing: downloads a prebuilt release, verifies its sha256, and copies
# the database before the new version starts (schema migrations are irreversible).
#
# To update Navidrome, change VERSION and SHA256 and commit to main.
# SHA256 is the linux_arm64.tar.gz line in the release's navidrome_checksums.txt.
set -eu

VERSION=0.65.0
SHA256=3f2a9348b882eff50c8317cbcf297793700e8a98a1a0d8b31473453c3db19dbb

ARCHIVE="navidrome_${VERSION}_linux_arm64.tar.gz"
URL="https://github.com/navidrome/navidrome/releases/download/v${VERSION}/${ARCHIVE}"
DATA="${ND_DATAFOLDER:-/var/lib/navidrome-homelab/data}"
KEEP_PREDEPLOY=3

cd "$(dirname "$0")"

echo "== Navidrome ${VERSION}: downloading release"
rm -f "$ARCHIVE"
wget -q -O "$ARCHIVE" "$URL"
echo "${SHA256}  ${ARCHIVE}" | sha256sum -c -
tar -xzf "$ARCHIVE" navidrome
rm -f "$ARCHIVE"
chmod +x navidrome

# Pre-deploy database copy: the SQLite files (db + WAL) are copied together.
# Navidrome itself makes consistent nightly backups (ND_BACKUP_* in start.sh).
if [ -f "$DATA/navidrome.db" ]; then
    DEST="$DATA/backups/pre-deploy/$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$DEST"
    cp -p "$DATA"/navidrome.db* "$DEST"/
    echo "== Database copied to $DEST"
    # Keep only the last KEEP_PREDEPLOY copies
    ls -1d "$DATA"/backups/pre-deploy/*/ 2>/dev/null | sort | head -n -"$KEEP_PREDEPLOY" | while read -r old; do
        rm -rf "$old"
    done
fi

echo "== Done: $(./navidrome --version)"
