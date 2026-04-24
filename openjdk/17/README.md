# OpenJDK 17 Alpine 镜像构建指南

## 🚀 快速开始

### 方式一：默认构建（从 GitHub 下载）

```bash
cd openjdk/17
./build.sh 3.20
```

这会从 GitHub 自动下载所需资源，适合网络良好的环境。

---

## 🌏 多源切换方案

为了解决国内访问 GitHub 慢的问题，我们提供了三种资源获取方式：

### 方案一：使用本地资源文件（推荐 - 最快）⭐

#### 1. 准备本地资源文件

在 `openjdk/17/` 目录下创建 `resources/` 文件夹：

```bash
mkdir -p openjdk/17/resources
```

下载或复制以下文件到 `resources/` 目录：

- **envsubst**: envsubst 二进制文件
  ```bash
  # 从已构建的容器中复制
  docker run --rm alpine:3.20 sh -c 'apk add --no-cache wget && \
    wget -O /tmp/envsubst.tar.gz https://github.com/tekintian/envsubst/archive/refs/tags/v2.2.0.tar.gz && \
    tar -xzf /tmp/envsubst.tar.gz -C /tmp && \
    cd /tmp/envsubst-* && make && make install && \
    cp /usr/local/bin/envsubst /workspace/resources/envsubst'
  
  # 或者从其他渠道获取后放入 resources/ 目录
  ```

- **zoneinfo.zip**: 时区数据文件
  ```bash
  # 从项目中已有的文件复制
  cp ../../zoneinfo.zip openjdk/17/resources/
  
  # 或者从 Alpine 官方提取
  docker run --rm alpine:3.20 sh -c 'apk add --no-cache tzdata && \
    cd /usr/share && zip -r /tmp/zoneinfo.zip zoneinfo/' && \
  docker cp <container_id>:/tmp/zoneinfo.zip openjdk/17/resources/
  ```

#### 2. 构建镜像

```bash
cd openjdk/17
docker build -t tekintian/alpine-openjdk:17 \
  --build-arg ALPINE_VERSION=3.20 \
  --build-arg USE_LOCAL_RESOURCES=true \
  .
```

**优点**:
- ✅ 构建速度极快（秒级）
- ✅ 不依赖网络
- ✅ 适合 CI/CD 环境

**缺点**:
- ⚠️ 需要手动维护资源文件
- ⚠️ 资源更新时需要重新下载

---

### 方案二：使用自定义镜像源

如果你有内部镜像服务器或 CDN，可以指定自定义资源镜像：

```bash
cd openjdk/17
docker build -t tekintian/alpine-openjdk:17 \
  --build-arg ALPINE_VERSION=3.20 \
  --build-arg RESOURCE_MIRROR=https://your-mirror.com \
  .
```

**镜像源要求**:
- 提供 `envsubst-{version}` 或 `envsubst` 文件
- 提供 `zoneinfo.zip` 文件

**示例镜像源结构**:
```
https://your-mirror.com/
├── envsubst-2.2.0
├── envsubst          (备用)
└── zoneinfo.zip
```

**优点**:
- ✅ 团队共享，统一管理
- ✅ 可控制版本
- ✅ 速度快

**缺点**:
- ⚠️ 需要搭建和维护镜像服务

---

### 方案三：直接从 GitHub 下载（默认）

```bash
cd openjdk/17
docker build -t tekintian/alpine-openjdk:17 \
  --build-arg ALPINE_VERSION=3.20 \
  .
```

**优点**:
- ✅ 无需额外配置
- ✅ 始终获取最新版本

**缺点**:
- ⚠️ 国内访问可能较慢
- ⚠️ 可能因网络问题失败

---

## 🔧 高级配置

### 指定 APK 镜像源

```bash
docker build -t tekintian/alpine-openjdk:17 \
  --build-arg ALPINE_VERSION=3.20 \
  --build-arg APK_MIRROR=mirrors.aliyun.com \
  --build-arg USE_LOCAL_RESOURCES=true \
  .
```

可选的 APK 镜像源：
- `mirrors.aliyun.com` (阿里云)
- `mirrors.tuna.tsinghua.edu.cn` (清华)
- `mirrors.ustc.edu.cn` (中科大)
- `dl-cdn.alpinelinux.org` (官方，默认)

