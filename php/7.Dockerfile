#
# 82 is the standard uid/gid for "www-data" in Alpine
# 
ARG ALPINE_VERSION=3.17
FROM tekintian/alpine:${ALPINE_VERSION}

ARG PHP_VERSION \
    RELEASE_URL \
    ALPINE_VERSION \
    GITHUB_MIRROR \
    TAR_SHA256 \
    APK_MIRROR \
    BUILD_DATE \
    PHP_WORK_DIR \
    PHP_EXTS="" \
    PHP_LOG_DIR="/var/log/php"

LABEL maintainer="TekinTian <tekintian@gmail.com>" \
      name="alpine-php" \
      version="${PHP_VERSION}" \
      description="PHP ${PHP_VERSION} fpm with Alpine ${ALPINE_VERSION} Linux Docker Container" \
      url="http://dev.tekin.cn" \
      build.date="${BUILD_DATE}"

ENV PHP_VERSION=${PHP_VERSION} \
	PHP_URL="https://www.php.net/distributions/php-${PHP_VERSION}.tar.xz" \
	PHP_SHA256=${TAR_SHA256} \
	\
	PHP_LOG_DIR=${PHP_LOG_DIR:-"/var/log/php"} \
	AUTO_FPMCONF=${AUTO_FPMCONF:-"Y"} \
	# PHP应用场景IO/CPU 默认IO; 用于自动配置FPM的子进程数量 仅AUTO_FPMCONF=Y时有效 
	PHP_SCENE=${PHP_SCENE:-"IO"} \
	FPMCONF_PM=${FPMCONF_PM:-"dynamic"} \
	FPMCONF_PM__MAX_CHILDREN=${FPMCONF_PM__MAX_CHILDREN:-"16"} \
    FPMCONF_PM__START_SERVERS=${FPMCONF_PM__START_SERVERS:-"4"} \
    FPMCONF_PM__MIN_SPARE_SERVERS=${FPMCONF_PM__MIN_SPARE_SERVERS:-"2"} \
    FPMCONF_PM__MAX_SPARE_SERVERS=${FPMCONF_PM__MAX_SPARE_SERVERS:-"6"} \
	MEMCACHED_VERSION="3.2.0" \
	HPROSE_VERSION="1.8.0" \
	# https://github.com/swoole/swoole-src/releases
	# PHP7.X 不支持5.x版本，只能支持4.x版本
	SWOOLE_VERSION="4.8.13" \
	# https://github.com/ImageMagick/ImageMagick/tags?after=7.1.0-4
	IMAGE_MAGICK_VERSION="7.0.11-14" \
	# https://pecl.php.net/package/imagick
	PECL_IMAGICK_VERSION="3.7.0"

# dependencies required for running "phpize"
# these get automatically installed and removed by "docker-php-ext-*" (unless they're already installed)
ENV PHPIZE_DEPS=" autoconf dpkg-dev dpkg file g++ gcc libc-dev make pkgconf re2c m4 " \
	PHP_INI_DIR=/usr/local/etc/php \
	PHP_CFLAGS="-fstack-protector-strong -fpic -fpie -O2 -D_LARGEFILE_SOURCE -D_FILE_OFFSET_BITS=64" \
	PHP_CPPFLAGS="-fstack-protector-strong -fpic -fpie -O2 -D_LARGEFILE_SOURCE -D_FILE_OFFSET_BITS=64" \
	PHP_LDFLAGS="-Wl,-O1 -pie" \
	PHP_WORK_DIR=${PHP_WORK_DIR:-"/var/www/html"}

COPY php-fpm-bin/docker-php-source /usr/local/bin/
COPY php-fpm-bin/docker-php-ext-* php-fpm-bin/docker-php-entrypoint /usr/local/bin/

