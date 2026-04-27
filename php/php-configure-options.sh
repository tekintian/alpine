#!/bin/sh
# PHP Configure Options Manager
# Manages version-specific configure options for different PHP versions
# Usage: source php-configure-options.sh && get_php_configure_options "8.2.30"

# ==================== Version Detection ====================

# Get PHP major version
get_php_major_version() {
    echo "$1" | cut -d. -f1
}

# Get PHP minor version
get_php_minor_version() {
    echo "$1" | cut -d. -f2
}

# Check if version is PHP 7.x
is_php7() {
    local major
    major=$(get_php_major_version "$1")
    [ "$major" = "7" ]
}

# Check if version is PHP 8.x
is_php8() {
    local major
    major=$(get_php_major_version "$1")
    [ "$major" = "8" ]
}

# ==================== Configure Options ====================

# Get common options for PHP core compilation
# Based on official docker-library/php + project-specific extensions
get_common_options() {
    # Official core parameters (from php-master)
    echo "--enable-option-checking=fatal \
--with-mhash \
--with-pic \
--enable-mbstring \
--enable-mysqlnd \
--with-password-argon2 \
--with-sodium=shared \
--with-pdo-sqlite=/usr \
--with-sqlite3=/usr \
--with-curl \
--with-iconv=/usr \
--with-openssl \
--with-readline \
--with-zlib \
--disable-phpdbg \
--with-pear \
--disable-cgi \
--enable-fpm \
--with-fpm-user=www-data \
--with-fpm-group=www-data \
\
--enable-bcmath --enable-calendar --enable-ctype --enable-dom --enable-exif \
--enable-fileinfo --enable-filter --enable-intl --enable-pcntl --enable-phar \
--enable-session --enable-simplexml --enable-soap --enable-sockets --enable-tokenizer \
--enable-xml --enable-xmlreader --enable-xmlwriter \
--with-mysqli=mysqlnd --with-pdo-mysql=mysqlnd \
--with-pdo-pgsql=shared --with-pgsql=shared \
--with-libxml --with-zip \
--with-bz2"
}

# Get PHP 7.x specific options
get_php7_options() {
    # PHP 7.x: hash/json built-in, old-style GD parameters
    echo "--enable-hash --enable-json \
--enable-gd --with-freetype-dir --with-png-dir --with-jpeg-dir"
}

# Get PHP 8.0-8.1 specific options
get_php80_81_options() {
    # PHP 8.0-8.1: FFI support, new-style GD parameters
    echo "--with-ffi \
--enable-gd --with-freetype --with-jpeg --with-webp --with-xpm"
}

# Get PHP 8.2+ specific options
get_php82_options() {
    # PHP 8.2+: FFI support, external GD library
    echo "--with-ffi \
--enable-gd --with-freetype --with-jpeg --with-webp --with-xpm --with-external-gd"
}

# Get PHP 8.3+ specific options
get_php83_options() {
    # PHP 8.3+: same as 8.2
    get_php82_options
}

# Get PHP 8.4+ specific options
get_php84_options() {
    # PHP 8.4+: same as 8.3
    get_php82_options
}

# Get PHP 8.5+ specific options
get_php85_options() {
    # PHP 8.5+: same as 8.4
    get_php82_options
}

# ==================== Main Function ====================

# Get all configure options for a specific PHP version
get_php_configure_options() {
    local php_version="$1"
    local major
    local minor
    
    major=$(get_php_major_version "$php_version")
    minor=$(get_php_minor_version "$php_version")
    
    # Start with common options
    get_common_options
    
    # Add version-specific options
    if [ "$major" = "7" ]; then
        # PHP 7.x
        get_php7_options
    elif [ "$major" = "8" ]; then
        if [ "$minor" -le 1 ]; then
            # PHP 8.0-8.1
            get_php80_81_options
        elif [ "$minor" -eq 2 ]; then
            # PHP 8.2
            get_php82_options
        elif [ "$minor" -eq 3 ]; then
            # PHP 8.3
            get_php83_options
        elif [ "$minor" -eq 4 ]; then
            # PHP 8.4
            get_php84_options
        else
            # PHP 8.5+
            get_php85_options
        fi
    fi
}

