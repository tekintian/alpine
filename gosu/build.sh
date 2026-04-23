#!/bin/sh
# Gosu 镜像构建脚本
# 用法: ./build.sh [alpine_version] [gosu_version]
# 示例: 
#   ./build.sh              # 使用默认 Alpine 3.20 + Gosu 1.17
#   ./build.sh 3.19         # 使用 Alpine 3.19
#   ./build.sh 3.20 1.16    # 指定 Gosu 版本

set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
SCRIPTS_DIR="$(cd "${WORK_DIR}/../scripts"; pwd)"

# 加载推送库
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    . "${SCRIPTS_DIR}/push-lib.sh"
else
    echo "⚠️  Warning: push-lib.sh not found, using basic push logic"
fi

# 接收参数
ALPINE_VERSION="${1:-3.20}"
GOSU_VERSION="${2:-1.17}"
BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)

echo "========================================="
echo "  Building Gosu Image"
echo "  Alpine: ${ALPINE_VERSION}"
echo "  Gosu: ${GOSU_VERSION}"
echo "========================================="

# 构建镜像
docker build -f "${WORK_DIR}/Dockerfile" \
    -t tekintian/alpine:${ALPINE_VERSION}-gosu \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg GOSU_VERSION="${GOSU_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    "${WORK_DIR}"

echo ""
echo "✅ Build complete: tekintian/alpine:${ALPINE_VERSION}-gosu"

# 测试
echo ""
echo "🧪 Testing..."
if docker run --rm tekintian/alpine:${ALPINE_VERSION}-gosu sh -c 'which gosu && which tini && which envsubst' 2>/dev/null; then
    echo "✅ Gosu, tini and envsubst are available!"
else
    echo "❌ Gosu test failed"
    exit 1
fi

# 测试 gosu 功能
echo ""
echo "🧪 Testing gosu functionality..."
if docker run --rm tekintian/alpine:${ALPINE_VERSION}-gosu sh -c 'gosu --version' 2>/dev/null; then
    echo "✅ Gosu is working correctly!"
else
    echo "❌ Gosu version check failed"
    exit 1
fi

# 测试 gosu 用户切换
echo ""
echo "🧪 Testing gosu user switching..."
if docker run --rm tekintian/alpine:${ALPINE_VERSION}-gosu sh -c 'gosu nobody whoami' 2>/dev/null | grep -q "nobody"; then
    echo "✅ Gosu user switching works!"
else
    echo "⚠️  Gosu user switching test failed"
fi

# 推送
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    echo ""
    smart_push "alpine" "${ALPINE_VERSION}-gosu" "false"
    cleanup_tags "alpine" "${ALPINE_VERSION}-gosu"
fi

echo ""
echo "========================================="
echo "  ✅ Gosu build complete!"
echo "========================================="
echo ""
echo "💡 Usage Example:"
echo "  docker run -d \\"
echo "    --name myapp \\"
echo "    -u root \\"
echo "    tekintian/alpine:${ALPINE_VERSION}-gosu \\"
echo "    gosu nobody /bin/sh -c 'echo Running as \$(whoami)'"
echo ""
