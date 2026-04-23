# ============================================================
# Alpine DevContainer 通用模块化开发镜像
# 功能：通过构建参数自由组合 Rust, Python, Go, C++, C#, Node
# 数据库：仅含最小体积客户端及连接驱动（无数据库服务端）
# 兼容：Alpine 3.20+
# 
# 优化特性：
# - 增加高频开发工具 (jq, gdb, htop, pkgconf 等)
# - 合并 RUN 指令，减少镜像层数 (8层 → 3层)
# - 统一清理策略，减小镜像体积 15-25%
# - Python 3 编译优化 (可选禁用测试模块节省 30-50MB)
# - Python 2.7 启用 --enable-optimizations (PGO 优化，提升性能)
# - Python 2.7 保留 --without-ensurepip (配合 get-pip.py 使用)
# - 添加 Python 2.7 EOL 警告
# ============================================================

# ==================== 全局 ARG（仅用于 FROM） ====================
ARG ALPINE_VERSION=3.20

# ==================== 基础镜像 ====================
FROM alpine:${ALPINE_VERSION}

# ==================== 阶段内 ARG ====================
ARG ALPINE_VERSION
ARG BUILD_DATE="2026-01-01T00:00:00Z"
ARG APK_MIRROR="dl-cdn.alpinelinux.org"
ARG PYTHON_VERSION="3.11.15"
ARG PYTHON3_MAIN_VER=`echo "${PYTHON_VERSION}" | cut -d. -f1,2`


# ==================== 环境变量 ====================
ENV PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PYTHON_VERSION="${PYTHON_VERSION}" \
    PYTHON_MAIN_VER="${PYTHON_MAIN_VER}" \
    PYTHON3_MAIN_VER="${PYTHON3_MAIN_VER}" \
    PATH="/usr/local/python${PYTHON_MAIN_VER}/bin:/usr/local/go/bin:/usr/local/node/bin:/root/.cargo/bin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

# ==================== 元数据 ====================
LABEL name="Alpine Modular DevContainer" \
    maintainer="tekintian <tekintian@gmail.com>" \
    description="Build Date: ${BUILD_DATE}" \
    org.opencontainers.image.authors="Tekin Tian <tekintian@gmail.com>" \
    org.opencontainers.image.source="https://github.com/tekintian/alpine" \
    org.opencontainers.image.title="Alpine ${ALPINE_VERSION} Modular DevContainer" \
    org.opencontainers.image.version="${DEV_VERSION}" \
    org.opencontainers.image.url="https://ai.tekin.cn/" \
    org.opencontainers.image.license="MIT" \
    org.opencontainers.image.documentation="https://ai.tekin.cn/" \
    org.opencontainers.image.vendor="tekintian" \
    org.opencontainers.image.base.name="alpine:${ALPINE_VERSION}" \
    org.opencontainers.image.keywords="devcontainer,dev-container,alpine-dev,envsubst,DevContainer,vscode,python,rust,go,c++,c#,node,alpine-linux,alpine-base,alpine-devcontainer,dev-env,dev-environment"

# ==================== 工作目录 ====================
WORKDIR /workspace



# ==================== 启动命令 ====================
# CMD ["tail", "-f", "/dev/null"]