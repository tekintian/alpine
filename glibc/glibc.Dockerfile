# Alpine with glibc for Java applications
# 注意：此镜像仅提供 glibc 支持，不包含 JRE/JDK
# 请使用 openjdk/ 目录中的镜像来运行 Java 应用
# @author tekintian
#
# 为什么使用多阶段构建？
# - envsubst 需要从源码编译（需要 gcc, make, git 等）
# - 编译完成后只需要二进制文件，不需要编译工具
# - 多阶段构建可以显著减小最终镜像体积

ARG ALPINE_VERSION="3.20"
ARG GLIBC_VERSION="2.35-r1"  # 最新版本，如需 Java 8 支持请使用 2.34-r0
ARG BUILD_DATE="2026-01-01T00:00:00Z"
ARG APK_MIRROR="dl-cdn.alpinelinux.org"
ARG ENVSUBST_VERSION="2.2.0"

# ==================== Stage 1: Builder（下载 + 编译）====================
# 此阶段用于：
# 1. 下载 glibc APK 包和 GPG 密钥
# 2. 从源码编译 envsubst
# 3. 准备时区数据
FROM alpine:${ALPINE_VERSION} AS builder

ARG ALPINE_VERSION
ARG GLIBC_VERSION
ARG ENVSUBST_VERSION
ARG APK_MIRROR

# 配置 APK 镜像源
RUN if [ "${APK_MIRROR:-}" != "dl-cdn.alpinelinux.org" ]; then \
        sed -i "s|dl-cdn.alpinelinux.org|${APK_MIRROR}|g" /etc/apk/repositories; \
    fi

RUN set -eux; \
	apk update; \
	apk add --no-cache ca-certificates wget curl; \
	cd /tmp/; \
	echo "Downloading sgerrand.rsa.pub key..."; \
	wget --timeout=60 --tries=5 -O /etc/apk/keys/sgerrand.rsa.pub https://alpine-pkgs.sgerrand.com/sgerrand.rsa.pub || \
	curl -f --retry 5 --retry-delay 10 --max-time 120 -o /etc/apk/keys/sgerrand.rsa.pub https://alpine-pkgs.sgerrand.com/sgerrand.rsa.pub; \
	test -f /etc/apk/keys/sgerrand.rsa.pub || (echo "ERROR: sgerrand.rsa.pub download failed" && exit 1); \
	echo "Downloading glibc packages..."; \
	wget --timeout=60 --tries=5 -O glibc-${GLIBC_VERSION}.apk "https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-${GLIBC_VERSION}.apk" || \
	curl -f --retry 5 --retry-delay 10 --max-time 180 -L -o glibc-${GLIBC_VERSION}.apk "https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-${GLIBC_VERSION}.apk"; \
	test -f glibc-${GLIBC_VERSION}.apk || (echo "ERROR: glibc-${GLIBC_VERSION}.apk download failed" && exit 1); \
	wget --timeout=60 --tries=5 -O glibc-bin-${GLIBC_VERSION}.apk "https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-bin-${GLIBC_VERSION}.apk" || \
	curl -f --retry 5 --retry-delay 10 --max-time 180 -L -o glibc-bin-${GLIBC_VERSION}.apk "https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-bin-${GLIBC_VERSION}.apk"; \
	test -f glibc-bin-${GLIBC_VERSION}.apk || (echo "ERROR: glibc-bin-${GLIBC_VERSION}.apk download failed" && exit 1); \
	echo "All downloads completed successfully"; \
	mkdir -p /opt/glibc-packages && \
	cp glibc-${GLIBC_VERSION}.apk glibc-bin-${GLIBC_VERSION}.apk /opt/glibc-packages/ && \
	echo "glibc packages saved to /opt/glibc-packages/"

