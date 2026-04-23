#!/usr/bin/env bash
set -euo pipefail

# ========================= 禁用 BuildKit（使用传统构建器）=========================
export DOCKER_BUILDKIT=0
export COMPOSE_DOCKER_CLI_BUILD=0

# ========================= 引入通用推送库 =========================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/scripts/push-lib.sh"

# ========================= 语言及版本配置项 =========================
ALPINE_VERSION="3.20"
PYTHON_VERSION="3.11.15"

# APK 软件源 dl-cdn.alpinelinux.org（可改为国内镜像加速）,
# 如：mirrors.aliyun.com, mirrors.tuna.tsinghua.edu.cn, mirrors.ustc.edu.cn
APK_MIRROR="mirrors.ustc.edu.cn"

BUILD_DATE=$(date -u +"%Y-%m-%dT%H:%M:%SZ")


PYTHON_MAIN_VER="$(echo "${PYTHON_VERSION}" | cut -d. -f1,2)"

echo "PYTHON_MAIN_VER=${PYTHON_MAIN_VER}"

docker build \
    -t test \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg PYTHON_VERSION="${PYTHON_VERSION}" \
    --build-arg PYTHON_MAIN_VER="${PYTHON_MAIN_VER}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    -f Dockerfile .
