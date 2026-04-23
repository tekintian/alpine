# DevContainers 快速开始指南

## 🚀 5 分钟快速上手

### 1️⃣ 选择预设配置并构建

```bash
cd DevContainers

# 推荐：现代开发环境
./build-optimized.sh --preset modern
```

**等待构建完成**（首次约 20-30 分钟）

### 2️⃣ 在 VSCode 项目中使用

在你的项目根目录创建 `.devcontainer/devcontainer.json`：

```json
{
  "name": "Alpine DevContainer",
  "image": "tekintian/alpine:3.20-node-py-go",
  "settings": {
    "terminal.integrated.defaultProfile.linux": "bash"
  },
  "extensions": [
    "ms-python.python",
    "golang.go"
  ]
}
```

### 3️⃣ 重新打开项目

1. 按 `F1` 或 `Ctrl+Shift+P` (Mac: `Cmd+Shift+P`)
2. 输入：`Dev Containers: Reopen in Container`
3. 等待容器启动（首次需要下载镜像）
4. VSCode 会在容器中重新打开项目

### 4️⃣ 验证环境

在 VSCode 终端中执行：

```bash
python --version
node --version
go version
which jq gdb htop
```

---

## 📋 常用命令速查

### 构建

```bash
# 使用预设
./build-optimized.sh --preset modern    # 现代环境
./build-optimized.sh --preset legacy    # 兼容旧项目
./build-optimized.sh --preset minimal   # 最小化
./build-optimized.sh --preset full      # 全功能

# 自定义构建
./build.sh  # 编辑 build.sh 后执行
```

### 运行

```bash
# 交互式 shell
docker run -it --rm \
    -v $(pwd):/workspace \
    ghcr.io/tekintian/alpine:dev-modern

# 执行命令
docker run --rm \
    ghcr.io/tekintian/alpine:dev-modern \
    python script.py
```

### 调试

```bash
# 查看镜像信息
docker images | grep alpine-dev

# 查看层数
docker history ghcr.io/tekintian/alpine:dev-modern

# 检查大小
docker system df
```

---

## 🎯 常见场景

### 场景 1：Python Web 开发

```bash
# 构建
./build-optimized.sh --preset modern

# 运行
docker run -it --rm \
    -v $(pwd):/workspace \
    -p 8000:8000 \
    ghcr.io/tekintian/alpine:dev-modern
```

### 场景 2：维护 Python 2.7 老项目

```bash
# 构建 legacy 版本
./build-optimized.sh --preset legacy

# 运行
docker run -it --rm \
    -v $(pwd):/workspace \
    ghcr.io/tekintian/alpine:dev-legacy \
    python2 legacy_script.py
```

### 场景 3：Go 微服务开发

```bash
# 编辑 build.sh
INSTALL_GO="y"
INSTALL_NODE="n"
INSTALL_PYTHON="n"

# 构建
./build.sh
```

### 场景 4：多语言项目

```bash
# 使用 full 预设
./build-optimized.sh --preset full

# 或自定义
docker build \
    --build-arg INSTALL_NODE=y \
    --build-arg INSTALL_PYTHON=y \
    --build-arg INSTALL_GO=y \
    --build-arg INSTALL_RUST=y \
    -t alpine-dev:polyglot .
```

---

## ❓ 常见问题

### Q: 构建太慢了怎么办？

A: 
1. 只安装需要的语言（编辑 build.sh）
2. 使用 Docker 缓存（不要频繁 `--no-cache`）
3. 考虑使用预构建的镜像

### Q: 镜像太大怎么办？

A:
1. 使用 `minimal` 预设
2. 禁用不需要的语言
3. 启用 `DISABLE_PYTHON_TESTS=y`

### Q: 如何更新语言版本？

A:
编辑 `build.sh` 中的版本号，然后重新构建：
```bash
NODE_VERSION="22.0.0"
PYTHON_VERSION="3.12.0"
./build.sh
```

### Q: Python 2.7 为什么默认禁用？

A:
Python 2.7 已于 2020-01-01 停止支持，存在安全风险。仅在维护旧项目时启用。

### Q: 可以在生产环境使用吗？

A:
可以，但建议：
1. 使用特定版本标签（不要用 latest）
2. 定期更新基础镜像
3. 扫描安全漏洞

---

## 🔗 相关链接

- 📘 [完整文档](README.md)
- 📊 [优化说明](docs/FINAL_SUMMARY.md)
- ✅ [验证清单](docs/VERIFICATION_CHECKLIST.md)
- 🐛 [问题反馈](https://github.com/tekintian/alpine/issues)

---

<div align="center">

**需要帮助？查看 [完整文档](README.md) 或提交 Issue**

</div>
