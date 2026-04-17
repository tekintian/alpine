FROM tekintian/alpine:3.12
LABEL maintainer="TekinTian tekintian@gmail.com"

#version from https://pkgs.alpinelinux.org/packages?name=mariadb&branch=v3.8
# 
ENV MARIADB_VERSION=10.4.24 \
	MYSQL_VERSION=8.0 \
	LC_ALL=en_GB.UTF-8 \
	MYSQL_ROOT_PASSWORD=admin888

COPY mysql8_entrypoint.sh /entrypoint.sh
RUN mkdir /docker-entrypoint-initdb.d ; \
    apk -U upgrade ; \
    apk add --no-cache mariadb mariadb-client ; \
    # mariadb默认的配置文件 /etc/my.cnf \
  	# sed -Ei 's/^(bind-address|log)/#&/' /etc/my.cnf ; \
  	# skip-networking需要注释了,否则无法远程连接
    sed -i  's/^skip-networking/#&/' /etc/my.cnf.d/mariadb-server.cnf ; \
    # don't reverse lookup hostnames, they are usually another container 查找并 增加2行 下面的 /a 表示的是在后面新增
    sed -i '/^\[mysqld]$/a skip-host-cache\nskip-name-resolve\nbind-address=0.0.0.0\ncharacter-set-server=utf8mb4\ncollation-server=utf8mb4_general_ci' /etc/my.cnf ; \
    # always run as user mysql
    sed -i '/^\[mysqld]$/a user=mysql' /etc/my.cnf ; \
    # 兼容mysql5.7配置路径
    mkdir -p /etc/mysql/ ;\
    ls -s /etc/my.cnf.d /etc/mysql/conf.d ;\
    chmod +x /entrypoint.sh ; \
    # clean up
    rm -rf /var/cache/apk/* ; \
   	rm -rf /tmp/*

VOLUME /var/lib/mysql
ENTRYPOINT ["/entrypoint.sh"]
EXPOSE 3306
# Default arguments passed to ENTRYPOINT if no arguments are passed when starting container
CMD ["mysqld_safe"]
