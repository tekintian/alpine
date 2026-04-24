# Alpine Chromium

## 📋 说明

轻量级 Chromium 浏览器镜像，支持无头模式（headless）和 Puppeteer。

### 特性

- ✅ **Chromium**: 完整的 Chromium 浏览器
- ✅ **Headless Mode**: 无头模式支持
- ✅ **Puppeteer Ready**: 预配置 Puppeteer 环境变量
- ✅ **Emoji 支持**: Noto Color Emoji 字体
- ✅ **非 Root 用户**: 以 chrome 用户运行（更安全）
- ✅ **PRC 时区**: 默认中国时区配置
- ✅ **UTF-8**: 完整的 UTF-8 语言环境
- ✅ **健康检查**: 内置 HEALTHCHECK
- ✅ **轻量级**: 基于 Alpine，最小化镜像体积

---

## 🚀 快速开始

### 模式 1: 交互式 Shell（默认）

```bash
# 进入容器进行调试或手动操作
docker run -it tekintian/alpine:3.20-chromium sh
```

**适用场景**:
- 调试和测试
- 手动执行 Chromium 命令
- 安装额外软件包
- 探索容器环境

---

### 模式 2: Chromium 命令行工具

```bash
# 使用 --entrypoint 直接运行 Chromium
docker run --rm \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --dump-dom https://example.com
```

**适用场景**:
- 快速执行 Chromium 命令
- 脚本自动化
- CI/CD 流水线

---

### 模式 3: 网页截图

```bash
# 截取网页截图
docker run --rm -v $(pwd):/work \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --screenshot=/work/example.png \
  https://example.com
```

**参数说明**:
- `--screenshot`: 截图保存路径
- `https://example.com`: 目标网址

---

### 模式 4: PDF 生成

```bash
# 生成 PDF
docker run --rm -v $(pwd):/work \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --print-to-pdf=/work/example.pdf \
  https://example.com
```

**参数说明**:
- `--print-to-pdf`: PDF 保存路径
- `https://example.com`: 目标网址

---

### 模式 5: DOM 导出

```bash
# 导出页面 DOM
docker run --rm \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --dump-dom \
  https://example.com
```

---

## 💡 使用场景

### 重要提示：权限配置

Chromium 在容器中运行可能需要额外的权限配置。根据使用场景选择合适的选项：

**基础权限（推荐）**:
```bash
docker run --rm \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --dump-dom https://example.com
```

**完整权限（调试用）**:
```bash
docker run --rm -it \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint sh \
  tekintian/alpine:3.20-chromium
```

**最小权限（生产环境）**:
```bash
docker run --rm \
  --security-opt no-new-privileges \
  --cap-drop ALL \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=1g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --no-sandbox --dump-dom https://example.com
```

---

### 场景 1: 批量截图

```bash
#!/bin/bash

URLS=(
  "https://example.com"
  "https://github.com"
  "https://google.com"
)

for url in "${URLS[@]}"; do
  filename=$(echo $url | sed 's|https\?://||' | sed 's|/|_|g')
  
  docker run --rm -v $(pwd):/work \
    --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
    --shm-size=2g \
    --entrypoint chromium-browser \
    tekintian/alpine:3.20-chromium \
    --screenshot=/work/${filename}.png \
    $url
  
  echo "✅ Screenshot saved: ${filename}.png"
done
```

---

### 场景 2: 与 Puppeteer 配合使用

**package.json**:
```json
{
  "dependencies": {
    "puppeteer": "^21.0.0"
  }
}
```

**Dockerfile**:
```dockerfile
FROM tekintian/alpine:3.20-chromium

USER root
RUN apk add --no-cache nodejs npm

USER chrome
WORKDIR /usr/src/app

COPY package*.json ./
RUN npm install

COPY . .

CMD ["node", "app.js"]
```

**app.js**:
```javascript
const puppeteer = require('puppeteer');

(async () => {
  const browser = await puppeteer.launch({
    executablePath: process.env.PUPPETEER_EXECUTABLE_PATH,
    headless: true,
    args: [
      '--no-sandbox',
      '--disable-setuid-sandbox',
      '--disable-dev-shm-usage'
    ]
  });

  const page = await browser.newPage();
  await page.goto('https://example.com');
  await page.screenshot({ path: 'example.png' });

  await browser.close();
})();
```

