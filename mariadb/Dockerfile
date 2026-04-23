# Alpine MariaDB
# 轻量级 MariaDB 数据库服务器镜像
# @author tekintian <tekintian@gmail.com>

ARG ALPINE_VERSION="3.20"
ARG BUILD_DATE="2026-01-01T00:00:00Z"
ARG DB_VERSION="10.11"

FROM ghcr.io/tekintian/alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION
ARG BUILD_DATE
ARG DB_VERSION
ARG DB_DISPLAY
ARG APK_MIRROR="dl-cdn.alpinelinux.org"

ENV ALPINE_VERSION=${ALPINE_VERSION} \
    BUILD_DATE=${BUILD_DATE} \
    DB_VERSION=${DB_VERSION} \
    DB_TYPE="mariadb" \
    DB_DISPLAY=${DB_DISPLAY} \
    TZ=Asia/Shanghai \
    LANG=C.UTF-8 \
    LANGUAGE=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    MYSQL_ROOT_PASSWORD=admin888 \
    MYSQL_DATABASE="" \
    MYSQL_USER="" \
    MYSQL_PASSWORD="" \
    MYSQL_ROOT_HOST="%" \
    MYSQL_INITDB_SKIP_TZINFO=""

LABEL maintainer="tekintian <tekintian@gmail.com>" \
      name="${DB_TYPE}" \
      version="${DB_VERSION}-alpine${ALPINE_VERSION}" \
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.url="https://ai.tekin.cn/" \
      org.opencontainers.image.documentation="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="tekintian/${DB_TYPE}:${DB_VERSION}-alpine${ALPINE_VERSION} (Alpine ${ALPINE_VERSION} with ${DB_DISPLAY} ${DB_VERSION})" \
      org.opencontainers.image.description="Alpine ${ALPINE_VERSION} 基础镜像，集成 ${DB_DISPLAY} ${DB_VERSION} 数据库服务器。专为容器化应用设计的高性能、轻量级关系型数据库，支持自动初始化、数据持久化、主从复制等企业级功能。构建时间 ${BUILD_DATE}。" \
      org.opencontainers.image.licenses="GPL-2.0" \
      org.opencontainers.image.version="${DB_VERSION}-alpine${ALPINE_VERSION}" \
      org.opencontainers.image.vendor="tekintian" \
      org.opencontainers.image.base.name="alpine:${ALPINE_VERSION}" \
      org.opencontainers.image.keywords="alpine,${DB_TYPE},database,sql,relational,轻量级,高性能,Docker,多架构"

RUN set -ex; \
    if [ "${APK_MIRROR:-}" != "dl-cdn.alpinelinux.org" ]; then \
        sed -i "s|dl-cdn.alpinelinux.org|${APK_MIRROR}|g" /etc/apk/repositories; \
    fi; \
	# 安装 MariaDB 及客户端
	apk add --no-cache \
	    mariadb \
	    mariadb-client \
	    mariadb-server-utils \
	    tzdata \
	    bash; \
	\
	# 配置 MariaDB
	if [ -f /etc/mysql/my.cnf ]; then \
	    MY_CNF=/etc/mysql/my.cnf; \
	elif [ -f /etc/my.cnf ]; then \
	    MY_CNF=/etc/my.cnf; \
	else \
	    MY_CNF=""; \
	fi; \
	if [ -n "$MY_CNF" ]; then \
	    sed -Ei 's/^(bind-address|log)/#&/' "$MY_CNF"; \
	    sed -i '/^\[mysqld]$/a skip-host-cache\nskip-name-resolve' "$MY_CNF"; \
	    sed -i '/^\[mysqld]$/a user=mysql' "$MY_CNF"; \
	    echo '!includedir /etc/mysql/conf.d/' >> "$MY_CNF"; \
	fi; \
	mkdir -p /etc/mysql/conf.d/; \
	\
	# 创建初始化目录
	mkdir -p /docker-entrypoint-initdb.d; \
	\
	# 清理
	rm -rf /var/cache/apk/*

# 创建数据卷
VOLUME /var/lib/mysql

# 复制配置文件模板和启动脚本
COPY my.cnf.template /etc/mysql/my.cnf.template
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# 暴露端口
EXPOSE 3306

# 健康检查
HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=5 \
    CMD mysqladmin ping -h localhost -u root -p"${MYSQL_ROOT_PASSWORD}" || exit 1

# 入口点
ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["mysqld_safe", "--port=3306"]
