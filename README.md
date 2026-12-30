# FTB Evolution 2 server image

A Docker image that runs a dedicated server for
[FTB Evolution 2](https://www.feed-the-beast.com/modpacks/135-ftb-evolution-2).
It is unofficial and not affiliated with Feed The Beast.

Currently pinned to pack version 1.13.2 (Minecraft 26.1.2, NeoForge, Java 25).
Builds for amd64 and arm64.

The image does not contain the mods. On first start, it runs the official FTB
server installer, which downloads about 1 GB into the `/data` volume.

## Run

1. In `compose.yaml`, set `EULA: "TRUE"` to accept the
   [Minecraft EULA](https://aka.ms/MinecraftEULA).
2. Start the server:

   ```sh
   docker compose up -d --build
   docker compose logs -f
   ```

The server is ready when the log shows `Done (…s)!`. Players need the same pack
version on their client.

The host needs memory beyond the Java heap: allow about 10 GB for the default
`MEMORY=8G`. On Docker Desktop or Podman, raise the VM's memory limit to match.

## Configure

| Variable | Default | Purpose |
|---|---|---|
| `EULA` | `false` | Must be `TRUE` for the server to start |
| `MEMORY` | `8G` | Maximum Java heap. FTB lists 6 GB minimum, 8 GB recommended |
| `JVM_OPTS` | | Extra Java flags, separated by spaces |
| `PUID` / `PGID` | `1000` | User and group that own `/data` and run the server |
| `PACK_VERSION_ID` | `100690` | FTB version ID to install |
| `PROP_*` | | Any `server.properties` setting |

For `PROP_*`, use upper case and replace `-` with `_`: `PROP_MAX_PLAYERS` sets
`max-players`. Replace `.` with `__`: `PROP_RCON__PORT` sets `rcon.port`. These
are applied on every start. Settings without a variable keep the value in
`/data/server.properties`.

## Console

```sh
docker compose attach minecraft
```

Detach with Ctrl-P then Ctrl-Q. Ctrl-C stops the server.

## Back up

```sh
docker compose stop
docker compose run --rm --no-deps -T --entrypoint tar minecraft -C /data -cz world server.properties > backup.tar.gz
docker compose start
```

## Upgrade the pack

Back up first. The installer updates `/data` in place and may overwrite pack
files you have edited.

1. Find the new version ID on the pack page.
2. Change `PACK_VERSION_ID` in `Dockerfile` and the image tag in `compose.yaml`.
3. Run `docker compose up -d --build`.
