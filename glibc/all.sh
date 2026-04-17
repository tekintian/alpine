#!/bin/sh

# 生成 alpine3.6--- 3.15的容器
# 目前的glibc版本只支持 3.6到3.15的alpine
# 
WORK_DIR=$(cd $(dirname $0); pwd)

# for x in $(seq	6 17); \
# do \

# # echo "building Glibc alpine 3.${x}"
# ./build_glibc.sh 3.${x}

# 	# for y in $(seq	28 35); \
# 	#  do \
# 	#  	sh ${WORK_DIR}/build_glibc.sh 3.${x} "2.${y}-r0"
# 	# done

# done

for x in $(seq	24 35); \
do \

# echo "building Glibc alpine 3.${x}"
./build_glibc.sh 3.15 2.${x}-r0

done

