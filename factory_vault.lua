-- ============================================================
-- Pixel Factory OS - Independent Vault Terminal (Computer #2)
-- Dedicated 2nd-computer warehouse terminal with its own I/O chest.
-- Shares the Wired Modem Network with Host #1 (zero lag during crafting).
-- ============================================================

local CONFIG = {
    -- Language: false = pure ASCII English (works on vanilla CC:Tweaked),
    --           true  = Chinese UI (requires CC:Tweaked Unicode Support)
    ENABLE_CN_UI        = false,
    CN_CHAR_WIDTH       = 2,

    -- Hardware bindings (leave "" to auto-detect)
    -- IO_CHEST: Dedicated pickup & deposit chest for Computer #2.
    --   If "", auto-detects any chest/barrel placed directly next to Computer #2.
    --   If on the wired network, set its exact peripheral name e.g. "minecraft:chest_9".
    IO_CHEST            = "",
    MONITOR             = "",
    MONITOR_TEXT_SCALE  = 0.5,

    -- Optional explicit storage list (if empty, auto-scans warehouses on network)
    -- Tip: You can also drop Host #1's factory_config.lua on Computer #2 to
    --      automatically inherit STORAGES & exclude Host #1's stations/output chest.
    STORAGES            = {},
    EXCLUDE_PERIPHERALS = {},

    -- Communication channel with Host #1 (works over BOTH wired & wireless modems)
    WIRELESS_CHANNEL    = 6699,
    AUTO_REFRESH_SEC    = 12,

    -- Optional external files
    VAULT_CONFIG_FILE   = "vault_config.lua",
    HOST_CONFIG_FILE    = "factory_config.lua",
    DICT_FILE           = "factory_dict.lua",
    DICT_DIR            = "dicts",
    FAVS_SAVE_FILE      = "/vault2_favs.cfg",
    KITS_SAVE_FILE      = "/vault2_kits.cfg",
    DICT_CACHE_FILE     = "/vault2_dict_cache.cfg",
}

local unpackFn = table.unpack or unpack

-- ============================================================
-- [1. Material You Themes & UTF-8 / Translation Helpers]
-- ============================================================
local THEMES = {
    {
        name = "Sage", cn = "鼠尾草",
        pal = {
            [colors.black]     = 0x111412, [colors.gray]      = 0x1B201D,
            [colors.lightGray] = 0x262E29, [colors.white]     = 0xE2E8E3,
            [colors.brown]     = 0x8F9A93, [colors.lime]      = 0xA6D5B0,
            [colors.green]     = 0x294833, [colors.cyan]      = 0x7DC4C4,
            [colors.lightBlue] = 0x223E40, [colors.orange]    = 0xEAB676,
            [colors.yellow]    = 0xE9D285, [colors.red]       = 0xF29492,
            [colors.purple]    = 0xC6B5E8, [colors.blue]      = 0x2A322D,
            [colors.magenta]   = 0x3D2E54, [colors.pink]      = 0x4E282A,
        }
    },
    {
        name = "Lavender", cn = "薰衣草",
        pal = {
            [colors.black]     = 0x141218, [colors.gray]      = 0x1E1B24,
            [colors.lightGray] = 0x2B2734, [colors.white]     = 0xE6E1EB,
            [colors.brown]     = 0x958F9E, [colors.lime]      = 0xC8B6FF,
            [colors.green]     = 0x3A2E5C, [colors.cyan]      = 0x8ECAE6,
            [colors.lightBlue] = 0x243A47, [colors.orange]    = 0xF2B880,
            [colors.yellow]    = 0xEFE096, [colors.red]       = 0xF29B9B,
            [colors.purple]    = 0xE2B4F5, [colors.blue]      = 0x312C3B,
            [colors.magenta]   = 0x493259, [colors.pink]      = 0x522C34,
        }
    },
    {
        name = "Sky", cn = "晴空蓝",
        pal = {
            [colors.black]     = 0x101418, [colors.gray]      = 0x192026,
            [colors.lightGray] = 0x242F38, [colors.white]     = 0xE1E8EE,
            [colors.brown]     = 0x8C99A6, [colors.lime]      = 0x8CCBF2,
            [colors.green]     = 0x1F3E54, [colors.cyan]      = 0x8CE0C8,
            [colors.lightBlue] = 0x1E3F39, [colors.orange]    = 0xF0BA78,
            [colors.yellow]    = 0xECD68A, [colors.red]       = 0xF09595,
            [colors.purple]    = 0xB8B5F2, [colors.blue]      = 0x27333D,
            [colors.magenta]   = 0x333257, [colors.pink]      = 0x4F2A30,
        }
    },
    {
        name = "Brass", cn = "黄铜黑",
        pal = {
            [colors.black]     = 0x161310, [colors.gray]      = 0x211D18,
            [colors.lightGray] = 0x2F2922, [colors.white]     = 0xECE4D9,
            [colors.brown]     = 0xA39686, [colors.lime]      = 0xE2B96F,
            [colors.green]     = 0x4A3A1E, [colors.cyan]      = 0x88C9B9,
            [colors.lightBlue] = 0x223E38, [colors.orange]    = 0xE68A5C,
            [colors.yellow]    = 0xF2D488, [colors.red]       = 0xE8827E,
            [colors.purple]    = 0xC9A9DF, [colors.blue]      = 0x362F27,
            [colors.magenta]   = 0x44324F, [colors.pink]      = 0x4D2726,
        }
    },
}

local CN_ITEMS  = {}
local CN_FLUIDS = {}
local CN_MODS   = {
    minecraft = "原版", create = "机械动力", mekanism = "通用机械",
    ae2 = "应用能源2", refinedstorage = "精致存储", immersiveengineering = "沉浸工程",
    farmersdelight = "农夫乐事", thermal = "热力膨胀", storagedrawers = "储物抽屉",
    sophisticatedstorage = "精妙存储", functionalstorage = "功能性存储",
}

local function tr(en, cn)
    if CONFIG.ENABLE_CN_UI and cn then return cn end
    return en
end

local function loadLuaTable(path)
    if not path or not fs.exists(path) then return nil end
    local ok, res = pcall(dofile, path)
    if ok and type(res) == "table" then return res end
    return nil
end

local function loadExternalConfigs()
    -- 1. Optional host factory_config.lua (for shared STORAGES, EXCLUDE, ENABLE_CN_UI, WIRELESS_CHANNEL)
    local hcfg = loadLuaTable(CONFIG.HOST_CONFIG_FILE)
    if hcfg then
        if hcfg.ENABLE_CN_UI ~= nil then CONFIG.ENABLE_CN_UI = hcfg.ENABLE_CN_UI end
        if hcfg.CN_CHAR_WIDTH then CONFIG.CN_CHAR_WIDTH = hcfg.CN_CHAR_WIDTH end
        if hcfg.WIRELESS_CHANNEL then CONFIG.WIRELESS_CHANNEL = hcfg.WIRELESS_CHANNEL end
        if type(hcfg.STORAGES) == "table" and #hcfg.STORAGES > 0 and #CONFIG.STORAGES == 0 then
            CONFIG.STORAGES = hcfg.STORAGES
        end
        local ex = {}
        for _, v in ipairs(CONFIG.EXCLUDE_PERIPHERALS) do ex[v] = true end
        local function addEx(v)
            if type(v) == "string" and v ~= "" then ex[v] = true end
        end
        addEx(hcfg.OUTPUT_CHEST)
        addEx(hcfg.INPUT_CHEST)
        addEx(hcfg.DEPLOY_DEPOT)
        addEx(hcfg.DEPLOY_TOOL)
        addEx(hcfg.PRESS_DEPOT)
        addEx(hcfg.SPOUT_DEPOT)
        addEx(hcfg.SPOUT_BLOCK)
        addEx(hcfg.WASH_DEPOT)
        addEx(hcfg.SMELT_DEPOT)
        addEx(hcfg.SMOKE_DEPOT)
        addEx(hcfg.HAUNT_DEPOT)
        addEx(hcfg.MIX_BASIN)
        addEx(hcfg.MIX_FEEDER)
        addEx(hcfg.COMPACT_BASIN)
        addEx(hcfg.COMPACT_FEEDER)
        addEx(hcfg.CRUSH_IN)
        addEx(hcfg.CRUSH_OUT)
        addEx(hcfg.SAW_IN)
        addEx(hcfg.SAW_OUT)
        addEx(hcfg.CRAFTER_OUT)
        if type(hcfg.CRAFTER_GRID) == "table" then
            for _, row in pairs(hcfg.CRAFTER_GRID) do
                if type(row) == "table" then
                    for _, cell in pairs(row) do addEx(cell) end
                end
            end
        end
        CONFIG._excludeSet = ex
    else
        local ex = {}
        for _, v in ipairs(CONFIG.EXCLUDE_PERIPHERALS) do ex[v] = true end
        CONFIG._excludeSet = ex
    end

    -- 2. Dedicated vault_config.lua overrides everything
    local vcfg = loadLuaTable(CONFIG.VAULT_CONFIG_FILE)
    if vcfg then
        for k, v in pairs(vcfg) do
            CONFIG[k] = v
        end
        if type(vcfg.EXCLUDE_PERIPHERALS) == "table" then
            for _, v in ipairs(vcfg.EXCLUDE_PERIPHERALS) do
                if type(v) == "string" and v ~= "" then CONFIG._excludeSet[v] = true end
            end
        end
    end

    -- 3. Optional local Chinese dictionary + cached host dictionary + /dicts/ packs
    local function mergeDict(d)
        if type(d) ~= "table" then return end
        local it = d.ITEM_CN or d.ITEMS
        local fl = d.FLUID_CN or d.FLUIDS
        local md = d.MOD_CN or d.MODS
        if type(it) == "table" then
            for k, v in pairs(it) do CN_ITEMS[k] = v end
        end
        if type(fl) == "table" then
            for k, v in pairs(fl) do CN_FLUIDS[k] = v end
        end
        if type(md) == "table" then
            for k, v in pairs(md) do CN_MODS[tostring(k):lower()] = v end
        end
    end
    if CONFIG.DICT_CACHE_FILE and fs.exists(CONFIG.DICT_CACHE_FILE) then
        pcall(function()
            local f = fs.open(CONFIG.DICT_CACHE_FILE, "r")
            if f then
                local cached = textutils.unserialize(f.readAll())
                f.close()
                if type(cached) == "table" then
                    if cached.enableCn ~= nil then CONFIG.ENABLE_CN_UI = cached.enableCn end
                    if cached.cnWidth then CONFIG.CN_CHAR_WIDTH = cached.cnWidth end
                    mergeDict(cached)
                end
            end
        end)
    end
    mergeDict(loadLuaTable(CONFIG.DICT_FILE))
    if CONFIG.DICT_DIR and fs.exists(CONFIG.DICT_DIR) and fs.isDir(CONFIG.DICT_DIR) then
        for _, fn in ipairs(fs.list(CONFIG.DICT_DIR)) do
            if fn:sub(-4) == ".lua" then
                mergeDict(loadLuaTable(fs.combine(CONFIG.DICT_DIR, fn)))
            end
        end
    end
end

local function utf8Width(s)
    s = tostring(s or "")
    local w, i, len = 0, 1, #s
    local cnW = CONFIG.CN_CHAR_WIDTH or 2
    while i <= len do
        local b = s:byte(i)
        if b < 128 then
            w = w + 1; i = i + 1
        elseif b < 224 then
            w = w + 1; i = i + 2
        elseif b < 240 then
            w = w + cnW; i = i + 3
        else
            w = w + cnW; i = i + 4
        end
    end
    return w
end

local function utf8Trunc(s, maxW)
    s = tostring(s or "")
    if maxW <= 0 then return "" end
    if utf8Width(s) <= maxW then return s end
    local res, w, i, len = {}, 0, 1, #s
    local cnW = CONFIG.CN_CHAR_WIDTH or 2
    local lim = math.max(1, maxW - 1)
    while i <= len do
        local b = s:byte(i)
        local step, cw = 1, 1
        if b < 128 then step, cw = 1, 1
        elseif b < 224 then step, cw = 2, 1
        elseif b < 240 then step, cw = 3, cnW
        else step, cw = 4, cnW end
        if w + cw > lim then break end
        table.insert(res, s:sub(i, i + step - 1))
        w = w + cw
        i = i + step
    end
    return table.concat(res) .. "."
end

local function shortName(id)
    local s = tostring(id or "")
    local bare = s:match(":(.+)$") or s
    bare = bare:gsub("_", " ")
    return bare:gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end)
