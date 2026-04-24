# Mini CI/CD GitHub Demo 实施计划

> **给执行代理的要求：** 必须使用 `superpowers:subagent-driven-development`（推荐）或 `superpowers:executing-plans`，按任务逐步实现本计划。步骤使用 checkbox（`- [ ]`）语法跟踪。

**目标：** 构建一个公开演示用的 `mini-cicd-mvp`，展示从源码到 Maven 制品、Docker 镜像、离线镜像包、Compose 启动和发布包的最小后端交付闭环。

**架构：** 仓库包含一个最小 Spring Boot 应用、Docker 构建上下文、PowerShell 构建流水线、静态 Compose 模板和生成式发布包。构建脚本始终生成一个可追踪的时间戳镜像 tag 和一个稳定的 release 镜像 tag；发布包里的 `update.sh` 会先加载当前发布目录下所有 `*.tar` 和 `*.tar.gz`，再启动 Compose。

**技术栈：** Java 17、Spring Boot、Maven、Docker、Docker Compose、PowerShell、Bash、Markdown。

---

## 文件结构

- 创建 `app/pom.xml`：Demo 服务的 Maven 项目定义。
- 创建 `app/src/main/java/com/example/minicicd/MiniCicdApplication.java`：Spring Boot 启动入口。
- 创建 `app/src/main/java/com/example/minicicd/api/DemoController.java`：`/health`、`/version` 和 `/hello` 接口。
- 创建 `app/src/main/java/com/example/minicicd/config/AppProperties.java`：由环境变量覆盖的应用元数据。
- 创建 `app/src/main/resources/application.yml`：默认端口、应用名和版本号。
- 创建 `app/src/test/java/com/example/minicicd/api/DemoControllerTest.java`：接口测试。
- 创建 `docker/app/Dockerfile`：运行生成 jar 的镜像定义。
- 创建 `scripts/modules.json`：构建脚本使用的模块元数据。
- 创建 `scripts/build.ps1`：主构建、镜像、tar 和发布包脚本。
- 创建 `scripts/build.cmd`：Windows 友好的 `build.ps1` 包装入口。
- 创建 `compose-system/docker-compose.yml`：使用稳定 release tag 的静态 Compose 模板。
- 创建 `compose-system/compose-generator.html`：可选的离线 Compose 生成器。
- 创建 `release/.gitkeep`：保留 release 目录，后续可忽略生成的发布包。
- 创建 `docs/usage.md`：面向用户的使用路径。
- 创建 `docs/article-notes.md`：把 demo 行为和文章观点对应起来的笔记。
- 创建 `README.md`：项目概览和快速开始。
- 修改 `.gitignore`：忽略构建产物、Docker 上下文 jar 和发布包输出。

---

### 任务 1：仓库基础结构

**文件：**
- 创建：`.gitignore`
- 创建：`release/.gitkeep`
- 创建：`README.md`

- [ ] **步骤 1：创建忽略规则**

创建 `.gitignore`：

```gitignore
app/target/
docker/app/*.jar
release/*
!release/.gitkeep
*.log
```

- [ ] **步骤 2：创建 release 占位文件**

创建空文件 `release/.gitkeep`。

- [ ] **步骤 3：创建初始 README**

创建 `README.md`：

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

- [ ] **步骤 4：提交**

运行：

```bash
git add .gitignore release/.gitkeep README.md
git commit -m "chore: initialize demo repository baseline"
```

预期：提交成功。如果当前目录还不是 git 仓库，先执行 `git init`，再重新执行提交命令。

---

### 任务 2：最小 Spring Boot 服务

**文件：**
- 创建：`app/pom.xml`
- 创建：`app/src/main/java/com/example/minicicd/MiniCicdApplication.java`
- 创建：`app/src/main/java/com/example/minicicd/config/AppProperties.java`
- 创建：`app/src/main/java/com/example/minicicd/api/DemoController.java`
- 创建：`app/src/main/resources/application.yml`
- 创建：`app/src/test/java/com/example/minicicd/api/DemoControllerTest.java`

- [ ] **步骤 1：创建 Maven 项目**

创建 `app/pom.xml`：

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

- [ ] **步骤 2：创建应用启动入口**

创建 `app/src/main/java/com/example/minicicd/MiniCicdApplication.java`：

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

- [ ] **步骤 3：创建应用元数据配置**

创建 `app/src/main/java/com/example/minicicd/config/AppProperties.java`：

```java
package com.example.minicicd.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "app")
public record AppProperties(String name, String version) {
}
```

- [ ] **步骤 4：启用配置并创建接口**

创建 `app/src/main/java/com/example/minicicd/api/DemoController.java`：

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

- [ ] **步骤 5：创建默认配置**

创建 `app/src/main/resources/application.yml`：

```yaml
server:
  port: ${SERVER_PORT:8080}

app:
  name: ${APP_NAME:mini-cicd-mvp}
  version: ${APP_VERSION:local}
```

- [ ] **步骤 6：编写接口测试**

创建 `app/src/test/java/com/example/minicicd/api/DemoControllerTest.java`：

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

- [ ] **步骤 7：运行测试**

运行：

```bash
mvn -f app/pom.xml test
```

预期：Maven 输出 `BUILD SUCCESS`。

- [ ] **步骤 8：提交**

运行：

```bash
git add app
git commit -m "feat: add minimal Spring Boot demo service"
```

---

### 任务 3：Docker 运行时和 Compose 模板

**文件：**
- 创建：`docker/app/Dockerfile`
- 创建：`compose-system/docker-compose.yml`

