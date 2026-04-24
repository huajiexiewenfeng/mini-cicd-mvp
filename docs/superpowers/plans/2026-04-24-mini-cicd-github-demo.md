# Mini CI/CD GitHub Demo Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a public `mini-cicd-mvp` demo that shows a minimal backend delivery loop from source code to Maven artifact, Docker image, offline image bundle, compose startup, and release package.

**Architecture:** The repository contains a minimal Spring Boot app, a Docker build context, a PowerShell-based build pipeline, a static compose template, and generated release packages. The build script always creates a traceable timestamp image tag and a stable release image tag; the release `update.sh` loads every `*.tar` and `*.tar.gz` in the release directory before starting compose.

**Tech Stack:** Java 17, Spring Boot, Maven, Docker, Docker Compose, PowerShell, Bash, Markdown.

---

## File Structure

- Create `app/pom.xml`: Maven project definition for the demo service.
- Create `app/src/main/java/com/example/minicicd/MiniCicdApplication.java`: Spring Boot entry point.
- Create `app/src/main/java/com/example/minicicd/api/DemoController.java`: `/health`, `/version`, and `/hello` endpoints.
- Create `app/src/main/java/com/example/minicicd/config/AppProperties.java`: environment-backed app metadata.
- Create `app/src/main/resources/application.yml`: default port, app name, and app version.
- Create `app/src/test/java/com/example/minicicd/api/DemoControllerTest.java`: endpoint tests.
- Create `docker/app/Dockerfile`: runtime image for the generated jar.
- Create `scripts/modules.json`: module metadata used by the build script.
- Create `scripts/build.ps1`: main build, image, tar, and release package script.
- Create `scripts/build.cmd`: Windows-friendly wrapper around `build.ps1`.
- Create `compose-system/docker-compose.yml`: static compose template using the stable release tag.
- Create `compose-system/compose-generator.html`: optional offline compose generator.
- Create `release/.gitkeep`: keep release directory in git while excluding generated packages later if needed.
- Create `docs/usage.md`: user-facing usage flow.
- Create `docs/article-notes.md`: notes connecting demo behavior to the article.
- Create `README.md`: project overview and quick start.
- Modify `.gitignore`: ignore generated build, Docker context jar, and release package outputs.

---

### Task 1: Repository Baseline

**Files:**
- Create: `.gitignore`
- Create: `release/.gitkeep`
- Create: `README.md`

- [ ] **Step 1: Create ignore rules**

Create `.gitignore`:

```gitignore
app/target/
docker/app/*.jar
release/*
!release/.gitkeep
*.log
```

- [ ] **Step 2: Create the release placeholder**

Create `release/.gitkeep` as an empty file.

- [ ] **Step 3: Create the initial README**

Create `README.md`:

```markdown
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

## What This Demo Covers

- CI: Maven package, Docker image build, stable version naming.
- CD: offline image tar, docker-compose template, deploy script, release manifest.
- Traceability: `release-manifest.json` records version, build time, source, image names, and checks.

## What This Demo Does Not Cover

- Cloud pipeline triggers.
- Remote image registry push.
- Release approval, gray release, rollback, audit, or vulnerability scanning.
- Real business configuration, secrets, customer IPs, or private image addresses.
```

- [ ] **Step 4: Commit**

Run:

```bash
git add .gitignore release/.gitkeep README.md
git commit -m "chore: initialize demo repository baseline"
```

Expected: commit succeeds. If the directory is not a git repository yet, initialize git first with `git init`, then rerun the commit commands.

---

### Task 2: Minimal Spring Boot Service

**Files:**
- Create: `app/pom.xml`
- Create: `app/src/main/java/com/example/minicicd/MiniCicdApplication.java`
- Create: `app/src/main/java/com/example/minicicd/config/AppProperties.java`
- Create: `app/src/main/java/com/example/minicicd/api/DemoController.java`
- Create: `app/src/main/resources/application.yml`
- Create: `app/src/test/java/com/example/minicicd/api/DemoControllerTest.java`

