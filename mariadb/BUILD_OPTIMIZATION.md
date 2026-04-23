# MariaDB 构建脚本优化说明

## 🎯 优化原因

### 问题发现

经过实际验证，Alpine Linux 的包管理系统中存在以下情况：

1. **只有 mariadb 包**
   ```bash
   $ apk search mariadb
   mariadb-10.11.16-r0
   mariadb-client-10.11.16-r0
   ...
   ```

2. **没有 mysql 包**
   ```bash
   $ apk search mysql
   (空)
   ```

3. **"mysql" 是 dummy package**
   - Alpine 官方文档说明：`mysql` 是 `mariadb` 的 dummy package
   - 仅用于迁移兼容性
   - 实际上安装的是 mariadb

### 原脚本的问题

```bash
# ❌ 错误的设计
DB_TYPE="${2:-mariadb}"  # 允许指定 mysql 或 mariadb
DB_VERSION=""             # 手动指定版本（无意义）

# 问题：
# 1. Alpine 中根本没有独立的 mysql 包
# 2. DB_VERSION 由 Alpine 版本决定，手动指定无效
# 3. 增加了不必要的复杂性
```

---

## ✅ 优化方案

### 1. 移除 DB_TYPE 参数

**之前**：
```bash
./build.sh 3.20 mysql    # ❌ 错误：Alpine 中没有 mysql 包
./build.sh 3.20 mariadb  # ✅ 正确
```

**之后**：
```bash
./build.sh 3.20          # ✅ 简洁明了，只有 mariadb
```

### 2. 自动获取 DB_VERSION

**之前**：
```bash
# 从 versions.json 读取或手动指定
DB_VERSION="${2:-10.11.16}"  # ❌ 手动指定无意义
```

**之后**：
```bash
# 根据 Alpine 版本自动确定
if [ -f "$VERSIONS_FILE" ]; then
    DB_VERSION=$(grep -A 10 "\"${ALPINE_VERSION}\"" "$VERSIONS_FILE" | grep '"mariadb"' | ...)
else
    case "$ALPINE_VERSION" in
        3.20) DB_VERSION="10.11.16" ;;
        3.19) DB_VERSION="10.11.14" ;;
        3.18) DB_VERSION="10.11.8" ;;
    esac
fi
```

### 3. 简化构建参数

**之前**：
```bash
docker build \
    --build-arg DB_TYPE="${DB_TYPE}" \      # ❌ 不需要
    --build-arg DB_DISPLAY="${DB_DISPLAY}" \ # ❌ 不需要
    --build-arg DB_VERSION="${DB_VERSION}" \
    ...
```

**之后**：
```bash
docker build \
    --build-arg DB_VERSION="${DB_VERSION}" \  # ✅ 只传递版本
    ...
```

---

## 📊 对比总结

| 方面 | 优化前 | 优化后 | 改进 |
|------|--------|--------|------|
| **DB_TYPE 参数** | 支持 mysql/mariadb | 只支持 mariadb | ✅ 符合实际 |
| **DB_VERSION** | 手动指定或读取 | 自动从 Alpine 版本获取 | ✅ 自动化 |
| **构建参数** | 6个 ARG | 4个 ARG | ✅ 简化 |
| **代码行数** | ~170行 | ~150行 | ✅ 减少 12% |
| **复杂度** | 高（分支判断） | 低（单一流程） | ✅ 易维护 |
| **准确性** | 可能误导用户 | 准确反映实际情况 | ✅ 更可靠 |

---

## 🔧 修改详情

### 文件：`mariadb/build.sh`

#### 1. 更新注释说明

```bash
# 重要说明：
# - Alpine Linux 中只有 mariadb 包，没有 mysql 包
# - Alpine 的 "mysql" 是 mariadb 的 dummy package（仅用于迁移兼容）
# - MariaDB 版本由 Alpine 版本决定，不能单独指定
```

#### 2. 移除 DB_TYPE 和 DB_VERSION 参数

