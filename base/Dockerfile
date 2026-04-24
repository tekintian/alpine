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

# TZ设置为Asia/Shanghai 以获得最佳兼容,PRC在旧版本里面无法工作
ENV ALPINE_VERSION=${ALPINE_VERSION:-3.20} \
    BUILD_DATE=${BUILD_DATE:-2026-01-01T00:00:00Z} \
    ENVSUBST_VERSION=${ENVSUBST_VERSION:-2.2.0} \
    TZ=Asia/Shanghai

LABEL maintainer="tekintian <tekintian@gmail.com>" \
      name="alpine" \
      version="${ALPINE_VERSION}" \
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.url="https://ai.tekin.cn/" \
      org.opencontainers.image.documentation="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="alpine (Alpine ${ALPINE_VERSION})" \
      org.opencontainers.image.description="Alpine ${ALPINE_VERSION} 基础镜像，集成 PRC 时区和 envsubst 工具，轻量级、安全、精简的 Docker 基础镜像。支持多架构，适用于各种应用场景，构建时间 ${BUILD_DATE}。" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${ALPINE_VERSION}" \
      org.opencontainers.image.vendor="tekintian" \
      org.opencontainers.image.base.name="alpine:${ALPINE_VERSION}" \
      org.opencontainers.image.keywords="alpine,base-image,PRC,envsubst,tzdata,轻量级,安全,Docker,多架构"


COPY --from=builder "/usr/local/bin/envsubst" "/usr/local/bin/envsubst"
COPY --from=builder "/opt/zoneinfo" "/usr/share/zoneinfo"

RUN set -eux; \
    if [ "${APK_MIRROR:-}" != "dl-cdn.alpinelinux.org" ]; then \
        sed -i "s|\(https\?://\)[^/]*|\1${APK_MIRROR}|g" /etc/apk/repositories; \
    fi && \
    # 如果文件不存在,创建软链接 兼容路径
    if [ ! -e /usr/bin/envsubst ]; then \
        ln -sf /usr/local/bin/envsubst /usr/bin/envsubst; \
    fi; \
    rm -f /etc/localtime && \
    ln -sf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime && \
    echo "Asia/Shanghai" > /etc/timezone && \
    rm -rf /var/cache/apk/* /tmp/*