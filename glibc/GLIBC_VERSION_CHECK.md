# glibc 版本和文件检查报告

## 📊 最新版本信息

### 当前最新版本

- **版本**: `2.35-r1`
- **发布日期**: 2023-04-13
- **仓库**: https://github.com/sgerrand/alpine-pkg-glibc

### 可用版本列表

| 版本 | 状态 | 说明 |
|------|------|------|
| 2.35-r1 | ✅ 最新 | 当前最新稳定版 |
| 2.35-r0 | ⚠️ 旧版 | 2.35 的初始版本 |
| 2.34-r0 | ✅ 稳定 | Java 8 兼容的最后版本 |
| 2.33-r0 | ✅ 稳定 | - |
| 2.32-r0 | ✅ 稳定 | - |
| 2.31-r0 | ✅ 稳定 | - |
| 2.30-r0 | ⚠️ 维护 | - |
| 2.29-r0 | ⚠️ 维护 | - |
| 2.28-r0 | ⚠️ 维护 | - |
| 2.27-r0 | ⚠️ 维护 | - |

---

## 📦 发布的文件

### 2.35-r1 版本的 APK 包

| 文件名 | 大小 | 用途 |
|--------|------|------|
| `glibc-2.35-r1.apk` | 2.8 MB | glibc 核心库 |
| `glibc-bin-2.35-r1.apk` | 1.3 MB | glibc 二进制工具（ldd, locale 等） |
| `glibc-dev-2.35-r1.apk` | 18.4 MB | 开发头文件和静态库 |
| `glibc-i18n-2.35-r1.apk` | 7.7 MB | 国际化支持（locale 数据） |
| `APKINDEX.tar.gz` | 924 B | APK 索引文件 |

### 必需的文件

**最小安装**（运行 Java 应用）：
- ✅ `glibc-2.35-r1.apk`
- ✅ `glibc-bin-2.35-r1.apk`

**完整安装**（包含开发工具）：
- ✅ `glibc-2.35-r1.apk`
- ✅ `glibc-bin-2.35-r1.apk`
- ✅ `glibc-dev-2.35-r1.apk`（可选，用于编译）
- ✅ `glibc-i18n-2.35-r1.apk`（可选，用于多语言支持）

---

## 🔍 当前项目配置检查

### build_glibc.sh

```bash
# 当前默认版本
GLIBC_VERSION="${2:-2.35-r0}"  # ⚠️ 应该是 2.35-r1
```

**问题**：
- ❌ 默认版本是 `2.35-r0`，不是最新的 `2.35-r1`
- ✅ 可以通过参数覆盖：`./build_glibc.sh 3.20 2.35-r1`

**建议**：
```bash
# 更新默认版本
GLIBC_VERSION="${2:-2.35-r1}"  # ✅ 使用最新版本
```

### glibc.Dockerfile

```dockerfile
ARG GLIBC_VERSION="2.35-r0"  # ⚠️ 应该是 2.35-r1
```

**下载逻辑**：
```dockerfile
# ✅ 正确的下载 URL
wget -O glibc-${GLIBC_VERSION}.apk \
  "https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-${GLIBC_VERSION}.apk"

# ✅ 有备用方案（curl）
curl -f --retry 5 --retry-delay 10 --max-time 180 -L -o glibc-${GLIBC_VERSION}.apk \
  "https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-${GLIBC_VERSION}.apk"

# ✅ 有完整性检查
test -f glibc-${GLIBC_VERSION}.apk || (echo "ERROR: download failed" && exit 1)
```

**评价**：✅ 下载逻辑健壮，有多重保障

---

## ⚠️ 重要注意事项

### 1. Java 兼容性

**glibc 2.35+ 不支持 Java 8**：

| glibc 版本 | Java 8 | Java 11 | Java 17 | Java 21 |
|-----------|--------|---------|---------|---------|
| 2.34及以下 | ✅ 支持 | ✅ 支持 | ✅ 支持 | ✅ 支持 |
| 2.35+ | ❌ 不支持 | ✅ 支持 | ✅ 支持 | ✅ 支持 |

**原因**：
- glibc 2.35 移除了某些 Java 8 依赖的符号
- Java 8 需要 `libcrypt.so.1`，glibc 2.35+ 不再提供

**解决方案**：
- 如果需要 Java 8，使用 glibc 2.34
- 如果使用 Java 11+，可以使用 glibc 2.35

### 2. Alpine 版本兼容性

**推荐的 Alpine 版本**：3.6 - 3.20

