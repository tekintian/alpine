# Alpine Glibc 基础镜像

## 📋 说明

**重要**: 此镜像**不包含** JRE 或 JDK，仅提供 glibc 支持。

### 用途

- ✅ 为需要 glibc 的应用提供基础环境
- ✅ 作为构建 Java 应用镜像的基础层
- ✅ 与 `openjdk` 目录中的镜像配合使用

### 架构

```
glibc 镜像 (本目录)
    ↓ 提供 glibc 支持
OpenJDK 镜像 (openjdk/ 目录)
    ↓ 包含 JRE/JDK
Java 应用镜像
    ↓ 运行 jar 应用
最终应用
```

---

## 🚀 快速开始

### 1. 构建 glibc 基础镜像

```bash
cd glibc
./build_glibc.sh 3.20 2.40-r0
```

### 2. 基于 glibc 构建 OpenJDK 镜像

```bash
cd ../openjdk/17
./build.sh
```

### 3. 运行 Java 应用

```dockerfile
FROM tekintian/openjdk:17

COPY myapp.jar /app/
CMD ["java", "-jar", "/app/myapp.jar"]
```

---

## 📦 版本信息

### glibc 版本

- **最新**: 2.40-r0
- **Java 8 兼容**: ≤ 2.34-r0
- **Java 11+**: 任意版本

### Alpine 版本

- **推荐**: 3.18 - 3.20
- **兼容**: 3.6 - 3.20
- **注意**: 3.21+ 可能有限制

---

## 🔧 下载 glibc 包

### 官方源

```bash
GLIBC_VERSION="2.40-r0"

wget -O glibc-${GLIBC_VERSION}.apk \
  https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-${GLIBC_VERSION}.apk

wget -O glibc-bin-${GLIBC_VERSION}.apk \
  https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-bin-${GLIBC_VERSION}.apk

# 可选：i18n 支持
wget -O glibc-i18n-${GLIBC_VERSION}.apk \
  https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-i18n-${GLIBC_VERSION}.apk
```

### GitHub 镜像加速（国内）

```bash
GITHUB_MIRROR="https://gh.flyinbug.top/gh/"

wget -O glibc-${GLIBC_VERSION}.apk \
  ${GITHUB_MIRROR}https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-${GLIBC_VERSION}.apk
```

---

## ⚠️ 注意事项

### Java 8 兼容性

glibc 2.35+ **不支持** Java 8，会报错：
```
/lib/amd64/jli/libjli.so: __rawmemchr: symbol not found
```

**解决方案**: 使用 glibc ≤ 2.34-r0

```bash
./build_glibc.sh 3.18 2.34-r0
```

---

### Alpine 版本限制

- Alpine 3.15+ 对 glibc 的支持有限
- 推荐使用 Alpine 3.14 或更低版本用于生产环境
- Alpine 3.18-3.20 已测试可用

---

## 📚 相关文档

- [OpenJDK 镜像](../openjdk/) - 包含 JRE/JDK 的镜像
- [Base 镜像](../base/) - 标准 Alpine 基础镜像
- [Legacy 镜像](../legacy/) - 旧版 Alpine 支持

---

## 🏷️ 镜像标签

### 格式

```
tekintian/alpine-glibc:{ALPINE_VERSION}-glibc-{GLIBC_VERSION}
```

### 示例

```bash
# Alpine 3.20 + glibc 2.40
tekintian/alpine-glibc:3.20-glibc-2.40-r0

# Alpine 3.18 + glibc 2.34 (Java 8 兼容)
tekintian/alpine-glibc:3.18-glibc-2.34-r0
```

---

## 🎯 典型用例

### 用例 1: 构建 Java 11+ 应用

```dockerfile
# 基于 OpenJDK 17（内部已包含 glibc）
FROM tekintian/openjdk:17

WORKDIR /app
COPY target/myapp.jar .

CMD ["java", "-jar", "myapp.jar"]
```

### 用例 2: 构建 Java 8 应用

```dockerfile
# 使用 glibc 2.34 确保 Java 8 兼容
FROM tekintian/openjdk:8

WORKDIR /app
COPY target/myapp.jar .

CMD ["java", "-jar", "myapp.jar"]
```

### 用例 3: 多阶段构建

```dockerfile
# Stage 1: 编译
FROM maven:3.8-openjdk-17 AS builder
WORKDIR /app
COPY . .
RUN mvn package -DskipTests

# Stage 2: 运行
FROM tekintian/openjdk:17-slim
COPY --from=builder /app/target/*.jar /app.jar
CMD ["java", "-jar", "/app.jar"]
```
