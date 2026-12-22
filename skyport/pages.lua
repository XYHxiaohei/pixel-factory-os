-- ============================================================
-- 莫奈云港 · 车间 7：副玩法与统计页面渲染
-- 行情K线、量化、空港、基建、账本、屏保与副屏
-- ============================================================
return function(_ENV)

-- ============================================================
-- [10. 页面 1：交易 (多周期 2s/6s/15s + 自动支撑阻力 + 杠杆挂单)]
-- ============================================================
chartCanvas, subCanvas = nil, nil

-- 【彭博 × Prism 非对称四浮岛交易终端 (K线 + 常驻实时五档盘口同屏!)】
local function renderPageTradeWide(y, h)
    local m, c = S.market[S.selected], COMMODITIES[S.selected]
    local tf = TF_OPTIONS[S.tfIdx] or TF_OPTIONS[1]
    local allC = getAggregatedCandles(m, tf.mult)
    local ind = computeIndicatorsFromList(allC)
    local liq = getLiqPrice(m)
    local selPct = (m.price - m.openP) / math.max(0.01, m.openP) * 100
    local selUp = (selPct >= 0)

    -- ========== [排 1: 4 行高] 左巨字主报价卡 + 右 5 品种 Bento 观察墙 ==========
    local heroW = math.min(25, math.floor(W * 0.30))
    drawCard(2, y, heroW, 4, colors.gray, colors.black)
    local premSel = getUrgentPremium(S.selected)
    drawText(4, y, "✦ " .. c.name .. " " .. c.id, colors.yellow, colors.gray, heroW - 10)
    drawText(2 + heroW - 8, y, premSel > 0 and ("+" .. math.floor(premSel * 100) .. "%") or fmtPct(selPct),
        premSel > 0 and colors.yellow or (selUp and colors.lime or colors.red), colors.gray, 6, "right")
    drawBigNum(4, y + 1, fmtPrice(m.price), selUp and colors.lime or colors.red, colors.yellow, colors.gray, heroW - 4)

    local listX = 2 + heroW + 1
    local listW = W - listX
    local tabW = math.floor((listW + 1) / #COMMODITIES)
    for i, cm in ipairs(COMMODITIES) do
        local tx = listX + (i - 1) * tabW
        local tw = (i == #COMMODITIES) and (W - tx) or (tabW - 1)
        local mk = S.market[i]
        local pct = (mk.price - mk.openP) / math.max(0.01, mk.openP) * 100
        local isSel = (S.selected == i); local prem = getUrgentPremium(i)
        local bg = isSel and colors.lightGray or colors.gray
        drawCard(tx, y, tw, 4, bg, colors.black)
        drawText(tx + 1, y, (isSel and "▸" or "") .. cm.name, isSel and colors.yellow or colors.lightBlue, bg, tw - 2)
        drawText(tx + 1, y + 1, fmtPrice(mk.price), colors.white, bg, tw - 2)
        local tagTxt = prem > 0 and ("急+" .. math.floor(prem * 100) .. "%")
            or (mk.pos ~= 0 and ((mk.pos > 0 and "多" or "空") .. math.abs(mk.pos)) or fmtPct(pct))
        local tagCol = prem > 0 and colors.yellow or (mk.pos ~= 0 and (mk.pos > 0 and colors.lime or colors.red) or (pct >= 0 and colors.lime or colors.red))
        drawText(tx + 1, y + 2, tagTxt, tagCol, bg, tw - 2)
        drawSubBar(tx + 1, y + 3, math.max(2, tw - 2), clamp(math.abs(pct) / 10, 0.12, 1), pct >= 0 and colors.lime or colors.red, colors.black, bg)
        addHit("sel_comm", tx, y, tw, 4, i)
    end

    -- ========== [排 2: 非对称分屏] 中左 K 线与副图浮岛 + 中右常驻盘口深度浮岛 ==========
    local midY = y + 5
    local execH = 4
    local midH = math.max(11, h - 5 - execH - 1)
    local leftW = math.floor((W - 3) * 0.65)
    local obX = 2 + leftW + 1
    local obW = W - obX

    -- [中左浮岛: K 线主图 + 多维副图]
    drawCard(2, midY, leftW, midH, colors.gray, colors.black)
    local lev = LEV_OPTIONS[S.levIdx]
    local hasAlert = (m.alertHi ~= nil or m.alertLo ~= nil)
    if m.haltLeft and m.haltLeft > 0 then
        drawText(4, midY, string.format("⚡熔断 %ds", math.ceil(m.haltLeft)), colors.red, colors.gray, leftW - 34)
    elseif m.pos ~= 0 then
        local pnl = getUnrealizedPnL(m)
        drawText(4, midY, string.format("%s%d 盈%s", m.pos > 0 and "多" or "空", math.abs(m.pos), fmtMoney(pnl)),
            pnl >= 0 and colors.lime or colors.red, colors.gray, leftW - 34)
    else
        drawText(4, midY, string.format("空仓 %d/%d R:%d", getTotalHold(), getMaxCargo(), math.floor(ind.curRsi)),
            colors.lightBlue, colors.gray, leftW - 34)
    end
    local bx = 2 + leftW - 31
    drawKeycap("cyc_tf",    bx,      midY, 4, tf.label, colors.black, colors.cyan)
    drawKeycap("cyc_lev",   bx + 5,  midY, 3, lev .. "x", lev > 1 and colors.black or colors.white, lev > 1 and colors.orange or colors.lightGray)
    drawKeycap("tog_alert", bx + 9,  midY, 3, "哨", hasAlert and colors.black or colors.brown, hasAlert and colors.yellow or colors.lightGray)
    drawKeycap("tog_ma",    bx + 13, midY, 3, "MA", S.showMA and colors.black or colors.brown, S.showMA and colors.cyan or colors.lightGray)
    drawKeycap("tog_boll",  bx + 17, midY, 3, "BL", S.showBoll and colors.white or colors.brown, S.showBoll and colors.purple or colors.lightGray)
    drawKeycap("tog_sr",    bx + 21, midY, 3, "SR", S.showSR and colors.black or colors.brown, S.showSR and colors.yellow or colors.lightGray)
    drawKeycap("tog_sub",   bx + 25, midY, 5, SUB_MODE_LABELS[S.subMode] or "RSI", colors.black, colors.orange)

    local subH = (midH >= 15) and 4 or 3
    local chartY = midY + 1
    local chartH = math.max(5, midH - 2 - subH - 1)
    local subY = chartY + chartH + 1
    local axisW = 7
    local plotX = 3
    local plotW = math.max(14, leftW - axisW - 3)
    local axisX = 2 + leftW - axisW - 1

    local totalN = #allC
    local maxCandles = math.floor(plotW / 2)
    local startIdx = math.max(1, totalN - maxCandles + 1)
    local visCount = totalN - startIdx + 1
    local minP, maxP, supP, resP = 1e12, -1e12, 1e12, -1e12
    for i = startIdx, totalN do
        local cd = allC[i]
        if cd.l < minP then minP = cd.l end
        if cd.h > maxP then maxP = cd.h end
        if i <= math.max(startIdx, totalN - 2) then
            if cd.l < supP then supP = cd.l end
            if cd.h > resP then resP = cd.h end
        end
        if S.showBoll and ind.bbLo[i] then
            if ind.bbLo[i] < minP then minP = ind.bbLo[i] end
            if ind.bbUp[i] > maxP then maxP = ind.bbUp[i] end
        end
    end
    if m.pos ~= 0 and m.avgCost > 0 then
        if m.avgCost < minP then minP = m.avgCost end
        if m.avgCost > maxP then maxP = m.avgCost end
    end
    if liq then if liq < minP then minP = liq end; if liq > maxP then maxP = liq end end
    local pad = math.max((maxP - minP) * 0.12, c.base * 0.03)
    minP = math.max(0.1, minP - pad); maxP = maxP + pad
    local span = math.max(0.01, maxP - minP)

    if not chartCanvas or chartCanvas.cw ~= plotW or chartCanvas.ch ~= chartH then
        chartCanvas = SubCanvas.new(plotW, chartH, colors.black)
    end
    local cv = chartCanvas; cv:clear(colors.black)
    local function priceToPy(p) return clamp(math.floor(((maxP - p) / span) * (cv.ph - 1) + 1.5), 1, cv.ph) end

    for row = 0, chartH - 1, 3 do
        local gy = row * 3 + 2
        for gx = 1, cv.pw, 4 do cv:set(gx, gy, colors.gray) end
    end
    if S.showSR and resP > supP then
        local ry, sy = priceToPy(resP), priceToPy(supP)
        for gx = 1, cv.pw, 3 do cv:set(gx, ry, colors.brown); cv:set(gx, sy, colors.brown) end
    end
    if m.pos ~= 0 and m.avgCost > 0 then
        local cy = priceToPy(m.avgCost); for gx = 1, cv.pw, 3 do cv:set(gx, cy, colors.orange) end
    end
    if liq then
        local ly = priceToPy(liq); for gx = 1, cv.pw, 2 do cv:set(gx, ly, colors.red) end
    end
    for k = 0, visCount - 1 do
        local cd = allC[startIdx + k]; local pxBase = k * 4 + 1
        local col = (cd.c >= cd.o) and colors.lime or colors.red
        local yHi, yLo = priceToPy(cd.h), priceToPy(cd.l)
        local yTop, yBot = priceToPy(math.max(cd.o, cd.c)), priceToPy(math.min(cd.o, cd.c))
        cv:rect(pxBase + 1, yHi, 1, math.max(1, yLo - yHi + 1), col)
        cv:rect(pxBase, yTop, 3, math.max(1, yBot - yTop + 1), col)
    end
    local function drawSeries(arr, col)
        local px0, py0 = nil, nil
        for k = 0, visCount - 1 do
            local v = arr[startIdx + k]
            if v then
                local sx, sy = k * 4 + 2, priceToPy(v)
                if px0 then cv:line(px0, py0, sx, sy, col) else cv:set(sx, sy, col) end
                px0, py0 = sx, sy
            end
        end
    end
    if S.showBoll then drawSeries(ind.bbUp, colors.purple); drawSeries(ind.bbLo, colors.purple) end
    if S.showMA then drawSeries(ind.ma15, colors.magenta); drawSeries(ind.ma5, colors.cyan) end
    local curPy = priceToPy(m.price)
    local liveCol = (m.cur.c >= m.cur.o) and colors.lime or colors.red
    for gx = 1, cv.pw, 4 do cv:set(gx, curPy, colors.lightGray) end
    if visCount > 0 then
        cv:set((visCount - 1) * 4 + 2, curPy, (math.floor(S.simTime * 4) % 2 == 0) and colors.white or liveCol)
    end
    cv:render(plotX, chartY)

    for r = chartY, chartY + chartH - 1 do
        if (r - chartY) % 3 == 0 or r == chartY + chartH - 1 then
            local pVal = maxP - ((r - chartY) / math.max(1, chartH - 1)) * span
            drawText(axisX, r, fmtPrice(pVal), colors.lightBlue, colors.gray, axisW, "right")
        end
    end
    local curRow = clamp(chartY + math.floor(((maxP - m.price) / span) * (chartH - 1) + 0.5), chartY, chartY + chartH - 1)
    drawText(axisX, curRow, fmtPrice(m.price), colors.black, liveCol, axisW, "right")

    drawHLine(3, chartY + chartH, leftW - 2, colors.lightGray, colors.gray, false)

    -- 副图区 (RSI / VOL / OPT / ARB / SKL; 若选 OB 则在副图区也展示 RSI 避免与右侧盘口重复)
    local effSub = (S.subMode == "OB") and "RSI" or S.subMode
    if not subCanvas or subCanvas.cw ~= plotW or subCanvas.ch ~= subH then
        subCanvas = SubCanvas.new(plotW, subH, colors.black)
    end
    local scv = subCanvas; scv:clear(colors.black)
    if effSub == "SKL" then
        local sk = S.skills
        local s1 = sk.freezeLeft > 0 and ("锁" .. math.ceil(sk.freezeLeft) .. "s") or (sk.freezeCd > 0 and ("冷" .. math.ceil(sk.freezeCd)) or "锁价8s")
        local s2 = sk.shieldLeft > 0 and ("盾" .. math.ceil(sk.shieldLeft) .. "s") or (sk.shieldCd > 0 and ("冷" .. math.ceil(sk.shieldCd)) or "护盾15s")
        local s3 = sk.turboLeft  > 0 and ("闪" .. math.ceil(sk.turboLeft)  .. "s") or (sk.turboCd  > 0 and ("冷" .. math.ceil(sk.turboCd))  or "闪电20s")
        local sw3 = math.floor((leftW - 6) / 3)
        drawKeycap("sk_freeze", 3,             subY, sw3 - 1, s1, sk.freezeCd <= 0 and colors.black or colors.brown, sk.freezeCd <= 0 and colors.cyan   or colors.lightGray)
        drawKeycap("sk_shield", 3 + sw3,       subY, sw3 - 1, s2, sk.shieldCd <= 0 and colors.black or colors.brown, sk.shieldCd <= 0 and colors.yellow or colors.lightGray)
        drawKeycap("sk_turbo",  3 + sw3 * 2,   subY, leftW - 4 - sw3 * 2, s3, sk.turboCd <= 0 and colors.black or colors.brown, sk.turboCd <= 0 and colors.lime or colors.lightGray)
        if S.bounty then
            local cp, tp = getBountyProgress()
            drawText(3, subY + 2, string.format("★悬赏(%ds):%s +%s", math.ceil(S.bounty.left), S.bounty.title, fmtMoney(S.bounty.reward)), colors.yellow, colors.gray, leftW - 4)
            drawSubBar(3, subY + 3, leftW - 4, clamp(cp / math.max(1, tp), 0, 1), colors.lime, colors.black, colors.gray)
        else
            drawText(3, subY + 2, string.format("✦ 机构悬赏刷新中(%ds) · 已完成%d次", math.max(1, math.ceil(S.nextBountyTimer or 10)), S.bountyDone or 0), colors.lightBlue, colors.gray, leftW - 4)
        end
    elseif effSub == "ARB" then
        local bPct = (m.basis or 0) * 100
        local canArb = (not S.arb) and (math.abs(m.basis or 0) >= 0.022)
        drawText(3, subY, string.format("基差 %s %s", c.name, fmtPct(bPct)), canArb and colors.cyan or colors.lightBlue, colors.gray, leftW - 16)
        drawKeycap("arb_open", 2 + leftW - 13, subY, 12, S.arb and ("套利" .. math.ceil(S.arb.left) .. "s") or "锁仓套利", canArb and colors.black or colors.brown, canArb and colors.cyan or colors.lightGray)
        if S.ipo then
            local ip = S.ipo
            drawText(3, subY + 2, string.format("★IPO[%s] %s (%ds)", ip.name, ip.phase == "sub" and "申购中" or ("$" .. string.format("%.1f", ip.price)), math.ceil(ip.left)), colors.yellow, colors.gray, leftW - 16)
            drawKeycap(ip.phase == "sub" and "ipo_buy" or "ipo_sell", 2 + leftW - 13, subY + 2, 12, ip.phase == "sub" and "申购打新" or "高位止盈", colors.black, colors.yellow)
        else
            drawText(3, subY + 2, string.format("✦ 下轮新股IPO筹备中 (%ds)", math.max(1, math.ceil(S.nextIpoTimer or 30))), colors.lightBlue, colors.gray, leftW - 4)
        end
    elseif effSub == "OPT" then
        local prem = clamp(math.floor(S.cash * 0.08), 18, 2500)
        local ow3 = math.floor((leftW - 6) / 3)
        drawKeycap("buy_sb",   3,             subY, ow3 - 1, S.snowball and ("雪球" .. math.ceil(S.snowball.left) .. "s") or "雪球+35%", colors.black, colors.cyan)
        drawKeycap("opt_call", 3 + ow3,       subY, ow3 - 1, "看涨" .. fmtMoney(prem), colors.black, colors.yellow)
        drawKeycap("opt_put",  3 + ow3 * 2,   subY, leftW - 4 - ow3 * 2, "看跌" .. fmtMoney(prem), colors.black, colors.pink)
        if S.snowball then
            local sb = S.snowball
            drawText(3, subY + 2, string.format("★雪球[%s] %s (%s %ds)", COMMODITIES[sb.commIdx].name, fmtMoney(sb.cap), sb.knockedIn and "敲入!" or "安全", math.ceil(sb.left)), sb.knockedIn and colors.pink or colors.cyan, colors.gray, leftW - 4)
        elseif #S.options > 0 then
            local op = S.options[1]; local om = S.market[op.commIdx]
            drawText(3, subY + 2, string.format("#1 %s %s 权%s 现%s (%ds)", COMMODITIES[op.commIdx].name, op.kind == "call" and "涨" or "跌", fmtPrice(op.strike), fmtPrice(om.price), math.ceil(op.left)), colors.yellow, colors.gray, leftW - 4)
        else
            drawText(3, subY + 2, "✦ 买雪球稳拿+35%票息 / 末日期权押注±3.2%突破最高10x", colors.lightBlue, colors.gray, leftW - 4)
        end
    elseif effSub == "VOL" then
        local maxV = 1
        for i = startIdx, totalN do if allC[i].v > maxV then maxV = allC[i].v end end
        for k = 0, visCount - 1 do
            local cd = allC[startIdx + k]
            local bh = clamp(math.ceil((cd.v / maxV) * scv.ph), 1, scv.ph)
            scv:rect(k * 4 + 1, scv.ph - bh + 1, 3, bh, (cd.c >= cd.o) and colors.green or colors.red)
        end
        scv:render(plotX, subY)
        drawText(axisX, subY, "VOL", colors.lightBlue, colors.gray, axisW, "right")
    else
        local yBuy = clamp(scv.ph - math.floor((S.bot.rsiBuy / 100) * (scv.ph - 1)), 1, scv.ph)
        local ySel = clamp(scv.ph - math.floor((S.bot.rsiSell / 100) * (scv.ph - 1)), 1, scv.ph)
        for gx = 1, scv.pw, 4 do scv:set(gx, yBuy, colors.gray); scv:set(gx, ySel, colors.gray) end
        local px0, py0 = nil, nil
        for k = 0, visCount - 1 do
            local rv = ind.rsi[startIdx + k] or 50
            local sx = k * 4 + 2; local sy = clamp(scv.ph - math.floor((rv / 100) * (scv.ph - 1)), 1, scv.ph)
            local col = (rv <= S.bot.rsiBuy) and colors.lime or ((rv >= S.bot.rsiSell) and colors.pink or colors.cyan)
            if px0 then scv:line(px0, py0, sx, sy, col) else scv:set(sx, sy, col) end
            px0, py0 = sx, sy
        end
        scv:render(plotX, subY)
        local rNow = math.floor(ind.curRsi)
        drawText(axisX, subY, "RSI" .. rNow, rNow <= S.bot.rsiBuy and colors.lime or (rNow >= S.bot.rsiSell and colors.pink or colors.cyan), colors.gray, axisW, "right")
        drawText(axisX, subY + 1, rNow <= S.bot.rsiBuy and "超卖" or (rNow >= S.bot.rsiSell and "超买" or "中性"), colors.lightBlue, colors.gray, axisW, "right")
    end

    -- [中右浮岛: 常驻实时盘口深度梯 & 做市挂单面板]
    drawCard(obX, midY, obW, midH, colors.gray, colors.black, "✦ 实时盘口", colors.orange)
    drawKeycap("tog_mm", obX + obW - 9, midY, 8, S.mm.enabled and "做市:开" or "做市:关",
        S.mm.enabled and colors.black or colors.lightBlue, S.mm.enabled and colors.lime or colors.lightGray)
    local bk = m.book or { bids = {}, asks = {} }
    local maxQ = 1
    for l = 1, 3 do
        if bk.bids[l] and bk.bids[l].q > maxQ then maxQ = bk.bids[l].q end
        if bk.asks[l] and bk.asks[l].q > maxQ then maxQ = bk.asks[l].q end
    end
    local barW = math.max(4, obW - 14)
    -- 卖盘 3 档 (倒序 卖3 -> 卖1)
    for idx = 1, 3 do
        local l = 4 - idx
        local ry = midY + idx
        local ak = bk.asks[l]
        if ak and ry < midY + midH - 4 then
            drawText(obX + 2, ry, fmtPrice(ak.p), colors.pink, colors.gray, 7)
            drawSubBar(obX + 9, ry, barW, ak.q / maxQ, colors.red, colors.black, colors.gray)
            drawText(obX + obW - 5, ry, tostring(ak.q), colors.red, colors.gray, 4, "right")
        end
    end
    -- 中央现价 & 巨鲸异动带
    local sprY = midY + 4
    local wTag = bk.whale and (bk.whale.side == "bid" and "★巨鲸托单!" or "⚡巨鲸压单!") or ("做市盈" .. fmtMoney(S.mm.profit))
    fillRect(obX + 1, sprY, obW - 2, 1, colors.black)
    drawText(obX + 2, sprY, fmtPrice(m.price), liveCol, colors.black, 8)
    drawText(obX + 10, sprY, wTag, bk.whale and colors.yellow or (S.mm.profit >= 0 and colors.lime or colors.pink), colors.black, obW - 12, "right")
    -- 买盘 3 档 (买1 -> 买3)
    for l = 1, 3 do
        local ry = sprY + l
        local bd = bk.bids[l]
        if bd and ry < midY + midH - 3 then
            drawText(obX + 2, ry, fmtPrice(bd.p), colors.lime, colors.gray, 7)
            drawSubBar(obX + 9, ry, barW, bd.q / maxQ, colors.lime, colors.black, colors.gray)
            drawText(obX + obW - 5, ry, tostring(bd.q), colors.lime, colors.gray, 4, "right")
        end
    end

    -- 盘口底部：快捷挂单 + 自动机器总控
    local hasOrd = false
    for _, o in ipairs(S.orders) do if o.commIdx == S.selected then hasOrd = true; break end end
    local obBtnY = midY + midH - 3
    if obBtnY > sprY + 3 then
        local hw = math.floor((obW - 5) / 2)
        drawKeycap("lim_long",  obX + 2,          obBtnY, hw, "挂低吸多", colors.black, colors.cyan)
        drawKeycap("lim_short", obX + 3 + hw,     obBtnY, obW - 5 - hw, hasOrd and "撤销挂单" or "挂高做空", colors.black, hasOrd and colors.yellow or colors.pink)
        drawKeycap("bot_toggle", obX + 2, obBtnY + 2, obW - 4,
            SKY.isBotUnlocked() and (S.bot.enabled and "● 量化机器运行中" or "○ 启动量化机器人") or "🔒 量化机器未解锁",
            S.bot.enabled and colors.black or colors.lightBlue, S.bot.enabled and colors.lime or colors.lightGray)
    end

    -- ========== [排 3: 4 行高] 底部高对比执行舱 ==========
    local btnY = midY + midH + 1
    drawCard(2, btnY, W - 2, execH, colors.gray, colors.black)
    local bw = math.floor((W - 10) / 4)
    local b1x = 4; local b2x = b1x + bw + 1; local b3x = b2x + bw + 1; local b4x = b3x + bw + 1; local b4w = (W - 2) - b4x
    drawKeycap("long_1",    b1x, btnY + 1, bw,  "做多 1",   colors.lime,  colors.lightGray)
    drawKeycap("long_10",   b2x, btnY + 1, bw,  "做多 10",  colors.lime,  colors.lightGray)
    drawKeycap("long_half", b3x, btnY + 1, bw,  "半仓做多", colors.white, colors.blue)
    drawKeycap("long_all",  b4x, btnY + 1, b4w, "★ 满仓做多", colors.black, colors.lime)

    drawKeycap("short_1",    b1x, btnY + 2, bw,  "做空 1",   colors.pink,  colors.lightGray)
    drawKeycap("short_10",   b2x, btnY + 2, bw,  "做空 10",  colors.pink,  colors.lightGray)
    drawKeycap("short_half", b3x, btnY + 2, bw,  "半仓做空", colors.white, colors.lightGray)
    drawKeycap("close_all",  b4x, btnY + 2, b4w, m.pos ~= 0 and "★ 一键全平" or "★ 满仓做空",
        colors.black, m.pos ~= 0 and colors.orange or colors.red)
end

function renderPageTrade(y, h)
    if W >= 68 and h >= 22 then return renderPageTradeWide(y, h) end
    local tabW = math.floor((W - 2) / #COMMODITIES)
    for i, c in ipairs(COMMODITIES) do
        local tx = 2 + (i - 1) * tabW
        local tw = (i == #COMMODITIES) and (W - tx) or (tabW - 1)
        local m = S.market[i]
        local pct = (m.price - m.openP) / math.max(0.01, m.openP) * 100
        local isSel = (S.selected == i); local prem = getUrgentPremium(i)
        local bg = isSel and colors.lightGray or colors.gray

        drawCard(tx, y, tw, 2, bg, colors.black)
        drawText(tx + 2, y, (isSel and "▸" or "") .. c.name, isSel and colors.yellow or colors.lightBlue, bg, tw - 7)
        if prem > 0 then drawText(tx + tw - 6, y, "+" .. math.floor(prem * 100) .. "%", colors.yellow, bg, 5, "right")
        elseif m.pos ~= 0 then
            drawText(tx + tw - 6, y, (m.pos > 0 and "多" or "空") .. math.abs(m.pos), m.pos > 0 and colors.lime or colors.red, bg, 5, "right")
        end
        drawText(tx + 2, y + 1, fmtPrice(m.price), colors.white, bg, tw - 8)
        drawText(tx + tw - 7, y + 1, fmtPct(pct), pct >= 0 and colors.lime or colors.red, bg, 6, "right")
        addHit("sel_comm", tx, y, tw, 2, i)
    end

    local infoY = y + 3
    local m, c = S.market[S.selected], COMMODITIES[S.selected]
    local tf = TF_OPTIONS[S.tfIdx] or TF_OPTIONS[1]
    local allC = getAggregatedCandles(m, tf.mult)
    local ind = computeIndicatorsFromList(allC)
    local liq = getLiqPrice(m)

    if m.haltLeft and m.haltLeft > 0 then
        drawText(2, infoY, string.format("⚡ %s 触发熔断冷静期 · 剩余 %ds (暂停撮合)", c.name, math.ceil(m.haltLeft)),
            colors.red, colors.black, W - 44)
    elseif m.pos ~= 0 then
        local pnl = getUnrealizedPnL(m)
        local pnlPct = m.margin > 0 and (pnl / m.margin * 100) or 0
        local dirStr = (m.pos > 0 and "多" or "空") .. (m.lev > 1 and (m.lev .. "x") or "")
        local liqStr = liq and (" 强平" .. fmtPrice(liq)) or ""
        drawText(2, infoY, string.format("%s%d 均%s 盈%s(%s)%s", dirStr, math.abs(m.pos), fmtPrice(m.avgCost), fmtMoney(pnl), fmtPct(pnlPct), liqStr),
            pnl >= 0 and colors.lime or colors.red, colors.black, W - 44)
    else
        local prem = getUrgentPremium(S.selected)
        local txt = prem > 0
            and string.format("%s 空仓(%d/%d) 急单+%d%%", c.name, getTotalHold(), getMaxCargo(), math.floor(prem * 100))
            or  string.format("%s 空仓(%d/%d) RSI:%d", c.name, getTotalHold(), getMaxCargo(), math.floor(ind.curRsi))
        drawText(2, infoY, txt, prem > 0 and colors.yellow or colors.brown, colors.black, W - 44)
    end

    -- 右侧精密工具条：周期 / 杠杆 / 挂低 / 挂空(撤单) / MA / BL / SR / RSI
    local lev = LEV_OPTIONS[S.levIdx]
    local hasOrd = false
    for _, o in ipairs(S.orders) do if o.commIdx == S.selected then hasOrd = true; break end end

    local hasAlert = (m.alertHi ~= nil or m.alertLo ~= nil)
    local bx = W - 45
    drawKeycap("cyc_tf",    bx,      infoY, 4, tf.label, colors.cyan, colors.lightGray, colors.cyan)
    drawKeycap("cyc_lev",   bx + 5,  infoY, 4, lev .. "x", lev > 1 and colors.orange or colors.white, lev > 1 and colors.lightGray or colors.gray, lev > 1 and colors.orange or nil)
    drawKeycap("lim_long",  bx + 10, infoY, 4, "挂低", colors.cyan, colors.gray)
    drawKeycap("lim_short", bx + 15, infoY, 4, hasOrd and "撤单" or "挂空", hasOrd and colors.yellow or colors.pink, hasOrd and colors.lightGray or colors.gray)
    drawKeycap("tog_alert", bx + 20, infoY, 4, "哨兵", hasAlert and colors.yellow or colors.brown, hasAlert and colors.lightGray or colors.gray)
    drawKeycap("tog_ma",    bx + 25, infoY, 4, "MA", S.showMA and colors.cyan or colors.brown, S.showMA and colors.lightGray or colors.gray)
    drawKeycap("tog_boll",  bx + 30, infoY, 4, "BL", S.showBoll and colors.purple or colors.brown, S.showBoll and colors.lightGray or colors.gray)
    drawKeycap("tog_sr",    bx + 35, infoY, 4, "SR", S.showSR and colors.yellow or colors.brown, S.showSR and colors.lightGray or colors.gray)
    drawKeycap("tog_sub",   bx + 40, infoY, 5, SUB_MODE_LABELS[S.subMode] or "RSI", colors.white, colors.lightGray, colors.orange)

    local subH = (h >= 22) and 4 or 3
    local btnH = 2
    local chartY = infoY + 1
    local chartH = math.max(6, h - 4 - 1 - subH - 1 - btnH - 1)
    local sep1Y = chartY + chartH
    local subY = sep1Y + 1
    local sep2Y = subY + subH
    local btnY = sep2Y + 1

    local axisW = 8; local plotX = 2; local plotW = math.max(20, W - axisW - 3); local axisX = W - axisW
    local totalN = #allC
    local maxCandles = math.floor(plotW / 2)
    local startIdx = math.max(1, totalN - maxCandles + 1)
    local visCount = totalN - startIdx + 1

    -- 自动支撑/阻力位 (可视区间前高/前低)
    local minP, maxP = 1e12, -1e12
    local supP, resP = 1e12, -1e12
    for i = startIdx, totalN do
        local cd = allC[i]
        if cd.l < minP then minP = cd.l end
        if cd.h > maxP then maxP = cd.h end
        if i <= math.max(startIdx, totalN - 2) then
            if cd.l < supP then supP = cd.l end
            if cd.h > resP then resP = cd.h end
        end
        if S.showBoll and ind.bbLo[i] then
            if ind.bbLo[i] < minP then minP = ind.bbLo[i] end
            if ind.bbUp[i] > maxP then maxP = ind.bbUp[i] end
        end
    end
    if m.pos ~= 0 and m.avgCost > 0 then
        if m.avgCost < minP then minP = m.avgCost end
        if m.avgCost > maxP then maxP = m.avgCost end
    end
    if liq then if liq < minP then minP = liq end; if liq > maxP then maxP = liq end end
    for _, o in ipairs(S.orders) do
        if o.commIdx == S.selected then
            if o.targetP < minP then minP = o.targetP end
            if o.targetP > maxP then maxP = o.targetP end
        end
    end
    for _, op in ipairs(S.options) do
        if op.commIdx == S.selected then
            if op.strike < minP then minP = op.strike end
            if op.strike > maxP then maxP = op.strike end
        end
    end
    if m.alertHi then if m.alertHi > maxP then maxP = m.alertHi end end
    if m.alertLo then if m.alertLo < minP then minP = m.alertLo end end
    if S.snowball and S.snowball.commIdx == S.selected then
        if S.snowball.ko > maxP then maxP = S.snowball.ko end
        if S.snowball.ki < minP then minP = S.snowball.ki end
    end
    local pad = math.max((maxP - minP) * 0.12, c.base * 0.03)
    minP = math.max(0.1, minP - pad); maxP = maxP + pad
    local span = math.max(0.01, maxP - minP)

    if not chartCanvas or chartCanvas.cw ~= plotW or chartCanvas.ch ~= chartH then
        chartCanvas = SubCanvas.new(plotW, chartH, colors.black)
    end
    local cv = chartCanvas; cv:clear(colors.black)
    local function priceToPy(p) return clamp(math.floor(((maxP - p) / span) * (cv.ph - 1) + 1.5), 1, cv.ph) end

    for row = 0, chartH - 1, 3 do
        local gy = row * 3 + 2
        for gx = 1, cv.pw, 4 do cv:set(gx, gy, colors.gray) end
    end
    -- 自动支撑/阻力线 (极克制灰石点线)
    if S.showSR and resP > supP then
        local ry, sy = priceToPy(resP), priceToPy(supP)
        for gx = 1, cv.pw, 3 do cv:set(gx, ry, colors.brown); cv:set(gx, sy, colors.brown) end
    end
    if m.pos ~= 0 and m.avgCost > 0 then
        local cy = priceToPy(m.avgCost); for gx = 1, cv.pw, 3 do cv:set(gx, cy, colors.orange) end
    end
    if liq then
        local ly = priceToPy(liq); for gx = 1, cv.pw, 2 do cv:set(gx, ly, colors.red) end
    end
    for _, o in ipairs(S.orders) do
        if o.commIdx == S.selected then
            local oy = priceToPy(o.targetP); for gx = 1, cv.pw, 3 do cv:set(gx, oy, colors.cyan) end
        end
    end
    for _, op in ipairs(S.options) do
        if op.commIdx == S.selected then
            local oy = priceToPy(op.strike)
            local ocol = (op.kind == "call") and colors.yellow or colors.pink
            for gx = 1, cv.pw, 2 do cv:set(gx, oy, ocol) end
        end
    end
    if m.alertHi then
        local ay = priceToPy(m.alertHi); for gx = 1, cv.pw, 4 do cv:set(gx, ay, colors.yellow) end
    end
    if m.alertLo then
        local ay = priceToPy(m.alertLo); for gx = 1, cv.pw, 4 do cv:set(gx, ay, colors.yellow) end
    end
    if S.snowball and S.snowball.commIdx == S.selected then
        local koy = priceToPy(S.snowball.ko); local kiy = priceToPy(S.snowball.ki)
        for gx = 1, cv.pw, 3 do cv:set(gx, koy, colors.cyan); cv:set(gx, kiy, colors.red) end
    end

    for k = 0, visCount - 1 do
        local cd = allC[startIdx + k]; local pxBase = k * 4 + 1
        local col = (cd.c >= cd.o) and colors.lime or colors.red
        local yHi, yLo = priceToPy(cd.h), priceToPy(cd.l)
        local yTop, yBot = priceToPy(math.max(cd.o, cd.c)), priceToPy(math.min(cd.o, cd.c))
        cv:rect(pxBase + 1, yHi, 1, math.max(1, yLo - yHi + 1), col)
        cv:rect(pxBase, yTop, 3, math.max(1, yBot - yTop + 1), col)
    end

    local function drawSeries(arr, col)
        local px0, py0 = nil, nil
        for k = 0, visCount - 1 do
            local v = arr[startIdx + k]
            if v then
                local sx, sy = k * 4 + 2, priceToPy(v)
                if px0 then cv:line(px0, py0, sx, sy, col) else cv:set(sx, sy, col) end
                px0, py0 = sx, sy
            end
        end
    end
    if S.showBoll then drawSeries(ind.bbUp, colors.purple); drawSeries(ind.bbLo, colors.purple) end
    if S.showMA then drawSeries(ind.ma15, colors.magenta); drawSeries(ind.ma5, colors.cyan) end
    local curPy = priceToPy(m.price)
    local liveCol = (m.cur.c >= m.cur.o) and colors.lime or colors.red
    for gx = 1, cv.pw, 4 do cv:set(gx, curPy, colors.lightGray) end
    if visCount > 0 then
        local lastX = (visCount - 1) * 4 + 2
        cv:set(lastX, curPy, (math.floor(S.simTime * 4) % 2 == 0) and colors.white or liveCol)
    end
    cv:render(plotX, chartY)

    for r = chartY, chartY + chartH - 1 do
        if (r - chartY) % 3 == 0 or r == chartY + chartH - 1 then
            local pVal = maxP - ((r - chartY) / math.max(1, chartH - 1)) * span
            drawText(axisX, r, fmtPrice(pVal), colors.lightBlue, colors.black, axisW, "right")
        end
    end
    local curRow = clamp(chartY + math.floor(((maxP - m.price) / span) * (chartH - 1) + 0.5), chartY, chartY + chartH - 1)
    drawText(axisX, curRow, fmtPrice(m.price), colors.black, liveCol, axisW, "right")

    drawHLine(2, sep1Y, W - 2, colors.gray, colors.black, false)

    if not subCanvas or subCanvas.cw ~= plotW or subCanvas.ch ~= subH then
        subCanvas = SubCanvas.new(plotW, subH, colors.black)
    end
    local scv = subCanvas; scv:clear(colors.black)
    if S.subMode == "OB" then
        local bk = m.book
        local halfW = math.floor((W - 6) / 2)
        local leftX = 2; local rightX = leftX + halfW + 2
        local wTag = bk.whale and (bk.whale.side == "bid" and "巨鲸托单" or "巨鲸压单") or "流动性正常"
        drawText(leftX, subY, "▪ 买盘深度 · 做市盈" .. fmtMoney(S.mm.profit), S.mm.profit >= 0 and colors.lime or colors.pink, colors.black, halfW - 11)
        drawKeycap("tog_mm", leftX + halfW - 10, subY, 10, S.mm.enabled and "做市:开" or "做市:关",
            S.mm.enabled and colors.lime or colors.brown, colors.lightGray, S.mm.enabled and colors.lime or nil)
        drawText(rightX, subY, "▪ 卖盘深度 · " .. wTag, bk.whale and colors.yellow or colors.red, colors.black, W - rightX)
        local maxQ = 1
        for l = 1, 3 do
            if bk.bids[l] and bk.bids[l].q > maxQ then maxQ = bk.bids[l].q end
            if bk.asks[l] and bk.asks[l].q > maxQ then maxQ = bk.asks[l].q end
        end
        local barMax = math.max(6, halfW - 15)
        for l = 1, math.min(3, subH - 1) do
            local ry = subY + l
            local bd, ak = bk.bids[l], bk.asks[l]
            if bd then
                drawText(leftX, ry, string.format("买%d %s", l, fmtPrice(bd.p)), colors.lightBlue, colors.black, 11)
                drawSubBar(leftX + 12, ry, barMax, bd.q / maxQ, colors.lime, colors.gray, colors.black)
                drawText(leftX + halfW - 4, ry, tostring(bd.q), colors.lime, colors.black, 4, "right")
            end
            if ak then
                drawText(rightX, ry, string.format("卖%d %s", l, fmtPrice(ak.p)), colors.lightBlue, colors.black, 11)
                drawSubBar(rightX + 12, ry, barMax, ak.q / maxQ, colors.red, colors.gray, colors.black)
                drawText(W - 5, ry, tostring(ak.q), colors.pink, colors.black, 4, "right")
            end
        end
    elseif S.subMode == "SKL" then
        local sk = S.skills
        local s1 = sk.freezeLeft > 0 and ("锁价中" .. math.ceil(sk.freezeLeft) .. "s") or (sk.freezeCd > 0 and ("锁价 " .. math.ceil(sk.freezeCd) .. "s") or "锁价 8s")
        local s2 = sk.shieldLeft > 0 and ("护盾中" .. math.ceil(sk.shieldLeft) .. "s") or (sk.shieldCd > 0 and ("护盾 " .. math.ceil(sk.shieldCd) .. "s") or "护盾15s")
        local s3 = sk.turboLeft  > 0 and ("闪电中" .. math.ceil(sk.turboLeft)  .. "s") or (sk.turboCd  > 0 and ("闪电 " .. math.ceil(sk.turboCd)  .. "s") or "闪电20s")
        drawText(2, subY, "▪ 交易员主动神技", colors.orange, colors.black, 18)
        drawKeycap("sk_freeze", 21, subY, 18, s1, sk.freezeLeft > 0 and colors.cyan or (sk.freezeCd <= 0 and colors.white or colors.brown), colors.lightGray, sk.freezeCd <= 0 and colors.cyan or nil)
        drawKeycap("sk_shield", 41, subY, 18, s2, sk.shieldLeft > 0 and colors.yellow or (sk.shieldCd <= 0 and colors.white or colors.brown), colors.lightGray, sk.shieldCd <= 0 and colors.yellow or nil)
        drawKeycap("sk_turbo",  61, subY, W - 62, s3, sk.turboLeft > 0 and colors.lime or (sk.turboCd <= 0 and colors.white or colors.brown), colors.lightGray, sk.turboCd <= 0 and colors.lime or nil)
        if S.bounty then
            local cp, tp = getBountyProgress()
            drawText(2, subY + 2, string.format("★ 机构悬赏(%ds): %s · 赏金 %s", math.ceil(S.bounty.left), S.bounty.title, fmtMoney(S.bounty.reward)), colors.yellow, colors.black, W - 4)
            if subH >= 4 then
                drawText(2, subY + 3, string.format("当前进度: %.0f / %.0f   累计完成悬赏 %d 次", cp, tp, S.bountyDone or 0), colors.lime, colors.black, W - 4)
            end
        else
            drawText(2, subY + 2, string.format("▪ 神秘机构悬赏刷新中 (%ds) · 累计完成 %d 次", math.max(1, math.ceil(S.nextBountyTimer or 10)), S.bountyDone or 0), colors.brown, colors.black, W - 4)
        end
    elseif S.subMode == "ARB" then
        local bPct = (m.basis or 0) * 100
        local bTag = bPct >= 0 and ("升水" .. fmtPct(bPct)) or ("贴水" .. fmtPct(bPct))
        local canArb = (not S.arb) and (math.abs(m.basis or 0) >= 0.022)
        drawText(2, subY, string.format("▪ 期现基差(%s): %s · 30s锁仓无风险套利", c.name, bTag), canArb and colors.cyan or colors.brown, colors.black, W - 18)
        drawKeycap("arb_open", W - 15, subY, 14, S.arb and ("套利中" .. math.ceil(S.arb.left) .. "s") or "锁仓套利",
            canArb and colors.cyan or colors.brown, colors.lightGray, canArb and colors.cyan or nil)
        if S.arb then
            drawText(2, subY + 1, string.format("已锁仓 %s 本金%s · 到期稳赚 +%s (剩%ds)",
                COMMODITIES[S.arb.commIdx].name, fmtMoney(S.arb.cap), fmtMoney(S.arb.profit), math.ceil(S.arb.left)), colors.lime, colors.black, W - 4)
        else
            drawText(2, subY + 1, "当期货升水或贴水超过 ±2.2% 时可一键买现空期锁定基差回归收益", colors.brown, colors.black, W - 4)
        end
        if S.ipo then
            local ip = S.ipo
            local iRet = (ip.price - ip.issueP) / ip.issueP * 100
            if ip.phase == "sub" then
                drawText(2, subY + 2, string.format("★ 新股IPO [%s] 申购中(%ds) 发行价$100", ip.name, math.ceil(ip.left)), colors.yellow, colors.black, W - 18)
                drawKeycap("ipo_buy", W - 15, subY + 2, 14, ip.shares > 0 and "已中签待开" or "申购打新",
                    ip.shares > 0 and colors.lime or colors.yellow, colors.lightGray, colors.yellow)
            else
                drawText(2, subY + 2, string.format("★ IPO [%s] 交易中(%ds) $%.1f (%s)", ip.name, math.ceil(ip.left), ip.price, fmtPct(iRet)),
                    iRet >= 0 and colors.lime or colors.pink, colors.black, W - 18)
                drawKeycap("ipo_sell", W - 15, subY + 2, 14, ip.shares > 0 and "高位止盈" or "未中签",
                    ip.shares > 0 and colors.orange or colors.brown, colors.lightGray, ip.shares > 0 and colors.orange or nil)
            end
            if subH >= 4 then
                local holdTxt = ip.shares > 0 and ("持有市值 " .. fmtMoney(ip.shares * ip.price) .. " (投入" .. fmtMoney(ip.cost) .. ")") or "首日45s无涨跌幅限制，中签后随时可止盈落袋"
                drawText(2, subY + 3, holdTxt, ip.shares > 0 and colors.white or colors.brown, colors.black, W - 4)
            end
        else
            drawText(2, subY + 2, string.format("▪ 限时新股 IPO 筹备中 · 预计 %ds 后开启打新申购", math.max(1, math.ceil(S.nextIpoTimer or 30))), colors.brown, colors.black, W - 4)
        end
    elseif S.subMode == "OPT" then
        local prem = clamp(math.floor(S.cash * 0.08), 18, 2500)
        drawText(2, subY, string.format("▪ 期权 & 45s雪球 (%s)", c.name), colors.orange, colors.black, W - 41)
        drawKeycap("buy_sb",   W - 39, subY, 12, S.snowball and ("雪球" .. math.ceil(S.snowball.left) .. "s") or "买雪球+35%", S.snowball and colors.cyan or colors.white, colors.lightGray, colors.cyan)
        drawKeycap("opt_call", W - 26, subY, 12, "看涨" .. fmtMoney(prem), colors.yellow, colors.lightGray, colors.yellow)
        drawKeycap("opt_put",  W - 13, subY, 12, "看跌" .. fmtMoney(prem), colors.pink,   colors.lightGray, colors.pink)
        local optStartRow = 1
        if S.snowball then
            local sb = S.snowball; local sbm = S.market[sb.commIdx]
            drawText(2, subY + 1, string.format("★ 雪球[%s] %s 敲出%s/敲入%s 现%s (%s %ds)",
                COMMODITIES[sb.commIdx].name, fmtMoney(sb.cap), fmtPrice(sb.ko), fmtPrice(sb.ki), fmtPrice(sbm.price),
                sb.knockedIn and "已敲入!" or "安全", math.ceil(sb.left)), sb.knockedIn and colors.pink or colors.cyan, colors.black, W - 4)
            optStartRow = 2
        end
        if #S.options == 0 and not S.snowball then
            drawText(2, subY + 1, "无期权/雪球 · 买雪球不敲入稳拿+35%票息；末日期权押注±3.2%突破最高8~10x", colors.brown, colors.black, W - 4)
        else
            for i = 1, math.min(#S.options, subH - optStartRow) do
                local op = S.options[i]; local om = S.market[op.commIdx]; local oc = COMMODITIES[op.commIdx]
                local itm = (op.kind == "call" and om.price > op.strike) or (op.kind == "put" and om.price < op.strike)
                local dist = math.abs(om.price - op.strike) / math.max(0.01, op.strike)
                local est = itm and fmtMoney(math.floor(op.prem * clamp(2.1 + dist * 34, 2.1, 8.0))) or "价外($0)"
                drawText(2, subY + optStartRow + i - 1, string.format("#%d %s %s 行权%s 现%s %ds -> %s",
                    i, oc.name, op.kind == "call" and "看涨" or "看跌", fmtPrice(op.strike), fmtPrice(om.price), math.ceil(op.left), est),
                    itm and colors.lime or colors.brown, colors.black, W - 4)
            end
        end
    elseif S.subMode == "VOL" then
        local maxV = 1
        for i = startIdx, totalN do if allC[i].v > maxV then maxV = allC[i].v end end
        for k = 0, visCount - 1 do
            local cd = allC[startIdx + k]
            local bh = clamp(math.ceil((cd.v / maxV) * scv.ph), 1, scv.ph)
            scv:rect(k * 4 + 1, scv.ph - bh + 1, 3, bh, (cd.c >= cd.o) and colors.green or colors.red)
        end
        scv:render(plotX, subY)
        drawText(axisX, subY, "VOL", colors.brown, colors.black, axisW, "right")
    else
        local yBuy = clamp(scv.ph - math.floor((S.bot.rsiBuy / 100) * (scv.ph - 1)), 1, scv.ph)
        local ySel = clamp(scv.ph - math.floor((S.bot.rsiSell / 100) * (scv.ph - 1)), 1, scv.ph)
        for gx = 1, scv.pw, 4 do scv:set(gx, yBuy, colors.gray); scv:set(gx, ySel, colors.gray) end
        local px0, py0 = nil, nil
        for k = 0, visCount - 1 do
            local rv = ind.rsi[startIdx + k] or 50
            local sx = k * 4 + 2; local sy = clamp(scv.ph - math.floor((rv / 100) * (scv.ph - 1)), 1, scv.ph)
            local col = (rv <= S.bot.rsiBuy) and colors.lime or ((rv >= S.bot.rsiSell) and colors.pink or colors.cyan)
            if px0 then scv:line(px0, py0, sx, sy, col) else scv:set(sx, sy, col) end
            px0, py0 = sx, sy
        end
        scv:render(plotX, subY)
        local rNow = math.floor(ind.curRsi)
        local rCol = (rNow <= S.bot.rsiBuy) and colors.lime or ((rNow >= S.bot.rsiSell) and colors.pink or colors.cyan)
        drawText(axisX, subY, "RSI " .. rNow, rCol, colors.black, axisW, "right")
        drawText(axisX, subY + 1, rNow <= S.bot.rsiBuy and "超卖" or (rNow >= S.bot.rsiSell and "超买" or "中性"), colors.brown, colors.black, axisW, "right")
    end

    drawHLine(2, sep2Y, W - 2, colors.gray, colors.black, false)

    local bw = math.floor((W - 10) / 4)
    local b1x = 2; local b2x = b1x + bw + 2; local b3x = b2x + bw + 2; local b4x = b3x + bw + 2; local b4w = (W - 1) - b4x
    drawKeycap("long_1",    b1x, btnY,     bw,  "做多 1",  colors.white, colors.gray,      colors.lime)
    drawKeycap("long_10",   b2x, btnY,     bw,  "做多 10", colors.white, colors.gray,      colors.lime)
    drawKeycap("long_half", b3x, btnY,     bw,  "半仓做多", colors.white, colors.gray,      colors.lime)
    drawKeycap("long_all",  b4x, btnY,     b4w, "满仓做多", colors.lime,  colors.lightGray, colors.lime)

    drawKeycap("short_1",    b1x, btnY + 1, bw,  "做空 1",  colors.white, colors.gray,      colors.red)
    drawKeycap("short_10",   b2x, btnY + 1, bw,  "做空 10", colors.white, colors.gray,      colors.red)
    drawKeycap("short_half", b3x, btnY + 1, bw,  "半仓做空", colors.white, colors.gray,      colors.red)
    drawKeycap("close_all",  b4x, btnY + 1, b4w, m.pos ~= 0 and "一键平仓" or "满仓做空",
        m.pos ~= 0 and colors.orange or colors.red, colors.lightGray, m.pos ~= 0 and colors.orange or colors.red)
end

-- ============================================================
-- [11. 页面 2：量化 (A/B/C 预设槽 + 分品种独立策略矩阵)]
-- ============================================================
function renderPageQuant(y, h)
    local b = S.bot
    local leftW = math.floor(W * 0.42)
    local rightX = leftW + 3
    local rightW = W - rightX

    drawCard(2, y, leftW - 1, h, colors.gray, colors.black)
    local lx, lw = 3, leftW - 3
    local row = y + 1

    drawText(lx, row, "✦ 量化总控 · A/B/C 预设", colors.orange, colors.gray)
    row = row + 2

    -- A/B/C 预设快速切换 + 存当前
    local pw = 5
    for idx, key in ipairs({ "A", "B", "C" }) do
        local isAct = (b.activePreset == key)
        drawKeycap("preset_load", lx + (idx - 1) * (pw + 1), row, pw, key,
            isAct and colors.white or colors.brown, colors.lightGray, isAct and colors.orange or nil, key)
    end
    drawKeycap("preset_save", lx + 19, row, lw - 19, "存至" .. b.activePreset, colors.cyan, colors.lightGray, colors.cyan)
    row = row + 2

    local swW = math.floor((lw - 2) / 2)
    drawKeycap("bot_toggle", lx, row, swW,
        b.enabled and "● 总控运行" or "○ 总控暂停",
        b.enabled and colors.lime or colors.brown,
        colors.lightGray, b.enabled and colors.lime or colors.brown)
    drawKeycap("bot_short", lx + swW + 2, row, lw - swW - 2,
        b.allowShort and "做空: 允许" or "做空: 关闭",
        b.allowShort and colors.white or colors.brown,
        colors.lightGray, b.allowShort and colors.red or nil)
    row = row + 2

    drawHLine(lx, row, lw, colors.lightGray, colors.gray, false)
    row = row + 1

    local function paramRow(label, valStr, decId, incId, col)
        if row > y + h - 1 then return end
        drawText(lx, row, label, colors.lightBlue, colors.gray, lw - 15)
        drawKeycap(decId, lx + lw - 14, row, 3, "-", colors.white, colors.lightGray)
        drawText(lx + lw - 10, row, valStr, col or colors.white, colors.gray, 6, "center")
        drawKeycap(incId, lx + lw - 3, row, 3, "+", colors.white, colors.lightGray)
        row = row + 2
    end

    paramRow("单笔仓位", b.allocPct .. "%", "p_alloc_d", "p_alloc_u", colors.white)
    paramRow("止盈目标", "+" .. b.tpPct .. "%", "p_tp_d", "p_tp_u", colors.lime)
    paramRow("止损保护", b.slPct > 0 and ("-" .. b.slPct .. "%") or "关闭", "p_sl_d", "p_sl_u", colors.red)
    paramRow("RSI 买线", tostring(b.rsiBuy), "p_rbuy_d", "p_rbuy_u", colors.lime)
    paramRow("RSI 卖线", tostring(b.rsiSell), "p_rsel_d", "p_rsel_u", colors.pink)
    paramRow("网格间距", b.gridStep .. "%", "p_grid_d", "p_grid_u", colors.yellow)
    paramRow("风控断路", (b.ddLimit or 0) > 0 and ("-" .. b.ddLimit .. "%") or "关闭", "p_dd_d", "p_dd_u", colors.orange)
    if row <= y + h - 1 then
        drawKeycap("bot_rotate", lx, row, lw, b.autoRotate and "● 全天候智能轮动: 开" or "○ 全天候智能轮动: 关",
            b.autoRotate and colors.cyan or colors.brown, colors.lightGray, b.autoRotate and colors.cyan or nil)
    end

    local rx, rw = rightX, rightW
    local r = y
    local wr = b.trades > 0 and clamp(math.floor(b.wins / math.max(1, math.ceil(b.trades / 2)) * 100), 0, 100) or 0
    local kW1 = math.floor((rw - 2) / 3)
    local kW3 = rw - kW1 * 2 - 2
    drawCard(rx, r, kW1, 2, colors.gray, colors.black)
    drawText(rx + 2, r, "机器人盈亏", colors.lightBlue, colors.gray, kW1 - 3)
    drawText(rx + 2, r + 1, fmtMoney(b.profit), b.profit >= 0 and colors.lime or colors.red, colors.gray, kW1 - 3)
    drawCard(rx + kW1 + 1, r, kW1, 2, colors.gray, colors.black)
    drawText(rx + kW1 + 3, r, "胜率 / 笔数", colors.lightBlue, colors.gray, kW1 - 3)
    drawText(rx + kW1 + 3, r + 1, string.format("%d%% / %d", wr, b.trades), colors.white, colors.gray, kW1 - 3)
    drawCard(rx + kW1 * 2 + 2, r, kW3, 2, colors.gray, colors.black)
    drawText(rx + kW1 * 2 + 4, r, "算力频率", colors.lightBlue, colors.gray, kW3 - 3)
    drawText(rx + kW1 * 2 + 4, r + 1, string.format("%.2fs", getBotInterval()), colors.cyan, colors.gray, kW3 - 3)
    r = r + 3

    drawText(rx + 1, r, "✦ 分品种独立策略 (点开关/策略，点名看K线)", colors.lightBlue, colors.black, rw - 2)
    r = r + 1
    drawHLine(rx, r, rw, colors.gray, colors.black, false)
    r = r + 1

    for i, c in ipairs(COMMODITIES) do
        local m = S.market[i]; local pc = b.perComm[i]; local ind = computeIndicators(m)
        local bg = (i % 2 == 1) and colors.gray or colors.black
        fillRect(rx, r, rw, 1, bg)
        drawKeycap("pc_tog", rx, r, 4, pc.enabled and "开" or "关",
            pc.enabled and colors.lime or colors.brown, colors.lightGray, pc.enabled and colors.lime or nil, i)
        drawText(rx + 5, r, c.name, colors.white, bg, 5)
        addHit("jump_comm", rx + 5, r, 5, 1, i)
        drawKeycap("pc_strat", rx + 11, r, 7, STRATEGIES[pc.stratIdx].short, colors.orange, colors.lightGray, colors.orange, i)
        local rVal = math.floor(ind.curRsi)
        drawText(rx + 19, r, "R" .. rVal, rVal <= b.rsiBuy and colors.lime or (rVal >= b.rsiSell and colors.pink or colors.brown), bg, 4)
        if m.pos ~= 0 then
            local pnl = getUnrealizedPnL(m)
            drawText(rx + rw - 14, r, (m.pos > 0 and "多" or "空") .. math.abs(m.pos) .. " " .. fmtMoney(pnl), pnl >= 0 and colors.lime or colors.red, bg, 14, "right")
        else
            drawText(rx + rw - 9, r, fmtPrice(m.price), colors.lightBlue, bg, 9, "right")
        end
        r = r + 1
    end

    r = r + 1
    drawHLine(rx, r, rw, colors.lightGray, colors.black, false)
    r = r + 1
    local isBt = (S.quantRightTab == "bt")
    drawText(rx + 1, r, isBt and (S.backtest and S.backtest.optimized and "自动进化最优解" or "历史K线回测仪") or ("实盘流水 · 费" .. string.format("%.2f%%", getFeeRate() * 100)),
        isBt and colors.orange or colors.brown, colors.black, rw - 25)
    drawKeycap("run_opt",  rx + rw - 23, r, 7, "寻优", colors.yellow, colors.lightGray, colors.yellow)
    drawKeycap("run_bt",   rx + rw - 15, r, 7, "回测", colors.cyan, colors.lightGray, colors.cyan)
    drawKeycap("tog_qtab", rx + rw - 7,  r, 7, isBt and "流水" or "报告", colors.white, colors.lightGray, isBt and colors.orange or nil)
    r = r + 1
    if isBt then
        local bt = S.backtest
        if not bt then
            drawText(rx + 1, r + 1, "点击上方 [跑回测] 用历史K线检验当前参数与策略", colors.brown, colors.black, rw - 2)
        else
            drawText(rx + 1, r, string.format("样本 %d根 · 收益 %s · 胜率 %d%% (%d笔)",
                bt.bars, fmtPct(bt.retPct), bt.winRate, bt.trades), bt.retPct >= 0 and colors.lime or colors.red, colors.black, rw - 2)
            r = r + 1
            drawText(rx + 1, r, string.format("夏普比率 %.2f · 最大回撤 -%.1f%% · 方案 %s",
                bt.sharpe, bt.maxDD, bt.preset), bt.sharpe >= 0.8 and colors.cyan or colors.yellow, colors.black, rw - 2)
            r = r + 1
            -- 迷你回测净值柱条
            local remH = (y + h - 1) - r + 1
            if remH >= 2 and #bt.curve >= 2 then
                local cMin, cMax = 1e12, -1e12
                for _, v in ipairs(bt.curve) do
                    if v < cMin then cMin = v end; if v > cMax then cMax = v end
                end
                local cSpan = math.max(1, cMax - cMin)
                local bw = math.max(10, rw - 2)
                local bcv = SubCanvas.new(bw, math.min(remH, 5), colors.black)
                local bCol = bt.retPct >= 0 and colors.lime or colors.red
                local bGlow = bt.retPct >= 0 and colors.green or colors.brown
                local px0, py0 = nil, nil
                for k = 1, #bt.curve do
                    local sx = clamp(math.floor(((k - 1) / math.max(1, #bt.curve - 1)) * (bcv.pw - 1) + 1), 1, bcv.pw)
                    local sy = clamp(math.floor(((cMax - bt.curve[k]) / cSpan) * (bcv.ph - 1) + 1.5), 1, bcv.ph)
                    for fy = sy + 1, bcv.ph do
                        if ((sx + fy) % 2 == 0) then bcv:set(sx, fy, bGlow) end
                    end
                    if px0 then bcv:line(px0, py0, sx, sy, bCol) else bcv:set(sx, sy, bCol) end
                    px0, py0 = sx, sy
                end
                bcv:render(rx + 1, r)
            end
        end
    else
        for i = 1, #b.logs do
            if r > y + h - 1 then break end
            drawText(rx + 1, r, b.logs[i].text, b.logs[i].col, colors.black, rw - 2)
            r = r + 1
        end
    end
end

-- ============================================================
-- [12. 页面 3：云港 (昼夜气象全景像素空艇港 + 远航甲板)]
-- ============================================================
skyCanvas, subSkyCanvas = nil, nil

function drawPixelAirship(cv, sh, sxScale, syScale)
    local w = WEATHERS[S.weatherIdx] or WEATHERS[1]
    local bobAmp = (w.id == "storm") and 1.8 or 0.9
    local cx = math.floor(sh.x * sxScale)
    local cy = math.floor((sh.y + math.sin(S.simTime * 2.4 + sh.bobPhase) * bobAmp) * syScale)
    local cls = sh.cls
    cv:tri(cx - 13, cy - 4, cx - 8, cy - 2, cx - 10, cy - 1, cls.trim)
    cv:tri(cx - 13, cy + 4, cx - 8, cy + 2, cx - 10, cy + 1, cls.trim)
    cv:fillEllipse(cx, cy, 11, 4.5, cls.hull)
    cv:rect(cx - 6,  cy - 4, 11, 1, colors.white)
    cv:rect(cx - 10, cy,     20, 1, cls.trim)
    cv:set(cx + 12,  cy,     cls.beacon)
    cv:rect(cx - 5,  cy + 5, 10, 2, colors.gray)
    cv:set(cx - 3,   cy + 5, cls.beacon)
    cv:set(cx - 1,   cy + 5, colors.yellow)
    cv:set(cx + 1,   cy + 5, colors.yellow)
    cv:set(cx + 3,   cy + 5, cls.beacon)
    local spin = math.floor(S.simTime * 16) % 2
    cv:rect(cx - 13, cy - (spin == 0 and 3 or 1), 1, (spin == 0 and 7 or 3), colors.lightBlue)
    if sh.state == "docked" then
        local beamH = cv.ph - (cy + 7) - 2
        for by = 0, beamH - 1 do
            if (by + math.floor(S.simTime * 8)) % 3 == 0 then cv:set(cx, cy + 7 + by, colors.yellow) end
        end
    end
end

function renderHarborViewport(y, stageH, interactive, isSecondary)
    local framed = (not isSecondary) and (curW >= 40 and stageH >= 8)
    local vx = framed and 3 or 1
    local vy = framed and (y + 1) or y
    local targetW = framed and (curW - 4) or curW
    local viewH = framed and (stageH - 2) or stageH
    if framed then
        drawCard(2, y, curW - 2, stageH, colors.gray, colors.black)
    end
    local cv = isSecondary and subSkyCanvas or skyCanvas
    if not cv or cv.cw ~= targetW or cv.ch ~= viewH then
        cv = SubCanvas.new(targetW, viewH, colors.black)
        if isSecondary then subSkyCanvas = cv else skyCanvas = cv end
    end
    local pw, ph = cv.pw, cv.ph
    local refPW, refPH = getHarborSize()
    local sxScale = pw / math.max(1, refPW)
    local syScale = ph / math.max(1, refPH)
    local curWth = WEATHERS[S.weatherIdx] or WEATHERS[1]

    SKY.drawWindowSky(cv, 1, 1, pw, ph - 4)
    local dp = S.dayPhase or 0

    cv:rect(1, ph - 3, pw, 3, colors.gray)
    cv:rect(1, ph - 4, pw, 1, colors.lightGray)

    -- 星空 (夜晚/黄昏/极光可见)
    if dp >= 0.65 or dp < 0.2 or curWth.id == "aurora" then
        for _, st in ipairs(S.stars) do
            if math.sin(S.simTime * 2.0 + st.phase) > 0.3 then
                cv:set(st.x * sxScale, st.y * syScale, colors.brown)
            end
        end
    end
    for _, cl in ipairs(S.clouds) do
        local cx, cy = math.floor(cl.x * sxScale), math.floor(cl.y * syScale)
        local cw = math.max(5, math.floor(cl.w * sxScale))
        local rx = math.max(3, math.floor(cw * 0.5))
        cv:fillEllipse(cx + rx, cy + 1, rx, 1.4, colors.gray)
        cv:fillEllipse(cx + rx - 1, cy, math.max(2, rx - 1), 1.6, colors.lightGray)
        cv:fillEllipse(cx + rx, cy - 1, math.max(2, math.floor(rx * 0.55)), 1.2, colors.lightBlue)
    end
    -- 雷暴雨丝
    if curWth.id == "storm" then
        for _, rn in ipairs(S.rain) do
            local rx, ry = math.floor(rn.x * sxScale), math.floor(rn.y * syScale)
            cv:set(rx, ry, colors.cyan)
            cv:set(rx - 1, ry + 1, colors.blue)
        end
    end

    local chase = math.floor(S.simTime * 10) % 12
    for rx = 6, pw - 6, 10 do
        local idx = math.floor(rx / 10) % 12
        cv:set(rx, ph - 2, (idx == chase) and colors.orange or colors.blue)
        cv:set(rx + 1, ph - 2, (idx == chase) and colors.orange or colors.blue)
    end
    cv:rect(6, ph - 14, 5, 10, colors.lightGray)
    cv:rect(5, ph - 16, 7, 3,  colors.blue)
    cv:rect(6, ph - 15, 5, 1,  colors.orange)
    cv:set(8,  ph - 18, (math.floor(S.simTime * 3) % 2 == 0) and colors.orange or colors.brown)
    if pw > 60 then
        cv:rect(pw - 14, ph - 11, 2, 7, colors.lightGray)
        cv:rect(pw - 22, ph - 11, 10, 2, colors.blue)
    end
    SKY.drawSkyline(cv, pw, ph)
    SKY.drawFlagship(cv, sxScale, syScale)
    if S.atc and S.atc.active then
        local ax, ay = math.floor(S.atc.x * sxScale), math.floor(S.atc.y * syScale)
        local blink = (math.floor(S.simTime * 8) % 2 == 0)
        cv:rect(ax - 4, ay - 1, 9, 2, colors.white)
        cv:set(ax, ay - 2, blink and colors.red or colors.yellow)
        for gy = ay + 2, ph - 4, 3 do cv:set(ax, gy, blink and colors.yellow or colors.orange) end
        if interactive then addHit("atc_guide", vx + math.max(0, math.floor((ax - 6) / 2)), vy + math.max(0, math.floor((ay - 3) / 3)), 8, 4) end
    end
    if S.fish and S.fish.state ~= "idle" and not isSecondary then
        local fx = math.floor(pw * 0.14)
        local bobY = math.floor(ph - 9 + math.sin(S.simTime * (S.fish.state == "bite" and 16 or 3)) * 1.5)
        cv:line(fx, ph - 4, fx + 4, bobY, colors.lightBlue)
        cv:set(fx + 4, bobY, S.fish.state == "bite" and colors.yellow or colors.orange)
    end

    for _, p in ipairs(S.particles) do cv:set(p.x * sxScale, p.y * syScale, p.col) end
    if S.crate then
        local cx, cy = math.floor(S.crate.x * sxScale), math.floor(S.crate.y * syScale)
        cv:rect(cx - 2, cy - 2, 5, 1, colors.lightBlue)
        cv:set(cx - 1, cy - 1, colors.brown); cv:set(cx + 1, cy - 1, colors.brown)
        cv:rect(cx - 1, cy, 3, 2, colors.yellow)
        if interactive then addHit("crate", vx + math.max(0, math.floor(cx / 2) - 1), vy + math.max(0, math.floor(cy / 3) - 1), 4, 3) end
    end
    for idx, sh in ipairs(S.ships) do
        drawPixelAirship(cv, sh, sxScale, syScale)
        if interactive then addHit("ship", vx + math.max(0, math.floor((sh.x - 12) / 2)), vy + math.max(0, math.floor((sh.y - 5) / 3)), 14, 5, idx) end
    end
    cv:render(vx, vy)

    -- 昼夜气象角标 (直接嵌在 Bento 景深画框顶栏, 零黑疤痕!)
    local hdrBg = framed and colors.gray or colors.black
    drawText(framed and 4 or 2, y, "✦ " .. getDayLabel() .. " · " .. curWth.name, curWth.col, hdrBg)

    for _, sh in ipairs(S.ships) do
        if sh.state == "docked" then
            local c = COMMODITIES[sh.urgentIdx]
            local label = string.format("★ 急收%s +%d%% (%ds)", c.name, math.floor(sh.urgentPrem * 100), math.ceil(sh.dockLeft))
            local lx = clamp(vx + math.floor((sh.x * sxScale) / 2) - math.floor(utf8Width(label) / 2), 18, curW - utf8Width(label) - 2)
            drawText(lx, y, label, colors.yellow, hdrBg)
            if interactive then addHit("jump_comm", lx, y, utf8Width(label), 1, sh.urgentIdx) end
        end
    end
    if not isSecondary then
        for _, pop in ipairs(S.popups) do
            drawText(clamp(vx + math.floor(pop.x / 2), vx, vx + targetW - 8), clamp(vy + math.floor(pop.y / 3), vy, vy + viewH - 1), pop.text, pop.col, colors.black)
        end
    end
end

function renderPageHarbor(y, h)
    local expH = 8
    local stageH = math.max(8, h - expH - 1)
    renderHarborViewport(y, stageH, true, false)

    local sepY = y + stageH
    drawHLine(1, sepY, W, colors.gray, colors.black, false)
    local ay = sepY + 1
    if S.auction then
        local au = S.auction
        local myNext = au.bidderIsPlayer and au.curBid or math.floor(au.curBid * 1.18 + 15)
        fillRect(2, ay, W - 2, 1, colors.gray)
        drawText(3, ay, string.format("★ 黑市情报竞拍(%ds) 最高%s(%s)", math.ceil(au.left), fmtMoney(au.curBid), au.bidder),
            colors.yellow, colors.gray, W - 20)
        drawKeycap("auc_bid", W - 16, ay, 15, au.bidderIsPlayer and "你正领先" or ("出价 " .. fmtMoney(myNext)),
            au.bidderIsPlayer and colors.lime or colors.yellow, colors.lightGray, au.bidderIsPlayer and colors.lime or colors.orange)
    elseif S.leakedIntel then
        fillRect(2, ay, W - 2, 1, colors.gray)
        drawText(3, ay, "★ 绝密内幕已解锁: " .. S.leakedIntel.summary .. " (事件策略将自动抢跑)", colors.yellow, colors.gray, W - 4)
    else
        drawText(2, ay, string.format("✦ 黑市情报艇巡航中 · 预计 %ds 靠港竞拍下轮大事件内幕", math.max(1, math.ceil(S.nextAuctionTimer))),
            colors.lightBlue, colors.black, W - 4)
    end

    local ey = ay + 1
    local ht = S.harborTab or "exp"
    drawKeycap("hb_exp",  2,  ey, 10, "远航舰队", ht == "exp"  and colors.white or colors.lightBlue, ht == "exp"  and colors.lightGray or colors.gray, ht == "exp"  and colors.orange or nil)
    drawKeycap("hb_ship", 13, ey, 10, "旗舰工坊", ht == "ship" and colors.white or colors.lightBlue, ht == "ship" and colors.lightGray or colors.gray, ht == "ship" and colors.cyan   or nil)
    drawKeycap("hb_fish", 24, ey, 10, "云海垂钓", ht == "fish" and colors.white or colors.lightBlue, ht == "fish" and colors.lightGray or colors.gray, (ht == "fish" or (S.fish and S.fish.state == "bite")) and colors.yellow or nil)
    drawKeycap("hb_atc",  35, ey, 11, "空管/音乐", ht == "atc"  and colors.white or colors.lightBlue, ht == "atc"  and colors.lightGray or colors.gray, (ht == "atc"  or (S.atc and S.atc.active)) and colors.lime or nil)
    local curTpTop = (SKY.TAPES and SKY.TAPES[S.tapeIdx or 1]) or { name = "公路夕阳" }
    local musOnTop = (S.tapePlaying == true) or (S.music and S.music.enabled == true)
    drawText(48, ey, string.format("天际线Lv%d/4 · ♪%s", SKY.getCityStage(), musOnTop and curTpTop.name or "关"), colors.lightBlue, colors.black, W - 49, "right")

    local cardY = ey + 1; local cardH = math.max(4, h - stageH - 3)
    if ht == "ship" then
        local fl = S.flagship
        drawCard(2, cardY, W - 2, cardH, colors.gray, colors.black, "✦ 专属旗舰飞艇定制工坊 (实时巡航于云港夜空与副屏)", colors.cyan)
        local bw = math.floor((W - 8) / 3)
        drawKeycap("fl_hull",  4,          cardY + 2, bw, "船体: " .. SKY.HULLS[fl.hullIdx].name, colors.white, colors.lightGray, colors.orange)
        drawKeycap("fl_paint", 6 + bw,     cardY + 2, bw, "涂装: " .. SKY.PAINTS[fl.paintIdx].name, SKY.PAINTS[fl.paintIdx].col, colors.lightGray, SKY.PAINTS[fl.paintIdx].col)
        drawKeycap("fl_trail", 8 + bw * 2, cardY + 2, W - (8 + bw * 2) - 1, "尾焰: " .. SKY.TRAILS[fl.trailIdx].name, SKY.TRAILS[fl.trailIdx].col, colors.lightGray, SKY.TRAILS[fl.trailIdx].col)
        return
    elseif ht == "fish" then
        local f = S.fish
        drawCard(2, cardY, W - 2, cardH, colors.gray, colors.black)
        drawText(4, cardY, string.format("✦ 云海高空垂钓 · 累计渔获 %d 条 · %s", f.catches or 0, f.lastCatch or ""), f.state == "bite" and colors.yellow or colors.lightBlue, colors.gray, W - 24)
        if f.state == "idle" then
            drawKeycap("fish_cast", W - 18, cardY, 16, "甩杆下钩", colors.lime, colors.lightGray, colors.lime)
            drawText(4, cardY + 2, "盯盘累了就甩一杆！等浮标剧烈跳动咬钩后，指针滑入中央 ★ 黄金光区收杆必出稀有渔获", colors.brown, colors.gray, W - 6)
        else
            drawKeycap("fish_reel", W - 18, cardY, 16, f.state == "bite" and "猛力收杆!" or "提前收杆", f.state == "bite" and colors.yellow or colors.brown, colors.lightGray, f.state == "bite" and colors.orange or nil)
            local barW = math.max(20, W - 10)
            local pos = clamp(math.floor(f.cursor * barW), 1, barW)
            local midL, midR = math.floor(barW * 0.34), math.floor(barW * 0.66)
            fillRect(4, cardY + 2, barW, 1, colors.black)
            fillRect(4 + midL - 1, cardY + 2, midR - midL + 1, 1, f.state == "bite" and colors.yellow or colors.green)
            drawText(4 + pos - 1, cardY + 2, "◆", colors.black, colors.white, 1)
        end
        return
    elseif ht == "atc" then
        drawCard(2, cardY, W - 2, cardH, colors.gray, colors.black)
        local hw = math.floor((W - 6) / 2)
        drawText(4, cardY, string.format("✦ 高空空管塔台 · 连击x%d · 已引导%d架", S.atcStreak or 0, S.atcDone or 0), colors.lime, colors.gray, hw - 2)
        if S.atc and S.atc.active then
            drawKeycap("atc_guide", 4, cardY + 2, hw - 4, "★ 点亮信标引导着陆 (" .. math.ceil(S.atc.left) .. "s)", colors.yellow, colors.lightGray, colors.red)
        else
            drawText(4, cardY + 2, "空域通畅 · 预计 " .. math.max(1, math.ceil(S.nextAtcTimer or 20)) .. "s 迎来紧急进港空艇", colors.brown, colors.gray, hw - 3)
        end
        local rx = 4 + hw
        local tp = (SKY.TAPES and SKY.TAPES[S.tapeIdx or 1]) or { name = "公路夕阳" }
        local musOn = (S.tapePlaying == true) or (S.music and S.music.enabled == true)
        drawText(rx, cardY, "✦ Hi-Fi 磁带机 (" .. (speaker and "已连" or "无扬声器") .. ")", colors.cyan, colors.gray, W - rx - 1)
        drawKeycap("mus_tog",  rx,      cardY + 2, 13, musOn and "● 播放中" or "○ 已暂停", musOn and colors.lime or colors.brown, colors.lightGray, musOn and colors.lime or nil)
        drawKeycap("mus_next", rx + 15, cardY + 2, W - rx - 16, "切带: " .. tp.name, colors.white, colors.lightGray, colors.cyan)
        return
    end

    local maxActive = 1 + math.floor((S.upgrades.berth or 0) / 2)
    local engLv = S.upgrades.engine or 0
    local cardW = math.floor((W - 6) / 3)
    for i, def in ipairs(EXPEDITIONS) do
        local cx = 2 + (i - 1) * (cardW + 1); local cw = (i == 3) and (W - cx) or cardW
        local active = nil
        for _, ex in ipairs(S.expeditions) do if ex.idx == i then active = ex; break end end
        drawCard(cx, cardY, cw, cardH, colors.gray, colors.black)
        drawText(cx + 2, cardY, def.name, colors.white, colors.gray, cw - 4)
        drawText(cx + 2, cardY + 1, def.desc, colors.lightBlue, colors.gray, cw - 4)
        if active then
            local pct = clamp(1 - active.left / active.total, 0, 1)
            drawSubBar(cx + 2, cardY + 2, math.max(6, cw - 4), pct, colors.orange, colors.lightGray, colors.gray)
            drawText(cx + 2, cardY + 3, string.format("返航倒计时 %ds", math.ceil(active.left)), colors.yellow, colors.gray, cw - 4)
        else
            local dur = math.max(10, math.floor(def.dur * (1 - engLv * 0.1)))
            local canGo = S.cash >= def.cost and #S.expeditions < maxActive
            drawText(cx + 2, cardY + 2, string.format("%ds · %s~%s", dur, fmtMoney(def.minR), fmtMoney(def.maxR)), colors.yellow, colors.gray, cw - 4)
            drawKeycap("exp_go", cx + 2, cardY + 3, cw - 4, "派遣 " .. fmtMoney(def.cost),
                canGo and colors.white or colors.brown, colors.lightGray, canGo and colors.lime or nil, i)
        end
    end
end

-- ============================================================
-- [13. 页面 4：基建 (2x3 工业升级 + 硬件/副屏联动开关)]
-- ============================================================
function getUpgradeBonusText(id, lv)
    if id == "berth"  then return string.format("同泊上限 %d 艘 · 挂机 +%.1f/s", math.min(3, 1 + math.floor(lv / 2)), lv * 1.5)
    elseif id == "radar" then
        if lv == 0 then return "未安装 · 无法解析谣言真假"
        elseif lv == 1 then return "Lv1 · 显示谣言核实倒计时"
        elseif lv == 2 then return "Lv2 · 显示谣言可信度与方向"
        else return "Lv3 · 满级量子情报 + 量化抢跑" end
    elseif id == "vault"  then return string.format("总仓容 %d · 分红 +%.1f/s", getMaxCargo(), lv * 1.0)
    elseif id == "quant"  then return string.format("实效费率 %.2f%% (含总部塔) · 频率 %.2fs", getFeeRate() * 100, getBotInterval())
    elseif id == "crane"  then return string.format("急单溢价 +%d%% · 小费 ×%.2f", lv * 5, 1 + lv * 0.25)
    elseif id == "engine" then return string.format("航程 -%d%% · 掉率 +%d%%", lv * 10, lv * 10) end
    return ""
end

function renderPageUpgrades(y, h)
    local isBoard = (S.upgTab == "board")
    drawKeycap("upg_infra", 2,  y, 12, "工业基建", not isBoard and colors.white or colors.brown, not isBoard and colors.lightGray or colors.gray, not isBoard and colors.orange or nil)
    drawKeycap("upg_board", 15, y, 16, "股权控股/飞升", isBoard and colors.white or colors.brown, isBoard and colors.lightGray or colors.gray, isBoard and colors.yellow or nil)
    local hx = W - 40
    drawKeycap("hw_sfx", hx,      y, 12, speaker and (S.hwSound and "音效:开" or "音效:关") or "无扬声器",
        (speaker and S.hwSound) and colors.lime or colors.brown, colors.gray, (speaker and S.hwSound) and colors.lime or nil)
    drawKeycap("hw_rs",  hx + 13, y, 13, S.hwRedstone and "红石灯:开" or "红石灯:关",
        S.hwRedstone and colors.orange or colors.brown, colors.gray, S.hwRedstone and colors.orange or nil)
    drawKeycap("hw_ss",  hx + 27, y, 12, S.screensaverOn and "屏保:60s" or "屏保:关",
        S.screensaverOn and colors.cyan or colors.brown, colors.gray, S.screensaverOn and colors.cyan or nil)

    if isBoard then
        local r = y + 2
        local compactB = (h < 21)
        drawText(2, r, "▪ 公司股权认购与董事会控股 (每20%永久+$1.5/s分红，≥60%可发起限产/扩产决议)", colors.yellow, colors.black, W - 4)
        r = r + (compactB and 1 or 2)
        for i, c in ipairs(COMMODITIES) do
            local m = S.market[i]; local st = m.stake or 0
            local cost = math.floor(c.base * 18 * (1 + st / 40))
            local bg = colors.gray
            drawCard(2, r, W - 2, compactB and 1 or 2, bg, colors.black)
            drawText(4, r, COMPANY_NAMES[i] .. "(" .. c.name .. ")", colors.white, bg, 18)
            drawText(23, r, string.format("持股 %d%% %s", st, st >= 60 and "[控股]" or ""), st >= 60 and colors.yellow or colors.lightBlue, bg, 15)
            if not compactB then drawSubBar(4, r + 1, 32, st / 100, st >= 60 and colors.yellow or colors.cyan, colors.lightGray, bg) end
            drawKeycap("eq_buy", 40, r, 14, st >= 100 and "全资控股" or ("买20% " .. fmtMoney(cost)),
                (st < 100 and S.cash >= cost) and colors.yellow or colors.brown, colors.lightGray, (st < 100 and S.cash >= cost) and colors.yellow or nil, i)
            local canDec = (st >= 60) and ((S.boardCool or 0) <= 0)
            drawKeycap("bd_pump", 55, r, 11, canDec and "限产拉盘" or ((S.boardCool or 0) > 0 and ("冷" .. math.ceil(S.boardCool) .. "s") or "需60%"),
                canDec and colors.lime or colors.brown, colors.lightGray, canDec and colors.lime or nil, i)
            drawKeycap("bd_dump", 67, r, W - 69, canDec and "扩产砸盘" or "需60%",
                canDec and colors.pink or colors.brown, colors.lightGray, canDec and colors.red or nil, i)
            r = r + (compactB and 2 or 3)
        end
        local py = math.min(r + 1, y + h - 4)
        local nw = getNetWorth()
        local canP = nw >= 50000
        local gainM = canP and math.max(1, math.floor(nw / 25000)) or 1
        local armed = S.simTime < (S.prestigeArmUntil or 0)
        drawCard(2, py, W - 2, 3, colors.gray, colors.black)
        drawText(4, py, string.format("★ 星港飞升 (第 %d 赛季) · 当前金章 ×%d (永久全局收益 +%.0f%%)",
            S.prestige.season or 1, S.prestige.medals or 0, (S.prestige.medals or 0) * 15), colors.yellow, colors.gray, W - 6)
        drawText(4, py + 1, canP and ("已达标! 飞升将重置现金与仓位，永久获得 +" .. gainM .. " 枚星港金章并提升下赛季启动资金") or ("需个人净值达到 $50.0K 解锁星港飞升 (当前 " .. fmtMoney(nw) .. ")"),
            canP and colors.lime or colors.lightBlue, colors.gray, W - 22)
        drawSubBar(4, py + 2, W - 24, clamp(nw / 50000, 0, 1), colors.yellow, colors.lightGray, colors.gray)
        drawKeycap("do_prestige", W - 18, py + 1, 16, armed and "确认飞升!" or ("飞升 +" .. gainM .. "金章"),
            canP and (armed and colors.red or colors.yellow) or colors.brown, colors.lightGray, canP and colors.yellow or nil)
        return
    end
    local gridY = y + 2; local gridH = h - 3
    local cardW = math.floor((W - 5) / 2); local cardH = math.max(4, math.floor((gridH - 2) / 3))
    for idx, u in ipairs(UPGRADES) do
        local cx = 2 + ((idx - 1) % 2) * (cardW + 2)
        local cy = gridY + math.floor((idx - 1) / 2) * (cardH + 1)
        if cy + cardH - 1 > y + h then break end
        local lv = S.upgrades[u.id] or 0; local maxed = lv >= u.maxLv
        local cost = math.floor(u.baseCost * (u.scale ^ lv))
        local canBuy = (not maxed) and (S.cash >= cost)

        drawCard(cx, cy, cardW, cardH, colors.gray, colors.black)
        drawText(cx + 2, cy, (canBuy and "✦ " or "") .. u.name, canBuy and colors.yellow or colors.white, colors.gray)
        drawText(cx + cardW - u.maxLv - 2, cy, string.rep("●", lv) .. string.rep("○", u.maxLv - lv), colors.orange, colors.gray)
        drawText(cx + 2, cy + 1, u.desc, colors.lightBlue, colors.gray, cardW - 4)
        if cardH >= 4 then drawText(cx + 2, cy + 2, getUpgradeBonusText(u.id, lv), colors.cyan, colors.gray, cardW - 4) end
        local btnRow = cy + cardH - 1
        if maxed then drawKeycap(nil, cx + cardW - 12, btnRow, 10, "已满级", colors.yellow, colors.lightGray)
        elseif u.id == "radar" then drawKeycap("upg_buy", cx + cardW - 15, btnRow, 13, "★仅转盘抽取", colors.cyan, colors.lightGray, colors.cyan, u.id)
        else drawKeycap("upg_buy", cx + cardW - 14, btnRow, 12, "升级 " .. fmtMoney(cost), canBuy and colors.white or colors.brown, colors.lightGray, canBuy and colors.yellow or nil, u.id) end
    end
end

-- ============================================================
-- [14. 页面 5：账本 (净值曲线 + AI 对手基金同屏竞速排名)]
-- ============================================================
eqCanvas = nil

function renderPageLedger(y, h)
    local nw = getNetWorth()
    local totalRet = ((nw - S.initCash) / S.initCash) * 100
    local skyIdx = getSkyIndex()
    local skyRet = ((skyIdx - S.skyInit) / math.max(1, S.skyInit)) * 100
    local alpha = totalRet - skyRet
    local ranking, myRank = getRanking()

    local isWideL = (W >= 68 and h >= 22)
    local curveY
    if isWideL then
        local heroW = math.min(26, math.floor(W * 0.32))
        drawCard(2, y, heroW, 4, colors.gray, colors.black, "✦ 个人总净值", colors.yellow, "α" .. fmtPct(alpha), alpha >= 0 and colors.lime or colors.red)
        drawBigNum(4, y + 1, fmtMoney(nw), colors.yellow, colors.orange, colors.gray, heroW - 4)
        local rx = 2 + heroW + 1
        local rw3 = math.floor((W - rx - 1) / 3)
        local k3 = {
            { lbl = "SKY-5 综指基准", v1 = string.format("%.1f", skyIdx), v2 = fmtPct(skyRet), col = skyRet >= 0 and colors.cyan or colors.pink },
            { lbl = "峰值 / 最大回撤", v1 = fmtMoney(S.peakEquity), v2 = (S.loan > 0) and ("债" .. fmtMoney(S.loan)) or string.format("-%.1f%%", S.maxDrawdown), col = S.loan > 0 and colors.red or colors.orange },
            { lbl = "竞速排名 / 托管", v1 = string.format("#%d / 4", myRank), v2 = (S.fund.aum > 0) and ("AUM " .. fmtMoney(S.fund.aum)) or ("国债 " .. fmtMoney(S.bond)), col = myRank == 1 and colors.yellow or colors.cyan },
        }
        for i, k in ipairs(k3) do
            local kx = rx + (i - 1) * (rw3 + 1); local cw = (i == 3) and (W - kx) or rw3
            drawCard(kx, y, cw, 4, colors.gray, colors.black)
            drawText(kx + 2, y, k.lbl, colors.lightBlue, colors.gray, cw - 4)
            drawText(kx + 2, y + 1, k.v1, colors.white, colors.gray, cw - 4)
            drawText(kx + 2, y + 2, k.v2, k.col, colors.gray, cw - 4)
        end
        curveY = y + 5
    else
        local kw = math.floor((W - 5) / 4)
        local kpis = {
            { lbl = "个人净值 / Alpha", val = fmtMoney(nw) .. " α" .. fmtPct(alpha), col = alpha >= 0 and colors.lime or colors.red },
            { lbl = "SKY-5 综指基准", val = string.format("%.1f %s", skyIdx, fmtPct(skyRet)), col = skyRet >= 0 and colors.cyan or colors.pink },
            { lbl = "峰值 / 回撤 / 债务", val = (S.loan > 0) and ("债" .. fmtMoney(S.loan) .. string.format(" -%.0f%%", S.maxDrawdown)) or (fmtMoney(S.peakEquity) .. string.format(" -%.1f%%", S.maxDrawdown)), col = S.loan > 0 and colors.red or colors.orange },
            { lbl = "排名 / 私募AUM", val = string.format("#%d/4  %s", myRank, (S.fund.aum > 0) and fmtMoney(S.fund.aum) or ("国债" .. fmtMoney(S.bond))), col = myRank == 1 and colors.yellow or colors.cyan },
        }
        for i, k in ipairs(kpis) do
            local kx = 2 + (i - 1) * (kw + 1); local cw = (i == 4) and (W - kx) or kw
            drawCard(kx, y, cw, 2, colors.gray, colors.black)
            drawText(kx + 2, y, k.lbl, colors.lightBlue, colors.gray, cw - 4)
            drawText(kx + 2, y + 1, k.val, k.col, colors.gray, cw - 4)
        end
        curveY = y + 3
    end
    local isCurve = (S.ledgerTab ~= "inst" and S.ledgerTab ~= "ach" and S.ledgerTab ~= "hall")
    local isInst  = (S.ledgerTab == "inst")
    local isAch   = (S.ledgerTab == "ach")
    local isHall  = (S.ledgerTab == "hall")
    drawKeycap("led_curve", 2,  curveY, 10, "曲线竞速", isCurve and colors.white or colors.brown, isCurve and colors.lightGray or colors.gray, isCurve and colors.orange or nil)
    drawKeycap("led_inst",  13, curveY, 13, "ETF/私募/债", isInst and colors.white or colors.brown, isInst and colors.lightGray or colors.gray, isInst and colors.orange or nil)
    drawKeycap("led_ach",   27, curveY, 13, "宏观/并购/奖", isAch and colors.white or colors.brown, isAch and colors.lightGray or colors.gray, isAch and colors.orange or nil)
    drawKeycap("led_hall",  41, curveY, 12, "藏品/名人堂", isHall and colors.white or colors.brown, isHall and colors.lightGray or colors.gray, isHall and colors.yellow or nil)

    if isHall then
        local fgScore, fgLbl, fgCol = getFearGreedIndex()
        drawText(55, curveY, string.format("情绪:%s %d", fgLbl, fgScore), fgCol, colors.black, W - 56)

        local cy = curveY + 2
        -- 恐惧与贪婪指数仪表 + 名人堂账单
        drawCard(2, cy, W - 2, 4, colors.gray, colors.black)
        local gBarW = math.max(12, W - 36)
        drawText(4, cy, string.format("✦ 恐惧与贪婪指数: %d (%s)", fgScore, fgLbl), fgCol, colors.gray, 28)
        drawSubBar(33, cy, gBarW, fgScore / 100, fgCol, colors.lightGray, colors.gray)

        local hof = S.hof or {}
        local totT = (hof.wins or 0) + (hof.losses or 0)
        local hWr = totT > 0 and math.floor((hof.wins or 0) / totT * 100) or 0
        local pf = (hof.grossL or 0) > 1 and ((hof.grossW or 0) / hof.grossL) or (hof.grossW or 0)
        drawText(4, cy + 1, string.format("★ 交易名人堂 · 生涯胜率 %d%% (%d胜/%d负) · 盈亏比 %.2f", hWr, hof.wins or 0, hof.losses or 0, math.min(99.9, pf)), colors.white, colors.gray, W - 6)
        drawText(4, cy + 2, "最高神单: +" .. fmtMoney(hof.bestPnL or 0) .. " (" .. (hof.bestDesc or "-") .. ")", colors.lime, colors.gray, math.floor((W - 6) / 2))
        drawText(4 + math.floor((W - 6) / 2), cy + 2, "最惨黑历史: " .. fmtMoney(hof.worstPnL or 0) .. " (" .. (hof.worstDesc or "-") .. ")", colors.pink, colors.gray, math.floor((W - 6) / 2))
        drawText(4, cy + 3, S.copyRivalIdx > 0 and ("当前镜像跟单: [" .. S.rivals[S.copyRivalIdx].name .. "] (抽10%盈利分成)") or "提示: 可在 [宏观/并购/奖] 对任意 AI 基金开启一键镜像跟单", colors.cyan, colors.gray, W - 6)

        -- 云港稀世藏品馆 (2x3 奢侈品陈列柜)
        local my = cy + 5
        local ownedCnt = 0
        for _, it in ipairs(COLLECTIBLES) do if S.museum[it.id] then ownedCnt = ownedCnt + 1 end end
        drawText(2, my, string.format("▪ 云港稀世藏品馆 (%d/%d 已入藏 · 同步陈列于待机展板并生效永久特效)", ownedCnt, #COLLECTIBLES), colors.yellow, colors.black, W - 4)
        local mw = math.floor((W - 5) / 2)
        for idx, it in ipairs(COLLECTIBLES) do
            local mx = 2 + ((idx - 1) % 2) * (mw + 2)
            local rowY = my + 1 + math.floor((idx - 1) / 2) * 3
            if rowY + 1 > y + h - 1 then break end
            local owned = S.museum[it.id] == true
            local canBuy = (not owned) and (S.cash >= it.cost)
            drawCard(mx, rowY, mw, 2, colors.gray, colors.black)
            drawText(mx + 2, rowY, (owned and "★ " or "◇ ") .. it.name, owned and colors.yellow or colors.white, colors.gray, mw - 14)
            drawText(mx + 2, rowY + 1, "特效: " .. it.buff, owned and colors.lime or colors.brown, colors.gray, mw - 14)
            if owned then
                drawKeycap(nil, mx + mw - 10, rowY, 9, "已珍藏", colors.yellow, colors.lightGray)
            else
                drawKeycap("buy_mus", mx + mw - 12, rowY, 11, fmtMoney(it.cost), canBuy and colors.lime or colors.brown, colors.lightGray, canBuy and colors.lime or nil, it.id)
            end
        end
        return
    end

    if isAch then
        local rk = getTraderRank(nw)
        local mac = MACRO_REGIMES[S.macroIdx] or MACRO_REGIMES[2]
        drawText(55, curveY, rk.title .. " · 购" .. (S.acquiredCount or 0), rk.col, colors.black, W - 56)

        local cy = curveY + 2
        -- 宏观央行 / 黑天鹅救市面板
        drawCard(2, cy, W - 2, 3, colors.gray, colors.black)
        if S.blackSwan then
            local sw = S.blackSwan
            drawText(4, cy, string.format("⚡ 黑天鹅危机(%ds): %s", math.ceil(sw.left), sw.title), colors.red, colors.gray, W - 20)
            drawKeycap("swan_rescue", W - 15, cy, 13, sw.rescued and "已托底救市" or "逆市救市",
                sw.rescued and colors.lime or colors.yellow, colors.lightGray, sw.rescued and colors.lime or colors.red)
        else
            drawText(4, cy, string.format("▪ 云港央行宏观: [%s] 议息%ds · 连胜x%d %s",
                mac.name, math.ceil(S.macroLeft or 90), S.winStreak or 0, (S.winStreak or 0) >= 3 and "🔥费率减半" or ""), mac.col, colors.gray, W - 6)
        end
        drawText(4, cy + 1, string.format("当前国债利率 %.3f%%/s (%.2fx) · 信贷利息 %.3f%%/s (%.2fx) · 做市累计 %s",
            0.08 * mac.bondMul, mac.bondMul, 0.05 * mac.loanMul, mac.loanMul, fmtMoney(S.mm.profit)), colors.lightBlue, colors.gray, W - 18)
        drawKeycap("tog_mm", W - 13, cy + 1, 11, S.mm.enabled and "做市:开" or "做市:关",
            S.mm.enabled and colors.lime or colors.brown, colors.lightGray, S.mm.enabled and colors.lime or nil)

        -- AI 对手基金敌意并购面板
        local ry = cy + 4
        drawText(2, ry, "▪ AI 基金敌意并购 (个人净值≥对手2.5x可收购，每家永久+$12/s分红并刷传奇基金)", colors.orange, colors.black, W - 4)
        local rbw = math.floor((W - 6) / 3)
        for i, rv in ipairs(S.rivals) do
            local rx = 2 + (i - 1) * (rbw + 1); local rw2 = (i == 3) and (W - rx) or rbw
            local rnw = getRivalNetWorth(rv)
            local cost = math.floor(rnw * 1.15)
            local canAcq = (nw >= rnw * 2.5) and (S.cash >= cost)
            drawCard(rx, ry + 1, rw2, 3, colors.gray, colors.black)
            drawText(rx + 2, ry + 1, rv.name .. " " .. fmtMoney(rnw), rv.col, colors.gray, rw2 - 9)
            local isCp = (S.copyRivalIdx == i)
            drawKeycap("copy_rv", rx + rw2 - 7, ry + 1, 6, isCp and "跟中" or "跟单", isCp and colors.cyan or colors.brown, colors.lightGray, isCp and colors.cyan or nil, i)
            drawText(rx + 2, ry + 2, nw >= rnw * 2.5 and ("收购价 " .. fmtMoney(cost)) or ("需净值 " .. fmtMoney(rnw * 2.5)),
                canAcq and colors.yellow or colors.brown, colors.gray, rw2 - 3)
            local bw2 = math.floor((rw2 - 5) / 2)
            drawKeycap("acq_rival",    rx + 2,         ry + 3, bw2, canAcq and "并购" or "未达标",
                canAcq and colors.yellow or colors.brown, colors.lightGray, canAcq and colors.orange or nil, i)
            drawKeycap("attack_rival", rx + 3 + bw2,   ry + 3, rw2 - bw2 - 5, (S.warCool or 0) > 0 and ("冷" .. math.ceil(S.warCool) .. "s") or "做空研报",
                (S.warCool or 0) > 0 and colors.brown or colors.pink, colors.lightGray, (S.warCool or 0) <= 0 and colors.red or nil, i)
        end

        -- 6 大成就 Buff 墙 (2x3)
        local ay = ry + 5
        if ay <= y + h - 2 then
            local unlocked = 0
            for _, a in ipairs(ACHIEVEMENTS) do if S.ach[a.id] then unlocked = unlocked + 1 end end
            drawText(2, ay, string.format("▪ 交易员勋章与永久 Buff (%d/%d 已解锁)", unlocked, #ACHIEVEMENTS), colors.yellow, colors.black)
            local aw = math.floor((W - 5) / 2)
            for idx, a in ipairs(ACHIEVEMENTS) do
                local ax = 2 + ((idx - 1) % 2) * (aw + 2)
                local rowY = ay + 1 + math.floor((idx - 1) / 2) * 2
                if rowY + 1 > y + h - 1 then break end
                local ok = S.ach[a.id] == true
                drawCard(ax, rowY, aw, 2, colors.gray, colors.black)
                drawText(ax + 2, rowY, (ok and "★ " or "○ ") .. a.name .. " · " .. a.buff, ok and colors.yellow or colors.brown, colors.gray, aw - 3)
                drawText(ax + 2, rowY + 1, a.desc, ok and colors.lightBlue or colors.brown, colors.gray, aw - 3)
            end
        end
        return
    end

    if isInst then
        drawText(55, curveY, "现" .. fmtMoney(S.cash), colors.brown, colors.black, W - 56)
        local cy = curveY + 2
        local remH = (y + h - 1) - cy + 1

        -- 卡片 1：SKY-5 云港综合指数 ETF
        local e = S.etf
        local ePnl = getEtfUnrealized()
        drawCard(2, cy, W - 2, 4, colors.gray, colors.black)
        drawText(4, cy, string.format("✦ 云港综合指数 ETF (SKY-5)   现点 %.2f (%s)   你的超额 Alpha %s", skyIdx, fmtPct(skyRet), fmtPct(alpha)), colors.cyan, colors.gray, W - 6)
        local eStat = (e.pos == 0) and "当前空仓 · 交易全市场5品种加权篮子，免去单品种踩雷"
            or string.format("持仓 %s%d 份 · 均价 %.1f · 浮盈 %s", e.pos > 0 and "多" or "空", math.abs(e.pos), e.avg, fmtMoney(ePnl))
        drawText(4, cy + 1, eStat, e.pos ~= 0 and (ePnl >= 0 and colors.lime or colors.red) or colors.lightBlue, colors.gray, W - 6)
        drawKeycap("etf_long",  4,  cy + 2, 14, "做多 SKY-5", colors.lime,  colors.lightGray, colors.lime)
        drawKeycap("etf_short", 20, cy + 2, 14, "做空 SKY-5", colors.red,   colors.lightGray, colors.red)
        drawKeycap("etf_close", 36, cy + 2, 14, "平仓 SKY-5", e.pos ~= 0 and colors.orange or colors.brown, colors.lightGray, e.pos ~= 0 and colors.orange or nil)

        -- 卡片 2：云港私募基金 (代客理财)
        local fy = cy + 5
        local f = S.fund
        local canFund = (myRank <= 2) or (nw >= 1200)
        drawCard(2, fy, W - 2, 4, colors.gray, colors.black)
        drawText(4, fy, string.format("✦ 云港私募基金 (代客理财)   托管规模 AUM %s   状态: %s", fmtMoney(f.aum), f.active and "运作中" or (canFund and "可发行" or "需前2名或净值≥$1.2K")),
            colors.yellow, colors.gray, W - 6)
        drawText(4, fy + 1, string.format("累计管理费 %s · 20%%业绩提成 %s · 高水位 %s (回撤>15%%触发赎回)", fmtMoney(f.fees), fmtMoney(f.carry), fmtMoney(f.hwm)),
            colors.lightBlue, colors.gray, W - 6)
        local raiseAmt = clamp(math.floor(nw * 0.5), 300, 8000)
        local canRaise = canFund and (f.aum < nw * 2.5)
        drawKeycap("fund_raise", 4,  fy + 2, 18, "募资 +" .. fmtMoney(raiseAmt), canRaise and colors.yellow or colors.brown, colors.lightGray, canRaise and colors.yellow or nil)
        drawKeycap("fund_close", 24, fy + 2, 16, "清盘退还AUM", f.aum > 0 and colors.white or colors.brown, colors.lightGray, f.aum > 0 and colors.orange or nil)

        -- 卡片 3：中央金库信贷 & 隔夜无风险国债 (左右并排)
        local by = fy + 5
        if by + 3 <= y + h - 1 then
            local hw = math.floor((W - 4) / 2)
            local loanAmt = clamp(math.floor(nw * 0.4), 200, 10000)
            local canLoan = (S.loan < nw * 1.2)
            drawCard(2, by, hw, 4, colors.gray, colors.black)
            drawText(4, by, "✦ 央库信贷 (息0.05%/s)", colors.red, colors.gray, hw - 3)
            drawText(4, by + 1, "已借 " .. fmtMoney(S.loan) .. " · 净值<1.15x强平", S.loan > 0 and colors.pink or colors.lightBlue, colors.gray, hw - 3)
            drawKeycap("loan_take",  4,  by + 2, math.floor((hw - 5) / 2), "借 " .. fmtMoney(loanAmt), canLoan and colors.white or colors.brown, colors.lightGray, canLoan and colors.orange or nil)
            drawKeycap("loan_repay", 4 + math.floor((hw - 5) / 2) + 1, by + 2, math.floor((hw - 5) / 2), "一键还清", S.loan > 0 and colors.lime or colors.brown, colors.lightGray, S.loan > 0 and colors.lime or nil)

            local rx = 2 + hw + 2; local rw2 = (W - 1) - rx + 1
            local bondAmt = clamp(math.floor(S.cash * 0.35), 50, 20000)
            drawCard(rx, by, rw2, 4, colors.gray, colors.black)
            drawText(rx + 2, by, "✦ 隔夜国债 (利0.08%/s)", colors.lime, colors.gray, rw2 - 3)
            drawText(rx + 2, by + 1, "持有 " .. fmtMoney(S.bond) .. " · 息" .. fmtMoney(S.bondYield), colors.lightBlue, colors.gray, rw2 - 3)
            drawKeycap("bond_buy",  rx + 2, by + 2, math.floor((rw2 - 5) / 2), "买 " .. fmtMoney(bondAmt), S.cash >= 50 and colors.lime or colors.brown, colors.lightGray, S.cash >= 50 and colors.lime or nil)
            drawKeycap("bond_sell", rx + 2 + math.floor((rw2 - 5) / 2) + 1, by + 2, math.floor((rw2 - 5) / 2), "全额赎回", S.bond > 0 and colors.white or colors.brown, colors.lightGray, S.bond > 0 and colors.cyan or nil)
        end
        return
    end

    drawText(55, curveY, "α" .. fmtPct(alpha), alpha >= 0 and colors.lime or colors.pink, colors.black, W - 68)
    drawKeycap("tog_rivals", W - 12, curveY, 11, S.showRivals and "对手线:开" or "对手线:关",
        S.showRivals and colors.cyan or colors.brown, colors.gray, S.showRivals and colors.cyan or nil)

    local plotY = curveY + 1; local plotH = math.max(6, (y + h - 5) - plotY)
    local axisW = 9; local plotW = math.max(20, W - axisW - 3); local axisX = W - axisW

    if not eqCanvas or eqCanvas.cw ~= plotW or eqCanvas.ch ~= plotH then
        eqCanvas = SubCanvas.new(plotW, plotH, colors.black)
    end
    local cv = eqCanvas; cv:clear(colors.black)

    local minE, maxE = S.initCash, S.initCash
    for _, v in ipairs(S.equityHist) do if v < minE then minE = v end; if v > maxE then maxE = v end end
    if S.showRivals then
        for _, rv in ipairs(S.rivals) do
            for _, v in ipairs(rv.hist) do if v < minE then minE = v end; if v > maxE then maxE = v end end
        end
    end
    local pad = math.max((maxE - minE) * 0.14, 40)
    minE = math.max(0, minE - pad); maxE = maxE + pad
    local span = math.max(1, maxE - minE)
    local function eqToPy(v) return clamp(math.floor(((maxE - v) / span) * (cv.ph - 1) + 1.5), 1, cv.ph) end

    local baseY = eqToPy(S.initCash)
    for gx = 1, cv.pw, 3 do cv:set(gx, baseY, colors.gray) end

    -- 先画 3 条 AI 对手曲线
    if S.showRivals then
        for _, rv in ipairs(S.rivals) do
            local n = #rv.hist; local px0, py0 = nil, nil
            for i = 1, n do
                local sx = (n > 1) and math.floor(((i - 1) / (n - 1)) * (cv.pw - 1) + 1) or 1
                local sy = eqToPy(rv.hist[i])
                if px0 then cv:line(px0, py0, sx, sy, rv.col) else cv:set(sx, sy, rv.col) end
                px0, py0 = sx, sy
            end
        end
    end
    -- 最后画玩家主净值线 (带底部抖动微光面积)
    local hist = S.equityHist; local n = #hist; local px0, py0 = nil, nil
    for i = 1, n do
        local sx = (n > 1) and math.floor(((i - 1) / (n - 1)) * (cv.pw - 1) + 1) or 1
        local sy = eqToPy(hist[i])
        local isGain = hist[i] >= S.initCash
        local col = isGain and colors.lime or colors.red
        local glow = isGain and colors.green or colors.brown
        for fy = sy + 2, cv.ph do
            if ((sx + fy) % 3 == 0) then cv:set(sx, fy, glow) end
        end
        if px0 then cv:line(px0, py0, sx, sy, col) else cv:set(sx, sy, col) end
        px0, py0 = sx, sy
    end
    cv:render(2, plotY)

    for r = plotY, plotY + plotH - 1 do
        if (r - plotY) % 3 == 0 or r == plotY + plotH - 1 then
            drawText(axisX, r, fmtMoney(maxE - ((r - plotY) / math.max(1, plotH - 1)) * span), colors.lightBlue, colors.black, axisW, "right")
        end
    end

    -- 底部：AI 竞速实时排行榜 + 分品种累计盈亏
    local rankY = plotY + plotH + 1
    drawHLine(2, rankY - 1, W - 2, colors.gray, colors.black, false)
    local rw = math.floor((W - 2) / 4)
    for i, item in ipairs(ranking) do
        local rx = 2 + (i - 1) * rw
        drawText(rx, rankY, string.format("#%d %s %s", i, item.name, fmtMoney(item.nw)), item.col, colors.black, rw - 1)
    end

    local footY = rankY + 2
    local bw = math.floor((W - 2) / #COMMODITIES)
    for i, c in ipairs(COMMODITIES) do
        local bx = 2 + (i - 1) * bw; local cw = (i == #COMMODITIES) and (W - bx) or (bw - 1)
        local m = S.market[i]; local tot = m.realized + getUnrealizedPnL(m)
        drawCard(bx, footY, cw, 2, colors.gray, colors.black)
        drawText(bx + 2, footY, c.name, colors.lightBlue, colors.gray, cw - 4)
        drawText(bx + 2, footY + 1, fmtMoney(tot), tot >= 0 and colors.lime or colors.red, colors.gray, cw - 4)
    end
end

-- ============================================================
-- [15. 工业屏保 & 副屏独立渲染 (双显示器分工)]
-- ============================================================
local ssFullCv = nil
local ssPeakH = {}

local function utf8Chars(s)
    local t = {}
    for ch in string.gmatch(s, "[%z\1-\127\194-\244][\128-\191]*") do
        t[#t + 1] = ch
    end
    return t
end

-- 高清像素圆形仪表绘制器 (支持航空深灰/飞艇黄铜两种截然不同的表盘风格)
local function drawAnalogDial(cv, cx, cy, r, frac, rimCol, faceCol, needleCol, redZone)
    local steps = math.max(24, math.floor(r * 4))
    -- 填充表盘底色
    for dy = -r + 1, r - 1 do
        local span = math.floor(math.sqrt(math.max(0, r * r - dy * dy)))
        cv:rect(cx - span, cy + dy, span * 2 + 1, 1, faceCol)
    end
    -- 外圈表框与红区刻度
    for a = 0, steps - 1 do
        local ang = a * (6.28318 / steps)
        local px = math.floor(cx + math.cos(ang) * r + 0.5)
        local py = math.floor(cy + math.sin(ang) * r + 0.5)
        local col = rimCol
        if redZone and ang > 0.1 and ang < 1.1 then col = colors.red end
        cv:set(px, py, col)
    end
    -- 4 个主刻度点
    for _, deg in ipairs({ 2.35, 3.92, 5.50, 0.78 }) do
        local tx = math.floor(cx + math.cos(deg) * (r - 2) + 0.5)
        local ty = math.floor(cy + math.sin(deg) * (r - 2) + 0.5)
        cv:set(tx, ty, colors.lightGray)
    end
    -- 旋转指针 (左下 135° -> 右下 405°, 跨度 270°)
    local f = clamp(frac or 0.5, 0, 1)
    local nAng = 2.356 + f * 4.712
    local nx = math.floor(cx + math.cos(nAng) * (r - 2) + 0.5)
    local ny = math.floor(cy + math.sin(nAng) * (r - 2) + 0.5)
    cv:line(cx, cy, nx, ny, needleCol)
    cv:set(cx, cy, colors.white)
end

-- 航空地平姿态仪 (蓝天/褐地倾角滚转 + 橙色机翼准星)
local function drawHorizonDial(cv, cx, cy, r, roll)
    for dy = -r + 1, r - 1 do
        local span = math.floor(math.sqrt(math.max(0, r * r - dy * dy)))
        for dx = -span, span do
            local hLine = math.floor(dx * math.sin(roll) * 0.65)
            local col = (dy < hLine) and colors.blue or colors.brown
            if dy == hLine then col = colors.white end
            cv:set(cx + dx, cy + dy, col)
        end
    end
    for a = 0, 31 do
        local ang = a * (6.28318 / 32)
        cv:set(math.floor(cx + math.cos(ang) * r + 0.5), math.floor(cy + math.sin(ang) * r + 0.5), colors.lightGray)
    end
    cv:rect(cx - 3, cy, 2, 1, colors.orange)
    cv:rect(cx + 2, cy, 2, 1, colors.orange)
    cv:set(cx, cy, colors.yellow)
end

-- 竖直玻璃液柱/温度管表 (飞艇压舱水箱/蒸汽缸温专用)
local function drawTubeGauge(cv, x, y, w, h, frac, liquidCol, frameCol)
    cv:rect(x, y, w, h, frameCol)
    cv:rect(x + 1, y + 1, math.max(1, w - 2), math.max(1, h - 2), colors.black)
    local fillH = clamp(math.floor((h - 2) * clamp(frac or 0.5, 0, 1) + 0.5), 1, h - 2)
    cv:rect(x + 1, y + h - 1 - fillH, math.max(1, w - 2), fillH, liquidCol)
    cv:set(x + 1, y + h - 1 - fillH, colors.white)
end

function renderScreensaver()
    useTarget(buf, W, H)
    HITBOXES = {}
    buf.setVisible(false)
    buf.setBackgroundColor(colors.black); buf.clear()

    local t = S.simTime or 0
    local nw = getNetWorth()
    local ret = ((nw - S.initCash) / math.max(1, S.initCash)) * 100
    local _, myRank = getRanking()

    -- 3 个全屏高清展板轮播：股票 19 秒 (原12s+7s)，雷达仪表 12 秒，卡带频谱 12 秒 (已去除飞行巡航页)
    local DUR_STOCK, DUR_RADAR, DUR_DECK = 19.0, 12.0, 12.0
    local CYCLE = DUR_STOCK + DUR_RADAR + DUR_DECK
    local ct = t % CYCLE
    local slideIdx, slideProg = 1, 0
    if ct < DUR_STOCK then
        slideIdx = 1; slideProg = ct / DUR_STOCK
    elseif ct < (DUR_STOCK + DUR_RADAR) then
        slideIdx = 2; slideProg = (ct - DUR_STOCK) / DUR_RADAR
    else
        slideIdx = 3; slideProg = (ct - DUR_STOCK - DUR_RADAR) / DUR_DECK
    end

    local curId = (S.worldMap and S.worldMap.curNode) or 1
    local curN = (SKY.MAP_NODES and SKY.MAP_NODES[curId]) or { id = 1, name = "莫奈云港", short = "云港", x = 140, y = 100, role = "capital" }
    local wdx, wdy, windDir, regWth = 1, 0, "西风", "晴朗"
    if SKY.getRegionWind then wdx, wdy, windDir, regWth = SKY.getRegionWind(curN.x or 140, curN.y or 100) end
    local hullIdx = (S.flagship and S.flagship.hullIdx) or 1
    local curHull = (SKY.HULLS and SKY.HULLS[hullIdx]) or { name = "云港旗舰", short = "旗舰", kind = "飞艇", interior = "wooden_helm", fuelMax = 60, speed = 1.0 }
    local isAirship = (curHull.kind ~= "飞机")

    -- ============================================================
    -- [顶栏] 极简 1 行 3 页轮播指示条 + 轻触唤醒
    -- ============================================================
    fillRect(1, 1, W, 1, colors.gray)
    local titles = { "1·股票走势(19s)", "2·雷达与仪表群", "3·卡带频谱" }
    drawText(2, 1, "▪ 待机展板", colors.orange, colors.gray)
    local tx = 14
    for i = 1, 3 do
        local act = (i == slideIdx)
        local lbl = (act and "●" or "○") .. titles[i]
        drawText(tx, 1, lbl, act and colors.white or colors.lightGray, act and colors.orange or colors.gray)
        tx = tx + utf8Width(lbl) + 2
    end
    drawText(W - 14, 1, "轻触任意处唤醒", colors.brown, colors.gray, 14, "right")

    local bodyY = 2
    local bodyH = math.max(12, H - 2)

    -- ============================================================
    -- SLIDE 1 (19s): 全屏高清股票走势大屏 (双均线 + 抖动填充 + 成交量柱)
    -- ============================================================
    if slideIdx == 1 then
        local numC = math.max(1, #COMMODITIES)
        local focusIdx = (math.floor(ct / 3.8) % numC) + 1
        local fm = S.market[focusIdx]
        local fc = COMMODITIES[focusIdx]
        local fPct = (fm.price - fm.openP) / math.max(0.01, fm.openP) * 100
        local isUp = (fPct >= 0)
        local lineCol = isUp and colors.lime or colors.red
        local fillCol = isUp and colors.green or colors.brown

        local tabW = math.floor(W / numC)
        for i, c in ipairs(COMMODITIES) do
            local bx = 1 + (i - 1) * tabW
            local bw = (i == numC) and (W - bx + 1) or (tabW - 1)
            local m = S.market[i]
            local pct = (m.price - m.openP) / math.max(0.01, m.openP) * 100
            local act = (i == focusIdx)
            local bg = act and colors.lightGray or colors.gray
            drawCard(bx, bodyY, bw, 2, bg, colors.black)
            drawText(bx + 2, bodyY, (act and "▸" or "") .. c.name, act and colors.yellow or colors.lightBlue, bg, bw - 4)
            drawText(bx + 2, bodyY + 1, fmtPrice(m.price) .. " " .. fmtPct(pct), pct >= 0 and colors.lime or colors.red, bg, bw - 4)
        end

        local hdrY = bodyY + 2
        fillRect(1, hdrY, W, 1, colors.gray)
        drawText(2, hdrY, string.format("★ %s 高清实时走势 (MA5黄 / MA15青 / 成交量柱)", fc.name), colors.orange, colors.gray, W - 28)
        drawText(W - 25, hdrY, string.format("现价 %s  %s", fmtPrice(fm.price), fmtPct(fPct)), lineCol, colors.gray, 24, "right")

        local chartY = hdrY + 1
        local chartH = math.max(8, bodyH - 3)
        local axisW = 10
        local chartW = math.max(20, W - axisW)
        local cpw, cph = chartW * 2, chartH * 3
        if not ssFullCv or ssFullCv.pw ~= cpw or ssFullCv.ph ~= cph then
            ssFullCv = SubCanvas.new(chartW, chartH, colors.black)
        end
        ssFullCv:clear(colors.black)

        local rawC = fm.candles or {}
        local maxPts = clamp(math.floor(cpw / 2), 24, 72)
        local sIdx = math.max(1, #rawC - maxPts + 1)
        local pts, vols = {}, {}
        local minP, maxP, maxV = fm.price, fm.price, 1
        for i = sIdx, #rawC do
            local cnd = rawC[i]
            local p = cnd.c or fm.price
            pts[#pts + 1] = p
            vols[#vols + 1] = cnd.v or 1
            if p < minP then minP = p end
            if p > maxP then maxP = p end
            if (cnd.v or 1) > maxV then maxV = cnd.v end
        end
        pts[#pts + 1] = fm.price
        vols[#vols + 1] = vols[#vols] or 1
        if fm.openP < minP then minP = fm.openP end
        if fm.openP > maxP then maxP = fm.openP end
        local span = math.max(0.01, maxP - minP)
        minP, maxP = minP - span * 0.10, maxP + span * 0.10

        local plotTop, plotBot = 3, math.max(10, cph - 10)
        local function pToY(p)
            local r = clamp((p - minP) / math.max(0.0001, maxP - minP), 0, 1)
            return math.floor(plotBot - r * (plotBot - plotTop) + 0.5)
        end

        for g = 0, 3 do
            local gy = math.floor(plotTop + (plotBot - plotTop) * (g / 3) + 0.5)
            for gx = 2, cpw - 2, 5 do ssFullCv:set(gx, gy, colors.gray) end
        end
        local openY = pToY(fm.openP)
        for gx = 1, cpw, 3 do ssFullCv:set(gx, openY, colors.lightGray) end

        local nPts = #pts
        if nPts >= 2 then
            local px0, py0, m5x0, m5y0, m15x0, m15y0 = nil, nil, nil, nil, nil, nil
            for i = 1, nPts do
                local px = math.floor(2 + (i - 1) * (cpw - 5) / math.max(1, nPts - 1) + 0.5)
                local py = pToY(pts[i])

                local vh = math.max(1, math.floor((vols[i] / maxV) * 8 + 0.5))
                local vc = (i > 1 and pts[i] >= pts[i - 1]) and colors.green or colors.brown
                ssFullCv:rect(px, cph - vh, 2, vh, vc)

                if py < plotBot then
                    for fy = py + 1, plotBot do
                        if ((px + fy) % 2 == 0) then ssFullCv:set(px, fy, fillCol) end
                    end
                end

                local s15, c15 = 0, 0
                for j = math.max(1, i - 14), i do s15 = s15 + pts[j]; c15 = c15 + 1 end
                local m15y = pToY(s15 / math.max(1, c15))
                if m15x0 then ssFullCv:line(m15x0, m15y0, px, m15y, colors.cyan) end
                m15x0, m15y0 = px, m15y

                local s5, c5 = 0, 0
                for j = math.max(1, i - 4), i do s5 = s5 + pts[j]; c5 = c5 + 1 end
                local m5y = pToY(s5 / math.max(1, c5))
                if m5x0 then ssFullCv:line(m5x0, m5y0, px, m5y, colors.yellow) end
                m5x0, m5y0 = px, m5y

                if px0 then
                    ssFullCv:line(px0, py0, px, py, lineCol)
                    ssFullCv:line(px0, clamp(py0 + 1, 1, cph), px, clamp(py + 1, 1, cph), lineCol)
                end
                px0, py0 = px, py
            end
            if px0 and py0 then
                local blink = (math.floor(t * 4) % 2 == 0)
                ssFullCv:rect(clamp(px0 - 2, 1, cpw - 3), clamp(py0 - 2, 1, cph - 3), 5, 5, fillCol)
                ssFullCv:rect(clamp(px0 - 1, 1, cpw - 1), clamp(py0 - 1, 1, cph - 1), 3, 3, lineCol)
                ssFullCv:set(px0, py0, blink and colors.white or colors.yellow)
            end
        end

        ssFullCv:rect(1, cph, math.floor(cpw * slideProg), 1, colors.orange)
        ssFullCv:render(1, chartY)

        local axX = chartW + 1
        drawText(axX, chartY, "HI " .. fmtPrice(maxP), colors.lightGray, colors.black, axisW, "right")
        drawText(axX, chartY + math.floor(chartH * 0.25), fmtPrice(minP + (maxP - minP) * 0.75), colors.gray, colors.black, axisW, "right")
        drawText(axX, chartY + math.floor(chartH * 0.50), "▸" .. fmtPrice(fm.price), lineCol, colors.black, axisW, "right")
        drawText(axX, chartY + math.floor(chartH * 0.75), fmtPrice(minP + (maxP - minP) * 0.25), colors.gray, colors.black, axisW, "right")
        drawText(axX, chartY + chartH - 1, "LO " .. fmtPrice(minP), colors.brown, colors.black, axisW, "right")

    -- ============================================================
    -- SLIDE 2 (12s): 左半全高 ATC 雷达 + 右半「多表盘实体仪表墙」(飞机/飞艇截然不同风格!)
    -- ============================================================
    elseif slideIdx == 2 then
        local pw, ph = W * 2, bodyH * 3
        if not ssFullCv or ssFullCv.pw ~= pw or ssFullCv.ph ~= ph then
            ssFullCv = SubCanvas.new(W, bodyH, colors.black)
        end
        ssFullCv:clear(colors.black)

        local splitChar = math.floor(W * 0.48)
        local splitPx = splitChar * 2

        -- 左侧：超大高清圆盘 ATC 空域扫描雷达
        local rcx = math.floor(splitPx * 0.5)
        local rcy = math.floor(ph * 0.5)
        local radR = math.max(12, math.min(rcx - 4, rcy - 4))

        for _, frac in ipairs({ 0.28, 0.54, 0.78, 1.0 }) do
            local rr = radR * frac
            local steps = math.max(36, math.floor(rr * 3))
            for a = 0, steps - 1 do
                local ang = a * (6.28318 / steps)
                if frac == 1.0 or (a % 2 == 0) then
                    ssFullCv:set(math.floor(rcx + math.cos(ang) * rr + 0.5), math.floor(rcy + math.sin(ang) * rr + 0.5),
                        frac == 1.0 and colors.cyan or colors.gray)
                end
            end
        end
        for d = -radR + 1, radR - 1, 2 do
            ssFullCv:set(rcx + d, rcy, colors.gray)
            ssFullCv:set(rcx, rcy + d, colors.gray)
        end

        local sweep = (t * 1.7) % 6.28318
        for tr = 7, 0, -1 do
            local a = sweep - tr * 0.085
            local col = (tr == 0) and colors.white or ((tr <= 2) and colors.lime or ((tr <= 5) and colors.green or colors.blue))
            ssFullCv:line(rcx, rcy, math.floor(rcx + math.cos(a) * (radR - 1) + 0.5), math.floor(rcy + math.sin(a) * (radR - 1) + 0.5), col)
        end

        local labeled = {}
        if SKY.MAP_NODES then
            for _, nd in ipairs(SKY.MAP_NODES) do
                if nd.id ~= curN.id then
                    local dx = (nd.x - (curN.x or 140)) * (radR / 78)
                    local dy = (nd.y - (curN.y or 100)) * (radR / 78)
                    local dist = math.sqrt(dx * dx + dy * dy)
                    if dist <= radR - 2 and dist >= 3 then
                        local bx, by = math.floor(rcx + dx + 0.5), math.floor(rcy + dy + 0.5)
                        local diff = (sweep - math.atan2(dy, dx)) % 6.28318
                        local bCol = (diff < 0.65) and colors.white or ((diff < 1.9) and colors.lime or colors.green)
                        ssFullCv:rect(bx, by, (nd.role == "capital" or nd.role == "trade") and 2 or 1, 1, bCol)
                        if #labeled < 4 and diff < 2.2 and (nd.role == "capital" or nd.role == "trade") then
                            labeled[#labeled + 1] = { cx = math.floor((bx + 2) / 2), cy = bodyY + math.floor((by - 1) / 3), name = nd.short or nd.name, col = bCol }
                        end
                    end
                end
            end
        end
        ssFullCv:rect(rcx - 1, rcy - 1, 3, 3, colors.orange)
        ssFullCv:set(rcx, rcy, colors.yellow)

        -- 中央分隔线
        ssFullCv:rect(splitPx, 1, 1, ph, colors.gray)

        -- 右侧：根据 飞机 vs 飞艇 渲染截然不同的「超多表盘实体仪表墙」!
        local rx0 = splitPx + 3
        local rw = pw - rx0 - 1
        local fuel = (S.shipSys and S.shipSys.fuel) or 30
        local maxF = curHull.fuelMax or 60
        local fuelFrac = clamp(fuel / math.max(1, maxF), 0, 1)
        local hpFrac = clamp(((S.shipSys and S.shipSys.hullHP) or 100) / 100, 0, 1)
        local engFrac = clamp(((S.shipSys and S.shipSys.engHP) or 100) / 100, 0, 1)
        local alt = (S.shipSys and S.shipSys.alt) or 1200
        local altFrac = clamp(alt / 2800, 0, 1)
        local spdFrac = clamp((curHull.speed or 1.0) / 2.5 + math.sin(t * 1.1) * 0.04, 0.1, 0.96)
        local dialLabels = {}

        if not isAirship then
            -- ========================================================
            -- 【风格 A · 航空飞机六联冷钢仪表墙】(6个圆形航空表 + 2个底排油温/转速条)
            -- ========================================================
            local panelBg = colors.gray
            ssFullCv:rect(rx0, 6, rw, ph - 8, panelBg)
            ssFullCv:rect(rx0 + 1, 7, rw - 2, ph - 10, colors.black)
            local cols, rows = 3, 2
            local cellW = math.floor((rw - 4) / cols)
            local cellH = math.floor((ph - 22) / rows)
            local dr = clamp(math.floor(math.min(cellW, cellH) * 0.42), 5, 11)

            local planeGauges = {
                { tag = "IAS", kind = "dial",    val = spdFrac,                                     col = colors.cyan,   red = true  },
                { tag = "ATT", kind = "horizon", val = math.sin(t * 0.9) * 0.42 },
                { tag = "ALT", kind = "dial",    val = altFrac,                                     col = colors.white,  red = false },
                { tag = "HDG", kind = "dial",    val = ((t * 0.05) % 1),                            col = colors.orange, red = false },
                { tag = "VSI", kind = "dial",    val = 0.5 + math.sin(t * 1.4) * 0.22,              col = colors.lime,   red = false },
                { tag = "RPM", kind = "dial",    val = clamp(0.45 + engFrac * 0.42 + math.sin(t * 4) * 0.03, 0, 1), col = colors.yellow, red = true  },
            }
            for idx, g in ipairs(planeGauges) do
                local gc = (idx - 1) % cols
                local gr = math.floor((idx - 1) / cols)
                local dcx = rx0 + 2 + math.floor(cellW * (gc + 0.5))
                local dcy = 9 + math.floor(cellH * (gr + 0.5))
                if g.kind == "horizon" then
                    drawHorizonDial(ssFullCv, dcx, dcy, dr, g.val)
                else
                    drawAnalogDial(ssFullCv, dcx, dcy, dr, g.val, colors.lightGray, colors.gray, g.col, g.red)
                end
                dialLabels[#dialLabels + 1] = { cx = math.floor((dcx - 3) / 2), cy = bodyY + math.floor((dcy + dr + 1) / 3), txt = g.tag, col = g.col or colors.lightBlue }
            end

            -- 底部双条形航电油量与机温表
            local barY = ph - 9
            local bw2 = math.floor((rw - 8) / 2)
            ssFullCv:rect(rx0 + 2, barY, bw2, 3, colors.gray)
            ssFullCv:rect(rx0 + 2, barY, math.max(1, math.floor(bw2 * fuelFrac)), 3, colors.orange)
            ssFullCv:rect(rx0 + 5 + bw2, barY, bw2, 3, colors.gray)
            ssFullCv:rect(rx0 + 5 + bw2, barY, math.max(1, math.floor(bw2 * hpFrac)), 3, colors.lime)
            dialLabels[#dialLabels + 1] = { cx = math.floor((rx0 + 2) / 2), cy = bodyY + math.floor((barY - 3) / 3), txt = string.format("FUEL %d%%", math.floor(fuelFrac * 100)), col = colors.orange }
            dialLabels[#dialLabels + 1] = { cx = math.floor((rx0 + 5 + bw2) / 2), cy = bodyY + math.floor((barY - 3) / 3), txt = string.format("HULL %d%%", math.floor(hpFrac * 100)), col = colors.lime }
        else
            -- ========================================================
            -- 【风格 B · 飞艇蒸汽黄铜锅炉仪表墙】(完全不同风格：黄铜大表+液柱管+水平泡+车钟!)
            -- ========================================================
            local brassRim = (curHull.interior == "iron_warship") and colors.orange or colors.magenta
            local isRoyal = (curHull.interior == "royal_zep" or curHull.interior == "iron_warship")
            -- 暖铜木饰背板 + 四角铆钉
            ssFullCv:rect(rx0, 6, rw, ph - 8, colors.brown)
            ssFullCv:rect(rx0 + 2, 8, rw - 4, ph - 12, colors.black)
            ssFullCv:set(rx0 + 1, 7, colors.yellow); ssFullCv:set(rx0 + rw - 2, 7, colors.yellow)
            ssFullCv:set(rx0 + 1, ph - 4, colors.yellow); ssFullCv:set(rx0 + rw - 2, ph - 4, colors.yellow)

            -- 上排：2 个超大黄铜主压表 (主气囊升力 PSI + 蒸汽锅炉膛压 BAR) + 右侧 2 根竖直玻璃液柱管 (压舱水 + 燃油)
            local bigR = clamp(math.floor(math.min(rw * 0.16, ph * 0.18)), 7, 13)
            local yTop = 10 + bigR
            local c1x = rx0 + 4 + bigR
            local c2x = c1x + bigR * 2 + 5
            local liftVal = clamp(0.62 + altFrac * 0.25 + math.sin(t * 1.2) * 0.05, 0.1, 0.96)
            local boilerVal = clamp(0.48 + engFrac * 0.38 + math.sin(t * 3.1) * 0.06, 0.1, 0.98)
            drawAnalogDial(ssFullCv, c1x, yTop, bigR, liftVal, brassRim, colors.gray, colors.cyan, false)
            drawAnalogDial(ssFullCv, c2x, yTop, bigR, boilerVal, brassRim, colors.gray, colors.orange, true)
            dialLabels[#dialLabels + 1] = { cx = math.floor((c1x - 4) / 2), cy = bodyY + math.floor((yTop + bigR + 1) / 3), txt = "LIFT", col = colors.cyan }
            dialLabels[#dialLabels + 1] = { cx = math.floor((c2x - 4) / 2), cy = bodyY + math.floor((yTop + bigR + 1) / 3), txt = "STEAM", col = colors.orange }

            -- 右侧双玻璃液柱管 (压舱水箱 & 燃油管)
            local tubeX = c2x + bigR + 5
            local tubeH = math.max(14, bigR * 2 + 2)
            if tubeX + 12 < rx0 + rw - 2 then
                drawTubeGauge(ssFullCv, tubeX, 9, 5, tubeH, 0.55 + math.sin(t * 1.5) * 0.14, colors.cyan, brassRim)
                drawTubeGauge(ssFullCv, tubeX + 7, 9, 5, tubeH, fuelFrac, colors.yellow, brassRim)
                dialLabels[#dialLabels + 1] = { cx = math.floor(tubeX / 2), cy = bodyY + math.floor((9 + tubeH + 1) / 3), txt = "W/F", col = colors.yellow }
            end

            -- 下排：3 个精巧黄铜副表 (气囊纯度 GAS / 引擎传令车钟 TEL / 船体气压 HULL)
            local smR = clamp(math.floor(bigR * 0.72), 5, 9)
            local yBot = math.min(ph - smR - 11, yTop + bigR + smR + 9)
            local subW = math.floor((rw - 6) / 3)
            local subG = {
                { tag = "GAS",  val = clamp(0.72 + math.sin(t * 0.7) * 0.08, 0, 1), col = colors.lime,   red = false },
                { tag = "TELE", val = spdFrac,                                      col = colors.yellow, red = true  },
                { tag = isRoyal and "ARM" or "HULL", val = hpFrac,                  col = isRoyal and colors.red or colors.lightBlue, red = isRoyal },
            }
            for idx, sg in ipairs(subG) do
                local sx = rx0 + 3 + math.floor(subW * (idx - 0.5))
                drawAnalogDial(ssFullCv, sx, yBot, smR, sg.val, brassRim, colors.gray, sg.col, sg.red)
                dialLabels[#dialLabels + 1] = { cx = math.floor((sx - 3) / 2), cy = bodyY + math.floor((yBot + smR + 1) / 3), txt = sg.tag, col = sg.col }
            end

            -- 最底部：飞艇纵倾水平气泡管 (Spirit Level Trim Bubble!)
            local trimY = ph - 7
            local trimW = rw - 10
            ssFullCv:rect(rx0 + 5, trimY, trimW, 3, colors.gray)
            ssFullCv:rect(rx0 + 6, trimY + 1, trimW - 2, 1, colors.green)
            local bubX = rx0 + 6 + math.floor((trimW - 6) * (0.5 + math.sin(t * 1.3) * 0.28))
            ssFullCv:rect(bubX, trimY + 1, 4, 1, colors.lime)
            ssFullCv:set(rx0 + 5 + math.floor(trimW / 2), trimY, colors.orange)
        end

        ssFullCv:rect(1, ph, math.floor(pw * slideProg), 1, colors.orange)
        ssFullCv:render(1, bodyY)

        -- 叠加雷达罗盘文字、空港短名 & 右侧仪表总标题/表盘刻字
        drawText(math.floor(splitChar / 2), bodyY, "N", colors.cyan, colors.black)
        drawText(math.floor(splitChar / 2), bodyY + bodyH - 1, "S", colors.cyan, colors.black)
        drawText(2, bodyY + math.floor(bodyH / 2), "W", colors.cyan, colors.black)
        drawText(splitChar - 1, bodyY + math.floor(bodyH / 2), "E", colors.cyan, colors.black)
        for _, lb in ipairs(labeled) do
            if lb.cx > 2 and lb.cx < splitChar - 5 and lb.cy > bodyY and lb.cy < bodyY + bodyH - 1 then
                drawText(lb.cx, lb.cy, lb.name, lb.col, colors.black, 6)
            end
        end

        local panelHdr = isAirship
            and string.format("▪ 蒸汽黄铜表墙 · %s", curHull.short or curHull.name)
            or  string.format("▪ 航空六联仪表 · %s", curHull.short or curHull.name)
        drawText(splitChar + 2, bodyY, panelHdr, isAirship and colors.orange or colors.cyan, colors.black, W - splitChar - 3)
        for _, dl in ipairs(dialLabels) do
            if dl.cx > splitChar + 1 and dl.cx < W - 3 and dl.cy > bodyY and dl.cy < bodyY + bodyH then
                drawText(dl.cx, dl.cy, dl.txt, dl.col, colors.black, 10)
            end
        end

    -- ============================================================
    -- SLIDE 3 (12s): 全屏高清 Braun 卡带机 + 24 段实时音频频谱仪
    -- ============================================================
    else
        local pw, ph = W * 2, bodyH * 3
        if not ssFullCv or ssFullCv.pw ~= pw or ssFullCv.ph ~= ph then
            ssFullCv = SubCanvas.new(W, bodyH, colors.black)
        end
        ssFullCv:clear(colors.black)

        local curTape = (SKY.TAPES and SKY.TAPES[S.tapeIdx or 1]) or { name = "落日公路" }
        local playing = (S.music and S.music.enabled) or S.tapePlaying

        local cassW = clamp(math.floor(pw * 0.64), 48, 116)
        local cassH = clamp(math.floor(ph * 0.48), 22, 46)
        local cx0 = math.floor((pw - cassW) / 2)
        local cy0 = 4

        ssFullCv:rect(cx0, cy0, cassW, cassH, colors.gray)
        ssFullCv:rect(cx0 + 2, cy0 + 2, cassW - 4, cassH - 4, colors.black)
        ssFullCv:set(cx0 + 2, cy0 + 2, colors.lightGray)
        ssFullCv:set(cx0 + cassW - 3, cy0 + 2, colors.lightGray)
        ssFullCv:set(cx0 + 2, cy0 + cassH - 3, colors.lightGray)
        ssFullCv:set(cx0 + cassW - 3, cy0 + cassH - 3, colors.lightGray)

        local lblH = math.max(5, math.floor(cassH * 0.24))
        ssFullCv:rect(cx0 + 5, cy0 + 4, cassW - 10, lblH, colors.orange)
        ssFullCv:rect(cx0 + 5, cy0 + 4 + lblH, cassW - 10, 2, colors.white)

        local winY = cy0 + 6 + lblH + 2
        local winH = math.max(10, cassH - lblH - 13)
        ssFullCv:rect(cx0 + 9, winY, cassW - 18, winH, colors.gray)
        ssFullCv:rect(cx0 + 11, winY + 2, cassW - 22, winH - 4, colors.black)

        local r1x = cx0 + math.floor(cassW * 0.30)
        local r2x = cx0 + math.floor(cassW * 0.70)
        local rcy2 = winY + math.floor(winH * 0.5)
        local hubR = clamp(math.floor(winH * 0.36), 4, 8)
        local spinAng = playing and (t * 4.5) or (t * 0.35)

        ssFullCv:rect(r1x + hubR, rcy2 - 1, math.max(2, (r2x - hubR) - (r1x + hubR)), 2, colors.brown)
        ssFullCv:rect(r1x + hubR, rcy2, math.max(2, (r2x - hubR) - (r1x + hubR)), 1, colors.orange)

        for idx, rx in ipairs({ r1x, r2x }) do
            local tapeR = hubR + ((idx == 1) and 3 or 2)
            for a = 0, 23 do
                local ang = a * (6.28318 / 24)
                ssFullCv:set(math.floor(rx + math.cos(ang) * tapeR + 0.5), math.floor(rcy2 + math.sin(ang) * tapeR + 0.5), colors.brown)
                ssFullCv:set(math.floor(rx + math.cos(ang) * hubR + 0.5), math.floor(rcy2 + math.sin(ang) * hubR + 0.5), colors.white)
            end
            for s = 0, 5 do
                local ang = spinAng + s * (6.28318 / 6)
                ssFullCv:line(rx, rcy2, math.floor(rx + math.cos(ang) * (hubR - 1) + 0.5), math.floor(rcy2 + math.sin(ang) * (hubR - 1) + 0.5), (s % 2 == 0) and colors.orange or colors.lightGray)
            end
            ssFullCv:rect(rx - 1, rcy2 - 1, 3, 3, colors.black)
            ssFullCv:set(rx, rcy2, playing and colors.lime or colors.gray)
        end

        local eqTop = cy0 + cassH + 5
        local eqBot = ph - 3
        local eqSpanH = math.max(8, eqBot - eqTop)
        local bands = clamp(math.floor((pw - 10) / 5), 14, 28)
        local eqStartX = math.floor((pw - (bands * 5 - 1)) / 2)
        local stepSeed = (S.music and S.music.stepIdx) or 1

        for b = 1, bands do
            local bx = eqStartX + (b - 1) * 5
            local w1 = 0.5 + 0.5 * math.sin(t * (3.1 + b * 0.38) + b * 0.9 + stepSeed * 0.65)
            local w2 = 0.5 + 0.5 * math.cos(t * (5.3 - b * 0.16) + b * 0.6)
            local amp = playing and (0.16 + 0.84 * (w1 * 0.62 + w2 * 0.38)) or (0.12 + 0.18 * w1)
            local bh = clamp(math.floor(amp * (eqSpanH - 2) + 0.5), 2, eqSpanH - 1)
            local prevPk = ssPeakH[b] or bh
            local pk = (bh >= prevPk) and bh or math.max(bh, prevPk - 0.32)
            ssPeakH[b] = pk
            for yOff = 0, bh - 1 do
                local py = eqBot - yOff
                local r = yOff / math.max(1, eqSpanH)
                local col = (r > 0.78) and colors.yellow or ((r > 0.46) and colors.cyan or ((r > 0.18) and colors.lime or colors.green))
                if (yOff % 3) ~= 2 then ssFullCv:rect(bx, py, 3, 1, col) end
            end
            ssFullCv:rect(bx, clamp(eqBot - math.floor(pk + 0.5), eqTop, eqBot), 3, 2, colors.orange)
        end

        ssFullCv:rect(1, ph, math.floor(pw * slideProg), 1, colors.orange)
        ssFullCv:render(1, bodyY)

        local lblCharY = bodyY + math.floor((cy0 + 5) / 3)
        local tapeTitle = string.format("♪ %s  ·  %s  ·  STEREO 20Hz", curTape.name or "落日公路", playing and "PLAY ▶" or "STANDBY")
        local txMid = math.max(4, math.floor((W - utf8Width(tapeTitle)) / 2))
        drawText(txMid, lblCharY, tapeTitle, colors.black, colors.orange, W - 8)
    end

    -- ============================================================
    -- [底栏] 全宽平滑滚动跑马灯 (UTF-8 安全)
    -- ============================================================
    fillRect(1, H, W, 1, colors.gray)
    local parts = {}
    if S.event then parts[#parts + 1] = "⚡ 实时事件: " .. S.event.title end
    parts[#parts + 1] = string.format("航线遥测: %s (%s %s)", curN.name or "莫奈云港", regWth, windDir)
    parts[#parts + 1] = "跨洲套利: 雨林香料→北境雪原 2.2x · 冰川琥珀→沙漠 2.15x · 火山晶石→西岸 2.25x"
    local mNames = {}
    for _, it in ipairs(COLLECTIBLES) do if S.museum[it.id] then mNames[#mNames + 1] = it.name end end
    if #mNames > 0 then parts[#parts + 1] = "云港藏品: " .. table.concat(mNames, " · ") end
    parts[#parts + 1] = string.format("净值排名 #%d/4 · 资产 %s (%s) · 轻触任意处立即唤醒", myRank, fmtMoney(nw), fmtPct(ret))

    local marquee = "   ◆ " .. table.concat(parts, "   ◆ ") .. "   "
    local chars = utf8Chars(marquee)
    local nCh = #chars
    if nCh > 0 then
        local off = math.floor(t * 4.5) % nCh
        local out, usedW = {}, 0
        local maxW = W - 2
        for k = 0, nCh - 1 do
            local ch = chars[((off + k) % nCh) + 1]
            local cw = (#ch > 1) and 2 or 1
            if usedW + cw > maxW then break end
            out[#out + 1] = ch
            usedW = usedW + cw
        end
        drawText(2, H, table.concat(out), S.event and colors.yellow or colors.white, colors.gray, maxW)
    end

    buf.setVisible(true)
end

function renderSecondaryMonitor()
    if not subDisp or not subBuf then return end
    useTarget(subBuf, subW, subH)
    subBuf.setVisible(false)
    subBuf.setBackgroundColor(colors.black); subBuf.clear()

    local nw = getNetWorth(); local _, myRank = getRanking()
    fillRect(1, 1, subW, 1, colors.gray)
    drawText(2, 1, "✦ 云港副屏", colors.yellow, colors.gray)
    drawText(subW - 18, 1, fmtMoney(nw) .. " #" .. myRank, colors.white, colors.gray, 17, "right")

    if S.subModeScreen == 1 and subH >= 10 then
        renderHarborViewport(2, subH - 3, false, true)
    else
        -- 大字行情报价墙 (宽副屏启用 3 行巨型亚像素数字, 窄副屏优雅回退)
        local useBig = (subW >= 36 and subH >= 24)
        local r = 3
        for i, c in ipairs(COMMODITIES) do
            local cardH = useBig and 4 or 2
            if r + cardH - 1 > subH - 2 then break end
            local m = S.market[i]; local pct = (m.price - m.openP) / math.max(0.01, m.openP) * 100
            drawCard(2, r, subW - 2, cardH, colors.gray, colors.black)
            if useBig then
                drawText(4, r, "✦ " .. c.name .. " " .. c.id, colors.yellow, colors.gray, 12)
                drawBigNum(16, r, fmtPrice(m.price), pct >= 0 and colors.lime or colors.red, colors.yellow, colors.gray, subW - 26)
                drawText(subW - 9, r + 1, fmtPct(pct), pct >= 0 and colors.lime or colors.red, colors.gray, 7, "right")
                drawSubBar(4, r + 3, math.max(6, subW - 6), clamp(math.abs(pct) / 12, 0.08, 1), pct >= 0 and colors.lime or colors.red, colors.black, colors.gray)
                r = r + 5
            else
                drawText(4, r, c.name, colors.white, colors.gray, 8)
                drawText(11, r, fmtMoney(m.price), colors.yellow, colors.gray, subW - 21)
                drawText(subW - 10, r, fmtPct(pct), pct >= 0 and colors.lime or colors.red, colors.gray, 8, "right")
                drawSubBar(4, r + 1, math.max(6, subW - 6), clamp(math.abs(pct) / 12, 0.08, 1), pct >= 0 and colors.lime or colors.red, colors.lightGray, colors.gray)
                r = r + 3
            end
        end
    end

    fillRect(1, subH, subW, 1, colors.gray)
    drawText(2, subH, S.event and S.event.title or ("量化 " .. fmtMoney(S.bot.profit)),
        S.event and colors.yellow or (S.bot.profit >= 0 and colors.lime or colors.red), colors.gray, subW - 3)
    subBuf.setVisible(true)
end

SKY.pages = {
    trade = renderPageTrade,
    quant = renderPageQuant,
    harbor = renderPageHarbor,
    upgrades = renderPageUpgrades,
    ledger = renderPageLedger,
}

end