- [ ] **Step 1: Create the Maven project**

Create `app/pom.xml`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 https://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>

    <parent>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-parent</artifactId>
        <version>3.3.5</version>
        <relativePath/>
    </parent>

    <groupId>com.example</groupId>
    <artifactId>mini-cicd-mvp</artifactId>
    <version>0.1.0</version>
    <name>mini-cicd-mvp</name>

    <properties>
        <java.version>17</java.version>
    </properties>

    <dependencies>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-web</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-test</artifactId>
            <scope>test</scope>
        </dependency>
    </dependencies>

    <build>
        <finalName>mini-cicd-mvp</finalName>
        <plugins>
            <plugin>
                <groupId>org.springframework.boot</groupId>
                <artifactId>spring-boot-maven-plugin</artifactId>
            </plugin>
        </plugins>
    </build>
</project>
```

- [ ] **Step 2: Create the application entry point**

Create `app/src/main/java/com/example/minicicd/MiniCicdApplication.java`:

```java
package com.example.minicicd;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class MiniCicdApplication {
    public static void main(String[] args) {
        SpringApplication.run(MiniCicdApplication.class, args);
    }
}
```

- [ ] **Step 3: Create app metadata configuration**

Create `app/src/main/java/com/example/minicicd/config/AppProperties.java`:

```java
package com.example.minicicd.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "app")
public record AppProperties(String name, String version) {
}
```

- [ ] **Step 4: Enable properties and create endpoints**

Create `app/src/main/java/com/example/minicicd/api/DemoController.java`:

```java
package com.example.minicicd.api;

import com.example.minicicd.config.AppProperties;
import java.time.OffsetDateTime;
import java.util.Map;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@EnableConfigurationProperties(AppProperties.class)
public class DemoController {
    private final AppProperties appProperties;

    public DemoController(AppProperties appProperties) {
        this.appProperties = appProperties;
    }

    @GetMapping("/health")
    public Map<String, String> health() {
        return Map.of("status", "UP");
    }

    @GetMapping("/version")
    public Map<String, String> version() {
        return Map.of(
            "name", appProperties.name(),
            "version", appProperties.version(),
            "time", OffsetDateTime.now().toString()
        );
    }

    @GetMapping("/hello")
    public Map<String, String> hello() {
        return Map.of("message", "hello from mini-cicd-mvp");
    }
}
```

- [ ] **Step 5: Create default configuration**

Create `app/src/main/resources/application.yml`:

```yaml
server:
  port: ${SERVER_PORT:8080}

app:
  name: ${APP_NAME:mini-cicd-mvp}
  version: ${APP_VERSION:local}
```

- [ ] **Step 6: Write endpoint tests**

Create `app/src/test/java/com/example/minicicd/api/DemoControllerTest.java`:

```java
package com.example.minicicd.api;

import static org.hamcrest.Matchers.equalTo;
import static org.hamcrest.Matchers.notNullValue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest
@AutoConfigureMockMvc
class DemoControllerTest {
    @Autowired
    private MockMvc mockMvc;