end

local function itemDisplayName(id)
    if CONFIG.ENABLE_CN_UI and CN_ITEMS[id] then return CN_ITEMS[id] end
    return shortName(id)
end

local function fluidDisplayName(id)
    if CONFIG.ENABLE_CN_UI and CN_FLUIDS[id] then return CN_FLUIDS[id] end
    return shortName(id)
end

local function modDisplayName(ns)
    if ns == "__fav__" then return tr("Fav", "★常用") end
    if ns == "all" then return tr("All", "全部") end
    if CONFIG.ENABLE_CN_UI and CN_MODS[ns] then return CN_MODS[ns] end
    return shortName(ns)
end

local function formatQty(n)
    n = math.floor(tonumber(n) or 0)
    if n >= 1000000 then return string.format("%.1fM", n / 1000000) end
    if n >= 10000 then return string.format("%.1fk", n / 1000) end
    return tostring(n)
end

local function formatSu(n)
    n = math.floor(tonumber(n) or 0)
    if n >= 1000000 then return string.format("%.1fM", n / 1000000) end
    if n >= 1000 then return string.format("%.1fk", n / 1000) end
    return tostring(n)
end

-- ============================================================
-- [2. Concurrency & Hardware Discovery]
-- ============================================================
local function parallelRun(tasks)
    if not tasks or #tasks == 0 then return end
    if #tasks == 1 then tasks[1]() return end
    if parallel and parallel.waitForAll then
        parallel.waitForAll(unpackFn(tasks))
    else
        for _, fn in ipairs(tasks) do fn() end
    end
end

local STORAGES = {}
local TANKS = {}
local STRESSOMETERS = {}
local SPEEDOMETERS = {}
local SPEED_CONTROLLERS = {}
local MODEMS = {}
local ioChest = { name = nil, wrap = nil }
local monitor = nil
local monitorName = nil

local SIDES = { "left", "right", "top", "bottom", "front", "back" }

local function isProcessingPeripheral(name, pType)
    local low = (tostring(name or "") .. " " .. tostring(pType or "")):lower()
    for _, kw in ipairs({
        "depot", "basin", "deployer", "crafter", "spout", "millstone",
        "crushing", "chute", "funnel", "belt", "burner", "furnace",
        "hopper", "dropper", "dispenser", "saw", "press", "mixer"
    }) do
        if low:find(kw, 1, true) then return true end
    end
    return false
end

local function isWarehousePeripheral(name, pType)
    if isProcessingPeripheral(name, pType) then return false end
    local low = (tostring(name or "") .. " " .. tostring(pType or "")):lower()
    for _, kw in ipairs({
        "vault", "chest", "barrel", "drawer", "crate", "storage", "shulker", "cabinet", "box"
    }) do
        if low:find(kw, 1, true) then return true end
    end
    return false
end

