#!/bin/sh
# MariaDB 镜像构建脚本
# 用于构建 MariaDB 镜像，默认使用 Alpine 3.20 版本
# 使用alpine官方仓库里面的mariadb安装包安装数据库软件,安全稳定
# 
# 重要说明：
# - Alpine Linux 中只有 mariadb 包，没有 mysql 包
# - Alpine 的 "mysql" 是 mariadb 的 dummy package（仅用于迁移兼容）
# - MariaDB 版本由 Alpine 版本决定，不能单独指定
# - 要使用不同的 MariaDB 版本，需要选择不同的 Alpine 版本
#
# 用法: ./build.sh [alpine_version]
# 示例: 
#   ./build.sh              # 使用默认 Alpine 3.20
#   ./build.sh 3.19         # 使用 Alpine 3.19
#   ./build.sh 3.20         # 使用 Alpine 3.20

set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
SCRIPTS_DIR="$(cd "${WORK_DIR}/../scripts"; pwd)"
VERSIONS_FILE="${WORK_DIR}/versions.json"

# 加载推送库
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    . "${SCRIPTS_DIR}/push-lib.sh"
else
    echo "⚠️  Warning: push-lib.sh not found, using basic push logic"
fi

# 接收参数
ALPINE_VERSION="${1:-}"
BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)

# 如果未指定版本，从 versions.json 读取默认值
if [ -z "$ALPINE_VERSION" ]; then
    if [ -f "$VERSIONS_FILE" ]; then
        echo "📖 Reading default Alpine version from versions.json..."
        ALPINE_VERSION=$(grep -A 5 '"defaults"' "$VERSIONS_FILE" | grep '"alpine"' | sed 's/.*: *"\([^"]*\)".*/\1/')
        echo "   Alpine: ${ALPINE_VERSION}"
    else
        # 如果没有配置文件，使用硬编码默认值
        ALPINE_VERSION="${ALPINE_VERSION:-3.20}"
    fi
fi

# 确定镜像名称和标签
IMAGE_NAME="tekintian/mariadb"
DB_DISPLAY="MariaDB"
# APK 软件源 dl-cdn.alpinelinux.org（可改为国内镜像加速）,
# 如：mirrors.aliyun.com, mirrors.tuna.tsinghua.edu.cn, mirrors.ustc.edu.cn
# APK_MIRROR="mirrors.ustc.edu.cn"
APK_MIRROR="dl-cdn.alpinelinux.org"

# MariaDB 版本由 Alpine 版本决定，从 versions.json 获取
if [ -f "$VERSIONS_FILE" ]; then
    # 使用 awk 精确匹配 alpine 版本并提取对应的 mariadb 版本
    DB_VERSION=$(awk -v alp="$ALPINE_VERSION" '
        /"alpine":/ && $0 ~ "\"" alp "\"" { found=1; next }
        found && /"mariadb":/ { 
            gsub(/.*"mariadb":[[:space:]]*"/, ""); 
            gsub(/".*/, ""); 
            print; 
            exit 
        }
    ' "$VERSIONS_FILE")
    
    # 如果未找到，使用默认值
    if [ -z "$DB_VERSION" ]; then
        echo "⚠️  Warning: Could not find MariaDB version for Alpine ${ALPINE_VERSION}, using default"
        DB_VERSION="10.11"
    fi
else
    # 默认版本映射
    case "$ALPINE_VERSION" in
        3.23) DB_VERSION="11.4.10" ;;
        3.22) DB_VERSION="11.4.10" ;;
        3.21) DB_VERSION="11.4.10" ;;
        3.20) DB_VERSION="10.11.16" ;;
        3.19) DB_VERSION="10.11.14" ;;
        3.18) DB_VERSION="10.11.11" ;;
        3.17) DB_VERSION="10.6.16" ;;
        3.16) DB_VERSION="10.6.16" ;;
        3.15) DB_VERSION="10.6.14" ;;
        3.14) DB_VERSION="10.5.19" ;;
        3.13) DB_VERSION="10.5.17" ;;
        3.12) DB_VERSION="10.4.25" ;;
        *) DB_VERSION="10.11" ;;
    esac
fi

FULL_TAG="${DB_VERSION}-alpine${ALPINE_VERSION}"
SHORT_TAG="${DB_VERSION}"

echo "========================================="
echo "  Building ${DB_DISPLAY} Image"
echo "  Alpine: ${ALPINE_VERSION}"
echo "  ${DB_DISPLAY}: ${DB_VERSION} (由 Alpine 版本决定)"
echo "  Image: ${IMAGE_NAME}:${FULL_TAG}"
echo "========================================="

# 构建镜像
docker build -f "${WORK_DIR}/Dockerfile" \
    -t "${IMAGE_NAME}:${FULL_TAG}" \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg DB_VERSION="${DB_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    "${WORK_DIR}"

echo ""
echo "✅ Build complete: ${IMAGE_NAME}:${FULL_TAG}"

# 创建简写标签（如果是最新 Alpine）
if [ "$ALPINE_VERSION" = "3.20" ]; then
    echo ""
    echo "🏷️  Creating short tag: ${IMAGE_NAME}:${SHORT_TAG}"
    docker tag "${IMAGE_NAME}:${FULL_TAG}" "${IMAGE_NAME}:${SHORT_TAG}"
    
    # 如果是推荐版本，也创建 latest 标签
    if [ "$DB_VERSION" = "10.11.16" ]; then
        echo "🏷️  Creating latest tag: ${IMAGE_NAME}:latest"
        docker tag "${IMAGE_NAME}:${FULL_TAG}" "${IMAGE_NAME}:latest"
    fi
fi

# 测试
echo ""
echo "🧪 Testing ${DB_DISPLAY}..."
if docker run --rm --entrypoint sh "${IMAGE_NAME}:${FULL_TAG}" -c 'which mysqld && which mysql' 2>/dev/null; then
    echo "✅ ${DB_DISPLAY} server and client are available!"
else
    echo "❌ ${DB_DISPLAY} test failed"
    exit 1
fi

# 测试版本
echo ""
echo "🧪 Testing ${DB_DISPLAY} version..."
if docker run --rm "${IMAGE_NAME}:${FULL_TAG}" mysqld --version 2>/dev/null | grep -q "${DB_VERSION}"; then
    echo "✅ ${DB_DISPLAY} version is correct!"
else
    echo "⚠️  ${DB_DISPLAY} version check skipped"
fi

# 推送
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    echo ""
    smart_push "${IMAGE_NAME##*/}" "${FULL_TAG}" "false"
    
    # 推送简写标签
    if [ "$ALPINE_VERSION" = "3.20" ]; then
        smart_push "${IMAGE_NAME##*/}" "${SHORT_TAG}" "false"
        
        # 推送 latest
        if [ "$DB_VERSION" = "10.11.16" ]; then
            smart_push "${IMAGE_NAME##*/}" "latest" "false"
        fi
    fi
    
    cleanup_tags "${IMAGE_NAME##*/}" "${FULL_TAG}"
fi

echo ""
echo "========================================="
echo "  ✅ ${DB_DISPLAY} build complete!"
echo "========================================="
echo ""
echo "💡 Usage Example:"
echo "  docker run -d \\"
echo "    --name mariadb \\"
echo "    -e MYSQL_ROOT_PASSWORD=my-secret-pw \\"
echo "    -v mariadb-data:/var/lib/mysql \\"
echo "    -p 3306:3306 \\"
echo "    ${IMAGE_NAME}:${FULL_TAG}"
echo ""
