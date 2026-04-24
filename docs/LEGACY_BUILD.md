# Legacy Alpine 构建指南

> **创建日期**: 2024-12-23  
> **目标**: 为 Alpine 3.0-3.8 添加时区和 envsubst 支持

---

## 🎯 功能说明

Legacy 版本（3.0-3.8）默认包含：

✅ **时区支持**: PRC, GMT, UTC, EST  
✅ **envsubst**: 模板变量替换工具  
✅ **完整功能**: 与现代版本一致

---

## 📁 文件结构

```
legacy/
├── Dockerfile.enhanced       # 增强版 Dockerfile 模板
├── build-enhanced.sh         # 自动化构建脚本
├── 3.5/
│   ├── Dockerfile            # 基础版（无增强）
│   ├── build.sh              # 基础版构建
│   └── rootfs.tar.xz
└── ...
```

---

## 🚀 快速开始

### 构建 Legacy 版本

```bash
cd legacy

# 构建 3.5
./build.sh 3.5

# 构建 3.7
./build.sh 3.7
```

**输出**:
```
=========================================
  Building Alpine 3.5
  (with timezone and envsubst)
=========================================

[构建过程...]

✅ Build complete: tekintian/alpine:3.5

🧪 Testing...
3.5.3
/usr/bin/envsubst
/usr/share/zoneinfo/PRC
✅ All features working!

=========================================
  ✅ Alpine 3.5 complete!
=========================================
```

---

## 🔧 技术实现

### Dockerfile.enhanced 详解

```dockerfile
# Stage 1: 基础系统（来自 rootfs）
FROM scratch AS base
ADD rootfs.tar.xz /

# Stage 2: 增强系统（使用现代 Alpine）
FROM alpine:${ALPINE_VERSION} AS enhancer

# 编译 envsubst
RUN wget envsubst && make && make install

# 准备时区数据
RUN apk add tzdata && \
    cp /usr/share/zoneinfo/PRC /opt/enhancements/ && \
    cp /usr/share/zoneinfo/GMT /opt/enhancements/ && \
    ...

# Stage 3: 合并
FROM base
COPY --from=enhancer /opt/enhancements/ /

ENV TZ=Asia/Shanghai
RUN ln -sf /usr/share/zoneinfo/PRC /etc/localtime
```

**工作流程**:
1. 从 scratch 加载 legacy rootfs
2. 在现代 Alpine 中编译 envsubst 和准备时区
3. 将增强文件复制到 legacy rootfs
4. 设置默认时区

---

## 📊 功能对比

| 特性 | Legacy (3.0-3.8) | Modern (3.9+) |
|------|------------------|----------------|
| 基础系统 | ✅ | ✅ |
| 时区支持 | ✅ PRC, GMT, UTC, EST | ✅ PRC, GMT, UTC, EST |
| envsubst | ✅ v2.2.0 | ✅ v2.2.0 |
| 镜像大小 | ~3-4MB | ~5-6MB |
| 构建方式 | 多阶段构建 | 多阶段构建 |
| 兼容性 | ✅ 所有应用 | ✅ 所有应用 |

---

## 🧪 测试验证

### 测试时区

```bash
docker run --rm tekintian/alpine:3.5 sh -c 'date && cat /etc/timezone'
```

**预期输出**:
```
Mon Dec 23 18:00:00 CST 2024
Asia/Shanghai
```

---

### 测试 envsubst

```bash
docker run --rm tekintian/alpine:3.5 sh -c 'echo "Hello $NAME" | NAME=World envsubst'
```

**预期输出**:
```
Hello World
```

---

### 测试时区文件

```bash
docker run --rm tekintian/alpine:3.5 ls /usr/share/zoneinfo/
```

**预期输出**:
```
PRC
GMT
UTC
EST
```

---

## 💡 使用示例

### 示例 1: 在 docker-compose 中使用

```yaml
version: '3'
services:
  app:
    image: tekintian/alpine:3.5
    environment:
      - TZ=Asia/Shanghai
    volumes:
      - ./config.template:/config.template
    command: >
      sh -c "envsubst < /config.template > /config && exec myapp"
```

---

### 示例 2: 作为基础镜像

