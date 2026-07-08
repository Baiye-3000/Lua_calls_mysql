#!/bin/bash
# 完整 CRUD 验收脚本
# 用法: ./scripts/test_crud.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT"

if [ -z "${MYSQL_PASSWORD:-}" ]; then
    MYSQL_PASSWORD="$(lua -e "package.path='${ROOT}/config/?.lua;;'; local c=require('config'); print(c.password or '')")"
fi

if [ -z "${MYSQL_PASSWORD:-}" ]; then
    echo "错误: 请设置 MYSQL_PASSWORD 或配置 config/credentials.lua" >&2
    exit 1
fi

export MYSQL_HOST MYSQL_USER MYSQL_DATABASE MYSQL_PASSWORD
export MYSQL_HOST="${MYSQL_HOST:-127.0.0.1}"
export MYSQL_USER="${MYSQL_USER:-root}"
export MYSQL_DATABASE="${MYSQL_DATABASE:-lua_crud_test}"

echo "==> 初始化数据库"
bash "$ROOT/scripts/setup_db.sh"

run_crud_tests() {
    local -a cmd=("$@")
    local label="${cmd[*]}"
    echo ""
    echo "==> ${label} CRUD 测试"

    local email="test_$(date +%s)@example.com"
    local insert_out
    insert_out=$("${cmd[@]}" insert --name "test_user" --email "$email")
    echo "$insert_out"
    local new_id="${insert_out##*id=}"

    "${cmd[@]}" select --id "$new_id"
    "${cmd[@]}" update --id "$new_id" --name "test_updated"
    "${cmd[@]}" select --id "$new_id"
    "${cmd[@]}" delete --id "$new_id"
    "${cmd[@]}" select --id "$new_id"

    echo "${label} 测试通过"
}

echo "==> 测试 lua cli/main.lua"
run_crud_tests lua cli/main.lua

echo "==> 测试 ./crud.sh"
run_crud_tests ./crud.sh

echo ""
echo "全部验收测试通过。"
