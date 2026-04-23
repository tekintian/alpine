#!/bin/sh
# Docker 多平台一键登录脚本
# 用法: ./docker-login.sh
# 
# 支持的环境变量:
# - DOCKER_USERNAME: Docker Hub 用户名
# - DOCKER_PASSWORD: Docker Hub 密码
# - GHCR_TOKEN: GitHub Container Registry Token
# - ALIYUN_USERNAME: 阿里云用户名
# - ALIYUN_PASSWORD: 阿里云密码
#
# 或者使用 .env 文件（推荐）

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")"; pwd)"
ENV_FILE="$(dirname ${SCRIPT_DIR})/.env"

echo "${ENV_FILE}"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo_info() {
    echo -e "${GREEN}ℹ️  $1${NC}"
}

echo_warn() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

echo_error() {
    echo -e "${RED}❌ $1${NC}"
}

# 加载 .env 文件
if [ -f "$ENV_FILE" ]; then
    echo_info "Loading credentials from .env file..."
    # 导出所有非注释的变量
    export $(grep -v '^#' "$ENV_FILE" | grep -v '^$' | xargs)
else
    echo_warn ".env file not found, using environment variables"
fi

# 检查是否提供了必要的凭证
check_credentials() {
    local missing=0
    
    if [ -z "${DOCKER_USERNAME:-}" ] || [ -z "${DOCKER_PASSWORD:-}" ]; then
        echo_warn "Docker Hub credentials not set (DOCKER_USERNAME, DOCKER_PASSWORD)"
        missing=$((missing + 1))
    fi
    
    if [ -z "${GHCR_TOKEN:-}" ]; then
        echo_warn "GHCR token not set (GHCR_TOKEN)"
        missing=$((missing + 1))
    fi
    
    if [ -z "${ALIYUN_USERNAME:-}" ] || [ -z "${ALIYUN_PASSWORD:-}" ]; then
        echo_warn "Aliyun credentials not set (ALIYUN_USERNAME, ALIYUN_PASSWORD)"
        missing=$((missing + 1))
    fi
    
    return $missing
}

# 登录 Docker Hub
login_dockerhub() {
    echo ""
    echo "========================================="
    echo "  Logging in to Docker Hub"
    echo "========================================="
    
    if [ -z "${DOCKER_USERNAME:-}" ] || [ -z "${DOCKER_PASSWORD:-}" ]; then
        echo_warn "Skipping Docker Hub (credentials not set)"
        return 1
    fi
    
    echo "$DOCKER_PASSWORD" | docker login docker.io \
        --username "$DOCKER_USERNAME" \
        --password-stdin 2>&1 | grep -q "Login Succeeded" && {
        echo_info "✅ Docker Hub login successful"
        return 0
    } || {
        echo_error "❌ Docker Hub login failed"
        return 1
    }
}

# 登录 GitHub Container Registry
login_ghcr() {
    echo ""
    echo "========================================="
    echo "  Logging in to GitHub Container Registry"
    echo "========================================="
    
    if [ -z "${GHCR_TOKEN:-}" ]; then
        echo_warn "Skipping GHCR (token not set)"
        return 1
    fi
    
    echo "$GHCR_TOKEN" | docker login ghcr.io \
        --username "${GHCR_USERNAME:-tekintian}" \
        --password-stdin 2>&1 | grep -q "Login Succeeded" && {
        echo_info "✅ GHCR login successful"
        return 0
    } || {
        echo_error "❌ GHCR login failed"
        return 1
    }
}

# 登录阿里云容器镜像服务
login_aliyun() {
    echo ""
    echo "========================================="
    echo "  Logging in to Aliyun Container Registry"
    echo "========================================="
    
    if [ -z "${ALIYUN_USERNAME:-}" ] || [ -z "${ALIYUN_PASSWORD:-}" ]; then
        echo_warn "Skipping Aliyun (credentials not set)"
        return 1
    fi
    
    echo "$ALIYUN_PASSWORD" | docker login registry.cn-hangzhou.aliyuncs.com \
        --username "$ALIYUN_USERNAME" \
        --password-stdin 2>&1 | grep -q "Login Succeeded" && {
        echo_info "✅ Aliyun login successful"
        return 0
    } || {
        echo_error "❌ Aliyun login failed"
        return 1
    }
}

# 主函数
main() {
    echo "========================================="
    echo "  Docker Multi-Platform Login"
    echo "========================================="
    
    # 尝试登录所有平台
    local success=0
    local total=0
    
    if login_dockerhub; then
        success=$((success + 1))
    fi
    total=$((total + 1))
    
    if login_ghcr; then
        success=$((success + 1))
    fi
    total=$((total + 1))
    
    if login_aliyun; then
        success=$((success + 1))
    fi
    total=$((total + 1))
    
    echo ""
    echo "========================================="
    echo "  Login Summary"
    echo "========================================="
    echo "  Success: ${success}/${total}"
    
    if [ $success -eq $total ]; then
        echo_info "🎉 All platforms logged in successfully!"
    elif [ $success -gt 0 ]; then
        echo_warn "⚠️  Some platforms failed to login"
    else
        echo_error "❌ All platforms failed to login"
        echo ""
        echo "Please check your credentials and try again."
        echo ""
        echo "Setup instructions:"
        echo "  1. Copy .env.example to .env"
        echo "  2. Edit .env with your credentials"
        echo "  3. Run ./docker-login.sh again"
        exit 1
    fi
}

# 执行主函数
main
