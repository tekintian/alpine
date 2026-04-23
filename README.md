# Alpine Base Docker Container

Change the mirror to mirrors.aliyun.com
Add default time zone for Asia/Shanghai,
For more info about [TIME ZONE](https://timezonedb.com/time-zones) 
 [Alpine Linux Setting the time zone](https://wiki.alpinelinux.org/wiki/Setting_the_timezone)


查看image中的文件 docker run --rm alpine:edge ls /usr/bin/

## 📚 文档

- **[Docker 镜像优化最佳实践](docs/README.md)** - 完整的镜像大小优化指南
- **[快速参考卡](docs/DOCKER_OPTIMIZATION_QUICK_REFERENCE.md)** - 30秒速查指南

## 国内镜像加速
~~~sh
# 
# APK mirror
# 
# mirrors.ustc.edu.cn
# mirrors.aliyun.com
# mirrors.tuna.tsinghua.edu.cn
# 
APK_MIRROR="mirrors.aliyun.com"

~~~

## 容器build

### alpine基础镜像构建

~~~shell
# alpine基础镜像构建
# 
cd build

# 构建脚本 2个参数，第一个参数表示alpine的版本， 第二个参数表示的是 tag的版本。
# 如： 3.17 标签为 latest
./build.sh 3.17 latest

# 构建指定版本，不打tag
./build.sh 3.16
~~~

### glibc alpine镜像构建
https://github.com/sgerrand/alpine-pkg-glibc

https://github.com/sgerrand/alpine-pkg-glibc/releases/download/2.35-r0/glibc-2.35-r0.apk

~~~shell
# alpine基础镜像构建
# 
cd glibc

# 构建脚本 2个参数，第一个参数表示alpine的版本， 第二个参数表示的是 glibc的版本
# glibc版本查看 https://github.com/sgerrand/alpine-pkg-glibc
# 如： 3.17 标签为 latest
./build_glibc.sh 3.15 2.35.r0

# 构建指定alpine版本，默认 glibc版本 2.28-r0
./build.sh 3.16
~~~

### OpenJDK 镜像构建（支持多源切换）

**重要**: OpenJDK 镜像现已支持智能多源切换，解决国内访问 GitHub 慢的问题。

详见：[openjdk/MULTI_SOURCE_GUIDE.md](openjdk/MULTI_SOURCE_GUIDE.md)

~~~shell
cd openjdk/17

# 方式一：使用本地资源（最快，推荐）
./prepare-resources.sh 3.20  # 准备资源文件
docker build --build-arg USE_LOCAL_RESOURCES=true -t myimage .

# 方式二：使用自定义镜像源
docker build --build-arg RESOURCE_MIRROR=https://your-mirror.com -t myimage .

# 方式三：直接从 GitHub 下载（默认）
./build.sh 3.20
~~~




## Alpine Linux 包管理

  ```shell
  apk update
  apk search
  apk add
  apk info
  apk upgrade
  apk del
  ```

- Alpine Linux服务管理
  rc-update
  rc-status
  rc-service
  openrc

## 常用的RC系列命令

  1.安装软件包实例

  ```
  # 安装SSHD服务
  apk add --no-cache openssh-server
  # 增加服务到系统启动时运行，下例为sshd
  rc-update add sshd boot
  
  # 安装 nodejs
  apk add --no-cache nodejs
  
  #安装Nginx软件并更新到最新，
  apk add --update nginx   
  
  #手工启动Nginx
  /etc/init.d/nginx  
  
  #将Nginx添加到启动服务中，下次开机自动运行
  rc-update add nginx
  
  # 重启服务
  rc-service nginx restart
  
  # 列出所有服务
  rc-status -a
  ```


运行一个alpine镜像，并安装 openssh

```shell
docker run -it --rm alpine /bin/ash
# 更新源
# apk update
# 安装openssh
# apk add openssh
```

```shell
更新国内源

# Alpine的源文件为：
/etc/apk/repositories，

# 本镜像默认的源地址为：http://dl-cdn.alpinelinux.org/

更换阿里云为中国科技大学的源CDN:
sed -i -e 's/mirrors.aliyun.com/mirrors.ustc.edu.cn/' /etc/apk/repositories


#可以编辑源文件 /etc/apk/repositories，
#采用国内阿里云的源，文件内容为：
https://mirrors.aliyun.com/alpine/v3.9/main/
https://mirrors.aliyun.com/alpine/v3.9/community/

# 如果采用中国科技大学的源，文件内容为：
https://mirrors.ustc.edu.cn/alpine/v3.9/main/
https://mirrors.ustc.edu.cn/alpine/v3.9/community/

```

集成了SSH服务端的alpine 3.8 docker images:
tekintian/alpine:ssh

暴露端口 22 ，  -p /yourlocaldir:/home 将本地文件夹/yourlocaldir 映射到alpine容器 /home文件夹

docker run -it -d --name alpine -p 22:22 -v /yourlocaldir:/home  tekintian/alpine:3.9-ssh

设置SSH登录密码
~~~shell
docker exec -it alpine sh
#设置ROOT用户密码
passwd
~~~


~~~sh

RUN set -eux; \
  sed -i -e "s|([a-zA-Z0-9-]+)\.([^\/]+)\.([a-z]{2,})|${APK_MIRROR}|g" /etc/apk/repositories;\
  # build依赖
  apk add --no-cache --virtual .build-deps \
      wget \
      unzip \
  ;\
  cd /tmp/ ;\
  \
  #运行时依赖
  apk add --no-cache libintl;\
  \
  #清理build依赖
  apk del --no-network .build-deps; \
  rm -rf /var/cache/apk/* ;\
  rm -rf /tmp/*

~~~




## Support 技术支持




需要其他的特定环境或则模块支持，可联系定制开发容器 ， Email: tekintian@gmail.com  QQ:932256355


如果您觉得本项目对您有用，请打赏支持开发，谢谢！

![donate](donate.png)

