# Alpine 旧版本 (3.0-3.5) 支持方案

> **创建日期**: 2024-12-23  
> **目的**: 优雅地支持 Alpine 3.0-3.5 等遗留版本

---

## 🎯 核心挑战

### Alpine 3.0-3.5 的特殊性

1. **架构差异**
   - 使用旧的 musl libc 版本
   - 包管理器 apk 功能有限
   - 不支持现代 Docker 特性

2. **软件兼容性**
   - 很多现代软件不再支持
   - Python 2.7 是最后一个支持的 Python 版本
   - OpenSSL 版本过旧，有安全风险

3. **构建方式不同**
   - 3.7/3.8: 使用 rootfs.tar.xz（从 scratch 构建）
   - 3.9+: 可以使用标准 `FROM alpine:X.X`

---

## 💡 推荐方案：创建 legacy 目录

### 目录结构

```
alpine/
├── base/          # 现代版本 (3.9+)
│   ├── Dockerfile
│   ├── build.sh
│   └── all.sh
├── legacy/                # 遗留版本 (3.0-3.8) ✨ 新建
│   ├── README.md
│   ├── 3.0/
│   │   ├── Dockerfile
│   │   ├── rootfs.tar.xz
│   │   └── build.sh
│   ├── 3.1/
│   ├── 3.2/
│   ├── 3.3/
│   ├── 3.4/
│   ├── 3.5/
│   ├── 3.6/
│   ├── 3.7/              # 已存在，移动到这里
│   └── 3.8/              # 已存在，移动到这里
└── docs/
    └── LEGACY_VERSIONS_GUIDE.md  # 本文档
```

---

## 📋 实施步骤

### 方案 A: 基于 rootfs.tar.xz（推荐用于 3.0-3.8）⭐

#### 优点
- ✅ 完全兼容旧版本
- ✅ 与官方 Alpine Docker 镜像保持一致
- ✅ 可以精确控制基础系统

#### 缺点
- ❌ 需要维护 rootfs.tar.xz 文件
- ❌ 文件大小较大 (~1.6MB/版本)
- ❌ 无法使用多阶段构建优化

#### 实现

**legacy/3.5/Dockerfile**:
```dockerfile
FROM scratch
LABEL maintainer="TekinTian <tekintian@gmail.com>" \
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="alpine 3.5 (Legacy)" \
      org.opencontainers.image.description="Alpine Linux 3.5 - Legacy version for compatibility" \
      org.opencontainers.image.version="3.5" \
      org.opencontainers.image.licenses="MIT"

ADD rootfs.tar.xz /

# 可选：添加时区支持（如果 rootfs 包含 tzdata）
# RUN ln -sf /usr/share/zoneinfo/PRC /etc/localtime && \
#     echo "Asia/Shanghai" > /etc/timezone

CMD ["/bin/sh"]
```

**legacy/3.5/build.sh**:
```bash
#!/bin/sh
set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
ALPINE_VERSION="3.5"

echo "==> Building Alpine ${ALPINE_VERSION} (Legacy)..."

docker build -f "${WORK_DIR}/Dockerfile" \
    -t tekintian/alpine:${ALPINE_VERSION} \
    "${WORK_DIR}"

echo "==> Pushing to registries..."
docker push tekintian/alpine:${ALPINE_VERSION}

# 可选：推送到其他仓库
# docker tag tekintian/alpine:${ALPINE_VERSION} ghcr.io/tekintian/alpine:${ALPINE_VERSION}
# docker push ghcr.io/tekintian/alpine:${ALPINE_VERSION}

echo "==> Alpine ${ALPINE_VERSION} build complete!"
```

---

### 方案 B: 使用官方镜像作为基础（推荐用于 3.9+）

如果你的 legacy 目录也想支持 3.9-3.16 等较新版本：

**legacy/3.10/Dockerfile**:
```dockerfile
FROM alpine:3.10 AS base

# 添加自定义配置
RUN set -ex; \
    sed -i 's/dl-cdn.alpinelinux.org/mirrors.aliyun.com/g' /etc/apk/repositories && \
    apk add --no-cache tzdata && \
    ln -sf /usr/share/zoneinfo/PRC /etc/localtime && \
    echo "Asia/Shanghai" > /etc/timezone

# 注意：3.10 可能不支持某些现代工具
# envsubst 可能需要从源码编译

CMD ["/bin/sh"]
```

