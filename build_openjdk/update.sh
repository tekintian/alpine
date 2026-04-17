#!/bin/sh
# @Author: Tekin Tian
# @Date:   2022-11-29 10:15:43
# @Last Modified by:   Tekin Tian
# @Last Modified time: 2023-03-19 08:17:35
# 
# Alpine 内置Openjdk软件包 构建脚本
# 
# jdk8 的基础版本jre名称是 openjdk8-jre-base
# jdk11以上是 openjdkx-jre-headless
# 
# 
# APK mirror
# mirrors.tuna.tsinghua.edu.cn
# mirrors.ustc.edu.cn
# mirrors.aliyun.com
# 
APK_MIRROR="mirrors.aliyun.com"


cd 8/
./build.sh 3.17 "-jre"
./build.sh 3.17 "-jre-base"
./build_jdk.sh 3.17

cd 11/
# 第一个参数为alpine的版本号 第二个为 openjdk11后面的包名后缀 如 openjdk11-jre-headless
./build.sh 3.17 "-jre"
./build.sh 3.17 "-jre-headless"
./build_jdk.sh 3.17

cd 17/
# 第一个参数为alpine的版本号 第二个为 openjdk17后面的包名后缀 如 openjdk17-jre
./build.sh 3.17 "-jre"
./build.sh 3.17 "-jre-headless"
./build_jdk.sh 3.17


# docker run --rm -it -v $(pwd)/app:/opt/app -w /opt/app  tekintian/alpine-openjdk:1.8.0_345-jre-base_3.17