local function scanNetwork()
    STORAGES = {}
    TANKS = {}
    STRESSOMETERS = {}
    SPEEDOMETERS = {}
    SPEED_CONTROLLERS = {}
    MODEMS = {}
    ioChest = { name = nil, wrap = nil }
    monitor = nil
    monitorName = nil

    local exclude = CONFIG._excludeSet or {}

    -- 1. Open all modems (wired + wireless) on WIRELESS_CHANNEL for Host #1 sync
    for _, name in ipairs(peripheral.getNames()) do
        if peripheral.getType(name) == "modem" then
            local m = peripheral.wrap(name)
            if m and m.open then
                pcall(m.open, CONFIG.WIRELESS_CHANNEL)
                table.insert(MODEMS, m)
            end
        end
    end

    -- 2. Bind monitor (explicit > adjacent side > any monitor)
    if CONFIG.MONITOR and CONFIG.MONITOR ~= "" and peripheral.isPresent(CONFIG.MONITOR) then
        monitorName = CONFIG.MONITOR
        monitor = peripheral.wrap(monitorName)
    else
        for _, side in ipairs(SIDES) do
            if peripheral.isPresent(side) and peripheral.getType(side) == "monitor" then
                monitorName = side
                monitor = peripheral.wrap(side)
                break
            end
        end
        if not monitor then
            for _, name in ipairs(peripheral.getNames()) do
                if peripheral.getType(name) == "monitor" then
                    monitorName = name
                    monitor = peripheral.wrap(name)
                    break
                end
            end
        end
    end
    if monitor and monitor.setTextScale then
        pcall(monitor.setTextScale, CONFIG.MONITOR_TEXT_SCALE or 0.5)
    end

    -- 3. Bind Computer #2's dedicated IO_CHEST (explicit > adjacent inventory)
    if CONFIG.IO_CHEST and CONFIG.IO_CHEST ~= "" and peripheral.isPresent(CONFIG.IO_CHEST) then
        local w = peripheral.wrap(CONFIG.IO_CHEST)
        if w and w.list and w.pushItems then
            ioChest.name = CONFIG.IO_CHEST
            ioChest.wrap = w
        end
    else
        for _, side in ipairs(SIDES) do
            if peripheral.isPresent(side) then
                local pType = peripheral.getType(side)
                if pType ~= "modem" and pType ~= "monitor" then
                    local w = peripheral.wrap(side)
                    if w and w.list and w.pushItems and not isProcessingPeripheral(side, pType) then
                        ioChest.name = side
                        ioChest.wrap = w
                        break
                    end
                end
            end
        end
    end

    -- 4. Bind STORAGES (explicit whitelist or auto-discover warehouses excluding IO_CHEST & stations)
    local addedStorage = {}
    if type(CONFIG.STORAGES) == "table" and #CONFIG.STORAGES > 0 then
        for _, name in ipairs(CONFIG.STORAGES) do
            if name ~= ioChest.name and not exclude[name] and peripheral.isPresent(name) then
                local w = peripheral.wrap(name)
                if w and w.list and w.pushItems then
                    table.insert(STORAGES, { name = name, wrap = w })
                    addedStorage[name] = true
                end
            end
        end
    else
        for _, name in ipairs(peripheral.getNames()) do
            if name ~= ioChest.name and not exclude[name] and not addedStorage[name] then
                local pType = peripheral.getType(name)
                if isWarehousePeripheral(name, pType) then
                    local w = peripheral.wrap(name)
                    if w and w.list and w.pushItems then
                        table.insert(STORAGES, { name = name, wrap = w })
                        addedStorage[name] = true
                    end
                end
            end
        end
    end

    -- 5. Discover Fluid Tanks & Create Kinetic Peripherals
    for _, name in ipairs(peripheral.getNames()) do
        if not exclude[name] then
            local w = peripheral.wrap(name)
            if w then
                local pType = tostring(peripheral.getType(name) or ""):lower()
                if w.tanks and not isProcessingPeripheral(name, pType) then
                    table.insert(TANKS, { name = name, wrap = w })
                end
                if w.getStress and w.getStressCapacity then
                    table.insert(STRESSOMETERS, { name = name, wrap = w })
                elseif w.getSpeed and not w.setTargetSpeed and pType:find("speedometer", 1, true) then
                    table.insert(SPEEDOMETERS, { name = name, wrap = w })
                end
                if w.getTargetSpeed and w.setTargetSpeed then
                    table.insert(SPEED_CONTROLLERS, { name = name, wrap = w })
                end
            end
        end
    end
end

local function sendToHost(action, extra)
    if #MODEMS == 0 then return false end
    local payload = { kind = "factory_cmd", action = action, ch = CONFIG.WIRELESS_CHANNEL }
    if type(extra) == "table" then
        for k, v in pairs(extra) do payload[k] = v end
    end
    for _, m in ipairs(MODEMS) do
        pcall(m.transmit, CONFIG.WIRELESS_CHANNEL, CONFIG.WIRELESS_CHANNEL, payload)
    end
    return true
end

-- ============================================================
-- [3. Persistent State (Favorites & Custom Kits)]
-- ============================================================
local state = {
    themeIdx    = 4, -- Brass Dark default
    tab         = "storage", -- storage | fluids | capacity | kits
    capView     = "storage", -- storage | kinetic
    items       = {},
    itemMap     = {},
    mods        = { "__fav__", "all" },
    modFilter   = "all",
    sortMode    = "count", -- count | slots | name
    search      = "",
    searching   = false,
    page        = 1,
    selId       = nil,
    qty         = 64,
    usedSlots   = 0,
    totalSlots  = 0,
    fragSlots   = 0,
    storageStats = {},
    fluids      = {},
    fluidPage   = 1,
    capPage     = 1,
    kinetic     = { hasAny = false, stress = 0, capacity = 0, pct = 0, rpm = 0, controllers = {} },
    favs        = {},
    kits        = {},
    kitSelIdx   = 1,
    toast       = "",
    toastLevel  = "ok",
    toastUntil  = 0,
    hostStatus  = nil,
    lastTouchAt = 0,
    lastTouchX  = -1,
    lastTouchY  = -1,
    termBtns    = {},
    monBtns     = {},
}

local function setToast(msg, dur, level)
    state.toast = msg or ""
    state.toastLevel = level or "ok"
    state.toastUntil = os.clock() + (dur or 2.8)
end

local function loadPersist()
    if fs.exists(CONFIG.FAVS_SAVE_FILE) then
        pcall(function()
            local f = fs.open(CONFIG.FAVS_SAVE_FILE, "r")
            if f then
                local d = textutils.unserialize(f.readAll())
                f.close()
                if type(d) == "table" then state.favs = d end
            end
        end)
    end
    if fs.exists(CONFIG.KITS_SAVE_FILE) then
        pcall(function()
            local f = fs.open(CONFIG.KITS_SAVE_FILE, "r")
            if f then
                local d = textutils.unserialize(f.readAll())
                f.close()
                if type(d) == "table" then state.kits = d end
            end
        end)
    end
end

local function saveFavs()
    pcall(function()
        local f = fs.open(CONFIG.FAVS_SAVE_FILE, "w")
        if f then f.write(textutils.serialize(state.favs)); f.close() end
    end)
end

local function saveKits()
    pcall(function()
        local f = fs.open(CONFIG.KITS_SAVE_FILE, "w")
        if f then f.write(textutils.serialize(state.kits)); f.close() end
    end)
end

-- ============================================================
-- [4. Concurrent Telemetry & Warehouse Operations]
-- ============================================================
local function storageLabel(rawName, idx)
    local low = tostring(rawName or ""):lower()
    if CONFIG.ENABLE_CN_UI then
        if low:find("vault", 1, true) then return "保险库 #" .. idx end
        if low:find("barrel", 1, true) then return "木桶 #" .. idx end
        if low:find("drawer", 1, true) then return "抽屉 #" .. idx end
        if low:find("chest", 1, true) then return "箱子 #" .. idx end
        return "仓库 #" .. idx
    end
    if low:find("vault", 1, true) then return "Vault #" .. idx end
    if low:find("barrel", 1, true) then return "Barrel #" .. idx end
    if low:find("drawer", 1, true) then return "Drawer #" .. idx end
    if low:find("chest", 1, true) then return "Chest #" .. idx end
    return "Storage #" .. idx
end

