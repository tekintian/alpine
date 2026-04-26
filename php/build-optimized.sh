#!/bin/bash
# @Author: Tekin Tian
# @Description: Optimized PHP build script with multi-stage Dockerfile
# @Usage: ./build-optimized.sh -v 8.2.30 -a 3.20 -e "redis,mongodb,swoole"
# @Usage: ./build-optimized.sh -v 8.2.30 -u http://192.168.2.8:8888/distributions/php-8.2.30.tar.xz

set -e

WORK_DIR="$(cd "$(dirname "$0")" >/dev/null 2>&1 && pwd)"
[ -d "${WORK_DIR}" ] || { echo "FATAL: no current dir (maybe running in zsh?)"; exit 1; }

cd "${WORK_DIR}"

# 导入公共构建工具库
SCRIPTS_DIR="$(cd "$(dirname "$0")/../scripts" >/dev/null 2>&1 && pwd)"
if [ -f "${SCRIPTS_DIR}/build-utils.sh" ]; then
    . "${SCRIPTS_DIR}/build-utils.sh"
fi

# 默认参数
PHP_VERSION="8.2.30"
ALPINE_VERSION="3.20"
TAR_SHA256=""
RELEASE_URL=""
PHP_EXTS="redis,mongodb,yaml,msgpack,amqp,rdkafka,swoole,igbinary,protobuf,seaslog,zip,ds,yaconf"
# GITHUB_MIRROR="https://ghproxy.homeboyc.cn/"
GITHUB_MIRROR=""
PHP_WORK_DIR="/var/www/html"

# 自动检测环境并设置 APK 镜像源（可被命令行参数覆盖）
if command -v get_apk_mirror > /dev/null 2>&1; then
    APK_MIRROR="${APK_MIRROR:-$(get_apk_mirror)}"
else
    # 如果工具库未加载，使用默认值
    APK_MIRROR="${APK_MIRROR:-mirrors.ustc.edu.cn}"
fi

# 解析命令行参数
while getopts ":v:a:s:u:e:m:g:w:" opt; do
    case $opt in
        v) PHP_VERSION="$OPTARG" ;;
        a) ALPINE_VERSION="$OPTARG" ;;
        s) TAR_SHA256="$OPTARG" ;;
        u) RELEASE_URL="$OPTARG" ;;
        e) PHP_EXTS="$OPTARG" ;;
        m) APK_MIRROR="$OPTARG" ;;
        g) GITHUB_MIRROR="$OPTARG" ;;
        w) PHP_WORK_DIR="$OPTARG" ;;
        ?)
            echo "Unknown parameter: -$OPTARG"
            echo "Usage: $0 -v PHP_VERSION -a ALPINE_VERSION [-s SHA256] [-u URL] [-e EXTENSIONS]"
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
fi

# 如果没有提供 RELEASE_URL，使用官方地址
if [ -z "${RELEASE_URL}" ]; then
    RELEASE_URL="https://www.php.net/distributions/php-${PHP_VERSION}.tar.xz"
fi

# 检查 PHP 源码包是否可访问
check_http() {
    local status_code
    status_code=$(curl -m 10 -so /dev/null -w %{http_code} "$1" 2>/dev/null || echo "000")
    echo "$status_code"
}

echo "Checking PHP source availability..."
STATUS=$(check_http "${RELEASE_URL}")
if [ "${STATUS}" != "200" ]; then
    echo "⚠️  Warning: Cannot access ${RELEASE_URL} (HTTP ${STATUS})"
    echo "Please provide a valid URL with -u parameter"
    exit 1
fi
echo "✅ PHP source is available"
echo ""

# 提取版本号信息
VERSION=$(echo "${PHP_VERSION}" | sed -e 's/+/-/g')
M_VER=$(echo "${PHP_VERSION}" | cut -d'.' -f1)
MS_VER="${M_VER}.$(echo "${PHP_VERSION}" | cut -d'.' -f2)"
TAG_EX="_${ALPINE_VERSION}"
TAG="${VERSION}${TAG_EX}"

# 如果下载地址是 github.com，自动添加加速配置
if [[ "${RELEASE_URL}" == https://github.com* ]]; then
    RELEASE_URL="${GITHUB_MIRROR}${RELEASE_URL}"
fi

BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)

echo "Building Docker image..."
echo "Tag: tekintian/alpine-php:${TAG}"
echo ""

# 删除旧镜像
docker rmi -f "tekintian/alpine-php:${TAG}" 2>/dev/null || true

# 构建镜像（不使用 BuildKit）
docker build \
    -f "${WORK_DIR}/Dockerfile.optimized" \
    -t "tekintian/alpine-php:${TAG}" \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg PHP_VERSION="${PHP_VERSION}" \
    --build-arg RELEASE_URL="${RELEASE_URL}" \
    --build-arg TAR_SHA256="${TAR_SHA256}" \
    --build-arg GITHUB_MIRROR="${GITHUB_MIRROR}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    --build-arg PHP_WORK_DIR="${PHP_WORK_DIR}" \
    --build-arg PHP_EXTS="${PHP_EXTS}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    "${WORK_DIR}"

echo ""
echo "Verifying build..."

# 运行容器并获取版本号
DPHP_VER=$(docker run --rm tekintian/alpine-php:${TAG} php-fpm -v 2>&1 | awk '/PHP /{if (NR==1){print $2}}')

if [ -n "${DPHP_VER}" ]; then
    echo "✅ Build successful!"
    echo "PHP Version: ${DPHP_VER}"
    echo ""
    
    # 创建额外的标签
    docker tag "tekintian/alpine-php:${TAG}" "tekintian/alpine-php:${DPHP_VER}${TAG_EX}"
    docker tag "tekintian/alpine-php:${TAG}" "tekintian/alpine-php:${MS_VER}${TAG_EX}"
    docker tag "tekintian/alpine-php:${TAG}" "tekintian/alpine-php:${M_VER}${TAG_EX}"
    
    echo "Created tags:"
    echo "  - tekintian/alpine-php:${TAG}"
    echo "  - tekintian/alpine-php:${DPHP_VER}${TAG_EX}"
    echo "  - tekintian/alpine-php:${MS_VER}${TAG_EX}"
    echo "  - tekintian/alpine-php:${M_VER}${TAG_EX}"
    echo ""
    
    # 显示镜像大小
    IMAGE_SIZE=$(docker images "tekintian/alpine-php:${TAG}" --format "{{.Size}}")
    echo "Image size: ${IMAGE_SIZE}"
    echo ""
    
    # 询问是否推送
    read -p "Push to registry? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "Pushing images..."
        docker push "tekintian/alpine-php:${DPHP_VER}${TAG_EX}"
        docker push "tekintian/alpine-php:${MS_VER}${TAG_EX}"
        docker push "tekintian/alpine-php:${M_VER}${TAG_EX}"
        echo "✅ Images pushed successfully"
        
        # 清理本地额外标签
        docker rmi "tekintian/alpine-php:${MS_VER}${TAG_EX}"
        docker rmi "tekintian/alpine-php:${M_VER}${TAG_EX}"
    fi
    
    echo ""
    echo "Test command:"
    echo "  docker run --rm -it tekintian/alpine-php:${DPHP_VER}${TAG_EX} php-fpm -v"
    echo ""
else
    echo "❌ Build failed! Could not retrieve PHP version."
    echo "Debug command:"
    echo "  docker run --rm -it tekintian/alpine-php:${TAG} sh"
    exit 1
fi
