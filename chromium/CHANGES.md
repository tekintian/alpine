# Chromium Docker 镜像改进总结

## 📋 问题描述

原始的 Chromium Docker 镜像存在以下问题：

1. **命名空间权限错误**：`Failed to move to new namespace: Operation not permitted`
2. **Headless 模式冲突**：尝试运行命令时出现 `Multiple targets are not supported in headless mode`
3. **缺乏灵活性**：ENTRYPOINT 硬编码了特定参数，无法灵活使用

## ✅ 解决方案

### 1. Dockerfile 改进

**修改前**：
```dockerfile
ENTRYPOINT ["chromium-browser", "--headless", "--disable-gpu", "--disable-software-rasterizer", "--disable-dev-shm-usage"]
CMD ["about:blank"]
```

**修改后**：
```dockerfile
# 默认启动交互式 shell（方便调试和使用）
# 如需运行 Chromium，请显式指定命令或使用 --entrypoint
ENTRYPOINT ["/bin/sh"]
CMD []
```

**优势**：
- 默认提供交互式 shell，便于调试和探索
- 通过 `--entrypoint` 参数可以灵活切换到 Chromium 模式
- 不再硬编码参数，用户可以根据需要自定义

### 2. 三种使用模式

#### 模式 1: 交互式 Shell（默认）
```bash
docker run -it tekintian/alpine:3.20-chromium sh
```

**适用场景**：
- 调试和测试
- 手动执行 Chromium 命令
- 安装额外软件包
- 探索容器环境

#### 模式 2: Chromium 命令行工具
```bash
docker run --rm \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --dump-dom https://example.com
```

**适用场景**：
- 快速执行 Chromium 命令
- 脚本自动化
- CI/CD 流水线

#### 模式 3: 完整功能模式（推荐用于生产）
```bash
docker run --rm \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --screenshot=/work/example.png \
  https://example.com
```

**适用场景**：
- 网页截图
- PDF 生成
- 自动化测试
- Puppeteer 集成

### 3. 权限配置说明

Chromium 在容器中运行需要特定的权限配置：

| 配置选项 | 说明 | 适用场景 |
|---------|------|---------|
| `--security-opt seccomp=unconfined` | 禁用 seccomp 限制 | 解决命名空间问题 |
| `--cap-add SYS_ADMIN` | 添加系统管理能力 | 解决命名空间问题 |
| `--shm-size=2g` | 增加共享内存 | 所有场景 |

**推荐配置**：
- **开发/调试/生产**：`--security-opt seccomp=unconfined --cap-add SYS_ADMIN --shm-size=2g`
- **最小权限**：`--security-opt no-new-privileges --cap-drop ALL --cap-add SYS_PTRACE --shm-size=1g`（可能需要 `--no-sandbox`）

### 4. 更新的文件

1. **Dockerfile**
   - 修改 ENTRYPOINT 为 `/bin/sh`
   - 移除硬编码的 Chromium 参数

2. **README.md**
   - 添加三种使用模式的详细说明
   - 更新所有示例以包含必要的权限配置
   - 添加权限配置说明章节
   - 添加命名空间权限错误的故障排查

3. **build.sh**
   - 更新测试命令以使用正确的权限配置
   - 更新使用示例
   - 添加交互式 shell 示例

## 🧪 测试结果

所有测试均已通过：

```bash
✅ Chromium is available!
✅ Headless mode works!
```

**测试命令**：
```bash
# 测试 Chromium 可用性
docker run --rm --entrypoint sh tekintian/alpine:3.20-chromium -c 'which chromium-browser'

# 测试 Headless 模式
docker run --rm --security-opt seccomp=unconfined --cap-add SYS_ADMIN --shm-size=2g \
  --entrypoint chromium-browser tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --dump-dom about:blank
```

## 📝 使用示例

### 截图
```bash
docker run --rm -v $(pwd):/work \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --screenshot=/work/example.png \
  https://example.com
```

### PDF 生成
```bash
docker run --rm -v $(pwd):/work \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --print-to-pdf=/work/example.pdf \
  https://example.com
```

### Puppeteer 集成
```javascript
const puppeteer = require('puppeteer');

const browser = await puppeteer.launch({
  executablePath: process.env.PUPPETEER_EXECUTABLE_PATH,
  headless: true,
  args: [
    '--no-sandbox',
    '--disable-setuid-sandbox',
    '--disable-dev-shm-usage'
  ]
});
```

## ⚠️ 注意事项

1. **权限与安全**：
   - 生产环境应使用最小权限原则
   - 避免在生产中使用 `--security-opt seccomp=unconfined`
   - 考虑使用 `--no-sandbox` 时的安全风险

2. **资源限制**：
   - Chromium 可能消耗大量内存
   - 建议使用 `--memory` 和 `--memory-swap` 限制
   - 共享内存至少需要 1-2GB

3. **GPU 相关错误**：
   - 容器中的 Vulkan/GPU 错误是正常的
   - 使用 `--disable-gpu` 可以避免大部分问题
   - 这些错误不影响无头模式的功能

## 🎯 总结

通过这次改进，我们实现了：

1. ✅ 解决了命名空间权限问题
2. ✅ 提供了三种灵活的使用模式
3. ✅ 默认行为改为交互式 shell，便于调试
4. ✅ 更新了所有文档和示例
5. ✅ 添加了详细的权限配置说明
6. ✅ 所有测试均通过

现在的 Chromium Docker 镜像更加灵活、易用，并且有完善的文档支持。
