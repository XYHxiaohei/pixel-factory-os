-- ============================================================
-- 莫奈云港 · 车间 3：状态、存档与经济指标
-- createFreshState、loadSave、SKY.saveGame、净值与指标
-- ============================================================
return function(_ENV)

-- ============================================================
-- [6. 状态初始化、预设与持久化]
-- ============================================================
function clonePerComm(src)
    local out = {}
    for i = 1, #COMMODITIES do
        out[i] = { enabled = src[i].enabled, stratIdx = src[i].stratIdx }
    end
    return out
end

function makeDefaultPresets()
    return {
        A = { -- 激进趋势
            allowShort = true, allocPct = 45, tpPct = 22, slPct = 10, rsiBuy = 38, rsiSell = 66, gridStep = 5,
            perComm = { {enabled=true,stratIdx=2}, {enabled=true,stratIdx=4}, {enabled=true,stratIdx=2}, {enabled=true,stratIdx=2}, {enabled=true,stratIdx=4} },
        },
        B = { -- 稳健网格
            allowShort = false, allocPct = 25, tpPct = 10, slPct = 8, rsiBuy = 30, rsiSell = 70, gridStep = 4,
            perComm = { {enabled=true,stratIdx=3}, {enabled=true,stratIdx=1}, {enabled=true,stratIdx=3}, {enabled=true,stratIdx=1}, {enabled=false,stratIdx=1} },
        },
        C = { -- 全频狙击
            allowShort = true, allocPct = 35, tpPct = 16, slPct = 12, rsiBuy = 32, rsiSell = 68, gridStep = 6,
            perComm = { {enabled=true,stratIdx=3}, {enabled=true,stratIdx=4}, {enabled=true,stratIdx=2}, {enabled=true,stratIdx=1}, {enabled=true,stratIdx=2} },
        },
    }
end

