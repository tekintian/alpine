#
# 82 is the standard uid/gid for "www-data" in Alpine
# 
ARG ALPINE_VERSION=3.17
FROM tekintian/alpine:${ALPINE_VERSION}

ARG PHP_VERSION="8.0.28" \
    RELEASE_URL \
    ALPINE_VERSION \
    GITHUB_MIRROR \
    TAR_SHA256 \
    APK_MIRROR \
    BUILD_DATE \
    PHP_WORK_DIR \
    PHP_EXTS \
    PHP_LOG_DIR \
    MYHOST

LABEL maintainer="TekinTian <tekintian@gmail.com>" \
      name="alpine-php" \
      version="${PHP_VERSION}" \
      description="PHP ${PHP_VERSION} fpm with Alpine ${ALPINE_VERSION} Linux Docker Container" \
      url="http://dev.tekin.cn" \
      build.date="${BUILD_DATE}"

ENV PHP_VERSION=${PHP_VERSION} \
	PHP_URL="https://www.php.net/distributions/php-${PHP_VERSION}.tar.xz" \
	PHP_SHA256=${TAR_SHA256} \
	PHP_CFLAGS="-fstack-protector-strong -fpic -fpie -O2 -D_LARGEFILE_SOURCE -D_FILE_OFFSET_BITS=64" \
	PHP_LOG_DIR=${PHP_LOG_DIR:-"/var/log/php"} \
	MYHOST=${MYHOST:-"192.168.2.8"} \
	\
	PHP_EXTS=${PHP_EXTS:-"seaslog mongodb protobuf rdkafka swoole yaconf zip memcached"} \
	\
	FPMCONF_PM=${FPMCONF_PM:-"dynamic"} \
	AUTO_FPMCONF=${AUTO_FPMCONF:-"N"} \
	# PHP应用场景IO/CPU 默认IO; 用于自动配置FPM的子进程数量 仅AUTO_FPMCONF=Y时有效 
	PHP_SCENE=${PHP_SCENE:-"IO"} \
	# 手动指定fpm pm值,仅在AUTO_FPMCONF=N时有效
	FPMCONF_PM__MAX_CHILDREN=${FPMCONF_PM__MAX_CHILDREN:-"16"} \
    FPMCONF_PM__START_SERVERS=${FPMCONF_PM__START_SERVERS:-"4"} \
    FPMCONF_PM__MIN_SPARE_SERVERS=${FPMCONF_PM__MIN_SPARE_SERVERS:-"2"} \
    FPMCONF_PM__MAX_SPARE_SERVERS=${FPMCONF_PM__MAX_SPARE_SERVERS:-"6"} \
    \
    SEASLOG_REMOTE_HOST=${SEASLOG_REMOTE_HOST:-"127.0.0.1"} \
    SEASLOG_REMOTE_PORT=${SEASLOG_REMOTE_PORT:-"514"} \
    \
    PHPINI_DISABLE_FUNCTIONS="system, exec, shell_exec, passthru, proc_get_status, checkdnsrr, getmxrr, getservbyname, getservbyport, syslog, popen, show_source, highlight_file, dl, socket_listen, socket_create, socket_bind, socket_accept, socket_connect, stream_socket_server, stream_socket_accept, stream_socket_client, ftp_connect, ftp_login, ftp_pasv, ftp_get, sys_getloadavg, disk_total_space, disk_free_space, posix_ctermid, posix_get_last_error, posix_getcwd, posix_getegid, posix_geteuid, posix_getgid, posix_getgrgid, posix_getgrnam, posix_getgroups, posix_getlogin, posix_getpgid, posix_getpgrp, posix_getpid, posix_getppid, posix_getpwnam, posix_getpwuid, posix_getrlimit, posix_getsid, posix_getuid, posix_isatty, posix_kill, posix_mkfifo, posix_setegid, posix_seteuid, posix_setgid, posix_setpgid, posix_setsid, posix_setuid, posix_strerror, posix_times, posix_ttyname, posix_uname" \
    \
	# https://github.com/php-memcached-dev/php-memcached
	MEMCACHED_VERSION="3.2.0" \
	# https://github.com/hprose/hprose-pecl
	HPROSE_VERSION="1.8.0" \
	# https://github.com/swoole/swoole-src/releases
	SWOOLE_VERSION="5.0.2" \
	# https://github.com/ImageMagick/ImageMagick/tags?after=7.1.0-4
	IMAGE_MAGICK_VERSION="7.0.11-14" \
	# https://pecl.php.net/package/imagick
	PECL_IMAGICK_VERSION="3.7.0"

# dependencies required for running "phpize"
# these get automatically installed and removed by "docker-php-ext-*" (unless they're already installed)
ENV PHPIZE_DEPS=" autoconf dpkg-dev dpkg file g++ gcc libc-dev make pkgconf re2c " \
	PHP_INI_DIR=/usr/local/etc/php \
	PHP_CPPFLAGS="$PHP_CFLAGS" \
	PHP_LDFLAGS="-Wl,-O1 -pie" \
	PHP_WORK_DIR=${PHP_WORK_DIR:-"/var/www/html"} \
	APK_MIRROR=${APK_MIRROR:-"mirrors.ustc.edu.cn"}

