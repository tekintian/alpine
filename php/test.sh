#!/bin/bash
# Start a local web server for local testing
# python -m http.server 8888 --bind 0.0.0.0 --directory /Volumes/work/Github/public/

# Build the Docker image for local testing
# docker build --no-cache -f Dockerfile.test -t tekintian/alpine-php:test-8.2.30 \
#     --build-arg PHP_VERSION=8.2.30 --build-arg ALPINE_VERSION=3.18 \
#     --build-arg APK_MIRROR=mirrors.ustc.edu.cn \
#     --build-arg RELEASE_URL=http://192.168.2.8:8888/distributions/php-8.2.30.tar.xz .

# for github testing
docker build --no-cache -f Dockerfile.test -t tekintian/alpine-php:test-8.2.30 \
    --build-arg PHP_VERSION=8.2.30 --build-arg ALPINE_VERSION=3.20 \
    --build-arg APK_MIRROR=dl-cdn.alpinelinux.org \
    --build-arg RELEASE_URL=https://www.php.net/distributions/php-8.2.30.tar.xz \
    .
