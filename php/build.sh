#!/bin/bash
# @Author: Tekin Tian
# @Description: Optimized PHP build script with multi-stage Dockerfile
# @Usage: ./build.sh -v 8.2.30 -a 3.20 -e "redis,mongodb,swoole"
# @Usage: ./build.sh -v 8.2.30 -u http://192.168.2.8:8888/distributions/php-8.2.30.tar.xz

set -e

WORK_DIR="$(cd "$(dirname "$0")" >/dev/null 2>&1 && pwd)"
[ -d "${WORK_DIR}" ] || { echo "FATAL: no current dir (maybe running in zsh?)"; exit 1; }

cd "${WORK_DIR}"
# 默认参数
PHP_VERSION="8.2.30"
ALPINE_VERSION="3.20"
TAR_SHA256=""
# 默认本地镜像源, 服务启动命令： lmserver
LOCAL_MIRROR="http://192.168.2.8:8888"
# 默认扩展
PHP_EXTS="redis,mongodb,yaml,msgpack,amqp,rdkafka,openswoole,igbinary,protobuf,seaslog,zip,ds,yaconf,xdebug"
PHP_WORK_DIR="/var/www/html"

# ==================== 智能 TAG 生成策略 ====================
# 根据扩展列表自动生成版本标识符

# 定义扩展分类映射
declare -A EXT_CATEGORIES
EXT_CATEGORIES=(
    # AI/高性能计算（重量级扩展）
    ["swoole"]="ai"
    ["openswoole"]="ai"
    
    # 机器学习推理（重量级扩展）
    ["ort"]="ml"           # ONNX Runtime 推理引擎
    ["opencv"]="cv"        # OpenCV 计算机视觉
    
    # 向量数据库（重量级扩展）
    ["memvector"]="vector" # 内存向量数据库
    ["pgvector"]="vector"  # PostgreSQL 向量扩展
    ["sqlite-vec"]="vector" # SQLite 向量扩展
    
    # 消息队列（重量级扩展）
    ["rdkafka"]="mq"
    ["amqp"]="mq"
)

# 基础扩展列表（不体现在 TAG 中）
# redis, mysql, pgsql, mongodb, mysqli, pdo_mysql, pdo_pgsql, pdo_sqlite 等
# 这些是现代 PHP 应用的标配，作为基础能力默认提供

# 通用扩展列表（不体现在 TAG 中）
# redis, ds, igbinary, protobuf, yaml, msgpack, zip, seaslog, yaconf 等

# 提取关键扩展类别（去重）
generate_ext_signature() {
    local exts="$1"
    local categories=""
    
    # 将逗号分隔转为数组
    IFS=',' read -ra EXT_ARRAY <<< "$exts"
    
    for ext in "${EXT_ARRAY[@]}"; do
        if [[ -n "${EXT_CATEGORIES[$ext]}" ]]; then
            categories="${categories}${EXT_CATEGORIES[$ext]},"
        fi
    done
    
    # 去重并排序
    echo "$categories" | tr ',' '\n' | sort -u | grep -v '^$' | tr '\n' '-' | sed 's/-$//'
}

# 生成版本扩展标识
EXT_SIGNATURE=$(generate_ext_signature "$PHP_EXTS")
if [ -z "$EXT_SIGNATURE" ]; then
    VER_EXT="core"
else
    VER_EXT="$EXT_SIGNATURE"
fi

# 构建版本扩展；最终的tag为 ${PHP_VERSION}-${VER_EXT}-alpine-${ALPINE_VERSION}
# 例如：8.2.30-ai-mq-db-cache-alpine-3.20

# 导入公共构建工具库
SCRIPTS_DIR="$(cd "$(dirname "$0")/../scripts" >/dev/null 2>&1 && pwd)"
if [ -f "${SCRIPTS_DIR}/build-utils.sh" ]; then
    . "${SCRIPTS_DIR}/build-utils.sh"
fi
# ========================= 引入通用推送库 =========================
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    . "${SCRIPTS_DIR}/push-lib.sh"
fi

# 自动检测环境并设置 APK 镜像源（可被命令行参数覆盖）
if command -v get_apk_mirror > /dev/null 2>&1; then
    APK_MIRROR="${APK_MIRROR:-$(get_apk_mirror)}"
else
    # 如果工具库未加载，使用默认值
    APK_MIRROR="${APK_MIRROR:-mirrors.ustc.edu.cn}"
fi

# 解析命令行参数
while getopts ":v:a:s:l:e:m:w:" opt; do
    case $opt in
        v) PHP_VERSION="$OPTARG" ;;
        a) ALPINE_VERSION="$OPTARG" ;;
        s) TAR_SHA256="$OPTARG" ;;
        l) LOCAL_MIRROR="$OPTARG" ;;
        e) PHP_EXTS="$OPTARG" ;;
        m) APK_MIRROR="$OPTARG" ;;
        w) PHP_WORK_DIR="$OPTARG" ;;
        ?)
            echo "Unknown parameter: -$OPTARG"
            echo "Usage: $0 -v PHP_VERSION -a ALPINE_VERSION [-s SHA256] [-l LOCAL_MIRROR] [-e EXTENSIONS]"
            exit 1
            ;;
    esac
