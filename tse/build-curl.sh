#!/bin/sh
# TSE (Tini + Su-exec) 构建脚本
# 用法: ./build.sh [alpine_version]
# 示例: 
#   ./build.sh        # 使用默认 Alpine 3.20
#   ./build.sh 3.19   # 使用 Alpine 3.19

set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
SCRIPTS_DIR="$(cd "${WORK_DIR}/../scripts"; pwd)"
# 加载构建工具
if [ -f "${SCRIPTS_DIR}/build-utils.sh" ]; then
    . "${SCRIPTS_DIR}/build-utils.sh"
fi
# 加载推送库
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    . "${SCRIPTS_DIR}/push-lib.sh"
else
    echo "⚠️  Warning: push-lib.sh not found, using basic push logic"
fi

# 接收参数
ALPINE_VERSION="${1:-3.20}"
BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)
LOCAL_MIRROR="http://192.168.2.8:8888"

# APK 软件源 dl-cdn.alpinelinux.org（可改为国内镜像加速）,
# 如：mirrors.aliyun.com, mirrors.tuna.tsinghua.edu.cn, mirrors.ustc.edu.cn
# 自动检测环境并设置 APK 镜像源（可被命令行参数覆盖）
if command -v get_apk_mirror > /dev/null 2>&1; then
    APK_MIRROR="${APK_MIRROR:-$(get_apk_mirror)}"
else
    # 如果工具库未加载，使用默认值
    APK_MIRROR="${APK_MIRROR:-mirrors.ustc.edu.cn}"
fi

echo "  Using APK mirror: ${APK_MIRROR}"

echo "========================================="
echo "  Building TSE (Tini + Su-exec)"
echo "  Alpine: ${ALPINE_VERSION}"
echo "========================================="

# 构建镜像
docker build -f "${WORK_DIR}/curl.Dockerfile" \
    -t tekintian/alpine:${ALPINE_VERSION}-tse-curl \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    --build-arg LOCAL_MIRROR="${LOCAL_MIRROR}" \
    "${WORK_DIR}"

echo ""
echo "✅ Build complete: tekintian/alpine:${ALPINE_VERSION}-tse-curl"

# 测试
echo ""
echo "🧪 Testing..."
if docker run --rm tekintian/alpine:${ALPINE_VERSION}-tse-curl sh -c 'which tini && which su-exec && which envsubst' 2>/dev/null; then
    echo "✅ Tini, su-exec and envsubst are available!"
else
    echo "❌ TSE test failed"
    exit 1
fi

# 测试 tini 信号处理
echo ""
echo "🧪 Testing tini signal handling..."
if docker run --rm tekintian/alpine:${ALPINE_VERSION}-tse-curl sh -c 'tini --version' 2>/dev/null; then
    echo "✅ Tini is working correctly!"
else
    echo "⚠️  Tini version check failed"
fi

# 推送
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    echo ""
    smart_push "alpine" "${ALPINE_VERSION}-tse-curl" "false"
    cleanup_tags "alpine" "${ALPINE_VERSION}-tse-curl"
fi

echo ""
echo "========================================="
echo "  ✅ TSE build complete!"
echo "========================================="
echo ""
echo "💡 Usage Example:"
echo "  docker run -d \\"
echo "    --name myapp \\"
echo "    -u nobody \\"
echo "    tekintian/alpine:${ALPINE_VERSION}-tse-curl \\"
echo "    su-exec nobody /bin/sh -c 'echo Running as non-root'"
echo ""
