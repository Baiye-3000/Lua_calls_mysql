--[[
  数据库连接模块
  使用 luasql.mysql 建立与 MySQL 的连接，并提供安全关闭资源的辅助函数。
]]

local luasql = require("luasql.mysql")
local config = require("config")

local M = {}

--- 创建 MySQL 环境对象与连接
function M.connect()
    local env = luasql.mysql()
    if not env then
        return nil, nil, "无法创建 luasql.mysql 环境"
    end

    local conn, err = env:connect(
        config.database,
        config.user,
        config.password,
        config.host,
        config.port
    )

    if not conn then
        return nil, env, err or "连接 MySQL 失败"
    end

    return conn, env, nil
end

--- 关闭连接与环境
function M.close(conn, env)
    if conn and conn.close then
        pcall(function() conn:close() end)
    end
    if env and env.close then
        pcall(function() env:close() end)
    end
end

return M
