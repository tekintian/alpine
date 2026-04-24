# 通用推送库使用指南

> **创建日期**: 2024-12-23  
> **目标**: 为所有 Docker 项目提供统一、优雅的推送逻辑

---

## 🎯 设计理念

### 核心原则

1. **DRY (Don't Repeat Yourself)**: 推送逻辑只写一次，到处复用
2. **智能检测**: 自动识别构建环境，选择最优策略
3. **Latest 管理**: 最新版本自动标记为 latest
4. **易于扩展**: 新的项目只需几行代码即可集成

---

## 📁 文件结构

```
scripts/
└── push-lib.sh          # 通用推送库

base/
├── build.sh             # 使用 push-lib.sh
├── build-edge.sh        # Edge 版本构建
└── all.sh               # 批量构建

legacy/
├── 3.5/
│   └── build.sh         # 使用 push-lib.sh
└── ...

openjdk/
├── 17/
│   └── build.sh         # 使用 push-lib.sh
└── ...
```

---

## 🚀 快速开始

### 1. 在构建脚本中引入

```bash
#!/bin/sh
set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
SCRIPTS_DIR="$(cd "${WORK_DIR}/../scripts"; pwd)"

# 加载通用推送库
. "${SCRIPTS_DIR}/push-lib.sh"

# 构建镜像
docker build -t myimage:1.0 .

# 智能推送（自动判断是否 latest）
IS_LATEST=$(is_latest_version "1.0")
smart_push "myimage" "1.0" "${IS_LATEST}"

# 清理临时标签
cleanup_tags "myimage" "1.0"
```

### 2. 完成！

就这么简单，推送逻辑已经全部处理好。

---

## 📊 推送策略

### 环境检测

| 环境变量 | 检测结果 | 推送目标 |
|---------|---------|---------|
| `CODESPACES=true` | GitHub Codespaces | Docker Hub + GHCR + 阿里云 |
| `GITHUB_USER=xxx` | GitHub Codespaces | Docker Hub + GHCR + 阿里云 |
| `GITHUB_ACTIONS=true` | GitHub Actions | Docker Hub + GHCR + 阿里云 |
| 无上述变量 | 本地构建 | GHCR + 阿里云 |

### Latest 标签管理

**规则**:
- 最新版本 → 自动添加 `latest` 标签
- 非最新版本 → 只推送版本号标签

**示例**:
```bash
# 假设最新版本是 3.20

./build.sh 3.20
# ✅ 推送: alpine:3.20 + alpine:latest

./build.sh 3.19
# ✅ 推送: alpine:3.19 (无 latest)

./build-edge.sh
# ✅ 推送: alpine:edge + alpine:latest (edge 总是 latest)
```

---

## 🔧 API 参考

### smart_push()

智能推送镜像到多个仓库。

**用法**:
```bash
smart_push <image_name> <version> [is_latest]
```

**参数**:
- `image_name`: 镜像名称（不含仓库前缀）
- `version`: 版本号或标签
- `is_latest`: 是否标记为 latest (true/false)，默认 false

**示例**:
```bash
# 推送普通版本
smart_push "alpine" "3.19" "false"

# 推送最新版本
smart_push "alpine" "3.20" "true"

# 推送 edge 版本（总是 latest）
smart_push "alpine" "edge" "true"
```

---

### is_latest_version()

判断当前版本是否为最新版本。

**用法**:
```bash
is_latest_version <current_version>
```

**返回**: "true" 或 "false"

**示例**:
```bash
IS_LATEST=$(is_latest_version "3.20")
if [ "$IS_LATEST" = "true" ]; then
    echo "这是最新版本"
fi
```

**配置最新版本**:
编辑 `scripts/push-lib.sh` 中的 `get_latest_alpine_version()` 函数：

```bash
get_latest_alpine_version() {
    echo "3.20"  # 修改这里
}
```

---

### cleanup_tags()

清理本地临时标签。

**用法**:
```bash
cleanup_tags <image_name> <version>
```

**示例**:
```bash
cleanup_tags "alpine" "3.20"
```

---

## 💡 实战示例

### 示例 1: Alpine 基础镜像

**base/build.sh**:
```bash
#!/bin/sh
set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
. "${WORK_DIR}/../scripts/push-lib.sh"

ALPINE_VERSION="${1:-3.20}"

# 构建
docker build -t tekintian/alpine:${ALPINE_VERSION} .

# 推送
IS_LATEST=$(is_latest_version "$ALPINE_VERSION")
smart_push "alpine" "${ALPINE_VERSION}" "${IS_LATEST}"
cleanup_tags "alpine" "${ALPINE_VERSION}"
```

---

### 示例 2: OpenJDK 镜像

**openjdk/17/build.sh**:
```bash
#!/bin/sh
set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
. "${WORK_DIR}/../../scripts/push-lib.sh"

JDK_VERSION="17"
BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)

# 构建
docker build \
    --build-arg JDK_VERSION="${JDK_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    -t tekintian/openjdk:${JDK_VERSION} \
    .

# 推送（JDK 17 不是 latest，latest 是 21）
smart_push "openjdk" "${JDK_VERSION}" "false"
cleanup_tags "openjdk" "${JDK_VERSION}"
```

---

### 示例 3: Edge 版本

**base/build-edge.sh**:
```bash
#!/bin/sh
set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
. "${WORK_DIR}/../scripts/push-lib.sh"

# 构建 edge
docker build -f Dockerfile.edge -t tekintian/alpine:edge .

# Edge 总是 latest
smart_push "alpine" "edge" "true"
cleanup_tags "alpine" "edge"
```

---

### 示例 4: Legacy 版本

**legacy/3.5/build.sh**:
```bash
#!/bin/sh
set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
. "${WORK_DIR}/../../scripts/push-lib.sh"

ALPINE_VERSION="3.5"

# 构建
docker build -t tekintian/alpine:${ALPINE_VERSION} .

# Legacy 版本不是 latest
smart_push "alpine" "${ALPINE_VERSION}" "false"
cleanup_tags "alpine" "${ALPINE_VERSION}"
```

---

## 🎨 输出示例

### GitHub Codespaces 环境

```bash
$ ./build.sh 3.20

==> 开始构建 Alpine 3.20 镜像...
[构建过程...]
✅ Alpine 3.20 镜像构建完成！

=========================================
  GitHub 环境 - 推送到所有仓库
=========================================

📦 Docker Hub:
   📤 Pushing docker.io/tekintian/alpine:3.20...
   ✅ Pushed: 3.20
   📤 Pushing docker.io/tekintian/alpine:latest...
   ✅ Pushed: latest

📦 GitHub GHCR:
   📤 Pushing ghcr.io/tekintian/alpine:3.20...
   ✅ Pushed: 3.20
   📤 Pushing ghcr.io/tekintian/alpine:latest...
   ✅ Pushed: latest

📦 阿里云:
   📤 Pushing registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:3.20...
   ✅ Pushed: 3.20
   📤 Pushing registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:latest...
   ✅ Pushed: latest

✅ Push complete for alpine:3.20

=========================================
  ✅ Alpine 3.20 构建 + 推送全部完成！
  🏷️  已标记为 latest 版本
=========================================
```

---

### 本地环境

```bash
$ ./build.sh 3.19

==> 开始构建 Alpine 3.19 镜像...
[构建过程...]
✅ Alpine 3.19 镜像构建完成！

=========================================
  本地环境 - 推送到 GHCR + 阿里云
  ⚠️  跳过 Docker Hub
=========================================

📦 GitHub GHCR:
   📤 Pushing ghcr.io/tekintian/alpine:3.19...
   ✅ Pushed: 3.19

📦 阿里云:
   📤 Pushing registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:3.19...
   ✅ Pushed: 3.19

✅ Push complete for alpine:3.19

=========================================
  ✅ Alpine 3.19 构建 + 推送全部完成！
=========================================
```

---

## 🔍 高级用法

### 自定义最新版本

如果需要动态获取最新版本：

```bash
get_latest_alpine_version() {
    # 从配置文件读取
    if [ -f "${WORK_DIR}/../LATEST_VERSION" ]; then
        cat "${WORK_DIR}/../LATEST_VERSION"
    else
        echo "3.20"  # 默认值
    fi
}
```

### 条件性推送

```bash
# 只在 GitHub 环境推送
BUILD_ENV=$(detect_build_env)
if [ "$BUILD_ENV" = "github" ]; then
    smart_push "myimage" "1.0" "true"
else
    echo "⚠️  Skip push in local environment"
fi
```

### 批量构建并推送

**base/all.sh**:
```bash
#!/bin/sh
set -eu

# 构建所有版本
for ALPINE_VERSION in 3.18 3.19 3.20; do
    echo ""
    echo "========================================="
    echo "  Building Alpine ${ALPINE_VERSION}"
    echo "========================================="
    
    ./build.sh "${ALPINE_VERSION}"
done

# 构建 edge
echo ""
echo "========================================="
echo "  Building Alpine Edge"
echo "========================================="
./build-edge.sh
```

---

## ⚙️ 配置说明

### 修改仓库地址

编辑 `scripts/push-lib.sh`:

```bash
# Docker Hub 配置
DOCKER_HUB_USER="your_username"

# GHCR 配置
GHCR_HOST="ghcr.io"
GHCR_USER="your_username"

# 阿里云配置
ALIYUN_HOST="registry.cn-hangzhou.aliyuncs.com"
ALIYUN_NAMESPACE="your_namespace"  # 默认: alpine-docker
```

**或者通过环境变量覆盖**（推荐）:

```bash
# 在构建脚本中设置
export ALIYUN_NAMESPACE="openjdk-docker"
./build.sh

# 或在命令行中设置
ALIYUN_NAMESPACE="nodejs-docker" ./build.sh
```

### 添加新仓库

在 `smart_push()` 函数中添加：

```bash
# 新仓库
echo ""
echo "📦 New Registry:"
push_to_registry "new-registry.com/${image_name}" "${version}" "new-registry.com"

if [ "$is_latest" = "true" ]; then
    docker tag ... && push_to_registry ... "latest" "new-registry.com"
fi
```

---

## 🎯 最佳实践

### 1. 统一使用 push-lib.sh

所有项目的 build.sh 都应该使用通用库，避免重复代码。

### 2. 正确设置 latest

- 稳定版本的最新版 → latest
- Edge/Dev 版本 → 可以是 latest（如果希望用户用最新版）
- Legacy 版本 → 永远不是 latest

### 3. 及时更新最新版本号

当发布新版本时，更新 `get_latest_alpine_version()` 的返回值。

### 4. 清理临时标签

每次推送后调用 `cleanup_tags()`，避免本地标签混乱。

---

## 📋 迁移指南

### 从旧版 build.sh 迁移

**之前**:
```bash
# 100+ 行的推送逻辑
docker push ...
docker tag ...
docker push ...
# ... 重复多次
```

**现在**:
```bash
# 加载库
. "${SCRIPTS_DIR}/push-lib.sh"

# 构建
docker build -t myimage:1.0 .

# 一行推送
smart_push "myimage" "1.0" "true"
cleanup_tags "myimage" "1.0"
```

**优势**:
- ✅ 代码减少 80%
- ✅ 逻辑统一
- ✅ 易于维护
- ✅ 自动 latest 管理

---

## 🔗 相关文档

- [PUSH_LOGIC_OPTIMIZATION.md](PUSH_LOGIC_OPTIMIZATION.md) - 推送逻辑优化说明
- [base/build.sh](../base/build.sh) - 使用示例
- [scripts/push-lib.sh](../scripts/push-lib.sh) - 库源代码

---

## 🎉 总结

通用推送库提供了：

✅ **统一**: 所有项目使用相同的推送逻辑  
✅ **智能**: 自动检测环境，选择最优策略  
✅ **灵活**: 支持 latest 标签管理  
✅ **简洁**: 几行代码即可完成推送  
✅ **可维护**: 修改一处，全局生效  

**让推送变得简单优雅！** 🚀

---

**文档版本**: 1.0.0  
**最后更新**: 2024-12-23  
**维护者**: Tekin Tian
