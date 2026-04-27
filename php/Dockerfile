# syntax=docker/dockerfile:1
#
# Alpine PHP - Multi-stage Build with Modular Extensions
# Supports PHP 7.x and 8.x with Alpine Linux
#
# Base Image: ghcr.io/tekintian/alpine:{VERSION}-tse
#   - Includes: envsubst, timezone (Asia/Shanghai), tini, su-exec
#   - Source: https://github.com/tekintian/alpine
#
# Usage:
#   ./build.sh -v 8.2.30 -a 3.23 -e "redis,mongodb,swoole"
#

ARG ALPINE_VERSION=3.23
# 使用项目定制的 Alpine 基础镜像（包含 envsubst、时区优化、tini、su-exec）
# 基础镜像特性：
#   - envsubst: 环境变量替换工具
#   - 时区优化: Asia/Shanghai (PRC)
#   - tini: PID 1 管理器，正确处理信号
#   - su-exec: 用户权限切换
FROM ghcr.io/tekintian/alpine:${ALPINE_VERSION}-tse AS base

# ==================== OCI 元数据标签 ====================
ARG PHP_VERSION 
ARG BUILD_DATE
ARG LOCAL_MIRROR=""

LABEL maintainer="TekinTian <tekintian@gmail.com>" \
      name="alpine-php" \
      version="${PHP_VERSION}" \
      org.opencontainers.image.authors="TekinTian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine-php" \
      org.opencontainers.image.url="https://ai.tekin.cn/" \
      org.opencontainers.image.documentation="https://github.com/tekintian/alpine/tree/main/php" \
      org.opencontainers.image.title="alpine-php:${PHP_VERSION} (PHP ${PHP_VERSION} FPM with Alpine ${ALPINE_VERSION})" \
      org.opencontainers.image.description="PHP ${PHP_VERSION} FPM 运行环境，基于 Alpine ${ALPINE_VERSION}，集成常用扩展（Redis, MongoDB, Swoole等），支持模块化扩展选择。轻量级、安全、高性能的 PHP 容器镜像，适用于 Laravel, WordPress, API 服务等应用场景。构建时间 ${BUILD_DATE}。" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${PHP_VERSION}" \
      org.opencontainers.image.vendor="tekintian" \
      org.opencontainers.image.base.name="ghcr.io/tekintian/alpine:${ALPINE_VERSION}-tse" \
      org.opencontainers.image.keywords="php,fpm,alpine,redis,mongodb,swoole,laravel,wordpress,api,web,轻量级,安全,Docker,多架构"

# 设置基础环境变量
ENV PHP_INI_DIR=/usr/local/etc/php \
    PHP_WORK_DIR=/var/www/html \
    PHP_LOG_DIR=/var/log/php \
    AUTO_FPMCONF=Y \
    PHP_SCENE=IO \
    FPMCONF_PM=dynamic \
    FPMCONF_PM__MAX_CHILDREN=16 \
    FPMCONF_PM__START_SERVERS=4 \
    FPMCONF_PM__MIN_SPARE_SERVERS=2 \
    FPMCONF_PM__MAX_SPARE_SERVERS=6

# 创建 www-data 用户和必要目录（如果不存在）
RUN set -eux; \
    if ! getent group www-data > /dev/null 2>&1; then \
        addgroup -g 82 -S www-data; \
    fi; \
    if ! getent passwd www-data > /dev/null 2>&1; then \
        adduser -u 82 -D -S -G www-data www-data; \
    fi; \
    for path in \
        $PHP_INI_DIR/conf.d \
        ${PHP_WORK_DIR} \
        ${PHP_LOG_DIR} \
        /var/www \
        /opt \
    ; do \
        mkdir -p ${path}; \
        chown -R www-data:www-data ${path}; \
        case ${path} in *log*) chmod 0777 ${path};; *) chmod 0755 ${path};; esac; \
    done

# ==================== 编译阶段 ====================
FROM base AS builder

ARG PHP_VERSION="8.2.30" \
    LOCAL_MIRROR \
    APK_MIRROR="dl-cdn.alpinelinux.org" \
    GITHUB_MIRROR \
    TAR_SHA256

