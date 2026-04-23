#!/usr/bin/env bash
set -euo pipefail

# ========================= 语言及版本配置项 =========================
ALPINE_VERSION="3.12" # 3.23, 3.20
PYTHON_VERSION="3.11.15" # 3.14.4,3.13.13, 3.12.13, 3.11.15, 3.10.20, 3.9.25
PYTHON2_VERSION="2.7.18" # 2.7.18
NODE_VERSION="8.17.0" # 最新版本25.9.0 ,可选:20.20.2, 18.20.8, 16.20.2, 12.22.12, 8.17.0
GO_VERSION="1.24.12" # 1.25.7, 1.24.12, 1.23.18, 1.22.12

# 开关选项 (y 安装, n 不安装)
INSTALL_NODE="y"
INSTALL_PYTHON="n"
INSTALL_PYTHON2="y"
INSTALL_GO="n"
INSTALL_RUST="n"
INSTALL_CSHARP="n"

# ========================= 动态生成镜像 Tag =========================
# 初始化基础版本号
TAG_PARTS="${ALPINE_VERSION}"

# 按需追加语言标识到 Tag 中
[ "${INSTALL_NODE}" = "y" ]    && TAG_PARTS="${TAG_PARTS}-node${NODE_VERSION}"
[ "${INSTALL_PYTHON}" = "y" ]  && TAG_PARTS="${TAG_PARTS}-py${PYTHON_VERSION}"
[ "${INSTALL_PYTHON2}" = "y" ]  && TAG_PARTS="${TAG_PARTS}-py${PYTHON2_VERSION}"
[ "${INSTALL_GO}" = "y" ]      && TAG_PARTS="${TAG_PARTS}-go${GO_VERSION}"
[ "${INSTALL_RUST}" = "y" ]    && TAG_PARTS="${TAG_PARTS}-rust"
[ "${INSTALL_CSHARP}" = "y" ]  && TAG_PARTS="${TAG_PARTS}-csharp"

# 追加 dev 后缀
IMAGE_VERSION="${TAG_PARTS}-dev"
IMAGE_LATEST_TAG="${TAG_PARTS}-dev"  # 这里等同于 VERSION，你也可以固定某套配置为 latest

# 三大仓库前缀
IMAGE_GHCR="ghcr.io/tekintian/alpine"
IMAGE_ALIYUN="registry.cn-hangzhou.aliyuncs.com/alpine-docker/alpine"
IMAGE_DOCKERHUB="tekintian/alpine"

# ========================= 构建信息 =========================
echo -e "\033[1;34m=====================================================\033[0m"
echo -e "\033[1;32m      构建 + 三平台推送 + 自动清理本地镜像\033[0m"
echo -e "\033[1;34m=====================================================\033[0m"
echo "📦 镜像标签:  $IMAGE_VERSION"
echo "🟢 Alpine:    $ALPINE_VERSION"
echo "🐍 Python:    $INSTALL_PYTHON (${PYTHON_VERSION})"
echo "🐍 Python2:   $INSTALL_PYTHON2 (${PYTHON2_VERSION})"
echo "🟢 Node.js:   $INSTALL_NODE (${NODE_VERSION})"
echo "🐹 Go:        $INSTALL_GO (${GO_VERSION})"
echo "🦀 Rust:      $INSTALL_RUST"
echo "🟣 C#:        $INSTALL_CSHARP"
echo "---------------------------------------------"
echo "📦 GHCR:      $IMAGE_GHCR:$IMAGE_VERSION"
echo "📦 Aliyun:    $IMAGE_ALIYUN:$IMAGE_VERSION"
echo "📦 DockerHub: $IMAGE_DOCKERHUB:$IMAGE_VERSION"
echo -e "\033[1;34m=====================================================\033[0m"
echo ""

# ========================= 1. 构建镜像 =========================
# 注意：这里将所有的 INSTALL_XXX 作为 build-arg 传入
docker build \
    -t "${IMAGE_GHCR}:${IMAGE_VERSION}" \
    -t "${IMAGE_GHCR}:${IMAGE_LATEST_TAG}" \
    -t "${IMAGE_ALIYUN}:${IMAGE_VERSION}" \
    -t "${IMAGE_ALIYUN}:${IMAGE_LATEST_TAG}" \
    -t "${IMAGE_DOCKERHUB}:${IMAGE_VERSION}" \
    -t "${IMAGE_DOCKERHUB}:${IMAGE_LATEST_TAG}" \
    --build-arg ALPINE_VERSION="${ALPINE_VERSION}" \
    --build-arg PYTHON_VERSION="${PYTHON_VERSION}" \
    --build-arg NODE_VERSION="${NODE_VERSION}" \
    --build-arg GO_VERSION="${GO_VERSION}" \
    --build-arg INSTALL_NODE="${INSTALL_NODE}" \
    --build-arg INSTALL_PYTHON="${INSTALL_PYTHON}" \
    --build-arg INSTALL_PYTHON2="${INSTALL_PYTHON2}" \
    --build-arg INSTALL_GO="${INSTALL_GO}" \
    --build-arg INSTALL_RUST="${INSTALL_RUST}" \
    --build-arg INSTALL_CSHARP="${INSTALL_CSHARP}" \
    --build-arg DISABLE_PYTHON_TESTS="y" \
    --build-arg BUILD_DATE="$(date +%Y-%m-%dT%H:%M:%S)" \
    --build-arg DEV_VERSION="${IMAGE_VERSION}" \
    -f Dockerfile .

# ========================= 2. 推送全部 =========================
echo -e "\n\033[1;32m🚀 推送到 GHCR\033[0m"
docker push "${IMAGE_GHCR}:${IMAGE_VERSION}"
docker push "${IMAGE_GHCR}:${IMAGE_LATEST_TAG}"

echo -e "\n\033[1;32m🚀 推送到 阿里云\033[0m"
docker push "${IMAGE_ALIYUN}:${IMAGE_VERSION}"
docker push "${IMAGE_ALIYUN}:${IMAGE_LATEST_TAG}"

echo -e "\n\033[1;32m🚀 推送到 DockerHub\033[0m"
docker push "${IMAGE_DOCKERHUB}:${IMAGE_VERSION}"
docker push "${IMAGE_DOCKERHUB}:${IMAGE_LATEST_TAG}"

# ========================= 3. 关键：删除阿里云 + DockerHub 本地镜像 =========================
echo -e "\n\033[1;33m🧹 推送完成，删除本地阿里云、DockerHub镜像释放空间...\033[0m"

docker rmi -f "${IMAGE_ALIYUN}:${IMAGE_VERSION}" || true
docker rmi -f "${IMAGE_ALIYUN}:${IMAGE_LATEST_TAG}" || true

docker rmi -f "${IMAGE_DOCKERHUB}:${IMAGE_VERSION}" || true
docker rmi -f "${IMAGE_DOCKERHUB}:${IMAGE_LATEST_TAG}" || true

# ========================= 完成 =========================
echo -e "\n\033[1;32m✅ 构建、推送、清理完成！\033[0m"
echo ""
echo "本地仅保留：${IMAGE_GHCR}:${IMAGE_VERSION}"