COPY php-fpm-bin/docker-php-source /usr/local/bin/
COPY php-fpm-bin/docker-php-ext-* php-fpm-bin/docker-php-entrypoint /usr/local/bin/

RUN set -eux; \
	# ensure www-data user and group exists
	# alpine 3.15以下版本需要手动增加组
	# 获取alpine版本号的.后面的内容，如 3.12 获取 12
	mver=$(echo $ALPINE_VERSION | cut -d'.' -f2); \
	# 如果版本小于3.15 则执行 整数比较 使用 -lt 小于； -eq 等于； -gt 大于；-le 小于等于
	if [[ $mver -lt 15 ]]; then \
	  addgroup -g 82 -S www-data;\
	fi; \
	adduser -u 82 -D -S -G www-data www-data; \
	\
	# Make the nessary dir and set perm
	# 这里使用for循环创建相关的目录并设置权限
	for path in \
	  $PHP_INI_DIR/conf.d \
	  ${PHP_WORK_DIR} \
	  ${PHP_LOG_DIR} \
	  /var/www \
	  /var/log \
	  /opt \
	; do \
		# 判断目录是否存在，如果不存在，创建，如果存在，设置拥有者为指定用户
		if [ ! -d ${path} ]; then \
			mkdir -p ${path}; \
		fi; \
		chown -R www-data:www-data ${path}; \
		#如果目录中包含log,则设置目录权限为777，否则设置为755
		if [[ ${path} == *log* ]];then \
			chmod 0777 ${path}; \
		else \
			chmod 0755 ${path}; \
		fi;\
	done; \
	\
# 	cd /
# RUN set -eux; \
	\
	# 如果传递了APK_MIRROR 则进行MIRROR的更新, 官方默认: dl-cdn.alpinelinux.org
	if [[ -n ${APK_MIRROR} ]]; then \
		sed -r -i -e "s|([a-zA-Z0-9\-]+)\.([^\/]+)\.([a-z]{2,})|${APK_MIRROR}|g" /etc/apk/repositories; \
	fi; \
	apk update; \
	# persistent / runtime deps
	#定义一个额外的运行时变量
	extRunDeps=""; \
	extBuildDeps=" gnu-libiconv-dev "; \
	# 根据当前要安装的额外扩展来定义额外运行时; 注意下面的 引号
	# for kafka
	if [[ "${PHP_EXTS}" =~ "rdkafka" ]]; then \
		extRunDeps="${extRunDeps} librdkafka "; \
	fi; \
	 #for http://pecl.php.net/package/amqp
	if [[ "${PHP_EXTS}" =~ "amqp" ]]; then \
		extRunDeps="${extRunDeps} rabbitmq-c "; \
	fi; \
	# libmemcached
	if [[ "${PHP_EXTS}" =~ "memcached" ]]; then \
		extRunDeps="${extRunDeps} libmemcached "; \
	fi; \
	# gnu-libiconv
	if [[ "${PHP_VERSION}" =~ "8." ]]; then \
		extRunDeps="${extRunDeps} gnu-libiconv "; \
		extBuildDeps="${extBuildDeps}  "; \
	fi; \
	\
	# for composer runtime 安装composer同时必须要安装git
	if [[ "${PHP_EXTS}" =~ "composer" ]];then \
		extRunDeps="${extRunDeps} git "; \
	fi;\
	# for swoole  c-ares http2 supported
	if [[ "${PHP_EXTS}" =~ "swoole" ]];then \
		extRunDeps="${extRunDeps} c-ares libstdc++ "; \
		extBuildDeps="${extBuildDeps} c-ares-dev nghttp2-dev "; \
		# if [[ $ALPINE_VERSION == "3.17" ]];then \
		# 	# jemalloc仅在3.17中才有
		# 	extRunDeps="${extRunDeps} jemalloc "; \
		# 	extBuildDeps="${extBuildDeps} jemalloc-dev "; \
		# fi;\
	fi;\
	# PHP With
	phpWiths=" --with-iconv=/usr "; \
	if [[ "${PHP_VERSION}" =~ "7." ]]; then \
		phpWiths=" --with-iconv "; \
	fi; \
	# for php 7.2.x or 7.3.x with enable 
	if [[ "${PHP_VERSION}" =~ "7.2." || "${PHP_VERSION}" =~ "7.3." ]]; then \
		phpWiths="${phpWiths} --with-gd --with-freetype-dir --with-jpeg-dir --with-webp-dir --with-xpm-dir --enable-zip "; \
	elif [[ "${PHP_VERSION}" =~ "7.4." ]]; then \
		phpWiths="${phpWiths} --enable-gd --with-freetype --with-jpeg --with-webp --with-xpm --with-zip"; \
	else \
	    phpWiths="${phpWiths} --enable-gd --with-freetype --with-jpeg --with-webp --with-xpm --with-zip"; \
	fi; \
	\
	# 运行时依赖软件安装
	apk add --no-cache \
		ca-certificates \
		curl \
		tar \
		xz \
		openssl \
		\
		# 其他运行时依赖放这里
		tini \
		freetype libpng libjpeg libjpeg-turbo libwebp libxpm \
		#for postgresql runtime lib
		libpq \
		\
		# libmemcached-libs \
		libzip \
		yaml \
		zlib \
		${extRunDeps} \
	; \
	\
	# fetch
	# 编译依软件包安装，
	apk add --no-cache --virtual .build-deps \
		$PHPIZE_DEPS \
		argon2-dev \
		coreutils \
		curl-dev \
		libsodium-dev \
		libxml2-dev \
		linux-headers \
		oniguruma-dev \
		openssl-dev \
		readline-dev \
		sqlite-dev \
		gnupg \
		\
		# 第三方的编译依赖包放这里
		freetype-dev \
		libpng-dev \
		jpeg-dev \
		libjpeg-turbo-dev \
		libwebp-dev \
		libxpm-dev \
		postgresql-dev \
		postgresql-client \
		#for mongodb and memcached deps
		heimdal-dev \
		cyrus-sasl-dev \
		yaml-dev \
		pcre-dev \
		gettext-dev \
		libtool \
		rabbitmq-c-dev \
		libmcrypt-dev \
		readline-dev \
		dpkg-dev \
		dpkg \
		libzip-dev \
		# dev for kafka
		librdkafka-dev \
		libmemcached-dev \
		zlib-dev \
		${extBuildDeps} \
		\
	; \
	\
