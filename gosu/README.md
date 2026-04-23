# Alpine Gosu

## 📋 说明

轻量级基础镜像，集成 **gosu**（用户权限切换工具）和 **tini**（PID 1 管理器）。

### 特性

- ✅ **Gosu**: 从源码编译的用户权限切换工具（更安全、更可靠）
- ✅ **Tini**: 正确的 PID 1 信号处理
- ✅ **Envsubst**: 从源码编译的环境变量替换工具
- ✅ **PRC 时区**: 默认中国时区配置
- ✅ **UTF-8**: 完整的 UTF-8 语言环境
- ✅ **静态链接**: gosu 完全静态编译，无 libc 依赖
- ✅ **多架构**: 自动检测并编译对应架构
- ✅ **轻量级**: 基于 Alpine，最小化镜像体积
- ✅ **三阶段构建**: 分离编译和运行环境，极致优化

---

## 🎯 Gosu vs Su-exec

| 特性 | Gosu | Su-exec |
|------|------|---------|
| **大小** | ~2MB | ~10KB |
| **依赖** | 无 | 无 |
| **功能** | 完整 | 基础 |
| **安全性** | GPG 签名验证 | 无验证 |
| **兼容性** | 广泛 | Alpine 专用 |
| **推荐场景** | 生产环境 | 轻量级场景 |

**选择建议**:
- 🔹 **生产环境**: 使用 gosu（更安全、功能更全）
- 🔹 **轻量级场景**: 使用 su-exec（更小、更快）

---

## 🏗️ 三阶段构建

### 架构设计

```
┌─────────────────────────────────────────┐
│  Stage 1: gosu-builder (Golang)         │
│  - 基于 golang:1.21-alpine              │
│  - 克隆 gosu 源码                       │
│  - 禁用 CGO（静态链接）                  │
│  - 编译 gosu                            │
│  - 验证功能                             │
│  - 清理 Go 缓存                         │
└─────────────────────────────────────────┘
              ↓ COPY --from
┌─────────────────────────────────────────┐
│  Stage 2: envsubst-builder (Alpine)     │
│  - 安装编译工具 (git, gcc, make)        │
│  - 克隆 envsubst 源码                   │
│  - 编译 envsubst                        │
│  - 清理构建依赖                         │
└─────────────────────────────────────────┘
              ↓ COPY --from
┌─────────────────────────────────────────┐
│  Stage 3: Final Image (Alpine)          │
│  - 安装 tini                            │
│  - 设置时区                             │
│  - 复制 gosu (从 Stage 1)               │
│  - 复制 envsubst (从 Stage 2)           │
│  - 验证功能                             │
│  - 零编译工具                           │
└─────────────────────────────────────────┘
```

### 优势

**1. 完全从源码编译**
- ✅ **gosu**: 从 GitHub 源码编译，非预编译二进制
- ✅ **envsubst**: 从 GitHub 源码编译
- ✅ **透明**: 完全可控，无黑盒二进制
- ✅ **安全**: 无需 GPG 密钥管理

**2. 静态链接**
```dockerfile
ENV CGO_ENABLED=0
```
- ✅ 无 libc 依赖
- ✅ 更小的体积
- ✅ 更好的兼容性
- ✅ 真正的 portable

**3. 自动架构检测**
```dockerfile
GOARCH=$(go env GOARCH) go build ...
```
- ✅ 自动检测当前架构
- ✅ 支持 amd64, arm64, i386 等
- ✅ 无需手动指定

**4. 极致优化**
- ❌ **传统方式**: 下载预编译二进制 ~2MB + GPG 验证
- ✅ **源码编译**: 静态链接 ~1.5MB + 零依赖
- 📉 **体积减少**: ~25%

**5. 更快的部署**
- 更小的镜像体积
- 更快的拉取速度
- 更少的存储空间

**6. 清晰的职责分离**
- Stage 1: Go 编译环境
- Stage 2: C 编译环境
- Stage 3: 运行环境
- 每阶段职责明确

---