# ==================== Dependency Management ====================

# Get required build dependencies for a PHP version
get_php_build_deps() {
    local php_version="$1"
    local major
    
    major=$(get_php_major_version "$php_version")
    
    # Common dependencies
    echo "argon2-dev coreutils curl-dev gnu-libiconv-dev libsodium-dev \
libxml2-dev linux-headers oniguruma-dev openssl-dev readline-dev \
sqlite-dev gnupg gd-dev freetype-dev libpng-dev libjpeg-turbo-dev \
libwebp-dev libxpm-dev postgresql-dev postgresql-client heimdal-dev \
cyrus-sasl-dev yaml-dev pcre-dev gettext-dev libtool rabbitmq-c-dev \
libzip-dev librdkafka-dev libffi-dev c-ares-dev nghttp2-dev \
icu-dev bzip2-dev imagemagick-dev zlib-dev"
    
    # Version-specific dependencies
    if [ "$major" = "7" ]; then
        echo "libmcrypt-dev"
    fi
    # PHP 8.x doesn't need libmcrypt-dev (installed via PECL if needed)
}

# Get runtime dependencies for a specific extension
# Returns the minimal runtime packages needed for each extension
get_extension_runtime_deps() {
    local ext_name="$1"
    
    case "$ext_name" in
        # Core extensions (compiled into PHP)
        gd)
            echo "gd freetype libpng libjpeg-turbo libwebp libxpm"
            ;;
        bz2)
            echo "bzip2"
            ;;
        zip)
            echo "libzip"
            ;;
        pdo_pgsql|pgsql)
            echo "libpq"
            ;;
        intl)
            echo "icu-libs"
            ;;
        curl)
            echo "libcurl"
            ;;
        openssl)
            echo "openssl"
            ;;
        readline)
            echo "readline"
            ;;
        iconv)
            echo "gnu-libiconv"
            ;;
        sodium)
            echo "libsodium"
            ;;
        ffi)
            echo "libffi"
            ;;
        
        # PECL extensions
        redis|msgpack|igbinary|protobuf|seaslog|ds|yaconf|json_post)
            # No extra runtime dependencies
            echo ""
            ;;
        mongodb)
            echo "libstdc++ libsasl"
            ;;
        yaml)
            echo "yaml"
            ;;
        amqp)
            echo "rabbitmq-c"
            ;;
        rdkafka)
            echo "librdkafka"
            ;;
        swoole)
            echo "libstdc++ c-ares nghttp2"
            ;;
        openswoole)
            echo "libstdc++ c-ares nghttp2 libcurl"
            ;;
        ort)
            # ONNX Runtime - requires C++ runtime
            echo "libstdc++"
            ;;
        memvector)
            # Memory vector database - pure PHP extension
            echo ""
            ;;
        yar)
            echo "libcurl"
            ;;
        mcrypt)
            echo "libmcrypt"
            ;;
        imagick)
            echo "imagemagick-libs"
            ;;
        *)
            # Unknown extension, no extra deps
            echo ""
            ;;
    esac
}

# Get all runtime dependencies for installed extensions
get_all_runtime_deps() {
    local php_version="$1"
    local php_exts="$2"
    
    # Convert comma-separated to space-separated if needed
    php_exts=$(echo "$php_exts" | tr ',' ' ')
    
    # Start with core system libraries
    local deps="ca-certificates curl tar xz zlib"
    
    # Add dependencies for each extension
    # Core extensions (always installed via configure)
    deps="$deps $(get_extension_runtime_deps gd)"
    deps="$deps $(get_extension_runtime_deps bz2)"
    deps="$deps $(get_extension_runtime_deps zip)"
    deps="$deps $(get_extension_runtime_deps pdo_pgsql)"
    deps="$deps $(get_extension_runtime_deps intl)"
    deps="$deps $(get_extension_runtime_deps curl)"
    deps="$deps $(get_extension_runtime_deps openssl)"
    deps="$deps $(get_extension_runtime_deps iconv)"
    deps="$deps $(get_extension_runtime_deps sodium)"
    deps="$deps $(get_extension_runtime_deps ffi)"
    
    # PECL extensions (check which ones are installed)
    if [ -n "$php_exts" ]; then
        for ext in $php_exts; do
            ext_deps=$(get_extension_runtime_deps "$ext")
            if [ -n "$ext_deps" ]; then
                deps="$deps $ext_deps"
            fi
        done
    fi
    
    # Remove duplicates and empty strings
    echo "$deps" | tr ' ' '\n' | sort -u | tr '\n' ' ' | sed 's/ *$//'
}

