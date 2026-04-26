# 定制基础镜像使用说明

## 📦 基础镜像介绍

PHP 优化构建方案使用项目定制的 Alpine 基础镜像，而非官方 `alpine` 镜像。

### 镜像地址

```
ghcr.io/tekintian/alpine:{VERSION}-tse
```

**示例**：
- `ghcr.io/tekintian/alpine:3.18-tse`
- `ghcr.io/tekintian/alpine:3.17-tse`
- `ghcr.io/tekintian/alpine:3.16-tse`

---

## ✨ 包含的工具和功能

### 1. envsubst (v2.2.0)

**用途**: 环境变量替换工具

**示例**：
```bash
# 在配置文件中使用变量
echo "server_name=${SERVER_NAME};" > /etc/nginx/conf.d/default.conf

# 运行时替换
envsubst < /etc/nginx/conf.d/default.conf.template > /etc/nginx/conf.d/default.conf
```

**优势**: 
- 支持模板化配置
- 容器启动时动态生成配置
- 无需额外的脚本处理

### 2. 时区优化 (Asia/Shanghai)

**配置**:
- 默认时区: `Asia/Shanghai` (PRC)
- 兼容路径: `/usr/share/zoneinfo/PRC` → `Asia/Shanghai`
- 环境变量: `TZ=Asia/Shanghai`

**优势**:
- 开箱即用的中国时区
- 日志时间正确
- 与北京时间一致

**验证**：
```bash
docker run --rm ghcr.io/tekintian/alpine:3.18-tse date
# 输出: Mon Jan XX HH:MM:SS CST 2024
```

### 3. tini (PID 1 Manager)

**用途**: 轻量级的 init 系统，作为容器的 PID 1 进程

**功能**:
- 正确处理信号转发（SIGTERM, SIGINT 等）
- 清理僵尸进程
- 确保应用正确接收停止信号

**使用方式**：
```dockerfile
# Dockerfile.optimized 中已配置
ENTRYPOINT ["tini", "--", "/usr/local/bin/docker-php-entrypoint"]
CMD ["php-fpm"]
```

**优势**:
- PHP-FPM 能正确响应 `docker stop`
- 避免僵尸进程累积
- 符合容器最佳实践

### 4. su-exec (User Switching)

**用途**: 轻量级的用户切换工具（比 gosu 更小）

**使用场景**：
```bash
# 以指定用户执行命令
su-exec www-data php-fpm

# 在 entrypoint 脚本中使用
exec su-exec "$USER" "$@"
```

**优势**:
- 比 `gosu` 更小（~10KB vs ~1MB）
- 无依赖，静态编译
- 适合 Alpine 环境

### 5. 语言环境 (C.UTF-8)

**配置**:
```dockerfile
ENV LANG=C.UTF-8 \
    LANGUAGE=C.UTF-8 \
    LC_ALL=C.UTF-8
```

**优势**:
- 正确的 Unicode 支持
- 避免中文乱码
- 兼容大多数应用

---

## 🔧 在 PHP 镜像中的使用

### Dockerfile 示例

```dockerfile
ARG ALPINE_VERSION=3.18
FROM ghcr.io/tekintian/alpine:${ALPINE_VERSION}-tse AS base

# 基础镜像已包含：
# - tini (无需重复安装)
# - envsubst (可用于配置模板)
# - 时区 Asia/Shanghai (已设置)
# - su-exec (可用于权限切换)

# 只需安装 PHP 相关依赖
RUN apk add --no-cache \
    curl openssl \
    freetype libpng libjpeg-turbo \
    # ... 其他依赖
```

### 配置模板示例

创建 `php-fpm.conf.template`：

```ini
[www]
listen = ${PHP_FPM_LISTEN:-9000}
pm = ${FPMCONF_PM:-dynamic}
pm.max_children = ${FPMCONF_PM__MAX_CHILDREN:-16}
pm.start_servers = ${FPMCONF_PM__START_SERVERS:-4}
```

在 entrypoint 脚本中使用：

```bash
#!/bin/sh
# docker-php-entrypoint

# 替换配置模板中的变量
if [ -f /usr/local/etc/php-fpm.conf.template ]; then
    envsubst < /usr/local/etc/php-fpm.conf.template > /usr/local/etc/php-fpm.conf
fi

# 启动 PHP-FPM
exec tini -- php-fpm
```

### 运行容器

```bash
docker run -d \
    -e PHP_FPM_LISTEN=9000 \
    -e FPMCONF_PM=dynamic \
    -e FPMCONF_PM__MAX_CHILDREN=20 \
    -v $(pwd)/config:/usr/local/etc/php-fpm.d \
    tekintian/alpine-php:8.2.30_3.18
```

---

## 🆚 与官方 Alpine 对比

| 特性 | 官方 alpine | 定制 alpine-tse |
|------|-------------|----------------|
| **大小** | ~5.6MB | ~8.5MB |
| **envsubst** | ❌ 需手动安装 | ✅ 内置 |
| **时区** | ❌ 需安装 tzdata | ✅ 内置 (Asia/Shanghai) |
| **tini** | ❌ 需手动安装 | ✅ 内置 |
| **su-exec** | ❌ 需手动安装 | ✅ 内置 |
| **语言环境** | POSIX | C.UTF-8 |
| **信号处理** | 需自行处理 | ✅ tini 自动处理 |
| **维护成本** | 每个镜像单独配置 | 统一基础镜像 |

