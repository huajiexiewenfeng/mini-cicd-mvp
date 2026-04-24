# GitHub Demo 设计：mini-cicd-mvp

## 1. 目标

`mini-cicd-mvp` 是一个用于公开演示的最小 CI/CD MVP 工程。它不追求替代 Jenkins、GitLab CI、Drone 等流水线平台，而是演示一个后端项目如何先把交付闭环收进工程内部：

```text
源码 -> 构建产物 -> Docker 镜像 -> 离线镜像包 -> docker-compose 编排 -> 本地/服务器启动
```

这个 demo 的核心价值是让一线开发者可以 clone 仓库后，在本机复现完整流程，并理解真实项目中“项目内置式 CI/CD”的最小组成部分。

## 2. 非目标

- 不实现云端自动触发流水线。
- 不接入远程镜像仓库。
- 不实现审批、灰度、回滚、制品扫描等完整发布平台能力。
- 不复刻真实业务工程的多模块复杂度。
- 不在公开仓库中放置任何真实 IP、密码、AccessKey 或客户环境配置。

## 3. 技术栈

推荐使用：

- Java 17
- Spring Boot
- Maven
- Docker
- Docker Compose
- PowerShell 脚本，优先照顾 Windows 开发环境
- 可选 Bash 脚本，用于 Linux/macOS 用户补齐体验

选择 Spring Boot + Maven 的原因是它和真实工程的构建模型一致，读者也容易迁移到普通 Java 后端项目。

## 4. 项目结构

建议仓库结构：

```text
mini-cicd-mvp/
  app/
    pom.xml
    src/main/java/...
    src/main/resources/application.yml
  docker/
    app/
      Dockerfile
  scripts/
    build.ps1
    build.cmd
    modules.json
  compose-system/
    docker-compose.yml
    compose-generator.html
  release/
    .gitkeep
  docs/
    usage.md
    article-notes.md
  README.md
```

其中：

- `app/`：最小 Spring Boot 服务。
- `docker/app/`：Docker 构建上下文。
- `scripts/`：构建和打包入口。
- `compose-system/`：部署编排文件和可选的离线 compose 生成器。
- `release/`：本地生成的发布包目录，不提交具体发布产物。
- `docs/`：使用说明和文章素材。

## 5. Demo 服务设计

服务只保留最小 API：

- `GET /health`：返回服务健康状态。
- `GET /version`：返回应用名、版本号、构建时间或镜像版本。
- `GET /hello`：返回一段简单文本，方便验证服务可访问。

应用配置通过环境变量覆盖：

- `SERVER_PORT`
- `APP_NAME`
- `APP_VERSION`

这样 compose 文件可以直观看到环境变量如何影响容器运行。

## 6. 构建脚本设计

`scripts/build.ps1` 是主脚本，`scripts/build.cmd` 是 Windows 友好的入口。

推荐命令：

```bat
scripts\build.cmd -Modules app -Version v0.1.0
```

参数：

- `-Modules`：模块名，MVP 阶段只支持 `app`，但保留模块化设计。
- `-Version`：镜像 tag，例如 `v0.1.0`。
- `-SkipMaven`：跳过 Maven 构建，复用已有 jar。
- `-ImageNameMode`：支持 `timestamp` 和 `release`。
- `-Platform`：默认 `linux/amd64`。

脚本流程：

1. 读取 `scripts/modules.json`。
2. 校验模块名和版本号。
3. 执行 Maven package。
4. 将 jar 复制到 Docker 构建上下文。
5. 执行 `docker build`。
6. 将成功镜像统一 `docker save` 为 tar 包。
7. 生成发布包目录。
8. 生成 `release-manifest.json`。
9. 输出镜像名、tar 包路径、发布包路径和下一步部署命令。

## 7. 模块配置设计

`scripts/modules.json` 示例：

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

虽然 demo 只有一个模块，但保留配置化模块表，目的是让读者看到它如何演进到多服务项目。

## 8. 镜像与离线包规则

镜像命名：

