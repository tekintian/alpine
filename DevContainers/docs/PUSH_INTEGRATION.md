# DevContainers 通用推送集成说明

## 🎯 集成概述

DevContainers 的两个构建脚本已成功集成项目的**通用推送库** (`scripts/push-lib.sh`)。

---

## ✅ 集成的脚本

### 1. `build.sh` - 标准构建脚本

**特点**：
- 使用配置文件定义版本和开关
- 适合固定配置的重复构建
- 默认配置：Alpine 3.20 + Python 3 + Node.js + Go

**使用方式**：
```bash
# 编辑 build.sh 中的配置
ALPINE_VERSION="3.20"
INSTALL_PYTHON="y"
INSTALL_NODE="y"
# ...

# 执行构建
./build.sh
```

### 2. `build-optimized.sh` - 预设构建脚本

**特点**：
- 支持命令行预设参数
- 快速切换不同配置
- 4种预设：modern/legacy/minimal/full

**使用方式**：
```bash
# 现代开发环境（推荐）
./build-optimized.sh --preset modern

# 兼容旧项目
./build-optimized.sh --preset legacy

# 最小化环境
./build-optimized.sh --preset minimal

# 全功能环境
./build-optimized.sh --preset full
```

---

## 🔧 集成内容

### 1. 引入通用推送库

两个脚本都在开头引入了推送库：

```bash
# 引入通用推送库
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/scripts/push-lib.sh"
```

### 2. 使用 smart_push 函数

**优化前**（手动推送）：
```bash
# 手动推送到三个仓库（~20行代码）
docker push "${IMAGE_GHCR}:${IMAGE_VERSION}"
docker push "${IMAGE_GHCR}:${IMAGE_LATEST_TAG}"
docker push "${IMAGE_ALIYUN}:${IMAGE_VERSION}"
docker push "${IMAGE_ALIYUN}:${IMAGE_LATEST_TAG}"
docker push "${IMAGE_DOCKERHUB}:${IMAGE_VERSION}"
docker push "${IMAGE_DOCKERHUB}:${IMAGE_LATEST_TAG}"

# 手动清理本地镜像（~6行代码）
docker rmi -f "${IMAGE_ALIYUN}:${IMAGE_VERSION}" || true
docker rmi -f "${IMAGE_ALIYUN}:${IMAGE_LATEST_TAG}" || true
docker rmi -f "${IMAGE_DOCKERHUB}:${IMAGE_VERSION}" || true
docker rmi -f "${IMAGE_DOCKERHUB}:${IMAGE_LATEST_TAG}" || true
```

**优化后**（使用通用推送库）：
```bash
# 一行代码完成智能推送
smart_push "${IMAGE_NAME}" "${IMAGE_VERSION}" "false"
```

**代码减少**：从 ~26 行减少到 1 行（-96%）

---

## 🚀 优势

### 1. 环境自动检测

| 环境 | 推送目标 | 说明 |
|------|---------|------|
| **GitHub Codespaces/Actions** | Docker Hub + GHCR + 阿里云 | 全部推送 |
| **本地开发** | GHCR + 阿里云 | 跳过 Docker Hub |

**好处**：
- ✅ 避免在本地暴露 Docker Hub 凭证
- ✅ GitHub 环境自动推送到所有仓库
- ✅ 无需手动配置环境变量

### 2. 统一的推送逻辑

所有项目使用相同的推送函数，确保行为一致：
- NFS Server
- MariaDB
- SSH
- **DevContainers** ← 新集成
- 其他项目...

### 3. 自动标签管理

`smart_push` 函数内部处理：
- 自动打标签
- 自动推送
- 自动清理临时标签
- 错误处理和重试

### 4. 简化的维护

**优化前**：
- 每个脚本独立维护推送逻辑
- 修改需要更新所有脚本
- 容易出错和不一致

**优化后**：
- 统一的推送库
- 修改一处，全局生效
- 代码复用，易于维护

---

## 📋 配置说明

### 镜像命名规范

```bash
# 镜像名称（不含仓库前缀）
IMAGE_NAME="alpine-dev"

# 版本标签（根据配置生成）
# modern: dev-modern-node-py-go
# legacy: dev-legacy-node-py-py2
# minimal: dev-minimal
# full: dev-full-node-py-py2-go-rust-csharp
IMAGE_VERSION="${TAG_PARTS}"
```

### 不使用 latest 标签

**原因**：
- DevContainer 的每个配置都是独立的
- `modern`、`legacy`、`minimal`、`full` 已经足够描述
- 避免混淆哪个配置是 "latest"

**实现**：
```bash
# 第三个参数设为 "false"，不推送 latest 标签
smart_push "${IMAGE_NAME}" "${IMAGE_VERSION}" "false"
```

---

## 💡 使用示例

### 示例 1：本地开发

