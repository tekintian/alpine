# envsubst 模板使用示例

## 🚀 快速开始

### 1. 基本用法

```bash
# 使用默认配置运行
docker run -d tekintian/alpine-php:8.2.15_3.18

# 自定义内存限制
docker run -d \
    -e PHPINI_MEMORY_LIMIT=256M \
    tekintian/alpine-php:8.2.15_3.18

# 启用 Opcache
docker run -d \
    -e OPCACHE_ENABLE=1 \
    -e OPCACHE_MEMORY_CONSUMPTION=256 \
    tekintian/alpine-php:8.2.15_3.18

# 启用 Xdebug（开发环境）
docker run -d \
    -e XDEBUG_ENABLE=on \
    -e XDEBUG_MODE=debug \
    -e XDEBUG_CLIENT_HOST=host.docker.internal \
    tekintian/alpine-php:8.2.15_3.18
```

### 2. 完整配置示例

```yaml
# docker-compose.yml
version: '3.8'

services:
  php:
    image: tekintian/alpine-php:8.2.15_3.18
    environment:
      # PHP 基础配置
      PHPINI_MEMORY_LIMIT: 256M
      PHPINI_MAX_EXECUTION_TIME: 60
      PHPINI_POST_MAX_SIZE: 50M
      PHPINI_UPLOAD_MAX_FILESIZE: 50M
      PHPINI_DATE__TIMEZONE: Asia/Shanghai
      
      # Session 配置
      PHPINI_SESSION__SAVE_HANDLER: redis
      PHPINI_SESSION__SAVE_PATH: "tcp://redis:6379"
      
      # Opcache 配置
      OPCACHE_ENABLE: 1
      OPCACHE_MEMORY_CONSUMPTION: 256
      OPCACHE_MAX_ACCELERATED_FILES: 20000
      OPCACHE_VALIDATE_TIMESTAMPS: 0  # 生产环境关闭
      
      # FPM 配置
      AUTO_FPMCONF: "Y"
      PHP_SCENE: IO
      
      # 慢日志
      FPMCONF_SLOWLOG_ENABLE: 1
      FPMCONF_REQUEST_SLOWLOG_TIMEOUT: 10s
      
      # 状态页面
      FPMCONF_STATUS_ENABLE: 1
      
      # SeasLog 远程日志
      SEASLOG_REMOTE_ENABLE: 1
      SEASLOG_REMOTE_HOST: 192.168.1.100
      SEASLOG_REMOTE_PORT: 514
    volumes:
      - ./www:/var/www/html
      - ./logs/php:/var/log/php
    ports:
      - "9000:9000"
```

---

## 📋 环境变量参考

### PHP 配置 (PHPINI_*)

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `PHPINI_MEMORY_LIMIT` | 128M | 内存限制 |
| `PHPINI_MAX_EXECUTION_TIME` | 30 | 最大执行时间（秒） |
| `PHPINI_MAX_INPUT_TIME` | 60 | 最大输入时间（秒） |
| `PHPINI_POST_MAX_SIZE` | 8M | POST 数据最大大小 |
| `PHPINI_UPLOAD_MAX_FILESIZE` | 2M | 上传文件最大大小 |
| `PHPINI_DATE__TIMEZONE` | Asia/Shanghai | 时区 |
| `PHPINI_DISPLAY_ERRORS` | Off | 显示错误 |
| `PHPINI_LOG_ERRORS` | On | 记录错误 |
| `PHPINI_ERROR_LOG` | /var/log/php/php-errors.log | 错误日志路径 |

**注意**: 双下划线 `__` 会被转换为点 `.`，用于多级配置。

例如：`PHPINI_SESSION__SAVE_HANDLER` → `session.save_handler`

