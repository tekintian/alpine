#!/bin/bash
# @Author: Tekin Tian
# @Date:   2022-11-06 10:44:54
# @Last Modified by:   Tekin Tian
# @Last Modified time: 2024-12-23 10:00:00
# 
# https://www.oracle.com/java/technologies/javase/javase8u211-later-archive-downloads.html
# 
set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
SCRIPTS_DIR="$(cd "${WORK_DIR}/../scripts"; pwd)"
LOG_FILE="${WORK_DIR}/build.log"

# 加载推送库
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    . "${SCRIPTS_DIR}/push-lib.sh"
else
    echo "⚠️  Warning: push-lib.sh not found, using basic push logic"
fi

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

error_exit() {
    log "ERROR: $1"
    exit 1
}

trap 'error_exit "Build failed at line $LINENO"' ERR

log "Starting glibc build process"

# 接收版本参数
ALPINE_VERSION="${1:-3.20}"
GLIBC_VERSION="${2:-2.35-r1}"  # 最新版本，如需 Java 8 支持请使用 2.34-r0
# APK 软件源 dl-cdn.alpinelinux.org（可改为国内镜像加速）,
# 如：mirrors.aliyun.com, mirrors.tuna.tsinghua.edu.cn, mirrors.ustc.edu.cn
# APK_MIRROR="dl-cdn.alpinelinux.org"
APK_MIRROR="mirrors.ustc.edu.cn"

log "Building Alpine ${ALPINE_VERSION} with glibc ${GLIBC_VERSION}"

# 版本兼容性检查
check_compatibility() {
    local alpine_minor=$(echo $ALPINE_VERSION | cut -d. -f2)
    # 提取 glibc 主版本号(去掉 -r0 后缀)
    local glibc_version_base=$(echo $GLIBC_VERSION | sed 's/-r[0-9]*$//')
    local glibc_minor=$(echo $glibc_version_base | cut -d. -f2)
    
    # glibc 2.35+ 不支持 Java 8
    if [ "$glibc_minor" -ge 35 ] 2>/dev/null; then
        log "WARNING: glibc ${GLIBC_VERSION} does not support Java 8"
        log "For Java 8 compatibility, use glibc 2.34 or earlier"
    fi
    
    # Alpine 版本检查
    if [ "$alpine_minor" -gt 20 ] 2>/dev/null; then
        log "WARNING: glibc support for Alpine ${ALPINE_VERSION} may be limited"
        log "Recommended Alpine versions: 3.6 - 3.20"
    fi
}

check_compatibility

BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)

echo "========================================="
echo "  Building Alpine ${ALPINE_VERSION} with glibc ${GLIBC_VERSION}"
echo "========================================="

# 构建基础版
docker build -f "${WORK_DIR}/glibc.Dockerfile" \
    -t tekintian/alpine-glibc:${ALPINE_VERSION}-glibc-${GLIBC_VERSION} \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg GLIBC_VERSION="${GLIBC_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg ENVSUBST_VERSION="2.2.0" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    "${WORK_DIR}"

echo "✅ Build complete: tekintian/alpine-glibc:${ALPINE_VERSION}-glibc-${GLIBC_VERSION}"

# 测试
echo "🧪 Testing..."
if docker run --rm tekintian/alpine-glibc:${ALPINE_VERSION}-glibc-${GLIBC_VERSION} sh -c '/usr/glibc-compat/bin/ldd --version && which envsubst' 2>/dev/null; then
    echo "✅ glibc and envsubst working!"
else
    echo "⚠️  Some features may not be available"
fi

# 推送
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    echo ""
    smart_push "alpine-glibc" "${ALPINE_VERSION}-glibc-${GLIBC_VERSION}" "false"
    cleanup_tags "alpine-glibc" "${ALPINE_VERSION}-glibc-${GLIBC_VERSION}"
fi

echo ""
echo "========================================="
echo "  ✅ Alpine ${ALPINE_VERSION} with glibc ${GLIBC_VERSION} complete!"
echo "========================================="
