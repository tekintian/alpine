FROM tekintian/alpine:3.8

ENV LC_ALL=en_GB.UTF-8
COPY my.cnf /etc/my.cnf
COPY mysql_entrypoint.sh /entrypoint.sh
RUN mkdir /docker-entrypoint-initdb.d && \
    apk -U upgrade && \
    apk add --no-cache mariadb mariadb-client && \
    apk add --no-cache tzdata && \
    # clean up
    rm -rf /var/cache/apk/* && \
    # allow custom configurations
    echo -e '\n!includedir /etc/mysql/conf.d/' >> /etc/my.cnf && \
    mkdir -p /etc/mysql/conf.d/ && \
    chmod +x /entrypoint.sh

VOLUME /var/lib/mysql


ENTRYPOINT ["/entrypoint.sh"]

EXPOSE 3306
# Default arguments passed to ENTRYPOINT if no arguments are passed when starting container
CMD ["mysqld_safe"]