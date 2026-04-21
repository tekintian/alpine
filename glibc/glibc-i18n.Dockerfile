#
# This is the alpine linux with glibc
# 带有glibc的alpine linux,  glibc为alpine系统运行java的必备库
# @author tekintian
# https://www.oracle.com/java/technologies/javase/javase8u211-later-archive-downloads.html
# 
ARG ALPINE_VERSION=3.14
FROM alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION=3.14 \
    GLIBC_VERSION=2.28-r0 \
    APK_MIRROR="mirrors.aliyun.com" \
    BUILD_DATE="2026-04-19T17:59:36"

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

RUN set -eux; \
	sed -i -e "s/dl-cdn.alpinelinux.org/${APK_MIRROR}/" /etc/apk/repositories ;\
	apk update; \
	apk add --no-cache tini su-exec ca-certificates wget tzdata; \
	\
	rm -rf /etc/localtime; \
	ln -sf /usr/share/zoneinfo/PRC /etc/localtime; \
	mkdir -p /usr/share/zoneinfo/Asia; \
	ln -sf /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai; \
	echo "Asia/Shanghai" >  /etc/timezone; \
	\
	cd /tmp/; \
	# glibc install
	wget -O /etc/apk/keys/sgerrand.rsa.pub https://alpine-pkgs.sgerrand.com/sgerrand.rsa.pub; \
	# alpine运行java必备的glibc
	wget -O glibc-${GLIBC_VERSION}.apk https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-${GLIBC_VERSION}.apk; \
	wget -O glibc-bin-${GLIBC_VERSION}.apk https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-bin-${GLIBC_VERSION}.apk; \
	wget -O glibc-i18n-${GLIBC_VERSION}.apk https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-i18n-${GLIBC_VERSION}.apk; \
	\
	# apk文件安装
	apk add glibc-${GLIBC_VERSION}.apk glibc-bin-${GLIBC_VERSION}.apk glibc-i18n-${GLIBC_VERSION}.apk; \
	rm -rf *.apk; \
	\
	/usr/glibc-compat/bin/localedef -i zh_CN -f UTF-8 zh_CN.UTF-8; \
    ( /usr/glibc-compat/bin/localedef --force --inputfile POSIX --charmap UTF-8 C.UTF-8 || true ); \
    echo "export LANG=C.UTF-8" > /etc/profile.d/locale.sh; \
    /usr/glibc-compat/sbin/ldconfig /lib /usr/glibc-compat/lib; \
	\
	rm -rf /tmp/*; \
	rm -rf /var/cache/apk/*