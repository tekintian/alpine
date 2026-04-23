# Alpine SSH Server

## 📋 说明

轻量级 SSH 服务器镜像，基于 Alpine Linux 和 OpenSSH。

### 特性

- ✅ **OpenSSH Server**: 完整的 SSH 服务器功能
- ✅ **灵活配置**: 支持环境变量配置端口、认证方式
- ✅ **密码认证**: 支持密码登录（可禁用）
- ✅ **密钥认证**: 支持 SSH 公钥认证
- ✅ **Root 登录**: 可配置 root 登录权限
- ✅ **自定义端口**: 支持修改 SSH 端口
- ✅ **健康检查**: 内置服务状态监控
- ✅ **轻量级**: 基于 Alpine，镜像体积小
- ✅ **PRC 时区**: 默认中国时区配置

---

## 🚀 快速开始

### 基本用法

```bash
docker run -d \
  --name ssh-server \
  -p 2222:22 \
  -e ROOT_PASSWORD=mysecretpassword \
  tekintian/alpine:3.20-ssh
```

**连接**:
```bash
ssh root@localhost -p 2222
# 密码: mysecretpassword
```

---

### 完整示例

```bash
docker run -d \
  --name ssh-server \
  -p 2222:22 \
  -e ROOT_PASSWORD=SecurePass123 \
  -e SSH_PORT=22 \
  -e PERMIT_ROOT_LOGIN=yes \
  -e PASSWORD_AUTHENTICATION=yes \
  -v $(pwd)/authorized_keys:/root/.ssh/authorized_keys \
  tekintian/alpine:3.20-ssh
```

---

## ⚙️ 环境变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `ROOT_PASSWORD` | `root` | root 用户密码 |
| `SSH_PORT` | `22` | SSH 监听端口 |
| `PERMIT_ROOT_LOGIN` | `yes` | root 登录权限：`yes`/`no`/`without-password` |
| `PASSWORD_AUTHENTICATION` | `yes` | 密码认证：`yes`/`no` |
| `AUTHORIZED_KEYS` | - | SSH 公钥内容（多行用 `\n` 分隔） |

---

## 📖 使用场景

### 场景 1: 开发环境（密码认证）

```bash
docker run -d \
  --name dev-ssh \
  -p 2222:22 \
  -e ROOT_PASSWORD=dev123 \
  tekintian/alpine:3.20-ssh
```

**连接**:
```bash
ssh root@localhost -p 2222
```

---

### 场景 2: 生产环境（密钥认证）

```bash
# 生成密钥对（如果没有）
ssh-keygen -t ed25519 -C "your_email@example.com"

# 运行容器
docker run -d \
  --name prod-ssh \
  -p 2222:22 \
  -e PERMIT_ROOT_LOGIN=without-password \
  -e PASSWORD_AUTHENTICATION=no \
  -v ~/.ssh/id_ed25519.pub:/root/.ssh/authorized_keys \
  tekintian/alpine:3.20-ssh
```

**连接**:
```bash
ssh root@localhost -p 2222
```

---

### 场景 3: 使用环境变量配置公钥

```bash
docker run -d \
  --name ssh-server \
  -p 2222:22 \
  -e ROOT_PASSWORD=temp123 \
  -e AUTHORIZED_KEYS="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI... user@host" \
  tekintian/alpine:3.20-ssh
```

---

### 场景 4: 自定义端口

```bash
docker run -d \
  --name ssh-server \
  -p 2200:2200 \
  -e SSH_PORT=2200 \
  -e ROOT_PASSWORD=mysecret \
  tekintian/alpine:3.20-ssh
```

**连接**:
```bash
ssh root@localhost -p 2200
```

---

### 场景 5: 禁用 Root 登录

```bash
docker run -d \
  --name ssh-server \
  -p 2222:22 \
  -e PERMIT_ROOT_LOGIN=no \
  -e ROOT_PASSWORD=admin123 \
  tekintian/alpine:3.20-ssh
```

**添加普通用户**:
```bash
# 进入容器
docker exec -it ssh-server sh

# 创建用户
adduser -S appuser
passwd appuser

# 退出后连接
ssh appuser@localhost -p 2222
```

---

## 🔧 Docker Compose 示例

### 开发环境

```yaml
version: '3'
services:
  ssh-server:
    image: tekintian/alpine:3.20-ssh
    container_name: dev-ssh
    ports:
      - "2222:22"
    environment:
      - ROOT_PASSWORD=dev123
      - PERMIT_ROOT_LOGIN=yes
      - PASSWORD_AUTHENTICATION=yes
    volumes:
      - ./data:/data
    restart: unless-stopped
```

---

### 生产环境

```yaml
version: '3'
services:
  ssh-server:
    image: tekintian/alpine:3.20-ssh
    container_name: prod-ssh
    ports:
      - "2222:22"
    environment:
      - PERMIT_ROOT_LOGIN=without-password
      - PASSWORD_AUTHENTICATION=no
    volumes:
      - ./authorized_keys:/root/.ssh/authorized_keys:ro
      - ./data:/data
    restart: unless-stopped
```

---

## 🧪 测试与验证

### 1. 检查服务状态

```bash
docker logs ssh-server
```

