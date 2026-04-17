FROM tekintian/alpine:3.15
LABEL maintainer="tekintian@gmail.com"

RUN cd /tmp/; \
	\
	#在 /etc/fstab中追加cgroup挂载
	echo "cgroup /sys/fs/cgroup cgroup defaults 0 0" >> /etc/fstab; \
	\
	#创建cgconfig.confpei'z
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
	rm -rf /tmp/*