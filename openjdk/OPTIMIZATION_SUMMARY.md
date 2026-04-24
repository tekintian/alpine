# OpenJDK 构建和推送优化总结

## 📋 问题诊断

### 发现的问题

1. **标签不一致**
   - OpenJDK 8: 获取了 `JAVA_VER` 但未在推送时使用
   - OpenJDK 11/17: 获取了 `JAVA_VER` 但只推送基础标签，未包含真实 Java 版本

2. **变量错误**
   - OpenJDK 8 build.sh: 使用了未定义的 `JAVA_VER` 变量（应该是局部变量）
   - build_jdk.sh: 混用 `ALPINE_VERSION` 和 `ALPINE_VERSION`，`DJAVA_VER` 和 `JAVA_VER`

3. **标签格式混乱**
   - build.sh: `{alpine}-{package}` （缺少 Java 版本）
   - build_jdk.sh: `{java_version}_{alpine}` （格式不统一）

4. **代码重复**
   - build.sh 和 build_jdk.sh 功能重叠
   - 三个版本的脚本几乎相同但有小差异

## ✅ 解决方案

### 核心改进

#### 1. 统一标签格式
```
{alpine_version}-{package_name}-{java_version}
```

**示例：**
- `3.20-openjdk17-jre-headless-17.0.14`
- `3.20-openjdk11-jdk-11.0.25`
- `3.20-openjdk8-jre-base-1.8.0_432`

#### 2. 简化构建流程

**之前：**
- `build.sh` → 构建 JRE
- `build_jdk.sh` → 构建 JDK（独立脚本）

**现在：**
- `build.sh [version] -jre` → 构建 JRE
- `build.sh [version] -jdk` → 构建 JDK
- `build_jdk.sh` → 保留作为兼容（内部调用统一逻辑）

#### 3. 修复所有脚本

##### build.sh (8/11/17)
```bash
# 测试并获取 Java 版本号
JAVA_VER=$(docker run --rm ... java -version 2>&1 | grep "version" | cut -d'"' -f2)

# 创建带真实 Java 版本号的标签
FULL_TAG="${ALPINE_VERSION}-${JDK_NAME}-${JAVA_VER}"
docker tag ...:${ALPINE_VERSION}-${JDK_NAME} ...:${FULL_TAG}

# 推送带真实 Java 版本号的标签
smart_push "alpine-openjdk" "${FULL_TAG}" "false"
cleanup_tags "alpine-openjdk" "${FULL_TAG}"
```

##### build_jdk.sh (8/11/17)
- 统一使用 `ALPINE_VERSION` 变量（不再混用 `ALPINE_VERSION`）
- 统一使用 `JAVA_VER` 变量（不再使用 `DJAVA_VER`）
- 统一标签格式与 build.sh 一致
- 移除废弃的 `EXTAG` 变量

##### all.sh (8/11/17)
- 移除对 `build_jdk.sh` 的调用
- 统一使用 `build.sh -jre` 和 `build.sh -jdk`
- 更新 Alpine 版本范围到 3.23

##### update.sh
- 简化为统一的快速更新脚本
- 支持参数化 Alpine 版本
- 移除过时的注释和配置

## 🎯 最终效果

### 推送的标签示例

以 OpenJDK 17 + Alpine 3.20 为例：

**JRE:**
```
tekintian/alpine-openjdk:3.20-openjdk17-jre-headless-17.0.14
ghcr.io/tekintian/alpine-openjdk:3.20-openjdk17-jre-headless-17.0.14
registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine-openjdk:3.20-openjdk17-jre-headless-17.0.14
```

**JDK:**
```
tekintian/alpine-openjdk:3.20-openjdk17-jdk-17.0.14
ghcr.io/tekintian/alpine-openjdk:3.20-openjdk17-jdk-17.0.14
registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine-openjdk:3.20-openjdk17-jdk-17.0.14
```

### 优势

1. ✅ **标签携带真实 Java 版本** - 用户可以精确选择需要的 Java 版本
2. ✅ **统一推送逻辑** - 所有版本使用相同的标签格式
3. ✅ **代码简洁** - 减少重复，易于维护
4. ✅ **向后兼容** - 保留了 build_jdk.sh 供旧脚本调用
5. ✅ **多仓库同步** - Docker Hub、GHCR、阿里云同时推送

## 📝 使用说明

### 单个版本构建

```bash
# 构建 JRE
cd openjdk/17
./build.sh 3.20 -jre

# 构建 JDK
./build.sh 3.20 -jdk
```

### 批量构建

```bash
# 构建指定 Alpine 版本的所有 OpenJDK
cd openjdk
./update.sh 3.20

# 构建某个版本的所有 Alpine
cd openjdk/17
./all.sh
```

### 标签清理

推送完成后，`cleanup_tags` 会自动清理本地临时标签，保持环境整洁。

## 🔧 技术细节

### 变量命名规范

| 变量 | 用途 | 示例 |
|------|------|------|
| `JDK_VERSION` | Java 主版本 | `17`, `11`, `8` |
| `ALPINE_VERSION` | Alpine 版本 | `3.20`, `3.23` |
| `JDK_NAME` | 包名 | `openjdk17-jre-headless` |
| `JAVA_VER` | 完整 Java 版本 | `17.0.14` |
| `FULL_TAG` | 完整标签 | `3.20-openjdk17-jre-headless-17.0.14` |

### 推送流程

```
1. docker build → 创建基础镜像标签
2. docker run → 测试并获取 JAVA_VER
3. docker tag → 创建 FULL_TAG
4. smart_push → 推送到三个仓库
5. cleanup_tags → 清理本地临时标签
```

## ⚠️ 注意事项

1. **build_jdk.sh 已优化** - 虽然保留，但建议直接使用 `build.sh -jdk`
2. **标签不可变** - 一旦推送，相同标签不会覆盖，确保版本号准确
3. **网络要求** - 推送需要登录三个仓库（Docker Hub、GHCR、阿里云）
4. **存储空间** - 每个版本会产生多个标签，定期清理旧版本

## 🚀 后续优化建议

1. 考虑添加 `--latest` 参数自动标记最新版本
2. 可以添加版本比对，只在 Java 版本变化时推送
3. 考虑添加构建缓存加速重复构建
4. 可以生成构建报告，记录每次构建的版本信息

---

**更新日期:** 2026-04-24  
**更新内容:** 统一标签格式，修复推送逻辑，简化构建流程
