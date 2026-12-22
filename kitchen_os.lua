-- ============================================================
-- 莫奈智能厨房 / Monet Kitchen OS v2.0 (工厂同款模块化架构)
-- 兼容 startup.lua 看门狗，自动按序加载 5 个核心模块
-- ============================================================

local MODULES = {
    "kos_core",
    "kos_logistics",
    "kos_cook",
    "kos_ui",
    "kos_main",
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

-- 共享隔离环境 CTX：跨模块变量集中在 CTX 中共享，不污染全局 _G
local CTX = setmetatable({
    shell      = shell,
    multishell = multishell,
    require    = require,
    package    = package,
}, { __index = _G })
CTX._KOS_MODULES = MODULES

local function loadModule(name)
    local path = resolveModulePath(name)
    if not path then
        error("Missing module: " .. name .. ".lua", 0)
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
