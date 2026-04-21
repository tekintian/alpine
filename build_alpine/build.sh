#!/bin/sh
# @Author: Tekin Tian
# @Date:   2022-11-06 10:44:54
# @Last Modified by: tekintian
# @Last Modified time: 2024-12-23 10:07:28
# https://github.com/tekintian/alpine

# 出错立即退出
set -eu

# 脚本所在目录
WORK_DIR=$(cd "$(dirname "$0")"; pwd)

# 接收版本参数，无参数则默认 3.17
if [ -z "$1" ]; then
    ALPINE_VERSION="3.17"
else
    ALPINE_VERSION="$1"
fi

# 构建时间
BUILD_DATE=$(date +%Y-%m-%dT%H:%M:%S)

# APK 软件源（可改为国内镜像加速）
# 可选：mirrors.aliyun.com、mirrors.tuna.tsinghua.edu.cn、mirrors.ustc.edu.cn
APK_MIRROR="dl-cdn.alpinelinux.org"

# ====================== 构建镜像 ======================
echo "==> 开始构建 Alpine $ALPINE_VERSION 镜像..."
docker build -f "${WORK_DIR}/Dockerfile" \
    -t tekintian/alpine:"${ALPINE_VERSION}" \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg BUILD_DATE="${BUILD_DATE}" \
    --build-arg APK_MIRROR="${APK_MIRROR}" \
    --build-arg ENVSUBST_VERSION="2.1.0" \
    "${WORK_DIR}"

# ====================== 推送到 Docker Hub ======================
echo "==> 推送到 Docker Hub..."
docker push tekintian/alpine:"${ALPINE_VERSION}"
docker tag tekintian/alpine:"${ALPINE_VERSION}" tekintian/alpine
docker push tekintian/alpine
docker rmi tekintian/alpine

# ====================== 推送到 GitHub GHCR ======================
echo "==> 推送到 GitHub GHCR..."
docker tag tekintian/alpine:"${ALPINE_VERSION}" ghcr.io/tekintian/alpine:"${ALPINE_VERSION}"
docker push ghcr.io/tekintian/alpine:"${ALPINE_VERSION}"
docker rmi ghcr.io/tekintian/alpine:"${ALPINE_VERSION}"

docker tag tekintian/alpine:"${ALPINE_VERSION}" ghcr.io/tekintian/alpine
docker push ghcr.io/tekintian/alpine
docker rmi ghcr.io/tekintian/alpine

# ====================== 推送到 阿里云镜像仓库 ======================
echo "==> 推送到 阿里云容器镜像..."
docker tag tekintian/alpine:"${ALPINE_VERSION}" registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:"${ALPINE_VERSION}"
docker push registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:"${ALPINE_VERSION}"
docker rmi registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine:"${ALPINE_VERSION}"

docker tag tekintian/alpine:"${ALPINE_VERSION}" registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine
docker push registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine
docker rmi registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine

echo "==> Alpine $ALPINE_VERSION 镜像构建 + 推送全部完成！"