---

### 方案 C: 混合方案（最灵活）⭐⭐⭐

结合方案 A 和 B 的优点：

```
legacy/
├── README.md
├── build-all.sh           # 批量构建脚本
├── rootfs-builder/        # rootfs 生成工具
│   ├── Dockerfile
│   └── build-rootfs.sh
├── 3.0/
│   ├── Dockerfile         # FROM scratch + rootfs
│   └── rootfs.tar.xz
├── 3.5/
│   ├── Dockerfile
│   └── rootfs.tar.xz
├── 3.7/                  # 从根目录移动过来
├── 3.8/                  # 从根目录移动过来
├── 3.9/
│   └── Dockerfile         # FROM alpine:3.9
└── 3.10/
    └── Dockerfile         # FROM alpine:3.10
```

---

## 🔧 具体实施

### 步骤 1: 创建 legacy 目录结构

```bash
cd /Volumes/work/Github/docker_project/docker_alpine/alpine

# 创建 legacy 目录
mkdir -p legacy/{3.0,3.1,3.2,3.3,3.4,3.5,3.6}

# 移动现有的 3.7 和 3.8
mv 3.7 legacy/
mv 3.8 legacy/
```

### 步骤 2: 为每个版本创建构建脚本

**legacy/3.5/build.sh** (模板):
```bash
#!/bin/sh
set -eu

ALPINE_VERSION="${1:-3.5}"
WORK_DIR=$(cd "$(dirname "$0")"; pwd)

if [ ! -f "${WORK_DIR}/rootfs.tar.xz" ]; then
    echo "❌ Error: rootfs.tar.xz not found in ${WORK_DIR}"
    echo "Please download from: https://dl-cdn.alpinelinux.org/alpine/v${ALPINE_VERSION}/releases/x86_64/alpine-minirootfs-${ALPINE_VERSION}.x-x86_64.tar.gz"
    exit 1
fi

echo "==> Building Alpine ${ALPINE_VERSION} (Legacy)..."
docker build -f "${WORK_DIR}/Dockerfile" \
    -t tekintian/alpine:${ALPINE_VERSION} \
    "${WORK_DIR}"

echo "==> Testing..."
docker run --rm tekintian/alpine:${ALPINE_VERSION} cat /etc/alpine-release

echo "✅ Alpine ${ALPINE_VERSION} build complete!"
```

### 步骤 3: 创建批量构建脚本

**legacy/build-all.sh**:
```bash
#!/bin/sh
set -eu

echo "========================================="
echo "  Building Legacy Alpine Versions"
echo "========================================="
echo ""

VERSIONS="3.0 3.1 3.2 3.3 3.4 3.5 3.6 3.7 3.8"

for ALPINE_VERSION in $VERSIONS; do
    DIR="$(dirname "$0")/${ALPINE_VERSION}"
    
    if [ -d "$DIR" ]; then
        echo ""
        echo "📦 Building Alpine ${ALPINE_VERSION}..."
        echo "-----------------------------------------"
        
        if [ -f "${DIR}/build.sh" ]; then
            cd "$DIR"
            ./build.sh || echo "⚠️  Failed to build ${ALPINE_VERSION}, continuing..."
            cd - > /dev/null
        else
            echo "⚠️  No build.sh found for ${ALPINE_VERSION}, skipping..."
        fi
    else
        echo "⚠️  Directory for ${ALPINE_VERSION} not found, skipping..."
    fi
done

echo ""
echo "========================================="
echo "  Build Complete!"
echo "========================================="
```

### 步骤 4: 创建 rootfs 下载脚本（可选）

