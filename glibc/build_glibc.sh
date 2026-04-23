#!/bin/bash
# @Author: Tekin Tian
# @Date:   2022-11-06 10:44:54
# @Last Modified by:   Tekin Tian
# @Last Modified time: 2026-04-23 15:00:00
# 
# https://www.oracle.com/java/technologies/javase/javase8u211-later-archive-downloads.html
# 
# 用法:
#   ./build_glibc.sh [alpine_version] [glibc_version] [options]
#
# 选项:
#   --i18n          启用国际化支持 (glibc-i18n)
#   --help          显示帮助信息
#
# 示例:
#   ./build_glibc.sh 3.20 2.34-r0                    # 基础版 (Java 8 兼容)
#   ./build_glibc.sh 3.20 2.35-r1                    # 基础版 (最新版本)
#   ./build_glibc.sh 3.20 2.34-r0 --i18n             # 完整版 (Java 8 兼容) 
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

# 显示帮助信息
show_help() {
    echo "用法: ./build_glibc.sh [alpine_version] [glibc_version] [options]"
    echo ""
    echo "参数:"
    echo "  alpine_version   Alpine 版本 (默认: 3.20)"
    echo "  glibc_version    glibc 版本 (默认: 2.34-r0，支持 Java 8)"
    echo ""
    echo "选项:"
    echo "  --i18n           启用国际化支持 (glibc-i18n)"
    echo "  --help           显示此帮助信息"
    echo ""
    echo "示例:"
    echo "  ./build_glibc.sh 3.20 2.34-r0          # 基础版 (Java 8 兼容)"
    echo "  ./build_glibc.sh 3.20 2.35-r1          # 基础版 (最新版本)"
    echo "  ./build_glibc.sh 3.20 2.34-r0 --i18n   # 完整版 (Java 8 兼容)"
    exit 0
}

# 解析命令行参数
ENABLE_I18N="false"
POSITIONAL_ARGS=()

while [[ $# -gt 0 ]]; do
    case $1 in
        --i18n)
            ENABLE_I18N="true"
            shift
            ;;
        --help)
            show_help
            ;;
        *)
            POSITIONAL_ARGS+=("$1")
            shift
            ;;
    esac
done

# 设置位置参数
ALPINE_VERSION="${POSITIONAL_ARGS[0]:-3.20}"
GLIBC_VERSION="${POSITIONAL_ARGS[1]:-2.34-r0}"  # 默认使用支持 Java 8 的版本
# APK 软件源 dl-cdn.alpinelinux.org（可改为国内镜像加速）,
# 如：mirrors.aliyun.com, mirrors.tuna.tsinghua.edu.cn, mirrors.ustc.edu.cn
APK_MIRROR="dl-cdn.alpinelinux.org"
# APK_MIRROR="mirrors.ustc.edu.cn"

log "Building Alpine ${ALPINE_VERSION} with glibc ${GLIBC_VERSION} (I18N=${ENABLE_I18N})"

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

# 生成镜像标签后缀
TAG_SUFFIX="${ALPINE_VERSION}-glibc-${GLIBC_VERSION}"
if [ "${ENABLE_I18N}" = "true" ]; then
    TAG_SUFFIX="${TAG_SUFFIX}-i18n"
fi

echo "========================================="
echo "  Building Alpine ${ALPINE_VERSION} with glibc ${GLIBC_VERSION}"
echo "  I18N Support: ${ENABLE_I18N}"
echo "  Image Tag: tekintian/alpine-glibc:${TAG_SUFFIX}"
echo "========================================="

# 构建镜像
docker build -f "${WORK_DIR}/Dockerfile.unified" \
    -t tekintian/alpine-glibc:${TAG_SUFFIX} \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg GLIBC_VERSION="${GLIBC_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    --build-arg ENABLE_I18N="${ENABLE_I18N}" \
    "${WORK_DIR}"

echo "✅ Build complete: tekintian/alpine-glibc:${TAG_SUFFIX}"

# 测试
echo "🧪 Testing..."
TEST_CMD="/usr/glibc-compat/bin/ldd --version && which envsubst"
if docker run --rm tekintian/alpine-glibc:${TAG_SUFFIX} sh -c "${TEST_CMD}" 2>/dev/null; then
    echo "✅ glibc and envsubst working!"
    if [ "${ENABLE_I18N}" = "true" ]; then
        if docker run --rm tekintian/alpine-glibc:${TAG_SUFFIX} sh -c '/usr/glibc-compat/bin/locale -a | grep zh_CN' 2>/dev/null; then
            echo "✅ i18n (zh_CN.UTF-8) working!"
        else
            echo "⚠️  i18n may not be configured correctly"
        fi
    fi
else
    echo "⚠️  Some features may not be available"
fi

# 推送
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    echo ""
    smart_push "alpine-glibc" "${TAG_SUFFIX}" "false"
    cleanup_tags "alpine-glibc" "${TAG_SUFFIX}"
fi

echo ""
echo "========================================="
echo "  ✅ Alpine ${ALPINE_VERSION} with glibc ${GLIBC_VERSION} complete!"
echo "========================================="
