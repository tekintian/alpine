# all.sh - 批量构建脚本使用说明

## 📋 功能说明

`all.sh` 是一个用于一键构建所有 MariaDB 版本的自动化脚本。它会：

1. 自动读取 `versions.json` 中的所有版本配置
2. 依次构建每个 Alpine 版本（MariaDB 版本由 Alpine 决定）
3. 提供详细的构建进度和统计信息
4. 支持多种运行模式（预览、容错等）

**重要提示**：
- ⚠️ **MariaDB/MySQL 版本由 Alpine 版本决定**，不能单独指定
- 每个 Alpine 版本的仓库中只有一个固定的 MariaDB 版本
- 要使用不同的 MariaDB 版本，需要选择不同的 Alpine 版本

## 🚀 快速开始

### 基本用法

```bash
# 构建所有版本
./all.sh

# 预览将要构建的版本（不实际执行）
./all.sh --dry-run
```

### 常用选项

| 选项 | 说明 | 示例 |
|------|------|------|
| `--dry-run` | 预览模式，只显示计划 | `./all.sh --dry-run` |
| `--skip-errors` | 容错模式，失败后继续 | `./all.sh --skip-errors` |

**注意**：
- ❌ 不支持 `--mariadb-only` 或 `--mysql-only`（只构建 MariaDB）
- ❌ 不能单独指定数据库版本（由 Alpine 决定）

## 📊 输出示例

### 正常构建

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
[3] Building MariaDB 10.11.16 on Alpine 3.20...
✅ Success
...

=========================================
  构建完成
=========================================

总任务数: 9
成功: 9
耗时: 1234 秒

✅ 所有版本构建成功！
```

### 遇到错误（不使用 --skip-errors）

```
[5] Building MariaDB 10.11.14 on Alpine 3.19...
❌ Failed
Stopping due to error. Use --skip-errors to continue.
```

### 遇到错误（使用 --skip-errors）

```
[5] Building MariaDB 10.11.14 on Alpine 3.19...
❌ Failed
[6] Building MariaDB 10.11.16 on Alpine 3.20...
✅ Success
...

=========================================
  构建完成
=========================================

总任务数: 9
成功: 8
失败: 1
耗时: 1234 秒

⚠️  有 1 个版本构建失败
```

## 💡 使用场景

### 1. 首次发布新版本

```bash
# 先预览
./all.sh --dry-run

# 确认无误后构建
./all.sh --skip-errors
```

### 2. 更新特定类型

```bash
# 只更新 MariaDB 版本
./all.sh --mariadb-only --skip-errors
```

### 3. CI/CD 自动化

```bash
#!/bin/bash
# 在 CI 中使用
set -e

cd mariadb
./all.sh --skip-errors

# 检查是否有失败的版本
if [ $? -ne 0 ]; then
    echo "Some builds failed, check logs"
    exit 1
fi
```

### 4. 本地测试

```bash
# 先测试一个版本
./build.sh 3.20 10.11

# 确认没问题后再批量构建
./all.sh
```

## ⚙️ 工作原理

1. **读取配置**: 从 `versions.json` 解析所有版本信息
2. **遍历版本**: 对每个 Alpine 版本提取对应的数据库版本
3. **调用构建**: 执行 `build.sh` 进行实际构建
4. **统计结果**: 记录成功/失败数量，计算总耗时
5. **输出报告**: 显示完整的构建统计信息

## 🔧 依赖要求

- ✅ POSIX Shell (sh/bash/zsh)
- ✅ grep, sed, awk (标准 Unix 工具)
- ✅ Docker (已安装并运行)
- ✅ build.sh (同目录下的构建脚本)

## ❓ 常见问题

### Q: 为什么有些版本构建失败？

A: 可能的原因：
- 基础镜像不存在（如 `ghcr.io/tekintian/alpine:xxx`）
- 网络问题导致下载失败
- 磁盘空间不足
- Docker 服务未运行

使用 `--skip-errors` 可以继续构建其他版本。

### Q: 如何只构建特定版本？

A: 直接编辑 `versions.json`，只保留需要的版本，然后运行 `./all.sh`。

或者直接使用 `build.sh`：
```bash
./build.sh 3.20 10.11
```

### Q: 构建需要多长时间？

A: 取决于：
- 版本数量（当前 9 个版本）
- 网络速度（下载基础镜像和包）
- 机器性能（CPU/磁盘）

通常每个版本需要 2-5 分钟，全部构建约需 20-45 分钟。

### Q: 可以并行构建吗？

A: 当前版本是串行构建，确保稳定性。如果需要加速，可以：
1. 打开多个终端
2. 分别构建不同版本：
   ```bash
   # Terminal 1
   ./build.sh 3.15 10.6
   
   # Terminal 2
   ./build.sh 3.20 10.11
   ```

## 📝 注意事项

1. **磁盘空间**: 确保有足够的磁盘空间（建议 50GB+）
2. **网络连接**: 需要稳定的网络以下载基础镜像
3. **Docker 状态**: 确保 Docker 服务正在运行
4. **权限**: 脚本需要执行权限 (`chmod +x all.sh`)
5. **中断恢复**: 如果中途停止，已构建的镜像会保留

## 🎯 最佳实践

1. **先预览再执行**: 使用 `--dry-run` 确认构建计划
2. **使用容错模式**: 添加 `--skip-errors` 避免单个失败影响全局
3. **定期清理**: 构建完成后清理未使用的镜像
   ```bash
   docker image prune -f
   ```
4. **查看日志**: 如有失败，检查具体版本的构建日志
5. **验证镜像**: 构建完成后测试关键版本
   ```bash
   docker run --rm tekintian/mariadb:10.11.16-alpine3.20 mysql --version
   ```

## 📞 支持

如有问题，请：
1. 检查 Docker 是否正常运行
2. 查看 `versions.json` 格式是否正确
3. 确认 `build.sh` 可执行
4. 查看详细错误日志

---

**提示**: 对于生产环境，建议在 CI/CD 系统中使用此脚本，以获得更好的可追踪性和自动化能力。