# 编译 envsubst 和准备时区数据（使用 git clone 避免兼容性问题）
RUN set -ex; \
    if [ "${APK_MIRROR:-}" != "dl-cdn.alpinelinux.org" ]; then \
        sed -i "s|dl-cdn.alpinelinux.org|${APK_MIRROR}|g" /etc/apk/repositories; \
    fi && \
    apk update && \
    apk add --no-cache --virtual .build-deps \
        git \
        gcc \
        make \
        libc-dev \
        tzdata; \
    cd /tmp && \
    git clone --depth 1 --branch v${ENVSUBST_VERSION} \
        https://github.com/tekintian/envsubst.git && \
    cd envsubst && \
    make && make install && \
    chmod +x /usr/local/bin/envsubst && \
    mkdir -p /opt/enhancements/usr/bin && \
    cp /usr/local/bin/envsubst /opt/enhancements/usr/bin/ && \
    mkdir -p /opt/enhancements/usr/share/zoneinfo && \
    cp -a /usr/share/zoneinfo/GMT /opt/enhancements/usr/share/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/PRC /opt/enhancements/usr/share/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/EST /opt/enhancements/usr/share/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/UTC /opt/enhancements/usr/share/zoneinfo/ && \
    apk del .build-deps && \
    rm -rf /var/cache/apk/* /tmp/*

# ==================== Stage 2: Final（最小化运行时镜像）====================
# 此阶段只包含：
# - 运行时必需的文件（glibc, envsubst, 时区数据）
# - 不包含编译工具（gcc, make, git 等）
# - 显著减小镜像体积
FROM alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION
ARG GLIBC_VERSION
ARG BUILD_DATE
ARG ENVSUBST_VERSION
ARG APK_MIRROR

ENV ALPINE_VERSION=${ALPINE_VERSION} \
    GLIBC_VERSION=${GLIBC_VERSION} \
    BUILD_DATE=${BUILD_DATE} \
    ENVSUBST_VERSION=${ENVSUBST_VERSION} \
    TZ=Asia/Shanghai \
    LANG=C.UTF-8 \
    LANGUAGE=C.UTF-8 \
    LC_ALL=C.UTF-8

LABEL maintainer="tekintian <tekintian@gmail.com>" \
      name="alpine-glibc" \
      version="${ALPINE_VERSION}-glibc-${GLIBC_VERSION}" \
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.url="https://ai.tekin.cn/" \
      org.opencontainers.image.documentation="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="alpine-glibc (Alpine ${ALPINE_VERSION} with glibc ${GLIBC_VERSION})" \
      org.opencontainers.image.description="Alpine ${ALPINE_VERSION} 基础镜像，集成 glibc ${GLIBC_VERSION}、PRC 时区和 envsubst 工具。专为运行 Java 应用程序设计，轻量级、安全、精简的 Docker 基础镜像。支持多架构，适用于各种 Java 应用场景，构建时间 ${BUILD_DATE}。" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${ALPINE_VERSION}-glibc-${GLIBC_VERSION}" \
      org.opencontainers.image.vendor="tekintian" \
      org.opencontainers.image.base.name="alpine:${ALPINE_VERSION}" \
      org.opencontainers.image.keywords="alpine,glibc,java,base-image,PRC,envsubst,tzdata,轻量级,安全,Docker,多架构"

# 复制 glibc 包和密钥
COPY --from=builder /opt/glibc-packages/*.apk /tmp/
COPY --from=builder /etc/apk/keys/sgerrand.rsa.pub /etc/apk/keys/

# 复制 envsubst 和时区数据
COPY --from=builder /opt/enhancements/ /

RUN set -ex; \
    if [ "${APK_MIRROR:-}" != "dl-cdn.alpinelinux.org" ]; then \
        sed -i "s|dl-cdn.alpinelinux.org|${APK_MIRROR}|g" /etc/apk/repositories; \
    fi && \
    apk update && \
	apk add --no-cache tini su-exec ca-certificates wget; \
	\
	# 设置时区
	mkdir -p /usr/share/zoneinfo/Asia && \
    rm -f /etc/localtime && \
    ln -sf /usr/share/zoneinfo/PRC /etc/localtime && \
    ln -sf /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai && \
    echo "Asia/Shanghai" > /etc/timezone && \
	\
	# 安装 glibc
	cd /tmp/; \
	apk add --no-cache --allow-untrusted glibc-${GLIBC_VERSION}.apk glibc-bin-${GLIBC_VERSION}.apk; \
	/usr/glibc-compat/sbin/ldconfig /lib /usr/glibc-compat/lib; \
	\
	# 清理临时文件
	rm -rf /tmp/* /var/cache/apk/*

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["/bin/sh"]