# Set PHP_CFLAGS for GD extension compilation (freetype2 header path)
ENV PHP_CFLAGS="-fstack-protector-strong -fpic -fpie -O2 -D_LARGEFILE_SOURCE -D_FILE_OFFSET_BITS=64 -I/usr/include/freetype2"
ENV PHP_CPPFLAGS="$PHP_CFLAGS"
ENV PHP_LDFLAGS="-Wl,-O1 -pie"

# 复制 PHP 管理脚本和配置管理器（builder 阶段需要这些脚本）
COPY php-fpm-bin/docker-php-source \
     php-fpm-bin/docker-php-ext-enable \
     php-fpm-bin/docker-php-ext-disable \
     php-fpm-bin/docker-php-ext-install \
     php-fpm-bin/docker-php-ext-configure \
     php-configure-options.sh \
     /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-php-* /usr/local/bin/php-configure-options.sh

ENV PHPIZE_DEPS="autoconf dpkg-dev dpkg file g++ gcc libc-dev make pkgconf re2c" \
    PHP_CFLAGS="-fstack-protector-strong -fpic -fpie -O2 -D_LARGEFILE_SOURCE -D_FILE_OFFSET_BITS=64" \
    PHP_LDFLAGS="-Wl,-O1 -pie"

# PHP_CPPFLAGS 需要引用 PHP_CFLAGS，必须单独定义
ENV PHP_CPPFLAGS="$PHP_CFLAGS"

# 配置镜像源并安装编译时依赖（使用配置管理器自动获取）
RUN set -eux; \
    . /usr/local/bin/php-configure-options.sh; \
    if [ -n "${APK_MIRROR}" ]; then \
        sed -r -i "s|([a-zA-Z0-9\-]+)\.([^\/]+)\.([a-z]{2,})|${APK_MIRROR}|g" /etc/apk/repositories; \
    fi; \
    apk update; \
    # Install curl tool for downloading PHP source
    apk add --no-cache curl; \
    # 安装编译时依赖（由配置管理器提供）
    BUILD_DEPS=$(get_php_build_deps "$PHP_VERSION"); \
    apk add --no-cache --virtual .build-deps $PHPIZE_DEPS $BUILD_DEPS;

# 下载并编译 PHP（使用配置管理器自动获取配置选项）
RUN set -eux; \
    . /usr/local/bin/php-configure-options.sh; \
    mkdir -p /usr/src; \
    cd /usr/src; \
    # Use download function for local mirror support with fallback
    download "https://www.php.net/distributions/php-${PHP_VERSION}.tar.xz" php.tar.xz; \
    \
    if [ -n "$TAR_SHA256" ]; then \
        echo "$TAR_SHA256 *php.tar.xz" | sha256sum -c -; \
    fi; \
    \
    # 解压 PHP 源码
    tar -xf php.tar.xz; \
    mv php-* php; \
    \
    docker-php-source extract; \
    cd /usr/src/php; \
    gnuArch="$(apk --print-arch)-alpine-linux-musl"; \
    export CFLAGS="$PHP_CFLAGS" CPPFLAGS="$PHP_CPPFLAGS" LDFLAGS="$PHP_LDFLAGS"; \
    \
    # 使用配置管理器获取适合当前版本的 configure 选项
    CONFIGURE_OPTS=$(get_php_configure_options "$PHP_VERSION"); \
    ./configure --build="$gnuArch" --sysconfdir="${PHP_INI_DIR%/php}" --with-config-file-path="$PHP_INI_DIR" --with-config-file-scan-dir="$PHP_INI_DIR/conf.d" $CONFIGURE_OPTS; \
    make -j "$(nproc)" || make -j1; \
    find -type f -name '*.a' -delete; \
    make install; \
    find /usr/local -type f -perm '/0111' \
        -exec sh -euxc 'strip --strip-all "$@" || :' -- '{}' +; \
    make clean; \
    cp -v php.ini-* "$PHP_INI_DIR/"; \
    cd /; \
    # Keep PHP source for docker-php-ext-install (do NOT delete)
    # docker-php-source delete; \
    \
    # Scan for runtime dependencies and install them
    runDeps="$( \
        scanelf --needed --nobanner --format '%n#p' --recursive /usr/local \
            | tr ',' '\n' \
            | sort -u \
            | awk 'system("[ -e /usr/local/lib/" $1 " ]") == 0 { next } { print "so:" $1 }' \
    )"; \
    apk add --no-cache $runDeps; \
    \
    apk del --no-network .build-deps; \
    \
    # Update PECL channels
    pecl update-channels; \
    rm -rf /tmp/pear ~/.pearrc; \
    \
    # Smoke test
    php --version

