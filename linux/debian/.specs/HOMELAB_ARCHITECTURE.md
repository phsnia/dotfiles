# Homelab Architecture

Single-server homelab built around three components:

- **Tailscale** — private WireGuard mesh and the only ingress path.
- **1Panel** — host control plane: Docker lifecycle, local app store, proxy/TLS, backups.
- **RustDesk** — remote desktop control between devices, with an optional self-hosted `hbbs`/`hbbr` server managed by 1Panel.

The server has no intentionally public service. Devices join the tailnet, and administration and self-hosted RustDesk traffic go through `tailscale0`.

## Devices

Devices are clients: they need the Tailscale client, plus an SSH/SCP client for admin work or the RustDesk client to control or be controlled. No VPN concentrator, port forwarding, or public DNS record is required.

| Role | Examples | Software | Reaches |
|---|---|---|---|
| Admin | `debian` laptop, admin desktop | Tailscale, browser, SSH/SCP, RustDesk client | 1Panel UI, server SSH/SCP, RustDesk targets |
| RustDesk target | Windows/macOS desktop, phone | Tailscale, RustDesk host or app | RustDesk sessions when permitted |

Tailnet example: the admin laptop `debian` uses `100.99.50.51`; a Windows desktop `desktop-1bikkbk` uses `100.124.103.64`. The server joins the same tailnet as `<server>` with MagicDNS name `<server>.<tailnet>.ts.net`.

The admin laptop installs RustDesk as the Flatpak `com.rustdesk.RustDesk` from `packages.conf`. A **target host** is any device whose desktop may be controlled. A headless server has no desktop, so manage it with SSH and 1Panel instead of running a RustDesk host on it.

```mermaid
flowchart LR
    subgraph Devices["Devices"]
        direction TB
        Admin["Admin laptop or desktop<br/>Tailscale + browser + SSH + RustDesk"]
        Target["RustDesk target host<br/>desktop or phone"]
    end

    subgraph Tailnet["Tailscale tailnet - WireGuard mesh"]
        Mesh["MagicDNS + ACLs<br/>tailnet-only reachability"]
    end

    subgraph Server["Server - Debian or Ubuntu"]
        direction TB
        TS0["tailscale0<br/>100.x.y.z"]
        FW["Host firewall<br/>deny public, allow tailnet and loopback"]
        Panel["1Panel<br/>UI + local app store + Docker lifecycle"]
        Engine["Docker Engine"]
        RD["RustDesk Server OSS - optional<br/>hbbs rendezvous + hbbr relay"]
    end

    Admin -->|1Panel UI + SSH/SCP| Mesh
    Target -.->|registration via tailnet| Mesh
    Mesh -->|encrypted tunnel| TS0
    TS0 --> FW
    FW -->|1Panel port| Panel
    FW -->|hbbs/hbbr ports| RD
    Panel -->|docker compose| Engine
    Engine -->|optional stack| RD
    Admin -.->|ID lookup| RD
    Admin -.->|E2E session, direct or relayed| Target
```

## Tailscale

- All devices authenticate to the same tailnet and get `100.x.y.z` addresses plus MagicDNS names.
- Traffic is WireGuard-encrypted; devices connect through NAT traversal where possible, with no router port forwarding.
- Suggested tags: `tag:server` for the server, `tag:admin` for admin devices. Allow `tag:admin` to reach server SSH, the 1Panel port and the RustDesk ports; allow no one else unless needed.
- SSH/SCP uses the tailnet address or MagicDNS name. Tailscale SSH can replace host SSH key management.
- Self-hosted RustDesk uses the same tailnet: clients resolve `<server>` through MagicDNS and reach `hbbs`/`hbbr` over `tailscale0`. Public RustDesk mode needs only outbound internet from clients and targets.

## RustDesk

RustDesk attaches to an existing desktop session on a remote device. It is a remote-desktop protocol, not a network path: traffic runs over `tailscale0` (self-hosted) or RustDesk's public rendezvous/relay with E2E encryption (public mode).

### Deployment model

1. **Self-hosted RustDesk Server OSS (recommended)** — run `hbbs` (ID/rendezvous) and `hbbr` (relay) as a 1Panel-managed Docker Compose stack. Clients use the custom server setting pointing at the server's tailnet hostname. All ports are restricted to the tailnet.
2. **Public RustDesk infrastructure** — nothing to maintain; clients use the default rendezvous/relay over outbound connections. Simpler, but depends on public infrastructure.

