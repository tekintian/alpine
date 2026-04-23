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
