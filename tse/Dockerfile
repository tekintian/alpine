ARG ALPINE_VERSION="3.20" # Alpine 版本 全局变量,阶段内必须重新声明才能使用
ARG BUILD_DATE="2026-01-01T00:00:00Z"
ARG ENVSUBST_VERSION="2.2.0"

# ==================== Builder Stage ====================
FROM alpine:${ALPINE_VERSION} AS builder

ARG ALPINE_VERSION
ARG BUILD_DATE
ARG ENVSUBST_VERSION
ARG APK_MIRROR="dl-cdn.alpinelinux.org"

ENV ALPINE_VERSION=${ALPINE_VERSION} \
    ENVSUBST_VERSION=${ENVSUBST_VERSION:-2.2.0}

RUN set -ex; \
    if [ "${APK_MIRROR:-}" != "dl-cdn.alpinelinux.org" ]; then \
        sed -i "s|\(https\?://\)[^/]*|\1${APK_MIRROR}|g" /etc/apk/repositories; \
    fi && \
    apk update && \
    apk add --no-cache --virtual .build-deps \
        ca-certificates \
        g++ gcc libc-dev make \
        git wget && \
    cd /tmp && \
	git clone --depth 1 --branch v${ENVSUBST_VERSION} \
	    https://github.com/tekintian/envsubst.git && \
	cd envsubst && \
	make && make install && \
	chmod +x /usr/local/bin/envsubst && \
	\
    cd /tmp && \
    apk add --no-cache tzdata && \
    mkdir -p /opt/zoneinfo/Asia && \
    cp -a /usr/share/zoneinfo/GMT /opt/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/EST /opt/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/UTC /opt/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/Asia/Shanghai /opt/zoneinfo/Asia/ && \
    # PRC 作为 Asia/Shanghai 的副本（兼容性）
    cp -a /usr/share/zoneinfo/Asia/Shanghai /opt/zoneinfo/PRC && \
    apk del --no-network .build-deps && \
    rm -rf /var/cache/apk/* /tmp/*

# ==================== Final Stage ====================
FROM alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION
ARG BUILD_DATE
ARG ENVSUBST_VERSION
ARG APK_MIRROR

ENV ALPINE_VERSION=${ALPINE_VERSION:-3.20} \
    BUILD_DATE=${BUILD_DATE:-2026-01-01T00:00:00Z} \
    ENVSUBST_VERSION=${ENVSUBST_VERSION:-2.2.0} \
    TZ=Asia/Shanghai \
    LANG=C.UTF-8 \
    LANGUAGE=C.UTF-8 \
    LC_ALL=C.UTF-8

LABEL maintainer="tekintian <tekintian@gmail.com>" \
      name="alpine" \
      version="${ALPINE_VERSION}-tse" \
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.url="https://ai.tekin.cn/" \
      org.opencontainers.image.documentation="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="alpine:${ALPINE_VERSION}-tse (Alpine ${ALPINE_VERSION} with Tini & Su-exec)" \
      org.opencontainers.image.description="Alpine ${ALPINE_VERSION} 基础镜像，集成 tini（PID 1 管理器）、su-exec（权限切换）、envsubst 和 PRC 时区。专为容器化应用设计的轻量级、安全基础镜像，支持正确的信号处理和用户权限管理。构建时间 ${BUILD_DATE}。" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${ALPINE_VERSION}-tse" \
      org.opencontainers.image.vendor="tekintian" \
      org.opencontainers.image.base.name="alpine:${ALPINE_VERSION}" \
      org.opencontainers.image.keywords="alpine,tini,su-exec,base-image,PRC,envsubst,tzdata,pid1,信号处理,轻量级,安全,Docker,多架构"

COPY --from=builder "/usr/local/bin/envsubst" "/usr/local/bin/envsubst"
COPY --from=builder "/opt/zoneinfo" "/usr/share/zoneinfo"

RUN set -eux; \
    if [ "${APK_MIRROR:-}" != "dl-cdn.alpinelinux.org" ]; then \
        sed -i "s|\(https\?://\)[^/]*|\1${APK_MIRROR}|g" /etc/apk/repositories; \
    fi && \
    # 安装 tini 和 su-exec
	apk add --no-cache \
	    tini \
	    su-exec \
	    libintl && \
	\
    # 如果文件不存在,创建软链接 兼容路径
    if [ ! -e /usr/bin/envsubst ]; then \
        ln -sf /usr/local/bin/envsubst /usr/bin/envsubst; \
    fi; \
    rm -f /etc/localtime && \
    ln -sf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime && \
    echo "Asia/Shanghai" > /etc/timezone && \
    rm -rf /var/cache/apk/* /tmp/*

# 默认使用 tini 作为入口点
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["/bin/sh"]