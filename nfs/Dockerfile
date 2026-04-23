# NFS Server for Alpine Linux
# 提供高性能的 NFSv4 服务器，支持多共享目录和灵活配置
# @author tekintian <tekintian@gmail.com>

ARG ALPINE_VERSION="3.20"
ARG BUILD_DATE="2026-01-01T00:00:00Z"

FROM ghcr.io/tekintian/alpine:${ALPINE_VERSION}

ARG ALPINE_VERSION
ARG BUILD_DATE

ENV ALPINE_VERSION=${ALPINE_VERSION} \
    BUILD_DATE=${BUILD_DATE} \
    TZ=Asia/Shanghai \
    SHARED_DIRECTORY=/exports \
    PERMITTED=* \
    READ_ONLY=rw \
    SYNC=async

LABEL maintainer="tekintian <tekintian@gmail.com>" \
      name="alpine-nfs-server" \
      version="${ALPINE_VERSION}" \
      org.opencontainers.image.authors="tekintian <tekintian@gmail.com>" \
      org.opencontainers.image.source="https://github.com/tekintian/alpine" \
      org.opencontainers.image.url="https://ai.tekin.cn/" \
      org.opencontainers.image.documentation="https://github.com/tekintian/alpine" \
      org.opencontainers.image.title="alpine-nfs-server (Alpine ${ALPINE_VERSION} with NFSv4)" \
      org.opencontainers.image.description="Alpine ${ALPINE_VERSION} 基础镜像，集成 NFSv4 服务器。轻量级、高性能的网络文件系统服务，支持多共享目录、灵活的访问控制和自动故障恢复。构建时间 ${BUILD_DATE}。" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${ALPINE_VERSION}" \
      org.opencontainers.image.vendor="tekintian" \
      org.opencontainers.image.base.name="alpine:${ALPINE_VERSION}" \
      org.opencontainers.image.keywords="alpine,nfs,nfs4,nfs-server,file-sharing,网络文件系统,轻量级,安全,Docker,多架构"

# 安装 NFS 相关软件包
RUN apk add --no-cache \
        nfs-utils \
        bash \
        iproute2 \
        procps && \
    # 清理不需要的系统命令
    rm -f /sbin/halt /sbin/poweroff /sbin/reboot && \
    # 创建必需的目录
    mkdir -p /var/lib/nfs/rpc_pipefs \
             /var/lib/nfs/v4recovery \
             /exports && \
    # 配置 fstab
    echo "rpc_pipefs    /var/lib/nfs/rpc_pipefs   rpc_pipefs  defaults  0  0" >> /etc/fstab && \
    echo "nfsd          /proc/fs/nfsd             nfsd        defaults  0  0" >> /etc/fstab && \
    # 清理缓存
    rm -rf /var/cache/apk/*

# 复制启动脚本
COPY nfsd.sh /usr/bin/nfsd.sh
RUN chmod +x /usr/bin/nfsd.sh

# 暴露 NFS 端口
# NFSv4 只需要 2049 端口
EXPOSE 2049/tcp 2049/udp

# 健康检查
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD pidof rpc.mountd > /dev/null 2>&1 || exit 1

# 使用启动脚本作为入口点
ENTRYPOINT ["/usr/bin/nfsd.sh"]