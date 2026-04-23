# Alpine SSH Server
# 轻量级 SSH 服务器镜像，基于 Alpine Linux 和 OpenSSH
# @author tekintian <tekintian@gmail.com>

ARG ALPINE_VERSION="3.20"
ARG BUILD_DATE="2026-01-01T00:00:00Z"
ARG ENVSUBST_VERSION="2.2.0"

FROM alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION
ARG BUILD_DATE
ARG ENVSUBST_VERSION
ARG APK_MIRROR="dl-cdn.alpinelinux.org"

ENV ALPINE_VERSION=${ALPINE_VERSION} \
    BUILD_DATE=${BUILD_DATE} \
    ENVSUBST_VERSION=${ENVSUBST_VERSION} \
    TZ=Asia/Shanghai \
    LANG=C.UTF-8 \
    LANGUAGE=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    SSH_PORT=22 \
    ROOT_PASSWORD=root \
    PERMIT_ROOT_LOGIN=yes \
    PASSWORD_AUTHENTICATION=yes

LABEL maintainer="tekintian <tekintian@gmail.com>" \
      name="alpine" \
      version="${ALPINE_VERSION}-ssh" \
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.url="https://ai.tekin.cn/" \
      org.opencontainers.image.documentation="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="alpine:${ALPINE_VERSION}-ssh (Alpine ${ALPINE_VERSION} with OpenSSH Server)" \
      org.opencontainers.image.description="Alpine ${ALPINE_VERSION} 基础镜像，集成 OpenSSH 服务器、envsubst 和 PRC 时区。轻量级、安全的 SSH 服务器，支持密码认证和密钥认证，可配置 root 登录权限。专为远程管理和开发环境设计。构建时间 ${BUILD_DATE}。" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${ALPINE_VERSION}-ssh" \
      org.opencontainers.image.vendor="tekintian" \
      org.opencontainers.image.base.name="alpine:${ALPINE_VERSION}" \
      org.opencontainers.image.keywords="alpine,ssh,openssh,ssh-server,remote-access,PRC,envsubst,tzdata,轻量级,安全,Docker,多架构"

RUN set -eux; \
	if [ "${APK_MIRROR:-}" != "dl-cdn.alpinelinux.org" ]; then \
        sed -i "s|dl-cdn.alpinelinux.org|${APK_MIRROR}|g" /etc/apk/repositories; \
    fi; \
    apk update; \
	# 安装 OpenSSH 服务器和依赖
	apk add --no-cache \
	    openssh-server \
	    openrc \
	    bash \
	    libintl \
		tzdata && \
	\
	# 编译 envsubst（使用 git clone 避免兼容性问题）
	apk add --no-cache --virtual .build-deps \
	    git \
	    gcc \
	    make \
	    libc-dev && \
	cd /tmp && \
	git clone --depth 1 --branch v${ENVSUBST_VERSION} \
	    https://github.com/tekintian/envsubst.git && \
	cd envsubst && \
	make && make install && \
	chmod +x /usr/local/bin/envsubst && \
	mv /usr/local/bin/envsubst /usr/bin/envsubst && \
	\
	# 设置时区
	mkdir -p /usr/share/zoneinfo/Asia && \
	rm -f /etc/localtime && \
	ln -sf /usr/share/zoneinfo/PRC /etc/localtime && \
	ln -sf /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai && \
	echo "Asia/Shanghai" > /etc/timezone && \
	\
	# 配置 SSH
	mkdir -p /run/openrc && \
	touch /run/openrc/softlevel && \
	rc-update add sshd default && \
	\
	# 生成 SSH 主机密钥
	ssh-keygen -A && \
	\
	# 清理
	rm -rf /var/cache/apk/* /tmp/* && \
	apk del --purge .build-deps

# 复制启动脚本
COPY sshd-entrypoint.sh /usr/local/bin/sshd-entrypoint.sh
RUN chmod +x /usr/local/bin/sshd-entrypoint.sh

# 暴露 SSH 端口
EXPOSE ${SSH_PORT}/tcp

# 健康检查
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD pgrep sshd > /dev/null 2>&1 || exit 1

# 工作目录
WORKDIR /root

# 使用启动脚本作为入口点
ENTRYPOINT ["/usr/local/bin/sshd-entrypoint.sh"]
CMD ["/usr/sbin/sshd", "-D"]
