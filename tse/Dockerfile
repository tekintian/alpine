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

#本地镜像加速，注意这个一遍仅在builder阶段使用
ARG LOCAL_MIRROR=""
RUN set -eux; \
    if [ -n "${APK_MIRROR:-}" ]; then \
        echo "🔧 检测到 APK_MIRROR，正在替换软件源域名为: ${APK_MIRROR}"; \
        sed -i "s|\(https\?://\)[^/]*|\1${APK_MIRROR}|g" /etc/apk/repositories; \
    fi; \
    apk update; \
    apk add --no-cache curl; \
    # 下载加速函数
    { \
    echo '#!/bin/sh'; \
    echo '# @Author tekintian@gmail.com'; \
    echo '# @web https://ai.tekin.cn'; \
    echo '# '; \
    echo 'set -euo pipefail'; \
    echo ''; \
    echo '# 参数至少给 1 个，最多 2 个'; \
    echo 'if [ $# -lt 1 ] || [ $# -gt 2 ]; then'; \
    echo '    echo "用法: $0 <下载URL> [输出文件路径]"'; \
    echo '    echo "说明: 不指定输出路径时，自动使用 URL 中的文件名"'; \
    echo '    exit 1'; \
    echo 'fi'; \
    echo ''; \
    echo 'official_url="$1"'; \
    echo ''; \
    echo '# ====================== 核心改动 ======================'; \
    echo '# 如果没有提供第二个参数，自动从 URL 提取文件名'; \
    echo 'if [ $# -eq 1 ]; then'; \
    echo '    output=$(basename "$official_url")'; \
    echo '    echo "ℹ️  未指定输出文件，自动使用: $output"'; \
    echo 'else'; \
    echo '    output="$2"'; \
    echo 'fi'; \
    echo '# ======================================================'; \
    echo ''; \
    echo 'echo "===== 准备下载: $official_url ====="'; \
    echo ''; \
    echo '# 优先本地镜像'; \
    echo 'if [ -n "${LOCAL_MIRROR:-}" ]; then'; \
    echo '    local_url=$(echo "$official_url" | sed -E "s#^https?://[^/]+#${LOCAL_MIRROR}#g")'; \
    echo '    echo "尝试本地镜像: $local_url"'; \
    echo ''; \
    echo '    if curl -f --connect-timeout 3 --max-time 120 -o "$output" "$local_url"; then'; \
    echo '        echo "✅ 本地镜像下载成功"'; \
    echo '        exit 0'; \
    echo '    else'; \
    echo '        echo "⚠️  本地镜像下载失败，回退官方源"'; \
    echo '        rm -f "$output"'; \
    echo '    fi'; \
    echo 'fi'; \
    echo ''; \
    echo '# 官方下载'; \
    echo 'echo "⬇️  从官方下载: $official_url"'; \
    echo 'curl -fsSL --connect-timeout 5 --max-time 300 -o "$output" "$official_url"'; \
    echo ''; \
    echo 'echo "✅ 下载完成: $output"'; \
    } | tee /usr/local/bin/download; \
    chmod +x /usr/local/bin/download; \
    \
    # 清理缓存
    rm -rf /var/cache/apk/* /tmp/*

RUN set -ex; \
    if [ "${APK_MIRROR:-}" != "dl-cdn.alpinelinux.org" ]; then \
        sed -i "s|\(https\?://\)[^/]*|\1${APK_MIRROR}|g" /etc/apk/repositories; \
    fi && \
    apk update && \
    apk add --no-cache --virtual .build-deps \
        ca-certificates \
        g++ gcc libc-dev make \
        curl  && \
    cd /tmp && \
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
COPY --from=builder "/opt/zoneinfo" "/usr/share/zoneinfo"

RUN set -eux; \
    if [ -n "${APK_MIRROR}" ]; then \
        sed -r -i "s|([a-zA-Z0-9\-]+)\.([^\/]+)\.([a-z]{2,})|${APK_MIRROR}|g" /etc/apk/repositories; \
    fi; \
    # 安装 tini 和 su-exec
	apk add --no-cache \
	    tini \
	    su-exec \
	    libintl && \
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