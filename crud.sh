#!/bin/bash
# Shell 薄包装：透传参数给 cli/main.lua，退出码由 Lua 程序决定

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
exec lua "$SCRIPT_DIR/cli/main.lua" "$@"
