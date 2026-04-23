# 阿里云命名空间配置指南

> **创建日期**: 2024-12-23  
> **目标**: 灵活配置不同项目的阿里云命名空间

---

## 🎯 问题场景

不同的子项目可能需要推送到不同的阿里云命名空间：

| 项目 | 默认命名空间 | 自定义命名空间 |
|------|------------|--------------|
| base (Alpine) | alpine-docker | - |
| openjdk | alpine-docker | openjdk-docker |
| nodejs | alpine-docker | nodejs-docker |
| python | alpine-docker | python-docker |

---

## 💡 解决方案

### 方案 1: 环境变量（推荐）⭐

在构建脚本中设置环境变量：

```bash
#!/bin/sh
set -eu

# 设置阿里云命名空间
export ALIYUN_NAMESPACE="openjdk-docker"

# 加载推送库
WORK_DIR=$(cd "$(dirname "$0")"; pwd)
. "${WORK_DIR}/../../scripts/push-lib.sh"

# 构建和推送
docker build -t tekintian/openjdk:17 .
smart_push "openjdk" "17" "false"
```

**优势**:
- ✅ 灵活，每个项目可以不同
- ✅ 无需修改 push-lib.sh
- ✅ 易于维护

---

### 方案 2: 命令行传递

```bash
# 临时覆盖命名空间
ALIYUN_NAMESPACE="openjdk-docker" ./build.sh

# 或在 CI/CD 中
export ALIYUN_NAMESPACE="${{ secrets.ALIYUN_NAMESPACE }}"
./build.sh
```

---

### 方案 3: 修改默认值

编辑 `scripts/push-lib.sh`:

```bash
# 修改这一行
ALIYUN_NAMESPACE="${ALIYUN_NAMESPACE:-your-default-namespace}"
```

**注意**: 这会影响所有项目，不推荐。

---

## 📋 实战示例

### 示例 1: OpenJDK 项目

**openjdk/17/build.sh**:
```bash
#!/bin/sh
set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)

# 设置 OpenJDK 专用的命名空间
export ALIYUN_NAMESPACE="openjdk-docker"

# 加载推送库
. "${WORK_DIR}/../../scripts/push-lib.sh"

JDK_VERSION="17"
BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)

# 构建
docker build \
    --build-arg JDK_VERSION="${JDK_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    -t tekintian/openjdk:${JDK_VERSION} \
    .

# 推送
smart_push "openjdk" "${JDK_VERSION}" "false"
cleanup_tags "openjdk" "${JDK_VERSION}"

echo "✅ 已推送到: registry.cn-hangzhou.aliyuncs.com/openjdk-docker/openjdk:17"
```

---

### 示例 2: Node.js 项目

**nodejs/18/build.sh**:
```bash
#!/bin/sh
set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
export ALIYUN_NAMESPACE="nodejs-docker"

. "${WORK_DIR}/../../scripts/push-lib.sh"

NODE_VERSION="18"

docker build -t tekintian/nodejs:${NODE_VERSION} .
smart_push "nodejs" "${NODE_VERSION}" "false"
cleanup_tags "nodejs" "${NODE_VERSION}"
```

---

### 示例 3: Python 项目

**python/3.11/build.sh**:
```bash
#!/bin/sh
set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
export ALIYUN_NAMESPACE="python-docker"

. "${WORK_DIR}/../../scripts/push-lib.sh"

PYTHON_VERSION="3.11"

docker build -t tekintian/python:${PYTHON_VERSION} .
smart_push "python" "${PYTHON_VERSION}" "false"
cleanup_tags "python" "${PYTHON_VERSION}"
```

---

### 示例 4: Base Alpine（使用默认）

**base/build.sh**:
```bash
#!/bin/sh
set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)

# 不设置 ALIYUN_NAMESPACE，使用默认的 alpine-docker
. "${WORK_DIR}/../scripts/push-lib.sh"

ALPINE_VERSION="${1:-3.20}"

docker build -t tekintian/alpine:${ALPINE_VERSION} .
IS_LATEST=$(is_latest_version "$ALPINE_VERSION")
smart_push "alpine" "${ALPINE_VERSION}" "${IS_LATEST}"
cleanup_tags "alpine" "${ALPINE_VERSION}"
```

**结果**: 推送到 `registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:3.20`

---

## 🔧 GitHub Actions 配置

### .github/workflows/build.yml

