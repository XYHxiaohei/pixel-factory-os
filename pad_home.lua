-- ============================================================
-- pad_home.lua · AMOLED 亚像素开机动画 & 全新推翻重做
-- iPadOS Bento 控制中心桌面 (56x28 掌上平板 + 26x20 自适应)
-- ============================================================

local FN      = CTX.FN
local GFX     = CTX.GFX
local osState = CTX.state
local CONFIG  = CTX.CONFIG

-- [1. AMOLED 亚像素 Prism 开机动画]
function FN.runBootAnimation()
    local bootPal = {
        [colors.black]     = 0x090B0F,
        [colors.gray]      = 0x161922,
        [colors.lightGray] = 0x262B38,
        [colors.white]     = 0xF5F3EE,
        [colors.lime]      = 0xE0BC75, -- 拉丝黄铜金
        [colors.cyan]      = 0x76C5C4, -- 莫奈青
        [colors.yellow]    = 0xF5D996,
        [colors.purple]    = 0xA88EE8, -- 双子星紫
        [colors.pink]      = 0xEE95AE, -- 玫瑰粉
        [colors.blue]      = 0x354B75,
        [colors.brown]     = 0x8A93A6,
        [colors.orange]    = 0xE49B5C,
        [colors.red]       = 0xE06875,
    }
    GFX.applyCustomPalette(bootPal)

    local totalFrames = 18
    local stepSec = 0.065

    local function drawBootFrame(frame)
        local win, w, h, isBuf = GFX.getCanvas()
        if isBuf then win.setVisible(false) end
        win.setBackgroundColor(colors.black)
        win.setTextColor(colors.white)
        win.clear()

        local pct = math.min(1, frame / totalFrames)
        local isWide = (w >= 44 and h >= 24)

        -- 居中 2x3 亚像素四芒星棱镜徽标
        local scW = isWide and 12 or 8
        local scH = isWide and 6 or 4
        local sc = GFX.newSubCanvas(scW, scH, colors.black)
        local cx, cy = sc.pw * 0.5 + 0.5, sc.ph * 0.5 + 0.5
        local rMax = math.min(sc.pw, sc.ph) * 0.44
        local rNow = rMax * math.min(1, frame / 8)
        if rNow >= 1 then
            sc:circle(cx, cy, rNow, colors.blue)
            -- 菱形星芒（逐阶段点亮：黄铜金 -> 莫奈青 -> 双子紫 -> 玫瑰粉）
            sc:line(cx, cy - rNow, cx + rNow * 0.35, cy, colors.lime)
            if frame >= 3 then sc:line(cx + rNow, cy, cx, cy + rNow * 0.35, colors.cyan) end
            if frame >= 5 then sc:line(cx, cy + rNow, cx - rNow * 0.35, cy, colors.purple) end
            if frame >= 7 then sc:line(cx - rNow, cy, cx, cy - rNow * 0.35, colors.pink) end
            sc:fillCircle(cx, cy, math.max(1, rNow * 0.25), colors.white)
        end
        local logoX = math.max(1, math.floor((w - scW) / 2) + 1)
        local logoY = isWide and math.max(2, math.floor(h * 0.16)) or 2
        sc:render(win, logoX, logoY)

        -- 品牌主标题
        local brandY = logoY + scH + 1
        if frame >= 3 then
            local brand = isWide and "✦  M O N E T   P A D   O S  ✦" or "✦ Monet Pad OS ✦"
            local bx = math.max(1, math.floor((w - FN.utf8Width(brand)) / 2) + 1)
            GFX.drawText(win, bx, brandY, brand, colors.white, colors.black)
            if isWide and frame >= 6 then
                local sub = "P R I S M   E D I T I O N   ·   " .. tostring(w) .. "x" .. tostring(h)
                local sx = math.max(1, math.floor((w - #sub) / 2) + 1)
                GFX.drawText(win, sx, brandY + 1, sub, colors.lime, colors.black)
            end
        end

        -- 亚像素胶囊加载进度条
        local barY = brandY + (isWide and 3 or 2)
        local bw = math.min(isWide and 30 or 18, w - 4)
        local bx = math.max(1, math.floor((w - bw) / 2) + 1)
        GFX.subBar(win, bx, barY, bw, pct, pct >= 1 and colors.cyan or colors.lime, colors.lightGray, colors.black, true)

        -- 底部三频道无线实时握手圆角卡片
        local cardY = barY + 2
        local cardH = isWide and 4 or 3
        if cardY + cardH <= h - 1 then
            local cw = math.min(w - 4, isWide and 36 or 24)
            local ccx = math.floor((w - cw) / 2) + 1
            GFX.drawCard(win, ccx, cardY, cw, cardH, colors.gray, colors.black)

            local mOk = (CTX.modem ~= nil)
            local fOk = (osState.fac.synced == true)
            local uOk = (osState.mus.synced == true)
            local dOk = FN.isDroneOnline()
            local fSt = fOk and FN.tr("LINKED", "已连接") or (mOk and FN.tr("SYNC..", "握手中") or FN.tr("NO MDM", "无无线"))
            local uSt = uOk and FN.tr("LINKED", "已连接") or (mOk and FN.tr("SYNC..", "握手中") or "--")
            local dSt = dOk and FN.tr("ONLINE", "在线")   or FN.tr("STANDBY", "监听中")

            GFX.drawText(win, ccx + 2, cardY,     FN.tr("Factory  CH:6699", "⚙ 加工中心  6699"), colors.white, colors.gray, cw - 10)
            GFX.drawText(win, ccx + cw - FN.utf8Width(fSt) - 2, cardY, fSt, fOk and colors.cyan or colors.yellow, colors.gray)

            GFX.drawText(win, ccx + 2, cardY + 1, FN.tr("Music    CH:6688", "♪ 点唱主机  6688"), colors.white, colors.gray, cw - 10)
            GFX.drawText(win, ccx + cw - FN.utf8Width(uSt) - 2, cardY + 1, uSt, uOk and colors.cyan or colors.brown, colors.gray)

            if cardH >= 4 then
                GFX.drawText(win, ccx + 2, cardY + 2, FN.tr("PX4 Link CH:6677", "✈ 飞控雷达  6677"), colors.white, colors.gray, cw - 10)
                GFX.drawText(win, ccx + cw - FN.utf8Width(dSt) - 2, cardY + 2, dSt, dOk and colors.lime or colors.brown, colors.gray)
            end
        end

        local hint = FN.tr("Tap anywhere to skip", "轻触屏幕跳过动画")
        local hx = math.max(1, math.floor((w - FN.utf8Width(hint)) / 2) + 1)
        GFX.drawText(win, hx, h, hint, colors.brown, colors.black, w)
        if isBuf then win.setVisible(true) end
    end

    drawBootFrame(0)
    local frame = 0
    local stepT = os.startTimer(stepSec)
    while frame < totalFrames do
        local ev, p1, p2, p3, p4, p5 = os.pullEvent()
        if ev == "timer" and p1 == stepT then
            frame = frame + 1
            drawBootFrame(frame)
            if frame < totalFrames then stepT = os.startTimer(stepSec) end
        elseif ev == "modem_message" and type(p4) == "table" then
            FN.handleModemPacket(p2, p4, p5)
            drawBootFrame(frame)
        elseif ev == "mouse_click" or ev == "key" then
            break
        elseif ev == "term_resize" then
            GFX.resetCanvas()
            GFX.applyCustomPalette(bootPal)
            drawBootFrame(frame)
        end
    end

    if CTX.localSpeaker and CTX.localSpeaker.playSound then
        pcall(CTX.localSpeaker.playSound, "minecraft:block.note_block.chime", 0.3, 1.0)
        os.sleep(0.08)
        pcall(CTX.localSpeaker.playSound, "minecraft:block.note_block.chime", 0.3, 1.5)
    end
    GFX.resetCanvas()
    GFX.applyPalette()
    pcall(term.current().clear)
end

-- [2. 双子智能巡检语录生成器（桌面 Bento 卡片 & 立绘室共享）]
function FN.getGeminiBriefing()
    local fac, mus, gem = osState.fac, osState.mus, osState.gem
    local mn = osState.miner
    local ms = mn and mn.summary
    local lowList = fac.lowStock or {}
    local kin = fac.kinetic or {}
    local vPct = (fac.vaultTotal and fac.vaultTotal > 0) and math.floor((fac.vaultUsed / fac.vaultTotal) * 100 + 0.5) or 0
    local isPlay = (mus.playing and not mus.paused)
    local mAlerts = (ms and tonumber(ms.alerts)) or 0
    local mOnline = (ms and tonumber(ms.online)) or 0
    local mTotal  = (ms and tonumber(ms.total)) or 0
    local mcHour  = os.time and os.time() or 12

    local speech = ""
    local actId, actLbl, actBg, actFg = "open_gemini", FN.tr("Studio", "立绘▸"), colors.purple, colors.white
    local moodBadge, moodCol = "✦", colors.lime

    if gem.mode == "fortune" and gem.fortuneTxt then
        speech = gem.fortuneTxt
        moodBadge, moodCol = "★", colors.yellow
    elseif gem.manual and gem.quipIdx > 0 then
        local list = CONFIG.ENABLE_CN_UI and CTX.GEM_QUIPS_CN or CTX.GEM_QUIPS_EN
        speech = list[((gem.quipIdx - 1) % #list) + 1]
    elseif mAlerts > 0 then
        speech = string.format(FN.tr("Miner alert (%d)! Check stuck/low-fuel turtles!", "矿队有 %d 项告警！有海龟受阻或缺油，快去看看～"), mAlerts)
        actId, actLbl, actBg, actFg = "open_miner", FN.tr("Rescue", "去救场"), colors.red, colors.white
        moodBadge, moodCol = "!", colors.red
    elseif kin.over then
        speech = FN.tr("Stress overloaded! Check RPM or pause a line!", "主轴应力过载啦！快去调速或暂停产线！")
        actId, actLbl, actBg, actFg = "open_kinetic", FN.tr("Check SU", "去调速"), colors.red, colors.white
        moodBadge, moodCol = "!", colors.red
    elseif #lowList > 0 then
        local f = lowList[1]
        speech = string.format(FN.tr("%s is low (%d/%d)! Restock?", "%s 库存告急 (%d/%d)，要不要补货或下矿？"),
            f.name or f.id, f.have or 0, f.min or 0)
        actId, actLbl, actBg, actFg = "open_vault", FN.tr("Vault", "去全仓"), colors.orange, colors.black
        moodBadge, moodCol = "!", colors.yellow
    elseif fac.hostMode == "run" then
        speech = string.format(FN.tr("Crafting %s... watching closely!", "正在帮你搓【%s】，产线一切平稳～"), FN.recLabel(fac.mainTask))
        actId, actLbl, actBg, actFg = "open_factory_live", FN.tr("Live", "看监控"), colors.cyan, colors.black
        moodBadge, moodCol = "⚙", colors.cyan
    elseif vPct >= 80 then
        speech = string.format(FN.tr("Vault is %d%% full! Defrag it?", "主仓已经塞到 %d%% 啦，要不要我一键帮你理仓？"), vPct)
        actId, actLbl, actBg, actFg = "gem_defrag", FN.tr("Tidy", "一键理仓"), colors.lime, colors.black
    elseif #fac.cart > 0 then
        speech = string.format(FN.tr("%d orders waiting in cart!", "购物车里还有 %d 笔单子等着呢，直接开工吗？"), #fac.cart)
        actId, actLbl, actBg, actFg = "open_cart", FN.tr("Go Cart", "去开工"), colors.purple, colors.white
    elseif isPlay then
        speech = string.format(FN.tr("Vibing to %s~", "正在听《%s》，这首配工坊氛围超绝～"), mus.nowTitle or "Music")
        actId, actLbl, actBg, actFg = "gem_next_song", FN.tr("Next♪", "换首歌"), colors.cyan, colors.black
        moodBadge, moodCol = "\14", colors.yellow
    elseif ms and mOnline > 0 and (ms.totalLoot or 0) > 0 then
        local mvp = ms.mvpLabel and ("，卷王 " .. tostring(ms.mvpLabel)) or ""
        speech = string.format(FN.tr("Fleet %d/%d active! %d loot%s~", "矿队 %d/%d 开采中，已入库 %d 件%s～"),
            mOnline, mTotal, ms.totalLoot or 0, mvp)
        moodBadge, moodCol = "⛏", colors.lime
    elseif mcHour >= 6 and mcHour < 9.5 then
        speech = FN.tr("Good morning! Fresh Monet Daily is ready~", "早安～新的一天开始啦，工坊与矿队都在等你指挥！")
        moodBadge, moodCol = "☀", colors.yellow
    elseif mcHour >= 22 or mcHour < 4 then
        speech = FN.tr("Late night shift! Don't forget to rest~", "夜深啦，产线和矿龟会值班的，注意休息哦～")
        moodBadge, moodCol = "☾", colors.cyan
    else
        local list = CONFIG.ENABLE_CN_UI and CTX.GEM_QUIPS_CN or CTX.GEM_QUIPS_EN
        speech = list[(math.floor((osState.spin or 0) / 8) % #list) + 1]
    end
    return speech, actId, actLbl, actBg, actFg, moodBadge, moodCol
end

-- [3. 96x42 / 56x28 自适应掌上平板 Bento 控制中心主界面]
local function renderWideHome(win, w, h)
    local fac, mus, gem = osState.fac, osState.mus, osState.gem
    local mn = osState.miner
    local ms = mn and mn.summary
    local isPlay = (mus.playing and not mus.paused)

    -- 垂直空间精确分配（同时完美适配 56x28 与 96x42，绝不与底部 Dock 重叠）
    local r1Y, r1H, r2Y, r2H, stripY, toastY
    if h >= 30 then
        local usable = h - 10 -- 减去顶栏(1)+空隙(3)+快捷条(3)+Dock(3)
        r1Y = 3
        r1H = math.max(10, math.floor((usable - 1) * 0.48))
        r2Y = r1Y + r1H + 1
        r2H = math.max(11, usable - r1H - 1)
        stripY = h - 6
        toastY = h - 3
    else
        r1Y, r1H = 3, 8
        r2Y, r2H = 12, 8
        stripY = 21
        toastY = (h >= 27) and 24 or (h - 3)
    end

    -- ========== 第一排 Bento 卡片 (r1Y .. r1Y+r1H-1) ==========
    local leftW = math.floor((w - 3) * 0.49)
    local rightX = 2 + leftW + 1
    local rightW = w - rightX

    -- [Bento 1: 时光与工坊脉搏 Hero Card]
    GFX.drawCard(win, 2, r1Y, leftW, r1H, colors.gray, colors.black)
    local clk = FN.getWorldTimeStr()
    GFX.bigClock(win, 4, r1Y + 1, clk, colors.yellow, colors.cyan, colors.gray)

    local dayNum = os.day and os.day() or 1
    local mcH = os.time and os.time() or 12
    local shiftTxt = (mcH >= 6 and mcH < 12) and FN.tr("Morning", "晨间工坊")
        or ((mcH >= 12 and mcH < 18) and FN.tr("Afternoon", "午后巡航")
        or ((mcH >= 18 and mcH < 22) and FN.tr("Evening", "暮色产线") or FN.tr("Night", "星夜值守")))
    local infoX = 15
    if infoX + 6 <= 2 + leftW - 2 then
        GFX.drawText(win, infoX, r1Y + 1, string.format("%s %d %s", FN.tr("Day", "第"), dayNum, CONFIG.ENABLE_CN_UI and "天" or ""), colors.white, colors.gray, leftW - 15)
        GFX.drawText(win, infoX, r1Y + 2, shiftTxt, colors.lime, colors.gray, leftW - 15)
        GFX.pill(win, "sync_all", 2 + leftW - 8, r1Y + 3, 7, FN.tr("Sync", "↻同步"), colors.lightGray, colors.cyan, colors.gray)
    end

    -- 工厂运行脉搏
    local facY = r1Y + 4
    local facTxt, facCol, facRatio
    if not fac.synced then
        facTxt, facCol, facRatio = FN.tr("Linking Factory 6699...", "连接加工中心 6699..."), colors.orange, 0
    elseif fac.hostMode == "run" then
        facRatio = (fac.runGoal > 0) and math.min(1, fac.runCount / fac.runGoal) or ((osState.animTick % 20) / 20)
        local pStr = (fac.runGoal > 0) and string.format("%d%%", math.floor(facRatio * 100)) or "INF"
        facTxt = "⚙ " .. FN.recLabel(fac.mainTask) .. "  " .. pStr
        facCol = colors.cyan
    else
        facTxt = string.format("✓ %s · %d%s · %s %d", FN.tr("Factory Ready", "工坊待机"), #fac.recipes, FN.tr("rec", "配方"), FN.tr("Cart", "队列"), #fac.cart)
        facCol, facRatio = colors.lime, 0
    end
    GFX.drawText(win, 4, facY, facTxt, facCol, colors.gray, leftW - 4)
    table.insert(osState.buttons, { id = (fac.hostMode == "run") and "open_factory_live" or "open_factory", x1 = 3, y1 = facY, x2 = 2 + leftW - 2, y2 = facY })

    -- 双微雕仪表：左侧 SU 应力 | 右侧主仓容量
    local mY = (r1H >= 12) and (r1Y + 6) or (r1Y + 5)
    local halfM = math.floor((leftW - 5) / 2)
    local kin = fac.kinetic or {}
    local suPct = math.min(100, kin.maxPct or 0)
    local suCol = (kin.over or suPct >= 85) and colors.red or ((suPct >= 70) and colors.orange or colors.lime)
    local rpmTxt = (kin.mainRaw or kin.mainRpm) and (tostring(kin.mainRaw or kin.mainRpm) .. "RPM") or ""
    GFX.drawText(win, 4, mY, string.format("SU:%d%% %s", suPct, rpmTxt), suCol, colors.gray, halfM)
    GFX.subBar(win, 4, mY + 1, halfM, suPct / 100, suCol, colors.black, colors.gray, false)
    table.insert(osState.buttons, { id = "open_kinetic", x1 = 4, y1 = mY, x2 = 4 + halfM - 1, y2 = mY + 1 })

    local vPct = (fac.vaultTotal > 0) and math.min(100, math.floor((fac.vaultUsed / fac.vaultTotal) * 100 + 0.5)) or 0
    local vCol = (vPct >= 85) and colors.red or ((vPct >= 65) and colors.orange or colors.cyan)
    local mx2 = 4 + halfM + 2
    local mw2 = (2 + leftW - 2) - mx2
    GFX.drawText(win, mx2, mY, string.format("%s:%d%%", FN.tr("Vault", "主仓"), vPct), vCol, colors.gray, mw2)
    GFX.subBar(win, mx2, mY + 1, mw2, vPct / 100, vCol, colors.black, colors.gray, false)
    table.insert(osState.buttons, { id = "open_vault", x1 = mx2, y1 = mY, x2 = mx2 + mw2 - 1, y2 = mY + 1 })

    -- 高分屏扩展区（r1H >= 12）：最近生产历史 / 缺矿速览
    if r1H >= 12 then
        local exY = mY + 3
        local maxEx = (r1Y + r1H - 1) - exY
        local lowList = fac.lowStock or {}
        if #lowList > 0 then
            GFX.drawText(win, 4, exY, "! " .. FN.tr("Low Stock Alerts:", "低库存矿产提醒:"), colors.orange, colors.gray, leftW - 4)
            for i = 1, math.min(#lowList, math.max(1, maxEx - 1)) do
                local it = lowList[i]
                local sR = string.format("%d/%d", it.have or 0, it.min or 0)
                GFX.drawText(win, 5, exY + i, "· " .. (it.name or it.id), colors.white, colors.gray, leftW - #sR - 8)
                GFX.drawText(win, 2 + leftW - #sR - 2, exY + i, sR, colors.yellow, colors.gray)
            end
        elseif #(fac.history or {}) > 0 then
            GFX.drawText(win, 4, exY, "· " .. FN.tr("Recent Production:", "最近产线完工记录:"), colors.brown, colors.gray, leftW - 4)
            for i = 1, math.min(#fac.history, math.max(1, maxEx - 1)) do
                local it = fac.history[i]
                local rS = "x" .. tostring(it.qty or 0)
                GFX.drawText(win, 5, exY + i, it.name or "-", colors.white, colors.gray, leftW - #rS - 8)
                GFX.drawText(win, 2 + leftW - #rS - 2, exY + i, rS, (it.result == "ok") and colors.lime or colors.orange, colors.gray)
            end
        else
            GFX.drawText(win, 4, exY, "✦ " .. FN.tr("All production lines nominal.", "全部产线待机中 · 随时响应远程下单"), colors.brown, colors.gray, leftW - 4)
        end
    end

    -- [Bento 2: Pixel Hi-Fi 随身黑胶频谱卡]
    GFX.drawCard(win, rightX, r1Y, rightW, r1H, colors.gray, colors.black)
    GFX.vinylDisc(win, rightX + 2, r1Y + 1, mus.vinylAngle or 0, isPlay, isPlay and colors.lime or colors.purple, colors.gray)
    table.insert(osState.buttons, { id = "open_music", x1 = rightX + 2, y1 = r1Y + 1, x2 = rightX + 8, y2 = r1Y + 5 })

    local mrX = rightX + 10
    local mrW = rightW - 11
    local modeLbl = CONFIG.ENABLE_CN_UI and (CTX.PLAY_MODES_CN[mus.modeIdx] or "列表") or (CTX.PLAY_MODES[mus.modeIdx] or "ALL")
    GFX.drawText(win, mrX, r1Y + 1, isPlay and "\14 NOW PLAYING" or "\14 PIXEL HI-FI", isPlay and colors.lime or colors.brown, colors.gray, mrW - 6)
    GFX.drawText(win, rightX + rightW - FN.utf8Width(modeLbl) - 2, r1Y + 1, modeLbl, colors.cyan, colors.gray)

    local songTxt = mus.playing and (mus.nowTitle ~= "-" and mus.nowTitle or "Playing")
        or (mus.synced and FN.tr("Tap play to listen", "点击下方播放点歌") or FN.tr("Linking 6688...", "连接点唱机 6688..."))
    GFX.drawText(win, mrX, r1Y + 2, songTxt, mus.playing and colors.yellow or colors.white, colors.gray, mrW)
    table.insert(osState.buttons, { id = "open_music", x1 = mrX, y1 = r1Y + 1, x2 = rightX + rightW - 2, y2 = r1Y + 2 })

    -- 实时亚像素频谱（96x42 展开至 16 频段 × 6 行 = 18 阶垂直亚像素！）
    local specY = (r1H >= 12) and (r1Y + 6) or (r1Y + 3)
    local specX = (r1H >= 12) and (rightX + 3) or mrX
    local specMaxW = (r1H >= 12) and (rightW - 6) or mrW
    local specH = (r1H >= 12) and math.min(6, r1H - 9) or 2
    local barGap = (specMaxW >= 31) and 1 or 0
    local numB = math.min(16, math.max(8, math.floor((specMaxW + barGap) / (1 + barGap))))
    local barW = (specMaxW >= numB * 2 + (numB - 1)) and 2 or 1
    local actualSW = numB * (barW + barGap) - barGap
    GFX.spectrum(win, specX + math.floor(math.max(0, specMaxW - actualSW) / 2), specY,
        numB, barW, barGap, specH, mus.spec, mus.peaks, colors.cyan, colors.lime, colors.pink, colors.gray)

    -- 进度微条 + 时间
    local progY = r1Y + r1H - 3
    local tot = mus.totalBytes or 0
    local mRatio = (tot > 0) and math.min(1, math.max(0, (mus.posBytes or 0) / tot)) or 0
    if r1H >= 12 then
        local cSec = (mus.posBytes or 0) / 6000
        local lT = FN.formatMusTime(cSec)
        local rT = (tot > 0) and FN.formatMusTime(tot / 6000) or "--:--"
        GFX.drawText(win, rightX + 2, progY, lT, colors.cyan, colors.gray)
        GFX.subBar(win, rightX + 8, progY, rightW - 16, mRatio, colors.lime, colors.black, colors.gray, mus.playing and tot > 0)
        GFX.drawText(win, rightX + rightW - 7, progY, rT, colors.brown, colors.gray)
    else
        GFX.subBar(win, mrX, progY, mrW, mRatio, colors.lime, colors.black, colors.gray, mus.playing and tot > 0)
    end

    -- 嵌入式桌面播控胶囊
    local ctrlY = r1Y + r1H - 2
    local cX = (rightW >= 34) and (rightX + math.floor((rightW - 28) / 2)) or (rightX + 2)
    GFX.pill(win, "m_prev",     cX,      ctrlY, 5, "|<", colors.lightGray, colors.white, colors.gray)
    GFX.pill(win, "m_toggle",   cX + 6,  ctrlY, 8, isPlay and "||" or "▶", isPlay and colors.orange or colors.lime, colors.black, colors.gray)
    GFX.pill(win, "m_next",     cX + 15, ctrlY, 5, ">|", colors.lightGray, colors.white, colors.gray)
    GFX.pill(win, "m_stop",     cX + 21, ctrlY, 4, "■",  colors.lightGray, colors.pink,  colors.gray)
    if cX + 29 <= rightX + rightW - 1 then
        GFX.pill(win, "open_music", cX + 26, ctrlY, 4, "♪", colors.blue, colors.cyan, colors.gray)
    end

    -- ========== 第二排 Bento 卡片 (r2Y .. r2Y+r2H-1) ==========
    local gCardW = math.floor((w - 3) * 0.58)
    local mCardX = 2 + gCardW + 1
    local mCardW = w - mCardX

    -- [Bento 3: Gemini 双子智能管家 & 48x42 高清猫娘近景特写卡]
    GFX.drawCard(win, 2, r2Y, gCardW, r2H, colors.gray, colors.black)
    local speech, actId, actLbl, actBg, actFg, moodBadge, moodCol = FN.getGeminiBriefing()
    local now = os.clock()
    local poseIdx = FN.getActiveGemPose()
    local useMiniSprite = (r2H >= 15 and gCardW >= 46 and CTX.GEM_MINI and CTX.GEM_MINI[poseIdx])

    local gx, gw
    if useMiniSprite then
        -- 96x42 高分桌面：24x14 (48x42 亚像素) 暖肤色高清猫娘特写！
        local sy = r2Y + math.max(1, r2H - 15)
        GFX.drawSprite(win, 3, sy, CTX.GEM_MINI[poseIdx], 24, 14)
        table.insert(osState.buttons, { id = "gem_poke", x1 = 3, y1 = sy, x2 = 26, y2 = sy + 13 })
        gx = 29
        gw = (2 + gCardW - 2) - gx
        local lvStr = string.format("Lv.%d %s", gem.lv or 1, moodBadge)
        GFX.drawText(win, gx, r2Y + 1, "✦ Gemini 管家", colors.pink, colors.gray, math.max(4, gw - FN.utf8Width(lvStr) - 1))
        GFX.drawText(win, 2 + gCardW - FN.utf8Width(lvStr) - 2, r2Y + 1, lvStr, colors.yellow, colors.gray)
    else
        GFX.holoGemAvatar(win, 3, r2Y + 1, osState.animTick or 0, (now < (gem.pokeUntil or 0)) and colors.yellow or moodCol, colors.gray)
        table.insert(osState.buttons, { id = "gem_poke", x1 = 3, y1 = r2Y + 1, x2 = 10, y2 = r2Y + 5 })
        GFX.drawText(win, 4, r2Y + 6, string.format("Lv.%-2d %s", gem.lv or 1, moodBadge), colors.yellow, colors.gray, 8)
        gx = 12
        gw = gCardW - 11
        GFX.drawText(win, gx, r2Y + 1, FN.tr("✦ Gemini Companion", "✦ Gemini 智能管家"), colors.pink, colors.gray, gw)
    end

    local maxSpLines = useMiniSprite and math.max(4, r2H - 8) or 3
    local sLines = FN.wrapTextLines(speech, gw, maxSpLines)
    for i, ln in ipairs(sLines) do
        GFX.drawText(win, gx, r2Y + 2 + i, ln, colors.white, colors.gray, gw)
    end
    if useMiniSprite then
        local xpMod = (gem.xp or 0) % 5
        GFX.subBar(win, gx, r2Y + r2H - 4, gw, xpMod / 5, colors.pink, colors.black, colors.gray, false)
    end

    -- 桌面互动胶囊（全宽对齐零截断）
    local gBtnY = r2Y + r2H - 2
    if useMiniSprite then
        GFX.pill(win, "gem_poke",    gx,      gBtnY, 6, "摸头", colors.purple, colors.white, colors.gray)
        GFX.pill(win, "gem_heart",   gx + 7,  gBtnY, 6, "比心", colors.pink,   colors.black, colors.gray)
        GFX.pill(win, "gem_fortune", gx + 14, gBtnY, 5, "抽签", colors.yellow, colors.black, colors.gray)
        local aW = math.max(5, (2 + gCardW - 2) - (gx + 20))
        GFX.pill(win, actId,         gx + 20, gBtnY, aW, actLbl, actBg, actFg, colors.gray)
    else
        GFX.pill(win, "gem_poke",    gx,      gBtnY, 5, "✦戳", colors.purple, colors.white, colors.gray)
        GFX.pill(win, "gem_fortune", gx + 6,  gBtnY, 6, "抽签", colors.yellow, colors.black, colors.gray)
        local aW = math.max(6, (2 + gCardW - 2) - (gx + 13))
        GFX.pill(win, actId,         gx + 13, gBtnY, aW, actLbl, actBg, actFg, colors.gray)
    end

    -- [Bento 4: 四维态势矩阵（全仓 / 流体 / 矿队 / 飞控）]
    GFX.drawCard(win, mCardX, r2Y, mCardW, r2H, colors.gray, colors.black, nil, FN.tr("Telemetry", "全域态势矩阵"), colors.cyan)
    local tx = mCardX + 2
    local tw = mCardW - 4
    local stepY = (r2H >= 14) and 3 or 1
    local y0 = r2Y + 2

    -- 1. 仓库
    GFX.drawText(win, tx, y0, "▤ " .. FN.tr("Vault", "主仓"), colors.yellow, colors.gray)
    local vStat = string.format("%d%s %d%%", #fac.vaultItems, FN.tr("i", "种"), vPct)
    GFX.drawText(win, mCardX + mCardW - FN.utf8Width(vStat) - 2, y0, vStat, vCol, colors.gray)
    if stepY >= 3 then GFX.subBar(win, tx, y0 + 1, tw, vPct / 100, vCol, colors.black, colors.gray, false) end
    table.insert(osState.buttons, { id = "open_vault", x1 = tx, y1 = y0, x2 = mCardX + mCardW - 2, y2 = y0 + math.min(1, stepY - 1) })

    -- 2. 流体
    local y1 = y0 + stepY
    GFX.drawText(win, tx, y1, "◈ " .. FN.tr("Tanks", "罐区"), colors.cyan, colors.gray)
    local fStat = string.format("%d%s", #fac.fluidList, FN.tr(" tnk", " 液罐"))
    GFX.drawText(win, mCardX + mCardW - FN.utf8Width(fStat) - 2, y1, fStat, colors.lime, colors.gray)
    if stepY >= 3 then
        local f0 = fac.fluidList[1]
        GFX.subBar(win, tx, y1 + 1, tw, f0 and ((f0.pct or 0) / 100) or 0, f0 and FN.getFluidCol(f0.id) or colors.cyan, colors.black, colors.gray, false)
    end
    table.insert(osState.buttons, { id = "open_fluids", x1 = tx, y1 = y1, x2 = mCardX + mCardW - 2, y2 = y1 + math.min(1, stepY - 1) })

    -- 3. 矿队
    local y2 = y1 + stepY
    local mHasAlert = (ms and (ms.alerts or 0) > 0)
    local mRowBg = mHasAlert and colors.red or colors.gray
    if mHasAlert then GFX.fillRect(win, mCardX + 1, y2, mCardW - 2, 1, colors.red) end
    GFX.drawText(win, tx, y2, "⛏ " .. FN.tr("Miner", "矿队"), mHasAlert and colors.white or colors.orange, mRowBg)
    local mStat = ms and (mHasAlert and ("!告警:" .. tostring(ms.alerts)) or string.format("%d/%d 矿%d", ms.online or 0, ms.total or 0, ms.sumOres or 0))
        or FN.tr("Standby", "监听待命")
    GFX.drawText(win, mCardX + mCardW - FN.utf8Width(mStat) - 2, y2, mStat, mHasAlert and colors.yellow or colors.lime, mRowBg)
    table.insert(osState.buttons, { id = "open_miner", x1 = tx, y1 = y2, x2 = mCardX + mCardW - 2, y2 = y2 })

    -- 4. PX4 飞控
    local y3 = y2 + stepY
    local drOn = FN.isDroneOnline()
    GFX.drawText(win, tx, y3, "✈ " .. FN.tr("Drone", "飞控"), drOn and colors.lime or colors.brown, colors.gray)
    local dStat = drOn and string.format("Y%.0f %s", osState.drone.y or 0, osState.drone.mode or "GOTO") or "6677监听"
    GFX.drawText(win, mCardX + mCardW - FN.utf8Width(dStat) - 2, y3, dStat, drOn and colors.cyan or colors.lightGray, colors.gray)
    table.insert(osState.buttons, { id = "open_drone", x1 = tx, y1 = y3, x2 = mCardX + mCardW - 2, y2 = y3 })

    -- 底部状态摘要
    local sumY = r2Y + r2H - 2
    if sumY > y3 then
        local lowList = fac.lowStock or {}
        if #lowList > 0 then
            local f = lowList[1]
            GFX.drawText(win, tx, sumY, string.format("!缺:%s %d", f.name or f.id, f.have or 0), colors.orange, colors.gray, tw)
        else
            GFX.drawText(win, tx, sumY, FN.tr("All links nominal", "✓ 全域无线链路正常"), colors.lime, colors.gray, tw)
        end
    end

    -- ========== 第三排：全景快捷指令条 (stripY .. stripY+2) ==========
    if h >= 27 then
        GFX.drawCard(win, 2, stripY, w - 2, 3, colors.gray, colors.black)
        local qW = math.floor((w - 8) / 4)
        local qx = 3
        GFX.pill(win, "open_factory", qx,            stripY + 1, qW, FN.tr("* Craft",  "★ 常用速产"), colors.blue,      colors.yellow, colors.gray)
        GFX.pill(win, "open_vault",   qx + qW + 1,   stripY + 1, qW, FN.tr("> Express","▸ 蛙港速递"), colors.lightGray, colors.cyan,   colors.gray)
        GFX.pill(win, "v_defrag",     qx + (qW+1)*2, stripY + 1, qW, FN.tr("Tidy",     "↻ 一键理仓"), colors.lightGray, colors.lime,   colors.gray)
        local izOn = (kin.idleZero == true)
        GFX.pill(win, "pad_toggle_idle0", qx + (qW+1)*3, stripY + 1, w - 2 - (qx + (qW+1)*3),
            izOn and FN.tr("Idle0:ON", "待机0:开") or FN.tr("Idle0:OF", "待机0:关"),
            izOn and colors.lime or colors.lightGray, izOn and colors.black or colors.white, colors.gray)
    end

    if osState.toast ~= "" and os.clock() < osState.toastUntil then
        GFX.drawText(win, 3, toastY, "✦ " .. osState.toast, colors.lime, colors.black, w - 4)
    end
end

-- [4. 26x20 窄屏模式精装回退（重进存档前依然优雅可用）]
local function renderCompactHome(win, w, h)
    local fac, mus = osState.fac, osState.mus
    local isPlay = (mus.playing and not mus.paused)

    -- 顶部圆角状态卡 (y = 2..4)
    GFX.drawCard(win, 2, 2, w - 2, 3, colors.gray, colors.black)
    local fTxt = fac.synced and (fac.hostMode == "run" and ("⚙ " .. FN.recLabel(fac.mainTask)) or ("✓ " .. FN.tr("Ready", "工坊就绪")))
        or FN.tr("Linking...", "连接主机...")
    GFX.drawText(win, 3, 2, fTxt, fac.hostMode == "run" and colors.cyan or colors.lime, colors.gray, w - 11)
    GFX.pill(win, "open_gemini", w - 8, 2, 7, "✦双子", colors.purple, colors.white, colors.gray)
    GFX.drawText(win, 3, 3, FN.tr("Reload save -> 56x28", "重进存档解锁56x28平板"), colors.yellow, colors.gray, w - 4)

    -- 音乐圆角小组件 (y = 6..8)
    GFX.drawCard(win, 2, 6, w - 2, 3, colors.gray, colors.black)
    GFX.drawText(win, 3, 6, "\14 " .. (mus.playing and mus.nowTitle or FN.tr("Pixel Music", "Pixel 音乐")), isPlay and colors.yellow or colors.white, colors.gray, w - 4)
    GFX.spectrum(win, 3, 7, math.min(10, math.floor((w - 4) / 2)), 1, 1, 1, mus.spec, mus.peaks, colors.cyan, colors.lime, colors.pink, colors.gray)
    local bw = math.floor((w - 7) / 4)
    GFX.pill(win, "m_prev",   3,              8, bw,     "|<", colors.lightGray, colors.white, colors.gray)
    GFX.pill(win, "m_toggle", 4 + bw,         8, bw + 2, isPlay and "||" or "▶", isPlay and colors.orange or colors.lime, colors.black, colors.gray)
    GFX.pill(win, "m_next",   7 + bw * 2,     8, bw,     ">|", colors.lightGray, colors.white, colors.gray)
    GFX.pill(win, "m_stop",   w - 4,          8, 3,      "■",  colors.lightGray, colors.pink,  colors.gray)

    -- 2x4 圆角应用网格 (y = 10..18)
    local tw = math.floor((w - 3) / 2)
    local c2 = 2 + tw + 1
    local tw2 = w - c2
    GFX.squircleBtn(win, "open_factory",  2,  10, tw,  2, "⚙ " .. FN.tr("Factory", "工厂"), tostring(#fac.recipes) .. "项", colors.blue, colors.lime, colors.white, colors.black)
    GFX.squircleBtn(win, "open_cart",     c2, 10, tw2, 2, "+ " .. FN.tr("Cart", "队列"),    tostring(#fac.cart) .. "单",    #fac.cart > 0 and colors.purple or colors.gray, colors.white, colors.yellow, colors.black)
    GFX.squircleBtn(win, "open_vault",    2,  13, tw,  2, "▤ " .. FN.tr("Vault", "全仓"),   tostring(#fac.vaultItems) .. "种", colors.gray, colors.yellow, colors.cyan, colors.black)
    GFX.squircleBtn(win, "open_fluids",   c2, 13, tw2, 2, "◈ " .. FN.tr("Fluid", "流体"),   tostring(#fac.fluidList) .. "罐",  colors.gray, colors.cyan, colors.lime, colors.black)
    GFX.pill(win, "open_music",    2,  16, tw,  "\14 " .. FN.tr("Music", "音乐"), colors.gray, colors.lime, colors.black)
    GFX.pill(win, "open_miner",    c2, 16, tw2, "⛏ " .. FN.tr("Miner", "矿队"), colors.gray, colors.orange, colors.black)
    GFX.pill(win, "open_settings", 2,  18, tw,  "◐ " .. FN.tr("Setup", "设置"), colors.lightGray, colors.yellow, colors.black)
    GFX.pill(win, FN.isDroneOnline() and "open_drone" or "sync_all", c2, 18, tw2,
        FN.isDroneOnline() and "✈ 飞控" or "↻ 同步", colors.lightGray, colors.cyan, colors.black)

    if osState.toast ~= "" and os.clock() < osState.toastUntil then
        GFX.drawText(win, 2, h - 1, "✦ " .. osState.toast, colors.lime, colors.black, w - 2)
    end
end

function FN.renderHome(win, w, h)
    if w >= 44 and h >= 24 then
        renderWideHome(win, w, h)
    else
        renderCompactHome(win, w, h)
    end
end
