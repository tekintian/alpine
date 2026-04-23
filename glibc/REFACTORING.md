# glibc Dockerfile 重构说明

## 🎯 重构目标

将 `glibc.Dockerfile` 和 `glibc-i18n.Dockerfile` 合并为一个统一的 Dockerfile，通过构建参数控制功能。

---

## 📊 重构前后对比

### 重构前（两个独立文件）

| 文件 | 功能 | 大小 | 维护成本 |
|------|------|------|---------|
| `glibc.Dockerfile` | glibc + envsubst | ~11 MB | ⚠️ 高 |
| `glibc-i18n.Dockerfile` | glibc + i18n | ~15 MB | ⚠️ 高 |
| **总计** | - | - | **需要维护 2 个文件** |

**问题**：
- ❌ 代码重复（下载逻辑、时区配置等）
- ❌ 维护成本高（需要同步更新两个文件）
- ❌ 灵活性差（无法组合功能）
- ❌ 镜像标签不统一

### 重构后（一个统一文件）

| 构建命令 | 功能 | 镜像标签示例 |
|---------|------|-------------|
| `./build_glibc.sh 3.20 2.35-r1` | glibc + envsubst | `3.20-glibc-2.35-r1` |
| `./build_glibc.sh 3.20 2.35-r1 --i18n` | glibc + envsubst + i18n | `3.20-glibc-2.35-r1-i18n` |
| `./build_glibc.sh 3.20 2.35-r1 --no-envsubst` | 仅 glibc | `3.20-glibc-2.35-r1-minimal` |
| `./build_glibc.sh 3.20 2.35-r1 --i18n --no-envsubst` | glibc + i18n | `3.20-glibc-2.35-r1-i18n-minimal` |

**优势**：
- ✅ 单一文件，易于维护
- ✅ 灵活组合功能
- ✅ 统一的镜像标签规范
- ✅ 减少代码重复

---

## 🔧 构建参数说明

### Dockerfile 参数

| 参数 | 默认值 | 说明 |
|------|--------|------|
| `ALPINE_VERSION` | `3.20` | Alpine Linux 版本 |
| `GLIBC_VERSION` | `2.34-r0` | glibc 版本（支持 Java 8），如需最新版本请使用 2.35-r1 |
| `ENABLE_I18N` | `false` | 是否启用国际化支持 |
| `ENABLE_ENVSUBST` | `true` | 是否启用 envsubst 工具 |
| `APK_MIRROR` | `dl-cdn.alpinelinux.org` | APK 镜像源 |
| `ENVSUBST_VERSION` | `2.2.0` | envsubst 版本 |
| `BUILD_DATE` | 自动 | 构建时间 |

### 命令行选项

```bash
./build_glibc.sh [alpine_version] [glibc_version] [options]

选项:
  --i18n          启用国际化支持 (glibc-i18n)
  --no-envsubst   禁用 envsubst 工具
  --help          显示帮助信息
```

---

## 📝 使用示例

### 1. 基础版（glibc + envsubst，Java 8 兼容）

```bash
./build_glibc.sh 3.20 2.34-r0
```

**镜像标签**: `tekintian/alpine-glibc:3.20-glibc-2.34-r0`

**包含**：
- ✅ glibc 核心库
- ✅ glibc-bin 工具
- ✅ envsubst 工具
- ✅ PRC 时区
- ❌ 国际化支持
- ✅ **支持 Java 8**

**适用场景**：大多数 Java 应用（包括 Java 8）

---

### 1b. 基础版（最新版本，不支持 Java 8）

```bash
./build_glibc.sh 3.20 2.35-r1
```

**镜像标签**: `tekintian/alpine-glibc:3.20-glibc-2.35-r1`

**包含**：
- ✅ glibc 核心库
- ✅ glibc-bin 工具
- ✅ envsubst 工具
- ✅ PRC 时区
- ❌ 国际化支持
- ❌ **不支持 Java 8**（需要 Java 11+）

**适用场景**：Java 11/17/21 应用