# 	cd  /
# RUN set -eux; \
	mkdir -p /usr/src; \
	cd /usr/src; \
	\
	curl -fsSL -o php.tar.xz "${RELEASE_URL}"; \
	\
	# sha256 or asc verify
	if [ -n "$PHP_SHA256" ]; then \
		echo "$PHP_SHA256 *php.tar.xz" | sha256sum -c -; \
	fi; \
	\
	# install build deps and build php
	# make sure musl's iconv doesn't get used (https://www.php.net/manual/en/intro.iconv.php)
	# rm -vf /usr/include/iconv.h; \
	\
	export \
		CFLAGS="$PHP_CFLAGS" \
		CPPFLAGS="$PHP_CPPFLAGS" \
		LDFLAGS="$PHP_LDFLAGS" \
	; \
	docker-php-source extract; \
	cd /usr/src/php; \
	gnuArch="$(dpkg-architecture --query DEB_BUILD_GNU_TYPE)"; \
	./configure \
		--build="$gnuArch" \
		--with-config-file-path="$PHP_INI_DIR" \
		--with-config-file-scan-dir="$PHP_INI_DIR/conf.d" \
		\
		--enable-bcmath \
# make sure invalid --configure-flags are fatal errors instead of just warnings
		--enable-option-checking=fatal \
		\
# https://github.com/docker-library/php/issues/439
		--with-mhash \
		\
# https://github.com/docker-library/php/issues/822
		--with-pic \
		\
# --enable-ftp is included here because ftp_ssl_connect() needs ftp to be compiled statically (see https://github.com/docker-library/php/issues/236)
		--enable-ftp \
# --enable-mbstring is included here because otherwise there's no way to get pecl to use it properly (see https://github.com/docker-library/php/issues/195)
		--enable-mbstring \
# --enable-mysqlnd is included here because it's harder to compile after the fact than extensions are (since it's a plugin for several extensions, not an extension in itself)
		--enable-mysqlnd \
# https://wiki.php.net/rfc/argon2_password_hash
		--with-password-argon2 \
# https://wiki.php.net/rfc/libsodium
		--with-sodium=shared \
# always build against system sqlite3 (https://github.com/php/php-src/commit/6083a387a81dbbd66d6316a3a12a63f06d5f7109)
		--with-pdo-sqlite=/usr \
		--with-sqlite3=/usr \
		\
		--with-curl \
		# --with-iconv=/usr \
		--with-openssl \
		--with-readline \
		--with-zlib \
		\
# https://github.com/bwoebi/phpdbg-docs/issues/1#issuecomment-163872806 ("phpdbg is primarily a CLI debugger, and is not suitable for debugging an fpm stack.")
		--disable-phpdbg \
		\
# in PHP 7.4+, the pecl/pear installers are officially deprecated (requiring an explicit "--with-pear")
		--with-pear \
		\