function createFreshState()
    local market = {}
    for i, c in ipairs(COMMODITIES) do
        local candles = {}
        local p = c.base
        for k = 1, 160 do
            local o = p
            local drift = (c.base - p) / c.base * c.rev
            local shock = (math.random() - 0.5) * 2 * c.vol
            local cl = clamp(o * (1 + drift + shock), c.minP, c.maxP)
            local hi = clamp(math.max(o, cl) * (1 + math.random() * c.vol * 0.6), c.minP, c.maxP)
            local lo = clamp(math.min(o, cl) * (1 - math.random() * c.vol * 0.6), c.minP, c.maxP)
            local vol = math.floor(15 + math.abs(cl - o) / c.base * 900 + math.random(5, 30))
            candles[k] = { o = o, h = hi, l = lo, c = cl, v = vol }
            p = cl
        end
        market[i] = {
            price = p, openP = candles[#candles].c, candles = candles,
            cur = { o = p, h = p, l = p, c = p, v = 10 },
            tickAcc = 0, pos = 0, avgCost = 0, margin = 0, lev = 1,
            gridAnchor = p, momentum = 0, realized = 0,
            lastRet = 0, cbRefPrice = p, cbAcc = 0, haltLeft = 0, cbCool = 0,
            alertHi = nil, alertLo = nil, basis = 0.015, stake = 0,
            book = { bids = {}, asks = {}, whale = nil, acc = 0 },
        }
    end

    local upg = {}
    for _, u in ipairs(UPGRADES) do upg[u.id] = 0 end
    local presets = makeDefaultPresets()

    local rivals = {}
    for i, rd in ipairs(RIVAL_DEFS) do
        local pos, cost = {}, {}
        for j = 1, #COMMODITIES do pos[j] = 0; cost[j] = 0 end
        rivals[i] = { id = rd.id, name = rd.name, style = rd.style, col = rd.col, tier = 1, cash = 180, pos = pos, cost = cost, hist = { 180 }, timer = 0 }
    end

    return {
        initCash = 140, cash = 140, realizedPnL = 0, expProfit = 0, tipProfit = 0,
        peakEquity = 140, maxDrawdown = 0, equityHist = { 140 }, eqAcc = 0,
        rivals = rivals, showRivals = true,
        themeIdx = 1, page = 6, selected = 1,
        tfIdx = 1, levIdx = 1,
        showMA = true, showBoll = false, showSR = true, subMode = "RSI",
        upgrades = upg, market = market, orders = {}, options = {},
        event = nil, nextEventTimer = 85,
        auction = nil, nextAuctionTimer = 28, leakedIntel = nil,
        backtest = nil, quantRightTab = "logs", ledgerTab = "curve",
        skyInit = 100.0, etf = { pos = 0, avg = 0, margin = 0 },
        fund = { active = false, aum = 0, hwm = 0, fees = 0, carry = 0, acc = 0 },
        loan = 0, bond = 0, bondYield = 0, finAcc = 0,
        macroIdx = 2, macroLeft = 90.0,
        acquiredCount = 0, rescueCount = 0, winStreak = 0, warCool = 0, boardCool = 0,
        upgTab = "infra", prestigeArmUntil = 0,
        prestige = { season = 1, medals = 0, bestEverNW = 600 },
        skills = {
            freezeLeft = 0, freezeCd = 0, freezeIdx = 0,
            shieldLeft = 0, shieldCd = 0,
            turboLeft  = 0, turboCd  = 0,
        },
        bounty = nil, nextBountyTimer = 12.0, bountyDone = 0, tradeCounter = 0, shortWinCounter = 0,
        blackSwan = nil, nextSwanTimer = 95.0,
        ipo = nil, nextIpoTimer = 38.0,
        arb = nil,
        snowball = nil, copyRivalIdx = 0,
        harborTab = "exp",
        flagship = { hullIdx = 1, paintIdx = 1, trailIdx = 1, x = 26, y = 10, dir = 1 },
        atc = nil, nextAtcTimer = 26.0, atcStreak = 0, atcDone = 0,
        fish = { state = "idle", timer = 0, cursor = 0.5, dir = 1, catches = 0, lastCatch = "点击甩杆在云海垂钓" },
        music = { enabled = false, trackIdx = 1, stepIdx = 1, acc = 0 },
        cabinTab = "cockpit",
        viewMode = "fpv", -- fpv=第一人称室外蒸汽舵台 / tpv=第三人称飞艇外景
        fullscreenView = false, wheelTurn = 0,
        dockPage = 1, assetSel = 1, assets = {},
        worldMap = {
            curNode = 1, dstNode = nil, prog = 0, totalTime = 0, fuelNeed = 0,
            enc = nil, -- 航线随机小事件 (海盗拦截/顺风/补给箱/湍流)
            cargo = { tons = 1, name = "旧港密封急件", value = 85, demandName = "邻港商站", demandMul = 1.35 },
            selNode = 2,
        },
        assetSubTab = "cities", tradeSubTab = "market",
        ownedPaints = { [1] = true },
        ownedParts = {},
        gadgets = {},
        gadgetCd = {},
        story = { pts = {}, seen = {}, debtReturn = nil, unlockedEndings = {}, activeEnding = nil, galleryIdx = nil, letterOpen = true },
        bagMode = "items",
        portBuilds = {},
        portBuildSel = 1,
        ammo = 12,
        botUnlocked = false,
        slot = { reels = { "7", "★", "♦" }, spinning = false, timer = 0, msg = "拉下拉杆试试手气! 三个★可爆出 [自动交易机器人]!" },
        bag = { guitar = 0, beer = 1, painkiller = 1, bandage = 1, kit = 1, jerrycan = 0 },
        debuffs = {}, -- { id = "headache"/"bruise"/"tired", name = "..." }
        parts = { ["引擎"] = nil, ["装甲"] = nil, ["武装"] = nil, ["货舱"] = nil },
        crew = {},    -- { { name=..., role=..., bonus=..., kind=... } }
        passengers = {}, -- 路上搭载的形形色色顺路旅人 (占载人上限，到站付车费)
        tavernRecruits = {}, -- 到站时有酒馆的飞艇才会刷出可招募的人
        farmProg = 0.25,
        wheel = {
            spinning = false, timer = 0, angle = 0, speed = 0,
            targetIdx = 1, lastPrize = "摇转盘可抽取极稀有 [量子情报雷达]!", tickets = 1,
        },
        shipSys = {
            fuel = 42, hullHP = 95, engHP = 95,
            upg = { engine = 0, tank = 0, cargo = 0, armor = 0 },
            job = nil, jobs = { 1, 2, 3 },
            tavernBuff = 0, rumor = "壁炉噼啪作响：在常去港口点【实地建造】盖座自动储油库，或在船厂选艘专属特性座驾吧！",
        },
        ownedShips = { [1] = true },
        dockSel = 2,
        confetti = {},
        cannonFX = {},
        celebrateLeft = 0, celebrateShip = "", celebrateSub = "",
        recoilLeft = 0,
        skyMode = "auto", -- auto / blue / black / aurora
        throttle = 2,     -- 1=悬停 2=巡航 3=超频
        alt = 1280, heading = 42, battery = 96,
        cabinLights = true,
        shootingStar = nil,
        cat = { x = 36, dir = 1, mood = 75, sleepLeft = 0, giftAcc = 0, pets = 0, status = "正在起居室窗边打量云海" },
        garden = {
            { plantIdx = 1, prog = 0.25 },
            { plantIdx = 2, prog = 0.55 },
            { plantIdx = 0, prog = 0 },
            { plantIdx = 0, prog = 0 },
        },
        tavern = { guestIdx = 1, left = 45.0, served = false, nextTimer = 0 },
        fireworks = {}, fwSparks = {},
        museum = {},
        hof = { bestPnL = 0, bestDesc = "暂无神单", worstPnL = 0, worstDesc = "暂无黑历史", wins = 0, losses = 0, grossW = 0, grossL = 0 },
        mm = { enabled = false, profit = 0, acc = 0 },
        ach = {},
        weatherIdx = 1, weatherLeft = 45, dayPhase = 0.78,
        bot = {
            enabled = false, activePreset = "C",
            allowShort = presets.C.allowShort, allocPct = presets.C.allocPct,
            tpPct = presets.C.tpPct, slPct = presets.C.slPct,
            rsiBuy = presets.C.rsiBuy, rsiSell = presets.C.rsiSell, gridStep = presets.C.gridStep,
            ddLimit = 15, autoRotate = false, rotAcc = 0,
            perComm = clonePerComm(presets.C.perComm),
            presets = presets,
            profit = 0, trades = 0, wins = 0, timer = 0, logs = {},
        },
        expeditions = {}, expDone = 0,
        ships = {}, clouds = {}, stars = {}, rain = {}, particles = {}, popups = {}, crate = nil,
        hwSound = true, hwRedstone = true, screensaverOn = true, inScreensaver = false,
        subModeScreen = 1, -- 副屏模式: 1=全景港景, 2=大字报价墙
        lastInputTime = 0, rsPulseUntil = 0,
        simTime = 0, frameCount = 0, saveAcc = 0, resetArmUntil = 0,
        lastNotice = "欢迎登舰 · 电能驾驶室已通电 · 支持蓝天/黑夜/极光绿与多舱室漫游",
        lastNoticeCol = colors.brown, noticeUntil = 6,
    }
end

function loadSave()
    if not fs.exists(CONFIG.SAVE_FILE) then return end
    local ok, data = pcall(function()
        local f = fs.open(CONFIG.SAVE_FILE, "r")
        if not f then return nil end
        local raw = f.readAll(); f.close()
        return textutils.unserialize(raw)
    end)
    if not ok or type(data) ~= "table" then return end
    S.cash = tonumber(data.cash) or S.cash
    S.realizedPnL = tonumber(data.realizedPnL) or 0
    S.expProfit = tonumber(data.expProfit) or 0
    S.tipProfit = tonumber(data.tipProfit) or 0
    S.peakEquity = tonumber(data.peakEquity) or S.cash
    S.maxDrawdown = tonumber(data.maxDrawdown) or 0
    if type(data.equityHist) == "table" and #data.equityHist > 0 then S.equityHist = data.equityHist end
    S.themeIdx = clamp(tonumber(data.themeIdx) or 1, 1, #THEMES)
    S.page = clamp(tonumber(data.page) or 1, 1, 6)
    S.selected = clamp(tonumber(data.selected) or 1, 1, #COMMODITIES)
    S.tfIdx = clamp(tonumber(data.tfIdx) or 1, 1, #TF_OPTIONS)
    S.levIdx = clamp(tonumber(data.levIdx) or 1, 1, #LEV_OPTIONS)
    if data.showMA ~= nil then S.showMA = data.showMA end
    if data.showBoll ~= nil then S.showBoll = data.showBoll end
    if data.showSR ~= nil then S.showSR = data.showSR end
    if data.showRivals ~= nil then S.showRivals = data.showRivals end
    if SUB_MODE_LABELS[data.subMode] then S.subMode = data.subMode end
    if data.hwSound ~= nil then S.hwSound = data.hwSound end
    if data.hwRedstone ~= nil then S.hwRedstone = data.hwRedstone end
    if data.screensaverOn ~= nil then S.screensaverOn = data.screensaverOn end
    S.expDone = tonumber(data.expDone) or 0
    if type(data.upgrades) == "table" then
        for k, v in pairs(data.upgrades) do S.upgrades[k] = tonumber(v) or 0 end
    end
    if type(data.bot) == "table" then
        for k, v in pairs(data.bot) do
            if k ~= "perComm" and k ~= "presets" then S.bot[k] = v end
        end
        if type(data.bot.perComm) == "table" then
            for i = 1, #COMMODITIES do
                if type(data.bot.perComm[i]) == "table" then
                    S.bot.perComm[i].enabled = data.bot.perComm[i].enabled ~= false
                    S.bot.perComm[i].stratIdx = clamp(tonumber(data.bot.perComm[i].stratIdx) or 1, 1, #STRATEGIES)
                end
            end
        end
        if type(data.bot.presets) == "table" then
            for _, key in ipairs({ "A", "B", "C" }) do
                if type(data.bot.presets[key]) == "table" then S.bot.presets[key] = data.bot.presets[key] end
            end
        end
    end
    if tonumber(data.skyInit) and tonumber(data.skyInit) > 10 then S.skyInit = tonumber(data.skyInit) end
    if type(data.etf) == "table" then
        S.etf.pos = tonumber(data.etf.pos) or 0
        S.etf.avg = tonumber(data.etf.avg) or 0
        S.etf.margin = tonumber(data.etf.margin) or 0
    end
    if type(data.fund) == "table" then
        S.fund.active = data.fund.active == true
        S.fund.aum = tonumber(data.fund.aum) or 0
        S.fund.hwm = tonumber(data.fund.hwm) or 0
        S.fund.fees = tonumber(data.fund.fees) or 0
        S.fund.carry = tonumber(data.fund.carry) or 0
    end
    S.loan = tonumber(data.loan) or 0
    S.bond = tonumber(data.bond) or 0
    S.bondYield = tonumber(data.bondYield) or 0
    S.macroIdx = clamp(tonumber(data.macroIdx) or 2, 1, #MACRO_REGIMES)
    S.macroLeft = tonumber(data.macroLeft) or 90.0
    S.acquiredCount = tonumber(data.acquiredCount) or 0
    S.rescueCount = tonumber(data.rescueCount) or 0
    S.winStreak = tonumber(data.winStreak) or 0
    S.bountyDone = tonumber(data.bountyDone) or 0
    if type(data.prestige) == "table" then
        S.prestige.season = math.max(1, tonumber(data.prestige.season) or 1)
        S.prestige.medals = math.max(0, tonumber(data.prestige.medals) or 0)
        S.prestige.bestEverNW = math.max(600, tonumber(data.prestige.bestEverNW) or 600)
    end
    if type(data.mm) == "table" then
        S.mm.enabled = data.mm.enabled == true
        S.mm.profit = tonumber(data.mm.profit) or 0
    end
    if type(data.ach) == "table" then
        for k, v in pairs(data.ach) do if v then S.ach[k] = true end end
    end
    if type(data.museum) == "table" then
        for k, v in pairs(data.museum) do if v then S.museum[k] = true end end
    end
    if type(data.hof) == "table" then
        S.hof.bestPnL = tonumber(data.hof.bestPnL) or 0
        S.hof.bestDesc = tostring(data.hof.bestDesc or "暂无神单")
        S.hof.worstPnL = tonumber(data.hof.worstPnL) or 0
        S.hof.worstDesc = tostring(data.hof.worstDesc or "暂无黑历史")
        S.hof.wins = tonumber(data.hof.wins) or 0
        S.hof.losses = tonumber(data.hof.losses) or 0
        S.hof.grossW = tonumber(data.hof.grossW) or 0
        S.hof.grossL = tonumber(data.hof.grossL) or 0
    end
    S.copyRivalIdx = clamp(tonumber(data.copyRivalIdx) or 0, 0, #RIVAL_DEFS)
    if type(data.flagship) == "table" then
        S.flagship.hullIdx  = clamp(tonumber(data.flagship.hullIdx) or 1, 1, #SKY.HULLS)
        S.flagship.paintIdx = clamp(tonumber(data.flagship.paintIdx) or 1, 1, #SKY.PAINTS)
        S.flagship.trailIdx = clamp(tonumber(data.flagship.trailIdx) or 1, 1, #SKY.TRAILS)
    end
    if type(data.ownedShips) == "table" then
        S.ownedShips = { [1] = true }
        for k, v in pairs(data.ownedShips) do
            local idx = tonumber(k)
            if idx and idx >= 1 and idx <= #SKY.HULLS and v then S.ownedShips[idx] = true end
        end
    end
    if data.viewMode == "fpv" or data.viewMode == "tpv" then S.viewMode = data.viewMode end
    if type(data.shipSys) == "table" then
        S.shipSys.fuel = tonumber(data.shipSys.fuel) or 42
        S.shipSys.hullHP = clamp(tonumber(data.shipSys.hullHP) or 95, 5, 100)
        S.shipSys.engHP  = clamp(tonumber(data.shipSys.engHP)  or 95, 5, 100)
        if type(data.shipSys.upg) == "table" then
            for _, k in ipairs({ "engine", "tank", "cargo", "armor" }) do
                S.shipSys.upg[k] = clamp(tonumber(data.shipSys.upg[k]) or 0, 0, 6)
            end
        end
        if type(data.shipSys.jobs) == "table" and #data.shipSys.jobs >= 3 then S.shipSys.jobs = data.shipSys.jobs end
        S.shipSys.tavernBuff = tonumber(data.shipSys.tavernBuff) or 0
    end
    if type(data.assets) == "table" then S.assets = data.assets end
    if type(data.portBuilds) == "table" then
        S.portBuilds = {}
        for k, v in pairs(data.portBuilds) do
            local nid = tonumber(k)
            if nid and nid >= 1 and nid <= #SKY.MAP_NODES and type(v) == "table" then
                S.portBuilds[nid] = v
            end
        end
    end
    if data.worldNode and S.worldMap then S.worldMap.curNode = clamp(tonumber(data.worldNode) or 1, 1, #SKY.MAP_NODES) end
    if type(data.worldCargo) == "table" and S.worldMap then S.worldMap.cargo = data.worldCargo end
    if data.wheelTickets and S.wheel then S.wheel.tickets = math.max(0, tonumber(data.wheelTickets) or 0) end
    if type(data.bag) == "table" then S.bag = data.bag end
    if type(data.salvage) == "table" then S.salvage = data.salvage end
    if type(data.ownedParts) == "table" then S.ownedParts = data.ownedParts end
    if type(data.gadgets) == "table" then S.gadgets = data.gadgets else S.gadgets = {} end
    S.gadgetCd = {}
    if type(data.story) == "table" then
        S.story = data.story
        S.story.pts = type(S.story.pts) == "table" and S.story.pts or {}
        S.story.seen = type(S.story.seen) == "table" and S.story.seen or {}
        S.story.unlockedEndings = type(S.story.unlockedEndings) == "table" and S.story.unlockedEndings or {}
        S.story.activeEnding = nil
        S.story.galleryIdx = nil
        S.story.letterOpen = false
    else
        S.story = { pts = {}, seen = {}, debtReturn = nil, unlockedEndings = {}, activeEnding = nil, galleryIdx = nil, letterOpen = false }
    end
    if type(data.parts) == "table" then
        local validP = {}
        for _, p in ipairs(SKY.PARTS) do validP[p.id] = true end
        S.parts = { ["引擎"] = nil, ["装甲"] = nil, ["武装"] = nil, ["货舱"] = nil }
        for sl, pid in pairs(data.parts) do
            if validP[pid] then
                S.parts[sl] = pid
                S.ownedParts[pid] = true
            end
        end
    end
    if type(data.crew) == "table" then S.crew = data.crew end
    if type(data.passengers) == "table" then S.passengers = data.passengers end
    if type(data.debuffs) == "table" then S.debuffs = data.debuffs end
    if data.farmProg then S.farmProg = tonumber(data.farmProg) or 0.25 end
    if type(data.ownedPaints) == "table" then S.ownedPaints = data.ownedPaints; S.ownedPaints[1] = true end
    if type(data.ownedTapes) == "table" then S.ownedTapes = data.ownedTapes; S.ownedTapes.sunset_hwy = true end
    if data.tapeIdx then S.tapeIdx = clamp(tonumber(data.tapeIdx) or 1, 1, #(SKY.TAPES or { 1 })) end
    if data.tapePlaying ~= nil then S.tapePlaying = data.tapePlaying == true end
    if data.botUnlocked == true then S.botUnlocked = true end
    if data.ammo ~= nil then S.ammo = math.max(0, tonumber(data.ammo) or 12) end
    S.atcDone = tonumber(data.atcDone) or 0
    S.fish.catches = tonumber(data.fishCatches) or 0
    if type(data.music) == "table" then
        S.music.enabled = data.music.enabled == true
        S.music.trackIdx = clamp(tonumber(data.music.trackIdx) or 1, 1, #SKY.TRACKS)
    end
    if data.skyMode == "auto" or data.skyMode == "blue" or data.skyMode == "black" or data.skyMode == "aurora" then S.skyMode = data.skyMode end
    if tonumber(data.throttle) then S.throttle = clamp(tonumber(data.throttle), 1, 3) end
    if data.cabinLights ~= nil then S.cabinLights = data.cabinLights == true end
    if type(data.cat) == "table" then
        S.cat.mood = clamp(tonumber(data.cat.mood) or 75, 0, 100)
        S.cat.pets = tonumber(data.cat.pets) or 0
    end
    if type(data.garden) == "table" then
        for i = 1, 4 do
            if type(data.garden[i]) == "table" then
                S.garden[i].plantIdx = clamp(tonumber(data.garden[i].plantIdx) or 0, 0, #SKY.PLANTS)
                S.garden[i].prog = clamp(tonumber(data.garden[i].prog) or 0, 0, 1)
            end
        end
    end
    if type(data.positions) == "table" then
        for i = 1, #COMMODITIES do
            local p = data.positions[i]
            if type(p) == "table" then
                S.market[i].pos = tonumber(p.pos) or 0
                S.market[i].avgCost = tonumber(p.avgCost) or 0
                S.market[i].margin = tonumber(p.margin) or 0
                S.market[i].lev = clamp(tonumber(p.lev) or 1, 1, 5)
                S.market[i].realized = tonumber(p.realized) or 0
                S.market[i].stake = clamp(tonumber(p.stake) or 0, 0, 100)
            end
        end
    end
end

-- ============================================================
-- [7. 经济、多周期聚合、强平价与技术指标]
-- ============================================================
function getMaxCargo() return 40 + (S.upgrades.vault or 0) * 25 end
function getTotalHold()
    local t = 0
    for i = 1, #COMMODITIES do t = t + math.abs(S.market[i].pos) end
    return t
end
function getPrestigeMul()
    local m = 1.0 + ((S.prestige and S.prestige.medals) or 0) * 0.15
    if S.museum and S.museum.monet_canvas then m = m * 1.25 end
    return m
end

function recordHofTrade(netPnL, desc)
    if not S.hof then return end
    if netPnL >= 0 then
        S.hof.wins = (S.hof.wins or 0) + 1
        S.hof.grossW = (S.hof.grossW or 0) + netPnL
        if netPnL > (S.hof.bestPnL or 0) then S.hof.bestPnL = netPnL; S.hof.bestDesc = desc end
    else
        S.hof.losses = (S.hof.losses or 0) + 1
        S.hof.grossL = (S.hof.grossL or 0) + math.abs(netPnL)
        if netPnL < (S.hof.worstPnL or 0) then S.hof.worstPnL = netPnL; S.hof.worstDesc = desc end
    end
end

-- computeIndicators lives in shared _ENV
-- 全市场恐惧与贪婪指数 (0~100)
function getFearGreedIndex()
    local avgRsi, avgRet = 0, 0
    for i = 1, #COMMODITIES do
        local m = S.market[i]
        local ind = computeIndicators(m)
        avgRsi = avgRsi + (ind.curRsi or 50)
        avgRet = avgRet + (m.lastRet or 0)
    end
    avgRsi = avgRsi / #COMMODITIES
    avgRet = avgRet / #COMMODITIES
    local score = avgRsi * 0.65 + clamp(50 + avgRet * 650, 0, 100) * 0.35
    if S.macroIdx == 1 then score = score + 11 elseif S.macroIdx == 3 then score = score - 11 end
    if S.blackSwan then score = score - 28 end
    if S.event and S.event.phase == "verdict" then score = score + (S.event.effDir > 0 and 10 or -10) end
    score = math.floor(clamp(score, 0, 100))
    if score <= 20 then return score, "极度恐惧", colors.red
    elseif score <= 40 then return score, "恐惧", colors.pink
    elseif score <= 59 then return score, "中性", colors.lightBlue
    elseif score <= 79 then return score, "贪婪", colors.yellow
    else return score, "极度贪婪", colors.lime end
end
function getPassivePerSec()
    local base = (S.upgrades.berth or 0) * 1.5 + (S.upgrades.vault or 0) * 1.0
    local assetDiv = 0
    if S.assets then
        for _, a in ipairs(SKY.ASSETS) do
            if S.assets[a.id] then assetDiv = assetDiv + (a.passive or 0) end
        end
    end
    local subDiv = (S.acquiredCount or 0) * 4 + (S.rescueCount or 0) * 3
    local eqDiv = 0
    for i = 1, #COMMODITIES do eqDiv = eqDiv + math.floor((S.market[i].stake or 0) / 20) * 1.5 end
    local fleetDiv = 0
    if S.ownedShips then
        for i, h in ipairs(SKY.HULLS) do
            if S.ownedShips[i] then fleetDiv = fleetDiv + (h.passive or 0) end
        end
    end
    local portDiv = (SKY.getTotalPortPassive and SKY.getTotalPortPassive()) or 0
    local achBonus = ((S.ach and S.ach.acq_first) and 3 or 0) + ((S.museum and S.museum.braun_radio) and 6 or 0)
    return (base + assetDiv + subDiv + eqDiv + fleetDiv + portDiv + achBonus) * getPrestigeMul()
end
function getFeeRate()
    if S.skills and (S.skills.turboLeft or 0) > 0 then return 0 end
    local r = math.max(0.0025, 0.0095 - (S.upgrades.quant or 0) * 0.0011)
    if S.assets and S.assets.hq_tower then r = r * 0.75 end
    if SKY.getBuiltPortCount then
        local _, _, _, monLvs = SKY.getBuiltPortCount()
        if (monLvs or 0) > 0 then r = math.max(0.0018, r * (0.96 ^ monLvs)) end
    end
    if S.ach and S.ach.hunt_ai then r = r * 0.90 end
    if S.winStreak and S.winStreak >= 3 then r = r * 0.70 end
    return r
end
function getTraderRank(nw)
    for _, rk in ipairs(TRADER_RANKS) do
        if nw >= rk.minNW then return rk end
    end
    return TRADER_RANKS[#TRADER_RANKS]
end
function getBotInterval()
    local base = math.max(0.45, 1.8 - (S.upgrades.quant or 0) * 0.22)
    if S.skills and (S.skills.turboLeft or 0) > 0 then return base * 0.5 end
    return base
end

function getUnrealizedPnL(m)
    if m.pos > 0 then return m.pos * (m.price - m.avgCost)
    elseif m.pos < 0 then return (-m.pos) * (m.avgCost - m.price)
    else return 0 end
end

function getLiqPrice(m)
    if m.pos == 0 or (m.lev or 1) <= 1 or m.avgCost <= 0 then return nil end
    local ratio = 0.85 / m.lev
    return (m.pos > 0) and math.max(0.1, m.avgCost * (1 - ratio)) or (m.avgCost * (1 + ratio))
end

function getSkyIndex()
    local sum = 0
    for i, c in ipairs(COMMODITIES) do
        sum = sum + (S.market[i].price / c.base)
    end
    return (sum / #COMMODITIES) * 100.0
end

function getEtfUnrealized()
    local e = S.etf
    if not e or e.pos == 0 then return 0 end
    local idxP = getSkyIndex()
    if e.pos > 0 then return e.pos * (idxP - e.avg)
    else return (-e.pos) * (e.avg - idxP) end
end

function getNetWorth()
    local t = S.cash + (S.bond or 0) - (S.loan or 0) - ((S.fund and S.fund.aum) or 0)
    for i = 1, #COMMODITIES do
        local m = S.market[i]
        if m.pos ~= 0 then t = t + math.max(0, m.margin + getUnrealizedPnL(m)) end
    end
    if S.etf and S.etf.pos ~= 0 then
        t = t + math.max(0, S.etf.margin + getEtfUnrealized())
    end
    return math.max(0, t)
end

function getRivalNetWorth(rv)
    local t = rv.cash
    for i = 1, #COMMODITIES do
        local p = rv.pos[i] or 0
        if p > 0 then t = t + p * S.market[i].price
        elseif p < 0 then t = t + (-p) * (2 * rv.cost[i] - S.market[i].price) end
    end
    return math.max(50, t)
end

function getRanking()
    local list = { { isPlayer = true, name = "你", nw = getNetWorth(), col = colors.lime } }
    for _, rv in ipairs(S.rivals) do
        list[#list + 1] = { isPlayer = false, name = rv.name, nw = getRivalNetWorth(rv), col = rv.col }
    end
    table.sort(list, function(a, b) return a.nw > b.nw end)
    local myRank = 1
    for i, item in ipairs(list) do if item.isPlayer then myRank = i; break end end
    return list, myRank
end

function getUrgentPremium(commIdx)
    local best = 0
    for _, sh in ipairs(S.ships) do
        if sh.state == "docked" and sh.urgentIdx == commIdx and (sh.urgentPrem or 0) > best then
            best = sh.urgentPrem
        end
    end
    return best
end

function hasAnyDockedShip()
    for _, sh in ipairs(S.ships) do if sh.state == "docked" then return true end end
    return false
end

function getDayLabel()
    local p = S.dayPhase or 0
    if p < 0.25 then return "清晨"
    elseif p < 0.55 then return "正午"
    elseif p < 0.78 then return "黄昏"
    else return "深夜" end
end

function pushBotLog(msg, col)
    local sec = math.floor(S.simTime) % 3600
    local ts = string.format("%02d:%02d ", math.floor(sec / 60), sec % 60)
    table.insert(S.bot.logs, 1, { text = ts .. msg, col = col or colors.white })
    while #S.bot.logs > 10 do table.remove(S.bot.logs) end
end

function setNotice(msg, col, dur)
    S.lastNotice = msg; S.lastNoticeCol = col or colors.orange; S.noticeUntil = S.simTime + (dur or 4.0)
end

function unlockAchievement(id)
    if not S.ach or S.ach[id] then return end
    S.ach[id] = true
    for _, a in ipairs(ACHIEVEMENTS) do
        if a.id == id then
            setNotice("★ 成就解锁 [" .. a.name .. "] · 永久Buff: " .. a.buff, colors.yellow, 5.0)
            playSfx("gold"); pulseRedstone(2.0)
            break
        end
    end
end

-- 将 2s 基础 K 线聚合为 2s / 6s / 15s 周期
function getAggregatedCandles(m, mult)
    local raw = {}
    for i = 1, #m.candles do raw[i] = m.candles[i] end
    raw[#raw + 1] = m.cur
    if not mult or mult <= 1 then return raw end
    local out = {}
    local n = #raw
    local rem = n % mult
    local idx = 1
    while idx <= n do
        local step = (idx == 1 and rem > 0) and rem or mult
        local last = math.min(n, idx + step - 1)
        local o = raw[idx].o
        local h, l, v = raw[idx].h, raw[idx].l, 0
        for j = idx, last do
            if raw[j].h > h then h = raw[j].h end
            if raw[j].l < l then l = raw[j].l end
            v = v + raw[j].v
        end
        out[#out + 1] = { o = o, h = h, l = l, c = raw[last].c, v = v }
        idx = last + 1
    end
    return out
end

function computeIndicatorsFromList(candles)
    local n = #candles
    local ma5, ma15, bbUp, bbLo, rsi = {}, {}, {}, {}, {}
    for i = 1, n do
        local s5, c5 = 0, 0
        for j = math.max(1, i - 4), i do s5 = s5 + candles[j].c; c5 = c5 + 1 end
        ma5[i] = s5 / c5

        local s15, c15 = 0, 0
        for j = math.max(1, i - 14), i do s15 = s15 + candles[j].c; c15 = c15 + 1 end
        local mean = s15 / c15
        ma15[i] = mean

        local var = 0
        for j = math.max(1, i - 14), i do local d = candles[j].c - mean; var = var + d * d end
        local sd = math.sqrt(var / c15)
        bbUp[i] = mean + 1.85 * sd
        bbLo[i] = mean - 1.85 * sd

        local g, l, cnt = 0, 0, 0
        for j = math.max(2, i - 13), i do
            local diff = candles[j].c - candles[j - 1].c
            if diff > 0 then g = g + diff else l = l - diff end
            cnt = cnt + 1
        end
        if cnt == 0 then rsi[i] = 50
        elseif l == 0 then rsi[i] = 95
        else rsi[i] = 100 - (100 / (1 + (g / cnt) / (l / cnt))) end
    end
    local lastC = candles[n] and candles[n].c or 1
    return {
        ma5 = ma5, ma15 = ma15, bbUp = bbUp, bbLo = bbLo, rsi = rsi,
        curRsi = rsi[n] or 50, curMa5 = ma5[n] or lastC, curMa15 = ma15[n] or lastC,
        curBbUp = bbUp[n] or lastC, curBbLo = bbLo[n] or lastC,
    }
end

computeIndicators = function(m)
    return computeIndicatorsFromList(getAggregatedCandles(m, 1))
end


function SKY.saveGame()
        pcall(function()
            local f = fs.open(CONFIG.SAVE_FILE, "w")
            if f then
                local sd = {
                    cash = S.cash, realizedPnL = S.realizedPnL, expProfit = S.expProfit, tipProfit = S.tipProfit,
                    peakEquity = S.peakEquity, maxDrawdown = S.maxDrawdown, equityHist = S.equityHist,
                    themeIdx = S.themeIdx, page = S.page, selected = S.selected, tfIdx = S.tfIdx, levIdx = S.levIdx,
                    showMA = S.showMA, showBoll = S.showBoll, showSR = S.showSR, showRivals = S.showRivals,
                    subMode = S.subMode, hwSound = S.hwSound, hwRedstone = S.hwRedstone, screensaverOn = S.screensaverOn,
                    upgrades = S.upgrades, expDone = S.expDone,
                    skyInit = S.skyInit, etf = S.etf, fund = S.fund,
                    loan = S.loan, bond = S.bond, bondYield = S.bondYield,
                    macroIdx = S.macroIdx, macroLeft = S.macroLeft,
                    acquiredCount = S.acquiredCount, rescueCount = S.rescueCount, winStreak = S.winStreak,
                    bountyDone = S.bountyDone, prestige = S.prestige,
                    mm = S.mm, ach = S.ach, museum = S.museum, hof = S.hof, copyRivalIdx = S.copyRivalIdx,
                    flagship = { hullIdx = S.flagship.hullIdx, paintIdx = S.flagship.paintIdx, trailIdx = S.flagship.trailIdx },
                    ownedShips = S.ownedShips, viewMode = S.viewMode, shipSys = S.shipSys,
                    assets = S.assets, portBuilds = S.portBuilds,
                    worldNode = S.worldMap and S.worldMap.curNode or 1,
                    worldCargo = S.worldMap and S.worldMap.cargo or nil,
                    wheelTickets = S.wheel and S.wheel.tickets or 0,
                    bag = S.bag, parts = S.parts, ownedParts = S.ownedParts, gadgets = S.gadgets,
                    story = S.story,
                    crew = S.crew, passengers = S.passengers, debuffs = S.debuffs,
                    farmProg = S.farmProg, ownedPaints = S.ownedPaints,
                    ownedTapes = S.ownedTapes, tapeIdx = S.tapeIdx, tapePlaying = S.tapePlaying,
                    botUnlocked = S.botUnlocked, ammo = S.ammo,
                    atcDone = S.atcDone, fishCatches = S.fish.catches,
                    music = { enabled = S.music.enabled, trackIdx = S.music.trackIdx },
                    skyMode = S.skyMode, throttle = S.throttle, cabinLights = S.cabinLights,
                    cat = { mood = S.cat.mood, pets = S.cat.pets },
                    garden = S.garden,
                    bot = {
                        enabled = S.bot.enabled, activePreset = S.bot.activePreset, allowShort = S.bot.allowShort,
                        allocPct = S.bot.allocPct, tpPct = S.bot.tpPct, slPct = S.bot.slPct,
                        rsiBuy = S.bot.rsiBuy, rsiSell = S.bot.rsiSell, gridStep = S.bot.gridStep,
                        ddLimit = S.bot.ddLimit, autoRotate = S.bot.autoRotate,
                        perComm = S.bot.perComm, presets = S.bot.presets,
                        profit = S.bot.profit, trades = S.bot.trades, wins = S.bot.wins,
                    },
                    positions = {},
                }
                for i = 1, #COMMODITIES do
                    local m = S.market[i]
                    sd.positions[i] = { pos = m.pos, avgCost = m.avgCost, margin = m.margin, lev = m.lev, realized = m.realized, stake = m.stake }
                end
                f.write(textutils.serialize(sd)); f.close()
            end
        end)
end

end
