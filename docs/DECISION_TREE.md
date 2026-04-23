# Docker 资源处理决策树

## 🎯 快速决策指南

```
开始
 │
 ├─ 这是什么类型的文件？
 │   │
 │   ├─ 📦 已编译的二进制文件
 │   │   │
 │   │   ├─ 文件大小 < 10MB？
 │   │   │   ├─ ✅ 是 → 使用 COPY（推荐）
 │   │   │   │         • 构建速度快
 │   │   │   │         • 稳定性高
 │   │   │   │         • 空间影响小
 │   │   │   │
 │   │   │   └─ ❌ 否 → 考虑多阶段构建
 │   │   │             • 避免大文件占用层
 │   │   │
 │   │   └─ 示例: envsubst (50KB) ✅ COPY
 │   │
 │   ├─ 📄 数据/配置文件
 │   │   │
 │   │   ├─ 文件大小 < 10MB？
 │   │   │   ├─ ✅ 是 → 使用 COPY（推荐）
 │   │   │   │         • zoneinfo.zip (1MB)
 │   │   │   │         • 配置文件
 │   │   │   │
 │   │   │   └─ ❌ 否 → 容器内生成或下载
 │   │   │
 │   │   └─ 示例: zoneinfo.zip (1MB) ✅ COPY
 │   │
 │   ├─ 📚 源码包
 │   │   │
 │   │   ├─ 需要在容器内编译？
 │   │   │   ├─ ✅ 是 → 不要 COPY！
 │   │   │   │         • 使用容器内下载
 │   │   │   │         • 或多阶段构建
 │   │   │   │
 │   │   │   └─ ❌ 否 → 返回"已编译二进制"
 │   │   │
 │   │   ├─ 文件大小 > 10MB？
 │   │   │   ├─ ✅ 是 → ⚠️ 绝对不要 COPY
 │   │   │   │         • 会导致镜像增大
 │   │   │   │         • 使用 wget/curl 下载
 │   │   │   │
 │   │   │   └─ ❌ 否 → 可以 COPY（但不推荐）
 │   │   │
 │   │   └─ 示例: Python-3.11.tar.xz (30MB) ❌ 不要 COPY
 │   │
 │   └─ 🛠️ 编译工具/依赖
 │       │
 │       └─ ✅ 使用多阶段构建
 │           • builder 阶段安装和编译
 │           • final 阶段只复制产物
 │           • 示例: gcc, make, python-dev
 │
 └─ 结束
```

---

## 📊 详细对比表

### 文件类型 vs 处理方式

| 文件类型 | 大小 | 推荐方式 | 镜像影响 | 构建速度 | 示例 |
|---------|------|---------|---------|---------|------|
| **已编译二进制** | <10MB | ✅ COPY | 最小 | ⚡⚡⚡⚡⚡ | envsubst, curl |
| **已编译二进制** | >10MB | ⚠️ 多阶段 | 小 | ⚡⚡⚡ | node, python binary |
| **数据文件** | <10MB | ✅ COPY | 最小 | ⚡⚡⚡⚡⚡ | zoneinfo.zip, config |
| **数据文件** | >10MB | ⚠️ 容器内生成 | 中等 | ⚡⚡⚡ | 大型数据集 |
| **源码包** | 任意 | ❌ 不要 COPY | 大 | - | Python.tar.xz |
| **源码包** | 任意 | ✅ 容器内下载 | 最小 | ⚡⚡⚡ | wget source.tar.gz |
| **源码包** | 任意 | ✅✅ 多阶段构建 | 最小 | ⚡⚡⚡ | builder stage |
| **编译工具** | - | ✅ 多阶段构建 | 零 | ⚡⚡⚡ | gcc, make |

---

## 🎓 实际案例

### 案例 1: envsubst ✅

```dockerfile
# 文件类型: 已编译二进制
# 大小: ~50KB
# 推荐: COPY

COPY resources/envsubst /usr/bin/envsubst
RUN chmod +x /usr/bin/envsubst

# 结果: 
# - 镜像增加: ~50KB
# - 构建时间: <1秒
# - 稳定性: ⭐⭐⭐⭐⭐
```

