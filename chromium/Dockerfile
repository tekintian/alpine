# Alpine Chromium
# 轻量级 Chromium 浏览器镜像，支持无头模式（headless）和 Puppeteer
# @author tekintian <tekintian@gmail.com>

ARG ALPINE_VERSION="3.20"
ARG BUILD_DATE="2026-01-01T00:00:00Z"

FROM alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION
ARG BUILD_DATE

ENV ALPINE_VERSION=${ALPINE_VERSION} \
    BUILD_DATE=${BUILD_DATE} \
    TZ=Asia/Shanghai \
    LANG=C.UTF-8 \
    LANGUAGE=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    CHROME_BIN=/usr/bin/chromium-browser \
    CHROME_PATH=/usr/lib/chromium/ \
    PUPPETEER_SKIP_CHROMIUM_DOWNLOAD=true \
    PUPPETEER_EXECUTABLE_PATH=/usr/bin/chromium-browser

LABEL maintainer="tekintian <tekintian@gmail.com>" \
      name="alpine" \
      version="${ALPINE_VERSION}-chromium" \
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.url="https://ai.tekin.cn/" \
      org.opencontainers.image.documentation="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="alpine:${ALPINE_VERSION}-chromium (Alpine ${ALPINE_VERSION} with Chromium)" \
      org.opencontainers.image.description="Alpine ${ALPINE_VERSION} 基础镜像，集成 Chromium 浏览器（无头模式），支持 Puppeteer、网页截图、PDF 生成、自动化测试等场景。专为容器化应用设计的轻量级、安全浏览器环境。构建时间 ${BUILD_DATE}。" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${ALPINE_VERSION}-chromium" \
      org.opencontainers.image.vendor="tekintian" \
      org.opencontainers.image.base.name="alpine:${ALPINE_VERSION}" \
      org.opencontainers.image.keywords="alpine,chromium,headless,puppeteer,browser,screenshot,pdf,automation,轻量级,安全,Docker,多架构"

RUN set -eux; \
	# 安装 Chromium 及依赖
	apk add --no-cache \
	    chromium \
	    harfbuzz \
	    nss \
	    freetype \
	    ttf-freefont \
	    font-noto-emoji \
	    libstdc++ \
	    bash && \
	\
	# 配置字体（支持 Emoji）
	mkdir -p /etc/fonts && \
	{ \
	echo '<?xml version="1.0"?>'; \
	echo '<!DOCTYPE fontconfig SYSTEM "fonts.dtd">'; \
	echo '<fontconfig>'; \
	echo ' <alias>'; \
	echo '   <family>sans-serif</family>'; \
	echo '   <prefer>'; \
	echo '     <family>Noto Color Emoji</family>'; \
	echo '     <family>Noto Emoji</family>'; \
	echo '   </prefer>'; \
	echo ' </alias>'; \
	echo ''; \
	echo ' <alias>'; \
	echo '   <family>serif</family>'; \
	echo '   <prefer>'; \
	echo '     <family>Noto Color Emoji</family>'; \
	echo '     <family>Noto Emoji</family>'; \
	echo '   </prefer>'; \
	echo ' </alias>'; \
	echo ''; \
	echo ' <alias>'; \
	echo '  <family>monospace</family>'; \
	echo '  <prefer>'; \
	echo '    <family>Noto Color Emoji</family>'; \
	echo '    <family>Noto Emoji</family>'; \
	echo '   </prefer>'; \
	echo ' </alias>'; \
	echo '</fontconfig>'; \
	} > /etc/fonts/local.conf && \
	# 设置时区
	mkdir -p /usr/share/zoneinfo/Asia && \
	rm -f /etc/localtime && \
	ln -sf /usr/share/zoneinfo/PRC /etc/localtime && \
	ln -sf /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai && \
	echo "Asia/Shanghai" > /etc/timezone && \
	\
	# 清理
	rm -rf /var/cache/apk/*

# 创建非 root 用户
RUN addgroup -S chrome && \
    adduser -S chrome -G chrome && \
    mkdir -p /usr/src/app && \
    chown -R chrome:chrome /usr/src/app

# 切换到非特权用户
USER chrome
WORKDIR /usr/src/app

# 健康检查
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD chromium-browser --headless --disable-gpu --dump-dom about:blank > /dev/null 2>&1 || exit 1

# 默认以无头模式运行
ENTRYPOINT ["chromium-browser", "--headless", "--disable-gpu", "--disable-software-rasterizer", "--disable-dev-shm-usage"]
CMD ["about:blank"]
