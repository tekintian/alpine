# PHP-FPM Bin 脚本说明

## 📋 概述

`php-fpm-bin/` 目录包含 PHP Docker 镜像所需的辅助脚本，这些脚本源自官方 PHP Docker 镜像，用于管理 PHP 扩展和配置。

---

## 📁 文件列表

| 文件 | 大小 | 用途 |
|------|------|------|
| `docker-php-entrypoint` | 10.8KB | 容器入口点脚本 |
| `docker-php-source` | 0.7KB | PHP 源码管理 |
| `docker-php-ext-enable` | 1.3KB | 启用 PHP 扩展 |
| `docker-php-ext-disable` | 0.5KB | 禁用 PHP 扩展 |
| `docker-php-ext-install` | 1.3KB | 编译安装 PHP 扩展 |

---

## 🔧 脚本详细说明

### 1. docker-php-entrypoint

**用途**: 容器启动时的入口点脚本

**功能**:
- 自动检测系统资源（内存、CPU）
- 根据应用场景自动计算 PHP-FPM 配置
- 支持环境变量动态配置 PHP 和 FPM
- 处理 PHPINI_*、FPMCONF_*、SEASLOG_*、XDEBUG_* 等环境变量
- 支持 APK 镜像源配置

**环境变量支持**:

#### PHP 配置 (PHPINI_*)
```bash
# 单级配置: PHPINI_MEMORY_LIMIT=256M → memory_limit = 256M
# 多级配置: PHPINI_SESSION__UPLOAD_PROGRESS__NAME=xxx → session.upload_progress.name = xxx

docker run -e PHPINI_MEMORY_LIMIT=256M \
           -e PHPINI_MAX_EXECUTION_TIME=30 \
           image
```

#### FPM 配置 (FPMCONF_*)
```bash
# pm = dynamic
# pm.max_children = 16
# pm.start_servers = 4
# pm.min_spare_servers = 2
# pm.max_spare_servers = 6

docker run -e FPMCONF_PM=dynamic \
           -e FPMCONF_PM__MAX_CHILDREN=20 \
           image
```

#### 自动计算模式
```bash
# 根据系统资源自动计算 FPM 配置
docker run -e AUTO_FPMCONF=Y \
           -e PHP_SCENE=IO \
           image
```

**使用场景**:
- Laravel 应用部署
- WordPress 站点运行
- API 服务容器化
- 需要动态配置的 PHP 应用

---

### 2. docker-php-source

**用途**: 管理 PHP 源代码（提取和清理）

**命令**:
```bash
# 提取 PHP 源码
docker-php-source extract

# 删除 PHP 源码
docker-php-source delete
```

**使用场景**:
- 编译内置扩展前需要提取源码
- 构建完成后清理源码减小镜像体积

**示例**:
```dockerfile
RUN docker-php-source extract && \
    cd /usr/src/php/ext/gd && \
    phpize && \
    ./configure && \
    make && make install && \
    docker-php-source delete
```

---

### 3. docker-php-ext-enable

**用途**: 启用已安装的 PHP 扩展

**命令**:
```bash
# 启用单个扩展
docker-php-ext-enable redis

# 启用多个扩展
docker-php-ext-enable redis mongodb yaml

# 自定义 ini 文件名
docker-php-ext-enable --ini-name 0-apc.ini apcu
```

**工作原理**:
在 `/usr/local/etc/php/conf.d/` 目录下创建 `docker-php-ext-{ext}.ini` 文件，内容为：
```ini
extension={ext}.so
```

**使用场景**:
- PECL 安装扩展后启用
- 条件性启用扩展
- 动态启用/禁用扩展

**示例**:
```dockerfile
RUN pecl install redis && \
    docker-php-ext-enable redis

RUN if [ "$ENABLE_MONGODB" = "yes" ]; then \
        pecl install mongodb && \
        docker-php-ext-enable mongodb; \
    fi
```

---

### 4. docker-php-ext-disable

**用途**: 禁用已启用的 PHP 扩展

**命令**:
```bash
# 禁用单个扩展
docker-php-ext-disable redis

# 禁用多个扩展
docker-php-ext-disable redis mongodb
```

**工作原理**:
删除 `/usr/local/etc/php/conf.d/docker-php-ext-{ext}.ini` 文件

