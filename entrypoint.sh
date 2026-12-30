#!/usr/bin/env bash
set -euo pipefail

log() { echo "[entrypoint] $*"; }
die() { log "ERROR: $*" >&2; exit 1; }

if [[ "${EULA,,}" != "true" ]]; then
    die "Set EULA=TRUE to accept the Minecraft EULA (https://aka.ms/MinecraftEULA)."
fi

# Fix volume ownership, then re-run this script as the unprivileged user.
if [[ "$(id -u)" == "0" && "$PUID" != "0" ]]; then
    find /data \( ! -uid "$PUID" -o ! -gid "$PGID" \) -exec chown -h "$PUID:$PGID" {} +
    exec setpriv --reuid="$PUID" --regid="$PGID" --clear-groups "$0" "$@"
fi

export HOME=/data
cd /data

# The marker is written only after a successful install, so an interrupted
# install or upgrade is retried on the next start.
marker=.installed-version
wanted="$PACK_ID/$PACK_VERSION_ID"
installed="$(cat "$marker" 2>/dev/null || true)"
if [[ "$installed" != "$wanted" ]]; then
    log "Installing pack $wanted (currently installed: ${installed:-none})"
    rm -f "$marker"
    ftb-server-installer -auto -force -no-java -no-colours \
        -dir /data -pack "$PACK_ID" -version "$PACK_VERSION_ID" \
        || die "The FTB installer failed."
fi

# run.sh names the args file of the NeoForge version that was just installed.
args_file="$(grep -oE 'libraries/[^ ]+/unix_args\.txt' run.sh 2>/dev/null | head -n1 || true)"
[[ -n "$args_file" && -f "$args_file" ]] || die "NeoForge is missing; the install did not complete."
echo "$wanted" > "$marker"

echo "eula=true" > eula.txt

if [[ ! -f server.properties && -f default-server.properties ]]; then
    cp default-server.properties server.properties
fi
# On first boot the pack's default-server-properties mod replaces
# server.properties with those same defaults, discarding any changes made here.
# This is the marker it leaves once it has run.
mkdir -p local
touch local/default-used.marker

# PROP_MAX_PLAYERS=10 -> max-players=10. A double underscore becomes a dot.
while IFS= read -r var; do
    key="${var#PROP_}"
    key="${key,,}"
    key="${key//__/.}"
    key="${key//_/-}"
    touch server.properties
    awk -v key="$key" 'index($0, key "=") != 1' server.properties > server.properties.tmp
    printf '%s=%s\n' "$key" "${!var}" >> server.properties.tmp
    mv server.properties.tmp server.properties
done < <(compgen -e PROP_ || true)

# Later flags win, so MEMORY and JVM_OPTS override the pack's own JVM args.
read -ra jvm_opts <<< "$JVM_OPTS"
log "Starting the server with a $MEMORY heap"
exec java @user_jvm_args.txt "-Xmx$MEMORY" "${jvm_opts[@]}" "@$args_file" nogui "$@"
