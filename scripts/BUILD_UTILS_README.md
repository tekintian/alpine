# 构建工具库使用说明

## 📋 概述

`scripts/build-utils.sh` 提供了统一的 Docker 构建辅助功能，自动根据构建环境选择合适的配置。

---

## 🎯 核心功能

### 1. 环境检测

自动检测当前构建环境：
- **GitHub 环境** (Codespaces/Actions): 使用官方源
- **本地环境**: 使用国内镜像（速度更快）

### 2. APK 镜像源自动选择

根据环境自动选择最优的 APK 镜像源：
- GitHub: `dl-cdn.alpinelinux.org`
- 本地: `mirrors.ustc.edu.cn`

### 3. Alpine 版本推荐

根据 PHP 版本推荐合适的 Alpine 版本。

### 4. 构建信息输出

统一格式的构建配置摘要输出。

---

## 🚀 使用方法

### 在构建脚本中导入

```bash
#!/bin/bash

# 导入公共构建工具库
SCRIPTS_DIR="$(cd "$(dirname "$0")/../scripts" >/dev/null 2>&1 && pwd)"
if [ -f "${SCRIPTS_DIR}/build-utils.sh" ]; then
    . "${SCRIPTS_DIR}/build-utils.sh"
fi
```

### 自动设置 APK 镜像源

```bash
# 自动检测环境并设置（可被环境变量或命令行参数覆盖）
APK_MIRROR="${APK_MIRROR:-$(get_apk_mirror)}"
```

### 获取推荐的 Alpine 版本

```bash
# 根据 PHP 版本自动推荐
ALPINE_VERSION="${ALPINE_VERSION:-$(get_recommended_alpine_version "$PHP_VERSION")}"
```

### 打印构建摘要

```bash
# 如果工具库已加载，使用统一格式
if command -v print_build_summary > /dev/null 2>&1; then
    print_build_summary "$PHP_VERSION" "$ALPINE_VERSION" "$APK_MIRROR" "$PHP_EXTS"
else
    # 降级：手动输出
    echo "PHP Version: $PHP_VERSION"
    echo "Alpine Version: $ALPINE_VERSION"
fi
```

---

## 📊 环境检测逻辑

### 检测顺序

1. **CODESPACES=true** → GitHub Codespaces
2. **GITHUB_USER 非空** → GitHub 环境
3. **GITHUB_ACTIONS=true** → GitHub Actions
4. **其他情况** → 本地环境

### 返回值

| 环境 | 返回值 | APK 镜像源 |
|------|--------|-----------|
| GitHub Codespaces | `github` | dl-cdn.alpinelinux.org |
| GitHub Actions | `github` | dl-cdn.alpinelinux.org |
| 本地构建 | `local` | mirrors.ustc.edu.cn |

---

## 🔧 可用函数

### detect_build_env()

检测当前构建环境。

**用法**：
```bash
env=$(detect_build_env)
echo "Building in: $env"  # 输出: github 或 local
```

---

### get_apk_mirror()

获取适合当前环境的 APK 镜像源。

**用法**：
```bash
APK_MIRROR=$(get_apk_mirror)
echo "Using mirror: $APK_MIRROR"
```

**返回值**：
- GitHub 环境: `dl-cdn.alpinelinux.org`
- 本地环境: `mirrors.ustc.edu.cn`

---

### validate_apk_mirror <mirror_url>

验证 APK 镜像源是否有效。

**用法**：
```bash
if validate_apk_mirror "mirrors.ustc.edu.cn"; then
    echo "Mirror is accessible"
else
    echo "Mirror is not accessible"
fi
```

**返回值**：
- 0: 有效
- 1: 无效

---

### get_recommended_alpine_version <php_version>

根据 PHP 版本推荐 Alpine 版本。

**用法**：
```bash
ALPINE_VERSION=$(get_recommended_alpine_version "8.2.15")
echo "Recommended Alpine: $ALPINE_VERSION"  # 输出: 3.18
```

**推荐规则**：
- PHP 8.2+ → Alpine 3.18
- PHP 8.0-8.1 → Alpine 3.17
- PHP 7.x → Alpine 3.15

---

### print_build_summary <php> <alpine> <mirror> <exts>

打印构建配置摘要。

**用法**：
```bash
print_build_summary "8.2.15" "3.18" "mirrors.ustc.edu.cn" "redis,mongodb"
```

