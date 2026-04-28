ARG ALPINE_VERSION="3.20" # Alpine 版本 全局变量,阶段内必须重新声明才能使用
ARG BUILD_DATE="2026-01-01T00:00:00Z"
ARG ENVSUBST_VERSION="2.2.0"

# ==================== Builder Stage ====================
FROM alpine:${ALPINE_VERSION} AS builder

ARG ALPINE_VERSION
ARG BUILD_DATE
ARG ENVSUBST_VERSION
ARG APK_MIRROR="dl-cdn.alpinelinux.org"

ENV ALPINE_VERSION=${ALPINE_VERSION} \
    ENVSUBST_VERSION=${ENVSUBST_VERSION:-2.2.0}

ARG LOCAL_MIRROR=""
RUN set -eux; \
    if [ -n "${APK_MIRROR:-}" ]; then \
        echo "🔧 检测到 APK_MIRROR，正在替换软件源域名为: ${APK_MIRROR}"; \
        sed -i "s|\(https\?://\)[^/]*|\1${APK_MIRROR}|g" /etc/apk/repositories; \
    fi; \
    apk update; \
    apk add --no-cache curl; \
    # 创建下载脚本
    { \
        echo '#!/bin/sh'; \
        echo 'set -euo pipefail'; \
        echo '[ $# -lt 1 ] && { echo "用法: $0 <URL> [输出文件]"; exit 1; }'; \
        echo 'u="$1" o="${2:-$(basename "$u")}"'; \
        echo 'echo "===== 下载: $u ====="'; \
        echo 'if [ -n "${LOCAL_MIRROR:-}" ]; then'; \
        echo '  l=$(echo "$u" | sed -E "s#^https?://[^/]+#${LOCAL_MIRROR}#g")'; \
        echo '  echo "尝试镜像: $l"'; \
        echo '  curl -f --connect-timeout 3 -m 120 -o "$o" "$l" && { echo "✅ 镜像成功"; exit 0; }'; \
        echo '  echo "⚠️ 镜像失败，回退官方"'; \
        echo '  rm -f "$o"'; \
        echo 'fi'; \
        echo 'echo "⬇️ 官方下载..."'; \
        echo 'curl -fsSL --connect-timeout 5 -m 300 -o "$o" "$u"'; \
        echo 'echo "✅ 完成: $o"'; \
    } > /usr/local/bin/download; \
    chmod +x /usr/local/bin/download; \
    # 清理缓存
    rm -rf /var/cache/apk/* /tmp/*

RUN set -ex; \
    if [ "${APK_MIRROR:-}" != "dl-cdn.alpinelinux.org" ]; then \
        sed -i "s|\(https\?://\)[^/]*|\1${APK_MIRROR}|g" /etc/apk/repositories; \
    fi && \
    apk update && \
    apk add --no-cache --virtual .build-deps \
        ca-certificates \
        g++ gcc libc-dev make && \
    cd /tmp && \
	# git clone --depth 1 --branch v${ENVSUBST_VERSION} \
	#     https://github.com/tekintian/envsubst.git && \
    download "https://github.com/tekintian/envsubst/archive/refs/tags/v${ENVSUBST_VERSION}.tar.gz" envsubst.tar.gz && \
    tar -xzf envsubst.tar.gz && \
    mv envsubst-* envsubst && \
	cd envsubst && \
	make && make install && \
	chmod +x /usr/local/bin/envsubst && \
	\
    cd /tmp && \
    apk add --no-cache tzdata && \
    mkdir -p /opt/zoneinfo/Asia && \
    cp -a /usr/share/zoneinfo/GMT /opt/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/EST /opt/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/UTC /opt/zoneinfo/ && \
    cp -a /usr/share/zoneinfo/Asia/Shanghai /opt/zoneinfo/Asia/ && \
    # PRC 作为 Asia/Shanghai 的副本（兼容性）
    cp -a /usr/share/zoneinfo/Asia/Shanghai /opt/zoneinfo/PRC && \
    apk del --no-network .build-deps && \
    rm -rf /var/cache/apk/* /tmp/*

# ==================== Final Stage ====================
FROM alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION
ARG BUILD_DATE
ARG ENVSUBST_VERSION
ARG APK_MIRROR

ENV ALPINE_VERSION=${ALPINE_VERSION:-3.20} \
    BUILD_DATE=${BUILD_DATE:-2026-01-01T00:00:00Z} \
    ENVSUBST_VERSION=${ENVSUBST_VERSION:-2.2.0} \
    TZ=Asia/Shanghai \
    LANG=C.UTF-8 \
    LANGUAGE=C.UTF-8 \
    LC_ALL=C.UTF-8

LABEL maintainer="tekintian <tekintian@gmail.com>" \
      name="alpine" \
      version="${ALPINE_VERSION}-tse" \
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.url="https://ai.tekin.cn/" \
      org.opencontainers.image.documentation="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="alpine:${ALPINE_VERSION}-tse (Alpine ${ALPINE_VERSION} with Tini & Su-exec)" \
      org.opencontainers.image.description="Alpine ${ALPINE_VERSION} 基础镜像，集成 tini（PID 1 管理器）、su-exec（权限切换）、envsubst 和 PRC 时区。专为容器化应用设计的轻量级、安全基础镜像，支持正确的信号处理和用户权限管理。构建时间 ${BUILD_DATE}。" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${ALPINE_VERSION}-tse" \
      org.opencontainers.image.vendor="tekintian" \
      org.opencontainers.image.base.name="alpine:${ALPINE_VERSION}" \
      org.opencontainers.image.keywords="alpine,tini,su-exec,base-image,PRC,envsubst,tzdata,pid1,信号处理,轻量级,安全,Docker,多架构"

COPY --from=builder "/usr/local/bin/envsubst" "/usr/local/bin/envsubst"
COPY --from=builder "/usr/local/bin/download" "/usr/local/bin/download"
COPY --from=builder "/opt/zoneinfo" "/usr/share/zoneinfo"

RUN set -eux; \
    if [ -n "${APK_MIRROR}" ]; then \
        sed -r -i "s|([a-zA-Z0-9\-]+)\.([^\/]+)\.([a-z]{2,})|${APK_MIRROR}|g" /etc/apk/repositories; \
    fi; \
    # 安装 tini 和 su-exec
	apk add --no-cache \
	    tini \
	    su-exec \
	    libintl \
        curl && \
	\
    # 如果文件不存在,创建软链接 兼容路径
    if [ ! -e /usr/bin/envsubst ]; then \
        ln -sf /usr/local/bin/envsubst /usr/bin/envsubst; \
    fi; \
    rm -f /etc/localtime && \
    ln -sf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime && \
    echo "Asia/Shanghai" > /etc/timezone && \
    rm -rf /var/cache/apk/* /tmp/*

# 默认使用 tini 作为入口点
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["/bin/sh"]