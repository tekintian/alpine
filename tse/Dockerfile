# Alpine with Tini and Su-exec
# 轻量级基础镜像，集成 tini（PID 1 管理器）和 su-exec（权限切换工具）
# @author tekintian <tekintian@gmail.com>

ARG ALPINE_VERSION="3.20"
ARG BUILD_DATE="2026-01-01T00:00:00Z"
ARG ENVSUBST_VERSION="2.2.0"

FROM ghcr.io/tekintian/alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION
ARG BUILD_DATE
ARG ENVSUBST_VERSION
ARG APK_MIRROR="dl-cdn.alpinelinux.org"

ENV ALPINE_VERSION=${ALPINE_VERSION} \
    BUILD_DATE=${BUILD_DATE} \
    ENVSUBST_VERSION=${ENVSUBST_VERSION} \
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

RUN set -eux; \
	if [ "${APK_MIRROR:-}" != "dl-cdn.alpinelinux.org" ]; then \
        sed -i "s|dl-cdn.alpinelinux.org|${APK_MIRROR}|g" /etc/apk/repositories; \
    fi; \
    apk update; \
	# 安装 tini 和 su-exec
	apk add --no-cache \
	    tini \
	    su-exec \
	    libintl \
		tzdata && \
	\
	# 编译 envsubst（使用 git clone 避免兼容性问题）
	# apk add --no-cache --virtual .build-deps \
	#     git \
	#     gcc \
	#     make \
	#     libc-dev && \
	# cd /tmp && \
	# git clone --depth 1 --branch v${ENVSUBST_VERSION} \
	#     https://github.com/tekintian/envsubst.git && \
	# cd envsubst && \
	# make && make install && \
	# chmod +x /usr/local/bin/envsubst && \
	# mv /usr/local/bin/envsubst /usr/bin/envsubst && \
	\
	# 清理
	# apk del --purge .build-deps & \
	rm -rf /var/cache/apk/* /tmp/* 

# 默认使用 tini 作为入口点
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["/bin/sh"]
