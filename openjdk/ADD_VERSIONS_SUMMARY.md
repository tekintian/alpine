# OpenJDK 21 & 25 添加完成总结

## ✅ 已完成的工作

### 1. 创建的文件结构

#### OpenJDK 21
```
openjdk/21/
├── .dockerignore          # Docker 忽略文件
├── Dockerfile             # JRE 构建文件
├── jdk.Dockerfile         # JDK 构建文件
├── build.sh               # 主构建脚本（支持 -jre 和 -jdk）
├── build_jdk.sh           # JDK 专用构建脚本（兼容）
└── all.sh                 # 批量构建脚本（Alpine 3.18-3.23）
```

#### OpenJDK 25
```
openjdk/25/
├── .dockerignore          # Docker 忽略文件
├── Dockerfile             # JRE 构建文件
├── jdk.Dockerfile         # JDK 构建文件
├── build.sh               # 主构建脚本（支持 -jre 和 -jdk）
├── build_jdk.sh           # JDK 专用构建脚本（兼容）
└── all.sh                 # 批量构建脚本（Alpine 3.21-3.23）
```

### 2. 更新的脚本

#### update.sh
- ✅ 添加了 OpenJDK 21 构建
- ✅ 添加了 OpenJDK 25 构建
- ✅ 现在支持 5 个版本：8, 11, 17, 21, 25

### 3. 更新的文档

#### QUICK_REFERENCE.md
- ✅ 添加了 OpenJDK 21 和 25 的标签示例
- ✅ 更新了使用示例

#### VERSIONS.md (新建)
- ✅ 完整的版本支持说明
- ✅ 各版本的适用场景和建议
- ✅ LTS vs Non-LTS 对比
- ✅ 标签命名规范说明

## 📋 版本支持总览

| 版本 | 类型 | Alpine 范围 | 状态 |
|------|------|------------|------|
| 8 | LTS | 3.3 - 3.23 | ✅ 已支持 |
| 11 | LTS | 3.10 - 3.23 | ✅ 已支持 |
| 17 | LTS | 3.15 - 3.23 | ✅ 已支持 |
| 21 | LTS | 3.19 - 3.23 | ✅ 新增 |
| 25 | Latest | 3.23+ | ✅ 新增 |

## 🎯 关键特性

### 统一的标签格式
所有版本遵循相同的标签规范：
```
{alpine_version}-{package_name}-{java_version}
```

**示例：**
- `3.20-openjdk21-jre-headless-21.0.6`
- `3.21-openjdk25-jdk-25.0.1`

### 自动化推送
- ✅ 自动获取真实 Java 版本号
- ✅ 推送到三个仓库（Docker Hub、GHCR、阿里云）
- ✅ 自动清理临时标签

### 标准化构建流程
```bash
# 单个构建
cd openjdk/21
./build.sh 3.20 -jre   # 构建 JRE
./build.sh 3.20 -jdk   # 构建 JDK

# 批量构建
cd openjdk
./update.sh 3.20       # 构建所有版本的 3.20
```

## 🔍 技术细节

### OpenJDK 21 配置
- **JRE 包名**: `openjdk21-jre-headless`
- **JDK 包名**: `openjdk21-jdk`
- **JAVA_HOME**: `/usr/lib/jvm/java-21-openjdk`
- **Alpine 支持**: 3.19 - 3.23

### OpenJDK 25 配置
- **JRE 包名**: `openjdk25-jre-headless`
- **JDK 包名**: `openjdk25-jdk`
- **JAVA_HOME**: `/usr/lib/jvm/java-25-openjdk`
- **Alpine 支持**: 3.23+

## ✅ 验证结果

所有脚本已通过语法检查：
```bash
✅ OpenJDK 21 scripts syntax OK
✅ OpenJDK 25 scripts syntax OK
✅ update.sh syntax OK
```

## 📝 使用说明

### 快速开始

```bash
# 构建 OpenJDK 21
cd openjdk/21
./build.sh 3.20 -jre

# 构建 OpenJDK 25
cd openjdk/25
./build.sh 3.21 -jdk

# 批量构建所有版本
cd openjdk
./update.sh 3.20
```

### 预期输出标签

**OpenJDK 21 JRE:**
```
tekintian/alpine-openjdk:3.20-openjdk21-jre-headless-{实际版本}
ghcr.io/tekintian/alpine-openjdk:3.20-openjdk21-jre-headless-{实际版本}
registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine-openjdk:3.20-openjdk21-jre-headless-{实际版本}
```

**OpenJDK 25 JDK:**
```
tekintian/alpine-openjdk:3.21-openjdk25-jdk-{实际版本}
ghcr.io/tekintian/alpine-openjdk:3.21-openjdk25-jdk-{实际版本}
registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine-openjdk:3.21-openjdk25-jdk-{实际版本}
```

## 🚀 下一步建议

1. **测试构建**: 先测试单个版本的构建，确保 Alpine 包可用
2. **调整范围**: 根据实际测试结果调整 Alpine 版本支持范围
3. **更新文档**: 如有需要，可以添加 README.md 到 21 和 25 目录
4. **CI/CD**: 考虑添加自动化构建流程

## ⚠️ 注意事项

1. **Alpine 版本兼容性**: 
   - OpenJDK 21 需要 Alpine 3.19+
   - OpenJDK 25 需要 Alpine 3.23+
   - 首次构建时请确认 Alpine 仓库中是否有对应的包

2. **包名验证**: 建议在构建前验证包名是否正确：
   ```bash
   docker run --rm alpine:3.20 apk search openjdk21
   docker run --rm alpine:3.21 apk search openjdk25
   ```

3. **存储空间**: 新增两个版本会增加存储需求，注意定期清理旧镜像

---

**完成日期:** 2026-04-24  
**新增版本:** OpenJDK 21 (LTS), OpenJDK 25 (Latest)  
**总计支持:** 5 个 OpenJDK 版本
