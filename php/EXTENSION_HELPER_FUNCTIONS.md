# PHP 扩展通用工具函数使用指南

## 📋 概述

在 `docker-php-entrypoint` 中提供了两个通用工具函数，用于检查 PHP 扩展的安装和启用状态。这些函数可以被其他扩展的控制逻辑复用。

---

## 🔧 通用函数

### **1. is_ext_installed()**

检查扩展是否已安装（通过 `.so` 文件存在性判断）

```bash
# 函数定义
is_ext_installed() {
    local ext_name="$1"
    if [ -n "${PHP_EXT_DIR}" ] && find "${PHP_EXT_DIR}" -name "${ext_name}.so" -type f 2>/dev/null | grep -q .; then
        return 0  # true: 已安装
    fi
    return 1  # false: 未安装
}
```

**使用方法**:
```bash
if is_ext_installed "redis"; then
    echo "Redis extension is installed"
else
    echo "Redis extension is NOT installed"
fi
```

**返回值**:
- `0` (true): 扩展已安装（`.so` 文件存在）
- `1` (false): 扩展未安装

---

### **2. is_ext_enabled()**

检查扩展是否已启用（通过 `php -m` 输出判断）

```bash
# 函数定义
is_ext_enabled() {
    local ext_name="$1"
    if php -m 2>/dev/null | grep -qi "^${ext_name}$"; then
        return 0  # true: 已启用
    fi
    return 1  # false: 未启用
}
```

**使用方法**:
```bash
if is_ext_enabled "mongodb"; then
    echo "MongoDB extension is enabled"
else
    echo "MongoDB extension is NOT enabled"
fi
```

**返回值**:
- `0` (true): 扩展已启用（在 `php -m` 列表中）
- `1` (false): 扩展未启用

---

## 💡 使用场景

### **场景 A: 条件启用扩展**

```bash
# 只在扩展已安装但未启用时才启用
EXT_NAME="xdebug"

if is_ext_installed "${EXT_NAME}"; then
    if ! is_ext_enabled "${EXT_NAME}"; then
        echo "Enabling ${EXT_NAME}..."
        docker-php-ext-enable "${EXT_NAME}"
    else
        echo "${EXT_NAME} is already enabled"
    fi
else
    echo "⚠️  ${EXT_NAME} is not installed"
fi
```

---

### **场景 B: 批量检查扩展状态**

```bash
# 检查多个扩展的状态
EXTENSIONS=("redis" "mongodb" "swoole" "xdebug")

for ext in "${EXTENSIONS[@]}"; do
    if is_ext_installed "${ext}"; then
        INSTALLED="✅"
    else
        INSTALLED="❌"
    fi
    
    if is_ext_enabled "${ext}"; then
        ENABLED="✅"
    else
        ENABLED="⚪"
    fi
    
    printf "%-15s Installed: %s  Enabled: %s\n" "${ext}" "${INSTALLED}" "${ENABLED}"
done
```

**输出示例**:
```
redis           Installed: ✅  Enabled: ✅
mongodb         Installed: ✅  Enabled: ✅
swoole          Installed: ❌  Enabled: ⚪
xdebug          Installed: ✅  Enabled: ⚪
```

---

### **场景 C: 环境变量控制扩展**

```bash
# 通用扩展控制函数
control_extension() {
    local ext_name="$1"
    local action="$2"  # "enable" or "disable"
    
    case "${action}" in
        enable)
            if ! is_ext_installed "${ext_name}"; then
                echo "⚠️  ${ext_name} not installed"
                return 1
            fi
            
            if ! is_ext_enabled "${ext_name}"; then
                echo "🔧 Enabling ${ext_name}..."
                docker-php-ext-enable "${ext_name}"
                echo "✅ ${ext_name} enabled"
            else
                echo "✅ ${ext_name} already enabled"
            fi
            ;;
        
        disable)
            if is_ext_enabled "${ext_name}"; then
                echo "🔧 Disabling ${ext_name}..."
                docker-php-ext-disable "${ext_name}"
                echo "✅ ${ext_name} disabled"
            else
                echo "✅ ${ext_name} already disabled"
            fi
            ;;
    esac
}

# 使用示例
control_extension "xdebug" "${XDEBUG_ACTION:-enable}"
control_extension "opcache" "${OPCACHE_ACTION:-enable}"
```

---

### **场景 D: 启动时自动配置**

```bash
# 根据环境变量自动配置扩展
AUTO_ENABLE_EXTS="${AUTO_ENABLE_EXTS:-}"  # 逗号分隔的扩展列表

if [ -n "${AUTO_ENABLE_EXTS}" ]; then
    IFS=',' read -ra EXTS <<< "${AUTO_ENABLE_EXTS}"
    
    for ext in "${EXTS[@]}"; do
        ext=$(echo "${ext}" | xargs)  # trim whitespace
        
        if is_ext_installed "${ext}"; then
            if ! is_ext_enabled "${ext}"; then
                echo "Auto-enabling: ${ext}"
                docker-php-ext-enable "${ext}" || echo "⚠️  Failed to enable ${ext}"
            fi
        else
            echo "⚠️  Skipping ${ext}: not installed"
        fi
    done
fi
```

**使用方式**:
```bash
docker run \
  -e AUTO_ENABLE_EXTS="xdebug,redis,mongodb" \
  tekintian/php:8.2-dev
```

---

## 🎯 完整示例：其他扩展的控制逻辑

借鉴 Xdebug 的模式，为其他扩展添加类似的环境变量控制：

