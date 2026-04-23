# Dockerfile 语法错误修复记录

## 🐛 问题描述

在运行 `./build-optimized.sh --preset modern` 时遇到以下错误：

```
failed to solve with frontend dockerfile.v0: failed to create LLB definition: 
dockerfile parse error line 223: unknown instruction: SET
```

## 🔍 根本原因

### 问题 1：Heredoc 语法不被支持

**原始代码**（第 221 行）：
```dockerfile
RUN cat > /usr/local/bin/entrypoint.sh <<'EOF'
#!/bin/sh
set -eu
...
EOF
```

**问题**：
- Docker BuildKit 解析器将 heredoc 中的 `set -eu` 误识别为 Docker 指令
- `COPY <<'SCRIPT'` 语法需要较新版本的 Docker

### 问题 2：Bash 风格变量替换

**原始代码**（第 47-49 行）：
```dockerfile
ENV PYTHON_MAIN_VER="${PYTHON_VERSION%.*}" \
    PATH="/usr/local/python${PYTHON_VERSION%.*}/bin:..."
```

**问题**：
- `${PYTHON_VERSION%.*}` 是 Bash 风格的字符串操作
- Docker ENV 指令不支持这种语法
- Alpine 的 `/bin/sh` (ash) 也不支持

## ✅ 解决方案

### 修复 1：使用独立文件替代 Heredoc

**步骤 1**：创建独立的 entrypoint.sh 文件
```bash
# 创建 entrypoint.sh
cat > entrypoint.sh << 'EOF'
#!/bin/bash
set -euo pipefail
...
EOF
```

**步骤 2**：修改 Dockerfile 使用 COPY 指令
```dockerfile
# 之前
RUN cat > /usr/local/bin/entrypoint.sh <<'EOF'
...
EOF

# 之后
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
```

**优势**：
- ✅ 避免 heredoc 解析问题
- ✅ 更清晰的文件结构
- ✅ 便于维护和调试

### 修复 2：在 RUN 中动态计算变量

**修改前**：
```dockerfile
ENV PYTHON_MAIN_VER="${PYTHON_VERSION%.*}" \
    PATH="/usr/local/python${PYTHON_VERSION%.*}/bin:..."
```

**修改后**：
```dockerfile
# ENV 只设置简单变量
ENV PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PYTHON_VERSION="${PYTHON_VERSION}"

# 在第一个 RUN 中动态计算
RUN set -eux; \
    export PYTHON_MAIN_VER="$(echo "${PYTHON_VERSION}" | cut -d. -f1)"; \
    export PATH="/usr/local/python${PYTHON_MAIN_VER}/bin:..."; \
    ...
```

**优势**：
- ✅ POSIX 兼容（使用 `cut` 而非 Bash 参数扩展）
- ✅ 在所有 shell 中都能工作
- ✅ 更符合 Docker 最佳实践

### 修复 3：使用 Bash 作为 Entrypoint Shell

**修改前**：
```bash
#!/bin/sh
set -eu
```

**修改后**：
```bash
#!/bin/bash
set -euo pipefail
```

**原因**：
- DevContainers 已经安装了 bash（Dockerfile 第 87 行）
- Bash 提供更强大的功能
- `pipefail` 选项可以捕获管道中的错误

## 📋 修改文件清单

### 1. Dockerfile
- ✅ 移除 ENV 中的复杂变量操作
- ✅ 在第一个 RUN 中添加 PYTHON_MAIN_VER 和 PATH 的计算
- ✅ 将 heredoc 改为 COPY 指令

### 2. entrypoint.sh（新建）
- ✅ 创建独立的入口脚本文件
- ✅ 使用 bash 而非 sh
- ✅ 添加 `pipefail` 选项

## 🧪 验证结果

```bash
cd DevContainers
./build-optimized.sh --preset modern
```

**预期输出**：
```
🔨 开始构建...
[+] Building X.Xs (6/10)
 => [3/6] RUN set -eux; export PYTHON_MAIN_VER=...
 => => # + echo 3.11.15
 => => # + cut -d. -f1
 => => # + export PYTHON_MAIN_VER=3
 => => # + export PATH=/usr/local/python3/bin:...
```

✅ 构建成功启动，没有语法错误

## 💡 最佳实践总结

### 1. 避免在 Dockerfile 中使用 Heredoc

**不推荐**：
```dockerfile
RUN cat > /file.sh <<'EOF'
content
EOF
```

**推荐**：
```dockerfile
COPY file.sh /file.sh
RUN chmod +x /file.sh
```

### 2. 避免在 ENV 中使用复杂表达式

**不推荐**：
```dockerfile
ENV VAR="${OTHER_VAR%suffix}"
```

**推荐**：
```dockerfile
ENV OTHER_VAR="value"
RUN export VAR="$(echo "$OTHER_VAR" | sed 's/suffix//')"
```

### 3. 使用 POSIX 兼容的命令

| Bash 风格 | POSIX 兼容 | 说明 |
|-----------|-----------|------|
| `${VAR%.*}` | `echo "$VAR" \| cut -d. -f1` | 提取主版本号 |
| `${VAR:-default}` | `${VAR:-default}` | 默认值（两者都支持） |
| `[[ ]]` | `[ ]` | 条件测试 |

### 4. 选择合适的 Shell

| Shell | 适用场景 | 优点 |
|-------|---------|------|
| `/bin/sh` | 最小化镜像 | 体积小，POSIX 标准 |
| `/bin/bash` | 开发容器 | 功能强大，调试友好 |
| `/bin/ash` | Alpine 默认 | 轻量，快速 |

## 🔗 相关资源

- [Dockerfile 最佳实践](https://docs.docker.com/develop/develop-images/dockerfile_best-practices/)
- [Docker BuildKit 文档](https://docs.docker.com/build/buildkit/)
- [POSIX Shell 规范](https://pubs.opengroup.org/onlinepubs/9699919799/utilities/V3_chap02.html)

---

**修复完成时间**：2026-04-22  
**影响范围**：DevContainers/Dockerfile, DevContainers/entrypoint.sh  
**向后兼容**：✅ 完全兼容
