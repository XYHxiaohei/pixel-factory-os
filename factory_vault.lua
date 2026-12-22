-- ============================================================
-- Pixel Factory OS - Dedicated Vault Control Node (Computer #3)
-- 独立副屏仓库控制终端：接管取存理仓、打包机缓冲秒传、自动入库箱、
-- 锅炉固体/液体自动补料、红石阈值产线、低库存警戒、Create 6.0 速递与动力调速
-- Shares the Wired Modem Network with Host #1 (zero lag during crafting).
-- ============================================================

local CONFIG = {
    -- Language: false = pure ASCII English (works on vanilla CC:Tweaked),
    --           true  = Chinese UI (requires CC:Tweaked Unicode Support)
    ENABLE_CN_UI        = false,
    CN_CHAR_WIDTH       = 2,

    -- Hardware bindings (override in vault_config.lua)
    IO_CHEST            = "minecraft:barrel_0",
    INPUT_CHEST         = "",
    INTAKE_INTERVAL     = 2,
    PACKAGER_BUFFERS    = {},
    PACKAGER_TARGET     = "",
    PACKAGER_INTERVAL   = 0.5,
    MONITOR             = "",
    EXCLUDE_MONITORS    = { "monitor_0" },
    MONITOR_TEXT_SCALE  = 0.5,

    -- Storage / Fluid / Kinetic (leave {} to auto-scan)
    STORAGES            = {},
    FLUID_TANKS         = {},
    STRESSOMETERS       = {},
    SPEEDOMETERS        = {},
    SPEED_CONTROLLERS   = {},
    EXCLUDE_PERIPHERALS = {},

    -- Background automation (moved from Host #1)
    BOILER_INTERVAL       = 5,
    BOILER_FUEL_CHESTS    = {},
    BOILER_DEFAULT_FUELS  = { "createdieselgenerators:chip_wood_block", "minecraft:coal", "minecraft:charcoal" },
    BOILER_FLUID_TANKS    = {},
    BOILER_DEFAULT_FLUIDS = { "createdieselgenerators:biodiesel", "createdieselgenerators:diesel", "createdieselgenerators:gasoline", "minecraft:lava" },
    REDSTONE_RULES        = {},
    STOCK_ALERTS          = {},
    EXPRESS_ADDRESSES     = { "工地", "宿舍", "停机坪", "仓库" },
    LOADOUT_PRESETS       = {},

    -- Communication channel with Host #1 (works over BOTH wired & wireless modems)
    WIRELESS_CHANNEL    = 6699,
    AUTO_REFRESH_SEC    = 10,

    -- External files & local persistence
    VAULT_CONFIG_FILE   = "vault_config.lua",
    HOST_CONFIG_FILE    = "factory_config.lua",
    DICT_FILE           = "factory_dict.lua",
    DICT_DIR            = "dicts",
    FAVS_SAVE_FILE      = "/vault2_favs.cfg",
    KITS_SAVE_FILE      = "/vault2_kits.cfg",
    ALERTS_SAVE_FILE    = "/vault2_alerts.cfg",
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
            [colors.black]     = 0x101411,
            [colors.gray]      = 0x1A201C,
            [colors.lightGray] = 0x262F29,
            [colors.brown]     = 0x8B9A8F,
            [colors.white]     = 0xECF0EC,
            [colors.blue]      = 0x2A4032,
            [colors.green]     = 0x2D7A54,
            [colors.lime]      = 0x9ED6A1,
            [colors.cyan]      = 0x7EC8D2,
            [colors.lightBlue] = 0x7FAFD4,
            [colors.yellow]    = 0xE6DF9E,
            [colors.orange]    = 0xE4AD6B,
            [colors.red]       = 0xC44D56,
            [colors.pink]      = 0xF09A9E,
            [colors.purple]    = 0x675896,
            [colors.magenta]   = 0xC39EE0,
        }
    },
    {
        name = "Brass", cn = "黄铜黑",
        pal = {
            [colors.black]     = 0x11151C,
            [colors.gray]      = 0x1B212C,
            [colors.lightGray] = 0x2A3343,
            [colors.brown]     = 0x8695AE,
            [colors.white]     = 0xF1F5F9,
            [colors.blue]      = 0x22324B,
            [colors.green]     = 0x1D9A61,
            [colors.lime]      = 0x34D399,
            [colors.cyan]      = 0x38BDF8,
            [colors.lightBlue] = 0x60A5FA,
            [colors.yellow]    = 0xF5CB5C,
            [colors.orange]    = 0xE09238,
            [colors.red]       = 0xD64550,
            [colors.pink]      = 0xFB7185,
            [colors.purple]    = 0x7C5CE0,
            [colors.magenta]   = 0xC084FC,
        }
    },
    {
        name = "Lavender", cn = "薰衣草",
        pal = {
            [colors.black]     = 0x131118,
            [colors.gray]      = 0x1E1B26,
            [colors.lightGray] = 0x2D2838,
            [colors.brown]     = 0x9990AB,
            [colors.white]     = 0xEFEBF5,
            [colors.blue]      = 0x3A3152,
            [colors.green]     = 0x358262,
            [colors.lime]      = 0xCBB5FF,
            [colors.cyan]      = 0x93C9E8,
            [colors.lightBlue] = 0xA89CE6,
            [colors.yellow]    = 0xECE2B0,
            [colors.orange]    = 0xEBAA82,
            [colors.red]       = 0xC95264,
            [colors.pink]      = 0xF4A3B8,
            [colors.purple]    = 0x6D52A6,
            [colors.magenta]   = 0xDFA8E6,
        }
    },
    {
        name = "Ocean", cn = "晴空蓝",
        pal = {
            [colors.black]     = 0x0F141A,
            [colors.gray]      = 0x19212B,
            [colors.lightGray] = 0x263240,
            [colors.brown]     = 0x8A9DB0,
            [colors.white]     = 0xEBF1F7,
            [colors.blue]      = 0x26415C,
            [colors.green]     = 0x278766,
            [colors.lime]      = 0x96C8FF,
            [colors.cyan]      = 0x82D6B8,
            [colors.lightBlue] = 0x7EB4E8,
            [colors.yellow]    = 0xE4DF9E,
            [colors.orange]    = 0xE6B076,
            [colors.red]       = 0xC9505C,
            [colors.pink]      = 0xF29CA6,
            [colors.purple]    = 0x5E62A8,
            [colors.magenta]   = 0xB8A6E8,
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

local function ico(ascii, uni)
    if CONFIG.ENABLE_CN_UI and uni then return uni end
    return ascii
end

local function formatMb(mb)
    mb = math.floor(tonumber(mb) or 0)
    if mb >= 1000000 then return string.format("%.1fkB", mb / 1000000) end
    if mb >= 1000 then return string.format("%.1fB", mb / 1000) end
    return tostring(mb) .. "mB"
end

local function getFluidColor(fid)
    local low = tostring(fid or ""):lower()
    if low:find("lava", 1, true) or low:find("blaze", 1, true) then return colors.orange end
    if low:find("water", 1, true) then return colors.lightBlue end
    if low:find("milk", 1, true) or low:find("latex", 1, true) then return colors.white end
    if low:find("honey", 1, true) or low:find("bio", 1, true) or low:find("diesel", 1, true) or low:find("gasoline", 1, true) or low:find("oil", 1, true) or low:find("seed", 1, true) then return colors.yellow end
    if low:find("choc", 1, true) or low:find("tea", 1, true) or low:find("coffee", 1, true) then return colors.brown end
    if low:find("exp", 1, true) or low:find("xp", 1, true) or low:find("acid", 1, true) then return colors.lime end
    if low:find("blood", 1, true) or low:find("red", 1, true) or low:find("ketchup", 1, true) then return colors.red end
    if low:find("potion", 1, true) or low:find("ender", 1, true) or low:find("purple", 1, true) then return colors.magenta end
    return colors.cyan
end

local SUBCAT_CACHE = {}
local SUBCAT_LABELS = {
    __ALL__ = { en = "All in Group",     cn = "全部展开" },
    tech    = { en = "Redstone & Tech",  cn = "红石与机械" },
    tools   = { en = "Tools & Gear",     cn = "工具与装备" },
    build   = { en = "Building Blocks",  cn = "建筑与石木" },
    decor   = { en = "Functional",       cn = "功能与装饰" },
    mat     = { en = "Ores & Materials", cn = "矿物与材料" },
    food    = { en = "Food & Cooking",   cn = "食物与烹饪" },
    misc    = { en = "Other Items",      cn = "其他物品" },
}

local function getItemSubCat(itemId)
    if not itemId or itemId == "" then return "misc" end
    if SUBCAT_CACHE[itemId] then return SUBCAT_CACHE[itemId] end
    local bare = tostring(itemId):lower()
    bare = bare:match(":(.+)$") or bare
    local res = "misc"
    if bare:find("cooked_", 1, true) or bare:find("baked_", 1, true) or bare:find("bread", 1, true)
        or bare:find("cake", 1, true) or bare:find("pie", 1, true) or bare:find("cookie", 1, true)
        or bare:find("stew", 1, true) or bare:find("soup", 1, true) or bare:find("sugar", 1, true)
        or bare:find("chocolate", 1, true) or bare:find("tea", 1, true) or bare:find("dough", 1, true) or bare:find("flour", 1, true) then
        res = "food"
    elseif bare:find("redstone", 1, true) or bare:find("piston", 1, true) or bare:find("observer", 1, true)
        or bare:find("hopper", 1, true) or bare:find("rail", 1, true) or bare:find("crafter", 1, true)
        or bare:find("shaft", 1, true) or bare:find("cogwheel", 1, true) or bare:find("gear", 1, true)
        or bare:find("belt", 1, true) or bare:find("funnel", 1, true) or bare:find("chute", 1, true)
        or bare:find("depot", 1, true) or bare:find("basin", 1, true) or bare:find("deployer", 1, true)
        or bare:find("press", 1, true) or bare:find("mixer", 1, true) or bare:find("saw", 1, true)
        or bare:find("spout", 1, true) or bare:find("pipe", 1, true) or bare:find("pump", 1, true)
        or bare:find("tank", 1, true) or bare:find("valve", 1, true) or bare:find("engine", 1, true)
        or bare:find("wheel", 1, true) or bare:find("bearing", 1, true) or bare:find("clutch", 1, true)
        or bare:find("casing", 1, true) or bare:find("mechanism", 1, true) or bare:find("burner", 1, true) then
        res = "tech"
    elseif bare:find("sword", 1, true) or bare:find("pickaxe", 1, true) or bare:find("_axe", 1, true)
        or bare:find("shovel", 1, true) or bare:find("_hoe", 1, true) or bare:find("helmet", 1, true)
        or bare:find("chestplate", 1, true) or bare:find("leggings", 1, true) or bare:find("boots", 1, true)
        or bare:find("bow", 1, true) or bare:find("arrow", 1, true) or bare:find("shield", 1, true)
        or bare:find("wrench", 1, true) or bare:find("goggles", 1, true) or bare:find("bucket", 1, true) then
        res = "tools"
    elseif bare:find("chest", 1, true) or bare:find("barrel", 1, true) or bare:find("furnace", 1, true)
        or bare:find("anvil", 1, true) or bare:find("torch", 1, true) or bare:find("lantern", 1, true)
        or bare:find("bed", 1, true) or bare:find("sign", 1, true) or bare:find("vault", 1, true)
        or bare:find("shulker", 1, true) or bare:find("bookshelf", 1, true) or bare:find("lamp", 1, true) then
        res = "decor"
    elseif bare:find("planks", 1, true) or bare:find("slab", 1, true) or bare:find("stairs", 1, true)
        or bare:find("fence", 1, true) or bare:find("door", 1, true) or bare:find("wall", 1, true)
        or bare:find("brick", 1, true) or bare:find("stone", 1, true) or bare:find("deepslate", 1, true)
        or bare:find("andesite", 1, true) or bare:find("glass", 1, true) or bare:find("wool", 1, true)
        or bare:find("log", 1, true) or bare:find("wood", 1, true) or bare:find("concrete", 1, true)
        or bare:find("terracotta", 1, true) or bare:find("scaffolding", 1, true) then
        res = "build"
    elseif bare:find("ingot", 1, true) or bare:find("nugget", 1, true) or bare:find("sheet", 1, true)
        or bare:find("dye", 1, true) or bare:find("dust", 1, true) or bare:find("coal", 1, true)
        or bare:find("diamond", 1, true) or bare:find("emerald", 1, true) or bare:find("lapis", 1, true)
        or bare:find("quartz", 1, true) or bare:find("alloy", 1, true) or bare:find("raw_", 1, true)
        or bare:find("paper", 1, true) or bare:find("stick", 1, true) or bare:find("block", 1, true) then
        res = "mat"
    end
    SUBCAT_CACHE[itemId] = res
    return res
end

local function getSubCatLabel(subId)
    local m = SUBCAT_LABELS[subId]
    if m then return tr(m.en, m.cn) end
    return tostring(subId or "-")
end

local function loadLuaTable(path)
    if not path or not fs.exists(path) then return nil end
    local ok, res = pcall(dofile, path)
    if ok and type(res) == "table" then return res end
    return nil
end

local dictLoadedOnce = false

local function loadExternalConfigs(skipDict)
    local ex = {}
    local function addEx(v)
        if type(v) == "string" and v ~= "" then ex[v] = true end
    end
    local function addExList(tbl)
        if type(tbl) == "string" then
            addEx(tbl)
        elseif type(tbl) == "table" then
            for _, entry in ipairs(tbl) do
                if type(entry) == "table" then
                    addEx(entry.target or entry.source or entry[1])
                else
                    addEx(entry)
                end
            end
        end
    end
    addExList(CONFIG.EXCLUDE_PERIPHERALS)

    -- 1. Optional host factory_config.lua (supports both old & current workstation key names)
    local hcfg = loadLuaTable(CONFIG.HOST_CONFIG_FILE)
    if hcfg then
        if hcfg.ENABLE_CN_UI ~= nil then CONFIG.ENABLE_CN_UI = hcfg.ENABLE_CN_UI end
        if hcfg.CN_CHAR_WIDTH then CONFIG.CN_CHAR_WIDTH = hcfg.CN_CHAR_WIDTH end
        if hcfg.WIRELESS_CHANNEL then CONFIG.WIRELESS_CHANNEL = hcfg.WIRELESS_CHANNEL end
        local hStor = hcfg.STORAGES or hcfg.STORAGE
        if type(hStor) == "table" and #hStor > 0 and #CONFIG.STORAGES == 0 then
            CONFIG.STORAGES = hStor
        end
        for _, k in ipairs({
            "OUTPUT_CHEST", "INPUT_CHEST",
            "DEPOT_DEPLOYER", "DEPLOYER", "DEPOT_PRESS", "DEPOT_SPOUT", "SPOUT",
            "BASIN_COMPACT", "BURNER_COMPACT", "BASIN_MIXER", "BURNER_MIXER",
            "DEPOT_WASH", "DEPOT_SMELT", "DEPOT_SMOKE", "DEPOT_HAUNT",
            "CRUSHER_IN", "CRUSHER_OUT", "SAW_IN", "SAW_OUT", "CRAFTER_OUT",
            "DEPLOY_DEPOT", "DEPLOY_TOOL", "PRESS_DEPOT", "SPOUT_DEPOT", "SPOUT_BLOCK",
            "WASH_DEPOT", "SMELT_DEPOT", "SMOKE_DEPOT", "HAUNT_DEPOT",
            "MIX_BASIN", "MIX_FEEDER", "COMPACT_BASIN", "COMPACT_FEEDER",
            "CRUSH_IN", "CRUSH_OUT",
        }) do addEx(hcfg[k]) end
        addExList(hcfg.PACKAGER_BUFFERS)
        addExList(hcfg.BOILER_FUEL_CHESTS)
        addExList(hcfg.BOILER_FLUID_TANKS)
        if type(hcfg.CRAFTER_GRID) == "table" then
            for _, row in pairs(hcfg.CRAFTER_GRID) do
                if type(row) == "table" then
                    for _, cell in pairs(row) do addEx(cell) end
                end
            end
        end
    end

    -- 2. Dedicated vault_config.lua overrides everything
    local vcfg = loadLuaTable(CONFIG.VAULT_CONFIG_FILE)
    if vcfg then
        for k, v in pairs(vcfg) do
            CONFIG[k] = v
        end
        addExList(vcfg.EXCLUDE_PERIPHERALS)
    end

    -- Always exclude special I/O, intake, packager buffers, and boiler fuelers from main storage/tanks
    addEx(CONFIG.IO_CHEST)
    addEx(CONFIG.INPUT_CHEST)
    addExList(CONFIG.PACKAGER_BUFFERS)
    addExList(CONFIG.BOILER_FUEL_CHESTS)
    addExList(CONFIG.BOILER_FLUID_TANKS)
    CONFIG._excludeSet = ex

    local exMon = {}
    if type(CONFIG.EXCLUDE_MONITORS) == "table" then
        for _, m in ipairs(CONFIG.EXCLUDE_MONITORS) do
            if type(m) == "string" and m ~= "" then exMon[m] = true end
        end
    end
    if hcfg and type(hcfg.MONITOR_MAIN) == "string" and hcfg.MONITOR_MAIN ~= "" then
        exMon[hcfg.MONITOR_MAIN] = true
    end
    CONFIG._excludeMonSet = exMon

    -- 3. Optional local Chinese dictionary + cached host dictionary + /dicts/ packs (load once at boot)
    if not skipDict and not dictLoadedOnce then
        dictLoadedOnce = true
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
            local cached = loadLuaTable(CONFIG.DICT_CACHE_FILE)
            if type(cached) == "table" then
                if cached.enableCn ~= nil then CONFIG.ENABLE_CN_UI = cached.enableCn end
                if cached.cnWidth then CONFIG.CN_CHAR_WIDTH = cached.cnWidth end
                mergeDict(cached)
            end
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
    if ns == "__fav__" then return tr("*Pin", "★常用") end
    if ns == "__recent__" then return tr("Recent", "最近") end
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
local function yieldPreserveEvents()
    local tok = "_y_" .. tostring(os.clock())
    os.queueEvent(tok)
    local saved = {}
    while true do
        local ev = { os.pullEventRaw() }
        if ev[1] == "terminate" then error("Terminated", 0) end
        if ev[1] == tok then break end
        table.insert(saved, ev)
    end
    for _, ev in ipairs(saved) do os.queueEvent(unpackFn(ev)) end
end

local function parallelRun(tasks)
    if not tasks or #tasks == 0 then return end
    local cos, filters, alive = {}, {}, 0
    for i, fn in ipairs(tasks) do
        local co = coroutine.create(fn)
        local ok, param = coroutine.resume(co)
        if not ok then
            -- ignore task error (already pcalled inside tasks)
        elseif coroutine.status(co) ~= "dead" then
            cos[i] = co
            filters[i] = param
            alive = alive + 1
        end
    end
    if alive == 0 then return end
    local saved = {}
    while alive > 0 do
        local ev = { os.pullEventRaw() }
        local evName = ev[1]
        if evName == "terminate" then error("Terminated", 0) end
        local consumed = false
        for i, co in pairs(cos) do
            local flt = filters[i]
            if flt == nil or flt == evName then
                consumed = true
                local ok, param = coroutine.resume(co, unpackFn(ev))
                if not ok or coroutine.status(co) == "dead" then
                    cos[i] = nil
                    filters[i] = nil
                    alive = alive - 1
                else
                    filters[i] = param
                end
            end
        end
        if not consumed or evName == "monitor_touch" or evName == "mouse_click"
           or evName == "mouse_scroll" or evName == "key" or evName == "char"
           or evName == "modem_message" or evName == "monitor_resize" or evName == "timer" then
            if evName ~= "task_complete" then
                table.insert(saved, ev)
            end
        end
    end
    for _, ev in ipairs(saved) do
        os.queueEvent(unpackFn(ev))
    end
end

local STORAGES = {}
local TANKS = {}
local STRESSOMETERS = {}
local SPEEDOMETERS = {}
local SPEED_CONTROLLERS = {}
local MODEMS = {}
local ioChest = { name = nil, wrap = nil }
local inputChest = { name = nil, wrap = nil }
local packagerBufCache = {}
local stockTicker = { name = nil, wrap = nil }
local monitor = nil
local monitorName = nil

local SIDES = { "left", "right", "top", "bottom", "front", "back" }
local SIDE_SET = { left = true, right = true, top = true, bottom = true, front = true, back = true }

local function wrapOpt(name)
    if type(name) ~= "string" or name == "" then return nil end
    if not peripheral.isPresent(name) then return nil end
    return peripheral.wrap(name)
end

local function isProcessingPeripheral(name, pType)
    local low = (tostring(name or "") .. " " .. tostring(pType or "")):lower()
    for _, kw in ipairs({
        "depot", "basin", "deployer", "crafter", "spout", "millstone",
        "crushing", "chute", "funnel", "belt", "burner", "furnace",
        "hopper", "dropper", "dispenser", "saw", "press", "mixer",
        "packager", "frogport"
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

local function findStockTicker()
    for _, name in ipairs(peripheral.getNames()) do
        local pType = tostring(peripheral.getType(name) or "")
        local low = pType:lower()
        if pType == "Create_StockTicker" or low:find("stock_ticker", 1, true) or low:find("stockticker", 1, true) then
            local w = peripheral.wrap(name)
            if w and w.stock then
                return w, name
            end
        end
    end
    return nil, nil
end

local function getPackagerBufferList()
    local out, seen = {}, {}
    local raw = CONFIG.PACKAGER_BUFFERS
    if type(raw) == "string" and raw ~= "" then
        table.insert(out, raw)
    elseif type(raw) == "table" then
        for _, entry in ipairs(raw) do
            local nm = (type(entry) == "table") and (entry.source or entry.target or entry[1]) or entry
            if type(nm) == "string" and nm ~= "" and not seen[nm] then
                seen[nm] = true
                table.insert(out, nm)
            end
        end
    end
    return out
end

local function scanNetwork()
    STORAGES = {}
    TANKS = {}
    STRESSOMETERS = {}
    SPEEDOMETERS = {}
    SPEED_CONTROLLERS = {}
    MODEMS = {}
    ioChest = { name = nil, wrap = nil }
    inputChest = { name = nil, wrap = nil }
    packagerBufCache = {}
    stockTicker = { name = nil, wrap = nil }
    monitor = nil
    monitorName = nil

    local exclude = CONFIG._excludeSet or {}
    local exMon = CONFIG._excludeMonSet or {}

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

    -- 2. Bind monitor (explicit > adjacent side > non-excluded network monitor)
    if CONFIG.MONITOR and CONFIG.MONITOR ~= "" and peripheral.isPresent(CONFIG.MONITOR) then
        monitorName = CONFIG.MONITOR
        monitor = peripheral.wrap(monitorName)
    else
        for _, side in ipairs(SIDES) do
            if not exMon[side] and peripheral.isPresent(side) and peripheral.getType(side) == "monitor" then
                monitorName = side
                monitor = peripheral.wrap(side)
                break
            end
        end
        if not monitor then
            for _, name in ipairs(peripheral.getNames()) do
                if not exMon[name] and peripheral.getType(name) == "monitor" then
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

    -- 3. Bind IO_CHEST (explicit > adjacent inventory) & INPUT_CHEST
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
    if CONFIG.INPUT_CHEST and CONFIG.INPUT_CHEST ~= "" and CONFIG.INPUT_CHEST ~= ioChest.name then
        local w = wrapOpt(CONFIG.INPUT_CHEST)
        if w and w.list and w.pushItems then
            inputChest.name = CONFIG.INPUT_CHEST
            inputChest.wrap = w
        end
    end

    -- 4. Bind STORAGES (skip local sides & excluded stations/boilers/buffers)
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
            if (not SIDE_SET[name]) and name ~= ioChest.name and not exclude[name] and not addedStorage[name] then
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

    -- 5. Bind Fluid Tanks (explicit or auto-discover non-excluded networked tanks)
    if type(CONFIG.FLUID_TANKS) == "table" and #CONFIG.FLUID_TANKS > 0 then
        for _, name in ipairs(CONFIG.FLUID_TANKS) do
            if not exclude[name] and peripheral.isPresent(name) then
                local w = peripheral.wrap(name)
                if w and w.tanks then
                    table.insert(TANKS, { name = name, wrap = w })
                end
            end
        end
    else
        for _, name in ipairs(peripheral.getNames()) do
            if (not SIDE_SET[name]) and not exclude[name] then
                local pType = tostring(peripheral.getType(name) or ""):lower()
                if not isProcessingPeripheral(name, pType) then
                    local w = peripheral.wrap(name)
                    if w and w.tanks then
                        table.insert(TANKS, { name = name, wrap = w })
                    end
                end
            end
        end
    end

    -- 6. Bind Kinetic Gauges & Speed Controllers (explicit list or auto-discover)
    local function addGauge(list, entry, kind)
        local id = type(entry) == "table" and entry.id or entry
        local lbl = type(entry) == "table" and entry.label or nil
        local w = wrapOpt(id)
        if not w then return end
        if kind == "stress" and w.getStress and w.getStressCapacity then
            table.insert(list, { name = id, label = lbl, wrap = w })
        elseif kind == "speed" and w.getSpeed then
            table.insert(list, { name = id, label = lbl, wrap = w })
        elseif kind == "ctrl" and w.getTargetSpeed and w.setTargetSpeed then
            table.insert(list, { name = id, label = lbl, wrap = w })
        end
    end
    if type(CONFIG.STRESSOMETERS) == "table" and #CONFIG.STRESSOMETERS > 0 then
        for _, e in ipairs(CONFIG.STRESSOMETERS) do addGauge(STRESSOMETERS, e, "stress") end
    end
    if type(CONFIG.SPEEDOMETERS) == "table" and #CONFIG.SPEEDOMETERS > 0 then
        for _, e in ipairs(CONFIG.SPEEDOMETERS) do addGauge(SPEEDOMETERS, e, "speed") end
    end
    if type(CONFIG.SPEED_CONTROLLERS) == "table" and #CONFIG.SPEED_CONTROLLERS > 0 then
        for _, e in ipairs(CONFIG.SPEED_CONTROLLERS) do addGauge(SPEED_CONTROLLERS, e, "ctrl") end
    end
    local autoStress = (#STRESSOMETERS == 0)
    local autoSpeed  = (#SPEEDOMETERS == 0)
    local autoCtrl   = (#SPEED_CONTROLLERS == 0)
    if autoStress or autoSpeed or autoCtrl then
        for _, name in ipairs(peripheral.getNames()) do
            if not exclude[name] then
                local w = peripheral.wrap(name)
                if w then
                    local pType = tostring(peripheral.getType(name) or ""):lower()
                    if autoStress and w.getStress and w.getStressCapacity then
                        table.insert(STRESSOMETERS, { name = name, wrap = w })
                    elseif autoSpeed and w.getSpeed and not w.setTargetSpeed and pType:find("speedometer", 1, true) then
                        table.insert(SPEEDOMETERS, { name = name, wrap = w })
                    end
                    if autoCtrl and w.getTargetSpeed and w.setTargetSpeed then
                        table.insert(SPEED_CONTROLLERS, { name = name, wrap = w })
                    end
                end
            end
        end
    end

    -- 7. Bind Create 6.0 Stock Ticker (if attached on wired network)
    local tkW, tkName = findStockTicker()
    stockTicker.name = tkName
    stockTicker.wrap = tkW
end

local lastDirtySentAt = -999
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

local function notifyHostStockDirty(force)
    local now = os.clock()
    if (not force) and (now - lastDirtySentAt) < 1.5 then return end
    lastDirtySentAt = now
    sendToHost("stock_dirty")
end

-- ============================================================
-- [3. Persistent State (Favorites, Custom Kits, Alerts, Automation)]
-- ============================================================
local state = {
    themeIdx    = 1, -- Sage 鼠尾草（与 1 号主机完全一致）
    tab         = "storage", -- storage | fluids | capacity | kits | express
    capView     = "storage", -- storage | kinetic | redstone | alerts
    items       = {},
    itemMap     = {},
    mods        = { "__fav__", "__recent__", "all" },
    modFilter   = "all",
    subCat      = nil,   -- nil | "FOLDERS" | subcat id | "__ALL__"
    topHogs     = false,
    recent      = {},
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
    kinetic     = { hasAny = false, stress = 0, capacity = 0, pct = 0, over = false, rpm = 0, mainRaw = nil, stressList = {}, speedList = {}, controllers = {} },
    favs        = {},
    kits        = {},
    kitSelIdx   = 1,
    kitPage     = 1,
    alertOverrides = {},
    rsStates    = {},
    expStock    = {},
    expPage     = 1,
    expSelIdx   = 1,
    expQty      = 64,
    expAddrIdx  = 1,
    expCart     = {},
    boilerOps   = 0,
    pkgMoved    = 0,
    intakeMoved = 0,
    toast       = "",
    toastLevel  = "ok",
    toastUntil  = 0,
    hostStatus  = nil,
    lastHostMode = nil,
    dictSynced  = false,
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

local function getCfgCandidatePaths(basePath)
    local base = tostring(basePath or ""):gsub("^/+", "")
    local paths = {}
    local diskDirs = { "disk", "disk2", "disk3", "disk4" }
    for _, d in ipairs(diskDirs) do
        if fs.exists(d) and fs.isDir(d) and (not fs.isReadOnly or not fs.isReadOnly(d)) then
            table.insert(paths, d .. "/" .. base)
        end
    end
    table.insert(paths, "/" .. base)
    return paths
end

local function loadCfgData(basePath)
    if not basePath or basePath == "" then return nil end
    for _, p in ipairs(getCfgCandidatePaths(basePath)) do
        if fs.exists(p) then
            local ok, res = pcall(function()
                local f = fs.open(p, "rb") or fs.open(p, "r")
                if not f then return nil end
                local raw = f.readAll()
                f.close()
                if type(raw) ~= "string" or raw == "" then return nil end
                return textutils.unserialize(raw)
            end)
            if ok and type(res) == "table" then return res end
        end
    end
    return nil
end

local function saveCfgData(basePath, tbl)
    if not basePath or basePath == "" then return false, "no path" end
    local okSer, raw = pcall(textutils.serialize, tbl or {})
    if not okSer or type(raw) ~= "string" then return false, "serialize" end
    local lastErr = "disk full"
    for _, p in ipairs(getCfgCandidatePaths(basePath)) do
        local okW, errW = pcall(function()
            local f, ferr = fs.open(p, "wb")
            if not f then f, ferr = fs.open(p, "w") end
            if not f then error(ferr or "open failed") end
            f.write(raw)
            f.close()
        end)
        if okW then return true, p end
        lastErr = tostring(errW or "write err")
    end
    return false, lastErr
end

local function loadPersist()
    local d1 = loadCfgData(CONFIG.FAVS_SAVE_FILE)
    if type(d1) == "table" then state.favs = d1 end
    local d2 = loadCfgData(CONFIG.KITS_SAVE_FILE)
    if type(d2) == "table" then state.kits = d2 end
    local d3 = loadCfgData(CONFIG.ALERTS_SAVE_FILE)
    if type(d3) == "table" then state.alertOverrides = d3 end
end

local function saveFavs()
    local ok, err = saveCfgData(CONFIG.FAVS_SAVE_FILE, state.favs or {})
    if not ok then setToast(tr("Save favs failed: ", "收藏保存失败: ") .. tostring(err), 3.5, "err") end
end

local function saveKits()
    local ok, err = saveCfgData(CONFIG.KITS_SAVE_FILE, state.kits or {})
    if not ok then setToast(tr("Save kits failed: ", "套组保存失败: ") .. tostring(err), 3.5, "err") end
end

local function saveAlerts()
    if not CONFIG.ALERTS_SAVE_FILE then return end
    local ok, err = saveCfgData(CONFIG.ALERTS_SAVE_FILE, state.alertOverrides or {})
    if not ok then setToast(tr("Save alerts failed: ", "警戒保存失败: ") .. tostring(err), 3.5, "err") end
end

local function getEffectiveAlerts()
    local eff = {}
    for k, v in pairs(CONFIG.STOCK_ALERTS or {}) do
        if tonumber(v) and tonumber(v) > 0 then eff[k] = tonumber(v) end
    end
    for k, v in pairs(state.alertOverrides or {}) do
        if v == false or (tonumber(v) and tonumber(v) <= 0) then
            eff[k] = nil
        elseif tonumber(v) and tonumber(v) > 0 then
            eff[k] = tonumber(v)
        end
    end
    return eff
end

local function getAlertLists()
    local eff = getEffectiveAlerts()
    local allList, lowList = {}, {}
    for id, minQ in pairs(eff) do
        local have = state.itemMap[id] or 0
        local pct = math.min(100, math.floor((have / math.max(1, minQ)) * 100 + 0.5))
        local row = { id = id, name = itemDisplayName(id), have = have, min = minQ, pct = pct, isLow = (have < minQ) }
        table.insert(allList, row)
        if row.isLow then table.insert(lowList, row) end
    end
    local function cmp(a, b)
        if a.pct == b.pct then return a.name:lower() < b.name:lower() end
        return a.pct < b.pct
    end
    table.sort(allList, cmp)
    table.sort(lowList, cmp)
    return allList, lowList
end

local function toggleItemAlert(itemId, qty)
    if not itemId or itemId == "" then return end
    local eff = getEffectiveAlerts()
    if eff[itemId] then
        state.alertOverrides[itemId] = false
        saveAlerts()
        setToast(tr("Alert OFF: ", "已关闭警戒: ") .. itemDisplayName(itemId), 2.2, "warn")
    else
        local q = math.max(1, math.floor(tonumber(qty) or 64))
        state.alertOverrides[itemId] = q
        saveAlerts()
        setToast(string.format("%s %s <%d", tr("Alert ON:", "已设警戒:"), itemDisplayName(itemId), q), 2.4, "ok")
    end
end

local function getAllKits()
    local out = {}
    for _, p in ipairs(CONFIG.LOADOUT_PRESETS or {}) do
        if type(p) == "table" and type(p.items) == "table" then
            local norm = {}
            for _, it in ipairs(p.items) do
                local id = it.id or it[1]
                local cnt = tonumber(it.count or it[2]) or 1
                if id then table.insert(norm, { id = id, count = cnt }) end
            end
            table.insert(out, {
                name   = CONFIG.ENABLE_CN_UI and (p.name or p.en or "Kit") or (p.en or p.name or "Kit"),
                items  = norm,
                custom = false,
            })
        end
    end
    for idx, k in ipairs(state.kits or {}) do
        if type(k) == "table" and type(k.items) == "table" then
            table.insert(out, { name = k.name, items = k.items, custom = true, customIdx = idx })
        end
    end
    return out
end

local updateRedstoneLines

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
    local modList = { "__fav__", "__recent__", "all" }
    for _, e in ipairs(mods) do table.insert(modList, e.m) end
    state.mods = modList
    if state.modFilter ~= "all" and state.modFilter ~= "__fav__" and state.modFilter ~= "__recent__" and not modCounts[state.modFilter] then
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
    if updateRedstoneLines then updateRedstoneLines() end
end

local function refreshFluids()
    local fMap, fTankMap, tLists, tasks = {}, {}, {}, {}
    for idx, tk in ipairs(TANKS) do
        table.insert(tasks, function()
            local ok, tList = pcall(tk.wrap.tanks)
            if ok and tList then tLists[idx] = tList end
        end)
    end
    parallelRun(tasks)

    for idx = 1, #TANKS do
        local tk = TANKS[idx]
        local tList = tLists[idx]
        if tList then
            local seenInTk = {}
            for _, t in pairs(tList) do
                local cap = t.capacity or 8000
                local amt = t.amount or 0
                if t.name and t.name ~= "" and amt > 0 then
                    if not fMap[t.name] then
                        fMap[t.name] = { id = t.name, name = fluidDisplayName(t.name), amount = 0, capacity = 0 }
                    end
                    fMap[t.name].amount = fMap[t.name].amount + amt
                    fMap[t.name].capacity = fMap[t.name].capacity + cap
                    if not seenInTk[t.name] then
                        seenInTk[t.name] = true
                        if not fTankMap[t.name] then fTankMap[t.name] = {} end
                        table.insert(fTankMap[t.name], tk)
                    end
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
    state.fluidMap = fMap
    state.fluidTankMap = fTankMap
end

local function refreshKinetic()
    local sList, spList, ctrls, tasks = {}, {}, {}, {}
    local totS, totC, maxPct, anyOver = 0, 0, 0, false
    local mainRpm, mainRaw = nil, nil
    for idx, sm in ipairs(STRESSOMETERS) do
        table.insert(tasks, function()
            local ok1, s = pcall(sm.wrap.getStress)
            local ok2, c = pcall(sm.wrap.getStressCapacity)
            if ok1 and ok2 then
                s, c = tonumber(s) or 0, tonumber(c) or 0
                local over = (c > 0 and s > c) or (c == 0 and s > 0)
                local p = (c > 0) and math.min(999, math.floor((s / c) * 100 + 0.5)) or (s > 0 and 100 or 0)
                sList[idx] = { label = sm.label or (tr("Stress #", "应力线 #") .. idx), stress = s, cap = c, pct = p, over = over }
            end
        end)
    end
    for idx, sp in ipairs(SPEEDOMETERS) do
        table.insert(tasks, function()
            local ok, r = pcall(sp.wrap.getSpeed)
            if ok and type(r) == "number" then
                spList[idx] = { label = sp.label or (tr("Speed #", "转速表 #") .. idx), rpm = math.floor(math.abs(r) + 0.5), raw = math.floor(r + (r >= 0 and 0.5 or -0.5)) }
            end
        end)
    end
    for idx, sc in ipairs(SPEED_CONTROLLERS) do
        table.insert(tasks, function()
            local ok, r = pcall(sc.wrap.getTargetSpeed)
            local v = (ok and type(r) == "number") and math.floor(r + (r >= 0 and 0.5 or -0.5)) or 0
            ctrls[idx] = { idx = idx, name = sc.name, label = sc.label or (tr("Ctrl #", "调速器 #") .. idx), rpm = v }
        end)
    end
    parallelRun(tasks)

    local sArr, spArr, cArr = {}, {}, {}
    for idx = 1, #STRESSOMETERS do
        local g = sList[idx]
        if g then
            totS = totS + g.stress; totC = totC + g.cap
            if g.pct > maxPct then maxPct = g.pct end
            if g.over then anyOver = true end
            table.insert(sArr, g)
        end
    end
    for idx = 1, #SPEEDOMETERS do
        local g = spList[idx]
        if g then
            if mainRaw == nil then mainRaw = g.raw; mainRpm = g.rpm end
            table.insert(spArr, g)
        end
    end
    for idx = 1, #SPEED_CONTROLLERS do
        local g = ctrls[idx]
        if g then
            if mainRaw == nil then mainRaw = g.rpm; mainRpm = math.abs(g.rpm) end
            table.insert(cArr, g)
        end
    end
    local hasAny = (#sArr > 0 or #spArr > 0 or #cArr > 0)
    state.kinetic = {
        hasAny = hasAny, stress = totS, capacity = totC, pct = maxPct, over = anyOver,
        rpm = mainRpm or 0, mainRaw = mainRaw,
        stressList = sArr, speedList = spArr, controllers = cArr,
    }
end

local function recordRecentPickup(itemId)
    if not itemId or itemId == "" then return end
    local rec = state.recent or {}
    for i = #rec, 1, -1 do
        if rec[i] == itemId then table.remove(rec, i) end
    end
    table.insert(rec, 1, itemId)
    while #rec > 16 do table.remove(rec) end
    state.recent = rec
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
        recordRecentPickup(itemId)
        notifyHostStockDirty(true)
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
        notifyHostStockDirty(true)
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
        notifyHostStockDirty(true)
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
-- [4.5 Background Warehouse Automation (Offloaded from Host #1)]
-- ============================================================
local function pushItemsFromStorages(targetName, itemId, wantQty)
    local remain = math.max(0, math.floor(tonumber(wantQty) or 0))
    if remain <= 0 or #STORAGES == 0 then return 0 end
    local moved = 0
    for _, st in ipairs(STORAGES) do
        if remain <= 0 then break end
        local okL, list = pcall(st.wrap.list)
        if okL and type(list) == "table" then
            for slot, it in pairs(list) do
                if remain <= 0 then break end
                if it and it.name == itemId and (it.count or 0) > 0 then
                    local take = math.min(remain, it.count)
                    local okP, m = pcall(st.wrap.pushItems, targetName, slot, take)
                    if okP and type(m) == "number" and m > 0 then
                        moved = moved + m
                        remain = remain - m
                    end
                end
            end
        end
    end
    return moved
end

local function pushFluidFromTanks(targetName, fluidId, wantMb)
    local remain = math.max(0, math.floor(tonumber(wantMb) or 0))
    if remain <= 0 or #TANKS == 0 then return 0 end
    local srcList = (state.fluidTankMap and state.fluidTankMap[fluidId]) or nil
    if not srcList or #srcList == 0 then return 0 end
    local moved = 0
    for _, tk in ipairs(srcList) do
        if remain <= 0 then break end
        if tk.wrap and tk.wrap.pushFluid then
            local okP, m = pcall(tk.wrap.pushFluid, targetName, remain, fluidId)
            if okP and type(m) == "number" and m > 0 then
                moved = moved + m
                remain = remain - m
            end
        end
    end
    return moved
end

local function flushPackagerBuffers()
    local bufs = getPackagerBufferList()
    if #bufs == 0 then return 0 end
    local destName = (type(CONFIG.PACKAGER_TARGET) == "string" and CONFIG.PACKAGER_TARGET ~= "")
        and CONFIG.PACKAGER_TARGET or (ioChest.name or CONFIG.IO_CHEST)
    if not destName or destName == "" then return 0 end
    local movedTotal = 0
    for _, bName in ipairs(bufs) do
        if bName ~= destName then
            local bWrap = packagerBufCache[bName] or wrapOpt(bName)
            packagerBufCache[bName] = bWrap
            if bWrap and bWrap.list and bWrap.pushItems then
                local ok, list = pcall(bWrap.list)
                if not ok or type(list) ~= "table" then
                    bWrap = wrapOpt(bName)
                    packagerBufCache[bName] = bWrap
                    if bWrap and bWrap.list then ok, list = pcall(bWrap.list) end
                end
                if ok and type(list) == "table" and next(list) ~= nil then
                    for slot, it in pairs(list) do
                        local cnt = it and it.count or 0
                        if cnt > 0 then
                            local okP, m = pcall(bWrap.pushItems, destName, slot, cnt)
                            if okP and type(m) == "number" and m > 0 then
                                movedTotal = movedTotal + m
                            end
                        end
                    end
                end
            end
        end
    end
    if movedTotal > 0 then
        state.pkgMoved = (state.pkgMoved or 0) + movedTotal
        notifyHostStockDirty(false)
    end
    return movedTotal
end

local function intakeFromInputChest()
    local inName = CONFIG.INPUT_CHEST
    if #STORAGES == 0 or not inName or inName == "" or inName == ioChest.name then return 0 end
    if not inputChest.wrap or inputChest.name ~= inName then
        inputChest.name = inName
        inputChest.wrap = wrapOpt(inName)
        if not inputChest.wrap then return 0 end
    end
    local ok, list = pcall(inputChest.wrap.list)
    if not ok or type(list) ~= "table" then
        inputChest.wrap = wrapOpt(inName)
        if not inputChest.wrap then return 0 end
        ok, list = pcall(inputChest.wrap.list)
        if not ok or type(list) ~= "table" then return 0 end
    end
    if next(list) == nil then return 0 end
    local movedTotal = 0
    for slot, it in pairs(list) do
        local remain = it and it.count or 0
        if remain > 0 then
            for _, st in ipairs(STORAGES) do
                if remain <= 0 then break end
                local okP, m = pcall(inputChest.wrap.pushItems, st.name, slot, remain)
                if okP and type(m) == "number" and m > 0 then
                    remain = remain - m
                    movedTotal = movedTotal + m
                end
            end
        end
    end
    if movedTotal > 0 then
        state.intakeMoved = (state.intakeMoved or 0) + movedTotal
        notifyHostStockDirty(false)
        refreshVault()
        setToast(string.format("%s x%d", tr("Auto-Intake:", "入库箱已吸入"), movedTotal), 2.4, "ok")
    end
    return movedTotal
end

local function tickBoilerFuelers()
    local totalActions = 0
    local solidEntries, fluidEntries, probeTasks = {}, {}, {}

    if type(CONFIG.BOILER_FUEL_CHESTS) == "table" then
        for idx, entry in ipairs(CONFIG.BOILER_FUEL_CHESTS) do
            local cfg = (type(entry) == "table") and entry or { target = tostring(entry or "") }
            local w = wrapOpt(cfg.target)
            if w and w.list then
                local slotObj = { cfg = cfg, w = w, list = nil }
                solidEntries[idx] = slotObj
                table.insert(probeTasks, function()
                    local okL, list = pcall(w.list)
                    if okL and type(list) == "table" then slotObj.list = list end
                end)
            end
        end
    end

    if type(CONFIG.BOILER_FLUID_TANKS) == "table" then
        for idx, entry in ipairs(CONFIG.BOILER_FLUID_TANKS) do
            local cfg = (type(entry) == "table") and entry or { target = tostring(entry or "") }
            local w = wrapOpt(cfg.target)
            if w and w.tanks then
                local slotObj = { cfg = cfg, w = w, tks = nil }
                fluidEntries[idx] = slotObj
                table.insert(probeTasks, function()
                    local okT, tks = pcall(w.tanks)
                    if okT and type(tks) == "table" then slotObj.tks = tks end
                end)
            end
        end
    end

    -- 并发一次读取全部锅炉箱与液燃室，仅耗时 1 tick (50ms)
    if #probeTasks > 0 then parallelRun(probeTasks) end

    for _, slotObj in pairs(solidEntries) do
        local cfg = slotObj.cfg
        local fuels = (type(cfg.items) == "table" and #cfg.items > 0) and cfg.items or (CONFIG.BOILER_DEFAULT_FUELS or {})
        local fuelSet = {}
        for _, fid in ipairs(fuels) do fuelSet[fid] = true end
        local curCnt = 0
        if slotObj.list then
            for _, it in pairs(slotObj.list) do
                if it and fuelSet[it.name] then curCnt = curCnt + (tonumber(it.count) or 0) end
            end
        end
        local minQ = tonumber(cfg.min) or 32
        local aimQ = math.max(minQ, tonumber(cfg.targetQty) or 128)
        if curCnt < minQ then
            local need = aimQ - curCnt
            local fed = 0
            for _, fid in ipairs(fuels) do
                if need <= 0 then break end
                local avail = state.itemMap[fid] or 0
                if avail > 0 then
                    local m = pushItemsFromStorages(cfg.target, fid, math.min(need, avail))
                    if m > 0 then fed = fed + m; need = need - m end
                end
            end
            if fed > 0 then
                totalActions = totalActions + 1
                state.boilerOps = (state.boilerOps or 0) + 1
                notifyHostStockDirty(false)
            end
        end
    end

    if next(fluidEntries) ~= nil then
        if not state.fluidTankMap then refreshFluids() end
        local pushTasks = {}
        for _, slotObj in pairs(fluidEntries) do
            local cfg = slotObj.cfg
            local fluids = (type(cfg.fluids) == "table" and #cfg.fluids > 0) and cfg.fluids or (CONFIG.BOILER_DEFAULT_FLUIDS or {})
            local fluidSet = {}
            for _, fid in ipairs(fluids) do fluidSet[fid] = true end
            local curMb, capMb = 0, 0
            if slotObj.tks then
                for _, fl in pairs(slotObj.tks) do
                    if fl then
                        if fluidSet[fl.name] then curMb = curMb + (tonumber(fl.amount) or 0) end
                        if tonumber(fl.capacity) and tonumber(fl.capacity) > 0 then capMb = capMb + tonumber(fl.capacity) end
                    end
                end
            end
            local minMb = tonumber(cfg.minMb) or (capMb > 0 and math.min(2000, math.max(250, math.floor(capMb * 0.5))) or 2000)
            local aimMb = math.max(minMb, tonumber(cfg.targetMb) or (capMb > 0 and math.min(8000, capMb) or 8000))
            if curMb < minMb then
                local wantNeed = aimMb - curMb
                local tgtName = cfg.target
                local pickFid = nil
                for _, fid in ipairs(fluids) do
                    if state.fluidTankMap and state.fluidTankMap[fid] and #state.fluidTankMap[fid] > 0 then
                        pickFid = fid
                        break
                    end
                end
                if pickFid then
                    table.insert(pushTasks, function()
                        local m = pushFluidFromTanks(tgtName, pickFid, wantNeed)
                        if m > 0 then
                            totalActions = totalActions + 1
                            state.boilerOps = (state.boilerOps or 0) + 1
                        end
                    end)
                end
            end
        end
        if #pushTasks > 0 then parallelRun(pushTasks) end
    end
    return totalActions
end

local function applyRedstoneOutput(targetStr, signal)
    if type(targetStr) ~= "string" or targetStr == "" then return false end
    local sig = (signal == true)
    local low = targetStr:lower()
    if SIDE_SET[low] then
        return redstone and redstone.setOutput and pcall(redstone.setOutput, low, sig) or false
    end
    local pName, side = targetStr:match("^(.+):([A-Za-z]+)$")
    if pName and side and SIDE_SET[side:lower()] and peripheral.isPresent(pName) then
        return pcall(peripheral.call, pName, "setOutput", side:lower(), sig)
    end
    return false
end

updateRedstoneLines = function()
    local rules = CONFIG.REDSTONE_RULES or {}
    local prev = state.rsStates or {}
    local nextStates = {}
    for i, r in ipairs(rules) do
        local oldSt = prev[i] or {}
        local mode = oldSt.mode or "auto"
        local count = state.itemMap[r.item] or 0
        local minQ = math.max(1, tonumber(r.min) or 64)
        local stopQ = math.max(minQ, tonumber(r.stopAt) or minQ)
        local active = (oldSt.active == true)
        if mode == "force_on" then active = true
        elseif mode == "force_off" then active = false
        else
            if count < minQ then active = true
            elseif count >= stopQ then active = false end
        end
        local signal = (r.invert == true) and (not active) or active
        local tgt = r.target or (r.relay and r.side and (r.relay .. ":" .. r.side)) or r.side or ""
        local ok = applyRedstoneOutput(tgt, signal)
        nextStates[i] = {
            name   = CONFIG.ENABLE_CN_UI and (r.name or itemDisplayName(r.item)) or (r.en or r.name or itemDisplayName(r.item)),
            item   = r.item,
            count  = count,
            min    = minQ,
            stopAt = stopQ,
            mode   = mode,
            active = active,
            ok     = ok,
            target = tgt,
        }
    end
    state.rsStates = nextStates
end

local function cycleRedstoneRuleMode(idx)
    local st = state.rsStates and state.rsStates[idx]
    if not st then return end
    local nxt = (st.mode == "auto") and "force_on" or ((st.mode == "force_on") and "force_off" or "auto")
    st.mode = nxt
    updateRedstoneLines()
    local lbl = (nxt == "auto") and tr("AUTO", "自动") or ((nxt == "force_on") and tr("FORCE ON", "强开") or tr("FORCE OFF", "强关"))
    setToast(st.name .. " -> " .. lbl, 2.2, "ok")
end

local function refreshExpressStock()
    local tkW, tkName = findStockTicker()
    stockTicker.name = tkName
    stockTicker.wrap = tkW
    if not tkW then
        state.expStock = {}
        return false
    end
    local ok, raw = pcall(tkW.stock, true)
    if not ok or type(raw) ~= "table" then ok, raw = pcall(tkW.stock) end
    if not ok or type(raw) ~= "table" then return false end
    local out = {}
    for _, it in ipairs(raw) do
        if type(it) == "table" and type(it.name) == "string" and (tonumber(it.count) or 0) > 0 then
            table.insert(out, {
                id    = it.name,
                name  = itemDisplayName(it.name),
                count = math.floor(tonumber(it.count) or 0),
                nbt   = it.nbt,
            })
        end
    end
    table.sort(out, function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        return a.name:lower() < b.name:lower()
    end)
    state.expStock = out
    if state.expSelIdx > #out then state.expSelIdx = math.max(1, #out) end
    return true
end

local function currentExpressAddr()
    local addrs = (type(CONFIG.EXPRESS_ADDRESSES) == "table" and #CONFIG.EXPRESS_ADDRESSES > 0)
        and CONFIG.EXPRESS_ADDRESSES or { "工地" }
    if state.expAddrIdx > #addrs then state.expAddrIdx = 1 end
    return addrs[state.expAddrIdx] or addrs[1]
end

local function sendExpressOrder(item, qty, addr)
    if not item or not item.id then
        setToast(tr("Select an item first", "请先选择要速递的物品"), 2.4, "warn")
        return false
    end
    local tkW, tkName = findStockTicker()
    stockTicker.name, stockTicker.wrap = tkName, tkW
    if not tkW or not tkW.requestFiltered then
        setToast(tr("No Stock Ticker found", "未检测到仓储发报机 (Create_StockTicker)"), 3.0, "err")
        return false
    end
    addr = addr or currentExpressAddr()
    qty = math.max(1, math.floor(tonumber(qty) or 1))
    local flt = { name = item.id, _requestCount = qty }
    if type(item.nbt) == "string" and item.nbt ~= "" then flt.nbt = item.nbt end
    local ok, sent = pcall(tkW.requestFiltered, addr, flt)
    local actual = ok and (tonumber(sent) or 0) or 0
    if actual > 0 then
        notifyHostStockDirty(false)
        setToast(string.format("%s %s x%d -> %s", tr("Sent", "✓ 已速递"), item.name or itemDisplayName(item.id), actual, addr), 3.0, "ok")
        refreshExpressStock()
        return true
    end
    setToast(tr("Out of stock / Packager busy", "库存不足或打包机未就绪"), 2.8, "warn")
    return false
end

local function sendExpressCart(addr)
    if #(state.expCart or {}) == 0 then
        setToast(tr("Express cart is empty", "打包车为空"), 2.0, "warn")
        return false
    end
    local tkW, tkName = findStockTicker()
    stockTicker.name, stockTicker.wrap = tkName, tkW
    if not tkW or not tkW.requestFiltered then
        setToast(tr("No Stock Ticker found", "未检测到仓储发报机"), 2.8, "err")
        return false
    end
    addr = addr or currentExpressAddr()
    local filters = {}
    for _, c in ipairs(state.expCart) do
        local flt = { name = c.id, _requestCount = math.max(1, math.floor(tonumber(c.qty) or 1)) }
        if type(c.nbt) == "string" and c.nbt ~= "" then flt.nbt = c.nbt end
        table.insert(filters, flt)
    end
    local ok, sent = pcall(tkW.requestFiltered, addr, unpackFn(filters))
    local actual = ok and (tonumber(sent) or 0) or 0
    if actual > 0 then
        state.expCart = {}
        notifyHostStockDirty(false)
        setToast(string.format("%s x%d -> %s", tr("Batch sent", "✓ 合箱速递"), actual, addr), 3.0, "ok")
        refreshExpressStock()
        return true
    end
    setToast(tr("Out of stock / Packager busy", "库存不足或打包机未就绪"), 2.8, "warn")
    return false
end

local function expressKit(kit)
    if not kit or type(kit.items) ~= "table" or #kit.items == 0 then return false end
    local tkW, tkName = findStockTicker()
    stockTicker.name, stockTicker.wrap = tkName, tkW
    if not tkW or not tkW.requestFiltered then
        setToast(tr("No Stock Ticker found", "未检测到仓储发报机"), 2.8, "err")
        return false
    end
    local addr = currentExpressAddr()
    local filters = {}
    for _, it in ipairs(kit.items) do
        table.insert(filters, { name = it.id, _requestCount = math.max(1, math.floor(tonumber(it.count) or 1)) })
    end
    local ok, sent = pcall(tkW.requestFiltered, addr, unpackFn(filters))
    local actual = ok and (tonumber(sent) or 0) or 0
    if actual > 0 then
        notifyHostStockDirty(false)
        setToast(string.format("%s %s (x%d -> %s)", tr("Kit sent:", "✓ 套装速递:"), kit.name, actual, addr), 3.0, "ok")
        refreshExpressStock()
        return true
    end
    setToast(tr("Kit out of stock / Packager busy", "套装缺货或打包机未就绪"), 2.8, "warn")
    return false
end

-- ============================================================
-- [5. Double-Buffered Material You Renderer]
-- ============================================================
local buffers = {}

local function applyPaletteTo(tgt)
    if not tgt or not tgt.setPaletteColor then return end
    local pal = THEMES[state.themeIdx].pal
    for col, hex in pairs(pal) do
        pcall(tgt.setPaletteColor, col, hex)
    end
end

local function applyPalettes()
    applyPaletteTo(term)
    if term.native then applyPaletteTo(term.native()) end
    if monitor then applyPaletteTo(monitor) end
    for _, b in pairs(buffers) do
        if b and b.win then applyPaletteTo(b.win) end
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

local function drawCardHeader(win, x, y, w, title, rightTxt, rightFg, accentCol)
    fillRect(win, x, y, w, 1, colors.lightGray)
    win.setCursorPos(x, y)
    win.setBackgroundColor(colors.lightGray)
    win.setTextColor(accentCol or colors.lime)
    win.write("\149")
    drawText(win, x + 1, y, title, colors.white, colors.lightGray, w - 2)
    if rightTxt and #rightTxt > 0 then
        local rw = utf8Width(rightTxt)
        local tw = utf8Width(title)
        if rw < w - tw - 2 then
            drawText(win, x + w - rw - 1, y, rightTxt, rightFg or colors.brown, colors.lightGray)
        end
    end
end

local function getFilteredItems()
    local q = (state.search or ""):lower()
    local mFilter = state.modFilter or "all"
    local scFilter = state.subCat
    local out = {}
    if mFilter == "__recent__" then
        local byId = {}
        for _, it in ipairs(state.items) do byId[it.id] = it end
        for _, id in ipairs(state.recent or {}) do
            local it = byId[id]
            if it then
                local okQ = (q == "") or it.name:lower():find(q, 1, true) or it.id:lower():find(q, 1, true)
                if okQ then table.insert(out, it) end
            end
        end
    else
        for _, it in ipairs(state.items) do
            local okMod = (mFilter == "all")
                or (mFilter == "__fav__" and state.favs[it.id])
                or (it.mod == mFilter)
            local okSub = true
            if q == "" and (not state.topHogs) and scFilter and scFilter ~= "FOLDERS" and scFilter ~= "__ALL__" then
                okSub = (getItemSubCat(it.id) == scFilter)
            end
            if okMod and okSub then
                if q == "" or it.name:lower():find(q, 1, true) or it.id:lower():find(q, 1, true) then
                    table.insert(out, it)
                end
            end
        end
    end
    if state.topHogs then
        table.sort(out, function(a, b)
            local sa, sb = a.slots or 1, b.slots or 1
            if sa == sb then
                if a.count == b.count then return a.name:lower() < b.name:lower() end
                return a.count > b.count
            end
            return sa > sb
        end)
        local top = {}
        for i = 1, math.min(10, #out) do top[i] = out[i] end
        return top
    end
    return out
end

local function getVaultSubFolders()
    local mFilter = state.modFilter or "all"
    local counts, total = {}, 0
    for _, it in ipairs(state.items or {}) do
        local okMod = (mFilter == "all")
            or (mFilter == "__fav__" and state.favs[it.id])
            or (it.mod == mFilter)
        if okMod then
            local sc = getItemSubCat(it.id)
            counts[sc] = (counts[sc] or 0) + 1
            total = total + 1
        end
    end
    local order = { "tech", "mat", "tools", "decor", "build", "food", "misc" }
    local folders = {}
    if total > 0 then table.insert(folders, { id = "__ALL__", count = total }) end
    for _, sc in ipairs(order) do
        if (counts[sc] or 0) > 0 then table.insert(folders, { id = sc, count = counts[sc] }) end
    end
    return folders
end

local function renderScreen(win, btns)
    local w, h = win.getSize()
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    local isStr = (state.tab == "storage")
    local isFld = (state.tab == "fluids")
    local isCap = (state.tab == "capacity")
    local isKit = (state.tab == "kits")
    local isExp = (state.tab == "express")

    local totPct = (state.totalSlots > 0) and math.min(100, math.floor((state.usedSlots / state.totalSlots) * 100 + 0.5)) or 0
    local kin = state.kinetic or {}
    local kinWarn = kin.hasAny and (kin.over or (kin.pct or 0) >= 85)
    local allAlerts, lowAlerts = getAlertLists()
    local lowWarn = (#lowAlerts > 0)
    local capWarn = (totPct >= 85) or kinWarn or lowWarn

    -- 1. Material You 极简悬浮单行顶栏（与 1 号主机完全统一）
    fillRect(win, 1, 1, w, 1, colors.black)
    local hasExpTab = (stockTicker.wrap ~= nil) or isExp
    local tabCnt = hasExpTab and 5 or 4
    local refLbl = tr("Scan", "刷新")
    local refW = math.max(5, utf8Width(refLbl) + 2)
    local thName = CONFIG.ENABLE_CN_UI and THEMES[state.themeIdx].cn or THEMES[state.themeIdx].name
    local thW = (w >= 58) and math.max(6, utf8Width(thName) + 2) or 0
    local rightUsed = refW + (thW > 0 and (thW + 1) or 0) + 2
    local availTabW = math.max(20, w - rightUsed - 2)
    local tw = math.min(9, math.max(5, math.floor((availTabW - (tabCnt - 1)) / tabCnt)))

    drawButton(win, btns, "tab_storage", 2, 1, tw, (tw >= 9) and tr("STORAGE", "全仓检索") or tr("ITEM", "全仓"),
        isStr and colors.lime or colors.gray, isStr and colors.black or colors.brown)
    drawButton(win, btns, "tab_fluids", 2 + tw + 1, 1, tw, (tw >= 9) and tr("FLUIDS", "流体监控") or tr("FLD", "流体"),
        isFld and colors.cyan or colors.gray, isFld and colors.black or colors.brown)
    local capLbl = (tw >= 9) and (capWarn and tr("CAP!", "容量理仓!") or tr("CAPACITY", "容量理仓"))
        or (capWarn and tr("CAP!", "容量!") or tr("CAP", "容量"))
    local capBg = isCap and (capWarn and colors.red or colors.orange) or (capWarn and colors.red or colors.gray)
    local capFg = (capBg == colors.red) and colors.white or (isCap and colors.black or colors.brown)
    drawButton(win, btns, "tab_capacity", 2 + (tw + 1) * 2, 1, tw, capLbl, capBg, capFg)
    drawButton(win, btns, "tab_kits", 2 + (tw + 1) * 3, 1, tw, (tw >= 9) and tr("LOADOUT", "施工套装") or tr("KITS", "套装"),
        isKit and colors.purple or colors.gray, isKit and colors.white or colors.brown)
    if hasExpTab then
        drawButton(win, btns, "tab_express", 2 + (tw + 1) * 4, 1, tw, (tw >= 9) and tr("EXPRESS", "速递发件") or tr("EXP", "速递"),
            isExp and colors.yellow or colors.gray, isExp and colors.black or colors.brown)
    end
    drawButton(win, btns, "rescan", w - refW, 1, refW, refLbl, colors.lightGray, colors.white)
    if thW > 0 then
        drawButton(win, btns, "theme", w - refW - thW - 1, 1, thW, thName, colors.blue, colors.yellow)
    end

    if isStr then
        -- Row 2: 搜索条 + 清除 + 排序（与主机 1:1 对齐）
        local sortLbl = (state.sortMode == "count") and tr("Qty v", "数量↓")
            or ((state.sortMode == "slots") and tr("Slot v", "占格↓") or tr("Name", "名称"))
        local clrW = (state.search ~= "") and 4 or 0
        local searchW = math.max(12, w - 11 - clrW)
        local sbBg = state.searching and colors.blue or colors.gray
        local sbTxt = (state.search == "")
            and (state.searching and tr("Type keyword..._", "输入中/英文..._") or (ico("/ ", "⌕ ") .. tr("Search (/)", "点此或按 / 搜索")))
            or (state.search .. (state.searching and "_" or ""))
        drawButton(win, btns, "search", 2, 2, searchW, sbTxt, sbBg,
            state.search == "" and (state.searching and colors.yellow or colors.brown) or colors.white)
        if clrW > 0 then
            drawButton(win, btns, "clear_search", 2 + searchW + 1, 2, 3, "X", colors.red, colors.white)
        end
        drawButton(win, btns, "sort", w - 8, 2, 8, sortLbl, colors.lightGray, colors.yellow)

        -- Row 3: 模组胶囊栏 + 右侧固定「分类」「大户」开关
        local hogLbl = state.topHogs and tr("Top10*", "大户*") or tr("Top10", "大户")
        local hogW = utf8Width(hogLbl) + 2
        local catOn = (state.subCat ~= nil)
        local catLbl = catOn and tr("Dirs*", "分类*") or tr("Dirs", "分类")
        local catW = utf8Width(catLbl) + 2
        drawButton(win, btns, "v_top_hogs", w - hogW, 3, hogW, hogLbl,
            state.topHogs and colors.orange or colors.gray,
            state.topHogs and colors.black or colors.pink)
        drawButton(win, btns, "v_cat_toggle", w - hogW - catW - 1, 3, catW, catLbl,
            catOn and colors.lime or colors.gray,
            catOn and colors.black or colors.white)

        local realMods, actRealIdx = {}, 0
        for _, m in ipairs(state.mods or {}) do
            if m ~= "__fav__" and m ~= "__recent__" and m ~= "all" then
                table.insert(realMods, m)
                if m == state.modFilter then actRealIdx = #realMods end
            end
        end
        local mx = 2
        local maxMx = w - hogW - catW - 3
        for _, qid in ipairs({ "__fav__", "__recent__", "all" }) do
            local ml = modDisplayName(qid)
            local mw = utf8Width(ml) + 2
            if mx + mw + 9 <= maxMx then
                local act = (state.modFilter == qid) and (not state.modPicker)
                local bg = (not act) and colors.gray or (qid == "__fav__" and colors.yellow or (qid == "__recent__" and colors.purple or colors.cyan))
                local fg = (not act) and (qid == "__fav__" and colors.yellow or colors.white) or (qid == "__recent__" and colors.white or colors.black)
                drawButton(win, btns, "mod_" .. qid, mx, 3, mw, ml, bg, fg)
                mx = mx + mw + 1
            end
        end
        local remW = maxMx - mx + 1
        if remW >= 8 then
            local pBg, pFg, pTxt
            if state.modPicker then
                pBg, pFg, pTxt = colors.orange, colors.black, (remW >= 12) and tr("^ Close Mods", "▲ 收起模组") or tr("^ Close", "▲收起")
            elseif actRealIdx > 0 then
                pBg, pFg, pTxt = colors.cyan, colors.black, string.format("%s%s (%d/%d)", ico("v ", "▾ "), modDisplayName(state.modFilter), actRealIdx, #realMods)
            else
                pBg, pFg, pTxt = colors.blue, colors.white, string.format("%s%s(%d)", ico("v ", "▾ "), tr("Mods", "选模组"), #realMods)
            end
            drawButton(win, btns, "mod_picker_toggle", mx, 3, remW, pTxt, pBg, pFg)
        end

        local filtered = getFilteredItems()
        local selItem = nil
        for _, it in ipairs(filtered) do
            if it.id == state.selId then selItem = it break end
        end
        if not selItem and #filtered > 0 then
            selItem = filtered[1]
            state.selId = selItem.id
        end

        local topY = 4
        local bodyH = math.max(6, h - 5)
        if w >= 48 then
            local leftX = 2
            local leftW = math.floor((w - 3) * 0.56)
            local rightX = leftX + leftW + 1
            local rightW = w - rightX

            fillRect(win, leftX, topY, leftW, bodyH, colors.gray)
            drawCardHeader(win, leftX, topY, leftW, tr(" VAULT ITEMS", " 仓储物品"),
                string.format("%d/%d", state.usedSlots, state.totalSlots), colors.brown, colors.lime)

            local hasQ = (state.search ~= "")
            local showFolders = (not hasQ) and (not state.topHogs) and (state.subCat == "FOLDERS")
            local listTop = topY + 1
            local listRows = math.max(3, bodyH - 2)
            if (not showFolders) and (not hasQ) and (not state.topHogs) and state.subCat and state.subCat ~= "FOLDERS" then
                local backLbl = tr(" < Dirs ", " < 返回分类 ")
                local backW = utf8Width(backLbl)
                drawButton(win, btns, "v_sub_back", leftX + 1, listTop, backW, backLbl, colors.blue, colors.white)
                local mTxt = (state.modFilter == "all") and tr("All", "全仓") or modDisplayName(state.modFilter)
                drawText(win, leftX + 2 + backW, listTop, mTxt .. " > " .. getSubCatLabel(state.subCat), colors.cyan, colors.gray, leftW - backW - 3)
                listTop = listTop + 1
                listRows = math.max(2, listRows - 1)
            end

            local totalPages = 1
            if state.modPicker then
                fillRect(win, leftX, listTop, leftW, 1, colors.gray)
                drawText(win, leftX + 2, listTop, tr("Select Vault Mod", "点击选择仓库模组"), colors.yellow, colors.gray, leftW - 10)
                local clsLbl = tr("Close", "关闭")
                local clsW = utf8Width(clsLbl) + 2
                drawButton(win, btns, "mod_picker_toggle", leftX + leftW - clsW - 1, listTop, clsW, clsLbl, colors.red, colors.white)
                local mCnt = {}
                for _, it in ipairs(state.items or {}) do
                    local mm = it.mod or "minecraft"
                    mCnt[mm] = (mCnt[mm] or 0) + 1
                end
                local q = (state.search or ""):lower()
                local showMods = {}
                for _, mid in ipairs(realMods) do
                    local lbl = modDisplayName(mid)
                    if q == "" or mid:lower():find(q, 1, true) or lbl:lower():find(q, 1, true) then
                        table.insert(showMods, { id = mid, lbl = lbl, cnt = mCnt[mid] or 0 })
                    end
                end
                table.sort(showMods, function(a, b)
                    if a.id == "create" then return true end
                    if b.id == "create" then return false end
                    if a.id == "minecraft" then return true end
                    if b.id == "minecraft" then return false end
                    if a.cnt ~= b.cnt then return a.cnt > b.cnt end
                    return a.id < b.id
                end)
                local gRows = math.max(2, listRows - 1)
                local cols = (leftW >= 28) and 2 or 1
                local perPage = math.max(1, gRows * cols)
                totalPages = math.max(1, math.ceil(math.max(1, #showMods) / perPage))
                if state.page > totalPages then state.page = totalPages end
                local sIdx = (state.page - 1) * perPage + 1
                local eIdx = math.min(#showMods, sIdx + perPage - 1)
                local gridW = leftW - 2
                local colW = (cols == 2) and math.floor((gridW - 1) / 2) or gridW
                for idx = sIdx, eIdx do
                    local rel = idx - sIdx
                    local r, c = math.floor(rel / cols), rel % cols
                    local it = showMods[idx]
                    local cx = leftX + 1 + c * (colW + 1)
                    local cy = listTop + 1 + r
                    local cw = (c == cols - 1) and (leftX + leftW - 1 - cx) or colW
                    local act = (it.id == state.modFilter)
                    local bg = act and colors.cyan or colors.lightGray
                    local fg = act and colors.black or colors.white
                    local cStr = string.format("(%d)", it.cnt)
                    fillRect(win, cx, cy, cw, 1, bg)
                    if act then drawText(win, cx, cy, "\149", colors.orange, bg) end
                    drawText(win, cx + 1, cy, it.lbl, fg, bg, math.max(2, cw - #cStr - 2))
                    if cw > #cStr + 3 then
                        drawText(win, cx + cw - #cStr, cy, cStr, act and colors.black or colors.cyan, bg)
                    end
                    table.insert(btns, { id = "mod_" .. it.id, x1 = cx, y1 = cy, x2 = cx + cw - 1, y2 = cy })
                end
            elseif showFolders then
                local folders = getVaultSubFolders()
                totalPages = math.max(1, math.ceil(math.max(1, #folders) / listRows))
                if state.page > totalPages then state.page = totalPages end
                local fStart = (state.page - 1) * listRows + 1
                local fEnd = math.min(#folders, fStart + listRows - 1)
                if #folders == 0 then
                    drawText(win, leftX + 2, listTop + 1, tr("Vault is empty", "仓库暂无物品"), colors.brown, colors.gray, leftW - 4)
                else
                    for fpos = fStart, fEnd do
                        local fd = folders[fpos]
                        local rowY = listTop + (fpos - fStart)
                        local isAllDir = (fd.id == "__ALL__")
                        local rowBg = isAllDir and colors.lightGray or colors.gray
                        fillRect(win, leftX, rowY, leftW, 1, rowBg)
                        drawText(win, leftX + 1, rowY, isAllDir and ico("*", "◆") or ico(">", "▸"),
                            isAllDir and colors.lime or colors.yellow, rowBg)
                        local cStr = string.format("(%d)", fd.count)
                        drawText(win, leftX + 3, rowY, getSubCatLabel(fd.id),
                            isAllDir and colors.lime or colors.white, rowBg, leftW - #cStr - 5)
                        drawText(win, leftX + leftW - #cStr - 1, rowY, cStr, colors.cyan, rowBg)
                        table.insert(btns, { id = "v_sub_" .. fd.id, x1 = leftX, y1 = rowY, x2 = leftX + leftW - 1, y2 = rowY })
                    end
                end
            elseif #filtered == 0 then
                local emptyMsg = tr("No matching items", "未找到匹配物品")
                if state.modFilter == "__fav__" and not hasQ then
                    emptyMsg = tr("No pinned items (click * on right)", "暂无常用物品，选定物品后点右侧 ★")
                elseif state.modFilter == "__recent__" and not hasQ then
                    emptyMsg = tr("No recent pickups yet", "暂无取货记录，取货后自动记在这里")
                end
                drawText(win, leftX + 2, listTop + 1, emptyMsg, colors.brown, colors.gray, leftW - 4)
            else
                local effAlerts = getEffectiveAlerts()
                totalPages = math.max(1, math.ceil(math.max(1, #filtered) / listRows))
                if state.page > totalPages then state.page = totalPages end
                local sIdx = (state.page - 1) * listRows + 1
                local eIdx = math.min(#filtered, sIdx + listRows - 1)
                local showSlots = state.topHogs or (state.sortMode == "slots")
                for i = sIdx, eIdx do
                    local it = filtered[i]
                    local rowY = listTop + (i - sIdx)
                    local isSel = (it.id == state.selId)
                    local isLow = effAlerts[it.id] and (it.count < effAlerts[it.id])
                    local rowBg = isSel and colors.blue or colors.gray
                    fillRect(win, leftX, rowY, leftW, 1, rowBg)
                    if isSel then drawText(win, leftX, rowY, ico("|", "▎"), colors.lime, rowBg) end
                    local cntStr = showSlots
                        and string.format("%d%s x%s", it.slots or 1, tr("s", "格"), formatQty(it.count))
                        or ("x" .. formatQty(it.count))
                    local cntW = utf8Width(cntStr)
                    local nameX = leftX + 2
                    if isLow then
                        drawText(win, nameX, rowY, "!", colors.red, rowBg)
                        nameX = nameX + 2
                    elseif state.favs[it.id] then
                        drawText(win, nameX, rowY, ico("*", "★"), colors.yellow, rowBg)
                        nameX = nameX + (CONFIG.ENABLE_CN_UI and 2 or 1)
                    end
                    drawText(win, nameX, rowY, it.name, isSel and colors.yellow or (isLow and colors.orange or colors.white), rowBg, (leftX + leftW - cntW - 2) - nameX)
                    local cntCol = isLow and colors.red or ((showSlots and (it.slots or 1) >= 5) and colors.orange or colors.cyan)
                    drawText(win, leftX + leftW - cntW - 1, rowY, cntStr, cntCol, rowBg)
                    table.insert(btns, { id = "sel_" .. i, x1 = leftX, y1 = rowY, x2 = leftX + leftW - 1, y2 = rowY })
                end
            end

            -- 底部翻页条（与主机完全一致）
            local navY = topY + bodyH - 1
            fillRect(win, leftX, navY, leftW, 1, colors.lightGray)
            local dispP = math.max(1, math.min(totalPages, state.page))
            drawButton(win, btns, "prev", leftX, navY, 4, ico("<", "◀"), dispP > 1 and colors.blue or colors.gray, colors.white)
            local pStr = string.format("%d/%d", dispP, totalPages)
            drawText(win, leftX + math.floor((leftW - #pStr) / 2), navY, pStr, colors.white, colors.lightGray)
            drawButton(win, btns, "next", leftX + leftW - 4, navY, 4, ico(">", "▶"), dispP < totalPages and colors.blue or colors.gray, colors.white)

            -- 右侧卡片：一键取货 / 发主机加购 / 速递
            fillRect(win, rightX, topY, rightW, bodyH, colors.gray)
            drawCardHeader(win, rightX, topY, rightW, tr(" PICKUP & CART", " 取货 / 补产"),
                ico("*", "◆"), colors.orange, colors.cyan)
            if selItem then
                drawText(win, rightX + 1, topY + 2, selItem.name, colors.yellow, colors.gray, rightW - 2)
                drawText(win, rightX + 1, topY + 3, selItem.id, colors.brown, colors.gray, rightW - 2)
                local effA = getEffectiveAlerts()
                local curMin = effA[selItem.id]
                local invTxt = tr("In Vault: ", "总库存: ") .. tostring(selItem.count)
                if curMin then invTxt = invTxt .. " <" .. tostring(curMin) end
                local isPin = (state.favs[selItem.id] == true)
                drawText(win, rightX + 1, topY + 4, invTxt, (curMin and selItem.count < curMin) and colors.orange or colors.cyan, colors.gray, rightW - 12)
                drawButton(win, btns, "toggle_fav", rightX + rightW - 10, topY + 4, 4, isPin and ico("*", "★") or ico("+", "☆"),
                    isPin and colors.yellow or colors.lightGray, isPin and colors.black or colors.brown)
                drawButton(win, btns, "toggle_alert", rightX + rightW - 5, topY + 4, 4, curMin and tr("Alrt", "警*") or tr("Alrt", "警"),
                    curMin and ((selItem.count < curMin) and colors.red or colors.orange) or colors.lightGray,
                    curMin and ((selItem.count < curMin) and colors.white or colors.black) or colors.brown)

                local qY = math.max(topY + 6, topY + bodyH - 7)
                if stockTicker.wrap and qY >= topY + 8 then
                    local expY = qY - 2
                    local curAddr = currentExpressAddr()
                    local bxE, innerE = rightX + 1, rightW - 2
                    local sendW = math.min(10, math.max(6, math.floor(innerE * 0.34)))
                    local addrBarW = innerE - sendW - 1
                    if addrBarW >= 10 then
                        local midW = math.max(4, addrBarW - 6)
                        drawButton(win, btns, "exp_addr_prev", bxE, expY, 3, ico("<", "◀"), colors.lightGray, colors.white)
                        drawButton(win, btns, "exp_addr_next", bxE + 3, expY, midW, tr("To:", "发往:") .. curAddr, colors.blue, colors.cyan)
                        drawButton(win, btns, "exp_addr_next", bxE + 3 + midW, expY, 3, ico(">", "▶"), colors.lightGray, colors.white)
                        drawButton(win, btns, "vault_express", bxE + addrBarW + 1, expY, sendW, tr("Mail", "速递"), colors.yellow, colors.black)
                    else
                        drawButton(win, btns, "vault_express", bxE, expY, innerE, tr("Send -> ", "速递:") .. curAddr, colors.yellow, colors.black)
                    end
                end

                drawText(win, rightX + 1, qY, tr("Take Qty: ", "取货数量: ") .. tostring(state.qty), colors.white, colors.gray, rightW - 2)
                local innerW, bx = rightW - 2, rightX + 1
                local bw = math.max(3, math.floor((innerW - 3) / 4))
                drawButton(win, btns, "q_m16", bx,              qY + 1, bw, "-16", colors.lightGray, colors.pink)
                drawButton(win, btns, "q_m1",  bx + bw + 1,     qY + 1, bw, "-1",  colors.lightGray, colors.orange)
                drawButton(win, btns, "q_p1",  bx + (bw + 1)*2, qY + 1, bw, "+1",  colors.lightGray, colors.lime)
                drawButton(win, btns, "q_p16", bx + (bw + 1)*3, qY + 1, math.max(3, innerW - (bw + 1)*3), "+16", colors.lightGray, colors.yellow)

                local slY = qY + 2
                local q2Y = math.min(qY + 3, topY + bodyH - 3)
                if slY < q2Y and innerW >= 6 then
                    local maxQ = math.max(64, math.min(256, selItem.count or 256))
                    local ratio = math.max(0, math.min(1, (state.qty or 1) / maxQ))
                    local fillW = math.floor(ratio * innerW + 0.5)
                    fillRect(win, bx, slY, innerW, 1, colors.lightGray)
                    if fillW > 0 then fillRect(win, bx, slY, math.min(innerW, fillW), 1, colors.cyan) end
                    local knobX = bx + math.max(0, math.min(innerW - 1, math.floor(ratio * (innerW - 1) + 0.5)))
                    drawText(win, knobX, slY, " ", colors.black, colors.white)
                    table.insert(btns, { id = "qty_slider", x1 = bx, y1 = slY, x2 = bx + innerW - 1, y2 = slY, maxQ = maxQ })
                end
                local bw2 = math.max(4, math.floor((innerW - 2) / 3))
                if q2Y > qY + 1 then
                    drawButton(win, btns, "q_1",   bx,               q2Y, bw2, "1",  colors.lightGray, colors.white)
                    drawButton(win, btns, "q_64",  bx + bw2 + 1,     q2Y, bw2, "64", colors.lightGray, colors.white)
                    drawButton(win, btns, "q_all", bx + (bw2 + 1)*2, q2Y, math.max(4, innerW - (bw2 + 1)*2), tr("All", "全部"), colors.blue, colors.yellow)
                end

                local halfW = math.floor((innerW - 1) / 2)
                local canTake = (ioChest.wrap ~= nil)
                drawButton(win, btns, "pickup", bx, topY + bodyH - 2, halfW,
                    canTake and (ico(">", "▶") .. tr(" TAKE", " 取货")) or tr("NO BOX", "无取货箱"),
                    canTake and colors.lime or colors.red, canTake and colors.black or colors.white)
                drawButton(win, btns, "deposit", bx + halfW + 1, topY + bodyH - 2, innerW - halfW - 1,
                    ico("<", "◀") .. tr(" PUT", " 存回"), colors.lightGray, colors.cyan)
                drawButton(win, btns, "cart_host", bx, topY + bodyH - 1, innerW,
                    ico("*", "◆") .. " " .. tr("ADD TO HOST CART", "发给主机加入购物车"), colors.purple, colors.white)
            else
                drawText(win, rightX + 2, topY + 2, tr("No items in vault", "仓库暂无物品"), colors.brown, colors.gray, rightW - 4)
            end
        else
            -- 窄屏布局（电脑自带终端）
            local listRows = math.max(3, bodyH - 3)
            local totalPages = math.max(1, math.ceil(math.max(1, #filtered) / listRows))
            if state.page > totalPages then state.page = totalPages end
            fillRect(win, 1, topY, w, listRows, colors.gray)
            local sIdx = (state.page - 1) * listRows + 1
            local eIdx = math.min(#filtered, sIdx + listRows - 1)
            for i = sIdx, eIdx do
                local it = filtered[i]
                local rowY = topY + (i - sIdx)
                local isSel = (it.id == state.selId)
                local rowBg = isSel and colors.blue or colors.gray
                fillRect(win, 1, rowY, w, 1, rowBg)
                local cntStr = "x" .. formatQty(it.count)
                drawText(win, 2, rowY, it.name, isSel and colors.yellow or colors.white, rowBg, w - #cntStr - 3)
                drawText(win, w - #cntStr, rowY, cntStr, colors.cyan, rowBg)
                table.insert(btns, { id = "sel_" .. i, x1 = 1, y1 = rowY, x2 = w, y2 = rowY })
            end
            local t1 = math.floor((w - 2) / 3)
            local t2 = math.floor((w - 2) / 3)
            local t3 = w - t1 - t2 - 2
            drawButton(win, btns, "pickup",    1,           h - 2, t1, tr("TAKE x", "取货x") .. state.qty, colors.lime, colors.black)
            drawButton(win, btns, "deposit",   t1 + 2,      h - 2, t2, tr("PUT", "存回"), colors.lightGray, colors.cyan)
            drawButton(win, btns, "cart_host", t1 + t2 + 3, h - 2, t3, tr("+CART", "+加购"), colors.purple, colors.white)
        end

    elseif isFld then
        -- 流体监控：1:1 复刻主机垂直液位玻璃管视图
        local padX, topY, cardW, cardH = 2, 3, w - 2, h - 4
        fillRect(win, padX, topY, cardW, cardH, colors.gray)
        drawCardHeader(win, padX, topY, cardW, tr(" FLUID TANK TELEMETRY", " 流体罐区实时液位"),
            string.format("%s:%d", tr("Tanks", "储罐"), #TANKS), colors.cyan, colors.cyan)

        if #state.fluids == 0 then
            drawText(win, padX + 2, topY + 2, tr("No fluid detected.", "当前未检测到含液体的储罐"), colors.brown, colors.gray, cardW - 4)
        else
            local colW = (cardW >= 46) and 9 or 7
            local perPage = math.max(1, math.floor((cardW - 2) / (colW + 1)))
            local totalPages = math.max(1, math.ceil(#state.fluids / perPage))
            if state.fluidPage > totalPages then state.fluidPage = totalPages end
            local sIdx = (state.fluidPage - 1) * perPage + 1
            local eIdx = math.min(#state.fluids, sIdx + perPage - 1)
            local shown = eIdx - sIdx + 1
            local totalGridW = shown * colW + (shown - 1)
            local startX = padX + math.floor(math.max(1, (cardW - totalGridW) / 2))
            local barTop = topY + 3
            local barH = math.max(3, cardH - 7)

            for idx = sIdx, eIdx do
                local f = state.fluids[idx]
                local cx = startX + (idx - sIdx) * (colW + 1)
                local isLow = (f.pct or 0) <= 15
                local fCol = isLow and colors.red or getFluidColor(f.id)

                local pctTxt = isLow and ("!" .. f.pct .. "%") or (f.pct .. "%")
                drawText(win, cx + math.floor(math.max(0, colW - #pctTxt) / 2), topY + 2, pctTxt,
                    isLow and colors.pink or colors.white, colors.gray)

                local tubeW = math.max(3, colW - 2)
                local tx = cx + math.floor((colW - tubeW) / 2)
                fillRect(win, tx, barTop, tubeW, barH, colors.black)
                local fillH = math.floor((f.pct / 100) * barH + 0.4)
                if f.amount > 0 and fillH == 0 then fillH = 1 end
                if fillH > 0 then fillRect(win, tx, barTop + barH - fillH, tubeW, fillH, fCol) end

                local amtStr = formatMb(f.amount)
                drawText(win, cx + math.floor(math.max(0, colW - #amtStr) / 2), barTop + barH + 1, amtStr, colors.cyan, colors.gray)
                local nTxt = utf8Trunc(f.name, colW)
                drawText(win, cx + math.floor(math.max(0, colW - utf8Width(nTxt)) / 2), barTop + barH + 2, nTxt, colors.yellow, colors.gray)
            end

            if totalPages > 1 then
                local navY = topY + cardH - 1
                drawButton(win, btns, "f_prev", padX + 1, navY, 4, ico("<", "◀"), colors.blue, colors.white)
                local pStr = string.format("%d/%d", state.fluidPage, totalPages)
                drawText(win, padX + math.floor((cardW - #pStr) / 2), navY, pStr, colors.brown, colors.gray)
                drawButton(win, btns, "f_next", padX + cardW - 5, navY, 4, ico(">", "▶"), colors.blue, colors.white)
            end
        end

    elseif isCap then
        -- 容量理仓 / 动力遥测 / 低库警戒 / 产线红石（1:1 复刻主机仪表盘）
        local padX, topY, cardW, cardH = 2, 3, w - 2, h - 4
        fillRect(win, padX, topY, cardW, cardH, colors.gray)
        local capCol = (totPct >= 85) and colors.red or ((totPct >= 70) and colors.orange or colors.lime)
        drawCardHeader(win, padX, topY, cardW, tr(" STORAGE CAPACITY & DEFRAG", " 仓储容量监控 & 一键理仓"),
            string.format("%s%d%%", capWarn and "!" or "", totPct), capCol, capCol)

        local sumY = topY + 1
        local hasKin = (kin.hasAny == true)
        local rsList = state.rsStates or {}
        local rsActiveCnt = 0
        for _, st in ipairs(rsList) do if st.active then rsActiveCnt = rsActiveCnt + 1 end end
        local isKinView  = (state.capView == "kinetic")
        local isAlrtView = (state.capView == "alerts")
        local isRsView   = (state.capView == "redstone")

        local tgW = (cardW >= 44) and 10 or 7
        local nextLbl = isRsView and tr("Vaults", "看仓储")
            or (isAlrtView and (rsActiveCnt > 0 and tr("RS:" .. rsActiveCnt, "产线:" .. rsActiveCnt) or tr("RS Line", "产线红石"))
                or (isKinView and (lowWarn and tr("Low!", "缺矿!") or tr("Alerts", "低库警戒"))
                    or (kinWarn and tr("SU!", "应力!") or tr("Kinetic", "动力遥测"))))
        local nextBg = isRsView and colors.lime
            or (isAlrtView and (rsActiveCnt > 0 and colors.purple or colors.blue)
                or (isKinView and (lowWarn and colors.red or colors.orange)
                    or (kinWarn and colors.red or colors.cyan)))
        local nextFg = (nextBg == colors.red or nextBg == colors.purple or nextBg == colors.blue) and colors.white or colors.black

        local sumTxt = isRsView
            and string.format("%s: %d/%d %s", tr("Passive RS", "产线红石"), rsActiveCnt, #rsList, tr("ON", "条运行"))
            or (isAlrtView
                and string.format("%s: %d/%d %s", tr("Low Stock", "低库警戒"), #lowAlerts, #allAlerts, tr("alert", "项告急"))
                or (isKinView
                    and string.format("%s %s/%s SU (%s)", tr("Stress", "总应力"), formatSu(kin.stress), formatSu(kin.capacity),
                        kin.over and tr("OVER!", "过载!") or (tostring(kin.pct or 0) .. "%"))
                    or string.format("%s %d/%d  %s:%d", tr("Total", "总占用"), state.usedSlots, state.totalSlots, tr("Frag", "碎格"), state.fragSlots or 0)))
        drawText(win, padX + 1, sumY, sumTxt, (isAlrtView and lowWarn or (isKinView and kinWarn or capWarn)) and colors.pink or colors.white, colors.gray, cardW - tgW - 3)
        drawButton(win, btns, "cap_switch", padX + cardW - tgW - 1, sumY, tgW, nextLbl, nextBg, nextFg)

        local barX, barW = padX + 1, math.max(8, cardW - 2)
        fillRect(win, barX, sumY + 1, barW, 1, colors.black)
        if isRsView then
            local rPct = (#rsList > 0) and math.floor((rsActiveCnt / #rsList) * 100 + 0.5) or 0
            local rFill = math.floor((rPct / 100) * barW + 0.4)
            if rsActiveCnt > 0 and rFill == 0 then rFill = 1 end
            if rFill > 0 then fillRect(win, barX, sumY + 1, math.min(barW, rFill), 1, colors.lime) end
        elseif isAlrtView then
            local okCnt = math.max(0, #allAlerts - #lowAlerts)
            local aPct = (#allAlerts > 0) and math.floor((okCnt / #allAlerts) * 100 + 0.5) or 100
            local aCol = (#lowAlerts == 0) and colors.lime or ((aPct < 50) and colors.red or colors.orange)
            local aFill = math.floor((aPct / 100) * barW + 0.4)
            if aFill > 0 then fillRect(win, barX, sumY + 1, math.min(barW, aFill), 1, aCol) end
        elseif isKinView then
            local kPct = math.min(100, kin.pct or 0)
            local kCol = (kin.over or kPct >= 85) and colors.red or ((kPct >= 70) and colors.orange or colors.lime)
            local kFill = math.floor((kPct / 100) * barW + 0.4)
            if (kin.stress or 0) > 0 and kFill == 0 then kFill = 1 end
            if kFill > 0 then fillRect(win, barX, sumY + 1, math.min(barW, kFill), 1, kCol) end
        else
            local totFill = math.floor((totPct / 100) * barW + 0.4)
            if state.usedSlots > 0 and totFill == 0 then totFill = 1 end
            if totFill > 0 then fillRect(win, barX, sumY + 1, math.min(barW, totFill), 1, capCol) end
        end

        local listTop = sumY + 3
        if isKinView then
            local autoLine = string.format("%s%s:%d/%d  %s:%d  %s:%d",
                ico("* ", "◆ "), tr("Boiler", "锅炉补料"), #(CONFIG.BOILER_FUEL_CHESTS or {}), #(CONFIG.BOILER_FLUID_TANKS or {}),
                tr("Relay", "打包秒传"), state.pkgMoved or 0, tr("Intake", "自动入库"), state.intakeMoved or 0)
            drawText(win, padX + 1, sumY + 2, autoLine, colors.cyan, colors.gray, cardW - 2)
        elseif not isAlrtView and not isRsView and (hasKin or lowWarn or rsActiveCnt > 0) then
            local parts, sCol = {}, colors.cyan
            if hasKin then
                local rpmPart = (kin.mainRaw ~= nil) and (" " .. tostring(kin.mainRaw) .. "RPM") or ""
                table.insert(parts, string.format("SU:%s%s", kin.over and tr("OVER!", "过载!") or ((kin.pct or 0) .. "%"), rpmPart))
                if kinWarn then sCol = colors.pink end
            end
            if rsActiveCnt > 0 then table.insert(parts, string.format("%s:%d", tr("RS ON", "产线开"), rsActiveCnt)) end
            if lowWarn then
                table.insert(parts, string.format("!%s:%s(%d/%d)%s", tr("Low", "缺矿"), lowAlerts[1].name, lowAlerts[1].have, lowAlerts[1].min,
                    #lowAlerts > 1 and (" +" .. (#lowAlerts - 1)) or ""))
                if not kinWarn then sCol = colors.orange end
            end
            drawText(win, padX + 1, sumY + 2, ico("* ", "◆ ") .. table.concat(parts, "  "), sCol, colors.gray, cardW - 2)
        else
            drawText(win, padX + 1, sumY + 2, string.rep("\140", cardW - 2), colors.lightGray, colors.gray)
        end

        local listRows = math.max(1, (topY + cardH - 2) - listTop + 1)
        local totalPages = 1

        if isRsView then
            totalPages = math.max(1, math.ceil(math.max(1, #rsList) / listRows))
            if state.capPage > totalPages then state.capPage = totalPages end
            if #rsList == 0 then
                drawText(win, padX + 2, listTop, tr("No REDSTONE_RULES configured.", "暂未配置被动产线红石规则"), colors.brown, colors.gray, cardW - 4)
            else
                local sIdx = (state.capPage - 1) * listRows + 1
                local eIdx = math.min(#rsList, sIdx + listRows - 1)
                local btnW = (cardW >= 44) and 6 or 5
                local stW  = (cardW >= 44) and 10 or 6
                local cntW = (cardW >= 44) and 12 or 8
                local lblW = math.max(6, cardW - btnW - stW - cntW - 5)
                for i = sIdx, eIdx do
                    local r = rsList[i]
                    local ry = listTop + (i - sIdx)
                    local stTxt = (not r.ok) and tr("OFFL", "离线") or (r.active and tr("RUN", "运行") or tr("IDLE", "待机"))
                    local stCol = (not r.ok) and colors.red or (r.active and colors.lime or colors.brown)
                    local cntTxt = (r.stopAt > r.min) and string.format("%s/%d-%d", formatQty(r.count), r.min, r.stopAt) or string.format("%s/%d", formatQty(r.count), r.min)
                    local mLbl = (r.mode == "force_on") and tr("F:ON", "强开") or ((r.mode == "force_off") and tr("F:OF", "强关") or tr("AUTO", "自动"))
                    local mBg = (r.mode == "force_on") and colors.lime or ((r.mode == "force_off") and colors.red or colors.blue)
                    local mFg = (mBg == colors.lime) and colors.black or colors.white
                    drawText(win, padX + 1, ry, r.name, r.active and colors.yellow or colors.white, colors.gray, lblW)
                    drawText(win, padX + 1 + lblW + 1, ry, cntTxt, r.count < r.min and colors.orange or colors.cyan, colors.gray, cntW)
                    drawText(win, padX + 1 + lblW + cntW + 2, ry, stTxt, stCol, colors.gray, stW)
                    drawButton(win, btns, "rs_tog_" .. i, padX + cardW - btnW - 1, ry, btnW, mLbl, mBg, mFg)
                end
            end
        elseif isAlrtView then
            totalPages = math.max(1, math.ceil(math.max(1, #allAlerts) / listRows))
            if state.capPage > totalPages then state.capPage = totalPages end
            if #allAlerts == 0 then
                drawText(win, padX + 2, listTop, tr("No stock alerts set.", "暂未设置低库存警戒项"), colors.brown, colors.gray, cardW - 4)
            else
                local sIdx = (state.capPage - 1) * listRows + 1
                local eIdx = math.min(#allAlerts, sIdx + listRows - 1)
                local lblW = (cardW >= 46) and 11 or 8
                local statW = (cardW >= 46) and 12 or 7
                local trackX = padX + 1 + lblW + 1
                local trackW = math.max(6, cardW - lblW - statW - 4)
                for i = sIdx, eIdx do
                    local a = allAlerts[i]
                    local ry = listTop + (i - sIdx)
                    local aCol = (not a.isLow) and colors.lime or ((a.pct < 50) and colors.red or colors.orange)
                    drawText(win, padX + 1, ry, a.name, a.isLow and colors.yellow or colors.white, colors.gray, lblW)
                    fillRect(win, trackX, ry, trackW, 1, colors.black)
                    local fw = math.floor((a.pct / 100) * trackW + 0.4)
                    if a.have > 0 and fw == 0 then fw = 1 end
                    if fw > 0 then fillRect(win, trackX, ry, math.min(trackW, fw), 1, aCol) end
                    drawText(win, trackX + trackW + 1, ry, string.format("%s/%d", formatQty(a.have), a.min), a.isLow and colors.orange or colors.lime, colors.gray, statW + 1)
                    table.insert(btns, { id = "al_cart_" .. i, x1 = padX + 1, y1 = ry, x2 = padX + cardW - 2, y2 = ry })
                end
            end
        elseif isKinView then
            local kRows = {}
            for _, g in ipairs(kin.stressList or {}) do table.insert(kRows, { kind = "stress", data = g }) end
            for _, g in ipairs(kin.controllers or {}) do table.insert(kRows, { kind = "ctrl", data = g }) end
            for _, g in ipairs(kin.speedList or {}) do table.insert(kRows, { kind = "speed", data = g }) end
            totalPages = math.max(1, math.ceil(math.max(1, #kRows) / listRows))
            if state.capPage > totalPages then state.capPage = totalPages end
            local sIdx = (state.capPage - 1) * listRows + 1
            local eIdx = math.min(#kRows, sIdx + listRows - 1)
            local lblW = (cardW >= 46) and 11 or 8
            local statW = (cardW >= 46) and 14 or 6
            local trackX = padX + 1 + lblW + 1
            local trackW = math.max(6, cardW - lblW - statW - 4)
            for i = sIdx, eIdx do
                local item = kRows[i]
                local ry = listTop + (i - sIdx)
                if item.kind == "stress" then
                    local g = item.data
                    local cCol = (g.over or g.pct >= 85) and colors.red or ((g.pct >= 70) and colors.orange or colors.lime)
                    drawText(win, padX + 1, ry, g.label, colors.white, colors.gray, lblW)
                    fillRect(win, trackX, ry, trackW, 1, colors.black)
                    local fw = math.floor((math.min(100, g.pct) / 100) * trackW + 0.4)
                    if g.stress > 0 and fw == 0 then fw = 1 end
                    if fw > 0 then fillRect(win, trackX, ry, math.min(trackW, fw), 1, cCol) end
                    local rTxt = (cardW >= 46) and string.format("%s %s/%s", g.over and "!" or (g.pct .. "%"), formatSu(g.stress), formatSu(g.cap)) or (g.over and "OVER" or (g.pct .. "%"))
                    drawText(win, trackX + trackW + 1, ry, rTxt, (g.over or g.pct >= 85) and colors.pink or colors.cyan, colors.gray, statW + 1)
                elseif item.kind == "ctrl" then
                    local g = item.data
                    local tgt = g.rpm or 0
                    local rpmStr = (tgt > 0) and ("+" .. tostring(tgt)) or tostring(tgt)
                    local rpmCol = (tgt < 0) and colors.orange or ((tgt > 0) and colors.lime or colors.lightGray)
                    local invBg = (tgt < 0) and colors.orange or colors.purple
                    local invFg = (tgt < 0) and colors.black or colors.white
                    if cardW >= 46 then
                        local btnTotal, valW = 28, 5
                        local bx = padX + cardW - btnTotal - 1
                        drawText(win, padX + 1, ry, g.label, colors.cyan, colors.gray, math.max(6, cardW - btnTotal - valW - 4))
                        drawText(win, bx - valW - 1, ry, string.format("%4s", rpmStr), rpmCol, colors.gray, valW)
                        drawButton(win, btns, "sc_m64_" .. g.idx, bx,      ry, 4, "-64", colors.blue, colors.white)
                        drawButton(win, btns, "sc_m16_" .. g.idx, bx + 5,  ry, 4, "-16", colors.lightBlue, colors.black)
                        drawButton(win, btns, "sc_rev_" .. g.idx, bx + 10, ry, 4, tr("REV", "反转"), invBg, invFg)
                        drawButton(win, btns, "sc_p16_" .. g.idx, bx + 15, ry, 4, "+16", colors.lime, colors.black)
                        drawButton(win, btns, "sc_p64_" .. g.idx, bx + 20, ry, 4, "+64", colors.green, colors.white)
                        drawButton(win, btns, "sc_z_" .. g.idx,   bx + 25, ry, 3, "0",   (tgt == 0) and colors.lightGray or colors.red, (tgt == 0) and colors.black or colors.white)
                    else
                        local btnTotal, valW = 15, 5
                        local bx = padX + cardW - btnTotal - 1
                        drawText(win, padX + 1, ry, g.label, colors.cyan, colors.gray, math.max(5, cardW - btnTotal - valW - 3))
                        drawText(win, bx - valW - 1, ry, string.format("%4s", rpmStr), rpmCol, colors.gray, valW)
                        drawButton(win, btns, "sc_m16_" .. g.idx, bx,      ry, 3, "-", colors.lightBlue, colors.black)
                        drawButton(win, btns, "sc_rev_" .. g.idx, bx + 4,  ry, 3, tr("~", "反"), invBg, invFg)
                        drawButton(win, btns, "sc_p16_" .. g.idx, bx + 8,  ry, 3, "+", colors.lime, colors.black)
                        drawButton(win, btns, "sc_z_" .. g.idx,   bx + 12, ry, 3, "0", (tgt == 0) and colors.lightGray or colors.red, (tgt == 0) and colors.black or colors.white)
                    end
                else
                    local g = item.data
                    local rPct = math.min(100, math.floor((g.rpm / 256) * 100 + 0.5))
                    local barCol = ((g.raw or 0) < 0) and colors.orange or colors.cyan
                    drawText(win, padX + 1, ry, g.label, colors.yellow, colors.gray, lblW)
                    fillRect(win, trackX, ry, trackW, 1, colors.black)
                    local fw = math.floor((rPct / 100) * trackW + 0.4)
                    if g.rpm > 0 and fw == 0 then fw = 1 end
                    if fw > 0 then fillRect(win, trackX, ry, math.min(trackW, fw), 1, barCol) end
                    drawText(win, trackX + trackW + 1, ry, tostring(g.raw or g.rpm) .. " RPM", barCol, colors.gray, statW + 1)
                end
            end
        else
            local stats = state.storageStats or {}
            totalPages = math.max(1, math.ceil(math.max(1, #stats) / listRows))
            if state.capPage > totalPages then state.capPage = totalPages end
            if #stats == 0 then
                drawText(win, padX + 2, listTop, tr("No storage detected.", "未检测到仓储容器"), colors.brown, colors.gray, cardW - 4)
            else
                local sIdx = (state.capPage - 1) * listRows + 1
                local eIdx = math.min(#stats, sIdx + listRows - 1)
                local lblW = (cardW >= 46) and 11 or 8
                local statW = (cardW >= 46) and 12 or 5
                local trackX = padX + 1 + lblW + 1
                local trackW = math.max(6, cardW - lblW - statW - 4)
                for i = sIdx, eIdx do
                    local st = stats[i]
                    local ry = listTop + (i - sIdx)
                    local cCol = (st.pct >= 85) and colors.red or ((st.pct >= 70) and colors.orange or colors.lime)
                    drawText(win, padX + 1, ry, st.label, colors.white, colors.gray, lblW)
                    fillRect(win, trackX, ry, trackW, 1, colors.black)
                    local fw = math.floor((st.pct / 100) * trackW + 0.4)
                    if st.used > 0 and fw == 0 then fw = 1 end
                    if fw > 0 then fillRect(win, trackX, ry, math.min(trackW, fw), 1, cCol) end
                    local rTxt = (cardW >= 46) and string.format("%3d%% %d/%d", st.pct, st.used, st.total) or string.format("%3d%%", st.pct)
                    drawText(win, trackX + trackW + 1, ry, rTxt, (st.pct >= 85) and colors.pink or colors.cyan, colors.gray, statW + 1)
                end
            end
        end

        local actY = topY + cardH - 1
        local dfLbl = ico("* ", "✦ ") .. tr("DEFRAG VAULTS", "一键理仓 (合并碎格)")
        if totalPages > 1 then
            drawButton(win, btns, "c_prev", padX + 1, actY, 4, ico("<", "◀"), state.capPage > 1 and colors.blue or colors.lightGray, colors.white)
            drawButton(win, btns, "defrag", padX + 6, actY, math.max(10, cardW - 12), dfLbl, colors.lime, colors.black)
            drawButton(win, btns, "c_next", padX + cardW - 5, actY, 4, ico(">", "▶"), state.capPage < totalPages and colors.blue or colors.lightGray, colors.white)
        else
            drawButton(win, btns, "defrag", padX + 1, actY, cardW - 2, dfLbl, colors.lime, colors.black)
        end

    elseif isKit then
        -- 施工套装：1:1 复刻主机双栏清单视图（左列表 + 右实时库存核对）
        local allKits = getAllKits()
        if state.kitSelIdx > #allKits then state.kitSelIdx = math.max(1, #allKits) end
        local selKit = allKits[state.kitSelIdx]
        local topY, bodyH = 3, h - 4
        if w >= 48 then
            local leftX = 2
            local leftW = math.floor((w - 3) * 0.44)
            local rightX = leftX + leftW + 1
            local rightW = w - rightX

            fillRect(win, leftX, topY, leftW, bodyH, colors.gray)
            drawCardHeader(win, leftX, topY, leftW, tr(" LOADOUT KITS", " 施工套装列表"), tostring(#allKits), colors.purple, colors.purple)
            local listRows = math.max(3, bodyH - 3)
            for i = 1, math.min(#allKits, listRows) do
                local k = allKits[i]
                local rowY = topY + 1 + (i - 1)
                local isSel = (i == state.kitSelIdx)
                local rowBg = isSel and colors.blue or colors.gray
                fillRect(win, leftX, rowY, leftW, 1, rowBg)
                if isSel then drawText(win, leftX, rowY, ico("|", "▎"), colors.purple, rowBg) end
                local tag = k.custom and ico("*", "★") or ""
                local cStr = string.format("%d%s", #(k.items or {}), tr("i", "项"))
                local cW = utf8Width(cStr)
                drawText(win, leftX + 2, rowY, tag .. k.name, isSel and colors.yellow or colors.white, rowBg, leftW - cW - 4)
                drawText(win, leftX + leftW - cW - 1, rowY, cStr, colors.brown, rowBg)
                table.insert(btns, { id = "ksel_" .. i, x1 = leftX, y1 = rowY, x2 = leftX + leftW - 1, y2 = rowY })
            end
            local recY = topY + bodyH - 1
            if selKit and selKit.custom then
                local rw = leftW - 9
                drawButton(win, btns, "kit_rec", leftX + 1, recY, rw, tr("+ RECORD BOX", "+ 录出货箱为套装"), colors.lightGray, colors.yellow)
                drawButton(win, btns, "kit_del", leftX + rw + 2, recY, 6, tr("Del", "删除"), colors.red, colors.white)
            else
                drawButton(win, btns, "kit_rec", leftX + 1, recY, leftW - 2, tr("+ RECORD BOX", "+ 录出货箱为套装"), colors.lightGray, colors.yellow)
            end

            fillRect(win, rightX, topY, rightW, bodyH, colors.gray)
            drawCardHeader(win, rightX, topY, rightW,
                selKit and (" " .. selKit.name) or tr(" MANIFEST", " 套装清单"),
                selKit and (tostring(#(selKit.items or {})) .. tr(" itms", "项")) or nil, colors.cyan, colors.lime)
            if selKit then
                local maxRows = math.max(2, bodyH - (stockTicker.wrap and 5 or 4))
                for idx = 1, math.min(#selKit.items, maxRows) do
                    local it = selKit.items[idx]
                    local have = state.itemMap[it.id] or 0
                    local ok = (have >= it.count)
                    local ry = topY + 1 + idx
                    local statStr = string.format("%s/%d", formatQty(have), it.count)
                    drawText(win, rightX + 1, ry, itemDisplayName(it.id), ok and colors.white or colors.yellow, colors.gray, rightW - #statStr - 3)
                    drawText(win, rightX + rightW - #statStr - 1, ry, statStr, ok and colors.lime or colors.orange, colors.gray)
                end
                if #selKit.items > maxRows then
                    drawText(win, rightX + 1, topY + 1 + maxRows + 1,
                        string.format("... +%d %s", #selKit.items - maxRows, tr("more", "项未展开")), colors.brown, colors.gray, rightW - 2)
                end
            end
            local innerW, bx = rightW - 2, rightX + 1
            if stockTicker.wrap and selKit and bodyH >= 8 then
                local keY = topY + bodyH - 3
                local keSendW = math.min(12, math.max(8, math.floor(innerW * 0.38)))
                local keAddrW = math.max(4, innerW - keSendW - 5)
                drawButton(win, btns, "exp_addr_prev", bx, keY, 2, "\17", colors.lightGray, colors.yellow)
                fillRect(win, bx + 2, keY, keAddrW, 1, colors.black)
                drawText(win, bx + 2, keY, tr("To:", "发:") .. currentExpressAddr(), colors.yellow, colors.black, keAddrW)
                table.insert(btns, { id = "exp_addr_next", x1 = bx + 2, y1 = keY, x2 = bx + 1 + keAddrW, y2 = keY })
                drawButton(win, btns, "exp_addr_next", bx + 2 + keAddrW, keY, 2, "\16", colors.lightGray, colors.yellow)
                drawButton(win, btns, "kit_exp", bx + innerW - keSendW, keY, keSendW, ico(">", "▶") .. tr("EXPR", "整套速递"), colors.cyan, colors.black)
            end
            drawButton(win, btns, "kit_take", bx, topY + bodyH - 2, innerW,
                ico(">", "▶") .. " " .. tr("TAKE FULL KIT", "一键整包取货"),
                (selKit and ioChest.wrap) and colors.lime or colors.red, (selKit and ioChest.wrap) and colors.black or colors.white)
            drawButton(win, btns, "kit_cart", bx, topY + bodyH - 1, innerW,
                ico("*", "◆") .. " " .. tr("QUEUE MISSING TO CART", "缺件一键加入主机购物车"), colors.purple, colors.white)
        else
            local listRows = math.max(3, bodyH - 3)
            fillRect(win, 1, topY, w, listRows, colors.gray)
            for i = 1, math.min(#allKits, listRows) do
                local k = allKits[i]
                local rowY = topY + i - 1
                local isSel = (i == state.kitSelIdx)
                fillRect(win, 1, rowY, w, 1, isSel and colors.blue or colors.gray)
                drawText(win, 2, rowY, k.name, isSel and colors.yellow or colors.white, isSel and colors.blue or colors.gray, w - 7)
                drawText(win, w - 4, rowY, tostring(#k.items) .. tr("i", "项"), colors.cyan, isSel and colors.blue or colors.gray)
                table.insert(btns, { id = "ksel_" .. i, x1 = 1, y1 = rowY, x2 = w, y2 = rowY })
            end
            local half = math.floor((w - 1) / 2)
            drawButton(win, btns, "kit_take", 1, h - 2, half, ico(">", "▶") .. tr("TAKE KIT", "整包取货"), colors.lime, colors.black)
            drawButton(win, btns, "kit_cart", half + 2, h - 2, w - half - 1, ico("*", "◆") .. tr("QUEUE", "缺件加购"), colors.purple, colors.white)
        end

    elseif isExp then
        -- Create 6.0 速递发件：统一 Material You 双卡片风格
        local addrs = (type(CONFIG.EXPRESS_ADDRESSES) == "table" and #CONFIG.EXPRESS_ADDRESSES > 0)
            and CONFIG.EXPRESS_ADDRESSES or { "工地" }
        local ax = 2
        for ai, aName in ipairs(addrs) do
            local aw = math.max(6, utf8Width(aName) + 2)
            if ax + aw < w - 10 then
                local act = (ai == (state.expAddrIdx or 1))
                drawButton(win, btns, "exp_addr_" .. ai, ax, 2, aw, aName, act and colors.yellow or colors.gray, act and colors.black or colors.white)
                ax = ax + aw + 1
            end
        end
        drawButton(win, btns, "exp_scan", w - 9, 2, 8, tr("Scan", "扫发报机"), colors.blue, colors.cyan)

        local topY, bodyH = 4, h - 5
        if not stockTicker.wrap then
            fillRect(win, 2, topY, w - 2, bodyH, colors.gray)
            drawCardHeader(win, 2, topY, w - 2, tr(" CREATE 6.0 EXPRESS", " Create 6.0 仓储速递"), tr("OFFLINE", "未接入"), colors.red, colors.yellow)
            drawText(win, 4, topY + 2, tr("No Create_StockTicker found on wired network.", "网线上未检测到 Create 6.0 仓储发报机 (Create_StockTicker)"), colors.orange, colors.gray, w - 6)
        else
            local leftX = 2
            local leftW = (w >= 48) and math.floor((w - 3) * 0.56) or (w - 2)
            local rightX = leftX + leftW + 1
            local rightW = w - rightX

            fillRect(win, leftX, topY, leftW, bodyH, colors.gray)
            drawCardHeader(win, leftX, topY, leftW, tr(" TICKER STOCK", " 发报机库存"), tostring(#state.expStock), colors.cyan, colors.yellow)
            local rows = math.max(1, bodyH - 2)
            local maxP = math.max(1, math.ceil(math.max(1, #state.expStock) / rows))
            if state.expPage > maxP then state.expPage = maxP end
            local sIdx = (state.expPage - 1) * rows + 1
            for r = 0, rows - 1 do
                local idx = sIdx + r
                local it = state.expStock[idx]
                local ry = topY + 1 + r
                if it then
                    local isSel = (idx == state.expSelIdx)
                    local rowBg = isSel and colors.blue or colors.gray
                    fillRect(win, leftX, ry, leftW, 1, rowBg)
                    if isSel then drawText(win, leftX, ry, ico("|", "▎"), colors.yellow, rowBg) end
                    local qStr = "x" .. formatQty(it.count)
                    drawText(win, leftX + 2, ry, it.name, isSel and colors.yellow or colors.white, rowBg, math.max(4, leftW - #qStr - 4))
                    drawText(win, leftX + leftW - #qStr - 1, ry, qStr, colors.cyan, rowBg)
                    table.insert(btns, { id = "exp_sel_" .. idx, x1 = leftX, y1 = ry, x2 = leftX + leftW - 1, y2 = ry })
                end
            end
            local navY = topY + bodyH - 1
            fillRect(win, leftX, navY, leftW, 1, colors.lightGray)
            drawButton(win, btns, "exp_prev", leftX, navY, 4, ico("<", "◀"), state.expPage > 1 and colors.blue or colors.gray, colors.white)
            local pStr = string.format("%d/%d", state.expPage, maxP)
            drawText(win, leftX + math.floor((leftW - #pStr) / 2), navY, pStr, colors.white, colors.lightGray)
            drawButton(win, btns, "exp_next", leftX + leftW - 4, navY, 4, ico(">", "▶"), state.expPage < maxP and colors.blue or colors.gray, colors.white)

            if w >= 48 and rightW >= 18 then
                fillRect(win, rightX, topY, rightW, bodyH, colors.gray)
                drawCardHeader(win, rightX, topY, rightW, tr(" DISPATCH", " 速递发货单"), currentExpressAddr(), colors.yellow, colors.orange)
                local sel = state.expStock[state.expSelIdx]
                if sel then
                    drawText(win, rightX + 1, topY + 2, sel.name, colors.yellow, colors.gray, rightW - 2)
                    drawText(win, rightX + 1, topY + 3, tr("In Ticker: ", "可发库存: ") .. tostring(sel.count), colors.cyan, colors.gray, rightW - 2)
                    local qY = math.max(topY + 5, topY + bodyH - 6)
                    drawText(win, rightX + 1, qY, tr("Send Qty: ", "发货数量: ") .. tostring(state.expQty), colors.white, colors.gray, rightW - 2)
                    local innerW, bx = rightW - 2, rightX + 1
                    local bw = math.max(3, math.floor((innerW - 3) / 4))
                    drawButton(win, btns, "eq_m16", bx,              qY + 1, bw, "-16", colors.lightGray, colors.pink)
                    drawButton(win, btns, "eq_m1",  bx + bw + 1,     qY + 1, bw, "-1",  colors.lightGray, colors.orange)
                    drawButton(win, btns, "eq_p1",  bx + (bw + 1)*2, qY + 1, bw, "+1",  colors.lightGray, colors.lime)
                    drawButton(win, btns, "eq_p16", bx + (bw + 1)*3, qY + 1, math.max(3, innerW - (bw + 1)*3), "+16", colors.lightGray, colors.yellow)
                    local hw = math.floor((innerW - 1) / 2)
                    drawButton(win, btns, "exp_send", bx, topY + bodyH - 2, innerW, ico(">", "▶") .. " " .. tr("SEND NOW", "直接打包发出"), colors.yellow, colors.black)
                    drawButton(win, btns, "exp_cadd", bx, topY + bodyH - 1, hw, tr("+Cart", "+打包车"), colors.lightGray, colors.cyan)
                    drawButton(win, btns, "exp_csend", bx + hw + 1, topY + bodyH - 1, innerW - hw - 1,
                        string.format("%s(%d)", tr("Batch", "合箱发"), #(state.expCart or {})), colors.lime, colors.black)
                else
                    drawText(win, rightX + 2, topY + 2, tr("No stock in Ticker", "发报机暂无库存"), colors.brown, colors.gray, rightW - 4)
                end
            end
        end
    end

    -- 底部交互状态栏（1:1 复刻主机风格：可点跳转仓库/流体/动力）
    local now = os.clock()
    if state.toast ~= "" and now < state.toastUntil then
        local tBg = (state.toastLevel == "err") and colors.red or ((state.toastLevel == "warn") and colors.orange or colors.lime)
        local tFg = (state.toastLevel == "err") and colors.white or colors.black
        fillRect(win, 1, h, w, 1, tBg)
        drawText(win, 2, h, ico("* ", "● ") .. state.toast, tFg, tBg, w - 3)
    else
        fillRect(win, 1, h, w, 1, colors.gray)
        local rightLim = w - 1
        local boxTxt = string.format("%s:%s", tr("Box", "取货箱"), ioChest.wrap and tr("OK", "就绪") or tr("Unset", "未设"))
        local boxW = utf8Width(boxTxt)
        if rightLim - boxW >= 18 then
            local boxX = math.max(18, w - boxW - 2)
            drawText(win, boxX, h, boxTxt, ioChest.wrap and colors.brown or colors.red, colors.gray)
            rightLim = boxX - 2
        end
        local curX = 2
        local vltTxt = string.format("%s:%d", tr("Vlt", "仓"), #STORAGES)
        local vltW = utf8Width(vltTxt)
        if curX + vltW <= rightLim then
            drawText(win, curX, h, vltTxt, isStr and colors.lime or colors.brown, colors.gray)
            table.insert(btns, { id = "tab_storage", x1 = curX, y1 = h, x2 = curX + vltW - 1, y2 = h })
            curX = curX + vltW + 2
        end
        local tnkTxt = string.format("%s:%d", tr("Tnk", "罐"), #TANKS)
        local tnkW = utf8Width(tnkTxt)
        if curX + tnkW <= rightLim then
            drawText(win, curX, h, tnkTxt, isFld and colors.cyan or colors.brown, colors.gray)
            table.insert(btns, { id = "tab_fluids", x1 = curX, y1 = h, x2 = curX + tnkW - 1, y2 = h })
            curX = curX + tnkW + 2
        end
        if kin and kin.hasAny then
            local kParts, kCol = {}, colors.lime
            if #(kin.stressList or {}) > 0 then
                if kin.over then
                    table.insert(kParts, tr("SU:OVER!", "应力:过载!"))
                    kCol = colors.red
                else
                    table.insert(kParts, string.format("SU:%d%%", kin.pct or 0))
                    if (kin.pct or 0) >= 85 then kCol = colors.red
                    elseif (kin.pct or 0) >= 70 then kCol = colors.orange end
                end
            end
            local showRpm = (kin.mainRaw ~= nil) and kin.mainRaw or kin.rpm
            if showRpm ~= nil then
                table.insert(kParts, tostring(showRpm) .. "RPM")
                if showRpm < 0 and kCol == colors.lime then kCol = colors.orange end
            end
            local kTxt = table.concat(kParts, " ")
            local kW = utf8Width(kTxt)
            if kW > 0 and curX + kW <= rightLim then
                drawText(win, curX, h, kTxt, kCol, colors.gray)
                table.insert(btns, { id = "jump_kin", x1 = curX, y1 = h, x2 = curX + kW - 1, y2 = h })
            end
        end
    end
end

local function renderTo(key, dev, btnsKey)
    if not dev then return end
    local parent = (dev == term and term.current) and term.current() or dev
    local w, h = parent.getSize()
    local b = buffers[key]
    if not b or b.w ~= w or b.h ~= h or b.parent ~= parent then
        b = { win = window.create(parent, 1, 1, w, h, false), w = w, h = h, parent = parent }
        applyPaletteTo(b.win)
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
                loadExternalConfigs(true)
                scanNetwork()
                sendToHost("dict_req")
                refreshVault()
                refreshFluids()
                refreshKinetic()
                if state.tab == "express" and stockTicker.wrap then refreshExpressStock() end
                setToast(tr("Synced", "✓ 已重载配置并同步"), 2.2, "ok")
            elseif id == "theme" then
                state.themeIdx = (state.themeIdx % #THEMES) + 1
                applyPalettes()
            elseif id == "tab_storage"  then state.tab = "storage";  refreshVault()
            elseif id == "tab_fluids"   then state.tab = "fluids";   refreshFluids()
            elseif id == "tab_capacity" then state.tab = "capacity"; refreshVault(); refreshKinetic()
            elseif id == "tab_kits"     then state.tab = "kits";     refreshVault()
            elseif id == "tab_express"  then state.tab = "express";  refreshExpressStock()
            elseif id == "jump_kin"     then state.tab = "capacity"; state.capView = "kinetic"; state.capPage = 1; refreshKinetic()
            elseif id == "v_top_hogs"   then state.topHogs = not state.topHogs; state.page = 1
            elseif id == "v_cat_toggle" then state.subCat = (state.subCat == nil) and "FOLDERS" or nil; state.page = 1
            elseif id == "v_sub_back"   then state.subCat = "FOLDERS"; state.page = 1
            elseif id:sub(1, 6) == "v_sub_" then state.subCat = id:sub(7); state.page = 1
            elseif id == "exp_addr_prev" then
                local addrs = (type(CONFIG.EXPRESS_ADDRESSES) == "table" and #CONFIG.EXPRESS_ADDRESSES > 0) and CONFIG.EXPRESS_ADDRESSES or { "工地" }
                state.expAddrIdx = (((state.expAddrIdx or 1) - 2) % #addrs) + 1
            elseif id == "exp_addr_next" then
                local addrs = (type(CONFIG.EXPRESS_ADDRESSES) == "table" and #CONFIG.EXPRESS_ADDRESSES > 0) and CONFIG.EXPRESS_ADDRESSES or { "工地" }
                state.expAddrIdx = ((state.expAddrIdx or 1) % #addrs) + 1
            elseif id == "search" then
                state.searching = not state.searching
            elseif id == "clear_search" then
                state.search = ""; state.searching = false; state.page = 1
            elseif id == "sort" then
                state.sortMode = (state.sortMode == "count") and "slots" or ((state.sortMode == "slots") and "name" or "count")
                refreshVault()
            elseif id == "mod_picker_toggle" then
                state.modPicker = not state.modPicker; state.page = 1
            elseif id:sub(1, 4) == "mod_" then
                state.modFilter = id:sub(5); state.modPicker = false; state.page = 1
            elseif id:sub(1, 4) == "sel_" then
                local idx = tonumber(id:sub(5))
                local f = getFilteredItems()
                if idx and f[idx] then state.selId = f[idx].id end
            elseif id == "prev"   then state.page = math.max(1, state.page - 1)
            elseif id == "next"   then state.page = state.page + 1
            elseif id == "f_prev" then state.fluidPage = math.max(1, state.fluidPage - 1)
            elseif id == "f_next" then state.fluidPage = state.fluidPage + 1
            elseif id == "c_prev" then state.capPage = math.max(1, state.capPage - 1)
            elseif id == "c_next" then state.capPage = state.capPage + 1
            elseif id == "qty_slider" then
                local span = math.max(1, b.x2 - b.x1)
                local r = math.max(0, math.min(1, (x - b.x1) / span))
                local maxQ = b.maxQ or 256
                local raw = math.max(1, math.floor(r * maxQ + 0.5))
                if raw <= 8 then state.qty = raw
                elseif raw <= 64 then state.qty = math.max(1, math.floor((raw + 2) / 4) * 4)
                else state.qty = math.min(maxQ, math.floor((raw + 8) / 16) * 16) end
                state.dragSlider = b
            elseif id == "q_m16"  then state.qty = math.max(1, state.qty - 16)
            elseif id == "q_m1"   then state.qty = math.max(1, state.qty - 1)
            elseif id == "q_p1"   then state.qty = state.qty + 1
            elseif id == "q_p16"  then state.qty = state.qty + 16
            elseif id == "q_1"    then state.qty = 1
            elseif id == "q_64"   then state.qty = 64
            elseif id == "q_all" and state.selId then state.qty = math.max(1, state.itemMap[state.selId] or 1)
            elseif id == "toggle_fav" and state.selId then
                state.favs[state.selId] = (not state.favs[state.selId]) or nil
                saveFavs()
            elseif id == "toggle_alert" and state.selId then
                toggleItemAlert(state.selId, state.qty)
            elseif id == "pickup" and state.selId then
                pickupToIOChest(state.selId, state.qty)
            elseif id == "deposit" then
                depositFromIOChest()
            elseif id == "cart_host" and state.selId then
                sendToHost("add_cart_by_item", { itemId = state.selId, qty = state.qty })
                setToast(string.format("%s %s x%d", tr("Sent to Host Cart:", "已发主机加购:"), itemDisplayName(state.selId), state.qty), 2.5, "ok")
            elseif id == "vault_express" and state.selId then
                sendExpressOrder({ id = state.selId, name = itemDisplayName(state.selId) }, state.qty, currentExpressAddr())
            elseif id == "cap_switch" then
                local order = { storage = "kinetic", kinetic = "alerts", alerts = "redstone", redstone = "storage" }
                state.capView = order[state.capView] or "storage"
                state.capPage = 1
                if state.capView == "kinetic" then refreshKinetic()
                else refreshVault() end
            elseif id == "defrag" then
                defragmentStorages()
            elseif id:sub(1, 7) == "rs_tog_" then
                cycleRedstoneRuleMode(tonumber(id:sub(8)))
            elseif id:sub(1, 8) == "al_cart_" then
                local allAl = getAlertLists()
                local a = allAl[tonumber(id:sub(9)) or 0]
                if a then
                    local need = math.max(1, a.min - a.have)
                    sendToHost("add_cart_by_item", { itemId = a.id, qty = need })
                    setToast(string.format("%s %s x%d", tr("Carted:", "已发主机补货:"), a.name, need), 2.6, "ok")
                end
            elseif id:sub(1, 7) == "sc_m64_" then adjustLocalSpeed(tonumber(id:sub(8)), "delta", -64)
            elseif id:sub(1, 7) == "sc_m16_" then adjustLocalSpeed(tonumber(id:sub(8)), "delta", -16)
            elseif id:sub(1, 7) == "sc_p16_" then adjustLocalSpeed(tonumber(id:sub(8)), "delta", 16)
            elseif id:sub(1, 7) == "sc_p64_" then adjustLocalSpeed(tonumber(id:sub(8)), "delta", 64)
            elseif id:sub(1, 7) == "sc_rev_" then adjustLocalSpeed(tonumber(id:sub(8)), "rev", 0)
            elseif id:sub(1, 5) == "sc_z_"   then adjustLocalSpeed(tonumber(id:sub(6)), "zero", 0)
            elseif id == "kit_rec" then
                recordKitFromIO()
                state.kitSelIdx = #getAllKits()
            elseif id:sub(1, 5) == "ksel_" then state.kitSelIdx = tonumber(id:sub(6)) or 1
            elseif id == "kit_take" then
                local k = getAllKits()[state.kitSelIdx]
                if k then deliverKit(k) end
            elseif id == "kit_exp" then
                local k = getAllKits()[state.kitSelIdx]
                if k then expressKit(k) end
            elseif id == "kit_cart" then
                local k = getAllKits()[state.kitSelIdx]
                if k then cartMissingKit(k) end
            elseif id == "kit_del" then
                local k = getAllKits()[state.kitSelIdx]
                if k and k.custom and k.customIdx then
                    table.remove(state.kits, k.customIdx)
                    state.kitSelIdx = math.max(1, state.kitSelIdx - 1)
                    saveKits()
                    setToast(tr("Kit deleted", "已删除自录套组"), 2.0, "warn")
                end
            elseif id:sub(1, 9) == "exp_addr_" then
                state.expAddrIdx = tonumber(id:sub(10)) or 1
            elseif id == "exp_scan" then
                local ok = refreshExpressStock()
                setToast(ok and tr("Ticker synced", "✓ 发报机库存已刷新") or tr("No Stock Ticker", "未检测到发报机"), 2.2, ok and "ok" or "err")
            elseif id == "exp_prev" then state.expPage = math.max(1, state.expPage - 1)
            elseif id == "exp_next" then state.expPage = state.expPage + 1
            elseif id:sub(1, 8) == "exp_sel_" then
                local idx = tonumber(id:sub(9))
                if idx and state.expStock[idx] then
                    state.expSelIdx = idx
                    if state.expQty > state.expStock[idx].count then
                        state.expQty = math.max(1, state.expStock[idx].count)
                    end
                end
            elseif id == "eq_m16" then state.expQty = math.max(1, state.expQty - 16)
            elseif id == "eq_m1"  then state.expQty = math.max(1, state.expQty - 1)
            elseif id == "eq_p1"  then state.expQty = state.expQty + 1
            elseif id == "eq_p16" then state.expQty = state.expQty + 16
            elseif id == "exp_send" then
                local sel = state.expStock[state.expSelIdx]
                if sel then sendExpressOrder(sel, state.expQty, currentExpressAddr()) end
            elseif id == "exp_cadd" then
                local sel = state.expStock[state.expSelIdx]
                if sel then
                    local q = math.max(1, math.min(sel.count, state.expQty))
                    local merged = false
                    for _, c in ipairs(state.expCart) do
                        if c.id == sel.id and tostring(c.nbt or "") == tostring(sel.nbt or "") then
                            c.qty = math.min(sel.count, (c.qty or 0) + q); merged = true; break
                        end
                    end
                    if not merged then table.insert(state.expCart, { id = sel.id, name = sel.name, nbt = sel.nbt, qty = q }) end
                    setToast(string.format("%s %s x%d", tr("+Cart:", "已入打包车:"), sel.name, q), 2.0, "ok")
                end
            elseif id == "exp_csend" then
                sendExpressCart(currentExpressAddr())
            elseif id == "exp_cclr" then
                state.expCart = {}
                setToast(tr("Cart cleared", "已清空打包车"), 2.0, "warn")
            end
            drawAll()
            return
        end
    end
end

local function utf8Backspace(s)
    local len = #s
    while len > 0 do
        local b = s:byte(len)
        len = len - 1
        if b < 128 or b >= 192 then break end
    end
    return s:sub(1, len)
end

local function bootStatus(msg)
    pcall(function()
        term.setBackgroundColor(colors.black)
        term.setTextColor(colors.cyan)
        term.setCursorPos(2, 6)
        term.clearLine()
        term.write(msg)
    end)
end

-- Boot（先画首屏再补拉次要遥测，避免开机卡在黑屏）
bootStatus("1/4 Loading config & dict...")
loadExternalConfigs(false)
loadPersist()
if next(CN_ITEMS) ~= nil then state.dictSynced = true end
bootStatus("2/4 Scanning wired network...")
scanNetwork()
applyPalettes()
if not state.dictSynced then sendToHost("dict_req") end
bootStatus("3/4 Indexing vaults...")
refreshVault()
bootStatus("4/4 Rendering UI...")
drawAll()
-- 首屏渲染完毕后再异步补齐流体与动力遥测（发报机库存延迟到点开速递页再扫）
refreshFluids()
refreshKinetic()
drawAll()

local function getPkgSec()     return math.max(0.2, tonumber(CONFIG.PACKAGER_INTERVAL) or 0.5) end
local function getIntakeSec()  return math.max(0.5, tonumber(CONFIG.INTAKE_INTERVAL) or 2.0) end
local function getBoilerSec()  return math.max(2.0, tonumber(CONFIG.BOILER_INTERVAL) or 5.0) end
local function getRefreshSec() return math.max(3.0, tonumber(CONFIG.AUTO_REFRESH_SEC) or 10.0) end
local function hasBoilerCfg()
    return (#(CONFIG.BOILER_FUEL_CHESTS or {}) > 0) or (#(CONFIG.BOILER_FLUID_TANKS or {}) > 0)
end

local pkgTimer     = (#getPackagerBufferList() > 0) and os.startTimer(getPkgSec()) or nil
local intakeTimer  = (CONFIG.INPUT_CHEST and CONFIG.INPUT_CHEST ~= "") and os.startTimer(getIntakeSec()) or nil
local boilerTimer  = hasBoilerCfg() and os.startTimer(getBoilerSec()) or nil
local refreshTimer = os.startTimer(getRefreshSec())
local pkgArmedAt, intakeArmedAt, boilerArmedAt, refreshArmedAt = os.clock(), os.clock(), os.clock(), os.clock()

local function rearmTimers(evElapsed)
    local now = os.clock()
    if #getPackagerBufferList() > 0 then
        local sec = getPkgSec()
        if (now - pkgArmedAt) >= sec then
            if pkgTimer and os.cancelTimer then pcall(os.cancelTimer, pkgTimer) end
            pcall(flushPackagerBuffers)
            pkgTimer = os.startTimer(sec); pkgArmedAt = os.clock()
        elseif evElapsed >= 0.04 or not pkgTimer then
            if pkgTimer and os.cancelTimer then pcall(os.cancelTimer, pkgTimer) end
            pkgTimer = os.startTimer(math.max(0.2, sec - (now - pkgArmedAt)))
        end
    end
    if CONFIG.INPUT_CHEST and CONFIG.INPUT_CHEST ~= "" then
        local sec = getIntakeSec()
        if (now - intakeArmedAt) >= sec then
            if intakeTimer and os.cancelTimer then pcall(os.cancelTimer, intakeTimer) end
            local m = intakeFromInputChest()
            if m > 0 then drawAll() end
            intakeTimer = os.startTimer(sec); intakeArmedAt = os.clock()
        elseif evElapsed >= 0.04 or not intakeTimer then
            if intakeTimer and os.cancelTimer then pcall(os.cancelTimer, intakeTimer) end
            intakeTimer = os.startTimer(math.max(0.2, sec - (now - intakeArmedAt)))
        end
    end
    if hasBoilerCfg() then
        local sec = getBoilerSec()
        if (now - boilerArmedAt) >= sec then
            if boilerTimer and os.cancelTimer then pcall(os.cancelTimer, boilerTimer) end
            pcall(tickBoilerFuelers)
            boilerTimer = os.startTimer(sec); boilerArmedAt = os.clock()
        elseif evElapsed >= 0.04 or not boilerTimer then
            if boilerTimer and os.cancelTimer then pcall(os.cancelTimer, boilerTimer) end
            boilerTimer = os.startTimer(math.max(0.5, sec - (now - boilerArmedAt)))
        end
    end
    local rSec = getRefreshSec()
    if (now - refreshArmedAt) >= rSec then
        if refreshTimer and os.cancelTimer then pcall(os.cancelTimer, refreshTimer) end
        refreshTimer = os.startTimer(rSec); refreshArmedAt = os.clock()
    elseif evElapsed >= 0.04 or not refreshTimer then
        if refreshTimer and os.cancelTimer then pcall(os.cancelTimer, refreshTimer) end
        refreshTimer = os.startTimer(math.max(0.5, rSec - (now - refreshArmedAt)))
    end
end

while true do
    local ev, p1, p2, p3, p4 = os.pullEvent()
    local evStart = os.clock()
    if ev == "monitor_touch" and monitorName and p1 == monitorName then
        local now = os.clock()
        if not (p2 == state.lastTouchX and p3 == state.lastTouchY and (now - state.lastTouchAt) < 0.16) then
            state.lastTouchX, state.lastTouchY, state.lastTouchAt = p2, p3, now
            handleClick(state.monBtns, p2, p3)
        end
    elseif ev == "mouse_click" and p1 == 1 then
        state.dragSlider = nil
        handleClick(state.termBtns, p2, p3)
    elseif ev == "mouse_drag" and p1 == 1 and state.dragSlider then
        local b = state.dragSlider
        local span = math.max(1, b.x2 - b.x1)
        local r = math.max(0, math.min(1, (p2 - b.x1) / span))
        local maxQ = b.maxQ or 256
        local raw = math.max(1, math.floor(r * maxQ + 0.5))
        if raw <= 8 then state.qty = raw
        elseif raw <= 64 then state.qty = math.max(1, math.floor((raw + 2) / 4) * 4)
        else state.qty = math.min(maxQ, math.floor((raw + 8) / 16) * 16) end
        drawAll()
    elseif ev == "mouse_up" then
        state.dragSlider = nil
    elseif ev == "mouse_scroll" then
        if state.tab == "storage" then
            state.page = math.max(1, state.page + p1)
        elseif state.tab == "fluids" then
            state.fluidPage = math.max(1, state.fluidPage + p1)
        elseif state.tab == "capacity" then
            state.capPage = math.max(1, state.capPage + p1)
        elseif state.tab == "express" then
            state.expPage = math.max(1, state.expPage + p1)
        end
        drawAll()
    elseif ev == "char" or ev == "paste" then
        local txtIn = tostring(p1 or "")
        if state.searching then
            state.search = state.search .. txtIn
            state.page = 1
            drawAll()
        elseif txtIn == "/" and state.tab == "storage" then
            state.searching = true
            drawAll()
        elseif txtIn == "r" or txtIn == "R" then
            sendToHost("dict_req")
            refreshVault(); refreshFluids(); refreshKinetic(); drawAll()
        end
    elseif ev == "key" then
        if state.searching then
            if p1 == keys.backspace then
                state.search = utf8Backspace(state.search); state.page = 1; drawAll()
            elseif p1 == keys.enter then
                state.searching = false; drawAll()
            elseif p1 == keys.escape then
                state.search = ""; state.searching = false; state.page = 1; drawAll()
            end
        elseif p1 == keys.escape and state.search ~= "" then
            state.search = ""; state.page = 1; drawAll()
        end
    elseif ev == "timer" and p1 == pkgTimer then
        pcall(flushPackagerBuffers)
        pkgTimer = (#getPackagerBufferList() > 0) and os.startTimer(getPkgSec()) or nil
        pkgArmedAt = os.clock()
    elseif ev == "timer" and p1 == intakeTimer then
        local moved = intakeFromInputChest()
        if moved > 0 then drawAll() end
        intakeTimer = (CONFIG.INPUT_CHEST and CONFIG.INPUT_CHEST ~= "") and os.startTimer(getIntakeSec()) or nil
        intakeArmedAt = os.clock()
    elseif ev == "timer" and p1 == boilerTimer then
        local acts = tickBoilerFuelers()
        if acts > 0 and state.tab == "capacity" and state.capView == "kinetic" then drawAll() end
        boilerTimer = hasBoilerCfg() and os.startTimer(getBoilerSec()) or nil
        boilerArmedAt = os.clock()
    elseif ev == "timer" and p1 == refreshTimer then
        if not state.dictSynced then sendToHost("dict_req") end
        if state.tab == "fluids" then refreshFluids()
        elseif state.tab == "capacity" and state.capView == "kinetic" then refreshKinetic()
        elseif state.tab == "express" then refreshExpressStock()
        else refreshVault() end
        drawAll()
        refreshTimer = os.startTimer(getRefreshSec())
        refreshArmedAt = os.clock()
    elseif ev == "monitor_resize" or ev == "term_resize" then
        buffers = {}
        applyPalettes()
        drawAll()
    elseif ev == "modem_message" and p2 == CONFIG.WIRELESS_CHANNEL and type(p4) == "table" then
        if p4.kind == "factory_state" then
            state.hostStatus = p4.status
            if state.lastHostMode == "run" and p4.hostMode ~= "run" then
                -- 主机刚刚结束生产：立刻刷新仓库与红石产线状态
                refreshVault()
                if state.tab == "fluids" then refreshFluids() end
                drawAll()
            end
            state.lastHostMode = p4.hostMode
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
                drawAll()
            elseif p4.part == "items" and type(p4.entries) == "table" then
                for k, v in pairs(p4.entries) do CN_ITEMS[k] = v end
                if p4.done then
                    state.dictSynced = true
                    local totalCn = 0
                    for _ in pairs(CN_ITEMS) do totalCn = totalCn + 1 end
                    setToast(tr("Dict synced (" .. totalCn .. ")", "已同步主机汉化 (" .. totalCn .. "条)"), 3.0, "ok")
                    refreshVault()
                    refreshFluids()
                    drawAll()
                    -- 流式快速写入本地缓存，避免大词典 textutils.serialize 超时或爆 1MB 硬盘上限
                    pcall(function()
                        if not CONFIG.DICT_CACHE_FILE then return end
                        local freeBytes = fs.getFreeSpace and fs.getFreeSpace("/") or 999999
                        if freeBytes < 65536 then return end
                        local onlyVault = (totalCn > 6000 and freeBytes < 600000)
                        local f = fs.open(CONFIG.DICT_CACHE_FILE, "w")
                        if not f then return end
                        f.write("return {\n")
                        f.write("enableCn=" .. tostring(CONFIG.ENABLE_CN_UI == true) .. ",cnWidth=" .. tostring(CONFIG.CN_CHAR_WIDTH or 2) .. ",\n")
                        f.write("MOD_CN={\n")
                        for k, v in pairs(CN_MODS) do
                            f.write(string.format("[%q]=%q,\n", tostring(k), tostring(v)))
                        end
                        f.write("},\nFLUID_CN={\n")
                        for k, v in pairs(CN_FLUIDS) do
                            f.write(string.format("[%q]=%q,\n", tostring(k), tostring(v)))
                        end
                        f.write("},\nITEM_CN={\n")
                        if onlyVault then
                            for id, _ in pairs(state.itemMap or {}) do
                                if CN_ITEMS[id] then
                                    f.write(string.format("[%q]=%q,\n", tostring(id), tostring(CN_ITEMS[id])))
                                end
                            end
                        else
                            local n = 0
                            for k, v in pairs(CN_ITEMS) do
                                f.write(string.format("[%q]=%q,\n", tostring(k), tostring(v)))
                                n = n + 1
                                if n % 2500 == 0 then yieldPreserveEvents() end
                            end
                        end
                        f.write("}\n}\n")
                        f.close()
                    end)
                end
            end
        end
    end
    rearmTimers(os.clock() - evStart)
end
