FROM tekintian/alpine:edge-gosu as builder
# just copy gosu

FROM alpine:3.16

LABEL maintainer="TekinTian tekintian@gmail.com" \
      name="alpine" \
      description="My Alpine Base images" \
      cn.tekin.alpine="3.16"

COPY --from=builder "/usr/bin/gosu" "/usr/bin/gosu"

RUN set -eux; \
	sed -i -e 's/dl-cdn.alpinelinux.org/mirrors.tuna.tsinghua.edu.cn/' /etc/apk/repositories ;\
	apk add --no-cache tini; \
	apk add --no-cache --virtual .build-deps \
	    wget \
		unzip \
	;\
	cd /tmp/ ;\
	chmod +x /usr/bin/gosu; \
	\
	apk add --no-cache libintl;\
	wget -O /usr/bin/envsubst "http://docker.lan.yunnan.ws/envsubst";\
	chmod +x /usr/bin/envsubst; \
	\
	wget http://docker.lan.yunnan.ws/zoneinfo.zip -O zoneinfo.zip;\
	mkdir -p /usr/share ;\
	unzip -d /usr/share/ zoneinfo.zip ;\
	rm -rf /etc/localtime ;\
	mkdir -p /usr/share/zoneinfo/Asia ;\
	ln -s /usr/share/zoneinfo/PRC /etc/localtime ;\
	ln -s /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai ;\
	echo "Asia/Shanghai" >  /etc/timezone ;\
	rm -rf /var/cache/apk/* ;\
	apk del --no-network .build-deps; \
	rm -rf /tmp/*


