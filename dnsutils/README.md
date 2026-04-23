# Alpine DNS Utilities

## 📋 说明

轻量级 DNS 和网络诊断工具镜像，基于 Alpine Linux。

### 特性

- ✅ **DNS 工具**: dig、nslookup、drill、host
- ✅ **DNS 服务器**: dnsmasq（轻量级 DNS 缓存/转发服务器）
- ✅ **网络工具**: curl、netcat (nc)、netstat、ip
- ✅ **Shell**: bash（比 sh 更友好）
- ✅ **PRC 时区**: 默认中国时区配置
- ✅ **UTF-8**: 完整的 UTF-8 语言环境
- ✅ **轻量级**: 基于 Alpine，最小化镜像体积
- ✅ **多用途**: DNS 测试、网络调试、故障排查

---

## 🛠️ 包含的工具

### DNS 工具

| 工具 | 用途 | 示例 |
|------|------|------|
| **dig** | DNS 查询（功能最强） | `dig example.com` |
| **nslookup** | DNS 查询（交互式） | `nslookup example.com` |
| **drill** | DNS 查询（轻量级） | `drill example.com` |
| **host** | DNS 查询（简单） | `host example.com` |

---

### 网络工具

| 工具 | 用途 | 示例 |
|------|------|------|
| **curl** | HTTP/HTTPS 客户端 | `curl https://example.com` |
| **nc** | 网络调试（netcat） | `nc -zv host port` |
| **netstat** | 网络连接查看 | `netstat -tlnp` |
| **ip** | 网络配置（iproute2） | `ip addr show` |
| **ping** | 网络连通性测试 | `ping example.com` |
| **traceroute** | 路由追踪 | `traceroute example.com` |

---

### DNS 服务器

| 工具 | 用途 |
|------|------|
| **dnsmasq** | 轻量级 DNS 缓存/转发/DHCP 服务器 |

---

## 🚀 快速开始

### 基本用法

```bash
# 交互式 shell
docker run -it tekintian/alpine:3.20-dnsutils
```

---

### DNS 查询

```bash
# 使用 dig
docker run --rm tekintian/alpine:3.20-dnsutils dig example.com

# 使用 nslookup
docker run --rm tekintian/alpine:3.20-dnsutils nslookup example.com

# 使用 drill
docker run --rm tekintian/alpine:3.20-dnsutils drill example.com

# 指定 DNS 服务器
docker run --rm tekintian/alpine:3.20-dnsutils dig @8.8.8.8 example.com
```

---

### 网络测试

```bash
# HTTP 请求
docker run --rm tekintian/alpine:3.20-dnsutils curl https://example.com

# 端口扫描
docker run --rm tekintian/alpine:3.20-dnsutils nc -zv example.com 80

# Ping 测试
docker run --rm tekintian/alpine:3.20-dnsutils ping -c 4 example.com

# 路由追踪
docker run --rm tekintian/alpine:3.20-dnsutils traceroute example.com
```

---

## 💡 使用场景

### 场景 1: DNS 问题排查

```bash
# 进入交互模式
docker run -it tekintian/alpine:3.20-dnsutils

# 在容器内执行
dig example.com
nslookup example.com
drill example.com

# 检查 DNS 解析时间
time dig example.com
```

---

### 场景 2: 网络连通性测试

```bash
# 测试多个端口
docker run --rm tekintian/alpine:3.20-dnsutils sh -c '
  echo "Testing port 80..."
  nc -zv example.com 80
  
  echo "Testing port 443..."
  nc -zv example.com 443
  
  echo "Testing port 8080..."
  nc -zv example.com 8080
'
```

---

### 场景 3: 运行 dnsmasq DNS 服务器

```bash
# 启动 dnsmasq
docker run -d \
  --name dnsmasq \
  -p 53:53/udp \
  -p 53:53/tcp \
  -v $(pwd)/dnsmasq.conf:/etc/dnsmasq.conf \
  tekintian/alpine:3.20-dnsutils \
  dnsmasq --no-daemon

# 测试 DNS 解析
dig @localhost example.com
```

**dnsmasq.conf 示例**:
```conf
# 上游 DNS 服务器
server=8.8.8.8
server=8.8.4.4

# 本地域名解析
address=/local.example.com/192.168.1.100

# 缓存大小
cache-size=1000
```

---

### 场景 4: Kubernetes DNS 调试

```bash
# 在 Kubernetes 中运行
kubectl run dns-debug --rm -it \
  --image=tekintian/alpine:3.20-dnsutils \
  --restart=Never -- sh

# 在 Pod 内测试
nslookup kubernetes.default.svc.cluster.local
dig @kube-dns.kube-system.svc.cluster.local kubernetes.default.svc.cluster.local
```

---

### 场景 5: Docker Compose 网络调试

```yaml
version: '3'
services:
  dns-debug:
    image: tekintian/alpine:3.20-dnsutils
    container_name: dns-debug
    networks:
      - mynetwork
    command: sleep infinity

networks:
  mynetwork:
    driver: bridge
```

