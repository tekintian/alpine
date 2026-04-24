#!/bin/sh
# NFS Server 构建脚本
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
echo "  Building NFS Server"
echo "  Alpine: ${ALPINE_VERSION}"
echo "========================================="

# 构建镜像
docker build -f "${WORK_DIR}/Dockerfile" \
    -t tekintian/alpine:${ALPINE_VERSION}-nfs-server \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    "${WORK_DIR}"

echo ""
echo "✅ Build complete: tekintian/alpine:${ALPINE_VERSION}-nfs-server"


# 推送
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    echo ""
    smart_push "alpine" "${ALPINE_VERSION}-nfs-server" "false"
    cleanup_tags "alpine" "${ALPINE_VERSION}-nfs-server"
fi

# 测试, 这个会阻断推送进程, 所以放到推送后进行
echo ""
echo "🧪 Testing..."
if docker run --rm --privileged tekintian/alpine:${ALPINE_VERSION}-nfs-server sh -c 'which rpc.nfsd && which rpc.mountd' 2>/dev/null; then
    echo "✅ NFS utilities are available!"
else
    echo "❌ NFS test failed"
    exit 1
fi

echo ""
echo "========================================="
echo "  ✅ NFS Server build complete!"
echo "========================================="
echo ""
echo "💡 Usage Example:"
echo "  docker run -d \\"
echo "    --name nfs-server \\"
echo "    -p 2049:2049 \\"
echo "    -v /path/to/share:/exports \\"
echo "    -e SHARED_DIRECTORY=/exports \\"
echo "    -e PERMITTED=192.168.1.0/24 \\"
echo "    tekintian/alpine:${ALPINE_VERSION}-nfs-server"
echo ""