**legacy/rootfs-builder/download-rootfs.sh**:
```bash
#!/bin/sh
set -eu

# Alpine 旧版本 rootfs 下载地址
BASE_URL="https://dl-cdn.alpinelinux.org/alpine"

download_rootfs() {
    ALPINE_VERSION=$1
    ARCH=${2:-x86_64}
    
    DIR="$(dirname "$0")/../${ALPINE_VERSION}"
    mkdir -p "$DIR"
    
    # 确定版本号格式
    case $ALPINE_VERSION in
        3.0) FULL_VERSION="3.0.7" ;;
        3.1) FULL_VERSION="3.1.6" ;;
        3.2) FULL_VERSION="3.2.8" ;;
        3.3) FULL_VERSION="3.3.6" ;;
        3.4) FULL_VERSION="3.4.6" ;;
        3.5) FULL_VERSION="3.5.3" ;;
        3.6) FULL_VERSION="3.6.5" ;;
        3.7) FULL_VERSION="3.7.3" ;;
        3.8) FULL_VERSION="3.8.5" ;;
        *) 
            echo "Unknown version: $ALPINE_VERSION"
            return 1
            ;;
    esac
    
    URL="${BASE_URL}/v${ALPINE_VERSION}/releases/${ARCH}/alpine-minirootfs-${FULL_VERSION}-${ARCH}.tar.gz"
    OUTPUT="${DIR}/rootfs.tar.xz"
    
    if [ -f "$OUTPUT" ]; then
        echo "✅ ${ALPINE_VERSION}: rootfs already exists"
        return 0
    fi
    
    echo "📥 Downloading ${ALPINE_VERSION}..."
    wget -O "/tmp/alpine-${ALPINE_VERSION}.tar.gz" "$URL" || {
        echo "❌ Failed to download ${ALPINE_VERSION}"
        return 1
    }
    
    # 转换为 xz 格式（压缩率更高）
    gzip -d "/tmp/alpine-${ALPINE_VERSION}.tar.gz"
    xz -c "/tmp/alpine-${ALPINE_VERSION}.tar" > "$OUTPUT"
    rm "/tmp/alpine-${ALPINE_VERSION}.tar"
    
    SIZE=$(du -h "$OUTPUT" | cut -f1)
    echo "✅ ${ALPINE_VERSION}: Downloaded (${SIZE})"
}

# 下载所有版本
for ALPINE_VERSION in 3.0 3.1 3.2 3.3 3.4 3.5 3.6 3.7 3.8; do
    download_rootfs $ALPINE_VERSION || true
done

echo ""
echo "All rootfs files downloaded!"
```

---

## 📊 方案对比

| 方案 | 适用版本 | 复杂度 | 灵活性 | 推荐度 |
|------|---------|--------|--------|--------|
| **A: rootfs.tar.xz** | 3.0-3.8 | ⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| **B: FROM alpine** | 3.9+ | ⭐ | ⭐⭐ | ⭐⭐⭐ |
| **C: 混合方案** | 3.0-3.16 | ⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |

---

## 🎯 最佳实践建议

### 对于 Alpine 3.0-3.8

**推荐使用方案 A (rootfs.tar.xz)**

**理由**:
1. ✅ 与官方 Alpine Docker 镜像构建方式一致
2. ✅ 完全控制基础系统
3. ✅ 可以添加自定义配置
4. ✅ 稳定可靠

**注意事项**:
- ⚠️ 这些版本已停止支持，有安全风险
- ⚠️ 仅用于遗留系统兼容
- ⚠️ 不建议用于新项目

### 对于 Alpine 3.9-3.16

**可以选择**:
1. 放在 `base/all.sh` 中批量构建
2. 或放在 `legacy/` 目录单独管理

**建议**: 
- 3.9-3.16: 放在 `base/` （仍有一定使用量）
- 3.0-3.8: 放在 `legacy/` （真正的遗留版本）

---

## 📝 文档化

### legacy/README.md

