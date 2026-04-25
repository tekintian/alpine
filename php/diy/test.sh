#!/bin/sh
#
docker rm -f php56

docker run -it  --name php56 \
	-v $PWD/opt:/opt \
	-v $PWD/docker-php-entrypoint:/usr/local/bin/docker-php-entrypoint \
	-e PHPINI_DATE_TIMEZONE="GMT+8" \
	-e PHPINI_SESSION_LAZY_WRITE="off" \
	-e PHPINI_SESSION__UPLOAD_PROGRESS__NAME="UPLOAD_PROGRESS99999" \
	-e FPMCONF_PM="dynamic" \
	-e XDEBUG_MODE="off" \
	-e AUTO_FPMCONF="Y" \
	-e SEASLOG_REMOTE_HOST="192.168.2.98" \
	-e APK_MIRROR="192.168.2.88" \
	--add-host=myhost:192.168.2.8 \
	tekintian/alpine-php:5.6.40_xdebug

# 从创建的容器中拷贝文件,不管是否运行都可以拷贝
# docker cp php56:/usr/local/etc/ ./

# 	-e FPMCONF_PM__MAX_CHILDREN="20" \
	# -e FPMCONF_PM__MAX_CHILDREN=16 \
	# -e FPMCONF_PM__START_SERVERS=4 \
	# -e FPMCONF_PM__MIN_SPARE_SERVERS=2 \
	# -e FPMCONF_PM__MAX_SPARE_SERVERS=6 \
# max_children: 172 system_memory_sizes: 5170 system_cpu_cores: 4 
# min_spare_servers: 28 start_servers: 86 max_spare_servers: 58 

# ALERT: [pool www] pm.start_servers(86) must not be less than pm.min_spare_servers(28) and not greater than pm.max_spare_servers(58)
# # 二级及以上配置
# echo "PHPINI_SESSION__UPLOAD_PROGRESS__NAME = PHP_SESSION_UPLOAD_PROGRESS" | sed -r "s/^PHPINI_(.*)=.*/\1/g" | tr '[:upper:]' '[:lower:]'| sed -r "s/__/./g"


# upload_max_filesize = 200M
# PHPINI_DATE_TIMEZONE = PRC
# session.upload_progress.name = "PHP_SESSION_UPLOAD_PROGRESS"

# # 有前缀的转换方法  # 思路, 1 先获取去除前缀后的KEY; 2 将KEY转换为小写; 3 将第一个_替换为.  4 将所有的__替换为 .
# echo "PHPINI_UPLOAD_MAX_FILESIZE=100" | sed -r "s/^PHPINI_(.*)=.*/\1/" | tr '[:upper:]' '[:lower:]' | sed -r "s/__/./g"

# PHPINI_SESSION__UPLOAD_PROGRESS__MIN_FREQ=1
# session.upload_progress.min_freq = "1"
# memory_limit = 128M

# rlimit_files = 1024
# request_terminate_timeout_track_finished = no


# echo "FPMCONF_PM_AAA__BBB=9999" | sed -r "s/^FPMCONF_(.*)=.*/\1/" | tr '[:upper:]' '[:lower:]'  | sed -r "s/__/./g"
# # 
# echo "FPMCONF_PM_AAA__BBB=9999" | sed -r "s/^FPMCONF_(.*)=.*/\1/" | tr '[:upper:]' '[:lower:]' | sed -r "s/^([a-z0-9]+)_(.*)/\1.\2/" | sed -r "s/__/./g"







# # 无前缀的转换 思路, 1 先获取KEY; 2 将KEY转换为小写; 3 将第一个_替换为.  4 将所有的__替换为 .
# echo "XDEBUG_MODE_AAA__BB=9999" | sed -r "s/^(.*)=.*/\1/" | tr '[:upper:]' '[:lower:]' | sed -r "s/^([a-z0-9]+)_(.*)/\1.\2/" | sed -r "s/__/./g"