**使用场景**:
- 临时禁用扩展进行调试
- 根据不同环境启用不同扩展
- 移除不需要的扩展

**示例**:
```dockerfile
# 开发环境启用 Xdebug，生产环境禁用
RUN if [ "$ENVIRONMENT" = "production" ]; then \
        docker-php-ext-disable xdebug; \
    fi
```

---

### 5. docker-php-ext-install

**用途**: 从源码编译安装 PHP 内置扩展

**命令**:
```bash
# 安装单个扩展
docker-php-ext-install gd

# 安装多个扩展
docker-php-ext-install pdo_mysql mysqli

# 指定并行任务数
docker-php-ext-install -j$(nproc) gd

# 传递 configure 参数
docker-php-ext-install --configure-flags="--with-jpeg" gd
```

**工作原理**:
1. 进入扩展源码目录 `/usr/src/php/ext/{ext}`
2. 执行 `phpize`
3. 执行 `./configure`
4. 执行 `make && make install`
5. 自动启用扩展

**使用场景**:
- 安装 PHP 内置扩展（gd, pdo_mysql, mysqli 等）
- 需要自定义编译参数的扩展
- PECL 无法提供的扩展

**示例**:
```dockerfile
RUN docker-php-ext-install -j$(nproc) \
        pdo_mysql \
        mysqli \
        gd \
        exif

RUN docker-php-ext-install --configure-flags="--with-jpeg --with-freetype" gd
```

---

## 🔄 工作流程

### 典型扩展安装流程

```dockerfile
# 1. 提取 PHP 源码（如果需要编译内置扩展）
RUN docker-php-source extract

# 2. 安装系统依赖
RUN apk add --no-cache libpng-dev libjpeg-turbo-dev

# 3. 编译安装内置扩展
RUN docker-php-ext-install -j$(nproc) gd

# 4. 安装 PECL 扩展
RUN pecl install redis && \
    docker-php-ext-enable redis

# 5. 清理源码
RUN docker-php-source delete
```

### 入口点脚本工作流程

```
容器启动
  ↓
docker-php-entrypoint 执行
  ↓
1. 更新 APK 镜像源（如果设置 APK_MIRROR）
  ↓
2. 创建工作目录并设置权限
  ↓
3. 计算或读取 FPM 配置
   - 如果 AUTO_FPMCONF=Y: 根据系统资源自动计算
   - 否则: 使用环境变量或默认值
  ↓
4. 处理环境变量
   - PHPINI_* → php.ini 配置
   - FPMCONF_* → www.conf 配置
   - SEASLOG_* → seaslog.ini 配置
   - XDEBUG_* → xdebug.ini 配置
  ↓
5. 启动 php-fpm
```

---

## 📊 自动计算 FPM 配置

当设置 `AUTO_FPMCONF=Y` 时，脚本会根据系统资源自动计算最优配置：

### 计算公式

#### IO 密集型应用 (`PHP_SCENE=IO`)
```
max_children = 可用内存(MB) / 30
min_spare_servers = max_children / 7
start_servers = (min_spare_servers + max_spare_servers) / 3
max_spare_servers = max_children - min_spare_servers - start_servers
```

#### CPU 密集型应用 (`PHP_SCENE=CPU`)
```
max_children = CPU核心数 * 2 + 2
min_spare_servers = max_children / 7
start_servers = (min_spare_servers + max_spare_servers) / 3
max_spare_servers = max_children - min_spare_servers - start_servers
```

### 示例

**512MB 内存，4核 CPU，IO 密集型**:
```
max_children = 512 / 30 ≈ 17
min_spare_servers = 17 / 7 ≈ 2
start_servers = (2 + 8) / 3 ≈ 3
max_spare_servers = 17 - 2 - 3 = 12
```

**2GB 内存，8核 CPU，CPU 密集型**:
```
max_children = 8 * 2 + 2 = 18
min_spare_servers = 18 / 7 ≈ 2
start_servers = (2 + 9) / 3 ≈ 3
max_spare_servers = 18 - 2 - 3 = 13
```

---

## 🎯 最佳实践

### 1. 使用环境变量配置

