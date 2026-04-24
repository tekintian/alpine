#!/bin/sh

# PKGS: https://pkgs.alpinelinux.org/packages
# 版本列表: https://dl-cdn.alpinelinux.org/alpine/

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
cd ${WORK_DIR}
echo "working dir: ${WORK_DIR}"

# 只构建 3.6+ 版本,之前的版本tse可能无法正常工作
for x in $(seq 6 23); do
    echo "building alpine 3.${x}"
    ./build.sh 3.${x}
done
