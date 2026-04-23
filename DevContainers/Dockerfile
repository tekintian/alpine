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
ARG NODE_VERSION=20.20.2
ARG PYTHON_VERSION=3.11.15
ARG PYTHON_MAIN_VER=3.11
ARG GO_VERSION=1.22.5
ARG BUILD_DATE="2026-01-01T00:00:00Z"
ARG DEV_VERSION="0.0.1"
ARG APK_MIRROR="dl-cdn.alpinelinux.org"

# 语言开关 (y 安装, n 不安装)
ARG INSTALL_NODE="y"
ARG INSTALL_PYTHON="y"
ARG INSTALL_RUST="n"
ARG INSTALL_GO="n"
ARG INSTALL_CSHARP="n"
ARG INSTALL_PYTHON2="n"

# Python 编译选项
ARG DISABLE_PYTHON_TESTS="y"  # 默认禁用测试模块以节省空间

# ==================== 环境变量 ====================
ENV PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PYTHON_VERSION="${PYTHON_VERSION}" \
    PYTHON_MAIN_VER="${PYTHON_MAIN_VER}" \
    PATH="/usr/local/python${PYTHON_MAIN_VER}/bin:/usr/local/go/bin:/usr/local/node/bin:/root/.cargo/bin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

# ==================== 元数据 ====================
LABEL name="Alpine Modular DevContainer" \
    maintainer="tekintian <tekintian@gmail.com>" \
    description="Modular Alpine ${ALPINE_VERSION} DevContainer: Node, Python, Rust, Go, C++, C# with minimal DB drivers. Build date: ${BUILD_DATE}" \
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

# ==================== 入口脚本 (动态检测已安装的语言) ====================
COPY entrypoint.sh /usr/local/bin/entrypoint.sh

