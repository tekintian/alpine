#!/bin/sh
set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
VERSION=$(basename "$WORK_DIR")

if [ ! -f "${WORK_DIR}/rootfs.tar.xz" ]; then
    echo "❌ Error: rootfs.tar.xz not found"
    echo "Please download from:"
    echo "  https://dl-cdn.alpinelinux.org/alpine/v${VERSION}/releases/x86_64/"
    exit 1
fi

# 检测构建环境
# GitHub Codespaces 会设置 CODESPACES=true 和 GITHUB_USER
# GitHub Actions 会设置 GITHUB_ACTIONS=true
if [ "${CODESPACES:-}" = "true" ] || [ -n "${GITHUB_USER:-}" ]; then
    BUILD_ENV="github"
    echo "==> 检测到 GitHub Codespaces 环境"
elif [ "${GITHUB_ACTIONS:-}" = "true" ]; then
    BUILD_ENV="github"
    echo "==> 检测到 GitHub Actions 环境"
else
    BUILD_ENV="local"
    echo "==> 检测到本地构建环境"
fi

echo "==> Building Alpine ${VERSION} (Legacy)..."
docker build -f "${WORK_DIR}/Dockerfile" \
    -t tekintian/alpine:${VERSION} \
    "${WORK_DIR}"

echo "==> Testing..."
if docker run --rm tekintian/alpine:${VERSION} cat /etc/alpine-release 2>/dev/null; then
    echo "✅ Alpine ${VERSION} build complete!"
else
    echo "⚠️  Build completed but test failed (expected for very old versions)"
fi

# ====================== 推送逻辑 ======================
if [ "$BUILD_ENV" = "github" ]; then
    echo ""
    echo "========================================="
    echo "  GitHub Actions - 推送到所有仓库"
    echo "========================================="
    
    # Docker Hub
    echo "📦 Pushing to Docker Hub..."
    docker push tekintian/alpine:${VERSION}
    echo "✅ Docker Hub done"
    
    # GHCR
    echo "📦 Pushing to GHCR..."
    docker tag tekintian/alpine:${VERSION} ghcr.io/tekintian/alpine:${VERSION}
    docker push ghcr.io/tekintian/alpine:${VERSION}
    docker rmi ghcr.io/tekintian/alpine:${VERSION}
    echo "✅ GHCR done"
    
    # 阿里云
    echo "📦 Pushing to Aliyun..."
    docker tag tekintian/alpine:${VERSION} registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${VERSION}
    docker push registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${VERSION}
    docker rmi registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${VERSION}
    echo "✅ Aliyun done"
    
else
    echo ""
    echo "========================================="
    echo "  本地环境 - 推送到 GHCR + 阿里云"
    echo "========================================="
    echo "⚠️  Skip Docker Hub"
    
    # GHCR
    echo "📦 Pushing to GHCR..."
    docker tag tekintian/alpine:${VERSION} ghcr.io/tekintian/alpine:${VERSION}
    docker push ghcr.io/tekintian/alpine:${VERSION}
    docker rmi ghcr.io/tekintian/alpine:${VERSION}
    echo "✅ GHCR done"
    
    # 阿里云
    echo "📦 Pushing to Aliyun..."
    docker tag tekintian/alpine:${VERSION} registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${VERSION}
    docker push registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${VERSION}
    docker rmi registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${VERSION}
    echo "✅ Aliyun done"
fi

echo ""
echo "✅ Alpine ${VERSION} build + push complete!"
