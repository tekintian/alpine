#!/bin/sh
# 测试 get_latest_alpine_version 函数

set -eu

SCRIPTS_DIR="$(cd "$(dirname "$0")"; pwd)"
. "${SCRIPTS_DIR}/push-lib.sh"

echo "========================================="
echo "  Testing get_latest_alpine_version()"
echo "========================================="
echo ""

# 第一次调用（会从网络获取）
echo "🔄 First call (fetching from network)..."
VERSION1=$(get_latest_alpine_version)
echo "✅ Version: ${VERSION1}"
echo ""

# 第二次调用（应该从缓存读取）
echo "🔄 Second call (should use cache)..."
VERSION2=$(get_latest_alpine_version)
echo "✅ Version: ${VERSION2}"
echo ""

# 验证两次结果一致
if [ "$VERSION1" = "$VERSION2" ]; then
    echo "✅ Cache working correctly!"
else
    echo "❌ Cache not working!"
    exit 1
fi

echo ""
echo "========================================="
echo "  Testing is_latest_version()"
echo "========================================="
echo ""

# 测试最新版本
echo "🔄 Testing latest version (${VERSION1})..."
IS_LATEST=$(is_latest_version "$VERSION1")
echo "   is_latest_version(${VERSION1}) = ${IS_LATEST}"
if [ "$IS_LATEST" = "true" ]; then
    echo "   ✅ Correctly identified as latest"
else
    echo "   ❌ Should be latest!"
fi
echo ""

# 测试旧版本
echo "🔄 Testing old version (3.20)..."
IS_LATEST=$(is_latest_version "3.20")
echo "   is_latest_version(3.20) = ${IS_LATEST}"
if [ "$IS_LATEST" = "false" ]; then
    echo "   ✅ Correctly identified as not latest"
else
    echo "   ❌ Should not be latest!"
fi
echo ""

# 显示缓存文件
CACHE_FILE="/tmp/alpine-latest-version.cache"
if [ -f "$CACHE_FILE" ]; then
    echo "📄 Cache file: ${CACHE_FILE}"
    echo "   Content: $(cat $CACHE_FILE)"
    echo "   Modified: $(stat -f %m "$CACHE_FILE" 2>/dev/null || stat -c %Y "$CACHE_FILE" 2>/dev/null)"
    echo "   Current time: $(date +%s)"
fi

echo ""
echo "========================================="
echo "  Test Complete!"
echo "========================================="
