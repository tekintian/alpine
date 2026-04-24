#!/bin/sh
# @Author: Tekin Tian
# @Date:   2022-11-06 10:44:54
# @Last Modified by:   Tekin Tian
# @Last Modified time: 2022-11-29 17:32:30
#
# https://github.com/tekintian/alpine
#
# Fail hard and fast
set -eo pipefail

WORK_DIR=$(cd "$(dirname "$0")"; pwd)
SCRIPTS_DIR="$(cd "${WORK_DIR}/../../scripts"; pwd)"

# 加载推送库
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    . "${SCRIPTS_DIR}/push-lib.sh"
else
    echo "⚠️  Warning: push-lib.sh not found, using basic push logic"
fi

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


#构建时间 2022-11-28T19:54:36
BUILD_DATE=`date +%Y-%m-%dT%H:%M:%S`

JDK_NAME="openjdk8"

JAVA_HOME="/usr/lib/jvm/java-1.8-openjdk"
# 
# APK 软件源 dl-cdn.alpinelinux.org（可改为国内镜像加速）,
# 如：mirrors.aliyun.com, mirrors.tuna.tsinghua.edu.cn, mirrors.ustc.edu.cn
APK_MIRROR="dl-cdn.alpinelinux.org"
# APK_MIRROR="mirrors.ustc.edu.cn"

EXTAG="_${VERSION}"

docker build -f ${WORK_DIR}/jdk.Dockerfile -t tekintian/alpine-openjdk:${VERSION}-${JDK_NAME} \
    --build-arg VERSION="${VERSION}" \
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

else
    echo "\$DJAVA_VER JAVA版本信息获取失败！！"
fi


# 推送
if [ -f "${SCRIPTS_DIR}/push-lib.sh" ]; then
    echo ""
    smart_push "alpine-openjdk" "${ALPINE_VERSION}-${JDK_NAME}-${JAVA_VER}" "false"
    cleanup_tags "alpine-openjdk" "${ALPINE_VERSION}-${JDK_NAME}"
fi

echo ""
echo "========================================="
echo "  ✅ OpenJDK ${JDK_NAME}-${JAVA_VER} build complete!"
echo "========================================="
