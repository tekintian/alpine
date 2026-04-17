# @Author: Tekin Tian
# @Date:   2022-11-06 10:44:54
# @Last Modified by:   Tekin Tian
# @Last Modified time: 2022-11-30 09:05:44
# 
# https://www.oracle.com/java/technologies/javase/javase8u211-later-archive-downloads.html
# 
set -eo pipefail

WORK_DIR=$(cd $(dirname $0); pwd)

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

SRC_URL="http://docker.lan.yunnan.ws"

# APK mirror
# mirrors.ustc.edu.cn
# mirrors.aliyun.com
# mirrors.tuna.tsinghua.edu.cn
# 
APK_MIRROR="mirrors.ustc.edu.cn"

#构建时间 2022-11-28T19:54:36
BUILD_DATE=`date +%Y-%m-%dT%H:%M:%S`

# 国内加速下载Github  https://gh.flyinbug.top/gh/{github下载地址}
GITHUB_MIRROR="https://gh.flyinbug.top/gh/"

# 注意glibc 2.35 版本不支持JAVA 8 如果是java8序列版本请使用 glibc 2.34级之前版本
# 
# 会报 /lib/amd64/jli/libjli.so: __rawmemchr: symbol not found
# 
docker build -f ${WORK_DIR}/glibc.Dockerfile -t tekintian/alpine-glibc:${GLIBC_VERSION}_${ALPINE_VERSION} \
      --build-arg SRC_URL="${SRC_URL}" \
      --build-arg GLIBC_VERSION="${GLIBC_VERSION}" \
      --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
      --build-arg APK_MIRROR="${APK_MIRROR}" \
      --build-arg GITHUB_MIRROR="${GITHUB_MIRROR}" \
      ${WORK_DIR}

docker build -f ${WORK_DIR}/glibc-i18n.Dockerfile -t tekintian/alpine-glibc:${GLIBC_VERSION}-i18n_${ALPINE_VERSION} \
      --build-arg SRC_URL="${SRC_URL}" \
      --build-arg GLIBC_VERSION="${GLIBC_VERSION}" \
      --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
      --build-arg APK_MIRROR="${APK_MIRROR}" \
      --build-arg GITHUB_MIRROR="${GITHUB_MIRROR}" \
    ${WORK_DIR}

docker push tekintian/alpine-glibc:${GLIBC_VERSION}_${ALPINE_VERSION}
docker push tekintian/alpine-glibc:${GLIBC_VERSION}-i18n_${ALPINE_VERSION}

