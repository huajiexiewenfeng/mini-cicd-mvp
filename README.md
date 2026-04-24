<div align="center">

# mini-cicd-mvp

**A minimal CI/CD delivery-loop demo for Java backend projects**

[![Java](https://img.shields.io/badge/Java-17%2B-orange.svg)](https://adoptium.net)
[![Spring Boot](https://img.shields.io/badge/Spring%20Boot-3.3-green.svg)](https://spring.io/projects/spring-boot)
[![Docker](https://img.shields.io/badge/Docker-Compose-blue.svg)](https://docs.docker.com/compose/)

[English](#english) | [中文](#中文)

</div>

---

<a name="english"></a>

## English

### Why mini-cicd-mvp?

Many backend projects start with a scattered delivery process: run Maven, copy a jar, build a Docker image, edit compose files, upload artifacts, load images, and restart services by hand.

`mini-cicd-mvp` turns that process into a small, repeatable repository-level loop:

```text
source -> jar -> Docker image -> offline image bundle -> docker-compose -> local/server startup
```

It is not a replacement for Jenkins, GitLab CI, Drone, or cloud CI/CD platforms. It is a public demo showing the smallest useful shape of project-embedded CI/CD for local development, offline delivery, and private-network deployment scenarios.

### Current Scope

Included:

- Minimal Spring Boot service with `/health`, `/version`, and `/hello`
- Maven build entry point
- Docker image build with timestamp and stable release tags
- Offline image bundle exported as `images-<version>-<timestamp>.tar`
- Release package with `docker-compose.yml`, `update.sh`, `README-deploy.md`, and `release-manifest.json`
- Offline compose generator page
- Usage docs and article notes

Deferred:

- Cloud pipeline trigger
- Remote image registry push
- Release approval, gray release, rollback, audit, notification, and image scanning
- Real business configuration, customer IPs, secrets, or private image addresses

### Features

- One Windows-friendly build command: `scripts\build.cmd -Modules app -Version v0.1.0`
- Configurable module metadata in `scripts/modules.json`
- Stable runtime image tag: `mini-cicd-mvp-release:<version>`
- Traceable build image tag: `mini-cicd-mvp-<yyyyMMdd-HHmmss>:<version>`
- Release manifest recording version, build time, git source, images, artifacts, and verification checks
- Release `update.sh` that loads every `*.tar` and `*.tar.gz` in the release directory before starting compose
- Static `docker-compose.yml` for direct local startup
- `compose-generator.html` for offline compose file generation

### Quick Start

**1. Prepare the environment**

Requirements:

- Java 17+
- Maven
- Docker
- Docker Compose

**2. Build the release package**

```bat
scripts\build.cmd -Modules app -Version v0.1.0
```

The script will:

1. Run Maven package for `app`
2. Copy the jar into `docker/app`
3. Build Docker images
4. Save the images into an offline tar bundle
5. Generate a release directory under `release/`

**3. Start from the local compose template**

```bash
cd compose-system
docker compose up -d
curl http://localhost:8080/health
curl http://localhost:8080/version
```

**4. Simulate offline deployment**

```bash
cd release/mini-cicd-mvp-v0.1.0-<timestamp>
sh update.sh
```

`update.sh` loads all `*.tar` and `*.tar.gz` files in the current directory, then runs:

```bash
docker compose -f docker-compose.yml up -d
```

### Project Structure

```text
mini-cicd-mvp/
  app/                 Spring Boot demo service
  docker/app/          Docker build context
  scripts/             Build and release packaging scripts
  compose-system/      Compose template and offline generator
  release/             Generated release packages, ignored by git
  docs/                Usage docs, article notes, design docs
```

### Release Package

A generated package looks like this:

```text
release/mini-cicd-mvp-v0.1.0-20260424-162812/
  docker-compose.yml
  images-v0.1.0-20260424-162812.tar
  update.sh
  README-deploy.md
  release-manifest.json
```

`release-manifest.json` answers three practical delivery questions:

- Which version is this package?
- Which images and artifacts does it contain?
- How should it be verified after startup?

### CI/CD Mapping

| Area | Demo Implementation |
|------|---------------------|
| CI | Maven package, jar artifact, Docker image build |
| CD | Offline tar bundle, compose file, deploy script, startup verification |
| Traceability | Timestamp tag, release tag, `release-manifest.json` |
| Local reproducibility | One build command plus compose startup |

### Documentation

- [Usage](docs/usage.md)
- [Article Notes](docs/article-notes.md)
- [GitHub Demo Design](docs/mini-cicd-github-demo-design.md)
- [Article Design](docs/mini-cicd-article-design.md)

### Notes

- The demo defaults to Windows-friendly PowerShell scripts because the target workflow starts from a Windows development environment.
- The generated `update.sh` is intentionally conservative: it does not remove old containers, clean old images, or perform rollback.
- The compose file uses `pull_policy: never` to make local/offline image usage explicit.
- If your machine does not have Git Bash or another usable Bash runtime, you can manually run the same steps: `docker load -i <tar>` followed by `docker compose -f docker-compose.yml up -d`.

---

<a name="中文"></a>

## 中文

### 为什么做 mini-cicd-mvp？

很多后端项目一开始的交付流程是散落的：手动执行 Maven、复制 jar、构建 Docker 镜像、修改 compose 文件、上传制品、加载镜像，再重启服务。

`mini-cicd-mvp` 把这些动作收敛成一个项目内置的最小可复现闭环：

```text
源码 -> jar -> Docker 镜像 -> 离线镜像包 -> docker-compose -> 本地/服务器启动
```

它不是 Jenkins、GitLab CI、Drone 或云厂商 CI/CD 平台的替代品，而是一个公开 demo，用来展示本地开发、离线交付、内网部署场景下，“项目内置式 CI/CD”最小但有用的形态。

### 当前范围

已包含：

- 最小 Spring Boot 服务，提供 `/health`、`/version`、`/hello`
- Maven 构建入口
- Docker 镜像构建，同时生成时间戳 tag 和稳定 release tag
- 导出离线镜像包 `images-<version>-<timestamp>.tar`
- 发布包包含 `docker-compose.yml`、`update.sh`、`README-deploy.md`、`release-manifest.json`
- 离线 compose 生成器页面
- 使用说明和文章笔记

暂缓：

- 云端流水线触发
- 远程镜像仓库 push
- 发布审批、灰度、回滚、审计、通知、镜像扫描
- 真实业务配置、客户 IP、密钥或私有镜像地址

### 核心能力

- 一个 Windows 友好的构建命令：`scripts\build.cmd -Modules app -Version v0.1.0`
- 通过 `scripts/modules.json` 描述模块元数据
- 稳定运行镜像 tag：`mini-cicd-mvp-release:<version>`
- 可追踪构建镜像 tag：`mini-cicd-mvp-<yyyyMMdd-HHmmss>:<version>`
- 发布清单记录版本、构建时间、git 来源、镜像、制品和验收入口
- 发布包中的 `update.sh` 会先加载当前目录下所有 `*.tar` 和 `*.tar.gz`，再启动 compose
- 静态 `docker-compose.yml` 支持本地直接启动
- `compose-generator.html` 支持离线生成 compose 文件

### 快速开始

**1. 准备环境**

环境要求：

- Java 17+
- Maven
- Docker
- Docker Compose

**2. 构建发布包**

```bat
scripts\build.cmd -Modules app -Version v0.1.0
```

脚本会完成：

1. 对 `app` 执行 Maven package
2. 将 jar 复制到 `docker/app`
3. 构建 Docker 镜像
4. 将镜像保存为离线 tar 包
5. 在 `release/` 下生成发布目录

**3. 使用本地 compose 模板启动**

```bash
cd compose-system
docker compose up -d
curl http://localhost:8080/health
curl http://localhost:8080/version
```

**4. 模拟离线部署**

```bash
cd release/mini-cicd-mvp-v0.1.0-<timestamp>
sh update.sh
```

`update.sh` 会加载当前目录下所有 `*.tar` 和 `*.tar.gz` 文件，然后执行：

```bash
docker compose -f docker-compose.yml up -d
```

### 项目结构

```text
mini-cicd-mvp/
  app/                 Spring Boot demo 服务
  docker/app/          Docker 构建上下文
  scripts/             构建和发布打包脚本
  compose-system/      Compose 模板和离线生成器
  release/             生成的发布包目录，默认不提交
  docs/                使用说明、文章笔记和设计文档
```

### 发布包结构

生成后的发布包类似：

```text
release/mini-cicd-mvp-v0.1.0-20260424-162812/
  docker-compose.yml
  images-v0.1.0-20260424-162812.tar
  update.sh
  README-deploy.md
  release-manifest.json
```

`release-manifest.json` 解决三个实际交付问题：

- 这个包是什么版本？
- 这个包里有哪些镜像和制品？
- 启动后应该如何验收？

### CI/CD 对应关系

| 范围 | Demo 中的实现 |
|------|---------------|
| CI | Maven package、jar 制品、Docker 镜像构建 |
| CD | 离线 tar 包、compose 文件、部署脚本、启动验证 |
| 可追踪 | 时间戳 tag、release tag、`release-manifest.json` |
| 本地可复现 | 一个构建命令加 compose 启动 |

### 文档

- [使用说明](docs/usage.md)
- [文章笔记](docs/article-notes.md)
- [GitHub Demo 设计](docs/mini-cicd-github-demo-design.md)
- [文章设计](docs/mini-cicd-article-design.md)

### 说明

- demo 默认优先照顾 Windows 开发环境，因此主构建入口使用 PowerShell。
- 生成的 `update.sh` 保持克制：不自动删除旧容器、不清理旧镜像、不执行回滚。
- compose 文件使用 `pull_policy: never`，明确表达本地/离线镜像使用方式。
- 如果机器没有 Git Bash 或其他可用 Bash 环境，可以手动执行等价步骤：`docker load -i <tar>`，然后 `docker compose -f docker-compose.yml up -d`。

<div align="center">

If this demo helps you, please consider giving it a ⭐ Star!

如果这个 demo 对你有帮助，欢迎 ⭐ Star！

</div>
