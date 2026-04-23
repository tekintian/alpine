#!/bin/sh
# @Author: Tekin Tian
# @Date:   2022-11-06 10:44:54
# @Last Modified by:   Tekin Tian
# @Last Modified time: 2022-11-29 17:36:18
#
# https://github.com/tekintian/alpine
#
# Fail hard and fast
set -eo pipefail

WORK_DIR=$(cd $(dirname $0); pwd)

# 接收版本参数
if [ "x$1" = 'x' ]; then
   VERSION="3.17"
else
  VERSION=$1
fi

# 接收版本参数
if [ "x$2" = 'x' ]; then
   LTAG="N"
else
  LTAG=$2
fi


RELEASE_URL="https://github.com/tekintian/alpine/archive/refs/heads/master.tar.gz"
# 国内加速下载Github  https://gh.flyinbug.top/gh/{github下载地址}
GITHUB_MIRROR="https://gh.flyinbug.top/gh/"

SRC_URL="http://docker.lan.yunnan.ws"
#构建时间 2022-11-28T19:54:36
BUILD_DATE=`date +%Y-%m-%dT%H:%M:%S`

JDK_NAME="openjdk17"

JAVA_HOME="/usr/lib/jvm/java-17-openjdk"
# 
# APK mirror
# mirrors.tuna.tsinghua.edu.cn
# mirrors.aliyun.com
# 
APK_MIRROR="mirrors.aliyun.com"

EXTAG="_${VERSION}"

docker build -f ${WORK_DIR}/jdk.Dockerfile -t tekintian/alpine-openjdk:${VERSION}-${JDK_NAME} \
    --build-arg SRC_URL="${SRC_URL}" \
    --build-arg VERSION="${VERSION}" \
    --build-arg RELEASE_URL="${GITHUB_MIRROR}${RELEASE_URL}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg JDK_NAME="${JDK_NAME}" \
    --build-arg JAVA_HOME="${JAVA_HOME}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    ${WORK_DIR}

# 
# 获取容器中的java版本号, 最终的镜像名称为
# tekintian/alpine-openjdk:1.8.0_345-base_3.17
# docker pull tekintian/alpine-jre:8u352-8-tse
DJAVA_VER=$(docker run --rm tekintian/alpine-openjdk:${VERSION}-${JDK_NAME} java -version 2>&1 | grep "version " | cut -d'"' -f2)

if [ "$DJAVA_VER" ];then
    docker tag tekintian/alpine-openjdk:${VERSION}-${JDK_NAME} tekintian/alpine-openjdk:${DJAVA_VER}${EXTAG}
    docker push tekintian/alpine-openjdk:${DJAVA_VER}${EXTAG}
    docker rmi tekintian/alpine-openjdk:${VERSION}-${JDK_NAME}
else
    echo "\$DJAVA_VER JAVA版本信息获取失败！！"
fi

if [ "${LTAG}" != 'N' ];then
    docker tag tekintian/alpine-openjdk:${DJAVA_VER}${EXTAG} tekintian/alpine-openjdk:${LTAG}
    docker push tekintian/alpine-openjdk:${LTAG}
fi
