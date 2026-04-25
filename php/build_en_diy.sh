#!/bin/sh
# @Author: Tekin Tian
# @Date:   2022-11-06 10:44:54
# @Last Modified by:   Tekin Tian
# @Last Modified time: 2023-03-26 20:35:34
#
# https://www.php.net/downloads
#
# set -Eeuo pipefail

# cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

WORK_DIR=$(cd $(dirname $0); pwd)

# build.sh PHP版本 ALPINE版本

# 接收java版本参数
if [ "x$1" = 'x' ]; then
   PHP_VERSION="8.0.27"
else
  PHP_VERSION=$1
fi

# 接收Alpine版本参数
if [ "x$2" = 'x' ]; then
   ALPINE_VERSION="3.15"
else
  ALPINE_VERSION=$2
fi

# php编译源文件的SHA256验证字符串
if [ "x$3" = 'x' ]; then
  # 如果为空，则使用ASC验证
   TAR_SHA256=""
else
  TAR_SHA256=$3
fi

#网盘上传
if [ "x$4" = 'x' ]; then
  # 如果为空，则使用ASC验证
   upto=""
else
  upto=$4
fi

# 要安装的PHP额外扩展名称数组，用空格分隔； 用于控制哪些扩展需要安装
#PHP_EXTS="seaslog mongodb protobuf rdkafka swoole imagick amqp yaconf zip grpc memcached hprose "
# PHP_EXTS="seaslog mongodb protobuf rdkafka  swoole imagick amqp yaconf zip "
# PHP_EXTS="seaslog mongodb protobuf rdkafka swoole imagick amqp yaconf zip memcached hprose composer"
# 注意新版composer 依赖 git 所以安装composer同时会安装git仅用于开发环境
# PHP_EXTS="seaslog mongodb protobuf rdkafka swoole imagick amqp yaconf zip memcached hprose"
# 扩展TAG
# TAG_EX="_${ALPINE_VERSION}_pksi"
# 最小版本, 仅加载以下额外扩展
# PHP_EXTS="seaslog mongodb yaconf memcached hprose"
# TAG_EX="_tiny"

PHP_EXTS="seaslog mongodb protobuf rdkafka swoole imagick amqp yaconf zip memcached hprose composer xdebug"
TAG_EX="_${ALPINE_VERSION}_pksi_xdev"

#定义函数check_http：
#使用curl命令检查http服务器的状态
#-m设置curl不管访问成功或失败，最大消耗的时间为5秒，5秒连接服务为相应则视为无法连接
#-s设置静默连接，不显示连接时的连接速度、时间消耗等信息
#-o将curl下载的页面内容导出到/dev/null(默认会在屏幕显示页面内容)
#-w设置curl命令需要显示的内容%{http_code}，指定curl返回服务器的状态码
check_http(){
  status_code=$(curl -m 5 -so /dev/null -w %{http_code} $1)
}

# php官方下载较慢，可以采用下载工具下载后放到本地 https://www.php.net/downloads
#
RELEASE_URL="https://www.php.net/distributions/php-${PHP_VERSION}.tar.xz"
check_http $RELEASE_URL
if [ $status_code -ne 200 ];then
  echo "指定的PHP版本 ${PHP_VERSION} 不存在！"
  exit 1
fi
#
# php工作目录 官方默认  /var/www/html
#
PHP_WORK_DIR="/var/www/html"

# 替换版本号中的+为 -
VERSION=$(echo ${PHP_VERSION}|sed -e 's/+/-/g')

# 最终build的TAG
TAG="${VERSION}${TAG_EX}"

# 从版本号（8.2.0）获取主版本 如： 8
M_VER=$(echo ${PHP_VERSION}|cut -d'.' -f1)
# 获取中间版本号 如： 8.1
MS_VER="${M_VER}.$(echo ${PHP_VERSION}|cut -d'.' -f2)"

echo "VERSION: ${VERSION} TAG:${TAG} "
echo "M_VER: ${M_VER} MS_VER: ${MS_VER}"

# APK mirror 默认已经经过加速，如果速度不行可以在这里进行更改
# mirrors.ustc.edu.cn
# mirrors.aliyun.com
# mirrors.tuna.tsinghua.edu.cn
#
APK_MIRROR="dl-cdn.alpinelinux.org"

