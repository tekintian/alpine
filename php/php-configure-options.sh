#!/bin/sh
# PHP Configure Options Manager
# Manages version-specific configure options for different PHP versions
# Usage: source php-configure-options.sh && get_php_configure_options "8.2.15"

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

# Get common options (all versions)
get_common_options() {
    echo "--enable-bcmath --enable-calendar --enable-ctype --enable-dom --enable-exif \
--enable-fileinfo --enable-filter --enable-ftp --enable-intl --enable-mbstring \
--enable-mysqlnd --enable-opcache --enable-pcntl --enable-phar --enable-session \
--enable-simplexml --enable-soap --enable-sockets --enable-tokenizer --enable-xml \
--enable-xmlreader --enable-xmlwriter --with-mysqli=mysqlnd --with-pdo-mysql=mysqlnd \
--with-pdo-pgsql=shared --with-pdo-sqlite=/usr --with-pgsql=shared --with-sqlite3=/usr \
--with-mhash --with-openssl --with-password-argon2 --with-sodium=shared --enable-gd \
--with-freetype --with-jpeg --with-webp --with-xpm --with-bz2 --with-curl --with-gettext \
--with-iconv=/usr --with-libxml --with-readline --with-zip --with-zlib --enable-fpm \
--with-fpm-user=www-data --with-fpm-group=www-data --with-pic --with-pear \
--disable-cgi --disable-phpdbg --enable-option-checking=fatal"
}

# Get PHP 7.x specific options
get_php7_options() {
    echo "--enable-hash --enable-json --with-mcrypt --enable-ffi"
}

# Get PHP 8.0-8.1 specific options
get_php80_81_options() {
    echo "--with-ffi"
}

# Get PHP 8.2+ specific options (no extra options needed)
get_php82_options() {
    # PHP 8.2+: hash, json are built-in; mcrypt removed; ffi uses --with-ffi
    echo "--with-ffi"
}

# Get PHP 8.3+ specific options
get_php83_options() {
    # PHP 8.3+: same as 8.2
    echo "--with-ffi"
}

# Get PHP 8.4+ specific options
get_php84_options() {
    # PHP 8.4+: same as 8.3, but with fastcgi.logging support
    echo "--with-ffi"
}

# Get PHP 8.5+ specific options
get_php85_options() {
    # PHP 8.5+: opcache not enabled by default (RFC withdrawn)
    echo "--with-ffi"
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
sqlite-dev gnupg freetype-dev libpng-dev jpeg-dev libjpeg-turbo-dev \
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

# Get required runtime dependencies for a PHP version
get_php_runtime_deps() {
    local php_version="$1"
    
    # Common runtime dependencies
    echo "ca-certificates curl tar xz openssl \
freetype libpng libjpeg libjpeg-turbo libwebp libxpm \
libpq libzip yaml librdkafka gnu-libiconv libffi c-ares libstdc++ \
icu-libs bzip2 imagemagick zlib"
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

# ==================== Usage Example ====================
#
# # In Dockerfile:
# ARG PHP_VERSION="8.2.15"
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
