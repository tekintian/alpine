# Chromium Docker 镜像使用指南

## 🚀 快速开始

### ⚠️ 重要：权限配置

Chromium 在 Docker 容器中运行需要特定的权限配置。**必须**使用以下参数之一：

#### ✅ 推荐配置（适用于所有场景）
```bash
--security-opt seccomp=unconfined --cap-add SYS_ADMIN --shm-size=2g
```

#### 🔒 最小权限配置（可能需要 --no-sandbox）
```bash
--security-opt no-new-privileges --cap-drop ALL --cap-add SYS_PTRACE --shm-size=1g
```

---

## 📋 三种使用模式

### 模式 1: 交互式 Shell（默认）

```bash
docker run -it tekintian/alpine:3.20-chromium sh
```

**适用场景**：
- 调试和测试
- 手动执行命令
- 探索容器环境

---

### 模式 2: Chromium 命令行工具

```bash
docker run --rm \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --dump-dom https://example.com
```

**适用场景**：
- 快速执行 Chromium 命令
- 脚本自动化
- CI/CD 流水线

---

### 模式 3: 完整功能模式

#### 截图
```bash
docker run --rm -v $(pwd):/work \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu \
  --screenshot=/work/example.png \
  https://example.com
```

#### PDF 生成
```bash
docker run --rm -v $(pwd):/work \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu \
  --print-to-pdf=/work/example.pdf \
  https://example.com
```

---

## ❌ 常见错误及解决方案

### 错误 1: 命名空间权限错误

**错误信息**：
```
Failed to move to new namespace: PID namespaces supported, Network namespace supported, but failed: errno = Operation not permitted
[1:1:xxxxxx:FATAL:zygote_host_impl_linux.cc(207)] Check failed: . : Operation not permitted (1)
```

**原因**：缺少必要的权限配置

**解决方案**：
```bash
# 添加完整的权限配置
docker run --rm \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --dump-dom https://example.com
```

---

### 错误 2: Headless 模式冲突

**错误信息**：
```
Multiple targets are not supported in headless mode.
```

**原因**：ENTRYPOINT 和 CMD 参数冲突

**解决方案**：
使用 `--entrypoint` 覆盖默认 entrypoint：
```bash
docker run --rm --entrypoint chromium-browser tekintian/alpine:3.20-chromium ...
```

---

## 🔧 常用参数

### Chromium 参数

| 参数 | 说明 | 示例 |
|------|------|------|
| `--headless` | 无头模式 | 必需 |
| `--disable-gpu` | 禁用 GPU | 推荐 |
| `--disable-dev-shm-usage` | 不使用 /dev/shm | 可选 |
| `--no-sandbox` | 禁用沙箱 | 不推荐 |
| `--screenshot=<path>` | 截图保存路径 | `--screenshot=/work/out.png` |
| `--print-to-pdf=<path>` | PDF 保存路径 | `--print-to-pdf=/work/out.pdf` |
| `--dump-dom` | 输出页面 DOM | `--dump-dom` |
| `--window-size=W,H` | 窗口大小 | `--window-size=1920,1080` |

### Docker 参数

| 参数 | 说明 | 推荐值 |
|------|------|--------|
| `--security-opt seccomp=unconfined` | 禁用 seccomp | 必需 |
| `--cap-add SYS_ADMIN` | 系统管理能力 | 必需 |
| `--shm-size` | 共享内存大小 | `2g` |
| `-v` | 卷挂载 | 用于保存输出文件 |
| `--memory` | 内存限制 | `1g-2g` |

---

## 💡 最佳实践

### 1. 始终使用正确的权限配置

```bash
# ✅ 正确
docker run --rm \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --dump-dom https://example.com

# ❌ 错误 - 缺少必要权限
docker run --rm \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --dump-dom https://example.com
```

### 2. 限制资源使用

```bash
docker run --rm \
  --memory=1g \
  --memory-swap=1g \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=1g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --single-process --dump-dom https://example.com
```

### 3. 使用卷挂载保存输出

```bash
# 创建输出目录
mkdir -p ./output

# 运行并保存截图
docker run --rm -v $(pwd)/output:/work \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu \
  --screenshot=/work/screenshot.png \
  https://example.com
```

---

## 🧪 测试验证

运行完整的测试套件：

```bash
./build.sh 3.20
```

或手动测试：

```bash
# 测试 1: 默认 entrypoint
docker run --rm --entrypoint sh tekintian/alpine:3.20-chromium -c "echo OK"

# 测试 2: Chromium 可用性
docker run --rm --entrypoint sh tekintian/alpine:3.20-chromium -c "which chromium-browser"

# 测试 3: Headless 模式
docker run --rm --security-opt seccomp=unconfined --cap-add SYS_ADMIN --shm-size=2g \
  --entrypoint chromium-browser tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --dump-dom about:blank

# 测试 4: 截图功能
docker run --rm -v /tmp:/work \
  --security-opt seccomp=unconfined --cap-add SYS_ADMIN --shm-size=2g \
  --entrypoint chromium-browser tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --screenshot=/work/test.png https://example.com
```

---

## 📚 相关资源

- [Chromium Headless Mode](https://chromium.googlesource.com/chromium/src/+/lkgr/headless/README.md)
- [Puppeteer Documentation](https://pptr.dev/)
- [Docker Security Options](https://docs.docker.com/engine/reference/run/#security-configuration)

---

## ⚠️ 安全注意事项

1. **生产环境**：考虑使用最小权限配置
2. **沙箱**：尽量避免使用 `--no-sandbox`，除非必要
3. **资源限制**：始终设置内存和 CPU 限制
4. **网络隔离**：根据需要限制网络访问

---

## 🎯 总结

**关键要点**：
1. ✅ 默认启动交互式 shell
2. ✅ 使用 `--entrypoint chromium-browser` 运行 Chromium
3. ✅ **必须**添加 `--security-opt seccomp=unconfined --cap-add SYS_ADMIN --shm-size=2g`
4. ✅ 始终使用 `--headless --disable-gpu` 参数
5. ✅ 使用卷挂载保存输出文件

遵循这些指南，你可以顺利地使用 Chromium Docker 镜像！
