# Alpine with Gosu
# 轻量级基础镜像，集成 gosu（用户权限切换工具）和 tini
# @author tekintian <tekintian@gmail.com>

ARG ALPINE_VERSION="3.20"
ARG BUILD_DATE="2026-01-01T00:00:00Z"
ARG ENVSUBST_VERSION="2.2.0"
ARG GOSU_VERSION="1.17"

# ==============================================================================
# Stage 1: Build gosu from source
# ==============================================================================
FROM golang:1.21-alpine${ALPINE_VERSION} AS gosu-builder

ARG GOSU_VERSION

# 禁用 CGO 以确保静态链接（无 libc 依赖）
ENV CGO_ENABLED=0
ENV GOPROXY="https://goproxy.cn,https://goproxy.io,direct"

RUN set -eux; \
	apk add --no-cache git && \
	\
	# 克隆 gosu 源码
	git clone --depth 1 --branch ${GOSU_VERSION} \
	    https://github.com/tianon/gosu.git /go/src/github.com/tianon/gosu && \
	cd /go/src/github.com/tianon/gosu && \
	\
	# 下载依赖
	go mod download && \
	go mod verify && \
	\
	# 编译 gosu
	GOARCH=$(go env GOARCH) go build -v -ldflags '-d -s -w' -o /gosu && \
	\
	# 验证
	/gosu --version && \
	/gosu nobody id && \
	\
	# 清理
	rm -rf /go/pkg/mod /go/src

# ==============================================================================
# Stage 2: Build envsubst
# ==============================================================================
FROM alpine:${ALPINE_VERSION} AS envsubst-builder

ARG ENVSUBST_VERSION

RUN apk add --no-cache --virtual .build-deps \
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
    # 清理构建依赖
    apk del --purge .build-deps && \
    rm -rf /var/cache/apk/* /tmp/*

# ==============================================================================
# Stage 3: Final image
# ==============================================================================
FROM alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION
ARG BUILD_DATE
ARG ENVSUBST_VERSION
ARG GOSU_VERSION

ENV ALPINE_VERSION=${ALPINE_VERSION} \
    BUILD_DATE=${BUILD_DATE} \
    ENVSUBST_VERSION=${ENVSUBST_VERSION} \
    GOSU_VERSION=${GOSU_VERSION} \
    TZ=Asia/Shanghai \
    LANG=C.UTF-8 \
    LANGUAGE=C.UTF-8 \
    LC_ALL=C.UTF-8

LABEL maintainer="tekintian <tekintian@gmail.com>" \
      name="alpine" \
      version="${ALPINE_VERSION}-gosu" \
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.url="https://ai.tekin.cn/" \
      org.opencontainers.image.documentation="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="alpine:${ALPINE_VERSION}-gosu (Alpine ${ALPINE_VERSION} with Gosu & Tini)" \
      org.opencontainers.image.description="Alpine ${ALPINE_VERSION} 基础镜像，集成 gosu（从源码编译的用户权限切换工具）、tini（PID 1 管理器）、envsubst 和 PRC 时区。专为容器化应用设计的轻量级、安全基础镜像，支持正确的信号处理和用户权限管理。构建时间 ${BUILD_DATE}。" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${ALPINE_VERSION}-gosu" \
      org.opencontainers.image.vendor="tekintian" \
      org.opencontainers.image.base.name="alpine:${ALPINE_VERSION}" \
      org.opencontainers.image.keywords="alpine,gosu,tini,base-image,PRC,envsubst,tzdata,pid1,权限切换,轻量级,安全,Docker,多架构"

RUN set -eux; \
	# 安装 tini 和依赖
	apk add --no-cache \
	    tini \
	    libintl && \
	\
	# 设置时区
	mkdir -p /usr/share/zoneinfo/Asia && \
	rm -f /etc/localtime && \
	ln -sf /usr/share/zoneinfo/PRC /etc/localtime && \
	ln -sf /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai && \
	echo "Asia/Shanghai" > /etc/timezone && \
	\
	# 清理
	rm -rf /var/cache/apk/*

# 从 builder 阶段复制编译好的二进制文件
COPY --from=gosu-builder /gosu /usr/local/bin/gosu
COPY --from=envsubst-builder /usr/local/bin/envsubst /usr/bin/envsubst

# 设置权限并验证
RUN chmod +x /usr/local/bin/gosu && \
    gosu --version && \
    gosu nobody true

# 默认使用 tini 作为入口点
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["/bin/sh"]
