# Alpine NFS Server

## 📋 说明

轻量级、高性能的 NFSv4 服务器镜像，基于 Alpine Linux 构建。

### 特性

- ✅ **NFSv4 支持**：仅支持 NFSv4，更安全、更高效
- ✅ **多共享目录**：支持配置多个共享目录
- ✅ **灵活访问控制**：支持 IP/网段白名单
- ✅ **读写权限控制**：可配置只读或读写模式
- ✅ **优雅停止**：支持 Docker stop 信号处理
- ✅ **健康检查**：内置服务状态监控
- ✅ **自动重启**：服务异常时自动退出，由 Docker 重启
- ✅ **轻量级**：基于 Alpine，镜像体积小

---

## ⚠️ 重要说明

### Docker for Mac/Windows 限制

**NFS 内核模块支持**：
- NFS 服务器需要 Linux 内核的 NFS 模块支持
- **Docker for Mac/Windows 不支持 NFS 服务器功能**（因为使用虚拟机）
- 在 Mac/Windows 上运行时，`rpc.nfsd` 将无法启动

**解决方案**：
1. **使用 Linux 主机**：在真正的 Linux 系统上运行
2. **使用 Linux VM**：在 Linux 虚拟机中运行容器
3. **仅用于测试**：Mac/Windows 上可以构建镜像，但无法实际提供 NFS 服务

### Linux 主机要求

在 Linux 主机上运行时，需要使用特权模式或特定 capabilities：

```bash
# 方式 1: 特权模式（推荐）
docker run -d --privileged \
  -p 2049:2049 \
  -v /data/nfs:/exports \
  -e SHARED_DIRECTORY=/exports \
  tekintian/alpine-nfs-server:3.20

# 方式 2: 最小权限
docker run -d \
  --cap-add SYS_ADMIN \
  --cap-add DAC_READ_SEARCH \
  -p 2049:2049 \
  -v /data/nfs:/exports \
  -e SHARED_DIRECTORY=/exports \
  tekintian/alpine-nfs-server:3.20
```

---

## 🚀 快速开始

### 基本用法

```bash
docker run -d \
  --name nfs-server \
  -p 2049:2049 \
  -v /path/to/share:/exports \
  -e SHARED_DIRECTORY=/exports \
  tekintian/alpine-nfs-server:3.20
```

---

### 完整示例

```bash
docker run -d \
  --name nfs-server \
  --privileged \
  -p 2049:2049/tcp \
  -p 2049:2049/udp \
  -v /data/nfs:/exports \
  -e SHARED_DIRECTORY=/exports \
  -e PERMITTED=192.168.1.0/24 \
  -e READ_ONLY=rw \
  -e SYNC=async \
  tekintian/alpine-nfs-server:3.20
```

---

## ⚙️ 环境变量

| 变量名 | 默认值 | 说明 |
|--------|--------|------|
| `SHARED_DIRECTORY` | `/exports` | **必需**。主共享目录路径 |
| `PERMITTED` | `*` | 允许访问的客户端（IP/网段），`*` 表示所有 |
| `READ_ONLY` | `rw` | 访问模式：`rw`（读写）或 `ro`（只读） |
| `SYNC` | `async` | 同步模式：`sync`（立即写入磁盘）或 `async`（异步） |
| `SHARED_DIRECTORY_2` | - | 第二个共享目录（必须是主目录的子目录） |
| `SHARED_DIRECTORY_3` | - | 第三个共享目录（必须是主目录的子目录） |

---

## 📖 使用场景

### 场景 1: 单个共享目录（所有客户端可读写）

```bash
docker run -d \
  --name nfs-server \
  -p 2049:2049 \
  -v /data/share:/exports \
  -e SHARED_DIRECTORY=/exports \
  tekintian/alpine-nfs-server:3.20
```

**客户端挂载**:
```bash
sudo mount -t nfs4 <server-ip>:/ /mnt/nfs
```

