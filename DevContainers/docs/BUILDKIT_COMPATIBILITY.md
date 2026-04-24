# Docker BuildKit 兼容性说明

## 🐛 问题现象

同样的 Dockerfile 语法：
- ✅ 在 `.devcontainer/Dockerfile` 中之前能正常构建
- ❌ 在 `DevContainers/Dockerfile` 中报错：`unknown instruction: SET`

## 🔍 根本原因

### Docker 构建器版本差异

| 构建器 | 版本 | Heredoc 支持 | Bash 变量扩展 |
|--------|------|-------------|--------------|
| **传统构建器** (Legacy Builder) | Docker < 23.0 | ❌ 不支持 | ✅ 在 RUN 中可用 |
| **BuildKit** | Docker 18.09+ | ⚠️ 部分支持 | ❌ ENV 中不可用 |

### 你的环境

```bash
Docker version: 20.10.12
Buildx version: v0.7.1
```

**关键点**：
- Docker 20.10 默认**可能启用** BuildKit
- 环境变量 `DOCKER_BUILDKIT` 未设置时，行为不确定
- `.devcontainer/` 之前可能使用了传统构建器
- `DevContainers/` 现在明确使用 BuildKit

## 📋 两种语法的兼容性

### 1. Heredoc 语法

#### ❌ 不兼容 BuildKit

```dockerfile
RUN cat > /file.sh <<'EOF'
#!/bin/sh
set -eu
...
EOF
```

**错误**：
```
dockerfile parse error line X: unknown instruction: SET
```

**原因**：BuildKit 解析器将 heredoc 内容当作 Docker 指令解析

#### ✅ 兼容所有版本

```dockerfile
COPY file.sh /file.sh
RUN chmod +x /file.sh
```

---

### 2. Bash 风格变量替换

#### ❌ 在 ENV 中不兼容

```dockerfile
ENV PYTHON_MAIN_VER="${PYTHON_VERSION%.*}"
```

**错误**：
```
failed to process "\"${PYTHON_VERSION%.*}\"": missing ':' in substitution
```

**原因**：
- Docker ENV 不支持 Bash 参数扩展
- `${VAR%pattern}` 是 Bash 特有语法
- Alpine 的 `/bin/sh` (ash) 也不支持

#### ✅ 在 RUN 中兼容（但需要 POSIX 语法）

```dockerfile
# Bash 风格（仅 bash 支持）
RUN export VAR="${PYTHON_VERSION%.*}"

# POSIX 兼容（推荐）
RUN export PYTHON_MAIN_VER="$(echo "${PYTHON_VERSION}" | cut -d. -f1)"
```

## 🎯 解决方案对比

### 方案 A：禁用 BuildKit（不推荐）

```bash
# 临时禁用
DOCKER_BUILDKIT=0 docker build ...

# 永久禁用
export DOCKER_BUILDKIT=0
```

**缺点**：
- ❌ 失去 BuildKit 的性能优势
- ❌ 无法使用新的 Docker 特性
- ❌ 未来版本可能移除传统构建器

### 方案 B：修复 Dockerfile 语法（✅ 推荐）

**已实施的修复**：

1. **Heredoc → 独立文件**
   ```dockerfile
   # 之前
   RUN cat > entrypoint.sh <<'EOF'
   
   # 之后
   COPY entrypoint.sh /usr/local/bin/entrypoint.sh
   ```

2. **Bash 扩展 → POSIX 命令**
   ```dockerfile
   # 之前
   ENV PYTHON_MAIN_VER="${PYTHON_VERSION%.*}"
   
   # 之后
   RUN export PYTHON_MAIN_VER="$(echo "${PYTHON_VERSION}" | cut -d. -f1)"
   ```

3. **Shell 选择**
   ```bash
   # 之前
   #!/bin/sh
   set -eu
   
   # 之后（因为安装了 bash）
   #!/bin/bash
   set -euo pipefail
   ```

**优点**：
- ✅ 兼容所有 Docker 版本
- ✅ 兼容 BuildKit 和传统构建器
- ✅ 符合最佳实践
- ✅ 更好的可维护性

