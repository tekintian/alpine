#!/bin/bash
# @Author: Tekin Tian
# @Description: Helper script to prepare local resources for faster builds
# @Usage: ./prepare-resources.sh [version]

set -eu

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RESOURCES_DIR="${SCRIPT_DIR}/resources"
ALPINE_VERSION="${1:-3.20}"
ENVSUBST_VERSION="2.2.0"

echo "========================================="
echo "  Prepare Local Resources for OpenJDK Build"
echo "========================================="
echo ""

# Create resources directory
mkdir -p "${RESOURCES_DIR}"
echo "📁 Resources directory: ${RESOURCES_DIR}"
echo ""

# Function to check if file exists and is valid
check_file() {
    local file="$1"
    local desc="$2"
    
    if [ -f "$file" ] && [ -s "$file" ]; then
        echo "✅ $desc: $(basename $file) ($(du -h "$file" | cut -f1))"
        return 0
    else
        echo "❌ $desc: Not found or empty"
        return 1
    fi
}

# Check existing resources
echo "Checking existing resources..."
echo "-----------------------------------------"
check_file "${RESOURCES_DIR}/envsubst" "envsubst binary" || true
check_file "${RESOURCES_DIR}/zoneinfo.zip" "zoneinfo data" || true
echo ""

# Ask user what to do
echo "What would you like to do?"
echo "1) Download fresh resources from GitHub/Alpine (requires internet)"
echo "2) Copy from existing Docker image (requires Docker)"
echo "3) Skip (use existing resources)"
echo ""
read -p "Enter choice [1-3]: " choice

case $choice in
    1)
        echo ""
        echo "Downloading from GitHub and Alpine..."
        echo "-----------------------------------------"
        
        # Download envsubst
        echo "📥 Downloading envsubst v${ENVSUBST_VERSION}..."
        if command -v wget &> /dev/null; then
            wget -O /tmp/envsubst.tar.gz \
                "https://github.com/tekintian/envsubst/archive/refs/tags/v${ENVSUBST_VERSION}.tar.gz"
        elif command -v curl &> /dev/null; then
            curl -L -o /tmp/envsubst.tar.gz \
                "https://github.com/tekintian/envsubst/archive/refs/tags/v${ENVSUBST_VERSION}.tar.gz"
        else
            echo "❌ Error: Neither wget nor curl is available"
            exit 1
        fi
        
        echo "🔨 Building envsubst..."
        mkdir -p /tmp/envsubst-build
        tar -xzf /tmp/envsubst.tar.gz -C /tmp/envsubst-build --strip-components=1
        cd /tmp/envsubst-build
        make clean || true
        make
        make install
        cp /usr/local/bin/envsubst "${RESOURCES_DIR}/envsubst"
        chmod +x "${RESOURCES_DIR}/envsubst"
        cd - > /dev/null
        rm -rf /tmp/envsubst-build /tmp/envsubst.tar.gz
        
        echo "✅ envsubst downloaded and built successfully"
        echo ""
        
        # Download zoneinfo
        echo "📥 Downloading timezone data from Alpine ${ALPINE_VERSION}..."
        docker run --rm alpine:${ALPINE_VERSION} sh -c 'apk add --no-cache tzdata zip && \
            cd /usr/share && zip -r /tmp/zoneinfo.zip zoneinfo/'
        
        # Extract from container
        CONTAINER_ID=$(docker create alpine:${ALPINE_VERSION})
        docker cp ${CONTAINER_ID}:/usr/share/zoneinfo /tmp/zoneinfo-temp
        docker rm ${CONTAINER_ID} > /dev/null
        
        # Create zip file
        cd /tmp/zoneinfo-temp
        zip -r "${RESOURCES_DIR}/zoneinfo.zip" . > /dev/null
        cd - > /dev/null
        rm -rf /tmp/zoneinfo-temp
        
        echo "✅ Timezone data downloaded successfully"
        ;;
        
    2)
        echo ""
        echo "Copying from existing Docker image..."
        echo "-----------------------------------------"
        
        # Check if we have a built image
        if docker image inspect tekintian/alpine:${ALPINE_VERSION} > /dev/null 2>&1; then
            echo "📦 Using tekintian/alpine:${ALPINE_VERSION} as source..."
            
            # Extract envsubst
            echo "📥 Extracting envsubst..."
            CONTAINER_ID=$(docker create tekintian/alpine:${ALPINE_VERSION})
            docker cp ${CONTAINER_ID}:/usr/bin/envsubst "${RESOURCES_DIR}/envsubst"
            chmod +x "${RESOURCES_DIR}/envsubst"
            docker rm ${CONTAINER_ID} > /dev/null
            
            # Extract zoneinfo
            echo "📥 Extracting timezone data..."
            CONTAINER_ID=$(docker create tekintian/alpine:${ALPINE_VERSION})
            docker cp ${CONTAINER_ID}:/usr/share/zoneinfo /tmp/zoneinfo-temp
            docker rm ${CONTAINER_ID} > /dev/null
            
            cd /tmp/zoneinfo-temp
            zip -r "${RESOURCES_DIR}/zoneinfo.zip" . > /dev/null
            cd - > /dev/null
            rm -rf /tmp/zoneinfo-temp
            
            echo "✅ Resources copied successfully"
        else
            echo "❌ Error: Image tekintian/alpine:${ALPINE_VERSION} not found"
            echo "   Please build it first or use option 1"
            exit 1
        fi
        ;;
        
    3)
        echo ""
        echo "⏭️  Skipping resource preparation"
        echo "   Using existing files in ${RESOURCES_DIR}"
        ;;
        
    *)
        echo "❌ Invalid choice"
        exit 1
        ;;
esac

echo ""
echo "========================================="
echo "  Resource Preparation Complete!"
echo "========================================="
echo ""
echo "Resources location: ${RESOURCES_DIR}"
echo ""
ls -lh "${RESOURCES_DIR}/"
echo ""
echo "Next steps:"
echo "  1. Build with local resources:"
echo "     docker build --build-arg USE_LOCAL_RESOURCES=true -t tekintian/alpine-openjdk:17 ."
echo ""
echo "  2. Or use the build script:"
echo "     ./build.sh ${ALPINE_VERSION}"
echo ""
