#!/usr/bin/env lua
--[[
  第 3 步：数据库连接测试
  验证 config 与 db_connection 能否成功连接 MySQL。
]]

local tests_dir = arg[0]:match("(.*)/") or "."
dofile(tests_dir .. "/../lib/bootstrap.lua").setup(arg[0])

local db_connection = require("db_connection")

local conn, env, err = db_connection.connect()
if not conn then
    io.stderr:write("连接失败: " .. (err or "未知错误") .. "\n")
    io.stderr:write("提示: 请配置 config/credentials.lua 或设置 MYSQL_PASSWORD\n")
    db_connection.close(nil, env)
    os.exit(2)
end

local cursor = conn:execute(
    "SELECT DATABASE() AS db_name, COUNT(*) AS user_count FROM users"
)
if not cursor then
    io.stderr:write("连接失败: 无法查询 users 表\n")
    db_connection.close(conn, env)
    os.exit(2)
end

local row = cursor:fetch({}, "a")
cursor:close()
db_connection.close(conn, env)

print(string.format(
    "连接成功: host=%s, database=%s, users表记录数=%s",
    require("config").host,
    row and row.db_name or "?",
    row and row.user_count or "?"
))
os.exit(0)
