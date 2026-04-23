# DevContainer 最佳实践指南

## 🎯 概述

本文档提供 DevContainer 配置的最佳实践，帮助你创建高效、可维护的开发环境。

---

## 📋 核心原则

### 1. 最小化原则
- ✅ 只安装项目必需的扩展和工具
- ✅ 避免在容器中存储个人配置
- ✅ 使用挂载而非复制来共享文件

### 2. 可复现原则
- ✅ 使用固定版本的镜像标签
- ✅ 所有配置都在版本控制中
- ✅ 避免手动修改容器内环境

### 3. 性能优先原则
- ✅ 合理配置挂载选项
- ✅ 优化扩展安装
- ✅ 减少不必要的初始化命令

---

## 🔧 配置最佳实践

### 1. 镜像选择

#### ✅ 推荐做法

```json
{
  // 使用固定的完整标签
  "image": "ghcr.io/tekintian/alpine:dev-modern-node-py-go",
  
  // 或使用带版本号的标签
  "image": "tekintian/alpine:3.20-node-py-go"
}
```

#### ❌ 避免做法

```json
{
  // 不要使用 latest（不可复现）
  "image": "ghcr.io/tekintian/alpine:latest",
  
  // 不要使用模糊标签
  "image": "alpine-dev"
}
```

**原因**：
- 固定标签确保所有开发者使用相同的环境
- 便于问题排查和回滚
- 构建缓存更有效

---

### 2. 工作区配置

#### ✅ 推荐做法

```json
{
  "workspaceFolder": "/workspace",
  "mounts": [
    // 使用变量引用，跨平台兼容
    "source=${localWorkspaceFolder},target=/workspace,type=bind",
    
    // 添加一致性选项提升性能
    "source=${localEnv:HOME}/.ssh,target=/root/.ssh,type=bind,consistency=cached"
  ]
}
```

#### ❌ 避免做法

```json
{
  // 硬编码路径（不跨平台）
  "mounts": [
    "source=/Users/username/project,target=/workspace,type=bind"
  ],
  
  // 缺少一致性选项（macOS 上性能差）
  "mounts": [
    "source=${localEnv:HOME}/.ssh,target=/root/.ssh,type=bind"
  ]
}
```

**关键挂载点**：

| 挂载源 | 目标位置 | 用途 | 必要性 |
|--------|---------|------|--------|
| `${localWorkspaceFolder}` | `/workspace` | 项目代码 | **必需** |
| `${localEnv:HOME}/.ssh` | `/root/.ssh` | Git SSH 密钥 | 推荐 |
| `${localEnv:HOME}/.gitconfig` | `/root/.gitconfig` | Git 配置 | 推荐 |
| `${localEnv:HOME}/.npm` | `/root/.npm` | npm 缓存 | 可选 |
| `${localEnv:HOME}/.cache/pip` | `/root/.cache/pip` | pip 缓存 | 可选 |

---

### 3. 用户权限

#### ✅ 推荐做法

```json
{
  // 根据镜像选择合适的用户
  "remoteUser": "root",  // Alpine 基础镜像通常用 root
  
  // 或创建专用用户
  "remoteUser": "vscode",
  "containerUser": "vscode"
}
```

**注意事项**：
- Alpine 镜像默认通常是 `root` 用户
- 如果镜像创建了 `vscode` 用户，使用该用户更安全
- 确保挂载的文件权限正确

---

### 4. 扩展管理

#### ✅ 推荐做法

```json
{
  "customizations": {
    "vscode": {
      "extensions": [
        // 按语言分组，添加注释
        "ms-python.python",           // Python 支持
        "ms-python.vscode-pylance",   // Python 语言服务器
        
        "golang.go",                  // Go 支持
        
        "dbaeumer.vscode-eslint",     // JavaScript Lint
        "esbenp.prettier-vscode",     // 代码格式化
        
        "EditorConfig.EditorConfig"   // 编辑器配置
      ]
    }
  }
}
```

#### ❌ 避免做法

```json
{
  "customizations": {
    "vscode": {
      "extensions": [
        // 安装太多扩展（影响启动速度）
        "extension1",
        "extension2",
        "... 50+ extensions"
      ]
    }
  }
}
```

