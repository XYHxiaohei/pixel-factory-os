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
        print("  [Skip] " .. filename .. " (kept existing config)")
        return true
    end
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
print("   Pixel Factory OS Installer")
print("=================================")
term.setTextColor(colors.white)

if GITHUB_USER == "YOUR_GITHUB_USER" or GITHUB_REPO == "YOUR_REPO_NAME" then
    term.setTextColor(colors.red)
    print("\nPlease edit install.lua on GitHub and set")
    print("GITHUB_USER and GITHUB_REPO at the top!")
    return
end

local choice = nil
if pocket then
    term.setTextColor(colors.cyan)
    print("\nPocket computer detected -> installing PAD...")
    choice = "2"
else
    print("\nSelect device role:")
    print("  [1] Factory Host (Full suite)")
    print("  [2] Pocket Terminal (PAD)")
    print("  [3] Pixel Music Jukebox")
    print("  [4] Update Host Only (keep config)")
    write("\nEnter [1-4]: ")
    choice = read()
end

local plan = {}
if choice == "1" then
    plan = {
        { "startup.lua",         false },
        { "code_artifact.lua",   false },
        { "factory_config.lua",  true  },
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
    print("Cancelled.")
    return
end

print("\nDownloading...")
local allOk = true
for _, item in ipairs(plan) do
    if not downloadFile(item[1], item[2]) then
        allOk = false
    end
end

if allOk then
    term.setTextColor(colors.lime)
    print("\nDone! Rebooting in 3s...")
    sleep(3)
    os.reboot()
else
    term.setTextColor(colors.red)
    print("\nSome files failed to download.")
    print("Check that your repo is Public and filenames match.")
end