**总体优势**：
- 虽然基础镜像稍大 (~3MB)，但避免了在每个应用镜像中重复安装
- 对于 PHP 镜像（最终 80-120MB），这 3MB 的开销可以忽略不计
- 统一的基础镜像更容易维护和更新

---

## 📊 实际效果

### 镜像层分析

```bash
# 查看基础镜像层
docker history ghcr.io/tekintian/alpine:3.18-tse

# 输出示例：
# IMAGE          CREATED       SIZE
# xxx            2 days ago    8.5MB    # 最终镜像
# yyy            2 days ago    3.2MB    # envsubst + tzdata
# zzz            2 days ago    5.6MB    # alpine:3.18
```

### PHP 镜像层分析

```bash
docker history tekintian/alpine-php:8.2.30_3.18

# 输出示例：
# IMAGE          CREATED       SIZE
# aaa            1 hour ago    95MB     # 最终镜像
# bbb            1 hour ago    85MB     # PHP + 扩展
# ccc            2 days ago    8.5MB    # 基础镜像 (alpine-tse)
```

**关键点**：
- 基础镜像只占用 8.5MB
- 如果使用官方 alpine + 手动安装这些工具，也需要 ~8-10MB
- 但需要额外的维护工作和潜在的兼容性问题

---

## 🔄 更新基础镜像

当基础镜像更新时（例如安全补丁）：

```bash
# 1. 拉取最新基础镜像
docker pull ghcr.io/tekintian/alpine:3.18-tse

# 2. 重新构建 PHP 镜像（无缓存）
docker build --no-cache \
    -f Dockerfile.optimized \
    -t tekintian/alpine-php:8.2.30_3.18 \
    --build-arg ALPINE_VERSION=3.18 \
    --build-arg PHP_VERSION=8.2.30 \
    .

# 3. 测试新镜像
./test-optimized.sh 8.2.30 3.18
```

---

## 🐛 故障排查

### 问题 1: 找不到基础镜像

**错误**：
```
pull access denied for ghcr.io/tekintian/alpine
```

**解决**：
```bash
# 检查网络连接
curl -I https://ghcr.io

# 登录 GHCR（如果需要）
echo $GITHUB_TOKEN | docker login ghcr.io -u USERNAME --password-stdin

# 或检查镜像名称是否正确
docker pull ghcr.io/tekintian/alpine:3.18-tse
```

### 问题 2: 时区不正确

**检查**：
```bash
docker run --rm image date
```

**解决**：
基础镜像已设置 `TZ=Asia/Shanghai`，如果仍不正确：

```bash
# 运行时覆盖
docker run -e TZ=Asia/Shanghai image date

# 或在 Dockerfile 中确认
RUN ls -la /etc/localtime
# 应指向: /usr/share/zoneinfo/Asia/Shanghai
```

### 问题 3: tini 未生效

**检查**：
```bash
docker run --rm image ps aux
# PID 1 应该是 tini
```

**解决**：
确认 ENTRYPOINT 配置正确：

```dockerfile
ENTRYPOINT ["tini", "--", "/usr/local/bin/docker-php-entrypoint"]
```

注意：必须使用 JSON 数组格式，不能用 shell 格式。

---

## 💡 最佳实践

### 1. 使用配置模板

```dockerfile
# 复制模板文件
COPY config/*.template /usr/local/etc/

# 在 entrypoint 中替换
RUN chmod +x /usr/local/bin/docker-php-entrypoint
```

### 2. 利用 tini 的信号处理

```bash
# 不要这样做（会阻止信号传递）
CMD php-fpm & wait

# 要这样做（让 tini 管理）
CMD ["php-fpm"]
```

### 3. 使用 su-exec 切换用户

```bash
#!/bin/sh
# entrypoint.sh

# 如果需要以特定用户运行
if [ "$(id -u)" = "0" ]; then
    exec su-exec www-data "$@"
else
    exec "$@"
fi
```

### 4. 环境变量优先级

```bash
# 1. Dockerfile 中的 ENV（最低优先级）
ENV PHP_MEMORY_LIMIT=128M

# 2. docker run -e（中等优先级）
docker run -e PHP_MEMORY_LIMIT=256M ...

# 3. docker-compose.yml（最高优先级）
environment:
  PHP_MEMORY_LIMIT: 512M
```

---

## 📚 相关资源

- **基础镜像仓库**: https://github.com/tekintian/alpine
- **envsubst 项目**: https://github.com/tekintian/envsubst
- **tini 项目**: https://github.com/krallin/tini
- **su-exec 项目**: https://github.com/ncopa/su-exec

---

## 🎯 总结

使用定制基础镜像的优势：

1. ✅ **统一管理**: 所有 Alpine 应用共享相同基础
2. ✅ **减少重复**: 避免在每个镜像中安装相同工具
3. ✅ **更好实践**: tini 确保正确的信号处理
4. ✅ **开箱即用**: 时区、语言环境已配置
5. ✅ **易于维护**: 基础镜像更新，所有应用受益

**推荐**: 所有基于 Alpine 的项目都应使用此定制基础镜像。
