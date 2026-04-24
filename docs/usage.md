# Usage

## Build

```bat
scripts\build.cmd -Modules app -Version v0.1.0
```

The script:

1. Builds the Maven jar.
2. Copies the jar into the Docker build context.
3. Builds two image tags:
   - `mini-cicd-mvp-<timestamp>:v0.1.0`
   - `mini-cicd-mvp-release:v0.1.0`
4. Saves the images into an offline tar package.
5. Creates a release directory with compose, deploy script, manifest, and deploy README.

## Local Compose Startup

```bash
cd compose-system
docker compose up -d
curl http://localhost:8080/health
curl http://localhost:8080/version
```

## Offline Package Startup

```bash
cd release/mini-cicd-mvp-v0.1.0-<timestamp>
sh update.sh
```

`update.sh` loads every `*.tar` and `*.tar.gz` file in the release directory before starting Docker Compose. This mirrors a production-friendly pattern where a package may contain one or more image bundles.
