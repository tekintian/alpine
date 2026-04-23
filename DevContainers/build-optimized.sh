#!/usr/bin/env bash
# DevContainers 构建脚本 - 优化版
# 支持通过预设或自定义参数构建不同配置的开发容器

set -euo pipefail

# ========================= 禁用 BuildKit（使用传统构建器）=========================
export DOCKER_BUILDKIT=0
export COMPOSE_DOCKER_CLI_BUILD=0

# ========================= 引入通用推送库 =========================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/scripts/push-lib.sh"

WORK_DIR="${SCRIPT_DIR}"

# APK 软件源 dl-cdn.alpinelinux.org（可改为国内镜像加速）,
# 如：mirrors.aliyun.com, mirrors.tuna.tsinghua.edu.cn, mirrors.ustc.edu.cn
# APK_MIRROR="mirrors.ustc.edu.cn"
APK_MIRROR="dl-cdn.alpinelinux.org"

# ========================= 预设配置 =========================
# 使用方式: ./build.sh --preset modern

PRESET="${1:-}"

case "$PRESET" in
    --preset|preset)
        PRESET_NAME="${2:-modern}"
        ;;
    *)
        PRESET_NAME="custom"
        ;;
esac

# 加载预设或自定义配置
case "$PRESET_NAME" in
    modern)
        echo "📦 使用预设: modern (现代开发环境)"
        ALPINE_VERSION="3.20"
        NODE_VERSION="20.20.2"
        PYTHON_VERSION="3.11.15"
        GO_VERSION="1.22.5"
        INSTALL_NODE="y"
        INSTALL_PYTHON="y"
        INSTALL_PYTHON2="n"
        INSTALL_GO="y"
        INSTALL_RUST="n"
        INSTALL_CSHARP="n"
        ;;
    
    legacy)
        echo "📦 使用预设: legacy (兼容旧项目)"
        ALPINE_VERSION="3.16"
        NODE_VERSION="16.20.2"
        PYTHON_VERSION="3.9.25"
        GO_VERSION="1.20.14"
        INSTALL_NODE="y"
        INSTALL_PYTHON="y"
        INSTALL_PYTHON2="y"
        INSTALL_GO="n"
        INSTALL_RUST="n"
        INSTALL_CSHARP="n"
        echo "⚠️  注意: 包含 Python 2.7 (已停止支持)"
        ;;
    
    minimal)
        echo "📦 使用预设: minimal (最小化环境)"
        ALPINE_VERSION="3.20"
        NODE_VERSION="20.20.2"
        PYTHON_VERSION="3.11.15"
        GO_VERSION="1.22.5"
        INSTALL_NODE="n"
        INSTALL_PYTHON="n"
        INSTALL_PYTHON2="n"
        INSTALL_GO="n"
        INSTALL_RUST="n"
        INSTALL_CSHARP="n"
        ;;
    
    full)
        echo "📦 使用预设: full (全功能环境)"
        ALPINE_VERSION="3.20"
        NODE_VERSION="20.20.2"
        PYTHON_VERSION="3.11.15"
        GO_VERSION="1.22.5"
        INSTALL_NODE="y"
        INSTALL_PYTHON="y"
        INSTALL_PYTHON2="y"
        INSTALL_GO="y"
        INSTALL_RUST="y"
        INSTALL_CSHARP="y"
        ;;
    
    custom)
        # 使用文件中的自定义配置
        echo "📦 使用自定义配置"
        ALPINE_VERSION="3.20"
        NODE_VERSION="20.20.2"
        PYTHON_VERSION="3.11.15"
        GO_VERSION="1.22.5"
        INSTALL_NODE="y"
        INSTALL_PYTHON="y"
        INSTALL_PYTHON2="n"
        INSTALL_GO="y"
        INSTALL_RUST="n"
        INSTALL_CSHARP="n"
        ;;
    
    *)
        echo "❌ 未知预设: $PRESET_NAME"
        echo "可用预设: modern, legacy, minimal, full"
        exit 1
        ;;
esac

# ========================= 动态生成镜像 Tag =========================
# 镜像名称（不含仓库前缀）
IMAGE_NAME="alpine-dev"

