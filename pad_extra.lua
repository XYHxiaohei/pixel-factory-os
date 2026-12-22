-- ============================================================
-- pad_extra.lua · 高级平板分屏应用（流体动力、矿队声呐雷达、
-- PX4 航空驾驶舱、Gemini HD 立绘室、主题画廊）+ 统一交互主循环
-- ============================================================

local FN      = CTX.FN
local GFX     = CTX.GFX
local osState = CTX.state
local CONFIG  = CTX.CONFIG

-- ============================================================
-- [APP 5: 流体罐区 & 动力调速同屏工作站]
-- ============================================================
function FN.renderFluidsApp(win, w, h)
    local fac = osState.fac
    local kin = fac.kinetic or {}
    local isWide = (w >= 44 and h >= 24)
    local topY, bodyH = 3, h - 4

    if not isWide then
        local isKin = (fac.fluidSubTab == "kinetic")
        GFX.pill(win, "fl_tab_fld", 2,  2, 8, "流体罐", (not isKin) and colors.cyan or colors.lightGray, (not isKin) and colors.black or colors.white, colors.black)
        GFX.pill(win, "fl_tab_kin", 11, 2, 9, kin.over and "过载!" or "动力调速", isKin and colors.orange or colors.lightGray, isKin and colors.black or colors.white, colors.black)
        GFX.pill(win, "v_sync", w - 3, 2, 3, "↻", colors.lightGray, colors.white, colors.black)
        topY, bodyH = 4, h - 5
    end

    local showFld = isWide or (fac.fluidSubTab ~= "kinetic")
    local showKin = isWide or (fac.fluidSubTab == "kinetic")
    local lw = isWide and math.floor((w - 3) * 0.54) or (w - 2)
    local rx = isWide and (2 + lw + 1) or 2
    local rw = isWide and (w - rx) or (w - 2)

    -- 左卡：3x 亚像素玻璃流体柱展厅
    if showFld then
        GFX.drawCard(win, 2, topY, lw, bodyH, colors.gray, colors.black, nil, "◈ " .. FN.tr("Fluid Tanks", "流体罐区"), colors.cyan)
        GFX.pill(win, "v_sync", 2 + lw - 5, topY, 4, "↻", colors.lightGray, colors.white, colors.gray)

        if #(fac.fluidList or {}) == 0 then
            GFX.drawText(win, 4, topY + 3, fac.synced and "暂无含液体的储罐" or "正在连接主机...", colors.brown, colors.gray, lw - 4)
        else
            local colW = 6
            local perPage = math.max(1, math.floor((lw - 2) / (colW + 1)))
            local totalPages = math.max(1, math.ceil(#fac.fluidList / perPage))
            fac.fluidPage = math.max(1, math.min(totalPages, fac.fluidPage or 1))
            local sI = (fac.fluidPage - 1) * perPage + 1
            local eI = math.min(#fac.fluidList, sI + perPage - 1)
            local shown = eI - sI + 1
            local gridW = shown * colW + (shown - 1)
            local startX = 2 + math.floor((lw - gridW) / 2)
            local barTop = topY + 3
            local barH = math.max(4, bodyH - 8)

            for idx = sI, eI do
                local f = fac.fluidList[idx]
                local cx = startX + (idx - sI) * (colW + 1)
                local isLow = ((f.pct or 0) <= 15)
                local fCol = isLow and colors.red or FN.getFluidCol(f.id)
                local pTxt = isLow and ("!" .. (f.pct or 0) .. "%") or ((f.pct or 0) .. "%")
                GFX.drawText(win, cx + math.floor(math.max(0, colW - #pTxt) / 2), topY + 2, pTxt, isLow and colors.pink or colors.white, colors.gray)

                GFX.fluidTube(win, cx + 1, barTop, 4, barH, f.pct or 0, (f.amount or 0) > 0, fCol, colors.black)

                local amt = FN.formatMbShort(f.amount or 0)
                GFX.drawText(win, cx + math.floor(math.max(0, colW - #amt) / 2), barTop + barH + 1, amt, colors.cyan, colors.gray)
                local nm = FN.utf8Truncate(f.name or "-", colW)
                GFX.drawText(win, cx + math.floor(math.max(0, colW - FN.utf8Width(nm)) / 2), barTop + barH + 2, nm, colors.yellow, colors.gray)
            end

            if totalPages > 1 then
                local ny = topY + bodyH - 2
                GFX.pill(win, "vf_prev", 3, ny, 4, "\17", fac.fluidPage > 1 and colors.blue or colors.lightGray, colors.white, colors.gray)
                local pS = string.format("%d/%d", fac.fluidPage, totalPages)
                GFX.drawText(win, 2 + math.floor((lw - #pS) / 2), ny, pS, colors.brown, colors.gray)
                GFX.pill(win, "vf_next", 2 + lw - 5, ny, 4, "\16", fac.fluidPage < totalPages and colors.blue or colors.lightGray, colors.white, colors.gray)
            end
        end
    end

    -- 右卡：机械动力应力与转速控制器
    if showKin then
        GFX.drawCard(win, rx, topY, rw, bodyH, colors.gray, colors.black, nil, "⚙ " .. FN.tr("Kinetic RPM", "动力调速台"), colors.yellow)
        local kPct = math.min(100, kin.maxPct or 0)
        local kCol = (kin.over or kPct >= 85) and colors.red or ((kPct >= 70) and colors.orange or colors.lime)
        local izOn = (kin.idleZero == true)
        GFX.drawText(win, rx + 2, topY + 2, kin.over and "SU:OVER!" or string.format("SU:%d%%", kPct), kCol, colors.gray, rw - 12)
        GFX.pill(win, "pad_toggle_idle0", rx + rw - 10, topY + 2, 9, izOn and "待机0:开" or "待机0:关",
            izOn and colors.lime or colors.lightGray, izOn and colors.black or colors.white, colors.gray)
        GFX.subBar(win, rx + 2, topY + 3, rw - 4, kPct / 100, kCol, colors.black, colors.gray, false)

        local ctrls = kin.ctrlList or {}
        if #ctrls == 0 then
            GFX.drawText(win, rx + 2, topY + 5, fac.synced and "未检测到转速控制器" or "等待连接主机...", colors.brown, colors.gray, rw - 4)
            local ry = topY + 7
            for _, g in ipairs(kin.speedList or {}) do
                if ry <= topY + bodyH - 2 then
                    local rStr = tostring(g.raw or g.rpm or 0) .. "RPM"
                    GFX.drawText(win, rx + 2, ry, g.label or "Speed", colors.yellow, colors.gray, rw - #rStr - 5)
                    GFX.drawText(win, rx + rw - #rStr - 2, ry, rStr, ((g.raw or 0) < 0) and colors.orange or colors.cyan, colors.gray)
                    ry = ry + 1
                end
            end
        else
            local perP = math.max(1, math.floor((bodyH - 6) / 3))
            local totalP = math.max(1, math.ceil(#ctrls / perP))
            fac.kinPage = math.max(1, math.min(totalP, fac.kinPage or 1))
            local sI = (fac.kinPage - 1) * perP + 1
            for ci = sI, math.min(#ctrls, sI + perP - 1) do
                local c = ctrls[ci]
                local ry = topY + 5 + (ci - sI) * 3
                local tgt = c.target or 0
                local rStr = (tgt > 0) and ("+" .. tostring(tgt)) or tostring(tgt)
                GFX.drawText(win, rx + 2, ry, c.label or ("Ctrl #" .. tostring(c.idx or ci)), colors.cyan, colors.gray, rw - 13)
                GFX.drawText(win, rx + rw - 10, ry, string.format("%4s", rStr), (tgt < 0) and colors.orange or ((tgt > 0) and colors.lime or colors.brown), colors.gray)
                GFX.pill(win, "pad_sc_stp_" .. tostring(c.idx or ci), rx + rw - 5, ry, 3, "0", tgt == 0 and colors.lightGray or colors.red, colors.white, colors.gray)

                local bx = rx + 2
                local bw = math.max(3, math.floor((rw - 4) / 5))
                local idS = tostring(c.idx or ci)
                GFX.pill(win, "pad_sc_m64_" .. idS, bx,          ry + 1, bw, "-64", colors.blue,      colors.white, colors.gray)
                GFX.pill(win, "pad_sc_m16_" .. idS, bx + bw,     ry + 1, bw, "-16", colors.lightBlue, colors.black, colors.gray)
                GFX.pill(win, "pad_sc_inv_" .. idS, bx + bw * 2, ry + 1, bw, "反转", (tgt < 0) and colors.orange or colors.purple, (tgt < 0) and colors.black or colors.white, colors.gray)
                GFX.pill(win, "pad_sc_p16_" .. idS, bx + bw * 3, ry + 1, bw, "+16", colors.lime,      colors.black, colors.gray)
                GFX.pill(win, "pad_sc_p64_" .. idS, bx + bw * 4, ry + 1, rw - 4 - bw * 4, "+64", colors.yellow, colors.black, colors.gray)
            end
            if totalP > 1 then
                local ny = topY + bodyH - 2
                GFX.pill(win, "kin_prev", rx + 2, ny, 4, "\17", colors.blue, colors.white, colors.gray)
                local pS = string.format("%d/%d", fac.kinPage, totalP)
                GFX.drawText(win, rx + math.floor((rw - #pS) / 2), ny, pS, colors.brown, colors.gray)
                GFX.pill(win, "kin_next", rx + rw - 6, ny, 4, "\16", colors.blue, colors.white, colors.gray)
            end
        end
    end
end

-- ============================================================
-- [APP 6: 矿队调度 & 2x3 亚像素圆形声呐雷达]
-- ============================================================
function FN.renderMinerApp(win, w, h)
    local mn = osState.miner
    local ms = mn.summary
    local now = os.clock()
    local isWide = (w >= 44 and h >= 24)

    -- 顶部子页切换 (Row 2)
    GFX.fillRect(win, 1, 2, w, 1, colors.black)
    local tabs = isWide and {
        { k = "overview", id = "mn_tab_over",  lbl = "⛏ 编队与总览", col = colors.orange },
        { k = "track",    id = "mn_tab_track", lbl = "◎ 声呐寻龟雷达", col = colors.lime },
        { k = "loot",     id = "mn_tab_loot",  lbl = "◆ 战利品战报", col = colors.yellow },
    } or {
        { k = "overview", id = "mn_tab_over",  lbl = "总览", col = colors.orange },
        { k = "turtles",  id = "mn_tab_list",  lbl = "矿龟", col = colors.cyan },
        { k = "track",    id = "mn_tab_track", lbl = "追踪", col = colors.lime },
        { k = "loot",     id = "mn_tab_loot",  lbl = "战报", col = colors.yellow },
    }
    local tw = math.floor((w - 2 - #tabs + 1) / #tabs)
    local tx = 2
    for _, tb in ipairs(tabs) do
        local act = (mn.subTab == tb.k) or (isWide and tb.k == "overview" and mn.subTab == "turtles")
        GFX.pill(win, tb.id, tx, 2, tw, tb.lbl, act and tb.col or colors.gray, act and colors.black or colors.white, colors.black)
        tx = tx + tw + 1
    end

    local topY, bodyH = 4, h - 5

    -- Tab 1: 总览 & 矿龟编队 (宽屏同屏分屏！)
    if mn.subTab == "overview" or (isWide and mn.subTab == "turtles") then
        local lw = isWide and math.floor((w - 3) * 0.50) or (w - 2)
        GFX.drawCard(win, 2, topY, lw, bodyH, colors.gray, colors.black, nil, "⛏ 矿队指挥总览", colors.orange)
        if ms then
            GFX.drawText(win, 4, topY + 2, string.format("在线: %d/%d   泊位: %d", ms.online or 0, ms.total or 0, ms.berths or 1), (ms.alerts or 0) > 0 and colors.red or colors.lime, colors.gray, lw - 4)
            GFX.drawText(win, 4, topY + 3, string.format("完工: %d  开采: %d", ms.sectorsDone or 0, ms.sectorsActive or 0), colors.yellow, colors.gray, lw - 4)
            GFX.drawText(win, 4, topY + 4, string.format("掘进: %d  采矿: %d", ms.sumBlocks or 0, ms.sumOres or 0), colors.cyan, colors.gray, lw - 4)
            GFX.drawText(win, 4, topY + 5, string.format("入库: %d  %s", ms.totalLoot or 0, ms.mvpLabel and ("卷王:" .. tostring(ms.mvpLabel)) or ""), colors.white, colors.gray, lw - 4)
        else
            GFX.drawText(win, 4, topY + 3, "等待矿队调度台信号 (CH 6699)...", colors.orange, colors.gray, lw - 4)
        end
        local bw = math.floor((lw - 6) / 3)
        GFX.pill(win, "mn_all_resume", 4,            topY + 7, bw, "继续", colors.lime,   colors.black, colors.gray)
        GFX.pill(win, "mn_all_pause",  4 + bw + 1,   topY + 7, bw, "暂停", colors.yellow, colors.black, colors.gray)
        GFX.pill(win, "mn_all_recall", 4 + (bw+1)*2, topY + 7, lw - 6 - (bw+1)*2, "召回", colors.orange, colors.black, colors.gray)

        GFX.drawText(win, 4, topY + 9, "告警日志", colors.orange, colors.gray)
        GFX.pill(win, "mn_clr_alerts", 2 + lw - 6, topY + 9, 5, "清空", colors.lightGray, colors.white, colors.gray)
        if #mn.alerts == 0 then
            GFX.drawText(win, 4, topY + 11, "✓ 暂无异常告警，编队运行平稳", colors.lime, colors.gray, lw - 4)
        else
            for i = 1, math.min(#mn.alerts, math.max(1, bodyH - 12)) do
                local al = mn.alerts[i]
                local c = (al.level == "err") and colors.red or ((al.level == "ok") and colors.lime or colors.yellow)
                GFX.drawText(win, 4, topY + 10 + i, (al.t or "") .. " " .. (al.msg or ""), c, colors.gray, lw - 4)
            end
        end

        if isWide then
            local rx = 2 + lw + 1
            local rw = w - rx
            GFX.drawCard(win, rx, topY, rw, bodyH, colors.gray, colors.black, nil, "在线矿龟编队", colors.cyan)
            local rowsP = math.max(2, bodyH - 6)
            local maxP = math.max(1, math.ceil(math.max(1, #mn.order) / rowsP))
            mn.page = math.max(1, math.min(maxP, mn.page or 1))
            if #mn.order == 0 then
                GFX.drawText(win, rx + 2, topY + 3, "暂未收到海龟心跳", colors.brown, colors.gray, rw - 4)
            else
                local sI = (mn.page - 1) * rowsP + 1
                for r = 0, rowsP - 1 do
                    local id = mn.order[sI + r]
                    if not id then break end
                    local t = mn.turtles[id]
                    local ry = topY + 2 + r
                    local isSel = (id == mn.selId)
                    local rBg = isSel and colors.blue or colors.gray
                    GFX.fillRect(win, rx + 1, ry, rw - 2, 1, rBg)
                    local on = (now - (t.lastSeen or 0)) <= 12
                    local pTxt, pCol = FN.minerPhaseShort(t, on)
                    GFX.drawText(win, rx + 2, ry, string.format("#%-2d", id), isSel and colors.yellow or colors.white, rBg)
                    GFX.drawText(win, rx + 6, ry, pTxt, pCol, rBg, 5)
                    GFX.drawText(win, rx + 11, ry, string.format("Y%-3d", t.y or 0), colors.cyan, rBg)
                    local fStr = t.unlimited and "F∞" or ("F" .. tostring(t.fuel or 0))
                    GFX.drawText(win, rx + rw - #fStr - 2, ry, fStr, (not t.unlimited and (t.fuel or 0) <= (t.minSafe or 0)) and colors.red or colors.lime, rBg)
                    table.insert(osState.buttons, { id = "mn_sel", x1 = rx + 1, y1 = ry, x2 = rx + rw - 2, y2 = ry, arg = id })
                end
            end
            local selT = mn.selId and mn.turtles[mn.selId] or nil
            local cY = topY + bodyH - 3
            if selT then
                local bw3 = math.floor((rw - 6) / 3)
                GFX.pill(win, "mn_sel_toggle", rx + 2,            cY, bw3, selT.paused and "恢复" or "暂停", selT.paused and colors.lime or colors.yellow, colors.black, colors.gray)
                GFX.pill(win, "mn_sel_recall", rx + 2 + bw3 + 1,  cY, bw3, "召回", colors.orange, colors.black, colors.gray)
                GFX.pill(win, "mn_sel_track",  rx + 2 + (bw3+1)*2, cY, rw - 4 - (bw3+1)*2, "雷达▸", colors.lime, colors.black, colors.gray)
            end
        end

    elseif mn.subTab == "turtles" then
        -- 窄屏独立矿龟列表
        GFX.drawCard(win, 2, topY, w - 2, bodyH, colors.gray, colors.black)
        local rowsP = math.max(2, bodyH - 4)
        local sI = ((mn.page or 1) - 1) * rowsP + 1
        for r = 0, rowsP - 1 do
            local id = mn.order[sI + r]
            if not id then break end
            local t = mn.turtles[id]
            local ry = topY + 1 + r
            local on = (now - (t.lastSeen or 0)) <= 12
            local pTxt, pCol = FN.minerPhaseShort(t, on)
            local rBg = (id == mn.selId) and colors.blue or colors.gray
            GFX.fillRect(win, 3, ry, w - 4, 1, rBg)
            GFX.drawText(win, 4, ry, string.format("#%d %s Y%d", id, pTxt, t.y or 0), pCol, rBg, w - 6)
            table.insert(osState.buttons, { id = "mn_sel", x1 = 3, y1 = ry, x2 = w - 2, y2 = ry, arg = id })
        end
        if mn.selId then
            GFX.pill(win, "mn_sel_track", 3, topY + bodyH - 2, w - 4, "声呐追踪 #" .. mn.selId, colors.lime, colors.black, colors.gray)
        end

    -- Tab 2: 2x3 亚像素圆形声呐寻龟雷达
    elseif mn.subTab == "track" then
        if not mn.selId and #mn.order > 0 then mn.selId = mn.order[1] end
        local t = mn.selId and mn.turtles[mn.selId] or nil
        local on = t and ((now - (t.lastSeen or 0)) <= 12)

        if isWide then
            local lw = (w >= 72) and math.floor((w - 3) * 0.44) or 24
            local rx = 2 + lw + 1
            local rw = w - rx

            -- 左卡：亚像素圆形声呐示波器（随 96x42 自动放大！）
            GFX.drawCard(win, 2, topY, lw, bodyH, colors.gray, colors.black, nil, "◎ SONAR SCOPE", colors.lime)
            local scW = math.min(34, lw - 6)
            local scH = math.min(22, bodyH - 8)
            local sc = GFX.newSubCanvas(scW, scH, colors.black)
            local cx, cy = sc.pw * 0.5 + 0.5, sc.ph * 0.5 + 0.5
            local rMax = math.min(sc.pw, sc.ph) * 0.44
            sc:circle(cx, cy, rMax, colors.blue)
            sc:circle(cx, cy, rMax * 0.55, colors.gray)
            sc:line(cx - rMax, cy, cx + rMax, cy, colors.gray)
            sc:line(cx, cy - rMax, cx, cy + rMax, colors.gray)
            local sweepA = ((osState.animTick or 0) * 0.35) % (math.pi * 2)
            sc:line(cx, cy, cx + math.cos(sweepA) * rMax, cy + math.sin(sweepA) * rMax, colors.lime)
            sc:set(cx, cy, colors.white)
            if t and on then
                local wx, _, wz = FN.relToWorld(t.x, t.y, t.z)
                if mn.gpsOk and mn.gpsPos and wx then
                    local dx, dz = wx - mn.gpsPos.x, wz - mn.gpsPos.z
                    local d = math.max(12, math.sqrt(dx * dx + dz * dz))
                    sc:fillCircle(cx + (dx / d) * (rMax * 0.85), cy + (dz / d) * (rMax * 0.85), 1.6, colors.yellow)
                elseif type(t.dist) == "number" then
                    local ring = math.max(0.15, math.min(0.9, t.dist / 120)) * rMax
                    sc:circle(cx, cy, ring, (t.trend == "near") and colors.lime or colors.orange)
                end
            end
            local scX = 2 + math.floor((lw - scW) / 2)
            sc:render(win, scX, topY + 2)
            GFX.drawText(win, scX + math.floor(scW / 2), topY + 1, "N", colors.brown, colors.gray)

            local sw = math.floor((lw - 5) / 2)
            GFX.pill(win, "mn_tr_sound", 4,          topY + bodyH - 3, sw, mn.sonarSound and "声呐:开" or "声呐:关", mn.sonarSound and colors.lime or colors.lightGray, mn.sonarSound and colors.black or colors.white, colors.gray)
            GFX.pill(win, "mn_tr_gps",   4 + sw + 1, topY + bodyH - 3, lw - 6 - sw, mn.gpsOk and "GPS已锁" or "测GPS", mn.gpsOk and colors.cyan or colors.purple, mn.gpsOk and colors.black or colors.white, colors.gray)

            -- 右卡：精确遥测 & 母站标定
            GFX.drawCard(win, rx, topY, rw, bodyH, colors.gray, colors.black, nil, "目标矿龟遥测", colors.yellow)
            GFX.pill(win, "mn_tr_prev", rx + 2, topY + 2, 3, "<", colors.lightGray, colors.white, colors.gray)
            GFX.pill(win, "mn_tr_next", rx + rw - 5, topY + 2, 3, ">", colors.lightGray, colors.white, colors.gray)
            if t then
                local pTxt, pCol = FN.minerPhaseShort(t, on)
                GFX.drawText(win, rx + 7, topY + 2, string.format("#%d  %s", mn.selId, pTxt), pCol, colors.gray, rw - 13)
                local dStr = (on and type(t.dist) == "number") and string.format("直线距: %.1fm (%s)", t.dist, t.trend == "near" and "靠近↑" or (t.trend == "far" and "远离↓" or "静止"))
                    or (on and "同网在线(跨维)" or "已离线")
                GFX.drawText(win, rx + 2, topY + 4, dStr, (t.trend == "near") and colors.lime or colors.cyan, colors.gray, rw - 4)
                local sigR = (on and type(t.dist) == "number") and math.max(0.05, math.min(1, 1 - t.dist / 140)) or 0
                GFX.subBar(win, rx + 2, topY + 5, rw - 4, sigR, sigR > 0.6 and colors.lime or colors.orange, colors.black, colors.gray, false)

                local wx, wy, wz = FN.relToWorld(t.x, t.y, t.z)
                if mn.gpsOk and mn.gpsPos and wx then
                    local arr, hd = FN.bearingArrow8(wx - mn.gpsPos.x, wz - mn.gpsPos.z)
                    local dy = math.floor(wy - mn.gpsPos.y + 0.5)
                    GFX.drawText(win, rx + 2, topY + 7, string.format("方位: %s %dm (%+dY)", arr, math.floor(hd + 0.5), dy), colors.lime, colors.gray, rw - 4)
                else
                    GFX.drawText(win, rx + 2, topY + 7, string.format("相对: X%d Y%d Z%d", t.x or 0, t.y or 0, t.z or 0), colors.white, colors.gray, rw - 4)
                end
                GFX.drawText(win, rx + 2, topY + 8, wx and string.format("F3坐标: %d, %d, %d", wx, wy, wz) or "F3坐标: 请先标定母站", colors.yellow, colors.gray, rw - 4)
                GFX.drawText(win, rx + 2, topY + 9, (t.unlimited and "燃料: ∞" or ("燃料: " .. tostring(t.fuel or 0))) .. "  " .. tostring(t.msg or ""), colors.lightBlue, colors.gray, rw - 4)
            else
                GFX.drawText(win, rx + 2, topY + 5, "等待海龟上线...", colors.brown, colors.gray, rw - 4)
            end

            -- 母站标定面板或快捷操作
            local pY = topY + 11
            if mn.calMode then
                local fw = math.floor((rw - 6) / 3)
                local function cBox(fld, lbl, bx)
                    local act = (mn.calField == fld)
                    GFX.pill(win, "mn_cal_" .. fld, bx, pY, fw, lbl .. tostring(mn.calBuf[fld] or "0") .. (act and "_" or ""), act and colors.yellow or colors.lightGray, act and colors.black or colors.white, colors.gray)
                end
                cBox("x", "X:", rx + 2); cBox("y", "Y:", rx + 3 + fw); cBox("z", "Z:", rx + 4 + fw * 2)
                local dInfo = CTX.DOCK_DIRS[(mn.calBuf.dir or 0) % 4] or CTX.DOCK_DIRS[0]
                local hw = math.floor((rw - 5) / 2)
                GFX.pill(win, "mn_cal_dir",    rx + 2,      pY + 2, hw, "朝:" .. dInfo.cn, colors.cyan, colors.black, colors.gray)
                GFX.pill(win, "mn_cal_gps",    rx + 3 + hw, pY + 2, rw - 5 - hw, "GPS填入", colors.purple, colors.white, colors.gray)
                GFX.pill(win, "mn_cal_save",   rx + 2,      pY + 4, hw, "保存标定", colors.lime, colors.black, colors.gray)
                GFX.pill(win, "mn_cal_cancel", rx + 3 + hw, pY + 4, rw - 5 - hw, "取消", colors.lightGray, colors.white, colors.gray)
            else
                local hw = math.floor((rw - 5) / 2)
                GFX.pill(win, "mn_tr_cal",     rx + 2,      pY + 2, hw, "标定母站F3", colors.yellow, colors.black, colors.gray)
                GFX.pill(win, "mn_sel_recall", rx + 3 + hw, pY + 2, rw - 5 - hw, "召回此龟", colors.orange, colors.black, colors.gray)
                if mn.dock and mn.dock.set then
                    local dInfo = CTX.DOCK_DIRS[mn.dock.dir or 0] or CTX.DOCK_DIRS[0]
                    GFX.drawText(win, rx + 2, pY + 4, string.format("母站: %d,%d,%d 朝%s", mn.dock.x, mn.dock.y, mn.dock.z, dInfo.short), colors.brown, colors.gray, rw - 4)
                end
            end
        else
            GFX.drawCard(win, 2, topY, w - 2, bodyH, colors.gray, colors.black)
            GFX.drawText(win, 4, topY + 2, t and string.format("#%d 距:%.1fm", mn.selId, t.dist or 0) or "无信号", colors.lime, colors.gray, w - 6)
            GFX.pill(win, "mn_tr_gps", 4, topY + 5, w - 6, "测 GPS 方位", colors.purple, colors.white, colors.gray)
        end

    -- Tab 3: 战利品战报
    else
        local lt = (ms and ms.lootTotals) or {}
        GFX.drawCard(win, 2, topY, w - 2, bodyH, colors.gray, colors.black, nil,
            string.format("◆ 矿队战利品统计 · 累计入库 %d 件", (ms and ms.totalLoot) or 0), colors.yellow)
        local cats = {
            { "diamond",  "钻石", colors.cyan },   { "emerald",  "绿宝石", colors.lime },
            { "debris",   "残骸", colors.purple }, { "gold",     "金矿",   colors.yellow },
            { "iron",     "铁矿", colors.white },  { "copper",   "铜矿",   colors.orange },
            { "zinc",     "锌矿", colors.lightGray }, { "redstone", "红石", colors.red },
            { "lapis",    "青金", colors.blue },   { "coal",     "煤炭",   colors.brown },
            { "quartz",   "石英", colors.white },  { "other",    "其他",   colors.lightGray },
        }
        local cols = isWide and 3 or 2
        local cw = math.floor((w - 6) / cols)
        for idx, c in ipairs(cats) do
            local r = math.floor((idx - 1) / cols)
            local cc = (idx - 1) % cols
            local lx = 4 + cc * cw
            local ly = topY + 2 + r * 2
            if ly < topY + bodyH - 2 then
                local v = tonumber(lt[c[1]]) or 0
                GFX.drawText(win, lx, ly, c[2], c[3], colors.gray, 7)
                GFX.drawText(win, lx + 7, ly, "x" .. tostring(v), v > 0 and colors.white or colors.brown, colors.gray, cw - 8)
            end
        end
        if ms and ms.mvpLabel and (ms.mvpBpm or 0) > 0 then
            GFX.drawText(win, 4, topY + bodyH - 2, string.format("★ 本期卷王: %s (%d 格/分)", tostring(ms.mvpLabel), ms.mvpBpm), colors.lime, colors.gray, w - 6)
        end
    end
end

-- ============================================================
-- [APP 7: PX4 无人机统一玻璃驾驶舱 (雷达 + 高度带 + XYZ航点同屏)]
-- ============================================================
function FN.renderDroneApp(win, w, h)
    local dr = osState.drone
    local dx, dy, dz = (dr.tx or 0) - (dr.x or 0), (dr.ty or 0) - (dr.y or 0), (dr.tz or 0) - (dr.z or 0)
    local distH = math.sqrt(dx * dx + dz * dz)
    local dist3 = math.sqrt(dx * dx + dy * dy + dz * dz)
    local isWide = (w >= 44 and h >= 24)
    local topY, bodyH = 3, h - 4

    local lw = isWide and math.floor((w - 3) * 0.50) or (w - 2)
    local rx = 2 + lw + 1
    local rw = w - rx

    -- 左卡：圆形亚像素飞控雷达 + 高度遥测 + ARM/KILL 大开关
    GFX.drawCard(win, 2, topY, lw, bodyH, colors.gray, colors.black, nil, "✈ PX4 航空仪表", colors.cyan,
        dr.armed and (dr.locked and "LOCKED" or "FLY") or "SAFE", dr.armed and colors.lime or colors.orange)

    local sc = GFX.newSubCanvas(13, 8, colors.black)
    local cx, cy = sc.pw * 0.5 + 0.5, sc.ph * 0.5 + 0.5
    local rMax = math.min(sc.pw, sc.ph) * 0.44
    sc:circle(cx, cy, rMax, colors.blue)
    sc:line(cx - rMax, cy, cx + rMax, cy, colors.gray)
    sc:line(cx, cy - rMax, cx, cy + rMax, colors.gray)
    local swA = ((osState.animTick or 0) * 0.4) % (math.pi * 2)
    sc:line(cx, cy, cx + math.cos(swA) * rMax, cy + math.sin(swA) * rMax, colors.cyan)
    sc:set(cx, cy, colors.white)
    if distH > 1.5 then
        local scale = math.max(12.0, distH)
        sc:fillCircle(cx + (dx / scale) * (rMax * 0.85), cy + (dz / scale) * (rMax * 0.85), 1.4, colors.lime)
    else
        sc:circle(cx, cy, 2.5, colors.lime)
    end
    sc:render(win, 4, topY + 2)

    -- 右侧高度与姿态数据带
    local ax = 18
    if ax + 6 <= 2 + lw - 1 then
        GFX.drawText(win, ax, topY + 2, "ALT", colors.yellow, colors.gray)
        GFX.drawText(win, ax, topY + 3, string.format("%5.0fm", dr.y or 0), colors.white, colors.blue)
        GFX.drawText(win, ax, topY + 4, string.format("T:%4.0f", dr.ty or 0), colors.cyan, colors.gray)
        GFX.drawText(win, ax, topY + 5, string.format("%+.1fm", dy), math.abs(dy) <= 0.8 and colors.lime or colors.orange, colors.gray)
        GFX.drawText(win, ax, topY + 6, string.format("V%+.1f", dr.vy or 0), colors.brown, colors.gray)
        GFX.drawText(win, ax, topY + 7, string.format("%2dHz", dr.hz or 0), colors.lightGray, colors.gray)
        GFX.drawText(win, ax, topY + 8, string.format("D:%.0fm", dist3), colors.yellow, colors.gray)
    end

    GFX.drawText(win, 4, topY + 11, string.format("X:%-5.0f Z:%-5.0f  倾角:%2.0f°", dr.x or 0, dr.z or 0, dr.tilt or 0), colors.white, colors.gray, lw - 4)

    local hw = math.floor((lw - 5) / 2)
    GFX.squircleBtn(win, "dr_arm",  4,          topY + bodyH - 6, hw, 2, dr.armed and "上锁 DISARM" or "解锁 ARM", nil, dr.armed and colors.orange or colors.lime, colors.black, nil, colors.gray)
    GFX.squircleBtn(win, "dr_kill", 4 + hw + 1, topY + bodyH - 6, lw - 6 - hw, 2, "急停 KILL", nil, colors.red, colors.white, nil, colors.gray)

    local tw3 = math.floor((lw - 6) / 3)
    GFX.pill(win, "dr_here", 4,             topY + bodyH - 3, tw3, "悬停", colors.lightGray, colors.white, colors.gray)
    GFX.pill(win, "dr_home", 4 + tw3 + 1,   topY + bodyH - 3, tw3, "返航", colors.lightGray, colors.lime,  colors.gray)
    GFX.pill(win, "dr_mode", 4 + (tw3+1)*2, topY + bodyH - 3, lw - 6 - (tw3+1)*2, dr.mode or "GOTO", colors.blue, colors.cyan, colors.gray)

    -- 右卡：大按钮 XYZ 航点调点台 + P1/P2 记忆航点
    if isWide then
        GFX.drawCard(win, rx, topY, rw, bodyH, colors.gray, colors.black, nil, "坐标与航点", colors.yellow)
        GFX.drawText(win, rx + 2, topY + 2, "步进:", colors.brown, colors.gray)
        local sx = rx + 8
        for _, sv in ipairs({ 1, 5, 10, 50 }) do
            local sel = (dr.stepSize == sv)
            local lbl = tostring(sv)
            local bw = #lbl + 2
            GFX.pill(win, "dr_step_" .. lbl, sx, topY + 2, bw, lbl, sel and colors.yellow or colors.lightGray, sel and colors.black or colors.white, colors.gray)
            sx = sx + bw + 1
        end

        local axes = {
            { k = "x", lbl = "X", val = dr.tx or 0, err = dx, y = topY + 5,  col = colors.red  },
            { k = "y", lbl = "Y", val = dr.ty or 0, err = dy, y = topY + 9,  col = colors.lime },
            { k = "z", lbl = "Z", val = dr.tz or 0, err = dz, y = topY + 13, col = colors.cyan },
        }
        for _, axInfo in ipairs(axes) do
            GFX.fillRect(win, rx + 2, axInfo.y, rw - 4, 2, colors.black)
            GFX.drawText(win, rx + 2, axInfo.y,     axInfo.lbl, colors.black, axInfo.col)
            GFX.drawText(win, rx + 2, axInfo.y + 1, " ",        colors.black, axInfo.col)
            GFX.squircleBtn(win, "dr_big_" .. axInfo.k .. "_m", rx + 4, axInfo.y, 4, 2, "-", nil, colors.lightGray, colors.orange, nil, colors.black)
            GFX.drawText(win, rx + 9, axInfo.y,     string.format("%7.0f", axInfo.val), colors.white, colors.blue, 8)
            GFX.drawText(win, rx + 9, axInfo.y + 1, string.format("%+6.0fm", axInfo.err), math.abs(axInfo.err) <= 1.2 and colors.lime or colors.brown, colors.black, 8)
            GFX.squircleBtn(win, "dr_big_" .. axInfo.k .. "_p", rx + rw - 6, axInfo.y, 4, 2, "+", nil, colors.lightGray, colors.lime, nil, colors.black)
        end

        local qw = math.floor((rw - 7) / 4)
        local wy = topY + bodyH - 3
        GFX.pill(win, "dr_save_p1", rx + 2,            wy, qw, "存P1", colors.lightGray, colors.yellow, colors.gray)
        GFX.pill(win, "dr_go_p1",   rx + 3 + qw,       wy, qw, "飞P1", dr.wp1 and colors.blue or colors.lightGray, dr.wp1 and colors.lime or colors.brown, colors.gray)
        GFX.pill(win, "dr_save_p2", rx + 4 + qw * 2,   wy, qw, "存P2", colors.lightGray, colors.yellow, colors.gray)
        GFX.pill(win, "dr_go_p2",   rx + 5 + qw * 3,   wy, rw - 7 - qw * 3, "飞P2", dr.wp2 and colors.blue or colors.lightGray, dr.wp2 and colors.cyan or colors.brown, colors.gray)
    end
end

-- ============================================================
-- [APP 8: Gemini 超清三态原画立绘伴侣室 (88x90 亚像素 + GEM_PALETTE_V2)]
-- ============================================================
function FN.renderGeminiApp(win, w, h)
    local gem, fac, mus = osState.gem, osState.fac, osState.mus
    local speech, actId, actLbl, actBg, actFg, moodBadge, moodCol = FN.getGeminiBriefing()
    if actId == "open_gemini" then
        actId, actLbl, actBg, actFg = (mus.playing and not mus.paused) and "gem_next_song" or "gem_defrag",
            (mus.playing and not mus.paused) and "换首歌♪" or "一键理仓", colors.cyan, colors.black
    end
    local poseIdx = FN.getActiveGemPose()
    local spr = (CTX.GEM_POSES and CTX.GEM_POSES[poseIdx]) or nil
    local topY, bodyH = 3, h - 4
    local now = os.clock()
    local isPlay = (mus.playing and not mus.paused)

    -- 96x42 影院级大平板完整 88x90 (44x30) 三态超清立绘室
    if w >= 72 and h >= 36 then
        local lw = 48
        local rx = 2 + lw + 1
        local rw = w - rx

        GFX.drawCard(win, 2, topY, lw, bodyH, colors.gray, colors.black, nil,
            "✦ GEMINI · 双子猫娘", colors.pink, "Lv." .. tostring(gem.lv or 1), colors.yellow)

        -- 顶部三态表情切换条 (row topY + 1)
        local pm = gem.poseMode or "auto"
        local pw = math.floor((lw - 7) / 4)
        local px = 4
        GFX.pill(win, "gem_pose_auto", px,            topY + 1, pw, "自动表情", pm == "auto" and colors.lime   or colors.lightGray, pm == "auto" and colors.black or colors.white, colors.gray)
        GFX.pill(win, "gem_pose_1",    px + pw + 1,   topY + 1, pw, "① 喵爪",   pm == 1      and colors.purple or colors.lightGray, colors.white, colors.gray)
        GFX.pill(win, "gem_pose_2",    px + (pw+1)*2, topY + 1, pw, "② 摸头",   pm == 2      and colors.pink   or colors.lightGray, pm == 2 and colors.black or colors.white, colors.gray)
        GFX.pill(win, "gem_pose_3",    px + (pw+1)*3, topY + 1, lw - 6 - (pw+1)*3, "③ 比心", pm == 3 and colors.yellow or colors.lightGray, pm == 3 and colors.black or colors.white, colors.gray)

        -- 44x30 字符 (88x90 亚像素) 超清半身立绘（点击直接摸摸头！）
        local sx, sy = 4, topY + 3
        if spr then GFX.drawSprite(win, sx, sy, spr, 44, 30) end
        table.insert(osState.buttons, { id = "gem_poke", x1 = sx, y1 = sy, x2 = sx + 43, y2 = sy + 29 })

        if now < (gem.patUntil or 0) or now < (gem.heartUntil or 0) then
            GFX.drawText(win, sx + 1,  sy, "✦", colors.yellow, colors.gray)
            GFX.drawText(win, sx + 42, sy, "♥", colors.pink,   colors.gray)
        elseif isPlay then
            GFX.drawText(win, sx + 42, sy, "\14", colors.yellow, colors.gray)
        end

        -- 底部三大立体互动按钮（[♥ 摸摸头] [✦ 比个心] [抽吉签]）
        local bY = topY + bodyH - 4
        local bw3 = math.floor((lw - 6) / 3)
        GFX.squircleBtn(win, "gem_poke",    4,             bY, bw3, 3, "♥ 摸摸头", nil, colors.purple, colors.white, nil, colors.gray)
        GFX.squircleBtn(win, "gem_heart",   4 + bw3 + 1,   bY, bw3, 3, "✦ 比个心", nil, colors.pink,   colors.black, nil, colors.gray)
        GFX.squircleBtn(win, "gem_fortune", 4 + (bw3+1)*2, bY, lw - 6 - (bw3+1)*2, 3, "抽吉签", nil, colors.yellow, colors.black, nil, colors.gray)

        -- 右卡：宽敞羁绊仪表 + 对话气泡盒 + 全系统巡检看板
        local poseName = (poseIdx == 2) and "摸头享受中~" or ((poseIdx == 3) and "比心 Wink♥" or "元气喵爪待机")
        GFX.drawCard(win, rx, topY, rw, bodyH, colors.gray, colors.black, nil, moodBadge .. " 双子实时简报", moodCol, poseName, colors.cyan)

        -- 羁绊等级与 XP 亚像素条
        local xpMod = (gem.xp or 0) % 5
        GFX.drawText(win, rx + 2, topY + 2, string.format("♥ 羁绊等级 Lv.%d", gem.lv or 1), colors.yellow, colors.gray)
        local xpTxt = string.format("%d / 5 XP", xpMod)
        GFX.drawText(win, rx + rw - #xpTxt - 2, topY + 2, xpTxt, colors.pink, colors.gray)
        GFX.subBar(win, rx + 2, topY + 3, rw - 4, xpMod / 5, colors.pink, colors.black, colors.gray, true)

        -- 对话气泡深色圆角内框
        local dlgH = 9
        GFX.drawCard(win, rx + 2, topY + 5, rw - 4, dlgH, colors.black, colors.gray)
        local sLines = FN.wrapTextLines(speech, rw - 8, dlgH - 2)
        for i, ln in ipairs(sLines) do
            GFX.drawText(win, rx + 4, topY + 5 + i, ln, colors.white, colors.black, rw - 8)
        end

        -- 全系统后台巡检清单（绝不用 brown/green，统一用 lightBlue/cyan/lime/yellow）
        local chkY = topY + 16
        GFX.drawText(win, rx + 2, chkY, "── 后台全域巡检 ──", colors.lightBlue, colors.gray, rw - 4)
        local kin = fac.kinetic or {}
        local vPct = (fac.vaultTotal > 0) and math.floor((fac.vaultUsed / fac.vaultTotal) * 100 + 0.5) or 0
        GFX.drawText(win, rx + 2, chkY + 2, "⚙ 加工中心: " .. (fac.hostMode == "run" and FN.recLabel(fac.mainTask) or "待机就绪"), colors.lime, colors.gray, rw - 4)
        GFX.drawText(win, rx + 2, chkY + 4, string.format("◈ 动力应力: %d%%   %s", kin.maxPct or 0, (kin.mainRaw or kin.mainRpm) and (tostring(kin.mainRaw or kin.mainRpm) .. " RPM") or ""), kin.over and colors.red or colors.cyan, colors.gray, rw - 4)
        GFX.drawText(win, rx + 2, chkY + 6, string.format("▤ 主仓容量: %d%% (%d 种物品)", vPct, #fac.vaultItems), vPct >= 85 and colors.red or colors.yellow, colors.gray, rw - 4)
        GFX.drawText(win, rx + 2, chkY + 8, "♪ 音乐点唱: " .. (isPlay and (mus.nowTitle or "播放中") or "待机中"), isPlay and colors.yellow or colors.lightBlue, colors.gray, rw - 4)
        local ms = osState.miner and osState.miner.summary
        GFX.drawText(win, rx + 2, chkY + 10, "⛏ 矿队编队: " .. (ms and string.format("%d/%d 在线 · 矿 %d", ms.online or 0, ms.total or 0, ms.sumOres or 0) or "频道 6699 监听中"), colors.lime, colors.gray, rw - 4)
        GFX.drawText(win, rx + 2, chkY + 12, "✈ 飞控雷达: " .. (FN.isDroneOnline() and string.format("在线 Y%.0fm", osState.drone.y or 0) or "频道 6677 待命"), FN.isDroneOnline() and colors.cyan or colors.lightBlue, colors.gray, rw - 4)

        GFX.squircleBtn(win, actId, rx + 2, topY + bodyH - 4, rw - 4, 3, actLbl, nil, actBg, actFg, nil, colors.gray)

    elseif w >= 44 and h >= 24 then
        -- 56x28 过渡平板兼容布局（无截断！）
        local lw = 26
        local rx = 2 + lw + 1
        local rw = w - rx
        GFX.drawCard(win, 2, topY, lw, bodyH, colors.gray, colors.black, nil, "✦ GEMINI", colors.pink, "Lv." .. tostring(gem.lv or 1), colors.yellow)
        if spr then GFX.drawSprite(win, 3, topY + 2, spr, 24, math.max(10, bodyH - 9)) end
        table.insert(osState.buttons, { id = "gem_poke", x1 = 3, y1 = topY + 2, x2 = 26, y2 = topY + bodyH - 7 })

        local xpMod = (gem.xp or 0) % 5
        GFX.subBar(win, 4, topY + bodyH - 5, lw - 4, xpMod / 5, colors.pink, colors.black, colors.gray, false)
        local hw = math.floor((lw - 5) / 2)
        GFX.squircleBtn(win, "gem_poke",    4,          topY + bodyH - 4, hw, 3, "摸摸头", nil, colors.purple, colors.white, nil, colors.gray)
        GFX.squircleBtn(win, "gem_fortune", 4 + hw + 1, topY + bodyH - 4, lw - 6 - hw, 3, "抽吉签", nil, colors.yellow, colors.black, nil, colors.gray)

        GFX.drawCard(win, rx, topY, rw, bodyH, colors.gray, colors.black, nil, moodBadge .. " 双子简报", moodCol)
        local sLines = FN.wrapTextLines(speech, rw - 4, 6)
        for i, ln in ipairs(sLines) do GFX.drawText(win, rx + 2, topY + 1 + i, ln, colors.white, colors.gray, rw - 4) end
        local pw = math.floor((rw - 6) / 3)
        GFX.pill(win, "gem_pose_1", rx + 2,            topY + 9, pw, "喵爪", poseIdx == 1 and colors.purple or colors.lightGray, colors.white, colors.gray)
        GFX.pill(win, "gem_pose_2", rx + 3 + pw,       topY + 9, pw, "摸头", poseIdx == 2 and colors.pink   or colors.lightGray, poseIdx == 2 and colors.black or colors.white, colors.gray)
        GFX.pill(win, "gem_pose_3", rx + 4 + pw * 2,   topY + 9, rw - 6 - pw * 2, "比心", poseIdx == 3 and colors.yellow or colors.lightGray, poseIdx == 3 and colors.black or colors.white, colors.gray)
        GFX.squircleBtn(win, actId, rx + 2, topY + bodyH - 4, rw - 4, 3, actLbl, nil, actBg, actFg, nil, colors.gray)
    else
        -- 26x20 窄屏兼容
        GFX.fillRect(win, 2, 2, w - 2, 4, colors.gray)
        local sLines = FN.wrapTextLines(speech, w - 4, 3)
        for i, ln in ipairs(sLines) do GFX.drawText(win, 3, 2 + i, ln, colors.white, colors.gray, w - 4) end
        if spr then GFX.drawSprite(win, 2, 6, spr, w - 2, 11) end
        table.insert(osState.buttons, { id = "gem_poke", x1 = 2, y1 = 6, x2 = w - 1, y2 = 16 })
        GFX.pill(win, "gem_poke",    2,  18, 6, "摸头", colors.purple, colors.white, colors.black)
        GFX.pill(win, "gem_fortune", 9,  18, 6, "抽签", colors.yellow, colors.black, colors.black)
        GFX.pill(win, actId,         16, 18, w - 16, actLbl, actBg, actFg, colors.black)
    end
end

-- ============================================================
-- [APP 9: 莫奈主题画廊与系统设置中心]
-- ============================================================
function FN.renderSettingsApp(win, w, h)
    local fac, mus = osState.fac, osState.mus
    local isWide = (w >= 44 and h >= 24)
    local topY, bodyH = 3, h - 4

    if isWide then
        local lw = math.floor((w - 3) * 0.52)
        local rx = 2 + lw + 1
        local rw = w - rx

        -- 左卡：2x3 可视化莫奈主题色卡画廊
        GFX.drawCard(win, 2, topY, lw, bodyH, colors.gray, colors.black, nil, "◐ 莫奈主题画廊 (点击切换)", colors.yellow)
        local cw = math.floor((lw - 5) / 2)
        for idx, th in ipairs(CTX.THEMES) do
            local r = math.floor((idx - 1) / 2)
            local c = (idx - 1) % 2
            local cx = 4 + c * (cw + 1)
            local cy = topY + 2 + r * 5
            local act = (osState.themeIdx == idx)
            local cardBg = act and colors.blue or colors.lightGray
            GFX.squircleBtn(win, "set_theme_" .. idx, cx, cy, cw, 4,
                (act and "✓ " or "") .. (CONFIG.ENABLE_CN_UI and th.cn or th.name),
                th.name, cardBg, act and colors.yellow or colors.white, colors.brown, colors.gray)
            -- 色板预览圆点
            for si, scol in ipairs(th.swatches or {}) do
                GFX.drawText(win, cx + 1 + (si - 1) * 2, cy + 3, "\7", scol, cardBg)
            end
        end

        -- 右卡：无线链路诊断 + 屏幕分辨率 + 系统开关
        GFX.drawCard(win, rx, topY, rw, bodyH, colors.gray, colors.black, nil, "✦ 系统与链路状态", colors.cyan)
        GFX.drawText(win, rx + 2, topY + 2, string.format("屏幕画布: %dx%d %s", w, h, isWide and "(平板)" or "(手机)"), colors.lime, colors.gray, rw - 4)
        GFX.drawText(win, rx + 2, topY + 4, "无线猫:  " .. (CTX.modem and "在线 5G" or "缺失!"), CTX.modem and colors.lime or colors.red, colors.gray, rw - 4)
        GFX.drawText(win, rx + 2, topY + 5, "加工中心: " .. (fac.synced and "CH 6699 已连" or "等待握手"), fac.synced and colors.lime or colors.orange, colors.gray, rw - 4)
        GFX.drawText(win, rx + 2, topY + 6, "点唱主机: " .. (mus.synced and "CH 6688 已连" or "等待握手"), mus.synced and colors.cyan or colors.orange, colors.gray, rw - 4)
        GFX.drawText(win, rx + 2, topY + 7, "PX4飞控: " .. (FN.isDroneOnline() and "CH 6677 在线" or "监听待命"), FN.isDroneOnline() and colors.lime or colors.brown, colors.gray, rw - 4)

        local spkLbl = CTX.localSpeaker and (mus.localAudio and "🔈 随身扬声器: 开启" or "🔇 随身扬声器: 静音") or "🔇 本机无扬声器"
        GFX.pill(win, "toggle_local_audio", rx + 2, topY + 9,  rw - 4, spkLbl, mus.localAudio and colors.blue or colors.lightGray, colors.white, colors.gray)
        GFX.pill(win, "f_toggle_dest",      rx + 2, topY + 11, rw - 4, "出货去向: " .. (FN.isChestOut() and "指定出货箱" or "存入主仓库"), FN.isChestOut() and colors.orange or colors.cyan, colors.black, colors.gray)
        GFX.pill(win, "set_lang",           rx + 2, topY + 13, rw - 4, CONFIG.ENABLE_CN_UI and "语言: 中文 (切换EN)" or "Language: EN (切中文)", colors.lightGray, colors.white, colors.gray)
        GFX.pill(win, "sync_all",           rx + 2, topY + 15, rw - 4, "↻ 重新同步全部主机", colors.lightGray, colors.lime, colors.gray)
        GFX.squircleBtn(win, "exit_os",     rx + 2, topY + bodyH - 4, rw - 4, 3, "⏻ 退出 Monet Pad OS", nil, colors.red, colors.white, nil, colors.gray)
    else
        GFX.drawCard(win, 2, topY, w - 2, bodyH, colors.gray, colors.black, nil, "系统设置", colors.yellow)
        GFX.drawText(win, 3, topY + 2, string.format("画布: %dx%d", w, h), colors.cyan, colors.gray)
        GFX.drawText(win, 3, topY + 3, "重进存档生效 56x28", colors.yellow, colors.gray, w - 4)
        local th = CTX.THEMES[osState.themeIdx]
        GFX.pill(win, "set_theme", 3, topY + 5, w - 4, "主题: " .. (CONFIG.ENABLE_CN_UI and th.cn or th.name), colors.blue, colors.yellow, colors.gray)
        GFX.pill(win, "set_lang",  3, topY + 7, w - 4, CONFIG.ENABLE_CN_UI and "语言: 中文" or "Lang: EN", colors.lightGray, colors.white, colors.gray)
        GFX.pill(win, "sync_all",  3, topY + 9, w - 4, "↻ 同步全部主机", colors.lightGray, colors.lime, colors.gray)
        GFX.pill(win, "exit_os",   3, topY + 11, w - 4, "退出系统", colors.red, colors.white, colors.gray)
    end
end

-- ============================================================
-- [统一渲染调度 drawUI]
-- ============================================================
function FN.drawUI()
    if osState.app == "drone" and not FN.isDroneOnline() then
        osState.app = "home"
        FN.setToast(FN.tr("Drone offline", "未检测到无人机信号 (6677)"), 2.0)
    end
    local win, w, h, isBuf = GFX.getCanvas()
    if isBuf then win.setVisible(false) end
    osState.buttons = {}
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    GFX.drawTopBar(win, w)

    local app = osState.app
    if app == "home" then FN.renderHome(win, w, h)
    elseif app == "factory" then FN.renderFactoryApp(win, w, h)
    elseif app == "cart" then FN.renderCartApp(win, w, h)
    elseif app == "vault" then FN.renderVaultApp(win, w, h)
    elseif app == "fluids" then FN.renderFluidsApp(win, w, h)
    elseif app == "music" then FN.renderMusicApp(win, w, h)
    elseif app == "miner" then FN.renderMinerApp(win, w, h)
    elseif app == "drone" then FN.renderDroneApp(win, w, h)
    elseif app == "gemini" then FN.renderGeminiApp(win, w, h)
    else FN.renderSettingsApp(win, w, h) end

    if osState.minerAlert and os.clock() < osState.minerAlert.untilT then
        local al = osState.minerAlert
        local aBg = (al.level == "err") and colors.red or ((al.level == "ok") and colors.lime or colors.orange)
        local aFg = (al.level == "err") and colors.white or colors.black
        GFX.fillRect(win, 1, h - 1, w, 1, aBg)
        GFX.drawText(win, 2, h - 1, "! " .. tostring(al.msg or ""), aFg, aBg, w - 2)
    end

    GFX.drawDock(win, w, h)
    if isBuf then win.setVisible(true) end
end

-- ============================================================
-- [统一按钮交互分发 handleButton]
-- ============================================================
function FN.handleButton(id, arg, clickX, btn)
    local fac, mus = osState.fac, osState.mus
    local prevApp = osState.app

    -- 全局导航与系统控制
    if id == "nav_home" then osState.app = "home"
    elseif id == "open_factory" then osState.app = "factory"; fac.subTab = "list"
    elseif id == "open_factory_live" then osState.app = "factory"; fac.subTab = "live"
    elseif id == "open_cart" then osState.app = "cart"
    elseif id == "open_vault" then osState.app = "vault"; fac.vaultSearching = false; FN.sendFactoryCmd("vault_sync")
    elseif id == "open_fluids" then osState.app = "fluids"; FN.sendFactoryCmd("vault_sync")
    elseif id == "open_kinetic" then osState.app = "fluids"; fac.fluidSubTab = "kinetic"; FN.sendFactoryCmd("vault_sync")
    elseif id == "open_music" then osState.app = "music"
    elseif id == "open_miner" then osState.app = "miner"
    elseif id == "open_gemini" then osState.app = "gemini"; osState.gem.manual = false; osState.gem.mode = "auto"
    elseif id == "open_settings" then osState.app = "settings"
    elseif id == "open_drone" then
        if FN.isDroneOnline() then osState.app = "drone"; FN.sendDroneCmd("ping")
        else FN.setToast("未检测到无人机 (CH 6677)", 2.0) end
    elseif id == "exit_os" then osState.running = false
    elseif id == "set_theme" then
        osState.themeIdx = (osState.themeIdx % #CTX.THEMES) + 1
        GFX.resetCanvas(); GFX.applyPalette(); pcall(term.current().clear)
        local th = CTX.THEMES[osState.themeIdx]
        FN.setToast("◐ 主题: " .. (CONFIG.ENABLE_CN_UI and th.cn or th.name), 1.8)
    elseif id:sub(1, 10) == "set_theme_" then
        local idx = tonumber(id:sub(11))
        if idx and CTX.THEMES[idx] then
            osState.themeIdx = idx
            GFX.resetCanvas(); GFX.applyPalette(); pcall(term.current().clear)
            FN.setToast("◐ 已切换主题: " .. CTX.THEMES[idx].cn, 1.8)
        end
    elseif id == "toggle_local_audio" then
        mus.localAudio = not mus.localAudio
        if not mus.localAudio and CTX.localSpeaker then pcall(CTX.localSpeaker.stop) end
    elseif id == "set_lang" then CONFIG.ENABLE_CN_UI = not CONFIG.ENABLE_CN_UI
    elseif id == "sync_all" then
        FN.findModem()
        FN.sendFactoryCmd("sync_req"); FN.sendMusicCmd("sync_req"); FN.sendDroneCmd("ping")
        FN.setToast("↻ 正在同步全部无线主机...", 2.0)

    -- 工厂 App 交互
    elseif id == "f_sub_list" then fac.subTab = "list"
    elseif id == "f_sub_live" then fac.subTab = "live"
    elseif id == "f_toggle_kb" then fac.touchKb = not fac.touchKb
    elseif id == "fk_close" then fac.touchKb = false; fac.searching = false
    elseif id == "fk_bs" then fac.search = FN.utf8PopChar(fac.search); fac.page = 1
    elseif id:sub(1, 6) == "fk_ch_" then fac.search = (fac.search or "") .. id:sub(7); fac.page = 1
    elseif id == "f_toggle_craftable" then fac.onlyCraftable = not fac.onlyCraftable; fac.page = 1
    elseif id == "f_page_scrub" and btn and arg and arg > 1 and clickX then
        local r = math.max(0, math.min(1, (clickX - btn.x1) / math.max(1, btn.x2 - btn.x1)))
        fac.page = math.max(1, math.min(arg, math.floor(r * (arg - 1) + 0.5) + 1))
    elseif id == "f_qty_slider" and btn and clickX then
        local r = math.max(0, math.min(1, (clickX - btn.x1) / math.max(1, btn.x2 - btn.x1)))
        local idx = math.max(1, math.min(#CTX.SLIDER_STEPS, math.floor(r * (#CTX.SLIDER_STEPS - 1) + 0.5) + 1))
        fac.qty = CTX.SLIDER_STEPS[idx]
    elseif id:sub(1, 7) == "f_qset_" then
        local v = tonumber(id:sub(8)); if v ~= nil then fac.qty = v end
    elseif id:sub(1, 6) == "f_cat_" then
        fac.category = id:sub(7); fac.page = 1; fac.searching = false
        if fac.category ~= "all" and (fac.dirLevel == "subcats" or fac.dirLevel == "fav") then
            if fac.dirLevel == "fav" then fac.modFilter = "all" end
            fac.subCat = "__ALL__"; fac.dirLevel = "items"
        end
    elseif id == "f_dir_fav" then fac.modFilter = "fav"; fac.subCat = nil; fac.dirLevel = "fav"; fac.page = 1; fac.searching = false
    elseif id == "f_open_dirs" then fac.dirLevel = "mods"; fac.subCat = nil; fac.page = 1; fac.searching = false
    elseif id:sub(1, 11) == "f_pick_mod_" then
        fac.modFilter = id:sub(12)
        fac.subCat = (fac.category ~= "all") and "__ALL__" or nil
        fac.dirLevel = (fac.category ~= "all") and "items" or "subcats"
        fac.page = 1; fac.searching = false
    elseif id == "f_dir_back_subs" then fac.subCat = nil; fac.dirLevel = "subcats"; fac.page = 1
    elseif id:sub(1, 6) == "f_sub_" then fac.subCat = id:sub(7); fac.dirLevel = "items"; fac.page = 1
    elseif id:sub(1, 6) == "f_sel_" then fac.selectedIdx = tonumber(id:sub(7)) or 1; fac.searching = false
    elseif id == "f_focus_search" then fac.searching = not fac.searching
    elseif id == "f_clear_search" then fac.search = ""; fac.searching = false; fac.page = 1
    elseif id == "f_fav" then
        local r = fac.recipes[fac.selectedIdx]
        if r then
            local was = FN.isPadFav(r)
            fac.favs[r.name] = (not was) and true or nil
            if r.output then fac.favs["out:" .. tostring(r.output)] = (not was) and true or nil end
            FN.sendFactoryCmd("toggle_fav", { name = r.name, output = r.output })
            FN.setToast((not was) and ("★ " .. FN.recLabel(r)) or "已取消置顶", 1.8)
        end
    elseif id == "f_prev_p" then fac.page = math.max(1, fac.page - 1)
    elseif id == "f_next_p" then fac.page = fac.page + 1
    elseif id == "f_m16" then fac.qty = math.max(0, fac.qty - 16)
    elseif id == "f_m1"  then fac.qty = math.max(0, fac.qty - 1)
    elseif id == "f_p1"  then fac.qty = fac.qty + 1
    elseif id == "f_p16" then fac.qty = fac.qty + 16
    elseif id == "f_toggle_dest" then FN.sendFactoryCmd("toggle_dest")
    elseif id == "f_dest_str" then FN.sendFactoryCmd("dest_storage")
    elseif id == "f_dest_chs" then
        if fac.hasChest then FN.sendFactoryCmd("dest_chest") else FN.setToast("主机未设出货箱", 2.0) end
    elseif id == "f_add_cart" then
        local rec = fac.recipes[fac.selectedIdx]
        if rec and not rec.missing then
            FN.sendFactoryCmd("add_cart", { recIdx = fac.selectedIdx, qty = fac.qty })
            FN.setToast("+" .. (fac.qty > 0 and fac.qty or CONFIG.DEFAULT_QTY) .. " " .. FN.recLabel(rec), 1.8)
        end
    elseif id == "f_cart_clear" then FN.sendFactoryCmd("cart_clear")
    elseif id == "f_cprev" then fac.cartPage = math.max(1, fac.cartPage - 1)
    elseif id == "f_cnext" then fac.cartPage = fac.cartPage + 1
    elseif id:sub(1, 7) == "f_csub_" then FN.sendFactoryCmd("cart_sub", { idx = tonumber(id:sub(8)) })
    elseif id:sub(1, 7) == "f_cadd_" then FN.sendFactoryCmd("cart_add", { idx = tonumber(id:sub(8)) })
    elseif id:sub(1, 7) == "f_cdel_" then FN.sendFactoryCmd("cart_del", { idx = tonumber(id:sub(8)) })
    elseif id == "f_start_one" then
        local rec = fac.recipes[fac.selectedIdx]
        if rec and not rec.missing then
            if fac.hostMode == "run" then
                FN.sendFactoryCmd("add_cart", { recIdx = fac.selectedIdx, qty = fac.qty })
                FN.setToast("已追加至队列: " .. FN.recLabel(rec), 2.0)
            else
                FN.sendFactoryCmd("start_single", { recIdx = fac.selectedIdx, qty = fac.qty })
                FN.setToast("已开产: " .. FN.recLabel(rec), 2.0)
            end
        end
    elseif id == "f_start_cart" then
        if #fac.cart > 0 then FN.sendFactoryCmd("start_cart"); osState.app = "factory"; FN.setToast("队列生产已启动", 2.0) end
    elseif id == "f_stop" then fac.stopRequested = true; FN.sendFactoryCmd("stop")

    -- 全仓与蛙港速递交互
    elseif id == "v_sync" then FN.sendFactoryCmd("vault_sync"); FN.setToast("同步仓储中...", 1.8)
    elseif id == "v_toggle_kb" then fac.vaultTouchKb = not fac.vaultTouchKb
    elseif id == "vk_close" then fac.vaultTouchKb = false; fac.vaultSearching = false
    elseif id == "vk_bs" then fac.vaultSearch = FN.utf8PopChar(fac.vaultSearch); fac.vaultPage = 1
    elseif id:sub(1, 6) == "vk_ch_" then fac.vaultSearch = (fac.vaultSearch or "") .. id:sub(7); fac.vaultPage = 1
    elseif id == "v_search" then fac.vaultSearching = not fac.vaultSearching
    elseif id == "v_clear" then fac.vaultSearch = ""; fac.vaultSearching = false; fac.vaultPage = 1
    elseif id == "v_prev" then fac.vaultPage = math.max(1, fac.vaultPage - 1)
    elseif id == "v_next" then fac.vaultPage = fac.vaultPage + 1
    elseif id == "v_page_scrub" and btn and arg and arg > 1 and clickX then
        local r = math.max(0, math.min(1, (clickX - btn.x1) / math.max(1, btn.x2 - btn.x1)))
        fac.vaultPage = math.max(1, math.min(arg, math.floor(r * (arg - 1) + 0.5) + 1))
    elseif id == "v_qty_slider" and btn and clickX then
        local r = math.max(0, math.min(1, (clickX - btn.x1) / math.max(1, btn.x2 - btn.x1)))
        local idx = math.max(1, math.min(#CTX.VSLIDER_STEPS, math.floor(r * (#CTX.VSLIDER_STEPS - 1) + 0.5) + 1))
        fac.vaultQty = CTX.VSLIDER_STEPS[idx]
    elseif id == "vq_m16" then fac.vaultQty = math.max(1, fac.vaultQty - 16)
    elseif id == "vq_m1"  then fac.vaultQty = math.max(1, fac.vaultQty - 1)
    elseif id == "vq_p1"  then fac.vaultQty = fac.vaultQty + 1
    elseif id == "vq_p16" then fac.vaultQty = fac.vaultQty + 16
    elseif id:sub(1, 6) == "v_sel_" then
        local idx = tonumber(id:sub(7)); local fl = FN.getFilteredPadVault()
        if idx and fl[idx] then fac.vaultSelId = fl[idx].id; fac.vaultSearching = false end
    elseif id == "v_pickup" then
        if fac.vaultSelId then FN.sendFactoryCmd("vault_pickup", { itemId = fac.vaultSelId, qty = fac.vaultQty }); FN.setToast("正在远程取货...", 2.0) end
    elseif id == "v_deposit" then FN.sendFactoryCmd("vault_deposit"); FN.setToast("正在存回主仓...", 2.0)
    elseif id == "v_defrag" then FN.sendFactoryCmd("vault_defrag"); FN.setToast("已发送远程一键理仓！", 2.2)
    elseif id == "v_exp_prev" then
        local addrs = (type(fac.expressAddrs) == "table" and #fac.expressAddrs > 0) and fac.expressAddrs or { "工地" }
        fac.expressAddrIdx = ((fac.expressAddrIdx - 2) % #addrs) + 1
    elseif id == "v_exp_next" then
        local addrs = (type(fac.expressAddrs) == "table" and #fac.expressAddrs > 0) and fac.expressAddrs or { "工地" }
        fac.expressAddrIdx = (fac.expressAddrIdx % #addrs) + 1
    elseif id == "v_exp_send" then
        if fac.vaultSelId and fac.expressReady then
            local addrs = (type(fac.expressAddrs) == "table" and #fac.expressAddrs > 0) and fac.expressAddrs or { "工地" }
            local curAddr = addrs[fac.expressAddrIdx] or addrs[1]
            local selName = fac.vaultSelId
            for _, it in ipairs(fac.vaultItems or {}) do if it.id == fac.vaultSelId then selName = it.name or selName; break end end
            FN.sendFactoryCmd("express_send", { itemId = fac.vaultSelId, name = selName, qty = fac.vaultQty, addr = curAddr })
            FN.setToast("蛙港速递 -> " .. curAddr, 2.2)
        end
    elseif id == "v_sub_toggle" then fac.vaultSubView = (fac.vaultSubView == "items") and "kits" or "items"; fac.vaultSearching = false
    elseif id == "v_open_dirs" then fac.vaultDirLevel = "mods"; fac.vaultPage = 1; fac.vaultSearching = false
    elseif id == "v_dir_all_flat" then fac.vaultModFilter = "all"; fac.vaultSubCat = nil; fac.vaultDirLevel = "items"; fac.vaultPage = 1
    elseif id:sub(1, 11) == "v_pick_mod_" then
        local ch = id:sub(12); fac.vaultModFilter = ch; fac.vaultSubCat = nil
        fac.vaultDirLevel = (ch == "__vfav__" or ch == "__vrecent__") and "items" or "subcats"; fac.vaultPage = 1
    elseif id == "v_sub_back" then fac.vaultSubCat = nil; fac.vaultDirLevel = "subcats"; fac.vaultPage = 1
    elseif id:sub(1, 6) == "v_sub_" then fac.vaultSubCat = id:sub(7); fac.vaultDirLevel = "items"; fac.vaultPage = 1
    elseif id == "v_top_hogs" then fac.vaultTopHogs = not fac.vaultTopHogs; fac.vaultPage = 1
    elseif id == "v_toggle_vfav" and fac.vaultSelId then
        fac.vaultFavs = fac.vaultFavs or {}
        fac.vaultFavs[fac.vaultSelId] = (not fac.vaultFavs[fac.vaultSelId]) and true or nil
        FN.sendFactoryCmd("vault_toggle_vfav", { itemId = fac.vaultSelId })
    elseif id:sub(1, 7) == "vk_sel_" then fac.kitSelIdx = tonumber(id:sub(8)) or 1
    elseif id == "v_kit_take" and fac.kitList[fac.kitSelIdx] then FN.sendFactoryCmd("kit_take", { kitIdx = fac.kitSelIdx }); FN.setToast("正在整包取货...", 2.0)
    elseif id == "v_kit_express" and fac.kitList[fac.kitSelIdx] and fac.expressReady then
        local addrs = (type(fac.expressAddrs) == "table" and #fac.expressAddrs > 0) and fac.expressAddrs or { "工地" }
        FN.sendFactoryCmd("kit_express", { kitIdx = fac.kitSelIdx, addr = addrs[fac.expressAddrIdx] or addrs[1] })
        FN.setToast("整套速递 -> " .. (addrs[fac.expressAddrIdx] or addrs[1]), 2.2)
    elseif id == "v_kit_cart" and fac.kitList[fac.kitSelIdx] then FN.sendFactoryCmd("kit_cart", { kitIdx = fac.kitSelIdx }); FN.setToast("缺件已加入购物车", 2.0)
    elseif id == "v_craft_now" and fac.vaultSelId then
        local rIdx, rec = FN.findPadRecipeForItem(fac.vaultSelId)
        if rIdx and rec and not rec.missing then FN.sendFactoryCmd("start_single", { recIdx = rIdx, qty = fac.vaultQty }); FN.setToast("已补产: " .. FN.recLabel(rec), 2.0) end
    elseif id == "v_craft_cart" and fac.vaultSelId then
        local rIdx, rec = FN.findPadRecipeForItem(fac.vaultSelId)
        if rIdx and rec and not rec.missing then FN.sendFactoryCmd("add_cart", { recIdx = rIdx, qty = fac.vaultQty }); FN.setToast("已加购: " .. FN.recLabel(rec), 2.0) end

    -- 流体与动力调速交互
    elseif id == "fl_tab_fld" then fac.fluidSubTab = "fluids"
    elseif id == "fl_tab_kin" then fac.fluidSubTab = "kinetic"; FN.sendFactoryCmd("vault_sync")
    elseif id == "vf_prev" then fac.fluidPage = math.max(1, (fac.fluidPage or 1) - 1)
    elseif id == "vf_next" then fac.fluidPage = (fac.fluidPage or 1) + 1
    elseif id == "kin_prev" then fac.kinPage = math.max(1, (fac.kinPage or 1) - 1)
    elseif id == "kin_next" then fac.kinPage = (fac.kinPage or 1) + 1
    elseif id == "pad_toggle_idle0" then
        if fac.kinetic then fac.kinetic.idleZero = not fac.kinetic.idleZero end
        FN.sendFactoryCmd("toggle_idle_zero")
        FN.setToast((fac.kinetic and fac.kinetic.idleZero) and "待机 0 速: 已开" or "待机 0 速: 已关", 1.8)
    elseif id:sub(1, 7) == "pad_sc_" then
        local act, idxStr = id:match("^pad_sc_([a-z0-9]+)_(%d+)$")
        local idx = tonumber(idxStr)
        if act and idx then
            local mode, delta
            if act == "m64" then mode, delta = "step", -64
            elseif act == "m16" then mode, delta = "step", -16
            elseif act == "p16" then mode, delta = "step", 16
            elseif act == "p64" then mode, delta = "step", 64
            elseif act == "inv" then mode = "invert"
            elseif act == "stp" then mode = "stop" end
            if mode then
                for _, c in ipairs((fac.kinetic and fac.kinetic.ctrlList) or {}) do
                    if (c.idx or 0) == idx then
                        local cur = c.target or 0
                        if mode == "step" then c.target = math.max(-256, math.min(256, cur + delta))
                        elseif mode == "invert" and cur ~= 0 then c.target = -cur
                        elseif mode == "stop" then c.target = 0 end
                        break
                    end
                end
                FN.sendFactoryCmd("speed_ctrl", { idx = idx, mode = mode, delta = delta })
            end
        end

    -- 音乐 App 交互
    elseif id == "m_sub_player" then mus.subTab = "player"
    elseif id == "m_sub_queue"  then mus.subTab = "queue"
    elseif id == "m_sync" then FN.sendMusicCmd("sync_req"); FN.setToast("同步点唱机...", 1.8)
    elseif id == "m_prev" then FN.sendMusicCmd("prev")
    elseif id == "m_next" then FN.sendMusicCmd("next")
    elseif id == "m_stop" then FN.sendMusicCmd("stop")
    elseif id == "m_mode" then FN.sendMusicCmd("mode")
    elseif id == "m_speed" then FN.sendMusicCmd("speed")
    elseif id == "m_vdn" then FN.sendMusicCmd("vol_dn")
    elseif id == "m_vup" then FN.sendMusicCmd("vol_up")
    elseif id == "m_toggle" then
        if not mus.playing then FN.sendMusicCmd("play_idx", mus.selectedIdx) else FN.sendMusicCmd("toggle") end
    elseif id == "m_fld_up" then mus.browsePath = FN.padFolderParentPath(mus.browsePath or ""); mus.folderPage = 1
    elseif id == "m_fld_back" then mus.listView = "folders"; mus.folderPage = 1
    elseif id == "m_bdir" and type(arg) == "table" then
        if arg.kind == "dir" then mus.browsePath = arg.path; mus.listView = "folders"; mus.folderPage = 1
        else mus.folderFilter = arg.path or "ALL"; mus.folderRecursive = (arg.recursive == true); mus.listView = "songs"; mus.page = 1 end
    elseif id == "m_fprev_p" then mus.folderPage = math.max(1, (mus.folderPage or 1) - 1)
    elseif id == "m_fnext_p" then mus.folderPage = (mus.folderPage or 1) + 1
    elseif id == "m_prev_p" then mus.page = math.max(1, (mus.page or 1) - 1)
    elseif id == "m_next_p" then mus.page = (mus.page or 1) + 1
    elseif id:sub(1, 7) == "m_song_" then
        local idx = tonumber(id:sub(8))
        if idx then
            if mus.selectedIdx == idx then FN.sendMusicCmd("play_idx", idx); mus.subTab = "player"
            else mus.selectedIdx = idx end
        end

    -- 矿队调度交互
    elseif id == "mn_tab_over"  then osState.miner.subTab = "overview"; osState.miner.calMode = false
    elseif id == "mn_tab_list"  then osState.miner.subTab = "turtles";  osState.miner.calMode = false
    elseif id == "mn_tab_track" then osState.miner.subTab = "track"
    elseif id == "mn_tab_loot"  then osState.miner.subTab = "loot";     osState.miner.calMode = false
    elseif id == "mn_sel" and arg then osState.miner.selId = arg
    elseif id == "mn_sel_track" and osState.miner.selId then osState.miner.subTab = "track"; osState.miner.calMode = false
    elseif id == "mn_all_resume" then FN.sendMinerCmd("all", "resume"); FN.setToast("已发全队继续", 1.8)
    elseif id == "mn_all_pause"  then FN.sendMinerCmd("all", "pause");  FN.setToast("已发全队暂停", 1.8)
    elseif id == "mn_all_recall" then FN.sendMinerCmd("all", "recall"); FN.setToast("已发全队召回", 2.0)
    elseif id == "mn_clr_alerts" then osState.miner.alerts = {}
    elseif id == "mn_sel_toggle" and osState.miner.selId then
        local st = osState.miner.turtles[osState.miner.selId]
        local act = (st and st.paused) and "resume" or "pause"
        FN.sendMinerCmd(osState.miner.selId, act)
    elseif id == "mn_sel_recall" and osState.miner.selId then FN.sendMinerCmd(osState.miner.selId, "recall")
    elseif id == "mn_tr_prev" or id == "mn_tr_next" then
        local ord = osState.miner.order
        if #ord > 0 then
            local curI = 1
            for i, tid in ipairs(ord) do if tid == osState.miner.selId then curI = i; break end end
            curI = (id == "mn_tr_prev") and ((curI <= 1) and #ord or (curI - 1)) or ((curI >= #ord) and 1 or (curI + 1))
            osState.miner.selId = ord[curI]
        end
    elseif id == "mn_tr_sound" then osState.miner.sonarSound = not osState.miner.sonarSound
    elseif id == "mn_tr_gps" then
        if FN.tryPollGps(0.8) then FN.setToast("GPS 定位成功!", 2.0) else osState.miner.gpsOk = false; FN.setToast("未检测到 GPS 基站", 2.2) end
    elseif id == "mn_tr_cal" then
        local d = osState.miner.dock or { x = 0, y = 64, z = 0, dir = 0 }
        osState.miner.calBuf = { x = tostring(d.x or 0), y = tostring(d.y or 64), z = tostring(d.z or 0), dir = d.dir or 0 }
        osState.miner.calMode = true; osState.miner.calField = "x"
    elseif id == "mn_cal_x" then osState.miner.calField = "x"
    elseif id == "mn_cal_y" then osState.miner.calField = "y"
    elseif id == "mn_cal_z" then osState.miner.calField = "z"
    elseif id == "mn_cal_dir" then osState.miner.calBuf.dir = ((osState.miner.calBuf.dir or 0) + 1) % 4
    elseif id == "mn_cal_gps" then
        if FN.tryPollGps(1.0) and osState.miner.gpsPos then
            local p = osState.miner.gpsPos
            osState.miner.calBuf.x = tostring(math.floor(p.x + 0.5))
            osState.miner.calBuf.y = tostring(math.floor(p.y + 0.5))
            osState.miner.calBuf.z = tostring(math.floor(p.z + 0.5))
            FN.setToast("已通过 GPS 填入坐标", 2.0)
        else FN.setToast("未检测到 GPS 基站", 2.0) end
    elseif id == "mn_cal_save" then
        local nx, ny, nz = tonumber(osState.miner.calBuf.x), tonumber(osState.miner.calBuf.y), tonumber(osState.miner.calBuf.z)
        if nx and ny and nz then
            osState.miner.dock = { set = true, x = math.floor(nx), y = math.floor(ny), z = math.floor(nz), dir = (osState.miner.calBuf.dir or 0) % 4 }
            FN.saveMinerDock(); osState.miner.calMode = false; osState.miner.calField = nil; FN.setToast("母站 F3 已保存!", 2.0)
        end
    elseif id == "mn_cal_cancel" then osState.miner.calMode = false; osState.miner.calField = nil

    -- PX4 无人机飞控交互
    elseif id == "dr_arm"  then FN.sendDroneCmd(osState.drone.armed and "disarm" or "arm")
    elseif id == "dr_kill" then FN.sendDroneCmd("kill"); FN.setToast("已发送无人机急停!", 2.0)
    elseif id == "dr_here" then FN.sendDroneCmd("here")
    elseif id == "dr_home" then FN.sendDroneCmd("home")
    elseif id == "dr_mode" then FN.sendDroneCmd("mode")
    elseif id == "dr_save_p1" then
        local dr = osState.drone
        dr.wp1 = { x = math.floor((dr.x or 0) + 0.5), y = math.floor((dr.y or 0) + 0.5), z = math.floor((dr.z or 0) + 0.5) }
        FN.setToast(string.format("已存 P1: %d,%d,%d", dr.wp1.x, dr.wp1.y, dr.wp1.z), 2.0)
    elseif id == "dr_go_p1" and osState.drone.wp1 then
        local wp = osState.drone.wp1
        FN.sendDroneCmd("goto", { x = wp.x, y = wp.y, z = wp.z })
        osState.drone.tx, osState.drone.ty, osState.drone.tz = wp.x, wp.y, wp.z
    elseif id == "dr_save_p2" then
        local dr = osState.drone
        dr.wp2 = { x = math.floor((dr.x or 0) + 0.5), y = math.floor((dr.y or 0) + 0.5), z = math.floor((dr.z or 0) + 0.5) }
        FN.setToast(string.format("已存 P2: %d,%d,%d", dr.wp2.x, dr.wp2.y, dr.wp2.z), 2.0)
    elseif id == "dr_go_p2" and osState.drone.wp2 then
        local wp = osState.drone.wp2
        FN.sendDroneCmd("goto", { x = wp.x, y = wp.y, z = wp.z })
        osState.drone.tx, osState.drone.ty, osState.drone.tz = wp.x, wp.y, wp.z
    elseif id:sub(1, 8) == "dr_step_" then osState.drone.stepSize = tonumber(id:sub(9)) or 10
    elseif id:sub(1, 7) == "dr_big_" then
        local axKey, op = id:match("^dr_big_([xyz])_([mp])$")
        if axKey then
            local delta = (osState.drone.stepSize or 10) * ((op == "m") and -1 or 1)
            FN.sendDroneCmd("step", { axis = axKey, delta = delta })
            local tk = "t" .. axKey
            osState.drone[tk] = (osState.drone[tk] or 0) + delta
        end

    -- Gemini 双子伴侣三态交互
    elseif id == "gem_pose_auto" then osState.gem.poseMode = "auto"; FN.setToast("已切换：自动随互动换表情", 1.8)
    elseif id == "gem_pose_1" then osState.gem.poseMode = 1
    elseif id == "gem_pose_2" then osState.gem.poseMode = 2
    elseif id == "gem_pose_3" then osState.gem.poseMode = 3
    elseif id == "gem_poke" then
        osState.gem.patUntil = os.clock() + 4.0
        osState.gem.pokeUntil = os.clock() + 2.5
        osState.gem.heartUntil = 0
        osState.gem.manual = true; osState.gem.mode = "poke"
        osState.gem.quipIdx = (osState.gem.quipIdx or 0) + 1
        if FN.addGemXp(1) then FN.setToast("✦ Gemini 羁绊升至 Lv." .. tostring(osState.gem.lv) .. "!", 2.5) end
        if CTX.localSpeaker and CTX.localSpeaker.playSound then pcall(CTX.localSpeaker.playSound, "minecraft:block.note_block.chime", 0.3, 1.6) end
    elseif id == "gem_heart" then
        osState.gem.heartUntil = os.clock() + 4.0
        osState.gem.pokeUntil = os.clock() + 2.5
        osState.gem.patUntil = 0
        osState.gem.manual = true; osState.gem.mode = "poke"
        osState.gem.quipIdx = (osState.gem.quipIdx or 0) + 1
        if FN.addGemXp(1) then FN.setToast("♥ Gemini 羁绊升至 Lv." .. tostring(osState.gem.lv) .. "!", 2.5)
        else FN.setToast("♥ 收到你的比心啦～", 2.0) end
        if CTX.localSpeaker and CTX.localSpeaker.playNote then pcall(CTX.localSpeaker.playNote, "bell", 0.4, 18) end
    elseif id == "gem_fortune" then
        osState.gem.heartUntil = os.clock() + 4.5
        osState.gem.pokeUntil = os.clock() + 2.5
        osState.gem.patUntil = 0
        osState.gem.mode = "fortune"; osState.gem.manual = false
        local fl = CONFIG.ENABLE_CN_UI and CTX.GEM_FORTUNES_CN or CTX.GEM_FORTUNES_EN
        osState.gem.fortuneTxt = fl[math.random(1, #fl)]
        if FN.addGemXp(2) then FN.setToast("✦ Gemini 羁绊升至 Lv." .. tostring(osState.gem.lv) .. "!", 2.5) end
        if CTX.localSpeaker and CTX.localSpeaker.playNote then pcall(CTX.localSpeaker.playNote, "chime", 0.5, 16) end
    elseif id == "gem_next_song" then FN.sendMusicCmd("next"); osState.gem.patUntil = os.clock() + 2.5; FN.addGemXp(1); FN.setToast("已切到下一首♪", 1.8)
    elseif id == "gem_defrag" then FN.sendFactoryCmd("vault_defrag"); osState.gem.heartUntil = os.clock() + 2.5; FN.addGemXp(1); FN.setToast("已发送一键理仓！", 2.0)
    end

    -- 进出 Gemini 立绘室时无缝切换专用 16 色调色板
    if osState.app ~= prevApp and (osState.app == "gemini" or prevApp == "gemini") then
        GFX.resetCanvas(); GFX.applyPalette(); pcall(term.current().clear)
    end
end

-- ============================================================
-- [自适应帧率主事件循环 CTX.FN.main()]
-- ============================================================
local function needsFastAnim()
    local app = osState.app
    local mus = osState.mus
    if (app == "home" or app == "music") and mus.playing and not mus.paused then return true end
    if app == "drone" then return true end
    if app == "miner" and osState.miner.subTab == "track" then return true end
    if os.clock() < (osState.gem.pokeUntil or 0) or os.clock() < (osState.gem.patUntil or 0) or os.clock() < (osState.gem.heartUntil or 0) then return true end
    return false
end

function FN.main()
    FN.findModem()
    GFX.applyPalette()
    if CTX.modem then
        FN.sendFactoryCmd("sync_req")
        FN.sendMusicCmd("sync_req")
        FN.sendDroneCmd("ping")
    end
    FN.runBootAnimation()
    FN.drawUI()

    local lastSlowTick = os.clock()
    local tickTimer = os.startTimer(needsFastAnim() and 0.14 or 0.85)

    while osState.running do
        local ev, p1, p2, p3, p4, p5 = os.pullEvent()

        if ev == "timer" and p1 == tickTimer then
            osState.animTick = (osState.animTick or 0) + 1
            FN.stepSpectrumAnim()
            local now = os.clock()
            if (now - lastSlowTick) >= 1.0 then
                lastSlowTick = now
                osState.spin = (osState.spin or 0) + 1
                if CTX.modem and (osState.spin % 2 == 0) then
                    if not osState.fac.synced then FN.sendFactoryCmd("sync_req") end
                    if not osState.mus.synced then FN.sendMusicCmd("sync_req") end
                    if not FN.isDroneOnline() then FN.sendDroneCmd("ping") end
                    if osState.app == "miner" and osState.miner.subTab == "track" and osState.miner.gpsOk and (not osState.miner.calMode) then
                        FN.tryPollGps(0.25)
                    end
                end
            end
            FN.drawUI()
            tickTimer = os.startTimer(needsFastAnim() and 0.14 or 0.85)

        elseif ev == "mouse_click" then
            -- 逆序命中，保证浮层/前景胶囊优先于卡片背景命中
            for i = #osState.buttons, 1, -1 do
                local b = osState.buttons[i]
                if p2 >= b.x1 and p2 <= b.x2 and p3 >= b.y1 and p3 <= b.y2 then
                    local mus = osState.mus
                    if b.id == "m_seek_bar" then
                        if mus.playing and (mus.totalBytes or 0) > 0 and b.x2 > b.x1 then
                            mus.draggingSeek = true
                            mus.dragBar = { x1 = b.x1, x2 = b.x2 }
                            mus.dragRatio = math.max(0, math.min(1, (p2 - b.x1) / (b.x2 - b.x1)))
                            FN.drawUI()
                        end
                    elseif b.id == "m_vol_bar" and b.x2 > b.x1 then
                        mus.draggingVol = true
                        mus.dragVolBar = { x1 = b.x1, x2 = b.x2, winMin = b.winMin or 0 }
                        local r = math.max(0, math.min(1, (p2 - b.x1) / (b.x2 - b.x1)))
                        local pct = math.max(3, math.min(200, (b.winMin or 0) + r * 100))
                        local v = math.max(0.1, math.min(6.0, math.floor((pct / 100 * 3.0) * 10 + 0.5) / 10))
                        mus.volume = v; FN.sendMusicCmd("vol_set", v); FN.drawUI()
                    else
                        FN.handleButton(b.id, b.arg, p2, b)
                        FN.drawUI()
                    end
                    break
                end
            end

        elseif ev == "mouse_drag" then
            local mus = osState.mus
            if mus.draggingSeek and mus.dragBar and mus.dragBar.x2 > mus.dragBar.x1 then
                mus.dragRatio = math.max(0, math.min(1, (p2 - mus.dragBar.x1) / (mus.dragBar.x2 - mus.dragBar.x1)))
                FN.drawUI()
            elseif mus.draggingVol and mus.dragVolBar and mus.dragVolBar.x2 > mus.dragVolBar.x1 then
                local b = mus.dragVolBar
                local r = math.max(0, math.min(1, (p2 - b.x1) / (b.x2 - b.x1)))
                local pct = math.max(3, math.min(200, (b.winMin or 0) + r * 100))
                local v = math.max(0.1, math.min(6.0, math.floor((pct / 100 * 3.0) * 10 + 0.5) / 10))
                mus.volume = v; FN.sendMusicCmd("vol_set", v); FN.drawUI()
            end

        elseif ev == "mouse_up" then
            local mus = osState.mus
            if mus.draggingSeek then
                local r = math.max(0, math.min(1, mus.dragRatio or 0))
                mus.draggingSeek = false; mus.dragBar = nil
                if mus.playing and (mus.totalBytes or 0) > 0 then
                    mus.posBytes = math.floor(r * mus.totalBytes)
                    FN.sendMusicCmd("seek", r)
                end
                FN.drawUI()
            end
            if mus.draggingVol then mus.draggingVol = false; mus.dragVolBar = nil end

        elseif ev == "mouse_scroll" then
            local app = osState.app
            if app == "factory" and osState.fac.subTab == "list" then osState.fac.page = math.max(1, osState.fac.page + p1); FN.drawUI()
            elseif app == "cart" then osState.fac.cartPage = math.max(1, osState.fac.cartPage + p1); FN.drawUI()
            elseif app == "vault" then osState.fac.vaultPage = math.max(1, osState.fac.vaultPage + p1); FN.drawUI()
            elseif app == "fluids" then osState.fac.fluidPage = math.max(1, (osState.fac.fluidPage or 1) + p1); FN.drawUI()
            elseif app == "music" then
                if #(osState.mus.folders or {}) > 1 and osState.mus.listView ~= "songs" then
                    osState.mus.folderPage = math.max(1, (osState.mus.folderPage or 1) + p1)
                else
                    osState.mus.page = math.max(1, (osState.mus.page or 1) + p1)
                end
                FN.drawUI()
            end

        elseif ev == "term_resize" then
            GFX.resetCanvas(); GFX.applyPalette(); FN.drawUI()

        elseif ev == "char" then
            if osState.app == "miner" and osState.miner.subTab == "track" and osState.miner.calMode and osState.miner.calField then
                if p1:match("^[%-%d]$") then
                    local fld = osState.miner.calField
                    local cur = tostring(osState.miner.calBuf[fld] or "")
                    if cur == "0" and p1 ~= "-" then cur = "" end
                    if #cur < 6 then osState.miner.calBuf[fld] = cur .. p1; FN.drawUI() end
                end
            elseif osState.app == "vault" and osState.fac.vaultSearching then
                osState.fac.vaultSearch = osState.fac.vaultSearch .. p1; osState.fac.vaultPage = 1; FN.drawUI()
            elseif osState.app == "factory" and osState.fac.subTab == "list" and osState.fac.searching then
                osState.fac.search = osState.fac.search .. p1; osState.fac.page = 1; FN.drawUI()
            end

        elseif ev == "paste" and type(p1) == "string" then
            local txt = p1:gsub("[\r\n]+", "")
            if txt ~= "" then
                if osState.app == "vault" and osState.fac.vaultSearching then
                    osState.fac.vaultSearch = osState.fac.vaultSearch .. txt; osState.fac.vaultPage = 1; FN.drawUI()
                elseif osState.app == "factory" and osState.fac.subTab == "list" and osState.fac.searching then
                    osState.fac.search = osState.fac.search .. txt; osState.fac.page = 1; FN.drawUI()
                end
            end

        elseif ev == "key" then
            if osState.app == "miner" and osState.miner.subTab == "track" and osState.miner.calMode and osState.miner.calField then
                local fld = osState.miner.calField
                if p1 == keys.backspace then
                    local cur = tostring(osState.miner.calBuf[fld] or "")
                    osState.miner.calBuf[fld] = (#cur > 1) and cur:sub(1, #cur - 1) or ""; FN.drawUI()
                elseif p1 == keys.enter or p1 == keys.tab then
                    osState.miner.calField = (fld == "x") and "y" or ((fld == "y") and "z" or nil); FN.drawUI()
                elseif p1 == keys.escape then
                    osState.miner.calMode = false; osState.miner.calField = nil; FN.drawUI()
                end
            elseif osState.app == "factory" and osState.fac.subTab == "list" and osState.fac.searching then
                if p1 == keys.backspace then osState.fac.search = FN.utf8PopChar(osState.fac.search); osState.fac.page = 1; FN.drawUI()
                elseif p1 == keys.enter or p1 == keys.escape then osState.fac.searching = false; FN.drawUI() end
            elseif osState.app == "vault" and osState.fac.vaultSearching then
                if p1 == keys.backspace then osState.fac.vaultSearch = FN.utf8PopChar(osState.fac.vaultSearch); osState.fac.vaultPage = 1; FN.drawUI()
                elseif p1 == keys.enter or p1 == keys.escape then osState.fac.vaultSearching = false; FN.drawUI() end
            elseif p1 == keys.slash and osState.app == "factory" and osState.fac.subTab == "list" then
                osState.fac.searching = true; FN.drawUI()
            elseif p1 == keys.slash and osState.app == "vault" then
                osState.fac.vaultSearching = true; FN.drawUI()
            elseif p1 == keys.backspace and osState.app ~= "home" then
                FN.handleButton("nav_home"); FN.drawUI()
            elseif p1 == keys.space and (osState.app == "music" or osState.app == "home") then
                FN.handleButton("m_toggle"); FN.drawUI()
            elseif p1 == keys.t then
                FN.handleButton("set_theme"); FN.drawUI()
            end

        elseif ev == "modem_message" and type(p4) == "table" then
            if FN.handleModemPacket(p2, p4, p5) then
                FN.drawUI()
            end
        end
    end

    if CTX.localSpeaker then pcall(CTX.localSpeaker.stop) end
    GFX.restorePalette()
    term.setBackgroundColor(colors.black)
    term.setTextColor(colors.white)
    term.clear()
    term.setCursorPos(1, 1)
    print("Monet Pad OS shut down.")
end
