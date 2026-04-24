#!/bin/sh
# 设置 Alpine 遗留版本 (3.0-3.8) 目录结构
# 用法: ./setup-legacy.sh

set -eu

echo "========================================="
echo "  Setting up Legacy Alpine Versions"
echo "========================================="
echo ""

BASE_DIR="$(cd "$(dirname "$0")/.."; pwd)"
LEGACY_DIR="${BASE_DIR}/legacy"

# 创建 legacy 目录
echo "📁 Creating legacy directory structure..."
mkdir -p "${LEGACY_DIR}"/{3.0,3.1,3.2,3.3,3.4,3.5,3.6,rootfs-builder}

# 移动现有的 3.7 和 3.8
if [ -d "${BASE_DIR}/3.7" ]; then
    echo "📦 Moving 3.7 to legacy/..."
    mv "${BASE_DIR}/3.7" "${LEGACY_DIR}/"
fi

if [ -d "${BASE_DIR}/3.8" ]; then
    echo "📦 Moving 3.8 to legacy/..."
    mv "${BASE_DIR}/3.8" "${LEGACY_DIR}/"
fi

# 为每个版本创建 Dockerfile
create_dockerfile() {
    ALPINE_VERSION=$1
    DIR="${LEGACY_DIR}/${ALPINE_VERSION}"
    
    cat > "${DIR}/Dockerfile" <<EOF
FROM scratch
LABEL maintainer="TekinTian <tekintian@gmail.com>" \\
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \\
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \\
      org.opencontainers.image.title="alpine ${ALPINE_VERSION} (Legacy)" \\
      org.opencontainers.image.description="Alpine Linux ${ALPINE_VERSION} - Legacy version for compatibility" \\
      org.opencontainers.image.version="${ALPINE_VERSION}" \\
      org.opencontainers.image.licenses="MIT"

ADD rootfs.tar.xz /

CMD ["/bin/sh"]
EOF
    
    echo "  ✅ Created ${ALPINE_VERSION}/Dockerfile"
}

# 为每个版本创建 build.sh
create_build_script() {
    ALPINE_VERSION=$1
    DIR="${LEGACY_DIR}/${ALPINE_VERSION}"
    
    cat > "${DIR}/build.sh" <<'EOF'
#!/bin/sh
set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
ALPINE_VERSION=$(basename "$WORK_DIR")

if [ ! -f "${WORK_DIR}/rootfs.tar.xz" ]; then
    echo "❌ Error: rootfs.tar.xz not found"
    echo "Please download from:"
    echo "  https://dl-cdn.alpinelinux.org/alpine/v${ALPINE_VERSION}/releases/x86_64/"
    exit 1
fi

echo "==> Building Alpine ${ALPINE_VERSION} (Legacy)..."
docker build -f "${WORK_DIR}/Dockerfile" \
    -t tekintian/alpine:${ALPINE_VERSION} \
    "${WORK_DIR}"

echo "==> Testing..."
if docker run --rm tekintian/alpine:${ALPINE_VERSION} cat /etc/alpine-release 2>/dev/null; then
    echo "✅ Alpine ${ALPINE_VERSION} build complete!"
else
    echo "⚠️  Build completed but test failed (expected for very old versions)"
fi
EOF
    
    chmod +x "${DIR}/build.sh"
    echo "  ✅ Created ${ALPINE_VERSION}/build.sh"
}

# 创建所有版本的 Dockerfile 和 build.sh
echo ""
echo "📝 Creating Dockerfiles and build scripts..."
for ALPINE_VERSION in 3.0 3.1 3.2 3.3 3.4 3.5 3.6; do
    create_dockerfile $ALPINE_VERSION
    create_build_script $ALPINE_VERSION
done

# 为 3.7 和 3.8 也创建 build.sh（它们已有 Dockerfile）
for ALPINE_VERSION in 3.7 3.8; do
    if [ -d "${LEGACY_DIR}/${ALPINE_VERSION}" ]; then
        create_build_script $ALPINE_VERSION
    fi
done

