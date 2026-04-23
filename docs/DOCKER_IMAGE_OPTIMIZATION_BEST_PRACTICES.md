# Docker 镜像大小优化 - 终极最佳实践指南

> **版本**: 1.0.0  
> **最后更新**: 2024-12-23  
> **适用对象**: Docker 开发者、DevOps 工程师、系统架构师

---

## 📋 目录

- [核心原则](#核心原则)
- [基础镜像选择](#1-基础镜像选择)
- [多阶段构建](#2-多阶段构建)
- [层优化策略](#3-层优化策略)
- [文件管理](#4-文件管理)
- [包管理优化](#5-包管理优化)
- [缓存优化](#6-缓存优化)
- [高级技巧](#7-高级技巧)
- [反模式与陷阱](#8-反模式与陷阱)
- [工具与监控](#9-工具与监控)
- [实战案例](#10-实战案例)
- [检查清单](#检查清单)

---

## 🎯 核心原则

### 黄金法则

1. **最小化**: 只包含运行时必需的文件
2. **分层优化**: 合理利用 Docker 层缓存机制
3. **清理彻底**: 删除所有临时文件和构建依赖
4. **选择合适**: 根据场景选择最优方案，没有银弹

### 优化优先级

```
优先级 1: 选择最小的基础镜像          (节省 50-90%)
优先级 2: 使用多阶段构建              (节省 30-70%)
优先级 3: 清理构建依赖和临时文件      (节省 20-50%)
优先级 4: 优化层结构和缓存            (节省 5-10%)
优先级 5: 压缩和去重                  (节省 1-5%)
```

---

## 1. 基础镜像选择

### 镜像大小对比

| 基础镜像 | 大小 | 适用场景 | 推荐度 |
|---------|------|---------|--------|
| **scratch** | 0MB | 静态编译二进制 (Go, Rust) | ⭐⭐⭐⭐⭐ |
| **alpine** | ~5-8MB | 通用应用，需要 shell | ⭐⭐⭐⭐⭐ |
| **distroless** | ~2-30MB | Java, Python, Node.js | ⭐⭐⭐⭐ |
| **debian-slim** | ~30-50MB | 需要 glibc 的应用 | ⭐⭐⭐ |
| **ubuntu** | ~70-80MB | 需要完整 Ubuntu 环境 | ⭐⭐ |
| **centos** | ~200MB+ | 遗留系统兼容 | ⭐ |

### 选择策略

```dockerfile
# ✅ 推荐：Alpine（轻量且功能完整）
FROM alpine:3.20

# ✅ 推荐：Distroless（极致安全）
FROM gcr.io/distroless/java17-debian11

# ✅ 推荐：Scratch（静态二进制）
FROM scratch
COPY myapp /myapp
CMD ["/myapp"]

# ❌ 避免：完整发行版（除非必要）
FROM ubuntu:22.04
FROM centos:7
```

### Alpine vs Distroless

| 特性 | Alpine | Distroless |
|------|--------|------------|
| 大小 | ~5-8MB | ~2-30MB |
| Shell | ✅ 有 | ❌ 无 |
| 包管理器 | ✅ apk | ❌ 无 |
| 安全性 | 高 | 极高 |
| 调试难度 | 低 | 高 |
| 适用语言 | 所有 | Java/Python/Node/Go |

---

## 2. 多阶段构建

### 为什么需要多阶段构建？

**问题**: 编译工具和源码会永久占用空间

```dockerfile
# ❌ 单阶段构建（浪费空间）
FROM golang:1.21
WORKDIR /app
COPY . .
RUN go build -o myapp
# 镜像包含: Go 编译器 + 源码 + 依赖 (~800MB)
```

```dockerfile
# ✅ 多阶段构建（最小化）
FROM golang:1.21 AS builder
WORKDIR /app
COPY . .
RUN go build -o myapp

FROM alpine:3.20
COPY --from=builder /app/myapp /usr/bin/myapp
# 镜像只包含: 编译好的二进制 (~10MB)
```

**节省**: ~790MB (98%)

### 多阶段构建模板

#### Go 应用

```dockerfile
# Stage 1: 编译
FROM golang:1.21-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-w -s" -o /app/server

# Stage 2: 运行
FROM scratch
COPY --from=builder /app/server /server
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
EXPOSE 8080
ENTRYPOINT ["/server"]
```

#### Node.js 应用

```dockerfile
# Stage 1: 构建
FROM node:18-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production
COPY . .
RUN npm run build

# Stage 2: 运行
FROM node:18-alpine
WORKDIR /app
COPY --from=builder /app/package*.json ./
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/dist ./dist
USER node
EXPOSE 3000
CMD ["node", "dist/index.js"]
```

#### Python 应用

```dockerfile
# Stage 1: 构建
FROM python:3.11-alpine AS builder
WORKDIR /app
COPY requirements.txt .
RUN pip install --prefix=/install -r requirements.txt

# Stage 2: 运行
FROM python:3.11-alpine
WORKDIR /app
COPY --from=builder /install /usr/local
COPY . .
USER nobody
EXPOSE 8000
CMD ["python", "app.py"]
```

#### Java 应用

```dockerfile
# Stage 1: 编译
FROM maven:3.9-eclipse-temurin-17-alpine AS builder
WORKDIR /app
COPY pom.xml .
RUN mvn dependency:go-offline
COPY src ./src
RUN mvn package -DskipTests

# Stage 2: 运行
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
COPY --from=builder /app/target/*.jar app.jar
USER nobody
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
```

### 关键技巧

#### 1. 按变化频率排序 COPY

```dockerfile
# ✅ 好：不常变化的文件先 COPY
COPY package.json yarn.lock ./
RUN yarn install

COPY src/ ./src
RUN yarn build

# ❌ 差：每次代码变化都重新安装依赖
COPY . .
RUN yarn install && yarn build
```

#### 2. 利用 .dockerignore

```gitignore
# .dockerignore
node_modules
npm-debug.log
.git
.gitignore
README.md
.dockerignore
Dockerfile
*.md
.env
.vscode
.idea
__pycache__
*.pyc
.DS_Store
```

**效果**: 减少构建上下文大小，加快 `docker build`

---

## 3. 层优化策略

### RUN 指令合并

```dockerfile
# ❌ 不好：多层，每层都有元数据开销
RUN apt-get update
RUN apt-get install -y curl
RUN apt-get install -y wget
RUN rm -rf /var/lib/apt/lists/*

# ✅ 好：单层，一次性清理
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        curl \
        wget && \
    rm -rf /var/lib/apt/lists/*
```

### COPY 策略

#### 单次 vs 多次 COPY

```dockerfile
# 镜像大小：几乎相同
# 缓存效率：多次 COPY 更好

# ✅ 推荐：按逻辑分组多次 COPY
COPY --from=builder /usr/bin/app /usr/bin/app     # 二进制
COPY --from=builder /usr/lib/*.so /usr/lib/       # 库文件
COPY --from=builder /etc/config/* /etc/           # 配置

# 优势：
# - 细粒度缓存（修改配置不影响二进制层）
# - 清晰易读
# - 易于维护
```

#### COPY 大型源码包

```dockerfile
# ❌ 不要 COPY 大型源码包
COPY Python-3.11.tar.xz /tmp/
RUN tar -xzf /tmp/Python-3.11.tar.xz && \
    make && make install && \
    rm -rf /tmp/Python-*
# 问题：源码包作为独立层，永久占用 30MB

# ✅ 容器内下载
RUN wget https://python.org/Python-3.11.tar.xz && \
    tar -xzf Python-3.11.tar.xz && \
    make && make install && \
    rm -rf Python-* /tmp/*

# ✅✅ 最佳：多阶段构建
FROM alpine AS builder
RUN wget Python.tar.xz && make && make install

FROM alpine
COPY --from=builder /usr/local/bin/python3 /usr/bin/python3
```

**规则**:
- 小文件 (<10MB): 可以 COPY
- 大源码包 (>10MB): 不要 COPY，用容器内下载或多阶段
- 已编译二进制: 总是 COPY

---

## 4. 文件管理

### 选择性复制时区数据

```dockerfile
# ❌ 不好：包含所有时区 (~3MB)
RUN apk add --no-cache tzdata

# ✅ 好：只复制需要的时区 (~0.5MB)
RUN apk add --no-cache tzdata && \
    cp /usr/share/zoneinfo/Asia/Shanghai /etc/localtime && \
    echo "Asia/Shanghai" > /etc/timezone && \
    apk del tzdata

# ✅✅ 最佳：多阶段选择性复制
FROM alpine AS tzdata
RUN apk add --no-cache tzdata && \
    mkdir -p /opt/tz && \
    cp /usr/share/zoneinfo/Asia/Shanghai /opt/tz/ && \
    cp /usr/share/zoneinfo/UTC /opt/tz/

FROM alpine
COPY --from=tzdata /opt/tz /usr/share/zoneinfo
RUN ln -sf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime && \
    echo "Asia/Shanghai" > /etc/timezone
```

### 清理不必要文件

```dockerfile
RUN apk add --no-cache gcc make && \
    compile something && \
    apk del gcc make && \
    rm -rf /var/cache/apk/* \
           /tmp/* \
           /usr/share/man \
           /usr/share/doc \
           /usr/share/info \
           ~/.cache
```

### 权限优化

```dockerfile
# 创建非 root 用户
RUN addgroup -S appgroup && adduser -S appuser -G appgroup
USER appuser

# 设置合适的文件权限
COPY --chown=appuser:appgroup app/ /app/
```

---

## 5. 包管理优化

### Alpine (apk)

```dockerfile
# ✅ 推荐做法
RUN apk add --no-cache \
        curl \
        wget \
    && rm -rf /var/cache/apk/*

# 使用虚拟包管理构建依赖
RUN apk add --no-cache --virtual .build-deps \
        gcc \
        make \
        libc-dev \
    && compile something \
    && apk del .build-deps \
    && rm -rf /var/cache/apk/*
```

**关键点**:
- `--no-cache`: 不缓存 APK 索引
- `--virtual`: 标记构建依赖，方便删除
- `rm -rf /var/cache/apk/*`: 清理缓存

### Debian/Ubuntu (apt)

```dockerfile
# ✅ 推荐做法
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        curl \
        wget && \
    rm -rf /var/lib/apt/lists/* \
           /tmp/* \
           /var/tmp/*

# --no-install-recommends: 不安装推荐包（节省 30-50%）
```

### Python (pip)

```dockerfile
# ✅ 推荐做法
RUN pip install --no-cache-dir \
                --no-compile \
                -r requirements.txt \
    && find /usr/local -type d -name __pycache__ -exec rm -rf {} + \
    && find /usr/local -type f -name *.pyc -delete
```

**关键点**:
- `--no-cache-dir`: 不缓存下载的包
- `--no-compile`: 不编译 .pyc 文件
- 删除 `__pycache__` 和 `.pyc`

### Node.js (npm/yarn)

```dockerfile
# npm
RUN npm ci --only=production && \
    npm cache clean --force

# yarn
RUN yarn install --production --frozen-lockfile && \
    yarn cache clean
```

**关键点**:
- `--only=production`: 只安装生产依赖
- `--frozen-lockfile`: 确保确定性构建
- 清理缓存

---

## 6. 缓存优化

### Docker BuildKit

```bash
# 启用 BuildKit
export DOCKER_BUILDKIT=1

# 或使用 docker buildx
docker buildx build -t myimage .
```

**优势**:
- 并行构建
- 更好的缓存
- 支持 `--mount=type=cache`

### 挂载缓存（BuildKit）

```dockerfile
# syntax=docker/dockerfile:1.4

FROM golang:1.21-alpine AS builder
WORKDIR /app

# 缓存 Go 模块
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    go mod download

COPY . .
RUN --mount=type=cache,target=/root/.cache/go-build \
    go build -o /app/server
```

**效果**: 第二次构建速度提升 5-10 倍

### 层缓存优化

```dockerfile
# ✅ 好：充分利用缓存
COPY package.json yarn.lock ./
RUN yarn install

COPY src/ ./src
RUN yarn build

# 如果只修改 src/，yarn install 层会复用缓存

# ❌ 差：缓存经常失效
COPY . .
RUN yarn install && yarn build
```

---

## 7. 高级技巧

### 使用 .dockerignore

```gitignore
# .dockerignore
.git
node_modules
npm-debug.log
*.md
.DS_Store
.env
.dockerignore
Dockerfile
tests/
docs/
```

**效果**: 
- 减少构建上下文大小
- 加快 `docker build` 启动
- 避免敏感文件泄露

### 压缩二进制文件

```dockerfile
# Go
RUN CGO_ENABLED=0 GOOS=linux go build \
    -ldflags="-w -s" \
    -o /app/server

# -w: 去掉 DWARF 调试信息
# -s: 去掉符号表
# 效果：减小 20-30%
```

### 使用 distroless 镜像

```dockerfile
# Java
FROM gcr.io/distroless/java17-debian11

# Node.js
FROM gcr.io/distroless/nodejs18-debian11

# Python
FROM gcr.io/distroless/python3-debian11
```

**优势**:
- 极小镜像（~2-30MB）
- 无 shell，更安全
- 只包含运行时必需文件

### Squash 镜像（实验性）

```bash
# 启用 squash
docker build --squash -t myimage .
```

**效果**: 将所有层合并为一层，删除的文件真正被移除

**注意**: 实验性功能，生产环境慎用

---

## 8. 反模式与陷阱

### ❌ 陷阱 1: 忘记清理构建依赖

```dockerfile
# ❌ 错误
RUN apk add gcc make && \
    compile something
# gcc 和 make 永久留在镜像中 (+50MB)

# ✅ 正确
RUN apk add --no-cache --virtual .build-deps gcc make && \
    compile something && \
    apk del .build-deps
```

### ❌ 陷阱 2: 未清理包管理器缓存

```dockerfile
# ❌ 错误
RUN apt-get update && apt-get install -y curl
# /var/lib/apt/lists/* 永久存在 (+几MB)

# ✅ 正确
RUN apt-get update && \
    apt-get install -y curl && \
    rm -rf /var/lib/apt/lists/*
```

### ❌ 陷阱 3: COPY 大型源码包

```dockerfile
# ❌ 错误
COPY Python-3.11.tar.xz /tmp/
RUN make install && rm /tmp/Python-3.11.tar.xz
# 源码包作为独立层，永久占用 30MB

# ✅ 正确
RUN wget Python.tar.xz && make install && rm Python.tar.xz
```

### ❌ 陷阱 4: 使用 root 用户

```dockerfile
# ❌ 不安全
FROM alpine
COPY app /app
CMD ["/app"]

# ✅ 安全
FROM alpine
RUN adduser -S appuser
USER appuser
COPY --chown=appuser app /app
CMD ["/app"]
```

### ❌ 陷阱 5: 忽略 .dockerignore

```bash
# 没有 .dockerignore
# node_modules (100MB+) 被发送到 Docker Daemon
# 构建慢，镜像大

# 添加 .dockerignore
echo "node_modules" >> .dockerignore
```

---

## 9. 工具与监控

### 镜像分析工具

#### dive

```bash
# 安装
brew install dive

# 分析镜像
dive myimage:latest

# CI 集成
dive myimage --ci
```

**功能**:
- 查看每层内容
- 发现浪费的空间
- 可视化分析

#### docker-slim

```bash
# 自动优化镜像
docker-slim build myimage:latest

# 效果：通常可以减少 30-90% 的大小
```

#### trivy (安全扫描)

```bash
# 扫描漏洞
trivy image myimage:latest

# 只扫描高危漏洞
trivy image --severity HIGH,CRITICAL myimage:latest
```

### 监控脚本

```bash
#!/bin/bash
# check-image-size.sh

IMAGE=$1
THRESHOLD_MB=${2:-100}

SIZE=$(docker images $IMAGE --format "{{.Size}}" | sed 's/MB//')

if (( $(echo "$SIZE > $THRESHOLD_MB" | bc -l) )); then
    echo "⚠️  Warning: Image $IMAGE is ${SIZE}MB (threshold: ${THRESHOLD_MB}MB)"
    exit 1
else
    echo "✅ OK: Image $IMAGE is ${SIZE}MB"
    exit 0
fi
```

**CI 集成**:
```yaml
# .gitlab-ci.yml
check-image-size:
  script:
    - docker build -t myimage .
    - ./check-image-size.sh myimage 100
```

---

## 10. 实战案例

### 案例 1: Go Web 服务

**优化前**: 850MB  
**优化后**: 12MB  
**节省**: 98.6%

```dockerfile
# Before
FROM golang:1.21
WORKDIR /app
COPY . .
RUN go build -o server
EXPOSE 8080
CMD ["./server"]

# After
FROM golang:1.21-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build \
    -ldflags="-w -s" \
    -o /app/server

FROM scratch
COPY --from=builder /app/server /server
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
EXPOSE 8080
ENTRYPOINT ["/server"]
```

### 案例 2: Node.js API

**优化前**: 950MB  
**优化后**: 120MB  
**节省**: 87.4%

```dockerfile
# Before
FROM node:18
WORKDIR /app
COPY . .
RUN npm install
EXPOSE 3000
CMD ["node", "index.js"]

# After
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
EXPOSE 3000
CMD ["node", "dist/index.js"]
```

### 案例 3: Python Data Service

**优化前**: 1.2GB  
**优化后**: 180MB  
**节省**: 85%

```dockerfile
# Before
FROM python:3.11
WORKDIR /app
COPY . .
RUN pip install -r requirements.txt
EXPOSE 8000
CMD ["python", "app.py"]

# After
FROM python:3.11-alpine AS builder
WORKDIR /app
COPY requirements.txt .
RUN pip install --prefix=/install -r requirements.txt

FROM python:3.11-alpine
WORKDIR /app
COPY --from=builder /install /usr/local
COPY . .
RUN find /usr/local -type d -name __pycache__ -exec rm -rf {} + && \
    find /usr/local -type f -name *.pyc -delete
USER nobody
EXPOSE 8000
CMD ["python", "app.py"]
```

---

## 📋 检查清单

### 构建前

- [ ] 选择了最小的基础镜像
- [ ] 创建了 `.dockerignore` 文件
- [ ] 使用了多阶段构建
- [ ] 按变化频率排序 COPY 指令

### 构建中

- [ ] 合并了 RUN 指令
- [ ] 使用了 `--no-cache` 或 `--no-install-recommends`
- [ ] 清理了包管理器缓存
- [ ] 删除了构建依赖
- [ ] 删除了临时文件 (`/tmp/*`, `/var/tmp/*`)
- [ ] 删除了文档和手册 (`/usr/share/man`, `/usr/share/doc`)
- [ ] 使用了非 root 用户

### 构建后

- [ ] 使用 `dive` 分析了镜像
- [ ] 使用 `trivy` 扫描了漏洞
- [ ] 镜像大小符合预期
- [ ] 添加了 HEALTHCHECK
- [ ] 添加了标签和元数据

### CI/CD

- [ ] 启用了 BuildKit
- [ ] 配置了层缓存
- [ ] 设置了镜像大小阈值告警
- [ ] 自动化安全扫描

---

## 📊 优化效果参考

| 优化项 | 典型节省 | 难度 |
|--------|---------|------|
| 选择 Alpine 基础镜像 | 50-90% | ⭐ |
| 多阶段构建 | 30-70% | ⭐⭐ |
| 清理构建依赖 | 20-50% | ⭐ |
| 清理包缓存 | 5-20% | ⭐ |
| 删除文档/手册 | 5-10% | ⭐ |
| 压缩二进制 | 20-30% | ⭐⭐ |
| 使用 distroless | 60-90% | ⭐⭐⭐ |
| Squash 镜像 | 10-30% | ⭐⭐ |

**综合优化**: 通常可以减少 **70-95%** 的镜像大小

---

## 🔗 相关资源

### 官方文档
- [Docker Best Practices](https://docs.docker.com/develop/develop-images/dockerfile_best-practices/)
- [Multi-stage Builds](https://docs.docker.com/build/building/multi-stage/)
- [BuildKit](https://docs.docker.com/build/buildkit/)

### 工具
- [dive](https://github.com/wagoodman/dive) - 镜像分析
- [docker-slim](https://github.com/slimtoolkit/slim) - 自动优化
- [trivy](https://github.com/aquasecurity/trivy) - 安全扫描
- [hadolint](https://github.com/hadolint/hadolint) - Dockerfile linter

### 基础镜像
- [Alpine Linux](https://hub.docker.com/_/alpine)
- [Distroless](https://github.com/GoogleContainerTools/distroless)
- [Chainguard Images](https://images.chainguard.dev/)

---

## 📝 总结

### 核心要点

1. **选择最小的基础镜像** - 这是最大的优化点
2. **使用多阶段构建** - 隔离编译环境和运行环境
3. **清理一切不必要的文件** - 构建依赖、缓存、临时文件
4. **优化层结构** - 合并 RUN，合理 COPY
5. **利用缓存** - 按变化频率排序，使用 BuildKit

### 持续改进

- 定期审查 Dockerfile
- 监控镜像大小趋势
- 自动化安全检查
- 分享最佳实践

---

**记住**: 镜像优化是一个平衡艺术，需要在**大小**、**速度**、**安全性**和**可维护性**之间找到最佳平衡点。

**最后更新**: 2024-12-23  
**维护者**: Tekin Tian  
**许可证**: MIT
