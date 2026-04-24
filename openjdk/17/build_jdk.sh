#!/bin/sh
# OpenJDK 17 JDK 构建脚本
# 用法: ./build_jdk.sh [alpine_version]

set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
SCRIPTS_DIR="$(cd "${WORK_DIR}/../../scripts"; pwd)"

# 加载推送库
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    . "${SCRIPTS_DIR}/push-lib.sh"
else
    echo "⚠️  Warning: push-lib.sh not found, using basic push logic"
fi

# 接收版本参数
ALPINE_VERSION="${1:-3.20}"

BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)
JDK_NAME="openjdk17-jdk"
JAVA_HOME="/usr/lib/jvm/java-17-openjdk"
APK_MIRROR="dl-cdn.alpinelinux.org"

echo "========================================="
echo "  Building OpenJDK 17 JDK"
echo "  Alpine: ${ALPINE_VERSION}"
echo "  Package: ${JDK_NAME}"
echo "========================================="

# 构建镜像
docker build -f "${WORK_DIR}/jdk.Dockerfile" \
    -t tekintian/alpine-openjdk:${ALPINE_VERSION}-${JDK_NAME} \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg JDK_NAME="${JDK_NAME}" \
    --build-arg JAVA_HOME="${JAVA_HOME}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    "${WORK_DIR}"

echo ""
echo "✅ Build complete: tekintian/alpine-openjdk:${ALPINE_VERSION}-${JDK_NAME}"

# 测试并获取 Java 版本号
echo ""
echo "🧪 Testing..."
if docker run --rm tekintian/alpine-openjdk:${ALPINE_VERSION}-${JDK_NAME} java -version 2>&1 | grep -q "version"; then
    echo "✅ Java is working!"
    
    # 获取 Java 版本号
    JAVA_VER=$(docker run --rm tekintian/alpine-openjdk:${ALPINE_VERSION}-${JDK_NAME} java -version 2>&1 | grep "version" | cut -d'"' -f2)
    echo "   Version: ${JAVA_VER}"
    
    # 创建带真实 Java 版本号的标签
    FULL_TAG="${ALPINE_VERSION}-${JDK_NAME}-${JAVA_VER}"
    docker tag tekintian/alpine-openjdk:${ALPINE_VERSION}-${JDK_NAME} tekintian/alpine-openjdk:${FULL_TAG}
    echo "   Tagged: ${FULL_TAG}"
else
    echo "❌ Java test failed"
    exit 1
fi

# 推送
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    echo ""
    # 推送带真实 Java 版本号的标签
    smart_push "alpine-openjdk" "${FULL_TAG}" "false"
    # 清理临时标签
    cleanup_tags "alpine-openjdk" "${FULL_TAG}"
fi

echo ""
echo "========================================="
echo "  ✅ OpenJDK 17 JDK-${JAVA_VER} build complete!"
echo "========================================="

