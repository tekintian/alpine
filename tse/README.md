# Alpine TSE (Tini + Su-exec)

## 📋 说明

轻量级基础镜像，集成 **tini**（PID 1 管理器）和 **su-exec**（权限切换工具）。

### 特性

- ✅ **Tini**: 正确的 PID 1 信号处理，避免僵尸进程
- ✅ **Su-exec**: 安全的用户权限切换（比 gosu 更轻量）
- ✅ **Envsubst**: 环境变量替换工具
- ✅ **PRC 时区**: 默认中国时区配置
- ✅ **UTF-8**: 完整的 UTF-8 语言环境
- ✅ **轻量级**: 基于 Alpine，最小化镜像体积
- ✅ **多架构**: 支持 amd64、arm64 等

---

## 🎯 为什么需要 TSE？

### 问题 1: PID 1 信号处理

在 Docker 容器中，如果你的应用作为 PID 1 运行，它可能无法正确处理信号（如 SIGTERM），导致：
- ❌ 容器停止缓慢（等待超时）
- ❌ 资源泄漏
- ❌ 数据丢失

**解决方案**: 使用 tini 作为 PID 1，正确转发信号。

---

### 问题 2: 以 root 运行不安全

默认情况下，Docker 容器以 root 用户运行，存在安全风险。

**解决方案**: 使用 su-exec 切换到非特权用户。

---

## 🚀 快速开始

### 基本用法

```bash
docker run -d \
  --name myapp \
  tekintian/alpine:3.20-tse
```

---

### 以非 root 用户运行

```bash
docker run -d \
  --name myapp \
  -u nobody \
  tekintian/alpine:3.20-tse \
  su-exec nobody /bin/sh -c 'echo "Running as $(whoami)"'
```

---

### 在 Dockerfile 中使用

```dockerfile
FROM tekintian/alpine:3.20-tse

# 创建应用用户
RUN addgroup -S appgroup && \
    adduser -S appuser -G appgroup

# 复制应用
COPY myapp /usr/local/bin/myapp
RUN chown appuser:appgroup /usr/local/bin/myapp

# 切换到非 root 用户并运行
USER appuser
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["myapp"]
```

---

## 💡 使用场景

### 场景 1: Node.js 应用

```dockerfile
FROM tekintian/alpine:3.20-tse

RUN apk add --no-cache nodejs npm && \
    addgroup -S nodeapp && \
    adduser -S nodeuser -G nodeapp

WORKDIR /app
COPY package*.json ./
RUN npm install --production && \
    chown -R nodeuser:nodeapp /app

COPY . .
USER nodeuser

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["node", "server.js"]
```

---

### 场景 2: Python 应用

```dockerfile
FROM tekintian/alpine:3.20-tse

RUN apk add --no-cache python3 py3-pip && \
    addgroup -S pyapp && \
    adduser -S pyuser -G pyapp

WORKDIR /app
COPY requirements.txt .
RUN pip3 install --no-cache-dir -r requirements.txt && \
    chown -R pyuser:pyapp /app

COPY . .
USER pyuser

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["python3", "app.py"]
```

---

### 场景 3: Java 应用（配合 OpenJDK）

```dockerfile
FROM tekintian/alpine-openjdk:3.20-openjdk17-jre-headless

# Tini 和 su-exec 已包含在基础镜像中
RUN addgroup -S javaapp && \
    adduser -S javauser -G javaapp

WORKDIR /app
COPY myapp.jar .
RUN chown javauser:javaapp myapp.jar

USER javauser

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["java", "-jar", "myapp.jar"]
```

---

### 场景 4: 使用 envsubst 生成配置

```dockerfile
FROM tekintian/alpine:3.20-tse

COPY nginx.conf.template /etc/nginx/nginx.conf.template
COPY start.sh /start.sh
RUN chmod +x /start.sh

CMD ["/start.sh"]
```

**start.sh**:
```bash
#!/bin/sh
# 使用 envsubst 替换环境变量
envsubst < /etc/nginx/nginx.conf.template > /etc/nginx/nginx.conf

# 启动 Nginx
exec nginx -g "daemon off;"
```

