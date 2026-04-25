#!/bin/sh
# Docker 构建通用工具库
# 用法: source build-utils.sh
# 
# 提供统一的构建辅助功能：
# - 环境检测（Codespaces/Actions/本地）
# - APK 镜像源自动选择
# - 构建参数标准化

# ==================== 环境检测 ====================

# 检测当前构建环境
# 返回值: "github" (GitHub Codespaces/Actions) 或 "local" (本地)
detect_build_env() {
    if [ "${CODESPACES:-}" = "true" ] || [ -n "${GITHUB_USER:-}" ]; then
        echo "github"
    elif [ "${GITHUB_ACTIONS:-}" = "true" ]; then
        echo "github"
    else
        echo "local"
    fi
}

# ==================== APK 镜像源管理 ====================

# 获取适合当前环境的 APK 镜像源
# 用法: APK_MIRROR=$(get_apk_mirror)
# 返回值:
#   - GitHub 环境: dl-cdn.alpinelinux.org (官方源)
#   - 本地环境: mirrors.ustc.edu.cn (中科大镜像，速度快)
get_apk_mirror() {
    local env
    env=$(detect_build_env)
    
    case "$env" in
        github)
            # GitHub 环境使用官方源
            echo "dl-cdn.alpinelinux.org"
            ;;
        local)
            # 本地环境使用国内镜像
            echo "mirrors.ustc.edu.cn"
            ;;
        *)
            # 默认使用官方源
            echo "dl-cdn.alpinelinux.org"
            ;;
    esac
}

# 验证 APK 镜像源是否有效
# 用法: validate_apk_mirror <mirror_url>
# 返回值: 0 (有效) 或 1 (无效)
validate_apk_mirror() {
    local mirror="$1"
    
    # 简单的连通性测试
    if command -v curl > /dev/null 2>&1; then
        if curl -s --connect-timeout 5 --max-time 10 "https://${mirror}/alpine/latest-stable/main/x86_64/APKINDEX.tar.gz" > /dev/null 2>&1; then
            return 0
        else
            return 1
        fi
    elif command -v wget > /dev/null 2>&1; then
        if wget -q --timeout=10 --spider "https://${mirror}/alpine/latest-stable/main/x86_64/APKINDEX.tar.gz" 2>/dev/null; then
            return 0
        else
            return 1
        fi
    else
        # 无法验证，假设有效
        return 0
    fi
}

# 获取推荐的 Alpine 版本
# 用法: ALPINE_VERSION=$(get_recommended_alpine_version <php_version>)
# 参数:
#   php_version: PHP 版本号 (如 8.2.15)
# 返回值: 推荐的 Alpine 版本
get_recommended_alpine_version() {
    local php_version="$1"
    local php_major
    
    # 提取主版本号
    php_major=$(echo "$php_version" | cut -d. -f1)
    
    case "$php_major" in
        8)
            local php_minor
            php_minor=$(echo "$php_version" | cut -d. -f2)
            if [ "$php_minor" -ge 2 ]; then
                echo "3.18"
            elif [ "$php_minor" -ge 0 ]; then
                echo "3.17"
            else
                echo "3.18"
            fi
            ;;
        7)
            echo "3.15"
            ;;
        *)
            echo "3.18"
            ;;
    esac
}

# ==================== 构建信息输出 ====================

# 打印构建配置摘要
# 用法: print_build_summary <php_version> <alpine_version> <apk_mirror> <extensions>
print_build_summary() {
    local php_version="$1"
    local alpine_version="$2"
    local apk_mirror="$3"
    local extensions="$4"
    local build_env
    
    build_env=$(detect_build_env)
    
    echo "========================================="
    echo "  Alpine PHP Optimized Build"
    echo "========================================="
    echo "Build Environment: ${build_env}"
    echo "PHP Version:       ${php_version}"
    echo "Alpine Version:    ${alpine_version}"
    echo "APK Mirror:        ${apk_mirror}"
    echo "Extensions:        ${extensions}"
    echo "========================================="
    echo ""
    
    # 显示基础镜像信息
    echo "Note: Base image includes envsubst, timezone, tini, su-exec"
    echo "      Base image: ghcr.io/tekintian/alpine:${alpine_version}-tse"
    echo ""
}

# ==================== 使用示例 ====================
#
# 在构建脚本中使用：
#
# #!/bin/bash
# source "$(dirname "$0")/../scripts/build-utils.sh"
#
# # 自动检测环境并设置 APK 镜像源
# APK_MIRROR="${APK_MIRROR:-$(get_apk_mirror)}"
#
# # 获取推荐的 Alpine 版本
# ALPINE_VERSION="${ALPINE_VERSION:-$(get_recommended_alpine_version "$PHP_VERSION")}"
#
# # 打印构建摘要
# print_build_summary "$PHP_VERSION" "$ALPINE_VERSION" "$APK_MIRROR" "$PHP_EXTS"
#
# # 执行构建
# docker build \
#     --build-arg APK_MIRROR="${APK_MIRROR}" \
#     --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
#     ...
