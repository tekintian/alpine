ARG ALPINE_VERSION=latest
FROM alpine:${ALPINE_VERSION} AS alpine

ARG ALPINE_VERSION="latest" \
    SRC_URL="http://docker.lan.yunnan.ws" \
    BUILD_DATE="2022-11-28T19:54:36" \
    JDK_NAME="openjdk8-jre-base" \
    JAVA_HOME="/usr/lib/jvm/java-1.8-openjdk" \
    APK_MIRROR="mirrors.aliyun.com"

LABEL maintainer="TekinTian tekintian@gmail.com" \
      name="openjdk" \
      version="${JDK_NAME}" \
      description="${JDK_NAME} with Alpine ${ALPINE_VERSION} linux Docker images" \
      url="http://ai.tekin.cn" \
      build.date="$BUILD_DATE" \
      repo.url="https://hub.docker.com/r/tekintian/alpine-openjdk"

# ENV SET
ENV APK_MIRROR=${APK_MIRROR} \
    JAVA_HOME="${JAVA_HOME}"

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
	  apk add --no-cache libintl ${JDK_NAME} su-exec bash ;\
	else \
	  apk add --no-cache libintl ${JDK_NAME} tini su-exec bash ;\
	fi;\
	\
	#tiny jdk and jre dir
	cd $JAVA_HOME && rm -rf ASSEMBLY_EXCEPTION LICENSE THIRD_PARTY_README && \
	if [ -d $JAVA_HOME/jre ]; then \
	  cd $JAVA_HOME/jre && rm -rf ASSEMBLY_EXCEPTION LICENSE THIRD_PARTY_README; \
	fi && \
	cd /tmp; \
	\
	wget -O /usr/bin/envsubst "${SRC_URL}/envsubst";\
	chmod +x /usr/bin/envsubst ; \
	\
	wget http://docker.lan.yunnan.ws/zoneinfo.zip -O zoneinfo.zip;\
	mkdir -p /usr/share ;\
	unzip -d /usr/share/ zoneinfo.zip ;\
	rm -rf /etc/localtime ;\
	mkdir -p /usr/share/zoneinfo/Asia ;\
	ln -sf /usr/share/zoneinfo/PRC /etc/localtime ;\
	ln -sf /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai ;\
	echo "Asia/Shanghai" >  /etc/timezone ;\
	rm -rf /var/cache/apk/* ;\
	apk del --purge .build-deps; \
	rm -rf /tmp/*

# Override stop signal to stop process gracefully
STOPSIGNAL SIGQUIT

ENV PATH=${JAVA_HOME}/bin:${PATH}
# 注意这里是JDK，所以加载的是 dt.jar  tools.jar
ENV CLASSPATH=.:$JAVA_HOME/lib/dt.jar:$JAVA_HOME/lib/tools.jar:$JAVA_HOME/lib:$CLASSPATH;
