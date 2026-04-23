# Alpine MariaDB / MySQL

## 📋 说明

轻量级 MariaDB/MySQL 数据库服务器镜像，基于 Alpine Linux。

### 特性

- ✅ **MariaDB/MySQL**: 支持 MariaDB 10.x 和 MySQL 8.x
- ✅ **自动初始化**: 首次启动自动创建数据库和用户
- ✅ **数据持久化**: 支持 Docker Volume 持久化数据
- ✅ **健康检查**: 内置 HEALTHCHECK 监控
- ✅ **PRC 时区**: 默认中国时区配置
- ✅ **UTF-8**: 完整的 UTF-8mb4 语言环境
- ✅ **轻量级**: 基于 Alpine，最小化镜像体积
- ✅ **企业级**: 支持主从复制、备份恢复等
- ✅ **动态配置**: 通过环境变量灵活调整性能参数

---

## 🚀 快速开始

### 基本用法

```bash
docker run -d \
  --name mariadb \
  -e MYSQL_ROOT_PASSWORD=my-secret-pw \
  -v mariadb-data:/var/lib/mysql \
  -p 3306:3306 \
  tekintian/alpine:3.20-mariadb10.11
```

---

## 🔍 兼容性说明

### 支持的数据库版本

| 数据库 | 版本 | 状态 | 说明 |
|--------|------|------|------|
| **MariaDB** | 10.4 - 10.11 | ✅ 完全兼容 | 推荐使用 LTS 版本 |
| **MariaDB** | 11.0+ | ✅ 兼容 | 最新稳定版 |
| **MySQL** | 8.0.x | ✅ 完全兼容 | 使用 mysql8_entrypoint.sh |
| **MySQL** | 5.7.x | ⚠️ 部分兼容 | 建议使用 MariaDB 替代 |

---

### MySQL 8 特别说明

**入口脚本选择**:
- **MariaDB**: 使用 `docker-entrypoint.sh`（默认）
- **MySQL 8**: 使用 `mysql8_entrypoint.sh`

**主要区别**:
1. **密码设置方式**:
   - MariaDB: `ALTER USER ... IDENTIFIED BY` (兼容)
   - MySQL 8: `ALTER USER ... IDENTIFIED BY` (必须)
   - ❌ 已废弃: `SET PASSWORD ... = PASSWORD()` 

2. **系统用户**:
   - MariaDB: `mariadb.sys`, `mysql.sys`
   - MySQL 8: `mysql.sys`, `mysql.infoschema`

3. **认证插件**:
   - MariaDB: `mysql_native_password` (默认)
   - MySQL 8: `caching_sha2_password` (默认)

**使用 MySQL 8**:
```bash
docker run -d \
  --name mysql8 \
  -e MYSQL_ROOT_PASSWORD=secret \
  -v mysql8-data:/var/lib/mysql \
  -p 3306:3306 \
  tekintian/alpine:3.20-mysql8
```

---

### 连接数据库

```bash
# 使用 mysql 客户端
docker exec -it mariadb mysql -uroot -pmy-secret-pw

# 或从其他容器连接
docker run -it --rm \
  --link mariadb:mysql \
  tekintian/alpine:3.20-mariadb10.11 \
  mysql -hmysql -uroot -pmy-secret-pw
```

---

## 💡 环境变量

### 数据库初始化变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `MYSQL_ROOT_PASSWORD` | `admin888` | root 用户密码（必需） |
| `MYSQL_DATABASE` | `` | 自动创建的数据库名 |
| `MYSQL_USER` | `` | 自动创建的用户名 |
| `MYSQL_PASSWORD` | `` | 自动创建的用戶密码 |
| `MYSQL_ROOT_HOST` | `%` | root 用户允许的主机 |
| `MYSQL_INITDB_SKIP_TZINFO` | `` | 跳过时区信息导入 |

---

