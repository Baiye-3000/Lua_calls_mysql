--[[
  MySQL 连接配置
  优先级: 环境变量 > credentials.lua > 下方默认值
]]

local function env(name, default)
    local value = os.getenv(name)
    if value and value ~= "" then
        return value
    end
    return default
end

local config = {
    host     = env("MYSQL_HOST", "127.0.0.1"),
    port     = tonumber(env("MYSQL_PORT", "3306")) or 3306,
    user     = env("MYSQL_USER", "root"),
    password = env("MYSQL_PASSWORD", ""),
    database = env("MYSQL_DATABASE", "lua_crud_test"),
}

local ok, creds = pcall(require, "credentials")
if ok and type(creds) == "table" then
    for key, value in pairs(creds) do
        if config[key] == "" or config[key] == nil then
            config[key] = value
        end
    end
end

return config