## 🚀 快速开始

### 基本用法

```bash
docker run -d \
  --name myapp \
  -u root \
  tekintian/alpine:3.20-gosu \
  gosu nobody /bin/sh -c 'echo "Running as $(whoami)"'
```

---

### 在 Dockerfile 中使用

```dockerfile
FROM tekintian/alpine:3.20-gosu

# 创建应用用户
RUN addgroup -S appgroup && \
    adduser -S appuser -G appgroup

# 复制应用
COPY myapp /usr/local/bin/myapp
RUN chown appuser:appgroup /usr/local/bin/myapp

# 使用 gosu 切换到非 root 用户并运行
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["gosu", "appuser:appgroup", "myapp"]
```

---

## 💡 使用场景

### 场景 1: Node.js 应用

```dockerfile
FROM tekintian/alpine:3.20-gosu

RUN apk add --no-cache nodejs npm && \
    addgroup -S nodeapp && \
    adduser -S nodeuser -G nodeapp

WORKDIR /app
COPY package*.json ./
RUN npm install --production && \
    chown -R nodeuser:nodeapp /app

COPY . .

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["gosu", "nodeuser:nodeapp", "node", "server.js"]
```

---

### 场景 2: Python 应用

```dockerfile
FROM tekintian/alpine:3.20-gosu

RUN apk add --no-cache python3 py3-pip && \
    addgroup -S pyapp && \
    adduser -S pyuser -G pyapp

WORKDIR /app
COPY requirements.txt .
RUN pip3 install --no-cache-dir -r requirements.txt && \
    chown -R pyuser:pyapp /app

COPY . .

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["gosu", "pyuser:pyapp", "python3", "app.py"]
```

---

### 场景 3: Java 应用

```dockerfile
FROM tekintian/alpine-openjdk:3.20-openjdk17-jre-headless

# Tini 和 gosu 已包含在基础镜像中
RUN addgroup -S javaapp && \
    adduser -S javauser -G javaapp

WORKDIR /app
COPY myapp.jar .
RUN chown javauser:javaapp myapp.jar

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["gosu", "javauser:javaapp", "java", "-jar", "myapp.jar"]
```

---

### 场景 4: 数据库应用（PostgreSQL）

```dockerfile
FROM tekintian/alpine:3.20-gosu

RUN apk add --no-cache postgresql && \
    addgroup -S postgres && \
    adduser -S postgres -G postgres -h /var/lib/postgresql

USER postgres
RUN initdb -D /var/lib/postgresql/data

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["gosu", "postgres", "postgres", "-D", "/var/lib/postgresql/data"]
```

---

### 场景 5: 使用 envsubst 生成配置

```dockerfile
FROM tekintian/alpine:3.20-gosu

COPY nginx.conf.template /etc/nginx/nginx.conf.template
COPY start.sh /start.sh
RUN chmod +x /start.sh

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["/start.sh"]
```

**start.sh**:
```bash
#!/bin/sh
# 使用 envsubst 替换环境变量
envsubst < /etc/nginx/nginx.conf.template > /etc/nginx/nginx.conf

# 启动 Nginx
exec gosu nginx nginx -g "daemon off;"
```

---

## 🔧 环境变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `TZ` | `PRC` | 时区设置 |
| `LANG` | `C.UTF-8` | 语言环境 |
| `LANGUAGE` | `C.UTF-8` | 语言环境 |
| `LC_ALL` | `C.UTF-8` | 语言环境 |

---

## 🛠️ 工具说明

### Gosu

**作用**: 以指定用户执行命令，正确处理信号和 TTY。

**使用**:
```bash
# 语法
gosu user:group command [args...]
gosu user command [args...]

# 示例
gosu nobody whoami
gosu appuser:appgroup /usr/bin/myapp
gosu postgres postgres -D /var/lib/postgresql/data
```

**特点**:
- ✅ GPG 签名验证
- ✅ 正确的信号转发
- ✅ TTY 支持
- ✅ 广泛的架构支持

---

### Tini

