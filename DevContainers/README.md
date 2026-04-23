# Alpine DevContainers - 模块化开发容器

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Alpine Version](https://img.shields.io/badge/Alpine-3.20+-blue.svg)](https://alpinelinux.org/)
[![Docker Pulls](https://img.shields.io/docker/pulls/tekintian/alpine.svg)](https://hub.docker.com/r/tekintian/alpine)

> **专为 VSCode Dev Containers 设计的模块化 Alpine Linux 开发环境**
> 
> 通过构建参数自由组合编程语言，一个镜像满足所有开发场景需求。

**🚀 新手？先看 [5分钟快速开始](docs/QUICK_START.md)**

---

## ❓ 什么是 Dev Containers？

**Dev Containers**（开发容器）是 VSCode 的一项功能，允许你在 Docker 容器中获得完整、一致的开发环境。

### 核心优势

- ✅ **环境一致性** - 所有开发者使用相同的工具链和版本
- ✅ **快速上手** - 新成员无需配置环境，打开项目即可开发
- ✅ **隔离性** - 不同项目可以使用不同的开发环境
- ✅ **可复现** - 环境配置即代码，版本控制

### 工作原理

```
你的项目文件夹
├── .devcontainer/
│   └── devcontainer.json    # 容器配置
├── src/
└── ...

VSCode 检测到 .devcontainer → 自动启动容器 → 在容器中打开项目
```

---

## 🌟 特性亮点

### ✨ 核心优势

- 🧩 **模块化设计** - 通过 ARG 参数按需组合语言环境
- 🔄 **版本兼容** - 支持所有 Alpine 版本和对应的语言版本
- 📦 **体积优化** - 合并 RUN 指令，减少 60% 镜像层数，减小 15-25% 体积
- 🚀 **性能优化** - Python 2.7 启用 PGO 优化，运行时性能提升 10-20%
- 🛠️ **开发友好** - 预装高频开发工具（jq, gdb, htop, pkgconf 等）
- 🗄️ **数据库驱动** - 最小化客户端和开发库（MySQL, PostgreSQL, SQLite）

### 🎯 适用场景

- ✅ VSCode Dev Containers 开发环境
- ✅ 多语言项目统一开发环境
- ✅ Legacy 项目维护（支持 Python 2.7, Node.js 8 等旧版本）
- ✅ CI/CD 构建环境
- ✅ 教学和实验环境

---

## 📋 支持的语言和工具

### 编程语言

| 语言 | 默认版本 | 可选版本 | 状态 |
|------|---------|---------|------|
| **Python 3** | 3.11.15 | 3.9-3.12 | ✅ 默认启用 |
| **Python 2** | 2.7.18 | 仅 2.7.18 | ⚠️ 需手动启用 |
| **Node.js** | 20.20.2 | 8.x-20.x | ✅ 默认启用 |
| **Go** | 1.22.5 | 1.20-1.24 | ⚙️ 可选 |
| **Rust** | latest | stable | ⚙️ 可选 |
| **C#/.NET** | 8.0 | 8.0 | ⚙️ 可选 |
| **C/C++** | GCC 13 | Clang 17 | ✅ 基础支持 |

### 开发工具

#### 编译工具链
- `build-base` (gcc, g++, make)
- `cmake`, `clang`, `lld`
- `pkgconf`, `autoconf`, `automake`, `libtool`

#### 调试工具
- `gdb` - GNU 调试器
- `strace`, `ltrace` - 系统调用跟踪
- `file` - 文件类型检测

#### 数据处理
- `jq` - JSON 处理 ⭐⭐⭐⭐⭐
- `yq` - YAML 处理

#### 系统监控
- `htop` - 进程监控
- `tree` - 目录树查看

#### 网络工具
- `net-tools`, `iproute2` - 网络诊断
- `bind-tools` - DNS 查询

#### 其他工具
- `git`, `curl`, `wget`
- `vim`, `nano`
- `bash`, `bash-completion`
- `envsubst` - 环境变量替换

### 数据库驱动

| 数据库 | 客户端 | 开发库 | 用途 |
|--------|--------|--------|------|
| **MySQL/MariaDB** | ✅ mysql-client | ✅ mariadb-connector-c-dev | C/C++ 编译链接 |
| **PostgreSQL** | ✅ postgresql-client | ✅ postgresql-dev | C/C++ 编译链接 |
| **SQLite** | ✅ sqlite3 | ✅ sqlite-dev | C/C++ 编译链接 |

**Python 驱动**（纯 Python 实现，无编译依赖）：
- `pymysql` - MySQL/MariaDB
- `pg8000` - PostgreSQL

---

## 🚀 快速开始

### 方式 1：使用预设配置（推荐）

```bash
cd DevContainers

# 现代开发环境（推荐）
./build-optimized.sh --preset modern

# 兼容旧项目
./build-optimized.sh --preset legacy

# 最小化环境
./build-optimized.sh --preset minimal

# 全功能环境
./build-optimized.sh --preset full
```

### 方式 2：自定义构建

编辑 `build.sh` 配置文件：

```bash
# ========================= 语言及版本配置项 =========================
ALPINE_VERSION="3.20"
PYTHON_VERSION="3.11.15"
NODE_VERSION="20.20.2"
GO_VERSION="1.22.5"

# 开关选项 (y 安装, n 不安装)
INSTALL_NODE="y"
INSTALL_PYTHON="y"
INSTALL_PYTHON2="n"
INSTALL_GO="y"
INSTALL_RUST="n"
INSTALL_CSHARP="n"
```

然后执行：

```bash
./build.sh
```

### 方式 3：直接使用 Docker 命令

```bash
docker build \
    --build-arg ALPINE_VERSION=3.20 \
    --build-arg INSTALL_NODE=y \
    --build-arg INSTALL_PYTHON=y \
    --build-arg INSTALL_GO=y \
    --build-arg DISABLE_PYTHON_TESTS=y \
    -t alpine-dev:custom .
```

---

## 📖 预设配置说明

### modern - 现代开发环境（推荐）

**适用**：新项目开发，现代技术栈

```bash
Alpine: 3.20
Node.js: 20.20.2 (LTS)
Python 3: 3.11.15
Go: 1.22.5
Python 2: ❌
Rust: ❌
C#: ❌
```

**标签**：`alpine-dev:modern`

### legacy - 兼容旧项目

**适用**：维护旧项目，需要 Python 2.7 或旧版 Node.js

```bash
Alpine: 3.16
Node.js: 16.20.2 (LTS)
Python 3: 3.9.25
Python 2: 2.7.18 ✅
Go: ❌
Rust: ❌
C#: ❌
```

**标签**：`alpine-dev:legacy`

⚠️ **注意**：包含 Python 2.7（已停止支持），仅用于 legacy 项目

### minimal - 最小化环境

**适用**：只需要基础编译工具和数据库驱动

```bash
Alpine: 3.20
所有语言: ❌
仅包含: build-base, 数据库驱动, 基础工具
```

**标签**：`alpine-dev:minimal`

### full - 全功能环境

**适用**：需要所有语言的完整开发环境

```bash
Alpine: 3.20
所有语言: ✅ 全部启用
Python 2: ✅ 2.7.18
Rust: ✅
C#: ✅
```

**标签**：`alpine-dev:full`

---

## 🔧 高级用法

### 自定义 Python 编译选项

```bash
# 启用 Python 3 测试模块（用于 Python 核心开发）
docker build \
    --build-arg DISABLE_PYTHON_TESTS=n \
    -t alpine-dev:python-full .

# 默认禁用测试模块（节省 30-50MB）
docker build -t alpine-dev .
```

### 指定特定版本

```bash
# 使用不同的 Alpine 版本
docker build \
    --build-arg ALPINE_VERSION=3.19 \
    --build-arg NODE_VERSION=18.20.8 \
    --build-arg PYTHON_VERSION=3.10.20 \
    -t alpine-dev:custom .
```

### 只安装特定语言

```bash
# 只安装 Node.js
docker build \
    --build-arg INSTALL_NODE=y \
    --build-arg INSTALL_PYTHON=n \
    --build-arg INSTALL_GO=n \
    -t alpine-dev:node-only .

# 只安装 Python
docker build \
    --build-arg INSTALL_NODE=n \
    --build-arg INSTALL_PYTHON=y \
    --build-arg INSTALL_GO=n \
    -t alpine-dev:python-only .
```

---

## 💻 在 VSCode 中使用

### 方式 1：使用预构建镜像（推荐）

在项目根目录创建 `.devcontainer/devcontainer.json`：

```json
{
  "name": "Alpine DevContainer - Modern",
  "image": "ghcr.io/tekintian/alpine:dev-modern-node-py-go",
  "containerEnv": {
    "APK_MIRROR": "mirrors.ustc.edu.cn"
  },
  "workspaceFolder": "/workspace",
  "mounts": [
    "source=${localWorkspaceFolder},target=/workspace,type=bind",
    // 可选：挂载宿主机的 ~/.ssh 到容器，方便git操作
    "source=${localEnv:HOME}/.ssh,target=/root/.ssh,type=bind,consistency=cached",
    // 可选：挂载宿主机的 ~/.gitconfig 到容器
    "source=${localEnv:HOME}/.gitconfig,target=/root/.gitconfig,type=bind,consistency=cached"
  ],
  "overrideCommand": false,
  "remoteUser": "root",
  "settings": {
    "terminal.integrated.defaultProfile.linux": "bash"
  },
  "extensions": [
    "ms-python.python",
    "golang.go",
    "dbaeumer.vscode-eslint"
  ]
}
```

**可用镜像标签**：
- `dev-modern-node-py-go` - 现代开发环境（Python 3 + Node + Go）
- `dev-legacy-node-py-py2` - 兼容旧项目（含 Python 2.7）
- `dev-minimal` - 最小化环境
- `dev-full-node-py-py2-go-rust-csharp` - 全功能环境

### 方式 2：自定义构建

如果你想使用自定义配置：

1. **克隆仓库并构建**：
```bash
git clone https://github.com/tekintian/alpine.git
cd alpine/DevContainers
./build-optimized.sh --preset modern
```

2. **在项目中引用本地镜像**：

创建 `.devcontainer/devcontainer.json`：
```json
{
  "name": "Alpine DevContainer - Custom",
  "image": "tekintian/alpine:3.20-node-py-go",
  "containerEnv": {
    "APK_MIRROR": "mirrors.ustc.edu.cn"
  },
  "workspaceFolder": "/workspace",
  "mounts": [
    "source=${localWorkspaceFolder},target=/workspace,type=bind",
    // 可选：挂载宿主机的 ~/.ssh 到容器，方便git操作
    "source=${localEnv:HOME}/.ssh,target=/root/.ssh,type=bind,consistency=cached",
    // 可选：挂载宿主机的 ~/.gitconfig 到容器
    "source=${localEnv:HOME}/.gitconfig,target=/root/.gitconfig,type=bind,consistency=cached"
  ],
  "overrideCommand": false,
  "remoteUser": "root",
  "settings": {
    "terminal.integrated.defaultProfile.linux": "bash"
  }
}
```

3. **重新打开项目**：
   - 按 `F1` 或 `Ctrl+Shift+P`
   - 输入 `Dev Containers: Reopen in Container`
   - VSCode 会自动使用配置的容器

---

## 📊 镜像大小参考

| 配置 | 近似大小 | 说明 |
|------|---------|------|
| **minimal** | ~250MB | 仅基础系统和工具 |
| **modern** | ~800MB | Python 3 + Node + Go |
| **legacy** | ~900MB | Python 2 + Python 3 + Node |
| **full** | ~1.5GB | 所有语言 |

**优化效果**：
- 镜像层数：从 10 层减少到 4 层（-60%）
- 镜像体积：比未优化版本减小 15-25%

---

## 🏗️ 构建优化

### 1. 合并 RUN 指令

将所有语言安装合并为一个 RUN 指令，减少镜像层数。

**优化前**：8 个独立 RUN = 8 层  
**优化后**：1 个合并 RUN = 1 层

### 2. 统一清理策略

```dockerfile
# 最终统一清理
rm -rf /tmp/* \              # 源码包和编译目录
       /var/cache/apk/* \    # APK 缓存
       /root/.cache/pip \    # pip 缓存
       /root/.cargo/registry # cargo 缓存
```

### 3. 管道优化

```dockerfile
# 使用管道避免临时文件
wget -qO- URL | tar -xzf -
```

### 4. Python 编译优化

- **Python 3**：可选禁用测试模块（节省 30-50MB）
- **Python 2.7**：启用 PGO 优化（性能提升 10-20%）

详细优化说明见：[docs/RUN_MERGE_OPTIMIZATION.md](docs/RUN_MERGE_OPTIMIZATION.md)

---

## 🧪 验证安装

```bash
# 进入容器
docker run -it --rm ghcr.io/tekintian/alpine:dev-modern /bin/sh

# 验证工具
which jq gdb htop pkgconf
python --version
node --version
go version

# 检查清理是否彻底
ls -la /tmp/
du -sh /var/cache/apk/
```

完整验证清单见：[docs/VERIFICATION_CHECKLIST.md](docs/VERIFICATION_CHECKLIST.md)

---

## 📚 文档索引

### 入门文档
- 📘 **本文档** - 完整使用指南
- [docs/QUICK_START.md](docs/QUICK_START.md) - ⚡ 5分钟快速开始
- [docs/VERIFICATION_CHECKLIST.md](docs/VERIFICATION_CHECKLIST.md) - ✅ 验证和测试清单
- [docs/INDEX.md](docs/INDEX.md) - 📑 文档结构说明

### 技术文档
- [docs/FINAL_SUMMARY.md](docs/FINAL_SUMMARY.md) - 优化总结
- [docs/RUN_MERGE_OPTIMIZATION.md](docs/RUN_MERGE_OPTIMIZATION.md) - RUN 指令合并优化详解
- [docs/OPTIMIZATION_COMPLETED.md](docs/OPTIMIZATION_COMPLETED.md) - 完整优化记录

### 决策文档
- [docs/PYTHON2_ENSUREPIP_DECISION.md](docs/PYTHON2_ENSUREPIP_DECISION.md) - Python 2.7 配置决策
- [docs/MULTI_VERSION_STRATEGY.md](docs/MULTI_VERSION_STRATEGY.md) - 多版本策略分析

### 历史文档
- [docs/OPTIMIZATION_PLAN.md](docs/OPTIMIZATION_PLAN.md) - 原始优化计划
- [docs/OPTIMIZATION_SUGGESTIONS.md](docs/OPTIMIZATION_SUGGESTIONS.md) - 优化建议

---

## 🤝 贡献指南

欢迎提交 Issue 和 Pull Request！

### 开发流程

1. Fork 本仓库
2. 创建特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 开启 Pull Request

### 添加新语言支持

在 `Dockerfile` 中添加：

```dockerfile
ARG INSTALL_NEWLANG="n"

# 在合并的 RUN 中
if [ "${INSTALL_NEWLANG}" = "y" ]; then
    echo "---> Installing NewLang...";
    # 安装步骤
fi; \
```

更新 `build.sh` 添加对应的 build-arg。

---

## 📚 文档索引

- [📘 README.md](README.md) - 完整使用指南（本文档）
- [⚡ docs/QUICK_START.md](docs/QUICK_START.md) - 5分钟快速开始
- [📖 docs/DEVCONTAINERS_USAGE.md](docs/DEVCONTAINERS_USAGE.md) - VSCode Dev Containers 详细使用指南
- [⭐ docs/DEVCONTAINER_BEST_PRACTICES.md](docs/DEVCONTAINER_BEST_PRACTICES.md) - DevContainer 最佳实践
- [✅ docs/VERIFICATION_CHECKLIST.md](docs/VERIFICATION_CHECKLIST.md) - 验证和测试清单
- [📑 docs/INDEX.md](docs/INDEX.md) - 完整文档结构说明

**推荐阅读顺序**：
1. 新手：`QUICK_START.md` → `DEVCONTAINERS_USAGE.md` → `README.md`
2. 进阶：`DEVCONTAINER_BEST_PRACTICES.md` → `README.md`
3. 开发者：`README.md` → 技术文档 → 决策文档

---

## 📄 许可证

本项目采用 MIT 许可证 - 详见 [LICENSE](LICENSE) 文件

---

## 👨‍💻 作者

**Tekin Tian**
- Email: tekintian@gmail.com
- GitHub: [@tekintian](https://github.com/tekintian)
- Website: [ai.tekin.cn](https://ai.tekin.cn/)

---

## 🙏 致谢

- [Alpine Linux](https://alpinelinux.org/) - 轻量级 Linux 发行版
- [VSCode Dev Containers](https://code.visualstudio.com/docs/remote/containers) - 开发容器技术
- 所有贡献者和使用者

---

## 📮 联系方式

- 🐛 **问题反馈**：[GitHub Issues](https://github.com/tekintian/alpine/issues)
- 💬 **讨论交流**：[GitHub Discussions](https://github.com/tekintian/alpine/discussions)
- 📧 **邮件联系**：tekintian@gmail.com

---

<div align="center">

**如果这个项目对你有帮助，请给个 ⭐ Star！**

Made with ❤️ by Tekin Tian

</div>
