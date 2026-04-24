# OpenJDK 版本支持说明

## 📋 支持的 OpenJDK 版本

| 版本 | 类型 | Alpine 支持范围 | JRE 包名 | JDK 包名 | JAVA_HOME |
|------|------|----------------|---------|---------|-----------|
| **8** | LTS | 3.3 - 3.23 | `openjdk8-jre-base` | `openjdk8-jdk` | `/usr/lib/jvm/java-1.8-openjdk` |
| **11** | LTS | 3.10 - 3.23 | `openjdk11-jre-headless` | `openjdk11-jdk` | `/usr/lib/jvm/java-11-openjdk` |
| **17** | LTS | 3.15 - 3.23 | `openjdk17-jre-headless` | `openjdk17-jdk` | `/usr/lib/jvm/java-17-openjdk` |
| **21** | LTS | 3.19 - 3.23 | `openjdk21-jre-headless` | `openjdk21-jdk` | `/usr/lib/jvm/java-21-openjdk` |
| **25** | Latest | 3.23+ | `openjdk25-jre-headless` | `openjdk25-jdk` | `/usr/lib/jvm/java-25-openjdk` |

## 🎯 版本选择建议

### OpenJDK 8 (LTS)
- **适用场景**: 传统 Java 应用、Spring Boot 2.x、旧系统维护
- **优势**: 最广泛的兼容性，大量现有应用使用
- **注意**: Oracle 已结束免费更新支持

### OpenJDK 11 (LTS)
- **适用场景**: 现代 Java 应用、Spring Boot 2.5+、微服务
- **优势**: 长期支持，性能提升，模块化改进
- **推荐**: 大多数新项目的首选版本

### OpenJDK 17 (LTS)
- **适用场景**: 最新企业应用、Spring Boot 3.x、云原生应用
- **优势**: 最新 LTS 版本，更好的性能和安全性
- **推荐**: 新项目的最佳选择

### OpenJDK 21 (LTS)
- **适用场景**: 前沿应用、需要最新特性的项目
- **优势**: 虚拟线程、模式匹配等新特性
- **推荐**: 追求最新技术的团队

### OpenJDK 25 (Latest)
- **适用场景**: 实验性项目、技术预研
- **优势**: 最新的 Java 特性
- **注意**: 非 LTS 版本，支持周期短

## 📦 标签命名规范

所有镜像遵循统一的标签格式：
```
{alpine_version}-{package_name}-{java_version}
```

### 示例

**OpenJDK 21 JRE:**
```
3.20-openjdk21-jre-headless-21.0.6
ghcr.io/tekintian/alpine-openjdk:3.20-openjdk21-jre-headless-21.0.6
registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine-openjdk:3.20-openjdk21-jre-headless-21.0.6
```

**OpenJDK 25 JDK:**
```
3.21-openjdk25-jdk-25.0.1
ghcr.io/tekintian/alpine-openjdk:3.21-openjdk25-jdk-25.0.1
registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine-openjdk:3.21-openjdk25-jdk-25.0.1
```

## 🔧 构建说明

### 单个版本构建
```bash
cd openjdk/21
./build.sh 3.20 -jre   # 构建 JRE
./build.sh 3.20 -jdk   # 构建 JDK
```

### 批量构建
```bash
# 构建指定 Alpine 版本的所有 OpenJDK
cd openjdk
./update.sh 3.20

# 构建某个版本的所有 Alpine
cd openjdk/21
./all.sh
```

## ⚠️ 注意事项

1. **Alpine 版本兼容性**: 较新的 OpenJDK 版本需要较新的 Alpine 基础镜像
2. **包名差异**: 
   - OpenJDK 8 使用 `jre-base`
   - OpenJDK 11+ 使用 `jre-headless`
3. **JAVA_HOME 路径**:
   - OpenJDK 8: `/usr/lib/jvm/java-1.8-openjdk`
   - OpenJDK 11+: `/usr/lib/jvm/java-{version}-openjdk`
4. **真实版本号**: 所有推送的标签都包含从容器中提取的真实 Java 版本号

## 📊 LTS vs Non-LTS

| 特性 | LTS 版本 | Non-LTS 版本 |
|------|---------|-------------|
| 支持周期 | 3-5 年 | 6 个月 |
| 稳定性 | 高 | 中等 |
| 新特性 | 较少 | 最新 |
| 推荐场景 | 生产环境 | 开发/测试 |
| 当前 LTS | 8, 11, 17, 21 | 25 |

## 🚀 快速开始

```bash
# 使用 OpenJDK 21 JRE
docker run --rm tekintian/alpine-openjdk:3.20-openjdk21-jre-headless-21.0.6 java -version

# 使用 OpenJDK 25 JDK
docker run --rm ghcr.io/tekintian/alpine-openjdk:3.21-openjdk25-jdk-25.0.1 javac -version
```

---

**更新日期:** 2026-04-24  
**最新版本:** OpenJDK 8, 11, 17, 21, 25
