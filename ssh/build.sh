#!/bin/sh
# SSH Server 构建脚本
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

# APK 软件源 dl-cdn.alpinelinux.org（可改为国内镜像加速）,
# 如：mirrors.aliyun.com, mirrors.tuna.tsinghua.edu.cn, mirrors.ustc.edu.cn
# APK_MIRROR="mirrors.ustc.edu.cn"
APK_MIRROR="dl-cdn.alpinelinux.org"

echo "========================================="
echo "  Building SSH Server"
echo "  Alpine: ${ALPINE_VERSION}"
echo "========================================="

# 构建镜像
docker build -f "${WORK_DIR}/Dockerfile" \
    -t tekintian/alpine:${ALPINE_VERSION}-ssh \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    "${WORK_DIR}"

echo ""
echo "✅ Build complete: tekintian/alpine:${ALPINE_VERSION}-ssh"

# 测试
echo ""
echo "🧪 Testing..."
if docker run --rm tekintian/alpine:${ALPINE_VERSION}-ssh sh -c 'which sshd && which ssh-keygen' 2>/dev/null; then
    echo "✅ OpenSSH server is available!"
else
    echo "❌ SSH test failed"
    exit 1
fi

# 测试配置
echo ""
echo "🧪 Testing SSH configuration..."
if docker run --rm tekintian/alpine:${ALPINE_VERSION}-ssh sh -c 'test -f /etc/ssh/sshd_config && echo OK' 2>/dev/null; then
    echo "✅ SSH configuration file exists!"
else
    echo "❌ SSH config test failed"
    exit 1
fi

# 推送
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    echo ""
    smart_push "alpine" "${ALPINE_VERSION}-ssh" "false"
    cleanup_tags "alpine" "${ALPINE_VERSION}-ssh"
fi

echo ""
echo "========================================="
echo "  ✅ SSH Server build complete!"
echo "========================================="
echo ""
echo "💡 Usage Example:"
echo "  docker run -d \\"
echo "    --name ssh-server \\"
echo "    -p 2222:22 \\"
echo "    -e ROOT_PASSWORD=mysecretpassword \\"
echo "    -e PERMIT_ROOT_LOGIN=yes \\"
echo "    tekintian/alpine:${ALPINE_VERSION}-ssh"
echo ""
echo "  Then connect: ssh root@localhost -p 2222"
echo ""
