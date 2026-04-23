#!/bin/sh
# 一键构建所有 MariaDB 版本
# 注意：MariaDB/MySQL 版本由 Alpine 版本决定，不能单独指定
# 用法: ./all.sh [options]
# 选项:
#   --skip-errors     遇到错误时继续构建其他版本
#   --dry-run         只显示将要构建的版本，不实际构建

set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
VERSIONS_FILE="${WORK_DIR}/versions.json"
BUILD_SCRIPT="${WORK_DIR}/build.sh"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 解析参数
SKIP_ERRORS=false
DRY_RUN=false

for arg in "$@"; do
    case $arg in
        --skip-errors)
            SKIP_ERRORS=true
            ;;
        --dry-run)
            DRY_RUN=true
            ;;
        *)
            echo "未知参数: $arg"
            echo "用法: ./all.sh [--skip-errors] [--dry-run]"
            echo "注意：MariaDB/MySQL 版本由 Alpine 版本决定，不能单独指定"
            exit 1
            ;;
    esac
done

# 检查 versions.json 是否存在
if [ ! -f "$VERSIONS_FILE" ]; then
    echo "${RED}❌ Error: versions.json not found${NC}"
    exit 1
fi

# 检查 build.sh 是否存在
if [ ! -f "$BUILD_SCRIPT" ]; then
    echo "${RED}❌ Error: build.sh not found${NC}"
    exit 1
fi

echo "========================================="
echo "  Alpine MariaDB/MySQL 批量构建工具"
echo "========================================="
echo ""

# 解析 JSON 获取所有版本
# 使用 grep 和 sed 提取版本信息（兼容没有 jq 的环境）
echo "${BLUE}📖 Reading versions from versions.json...${NC}"

# 提取所有 Alpine 版本
ALPINE_VERSIONS=$(grep '"alpine"' "$VERSIONS_FILE" | grep -v 'defaults' | sed 's/.*"alpine": *"\([^"]*\)".*/\1/' | sort -u)

# 统计
TOTAL=0
SUCCESS=0
FAILED=0
SKIPPED=0

# 开始时间
START_TIME=$(date +%s)

echo ""
echo "========================================="
echo "  构建计划"
echo "========================================="

# 遍历所有版本
for ALPINE_VER in $ALPINE_VERSIONS; do
    # 提取该 Alpine 版本对应的数据库版本
    DB_VERSION=$(awk -v alp="$ALPINE_VER" '
        BEGIN { found=0 }
        /"alpine":/ { 
            if (index($0, alp) > 0) found=1 
        }
        found && /"mariadb":/ { 
            gsub(/.*"mariadb": *"/, ""); 
            gsub(/".*/, ""); 
            print; 
            exit 
        }
    ' "$VERSIONS_FILE")
    
    if [ -z "$DB_VERSION" ]; then
        echo "${YELLOW}⚠️  Warning: Could not find DB version for Alpine ${ALPINE_VER}${NC}"
        continue
    fi
    
    # 构建 MariaDB（版本由 Alpine 决定）
    TOTAL=$((TOTAL + 1))
    if [ "$DRY_RUN" = true ]; then
        echo "  [DRY RUN] MariaDB (Alpine ${ALPINE_VER} default) on Alpine ${ALPINE_VER}"
    else
        echo "${BLUE}[${TOTAL}] Building MariaDB on Alpine ${ALPINE_VER}...${NC}"
        if "$BUILD_SCRIPT" "$ALPINE_VER" "" "mariadb"; then
            echo "${GREEN}✅ Success${NC}"
            SUCCESS=$((SUCCESS + 1))
        else
            echo "${RED}❌ Failed${NC}"
            FAILED=$((FAILED + 1))
            if [ "$SKIP_ERRORS" = false ]; then
                echo "${RED}Stopping due to error. Use --skip-errors to continue.${NC}"
                exit 1
            fi
        fi
    fi
done

# 结束时间
END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

echo ""
echo "========================================="
echo "  构建完成"
echo "========================================="
echo ""
echo "总任务数: ${TOTAL}"
echo "${GREEN}成功: ${SUCCESS}${NC}"
if [ "$FAILED" -gt 0 ]; then
    echo "${RED}失败: ${FAILED}${NC}"
fi
if [ "$SKIPPED" -gt 0 ]; then
    echo "${YELLOW}跳过: ${SKIPPED}${NC}"
fi
echo "耗时: ${DURATION} 秒"
echo ""

if [ "$FAILED" -gt 0 ]; then
    echo "${RED}⚠️  有 ${FAILED} 个版本构建失败${NC}"
    exit 1
else
    echo "${GREEN}✅ 所有版本构建成功！${NC}"
    exit 0
fi