- [ ] **步骤 1：创建 Dockerfile**

创建 `docker/app/Dockerfile`：

```dockerfile
FROM eclipse-temurin:17-jre

WORKDIR /app
COPY mini-cicd-mvp.jar /app/mini-cicd-mvp.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/mini-cicd-mvp.jar"]
```

- [ ] **步骤 2：创建 Compose 模板**

创建 `compose-system/docker-compose.yml`：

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

- [ ] **步骤 3：提交**

运行：

```bash
git add docker/app/Dockerfile compose-system/docker-compose.yml
git commit -m "feat: add Docker runtime and compose template"
```

---

### 任务 4：构建脚本和模块元数据

**文件：**
- 创建：`scripts/modules.json`
- 创建：`scripts/build.ps1`
- 创建：`scripts/build.cmd`

- [ ] **步骤 1：创建模块元数据**

创建 `scripts/modules.json`：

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

- [ ] **步骤 2：创建 PowerShell 构建脚本**

创建 `scripts/build.ps1`：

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

- [ ] **步骤 3：创建 Windows 包装脚本**

创建 `scripts/build.cmd`：

```bat
@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build.ps1" %*
```

- [ ] **步骤 4：运行语法检查**

运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -Command "$null = [scriptblock]::Create((Get-Content scripts/build.ps1 -Raw)); Write-Host 'PowerShell syntax OK'"
```

预期：输出 `PowerShell syntax OK`。

- [ ] **步骤 5：提交**

运行：

```bash
git add scripts
git commit -m "feat: add local build and release packaging script"
```

---

### 任务 5：离线 Compose 生成器

**文件：**
- 创建：`compose-system/compose-generator.html`

- [ ] **步骤 1：创建离线生成器**

创建 `compose-system/compose-generator.html`：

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

- [ ] **步骤 2：提交**

运行：

```bash
git add compose-system/compose-generator.html
git commit -m "feat: add offline compose generator"
```

---

### 任务 6：文档

**文件：**
- 创建：`docs/usage.md`
- 创建：`docs/article-notes.md`
- 修改：`README.md`

- [ ] **步骤 1：创建使用文档**

创建 `docs/usage.md`：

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

- [ ] **步骤 2：创建文章笔记**

创建 `docs/article-notes.md`：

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

- [ ] **步骤 3：在 README 中增加文档链接**

在 `README.md` 的 Quick Start 后增加：

```markdown
## Documentation

- [Usage](docs/usage.md)
- [Article Notes](docs/article-notes.md)
```

- [ ] **步骤 4：提交**

运行：

```bash
git add README.md docs/usage.md docs/article-notes.md
git commit -m "docs: add demo usage and article notes"
```

---

### 任务 7：端到端验证

**文件：**
- 不需要新增文件。
- 会生成：`release/mini-cicd-mvp-v0.1.0-<timestamp>/`

- [ ] **步骤 1：运行单元测试**

运行：

```bash
mvn -f app/pom.xml test
```

预期：输出 `BUILD SUCCESS`。

- [ ] **步骤 2：运行构建脚本**

运行：

```bat
scripts\build.cmd -Modules app -Version v0.1.0
```

预期：

- Maven 构建成功。
- Docker 构建成功。
- `release/mini-cicd-mvp-v0.1.0-<timestamp>/images-v0.1.0-<timestamp>.tar` 存在。
- `release/mini-cicd-mvp-v0.1.0-<timestamp>/release-manifest.json` 存在。

- [ ] **步骤 3：验证本地 Compose 启动**

运行：

```bash
cd compose-system
docker compose up -d
curl http://localhost:8080/health
curl http://localhost:8080/version
docker compose down
cd ..
```

预期：

- `/health` 返回包含 `"status":"UP"` 的 JSON。
- `/version` 返回包含 `"name":"mini-cicd-mvp"` 和 `"version":"v0.1.0"` 的 JSON。

- [ ] **步骤 4：验证发布包启动**

在生成的发布目录中运行：

```bash
sh update.sh
curl http://localhost:8080/health
curl http://localhost:8080/version
docker compose -f docker-compose.yml down
```

预期：

- `update.sh` 输出 `loading image: images-v0.1.0-<timestamp>.tar`。
- Compose 启动 `mini-cicd-mvp` 容器。
- 健康检查和版本接口可访问。

- [ ] **步骤 5：检查 manifest**

打开生成的 `release-manifest.json`。

预期字段：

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

- [ ] **步骤 6：如果 README 因验证结果需要调整，则提交最终文档**

如果验证发现 README 命令需要调整，更新文档后运行：

```bash
git add README.md docs/usage.md docs/article-notes.md
git commit -m "docs: align verification commands"
```

如果文档没有变化，不创建空提交。

---

## 自检

- 设计覆盖：计划覆盖 Spring Boot API、环境变量覆盖、Maven 构建、Docker 镜像构建、时间戳和 release tag、离线 tar 导出、发布目录、`release-manifest.json`、Compose 启动、`update.sh`、README、使用文档和文章笔记。
- 生产脚本对齐：发布包中的 `update.sh` 遵循生产脚本模式，默认加载当前目录下所有 `*.tar` 和 `*.tar.gz`，再启动 Compose。
- 范围检查：GitHub Actions、镜像仓库 push、回滚、审批和灰度发布仍然不在本次范围内。
- 歧义处理：Compose 使用 `mini-cicd-mvp-release:<version>` 作为稳定启动镜像，时间戳镜像则用于 manifest 追踪，并一起保存进镜像包。
