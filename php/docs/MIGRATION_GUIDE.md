# 从旧方案迁移到优化方案

## 📋 迁移概述

本文档指导您如何从原有的 PHP 构建方案（5.6.Dockerfile, 7.Dockerfile, 8.Dockerfile）迁移到新的优化方案（Dockerfile.optimized）。

---

## 🎯 迁移优势

| 方面 | 旧方案 | 新方案 | 改进 |
|------|--------|--------|------|
| 维护成本 | 需维护 3 个 Dockerfile | 只需维护 1 个 | ↓ 67% |
| 镜像大小 | 300-500MB | 80-120MB | ↓ 60-75% |
| 构建时间 | 15-30分钟 | 5-10分钟 | ↓ 60% |
| 安全性 | root 用户运行 | www-data 用户 | ↑ 高 |
| 灵活性 | 扩展固定 | 按需选择 | ↑ 无限 |

---

## 🔄 迁移步骤

### 第一步：备份现有配置

```bash
# 备份整个 php 目录
cd /Volumes/work/Github/docker_project/docker_alpine/alpine
cp -r php php.backup.$(date +%Y%m%d)

# 或仅备份关键文件
cp php/build.sh php/build.sh.backup
cp php/8.Dockerfile php/8.Dockerfile.backup
```

### 第二步：测试新方案

```bash
cd php

# 1. 构建测试镜像
./build-optimized.sh -v 8.2.15 -a 3.18 -e "redis,mongodb,swoole"

# 2. 验证镜像
docker run --rm tekintian/alpine-php:8.2.15_3.18 php -v
docker run --rm tekintian/alpine-php:8.2.15_3.18 php -m

# 3. 运行测试脚本
./test-optimized.sh 8.2.15 3.18
```

### 第三步：对比功能

#### 检查扩展兼容性

```bash
# 旧方案
docker run --rm tekintian/alpine-php:8.2.15_3.16 php -m > old_extensions.txt

# 新方案
docker run --rm tekintian/alpine-php:8.2.15_3.18 php -m > new_extensions.txt

# 对比
diff old_extensions.txt new_extensions.txt
```

#### 检查配置兼容性

```bash
# 比较 php.ini 配置
docker run --rm old-image php -i > old_config.txt
docker run --rm new-image php -i > new_config.txt
diff old_config.txt new_config.txt

# 比较 FPM 配置
docker run --rm old-image cat /usr/local/etc/php-fpm.d/www.conf > old_fpm.txt
docker run --rm new-image cat /usr/local/etc/php-fpm.d/www.conf > new_fpm.txt
diff old_fpm.txt new_fpm.txt
```

### 第四步：更新构建脚本

如果您有自动化构建流程，需要更新脚本：

#### 原构建命令
```bash
# 旧方式
./build.sh -v 8.2.15 -a 3.16
```

#### 新构建命令
```bash
# 新方式
./build-optimized.sh -v 8.2.15 -a 3.18 -e "redis,mongodb,swoole"
```

### 第五步：更新 CI/CD 配置

更新您的持续集成配置：

```yaml
# .gitlab-ci.yml 示例
before:
  script:
    - cd php && ./build.sh -v $PHP_VERSION -a $ALPINE_VERSION

after:
  script:
    - cd php && ./build-optimized.sh -v $PHP_VERSION -a $ALPINE_VERSION -e "$EXTENSIONS"
```

### 第六步：更新部署脚本

```bash
# deploy.sh 更新前
IMAGE="tekintian/alpine-php:${VERSION}_3.16"

# deploy.sh 更新后
IMAGE="tekintian/alpine-php:${VERSION}_3.18"
```

---

## 🔍 差异对照表

### 1. 构建参数

| 参数 | 旧方案 | 新方案 | 说明 |
|------|--------|--------|------|
| PHP 版本 | `-v` | `-v` | ✅ 相同 |
| Alpine 版本 | `-a` | `-a` | ✅ 相同 |
| SHA256 | `-s` | `-s` | ✅ 相同 |
| URL | `-u` | `-u` | ✅ 相同 |
| **扩展选择** | ❌ 不支持 | `-e` | ⭐ 新增 |
| **APK 镜像** | 硬编码 | `-m` | ⭐ 新增 |
| **GitHub 镜像** | 硬编码 | `-g` | ⭐ 新增 |

### 2. 环境变量

| 变量 | 旧方案 | 新方案 | 说明 |
|------|--------|--------|------|
| AUTO_FPMCONF | ✅ 支持 | ✅ 支持 | 兼容 |
| PHP_SCENE | ✅ 支持 | ✅ 支持 | 兼容 |
| FPMCONF_PM_* | ✅ 支持 | ✅ 支持 | 兼容 |
| PHP_MEMORY_LIMIT | ❌ 不支持 | ✅ 支持 | ⭐ 新增 |

### 3. 镜像标签

| 版本 | 旧方案标签 | 新方案标签 |
|------|-----------|-----------|
| PHP 8.2.15 + Alpine 3.16 | `8.2.15_3.16` | `8.2.15_3.18` |
| PHP 8.1.27 + Alpine 3.15 | `8.1.27_3.15` | `8.1.27_3.18` |

