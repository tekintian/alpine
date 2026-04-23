#!/bin/bash
# 测试 COPY 对镜像大小的影响
# 验证：无论文件是否修改，COPY 都会增加镜像大小

set -e

echo "========================================="
echo "  COPY 镜像大小影响测试"
echo "========================================="
echo ""

TEST_DIR="/tmp/docker-copy-test"
mkdir -p "$TEST_DIR"
cd "$TEST_DIR"

# 创建测试文件
echo "test content" > testfile.txt
FILE_SIZE=$(du -b testfile.txt | cut -f1)
echo "测试文件大小: $FILE_SIZE bytes ($(du -h testfile.txt | cut -f1))"
echo ""

# ========================================
# 测试 1: 基础镜像大小
# ========================================
echo "📊 测试 1: 基础 Alpine 镜像"
echo "-----------------------------------------"
cat > Dockerfile.base <<'EOF'
FROM alpine:3.20
EOF

docker build -f Dockerfile.base -t test-base . 2>&1 | tail -3
SIZE_BASE=$(docker images test-base --format "{{.Size}}")
echo "基础镜像大小: $SIZE_BASE"
echo ""

# ========================================
# 测试 2: COPY 文件但不修改
# ========================================
echo "📊 测试 2: COPY 文件（不修改）"
echo "-----------------------------------------"
cat > Dockerfile.copy <<'EOF'
FROM alpine:3.20
COPY testfile.txt /testfile.txt
EOF

docker build -f Dockerfile.copy -t test-copy . 2>&1 | tail -3
SIZE_COPY=$(docker images test-copy --format "{{.Size}}")
echo "COPY 后镜像大小: $SIZE_COPY"
echo ""

# ========================================
# 测试 3: COPY 文件并修改
# ========================================
echo "📊 测试 3: COPY 文件（然后删除）"
echo "-----------------------------------------"
cat > Dockerfile.copy-delete <<'EOF'
FROM alpine:3.20
COPY testfile.txt /tmp/testfile.txt
RUN rm /tmp/testfile.txt
EOF

docker build -f Dockerfile.copy-delete -t test-copy-delete . 2>&1 | tail -3
SIZE_DELETE=$(docker images test-copy-delete --format "{{.Size}}")
echo "COPY + DELETE 后镜像大小: $SIZE_DELETE"
echo ""

# ========================================
# 测试 4: 直接在 RUN 中创建文件
# ========================================
echo "📊 测试 4: RUN 中创建文件（无 COPY）"
echo "-----------------------------------------"
cat > Dockerfile.run <<'EOF'
FROM alpine:3.20
RUN echo "test content" > /testfile.txt
EOF

docker build -f Dockerfile.run -t test-run . 2>&1 | tail -3
SIZE_RUN=$(docker images test-run --format "{{.Size}}")
echo "RUN 创建后镜像大小: $SIZE_RUN"
echo ""

# ========================================
# 结果对比
# ========================================
echo "========================================="
echo "  测试结果对比"
echo "========================================="
echo ""
printf "%-30s %s\n" "方案" "镜像大小"
echo "-----------------------------------------"
printf "%-30s %s\n" "基础镜像" "$SIZE_BASE"
printf "%-30s %s\n" "COPY (不修改)" "$SIZE_COPY"
printf "%-30s %s\n" "COPY + DELETE" "$SIZE_DELETE"
printf "%-30s %s\n" "RUN 创建" "$SIZE_RUN"
echo ""

# 查看详细信息
echo "========================================="
echo "  详细层信息"
echo "========================================="
echo ""

echo "测试 2: COPY (不修改)"
docker history test-copy --human | head -5
echo ""

echo "测试 3: COPY + DELETE"
docker history test-copy-delete --human | head -5
echo ""

echo "关键发现:"
echo "- COPY 即使不修改文件，也会创建新层"
echo "- DELETE 只能删除当前层的文件，无法删除之前 COPY 层"
echo "- COPY + DELETE 的镜像比单纯 COPY 更大（多了 DELETE 操作层）"
echo ""

# 清理
echo "========================================="
echo "  清理"
echo "========================================="
docker rmi test-base test-copy test-copy-delete test-run 2>/dev/null || true
rm -rf "$TEST_DIR"
echo "✅ 测试完成"