```yaml
name: Build and Push

on:
  push:
    branches: [main]

jobs:
  build-alpine:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Login to Aliyun
        uses: docker/login-action@v2
        with:
          registry: registry.cn-hangzhou.aliyuncs.com
          username: ${{ secrets.ALIYUN_USERNAME }}
          password: ${{ secrets.ALIYUN_PASSWORD }}
      
      - name: Build and Push Alpine
        run: |
          cd base
          ./build.sh 3.20
        env:
          # 使用默认的 alpine-docker 命名空间
          DOCKER_USERNAME: ${{ secrets.DOCKER_USERNAME }}
          DOCKER_PASSWORD: ${{ secrets.DOCKER_PASSWORD }}

  build-openjdk:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Login to Aliyun
        uses: docker/login-action@v2
        with:
          registry: registry.cn-hangzhou.aliyuncs.com
          username: ${{ secrets.ALIYUN_USERNAME }}
          password: ${{ secrets.ALIYUN_PASSWORD }}
      
      - name: Build and Push OpenJDK
        run: |
          cd openjdk/17
          ./build.sh
        env:
          # 覆盖为 openjdk-docker 命名空间
          ALIYUN_NAMESPACE: "openjdk-docker"
          DOCKER_USERNAME: ${{ secrets.DOCKER_USERNAME }}
          DOCKER_PASSWORD: ${{ secrets.DOCKER_PASSWORD }}
```

---

## 📊 推送结果对比

### 默认配置（base 项目）

```bash
cd base
./build.sh 3.20
```

**推送到**:
- Docker Hub: `tekintian/alpine:3.20`
- GHCR: `ghcr.io/tekintian/alpine:3.20`
- 阿里云: `registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:3.20` ✅ 默认

---

### 自定义配置（openjdk 项目）

```bash
cd openjdk/17
export ALIYUN_NAMESPACE="openjdk-docker"
./build.sh
```

**推送到**:
- Docker Hub: `tekintian/openjdk:17`
- GHCR: `ghcr.io/tekintian/openjdk:17`
- 阿里云: `registry.cn-hangzhou.aliyuncs.com/openjdk-docker/openjdk:17` ✅ 自定义

---

## 🎨 工作原理

### push-lib.sh 中的逻辑

```bash
# 读取环境变量，如果未设置则使用默认值
ALIYUN_NAMESPACE="${ALIYUN_NAMESPACE:-alpine-docker}"

# 使用时
push_to_registry "${ALIYUN_NAMESPACE}/${image_name}" "${version}" "${ALIYUN_HOST}"
```

**优先级**:
1. 环境变量 `ALIYUN_NAMESPACE`（最高）
2. 默认值 `alpine-docker`（最低）

---

## 💡 最佳实践

### 1. 每个项目独立配置

在每个项目的 build.sh 开头设置：

```bash
#!/bin/sh
set -eu

# 项目特定的配置
export ALIYUN_NAMESPACE="project-specific-namespace"

# 加载通用库
. "${SCRIPTS_DIR}/push-lib.sh"

# ... 构建和推送
```

---

### 2. 使用配置文件（高级）

创建 `.env` 文件：

```bash
# openjdk/.env
ALIYUN_NAMESPACE=openjdk-docker
DOCKER_HUB_USER=tekintian
GHCR_USER=tekintian
```

在 build.sh 中加载：

```bash
#!/bin/sh
set -eu

# 加载环境变量
if [ -f ".env" ]; then
    export $(cat .env | grep -v '^#' | xargs)
fi

. "${SCRIPTS_DIR}/push-lib.sh"
```

---

### 3. CI/CD 中使用 Secrets

在 GitHub Secrets 中配置：
- `ALIYUN_NAMESPACE_ALPINE`: alpine-docker
- `ALIYUN_NAMESPACE_OPENJDK`: openjdk-docker
- `ALIYUN_NAMESPACE_NODEJS`: nodejs-docker

在 workflow 中使用：

```yaml
env:
  ALIYUN_NAMESPACE: ${{ secrets.ALIYUN_NAMESPACE_OPENJDK }}
```

---

## ⚠️ 注意事项

### 1. 命名空间必须存在

确保在阿里云容器镜像服务中已创建对应的命名空间：

```
控制台 → 容器镜像服务 → 命名空间 → 创建命名空间
- openjdk-docker
- nodejs-docker
- python-docker
```

---

### 2. 权限配置

确保账号有推送到该命名空间的权限：

```
控制台 → 容器镜像服务 → 访问凭证 → 固定密码
或
控制台 → 容器镜像服务 → 授权管理
```

---

### 3. 一致性

建议在同一项目中保持一致的命名空间：

```bash
# ✅ 好：所有 OpenJDK 版本使用同一命名空间
openjdk/8/build.sh:   ALIYUN_NAMESPACE="openjdk-docker"
openjdk/11/build.sh:  ALIYUN_NAMESPACE="openjdk-docker"
openjdk/17/build.sh:  ALIYUN_NAMESPACE="openjdk-docker"

# ❌ 不好：混用命名空间
openjdk/8/build.sh:   ALIYUN_NAMESPACE="java-docker"
openjdk/17/build.sh:  ALIYUN_NAMESPACE="openjdk-docker"
```

---

## 🎉 总结

通过环境变量 `ALIYUN_NAMESPACE`，我们实现了：

✅ **灵活性**: 每个项目可以使用不同的命名空间  
✅ **简单性**: 只需一行 `export` 即可  
✅ **兼容性**: 不影响现有项目（使用默认值）  
✅ **可维护性**: 集中管理，易于修改  

**推荐使用环境变量方式配置！** 🚀

---

**文档版本**: 1.0.0  
**最后更新**: 2024-12-23  
**维护者**: Tekin Tian
