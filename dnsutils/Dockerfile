# Alpine DNS Utilities
# 轻量级 DNS 工具镜像，集成 bind-tools、dnsmasq、curl 和网络工具
# @author tekintian <tekintian@gmail.com>

ARG ALPINE_VERSION="3.20"
ARG BUILD_DATE="2026-01-01T00:00:00Z"

FROM ghcr.io/tekintian/alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION
ARG BUILD_DATE

ENV ALPINE_VERSION=${ALPINE_VERSION} \
    BUILD_DATE=${BUILD_DATE} \
    TZ=Asia/Shanghai \
    LANG=C.UTF-8 \
    LANGUAGE=C.UTF-8 \
    LC_ALL=C.UTF-8

LABEL maintainer="tekintian <tekintian@gmail.com>" \
      name="alpine" \
      version="${ALPINE_VERSION}-dnsutils" \
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.url="https://ai.tekin.cn/" \
      org.opencontainers.image.documentation="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="alpine:${ALPINE_VERSION}-dnsutils (Alpine ${ALPINE_VERSION} with DNS Utilities)" \
      org.opencontainers.image.description="Alpine ${ALPINE_VERSION} 基础镜像，集成 DNS 诊断工具（dig、nslookup、drill）、dnsmasq DNS 缓存服务器、curl、netcat 和网络工具。专为网络调试和 DNS 测试设计的轻量级工具箱。构建时间 ${BUILD_DATE}。" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${ALPINE_VERSION}-dnsutils" \
      org.opencontainers.image.vendor="tekintian" \
      org.opencontainers.image.base.name="alpine:${ALPINE_VERSION}" \
      org.opencontainers.image.keywords="alpine,dns,dnsutils,bind-tools,dig,nslookup,drill,dnsmasq,curl,netcat,network,debug,轻量级,安全,Docker,多架构"

RUN set -eux; \
	# 安装 DNS 和网络工具
	apk add --no-cache \
	    bash \
	    bind-tools \
	    drill \
	    dnsmasq \
	    netcat-openbsd \
	    net-tools \
	    curl \
	    iproute2 \
	    busybox-extras && \
	\
	# 清理
	rm -rf /var/cache/apk/*

# 默认命令
CMD ["/bin/bash"]