RUN set -eux; \
	# ensure www-data user exists 
	# addgroup -g 82 -S www-data; \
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
	#定义一个额外的运行时变量
	extRunDeps=""; \
	# 根据当前要安装的额外扩展来定义额外运行时
	# for kafka
	if [[ ${PHP_EXTS} =~ rdkafka ]]; then \
		extRunDeps="${extRunDeps} librdkafka "; \
	fi; \
	 #for http://pecl.php.net/package/amqp
	if [[ ${PHP_EXTS} =~ amqp ]]; then \
		extRunDeps="${extRunDeps} rabbitmq-c "; \
	fi; \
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
	apk add --no-cache \
		ca-certificates \
		curl \
		#wget \
		tar \
		xz \
		openssl \
		freetype libpng libjpeg libjpeg-turbo libwebp libxpm  \
		\
	#for postgresql runtime lib
		libpq \
		\
		# libmemcached-libs \
		libzip \
		yaml \
		\
		# for ffi language
		libffi \
		\
		# 其他运行时依赖放这里 
		tini \
		gnu-libiconv \
		${extRunDeps} \
	; \
	\
	# fetch
	# 编译依软件包安装，
	# build-deps install
	apk add --no-cache --virtual .build-deps \
		$PHPIZE_DEPS \
		argon2-dev \
		coreutils \
		curl-dev \
		libedit-dev \
		libsodium-dev \
		libxml2-dev \
		linux-headers \
		oniguruma-dev \
		openssl-dev \
		sqlite-dev \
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
		libmemcached-dev \
		yaml-dev \
		pcre-dev \
		gettext-dev \
		libtool \
		rabbitmq-c-dev \
		libmcrypt-dev \
		readline-dev \
		dpkg-dev \
		dpkg \
		gnupg \
		libzip-dev \
		libffi-dev \
	     \
		# 第三方的编译依赖包放这里 
		wget \
		unzip \
		# dev for kafka
		librdkafka-dev \
		gnu-libiconv-dev \
		\
	; \
	\
# 	cd /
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
	\
	export CFLAGS="$PHP_CFLAGS" \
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
# make sure invalid --configure-flags are fatal errors intead of just warnings
		--enable-option-checking=fatal \
		\
# https://github.com/docker-library/php/issues/439
		--with-mhash \
		\
# --enable-ftp is included here because ftp_ssl_connect() needs ftp to be compiled statically (see https://github.com/docker-library/php/issues/236)
		--enable-ftp \
# --enable-mbstring is included here because otherwise there's no way to get pecl to use it properly (see https://github.com/docker-library/php/issues/195)
		--enable-mbstring \
		# https://www.php.net/manual/en/book.exif.php
		--enable-exif \
# --enable-mysqlnd is included here because it's harder to compile after the fact than extensions are (since it's a plugin for several extensions, not an extension in itself)
		--enable-mysqlnd \
		--with-mysqli=mysqlnd --with-pdo-mysql=mysqlnd \
		--with-pdo-pgsql=shared \
		--with-pgsql=shared \
		\
		--enable-pcntl \
		--enable-opcache --enable-sockets --enable-soap \
		--with-gettext \
# https://wiki.php.net/rfc/argon2_password_hash (7.2+)
		--with-password-argon2 \
# https://wiki.php.net/rfc/libsodium
		--with-sodium=shared \
# always build against system sqlite3 (https://github.com/php/php-src/commit/6083a387a81dbbd66d6316a3a12a63f06d5f7109)
		--with-pdo-sqlite=/usr \
		--with-sqlite3=/usr \
		\
		--with-curl \
		--with-libedit \
		--with-openssl \
		--with-zlib \
		\
# in PHP 7.4+, the pecl/pear installers are officially deprecated (requiring an explicit "--with-pear") and will be removed in PHP 8+; see also https://github.com/docker-library/php/issues/846#issuecomment-505638494
		--with-pear \
		\
		# ffi
		--with-ffi \
		--enable-calendar \
		\
