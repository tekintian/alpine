FROM tekintian/alpine:3.6

LABEL org.opencontainers.image.authors="Tekin<tekintian@gmail.com>" \
      org.opencontainers.image.description="dnsutils with Small. Simple. Secure and fast alpine linux. include dntutils , dnsmasq, curl and net tools" \
      org.opencontainers.image.ref.name="dnsutils" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="dnsutils with alpine docker images" \
      org.opencontainers.image.vendor="tekintian" \
      org.opencontainers.image.version="1.0"

RUN set -eux; \
	# sed -r -i -e "s|([a-zA-Z0-9\-]+)\.([^\/]+)\.([a-z]{2,})|${APK_MIRROR}|g" /etc/apk/repositories;\
	cd /tmp/ ;\
	\
	apk add --no-cache bash bind-tools drill netcat-openbsd dnsmasq net-tools curl;\
	\
	rm -rf /var/cache/apk/* ;\
	rm -rf /tmp/*