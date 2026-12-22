-- ============================================================
-- 莫奈智能厨房 · 开机自启与崩溃守护脚本 (startup.lua)
-- 请放在厨房电脑根目录 /startup.lua（与 kitchen_os.lua 同级）
-- ============================================================

local FORCE_PROGRAM = ""
local BOOT_DELAY_SEC = 1.0
local CRASH_RETRY_SEC = 5

local function resolveScript(name)
    if not name or name == "" then return nil end
    if fs.exists(name) then return name end
    if fs.exists("/" .. name) then return "/" .. name end
    local selfDir = fs.getDir(shell and shell.getRunningProgram() or "")
    if selfDir ~= "" then
        local combined = fs.combine(selfDir, name)
        if fs.exists(combined) then return combined end
    end
    return nil
end

local function detectProgram()
    local forced = resolveScript(FORCE_PROGRAM)
    if forced then return forced end
    local candidates = { "kitchen_os.lua", "code_artifact.lua", "cc.lua" }
    for _, name in ipairs(candidates) do
        local p = resolveScript(name)
        if p then return p end
    end
    return nil
end

local function clearBootScreen(title, sub, col)
    term.setBackgroundColor(colors.black)
    term.setTextColor(col or colors.lime)
    term.clear()
    term.setCursorPos(2, 2)
    print(title)
    if sub then
        term.setTextColor(colors.lightGray)
        term.setCursorPos(2, 4)
        print(sub)
    end
end

local target = detectProgram()
if not target then
    clearBootScreen("[Kitchen Watchdog]", "No target script found! Put startup.lua next to kitchen_os.lua.", colors.red)
    return
end

clearBootScreen("[Kitchen Watchdog]", "Booting " .. target .. " ...", colors.cyan)
sleep(BOOT_DELAY_SEC)

while true do
    local env = setmetatable({ shell = shell, multishell = multishell }, { __index = _G })
    local okReq, ccReq = pcall(require, "cc.require")
    if okReq and ccReq and ccReq.make then
        env.require, env.package = ccReq.make(env, fs.getDir(target))
    elseif require then
        env.require = require
        env.package = package
    end
    local fn, loadErr = loadfile(target, "t", env)
    local ok, runErr = false, loadErr
    if fn then
        ok, runErr = pcall(fn)
    end

    if ok then
        term.setBackgroundColor(colors.black)
        term.setTextColor(colors.yellow)
        term.clear()
        term.setCursorPos(1, 1)
        print("[Kitchen Watchdog] " .. target .. " exited cleanly.")
        print("Type 'startup' or 'reboot' to relaunch.")
        break
    end

    local errStr = tostring(runErr or "Unknown error")
    if errStr:lower():find("terminated", 1, true) then
        term.setBackgroundColor(colors.black)
        term.setTextColor(colors.yellow)
        term.clear()
        term.setCursorPos(1, 1)
        print("[Kitchen Watchdog] Terminated by user.")
        break
    end

    clearBootScreen("[Kitchen Watchdog] Program Error!", errStr, colors.red)
    term.setTextColor(colors.orange)
    term.setCursorPos(2, 9)
    print("Auto-restarting in " .. CRASH_RETRY_SEC .. "s (press any key to cancel)...")

    local aborted = false
    for sec = CRASH_RETRY_SEC, 1, -1 do
        term.setCursorPos(2, 10)
        term.clearLine()
        term.setTextColor(colors.white)
        write("Restarting in " .. sec .. "s ...")
        local t = os.startTimer(1)
        while true do
            local ev, p1 = os.pullEvent()
            if ev == "timer" and p1 == t then
                break
            elseif ev == "key" then
                aborted = true
                break
            end
        end
        if aborted then break end
    end

    if aborted then
        term.setBackgroundColor(colors.black)
        term.setTextColor(colors.yellow)
        term.clear()
        term.setCursorPos(1, 1)
        print("[Kitchen Watchdog] Auto-restart cancelled.")
        print("Last error: " .. errStr)
        break
    end
end
