--[[
  MySQL CRUD 操作模块
  对 users 表提供增删改查函数，供 cli/main.lua 子命令调用。
]]

local M = {}

--- 格式化一行查询结果
function M.format_row(row)
    return string.format(
        "ID: %s, Name: %s, Email: %s, Created At: %s",
        tostring(row.id),
        tostring(row.name or ""),
        tostring(row.email or ""),
        tostring(row.created_at or "")
    )
end

--- 打印查询结果
function M.print_rows(rows)
    rows = rows or {}
    if #rows == 0 then
        print("(无记录)")
        return
    end
    for _, row in ipairs(rows) do--按序号扫描结果表
        print(M.format_row(row))
    end
end

--- 查询 users 表
function M.select_users(conn, params)
    params = params or {}
    if params.id then
        local id = tonumber(params.id)
        if not id then
            return false, "id 必须是数字"
        end
        sql = string.format("SELECT id, name, email, created_at FROM users WHERE id = '%d' ORDER BY id", id)
    else
        sql = "SELECT id, name, email, created_at FROM users ORDER BY id"
    end

    local cursor, err = conn:execute(sql)
    if not cursor then--避免表不存在等极端错误导致的查询失败
        return false, err or "SELECT 执行失败"
    end

    local rows = {}
    --按associative格式返回，字段名当 key，是"a"
    local row = cursor:fetch({}, "a")
    while row do--按序号扫描结果表
        rows[#rows + 1] = row
        row = cursor:fetch({}, "a")
    end
    cursor:close()--关闭游标

    return true, rows
end

--- 插入一条用户记录
function M.insert_user(conn, params)
    params = params or {}
--参数必须包含 name 和 email 字段
    if not params.name or params.name == "" then
        return false, "name 不能为空"
    end
    if not params.email or params.email == "" then
        return false, "email 不能为空"
    end

    local sql = string.format(
        "INSERT INTO users (name, email) VALUES ('%s', '%s')",
        conn:escape(params.name),
        conn:escape(params.email)
        --escape 会处理 '、\ 等特殊字符，避免语法错误和 SQL 注入。
        --conn:escape("O'Brien")  →  "O\\'Brien" 或 "O''Brien"
    )
    local result , err = conn:execute(sql)
    if not result then 
        return false, err or "INSERT 执行失败"
    end
    if type(result) == "number" and result <= 0 then
        return false, "INSERT 执行失败"
    end
    return true, conn:getlastautoid()--返回插入的 ID
end

-- 更新用户记录，支持部分更新
function M.update_user(conn, params)
    params = params or {}

    local id = tonumber(params.id)--将 id 转换为数字
    if not id then
        return false, "缺少 id 参数或 id 不是数字"
    end
    if (not params.name or params.name == "") and (not params.email or params.email == "") then
        return false, "至少提供 name 或 email 之一"
    end

    local sets = {}
    if params.name and params.name ~= "" then
        sets[#sets + 1] = string.format("name = '%s'", conn:escape(params.name))
    end
    if params.email and params.email ~= "" then
        sets[#sets + 1] = string.format("email = '%s'", conn:escape(params.email))
    end

    local sql = string.format(
        "UPDATE users SET %s WHERE id = %d",
        table.concat(sets, ", "),
        id
    )

    local affected, err = conn:execute(sql)
    if not affected then
        return false, err or "UPDATE 执行失败"
    end
    if type(affected) == "number" and affected == 0 then
        return false, "未找到 id=" .. tostring(params.id) .. " 的记录"
    end

    return true, affected
end

--- 删除用户记录
function M.delete_user(conn, params)
    params = params or {}

    local id = tonumber(params.id)
    if not id then
        return false, "缺少 id 参数或 id 不是数字"
    end

    local sql = string.format("DELETE FROM users WHERE id = %d", id)
    local affected, err = conn:execute(sql)
    if not affected then
        return false, err or "DELETE 执行失败"
    end
    if type(affected) == "number" and affected == 0 then
        return false, "未找到 id=" .. tostring(params.id) .. " 的记录"
    end

    return true, affected
end

return M