### Opcache 配置

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `OPCACHE_ENABLE` | (未设置) | 启用 Opcache（设为 1 启用） |
| `OPCACHE_MEMORY_CONSUMPTION` | 128 | Opcache 内存（MB） |
| `OPCACHE_MAX_ACCELERATED_FILES` | 10000 | 最大缓存文件数 |
| `OPCACHE_REVALIDATE_FREQ` | 2 | 重新验证频率（秒） |
| `OPCACHE_VALIDATE_TIMESTAMPS` | 1 | 验证时间戳（生产环境设为 0） |

### XDebug 配置

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `XDEBUG_ENABLE` | (未设置) | 启用 Xdebug（设为 on/yes/1 启用） |
| `XDEBUG_MODE` | develop | Xdebug 模式 |
| `XDEBUG_CLIENT_HOST` | host.docker.internal | IDE 主机 |
| `XDEBUG_CLIENT_PORT` | 9003 | IDE 端口 |
| `XDEBUG_IDEKEY` | docker | IDE Key |

### FPM 配置 (FPMCONF_*)

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `FPMCONF_LISTEN` | 9000 | 监听端口 |
| `FPMCONF_PM` | dynamic | 进程管理器模式 |
| `FPMCONF_PM__MAX_CHILDREN` | 16 | 最大子进程数 |
| `FPMCONF_PM__START_SERVERS` | 4 | 启动服务器数 |
| `FPMCONF_PM__MIN_SPARE_SERVERS` | 2 | 最小空闲服务器 |
| `FPMCONF_PM__MAX_SPARE_SERVERS` | 6 | 最大空闲服务器 |
| `FPMCONF_SLOWLOG_ENABLE` | (未设置) | 启用慢日志 |
| `FPMCONF_STATUS_ENABLE` | (未设置) | 启用状态页面 |

---

## 🎯 实际场景示例

### 场景 1: Laravel 应用

```yaml
services:
  php:
    image: tekintian/alpine-php:8.2.15_3.18
    environment:
      # Laravel 推荐配置
      PHPINI_MEMORY_LIMIT: 256M
      PHPINI_MAX_EXECUTION_TIME: 120
      PHPINI_POST_MAX_SIZE: 100M
      PHPINI_UPLOAD_MAX_FILESIZE: 100M
      
      # Opcache（生产环境）
      OPCACHE_ENABLE: 1
      OPCACHE_MEMORY_CONSUMPTION: 256
      OPCACHE_VALIDATE_TIMESTAMPS: 0
      
      # FPM 自动计算
      AUTO_FPMCONF: "Y"
      PHP_SCENE: IO
    volumes:
      - ./laravel-app:/var/www/html
```

### 场景 2: WordPress 站点

```yaml
services:
  php:
    image: tekintian/alpine-php:8.2.15_3.18
    environment:
      # WordPress 推荐配置
      PHPINI_MEMORY_LIMIT: 512M
      PHPINI_MAX_EXECUTION_TIME: 300
      PHPINI_POST_MAX_SIZE: 64M
      PHPINI_UPLOAD_MAX_FILESIZE: 64M
      PHPINI_MAX_FILE_UPLOADS: 20
      
      # Session 使用 Redis
      PHPINI_SESSION__SAVE_HANDLER: redis
      PHPINI_SESSION__SAVE_PATH: "tcp://redis:6379?auth=password"
      
      # FPM 配置
      FPMCONF_PM: dynamic
      FPMCONF_PM__MAX_CHILDREN: 50
      FPMCONF_PM__START_SERVERS: 10
      FPMCONF_PM__MIN_SPARE_SERVERS: 5
      FPMCONF_PM__MAX_SPARE_SERVERS: 15
```

### 场景 3: API 服务（高性能）

```yaml
services:
  php:
    image: tekintian/alpine-php:8.2.15_3.18
    environment:
      # API 优化配置
      PHPINI_MEMORY_LIMIT: 128M
      PHPINI_MAX_EXECUTION_TIME: 30
      PHPINI_EXPOSE_PHP: Off
      
      # Opcache 优化
      OPCACHE_ENABLE: 1
      OPCACHE_MEMORY_CONSUMPTION: 512
      OPCACHE_MAX_ACCELERATED_FILES: 50000
      OPCACHE_REVALIDATE_FREQ: 0
      OPCACHE_VALIDATE_TIMESTAMPS: 0
      
      # FPM 高并发
      AUTO_FPMCONF: "Y"
      PHP_SCENE: CPU
      
      # 禁用不必要的功能
      FPMCONF_ACCESS_LOG_ENABLE: 0
      FPMCONF_SLOWLOG_ENABLE: 0
```