# bundled pcre does not support JIT on s390x
# https://manpages.debian.org/bullseye/libpcre3-dev/pcrejit.3.en.html#AVAILABILITY_OF_JIT_SUPPORT
		$(test "$gnuArch" = 's390x-linux-musl' && echo '--without-pcre-jit') \
		\
		--disable-cgi \
		\
		--enable-fpm \
		--with-fpm-user=www-data \
		--with-fpm-group=www-data \
		\
		# diy
		--with-pdo-pgsql=shared \
		--with-pgsql=shared \
		--with-mysqli=mysqlnd --with-pdo-mysql=mysqlnd \
		--enable-exif \
		--enable-pcntl \
		--enable-opcache --enable-sockets --enable-soap \
		 \
		--with-gettext \
		--enable-calendar \
		# 将需要动态添加的扩展都放到phpWiths变量中
		${phpWiths} \
	; \
	make -j "$(nproc)"; \
	find -type f -name '*.a' -delete; \
	make install; \
	find \
		/usr/local \
		-type f \
		-perm '/0111' \
		-exec sh -euxc ' \
			strip --strip-all "$@" || : \
		' -- '{}' + \
	; \
	make clean; \
	\
	cp -v php.ini-* "$PHP_INI_DIR/"; \
	# 内置的扩展，JUST ENABLE IT
    docker-php-ext-enable sodium; \
    docker-php-ext-enable pdo_pgsql; \
    docker-php-ext-enable pgsql; \
    docker-php-ext-enable opcache; \
    \
	# php build and install finished!
	\
	
	# install third ext .....
	cd /tmp; \
	# php src install end
	pecl channel-update pecl.php.net; \
	pecl install redis; \
    docker-php-ext-enable redis; \
    #for laravel yaml supported
    pecl install yaml; \
    docker-php-ext-enable yaml; \
    pecl install msgpack; \
    docker-php-ext-enable msgpack; \
    # igbinary
   	pecl install igbinary; \
    docker-php-ext-enable igbinary; \
    \
    pecl install json_post; \
    docker-php-ext-enable json_post; \
    \
    # ds 不支持php7.2
    if [[ "${PHP_VERSION}" != "7.2.*" ]]; then \
	  pecl install ds; \
	  docker-php-ext-enable ds; \
	fi; \
   	 \
    ##########  Diy ext isntall
    # mongodb
    if [[ "${PHP_EXTS}" =~ "mongodb" ]];then \
		pecl install mongodb; \
		# pecl install mongodb; \
    	docker-php-ext-enable mongodb; \
	fi;\
    # https://pecl.php.net/package/protobuf
    if [[ "${PHP_EXTS}" =~ "protobuf" ]];then \
		pecl install protobuf; \
    	docker-php-ext-enable protobuf; \
	fi;\
	# grpc 这是个很大的扩展
	if [[ "${PHP_EXTS}" =~ "grpc" ]];then \
		pecl install grpc; \
    	docker-php-ext-enable grpc; \
	fi;\
    # amqp
	if [[ "${PHP_EXTS}" =~ "amqp" ]];then \
		#for http://pecl.php.net/package/amqp
	    pecl install amqp; \
	    docker-php-ext-enable amqp; \
	fi;\
	#kafka Client
    if [[ "${PHP_EXTS}" =~ "rdkafka" ]];then \
	    pecl install rdkafka; \
	    docker-php-ext-enable rdkafka; \
	fi;\
    \
    if [[ "${PHP_EXTS}" =~ " zip" ]];then \
	   pecl install zip; \
       docker-php-ext-enable zip; \
	fi;\
    \
    # for yaconf
    if [[ "${PHP_EXTS}" =~ "yaconf" ]];then \
	   pecl install yaconf; \
	fi;\
	# seaslog
    if [[ "${PHP_EXTS}" =~ "seaslog" ]];then \
	   pecl install seaslog; \
	fi;\
    \
    # php8.2不支持yar
    if [[ ${PHP_VERSION} != 8.2.* ]];then \
    	# yar Light, concurrent RPC framework
		if [[ "${PHP_EXTS}" =~ "yar" ]];then \
		 	pecl install yar; \
    		docker-php-ext-enable yar; \
		fi;\
    	#mcrypt
	    pecl install mcrypt; \
	    docker-php-ext-enable mcrypt; \
	fi; \
    \
    # xdebug install  
    # https://xdebug.org/docs/install#pecl
    if [[ "${PHP_EXTS}" =~ "xdebug" ]];then \
    	# 最新版本的xdebug 只支持php 8.x
		if [[ ${PHP_VERSION} == 8.* ]];then \
		 	pecl install xdebug; \
		else \
			# 为php7.x 安装指定版本的xdebug
			pecl install https://pecl.php.net/get/xdebug-3.1.6.tgz; \
		fi;\
		# 启用xdebug, xdebug配置项目较多,放到后面在php.ini中启用
		# docker-php-ext-enable xdebug; \
	fi; \
    \
	# pecl source ext install
	#swoole install
	if [[ "${PHP_EXTS}" =~ "swoole" ]];then \
		if [[ "${PHP_VERSION}" == "7.*" ]]; then \
			SWOOLE_VERSION="4.8.13"; \
		fi; \
		\
		# 
		# pecl install -D 'enable-sockets="yes" enable-openssl="yes" enable-http2="yes" enable-mysqlnd="yes" enable-swoole-json="yes" enable-swoole-curl="yes" enable-cares="yes"' swoole
		# 
		# swoole configure ext
		swoole_configure=" --enable-openssl --enable-sockets --enable-mysqlnd --enable-swoole-curl --enable-cares --enable-swoole-pgsql --enable-http2 ";\
		# if [[ $ALPINE_VERSION == "3.17" ]];then \
		# 	swoole_configure="${swoole_configure} --with-jemalloc-dir"; \
		# fi;\
		\
		cd /usr/src; \
		# https://github.com/swoole/swoole-src/archive/refs/heads/master.zip
		#https://github.com/swoole/swoole-src/archive/refs/tags/v5.0.1.tar.gz
		wget -O swoole-src-${SWOOLE_VERSION}.tar.gz ${GITHUB_MIRROR}https://github.com/swoole/swoole-src/archive/refs/tags/v${SWOOLE_VERSION}.tar.gz; \
		tar -zxvf swoole-src-${SWOOLE_VERSION}.tar.gz; \
		cd swoole-src-${SWOOLE_VERSION}; \
		phpize; \
		./configure ${swoole_configure}; \
		make; \
		make install; \
		docker-php-ext-enable swoole; \
		unset swoole_configure; \
		cd /usr/src; \
	else \
	  # 销毁相关的环境变量
	  unset SWOOLE_VERSION;\
	fi;\
	\
	# ImageMagick install
	# =~ 是shell的通配符
	if [[ "${PHP_EXTS}" =~ "imagick" ]];then \
		# ImageMagick INSTALL
		#https://github.com/ImageMagick/ImageMagick/archive/refs/tags/7.0.11-14.tar.gz
		# tar -Jxf ImageMagick.tar.gz -C /usr/src/ImageMagick --strip-components=1; \
		cd /usr/src; \
		wget -O ImageMagick.tar.gz ${GITHUB_MIRROR}https://github.com/ImageMagick/ImageMagick/archive/refs/tags/${IMAGE_MAGICK_VERSION}.tar.gz; \
		mkdir -p /usr/src/ImageMagick; \
		tar -zxvf ImageMagick.tar.gz -C /usr/src/ImageMagick --strip-components=1; \
		cd /usr/src/ImageMagick; \
		./configure --prefix=/usr/local/imagemagick; \
		make; \
		make install; \
		\
		# pecl imagick install
		cd /usr/src; \
		wget -O imagick-${PECL_IMAGICK_VERSION}.tgz https://pecl.php.net/get/imagick-${PECL_IMAGICK_VERSION}.tgz; \
		tar -zxvf imagick-${PECL_IMAGICK_VERSION}.tgz; \
		cd imagick-${PECL_IMAGICK_VERSION}; \
		ln -s /usr/local/imagemagick/include/ImageMagick-7 /usr/local/imagemagick/include/ImageMagick; \
		phpize; \
		./configure --with-php-config=/usr/local/bin/php-config --with-imagick=/usr/local/imagemagick;\
		make; \
		make install; \
		docker-php-ext-enable imagick; \
		\
	else \
	  # 销毁相关的环境变量
	  unset PECL_IMAGICK_VERSION;\
	  unset IMAGE_MAGICK_VERSION;\
	fi;\
	\
	\
	# hprose ext install php8.x暂时不支持
	if [[ ${PHP_VERSION} == 7.* && "${PHP_EXTS}" =~ "hprose" ]];then \
		cd /usr/src; \
		curl -fSL -o hprose-pecl-${HPROSE_VERSION}.tar.gz ${GITHUB_MIRROR}https://github.com/hprose/hprose-pecl/archive/refs/tags/v${HPROSE_VERSION}.tar.gz; \
		tar -zxvf hprose-pecl-${HPROSE_VERSION}.tar.gz; \
		cd hprose-pecl-${HPROSE_VERSION}; \
		phpize; \
		./configure --enable-hprose=shared; \
		make; \
		make install; \
		docker-php-ext-enable hprose; \
	else \
	  # 销毁相关的环境变量
	  unset HPROSE_VERSION;\
	fi;\
	\
	# memcached ext install
	if [[ "${PHP_EXTS}" =~ "memcached" ]];then \
		cd /usr/src; \
		# wget -O php-memcached-${MEMCACHED_VERSION}.tar.gz ${GITHUB_MIRROR}https://github.com/php-memcached-dev/php-memcached/archive/refs/tags/v${MEMCACHED_VERSION}.tar.gz --no-check-certificate; \
		curl -fSL -o php-memcached-${MEMCACHED_VERSION}.tar.gz ${GITHUB_MIRROR}https://github.com/php-memcached-dev/php-memcached/archive/refs/tags/v${MEMCACHED_VERSION}.tar.gz; \
		tar -zxvf php-memcached-${MEMCACHED_VERSION}.tar.gz; \
		cd php-memcached-${MEMCACHED_VERSION}; \
		phpize; \
		./configure; \
		make; \
		make install; \
		docker-php-ext-enable memcached; \
	else \
	  # 销毁相关的环境变量
	  unset MEMCACHED_VERSION;\
	fi;\
	#diy ext install end
	cd /usr/src; \
	\
	# update pecl channel definitions https://github.com/docker-library/php/issues/443
	pecl update-channels; \
	\
	# del php-source
	cd /; \
	docker-php-source delete; \
	\
	runDeps="$( \
		scanelf --needed --nobanner --format '%n#p' --recursive /usr/local \
			| tr ',' '\n' \
			| sort -u \
			| awk 'system("[ -e /usr/local/lib/" $1 " ]") == 0 { next } { print "so:" $1 }' \
	)"; \
	apk add --no-cache $runDeps; \
	\