## 📊 两个 Dockerfile 的差异

### `.devcontainer/Dockerfile`（旧版本）

```dockerfile
# 第 33 行：Bash 风格变量扩展
ENV PYTHON_MAIN_VER="${PYTHON_VERSION%.*}" \
    PATH="/usr/local/python${PYTHON_VERSION%.*}/bin:..."

# 第 187-217 行：Heredoc
RUN cat > /usr/local/bin/entrypoint.sh <<'EOF'
#!/bin/sh
set -eu
...
EOF
```

**状态**：
- ⚠️ 在传统构建器中能工作
- ❌ 在 BuildKit 中会失败
- ⚠️ 需要修复以保持一致性

### `DevContainers/Dockerfile`（新版本）

```dockerfile
# 第 43-46 行：简化 ENV
ENV PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PYTHON_VERSION="${PYTHON_VERSION}"

# 第 68-71 行：在 RUN 中计算
RUN set -eux; \
    export PYTHON_MAIN_VER="$(echo "${PYTHON_VERSION}" | cut -d. -f1)"; \
    export PATH="/usr/local/python${PYTHON_MAIN_VER}/bin:..."; \

# 第 65-66 行：独立文件
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
```

**状态**：
- ✅ 兼容传统构建器
- ✅ 兼容 BuildKit
- ✅ 符合最佳实践

## 🔧 建议操作

### 1. 统一两个 Dockerfile

将 `.devcontainer/Dockerfile` 也更新为兼容 BuildKit 的语法：

```bash
cd .devcontainer
# 应用与 DevContainers/Dockerfile 相同的修复
```

### 2. 明确指定构建器

在构建脚本中明确指定是否使用 BuildKit：

```bash
# 使用 BuildKit（推荐）
export DOCKER_BUILDKIT=1
docker build ...

# 或使用传统构建器（临时兼容）
export DOCKER_BUILDKIT=0
docker build ...
```

### 3. 升级 Docker（长期方案）

升级到 Docker 23.0+，获得更好的 BuildKit 支持：

```bash
# macOS
brew install --cask docker

# Linux
curl -fsSL https://get.docker.com | sh
```

## 📝 最佳实践总结

### ✅ 推荐做法

1. **避免在 Dockerfile 中使用 Heredoc**
   ```dockerfile
   COPY script.sh /script.sh
   RUN chmod +x /script.sh
   ```

2. **在 ENV 中只使用简单变量**
   ```dockerfile
   ENV VAR="value"
   ```

3. **在 RUN 中使用 POSIX 兼容命令**
   ```dockerfile
   RUN export MAIN_VER="$(echo "$ALPINE_VERSION" | cut -d. -f1)"
   ```

4. **明确指定 Shell**
   ```bash
   #!/bin/bash  # 如果安装了 bash
   set -euo pipefail
   ```

### ❌ 避免做法

1. **不要在 ENV 中使用复杂表达式**
   ```dockerfile
   ENV VAR="${OTHER%suffix}"  # ❌
   ```

2. **不要依赖特定构建器**
   ```dockerfile
   RUN cat > file <<'EOF'  # ❌ 可能在某些环境中失败
   ```

3. **不要假设 Shell 类型**
   ```bash
   #!/bin/sh  # ⚠️ 在不同系统中可能是不同的 shell
   ```

## 🔗 相关资源

- [Docker BuildKit 文档](https://docs.docker.com/build/buildkit/)
- [Dockerfile 最佳实践](https://docs.docker.com/develop/develop-images/dockerfile_best-practices/)
- [POSIX Shell 规范](https://pubs.opengroup.org/onlinepubs/9699919799/utilities/V3_chap02.html)
- [BuildKit vs Legacy Builder](https://docs.docker.com/build/buildkit/#how-to-enable-or-disable-buildkit)

---

**结论**：`DevContainers/Dockerfile` 的修复是正确的，应该将同样的修复应用到 `.devcontainer/Dockerfile` 以保持一致性。
