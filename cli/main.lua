#!/usr/bin/env lua
--[[
  Lua MySQL CRUD 主程序（CLI 入口）
  通过子命令从命令行外置调用，执行 users 表的增删改查。

  用法:
    lua cli/main.lua select [--id N]
    lua cli/main.lua insert --name NAME --email EMAIL
    lua cli/main.lua update --id N [--name NAME] [--email EMAIL]
    lua cli/main.lua delete --id N

  退出码:
    0 = 成功  1 = 参数错误  2 = 连接失败  3 = SQL 执行失败
]]
--
local cli_dir = arg[0]:match("(.*)/") or "."--获取脚本bootstrap.lua所在目录
dofile(cli_dir .. "/../lib/bootstrap.lua").setup(arg[0])--设置路径

local db_connection = require("db_connection")--加载数据库连接模块
local db_crud = require("db_crud")--加载数据库操作模块

local EXIT = { OK = 0, ARG = 1, CONN = 2, SQL = 3 } -- 0成功 1参数错误 2连接失败 3SQL失败

local VALID_ACTIONS = { select = true, insert = true, update = true, delete = true }--有效子命令            

--- 输出用法说明--输出用法说明
local function print_usage()
    io.stderr:write([[--输出用法说明
用法:
  lua cli/main.lua select [--id N]
  lua cli/main.lua insert --name NAME --email EMAIL
  lua cli/main.lua update --id N [--name NAME] [--email EMAIL]
  lua cli/main.lua delete --id N
以上的 lua cli/main.lua 可以平替成./crud.sh

退出码: 0=成功  1=参数错误  2=连接失败  3=SQL失败

]])
end

--- 解析 --key value 形式的命令行参数
local function parse_args(args, start_index)
    local params = {}
    local i = start_index or 1
    while i <= #args do
        local token = args[i]
        if token:sub(1, 2) == "--" then
            local key = token:sub(3)
            if i + 1 > #args then--避免越界错误
                return nil, "选项 " .. token .. " 缺少值"
            end
            local value = args[i + 1]
            if not value or value:sub(1, 2) == "--" then--避免选项缺少值
                return nil, "选项 " .. token .. " 缺少值"
            end
            params[key] = value
            i = i + 2
        else
            return nil, "无法识别的参数: " .. token
        end
    end
    return params, nil
end

--- 校验子命令所需参数
local function validate_params(action, params)
    if action == "insert" then
        if not params.name or params.name == "" or not params.email or params.email == "" then
            return false, "insert 需要 --name 和 --email"
        end
    elseif action == "update" then
        if not params.id then
            return false, "update 需要 --id,且至少提供 --name 或 --email"
        end
        if (not params.name or params.name == "") and (not params.email or params.email == "") then
            return false, "update 需要 --id,且至少提供 --name 或 --email"
        end
    elseif action == "delete" then
        if not params.id then
            return false, "delete 需要 --id"
        end
    end
    return true, nil
end

--- 执行 CRUD 子命令
local function run_action(action, params)
    local conn, env, conn_err = db_connection.connect()
    if not conn then
        io.stderr:write("连接失败: " .. tostring(conn_err) .. "\n")
        db_connection.close(nil, env)
        os.exit(EXIT.CONN)
    end

    local ok, result

    if action == "select" then
        ok, result = db_crud.select_users(conn, params)
        if ok then db_crud.print_rows(result) end
    elseif action == "insert" then
        ok, result = db_crud.insert_user(conn, params)
        if ok then print("插入成功, id=" .. tostring(result)) end
    elseif action == "update" then
        ok, result = db_crud.update_user(conn, params)
        if ok then print("更新成功, 影响行数=" .. tostring(result)) end
    elseif action == "delete" then
        ok, result = db_crud.delete_user(conn, params)
        if ok then print("删除成功, 影响行数=" .. tostring(result)) end
    end

    db_connection.close(conn, env)

    if not ok then
        io.stderr:write("SQL 失败: " .. tostring(result) .. "\n")
        os.exit(EXIT.SQL)
    end

    os.exit(EXIT.OK)
end

local function main()
    local action = arg[1]

    if action == "-h" or action == "--help" then
        print_usage()
        os.exit(EXIT.OK)
    elseif not action or #action == 0 then
        io.stderr:write("缺少子命令\n")
        print_usage()
        os.exit(EXIT.ARG)
    elseif not VALID_ACTIONS[action] then
        io.stderr:write("错误: 未知子命令 '" .. action .. "'\n")
        print_usage()
        os.exit(EXIT.ARG)
    end

    local params, parse_err = parse_args(arg, 2)--解析参数
    if not params then
        io.stderr:write("错误: " .. parse_err .. "\n")
        print_usage()
        os.exit(EXIT.ARG)
    end

    local valid, validate_err = validate_params(action, params)--验证参数是否符合要求
    if not valid then
        io.stderr:write("错误: " .. validate_err .. "\n")
        print_usage()
        os.exit(EXIT.ARG)
    end

    run_action(action, params)
end

main()
