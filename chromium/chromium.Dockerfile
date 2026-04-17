FROM alpine:latest

ARG BUILD_DATE
ARG VCS_REF

LABEL org.opencontainers.image.created=$BUILD_DATE \
    org.opencontainers.image.description="Chrome running in headless mode in a tiny Alpine image" \
    org.opencontainers.image.title="alpine-chrome" \
    org.opencontainers.image.documentation="https://github.com/tekintian/alpine-chrome/blob/master/README.md" \
    org.opencontainers.image.source="https://github.com/tekintian/alpine-chrome" \
    org.opencontainers.image.revision=$VCS_REF \
    org.opencontainers.image.vendor="tekintian" \
    org.opencontainers.image.version="latest"

# Installs latest Chromium package.
RUN set -ex; \
    sed -i -e 's/dl-cdn.alpinelinux.org/mirrors.tuna.tsinghua.edu.cn/' /etc/apk/repositories; \
    apk update ; \
    # persistent / runtime deps
    apk add --no-cache \
    libstdc++ \
    chromium \
    harfbuzz \
    nss \
    freetype \
    ttf-freefont \
    font-noto-emoji \
    ;\
    \
    mkdir -p /etc/fonts;\
    cd /etc/fonts; \
    { \
    echo '<?xml version="1.0"?>'; \
    echo '<!DOCTYPE fontconfig SYSTEM "fonts.dtd">'; \
    echo '<fontconfig>'; \
    echo ' <alias>'; \
    echo '   <family>sans-serif</family>'; \
    echo '   <prefer>'; \
    echo '     <family>Main sans-serif font name goes here</family>'; \
    echo '     <family>Noto Color Emoji</family>'; \
    echo '     <family>Noto Emoji</family>'; \
    echo '   </prefer>'; \
    echo ' </alias>'; \
    echo ''; \
    echo ' <alias>'; \
    echo '   <family>serif</family>'; \
    echo '   <prefer>'; \
    echo '     <family>Main serif font name goes here</family>'; \
    echo '     <family>Noto Color Emoji</family>'; \
    echo '     <family>Noto Emoji</family>'; \
    echo '   </prefer>'; \
    echo ' </alias>'; \
    echo ''; \
    echo ' <alias>'; \
    echo '  <family>monospace</family>'; \
    echo '  <prefer>'; \
    echo '    <family>Main monospace font name goes here</family>'; \
    echo '    <family>Noto Color Emoji</family>'; \
    echo '    <family>Noto Emoji</family>'; \
    echo '   </prefer>'; \
    echo ' </alias>'; \
    echo '</fontconfig>'; \
    echo ''; \
    } | tee local.conf; \
    rm -rf /var/cache/* ; \
    mkdir /var/cache/apk

# Add Chrome as a user
RUN mkdir -p /usr/src/app \
    && adduser -D chrome \
    && chown -R chrome:chrome /usr/src/app
# Run Chrome as non-privileged
USER chrome
WORKDIR /usr/src/app

ENV CHROME_BIN=/usr/bin/chromium-browser \
    CHROME_PATH=/usr/lib/chromium/

# Autorun chrome headless
ENTRYPOINT ["chromium-browser", "--headless", "--disable-software-rasterizer", "--disable-dev-shm-usage"]