- 默认：`mini-cicd-mvp-<yyyyMMdd-HHmmss>:<version>`
- 兼容发布名：`mini-cicd-mvp-release:<version>`

离线包命名：

```text
docker/images-<version>-<yyyyMMdd-HHmmss>.tar
```

发布包目录命名：

```text
release/mini-cicd-mvp-<version>-<yyyyMMdd-HHmmss>/
```

发布包结构：

```text
mini-cicd-mvp-v0.1.0-20260424-153000/
  docker-compose.yml
  images-v0.1.0-20260424-153000.tar
  update.sh
  release-manifest.json
  README-deploy.md
```

离线部署命令：

```bash
docker load -i images-v0.1.0-20260424-153000.tar
docker compose up -d
```

## 9. 发布清单设计

`release-manifest.json` 是发布包的说明书，用于解决“这个包是谁构建的、包含哪些镜像、应该怎么验收”的问题。

示例：

```json
{
  "name": "mini-cicd-mvp",
  "version": "v0.1.0",
  "buildTime": "2026-04-24 15:30:00",
  "source": {
    "gitCommit": "local-demo",
    "gitBranch": "main"
  },
  "images": [
    {
      "module": "app",
      "image": "mini-cicd-mvp-20260424-153000:v0.1.0"
    }
  ],
  "artifacts": [
    "docker-compose.yml",
    "images-v0.1.0-20260424-153000.tar",
    "update.sh",
    "README-deploy.md"
  ],
  "checks": [
    "GET http://localhost:8080/health",
    "GET http://localhost:8080/version"
  ]
}
```

## 10. Compose 编排设计

`compose-system/docker-compose.yml` 只编排一个应用容器：

- 映射端口：`8080:8080`
- 使用本地镜像：`pull_policy: never`
- 设置基础环境变量。
- 配置 `restart: always`。
- 配置健康检查访问 `/health`。

`compose-generator.html` 是可选项。若实现，目标是离线打开页面后填写镜像名、端口、应用名，再下载 `docker-compose.yml`。它用于演示“编排配置生成”这个思想，不承载复杂业务规则。

## 11. 部署脚本设计

`update.sh` 是发布包内的部署入口，职责保持克制：

1. 检查 Docker 是否可用。
2. 检查 `docker-compose.yml` 和镜像 tar 包是否存在。
3. 执行 `docker load`。
4. 执行 `docker compose up -d`。
5. 输出健康检查地址。

MVP 阶段不自动删除旧容器、不自动清理旧镜像、不自动回滚，避免示例脚本在读者机器上产生破坏性副作用。

## 12. 使用路径

读者应能按下面路径完成验证：

```bash
git clone <repo>
cd mini-cicd-mvp
scripts\build.cmd -Modules app -Version v0.1.0
cd compose-system
docker compose up -d
curl http://localhost:8080/health
curl http://localhost:8080/version
```

如果读者要模拟离线服务器：

```bash
cd release/mini-cicd-mvp-v0.1.0-<timestamp>
sh update.sh
```

## 13. 验收标准

- 全新 clone 后，按 README 命令可以完成 Maven 构建。
- 构建脚本可以生成 Docker 镜像。
- 构建脚本可以导出镜像 tar 包。
- 构建脚本可以生成发布包目录。
- 发布包包含 `docker-compose.yml`、镜像 tar、`update.sh`、`release-manifest.json` 和 `README-deploy.md`。
- `release-manifest.json` 能准确列出版本、构建时间、镜像列表和验收地址。
- `docker-compose.yml` 可以启动服务。
- `/health` 返回成功状态。
- README 能解释这个 demo 哪些部分对应 CI，哪些部分对应 CD。
- 仓库中没有真实业务配置、密钥、客户地址或私有镜像地址。

## 14. 后续演进

demo 完成 MVP 后，可以在文章或后续版本中说明演进方向：

- 增加 GitHub Actions，让脚本进入远程流水线。
- 增加镜像仓库 push。
- 增加多模块服务。
- 增加测试和质量门禁。
- 增加部署前备份和失败回滚脚本。
