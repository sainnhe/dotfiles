#!/usr/bin/env bash

# 开启严格模式，遇到错误立即停止
set -euo pipefail

# 记录 ccls 源码目录（脚本可放在任意位置运行）
SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$SRC_DIR/build"
INSTALL_PREFIX="${INSTALL_PREFIX:-$HOME/.local}"

check_installed() {
    local cmd="$1"
    if ! command -v "$cmd" &>/dev/null; then
        echo "ERR: Not found '$cmd'"
        exit 1
    fi
}

for tool in cmake clang clang++ git; do
    check_installed "$tool"
done

# 查找带 CMake 配置（ClangConfig.cmake）的 LLVM 安装前缀
find_llvm_prefix() {
    local candidates=() p libdir
    [ -n "${LLVM_PREFIX:-}" ] && candidates+=("$LLVM_PREFIX")
    candidates+=("$HOME/.local/llvm")
    if command -v llvm-config &>/dev/null; then
        candidates+=("$(llvm-config --prefix)")
    fi

    for p in "${candidates[@]}"; do
        for libdir in lib lib64; do
            if [ -f "$p/$libdir/cmake/clang/ClangConfig.cmake" ]; then
                LLVM_PREFIX="$p"
                LLVM_LIBDIR="$libdir"
                return 0
            fi
        done
    done
    return 1
}

if ! find_llvm_prefix; then
    cat <<EOF
ERR: 未找到 Clang 开发库（ClangConfig.cmake）。

ccls 需要与编译器版本匹配的 LLVM/Clang 头文件和 CMake 包，请任选其一：
  1. 用 ~/repo/dotfiles/scripts/build/llvm.sh 构建并安装到 ~/.local/llvm；
  2. 安装发行版开发包（如 clang-devel / llvm-devel / libclang-dev）；
  3. 设置 LLVM_PREFIX=/path/to/llvm 后重新运行本脚本。
EOF
    exit 1
fi

# 优先使用同一套 LLVM 的 clang，避免资源目录（resource dir）不匹配
if [ -x "$LLVM_PREFIX/bin/clang" ]; then
    export PATH="$LLVM_PREFIX/bin:$PATH"
fi

CMAKE_ARGS=(
    -G "Unix Makefiles"
    -S "$SRC_DIR"
    -B "$BUILD_DIR"
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_INSTALL_PREFIX="$INSTALL_PREFIX"
    -DCMAKE_C_COMPILER=clang
    -DCMAKE_CXX_COMPILER=clang++
    -DLLVM_DIR="$LLVM_PREFIX/$LLVM_LIBDIR/cmake/llvm"
    -DClang_DIR="$LLVM_PREFIX/$LLVM_LIBDIR/cmake/clang"
    -DCMAKE_PREFIX_PATH="$LLVM_PREFIX"
)

if command -v ccache &>/dev/null; then
    CMAKE_ARGS+=(
        -DCMAKE_C_COMPILER_LAUNCHER=ccache
        -DCMAKE_CXX_COMPILER_LAUNCHER=ccache
    )
fi

if command -v ld.lld &>/dev/null || command -v lld &>/dev/null; then
    CMAKE_ARGS+=(-DCMAKE_EXE_LINKER_FLAGS="-fuse-ld=lld")
fi

# RapidJSON 是 git submodule，缺失时自动拉取
if [ ! -f "$SRC_DIR/third_party/rapidjson/include/rapidjson/document.h" ]; then
    echo "==> 正在初始化 RapidJSON submodule..."
    git -C "$SRC_DIR" submodule update --init --recursive
fi

if [ "$(uname)" = "Darwin" ]; then
    CORES="$(sysctl -n hw.ncpu)"
else
    CORES="$(nproc)"
fi

echo "==> 使用 LLVM: $LLVM_PREFIX"
echo "==> 开始配置 ccls 构建 (使用 Unix Makefiles)..."
cmake "${CMAKE_ARGS[@]}"

echo "==> 开始编译 (并行 $CORES 个任务)..."
cmake --build "$BUILD_DIR" --config Release --parallel "$CORES"

echo "==> 开始安装到 $INSTALL_PREFIX ..."
cmake --install "$BUILD_DIR"

echo "==> ccls 构建并安装完成！"
echo "👉 可执行文件: $INSTALL_PREFIX/bin/ccls"
