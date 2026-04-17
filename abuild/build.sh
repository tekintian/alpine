#!/bin/sh
# @Author: Tekin Tian
# @Date:   2022-11-06 10:44:54
# @Last Modified by:   tekintian
# @Last Modified time: 2024-12-23 10:07:28
#
# https://github.com/tekintian/alpine
#
# Fail hard and fast
set -eo pipefail

WORK_DIR=$(cd $(dirname $0); pwd)

# 接收版本参数
if [ "x$1" = 'x' ]; then
   ALPINE_VERSION="3.17"
else
  ALPINE_VERSION=$1
fi

# 第二个参数默认是N 即表示不推送到远程
if [ "x$2" = 'x' ]; then
   LTAG="N"
else
  LTAG=$2
fi


# RELEASE_URL="https://github.com/tekintian/alpine/archive/refs/heads/master.tar.gz"
# 国内加速下载Github  https://gh.flyinbug.top/gh/{github下载地址}
GITHUB_MIRROR=""

#构建时间 2022-11-28T19:54:36
BUILD_DATE=`date +%Y-%m-%dT%H:%M:%S`

# APK mirror
# mirrors.ustc.edu.cn
# mirrors.aliyun.com
# mirrors.tuna.tsinghua.edu.cn
# 官方默认的CDN
# dl-cdn.alpinelinux.org
APK_MIRROR="dl-cdn.alpinelinux.org"

# --build-arg RELEASE_URL="${GITHUB_MIRROR}${RELEASE_URL}" \
# 
docker build -f ${WORK_DIR}/Dockerfile -t tekintian/alpine:${ALPINE_VERSION} \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    ${WORK_DIR}

docker push tekintian/alpine:${ALPINE_VERSION}

if [ "${LTAG}" != 'N' ];then
    docker tag tekintian/alpine:${ALPINE_VERSION} tekintian/alpine:${LTAG}
    docker push tekintian/alpine:${LTAG}
fi


docker tag tekintian/alpine:${ALPINE_VERSION} ghcr.io/tekintian/alpine:${ALPINE_VERSION}
docker push ghcr.io/tekintian/alpine:${ALPINE_VERSION}
docker rmi ghcr.io/tekintian/alpine:${ALPINE_VERSION}


docker tag tekintian/alpine:${ALPINE_VERSION} registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${ALPINE_VERSION}
docker pull registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${ALPINE_VERSION}
docker rmi registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${ALPINE_VERSION}

