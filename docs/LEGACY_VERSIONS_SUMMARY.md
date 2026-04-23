# Alpine 3.0-3.5 遗留版本支持方案总结

> **创建日期**: 2024-12-23  
> **目标**: 优雅地支持 Alpine 3.0-3.8 等遗留版本

---

## 🎯 核心问题

Alpine 3.0-3.5 是非常旧的版本（2014-2017年发布），与现代版本有显著差异：

1. **构建方式不同**
   - 现代版本 (3.9+): `FROM alpine:X.X`
   - 旧版本 (3.0-3.8): 需要从 rootfs.tar.xz 构建

2. **软件兼容性**
   - Python 2.7 是最后支持的版本
   - OpenSSL 版本过旧
   - 很多现代工具不兼容

3. **安全考虑**
   - 所有版本都已 EOL（停止支持）
   - 存在已知安全漏洞
   - 仅用于遗留系统兼容

---

## 💡 推荐方案：创建 legacy 目录

### 目录结构

```
alpine/
├── base/          # 现代版本 (3.9-3.23)
│   ├── Dockerfile
│   ├── build.sh
│   └── all.sh            # 只构建 3.9+
├── legacy/                # 遗留版本 (3.0-3.8) ✨
│   ├── README.md
│   ├── build-all.sh
│   ├── rootfs-builder/
│   │   └── download-rootfs.sh
│   ├── 3.0/
│   │   ├── Dockerfile
│   │   ├── build.sh
│   │   └── rootfs.tar.xz
│   ├── 3.1/
│   ├── ...
│   ├── 3.5/
│   ├── 3.6/
│   ├── 3.7/              # 从根目录移动
│   └── 3.8/              # 从根目录移动
└── docs/
    └── LEGACY_VERSIONS_GUIDE.md  # 完整指南
```

---

## 🔧 实施步骤

### 步骤 1: 运行设置脚本

```bash
cd /Volumes/work/Github/docker_project/docker_alpine/alpine
./scripts/setup-legacy.sh
```

这个脚本会：
- ✅ 创建 legacy 目录结构
- ✅ 移动现有的 3.7 和 3.8
- ✅ 为每个版本创建 Dockerfile
- ✅ 为每个版本创建 build.sh
- ✅ 创建批量构建脚本
- ✅ 创建 rootfs 下载脚本
- ✅ 更新 base/all.sh

### 步骤 2: 下载 rootfs 文件

```bash
cd legacy/rootfs-builder
./download-rootfs.sh
```

这会自动从官方源下载所有版本的 rootfs.tar.xz 文件。

### 步骤 3: 构建版本

```bash
# 构建单个版本
cd legacy/3.5
./build.sh

# 构建所有版本
cd legacy
./build-all.sh
```

---

## 📊 技术细节

### Dockerfile 模板

```dockerfile
FROM scratch
LABEL maintainer="TekinTian <tekintian@gmail.com>" \
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="alpine 3.5 (Legacy)" \
      org.opencontainers.image.description="Alpine Linux 3.5 - Legacy version for compatibility" \
      org.opencontainers.image.version="3.5" \
      org.opencontainers.image.licenses="MIT"

ADD rootfs.tar.xz /

CMD ["/bin/sh"]
```

**关键点**:
- 使用 `FROM scratch`（从零开始）
- 添加完整的 OCI 标签
- 简单的 CMD

### rootfs 下载地址

```
https://dl-cdn.alpinelinux.org/alpine/v3.5/releases/x86_64/alpine-minirootfs-3.5.3-x86_64.tar.gz
```

每个版本的具体版本号：
- 3.0 → 3.0.7
- 3.1 → 3.1.6
- 3.2 → 3.2.8
- 3.3 → 3.3.6
- 3.4 → 3.4.6
- 3.5 → 3.5.3
- 3.6 → 3.6.5
- 3.7 → 3.7.3
- 3.8 → 3.8.5

---

## ⚠️ 重要警告

### 安全风险

