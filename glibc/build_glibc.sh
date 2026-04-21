#!/bin/bash
# @Author: Tekin Tian
# @Date:   2022-11-06 10:44:54
# @Last Modified by:   Tekin Tian
# @Last Modified time: 2022-11-30 09:05:44
# 
# https://www.oracle.com/java/technologies/javase/javase8u211-later-archive-downloads.html
# 
set -eo pipefail

WORK_DIR=$(cd $(dirname $0); pwd)
LOG_FILE="${WORK_DIR}/build.log"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

error_exit() {
    log "ERROR: $1"
    exit 1
}

trap 'error_exit "Build failed at line $LINENO"' ERR

log "Starting glibc build process"

# 接收版本参数
if [ "x$1" = 'x' ]; then
   ALPINE_VERSION="3.15"
else
  ALPINE_VERSION=$1
fi

if [ "x$2" = 'x' ]; then
   GLIBC_VERSION="2.28-r0"
else
  GLIBC_VERSION=$2
fi

log "Building Alpine ${ALPINE_VERSION} with glibc ${GLIBC_VERSION}"
 
# 版本兼容性检查
check_compatibility() {
    local alpine_major=$(echo $ALPINE_VERSION | cut -d. -f2)
    local glibc_major=$(echo $GLIBC_VERSION | cut -d. -f2)
    
    # glibc 2.35+ 不支持 Java 8
    if [ "$glibc_major" -ge 35 ]; then
        log "WARNING: glibc ${GLIBC_VERSION} does not support Java 8"
        log "For Java 8 compatibility, use glibc 2.34 or earlier"
    fi
    
    # Alpine 版本检查
    if [ "$alpine_major" -gt 15 ]; then
        log "WARNING: glibc support for Alpine ${ALPINE_VERSION} may be limited"
        log "Recommended Alpine versions: 3.6 - 3.15"
    fi
}
 

# APK mirror
# mirrors.ustc.edu.cn
# mirrors.aliyun.com
# mirrors.tuna.tsinghua.edu.cn
# 
APK_MIRROR="dl-cdn.alpinelinux.org"

#构建时间 2022-11-28T19:54:36
BUILD_DATE=`date +%Y-%m-%dT%H:%M:%S`

# 国内加速下载Github  https://gh.flyinbug.top/gh/{github下载地址}
GITHUB_MIRROR=""

# 注意glibc 2.35 版本不支持JAVA 8 如果是java8序列版本请使用 glibc 2.34级之前版本
# 
# 会报 /lib/amd64/jli/libjli.so: __rawmemchr: symbol not found
# 
docker build -f ${WORK_DIR}/glibc.Dockerfile -t tekintian/alpine-glibc:${GLIBC_VERSION}_${ALPINE_VERSION} \
      --build-arg GLIBC_VERSION="${GLIBC_VERSION}" \
      --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
      --build-arg APK_MIRROR="${APK_MIRROR}" \
      --build-arg GITHUB_MIRROR="${GITHUB_MIRROR}" \
      ${WORK_DIR}

docker build -f ${WORK_DIR}/glibc-i18n.Dockerfile -t tekintian/alpine-glibc:${GLIBC_VERSION}-i18n_${ALPINE_VERSION} \
      --build-arg GLIBC_VERSION="${GLIBC_VERSION}" \
      --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
      --build-arg APK_MIRROR="${APK_MIRROR}" \
      --build-arg GITHUB_MIRROR="${GITHUB_MIRROR}" \
    ${WORK_DIR}

docker push tekintian/alpine-glibc:${GLIBC_VERSION}_${ALPINE_VERSION}
docker push tekintian/alpine-glibc:${GLIBC_VERSION}-i18n_${ALPINE_VERSION}

docker tag tekintian/alpine-glibc:${GLIBC_VERSION}_${ALPINE_VERSION} ghcr.io/tekintian/alpine-glibc:${GLIBC_VERSION}_${ALPINE_VERSION}
docker tag tekintian/alpine-glibc:${GLIBC_VERSION}-i18n_${ALPINE_VERSION} ghcr.io/tekintian/alpine-glibc:${GLIBC_VERSION}-i18n_${ALPINE_VERSION}

docker push ghcr.io/tekintian/alpine-glibc:${GLIBC_VERSION}_${ALPINE_VERSION}
docker push ghcr.io/tekintian/alpine-glibc:${GLIBC_VERSION}-i18n_${ALPINE_VERSION}

docker rmi ghcr.io/tekintian/alpine-glibc:${GLIBC_VERSION}_${ALPINE_VERSION}
docker rmi ghcr.io/tekintian/alpine-glibc:${GLIBC_VERSION}-i18n_${ALPINE_VERSION}

docker tag tekintian/alpine-glibc:${GLIBC_VERSION}_${ALPINE_VERSION} registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${ALPINE_VERSION}-glibc-${GLIBC_VERSION}
docker tag tekintian/alpine-glibc:${GLIBC_VERSION}-i18n_${ALPINE_VERSION} registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${ALPINE_VERSION}-glibc-i18n-${GLIBC_VERSION}

docker push registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${ALPINE_VERSION}-glibc-${GLIBC_VERSION}
docker push registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${ALPINE_VERSION}-glibc-i18n-${GLIBC_VERSION}

docker rmi registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${ALPINE_VERSION}-glibc-${GLIBC_VERSION}
docker rmi registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:${ALPINE_VERSION}-glibc-i18n-${GLIBC_VERSION}
