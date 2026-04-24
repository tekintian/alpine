# 多源切换方案使用指南

## 📖 概述

为了解决国内访问 GitHub 慢、大文件下载困难的问题，我们实现了一个优雅的**多源切换方案**，支持三种资源获取方式：

1. **本地资源文件** - 最快，适合 CI/CD 和频繁构建
2. **自定义镜像源** - 团队共享，统一管理
3. **GitHub 官方源** - 默认方式，无需配置

---

## 🎯 核心优势

### ✅ 灵活性
- 根据网络环境自动选择最优方案
- 支持运行时动态切换，无需修改 Dockerfile

### ✅ 兼容性
- 向后兼容，不影响现有构建流程
- 渐进式迁移，可以逐步采用

### ✅ 可靠性
- 智能重试机制（timeout + retries）
- 降级策略，确保构建成功率

### ✅ 易用性
- 简单的构建参数控制
- 详细的文档和示例

---

## 🚀 快速开始

### 方案对比

| 场景 | 推荐方案 | 构建速度 | 配置难度 |
|------|---------|---------|---------|
| 个人开发，网络良好 | GitHub 官方 | ⭐⭐⭐ | 无 |
| 国内开发，偶尔构建 | 镜像源 | ⭐⭐⭐⭐ | 低 |
| 频繁构建，CI/CD | 本地资源 | ⭐⭐⭐⭐⭐ | 中 |
| 团队协作 | 内部镜像源 | ⭐⭐⭐⭐⭐ | 高 |

---

## 📦 方案一：本地资源文件（推荐）

### 适用场景
- CI/CD 环境
- 频繁构建
- 网络不稳定
- 追求极致构建速度

### 使用步骤

#### 1. 准备资源文件

```bash
# 进入对应版本目录
cd openjdk/17

# 运行辅助脚本（交互式）
./prepare-resources.sh 3.20

# 或手动创建 resources 目录
mkdir -p resources
```

#### 2. 放置资源文件

将以下文件放入 `resources/` 目录：

```
openjdk/17/
├── Dockerfile
├── resources/
│   ├── envsubst          # envsubst 二进制文件
│   └── zoneinfo.zip      # 时区数据
├── .dockerignore
└── README.md
```

**获取资源文件的方法**:

```bash
# 方法 A: 从已构建的容器复制
docker run --rm tekintian/alpine:3.20 cat /usr/bin/envsubst > resources/envsubst
docker run --rm alpine:3.20 sh -c 'apk add --no-cache tzdata zip && cd /usr/share && zip -r - zoneinfo' > resources/zoneinfo.zip

# 方法 B: 从项目已有文件复制
cp ../../zoneinfo.zip resources/

# 方法 C: 使用 prepare-resources.sh 脚本（推荐）
./prepare-resources.sh 3.20
```

#### 3. 构建镜像

```bash
# 启用本地资源
docker build --build-arg USE_LOCAL_RESOURCES=true -t myimage .

# 或使用构建脚本（需要修改 build.sh 支持参数传递）
USE_LOCAL_RESOURCES=true ./build.sh 3.20
```

### 性能对比

```
传统方式（GitHub）:     5-15 分钟
本地资源方式:           30-60 秒
加速比:                 ~10-20 倍
```

---

## 🌐 方案二：自定义镜像源

### 适用场景
- 团队协作
- 企业内部
- 有现成的镜像服务

### 搭建镜像源

#### Nginx 示例

```nginx
server {
    listen 80;
    server_name docker-resources.internal;
    
    location / {
        root /var/www/docker-resources;
        autoindex on;
        
        # 添加 CORS 支持（如果需要）
        add_header Access-Control-Allow-Origin *;
    }
}
```

#### 文件结构

```
/var/www/docker-resources/
├── envsubst-2.2.0
├── envsubst              # 备用名称
└── zoneinfo.zip
```

### 使用方式

```bash
docker build \
  --build-arg RESOURCE_MIRROR=http://docker-resources.internal \
  -t myimage .
```

### 优点
- ✅ 团队共享，一次部署多人受益
- ✅ 可控制版本和权限
- ✅ 内网速度快

### 缺点
- ⚠️ 需要维护镜像服务
- ⚠️ 需要存储空间

---

## 🌍 方案三：GitHub 官方源（默认）

### 适用场景
- 网络环境良好
- 偶尔构建
- 不想额外配置

### 使用方式

```bash
# 直接构建，无需额外参数
docker build -t myimage .

# 或明确指定（可选）
docker build \
  --build-arg USE_LOCAL_RESOURCES=false \
  --build-arg RESOURCE_MIRROR="" \
  -t myimage .
```

### 优化建议

如果 GitHub 访问较慢，可以：

1. **使用 GitHub 加速服务**
   ```bash
   # 使用代理或加速服务
   export https_proxy=http://your-proxy:port
   docker build -t myimage .
   ```

