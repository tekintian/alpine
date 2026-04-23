#!/bin/sh

# PKGS: https://pkgs.alpinelinux.org/packages
# 版本列表: https://dl-cdn.alpinelinux.org/alpine/
# 只构建现代版本 (3.9+)
# 遗留版本 (3.0-3.8) 请使用 legacy/ 目录

for x in $(seq 9 23); do
    echo "building alpine 3.${x}"
    ./build.sh 3.${x}
done
