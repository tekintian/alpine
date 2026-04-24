# OpenJDK 构建快速参考

## 🏷️ 标签格式

```
{alpine_version}-{package_name}-{java_version}
```

### 示例

| 类型 | 标签示例 |
|------|---------|
| JRE 8 | `3.20-openjdk8-jre-base-1.8.0_432` |
| JDK 8 | `3.20-openjdk8-jdk-1.8.0_432` |
| JRE 11 | `3.20-openjdk11-jre-headless-11.0.25` |
| JDK 11 | `3.20-openjdk11-jdk-11.0.25` |
| JRE 17 | `3.20-openjdk17-jre-headless-17.0.14` |
| JDK 17 | `3.20-openjdk17-jdk-17.0.14` |
| JRE 21 | `3.20-openjdk21-jre-headless-21.0.x` |
| JDK 21 | `3.20-openjdk21-jdk-21.0.x` |
| JRE 25 | `3.20-openjdk25-jre-headless-25.x.x` |
| JDK 25 | `3.20-openjdk25-jdk-25.x.x` |

## 🚀 快速开始

### 构建单个镜像

```bash
cd openjdk/21

# 构建 JRE
./build.sh 3.20 -jre

# 构建 JDK
./build.sh 3.20 -jdk
```

### 批量构建

```bash
# 构建指定 Alpine 版本的所有 OpenJDK (8, 11, 17, 21, 25)
cd openjdk
./update.sh 3.20

# 构建 OpenJDK 21 的所有 Alpine 版本
cd openjdk/21
./all.sh
```

## 📦 推送的仓库

每个标签会自动推送到三个仓库：

1. **Docker Hub**: `tekintian/alpine-openjdk:{tag}`
2. **GitHub GHCR**: `ghcr.io/tekintian/alpine-openjdk:{tag}`
3. **阿里云**: `registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine-openjdk:{tag}`

## 🔧 脚本说明

| 脚本 | 用途 | 参数 |
|------|------|------|
| `build.sh` | 构建单个镜像 | `[alpine_version] [-jre\|-jdk]` |
| `build_jdk.sh` | 构建 JDK（兼容） | `[alpine_version]` |
| `all.sh` | 批量构建所有 Alpine 版本 | 无 |
| `update.sh` | 快速更新指定版本 | `[alpine_version]` |

## ✅ 构建流程

```
1. docker build        → 构建基础镜像
2. docker run          → 测试并获取 Java 版本
3. docker tag          → 创建带版本的标签
4. smart_push          → 推送到三个仓库
5. cleanup_tags        → 清理本地临时标签
```

## 💡 提示

- 默认 Alpine 版本: `3.20`
- 默认 JDK 类型: `-jre`
- 所有推送的标签都包含真实的 Java 版本号
- 构建完成后自动清理本地临时标签

## 📖 更多信息

详细文档请查看: [OPTIMIZATION_SUMMARY.md](OPTIMIZATION_SUMMARY.md)
