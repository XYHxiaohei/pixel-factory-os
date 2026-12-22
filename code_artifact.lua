-- ============================================================
-- Pixel Factory OS · 模块化启动入口 (code_artifact.lua)
-- 兼容原有 startup.lua / 看门狗，无需修改任何启动脚本
-- 支持将 5 个模块放在 /os_modules/ 文件夹，或直接放在与本文件同级目录
-- ============================================================

local MODULES = {
    "os_core",
    "os_logistics",
    "os_ui",
    "os_craft",
    "os_main",
}

local baseDir = ""
if shell and shell.getRunningProgram then
    baseDir = fs.getDir(shell.getRunningProgram())
end

local function resolveModulePath(name)
    local fname = name .. ".lua"
    local candidates = {}
    if baseDir ~= "" then
        table.insert(candidates, fs.combine(baseDir, "os_modules/" .. fname))
        table.insert(candidates, fs.combine(baseDir, fname))
    end
    table.insert(candidates, "/os_modules/" .. fname)
    table.insert(candidates, "os_modules/" .. fname)
    table.insert(candidates, "/" .. fname)
    table.insert(candidates, fname)
    for _, p in ipairs(candidates) do
        if fs.exists(p) and not fs.isDir(p) then
            return p
        end
    end
    return nil
end

-- 创建隔离共享环境 CTX：跨模块变量集中在 CTX 中共享，不污染全局 _G，并透传 CraftOS shell/multishell/require
local CTX = setmetatable({
    shell      = shell,
    multishell = multishell,
    require    = require,
    package    = package,
}, { __index = _G })
CTX._OS_MODULES = MODULES

local function loadModule(name)
    local path = resolveModulePath(name)
    if not path then
        error("Missing module: " .. name .. ".lua (请放到 /os_modules/ 或根目录)", 0)
    end
    local fn, err = loadfile(path, "t", CTX)
    if not fn then
        error("Syntax error in " .. path .. ": " .. tostring(err), 0)
    end
    if setfenv then pcall(setfenv, fn, CTX) end
    local ok, runErr = pcall(fn)
    if not ok then
        error(tostring(runErr), 0)
    end
end

for _, modName in ipairs(MODULES) do
    loadModule(modName)
end
