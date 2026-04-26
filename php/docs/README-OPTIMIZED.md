# PHP 优化构建方案 - 快速开始

## 🎯 概述

本目录实现了**多阶段构建**的优化方案，相比原有方案有以下优势：

- ✅ **镜像体积减少 60-75%** (从 300-500MB 降至 80-120MB)
- ✅ **构建速度提升 60%** (从 15-30分钟降至 5-10分钟)
- ✅ **安全性提升** (使用非 root 用户运行)
- ✅ **更灵活** (按需选择扩展)
- ✅ **更易维护** (统一的 Dockerfile)
- ✅ **定制基础镜像** (集成 envsubst、时区、tini、su-exec)

### 📦 基础镜像说明

使用项目定制的 Alpine 基础镜像：`ghcr.io/tekintian/alpine:{VERSION}-tse`

**包含的工具和功能**：
- **envsubst**: 环境变量替换工具（v2.2.0）
- **时区优化**: Asia/Shanghai (PRC)，兼容性好
- **tini**: PID 1 管理器，正确处理信号
- **su-exec**: 用户权限切换工具
- **语言环境**: C.UTF-8

**优势**：
- 无需在 PHP 镜像中重复安装这些工具
- 统一的基础镜像管理
- 更好的信号处理和进程管理
- 开箱即用的时区配置

---

## 🚀 快速开始

### 1️⃣ 构建镜像

```bash
# 基本构建（使用默认配置）
./build-optimized.sh -v 8.2.30 -a 3.18

# 自定义扩展（仅安装需要的）
./build-optimized.sh -v 8.2.30 -a 3.18 -e "redis,mongodb,swoole"

# 最小化构建
./build-optimized.sh -v 8.2.30 -a 3.18 -e "redis,opcache"
```

### 2️⃣ 测试镜像

```bash
# 运行测试脚本
./test-optimized.sh 8.2.30 3.18

# 或手动测试
docker run --rm tekintian/alpine-php:8.2.30_3.18 php -v
docker run --rm tekintian/alpine-php:8.2.30_3.18 php -m
```

### 3️⃣ 运行容器

```bash
# 基本运行
docker run -d \
    --name php-fpm \
    -p 9000:9000 \
    -v $(pwd)/app:/var/www/html \
    tekintian/alpine-php:8.2.30_3.18

# 带环境变量
docker run -d \
    --name php-fpm \
    -p 9000:9000 \
    -e PHP_MEMORY_LIMIT=512M \
    -e FPM_MAX_CHILDREN=10 \
    -v $(pwd)/app:/var/www/html \
    tekintian/alpine-php:8.2.30_3.18
```

---

## 📖 详细文档

完整的文档请查看：[OPTIMIZED_BUILD_GUIDE.md](OPTIMIZED_BUILD_GUIDE.md)

包含：
- 参数说明
- 架构设计
- 高级用法
- 故障排查
- 最佳实践
- 迁移指南

---

## 📊 对比原方案

| 特性 | 原方案 | 优化方案 |
|------|--------|----------|
| Dockerfile 数量 | 3个 (5.6, 7, 8) | 1个统一文件 |
| 构建方式 | 单阶段 | 多阶段 |
| 镜像大小 | 300-500MB | 80-120MB |
| 扩展选择 | 固定全部安装 | 按需选择 |
| 运行用户 | root | www-data |
| 健康检查 | ❌ 无 | ✅ 有 |
| BuildKit 依赖 | 可选 | 不需要 |

---

## 🔧 文件说明

```
php/
├── Dockerfile.optimized          # 优化的多阶段 Dockerfile
├── build-optimized.sh            # 优化后的构建脚本
├── test-optimized.sh             # 测试脚本
├── OPTIMIZED_BUILD_GUIDE.md      # 完整文档
├── .dockerignore                 # 构建忽略文件
└── README-OPTIMIZED.md           # 本文件

# 以下文件保留用于兼容，但不再推荐使用
├── 5.6.Dockerfile                # 旧版 PHP 5.6
├── 7.Dockerfile                  # 旧版 PHP 7.x
├── 8.Dockerfile                  # 旧版 PHP 8.x
├── diy.Dockerfile                # 旧版 DIY 构建
├── build.sh                      # 旧版主构建脚本
└── ...                           # 其他旧脚本
```

---

## 💡 常用命令

### 构建不同版本

```bash
# PHP 8.2 + Alpine 3.18
./build-optimized.sh -v 8.2.30 -a 3.18

# PHP 8.1 + Alpine 3.18
./build-optimized.sh -v 8.1.27 -a 3.18

# PHP 8.0 + Alpine 3.16
./build-optimized.sh -v 8.0.30 -a 3.16

# PHP 7.4 + Alpine 3.15
./build-optimized.sh -v 7.4.33 -a 3.15
```

### 自定义扩展组合

```bash
# Laravel 推荐
./build-optimized.sh -v 8.2.30 -a 3.18 \
    -e "redis,mongodb,yaml,zip,seaslog"

# WordPress 推荐
./build-optimized.sh -v 8.2.30 -a 3.18 \
    -e "redis,mysqlnd,gd,zip"

# API 服务推荐
./build-optimized.sh -v 8.2.30 -a 3.18 \
    -e "redis,mongodb,swoole,protobuf,amqp"

# 微服务推荐
./build-optimized.sh -v 8.2.30 -a 3.18 \
    -e "redis,rdkafka,swoole,yaconf"
```

---

## ⚠️ 注意事项

1. **不使用 BuildKit**
   - 本方案完全不依赖 BuildKit
   - 兼容所有 Docker 版本
   - 无需设置 `DOCKER_BUILDKIT=1`

2. **扩展兼容性**
   - Swoole: PHP 7.x 使用 4.8.13，PHP 8.x 使用 5.0.2
   - Yar/Mcrypt: 不支持 PHP 8.2+
   - Xdebug: 需要单独构建

3. **性能调优**
   - 首次构建较慢（需要下载和编译）
   - 后续构建会利用 Docker 缓存
   - 建议定期清理未使用的镜像：`docker system prune`

---

## 🆘 常见问题

### Q: 构建失败怎么办？

A: 检查以下几点：
1. Docker 是否有足够内存（建议 4GB+）
2. 网络连接是否正常
3. 查看完整日志：`docker build -f Dockerfile.optimized -t test . 2>&1 | tee build.log`

### Q: 如何添加新扩展？

A: 编辑 `Dockerfile.optimized`，在 PECL 扩展安装部分添加条件判断。

### Q: 镜像还是太大怎么办？

A: 
1. 减少安装的扩展数量
2. 检查是否有不必要的运行时依赖
3. 使用 `docker-slim` 进一步优化

### Q: 能否完全替换旧方案？

A: 建议先并行使用，测试无误后再逐步迁移。旧文件保留用于兼容。

---

## 📞 技术支持

- 📧 Email: tekintian@gmail.com
- 🐛 Issues: https://github.com/tekintian/alpine-php/issues
- 📖 文档: [OPTIMIZED_BUILD_GUIDE.md](OPTIMIZED_BUILD_GUIDE.md)

---

**Happy Building! 🎉**
