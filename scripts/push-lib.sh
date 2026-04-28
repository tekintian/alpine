#!/bin/sh
# Docker 镜像通用推送库
# 用法: source push-lib.sh
# 
# 提供统一的推送逻辑，支持：
# - 环境检测（Codespaces/Actions/本地）
# - 多仓库推送（Docker Hub/GHCR/阿里云）
# - latest 标签管理
# - edge 版本支持

# ==================== 配置 ====================
DOCKER_HUB_USER="tekintian"
GHCR_HOST="ghcr.io"
GHCR_USER="tekintian"
ALIYUN_HOST="registry.cn-hangzhou.aliyuncs.com"
# 阿里云命名空间，可通过环境变量 ALIYUN_NAMESPACE 覆盖
ALIYUN_NAMESPACE="${ALIYUN_NAMESPACE:-alpine-docker}"

# ==================== 环境检测 ====================
detect_build_env() {
    if [ "${CODESPACES:-}" = "true" ] || [ -n "${GITHUB_USER:-}" ]; then
        echo "github"
    elif [ "${GITHUB_ACTIONS:-}" = "true" ]; then
        echo "github"
    else
        echo "local"
    fi
}

# ==================== 推送函数 ====================

# 推送单个镜像到指定仓库
# 用法: push_to_registry <source_image> <target_image>
# 参数:
#   source_image: 源镜像完整名称 (如 tekintian/alpine-nfs-server:3.20)
#   target_image: 目标镜像完整名称 (如 ghcr.io/tekintian/alpine-nfs-server:3.20)
push_to_registry() {
    local source_image="$1"
    local target_image="$2"
    
    # 先打标签
    if ! docker tag "${source_image}" "${target_image}" 2>/dev/null; then
        echo "   ⚠️  Warning: Failed to tag ${source_image} as ${target_image}"
        echo "   Skipping push"
        return 1
    fi
    
    echo "   📤 Pushing ${target_image}..."
    if docker push "${target_image}" > /tmp/docker_push_output.log 2>&1; then
        echo "   ✅ Pushed"
        rm -f /tmp/docker_push_output.log
        return 0
    else
        echo "   ❌ Failed to push"
        echo "   Debug output:"
        cat /tmp/docker_push_output.log
        rm -f /tmp/docker_push_output.log
        return 1
    fi
}

# 智能推送镜像（根据环境选择仓库）
# 用法: smart_push <image_name> <version> [is_latest]
# 参数:
#   image_name: 镜像名称（不含仓库前缀，如 alpine-nfs-server）
#   version: 版本号（如 3.20, 17, edge）
#   is_latest: 是否标记为 latest (true/false)，可选
smart_push() {
    # 这里使用 ${$1##*/} 获取 $1参数的/后面的值
    local param1="$1"
    local image_name="${param1##*/}"
    local version="$2"
    local is_latest="${3:-false}"
    
    local build_env
    build_env=$(detect_build_env)

    # 源镜像（Docker Hub 格式）
    local source_image="${DOCKER_HUB_USER}/${image_name}:${version}"

    # 检查本地是否已存在该镜像
    if ! docker inspect --type=image "${source_image}" > /dev/null 2>&1; then
        echo "Hub: ${source_image} not found, tagging"
        docker tag "${param1}:${version}" "${source_image}"
    fi

    echo ""
    echo "========================================="
    if [ "$build_env" = "github" ]; then
        echo "  GitHub 环境 - 推送到所有仓库"
    else
        echo "  本地环境 - 推送到 GHCR + 阿里云"
        echo "  ⚠️  跳过 Docker Hub"
    fi
    echo "========================================="
    
    # Docker Hub (仅 GitHub 环境)
    if [ "$build_env" = "github" ]; then
        echo ""
        echo "📦 Docker Hub:"
        # Docker Hub 推送时，源镜像本身就是 docker.io 格式，不需要额外打标签再删除
        push_to_registry "${source_image}" "docker.io/${source_image}"
        
        # 如果是最新版本，推送 latest 标签
        if [ "$is_latest" = "true" ]; then
            local source_latest="${DOCKER_HUB_USER}/${image_name}:latest"
            docker tag "${source_image}" "${source_latest}"
            push_to_registry "${source_latest}" "docker.io/${source_latest}"
            # 推送成功后删除临时标签
            docker rmi "${source_latest}" 2>/dev/null || true
        fi
    fi
    
    # GitHub GHCR
    echo ""
    echo "📦 GitHub GHCR:"
    local ghcr_image="${GHCR_HOST}/${GHCR_USER}/${image_name}:${version}"
    push_to_registry "${source_image}" "${ghcr_image}"
    # 推送成功后删除临时标签
    docker rmi "${ghcr_image}" 2>/dev/null || true
    
    if [ "$is_latest" = "true" ]; then
        local ghcr_latest="${GHCR_HOST}/${GHCR_USER}/${image_name}:latest"
        docker tag "${source_image}" "${ghcr_latest}"
        push_to_registry "${ghcr_latest}" "${ghcr_latest}"
        # 推送成功后删除临时标签
        docker rmi "${ghcr_latest}" 2>/dev/null || true
    fi
    
    # 阿里云
    echo ""
    echo "📦 阿里云:"
    local aliyun_image="${ALIYUN_HOST}/${ALIYUN_NAMESPACE}/${image_name}:${version}"
    push_to_registry "${source_image}" "${aliyun_image}"
    # 推送成功后删除临时标签
    docker rmi "${aliyun_image}" 2>/dev/null || true
    
    if [ "$is_latest" = "true" ]; then
        local aliyun_latest="${ALIYUN_HOST}/${ALIYUN_NAMESPACE}/${image_name}:latest"
        docker tag "${source_image}" "${aliyun_latest}"
        push_to_registry "${aliyun_latest}" "${aliyun_latest}"
        # 推送成功后删除临时标签
        docker rmi "${aliyun_latest}" 2>/dev/null || true
    fi
    
    echo ""
    echo "✅ Push complete for ${image_name}:${version}"
}