---

### 2. 完整版（glibc + envsubst + i18n）

```bash
./build_glibc.sh 3.20 2.35-r1 --i18n
```

**镜像标签**: `tekintian/alpine-glibc:3.20-glibc-2.35-r1-i18n`

**包含**：
- ✅ glibc 核心库
- ✅ glibc-bin 工具
- ✅ glibc-i18n 国际化包
- ✅ envsubst 工具
- ✅ PRC 时区
- ✅ zh_CN.UTF-8 locale
- ✅ C.UTF-8 locale

**适用场景**：需要多语言支持的 Java 应用

---

### 3. 最小版（仅 glibc）

```bash
./build_glibc.sh 3.20 2.35-r1 --no-envsubst
```

**镜像标签**: `tekintian/alpine-glibc:3.20-glibc-2.35-r1-minimal`

**包含**：
- ✅ glibc 核心库
- ✅ glibc-bin 工具
- ✅ PRC 时区
- ❌ envsubst 工具
- ❌ 国际化支持

**适用场景**：对镜像体积极其敏感的场景

---

### 4. glibc + i18n（无 envsubst）

```bash
./build_glibc.sh 3.20 2.35-r1 --i18n --no-envsubst
```

**镜像标签**: `tekintian/alpine-glibc:3.20-glibc-2.35-r1-i18n-minimal`

**包含**：
- ✅ glibc 核心库
- ✅ glibc-bin 工具
- ✅ glibc-i18n 国际化包
- ✅ PRC 时区
- ✅ zh_CN.UTF-8 locale
- ❌ envsubst 工具

**适用场景**：需要多语言支持但不需要 envsubst

---

## 🏗️ Dockerfile 结构

### Stage 1: Builder

```dockerfile
FROM alpine:${ALPINE_VERSION} AS builder

# 1. 下载 glibc 包（根据 ENABLE_I18N 决定是否下载 i18n）
RUN wget glibc-${GLIBC_VERSION}.apk
RUN wget glibc-bin-${GLIBC_VERSION}.apk
if [ "${ENABLE_I18N}" = "true" ]; then
    wget glibc-i18n-${GLIBC_VERSION}.apk
fi

# 2. 编译 envsubst（如果启用）
if [ "${ENABLE_ENVSUBST}" = "true" ]; then
    apk add gcc make git
    git clone envsubst && make
fi
```

### Stage 2: Final

```dockerfile
FROM alpine:${ALPINE_VERSION}

# 复制构建产物
COPY --from=builder /opt/glibc-packages/*.apk /tmp/
COPY --from=builder /opt/enhancements/ /

# 安装 glibc（根据 ENABLE_I18N 决定安装包）
RUN if [ "${ENABLE_I18N}" = "true" ]; then
        apk add glibc-*.apk glibc-bin-*.apk glibc-i18n-*.apk
        # 配置 locale
        localedef -i zh_CN -f UTF-8 zh_CN.UTF-8
    else
        apk add glibc-*.apk glibc-bin-*.apk
    fi
```

---

## 📊 镜像体积对比

| 配置 | 预估体积 | 说明 |
|------|---------|------|
| glibc + envsubst | ~11 MB | 基础版（默认） |
| glibc + envsubst + i18n | ~18 MB | 完整版（+7 MB） |
| 仅 glibc | ~9 MB | 最小版（-2 MB） |
| glibc + i18n | ~16 MB | 无 envsubst（-2 MB） |

**注意**：实际体积可能因 Alpine 版本和 glibc 版本而异

---

## 🔄 迁移指南

### 从旧版本迁移

#### 之前使用 glibc.Dockerfile

```bash
# 旧命令
docker build -f glibc.Dockerfile -t myimage .

# 新命令（等效）
./build_glibc.sh 3.20 2.35-r1
# 或
docker build -f Dockerfile.unified -t myimage .
```

#### 之前使用 glibc-i18n.Dockerfile

