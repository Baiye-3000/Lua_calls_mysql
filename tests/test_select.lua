#!/usr/bin/env lua
--[[
  第 4 步：SELECT 功能测试
  验证 db_crud.select_users 能否正确读取数据。
]]

local tests_dir = arg[0]:match("(.*)/") or "."
dofile(tests_dir .. "/../lib/bootstrap.lua").setup(arg[0])

local db_connection = require("db_connection")
local db_crud = require("db_crud")

local conn, env, err = db_connection.connect()
if not conn then
    io.stderr:write("连接失败: " .. tostring(err) .. "\n")
    os.exit(2)
end

print("=== 查询全部 ===")
local ok, rows = db_crud.select_users(conn, {})
if ok then
    db_crud.print_rows(rows)
else
    io.stderr:write("查询失败: " .. tostring(rows) .. "\n")
    db_connection.close(conn, env)
    os.exit(3)
end

print("\n=== 按 id=1 查询 ===")
ok, rows = db_crud.select_users(conn, { id = "1" })
if ok then
    db_crud.print_rows(rows)
else
    io.stderr:write("查询失败: " .. tostring(rows) .. "\n")
    db_connection.close(conn, env)
    os.exit(3)
end

db_connection.close(conn, env)
os.exit(0)
