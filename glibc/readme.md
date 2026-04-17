# Alpine Glibc Jdk Base runtime


目前glibc只支持 3.14以下版本，以上版本暂时不支持glibc的安装

~~~sh
# alpine运行java必备的glibc
wget -O glibc-${GLIBC_VERSION}.apk ${SRC_URL}/java/glibc/${GLIBC_VERSION}/glibc-${GLIBC_VERSION}.apk  --no-check-certificate; \
wget -O glibc-bin-${GLIBC_VERSION}.apk ${SRC_URL}/java/glibc/${GLIBC_VERSION}/glibc-bin-${GLIBC_VERSION}.apk  --no-check-certificate; \

# i18n
# 
wget -O glibc-${GLIBC_VERSION}.apk ${SRC_URL}/java/glibc/${GLIBC_VERSION}/glibc-${GLIBC_VERSION}.apk  --no-check-certificate; \
	wget -O glibc-bin-${GLIBC_VERSION}.apk ${SRC_URL}/java/glibc/${GLIBC_VERSION}/glibc-bin-${GLIBC_VERSION}.apk  --no-check-certificate; \
	wget -O glibc-i18n-${GLIBC_VERSION}.apk ${SRC_URL}/java/glibc/${GLIBC_VERSION}/glibc-i18n-${GLIBC_VERSION}.apk  --no-check-certificate; \


# GITHUB下载地址
	wget -O glibc-${GLIBC_VERSION}.apk ${GITHUB_MIRROR}https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-${GLIBC_VERSION}.apk --no-check-certificate; \
	wget -O glibc-bin-${GLIBC_VERSION}.apk ${GITHUB_MIRROR}https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-bin-${GLIBC_VERSION}.apk --no-check-certificate; \
	\





wget -O glibc-${GLIBC_VERSION}.apk ${GITHUB_MIRROR}https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-${GLIBC_VERSION}.apk  --no-check-certificate; \
	wget -O glibc-bin-${GLIBC_VERSION}.apk ${GITHUB_MIRROR}https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-bin-${GLIBC_VERSION}.apk --no-check-certificate; \
	wget -O glibc-i18n-${GLIBC_VERSION}.apk ${GITHUB_MIRROR}https://github.com/sgerrand/alpine-pkg-glibc/releases/download/${GLIBC_VERSION}/glibc-i18n-${GLIBC_VERSION}.apk --no-check-certificate; \



https://github.com/sgerrand/alpine-pkg-glibc/releases/download/2.35-r0/glibc-2.35-r0.apk
https://github.com/sgerrand/alpine-pkg-glibc/releases/download/2.35-r0/glibc-bin-2.35-r0.apk
https://github.com/sgerrand/alpine-pkg-glibc/releases/download/2.35-r0/glibc-i18n-2.35-r0.apk


https://github.com/sgerrand/alpine-pkg-glibc/releases/download/2.35-r0/glibc-2.35-r0.apk
https://github.com/sgerrand/alpine-pkg-glibc/releases/download/2.35-r0/glibc-bin-2.35-r0.apk
https://github.com/sgerrand/alpine-pkg-glibc/releases/download/2.35-r0/glibc-i18n-2.35-r0.apk
https://github.com/sgerrand/alpine-pkg-glibc/releases/download/2.35-r0/glibc-dev-2.35-r0.apk


~~~