**作用**: PID 1 管理器，正确处理信号转发和僵尸进程清理。

**使用**:
```bash
# 作为 ENTRYPOINT
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["your-app"]

# 或直接运行
/sbin/tini -- your-app
```

---

### Envsubst

**作用**: 替换文件中的环境变量占位符。

**使用**:
```bash
# 模板文件 config.template
server {
    listen ${PORT};
    server_name ${SERVER_NAME};
}

# 替换变量
export PORT=8080
export SERVER_NAME=example.com
envsubst < config.template > config.conf
```

---

## 🧪 测试与验证

### 1. 验证工具可用性

```bash
docker run --rm tekintian/alpine:3.20-gosu sh -c '
  echo "Gosu: $(which gosu)"
  echo "Tini: $(which tini)"
  echo "Envsubst: $(which envsubst)"
'
```

---

### 2. 测试 gosu 版本

```bash
docker run --rm tekintian/alpine:3.20-gosu gosu --version
```

**预期输出**:
```
gosu version: 1.17
```

---

### 3. 测试用户切换

```bash
docker run --rm tekintian/alpine:3.20-gosu sh -c '
  echo "Current user: $(whoami)"
  gosu nobody whoami
  gosu root whoami
'
```

**预期输出**:
```
Current user: root
nobody
root
```

---

### 4. 测试信号处理

```bash
# 启动容器
docker run -d --name test-gosu tekintian/alpine:3.20-gosu sleep 3600

# 发送 SIGTERM
docker stop test-gosu

# 检查停止时间（应该很快）
docker inspect test-gosu | grep FinishedAt
```

---

## 📊 镜像标签

```bash
tekintian/alpine:3.20-gosu
tekintian/alpine:3.19-gosu
tekintian/alpine:latest-gosu
```

---

## 🏗️ 构建镜像

### 基本构建

```bash
cd gosu
./build.sh
```

### 指定版本

```bash
# 指定 Alpine 版本
./build.sh 3.19

# 指定 Alpine 和 Gosu 版本
./build.sh 3.20 1.16
```

---

## 🔍 最佳实践

### 1. 始终使用 Tini

```dockerfile
# ✅ 推荐
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["gosu", "appuser", "app"]

# ❌ 不推荐
CMD ["gosu", "appuser", "app"]
```

---

### 2. 使用非 root 用户

```dockerfile
# ✅ 推荐
RUN adduser -S appuser
CMD ["gosu", "appuser", "app"]

# ❌ 不推荐
CMD ["app"]  # 以 root 运行
```

---

### 3. 结合使用 Tini + Gosu

```dockerfile
FROM tekintian/alpine:3.20-gosu

RUN addgroup -S appgroup && \
    adduser -S appuser -G appgroup

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["gosu", "appuser:appgroup", "your-app"]
```

---

### 4. 验证 gosu 签名

构建时自动验证 gosu 的 GPG 签名，确保二进制文件未被篡改。

---

## ⚠️ 注意事项

### 1. Gosu 需要 root 权限

gosu 必须以 root 身份调用：

```dockerfile
# ✅ 正确
USER root
CMD ["gosu", "appuser", "app"]

# ❌ 错误
USER appuser
CMD ["gosu", "appuser", "app"]  # 权限不足
```

---

### 2. Tini 必须是 PID 1

确保 tini 是容器的第一个进程：

```dockerfile
# ✅ 正确
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["gosu", "appuser", "app"]

# ❌ 错误
CMD ["/sbin/tini", "--", "gosu", "appuser", "app"]
```

---

### 3. 时区配置

默认使用 PRC（中国时区），如需其他时区：

```bash
docker run -e TZ=America/New_York tekintian/alpine:3.20-gosu
```

---

## 📚 相关资源

- [Gosu GitHub](https://github.com/tianon/gosu)
- [Tini GitHub](https://github.com/krallin/tini)
- [Docker 最佳实践](https://docs.docker.com/develop/develop-images/dockerfile_best-practices/)

---

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

---

## 📄 许可证

MIT License