**使用**:
```bash
docker-compose up -d
docker exec -it dns-debug sh

# 测试服务发现
nslookup other-service
ping other-service
```

---

## 🔧 高级用法

### 1. 自定义 DNS 服务器

```bash
# 使用自定义 DNS
docker run --rm \
  --dns 8.8.8.8 \
  --dns 8.8.4.4 \
  tekintian/alpine:3.20-dnsutils \
  dig example.com
```

---

### 2. 批量 DNS 查询

```bash
# 创建域名列表
cat > domains.txt << EOF
google.com
github.com
example.com
EOF

# 批量查询
docker run --rm -v $(pwd)/domains.txt:/domains.txt \
  tekintian/alpine:3.20-dnsutils \
  sh -c 'while read domain; do echo "=== $domain ==="; dig +short $domain; done < /domains.txt'
```

---

### 3. DNS 性能测试

```bash
# 测试 DNS 响应时间
docker run --rm tekintian/alpine:3.20-dnsutils sh -c '
  for i in {1..10}; do
    time dig @8.8.8.8 example.com +short
  done
'
```

---

### 4. 网络诊断脚本

```bash
docker run -it tekintian/alpine:3.20-dnsutils sh -c '
  echo "=== Network Diagnosis ==="
  echo ""
  
  echo "1. DNS Resolution:"
  dig +short example.com
  echo ""
  
  echo "2. HTTP Connectivity:"
  curl -s -o /dev/null -w "%{http_code}" https://example.com
  echo ""
  echo ""
  
  echo "3. Port Availability:"
  nc -zv example.com 80 2>&1
  nc -zv example.com 443 2>&1
  echo ""
  
  echo "4. Route Trace:"
  traceroute -m 10 example.com
'
```

---

## 📊 镜像标签

```bash
tekintian/alpine:3.20-dnsutils
tekintian/alpine:3.19-dnsutils
tekintian/alpine:latest-dnsutils
```

---

## 🏗️ 构建镜像

```bash
cd dnsutils
./build.sh 3.20
```

---

## 🔍 工具对比

### dig vs nslookup vs drill

| 特性 | dig | nslookup | drill |
|------|-----|----------|-------|
| **功能** | 最强大 | 中等 | 基础 |
| **输出** | 详细 | 简洁 | 简洁 |
| **交互模式** | ❌ | ✅ | ❌ |
| **脚本友好** | ✅ | ⚠️ | ✅ |
| **推荐场景** | 专业调试 | 快速查询 | 轻量级 |

**建议**:
- 🔹 **专业调试**: 使用 dig
- 🔹 **快速查询**: 使用 nslookup
- 🔹 **脚本自动化**: 使用 dig 或 drill

---

## 📝 常用命令速查

### DNS 查询

```bash
# 基本查询
dig example.com
nslookup example.com
drill example.com

# 查询特定记录类型
dig example.com MX
dig example.com TXT
dig example.com AAAA

# 跟踪 DNS 解析过程
dig +trace example.com

# 仅显示答案
dig +short example.com

# 指定 DNS 服务器
dig @8.8.8.8 example.com
```

---

### 网络测试

```bash
# HTTP 请求
curl https://example.com
curl -I https://example.com  # 仅头部

# 端口测试
nc -zv example.com 80
nc -zv example.com 443

# Ping
ping -c 4 example.com

# 路由追踪
traceroute example.com
traceroute -m 15 example.com  # 最大跳数

# 查看网络连接
netstat -tlnp
ss -tlnp  # 现代替代
```

---

### dnsmasq

```bash
# 启动 dnsmasq
dnsmasq --no-daemon --conf-file=/etc/dnsmasq.conf

# 测试本地 DNS
dig @127.0.0.1 example.com
```

---

## ⚠️ 注意事项

### 1. 权限要求

某些网络操作需要特权：

```bash
# 需要 CAP_NET_RAW 能力
docker run --cap-add=NET_RAW \
  tekintian/alpine:3.20-dnsutils \
  ping example.com
```

---

### 2. dnsmasq 端口冲突

确保主机 53 端口未被占用：

```bash
# 检查端口占用
sudo lsof -i :53

# 或使用其他端口
docker run -p 5353:53/udp tekintian/alpine:3.20-dnsutils dnsmasq --no-daemon
```

---

### 3. DNS 缓存

dnsmasq 默认启用缓存：

```conf
# dnsmasq.conf
cache-size=1000  # 缓存条目数
no-negcache      # 不缓存负响应
```

---

## 📚 相关资源

- [dig 手册](https://linux.die.net/man/1/dig)
- [dnsmasq 文档](http://www.thekelleys.org.uk/dnsmasq/doc.html)
- [curl 文档](https://curl.se/docs/)
- [Alpine Linux](https://alpinelinux.org/)

---

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

---

## 📄 许可证

MIT License
