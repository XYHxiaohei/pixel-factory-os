-- ============================================================
-- Pixel Factory OS — 一键在线装机 / 热更新脚本 (install.lua)
-- 用法：在 CC: Tweaked 电脑里输入：
--   wget run https://raw.githubusercontent.com/你的用户名/你的仓库名/main/install.lua
-- ============================================================

-- [只需改这两行！] 换成你自己的 GitHub 用户名和仓库名
local GITHUB_USER   = "XYHxiaohei"
local GITHUB_REPO   = "pixel-factory-os"
local GITHUB_BRANCH = "main"

local BASE_URL = string.format(
    "https://raw.githubusercontent.com/%s/%s/%s/",
    GITHUB_USER, GITHUB_REPO, GITHUB_BRANCH
)

local function downloadFile(filename, preserveIfExists)
    if preserveIfExists and fs.exists(filename) then
        term.setTextColor(colors.yellow)
        print("  [Skip] " .. filename .. " (已存在，保留你的配置)")
        return true
    end
    -- CC 的 wget 不会自动覆盖已有文件，更新前先删旧文件
    if fs.exists(filename) then
        fs.delete(filename)
    end
    term.setTextColor(colors.cyan)
    write("  [Get ] " .. filename .. " ... ")
    local res, err = http.get(BASE_URL .. filename)
    if not res then
        term.setTextColor(colors.red)
        print("FAIL (" .. tostring(err) .. ")")
        return false
    end
    local body = res.readAll()
    res.close()
    local f = fs.open(filename, "wb")
    if not f then
        term.setTextColor(colors.red)
        print("WRITE ERR")
        return false
    end
    f.write(body)
    f.close()
    term.setTextColor(colors.lime)
    print("OK (" .. #body .. "B)")
    return true
end

term.setBackgroundColor(colors.black)
term.clear()
term.setCursorPos(1, 1)

term.setTextColor(colors.yellow)
print("=================================")
print("   Pixel Factory OS 一键装机")
print("=================================")
term.setTextColor(colors.white)

if GITHUB_USER == "你的GitHub用户名" or GITHUB_REPO == "你的仓库名" then
    term.setTextColor(colors.red)
    print("\n请先在 GitHub 上打开 install.lua，")
    print("把顶部的 GITHUB_USER 和 GITHUB_REPO")
    print("改成你自己的用户名和仓库名！")
    return
end

-- 口袋电脑自动默认装 PAD，台式电脑弹出角色菜单
local choice = nil
if pocket then
    term.setTextColor(colors.cyan)
    print("\n检测到口袋电脑，自动安装 Pixel OS PAD...")
    choice = "2"
else
    print("\n请选择这台电脑的角色：")
    print("  [1] 工厂主控主机 (全套)")
    print("  [2] 口袋电脑终端 (PAD)")
    print("  [3] Pixel 音乐点唱机")
    print("  [4] 仅更新主控 (不动配置/配方)")
    write("\n输入数字 [1-4]: ")
    choice = read()
end

local plan = {}
if choice == "1" then
    plan = {
        { "startup.lua",         false },
        { "code_artifact.lua",   false },
        { "factory_config.lua",  true  }, -- 已存在则保留！
        { "factory_dict.lua",    false },
        { "factory_recipes.lua", false },
    }
elseif choice == "2" then
    plan = {
        { "startup.lua",     false },
        { "factory_pad.lua", false },
    }
elseif choice == "3" then
    plan = {
        { "startup.lua", false },
        { "cc.lua",      false },
    }
elseif choice == "4" then
    plan = {
        { "startup.lua",       false },
        { "code_artifact.lua", false },
    }
else
    term.setTextColor(colors.orange)
    print("已取消。")
    return
end

print("\n开始下载...")
local allOk = true
for _, item in ipairs(plan) do
    if not downloadFile(item[1], item[2]) then
        allOk = false
    end
end

if allOk then
    term.setTextColor(colors.lime)
    print("\n安装/更新完成！3 秒后自动重启...")
    sleep(3)
    os.reboot()
else
    term.setTextColor(colors.red)
    print("\n部分文件下载失败，请检查仓库是否为 Public")
    print("以及仓库里是否存在对应文件名。")
end