# ==================== 辅助函数 ====================

# 获取最新的 Alpine 版本号
# 优先从 Alpine 官方 API 获取，失败时使用缓存或默认值
get_latest_alpine_version() {
    local cache_file="/tmp/alpine-latest-version.cache"
    local cache_ttl=3600  # 缓存 1 小时
    
    # 检查缓存是否有效
    if [ -f "$cache_file" ]; then
        local cache_time
        # 兼容 macOS 和 Linux 的 stat 命令
        if command -v stat >/dev/null 2>&1; then
            # 尝试 macOS 格式
            cache_time=$(stat -f %m "$cache_file" 2>/dev/null)
            # 如果失败，尝试 Linux 格式
            if [ -z "$cache_time" ] || ! echo "$cache_time" | grep -qE '^[0-9]+$'; then
                cache_time=$(stat -c %Y "$cache_file" 2>/dev/null)
            fi
        fi
        
        # 如果无法获取时间戳，使用默认值 0
        cache_time=${cache_time:-0}
        
        # 确保 cache_time 是数字
        if ! echo "$cache_time" | grep -qE '^[0-9]+$'; then
            cache_time=0
        fi
        
        local current_time
        current_time=$(date +%s)
        local age=$((current_time - cache_time))
        
        if [ "$age" -lt "$cache_ttl" ] 2>/dev/null; then
            cat "$cache_file"
            return 0
        fi
    fi
    
    # 尝试从 Alpine 官方获取最新版本
    local latest_version
    latest_version=$(curl -s --max-time 5 \
        "https://dl-cdn.alpinelinux.org/alpine/latest-stable/releases/x86_64/" \
        2>/dev/null | \
        grep -o 'alpine-minirootfs-[0-9]\+\.[0-9]\+\.[0-9]\+' | \
        head -1 | \
        sed 's/alpine-minirootfs-//' | \
        cut -d. -f1,2)
    
    # 如果获取失败，使用备用方法
    if [ -z "$latest_version" ]; then
        # 备用方法：从版本列表页面获取
        latest_version=$(curl -s --max-time 5 \
            "https://alpinelinux.org/releases/" \
            2>/dev/null | \
            grep -o 'Alpine Linux [0-9]\+\.[0-9]\+' | \
            head -1 | \
            sed 's/Alpine Linux //')
    fi
    
    # 如果还是失败，使用默认值
    if [ -z "$latest_version" ]; then
        latest_version="3.23"
        echo "⚠️  Warning: Failed to fetch latest version from Alpine official, using default: ${latest_version}" >&2
    fi
    
    # 保存缓存
    echo "$latest_version" > "$cache_file"
    echo "$latest_version"
}

# 判断是否为最新版本
# 用法: is_latest_version <current_version>
is_latest_version() {
    local current="$1"
    local latest
    latest=$(get_latest_alpine_version)
    
    if [ "$current" = "$latest" ]; then
        echo "true"
    else
        echo "false"
    fi
}

# 清理临时标签
# 用法: cleanup_tags <image_name> <version>
cleanup_tags() {
    local image_name="$1"
    local version="$2"
    
    # 清理本地临时标签
    docker rmi "${DOCKER_HUB_USER}/${image_name}:latest" 2>/dev/null || true
    docker rmi "${GHCR_HOST}/${GHCR_USER}/${image_name}:latest" 2>/dev/null || true
    docker rmi "${ALIYUN_HOST}/${ALIYUN_NAMESPACE}/${image_name}:latest" 2>/dev/null || true
}
