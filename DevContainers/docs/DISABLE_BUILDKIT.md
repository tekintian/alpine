# 禁用 BuildKit 说明

## 🎯 决策原因

BuildKit 虽然提供了更好的性能和新的特性，但在实际使用中遇到了严重的兼容性问题：

### 📌 背景说明

**之前的情况**：
- ✅ 在 **GitHub Actions** 中构建成功
- ❌ 在**本地环境**（Docker 20.10.12）中失败

**原因分析**：
- GitHub Actions 使用更新的 Docker 版本（24.x+）
- 本地环境使用较旧的 Docker 版本（20.10.12）
- 不同版本的 BuildKit 行为不一致
- Heredoc 语法在旧版本中不被支持

### ❌ BuildKit 的问题

1. **Heredoc 语法不支持**
   ```dockerfile
   RUN cat > file.sh <<'EOF'  # ❌ BuildKit 解析错误
   set -eu
   EOF
   ```
   错误：`unknown instruction: SET`

2. **ENV 中不支持 Bash 变量扩展**
   ```dockerfile
   ENV VAR="${OTHER%.*}"  # ❌ BuildKit 不支持
   ```
   错误：`missing ':' in substitution`

3. **行为不一致**
   - 不同 Docker 版本表现不同
   - 环境变量设置复杂
   - 调试困难

### ✅ 传统构建器的优势

1. **稳定可靠** - 多年验证，行为一致
2. **兼容性好** - 支持更多 Dockerfile 语法
3. **简单直接** - 无需额外配置
4. **足够快速** - 对于开发容器构建速度可接受

---

## 🔧 实施方案

### 1. 在构建脚本中禁用 BuildKit

**build.sh** 和 **build-optimized.sh** 开头添加：

```bash
#!/usr/bin/env bash
set -euo pipefail

# ========================= 禁用 BuildKit（使用传统构建器）=========================
export DOCKER_BUILDKIT=0
export COMPOSE_DOCKER_CLI_BUILD=0
```

### 2. Dockerfile 语法调整

#### ✅ 使用独立文件替代 Heredoc

```dockerfile
# 之前（不兼容）
RUN cat > /usr/local/bin/entrypoint.sh <<'EOF'
#!/bin/bash
...
EOF

# 之后（兼容）
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh
```

#### ✅ 在 RUN 中计算复杂变量

```dockerfile
# 之前（ENV 中不支持）
ENV PYTHON_MAIN_VER="${PYTHON_VERSION%.*}" \
    PATH="/usr/local/python${PYTHON_VERSION%.*}/bin:..."

# 之后（在 RUN 中计算）
RUN set -eux; \
    export PYTHON_MAIN_VER="$(echo "${PYTHON_VERSION}" | cut -d. -f1,2)"; \
    export PATH="/usr/local/python${PYTHON_MAIN_VER}/bin:..."; \
    apk update; \
    ...
```

**注意**：
- `cut -d. -f1` → 提取第1段（`3.11.15` → `3`）❌
- `cut -d. -f1,2` → 提取第1-2段（`3.11.15` → `3.11`）✅
- `${VAR%.*}` → 移除最后一段（`3.11.15` → `3.11`）✅ Bash 专用

#### ✅ 使用 POSIX 兼容命令

```bash
# Bash 风格（不推荐）
export VAR="${ALPINE_VERSION%.*}"

# POSIX 兼容（推荐）
export MAIN_VER="$(echo "$ALPINE_VERSION" | cut -d. -f1)"
```

---

## 📊 对比测试

### 测试环境

```bash
# GitHub Actions
Docker version: 24.x+ (最新)
BuildKit: 默认启用，行为稳定

# 本地环境
docker --version
Docker version: 20.10.12
OS: macOS 12.7.4
BuildKit: 行为不一致
```

### 测试结果

| 配置 | BuildKit | 传统构建器 | 结果 |
|------|----------|-----------|------|
| Heredoc | ❌ 失败 | ✅ 成功 | 传统构建器胜 |
| Bash 变量扩展在 ENV | ❌ 失败 | ⚠️ 警告 | 都不理想 |
| 独立文件 + POSIX | ✅ 成功 | ✅ 成功 | 都可行 |

**结论**：使用传统构建器 + 独立文件 + POSIX 语法是最稳定的方案。

---

## 💡 最佳实践

### 1. 始终禁用 BuildKit（针对本项目）

在所有构建脚本中添加：
```bash
export DOCKER_BUILDKIT=0
export COMPOSE_DOCKER_CLI_BUILD=0
```

### 2. 避免 Heredoc

```dockerfile
# ❌ 不要这样做
RUN cat > script.sh <<'EOF'

# ✅ 这样做
COPY script.sh /script.sh
RUN chmod +x /script.sh
```

### 3. 简化 ENV

```dockerfile
# ❌ 复杂表达式
ENV VAR="${OTHER%suffix}"

# ✅ 简单赋值
ENV VAR="value"

# ✅ 在 RUN 中计算
RUN export COMPUTED="$(command)"
```

### 4. 使用 POSIX 兼容语法

| 功能 | Bash | POSIX | 推荐 |
|------|------|-------|------|
| 字符串截取 | `${VAR%.*}` | `echo "$VAR" \| cut -d. -f1,2` | POSIX |
| 条件测试 | `[[ ]]` | `[ ]` | POSIX |
| 数组 | `arr=(a b)` | 不支持 | 避免 |

---

## 🔗 相关文档

- [BUILDKIT_COMPATIBILITY.md](BUILDKIT_COMPATIBILITY.md) - BuildKit 兼容性详细说明
- [DOCKERFILE_FIX.md](DOCKERFILE_FIX.md) - Dockerfile 语法修复记录

---

## 📝 总结

**决策**：禁用 BuildKit，使用传统构建器

**理由**：
1. ✅ **跨环境兼容** - GitHub Actions 和本地都能工作
2. ✅ **版本无关** - 不依赖 Docker 版本
3. ✅ **稳定可靠** - 行为一致，可预测
4. ✅ **简单直接** - 无需复杂配置

**影响**：
- 构建时间可能稍长（5-10%）
- 但稳定性大幅提升
- 减少调试时间

**适用范围**：
- DevContainers 项目
- 所有使用 Alpine 的 Docker 镜像
- 需要最大兼容性的场景

---

<div align="center">

**稳定胜于新功能！** 🎯

</div>
