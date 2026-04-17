FROM alpine:3.15 AS alpine
LABEL maintainer="tekintian@gmail.com"

RUN sed -i -e 's/dl-cdn.alpinelinux.org/mirrors.tuna.tsinghua.edu.cn/' /etc/apk/repositories; \
	apk update; \
	apk add --no-cache --virtual .build-deps; \
	    wget; \
		unzip; \
	\
	cd /tmp/; \
	wget https://tekintian.coding.net/p/alpine/d/alpine/git/raw/master/zoneinfo.zip -O zoneinfo.zip --no-check-certificate; \
	unzip zoneinfo.zip; \
	mkdir -p /usr/share/zoneinfo; \
	mv zoneinfo/* /usr/share/zoneinfo/; \
	rm -rf /etc/localtime; \
	mkdir -p /usr/share/zoneinfo/Asia; \
	ln -s /usr/share/zoneinfo/PRC /etc/localtime; \
	ln -s /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai; \
	echo "Asia/Shanghai" >  /etc/timezone; \
	echo "cgroup /sys/fs/cgroup cgroup defaults 0 0" >> /etc/fstab; \
	{ \
		echo 'mount {'; \
		echo 'cpuacct = /cgroup/cpuacct;'; \
		echo 'memory = /cgroup/memory;'; \
		echo 'devices = /cgroup/devices;'; \
		echo 'freezer = /cgroup/freezer;'; \
		echo 'net_cls = /cgroup/net_cls;'; \
		echo 'blkio = /cgroup/blkio;'; \
		echo 'cpuset = /cgroup/cpuset;'; \
		echo 'cpu = /cgroup/cpu;'; \
		echo '}'; \
	} | tee /etc/cgconfig.conf; \
	swapoff -a; \
	rc-update add cgroups default; \
	apk add --no-cache curl findmnt grep blkid ; \
	rm -rf /var/cache/apk/*; \
	apk del .build-deps; \
	rm -rf /tmp/*