local function refreshVault()
    local map, slotsMap, modCounts, partialByKey, stats = {}, {}, {}, {}, {}
    local used, total = 0, 0
    local sizes, lists, tasks = {}, {}, {}

    for idx, st in ipairs(STORAGES) do
        table.insert(tasks, function()
            local okS, sz = pcall(st.wrap.size)
            if okS and type(sz) == "number" then sizes[idx] = sz end
        end)
        table.insert(tasks, function()
            local okL, list = pcall(st.wrap.list)
            if okL and list then lists[idx] = list end
        end)
    end
    parallelRun(tasks)

    for idx, st in ipairs(STORAGES) do
        local stTotal = sizes[idx] or 0
        local stUsed = 0
        total = total + stTotal
        local list = lists[idx]
        if list then
            for _, item in pairs(list) do
                stUsed = stUsed + 1
                used = used + 1
                local cnt = item.count or 0
                map[item.name] = (map[item.name] or 0) + cnt
                slotsMap[item.name] = (slotsMap[item.name] or 0) + 1
                if cnt > 0 and cnt < 64 then
                    local key = item.name .. "|" .. tostring(item.nbt or "")
                    partialByKey[key] = (partialByKey[key] or 0) + 1
                end
            end
        end
        local pct = (stTotal > 0) and math.min(100, math.floor((stUsed / stTotal) * 100 + 0.5)) or 0
        table.insert(stats, {
            name = st.name, label = storageLabel(st.name, idx),
            used = stUsed, total = stTotal, pct = pct
        })
    end

    local frags = 0
    for _, c in pairs(partialByKey) do
        if c >= 2 then frags = frags + (c - 1) end
    end

    local arr = {}
    for id, cnt in pairs(map) do
        local modNs = id:match("^([^:]+):") or "other"
        modCounts[modNs] = (modCounts[modNs] or 0) + 1
        table.insert(arr, {
            id = id, name = itemDisplayName(id), count = cnt,
            slots = slotsMap[id] or 1, mod = modNs
        })
    end

    local mods = {}
    for m, c in pairs(modCounts) do table.insert(mods, { m = m, c = c }) end
    table.sort(mods, function(a, b) return (a.c == b.c) and (a.m < b.m) or (a.c > b.c) end)
    local modList = { "__fav__", "all" }
    for _, e in ipairs(mods) do table.insert(modList, e.m) end
    state.mods = modList
    if state.modFilter ~= "all" and state.modFilter ~= "__fav__" and not modCounts[state.modFilter] then
        state.modFilter = "all"
    end

    if state.sortMode == "name" then
        table.sort(arr, function(a, b) return a.name:lower() < b.name:lower() end)
    elseif state.sortMode == "slots" then
        table.sort(arr, function(a, b)
            if a.slots == b.slots then return a.count > b.count end
            return a.slots > b.slots
        end)
    else
        table.sort(arr, function(a, b)
            if a.count == b.count then return a.name:lower() < b.name:lower() end
            return a.count > b.count
        end)
    end

    state.items = arr
    state.itemMap = map
    state.usedSlots = used
    state.totalSlots = total
    state.fragSlots = frags
    state.storageStats = stats
    if not state.selId or not map[state.selId] then
        state.selId = arr[1] and arr[1].id or nil
    end
end

local function refreshFluids()
    local fMap, tLists, tasks = {}, {}, {}
    for idx, tk in ipairs(TANKS) do
        table.insert(tasks, function()
            local ok, tList = pcall(tk.wrap.tanks)
            if ok and tList then tLists[idx] = tList end
        end)
    end
    parallelRun(tasks)

    for idx = 1, #TANKS do
        local tList = tLists[idx]
        if tList then
            for _, t in pairs(tList) do
                local cap = t.capacity or 8000
                local amt = t.amount or 0
                if t.name and t.name ~= "" and amt > 0 then
                    if not fMap[t.name] then
                        fMap[t.name] = { id = t.name, name = fluidDisplayName(t.name), amount = 0, capacity = 0 }
                    end
                    fMap[t.name].amount = fMap[t.name].amount + amt
                    fMap[t.name].capacity = fMap[t.name].capacity + cap
                end
            end
        end
    end
    local arr = {}
    for _, f in pairs(fMap) do
        f.pct = (f.capacity > 0) and math.min(100, math.floor((f.amount / f.capacity) * 100 + 0.5)) or 0
        table.insert(arr, f)
    end
    table.sort(arr, function(a, b) return a.amount > b.amount end)
    state.fluids = arr
end