```dockerfile
FROM tekintian/alpine:3.5

# 安装应用依赖
RUN apk add --no-cache python2 py2-pip

# 复制应用
COPY app.py /app/

# 使用 envsubst 处理配置
CMD ["sh", "-c", "envsubst < /app/config.yml.tmpl > /app/config.yml && python /app/app.py"]
```

---

### 示例 3: CI/CD 中的旧版本测试

```yaml
# .gitlab-ci.yml
test-legacy:
  image: tekintian/alpine:3.5
  script:
    - apk add --no-cache gcc make
    - make test
```

---

## ⚙️ 自定义配置

### 修改时区

编辑 `Dockerfile.enhanced`:

```dockerfile
ENV TZ=UTC  # 改为 UTC

RUN ln -sf /usr/share/zoneinfo/UTC /etc/localtime && \
    echo "UTC" > /etc/timezone
```

---

### 添加更多时区

```dockerfile
RUN cp -a /usr/share/zoneinfo/America/New_York /opt/enhancements/usr/share/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/Europe/London /opt/enhancements/usr/share/zoneinfo/
```

---

### 修改 envsubst 版本

```bash
./build-enhanced.sh 3.5
# 在脚本中修改 ENVSUBST_VERSION
```

或编辑 `Dockerfile.enhanced`:

```dockerfile
ARG ENVSUBST_VERSION="2.2.0"  # 改为新版本
```

---

## 📋 批量构建

### 构建所有增强版本

```bash
#!/bin/sh
# build-all-enhanced.sh

cd legacy

for ALPINE_VERSION in 3.0 3.1 3.2 3.3 3.4 3.5 3.6 3.7 3.8; do
    if [ -d "$ALPINE_VERSION" ] && [ -f "${ALPINE_VERSION}/rootfs.tar.xz" ]; then
        echo ""
        echo "========================================="
        echo "  Building Enhanced ${ALPINE_VERSION}"
        echo "========================================="
        
        ./build-enhanced.sh "$ALPINE_VERSION" || echo "Failed: ${ALPINE_VERSION}"
    fi
done
```

---

## ⚠️ 注意事项

### 1. 兼容性问题

**问题**: 某些非常旧的版本（3.0-3.2）可能不兼容现代的 envsubst

**解决**: 
- 测试时检查功能是否正常
- 如有问题，使用更旧版本的 envsubst

---

### 2. 镜像大小

**影响**: 增强版比基础版大约 1MB

**原因**:
- envsubst 二进制: ~50KB
- 时区文件: ~500KB
- 其他元数据: ~500KB

**建议**: 如果不需要这些功能，使用基础版

---

### 3. 构建时间

**影响**: 增强版构建时间约 30 秒（基础版 5 秒）

**原因**: 需要编译 envsubst

**优化**: 使用缓存或多阶段构建优化

---

### 4. 命名约定

**标签**: `alpine:3.5-enhanced`

**说明**:
- 明确标注为增强版
- 避免与基础版混淆
- 便于用户选择

---

## 🔍 故障排查

### 问题 1: 构建失败

**错误**:
```
COPY failed: file not found
```

**解决**:
```bash
# 确保 rootfs.tar.xz 存在
ls -la legacy/3.5/rootfs.tar.xz

# 如果不存在，下载
cd legacy/rootfs-builder
./download-rootfs.sh
```

---

### 问题 2: envsubst 不可用

**测试**:
```bash
docker run --rm tekintian/alpine:3.5-enhanced which envsubst
```

**解决**:
- 检查构建日志
- 确认 envsubst 编译成功
- 查看 `/usr/bin/envsubst` 是否存在

---

### 问题 3: 时区不正确

**测试**:
```bash
docker run --rm tekintian/alpine:3.5-enhanced date
```

**解决**:
```bash
# 检查时区链接
docker run --rm tekintian/alpine:3.5-enhanced ls -la /etc/localtime

# 应该指向 /usr/share/zoneinfo/PRC
```

---

## 🎉 总结

通过增强版构建，我们为 Legacy Alpine 添加了：

✅ **时区支持**: PRC, GMT, UTC, EST  
✅ **envsubst**: 模板变量替换  
✅ **自动化**: 一键构建  
✅ **兼容性**: 保持与基础版兼容  
✅ **灵活性**: 可自定义配置  

**现在 Legacy 版本也拥有与现代版本相同的功能！** 🚀

---

**文档版本**: 1.0.0  
**最后更新**: 2024-12-23  
**维护者**: Tekin Tian