---

---

### 案例 2: Python 源码包 ❌→✅

```dockerfile
# ❌ 错误做法
COPY Python-3.11.tar.xz /tmp/
RUN tar -xzf /tmp/Python-3.11.tar.xz && \
    cd Python-3.11 && ./configure && make && make install && \
    rm -rf /tmp/Python-*
# 问题: 镜像包含 30MB 的源码包层

# ✅ 正确做法 1: 容器内下载
RUN wget https://python.org/Python-3.11.tar.xz && \
    tar -xzf Python-3.11.tar.xz && \
    cd Python-3.11 && ./configure && make && make install && \
    rm -rf Python-* /tmp/*

# ✅✅ 最佳做法: 多阶段构建
FROM alpine AS builder
RUN wget Python.tar.xz && make && make install

FROM alpine
COPY --from=builder /usr/local/bin/python3 /usr/bin/python3
```

---

### 案例 3: Node.js 应用

```dockerfile
# ✅ 推荐: 多阶段构建
FROM node:18-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM nginx:alpine
COPY --from=builder /app/dist /usr/share/nginx/html

# 结果:
# - builder 阶段的 node_modules 不进入最终镜像
# - 最终镜像只包含静态文件
# - 镜像大小: ~25MB vs ~500MB（单阶段）
```

---

## 🔍 验证方法

### 检查镜像是否包含不必要的层

```bash
# 查看镜像历史
docker history myimage --human --no-trunc

# 查找大的 COPY 层
docker history myimage | grep -E "COPY|ADD" | grep -E "MB|GB"

# 查看总大小
docker images myimage
```

### 识别问题

```bash
# 如果看到类似输出，说明有问题：
# <hash>  COPY Python-3.11.tar.xz /tmp/  30MB  ← 源码包作为独立层
# <hash>  RUN tar && compile && rm       150MB

# 应该优化为：
# <hash>  RUN wget && tar && compile && rm  150MB  ← 源码包不在独立层
```

---

## 💡 黄金法则

### 1. COPY 用于最终需要的文件
```dockerfile
✅ COPY app-binary /usr/bin/app
✅ COPY config.yaml /etc/app/config.yaml
✅ COPY small-data.json /data/
```

### 2. 不要 COPY 临时文件
```dockerfile
❌ COPY source-code.tar.gz /tmp/
❌ COPY build-tools.zip /opt/
✅ RUN wget source-code.tar.gz && ... && rm source-code.tar.gz
```

### 3. 大文件用多阶段构建
```dockerfile
✅ FROM builder AS compile
   RUN compile large software
   
   FROM runtime
   COPY --from=compile /usr/bin/app /usr/bin/app
```

### 4. 优先使用包管理器
```dockerfile
✅ RUN apk add python3
✅ RUN apt-get install -y nodejs
❌ 手动下载和编译（除非必要）
```

---

## 📝 决策流程图（简化版）

```
需要添加文件到镜像？
        │
        ├─ 是最终需要的文件？
        │   ├─ ✅ 是且 <10MB → COPY
        │   └─ ❌ 否或是大文件 → 多阶段构建
        │
        └─ 是临时文件（源码/工具）？
            ├─ ✅ 是 → 容器内下载 + 删除
            └─ 需要编译？ → 多阶段构建
```

---


## 📚 相关文档

- [IMAGE_SIZE_COMPARISON.md](IMAGE_SIZE_COMPARISON.md) - 镜像大小对比
- [SOURCE_PACKAGE_SIZE_ANALYSIS.md](SOURCE_PACKAGE_SIZE_ANALYSIS.md) - 源码包专门分析
- [QUICK_REFERENCE.md](QUICK_REFERENCE.md) - 快速参考

---

**记住**: 
- 小文件（<10MB）→ COPY ✅
- 大源码包 → 不要 COPY ❌
- 复杂编译 → 多阶段构建 ✅✅