### 性能配置变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `INNODB_BUFFER_POOL_SIZE` | `256M` | InnoDB 缓冲池大小 |
| `INNODB_LOG_FILE_SIZE` | `64M` | InnoDB 日志文件大小 |
| `INNODB_LOG_BUFFER_SIZE` | `16M` | InnoDB 日志缓冲大小 |
| `MYSQL_MAX_CONNECTIONS` | `200` | 最大连接数 |
| `MYSQL_PORT` | `3306` | MySQL 端口 |
| `MYSQL_BIND_ADDRESS` | `0.0.0.0` | 绑定地址 |

---

### 完整配置变量列表

**网络设置**:
- `MYSQL_BIND_ADDRESS` - 绑定地址 (默认: 0.0.0.0)
- `MYSQL_PORT` - 端口 (默认: 3306)
- `MYSQL_MAX_CONNECTIONS` - 最大连接数 (默认: 200)
- `MYSQL_MAX_CONNECT_ERRORS` - 最大连接错误数 (默认: 1000000)
- `MYSQL_WAIT_TIMEOUT` - 等待超时 (默认: 600)
- `MYSQL_INTERACTIVE_TIMEOUT` - 交互超时 (默认: 600)

**InnoDB 优化**:
- `INNODB_BUFFER_POOL_SIZE` - 缓冲池大小 (默认: 256M)
- `INNODB_BUFFER_POOL_INSTANCES` - 缓冲池实例数 (默认: 1)
- `INNODB_LOG_FILE_SIZE` - 日志文件大小 (默认: 64M)
- `INNODB_LOG_BUFFER_SIZE` - 日志缓冲大小 (默认: 16M)
- `INNODB_FLUSH_LOG_AT_TRX_COMMIT` - 日志刷新策略 (默认: 2)
- `INNODB_FLUSH_METHOD` - 刷新方法 (默认: O_DIRECT)
- `INNODB_IO_CAPACITY` - IO 容量 (默认: 400)
- `INNODB_IO_CAPACITY_MAX` - 最大 IO 容量 (默认: 800)
- `INNODB_READ_IO_THREADS` - 读 IO 线程数 (默认: 4)
- `INNODB_WRITE_IO_THREADS` - 写 IO 线程数 (默认: 4)

**日志设置**:
- `MYSQL_SLOW_QUERY_LOG` - 慢查询日志 (默认: 1)
- `MYSQL_LONG_QUERY_TIME` - 慢查询阈值秒 (默认: 2)
- `MYSQL_LOG_ERROR` - 错误日志路径 (默认: /var/lib/mysql/error.log)

**主从复制**:
- `MYSQL_ENABLE_BINLOG` - 启用二进制日志 (默认: 0, 设置为 1 或 true 启用)
- `MYSQL_LOG_BIN` - 二进制日志文件前缀 (默认: mysql-bin)
- `MYSQL_BINLOG_FORMAT` - binlog 格式 (默认: ROW, 可选: STATEMENT, MIXED)
- `MYSQL_EXPIRE_LOGS_DAYS` - binlog 过期天数 (未设置则不限制)
- `MYSQL_MAX_BINLOG_SIZE` - 单个 binlog 文件最大大小 (未设置则不限制)
- `MYSQL_SYNC_BINLOG` - binlog 同步策略 (0=OS控制, 1=每次事务同步)

**其他优化**:
- `TMP_TABLE_SIZE` - 临时表大小 (默认: 32M)
- `MAX_HEAP_TABLE_SIZE` - 堆表大小 (默认: 32M)
- `SORT_BUFFER_SIZE` - 排序缓冲区 (默认: 2M)
- `JOIN_BUFFER_SIZE` - 连接缓冲区 (默认: 2M)
- `THREAD_CACHE_SIZE` - 线程缓存 (默认: 8)
- `TABLE_OPEN_CACHE` - 表缓存 (默认: 400)
- `PERFORMANCE_SCHEMA` - 性能模式 (默认: OFF)
- `MAX_ALLOWED_PACKET` - 最大数据包 (默认: 64M)

---

## 📊 使用示例

### 示例 1: 基本部署

