# 自动获取最新 Alpine 版本功能

> **创建日期**: 2024-12-23  
> **目标**: 从 Alpine 官方自动获取最新版本号

---

## 🎯 功能说明

`get_latest_alpine_version()` 函数现在会：

1. ✅ 从 Alpine 官方网站获取最新版本
2. ✅ 缓存结果（1小时），避免频繁请求
3. ✅ 多重备用方案，确保可靠性
4. ✅ 失败时使用安全的默认值

---

## 🔧 工作原理

### 获取流程

```
开始
  ↓
检查缓存文件 (/tmp/alpine-latest-version.cache)
  ↓
缓存有效？( < 1小时)
  ├─ 是 → 返回缓存值 ✅
  └─ 否 ↓
尝试方法1: curl dl-cdn.alpinelinux.org
  ├─ 成功 → 解析版本号 ✅
  └─ 失败 ↓
尝试方法2: curl alpinelinux.org/releases
  ├─ 成功 → 解析版本号 ✅
  └─ 失败 ↓
使用默认值: 3.23 ⚠️
  ↓
保存缓存
  ↓
返回版本号
```

---

## 📊 实现细节

### 方法 1: 从 CDN 获取（主要方法）

```bash
curl -s --max-time 5 \
    "https://dl-cdn.alpinelinux.org/alpine/latest-stable/releases/x86_64/" | \
    grep -oP 'alpine-minirootfs-\K[0-9]+\.[0-9]+\.[0-9]+' | \
    head -1 | \
    cut -d. -f1,2
```

**优点**:
- ✅ 最准确
- ✅ 直接来自发布目录
- ✅ 包含完整版本号

**示例输出**:
```
alpine-minirootfs-3.23.0-x86_64.tar.gz
                    ↑↑↑↑↑
                  提取 3.23
```

---

### 方法 2: 从发布页面获取（备用）

```bash
curl -s --max-time 5 \
    "https://alpinelinux.org/releases/" | \
    grep -oP 'Alpine Linux \K[0-9]+\.[0-9]+' | \
    head -1
```

**优点**:
- ✅ 人类可读的页面
- ✅ 更稳定

**示例输出**:
```
Alpine Linux 3.23.0 released
               ↑↑↑↑↑
             提取 3.23
```

---

### 缓存机制

```bash
CACHE_FILE="/tmp/alpine-latest-version.cache"
CACHE_TTL=3600  # 1小时

# 检查缓存
if [ -f "$CACHE_FILE" ]; then
    cache_time=$(stat -f %m "$CACHE_FILE")
    current_time=$(date +%s)
    age=$((current_time - cache_time))
    
    if [ $age -lt $CACHE_TTL ]; then
        cat "$CACHE_FILE"  # 使用缓存
        return 0
    fi
fi

# 获取新版本
latest_version=$(...)

# 保存缓存
echo "$latest_version" > "$CACHE_FILE"
```

**优势**:
- ✅ 减少网络请求
- ✅ 加快构建速度
- ✅ 降低对官方服务器的压力

---

## 🧪 测试

### 运行测试脚本

```bash
cd scripts
./test-latest-version.sh
```

**预期输出**:
```
=========================================
  Testing get_latest_alpine_version()
=========================================

🔄 First call (fetching from network)...
✅ Version: 3.23

🔄 Second call (should use cache)...
✅ Version: 3.23

✅ Cache working correctly!

=========================================
  Testing is_latest_version()
=========================================

🔄 Testing latest version (3.23)...
   is_latest_version(3.23) = true
   ✅ Correctly identified as latest

🔄 Testing old version (3.20)...
   is_latest_version(3.20) = false
   ✅ Correctly identified as not latest

📄 Cache file: /tmp/alpine-latest-version.cache
   Content: 3.23
   Modified: 1703145600
   Current time: 1703145700

=========================================
  Test Complete!
=========================================
```

---

## 💡 使用示例

### 在 build.sh 中使用

```bash
#!/bin/sh
set -eu

. "${SCRIPTS_DIR}/push-lib.sh"

ALPINE_VERSION="${1:-$(get_latest_alpine_version)}"

echo "Building Alpine ${ALPINE_VERSION}..."
IS_LATEST=$(is_latest_version "$ALPINE_VERSION")
smart_push "alpine" "${ALPINE_VERSION}" "${IS_LATEST}"
```

**效果**:
- 不传参数时，自动使用最新版本
- 传参数时，使用指定版本

```bash
# 使用最新版本（自动检测）
./build.sh

# 使用指定版本
./build.sh 3.20
```

---

## 🎨 实际应用场景