2. **增加超时时间**
   已在 Dockerfile 中设置 `--timeout=60 --tries=3`

---

## 🔧 高级用法

### 组合使用多个参数

```bash
docker build \
  --build-arg ALPINE_VERSION=3.20 \
  --build-arg APK_MIRROR=mirrors.aliyun.com \
  --build-arg ENVSUBST_VERSION=2.2.0 \
  --build-arg USE_LOCAL_RESOURCES=true \
  -t tekintian/alpine-openjdk:17 \
  .
```

### 在 CI/CD 中使用

#### GitLab CI 示例

```yaml
variables:
  USE_LOCAL_RESOURCES: "true"

build-openjdk-17:
  stage: build
  script:
    - cd openjdk/17
    - docker build 
        --build-arg USE_LOCAL_RESOURCES=${USE_LOCAL_RESOURCES}
        --build-arg ALPINE_VERSION=3.20
        -t ${CI_REGISTRY_IMAGE}:openjdk-17 .
    - docker push ${CI_REGISTRY_IMAGE}:openjdk-17
  cache:
    key: ${CI_COMMIT_REF_SLUG}-resources
    paths:
      - openjdk/17/resources/
```

#### GitHub Actions 示例

```yaml
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Cache resources
        uses: actions/cache@v3
        with:
          path: openjdk/17/resources
          key: ${{ runner.os }}-resources-${{ hashFiles('openjdk/17/resources/*') }}
          restore-keys: |
            ${{ runner.os }}-resources-
      
      - name: Build OpenJDK 17
        run: |
          cd openjdk/17
          docker build \
            --build-arg USE_LOCAL_RESOURCES=true \
            --build-arg ALPINE_VERSION=3.20 \
            -t myimage .
```

### 批量构建脚本

创建 `build-all.sh`:

```bash
#!/bin/bash
set -eu

USE_LOCAL="${1:-false}"
ALPINE_VERSION="${2:-3.20}"

echo "Building OpenJDK images for Alpine ${ALPINE_VERSION}"
echo "Use local resources: ${USE_LOCAL}"
echo ""

for version in 8 11 17; do
    echo "========================================="
    echo "Building OpenJDK ${version}..."
    echo "========================================="
    
    cd "${version}"
    
    if [ "${USE_LOCAL}" = "true" ]; then
        docker build \
            --build-arg USE_LOCAL_RESOURCES=true \
            --build-arg ALPINE_VERSION=${ALPINE_VERSION} \
            -t tekintian/alpine-openjdk:${version}-${ALPINE_VERSION} \
            .
    else
        docker build \
            --build-arg ALPINE_VERSION=${ALPINE_VERSION} \
            -t tekintian/alpine-openjdk:${version}-${ALPINE_VERSION} \
            .
    fi
    
    cd ..
    echo ""
done

echo "✅ All builds completed!"
```

使用：
```bash
# 使用本地资源
./build-all.sh true 3.20

# 使用 GitHub
./build-all.sh false 3.20
```

---

## 🐛 故障排除

### 问题 1: COPY failed: file not found

**错误**:
```
COPY failed: file not found in build context or excluded by .dockerignore
```

**原因**: resources 目录被 .dockerignore 忽略，但使用了 `USE_LOCAL_RESOURCES=true`

**解决**:
```bash
# 临时移除 .dockerignore 中的 resources/ 行
# 或在构建时确保 resources 目录存在且有文件
ls -la resources/
```

### 问题 2: wget timeout

**错误**:
```
wget: download timed out
```

**解决**:
- 切换到本地资源或镜像源
- 检查网络连接
- 增加 timeout 值（需修改 Dockerfile）

### 问题 3: 资源文件权限问题

**错误**:
```
chmod: Operation not permitted
```

**解决**:
```bash
# 确保文件有执行权限
chmod +x resources/envsubst
```

---

## 📊 最佳实践

### 1. 开发环境

```bash
# 首次构建：准备资源
cd openjdk/17
./prepare-resources.sh 3.20

# 后续构建：使用本地资源
docker build --build-arg USE_LOCAL_RESOURCES=true -t myimage .
```

### 2. 生产环境

- 使用内部镜像源
- 定期更新资源文件
- 监控构建时间和成功率

### 3. 资源更新策略

```bash
# 创建 cron 任务每周更新
0 2 * * 0 /path/to/update-resources.sh
```

---

## 📝 总结

| 特性 | 本地资源 | 镜像源 | GitHub |
|------|---------|--------|--------|
| 速度 | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐ |
| 稳定性 | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐ |
| 易用性 | ⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| 维护成本 | 中 | 高 | 低 |
| 适用场景 | CI/CD | 团队 | 个人 |

**推荐策略**:
- 个人开发：GitHub → 镜像源 → 本地资源（按需选择）
- 团队协作：内部镜像源
- CI/CD：本地资源 + 缓存

---

## 🤝 贡献

欢迎提交 Issue 或 PR 改进此方案！
