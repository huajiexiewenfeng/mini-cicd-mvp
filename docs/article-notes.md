# Article Notes

This demo supports the article idea: a minimal CI/CD MVP can start inside a normal backend repository before introducing a full CI/CD platform.

## CI Mapping

- `mvn package` creates a repeatable jar.
- `scripts/build.ps1` gives the project one build entry point.
- Docker image naming makes every build traceable.

## CD Mapping

- The release directory is the delivery unit.
- The image tar allows offline deployment.
- `docker-compose.yml` describes how to start the service.
- `update.sh` loads all image bundles in the current directory, then starts compose.
- `release-manifest.json` explains what the package contains and how to verify it.

## Boundaries

This is not a full release platform. It intentionally avoids automatic triggers, registry push, approvals, gray release, rollback, audit, and notifications.