### 场景 1: CI/CD 自动化

```yaml
# .github/workflows/build.yml
name: Build Latest Alpine

on:
  schedule:
    - cron: '0 0 * * 0'  # 每周日检查

jobs:
  check-and-build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Get Latest Version
        id: version
        run: |
          cd scripts
          LATEST=$(./get-latest-version.sh)
          echo "latest_version=${LATEST}" >> $GITHUB_OUTPUT
      
      - name: Build if New Version
        run: |
          cd base
          ./build.sh ${{ steps.version.outputs.latest_version }}
```

---

### 场景 2: 本地开发

```bash
# 清理缓存，强制重新获取
rm /tmp/alpine-latest-version.cache

# 构建最新版本
cd base
./build.sh
# 自动检测并使用 3.23
```

---

### 场景 3: 批量构建

```bash
#!/bin/sh
# build-all-with-latest.sh

. scripts/push-lib.sh

LATEST=$(get_latest_alpine_version)
echo "Latest version: ${LATEST}"

# 构建最新版本 + 前两个版本
for ALPINE_VERSION in $(seq $((LATEST_MINOR - 2)) $LATEST_MINOR); do
    ./base/build.sh "3.${ALPINE_VERSION}"
done
```

---

## ⚙️ 配置选项

### 修改缓存时间

编辑 `scripts/push-lib.sh`:

```bash
CACHE_TTL=7200  # 改为 2 小时
```

---

### 修改缓存位置

```bash
CACHE_FILE="${HOME}/.cache/alpine-latest-version"
```

---

### 禁用缓存（调试用）

```bash
# 临时删除缓存
rm /tmp/alpine-latest-version.cache

# 或在函数中注释掉缓存检查
```

---

## ⚠️ 注意事项

### 1. 网络依赖

**问题**: 需要网络连接才能获取最新版本

**解决**: 
- ✅ 有缓存机制，离线时可使用缓存
- ✅ 有默认值，完全离线也能工作
- ⚠️ 首次运行或缓存过期时需要网络

---

### 2. 超时设置

```bash
curl -s --max-time 5 ...  # 5秒超时
```

**原因**:
- 避免构建过程卡住
- 快速失败，使用备用方案

---

### 3. 正则表达式兼容性

```bash
grep -oP 'pattern'  # Perl 兼容正则
```

**注意**:
- macOS 可能需要安装 `grep` (brew install grep)
- 或使用备用方法（方法2）

---

### 4. 缓存清理

```bash
# 手动清理缓存
rm /tmp/alpine-latest-version.cache

# 或等待自动过期（1小时）
```

---

## 🔍 故障排查

### 问题 1: 总是返回默认值

**检查**:
```bash
# 测试网络连接
curl -I https://dl-cdn.alpinelinux.org/

# 手动测试获取
curl -s "https://dl-cdn.alpinelinux.org/alpine/latest-stable/releases/x86_64/" | \
    grep 'alpine-minirootfs'
```

**解决**:
- 检查网络
- 检查防火墙
- 使用代理

---

### 问题 2: 缓存不工作

**检查**:
```bash
ls -la /tmp/alpine-latest-version.cache
cat /tmp/alpine-latest-version.cache
```

**解决**:
- 检查 /tmp 目录权限
- 手动创建缓存文件

---

### 问题 3: 版本号格式错误

**检查**:
```bash
# 查看原始输出
curl -s "https://dl-cdn.alpinelinux.org/alpine/latest-stable/releases/x86_64/" | \
    grep 'alpine-minirootfs'
```

**解决**:
- 调整正则表达式
- 使用备用方法

---

## 📊 性能对比

| 方式 | 首次执行 | 缓存命中 | 网络失败 |
|------|---------|---------|---------|
| **硬编码** | 0ms | 0ms | 0ms |
| **自动获取** | ~200-500ms | ~1ms | ~10s (超时后) |
| **带缓存** | ~200-500ms | ~1ms | ~1ms (用缓存) |

**结论**: 
- 缓存命中时性能几乎无影响
- 首次执行增加约 0.2-0.5 秒
- 可接受的性能开销

---

## 🎉 总结

通过自动获取最新版本，我们实现了：

✅ **自动化**: 无需手动更新版本号  
✅ **准确性**: 直接从官方获取  
✅ **可靠性**: 多重备用方案 + 缓存  
✅ **性能**: 缓存机制减少延迟  
✅ **灵活性**: 可配置缓存时间和位置  

**推荐使用此功能，保持镜像版本的及时性！** 🚀

---

**文档版本**: 1.0.0  
**最后更新**: 2024-12-23  
**维护者**: Tekin Tian
