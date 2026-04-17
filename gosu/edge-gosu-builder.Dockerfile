FROM golang:1.19-alpine3.16 as builder

# disable CGO for ALL THE THINGS (to help ensure no libc)
ENV CGO_ENABLED 0
# GO MIRROR
ENV GOPROXY="https://goproxy.cn,https://goproxy.io,direct"
ENV BUILD_FLAGS="-v -ldflags '-d -s -w'"
ARG GITHUB_MIRROR="https://gh.flyinbug.top/gh/"
WORKDIR /go/src/github.com/tianon/gosu

RUN set -eux; \
	\
	sed -i 's/dl-cdn.alpinelinux.org/mirrors.tuna.tsinghua.edu.cn/g' /etc/apk/repositories ; \
	apk add --no-cache file wget curl tar xz; \
	mkdir -p /go/src/github.com/tianon/gosu ; \
	cd /go/src/github.com/tianon/gosu ; \
	wget -O gosu.tar.gz ${GITHUB_MIRROR}https://github.com/tianon/gosu/archive/refs/heads/master.tar.gz --no-check-certificate ; \
	tar -zxvf gosu.tar.gz --strip-components=1 ; \
	rm -rf gosu.tar.gz; \
	go mod download; \
	go mod verify

# gosu-$(dpkg --print-architecture)
RUN set -eux; \
	eval "GOARCH=amd64 go build $BUILD_FLAGS -o /go/bin/gosu-amd64"; \
	file /go/bin/gosu-amd64; \
	/go/bin/gosu-amd64 --version; \
	/go/bin/gosu-amd64 nobody id; \
	/go/bin/gosu-amd64 nobody ls -l /proc/self/fd

RUN set -eux; \
	eval "GOARCH=386 go build $BUILD_FLAGS -o /go/bin/gosu-i386"; \
	file /go/bin/gosu-i386; \
	/go/bin/gosu-i386 --version; \
	/go/bin/gosu-i386 nobody id; \
	/go/bin/gosu-i386 nobody ls -l /proc/self/fd

RUN set -eux; \
	eval "GOARCH=arm GOARM=5 go build $BUILD_FLAGS -o /go/bin/gosu-armel"; \
	file /go/bin/gosu-armel

RUN set -eux; \
	eval "GOARCH=arm GOARM=6 go build $BUILD_FLAGS -o /go/bin/gosu-armhf"; \
	file /go/bin/gosu-armhf

# boo Raspberry Pi, making life hard (armhf-is-v7 vs armhf-is-v6 ...)
#RUN set -eux; \
#	eval "GOARCH=arm GOARM=7 go build $BUILD_FLAGS -o /go/bin/gosu-armhf"; \
#	file /go/bin/gosu-armhf

RUN set -eux; \
	eval "GOARCH=arm64 go build $BUILD_FLAGS -o /go/bin/gosu-arm64"; \
	file /go/bin/gosu-arm64

RUN set -eux; \
	eval "GOARCH=mips64le go build $BUILD_FLAGS -o /go/bin/gosu-mips64el"; \
	file /go/bin/gosu-mips64el

RUN set -eux; \
	eval "GOARCH=ppc64le go build $BUILD_FLAGS -o /go/bin/gosu-ppc64el"; \
	file /go/bin/gosu-ppc64el

RUN set -eux; \
	eval "GOARCH=riscv64 go build $BUILD_FLAGS -o /go/bin/gosu-riscv64"; \
	file /go/bin/gosu-riscv64

RUN set -eux; \
	eval "GOARCH=s390x go build $BUILD_FLAGS -o /go/bin/gosu-s390x"; \
	file /go/bin/gosu-s390x

RUN set -eux; ls -lAFh /go/bin/gosu-*; file /go/bin/gosu-*


# run container
FROM alpine:edge

ARG GITHUB_MIRROR="https://gh.flyinbug.top/gh/"

COPY --from=builder "/go/bin/gosu-amd64" "/usr/bin/gosu"

RUN set -eux; \
	\
	sed -i 's/dl-cdn.alpinelinux.org/mirrors.tuna.tsinghua.edu.cn/g' /etc/apk/repositories ;\
	# sed -i 's/https/http/' /etc/apk/repositories; \
	apk update --allow-untrusted; \
	apk add --no-cache --virtual .build-deps \
	    ca-certificates \
	    wget \
		unzip; \
	\
	cd /tmp/;\
	\
	apk add --no-cache libintl;\
	wget -O /usr/bin/envsubst "http://docker.lan.yunnan.ws/envsubst";\
	chmod +x /usr/bin/envsubst ; \
	\
	wget -O zoneinfo.zip http://docker.lan.yunnan.ws/zoneinfo.zip;\
	unzip -d /usr/share/ zoneinfo.zip ;\
	rm -rf /etc/localtime ;\
	mkdir -p /usr/share/zoneinfo/Asia; \
	ln -s /usr/share/zoneinfo/PRC /etc/localtime ;\
	ln -s /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai ;\
	echo "Asia/Shanghai" >  /etc/timezone ;\
	\
	cd /tmp; \
	\
	chmod +x /usr/bin/gosu; \
	\
	rm -rf /var/cache/apk/* ;\
	apk del --no-network .build-deps; \
	rm -rf /tmp/*