**扩展选择原则**：
1. **必需扩展** - 项目核心语言支持
2. **推荐扩展** - 提升开发效率的工具
3. **可选扩展** - 个人偏好（建议在用户设置中配置）

---

### 5. 环境变量

#### ✅ 推荐做法

```json
{
  "containerEnv": {
    // 开发环境标识
    "NODE_ENV": "development",
    
    // 自定义配置
    "APK_MIRROR": "mirrors.ustc.edu.cn",
    
    // 调试标志
    "DEBUG": "true"
  }
}
```

**常用环境变量**：

| 变量 | 值 | 用途 |
|------|-----|------|
| `NODE_ENV` | `development` | Node.js 开发模式 |
| `PYTHONUNBUFFERED` | `1` | Python 输出不缓冲 |
| `GO111MODULE` | `on` | Go modules 启用 |
| `APK_MIRROR` | `mirrors.xxx.com` | Alpine 包管理器镜像 |

---

### 6. 端口转发

#### ✅ 推荐做法

```json
{
  // 明确列出需要的端口
  "forwardPorts": [
    3000,   // Web 应用
    8000,   // API 服务
    5432    // 数据库（如果需要）
  ]
}
```

**提示**：
- 只转发实际需要的端口
- 在注释中标明端口用途
- 考虑安全性，不要暴露敏感端口

---

### 7. 初始化命令

#### ✅ 推荐做法

```json
{
  // 容器创建后执行（只执行一次）
  "postCreateCommand": "pip install -r requirements.txt && npm install",
  
  // 每次容器启动时执行
  "postStartCommand": "echo 'DevContainer ready!'",
  
  // 附加到容器时执行
  "postAttachCommand": "git pull"
}
```

#### ❌ 避免做法

```json
{
  // 不要在 postCreateCommand 中执行耗时操作
  "postCreateCommand": "npm install && pip install && go mod download && ..."
}
```

**最佳实践**：
1. **postCreateCommand** - 安装依赖（只在首次创建时执行）
2. **postStartCommand** - 轻量级检查或提示
3. **postAttachCommand** - 同步最新代码

---

## 🚀 性能优化

### 1. 挂载优化

```json
{
  "mounts": [
    // macOS 上使用 cached 提升读取性能
    "source=${localEnv:HOME}/.ssh,target=/root/.ssh,type=bind,consistency=cached",
    
    // 频繁写入的目录使用 delegated
    "source=${localEnv:HOME}/.cache,target=/root/.cache,type=bind,consistency=delegated"
  ]
}
```

**一致性选项**：

| 选项 | 适用场景 | 说明 |
|------|---------|------|
| `cached` | 读多写少 | SSH keys, 配置文件 |
| `delegated` | 写多读少 | 缓存目录, node_modules |
| 默认 | 一般情况 | 平衡读写性能 |

### 2. 扩展加载优化

```json
{
  "customizations": {
    "vscode": {
      "extensions": [
        // 只安装必需的扩展
        "ms-python.python"
      ],
      
      // 禁用不需要的默认扩展
      "settings": {
        "extensions.ignoreRecommendations": true
      }
    }
  }
}
```

### 3. 镜像预拉取

```bash
# 在团队中分享预拉取脚本
#!/bin/bash
docker pull ghcr.io/tekintian/alpine:dev-modern-node-py-go
```

---

## 🔒 安全最佳实践

### 1. 敏感信息管理

#### ✅ 推荐做法

```json
{
  // 使用环境变量文件
  "containerEnv": {
    "DATABASE_URL": "${localEnv:DATABASE_URL}"
  },
  
  // 或使用 secrets
  "secrets": [
    "GITHUB_TOKEN",
    "DOCKER_PASSWORD"
  ]
}
```

创建 `.env` 文件（添加到 `.gitignore`）：
```bash
DATABASE_URL=postgresql://user:pass@localhost/db
API_KEY=your-api-key
```

#### ❌ 避免做法

```json
{
  // 不要在 devcontainer.json 中硬编码密码
  "containerEnv": {
    "DATABASE_URL": "postgresql://user:password@localhost/db"
  }
}
```

