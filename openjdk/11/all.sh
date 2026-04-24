#!/bin/sh
# OpenJDK 11 批量构建脚本
# 构建所有 Alpine 版本的 JRE 和 JDK

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
cd ${WORK_DIR}
echo "Working directory: ${WORK_DIR}"

# OpenJDK 11 支持 Alpine 3.10 - 3.23
echo "========================================="
echo "  Building OpenJDK 11 for Alpine 3.10-3.23"
echo "========================================="

for x in $(seq 10 23); do
    echo ""
    echo "📦 Building Alpine 3.${x}..."
    
    # 构建 JRE (jre-headless)
    ./build.sh 3.${x} "-jre"
    
    # 构建 JDK
    ./build.sh 3.${x} "-jdk"
done

echo ""
echo "========================================="
echo "  ✅ All OpenJDK 11 builds complete!"
echo "========================================="