```bash
docker run -d \
  --name mariadb \
  -e MYSQL_ROOT_PASSWORD=secret \
  -v $(pwd)/data:/var/lib/mysql \
  -p 3306:3306 \
  tekintian/alpine:3.20-mariadb10.11
```

---

### 示例 2: 创建数据库和用户

```bash
docker run -d \
  --name mariadb \
  -e MYSQL_ROOT_PASSWORD=root-pass \
  -e MYSQL_DATABASE=myapp \
  -e MYSQL_USER=appuser \
  -e MYSQL_PASSWORD=app-pass \
  -v mariadb-data:/var/lib/mysql \
  -p 3306:3306 \
  tekintian/alpine:3.20-mariadb10.11
```

**效果**:
- ✅ 创建数据库 `myapp`
- ✅ 创建用户 `appuser`（密码 `app-pass`）
- ✅ 授予 `appuser` 对 `myapp` 的完全权限

---

### 示例 3: Docker Compose

```yaml
version: '3.8'

services:
  db:
    image: tekintian/alpine:3.20-mariadb10.11
    container_name: mariadb
    environment:
      MYSQL_ROOT_PASSWORD: secret
      MYSQL_DATABASE: myapp
      MYSQL_USER: appuser
      MYSQL_PASSWORD: app-pass
    volumes:
      - mariadb-data:/var/lib/mysql
      - ./init-scripts:/docker-entrypoint-initdb.d
    ports:
      - "3306:3306"
    healthcheck:
      test: ["CMD", "mysqladmin", "ping", "-h", "localhost"]
      interval: 10s
      timeout: 5s
      retries: 5

  app:
    image: myapp:latest
    depends_on:
      db:
        condition: service_healthy
    environment:
      DB_HOST: db
      DB_USER: appuser
      DB_PASSWORD: app-pass
      DB_NAME: myapp

volumes:
  mariadb-data:
```

---

### 示例 4: 初始化脚本

创建 `init-scripts/01-init.sql`:

```sql
CREATE DATABASE IF NOT EXISTS testdb;
USE testdb;

CREATE TABLE users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(50) NOT NULL,
  email VARCHAR(100) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO users (username, email) VALUES
  ('admin', 'admin@example.com'),
  ('user1', 'user1@example.com');
```

**运行**:
```bash
docker run -d \
  --name mariadb \
  -e MYSQL_ROOT_PASSWORD=secret \
  -v $(pwd)/init-scripts:/docker-entrypoint-initdb.d \
  -v mariadb-data:/var/lib/mysql \
  tekintian/alpine:3.20-mariadb10.11
```

---

### 示例 5: 备份和恢复

**备份**:
```bash
docker exec mariadb mysqldump -uroot -psecret --all-databases > backup.sql
```

**恢复**:
```bash
docker exec -i mariadb mysql -uroot -psecret < backup.sql
```

---

## 🔧 高级配置

### 1. 使用环境变量优化配置

**根据内存动态调整**:
```bash
# 小内存环境 (512MB)
docker run -d \
  -e INNODB_BUFFER_POOL_SIZE=128M \
  -e INNODB_LOG_FILE_SIZE=32M \
  -e MYSQL_MAX_CONNECTIONS=100 \
  tekintian/alpine:3.20-mariadb10.11

# 中等内存环境 (2GB)
docker run -d \
  -e INNODB_BUFFER_POOL_SIZE=1G \
  -e INNODB_LOG_FILE_SIZE=128M \
  -e MYSQL_MAX_CONNECTIONS=300 \
  tekintian/alpine:3.20-mariadb10.11

# 大内存环境 (8GB+)
docker run -d \
  -e INNODB_BUFFER_POOL_SIZE=4G \
  -e INNODB_LOG_FILE_SIZE=256M \
  -e INNODB_IO_CAPACITY=1000 \
  -e INNODB_IO_CAPACITY_MAX=2000 \
  tekintian/alpine:3.20-mariadb10.11
```

---

### 2. 启用主从复制

