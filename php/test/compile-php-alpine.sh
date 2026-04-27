#!/bin/sh
# Complete PHP Compilation Script for Alpine Linux
# Usage: ./compile-php-alpine.sh [PHP_VERSION]
# Example: ./compile-php-alpine.sh 8.2.30

set -e

# Configuration
PHP_VERSION=${1:-8.2.30}
PHP_URL="http://192.168.2.8:8888/distributions/php-${PHP_VERSION}.tar.xz"
INSTALL_PREFIX="/usr/local"
PHP_INI_DIR="/usr/local/etc/php"

echo "========================================="
echo "PHP Compilation for Alpine Linux"
echo "Version: $PHP_VERSION"
echo "Install Prefix: $INSTALL_PREFIX"
echo "========================================="

# Step 1: Install build dependencies
echo ""
echo "[1/8] Installing build dependencies..."

apk add --no-cache \
    autoconf dpkg-dev dpkg file g++ gcc libc-dev make pkgconf re2c \
    argon2-dev coreutils curl-dev gnu-libiconv-dev libsodium-dev \
    libxml2-dev linux-headers oniguruma-dev openssl-dev readline-dev \
    sqlite-dev gnupg freetype-dev libpng-dev libjpeg-turbo-dev \
    libwebp-dev libxpm-dev postgresql-dev postgresql-client \
    yaml-dev pcre-dev gettext-dev libtool rabbitmq-c-dev \
    libzip-dev librdkafka-dev libffi-dev c-ares-dev nghttp2-dev \
    icu-dev bzip2-dev imagemagick-dev zlib-dev \
    gd-dev

# Step 2: Download and extract PHP source
echo ""
echo "[2/8] Downloading PHP source..."
mkdir -p /usr/src
cd /usr/src
curl -fsSL -o php.tar.xz "$PHP_URL"
tar -xf php.tar.xz
mv php-* php
cd php

# Step 3: Configure PHP
echo ""
echo "[3/8] Configuring PHP..."
export CFLAGS="-fstack-protector-strong -fpic -fpie -O2 -D_LARGEFILE_SOURCE -D_FILE_OFFSET_BITS=64"
export CPPFLAGS="$CFLAGS"
export LDFLAGS="-Wl,-O1 -pie"

./configure \
    --prefix="$INSTALL_PREFIX" \
    --with-config-file-path="$PHP_INI_DIR" \
    --with-config-file-scan-dir="$PHP_INI_DIR/conf.d" \
    --enable-option-checking=fatal \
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
    --enable-bcmath \
    --enable-calendar \
    --enable-ctype \
    --enable-dom \
    --enable-exif \
    --enable-fileinfo \
    --enable-filter \
    --enable-ftp \
    --enable-intl \
    --enable-pcntl \
    --enable-phar \
    --enable-session \
    --enable-simplexml \
    --enable-soap \
    --enable-sockets \
    --enable-tokenizer \
    --enable-xml \
    --enable-xmlreader \
    --enable-xmlwriter \
    --with-mysqli=mysqlnd \
    --with-pdo-mysql=mysqlnd \
    --with-pdo-pgsql=shared \
    --with-pgsql=shared \
    --enable-gd \
    --with-external-gd \
    --with-freetype \
    --with-jpeg \
    --with-webp \
    --with-xpm \
    --with-bz2 \
    --with-gettext \
    --with-libxml \
    --with-zip \
    --with-ffi

# Step 4: Compile PHP
echo ""
echo "[4/8] Compiling PHP (this may take a while)..."
make -j$(nproc)

# Step 5: Install PHP
echo ""
echo "[5/8] Installing PHP..."
make install

# Step 6: Clean up static libraries
echo ""
echo "[6/8] Cleaning up static libraries..."
find /usr/local -type f -name '*.a' -delete
find /usr/local -type f -perm '/0111' -exec strip --strip-all '{}' + || true

# Step 7: Copy configuration files
echo ""
echo "[7/8] Setting up configuration..."
mkdir -p "$PHP_INI_DIR/conf.d"
cp php.ini-* "$PHP_INI_DIR/"
cp sapi/fpm/php-fpm.conf "$PHP_INI_DIR/"
mkdir -p "$PHP_INI_DIR/php-fpm.d"
cp sapi/fpm/www.conf "$PHP_INI_DIR/php-fpm.d/"

# Step 8: Test installation
echo ""
echo "[8/8] Testing installation..."
php --version

echo ""
echo "========================================="
echo "✅ PHP $PHP_VERSION installed successfully!"
echo "========================================="
echo ""
echo "Binary location: $(which php)"
echo "Config directory: $PHP_INI_DIR"
echo "Extension directory: $(php -r 'echo ini_get("extension_dir");')"
echo ""
echo "Next steps:"
echo "1. Install additional PECL extensions if needed"
echo "2. Configure php.ini and php-fpm.conf"
echo "3. Start php-fpm service"
echo ""
