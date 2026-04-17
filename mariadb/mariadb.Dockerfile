FROM tekintian/alpine:3.10
LABEL maintainer="TekinTian tekintian@gmail.com"

#version from https://pkgs.alpinelinux.org/packages?name=mariadb&branch=v3.8
# 
ENV MARIADB_VERSION=10.3.29 \
	MYSQL_VERSION=8.0 \
	LC_ALL=en_GB.UTF-8 \
	MYSQL_ROOT_PASSWORD=admin888

COPY mysql_entrypoint.sh /entrypoint.sh
RUN mkdir /docker-entrypoint-initdb.d ; \
    apk -U upgrade ; \
    apk add --no-cache mariadb mariadb-client ; \
    # mariadb默认的配置文件 /etc/mysql/my.cnf \
  	sed -Ei 's/^(bind-address|log)/#&/' /etc/mysql/my.cnf ; \
    # sed -i  's/^skip-networking/#&/' /etc/mysql/my.cnf.d/mariadb-server.cnf ; \
    # don't reverse lookup hostnames, they are usually another container 查找并 增加2行 下面的 /a 表示的是在后面新增
    sed -i '/^\[mysqld]$/a skip-host-cache\nskip-name-resolve' /etc/mysql/my.cnf ; \
    # always run as user mysql
    sed -i '/^\[mysqld]$/a user=mysql' /etc/mysql/my.cnf ; \
    # allow custom configurations
    echo -e '\n!includedir /etc/mysql/conf.d/' >> /etc/mysql/my.cnf ; \
    mkdir -p /etc/mysql/conf.d/ ;\
    chmod +x /entrypoint.sh ; \
    # clean up
    rm -rf /var/cache/apk/* ; \
   	rm -rf /tmp/*

VOLUME /var/lib/mysql
ENTRYPOINT ["/entrypoint.sh"]
EXPOSE 3306
# Default arguments passed to ENTRYPOINT if no arguments are passed when starting container
CMD ["mysqld_safe"]