```bash
# 旧命令
docker build -f glibc-i18n.Dockerfile -t myimage .

# 新命令（等效）
./build_glibc.sh 3.20 2.35-r1 --i18n
# 或
docker build --build-arg ENABLE_I18N=true -f Dockerfile.unified -t myimage .
```

---

## ✅ 测试验证

### 1. 基础版测试

```bash
./build_glibc.sh 3.20 2.35-r1

# 验证 glibc
docker run --rm tekintian/alpine-glibc:3.20-glibc-2.35-r1 \
    /usr/glibc-compat/bin/ldd --version

# 验证 envsubst
docker run --rm tekintian/alpine-glibc:3.20-glibc-2.35-r1 \
    which envsubst
```

### 2. 完整版测试

```bash
./build_glibc.sh 3.20 2.35-r1 --i18n

# 验证 i18n
docker run --rm tekintian/alpine-glibc:3.20-glibc-2.35-r1-i18n \
    /usr/glibc-compat/bin/locale -a | grep zh_CN
```

### 3. 最小版测试

```bash
./build_glibc.sh 3.20 2.35-r1 --no-envsubst

# 验证没有 envsubst
docker run --rm tekintian/alpine-glibc:3.20-glibc-2.35-r1-minimal \
    which envsubst || echo "envsubst not installed (expected)"
```

---

## 📁 文件清单

### 新增文件

- ✅ `Dockerfile.unified` - 统一的多功能 Dockerfile
- ✅ `REFACTORING.md` - 本文档

### 修改文件

- ✅ `build_glibc.sh` - 支持新的构建参数
- ✅ `glibc.Dockerfile` - 保留（向后兼容）
- ✅ `glibc-i18n.Dockerfile` - 保留（向后兼容）

### 未来可以删除的文件

在确认新版本稳定后，可以考虑删除：
- `glibc.Dockerfile`
- `glibc-i18n.Dockerfile`

---

## 💡 最佳实践

### 1. 选择合适的版本

| 应用场景 | 推荐配置 | 命令 |
|---------|---------|------|
| 标准 Java 应用 | glibc + envsubst | `./build_glibc.sh 3.20 2.35-r1` |
| 多语言 Java 应用 | glibc + envsubst + i18n | `./build_glibc.sh 3.20 2.35-r1 --i18n` |
| 极简容器 | 仅 glibc | `./build_glibc.sh 3.20 2.35-r1 --no-envsubst` |
| Java 8 应用 | glibc 2.34 + envsubst | `./build_glibc.sh 3.20 2.34-r0` |

### 2. 镜像标签规范

```
{alpine_version}-glibc-{glibc_version}[-i18n][-minimal]

示例：
- 3.20-glibc-2.35-r1
- 3.20-glibc-2.35-r1-i18n
- 3.20-glibc-2.35-r1-minimal
- 3.20-glibc-2.35-r1-i18n-minimal
```

### 3. CI/CD 集成

```yaml
# GitHub Actions 示例
jobs:
  build:
    strategy:
      matrix:
        config:
          - { alpine: "3.20", glibc: "2.35-r1", i18n: "false", envsubst: "true" }
          - { alpine: "3.20", glibc: "2.35-r1", i18n: "true", envsubst: "true" }
          - { alpine: "3.20", glibc: "2.35-r1", i18n: "false", envsubst: "false" }
    
    steps:
      - name: Build
        run: |
          ./build_glibc.sh ${{ matrix.config.alpine }} ${{ matrix.config.glibc }} \
            $([ "${{ matrix.config.i18n }}" = "true" ] && echo "--i18n") \
            $([ "${{ matrix.config.envsubst }}" = "false" ] && echo "--no-envsubst")
```

---

## 🔗 相关资源

- [Docker 多阶段构建](https://docs.docker.com/build/building/multi-stage/)
- [glibc for Alpine](https://github.com/sgerrand/alpine-pkg-glibc)
- [envsubst](https://github.com/tekintian/envsubst)

---

<div align="center">

**一个 Dockerfile，多种组合，灵活构建！** 🎯

</div>