**docker-compose.yml**:
```yaml
version: '3'
services:
  nginx:
    image: tekintian/alpine:3.20-tse
    environment:
      - SERVER_NAME=example.com
      - PORT=8080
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

**验证**:
```bash
docker run --rm tekintian/alpine:3.20-tse tini --version
```

---

### Su-exec

**作用**: 以指定用户执行命令（比 gosu 更轻量，无依赖）。

**使用**:
```bash
# 语法
su-exec user:group command [args...]

# 示例
su-exec nobody echo "Running as $(whoami)"
su-exec appuser:appgroup /usr/bin/myapp
```

**对比 gosu**:
| 特性 | su-exec | gosu |
|------|---------|------|
| **大小** | ~10KB | ~2MB |
| **依赖** | 无 | libc |
| **功能** | 基础 | 完整 |
| **性能** | 更快 | 稍慢 |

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
docker run --rm tekintian/alpine:3.20-tse sh -c '
  echo "Tini: $(which tini)"
  echo "Su-exec: $(which su-exec)"
  echo "Envsubst: $(which envsubst)"
'
```

---

### 2. 测试信号处理

```bash
# 启动容器
docker run -d --name test-tini tekintian/alpine:3.20-tse sleep 3600

# 发送 SIGTERM
docker stop test-tini

# 检查停止时间（应该很快）
docker inspect test-tini | grep FinishedAt
```

---

### 3. 测试用户切换

```bash
docker run --rm tekintian/alpine:3.20-tse sh -c '
  echo "Current user: $(whoami)"
  su-exec nobody whoami
'
```

**预期输出**:
```
Current user: root
nobody
```

---

## 📊 镜像标签

```bash
tekintian/alpine:3.20-tse
tekintian/alpine:3.19-tse
tekintian/alpine:latest-tse
```

---

## 🏗️ 构建镜像

```bash
cd tse
./build.sh 3.20
```

---

## 🔍 最佳实践

### 1. 始终使用 Tini

```dockerfile
# ✅ 推荐
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["your-app"]

# ❌ 不推荐
CMD ["your-app"]
```

---

### 2. 使用非 root 用户

```dockerfile
# ✅ 推荐
RUN adduser -S appuser
USER appuser
CMD ["your-app"]

# ❌ 不推荐
CMD ["your-app"]  # 以 root 运行
```

---

### 3. 结合使用 Tini + Su-exec

```dockerfile
FROM tekintian/alpine-tse:3.20

RUN addgroup -S appgroup && \
    adduser -S appuser -G appgroup

USER root
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["su-exec", "appuser:appgroup", "your-app"]
```

---

### 4. 使用 envsubst 管理配置

```bash
# 配置文件模板
cat > config.yml.template << EOF
database:
  host: ${DB_HOST}
  port: ${DB_PORT}
  name: ${DB_NAME}
EOF

# 生成实际配置
envsubst < config.yml.template > config.yml
```

---

## ⚠️ 注意事项

### 1. Tini 必须是 PID 1

确保 tini 是容器的第一个进程：

```dockerfile
# ✅ 正确
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["app"]

# ❌ 错误
CMD ["/sbin/tini", "--", "app"]
```

---

### 2. Su-exec 需要 root 权限

su-exec 必须以 root 身份调用：

```dockerfile
# ✅ 正确
USER root
CMD ["su-exec", "appuser", "app"]

# ❌ 错误
USER appuser
CMD ["su-exec", "appuser", "app"]  # 权限不足
```

---

### 3. 时区配置

默认使用 PRC（中国时区），如需其他时区：

```bash
docker run -e TZ=America/New_York tekintian/alpine:3.20-tse
```

---

## 📚 相关资源

- [Tini GitHub](https://github.com/krallin/tini)
- [Su-exec GitHub](https://github.com/ncopa/su-exec)
- [Docker 最佳实践](https://docs.docker.com/develop/develop-images/dockerfile_best-practices/)

---

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

---

## 📄 许可证

MIT License
