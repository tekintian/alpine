#
# 82 is the standard uid/gid for "www-data" in Alpine
# 
ARG ALPINE_VERSION=3.16
FROM tekintian/alpine:${ALPINE_VERSION}

ARG PHP_VERSION="8.0.26" \
    RELEASE_URL \
    ALPINE_VERSION \
    GITHUB_MIRROR \
    TAR_SHA256 \
    APK_MIRROR \
    BUILD_DATE \
    PHP_WORK_DIR \
    PHP_LOG_DIR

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
	AUTO_FPMCONF=${AUTO_FPMCONF:-"Y"} \
	# PHP应用场景IO/CPU 默认IO; 用于自动配置FPM的子进程数量 仅AUTO_FPMCONF=Y时有效 
	PHP_SCENE=${PHP_SCENE:-"IO"} \
	FPMCONF_PM=${FPMCONF_PM:-"dynamic"} \
	FPMCONF_PM__MAX_CHILDREN=${FPMCONF_PM__MAX_CHILDREN:-"16"} \
    FPMCONF_PM__START_SERVERS=${FPMCONF_PM__START_SERVERS:-"4"} \
    FPMCONF_PM__MIN_SPARE_SERVERS=${FPMCONF_PM__MIN_SPARE_SERVERS:-"2"} \
    FPMCONF_PM__MAX_SPARE_SERVERS=${FPMCONF_PM__MAX_SPARE_SERVERS:-"6"}


# dependencies required for running "phpize"
# these get automatically installed and removed by "docker-php-ext-*" (unless they're already installed)
ENV PHPIZE_DEPS=" autoconf dpkg-dev dpkg file g++ gcc libc-dev make pkgconf re2c " \
	PHP_INI_DIR=/usr/local/etc/php \
	PHP_CPPFLAGS="$PHP_CFLAGS" \
	PHP_LDFLAGS="-Wl,-O1 -pie" \
	PHP_WORK_DIR=${PHP_WORK_DIR:-"/var/www/html"}

COPY php-fpm-bin/docker-php-source /usr/local/bin/
COPY php-fpm-bin/docker-php-ext-* php-fpm-bin/docker-php-entrypoint /usr/local/bin/

