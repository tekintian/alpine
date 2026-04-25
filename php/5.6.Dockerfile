#
# This is the alpine linux work with php docker images dockerfile
# @author tekintian
# @url http://github.com/tekintian/alpine-php
# @phpVersion  http://php.net/downloads.php
#
# builder container
# 在运行容器中使用 COPY --from=builder "/xxx" "/xxx" 即可将builder容器中创建的内容拷贝到运行容器中
ARG ALPINE_VERSION=3.8
FROM tekintian/alpine:${ALPINE_VERSION}

ARG PHP_VERSION="5.6.40"
ARG RELEASE_URL \
	PHP_EXTS="seaslog " \
	BUILD_DATE

ENV PHP_VERSION=${PHP_VERSION}

ENV  RELEASE_URL=${RELEASE_URL:-"https://www.php.net/distributions/php-${PHP_VERSION}.tar.xz"} \
	APK_MIRROR="mirrors.ustc.edu.cn" \
	PHP_WORK_DIR=${PHP_WORK_DIR:-"/var/www/html"} \
	PHP_INI_DIR=/usr/local/etc/php \
	PHP_LOG_DIR=${PHP_LOG_DIR:-"/var/log/php"} \
	MYHOST="192.168.2.8" \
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
    PHPINI_DISABLE_FUNCTIONS="system,exec,shell_exec,passthru,proc_get_status,checkdnsrr,getmxrr,getservbyname,getservbyport,syslog,popen,show_source,highlight_file,dl,socket_listen,socket_create,socket_bind,socket_accept,socket_connect,stream_socket_server,stream_socket_accept,stream_socket_client,ftp_connect,ftp_login,ftp_pasv,ftp_get,sys_getloadavg,disk_total_space,disk_free_space,posix_ctermid,posix_get_last_error,posix_getcwd,posix_getegid,posix_geteuid,posix_getgid,posix_getgrgid,posix_getgrnam,posix_getgroups,posix_getlogin,posix_getpgid,posix_getpgrp,posix_getpid,posix_getppid,posix_getpwnam,posix_getpwuid,posix_getrlimit,posix_getsid,posix_getuid,posix_isatty,posix_kill,posix_mkfifo,posix_setegid,posix_seteuid,posix_setgid,posix_setpgid,posix_setsid,posix_setuid,posix_strerror,posix_times,posix_ttyname,posix_uname"

ENV PHP_CFLAGS="-fstack-protector-strong -fpic -fpie -O2" \
	PHP_CPPFLAGS="$PHP_CFLAGS" \
	PHP_LDFLAGS="-Wl,-O1 -Wl,--hash-style=both -pie" \
    PHP_EXTRA_CONFIGURE_ARGS="--enable-fpm --with-fpm-user=www-data --with-fpm-group=www-data --disable-cgi " \
	PHPIZE_DEPS="autoconf  dpkg-dev dpkg  file  g++  gcc  libc-dev  make  pkgconf  re2c "

LABEL maintainer="TekinTian <tekintian@gmail.com>" \
      name="alpine-php" \
      version="${PHP_VERSION}" \
      description="PHP ${PHP_VERSION} fpm with Alpine ${ALPINE_VERSION} Linux Docker Container" \
      url="http://dev.tekin.cn" \
      build.date="${BUILD_DATE}"

# copy bin
COPY php-fpm-bin/docker-php-entrypoint /usr/local/bin/
# php5.x的 docker-php-ext-enable 逻辑与高版本的不一样,需要另外引入
COPY php5-fpm/docker-php-* /usr/local/bin/

RUN set -ex; \
	if [[ -n ${APK_MIRROR} ]]; then \
		sed -r -i -e "s|([a-zA-Z0-9\-]+)\.([^\/]+)\.([a-z]{2,})|${APK_MIRROR}|g" /etc/apk/repositories; \
	fi; \
	apk update; \
	extRunDeps=""; \
	extBuildDeps=" "; \
	if [[ "${PHP_EXTS}" =~ "composer" ]]; then \
		# composer必须要安装git支持,否则无法正确使用
		extRunDeps="${extRunDeps} git "; \
	fi; \
	# persistent / runtime deps
	apk add --no-cache \
		ca-certificates \
		curl \
		tar \
		xz \
# https://github.com/docker-library/php/issues/494
		libressl \
		freetype libpng libjpeg libjpeg-turbo \
		\
