

使用时在入口文件中使用
export JAVA_HOME=$(dirname "$(dirname "$(readlink -f "$(which javac || which java)")")")
查找JAVA所在目录并设置JAVA_HOME环境变量来使用


docker run --rm -it tekintian/alpine-openjdk:1.8.0_92-internal_3.3



