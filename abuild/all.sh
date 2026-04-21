#!/bin/sh

# PKGS: https://pkgs.alpinelinux.org/packages
# 版本列表: https://dl-cdn.alpinelinux.org/alpine/
# 生成 alpine3.1--- 3.23的容器
for x in $(seq	1 23); \
do \

echo "building alpine 3.${x}"
./build.sh 3.${x}

done

