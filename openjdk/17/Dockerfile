ARG ALPINE_VERSION="3.20"
ARG BUILD_DATE="2026-01-01T00:00:00Z"
ARG JDK_NAME="openjdk17-jre-headless"
ARG JAVA_HOME="/usr/lib/jvm/java-17-openjdk"
ARG ENVSUBST_VERSION="2.2.0"

FROM ghcr.io/tekintian/alpine:${ALPINE_VERSION}-tse

ARG ALPINE_VERSION
ARG BUILD_DATE
ARG JDK_NAME
ARG JAVA_HOME
ARG ENVSUBST_VERSION
ARG APK_MIRROR="dl-cdn.alpinelinux.org"

ENV ALPINE_VERSION=${ALPINE_VERSION} \
    BUILD_DATE=${BUILD_DATE} \
    JDK_NAME=${JDK_NAME} \
    JAVA_HOME=${JAVA_HOME} \
    ENVSUBST_VERSION=${ENVSUBST_VERSION} \
    PATH=${JAVA_HOME}/bin:${PATH} \
    CLASSPATH=.:${JAVA_HOME}/lib \
    TZ=Asia/Shanghai \
    LANG=C.UTF-8 \
    LANGUAGE=C.UTF-8 \
    LC_ALL=C.UTF-8

LABEL maintainer="tekintian <tekintian@gmail.com>" \
      name="alpine-openjdk" \
      version="${ALPINE_VERSION}-${JDK_NAME}" \
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.url="https://ai.tekin.cn/" \
      org.opencontainers.image.documentation="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="alpine-openjdk (Alpine ${ALPINE_VERSION} with OpenJDK ${JDK_NAME})" \
      org.opencontainers.image.description="Alpine ${ALPINE_VERSION} 基础镜像，集成 ${JDK_NAME}、PRC 时区和 envsubst 工具。专为运行 Java 应用程序设计，轻量级、安全、精简的 Docker 基础镜像。支持多架构，适用于各种 Java 应用场景，构建时间 ${BUILD_DATE}。" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${ALPINE_VERSION}-${JDK_NAME}" \
      org.opencontainers.image.vendor="tekintian" \
      org.opencontainers.image.base.name="ghcr.io/tekintian/alpine:${ALPINE_VERSION}-tse" \
      org.opencontainers.image.keywords="alpine,openjdk,java,jre,jdk,base-image,PRC,envsubst,tzdata,轻量级,安全,Docker,多架构"

RUN set -eux; \
	# 配置 APK 镜像源
    if [ "${APK_MIRROR:-}" != "dl-cdn.alpinelinux.org" ]; then \
        sed -i "s|\(https\?://\)[^/]*|\1${APK_MIRROR}|g" /etc/apk/repositories; \
    fi;  \
	apk update; \
	\
	# 安装 JDK/JRE 和依赖
	if [ "${ALPINE_VERSION}" = "3.3" ]; then \
	  apk add --no-cache  ${JDK_NAME}; \
	else \
	  apk add --no-cache  ${JDK_NAME} ; \
	fi && \
	\
	# 清理 JDK/JRE 文档和多余文件（只保留运行必需的文件）
	cd ${JAVA_HOME} && rm -rf ASSEMBLY_EXCEPTION LICENSE README.md release && \
	if [ -d ${JAVA_HOME}/jre ]; then \
	  cd ${JAVA_HOME}/jre && rm -rf ASSEMBLY_EXCEPTION LICENSE README.md release; \
	fi && \
	\
	# 清理
	# apk add --no-cache --virtual .build-deps \
	#     git \
	#     gcc \
	#     make \
	#     libc-dev \
	#     tzdata && \
	# cd /tmp && \
	# git clone --depth 1 --branch v${ENVSUBST_VERSION} \
	#     https://github.com/tekintian/envsubst.git && \
	# cd envsubst && \
	# make && make install && \
	# chmod +x /usr/local/bin/envsubst && \
	# mv /usr/local/bin/envsubst /usr/bin/envsubst && \
	# \
	# # 设置时区
	# mkdir -p /usr/share/zoneinfo/Asia && \
	# rm -f /etc/localtime && \
	# ln -sf /usr/share/zoneinfo/PRC /etc/localtime && \
	# ln -sf /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai && \
	# echo "Asia/Shanghai" > /etc/timezone && \
	# \
	# 清理
	# apk del --purge .build-deps
	rm -rf /var/cache/apk/* /tmp/*

# Override stop signal to stop process gracefully
STOPSIGNAL SIGQUIT
