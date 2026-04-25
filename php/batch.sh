#!/usr/local/bin/bash
# 注意这里安装(brew install bash)了最新的bash,要使用最新的bash所以上面的路径必须是 /usr/local/bin/bash
#  
WORK_DIR="$(cd $(dirname $0) >/dev/null 2>&1 && pwd )"
[ -d "${WORK_DIR}" ] || { echo "FATAL: no current dir (maybe running in zsh?)";  exit 1; }

# 进入当前目录
cd ${WORK_DIR}

# run logs
FULL_LOG="$(mktemp -t outline_logXXX)"
LAST_ERROR="$(mktemp -t outline_last_errorXXX)"
readonly FULL_LOG LAST_ERROR
function log_error() {
  local -r ERROR_TEXT="\033[0;31m"  # red
  local -r NO_COLOR="\033[0m"
  echo -e "${ERROR_TEXT}$1${NO_COLOR}"
  echo "$1" >> "${FULL_LOG}"
}

function display_usage() {
  cat <<EOF
Usage: batch.sh
EOF
}

# 先声明ver_dict为一个字典，方便后面的键值对存储
declare -A ver_dict
# ${ver_dict[$ver]} 获取对应的sha256
ver_dict['8.3.2']="4ffa3e44afc9c590e28dc0d2d31fc61f0139f8b335f11880a121b9f9b9f0634e"
ver_dict['8.2.15']="eca5deac02d77d806838275f8a3024b38b35ac0a5d9853dcc71c6cbe3f1f8765"
ver_dict['8.1.27']="479e65c3f05714d4aace1370e617d78e49e996ec7a7579a5be47535be61f0658"
ver_dict['8.0.30']="216ab305737a5d392107112d618a755dc5df42058226f1670e9db90e77d777d9"
# ver_dict['7.4.33']="924846abf93bc613815c55dd3f5809377813ac62a9ec4eb3778675b82a27b927"

ALPINE_VERSION=""
# 批量创建
for ver in $(echo ${!ver_dict[*]})
do
    # echo "$ver : ${ver_dict[$ver]}"
    echo "building php ${ver}  ${ver_dict[$ver]}"
     case "${ver}" in
      8.1.*|8.2.*|8.3.*)
        echo "PHP > 8.1.X"
        ALPINE_VERSION="3.17"
        shift
        ;;
      8.0.*)
        echo "PHP 8.0.X"
         ALPINE_VERSION="3.16"
        shift
        ;;
      7.*)
        echo "PHP 7.X"
        ALPINE_VERSION="3.15"
        shift
        ;;
      *) # This should not happen
        log_error "Unsupported flag ${flag}" >&2
        display_usage >&2
        exit 1
        ;;
    esac
    # 如果alpine版本不为空，则开始构建
    if [[ $ALPINE_VERSION != "" ]];then
       # 执行构建
       ./build.sh ${ver} ${ALPINE_VERSION} ${ver_dict[$ver]}
    fi

done

# for ver in $(echo ${!ver_dict[*]})
# do
    # if [[ ${ver} == 8.2.* || ${ver} == 8.1.* ]]; then
    #     echo "8.x"
	#    ./build.sh ${ver} 3.17 ${ver_dict[$ver]}
    # elif [[ ${ver} == 8.0.* ]]
    #     ./build_php7.sh ${ver} 3.15 ${ver_dict[$ver]}
    # else
    #      echo "7.x"
    #    ./build_php7.sh ${ver} 3.15 ${ver_dict[$ver]}
    # fi
# done

# # 循环指定字符
# for x in "a" "b" "c";
# do
# 	echo $x
# done

# # 循环输出 1 -- 10
# for x in $(seq 1 10);
# do
# 	echo $x
# done
# 
# for ver in vars; \
# do \
# echo "building php ${ver}"
# sh ${WORK_DIR}/build.sh ${ver} 3.17
# done
