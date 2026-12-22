-- ============================================================
-- Pixel Factory OS - One-Line Installer & Pack Manager (install.lua)
-- Pure ASCII English (works on ALL CC: Tweaked servers without Unicode mod)
-- Usage on any CC: Tweaked computer:
--   wget run https://raw.githubusercontent.com/XYHxiaohei/pixel-factory-os/main/install.lua
-- ============================================================

local GITHUB_USER   = "XYHxiaohei"
local GITHUB_REPO   = "pixel-factory-os"
local GITHUB_BRANCH = "main"

local BASE_URL = string.format(
    "https://raw.githubusercontent.com/%s/%s/%s/",
    GITHUB_USER, GITHUB_REPO, GITHUB_BRANCH
)
local API_BASE = string.format(
    "https://api.github.com/repos/%s/%s/contents/",
    GITHUB_USER, GITHUB_REPO
)

-- Optional fallback list if GitHub API is rate-limited (auto-scan is used first!)
local FALLBACK_PACKS = {
    dicts = {},
    recipes = {},
}

local function urlEncodePath(path)
    return (tostring(path):gsub("([^%w%-_%.~/])", function(c)
        return string.format("%%%02X", string.byte(c))
    end))
end

local function clearHeader(subtitle)
    term.setBackgroundColor(colors.black)
    term.clear()
    term.setCursorPos(1, 1)
    term.setTextColor(colors.yellow)
    print("=================================")
    print("   Pixel Factory OS Installer")
    if subtitle and subtitle ~= "" then
        term.setTextColor(colors.cyan)
        print("   " .. subtitle)
    end
    term.setTextColor(colors.yellow)
    print("=================================")
    term.setTextColor(colors.white)
end