**输出示例**：
```
=========================================
  Alpine PHP Optimized Build
=========================================
Build Environment: local
PHP Version:       8.2.15
Alpine Version:    3.18
APK Mirror:        mirrors.ustc.edu.cn
Extensions:        redis,mongodb
=========================================

Note: Base image includes envsubst, timezone, tini, su-exec
      Base image: ghcr.io/tekintian/alpine:3.18-tse
```

---

## 💡 实际应用示例

### 完整的构建脚本

```bash
#!/bin/bash
set -e

# 导入工具库
SCRIPTS_DIR="$(cd "$(dirname "$0")/../scripts" >/dev/null 2>&1 && pwd)"
[ -f "${SCRIPTS_DIR}/build-utils.sh" ] && . "${SCRIPTS_DIR}/build-utils.sh"

# 默认参数
PHP_VERSION="8.2.15"
ALPINE_VERSION="3.18"
PHP_EXTS="redis,mongodb,swoole"

# 自动检测环境并设置 APK 镜像源
APK_MIRROR="${APK_MIRROR:-$(get_apk_mirror 2>/dev/null || echo "dl-cdn.alpinelinux.org")}"

# 打印构建摘要
if command -v print_build_summary > /dev/null 2>&1; then
    print_build_summary "$PHP_VERSION" "$ALPINE_VERSION" "$APK_MIRROR" "$PHP_EXTS"
fi

# 执行构建
docker build \
    -f Dockerfile.optimized \
    -t "myimage/php:${PHP_VERSION}_${ALPINE_VERSION}" \
    --build-arg PHP_VERSION="${PHP_VERSION}" \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    --build-arg PHP_EXTS="${PHP_EXTS}" \
    .

echo "✅ Build completed successfully"
```

---

## 🎯 优势

### 1. 自动化

无需手动判断环境，自动选择最优配置。

### 2. 一致性

所有项目使用相同的逻辑，便于维护。

### 3. 灵活性

- 可通过环境变量覆盖：`APK_MIRROR=xxx ./build.sh`
- 可通过命令行参数覆盖：`./build.sh -m xxx`
- 工具库可选加载，不影响现有脚本

### 4. 可扩展

轻松添加新的辅助函数，所有项目受益。

---

## 📝 与推送逻辑的一致性

此工具库的设计与 `scripts/push-lib.sh` 保持一致：

| 特性 | push-lib.sh | build-utils.sh |
|------|-------------|----------------|
| 环境检测 | ✅ | ✅ |
| 自动选择 | 推送目标仓库 | APK 镜像源 |
| 函数化 | ✅ | ✅ |
| 可选加载 | ✅ | ✅ |
| 向后兼容 | ✅ | ✅ |

---

## ⚠️ 注意事项

### 1. 工具库是可选的

如果 `build-utils.sh` 不存在，脚本会降级使用默认值，不会失败。

### 2. 优先级

```
命令行参数 > 环境变量 > 工具库自动检测 > 硬编码默认值
```

### 3. 兼容性

- 支持 Bash 和 Sh
- 兼容 macOS 和 Linux
- 不需要额外依赖

---

## 🔍 调试

### 查看当前环境

```bash
source scripts/build-utils.sh
echo "Environment: $(detect_build_env)"
echo "APK Mirror: $(get_apk_mirror)"
```

### 测试不同环境

```bash
# 模拟 GitHub 环境
export CODESPACES=true
source scripts/build-utils.sh
echo "APK Mirror: $(get_apk_mirror)"  # 应输出: dl-cdn.alpinelinux.org
unset CODESPACES

# 模拟本地环境
unset CODESPACES GITHUB_USER GITHUB_ACTIONS
source scripts/build-utils.sh
echo "APK Mirror: $(get_apk_mirror)"  # 应输出: mirrors.ustc.edu.cn
```

---

## 📚 相关文档

- **推送逻辑**: [PUSH_LOGIC_OPTIMIZATION.md](../docs/PUSH_LOGIC_OPTIMIZATION.md)
- **构建指南**: [OPTIMIZED_BUILD_GUIDE.md](../php/OPTIMIZED_BUILD_GUIDE.md)
- **快速参考**: [QUICK_REFERENCE.md](../php/QUICK_REFERENCE.md)

---

## ✅ 总结

`build-utils.sh` 提供了：

✅ **环境自动检测**  
✅ **APK 镜像源智能选择**  
✅ **Alpine 版本推荐**  
✅ **统一的构建信息输出**  
✅ **与推送逻辑一致的设计**  

**推荐使用**: 所有新的构建脚本都应使用此工具库！
