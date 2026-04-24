ARG ALPINE_VERSION=3.23
FROM ghcr.io/tekintian/alpine:${ALPINE_VERSION}-tse AS alpine

ARG ALPINE_VERSION
ARG BUILD_DATE="2022-11-28T19:54:36"
ARG JDK_NAME="openjdk17-jre-base"
ARG JAVA_HOME="/usr/lib/jvm/java-17-openjdk"
ARG APK_MIRROR="dl-cdn.alpinelinux.org"

# ENV SET
ENV APK_MIRROR=${APK_MIRROR} \
    JAVA_HOME="${JAVA_HOME}"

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
	apk add --no-cache --virtual .build-deps \
	    wget \
	    unzip \
	;\
	cd /tmp/ ;\
	\
	# alpine 3.3中没有tini
	if [ "${ALPINE_VERSION}" = "3.3" ]; then \
	  apk add --no-cache  ${JDK_NAME} bash ;\
	else \
	  apk add --no-cache  ${JDK_NAME} bash ;\
	fi;\
	\
	# 清理 JDK/JRE 文档和多余文件（只保留运行必需的文件）
	cd $JAVA_HOME && rm -rf ASSEMBLY_EXCEPTION LICENSE README.md release && \
	if [ -d ${JAVA_HOME}/jre ]; then \
	  cd ${JAVA_HOME}/jre && rm -rf ASSEMBLY_EXCEPTION LICENSE README.md release; \
	fi && \
	cd /tmp; \
	rm -rf /var/cache/apk/* ;\
	apk del --purge .build-deps; \
	rm -rf /tmp/*

# Override stop signal to stop process gracefully
STOPSIGNAL SIGQUIT

ENV PATH=${JAVA_HOME}/bin:${PATH}
# 注意这里是JDK11+版本，所以加载的是仅是 lib
ENV CLASSPATH=.:$JAVA_HOME/lib:$CLASSPATH;