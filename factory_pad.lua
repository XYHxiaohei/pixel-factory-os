-- ============================================================
-- Monet Pad OS · Prism Edition (56x28 掌上平板 / 26x20 自适应)
-- 入口加载器：共享 CTX 架构，无 Lua 200 局部变量上限，100% 兼容：
--   工厂主机 (6699) | 音乐点唱机 (6688) | 矿队调度 (6699) | PX4 飞控 (6677)
-- ============================================================

local baseDir = ""
if shell and shell.getRunningProgram then
    baseDir = fs.getDir(shell.getRunningProgram() or "")
end

local function resolveModule(name)
    if baseDir ~= "" then
        local p = fs.combine(baseDir, name)
        if fs.exists(p) then return p end
    end
    if fs.exists(name) then return name end
    if fs.exists("/" .. name) then return "/" .. name end
    return nil
end

local CTX = {
    CONFIG  = {},
    THEMES  = {},
    FN      = {},
    GFX     = {},
    state   = {},
    baseDir = baseDir,
}

local env = setmetatable({
    CTX        = CTX,
    shell      = shell,
    multishell = multishell,
    pocket     = pocket,
}, { __index = _G })

local MODULES = {
    "pad_core.lua",
    "pad_sprites.lua",
    "pad_gfx.lua",
    "pad_home.lua",
    "pad_apps.lua",
    "pad_extra.lua",
}

for _, modName in ipairs(MODULES) do
    local path = resolveModule(modName)
    if not path then
        error("[Monet Pad OS] Missing module: " .. modName, 0)
    end
    local fn, loadErr = loadfile(path, "t", env)
    if not fn then
        error("[Monet Pad OS] Syntax error in " .. modName .. ": " .. tostring(loadErr), 0)
    end
    local ok, runErr = pcall(fn)
    if not ok then
        error("[Monet Pad OS] Runtime error in " .. modName .. ": " .. tostring(runErr), 0)
    end
end

if type(CTX.FN.main) ~= "function" then
    error("[Monet Pad OS] Entry function CTX.FN.main() not found!", 0)
end

CTX.FN.main()