```markdown
# Legacy Alpine Versions (3.0-3.8)

本目录包含 Alpine Linux 遗留版本的构建配置。

## ⚠️ 重要提示

这些版本已经**停止官方支持**，存在已知安全漏洞。
仅用于：
- 遗留系统兼容性测试
- 特定软件的旧版本依赖
- 学习和研究目的

**不建议在生产环境中使用！**

## 📦 可用版本

- Alpine 3.0 (EOL: 2017-05-01)
- Alpine 3.1 (EOL: 2016-11-01)
- Alpine 3.2 (EOL: 2017-05-01)
- Alpine 3.3 (EOL: 2018-05-01)
- Alpine 3.4 (EOL: 2018-11-01)
- Alpine 3.5 (EOL: 2019-05-01)
- Alpine 3.6 (EOL: 2019-11-01)
- Alpine 3.7 (EOL: 2020-05-01)
- Alpine 3.8 (EOL: 2021-05-01)

## 🚀 快速开始

### 构建单个版本

```bash
cd legacy/3.5
./build.sh
```

### 构建所有版本

```bash
cd legacy
./build-all.sh
```

### 下载 rootfs 文件

```bash
cd legacy/rootfs-builder
./download-rootfs.sh
```

## 📚 更多信息

- [Alpine Linux Release History](https://alpinelinux.org/releases/)
- [Alpine Linux EOL Policy](https://wiki.alpinelinux.org/wiki/Alpine_Linux:Releases)
- [项目主文档](../docs/README.md)
```

---

## 🔗 集成到主项目

### 更新主 README.md

```markdown
## 📦 可用版本

### 现代版本 (推荐)
- Alpine 3.9 - 3.23: 使用 `base/` 目录
- 默认版本: 3.20

### 遗留版本 (仅用于兼容)
- Alpine 3.0 - 3.8: 使用 `legacy/` 目录
- ⚠️ 已停止支持，存在安全风险

## 🚀 快速开始

```bash
# 构建现代版本
cd base
./build.sh 3.20

# 构建遗留版本
cd legacy/3.5
./build.sh
```
```

### 更新 base/all.sh

```bash
#!/bin/sh

# 只构建现代版本 (3.9+)
for x in $(seq 9 23); do
    echo "building alpine 3.${x}"
    ./build.sh 3.${x}
done
```

---

## 💡 高级技巧

### 1. 自动化测试

**legacy/test-all.sh**:
```bash
#!/bin/sh
set -eu

echo "Testing legacy Alpine versions..."

for ALPINE_VERSION in 3.0 3.1 3.2 3.3 3.4 3.5 3.6 3.7 3.8; do
    echo -n "Testing ${ALPINE_VERSION}... "
    
    if docker run --rm tekintian/alpine:${ALPINE_VERSION} cat /etc/alpine-release 2>/dev/null | grep -q "${ALPINE_VERSION}"; then
        echo "✅"
    else
        echo "❌"
    fi
done
```

### 2. 大小优化

虽然 legacy 版本无法使用多阶段构建，但可以：

```dockerfile
FROM scratch
ADD rootfs.tar.xz /

# 清理不必要的文件
RUN rm -rf /var/cache/apk/* \
           /tmp/* \
           /usr/share/man \
           /usr/share/doc

CMD ["/bin/sh"]
```

### 3. 添加基本工具

```dockerfile
FROM scratch
ADD rootfs.tar.xz /

# 安装基本工具（如果 apk 可用）
RUN apk add --no-cache \
        curl \
        wget \
        bash || true

CMD ["/bin/sh"]
```

---

## 🎓 总结

### 推荐方案

**对于 Alpine 3.0-3.8**:
1. ✅ 创建 `legacy/` 目录
2. ✅ 使用 rootfs.tar.xz 方式
3. ✅ 每个版本独立的 Dockerfile 和 build.sh
4. ✅ 提供批量构建脚本
5. ✅ 完善的文档和警告

### 关键要点

- ⚠️ 明确标注这些是遗留版本
- ⚠️ 提醒用户安全风险
- ✅ 保持与现代版本的隔离
- ✅ 提供完整的构建工具
- ✅ 文档化所有决策

---

## 📞 支持

如有问题：
1. 查阅 [docs/README.md](../docs/README.md)
2. 查看 [legacy/README.md](README.md)
3. 提交 Issue

---

**文档版本**: 1.0.0  
**最后更新**: 2024-12-23  
**维护者**: Tekin Tian
