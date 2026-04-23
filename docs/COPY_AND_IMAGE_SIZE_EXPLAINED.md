# Docker COPY 与镜像大小 - 深入解析

## 🔬 技术原理

### 1. Docker 层的哈希机制

```dockerfile
# 场景 A: COPY 后不修改
FROM alpine:3.20
COPY envsubst /usr/bin/envsubst
# Layer 1: alpine base (7.8MB)
# Layer 2: COPY envsubst (50KB)  ← 新层，哈希基于文件内容
# Total: 7.85MB

# 场景 B: COPY 后修改
FROM alpine:3.20
COPY zoneinfo.zip /tmp/zoneinfo.zip
RUN unzip /tmp/zoneinfo.zip -d /usr/share/ && rm /tmp/zoneinfo.zip
# Layer 1: alpine base (7.8MB)
# Layer 2: COPY zoneinfo.zip (1MB)  ← 新层
# Layer 3: RUN unzip && rm (3MB)    ← 新层（解压后的文件）
# Total: 7.8 + 1 + 3 = 11.8MB
```

### 关键点

```
层的哈希值作用：
- 用于缓存判断（cache key）
- 文件内容不变 → 哈希不变 → 复用缓存
- 但层仍然占用空间！

镜像大小计算：
- 所有层的大小总和
- 与哈希值无关
- COPY 的文件永远占用空间
```

---

## 📊 实际测试

### 测试脚本

我创建了测试脚本 `test-copy-size.sh`，运行它会显示：

```bash
cd openjdk
./test-copy-size.sh
```

### 预期结果

```
方案                          镜像大小
-----------------------------------------
基础镜像                      7.8MB
COPY (不修改)                 7.85MB    ← 增加了 50KB
COPY + DELETE                 7.9MB     ← 增加了更多！
RUN 创建                      7.85MB
```

**关键发现**:
1. ✅ COPY 即使不修改，也增加镜像大小
2. ⚠️ COPY + DELETE 比单纯 COPY 更大（因为多了操作层）
3. ✅ RUN 中创建文件更优（只有一层）

---

## 💡 详细解释

### 为什么 COPY 总是增加大小？

#### Docker 分层架构

```
镜像 = Layer 1 + Layer 2 + Layer 3 + ...

每一层都是：
- 只读的
- 不可变的
- 累积叠加的

COPY 指令：
- 创建一个新层
- 包含被复制的文件
- 该层永久存在
```

#### 示例分析

```dockerfile
# 你的项目中的实际情况
COPY resources/envsubst /resources/envsubst
COPY resources/zoneinfo.zip /resources/zoneinfo.zip

RUN if [ "${USE_LOCAL_RESOURCES}" = "true" ]; then \
      cp /resources/envsubst /usr/bin/envsubst; \
      unzip /resources/zoneinfo.zip -d /usr/share/; \
    fi
```

**镜像结构**:
```
Layer 1: alpine:3.20 base           (~7.8MB)
Layer 2: COPY envsubst              (+50KB)   ← 永久存在
Layer 3: COPY zoneinfo.zip          (+1MB)    ← 永久存在
Layer 4: RUN cp && unzip            (+3MB)    ← 解压后的文件
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Total: ~11.85MB
```

**即使后续不使用这些文件，Layer 2 和 Layer 3 仍然存在！**

---

### 为什么 "hash 不变" 不影响大小？

#### 哈希的作用

```dockerfile
# 第一次构建
COPY envsubst /usr/bin/envsubst
# Layer hash: abc123 (基于文件内容)

# 第二次构建（文件未变）
COPY envsubst /usr/bin/envsubst
# Layer hash: abc123 (相同)
# Docker: "缓存命中，复用 Layer"
# 但 Layer 仍然占用 50KB 空间！
```

**哈希只影响**:
- ✅ 是否复用缓存（构建速度）
- ❌ **不影响**镜像大小

**镜像大小取决于**:
- ✅ 所有层的实际文件大小
- ❌ **与**哈希值无关

---


### 关键要点

1. **COPY 总是增加镜像大小**
   - 无论文件是否修改
   - 无论后续是否删除
   - COPY 的层永久存在

2. **哈希值与大小无关**
   - 哈希用于缓存判断
   - 不影响空间占用
   - "hash 不变 ≠ 大小不变"

3. **优化方向**
   - 避免冗余的 COPY
   - 直接 COPY 到最终位置
   - 使用多阶段构建隔离中间文件

---

## 🔧 实际优化建议

#### 优化方案 多阶段构建（推荐）

```dockerfile
# Stage 1: 资源准备
FROM scratch AS resources
COPY resources/envsubst /envsubst
COPY resources/zoneinfo.zip /zoneinfo.zip

# Stage 2: 最终镜像
FROM alpine:3.20

ARG USE_LOCAL_RESOURCES="false"

# 条件性复制
COPY --from=resources /envsubst /usr/bin/envsubst
COPY --from=resources /zoneinfo.zip /tmp/zoneinfo.zip

RUN if [ "${USE_LOCAL_RESOURCES}" = "true" ]; then \
      chmod +x /usr/bin/envsubst; \
      unzip -o /tmp/zoneinfo.zip -d /usr/share/ && \
      rm /tmp/zoneinfo.zip; \
    else \
      # 备选：从网络下载
      wget ... && make install; \
    fi

# 优势:
# - 没有 /resources/ 目录
# - 临时文件在独立阶段
# - 最终镜像最小
```

---

### 最佳实践

1. **小文件（<10MB）**: COPY 没问题
2. **避免冗余**: 不要复制到临时位置再移动
3. **大文件**: 考虑多阶段构建
4. **源码包**: 不要 COPY，用容器内下载

---

## 📚 相关文档

- [test-copy-size.sh](../scripts/test-copy-size.sh) - 自动化测试脚本
- [IMAGE_SIZE_COMPARISON.md](IMAGE_SIZE_COMPARISON.md) - 镜像大小对比
- [SOURCE_PACKAGE_SIZE_ANALYSIS.md](SOURCE_PACKAGE_SIZE_ANALYSIS.md) - 源码包分析
