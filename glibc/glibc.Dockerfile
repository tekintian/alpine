#
# This is the alpine linux with glibc
# 带有glibc的alpine linux, glibc为alpine系统运行java的必备库
# @author tekintian
#

ARG ALPINE_VERSION=3.14

# ======================= Stage 1: 下载 glibc =======================
FROM alpine:${ALPINE_VERSION} AS builder

ARG ALPINE_VERSION=3.14 \
    GLIBC_VERSION=2.28-r0 \
    APK_MIRROR="mirrors.aliyun.com" \
    CACHE_BUST=$(date +%s)

RUN set -eux; \
	apk update; \
	apk add --no-cache ca-certificates wget curl; \
	cd /tmp/; \
	echo "Downloading sgerrand.rsa.pub key..."; \
	wget --timeout=30 --tries=3 -O /etc/apk/keys/sgerrand.rsa.pub https://alpine-pkgs.sgerrand.com/sgerrand.rsa.pub || \
	curl -f --retry 3 --retry-delay 5 -o /etc/apk/keys/sgerrand.rsa.pub https://alpine-pkgs.sgerrand.com/sgerrand.rsa.pub; \
	test -f /etc/apk/keys/sgerrand.rsa.pub || (echo "ERROR: sgerrand.rsa.pub download failed" && exit 1); \
	ls -la /etc/apk/keys/sgerrand.rsa.pub && \
	echo "Downloading glibc packages..."; \
	wget --timeout=30 --tries=3 -O glibc-${GLIBC_VERSION}.apk "https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-${GLIBC_VERSION}.apk" || \
	curl -f --retry 3 --retry-delay 5 -L -o glibc-${GLIBC_VERSION}.apk "https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-${GLIBC_VERSION}.apk"; \
	test -f glibc-${GLIBC_VERSION}.apk || (echo "ERROR: glibc-${GLIBC_VERSION}.apk download failed" && exit 1); \
	wget --timeout=30 --tries=3 -O glibc-bin-${GLIBC_VERSION}.apk "https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-bin-${GLIBC_VERSION}.apk" || \
	curl -f --retry 3 --retry-delay 5 -L -o glibc-bin-${GLIBC_VERSION}.apk "https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-bin-${GLIBC_VERSION}.apk"; \
	test -f glibc-bin-${GLIBC_VERSION}.apk || (echo "ERROR: glibc-bin-${GLIBC_VERSION}.apk download failed" && exit 1); \
	ls -la /tmp/*.apk && echo "All downloads completed successfully"

RUN set -eux; \
    apk add --no-cache wget gcc make libc-dev tzdata; \
    cd /tmp && \
    wget -O envsubst.tar.gz https://github.com/tekintian/envsubst/archive/refs/heads/main.tar.gz && \
    mkdir -p envsubst && \
    tar -xzf envsubst.tar.gz -C envsubst --strip-components=1 && \
    cd envsubst && \
    make && make install && \
    chmod +x /usr/local/bin/envsubst && \
    cd /tmp && \
    mkdir -p /opt/zoneinfo && \
    cp -a /usr/share/zoneinfo/GMT /opt/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/PRC /opt/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/EST /opt/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/UTC /opt/zoneinfo/ && \
    rm -rf /var/cache/apk/* /tmp/envsubst* /tmp/*.tar.gz

# ======================= Stage 3: 最终运行镜像（无编译工具） =======================
FROM alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION=3.14 \
    GLIBC_VERSION=2.28-r0 \
    BUILD_DATE="2026"

# OCI 标准 LABEL（你提供的原版）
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

# 复制 glibc
COPY --from=builder /tmp/*.apk /tmp/
COPY --from=builder /etc/apk/keys/sgerrand.rsa.pub /etc/apk/keys/

# 复制编译好的 envsubst 二进制文件
COPY --from=builder /usr/local/bin/envsubst /usr/local/bin/envsubst
COPY --from=builder "/opt/zoneinfo" "/usr/share/zoneinfo"

RUN set -eux; \
	apk update; \
	apk add --no-cache tini su-exec ca-certificates wget; \
	\
	# 时区
	mkdir -p /usr/share/zoneinfo/Asia && \
    rm -f /etc/localtime && \
    ln -s /usr/share/zoneinfo/PRC /etc/localtime && \
    ln -s /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai && \
    echo "Asia/Shanghai" > /etc/timezone && \
	\
	# 安装 glibc
	cd /tmp/; \
	apk add --no-cache --allow-untrusted --overwrite glibc-${GLIBC_VERSION}.apk glibc-bin-${GLIBC_VERSION}.apk; \
	/usr/glibc-compat/sbin/ldconfig /lib /usr/glibc-compat/lib; \
	\
	# 清理临时文件
	rm -rf /tmp/* /var/cache/apk/*

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["/bin/sh"]