# ==================== Extension Management ====================

# Get default extensions for a PHP version
get_default_extensions() {
    local php_version="$1"
    local major
    
    major=$(get_php_major_version "$php_version")
    
    # Common extensions
    echo "redis mongodb yaml msgpack igbinary protobuf seaslog zip ds yaconf imagick"
    
    # Version-specific extensions
    if [ "$major" = "7" ]; then
        echo "amqp rdkafka swoole mcrypt"
    else
        # PHP 8.x
        echo "amqp rdkafka swoole mcrypt"
    fi
}

# Check if an extension is compatible with the PHP version
is_extension_compatible() {
    local ext="$1"
    local php_version="$2"
    local major
    local minor
    
    major=$(get_php_major_version "$php_version")
    minor=$(get_php_minor_version "$php_version")
    
    case "$ext" in
        yar)
            # Yar not compatible with PHP 8.2+
            if [ "$major" = "8" ] && [ "$minor" -ge 2 ]; then
                return 1
            fi
            ;;
        mcrypt)
            # Mcrypt available for all versions via PECL
            return 0
            ;;
        *)
            # Default: compatible
            return 0
            ;;
    esac
    
    return 0
}

# Check if opcache should be enabled by default
should_enable_opcache() {
    local php_version="$1"
    local major minor
    
    major=$(get_php_major_version "$php_version")
    minor=$(get_php_minor_version "$php_version")
    
    # PHP 8.5+ should NOT enable opcache by default
    if [ "$major" = "8" ] && [ "$minor" -ge 5 ]; then
        return 1
    fi
    
    return 0
}

# Check if fastcgi.logging config is needed
needs_fastcgi_logging_config() {
    local php_version="$1"
    local major minor
    
    major=$(get_php_major_version "$php_version")
    minor=$(get_php_minor_version "$php_version")
    
    # PHP 8.4+ needs fastcgi.logging = Off
    if [ "$major" = "8" ] && [ "$minor" -ge 4 ]; then
        return 0
    fi
    
    return 1
}

# ==============================================
# 通用下载函数：自动本地镜像 + 自动 fallback 官方
# 说明：优先使用本地镜像，如果本地镜像不存在则自动 fallback 到官方源
# 使用方法：download "official_url" "output_file"
# ==============================================
download() {
    local official_url="$1"
    local output="$2"
    local local_url=""
    echo "===== 准备下载: $official_url ====="
    if [ -n "${LOCAL_MIRROR}" ]; then
        # 自动把官方域名替换为本地镜像地址
        local_url=$(echo "$official_url" | sed -E "s#^https?://[^/]+#${LOCAL_MIRROR}#g")
        echo "尝试本地镜像: $local_url"
        # 优先下载本地（超时快速失败）
        if curl -f --connect-timeout 3 --max-time 120 -o "$output" "$local_url"; then
            echo "✅ 本地镜像下载成功"
            return 0
        fi
        echo "⚠️  本地镜像下载失败，回退官方源"
    fi
    #  fallback 官方下载
    echo "⬇️  从官方下载: $official_url"
    curl -fsSL -o "$output" "$official_url"
}

# ==================== Usage Example ====================
#
# # In Dockerfile:
# ARG PHP_VERSION="8.2.30"
# 
# RUN set -eux; \
#     . /path/to/php-configure-options.sh; \
#     CONFIGURE_OPTS=$(get_php_configure_options "$PHP_VERSION"); \
#     cd /usr/src/php; \
#     eval "./configure $CONFIGURE_OPTS"; \
#     make -j "$(nproc)" && make install
#
# # For dependencies:
# BUILD_DEPS=$(get_php_build_deps "$PHP_VERSION")
# RUNTIME_DEPS=$(get_php_runtime_deps "$PHP_VERSION")
