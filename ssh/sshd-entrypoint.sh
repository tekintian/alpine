#!/bin/bash
# SSH Server 启动脚本
# 配置并启动 OpenSSH 服务器
# @author tekintian <tekintian@gmail.com>

set -e

echo "🚀 Starting SSH Server..."

# 设置 root 密码
if [ -n "${ROOT_PASSWORD}" ]; then
    echo "root:${ROOT_PASSWORD}" | chpasswd
    echo "✅ Root password set"
else
    echo "⚠️  Warning: ROOT_PASSWORD not set, using default"
fi

# 配置 SSH
SSHD_CONFIG="/etc/ssh/sshd_config"

# 设置端口
if [ -n "${SSH_PORT}" ] && [ "${SSH_PORT}" != "22" ]; then
    sed -i "s/^#Port 22/Port ${SSH_PORT}/" ${SSHD_CONFIG}
    sed -i "s/^Port 22/Port ${SSH_PORT}/" ${SSHD_CONFIG}
    echo "✅ SSH Port: ${SSH_PORT}"
fi

# 配置 root 登录
if [ "${PERMIT_ROOT_LOGIN}" = "no" ]; then
    sed -i 's/^#PermitRootLogin.*/PermitRootLogin no/' ${SSHD_CONFIG}
    echo "✅ Root login: disabled"
elif [ "${PERMIT_ROOT_LOGIN}" = "without-password" ]; then
    sed -i 's/^#PermitRootLogin.*/PermitRootLogin without-password/' ${SSHD_CONFIG}
    echo "✅ Root login: key-only"
else
    sed -i 's/^#PermitRootLogin.*/PermitRootLogin yes/' ${SSHD_CONFIG}
    echo "✅ Root login: enabled"
fi

# 配置密码认证
if [ "${PASSWORD_AUTHENTICATION}" = "no" ]; then
    sed -i 's/^#PasswordAuthentication.*/PasswordAuthentication no/' ${SSHD_CONFIG}
    echo "✅ Password authentication: disabled"
else
    sed -i 's/^#PasswordAuthentication.*/PasswordAuthentication yes/' ${SSHD_CONFIG}
    echo "✅ Password authentication: enabled"
fi

# 显示配置信息
echo ""
echo "📋 SSH Configuration:"
echo "   Port: ${SSH_PORT:-22}"
echo "   Root Login: ${PERMIT_ROOT_LOGIN:-yes}"
echo "   Password Auth: ${PASSWORD_AUTHENTICATION:-yes}"
echo ""

# 确保必要的目录存在
mkdir -p /var/run/sshd
mkdir -p /root/.ssh
chmod 700 /root/.ssh

# 如果提供了公钥，添加到 authorized_keys
if [ -n "${AUTHORIZED_KEYS}" ]; then
    echo "${AUTHORIZED_KEYS}" > /root/.ssh/authorized_keys
    chmod 600 /root/.ssh/authorized_keys
    echo "✅ Authorized keys configured"
fi

# 如果挂载了公钥文件
if [ -f /root/.ssh/authorized_keys ] && [ ! -s /root/.ssh/authorized_keys ]; then
    echo "⚠️  Warning: authorized_keys file is empty"
fi

echo ""
echo "💡 Usage Examples:"
echo "   SSH to container: ssh root@<container-ip> -p ${SSH_PORT:-22}"
echo "   Default password: ${ROOT_PASSWORD:-root}"
echo ""

# 执行传入的命令（通常是 sshd -D）
exec "$@"
