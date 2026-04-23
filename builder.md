# Docker Builder



~~~sh
#定义FROM 中用的alpine版本,注意这个只能放到这里,否则无法识别
ARG ALPINE_VERSION="3.5"

# builder container
# 在运行容器中使用 COPY --from=builder "/xxx" "/xxx" 即可将builder容器中创建的内容拷贝到运行容器中
FROM alpine:3.15 as builder

ARG GITHUB_MIRROR="https://gh.flyinbug.top/gh/"
ENV ALPINE_VERSION=${ALPINE_VERSION:-3.5} \
    APK_MIRROR=${APK_MIRROR:-"mirrors.tuna.tsinghua.edu.cn"}

RUN set -eux; \
	sed -i -e "s/dl-cdn.alpinelinux.org/${APK_MIRROR}/g" /etc/apk/repositories ;\
	# 增加testing分支到apk仓库
	# echo "https://${APK_MIRROR}/alpine/edge/testing" >> /etc/apk/repositories ;\
	# 注意 因为有测试分支,所以下面的所有的apk xx操作后面都需要带上 --allow-untrusted
	# apk update --allow-untrusted; \
	# install envsubst to /usr/bin/envsubst
	# apk add envsubst --allow-untrusted; \
	\
	apk update; \
	# install src build deps
	apk add --no-cache --virtual .build-deps \
	    wget \
	    g++ gcc libc-dev make \
	  # autoconf pkgconf re2c \
	; \
	cd /tmp; \
	wget -O /tmp/envsubst-main.tar.gz ${GITHUB_MIRROR}https://github.com/tekintian/envsubst/archive/refs/heads/main.tar.gz --no-check-certificate; \
	mkdir -p /tmp/envsubst; \
	tar -zxvf envsubst-main.tar.gz -C /tmp/envsubst --strip-components=1; \
	cd /tmp/envsubst; \
	make; \
	# default install to /usr/local/bin/envsubst
	make install; \
	# \
	# gettext中包含的envsubst安装路径为 /usr/bin/envsubst
	# apk add --no-cache gettext --allow-untrusted; \
	\
	cd /tmp; \
	apk add --no-cache tzdata;\
	#按需拷贝tz数据
	mkdir -p /opt/zoneinfo;\
	cp -a /usr/share/zoneinfo/GMT /opt/zoneinfo/;\
	cp -a /usr/share/zoneinfo/PRC /opt/zoneinfo/;\
	cp -a /usr/share/zoneinfo/EST /opt/zoneinfo/;\
	cp -a /usr/share/zoneinfo/UTC /opt/zoneinfo/;\
	\
	# clear the build deps
	apk del --no-network .build-deps; \
	# clear cache and tmp file
	[ -d /var/cache/apk ]; \
	rm -rf /var/cache/apk/*; \
	rm -rf /tmp/*

# runtime container
FROM alpine:${ALPINE_VERSION}

LABEL org.opencontainers.image.authors="Tekin<tekintian@gmail.com>" \
      org.opencontainers.image.description="alpine ${ALPINE_VERSION} linux with envsubst app, by http://ai.tekin.cn" \
      org.opencontainers.image.ref.name="alpine-envsubst" \
      org.opencontainers.image.source="https://github.com/tekintian/" \
      org.opencontainers.image.title="alpine ${ALPINE_VERSION} envsubst " \
      org.opencontainers.image.vendor="Yunnan.ws Inc" \
      org.opencontainers.image.version="1.0"

ENV ALPINE_VERSION=${ALPINE_VERSION:-3.5} \
    APK_MIRROR=${APK_MIRROR:-"mirrors.ustc.edu.cn"} \
    APP_NAME="alpine-envsubst" AUTHOR="Tekin<tekintian@gmail.com>"

# copy envsubst from builder
COPY --from=builder "/usr/local/bin/envsubst" "/usr/bin/envsubst"
# 从tzdata包中按需拷贝需要的TZ数据
COPY --from=builder "/opt/zoneinfo" "/usr/share/zoneinfo"

# copy local entrypoint.sh
COPY entrypoint.sh /entrypoint.sh

RUN set -eux; \
	sed -i -e "s/dl-cdn.alpinelinux.org/${APK_MIRROR}/g" /etc/apk/repositories ;\
	apk add --no-cache --virtual .build-deps \
	    wget \
	;\
	chmod +x /entrypoint.sh; \
	\
	sed -i -e 's/dl-cdn.alpinelinux.org/mirrors.tuna.tsinghua.edu.cn/g' /etc/apk/repositories; \
	apk update; \
	# apk add --no-cache musl ;\
	# apk add --no-cache musl libintl;\
	apk add --no-cache --virtual .build-deps \
		unzip \
		wget \
	; \
	\
	chmod +x /usr/bin/envsubst ; \
	\
	# wget -O zoneinfo.zip "http://docker.lan.yunnan.ws/zoneinfo.zip"; \
	# mkdir -p /usr/share; \
	# unzip -d /usr/share/zoneinfo zoneinfo.zip; \
	# rm zoneinfo.zip; \
	# \
	rm -rf /etc/localtime; \
	ln -sf /usr/share/zoneinfo/PRC /etc/localtime; \
	mkdir -p /usr/share/zoneinfo/Asia; \
	ln -sf /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai; \
	echo "Asia/Shanghai" >  /etc/timezone; \
	apk del --no-network .build-deps; \
	rm -rf /var/cache/apk/*; \
	rm -rf /tmp/*; \
	echo '${APP_NAME} Docker Example: docker run --rm -v /yourpath/test:/tmp tekintian/alpine-envsubst /tmp/test.conf /tmp/env_file'>/tmp/test.conf

ENTRYPOINT ["/entrypoint.sh"]

~~~