---

### 场景 2: 限制特定网段访问

```bash
docker run -d \
  --name nfs-server \
  -p 2049:2049 \
  -v /data/share:/exports \
  -e SHARED_DIRECTORY=/exports \
  -e PERMITTED=192.168.1.0/24 \
  tekintian/alpine-nfs-server:3.20
```

---

### 场景 3: 只读共享

```bash
docker run -d \
  --name nfs-server \
  -p 2049:2049 \
  -v /data/read-only:/exports \
  -e SHARED_DIRECTORY=/exports \
  -e READ_ONLY=ro \
  tekintian/alpine-nfs-server:3.20
```

---

### 场景 4: 多共享目录

```bash
docker run -d \
  --name nfs-server \
  -p 2049:2049 \
  -v /data/main:/exports \
  -v /data/subdir1:/exports/subdir1 \
  -v /data/subdir2:/exports/subdir2 \
  -e SHARED_DIRECTORY=/exports \
  -e SHARED_DIRECTORY_2=/exports/subdir1 \
  -e SHARED_DIRECTORY_3=/exports/subdir2 \
  tekintian/alpine-nfs-server:3.20
```

**客户端挂载**:
```bash
# 挂载根目录
sudo mount -t nfs4 <server-ip>:/ /mnt/nfs

# 挂载子目录
sudo mount -t nfs4 <server-ip>:/subdir1 /mnt/nfs1
sudo mount -t nfs4 <server-ip>:/subdir2 /mnt/nfs2
```

---

### 场景 5: 生产环境（同步写入 + 限制访问）

```bash
docker run -d \
  --name nfs-server \
  --privileged \
  -p 2049:2049 \
  -v /data/production:/exports \
  -e SHARED_DIRECTORY=/exports \
  -e PERMITTED=10.0.0.0/8 \
  -e READ_ONLY=rw \
  -e SYNC=sync \
  tekintian/alpine-nfs-server:3.20
```

---

## 🔧 Docker Compose 示例

```yaml
version: '3'
services:
  nfs-server:
    image: tekintian/alpine-nfs-server:3.20
    container_name: nfs-server
    privileged: true
    ports:
      - "2049:2049/tcp"
      - "2049:2049/udp"
    volumes:
      - /data/nfs:/exports
      - /data/nfs/subdir1:/exports/subdir1
    environment:
      - SHARED_DIRECTORY=/exports
      - SHARED_DIRECTORY_2=/exports/subdir1
      - PERMITTED=192.168.1.0/24
      - READ_ONLY=rw
      - SYNC=async
    restart: unless-stopped
```

---

## 🧪 测试与验证

### 1. 检查服务状态

```bash
docker logs nfs-server
```

**预期输出**:
```
📋 NFS Configuration:
   Shared Directory: /exports
   Permitted Clients: *
   Access Mode: rw
   Sync Mode: async

🚀 Starting NFS server...
   Starting rpcbind...
   Starting rpc.nfsd (NFSv4 only)...
   Exporting file systems...
   Starting rpc.mountd...
✅ NFS server started successfully!

📊 Service Status:
   rpcbind: ✅ running
   rpc.nfsd: ✅ running
   rpc.mountd: ✅ running
```

---

### 2. 查看导出的文件系统

```bash
showmount -e <server-ip>
```

**预期输出**:
```
Exports list on <server-ip>:
/exports                       *
```

---

### 3. 从客户端挂载

```bash
# 创建挂载点
sudo mkdir -p /mnt/nfs

# 挂载
sudo mount -t nfs4 <server-ip>:/ /mnt/nfs

# 验证
df -h /mnt/nfs
ls -la /mnt/nfs
```

---

### 4. 测试读写

```bash
# 写入测试文件
echo "Hello NFS" > /mnt/nfs/test.txt

# 读取验证
cat /mnt/nfs/test.txt

# 清理
rm /mnt/nfs/test.txt
```