local function downloadFile(remotePath, localPath, preserveIfExists, isOptional)
    local dst = localPath or remotePath
    if preserveIfExists and fs.exists(dst) then
        term.setTextColor(colors.yellow)
        print("  [Skip] " .. dst .. " (kept existing)")
        return true, false
    end
    term.setTextColor(colors.cyan)
    write("  [Get ] " .. dst .. " ... ")
    -- Always use binary mode (3rd arg = true) so UTF-8 Lua files and binary .dfpwm tapes are never corrupted
    local res, err = http.get(BASE_URL .. urlEncodePath(remotePath), nil, true)
    if not res then
        if isOptional then
            term.setTextColor(colors.orange)
            print("SKIP (" .. tostring(err) .. ")")
            return true, true
        end
        term.setTextColor(colors.red)
        print("FAIL (" .. tostring(err) .. ")")
        return false, false
    end
    local body = res.readAll()
    res.close()
    if not body or #body == 0 then
        if isOptional then
            term.setTextColor(colors.orange)
            print("SKIP (empty)")
            return true, true
        end
        term.setTextColor(colors.red)
        print("FAIL (empty response)")
        return false, false
    end
    local parent = fs.getDir(dst)
    if parent and parent ~= "" and not fs.exists(parent) then
        fs.makeDir(parent)
    end
    local f = fs.open(dst, "wb")
    if not f then
        term.setTextColor(colors.red)
        print("WRITE ERR")
        return false, false
    end
    f.write(body)
    f.close()
    term.setTextColor(colors.lime)
    print(string.format("OK (%.1fKB)", #body / 1024))
    return true, false
end

local function fetchRepoFolderLua(folderName)
    local url = API_BASE .. urlEncodePath(folderName) .. "?ref=" .. urlEncodePath(GITHUB_BRANCH)
    local res, err = http.get(url, { ["User-Agent"] = "CC-Pixel-Factory-Installer" })
    if res then
        local raw = res.readAll()
        res.close()
        local data = textutils and textutils.unserialiseJSON and textutils.unserialiseJSON(raw) or nil
        if type(data) == "table" and #data > 0 then
            local list = {}
            for _, item in ipairs(data) do
                if type(item) == "table" and item.type == "file" and type(item.name) == "string" then
                    if item.name:sub(-4):lower() == ".lua" then
                        table.insert(list, {
                            name = item.name,
                            size = tonumber(item.size) or 0
                        })
                    end
                end
            end
            table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
            return list, nil
        end
    end
    local fb = FALLBACK_PACKS[folderName] or {}
    if #fb > 0 then
        local list = {}
        for _, fn in ipairs(fb) do
            table.insert(list, { name = fn, size = 0 })
        end
        return list, "using fallback list"
    end
    return {}, err or "Folder not found or empty on GitHub"
end

-- Level 3: Pack Picker inside /dicts or /recipes
local function runPackFolderMenu(folderName, title)
    while true do
        clearHeader("Packs > " .. title)
        term.setTextColor(colors.cyan)
        print("\nScanning GitHub /" .. folderName .. "/ ...")
        local packs, warn = fetchRepoFolderLua(folderName)

        clearHeader("Packs > " .. title)
        if warn then
            term.setTextColor(colors.orange)
            print("Note: " .. tostring(warn))
        end

        if #packs == 0 then
            term.setTextColor(colors.orange)
            print("\nNo .lua packs found in /" .. folderName .. "/ on GitHub.")
            term.setTextColor(colors.lightGray)
            print("Upload .lua files to /" .. folderName .. "/ in your repo")
            print("and they will appear here automatically!")
            term.setTextColor(colors.white)
            write("\nPress Enter to go back...")
            read()
            return
        end

        print("\nAvailable /" .. folderName .. "/ packs (" .. #packs .. "):")
        term.setTextColor(colors.lime)
        print("  [A] Download ALL packs")
        term.setTextColor(colors.white)
        for i, pk in ipairs(packs) do
            local sz = (pk.size > 0) and string.format(" (%.1fKB)", pk.size / 1024) or ""
            local mark = fs.exists(folderName .. "/" .. pk.name) and " [installed]" or ""
            print(string.format("  [%d] %s%s%s", i, pk.name, sz, mark))
        end
        term.setTextColor(colors.lightGray)
        print("  [0] Back")
        term.setTextColor(colors.white)
        write("\nPick # (e.g. 1 or 1 2 or A, 0=Back): ")
        local ans = (read() or ""):gsub("^%s+", ""):gsub("%s+$", "")

        if ans == "" or ans == "0" then
            return
        end

        local targets = {}
        if ans:lower() == "a" or ans:lower() == "all" then
            for _, pk in ipairs(packs) do table.insert(targets, pk.name) end
        else
            for tok in ans:gmatch("[^,%s]+") do
                local idx = tonumber(tok)
                if idx and packs[idx] then
                    table.insert(targets, packs[idx].name)
                end
            end
        end

        if #targets == 0 then
            term.setTextColor(colors.orange)
            print("Invalid selection.")
            sleep(1.2)
        else
            if not fs.exists(folderName) then fs.makeDir(folderName) end
            print("\nDownloading to /" .. folderName .. "/ ...")
            local okCnt = 0
            for _, fn in ipairs(targets) do
                if downloadFile(folderName .. "/" .. fn, folderName .. "/" .. fn, false, false) then
                    okCnt = okCnt + 1
                end
            end
            term.setTextColor(colors.lime)
            print(string.format("\nInstalled %d/%d pack(s)!", okCnt, #targets))
            term.setTextColor(colors.lightGray)
            if folderName == "dicts" then
                print("Tip: Click [Scan/Refresh] on monitor to reload dicts.")
            else
                print("Tip: Reboot host computer to load new recipes.")
            end
            write("\nPress Enter to continue...")
            read()
        end
    end
end

-- Level 2: Mod Packs Category Menu
local function runModPacksMenu()
    while true do
        clearHeader("Mod Packs (Dicts & Recipes)")
        print("\nSelect pack category:")
        print("  [1] Language / Dict Packs  (/dicts/*.lua)")
        print("  [2] Mod Recipe Packs       (/recipes/*.lua)")
        print("  [3] Update Vanilla Base Dict & Recipes")
        term.setTextColor(colors.lightGray)
        print("  [0] Back to Main Menu")
        term.setTextColor(colors.white)
        write("\nEnter [0-3]: ")
        local sub = read()
        if sub == "1" then
            runPackFolderMenu("dicts", "Dict Packs")
        elseif sub == "2" then
            runPackFolderMenu("recipes", "Recipe Packs")
        elseif sub == "3" then
            print("\nUpdating base vanilla dict & recipes...")
            downloadFile("factory_dict.lua", "factory_dict.lua", false, false)
            downloadFile("factory_recipes.lua", "factory_recipes.lua", false, false)
            term.setTextColor(colors.lime)
            print("\nBase dict & recipes updated!")
            write("Press Enter to continue...")
            read()
        elseif sub == "0" or sub == "" then
            return
        end
    end
end

-- Level 1: Main Entry
clearHeader()

local choice = nil
if pocket then
    term.setTextColor(colors.cyan)
    print("\nPocket computer detected -> installing PAD...")
    choice = "2"
else
    while true do
        clearHeader("Main Menu")
        print("\nSelect action:")
        print("  [1] Factory Host (Full suite)")
        print("  [2] Pocket Terminal (PAD)")
        print("  [3] Pixel Music Jukebox")
        print("  [4] Update Host Only (keep config)")
        print("  [5] Vault Terminal #2 (Standalone)")
        print("  [6] Kitchen OS (Monet Kitchen)")
        print("  [7] Skyport OS v7 (Tycoon Game)")
        term.setTextColor(colors.cyan)
        print("  [8] Mod Packs (Dicts & Recipes)  >")
        term.setTextColor(colors.lightGray)
        print("  [0] Exit")
        term.setTextColor(colors.white)
        write("\nEnter [0-8]: ")
        choice = read()
        if choice == "8" then
            runModPacksMenu()
        elseif choice == "0" or choice == "" then
            term.setTextColor(colors.orange)
            print("Exited.")
            return
        elseif choice == "1" or choice == "2" or choice == "3" or choice == "4"
            or choice == "5" or choice == "6" or choice == "7" then
            break
        end
    end
end

-- Entry format: { remotePath, localPath, preserveIfExists, isOptional }
local plan = {}
if choice == "1" then
    if not fs.exists("dicts") then fs.makeDir("dicts") end
    if not fs.exists("recipes") then fs.makeDir("recipes") end
    plan = {
        { "startup.lua",         "startup.lua",         false, false },
        { "code_artifact.lua",   "code_artifact.lua",   false, false },
        { "os_core.lua",         "os_core.lua",         false, false },
        { "os_craft.lua",        "os_craft.lua",        false, false },
        { "os_logistics.lua",    "os_logistics.lua",    false, false },
        { "os_ui.lua",           "os_ui.lua",           false, false },
        { "os_main.lua",         "os_main.lua",         false, false },
        { "factory_config.lua",  "factory_config.lua",  true,  false },
        { "factory_dict.lua",    "factory_dict.lua",    false, false },
        { "factory_recipes.lua", "factory_recipes.lua", false, false },
    }
elseif choice == "2" then
    plan = {
        { "startup_pad.lua", "startup.lua",     false, false },
        { "factory_pad.lua", "factory_pad.lua", false, false },
        { "pad_core.lua",    "pad_core.lua",    false, false },
        { "pad_gfx.lua",     "pad_gfx.lua",     false, false },
        { "pad_sprites.lua", "pad_sprites.lua", false, false },
        { "pad_home.lua",    "pad_home.lua",    false, false },
        { "pad_apps.lua",    "pad_apps.lua",    false, false },
        { "pad_extra.lua",   "pad_extra.lua",   false, false },
    }
elseif choice == "3" then
    plan = {
        { "startup.lua",    "startup.lua",    false, false },
        { "cc.lua",         "cc.lua",         false, false },
        { "music_list.lua", "music_list.lua", true,  false },
    }
elseif choice == "4" then
    plan = {
        { "startup.lua",       "startup.lua",       false, false },
        { "code_artifact.lua", "code_artifact.lua", false, false },
        { "os_core.lua",       "os_core.lua",       false, false },
        { "os_craft.lua",      "os_craft.lua",      false, false },
        { "os_logistics.lua",  "os_logistics.lua",  false, false },
        { "os_ui.lua",         "os_ui.lua",         false, false },
        { "os_main.lua",       "os_main.lua",       false, false },
    }
elseif choice == "5" then
    plan = {
        { "startup_vault.lua", "startup.lua",       false, false },
        { "factory_vault.lua", "factory_vault.lua", false, false },
        { "vault_config.lua",  "vault_config.lua",  true,  false },
    }
elseif choice == "6" then
    plan = {
        { "startup_kitchen.lua", "startup.lua",         false, false },
        { "kitchen_os.lua",      "kitchen_os.lua",      false, false },
        { "kitchen_config.lua",  "kitchen_config.lua",  true,  false },
        { "kitchen_recipes.lua", "kitchen_recipes.lua", false, false },
        { "kos_core.lua",        "kos_core.lua",        false, false },
        { "kos_cook.lua",        "kos_cook.lua",        false, false },
        { "kos_logistics.lua",   "kos_logistics.lua",   false, false },
        { "kos_ui.lua",          "kos_ui.lua",          false, false },
        { "kos_main.lua",        "kos_main.lua",        false, false },
    }
elseif choice == "7" then
    if not fs.exists("skyport") then fs.makeDir("skyport") end
    if not fs.exists("skyport/tapes") then fs.makeDir("skyport/tapes") end
    plan = {
        { "startup_skyport.lua",            "startup.lua",                    false, false },
        { "skyport_tycoon.lua",             "skyport_tycoon.lua",             false, false },
        { "skyport/config.lua",             "skyport/config.lua",             false, false },
        { "skyport/state.lua",              "skyport/state.lua",              false, false },
        { "skyport/ui.lua",                 "skyport/ui.lua",                 false, false },
        { "skyport/world.lua",              "skyport/world.lua",              false, false },
        { "skyport/market.lua",             "skyport/market.lua",             false, false },
        { "skyport/cabin.lua",              "skyport/cabin.lua",              false, false },
        { "skyport/salvage.lua",            "skyport/salvage.lua",            false, false },
        { "skyport/pages.lua",              "skyport/pages.lua",              false, false },
        { "skyport/tapes/aurora_syn.dfpwm", "skyport/tapes/aurora_syn.dfpwm", false, true  },
        { "skyport/tapes/cloud_jazz.dfpwm", "skyport/tapes/cloud_jazz.dfpwm", false, true  },
        { "skyport/tapes/desert_sun.dfpwm", "skyport/tapes/desert_sun.dfpwm", false, true  },
        { "skyport/tapes/nordic_fog.dfpwm", "skyport/tapes/nordic_fog.dfpwm", false, true  },
        { "skyport/tapes/rain_night.dfpwm", "skyport/tapes/rain_night.dfpwm", false, true  },
        { "skyport/tapes/sunset_hwy.dfpwm", "skyport/tapes/sunset_hwy.dfpwm", false, true  },
    }
end

print("\nDownloading...")
local allOk = true
local skippedOpt = 0
for _, item in ipairs(plan) do
    local ok, wasSkipped = downloadFile(item[1], item[2], item[3], item[4])
    if not ok then
        allOk = false
    elseif wasSkipped then
        skippedOpt = skippedOpt + 1
    end
end

if allOk then
    if skippedOpt > 0 then
        term.setTextColor(colors.orange)
        print(string.format("\nNote: %d optional audio file(s) skipped.", skippedOpt))
    end
    term.setTextColor(colors.lime)
    print("\nDone! Rebooting in 3s...")
    sleep(3)
    os.reboot()
else
    term.setTextColor(colors.red)
    print("\nSome required files failed to download.")
    print("Check that your repo is Public and filenames match.")
end
