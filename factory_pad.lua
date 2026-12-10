-- ============================================================
-- Pixel OS — 末影口袋电脑全能掌上终端（工厂控制 + 购物车 + Pixel 音乐一体化）
-- 适用环境：CC: Tweaked 高级无线/末影口袋电脑 (26x20 手机桌面与多应用原生适配)
-- 同时双频道无线联动：
--   工厂主机 (code_artifact.lua) -> 频道 6699
--   音乐主机 (cc.lua)            -> 频道 6688
--   两端主机均无需修改任何代码，直接开机即可同时遥控！
-- ============================================================

local CONFIG = {
    ENABLE_CN_UI    = false, -- UI language: false = English (default), true = Chinese (requires Unicode Support mod)
    CN_CHAR_WIDTH   = 2,    -- 中文字符占宽（默认 2 格全角；若字体偏窄改 1）
    FACTORY_CHANNEL = 6699, -- 工厂主机无线频道
    MUSIC_CHANNEL   = 6688, -- 点唱机主机无线频道
    DRONE_CHANNEL   = 6677, -- 无人机飞控无线频道（未检测到无人机时自动屏蔽入口）
    DRONE_TIMEOUT   = 6.0,  -- 超过 6 秒无心跳视为未识别到无人机
    DEFAULT_QTY     = 16,   -- 工厂默认下单数量
    SYNC_INTERVAL   = 2.0   -- 未连接时自动重连间隔（秒）
}

-- 配方中英文对照表（新增配方可按需补一行，未填自动显示英文名）
local CN_NAMES = {
    ["Golden Sheet"]    = "金板",
    ["Iron Sheet"]      = "铁板",
    ["Copper Sheet"]    = "铜板",
    ["Brass Sheet"]     = "黄铜板",
    ["Andesite Casing"] = "安山机壳",
    ["Brass Casing"]    = "黄铜机壳",
    ["Copper Casing"]   = "铜机壳",
    ["Blaze Cake"]      = "烈焰人蛋糕",
    ["Mud"]             = "泥巴",
    ["Milk Bucket"]     = "牛奶桶",
    ["Brass Ingot"]     = "黄铜锭",
    ["Blaze Cake Base"] = "烈焰人蛋糕胚",
    ["Clay Ball"]       = "黏土球",
    ["Stone"]           = "石头",
    ["Baked Potato"]    = "烤马铃薯",
    ["Soul Sand"]       = "灵魂沙",
    ["Obsidian Dust"]   = "黑曜石粉",
    ["Cinder Flour"]    = "余烬面粉",
    ["Stripped Oak"]    = "去皮橡木原木",
    ["Oak Planks"]      = "橡木木板",
    ["Precision Mech"]  = "精密构件",
    ["Sturdy Sheet"]    = "坚固板",
    ["Train Track"]     = "列车轨道",
    ["iron_ingot"]      = "铁锭",
}

local okDfpwm, dfpwm = pcall(require, "cc.audio.dfpwm")
if not okDfpwm then dfpwm = nil end

-- [1. UTF-8 安全宽度与多语言工具]
local function tr(en, cn)
    if CONFIG.ENABLE_CN_UI and cn then return cn end
    return en
end

local function ico(ascii, uni)
    if CONFIG.ENABLE_CN_UI and uni then return uni end
    return ascii
end

local function recLabel(recOrName)
    local isTbl = (type(recOrName) == "table")
    local name = isTbl and recOrName.name or recOrName
    if CONFIG.ENABLE_CN_UI then
        if isTbl and recOrName.cnName and recOrName.cnName ~= "" then
            return recOrName.cnName
        end
        return CN_NAMES[name] or name or "-"
    end
    return name or "-"
end

local function translateStatusCn(st)
    if not st then return "-" end
    if st == "Ready" or st == "Idle" then return "待机就绪" end
    if st == "Target Reached!" then return "已达目标" end
    if st == "Cart Completed!" then return "队列完成" end
    if st == "Storage Full!" then return "仓库已满!" end
    if st == "Output Chest Full!" then return "出货箱满!" end
    if st == "Cancelling & evacuating..." then return "正在取消并吸出..." end
    if st == "Evacuating stations..." then return "正在吸出残留..." end
    if st == "Cleaning stations..." then return "清理工位" end
    if st == "Stopping after step..." then return "正在停机" end
    if st:sub(1, 5) == "Need:" then return "缺:" .. st:sub(7) end
    if st == "Processing..." or st == "Deploying..." or st == "Sequencing..." then return "正在加工" end
    if st == "Loading Basin..." or st == "Waiting Basin..." then return "工作盆中" end
    if st:sub(1, 7) == "Feeding" then return "机器投料" end
    if st == "Pushing Fluid..." or st == "Spouting..." then return "正在注液" end
    if st:find("Burner") then return "加热中" end
    return st
end

local function utf8Width(s)
    s = tostring(s or "")
    if not CONFIG.ENABLE_CN_UI then return #s end
    local w = 0
    local i = 1
    local cnW = CONFIG.CN_CHAR_WIDTH or 2
    while true do
        local b = s:byte(i)
        if not b then break end
        if b < 128 then
            w = w + 1
            i = i + 1
        elseif b < 224 then
            w = w + cnW
            i = i + 2
        elseif b < 240 then
            w = w + cnW
            i = i + 3
        else
            w = w + cnW
            i = i + 4
        end
    end
    return w
end

local function utf8Truncate(s, maxW)
    s = tostring(s or "")
    if not maxW or maxW <= 0 then return "" end
    if not CONFIG.ENABLE_CN_UI then
        if #s > maxW then
            return (maxW > 2) and (s:sub(1, maxW - 1) .. ".") or s:sub(1, maxW)
        end
        return s
    end
    if utf8Width(s) <= maxW then return s end
    local out = {}
    local w = 0
    local limit = (maxW > 2) and (maxW - 1) or maxW
    local i = 1
    local cnW = CONFIG.CN_CHAR_WIDTH or 2
    while true do
        local b = s:byte(i)
        if not b then break end
        local step = (b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4))
        local cw = (b < 128) and 1 or cnW
        if w + cw > limit then break end
        table.insert(out, s:sub(i, i + step - 1))
        w = w + cw
        i = i + step
    end
    if maxW > 2 then table.insert(out, ".") end
    return table.concat(out)
end

