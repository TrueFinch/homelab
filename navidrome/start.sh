#!/bin/sh
# Navidrome on Homedroid.
#
# Homedroid deploys run inside Alpine under proot (-0, root at files/alpine). DNS,
# certificates and ffmpeg are available there and files can be executed directly,
# so just run the binary.
#
# Since Homedroid 1.3.0 deploys can't see the SSH home folder (/mnt/homedroid), so
# the music and database live inside Alpine, in /var/lib/navidrome-homelab.
#
# When started by hand from the Android shell (ssh homedroid), Android 10+ (W^X)
# blocks executing files from the data folder, so the binary runs through proot
# with the loader from the APK, its own resolv.conf and Android's certificates.
set -e

HERE=$(cd "$(dirname "$0")" && pwd)
PORT="${PORT:-4533}"

# Homedroid's deploy unpacker doesn't preserve the executable bit
chmod +x "$HERE/navidrome"

# Consistent nightly database backup by Navidrome itself, keeping 7 copies.
# Deploys run in UTC, so 23:00 here is 04:00 local time (UTC+5).
backup_env() {
    export ND_BACKUP_PATH="${ND_BACKUP_PATH:-$ND_DATAFOLDER/backups/nightly}"
    export ND_BACKUP_SCHEDULE="${ND_BACKUP_SCHEDULE:-0 23 * * *}"
    export ND_BACKUP_COUNT="${ND_BACKUP_COUNT:-7}"
    mkdir -p "$ND_MUSICFOLDER" "$ND_DATAFOLDER" "$ND_BACKUP_PATH"
}

if [ -f /etc/alpine-release ]; then
    # --- inside a Homedroid deploy (Alpine) ---
    export ND_MUSICFOLDER="${ND_MUSICFOLDER:-/var/lib/navidrome-homelab/music}"
    export ND_DATAFOLDER="${ND_DATAFOLDER:-/var/lib/navidrome-homelab/data}"
    # Without this check a wrong path would silently start an empty library
    if [ ! -f "$ND_DATAFOLDER/navidrome.db" ] && [ "${ALLOW_NEW_DB:-0}" != 1 ]; then
        echo "No database at $ND_DATAFOLDER/navidrome.db, not starting." >&2
        echo "For a first install, set ALLOW_NEW_DB=1 in the deploy's Env." >&2
        exit 1
    fi
    backup_env
    exec "$HERE/navidrome" --port "$PORT"
fi

# --- manual start from the Android shell ---
APP=/data/user/0/dev.homedroid/files
# The APK library path changes when the app is updated
LIB=$(dirname "$(readlink "$APP/bin/proot")")

export PROOT_LOADER="$LIB/libproot-loader.so"
export PROOT_TMP_DIR="$APP/home/.cache/proot"
mkdir -p "$PROOT_TMP_DIR"

export ND_FFMPEGPATH="${ND_FFMPEGPATH:-$LIB/libffmpeg.so}"
export ND_MUSICFOLDER="${ND_MUSICFOLDER:-$APP/alpine/var/lib/navidrome-homelab/music}"
export ND_DATAFOLDER="${ND_DATAFOLDER:-$APP/alpine/var/lib/navidrome-homelab/data}"
backup_env

# Android has no /etc/resolv.conf, so the Go resolver tries [::1]:53
RESOLV="$APP/home/.cache/navidrome-resolv.conf"
printf 'nameserver 1.1.1.1\nnameserver 8.8.8.8\n' > "$RESOLV"
# Android root certificates (Go doesn't look for them there on its own)
export SSL_CERT_DIR=/system/etc/security/cacerts

exec "$APP/bin/proot" -b "$RESOLV:/etc/resolv.conf" "$HERE/navidrome" --port "$PORT"
