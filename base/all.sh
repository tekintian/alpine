#!/bin/sh

# PKGS: https://pkgs.alpinelinux.org/packages
# 版本列表: https://dl-cdn.alpinelinux.org/alpine/
# 3.2-3.23
WORK_DIR=$(cd "$(dirname "$0")"; pwd)
cd ${WORK_DIR}
echo "working dir: ${WORK_DIR}"

for x in $(seq 2 23); do
    echo "building alpine 3.${x}"
    ./build.sh 3.${x}
done