#for postgresql runtime lib
		libpq \
		\
		libintl \
		${extRunDeps} \
		; \
		\
	# 82 is the standard uid/gid for "www-data" in Alpine
	addgroup -g 82 -S www-data; \
	adduser -u 82 -D -S -G www-data www-data; \
	\
	# build-deps install
	 apk add --no-cache --virtual .build-deps \
		$PHPIZE_DEPS \
		argon2-dev \
		coreutils \
		curl-dev \
		libedit-dev \
		libressl-dev \
		libsodium-dev \
		libxml2-dev \
		sqlite-dev \
		\
		freetype-dev \
		libpng-dev \
		libjpeg-turbo-dev \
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
		${extBuildDeps} \
	; \
	\
	if [ ! -d /usr/src ];then \
		mkdir -p /usr/src; \
	fi;\
	cd /usr/src/; \
	\
	# 获取发行版本的文件后缀
	ext_name=${RELEASE_URL:0-3:3}; \
	if [[ "$ext_name" == ".gz" ]];then \
		wget "${RELEASE_URL}" -O /usr/src/php.tar.gz; \
		# tar -Jxvf php.tar.gz --strip-components=1; \
		tar -zxvf php.tar.gz --strip-components=1; \
	else\
		wget "${RELEASE_URL}" -O /usr/src/php.tar.xz; \
	fi;\
	\
	mkdir -p "$PHP_INI_DIR/conf.d"; \
# allow running as an arbitrary user (https://github.com/docker-library/php/issues/743)
	[ ! -d ${PHP_WORK_DIR}/public ]; \
	mkdir -p ${PHP_WORK_DIR}/public; \
	chown -R www-data:www-data ${PHP_WORK_DIR}; \
	chmod 0777 ${PHP_WORK_DIR}/public; \
	\
	cd /usr/src; \
	# wget "$PHP_URL" -O php.tar.xz; \
	\
	export CFLAGS="$PHP_CFLAGS" \
		CPPFLAGS="$PHP_CPPFLAGS" \
		LDFLAGS="$PHP_LDFLAGS"; \
	# cp docker-php-* /usr/local/bin/; \
	docker-php-source extract; \
	cd /usr/src/php; \
	gnuArch="$(dpkg-architecture --query DEB_BUILD_GNU_TYPE)"; \
	./configure \
		--build="$gnuArch" \
		--with-config-file-path="$PHP_INI_DIR" \
		--with-config-file-scan-dir="$PHP_INI_DIR/conf.d" \
		\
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
# --enable-mysqlnd is included here because it's harder to compile after the fact than extensions are (since it's a plugin for several extensions, not an extension in itself)
		--enable-mysqlnd \
		--enable-pcntl \
		--enable-zip \
		--enable-bcmath \
		\
		--enable-opcache --enable-sockets --enable-soap \
		--with-mysql=mysqlnd --with-mysqli=mysqlnd --with-pdo-mysql=mysqlnd \
		--with-pdo-pgsql=/usr/bin/ \
		--with-pgsql=/usr/bin/ \
		--with-iconv \
		--with-gd \
		--with-freetype-dir \
	    --with-png-dir \
	    --with-jpeg-dir \
	    #php locale supported
		--with-gettext \
		--with-curl \
		--with-libedit \
		--with-openssl \
		--with-zlib \
		\
# bundled pcre does not support JIT on s390x
# https://manpages.debian.org/stretch/libpcre3-dev/pcrejit.3.en.html#AVAILABILITY_OF_JIT_SUPPORT
		$(test "$gnuArch" = 's390x-linux-gnu' echo '--without-pcre-jit') \
		\
		$PHP_EXTRA_CONFIGURE_ARGS; \
	make -j "$(nproc)" ; \
	find -type f -name '*.a' -delete; \
	make install; \
	{ find /usr/local/bin /usr/local/sbin -type f -perm +0111 -exec strip --strip-all '{}' + || true; }; \
	make clean; \
	\
