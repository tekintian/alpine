#!/bin/sh
# NFS Server for Alpine Linux
# 提供高性能的 NFSv4 服务器功能
# @author tekintian <tekintian@gmail.com>

set -eu

# 优雅停止函数
stop() {
    echo "🛑 SIGTERM caught, terminating NFS server..."
    /usr/sbin/exportfs -uav 2>/dev/null || true
    /usr/sbin/rpc.nfsd 0 2>/dev/null || true
    
    # 终止所有 NFS 相关进程
    for pid in $(pidof rpc.nfsd rpc.mountd rpcbind); do
        kill -TERM "$pid" 2>/dev/null || true
    done
    
    echo "✅ NFS server terminated."
    exit 0
}

# 捕获信号
trap "stop" SIGTERM SIGINT

# 验证必需的环境变量
if [ -z "${SHARED_DIRECTORY}" ]; then
    echo "❌ Error: SHARED_DIRECTORY environment variable is required"
    echo "   Example: docker run -e SHARED_DIRECTORY=/exports ..."
    exit 1
fi

# 创建共享目录（如果不存在）
mkdir -p "${SHARED_DIRECTORY}"

# 在特权模式下挂载 tmpfs 以支持 NFS export
if [ -w /proc ]; then
    mount -t tmpfs tmpfs "${SHARED_DIRECTORY}" 2>/dev/null || true
fi

# 生成 /etc/exports 配置
echo "# NFS Exports Configuration" > /etc/exports
echo "# Generated at $(date)" >> /etc/exports
echo "" >> /etc/exports

# 主共享目录（NFSv4 根）
PERMITTED="${PERMITTED:-*}"
READ_ONLY="${READ_ONLY:-rw}"
SYNC="${SYNC:-async}"

echo "${SHARED_DIRECTORY} ${PERMITTED}(${READ_ONLY},fsid=0,${SYNC},no_subtree_check,no_auth_nlm,insecure,no_root_squash)" >> /etc/exports

# 支持额外的共享目录（必须是主目录的子目录）
if [ -n "${SHARED_DIRECTORY_2:-}" ]; then
    echo "${SHARED_DIRECTORY_2} ${PERMITTED}(${READ_ONLY},${SYNC},no_subtree_check,no_auth_nlm,insecure,no_root_squash)" >> /etc/exports
fi

if [ -n "${SHARED_DIRECTORY_3:-}" ]; then
    echo "${SHARED_DIRECTORY_3} ${PERMITTED}(${READ_ONLY},${SYNC},no_subtree_check,no_auth_nlm,insecure,no_root_squash)" >> /etc/exports
fi

echo "📋 NFS Configuration:"
echo "   Shared Directory: ${SHARED_DIRECTORY}"
echo "   Permitted Clients: ${PERMITTED}"
echo "   Access Mode: ${READ_ONLY}"
echo "   Sync Mode: ${SYNC}"
echo ""
echo "📄 /etc/exports content:"
cat /etc/exports
echo ""

# 启动 NFS 服务
echo "🚀 Starting NFS server..."

# 挂载必要的文件系统
echo "   Mounting required filesystems..."
if ! mount -t nfsd nfsd /proc/fs/nfsd 2>/dev/null; then
    echo "   ⚠️  Warning: Could not mount /proc/fs/nfsd"
    echo "   This is expected in Docker for Mac/Windows."
    echo "   NFS server may not function correctly."
    echo "   Please use Linux host or --privileged mode."
fi
mount -t rpc_pipefs rpc_pipefs /var/lib/nfs/rpc_pipefs 2>/dev/null || true

# 启动 rpcbind（必需）
echo "   Starting rpcbind..."
/sbin/rpcbind -w

# 启动 NFS 守护进程（仅 NFSv4）
echo "   Starting rpc.nfsd (NFSv4 only)..."
/usr/sbin/rpc.nfsd 8

# 导出文件系统
echo "   Exporting file systems..."
if /usr/sbin/exportfs -rv; then
    /usr/sbin/exportfs
else
    echo "❌ Export validation failed!"
    exit 1
fi

# 启动 mountd
echo "   Starting rpc.mountd..."
/usr/sbin/rpc.mountd &

# 等待服务启动
sleep 3

# 验证服务是否正常运行
if pidof rpc.mountd > /dev/null 2>&1; then
    echo "✅ NFS server started successfully!"
    echo ""
    echo "📊 Service Status:"
    echo "   rpcbind: $(pidof rpcbind > /dev/null && echo '✅ running' || echo '❌ stopped')"
    # rpc.nfsd 启动后成为内核线程，无法通过 pidof 检测
    # 检查 /proc/fs/nfsd 是否存在来判断 nfsd 是否运行
    if [ -d /proc/fs/nfsd ]; then
        echo "   rpc.nfsd: ✅ running (kernel thread)"
    else
        echo "   rpc.nfsd: ❌ stopped"
    fi
    echo "   rpc.mountd: $(pidof rpc.mountd > /dev/null && echo '✅ running' || echo '❌ stopped')"
else
    echo "❌ NFS server failed to start!"
    exit 1
fi

echo ""
echo "💡 Usage Examples:"
echo "   Mount from client: mount -t nfs4 <server-ip>:/${SHARED_DIRECTORY} /mnt"
echo "   Check exports: showmount -e <server-ip>"
echo ""

# 主循环 - 监控服务状态
while true; do
    # 检查关键进程是否仍在运行
    if ! pidof rpc.mountd > /dev/null 2>&1; then
        echo "⚠️  NFS server has stopped unexpectedly!"
        echo "   Exiting so Docker can restart the container..."
        exit 1
    fi
    
    sleep 1
done