**主库配置**:
```bash
docker run -d \
  --name mariadb-master \
  -e MYSQL_ROOT_PASSWORD=secret \
  -e MYSQL_ENABLE_BINLOG=1 \
  -e MYSQL_LOG_BIN=mysql-bin \
  -e MYSQL_BINLOG_FORMAT=ROW \
  -e MYSQL_EXPIRE_LOGS_DAYS=7 \
  -e MYSQL_SYNC_BINLOG=1 \
  -e MYSQL_SERVER_ID=1 \
  -v master-data:/var/lib/mysql \
  -p 3306:3306 \
  tekintian/alpine:3.20-mariadb10.11
```

**说明**：
- `MYSQL_ENABLE_BINLOG=1` - 必须设置为 1 或 true 才能启用二进制日志
- `MYSQL_BINLOG_FORMAT` - 推荐使用 ROW（行级复制）或 MIXED（混合格式）
- `MYSQL_EXPIRE_LOGS_DAYS` - 自动清理过期的 binlog，节省磁盘空间
- `MYSQL_SYNC_BINLOG=1` - 每次事务都同步到磁盘，最安全但性能略低

**从库配置**:
```bash
docker run -d \
  --name mariadb-slave \
  -e MYSQL_ROOT_PASSWORD=secret \
  -e MYSQL_SERVER_ID=2 \
  -v slave-data:/var/lib/mysql \
  -p 3307:3306 \
  --link mariadb-master:master \
  tekintian/alpine:3.20-mariadb10.11
```

---

### 3. 性能调优示例

**高并发场景**:
```bash
docker run -d \
  -e MYSQL_MAX_CONNECTIONS=500 \
  -e INNODB_BUFFER_POOL_SIZE=2G \
  -e THREAD_CACHE_SIZE=16 \
  -e TABLE_OPEN_CACHE=800 \
  -e INNODB_IO_CAPACITY=800 \
  -e INNODB_IO_CAPACITY_MAX=1600 \
  tekintian/alpine:3.20-mariadb10.11
```

**写入密集型**:
```bash
docker run -d \
  -e INNODB_FLUSH_LOG_AT_TRX_COMMIT=2 \
  -e INNODB_LOG_FILE_SIZE=128M \
  -e INNODB_LOG_BUFFER_SIZE=32M \
  -e INNODB_WRITE_IO_THREADS=8 \
  tekintian/alpine:3.20-mariadb10.11
```

**读取密集型**:
```bash
docker run -d \
  -e INNODB_READ_IO_THREADS=8 \
  -e QUERY_CACHE_TYPE=1 \
  -e QUERY_CACHE_SIZE=64M \
  -e SORT_BUFFER_SIZE=4M \
  -e JOIN_BUFFER_SIZE=4M \
  tekintian/alpine:3.20-mariadb10.11
```

---

### 4. 自定义配置文件

创建 `my-custom.cnf`:

```ini
[mysqld]
max_connections = 200
innodb_buffer_pool_size = 256M
query_cache_size = 32M
```

**挂载**:
```bash
docker run -d \
  -v $(pwd)/my-custom.cnf:/etc/mysql/conf.d/custom.cnf \
  tekintian/alpine:3.20-mariadb10.11
```

---

### 2. 性能优化

```bash
docker run -d \
  --name mariadb \
  -e MYSQL_ROOT_PASSWORD=secret \
  -v mariadb-data:/var/lib/mysql \
  --memory=2g \
  --cpus=2 \
  tekintian/alpine:3.20-mariadb10.11
```

---

### 3. 主从复制

**主库**:
```bash
docker run -d \
  --name mariadb-master \
  -e MYSQL_ROOT_PASSWORD=secret \
  -v master-data:/var/lib/mysql \
  -p 3306:3306 \
  tekintian/alpine:3.20-mariadb10.11 \
  mysqld --server-id=1 --log-bin=mysql-bin
```

