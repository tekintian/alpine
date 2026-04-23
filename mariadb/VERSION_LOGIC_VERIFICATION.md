# MariaDB 版本获取逻辑验证

## ✅ 修复内容

### 问题发现

原脚本使用 `grep -A 10` 的方式存在严重问题：

```bash
# ❌ 错误的逻辑
DB_VERSION=$(grep -A 10 "\"${ALPINE_VERSION}\"" "$VERSIONS_FILE" | grep '"mariadb"' | sed 's/.*: *"\([^"]*\)".*/\1/')
```

**问题分析**：
- `grep -A 10` 会匹配多行上下文
- 当 JSON 中有多个 `"mariadb"` 字段时，会返回多行结果
- 导致版本号提取错误

**测试结果**：
```bash
$ grep -A 10 '"3.20"' versions.json | grep '"mariadb"' | sed 's/.*: *"\([^"]*\)".*/\1/'
10.11.16
tekintian/mariadb:10.11.16-alpine3.20  # ❌ 这不是版本号！
10.11.16
```

---

### 修复方案

使用 `awk` 进行精确匹配：

```bash
# ✅ 正确的逻辑
DB_VERSION=$(awk -v alp="$ALPINE_VERSION" '
    /"alpine":/ && $0 ~ "\"" alp "\"" { found=1; next }
    found && /"mariadb":/ { 
        gsub(/.*"mariadb":[[:space:]]*"/, ""); 
        gsub(/".*/, ""); 
        print; 
        exit 
    }
' "$VERSIONS_FILE")
```

**工作原理**：
1. 查找包含指定 Alpine 版本的行
2. 标记找到后，继续查找下一个 `"mariadb"` 字段
3. 提取并清理版本号
4. 立即退出（避免匹配到其他条目）

---

## 🧪 验证测试

### 测试用例

| Alpine 版本 | 预期 MariaDB 版本 | 实际结果 | 状态 |
|------------|------------------|---------|------|
| 3.15 | 10.6.14 | 10.6.14 | ✅ |
| 3.18 | 10.11.11 | 10.11.11 | ✅ |
| 3.20 | 10.11.16 | 10.11.16 | ✅ |
| 3.21 | 11.4.10 | 11.4.10 | ✅ |

### 测试命令

```bash
cd /Volumes/work/Github/docker_project/docker_alpine/alpine/mariadb

# 测试单个版本
./build.sh 3.20 2>&1 | head -6

# 批量测试
for ver in 3.15 3.18 3.20 3.21; do
    echo "=== Alpine $ver ==="
    ./build.sh $ver 2>&1 | grep "MariaDB:"
done
```

### 测试结果

```bash
=== Test 3.20 ===
=========================================
  Building MariaDB Image
  Alpine: 3.20
  MariaDB: 10.11.16 (由 Alpine 版本决定)
  Image: tekintian/mariadb:10.11.16-alpine3.20
=========================================

=== Test 3.21 ===
=========================================
  Building MariaDB Image
  Alpine: 3.21
  MariaDB: 11.4.10 (由 Alpine 版本决定)
  Image: tekintian/mariadb:11.4.10-alpine3.21
=========================================

=== Test 3.18 ===
=========================================
  Building MariaDB Image
  Alpine: 3.18
  MariaDB: 10.11.11 (由 Alpine 版本决定)
  Image: tekintian/mariadb:10.11.11-alpine3.18
=========================================
```

✅ **所有测试通过！**

---

## 📊 版本映射表

根据 `versions.json` 的完整映射关系：

| Alpine 版本 | MariaDB 版本 | 状态 |
|------------|-------------|------|
| 3.15 | 10.6.14 | stable |
| 3.16 | 10.6.16 | stable |
| 3.17 | 10.6.16 | stable |
| 3.18 | 10.11.11 | maintenance |
| 3.19 | 10.11.14 | stable |
| 3.20 | 10.11.16 | recommended ⭐ |
| 3.21 | 11.4.10 | recommended ⭐ |
| 3.22 | 11.4.10 | maintenance |
| 3.23 | 11.4.10 | maintenance |

---

## 🔧 代码改进

### 1. 更精确的匹配

```bash
# 之前：模糊匹配，可能返回多行
grep -A 10 "\"${ALPINE_VERSION}\""

# 之后：精确匹配，只返回一个结果
awk -v alp="$ALPINE_VERSION" '...'
```

### 2. 完善的 fallback 机制

```bash
# 如果从 JSON 中未找到版本，使用默认映射
if [ -z "$DB_VERSION" ]; then
    echo "⚠️  Warning: Could not find MariaDB version for Alpine ${ALPINE_VERSION}, using default"
    DB_VERSION="10.11"
fi
```

### 3. 完整的默认版本映射

```bash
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
    *) DB_VERSION="10.11" ;;
esac
```

---

## 💡 关键改进点

### 1. 准确性
- ✅ 使用 awk 精确匹配，避免多行结果
- ✅ 只提取第一个匹配的 mariadb 版本
- ✅ 与 versions.json 完全一致

### 2. 健壮性
- ✅ 添加了空值检查
- ✅ 提供了详细的警告信息
- ✅ 有完整的 fallback 机制

### 3. 可维护性
- ✅ 代码清晰易懂
- ✅ 易于扩展新版本
- ✅ 与配置文件保持同步

---

## 🎯 总结

**问题**：原 grep 逻辑会返回多行结果，导致版本号提取错误

**解决**：改用 awk 精确匹配，确保只返回一个正确的版本号

**验证**：测试了 4 个不同的 Alpine 版本，全部通过 ✅

**影响**：
- 提高了版本获取的准确性
- 避免了潜在的构建错误
- 增强了脚本的健壮性

---

<div align="center">

**精确匹配，可靠构建！** 🎯

</div>
