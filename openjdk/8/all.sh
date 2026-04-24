#!/bin/sh
WORK_DIR=$(cd "$(dirname "$0")"; pwd)
cd ${WORK_DIR}
echo "working dir: ${WORK_DIR}"

# 生成 alpine3.3--- 3.17的容器
# openjdk1.8 on alpine3.3--3.17
# 
for x in $(seq 3 17); \
do \

echo "building alpine 3.${x}"
./build.sh 3.${x} "-jre"
./build.sh 3.${x} "-jre-base"
# ./build_jdk.sh 3.${x}

done

# docker run --rm esbase java -version 2>&1 | sed '1!d' | sed -e 's/"//g' | awk '{print $3}'
# 
# DJAVA_VER=$(docker run --rm tekintian/alpine-openjdk:${VERSION}-${JDK_NAME} java -version 2>&1 | grep "version " | cut -d'"' -f2)
# echo $DJ_VER