# Install additional extensions (both docker-php-ext-install and PECL)
# Note: Most extensions are already compiled into PHP via configure options
# Only install extensions that were not included in the main build
ARG PHP_EXTS=""

RUN set -eux; \
    . /usr/local/bin/php-configure-options.sh; \
    \
    # If no extensions specified, use default list from config manager
    if [ -z "${PHP_EXTS}" ]; then \
        PHP_EXTS=$(get_default_extensions "$PHP_VERSION"); \
        echo "PHP_EXTS was empty, using defaults: $PHP_EXTS"; \
    else \
        echo "PHP_EXTS from build arg: $PHP_EXTS"; \
    fi; \
    echo "Installing extensions: $PHP_EXTS"; \
    \
    # Install build dependencies for all extensions
    EXT_DEPS=$(get_php_build_deps "$PHP_VERSION"); \
    apk add --no-cache --virtual .build-deps $PHPIZE_DEPS $EXT_DEPS; \
    \
    # === Step 1: Enable shared extensions (already compiled in main build) ===
    # These extensions were compiled with --with-xxx=shared in configure
    # No need to recompile, just enable them
    docker-php-ext-enable pgsql pdo_pgsql; \
    \
    # === Step 2: Enable Zend extensions ===
    # Enable opcache and sodium based on PHP version
    # PHP 8.5+: opcache not enabled by default (RFC withdrawn)
    # PHP < 8.5: enable both opcache and sodium
    if should_enable_opcache "$PHP_VERSION"; then \
       docker-php-ext-enable opcache; \
    fi; \
    docker-php-ext-enable sodium; \
    \
    # === Step 3: Collect runtime dependencies ===
    RUNTIME_DEPS=$(get_all_runtime_deps "$PHP_VERSION" "$PHP_EXTS"); \
    apk add --no-cache $RUNTIME_DEPS; \
    \
    # === Step 4: Install PECL extensions ===
    # Core PECL extensions (always install these)
    echo "Installing redis..."; \
    pecl install redis && docker-php-ext-enable redis; \
    echo "Installing mongodb..."; \
    pecl install mongodb && docker-php-ext-enable mongodb; \
    echo "Installing yaml..."; \
    pecl install yaml && docker-php-ext-enable yaml; \
    echo "Installing msgpack..."; \
    pecl install msgpack && docker-php-ext-enable msgpack; \
    echo "Installing igbinary..."; \
    pecl install igbinary && docker-php-ext-enable igbinary; \
    \
    # Conditional PECL extensions
    if echo "${PHP_EXTS}" | grep -qw "amqp"; then \
        echo "Installing amqp..."; \
        pecl install amqp && docker-php-ext-enable amqp; \
    fi; \
    if echo "${PHP_EXTS}" | grep -qw "rdkafka"; then \
        echo "Installing rdkafka..."; \
        pecl install rdkafka && docker-php-ext-enable rdkafka; \
    fi; \
    if echo "${PHP_EXTS}" | grep -qw "swoole"; then \
        echo "Installing swoole..."; \
        SWOOLE_VER=$(echo "${PHP_VERSION}" | grep -q "^7\." && echo "4.8.13" || echo "5.0.2"); \
        pecl install swoole-${SWOOLE_VER} && docker-php-ext-enable swoole; \
    fi; \
    if echo "${PHP_EXTS}" | grep -qw "openswoole"; then \
        echo "Installing openswoole..."; \
        # OpenSwoole is a fork of Swoole with better PHP 8.x support
        OPENSWOOLE_VER=$(echo "${PHP_VERSION}" | grep -q "^7\." && echo "22.0.0" || echo "22.1.2"); \
        pecl install openswoole-${OPENSWOOLE_VER} && docker-php-ext-enable openswoole; \
    fi; \
    if echo "${PHP_EXTS}" | grep -qw "protobuf"; then \
        echo "Installing protobuf..."; \
        pecl install protobuf && docker-php-ext-enable protobuf; \
    fi; \
    if echo "${PHP_EXTS}" | grep -qw "seaslog"; then \
        echo "Installing seaslog..."; \
        pecl install seaslog && docker-php-ext-enable seaslog; \
    fi; \
    if echo "${PHP_EXTS}" | grep -qw "ds"; then \
        echo "Installing ds..."; \
        pecl install ds && docker-php-ext-enable ds; \
    fi; \
    if echo "${PHP_EXTS}" | grep -qw "yaconf"; then \
        echo "Installing yaconf..."; \
        pecl install yaconf && docker-php-ext-enable yaconf; \
    fi; \
    if echo "${PHP_EXTS}" | grep -qw "json_post"; then \
        echo "Installing json_post..."; \
        pecl install json_post && docker-php-ext-enable json_post; \
    fi; \
    if echo "${PHP_EXTS}" | grep -qw "yar"; then \
        if is_extension_compatible "yar" "$PHP_VERSION"; then \
            echo "Installing yar..."; \
            pecl install yar && docker-php-ext-enable yar; \
        fi; \
    fi; \
    if echo "${PHP_EXTS}" | grep -qw "mcrypt"; then \
        # Mcrypt extension (PHP 7.2+ needs PECL installation)
        echo "Installing mcrypt..."; \
        pecl install mcrypt && docker-php-ext-enable mcrypt; \
    fi; \
    if echo "${PHP_EXTS}" | grep -qw "imagick"; then \
        # ImageMagick extension (requires imagemagick-dev system library)
        echo "Installing imagick..."; \
        pecl install imagick && docker-php-ext-enable imagick; \
    fi; \
    if echo "${PHP_EXTS}" | grep -qw "ort"; then \
        # PHP-ORT: ONNX Runtime PHP extension from GitHub
        # Repository: https://github.com/tekintian/php-ort
        echo "Installing ort (PHP-ORT from GitHub)..."; \
        apk add --no-cache --virtual .build-deps-ort git cmake build-base unzip curl; \
        cd /tmp; \
        download "https://github.com/tekintian/php-ort/archive/refs/heads/main.zip" php-ort-main.zip; \
        unzip -q php-ort-main.zip; \
        cd /tmp/php-ort-main; \
        phpize; \
        ./configure --enable-ort; \
        make -j$(nproc); \
        make install; \
        docker-php-ext-enable ort; \
        cd /; \
        rm -rf /tmp/php-ort-main /tmp/php-ort-main.zip; \
        apk del .build-deps-ort; \
        echo "✅ ort installed successfully"; \
    fi; \
    if echo "${PHP_EXTS}" | grep -qw "memvector"; then \
        # PHP-MemVector: Memory Vector Database extension from GitHub
        # Repository: https://github.com/tekintian/php-memvector
        echo "Installing memvector (PHP-MemVector from GitHub)..."; \
        apk add --no-cache --virtual .build-deps-memvector unzip curl; \
        cd /tmp; \
        download "https://github.com/tekintian/php-memvector/archive/refs/heads/main.zip" php-memvector-main.zip; \
        unzip -q php-memvector-main.zip; \
        cd /tmp/php-memvector-main; \
        phpize; \
        ./configure; \
        make -j$(nproc); \
        make install; \
        docker-php-ext-enable memvector; \
        cd /; \
        rm -rf /tmp/php-memvector-main /tmp/php-memvector-main.zip; \
        apk del .build-deps-memvector; \
        echo "✅ memvector installed successfully"; \
    fi; \
    \
    # === Step 5: Final cleanup (all build deps at the end) ===
    apk del --no-network .build-deps; \
    rm -rf /tmp/pear ~/.pearrc