# bundled pcre does not support JIT on s390x
# https://manpages.debian.org/stretch/libpcre3-dev/pcrejit.3.en.html#AVAILABILITY_OF_JIT_SUPPORT
		$(test "$gnuArch" = 's390x-linux-musl' && echo '--without-pcre-jit') \
		\
		# php extra config
		--enable-fpm --with-fpm-user=www-data --with-fpm-group=www-data --disable-cgi \
		\
		# --with-iconv \
		# # for more info https://www.php.net/manual/en/image.installation.php
		# --enable-gd --with-freetype --with-jpeg --with-webp --with-xpm \
		# # https://www.php.net/manual/en/zip.installation.php
		# --with-zip \
		# 根据不同版本动态配置
		${phpWiths} \
		# 用户自定义的扩展放在这个后面
		\
	; \
	make -j "$(nproc)"; \
	find -type f -name '*.a' -delete; \
	make install; \
	find /usr/local/bin /usr/local/sbin -type f -perm +0111 -exec strip --strip-all '{}' + || true; \
	make clean; \
	\
	cp -v php.ini-* "$PHP_INI_DIR/"; \
	# 内置的扩展，JUST ENABLE IT
    docker-php-ext-enable sodium; \
    docker-php-ext-enable pdo_pgsql; \
    docker-php-ext-enable pgsql; \
    docker-php-ext-enable opcache; \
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
    pecl install yar; \
    docker-php-ext-enable yar; \
    \
    pecl install json_post; \
    docker-php-ext-enable json_post; \
    #mcrypt
    pecl install mcrypt; \
    docker-php-ext-enable mcrypt; \
    \
    pecl install zip; \
    docker-php-ext-enable zip; \
    \
	# pecl source ext install
	\
	cd /usr/src; \
	# hprose ext install
	# curl 
	curl -fSL -o hprose-pecl-${HPROSE_VERSION}.tar.gz ${GITHUB_MIRROR}https://github.com/hprose/hprose-pecl/archive/refs/tags/v${HPROSE_VERSION}.tar.gz; \
	# wget -O hprose-pecl-${HPROSE_VERSION}.tar.gz ${GITHUB_MIRROR}https://github.com/hprose/hprose-pecl/archive/refs/tags/v${HPROSE_VERSION}.tar.gz --no-check-certificate; \
	tar -zxvf hprose-pecl-${HPROSE_VERSION}.tar.gz; \
	cd hprose-pecl-${HPROSE_VERSION}; \
	phpize; \
	./configure --enable-hprose=shared; \
	make; \
	make install; \
	docker-php-ext-enable hprose; \
	cd /usr/src; \
	# \
	# memcached ext install
	# wget -O php-memcached-${MEMCACHED_VERSION}.tar.gz ${GITHUB_MIRROR}https://github.com/php-memcached-dev/php-memcached/archive/refs/tags/v${MEMCACHED_VERSION}.tar.gz --no-check-certificate; \
	curl -fSL -o php-memcached-${MEMCACHED_VERSION}.tar.gz ${GITHUB_MIRROR}https://github.com/php-memcached-dev/php-memcached/archive/refs/tags/v${MEMCACHED_VERSION}.tar.gz; \
	tar -zxvf php-memcached-${MEMCACHED_VERSION}.tar.gz; \
	cd php-memcached-${MEMCACHED_VERSION}; \
	phpize; \
	./configure; \
	make; \
	make install; \
	docker-php-ext-enable memcached; \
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
	# .....
	\
	# check and install run deps
	cd /; \
	\
	runDeps="$( \
		scanelf --needed --nobanner --format '%n#p' --recursive /usr/local \
			| tr ',' '\n' \
			| sort -u \
			| awk 'system("[ -e /usr/local/lib/" $1 " ]") == 0 { next } { print "so:" $1 }' \
	)"; \
	apk add --no-cache $runDeps; \
	\
