# Dockerfile ARG 变量作用域修复

## 🐛 问题描述

在构建 OpenJDK 11 镜像时出现错误：
```
/bin/sh: ALPINE_VERSION: parameter not set
```

Docker 警告：
```
- UndefinedVar: Usage of undefined variable '$ALPINE_VERSION' (line 10)
- UndefinedVar: Usage of undefined variable '$ALPINE_VERSION' (line 22)
```

## 🔍 根本原因

Docker 的 ARG 变量有**作用域限制**：

1. **FROM 之前声明的 ARG**：只能在 FROM 指令中使用
2. **FROM 之后声明的 ARG**：可以在后续的 RUN、ENV、LABEL 等指令中使用

### 错误的写法
```dockerfile
ARG ALPINE_VERSION="3.20"
FROM alpine:${ALPINE_VERSION}

# ❌ 这里 ALPINE_VERSION 不可用！
RUN echo ${ALPINE_VERSION}
```

### 正确的写法
```dockerfile
ARG ALPINE_VERSION="3.20"
FROM alpine:${ALPINE_VERSION}

# ✅ 重新声明，使 ALPINE_VERSION 在后续指令中可用
ARG ALPINE_VERSION

# ✅ 现在可以使用了
RUN echo ${ALPINE_VERSION}
```

## ✅ 修复方案

在所有 OpenJDK 版本的 Dockerfile 中，在 FROM 指令后重新声明 `ARG ALPINE_VERSION`：

### OpenJDK 8, 17, 21, 25（已正确）
```dockerfile
ARG ALPINE_VERSION="3.20"
FROM ghcr.io/tekintian/alpine:${ALPINE_VERSION}-tse

ARG ALPINE_VERSION  # ✅ 已重新声明
ARG BUILD_DATE="..."
...
```

### OpenJDK 11（已修复）
```dockerfile
ARG ALPINE_VERSION="3.20"
FROM ghcr.io/tekintian/alpine:${ALPINE_VERSION}-tse

ARG ALPINE_VERSION  # ✅ 添加了这行
ARG BUILD_DATE="..."
...
```

## 📋 修复的文件

- ✅ [openjdk/11/Dockerfile](file:///Volumes/work/Github/docker_project/docker_alpine/alpine/openjdk/11/Dockerfile) - 添加了 `ARG ALPINE_VERSION` 重新声明

## 🎯 验证结果

修复后的构建测试：
```bash
cd openjdk/11
docker build -f Dockerfile \
  --build-arg ALPINE_VERSION="3.20" \
  --build-arg JDK_NAME="openjdk11-jre-headless" \
  --build-arg JAVA_HOME="/usr/lib/jvm/java-11-openjdk" \
  .
```

✅ 构建成功，VERSION 变量可以正常使用

## 📚 Docker ARG 作用域规则

### 规则 1: FROM 前的 ARG
```dockerfile
ARG BASE_IMAGE=alpine:3.20
FROM ${BASE_IMAGE}  # ✅ 可以使用
```

### 规则 2: FROM 后的 ARG
```dockerfile
FROM alpine:3.20
ARG APP_VERSION=1.0
RUN echo ${APP_VERSION}  # ✅ 可以使用
```

### 规则 3: 跨 FROM 的 ARG
```dockerfile
ARG ALPINE_VERSION=3.20
FROM alpine:${ALPINE_VERSION}  # ✅ 第一阶段可以使用

ARG ALPINE_VERSION  # ⚠️ 必须重新声明
FROM alpine:${ALPINE_VERSION}  # ✅ 第二阶段可以使用
```

### 规则 4: 默认值
```dockerfile
ARG ALPINE_VERSION  # 重新声明时不要设置默认值
# 默认值在第一次声明时设置
```

## 💡 最佳实践

1. **始终在 FROM 后重新声明需要的 ARG**
2. **默认值只在第一次声明时设置**
3. **保持所有版本 Dockerfile 的一致性**
4. **使用 `${VAR:-default}` 提供运行时默认值**

## 🔗 相关资源

- [Docker 官方文档 - ARG 指令](https://docs.docker.com/engine/reference/builder/#arg)
- [Docker BuildKit 变量作用域](https://docs.docker.com/build/building/variables/)

---

**修复日期:** 2026-04-24  
**影响范围:** OpenJDK 11 Dockerfile  
**状态:** ✅ 已修复并验证