# https://github.com/docker-library/php/issues/692 (copy default example "php.ini" files somewhere easily discoverable)
	cp -v php.ini-* "$PHP_INI_DIR/"; \
	# php src install end
	pecl channel-update pecl.php.net; \
	pecl install https://pecl.php.net/get/redis-4.3.0.tgz; \
    docker-php-ext-enable redis; \
    \
    pecl install https://pecl.php.net/get/msgpack-0.5.7.tgz; \
    docker-php-ext-enable msgpack; \
    \
    docker-php-ext-enable opcache; \
    \
    #循环处理要安装的扩展
    for EXT in ${PHP_EXTS}; do \
    	\
    	if [ "$EXT" == "seaslog" ]; then \
			pecl install seaslog; \
		fi; \
		\
		if [ "$EXT" == "xdebug" ]; then \
			pecl install https://pecl.php.net/get/xdebug-2.5.5.tgz;\
		fi; \
		\
    	if [ "$EXT" == "hprose" ]; then \
			pecl install hprose; \
    		docker-php-ext-enable hprose; \
		fi; \
		\
		if [ "$EXT" == "mongodb" ]; then \
			pecl install https://pecl.php.net/get/mongodb-1.5.3.tgz; \
    		docker-php-ext-enable mongodb; \
		fi; \
		\
		# php5.x 不支持这个版本
		if [[ "$EXT" == "memcached" && ${PHP_VERSION} != 5.* ]]; then \
			pecl install https://pecl.php.net/get/memcached-2.2.0.tgz; \
    		docker-php-ext-enable memcached; \
		fi; \
		\
		if [ "$EXT" == "amqp" ]; then \
			pecl install amqp; \
    		docker-php-ext-enable amqp; \
		fi; \
		\
		if [ "$EXT" == "grpc" ]; then \
			pecl install https://pecl.php.net/get/grpc-1.26.0.tgz; \
    		docker-php-ext-enable grpc; \
		fi; \
		\
		if [ "$EXT" == "composer" ]; then \
			wget -O /usr/local/bin/composer https://getcomposer.org/download/latest-2.2.x/composer.phar --no-check-certificate; \
			chmod +x /usr/local/bin/composer; \
			chown www-data:www-data /usr/local/bin/composer; \
			# 配置加速地址
			composer config -g repo.packagist composer https://mirrors.aliyun.com/composer/; \
		fi; \
	done; \
	\
	cd /; \
	docker-php-source delete; \
	\
	# diy source ext install
	\
	#cd /usr/src; \
	# hprose ext install
	cd /usr/src; \
	\
	# diy source ext install end
	\
	runDeps="$( \
		scanelf --needed --nobanner --format '%n#p' --recursive /usr/local \
			| tr ',' '\n' \
			| sort -u \
			| awk 'system("[ -e /usr/local/lib/" $1 " ]") == 0 { next } { print "so:" $1 }' \
	)"; \
	apk add --no-cache $runDeps; \
	\
	# zend install
	#wget -O zend.tar.gz http://downloads.zend.com/guard/7.0.0/zend-loader-php5.6-darwin10.7-x86_64_update1.tar.gz; \
	#tar -zxvf zend.tar.gz -C  ; \
	# clear the build deps
	apk del --no-network .build-deps; \
	\
	pecl channel-update pecl.php.net; \
	\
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
		echo; \
		echo '[www]'; \
		echo '; if we send this to /proc/self/fd/1, it never appears'; \
		echo 'access.log = /proc/self/fd/2'; \
		echo; \
		echo 'clear_env = no'; \
		echo; \
		echo '; Ensure worker stdout and stderr are sent to the main error log.'; \
		echo 'catch_workers_output = yes'; \
	} | tee php-fpm.d/docker.conf; \
	 { \
		echo '[global]'; \
		echo 'daemonize = no'; \
		echo; \
		echo '[www]'; \
		echo 'listen = 9000'; \
	} | tee php-fpm.d/zz-docker.conf; \
	\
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
	   echo $'; Xdebug2.x config \n\
; See https://2.xdebug.org/docs/all_settings\n\
[xdebug]\n\
zend_extension = '${PHP_EXT_DIR}/xdebug.so$'\n\
xdebug.remote_enable = 1\n\
xdebug.remote_host = "'${MYHOST}$'"\n\
xdebug.remote_port = 9003\n\
xdebug.remote_handler = "dbgp"\n\
; req 只要脚本开启，Xdebug就将会尝试连接调试客户端。jit只有错误状况出现时，Xdebug才将会尝试连接调试客户端。\n\
xdebug.remote_mode = req\n\
; idekey only for DBGp Proxy Tool\n\
xdebug.idekey=PHPSTORM\n\
; 针对无穷递归的控制保护机制,默认值256\n\
xdebug.max_nesting_level=700\n\
xdebug.remote_log ='${PHP_LOG_DIR}$'/xdebug_ll3.log\n\
xdebug.remote_log_level = 3\n\
xdebug.trace_output_dir = '${PHP_LOG_DIR}$'/xdebug\n\
xdebug.trace_output_name = trace.%H.%c\n\
\n\
; 开启效能分析 默认0关闭 \n\
;xdebug.profiler_enable=1\n\
; 默认值： /tmp \n\
;xdebug.profiler_output_dir='${PHP_LOG_DIR}$'/xdebug\n\
'> ${PHP_INI_DIR}/conf.d/xdebug.ini;\
	# 注意上面的 > 表示覆盖原来的文件, 如果是 >> 则表示附加
	fi; \
	# diy ini configure end
	# php.ini默认配置
	cp /usr/local/etc/php/php.ini-development  ${PHP_INI_DIR}/php.ini; \
	sed -i "s#upload_max_filesize = 2M#upload_max_filesize = 200M#g; s#error_reporting = E_ALL#error_reporting = E_ALL \& ~E_NOTICE#g; s#;date.timezone =#date.timezone = PRC#g" ${PHP_INI_DIR}/php.ini; \
	# post max size execution input time set
	sed -i "s#post_max_size = .*#post_max_size = 200M#g; s#max_execution_time = .*#max_execution_time = 1200#g; s#max_input_time = .*#max_input_time = 120#g" ${PHP_INI_DIR}/php.ini; \
	\
# clear src
	rm -rf /usr/src/; \
	rm -rf /tmp/*; \
	rm -rf /tmp/pear ~/.pearrc;

# Override stop signal to stop process gracefully
STOPSIGNAL SIGQUIT

ENTRYPOINT ["docker-php-entrypoint"]

EXPOSE 9000
WORKDIR ${PHP_WORK_DIR}
VOLUME ${PHP_WORK_DIR}

CMD ["php-fpm"]