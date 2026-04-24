#!/bin/sh
# OpenJDK 通用构建脚本
# 用法: ./build.sh [alpine_version] [jdk_type]
# 示例: 
#   ./build.sh 3.20        # 使用默认 jre-base
#   ./build.sh 3.20 -jre   # 明确指定 jre
#   ./build.sh 3.20 -jdk   # 使用完整 JDK

set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
SCRIPTS_DIR="$(cd "${WORK_DIR}/../../scripts"; pwd)"

# 加载推送库
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    . "${SCRIPTS_DIR}/push-lib.sh"
else
    echo "⚠️  Warning: push-lib.sh not found, using basic push logic"
fi

# 检测 JDK 版本（从目录名）
JDK_VERSION=$(basename "$WORK_DIR")

# 接收参数
ALPINE_VERSION="${1:-3.20}"
JDK_TYPE="${2:--jre}"  # -jre 或 -jdk

# APK 软件源 dl-cdn.alpinelinux.org（可改为国内镜像加速）,
# 如：mirrors.aliyun.com, mirrors.tuna.tsinghua.edu.cn, mirrors.ustc.edu.cn
APK_MIRROR="dl-cdn.alpinelinux.org"
# APK_MIRROR="mirrors.ustc.edu.cn"

# 设置 JDK 名称和 JAVA_HOME
case "$JDK_TYPE" in
    -jre)
        JDK_NAME="openjdk${JDK_VERSION}-jre-base"
        JAVA_HOME="/usr/lib/jvm/java-1.${JDK_VERSION}-openjdk/jre"
        ;;
    -jdk)
        JDK_NAME="openjdk${JDK_VERSION}-jdk"
        JAVA_HOME="/usr/lib/jvm/java-1.${JDK_VERSION}-openjdk"
        ;;
    *)
        echo "❌ Error: Invalid JDK type. Use -jre or -jdk"
        exit 1
        ;;
esac

BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)
ENVSUBST_VERSION="2.2.0"

echo "========================================="
echo "  Building OpenJDK ${JDK_VERSION} (${JDK_TYPE})"
echo "  Alpine: ${ALPINE_VERSION}"
echo "  Package: ${JDK_NAME}"
echo "========================================="

# 构建镜像
docker build -f "${WORK_DIR}/Dockerfile" \
    -t tekintian/alpine-openjdk:${ALPINE_VERSION}-${JDK_NAME} \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg JDK_NAME="${JDK_NAME}" \
    --build-arg JAVA_HOME="${JAVA_HOME}" \
    --build-arg ENVSUBST_VERSION="${ENVSUBST_VERSION}" \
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
echo "  ✅ OpenJDK ${JDK_NAME}-${JAVA_VER} build complete!"
echo "========================================="
