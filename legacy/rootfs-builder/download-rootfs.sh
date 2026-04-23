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
    VERSION=$1
    FULL_VERSION=$(get_full_version $VERSION)
    
    if [ -z "$FULL_VERSION" ]; then
        echo "⚠️  Unknown version: ${VERSION}"
        return 1
    fi
    
    DIR="$(dirname "$0")/../${VERSION}"
    mkdir -p "$DIR"
    
    OUTPUT="${DIR}/rootfs.tar.xz"
    
    if [ -f "$OUTPUT" ]; then
        echo "✅ ${VERSION}: Already exists"
        return 0
    fi
    
    URL="${BASE_URL}/v${VERSION}/releases/x86_64/alpine-minirootfs-${FULL_VERSION}-x86_64.tar.gz"
    
    echo "📥 Downloading ${VERSION}..."
    if wget -q -O "/tmp/alpine-${VERSION}.tar.gz" "$URL"; then
        gzip -d "/tmp/alpine-${VERSION}.tar.gz"
        xz -c "/tmp/alpine-${VERSION}.tar" > "$OUTPUT"
        rm "/tmp/alpine-${VERSION}.tar"
        
        SIZE=$(du -h "$OUTPUT" | cut -f1)
        echo "✅ ${VERSION}: Downloaded (${SIZE})"
    else
        echo "❌ ${VERSION}: Download failed"
        return 1
    fi
}

echo "========================================="
echo "  Downloading Legacy Alpine Rootfs"
echo "========================================="
echo ""

for VERSION in 3.0 3.1 3.2 3.3 3.4 3.5 3.6 3.7 3.8; do
    download_rootfs $VERSION || true
done

echo ""
echo "========================================="
echo "  Download Complete!"
echo "========================================="
