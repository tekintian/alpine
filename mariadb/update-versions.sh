#!/bin/sh
# 自动获取 Alpine 官方仓库中的 MariaDB/MySQL 版本
# 用法: ./update-versions.sh [alpine_version] [--force]
# 示例: 
#   ./update-versions.sh              # 首次生成或检查更新
#   ./update-versions.sh --force      # 强制重新获取所有版本
#   ./update-versions.sh 3.20         # 仅更新 Alpine 3.20
#   ./update-versions.sh 3.20 --force # 强制更新 Alpine 3.20

set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")"; pwd)"
VERSIONS_FILE="${SCRIPT_DIR}/VERSIONS.md"
JSON_FILE="${SCRIPT_DIR}/versions.json"

# 检查是否强制更新
FORCE_UPDATE=false
if [ "${1:-}" = "--force" ] || [ "${2:-}" = "--force" ]; then
    FORCE_UPDATE=true
fi

# 如果文件已存在且不是强制更新，则提示用户
if [ -f "${VERSIONS_FILE}" ] && [ "$FORCE_UPDATE" = false ] && [ -z "${1:-}" ]; then
    echo "⚠️  VERSIONS files already exist."
    echo ""
    echo "To update versions, use one of:"
    echo "  ./update-versions.sh --force           # Force update all versions"
    echo "  ./update-versions.sh 3.20              # Update specific version"
    echo "  ./update-versions.sh 3.20 --force      # Force update specific version"
    echo ""
    echo "Current files were generated on:"
    grep "@generated" "${VERSIONS_FILE}" 2>/dev/null || echo "  VERSIONS.md: (unknown)"
    if [ -f "${JSON_FILE}" ]; then
        echo "  versions.json: $(grep '"generated"' "${JSON_FILE}" | sed 's/.*: *"\([^"]*\)".*/\1/')"
    fi
    exit 0
fi

# Alpine 版本列表（如果未指定参数）
if [ -z "${1:-}" ] || [ "${1:-}" = "--force" ]; then
    ALPINE_VERSIONS="3.15 3.16 3.17 3.18 3.19 3.20 3.21 3.22 3.23"
else
    ALPINE_VERSIONS="${1}"
fi

echo "========================================="
echo "  Updating MariaDB/MySQL Versions"
echo "========================================="
echo ""

# 临时文件
TEMP_FILE=$(mktemp)
trap "rm -f ${TEMP_FILE}" EXIT

# 函数：从 Alpine APKINDEX 提取版本号
get_package_version() {
    local branch="$1"
    local package="$2"
    
    # 下载并解析 APKINDEX
    version=$(curl -s "https://dl-cdn.alpinelinux.org/alpine/v${branch}/main/x86_64/APKINDEX.tar.gz" | \
        tar -xzf - -O APKINDEX 2>/dev/null | \
        grep "^P:${package}$" -A 1 | \
        grep "^V:" | \
        sed 's/^V://' | \
        sed 's/-r[0-9]*$//' | \
        head -n 1)
    
    if [ -n "$version" ]; then
        echo "$version"
    else
        echo "N/A"
    fi
}

# 函数：确定版本状态
get_version_status() {
    local alpine_ver="$1"
    local db_type="$2"
    local db_ver="$3"
    
    # 最新版本
    if [ "$alpine_ver" = "3.21" ] || [ "$alpine_ver" = "3.20" ]; then
        if [ "$db_type" = "mariadb" ]; then
            # MariaDB LTS
            if echo "$db_ver" | grep -q "^10\.11"; then
                echo "✅ 推荐"
            elif echo "$db_ver" | grep -q "^10\.6"; then
                echo "✅ 稳定"
            elif echo "$db_ver" | grep -q "^11\."; then
                echo "🆕 最新"
            else
                echo "✅ 稳定"
            fi
        else
            # MySQL
            echo "✅ 稳定"
        fi
    elif [ "$alpine_ver" = "3.19" ]; then
        echo "✅ 稳定"
    else
        echo "⚠️ 维护"
    fi
}

# 开始生成 VERSIONS.md
GENERATED_DATE=$(date +%Y-%m-%d)

cat > "${TEMP_FILE}" << HEADER
# MariaDB/MySQL 版本对应表
# 记录 Alpine 版本与 MariaDB/MySQL 版本的对应关系
# 自动生成，请勿手动编辑
# @author tekintian <tekintian@gmail.com>
# @generated ${GENERATED_DATE}

## 格式说明
Alpine版本 | 数据库类型 | 版本 | 标签示例 | 状态 | 更新时间

---

HEADER

# 处理每个 Alpine 版本
for ALPINE_VER in $ALPINE_VERSIONS; do
    echo "📦 Checking Alpine ${ALPINE_VER}..."
    
    # 获取 MariaDB 版本
    MARIADB_VER=$(get_package_version "$ALPINE_VER" "mariadb")
    echo "   MariaDB: ${MARIADB_VER}"
    
    # 获取 MySQL 版本
    MYSQL_VER=$(get_package_version "$ALPINE_VER" "mysql")
    echo "   MySQL: ${MYSQL_VER}"
    
    echo "" >> "${TEMP_FILE}"
    echo "### Alpine ${ALPINE_VER}" >> "${TEMP_FILE}"
    echo "" >> "${TEMP_FILE}"
    echo "| 数据库 | 版本 | 标签示例 | 状态 | 更新时间 |" >> "${TEMP_FILE}"
    echo "|--------|------|----------|------|----------|" >> "${TEMP_FILE}"
    
    # MariaDB
    if [ "$MARIADB_VER" != "N/A" ]; then
        STATUS=$(get_version_status "$ALPINE_VER" "mariadb" "$MARIADB_VER")
        TAG="tekintian/mariadb:${MARIADB_VER}-alpine${ALPINE_VER}"
        UPDATE_DATE=$(date +%Y-%m-%d)
        echo "| MariaDB | ${MARIADB_VER} | \`${TAG}\` | ${STATUS} | ${UPDATE_DATE} |" >> "${TEMP_FILE}"
    fi
    
    # MySQL
    if [ "$MYSQL_VER" != "N/A" ]; then
        STATUS=$(get_version_status "$ALPINE_VER" "mysql" "$MYSQL_VER")
        TAG="tekintian/mysql:${MYSQL_VER}-alpine${ALPINE_VER}"
        UPDATE_DATE=$(date +%Y-%m-%d)
        echo "| MySQL | ${MYSQL_VER} | \`${TAG}\` | ${STATUS} | ${UPDATE_DATE} |" >> "${TEMP_FILE}"
    fi
    
    echo "" >> "${TEMP_FILE}"
done

# 添加标签规范说明
cat >> "${TEMP_FILE}" << 'FOOTER'

---

## 标签规范

### 完整标签
```
tekintian/mariadb:<mariadb_version>-alpine<alpine_version>
tekintian/mysql:<mysql_version>-alpine<alpine_version>
```

**示例**:
```bash
tekintian/mariadb:10.11-alpine3.20
tekintian/mysql:8.0-alpine3.20
```

### 简写标签（最新 Alpine）
```
tekintian/mariadb:<mariadb_version>
tekintian/mysql:<mysql_version>
```

**示例**:
```bash
tekintian/mariadb:10.11    # 等同于 10.11-alpine3.20
tekintian/mysql:8.0        # 等同于 8.0-alpine3.20
```

### latest 标签
```
tekintian/mariadb:latest   # 指向最新 LTS 版本
tekintian/mysql:latest     # 指向最新稳定版本
```

---

## 版本选择建议

### 生产环境
- ✅ **推荐**: MariaDB 10.11 (LTS)
- ✅ **可选**: MariaDB 10.6 (LTS)
- ⚠️ **谨慎**: MySQL 8.0 (注意认证插件变更)

### 开发环境
- ✅ **推荐**: MariaDB 11.x (最新特性)
- ✅ **可选**: MariaDB 10.11

### 迁移场景
- MySQL 5.7 → MariaDB 10.6/10.11 (最佳兼容)
- MySQL 8.0 → MariaDB 10.6+ (需注意认证插件)

---

## 构建命令示例

```bash
# 构建 MariaDB
./build.sh 3.20 10.11
./build.sh 3.19 10.6

# 构建 MySQL
./build.sh 3.20 8.0 mysql
```

---

## 更新日志

### ${GENERATED_DATE}
- ✅ 自动更新版本对应表
- ✅ 从 Alpine 官方仓库获取最新版本

---

## 参考资源

- [MariaDB 版本生命周期](https://mariadb.com/kb/en/release-policy/)
- [MySQL 版本生命周期](https://www.mysql.com/support/supportedplatforms/database.html)
- [Alpine Linux 版本](https://alpinelinux.org/releases/)
- [Alpine Packages](https://pkgs.alpinelinux.org/packages)
FOOTER

# 替换原文件
cp "${TEMP_FILE}" "${VERSIONS_FILE}"

# 生成 JSON 配置文件
echo ""
echo "📝 Generating versions.json..."

JSON_TEMP=$(mktemp)
trap "rm -f ${TEMP_FILE} ${JSON_TEMP}" EXIT

# 开始生成 JSON
cat > "${JSON_TEMP}" << JSONHEADER
{
  "description": "Alpine 与 MariaDB/MySQL 版本对应关系",
  "author": "tekintian <tekintian@gmail.com>",
  "generated": "${GENERATED_DATE}",
  "versions": [
JSONHEADER

# 添加版本数据
FIRST=true
for ALPINE_VER in $ALPINE_VERSIONS; do
    # 获取版本信息（从临时文件中提取）
    MARIADB_VER=$(grep "Alpine ${ALPINE_VER}" -A 5 "${TEMP_FILE}" | grep "MariaDB" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
    MYSQL_VER=$(grep "Alpine ${ALPINE_VER}" -A 5 "${TEMP_FILE}" | grep "MySQL" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
    
    if [ -n "$MARIADB_VER" ] || [ -n "$MYSQL_VER" ]; then
        # 确定状态
        STATUS="stable"
        if echo "$ALPINE_VER" | grep -qE "^(3.20|3.21)$"; then
            if [ "$MARIADB_VER" = "10.11.16" ] || [ "$MARIADB_VER" = "11.4.10" ]; then
                STATUS="recommended"
            elif [ "$MARIADB_VER" = "11.4.10" ]; then
                STATUS="latest"
            fi
        elif echo "$ALPINE_VER" | grep -qE "^(3.18|3.22|3.23)$"; then
            STATUS="maintenance"
        fi
        
        # 添加逗号（除了第一个）
        if [ "$FIRST" = true ]; then
            FIRST=false
        else
            printf ",\n" >> "${JSON_TEMP}"
        fi
        
        # 写入 JSON 条目
        printf '    {\n' >> "${JSON_TEMP}"
        printf '      "alpine": "%s",\n' "${ALPINE_VER}" >> "${JSON_TEMP}"
        printf '      "mariadb": "%s",\n' "${MARIADB_VER:-N/A}" >> "${JSON_TEMP}"
        printf '      "mysql": "%s",\n' "${MYSQL_VER:-N/A}" >> "${JSON_TEMP}"
        printf '      "status": "%s",\n' "${STATUS}" >> "${JSON_TEMP}"
        printf '      "tags": {\n' >> "${JSON_TEMP}"
        printf '        "mariadb": "tekintian/mariadb:%s-alpine%s",\n' "${MARIADB_VER:-N/A}" "${ALPINE_VER}" >> "${JSON_TEMP}"
        printf '        "mysql": "tekintian/mysql:%s-alpine%s"\n' "${MYSQL_VER:-N/A}" "${ALPINE_VER}" >> "${JSON_TEMP}"
        printf '      }\n' >> "${JSON_TEMP}"
        printf '    }' >> "${JSON_TEMP}"
    fi
done

echo "" >> "${JSON_TEMP}"

# 添加默认配置
RECOMMENDED_ALPINE="3.20"
RECOMMENDED_MARIADB=$(grep "Alpine ${RECOMMENDED_ALPINE}" -A 5 "${TEMP_FILE}" | grep "MariaDB" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
RECOMMENDED_MYSQL=$(grep "Alpine ${RECOMMENDED_ALPINE}" -A 5 "${TEMP_FILE}" | grep "MySQL" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)

cat >> "${JSON_TEMP}" << JSONFOOTER
  ],
  "defaults": {
    "alpine": "${RECOMMENDED_ALPINE}",
    "mariadb": "${RECOMMENDED_MARIADB:-N/A}",
    "mysql": "${RECOMMENDED_MYSQL:-N/A}",
    "recommended_tag": "tekintian/mariadb:${RECOMMENDED_MARIADB:-N/A}-alpine${RECOMMENDED_ALPINE}"
  }
}
JSONFOOTER

# 替换 JSON 文件
cp "${JSON_TEMP}" "${JSON_FILE}"

echo ""
echo "========================================="
echo "  ✅ Version table updated!"
echo "========================================="
echo ""
echo "📄 Updated files:"
echo "   - ${VERSIONS_FILE}"
echo "   - ${JSON_FILE}"
echo ""
echo "💡 Next steps:"
echo "  1. Review the updated files"
echo "  2. Commit changes: git add VERSIONS.md versions.json"
echo "  3. Commit: git commit -m 'Update version table'"
echo ""
