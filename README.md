# CnCNet Docker Tunnel Server based on .NET Core

This repository contains Dockerfiles to create a CnCNet tunnel server in Docker using .NET 8/.NET 9/.NET 10 Core technology.

> **.NET 10 onward uses a different upstream.** The .NET 10 `Dockerfile` pulls the server from [Rowtag/cncnet-server](https://github.com/Rowtag/cncnet-server). The .NET 8 and .NET 9 images still pull the older [Rans4ckeR/cncnet-server](https://github.com/Rans4ckeR/cncnet-server) builds and get no more updates.
>
> What is different in the .NET 10 image:
> - The Rowtag release is a self-contained binary, so the image no longer installs .NET. It is built on `mcr.microsoft.com/dotnet/runtime-deps:10.0` and is about 290MB instead of 1.3GB.
> - The command-line options are different (see [Tunnel options](#tunnel-options)). The old `--2 --3 --m --p --p2` flags do not work on .NET 10.
> - Settings can also be set with `CNCNET_*` environment variables. Nested keys use double underscores, for example `CNCNET_MASTERSERVER__PASSWORD`.
> - A web dashboard runs inside the container on TCP 1337. It is not published by default. If you publish it, set `CNCNET_MAINTENANCE__PASSWORD` first, because it has no password otherwise.
> - The container runs as the non-root `app` user.

[![Docker Image CI - dotnet10](https://github.com/CnCNet/cncnet-docker-dotnetcore-tunnel/actions/workflows/publish-docker-image-dotnet10.yml/badge.svg)](https://github.com/CnCNet/cncnet-docker-dotnetcore-tunnel/actions/workflows/publish-docker-image-dotnet10.yml)
[![Docker Image CI - dotnet9](https://github.com/CnCNet/cncnet-docker-dotnetcore-tunnel/actions/workflows/publish-docker-image-dotnet9.yml/badge.svg)](https://github.com/CnCNet/cncnet-docker-dotnetcore-tunnel/actions/workflows/publish-docker-image-dotnet9.yml)
[![Docker Image CI - dotnet8](https://github.com/CnCNet/cncnet-docker-dotnetcore-tunnel/actions/workflows/publish-docker-image-dotnet8.yml/badge.svg)](https://github.com/CnCNet/cncnet-docker-dotnetcore-tunnel/actions/workflows/publish-docker-image-dotnet8.yml)

---

## Quick Start (Docker Compose)

The `.env` file is the only file you need to edit. It holds the server name, ports and passwords.

```sh
git clone https://github.com/CnCNet/cncnet-docker-dotnetcore-tunnel.git
cd cncnet-docker-dotnetcore-tunnel
cp .env.example .env
nano .env
docker compose up -d
```

`.env` is ignored by git, so your passwords are never committed. The `CNCNET_*` password settings only apply to the .NET 10 (Rowtag) image.

Useful commands:

```sh
# View logs
docker compose logs -f

# Apply changes after editing .env
docker compose up -d

# Update to a newer Dockerfile
git pull && docker compose up -d --build

# Stop
docker compose down
```

---

## Quick Start (Prebuilt Image)

Each .NET version is automatically built and published to the GitHub Container Registry, so you can pull and run it directly — no need to clone this repo or build anything:

| .NET version | Image |
| --- | --- |
| .NET 10 (recommended) | `ghcr.io/cncnet/cncnet-docker-dotnetcore-tunnel-dotnet10:latest` |
| .NET 9 | `ghcr.io/cncnet/cncnet-docker-dotnetcore-tunnel-dotnet9:latest` |
| .NET 8 | `ghcr.io/cncnet/cncnet-docker-dotnetcore-tunnel-dotnet8:latest` |

```sh
docker run -d --name my-tunnel-server \
    -p 50000:50000/tcp \
    -p 50000:50000/udp \
    -p 50001:50001/tcp \
    -p 50001:50001/udp \
    -p 8054:8054/udp \
    -p 3478:3478/udp \
    --cap-add=NET_RAW --cap-add=NET_ADMIN \
    --restart unless-stopped \
    -v /path/to/host/logs:/logs \
    -e SERVER_NAME="My Custom Tunnel Name" \
    -e PORT1=50001 \
    -e PORT2=50000 \
    ghcr.io/cncnet/cncnet-docker-dotnetcore-tunnel-dotnet10:latest
```

Prefer to build the image yourself (e.g. to customise the tunnel options)? Follow the steps below instead.

---

## Getting Started (Build It Yourself)

### 1. Clone the Dockerfile you want from this repo to your server.

The default `Dockerfile` targets .NET 10 (recommended). Older `dockerfile-dotnet8` and `dockerfile-dotnet9` variants are also provided.

### 2. Build the Docker image

Replace `my-tunnel-server` with a name that helps you identify your container:

```sh
docker build -t my-tunnel-server .
```

### 3. Run your new container with the below:

```sh
docker run -d --name my-tunnel-server \
    -p 50000:50000/tcp \
    -p 50000:50000/udp \
    -p 50001:50001/tcp \
    -p 50001:50001/udp \
    -p 8054:8054/udp \
    -p 3478:3478/udp \
    --cap-add=NET_RAW --cap-add=NET_ADMIN \
    --restart unless-stopped \
    -v /path/to/host/logs:/logs \
    -e SERVER_NAME="My Custom Tunnel Name" \
    -e PORT1=50001 \
    -e PORT2=50000 \
    my-tunnel-server
```

### Tunnel options

You can edit your dockerfile to add extra tunnel options.

#### .NET 10 (Rowtag)

```
SERVER OPTIONS:
  --name, -n <name>         Server name shown in server list
  --maxclients, -m <n>      Maximum clients (default: 200)
  --timeout, -t <sec>       Client timeout in seconds (default: 60)

TUNNEL OPTIONS:
  --port, -p <port>         V3 tunnel UDP port (default: 50001)
  --iplimit, -l <n>         Max clients per IP for V3 (default: 8)
  --portv2 <port>           V2 tunnel port (default: 50000)
  --iplimitv2 <n>           Max requests per IP for V2 (default: 4)
  --nop2p                   Disable STUN/P2P servers

MASTER SERVER:
  --nomaster                Don't register to master server
  --master <url>            Master server URL
  --masterpw <pw>           Master server password

OTHER:
  --maintpw <pw>            Maintenance / web dashboard password
  --nostatus                Disable the web dashboard
  --statusport <port>       Web dashboard TCP port (default: 1337)
  --logdir <dir>            Log directory (default: logs)
  --verbose, -v             Debug logging
```

V2 and V3 tunnels are on by default, so no flag is needed to enable them. Passwords are better passed as environment variables than in the command, for example `-e CNCNET_MASTERSERVER__PASSWORD="masterpassword"`.

So your .NET 10 dockerfile run command may end up looking like
```
CMD ["sh", "-c", "/app/cncnet-server --name \"CnCNet UK | cncnet.org\" --maxclients 200 --port 50001 --portv2 50000 2>&1 | tee /logs/cncnet-server.log"]
```

#### .NET 8 / .NET 9 (Rans4ckeR)

```
Options:
  -?, -h, --help                                        Show help and usage information
  --version                                             Show version information
  -n, --name (REQUIRED)                                 Name of the server
  -p, --tunnel-port                                     Port used for the V3 tunnel server [default: 50001]
  -p2, --tunnel-v2-port                                 Port used for the V2 tunnel server [default: 50000]
  -m, --max-clients                                     Maximum clients allowed on the tunnel server
                                                        [default: 200]
  -nm, --no-master-announce                             Don't register to master [default: False]
  -masp, --master-password                              Master password []
  -maip, --maintenance-password                         Maintenance password []
  -mu, --master-server-url                              Master server URL [default:
                                                        https://cncnet.org/api/v1/master-announce]
  -i, --ip-limit                                        Maximum clients allowed per IP address [default: 8]
  -np, --no-peer-to-peer                                Disable STUN NAT traversal server (UDP 8054 & 3478)
                                                        [default: False]
  -3, --tunnel-v3-enabled                               Start a V3 tunnel server [default: True]
  -2, --tunnel-v2-enabled                               Start a V2 tunnel server [default: True]
  -sel, --server-log-level                              CnCNet server messages log level [default: Warning]
  <Critical|Debug|Error|Information|None|Trace|Warning
  >
  -syl, --system-log-level                              Low level system messages log level [default:
  <Critical|Debug|Error|Information|None|Trace|Warning  Warning]
  >
  -6, --announce-ipv6                                   Announce IPv6 address to master server [default:
                                                        True]
  -4, --announce-ipv4                                   Announce IPv4 address to master server [default:
                                                        True]
  -h, --tunnel-v2-https                                 Use https Tunnel V2 web server [default: False]
  -mps, --max-packet-size                               Maximum accepted packet size [default: 2048]
  -mpg, --max-pings-global                              Maximum accepted ping requests globally [default:
                                                        1024]
  -mpi, --max-pings-per-ip                              Maximum accepted ping requests per IP [default: 20]
  -ai, -master-announce-interval                        Master server announce interval in seconds
                                                        [default: 60]
  -c, --client-timeout                                  Client timeout in seconds [default: 60]
```

So your .NET 8 / .NET 9 dockerfile run command may end up looking like
```
CMD ./cncnet-server --name "CnCNet UK | cncnet.org" --2 --3 --m 200 --p 50001 --p2 50000 --masp "masterpassword" > cncnet-server.log 2>&1 && tail -f
```
For example to change the servername and the official password needed to recognise your server as an official tunnel


### 3a. Using Docker Compose (Optional)
See [Quick Start (Docker Compose)](#quick-start-docker-compose). To build the .NET 8 or .NET 9 image with compose, change `dockerfile: Dockerfile` in `docker-compose.yml` to `dockerfile-dotnet8` or `dockerfile-dotnet9`.

## Sponsored by

The cncnet tunnel server software is a CnCNet project. CnCNet is sponsored by DigitalOcean.

<a href="https://www.digitalocean.com/?refcode=337544e2ec7b&utm_campaign=Referral_Invite&utm_medium=opensource&utm_source=CnCNet" title="Powered by Digital Ocean" target="_blank">
    <img src="https://opensource.nyc3.cdn.digitaloceanspaces.com/attribution/assets/PoweredByDO/DO_Powered_by_Badge_blue.svg" width="201px" alt="Powered By Digital Ocean" />
</a>