**注意**: 新方案默认使用更新的 Alpine 版本

---

## ⚠️  Breaking Changes

### 1. 默认 Alpine 版本变更

- 旧方案：根据 PHP 版本自动选择（3.15/3.16/3.17）
- 新方案：默认 3.18，可通过 `-a` 参数指定

**影响**: 可能需要调整依赖包版本

**解决**: 明确指定 Alpine 版本
```bash
./build-optimized.sh -v 8.2.15 -a 3.16  # 使用旧版 Alpine
```

### 2. 扩展安装方式

- 旧方案：所有扩展无条件安装
- 新方案：通过 `-e` 参数按需选择

**影响**: 默认扩展列表可能不同

**解决**: 明确指定需要的扩展
```bash
./build-optimized.sh -v 8.2.15 -a 3.18 \
    -e "redis,mongodb,yaml,msgpack,amqp,rdkafka,swoole,igbinary,protobuf,seaslog,zip,ds,yaconf"
```

### 3. 运行用户

- 旧方案：root 用户
- 新方案：www-data 用户

**影响**: 文件权限可能不同

**解决**: 
```bash
# 确保挂载目录有正确权限
chown -R 82:82 /path/to/your/app
```

### 4. 健康检查

- 旧方案：无
- 新方案：内置健康检查

**影响**: Docker Compose 中可以使用 healthcheck

**解决**: 无需操作，向后兼容

---

## 🧪 测试清单

迁移后请执行以下测试：

### 基础功能测试

- [ ] PHP 版本正确
  ```bash
  docker run --rm image php -v
  ```

- [ ] 扩展加载正常
  ```bash
  docker run --rm image php -m
  ```

- [ ] FPM 配置正确
  ```bash
  docker run --rm image php-fpm -t
  ```

- [ ] 时区设置正确
  ```bash
  docker run --rm image date
  ```

### 应用兼容性测试

- [ ] Laravel 应用运行正常
- [ ] WordPress 应用运行正常
- [ ] ThinkPHP 应用运行正常
- [ ] 自定义应用运行正常

### 性能测试

- [ ] 响应时间在可接受范围
- [ ] 内存使用正常
- [ ] CPU 使用正常

### 安全测试

- [ ] 非 root 用户运行
  ```bash
  docker run --rm image whoami
  # 应输出: www-data
  ```

- [ ] 不必要的工具已移除
  ```bash
  docker run --rm image which gcc make wget curl
  # 应只返回 curl（运行时必需）
  ```

---

## 🔧 常见问题

### Q1: 我的应用需要某个特定扩展怎么办？

A: 在构建时通过 `-e` 参数添加：
```bash
./build-optimized.sh -v 8.2.15 -a 3.18 -e "redis,mongodb,myext"
```

如果 PECL 没有该扩展，需要修改 `Dockerfile.optimized` 手动编译。

### Q2: 镜像大小没有明显减小？

A: 检查以下几点：
1. 是否减少了扩展数量
2. 是否正确使用了多阶段构建
3. 清理 Docker 缓存：`docker system prune -a`

### Q3: 应用报错权限不足？

A: 确保挂载目录的权限正确：
```bash
chown -R 82:82 /path/to/app
chmod -R 755 /path/to/app
```

### Q4: 如何回退到旧方案？

A: 使用备份的文件：
```bash
cd php
cp build.sh.backup build.sh
cp 8.Dockerfile.backup 8.Dockerfile
```

---

## 📊 迁移时间表建议

| 阶段 | 时间 | 任务 |
|------|------|------|
| 准备期 | 第 1 天 | 备份、阅读文档、环境准备 |
| 测试期 | 第 2-3 天 | 构建测试镜像、功能验证 |
| 过渡期 | 第 4-7 天 | 并行运行新旧方案、监控对比 |
| 切换期 | 第 8 天 | 正式切换到新方案 |
| 观察期 | 第 9-14 天 | 监控稳定性、收集反馈 |
| 清理期 | 第 15 天 | 删除旧文件、更新文档 |

---

## 📞 获取帮助

如在迁移过程中遇到问题：

1. 查看完整文档：[OPTIMIZED_BUILD_GUIDE.md](OPTIMIZED_BUILD_GUIDE.md)
2. 查看测试脚本输出：`./test-optimized.sh`
3. 提交 Issue：https://github.com/tekintian/alpine-php/issues
4. 联系维护者：tekintian@gmail.com

---

## ✅ 迁移完成检查

迁移完成后，确认以下事项：

- [ ] 所有应用正常运行
- [ ] 镜像体积符合预期（< 150MB）
- [ ] 构建速度符合预期（< 10分钟）
- [ ] CI/CD 流水线更新
- [ ] 部署脚本更新
- [ ] 文档更新
- [ ] 团队培训完成
- [ ] 旧文件已备份并可删除

---

**祝您迁移顺利！🎉**
