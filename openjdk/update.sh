#!/bin/sh
# OpenJDK 快速更新脚本
# 构建指定 Alpine 版本的所有 OpenJDK 变体
#
# 用法: ./update.sh [alpine_version]
# 示例: ./update.sh 3.20

set -eu

WORK_DIR=$(cd "$(dirname "$0")"; pwd)

# 接收版本参数
ALPINE_VERSION="${1:-3.20}"

echo "========================================="
echo "  OpenJDK Update Script"
echo "  Alpine Version: ${ALPINE_VERSION}"
echo "========================================="

# OpenJDK 8
echo ""
echo "📦 Building OpenJDK 8..."
cd "${WORK_DIR}/8"
./build.sh "${ALPINE_VERSION}" "-jre"
./build.sh "${ALPINE_VERSION}" "-jdk"

# OpenJDK 11
echo ""
echo "📦 Building OpenJDK 11..."
cd "${WORK_DIR}/11"
./build.sh "${ALPINE_VERSION}" "-jre"
./build.sh "${ALPINE_VERSION}" "-jdk"

# OpenJDK 17
echo ""
echo "📦 Building OpenJDK 17..."
cd "${WORK_DIR}/17"
./build.sh "${ALPINE_VERSION}" "-jre"
./build.sh "${ALPINE_VERSION}" "-jdk"

# OpenJDK 21
echo ""
echo "📦 Building OpenJDK 21..."
cd "${WORK_DIR}/21"
./build.sh "${ALPINE_VERSION}" "-jre"
./build.sh "${ALPINE_VERSION}" "-jdk"

# OpenJDK 25
echo ""
echo "📦 Building OpenJDK 25..."
cd "${WORK_DIR}/25"
./build.sh "${ALPINE_VERSION}" "-jre"
./build.sh "${ALPINE_VERSION}" "-jdk"

echo ""
echo "========================================="
echo "  ✅ All OpenJDK builds complete!"
echo "========================================="