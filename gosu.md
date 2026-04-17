# Gosu

docker build -f 3.16-gosu.Dockerfile -t tekintian/alpine:3.16-gosu .

docker push tekintian/alpine:3.16-gosu

## 自己编译
edge-gosu-builder.Dockerfile


## 使用官方编译好的bin

~~~dockerfile

ARG GITHUB_MIRROR="https://gh.flyinbug.top/gh/"
ARG GOSU_VERSION=1.14

RUN set -eux; \
	\
	sed -i 's/dl-cdn.alpinelinux.org/mirrors.tuna.tsinghua.edu.cn/g' /etc/apk/repositories ;\
	# sed -i 's/https/http/' /etc/apk/repositories; \
	apk update --allow-untrusted; \
	apk add --no-cache --virtual .build-deps \
	    ca-certificates \
	    wget \
		dpkg \
		gnupg \
	; \
	\
	cd /tmp/;\
	cd /tmp; \
	# install gosu
	# alpine中的arch为 amd64
	# https://gh.flyinbug.top/gh/https://github.com/tianon/gosu/releases/download/1.14/gosu-amd64
	dpkgArch="$(dpkg --print-architecture | awk -F- '{ print $NF }')"; \
	wget -O /usr/bin/gosu "${GITHUB_MIRROR}https://github.com/tianon/gosu/releases/download/$GOSU_VERSION/gosu-$dpkgArch"; \
	wget -O /usr/bin/gosu.asc "${GITHUB_MIRROR}https://github.com/tianon/gosu/releases/download/$GOSU_VERSION/gosu-$dpkgArch.asc"; \
	\
# verify the signature
	export GNUPGHOME="$(mktemp -d)"; \
	gpg --batch --keyserver hkps://keys.openpgp.org --recv-keys B42F6819007F00F88E364FD4036A9C25BF357DD4; \
	gpg --batch --verify /usr/bin/gosu.asc /usr/bin/gosu; \
	command -v gpgconf && gpgconf --kill all || :; \
	rm -rf "$GNUPGHOME" /usr/bin/gosu.asc; \
	\
	chmod +x /usr/bin/gosu; \
	\

~~~


## 提取远程内容

https://www.speedtest.net/apps/cli
~~~sh
curl -fSL --user-agent 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/101.0.4951.41 Safari/537.36 Edg/101.0.1210.26' 'https://www.speedtest.net/apps/cli' \
                | grep -oE '"https?://[^"]+/ookla-speedtest-[^"/]+-linux-[^"/]+[.]tgz"' \
                | cut -d'"' -f2

~~~

https://install.speedtest.net/app/cli/ookla-speedtest-1.2.0-linux-i386.tgz
https://install.speedtest.net/app/cli/ookla-speedtest-1.2.0-linux-x86_64.tgz
https://install.speedtest.net/app/cli/ookla-speedtest-1.2.0-linux-armel.tgz
https://install.speedtest.net/app/cli/ookla-speedtest-1.2.0-linux-armhf.tgz
https://install.speedtest.net/app/cli/ookla-speedtest-1.2.0-linux-aarch64.tgz

