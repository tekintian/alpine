ARG ALPINE_VERSION="3.17"
ARG BUILD_DATE
ARG APK_MIRROR="dl-cdn.alpinelinux.org"

# ==================== Builder Stage ====================
FROM alpine:${ALPINE_VERSION} AS builder

ARG ALPINE_VERSION
ARG APK_MIRROR

ENV ALPINE_VERSION=${ALPINE_VERSION:-3.17} \
    APK_MIRROR=${APK_MIRROR:-"dl-cdn.alpinelinux.org"}

RUN set -ex; \
    sed -i "s/dl-cdn.alpinelinux.org/${APK_MIRROR}/g" /etc/apk/repositories && \
    apk update && \
    apk add --no-cache --virtual .build-deps \
        ca-certificates \
        g++ gcc libc-dev make \
        wget && \
    cd /tmp && \
    wget -O envsubst.tar.gz https://github.com/tekintian/envsubst/archive/refs/heads/main.tar.gz --no-check-certificate && \
    mkdir -p envsubst && \
    tar -xzf envsubst.tar.gz -C envsubst && \
    mv envsubst/envsubst-main/* envsubst/ && \
    rm -rf envsubst/envsubst-main && \
    cd envsubst && \
    make && \
    make install && \
    cd /tmp && \
    apk add --no-cache tzdata && \
    mkdir -p /opt/zoneinfo && \
    cp -a /usr/share/zoneinfo/GMT /opt/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/PRC /opt/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/EST /opt/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/UTC /opt/zoneinfo/ && \
    apk del --no-network .build-deps && \
    rm -rf /var/cache/apk/* /tmp/*

# ==================== Final Stage ====================
FROM alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION
ARG BUILD_DATE
ARG APK_MIRROR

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

ENV ALPINE_VERSION=${ALPINE_VERSION:-3.17} \
    APK_MIRROR=${APK_MIRROR:-"dl-cdn.alpinelinux.org"} \
    TZ=PRC

COPY --from=builder "/usr/local/bin/envsubst" "/usr/bin/envsubst"
COPY --from=builder "/opt/zoneinfo" "/usr/share/zoneinfo"

RUN set -eux; \
    sed -i "s/dl-cdn.alpinelinux.org/${APK_MIRROR}/g" /etc/apk/repositories && \
    chmod +x /usr/bin/envsubst && \
    rm -f /etc/localtime && \
    mkdir -p /usr/share/zoneinfo/Asia && \
    ln -s /usr/share/zoneinfo/PRC /etc/localtime && \
    ln -s /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai && \
    echo "Asia/Shanghai" > /etc/timezone && \
    rm -rf /var/cache/apk/* /tmp/*