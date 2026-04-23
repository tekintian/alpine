# Docker 镜像优化 - 快速参考卡

> 30 秒速查指南 | 完整文档见 [DOCKER_IMAGE_OPTIMIZATION_BEST_PRACTICES.md](DOCKER_IMAGE_OPTIMIZATION_BEST_PRACTICES.md)

---

## 🎯 Top 5 优化技巧（80/20 法则）

### 1️⃣ 选择最小基础镜像（节省 50-90%）

```dockerfile
# ✅ 推荐
FROM alpine:3.20              # ~5-8MB
FROM scratch                   # 0MB (静态二进制)
FROM gcr.io/distroless/java17  # ~30MB

# ❌ 避免
FROM ubuntu:22.04             # ~78MB
FROM centos:7                 # ~200MB
```

---

### 2️⃣ 使用多阶段构建（节省 30-70%）

```dockerfile
# Stage 1: 编译
FROM golang:1.21-alpine AS builder
WORKDIR /app
COPY . .
RUN go build -o server

# Stage 2: 运行
FROM alpine:3.20
COPY --from=builder /app/server /usr/bin/server
CMD ["/usr/bin/server"]
```

---

### 3️⃣ 清理构建依赖和缓存（节省 20-50%）

```dockerfile
# Alpine
RUN apk add --no-cache --virtual .build-deps gcc make && \
    compile something && \
    apk del .build-deps && \
    rm -rf /var/cache/apk/*

# Debian/Ubuntu
RUN apt-get update && \
    apt-get install -y --no-install-recommends curl && \
    rm -rf /var/lib/apt/lists/*

# Python
RUN pip install --no-cache-dir -r requirements.txt && \
    find /usr/local -name __pycache__ -exec rm -rf {} +
```

---

### 4️⃣ 合并 RUN 指令（节省 5-10%）

```dockerfile
# ❌ 不好
RUN apt-get update
RUN apt-get install -y curl
RUN rm -rf /var/lib/apt/lists/*

# ✅ 好
RUN apt-get update && \
    apt-get install -y curl && \
    rm -rf /var/lib/apt/lists/*
```

---

### 5️⃣ 创建 .dockerignore

```gitignore
.git
node_modules
*.md
.DS_Store
.env
Dockerfile
```

---

## 📊 常见语言优化模板

### Go

```dockerfile
FROM golang:1.21-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-w -s" -o server

FROM scratch
COPY --from=builder /app/server /server
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
ENTRYPOINT ["/server"]
```

**效果**: 850MB → 12MB (98.6% ↓)

---

### Node.js

```dockerfile
FROM node:18-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production
COPY . .
RUN npm run build

FROM node:18-alpine
WORKDIR /app
COPY --from=builder /app/package*.json ./
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/dist ./dist
USER node
CMD ["node", "dist/index.js"]
```

**效果**: 950MB → 120MB (87.4% ↓)

---

### Python

```dockerfile
FROM python:3.11-alpine AS builder
WORKDIR /app
COPY requirements.txt .
RUN pip install --prefix=/install -r requirements.txt

FROM python:3.11-alpine
WORKDIR /app
COPY --from=builder /install /usr/local
COPY . .
RUN find /usr/local -name __pycache__ -exec rm -rf {} +
USER nobody
CMD ["python", "app.py"]
```

**效果**: 1.2GB → 180MB (85% ↓)

---

### Java

```dockerfile
FROM maven:3.9-eclipse-temurin-17-alpine AS builder
WORKDIR /app
COPY pom.xml .
RUN mvn dependency:go-offline
COPY src ./src
RUN mvn package -DskipTests

FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
COPY --from=builder /app/target/*.jar app.jar
USER nobody
ENTRYPOINT ["java", "-jar", "app.jar"]
```

**效果**: 650MB → 120MB (81.5% ↓)

---

## ⚡ 快速命令

### 分析镜像

```bash
# 查看层信息
docker history myimage --human

# 使用 dive 分析
dive myimage:latest

# 查看大小
docker images | grep myimage
```

### 安全扫描

```bash
# 使用 trivy
trivy image myimage:latest
trivy image --severity HIGH,CRITICAL myimage:latest
```

### 构建优化

```bash
# 启用 BuildKit
export DOCKER_BUILDKIT=1

# 使用 buildx
docker buildx build -t myimage .

# 无缓存构建
docker build --no-cache -t myimage .
```

---

## 🚫 常见陷阱

| 陷阱 | 后果 | 解决 |
|------|------|------|
| 忘记清理构建依赖 | +50-100MB | `apk del .build-deps` |
| 未清理包缓存 | +5-20MB | `rm -rf /var/cache/*` |
| COPY 大型源码包 | +10-100MB | 容器内下载或多阶段 |
| 使用 root 用户 | 安全风险 | `USER nobody` |
| 忽略 .dockerignore | 构建慢 | 创建 .dockerignore |

---

## 📈 优化检查清单

### 必须做 ✅
- [ ] 使用 Alpine 或更小的基础镜像
- [ ] 使用多阶段构建
- [ ] 清理构建依赖
- [ ] 清理包管理器缓存
- [ ] 删除临时文件

### 应该做 👍
- [ ] 创建 .dockerignore
- [ ] 合并 RUN 指令
- [ ] 使用非 root 用户
- [ ] 按变化频率排序 COPY
- [ ] 删除文档和手册

### 可以做 💡
- [ ] 压缩二进制文件
- [ ] 使用 distroless 镜像
- [ ] 启用 BuildKit 缓存
- [ ] Squash 镜像（实验性）
- [ ] 自动化安全检查

---

## 🔗 快速链接

- 📖 [完整最佳实践文档](DOCKER_IMAGE_OPTIMIZATION_BEST_PRACTICES.md)
- 🔧 [dive - 镜像分析工具](https://github.com/wagoodman/dive)
- 🛡️ [trivy - 安全扫描](https://github.com/aquasecurity/trivy)
- 📦 [Alpine Linux](https://hub.docker.com/_/alpine)
- 🎯 [Distroless Images](https://github.com/GoogleContainerTools/distroless)

---

**提示**: 将此文件加入书签，构建 Docker 镜像时随时查阅！

**最后更新**: 2024-12-23