| 版本 | EOL 日期 | 风险等级 |
|------|---------|---------|
| 3.0 | 2017-05-01 | 🔴 极高 |
| 3.1 | 2016-11-01 | 🔴 极高 |
| 3.2 | 2017-05-01 | 🔴 极高 |
| 3.3 | 2018-05-01 | 🔴 高 |
| 3.4 | 2018-11-01 | 🔴 高 |
| 3.5 | 2019-05-01 | 🟠 中高 |
| 3.6 | 2019-11-01 | 🟠 中高 |
| 3.7 | 2020-05-01 | 🟡 中 |
| 3.8 | 2021-05-01 | 🟡 中 |

**建议**:
- ❌ 不要在生产环境使用
- ✅ 仅用于测试和兼容性
- ✅ 隔离网络环境
- ✅ 定期扫描漏洞

---

## 🎯 最佳实践

### 1. 明确标注遗留状态

在所有文档和镜像标签中明确标注：
```
tag: tekintian/alpine:3.5
label: "Alpine 3.5 (Legacy - EOL)"
```

### 2. 提供迁移指南

帮助用户从旧版本迁移到新版本：
```markdown
## 从 Alpine 3.5 迁移到 3.20

1. 测试应用兼容性
2. 更新依赖包
3. 逐步迁移
```

### 3. 自动化测试

创建测试脚本验证基本功能：
```bash
#!/bin/sh
docker run --rm alpine:3.5 cat /etc/alpine-release
docker run --rm alpine:3.5 uname -a
docker run --rm alpine:3.5 apk --version
```

### 4. 文档化限制

明确说明每个版本的限制：
```markdown
### Alpine 3.5 限制

- Python: 最高 2.7
- OpenSSL: 1.0.2k (有已知漏洞)
- GCC: 6.4.0
- 不支持某些现代 Docker 特性
```

---

## 📁 文件清单

### 已创建的文件

1. ✅ [docs/LEGACY_VERSIONS_GUIDE.md](../docs/LEGACY_VERSIONS_GUIDE.md)
   - 完整的遗留版本支持指南
   - 553 行详细说明

2. ✅ [scripts/setup-legacy.sh](../scripts/setup-legacy.sh)
   - 自动化设置脚本
   - 352 行

3. ✅ [docs/LEGACY_VERSIONS_SUMMARY.md](../docs/LEGACY_VERSIONS_SUMMARY.md)
   - 本文档，快速参考

### 将创建的文件（运行 setup-legacy.sh 后）

```
legacy/
├── README.md
├── build-all.sh
├── rootfs-builder/
│   └── download-rootfs.sh
├── 3.0/
│   ├── Dockerfile
│   └── build.sh
├── 3.1/
│   ├── Dockerfile
│   └── build.sh
├── 3.2/
│   ├── Dockerfile
│   └── build.sh
├── 3.3/
│   ├── Dockerfile
│   └── build.sh
├── 3.4/
│   ├── Dockerfile
│   └── build.sh
├── 3.5/
│   ├── Dockerfile
│   └── build.sh
├── 3.6/
│   ├── Dockerfile
│   └── build.sh
├── 3.7/              # 移动自根目录
│   ├── Dockerfile
│   ├── options
│   ├── rootfs.tar.xz
│   └── build.sh      # 新增
└── 3.8/              # 移动自根目录
    ├── Dockerfile
    ├── mkimage-alpine.bash
    ├── options
    ├── rootfs.tar.xz
    └── build.sh      # 新增
```

---

## 🚀 快速开始

### 一键设置

```bash
cd /Volumes/work/Github/docker_project/docker_alpine/alpine

# 1. 运行设置脚本
./scripts/setup-legacy.sh

# 2. 下载 rootfs 文件
cd legacy/rootfs-builder
./download-rootfs.sh

# 3. 构建所有版本
cd ..
./build-all.sh
```

### 手动操作

如果不想使用自动化脚本，可以手动：

