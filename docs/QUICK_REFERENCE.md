# 多源切换 - 快速参考

## 🚀 30秒快速开始

### 最快方式（本地资源）

```bash
cd openjdk/17
./prepare-resources.sh 3.20          # 准备资源（一次性）
docker build --build-arg USE_LOCAL_RESOURCES=true -t myimage .  # 构建
```

### 最简单方式（默认）

```bash
cd openjdk/17
./build.sh 3.20  # 直接从 GitHub 下载
```

---

## 📋 三种方案对比

| 方案 | 命令 | 速度 | 适用场景 |
|------|------|------|---------|
| **本地资源** ⭐ | `--build-arg USE_LOCAL_RESOURCES=true` | ⚡⚡⚡⚡⚡ | CI/CD、频繁构建 |
| **镜像源** | `--build-arg RESOURCE_MIRROR=url` | ⚡⚡⚡⚡ | 团队协作 |
| **GitHub** | 无参数（默认） | ⚡⚡⚡ | 偶尔构建 |

---

## 🎯 常用命令

### 准备本地资源

```bash
# 交互式（推荐）
./prepare-resources.sh 3.20

# 手动方式
mkdir -p resources
# 放入 envsubst 和 zoneinfo.zip
```

### 构建镜像

```bash
# 本地资源
docker build --build-arg USE_LOCAL_RESOURCES=true -t image:tag .

# 镜像源
docker build --build-arg RESOURCE_MIRROR=http://mirror.com -t image:tag .

# GitHub（默认）
docker build -t image:tag .
```

### 组合参数

```bash
docker build \
  --build-arg ALPINE_VERSION=3.20 \
  --build-arg APK_MIRROR=mirrors.aliyun.com \
  --build-arg USE_LOCAL_RESOURCES=true \
  -t myimage .
```

---

## 🔧 故障排除

### 问题：找不到资源文件

```bash
# 检查 resources 目录
ls -la resources/

# 应该看到：
# - envsubst
# - zoneinfo.zip
```

### 问题：GitHub 下载超时

```bash
# 切换到本地资源或镜像源
docker build --build-arg USE_LOCAL_RESOURCES=true .
```

### 问题：权限错误

```bash
chmod +x resources/envsubst
```

---

## 📁 目录结构

```
openjdk/17/
├── Dockerfile              # 主构建文件
├── .dockerignore           # 忽略规则
├── README.md               # 详细说明
├── prepare-resources.sh    # 资源准备脚本
├── build.sh                # 构建脚本
├── resources/              # 本地资源（可选）
│   ├── envsubst
│   └── zoneinfo.zip
└── ...
```

---

## 💡 提示

- ✅ 首次使用建议运行 `./prepare-resources.sh`
- ✅ CI/CD 环境务必使用本地资源
- ✅ 团队可搭建内部镜像源
- ✅ 网络良好时直接用默认方式

### 📊 关于镜像大小的说明

**问题**: 本地 COPY 和容器内编译后删除，最终镜像大小有区别吗？

**答案**: **几乎没有区别**（差异 < 1MB）

**原因**:
- Docker 分层机制确保只保存最终状态
- 删除的临时文件不会占用最终层空间
- 多阶段构建可以完全隔离编译环境

**但是本地 COPY 的优势**:
- ⚡ 构建速度快 **20-30 倍**（秒级 vs 分钟级）
- 🔒 不依赖网络和编译环境
- 🎯 更稳定可靠，易于缓存

**重要澄清**:
- ❌ **误区**: "COPY 的文件如果不修改，hash 不变，所以不增加大小"
- ✅ **真相**: COPY **总是**创建新层，**总是**增加镜像大小
- ✅ 哈希值只用于缓存判断，与空间占用无关
- ✅ 无论文件是否修改，COPY 的文件都会永久占用空间

### 🔄 多阶段构建：单次 COPY vs 多次 COPY

**问题**: 应该一次 COPY 所有文件，还是分多次 COPY？

**答案**: **推荐按逻辑分组多次 COPY**

**对比**:
| 维度 | 单次 COPY | 多次 COPY |
|------|----------|----------|
| 镜像大小 | 相同 | 相同（差异 <1KB） |
| 镜像层数 | 少 | 多 |
| 缓存效率 | 低 | ✅ 高（细粒度） |
| 可维护性 | 低 | ✅ 高（清晰） |

**推荐做法**:
```dockerfile
# ✅ 按逻辑分组
COPY --from=builder /usr/bin/app /usr/bin/app    # 二进制
COPY --from=builder /usr/lib/*.so /usr/lib/      # 库文件
COPY --from=builder /etc/config/* /etc/          # 配置
```

**详见**: 
- [IMAGE_SIZE_COMPARISON.md](IMAGE_SIZE_COMPARISON.md)
- [COPY_AND_IMAGE_SIZE_EXPLAINED.md](COPY_AND_IMAGE_SIZE_EXPLAINED.md)
- [MULTISTAGE_COPY_COMPARISON.md](MULTISTAGE_COPY_COMPARISON.md)

---

## 📖 详细文档

- [完整指南](MULTI_SOURCE_GUIDE.md)
- [实施总结](IMPLEMENTATION_SUMMARY.md)
- [项目 README](../README.md)

---

**提示**: 将此文件加入书签，方便快速查阅！
