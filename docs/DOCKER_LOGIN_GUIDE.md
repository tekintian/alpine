# Docker 多平台一键登录指南

> **创建日期**: 2024-12-23  
> **目标**: 简化多平台 Docker 登录流程

---

## 🎯 问题场景

**之前**: 需要手动执行 3 次登录命令
```bash
docker login --username=tekin@aliyun.com registry.cn-hangzhou.aliyuncs.com
docker login ghcr.io -u tekintian
docker login docker.io -u tekintian
```

**现在**: 只需一条命令
```bash
./scripts/docker-login.sh
```

---

## 🚀 快速开始

### 步骤 1: 创建配置文件

```bash
# 复制模板
cp .env.example .env

# 编辑配置文件
vim .env
```

---

### 步骤 2: 填写凭证

编辑 `.env` 文件：

```bash
# Docker Hub
DOCKER_USERNAME=tekintian
DOCKER_PASSWORD=your_password

# GitHub Container Registry
GHCR_USERNAME=tekintian
GHCR_TOKEN=ghp_xxxxxxxxxxxx

# Aliyun
ALIYUN_USERNAME=tekin@aliyun.com
ALIYUN_PASSWORD=your_password
```

---

### 步骤 3: 一键登录

```bash
./scripts/docker-login.sh
```

**输出**:
```
=========================================
  Docker Multi-Platform Login
=========================================
Loading credentials from .env file...

=========================================
  Logging in to Docker Hub
=========================================
✅ Docker Hub login successful

=========================================
  Logging in to GitHub Container Registry
=========================================
✅ GHCR login successful

=========================================
  Logging in to Aliyun Container Registry
=========================================
✅ Aliyun login successful

=========================================
  Login Summary
=========================================
  Success: 3/3
🎉 All platforms logged in successfully!
```

---

## 🔧 配置说明

### 环境变量方式

如果不使用 `.env` 文件，可以直接设置环境变量：

```bash
export DOCKER_USERNAME=tekintian
export DOCKER_PASSWORD=your_password
export GHCR_TOKEN=ghp_xxxxxxxxxxxx
export ALIYUN_USERNAME=tekin@aliyun.com
export ALIYUN_PASSWORD=your_password

./scripts/docker-login.sh
```

---

### .env 文件方式（推荐）⭐

**优势**:
- ✅ 一次配置，多次使用
- ✅ 不会暴露在命令行历史中
- ✅ 便于管理多个环境

**安全提示**:
```bash
# ⚠️ 确保 .env 在 .gitignore 中
echo ".env" >> .gitignore

# ⚠️ 设置文件权限（仅自己可读）
chmod 600 .env
```

---

## 🔑 获取凭证

### Docker Hub

1. 访问: https://hub.docker.com/settings/security
2. 点击 "New Access Token"
3. 创建 token 并复制
4. 或者直接使用密码

---

### GitHub Container Registry (GHCR)

1. 访问: https://github.com/settings/tokens
2. 点击 "Generate new token (classic)"
3. 选择 scopes:
   - ✅ `read:packages`
   - ✅ `write:packages`
   - ✅ `delete:packages`
4. 生成并复制 token
5. Token 格式: `ghp_xxxxxxxxxxxx`

---

### 阿里云容器镜像服务

1. 访问: https://cr.console.aliyun.com/
2. 进入 "访问凭证"
3. 设置固定密码
4. 用户名通常是你的阿里云账号邮箱

---

## 💡 高级用法

### 选择性登录

如果只想登录特定平台，可以临时注释掉 `.env` 中的相应行：

```bash
# Docker Hub
DOCKER_USERNAME=tekintian
DOCKER_PASSWORD=your_password

# GitHub Container Registry (注释掉，跳过)
# GHCR_USERNAME=tekintian
# GHCR_TOKEN=ghp_xxxxxxxxxxxx

# Aliyun
ALIYUN_USERNAME=tekin@aliyun.com
ALIYUN_PASSWORD=your_password
```

运行后会显示：
```
⚠️  Skipping GHCR (token not set)
```

---

### CI/CD 中使用

在 GitHub Actions 中：

```yaml
name: Build and Push

on:
  push:
    branches: [main]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Login to all registries
        run: ./scripts/docker-login.sh
        env:
          DOCKER_USERNAME: ${{ secrets.DOCKER_USERNAME }}
          DOCKER_PASSWORD: ${{ secrets.DOCKER_PASSWORD }}
          GHCR_TOKEN: ${{ secrets.GHCR_TOKEN }}
          ALIYUN_USERNAME: ${{ secrets.ALIYUN_USERNAME }}
          ALIYUN_PASSWORD: ${{ secrets.ALIYUN_PASSWORD }}
      
      - name: Build and Push
        run: |
          cd base
          ./build.sh 3.20
```