    @Test
    void healthReturnsUp() throws Exception {
        mockMvc.perform(get("/health"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.status", equalTo("UP")));
    }

    @Test
    void versionReturnsMetadata() throws Exception {
        mockMvc.perform(get("/version"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.name", equalTo("mini-cicd-mvp")))
            .andExpect(jsonPath("$.version", equalTo("local")))
            .andExpect(jsonPath("$.time", notNullValue()));
    }

    @Test
    void helloReturnsMessage() throws Exception {
        mockMvc.perform(get("/hello"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.message", equalTo("hello from mini-cicd-mvp")));
    }
}
```

- [ ] **Step 7: Run tests**

Run:

```bash
mvn -f app/pom.xml test
```

Expected: Maven finishes with `BUILD SUCCESS`.

- [ ] **Step 8: Commit**

Run:

```bash
git add app
git commit -m "feat: add minimal Spring Boot demo service"
```

---

### Task 3: Docker Runtime and Compose Template

**Files:**
- Create: `docker/app/Dockerfile`
- Create: `compose-system/docker-compose.yml`

- [ ] **Step 1: Create the Dockerfile**

Create `docker/app/Dockerfile`:

```dockerfile
FROM eclipse-temurin:17-jre

WORKDIR /app
COPY mini-cicd-mvp.jar /app/mini-cicd-mvp.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/mini-cicd-mvp.jar"]
```

- [ ] **Step 2: Create the compose template**

Create `compose-system/docker-compose.yml`:

```yaml
services:
  app:
    image: mini-cicd-mvp-release:v0.1.0
    pull_policy: never
    container_name: mini-cicd-mvp
    restart: always
    ports:
      - "8080:8080"
    environment:
      SERVER_PORT: "8080"
      APP_NAME: "mini-cicd-mvp"
      APP_VERSION: "v0.1.0"
    healthcheck:
      test: ["CMD-SHELL", "curl -fsS http://localhost:8080/health || exit 1"]
      interval: 10s
      timeout: 3s
      retries: 5
      start_period: 20s
```

- [ ] **Step 3: Commit**

Run:

```bash
git add docker/app/Dockerfile compose-system/docker-compose.yml
git commit -m "feat: add Docker runtime and compose template"
```

---

### Task 4: Build Script and Module Metadata

**Files:**
- Create: `scripts/modules.json`
- Create: `scripts/build.ps1`
- Create: `scripts/build.cmd`

- [ ] **Step 1: Create module metadata**

Create `scripts/modules.json`:

```json
{
  "modules": {
    "app": {
      "modulePath": "app",
      "jarPath": "app/target/mini-cicd-mvp.jar",
      "dockerContext": "docker/app",
      "dockerfile": "Dockerfile",
      "dockerArtifact": "mini-cicd-mvp.jar",
      "imageBaseName": "mini-cicd-mvp"
    }
  }
}
```

- [ ] **Step 2: Create the PowerShell build script**

Create `scripts/build.ps1`:

```powershell
param(
    [string[]]$Modules = @("app"),
    [Parameter(Mandatory = $true)]
    [string]$Version,
    [switch]$SkipMaven,
    [ValidateSet("timestamp", "release")]
    [string]$ImageNameMode = "timestamp",
    [string]$Platform = "linux/amd64"
)

$ErrorActionPreference = "Stop"

function Resolve-Root {
    return (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
}

function Get-GitValue {
    param([string[]]$Args, [string]$Fallback)
    try {
        $value = & git @Args 2>$null
        if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($value)) {
            return ($value | Select-Object -First 1)
        }
        return $Fallback
    } catch {
        return $Fallback
    }
}

if ($Version -notmatch '^v[0-9]+\.[0-9]+\.[0-9]+$') {
    throw "Version must match vMAJOR.MINOR.PATCH, for example v0.1.0"
}

$root = Resolve-Root
$moduleConfigPath = Join-Path $root "scripts/modules.json"
$moduleConfig = Get-Content $moduleConfigPath -Raw | ConvertFrom-Json
$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$releaseDir = Join-Path $root "release/mini-cicd-mvp-$Version-$timestamp"
New-Item -ItemType Directory -Force -Path $releaseDir | Out-Null

$builtImages = @()

foreach ($moduleName in $Modules) {
    $module = $moduleConfig.modules.$moduleName
    if ($null -eq $module) {
        throw "Unknown module: $moduleName"
    }

    $modulePath = Join-Path $root $module.modulePath
    $jarPath = Join-Path $root $module.jarPath
    $dockerContext = Join-Path $root $module.dockerContext
    $dockerArtifact = Join-Path $dockerContext $module.dockerArtifact
    $timestampImage = "$($module.imageBaseName)-$timestamp`:$Version"
    $releaseImage = "$($module.imageBaseName)-release`:$Version"

    if (-not $SkipMaven) {
        Write-Host "Building Maven module: $moduleName"
        & mvn -f (Join-Path $modulePath "pom.xml") clean package
        if ($LASTEXITCODE -ne 0) {
            throw "Maven build failed for module: $moduleName"
        }
    }

    if (-not (Test-Path $jarPath)) {
        throw "Jar not found: $jarPath"
    }

    Copy-Item -Force $jarPath $dockerArtifact

    Write-Host "Building Docker image: $timestampImage"
    & docker build --platform $Platform -f (Join-Path $dockerContext $module.dockerfile) -t $timestampImage -t $releaseImage $dockerContext
    if ($LASTEXITCODE -ne 0) {
        throw "Docker build failed for module: $moduleName"
    }

    if ($ImageNameMode -eq "release") {
        $runtimeImage = $releaseImage
    } else {
        $runtimeImage = $timestampImage
    }

    $builtImages += [PSCustomObject]@{
        module = $moduleName
        image = $timestampImage
        releaseImage = $releaseImage
        runtimeImage = $runtimeImage
    }
}

$tarName = "images-$Version-$timestamp.tar"
$tarPath = Join-Path $releaseDir $tarName
$imagesToSave = @()
foreach ($img in $builtImages) {
    $imagesToSave += $img.image
    $imagesToSave += $img.releaseImage
}

Write-Host "Saving Docker images to: $tarPath"
& docker save -o $tarPath $imagesToSave
if ($LASTEXITCODE -ne 0) {
    throw "docker save failed"
}

$composeTemplate = Get-Content (Join-Path $root "compose-system/docker-compose.yml") -Raw
$composeContent = $composeTemplate.Replace("mini-cicd-mvp-release:v0.1.0", "mini-cicd-mvp-release:$Version").Replace("APP_VERSION: `"v0.1.0`"", "APP_VERSION: `"$Version`"")
Set-Content -Path (Join-Path $releaseDir "docker-compose.yml") -Value $composeContent -Encoding UTF8

$updateScript = @'
#!/bin/bash

set -e

echo "=== start updating mini-cicd-mvp ==="

echo "1. checking Docker..."
docker version >/dev/null

echo "2. checking compose file..."
if [ ! -f ./docker-compose.yml ]; then
    echo "missing required file: ./docker-compose.yml"
    exit 1
fi

echo "3. loading image bundles..."
FOUND_IMAGE=false
for img_file in *.tar *.tar.gz; do
    if [ -f "$img_file" ]; then
        FOUND_IMAGE=true
        echo "loading image: $img_file"
        docker load -i "$img_file"
    fi
done

if [ "$FOUND_IMAGE" = "false" ]; then
    echo "no image bundle found in current directory"
    exit 1
fi

echo "4. starting docker compose services..."
docker compose -f docker-compose.yml up -d

echo "=== update complete ==="
docker compose -f docker-compose.yml ps
echo "health check: http://localhost:8080/health"
echo "version check: http://localhost:8080/version"
'@
Set-Content -Path (Join-Path $releaseDir "update.sh") -Value $updateScript -Encoding UTF8

$deployReadme = @"
# Deploy mini-cicd-mvp

Run this package from a machine with Docker and Docker Compose:

```bash
sh update.sh
curl http://localhost:8080/health
curl http://localhost:8080/version
```

`update.sh` loads every `*.tar` and `*.tar.gz` file in this directory before running Docker Compose.
"@
Set-Content -Path (Join-Path $releaseDir "README-deploy.md") -Value $deployReadme -Encoding UTF8

$manifest = [PSCustomObject]@{
    name = "mini-cicd-mvp"
    version = $Version
    buildTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    source = [PSCustomObject]@{
        gitCommit = Get-GitValue -Args @("rev-parse", "--short", "HEAD") -Fallback "local-demo"
        gitBranch = Get-GitValue -Args @("rev-parse", "--abbrev-ref", "HEAD") -Fallback "main"
    }
    images = $builtImages
    artifacts = @("docker-compose.yml", $tarName, "update.sh", "README-deploy.md")
    checks = @("GET http://localhost:8080/health", "GET http://localhost:8080/version")
}

$manifest | ConvertTo-Json -Depth 5 | Set-Content -Path (Join-Path $releaseDir "release-manifest.json") -Encoding UTF8

Write-Host ""
Write-Host "Build complete"
Write-Host "Release directory: $releaseDir"
Write-Host "Image bundle: $tarPath"
Write-Host "Next step:"
Write-Host "  cd `"$releaseDir`""
Write-Host "  sh update.sh"
```

- [ ] **Step 3: Create the Windows wrapper**

Create `scripts/build.cmd`:

```bat
@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build.ps1" %*
```

- [ ] **Step 4: Run a syntax check**

Run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -Command "$null = [scriptblock]::Create((Get-Content scripts/build.ps1 -Raw)); Write-Host 'PowerShell syntax OK'"
```

Expected: prints `PowerShell syntax OK`.

- [ ] **Step 5: Commit**

Run:

```bash
git add scripts
git commit -m "feat: add local build and release packaging script"
```

---

### Task 5: Offline Compose Generator

**Files:**
- Create: `compose-system/compose-generator.html`

- [ ] **Step 1: Create the offline generator**

Create `compose-system/compose-generator.html`:

```html
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>mini-cicd compose generator</title>
  <style>
    body { font-family: Arial, sans-serif; max-width: 880px; margin: 32px auto; padding: 0 16px; color: #1f2937; }
    label { display: block; margin-top: 16px; font-weight: 700; }
    input { width: 100%; box-sizing: border-box; padding: 10px; margin-top: 6px; border: 1px solid #cbd5e1; border-radius: 4px; }
    button { margin-top: 18px; padding: 10px 14px; border: 0; border-radius: 4px; background: #155e75; color: white; cursor: pointer; }
    pre { margin-top: 20px; padding: 16px; background: #f8fafc; border: 1px solid #e2e8f0; overflow: auto; }
  </style>
</head>
<body>
  <h1>mini-cicd compose generator</h1>

  <label for="image">Image</label>
  <input id="image" value="mini-cicd-mvp-release:v0.1.0">

  <label for="hostPort">Host Port</label>
  <input id="hostPort" value="8080">

  <label for="containerPort">Container Port</label>
  <input id="containerPort" value="8080">

  <label for="appName">App Name</label>
  <input id="appName" value="mini-cicd-mvp">

  <label for="appVersion">App Version</label>
  <input id="appVersion" value="v0.1.0">

  <button id="download">Download docker-compose.yml</button>

  <pre id="preview"></pre>

  <script>
    function compose() {
      const image = document.getElementById("image").value.trim();
      const hostPort = document.getElementById("hostPort").value.trim();
      const containerPort = document.getElementById("containerPort").value.trim();
      const appName = document.getElementById("appName").value.trim();
      const appVersion = document.getElementById("appVersion").value.trim();

      return `services:
  app:
    image: ${image}
    pull_policy: never
    container_name: mini-cicd-mvp
    restart: always
    ports:
      - "${hostPort}:${containerPort}"
    environment:
      SERVER_PORT: "${containerPort}"
      APP_NAME: "${appName}"
      APP_VERSION: "${appVersion}"
    healthcheck:
      test: ["CMD-SHELL", "curl -fsS http://localhost:${containerPort}/health || exit 1"]
      interval: 10s
      timeout: 3s
      retries: 5
      start_period: 20s
`;
    }

    function refresh() {
      document.getElementById("preview").textContent = compose();
    }

    document.querySelectorAll("input").forEach((input) => input.addEventListener("input", refresh));
    document.getElementById("download").addEventListener("click", () => {
      const blob = new Blob([compose()], { type: "text/yaml" });
      const url = URL.createObjectURL(blob);
      const link = document.createElement("a");
      link.href = url;
      link.download = "docker-compose.yml";
      link.click();
      URL.revokeObjectURL(url);
    });
    refresh();
  </script>
</body>
</html>
```

- [ ] **Step 2: Commit**

Run:

```bash
git add compose-system/compose-generator.html
git commit -m "feat: add offline compose generator"
```

---

### Task 6: Documentation

**Files:**
- Create: `docs/usage.md`
- Create: `docs/article-notes.md`
- Modify: `README.md`

- [ ] **Step 1: Create usage documentation**

Create `docs/usage.md`:

```markdown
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
```

- [ ] **Step 2: Create article notes**

Create `docs/article-notes.md`:

```markdown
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
```

- [ ] **Step 3: Update README with docs links**

Add this section to `README.md` after Quick Start:

```markdown
## Documentation

- [Usage](docs/usage.md)
- [Article Notes](docs/article-notes.md)
```

- [ ] **Step 4: Commit**

Run:

```bash
git add README.md docs/usage.md docs/article-notes.md
git commit -m "docs: add demo usage and article notes"
```

---

### Task 7: End-to-End Verification

**Files:**
- No new files expected.
- Generated: `release/mini-cicd-mvp-v0.1.0-<timestamp>/`

- [ ] **Step 1: Run unit tests**

Run:

```bash
mvn -f app/pom.xml test
```

Expected: `BUILD SUCCESS`.

- [ ] **Step 2: Run the build script**

Run:

```bat
scripts\build.cmd -Modules app -Version v0.1.0
```

Expected:

- Maven build succeeds.
- Docker build succeeds.
- `release/mini-cicd-mvp-v0.1.0-<timestamp>/images-v0.1.0-<timestamp>.tar` exists.
- `release/mini-cicd-mvp-v0.1.0-<timestamp>/release-manifest.json` exists.

- [ ] **Step 3: Verify local compose startup**

Run:

```bash
cd compose-system
docker compose up -d
curl http://localhost:8080/health
curl http://localhost:8080/version
docker compose down
cd ..
```

Expected:

- `/health` returns JSON containing `"status":"UP"`.
- `/version` returns JSON containing `"name":"mini-cicd-mvp"` and `"version":"v0.1.0"`.

- [ ] **Step 4: Verify release package startup**

Run from the generated release directory:

```bash
sh update.sh
curl http://localhost:8080/health
curl http://localhost:8080/version
docker compose -f docker-compose.yml down
```

Expected:

- `update.sh` prints `loading image: images-v0.1.0-<timestamp>.tar`.
- Compose starts the `mini-cicd-mvp` container.
- Health and version endpoints work.

- [ ] **Step 5: Inspect manifest**

Open the generated `release-manifest.json`.

Expected fields:

```json
{
  "name": "mini-cicd-mvp",
  "version": "v0.1.0",
  "source": {
    "gitCommit": "<commit-or-local-demo>",
    "gitBranch": "<branch-or-main>"
  },
  "checks": [
    "GET http://localhost:8080/health",
    "GET http://localhost:8080/version"
  ]
}
```

- [ ] **Step 6: Commit final verification notes if README changes were needed**

If verification revealed README command changes, update docs and run:

```bash
git add README.md docs/usage.md docs/article-notes.md
git commit -m "docs: align verification commands"
```

If no docs changed, do not create an empty commit.

---

## Self-Review

- Spec coverage: The plan covers Spring Boot APIs, environment overrides, Maven build, Docker image build, timestamp and release tags, offline tar export, release directory, `release-manifest.json`, compose startup, `update.sh`, README, usage docs, and article notes.
- Production script alignment: The release `update.sh` follows the production pattern of loading every `*.tar` and `*.tar.gz` in the current directory before starting compose.
- Scope check: GitHub Actions, registry push, rollback, approval, and gray release remain out of scope.
- Ambiguity resolved: Compose uses `mini-cicd-mvp-release:<version>` as the stable startup image, while the timestamp image remains available for traceability in the manifest and saved image bundle.
