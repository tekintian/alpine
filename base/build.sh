#!/bin/sh
# @Author: Tekin Tian
# @Date:   2022-11-06 10:44:54
# @Last Modified by: tekintian
# @Last Modified time: 2024-12-23 10:07:28
# https://github.com/tekintian/alpine

# 出错立即退出
set -eu

# 脚本所在目录
WORK_DIR=$(cd "$(dirname "$0")"; pwd)
SCRIPTS_DIR="$(cd "${WORK_DIR}/../scripts"; pwd)"

# 加载通用推送库
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    . "${SCRIPTS_DIR}/push-lib.sh"
else
    echo "❌ Error: push-lib.sh not found"
    exit 1
fi

# 接收版本参数，无参数则默认 3.20
ALPINE_VERSION="${1:-3.20}"

# 构建时间
BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)

# APK 软件源 dl-cdn.alpinelinux.org（可改为国内镜像加速）,
# 如：mirrors.aliyun.com, mirrors.tuna.tsinghua.edu.cn, mirrors.ustc.edu.cn
APK_MIRROR="dl-cdn.alpinelinux.org"

# ====================== 构建镜像 ======================
echo "==> 开始构建 Alpine $ALPINE_VERSION 镜像..."
docker build -f "${WORK_DIR}/Dockerfile" \
    -t tekintian/alpine:"${ALPINE_VERSION}" \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    --build-arg ENVSUBST_VERSION="2.2.0" \
    "${WORK_DIR}"

echo "✅ Alpine $ALPINE_VERSION 镜像构建完成！"

# ====================== 智能推送 ======================
# 判断是否为最新版本（添加错误处理）
IS_LATEST=$(is_latest_version "$ALPINE_VERSION" 2>/dev/null || echo "false")

echo ""
echo "📋 版本信息: $ALPINE_VERSION (is_latest: $IS_LATEST)"
echo ""

# 使用通用推送函数（即使推送失败也不中断脚本）
if smart_push "alpine" "${ALPINE_VERSION}" "${IS_LATEST}"; then
    echo "✅ 推送成功"
else
    echo "⚠️  推送失败，但镜像已本地构建完成"
fi

# 清理临时标签
cleanup_tags "alpine" "${ALPINE_VERSION}"

echo ""
echo "========================================="
echo "  ✅ Alpine $ALPINE_VERSION 构建 + 推送全部完成！"
if [ "$IS_LATEST" = "true" ]; then
    echo "  🏷️  已标记为 latest 版本"
fi
echo "========================================="