# ==================== 1. 最小化基础系统 + 数据库驱动(仅客户端+头文件) ====================
RUN set -eux; \
    # 配置 APK 镜像源
    if [ "${APK_MIRROR:-}" != "dl-cdn.alpinelinux.org" ]; then \
        sed -i "s|dl-cdn.alpinelinux.org|${APK_MIRROR}|g" /etc/apk/repositories; \
    fi;  \
    apk update; \
    apk add --no-cache \
        # 编译工具链
        build-base gcc g++ make cmake clang lld linux-headers musl-dev \
        pkgconf autoconf automake libtool \
        # 调试工具
        gdb strace ltrace file \
        # 数据处理工具
        jq yq \
        # 系统监控
        htop tree \
        # 网络工具
        net-tools iproute2 bind-tools \
        # 运行时库
        libgcc libstdc++ zlib libc-dev musl-utils \
        libffi openssl expat  \
        ncurses-libs readline libbz2 xz-libs \
        # 基础工具
        git curl wget xz ca-certificates bash tzdata bash-completion \
        vim nano coreutils  \
        # 最小化数据库连接驱动 (不装服务端，仅装客户端和 C 语言头文件供其他语言编译链接)
        mysql-client mariadb-connector-c-dev \
        postgresql-client postgresql-dev \
        sqlite-dev sqlite-libs; \
    chmod +x /usr/local/bin/entrypoint.sh; \
    git config --system core.autocrlf input; \
    rm -rf /var/cache/apk/*

# ==================== 2-7. 所有语言环境安装（合并为一个 RUN）====================
RUN set -eux; \
    \
    # ---- Python 3 ----
    if [ "${INSTALL_PYTHON}" = "y" ]; then \
        echo "---> 编译安装 Python ${PYTHON_VERSION}..."; \
        apk add --no-cache --virtual .python-build-deps \
            libffi-dev openssl-dev expat-dev libxml2-dev libxslt-dev \
            yaml-dev jpeg-dev zlib-dev libnsl-dev; \
        cd /tmp; \
        wget -qO- "https://www.python.org/ftp/python/${PYTHON_VERSION}/Python-${PYTHON_VERSION}.tar.xz" | \
        tar -xJ; \
        cd "Python-${PYTHON_VERSION}"; \
        CONFIG_OPTS="--prefix=/usr/local/python${PYTHON_MAIN_VER} \
            --enable-ipv6 \
            --with-system-expat \
            --with-system-ffi \
            --enable-optimizations"; \
        if [ "${DISABLE_PYTHON_TESTS}" = "y" ] && ./configure --help | grep -q "disable-test-modules"; then \
            CONFIG_OPTS="$CONFIG_OPTS --disable-test-modules"; \
            echo "   ℹ️  Test modules disabled (saves ~30-50MB)"; \
        else \
            echo "   ℹ️  Test modules enabled or not supported by this version"; \
        fi; \
        export CFLAGS="-Os"; \
        export LDFLAGS="-Wl,--as-needed"; \
        ./configure $CONFIG_OPTS; \
        make -j$(nproc); \
        make install; \
        ln -sf /usr/local/python${PYTHON_MAIN_VER}/bin/python${PYTHON_MAIN_VER} /usr/bin/python; \
        ln -sf /usr/local/python${PYTHON_MAIN_VER}/bin/pip${PYTHON_MAIN_VER} /usr/bin/pip; \
        pip install --upgrade --break-system-packages pip setuptools wheel pymysql pg8000; \
        cd /; \
        apk del .python-build-deps || true; \
    fi; \
    \
    # ---- Python 2 ----
    if [ "${INSTALL_PYTHON2}" = "y" ]; then \
        echo "⚠️  WARNING: Python 2.7 is EOL! Use only for legacy projects."; \
        echo "---> 编译安装 Python 2.7.18..."; \
        cd /tmp; \
        apk add --no-cache --virtual .python2-build-deps \
            gcc g++ make musl-dev \
            libffi-dev openssl-dev expat-dev zlib-dev; \
        wget https://www.python.org/ftp/python/2.7.18/Python-2.7.18.tar.xz; \
        tar -xJf Python-2.7.18.tar.xz; \
        cd Python-2.7.18; \
        ./configure \
            --build=x86_64-alpine-linux-musl \
            --host=x86_64-alpine-linux-musl \
            --prefix=/usr/local/python2.7 \
            --enable-ipv6 \
            --enable-optimizations \
            --enable-shared \
            --enable-unicode=ucs4 \
            --with-system-expat \
            --with-system-ffi \
            --with-system-zlib \
            --with-threads \
            --without-ensurepip \
            build_alias=x86_64-alpine-linux-musl \
            host_alias=x86_64-alpine-linux-musl \
            CC=gcc \
            CFLAGS="-Os -fomit-frame-pointer -g" \
            CPPFLAGS="-Os -fomit-frame-pointer" \
            LDFLAGS="-Wl,--as-needed -Wl,-rpath,/usr/local/python2.7/lib"; \
        make -j$(nproc); \
        make install; \
        ln -sf /usr/local/python2.7/lib/libpython2.7.so.1.0 /usr/lib/; \
        ln -sf /usr/local/python2.7/bin/python2.7 /usr/bin/python2; \
        wget https://bootstrap.pypa.io/pip/2.7/get-pip.py; \
        /usr/bin/python2 get-pip.py; \
        ln -sf /usr/local/python2.7/bin/pip2.7 /usr/bin/pip2; \
        /usr/bin/pip2 install -U "setuptools==44.0.0" "wheel==0.37.1"; \
        cd /; \
        apk del .python2-build-deps || true; \
    fi; \
    \
    # ---- Go ----
    if [ "${INSTALL_GO}" = "y" ]; then \
        echo "---> 安装 Go ${GO_VERSION}..."; \
        mkdir -p /usr/local/go; \
        GO_TARBALL="/tmp/go${GO_VERSION}.linux-amd64.tar.gz"; \
        wget -qO "${GO_TARBALL}" "https://go.dev/dl/go${GO_VERSION}.linux-amd64.tar.gz" || { \
            echo "❌ Failed to download Go, trying alternative mirror..."; \
            wget -qO "${GO_TARBALL}" "https://golang.google.cn/dl/go${GO_VERSION}.linux-amd64.tar.gz"; \
        }; \
        if [ -f "${GO_TARBALL}" ] && [ -s "${GO_TARBALL}" ]; then \
            tar -xzf "${GO_TARBALL}" -C /usr/local/go --strip-components=1; \
            rm -f "${GO_TARBALL}"; \
            echo "✅ Go ${GO_VERSION} installed successfully"; \
        else \
            echo "❌ Go download failed or file is empty"; \
            exit 1; \
        fi; \
    fi; \
    \
    # ---- Node.js ----
    if [ "${INSTALL_NODE}" = "y" ]; then \
        echo "---> 安装 Node.js ${NODE_VERSION}..."; \
        mkdir -p /usr/local/node; \
        NODE_TARBALL="/tmp/node-v${NODE_VERSION}-linux-x64-musl.tar.xz"; \
        curl -fsSLO --compressed "https://unofficial-builds.nodejs.org/download/release/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64-musl.tar.xz" -o "${NODE_TARBALL}" || { \
            echo "❌ Failed to download Node.js from unofficial-builds, trying nodejs.org..."; \
            curl -fsSLO "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.xz" -o "/tmp/node-v${NODE_VERSION}-linux-x64.tar.xz"; \
            NODE_TARBALL="/tmp/node-v${NODE_VERSION}-linux-x64.tar.xz"; \
        }; \
        if [ -f "${NODE_TARBALL}" ] && [ -s "${NODE_TARBALL}" ]; then \
            tar -xJf "${NODE_TARBALL}" -C /usr/local/node --strip-components=1; \
            npm config set registry https://registry.npmmirror.com/; \
            rm -f "${NODE_TARBALL}"; \
            echo "✅ Node.js ${NODE_VERSION} installed successfully"; \
        else \
            echo "❌ Node.js download failed or file is empty"; \
            exit 1; \
        fi; \
    fi; \
    \
    # ---- Rust ----
    if [ "${INSTALL_RUST}" = "y" ]; then \
        echo "---> 安装 Rust..."; \
        curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | \
        sh -s -- -y --default-toolchain stable --profile minimal; \
    fi; \
    \
    # ---- C# (.NET) ----
    if [ "${INSTALL_CSHARP}" = "y" ]; then \
        echo "---> 安装 .NET 8 SDK..."; \
        apk add --no-cache dotnet8-sdk icu-libs krb5-libs; \
        echo "export DOTNET_ROOT=/usr/lib/dotnet" > /etc/profile.d/dotnet.sh; \
        chmod +x /etc/profile.d/dotnet.sh; \
    fi; \
    \
    # ---- envsubst ----
    cd /tmp; \
    git clone --depth 1 https://github.com/tekintian/envsubst.git; \
    cd envsubst && make && make install; \
    cp /etc/apk/repositories /etc/apk/repositories.template; \
    \
    # ---- 最终统一清理 ----
    cd /; \
    rm -rf /tmp/* /var/cache/apk/* /root/.cache/pip /root/.cargo/registry

# ==================== 启动命令 ====================
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["tail", "-f", "/dev/null"]