-- ============================================================
-- 万能自动加工中心 · 开机自启与崩溃守护脚本 (startup.lua)
-- 请作为独立文件放在电脑根目录 /startup.lua（与 code_artifact.lua 同级）
-- 放好后在电脑命令行输入 reboot（或长按 Ctrl+R 重启）即可自动拉起！
-- ============================================================

-- 如需强制指定启动程序（如 "code_artifact.lua" / "factory_pad.lua" / "cc.lua"），填在下面引号里；留空则自动识别
local FORCE_PROGRAM = ""
local BOOT_DELAY_SEC = 1.0     -- 开机等待网线外设和大屏全部就绪（秒）
local CRASH_RETRY_SEC = 5      -- 异常崩溃后自动重启倒计时（秒）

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
    local candidates = (pocket ~= nil)
        and { "factory_pad.lua", "code_artifact.lua" }
        or  { "code_artifact.lua", "factory_vault.lua", "cc.lua", "factory_pad.lua" }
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
    clearBootScreen("[Factory Watchdog]", "No target script found! Put startup.lua next to code_artifact.lua.", colors.red)
    return
end

-- 开机缓冲，防止区块刚加载时外设未挂载完全
clearBootScreen("[Factory Watchdog]", "Booting " .. target .. " ...", colors.cyan)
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
        print("[Watchdog] " .. target .. " exited cleanly.")
        print("Type 'startup' or 'reboot' to relaunch.")
        break
    end

    local errStr = tostring(runErr or "Unknown error")
    if errStr:lower():find("terminated", 1, true) then
        term.setBackgroundColor(colors.black)
        term.setTextColor(colors.yellow)
        term.clear()
        term.setCursorPos(1, 1)
        print("[Watchdog] Terminated by user.")
        break
    end

    -- 捕获真实语法/运行报错：停在屏幕上显示并 5 秒自动重启（按任意键可中止回到命令行）
    clearBootScreen("[Watchdog] Program Error!", errStr, colors.red)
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
        print("[Watchdog] Auto-restart cancelled.")
        print("Last error: " .. errStr)
        break
    end
end