### 指定 envsubst 版本

```bash
docker build -t tekintian/alpine-openjdk:17 \
  --build-arg ALPINE_VERSION=3.20 \
  --build-arg ENVSUBST_VERSION=2.2.0 \
  --build-arg USE_LOCAL_RESOURCES=true \
  .
```

---

## 📦 批量构建脚本

使用提供的 `update.sh` 脚本批量构建多个版本：

```bash
cd openjdk
./update.sh
```

编辑 `update.sh` 可以自定义构建的版本和参数。

---

## 🐛 故障排除

### 问题 1: 构建时提示找不到资源文件

**错误信息**:
```
cp: can't stat '/resources/envsubst': No such file or directory
```

**解决方案**:
确保 `resources/` 目录中存在所需文件：
```bash
ls -la openjdk/17/resources/
# 应该看到:
# - envsubst
# - zoneinfo.zip
```

### 问题 2: GitHub 下载超时

**错误信息**:
```
wget: download timed out
```

**解决方案**:
切换到本地资源或镜像源：
```bash
docker build --build-arg USE_LOCAL_RESOURCES=true .
# 或
docker build --build-arg RESOURCE_MIRROR=https://your-mirror.com .
```

### 问题 3: 镜像源不可用

**错误信息**:
```
wget: server returned error: HTTP/1.1 404 Not Found
```

**解决方案**:
检查镜像源 URL 是否正确，或切换到其他方案。

---

## 💡 最佳实践

### 1. CI/CD 环境

在 CI/CD 中使用本地资源加速构建：

```yaml
# .gitlab-ci.yml 示例
build-openjdk:
  stage: build
  script:
    - mkdir -p openjdk/17/resources
    - cp $CI_PROJECT_DIR/cache/envsubst openjdk/17/resources/
    - cp $CI_PROJECT_DIR/cache/zoneinfo.zip openjdk/17/resources/
    - cd openjdk/17
    - docker build --build-arg USE_LOCAL_RESOURCES=true -t myimage .
  cache:
    paths:
      - cache/
```

### 2. 团队协作

搭建内部镜像源，统一资源管理：

```nginx
# Nginx 配置示例
server {
    listen 80;
    server_name docker-resources.internal;
    
    location / {
        root /var/www/docker-resources;
        autoindex on;
    }
}
```

### 3. 定期更新资源

创建定时任务更新资源文件：

```bash
#!/bin/bash
# update-resources.sh

RESOURCES_DIR="openjdk/17/resources"
ENVSUBST_VERSION="2.2.0"

mkdir -p "$RESOURCES_DIR"

# 更新 envsubst
wget -O /tmp/envsubst.tar.gz \
  "https://github.com/tekintian/envsubst/archive/refs/tags/v${ENVSUBST_VERSION}.tar.gz"
tar -xzf /tmp/envsubst.tar.gz -C /tmp
cd /tmp/envsubst-* && make && make install
cp /usr/local/bin/envsubst "$RESOURCES_DIR/envsubst"

# 更新 zoneinfo
docker run --rm alpine:3.20 sh -c 'apk add --no-cache tzdata zip && \
  cd /usr/share && zip -r /tmp/zoneinfo.zip zoneinfo/'
docker cp $(docker create alpine:3.20):/tmp/zoneinfo.zip "$RESOURCES_DIR/zoneinfo.zip"

echo "Resources updated successfully!"
```

---

## 📊 性能对比

| 方案 | 首次构建时间 | 重复构建时间 | 网络依赖 | 维护成本 |
|------|------------|------------|---------|---------|
| 本地资源 | ~30秒 | ~10秒 | ❌ 无 | 中 |
| 镜像源 | ~2-5分钟 | ~2-5分钟 | ✅ 内网 | 高 |
| GitHub | ~5-15分钟 | ~5-15分钟 | ✅ 外网 | 低 |

*测试环境：中国大陆，100Mbps 宽带*

---

## 📝 更新日志

- **2024-12**: 添加多源切换支持，解决国内访问 GitHub 慢的问题
- **2023-03**: 初始版本，使用内网地址加速

---

## 🤝 贡献

欢迎提交 Issue 或 Pull Request 改进构建流程！
