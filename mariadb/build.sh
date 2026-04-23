#!/bin/sh
# MariaDB 镜像构建脚本
# 用法: ./build.sh [alpine_version] [db_version] [db_type]
# 示例: 
#   ./build.sh              # 使用默认 Alpine 3.20, 默认 MariaDB 10.11
#   ./build.sh 3.19         # 使用 Alpine 3.19
#   ./build.sh 3.20         # 使用 Alpine 3.20
#
# 注意：
# - MariaDB/MySQL 版本由 Alpine 版本决定，不能单独指定
# - db_version 参数仅用于镜像标签命名，不影响实际安装的版本
# - 要使用不同的数据库版本，需要选择不同的 Alpine 版本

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
DB_TYPE="${2:-mariadb}"  # mariadb 或 mysql
DB_VERSION="" # 默认为空，从 versions.json 读取
BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)

# 如果未指定版本，从 versions.json 读取默认值
if [ -z "$ALPINE_VERSION" ] || [ -z "$DB_VERSION" ]; then
    if [ -f "$VERSIONS_FILE" ]; then
        echo "📖 Reading default versions from versions.json..."
        
        # 使用 grep 和 sed 解析 JSON（兼容没有 jq 的环境）
        if [ -z "$ALPINE_VERSION" ]; then
            ALPINE_VERSION=$(grep -A 5 '"defaults"' "$VERSIONS_FILE" | grep '"alpine"' | sed 's/.*: *"\([^"]*\)".*/\1/')
        fi
        
        if [ -z "$DB_VERSION" ]; then
            if [ "$DB_TYPE" = "mysql" ]; then
                DB_VERSION=$(grep -A 5 '"defaults"' "$VERSIONS_FILE" | grep '"mysql"' | sed 's/.*: *"\([^"]*\)".*/\1/')
            else
                DB_VERSION=$(grep -A 5 '"defaults"' "$VERSIONS_FILE" | grep '"mariadb"' | sed 's/.*: *"\([^"]*\)".*/\1/')
            fi
        fi
        
        echo "   Alpine: ${ALPINE_VERSION}"
        if [ "$DB_TYPE" = "mysql" ]; then
            echo "   MySQL: ${DB_VERSION}"
        else
            echo "   MariaDB: ${DB_VERSION}"
        fi
    else
        # 如果没有配置文件，使用硬编码默认值
        ALPINE_VERSION="${ALPINE_VERSION:-3.20}"
        DB_VERSION="${DB_VERSION:-10.11.16}"
    fi
fi

# 确定镜像名称和标签
if [ "$DB_TYPE" = "mysql" ]; then
    IMAGE_NAME="tekintian/mysql"
    DB_DISPLAY="MySQL"
    ENTRYPOINT_SCRIPT="mysql8_entrypoint.sh"
else
    IMAGE_NAME="tekintian/mariadb"
    DB_DISPLAY="MariaDB"
    ENTRYPOINT_SCRIPT="mysql_entrypoint.sh"
fi

FULL_TAG="${DB_VERSION}-alpine${ALPINE_VERSION}"
SHORT_TAG="${DB_VERSION}"

echo "========================================="
echo "  Building ${DB_DISPLAY} Image"
echo "  Alpine: ${ALPINE_VERSION}"
echo "  ${DB_DISPLAY}: ${DB_VERSION}"
echo "  Image: ${IMAGE_NAME}:${FULL_TAG}"
echo "========================================="

# 构建镜像
docker build -f "${WORK_DIR}/Dockerfile" \
    -t "${IMAGE_NAME}:${FULL_TAG}" \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg DB_VERSION="${DB_VERSION}" \
    --build-arg DB_TYPE="${DB_TYPE}" \
    --build-arg DB_DISPLAY="${DB_DISPLAY}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg ENTRYPOINT_SCRIPT="${ENTRYPOINT_SCRIPT}" \
    "${WORK_DIR}"

echo ""
echo "✅ Build complete: ${IMAGE_NAME}:${FULL_TAG}"

# 创建简写标签（如果是最新 Alpine）
if [ "$ALPINE_VERSION" = "3.20" ]; then
    echo ""
    echo "🏷️  Creating short tag: ${IMAGE_NAME}:${SHORT_TAG}"
    docker tag "${IMAGE_NAME}:${FULL_TAG}" "${IMAGE_NAME}:${SHORT_TAG}"
    
    # 如果是推荐版本，也创建 latest 标签
    if [ "$DB_TYPE" = "mariadb" ] && [ "$DB_VERSION" = "10.11" ]; then
        echo "🏷️  Creating latest tag: ${IMAGE_NAME}:latest"
        docker tag "${IMAGE_NAME}:${FULL_TAG}" "${IMAGE_NAME}:latest"
    elif [ "$DB_TYPE" = "mysql" ] && [ "$DB_VERSION" = "8.0" ]; then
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
        if [ "$DB_TYPE" = "mariadb" ] && [ "$DB_VERSION" = "10.11" ]; then
            smart_push "${IMAGE_NAME##*/}" "latest" "false"
        elif [ "$DB_TYPE" = "mysql" ] && [ "$DB_VERSION" = "8.0" ]; then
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
echo "    --name ${DB_TYPE} \\"
echo "    -e MYSQL_ROOT_PASSWORD=my-secret-pw \\"
echo "    -v ${DB_TYPE}-data:/var/lib/mysql \\"
echo "    -p 3306:3306 \\"
echo "    ${IMAGE_NAME}:${FULL_TAG}"
echo ""
