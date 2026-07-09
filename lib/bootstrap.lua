--[[
  模块路径引导
  各入口脚本在 require 业务模块前调用 bootstrap.setup(arg[0])。
  bootstrap.lua = 模块路径引导器：先配置 package.path，后面的 require 才能找到 lib/ 和 config/ 里的文件。
  先配置 package.path，后面的 require 才能找到 lib/ 和 config/ 里的文件。
]]

local M = {}

function M.setup(arg0)
    local dir = arg0:match("(.*)/") or "."
    local name = dir:match("/([^/]+)$") or dir
    local root = dir

    if name == "cli" or name == "tests" then
        root = dir .. "/.."
    end

    package.path = root .. "/lib/?.lua;"
        .. root .. "/config/?.lua;"
        .. package.path

    return root
end

-- 支持 dofile 后直接调用：先手动把 lib 加入 path 再 require
function M.setup_from_lib()
    local source = debug.getinfo(1, "S").source:sub(2)
    local lib_dir = source:match("(.*/)")
    local root = lib_dir .. ".."
    package.path = root .. "/lib/?.lua;"
        .. root .. "/config/?.lua;"
        .. package.path
end

return M