**构建和运行**:
```bash
docker build -t my-puppeteer-app .
docker run --rm \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  -v $(pwd):/usr/src/app \
  my-puppeteer-app
```

---

### 场景 3: PDF 报告生成

```bash
# 生成报告 PDF
docker run --rm -v $(pwd):/work \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --print-to-pdf=/work/report.pdf \
  --paper-width=8.5 \
  --paper-height=11 \
  --margin-top=0.5 \
  --margin-bottom=0.5 \
  --margin-left=0.5 \
  --margin-right=0.5 \
  https://example.com/report
```

---

### 场景 4: 网页自动化测试

```bash
# 运行测试脚本
docker run --rm -v $(pwd)/tests:/tests \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  sh -c '
    chromium-browser \
      --headless \
      --disable-gpu \
      --run-all-compositor-stages-before-draw \
      --virtual-time-budget=5000 \
      --dump-dom \
      https://example.com > /tests/output.html
  '
```

---

### 场景 5: Docker Compose 集成

```yaml
version: '3'
services:
  screenshot-service:
    image: tekintian/alpine:3.20-chromium
    container_name: screenshot-service
    cap_add:
      - SYS_PTRACE
    shm_size: '2g'
    volumes:
      - ./screenshots:/work
    entrypoint: chromium-browser
    command: >
      --screenshot=/work/test.png
      https://example.com
    restart: "no"
```

---

## 🔧 高级用法

### 1. 自定义窗口大小

```bash
docker run --rm -v $(pwd):/work \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --window-size=1920,1080 \
  --screenshot=/work/fullhd.png \
  https://example.com
```

---

### 2. 等待网络空闲

```bash
docker run --rm -v $(pwd):/work \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --timeout=30000 \
  --screenshot=/work/wait.png \
  https://example.com
```

---

### 3. 禁用 JavaScript

```bash
docker run --rm -v $(pwd):/work \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --disable-javascript \
  --screenshot=/work/nojs.png \
  https://example.com
```

---

### 4. 模拟移动设备

```bash
docker run --rm -v $(pwd):/work \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --window-size=375,667 \
  --user-agent="Mozilla/5.0 (iPhone; CPU iPhone OS 14_0 like Mac OS X)" \
  --screenshot=/work/mobile.png \
  https://example.com
```

---

### 5. 启用调试日志

```bash
docker run --rm -v $(pwd):/work \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --enable-logging \
  --v=1 \
  --screenshot=/work/debug.png \
  https://example.com
```

---

## 🌍 环境变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `CHROME_BIN` | `/usr/bin/chromium-browser` | Chromium 二进制路径 |
| `CHROME_PATH` | `/usr/lib/chromium/` | Chromium 安装路径 |
| `PUPPETEER_SKIP_CHROMIUM_DOWNLOAD` | `true` | 跳过 Puppeteer 下载 Chromium |
| `PUPPETEER_EXECUTABLE_PATH` | `/usr/bin/chromium-browser` | Puppeteer 使用的 Chromium 路径 |
| `TZ` | `PRC` | 时区设置 |
| `LANG` | `C.UTF-8` | 语言环境 |

---

## 📊 镜像标签

```bash
tekintian/alpine:3.20-chromium
tekintian/alpine:3.19-chromium
tekintian/alpine:latest-chromium
```

---

## 🏗️ 构建镜像

```bash
cd chromium
./build.sh 3.20
```

---

## 🔍 Chromium 常用参数

### 截图相关

| 参数 | 说明 | 示例 |
|------|------|------|
| `--screenshot` | 截图保存路径 | `--screenshot=/work/out.png` |
| `--window-size` | 窗口大小 | `--window-size=1920,1080` |
| `--hide-scrollbars` | 隐藏滚动条 | `--hide-scrollbars` |

---

### PDF 相关

| 参数 | 说明 | 示例 |
|------|------|------|
| `--print-to-pdf` | PDF 保存路径 | `--print-to-pdf=/work/out.pdf` |
| `--paper-width` | 纸张宽度（英寸） | `--paper-width=8.5` |
| `--paper-height` | 纸张高度（英寸） | `--paper-height=11` |
| `--margin-*` | 页边距（英寸） | `--margin-top=0.5` |

---

### 性能优化