### 场景 4: 开发环境（带调试）

```yaml
services:
  php:
    image: tekintian/alpine-php:8.2.15_3.18
    environment:
      # 开发配置
      PHPINI_MEMORY_LIMIT: 512M
      PHPINI_DISPLAY_ERRORS: On
      PHPINI_DISPLAY_STARTUP_ERRORS: On
      PHPINI_ERROR_REPORTING: "E_ALL"
      
      # Xdebug 启用
      XDEBUG_ENABLE: on
      XDEBUG_MODE: debug,develop
      XDEBUG_START_WITH_REQUEST: yes
      XDEBUG_CLIENT_HOST: host.docker.internal
      XDEBUG_CLIENT_PORT: 9003
      XDEBUG_IDEKEY: VSCODE
      
      # 禁用 Opcache（开发环境）
      OPCACHE_ENABLE: 0
      
      # FPM 小配置
      FPMCONF_PM__MAX_CHILDREN: 5
      FPMCONF_PM__START_SERVERS: 2
    volumes:
      - ./src:/var/www/html
    ports:
      - "9000:9000"
      - "9003:9003"  # Xdebug 端口
```

---

## 🔧 高级用法

### 1. 条件启用功能

```bash
# 只在需要时启用慢日志
docker run -d \
    -e FPMCONF_SLOWLOG_ENABLE=yes \
    -e FPMCONF_REQUEST_SLOWLOG_TIMEOUT=10s \
    image

# 只在需要时启用状态页面
docker run -d \
    -e FPMCONF_STATUS_ENABLE=1 \
    image
```

### 2. 多行配置块

模板中使用 `\n` 实现多行配置：

```ini
${XDEBUG_ENABLE:+zend_extension=xdebug.so
xdebug.mode=${XDEBUG_MODE:-develop}
xdebug.client_host=${XDEBUG_CLIENT_HOST:-host.docker.internal}}
```

当 `XDEBUG_ENABLE=on` 时，会输出完整的三行配置；否则输出空。

### 3. 嵌套变量

```ini
${OPCACHE_ENABLE:+opcache.memory_consumption=${OPCACHE_MEMORY_CONSUMPTION:-128}}
```

- 如果 `OPCACHE_ENABLE` 为真，则输出 `opcache.memory_consumption={value}`
- 如果 `OPCACHE_MEMORY_CONSUMPTION` 未设置，使用默认值 128

### 4. 白名单模式（安全）

在 entrypoint 中使用白名单：

```bash
envsubst 'PHPINI_* FPMCONF_* OPCACHE_* XDEBUG_* SEASLOG_*' \
    < /usr/local/etc/templates/php.ini.template \
    > /usr/local/etc/php/php.ini
```

只允许指定前缀的变量被替换，提高安全性。

---

## 📊 配置验证

### 检查生成的配置

```bash
# 查看 php.ini
docker exec container cat /usr/local/etc/php/php.ini

# 查看 www.conf
docker exec container cat /usr/local/etc/php-fpm.d/www.conf

# 验证 PHP 配置语法
docker exec container php --ini

# 测试 FPM 配置
docker exec container php-fpm -t
```

### 调试模式

```bash
# 查看变量替换过程
docker run --rm \
    -e PHPINI_MEMORY_LIMIT=256M \
    -e DEBUG=1 \
    image cat /usr/local/etc/php/php.ini
```

---

## ⚠️ 注意事项

### 1. 特殊字符转义

如果变量值包含特殊字符，需要正确转义：

