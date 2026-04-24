# Usage / 使用说明

[English](#english) | [中文](#中文)

---

<a name="english"></a>

## English

### Requirements

- Java 17+
- Maven
- Docker
- Docker Compose

### Build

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

### Local Compose Startup

```bash
cd compose-system
docker compose up -d
curl http://localhost:8080/health
curl http://localhost:8080/version
```

Expected responses:

```json
{"status":"UP"}
```

```json
{
  "name": "mini-cicd-mvp",
  "version": "v0.1.0",
  "time": "<server-time>"
}
```

Stop the local stack:

```bash
docker compose down
```

### Offline Package Startup

```bash
cd release/mini-cicd-mvp-v0.1.0-<timestamp>
sh update.sh
```

`update.sh` loads every `*.tar` and `*.tar.gz` file in the release directory before starting Docker Compose. This mirrors a production-friendly pattern where a package may contain one or more image bundles.

If Bash is unavailable on Windows, run the equivalent commands manually:

```bash
docker load -i images-v0.1.0-<timestamp>.tar
docker compose -f docker-compose.yml up -d
curl http://localhost:8080/health
curl http://localhost:8080/version
```

Stop the release stack:

```bash
docker compose -f docker-compose.yml down
```

### Generated Release Files

```text
release/mini-cicd-mvp-v0.1.0-<timestamp>/
  docker-compose.yml
  images-v0.1.0-<timestamp>.tar
  update.sh
  README-deploy.md
  release-manifest.json
```

---

<a name="中文"></a>

## 中文

### 环境要求

- Java 17+
- Maven
- Docker
- Docker Compose

### 构建

```bat
scripts\build.cmd -Modules app -Version v0.1.0
```

脚本会完成：

1. 构建 Maven jar。
2. 将 jar 复制到 Docker 构建上下文。
3. 构建两个镜像 tag：
   - `mini-cicd-mvp-<timestamp>:v0.1.0`
   - `mini-cicd-mvp-release:v0.1.0`
4. 将镜像保存成离线 tar 包。
5. 生成发布目录，目录中包含 compose、部署脚本、发布清单和部署说明。

### 本地 Compose 启动

```bash
cd compose-system
docker compose up -d
curl http://localhost:8080/health
curl http://localhost:8080/version
```

预期响应：

```json
{"status":"UP"}
```

```json
{
  "name": "mini-cicd-mvp",
  "version": "v0.1.0",
  "time": "<server-time>"
}
```

停止本地服务：

```bash
docker compose down
```

### 离线发布包启动

```bash
cd release/mini-cicd-mvp-v0.1.0-<timestamp>
sh update.sh
```

`update.sh` 会在启动 Docker Compose 之前，加载发布目录中的所有 `*.tar` 和 `*.tar.gz` 文件。这和生产中常见的交付方式一致：一个发布包里可以包含一个或多个镜像包。

如果 Windows 机器上没有可用的 Bash，可以手动执行等价命令：

```bash
docker load -i images-v0.1.0-<timestamp>.tar
docker compose -f docker-compose.yml up -d
curl http://localhost:8080/health
curl http://localhost:8080/version
```

停止发布包服务：

```bash
docker compose -f docker-compose.yml down
```

### 生成的发布文件

```text
release/mini-cicd-mvp-v0.1.0-<timestamp>/
  docker-compose.yml
  images-v0.1.0-<timestamp>.tar
  update.sh
  README-deploy.md
  release-manifest.json
```
