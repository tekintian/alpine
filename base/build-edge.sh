#!/bin/sh
# 构建 Alpine Edge 版本
# Edge 是 Alpine 的开发版本，包含最新的软件包

set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
SCRIPTS_DIR="$(cd "${WORK_DIR}/../scripts"; pwd)"

# 加载通用推送库
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    . "${SCRIPTS_DIR}/push-lib.sh"
else
    echo "❌ Error: push-lib.sh not found"
    exit 1
fi

BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)
APK_MIRROR="dl-cdn.alpinelinux.org"

echo "==> 开始构建 Alpine Edge 镜像..."

# 使用 edge 版本的 Dockerfile
docker build -f "${WORK_DIR}/Dockerfile.edge" \
    -t tekintian/alpine:edge \
    --build-arg ALPINE_VERSION="edge" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    "${WORK_DIR}" || {
    echo "⚠️  Edge 构建失败（可能因为 edge 分支暂时不可用）"
    exit 0
}

echo "✅ Alpine Edge 镜像构建完成！"

# Edge 版本总是标记为 latest
smart_push "alpine" "edge" "true"

cleanup_tags "alpine" "edge"

echo ""
echo "========================================="
echo "  ✅ Alpine Edge 构建 + 推送完成！"
echo "  🏷️  已标记为 latest 版本"
echo "========================================="