```bash
# 1. 创建目录
mkdir -p legacy/{3.0,3.1,3.2,3.3,3.4,3.5,3.6}

# 2. 移动现有版本
mv 3.7 legacy/
mv 3.8 legacy/

# 3. 为每个版本创建 Dockerfile 和 build.sh
# （参考 docs/LEGACY_VERSIONS_GUIDE.md 中的模板）

# 4. 下载 rootfs 文件
# 从 https://dl-cdn.alpinelinux.org/alpine/
```

---

## 📊 与其他方案的对比

| 方案 | 优点 | 缺点 | 推荐度 |
|------|------|------|--------|
| **legacy 目录** | ✅ 清晰隔离<br>✅ 专用工具<br>✅ 易于维护 | ⚠️ 需要额外空间 | ⭐⭐⭐⭐⭐ |
| 放在 base | ❌ 混淆新旧版本<br>❌ 构建逻辑复杂 | ❌ 不推荐 | ⭐ |
| 单独仓库 | ✅ 完全隔离 | ❌ 维护成本高<br>❌ 分散 | ⭐⭐ |
| 不支持 | ❌ 无法满足需求 | ❌ 失去用户 | ⭐ |

---

## 🎓 关键决策点

### 为什么选择 legacy 目录？

1. **清晰的职责分离**
   - base: 现代版本，活跃维护
   - legacy: 旧版本，仅兼容性支持

2. **不同的构建方式**
   - 现代版本: FROM alpine:X.X
   - 旧版本: FROM scratch + rootfs

3. **不同的维护策略**
   - 现代版本: 定期更新，安全补丁
   - 旧版本: 冻结状态，仅 bug 修复

4. **不同的文档需求**
   - 现代版本: 最佳实践，优化技巧
   - 旧版本: 安全警告，迁移指南

---

## 🔗 相关资源

### 官方资源
- [Alpine Linux Releases](https://alpinelinux.org/releases/)
- [Alpine Linux EOL Policy](https://wiki.alpinelinux.org/wiki/Alpine_Linux:Releases)
- [Alpine Linux Downloads](https://dl-cdn.alpinelinux.org/alpine/)

### 项目文档
- [LEGACY_VERSIONS_GUIDE.md](../docs/LEGACY_VERSIONS_GUIDE.md) - 完整指南
- [DOCKER_IMAGE_OPTIMIZATION_BEST_PRACTICES.md](../docs/DOCKER_IMAGE_OPTIMIZATION_BEST_PRACTICES.md) - 最佳实践
- [README.md](../docs/README.md) - 文档索引

### 工具
- [setup-legacy.sh](../scripts/setup-legacy.sh) - 自动化设置
- [download-rootfs.sh](../legacy/rootfs-builder/download-rootfs.sh) - rootfs 下载

---

## 💡 未来改进

### 短期（1-2周）
- [ ] 运行 setup-legacy.sh 创建目录结构
- [ ] 下载所有 rootfs 文件
- [ ] 测试构建流程
- [ ] 更新主 README

### 中期（1-2月）
- [ ] 添加自动化测试
- [ ] 创建迁移指南
- [ ] 集成到 CI/CD
- [ ] 添加漏洞扫描

### 长期（3-6月）
- [ ] 考虑支持更多架构（arm, arm64）
- [ ] 创建版本兼容性矩阵
- [ ] 自动化 rootfs 更新检查
- [ ] 建立用户反馈机制

---

## 📞 支持和反馈

如有问题或建议：
1. 查阅 [docs/LEGACY_VERSIONS_GUIDE.md](../docs/LEGACY_VERSIONS_GUIDE.md)
2. 提交 GitHub Issue
3. 联系维护者

---

## 🎉 总结

通过创建 `legacy/` 目录，我们实现了：

✅ **优雅的隔离**: 新旧版本清晰分离  
✅ **专用的工具**: 针对旧版本的特殊需求  
✅ **完善的文档**: 553 行的详细指南  
✅ **自动化的流程**: 一键设置和构建  
✅ **安全的警告**: 明确标注风险  

这是一个**平衡了实用性、可维护性和安全性**的方案！🚀

---

**文档版本**: 1.0.0  
**最后更新**: 2024-12-23  
**维护者**: Tekin Tian  
**状态**: ✅ 准备就绪，等待执行
