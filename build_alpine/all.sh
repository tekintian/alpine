#!/bin/sh

# PKGS: https://pkgs.alpinelinux.org/packages
# 版本列表: https://dl-cdn.alpinelinux.org/alpine/
# alpine 3.5以前的版本太老,很多都不支持, 比如tar的--strip-components,这里就不编译了
# 生成 alpine3.5--- 3.23的容器
for x in $(seq	5 23); \
do \

echo "building alpine 3.${x}"
./build.sh 3.${x}

done