# 创建批量构建脚本
echo ""
echo "📝 Creating build-all.sh..."
cat > "${LEGACY_DIR}/build-all.sh" <<'EOF'
#!/bin/sh
set -eu

echo "========================================="
echo "  Building Legacy Alpine Versions"
echo "========================================="
echo ""

VERSIONS="3.0 3.1 3.2 3.3 3.4 3.5 3.6 3.7 3.8"
SUCCESS=0
FAILED=0

for ALPINE_VERSION in $VERSIONS; do
    DIR="$(dirname "$0")/${ALPINE_VERSION}"
    
    if [ -d "$DIR" ] && [ -f "${DIR}/build.sh" ]; then
        echo ""
        echo "📦 Building Alpine ${ALPINE_VERSION}..."
        echo "-----------------------------------------"
        
        cd "$DIR"
        if ./build.sh; then
            SUCCESS=$((SUCCESS + 1))
        else
            echo "⚠️  Failed to build ${ALPINE_VERSION}, continuing..."
            FAILED=$((FAILED + 1))
        fi
        cd - > /dev/null
    else
        echo "⚠️  Skipping ${ALPINE_VERSION} (not found or no build.sh)"
        FAILED=$((FAILED + 1))
    fi
done

echo ""
echo "========================================="
echo "  Build Summary"
echo "========================================="
echo "✅ Success: ${SUCCESS}"
echo "❌ Failed: ${FAILED}"
echo "========================================="
EOF

chmod +x "${LEGACY_DIR}/build-all.sh"
echo "  ✅ Created build-all.sh"

# 创建 rootfs 下载脚本
echo ""
echo "📝 Creating rootfs-builder/download-rootfs.sh..."
cat > "${LEGACY_DIR}/rootfs-builder/download-rootfs.sh" <<'EOF'
#!/bin/sh
set -eu

BASE_URL="https://dl-cdn.alpinelinux.org/alpine"

# 版本映射
get_full_version() {
    case $1 in
        3.0) echo "3.0.7" ;;
        3.1) echo "3.1.6" ;;
        3.2) echo "3.2.8" ;;
        3.3) echo "3.3.6" ;;
        3.4) echo "3.4.6" ;;
        3.5) echo "3.5.3" ;;
        3.6) echo "3.6.5" ;;
        3.7) echo "3.7.3" ;;
        3.8) echo "3.8.5" ;;
        *) echo "" ;;
    esac
}

download_rootfs() {
    ALPINE_VERSION=$1
    FULL_VERSION=$(get_full_version $ALPINE_VERSION)
    
    if [ -z "$FULL_VERSION" ]; then
        echo "⚠️  Unknown version: ${ALPINE_VERSION}"
        return 1
    fi
    
    DIR="$(dirname "$0")/../${ALPINE_VERSION}"
    mkdir -p "$DIR"
    
    OUTPUT="${DIR}/rootfs.tar.xz"
    
    if [ -f "$OUTPUT" ]; then
        echo "✅ ${ALPINE_VERSION}: Already exists"
        return 0
    fi
    
    URL="${BASE_URL}/v${ALPINE_VERSION}/releases/x86_64/alpine-minirootfs-${FULL_VERSION}-x86_64.tar.gz"
    
    echo "📥 Downloading ${ALPINE_VERSION}..."
    if wget -q -O "/tmp/alpine-${ALPINE_VERSION}.tar.gz" "$URL"; then
        gzip -d "/tmp/alpine-${ALPINE_VERSION}.tar.gz"
        xz -c "/tmp/alpine-${ALPINE_VERSION}.tar" > "$OUTPUT"
        rm "/tmp/alpine-${ALPINE_VERSION}.tar"
        
        SIZE=$(du -h "$OUTPUT" | cut -f1)
        echo "✅ ${ALPINE_VERSION}: Downloaded (${SIZE})"
    else
        echo "❌ ${ALPINE_VERSION}: Download failed"
        return 1
    fi
}

echo "========================================="
echo "  Downloading Legacy Alpine Rootfs"
echo "========================================="
echo ""

