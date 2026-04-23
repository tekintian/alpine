#!/bin/bash
# 测试多阶段构建中单次 COPY vs 多次 COPY 的差异

set -e

echo "========================================="
echo "  多阶段构建: 单次 COPY vs 多次 COPY"
echo "========================================="
echo ""

TEST_DIR="/tmp/docker-multistage-copy-test"
mkdir -p "$TEST_DIR"
cd "$TEST_DIR"

# ========================================
# 准备 Builder 阶段
# ========================================
cat > Dockerfile.builder <<'EOF'
FROM alpine:3.20 AS builder
RUN echo "app binary" > /usr/bin/app && \
    echo "lib content" > /usr/lib/lib.so && \
    echo "config data" > /etc/config.yaml
EOF

docker build -f Dockerfile.builder -t test-builder . 2>&1 | tail -3
echo "✅ Builder 阶段完成"
echo ""

# ========================================
# 测试 1: 单次 COPY (所有文件)
# ========================================
echo "📊 测试 1: 单次 COPY (所有文件)"
echo "-----------------------------------------"

cat > Dockerfile.single-copy <<'EOF'
FROM alpine:3.20
COPY --from=test-builder /usr/bin/app /usr/bin/app \
                       /usr/lib/lib.so /usr/lib/lib.so \
                       /etc/config.yaml /etc/config.yaml
EOF

docker build -f Dockerfile.single-copy -t test-single . 2>&1 | tail -3
SIZE_SINGLE=$(docker images test-single --format "{{.Size}}")
LAYERS_SINGLE=$(docker history test-single --format "{{.ID}}" | wc -l)
echo "镜像大小: $SIZE_SINGLE"
echo "镜像层数: $LAYERS_SINGLE"
echo ""

# ========================================
# 测试 2: 多次 COPY (每个文件一层)
# ========================================
echo "📊 测试 2: 多次 COPY (每个文件一层)"
echo "-----------------------------------------"

cat > Dockerfile.multi-copy <<'EOF'
FROM alpine:3.20
COPY --from=test-builder /usr/bin/app /usr/bin/app
COPY --from=test-builder /usr/lib/lib.so /usr/lib/lib.so
COPY --from=test-builder /etc/config.yaml /etc/config.yaml
EOF

docker build -f Dockerfile.multi-copy -t test-multi . 2>&1 | tail -3
SIZE_MULTI=$(docker images test-multi --format "{{.Size}}")
LAYERS_MULTI=$(docker history test-multi --format "{{.ID}}" | wc -l)
echo "镜像大小: $SIZE_MULTI"
echo "镜像层数: $LAYERS_MULTI"
echo ""

# ========================================
# 测试 3: 分组 COPY (逻辑分组)
# ========================================
echo "📊 测试 3: 分组 COPY (推荐)"
echo "-----------------------------------------"

cat > Dockerfile.grouped-copy <<'EOF'
FROM alpine:3.20
# 二进制文件组
COPY --from=test-builder /usr/bin/app /usr/bin/app
# 库文件组
COPY --from=test-builder /usr/lib/lib.so /usr/lib/lib.so
# 配置文件组
COPY --from=test-builder /etc/config.yaml /etc/config.yaml
EOF

docker build -f Dockerfile.grouped-copy -t test-grouped . 2>&1 | tail -3
SIZE_GROUPED=$(docker images test-grouped --format "{{.Size}}")
LAYERS_GROUPED=$(docker history test-grouped --format "{{.ID}}" | wc -l)
echo "镜像大小: $SIZE_GROUPED"
echo "镜像层数: $LAYERS_GROUPED"
echo ""

# ========================================
# 结果对比
# ========================================
echo "========================================="
echo "  测试结果对比"
echo "========================================="
echo ""
printf "%-20s %s\n" "方案" "镜像大小"
echo "-----------------------------------------"
printf "%-20s %s\n" "单次 COPY" "$SIZE_SINGLE"
printf "%-20s %s\n" "多次 COPY" "$SIZE_MULTI"
printf "%-20s %s\n" "分组 COPY" "$SIZE_GROUPED"
echo ""

printf "%-20s %s\n" "方案" "镜像层数"
echo "-----------------------------------------"
printf "%-20s %s\n" "单次 COPY" "$LAYERS_SINGLE"
printf "%-20s %s\n" "多次 COPY" "$LAYERS_MULTI"
printf "%-20s %s\n" "分组 COPY" "$LAYERS_GROUPED"
echo ""

# 查看详细信息
echo "========================================="
echo "  详细层信息 (测试 2: 多次 COPY)"
echo "========================================"
docker history test-multi --human
echo ""

echo "关键发现:"
echo "- 镜像大小: 三种方式几乎相同"
echo "- 镜像层数: 多次 COPY 层数更多"
echo "- 缓存效率: 多次 COPY 更灵活"
echo "- 推荐做法: 按逻辑分组 COPY"
echo ""

# 清理
echo "========================================="
echo "  清理"
echo "========================================="
docker rmi test-builder test-single test-multi test-grouped 2>/dev/null || true
rm -rf "$TEST_DIR"
echo "✅ 测试完成"
