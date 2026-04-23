#!/bin/bash
set -euo pipefail

# ---- 动态处理 APK 镜像源 ----
if [ -n "${APK_MIRROR:-}" ]; then
    echo "🔧 检测到 APK_MIRROR，正在替换软件源域名为: ${APK_MIRROR}"
    sed -i "s|\(https\?://\)[^/]*|\1${APK_MIRROR}|g" /etc/apk/repositories
fi

echo "========================================="
echo "  Alpine 模块化开发环境已就绪"
echo "========================================="
echo "📁 项目目录: /workspace"

# 动态展示已安装的语言
[ -x "$(command -v python)" ] && echo "🐍 Python:    $(python --version 2>&1)"
[ -x "$(command -v python2)" ] && echo "🐍 Python2:    $(python2 --version 2>&1)"
[ -x "$(command -v node)" ]    && echo "🟢 Node.js:   $(node --version 2>&1)"
[ -x "$(command -v go)" ]      && echo "🐹 Go:        $(go version 2>&1)"
[ -x "$(command -v cargo)" ]   && echo "🦀 Rust:      $(cargo --version 2>&1)"
[ -x "$(command -v dotnet)" ]  && echo "🟣 C#/.NET:   $(dotnet --version 2>&1 | head -n 1)"
[ -x "$(command -v gcc)" ]     && echo "⚙️  GCC:       $(gcc --version | head -n1)"
[ -x "$(command -v clang)" ]   && echo "⚙️  Clang:     $(clang --version | head -n1)"

echo "🗄️  DB Drivers: MySQL, PostgreSQL, SQLite (仅客户端及驱动库)"
echo "💡 辅助工具:   envsubst ($(envsubst --version))"
echo "========================================="
exec "$@"
