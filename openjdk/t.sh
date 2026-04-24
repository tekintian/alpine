#!/bin/sh
# @Author: Tekin Tian
# @Date:   2022-11-28 22:29:02
# @Last Modified by:   Tekin Tian
# @Last Modified time: 2022-11-28 22:35:51

ALPINE_VERSION="3.1"
JDK_NAME="aaa"

# set -eux

if [ "${ALPINE_VERSION}" = "3.3" ]; then
  echo "\${ALPINE_VERSION} = 3.3"
else
  echo "NO"
fi