**预期输出**:
```
🚀 Starting SSH Server...
✅ Root password set
✅ Root login: enabled
✅ Password authentication: enabled

📋 SSH Configuration:
   Port: 22
   Root Login: yes
   Password Auth: yes

💡 Usage Examples:
   SSH to container: ssh root@<container-ip> -p 22
   Default password: mysecretpassword
```

---

### 2. 测试连接

```bash
# 测试连接
ssh root@localhost -p 2222

# 或使用 sshpass（非交互式）
sshpass -p 'mysecretpassword' ssh -o StrictHostKeyChecking=no root@localhost -p 2222
```

---

### 3. 验证配置

```bash
# 查看 SSH 配置
docker exec ssh-server cat /etc/ssh/sshd_config | grep -E "Port|PermitRootLogin|PasswordAuthentication"

# 检查进程
docker exec ssh-server pgrep sshd
```

---

## 🔒 安全建议

### 1. 使用强密码

```bash
# 生成随机密码
openssl rand -base64 32

# 使用
-e ROOT_PASSWORD=$(openssl rand -base64 32)
```

---

### 2. 优先使用密钥认证

```bash
# 禁用密码认证
-e PASSWORD_AUTHENTICATION=no

# 仅允许密钥登录
-e PERMIT_ROOT_LOGIN=without-password
```

---

### 3. 限制 Root 登录

```bash
# 完全禁用 root 登录
-e PERMIT_ROOT_LOGIN=no

# 或仅允许密钥
-e PERMIT_ROOT_LOGIN=without-password
```

---

### 4. 修改默认端口

```bash
# 使用非标准端口
-p 2222:22
-e SSH_PORT=22
```

---

### 5. 使用防火墙

```bash
# UFW (Ubuntu)
sudo ufw allow 2222/tcp

# Firewalld (CentOS)
sudo firewall-cmd --permanent --add-port=2222/tcp
sudo firewall-cmd --reload
```

---

## 🔍 故障排查

### 问题 1: 连接被拒绝

**症状**: `ssh: connect to host localhost port 2222: Connection refused`

**解决方案**:
```bash
# 1. 检查容器是否运行
docker ps | grep ssh-server

# 2. 检查端口映射
docker port ssh-server

# 3. 查看日志
docker logs ssh-server

# 4. 检查防火墙
sudo ufw status
```

---

### 问题 2: 认证失败

**症状**: `Permission denied, please try again.`

**解决方案**:
```bash
# 1. 确认密码正确
docker logs ssh-server | grep "Default password"

# 2. 重置密码
docker exec ssh-server sh -c 'echo "root:newpassword" | chpasswd'

# 3. 检查认证配置
docker exec ssh-server cat /etc/ssh/sshd_config | grep PasswordAuthentication
```

---

### 问题 3: 公钥认证不工作

**症状**: 仍然要求输入密码

**解决方案**:
```bash
# 1. 检查 authorized_keys 文件
docker exec ssh-server cat /root/.ssh/authorized_keys

# 2. 检查权限
docker exec ssh-server ls -la /root/.ssh/

# 3. 确保配置正确
docker exec ssh-server cat /etc/ssh/sshd_config | grep PubkeyAuthentication
```

---

## 📊 镜像标签

```bash
tekintian/alpine:3.20-ssh
tekintian/alpine:3.19-ssh
tekintian/alpine:latest-ssh
```

---

## 🏗️ 构建镜像

```bash
cd ssh
./build.sh 3.20
```

---

## 💡 高级用法

### 1. 挂载数据卷

```bash
docker run -d \
  --name ssh-server \
  -p 2222:22 \
  -e ROOT_PASSWORD=mysecret \
  -v /host/data:/data \
  -v /host/config:/etc/myapp \
  tekintian/alpine:3.20-ssh
```

---

### 2. 与其他服务组合

```yaml
version: '3'
services:
  app:
    image: nginx:alpine
    volumes:
      - app-data:/usr/share/nginx/html
  
  ssh:
    image: tekintian/alpine:3.20-ssh
    ports:
      - "2222:22"
    environment:
      - ROOT_PASSWORD=secret
    volumes:
      - app-data:/data
    depends_on:
      - app

volumes:
  app-data:
```

---

### 3. 使用 envsubst 动态配置

```bash
docker run -d \
  --name ssh-server \
  -p 2222:22 \
  -e ROOT_PASSWORD=${DB_PASSWORD} \
  -e SSH_PORT=${SSH_PORT:-22} \
  tekintian/alpine:3.20-ssh
```

---

## 📝 技术细节

### SSH 主机密钥

容器启动时自动生成 SSH 主机密钥：
- `/etc/ssh/ssh_host_rsa_key`
- `/etc/ssh/ssh_host_ecdsa_key`
- `/etc/ssh/ssh_host_ed25519_key`

**持久化**（可选）:
```bash
docker run -d \
  -v ./ssh-keys:/etc/ssh \
  tekintian/alpine:3.20-ssh
```

---

### OpenRC

使用 OpenRC 作为 init 系统，管理 SSH 服务。

---

## 📚 相关资源

- [OpenSSH 官方文档](https://www.openssh.com/manual.html)
- [SSH 最佳实践](https://www.ssh.com/academy/ssh/best-practices)
- [Alpine Linux](https://alpinelinux.org/)

---

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

---

## 📄 许可证

MIT License