# ==================== 运行时阶段 ====================
FROM base AS runtime

ARG PHP_VERSION \
    BUILD_DATE \
    ALPINE_VERSION

# 继承 base 阶段的 OCI 标签，并添加构建信息
LABEL org.opencontainers.image.created="${BUILD_DATE}" \
      org.opencontainers.image.revision="latest" \
      build.date="${BUILD_DATE}"

# 从 builder 复制 PHP 和扩展
COPY --from=builder /usr/local /usr/local
COPY --from=builder /usr/lib /usr/lib

# 复制工具脚本
# Use v2 entrypoint with envsubst conditional variable support
COPY php-fpm-bin/docker-php-entrypoint /usr/local/bin/docker-php-entrypoint
COPY php-fpm-bin/docker-php-ext-* /usr/local/bin/
COPY php-fpm-bin/docker-php-source /usr/local/bin/

# 复制配置模板（使用 envsubst v2.2.0 进行条件变量替换）
COPY templates/*.template /usr/local/etc/templates/

# 生成 PHP-FPM 配置
RUN set -eux; \
    # 确保执行权限（防止本地文件权限丢失）
    chmod +x /usr/local/bin/docker-php-*; \
    chmod +x /usr/local/bin/*.sh; \
    \
    cd /usr/local/etc; \
    if [ -d php-fpm.d ]; then \
        sed 's!=NONE/!=!g' php-fpm.conf.default | tee php-fpm.conf > /dev/null; \
        cp php-fpm.d/www.conf.default php-fpm.d/www.conf; \
    else \
        mkdir php-fpm.d; \
        cp php-fpm.conf.default php-fpm.d/www.conf; \
        { echo '[global]'; echo 'include=etc/php-fpm.d/*.conf'; } | tee php-fpm.conf; \
    fi; \
    { \
        echo '[global]'; \
        echo 'error_log = /proc/self/fd/2'; \
        echo '; https://github.com/docker-library/php/pull/725#issuecomment-443540114'; \
        echo 'log_limit = 8192'; \
        echo; \
        echo '[www]'; \
        echo '; if we send this to /proc/self/fd/1, it never appears'; \
        echo 'access.log = /proc/self/fd/2'; \
        echo; \
        echo 'clear_env = no'; \
        echo; \
        echo '; Ensure worker stdout and stderr are sent to the main error log.'; \
        echo 'catch_workers_output = yes'; \
        echo 'decorate_workers_output = no'; \
    } | tee php-fpm.d/docker.conf; \
    { \
        echo '[global]'; \
        echo 'daemonize = no'; \
        echo; \
        echo '; the [www] ini section below is for backwards compatibility and will be removed in 8.6+'; \
        echo '[www]'; \
        echo 'listen = 9000'; \
    } | tee php-fpm.d/zz-docker.conf; \
    # Fix permissions for php-fpm.d directory
    chmod -R 755 php-fpm.d; \
    # Add fastcgi.logging config for PHP 8.4+ (https://github.com/docker-library/php/issues/878)
    . /usr/local/bin/php-configure-options.sh; \
    if needs_fastcgi_logging_config "$PHP_VERSION"; then \
        { \
            echo '; https://github.com/docker-library/php/issues/878#issuecomment-938595965'; \
            echo 'fastcgi.logging = Off'; \
        } > "$PHP_INI_DIR/conf.d/docker-fpm.ini"; \
    fi

# 生成 php.ini 配置
RUN set -eux; \
    cp /usr/local/etc/php/php.ini-development /usr/local/etc/php/php.ini; \
    sed -i \
        -e "s#upload_max_filesize = 2M#upload_max_filesize = 200M#g" \
        -e "s#error_reporting = E_ALL#error_reporting = E_ALL \& ~E_NOTICE#g" \
        -e "s#;date.timezone =#date.timezone = Asia/Shanghai#g" \
        -e "s#post_max_size = .*#post_max_size = 200M#g" \
        -e "s#max_execution_time = .*#max_execution_time = 1200#g" \
        -e "s#max_input_time = .*#max_input_time = 120#g" \
        /usr/local/etc/php/php.ini; \
    \
    # Setup Yaconf directory (PECL already creates the ini file)
    if [ -f /usr/local/lib/php/extensions/*/yaconf.so ]; then \
        YACONF_DIR="/opt/yaconf"; \
        mkdir -p ${YACONF_DIR}; \
        chown -R www-data:www-data ${YACONF_DIR}; \
        # Update yaconf.directory in the PECL-generated config
        sed -i "s#yaconf.directory=.*#yaconf.directory=${YACONF_DIR}#" ${PHP_INI_DIR}/conf.d/yaconf.ini; \
    fi; \
    # 设置权限和健康检查
    chown -R www-data:www-data ${PHP_WORK_DIR} ${PHP_LOG_DIR} /opt; \
    # Allow www-data to modify php-fpm config at runtime
    chown -R www-data:www-data /usr/local/etc/; \
    chmod -R 777 /usr/local/etc/

HEALTHCHECK --interval=60s --timeout=3s --start-period=5s --retries=3 \
    CMD php-fpm -t || exit 1

STOPSIGNAL SIGQUIT

WORKDIR ${PHP_WORK_DIR}
EXPOSE 9000

USER www-data

ENTRYPOINT ["tini", "--", "/usr/local/bin/docker-php-entrypoint"]
CMD ["php-fpm"]