# 国内加速下载Github  https://gh.flyinbug.top/gh/{github下载地址}
GITHUB_MIRROR=""
# 如果下载地址是github.com， 则自动增加加速配置
# if [[ ${RELEASE_URL} == https://github.com* ]];then
#   RELEASE_URL="${GITHUB_MIRROR}${RELEASE_URL}"
# fi

# 使用docker容器的宿主机IP地址
MYHOST="192.168.2.8"

BUILD_DATE=`date +%Y-%m-%dT%H:%M:%S`

#编译前先删除对应tag的镜像
docker rmi -f tekintian/alpine-php:${TAG}

# JAVA_TAR_SC  这个是压缩包对应的 strip-component 即去除的目录层级
docker build -f ${WORK_DIR}/diy.Dockerfile -t tekintian/alpine-php:${TAG} \
      --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
      --build-arg PHP_VERSION="${PHP_VERSION}" \
      --build-arg RELEASE_URL="${RELEASE_URL}" \
      --build-arg TAR_SHA256="${TAR_SHA256}" \
      --build-arg GITHUB_MIRROR="${GITHUB_MIRROR}" \
      --build-arg APK_MIRROR="${APK_MIRROR}" \
      --build-arg PHP_WORK_DIR="${PHP_WORK_DIR}" \
      --build-arg PHP_EXTS="${PHP_EXTS}" \
      --build-arg MYHOST="${MYHOST}" \
      --build-arg BUILD_DATE="${BUILD_DATE}" \
      ${WORK_DIR}


# 运行容器并获取版本号，如果成功，则说明构建成功，否则构建失败
DPHP_VER=$(docker run --rm tekintian/alpine-php:${TAG} php-fpm -version 2>&1 |awk '/PHP /{if (NR==1){print $2}}')
# DPHP_VER=$(docker run --rm tekintian/alpine-php:${TAG} php -version 2>&1 | grep "version " | cut -d'"' -f2)
# php -version 2>&1 |awk '/PHP /{if (NR==1){print $2}}'
if [ "$DPHP_VER" != "" ];then
  docker tag tekintian/alpine-php:${TAG} tekintian/alpine-php:${DPHP_VER}${TAG_EX}
  docker tag tekintian/alpine-php:${TAG} tekintian/alpine-php:${MS_VER}${TAG_EX}

  echo "构建成功！PHP_VERSION: ${TAG} TAG: ${DPHP_VER}${TAG_EX}"
  echo "docker run --rm -it tekintian/alpine-php:${DPHP_VER}${TAG_EX} php-fpm -version"
  docker push tekintian/alpine-php:${DPHP_VER}${TAG_EX}
  docker push tekintian/alpine-php:${MS_VER}${TAG_EX}
  docker push tekintian/alpine-php:${TAG}
  docker rmi tekintian/alpine-php:${MS_VER}${TAG_EX}

  # 保存文件到云盘 开始
  if [ "$upto" != "" ]; then
    # 如果目录不存在,则创建
    if [ ! -d ${WORK_DIR}/dist ]; then
      mkdir -p ${WORK_DIR}/dist
    fi
    # 保存镜像文件
    docker save tekintian/alpine-php:${TAG} > ${WORK_DIR}/dist/alpine-php_${TAG}.tar
    # 压缩保存的文件为 .tgz
    tar -zcvf ${WORK_DIR}/dist/alpine-php_${TAG}.tgz ${WORK_DIR}/dist/alpine-php_${TAG}.tar
    # 删除.tar文件
    rm -rf ${WORK_DIR}/dist/alpine-php_${TAG}.tar
    # 获取删除网盘运行文件
    case "${upto}" in
        ali*)
          echo "upload to alipan......"
          pan_exec="${WORK_DIR}/aliyunpan/aliyunpan"
          shift
          ;;
        189*)
          echo "upload to cloud189"
          pan_exec="${WORK_DIR}/cloud189/pan189"
          shift
          ;;
        *) # default
          pan_exec="${WORK_DIR}/aliyunpan/aliyunpan"
          ;;
    esac
    echo "正在上传文件到云盘,请稍等......\n ${pan_exec}"
    #上传文件到网盘
    $pan_exec upload ${WORK_DIR}/dist/alpine-php_${TAG}.tgz /github/

  fi
   # 保存文件到云盘 end
else
  echo "获取php版本信息异常，构建失败！"
fi