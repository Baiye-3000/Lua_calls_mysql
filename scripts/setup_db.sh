#!/bin/bash
# 初始化 MySQL 数据库与测试表
# 用法: ./scripts/setup_db.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
MYSQL_HOST="${MYSQL_HOST:-127.0.0.1}"
MYSQL_USER="${MYSQL_USER:-root}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-}"

if [ -z "$MYSQL_PASSWORD" ]; then
    MYSQL_PASSWORD="$(lua -e "package.path='${ROOT}/config/?.lua;;'; local c=require('config'); print(c.password or '')")"
fi

if [ -z "$MYSQL_PASSWORD" ]; then
    echo "错误: 请设置 MYSQL_PASSWORD 或配置 config/credentials.lua" >&2
    exit 1
fi

export MYSQL_PWD="$MYSQL_PASSWORD"
mysql -h "$MYSQL_HOST" -u "$MYSQL_USER" < "$ROOT/sql/create.sql"
echo "数据库 lua_crud_test 与 users 表初始化完成。"