done

# 打印构建摘要（使用公共函数或默认输出）
if command -v print_build_summary > /dev/null 2>&1; then
    print_build_summary "$PHP_VERSION" "$ALPINE_VERSION" "$APK_MIRROR" "$PHP_EXTS"
else
    echo "========================================="
    echo "  Alpine PHP Optimized Build"
    echo "========================================="
    echo "PHP Version:    ${PHP_VERSION}"
    echo "Alpine Version: ${ALPINE_VERSION}"
    echo "Base Image:     ghcr.io/tekintian/alpine:${ALPINE_VERSION}-tse"
    echo "Extensions:     ${PHP_EXTS}"
    echo "APK Mirror:     ${APK_MIRROR}"
    echo "========================================="
    echo ""
    echo "Note: Base image includes envsubst, timezone, tini, su-exec"
    if [ -n "${LOCAL_MIRROR}" ]; then
        echo "Local Mirror:   ${LOCAL_MIRROR}"
    fi
    echo "========================================="
    echo ""
fi

echo "Checking PHP source availability..."
# The download function in Dockerfile will handle local mirror and fallback
# No need to check URL availability here
echo "✅ Build will use download() function with automatic mirror support"
echo ""

# 提取版本号信息
VERSION=$(echo "${PHP_VERSION}" | sed -e 's/+/-/g')
M_VER=$(echo "${PHP_VERSION}" | cut -d'.' -f1)
MS_VER="${M_VER}.$(echo "${PHP_VERSION}" | cut -d'.' -f2)"
# Smart tag with extension signature and Alpine version
TAG="${VERSION}-${VER_EXT}-alpine-${ALPINE_VERSION}"

BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)

echo "Building Docker image..."
echo "Tag: tekintian/php:${TAG}"
echo ""

# 删除旧镜像
docker rmi -f "tekintian/php:${TAG}" 2>/dev/null || true

# 构建镜像（不使用 BuildKit）
docker build \
    -f "${WORK_DIR}/Dockerfile.optimized" \
    -t "tekintian/php:${TAG}" \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg PHP_VERSION="${PHP_VERSION}" \
    --build-arg TAR_SHA256="${TAR_SHA256}" \
    --build-arg LOCAL_MIRROR="${LOCAL_MIRROR}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    --build-arg PHP_WORK_DIR="${PHP_WORK_DIR}" \
    --build-arg PHP_EXTS="${PHP_EXTS}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    "${WORK_DIR}"

echo ""
echo "Verifying build..."

# 运行容器并获取版本号（使用 php -r 避免警告信息干扰）
DPHP_VER=$(docker run --rm tekintian/php:${TAG} php -r 'echo PHP_VERSION;' 2>/dev/null)

if [ -n "${DPHP_VER}" ]; then
    echo "✅ Build successful!"
    echo "PHP Version: ${DPHP_VER}"
    echo ""
    
    # Create semantic tags
    # Full version tag with extension signature
    docker tag "tekintian/php:${TAG}" "tekintian/php:${DPHP_VER}"
    
    # Major.Minor version tag
    docker tag "tekintian/php:${TAG}" "tekintian/php:${MS_VER}"
    
    # Scenario-based tags (based on extension categories)
    if [[ "$VER_EXT" == *"ai"* ]]; then
        docker tag "tekintian/php:${TAG}" "tekintian/php:${MS_VER}-ai"
        echo "  - Created AI scenario tag: ${MS_VER}-ai"
    fi
    if [[ "$VER_EXT" == *"mq"* ]]; then
        docker tag "tekintian/php:${TAG}" "tekintian/php:${MS_VER}-mq"
        echo "  - Created MQ scenario tag: ${MS_VER}-mq"
    fi
    if [[ "$VER_EXT" == *"db"* ]]; then
        docker tag "tekintian/php:${TAG}" "tekintian/php:${MS_VER}-db"
        echo "  - Created DB scenario tag: ${MS_VER}-db"
    fi
    
    echo "Created tags:"
    echo "  - tekintian/php:${TAG} (full version with ext signature)"
    echo "  - tekintian/php:${DPHP_VER} (semantic version)"
    echo "  - tekintian/php:${MS_VER} (major.minor version)"
    echo ""
    
    # 显示镜像大小
    IMAGE_SIZE=$(docker images "tekintian/php:${TAG}" --format "{{.Size}}")
    echo "Image size: ${IMAGE_SIZE}"
    echo ""
    
    # 询问是否推送
    # read -p "Push to registry? (y/N): " -n 1 -r
    # echo
    # if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "Pushing images..."
        # 推送镜像 (smart_push will add user prefix)
        smart_push "php" "${DPHP_VER}" "false"
        smart_push "php" "${MS_VER}" "false"
        echo "✅ Images pushed successfully"
        
        # Clean up extra local tags
        docker rmi "tekintian/php:${MS_VER}"
    # fi
    
    echo ""
    echo "Test command:"
    echo "  docker run --rm -it tekintian/php:${DPHP_VER} php-fpm -v"
    echo ""
else
    echo "❌ Build failed! Could not retrieve PHP version."
    echo "Debug command:"
    echo "  docker run --rm -it tekintian/php:${TAG} sh"
    exit 1
fi
