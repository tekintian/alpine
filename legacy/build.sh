#!/bin/sh
# 构建 Legacy Alpine（带时区和 envsubst）
# 用法: ./build.sh [version]

set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
SCRIPTS_DIR="$(cd "${WORK_DIR}/../scripts"; pwd)"

# 接收版本参数
ALPINE_VERSION="${1:-3.5}"

if [ ! -f "${WORK_DIR}/${ALPINE_VERSION}/rootfs.tar.xz" ]; then
    echo "❌ Error: rootfs.tar.xz not found for version ${ALPINE_VERSION}"
    echo "Please download it first:"
    echo "  cd ${WORK_DIR}/rootfs-builder && ./download-rootfs.sh"
    exit 1
fi

# 加载推送库
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    . "${SCRIPTS_DIR}/push-lib.sh"
else
    echo "⚠️  Warning: push-lib.sh not found, skipping push logic"
fi

BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)

echo "========================================="
echo "  Building Alpine ${ALPINE_VERSION}"
echo "  (with timezone and envsubst)"
echo "========================================="
echo ""

# 复制 rootfs 到当前目录用于构建
cp "${WORK_DIR}/${ALPINE_VERSION}/rootfs.tar.xz" "${WORK_DIR}/rootfs.tar.xz"

# 使用增强版 Dockerfile 构建
docker build -f "${WORK_DIR}/Dockerfile.enhanced" \
    -t tekintian/alpine:${ALPINE_VERSION} \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg ENVSUBST_VERSION="2.2.0" \
    "${WORK_DIR}" || {
    echo "❌ Build failed"
    rm -f "${WORK_DIR}/rootfs.tar.xz"
    exit 1
}

# 清理临时文件
rm -f "${WORK_DIR}/rootfs.tar.xz"

echo ""
echo "✅ Build complete: tekintian/alpine:${ALPINE_VERSION}"
echo ""

# 测试
echo "🧪 Testing..."
if docker run --rm tekintian/alpine:${ALPINE_VERSION} sh -c 'cat /etc/alpine-release && which envsubst && ls /usr/share/zoneinfo/PRC' 2>/dev/null; then
    echo "✅ All features working!"
else
    echo "⚠️  Some features may not be available in this old version"
fi

# 推送
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    echo ""
    IS_LATEST=$(is_latest_version "$ALPINE_VERSION")
    smart_push "alpine" "${ALPINE_VERSION}" "${IS_LATEST}"
    cleanup_tags "alpine" "${ALPINE_VERSION}"
fi

echo ""
echo "========================================="
echo "  ✅ Alpine ${ALPINE_VERSION} complete!"
echo "========================================="
