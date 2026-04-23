#!/bin/bash
# 镜像大小对比测试脚本
# 用途：验证本地 COPY vs 容器内编译的镜像大小差异

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEST_DIR="${SCRIPT_DIR}/test-size"

echo "========================================="
echo "  Docker 镜像大小对比测试"
echo "========================================="
echo ""

# 创建测试目录
mkdir -p "${TEST_DIR}"
cd "${TEST_DIR}"

# 准备测试文件（envsubst 二进制）
echo "📦 准备测试文件..."
if [ ! -f "../17/resources/envsubst" ]; then
    echo "❌ 错误：找不到 resources/envsubst"
    echo "   请先运行: cd ../17 && ./prepare-resources.sh"
    exit 1
fi

cp ../17/resources/envsubst ./envsubst
chmod +x ./envsubst
echo "✅ 测试文件准备完成"
echo ""

# ========================================
# 测试 1: 本地 COPY
# ========================================
echo "🧪 测试 1: 本地 COPY 方式"
echo "-----------------------------------------"

cat > Dockerfile.copy <<'EOF'
FROM alpine:3.20
COPY envsubst /usr/bin/envsubst
RUN chmod +x /usr/bin/envsubst
EOF

echo "构建中..."
docker build -f Dockerfile.copy -t test-copy . 2>&1 | tail -5
SIZE_COPY=$(docker images test-copy --format "{{.Size}}")
echo "✅ 完成！镜像大小: $SIZE_COPY"
echo ""

# ========================================
# 测试 2: 容器内编译（单阶段）
# ========================================
echo "🧪 测试 2: 容器内编译（单阶段）"
echo "-----------------------------------------"

cat > Dockerfile.build <<'EOF'
FROM alpine:3.20

RUN apk add --no-cache --virtual .build-deps \
      wget gcc make libc-dev && \
    wget -O /tmp/envsubst.tar.gz \
      https://github.com/tekintian/envsubst/archive/refs/tags/v2.2.0.tar.gz && \
    tar -xzf /tmp/envsubst.tar.gz -C /tmp && \
    cd /tmp/envsubst-* && make && make install && \
    apk del --purge .build-deps && \
    rm -rf /tmp/* /var/cache/apk/*
EOF

echo "构建中...（这可能需要几分钟）"
docker build -f Dockerfile.build -t test-build . 2>&1 | tail -5
SIZE_BUILD=$(docker images test-build --format "{{.Size}}")
echo "✅ 完成！镜像大小: $SIZE_BUILD"
echo ""

# ========================================
# 测试 3: 多阶段构建
# ========================================
echo "🧪 测试 3: 多阶段构建"
echo "-----------------------------------------"

cat > Dockerfile.multistage <<'EOF'
FROM alpine:3.20 AS builder

RUN apk add --no-cache --virtual .build-deps \
      wget gcc make libc-dev && \
    wget -O /tmp/envsubst.tar.gz \
      https://github.com/tekintian/envsubst/archive/refs/tags/v2.2.0.tar.gz && \
    tar -xzf /tmp/envsubst.tar.gz -C /tmp && \
    cd /tmp/envsubst-* && make && make install

FROM alpine:3.20
COPY --from=builder /usr/local/bin/envsubst /usr/bin/envsubst
RUN chmod +x /usr/bin/envsubst
EOF

echo "构建中...（这可能需要几分钟）"
docker build -f Dockerfile.multistage -t test-multistage . 2>&1 | tail -5
SIZE_MULTI=$(docker images test-multistage --format "{{.Size}}")
echo "✅ 完成！镜像大小: $SIZE_MULTI"
echo ""

# ========================================
# 测试结果汇总
# ========================================
echo "========================================="
echo "  测试结果汇总"
echo "========================================="
echo ""
printf "%-25s %s\n" "方案" "镜像大小"
echo "-----------------------------------------"
printf "%-25s %s\n" "本地 COPY" "$SIZE_COPY"
printf "%-25s %s\n" "容器内编译（单阶段）" "$SIZE_BUILD"
printf "%-25s %s\n" "多阶段构建" "$SIZE_MULTI"
echo ""

# 转换为字节进行精确比较
BYTES_COPY=$(docker images test-copy --format "{{.Size}}")
BYTES_BUILD=$(docker images test-build --format "{{.Size}}")
BYTES_MULTI=$(docker images test-multistage --format "{{.Size}}")

echo "详细分析:"
echo "-----------------------------------------"
docker history test-copy --no-trunc | head -5
echo ""
echo "-----------------------------------------"
docker history test-build --no-trunc | head -5
echo ""
echo "-----------------------------------------"
docker history test-multistage --no-trunc | head -5
echo ""

# ========================================
# 清理
# ========================================
echo "========================================="
echo "  清理测试环境"
echo "========================================="
echo ""
read -p "是否删除测试镜像？(y/n): " cleanup
if [ "$cleanup" = "y" ]; then
    docker rmi test-copy test-build test-multistage 2>/dev/null || true
    echo "✅ 测试镜像已删除"
fi

read -p "是否删除测试目录？(y/n): " cleanup_dir
if [ "$cleanup_dir" = "y" ]; then
    cd ..
    rm -rf "${TEST_DIR}"
    echo "✅ 测试目录已删除"
fi

echo ""
echo "测试完成！"
