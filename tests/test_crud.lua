#!/usr/bin/env lua
--[[
  完整 CRUD 功能测试（Lua 模块层）

  不经过 cli/main.lua，直接测试：
    db_connection.connect
    db_crud 的 select / insert / update / delete

  用法:
    lua tests/test_crud.lua

  退出码:
    0 = 全部通过
    2 = 连接失败
    3 = 某步 CRUD 失败
]]

local tests_dir = arg[0]:match("(.*)/") or "."
dofile(tests_dir .. "/../lib/bootstrap.lua").setup(arg[0])

local db_connection = require("db_connection")
local db_crud = require("db_crud")

local passed = 0
local failed = 0

--- 打印并统计测试结果
local function check(name, ok, detail)
    if ok then
        passed = passed + 1
        print(string.format("[通过] %s", name))
        if detail and detail ~= "" then
            print("       " .. detail)
        end
        return true
    end

    failed = failed + 1
    print(string.format("[失败] %s", name))
    print("       " .. tostring(detail))
    return false
end

--- 在 rows 里查找指定 id
local function find_row_by_id(rows, id)
    for _, row in ipairs(rows or {}) do
        if tostring(row.id) == tostring(id) then
            return row
        end
    end
    return nil
end

print("========================================")
print("  Lua MySQL CRUD 模块测试")
print("========================================")

-- 1. 连接测试
print("\n--- 1. 连接 ---")
local conn, env, conn_err = db_connection.connect()
if not conn then
    io.stderr:write("连接失败: " .. tostring(conn_err) .. "\n")
    os.exit(2)
end
check("连接 MySQL", true, "database=" .. require("config").database)

-- 测试用唯一 email，避免和已有数据冲突
local test_email = "lua_test_" .. os.time() .. "@example.com"
local test_name = "测试用户"
local new_id

-- 2. INSERT
print("\n--- 2. INSERT ---")
local ok, result = db_crud.insert_user(conn, {
    name = test_name,
    email = test_email,
})
new_id = result
if not check("插入用户", ok, ok and ("id=" .. tostring(new_id)) or result) then
    db_connection.close(conn, env)
    os.exit(3)
end

-- 3. SELECT（按 id）
print("\n--- 3. SELECT ---")
ok, result = db_crud.select_users(conn, { id = tostring(new_id) })
local row = ok and find_row_by_id(result, new_id) or nil
check("按 id 查询", ok and row ~= nil, row and db_crud.format_row(row) or result)

ok, result = db_crud.select_users(conn, {})
check("查询全部（至少包含新记录）", ok and find_row_by_id(result, new_id) ~= nil,
    ok and ("总记录数=" .. tostring(#result)) or result)

-- 4. UPDATE
print("\n--- 4. UPDATE ---")
local updated_name = "测试用户_已更新"
ok, result = db_crud.update_user(conn, {
    id = tostring(new_id),
    name = updated_name,
})
if not check("更新 name", ok, ok and ("影响行数=" .. tostring(result)) or result) then
    db_connection.close(conn, env)
    os.exit(3)
end

ok, result = db_crud.select_users(conn, { id = tostring(new_id) })
row = ok and find_row_by_id(result, new_id) or nil
check("验证更新结果", row and row.name == updated_name,
    row and ("name=" .. tostring(row.name)) or "未找到记录或 name 不匹配")

-- 5. DELETE
print("\n--- 5. DELETE ---")
ok, result = db_crud.delete_user(conn, { id = tostring(new_id) })
if not check("删除用户", ok, ok and ("影响行数=" .. tostring(result)) or result) then
    db_connection.close(conn, env)
    os.exit(3)
end

ok, result = db_crud.select_users(conn, { id = tostring(new_id) })
row = ok and find_row_by_id(result, new_id) or nil
check("验证删除后查不到", ok and row == nil, "(无记录)")

-- 6. 边界：删除不存在的 id 应失败
print("\n--- 6. 边界测试 ---")
ok, result = db_crud.delete_user(conn, { id = "999999" })
check("删除不存在的 id 应失败", not ok, result)

db_connection.close(conn, env)

-- 汇总
print("\n========================================")
print(string.format("  结果: %d 通过, %d 失败", passed, failed))
print("========================================")

if failed > 0 then
    os.exit(3)
end

os.exit(0)
