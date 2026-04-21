ARG ALPINE_VERSION="3.17" # Alpine 版本 全局变量,阶段内必须重新声明才能使用
ARG BUILD_DATE=$(date -u --rfc-3339) || "2026-01-01T00:00:00Z" # 构建日期 全局变量,阶段内必须重新声明才能使用
# ==================== Builder Stage ====================
FROM alpine:${ALPINE_VERSION} AS builder

ARG ALPINE_VERSION
ARG BUILD_DATE
ARG ENVSUBST_VERSION=2.1.0

ENV ALPINE_VERSION=${ALPINE_VERSION} \
    ENVSUBST_VERSION=${ENVSUBST_VERSION}

RUN set -ex; \
    apk update && \
    apk add --no-cache --virtual .build-deps \
        ca-certificates \
        g++ gcc libc-dev make \
        wget && \
    cd /tmp && \
    wget -O envsubst-${ENVSUBST_VERSION}.tar.gz https://github.com/tekintian/envsubst/archive/refs/tags/v${ENVSUBST_VERSION}.tar.gz && \
    mkdir -p envsubst && \
    tar -xzf envsubst-${ENVSUBST_VERSION}.tar.gz --strip-components=1 -C envsubst && \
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
    BUILD_DATE=${BUILD_DATE:-2026-01-01T00:00:00Z} \
    ENVSUBST_VERSION=${ENVSUBST_VERSION:-2.1.0} \
    TZ=PRC

COPY --from=builder "/usr/local/bin/envsubst" "/usr/bin/envsubst"
COPY --from=builder "/opt/zoneinfo" "/usr/share/zoneinfo"

RUN set -eux; \
    sed -i "s/dl-cdn.alpinelinux.org/mirrors.aliyun.com/g" /etc/apk/repositories && \
    chmod +x /usr/bin/envsubst && \
    mkdir -p /usr/share/zoneinfo/Asia && \
    rm -f /etc/localtime && \
    ln -s /usr/share/zoneinfo/PRC /etc/localtime && \
    ln -s /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai && \
    echo "Asia/Shanghai" > /etc/timezone && \
    rm -rf /var/cache/apk/* /tmp/*