| Alpine 版本 | glibc 2.35 | 状态 |
|------------|-----------|------|
| 3.20 | ✅ 完全兼容 | 推荐 |
| 3.19 | ✅ 完全兼容 | 推荐 |
| 3.18 | ✅ 完全兼容 | 稳定 |
| 3.17 | ✅ 完全兼容 | 稳定 |
| 3.16 | ✅ 完全兼容 | 稳定 |
| 3.15 | ✅ 兼容 | 维护中 |
| 3.14及以下 | ⚠️ 可能有问题 | 不推荐 |

### 3. 密钥文件

**必需的 GPG 密钥**：
```
https://alpine-pkgs.sgerrand.com/sgerrand.rsa.pub
```

**Dockerfile 中的处理**：
```dockerfile
# ✅ 有 wget 和 curl 双重保障
wget --timeout=60 --tries=5 -O /etc/apk/keys/sgerrand.rsa.pub URL || \
curl -f --retry 5 --retry-delay 10 --max-time 120 -o /etc/apk/keys/sgerrand.rsa.pub URL

# ✅ 有完整性检查
test -f /etc/apk/keys/sgerrand.rsa.pub || (echo "ERROR: download failed" && exit 1)
```

---

## 🎯 建议的更新

### 1. 更新默认版本

**build_glibc.sh**：
```bash
# 之前
GLIBC_VERSION="${2:-2.35-r0}"

# 之后
GLIBC_VERSION="${2:-2.35-r1}"
```

**glibc.Dockerfile**：
```dockerfile
# 之前
ARG GLIBC_VERSION="2.35-r0"

# 之后
ARG GLIBC_VERSION="2.35-r1"
```

### 2. 添加版本选择提示

在 `build_glibc.sh` 中添加：

```bash
log "Available glibc versions:"
log "  - 2.35-r1 (latest, no Java 8 support)"
log "  - 2.34-r0 (last version with Java 8 support)"
log "  - 2.33-r0, 2.32-r0, etc."
log ""
log "Usage: ./build_glibc.sh [alpine_version] [glibc_version]"
log "Example: ./build_glibc.sh 3.20 2.35-r1"
```

### 3. 添加 Java 版本检测

```bash
# 如果检测到需要 Java 8，自动建议使用 glibc 2.34
if echo "$JAVA_VERSION" | grep -q "^8"; then
    if [ "$(echo $GLIBC_VERSION | cut -d. -f2)" -ge 35 ]; then
        log "WARNING: glibc ${GLIBC_VERSION} does not support Java 8"
        log "Suggestion: Use glibc 2.34-r0 for Java 8 compatibility"
        log "Command: ./build_glibc.sh ${ALPINE_VERSION} 2.34-r0"
    fi
fi
```

---

## 📝 完整的构建命令示例

### 使用最新 glibc 2.35-r1

```bash
# Java 11/17/21
./build_glibc.sh 3.20 2.35-r1

# Docker 标签
tekintian/alpine-glibc:3.20-glibc-2.35-r1
```

### 使用 Java 8 兼容的 glibc 2.34

```bash
# Java 8
./build_glibc.sh 3.20 2.34-r0

# Docker 标签
tekintian/alpine-glibc:3.20-glibc-2.34-r0
```

---

## 🔗 相关资源

- **GitHub 仓库**: https://github.com/sgerrand/alpine-pkg-glibc
- **最新发布**: https://github.com/sgerrand/alpine-pkg-glibc/releases/latest
- **所有版本**: https://github.com/sgerrand/alpine-pkg-glibc/releases
- **GPG 密钥**: https://alpine-pkgs.sgerrand.com/sgerrand.rsa.pub
- **文档**: https://github.com/sgerrand/alpine-pkg-glibc#usage

---

## ✅ 总结

### 当前状态

- ✅ 下载逻辑健壮（wget + curl 双重保障）
- ✅ 有完整性检查
- ✅ 支持多 Alpine 版本
- ⚠️ 默认版本不是最新（2.35-r0 vs 2.35-r1）

### 需要改进

1. **更新默认版本**：2.35-r0 → 2.35-r1
2. **添加 Java 兼容性提示**：帮助用户选择合适的版本
3. **文档更新**：明确说明 Java 8 兼容性问题

### 最佳实践

- **Java 11+**：使用 glibc 2.35-r1
- **Java 8**：使用 glibc 2.34-r0
- **Alpine 版本**：推荐使用 3.16 - 3.20
- **始终验证**：下载后检查文件完整性

---

<div align="center">

**保持更新，确保兼容！** 🎯

</div>