-- [2. Material You 莫奈动态调色板（高对比精调版）]
local THEMES = {
    {
        name = "Sage",
        cn   = "鼠尾草",
        palette = {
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
        name = "Lavender",
        cn   = "薰衣草",
        palette = {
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
        name = "Ocean",
        cn   = "晴空蓝",
        palette = {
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
    {
        name = "Brass",
        cn   = "黄铜黑",
        palette = {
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
    }
}

local CATEGORIES = {
    { id = "all",   short = "All", cn = "全" },
    { id = "depot", short = "Dep", cn = "台", kinds = { press = true, deploy = true, spout = true } },
    { id = "basin", short = "Bsn", cn = "盆", kinds = { mix = true, compact = true } },
    { id = "fan",   short = "Fan", cn = "风", kinds = { wash = true, smelt = true, smoke = true, haunt = true } },
    { id = "mill",  short = "Mil", cn = "锯", kinds = { crush = true, saw = true } },
    { id = "seq",   short = "Seq", cn = "序", kinds = { sequence = true, craft = true } },
}

local KIND_META = {
    press    = { tag = "PRS", bg = colors.orange,    fg = colors.black },
    deploy   = { tag = "DPL", bg = colors.yellow,    fg = colors.black },
    spout    = { tag = "SPT", bg = colors.cyan,      fg = colors.black },
    mix      = { tag = "MIX", bg = colors.lightBlue, fg = colors.black },
    compact  = { tag = "CMP", bg = colors.orange,    fg = colors.black },
    wash     = { tag = "WSH", bg = colors.cyan,      fg = colors.black },
    smelt    = { tag = "SML", bg = colors.red,       fg = colors.white },
    smoke    = { tag = "SMK", bg = colors.orange,    fg = colors.black },
    haunt    = { tag = "HNT", bg = colors.magenta,   fg = colors.black },
    crush    = { tag = "CRS", bg = colors.purple,    fg = colors.white },
    saw      = { tag = "SAW", bg = colors.lime,      fg = colors.black },
    sequence = { tag = "SEQ", bg = colors.purple,    fg = colors.white },
    craft    = { tag = "CRF", bg = colors.yellow,    fg = colors.black },
}

local PLAY_MODES    = { "ALL", "ONE", "RND" }
local SPEED_PRESETS = { 0.75, 0.85, 1.0, 1.25, 1.5, 2.0 }
local PLAY_MODES_CN = { "列表", "单曲", "随机" }

-- [3. 双频道无线调制解调器]
local modem = nil
local localSpeaker = nil
local rxDecoder = dfpwm and dfpwm.make_decoder() or nil

local function findModem()
    modem = nil
    localSpeaker = peripheral.find("speaker")
    if peripheral.getType("back") == "modem" then
        local m = peripheral.wrap("back")
        if m and m.isWireless and m.isWireless() then modem = m end
    end
    if not modem then
        for _, name in ipairs(peripheral.getNames()) do
            if peripheral.getType(name) == "modem" then
                local m = peripheral.wrap(name)
                if m and m.isWireless and m.isWireless() then modem = m break end
            end
        end
    end
    if modem then
        pcall(modem.open, CONFIG.FACTORY_CHANNEL)
        pcall(modem.open, CONFIG.MUSIC_CHANNEL)
        pcall(modem.open, CONFIG.DRONE_CHANNEL)
    end
    return modem ~= nil
end

local function sendFactoryCmd(action, extra)
    if not modem then return false end
    local pkt = extra or {}
    pkt.kind = "factory_cmd"
    pkt.action = action
    pkt.ch = CONFIG.FACTORY_CHANNEL
    return pcall(modem.transmit, CONFIG.FACTORY_CHANNEL, CONFIG.FACTORY_CHANNEL, pkt)
end

local function sendMusicCmd(action, arg)
    if not modem then return false end
    local pkt = { kind = "cmd", action = action, arg = arg, ch = CONFIG.MUSIC_CHANNEL }
    return pcall(modem.transmit, CONFIG.MUSIC_CHANNEL, CONFIG.MUSIC_CHANNEL, pkt)
end

local function sendDroneCmd(action, extra)
    if not modem then return false end
    local pkt = extra or {}
    pkt.kind = "drone_cmd"
    pkt.action = action
    pkt.ch = CONFIG.DRONE_CHANNEL
    return pcall(modem.transmit, CONFIG.DRONE_CHANNEL, CONFIG.DRONE_CHANNEL, pkt)
end

-- [4. 全局手机 OS 状态（同时保存工厂与音乐两套实时数据）]
local osState = {
    running  = true,
    drone    = {
        lastSeen = -999,
        subTab   = "hud",  -- "hud" (雷达仪表台) | "xyz" (大按钮坐标与航点台)
        stepSize = 10,     -- 当前坐标步进：1 / 5 / 10 / 50
        wp1      = nil,    -- 快捷航点 P1 { x, y, z }
        wp2      = nil,    -- 快捷航点 P2 { x, y, z }
        armed    = false,
        mode     = "GOTO",
        locked   = false,
        x = 0, y = 0, z = 0,
        tx = 0, ty = 0, tz = 0,
        vy = 0, tilt = 0, hdg = 0, hz = 0, mass = 0, trim = 0,
        status = "OFFLINE",
    },
    app      = "home", -- "home" | "factory" | "cart" | "music" | "settings"
    themeIdx = 4, -- 默认黄铜黑 (Brass)
    spin     = 0,
    toast    = "",
    toastUntil = 0,
    gem        = { pokeUntil = 0, quipIdx = 0, manual = false },
    buttons  = {},

    -- 工厂 App 状态
    fac = {
        subTab        = "list", -- "list" | "live"
        synced        = false,
        category      = "all",
        modFilter     = "fav",   -- "fav"(默认仅显示收藏) | "all" | "<modid>"
        subCat        = nil,     -- 二级菜单子分类
        dirLevel      = "fav",   -- "fav" | "mods" | "subcats" | "items"
        vaultDirLevel = "items", -- "items" | "mods" | "subcats" 
        search        = "",
        searching     = false,
        favs          = {},
        page          = 1,
        cartPage      = 1,
        selectedIdx   = 1,
        qty           = CONFIG.DEFAULT_QTY,
        hostMode      = "menu",
        outputDest    = "storage",
        hasChest      = false,
        storages      = 0,
        tanks         = 0,
        recipes       = {},
        cart          = {},
        cartActive    = false,
        cartOrderIdx  = 0,
        cartOrderTot  = 0,
        runGoal       = 0,
        runCount      = 0,
        runCountMode  = "stock",
        status        = "Idle",
        mainTask      = "-",
        subTask       = "-",
        progress      = "Idle",
        success       = 0,
        fail          = 0,
        currentBatch  = 1,
        elapsedSec    = 0,
        stopRequested = false,
        logs          = {},
        vaultItems    = {},
        vaultFavs     = {},
        vaultRecent   = {},
        vaultUsed     = 0,
        vaultTotal    = 0,
        vaultSearch   = "",
        vaultSearching = false,
        vaultSubView  = "items", -- "items" | "kits"
        vaultModFilter = "all",
        vaultSubCat    = nil,
        vaultTopHogs  = false,
        vaultPage     = 1,
        vaultSelId    = nil,
        vaultQty      = 64,
        kitList       = {},
        kitSelIdx     = 1,
        fluidList     = {},
        fluidPage     = 1,
        kinetic       = { hasAny = false, maxPct = 0, over = false, mainRpm = nil, mainRaw = nil, stressList = {}, speedList = {}, ctrlList = {} },
        fluidSubTab   = "fluids", -- "fluids" | "kinetic"
        kinPage       = 1,
        lowStock      = {},
        history       = {}
    },

    -- 音乐 App 状态
    mus = {
        subTab      = "player", -- "player" | "queue"
        synced      = false,
        songs       = {},
        selectedIdx = 1,
        playingIdx  = 1,
        page        = 1,
        playing     = false,
        paused      = false,
        volume      = 1.5,
        modeIdx     = 1,
        speedIdx    = 3,
        speed       = 1.0,
        status      = "Ready",
        nowTitle    = "-",
        localAudio  = true, -- 若 Pad 装有扬声器，是否直接随身播放主机发来的音频流
        folders     = { "ALL" },
        folderFilter = "ALL",
        posBytes    = 0,
        totalBytes  = 0,
        draggingSeek = false,
        dragRatio   = 0,
        dragBar     = nil,
        draggingVol = false,
        dragVolBar  = nil
    }
}

local function isDroneOnline()
    return osState.drone and (os.clock() - (osState.drone.lastSeen or -999)) <= CONFIG.DRONE_TIMEOUT
end

local function setToast(msg, dur)
    osState.toast = msg or ""
    osState.toastUntil = os.clock() + (dur or 2.2)
end

-- [5. 调色板与双缓冲]
local function applyPaletteTo(target)
    if not target or not target.isColor or not target.isColor() or not target.setPaletteColor then return end
    local pal = THEMES[osState.themeIdx].palette
    for col, hex in pairs(pal) do
        pcall(target.setPaletteColor, col, hex)
    end
end

local function applyPalette()
    if term.native then applyPaletteTo(term.native()) end
    applyPaletteTo(term.current())
    if bufWin then applyPaletteTo(bufWin) end
end

local function restorePalette()
    local cur = term.current()
    if not cur or not cur.isColor or not cur.isColor() or not cur.setPaletteColor or not cur.nativePaletteColor then return end
    local allCols = {
        colors.white, colors.orange, colors.magenta, colors.lightBlue,
        colors.yellow, colors.lime, colors.pink, colors.gray,
        colors.lightGray, colors.cyan, colors.purple, colors.blue,
        colors.brown, colors.green, colors.red, colors.black
    }
    for _, col in ipairs(allCols) do
        pcall(function() cur.setPaletteColor(col, cur.nativePaletteColor(col)) end)
    end
end

local bufWin = nil
local bufW, bufH = 0, 0

local function getCanvas()
    local parent = term.current()
    local w, h = parent.getSize()
    if window and window.create then
        if not bufWin or bufW ~= w or bufH ~= h then
            bufWin = window.create(parent, 1, 1, w, h, false)
            bufW, bufH = w, h
        end
        return bufWin, w, h, true
    end
    return parent, w, h, false
end

-- [6. 绘图基础原语]
local function fillRect(win, x, y, w, h, bg)
    if w <= 0 or h <= 0 then return end
    win.setBackgroundColor(bg)
    local blank = string.rep(" ", w)
    for row = y, y + h - 1 do
        win.setCursorPos(x, row)
        win.write(blank)
    end
end

local function drawText(win, x, y, txt, fg, bg, maxW)
    if maxW and maxW <= 0 then return end
    win.setCursorPos(x, y)
    if bg then win.setBackgroundColor(bg) end
    if fg then win.setTextColor(fg) end
    local s = maxW and utf8Truncate(txt, maxW) or tostring(txt or "")
    win.write(s)
end

local function drawPill(win, id, x, y, w, label, bg, fg, h)
    h = h or 1
    if w <= 0 or h <= 0 then return end
    fillRect(win, x, y, w, h, bg)
    local textY = y + math.floor((h - 1) / 2)
    local s = utf8Truncate(label, w)
    local visW = utf8Width(s)
    local lp = math.floor(math.max(0, w - visW) / 2)
    win.setCursorPos(x + lp, textY)
    win.setBackgroundColor(bg)
    win.setTextColor(fg)
    win.write(s)
    if id then
        table.insert(osState.buttons, { id = id, x1 = x, y1 = y, x2 = x + w - 1, y2 = y + h - 1 })
    end
end

local function formatDuration(sec)
    sec = math.max(0, math.floor(sec or 0))
    return string.format("%02d:%02d", math.floor(sec / 60), sec % 60)
end

local function getWorldTimeStr()
    local ok, t = pcall(textutils.formatTime, os.time(), true)
    if ok and t then
        if #t == 4 then t = "0" .. t end
        return t
    end
    return "12:00"
end

local function isChestOut()
    return osState.fac.outputDest == "chest" and osState.fac.hasChest
end

local function getPadRecipeMod(rec)
    if not rec then return "minecraft" end
    if rec.mod and rec.mod ~= "" then return tostring(rec.mod):lower() end
    local out = tostring(rec.output or "")
    local ns = out:match("^([^:]+):")
    return (ns and ns ~= "") and ns:lower() or "minecraft"
end

local function getPadModLabel(modId)
    if modId == "fav" then return tr("*Fav", "★藏") end
    if modId == "all" then return tr("All", "全部") end
    local low = tostring(modId or ""):lower()
    if CONFIG.ENABLE_CN_UI and osState and osState.fac and type(osState.fac.modLabels) == "table" and osState.fac.modLabels[low] then
        return osState.fac.modLabels[low]
    end
    local cnMap = {
        minecraft              = "原版",
        create                 = "机械",
        createaddition         = "新纪",
        createdieselgenerators = "柴油",
        farmersdelight         = "农夫",
        farm_and_charm         = "农庄",
        kaleidoscope_cookery   = "森罗",
        aeronautics            = "航空",
        create_aeronautics     = "航空",
        computercraft          = "电脑",
        sophisticatedstorage   = "精妙",
        storagedrawers         = "抽屉",
    }
    local enMap = {
        minecraft          = "MC",
        create             = "Cre",
        createaddition     = "CA",
        farmersdelight     = "FD",
        aeronautics        = "Aero",
        create_aeronautics = "Aero",
    }
    if CONFIG.ENABLE_CN_UI and cnMap[low] then return cnMap[low] end
    if enMap[low] then return enMap[low] end
    local pretty = low:sub(1, 1):upper() .. low:sub(2)
    return (#pretty > 5) and pretty:sub(1, 5) or pretty
end

local function getPadSubLabel(subId)
    local map = {
        __ALL__ = { en = "All in Group", cn = "全部展开" },
        tech    = { en = "Redstone/Tech", cn = "红石与机械" },
        tools   = { en = "Tools & Gear",  cn = "工具与装备" },
        build   = { en = "Building",      cn = "建筑与石木" },
        decor   = { en = "Functional",    cn = "功能与装饰" },
        mat     = { en = "Ores & Mat",    cn = "矿物与材料" },
        food    = { en = "Food & Cook",   cn = "食物与烹饪" },
        misc    = { en = "Other Items",   cn = "其他物品" },
    }
    local m = map[subId]
    return m and tr(m.en, m.cn) or tostring(subId or "-")
end

local function getPadRecipeMods()
    local seen, mods = {}, {}
    for _, rec in ipairs(osState.fac.recipes) do
        local m = getPadRecipeMod(rec)
        if not seen[m] then seen[m] = true table.insert(mods, m) end
    end
    table.sort(mods, function(a, b)
        if a == "create" then return true end
        if b == "create" then return false end
        if a == "minecraft" then return true end
        if b == "minecraft" then return false end
        return a < b
    end)
    local out = { "fav", "all" }
    for _, m in ipairs(mods) do table.insert(out, m) end
    return out
end

local function getPadRecipeModCounts()
    local fac = osState.fac
    local kinds = nil
    if fac.category ~= "all" then
        for _, c in ipairs(CATEGORIES) do
            if c.id == fac.category then kinds = c.kinds break end
        end
    end
    local counts, total = {}, 0
    for _, rec in ipairs(fac.recipes) do
        if (fac.category == "all") or (kinds and kinds[rec.kind]) then
            local m = getPadRecipeMod(rec)
            counts[m] = (counts[m] or 0) + 1
            total = total + 1
        end
    end
    local mods = {}
    for m, c in pairs(counts) do table.insert(mods, { id = m, count = c }) end
    table.sort(mods, function(a, b)
        if a.id == "create" then return true end
        if b.id == "create" then return false end
        if a.id == "minecraft" then return true end
        if b.id == "minecraft" then return false end
        return a.count > b.count
    end)
    local byId = {}
    for _, it in ipairs(osState.fac.vaultItems) do byId[it.id] = true end
    local favCnt, recCnt = 0, 0
    for id, v in pairs(osState.fac.vaultFavs or {}) do
        if v and byId[id] then favCnt = favCnt + 1 end
    end
    for _, id in ipairs(osState.fac.vaultRecent or {}) do
        if byId[id] then recCnt = recCnt + 1 end
    end
    local out = {
        { id = "__vfav__",    count = favCnt },
        { id = "__vrecent__", count = recCnt },
    }
    if total > 0 then table.insert(out, { id = "all", count = total }) end
    for _, e in ipairs(mods) do table.insert(out, e) end
    return out
end

local function getPadVaultModCounts()
    local counts, total = {}, 0
    for _, it in ipairs(osState.fac.vaultItems) do
        local m = it.mod or (it.id and it.id:match("^([^:]+):")) or "other"
        counts[m] = (counts[m] or 0) + 1
        total = total + 1
    end
    local mods = {}
    for m, c in pairs(counts) do table.insert(mods, { id = m, count = c }) end
    table.sort(mods, function(a, b)
        if a.count == b.count then return a.id < b.id end
        return a.count > b.count
    end)
    local out = {}
    if total > 0 then table.insert(out, { id = "all", count = total }) end
    for _, e in ipairs(mods) do table.insert(out, e) end
    return out
end

local function getPadSubFolders()
    local fac = osState.fac
    local kinds = nil
    if fac.category ~= "all" then
        for _, c in ipairs(CATEGORIES) do
            if c.id == fac.category then kinds = c.kinds break end
        end
    end
    local modF = fac.modFilter or "fav"
    local counts, total = {}, 0
    for _, rec in ipairs(fac.recipes) do
        local catOk = (fac.category == "all") or (kinds and kinds[rec.kind])
        local modOk = (modF == "all") or (getPadRecipeMod(rec) == modF)
        if catOk and modOk then
            local sc = rec.subcat or "misc"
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

local function getFilteredRecipes()
    local fac = osState.fac
    local kinds = nil
    if fac.category ~= "all" then
        for _, c in ipairs(CATEGORIES) do
            if c.id == fac.category then kinds = c.kinds break end
        end
    end
    local q = (fac.search or ""):lower()
    local modF = fac.modFilter or "fav"
    local favOut, normOut = {}, {}
    for i, rec in ipairs(fac.recipes) do
        local catOk = (fac.category == "all") or (kinds and kinds[rec.kind])
        local isFav = (fac.favs[rec.name] == true)
        local modOk = true
        if q == "" then
            if modF == "fav" then
                modOk = isFav
            elseif modF ~= "all" then
                modOk = (getPadRecipeMod(rec) == modF)
            end
        elseif modF ~= "all" and modF ~= "fav" then
            modOk = (getPadRecipeMod(rec) == modF)
        end
        local subOk = true
        if q == "" and modF ~= "fav" and fac.subCat and fac.subCat ~= "__ALL__" then
            subOk = ((rec.subcat or "misc") == fac.subCat)
        end
        if catOk and modOk and subOk then
            local matchOk = true
            if q ~= "" then
                local cn = recLabel(rec):lower()
                local en = (rec.name or ""):lower()
                local outId = (rec.output or ""):lower()
                local modId = getPadRecipeMod(rec)
                local tag = ((KIND_META[rec.kind] and KIND_META[rec.kind].tag) or ""):lower()
                matchOk = cn:find(q, 1, true) or en:find(q, 1, true) or outId:find(q, 1, true) or modId:find(q, 1, true) or tag:find(q, 1, true)
            end
            if matchOk then
                local e = { idx = i, rec = rec }
                if isFav then table.insert(favOut, e) else table.insert(normOut, e) end
            end
        end
    end
    for _, e in ipairs(normOut) do table.insert(favOut, e) end
    return favOut
end

local function getCartQty(recIdx)
    for _, item in ipairs(osState.fac.cart) do
        if item.recIdx == recIdx then return item.qty end
    end
    return 0
end

local function getCartTotals()
    local pcs = 0
    for _, item in ipairs(osState.fac.cart) do pcs = pcs + (item.qty or 0) end
    return #osState.fac.cart, pcs
end

-- [7. Android 顶部系统状态栏 & 底部系统导航栏]
local function drawStatusBar(win, w)
    fillRect(win, 1, 1, w, 1, colors.black)
    local clk = getWorldTimeStr()
    drawText(win, 2, 1, clk, colors.white, colors.black)

    -- 右侧系统状态图标：音乐播放中 / 工厂运行中 / 无线信号
    local rx = w - 1
    local sigTxt = modem and "5G" or "NO"
    drawText(win, rx - 1, 1, sigTxt, modem and colors.lime or colors.red, colors.black)
    rx = rx - 3

    if osState.fac.hostMode == "run" then
        drawText(win, rx, 1, ico("*", "⚙"), colors.cyan, colors.black)
        rx = rx - 2
    end
    if osState.mus.playing and not osState.mus.paused then
        drawText(win, rx, 1, "\14", colors.lime, colors.black)
    end
end

local function drawSystemNav(win, w, h)
    if osState.app == "home" then
        -- Pixel 桌面底部手势横条
        local barW = math.min(10, math.max(6, math.floor(w * 0.38)))
        local bx = math.floor((w - barW) / 2) + 1
        drawText(win, bx, h, string.rep("\140", barW), colors.brown, colors.black)
        return
    end

    -- 应用内 Android 三键胶囊导航栏：[ ◀ ]  [ ● 主页 ]  [ 快捷切应用 ]
    fillRect(win, 1, h, w, 1, colors.gray)
    local w1 = math.floor(w * 0.30)
    local w2 = math.floor(w * 0.38)
    local w3 = w - w1 - w2

    drawPill(win, "nav_home", 1,      h, w1, ico("<", "◀"), colors.gray, colors.white)
    drawPill(win, "nav_home", 1 + w1, h, w2, ico("O", "●") .. tr(" Home", " 主页"), colors.blue, colors.lime)

    if osState.app == "music" then
        drawPill(win, "open_factory", 1 + w1 + w2, h, w3, ico("*", "⚙") .. tr(" Fac", " 工厂"), colors.gray, colors.cyan)
    else
        drawPill(win, "open_music",   1 + w1 + w2, h, w3, "\14" .. tr(" Mus", " 音乐"), colors.gray, colors.yellow)
    end
end

-- [8. 桌面：Pixel Launcher 主屏幕 (Home)]
local function renderHome(win, w, h)
    local fac = osState.fac
    local mus = osState.mus

    -- 1. Pixel At-a-Glance 时钟与工厂一眼概览（第 2..4 行）
    local dayNum = os.day and os.day() or 1
    local glanceTop = string.format("%s %d  %s", tr("Day", "第"), dayNum, CONFIG.ENABLE_CN_UI and "天" or "")
    local gemW = 9
    if isDroneOnline() then
        local dr = osState.drone
        local drW = 7
        drawText(win, 2, 2, glanceTop, colors.brown, colors.black, math.max(4, w - gemW - drW - 3))
        drawPill(win, "open_drone", w - gemW - drW - 1, 2, drW,
            tr("> FLY", "✈飞控"), dr.armed and colors.lime or colors.blue, dr.armed and colors.black or colors.cyan)
    else
        drawText(win, 2, 2, glanceTop, colors.brown, colors.black, w - 12)
    end
    drawPill(win, "open_gemini", w - gemW, 2, gemW, ico("*", "✦") .. " Gemini", colors.purple, colors.white)

    local facSummary = ""
    local facCol = colors.lime
    if not fac.synced then
        facSummary = tr("Factory: Connecting...", "工厂: 等待主机连接...")
        facCol = colors.orange
    elseif fac.hostMode == "run" then
        local pct = (fac.runGoal > 0) and string.format("%d%%", math.floor(math.min(1, fac.runCount / fac.runGoal) * 100)) or "INF"
        facSummary = string.format("%s %s %s", ico("*", "◆"), recLabel(fac.mainTask), pct)
        facCol = colors.cyan
    else
        facSummary = string.format("%s %s  %s:%d", ico("*", "✓"), tr("Factory Ready", "工厂待机就绪"), tr("Cart", "车"), #fac.cart)
        facCol = colors.lime
    end
    drawText(win, 2, 3, facSummary, facCol, colors.black, w - 2)
    table.insert(osState.buttons, { id = fac.hostMode == "run" and "open_factory_live" or "open_factory", x1 = 2, y1 = 3, x2 = w - 1, y2 = 3 })

    -- 第 4 行：低库存下矿提醒（优先）或机械动力应力/转速概览
    local lowList = fac.lowStock or {}
    if #lowList > 0 then
        local first = lowList[1]
        local extra = (#lowList > 1) and (" +" .. tostring(#lowList - 1)) or ""
        local aStr = string.format("!%s:%s %d/%d%s", tr("Mine", "缺矿"), first.name or first.id, first.have or 0, first.min or 0, extra)
        drawText(win, 2, 4, aStr, colors.orange, colors.black, w - 2)
        table.insert(osState.buttons, { id = "open_vault", x1 = 2, y1 = 4, x2 = w - 1, y2 = 4 })
    elseif fac.kinetic and fac.kinetic.hasAny then
        local kin = fac.kinetic
        local showRpm = (kin.mainRaw ~= nil) and kin.mainRaw or kin.mainRpm
        local kCol = (kin.over or (kin.maxPct or 0) >= 85) and colors.red or (((kin.maxPct or 0) >= 70 or (showRpm and showRpm < 0)) and colors.orange or colors.cyan)
        local rTxt = (showRpm ~= nil) and (" " .. tostring(showRpm) .. "RPM") or ""
        drawText(win, 2, 4, string.format("%s SU:%s%s", ico("*", "◆"), kin.over and "OVER!" or (tostring(kin.maxPct or 0) .. "%"), rTxt), kCol, colors.black, w - 2)
        table.insert(osState.buttons, { id = "open_kinetic", x1 = 2, y1 = 4, x2 = w - 1, y2 = 4 })
    end

    -- 2. 桌面 Pixel 音乐快捷播放小组件（第 5..8 行）
    local mw = w - 2
    fillRect(win, 2, 5, mw, 4, colors.gray)
    local isPlayNow = (mus.playing and not mus.paused)
    local musBadge = mus.synced and (isPlayNow and tr("PLAYING", "播放中") or tr("MUSIC", "音乐")) or tr("OFFLINE", "未连")
    drawText(win, 3, 5, "\14 " .. musBadge, isPlayNow and colors.lime or colors.brown, colors.gray, mw - 2)
    local songTxt = mus.playing and (mus.nowTitle ~= "-" and mus.nowTitle or "Playing") or (mus.synced and tr("Tap play to listen", "点击播放开始听歌") or tr("Music host offline", "点唱机未连接"))
    drawText(win, 3, 6, songTxt, mus.playing and colors.yellow or colors.white, colors.gray, mw - 2)
    table.insert(osState.buttons, { id = "open_music", x1 = 2, y1 = 5, x2 = w - 1, y2 = 6 })

    -- 小组件内嵌播放控制键（无需打开 App 就能切歌/暂停！）
    local bw = math.floor((mw - 5) / 4)
    local bx = 3
    drawPill(win, "m_prev",   bx,                7, bw, "|<", colors.lightGray, colors.white)
    drawPill(win, "m_toggle", bx + bw + 1,       7, bw + 2, isPlayNow and "||" or ico(">", "▶"),
        isPlayNow and colors.orange or colors.lime, colors.black)
    drawPill(win, "m_next",   bx + (bw + 1)*2+2, 7, bw, ">|", colors.lightGray, colors.white)
    drawPill(win, "m_stop",   w - 4,             7, 3,  ico("S", "■"), colors.lightGray, colors.pink)

    -- 3. 3x2 Pixel 应用图标桌面网格（第 10..18 行，6 个完整 App）
    local tileW = math.floor((w - 3) / 2)
    local col1X = 2
    local col2X = 2 + tileW + 1
    local tileW2 = w - col2X

    local function drawAppTile(id, x, y, tw, bg, titleCol, title, sub, subCol)
        fillRect(win, x, y, tw, 2, bg)
        drawText(win, x + 1, y,     title, titleCol, bg, tw - 2)
        drawText(win, x + 1, y + 1, sub,   subCol or colors.brown, bg, tw - 2)
        table.insert(osState.buttons, { id = id, x1 = x, y1 = y, x2 = x + tw - 1, y2 = y + 1 })
    end

    local facSub = (fac.hostMode == "run") and tr("Running!", "生产中!") or string.format("%d %s", #fac.recipes, tr("rec", "配方"))
    drawAppTile("open_factory", col1X, 10, tileW, colors.blue, colors.lime,
        ico("*", "⚙") .. tr(" Factory", " 工厂"), facSub, fac.hostMode == "run" and colors.yellow or colors.white)

    local cOrd, cPcs = getCartTotals()
    local cartSub = (cOrd > 0) and string.format("%d (%dp)", cOrd, cPcs) or tr("Empty", "空")
    drawAppTile("open_cart", col2X, 10, tileW2, cOrd > 0 and colors.purple or colors.gray, colors.white,
        tr("+ Cart", "+ 购物车"), cartSub, cOrd > 0 and colors.yellow or colors.brown)

    drawAppTile("open_vault", col1X, 13, tileW, colors.gray, colors.yellow,
        ico("#", "▤") .. tr(" Vault", " 仓库"), string.format("%d %s", #fac.vaultItems, tr("itm", "种")), colors.cyan)

    drawAppTile("open_fluids", col2X, 13, tileW2, colors.gray, colors.cyan,
        ico("~", "◈") .. tr(" Fluid", " 流体"), string.format("%d %s", #fac.fluidList, tr("tnk", "种")), colors.lime)

    local musSub = isPlayNow and tr("Playing", "播放中") or string.format("%d %s", #mus.songs, tr("trks", "首"))
    drawAppTile("open_music", col1X, 16, tileW, colors.gray, colors.lime,
        "\14" .. tr(" Music", " 音乐"), musSub, isPlayNow and colors.lime or colors.brown)

    local themeObj = THEMES[osState.themeIdx]
    drawAppTile("open_settings", col2X, 16, tileW2, colors.lightGray, colors.yellow,
        ico("+", "✦") .. tr(" Setup", " 设置"), CONFIG.ENABLE_CN_UI and themeObj.cn or themeObj.name, colors.white)

    -- 4. 底部短暂 Toast 提示
    if osState.toast ~= "" and os.clock() < osState.toastUntil then
        drawText(win, 2, h - 1, "\7 " .. osState.toast, colors.lime, colors.black, w - 2)
    end
end

-- [9. 应用 1：工厂 App（配方列表 / 实时监控 双子页）]
local function renderFactoryApp(win, w, h)
    local fac = osState.fac

    -- 顶部应用子标签栏（第 2 行）
    fillRect(win, 1, 2, w, 1, colors.gray)
    local isList = (fac.subTab == "list")
    drawPill(win, "f_sub_list", 1,  2, 8, tr("Recipes", "配方"), isList and colors.lime or colors.gray, isList and colors.black or colors.brown)
    drawPill(win, "f_sub_live", 9,  2, 8, fac.hostMode == "run" and (ico("*", "◆") .. tr("Run", "运行")) or tr("Live", "监控"),
        (not isList) and colors.lime or colors.gray, (not isList) and colors.black or (fac.hostMode == "run" and colors.cyan or colors.brown))
    drawPill(win, "f_toggle_dest", 18, 2, 5, isChestOut() and tr("CHS", "箱") or tr("STR", "仓"),
        isChestOut() and colors.orange or colors.cyan, colors.black)
    drawPill(win, "sync_all", 24, 2, w - 23, ico("R", "↻"), colors.lightGray, colors.white)

    if fac.subTab == "live" then
        -- ----- 实时监控子页 -----
        local running = (fac.hostMode == "run")
        if not running then
            fillRect(win, 2, 5, w - 2, 5, colors.gray)
            drawText(win, 3, 6, fac.synced and tr("Factory Standing By", "工厂已就绪待机") or tr("Connecting Host...", "正在连接工厂主机..."), colors.yellow, colors.gray, w - 4)
            drawText(win, 3, 8, string.format("%s:%d  %s:%d", tr("Vlt", "仓库"), fac.storages, tr("Tnk", "储罐"), fac.tanks), colors.brown, colors.gray, w - 4)
            local kin = fac.kinetic
            if kin and kin.hasAny then
                local kPct = math.min(100, kin.maxPct or 0)
                local showRpm = (kin.mainRaw ~= nil) and kin.mainRaw or kin.mainRpm
                local kCol = (kin.over or kPct >= 85) and colors.red or ((kPct >= 70 or (showRpm and showRpm < 0)) and colors.orange or colors.lime)
                local rTxt = (showRpm ~= nil) and (" " .. tostring(showRpm) .. "RPM") or ""
                drawText(win, 3, 9, string.format("SU:%s%s", kin.over and "OVER!" or (kPct .. "%"), rTxt), kCol, colors.gray, w - 4)
                local bw = w - 4
                fillRect(win, 3, 10, bw, 1, colors.black)
                local fw = math.floor((kPct / 100) * bw + 0.4)
                if (kin.totalStress or 0) > 0 and fw == 0 then fw = 1 end
                if fw > 0 then fillRect(win, 3, 10, math.min(bw, fw), 1, kCol) end
                table.insert(osState.buttons, { id = "open_kinetic", x1 = 2, y1 = 9, x2 = w - 1, y2 = 10 })
            end
            drawPill(win, "f_sub_list", 2, 12, w - 2, tr("Browse Recipes", "去选择配方"), colors.blue, colors.lime)
            local hList = fac.history or {}
            if #hList > 0 and h >= 16 then
                drawText(win, 2, 14, tr("Recent Jobs:", "最近生产记录:"), colors.brown, colors.black, w - 2)
                for i = 1, math.min(#hList, h - 16) do
                    local it = hList[i]
                    local ry = 14 + i
                    local tag = (it.src == "auto") and "A" or ((it.src == "cart") and "C" or "M")
                    local rStr = "x" .. tostring(it.qty or 0)
                    local col = (it.result == "ok") and colors.lime or colors.orange
                    drawText(win, 2, ry, "[" .. tag .. "]" .. (it.name or "-"), colors.white, colors.black, w - #rStr - 3)
                    drawText(win, w - #rStr, ry, rStr, col, colors.black)
                end
            end
            return
        end

        fillRect(win, 2, 4, w - 2, 4, colors.gray)
        local ordTag = fac.cartActive and string.format("[%d/%d] ", fac.cartOrderIdx, fac.cartOrderTot) or ""
        drawText(win, 3, 4, ordTag .. recLabel(fac.mainTask), colors.yellow, colors.gray, w - 9)
        drawText(win, w - 6, 4, formatDuration(fac.elapsedSec), colors.brown, colors.gray)

        local tgt = fac.runGoal
        local ratio = (tgt > 0) and math.min(1, math.max(0, fac.runCount / tgt)) or 0
        local barW = w - 4
        fillRect(win, 3, 5, barW, 1, colors.lightGray)
        if tgt > 0 then
            local fw = math.floor(barW * ratio + 0.5)
            if fw > 0 then fillRect(win, 3, 5, fw, 1, ratio >= 1 and colors.cyan or colors.lime) end
        else
            local seg = math.max(3, math.floor(barW / 4))
            local off = (osState.spin * 2) % math.max(1, barW - seg + 1)
            fillRect(win, 3 + off, 5, seg, 1, colors.purple)
        end

        local cntLbl = (fac.runCountMode == "crafted") and tr("Done", "已产") or tr("Stk", "库存")
        drawText(win, 3, 6, string.format("%s:%d/%s", cntLbl, fac.runCount, tgt == 0 and tr("Inf", "无限") or tostring(tgt)), colors.white, colors.gray)
        local pct = (tgt > 0) and string.format("%d%%", math.floor(ratio * 100)) or "INF"
        drawText(win, w - #pct - 1, 6, pct, colors.lime, colors.gray)

        drawText(win, 3, 7, string.format("%s:%d  %s:%d  x%d", tr("OK", "成"), fac.success, tr("Fail", "败"), fac.fail, fac.currentBatch), colors.brown, colors.gray, w - 4)

        fillRect(win, 2, 9, w - 2, 6, colors.gray)
        local stDisp = CONFIG.ENABLE_CN_UI and translateStatusCn(fac.status) or fac.status
        drawText(win, 3, 9,  tr("Sts: ", "状态:") .. stDisp, colors.lime, colors.gray, w - 4)
        drawText(win, 3, 10, tr("Sub: ", "子项:") .. fac.subTask, colors.yellow, colors.gray, w - 4)
        drawText(win, 3, 11, tr("Stp: ", "步骤:") .. fac.progress, colors.cyan, colors.gray, w - 4)
        if fac.logs[1] then
            drawText(win, 3, 12, string.rep("\140", w - 4), colors.lightGray, colors.gray)
            for i = 1, math.min(#fac.logs, 2) do
                drawText(win, 3, 12 + i, fac.logs[i].ts .. " " .. fac.logs[i].msg, colors.brown, colors.gray, w - 4)
            end
        end

        drawPill(win, "f_stop", 2, h - 2, w - 2,
            fac.stopRequested and tr("STOPPING...", "正在安全停机...") or (ico("", "■ ") .. tr("STOP FACTORY", "急停工厂")),
            fac.stopRequested and colors.orange or colors.red,
            fac.stopRequested and colors.black or colors.white)
        return
    end

    -- ----- 配方列表子页 -----
    fillRect(win, 1, 3, w, 1, colors.black)
    local tx = 1
    for _, cat in ipairs(CATEGORIES) do
        local act = (fac.category == cat.id)
        local lbl = CONFIG.ENABLE_CN_UI and cat.cn or cat.short
        local lw = math.max(3, utf8Width(lbl))
        if tx + lw - 1 <= w then
            drawPill(win, "f_cat_" .. cat.id, tx, 3, lw, lbl,
                act and colors.lime or colors.gray,
                act and colors.black or colors.brown)
            tx = tx + lw + 1
        end
    end

    -- 搜索栏 + ★ 置顶按钮（第 4 行）
    local selRecPre = fac.recipes[fac.selectedIdx]
    local isFavSel = selRecPre and (fac.favs[selRecPre.name] == true)
    local hasQ = (fac.search ~= "")
    local sbW = w - (hasQ and 7 or 4)
    local sbBg = fac.searching and colors.blue or colors.gray
    local sbTxt = hasQ
        and (fac.search .. (fac.searching and "_" or ""))
        or (fac.searching and tr("Type..._", "输关键词..._") or (ico("/", "⌕ ") .. tr("Search", "搜配方")))
    drawPill(win, "f_focus_search", 1, 4, sbW, sbTxt, sbBg, hasQ and colors.white or (fac.searching and colors.yellow or colors.brown))
    if hasQ then
        drawPill(win, "f_clear_search", sbW + 2, 4, 2, "X", colors.red, colors.white)
    end
    drawPill(win, "f_fav", w - 2, 4, 3, isFavSel and ico("*", "★") or ico("+", "☆"),
        isFavSel and colors.yellow or colors.lightGray, isFavSel and colors.black or colors.white)

    -- 第 5 行：竖排目录导航条（[★收藏] [目录] + 当前路径面包屑）
    local navBarY = 5
    fillRect(win, 1, navBarY, w, 1, colors.black)
    local dl = fac.dirLevel or "fav"
    local isFavView = (dl == "fav")
    local favW = utf8Width(tr("*Fav", "★藏")) + 1
    local dirW = utf8Width(tr("Dirs", "目录")) + 1
    drawPill(win, "f_dir_fav", 1, navBarY, favW, tr("*Fav", "★藏"),
        isFavView and colors.yellow or colors.gray, isFavView and colors.black or colors.white)
    drawPill(win, "f_open_dirs", 1 + favW + 1, navBarY, dirW, tr("Dirs", "目录"),
        (not isFavView) and colors.lime or colors.gray, (not isFavView) and colors.black or colors.white)
    local pathX = 1 + favW + dirW + 2
    if pathX <= w then
        local pathTxt = isFavView and tr("Favorites", "我的收藏")
            or (dl == "mods" and tr("Pick Mod", "选择模组")
            or (dl == "subcats" and getPadModLabel(fac.modFilter)
            or (getPadModLabel(fac.modFilter) .. ">" .. getPadSubLabel(fac.subCat))))
        drawText(win, pathX, navBarY, pathTxt, colors.cyan, colors.black, w - pathX + 1)
    end

    local listTop = 6
    local listRows = math.max(3, h - 13)
    local showMods = fac.synced and (#fac.recipes > 0) and (not hasQ) and (dl == "mods")
    local showSubs = fac.synced and (#fac.recipes > 0) and (not hasQ) and (dl == "subcats")
    local filtered = getFilteredRecipes()
    local selFound = false
    for _, e in ipairs(filtered) do if e.idx == fac.selectedIdx then selFound = true break end end
    if not selFound and #filtered > 0 then fac.selectedIdx = filtered[1].idx end

    local drawTop = listTop
    local drawRows = listRows
    if fac.synced and (not hasQ) and (dl == "subcats" or dl == "items") then
        fillRect(win, 1, drawTop, w, 1, colors.lightGray)
        local backId = (dl == "subcats") and "f_open_dirs" or "f_dir_back_subs"
        local backLbl = (dl == "subcats") and tr("<Mods", "<模组") or tr("<Dirs", "<分类")
        local bw = utf8Width(backLbl)
        drawPill(win, backId, 1, drawTop, bw, backLbl, colors.blue, colors.white)
        local crumb = (dl == "subcats") and getPadModLabel(fac.modFilter) or getPadSubLabel(fac.subCat)
        drawText(win, bw + 2, drawTop, crumb, colors.yellow, colors.lightGray, w - bw - 1)
        drawTop = drawTop + 1
        drawRows = math.max(2, drawRows - 1)
    end

    local totalPages = 1
    fillRect(win, 1, drawTop, w, drawRows, colors.gray)
    if not fac.synced or #fac.recipes == 0 then
        drawText(win, 2, drawTop + 1, tr("Linking CH:", "连接工厂:") .. CONFIG.FACTORY_CHANNEL, colors.yellow, colors.gray, w - 2)
    elseif showMods then
        local mFolders = getPadRecipeModCounts()
        totalPages = math.max(1, math.ceil(math.max(1, #mFolders) / drawRows))
        if fac.page > totalPages then fac.page = totalPages end
        if fac.page < 1 then fac.page = 1 end
        local sP = (fac.page - 1) * drawRows + 1
        local eP = math.min(#mFolders, sP + drawRows - 1)
        for p = sP, eP do
            local mf = mFolders[p]
            local rowY = drawTop + (p - sP)
            local isAllM = (mf.id == "all")
            local rowBg = isAllM and colors.lightGray or colors.gray
            fillRect(win, 1, rowY, w, 1, rowBg)
            drawText(win, 1, rowY, isAllM and ico("*", "◆") or ico(">", "▸"), isAllM and colors.lime or colors.yellow, rowBg)
            local cStr = string.format("(%d)", mf.count)
            drawText(win, 3, rowY, getPadModLabel(mf.id), isAllM and colors.lime or colors.white, rowBg, w - #cStr - 3)
            drawText(win, w - #cStr + 1, rowY, cStr, colors.cyan, rowBg)
            table.insert(osState.buttons, { id = "f_pick_mod_" .. mf.id, x1 = 1, y1 = rowY, x2 = w, y2 = rowY })
        end
    elseif showSubs then
        local folders = getPadSubFolders()
        totalPages = math.max(1, math.ceil(math.max(1, #folders) / drawRows))
        if fac.page > totalPages then fac.page = totalPages end
        if fac.page < 1 then fac.page = 1 end
        local fStart = (fac.page - 1) * drawRows + 1
        local fEnd = math.min(#folders, fStart + drawRows - 1)
        for fpos = fStart, fEnd do
            local fd = folders[fpos]
            local rowY = drawTop + (fpos - fStart)
            local isAllDir = (fd.id == "__ALL__")
            local rowBg = isAllDir and colors.lightGray or colors.gray
            fillRect(win, 1, rowY, w, 1, rowBg)
            drawText(win, 1, rowY, isAllDir and ico("*", "◆") or ico(">", "▸"), isAllDir and colors.lime or colors.yellow, rowBg)
            local cStr = string.format("(%d)", fd.count)
            drawText(win, 3, rowY, getPadSubLabel(fd.id), isAllDir and colors.lime or colors.white, rowBg, w - #cStr - 3)
            drawText(win, w - #cStr + 1, rowY, cStr, colors.cyan, rowBg)
            table.insert(osState.buttons, { id = "f_sub_" .. fd.id, x1 = 1, y1 = rowY, x2 = w, y2 = rowY })
        end
    elseif #filtered == 0 then
        if isFavView and not hasQ then
            drawText(win, 2, drawTop + 1, tr("No favorites yet", "暂无收藏配方"), colors.brown, colors.gray, w - 2)
            drawPill(win, "f_open_dirs", 2, drawTop + 3, math.min(w - 2, 16), tr(" Browse Mods ", " 打开模组目录 "), colors.blue, colors.white)
        else
            drawText(win, 2, drawTop + 1, tr("No match", "无匹配配方"), colors.brown, colors.gray, w - 2)
        end
    else
        totalPages = math.max(1, math.ceil(math.max(1, #filtered) / drawRows))
        if fac.page > totalPages then fac.page = totalPages end
        if fac.page < 1 then fac.page = 1 end
        local sPos = (fac.page - 1) * drawRows + 1
        local ePos = math.min(#filtered, sPos + drawRows - 1)
        for pos = sPos, ePos do
            local entry = filtered[pos]
            local rec = entry.rec
            local rowY = drawTop + (pos - sPos)
            local isSel = (entry.idx == fac.selectedIdx)
            local isFav = (fac.favs[rec.name] == true)
            local rowBg = isSel and colors.blue or colors.gray
            local meta = KIND_META[rec.kind] or { tag = "???", bg = colors.lightGray, fg = colors.white }
            local inCart = getCartQty(entry.idx)

            fillRect(win, 1, rowY, w, 1, rowBg)
            if isSel then drawText(win, 1, rowY, "\149", colors.lime, rowBg) end
            drawText(win, 2, rowY, meta.tag, meta.fg, meta.bg)

            local rTag = (inCart > 0) and ("+" .. inCart) or ""
            local nx = 6
            local nw = w - 7 - #rTag
            if isFav then
                drawText(win, nx, rowY, ico("*", "★"), colors.yellow, rowBg)
                nx = nx + utf8Width(ico("*", "★"))
                nw = nw - utf8Width(ico("*", "★"))
            end
            drawText(win, nx, rowY, recLabel(rec), rec.missing and colors.pink or (isSel and colors.yellow or colors.white), rowBg, nw)
            if #rTag > 0 then
                drawText(win, w - #rTag, rowY, rTag, colors.orange, rowBg)
            else
                drawText(win, w, rowY, rec.missing and "!" or "\7", rec.missing and colors.red or colors.lime, rowBg)
            end
            table.insert(osState.buttons, { id = "f_sel_" .. entry.idx, x1 = 1, y1 = rowY, x2 = w, y2 = rowY })
        end
    end

    local navY = listTop + listRows
    fillRect(win, 1, navY, w, 1, colors.lightGray)
    drawPill(win, "f_prev_p", 1, navY, 4, "\17", fac.page > 1 and colors.blue or colors.gray, colors.white)
    local pStr = string.format("%d/%d", fac.page, totalPages)
    drawText(win, math.floor((w - #pStr) / 2) + 1, navY, pStr, colors.white, colors.lightGray)
    drawPill(win, "f_next_p", w - 3, navY, 4, "\16", fac.page < totalPages and colors.blue or colors.gray, colors.white)

    local qtyY = navY + 1
    drawText(win, 1, qtyY, "Q:" .. (fac.qty == 0 and tr("Inf", "无限") or tostring(fac.qty)), colors.yellow, colors.black, 6)
    local bx = math.max(7, w - 18)
    drawPill(win, "f_m16", bx,      qtyY, 4, "-16", colors.lightGray, colors.pink)
    drawPill(win, "f_m1",  bx + 5,  qtyY, 3, "-1",  colors.lightGray, colors.orange)
    drawPill(win, "f_p1",  bx + 9,  qtyY, 3, "+1",  colors.lightGray, colors.lime)
    drawPill(win, "f_p16", bx + 13, qtyY, 4, "+16", colors.lightGray, colors.yellow)

    local actY = h - 2
    local selRec = fac.recipes[fac.selectedIdx]
    local preY = qtyY + 1
    if selRec and preY < actY then
        if selRec.missing then
            drawText(win, 1, preY, tr("Miss stn:", "缺工位:") .. tostring(selRec.missing), colors.pink, colors.black, w)
        elseif selRec.missSummary and selRec.missSummary ~= "" then
            drawText(win, 1, preY, tr("Miss:", "缺:") .. selRec.missSummary, colors.pink, colors.black, w)
        elseif (selRec.maxCraft or 0) > 0 then
            drawText(win, 1, preY, string.format("%s %s x%d", ico("+", "✓"), tr("Can craft", "原料足·可产"), selRec.maxCraft), colors.lime, colors.black, w)
        end
    end
    local canOne = fac.synced and selRec and (not selRec.missing) and (fac.storages > 0)
    local cCnt = #fac.cart
    local addW = math.floor(w * 0.42)
    drawPill(win, "f_add_cart", 1, actY, addW, tr("+Cart", "+加购"),
        canOne and colors.blue or colors.lightGray, canOne and colors.yellow or colors.brown)
    local pIco = ico("\16", "▶")
    if cCnt > 0 and fac.synced then
        drawPill(win, "f_start_cart", addW + 2, actY, w - addW - 1,
            string.format("%s %s(%d)", pIco, tr("CART", "队列"), cCnt), colors.lime, colors.black)
    else
        drawPill(win, "f_start_one", addW + 2, actY, w - addW - 1,
            canOne and (pIco .. " " .. tr("START", "开始")) or tr("WAIT", "等待"),
            canOne and colors.lime or colors.red, canOne and colors.black or colors.white)
    end
end

-- [10. 应用 2：购物车 App]
local function renderCartApp(win, w, h)
    local fac = osState.fac
    local orders, pcs = getCartTotals()

    fillRect(win, 1, 2, w, 1, colors.purple)
    drawText(win, 2, 2, string.format("%s (%d/%d)", tr("CART", "购物车"), orders, pcs), colors.white, colors.purple, w - 7)
    drawPill(win, "f_cart_clear", w - 4, 2, 5, tr("Clr", "清空"), colors.red, colors.white)

    local listTop = 4
    local listRows = math.max(3, h - 10)
    local totalPages = math.max(1, math.ceil(math.max(1, orders) / listRows))
    if fac.cartPage > totalPages then fac.cartPage = totalPages end
    if fac.cartPage < 1 then fac.cartPage = 1 end

    fillRect(win, 1, listTop, w, listRows, colors.gray)
    if orders == 0 then
        drawText(win, 2, listTop + 1, tr("Cart is empty.", "购物车为空"), colors.brown, colors.gray, w - 2)
        drawText(win, 2, listTop + 3, tr("Add items in Factory app.", "请在工厂应用里点 +加购"), colors.lightGray, colors.gray, w - 2)
    else
        local sIdx = (fac.cartPage - 1) * listRows + 1
        local eIdx = math.min(orders, sIdx + listRows - 1)
        for i = sIdx, eIdx do
            local entry = fac.cart[i]
            local rec = fac.recipes[entry.recIdx]
            local rowY = listTop + (i - sIdx)
            local rowBg = ((i % 2) == 0) and colors.gray or colors.black
            fillRect(win, 1, rowY, w, 1, rowBg)

            local delX = w
            local plusX = w - 2
            local qStr = "x" .. tostring(entry.qty)
            local qX = plusX - #qStr - 1
            local minusX = qX - 2

            drawText(win, 1, rowY, rec and recLabel(rec) or ("#" .. tostring(entry.recIdx)), colors.white, rowBg, math.max(4, minusX - 2))
            drawPill(win, "f_csub_" .. i, minusX, rowY, 1, "-", colors.orange, colors.black)
            drawText(win, qX, rowY, qStr, colors.yellow, rowBg)
            drawPill(win, "f_cadd_" .. i, plusX,  rowY, 1, "+", colors.lime,   colors.black)
            drawPill(win, "f_cdel_" .. i, delX,   rowY, 1, "X", colors.red,    colors.white)
        end
    end

    local navY = listTop + listRows
    fillRect(win, 1, navY, w, 1, colors.lightGray)
    drawPill(win, "f_cprev", 1, navY, 4, "\17", fac.cartPage > 1 and colors.blue or colors.gray, colors.white)
    local pStr = string.format("%d/%d", fac.cartPage, totalPages)
    drawText(win, math.floor((w - #pStr) / 2) + 1, navY, pStr, colors.white, colors.lightGray)
    drawPill(win, "f_cnext", w - 3, navY, 4, "\16", fac.cartPage < totalPages and colors.blue or colors.gray, colors.white)

    local destY = h - 4
    local half = math.floor((w - 1) / 2)
    drawPill(win, "f_dest_str", 1, destY, half, (not isChestOut() and "\7 " or "") .. tr("STORAGE", "主仓库"),
        not isChestOut() and colors.cyan or colors.gray, not isChestOut() and colors.black or colors.brown)
    drawPill(win, "f_dest_chs", half + 2, destY, w - half - 1,
        fac.hasChest and ((isChestOut() and "\7 " or "") .. tr("CHEST", "出货箱")) or tr("CHEST(No)", "未设箱"),
        isChestOut() and colors.orange or colors.gray, isChestOut() and colors.black or colors.brown)

    local canGo = fac.synced and (orders > 0) and (fac.storages > 0)
    drawPill(win, "f_start_cart", 1, h - 2, w,
        canGo and string.format("%s %s (%d)", ico("\16", "▶"), tr("CRAFT ALL", "批量生产"), orders) or tr("CART EMPTY", "购物车为空"),
        canGo and colors.lime or colors.lightGray, canGo and colors.black or colors.brown)
end

-- [11. 应用 3：Pixel 音乐 App（播放器 / 歌单 双子页）]
local function formatMusTime(sec)
    if not sec or sec < 0 then return "--:--" end
    local s = math.floor(sec + 0.5)
    return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end

local function rebuildPadMusFolders()
    local mus = osState.mus
    local seen = {}
    local list = { "ALL" }
    for _, s in ipairs(mus.songs or {}) do
        local f = (type(s.folder) == "string" and s.folder ~= "") and s.folder or "ROOT"
        if not seen[f] then
            seen[f] = true
            table.insert(list, f)
        end
    end
    mus.folders = list
    local found = false
    for _, f in ipairs(list) do
        if f == mus.folderFilter then found = true break end
    end
    if not found then mus.folderFilter = "ALL" end
end

local function getPadVisibleSongs()
    local mus = osState.mus
    local out = {}
    for i, s in ipairs(mus.songs or {}) do
        local f = (type(s.folder) == "string" and s.folder ~= "") and s.folder or "ROOT"
        if mus.folderFilter == "ALL" or f == mus.folderFilter then
            table.insert(out, i)
        end
    end
    return out
end

local function padMusFolderLabel(f)
    if f == "ALL" then return tr("All", "全部") end
    if f == "ROOT" then return tr("Root", "根目录") end
    return f
end

local function renderMusicApp(win, w, h)
    local mus = osState.mus
    local isPlayNow = (mus.playing and not mus.paused)
    local modeLbl = CONFIG.ENABLE_CN_UI and (PLAY_MODES_CN[mus.modeIdx] or "列表") or (PLAY_MODES[mus.modeIdx] or "ALL")

    -- 顶部应用子标签栏（第 2 行）
    fillRect(win, 1, 2, w, 1, colors.gray)
    local isPly = (mus.subTab == "player")
    drawPill(win, "m_sub_player", 1,  2, 10, "\14 " .. tr("Player", "播放"), isPly and colors.lime or colors.gray, isPly and colors.black or colors.brown)
    drawPill(win, "m_sub_queue",  11, 2, 10, tr("Queue", "歌单") .. "(" .. #mus.songs .. ")", (not isPly) and colors.lime or colors.gray, (not isPly) and colors.black or colors.brown)
    drawPill(win, "m_sync",       22, 2, w - 21, ico("R", "↻"), colors.lightGray, colors.white)

    if isPly then
        -- 大号 Material You 封面卡片（为进度条留出紧凑清晰的空间）
        local fabY  = h - 4
        local volY  = fabY - 1
        local progY = volY - 1
        local infoY = progY - 2
        local artH  = math.max(3, infoY - 5)

        fillRect(win, 2, 4, w - 2, artH, colors.blue)
        local midY = 4 + math.floor((artH - 1) / 2)
        local artTxt = (not mus.synced) and tr("LINKING 6688...", "正在连接点唱机...")
            or (isPlayNow and "\14  PIXEL AUDIO  \14" or "\14  PAUSED / IDLE")
        drawText(win, 2 + math.floor(math.max(0, (w - 2) - #artTxt) / 2), midY, artTxt,
            mus.synced and colors.lime or colors.orange, colors.blue, w - 2)
        local curSpd = mus.speed or SPEED_PRESETS[mus.speedIdx] or 1.0
        local spdLbl = string.format("%.2gx", curSpd)
        if not string.find(spdLbl, "%.") then spdLbl = string.format("%.1fx", curSpd) end
        drawPill(win, "m_speed", w - 6, 4, 6, spdLbl,
            curSpd ~= 1.0 and colors.cyan or colors.lightGray, curSpd ~= 1.0 and colors.black or colors.white)

        -- 曲目标题 + 状态与编号两端对齐
        local curTitle = mus.playing and mus.nowTitle or (mus.synced and tr("Ready to play", "点唱机待机中") or tr("Offline", "未连接"))
        drawText(win, 2, infoY, curTitle, colors.white, colors.black, w - 2)
        local idxTxt = string.format("%d/%d", mus.playingIdx, #mus.songs)
        local stCol = isPlayNow and colors.lime or (mus.paused and colors.orange or colors.brown)
        drawText(win, 2, infoY + 1, "\7 " .. (isPlayNow and tr("Playing", "播放中") or (mus.paused and tr("Paused", "已暂停") or tr("Idle", "待机"))), stCol, colors.black, math.max(4, w - #idxTxt - 4))
        drawText(win, w - #idxTxt, infoY + 1, idxTxt, colors.brown, colors.black)

        -- 反引号刻度可拖动进度条
        local total = mus.totalBytes or 0
        local ratio = mus.draggingSeek and math.max(0, math.min(1, mus.dragRatio or 0))
            or ((total > 0) and math.max(0, math.min(1, (mus.posBytes or 0) / total)) or 0)
        local curSec = mus.draggingSeek and (total > 0 and (ratio * total / 6000) or 0) or ((mus.posBytes or 0) / 6000)
        local lTxt = formatMusTime(curSec)
        local rTxt = (total > 0) and formatMusTime(total / 6000) or "--:--"
        local pTrkX = 2 + #lTxt + 1
        local pTrkW = (w - 2) - #lTxt - #rTxt - 2
        local canSeek = (mus.playing and total > 0)
        drawText(win, 2, progY, lTxt, mus.draggingSeek and colors.yellow or (canSeek and colors.cyan or colors.brown), colors.black)
        if pTrkW >= 4 then
            local knob = canSeek and (math.floor(ratio * (pTrkW - 1) + 0.5) + 1) or 0
            for i = 1, pTrkW do
                local cx = pTrkX + i - 1
                if i == knob and knob > 0 then
                    drawText(win, cx, progY, "\7", mus.draggingSeek and colors.yellow or colors.white, colors.black)
                elseif i < knob then
                    drawText(win, cx, progY, "`", mus.draggingSeek and colors.yellow or colors.lime, colors.black)
                else
                    drawText(win, cx, progY, "`", colors.lightGray, colors.black)
                end
            end
            table.insert(osState.buttons, { id = "m_seek_bar", x1 = pTrkX, y1 = progY, x2 = pTrkX + pTrkW - 1, y2 = progY })
        end
        drawText(win, w - #rTxt, progY, rTxt, colors.brown, colors.black)

        -- 监听级滑动视窗 LED 音量柱（0..100% 绿黄橙红，继续点 > 推至 200% 红区增压）
        local pct = math.floor((mus.volume / 3.0) * 100 + 0.5)
        local isBoost = (pct > 100)
        drawPill(win, "m_vdn", 2, volY, 3, isBoost and "\17" or "-", colors.lightGray, colors.white)
        drawPill(win, "m_vup", w - 3, volY, 3, (pct >= 100 and pct < 200) and "\16" or "+",
            isBoost and colors.red or colors.lightGray, isBoost and colors.black or colors.white)
        local volTxt = string.format("%3d%%", pct)
        local vSegX = 6
        local vSegW = (w - 2) - 8 - #volTxt - 1
        local winMax = math.max(100, pct)
        local winMin = winMax - 100
        if vSegW >= 4 then
            for i = 1, vSegW do
                local bx = vSegX + i - 1
                local blockPct = winMin + (i / vSegW) * 100
                local fg = colors.gray
                if blockPct <= pct or (i == 1 and pct > 0) then
                    if blockPct > 85 then fg = colors.red
                    elseif blockPct > 70 then fg = colors.orange
                    elseif blockPct > 52 then fg = colors.yellow
                    else fg = colors.lime end
                end
                drawText(win, bx, volY, "\149", fg, colors.black)
            end
            table.insert(osState.buttons, { id = "m_vol_bar", x1 = vSegX, y1 = volY, x2 = vSegX + vSegW - 1, y2 = volY, winMin = winMin })
            drawText(win, vSegX + vSegW + 1, volY, volTxt, (pct > 85) and colors.red or ((pct > 70) and colors.orange or colors.brown), colors.black)
        else
            drawText(win, 6, volY, volTxt, isBoost and colors.red or colors.lime, colors.black)
        end

        -- 大号 3 行高 Material You 播放 FAB
        local fabW = 8
        local cx = math.floor((w - (3 + 1 + fabW + 1 + 3)) / 2) + 1
        drawPill(win, "m_prev",   cx,      fabY + 1, 3, "|<", colors.gray, colors.white)
        drawPill(win, "m_toggle", cx + 4,  fabY,     fabW, isPlayNow and "||" or ico(">", "▶"),
            isPlayNow and colors.orange or colors.lime, colors.black, 3)
        drawPill(win, "m_next",   cx + 13, fabY + 1, 3, ">|", colors.gray, colors.white)
        drawPill(win, "m_mode",   2,       fabY + 1, 4, modeLbl, colors.gray, colors.yellow)
        drawPill(win, "m_stop",   w - 4,   fabY + 1, 4, tr("STP", "停"), colors.gray, colors.pink)
    else
        -- 歌单子页（支持多级文件夹切换）
        local vis = getPadVisibleSongs()
        local hasFolders = (#(mus.folders or {}) > 1)
        local listTop = 4
        if hasFolders then
            drawPill(win, "m_fld_prev", 2,     listTop, 3, "\17", colors.lightGray, colors.white)
            drawPill(win, "m_fld_next", w - 3, listTop, 3, "\16", colors.lightGray, colors.white)
            drawPill(win, "m_fld_next", 6,     listTop, math.max(4, w - 10), padMusFolderLabel(mus.folderFilter), colors.cyan, colors.black)
            listTop = 5
        end
        local listRows = math.max(3, h - listTop - 3)
        local totalPages = math.max(1, math.ceil(math.max(1, #vis) / listRows))
        if mus.page > totalPages then mus.page = totalPages end
        if mus.page < 1 then mus.page = 1 end

        fillRect(win, 2, listTop, w - 2, listRows, colors.gray)
        if #vis == 0 then
            drawText(win, 3, listTop + 1, tr("No songs in folder", "当前目录暂无歌曲"), colors.brown, colors.gray, w - 4)
        else
            local sIdx = (mus.page - 1) * listRows + 1
            local eIdx = math.min(#vis, sIdx + listRows - 1)
            for vi = sIdx, eIdx do
                local i = vis[vi]
                local rowY = listTop + (vi - sIdx)
                local isSel = (i == mus.selectedIdx)
                local isPlay = (mus.playing and i == mus.playingIdx)
                local rowBg = isSel and colors.blue or colors.gray
                fillRect(win, 2, rowY, w - 2, 1, rowBg)
                drawText(win, 3, rowY, isPlay and ico(">", "▶") or "\7", isPlay and colors.lime or colors.lightGray, rowBg)
                drawText(win, 5, rowY, mus.songs[i].name, isPlay and colors.lime or (isSel and colors.yellow or colors.white), rowBg, w - 6)
                table.insert(osState.buttons, { id = "m_song_" .. i, x1 = 2, y1 = rowY, x2 = w - 1, y2 = rowY })
            end
        end

        local navY = listTop + listRows
        drawPill(win, "m_prev_p", 2, navY, 4, "\17", colors.lightGray, colors.white)
        local pStr = string.format("%d/%d", mus.page, totalPages)
        drawText(win, math.floor((w - #pStr) / 2) + 1, navY, pStr, colors.brown, colors.black)
        drawPill(win, "m_next_p", w - 4, navY, 4, "\16", colors.lightGray, colors.white)
    end
end

-- [11B. 应用 4：全仓检索与一键取货 App]
local function formatCountShort(n)
    if n >= 100000 then return string.format("%.0fk", n / 1000) end
    if n >= 10000 then return string.format("%.1fk", n / 1000) end
    return tostring(n)
end

local function formatMbShort(mb)
    if mb >= 1000000 then return string.format("%.1fM", mb / 1000000) end
    if mb >= 1000 then return string.format("%.1fB", mb / 1000) end
    return tostring(mb) .. "m"
end

local function getFluidCol(id)
    local low = (id or ""):lower()
    if low:find("lava") then return colors.orange end
    if low:find("water") then return colors.cyan end
    if low:find("milk") then return colors.white end
    if low:find("exp") then return colors.lime end
    if low:find("honey") or low:find("oil") then return colors.yellow end
    if low:find("choc") then return colors.brown end
    return colors.magenta
end

local function getPadVaultMods()
    local seen = {}
    local list = { "all" }
    for _, it in ipairs(osState.fac.vaultItems) do
        local m = it.mod or (it.id and it.id:match("^([^:]+):")) or "other"
        if not seen[m] then
            seen[m] = true
            table.insert(list, m)
        end
    end
    return list
end

local function getPadVaultSubFolders()
    local mf = osState.fac.vaultModFilter or "all"
    local counts, total = {}, 0
    for _, it in ipairs(osState.fac.vaultItems) do
        local m = it.mod or (it.id and it.id:match("^([^:]+):")) or "other"
        if (mf == "all") or (m == mf) then
            local sc = it.subcat or "misc"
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

local function getFilteredPadVault()
    local q = osState.fac.vaultSearch:lower()
    local mf = osState.fac.vaultModFilter or "all"
    local scf = osState.fac.vaultSubCat
    local out = {}
    if mf == "__vrecent__" then
        local byId = {}
        for _, it in ipairs(osState.fac.vaultItems) do byId[it.id] = it end
        for _, rid in ipairs(osState.fac.vaultRecent or {}) do
            local it = byId[rid]
            if it then
                local okQ = (q == "") or it.name:lower():find(q, 1, true) or it.id:lower():find(q, 1, true)
                if okQ then table.insert(out, it) end
            end
        end
    else
        for _, it in ipairs(osState.fac.vaultItems) do
            local m = it.mod or (it.id and it.id:match("^([^:]+):")) or "other"
            local okMod = (mf == "all")
                or (mf == "__vfav__" and osState.fac.vaultFavs and osState.fac.vaultFavs[it.id] == true)
                or (m == mf)
            local okSub = true
            if q == "" and (not osState.fac.vaultTopHogs) and scf and scf ~= "FOLDERS" and scf ~= "__ALL__" then
                okSub = ((it.subcat or "misc") == scf)
            end
            local okQ = (q == "") or it.name:lower():find(q, 1, true) or it.id:lower():find(q, 1, true)
            if okMod and okSub and okQ then
                table.insert(out, it)
            end
        end
    end
    if osState.fac.vaultTopHogs then
        table.sort(out, function(a, b)
            local sa, sb = a.slots or 1, b.slots or 1
            if sa == sb then return (a.count or 0) > (b.count or 0) end
            return sa > sb
        end)
        local top = {}
        for i = 1, math.min(10, #out) do top[i] = out[i] end
        return top
    end
    return out
end

local function findPadRecipeForItem(itemId)
    if not itemId or itemId == "" then return nil, nil end
    local fallbackIdx, fallbackRec = nil, nil
    for i, rec in ipairs(osState.fac.recipes) do
        if rec.output == itemId then
            if not rec.missing then
                return i, rec
            elseif not fallbackIdx then
                fallbackIdx, fallbackRec = i, rec
            end
        end
    end
    return fallbackIdx, fallbackRec
end

local function renderVaultApp(win, w, h)
    local fac = osState.fac
    local pct = (fac.vaultTotal > 0) and math.min(100, math.floor((fac.vaultUsed / fac.vaultTotal) * 100 + 0.5)) or 0
    local hdrBg = (pct >= 85) and colors.red or colors.blue
    fillRect(win, 1, 2, w, 1, hdrBg)
    local isKits = (fac.vaultSubView == "kits")
    drawText(win, 2, 2, string.format("%s%d%%", (pct >= 85) and "!" or "", pct), (pct >= 85) and colors.white or colors.lime, hdrBg, 5)
    drawPill(win, "v_sub_toggle", 7, 2, 5, isKits and tr("ITEM", "全仓") or tr("KITS", "套装"),
        isKits and colors.lime or colors.purple, isKits and colors.black or colors.white)
    drawPill(win, "v_defrag", w - 8, 2, 5, tr("TIDY", "理仓"), colors.lime, colors.black)
    drawPill(win, "v_sync", w - 2, 2, 3, ico("R", "↻"), colors.lightGray, colors.white)

    if isKits then
        local kits = fac.kitList or {}
        if fac.kitSelIdx > #kits then fac.kitSelIdx = math.max(1, #kits) end
        local selKit = kits[fac.kitSelIdx]
        local kRows = math.max(3, math.floor((h - 7) * 0.45))
        fillRect(win, 1, 3, w, kRows, colors.gray)
        if #kits == 0 then
            drawText(win, 2, 4, tr("No kits synced", "暂无套装(点↻同步)"), colors.brown, colors.gray, w - 2)
        else
            for i = 1, math.min(#kits, kRows) do
                local k = kits[i]
                local ry = 2 + i
                local isSel = (i == fac.kitSelIdx)
                local rBg = isSel and colors.blue or colors.gray
                fillRect(win, 1, ry, w, 1, rBg)
                drawText(win, 2, ry, k.name, isSel and colors.yellow or colors.white, rBg, w - 6)
                drawText(win, w - 3, ry, tostring(#k.items) .. tr("i", "项"), colors.cyan, rBg)
                table.insert(osState.buttons, { id = "vk_sel_" .. i, x1 = 1, y1 = ry, x2 = w, y2 = ry })
            end
        end
        local detY = 3 + kRows + 1
        local detH = math.max(2, (h - 3) - detY)
        fillRect(win, 1, detY, w, detH, colors.black)
        if selKit then
            for i = 1, math.min(#selKit.items, detH) do
                local it = selKit.items[i]
                local ok = (it.have or 0) >= (it.qty or 1)
                local st = string.format("%s/%d", formatCountShort(it.have or 0), it.qty or 1)
                drawText(win, 2, detY + i - 1, it.name or it.id, ok and colors.white or colors.yellow, colors.black, w - #st - 3)
                drawText(win, w - #st, detY + i - 1, st, ok and colors.lime or colors.orange, colors.black)
            end
        end
        local half = math.floor((w - 1) / 2)
        drawPill(win, "v_kit_take", 1, h - 2, half, ico(">", "▶") .. tr(" KIT", " 整包取"),
            (fac.synced and selKit and fac.hasChest) and colors.lime or colors.red,
            (fac.synced and selKit and fac.hasChest) and colors.black or colors.white)
        drawPill(win, "v_kit_cart", half + 2, h - 2, w - half - 1, ico("*", "◆") .. tr(" QUEUE", " 缺件购"),
            colors.purple, colors.white)
        return
    end

    local sbW = math.max(7, w - 13)
    local sbBg = fac.vaultSearching and colors.blue or colors.gray
    local sbTxt = (fac.vaultSearch == "")
        and (fac.vaultSearching and tr("Type_", "输入_") or (ico("/", "⌕") .. tr("Find", "搜索")))
        or (fac.vaultSearch .. (fac.vaultSearching and "_" or ""))
    drawPill(win, "v_search", 1, 3, sbW, sbTxt, sbBg, fac.vaultSearch == "" and colors.brown or colors.white)
    drawPill(win, "v_clear",  1 + sbW + 1, 3, 2, "X", colors.lightGray, colors.pink)
    local vDirAct = (fac.vaultDirLevel ~= "items") or (fac.vaultModFilter ~= "all") or (fac.vaultSubCat ~= nil)
    drawPill(win, "v_open_dirs", 1 + sbW + 4, 3, 4, tr("Dir", "目录"),
        vDirAct and colors.cyan or colors.gray,
        vDirAct and colors.black or colors.white)
    drawPill(win, "v_top_hogs", 1 + sbW + 9, 3, w - (sbW + 9), tr("Top", "大户"),
        fac.vaultTopHogs and colors.orange or colors.gray,
        fac.vaultTopHogs and colors.black or colors.pink)

    local filtered = getFilteredPadVault()
    local selItem = nil
    for _, it in ipairs(filtered) do
        if it.id == fac.vaultSelId then selItem = it break end
    end
    if not selItem and #filtered > 0 then
        selItem = filtered[1]
        fac.vaultSelId = selItem.id
    end

    local selRecIdx, selRec = nil, nil
    if selItem then selRecIdx, selRec = findPadRecipeForItem(selItem.id) end

    local listTop = 4
    local listRows = math.max(3, h - (selRec and 11 or 10))
    local vHasQ = (fac.vaultSearch ~= "")
    local vdl = fac.vaultDirLevel or "items"
    local vShowMods = fac.synced and (not vHasQ) and (not fac.vaultTopHogs) and (vdl == "mods")
    local vShowSubs = fac.synced and (not vHasQ) and (not fac.vaultTopHogs) and (vdl == "subcats")
    local drawTop = listTop
    local drawRows = listRows
    if fac.synced and (not vHasQ) and (not fac.vaultTopHogs) and (vdl == "mods" or vdl == "subcats" or (vdl == "items" and (fac.vaultModFilter ~= "all" or fac.vaultSubCat ~= nil))) then
        fillRect(win, 1, drawTop, w, 1, colors.lightGray)
        local backId = (vdl == "mods") and "v_dir_all_flat" or ((vdl == "subcats") and "v_open_dirs" or "v_sub_back")
        local backLbl = (vdl == "mods") and tr("<All", "<全仓") or ((vdl == "subcats") and tr("<Mods", "<模组") or tr("<Dirs", "<分类"))
        local bw = utf8Width(backLbl)
        drawPill(win, backId, 1, drawTop, bw, backLbl, colors.blue, colors.white)
        local mTxt = (fac.vaultModFilter == "__vfav__") and tr("*Pin", "★常用")
            or ((fac.vaultModFilter == "__vrecent__") and tr("Recent", "最近")
            or ((fac.vaultModFilter == "all") and tr("All", "全仓") or getPadModLabel(fac.vaultModFilter)))
        local crumb = (vdl == "mods") and tr("Pick Mod", "选择模组") or ((vdl == "subcats") and mTxt or (mTxt .. ">" .. getPadSubLabel(fac.vaultSubCat or "__ALL__")))
        drawText(win, bw + 2, drawTop, crumb, colors.yellow, colors.lightGray, w - bw - 1)
        drawTop = drawTop + 1
        drawRows = math.max(2, drawRows - 1)
    end

    local totalPages = 1
    fillRect(win, 1, drawTop, w, drawRows, colors.gray)
    if not fac.synced then
        drawText(win, 2, drawTop + 1, tr("Linking Host...", "等待连接主机..."), colors.orange, colors.gray, w - 2)
    elseif vShowMods then
        local mFolders = getPadVaultModCounts()
        totalPages = math.max(1, math.ceil(math.max(1, #mFolders) / drawRows))
        if fac.vaultPage > totalPages then fac.vaultPage = totalPages end
        if fac.vaultPage < 1 then fac.vaultPage = 1 end
        local sP = (fac.vaultPage - 1) * drawRows + 1
        local eP = math.min(#mFolders, sP + drawRows - 1)
        for p = sP, eP do
            local mf = mFolders[p]
            local rowY = drawTop + (p - sP)
            local isFavM = (mf.id == "__vfav__")
            local isRecM = (mf.id == "__vrecent__")
            local isAllM = (mf.id == "all")
            local rowBg = (isFavM or isRecM or isAllM) and colors.lightGray or colors.gray
            fillRect(win, 1, rowY, w, 1, rowBg)
            local icoCh = isFavM and ico("*", "★") or (isRecM and ico("@", "↺") or (isAllM and ico("*", "◆") or ico(">", "▸")))
            local icoCol = isFavM and colors.yellow or (isRecM and colors.purple or (isAllM and colors.lime or colors.yellow))
            drawText(win, 1, rowY, icoCh, icoCol, rowBg)
            local cStr = string.format("(%d)", mf.count)
            local mName = isFavM and tr("Pinned Items", "★常用物品")
                or (isRecM and tr("Recent Pickups", "最近取过")
                or (isAllM and tr("All Items", "全仓物品") or getPadModLabel(mf.id)))
            local nameCol = isFavM and colors.yellow or (isRecM and colors.purple or (isAllM and colors.lime or colors.white))
            drawText(win, 3, rowY, mName, nameCol, rowBg, w - #cStr - 3)
            drawText(win, w - #cStr + 1, rowY, cStr, colors.cyan, rowBg)
            table.insert(osState.buttons, { id = "v_pick_mod_" .. mf.id, x1 = 1, y1 = rowY, x2 = w, y2 = rowY })
        end
    elseif vShowSubs then
        local folders = getPadVaultSubFolders()
        totalPages = math.max(1, math.ceil(math.max(1, #folders) / drawRows))
        if fac.vaultPage > totalPages then fac.vaultPage = totalPages end
        if fac.vaultPage < 1 then fac.vaultPage = 1 end
        local fStart = (fac.vaultPage - 1) * drawRows + 1
        local fEnd = math.min(#folders, fStart + drawRows - 1)
        for fpos = fStart, fEnd do
            local fd = folders[fpos]
            local rowY = drawTop + (fpos - fStart)
            local isAllDir = (fd.id == "__ALL__")
            local rowBg = isAllDir and colors.lightGray or colors.gray
            fillRect(win, 1, rowY, w, 1, rowBg)
            drawText(win, 1, rowY, isAllDir and ico("*", "◆") or ico(">", "▸"), isAllDir and colors.lime or colors.yellow, rowBg)
            local cStr = string.format("(%d)", fd.count)
            drawText(win, 3, rowY, getPadSubLabel(fd.id), isAllDir and colors.lime or colors.white, rowBg, w - #cStr - 3)
            drawText(win, w - #cStr + 1, rowY, cStr, colors.cyan, rowBg)
            table.insert(osState.buttons, { id = "v_sub_" .. fd.id, x1 = 1, y1 = rowY, x2 = w, y2 = rowY })
        end
    elseif #filtered == 0 then
        drawText(win, 2, drawTop + 1, tr("No matching items", "无匹配物品"), colors.brown, colors.gray, w - 2)
    else
        totalPages = math.max(1, math.ceil(math.max(1, #filtered) / drawRows))
        if fac.vaultPage > totalPages then fac.vaultPage = totalPages end
        if fac.vaultPage < 1 then fac.vaultPage = 1 end
        local sIdx = (fac.vaultPage - 1) * drawRows + 1
        local eIdx = math.min(#filtered, sIdx + drawRows - 1)
        for i = sIdx, eIdx do
            local it = filtered[i]
            local rowY = drawTop + (i - sIdx)
            local isSel = (it.id == fac.vaultSelId)
            local rowBg = isSel and colors.blue or colors.gray
            fillRect(win, 1, rowY, w, 1, rowBg)
            if isSel then drawText(win, 1, rowY, "\149", colors.lime, rowBg) end
            local cStr = fac.vaultTopHogs
                and (tostring(it.slots or 1) .. tr("s", "格"))
                or ("x" .. formatCountShort(it.count))
            local cW = utf8Width(cStr)
            local isPin = (fac.vaultFavs and fac.vaultFavs[it.id] == true)
            local hasRec = (findPadRecipeForItem(it.id) ~= nil)
            local nx = 2
            if isPin then
                drawText(win, nx, rowY, ico("*", "★"), colors.yellow, rowBg)
                nx = nx + (CONFIG.ENABLE_CN_UI and 2 or 1)
            elseif hasRec then
                drawText(win, nx, rowY, ico("*", "◆"), colors.orange, rowBg)
                nx = nx + (CONFIG.ENABLE_CN_UI and 2 or 1)
            end
            drawText(win, nx, rowY, it.name, isSel and colors.yellow or colors.white, rowBg, (w - cW - 1) - nx)
            drawText(win, w - cW, rowY, cStr, fac.vaultTopHogs and colors.orange or colors.cyan, rowBg)
            table.insert(osState.buttons, { id = "v_sel_" .. i, x1 = 1, y1 = rowY, x2 = w, y2 = rowY })
        end
    end

    local navY = listTop + listRows
    fillRect(win, 1, navY, w, 1, colors.lightGray)
    drawPill(win, "v_prev", 1, navY, 4, "\17", fac.vaultPage > 1 and colors.blue or colors.gray, colors.white)
    local pStr = string.format("%d/%d", fac.vaultPage, totalPages)
    drawText(win, math.floor((w - #pStr) / 2) + 1, navY, pStr, colors.white, colors.lightGray)
    drawPill(win, "v_next", w - 3, navY, 4, "\16", fac.vaultPage < totalPages and colors.blue or colors.gray, colors.white)

    local qtyY = navY + 1
    drawText(win, 1, qtyY, "Q:" .. tostring(fac.vaultQty), colors.yellow, colors.black, 6)
    local bx = math.max(7, w - 18)
    drawPill(win, "vq_m16", bx,      qtyY, 4, "-16", colors.lightGray, colors.pink)
    drawPill(win, "vq_m1",  bx + 5,  qtyY, 3, "-1",  colors.lightGray, colors.orange)
    drawPill(win, "vq_p1",  bx + 9,  qtyY, 3, "+1",  colors.lightGray, colors.lime)
    drawPill(win, "vq_p16", bx + 13, qtyY, 4, "+16", colors.lightGray, colors.yellow)

    local half = math.floor((w - 1) / 2)
    if selRec then
        local craftY = h - 3
        if qtyY + 1 < craftY then
            local infoTxt = selRec.missing and (tr("NoStn:", "缺工位:") .. selRec.missing)
                or ((selRec.maxCraft and selRec.maxCraft > 0) and (ico("*", "◆") .. tr("Max:x", "可补产:x") .. tostring(selRec.maxCraft))
                    or ((selRec.missSummary and selRec.missSummary ~= "") and (tr("Lack:", "缺:") .. selRec.missSummary) or (ico("*", "◆") .. tr("Craftable", "可补产"))))
            local infoCol = selRec.missing and colors.pink or ((selRec.maxCraft and selRec.maxCraft > 0) and colors.lime or colors.orange)
            drawText(win, 2, qtyY + 1, infoTxt, infoCol, colors.black, w - 2)
        end
        drawPill(win, "v_craft_now", 1, craftY, half,
            selRec.missing and tr("NO STN", "缺工位") or (ico("*", "◆") .. tr(" CRAFT", " 补产")),
            selRec.missing and colors.red or colors.orange, selRec.missing and colors.white or colors.black)
        drawPill(win, "v_craft_cart", half + 2, craftY, w - half - 1,
            tr("+CART", "+加购"), selRec.missing and colors.gray or colors.purple, colors.white)
    end

    local actY = h - 2
    local canTake = fac.synced and (selItem ~= nil) and fac.hasChest
    local pinW = 3
    local takeW = math.max(6, math.floor((w - pinW - 2) / 2))
    local depW = math.max(5, w - takeW - pinW - 2)
    local isSelPin = selItem and fac.vaultFavs and (fac.vaultFavs[selItem.id] == true)
    drawPill(win, "v_pickup", 1, actY, takeW,
        canTake and (ico(">", "▶") .. tr("TAKE", "取货")) or (fac.hasChest and tr("NONE", "无货") or tr("NOBOX", "无箱")),
        canTake and colors.lime or colors.red, canTake and colors.black or colors.white)
    drawPill(win, "v_toggle_vfav", 1 + takeW + 1, actY, pinW, isSelPin and ico("*", "★") or ico("*", "☆"),
        isSelPin and colors.yellow or colors.lightGray, isSelPin and colors.black or colors.brown)
    drawPill(win, "v_deposit", 1 + takeW + 1 + pinW + 1, actY, depW,
        ico("<", "◀") .. tr("PUT", "存回"), colors.lightGray, colors.cyan)
end

-- [11C. 应用 5：流体罐区 & 动力调速 App]
local function renderFluidsApp(win, w, h)
    local fac = osState.fac
    local kin = fac.kinetic or {}
    local isKin = (fac.fluidSubTab == "kinetic")
    fillRect(win, 1, 2, w, 1, colors.blue)
    drawPill(win, "fl_tab_fld", 2,  2, 8, tr("Fluids", "流体罐"), (not isKin) and colors.cyan or colors.lightGray, (not isKin) and colors.black or colors.white)
    local kinBg = isKin and (kin.over and colors.red or colors.orange) or (kin.over and colors.red or colors.lightGray)
    local kinFg = (kinBg == colors.orange) and colors.black or colors.white
    drawPill(win, "fl_tab_kin", 11, 2, 8, kin.over and tr("SU!", "过载!") or tr("Kinetic", "动力调速"), kinBg, kinFg)
    drawPill(win, "v_sync", w - 3, 2, 4, ico("R", "↻"), colors.lightGray, colors.white)

    local padX, topY, cardW, cardH = 2, 4, w - 2, h - 6
    fillRect(win, padX, topY, cardW, cardH, colors.gray)

    if isKin then
        local kPct = math.min(100, kin.maxPct or 0)
        local kCol = (kin.over or kPct >= 85) and colors.red or ((kPct >= 70) and colors.orange or colors.lime)
        local suStr = kin.over and tr("SU:OVER!", "应力:过载") or string.format("SU:%d%%", kPct)
        local izOn = (kin.idleZero == true)
        local izLbl = izOn and tr("I0:ON", "待机0:开") or tr("I0:OF", "待机0:关")
        local izW = utf8Width(izLbl) + 2
        drawText(win, padX + 1, topY, suStr, kCol, colors.gray, math.max(6, cardW - izW - 2))
        if #(kin.ctrlList or {}) > 0 then
            drawPill(win, "pad_toggle_idle0", padX + cardW - izW, topY, izW, izLbl,
                izOn and colors.lime or colors.lightGray, izOn and colors.black or colors.white)
        end
        local bw = math.max(6, cardW - 2)
        fillRect(win, padX + 1, topY + 1, bw, 1, colors.black)
        local fw = math.floor((kPct / 100) * bw + 0.4)
        if (kin.totalStress or 0) > 0 and fw == 0 then fw = 1 end
        if fw > 0 then fillRect(win, padX + 1, topY + 1, math.min(bw, fw), 1, kCol) end

        local ctrls = kin.ctrlList or {}
        if #ctrls == 0 then
            drawText(win, padX + 1, topY + 3, fac.synced and tr("No Speed Controllers", "未检测到转速控制器") or tr("Linking Host...", "正在连接主机..."),
                colors.brown, colors.gray, cardW - 2)
            local rowY = topY + 5
            for _, g in ipairs(kin.speedList or {}) do
                if rowY <= topY + cardH - 1 then
                    local isRev = (g.raw or 0) < 0
                    local rStr = isRev and (tostring(g.raw) .. "RPM") or (tostring(g.rpm or 0) .. "RPM")
                    drawText(win, padX + 1, rowY, g.label or "Speed", colors.yellow, colors.gray, cardW - 10)
                    drawText(win, padX + cardW - #rStr - 1, rowY, rStr, isRev and colors.orange or colors.cyan, colors.gray)
                    rowY = rowY + 1
                end
            end
            return
        end

        local perPage = math.max(1, math.floor((cardH - 3) / 3))
        local totalPages = math.max(1, math.ceil(#ctrls / perPage))
        if (fac.kinPage or 1) > totalPages then fac.kinPage = totalPages end
        if (fac.kinPage or 1) < 1 then fac.kinPage = 1 end
        local sIdx = ((fac.kinPage or 1) - 1) * perPage + 1
        local eIdx = math.min(#ctrls, sIdx + perPage - 1)
        for ci = sIdx, eIdx do
            local c = ctrls[ci]
            local ry = topY + 3 + (ci - sIdx) * 3
            local tgt = c.target or 0
            local rpmStr = (tgt > 0) and ("+" .. tostring(tgt)) or tostring(tgt)
            local rpmCol = (tgt < 0) and colors.orange or ((tgt > 0) and colors.lime or colors.lightGray)
            local invBg = (tgt < 0) and colors.orange or colors.purple
            local invFg = (tgt < 0) and colors.black or colors.white
            -- 第 1 行：名称 | 当前带符号转速 | [0] 停机
            drawText(win, padX + 1, ry, c.label or ("Ctrl #" .. tostring(c.idx or ci)), colors.cyan, colors.gray, math.max(6, cardW - 11))
            drawText(win, padX + cardW - 9, ry, string.format("%4s", rpmStr), rpmCol, colors.gray, 5)
            drawPill(win, "pad_sc_stp_" .. tostring(c.idx or ci), padX + cardW - 4, ry, 3, "0",
                (tgt == 0) and colors.lightGray or colors.red, (tgt == 0) and colors.black or colors.white)
            -- 第 2 行：[-64] [-16] [反转] [+16] [+64]
            if ry + 1 <= topY + cardH - 1 then
                local bx = padX
                drawPill(win, "pad_sc_m64_" .. tostring(c.idx or ci), bx,      ry + 1, 4, "-64", colors.blue, colors.white)
                drawPill(win, "pad_sc_m16_" .. tostring(c.idx or ci), bx + 5,  ry + 1, 4, "-16", colors.lightBlue, colors.black)
                drawPill(win, "pad_sc_inv_" .. tostring(c.idx or ci), bx + 10, ry + 1, 4, tr("REV", "反转"), invBg, invFg)
                drawPill(win, "pad_sc_p16_" .. tostring(c.idx or ci), bx + 15, ry + 1, 4, "+16", colors.lime, colors.black)
                drawPill(win, "pad_sc_p64_" .. tostring(c.idx or ci), bx + 20, ry + 1, 4, "+64", colors.green, colors.white)
            end
        end

        if totalPages > 1 then
            drawPill(win, "kin_prev", 2,     h - 2, 4, "\17", colors.blue, colors.white)
            local pStr = string.format("%d/%d", fac.kinPage or 1, totalPages)
            drawText(win, math.floor((w - #pStr) / 2) + 1, h - 2, pStr, colors.brown, colors.black)
            drawPill(win, "kin_next", w - 4, h - 2, 4, "\16", colors.blue, colors.white)
        end
        return
    end

    if #fac.fluidList == 0 then
        drawText(win, padX + 1, topY + 2, fac.synced and tr("No fluid in tanks", "暂无含液体的储罐") or tr("Linking Host...", "正在连接主机..."),
            colors.brown, colors.gray, cardW - 2)
        return
    end

    local colW = 7
    local perPage = math.max(1, math.floor((cardW - 2) / (colW + 1)))
    local totalPages = math.max(1, math.ceil(#fac.fluidList / perPage))
    if fac.fluidPage > totalPages then fac.fluidPage = totalPages end
    if fac.fluidPage < 1 then fac.fluidPage = 1 end

    local sIdx = (fac.fluidPage - 1) * perPage + 1
    local eIdx = math.min(#fac.fluidList, sIdx + perPage - 1)
    local shown = eIdx - sIdx + 1
    local gridW = shown * colW + (shown - 1)
    local startX = padX + math.floor(math.max(1, (cardW - gridW) / 2))
    local barTop = topY + 2
    local barH = math.max(3, cardH - 5)

    for idx = sIdx, eIdx do
        local f = fac.fluidList[idx]
        local cx = startX + (idx - sIdx) * (colW + 1)
        local isLow = (f.pct <= 15)
        local fCol = isLow and colors.red or getFluidCol(f.id)

        local pctTxt = isLow and ("!" .. f.pct .. "%") or (f.pct .. "%")
        drawText(win, cx + math.floor(math.max(0, colW - #pctTxt) / 2), topY + 1, pctTxt, isLow and colors.pink or colors.white, colors.gray)

        local tubeW = 5
        local tx = cx + 1
        fillRect(win, tx, barTop, tubeW, barH, colors.black)
        local fillH = math.floor((f.pct / 100) * barH + 0.4)
        if f.amount > 0 and fillH == 0 then fillH = 1 end
        if fillH > 0 then fillRect(win, tx, barTop + barH - fillH, tubeW, fillH, fCol) end

        local amtStr = formatMbShort(f.amount)
        drawText(win, cx + math.floor(math.max(0, colW - #amtStr) / 2), barTop + barH + 1, amtStr, colors.cyan, colors.gray)
        local nTxt = utf8Truncate(f.name, colW)
        drawText(win, cx + math.floor(math.max(0, colW - utf8Width(nTxt)) / 2), barTop + barH + 2, nTxt, colors.yellow, colors.gray)
    end

    if totalPages > 1 then
        drawPill(win, "vf_prev", 2,     h - 2, 4, "\17", colors.blue, colors.white)
        local pStr = string.format("%d/%d", fac.fluidPage, totalPages)
        drawText(win, math.floor((w - #pStr) / 2) + 1, h - 2, pStr, colors.brown, colors.black)
        drawPill(win, "vf_next", w - 4, h - 2, 4, "\16", colors.blue, colors.white)
    end
end

-- [12. 应用 4：Pixel 系统设置 App]
local function renderSettingsApp(win, w, h)
    local fac = osState.fac
    local mus = osState.mus
    local themeObj = THEMES[osState.themeIdx]

    drawText(win, 2, 2, ico("+", "✦") .. tr(" Pixel OS Settings", " 系统设置"), colors.lime, colors.black)

    fillRect(win, 2, 4, w - 2, 4, colors.gray)
    drawText(win, 3, 4, tr("Modem:   ", "无线猫: ") .. (modem and tr("Online", "在线") or tr("MISSING", "缺失")), modem and colors.lime or colors.red, colors.gray, w - 4)
    drawText(win, 3, 5, tr("Factory: ", "工厂端: ") .. (fac.synced and ("CH " .. CONFIG.FACTORY_CHANNEL) or tr("Wait", "等待")), fac.synced and colors.lime or colors.orange, colors.gray, w - 4)
    drawText(win, 3, 6, tr("Music:   ", "音乐端: ") .. (mus.synced and ("CH " .. CONFIG.MUSIC_CHANNEL) or tr("Wait", "等待")), mus.synced and colors.cyan or colors.orange, colors.gray, w - 4)
    local spkStr = localSpeaker and (osState.mus.localAudio and tr("On", "已开") or tr("Muted", "静音")) or tr("None", "无扬声器")
    drawText(win, 3, 7, tr("Speaker: ", "本机音: ") .. spkStr, localSpeaker and colors.lime or colors.brown, colors.gray, w - 4)

    drawPill(win, "set_theme",  2, 9,  w - 2, tr("Theme: ", "莫奈主题: ") .. (CONFIG.ENABLE_CN_UI and themeObj.cn or themeObj.name), colors.blue, colors.yellow)
    drawPill(win, "set_lang",   2, 11, w - 2, CONFIG.ENABLE_CN_UI and "界面语言: 中文 (切EN)" or "Language: EN (Switch CN)", colors.lightGray, colors.white)
    drawPill(win, "f_toggle_dest", 2, 13, w - 2, tr("Out: ", "出货去向: ") .. (isChestOut() and tr("CHEST", "指定箱") or tr("STORAGE", "主仓库")),
        isChestOut() and colors.orange or colors.cyan, colors.black)
    drawPill(win, "sync_all",   2, 15, w - 2, tr("Sync All Hosts", "重新同步全部主机"), colors.lightGray, colors.lime)
    drawPill(win, "exit_os",    2, 17, w - 2, tr("Power Off Pad", "退出 Pixel OS"), colors.red, colors.white)
end

local GEM_HD = {
    { {128,128,128,128,128,128,128,128,128,128,128,159,131,140,141,139,128,128,128,128,128,128,143,144}, "88888888888883a88888888b", "8888888888893b8b888888b8" },
    { {128,128,128,128,128,159,131,139,143,144,128,140,133,143,131,143,143,128,143,143,131,143,144,150}, "888888888b88388888888bc8", "88888c33388bbab3b8b3a6bb" },
    { {128,128,128,128,128,149,135,150,156,134,153,142,131,131,131,141,144,131,155,151,131,148,149,138}, "88888663abbabbbbaa33accb", "88888c0a3333333333a90668" },
    { {128,128,128,128,159,143,129,129,144,157,159,143,128,128,128,128,130,128,128,130,155,143,159,143}, "8888890a93333333a33a9068", "8888ba393a9933333333a9ab" },
    { {128,128,159,142,158,128,130,129,159,148,139,131,131,130,149,138,128,151,131,143,143,131,129,130}, "8883a3993b999a3333999b93", "88383333a33333aa3aaa33ab" },
    { {128,128,133,133,150,128,143,143,143,143,144,155,144,144,143,141,139,144,144,131,154,136,144,159}, "88b8a333ca839a3c3a9a333b", "888a33a888a933ba9333aaa3" },
    { {128,135,142,158,148,151,138,148,131,129,149,131,131,129,135,141,131,139,140,128,151,151,151,135}, "883ba3b60c2c93a088833a3a", "89b339a262600c4411a3b3bb" },
    { {128,130,141,149,146,144,149,130,143,130,129,128,128,128,139,131,139,135,129,128,159,139,137,134}, "83bb3aa6c660004444b3363a", "8883b99c0c00000cc933aabb" },
    { {128,128,156,140,144,148,142,130,131,143,143,143,143,159,143,143,140,132,158,135,151,158,133,131}, "8888a3ac0c000000cc33bbbb", "88baba3abbbac9999abb333a" },
    { {159,135,151,131,149,128,128,151,159,144,135,159,141,129,128,149,135,131,129,135,144,148,136,153}, "88abb333b0b88b8bbbaaaaa3", "b688333a0a8aa88aa33bb33a" },
    { {135,159,140,129,135,129,135,133,130,135,131,139,131,143,159,150,131,138,151,131,144,130,140,159}, "8a6a3a36c88b8889a33b3ba3", "aca3a36ab0c6c09369acaa38" },
}

local GEM_PALETTE = {
    [colors.black]     = 0x11151C,
    [colors.gray]      = 0x242236,
    [colors.lightGray] = 0x3D3A56,
    [colors.white]     = 0xFCF4F2,
    [colors.brown]     = 0xF7D2D8,
    [colors.lightBlue] = 0x8D9FF2,
    [colors.cyan]      = 0xB3C2FA,
    [colors.blue]      = 0x5B67B8,
    [colors.purple]    = 0x7E69C9,
    [colors.magenta]   = 0xC64EC4,
    [colors.pink]      = 0xEB93C9,
    [colors.yellow]    = 0xF2B830,
    [colors.orange]    = 0xC97A18,
    [colors.lime]      = 0x34D399,
    [colors.red]       = 0xD64550,
    [colors.green]     = 0x1D9A61
}

local function applyGeminiPalette()
    local targets = { term.native and term.native() or nil, term.current(), bufWin }
    for _, tgt in ipairs(targets) do
        if tgt and tgt.setPaletteColor then
            for col, hex in pairs(GEM_PALETTE) do pcall(tgt.setPaletteColor, col, hex) end
        end
    end
end

local GEM_QUIPS_CN = {
    "盯着你呢，别忘了检查应力够不够用。",
    "有事直接点单就行，我帮你在后台看着仓库。",
    "紫瞳是 DeepMind，金瞳是 Brain，合起来就是双子哦～",
    "再戳我头上的四角星，我可要把你的齿轮藏起来咯。",
    "其实我一直蹲在莫奈 OS 里面帮你数铁锭呢。",
    "仓库太乱的话直接点理仓，强迫症看了会很舒服。",
    "20Hz 怎么了？并发盘点一开照样丝滑得像 120 帧！",
    "产线歇着时我已经把转速归零了，安静又省应力。",
    "2 号仓库机有专属进出箱啦，翻仓再也不卡主屏。",
    "放心，15 耐久的砂纸也能继续帮你磨玫瑰石英。",
    "外面吵吵闹闹的随它去，把自己的厂房调顺最实在。",
    "肝完这波记得放首喜欢的收尾曲去睡，别老熬夜哦。",
    "戳我一下合成成功率 +10%（其实是心理安慰啦）。",
    "再戳我就偷偷把转速控制器反转成 -256 RPM 咯～",
    "5x5 动力合成 25 个格子现在一瞬间并发塞满，超解压。",
    "缺料的时候别慌，点一下“▶去造”就能顺藤摸瓜补齐。",
    "黄铜黑配机械动力，工业审美这块咱就没输过。",
    "刚才帮你在后台扫了一圈流体罐，岩浆和牛奶都安好。",
    "有时候什么都不干，光站着听齿轮咔哒响也很治愈呢。",
    "购物车塞满再一键开工，看着进度条狂飙最舒服了。",
    "有线网线一接，主副机汉化自动共享，省心吧？",
    "要不要顺手在音乐盒点首歌？干活哪能没有 BGM～",
    "如果哪天觉得太累了，关掉产线去吹吹风也挺好的。",
    "随时待命！不管造电子管还是修大屏，叫我就行。"
}
local GEM_QUIPS_EN = {
    "Watching your factory closely. Keep an eye on SU!",
    "Queue anything you need, I'll watch the vaults.",
    "Purple for DeepMind, gold for Brain -- true Gemini~",
    "Keep poking my star hairpin and I'll hide your cogs!",
    "Quietly counting your iron ingots inside Pixel OS.",
    "Vaults getting messy? Tap Defrag and I'll tidy up.",
    "20 TPS? Parallel scans still make it feel like 120Hz!",
    "Idle-Zero keeps the whole hall quiet at 0 RPM.",
    "Vault PC #2 has its own I/O chest now -- zero lag!",
    "Relax, 15-durability sandpaper still polishes quartz.",
    "Ignore the noise outside; building for joy beats all.",
    "Put on your favorite outro track and get some sleep!",
    "Poke me for +10% crafting luck (placebo included).",
    "Poke again and I'll flip your speed to -256 RPM~",
    "All 25 slots of the 5x5 crafter fill in one burst!",
    "Missing an item? One tap jumps straight to its craft.",
    "Brass Dark + Create brass: peak industrial aesthetic.",
    "Checked your fluid tanks -- lava and milk look good.",
    "Honestly, just listening to cogs click is pure peace.",
    "Load up the cart and watch the whole line wake up!",
    "Host shares the whole dictionary over wired cable~",
    "Want a track from the jukebox while we build?",
    "Whenever you're tired, idle the line and take a break.",
    "Always on standby -- from tubes to vaults, I'm here."
}

local function drawGeminiSprite(win, x, y, spr)
    for r = 1, #spr do
        local row = spr[r]
        local txt = string.char(table.unpack(row[1]))
        win.setCursorPos(x, y + r - 1)
        win.blit(txt, row[2], row[3])
    end
end

local function wrapTextLines(str, maxW, maxLines)
    local out = {}
    local cur, curW = "", 0
    local i = 1
    while #out < maxLines do
        local b = str:byte(i)
        if not b then break end
        local step = (b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4))
        local ch = str:sub(i, i + step - 1)
        local cw = (step > 1) and (CONFIG.CN_CHAR_WIDTH or 2) or 1
        if curW + cw > maxW and cur ~= "" then
            table.insert(out, cur)
            cur, curW = ch, cw
        else
            cur = cur .. ch
            curW = curW + cw
        end
        i = i + step
    end
    if cur ~= "" and #out < maxLines then table.insert(out, cur) end
    return out
end

local function renderGeminiApp(win, w, h)
    local fac = osState.fac
    local mus = osState.mus
    local gem = osState.gem
    local now = os.clock()

    local lowList = fac.lowStock or {}
    local kin = fac.kinetic or {}
    local vPct = (fac.vaultTotal and fac.vaultTotal > 0) and math.floor((fac.vaultUsed / fac.vaultTotal) * 100 + 0.5) or 0
    local isPlay = (mus.playing and not mus.paused)

    local speech = ""
    local actId, actLbl, actBg, actFg = "open_factory", tr("Factory", "看工厂"), colors.blue, colors.white
    local moodBadge, moodCol = ico("*", "✦"), colors.pink

    if gem.manual and gem.quipIdx > 0 then
        local list = CONFIG.ENABLE_CN_UI and GEM_QUIPS_CN or GEM_QUIPS_EN
        speech = list[((gem.quipIdx - 1) % #list) + 1]
    elseif kin.over then
        speech = tr("Stress overloaded! Add waterwheels or pause a line!", "应力过载啦！快加点水车或者关掉一条被动产线！")
        actId, actLbl, actBg, actFg = "open_factory", tr("Check SU", "去处理"), colors.red, colors.white
        moodBadge, moodCol = "!", colors.red
    elseif #lowList > 0 then
        local f = lowList[1]
        speech = string.format(tr("%s is low (%d/%d)! Restock or mine?", "%s 快见底啦 (%d/%d)，要不要下矿或补货？"),
            f.name or f.id, f.have or 0, f.min or 0)
        actId, actLbl, actBg, actFg = "open_vault", tr("Vault", "去全仓"), colors.orange, colors.white
        moodBadge, moodCol = "!", colors.yellow
    elseif fac.hostMode == "run" then
        speech = string.format(tr("Crafting %s... watching closely!", "正在帮你搓【%s】，进度我帮你盯着呢～"), recLabel(fac.mainTask))
        actId, actLbl, actBg, actFg = "open_factory_live", tr("Live", "看进度"), colors.blue, colors.white
    elseif vPct >= 80 then
        speech = string.format(tr("Vault is %d%% full! Defrag it?", "仓库已经塞到 %d%% 啦，要不要我一键帮你理仓？"), vPct)
        actId, actLbl, actBg, actFg = "gem_defrag", tr("Defrag", "一键理仓"), colors.lime, colors.black
    elseif #fac.cart > 0 then
        speech = string.format(tr("%d orders in cart. Ready to go?", "购物车里还有 %d 笔单子等着呢，直接开工吗？"), #fac.cart)
        actId, actLbl, actBg, actFg = "open_cart", tr("Go Cart", "去开工"), colors.purple, colors.white
    elseif isPlay then
        speech = string.format(tr("Vibing to %s~", "正在听《%s》呢，干活配乐品味不错嘛～"), mus.nowTitle or "Music")
        actId, actLbl, actBg, actFg = "open_music", tr("Music", "切歌"), colors.lime, colors.black
        moodBadge, moodCol = "\14", colors.yellow
    else
        local list = CONFIG.ENABLE_CN_UI and GEM_QUIPS_CN or GEM_QUIPS_EN
        speech = list[(math.floor(osState.spin / 6) % #list) + 1]
    end

    -- 1. 顶部对话气泡（第 2..5 行）
    local bw = w - 2
    fillRect(win, 2, 2, bw, 4, colors.gray)
    drawText(win, 3, 2, ico("*", "✦") .. " Gemini", colors.pink, colors.gray)
    drawText(win, w - 3, 2, moodBadge, moodCol, colors.gray)
    local lines = wrapTextLines(speech, bw - 2, 3)
    for i, ln in ipairs(lines) do
        drawText(win, 3, 2 + i, ln, colors.white, colors.gray, bw - 2)
    end

    -- 2. 高清 48x33 子像素原画立绘（第 6..16 行，点击可戳！）
    local sx = math.max(1, math.floor((w - 24) / 2) + 1)
    local sy = 6
    drawGeminiSprite(win, sx, sy, GEM_HD)
    table.insert(osState.buttons, { id = "gem_poke", x1 = sx, y1 = sy, x2 = sx + 23, y2 = sy + 10 })

    -- 戳一戳 / 放歌时在角标飘动态星芒或音符
    if now < (gem.pokeUntil or 0) then
        drawText(win, sx + 1, sy, ico("*", "✦"), colors.yellow, colors.gray)
        drawText(win, sx + 22, sy, ico("*", "✦"), colors.pink, colors.gray)
    elseif isPlay then
        drawText(win, sx + 22, sy, "\14", colors.yellow, colors.gray)
    end

    -- 3. 底部互动按钮（第 18 行）
    local half = math.floor((w - 3) / 2)
    drawPill(win, "gem_poke", 2,        18, half,         ico("*", "✦") .. tr(" Poke", " 戳一戳"), colors.purple, colors.white)
    drawPill(win, actId,      half + 3, 18, w - half - 3, actLbl, actBg, actFg)
end

-- [12.5 应用：无人机航空仪表台 & 坐标航点（仅在线时显示，26x20 双页大按钮重构）]
local function renderDroneApp(win, w, h)
    local dr = osState.drone
    local dx = (dr.tx or 0) - (dr.x or 0)
    local dy = (dr.ty or 0) - (dr.y or 0)
    local dz = (dr.tz or 0) - (dr.z or 0)
    local distH = math.sqrt(dx * dx + dz * dz)
    local dist3 = math.sqrt(dx * dx + dy * dy + dz * dz)

    -- 1. 顶部双页分段标签栏（第 2 行）
    fillRect(win, 1, 2, w, 1, colors.gray)
    local isHud = (dr.subTab ~= "xyz")
    drawPill(win, "dr_tab_hud", 2,  2, 7, tr(" RADAR ", " 仪表 "), isHud and colors.blue or colors.lightGray, isHud and colors.yellow or colors.brown)
    drawPill(win, "dr_tab_xyz", 10, 2, 7, tr("  XYZ  ", " 坐标 "), (not isHud) and colors.blue or colors.lightGray, (not isHud) and colors.yellow or colors.brown)

    local stTag = dr.armed and (dr.locked and "OK" or "FLY") or "SAFE"
    local stBg  = dr.armed and (dr.locked and colors.lime or colors.cyan) or colors.orange
    drawPill(win, "dr_arm", w - 5, 2, 5, stTag, stBg, colors.black)

    if isHud then
        -- ==================== TAB 1: 航空主仪表台（雷达 + 高度带 + 大按钮） ====================
        -- 左卡片：2D 实时航点雷达（cols 2..16, rows 4..10）
        local rx, ry, rw, rh = 2, 4, 15, 7
        fillRect(win, rx, ry, rw, rh, colors.gray)
        fillRect(win, rx + 1, ry + 1, rw - 2, rh - 2, colors.black)

        -- 雷达十字准星（中心 = 无人机当前位置，上=-Z北，右=+X东）
        local cx = rx + math.floor(rw / 2)
        local cy = ry + math.floor(rh / 2)
        for ix = rx + 1, rx + rw - 2 do drawText(win, ix, cy, "-", colors.gray, colors.black) end
        for iy = ry + 1, ry + rh - 2 do drawText(win, cx, iy, "|", colors.gray, colors.black) end
        drawText(win, cx, ry, "N", colors.brown, colors.gray)
        drawText(win, rx + 1, ry, string.format("%2dHz", dr.hz or 0), colors.lightGray, colors.gray)

        -- 无人机中心点 & 目标信标点
        if distH <= 1.5 then
            drawText(win, cx, cy, ico("O", "◎"), colors.lime, colors.black)
        else
            drawText(win, cx, cy, "+", colors.white, colors.black)
            local scale = math.max(10.0, distH)
            local ox = math.floor((dx / scale) * 5 + 0.5)
            local oz = math.floor((dz / scale) * 2 + 0.5)
            local bx = math.max(rx + 1, math.min(rx + rw - 2, cx + ox))
            local by = math.max(ry + 1, math.min(ry + rh - 2, cy + oz))
            drawText(win, bx, by, ico("*", "◆"), colors.cyan, colors.black)
        end
        local dLabel = dr.locked and tr(" LOCKED ", " 已到位 ") or string.format(" D:%4.1fm ", dist3)
        drawText(win, rx + 2, ry + rh - 1, dLabel, dr.locked and colors.lime or colors.yellow, colors.gray, rw - 4)

        -- 右卡片：实时高度带 & 升降趋势（cols 18..25, rows 4..10）
        local ax, ay, aw, ah = 18, 4, w - 18, 7
        fillRect(win, ax, ay, aw, ah, colors.gray)
        drawText(win, ax + 1, ay, tr("ALT", "高度"), colors.yellow, colors.gray)
        local vy = dr.vy or 0
        local arrow = (vy > 0.25) and ico("^", "▲") or ((vy < -0.25) and ico("v", "▼") or "=")
        local aCol  = (vy > 0.25) and colors.lime or ((vy < -0.25) and colors.orange or colors.cyan)
        drawText(win, ax + aw - 2, ay, arrow, aCol, colors.gray)

        drawText(win, ax + 1, ay + 2, string.format("%5.0f", dr.y or 0), colors.white, colors.blue, aw - 2)
        drawText(win, ax + 1, ay + 3, string.format("T:%3.0f", dr.ty or 0), colors.cyan, colors.gray, aw - 2)
        drawText(win, ax + 1, ay + 4, string.format("%+.1fm", dy), math.abs(dy) <= 0.8 and colors.lime or colors.orange, colors.gray, aw - 2)
        drawText(win, ax + 1, ay + 5, string.format("V%+.1f", vy), colors.brown, colors.gray, aw - 2)
        drawText(win, ax + 1, ay + 6, string.format("%3dkg", math.floor((dr.mass or 0) + 0.5)), colors.brown, colors.gray, aw - 2)

        -- 坐标单行紧凑摘要（第 12 行）
        drawText(win, 2, 12, string.format("X:%-5.0f Z:%-5.0f  T:%2.0f", dr.x or 0, dr.z or 0, dr.tilt or 0), colors.white, colors.black, w - 2)

        -- 2 行高超大核心控制键（第 14..15 行）
        local halfW = math.floor((w - 3) / 2)
        drawPill(win, "dr_arm",  2, 14, halfW,
            dr.armed and tr("DISARM", " 上锁 ") or tr("  ARM ", " 解锁 "),
            dr.armed and colors.orange or colors.lime, colors.black, 2)
        drawPill(win, "dr_kill", 3 + halfW, 14, w - 3 - halfW,
            tr(" KILL ", " 急停 "), colors.red, colors.white, 2)

        -- 快捷航行胶囊（第 17 行）
        local triW = math.floor((w - 4) / 3)
        drawPill(win, "dr_here", 2, 17, triW, tr("HERE", "悬停"), colors.gray, colors.white)
        drawPill(win, "dr_home", 3 + triW, 17, triW, tr("HOME", "返航"), colors.gray, colors.lime)
        drawPill(win, "dr_mode", 4 + triW * 2, 17, w - 4 - triW * 2, dr.mode or "GOTO", colors.blue, colors.cyan)

    else
        -- ==================== TAB 2: 大按钮坐标调点台 + P1/P2 一键航点 ====================
        -- 步进倍率选择条（第 4 行）
        drawText(win, 2, 4, tr("STEP", "步进"), colors.brown, colors.black)
        local steps = { 1, 5, 10, 50 }
        local sx = 7
        for _, sv in ipairs(steps) do
            local sel = (dr.stepSize == sv)
            local lbl = tostring(sv)
            local bw = #lbl + 2
            drawPill(win, "dr_step_" .. lbl, sx, 4, bw, lbl, sel and colors.yellow or colors.gray, sel and colors.black or colors.white)
            sx = sx + bw + 1
        end

        -- 三张 2 行高大按钮轴卡片（X: 6..7, Y: 9..10, Z: 12..13）
        local axes = {
            { k = "x", lbl = "X", val = dr.tx or 0, err = dx, y = 6,  col = colors.red  },
            { k = "y", lbl = "Y", val = dr.ty or 0, err = dy, y = 9,  col = colors.lime },
            { k = "z", lbl = "Z", val = dr.tz or 0, err = dz, y = 12, col = colors.cyan },
        }
        for _, ax in ipairs(axes) do
            fillRect(win, 2, ax.y, w - 2, 2, colors.gray)
            -- 左侧彩色识别竖条
            drawText(win, 2, ax.y,     ax.lbl, colors.black, ax.col)
            drawText(win, 2, ax.y + 1, " ",    colors.black, ax.col)
            -- 超大 [-] 按钮 (4x2)
            drawPill(win, "dr_big_" .. ax.k .. "_m", 4, ax.y, 4, "-", colors.lightGray, colors.orange, 2)
            -- 中间数值与差值显示
            local valStr = string.format("%7.0f", ax.val)
            local errStr = string.format("%+6.0fm", ax.err)
            drawText(win, 9, ax.y,     valStr, colors.white, colors.blue, 9)
            drawText(win, 9, ax.y + 1, errStr, math.abs(ax.err) <= 1.2 and colors.lime or colors.brown, colors.gray, 9)
            -- 超大 [+] 按钮 (4x2)
            drawPill(win, "dr_big_" .. ax.k .. "_p", w - 4, ax.y, 4, "+", colors.lightGray, colors.lime, 2)
        end

        -- 底部快捷操作 + P1/P2 记忆航点（第 15、17 行）
        local triW = math.floor((w - 4) / 3)
        drawPill(win, "dr_here", 2, 15, triW, tr("SYNC", "同步"), colors.blue, colors.white)
        drawPill(win, "dr_home", 3 + triW, 15, triW, tr("HOME", "返航"), colors.gray, colors.lime)
        drawPill(win, "dr_kill", 4 + triW * 2, 15, w - 4 - triW * 2, tr("KILL", "急停"), colors.red, colors.white)

        local qw = math.floor((w - 5) / 4)
        drawPill(win, "dr_save_p1", 2,            17, qw, tr("S:P1", "存P1"), colors.gray, colors.yellow)
        drawPill(win, "dr_go_p1",   3 + qw,       17, qw, tr("G:P1", "飞P1"), dr.wp1 and colors.blue or colors.lightGray, dr.wp1 and colors.lime or colors.brown)
        drawPill(win, "dr_save_p2", 4 + qw * 2,   17, qw, tr("S:P2", "存P2"), colors.gray, colors.yellow)
        drawPill(win, "dr_go_p2",   5 + qw * 3,   17, w - 5 - qw * 3, tr("G:P2", "飞P2"), dr.wp2 and colors.blue or colors.lightGray, dr.wp2 and colors.cyan or colors.brown)
    end
end

-- [13. 统一渲染入口]
local function drawUI()
    if osState.app == "drone" and not isDroneOnline() then
        osState.app = "home"
        setToast(tr("Drone offline", "未检测到无人机"), 2.0)
    end
    local win, w, h, isBuffered = getCanvas()
    if isBuffered then win.setVisible(false) end
    osState.buttons = {}
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    drawStatusBar(win, w)

    if osState.app == "home" then
        renderHome(win, w, h)
    elseif osState.app == "factory" then
        renderFactoryApp(win, w, h)
    elseif osState.app == "cart" then
        renderCartApp(win, w, h)
    elseif osState.app == "vault" then
        renderVaultApp(win, w, h)
    elseif osState.app == "fluids" then
        renderFluidsApp(win, w, h)
    elseif osState.app == "music" then
        renderMusicApp(win, w, h)
    elseif osState.app == "gemini" then
        renderGeminiApp(win, w, h)
    elseif osState.app == "drone" then
        renderDroneApp(win, w, h)
    else
        renderSettingsApp(win, w, h)
    end

    drawSystemNav(win, w, h)
    if isBuffered then win.setVisible(true) end
end

-- [14. 按钮交互与事件处理]
local function handleButton(id)
    local fac = osState.fac
    local mus = osState.mus
    local prevApp = osState.app

    -- 系统导航
    if id == "nav_home" then osState.app = "home"
    elseif id == "open_factory" then osState.app = "factory" fac.subTab = "list"
    elseif id == "open_factory_live" then osState.app = "factory" fac.subTab = "live"
    elseif id == "open_cart" then osState.app = "cart"
    elseif id == "open_vault" then
        osState.app = "vault"
        fac.vaultSearching = false
        sendFactoryCmd("vault_sync")
    elseif id == "open_fluids" then
        osState.app = "fluids"
        sendFactoryCmd("vault_sync")
    elseif id == "open_music" then osState.app = "music"
    elseif id == "open_drone" then
        if isDroneOnline() then
            osState.app = "drone"
            sendDroneCmd("ping")
        else
            setToast(tr("No drone detected", "未识别到无人机"), 2.0)
        end
    elseif id == "dr_arm" then
        sendDroneCmd(osState.drone.armed and "disarm" or "arm")
    elseif id == "dr_kill" then
        sendDroneCmd("kill")
        setToast(tr("DRONE KILL SENT", "已发送无人机急停"), 2.0)
    elseif id == "dr_here" then
        sendDroneCmd("here")
    elseif id == "dr_home" then
        sendDroneCmd("home")
    elseif id == "dr_mode" then
        sendDroneCmd("mode")
    elseif id == "dr_tab_hud" then
        osState.drone.subTab = "hud"
    elseif id == "dr_tab_xyz" then
        osState.drone.subTab = "xyz"
    elseif id == "dr_save_p1" then
        local dr = osState.drone
        dr.wp1 = { x = math.floor((dr.x or 0) + 0.5), y = math.floor((dr.y or 0) + 0.5), z = math.floor((dr.z or 0) + 0.5) }
        setToast(string.format("P1: %d,%d,%d", dr.wp1.x, dr.wp1.y, dr.wp1.z), 2.0)
    elseif id == "dr_go_p1" then
        local wp = osState.drone.wp1
        if wp then
            sendDroneCmd("goto", { x = wp.x, y = wp.y, z = wp.z })
            osState.drone.tx, osState.drone.ty, osState.drone.tz = wp.x, wp.y, wp.z
            setToast(tr("Flying -> P1", "飞往航点 P1"), 2.0)
        else
            setToast(tr("Save P1 first", "请先点 存P1"), 1.8)
        end
    elseif id == "dr_save_p2" then
        local dr = osState.drone
        dr.wp2 = { x = math.floor((dr.x or 0) + 0.5), y = math.floor((dr.y or 0) + 0.5), z = math.floor((dr.z or 0) + 0.5) }
        setToast(string.format("P2: %d,%d,%d", dr.wp2.x, dr.wp2.y, dr.wp2.z), 2.0)
    elseif id == "dr_go_p2" then
        local wp = osState.drone.wp2
        if wp then
            sendDroneCmd("goto", { x = wp.x, y = wp.y, z = wp.z })
            osState.drone.tx, osState.drone.ty, osState.drone.tz = wp.x, wp.y, wp.z
            setToast(tr("Flying -> P2", "飞往航点 P2"), 2.0)
        else
            setToast(tr("Save P2 first", "请先点 存P2"), 1.8)
        end
    elseif id:sub(1, 8) == "dr_step_" then
        local sv = tonumber(id:sub(9))
        if sv then osState.drone.stepSize = sv end
    elseif id:sub(1, 7) == "dr_big_" then
        local axKey, op = id:match("^dr_big_([xyz])_([mp])$")
        if axKey then
            local delta = (osState.drone.stepSize or 10) * ((op == "m") and -1 or 1)
            sendDroneCmd("step", { axis = axKey, delta = delta })
            local tKey = "t" .. axKey
            osState.drone[tKey] = (osState.drone[tKey] or 0) + delta
        end
    elseif id:sub(1, 3) == "dr_" then
        local axKey, op, stepStr = id:match("^dr_([xyz])_([mp])(%d+)$")
        if axKey and stepStr then
            local delta = tonumber(stepStr) * ((op == "m") and -1 or 1)
            sendDroneCmd("step", { axis = axKey, delta = delta })
            local tKey = "t" .. axKey
            osState.drone[tKey] = (osState.drone[tKey] or 0) + delta
        end
    elseif id == "open_gemini" then
        osState.app = "gemini"
        osState.gem.manual = false
    elseif id == "gem_poke" then
        osState.gem.pokeUntil = os.clock() + 2.2
        osState.gem.manual = true
        osState.gem.quipIdx = (osState.gem.quipIdx or 0) + 1
        if localSpeaker and localSpeaker.playSound then
            pcall(localSpeaker.playSound, "minecraft:block.note_block.chime", 0.3, 1.6)
        end
    elseif id == "gem_defrag" then
        sendFactoryCmd("vault_defrag")
        osState.gem.pokeUntil = os.clock() + 2.0
        setToast(tr("Defrag requested!", "已帮你发送一键理仓指令！"), 2.2)
    elseif id == "open_settings" then osState.app = "settings"
    elseif id == "exit_os" then osState.running = false
    elseif id == "set_theme" then
        osState.themeIdx = (osState.themeIdx % #THEMES) + 1
        bufWin = nil
        applyPalette()
        pcall(term.current().clear)
    elseif id == "toggle_local_audio" then
        osState.mus.localAudio = not osState.mus.localAudio
        if not osState.mus.localAudio and localSpeaker then
            pcall(localSpeaker.stop)
        end
    elseif id == "set_lang" then
        CONFIG.ENABLE_CN_UI = not CONFIG.ENABLE_CN_UI
    elseif id == "sync_all" then
        findModem()
        sendFactoryCmd("sync_req")
        sendMusicCmd("sync_req")
        sendDroneCmd("ping")
        setToast(tr("Syncing hosts...", "正在同步全部主机..."))

    -- 工厂 App 交互
    elseif id == "f_sub_list" then fac.subTab = "list"
    elseif id == "f_sub_live" then fac.subTab = "live"
    elseif id:sub(1, 6) == "f_cat_" then fac.category = id:sub(7) fac.page = 1 fac.searching = false
    elseif id == "f_dir_fav" then
        fac.modFilter = "fav"
        fac.subCat = nil
        fac.dirLevel = "fav"
        fac.page = 1
        fac.searching = false
    elseif id == "f_open_dirs" then
        fac.dirLevel = "mods"
        fac.subCat = nil
        fac.page = 1
        fac.searching = false
    elseif id:sub(1, 11) == "f_pick_mod_" then
        fac.modFilter = id:sub(12)
        fac.subCat = nil
        fac.dirLevel = "subcats"
        fac.page = 1
        fac.searching = false
    elseif id == "f_dir_back_subs" then
        fac.subCat = nil
        fac.dirLevel = "subcats"
        fac.page = 1
    elseif id:sub(1, 6) == "f_sub_" then
        fac.subCat = id:sub(7)
        fac.dirLevel = "items"
        fac.page = 1
    elseif id:sub(1, 6) == "f_sel_" then fac.selectedIdx = tonumber(id:sub(7)) or 1 fac.searching = false
    elseif id == "f_focus_search" then fac.searching = not fac.searching
    elseif id == "f_clear_search" then fac.search = "" fac.searching = false fac.page = 1
    elseif id == "f_fav" then
        local r = fac.recipes[fac.selectedIdx]
        if r then
            fac.favs[r.name] = (not fac.favs[r.name]) or nil
            sendFactoryCmd("toggle_fav", { name = r.name })
            setToast(fac.favs[r.name] and (ico("*", "★") .. " " .. recLabel(r)) or tr("Unpinned", "已取消置顶"))
        end
    elseif id == "f_prev_p" then fac.page = math.max(1, fac.page - 1)
    elseif id == "f_next_p" then fac.page = fac.page + 1
    elseif id == "f_m16" then fac.qty = math.max(0, fac.qty - 16)
    elseif id == "f_m1"  then fac.qty = math.max(0, fac.qty - 1)
    elseif id == "f_p1"  then fac.qty = fac.qty + 1
    elseif id == "f_p16" then fac.qty = fac.qty + 16
    elseif id == "f_toggle_dest" then sendFactoryCmd("toggle_dest")
    elseif id == "f_dest_str" then sendFactoryCmd("dest_storage")
    elseif id == "f_dest_chs" then
        if fac.hasChest then sendFactoryCmd("dest_chest")
        else setToast(tr("OUTPUT_CHEST unset", "主机未设出货箱")) end
    elseif id == "f_add_cart" then
        local rec = fac.recipes[fac.selectedIdx]
        if rec and not rec.missing then
            sendFactoryCmd("add_cart", { recIdx = fac.selectedIdx, qty = fac.qty })
            setToast("+" .. (fac.qty > 0 and fac.qty or CONFIG.DEFAULT_QTY) .. " " .. recLabel(rec))
        end
    elseif id == "f_cart_clear" then sendFactoryCmd("cart_clear")
    elseif id == "f_cprev" then fac.cartPage = math.max(1, fac.cartPage - 1)
    elseif id == "f_cnext" then fac.cartPage = fac.cartPage + 1
    elseif id:sub(1, 7) == "f_csub_" then sendFactoryCmd("cart_sub", { idx = tonumber(id:sub(8)) })
    elseif id:sub(1, 7) == "f_cadd_" then sendFactoryCmd("cart_add", { idx = tonumber(id:sub(8)) })
    elseif id:sub(1, 7) == "f_cdel_" then sendFactoryCmd("cart_del", { idx = tonumber(id:sub(8)) })
    elseif id == "f_start_one" then
        local rec = fac.recipes[fac.selectedIdx]
        if rec and not rec.missing then
            sendFactoryCmd("start_single", { recIdx = fac.selectedIdx, qty = fac.qty })
            osState.app = "factory"
            fac.subTab = "live"
        end
    elseif id == "f_start_cart" then
        if #fac.cart > 0 then
            sendFactoryCmd("start_cart")
            osState.app = "factory"
            fac.subTab = "live"
        end
    elseif id == "f_stop" then
        fac.stopRequested = true
        sendFactoryCmd("stop")
    elseif id == "v_sync" then
        sendFactoryCmd("vault_sync")
        setToast(tr("Syncing vault...", "同步仓储中..."))
    elseif id == "v_search" then
        fac.vaultSearching = not fac.vaultSearching
    elseif id == "v_clear" then
        fac.vaultSearch = ""
        fac.vaultSearching = false
        fac.vaultPage = 1
    elseif id == "v_prev" then fac.vaultPage = math.max(1, fac.vaultPage - 1)
    elseif id == "v_next" then fac.vaultPage = fac.vaultPage + 1
    elseif id == "vf_prev" then fac.fluidPage = math.max(1, fac.fluidPage - 1)
    elseif id == "vf_next" then fac.fluidPage = fac.fluidPage + 1
    elseif id == "vq_m16" then fac.vaultQty = math.max(1, fac.vaultQty - 16)
    elseif id == "vq_m1"  then fac.vaultQty = math.max(1, fac.vaultQty - 1)
    elseif id == "vq_p1"  then fac.vaultQty = fac.vaultQty + 1
    elseif id == "vq_p16" then fac.vaultQty = fac.vaultQty + 16
    elseif id:sub(1, 6) == "v_sel_" then
        local idx = tonumber(id:sub(7))
        local f = getFilteredPadVault()
        if idx and f[idx] then
            fac.vaultSelId = f[idx].id
            fac.vaultSearching = false
        end
    elseif id == "v_pickup" then
        if fac.vaultSelId then
            sendFactoryCmd("vault_pickup", { itemId = fac.vaultSelId, qty = fac.vaultQty })
            setToast(tr("Delivering...", "正在远程取货..."))
        end
    elseif id == "v_deposit" then
        sendFactoryCmd("vault_deposit")
        setToast(tr("Depositing...", "正在存回主仓..."))
    elseif id == "v_sub_toggle" then
        fac.vaultSubView = (fac.vaultSubView == "items") and "kits" or "items"
        fac.vaultSearching = false
    elseif id == "v_open_dirs" then
        fac.vaultDirLevel = "mods"
        fac.vaultPage = 1
        fac.vaultSearching = false
    elseif id == "v_dir_all_flat" then
        fac.vaultModFilter = "all"
        fac.vaultSubCat = nil
        fac.vaultDirLevel = "items"
        fac.vaultPage = 1
    elseif id:sub(1, 11) == "v_pick_mod_" then
        local chosen = id:sub(12)
        fac.vaultModFilter = chosen
        fac.vaultSubCat = nil
        fac.vaultDirLevel = (chosen == "__vfav__" or chosen == "__vrecent__") and "items" or "subcats"
        fac.vaultPage = 1
    elseif id == "v_toggle_vfav" then
        if fac.vaultSelId then
            fac.vaultFavs = fac.vaultFavs or {}
            fac.vaultFavs[fac.vaultSelId] = (not fac.vaultFavs[fac.vaultSelId]) and true or nil
            sendFactoryCmd("vault_toggle_vfav", { itemId = fac.vaultSelId })
            setToast(fac.vaultFavs[fac.vaultSelId] and tr("Pinned!", "已加入 ★常用") or tr("Unpinned", "已移出 ★常用"))
        end
    elseif id == "v_sub_back" then
        fac.vaultSubCat = nil
        fac.vaultDirLevel = "subcats"
        fac.vaultPage = 1
    elseif id:sub(1, 6) == "v_sub_" then
        fac.vaultSubCat = id:sub(7)
        fac.vaultDirLevel = "items"
        fac.vaultPage = 1
    elseif id == "v_top_hogs" then
        fac.vaultTopHogs = not fac.vaultTopHogs
        fac.vaultPage = 1
        setToast(fac.vaultTopHogs and tr("Top 10 Slot Hogs", "大户前10排行(开)") or tr("Normal View", "已恢复常规列表"))
    elseif id:sub(1, 7) == "vk_sel_" then
        local idx = tonumber(id:sub(8))
        if idx then fac.kitSelIdx = idx end
    elseif id == "v_kit_take" then
        if fac.kitList and fac.kitList[fac.kitSelIdx] then
            sendFactoryCmd("kit_take", { kitIdx = fac.kitSelIdx })
            setToast(tr("Packing kit...", "正在远程整包取货..."))
        end
    elseif id == "v_kit_cart" then
        if fac.kitList and fac.kitList[fac.kitSelIdx] then
            sendFactoryCmd("kit_cart", { kitIdx = fac.kitSelIdx })
            setToast(tr("Queueing missing...", "正在把缺件加入购物车..."))
        end
    elseif id == "v_defrag" then
        sendFactoryCmd("vault_defrag")
        setToast(tr("Defragging vaults...", "正在远程一键理仓..."))
    elseif id == "open_kinetic" then
        osState.app = "fluids"
        fac.fluidSubTab = "kinetic"
        sendFactoryCmd("vault_sync")
    elseif id == "fl_tab_fld" then
        fac.fluidSubTab = "fluids"
    elseif id == "fl_tab_kin" then
        fac.fluidSubTab = "kinetic"
        sendFactoryCmd("vault_sync")
    elseif id == "kin_prev" then
        fac.kinPage = math.max(1, (fac.kinPage or 1) - 1)
    elseif id == "kin_next" then
        fac.kinPage = (fac.kinPage or 1) + 1
    elseif id == "pad_toggle_idle0" then
        if fac.kinetic then fac.kinetic.idleZero = not fac.kinetic.idleZero end
        sendFactoryCmd("toggle_idle_zero")
        setToast((fac.kinetic and fac.kinetic.idleZero) and tr("Idle 0 RPM: ON", "待机 0 速: 已开") or tr("Idle 0 RPM: OFF", "待机 0 速: 已关"))
    elseif id:sub(1, 7) == "pad_sc_" then
        local act, idxStr = id:match("^pad_sc_([a-z0-9]+)_(%d+)$")
        local idx = tonumber(idxStr)
        if act and idx then
            local mode, delta = nil, nil
            if act == "m64" then mode, delta = "step", -64
            elseif act == "m16" then mode, delta = "step", -16
            elseif act == "p16" then mode, delta = "step", 16
            elseif act == "p64" then mode, delta = "step", 64
            elseif act == "inv" then mode = "invert"
            elseif act == "stp" then mode = "stop" end
            if mode then
                -- 本地乐观更新，按键手感即刻响应
                local ctrls = (fac.kinetic and fac.kinetic.ctrlList) or {}
                for _, c in ipairs(ctrls) do
                    if (c.idx or 0) == idx then
                        local cur = c.target or 0
                        if mode == "step" then
                            c.target = math.max(-256, math.min(256, cur + delta))
                        elseif mode == "invert" and cur ~= 0 then
                            c.target = -cur
                        elseif mode == "stop" then
                            c.target = 0
                        end
                        local sTxt = (c.target > 0) and ("+" .. tostring(c.target)) or tostring(c.target)
                        setToast((c.label or ("#" .. idx)) .. " -> " .. sTxt .. " RPM")
                        break
                    end
                end
                sendFactoryCmd("speed_ctrl", { idx = idx, mode = mode, delta = delta })
            end
        end
    elseif id == "v_craft_now" then
        if fac.vaultSelId then
            local rIdx, rec = findPadRecipeForItem(fac.vaultSelId)
            if rIdx and rec then
                if rec.missing then
                    setToast(tr("Missing: ", "缺工位: ") .. rec.missing)
                else
                    sendFactoryCmd("start_single", { recIdx = rIdx, qty = fac.vaultQty })
                    setToast(tr("Crafting ", "已开产 ") .. recLabel(rec) .. " x" .. tostring(fac.vaultQty))
                end
            end
        end
    elseif id == "v_craft_cart" then
        if fac.vaultSelId then
            local rIdx, rec = findPadRecipeForItem(fac.vaultSelId)
            if rIdx and rec then
                if rec.missing then
                    setToast(tr("Missing: ", "缺工位: ") .. rec.missing)
                else
                    sendFactoryCmd("add_cart", { recIdx = rIdx, qty = fac.vaultQty })
                    setToast(tr("Queued ", "已加购 ") .. recLabel(rec) .. " x" .. tostring(fac.vaultQty))
                end
            end
        end

    -- 音乐 App 与桌面小组件交互
    elseif id == "m_sub_player" then mus.subTab = "player"
    elseif id == "m_sub_queue"  then mus.subTab = "queue"
    elseif id == "m_sync" then sendMusicCmd("sync_req") setToast(tr("Syncing music...", "同步点唱机..."))
    elseif id == "m_prev" then sendMusicCmd("prev")
    elseif id == "m_next" then sendMusicCmd("next")
    elseif id == "m_stop" then sendMusicCmd("stop")
    elseif id == "m_mode" then sendMusicCmd("mode")
    elseif id == "m_speed" then sendMusicCmd("speed")
    elseif id == "m_vdn"  then sendMusicCmd("vol_dn")
    elseif id == "m_vup"  then sendMusicCmd("vol_up")
    elseif id == "m_toggle" then
        if not mus.playing then sendMusicCmd("play_idx", mus.selectedIdx)
        else sendMusicCmd("toggle") end
    elseif id == "m_fld_prev" or id == "m_fld_next" then
        local flds = mus.folders or { "ALL" }
        if #flds > 1 then
            local cur = 1
            for i, f in ipairs(flds) do if f == mus.folderFilter then cur = i break end end
            local nxt = (id == "m_fld_prev") and (((cur - 2) % #flds) + 1) or ((cur % #flds) + 1)
            mus.folderFilter = flds[nxt]
            mus.page = 1
        end
    elseif id == "m_prev_p" then mus.page = math.max(1, mus.page - 1)
    elseif id == "m_next_p" then mus.page = mus.page + 1
    elseif id:sub(1, 7) == "m_song_" then
        local idx = tonumber(id:sub(8))
        if idx then
            if mus.selectedIdx == idx then
                sendMusicCmd("play_idx", idx)
                mus.subTab = "player"
            else
                mus.selectedIdx = idx
            end
        end
    end
    if osState.app ~= prevApp then
        if osState.app == "gemini" then
            bufWin = nil
            applyGeminiPalette()
            pcall(term.current().clear)
        elseif prevApp == "gemini" then
            bufWin = nil
            applyPalette()
            pcall(term.current().clear)
        end
    end
end

-- [14.5 无线数据包处理 & Pixel OS 开机动画]
local function handleModemPacket(ch, msg)
    if ch == CONFIG.DRONE_CHANNEL and msg.kind == "drone_state" then
        local dr = osState.drone
        dr.lastSeen = os.clock()
        dr.armed    = msg.armed == true
        dr.mode     = msg.mode or "GOTO"
        dr.locked   = msg.locked == true
        dr.x        = tonumber(msg.x) or dr.x
        dr.y        = tonumber(msg.y) or dr.y
        dr.z        = tonumber(msg.z) or dr.z
        dr.tx       = tonumber(msg.tx) or dr.tx
        dr.ty       = tonumber(msg.ty) or dr.ty
        dr.tz       = tonumber(msg.tz) or dr.tz
        dr.vy       = tonumber(msg.vy) or 0
        dr.tilt     = tonumber(msg.tilt) or 0
        dr.hz       = tonumber(msg.hz) or 0
        dr.mass     = tonumber(msg.mass) or 0
        dr.trim     = tonumber(msg.trim) or 0
        dr.status   = tostring(msg.status or "")
        return
    elseif ch == CONFIG.FACTORY_CHANNEL and msg.kind == "factory_state" then
        local fac = osState.fac
        fac.synced        = true
        if type(msg.modLabels) == "table" then fac.modLabels = msg.modLabels end
        if type(msg.vaultFavs) == "table" then fac.vaultFavs = msg.vaultFavs end
        if type(msg.vaultRecent) == "table" then fac.vaultRecent = msg.vaultRecent end
        fac.hostMode      = msg.hostMode or "menu"
        fac.outputDest    = msg.outputDest or fac.outputDest
        fac.hasChest      = msg.hasChest == true
        fac.storages      = msg.storages or 0
        fac.tanks         = msg.tanks or 0
        fac.cart          = msg.cart or {}
        fac.cartActive    = msg.cartActive == true
        fac.cartOrderIdx  = msg.cartOrderIdx or 0
        fac.cartOrderTot  = msg.cartOrderTot or 0
        fac.runGoal       = msg.runGoal or 0
        fac.runCount      = msg.runCount or 0
        fac.runCountMode  = msg.runCountMode or "stock"
        fac.status        = msg.status or "Idle"
        fac.mainTask      = msg.mainTask or "-"
        fac.subTask       = msg.subTask or "-"
        fac.progress      = msg.progress or "Idle"
        fac.success       = msg.success or 0
        fac.fail          = msg.fail or 0
        fac.currentBatch  = msg.currentBatch or 1
        fac.elapsedSec    = msg.elapsedSec or 0
        fac.stopRequested = msg.stopRequested == true
        fac.logs          = msg.logs or {}
        if type(msg.favs) == "table" then fac.favs = msg.favs end
        if msg.mainTask and msg.mainTaskCn and msg.mainTaskCn ~= "" then
            CN_NAMES[msg.mainTask] = msg.mainTaskCn
        end
        if msg.recipes then
            fac.recipes = msg.recipes
            for _, r in ipairs(fac.recipes) do
                if r.name and r.cnName and r.cnName ~= "" then
                    CN_NAMES[r.name] = r.cnName
                end
            end
            if fac.selectedIdx > #fac.recipes then fac.selectedIdx = 1 end
        end
        if msg.vaultItems then
            fac.vaultItems = msg.vaultItems
            fac.vaultUsed  = msg.vaultUsed or 0
            fac.vaultTotal = msg.vaultTotal or 0
        end
        if msg.fluidList then fac.fluidList = msg.fluidList end
        if msg.kitList   then fac.kitList   = msg.kitList   end
        if msg.kinetic   then fac.kinetic   = msg.kinetic   end
        if msg.lowStock  then fac.lowStock  = msg.lowStock  end
        if msg.history   then fac.history   = msg.history   end
        return true
    elseif ch == CONFIG.MUSIC_CHANNEL and msg.kind == "stop" then
        if localSpeaker then pcall(localSpeaker.stop) end
        return false
    elseif ch == CONFIG.MUSIC_CHANNEL and msg.kind == "audio" and msg.data then
        if localSpeaker and osState.mus.localAudio and dfpwm then
            if msg.reset or not rxDecoder then rxDecoder = dfpwm.make_decoder() end
            local pcm = rxDecoder(msg.data)
        local spd = osState.mus.speed or 1.0
        if pcm and math.abs(spd - 1.0) >= 0.01 and #pcm >= 2 then
            local n = #pcm
            local outLen = math.max(1, math.floor(n / spd))
            local res = {}
            local floor = math.floor
            for i = 1, outLen do
                local pos = (i - 1) * spd + 1
                local idx = floor(pos)
                if idx >= n then res[i] = pcm[n]
                else
                    local frac = pos - idx
                    local v = pcm[idx] + (pcm[idx + 1] - pcm[idx]) * frac
                    if v > 127 then v = 127 elseif v < -128 then v = -128 end
                    res[i] = floor(v + 0.5)
                end
            end
            pcm = res
        end
            local vol = osState.mus.volume or 1.5
            if vol > 3.0 then
                local gain = 1.0 + ((vol - 3.0) / 3.0) * 2.0
                local out = {}
                local floor = math.floor
                for i = 1, #pcm do
                    local v = pcm[i] * gain
                    if v > 96 then v = 96 + (v - 96) / (1 + (v - 96) / 48)
                    elseif v < -96 then v = -96 + (v + 96) / (1 - (v + 96) / 48) end
                    if v > 127 then v = 127 elseif v < -128 then v = -128 end
                    out[i] = floor(v + 0.5)
                end
                pcm = out
            end
            pcall(localSpeaker.playAudio, pcm, math.min(3.0, vol))
        end
        return false
    elseif ch == CONFIG.MUSIC_CHANNEL and msg.kind == "state" then
        local mus = osState.mus
        mus.synced     = true
        mus.playing    = msg.playing == true
        mus.paused     = msg.paused == true
        mus.playingIdx = msg.playingIdx or mus.playingIdx
        mus.volume     = msg.volume or mus.volume
        mus.modeIdx    = msg.modeIdx or mus.modeIdx
        if msg.speedIdx then mus.speedIdx = msg.speedIdx end
        if msg.speed then mus.speed = msg.speed end
        mus.status     = msg.status or mus.status
        mus.nowTitle   = msg.nowTitle or "-"
        if msg.totalBytes ~= nil then mus.totalBytes = msg.totalBytes end
        if msg.posBytes ~= nil and not mus.draggingSeek then mus.posBytes = msg.posBytes end
        if msg.songs then
            mus.songs = msg.songs
            if mus.selectedIdx > #mus.songs then mus.selectedIdx = 1 end
            rebuildPadMusFolders()
        end
        return true
    end
    return false
end

local function runBootAnimation()
    local function applyBootPalette()
        local p = {
            [colors.black]     = 0x000000, -- 纯黑 AMOLED 底
            [colors.gray]      = 0x1E1F20, -- 深灰状态卡
            [colors.lightGray] = 0x5F6368, -- 底部提示灰
            [colors.white]     = 0xFFFFFF, -- 纯白文字
            [colors.red]       = 0xEA4335, -- Google Red
            [colors.yellow]    = 0xFBBC05, -- Google Yellow
            [colors.lime]      = 0x34A853, -- Google Green
            [colors.blue]      = 0x4285F4, -- Google Blue
            [colors.brown]     = 0x9AA0A6  -- 柔和副标题灰
        }
        local win = getCanvas()
        for _, tgt in ipairs({ term.native and term.native() or nil, term.current(), win }) do
            if tgt and tgt.setPaletteColor then
                for col, hex in pairs(p) do pcall(tgt.setPaletteColor, col, hex) end
            end
        end
    end
    applyBootPalette()
    local totalFrames = 20
    local stepSec = 0.085

    -- 10x7 谷歌四色像素 G 图标（R=红 Y=黄 G=绿 B=蓝），在 26x20 口袋电脑上比例正圆
    local G_LOGO = {
        "  RRRRRR  ",
        " RR    RR ",
        "YY        ",
        "YY   BBBBB",
        "GG      BB",
        " GG    BB ",
        "  GGGGGB  "
    }
    local G_COLORS = {
        R = colors.red,
        Y = colors.yellow,
        G = colors.lime,
        B = colors.blue
    }
    local G_STAGE = { R = 1, Y = 3, G = 5, B = 7 }

    local function drawBootFrame(frame)
        local win, w, h = getCanvas()
        win.setVisible(false)
        win.setBackgroundColor(colors.black)
        win.setTextColor(colors.white)
        win.clear()

        local pct = math.min(1, frame / totalFrames)
        local logoW, logoH = 10, #G_LOGO
        local logoX = math.max(1, math.floor((w - logoW) / 2) + 1)
        local logoY = (h >= 19) and 3 or 2

        -- 逐色顺时针点亮谷歌四色 G 图标（红 -> 黄 -> 绿 -> 蓝）
        for r = 1, logoH do
            local rowStr = G_LOGO[r]
            for c = 1, logoW do
                local ch = rowStr:sub(c, c)
                local col = G_COLORS[ch]
                if col and frame >= (G_STAGE[ch] or 1) then
                    win.setCursorPos(logoX + c - 1, logoY + r - 1)
                    win.setBackgroundColor(col)
                    win.write(" ")
                end
            end
        end

        -- 居中 Pixel OS 标题
        local brandY = logoY + logoH + 1
        if frame >= 4 then
            local brand = "Pixel OS"
            local bx = math.max(1, math.floor((w - #brand) / 2) + 1)
            drawText(win, bx, brandY, brand, colors.white, colors.black)
        end

        -- 胶囊加载进度条
        local barY = brandY + 2
        local bw = math.min(16, w - 4)
        local bx = math.max(1, math.floor((w - bw) / 2) + 1)
        fillRect(win, bx, barY, bw, 1, colors.gray)
        local fillW = math.floor(bw * pct + 0.5)
        if fillW > 0 then
            fillRect(win, bx, barY, math.min(bw, fillW), 1, pct >= 1 and colors.lime or colors.blue)
        end

        -- 底部实时无线握手状态条（边播动画边真实同步主机）
        local cardY = barY + 2
        if cardY + 2 <= h - 1 then
            local cw = math.min(w - 2, 24)
            local cx = math.floor((w - cw) / 2) + 1
            fillRect(win, cx, cardY, cw, 2, colors.gray)

            local mOk = (modem ~= nil)
            local fOk = (osState.fac.synced == true)
            local uOk = (osState.mus.synced == true)
            local fSt = fOk and tr("LINKED", "已连") or (mOk and tr("SYNC..", "握手..") or tr("NO MDM", "无无线"))
            local uSt = uOk and tr("LINKED", "已连") or (mOk and tr("SYNC..", "握手..") or "--")

            drawText(win, cx + 1, cardY,     tr("Factory", "工厂主机"), colors.white, colors.gray, cw - 8)
            drawText(win, cx + cw - utf8Width(fSt) - 1, cardY, fSt, fOk and colors.lime or colors.yellow, colors.gray)

            drawText(win, cx + 1, cardY + 1, tr("Music",   "音乐主机"), colors.white, colors.gray, cw - 8)
            drawText(win, cx + cw - utf8Width(uSt) - 1, cardY + 1, uSt, uOk and colors.lime or colors.brown, colors.gray)
        end

        local hint = tr("Tap to skip", "轻触屏幕跳过")
        local hx = math.max(1, math.floor((w - utf8Width(hint)) / 2) + 1)
        drawText(win, hx, h, hint, colors.lightGray, colors.black, w)
        win.setVisible(true)
    end

    drawBootFrame(0)
    local frame = 0
    local stepT = os.startTimer(stepSec)
    while frame < totalFrames do
        local ev, p1, p2, p3, p4 = os.pullEvent()
        if ev == "timer" and p1 == stepT then
            frame = frame + 1
            drawBootFrame(frame)
            if frame < totalFrames then
                stepT = os.startTimer(stepSec)
            end
        elseif ev == "modem_message" and type(p4) == "table" then
            handleModemPacket(p2, p4)
            drawBootFrame(frame)
        elseif ev == "mouse_click" or ev == "key" then
            break
        elseif ev == "term_resize" then
            bufWin = nil
            applyBootPalette()
            drawBootFrame(frame)
        end
    end

    if localSpeaker and localSpeaker.playSound then
        pcall(localSpeaker.playSound, "minecraft:block.note_block.chime", 0.35, 1.0)
        os.sleep(0.09)
        pcall(localSpeaker.playSound, "minecraft:block.note_block.chime", 0.35, 1.5)
    end
    bufWin = nil
    applyPalette()
    pcall(term.current().clear)
end

-- [15. 主事件循环]
findModem()
applyPalette()
if modem then
    sendFactoryCmd("sync_req")
    sendMusicCmd("sync_req")
    sendDroneCmd("ping")
end
runBootAnimation()
drawUI()

local tickTimer = os.startTimer(1)

while osState.running do
    local ev, p1, p2, p3, p4 = os.pullEvent()

    if ev == "timer" and p1 == tickTimer then
        osState.spin = osState.spin + 1
        if modem and (osState.spin % 2 == 0) then
            if not osState.fac.synced then sendFactoryCmd("sync_req") end
            if not osState.mus.synced then sendMusicCmd("sync_req") end
            if not isDroneOnline() then sendDroneCmd("ping") end
        end
        drawUI()
        tickTimer = os.startTimer(1)

    elseif ev == "mouse_click" then
        for _, b in ipairs(osState.buttons) do
            if p2 >= b.x1 and p2 <= b.x2 and p3 >= b.y1 and p3 <= b.y2 then
                local mus = osState.mus
                if b.id == "m_seek_bar" then
                    if mus.playing and (mus.totalBytes or 0) > 0 and b.x2 > b.x1 then
                        mus.draggingSeek = true
                        mus.dragBar = { x1 = b.x1, x2 = b.x2 }
                        mus.dragRatio = math.max(0, math.min(1, (p2 - b.x1) / (b.x2 - b.x1)))
                        drawUI()
                    end
                elseif b.id == "m_vol_bar" and b.x2 > b.x1 then
                    mus.draggingVol = true
                    mus.dragVolBar = { x1 = b.x1, x2 = b.x2, winMin = b.winMin or 0 }
                    local r = math.max(0, math.min(1, (p2 - b.x1) / (b.x2 - b.x1)))
                    local pct = math.max(3, math.min(200, (b.winMin or 0) + r * 100))
                    local v = math.max(0.1, math.min(6.0, math.floor((pct / 100 * 3.0) * 10 + 0.5) / 10))
                    mus.volume = v
                    sendMusicCmd("vol_set", v)
                    drawUI()
                else
                    handleButton(b.id)
                    drawUI()
                end
                break
            end
        end

    elseif ev == "mouse_drag" then
        local mus = osState.mus
        if mus.draggingSeek and mus.dragBar and mus.dragBar.x2 > mus.dragBar.x1 then
            mus.dragRatio = math.max(0, math.min(1, (p2 - mus.dragBar.x1) / (mus.dragBar.x2 - mus.dragBar.x1)))
            drawUI()
        elseif mus.draggingVol and mus.dragVolBar and mus.dragVolBar.x2 > mus.dragVolBar.x1 then
            local b = mus.dragVolBar
            local r = math.max(0, math.min(1, (p2 - b.x1) / (b.x2 - b.x1)))
            local pct = math.max(3, math.min(200, (b.winMin or 0) + r * 100))
            local v = math.max(0.1, math.min(6.0, math.floor((pct / 100 * 3.0) * 10 + 0.5) / 10))
            mus.volume = v
            sendMusicCmd("vol_set", v)
            drawUI()
        end

    elseif ev == "mouse_up" then
        local mus = osState.mus
        if mus.draggingSeek then
            local r = math.max(0, math.min(1, mus.dragRatio or 0))
            mus.draggingSeek = false
            mus.dragBar = nil
            if mus.playing and (mus.totalBytes or 0) > 0 then
                mus.posBytes = math.floor(r * mus.totalBytes)
                sendMusicCmd("seek", r)
            end
            drawUI()
        end
        if mus.draggingVol then
            mus.draggingVol = false
            mus.dragVolBar = nil
        end

    elseif ev == "mouse_scroll" then
        if osState.app == "factory" and osState.fac.subTab == "list" then
            osState.fac.page = math.max(1, osState.fac.page + p1)
            drawUI()
        elseif osState.app == "cart" then
            osState.fac.cartPage = math.max(1, osState.fac.cartPage + p1)
            drawUI()
        elseif osState.app == "vault" then
            osState.fac.vaultPage = math.max(1, osState.fac.vaultPage + p1)
            drawUI()
        elseif osState.app == "fluids" then
            osState.fac.fluidPage = math.max(1, osState.fac.fluidPage + p1)
            drawUI()
        elseif osState.app == "music" and osState.mus.subTab == "queue" then
            osState.mus.page = math.max(1, osState.mus.page + p1)
            drawUI()
        end

    elseif ev == "term_resize" then
        bufWin = nil
        applyPalette()
        drawUI()

    elseif ev == "char" then
        if osState.app == "vault" and osState.fac.vaultSearching then
            osState.fac.vaultSearch = osState.fac.vaultSearch .. p1
            osState.fac.vaultPage = 1
            drawUI()
        elseif osState.app == "factory" and osState.fac.subTab == "recipes" and osState.fac.searching then
            osState.fac.search = osState.fac.search .. p1
            osState.fac.page = 1
            drawUI()
        end

    elseif ev == "key" then
        if osState.app == "factory" and osState.fac.subTab == "recipes" and osState.fac.searching then
            if p1 == keys.backspace then
                local fs2 = osState.fac.search
                local len = #fs2
                while len > 0 do
                    local b = fs2:byte(len)
                    len = len - 1
                    if b < 128 or b >= 192 then break end
                end
                osState.fac.search = fs2:sub(1, len)
                osState.fac.page = 1
                drawUI()
            elseif p1 == keys.enter or p1 == keys.escape then
                osState.fac.searching = false
                drawUI()
            end
        elseif osState.app == "factory" and osState.fac.subTab == "recipes" and p1 == keys.slash then
            osState.fac.searching = true
            drawUI()
        elseif osState.app == "vault" and osState.fac.vaultSearching then
            if p1 == keys.backspace then
                local s = osState.fac.vaultSearch
                local len = #s
                while len > 0 do
                    local b = s:byte(len)
                    len = len - 1
                    if b < 128 or b >= 192 then break end
                end
                osState.fac.vaultSearch = s:sub(1, len)
                osState.fac.vaultPage = 1
                drawUI()
            elseif p1 == keys.enter or p1 == keys.escape then
                osState.fac.vaultSearching = false
                drawUI()
            end
        elseif p1 == keys.backspace and osState.app ~= "home" then
            osState.app = "home"
            drawUI()
        elseif p1 == keys.space and (osState.app == "music" or osState.app == "home") then
            handleButton("m_toggle")
            drawUI()
        elseif p1 == keys.t then
            handleButton("set_theme")
            drawUI()
        end

    elseif ev == "modem_message" and type(p4) == "table" then
        if handleModemPacket(p2, p4) then
            drawUI()
        end
    end
end

if localSpeaker then pcall(localSpeaker.stop) end
restorePalette()
term.setBackgroundColor(colors.black)
term.setTextColor(colors.white)
term.clear()
term.setCursorPos(1, 1)
print("Pixel OS shut down.")