```mermaid
sequenceDiagram
    autonumber
    actor Admin as Admin RustDesk client
    participant HBBS as hbbs over Tailscale
    participant Target as Target RustDesk host
    participant HBBR as hbbr over Tailscale

    Admin->>HBBS: Request session by target ID
    HBBS->>Target: Notify and coordinate connection
    alt Direct P2P over tailnet
        Admin->>Target: Encrypted screen and input stream
    else Relay fallback
        Admin->>HBBR: Open relay channel
        HBBR->>Target: Forward encrypted stream
    end
    Target-->>Admin: Screen frames and input events
    Note over Admin,Target: End-to-end encryption, relay forwards ciphertext only
```

### Server ports (self-hosted)

| Port | Service | Purpose | Exposure |
|---|---|---|---|
| `21114/tcp` | `hbbs` | Optional HTTP API / web console | Tailnet only, if needed |
| `21115/tcp` | `hbbs` | NAT type test | Tailnet only |
| `21116/tcp+udp` | `hbbs` | ID registration, heartbeat, hole punching | Tailnet only |
| `21117/tcp` | `hbbr` | Relay | Tailnet only |
| `21118-21119/tcp` | `hbbs`/`hbbr` | Optional web client | Tailnet only, if needed |

Public mode opens no inbound RustDesk ports.

## Server

The server runs Debian/Ubuntu with Docker, the Tailscale daemon, the 1Panel service, and optionally the RustDesk Server stack.

### 1Panel

- Host management service on its configured admin port, exposed only to the tailnet by the firewall.
- Manages Docker Engine, the external `1panel-network`, and local apps under `/opt/1panel/resource/apps/local/`.
- Owns host-level concerns: app lifecycle, container logs, optional reverse proxy/TLS, scheduled backups, firewall.

### RustDesk Server (optional)

- Separate 1Panel Docker Compose stack using the official `rustdesk/rustdesk-server` images: `hbbs` and `hbbr`, on `1panel-network` or host networking as needed for TCP/UDP forwarding.
- Persist `hbbs` data (`id_ed25519`, `id_ed25519.pub`, SQLite database) in a dedicated volume; losing the keys forces every client to be reconfigured.
- Keep ports 21114-21119 tailnet-only. Only if off-tailnet clients need it, expose the minimal `hbbs`/`hbbr` ports and keep 1Panel private.

```mermaid
flowchart TB
    subgraph Host["Server host"]
        direction TB
        TS0["tailscale0 interface"]
        FW["Firewall - tailnet only"]
        Panel["1Panel control plane<br/>UI, local app store, backups, proxy"]
        Engine["Docker Engine"]
        Net[("1panel-network<br/>external bridge")]

        subgraph RDC["RustDesk Server OSS - optional"]
            direction LR
            HBBS["hbbs<br/>ID and rendezvous"]
            HBBR["hbbr<br/>relay"]
        end

        RDData[("rustdesk data<br/>keys and SQLite DB")]
    end

    Admin["Admin via Tailscale"]

    Admin --> TS0
    TS0 --> FW
    FW -->|1Panel UI| Panel
    FW -->|RustDesk ports| RDC
    Panel -->|manages containers| Engine
    Engine -->|starts optional stack| RDC
    Engine --- Net
    RDC --- Net
    RDC -->|hbbs persists| RDData
```

### Ports

| Port | Binding | Purpose | Exposure |
|---|---|---|---|
| `<1panel-port>/tcp` | 1Panel configured port | 1Panel admin UI/API | Tailnet only via firewall |
| `22/tcp` | host SSH | Admin SSH/SCP and port forwarding | Tailnet only; optionally Tailscale SSH |
| `21114-21119` | `hbbs`/`hbbr` (optional) | RustDesk Server, see table above | Tailnet only |
| `443/80` | none by default | Optional host reverse proxy in front of 1Panel | Blocked from internet |

If the server has a public IP, drop public access to 1Panel's port with the host firewall or cloud security group, or bind it to the `tailscale0` address.

### Backup

- Back up the `hbbs` data volume (`id_ed25519`, `id_ed25519.pub`, SQLite database) with 1Panel scheduled backups or host snapshots. Keep an offline encrypted copy so paired clients need no reconfiguration after a rebuild.
- `hbbr` is stateless and can be recreated from the compose file.

## Security boundaries

1. **Internet — untrusted**: no public inbound ports; all access arrives through Tailscale.
2. **Tailnet — private**: least-privilege ACLs with tagged devices; protect Tailscale accounts with MFA and device approval.
3. **Server host — trusted**: 1Panel controls Docker, so its admin port and SSH must stay tailnet-only. Keep the host and 1Panel updated.
4. **RustDesk — remote control**: keep `hbbs`/`hbbr` tailnet-only, use strong passwords or approval for unattended access, keep server and clients updated, and protect the `hbbs` private key and its backups. Sessions are E2E encrypted, but a compromised admin or target device still exposes that desktop.
