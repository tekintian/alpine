#!/bin/bash
# @Author: Tekin Tian
# @Description: Optimized PHP build script with multi-stage Dockerfile
# @Usage: ./build-optimized.sh -v 8.2.30 -a 3.20 -e "redis,mongodb,swoole"
# @Usage: ./build-optimized.sh -v 8.2.30 -u http://192.168.2.8:8888/distributions/php-8.2.30.tar.xz

set -e

WORK_DIR="$(cd "$(dirname "$0")" >/dev/null 2>&1 && pwd)"
[ -d "${WORK_DIR}" ] || { echo "FATAL: no current dir (maybe running in zsh?)"; exit 1; }

cd "${WORK_DIR}"
# 默认参数
PHP_VERSION="8.2.30"
ALPINE_VERSION="3.20"
TAR_SHA256=""
LOCAL_MIRROR="http://192.168.2.8:8888"
# 默认扩展
PHP_EXTS="redis,mongodb,yaml,msgpack,amqp,rdkafka,swoole,igbinary,protobuf,seaslog,zip,ds,yaconf"
# 构建版本扩展； 最终的tag为 ${PHP_VERSION}-${VER_EXT}
# 例如：8.2.30-rks_alpine-3.20 这里的 rks代表的主要扩展 rabbitmq, rdkafka, swoole
VER_EXT="ksi_alpine-${ALPINE_VERSION}"

PHP_WORK_DIR="/var/www/html"

# 导入公共构建工具库
SCRIPTS_DIR="$(cd "$(dirname "$0")/../scripts" >/dev/null 2>&1 && pwd)"
if [ -f "${SCRIPTS_DIR}/build-utils.sh" ]; then
    . "${SCRIPTS_DIR}/build-utils.sh"
fi
# ========================= 引入通用推送库 =========================
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    . "${SCRIPTS_DIR}/push-lib.sh"
fi

# 自动检测环境并设置 APK 镜像源（可被命令行参数覆盖）
if command -v get_apk_mirror > /dev/null 2>&1; then
    APK_MIRROR="${APK_MIRROR:-$(get_apk_mirror)}"
else
    # 如果工具库未加载，使用默认值
    APK_MIRROR="${APK_MIRROR:-mirrors.ustc.edu.cn}"
fi

# 解析命令行参数
while getopts ":v:a:s:l:e:m:w:" opt; do
    case $opt in
        v) PHP_VERSION="$OPTARG" ;;
        a) ALPINE_VERSION="$OPTARG" ;;
        s) TAR_SHA256="$OPTARG" ;;
        l) LOCAL_MIRROR="$OPTARG" ;;
        e) PHP_EXTS="$OPTARG" ;;
        m) APK_MIRROR="$OPTARG" ;;
        w) PHP_WORK_DIR="$OPTARG" ;;
        ?)
            echo "Unknown parameter: -$OPTARG"
            echo "Usage: $0 -v PHP_VERSION -a ALPINE_VERSION [-s SHA256] [-l LOCAL_MIRROR] [-e EXTENSIONS]"
            exit 1
            ;;
    esac
done

# 打印构建摘要（使用公共函数或默认输出）
if command -v print_build_summary > /dev/null 2>&1; then
    print_build_summary "$PHP_VERSION" "$ALPINE_VERSION" "$APK_MIRROR" "$PHP_EXTS"
else
    echo "========================================="
    echo "  Alpine PHP Optimized Build"
    echo "========================================="
    echo "PHP Version:    ${PHP_VERSION}"
    echo "Alpine Version: ${ALPINE_VERSION}"
    echo "Base Image:     ghcr.io/tekintian/alpine:${ALPINE_VERSION}-tse"
    echo "Extensions:     ${PHP_EXTS}"
    echo "APK Mirror:     ${APK_MIRROR}"
    echo "========================================="
    echo ""
    echo "Note: Base image includes envsubst, timezone, tini, su-exec"
    if [ -n "${LOCAL_MIRROR}" ]; then
        echo "Local Mirror:   ${LOCAL_MIRROR}"
    fi
    echo "========================================="
    echo ""
fi

echo "Checking PHP source availability..."
# The download function in Dockerfile will handle local mirror and fallback
# No need to check URL availability here
echo "✅ Build will use download() function with automatic mirror support"
echo ""

# 提取版本号信息
VERSION=$(echo "${PHP_VERSION}" | sed -e 's/+/-/g')
M_VER=$(echo "${PHP_VERSION}" | cut -d'.' -f1)
MS_VER="${M_VER}.$(echo "${PHP_VERSION}" | cut -d'.' -f2)"
# Simplified tags: no Alpine version suffix for manually compiled PHP
TAG="${VERSION}-${VER_EXT}"

BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)

echo "Building Docker image..."
echo "Tag: tekintian/php:${TAG}"
echo ""

# 删除旧镜像
docker rmi -f "tekintian/php:${TAG}" 2>/dev/null || true

# 构建镜像（不使用 BuildKit）
docker build \
    -f "${WORK_DIR}/Dockerfile.optimized" \
    -t "tekintian/php:${TAG}" \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg PHP_VERSION="${PHP_VERSION}" \
    --build-arg TAR_SHA256="${TAR_SHA256}" \
    --build-arg LOCAL_MIRROR="${LOCAL_MIRROR}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    --build-arg PHP_WORK_DIR="${PHP_WORK_DIR}" \
    --build-arg PHP_EXTS="${PHP_EXTS}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    "${WORK_DIR}"

echo ""
echo "Verifying build..."

# 运行容器并获取版本号（使用 php -r 避免警告信息干扰）
DPHP_VER=$(docker run --rm tekintian/php:${TAG} php -r 'echo PHP_VERSION;' 2>/dev/null)

if [ -n "${DPHP_VER}" ]; then
    echo "✅ Build successful!"
    echo "PHP Version: ${DPHP_VER}"
    echo ""
    
    # Create simplified tags (no Alpine version suffix)
    docker tag "tekintian/php:${TAG}" "tekintian/php:${DPHP_VER}"
    docker tag "tekintian/php:${TAG}" "tekintian/php:${MS_VER}"
    
    echo "Created tags:"
    echo "  - tekintian/php:${TAG}"
    echo "  - tekintian/php:${DPHP_VER}"
    echo "  - tekintian/php:${MS_VER}"
    echo ""
    
    # 显示镜像大小
    IMAGE_SIZE=$(docker images "tekintian/php:${TAG}" --format "{{.Size}}")
    echo "Image size: ${IMAGE_SIZE}"
    echo ""
    
    # 询问是否推送
    # read -p "Push to registry? (y/N): " -n 1 -r
    # echo
    # if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "Pushing images..."
        # 推送镜像 (smart_push will add user prefix)
        smart_push "php" "${DPHP_VER}" "false"
        smart_push "php" "${MS_VER}" "false"
        echo "✅ Images pushed successfully"
        
        # Clean up extra local tags
        docker rmi "tekintian/php:${MS_VER}"
    # fi
    
    echo ""
    echo "Test command:"
    echo "  docker run --rm -it tekintian/php:${DPHP_VER} php-fpm -v"
    echo ""
else
    echo "❌ Build failed! Could not retrieve PHP version."
    echo "Debug command:"
    echo "  docker run --rm -it tekintian/php:${TAG} sh"
    exit 1
fi