---

## 🔍 故障排查

### 问题 1: 无法挂载

**症状**: `mount.nfs4: Connection timed out`

**解决方案**:
```bash
# 1. 检查防火墙
sudo ufw allow 2049/tcp
sudo ufw allow 2049/udp

# 2. 检查服务状态
docker logs nfs-server

# 3. 验证端口
netstat -tuln | grep 2049
```

---

### 问题 2: 权限被拒绝

**症状**: `Permission denied`

**解决方案**:
```bash
# 1. 检查 PERMITTED 设置
docker exec nfs-server cat /etc/exports

# 2. 确保客户端 IP 在允许范围内
# 3. 检查文件系统权限
chmod 777 /data/nfs
```

---

### 问题 3: rpc.nfsd 显示为 stopped

**症状**: `rpc.nfsd: ❌ stopped`

**原因**: 
- **Docker for Mac/Windows**: 不支持 NFS 内核模块，`rpc.nfsd` 无法启动（预期行为）
- **Linux 主机**: 缺少必要的权限或文件系统挂载

**解决方案**:
```bash
# Mac/Windows: 这是预期行为，NFS 服务器无法在此平台运行
# 请使用 Linux 主机或 Linux VM

# Linux: 使用特权模式
 docker run -d --privileged ...

# 或者添加 capabilities
docker run -d --cap-add SYS_ADMIN --cap-add DAC_READ_SEARCH ...
```

---

### 问题 4: 服务启动失败

**症状**: 容器不断重启

**解决方案**:
```bash
# 查看详细日志
docker logs nfs-server

# 检查必需的环境变量
docker inspect nfs-server | grep SHARED_DIRECTORY

# 确保使用了 --privileged 或正确的 capabilities
docker run --privileged ...
```

---

## 📊 性能优化

### 1. 使用同步写入（数据安全优先）

```bash
-e SYNC=sync
```

**优点**: 数据立即写入磁盘，更安全  
**缺点**: 性能较低

---

### 2. 使用异步写入（性能优先）

```bash
-e SYNC=async
```

**优点**: 性能更高  
**缺点**: 断电可能丢失数据

---

### 3. 调整 NFS 参数（高级）

编辑 `/etc/exports` 添加更多选项：
```
/exports *(rw,sync,no_subtree_check,no_root_squash,insecure)
```

---

## 🔒 安全建议

1. **限制访问 IP**：不要使用 `PERMITTED=*`，指定具体网段
2. **使用只读模式**：如果不需要写入，设置 `READ_ONLY=ro`
3. **启用防火墙**：仅允许信任的 IP 访问 2049 端口
4. **定期备份**：重要数据定期备份
5. **监控日志**：定期检查容器日志

---

## 🏷️ 镜像标签

```bash
tekintian/alpine-nfs-server:3.20
tekintian/alpine-nfs-server:3.19
tekintian/alpine-nfs-server:latest
```

---

## 🛠️ 构建镜像

```bash
cd nfs
./build.sh 3.20
```

---

## 📝 技术细节

### NFSv4 vs NFSv3

| 特性 | NFSv4 | NFSv3 |
|------|-------|-------|
| **端口** | 单一端口 (2049) | 多个端口 |
| **安全性** | 更强（集成 Kerberos） | 较弱 |
| **性能** | 更好 | 一般 |
| **防火墙** | 简单 | 复杂 |

本镜像**仅支持 NFSv4**，提供更安全和简化的部署体验。

---

### 进程说明

- **rpcbind**: 端口映射服务（必需）
- **rpc.nfsd**: NFS 守护进程
- **rpc.mountd**: 挂载守护进程

---

## 📚 相关资源

- [NFS 官方文档](https://wiki.archlinux.org/title/NFS)
- [Docker 网络](https://docs.docker.com/network/)
- [Alpine Linux](https://alpinelinux.org/)

---

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

---

## 📄 许可证

MIT License