**从库**:
```bash
docker run -d \
  --name mariadb-slave \
  -e MYSQL_ROOT_PASSWORD=secret \
  -v slave-data:/var/lib/mysql \
  -p 3307:3306 \
  --link mariadb-master:master \
  tekintian/alpine:3.20-mariadb10.11 \
  mysqld --server-id=2
```

---

## 📊 镜像标签

### MariaDB

**完整标签**:
```bash
tekintian/mariadb:10.11-alpine3.20
tekintian/mariadb:10.6-alpine3.20
tekintian/mariadb:10.11-alpine3.19
```

**简写标签** (最新 Alpine):
```bash
tekintian/mariadb:10.11    # 等同于 10.11-alpine3.20
tekintian/mariadb:10.6     # 等同于 10.6-alpine3.20
```

**latest 标签**:
```bash
tekintian/mariadb:latest   # 指向 10.11-alpine3.20
```

---

### MySQL

**完整标签**:
```bash
tekintian/mysql:8.0-alpine3.20
tekintian/mysql:8.0-alpine3.19
```

**简写标签** (最新 Alpine):
```bash
tekintian/mysql:8.0        # 等同于 8.0-alpine3.20
```

**latest 标签**:
```bash
tekintian/mysql:latest     # 指向 8.0-alpine3.20
```

---

## 🏗️ 构建镜像

### 单个版本构建

```bash
cd mariadb
./build.sh 3.20
```

**重要说明**：
- ⚠️ **MariaDB/MySQL 版本由 Alpine 版本决定**，不能单独指定
- Alpine 3.20 仓库中只有一个 MariaDB 版本（如 10.11.16）
- `build.sh` 的第二个参数（数据库版本）仅用于标签命名，不影响实际安装的版本
- 要使用不同的 MariaDB 版本，需要选择不同的 Alpine 版本

### 批量构建所有版本

使用 `all.sh` 脚本一键构建所有支持的版本：

```bash
# 构建所有 MariaDB 版本（版本由 Alpine 决定）
./all.sh

# 只显示将要构建的版本（不实际构建）
./all.sh --dry-run

# 遇到错误时继续构建其他版本
./all.sh --skip-errors
```

**选项说明**：
- `--dry-run`: 预览模式，只显示构建计划，不实际执行
- `--skip-errors`: 容错模式，某个版本失败后继续构建其他版本

**注意**：
- ⚠️ 不支持 `--mariadb-only` 或 `--mysql-only` 选项
- ⚠️ MariaDB/MySQL 版本完全由 Alpine 版本决定

**输出示例**：
```
=========================================
  Alpine MariaDB/MySQL 批量构建工具
=========================================

📖 Reading versions from versions.json...

=========================================
  构建计划
=========================================
[1] Building MariaDB 10.6.14 on Alpine 3.15...
✅ Success
[2] Building MariaDB 10.6.16 on Alpine 3.16...
✅ Success
...

=========================================
  构建完成
=========================================

总任务数: 9
成功: 9
耗时: XXX 秒

✅ 所有版本构建成功！
```

---

## 🔄 自动更新版本表

### 配置文件

项目使用两种格式的版本配置文件：

1. **versions.json** - JSON 格式，供程序读取
   - 构建脚本自动读取默认版本
   - 易于解析和集成到 CI/CD
   - 包含完整的标签信息

2. **VERSIONS.md** - Markdown 格式，供人类阅读
   - 清晰的表格展示
   - 包含状态标记和说明
   - 便于文档化

### 首次生成

```bash
# 首次运行，生成两个配置文件
./update-versions.sh
```

### 更新版本

```bash
# 强制更新所有版本
./update-versions.sh --force

# 仅更新特定 Alpine 版本
./update-versions.sh 3.20
./update-versions.sh 3.19 3.20

# 强制更新特定版本
./update-versions.sh 3.20 --force
```

**功能**:
- ✅ 从 Alpine 官方 APKINDEX 自动获取最新版本
- ✅ 生成 VERSIONS.md 版本对应表
- ✅ 自动标记版本状态（推荐/稳定/维护）
- ✅ 包含完整的标签示例
- ✅ 记录生成日期

