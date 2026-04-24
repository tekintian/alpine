#!/usr/bin/env bash
set -euo pipefail

# ========================= 禁用 BuildKit（使用传统构建器）=========================
export DOCKER_BUILDKIT=0
export COMPOSE_DOCKER_CLI_BUILD=0

WORK_DIR=$(cd "$(dirname "$0")"; pwd)

echo "working dir: ${WORK_DIR}"

# ========================= 引入通用推送库 =========================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/scripts/push-lib.sh"

# ========================= 语言及版本配置项 =========================
ALPINE_VERSION="3.15" # 3.23, 3.20, 3.19, 3.18
PYTHON_VERSION="3.10.20" # 3.14.4,3.13.13, 3.12.13, 3.11.15, 3.10.20, 3.9.25
PYTHON2_VERSION="2.7.18" # 2.7.18
NODE_VERSION="8.17.0" # 最新版本25.9.0 ,可选:20.20.2, 18.20.8, 16.20.2, 12.22.12, 8.17.0
GO_VERSION="1.24.12" # 1.25.7, 1.24.12, 1.23.18, 1.22.12


# 开关选项 (y 安装, n 不安装)
INSTALL_NODE="y"
INSTALL_PYTHON="n"
INSTALL_PYTHON2="y"
INSTALL_GO="y"
INSTALL_RUST="y"
INSTALL_CSHARP="n"

# Python 编译选项
DISABLE_PYTHON_TESTS="y"

# APK 软件源 dl-cdn.alpinelinux.org（可改为国内镜像加速）,
# 如：mirrors.aliyun.com, mirrors.tuna.tsinghua.edu.cn, mirrors.ustc.edu.cn
APK_MIRROR="dl-cdn.alpinelinux.org"
# APK_MIRROR="mirrors.ustc.edu.cn"

# ========================= 动态生成镜像 Tag =========================
# 镜像名称（不含仓库前缀）
IMAGE_NAME="alpine-dev"

# 生成版本标签
TAG_PARTS="${ALPINE_VERSION}"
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
echo -e "\033[1;34m=====================================================\033[0m"
echo -e "\033[1;32m      Alpine DevContainer 构建 + 推送\033[0m"
echo -e "\033[1;34m=====================================================\033[0m"
echo "📦 镜像名称:  ${IMAGE_NAME}"
echo "🏷️  版本标签:  ${IMAGE_VERSION}"
echo "🟢 Alpine:    ${ALPINE_VERSION}"
echo "🐍 Python 3:  ${INSTALL_PYTHON} (${PYTHON_VERSION})"
echo "🐍 Python 2:  ${INSTALL_PYTHON2} (${PYTHON2_VERSION})"
echo "🟢 Node.js:   ${INSTALL_NODE} (${NODE_VERSION})"
echo "🐹 Go:        ${INSTALL_GO} (${GO_VERSION})"
echo "🦀 Rust:      ${INSTALL_RUST}"
echo "🟣 C#:        ${INSTALL_CSHARP}"
echo "---------------------------------------------"
echo -e "\033[1;34m=====================================================\033[0m"
echo ""

# ========================= 1. 构建镜像 =========================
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
    --build-arg DISABLE_PYTHON_TESTS="${DISABLE_PYTHON_TESTS}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg DEV_VERSION="${DEV_VERSION}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    -f ${WORK_DIR}/Dockerfile ${WORK_DIR}

echo -e "\n\033[1;32m✅ 构建完成！\033[0m"

# ========================= 2. 推送镜像（使用通用推送库）=========================
# DevContainer 不使用 latest 标签，因为每个配置都是独立的
smart_push "${IMAGE_NAME}" "${IMAGE_VERSION}" "false"

# ========================= 完成 =========================
echo -e "\n\033[1;32m✅ 构建、推送完成！\033[0m"
echo ""
echo "📦 镜像信息:"
echo "   名称: ${IMAGE_NAME}"
echo "   版本: ${IMAGE_VERSION}"
echo ""
echo "💡 提示:"
echo "   - 本地保留: ${SOURCE_IMAGE}"
echo "   - 已推送到: GHCR + 阿里云"
