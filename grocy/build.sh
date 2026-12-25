#!/bin/sh
# Builds the Grocy deploy in Homedroid (runs inside Alpine, in the deploy folder).
# Compiles nothing: installs PHP from the Alpine repositories, downloads the Grocy
# release, verifies its sha256, and copies the database before the new version
# starts (schema migrations are irreversible).
#
# To update Grocy, change VERSION and SHA256 and commit to main.
# SHA256 is the digest shown next to grocy_<version>.zip on the GitHub release page.
set -eu

VERSION=4.8.1
SHA256=5fa8724ae2441f327c319c9b21ff2e583f09d9458f77f44cc78ff980d6e938e0

ARCHIVE="grocy_${VERSION}.zip"
URL="https://github.com/grocy/grocy/releases/download/v${VERSION}/${ARCHIVE}"
DATA="${GROCY_DATAPATH:-/var/lib/grocy-homelab}"
KEEP_PREDEPLOY=3

cd "$(dirname "$0")"

# Homedroid's PHP runtime installs PHP 8.4, but Grocy needs 8.5, so it is installed here.
# Already installed packages are left at their current version: Alpine is shared with
# the other Homedroid apps. See docs/deploy.md for PHP security updates.
echo "== Installing PHP"
apk add --no-cache \
    php85 php85-ctype php85-curl php85-fileinfo php85-gd php85-iconv php85-intl \
    php85-mbstring php85-openssl php85-pdo_sqlite php85-session php85-simplexml \
    php85-tokenizer icu-data-full tzdata

# PHP before 8.5.12 has remotely exploitable flaws (CVE-2026-109618, CVE-2026-109619)
php85 -r 'exit(version_compare(PHP_VERSION, "8.5.12", ">=") ? 0 : 1);' || {
    echo "PHP $(php85 -r 'echo PHP_VERSION;') is too old, 8.5.12 or newer is required" >&2
    exit 1
}

echo "== Grocy ${VERSION}: downloading release"
rm -rf "$ARCHIVE" app
wget -q -O "$ARCHIVE" "$URL"
echo "${SHA256}  ${ARCHIVE}" | sha256sum -c -
mkdir app
unzip -q "$ARCHIVE" -d app
rm -f "$ARCHIVE"

# Pre-deploy database copy. Nightly backups are made by start.sh.
if [ -f "$DATA/grocy.db" ]; then
    DEST="$DATA/backups/pre-deploy/$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$DEST"
    php85 backup.php "$DATA/grocy.db" "$DEST/grocy.db"
    cp -p "$DATA/config.php" "$DEST"/
    echo "== Database copied to $DEST"
    # Keep only the last KEEP_PREDEPLOY copies
    ls -1d "$DATA"/backups/pre-deploy/*/ 2>/dev/null | sort | head -n -"$KEEP_PREDEPLOY" | while read -r old; do
        rm -rf "$old"
    done
fi

echo "== Done: Grocy ${VERSION}, PHP $(php85 -r 'echo PHP_VERSION;')"
