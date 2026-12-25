#!/bin/sh
# Grocy on Homedroid.
#
# Homedroid deploys run inside Alpine under proot. Since Homedroid 1.3.0 they can't see
# the Homedroid home folder (/mnt/homedroid), so the data lives in Alpine's /var/lib,
# like the data of Homedroid's own modules. Redeploys only touch /srv/grocy.
#
# Grocy is served by PHP's built-in web server: one process to supervise, enough
# for a household. It is not meant to face the internet, so keep this port inside
# the LAN or a VPN.
set -e

HERE=$(cd "$(dirname "$0")" && pwd)
PORT="${PORT:-9283}"

export GROCY_DATAPATH="${GROCY_DATAPATH:-/var/lib/grocy-homelab}"
# Language when the browser's own isn't available. Other settings: config.php in GROCY_DATAPATH.
export GROCY_DEFAULT_LOCALE="${GROCY_DEFAULT_LOCALE:-ru}"
# Deploys run in UTC, but due dates need local time (UTC+5; the sign is inverted in Etc/ names)
export TZ="${GROCY_TZ:-Etc/GMT-5}"
# Parallel requests: a page loads many files at once
export PHP_CLI_SERVER_WORKERS="${PHP_CLI_SERVER_WORKERS:-4}"

NIGHTLY="$GROCY_DATAPATH/backups/nightly"
KEEP_NIGHTLY=7

mkdir -p "$NIGHTLY"
[ -f "$GROCY_DATAPATH/config.php" ] || cp "$HERE/app/config-dist.php" "$GROCY_DATAPATH/config.php"

# Nightly backup, after 04:00 local time. It is checked every 10 minutes, so a
# backup missed while the phone was off is made on the next start.
nightly_backups() {
    while kill -0 "$1" 2>/dev/null; do
        dest="$NIGHTLY/grocy-$(date +%Y%m%d).db"
        if [ "$(date +%H)" -ge 4 ] && [ -f "$GROCY_DATAPATH/grocy.db" ] && [ ! -f "$dest" ]; then
            if php85 "$HERE/backup.php" "$GROCY_DATAPATH/grocy.db" "$dest"; then
                echo "Nightly backup: $dest"
                ls -1 "$NIGHTLY"/grocy-*.db | sort | head -n -"$KEEP_NIGHTLY" | while read -r old; do
                    rm -f "$old"
                done
            fi
        fi
        sleep 600
    done
}
# $$ stays the server's pid after exec, so the loop ends together with the server
nightly_backups "$$" &

exec php85 \
    -d date.timezone="$TZ" \
    -d memory_limit=256M \
    -d upload_max_filesize=20M \
    -d post_max_size=25M \
    -d display_errors=0 \
    -d expose_php=0 \
    -S "0.0.0.0:$PORT" -t "$HERE/app/public" "$HERE/router.php"
