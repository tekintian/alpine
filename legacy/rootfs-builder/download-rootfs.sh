#!/bin/sh
set -eu

BASE_URL="https://dl-cdn.alpinelinux.org/alpine"

# 版本映射
get_full_version() {
    case $1 in
        3.0) echo "3.0.7" ;;
        3.1) echo "3.1.6" ;;
        3.2) echo "3.2.8" ;;
        3.3) echo "3.3.6" ;;
        3.4) echo "3.4.6" ;;
        3.5) echo "3.5.3" ;;
        3.6) echo "3.6.5" ;;
        3.7) echo "3.7.3" ;;
        3.8) echo "3.8.5" ;;
        *) echo "" ;;
    esac
}

download_rootfs() {
    ALPINE_VERSION=$1
    FULL_VERSION=$(get_full_version $ALPINE_VERSION)
    
    if [ -z "$FULL_VERSION" ]; then
        echo "⚠️  Unknown version: ${ALPINE_VERSION}"
        return 1
    fi
    
    DIR="$(dirname "$0")/../${ALPINE_VERSION}"
    mkdir -p "$DIR"
    
    OUTPUT="${DIR}/rootfs.tar.xz"
    
    if [ -f "$OUTPUT" ]; then
        echo "✅ ${ALPINE_VERSION}: Already exists"
        return 0
    fi
    
    URL="${BASE_URL}/v${ALPINE_VERSION}/releases/x86_64/alpine-minirootfs-${FULL_VERSION}-x86_64.tar.gz"
    
    echo "📥 Downloading ${ALPINE_VERSION}..."
    if wget -q -O "/tmp/alpine-${ALPINE_VERSION}.tar.gz" "$URL"; then
        gzip -d "/tmp/alpine-${ALPINE_VERSION}.tar.gz"
        xz -c "/tmp/alpine-${ALPINE_VERSION}.tar" > "$OUTPUT"
        rm "/tmp/alpine-${ALPINE_VERSION}.tar"
        
        SIZE=$(du -h "$OUTPUT" | cut -f1)
        echo "✅ ${ALPINE_VERSION}: Downloaded (${SIZE})"
    else
        echo "❌ ${ALPINE_VERSION}: Download failed"
        return 1
    fi
}

echo "========================================="
echo "  Downloading Legacy Alpine Rootfs"
echo "========================================="
echo ""

for ALPINE_VERSION in 3.0 3.1 3.2 3.3 3.4 3.5 3.6 3.7 3.8; do
    download_rootfs $ALPINE_VERSION || true
done

echo ""
echo "========================================="
echo "  Download Complete!"
echo "========================================="