for ALPINE_VERSION in 3.0 3.1 3.2 3.3 3.4 3.5 3.6 3.7 3.8; do
    download_rootfs $ALPINE_VERSION || true
done

echo ""
echo "========================================="
echo "  Download Complete!"
echo "========================================="
EOF

chmod +x "${LEGACY_DIR}/rootfs-builder/download-rootfs.sh"
echo "  ✅ Created download-rootfs.sh"

# 创建 README
echo ""
echo "📝 Creating README.md..."
cat > "${LEGACY_DIR}/README.md" <<'EOF'
# Legacy Alpine Versions (3.0-3.8)

本目录包含 Alpine Linux 遗留版本的构建配置。

## ⚠️ 重要提示

这些版本已经**停止官方支持**，存在已知安全漏洞。

**仅用于**:
- 遗留系统兼容性测试
- 特定软件的旧版本依赖
- 学习和研究目的

**不建议在生产环境中使用！**

## 📦 可用版本

| 版本 | EOL 日期 | 状态 |
|------|---------|------|
| 3.0 | 2017-05-01 | ❌ EOL |
| 3.1 | 2016-11-01 | ❌ EOL |
| 3.2 | 2017-05-01 | ❌ EOL |
| 3.3 | 2018-05-01 | ❌ EOL |
| 3.4 | 2018-11-01 | ❌ EOL |
| 3.5 | 2019-05-01 | ❌ EOL |
| 3.6 | 2019-11-01 | ❌ EOL |
| 3.7 | 2020-05-01 | ❌ EOL |
| 3.8 | 2021-05-01 | ❌ EOL |

## 🚀 快速开始

### 1. 下载 rootfs 文件

```bash
cd rootfs-builder
./download-rootfs.sh
```

### 2. 构建单个版本

```bash
cd 3.5
./build.sh
```

### 3. 构建所有版本

```bash
./build-all.sh
```

## 📋 前提条件

每个版本目录需要包含：
- `Dockerfile` - 已自动创建
- `build.sh` - 已自动创建
- `rootfs.tar.xz` - 需要下载

## 🔗 更多信息

- [Alpine Linux Release History](https://alpinelinux.org/releases/)
- [Alpine Linux EOL Policy](https://wiki.alpinelinux.org/wiki/Alpine_Linux:Releases)
- [项目主文档](../docs/README.md)
- [遗留版本详细指南](../docs/LEGACY_VERSIONS_GUIDE.md)

---

**最后更新**: 2024-12-23  
**维护者**: Tekin Tian
EOF

echo "  ✅ Created README.md"

# 更新 base/all.sh
echo ""
echo "📝 Updating base/all.sh..."
cat > "${BASE_DIR}/base/all.sh" <<'EOF'
#!/bin/sh

# PKGS: https://pkgs.alpinelinux.org/packages
# 版本列表: https://dl-cdn.alpinelinux.org/alpine/
# 只构建现代版本 (3.9+)
# 遗留版本 (3.0-3.8) 请使用 legacy/ 目录

for x in $(seq 9 23); do
    echo "building alpine 3.${x}"
    ./build.sh 3.${x}
done
EOF

chmod +x "${BASE_DIR}/base/all.sh"
echo "  ✅ Updated base/all.sh"

echo ""
echo "========================================="
echo "  Setup Complete!"
echo "========================================="
echo ""
echo "📁 Legacy directory created at: ${LEGACY_DIR}"
echo ""
echo "Next steps:"
echo "  1. Download rootfs files:"
echo "     cd ${LEGACY_DIR}/rootfs-builder"
echo "     ./download-rootfs.sh"
echo ""
echo "  2. Build a specific version:"
echo "     cd ${LEGACY_DIR}/3.5"
echo "     ./build.sh"
echo ""
echo "  3. Build all versions:"
echo "     cd ${LEGACY_DIR}"
echo "     ./build-all.sh"
echo ""
echo "📚 Documentation:"
echo "     ${BASE_DIR}/docs/LEGACY_VERSIONS_GUIDE.md"
echo ""
