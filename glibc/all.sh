#!/bin/bash
# 一键构建所有 glibc 版本
# @Author: Tekin Tian
# @Date: 2026-04-23
#
# 用法:
#   ./all.sh                    # 构建所有版本（默认）
#   ./all.sh --i18n            # 构建所有版本（带 i18n 支持）
#   ./all.sh --versions        # 只显示版本列表，不构建
#

set -e

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
ENABLE_I18N="false"
SHOW_VERSIONS_ONLY="false"

# 解析参数
while [[ $# -gt 0 ]]; do
    case $1 in
        --i18n)
            ENABLE_I18N="true"
            shift
            ;;
        --versions)
            SHOW_VERSIONS_ONLY="true"
            shift
            ;;
        --help)
            echo "用法: ./all.sh [options]"
            echo ""
            echo "选项:"
            echo "  --i18n      启用国际化支持"
            echo "  --versions  只显示版本列表，不构建"
            echo "  --help      显示此帮助信息"
            exit 0
            ;;
        *)
            echo "未知参数: $1"
            echo "使用 --help 查看帮助"
            exit 1
            ;;
    esac
done

# Alpine 版本范围 (3.16 - 3.20)
# ALPINE_VERSIONS=("3.16" "3.17" "3.18" "3.19" "3.20")
ALPINE_VERSIONS=("3.16" "3.20")

# glibc 版本列表 (2.27 - 2.35)
# 注意: glibc 2.35+ 不支持 Java 8
GLIBC_VERSIONS=(
    "2.27-r0"  # 旧版稳定
    "2.28-r0"
    "2.29-r0"
    "2.30-r0"
    "2.31-r0"
    "2.32-r0"
    "2.33-r0"
    "2.34-r0"  # 支持 Java 8 的最后版本
    "2.35-r1"  # 最新版本
)

echo "=========================================="
echo "  Glibc 批量构建脚本"
echo "=========================================="
echo "Alpine 版本: ${ALPINE_VERSIONS[*]}"
echo "glibc 版本: ${GLIBC_VERSIONS[*]}"
echo "I18N 支持: ${ENABLE_I18N}"
echo "总计镜像数: $((${#ALPINE_VERSIONS[@]} * ${#GLIBC_VERSIONS[@]}))"
echo "=========================================="
echo ""

# 警告信息
if [ "${SHOW_VERSIONS_ONLY}" != "true" ]; then
    echo "⚠️  警告: 这将构建 $((${#ALPINE_VERSIONS[@]} * ${#GLIBC_VERSIONS[@]})) 个镜像，可能需要很长时间！"
    echo "建议先使用 --versions 参数查看版本列表。"
    echo ""
    read -p "是否继续？(y/n) " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "已取消"
        exit 0
    fi
    echo ""
fi

# 如果只显示版本列表
if [ "${SHOW_VERSIONS_ONLY}" = "true" ]; then
    echo "将要构建的版本组合:"
    echo ""
    for alpine_ver in "${ALPINE_VERSIONS[@]}"; do
        for glibc_ver in "${GLIBC_VERSIONS[@]}"; do
            tag="${alpine_ver}-glibc-${glibc_ver}"
            if [ "${ENABLE_I18N}" = "true" ]; then
                tag="${tag}-i18n"
            fi
            echo "  - tekintian/alpine-glibc:${tag}"
        done
    done
    echo ""
    echo "总计: $((${#ALPINE_VERSIONS[@]} * ${#GLIBC_VERSIONS[@]})) 个镜像"
    exit 0
fi

# 开始构建
TOTAL=$((${#ALPINE_VERSIONS[@]} * ${#GLIBC_VERSIONS[@]}))
CURRENT=0

for alpine_ver in "${ALPINE_VERSIONS[@]}"; do
    for glibc_ver in "${GLIBC_VERSIONS[@]}"; do
        CURRENT=$((CURRENT + 1))
        echo ""
        echo "=========================================="
        echo "[${CURRENT}/${TOTAL}] 构建 Alpine ${alpine_ver} + glibc ${glibc_ver}"
        echo "=========================================="
        
        # 构建命令
        CMD="${WORK_DIR}/build_glibc.sh ${alpine_ver} ${glibc_ver}"
        if [ "${ENABLE_I18N}" = "true" ]; then
            CMD="${CMD} --i18n"
        fi
        
        echo "执行: ${CMD}"
        
        # 执行构建
        if eval "${CMD}"; then
            echo "✅ 构建成功: Alpine ${alpine_ver} + glibc ${glibc_ver}"
        else
            echo "❌ 构建失败: Alpine ${alpine_ver} + glibc ${glibc_ver}"
            echo "继续构建下一个版本..."
        fi
    done
done

echo ""
echo "=========================================="
echo "  ✅ 所有版本构建完成！"
echo "=========================================="
echo ""
echo "已构建的镜像:"
for alpine_ver in "${ALPINE_VERSIONS[@]}"; do
    for glibc_ver in "${GLIBC_VERSIONS[@]}"; do
        tag="${alpine_ver}-glibc-${glibc_ver}"
        if [ "${ENABLE_I18N}" = "true" ]; then
            tag="${tag}-i18n"
        fi
        echo "  - tekintian/alpine-glibc:${tag}"
    done
done