RUN set -eux; \
	# ensure www-data user exists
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
	# 如果传递了APK_MIRROR 则进行MIRROR的更新
	if [[ -n ${APK_MIRROR} ]]; then \
		sed -r -i -e "s|([a-zA-Z0-9\-]+)\.([^\/]+)\.([a-z]{2,})|${APK_MIRROR}|g" /etc/apk/repositories; \
	fi; \
	apk update; \
	# persistent / runtime deps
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
	    #for http://pecl.php.net/package/amqp
		rabbitmq-c \
		\
		# libmemcached-libs \
		libzip \
		yaml \
		# lib for kafka
		librdkafka \
		gnu-libiconv \
	; \
	\
	# fetch
	# 编译依软件包安装，
	apk add --no-cache --virtual .build-deps \
		$PHPIZE_DEPS \
		argon2-dev \
		coreutils \
		curl-dev \
		gnu-libiconv-dev \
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
		--with-iconv=/usr \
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
		--enable-gd --with-freetype --with-jpeg --with-webp --with-xpm \
		# https://www.php.net/manual/en/zip.installation.php
		--with-zip \
		--with-gettext \
		--enable-calendar \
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
	# php build and install finished!
	\
	# install third ext .....
	cd /tmp; \
	# php src install end
	pecl channel-update pecl.php.net; \
	pecl install redis; \
    docker-php-ext-enable redis; \
    pecl install mongodb; \
    docker-php-ext-enable mongodb; \
    #for laravel yaml supported
    pecl install yaml; \
    docker-php-ext-enable yaml; \
    pecl install msgpack; \
    docker-php-ext-enable msgpack; \
    #for http://pecl.php.net/package/amqp
    pecl install amqp; \
    docker-php-ext-enable amqp; \
    \
    #kafka Client
    pecl install rdkafka; \
    docker-php-ext-enable rdkafka; \
    \
    # https://pecl.php.net/package/swoole
    pecl install swoole; \
    docker-php-ext-enable swoole; \
    \
    # igbinary
   	pecl install igbinary; \
    docker-php-ext-enable igbinary; \
    \
    # https://pecl.php.net/package/protobuf
    pecl install protobuf; \
    docker-php-ext-enable protobuf; \
    \
    # pecl install grpc; \
    # docker-php-ext-enable grpc; \
    # \
    pecl install seaslog; \
    # yar Light, concurrent RPC framework
    \
    # php8.2不支持yar
    if [[ ${PHP_VERSION} != 8.2.* ]];then \
		pecl install yar; \
    	docker-php-ext-enable yar; \
    	#mcrypt
	    pecl install mcrypt; \
	    docker-php-ext-enable mcrypt; \
	    \
	fi; \
    \
    pecl install json_post; \
    docker-php-ext-enable json_post; \
    \
    pecl install zip; \
    docker-php-ext-enable zip; \
    \
	# pecl source ext install
	\
	# cd /usr/src; \
	# hprose ext install php8.x暂时不支持
	# curl 
	# curl -fSL -o hprose-pecl-${hprose_version}.tar.gz ${GITHUB_MIRROR}https://github.com/hprose/hprose-pecl/archive/refs/tags/v${hprose_version}.tar.gz; \
	# tar -zxvf hprose-pecl-${hprose_version}.tar.gz; \
	# cd hprose-pecl-${hprose_version}; \
	# phpize; \
	# ./configure --enable-hprose=shared; \
	# make; \
	# make install; \
	# docker-php-ext-enable hprose; \
	cd /usr/src; \
	\
	cd /usr/src; \
	# ext-ds install
	pecl install ds; \
    docker-php-ext-enable ds; \
	\
	pecl install yaconf; \
	# diy source ext install end
	# update pecl channel definitions https://github.com/docker-library/php/issues/443
	pecl update-channels; \
	\
	# JUST ENABLE IT
    docker-php-ext-enable sodium; \
    docker-php-ext-enable pdo_pgsql; \
    docker-php-ext-enable pgsql; \
    docker-php-ext-enable opcache; \
    \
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
	# sodium was built as a shared module (so that it can be replaced later if so desired), so let's enable it too (https://github.com/docker-library/php/issues/598)
	docker-php-ext-enable sodium; \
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
	{ \
		echo '[global]'; \
		echo 'error_log = /proc/self/fd/2'; \
		echo; echo '; https://github.com/docker-library/php/pull/725#issuecomment-443540114'; \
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
		echo '[www]'; \
		echo 'listen = 9000'; \
	} | tee php-fpm.d/zz-docker.conf; \
	\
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
	if [ -e $extDir/seaslog.so ]; then \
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
seaslog.remote_host = "127.0.0.1"\n\
\n\
;If you use Record TCP or UDP, configure this remote port.\n\
;Default 514\n\
seaslog.remote_port = 514\n\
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
	 '> $extDir/seaslog.ini; \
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
	# diy ini configure end
	cp /usr/local/etc/php/php.ini-development  /usr/local/etc/php/php.ini; \
	sed -i "s#upload_max_filesize = 2M#upload_max_filesize = 200M#g; s#error_reporting = E_ALL#error_reporting = E_ALL \& ~E_NOTICE#g; s#;date.timezone =#date.timezone = PRC#g" /usr/local/etc/php/php.ini; \
	# post max size execution input time set
	sed -i "s#post_max_size = .*#post_max_size = 200M#g; s#max_execution_time = .*#max_execution_time = 1200#g; s#max_input_time = .*#max_input_time = 120#g" /usr/local/etc/php/php.ini; \
	\
	# clean build dep and tmp files
	apk del --no-network .build-deps; \
	rm -rf /var/cache/apk/* ; \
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
