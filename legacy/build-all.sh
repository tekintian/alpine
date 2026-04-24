#!/bin/sh
set -eu

echo "========================================="
echo "  Building Legacy Alpine Versions"
echo "========================================="
echo ""

VERSIONS="3.0 3.1 3.2 3.3 3.4 3.5 3.6 3.7 3.8"
SUCCESS=0
FAILED=0

for ALPINE_VERSION in $VERSIONS; do
    DIR="$(dirname "$0")/${ALPINE_VERSION}"
    
    if [ -d "$DIR" ] && [ -f "${DIR}/build.sh" ]; then
        echo ""
        echo "📦 Building Alpine ${ALPINE_VERSION}..."
        echo "-----------------------------------------"
        
        cd "$DIR"
        if ./build.sh; then
            SUCCESS=$((SUCCESS + 1))
        else
            echo "⚠️  Failed to build ${ALPINE_VERSION}, continuing..."
            FAILED=$((FAILED + 1))
        fi
        cd - > /dev/null
    else
        echo "⚠️  Skipping ${ALPINE_VERSION} (not found or no build.sh)"
        FAILED=$((FAILED + 1))
    fi
done

echo ""
echo "========================================="
echo "  Build Summary"
echo "========================================="
echo "✅ Success: ${SUCCESS}"
echo "❌ Failed: ${FAILED}"
echo "========================================="
