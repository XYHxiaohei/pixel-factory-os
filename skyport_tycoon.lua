-- ============================================================
-- 莫奈云港大亨 (Skyport Tycoon · 模块化工厂版)
-- CC:Tweaked 1.21.1 NeoForge · Lua 5.2 · 4x3 大屏双缓冲
-- 架构：1 入口 (skyport_tycoon.lua) + 7 独立车间模块 (skyport/*.lua)
-- ============================================================

-- 自动适配当前脚本所在目录，确保任意路径都能 require("skyport.xxx")
do
    local baseDir = ""
    if shell and shell.getRunningProgram then
        local prog = shell.getRunningProgram()
        if fs and fs.getDir then
            baseDir = fs.getDir(prog)
        end
    end
    if baseDir ~= "" then
        package.path = "/" .. baseDir .. "/?.lua;/" .. baseDir .. "/?/init.lua;"
            .. baseDir .. "/?.lua;" .. baseDir .. "/?/init.lua;" .. package.path
    else
        package.path = "/?.lua;./?.lua;" .. package.path
    end
end

-- 创建隔离的游戏共享环境表 G (零 _G 全局污染，每个模块独占 200 local 额度)
-- 显式注入 CC:Tweaked 壳层局部环境 require / shell / package 及原生 DFPWM 解码器
local _okDfpwm, _preDfpwm = pcall(require, "cc.audio.dfpwm")
local G = setmetatable({
    require = require,
    shell = shell,
    package = package,
    CC_DFPWM = (_okDfpwm and _preDfpwm) or nil,
}, { __index = _G })

-- 按依赖顺序装配 7 个车间模块
require("skyport.config")(G)  -- 1. 配置、色板、18 艘船、地图、资产、道具表
require("skyport.ui")(G)      -- 2. 硬件外设、双缓冲、亚像素画布、按键原语
require("skyport.state")(G)   -- 3. 状态初始化、存档读写、净值与技术指标
require("skyport.market")(G)  -- 4. 副玩法交易引擎、期权、量化机器人、AI对手
require("skyport.world")(G)   -- 5. 主玩法航行、跑商、事件、背包、赌场、物理模拟
require("skyport.cabin")(G)   -- 6. 6套第一人称座舱、天空、全屏欣赏、资产/交易页
require("skyport.pages")(G)   -- 7. 行情、量化、空港、基建、账本、屏保与副屏
require("skyport.salvage")(G) -- 8. 云海残骸声纳打捞仪

-- 运行总控框架与 20Hz 主循环
local function runMain(_ENV)
-- ============================================================
-- [16. 主框架合成渲染 (Skyport OS · Prism Horizon 悬浮 Dock 体系)]
-- ============================================================
local function getWorldClockStr()
    local t = (os and os.time) and os.time() or 12
    local hh = math.floor(t) % 24
    local mm = math.floor((t - math.floor(t)) * 60) % 60
    return string.format("%02d:%02d", hh, mm)
end

function drawFloatingDock(isWide)
    local curHull = SKY.HULLS[(S.flagship and S.flagship.hullIdx) or 1] or SKY.HULLS[1]
    local hasLife = (curHull.hasBedroom or curHull.hasTavern or curHull.hasGarden)
    local room = S.cabinTab or "cockpit"
    local tSub = S.tradeSubTab or "market"
    local items = {
        { id = "cockpit",    ico = "✈", lbl = "驾驶", bg = colors.blue,      fg = colors.cyan,   act = (S.page == 7 or (S.page == 6 and (room == "cockpit" or room == "build" or room == "dock" or room == "casino" or room == "cargo"))) },
        { id = "map",        ico = "◎", lbl = "航图", bg = colors.lightGray, fg = colors.lime,   act = (S.page == 6 and room == "map"), alert = (S.worldMap and S.worldMap.enc ~= nil) },
        { id = "showcase",   ico = "◈", lbl = "鉴赏", bg = colors.lightGray, fg = colors.purple, act = (S.page == 6 and room == "showcase") },
        { id = "bag",        ico = "▤", lbl = "整备", bg = colors.lightGray, fg = colors.orange, act = (S.page == 6 and room == "bag"), alert = (S.debuffs and next(S.debuffs) ~= nil) },
        { id = "cabin_life", ico = "★", lbl = "舱室", bg = hasLife and colors.lightGray or colors.black, fg = hasLife and colors.yellow or colors.brown, act = (S.page == 6 and (room == "home" or room == "tavern" or room == "garden")), alert = (hasLife and S.tavern and not S.tavern.served) },
        { id = "assets",     ico = "◆", lbl = "资产", bg = colors.lightGray, fg = colors.yellow, act = (S.page == 3 or S.page == 4), alert = (S.auction ~= nil or hasAnyDockedShip()) },
        { id = "trade",      ico = "$", lbl = "行情", bg = colors.lightGray, fg = colors.orange, act = (S.page == 1 and tSub == "market") },
        { id = "ledger",     ico = "❖", lbl = "账本", bg = colors.lightGray, fg = colors.cyan,   act = ((S.page == 1 and tSub == "ledger") or S.page == 5) },
        { id = "quant",      ico = "⚙", lbl = "量化", bg = S.bot.enabled and colors.blue or colors.lightGray, fg = S.bot.enabled and colors.lime or colors.lightBlue, act = ((S.page == 1 and tSub == "bot") or S.page == 2), run = S.bot.enabled },
    }

    if isWide then
        local slotW = 7
        local dockW = math.min(W - 4, #items * slotW + 3)
        local dx = math.floor((W - dockW) / 2) + 1
        local dy = H - 2
        drawCard(dx, dy, dockW, 3, colors.gray, colors.black)
        local startX = dx + math.floor((dockW - #items * slotW) / 2) + 1
        for idx, it in ipairs(items) do
            local ix = startX + (idx - 1) * slotW
            local bw = slotW - 1
            local pillBg = it.act and colors.orange or (it.alert and colors.red or it.bg)
            local pillFg = it.act and colors.black or (it.alert and colors.white or it.fg)
            fillRect(ix, dy, bw, 1, pillBg)
            drawText(ix, dy, it.ico, pillFg, pillBg, bw, "center")
            drawText(ix, dy + 1, it.lbl, it.act and colors.yellow or colors.white, colors.gray, bw, "center")
            if it.act then
                drawHLine(ix + 1, dy + 2, math.max(2, bw - 2), colors.orange, colors.gray, true)
            elseif it.run or it.alert then
                drawHLine(ix + 2, dy + 2, math.max(1, bw - 4), it.alert and colors.yellow or colors.lime, colors.gray, true)
            end
            addHit("dock_nav", ix, dy, bw, 3, it.id)
        end
    else
        -- 2 格高宽屏 (W >= 68) 单行完整显示全部 9 模块，窄屏回退 7 模块
        fillRect(1, H, W, 1, colors.gray)
        local compact
        if W >= 68 then
            compact = items
        else
            compact = {
                { id = "cockpit", lbl = "驾驶", act = (S.page == 6 and (room == "cockpit" or room == "build")) },
                { id = "map",     lbl = "航图", act = (S.page == 6 and room == "map") },
                { id = "bag",     lbl = "整备", act = (S.page == 6 and room == "bag") },
                { id = "assets",  lbl = "资产", act = (S.page == 3 or S.page == 4) },
                { id = "trade",   lbl = "行情", act = (S.page == 1 and tSub == "market") },
                { id = "ledger",  lbl = "账本", act = (S.page == 1 and tSub == "ledger") },
                { id = "quant",   lbl = "量化", act = (S.page == 1 and tSub == "bot") },
            }
        end
        local cw = math.max(5, math.floor(W / #compact))
        local cx = math.floor((W - cw * #compact) / 2) + 1
        for _, it in ipairs(compact) do
            local bg = it.act and colors.orange or (it.alert and colors.red or colors.lightGray)
            local fg = it.act and colors.black or (it.alert and colors.white or colors.white)
            drawKeycap("dock_nav", cx, H, cw - 1, it.lbl, fg, bg, nil, it.id)
            cx = cx + cw
        end
    end
end

function renderAll()
    if S.inScreensaver then
        renderScreensaver()
    elseif S.fullscreenView then
        SKY.renderFullscreen()
    else
        useTarget(buf, W, H)
        HITBOXES = {}
        buf.setVisible(false)
        buf.setBackgroundColor(colors.black); buf.clear()

        local isWide = (W >= 68 and H >= 30)

        -- [Row 1] 极简黑曜石透明顶栏 (无全宽灰条, 胶囊悬浮于黑底之上)
        drawText(2, 1, "✦", colors.yellow, colors.black)
        drawText(4, 1, isWide and "MONET SKYPORT" or "莫奈云港", colors.white, colors.black)
        local lx = isWide and 18 or 13
        local thName = (THEMES[S.themeIdx] and THEMES[S.themeIdx].name) or "黄铜"
        drawKeycap("theme", lx, 1, 11, "◐" .. utf8Trunc(thName, 8), colors.yellow, colors.gray)
        lx = lx + 12
        local armed = S.simTime < S.resetArmUntil
        drawKeycap("reset", lx, 1, 5, armed and "确认!" or "重置",
            armed and colors.white or colors.lightBlue, armed and colors.red or colors.gray)
        lx = lx + 6

        -- 右侧实时被动现金流 + 音乐音符 + 世界时钟
        local rx = W - 1
        local clkStr = getWorldClockStr()
        drawText(rx - 4, 1, clkStr, colors.white, colors.black)
        rx = rx - 6
        local playing = (S.tapePlaying == true) or (S.music and S.music.enabled == true)
        drawText(rx, 1, "♪", playing and colors.lime or colors.lightGray, colors.black)
        addHit("tape_tog", rx, 1, 1, 1)
        rx = rx - 2
        local pps = getPassivePerSec()
        if pps > 0 and isWide then
            local pStr = "+" .. fmtMoney(pps) .. "/s"
            local pw2 = utf8Width(pStr)
            drawText(rx - pw2 + 1, 1, pStr, colors.lime, colors.black)
            rx = rx - pw2 - 1
        end

        -- 顶栏中央：动态实时通知 / 雷达预警 / 空域气象胶囊
        local midW = rx - lx - 1
        if midW >= 12 then
            local curN = SKY.MAP_NODES[(S.worldMap and S.worldMap.curNode) or 1] or SKY.MAP_NODES[1]
            local _, bName = SKY.getBiome(curN.x, curN.y)
            local msg = string.format("%s · %s", bName, curN.name)
            local mCol = colors.lightBlue
            local radarLv = S.upgrades.radar or 0
            if S.simTime < S.noticeUntil and S.lastNotice ~= "" then
                msg = S.lastNotice; mCol = S.lastNoticeCol
            elseif S.page == 1 and radarLv >= 1 then
                if S.blackSwan then msg = "⚡黑天鹅(" .. math.ceil(S.blackSwan.left) .. "s) " .. S.blackSwan.title; mCol = colors.red
                elseif S.ipo then msg = "★IPO[" .. S.ipo.name .. "]"; mCol = colors.yellow
                elseif S.event then msg = "雷达:" .. S.event.title .. "(" .. math.ceil(S.event.left) .. "s)"; mCol = (S.event.phase == "rumor") and colors.yellow or colors.lime end
            end
            drawText(lx + 1, 1, "· " .. msg, mCol, colors.black, midW, "center")
        end

        -- 主内容区 (顶部留第 2 行黑曜石呼吸间距, 彻底避免与 Row 1 顶栏贴死拥挤!)
        local hasTopGap = (H >= 25)
        local bodyY = hasTopGap and 3 or 2
        local bodyH = isWide and math.max(18, H - bodyY - 3) or math.max(12, H - bodyY)
        if S.page == 1 then SKY.renderTradeHub(bodyY, bodyH)
        elseif S.page == 2 then renderPageQuant(bodyY, bodyH)
        elseif S.page == 3 then SKY.renderAssetPage(bodyY, bodyH)
        elseif S.page == 4 then renderPageUpgrades(bodyY, bodyH)
        elseif S.page == 5 then renderPageLedger(bodyY, bodyH)
        elseif S.page == 7 then SKY.renderPageSalvage(bodyY, bodyH)
        else SKY.renderPageCabin(bodyY, bodyH) end

        drawFloatingDock(isWide)
        buf.setVisible(true)
    end

    if subDisp and (S.frameCount % 2 == 0) then
        renderSecondaryMonitor()
    end
end

-- ============================================================
-- [17. 点击交互分发]
-- ============================================================
function applyPreset(key)
    local p = S.bot.presets and S.bot.presets[key]
    if not p then return end
    S.bot.activePreset = key
    S.bot.allowShort = p.allowShort
    S.bot.allocPct = p.allocPct; S.bot.tpPct = p.tpPct; S.bot.slPct = p.slPct
    S.bot.rsiBuy = p.rsiBuy; S.bot.rsiSell = p.rsiSell; S.bot.gridStep = p.gridStep
    if type(p.perComm) == "table" then S.bot.perComm = clonePerComm(p.perComm) end
    setNotice("已加载量化预设方案 " .. key, colors.orange, 2.2)
    playSfx("tick")
end

function saveCurrentPreset()
    local key = S.bot.activePreset or "A"
    S.bot.presets[key] = {
        allowShort = S.bot.allowShort, allocPct = S.bot.allocPct,
        tpPct = S.bot.tpPct, slPct = S.bot.slPct,
        rsiBuy = S.bot.rsiBuy, rsiSell = S.bot.rsiSell, gridStep = S.bot.gridStep,
        perComm = clonePerComm(S.bot.perComm),
    }
    setNotice("已将当前参数保存到预设 " .. key, colors.cyan, 2.4)
    playSfx("profit")
end

function handleClick(mx, my)
    S.lastInputTime = S.simTime
    if S.inScreensaver then S.inScreensaver = false; playSfx("tick"); return end

    for i = #HITBOXES, 1, -1 do
        local h = HITBOXES[i]
        if mx >= h.x1 and mx <= h.x2 and my >= h.y1 and my <= h.y2 then
            local id, d = h.id, h.data
            if id == "nav" then S.page = d
            elseif id == "dock_nav" then
                if d == "cockpit" then S.page = 6; S.cabinTab = "cockpit"
                elseif d == "map" then S.page = 6; S.cabinTab = "map"
                elseif d == "showcase" then S.page = 6; S.cabinTab = "showcase"
                elseif d == "bag" then S.page = 6; S.cabinTab = "bag"
                elseif d == "cabin_life" then
                    local ch = SKY.HULLS[(S.flagship and S.flagship.hullIdx) or 1] or SKY.HULLS[1]
                    local rooms = {}
                    if ch.hasBedroom then rooms[#rooms + 1] = "home" end
                    if ch.hasTavern  then rooms[#rooms + 1] = "tavern" end
                    if ch.hasGarden  then rooms[#rooms + 1] = "garden" end
                    if #rooms == 0 then
                        S.page = 6; S.cabinTab = "showcase"
                        setNotice("当前座驾为极速纯机舱 · 换购飞艇可解锁卧室/酒馆/温室!", colors.yellow, 2.8)
                    else
                        local curIdx = 0
                        for ri, rn in ipairs(rooms) do if S.cabinTab == rn then curIdx = ri; break end end
                        S.page = 6; S.cabinTab = rooms[(curIdx % #rooms) + 1]
                    end
                elseif d == "assets" then S.page = 3
                elseif d == "trade" then S.page = 1; S.tradeSubTab = "market"
                elseif d == "ledger" then S.page = 1; S.tradeSubTab = "ledger"
                elseif d == "quant" then S.page = 1; S.tradeSubTab = "bot" end
                playSfx("tick")
            elseif SKY.handleSalvageClick and SKY.handleSalvageClick(id, d) then
            elseif id == "jump_comm" then S.selected = d; S.page = 1
            elseif id == "theme" then
                S.themeIdx = (S.themeIdx % #THEMES) + 1; applyPalette(S.themeIdx)
                setNotice("已切换莫奈主题 · " .. THEMES[S.themeIdx].name, colors.orange, 2.0)
            elseif id == "reset" then
                if S.simTime < S.resetArmUntil then
                    if fs.exists(CONFIG.SAVE_FILE) then pcall(fs.delete, CONFIG.SAVE_FILE) end
                    S = createFreshState(); S.lastInputTime = 0; applyPalette(S.themeIdx)
                    setNotice("存档已重置", colors.orange, 2.5)
                else
                    S.resetArmUntil = S.simTime + 3.0
                    setNotice("3秒内再次点击 [确认] 重置存档", colors.red, 3.0)
                end
            elseif id == "ship" then
                local sh = S.ships[d]
                if sh and sh.tipCooldown <= 0 then
                    local tip = math.floor((12 + getPassivePerSec() * 1.4) * sh.cls.tipMul * (1 + (S.upgrades.crane or 0) * 0.25))
                    S.cash = S.cash + tip; S.tipProfit = S.tipProfit + tip; sh.tipCooldown = 1.2
                    S.popups[#S.popups + 1] = { x = sh.x, y = sh.y - 4, text = "+" .. fmtMoney(tip), col = colors.yellow, life = 1.1 }
                    for _ = 1, 6 do S.particles[#S.particles + 1] = { x = sh.x, y = sh.y, vx = (math.random() - 0.5) * 26, vy = (math.random() - 0.5) * 18, life = 0.45, col = colors.yellow } end
                    playSfx("tick")
                end
            elseif id == "crate" and S.crate then
                local rew = S.crate.reward; S.cash = S.cash + rew; S.tipProfit = S.tipProfit + rew
                S.popups[#S.popups + 1] = { x = S.crate.x, y = S.crate.y, text = "+" .. fmtMoney(rew), col = colors.lime, life = 1.3 }
                setNotice("截获云港空投 · 获得 " .. fmtMoney(rew), colors.lime, 2.8)
                playSfx("profit"); S.crate = nil
            elseif id == "sel_comm"   then S.selected = d
            elseif id == "cyc_tf"     then S.tfIdx = (S.tfIdx % #TF_OPTIONS) + 1
            elseif id == "cyc_lev"    then S.levIdx = (S.levIdx % #LEV_OPTIONS) + 1
            elseif id == "lim_long"   then placeLimitOrder(S.selected, "long")
            elseif id == "lim_short"  then
                local rem = 0
                for k = #S.orders, 1, -1 do if S.orders[k].commIdx == S.selected then table.remove(S.orders, k); rem = rem + 1 end end
                if rem > 0 then setNotice("已撤销当前品种 " .. rem .. " 笔挂单", colors.yellow, 2.2) else placeLimitOrder(S.selected, "short") end
            elseif id == "tog_ma"     then S.showMA = not S.showMA
            elseif id == "tog_boll"   then S.showBoll = not S.showBoll
            elseif id == "tog_sr"     then S.showSR = not S.showSR
            elseif id == "tog_sub"    then
                local curI = 1
                for k, v in ipairs(SUB_MODES) do if v == S.subMode then curI = k; break end end
                S.subMode = SUB_MODES[(curI % #SUB_MODES) + 1]
            elseif id == "opt_call"   then buyOption(S.selected, "call")
            elseif id == "opt_put"    then buyOption(S.selected, "put")
            elseif id == "run_opt"    then runAutoOptimizer()
            elseif id == "run_bt"     then runBacktest()
            elseif id == "tog_qtab"   then S.quantRightTab = (S.quantRightTab == "bt") and "logs" or "bt"
            elseif id == "tog_alert"  then togglePriceSentinel(S.selected)
            elseif id == "tog_mm"     then
                S.mm.enabled = not S.mm.enabled
                setNotice(S.mm.enabled and "流动性做市商已启动 · 震荡吃点差，暴走需防逆向风险" or "流动性做市商已关闭",
                    S.mm.enabled and colors.lime or colors.brown, 2.8)
                playSfx("tick")
            elseif id == "acq_rival"    then acquireRival(d)
            elseif id == "attack_rival" then shortReportRival(d)
            elseif id == "swan_rescue"  then rescueBlackSwan()
            elseif id == "ipo_buy"      then subscribeIpo()
            elseif id == "ipo_sell"     then sellIpo()
            elseif id == "arb_open"     then openBasisArb(S.selected)
            elseif id == "p_dd_d"       then S.bot.ddLimit = clamp((S.bot.ddLimit or 15) - 5, 0, 35)
            elseif id == "p_dd_u"       then S.bot.ddLimit = clamp((S.bot.ddLimit or 15) + 5, 0, 35)
            elseif id == "bot_rotate"   then
                S.bot.autoRotate = not S.bot.autoRotate; S.bot.rotAcc = 15.0
                setNotice(S.bot.autoRotate and "全天候智能轮动已开启 (每15s自适应切策略)" or "全天候智能轮动已关闭", S.bot.autoRotate and colors.cyan or colors.brown, 2.5)
            elseif id == "sk_freeze"    then castSkill("freeze")
            elseif id == "sk_shield"    then castSkill("shield")
            elseif id == "sk_turbo"     then castSkill("turbo")
            elseif id == "upg_infra"    then S.upgTab = "infra"
            elseif id == "upg_board"    then S.upgTab = "board"
            elseif id == "eq_buy"       then buyCompanyStake(d)
            elseif id == "bd_pump"      then boardDecree(d, 1)
            elseif id == "bd_dump"      then boardDecree(d, -1)
            elseif id == "do_prestige"  then triggerPrestige()
            elseif id == "buy_sb"       then buySnowball(S.selected)
            elseif id == "led_hall"     then S.ledgerTab = "hall"
            elseif id == "buy_mus"      then buyCollectible(d)
            elseif id == "hb_exp"       then S.harborTab = "exp"
            elseif id == "hb_ship"      then S.harborTab = "ship"
            elseif id == "hb_fish"      then S.harborTab = "fish"
            elseif id == "hb_atc"       then S.harborTab = "atc"
            elseif id == "fl_hull"      then
                local nextI = S.flagship.hullIdx or 1
                for _ = 1, #SKY.HULLS do
                    nextI = (nextI % #SKY.HULLS) + 1
                    if S.ownedShips and S.ownedShips[nextI] then S.flagship.hullIdx = nextI; break end
                end
                playSfx("tick")
            elseif id == "fl_paint"     then S.cabinTab = "showcase"; setNotice("在[鉴赏]展厅购买并换装专属涂装!", colors.yellow, 2.4); playSfx("tick")
            elseif id == "fl_trail"     then S.flagship.trailIdx = (S.flagship.trailIdx % #SKY.TRAILS) + 1; playSfx("tick")
            elseif id == "atc_guide"    then SKY.guideAtc()
            elseif id == "fish_cast"    then SKY.castFish()
            elseif id == "fish_reel"    then SKY.reelFish()
            elseif id == "mus_tog"      then SKY.toggleTape()
            elseif id == "mus_next"     then SKY.nextTape()
            elseif id == "cb_cockpit"   then S.cabinTab = "cockpit"
            elseif id == "cb_build" then
                if S.worldMap and S.worldMap.dstNode then
                    setNotice("航行中无法实地施工，请靠港后建造!", colors.yellow, 2.2)
                else
                    S.page = 6; S.cabinTab = "build"
                end
                playSfx("tick")
            elseif id == "pb_sel"       then S.portBuildSel = clamp(d, 1, #(SKY.PORT_BUILDINGS or { 1 })); playSfx("tick")
            elseif id == "pb_buy"       then SKY.buildPortStruct(d)
            elseif id == "pb_remote"    then if type(d) == "table" then SKY.buildPortStruct(d.bId, d.nodeId) end
            elseif id == "ast_fly_port" then S.page = 6; S.cabinTab = "map"; S.worldMap.selNode = d; SKY.centerMapOn(d); playSfx("tick")
            elseif id == "bag_mode"     then S.bagMode = d; playSfx("tick")
            elseif id == "bag_pg"       then S.bagPartPage = ((S.bagPartPage or 1) % 3) + 1; playSfx("tick")
            elseif id == "cb_dock" or id == "enter_dock" then
                local cn = SKY.MAP_NODES[(S.worldMap and S.worldMap.curNode) or 1]
                if cn and cn.role == "shipyard_port" then S.cabinTab = "dock"
                else S.cabinTab = "map"; S.worldMap.selNode = 5; SKY.centerMapOn(5); setNotice("买船/改装必须飞往地图上的【造船厂】!", colors.yellow, 2.8) end
                playSfx("tick")
            elseif id == "enter_salvage" then
                local cn = SKY.MAP_NODES[(S.worldMap and S.worldMap.curNode) or 1]
                if cn and cn.role == "salvage_port" then S.page = 7; S.portOverlay = nil
                else
                    local nid = SKY.findNearestRoleNode and SKY.findNearestRoleNode((S.worldMap and S.worldMap.curNode) or 1, "salvage_port") or 16
                    S.page = 6; S.cabinTab = "map"; S.worldMap.selNode = nid; SKY.centerMapOn(nid)
                    setNotice("声纳打捞必须飞往地图上的【声纳打捞站】!", colors.cyan, 2.8)
                end
                playSfx("tick")
            elseif id == "map_zoom"     then SKY.zoomMap(d)
            elseif id == "port_act"     then SKY.openPortFacility(d)
            elseif id == "ad_next"      then SKY.nextPortAd()
            elseif id == "ad_jump"      then SKY.jumpFromPortAd()
            elseif id == "port_close"   then SKY.openPortFacility("close")
            elseif id == "go_trade"     then S.page = 1; S.portOverlay = nil; playSfx("tick")
            elseif id == "pick_pax"     then SKY.pickupTraveler()
            elseif id == "tape_tog"     then SKY.toggleTape()
            elseif id == "tape_next"    then SKY.nextTape()
            elseif id == "tape_buy"     then SKY.buyTape(d)
            elseif id == "map_pan" then
                if d == "L" then SKY.panMap(-42, 0)
                elseif d == "R" then SKY.panMap(42, 0)
                elseif d == "U" then SKY.panMap(0, -28)
                elseif d == "D" then SKY.panMap(0, 28)
                else SKY.centerMapOn(S.worldMap.curNode) end
                playSfx("tick")
            elseif id == "scrap_dig"    then SKY.scavengeScrap()
            elseif id == "wild_camp"    then SKY.campWild()
            elseif id == "show_mode"    then S.showcaseMode = (S.showcaseMode == "hangar") and "blueprint" or "hangar"; playSfx("tick")
            elseif id == "helm_steer"   then SKY.steerShip(d)
            elseif id == "tt_rot" then
                if d == "L" then S.ttPaused = true; S.ttYaw = (S.ttYaw or 0.45) - 0.45
                elseif d == "R" then S.ttPaused = true; S.ttYaw = (S.ttYaw or 0.45) + 0.45
                elseif d == "P" then S.ttPaused = not S.ttPaused
                elseif d == "T" then S.ttPitch = ((S.ttPitch or 0.24) > 0.35) and 0.14 or 0.48 end
                playSfx("tick")
            elseif id == "dock_cat"     then S.dockCat = d; S.dockPage = 1; playSfx("tick")
            elseif id == "cas_mode"     then SKY.ensureCasino().mode = d; playSfx("tick")
            elseif id == "cas_bet"      then SKY.casinoSetBet(d)
            elseif id == "cas_loan"     then SKY.casinoLoan()
            elseif id == "bj_deal"      then SKY.bjDeal()
            elseif id == "bj_hit"       then SKY.bjHit()
            elseif id == "bj_stand"     then SKY.bjStand()
            elseif id == "bj_dbl"       then SKY.bjDouble()
            elseif id == "dice_go"      then SKY.playDice(d)
            elseif id == "crash_go"     then SKY.crashStart()
            elseif id == "crash_out"    then SKY.crashCashout()
            elseif id == "cb_cargo"     then S.cabinTab = "cargo"
            elseif id == "cb_assets"    then S.cabinTab = "assets"
            elseif id == "cb_map"       then S.cabinTab = "map"
            elseif id == "cb_wheel"     then S.cabinTab = "wheel"
            elseif id == "map_sel"      then S.worldMap.selNode = d; playSfx("tick")
            elseif id == "map_go"       then SKY.startMapTravel(d)
            elseif id == "map_load"     then SKY.loadMapCargo()
            elseif id == "map_prom"     then SKY.takeDeliveryPromise()
            elseif id == "enc_a"        then SKY.resolveEncounter("A")
            elseif id == "enc_b"        then SKY.resolveEncounter("B")
            elseif id == "enc_c"        then SKY.resolveEncounter("C")
            elseif id == "enc_g"        then SKY.resolveEncounter("G")
            elseif id == "buy_ammo"     then SKY.buyAmmo()
            elseif id == "wheel_go"     then SKY.spinWheel()
            elseif id == "cb_bag"       then S.cabinTab = "bag"
            elseif id == "cb_showcase" or id == "fs_show" then S.fullscreenView = true; S.viewMode = "showcase"; playSfx("tick")
            elseif id == "cb_casino"    then S.cabinTab = "casino"
            elseif id == "paint_buy"    then SKY.buyOrEquipPaint(d)
            elseif id == "slot_go"      then SKY.pullSlot(d)
            elseif id == "tr_sub"       then S.tradeSubTab = d; playSfx("tick")
            elseif id == "bot_buy_cash" then SKY.unlockBotByCash()
            elseif id == "go_casino_map"then S.page = 6; S.cabinTab = "map"; S.worldMap.selNode = 9; SKY.centerMapOn(9)
            elseif id == "ast_infra_go" then S.assetSubTab = "infra"; playSfx("tick")
            elseif id == "bag_use"      then SKY.useBagItem(d)
            elseif id == "bag_buy"      then SKY.buyBagItem(d)
            elseif id == "gad_buy"      then SKY.buyGadget(d)
            elseif id == "gad_use"      then SKY.useGadget(d)
            elseif id == "end_close"    then if S.story then S.story.activeEnding = nil end; playSfx("tick")
            elseif id == "end_gallery"  then if SKY.cycleEndingGallery then SKY.cycleEndingGallery() end
            elseif id == "letter_open"  then S.page = 6; S.cabinTab = "cockpit"; if SKY.ensureStory then SKY.ensureStory() end; S.story.letterOpen = true; playSfx("tick")
            elseif id == "letter_close" then if S.story then S.story.letterOpen = false end; setNotice("已将【极光邀请信】折进背包，随时可重读。", colors.yellow, 2.6); playSfx("tick")
            elseif id == "part_buy"     then SKY.buyAndEquipPart(d)
            elseif id == "crew_rec"     then SKY.recruitCrew(d)
            elseif id == "cas_bet"      then SKY.playCasino(d)
            elseif id == "go_realty"    then S.page = 6; S.cabinTab = "map"; S.worldMap.selNode = 2; SKY.centerMapOn(2)
            elseif id == "go_ast_tab"   then S.cabinTab = "assets"
            elseif id == "go_bag_tab"   then S.cabinTab = "bag"
            elseif id == "go_dock"      then S.page = 6; local cn = SKY.MAP_NODES[S.worldMap.curNode]; if cn and cn.role == "shipyard_port" then S.cabinTab = "dock" else S.cabinTab = "map"; S.worldMap.selNode = 5; SKY.centerMapOn(5); setNotice("请飞往地图上的【造船厂】进入船坞!", colors.yellow, 2.8) end
            elseif id == "ast_sub"      then S.assetSubTab = d; playSfx("tick")
            elseif id == "farm_harv"    then
                if (S.farmProg or 0) >= 1.0 then
                    S.farmProg = 0; S.cash = S.cash + 95
                    setNotice("★ 收获浮空耕地特产! +$95", colors.lime, 2.8); playSfx("gold")
                else
                    S.farmProg = math.min(1.0, (S.farmProg or 0) + 0.25); playSfx("tick")
                end
            elseif id == "dock_pg"      then
                local cat = S.dockCat or "plane"; local cnt = 0
                for _, h in ipairs(SKY.HULLS) do if (cat=="plane" and h.kind=="飞机") or (cat=="airship" and h.kind=="飞艇") then cnt = cnt + 1 end end
                local maxP = math.max(1, math.ceil(cnt / 5))
                S.dockPage = ((S.dockPage or 1) % maxP) + 1; playSfx("tick")
            elseif id == "ast_sel"      then S.assetSel = d; playSfx("tick")
            elseif id == "ast_buy"      then SKY.buyAsset(d)
            elseif id == "ship_fuel"    then SKY.refuelShip()
            elseif id == "ship_rep"     then SKY.repairShip()
            elseif id == "ship_upg"     then SKY.buyShipUpgrade(d)
            elseif id == "cargo_go"     then SKY.startCargoJob(d)
            elseif id == "cargo_ref"    then SKY.refreshCargoJobs(); playSfx("tick")
            elseif id == "tav_ale"      then SKY.tavernDrinkAle()
            elseif id == "tav_rumor"    then SKY.tavernAskRumor()
            elseif id == "dock_sel"     then S.dockSel = d; playSfx("tick")
            elseif id == "dock_buy"     then SKY.buyOrSelectShip(d)
            elseif id == "tog_view"     then S.viewMode = (S.viewMode == "fpv") and "tpv" or "fpv"; playSfx("tick")
            elseif id == "fire_can"     then SKY.fireCannons()
            elseif id == "cb_home"      then S.cabinTab = "home"
            elseif id == "cb_tavern"    then S.cabinTab = "tavern"
            elseif id == "cb_garden"    then S.cabinTab = "garden"
            elseif id == "fs_enter"     then S.fullscreenView = true; playSfx("tick")
            elseif id == "fs_exit"      then S.fullscreenView = false; if S.viewMode == "showcase" then S.viewMode = "fpv" end; playSfx("tick")
            elseif id == "turn_wheel"   then S.wheelTurn = ((S.wheelTurn or 0) + 1) % 8; S.heading = ((S.heading or 42) + 15) % 360; playSfx("tick")
            elseif id == "sky_cycle"    then
                local ord = { "blue", "sunset", "black", "aurora" }
                local cur = SKY.getEffectiveSky()
                local nx = "blue"
                for idx, m in ipairs(ord) do if m == cur then nx = ord[(idx % #ord) + 1]; break end end
                S.skyMode = nx; playSfx("tick")
            elseif id == "sky_sunset"   then S.skyMode = "sunset"; setNotice("窗外天色已切换为 [落日余晖]", colors.yellow, 2.2); playSfx("tick")
            elseif id == "sky_blue"     then S.skyMode = "blue";   setNotice("窗外天色已切换为 [蔚蓝晴空]", colors.cyan, 2.2); playSfx("tick")
            elseif id == "sky_black"    then S.skyMode = "black";  setNotice("窗外天色已切换为 [深邃黑夜星空]", colors.white, 2.2); playSfx("tick")
            elseif id == "sky_aurora"   then S.skyMode = "aurora"; setNotice("窗外天色已切换为 [翡翠极光绿]", colors.lime, 2.2); playSfx("gold")
            elseif id == "sky_auto"     then S.skyMode = "auto";   setNotice("天色恢复昼夜自动演替", colors.orange, 2.0); playSfx("tick")
            elseif id == "set_thr"      then S.throttle = (S.throttle % 3) + 1; playSfx("tick")
            elseif id == "tog_light"    then S.cabinLights = not S.cabinLights; playSfx("tick")
            elseif id == "wish_star"    then SKY.wishShootingStar()
            elseif id == "drink_esp"    then SKY.drinkEspresso()
            elseif id == "pour_ck"      then SKY.pourCocktail()
            elseif id == "cat_pet"      then SKY.petCat(false)
            elseif id == "cat_feed"     then SKY.petCat(true)
            elseif id == "fw_go"        then SKY.launchFireworks(4)
            elseif id == "gd_act"       then SKY.plantOrHarvest(d)
            elseif id == "set_wth"      then SKY.setWeatherManual(d)
            elseif id == "tav_a"        then SKY.serveTavern("A")
            elseif id == "tav_b"        then SKY.serveTavern("B")
            elseif id == "copy_rv"      then
                if S.copyRivalIdx == d then
                    S.copyRivalIdx = 0; setNotice("已关闭 AI 镜像跟单", colors.brown, 2.0)
                else
                    S.copyRivalIdx = d; setNotice("已开启镜像跟单 [" .. S.rivals[d].name .. "] (自动同步开平仓)", colors.cyan, 3.0)
                end
                playSfx("tick")
            elseif id == "led_curve"  then S.ledgerTab = "curve"
            elseif id == "led_inst"   then S.ledgerTab = "inst"
            elseif id == "led_ach"    then S.ledgerTab = "ach"
            elseif id == "etf_long"   then tradeEtf("long")
            elseif id == "etf_short"  then tradeEtf("short")
            elseif id == "etf_close"  then tradeEtf("close")
            elseif id == "fund_raise" then
                local nw = getNetWorth(); local _, myRank = getRanking()
                local f = S.fund
                if (myRank <= 2 or nw >= 1200) and f.aum < nw * 2.5 then
                    local amt = clamp(math.floor(nw * 0.5), 300, 8000)
                    f.active = true; f.aum = f.aum + amt; S.cash = S.cash + amt
                    f.hwm = math.max(f.hwm, getNetWorth() + f.aum)
                    setNotice("私募募资成功! 托管资金 +" .. fmtMoney(amt) .. " 已入操盘池", colors.yellow, 3.2)
                    playSfx("gold")
                    if f.aum >= 1000 then unlockAchievement("fund_1k") end
                else
                    setNotice("需排名进前2或净值≥$1.2K，且AUM未达上限", colors.brown, 2.5)
                end
            elseif id == "fund_close" then
                local f = S.fund
                if f.aum > 0 then
                    if S.cash >= f.aum then
                        S.cash = S.cash - f.aum; local retA = f.aum
                        f.aum = 0; f.active = false; f.hwm = 0
                        setNotice("私募已清盘 · 退还投资人本金 " .. fmtMoney(retA), colors.cyan, 3.0)
                        playSfx("tick")
                    else
                        setNotice("现金不足以全额退还 AUM，请先平仓或赎回国债", colors.red, 2.8)
                    end
                end
            elseif id == "loan_take" then
                local nw = getNetWorth()
                if S.loan < nw * 1.2 then
                    local amt = clamp(math.floor(nw * 0.4), 200, 10000)
                    S.loan = S.loan + amt; S.cash = S.cash + amt
                    setNotice("央库放款 +" .. fmtMoney(amt) .. " · 注意维持担保线", colors.orange, 2.8)
                    playSfx("tick")
                else
                    setNotice("已达信贷授信上限 (1.2x净值)", colors.red, 2.4)
                end
            elseif id == "loan_repay" then
                if S.loan > 0 then
                    local pay = math.min(S.cash, S.loan)
                    if pay >= 1 then
                        S.cash = S.cash - pay; S.loan = math.max(0, S.loan - pay)
                        setNotice("已偿还信贷 " .. fmtMoney(pay) .. (S.loan < 1 and " (已结清)" or ""), colors.lime, 2.6)
                        if S.loan < 1 then S.loan = 0 end
                        playSfx("profit")
                    else
                        setNotice("现金不足，无法还款", colors.red, 2.0)
                    end
                end
            elseif id == "bond_buy" then
                local amt = clamp(math.floor(S.cash * 0.35), 50, 20000)
                if S.cash >= amt and amt >= 50 then
                    S.cash = S.cash - amt; S.bond = S.bond + amt
                    setNotice("买入隔夜国债 " .. fmtMoney(amt) .. " · 稳定吃息中", colors.lime, 2.5)
                    playSfx("tick")
                else
                    setNotice("现金不足 $50，无法购买国债", colors.brown, 2.0)
                end
            elseif id == "bond_sell" then
                if S.bond > 0 then
                    local amt = S.bond; S.cash = S.cash + amt; S.bond = 0
                    setNotice("已赎回全部国债 " .. fmtMoney(amt), colors.cyan, 2.5)
                    playSfx("profit")
                end
            elseif id == "auc_bid" and S.auction then
                local au = S.auction
                if not au.bidderIsPlayer then
                    local bid = math.floor(au.curBid * 1.18 + 15)
                    if S.cash >= bid then
                        au.curBid = bid; au.bidder = "你"; au.bidderIsPlayer = true
                        setNotice("出价成功! 当前最高 " .. fmtMoney(bid), colors.yellow, 2.2)
                        playSfx("tick")
                    else
                        setNotice("现金不足，无法出价 " .. fmtMoney(bid), colors.red, 2.2)
                    end
                end
            elseif id == "tog_rivals" then S.showRivals = not S.showRivals
            elseif id == "long_1"     then openPosition(S.selected, "long", 1, LEV_OPTIONS[S.levIdx], false)
            elseif id == "long_10"    then openPosition(S.selected, "long", 10, LEV_OPTIONS[S.levIdx], false)
            elseif id == "long_half"  then
                local m, lv = S.market[S.selected], LEV_OPTIONS[S.levIdx]
                openPosition(S.selected, "long", math.max(1, math.floor((S.cash * 0.5) / math.max(0.01, m.price / lv + m.price * getFeeRate()))), lv, false)
            elseif id == "long_all"   then
                local m, lv = S.market[S.selected], LEV_OPTIONS[S.levIdx]
                openPosition(S.selected, "long", math.floor(S.cash / math.max(0.01, m.price / lv + m.price * getFeeRate())), lv, false)
            elseif id == "short_1"    then openPosition(S.selected, "short", 1, LEV_OPTIONS[S.levIdx], false)
            elseif id == "short_10"   then openPosition(S.selected, "short", 10, LEV_OPTIONS[S.levIdx], false)
            elseif id == "short_half" then
                local m, lv = S.market[S.selected], LEV_OPTIONS[S.levIdx]
                openPosition(S.selected, "short", math.max(1, math.floor((S.cash * 0.5) / math.max(0.01, m.price / lv + m.price * getFeeRate()))), lv, false)
            elseif id == "close_all"  then
                local m = S.market[S.selected]
                if m.pos ~= 0 then closePosition(S.selected, math.abs(m.pos), false)
                else
                    local lv = LEV_OPTIONS[S.levIdx]
                    openPosition(S.selected, "short", math.floor(S.cash / math.max(0.01, m.price / lv + m.price * getFeeRate())), lv, false)
                end
            elseif id == "preset_load" then applyPreset(d)
            elseif id == "preset_save" then saveCurrentPreset()
            elseif id == "bot_toggle"  then
                S.bot.enabled = not S.bot.enabled
                setNotice(S.bot.enabled and "量化总控已上线" or "量化总控已暂停", S.bot.enabled and colors.lime or colors.brown, 2.0)
            elseif id == "bot_short"  then S.bot.allowShort = not S.bot.allowShort
            elseif id == "pc_tog"     then S.bot.perComm[d].enabled = not S.bot.perComm[d].enabled
            elseif id == "pc_strat"   then S.bot.perComm[d].stratIdx = (S.bot.perComm[d].stratIdx % #STRATEGIES) + 1
            elseif id == "p_alloc_d"  then S.bot.allocPct = clamp(S.bot.allocPct - 10, 10, 80)
            elseif id == "p_alloc_u"  then S.bot.allocPct = clamp(S.bot.allocPct + 10, 10, 80)
            elseif id == "p_tp_d"     then S.bot.tpPct = clamp(S.bot.tpPct - 2, 4, 60)
            elseif id == "p_tp_u"     then S.bot.tpPct = clamp(S.bot.tpPct + 2, 4, 60)
            elseif id == "p_sl_d"     then S.bot.slPct = clamp(S.bot.slPct - 2, 0, 35)
            elseif id == "p_sl_u"     then S.bot.slPct = clamp(S.bot.slPct + 2, 0, 35)
            elseif id == "p_rbuy_d"   then S.bot.rsiBuy = clamp(S.bot.rsiBuy - 3, 15, 45)
            elseif id == "p_rbuy_u"   then S.bot.rsiBuy = clamp(S.bot.rsiBuy + 3, 15, 45)
            elseif id == "p_rsel_d"   then S.bot.rsiSell = clamp(S.bot.rsiSell - 3, 55, 85)
            elseif id == "p_rsel_u"   then S.bot.rsiSell = clamp(S.bot.rsiSell + 3, 55, 85)
            elseif id == "p_grid_d"   then S.bot.gridStep = clamp(S.bot.gridStep - 1, 2, 20)
            elseif id == "p_grid_u"   then S.bot.gridStep = clamp(S.bot.gridStep + 1, 2, 20)
            elseif id == "hw_sfx"     then S.hwSound = not S.hwSound; playSfx("tick")
            elseif id == "hw_rs"      then S.hwRedstone = not S.hwRedstone; if S.hwRedstone then pulseRedstone(1.0) end
            elseif id == "hw_ss"      then S.screensaverOn = not S.screensaverOn
            elseif id == "exp_go" then
                local def = EXPEDITIONS[d]; local maxActive = 1 + math.floor((S.upgrades.berth or 0) / 2)
                if def and S.cash >= def.cost and #S.expeditions < maxActive then
                    S.cash = S.cash - def.cost
                    local dur = math.max(10, math.floor(def.dur * (1 - (S.upgrades.engine or 0) * 0.1)))
                    S.expeditions[#S.expeditions + 1] = { idx = d, left = dur, total = dur }
                    setNotice("舰队出发 · " .. def.name, colors.orange, 2.5); playSfx("tick")
                end
            elseif id == "upg_buy" then
                if d == "radar" then
                    S.page = 6; S.cabinTab = "map"; S.worldMap.selNode = 6
                    setNotice("★ 行情雷达仅限在 [幸运大转盘] 中抽取解锁与升星!", colors.cyan, 3.5)
                    playSfx("tick"); return
                end
                for _, u in ipairs(UPGRADES) do
                    if u.id == d then
                        local lv = S.upgrades[u.id] or 0; local cost = math.floor(u.baseCost * (u.scale ^ lv))
                        if lv < u.maxLv and S.cash >= cost then
                            S.cash = S.cash - cost; S.upgrades[u.id] = lv + 1
                            setNotice(u.name .. " 升级至 Lv" .. (lv + 1), colors.yellow, 2.5); playSfx("profit")
                        end
                        break
                    end
                end
            end
            return
        end
    end
end

-- ============================================================
-- [18. 主循环入口 (20Hz)]
-- ============================================================
function main()
    math.randomseed(os.epoch("utc") % 2147483647)
    initHardware()
    S = createFreshState()
    loadSave()
    applyPalette(S.themeIdx)
    rebuildBuffers()
    runBootAnimation()
    applyPalette(S.themeIdx)

    local pw, ph = getHarborSize()
    initSkyDecor(pw, ph)

    local timerId = os.startTimer(CONFIG.TICK_RATE)
    local lastClock = os.clock()
    renderAll()

    while true do
        local ev, p1, p2, p3 = os.pullEvent()
        if ev == "timer" and p1 == timerId then
            local now = os.clock()
            local dt = clamp(now - lastClock, 0.01, 0.25)
            lastClock = now
            updateSimulation(dt)
            if SKY.updateSalvage then SKY.updateSalvage(dt) end
            renderAll()
            timerId = os.startTimer(CONFIG.TICK_RATE)
        elseif ev == "monitor_touch" and isMonitor then
            if subDisp and subDispAliases[p1] then
                S.subModeScreen = (S.subModeScreen == 1) and 2 or 1
                renderSecondaryMonitor()
            elseif dispAliases[p1] or p1 == dispName then
                handleClick(p2, p3); renderAll()
            end
        elseif ev == "mouse_click" and not isMonitor then
            handleClick(p2, p3); renderAll()
        elseif ev == "speaker_audio_empty" then
            if SKY.onSpeakerAudioEmpty then SKY.onSpeakerAudioEmpty() end
        elseif ev == "monitor_resize" or ev == "term_resize" then
            rebuildBuffers(); applyPalette(S.themeIdx); renderAll()
        elseif ev == "key" and p1 == keys.q then
            if SKY.stopDfpwm then SKY.stopDfpwm() end
            pcall(redstone.setOutput, CONFIG.RS_OUT_SIDE, false)
            break
        end
    end
end

ok, err = pcall(main)
if not ok then
    pcall(redstone.setOutput, CONFIG.RS_OUT_SIDE, false)
    if disp and disp.setBackgroundColor then
        disp.setBackgroundColor(colors.black); disp.setTextColor(colors.red)
        disp.clear(); disp.setCursorPos(1, 1); disp.write("Skyport Error: " .. tostring(err))
    end
    printError(err)
end
end

runMain(G)
