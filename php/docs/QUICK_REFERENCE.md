# PHP 优化构建 - 快速参考卡

> 30秒速查指南 | 完整文档见 [OPTIMIZED_BUILD_GUIDE.md](OPTIMIZED_BUILD_GUIDE.md)

---

## 📦 基础镜像

**使用**: `ghcr.io/tekintian/alpine:{VERSION}-tse`

**包含**:
- ✅ envsubst (v2.2.0)
- ✅ 时区 Asia/Shanghai
- ✅ tini (PID 1 管理器)
- ✅ su-exec (用户切换)
- ✅ 语言环境 C.UTF-8

**详情**: [BASE_IMAGE_USAGE.md](BASE_IMAGE_USAGE.md)

---

## 🚀 快速命令

### 构建镜像

```bash
# 基本构建
./build-optimized.sh -v 8.2.15 -a 3.18

# 自定义扩展
./build-optimized.sh -v 8.2.15 -a 3.18 -e "redis,mongodb,swoole"

# 最小化
./build-optimized.sh -v 8.2.15 -a 3.18 -e "redis,opcache"
```

### 测试镜像

```bash
# 自动测试
./test-optimized.sh 8.2.15 3.18

# 手动测试
docker run --rm image php -v
docker run --rm image php -m
docker run --rm image php-fpm -t
```

### 运行容器

```bash
docker run -d \
    --name php \
    -p 9000:9000 \
    -v $(pwd):/var/www/html \
    image
```

---

## 📋 参数速查

| 参数 | 说明 | 示例 |
|------|------|------|
| `-v` | PHP 版本 | `-v 8.2.15` |
| `-a` | Alpine 版本 | `-a 3.18` |
| `-e` | 扩展列表 | `-e "redis,mongodb"` |
| `-u` | 源码 URL | `-u "http://mirror/php.tar.xz"` |
| `-s` | SHA256 | `-s "abc123..."` |
| `-m` | APK 镜像 | `-m "mirrors.aliyun.com"` |

---

## 🔧 常用扩展组合

### Laravel
```bash
-e "redis,mongodb,yaml,zip,seaslog"
```

### WordPress
```bash
-e "redis,gd,zip,mysqlnd"
```

### API 服务
```bash
-e "redis,mongodb,swoole,protobuf,amqp"
```

### 微服务
```bash
-e "redis,rdkafka,swoole,yaconf"
```

---

## 🎯 环境变量

### FPM 配置
```bash
-e AUTO_FPMCONF=N
-e FPMCONF_PM=static
-e FPMCONF_PM__MAX_CHILDREN=10
```

### PHP 配置
```bash
-e PHP_MEMORY_LIMIT=512M
-e PHP_MAX_EXECUTION_TIME=300
```

---

## 🔍 故障排查

### 构建失败
```bash
# 查看详细日志
docker build -f Dockerfile.optimized -t test . 2>&1 | tee build.log

# 清理缓存重试
docker system prune -a
./build-optimized.sh -v 8.2.15 -a 3.18
```

### 扩展未加载
```bash
# 检查扩展
docker run --rm image php -m | grep redis

# 检查文件
docker run --rm image ls /usr/local/lib/php/extensions/*/
```

### 权限问题
```bash
# 修复权限
chown -R 82:82 /path/to/app
chmod -R 755 /path/to/app
```

---

## 📊 性能指标

| 指标 | 目标值 |
|------|--------|
| 镜像大小 | < 150MB |
| 构建时间 | < 10分钟 |
| 启动时间 | < 5秒 |
| 内存使用 | < 256MB |

---

## 📁 文件结构

```
php/
├── Dockerfile.optimized          # 多阶段构建 Dockerfile
├── build-optimized.sh            # 构建脚本
├── test-optimized.sh             # 测试脚本
├── .dockerignore                 # 构建忽略文件
├── php-fpm-bin/                  # PHP 管理脚本
│   ├── docker-php-entrypoint     # 入口点脚本
│   ├── docker-php-source         # 源码管理
│   ├── docker-php-ext-enable     # 启用扩展
│   ├── docker-php-ext-disable    # 禁用扩展
│   └── docker-php-ext-install    # 安装扩展
└── [文档文件...]
```

- 📖 完整文档: [OPTIMIZED_BUILD_GUIDE.md](OPTIMIZED_BUILD_GUIDE.md)
- 🔄 迁移指南: [MIGRATION_GUIDE.md](MIGRATION_GUIDE.md)
- 🚀 快速开始: [README-OPTIMIZED.md](README-OPTIMIZED.md)
- 📝 实施总结: [IMPLEMENTATION_SUMMARY.md](IMPLEMENTATION_SUMMARY.md)
- 🏷️ OCI 标签: [OCI_METADATA_STANDARDIZATION.md](OCI_METADATA_STANDARDIZATION.md)
- 📦 基础镜像: [BASE_IMAGE_USAGE.md](BASE_IMAGE_USAGE.md)
- 🔧 PHP 脚本: [PHP_FPM_BIN_README.md](PHP_FPM_BIN_README.md)

---

## 🏷️ OCI 元数据

**查看标签**:
```bash
docker inspect image | jq '.[0].Config.Labels'
```

**关键标签**:
- `org.opencontainers.image.source` - 源码仓库
- `org.opencontainers.image.version` - 版本号
- `org.opencontainers.image.created` - 构建时间
- `org.opencontainers.image.base.name` - 基础镜像

**详情**: [OCI_METADATA_STANDARDIZATION.md](OCI_METADATA_STANDARDIZATION.md)

---

**提示**: 将此文件加入书签，构建时随时查阅！