**注意**: 
- 配置文件一旦生成，不会自动覆盖
- 需要使用 `--force` 参数强制更新
- 这样可以保持版本记录的稳定性
- 构建脚本会自动从 versions.json 读取默认版本

**输出示例**:
```
=========================================
  Updating MariaDB/MySQL Versions
=========================================

📦 Checking Alpine 3.20...
   MariaDB: 10.11.16
   MySQL: 10.11.16

=========================================
  ✅ Version table updated!
=========================================
```

### 手动维护

如果需要手动添加特殊版本，可以编辑 `versions.json` 和 `VERSIONS.md` 文件。

---

## 💻 程序化使用

### 从 JSON 读取版本

**使用 jq**:
```bash
# 获取推荐的 Alpine 版本
jq -r '.defaults.alpine' versions.json

# 获取 MariaDB 版本
jq -r '.defaults.mariadb' versions.json

# 获取特定 Alpine 版本的 MariaDB
jq -r '.versions[] | select(.alpine=="3.20") | .mariadb' versions.json

# 获取所有推荐版本
jq -r '.versions[] | select(.status=="recommended") | .tags.mariadb' versions.json
```

**使用 Python**:
```python
import json

with open('versions.json') as f:
    config = json.load(f)

# 获取默认版本
alpine = config['defaults']['alpine']
mariadb = config['defaults']['mariadb']

print(f"Alpine: {alpine}, MariaDB: {mariadb}")

# 获取特定版本
for v in config['versions']:
    if v['alpine'] == '3.20':
        print(f"MariaDB {v['mariadb']} for Alpine {v['alpine']}")
```

**使用 Node.js**:
```javascript
const config = require('./versions.json');

// 获取默认版本
console.log(`Alpine: ${config.defaults.alpine}`);
console.log(`MariaDB: ${config.defaults.mariadb}`);

// 获取特定版本
const v320 = config.versions.find(v => v.alpine === '3.20');
console.log(`MariaDB ${v320.mariadb} for Alpine ${v320.alpine}`);
```

---

## ⚠️ 注意事项

### 1. 数据持久化

**务必使用 Volume**，否则容器删除后数据丢失：

```bash
# ✅ 推荐
docker run -v mariadb-data:/var/lib/mysql ...

# ❌ 不推荐（数据会丢失）
docker run ...
```

---

### 2. 密码安全

生产环境建议使用 Docker Secrets：

```yaml
services:
  db:
    image: tekintian/alpine:3.20-mariadb10.11
    secrets:
      - db_password
    environment:
      MYSQL_ROOT_PASSWORD_FILE: /run/secrets/db_password

secrets:
  db_password:
    file: ./password.txt
```

---

### 3. 内存限制

MariaDB 需要足够内存，建议至少 512MB：

```bash
docker run --memory=1g --memory-swap=1g ...
```

---

### 4. 时区配置

默认使用 PRC 时区，如需其他时区：

```bash
docker run -e TZ=America/New_York ...
```

---

## 🐛 故障排查

### 问题 1: 无法连接

**检查**:
```bash
# 查看日志
docker logs mariadb

# 检查端口
docker port mariadb

# 测试连接
docker exec -it mariadb mysql -uroot -p
```

---

### 问题 2: 初始化失败

**原因**: 数据目录已有数据

**解决**:
```bash
# 删除旧数据
docker volume rm mariadb-data

# 重新启动
docker run ...
```

---

### 问题 3: 性能慢

**优化**:
```ini
# my.cnf
[mysqld]
innodb_buffer_pool_size = 1G
innodb_log_file_size = 256M
query_cache_size = 64M
max_connections = 200
```

---

## 📚 相关资源

- [MariaDB 官方文档](https://mariadb.com/kb/en/)
- [MySQL 兼容性](https://mariadb.com/kb/en/mariadb-vs-mysql-compatibility/)
- [性能优化指南](https://mariadb.com/kb/en/performance-tuning-and-troubleshooting/)

---

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

---

## 📄 许可证

GPL-2.0 License
