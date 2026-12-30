#!/usr/bin/env bash
# Sends a Minecraft status ping. A plain TCP check would pass too early,
# because the port opens before the world has loaded.
set -euo pipefail

port="$(sed -n 's/^server-port=\([0-9]*\).*/\1/p' /data/server.properties)"
exec 3<>"/dev/tcp/127.0.0.1/${port:-25565}"

# Handshake (protocol -1, host "localhost", next state: status), then the request.
printf '\x13\x00\xff\xff\xff\xff\x0f\x09localhost\x63\xdd\x01\x01\x00' >&3

# Read the whole reply (a varint length, then that many bytes). Closing the
# connection with unread data makes the server log a stack trace.
length=0 shift=0
while :; do
    byte="$(head -c 1 <&3 | od -An -tu1 | tr -d ' ')"
    [[ -n "$byte" ]] || exit 1
    length=$(( length | (byte & 127) << shift ))
    (( byte & 128 )) || break
    (( shift += 7 ))
done
head -c "$length" <&3 | grep -a '"version"' > /dev/null