```bash
# ❌ 错误：$ 符号会被解析
export PHPINI_SESSION__SAVE_PATH="tcp://redis:6379?auth=$PASSWORD"

# ✅ 正确：转义 $ 符号
export PHPINI_SESSION__SAVE_PATH='tcp://redis:6379?auth=$PASSWORD'
```

### 2. 布尔值处理

envsubst 的真值判断：

```bash
# 真值：on/yes/y/true/t/1/enabled/enable（不区分大小写）
XDEBUG_ENABLE=on     # ✅ 真
XDEBUG_ENABLE=YES    # ✅ 真
XDEBUG_ENABLE=1      # ✅ 真

# 假值：其他所有值
XDEBUG_ENABLE=off    # ❌ 假
XDEBUG_ENABLE=0      # ❌ 假
XDEBUG_ENABLE=       # ❌ 假（空）
```

### 3. 变量命名规范

```bash
# ✅ 推荐：清晰的前缀和分隔
PHPINI_MEMORY_LIMIT=256M
FPMCONF_PM__MAX_CHILDREN=16

# ❌ 不推荐：容易混淆
MEMORY=256M
MAX_CHILDREN=16
```

### 4. 默认值的重要性

始终提供合理的默认值：

```ini
# ✅ 好：有默认值
memory_limit = ${PHPINI_MEMORY_LIMIT:-128M}

# ❌ 差：无默认值，可能导致配置错误
memory_limit = ${PHPINI_MEMORY_LIMIT}
```

---

## 🎓 最佳实践

### 1. 分层配置

```
templates/
├── base.ini.template         # 基础配置
├── development.ini.template  # 开发覆盖
└── production.ini.template   # 生产覆盖
```

```bash
# 合并配置
cat base.ini.template production.ini.template | \
    envsubst > php.ini
```

### 2. 环境变量文件

```bash
# .env 文件
PHPINI_MEMORY_LIMIT=256M
OPCACHE_ENABLE=1
FPMCONF_PM__MAX_CHILDREN=20

# 使用
docker run --env-file .env image
```

### 3. 配置验证脚本

```bash
#!/bin/sh
# validate-config.sh

echo "Validating PHP configuration..."

# 检查必需的环境变量
if [ -z "$PHPINI_MEMORY_LIMIT" ]; then
    echo "⚠️  Warning: PHPINI_MEMORY_LIMIT not set, using default"
fi

# 生成配置
envsubst < /usr/local/etc/templates/php.ini.template > /tmp/php.ini.test

# 验证语法
php -l /tmp/php.ini.test
if [ $? -eq 0 ]; then
    echo "✅ Configuration is valid"
else
    echo "❌ Configuration has errors"
    exit 1
fi
```

### 4. 监控和日志

```yaml
services:
  php:
    environment:
      # 启用访问日志
      FPMCONF_ACCESS_LOG_ENABLE: 1
      
      # 启用慢日志
      FPMCONF_SLOWLOG_ENABLE: 1
      FPMCONF_REQUEST_SLOWLOG_TIMEOUT: 5s
    volumes:
      - ./logs:/var/log/php
```

---

## 📚 相关文档

- **envsubst 完整文档**: [ENVSUBST_OPTIMIZATION.md](ENVSUBST_OPTIMIZATION.md)
- **模板文件**: `templates/*.template`
- **entrypoint 脚本**: `php-fpm-bin/docker-php-entrypoint`

---

## ✅ 总结

使用 envsubst 模板的优势：

1. ✅ **声明式配置**: 模板即文档，清晰易懂
2. ✅ **条件逻辑**: 强大的 `${VAR:+value}` 语法
3. ✅ **默认值**: 安全的 `${VAR:-default}` 语法
4. ✅ **简洁**: 从 100+ 行脚本减少到几行命令
5. ✅ **灵活**: 轻松切换开发和生产配置
6. ✅ **安全**: 支持白名单，防止意外替换

**推荐**: 所有新部署都应使用这种基于模板的配置方式！
