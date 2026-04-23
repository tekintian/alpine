#!/bin/bash
# DevContainers 构建参数验证脚本
# 用于验证 BUILD_DATE 和 DEV_VERSION 是否正确配置

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "========================================="
echo "  DevContainers 构建参数验证"
echo "========================================="
echo ""

# 检查 build.sh
echo "📋 检查 build.sh..."
if grep -q 'BUILD_DATE=$(date -u' "${SCRIPT_DIR}/build.sh"; then
    echo "   ✅ BUILD_DATE 已定义"
else
    echo "   ❌ BUILD_DATE 未定义"
    exit 1
fi

if grep -q 'DEV_VERSION=' "${SCRIPT_DIR}/build.sh"; then
    echo "   ✅ DEV_VERSION 已定义"
else
    echo "   ❌ DEV_VERSION 未定义"
    exit 1
fi

if grep -q '\-\-build-arg BUILD_DATE=' "${SCRIPT_DIR}/build.sh"; then
    echo "   ✅ BUILD_DATE 传递给 Docker"
else
    echo "   ❌ BUILD_DATE 未传递给 Docker"
    exit 1
fi

if grep -q '\-\-build-arg DEV_VERSION=' "${SCRIPT_DIR}/build.sh"; then
    echo "   ✅ DEV_VERSION 传递给 Docker"
else
    echo "   ❌ DEV_VERSION 未传递给 Docker"
    exit 1
fi

echo ""

# 检查 build-optimized.sh
echo "📋 检查 build-optimized.sh..."
if grep -q 'BUILD_DATE=$(date -u' "${SCRIPT_DIR}/build-optimized.sh"; then
    echo "   ✅ BUILD_DATE 已定义"
else
    echo "   ❌ BUILD_DATE 未定义"
    exit 1
fi

if grep -q 'DEV_VERSION=' "${SCRIPT_DIR}/build-optimized.sh"; then
    echo "   ✅ DEV_VERSION 已定义"
else
    echo "   ❌ DEV_VERSION 未定义"
    exit 1
fi

if grep -q '\-\-build-arg BUILD_DATE=' "${SCRIPT_DIR}/build-optimized.sh"; then
    echo "   ✅ BUILD_DATE 传递给 Docker"
else
    echo "   ❌ BUILD_DATE 未传递给 Docker"
    exit 1
fi

if grep -q '\-\-build-arg DEV_VERSION=' "${SCRIPT_DIR}/build-optimized.sh"; then
    echo "   ✅ DEV_VERSION 传递给 Docker"
else
    echo "   ❌ DEV_VERSION 未传递给 Docker"
    exit 1
fi

echo ""

# 检查 Dockerfile
echo "📋 检查 Dockerfile..."
if grep -q '^ARG BUILD_DATE' "${SCRIPT_DIR}/Dockerfile"; then
    echo "   ✅ Dockerfile 接收 BUILD_DATE"
else
    echo "   ❌ Dockerfile 未接收 BUILD_DATE"
    exit 1
fi

if grep -q '^ARG DEV_VERSION' "${SCRIPT_DIR}/Dockerfile"; then
    echo "   ✅ Dockerfile 接收 DEV_VERSION"
else
    echo "   ❌ Dockerfile 未接收 DEV_VERSION"
    exit 1
fi

if grep -q 'image.version=.*DEV_VERSION' "${SCRIPT_DIR}/Dockerfile"; then
    echo "   ✅ DEV_VERSION 用于 LABEL"
else
    echo "   ❌ DEV_VERSION 未用于 LABEL"
    exit 1
fi

if grep -q 'Build date:.*BUILD_DATE' "${SCRIPT_DIR}/Dockerfile"; then
    echo "   ✅ BUILD_DATE 用于 description"
else
    echo "   ❌ BUILD_DATE 未用于 description"
    exit 1
fi

echo ""
echo "========================================="
echo "  ✅ 所有检查通过！"
echo "========================================="
echo ""
echo "📊 配置摘要："
echo "   - BUILD_DATE: 动态生成（UTC 时间）"
echo "   - DEV_VERSION: 基于 IMAGE_VERSION"
echo "   - 两个构建脚本均已配置"
echo "   - Dockerfile 正确接收和使用"
echo ""
