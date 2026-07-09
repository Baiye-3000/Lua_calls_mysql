#!/bin/bash
# 完整 CRUD 验收脚本
# 依次测试：INSERT → SELECT → UPDATE → SELECT → DELETE → SELECT
#
# 用法:
#   ./scripts/test_crud.sh              # 测试 lua cli 与 crud.sh
#   ./scripts/test_crud.sh crud         # 只测 ./crud.sh
#   ./scripts/test_crud.sh cli          # 只测 lua cli/main.lua

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT"

PASS=0
FAIL=0

if [ -z "${MYSQL_PASSWORD:-}" ]; then
    MYSQL_PASSWORD="$(lua -e "package.path='${ROOT}/config/?.lua;;'; local c=require('config'); print(c.password or '')")"
fi

if [ -z "${MYSQL_PASSWORD:-}" ]; then
    echo "错误: 请设置 MYSQL_PASSWORD 或配置 config/credentials.lua" >&2
    exit 1
fi

export MYSQL_HOST="${MYSQL_HOST:-127.0.0.1}"
export MYSQL_USER="${MYSQL_USER:-root}"
export MYSQL_DATABASE="${MYSQL_DATABASE:-lua_crud_test}"
export MYSQL_PASSWORD

pass() {
    PASS=$((PASS + 1))
    echo "[通过] $1"
}

fail() {
    FAIL=$((FAIL + 1))
    echo "[失败] $1"
    [ -n "${2:-}" ] && echo "       $2"
}

assert_exit() {
    local expected="$1"
    local actual="$2"
    local step="$3"
    if [ "$actual" -eq "$expected" ]; then
        pass "$step (exit=$actual)"
        return 0
    fi
    fail "$step" "期望退出码 $expected，实际 $actual"
    return 1
}

assert_contains() {
    local haystack="$1"
    local needle="$2"
    local step="$3"
    if echo "$haystack" | grep -Fq "$needle"; then
        pass "$step"
        return 0
    fi
    fail "$step" "输出未包含: $needle"
    return 1
}

run_step() {
    local -a cmd=("$@")
    local output
    local code=0
    output="$("${cmd[@]}" 2>&1)" || code=$?
    printf '%s\n' "$output"
    return "$code"
}

test_crud_flow() {
    local label="$1"
    shift
    local -a cmd=("$@")
    local email="crud_test_$(date +%s)_$RANDOM@example.com"
    local new_id
    local out
    local code

    echo ""
    echo "========================================"
    echo "  ${label} 完整 CRUD 测试"
    echo "========================================"

    echo ""
    echo "--- 1. INSERT ---"
    out="$(run_step "${cmd[@]}" insert --name "crud_test_user" --email "$email")"
    code=$?
    assert_exit 0 "$code" "INSERT" || return 1
    assert_contains "$out" "插入成功" "INSERT 输出含成功提示" || return 1
    new_id="${out##*id=}"
    if [ -z "$new_id" ]; then
        fail "解析新插入 id" "输出: $out"
        return 1
    fi
    pass "解析新 id=$new_id"

    echo ""
    echo "--- 2. SELECT（按 id）---"
    out="$(run_step "${cmd[@]}" select --id "$new_id")"
    code=$?
    assert_exit 0 "$code" "SELECT by id" || return 1
    assert_contains "$out" "crud_test_user" "SELECT 含插入的 name" || return 1
    assert_contains "$out" "$email" "SELECT 含插入的 email" || return 1

    echo ""
    echo "--- 3. UPDATE ---"
    out="$(run_step "${cmd[@]}" update --id "$new_id" --name "crud_updated")"
    code=$?
    assert_exit 0 "$code" "UPDATE" || return 1
    assert_contains "$out" "更新成功" "UPDATE 输出含成功提示" || return 1

    echo ""
    echo "--- 4. SELECT（验证更新）---"
    out="$(run_step "${cmd[@]}" select --id "$new_id")"
    code=$?
    assert_exit 0 "$code" "SELECT after update" || return 1
    assert_contains "$out" "crud_updated" "SELECT 含更新后的 name" || return 1

    echo ""
    echo "--- 5. DELETE ---"
    out="$(run_step "${cmd[@]}" delete --id "$new_id")"
    code=$?
    assert_exit 0 "$code" "DELETE" || return 1
    assert_contains "$out" "删除成功" "DELETE 输出含成功提示" || return 1

    echo ""
    echo "--- 6. SELECT（验证删除）---"
    out="$(run_step "${cmd[@]}" select --id "$new_id")"
    code=$?
    assert_exit 0 "$code" "SELECT after delete" || return 1
    assert_contains "$out" "(无记录)" "删除后查询应无记录" || return 1

    echo ""
    echo "${label} CRUD 全流程通过"
}

MODE="${1:-all}"

echo "==> 准备数据库"
bash "$SCRIPT_DIR/setup_db.sh"

case "$MODE" in
    all)
        test_crud_flow "lua cli/main.lua" lua cli/main.lua || true
        test_crud_flow "./crud.sh" ./crud.sh || true
        ;;
    cli)
        test_crud_flow "lua cli/main.lua" lua cli/main.lua || true
        ;;
    crud)
        test_crud_flow "./crud.sh" ./crud.sh || true
        ;;
    *)
        echo "用法: $0 [all|cli|crud]" >&2
        exit 1
        ;;
esac

echo ""
echo "========================================"
echo "  汇总: ${PASS} 通过, ${FAIL} 失败"
echo "========================================"

if [ "$FAIL" -gt 0 ]; then
    exit 3
fi

echo "全部 CRUD 验收测试通过。"
exit 0
