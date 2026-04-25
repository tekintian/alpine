#!/bin/sh
# php en build script
#
WORK_DIR=$(cd $(dirname $0); pwd)
#
# 示例: ./batch_diy.sh en ali 执行批量编译并上传文件到阿里云盘
# 如果需要修改编译的扩展,修改 build_x_diy.sh文件中的 PHP_EXTS即可
#
# build语言 默认 en 对应无加速的 build_en_diy.sh 如果要使用国内加速则使用 cn
if [ "x$1" = 'x' ]; then
   lang="cn"
else
  lang=$1
fi

# 第二个参数为上传网盘 ali/189 仅 en 时有效 默认为空不上传
if [ "x$2" = 'x' ]; then
   upto=""
else
  upto=$1
fi


# ./build_${lang}_diy.sh 7.4.33 3.15 924846abf93bc613815c55dd3f5809377813ac62a9ec4eb3778675b82a27b927 $upto
# ./build_${lang}_diy.sh 7.3.33 3.15 166eaccde933381da9516a2b70ad0f447d7cec4b603d07b9a916032b215b90cc $upto
# ./build_${lang}_diy.sh 7.2.34 3.15 409e11bc6a2c18707dfc44bc61c820ddfd81e17481470f3405ee7822d8379903 $upto

./build_${lang}_diy.sh 8.2.5 3.16 800738c359b7f1e67e40c22713d2d90276bc85ba1c21b43d99edd43c254c5f76 $upto
./build_${lang}_diy.sh 8.1.18 3.16 f3553370f8ba42729a9ce75eed17a2111d32433a43b615694f6a571b8bad0e39 $upto
# ./build_${lang}_diy.sh 8.0.28 3.16 5e07278a1f315a67d36a676c01343ca2d4da5ec5bdb15d018e4248b3012bc0cd $upto
