ARG VERSION=latest
FROM alpine:${VERSION} AS alpine

ARG VERSION="latest" \
    SRC_URL="http://docker.lan.yunnan.ws" \
    BUILD_DATE="2022-11-28T19:54:36" \
    JDK_NAME="openjdk17-jre-headless" \
    JAVA_HOME="/usr/lib/jvm/java-17-openjdk" \
    APK_MIRROR="mirrors.aliyun.com"

LABEL maintainer="TekinTian tekintian@gmail.com" \
      name="openjdk" \
      version="${JDK_NAME}" \
      description="${JDK_NAME} with Alpine ${VERSION} linux Docker images" \
      url="http://dev.tekin.cn" \
      build.date="$BUILD_DATE" \
      repo.url="https://hub.docker.com/r/tekintian/alpine-openjdk"

# ENV SET
ENV APK_MIRROR=${APK_MIRROR} \
    JAVA_HOME="${JAVA_HOME}"

RUN set -eux; \
	sed -i -e "s/dl-cdn.alpinelinux.org/${APK_MIRROR}/" /etc/apk/repositories ;\
	apk add --no-cache --virtual .build-deps \
	    wget \
	    unzip \
	;\
	cd /tmp/ ;\
	\
	# alpine 3.3中没有tini
	if [ "${VERSION}" = "3.3" ]; then \
	  apk add --no-cache libintl ${JDK_NAME} su-exec ;\
	else \
	  apk add --no-cache libintl ${JDK_NAME} tini su-exec ;\
	fi;\
	\
	#tiny 
	cd $JAVA_HOME && rm -rf ASSEMBLY_EXCEPTION  README LICENSE ; \
	cd $JAVA_HOME/jre && rm -rf ASSEMBLY_EXCEPTION  README LICENSE ; \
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
	ln -s /usr/share/zoneinfo/PRC /etc/localtime ;\
	ln -s /usr/share/zoneinfo/PRC /usr/share/zoneinfo/Asia/Shanghai ;\
	echo "Asia/Shanghai" >  /etc/timezone ;\
	rm -rf /var/cache/apk/* ;\
	apk del --purge .build-deps; \
	rm -rf /tmp/*

# Override stop signal to stop process gracefully
STOPSIGNAL SIGQUIT

ENV PATH=${JAVA_HOME}/bin:${PATH}
# 注意这里是JDK11+版本，所以加载的是仅是 lib
ENV CLASSPATH=.:$JAVA_HOME/lib:$CLASSPATH;
