#!/bin/sh
# OpenJDK 25 批量构建脚本
# 构建所有 Alpine 版本的 JRE 和 JDK

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
cd ${WORK_DIR}
echo "Working directory: ${WORK_DIR}"

# OpenJDK 25 支持 Alpine 3.23+
echo "========================================="
echo "  Building OpenJDK 25 for Alpine 3.23"
echo "========================================="

for x in $(seq 23 23); do
    echo ""
    echo "📦 Building Alpine 3.${x}..."
    
    # 构建 JRE (jre-headless)
    ./build.sh 3.${x} "-jre"
    
    # 构建 JDK
    ./build.sh 3.${x} "-jdk"
done

echo ""
echo "========================================="
echo "  ✅ All OpenJDK 25 builds complete!"
echo "========================================="
