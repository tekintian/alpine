#!/bin/bash
# 快速测试优化后的 PHP 镜像
# Usage: ./test-optimized.sh [PHP_VERSION] [ALPINE_VERSION]

set -e

PHP_VERSION=${1:-"8.2.30"}
ALPINE_VERSION=${2:-"3.18"}
TAG="${PHP_VERSION}_${ALPINE_VERSION}"
IMAGE="tekintian/alpine-php:${TAG}"

echo "========================================="
echo "  Testing Optimized PHP Build"
echo "========================================="
echo "Image: ${IMAGE}"
echo "========================================="
echo ""

# 检查镜像是否存在
if ! docker images --format "{{.Repository}}:{{.Tag}}" | grep -q "^${IMAGE}$"; then
    echo "❌ Image not found: ${IMAGE}"
    echo "Please build it first:"
    echo "  ./build-optimized.sh -v ${PHP_VERSION} -a ${ALPINE_VERSION}"
    exit 1
fi

echo "✅ Image found"
echo ""

# 测试 1: 检查 PHP 版本
echo "Test 1: PHP Version"
echo "-----------------------------------------"
docker run --rm "${IMAGE}" php -v | head -1
echo ""

# 测试 2: 检查已安装的扩展
echo "Test 2: Installed Extensions"
echo "-----------------------------------------"
EXTENSIONS=$(docker run --rm "${IMAGE}" php -m | grep -E "^(redis|mongodb|yaml|swoole|amqp|rdkafka|seaslog|zip|ds|yaconf)$" | sort)
if [ -n "${EXTENSIONS}" ]; then
    echo "Enabled extensions:"
    echo "${EXTENSIONS}" | sed 's/^/  - /'
else
    echo "⚠️  No custom extensions found"
fi
echo ""

# 测试 3: 检查 FPM 配置
echo "Test 3: PHP-FPM Configuration"
echo "-----------------------------------------"
docker run --rm "${IMAGE}" php-fpm -t 2>&1 | head -3
echo ""

# 测试 4: 检查用户权限
echo "Test 4: User Permissions"
echo "-----------------------------------------"
USER_INFO=$(docker run --rm "${IMAGE}" whoami)
echo "Running as: ${USER_INFO}"
if [ "${USER_INFO}" = "www-data" ]; then
    echo "✅ Running as non-root user (secure)"
else
    echo "⚠️  Running as root (security risk)"
fi
echo ""

# 测试 5: 检查镜像大小
echo "Test 5: Image Size"
echo "-----------------------------------------"
SIZE=$(docker images "${IMAGE}" --format "{{.Size}}")
echo "Image size: ${SIZE}"

# 判断是否优化成功
SIZE_MB=$(echo "${SIZE}" | sed 's/MB//')
if (( $(echo "${SIZE_MB} < 150" | bc -l) )); then
    echo "✅ Excellent! Image is well optimized (< 150MB)"
elif (( $(echo "${SIZE_MB} < 250" | bc -l) )); then
    echo "⚠️  Good, but could be smaller (< 250MB)"
else
    echo "❌ Image is too large (> 250MB), check build process"
fi
echo ""

# 测试 6: 检查工作目录
echo "Test 6: Working Directory"
echo "-----------------------------------------"
WORKDIR=$(docker run --rm "${IMAGE}" pwd)
echo "Work directory: ${WORKDIR}"
echo ""

# 测试 7: 健康检查
echo "Test 7: Health Check Configuration"
echo "-----------------------------------------"
HEALTHCHECK=$(docker inspect --format='{{.Config.Healthcheck}}' "${IMAGE}" 2>/dev/null || echo "Not configured")
if [[ "${HEALTHCHECK}" != *"nil"* ]] && [[ -n "${HEALTHCHECK}" ]]; then
    echo "✅ Health check configured"
else
    echo "⚠️  No health check configured"
fi
echo ""

# 测试 8: 环境变量
echo "Test 8: Environment Variables"
echo "-----------------------------------------"
docker run --rm "${IMAGE}" sh -c 'echo "PHP_INI_DIR=$PHP_INI_DIR"; echo "PHP_WORK_DIR=$PHP_WORK_DIR"; echo "PHP_LOG_DIR=$PHP_LOG_DIR"'
echo ""

# 总结
echo "========================================="
echo "  Test Summary"
echo "========================================="
echo "Image: ${IMAGE}"
echo "Size: ${SIZE}"
echo "User: ${USER_INFO}"
echo ""
echo "Next steps:"
echo "  1. Run container: docker run -d -p 9000:9000 ${IMAGE}"
echo "  2. Test FPM: curl http://localhost:9000"
echo "  3. Check logs: docker logs <container_id>"
echo ""