# 	cd /
# RUN set -eux; \
	# config php
	cd /usr/local/etc; \
	if [ -d /usr/local/etc/php-fpm.d ]; then \
		# for some reason, upstream's php-fpm.conf.default has "include=NONE/etc/php-fpm.d/*.conf"
		# 将php-fpm.conf.default文件中的=NONE修改为 = 后保存为新文件 php-fpm.conf
		sed 's!=NONE/!=!g' php-fpm.conf.default | tee php-fpm.conf > /dev/null; \
		# 拷贝php-fpm.d目录下的www.conf.default 为 www.conf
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
	mkdir -p /var/log/php; \
	chmod -R 0777 /var/log;\
	if [ -e $extDir/seaslog.so ]; then \
		{ \
			echo '[SeasLog]'; \
			echo ';configuration for php SeasLog module'; \
			echo 'extension = seaslog.so'; \
			echo ''; \
			echo ';默认log根目录'; \
			echo 'seaslog.default_basepath = "/var/log/php"'; \
			echo ''; \
			echo ';默认logger目录'; \
			echo 'seaslog.default_logger = "default"'; \
			echo ''; \
			echo ';日期格式配置 默认"Y-m-d H:i:s"'; \
			echo 'seaslog.default_datetime_format = "Y-m-d H:i:s"'; \
			echo ''; \
			echo ';日志格式模板 默认"%T | %L | %P | %Q | %t | %M"'; \
			echo 'seaslog.default_template = "%T | %L | %P | %Q | %t | %M"'; \
			echo ''; \
			echo ';是否以目录区分Logger 1是(默认) 0否'; \
			echo 'seaslog.disting_folder = 1'; \
			echo ''; \
			echo ';是否以type分文件 1是 0否(默认)'; \
			echo 'seaslog.disting_type = 0'; \
			echo ''; \
			echo ';是否每小时划分一个文件 1是 0否(默认)'; \
			echo 'seaslog.disting_by_hour = 0'; \
			echo ''; \
			echo ';是否启用buffer 1是 0否(默认)'; \
			echo 'seaslog.use_buffer = 0'; \
			echo ''; \
			echo ';buffer中缓冲数量 默认0(不使用buffer_size)'; \
			echo 'seaslog.buffer_size = 100'; \
			echo ''; \
			echo ';cli运行时关闭buffer'; \
			echo ';1是 0否(默认)'; \
			echo 'seaslog.buffer_disabled_in_cli = 0'; \
			echo ''; \
			echo ';记录日志级别，数字越大，根据级别记的日志越多。'; \
			echo ';0-EMERGENCY 1-ALERT 2-CRITICAL 3-ERROR 4-WARNING 5-NOTICE 6-INFO 7-DEBUG 8-ALL'; \
			echo ';默认8(所有日志)'; \
			echo ';'; \
			echo ';   注意, 该配置项自1.7.0版本开始有变动。'; \
			echo ';   在1.7.0版本之前, 该值数字越小，根据级别记的日志越多: '; \
			echo ';   0-all 1-debug 2-info 3-notice 4-warning 5-error 6-critical 7-alert 8-emergency'; \
			echo ';   1.7.0 之前的版本，该值默认为0(所有日志);'; \
			echo 'seaslog.level = 8'; \
			echo ''; \
			echo ';日志函数调用回溯层级'; \
			echo ';影响预定义变量 %F 中的行数'; \
			echo ';默认0'; \
			echo 'seaslog.recall_depth = 0'; \
			echo ''; \
			echo ';自动记录notice 默认0(关闭)'; \
			echo 'seaslog.trace_notice = 0'; \
			echo ''; \
			echo ';自动记录warning 默认0(关闭)'; \
			echo 'seaslog.trace_warning = 0'; \
			echo ''; \
			echo ';自动记录错误 默认1(开启)'; \
			echo 'seaslog.trace_error = 1'; \
			echo ''; \
			echo ';自动记录异常信息 默认0(关闭)'; \
			echo 'seaslog.trace_exception = 0'; \
			echo ''; \
			echo ';日志存储介质 1File 2TCP 3UDP (默认为1)'; \
			echo 'seaslog.appender = 1'; \
			echo ''; \
			echo ';写入重试次数'; \
			echo ';默认0(不重试)'; \
			echo 'seaslog.appender_retry = 0'; \
			echo ''; \
			echo ';接收ip 默认127.0.0.1 (当使用TCP或UDP时必填)'; \
			echo 'seaslog.remote_host = "127.0.0.1"'; \
			echo ''; \
			echo ';接收端口 默认514 (当使用TCP或UDP时必填)'; \
			echo 'seaslog.remote_port = 514'; \
			echo ''; \
			echo ';接收端口的超时时间 默认1秒'; \
			echo 'seaslog.remote_timeout = 1'; \
			echo ''; \
			echo ';过滤日志中的回车和换行符 (默认为0)'; \
			echo 'seaslog.trim_wrap = 0'; \
			echo ''; \
			echo ';是否开启抛出SeasLog自身异常  1开启(默认) 0关闭'; \
			echo 'seaslog.throw_exception = 1'; \
			echo ''; \
			echo ';是否开启忽略SeasLog自身warning  1开启(默认) 0关闭'; \
			echo 'seaslog.ignore_warning = 1'; \
			echo ''; \
			echo ';是否开启性能追踪 1开启 0关闭(默认)'; \
			echo 'seaslog.trace_performance = 0'; \
			echo ''; \
			echo ';性能追踪时的千分比采样率'; \
			echo ';默认10，即百分之一'; \
			echo 'seaslog.trace_performance_sample_rate = 10'; \
			echo ''; \
			echo ';性能追踪时的开始层级 默认从第1层开始'; \
			echo 'seaslog.trace_performance_start_depth = 1'; \
			echo ''; \
			echo ';性能追踪时深度层级 默认5层'; \
			echo 'seaslog.trace_performance_max_depth = 5'; \
			echo ''; \
			echo ';性能追踪时每层的函数最大数 按wall_time降序排列top 默认top5'; \
			echo 'seaslog.trace_performance_max_functions_per_depth = 5'; \
			echo ''; \
			echo ';性能追踪时当前请求执行时间的记录阈值 只有当请求执行时间大于该值时，才记录性能日志 默认1000ms'; \
			echo 'seaslog.trace_performance_min_wall_time = 1000'; \
			echo ''; \
			echo ';性能追踪时每个方法执行时间的记录阈值 只有当方法执行时间大于该值时，才参与计算 默认10ms'; \
			echo 'seaslog.trace_performance_min_function_wall_time = 10'; \
		} | tee ${PHP_INI_DIR}/conf.d/seaslog.ini; \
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
	\
	cp /usr/local/etc/php/php.ini-development  /usr/local/etc/php/php.ini; \
	sed -i "s#upload_max_filesize = 2M#upload_max_filesize = 200M#g; s#error_reporting = E_ALL#error_reporting = E_ALL \& ~E_NOTICE#g; s#;date.timezone =#date.timezone = PRC#g" /usr/local/etc/php/php.ini; \
	# post max size execution input time set
	sed -i "s#post_max_size = .*#post_max_size = 200M#g; s#max_execution_time = .*#max_execution_time = 1200#g; s#max_input_time = .*#max_input_time = 120#g" /usr/local/etc/php/php.ini; \
	\
	# del php-source
	cd /; \
	docker-php-source delete; \
	\
	# clean build dep and tmp files
	apk del --no-network .build-deps; \
	rm -rf /var/cache/apk/* ; \
	rm -rf /tmp/pear ~/.pearrc; \
	rm -rf /tmp/*; \
	# del all src file in /usr/src
	rm -rf /usr/src/* \
	# find and del all .xz  .gz file in /usr
	&& find /usr/src -name "*.tar.xz" -exec rm -rvf {} \; \
	&& find /usr/src -name "*.gz" -exec rm -rvf {} \;

# Override stop signal to stop process gracefully
STOPSIGNAL SIGQUIT

ENTRYPOINT ["tini", "--", "/usr/local/bin/docker-php-entrypoint"]
WORKDIR ${PHP_WORK_DIR}

EXPOSE 9000
CMD ["php-fpm"]