### **示例 1: OPcache 控制**

```bash
# OPcache configuration and control
# Usage: docker run -e OPCACHE_ENABLED=1 ...
OPCACHE_INI="${PHP_INI_DIR}/conf.d/opcache.ini"

# Check status
OPCACHE_INSTALLED=false
if is_ext_installed "opcache"; then
    OPCACHE_INSTALLED=true
fi

OPCACHE_ENABLED=false
if [ "${OPCACHE_INSTALLED}" = "true" ] && is_ext_enabled "opcache"; then
    OPCACHE_ENABLED=true
fi

# Control based on environment variable
if [ "${OPCACHE_ENABLED_ENV:-auto}" = "1" ]; then
    if [ "${OPCACHE_INSTALLED}" = "false" ]; then
        echo "⚠️  OPcache not available in this PHP version"
    elif [ "${OPCACHE_ENABLED}" = "false" ]; then
        echo "🔧 Enabling OPcache..."
        docker-php-ext-enable opcache
        echo "✅ OPcache enabled"
    fi
elif [ "${OPCACHE_ENABLED_ENV}" = "0" ]; then
    if [ "${OPCACHE_ENABLED}" = "true" ]; then
        echo "🔧 Disabling OPcache..."
        docker-php-ext-disable opcache
        echo "✅ OPcache disabled"
    fi
fi
```

---

### **示例 2: Swoole/OpenSwoole 控制**

```bash
# Swoole configuration and control
# Usage: docker run -e SWOOLE_ENABLED=1 ...
SWOOLE_INI="${PHP_INI_DIR}/conf.d/swoole.ini"

# Detect which swoole variant is installed
SWOOLE_VARIANT=""
if is_ext_installed "swoole"; then
    SWOOLE_VARIANT="swoole"
elif is_ext_installed "openswoole"; then
    SWOOLE_VARIANT="openswoole"
fi

if [ -n "${SWOOLE_VARIANT}" ]; then
    SWOOLE_ENABLED=false
    if is_ext_enabled "${SWOOLE_VARIANT}"; then
        SWOOLE_ENABLED=true
    fi
    
    # Control
    if [ "${SWOOLE_ENABLED_ENV:-0}" = "1" ]; then
        if [ "${SWOOLE_ENABLED}" = "false" ]; then
            echo "🔧 Enabling ${SWOOLE_VARIANT}..."
            docker-php-ext-enable "${SWOOLE_VARIANT}"
            echo "✅ ${SWOOLE_VARIANT} enabled"
        fi
    elif [ "${SWOOLE_ENABLED_ENV}" = "0" ]; then
        if [ "${SWOOLE_ENABLED}" = "true" ]; then
            echo "🔧 Disabling ${SWOOLE_VARIANT}..."
            docker-php-ext-disable "${SWOOLE_VARIANT}"
            echo "✅ ${SWOOLE_VARIANT} disabled"
        fi
    fi
fi
```

---

## 📊 对比：硬编码 vs 通用函数

| 特性 | 硬编码方式 | 通用函数方式 |
|------|-----------|------------|
| **代码重复** | ❌ 每个扩展都要写一遍 | ✅ 复用函数 |
| **维护成本** | ❌ 修改需要改多处 | ✅ 只需改函数定义 |
| **可读性** | ⚠️ 冗长复杂 | ✅ 简洁清晰 |
| **一致性** | ❌ 容易不一致 | ✅ 统一标准 |
| **扩展性** | ❌ 难以添加新扩展 | ✅ 轻松复用 |

---

## 🚀 最佳实践

### **1. 始终使用通用函数**

```bash
# ❌ 不要这样做
if find /usr/local/lib/php/extensions -name "redis.so" ...; then
    # ...
fi

# ✅ 应该这样做
if is_ext_installed "redis"; then
    # ...
fi
```

### **2. 遵循命名规范**

```bash
# 扩展名使用小写
is_ext_installed "redis"      # ✅
is_ext_installed "Redis"      # ❌

# 环境变量使用大写+下划线
REDIS_ENABLED=1               # ✅
redisEnabled=1                # ❌
```

### **3. 提供清晰的日志**

```bash
if is_ext_installed "xdebug"; then
    if ! is_ext_enabled "xdebug"; then
        echo "🔧 Enabling Xdebug via environment variable..."
        docker-php-ext-enable xdebug
        echo "✅ Xdebug enabled successfully"
    else
        echo "✅ Xdebug is already enabled"
    fi
fi
```

### **4. 处理边界情况**

```bash
# 检查 PHP_EXT_DIR 是否为空
if [ -z "${PHP_EXT_DIR}" ]; then
    echo "⚠️  PHP_EXT_DIR is not set"
    exit 1
fi

# 检查扩展是否存在
if ! is_ext_installed "xdebug"; then
    echo "⚠️  Xdebug not installed"
    return 1
fi
```

---

## 📝 总结

通过使用通用函数 `is_ext_installed()` 和 `is_ext_enabled()`，我们可以：

1. ✅ **减少代码重复**: 一次定义，多次复用
2. ✅ **提高可维护性**: 修改逻辑只需改一处
3. ✅ **增强一致性**: 所有扩展使用相同标准
4. ✅ **简化开发**: 快速为新扩展添加控制逻辑
5. ✅ **提升可读性**: 代码更简洁易懂

这种模式可以应用到任何 PHP 扩展的管理中，是构建健壮 Docker 镜像的最佳实践！🎉
