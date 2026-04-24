# mini-cicd-mvp

`mini-cicd-mvp` is a minimal CI/CD demo for Java backend projects. It shows how to keep a small delivery loop inside the repository:

```text
source -> jar -> Docker image -> offline image bundle -> docker-compose -> local startup
```

## Quick Start

Requirements:

- Java 17
- Maven
- Docker
- Docker Compose

Build the demo package:

```bat
scripts\build.cmd -Modules app -Version v0.1.0
```

Start the service from the local compose template:

```bash
cd compose-system
docker compose up -d
curl http://localhost:8080/health
curl http://localhost:8080/version
```

Simulate offline deployment:

```bash
cd release/mini-cicd-mvp-v0.1.0-<timestamp>
sh update.sh
```

## Documentation

- [Usage](docs/usage.md)
- [Article Notes](docs/article-notes.md)

## What This Demo Covers

- CI: Maven package, Docker image build, stable version naming.
- CD: offline image tar, docker-compose template, deploy script, release manifest.
- Traceability: `release-manifest.json` records version, build time, source, image names, and checks.

## What This Demo Does Not Cover

- Cloud pipeline triggers.
- Remote image registry push.
- Release approval, gray release, rollback, audit, or vulnerability scanning.
- Real business configuration, secrets, customer IPs, or private image addresses.