### 2. SSH 密钥安全

```json
{
  "mounts": [
    // 只读挂载 SSH 密钥
    "source=${localEnv:HOME}/.ssh,target=/root/.ssh,type=bind,readonly"
  ]
}
```

### 3. Git 配置

```json
{
  "mounts": [
    // 挂载 Git 配置
    "source=${localEnv:HOME}/.gitconfig,target=/root/.gitconfig,type=bind,consistency=cached"
  ]
}
```

---

## 📁 项目结构最佳实践

### 标准结构

```
project/
├── .devcontainer/
│   ├── devcontainer.json          # 主配置文件
│   ├── Dockerfile                 # 自定义 Dockerfile（可选）
│   ├── docker-compose.yml         # Docker Compose（可选）
│   └── README.md                  # DevContainer 说明（可选）
├── src/
├── tests/
└── ...
```

### 复杂项目

```
project/
├── .devcontainer/
│   ├── devcontainer.json          # 基础配置
│   ├── devcontainer-backend.json  # 后端开发配置
│   ├── devcontainer-frontend.json # 前端开发配置
│   └── docker-compose.yml         # 多服务配置
├── backend/
├── frontend/
└── ...
```

---

## 🐛 常见问题和解决方案

### Q1: 容器启动很慢？

**解决方案**：

1. **预拉取镜像**
```bash
docker pull ghcr.io/tekintian/alpine:dev-modern-node-py-go
```

2. **减少扩展数量**
```json
{
  "customizations": {
    "vscode": {
      "extensions": [
        // 只保留必需的
      ]
    }
  }
}
```

3. **优化挂载**
```json
{
  "mounts": [
    "source=${localEnv:HOME}/.ssh,target=/root/.ssh,type=bind,consistency=cached"
  ]
}
```

---

### Q2: 文件同步慢（特别是 macOS）？

**解决方案**：

```json
{
  "mounts": [
    // 使用 cached 或 delegated
    "source=${localWorkspaceFolder},target=/workspace,type=bind,consistency=cached"
  ]
}
```

或者使用 Volume 而非 Bind Mount：
```json
{
  "workspaceMount": "source=myproject,target=/workspace,type=volume",
  "workspaceFolder": "/workspace"
}
```

---

### Q3: Git 提交失败（权限问题）？

**解决方案**：

```json
{
  "remoteUser": "root",  // 使用 root 用户
  
  // 或确保用户 ID 匹配
  "containerUser": "vscode",
  "updateRemoteUserUID": true
}
```

---

### Q4: 扩展安装失败？

**解决方案**：

1. **检查网络连接**
```bash
# 在容器中测试
curl https://open-vsx.org
```

2. **使用备用扩展市场**
```json
{
  "customizations": {
    "vscode": {
      "settings": {
        "extensions.gallery.serviceUrl": "https://open-vsx.org/vscode/gallery",
        "extensions.itemUrl": "https://open-vsx.org/vscode/item"
      }
    }
  }
}
```

---

### Q5: 如何调试 DevContainer 配置？

**解决方案**：

1. **查看日志**
```
VSCode → 帮助 → 切换开发人员工具 → Console
```

2. **重建容器**
```
F1 → Dev Containers: Rebuild Container
```

3. **查看详细日志**
```
F1 → Developer: Show Logs → Remote Server
```

---

## 📊 配置模板

### 模板 1：Python 项目

```json
{
  "name": "Python Dev",
  "image": "tekintian/alpine:3.20-node-py-go",
  "workspaceFolder": "/workspace",
  "mounts": [
    "source=${localWorkspaceFolder},target=/workspace,type=bind",
    "source=${localEnv:HOME}/.ssh,target=/root/.ssh,type=bind,consistency=cached",
    "source=${localEnv:HOME}/.gitconfig,target=/root/.gitconfig,type=bind,consistency=cached"
  ],
  "remoteUser": "root",
  "containerEnv": {
    "PYTHONUNBUFFERED": "1",
    "PYTHONDONTWRITEBYTECODE": "1"
  },
  "customizations": {
    "vscode": {
      "extensions": [
        "ms-python.python",
        "ms-python.vscode-pylance",
        "ms-python.black-formatter"
      ],
      "settings": {
        "python.defaultInterpreterPath": "/usr/bin/python",
        "editor.formatOnSave": true,
        "[python]": {
          "editor.defaultFormatter": "ms-python.black-formatter"
        }
      }
    }
  },
  "postCreateCommand": "pip install -r requirements.txt"
}
```