```bash
cd DevContainers

# 构建 modern 配置
./build-optimized.sh --preset modern

# 输出：
# =========================================
#   本地环境 - 推送到 GHCR + 阿里云
#   ⚠️  跳过 Docker Hub
# =========================================
#
# 📦 GitHub GHCR:
#    📤 Pushing ghcr.io/tekintian/alpine:dev-modern-node-py-go...
#    ✅ Pushed
#
# 📦 阿里云:
#    📤 Pushing registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:dev-modern-node-py-go...
#    ✅ Pushed
#
# ✅ Push complete for alpine-dev:dev-modern-node-py-go
```

### 示例 2：GitHub Actions

在 GitHub Actions 环境中运行时：

```yaml
# .github/workflows/build-devcontainer.yml
name: Build DevContainer

on:
  push:
    branches: [main]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Login to Docker Hub
        uses: docker/login-action@v2
        with:
          username: ${{ secrets.DOCKER_USERNAME }}
          password: ${{ secrets.DOCKER_PASSWORD }}
      
      - name: Login to GHCR
        uses: docker/login-action@v2
        with:
          registry: ghcr.io
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}
      
      - name: Login to Aliyun
        uses: docker/login-action@v2
        with:
          registry: registry.cn-hangzhou.aliyuncs.com
          username: ${{ secrets.ALIYUN_USERNAME }}
          password: ${{ secrets.ALIYUN_PASSWORD }}
      
      - name: Build and Push
        run: |
          cd DevContainers
          ./build-optimized.sh --preset modern
```

**输出**：
```
=========================================
  GitHub 环境 - 推送到所有仓库
=========================================

📦 Docker Hub:
   📤 Pushing docker.io/tekintian/alpine:dev-modern-node-py-go...
   ✅ Pushed

📦 GitHub GHCR:
   📤 Pushing ghcr.io/tekintian/alpine:dev-modern-node-py-go...
   ✅ Pushed

📦 阿里云:
   📤 Pushing registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:dev-modern-node-py-go...
   ✅ Pushed
```

---

## 🔍 技术细节

### smart_push 函数签名

```bash
# 用法
smart_push <image_name> <version> [is_latest]

# 参数
#   image_name: 镜像名称（不含仓库前缀），如 "alpine-dev"
#   version: 版本号，如 "dev-modern-node-py-go"
#   is_latest: 是否标记为 latest (true/false)，默认 false
```

### 内部工作流程

```
smart_push()
  ├─ detect_build_env()          # 检测环境
  ├─ 构建源镜像标签               # tekintian/alpine-dev:xxx
  │
  ├─ if GitHub 环境:
  │   ├─ 推送到 Docker Hub       # docker.io/tekintian/alpine-dev:xxx
  │   └─ if is_latest=true:
  │       └─ 推送 latest 标签
  │
  ├─ 推送到 GHCR                 # ghcr.io/tekintian/alpine-dev:xxx
  │   └─ if is_latest=true:
  │       └─ 推送 latest 标签
  │
  ├─ 推送到阿里云                # registry.../alpine-dev:xxx
  │   └─ if is_latest=true:
  │       └─ 推送 latest 标签
  │
  └─ 清理临时标签
```

---

## 📊 对比总结

| 方面 | 优化前 | 优化后 | 改善 |
|------|--------|--------|------|
| **推送代码行数** | ~26 行 | 1 行 | **-96%** |
| **维护成本** | 每个脚本独立 | 统一库 | **大幅降低** |
| **环境适配** | 手动配置 | 自动检测 | **更智能** |
| **错误处理** | 简单 | 完善 | **更可靠** |
| **一致性** | 可能不一致 | 完全一致 | **标准化** |

---

## 🎯 最佳实践

### 1. 选择合适的构建脚本

**使用 `build.sh`**：
- 需要固定配置
- 频繁构建相同配置
- 想通过编辑文件调整参数

**使用 `build-optimized.sh`**：
- 需要快速切换配置
- 尝试不同的预设
- CI/CD 自动化构建

### 2. 预设选择指南

| 预设 | 适用场景 | 包含语言 |
|------|---------|---------|
| **modern** | 新项目开发 | Python 3 + Node + Go |
| **legacy** | 旧项目维护 | Python 2 + Python 3 + Node |
| **minimal** | 轻量级需求 | 仅基础工具 |
| **full** | 多语言项目 | 所有语言 |

### 3. 本地开发建议

```bash
# 首次构建（可能需要较长时间）
./build-optimized.sh --preset modern

# 后续只需拉取更新后的镜像
docker pull ghcr.io/tekintian/alpine:dev-modern-node-py-go
```

---

## 🔗 相关文档

- [push-lib.sh](../scripts/push-lib.sh) - 通用推送库源码
- [README.md](README.md) - DevContainers 完整文档
- [QUICK_START.md](docs/QUICK_START.md) - 快速开始指南

---

## ✨ 总结

通过集成通用推送库，DevContainers 实现了：

✅ **代码简化** - 推送代码从 26 行减少到 1 行  
✅ **环境适配** - 自动检测 GitHub/本地环境  
✅ **统一标准** - 与项目其他模块保持一致  
✅ **易于维护** - 修改一处，全局生效  
✅ **更可靠** - 完善的错误处理和重试机制  

**推荐使用 `build-optimized.sh` 进行日常构建！** 🚀
