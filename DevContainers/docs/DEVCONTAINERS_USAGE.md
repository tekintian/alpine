# VSCode Dev Containers 使用指南

## 🎯 什么是 Dev Containers？

**Dev Containers**（开发容器）是 VSCode 的一项功能，让你可以在 Docker 容器中获得完整、一致的开发环境。

---

## ✨ 核心优势

### 1. 环境一致性
所有团队成员使用完全相同的：
- 操作系统（Alpine Linux）
- 编程语言版本（Python, Node.js, Go 等）
- 开发工具（jq, gdb, htop 等）
- 数据库驱动（MySQL, PostgreSQL, SQLite）

**避免**："在我机器上可以运行"的问题

### 2. 快速上手
新成员加入项目：
1. 克隆代码
2. 打开 VSCode
3. 点击"Reopen in Container"
4. ✅ 开始开发（无需配置环境）

### 3. 项目隔离
不同项目可以使用不同的开发环境：
- 项目 A：Python 3.11 + Node 20
- 项目 B：Python 2.7 + Node 16
- 互不干扰

### 4. 可复现
环境配置即代码（`devcontainer.json`），可以：
- 版本控制
- 审查变更
- 回滚配置

---

## 📋 前置要求

### 必需软件

1. **VSCode** - [下载](https://code.visualstudio.com/)
2. **Docker Desktop** - [下载](https://www.docker.com/products/docker-desktop/)
3. **Dev Containers 扩展** - 在 VSCode 中搜索安装

### 验证安装

```bash
# 检查 Docker
docker --version
docker ps

# 检查 VSCode 扩展
# 在 VSCode 中按 Ctrl+Shift+X，搜索 "Dev Containers"
```

---

## 🚀 快速开始

### 步骤 1：准备镜像

**选项 A：使用预构建镜像（推荐）**

从以下仓库拉取：
- GitHub: `ghcr.io/tekintian/alpine:dev-modern-node-py-go`
- Docker Hub: `tekintian/alpine:3.20-node-py-go`
- 阿里云: `registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:dev-modern-node-py-go`

**选项 B：自定义构建**

```bash
git clone https://github.com/tekintian/alpine.git
cd alpine/DevContainers
./build-optimized.sh --preset modern
```

### 步骤 2：配置项目

在你的项目根目录创建 `.devcontainer/devcontainer.json`：

```json
{
  "name": "Alpine DevContainer",
  "image": "tekintian/alpine:3.20-node-py-go",
  
  // VSCode 设置
  "settings": {
    "terminal.integrated.defaultProfile.linux": "bash",
    "python.defaultInterpreterPath": "/usr/bin/python"
  },
  
  // 安装的扩展
  "extensions": [
    "ms-python.python",
    "golang.go",
    "dbaeumer.vscode-eslint"
  ],
  
  // 转发端口
  "forwardPorts": [3000, 8000],
  
  // 挂载额外卷
  "mounts": [
    "source=/var/run/docker.sock,target=/var/run/docker.sock,type=bind"
  ]
}
```

### 步骤 3：重新打开项目

1. 在 VSCode 中打开项目
2. 按 `F1` 或 `Ctrl+Shift+P`
3. 输入：`Dev Containers: Reopen in Container`
4. 等待容器启动和扩展安装
5. ✅ 完成！

---

## 🔧 常用配置

### 基础配置

```json
{
  "name": "My DevContainer",
  "image": "tekintian/alpine:3.20-node-py-go"
}
```

### 添加环境变量

```json
{
  "image": "tekintian/alpine:3.20-node-py-go",
  "containerEnv": {
    "NODE_ENV": "development",
    "DEBUG": "true"
  }
}
```

### 挂载额外目录

```json
{
  "image": "tekintian/alpine:3.20-node-py-go",
  "mounts": [
    "source=${localEnv:HOME}/.ssh,target=/home/vscode/.ssh,type=bind",
    "source=${localEnv:HOME}/.gitconfig,target=/home/vscode/.gitconfig,type=bind"
  ]
}
```

### 初始化脚本

```json
{
  "image": "tekintian/alpine:3.20-node-py-go",
  "postCreateCommand": "pip install -r requirements.txt",
  "postStartCommand": "npm install"
}
```

### 使用 Docker Compose

如果你的项目已经有 `docker-compose.yml`：

```json
{
  "dockerComposeFile": "../docker-compose.yml",
  "service": "dev",
  "workspaceFolder": "/workspace"
}
```

---

## 💡 最佳实践

### 1. 选择合适的镜像标签

| 场景 | 推荐标签 |
|------|---------|
| 新项目 | `dev-modern-node-py-go` |
| 旧项目维护 | `dev-legacy-node-py-py2` |
| 轻量级需求 | `dev-minimal` |
| 多语言项目 | `dev-full-node-py-py2-go-rust-csharp` |

### 2. 只安装需要的扩展

```json
{
  "extensions": [
    // 只安装项目必需的扩展
    "ms-python.python"  // Python 项目
    // 不要安装太多扩展，会影响启动速度
  ]
}
```

### 3. 使用 .devcontainer 文件夹

```
project/
├── .devcontainer/
│   ├── devcontainer.json      # 主配置
│   ├── Dockerfile             # 自定义 Dockerfile（可选）
│   └── docker-compose.yml     # Docker Compose（可选）
├── src/
└── ...
```

### 4. 提交 devcontainer.json

```bash
git add .devcontainer/devcontainer.json
git commit -m "Add DevContainer configuration"
```

让团队成员都能受益。

---

## 🐛 常见问题

### Q1: 容器启动很慢？

**A**: 首次启动需要下载镜像，后续会使用缓存。

**优化**：
```bash
# 预拉取镜像
docker pull tekintian/alpine:3.20-node-py-go
```

### Q2: 如何更新镜像？

**A**: 
```bash
# 拉取最新镜像
docker pull tekintian/alpine:3.20-node-py-go

# 在 VSCode 中
# F1 → Dev Containers: Rebuild Container
```

### Q3: 如何在容器中访问宿主机的文件？

**A**: 默认情况下，项目文件夹会自动挂载到容器的 `/workspace`。

如需额外挂载：
```json
{
  "mounts": [
    "source=/path/on/host,target=/path/in/container,type=bind"
  ]
}
```

### Q4: 容器中没有我的 SSH key？

**A**: 挂载 SSH 目录：
```json
{
  "mounts": [
    "source=${localEnv:HOME}/.ssh,target=/home/vscode/.ssh,type=bind"
  ]
}
```

### Q5: 如何调试容器中的问题？

**A**: 
```bash
# 进入运行中的容器
docker exec -it <container_id> /bin/sh

# 查看容器日志
docker logs <container_id>

# 检查资源使用
docker stats <container_id>
```

---

## 🔗 相关资源

- [VSCode Dev Containers 官方文档](https://code.visualstudio.com/docs/remote/containers)
- [Dev Container 规范](https://containers.dev/)
- [Alpine DevContainers GitHub](https://github.com/tekintian/alpine/tree/main/DevContainers)

---

## 📝 示例项目

### Python Web 项目

```json
{
  "name": "Python Web Dev",
  "image": "tekintian/alpine:3.20-node-py-go",
  "settings": {
    "python.defaultInterpreterPath": "/usr/bin/python"
  },
  "extensions": [
    "ms-python.python",
    "ms-python.vscode-pylance"
  ],
  "forwardPorts": [8000],
  "postCreateCommand": "pip install -r requirements.txt"
}
```

### Node.js 项目

```json
{
  "name": "Node.js Dev",
  "image": "tekintian/alpine:3.20-node-py-go",
  "settings": {
    "terminal.integrated.defaultProfile.linux": "bash"
  },
  "extensions": [
    "dbaeumer.vscode-eslint",
    "esbenp.prettier-vscode"
  ],
  "forwardPorts": [3000],
  "postCreateCommand": "npm install"
}
```

### Go 项目

```json
{
  "name": "Go Dev",
  "image": "tekintian/alpine:3.20-node-py-go",
  "extensions": [
    "golang.go"
  ],
  "postCreateCommand": "go mod download"
}
```

---

<div align="center">

**享受一致、高效的开发体验！** 🚀

</div>