### 模板 2：Node.js 项目

```json
{
  "name": "Node.js Dev",
  "image": "tekintian/alpine:3.20-node-py-go",
  "workspaceFolder": "/workspace",
  "mounts": [
    "source=${localWorkspaceFolder},target=/workspace,type=bind",
    "source=${localEnv:HOME}/.ssh,target=/root/.ssh,type=bind,consistency=cached",
    "source=${localEnv:HOME}/.npm,target=/root/.npm,type=bind,consistency=delegated"
  ],
  "remoteUser": "root",
  "forwardPorts": [3000],
  "customizations": {
    "vscode": {
      "extensions": [
        "dbaeumer.vscode-eslint",
        "esbenp.prettier-vscode"
      ],
      "settings": {
        "editor.formatOnSave": true,
        "editor.defaultFormatter": "esbenp.prettier-vscode"
      }
    }
  },
  "postCreateCommand": "npm install"
}
```

### 模板 3：Go 项目

```json
{
  "name": "Go Dev",
  "image": "tekintian/alpine:3.20-node-py-go",
  "workspaceFolder": "/workspace",
  "mounts": [
    "source=${localWorkspaceFolder},target=/workspace,type=bind",
    "source=${localEnv:HOME}/.ssh,target=/root/.ssh,type=bind,consistency=cached"
  ],
  "remoteUser": "root",
  "containerEnv": {
    "GO111MODULE": "on"
  },
  "customizations": {
    "vscode": {
      "extensions": [
        "golang.go"
      ],
      "settings": {
        "go.useLanguageServer": true,
        "go.lintTool": "golangci-lint"
      }
    }
  },
  "postCreateCommand": "go mod download"
}
```

### 模板 4：多语言项目（参考当前配置）

```json
{
  "name": "alpine-dev",
  "image": "ghcr.io/tekintian/alpine:3.20-cpp-dev",
  "containerEnv": {
    "APK_MIRROR": "mirrors.ustc.edu.cn"
  },
  "workspaceFolder": "/workspace",
  "mounts": [
    "source=${localWorkspaceFolder},target=/workspace,type=bind",
    "source=${localEnv:HOME}/.ssh,target=/root/.ssh,type=bind,consistency=cached",
    "source=${localEnv:HOME}/.gitconfig,target=/root/.gitconfig,type=bind,consistency=cached"
  ],
  "overrideCommand": false,
  "remoteUser": "root",
  "customizations": {
    "vscode": {
      "extensions": [
        "dbaeumer.vscode-eslint",
        "ms-python.python",
        "EditorConfig.EditorConfig"
      ]
    }
  }
}
```

---

## 🔗 相关资源

- [VSCode Dev Containers 官方文档](https://code.visualstudio.com/docs/remote/containers)
- [Dev Container 规范](https://containers.dev/)
- [Alpine DevContainers](https://github.com/tekintian/alpine/tree/main/DevContainers)
- [VSCode Remote Development](https://code.visualstudio.com/docs/remote/remote-overview)

---

## 📝 检查清单

在提交 `devcontainer.json` 之前，确认：

- [ ] 使用固定的镜像标签
- [ ] 配置了工作区挂载
- [ ] 添加了 SSH 和 Git 配置挂载（如需要）
- [ ] 只安装了必需的扩展
- [ ] 设置了合适的远程用户
- [ ] 配置了必要的环境变量
- [ ] 添加了端口转发（如需要）
- [ ] 测试了容器启动和扩展安装
- [ ] 验证了文件同步性能
- [ ] 没有硬编码敏感信息

---

<div align="center">

**遵循这些最佳实践，打造高效的 DevContainer 开发环境！** 🚀

</div>
