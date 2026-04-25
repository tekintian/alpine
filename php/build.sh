#!/usr/local/bin/bash
# @Author: Tekin Tian
# @Date:   2022-11-06 10:44:54
# @Last Modified by:   Tekin Tian
# @Last Modified time: 2023-04-27 08:57:43
# build.sh -v 8.0.28 -a 3.15 -
#
# https://www.php.net/downloads
#
# set -Eeuo pipefail

# cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

WORK_DIR="$(cd $(dirname $0) >/dev/null 2>&1 && pwd )"
[ -d "${WORK_DIR}" ] || { echo "FATAL: no current dir (maybe running in zsh?)";  exit 1; }

cd ${WORK_DIR}

# build.sh -v PHP版本 -a ALPINE版本 -s 文件sha256 -u 发行URL
while getopts ":v:f:u:m:" opt
do
    case $opt in
        v)
            PHP_VERSION=$OPTARG;;
        a)
            ALPINE_VERSION=$OPTARG;;
        s)
            TAR_SHA256=$OPTARG;;
        u)
            RELEASE_URL="$OPTARG";;
        ?)
        echo "Unknown parameter"
        exit 1;;
    esac
done

PHP_VERSION=${PHP_VERSION:-"8.2.15"}
ALPINE_VERSION=${ALPINE_VERSION:-"3.16"}
TAR_SHA256=${TAR_SHA256:-""}

# 获取远程最新版本nacos
function get_latest_version(){
  version=$(curl -w "%{url_effective}" -I -L -s -S https://github.com/alibaba/nacos/releases/latest -o /dev/null | sed -e "s|.*/||")
  if [ ! -z $version ];then
    PHP_VERSION=$version
  fi
}
# 如果版本为latest, 则调用函数自动获取远程版本信息。
if [ $PHP_VERSION == latest ];then
  get_latest_version
fi



if [ -z ${RELEASE_URL} ];then
  # php官方下载较慢，可以采用下载工具下载后放到本地 https://www.php.net/downloads
  RELEASE_URL="http://docker.lan.yunnan.ws/php-${PHP_VERSION}.tar.xz"
fi

#定义函数check_http：
#使用curl命令检查http服务器的状态
#-m设置curl不管访问成功或失败，最大消耗的时间为5秒，5秒连接服务为相应则视为无法连接
#-s设置静默连接，不显示连接时的连接速度、时间消耗等信息
#-o将curl下载的页面内容导出到/dev/null(默认会在屏幕显示页面内容)
#-w设置curl命令需要显示的内容%{http_code}，指定curl返回服务器的状态码
check_http(){
  status_code=$(curl -m 5 -so /dev/null -w %{http_code} $1)
}

# 检测本地服务器上面是否存在指定的文件，如果不存在，则使用远程的
#
check_http $RELEASE_URL
if [[ $status_code != 200 ]]; then
  echo "本地服务器上不存在文件 php-${PHP_VERSION}.tar.xz ，\n使用远程文件：https://www.php.net/distributions/php-${PHP_VERSION}.tar.xz ！"
  RELEASE_URL="https://www.php.net/distributions/php-${PHP_VERSION}.tar.xz"
  check_http $RELEASE_URL
  if [ $status_code -ne 200 ];then
    echo "指定的PHP版本 ${PHP_VERSION} 不存在！"
    exit 1
  fi
fi

#
# php工作目录 官方默认  /var/www/html
#
PHP_WORK_DIR="/var/www/html"

# 替换版本号中的+为 -
VERSION=$(echo ${PHP_VERSION}|sed -e 's/+/-/g')

# 扩展TAG
TAG_EX="_${ALPINE_VERSION}"

# 最终build的TAG
TAG="${VERSION}${TAG_EX}"

# 从版本号（8.2.0）获取主版本 如： 8
M_VER=$(echo ${PHP_VERSION}|cut -d'.' -f1)
# 获取中间版本号 如： 8.1
MS_VER="${M_VER}.$(echo ${PHP_VERSION}|cut -d'.' -f2)"


# APK mirror 默认已经经过加速，如果速度不行可以在这里进行更改
# mirrors.ustc.edu.cn
# mirrors.aliyun.com
# mirrors.tuna.tsinghua.edu.cn
APK_MIRROR="mirrors.ustc.edu.cn"

# 国内加速下载Github  https://gh.flyinbug.top/gh/{github下载地址}
GITHUB_MIRROR="https://ghproxy.homeboyc.cn/"
# 如果下载地址是github.com， 则自动增加加速配置
if [[ ${RELEASE_URL} == https://github.com* ]];then
  RELEASE_URL="${GITHUB_MIRROR}${RELEASE_URL}"
fi

BUILD_DATE=`date +%Y-%m-%dT%H:%M:%S`

docker rmi -f tekintian/alpine-php:${TAG}

# JAVA_TAR_SC  这个是压缩包对应的 strip-component 即去除的目录层级
docker build -f ${WORK_DIR}/${M_VER}.Dockerfile -t tekintian/alpine-php:${TAG} \
      --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
      --build-arg PHP_VERSION="${PHP_VERSION}" \
      --build-arg RELEASE_URL="${RELEASE_URL}" \
      --build-arg TAR_SHA256="${TAR_SHA256}" \
      --build-arg GITHUB_MIRROR="${GITHUB_MIRROR}" \
      --build-arg APK_MIRROR="${APK_MIRROR}" \
      --build-arg PHP_WORK_DIR="${PHP_WORK_DIR}" \
      --build-arg BUILD_DATE="${BUILD_DATE}" \
      ${WORK_DIR}

# 运行容器并获取版本号，如果成功，则说明构建成功，否则构建失败
DPHP_VER=$(docker run --rm tekintian/alpine-php:${TAG} php-fpm -version 2>&1 |awk '/PHP /{if (NR==1){print $2}}')
# DPHP_VER=$(docker run --rm tekintian/alpine-php:${TAG} php -version 2>&1 | grep "version " | cut -d'"' -f2)
# php -version 2>&1 |awk '/PHP /{if (NR==1){print $2}}'
if [ "$DPHP_VER" ];then
    docker tag tekintian/alpine-php:${TAG} tekintian/alpine-php:${DPHP_VER}${TAG_EX}
    docker tag tekintian/alpine-php:${TAG} tekintian/alpine-php:${MS_VER}${TAG_EX}
    docker tag tekintian/alpine-php:${TAG} tekintian/alpine-php:${M_VER}${TAG_EX}

    echo "构建成功！PHP_VERSION: ${TAG} TAG: ${DPHP_VER}${TAG_EX}"
    echo "docker run --rm -it tekintian/alpine-php:${DPHP_VER}${TAG_EX} php-fpm -version"
    docker push tekintian/alpine-php:${DPHP_VER}${TAG_EX}
    docker push tekintian/alpine-php:${MS_VER}${TAG_EX}
    docker push tekintian/alpine-php:${M_VER}${TAG_EX}
    # docker push tekintian/alpine-php:${TAG}
    docker rmi tekintian/alpine-php:${M_VER}${TAG_EX}
    docker rmi tekintian/alpine-php:${MS_VER}${TAG_EX}
else
  echo "获取php版本信息异常，构建失败！"
fi