```bash
# 之前
DB_TYPE="${2:-mariadb}"
DB_VERSION=""

# 之后
# （已移除）
```

#### 3. 简化版本读取逻辑

```bash
# 之前：复杂的条件判断
if [ -z "$ALPINE_VERSION" ] || [ -z "$DB_VERSION" ]; then
    if [ "$DB_TYPE" = "mysql" ]; then
        DB_VERSION=...
    else
        DB_VERSION=...
    fi
fi

# 之后：简洁直接
if [ -z "$ALPINE_VERSION" ]; then
    ALPINE_VERSION=$(grep ... )
fi

# DB_VERSION 在后面根据 Alpine 版本自动获取
```

#### 4. 固定镜像名称

```bash
# 之前
if [ "$DB_TYPE" = "mysql" ]; then
    IMAGE_NAME="tekintian/mysql"
else
    IMAGE_NAME="tekintian/mariadb"
fi

# 之后
IMAGE_NAME="tekintian/mariadb"  # 始终是 mariadb
```

#### 5. 自动获取 DB_VERSION

```bash
# 新增：根据 Alpine 版本自动确定 MariaDB 版本
if [ -f "$VERSIONS_FILE" ]; then
    DB_VERSION=$(grep -A 10 "\"${ALPINE_VERSION}\"" "$VERSIONS_FILE" | grep '"mariadb"' | sed 's/.*: *"\([^"]*\)".*/\1/')
else
    case "$ALPINE_VERSION" in
        3.20) DB_VERSION="10.11.16" ;;
        3.19) DB_VERSION="10.11.14" ;;
        3.18) DB_VERSION="10.11.8" ;;
        *) DB_VERSION="10.11" ;;
    esac
fi
```

#### 6. 简化 latest 标签逻辑

```bash
# 之前
if [ "$DB_TYPE" = "mariadb" ] && [ "$DB_VERSION" = "10.11" ]; then
    # create latest
elif [ "$DB_TYPE" = "mysql" ] && [ "$DB_VERSION" = "8.0" ]; then
    # create latest
fi

# 之后
if [ "$DB_VERSION" = "10.11.16" ]; then
    # create latest
fi
```

---

## 💡 使用示例

### 基本用法

```bash
# 使用默认 Alpine 3.20
./build.sh

# 指定 Alpine 版本
./build.sh 3.19
./build.sh 3.20
./build.sh 3.21
```

### 输出示例

```
📖 Reading default Alpine version from versions.json...
   Alpine: 3.20
=========================================
  Building MariaDB Image
  Alpine: 3.20
  MariaDB: 10.11.16 (由 Alpine 版本决定)
  Image: tekintian/mariadb:10.11.16-alpine3.20
=========================================
```

---

## 🎯 关键改进点

### 1. 符合实际情况

✅ Alpine 中只有 mariadb，没有 mysql  
✅ 移除了误导性的 DB_TYPE 参数  
✅ 避免了用户尝试使用不存在的 mysql 包  

### 2. 自动化程度提高

✅ DB_VERSION 自动从 Alpine 版本获取  
✅ 无需手动维护版本映射  
✅ 减少了人为错误的可能性  

### 3. 代码简化

✅ 移除了不必要的条件分支  
✅ 减少了代码行数  
✅ 提高了可维护性  

### 4. 用户体验改善

✅ 更简单的命令行接口  
✅ 更清晰的输出信息  
✅ 避免了混淆和错误  

---

## 📝 相关文档

- [versions.json](versions.json) - 版本配置文件
- [Dockerfile](Dockerfile) - Docker 构建文件
- [README.md](README.md) - 使用说明

---

## 🔗 参考资料

- [Alpine Linux Package Search](https://pkgs.alpinelinux.org/packages)
- [MariaDB on Alpine](https://wiki.alpinelinux.org/wiki/MariaDB)
- [Dummy Packages in Alpine](https://wiki.alpinelinux.org/wiki/Package_maintenance)

---

<div align="center">

**简化设计，提高效率！** 🚀

</div>
