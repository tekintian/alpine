#!/bin/bash
# @Author: Tekin Tian
# @Description: PHP 扩展开发调试 DevContainer 专用构建脚本
# @Usage: ./build-devcontainer.sh -v 8.2.30 -a 3.20 -m mirrors.ustc.edu.cn

set -e

WORK_DIR="$(cd "$(dirname "$0")" >/dev/null 2>&1 && pwd)"
[ -d "${WORK_DIR}" ] || { echo "FATAL: no current dir (maybe running in zsh?)"; exit 1; }

cd "${WORK_DIR}"

# 默认参数
PHP_VERSION="8.2.30"
ALPINE_VERSION="3.20"
TAR_SHA256=""
LOCAL_MIRROR="http://192.168.2.8:8888"

# 导入公共构建工具库
SCRIPTS_DIR="$(cd "$(dirname "$0")/../scripts" >/dev/null 2>&1 && pwd)"
if [ -f "${SCRIPTS_DIR}/build-utils.sh" ]; then
    . "${SCRIPTS_DIR}/build-utils.sh"
fi
# ========================= 引入通用推送库 =========================
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    . "${SCRIPTS_DIR}/push-lib.sh"
fi

# 默认 APK 镜像源
if command -v get_apk_mirror > /dev/null 2>&1; then
    APK_MIRROR="${APK_MIRROR:-$(get_apk_mirror)}"
else
    APK_MIRROR="${APK_MIRROR:-mirrors.ustc.edu.cn}"
fi

# 解析命令行参数
while getopts ":v:a:s:m:g:" opt; do
    case $opt in
        v) PHP_VERSION="$OPTARG" ;;
        a) ALPINE_VERSION="$OPTARG" ;;
        s) TAR_SHA256="$OPTARG" ;;
        m) APK_MIRROR="$OPTARG" ;;
        g) LOCAL_MIRROR="$OPTARG" ;;
        ?)
            echo "Unknown parameter: -$OPTARG"
            echo "Usage: $0 -v PHP_VERSION -a ALPINE_VERSION [-s SHA256] [-m APK_MIRROR] [-g LOCAL_MIRROR]"
            exit 1
            ;;
    esac
done

# 打印构建摘要
echo "========================================="
echo "  Alpine PHP DevContainer 专用构建"
echo "========================================="
echo "PHP Version:    ${PHP_VERSION}"
echo "Alpine Version: ${ALPINE_VERSION}"
echo "APK Mirror:     ${APK_MIRROR}"
echo "LOCAL MIRROR:   ${LOCAL_MIRROR}"
echo "========================================="
echo ""

# 版本处理
VERSION=$(echo "${PHP_VERSION}" | sed -e 's/+/-/g')
M_VER=$(echo "${PHP_VERSION}" | cut -d'.' -f1)
MS_VER="${M_VER}.$(echo "${PHP_VERSION}" | cut -d'.' -f2)"
TAG="${ALPINE_VERSION}-php${VERSION}-dev"
IMAGE_NAME="alpine"  # Only image name, smart_push will add user prefix
BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)

echo "Building DevContainer image..."
echo "Tag: ${IMAGE_NAME}:${TAG}"
echo ""

# 删除旧镜像
docker rmi -f "${IMAGE_NAME}:${TAG}" 2>/dev/null || true

# 构建镜像（对应 Dockerfile）
docker build \
    -f "${WORK_DIR}/Dockerfile.dev" \
    -t "${IMAGE_NAME}:${TAG}" \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg PHP_VERSION="${PHP_VERSION}" \
    --build-arg TAR_SHA256="${TAR_SHA256}" \
    --build-arg LOCAL_MIRROR="${LOCAL_MIRROR}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    "${WORK_DIR}"

echo ""
echo "Verifying DevContainer build..."

# 验证 PHP， 因为有欢迎信息，所以这个方式不适用
# DPHP_VER=$(docker run --rm "${IMAGE_NAME}:${TAG}" php -v 2>&1 | awk '/PHP /{if (NR==1){print $2}}')

# 直接运行 PHP，获取 PHP 版本，覆盖容器默认入口
DPHP_VER=$(docker run --rm --entrypoint="/usr/local/bin/php" "${IMAGE_NAME}:${TAG}" -r 'echo PHP_VERSION;' 2>/dev/null)

if [ -n "${DPHP_VER}" ]; then
    echo "✅ DevContainer 构建成功！"
    echo "PHP Version: ${DPHP_VER}"
    echo ""

    # 自动打版本标签
    docker tag "${IMAGE_NAME}:${TAG}" "${IMAGE_NAME}:${MS_VER}-alpine${ALPINE_VERSION}-devcontainer"
    docker tag "${IMAGE_NAME}:${TAG}" "${IMAGE_NAME}:${M_VER}-alpine${ALPINE_VERSION}-devcontainer"

    echo "创建标签："
    echo "  - ${IMAGE_NAME}:${TAG}"
    echo "  - ${IMAGE_NAME}:${MS_VER}-alpine${ALPINE_VERSION}-devcontainer"
    echo "  - ${IMAGE_NAME}:${M_VER}-alpine${ALPINE_VERSION}-devcontainer"
    echo ""

    IMAGE_SIZE=$(docker images "${IMAGE_NAME}:${TAG}" --format "{{.Size}}")
    echo "镜像大小：${IMAGE_SIZE}"
    echo ""

    # 推送镜像
    smart_push "${IMAGE_NAME}" "${TAG}" "false"

    # 启动测试命令
    echo "快速启动开发环境："
    echo "  docker run -it --rm -v \$(pwd):/workspace ${IMAGE_NAME}:${TAG}"
    echo ""
else
    echo "❌ 构建失败！"
    echo "调试：docker run --rm -it ${IMAGE_NAME}:${TAG} bash"
    exit 1
fi