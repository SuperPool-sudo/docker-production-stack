# Production-ready Docker stack

A template for running a web application in production on a single VPS with Docker Compose:
**app + PostgreSQL + Redis + Nginx + automatic SSL + automated backups** — with healthchecks, resource limits, log rotation and network isolation.

This is the setup I deploy for small teams that need a reliable production server without Kubernetes.

## Architecture

```mermaid
flowchart LR
    U[Users] -->|80/443| N[Nginx<br/>TLS, security headers]
    C[Certbot<br/>auto-renew every 12h] -. certificates .-> N
    subgraph frontend network
      N --> A[App<br/>FastAPI, non-root]
    end
    subgraph backend network - internal, no internet
      A --> P[(PostgreSQL 16)]
      A --> R[(Redis 7)]
      B[Backup<br/>daily pg_dump + verify + retention] --> P
    end
    B --> F[./backups]
```

## What's inside

| Concern | How it's handled |
|---|---|
| **Small, safe image** | Multi-stage build, runs as non-root user, built-in `HEALTHCHECK` |
| **Startup order** | `depends_on: condition: service_healthy` — app starts only when DB and Redis are ready |
| **Isolation** | Database and Redis live in an `internal` network: not reachable from the internet, no outbound access |
| **SSL** | Let's Encrypt via HTTP-01, auto-renew every 12h, Nginx reloads every 6h — zero-downtime renewal |
| **Security headers** | HSTS, `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`, TLS 1.2+ only |
| **Resource limits** | CPU/RAM limits so one service can't take the whole server down |
| **Logs** | `json-file` rotation (3 × 10 MB per container) — the disk never fills up with logs |
| **Backups** | Daily `pg_dump` → gzip → integrity check → retention (7 days by default) |
| **Restore** | One command, with a confirmation prompt: `make restore FILE=...` |
| **Persistence** | Named volumes for Postgres and Redis (AOF enabled) |

## Quick start (local)

```bash
cp .env.example .env        # DOMAIN=localhost by default
make init                   # creates a self-signed certificate
make up
make health                 # {"db":"ok","redis":"ok"}
curl -k https://localhost/  # {"version":"dev","visits_db":1,"hits_cache":1}
```

## Production deploy

1. Point your domain's A record to the server.
2. In `.env` set `DOMAIN`, `LETSENCRYPT_EMAIL` and a strong `POSTGRES_PASSWORD`.
3. Run:
   ```bash
   make init    # gets a real Let's Encrypt certificate
   make up
   ```
4. Open only ports 22, 80 and 443 in the firewall.

## Backups

```bash
make backup                                        # backup now
ls backups/                                        # appdb_20261207_030000.sql.gz
make restore FILE=backups/appdb_20261207_030000.sql.gz
```

For off-site copies, sync `./backups` to S3 / DigitalOcean Spaces / Google Drive with `rclone` (with `rclone crypt` for encryption).

## Project structure

```
.
├── app/                     # demo FastAPI app (replace with yours)
├── nginx/templates/         # nginx config, ${DOMAIN} substituted at start
├── scripts/
│   ├── init-ssl.sh          # first-time certificate
│   ├── backup.sh            # dump + verify + retention
│   └── restore.sh           # restore with confirmation
├── docker-compose.yml
├── Dockerfile
├── Makefile
└── .env.example
```

## Using it for your app

Replace `app/` and `Dockerfile` with your application. Everything else — database, cache, SSL, backups, limits — stays the same.
