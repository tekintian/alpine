ARG ALPINE_VERSION="3.5"
ARG BUILD_DATE="2026-01-01T00:00:00Z"

FROM alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION
ARG BUILD_DATE

ENV ALPINE_VERSION=${ALPINE_VERSION} \
    BUILD_DATE=${BUILD_DATE} \
    TZ=Asia/Shanghai

LABEL maintainer="tekintian <tekintian@gmail.com>" \
      name="alpine" \
      version="${ALPINE_VERSION}" \
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.url="https://ai.tekin.cn/" \
      org.opencontainers.image.documentation="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="alpine (Alpine ${ALPINE_VERSION})" \
      org.opencontainers.image.description="Alpine ${ALPINE_VERSION} Legacy 镜像，集成 PRC 时区和 envsubst 工具，轻量级、安全、精简的 Docker 基础镜像。支持多架构，适用于各种应用场景，构建时间 ${BUILD_DATE}。" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${ALPINE_VERSION}" \
      org.opencontainers.image.vendor="tekintian" \
      org.opencontainers.image.base.name="alpine:${ALPINE_VERSION}" \
      org.opencontainers.image.keywords="alpine,base-image,PRC,envsubst,tzdata,legacy,轻量级,安全,Docker,多架构"

# 注意：基础版不包含 envsubst，仅设置时区
# 如需 envsubst 支持，请使用 Dockerfile.enhanced 多阶段构建方式（推荐）

RUN set -eux; \
    mkdir -p /usr/share/zoneinfo/Asia && \
    rm -f /etc/localtime && \
    ln -sf /usr/share/zoneinfo/PRC /etc/localtime && \
    ln -sf /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai && \
    echo "Asia/Shanghai" > /etc/timezone && \
    rm -rf /var/cache/apk/* /tmp/*

CMD ["/bin/sh"]
