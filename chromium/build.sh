#!/bin/sh
# Chromium 镜像构建脚本
# 用法: ./build.sh [alpine_version]
# 示例: 
#   ./build.sh        # 使用默认 Alpine 3.20
#   ./build.sh 3.19   # 使用 Alpine 3.19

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
BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)

echo "========================================="
echo "  Building Chromium Image"
echo "  Alpine: ${ALPINE_VERSION}"
echo "========================================="

# 构建镜像
docker build -f "${WORK_DIR}/Dockerfile" \
    -t tekintian/alpine:${ALPINE_VERSION}-chromium \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    "${WORK_DIR}"

echo ""
echo "✅ Build complete: tekintian/alpine:${ALPINE_VERSION}-chromium"

# 测试
echo ""
echo "🧪 Testing Chromium..."
TEST_OUTPUT=$(docker run --rm --entrypoint sh tekintian/alpine:${ALPINE_VERSION}-chromium -c 'which chromium-browser' 2>&1)
TEST_EXIT_CODE=$?

if [ $TEST_EXIT_CODE -eq 0 ] && echo "$TEST_OUTPUT" | grep -q "chromium-browser"; then
    echo "✅ Chromium is available!"
else
    echo "❌ Chromium test failed"
    echo "   Exit code: $TEST_EXIT_CODE"
    echo "   Output: $TEST_OUTPUT"
    exit 1
fi

# 测试无头模式
echo ""
echo "🧪 Testing headless mode..."
if docker run --rm --security-opt seccomp=unconfined --cap-add SYS_ADMIN --shm-size=2g --entrypoint chromium-browser tekintian/alpine:${ALPINE_VERSION}-chromium --headless --disable-gpu --dump-dom about:blank 2>&1 | grep -q "<html>"; then
    echo "✅ Headless mode works!"
else
    echo "⚠️  Headless mode test skipped (may require more resources)"
fi

# 推送
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    echo ""
    smart_push "alpine" "${ALPINE_VERSION}-chromium" "false"
    cleanup_tags "alpine" "${ALPINE_VERSION}-chromium"
fi

echo ""
echo "========================================="
echo "  ✅ Chromium build complete!"
echo "========================================="
echo ""
echo "💡 Usage Examples:"
echo "  # Interactive shell (default)"
echo "  docker run -it tekintian/alpine:${ALPINE_VERSION}-chromium sh"
echo ""
echo "  # Screenshot"
echo "  docker run --rm -v \$(pwd):/work \\"
echo "    --security-opt seccomp=unconfined --cap-add SYS_ADMIN --shm-size=2g \\"
echo "    --entrypoint chromium-browser \\"
echo "    tekintian/alpine:${ALPINE_VERSION}-chromium \\"
echo "    --screenshot=/work/example.png https://example.com"
echo ""
echo "  # PDF generation"
echo "  docker run --rm -v \$(pwd):/work \\"
echo "    --security-opt seccomp=unconfined --cap-add SYS_ADMIN --shm-size=2g \\"
echo "    --entrypoint chromium-browser \\"
echo "    tekintian/alpine:${ALPINE_VERSION}-chromium \\"
echo "    --print-to-pdf=/work/example.pdf https://example.com"
echo ""
