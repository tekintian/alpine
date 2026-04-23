#!/bin/sh
# DNS Utilities 构建脚本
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
echo "  Building DNS Utilities"
echo "  Alpine: ${ALPINE_VERSION}"
echo "========================================="

# 构建镜像
docker build -f "${WORK_DIR}/Dockerfile" \
    -t tekintian/alpine:${ALPINE_VERSION}-dnsutils \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    "${WORK_DIR}"

echo ""
echo "✅ Build complete: tekintian/alpine:${ALPINE_VERSION}-dnsutils"

# 测试
echo ""
echo "🧪 Testing DNS tools..."
if docker run --rm tekintian/alpine:${ALPINE_VERSION}-dnsutils sh -c 'which dig && which nslookup && which drill' 2>/dev/null; then
    echo "✅ DNS tools (dig, nslookup, drill) are available!"
else
    echo "❌ DNS tools test failed"
    exit 1
fi

# 测试网络工具
echo ""
echo "🧪 Testing network tools..."
if docker run --rm tekintian/alpine:${ALPINE_VERSION}-dnsutils sh -c 'which curl && which nc && which netstat' 2>/dev/null; then
    echo "✅ Network tools (curl, nc, netstat) are available!"
else
    echo "❌ Network tools test failed"
    exit 1
fi

# 测试 dnsmasq
echo ""
echo "🧪 Testing dnsmasq..."
if docker run --rm tekintian/alpine:${ALPINE_VERSION}-dnsutils sh -c 'which dnsmasq' 2>/dev/null; then
    echo "✅ dnsmasq is available!"
else
    echo "❌ dnsmasq test failed"
    exit 1
fi

# 推送
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    echo ""
    smart_push "alpine" "${ALPINE_VERSION}-dnsutils" "false"
    cleanup_tags "alpine" "${ALPINE_VERSION}-dnsutils"
fi

echo ""
echo "========================================="
echo "  ✅ DNS Utilities build complete!"
echo "========================================="
echo ""
echo "💡 Usage Examples:"
echo "  # DNS lookup"
echo "  docker run --rm tekintian/alpine:${ALPINE_VERSION}-dnsutils dig example.com"
echo ""
echo "  # Interactive shell"
echo "  docker run -it tekintian/alpine:${ALPINE_VERSION}-dnsutils"
echo ""