# update pecl channel definitions https://github.com/docker-library/php/issues/443
	pecl update-channels; \
	\
	# config php
	cd /usr/local/etc; \
	if [ -d php-fpm.d ]; then \
		# for some reason, upstream's php-fpm.conf.default has "include=NONE/etc/php-fpm.d/*.conf"
		sed 's!=NONE/!=!g' php-fpm.conf.default | tee php-fpm.conf > /dev/null; \
		cp php-fpm.d/www.conf.default php-fpm.d/www.conf; \
	else \
		# PHP 5.x doesn't use "include=" by default, so we'll create our own simple config that mimics PHP 7+ for consistency
		mkdir php-fpm.d; \
		cp php-fpm.conf.default php-fpm.d/www.conf; \
		{ \
			echo '[global]'; \
			echo 'include=etc/php-fpm.d/*.conf'; \
		} | tee php-fpm.conf; \
	fi; \
	# 下面的配置信息 php 7.2版本不支持 log_limit, decorate_workers_output
	{ \
		echo '[global]'; \
		echo 'error_log = /proc/self/fd/2'; \
		echo; echo '; https://github.com/docker-library/php/pull/725#issuecomment-443540114'; \
		if [[ "${PHP_VERSION}" != "7.2.*" ]]; then \
			echo 'log_limit = 8192'; \
		fi; \
		echo; \
		echo '[www]'; \
		echo '; if we send this to /proc/self/fd/1, it never appears'; \
		echo 'access.log = /proc/self/fd/2'; \
		echo; \
		echo 'clear_env = no'; \
		echo; \
		echo '; Ensure worker stdout and stderr are sent to the main error log.'; \
		echo 'catch_workers_output = yes'; \
		if [[ "${PHP_VERSION}" != "7.2.*" ]]; then \
			echo 'decorate_workers_output = no'; \
		fi; \
	} | tee php-fpm.d/docker.conf; \
	\
	{ \
		echo '[global]'; \
		echo 'daemonize = no'; \
		echo; \
		echo '[www]'; \
		echo 'listen = 9000'; \
	} | tee php-fpm.d/zz-docker.conf; \
	\
	# if not auto fpm conf then unset user FPMCONF env
	if [[ $AUTO_FPMCONF == "N" ]];then \
		unset PHP_SCENE; \
	else \
		unset FPMCONF_PM__MAX_CHILDREN; \
	    unset FPMCONF_PM__START_SERVERS; \
	    unset FPMCONF_PM__MIN_SPARE_SERVERS; \
	    unset FPMCONF_PM__MAX_SPARE_SERVERS; \
    fi; \
	# config php
	# diy ini configure
	cd ${PHP_INI_DIR}/conf.d; \
	\
	# ext config
	export PHP_EXT_DIR="$(php -r 'echo ini_get("extension_dir");')"; \
	\
	cd ${PHP_EXT_DIR}; \
	\
	# seaslog conf
	if [ -e ${PHP_EXT_DIR}/seaslog.so ]; then \
		echo $'[SeasLog]\n\
;configuration for php SeasLog module\n\
extension = seaslog.so\n\
\n\
;Default Log Base Path\n\
seaslog.default_basepath = "'${PHP_LOG_DIR}$'"\n\
\n\
;Default log file prefix, for example "app-"  default empty string\n\
seaslog.default_file_prefix = ""\n\
\n\
;Default log file datetime separator, for example "-"  default empty string\n\
seaslog.default_file_datetime_separator=""\n\
\n\
;Default Logger Path\n\
seaslog.default_logger = "default"\n\
\n\
;The DateTime Style.  Default "Y-m-d H:i:s"\n\
seaslog.default_datetime_format = "Y-m-d H:i:s"\n\
\n\
;Default Log template. \n\
;Default "%T | %L | %P | %Q | %t | %M"\n\
seaslog.default_template = "%T | %L | %P | %Q | %t | %M"\n\
\n\
;Switch use the logger with folder. \n\
;1-Y(Default) 0-N\n\
seaslog.disting_folder = 1\n\
\n\
;Switch use the logger with type.\n\
;1-Y 0-N(Default)\n\
seaslog.disting_type = 0\n\
\n\
;Switch use the logger with hour.\n\
;1-Y 0-N(Default)\n\
seaslog.disting_by_hour = 0\n\
\n\
;Switch use the log buffer with memory.\n\
;1-Y 0-N(Default)\n\
seaslog.use_buffer = 0\n\
\n\
;The buffer size\n\
seaslog.buffer_size = 100\n\
\n\
;disable buffer in cli\n\
;1-Y 0-N(Default)\n\
seaslog.buffer_disabled_in_cli = 0\n\
\n\
;Record logger level. \n\
;0-EMERGENCY 1-ALERT 2-CRITICAL 3-ERROR 4-WARNING 5-NOTICE 6-INFO 7-DEBUG 8-ALL\n\
;Default 8 (All of them).\n\
;\n\
;   Tips: The configuration item has changed since the 1.7.0 version.\n\
;   Before the 1.7.0 version, the smaller the value, the more logs are taken according to the level: \n\
;   0-all 1-debug 2-info 3-notice 4-warning 5-error 6-critical 7-alert 8-emergency\n\
;   Before the 1.7.0 version, Default 0 (All of them).\n\
seaslog.level = 8\n\
\n\
;Log function recall depth\n\
;Will affected variable `LineNo` in `%F`\n\
;Default 0\n\
seaslog.recall_depth = 0\n\
\n\
;Automatic Record notice with default logger\n\
;1-Y 0-N(Default)\n\
seaslog.trace_notice = 0\n\
\n\
;Automatic Record warning with default logger\n\
;1-Y 0-N(Default)\n\
seaslog.trace_warning = 0\n\
\n\
;Automatic Record final error with default logger. \n\
;1-Y(Default) 0-N\n\
seaslog.trace_error = 1\n\
\n\
;Automatic Record exception with default logger. \n\
;1-Y 0-N(Default)\n\
seaslog.trace_exception = 0\n\
\n\
;Switch the Record Log Data Store.     \n\
;1File 2TCP 3UDP (Switch default 1)\n\
seaslog.appender = 1\n\
\n\
;Record Log Retry Count \n\
;Default 0 (Do Not Retry)\n\
seaslog.appender_retry = 0\n\
\n\
;If you use  Record TCP or UDP, configure this remote ip.\n\
;Default "127.0.0.1"\n\
seaslog.remote_host = "'${SEASLOG_REMOTE_HOST}$'"\n\
\n\
;If you use Record TCP or UDP, configure this remote port.\n\
;Default 514\n\
seaslog.remote_port = '${SEASLOG_REMOTE_PORT}$'\n\
\n\
;If you use Record TCP or UDP, configure this remote timeout.\n\
;Default 1 second\n\
seaslog.remote_timeout = 1\n\
\n\
;Trim the \n and \r in log message.\n\
;1-On 0-Off(Default)\n\
seaslog.trim_wrap = 0\n\
\n\
;Switch throw SeasLog exception.\n\
;1-On(Default) 0-Off\n\
seaslog.throw_exception = 1\n\
\n\
;Switch ignore SeasLog warning.\n\
;1-On(Default) 0-Off\n\
seaslog.ignore_warning = 1\n\
\n\
;Switch Performance Tracking 1-On 0-Off(Default)\n\
seaslog.trace_performance = 0\n\
\n\
;Performance Tracking Sample Rate Per Thousand. \n\
;10(Default). 10 conceptions per thousand\n\
seaslog.trace_performance_sample_rate = 10\n\
\n\
;Performance Tracking Start With Depth Level. 1(Default)\n\
seaslog.trace_performance_start_depth = 1\n\
\n\
;Performance Tracking Depth Level. 5(Default)\n\
seaslog.trace_performance_max_depth = 5\n\
\n\
;Maximum number of functions per layer in descending order of wall_time for performance tracking.\n\
;Top default top5\n\
seaslog.trace_performance_max_functions_per_depth = 5\n\
\n\
;The record threshold of the current request execution time for performance tracking.\n\
;Only when the request execution time is greater than that value.\n\
;1000(ms Default)\n\
seaslog.trace_performance_min_wall_time = 1000\n\
\n\
;The record threshold of execution time of each method in performance tracking.\n\
;Only when the execution time of each method is greater than that value.\n\
;10(ms Default)\n\
seaslog.trace_performance_min_function_wall_time = 10 \
	 '> ${PHP_INI_DIR}/conf.d/seaslog.ini; \
	fi; \
	# yaconf配置 带变量替换的配置文件写入
	if [ -e ${PHP_EXT_DIR}/yaconf.so ]; then \
		# 输出环境变量并创建文件夹和设置权限
		export YACONF_DIRECTORY=${YACONF_DIRECTORY:-"/opt/yaconf"}; \
		if [ ! -d ${YACONF_DIRECTORY} ]; then \
		  mkdir -p ${YACONF_DIRECTORY};\
		fi;\
		chown -R www-data:www-data ${YACONF_DIRECTORY};\
		\
		echo $'[yaconf]\n\
extension=yaconf.so \n\
; yaconf default config dir\n\
yaconf.directory='${YACONF_DIRECTORY}$'\n\
     '> ${PHP_INI_DIR}/conf.d/yaconf.ini;\
	fi; \
	\
	# php.ini默认配置
	cp /usr/local/etc/php/php.ini-development  ${PHP_INI_DIR}/php.ini; \
	sed -i "s#upload_max_filesize = 2M#upload_max_filesize = 200M#g; s#error_reporting = E_ALL#error_reporting = E_ALL \& ~E_NOTICE#g; s#;date.timezone =#date.timezone = PRC#g" ${PHP_INI_DIR}/php.ini; \
	# post max size execution input time set
	sed -i "s#post_max_size = .*#post_max_size = 200M#g; s#max_execution_time = .*#max_execution_time = 1200#g; s#max_input_time = .*#max_input_time = 120#g" ${PHP_INI_DIR}/php.ini; \
	\
	# xdebug配置 仅扩展存在的时候才配置,且将配置添加到php.ini文件中 这样可以使用环境变量 PHPINI_XXX的方式来配置xdebug
	if [ -e ${PHP_EXT_DIR}/xdebug.so ]; then \
		# make sure the xdebug dir exist
		if [ ! -d ${PHP_LOG_DIR}/xdebug ]; then \
			mkdir -p ${PHP_LOG_DIR}/xdebug; \
			chmod -R 0777 ${PHP_LOG_DIR}/xdebug; \
		fi; \
		chown -R www-data:www-data ${PHP_LOG_DIR}/xdebug; \
	 	# idekey for dbgp default env
	 	export DBGP_IDEKEY=${DBGP_IDEKEY:-"vsc"}; \
	  # if you want to disable xdebug, start docker with -e XDEBUG_MODE=off 
	  # for change xdebug.start_with_request env XDEBUG_START_WITH_REQUEST=yes
	  echo $'; Xdebug3 config \n\
; See https://xdebug.org/docs/all_settings\n\
[xdebug]\n\
zend_extension = '${PHP_EXT_DIR}/xdebug.so$'\n\
; 设置为off 表示关闭xdebug,也可以设置多个值 \n\
xdebug.mode = develop,debug,trace\n\
xdebug.start_with_request = default\n\
xdebug.start_upon_error = default\n\
xdebug.client_host = '${MYHOST}$'\n\
xdebug.client_port = 9003\n\
xdebug.connect_timeout_ms = 200\n\
xdebug.dump_globals = true\n\
xdebug.log ='${PHP_LOG_DIR}$'/xdebug_ll3.log\n\
xdebug.log_level = 3\n\
xdebug.max_nesting_level = 700\n\
xdebug.output_dir = '${PHP_LOG_DIR}$'/xdebug\n\
xdebug.trace_output_name = trace.%H.%c\n\
xdebug.idekey = "'${DBGP_IDEKEY}$'"\n\
xdebug.collect_assignments = true\n\
xdebug.collect_return = true\n\
xdebug.trigger_value = ""\n\
xdebug.discover_client_host = false \n\
xdebug.client_discovery_header = "HTTP_X_FORWARDED_FOR,REMOTE_ADDR"\n\
\n\
;xdebug.profiler_append = 0\n\
;xdebug.profiler_output_name = cachegrind.out.%H.%p\n\
; for phpstorm  This uses PhpStorm s REST API.\n\
;xdebug.file_link_format=\'javascript: var r = new XMLHttpRequest; r.open("get", "http://'${MYHOST}$':63342/api/file/%f:%l");r.send()\'\n\
'> ${PHP_INI_DIR}/conf.d/xdebug.ini;\
	# 注意上面的 > 表示覆盖原来的文件, 如果是 >> 则表示附加
	fi; \
	# diy ini configure end
	\
	# PHP附加工具安装
	# php composer install and proxy https://developer.aliyun.com/composer
	if [[ "${PHP_EXTS}" =~ "composer" ]];then \
		# 注意这里使用的是官方最新的稳定版本,需要php大于等于 7.2
		curl -fSL -o /usr/local/bin/composer https://mirrors.aliyun.com/composer/composer.phar; \
		chmod +x /usr/local/bin/composer; \
		# 配置加速地址
		composer config -g repo.packagist composer https://mirrors.aliyun.com/composer/; \
	fi;\
	\
	# clean build dep and tmp files
	apk del --no-network .build-deps; \
	rm -rf /var/cache/apk/* ; \
	\
	rm -rf /tmp/pear ~/.pearrc; \
	rm -rf /tmp/*; \
	# del all src file in /usr/src
	rm -rf /usr/src/* \
	# find and del all .xz  .gz file in /usr
	&& find /usr -name "*.tar.xz" -exec rm -rvf {} \; \
	&& find /usr -name "*.gz" -exec rm -rvf {} \;

# Override stop signal to stop process gracefully
STOPSIGNAL SIGQUIT

ENTRYPOINT ["tini", "--", "/usr/local/bin/docker-php-entrypoint"]
WORKDIR ${PHP_WORK_DIR}

EXPOSE 9000
CMD ["php-fpm"]
