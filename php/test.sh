#!/bin/bash
# Start a local web server for local testing
python -m http.server 8888 --bind 0.0.0.0 --directory /Volumes/work/Github/public/

# Build the Docker image
docker build --no-cache -f Dockerfile.test -t tekintian/alpine-php:test-8.2.15 --build-arg PHP_VERSION=8.2.15 --build-arg ALPINE_VERSION=3.18 --build-arg APK_MIRROR=mirrors.ustc.edu.cn --build-arg RELEASE_URL=http://192.168.2.8:8888/php-8.2.15.tar.xz .