# 生成版本标签
TAG_PARTS="dev-${PRESET_NAME}"
[ "${INSTALL_NODE}" = "y" ]    && TAG_PARTS="${TAG_PARTS}-node"
[ "${INSTALL_PYTHON}" = "y" ]  && TAG_PARTS="${TAG_PARTS}-py"
[ "${INSTALL_PYTHON2}" = "y" ] && TAG_PARTS="${TAG_PARTS}-py2"
[ "${INSTALL_GO}" = "y" ]      && TAG_PARTS="${TAG_PARTS}-go"
[ "${INSTALL_RUST}" = "y" ]    && TAG_PARTS="${TAG_PARTS}-rust"
[ "${INSTALL_CSHARP}" = "y" ]  && TAG_PARTS="${TAG_PARTS}-csharp"

IMAGE_VERSION="${TAG_PARTS}"
BUILD_DATE=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
DEV_VERSION="${IMAGE_VERSION}"

# ========================= 构建信息 =========================
echo -e "\n\033[1;34m=====================================================\033[0m"
echo -e "\033[1;32m      Alpine DevContainer 构建 + 推送\033[0m"
echo -e "\033[1;34m=====================================================\033[0m"
echo "📦 预设配置:  ${PRESET_NAME}"
echo "🏷️  版本标签:  ${IMAGE_VERSION}"
echo "🟢 Alpine:    ${ALPINE_VERSION}"
echo "🐍 Python 3:  ${INSTALL_PYTHON} (${PYTHON_VERSION})"
echo "🐍 Python 2:  ${INSTALL_PYTHON2}"
echo "🟢 Node.js:   ${INSTALL_NODE} (${NODE_VERSION})"
echo "🐹 Go:        ${INSTALL_GO} (${GO_VERSION})"
echo "🦀 Rust:      ${INSTALL_RUST}"
echo "🟣 C#:        ${INSTALL_CSHARP}"
echo "---------------------------------------------"
echo -e "\033[1;34m=====================================================\033[0m"
echo ""

# ========================= 构建镜像 =========================
echo -e "\033[1;32m🔨 开始构建...\033[0m"

# 源镜像（Docker Hub 格式）
SOURCE_IMAGE="${DOCKER_HUB_USER}/${IMAGE_NAME}:${IMAGE_VERSION}"

PYTHON_MAIN_VER="$(echo "${PYTHON_VERSION}" | cut -d. -f1,2)"

docker build \
    -t "${SOURCE_IMAGE}" \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg PYTHON_VERSION="${PYTHON_VERSION}" \
    --build-arg PYTHON_MAIN_VER="${PYTHON_MAIN_VER}" \
    --build-arg NODE_VERSION="${NODE_VERSION}" \
    --build-arg GO_VERSION="${GO_VERSION}" \
    --build-arg INSTALL_NODE="${INSTALL_NODE}" \
    --build-arg INSTALL_PYTHON="${INSTALL_PYTHON}" \
    --build-arg INSTALL_PYTHON2="${INSTALL_PYTHON2}" \
    --build-arg INSTALL_GO="${INSTALL_GO}" \
    --build-arg INSTALL_RUST="${INSTALL_RUST}" \
    --build-arg INSTALL_CSHARP="${INSTALL_CSHARP}" \
    --build-arg DISABLE_PYTHON_TESTS="y" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg DEV_VERSION="${DEV_VERSION}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    -f Dockerfile .

echo -e "\n\033[1;32m✅ 构建完成！\033[0m"

# ========================= 推送镜像（使用通用推送库）=========================
# DevContainer 不使用 latest 标签，因为每个配置都是独立的
smart_push "${IMAGE_NAME}" "${IMAGE_VERSION}" "false"

# ========================= 完成 =========================
echo -e "\n\033[1;32m✅ 构建、推送完成！\033[0m"
echo ""
echo "📦 镜像信息:"
echo "   预设: ${PRESET_NAME}"
echo "   名称: ${IMAGE_NAME}"
echo "   版本: ${IMAGE_VERSION}"
echo ""
echo "💡 提示:"
echo "   - 本地保留: ${SOURCE_IMAGE}"
echo "   - 已推送到: GHCR + 阿里云"
echo ""