```yaml
# docker-compose.yml
services:
  php:
    image: tekintian/alpine-php:8.2.30_3.18
    environment:
      # PHP 配置
      PHPINI_MEMORY_LIMIT: 256M
      PHPINI_MAX_EXECUTION_TIME: 30
      PHPINI_POST_MAX_SIZE: 50M
      PHPINI_UPLOAD_MAX_FILESIZE: 50M
      
      # FPM 配置
      AUTO_FPMCONF: "Y"
      PHP_SCENE: IO
      
      # SeasLog 配置
      SEASLOG_REMOTE_HOST: 192.168.1.100
      SEASLOG_REMOTE_PORT: 514
```

### 2. 按需启用扩展

```dockerfile
# 基础扩展（总是安装）
RUN pecl install redis && \
    docker-php-ext-enable redis

# 可选扩展（根据构建参数）
ARG ENABLE_MONGODB=no
RUN if [ "$ENABLE_MONGODB" = "yes" ]; then \
        pecl install mongodb && \
        docker-php-ext-enable mongodb; \
    fi
```

### 3. 多阶段构建中清理

```dockerfile
FROM builder AS runtime

# 只复制必要的文件
COPY --from=builder /usr/local /usr/local
COPY --from=builder /usr/lib /usr/lib
COPY php-fpm-bin/ /usr/local/bin/

# 确保脚本有执行权限
RUN chmod +x /usr/local/bin/docker-php-*
```

### 4. 健康检查配合

```dockerfile
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
    CMD php-fpm -t || exit 1
```

---

## ⚠️ 注意事项

### 1. 脚本执行权限

确保所有脚本都有执行权限：
```bash
chmod +x php-fpm-bin/*
```

### 2. 环境变量命名

- 使用 `PHPINI_` 前缀配置 php.ini
- 使用 `FPMCONF_` 前缀配置 php-fpm.conf
- 双下划线 `__` 转换为点 `.`（用于多级配置）
- 单下划线 `_` 转换为点 `.`（用于一级配置后的分隔）

### 3. 扩展冲突

避免同时启用冲突的扩展：
```bash
# ❌ 错误：opcache 和 zend_optimizer++ 冲突
docker-php-ext-enable opcache zend_optimizer++

# ✅ 正确：只启用一个
docker-php-ext-enable opcache
```

### 4. 内存限制

确保 `memory_limit` 与 FPM 配置匹配：
```
max_children * memory_limit < 可用内存 * 0.8
```

例如：512MB 内存，max_children=16，则 memory_limit 应 ≤ 25MB

---

## 🔍 故障排查

### 问题 1: 扩展未生效

**检查**:
```bash
# 查看已加载的扩展
docker exec container php -m

# 查看 ini 文件
docker exec container ls -la /usr/local/etc/php/conf.d/

# 查看扩展文件
docker exec container ls -la /usr/local/lib/php/extensions/*/
```

**解决**:
```bash
# 重新启用扩展
docker exec container docker-php-ext-enable redis

# 重启容器
docker restart container
```

### 问题 2: FPM 配置未生效

**检查**:
```bash
# 查看 FPM 配置
docker exec container cat /usr/local/etc/php-fpm.d/www.conf

# 查看环境变量
docker exec container env | grep FPMCONF
```

**解决**:
```bash
# 手动修改配置
docker exec container sed -i 's/pm.max_children = .*/pm.max_children = 20/' \
    /usr/local/etc/php-fpm.d/www.conf

# 重启 FPM
docker exec container kill -USR2 1
```

### 问题 3: 入口点脚本错误

**检查日志**:
```bash
docker logs container
```

**常见错误**:
- 权限问题：确保 `/var/log/php` 可写
- 配置语法错误：检查环境变量格式
- 缺少依赖：确保安装了必要的库

---

## 📚 相关资源

- **官方 PHP Docker**: https://github.com/docker-library/php
- **PHP-FPM 配置**: https://www.php.net/manual/zh/install.fpm.configuration.php
- **PECL 扩展**: https://pecl.php.net/

---

## ✅ 总结

`php-fpm-bin/` 目录提供了完整的 PHP Docker 管理工具集：

✅ **自动化配置**: 根据系统资源自动优化  
✅ **灵活扩展**: 轻松启用/禁用/安装扩展  
✅ **环境变量驱动**: 无需修改镜像即可调整配置  
✅ **生产就绪**: 经过验证的稳定脚本  

**状态**: ✅ 已集成到 Dockerfile.optimized  
**版本**: 基于官方 PHP Docker 镜像脚本  
**兼容性**: 兼容 PHP 7.x 和 8.x
