#
# This is the alpine linux with glibc
# 带有glibc的alpine linux,  glibc为alpine系统运行java的必备库
# @author tekintian
# https://www.oracle.com/java/technologies/javase/javase8u211-later-archive-downloads.html
# 
ARG ALPINE_VERSION=3.14
FROM alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION=3.14 \
    SRC_URL="http://docker.lan.yunnan.ws" \
    GLIBC_VERSION=2.28-r0 \
    APK_MIRROR="mirrors.aliyun.com" \
    BUILD_DATE="2022-11-29T17:59:36" \
    GITHUB_MIRROR=""

LABEL maintainer="TekinTian tekintian@gmail.com" \
      name="alpine-glibc-i18n" \
      version="${GLIBC_VERSION}" \
      description="Java Base Runtime Glibc-i18n ${GLIBC_VERSION} with Alpine ${ALPINE_VERSION} linux Docker images" \
      url="http://dev.tekin.cn" \
      build.date="$BUILD_DATE" \
      repo.url="https://hub.docker.com/r/tekintian/alpine"

RUN set -eux; \
	sed -i -e "s/dl-cdn.alpinelinux.org/${APK_MIRROR}/" /etc/apk/repositories ;\
	apk update; \
	apk add --no-cache tini su-exec; \
	apk add --no-cache --virtual .build-deps \
	  ca-certificates \
	  wget \
	  unzip; \
	\
	cd /tmp/; \
	wget ${SRC_URL}/zoneinfo.zip -O zoneinfo.zip --no-check-certificate; \
	unzip zoneinfo.zip -d /usr/share/; \
	rm -rf /etc/localtime; \
	ln -s /usr/share/zoneinfo/PRC /etc/localtime; \
	mkdir -p /usr/share/zoneinfo/Asia; \
	ln -s /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai; \
	echo "Asia/Shanghai" >  /etc/timezone; \
	\
	cd /tmp/; \
	# glibc install
	wget -O /etc/apk/keys/sgerrand.rsa.pub https://alpine-pkgs.sgerrand.com/sgerrand.rsa.pub --no-check-certificate; \
	# alpine运行java必备的glibc
	wget -O glibc-${GLIBC_VERSION}.apk ${GITHUB_MIRROR}https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-${GLIBC_VERSION}.apk  --no-check-certificate; \
	wget -O glibc-bin-${GLIBC_VERSION}.apk ${GITHUB_MIRROR}https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-bin-${GLIBC_VERSION}.apk --no-check-certificate; \
	wget -O glibc-i18n-${GLIBC_VERSION}.apk ${GITHUB_MIRROR}https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-i18n-${GLIBC_VERSION}.apk --no-check-certificate; \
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
    /usr/glibc-compat/sbin/ldconfig /lib /usr/glibc-compat/lib; \
	\
	rm -rf /tmp/*; \
	rm -rf /var/cache/apk/*; \
	apk del --purge .build-deps