local function refreshKinetic()
    local stress, cap, maxRpm = 0, 0, 0
    local ctrls, tasks = {}, {}
    for _, sm in ipairs(STRESSOMETERS) do
        table.insert(tasks, function()
            local ok1, s = pcall(sm.wrap.getStress)
            local ok2, c = pcall(sm.wrap.getStressCapacity)
            if ok1 and type(s) == "number" then stress = math.max(stress, s) end
            if ok2 and type(c) == "number" then cap = math.max(cap, c) end
        end)
    end
    for _, sp in ipairs(SPEEDOMETERS) do
        table.insert(tasks, function()
            local ok, r = pcall(sp.wrap.getSpeed)
            if ok and type(r) == "number" then maxRpm = math.max(maxRpm, math.abs(r)) end
        end)
    end
    for idx, sc in ipairs(SPEED_CONTROLLERS) do
        table.insert(tasks, function()
            local ok, r = pcall(sc.wrap.getTargetSpeed)
            ctrls[idx] = { idx = idx, name = sc.name, rpm = (ok and type(r) == "number") and math.floor(r + 0.5) or 0 }
        end)
    end
    parallelRun(tasks)
    local hasAny = (#STRESSOMETERS > 0 or #SPEEDOMETERS > 0 or #SPEED_CONTROLLERS > 0)
    local pct = (cap > 0) and math.min(100, math.floor((stress / cap) * 100 + 0.5)) or 0
    state.kinetic = {
        hasAny = hasAny, stress = stress, capacity = cap, pct = pct,
        rpm = math.floor(maxRpm + 0.5), controllers = ctrls
    }
end

local function pickupToIOChest(itemId, wantQty)
    if not ioChest.wrap or not ioChest.name then
        setToast(tr("No I/O Chest! Place chest next to PC #2", "未检测到独立进出箱，请在2号机旁放箱子"), 3.2, "err")
        return 0
    end
    local lists, scanTasks = {}, {}
    for sIdx, st in ipairs(STORAGES) do
        table.insert(scanTasks, function()
            local ok, l = pcall(st.wrap.list)
            if ok and l then lists[sIdx] = l end
        end)
    end
    parallelRun(scanTasks)

    local remain = math.max(1, wantQty or 1)
    local pushTasks = {}
    local movedTotal = 0
    for sIdx, st in ipairs(STORAGES) do
        if remain <= 0 then break end
        local l = lists[sIdx]
        if l then
            for slot, item in pairs(l) do
                if remain <= 0 then break end
                if item.name == itemId and (item.count or 0) > 0 then
                    local take = math.min(remain, item.count)
                    remain = remain - take
                    local pSt, pSlot, pTake = st, slot, take
                    table.insert(pushTasks, function()
                        local ok, m = pcall(pSt.wrap.pushItems, ioChest.name, pSlot, pTake)
                        if ok and type(m) == "number" then movedTotal = movedTotal + m end
                    end)
                end
            end
        end
    end
    parallelRun(pushTasks)

    if movedTotal > 0 then
        sendToHost("stock_dirty")
        refreshVault()
        setToast(string.format("%s %s x%d", tr("Picked up:", "✓ 已取出"), itemDisplayName(itemId), movedTotal), 2.5, "ok")
    else
        setToast(tr("I/O Chest full or item missing", "进出箱已满或仓库无货"), 2.8, "err")
    end
    return movedTotal
end

local function depositFromIOChest()
    if not ioChest.wrap or not ioChest.name then
        setToast(tr("No I/O Chest attached", "未检测到独立进出箱"), 2.8, "err")
        return 0
    end
    local ok, ioList = pcall(ioChest.wrap.list)
    if not ok or not ioList or next(ioList) == nil then
        setToast(tr("I/O Chest is empty", "进出箱是空的"), 2.2, "warn")
        return 0
    end

    -- Build storage affinity map concurrently
    local lists, scanTasks = {}, {}
    for sIdx, st in ipairs(STORAGES) do
        table.insert(scanTasks, function()
            local sOk, sList = pcall(st.wrap.list)
            if sOk and sList then lists[sIdx] = sList end
        end)
    end
    parallelRun(scanTasks)

    local hasMap = {}
    for sIdx, st in ipairs(STORAGES) do
        if lists[sIdx] then
            local seen = {}
            for _, sItem in pairs(lists[sIdx]) do
                if sItem and sItem.name and not seen[sItem.name] then
                    seen[sItem.name] = true
                    if not hasMap[sItem.name] then hasMap[sItem.name] = {} end
                    table.insert(hasMap[sItem.name], st)
                end
            end
        end
    end

    -- First pass: concurrent push each I/O chest slot to its preferred warehouse
    local slots = {}
    local firstTasks = {}
    for slot, item in pairs(ioList) do
        if item and item.name and (item.count or 0) > 0 then
            local entry = { slot = slot, item = item, moved = 0 }
            table.insert(slots, entry)
            local pref = hasMap[item.name] and hasMap[item.name][1] or STORAGES[1]
            if pref then
                entry.firstName = pref.name
                table.insert(firstTasks, function()
                    local m = ioChest.wrap.pushItems(pref.name, slot) or 0
                    entry.moved = entry.moved + m
                end)
            end
        end
    end
    parallelRun(firstTasks)

    -- Fallback pass for any remaining items
    local grand = 0
    for _, e in ipairs(slots) do
        if e.moved < e.item.count then
            for _, st in ipairs(STORAGES) do
                if st.name ~= e.firstName then
                    e.moved = e.moved + (ioChest.wrap.pushItems(st.name, e.slot) or 0)
                    if e.moved >= e.item.count then break end
                end
            end
        end
        grand = grand + e.moved
    end

    if grand > 0 then
        sendToHost("stock_dirty")
        refreshVault()
        setToast(string.format("%s x%d", tr("Deposited:", "✓ 已存入主仓"), grand), 2.5, "ok")
    else
        setToast(tr("All warehouses full!", "主仓库已满，无法存入"), 3.0, "err")
    end
    return grand
end

local function defragmentStorages()
    local lists, scanTasks = {}, {}
    for sIdx, st in ipairs(STORAGES) do
        table.insert(scanTasks, function()
            local ok, l = pcall(st.wrap.list)
            if ok and l then lists[sIdx] = l end
        end)
    end
    parallelRun(scanTasks)

    local buckets = {}
    for sIdx, st in ipairs(STORAGES) do
        if lists[sIdx] then
            for slot, item in pairs(lists[sIdx]) do
                if item and item.name and (item.count or 0) > 0 and item.count < 64 then
                    local key = item.name .. "|" .. tostring(item.nbt or "")
                    if not buckets[key] then buckets[key] = {} end
                    table.insert(buckets[key], { st = st, slot = slot, count = item.count })
                end
            end
        end
    end

    local merges = 0
    for _, arr in pairs(buckets) do
        if #arr >= 2 then
            local dstIdx = 1
            for srcIdx = #arr, 2, -1 do
                while dstIdx < srcIdx and arr[dstIdx].count >= 64 do
                    dstIdx = dstIdx + 1
                end
                if dstIdx >= srcIdx then break end
                local src, dst = arr[srcIdx], arr[dstIdx]
                local ok, m = pcall(src.st.wrap.pushItems, dst.st.name, src.slot, 64 - dst.count, dst.slot)
                if ok and type(m) == "number" and m > 0 then
                    src.count = src.count - m
                    dst.count = dst.count + m
                    merges = merges + 1
                end
            end
        end
    end

    if merges > 0 then
        sendToHost("stock_dirty")
        refreshVault()
        setToast(string.format("%s (%d)", tr("Defrag done", "✓ 理仓完成"), merges), 2.5, "ok")
    else
        setToast(tr("Vault already tidy", "仓库已很整齐，无需合并"), 2.2, "warn")
    end
end

local function recordKitFromIO()
    if not ioChest.wrap then
        setToast(tr("No I/O Chest", "未检测到独立进出箱"), 2.5, "err")
        return
    end
    local ok, list = pcall(ioChest.wrap.list)
    if not ok or not list or next(list) == nil then
        setToast(tr("Put items in I/O Chest first", "请先把套组物品放进进出箱"), 2.8, "warn")
        return
    end
    local map = {}
    for _, item in pairs(list) do
        if item and item.name then
            map[item.name] = (map[item.name] or 0) + (item.count or 0)
        end
    end
    local items = {}
    for id, cnt in pairs(map) do
        table.insert(items, { id = id, count = cnt })
    end
    table.sort(items, function(a, b) return a.count > b.count end)
    local kitName = string.format("%s #%d", tr("Kit", "套组"), #state.kits + 1)
    table.insert(state.kits, { name = kitName, items = items })
    state.kitSelIdx = #state.kits
    saveKits()
    setToast(string.format("%s %s (%d)", tr("Saved", "✓ 已录制"), kitName, #items), 2.6, "ok")
end

local function deliverKit(kit)
    if not kit or not kit.items then return end
    if not ioChest.wrap then
        setToast(tr("No I/O Chest", "未检测到独立进出箱"), 2.5, "err")
        return
    end
    local moved = 0
    for _, it in ipairs(kit.items) do
        moved = moved + pickupToIOChest(it.id, it.count)
    end
    setToast(string.format("%s %s (x%d)", tr("Kit ready:", "✓ 套组已出货"), kit.name, moved), 2.8, "ok")
end

local function cartMissingKit(kit)
    if not kit or not kit.items then return end
    local sent = 0
    for _, it in ipairs(kit.items) do
        local have = state.itemMap[it.id] or 0
        if have < it.count then
            sendToHost("add_cart_by_item", { itemId = it.id, qty = it.count - have })
            sent = sent + 1
        end
    end
    if sent > 0 then
        setToast(string.format("%s (%d)", tr("Queued missing to Host", "已发缺料加购给主机"), sent), 2.8, "ok")
    else
        setToast(tr("All kit items in stock!", "套组物品全部有现货"), 2.4, "ok")
    end
end

local function adjustLocalSpeed(idx, mode, delta)
    local sc = SPEED_CONTROLLERS[idx]
    if not sc or not sc.wrap then return end
    local ok, cur = pcall(sc.wrap.getTargetSpeed)
    cur = (ok and type(cur) == "number") and math.floor(cur + 0.5) or 0
    local nxt = cur
    if mode == "zero" then nxt = 0
    elseif mode == "rev" then nxt = -cur
    elseif mode == "delta" then nxt = math.max(-256, math.min(256, cur + (delta or 0))) end
    pcall(sc.wrap.setTargetSpeed, nxt)
    refreshKinetic()
    setToast(string.format("RPM -> %+d", nxt), 2.0, "ok")
end

-- ============================================================
-- [5. Double-Buffered Material You Renderer]
-- ============================================================
local buffers = {}

local function applyPalettes()
    local pal = THEMES[state.themeIdx].pal
    for col, hex in pairs(pal) do
        if term.setPaletteColor then pcall(term.setPaletteColor, col, hex) end
        if monitor and monitor.setPaletteColor then pcall(monitor.setPaletteColor, col, hex) end
    end
end

local function fillRect(win, x, y, w, h, bg)
    if w <= 0 or h <= 0 then return end
    win.setBackgroundColor(bg)
    local line = string.rep(" ", w)
    for row = y, y + h - 1 do
        win.setCursorPos(x, row)
        win.write(line)
    end
end

local function drawText(win, x, y, text, fg, bg, maxW)
    local s = maxW and utf8Trunc(text, maxW) or tostring(text or "")
    win.setCursorPos(x, y)
    if fg then win.setTextColor(fg) end
    if bg then win.setBackgroundColor(bg) end
    win.write(s)
end

local function drawButton(win, btns, id, x, y, w, label, bg, fg)
    if w <= 0 then return end
    fillRect(win, x, y, w, 1, bg)
    local txt = utf8Trunc(label, w)
    local tw = utf8Width(txt)
    local ox = x + math.floor(math.max(0, w - tw) / 2)
    drawText(win, ox, y, txt, fg or colors.white, bg)
    table.insert(btns, { id = id, x1 = x, y1 = y, x2 = x + w - 1, y2 = y })
end

local function getFilteredItems()
    local q = (state.search or ""):lower()
    local out = {}
    for _, it in ipairs(state.items) do
        local okMod = (state.modFilter == "all")
            or (state.modFilter == "__fav__" and state.favs[it.id])
            or (it.mod == state.modFilter)
        if okMod then
            if q == "" or it.name:lower():find(q, 1, true) or it.id:lower():find(q, 1, true) then
                table.insert(out, it)
            end
        end
    end
    return out
end

local function renderScreen(win, btns)
    local w, h = win.getSize()
    fillRect(win, 1, 1, w, h, colors.black)

    -- Top Header Bar
    fillRect(win, 1, 1, w, 1, colors.gray)
    local title = tr(" VAULT TERMINAL #2", " 仓库终端 #2")
    drawText(win, 1, 1, title, colors.lime, colors.gray)

    -- Right top utility buttons: Theme & Rescan
    local thName = CONFIG.ENABLE_CN_UI and THEMES[state.themeIdx].cn or THEMES[state.themeIdx].name
    local thW = math.max(6, utf8Width(thName) + 2)
    local refLbl = tr("Sync", "刷新")
    local refW = math.max(6, utf8Width(refLbl) + 2)
    drawButton(win, btns, "rescan", w - refW, 1, refW, refLbl, colors.lightGray, colors.white)
    drawButton(win, btns, "theme", w - refW - thW - 1, 1, thW, thName, colors.blue, colors.yellow)

    -- Tab Bar (Row 2)
    fillRect(win, 1, 2, w, 1, colors.black)
    local tabs = {
        { id = "tab_storage",  key = "storage",  lbl = tr("Vault", "仓库") },
        { id = "tab_fluids",   key = "fluids",   lbl = tr("Fluids", "流体") },
        { id = "tab_capacity", key = "capacity", lbl = tr("Cap/SU", "容量动力") },
        { id = "tab_kits",     key = "kits",     lbl = tr("Kits", "套组") },
    }
    local tx = 2
    for _, t in ipairs(tabs) do
        local tw = math.max(8, utf8Width(t.lbl) + 2)
        local active = (state.tab == t.key)
        drawButton(win, btns, t.id, tx, 2, tw, t.lbl, active and colors.lime or colors.gray, active and colors.black or colors.white)
        tx = tx + tw + 1
    end

    local bodyY = 4
    local bodyH = math.max(6, h - 5)

    if state.tab == "storage" then
        local split = (w >= 46)
        local leftW = split and math.floor(w * 0.58) or (w - 2)
        local rightX = leftW + 3
        local rightW = w - rightX

        -- Left Card: Search + Mod Filter + Item List
        fillRect(win, 2, bodyY, leftW, bodyH, colors.gray)
        local srchBg = state.searching and colors.lightBlue or colors.lightGray
        local srchTxt = (state.search ~= "") and ("/ " .. state.search .. (state.searching and "_" or ""))
            or (state.searching and tr("Type to search...", "输入关键词...") or tr("/ Search item...", "/ 点此或按 / 搜物品"))
        local sortLbl = (state.sortMode == "count") and tr("Qty", "数量")
            or ((state.sortMode == "slots") and tr("Slot", "格数") or tr("Name", "名称"))
        local sortW = math.max(6, utf8Width(sortLbl) + 2)
        drawButton(win, btns, "search", 3, bodyY, leftW - sortW - 3, srchTxt, srchBg, state.searching and colors.cyan or colors.white)
        drawButton(win, btns, "sort", 2 + leftW - sortW, bodyY, sortW, sortLbl, colors.blue, colors.yellow)

        -- Mod filter strip (bodyY + 1)
        local mx = 3
        local maxMx = 2 + leftW - 1
        for _, m in ipairs(state.mods) do
            local ml = modDisplayName(m)
            local mw = utf8Width(ml) + 2
            if mx + mw > maxMx then break end
            local act = (state.modFilter == m)
            drawButton(win, btns, "mod_" .. m, mx, bodyY + 1, mw, ml, act and colors.cyan or colors.lightGray, act and colors.black or colors.white)
            mx = mx + mw + 1
        end

        local filtered = getFilteredItems()
        local rowsPerPage = math.max(1, bodyH - 4)
        local maxPage = math.max(1, math.ceil(#filtered / rowsPerPage))
        if state.page > maxPage then state.page = maxPage end
        local startIdx = (state.page - 1) * rowsPerPage + 1

        for r = 0, rowsPerPage - 1 do
            local idx = startIdx + r
            local ry = bodyY + 2 + r
            local it = filtered[idx]
            if it then
                local sel = (it.id == state.selId)
                local bg = sel and colors.green or ((r % 2 == 0) and colors.gray or colors.blue)
                fillRect(win, 3, ry, leftW - 2, 1, bg)
                local star = state.favs[it.id] and "*" or " "
                local qStr = formatQty(it.count)
                drawText(win, 3, ry, star, state.favs[it.id] and colors.yellow or colors.brown, bg)
                drawText(win, 5, ry, it.name, sel and colors.lime or colors.white, bg, leftW - #qStr - 6)
                drawText(win, 2 + leftW - #qStr - 1, ry, qStr, colors.cyan, bg)
                table.insert(btns, { id = "sel_" .. idx, x1 = 3, y1 = ry, x2 = 2 + leftW - 2, y2 = ry })
            end
        end

        -- Pager (bottom of left card)
        local py = bodyY + bodyH - 1
        drawButton(win, btns, "prev", 3, py, 5, "<", colors.lightGray, colors.white)
        drawButton(win, btns, "next", 2 + leftW - 6, py, 5, ">", colors.lightGray, colors.white)
        local pStr = string.format("%d/%d (%d)", state.page, maxPage, #filtered)
        drawText(win, 2 + math.floor((leftW - #pStr) / 2), py, pStr, colors.brown, colors.gray)

        -- Right Card: Selected Item & Pickup/Deposit/Cart Actions
        if split and rightW >= 18 then
            fillRect(win, rightX, bodyY, rightW, bodyH, colors.gray)
            local selItem = nil
            for _, it in ipairs(state.items) do
                if it.id == state.selId then selItem = it break end
            end
            if selItem then
                local favLbl = state.favs[selItem.id] and tr("*Fav", "★已收藏") or tr("+Fav", "☆收藏")
                local favW = math.max(6, utf8Width(favLbl) + 2)
                drawText(win, rightX + 1, bodyY, selItem.name, colors.yellow, colors.gray, rightW - favW - 3)
                drawButton(win, btns, "toggle_fav", rightX + rightW - favW - 1, bodyY, favW, favLbl,
                    state.favs[selItem.id] and colors.orange or colors.lightGray,
                    state.favs[selItem.id] and colors.black or colors.white)
                drawText(win, rightX + 1, bodyY + 1, selItem.id, colors.brown, colors.gray, rightW - 2)
                drawText(win, rightX + 1, bodyY + 2,
                    string.format("%s:%d  %s:%d", tr("Stock", "库存"), selItem.count, tr("Slots", "占格"), selItem.slots),
                    colors.cyan, colors.gray, rightW - 2)

                -- Qty steppers
                local qy = bodyY + 4
                drawText(win, rightX + 1, qy, tr("Pickup Qty:", "取货数量:") .. " " .. tostring(state.qty), colors.white, colors.gray, rightW - 2)
                local bw = math.max(4, math.floor((rightW - 5) / 4))
                drawButton(win, btns, "q_m16", rightX + 1, qy + 1, bw, "-16", colors.pink, colors.red)
                drawButton(win, btns, "q_m1",  rightX + 2 + bw, qy + 1, bw, "-1", colors.lightGray, colors.orange)
                drawButton(win, btns, "q_p1",  rightX + 3 + bw * 2, qy + 1, bw, "+1", colors.lightGray, colors.lime)
                drawButton(win, btns, "q_p16", rightX + 4 + bw * 3, qy + 1, rightW - 5 - bw * 3, "+16", colors.green, colors.lime)

                local pw = math.max(4, math.floor((rightW - 4) / 3))
                drawButton(win, btns, "q_1",   rightX + 1, qy + 2, pw, "1", colors.blue, colors.white)
                drawButton(win, btns, "q_64",  rightX + 2 + pw, qy + 2, pw, "64", colors.blue, colors.white)
                drawButton(win, btns, "q_all", rightX + 3 + pw * 2, qy + 2, rightW - 4 - pw * 2, tr("ALL", "全部"), colors.blue, colors.yellow)

                -- Action buttons at bottom of right card
                local ay = bodyY + bodyH - 3
                drawButton(win, btns, "pickup", rightX + 1, ay, rightW - 2,
                    tr("> PICKUP TO I/O CHEST", "▶ 取出到2号机进出箱"), colors.lime, colors.black)
                local halfW = math.floor((rightW - 3) / 2)
                drawButton(win, btns, "deposit", rightX + 1, ay + 1, halfW,
                    tr("DEPOSIT IO", "一键存回主仓"), colors.cyan, colors.black)
                drawButton(win, btns, "cart_host", rightX + 2 + halfW, ay + 1, rightW - halfW - 3,
                    tr("+HOST CART", "+发主机加购"), colors.purple, colors.black)
            else
                drawText(win, rightX + 2, bodyY + 2, tr("No items in vault", "仓库暂无物品"), colors.brown, colors.gray, rightW - 4)
            end
        end

    elseif state.tab == "fluids" then
        fillRect(win, 2, bodyY, w - 2, bodyH, colors.gray)
        local rows = math.max(1, bodyH - 3)
        local maxP = math.max(1, math.ceil(#state.fluids / rows))
        if state.fluidPage > maxP then state.fluidPage = maxP end
        local sIdx = (state.fluidPage - 1) * rows + 1
        drawText(win, 3, bodyY, string.format("%s (%d %s)", tr("Fluid Tanks", "流体储罐"), #TANKS, tr("tanks", "罐")), colors.cyan, colors.gray)
        for r = 0, rows - 1 do
            local fl = state.fluids[sIdx + r]
            local ry = bodyY + 1 + r
            if fl then
                local amtStr = string.format("%s / %s mB (%d%%)", formatQty(fl.amount), formatQty(fl.capacity), fl.pct)
                drawText(win, 3, ry, fl.name, colors.white, colors.gray, math.floor((w - 6) * 0.45))
                drawText(win, w - #amtStr - 2, ry, amtStr, colors.cyan, colors.gray)
            end
        end
        local py = bodyY + bodyH - 1
        drawButton(win, btns, "f_prev", 3, py, 5, "<", colors.lightGray, colors.white)
        drawButton(win, btns, "f_next", w - 7, py, 5, ">", colors.lightGray, colors.white)
        local pStr = string.format("%d/%d", state.fluidPage, maxP)
        drawText(win, math.floor((w - #pStr) / 2), py, pStr, colors.brown, colors.gray)

    elseif state.tab == "capacity" then
        fillRect(win, 2, bodyY, w - 2, bodyH, colors.gray)
        local swLbl = (state.capView == "storage") and tr("View: Kinetic >", "切到: 动力调速 ▶") or tr("View: Storage >", "切到: 仓库容量 ▶")
        local swW = math.max(14, utf8Width(swLbl) + 2)
        drawButton(win, btns, "cap_switch", 3, bodyY, swW, swLbl, colors.blue, colors.cyan)
        if state.capView == "storage" then
            local dfLbl = string.format("%s (%d)", tr("Defrag", "一键理仓"), state.fragSlots)
            local dfW = math.max(12, utf8Width(dfLbl) + 2)
            drawButton(win, btns, "defrag", w - dfW - 1, bodyY, dfW, dfLbl, colors.orange, colors.black)
            local rows = math.max(1, bodyH - 3)
            for r = 0, rows - 1 do
                local st = state.storageStats[r + 1]
                local ry = bodyY + 2 + r
                if st then
                    local barW = math.max(8, math.floor((w - 6) * 0.35))
                    local filled = math.floor(barW * st.pct / 100 + 0.5)
                    local info = string.format("%d/%d (%d%%)", st.used, st.total, st.pct)
                    drawText(win, 3, ry, st.label, colors.white, colors.gray, 18)
                    fillRect(win, 22, ry, barW, 1, colors.lightGray)
                    fillRect(win, 22, ry, filled, 1, st.pct >= 90 and colors.red or (st.pct >= 70 and colors.orange or colors.lime))
                    drawText(win, w - #info - 2, ry, info, colors.cyan, colors.gray)
                end
            end
        else
            local k = state.kinetic
            drawText(win, 3, bodyY + 2,
                string.format("SU: %s / %s (%d%%)   RPM: %d", formatSu(k.stress), formatSu(k.capacity), k.pct, k.rpm),
                k.pct >= 90 and colors.red or colors.lime, colors.gray, w - 6)
            for idx, c in ipairs(k.controllers or {}) do
                local ry = bodyY + 3 + idx
                if ry >= bodyY + bodyH - 1 then break end
                drawText(win, 3, ry, string.format("#%d %+dR", idx, c.rpm), colors.yellow, colors.gray, 12)
                local bx = 16
                drawButton(win, btns, "sc_m64_" .. idx, bx,      ry, 5, "-64", colors.pink, colors.red)
                drawButton(win, btns, "sc_m16_" .. idx, bx + 6,  ry, 5, "-16", colors.lightGray, colors.orange)
                drawButton(win, btns, "sc_rev_" .. idx, bx + 12, ry, 5, tr("REV", "反"), c.rpm < 0 and colors.orange or colors.blue, c.rpm < 0 and colors.black or colors.white)
                drawButton(win, btns, "sc_p16_" .. idx, bx + 18, ry, 5, "+16", colors.lightGray, colors.lime)
                drawButton(win, btns, "sc_p64_" .. idx, bx + 24, ry, 5, "+64", colors.green, colors.lime)
                drawButton(win, btns, "sc_z_" .. idx,   bx + 30, ry, 4, "0",   colors.red, colors.black)
            end
        end

    elseif state.tab == "kits" then
        fillRect(win, 2, bodyY, w - 2, bodyH, colors.gray)
        drawButton(win, btns, "kit_rec", 3, bodyY, 20, tr("+Record from I/O", "+从进出箱录制套组"), colors.cyan, colors.black)
        local rows = math.max(1, bodyH - 4)
        for i = 1, math.min(#state.kits, rows) do
            local k = state.kits[i]
            local ry = bodyY + 2 + (i - 1)
            local sel = (i == state.kitSelIdx)
            fillRect(win, 3, ry, w - 4, 1, sel and colors.green or colors.gray)
            drawText(win, 4, ry, string.format("%s (%d %s)", k.name, #(k.items or {}), tr("items", "种")),
                sel and colors.lime or colors.white, sel and colors.green or colors.gray, w - 6)
            table.insert(btns, { id = "ksel_" .. i, x1 = 3, y1 = ry, x2 = w - 2, y2 = ry })
        end
        local ay = bodyY + bodyH - 1
        drawButton(win, btns, "kit_take", 3, ay, 16, tr("Take Kit -> IO", "一键取出套组"), colors.lime, colors.black)
        drawButton(win, btns, "kit_cart", 20, ay, 18, tr("Cart Missing", "缺料发主机加购"), colors.purple, colors.black)
        drawButton(win, btns, "kit_del",  w - 11, ay, 9, tr("Delete", "删除"), colors.pink, colors.red)
    end

    -- Bottom Status Bar
    fillRect(win, 1, h, w, 1, colors.gray)
    local now = os.clock()
    if state.toast ~= "" and now < state.toastUntil then
        local tc = (state.toastLevel == "err") and colors.red or ((state.toastLevel == "warn") and colors.orange or colors.lime)
        drawText(win, 2, h, state.toast, tc, colors.gray, w - 3)
    else
        local leftStat = string.format("%s:%d  %s:%d/%d  %s:%d",
            tr("Vaults", "仓"), #STORAGES, tr("Slots", "格"), state.usedSlots, state.totalSlots, tr("Tanks", "罐"), #TANKS)
        drawText(win, 2, h, leftStat, colors.brown, colors.gray, w - 20)
        local ioTxt = ioChest.wrap and tr("IO Chest:Ready", "进出箱:就绪") or tr("IO Chest:None", "进出箱:未接")
        drawText(win, w - utf8Width(ioTxt) - 1, h, ioTxt, ioChest.wrap and colors.lime or colors.red, colors.gray)
    end
end

local function renderTo(key, dev, btnsKey)
    if not dev then return end
    local parent = (dev == term and term.current) and term.current() or dev
    local w, h = parent.getSize()
    local b = buffers[key]
    if not b or b.w ~= w or b.h ~= h or b.parent ~= parent then
        b = { win = window.create(parent, 1, 1, w, h, false), w = w, h = h, parent = parent }
        buffers[key] = b
    end
    state[btnsKey] = {}
    b.win.setVisible(false)
    renderScreen(b.win, state[btnsKey])
    b.win.setVisible(true)
end

local function drawAll()
    renderTo("term", term, "termBtns")
    if monitor then renderTo("monitor", monitor, "monBtns") end
end

-- ============================================================
-- [6. Input & Event Loop]
-- ============================================================
local function handleClick(btns, x, y)
    for _, b in ipairs(btns) do
        if x >= b.x1 and x <= b.x2 and y >= b.y1 and y <= b.y2 then
            local id = b.id
            if id == "rescan" then
                scanNetwork(); sendToHost("dict_req"); refreshVault(); refreshFluids(); refreshKinetic()
                setToast(tr("Synced", "✓ 已重新扫描同步"), 2.0, "ok")
            elseif id == "theme" then
                state.themeIdx = (state.themeIdx % #THEMES) + 1
                applyPalettes()
            elseif id == "tab_storage" then state.tab = "storage"; refreshVault()
            elseif id == "tab_fluids"  then state.tab = "fluids";  refreshFluids()
            elseif id == "tab_capacity" then state.tab = "capacity"; refreshVault(); refreshKinetic()
            elseif id == "tab_kits"    then state.tab = "kits";    refreshVault()
            elseif id == "search" then
                state.searching = not state.searching
            elseif id == "sort" then
                state.sortMode = (state.sortMode == "count") and "slots" or ((state.sortMode == "slots") and "name" or "count")
                refreshVault()
            elseif id:sub(1, 4) == "mod_" then
                state.modFilter = id:sub(5); state.page = 1
            elseif id:sub(1, 4) == "sel_" then
                local idx = tonumber(id:sub(5))
                local f = getFilteredItems()
                if idx and f[idx] then state.selId = f[idx].id end
            elseif id == "prev" then state.page = math.max(1, state.page - 1)
            elseif id == "next" then state.page = state.page + 1
            elseif id == "f_prev" then state.fluidPage = math.max(1, state.fluidPage - 1)
            elseif id == "f_next" then state.fluidPage = state.fluidPage + 1
            elseif id == "q_m16" then state.qty = math.max(1, state.qty - 16)
            elseif id == "q_m1"  then state.qty = math.max(1, state.qty - 1)
            elseif id == "q_p1"  then state.qty = state.qty + 1
            elseif id == "q_p16" then state.qty = state.qty + 16
            elseif id == "q_1"   then state.qty = 1
            elseif id == "q_64"  then state.qty = 64
            elseif id == "q_all" and state.selId then state.qty = math.max(1, state.itemMap[state.selId] or 1)
            elseif id == "toggle_fav" and state.selId then
                state.favs[state.selId] = (not state.favs[state.selId]) or nil
                saveFavs()
            elseif id == "pickup" and state.selId then
                pickupToIOChest(state.selId, state.qty)
            elseif id == "deposit" then
                depositFromIOChest()
            elseif id == "cart_host" and state.selId then
                sendToHost("add_cart_by_item", { itemId = state.selId, qty = state.qty })
                setToast(string.format("%s %s x%d", tr("Sent to Host Cart:", "已发主机加购:"), itemDisplayName(state.selId), state.qty), 2.5, "ok")
            elseif id == "cap_switch" then
                state.capView = (state.capView == "storage") and "kinetic" or "storage"
                if state.capView == "kinetic" then refreshKinetic() else refreshVault() end
            elseif id == "defrag" then
                defragmentStorages()
            elseif id:sub(1, 7) == "sc_m64_" then adjustLocalSpeed(tonumber(id:sub(8)), "delta", -64)
            elseif id:sub(1, 7) == "sc_m16_" then adjustLocalSpeed(tonumber(id:sub(8)), "delta", -16)
            elseif id:sub(1, 7) == "sc_p16_" then adjustLocalSpeed(tonumber(id:sub(8)), "delta", 16)
            elseif id:sub(1, 7) == "sc_p64_" then adjustLocalSpeed(tonumber(id:sub(8)), "delta", 64)
            elseif id:sub(1, 7) == "sc_rev_" then adjustLocalSpeed(tonumber(id:sub(8)), "rev", 0)
            elseif id:sub(1, 5) == "sc_z_"   then adjustLocalSpeed(tonumber(id:sub(6)), "zero", 0)
            elseif id == "kit_rec" then recordKitFromIO()
            elseif id:sub(1, 5) == "ksel_" then state.kitSelIdx = tonumber(id:sub(6)) or 1
            elseif id == "kit_take" and state.kits[state.kitSelIdx] then deliverKit(state.kits[state.kitSelIdx])
            elseif id == "kit_cart" and state.kits[state.kitSelIdx] then cartMissingKit(state.kits[state.kitSelIdx])
            elseif id == "kit_del" and state.kits[state.kitSelIdx] then
                table.remove(state.kits, state.kitSelIdx)
                state.kitSelIdx = math.max(1, state.kitSelIdx - 1)
                saveKits()
            end
            drawAll()
            return
        end
    end
end

-- Boot
loadExternalConfigs()
loadPersist()
scanNetwork()
applyPalettes()
sendToHost("dict_req")
refreshVault()
refreshFluids()
refreshKinetic()
drawAll()

local refreshTimer = os.startTimer(CONFIG.AUTO_REFRESH_SEC)

while true do
    local ev, p1, p2, p3, p4 = os.pullEvent()
    if ev == "monitor_touch" and monitorName and p1 == monitorName then
        local now = os.clock()
        if not (p2 == state.lastTouchX and p3 == state.lastTouchY and (now - state.lastTouchAt) < 0.16) then
            state.lastTouchX, state.lastTouchY, state.lastTouchAt = p2, p3, now
            handleClick(state.monBtns, p2, p3)
        end
    elseif ev == "mouse_click" and p1 == 1 then
        handleClick(state.termBtns, p2, p3)
    elseif ev == "char" then
        if state.searching then
            state.search = state.search .. p1
            state.page = 1
            drawAll()
        elseif p1 == "/" and state.tab == "storage" then
            state.searching = true
            drawAll()
        elseif p1 == "r" or p1 == "R" then
            refreshVault(); refreshFluids(); refreshKinetic(); drawAll()
        end
    elseif ev == "key" then
        if state.searching then
            if p1 == keys.backspace then
                state.search = state.search:sub(1, -2); state.page = 1; drawAll()
            elseif p1 == keys.enter then
                state.searching = false; drawAll()
            elseif p1 == keys.escape then
                state.search = ""; state.searching = false; state.page = 1; drawAll()
            end
        elseif p1 == keys.escape and state.search ~= "" then
            state.search = ""; state.page = 1; drawAll()
        end
    elseif ev == "timer" and p1 == refreshTimer then
        if state.tab == "fluids" then refreshFluids()
        elseif state.tab == "capacity" and state.capView == "kinetic" then refreshKinetic()
        else refreshVault() end
        drawAll()
        refreshTimer = os.startTimer(CONFIG.AUTO_REFRESH_SEC)
    elseif ev == "monitor_resize" or ev == "term_resize" then
        buffers = {}
        applyPalettes()
        drawAll()
    elseif ev == "modem_message" and p2 == CONFIG.WIRELESS_CHANNEL and type(p4) == "table" then
        if p4.kind == "factory_state" then
            state.hostStatus = p4.status
        elseif p4.kind == "factory_dict_sync" then
            if p4.part == "meta" then
                if p4.enableCn ~= nil then CONFIG.ENABLE_CN_UI = (p4.enableCn == true) end
                if p4.cnWidth then CONFIG.CN_CHAR_WIDTH = p4.cnWidth end
                if type(p4.fluids) == "table" then
                    for k, v in pairs(p4.fluids) do CN_FLUIDS[k] = v end
                end
                if type(p4.mods) == "table" then
                    for k, v in pairs(p4.mods) do CN_MODS[tostring(k):lower()] = v end
                end
            elseif p4.part == "items" and type(p4.entries) == "table" then
                for k, v in pairs(p4.entries) do CN_ITEMS[k] = v end
                if p4.done then
                    pcall(function()
                        local f = fs.open(CONFIG.DICT_CACHE_FILE, "w")
                        if f then
                            f.write(textutils.serialize({
                                enableCn = CONFIG.ENABLE_CN_UI,
                                cnWidth  = CONFIG.CN_CHAR_WIDTH,
                                ITEM_CN  = CN_ITEMS,
                                FLUID_CN = CN_FLUIDS,
                                MOD_CN   = CN_MODS,
                            }))
                            f.close()
                        end
                    end)
                    refreshVault()
                    refreshFluids()
                    drawAll()
                end
            end
        end
    end
end