| 参数 | 说明 |
|------|------|
| `--disable-gpu` | 禁用 GPU 加速 |
| `--disable-software-rasterizer` | 禁用软件光栅化 |
| `--disable-dev-shm-usage` | 不使用 /dev/shm |
| `--no-sandbox` | 禁用沙箱（不推荐） |
| `--single-process` | 单进程模式 |

---

### 调试相关

| 参数 | 说明 |
|------|------|
| `--dump-dom` | 输出页面 DOM |
| `--enable-logging` | 启用日志 |
| `--v=1` | 日志级别 |
| `--timeout` | 超时时间（毫秒） |

---

## ⚠️ 注意事项

### 1. 共享内存限制

Chromium 需要足够的共享内存，建议：

```bash
# 增加共享内存（推荐）
docker run --rm \
  --shm-size=2g \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --screenshot=/work/out.png \
  https://example.com
```

或使用 `--disable-dev-shm-usage` 参数（已在示例中包含）。

---

### 2. 沙箱安全

生产环境建议保持沙箱启用，但需要适当的权限配置：

```bash
# ✅ 推荐：使用 SYS_PTRACE 功能
docker run --rm \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --dump-dom https://example.com
```

如需禁用沙箱（不推荐），确保容器隔离：

```bash
docker run --rm \
  --security-opt no-new-privileges \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --no-sandbox --dump-dom https://example.com
```

---

### 3. 资源限制

Chromium 可能消耗较多内存，建议限制：

```bash
docker run --rm \
  --memory=1g --memory-swap=1g \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=1g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --single-process --dump-dom https://example.com
```

---

### 4. 字体渲染

已预装 Noto Emoji 字体，支持彩色 Emoji。如需其他字体：

```dockerfile
FROM tekintian/alpine:3.20-chromium

USER root
RUN apk add --no-cache font-wqy-zenhei  # 中文字体
USER chrome
```

**使用自定义字体**:
```bash
docker run --rm -v $(pwd)/fonts:/usr/share/fonts/custom \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --dump-dom https://example.com
```

---

### 5. 网络访问

确保容器可以访问目标网站：

```bash
docker run --rm \
  --dns 8.8.8.8 \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --dump-dom https://example.com
```

---

## 🐛 故障排查

### 问题 0: 命名空间权限错误

**错误信息**:
```
Failed to move to new namespace: PID namespaces supported, Network namespace supported, but failed: errno = Operation not permitted
```

**原因**: Chromium 需要额外的内核权限来创建命名空间

**解决**:
```bash
# 方法 1: 添加必要的功能（推荐）
docker run --rm \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --dump-dom https://example.com

# 方法 2: 使用完整权限（调试用）
docker run --rm -it \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --entrypoint sh \
  tekintian/alpine:3.20-chromium

# 方法 3: 禁用沙箱（不推荐，仅用于测试）
docker run --rm \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --headless --disable-gpu --no-sandbox --dump-dom https://example.com
```

---

### 问题 1: 截图空白

**原因**: 页面加载超时

**解决**:
```bash
docker run --rm -v $(pwd):/work \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --timeout=60000 \
  --screenshot=/work/out.png \
  https://example.com
```

---

### 问题 2: 内存不足

**原因**: Chromium 内存占用高

**解决**:
```bash
# 限制内存
docker run --memory=2g \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --single-process \
  --screenshot=/work/out.png \
  https://example.com
```

---

### 问题 3: 权限错误

**原因**: 文件权限问题

**解决**:
```bash
# 确保挂载目录可写
chmod 777 ./work
docker run --rm -v $(pwd)/work:/work \
  --security-opt seccomp=unconfined \
  --cap-add SYS_ADMIN \
  --shm-size=2g \
  --entrypoint chromium-browser \
  tekintian/alpine:3.20-chromium \
  --screenshot=/work/out.png \
  https://example.com
```

---

## 📚 相关资源

- [Chromium Headless Mode](https://chromium.googlesource.com/chromium/src/+/lkgr/headless/README.md)
- [Puppeteer Documentation](https://pptr.dev/)
- [Chrome DevTools Protocol](https://chromedevtools.github.io/devtools-protocol/)
- [Alpine Linux](https://alpinelinux.org/)

---

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

---

## 📄 许可证

MIT License