---

### 本地开发工作流

```bash
# 1. 首次设置
cp .env.example .env
vim .env  # 填写凭证
chmod 600 .env

# 2. 每次构建前登录
./scripts/docker-login.sh

# 3. 构建和推送
cd base
./build.sh 3.20
```

---

## 🎨 输出示例

### 全部成功

```
=========================================
  Docker Multi-Platform Login
=========================================
Loading credentials from .env file...

=========================================
  Logging in to Docker Hub
=========================================
✅ Docker Hub login successful

=========================================
  Logging in to GitHub Container Registry
=========================================
✅ GHCR login successful

=========================================
  Logging in to Aliyun Container Registry
=========================================
✅ Aliyun login successful

=========================================
  Login Summary
=========================================
  Success: 3/3
🎉 All platforms logged in successfully!
```

---

### 部分失败

```
=========================================
  Docker Multi-Platform Login
=========================================
Loading credentials from .env file...

=========================================
  Logging in to Docker Hub
=========================================
✅ Docker Hub login successful

=========================================
  Logging in to GitHub Container Registry
=========================================
❌ GHCR login failed

=========================================
  Logging in to Aliyun Container Registry
=========================================
✅ Aliyun login successful

=========================================
  Login Summary
=========================================
  Success: 2/3
⚠️  Some platforms failed to login
```

---

### 全部跳过

```
=========================================
  Docker Multi-Platform Login
=========================================
.env file not found, using environment variables

=========================================
  Logging in to Docker Hub
=========================================
⚠️  Skipping Docker Hub (credentials not set)

=========================================
  Logging in to GitHub Container Registry
=========================================
⚠️  Skipping GHCR (token not set)

=========================================
  Logging in to Aliyun Container Registry
=========================================
⚠️  Skipping Aliyun (credentials not set)

=========================================
  Login Summary
=========================================
  Success: 0/3
❌ All platforms failed to login

Please check your credentials and try again.

Setup instructions:
  1. Copy .env.example to .env
  2. Edit .env with your credentials
  3. Run ./docker-login.sh again
```

---

## ⚙️ 脚本特性

### 1. 安全性

- ✅ 使用 `--password-stdin` 避免密码出现在进程列表中
- ✅ 支持 `.env` 文件，不暴露在命令行
- ✅ 自动检查 `.gitignore`

---

### 2. 灵活性

- ✅ 支持环境变量和 `.env` 文件
- ✅ 可以跳过未配置的平台
- ✅ 详细的错误提示

---

### 3. 用户友好

- ✅ 彩色输出
- ✅ 清晰的进度提示
- ✅ 登录摘要统计

---

### 4. 可靠性

- ✅ 自动检测登录成功/失败
- ✅ 每个平台独立处理
- ✅ 详细的错误信息

---

## 🔍 故障排查

### 问题 1: 认证失败

**错误**: `Login failed`

**解决**:
1. 检查用户名和密码是否正确
2. 确认 token 未过期
3. 验证网络连接

---

### 问题 2: .env 文件未加载

**错误**: `.env file not found`

**解决**:
```bash
# 确认文件存在
ls -la .env

# 确认文件名正确（没有 .txt 后缀）
mv .env.txt .env
```

---

### 问题 3: 权限问题

**错误**: `Permission denied`

**解决**:
```bash
chmod +x scripts/docker-login.sh
chmod 600 .env
```

---

## 📋 最佳实践

### 1. 使用 Access Token

**Docker Hub**:
- 推荐使用 Access Token 而非密码
- 更安全，可以随时撤销

**GitHub**:
- 必须使用 Personal Access Token
- 最小权限原则

---

### 2. 定期更新凭证

```bash
# 每 90 天更新一次 token
# 1. 生成新 token
# 2. 更新 .env 文件
# 3. 测试登录
./scripts/docker-login.sh
```

---

### 3. 备份配置

```bash
# 加密备份
gpg --symmetric --cipher-algo AES256 .env

# 恢复
gpg --decrypt .env.gpg > .env
```

---

### 4. 多环境配置

```bash
# 开发环境
cp .env.example .env.dev
vim .env.dev

# 生产环境
cp .env.example .env.prod
vim .env.prod

# 使用时
ENV_FILE=.env.prod ./scripts/docker-login.sh
```

---

## 🎉 总结

通过一键登录脚本，我们实现了：

✅ **简化**: 3 条命令 → 1 条命令  
✅ **安全**: 密码不暴露在命令行  
✅ **灵活**: 支持环境变量和配置文件  
✅ **智能**: 自动检测和错误提示  
✅ **可靠**: 独立的平台处理  

**让 Docker 登录变得简单优雅！** 🚀

---

**文档版本**: 1.0.0  
**最后更新**: 2024-12-23  
**维护者**: Tekin Tian
