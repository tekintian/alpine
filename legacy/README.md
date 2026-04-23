# Legacy Alpine Versions (3.0-3.8)

本目录包含 Alpine Linux 遗留版本的构建配置。

## ⚠️ 重要提示

这些版本已经**停止官方支持**，存在已知安全漏洞。

**仅用于**:
- 遗留系统兼容性测试
- 特定软件的旧版本依赖
- 学习和研究目的

**不建议在生产环境中使用！**

## 📦 可用版本

| 版本 | EOL 日期 | 状态 |
|------|---------|------|
| 3.0 | 2017-05-01 | ❌ EOL |
| 3.1 | 2016-11-01 | ❌ EOL |
| 3.2 | 2017-05-01 | ❌ EOL |
| 3.3 | 2018-05-01 | ❌ EOL |
| 3.4 | 2018-11-01 | ❌ EOL |
| 3.5 | 2019-05-01 | ❌ EOL |
| 3.6 | 2019-11-01 | ❌ EOL |
| 3.7 | 2020-05-01 | ❌ EOL |
| 3.8 | 2021-05-01 | ❌ EOL |

## 🚀 快速开始

### 1. 下载 rootfs 文件

```bash
cd rootfs-builder
./download-rootfs.sh
```

### 2. 构建单个版本

```bash
cd 3.5
./build.sh
```

### 3. 构建所有版本

```bash
./build-all.sh
```

## 📋 前提条件

每个版本目录需要包含：
- `Dockerfile` - 已自动创建
- `build.sh` - 已自动创建
- `rootfs.tar.xz` - 需要下载

## 🔗 更多信息

- [Alpine Linux Release History](https://alpinelinux.org/releases/)
- [Alpine Linux EOL Policy](https://wiki.alpinelinux.org/wiki/Alpine_Linux:Releases)
- [项目主文档](../docs/README.md)
- [遗留版本详细指南](../docs/LEGACY_VERSIONS_GUIDE.md)

---

**最后更新**: 2024-12-23  
**维护者**: Tekin Tian
