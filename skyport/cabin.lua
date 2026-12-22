-- ============================================================
-- 莫奈云港 · 车间 6：驾驶舱、天空与实机渲染
-- 6种第一人称座舱、侧视图、2D蓝图鉴赏、50地点大地图、5合一赌场
-- ============================================================
return function(_ENV)

function SKY.drawSkyline(cv, pw, ph)
    local stg = SKY.getCityStage()
    local base = ph - 4
    -- Stage 1: 旋转探照灯塔
    if stg >= 1 and pw >= 40 then
        local lx = math.floor(pw * 0.24)
        cv:rect(lx, base - 10, 4, 10, colors.gray)
        cv:rect(lx + 1, base - 13, 2, 3, colors.lightGray)
        cv:set(lx + 1, base - 14, colors.yellow); cv:set(lx + 2, base - 14, colors.yellow)
        -- 动态探照光束
        local ang = math.sin(S.simTime * 1.3)
        for k = 1, 7 do
            local bx = math.floor(lx + 2 + ang * k * 2.2)
            local by = base - 14 - math.floor(k * 0.7)
            if k % 2 == 1 then cv:set(bx, by, colors.brown) end
        end
    end
    -- Stage 2: 莫奈工业钟楼
    if stg >= 2 and pw >= 60 then
        local cx = math.floor(pw * 0.48)
        cv:rect(cx, base - 14, 6, 14, colors.gray)
        cv:rect(cx + 1, base - 17, 4, 3, colors.blue)
        cv:rect(cx + 2, base - 12, 2, 2, colors.yellow) -- 暖琥珀钟盘
        cv:set(cx + 2, base - 7, colors.orange); cv:set(cx + 3, base - 4, colors.orange)
    end
    -- Stage 3: 悬浮风力涡轮塔
    if stg >= 3 and pw >= 80 then
        local tx = math.floor(pw * 0.68)
        cv:rect(tx, base - 13, 2, 13, colors.lightGray)
        local phs = math.floor(S.simTime * 6) % 2
        if phs == 0 then
            cv:rect(tx - 3, base - 13, 8, 1, colors.lightBlue)
            cv:rect(tx, base - 16, 1, 7, colors.lightBlue)
        else
            for d = -2, 2 do
                cv:set(tx + d, base - 13 + d, colors.lightBlue)
                cv:set(tx + d, base - 13 - d, colors.lightBlue)
            end
        end
        cv:set(tx, base - 13, colors.cyan)
    end
    -- Stage 4: 云港金融霓虹主塔
    if stg >= 4 and pw >= 90 then
        local sx = math.floor(pw * 0.80)
        cv:rect(sx, base - 18, 8, 18, colors.gray)
        cv:rect(sx + 2, base - 22, 4, 4, colors.blue)
        cv:rect(sx + 3, base - 25, 2, 3, colors.lime)
        for wy = base - 16, base - 4, 3 do
            cv:set(sx + 2, wy, colors.lime); cv:set(sx + 5, wy, colors.orange)
        end
    end
end

function SKY.drawFlagship(cv, sxScale, syScale)
    local fl = S.flagship
    if not fl then return end
    local x = math.floor(fl.x * sxScale)
    local y = math.floor((fl.y + math.sin(S.simTime * 2.0) * 1.1) * syScale)
    local pCol = (SKY.PAINTS[fl.paintIdx] or SKY.PAINTS[1]).col
    local tCol = (SKY.TRAILS[fl.trailIdx] or SKY.TRAILS[1]).col
    local hId = (SKY.HULLS[fl.hullIdx] or SKY.HULLS[1]).id
    if hId == "monet" or hId == "orient" or hId == "bio_ark" then
        cv:fillEllipse(x, y, 10, 3.2, (hId == "bio_ark") and colors.lime or pCol)
        cv:rect(x - 6, y - 3, 12, 1, (hId == "orient") and colors.red or colors.white)
        cv:rect(x - 9, y, 19, 1, colors.yellow)
        cv:rect(x - 4, y + 3, 9, 1, colors.lightGray)
        cv:rect(x - 12, y, 2, 1, tCol); cv:set(x + 11, y, colors.white)
    elseif hId == "dread" or hId == "gunboat" or hId == "frigate" then
        cv:fillEllipse(x, y, 8.5, 2.6, pCol)
        cv:rect(x - 5, y - 3, 11, 1, colors.orange)
        cv:rect(x - 5, y + 2, 11, 2, colors.brown)
        cv:rect(x - 10, y, 2, 1, tCol)
    elseif hId == "balloon" then
        cv:fillCircle(x, y - 2, 3.4, pCol)
        cv:rect(x - 1, y + 2, 3, 2, colors.brown)
        cv:set(x, y + 1, colors.orange)
    elseif hId == "zep" or hId == "twin_zep" or hId == "cargo_zep" or hId == "mail_zep" or hId == "blimp" then
        cv:fillEllipse(x, y, 8, 2.2, pCol)
        cv:rect(x - 6, y + 2, 13, 1, colors.lightGray)
        cv:rect(x - 2, y + 3, 5, 1, colors.brown)
        cv:set(x + 9, y, tCol); cv:set(x - 9, y, tCol)
    else
        cv:rect(x - 6, y, 12, 2, pCol)
        cv:rect(x - 2, y - 2, 5, 1, colors.white)
        cv:set(x - 7, y, tCol); cv:set(x + 7, y, colors.yellow)
    end
end


function SKY.getEffectiveSky()
    if S.skyMode == "blue" or S.skyMode == "sunset" or S.skyMode == "black" or S.skyMode == "aurora" then return S.skyMode end
    local dp = S.dayPhase or 0
    if dp >= 0.16 and dp < 0.50 then return "blue"
    elseif dp >= 0.50 and dp < 0.66 then return "sunset"
    else
        -- 极光仅在地图偏北的雪原 / 冻土地界夜晚才会出现，其他地区夜晚为纯净星空！
        local curN = SKY.MAP_NODES[(S.worldMap and S.worldMap.curNode) or 1] or SKY.MAP_NODES[1]
        local bId = SKY.getBiome(curN.x, curN.y)
        local inNorthSnow = (bId == "snow" or bId == "taiga" or (curN.y or 130) < 72)
        if inNorthSnow then
            local w = WEATHERS[S.weatherIdx] or WEATHERS[1]
            if w.id == "aurora" or (math.floor((S.simTime or 0) / 40) % 2 == 0) then return "aurora" end
        end
        return "black"
    end
end

-- 通用窗外活天空渲染器：蔚蓝晴空 / 深邃黑夜星空 / 翡翠极光绿 + 云朵 + 流星 + 烟花
function SKY.drawWindowSky(cv, x1, y1, x2, y2)
    local mode = SKY.getEffectiveSky()
    local curWth = WEATHERS[S.weatherIdx] or WEATHERS[1]
    local sw, sh = x2 - x1 + 1, y2 - y1 + 1
    if sw <= 0 or sh <= 0 then return end

    if mode == "sunset" then
        -- 【Keep Driving 黄金日落渐变】：暮光紫 -> 粉霞 -> Braun信号橙 -> 琥珀暖金 (2x2抖动过渡!)
        local b1 = math.floor(sh * 0.22)
        local b2 = math.floor(sh * 0.42)
        local b3 = math.floor(sh * 0.64)
        local b4 = math.floor(sh * 0.84)
        cv:ditherRect(x1, y1,      sw, b1,          colors.black,  colors.purple, 2)
        cv:ditherRect(x1, y1 + b1, sw, b2 - b1,     colors.purple, colors.pink,   2)
        cv:ditherRect(x1, y1 + b2, sw, b3 - b2,     colors.pink,   colors.orange, 2)
        cv:ditherRect(x1, y1 + b3, sw, b4 - b3,     colors.orange, colors.yellow, 2)
        cv:rect(      x1, y1 + b4, sw, sh - b4 + 1, colors.yellow)
        local sunX, sunY = x1 + math.floor(sw * 0.74), y1 + b3 - 1
        cv:fillCircle(sunX, sunY, 4.2, colors.orange)
        cv:fillCircle(sunX, sunY, 3.0, colors.yellow)
        cv:fillCircle(sunX, sunY, 1.6, colors.white)
        for k = 1, 4 do
            local spd = (S.throttle or 2) * 1.4 + k * 0.6
            local cx = x1 + ((math.floor(S.simTime * spd + k * 39)) % math.max(12, sw + 18)) - 12
            local cy = y1 + 3 + ((k * 5) % math.max(4, math.floor(sh * 0.48)))
            local rx = 6 + (k % 3) * 3
            cv:fillEllipse(cx + rx, cy + 1, rx, 1.4, colors.purple)
            cv:fillEllipse(cx + rx, cy, rx - 1, 1.6, colors.orange)
            cv:fillEllipse(cx + rx - 1, cy - 1, math.max(2, math.floor(rx * 0.55)), 1.2, colors.yellow)
        end
    elseif mode == "blue" then
        -- 【北欧晴空大气透视】：深峡湾蓝天顶 -> 抖动过渡 -> 清朗天青 -> 远方薄雾
        local b1 = math.floor(sh * 0.24)
        local b2 = math.floor(sh * 0.46)
        local b3 = math.floor(sh * 0.72)
        local b4 = math.floor(sh * 0.88)
        cv:rect(      x1, y1,      sw, b1,          colors.blue)
        cv:ditherRect(x1, y1 + b1, sw, b2 - b1,     colors.blue, colors.cyan,      2)
        cv:rect(      x1, y1 + b2, sw, b3 - b2,     colors.cyan)
        cv:ditherRect(x1, y1 + b3, sw, b4 - b3,     colors.cyan, colors.lightBlue, 2)
        cv:rect(      x1, y1 + b4, sw, sh - b4 + 1, colors.lightBlue)
        local sunX, sunY = x2 - math.max(6, math.floor(sw * 0.16)), y1 + 4
        cv:fillCircle(sunX, sunY, 3.2, colors.yellow)
        cv:fillCircle(sunX, sunY, 1.8, colors.white)
        for k = 1, 4 do
            local spd = (S.throttle or 2) * 1.8 + k * 0.7
            local cx = x1 + ((math.floor(S.simTime * spd + k * 33)) % math.max(12, sw + 18)) - 12
            local cy = y1 + 3 + ((k * 5) % math.max(4, math.floor(sh * 0.52)))
            local rx = 6 + (k % 3) * 2.5
            cv:fillEllipse(cx + rx, cy + 1, rx, 1.4, colors.lightBlue)
            cv:fillEllipse(cx + rx, cy, rx - 0.5, 1.7, colors.white)
            cv:fillEllipse(cx + rx - 2, cy - 1, math.max(2, rx * 0.5), 1.3, colors.white)
        end
    else
        -- 【北欧深邃星夜】：板岩炭夜 + 底部峡湾蓝地平线微光 + 精雕弯月繁星
        local bLow = math.floor(sh * 0.76)
        cv:rect(x1, y1, sw, bLow, colors.black)
        cv:ditherRect(x1, y1 + bLow, sw, sh - bLow + 1, colors.black, colors.blue, 1)
        local moonX, moonY = x2 - math.max(6, math.floor(sw * 0.15)), y1 + 4
        cv:fillCircle(moonX, moonY, 3.0, colors.yellow)
        cv:fillCircle(moonX + 1.8, moonY - 0.8, 2.7, colors.black)
        for _, st in ipairs(S.stars) do
            local sx = x1 + (math.floor(st.x * 1.3) % sw)
            local sy = y1 + (math.floor(st.y * 0.9) % sh)
            local tw = math.sin(S.simTime * 2.4 + st.phase)
            if tw > -0.25 then
                cv:set(sx, sy, (tw > 0.65) and colors.white or colors.lightBlue)
            end
        end
        -- 翡翠极光绿：多层流动光幕 (深松绿 + 亮翡翠青绿 + 天青微光)
        if mode == "aurora" then
            for gx = x1, x2 do
                local wave = math.sin(gx * 0.09 + S.simTime * 1.6) * 2.6 + math.cos(gx * 0.04 - S.simTime * 0.9) * 1.8
                local topY = clamp(math.floor(y1 + 2 + wave), y1, y2)
                local bandH = math.min(6, y2 - topY + 1)
                for dy = 0, bandH - 1 do
                    local py = topY + dy
                    if py >= y1 and py <= y2 then
                        if dy == 0 then cv:set(gx, py, colors.cyan)
                        elseif dy <= 2 then cv:set(gx, py, colors.lime)
                        elseif dy <= 4 then cv:set(gx, py, colors.green)
                        elseif (gx + math.floor(S.simTime * 4)) % 3 == 0 then cv:set(gx, py, colors.purple) end
                    end
                end
            end
        end
    end

    -- 窗外远景巡航小空艇剪影
    local dSpd = (S.throttle or 2) * 2.5 + 3
    local dx = x1 + (math.floor(S.simTime * dSpd) % math.max(12, sw + 12)) - 6
    local dy = y1 + math.max(2, math.floor(sh * 0.62))
    if dx >= x1 + 2 and dx <= x2 - 4 and dy <= y2 - 1 then
        cv:rect(dx, dy, 5, 2, mode == "blue" and colors.gray or colors.lightGray)
        cv:set(dx + 5, dy, colors.orange)
    end

    -- 流星划过 (黑夜/极光 · 5像素渐变光迹)
    if S.shootingStar and mode ~= "blue" then
        local ss = S.shootingStar
        local sx, sy = math.floor(ss.x), math.floor(ss.y)
        if sx >= x1 and sx <= x2 and sy >= y1 and sy <= y2 then
            cv:set(sx, sy, colors.white)
            if sx - 1 >= x1 and sy - 1 >= y1 then cv:set(sx - 1, sy - 1, colors.yellow) end
            if sx - 2 >= x1 and sy - 2 >= y1 then cv:set(sx - 2, sy - 2, colors.cyan) end
            if sx - 3 >= x1 and sy - 3 >= y1 then cv:set(sx - 3, sy - 3, colors.lightBlue) end
            if sx - 4 >= x1 and sy - 4 >= y1 then cv:set(sx - 4, sy - 4, colors.blue) end
        end
    end

    -- 雷暴雨丝
    if curWth.id == "storm" then
        for _, rn in ipairs(S.rain) do
            local rx = x1 + (math.floor(rn.x) % sw)
            local ry = y1 + (math.floor(rn.y) % sh)
            cv:set(rx, ry, mode == "blue" and colors.white or colors.cyan)
        end
    end

    -- 窗外夜空烟花
    for _, fw in ipairs(S.fireworks) do
        local fx, fy = math.floor(fw.x), math.floor(fw.y)
        if fx >= x1 and fx <= x2 and fy >= y1 and fy <= y2 then cv:set(fx, fy, colors.white) end
    end
    for _, sp in ipairs(S.fwSparks) do
        local sx, sy = math.floor(sp.x), math.floor(sp.y)
        if sx >= x1 and sx <= x2 and sy >= y1 and sy <= y2 then cv:set(sx, sy, sp.col) end
    end
end


function SKY.renderAssetPage(y, h)
    -- 顶部第 3 主分页【资产】：全图 80 港实地地产帝国 + 6 大集团特许资产 + 基建/飞升
    local tabs = {
        { id = "cities", name = "各地产城" },
        { id = "corp",   name = "集团特许" },
    }
    if S.assets and S.assets.skyport  then tabs[#tabs + 1] = { id = "skyport",  name = "空港" } end
    if S.assets and S.assets.shipyard then tabs[#tabs + 1] = { id = "shipyard", name = "造船厂" } end
    if S.assets and S.assets.farmland then tabs[#tabs + 1] = { id = "farmland", name = "耕地" } end
    tabs[#tabs + 1] = { id = "infra", name = "基建" }

    local valid = false
    for _, t in ipairs(tabs) do if t.id == S.assetSubTab then valid = true; break end end
    if not valid then S.assetSubTab = "cities" end

    local isWide = (W >= 68 and h >= 22)
    local pps = getPassivePerSec()
    local subY, subH
    if isWide then
        local hdrH = 4
        drawCard(2, y, W - 2, hdrH, colors.gray, colors.black)
        drawText(4, y, "✦ 莫奈重资产与产城帝国 · 实时被动现金流", colors.yellow, colors.gray, 38)
        drawBigNum(4, y + 1, "+" .. fmtMoney(pps) .. "/s", colors.lime, colors.yellow, colors.gray, 26)
        local tx = 31
        local tw = clamp(math.floor((W - 33) / #tabs) - 1, 8, 11)
        for _, t in ipairs(tabs) do
            local isSel = (S.assetSubTab == t.id)
            drawSquircle("ast_sub", tx, y + 1, tw, 2, t.name, isSel and "●当前" or "切换",
                isSel and colors.orange or colors.lightGray,
                isSel and colors.black or colors.white,
                isSel and colors.black or colors.lightBlue, colors.gray, t.id)
            tx = tx + tw + 1
        end
        subY = y + hdrH + 1
        subH = math.max(10, h - hdrH - 1)
    else
        fillRect(1, y, W, 1, colors.gray)
        local tx = 2
        for _, t in ipairs(tabs) do
            local isSel = (S.assetSubTab == t.id)
            drawKeycap("ast_sub", tx, y, 8, t.name, isSel and colors.white or colors.brown, isSel and colors.lightGray or colors.black, isSel and colors.orange or nil, t.id)
            tx = tx + 9
        end
        subY = y + 2
        subH = math.max(8, h - 2)
    end

    if S.assetSubTab == "cities" then
        drawCard(2, subY, W - 2, subH, colors.gray, colors.black)
        local portsCnt, bldsCnt, totLvs, monLvs = SKY.getBuiltPortCount()
        local portPps = SKY.getTotalPortPassive()
        local curN = SKY.MAP_NODES[(S.worldMap and S.worldMap.curNode) or 1] or SKY.MAP_NODES[1]
        local curBuilt = SKY.getPortBuildCount(curN.id)
        local curMax = SKY.getPortMaxSlots(curN)
        drawText(4, subY + 1, string.format("✦ 80港实地开发总览 · 已开发 %d 港 · 共 %d 座建筑 (总Lv.%d · 总部塔Lv.%d) · 产城收益 +%s/s",
            portsCnt, bldsCnt, totLvs, monLvs, fmtMoney(portPps)), colors.yellow, colors.gray, W - 6)
        drawSquircle("cb_build", 4,  subY + 3, 28, 2, "🏗 实地建造当前港:" .. curN.short, string.format("地块 %d/%d · 点此现场盖楼", curBuilt, curMax), colors.lime, colors.black, colors.black, colors.gray)
        drawSquircle("cb_map",   34, subY + 3, 24, 2, "◎ 打开80港大航图", "▲金色标志为已开发港", colors.cyan, colors.black, colors.black, colors.gray)
        -- 列出收益最高的已开发港口
        local builtList = {}
        if S.portBuilds then
            for nid, _ in pairs(S.portBuilds) do
                local k, l = SKY.getPortBuildCount(nid)
                if k > 0 and SKY.MAP_NODES[nid] then
                    builtList[#builtList + 1] = { nid = nid, node = SKY.MAP_NODES[nid], kinds = k, lvs = l, pps = SKY.getPortNodePassive(nid) }
                end
            end
        end
        table.sort(builtList, function(a, b) return a.pps > b.pps end)
        local listY = subY + 6
        if #builtList == 0 then
            drawText(4, listY + 1, "尚未在任何港口建造建筑！点击上方【实地建造】即可在当前停机坪亲手盖出油库/工坊/航站楼/总部塔！", colors.lightBlue, colors.gray, W - 8)
            drawText(4, listY + 3, "提示: 储油库Lv3可免费加油，精工坊降本增效，防空塔自动肃清航线空盗，莫奈总部塔大幅提升售货倍率！", colors.white, colors.gray, W - 8)
        else
            drawText(4, listY, "▪ 已开发产城收益榜 (点击定位导航):", colors.cyan, colors.gray, W - 8)
            local maxRows = math.max(1, subH - 8)
            for i = 1, math.min(#builtList, maxRows) do
                local it = builtList[i]
                local ry = listY + i
                drawText(4, ry, string.format("▲ %-10s [%s] %d/%d座 (总L%d)", it.node.name, it.node.tierName or "镇", it.kinds, SKY.getPortMaxSlots(it.node), it.lvs), colors.white, colors.gray, 36)
                drawText(41, ry, "+" .. fmtMoney(it.pps) .. "/s", colors.lime, colors.gray, 12)
                drawKeycap("ast_fly_port", W - 15, ry, 13, "◎ 地图定位", colors.cyan, colors.lightGray, nil, it.nid)
            end
        end
    elseif S.assetSubTab == "corp" then
        drawCard(2, subY, W - 2, subH, colors.gray, colors.black)
        drawText(4, subY + 1, "✦ 莫奈集团特许重资产 (永久全局Buff + 巨额被动分红 · 可随时直接收购)", colors.yellow, colors.gray, W - 6)
        local rowY = subY + 3
        for _, a in ipairs(SKY.ASSETS) do
            if rowY > subY + subH - 2 then break end
            local owned = S.assets and S.assets[a.id]
            drawText(4, rowY, (owned and "✓ " or "· ") .. a.name, owned and colors.lime or colors.white, colors.gray, 16)
            drawText(20, rowY, a.desc, owned and colors.lightBlue or colors.brown, colors.gray, W - 38)
            drawKeycap("ast_buy", W - 16, rowY, 14, owned and "已拥有收益" or ("买 " .. fmtMoney(a.price)),
                owned and colors.lime or (S.cash >= a.price and colors.black or colors.brown),
                owned and colors.lightGray or (S.cash >= a.price and colors.yellow or colors.black), nil, a.id)
            rowY = rowY + 2
        end
    elseif S.assetSubTab == "skyport" then
        SKY.pages.harbor(subY, subH)
    elseif S.assetSubTab == "shipyard" then
        drawCard(2, subY, W - 2, subH, colors.gray, colors.black)
        drawText(4, subY + 1, "✦ 私人造船厂 · 正在运转中 (买船85折 · 建港9折 · 修船6折 · 远程购配件 · +$6.5/s)", colors.cyan, colors.gray, W - 6)
        drawText(4, subY + 3, "可随时在此享受船坞优惠大修，或在任意港口[整备-外挂改装库]直接远程购入全部12件改装模块！", colors.white, colors.gray, W - 6)
        drawSquircle("ship_rep", 4,  subY + 5, 22, 2, "🔧 造船厂 6 折大修", "立刻恢复满耐久", colors.orange, colors.black, colors.black, colors.gray)
        drawSquircle("go_dock",  28, subY + 5, 24, 2, "✈ 前往船坞买船/改装", "19艘载具全系85折", colors.yellow, colors.black, colors.black, colors.gray)
    elseif S.assetSubTab == "farmland" then
        drawCard(2, subY, W - 2, subH, colors.gray, colors.black)
        local pct = math.floor((S.farmProg or 0) * 100)
        drawText(4, subY + 1, "✦ 浮空耕地 · 作物生长进度 " .. pct .. "% (被动 +$1.5/s)", colors.lime, colors.gray, W - 6)
        drawSubBar(4, subY + 3, W - 10, clamp(S.farmProg or 0, 0, 1), colors.lime, colors.lightGray, colors.gray, true)
        drawSquircle("farm_harv", 4, subY + 5, 26, 2, (S.farmProg >= 1) and "★ 收获耕地特产" or "💧 浇水加速生长", (S.farmProg >= 1) and "立刻入账 +$95!" or "进度 +25%", colors.lime, colors.black, colors.black, colors.gray)
    else
        SKY.pages.upgrades(subY, subH)
    end
end


function SKY.renderTradeHub(y, h)
    -- 副玩法【交易】：大屏由底部悬浮 Dock 一步直达行情/账本/量化，省去顶部旧灰条直接全屏呈现！
    local sub = S.tradeSubTab or "market"
    local isWide = (W >= 68 and h >= 22)
    local subY, subH = y, h
    if not isWide then
        fillRect(1, y, W, 1, colors.gray)
        drawKeycap("tr_sub", 2,  y, 10, "行情交易", sub == "market" and colors.white or colors.brown, sub == "market" and colors.lightGray or colors.black, sub == "market" and colors.orange or nil, "market")
        drawKeycap("tr_sub", 13, y, 10, "交易账本", sub == "ledger" and colors.white or colors.brown, sub == "ledger" and colors.lightGray or colors.black, sub == "ledger" and colors.cyan   or nil, "ledger")
        drawKeycap("tr_sub", 24, y, 12, SKY.isBotUnlocked() and "自动机器人" or "🔒自动机器", sub == "bot" and colors.white or colors.brown, sub == "bot" and colors.lightGray or colors.black, sub == "bot" and colors.lime or nil, "bot")
        subY, subH = y + 1, h - 1
    end
    if sub == "market" then
        SKY.pages.trade(subY, subH)
    elseif sub == "ledger" then
        SKY.pages.ledger(subY, subH)
    else
        if SKY.isBotUnlocked() then
            SKY.pages.quant(subY, subH)
        else
            drawCard(2, subY + 1, W - 2, math.max(12, subH - 2), colors.gray, colors.black)
            drawText(5, subY + 3, "✦ 【自动交易机器人】尚未解锁!", colors.yellow, colors.gray, W - 8)
            drawText(5, subY + 5, "解锁途径 (三选一):", colors.white, colors.gray, W - 8)
            drawText(5, subY + 6, "  1. 飞往大地图【云海赌场】玩老虎机或大转盘，欧皇直接爆出!", colors.pink, colors.gray, W - 8)
            drawText(5, subY + 7, "  2. 支付天价授权费 $25,000 直接买断。", colors.orange, colors.gray, W - 8)
            drawText(5, subY + 8, "  3. 达成星港飞升二周目自动解锁。", colors.cyan, colors.gray, W - 8)
            drawSquircle("go_casino_map", 5,  subY + 10, 24, 2, "🎰 飞往云海赌场", "老虎机/转盘爆出", colors.pink, colors.black, colors.black, colors.gray)
            drawSquircle("bot_buy_cash",  31, subY + 10, 24, 2, "💎 支付 $25,000", "立即买断解锁量化", colors.yellow, colors.black, colors.black, colors.gray)
        end
    end
end


function SKY.drawMountedParts2D(cv, cx, y, h, spin, flk, isDocked)
    if not S.parts then return end
    local isPlane = (h.kind == "飞机")
    local brass, steel, alum = colors.magenta, colors.blue, colors.lightBlue
    local engP, holdP, armP, gunP = S.parts["引擎"], S.parts["货舱"], S.parts["装甲"], S.parts["武装"]

    -- 1. 外挂货舱/副油箱模块 (机腹 / 吊舱底部)
    local bellyY = isPlane and (y + 3) or (y + 4)
    if holdP == "aux_tank" then
        cv:rect(cx - 5, bellyY, 11, 2, alum)
        cv:rect(cx + 5, bellyY, 2, 2, colors.orange)
        cv:rect(cx - 3, bellyY - 1, 1, 1, colors.lightGray)
        cv:rect(cx + 3, bellyY - 1, 1, 1, colors.lightGray)
    elseif holdP == "net_bag" then
        cv:rect(cx - 6, bellyY, 12, 3, colors.brown)
        cv:rect(cx - 5, bellyY + 1, 4, 2, colors.orange)
        cv:rect(cx + 1, bellyY + 1, 4, 2, brass)
    elseif holdP == "mag_crane" then
        cv:rect(cx - 7, bellyY, 14, 3, steel)
        cv:rect(cx - 6, bellyY + 1, 12, 1, flk and colors.cyan or colors.lightBlue)
        cv:set(cx - 7, bellyY + 1, colors.yellow); cv:set(cx + 7, bellyY + 1, colors.yellow)
    end

    -- 2. 外覆装甲模块 (机身/吊舱装甲带)
    if armP == "rivet" then
        local ay = isPlane and y or (y + 1)
        for rx = cx - 9, cx + 9, 4 do
            cv:rect(rx, ay, 2, 1, brass)
            cv:set(rx + 1, ay + 1, colors.yellow)
        end
    elseif armP == "aegis_plate" then
        local ay = isPlane and (y - 1) or (y - 1)
        cv:rect(cx - 10, ay, 20, 1, flk and colors.cyan or colors.purple)
        cv:set(cx + 11, ay + 1, colors.cyan)
    end

    -- 3. 动力推进模块 (机尾离子喷口 / 狂暴涡轮进气道)
    if engP == "scrap_turbo" then
        local tx = isPlane and (cx - 12) or (cx - 14)
        cv:rect(tx, y - 3, 5, 2, colors.orange)
        if not isDocked and flk then cv:rect(tx - 3, y - 3, 3, 1, colors.yellow) end
    elseif engP == "carb" then
        cv:rect(cx + 2, isPlane and (y - 3) or (y - 2), 5, 2, alum)
        cv:set(cx + 7, isPlane and (y - 3) or (y - 2), colors.yellow)
    elseif engP == "ion_thruster" then
        local tx = isPlane and (cx - 18) or (cx - 20)
        cv:rect(tx, y - 1, 3, 3, colors.cyan)
        if not isDocked then
            cv:rect(tx - 8, y, 8, 1, colors.white)
            cv:rect(tx - (flk and 12 or 10), y - 1, 6, 1, colors.cyan)
            cv:rect(tx - (flk and 12 or 10), y + 1, 6, 1, colors.lightBlue)
        end
    end

    -- 4. 武装硬点模块 (背/腹双联炮 / 六管红石机炮 / 相位激光矛 / 轨道重型棱镜)
    local gx = isPlane and (cx + 4) or (cx + 8)
    local gy = isPlane and (y - 3) or (y - 3)
    if gunP == "cannon2" then
        cv:rect(gx - 2, gy, 4, 2, brass)
        cv:rect(gx + 2, gy, 5, 1, colors.yellow)
        cv:rect(gx + 2, gy + 1, 4, 1, colors.lightGray)
    elseif gunP == "plasma_gun" then
        cv:rect(gx - 2, gy, 5, 3, colors.lightGray)
        cv:rect(gx + 3, gy, 6, 1, colors.red)
        cv:rect(gx + 3, gy + 2, 6, 1, flk and colors.orange or colors.red)
    elseif gunP == "laser_mk1" then
        cv:rect(gx - 2, gy, 6, 2, colors.white)
        cv:rect(gx + 4, gy, 7, 1, colors.cyan)
        cv:set(gx + 11, gy, flk and colors.white or colors.cyan)
    elseif gunP == "laser_mk2" then
        cv:rect(gx - 3, gy - 1, 7, 3, colors.yellow)
        cv:rect(gx + 4, gy - 1, 8, 1, colors.pink)
        cv:rect(gx + 4, gy + 1, 8, 1, colors.cyan)
        cv:rect(gx + 12, gy, 2, 1, flk and colors.white or colors.pink)
    end
end

function SKY.drawShipSideView(cv, cx, cy, hullIdx, paintCol, trailCol, scaleMul, animT, isDocked)
    local h = SKY.HULLS[hullIdx or 1] or SKY.HULLS[1]
    local bob = isDocked and ((h.kind == "飞机") and 0 or math.floor(math.sin(animT * 1.4) * 0.6))
        or math.floor(math.sin(animT * ((h.kind == "飞机") and 3.4 or 2.0)) * ((h.kind == "飞机") and 0.9 or 1.2))
    local y = cy + bob
    local thr = isDocked and 0 or (S.throttle or 2)
    local spin = (not isDocked) and (math.floor(animT * (12 + thr * 7)) % 2 == 0)
    local flk = (math.floor(animT * 16) % 2 == 0)
    local brass = colors.magenta     -- 哑光黄铜
    local steel = colors.blue        -- 工业深钢
    local slate = colors.lightGray   -- 阳极枪灰
    local stone = colors.brown       -- 暖灰帆布
    local alum  = colors.lightBlue   -- 拉丝浅铝
    local bag   = (paintCol == colors.white) and alum or paintCol

    local function drawFlame(fx, fy, len, thick)
        if isDocked then return end
        for i = 0, len, 2 do
            local fc = (i < len * 0.35) and colors.white or (flk and trailCol or colors.orange)
            cv:rect(fx - i - 2, fy + ((i % 4 == 0) and 0 or 1), 2, (i < len * 0.45 and thick) and 2 or 1, fc)
        end
    end

    -- ========================================================
    -- 【固定翼飞机产线 · 7 款完全独立造型】
    -- ========================================================
    if h.id == "sparrow" then
        -- #1 雏鸟草地超轻机：高置伞翼 + 轻木露骨桁架 + 木滑橇
        cv:rect(cx - 4, y - 6, 15, 2, stone); cv:rect(cx - 4, y - 6, 15, 1, colors.white)
        cv:line(cx - 1, y - 4, cx + 1, y - 1, brass); cv:line(cx + 7, y - 4, cx + 5, y - 1, brass)
        cv:rect(cx - 14, y - 1, 25, 2, brass)
        cv:rect(cx - 1, y - 2, 4, 1, colors.black)
        cv:tri(cx - 16, y - 4, cx - 12, y - 1, cx - 16, y, stone)
        cv:line(cx - 1, y + 1, cx + 6, y + 4, stone); cv:rect(cx - 2, y + 4, 10, 1, brass) -- 滑橇
        cv:rect(cx + 11, y - 1, 2, 2, slate)
        cv:rect(cx + 13, y - (spin and 4 or 2), 1, spin and 9 or 5, alum)
        drawFlame(cx - 16, y - 1, 2 + thr * 2, false)

    elseif h.id == "triplane" then
        -- #2 绯红男爵三翼机：标志性 3 层红色机翼 + 飘动白围巾 + 机头双机枪
        local bc = (paintCol == colors.white) and colors.red or paintCol
        cv:rect(cx - 3, y - 7, 15, 1, bc); cv:rect(cx - 2, y - 4, 14, 1, bc); cv:rect(cx - 1, y + 1, 13, 1, bc)
        cv:rect(cx + 1, y - 7, 1, 9, colors.black); cv:rect(cx + 9, y - 7, 1, 9, colors.black)
        cv:rect(cx - 17, y - 2, 32, 3, bc); cv:rect(cx - 13, y - 2, 24, 1, colors.yellow)
        cv:rect(cx - 3, y - 3, 5, 1, colors.black); cv:rect(cx - 7, y - 3, 4, 1, flk and colors.white or colors.yellow)
        cv:rect(cx + 7, y - 3, 5, 1, slate) -- 机头双机枪
        cv:rect(cx - 19, y - 6, 4, 5, bc); cv:rect(cx - 19, y - 6, 4, 1, colors.white)
        cv:line(cx + 4, y + 2, cx + 6, y + 5, slate); cv:rect(cx + 5, y + 5, 3, 2, colors.black)
        cv:rect(cx + 15, y - 2, 2, 3, brass)
        cv:rect(cx + 17, y - (spin and 5 or 3), 1, spin and 11 or 7, alum)
        drawFlame(cx - 20, y - 1, 4 + thr * 2, false)

    elseif h.id == "mustang" then
        -- #3 银翼野马竞速机：修长流线低单翼 + 气泡青色座舱盖 + 机腹散热道 + 格子尾翼
        local bc = (paintCol == colors.white) and colors.white or paintCol
        cv:rect(cx - 20, y - 1, 40, 3, bc); cv:rect(cx - 14, y - 2, 28, 1, alum)
        cv:fillEllipse(cx + 1, y - 3, 5, 1.8, colors.cyan); cv:set(cx + 2, y - 4, colors.white) -- 气泡座舱
        cv:rect(cx - 6, y + 2, 10, 2, slate) -- 机腹散热口
        cv:rect(cx + 1, y + 1, 14, 1, colors.yellow) -- 竞速低翼
        cv:tri(cx - 22, y - 6, cx - 16, y - 1, cx - 22, y + 1, bc)
        cv:rect(cx - 21, y - 5, 3, 2, colors.orange)
        cv:tri(cx + 20, y - 1, cx + 24, y, cx + 20, y + 2, colors.red) -- 尖锐整流罩
        cv:rect(cx + 24, y - (spin and 5 or 3), 1, spin and 11 or 7, colors.yellow)
        drawFlame(cx - 23, y, 7 + thr * 4, false)

    elseif h.id == "seaplane" then
        -- #4 信天翁双浮筒水机：船底阶梯机身 + 海鸥高翼 + 翼顶引擎 + 翼下橙色大浮筒
        local bc = (paintCol == colors.white) and alum or paintCol
        cv:rect(cx - 20, y - 1, 40, 4, bc)
        cv:rect(cx - 12, y + 3, 28, 2, steel)
        cv:rect(cx + 12, y - 3, 7, 2, colors.cyan)
        cv:rect(cx + 18, y, 5, 3, bc)
        cv:rect(cx - 6, y - 6, 20, 2, colors.white)
        cv:rect(cx + 2, y - 8, 7, 3, slate); cv:rect(cx + 9, y - (spin and 10 or 9), 1, spin and 7 or 5, colors.yellow)
        cv:rect(cx - 1, y + 5, 11, 2, colors.orange); cv:line(cx + 2, y + 3, cx + 2, y + 5, slate); cv:line(cx + 7, y + 3, cx + 7, y + 5, slate)
        cv:rect(cx - 22, y - 7, 5, 7, bc); cv:rect(cx - 24, y - 7, 8, 2, colors.orange)
        drawFlame(cx - 23, y, 6 + thr * 3, false)

    elseif h.id == "twin_boom" then
        -- #5 灰鹅双尾撑运输机：胖短大货舱机身 + 高置长翼 + 细长尾撑双垂尾
        local bc = (paintCol == colors.white) and alum or paintCol
        cv:rect(cx - 6, y - 4, 24, 7, bc); cv:rect(cx - 4, y - 5, 18, 1, colors.white)
        cv:rect(cx + 12, y - 3, 6, 2, colors.cyan) -- 前置驾驶窗
        cv:rect(cx - 5, y, 16, 2, colors.orange) -- 侧面大货舱门
        cv:rect(cx - 22, y - 4, 22, 2, steel) -- 向后延伸尾撑梁!
        cv:rect(cx - 25, y - 9, 5, 6, bc); cv:rect(cx - 25, y - 9, 5, 1, colors.yellow) -- 双垂尾
        cv:rect(cx + 4, y - 7, 10, 3, slate); cv:rect(cx + 14, y - (spin and 9 or 8), 1, 6, colors.yellow)
        cv:line(cx + 4, y + 3, cx + 4, y + 5, slate); cv:rect(cx + 3, y + 5, 3, 2, colors.black)
        drawFlame(cx - 25, y - 3, 6 + thr * 3, false)

    elseif h.id == "trimotor" then
        -- #6 云雀波纹三发客机：波纹金属机身 + 6扇亮窗 + 机头/双翼三螺旋桨
        local bc = (paintCol == colors.white) and alum or paintCol
        cv:rect(cx - 24, y - 3, 48, 6, bc)
        cv:rect(cx - 20, y - 4, 42, 1, colors.white)
        cv:rect(cx - 24, y, 48, 1, brass)
        cv:rect(cx + 24, y - 2, 4, 4, slate)
        cv:rect(cx + 28, y - (spin and 5 or 3), 1, spin and 11 or 7, colors.yellow)
        cv:rect(cx + 15, y - 3, 5, 2, colors.cyan)
        for wx = cx - 14, cx + 10, 4 do cv:rect(wx, y - 2, 2, 2, colors.yellow) end
        cv:rect(cx - 4, y + 2, 16, 2, steel); cv:rect(cx + 8, y + 2, 5, 3, slate)
        cv:rect(cx + 13, y + (spin and 0 or 1), 1, 5, alum)
        cv:rect(cx - 26, y - 9, 6, 6, bc); cv:rect(cx - 26, y - 9, 6, 1, colors.orange)
        cv:line(cx + 4, y + 3, cx + 6, y + 6, slate); cv:rect(cx + 5, y + 6, 3, 2, colors.black)
        drawFlame(cx - 27, y - 1, 8 + thr * 4, false)

    elseif h.id == "clipper" then
        -- #7 皇冠巨鸥四发飞船：双层船身 + 四发海鸥长翼 + 经典三垂尾
        local bc = (paintCol == colors.white) and alum or paintCol
        cv:rect(cx - 26, y - 4, 52, 7, bc); cv:rect(cx - 22, y - 5, 44, 1, colors.white)
        cv:rect(cx - 18, y + 3, 38, 2, steel); cv:rect(cx + 24, y - 2, 5, 4, bc)
        cv:rect(cx + 16, y - 4, 6, 2, colors.cyan)
        for wx = cx - 16, cx + 12, 4 do
            cv:rect(wx, y - 2, 2, 1, colors.yellow); cv:rect(wx, y, 2, 1, colors.orange)
        end
        cv:rect(cx - 10, y - 7, 28, 2, colors.white)
        cv:rect(cx - 1, y - 9, 6, 3, slate); cv:rect(cx + 5, y - (spin and 11 or 10), 1, 6, colors.yellow)
        cv:rect(cx + 9, y - 8, 6, 2, slate); cv:rect(cx + 15, y - (spin and 10 or 9), 1, 5, alum)
        cv:rect(cx - 28, y - 10, 6, 7, bc); cv:rect(cx - 28, y - 10, 6, 1, colors.orange)
        cv:rect(cx - 24, y - 8, 2, 4, colors.yellow)
        drawFlame(cx - 29, y - 1, 10 + thr * 4, true)

    -- ========================================================
    -- 【飞艇与空中母舰产线 · 12 款完全独立造型】
    -- ========================================================
    elseif h.id == "balloon" then
        -- #8 帆布热气球吊篮：竖条纹大圆球 + 跳跃燃烧器明火 + 藤编吊篮
        local bY = y - 13
        cv:fillCircle(cx, bY, 8.5, bag)
        cv:fillEllipse(cx, bY, 4.5, 8.2, colors.orange)
        cv:fillEllipse(cx, bY, 1.8, 8.0, colors.yellow)
        cv:rect(cx - 3, bY + 7, 7, 2, brass) -- 气球裙口
        cv:rect(cx - 1, bY + 9, 3, 2, flk and colors.yellow or colors.orange) -- 喷火燃烧器!
        cv:line(cx - 3, bY + 9, cx - 4, y + 1, stone); cv:line(cx + 3, bY + 9, cx + 4, y + 1, stone)
        cv:rect(cx - 5, y + 1, 11, 4, stone); cv:rect(cx - 5, y + 1, 11, 1, brass)
        cv:rect(cx - 7, y + 2, 2, 2, slate)
        drawFlame(cx - 8, y + 2, 3 + thr * 2, false)

    elseif h.id == "blimp" then
        -- #9 燕雀流线软式飞艇：饱满水滴软式气囊 + 后掠小尾翼 + 精致木吊舱
        local topY = y - 14
        cv:tri(cx - 17, topY + 2, cx - 10, topY + 3, cx - 12, topY + 7, stone)
        cv:fillEllipse(cx, topY + 4.5, 13, 4.8, bag)
        cv:rect(cx - 7, topY + 1, 14, 1, colors.white)
        cv:rect(cx - 12, topY + 4, 24, 1, brass)
        cv:line(cx - 6, topY + 9, cx - 5, y + 1, stone); cv:line(cx + 6, topY + 9, cx + 5, y + 1, stone)
        cv:rect(cx - 8, y + 1, 17, 3, steel); cv:rect(cx - 8, y + 1, 17, 1, brass)
        cv:rect(cx - 4, y + 2, 3, 1, colors.yellow); cv:rect(cx + 2, y + 2, 3, 1, colors.cyan)
        cv:rect(cx - 10, y + (spin and 0 or 2), 2, 3, alum)
        drawFlame(cx - 11, y + 1, 4 + thr * 3, false)

    elseif h.id == "mail_zep" then
        -- #10 信风轻型快邮飞艇：修长流线快艇 + 背鳍发光信标天线 + 闪电邮徽
        local topY = y - 12
        cv:fillEllipse(cx, topY + 3.5, 20, 3.6, bag)
        cv:rect(cx - 15, topY + 3, 31, 1, colors.orange) -- 快邮橙色闪电条
        cv:rect(cx - 2, topY - 4, 1, 4, alum); cv:set(cx - 2, topY - 5, flk and colors.cyan or colors.white) -- 背鳍信标!
        cv:tri(cx - 22, topY, cx - 14, topY + 2, cx - 21, topY + 5, colors.orange)
        cv:rect(cx - 9, y, 19, 3, slate); cv:rect(cx + 5, y + 1, 4, 1, colors.cyan)
        cv:rect(cx - 13, y, 4, 2, steel); cv:rect(cx - 14, y - (spin and 1 or 0), 1, 4, colors.yellow)
        drawFlame(cx - 16, y, 6 + thr * 4, false)

    elseif h.id == "zep" then
        -- #11 琥珀刚性齐柏林：修长雪茄刚性飞艇 + 肋骨线 + 全景玻璃长吊舱
        local topY = y - 12
        cv:tri(cx - 27, topY - 2, cx - 18, topY + 1, cx - 26, topY + 2, steel)
        cv:tri(cx - 27, topY + 11, cx - 18, topY + 8, cx - 26, topY + 7, steel)
        cv:fillEllipse(cx, topY + 4.5, 25, 4.8, bag)
        cv:rect(cx - 14, topY + 1, 28, 1, colors.white)
        cv:rect(cx - 24, topY + 5, 49, 1, brass)
        for rx = cx - 16, cx + 16, 8 do cv:rect(rx, topY + 1, 1, 8, slate) end
        cv:rect(cx + 25, topY + 4, 3, 2, brass)
        cv:rect(cx - 26, topY - 2, 7, 1, colors.orange)
        cv:rect(cx - 10, y + 1, 22, 4, slate); cv:rect(cx - 9, y + 1, 20, 1, brass)
        for wx = cx - 7, cx + 9, 4 do cv:rect(wx, y + 2, 2, 2, colors.yellow) end
        cv:rect(cx - 15, y - 1, 5, 2, steel); cv:rect(cx - 17, y - (spin and 2 or 1), 2, 3, alum)
        drawFlame(cx - 18, y - 1, 6 + thr * 4, false)

    elseif h.id == "twin_zep" then
        -- #12 双子星双体商艇：上下错落并联双气囊 + 拱形黄铜桁架 + 宽阔商船舱
        cv:tri(cx - 23, y - 15, cx - 16, y - 13, cx - 21, y - 10, stone)
        cv:fillEllipse(cx, y - 12.5, 19, 3.2, bag); cv:rect(cx - 17, y - 13, 35, 1, brass)
        cv:fillEllipse(cx + 2, y - 7.5, 16, 2.5, steel); cv:fillEllipse(cx + 2, y - 7.5, 14, 1.5, bag)
        for rx = cx - 12, cx + 12, 8 do cv:rect(rx, y - 15, 1, 10, brass) end
        cv:rect(cx - 22, y - 14, 5, 1, colors.orange)
        cv:rect(cx - 12, y - 2, 26, 5, slate); cv:rect(cx - 12, y - 2, 26, 1, brass)
        for wx = cx - 9, cx + 10, 5 do cv:rect(wx, y, 3, 2, colors.yellow) end
        drawFlame(cx - 20, y - 13, 5 + thr * 3, false)
        drawFlame(cx - 16, y,      6 + thr * 4, false)

    elseif h.id == "frigate" then
        -- #13 苍鹰护航驱逐飞艇：鲨鼻斜切重甲艇身 + 背部炮塔 + 翼侧高速推进舱
        local topY = y - 12
        cv:fillEllipse(cx, topY + 4, 21, 3.8, steel); cv:fillEllipse(cx, topY + 3.5, 19, 2.6, bag)
        cv:tri(cx + 18, topY + 2, cx + 26, topY + 5, cx + 18, topY + 7, colors.red) -- 鲨鱼红尖鼻!
        cv:rect(cx - 2, topY - 2, 8, 3, slate); cv:rect(cx + 6, topY - 1, 6, 1, colors.yellow) -- 背部炮塔!
        cv:rect(cx - 14, y - 2, 29, 5, steel); cv:rect(cx - 14, y - 2, 29, 1, colors.red)
        cv:rect(cx + 8, y - 1, 5, 2, colors.cyan)
        cv:rect(cx - 8, y, 5, 1, brass); cv:rect(cx, y, 5, 1, brass)
        drawFlame(cx - 22, topY + 4, 6 + thr * 4, false)
        drawFlame(cx - 17, y,        8 + thr * 5, true)

    elseif h.id == "cargo_zep" then
        -- #14 重锤龙门集装巨艇：肥厚加固方囊 + 龙门桁架 + 4彩集装箱
        local topY = y - 16
        cv:rect(cx - 19, topY, 38, 2, alum); cv:rect(cx - 23, topY + 2, 46, 8, bag); cv:rect(cx - 20, topY + 10, 40, 2, steel)
        cv:rect(cx - 23, topY + 6, 46, 1, brass)
        for rx = cx - 15, cx + 15, 6 do cv:rect(rx, topY + 1, 1, 10, slate) end
        for lx = cx - 14, cx + 12, 7 do cv:line(lx, topY + 12, lx, y - 1, stone) end
        cv:rect(cx - 18, y - 1, 36, 7, slate); cv:rect(cx - 18, y - 1, 36, 1, brass)
        cv:rect(cx - 16, y + 1, 6, 4, colors.orange); cv:rect(cx - 9, y + 1, 6, 4, brass)
        cv:rect(cx - 2,  y + 1, 6, 4, colors.cyan);   cv:rect(cx + 5, y + 1, 6, 4, colors.lime)
        cv:rect(cx + 13, y - 2, 8, 5, steel); cv:rect(cx + 17, y - 1, 3, 2, colors.yellow)
        drawFlame(cx - 20, y + 1, 6 + thr * 4, true)

    elseif h.id == "gunboat" then
        -- #15 黑铁蒸汽重炮铁甲舰：外骨骼装甲囊 + 双冒烟烟囱 + 黄铜撞角 + 双排重炮
        local topY = y - 13
        cv:rect(cx - 15, topY + 1, 30, 7, bag); cv:rect(cx - 17, topY + 2, 34, 5, bag); cv:rect(cx - 15, topY, 30, 2, steel)
        for rx = cx - 12, cx + 12, 6 do cv:rect(rx, topY, 2, 8, slate) end
        cv:rect(cx - 17, topY + 5, 34, 1, brass)
        cv:rect(cx - 7, topY - 4, 3, 5, slate); cv:rect(cx - 7, topY - 4, 3, 1, colors.orange)
        cv:rect(cx + 2, topY - 4, 3, 5, slate); cv:rect(cx + 2, topY - 4, 3, 1, colors.orange)
        local sm = math.floor(animT * 6) % 4
        cv:rect(cx - 9 - sm, topY - 6, 3, 2, alum); cv:rect(cx - sm, topY - 6, 3, 2, stone)
        cv:rect(cx - 16, y - 2, 33, 6, steel); cv:rect(cx - 14, y + 4, 29, 2, slate); cv:rect(cx - 16, y - 2, 33, 1, brass)
        cv:rect(cx + 17, y - 1, 4, 3, slate); cv:rect(cx + 21, y, 3, 2, brass)
        for px = cx - 11, cx + 9, 6 do
            cv:rect(px, y, 4, 1, colors.black); cv:set(px + 3, y, brass)
            cv:rect(px, y + 2, 4, 1, colors.black); cv:set(px + 3, y + 2, colors.orange)
        end
        cv:rect(cx - 20, y - 1, 4, 4, slate); cv:rect(cx - 21, y + (spin and -1 or 1), 1, 4, alum)
        drawFlame(cx - 22, y, 7 + thr * 5, true)

    elseif h.id == "bio_ark" then
        -- #16 翡翠穹顶生态方舟：宽体生态巨囊 + 背部双发光青绿玻璃温室穹顶 + 内部绿树奇花
        local topY = y - 12
        cv:fillEllipse(cx - 6, topY - 2, 7, 4.5, colors.cyan); cv:fillEllipse(cx - 6, topY - 1, 5, 3.0, colors.green)
        cv:set(cx - 7, topY - 2, colors.lime); cv:set(cx - 4, topY - 2, colors.yellow)
        cv:fillEllipse(cx + 7, topY - 2, 7, 4.5, colors.cyan); cv:fillEllipse(cx + 7, topY - 1, 5, 3.0, colors.green)
        cv:set(cx + 6, topY - 2, colors.lime); cv:set(cx + 9, topY - 2, colors.pink)
        cv:fillEllipse(cx, topY + 3, 24, 4.2, (paintCol == colors.white) and colors.green or bag)
        cv:rect(cx - 22, topY + 3, 45, 1, colors.lime)
        cv:rect(cx - 15, y - 2, 32, 6, slate); cv:rect(cx - 15, y - 2, 32, 1, colors.lime)
        for wx = cx - 11, cx + 11, 5 do cv:rect(wx, y, 3, 2, colors.cyan) end
        drawFlame(cx - 24, topY + 3, 6 + thr * 4, false)
        drawFlame(cx - 18, y + 1,    7 + thr * 4, true)

    elseif h.id == "dread" then
        -- #17 雷神双层装甲战列艇：上下串联双气囊 + 装甲司令塔 + 熔炉重炮
        cv:rect(cx - 22, y - 16, 44, 6, bag); cv:rect(cx - 18, y - 17, 36, 1, alum); cv:rect(cx - 22, y - 13, 44, 1, brass)
        cv:rect(cx + 2,  y - 8,  22, 4, steel); cv:rect(cx + 4, y - 7, 18, 2, bag); cv:rect(cx + 24, y - 7, 3, 2, brass)
        for gx = cx - 16, cx + 14, 6 do cv:line(gx, y - 10, gx + 2, y - 2, stone) end
        cv:rect(cx - 18, y - 2, 38, 6, slate); cv:rect(cx - 6, y - 6, 12, 4, steel); cv:rect(cx - 4, y - 5, 8, 1, colors.cyan)
        cv:rect(cx - 18, y - 2, 38, 1, brass); cv:rect(cx - 14, y, 4, 2, colors.orange)
        for px = cx - 6, cx + 12, 6 do cv:rect(px, y + 1, 4, 1, alum); cv:set(px + 4, y + 1, brass) end
        drawFlame(cx - 23, y - 14, 6 + thr * 4, false); drawFlame(cx - 22, y, 8 + thr * 5, true)

    elseif h.id == "orient" then
        -- #18 帝国东方皇家卧铺艇：修长绯红鎏金气囊 + 双层暖金卧铺画廊 + 尾部露天观景台
        local topY = y - 14
        cv:fillEllipse(cx, topY + 4, 27, 4.4, (paintCol == colors.white) and colors.red or bag)
        cv:rect(cx - 19, topY + 1, 38, 1, colors.yellow); cv:rect(cx - 25, topY + 4, 51, 1, colors.yellow)
        cv:rect(cx - 20, y - 3, 42, 7, colors.red); cv:rect(cx - 20, y - 3, 42, 1, colors.yellow); cv:rect(cx - 20, y + 3, 42, 1, brass)
        cv:rect(cx - 25, y - 1, 5, 3, brass) -- 尾部露天观景阳台
        for wx = cx - 17, cx + 17, 4 do
            cv:rect(wx, y - 1, 2, 1, colors.yellow); cv:rect(wx, y + 1, 2, 1, colors.white)
        end
        cv:tri(cx + 22, y - 3, cx + 28, y, cx + 22, y + 3, colors.yellow)
        drawFlame(cx - 27, topY + 4, 8 + thr * 4, false)
        drawFlame(cx - 26, y + 1,    9 + thr * 5, true)

    else
        -- #19 莫奈睡莲号三囊母舰：三层流线巨囊 + 顶部天桥指挥塔 + 鎏金船首像 + 双层灯火宫殿
        cv:fillEllipse(cx, y - 13, 26, 4.4, bag)
        cv:rect(cx - 18, y - 17, 36, 1, colors.white)
        cv:rect(cx - 25, y - 13, 51, 1, colors.yellow)
        cv:rect(cx - 5,  y - 20, 10, 3, steel); cv:rect(cx - 3, y - 19, 6, 1, colors.cyan)
        cv:rect(cx,      y - 23, 1,  3, brass); cv:set(cx + (spin and 1 or -1), y - 23, colors.orange)
        cv:fillEllipse(cx, y - 7.5, 20, 2.4, steel); cv:rect(cx - 16, y - 8, 34, 2, brass)
        cv:rect(cx - 22, y - 4, 46, 7, slate); cv:rect(cx - 18, y + 3, 38, 3, colors.black)
        cv:rect(cx - 22, y - 4, 46, 1, colors.yellow); cv:rect(cx - 20, y + 2, 42, 1, brass)
        cv:tri(cx + 24, y - 4, cx + 30, y - 2, cx + 24, y, colors.yellow)
        for wx = cx - 18, cx + 18, 4 do
            cv:rect(wx, y - 2, 2, 1, colors.yellow); cv:rect(wx, y, 2, 1, colors.orange)
        end
        drawFlame(cx - 26, y - 14, 7 + thr * 4, false)
        drawFlame(cx - 24, y - 2,  10 + thr * 6, true)
        drawFlame(cx - 22, y + 2,  7 + thr * 4, false)
    end

    -- 绘制玩家当前座驾的实机外挂改装模块 (引擎 / 货舱 / 装甲 / 武装)
    if S.flagship and (hullIdx or 1) == (S.flagship.hullIdx or 1) then
        SKY.drawMountedParts2D(cv, cx, y, h, spin, flk, isDocked)
    end
end

-- 第一人称差异化座舱/舵台渲染器 (6种专属内饰随所驾飞艇/飞机自动切换!)
function SKY.drawFpvSteampunkDeck(cv, pw, ph, pCol, tCol, animT)
    local hull = SKY.HULLS[S.flagship.hullIdx or 1] or SKY.HULLS[1]
    local style = hull.interior or "wooden_helm"
    local midX = math.floor(pw / 2)
    local thr = S.throttle or 2
    local recoil = ((S.recoilLeft or 0) > 0) and 2 or 0
    local brass = colors.magenta
    local steel = colors.blue
    local wood  = colors.blue
    local darkW = colors.lightGray
    local stone = colors.lightBlue
    local rope  = colors.brown
    local spin  = (math.floor(animT * (14 + thr * 6)) % 2 == 0)

    -- 1. 满屏通透天空 + 远方地平线云带
    SKY.drawWindowSky(cv, 1, 1, pw, ph)
    -- 【真·3D 纵深向前飞行透视引擎 (Optical Flow 灭点向你扑面而来!)】
    local roll = S.helmRoll or 0
    local hdg  = S.heading or 45
    local _, _, _, realSpdMul = SKY.getShipStats()
    -- 视觉速度与真实船速/引擎升级强绑定：初始雏鸟机悠闲慢飞，换高速机/升引擎瞬间飙升!
    local baseFlow = math.max(0.10, (realSpdMul - 0.72) * 0.42)
    local thrFactor = (thr == 1) and 0.35 or ((thr == 3) and 1.65 or 0.85)
    local fwdSpd = clamp(baseFlow * thrFactor, 0.08, 1.95)
    local bob  = math.floor(math.sin(animT * (4 + thr * 3)) * ((thr >= 3) and 1.2 or 0.5))
    local horY = math.floor(ph * 0.42) + bob
    local vpX  = midX - math.floor(roll * 14) -- 转舵时灭点跟着偏移，呈现真实弧线转弯!
    local skyM = SKY.getEffectiveSky()
    local curN0 = SKY.MAP_NODES[(S.worldMap and S.worldMap.curNode) or 1] or SKY.MAP_NODES[1]
    local bId = SKY.getBiome(curN0.x, curN0.y)
    local mistCol = (skyM == "blue") and colors.white or ((skyM == "sunset") and colors.yellow or colors.lightBlue)
    local gndBaseMap = { coast=colors.blue, grass=colors.green, swamp=colors.green, desert=colors.brown, canyon=colors.red, waste=colors.gray, volcano=colors.red, neon=colors.purple, snow=colors.lightGray }
    local gndLineMap = { coast=colors.cyan, grass=colors.lime,  swamp=colors.cyan,  desert=colors.yellow,canyon=colors.orange, waste=colors.brown, volcano=colors.yellow, neon=colors.pink, snow=colors.white }
    local gndBase = gndBaseMap[bId] or colors.green
    local gndLine = gndLineMap[bId] or colors.lime
    local tilt = math.floor(roll * 6)

    -- 1) 地平线以下铺设当前生态地貌底色 + 放射状 3D 透视经线
    cv:rect(1, horY, pw, ph - horY + 1, (skyM == "black") and colors.black or gndBase)
    for k = -3, 3 do
        local bx = vpX + k * math.floor(pw * 0.24)
        cv:line(vpX, horY, bx, ph, (skyM == "black") and colors.blue or gndLine)
    end
    -- 2) 从灭点由远及近、由密变疏加速涌向机腹的 3D 横向透视线 (极强向前飞行感!)
    for i = 0, 5 do
        local z = ((i / 6) - (animT * fwdSpd * 0.65)) % 1.0 -- 1.0(远) -> 0.0(近)
        local depth = 0.08 + z * 1.45
        local ly = horY + math.floor((ph - horY) * (0.08 / depth))
        if ly > horY and ly <= ph then
            cv:line(1, ly - math.floor(tilt * (1 - z)), pw, ly + math.floor(tilt * (1 - z)), gndLine)
        end
    end
    -- 倾斜天际线高光
    cv:line(1, horY - tilt, pw, horY + tilt, mistCol)

    -- 3) 10 朵 3D 迎面扑来的立体云团 (从灭点从小变大，加速掠过左右机翼飞出屏幕!)
    for i = 1, 10 do
        local z = ((i * 0.137) - (animT * fwdSpd * 0.52)) % 1.0 -- 1.0(极远) -> 0.0(眼前)
        local invZ = 1.0 / (0.14 + z * 2.2) -- 近大远小透视缩放!
        local lane = ((i % 2 == 0) and 1 or -1) * (0.28 + ((i * 19) % 7) * 0.14)
        local elev = ((i % 3 == 0) and -0.26 or ((i % 3 == 1) and -0.10 or 0.12))
        local cx = vpX + math.floor(lane * pw * 0.22 * invZ)
        local cy = horY + math.floor(elev * ph * 0.16 * invZ) + math.floor(((cx - midX) / math.max(1, midX)) * tilt)
        local cw = math.max(2, math.floor(2.6 * invZ))
        local ch = math.max(1, math.floor(1.1 * invZ))
        if cx > -cw and cx < pw + cw and cy > 2 and cy < ph - 4 then
            cv:rect(cx - math.floor(cw / 2), cy, cw, ch, (z < 0.35) and colors.white or mistCol)
        end
    end

    -- 4) 高速迎面气流速度线 (从灭点向外放射划过视野边缘，油门越高越猛!)
    local streakCnt = (fwdSpd < 0.28) and 1 or math.min(9, math.floor(fwdSpd * 6))
    for i = 1, streakCnt do
        local p = ((animT * (1.1 + thr * 0.85) + i * 0.19) % 1.0)
        local ang = (i * 1.17) % (math.pi * 2)
        local r1 = 4 + p * (pw * 0.38)
        local r2 = r1 + (3 + thr * 3) * (0.4 + p)
        local x1 = vpX + math.floor(math.cos(ang) * r1)
        local y1 = horY + math.floor(math.sin(ang) * r1 * 0.45)
        local x2 = vpX + math.floor(math.cos(ang) * r2)
        local y2 = horY + math.floor(math.sin(ang) * r2 * 0.45)
        if y1 > 2 and y2 < ph - 6 then cv:line(x1, y1, x2, y2, colors.white) end
    end

    if style == "open_biplane" or style == "monoplane_cockpit" then
        -- 【沉浸式飞行模拟座舱】：开阔大天空 + 随转舵倾斜的真实左右机翼 + 动态操纵杆 + 旋转大螺旋桨 + 人工地平仪!
        local isBi = (style == "open_biplane")
        local noseCol = (pCol == colors.white) and colors.red or pCol
        local stickTilt = math.floor(roll * 7)
        -- 1) 远方浮空岛剪影 (倒悬岩锥 + 绿顶, 随航向左右平移)
        local islX = ((math.floor(-hdg * 1.4) % (pw + 30)) + (pw + 30)) % (pw + 30) - 15
        local islY = horY + math.floor(((islX - midX) / math.max(1, midX)) * tilt) - 2
        cv:tri(islX + 1, islY + 2, islX + 13, islY + 2, islX + 7, islY + 7, colors.brown)
        cv:fillEllipse(islX + 7, islY + 1, 7, 1.8, colors.green)
        local islX2 = ((islX + math.floor(pw * 0.55)) % (pw + 30)) - 15
        local islY2 = horY + math.floor(((islX2 - midX) / math.max(1, midX)) * tilt) - 1
        cv:tri(islX2 + 1, islY2 + 1, islX2 + 9, islY2 + 1, islX2 + 5, islY2 + 5, colors.gray)
        cv:rect(islX2, islY2, 10, 2, colors.lightGray)

        -- 2) 随滚转倾斜的左右真实机翼延伸 (左转左翼下压、右翼上扬!)
        local wingY = ph - 10
        local wTilt = math.floor(roll * 5)
        cv:line(1, wingY + wTilt, midX - 18, wingY - 1, noseCol)
        cv:line(1, wingY + wTilt + 1, midX - 18, wingY, colors.yellow)
        cv:line(midX + 18, wingY - 1, pw, wingY - wTilt, noseCol)
        cv:line(midX + 18, wingY, pw, wingY - wTilt + 1, colors.yellow)
        if isBi then
            cv:rect(1, 2, pw, 1, noseCol)
            cv:line(14, 3, 18, wingY + wTilt, colors.brown)
            cv:line(pw - 14, 3, pw - 18, wingY - wTilt, colors.brown)
        else
            cv:line(12, 2, 4, ph - 8, colors.lightBlue)
            cv:line(pw - 12, 2, pw - 4, ph - 8, colors.lightBlue)
        end

        -- 3) 机头旋转大螺旋桨模糊残影圆盘
        local propY = ph - 13 + bob
        cv:circle(midX, propY, 10, colors.lightGray)
        if spin then
            cv:line(midX - 15, propY, midX + 15, propY, colors.lightBlue)
            cv:line(midX, propY - 6, midX, propY + 6, colors.white)
        else
            cv:line(midX - 11, propY - 4, midX + 11, propY + 4, colors.lightBlue)
            cv:line(midX - 11, propY + 4, midX + 11, propY - 4, colors.white)
        end
        cv:fillCircle(midX, propY, 2.2, colors.yellow)

        -- 4) 低矮流线弧形机鼻罩 + 紧凑航空仪表台 (视野极度通透!)
        local dashY = ph - 8
        cv:fillEllipse(midX, dashY, 20, 3.2, noseCol)
        cv:rect(midX - 12, dashY - 3, 25, 1, colors.yellow)
        cv:rect(1, dashY, pw, ph - dashY + 1, colors.gray)
        cv:rect(1, dashY, pw, 1, brass)

        -- 5) 三连精密圆形航空仪表：左=圆形空速表 | 中=圆形人工地平仪 | 右=油门推杆
        local gY = dashY + 4
        cv:fillCircle(midX - 19, gY, 3.4, colors.lightGray)
        cv:fillCircle(midX - 19, gY, 2.5, colors.black)
        cv:line(midX - 19, gY, midX - 19 + (thr - 2) * 2, gY - 2, colors.lime)
        cv:fillCircle(midX, gY, 3.6, colors.lightGray)
        cv:fillCircle(midX, gY, 2.8, colors.cyan)
        cv:rect(midX - 2, gY + 1, 5, 2, colors.brown)
        cv:line(midX - 3, gY - math.floor(roll * 1.5), midX + 3, gY + math.floor(roll * 1.5), colors.yellow)
        cv:rect(midX + 14, dashY + 2, 10, 5, colors.black); cv:rect(midX + 14, dashY + 2, 10, 1, colors.orange)
        local thrPos = dashY + 6 - thr
        cv:rect(midX + 17, thrPos, 4, 2, (thr == 3) and colors.red or colors.yellow)

        -- 6) 中央随左/右舵真实歪斜的航空操纵杆!
        local stBaseX, stBaseY = midX, ph
        local stTopX, stTopY = midX + stickTilt, dashY + 1
        cv:line(stBaseX, stBaseY, stTopX, stTopY, colors.lightBlue)
        cv:line(stBaseX + 1, stBaseY, stTopX + 1, stTopY, colors.gray)
        cv:rect(stTopX - 1, stTopY - 1, 4, 2, colors.red)
        return

    elseif style == "iron_warship" then
        -- 【内饰 C：铁锤蒸汽炮舰装甲舰桥】：厚重铆钉钢板观察缝 + 沸腾熔炉气压表 + 铁辐条战舰舵 + 双火控拉杆
        local topB = math.floor(ph * 0.22)
        local botB = math.floor(ph * 0.64)
        cv:rect(1, 1, pw, topB, darkW); cv:rect(1, topB, pw, 2, steel)
        cv:rect(1, 1, 10, ph, darkW); cv:rect(pw - 9, 1, 10, ph, darkW)
        -- 装甲观察窗厚钢立柱与铆钉
        cv:rect(math.floor(pw * 0.34), topB, 3, botB - topB, steel)
        cv:rect(math.floor(pw * 0.66), topB, 3, botB - topB, steel)
        for rx = 14, pw - 14, 10 do cv:set(rx, topB - 2, stone); cv:set(rx, botB + 1, stone) end
        -- 战舰铁甲操纵台
        cv:rect(1, botB, pw, ph - botB + 1, colors.gray)
        cv:rect(1, botB, pw, 2, brass)
        -- 左侧沸腾蒸汽炉压表 (红橙闪烁)
        cv:rect(14, botB + 3, 18, 7, colors.black)
        cv:rect(16, botB + 5, 4 + thr * 4, 2, (thr == 3) and colors.red or colors.orange)
        cv:rect(16, botB + 8, 12, 1, colors.yellow)
        -- 右侧双联火控炮栓与警戒红灯
        cv:rect(pw - 32, botB + 3, 18, 7, colors.black)
        cv:rect(pw - 29, botB + 4, 3, 4, (recoil > 0) and colors.yellow or colors.red)
        cv:rect(pw - 22, botB + 4, 3, 4, (recoil > 0) and colors.yellow or colors.red)
        -- 重型铸铁战舰圆形舵轮
        local whY = botB + 6
        cv:circle(midX, whY, 6, stone)
        cv:circle(midX, whY, 5, brass)
        cv:rect(midX, whY - 6, 1, 13, brass); cv:rect(midX - 7, whY, 15, 1, brass)
        cv:fillCircle(midX, whY, 2.0, colors.red)
        return
    end

    -- 【内饰 D / E / F：经典 MC 飞艇木质舵台 (`wooden_helm`) / 黄铜货运桥楼 (`brass_cargo`) / 皇家维多利亚奢华舰桥 (`royal_zep`)】
    local isCargo = (style == "brass_cargo")
    local isRoyal = (style == "royal_zep")
    local bowY = math.floor(ph * 0.47)
    cv:line(midX, 1, midX, bowY - 2, isRoyal and colors.yellow or brass)
    cv:line(math.floor(pw * 0.22), 1, midX - 10, bowY, brass)
    cv:line(math.floor(pw * 0.24), 1, midX - 9,  bowY, darkW)
    cv:line(math.floor(pw * 0.36), 1, midX - 5,  bowY, rope)
    cv:line(math.floor(pw * 0.78), 1, midX + 10, bowY, brass)
    cv:line(math.floor(pw * 0.76), 1, midX + 9,  bowY, darkW)
    cv:line(math.floor(pw * 0.64), 1, midX + 5,  bowY, rope)

    -- 货运飞艇专属：窗外左右悬挂的重型起重货链
    if isCargo then
        cv:rect(math.floor(pw * 0.12), 1, 2, bowY + 4, darkW)
        cv:rect(math.floor(pw * 0.88), 1, 2, bowY + 4, darkW)
        cv:rect(math.floor(pw * 0.11), bowY + 2, 4, 3, colors.orange)
        cv:rect(math.floor(pw * 0.87), bowY + 2, 4, 3, colors.orange)
    end

    -- 皇家旗舰专属：顶部绯红天鹅绒金边穹顶帷幔与精致吊灯
    if isRoyal then
        cv:rect(1, 1, pw, 2, colors.red); cv:rect(1, 3, pw, 1, colors.yellow)
        cv:rect(1, 1, 8, math.floor(ph * 0.55), colors.red); cv:rect(8, 1, 1, math.floor(ph * 0.55), colors.yellow)
        cv:rect(pw - 7, 1, 8, math.floor(ph * 0.55), colors.red); cv:rect(pw - 8, 1, 1, math.floor(ph * 0.55), colors.yellow)
    end

    -- 船首栏杆与角灯
    cv:rect(midX - 18, bowY, 37, 1, darkW)
    for rx = midX - 16, midX + 16, 4 do cv:rect(rx, bowY, 1, 3, wood) end
    cv:rect(midX - 2, bowY - 4, 5, 4, darkW)
    cv:rect(midX - 1, bowY - 1, 3, 2, colors.yellow); cv:set(midX, bowY - 1, colors.pink)
    local lx1, lx2 = math.floor(pw * 0.14), math.floor(pw * 0.85)
    cv:rect(lx1, 1, 4, 2, isRoyal and colors.yellow or colors.red); cv:rect(lx1 + 1, 3, 2, 2, colors.yellow)
    cv:rect(lx2, 1, 4, 2, isRoyal and colors.yellow or colors.red); cv:rect(lx2 + 1, 3, 2, 2, colors.yellow)

    -- 透明玻璃风挡 (货运型为3格黄铜加固窗，皇家型为金边大拱窗，经典型为双格玻璃)
    local gw = math.min(math.floor(pw * (isRoyal and 0.54 or 0.46)), 74)
    local gx1 = midX - math.floor(gw / 2); local gx2 = gx1 + gw
    local gy1 = math.floor(ph * 0.28); local gy2 = math.floor(ph * 0.72)
    local gMid = math.floor((gy1 + gy2) / 2)
    local fCol = isRoyal and colors.yellow or (isCargo and brass or stone)
    cv:rect(gx1, gy1, gw + 1, 2, fCol)
    cv:rect(gx1, gMid, gw + 1, 1, isCargo and brass or colors.cyan)
    cv:rect(gx1, gy2, gw + 1, 1, fCol)
    cv:rect(gx1, gy1, 2, gy2 - gy1 + 1, fCol)
    cv:rect(gx2 - 1, gy1, 2, gy2 - gy1 + 1, fCol)
    if isCargo then
        cv:rect(gx1 + math.floor(gw * 0.33), gy1, 1, gy2 - gy1, brass)
        cv:rect(gx1 + math.floor(gw * 0.66), gy1, 1, gy2 - gy1, brass)
    end
    cv:set(gx1 + 4, gy1 + 3, colors.white); cv:set(gx2 - 5, gy1 + 3, colors.white)

    -- 地板 + 左右黄铜镶边木台 + 暖光方灯
    local flY = math.floor(ph * 0.68)
    cv:rect(1, flY, pw, ph - flY + 1, isRoyal and colors.red or colors.gray)
    for px = 6, pw - 6, 8 do cv:line(px, flY, midX + math.floor((px - midX) * 0.5), ph, wood) end
    local sideW = math.max(14, gx1 - 3)
    cv:rect(1, flY - 9, sideW, ph - flY + 10, wood)
    cv:rect(1, flY - 9, sideW, 2, colors.yellow); cv:rect(sideW - 1, flY - 9, 2, ph - flY + 10, brass)
    local lLanX = math.max(4, sideW - 7)
    cv:rect(lLanX, flY - 15, 5, 2, darkW); cv:rect(lLanX, flY - 13, 5, 4, colors.orange); cv:rect(lLanX + 1, flY - 12, 3, 2, colors.white)
    local rStart = gx2 + 2; local rW = pw - rStart + 1
    cv:rect(rStart, flY - 9, rW, ph - flY + 10, wood)
    cv:rect(rStart, flY - 9, rW, 2, colors.yellow); cv:rect(rStart, flY - 9, 2, ph - flY + 10, brass)
    local rLanX = rStart + 2
    cv:rect(rLanX, flY - 15, 5, 2, darkW); cv:rect(rLanX, flY - 13, 5, 4, colors.orange); cv:rect(rLanX + 1, flY - 12, 3, 2, colors.white)

    -- 左右红石中继器石板 + 石拉杆
    local repW = math.max(10, math.floor(gw * 0.28))
    local lRepX = gx1 + 2; local rRepX = gx2 - repW - 1; local repY = flY + 2
    cv:rect(lRepX, repY, repW, 5, stone); cv:rect(lRepX + 2, repY + 1, 2, 2, colors.red); cv:rect(lRepX + repW - 4, repY, 2, 3, colors.red)
    if math.floor(animT * 6) % 2 == 0 or thr >= 2 then cv:set(lRepX + repW - 4, repY - 1, colors.orange) end
    cv:rect(rRepX, repY, repW, 5, stone); cv:rect(rRepX + 2, repY, 2, 3, colors.red); cv:rect(rRepX + repW - 4, repY + 1, 2, 2, S.bot.enabled and colors.lime or colors.red)
    local levX = rStart + 4; local levY = flY + 1
    cv:rect(levX, levY + 2, 6, 4, stone)
    if thr == 1 then cv:line(levX + 3, levY + 2, levX - 1, levY - 2, brass)
    elseif thr == 2 then cv:line(levX + 3, levY + 2, levX + 3, levY - 3, brass)
    else cv:line(levX + 3, levY + 2, levX + 7, levY - 2, colors.orange) end

    if recoil > 0 then
        cv:rect(gx1 - 4, gMid - 2, 6, 5, colors.yellow); cv:rect(gx2 - 1, gMid - 2, 6, 5, colors.yellow)
    end

    -- 中央大木舵轮 (8根银灰铁尖手柄)
    local whX = midX; local whY = math.floor(ph * 0.64); local R = math.min(11, math.floor(ph * 0.22))
    cv:rect(whX - 3, whY + 2, 7, ph - whY, darkW)
    local rIn = R - 2
    for dy = -R, R do
        for dx = -R - 2, R + 2 do
            local d2 = (dx * 0.85) * (dx * 0.85) + dy * dy
            if d2 <= R * R and d2 >= rIn * rIn then cv:set(whX + dx, whY + dy, (dy < 0) and (isRoyal and colors.yellow or brass) or wood) end
        end
    end
    local ang0 = (S.wheelTurn or 0) * 0.35 + math.sin(animT * 0.8) * 0.08
    for k = 0, 7 do
        local a = ang0 + k * (math.pi / 4)
        local ca, sa = math.cos(a), math.sin(a)
        cv:line(whX, whY, whX + math.floor(ca * (R + 2) * 1.15), whY + math.floor(sa * (R + 1)), isRoyal and colors.yellow or brass)
        cv:rect(whX + math.floor(ca * (R + 4) * 1.15) - 1, whY + math.floor(sa * (R + 3)), 2, 2, stone)
    end
    cv:rect(whX - 3, whY - 2, 7, 5, wood); cv:rect(whX - 2, whY - 1, 5, 3, brass); cv:set(whX, whY, colors.cyan)
end

-- ============================================================
-- [12a. 全屏沉浸欣赏模式 (100% 占满 4x3 大屏，无顶栏无底栏)]
-- ============================================================

-- ============================================================
-- 【地平线级真 3D 360° 旋转载具展台引擎 (Painter's Algorithm 透视投影)】
-- ============================================================
function SKY.draw3DShipTurnTable(cv, pw, ph, hullIdx, pCol, tCol, yaw, pitch, animT)
    local hull = SKY.HULLS[hullIdx or 1] or SKY.HULLS[1]
    local isPlane = (hull.kind == "飞机")
    local cx = math.floor(pw * 0.50)
    local cy = math.floor(ph * 0.50)

    -- 1. 极简高级地平线展厅暗背景 + 顶部聚光灯光晕
    cv:rect(1, 1, pw, ph, colors.black)
    cv:rect(cx - 26, 1, 52, 3, colors.gray)
    cv:rect(cx - 16, 1, 32, 2, colors.lightGray)
    -- 地面透视圆形旋转展台 (双环光圈)
    local platY = math.floor(ph * 0.78)
    local platRx = math.min(math.floor(pw * 0.36), 44)
    local platRy = math.max(3, math.floor(ph * 0.14))
    for deg = 0, 350, 8 do
        local a = math.rad(deg)
        local rx = cx + math.floor(math.cos(a) * platRx)
        local ry = platY + math.floor(math.sin(a) * platRy)
        cv:set(rx, ry, ((deg % 40) == 0) and colors.yellow or colors.cyan)
        local rx2 = cx + math.floor(math.cos(a) * (platRx - 6))
        local ry2 = platY + math.floor(math.sin(a) * math.max(2, platRy - 2))
        cv:set(rx2, ry2, colors.lightGray)
    end
    -- 展台旋转刻线 (随 yaw 一起转，强化 360° 立体旋转感!)
    for i = 0, 3 do
        local a = (yaw or 0) + i * (math.pi / 2)
        cv:line(cx, platY, cx + math.floor(math.cos(a) * (platRx - 7)), platY + math.floor(math.sin(a) * math.max(2, platRy - 2)), colors.gray)
    end

    -- 2. 3D 旋转投影矩阵 (Yaw + Pitch)
    local cyaw, syaw = math.cos(yaw or 0.45), math.sin(yaw or 0.45)
    local cp, sp = math.cos(pitch or 0.24), math.sin(pitch or 0.24)
    local scale = math.min(pw * 0.42, ph * 0.95)
    local function proj(x, y, z)
        local x1 = x * cyaw - z * syaw
        local z1 = x * syaw + z * cyaw
        local y2 = y * cp - z1 * sp
        local z2 = y * sp + z1 * cp
        local d = 3.2 / (3.2 + z2 * 0.45)
        return math.floor(cx + x1 * scale * d), math.floor(cy - y2 * scale * 0.52 * d), z2
    end

    local prims = {}
    local function addBox(x1, y1, z1, x2, y2, z2, col, r)
        local sx1, sy1, d1 = proj(x1, y1, z1)
        local sx2, sy2, d2 = proj(x2, y2, z2)
        prims[#prims + 1] = { z = (d1 + d2) * 0.5, kind = "seg", x1 = sx1, y1 = sy1, x2 = sx2, y2 = sy2, col = col, r = r or 1 }
    end
    local function addNode(x, y, z, col, w, h)
        local sx, sy, d = proj(x, y, z)
        prims[#prims + 1] = { z = d, kind = "dot", x = sx, y = sy, col = col, w = w or 3, h = h or 2 }
    end

    local bodyCol = (pCol == colors.gray) and colors.lightGray or pCol
    local trimCol = colors.yellow
    local darkCol = colors.lightGray
    local spin = (math.floor((animT or 0) * 14) % 2 == 0)

    if isPlane then
        -- 【3D 固定翼飞机 · 7 款差异化立体网格】
        local hid = hull.id
        local fuseStart = (hid == "twin_boom") and -0.25 or -0.92
        local fuseEnd   = (hid == "clipper") and 1.05 or 0.86
        for i = 0, 8 do
            local t = i / 8
            local x = fuseStart + t * (fuseEnd - fuseStart)
            local w = (i == 0 or i == 8) and 3 or ((hid == "clipper" or hid == "twin_boom") and 7 or ((i >= 4 and i <= 6) and 6 or 4))
            local h2 = (hid == "clipper" or hid == "twin_boom") and 4 or ((i >= 4 and i <= 6) and 3 or 2)
            local fCol = (i == 8) and colors.orange or ((hid == "triplane" and pCol == colors.white) and colors.red or bodyCol)
            addNode(x, 0.02, 0, fCol, w, h2)
        end
        -- 座舱盖 & 客舱窗
        addNode(0.22, (hid == "mustang") and 0.20 or 0.16, 0, colors.cyan, 5, 2)
        addNode(0.08, (hid == "mustang") and 0.22 or 0.18, 0, colors.white, 3, 1)
        if hid == "trimotor" or hid == "clipper" then
            for wx = -0.45, 0.35, 0.25 do
                addNode(wx, 0.04, 0.14, colors.yellow, 2, 1)
                addNode(wx, 0.04, -0.14, colors.yellow, 2, 1)
            end
        end
        -- 左右主翼 (三翼机3层 / 雏鸟高伞翼 / 野马低翼 / 水机浮筒 / 双尾撑 / 4发飞船)
        local wingSpan = (hid == "clipper") and 1.38 or ((hull.props >= 3) and 1.24 or 1.05)
        local wingY = (hid == "sparrow" or hid == "seaplane" or hid == "twin_boom" or hid == "clipper") and 0.18 or -0.02
        for s = -1, 1, 2 do
            for k = 1, 6 do
                local wz = s * (k / 6) * wingSpan
                local wxOff = (hid == "mustang") and (-k * 0.03) or 0
                addNode(0.15 + wxOff, wingY, wz, (hid == "triplane" and pCol == colors.white) and colors.red or bodyCol, 5, 2)
                if hid == "triplane" then
                    addNode(0.16, 0.13, wz, (pCol == colors.white) and colors.red or bodyCol, 5, 2)
                    addNode(0.18, 0.28, wz, (pCol == colors.white) and colors.red or bodyCol, 5, 2)
                end
            end
            if hid == "triplane" then
                addBox(0.16, -0.02, s * 0.65, 0.18, 0.28, s * 0.65, colors.brown, 1)
            elseif hid == "seaplane" then
                -- 双浮筒!
                addBox(0.18, 0.12, s * 0.48, 0.18, -0.22, s * 0.48, darkCol, 1)
                addBox(-0.22, -0.24, s * 0.48, 0.48, -0.24, s * 0.48, colors.orange, 2)
            elseif hid == "twin_boom" then
                -- 双尾撑梁与双垂尾!
                addBox(0.15, 0.12, s * 0.38, -0.92, 0.12, s * 0.38, colors.blue, 2)
                addBox(-0.92, 0.12, s * 0.38, -0.96, 0.40, s * 0.38, bodyCol, 2)
            end
            if (hull.props or 1) >= 2 then
                addNode(0.32, wingY - 0.06, s * 0.44, darkCol, 4, 2)
                addNode(0.42, wingY - 0.06, s * 0.44, spin and colors.white or colors.lightBlue, 2, 3)
            end
            if (hull.props or 1) >= 4 then
                addNode(0.24, wingY - 0.06, s * 0.88, darkCol, 4, 2)
                addNode(0.34, wingY - 0.06, s * 0.88, spin and colors.white or colors.lightBlue, 2, 3)
            end
        end
        -- 尾翼
        if hid == "twin_boom" then
            addBox(-0.92, 0.26, -0.38, -0.92, 0.26, 0.38, trimCol, 2)
        elseif hid == "clipper" then
            addBox(-0.90, 0.08, -0.44, -0.90, 0.08, 0.44, trimCol, 2)
            for _, tz in ipairs({ -0.42, 0, 0.42 }) do
                addBox(-0.90, 0.08, tz, -0.96, 0.36, tz, bodyCol, 2)
            end
        else
            addBox(-0.85, (hid == "seaplane") and 0.34 or 0.05, -0.38, -0.85, (hid == "seaplane") and 0.34 or 0.05, 0.38, trimCol, 2)
            addBox(-0.85, 0.05, 0, -0.92, 0.36, 0, bodyCol, 2)
        end
        if (hull.props or 1) == 1 or (hull.props or 1) == 3 then
            local pR = spin and 0.22 or 0.16
            addBox(fuseEnd + 0.06, -pR, 0, fuseEnd + 0.06, pR, 0, colors.white, 1)
            addBox(fuseEnd + 0.06, 0, -pR, fuseEnd + 0.06, 0, pR, colors.lightBlue, 1)
        end
        addNode(-1.06, 0.02, 0, tCol, 3, 2)

    elseif hull.id == "balloon" then
        -- 【#8 3D 条纹热气球吊篮】：高耸立体圆球 + 喷火核心 + 吊索 + 藤编吊篮
        for iy = 0, 7 do
            local u = (iy / 7) * 2 - 1
            local yy = 0.38 + u * 0.36
            local rr = math.sqrt(math.max(0.06, 1 - u * u)) * 0.46
            for a = 0, 7 do
                local ang = a * (math.pi / 4)
                local col = (a % 2 == 0) and bodyCol or ((a % 4 == 1) and colors.orange or colors.yellow)
                addNode(math.cos(ang) * rr, yy, math.sin(ang) * rr, col, 4, 3)
            end
        end
        addNode(0, -0.02, 0, spin and colors.yellow or colors.orange, 4, 3) -- 燃烧器火苗!
        for sx = -1, 1, 2 do
            for sz = -1, 1, 2 do
                addBox(sx * 0.14, 0.04, sz * 0.14, sx * 0.16, -0.24, sz * 0.16, colors.brown, 1)
            end
        end
        addNode(0, -0.26, 0, colors.brown, 9, 5)
        addNode(0, -0.22, 0, colors.magenta, 9, 2)

    else
        -- 【3D 蒸汽朋克飞艇 · 11 款差异化立体网格】
        local hid = hull.id
        local multi = (hid == "twin_zep" or hid == "bio_ark") and 2 or ((hid == "monet") and 3 or 1)
        local envLen = (hid == "orient" or hid == "monet") and 1.24 or ((hull.cargo >= 24) and 1.12 or ((hid == "blimp") and 0.78 or 0.96))
        local envRad = (hid == "cargo_zep" or hid == "monet") and 0.36 or ((hid == "mail_zep" or hid == "frigate") and 0.24 or 0.30)
        local offsets = (multi == 1) and { 0 } or ((multi == 2) and { -0.28, 0.28 } or { -0.40, 0, 0.40 })
        local envBaseCol = (hid == "bio_ark" and pCol == colors.white) and colors.green
            or ((hid == "orient" and pCol == colors.white) and colors.red or bodyCol)

        for _, oz in ipairs(offsets) do
            for i = 0, 9 do
                local u = (i / 9) * 2 - 1
                local x = u * envLen
                local rad = math.sqrt(math.max(0.05, 1 - u * u)) * envRad
                local bw = math.max(3, math.floor(rad * 22))
                local bh = math.max(2, math.floor(rad * 12))
                local col = (i % 3 == 0) and trimCol or envBaseCol
                addNode(x, 0.26, oz, col, bw, bh)
                if i >= 2 and i <= 7 then
                    addNode(x, 0.26 + rad * 0.72, oz, colors.white, math.max(2, bw - 2), 1)
                end
            end
        end
        -- 特色舰种专属 3D 立体上层/下层建筑
        if hid == "mail_zep" then
            addBox(0, 0.46, 0, 0, 0.68, 0, colors.lightBlue, 1)
            addNode(0, 0.70, 0, spin and colors.cyan or colors.white, 3, 2)
        elseif hid == "frigate" then
            addNode(0.95, 0.24, 0, colors.red, 5, 3) -- 鲨鱼红鼻
            addBox(0.10, 0.48, 0, 0.45, 0.50, 0, colors.yellow, 2) -- 背部炮塔
        elseif hid == "gunboat" then
            -- 双蒸汽烟囱 + 撞角 + 舷侧重炮
            addBox(-0.22, 0.46, 0, -0.22, 0.68, 0, darkCol, 2)
            addBox(0.20,  0.46, 0, 0.20,  0.68, 0, darkCol, 2)
            addNode(-0.26, 0.72, 0, colors.lightBlue, 4, 2)
            addBox(0.75, -0.22, 0, 1.08, -0.18, 0, colors.yellow, 2)
            for _, gx in ipairs({ -0.30, 0.05, 0.38 }) do
                addBox(gx, -0.22, 0.14, gx, -0.22, 0.34, colors.orange, 1)
                addBox(gx, -0.22, -0.14, gx, -0.22, -0.34, colors.orange, 1)
            end
        elseif hid == "bio_ark" then
            -- 背部两座发光青绿生态玻璃穹顶!
            for _, gx in ipairs({ -0.36, 0.36 }) do
                addNode(gx, 0.48, 0, colors.cyan, 9, 5)
                addNode(gx, 0.46, 0, colors.lime, 5, 3)
            end
        elseif hid == "dread" then
            -- 下层装甲副囊 + 司令塔 + 重炮
            for i = 0, 6 do
                local x = -0.60 + (i / 6) * 1.30
                addNode(x, 0.02, 0, colors.blue, 6, 3)
            end
            addNode(0.15, 0.52, 0, colors.cyan, 6, 3)
        elseif hid == "monet" then
            -- 三囊顶部天桥指挥塔 + 鎏金船首像
            addBox(-0.10, 0.52, -0.40, -0.10, 0.52, 0.40, colors.yellow, 2)
            addNode(-0.10, 0.62, 0, colors.cyan, 6, 3)
            addNode(-0.10, 0.74, 0, spin and colors.orange or colors.yellow, 3, 2)
            addBox(1.05, -0.18, 0, 1.35, -0.10, 0, colors.yellow, 2)
        end

        -- 悬索 + 下方立体舰桥吊舱 / 货艇彩色集装箱
        addBox(0.35, 0.10, 0, 0.30, -0.18, 0, colors.brown, 1)
        addBox(-0.35, 0.10, 0, -0.30, -0.18, 0, colors.brown, 1)
        if hid == "cargo_zep" then
            addNode(-0.38, -0.26, 0, colors.orange, 6, 4)
            addNode(0.00,  -0.26, 0, colors.cyan,   6, 4)
            addNode(0.38,  -0.26, 0, colors.lime,   6, 4)
            addNode(0.68,  -0.22, 0, colors.blue,   5, 3)
        else
            local gondCol = (hid == "orient") and colors.red or colors.brown
            for i = -3, 3 do
                addNode(i * 0.18, -0.22, 0, gondCol, (hid == "orient" or hid == "monet") and 6 or 5, 3)
            end
            addNode(0.36, -0.20, 0.14, colors.cyan, 4, 2)
            addNode(0.36, -0.20, -0.14, colors.cyan, 4, 2)
            if hull.hasTavern then
                addNode(-0.10, -0.22, 0.15, colors.yellow, 4, 2)
                addNode(-0.10, -0.22, -0.15, colors.yellow, 4, 2)
            end
        end
        addBox(-envLen, 0.26, -0.34, -envLen, 0.26, 0.34, trimCol, 2)
        addBox(-envLen, 0.04, 0, -envLen, 0.50, 0, envBaseCol, 2)
        for s = -1, 1, 2 do
            addNode(-0.20, -0.12, s * 0.42, darkCol, 4, 2)
            addNode(-0.34, -0.12, s * 0.42, spin and tCol or colors.white, 3, 2)
        end
    end

    -- 360° 立体挂载玩家当前装备的外挂模块 (仅当展台显示当前座驾时)
    if S.parts and S.flagship and (hullIdx or 1) == (S.flagship.hullIdx or 1) then
        local engP, holdP, armP, gunP = S.parts["引擎"], S.parts["货舱"], S.parts["装甲"], S.parts["武装"]
        if holdP == "aux_tank" then
            addBox(-0.28, -0.32, 0, 0.28, -0.32, 0, colors.lightBlue, 2)
            addNode(0.30, -0.32, 0, colors.orange, 3, 2)
        elseif holdP == "net_bag" or holdP == "mag_crane" then
            addNode(0, -0.36, 0, (holdP == "mag_crane") and colors.cyan or colors.orange, 7, 3)
        end
        if armP == "rivet" or armP == "aegis_plate" then
            local aCol = (armP == "aegis_plate") and (spin and colors.cyan or colors.purple) or colors.yellow
            for s = -1, 1, 2 do
                addBox(-0.45, -0.10, s * 0.26, 0.45, -0.10, s * 0.26, aCol, 1)
            end
        end
        if engP == "ion_thruster" then
            for s = -1, 1, 2 do
                addNode(-0.98, 0.0, s * 0.28, colors.cyan, 4, 3)
                addBox(-1.02, 0.0, s * 0.28, -1.30, 0.0, s * 0.28, spin and colors.white or colors.cyan, 2)
            end
        elseif engP == "scrap_turbo" then
            addNode(-0.62, 0.16, 0, colors.orange, 4, 2)
        end
        if gunP == "cannon2" then
            addBox(0.15, 0.34, 0.12, 0.65, 0.34, 0.12, colors.yellow, 1)
            addBox(0.15, 0.34, -0.12, 0.65, 0.34, -0.12, colors.yellow, 1)
        elseif gunP == "plasma_gun" then
            addBox(0.20, -0.14, 0.24, 0.72, -0.14, 0.24, colors.red, 2)
            addBox(0.20, -0.14, -0.24, 0.72, -0.14, -0.24, colors.red, 2)
        elseif gunP == "laser_mk1" or gunP == "laser_mk2" then
            local lCol = (gunP == "laser_mk2") and colors.pink or colors.cyan
            addBox(0.25, 0.36, 0, 0.96, 0.36, 0, lCol, 2)
            addNode(1.00, 0.36, 0, spin and colors.white or lCol, 4, 2)
        end
    end

    -- 如果已安装脉冲/轨道激光炮，在 3D 机头实时发射炫酷激光束!
    if S.parts and (S.parts["武装"] == "laser_mk1" or S.parts["武装"] == "laser_mk2") then
        local bCol = (math.floor((animT or 0) * 10) % 2 == 0) and colors.cyan or colors.white
        addBox(0.85, -0.05, 0, 1.55, -0.05, 0, bCol, 1)
    end

    -- Painter's Algorithm: 从远到近 (z 大 -> z 小) 排序绘制，确保 360° 立体遮挡真实自然!
    table.sort(prims, function(a, b) return a.z > b.z end)
    for _, p in ipairs(prims) do
        if p.kind == "dot" then
            cv:rect(p.x - math.floor(p.w / 2), p.y - math.floor(p.h / 2), p.w, p.h, p.col)
        else
            cv:line(p.x1, p.y1, p.x2, p.y2, p.col)
            if p.r >= 2 then cv:line(p.x1, p.y1 + 1, p.x2, p.y2 + 1, p.col) end
        end
    end
end

function SKY.renderFullscreen()
    useTarget(buf, W, H)
    HITBOXES = {}
    buf.setVisible(false)
    if not SKY.fsCanvas or SKY.fsCanvas.cw ~= W or SKY.fsCanvas.ch ~= H then
        SKY.fsCanvas = SubCanvas.new(W, H, colors.black)
    end
    local cv = SKY.fsCanvas; local pw, ph = cv.pw, cv.ph
    local curHullIdx = S.flagship.hullIdx or 1
    local curHull = SKY.HULLS[curHullIdx] or SKY.HULLS[1]
    local pCol = (SKY.PAINTS[S.flagship.paintIdx] or SKY.PAINTS[1]).col
    local tCol = (SKY.TRAILS[S.flagship.trailIdx] or SKY.TRAILS[1]).col
    local viewMode = S.viewMode or "fpv"

    if viewMode == "showcase" then
        -- 【全屏 360° 地平线 3D 鉴赏展厅】：100% 占满 4x3 大屏，超大 3D 载具旋转展示!
        SKY.draw3DShipTurnTable(cv, pw, ph, curHullIdx, pCol, tCol, S.ttYaw or 0.45, S.ttPitch or 0.24, S.simTime)
    elseif viewMode == "tpv" then
        SKY.drawWindowSky(cv, 1, 1, pw, ph)
        for cx = 1, pw, 18 do
            local cy = ph - 5 + math.floor(math.sin(cx * 0.18 + S.simTime * 1.2) * 1.5)
            cv:rect((cx - math.floor(S.simTime * 9)) % pw, cy, 16, 5, (SKY.getEffectiveSky() == "blue") and colors.white or colors.lightGray)
        end
        SKY.drawShipSideView(cv, math.floor(pw / 2) + 4, math.floor(ph * 0.56), curHullIdx, pCol, tCol, 1.35, S.simTime)
    else
        SKY.drawFpvSteampunkDeck(cv, pw, ph, pCol, tCol, S.simTime)
    end

    if S.cannonFX then
        for _, fx in ipairs(S.cannonFX) do
            cv:rect(math.floor(pw / 2 + fx.x) - 1, math.floor(ph * 0.55 + fx.y), 3, 2, fx.smoke and colors.white or colors.orange)
        end
    end
    if S.confetti then
        for _, cf in ipairs(S.confetti) do
            cv:rect(math.floor(cf.x), math.floor(cf.y), 2, 2, cf.col)
        end
    end

    cv:render(1, 1)

    local skyNames = { blue = "蓝天", sunset = "落日", black = "黑夜", aurora = "极光" }
    local effSky = SKY.getEffectiveSky()
    if viewMode == "showcase" then
        -- 全屏 360° 鉴赏极简顶栏 + 底部悬浮涂装色卡条
        local _, maxF, maxC = SKY.getShipStats(curHullIdx)
        drawText(2, 1, string.format("★ 360°鉴赏 · %s [%s] 速%.1fx 舱%dt ★%s", curHull.name, curHull.kind, curHull.speed, maxC, curHull.perkName or ""), colors.yellow, colors.black, W - 40)
        drawKeycap("tt_rot",   W - 38, 1, 5, "◀转",   colors.cyan,   colors.gray, nil, "L")
        drawKeycap("tt_rot",   W - 32, 1, 6, S.ttPaused and "▶自转" or "⏸暂停", colors.lime, colors.gray, nil, "P")
        drawKeycap("tt_rot",   W - 25, 1, 5, "转▶",   colors.cyan,   colors.gray, nil, "R")
        drawKeycap("tt_rot",   W - 19, 1, 5, "俯仰",  colors.yellow, colors.gray, nil, "T")
        drawKeycap("tog_view", W - 13, 1, 6, "1人称", colors.cyan,   colors.gray, colors.cyan)
        drawKeycap("fs_exit",  W - 6,  1, 5, "退出",  colors.white,  colors.gray, colors.red)
        -- 底部一行极简悬浮涂装色卡 (直接试穿/购买，不遮挡 3D 主体!)
        local px = 2; local pw2 = math.floor((W - 4) / #SKY.PAINTS)
        for i, pt in ipairs(SKY.PAINTS) do
            local isO = (S.ownedPaints and S.ownedPaints[i]) or (pt.price == 0)
            local isEq = (S.flagship.paintIdx == i)
            local lbl = isEq and ("★" .. utf8Trunc(pt.name, 4)) or (isO and utf8Trunc(pt.name, 6) or (utf8Trunc(pt.name, 4) .. fmtMoney(pt.price)))
            drawKeycap("paint_buy", px, H, pw2 - 1, lbl, isEq and colors.yellow or pt.col, isEq and colors.lightGray or colors.black, isEq and colors.yellow or (isO and colors.lime or nil), i)
            px = px + pw2
        end
    else
        -- 可点击隐形热区：点中央船舵转舵，点右侧拉杆换航速!
        addHit("turn_wheel", math.floor(W * 0.36), math.floor(H * 0.50), math.floor(W * 0.28), math.floor(H * 0.42))
        addHit("set_thr",    math.floor(W * 0.72), math.floor(H * 0.58), math.floor(W * 0.26), math.floor(H * 0.38))
        drawText(2, 1, string.format("%s · %s · %dm", curHull.short, skyNames[effSky] or "晴空", math.floor(S.alt or 1280)),
            (effSky == "aurora") and colors.lime or colors.white, colors.black)
        if S.shootingStar then
            drawKeycap("wish_star", W - 43, 1, 7, "★许愿", colors.yellow, colors.gray, colors.yellow)
        end
        drawKeycap("fs_show",   W - 35, 1, 6, "3D鉴赏", colors.orange, colors.gray, colors.yellow)
        drawKeycap("tog_view",  W - 28, 1, 6, viewMode == "tpv" and "1人称" or "3人称", colors.cyan,   colors.gray, colors.cyan)
        drawKeycap("sky_cycle", W - 21, 1, 6, skyNames[effSky] or "天色", colors.yellow, colors.gray, colors.yellow)
        drawKeycap("fire_can",  W - 14, 1, 6, "开炮!", colors.orange, colors.gray, colors.orange)
        drawKeycap("fs_exit",   W - 7,  1, 6, "退出",  colors.white,  colors.gray, colors.red)
    end
    buf.setVisible(true)
end

-- ============================================================
-- [12b. 页面 6：旗舰 (蒸汽朋克室外舵台 / 第三人称外景 / 船坞购船 / 家里 / 酒馆 / 温室)]
-- ============================================================

-- 【10 大生态地貌原生建筑背景】
function SKY.drawBiomeBackdrop(cv, pw, apronY, bId, envType, curN, simT)
    local blink = (math.floor(simT * 2.5) % 2 == 0)
    if bId == "coast" then
        local lx = 12
        cv:rect(lx, apronY - 17, 5, 17, colors.white)
        for ty = apronY - 15, apronY - 3, 4 do cv:rect(lx, ty, 5, 2, colors.red) end
        cv:rect(lx - 1, apronY - 19, 7, 2, colors.gray)
        cv:rect(lx + 1, apronY - 21, 3, 2, colors.yellow)
        local dir = math.sin(simT * 1.5)
        for k = 1, 10 do cv:set(lx + 2 + math.floor(dir * k * 2), apronY - 21 - math.floor(k * 0.3), colors.yellow) end
    elseif bId == "snow" or bId == "taiga" then
        for tx = 6, pw - 12, 26 do
            if math.abs(tx - math.floor(pw * 0.44)) > 16 then
                cv:tri(tx, apronY - 3, tx + 8, apronY - 3, tx + 4, apronY - 12, colors.green)
                cv:tri(tx + 1, apronY - 9, tx + 7, apronY - 9, tx + 4, apronY - 14, colors.white)
                cv:rect(tx + 3, apronY - 3, 2, 3, colors.brown)
            end
        end
        local hx = pw - 22
        cv:rect(hx, apronY - 9, 14, 9, colors.brown)
        cv:tri(hx - 2, apronY - 9, hx + 16, apronY - 9, hx + 7, apronY - 15, colors.white)
        cv:rect(hx + 3, apronY - 6, 3, 3, colors.yellow); cv:rect(hx + 9, apronY - 6, 3, 3, colors.orange)
    elseif bId == "desert" then
        local dx = pw - 26
        cv:rect(dx, apronY - 10, 18, 10, colors.brown)
        cv:fillCircle(dx + 9, apronY - 11, 5.2, colors.yellow)
        cv:rect(dx + 8, apronY - 18, 2, 3, colors.orange)
        cv:rect(dx + 6, apronY - 5, 6, 5, colors.black)
        cv:rect(14, apronY - 8, 2, 8, colors.green); cv:rect(11, apronY - 6, 3, 1, colors.green); cv:rect(16, apronY - 5, 3, 1, colors.green)
    elseif bId == "canyon" then
        cv:rect(6, apronY - 15, 5, 15, colors.orange); cv:rect(20, apronY - 15, 5, 15, colors.orange)
        cv:rect(6, apronY - 17, 19, 4, colors.red)
        cv:rect(pw - 18, apronY - 18, 10, 18, colors.brown); cv:rect(pw - 19, apronY - 19, 12, 2, colors.orange)
    elseif bId == "volcano" then
        cv:tri(2, apronY, 34, apronY, 18, apronY - 21, colors.gray)
        cv:line(18, apronY - 20, 15, apronY - 8, colors.orange); cv:line(18, apronY - 20, 22, apronY - 5, colors.red)
        cv:rect(15, apronY - 21, 6, 2, blink and colors.yellow or colors.orange)
        local em = math.floor(simT * 6) % 6
        cv:set(17, apronY - 22 - em, colors.yellow); cv:set(20, apronY - 24 - (em % 4), colors.orange)
    elseif bId == "rainforest" or bId == "swamp" then
        for tx = 8, pw - 16, 24 do
            if math.abs(tx - math.floor(pw * 0.44)) > 16 then
                cv:rect(tx + 3, apronY - 9, 2, 9, colors.brown)
                cv:fillEllipse(tx + 4, apronY - 10, 6, 3.2, colors.green)
                cv:fillEllipse(tx + 4, apronY - 12, 4, 2.0, colors.lime)
            end
        end
    elseif bId == "waste" then
        local wx = 12
        cv:line(wx, apronY, wx + 4, apronY - 18, colors.brown); cv:line(wx + 8, apronY, wx + 4, apronY - 18, colors.brown)
        cv:rect(wx + 1, apronY - 11, 6, 1, colors.gray); cv:rect(wx + 2, apronY - 6, 4, 1, colors.gray)
        cv:set(wx + 4, apronY - 19, blink and colors.red or colors.orange)
    elseif bId == "grass" then
        local wx, wy = 16, apronY - 14
        cv:rect(wx - 2, wy, 5, 14, colors.white); cv:rect(wx - 3, wy - 2, 7, 2, colors.red)
        local ang = simT * 1.6
        for b = 0, 3 do
            local a = ang + b * 1.57
            cv:line(wx, wy, wx + math.floor(math.cos(a) * 7), wy + math.floor(math.sin(a) * 7), colors.yellow)
        end
    end
end

-- 【玩家实地自建港口天际线实时渲染 (Lv.1~3 随建造真实拔地而起!)】
function SKY.drawPortBuildingsScene(cv, pw, baseY, nodeId, simT)
    if not S.portBuilds or not S.portBuilds[nodeId] then return end
    local pb = S.portBuilds[nodeId]
    local blink = (math.floor(simT * 3) % 2 == 0)

    local depLv = pb.depot or 0
    if depLv > 0 then
        local bx = 6
        local h2 = 7 + depLv * 3
        cv:fillCircle(bx + 5, baseY - h2 + 4, 4.2, colors.lightGray)
        cv:rect(bx + 1, baseY - h2 + 4, 9, h2 - 4, colors.lightGray)
        cv:rect(bx + 2, baseY - h2 + 5, 7, 2, colors.lime)
        if depLv >= 2 then
            cv:fillCircle(bx + 14, baseY - h2 + 5, 3.8, colors.white)
            cv:rect(bx + 10, baseY - h2 + 5, 8, h2 - 5, colors.lightGray)
            cv:rect(bx + 11, baseY - h2 + 6, 6, 2, blink and colors.lime or colors.yellow)
        end
        if depLv >= 3 then
            cv:rect(bx + 9, baseY - h2 + 2, 4, 1, colors.orange)
            cv:set(bx + 5, baseY - h2 - 1, colors.lime)
        end
    end

    local wsLv = pb.workshop or 0
    if wsLv > 0 then
        local bx = math.floor(pw * 0.20)
        local bh = 8 + wsLv * 3
        cv:rect(bx, baseY - bh, 14, bh, colors.brown)
        cv:rect(bx - 1, baseY - bh, 16, 2, colors.orange)
        cv:rect(bx + 2, baseY - bh - 5, 3, 5, colors.gray)
        local sm = math.floor(simT * 5) % 4
        cv:rect(bx + 2 + sm, baseY - bh - 7, 3, 2, colors.white)
        for wy = baseY - bh + 3, baseY - 3, 3 do
            cv:rect(bx + 3, wy, 3, 2, colors.yellow); cv:rect(bx + 8, wy, 3, 2, colors.orange)
        end
    end

    local ghLv = pb.greenhouse or 0
    if ghLv > 0 then
        local bx = math.floor(pw * 0.58)
        local rad = 5 + ghLv * 1.5
        cv:fillEllipse(bx, baseY - 2, rad + 2, rad * 0.85, colors.cyan)
        cv:fillEllipse(bx, baseY - 2, rad, rad * 0.65, colors.green)
        cv:rect(bx - 2, baseY - 5, 2, 4, colors.lime); cv:rect(bx + 2, baseY - 4, 2, 3, colors.yellow)
        cv:rect(bx - math.floor(rad + 2), baseY - 2, math.floor((rad + 2) * 2), 2, colors.lightGray)
    end

    local tmLv = pb.terminal or 0
    if tmLv > 0 then
        local bx = math.floor(pw * 0.72)
        local th = 12 + tmLv * 4
        cv:rect(bx, baseY - th, 6, th, colors.lightGray)
        cv:rect(bx - 2, baseY - th - 3, 10, 4, colors.blue)
        cv:rect(bx - 1, baseY - th - 2, 8, 2, colors.cyan)
        local rW = blink and 7 or 3
        cv:rect(bx + 3 - math.floor(rW / 2), baseY - th - 5, rW, 1, colors.yellow)
        cv:set(bx + 3, baseY - th - 4, colors.orange)
    end

    local tuLv = pb.turret or 0
    if tuLv > 0 then
        local bx = math.floor(pw * 0.86)
        local th = 9 + tuLv * 3
        cv:rect(bx, baseY - th, 7, th, colors.gray)
        cv:rect(bx + 1, baseY - th - 3, 5, 3, colors.red)
        cv:line(bx + 3, baseY - th - 3, bx + 9, baseY - th - 8, colors.cyan)
        if blink then
            cv:line(bx + 9, baseY - th - 8, bx + 15, baseY - th - 13, colors.white)
        end
    end

    local mnLv = pb.monument or 0
    if mnLv > 0 then
        local bx = math.floor(pw * 0.34)
        local mh = 16 + mnLv * 5
        cv:rect(bx, baseY - mh, 10, mh, colors.blue)
        cv:rect(bx + 1, baseY - mh, 8, 1, colors.yellow)
        cv:tri(bx, baseY - mh, bx + 10, baseY - mh, bx + 5, baseY - mh - 6, colors.yellow)
        cv:set(bx + 5, baseY - mh - 7, blink and colors.white or colors.orange)
        for wy = baseY - mh + 2, baseY - 3, 3 do
            cv:rect(bx + 2, wy, 2, 1, colors.yellow); cv:rect(bx + 6, wy, 2, 1, colors.cyan)
        end
    end
end

-- 【阶段1：停机坪 / 飞艇对接空港实景】：生态地貌原生建筑 + 玩家实地自建大楼天际线 + 主角座驾!
function SKY.drawDockedPortScene(cv, pw, ph, curN, hullIdx, pCol, tCol, simT)
    SKY.drawWindowSky(cv, 1, 1, pw, ph)
    local bId = SKY.getBiome(curN.x, curN.y)
    local envType = curN.envType or "land"
    local h = SKY.HULLS[hullIdx or 1] or SKY.HULLS[1]
    local apronY = math.floor(ph * 0.68)
    local blink = (math.floor(simT * 2.5) % 2 == 0)

    local hillCol = (bId == "grass" or bId == "rainforest") and colors.green
        or (bId == "desert") and colors.brown
        or (bId == "canyon") and colors.orange
        or (bId == "volcano") and colors.red
        or (bId == "snow" or bId == "taiga") and colors.white
        or (bId == "swamp") and colors.green
        or (bId == "waste") and colors.gray
        or colors.blue
    if envType ~= "sky_island" and envType ~= "sea" then
        for hx = 1, pw, 7 do
            local hh = 3 + math.floor(math.abs(math.sin(hx * 0.07 + curN.id)) * 6)
            cv:rect(hx, apronY - hh, 7, hh, hillCol)
        end
    end

    SKY.drawBiomeBackdrop(cv, pw, apronY, bId, envType, curN, simT)
    SKY.drawPortBuildingsScene(cv, pw, apronY, curN.id, simT)

    if curN.role ~= "wild" and SKY.getPortBuildCount(curN.id) == 0 then
        cv:rect(9, apronY - 12, 1, 12, colors.lightGray)
        cv:rect(10, apronY - 12, 4, 2, colors.orange)
        cv:rect(14, apronY - 11, 3, 2, colors.white)
    end

    if envType == "sea" then
        cv:rect(1, apronY, pw, ph - apronY + 1, colors.blue)
        for wy = apronY + 2, ph - 1, 3 do
            for wx = 2, pw - 6, 12 do
                local shift = math.floor(simT * 4 + wy) % 12
                cv:rect((wx + shift) % pw, wy, 5, 1, (wy % 2 == 0) and colors.cyan or colors.lightBlue)
            end
        end
        cv:rect(4, apronY - 1, pw - 8, 5, colors.gray)
        cv:rect(4, apronY - 1, pw - 8, 1, colors.lightGray)
        for px = 8, pw - 10, 14 do
            cv:rect(px, apronY + 4, 2, 4, colors.brown)
            cv:rect(px, apronY, 3, 1, colors.yellow)
        end
    elseif envType == "sky_island" then
        for i = 1, 6 do
            local cx = ((i * 28 - math.floor(simT * 4.5)) % (pw + 20)) - 10
            cv:rect(cx, ph - 5 + (i % 3), 16, 3, colors.white)
            cv:rect(cx + 2, ph - 6 + (i % 3), 10, 1, colors.lightBlue)
        end
        local islX, islW = 5, pw - 10
        cv:rect(islX, apronY, islW, 5, (curN.role == "farmland") and colors.green or colors.lightGray)
        cv:rect(islX, apronY, islW, 1, (curN.role == "farmland") and colors.lime or colors.cyan)
        cv:rect(islX + 6, apronY + 5, islW - 12, 4, colors.gray)
        cv:rect(islX + 16, apronY + 9, islW - 32, 4, colors.brown)
        for kx = islX + 14, islX + islW - 16, 22 do
            cv:rect(kx, apronY + 11, 3, 4, blink and colors.cyan or colors.purple)
        end
    else
        cv:rect(1, apronY, pw, ph - apronY + 1, (curN.role == "wild" or curN.role == "farmland") and hillCol or colors.gray)
        cv:rect(1, apronY, pw, 1, colors.lightGray)
        for lx = 8, pw - 10, 12 do
            cv:rect(lx, apronY + 4, 6, 1, colors.yellow)
        end
        for lx = 10, pw - 10, 20 do
            cv:rect(lx, apronY + 1, 2, 1, blink and colors.lime or colors.orange)
        end
    end

    local shipCx = math.floor(pw * 0.44)
    if h.kind == "飞机" then
        local shipCy = apronY - 3
        cv:rect(shipCx - 17, apronY + 1, 36, 4, colors.black)
        SKY.drawShipSideView(cv, shipCx, shipCy, hullIdx, pCol, tCol, 1.15, simT, true)
        cv:rect(shipCx - 6, apronY, 3, 2, colors.yellow)
        cv:rect(shipCx + 5, apronY, 3, 2, colors.yellow)
        cv:line(shipCx - 13, apronY + 1, shipCx - 9, apronY - 4, colors.lightGray)
    else
        -- 工业桁架钢结构停泊塔 (内构美学：交叉斜撑 + 观景平台 + 铰接登船廊桥 + 系留钢缆)
        local mastX = shipCx + 24
        local shipCy = apronY - 12
        cv:rect(mastX,     apronY - 25, 1, 26, colors.lightBlue)
        cv:rect(mastX + 5, apronY - 25, 1, 26, colors.lightBlue)
        for ty = apronY - 23, apronY - 3, 5 do
            cv:line(mastX, ty, mastX + 5, ty + 4, colors.lightGray)
            cv:line(mastX + 5, ty, mastX, ty + 4, colors.gray)
        end
        cv:rect(mastX - 2, apronY - 26, 10, 2, colors.lightGray)
        cv:rect(mastX - 1, apronY - 25, 8,  1, colors.orange)
        cv:rect(mastX + 2, apronY - 28, 2,  2, blink and colors.orange or colors.yellow)
        cv:rect(shipCx + 10, shipCy + 1, 15, 2, colors.lightGray)
        cv:rect(shipCx + 10, shipCy,     15, 1, colors.orange)
        cv:line(shipCx + 12, shipCy - 4, mastX, apronY - 24, colors.white)
        SKY.drawShipSideView(cv, shipCx, shipCy, hullIdx, pCol, tCol, 1.15, simT, true)
    end
end

-- 【阶段2：走出空港后的街道实景】：严格只绘制当前地点真实存在的设施建筑，绝不虚构任何多余建筑！
function SKY.drawPortStreetScene(cv, pw, ph, curN, simT)
    SKY.drawWindowSky(cv, 1, 1, pw, ph)
    local blink = (math.floor(simT * 2.5) % 2 == 0)
    local stY = math.floor(ph * 0.72)
    SKY.drawPortBuildingsScene(cv, pw, stY, curN.id, simT)
    cv:rect(1, stY, pw, ph - stY + 1, colors.gray)
    cv:rect(1, stY, pw, 2, colors.lightGray)
    for sx = 6, pw - 8, 12 do cv:rect(sx, stY + 5, 5, 1, colors.yellow) end

    local facs = SKY.getPortFacilities(curN.role)
    local count = #facs
    for idx, f in ipairs(facs) do
        local bx = math.floor(pw * (idx / (count + 1))) - 14
        if f == "tavern" then
            cv:rect(bx, stY - 16, 28, 16, colors.brown)
            cv:tri(bx - 3, stY - 16, bx + 31, stY - 16, bx + 14, stY - 23, colors.red)
            cv:rect(bx + 20, stY - 23, 3, 5, colors.gray)
            cv:rect(bx + 4, stY - 11, 5, 4, colors.yellow)
            cv:rect(bx + 19, stY - 11, 5, 4, colors.orange)
            cv:rect(bx + 11, stY - 7, 6, 7, colors.black)
        elseif f == "shop" then
            cv:rect(bx, stY - 14, 28, 14, colors.lightGray)
            for ax = 0, 24, 4 do
                cv:rect(bx + ax, stY - 16, 2, 3, colors.orange)
                cv:rect(bx + ax + 2, stY - 16, 2, 3, colors.white)
            end
            cv:rect(bx + 4, stY - 10, 7, 5, colors.cyan)
            cv:rect(bx + 17, stY - 10, 7, 5, colors.cyan)
            cv:rect(bx + 12, stY - 6, 4, 6, colors.black)
        elseif f == "garage" then
            cv:rect(bx - 2, stY - 18, 32, 18, colors.gray)
            cv:rect(bx + 3, stY - 12, 22, 12, colors.black)
            cv:rect(bx - 4, stY - 22, 36, 3, colors.yellow)
            cv:rect(bx - 3, stY - 20, 2, 20, colors.orange)
            cv:rect(bx + 29, stY - 20, 2, 20, colors.orange)
        elseif f == "casino" then
            cv:rect(bx, stY - 24, 28, 24, colors.purple)
            cv:rect(bx + 4, stY - 28, 20, 4, colors.pink)
            for wy = stY - 21, stY - 9, 4 do
                cv:rect(bx + 4, wy, 4, 2, blink and colors.yellow or colors.pink)
                cv:rect(bx + 20, wy, 4, 2, blink and colors.cyan or colors.yellow)
            end
            cv:rect(bx + 10, stY - 8, 8, 8, colors.yellow)
        elseif f == "armory" then
            cv:rect(bx, stY - 16, 28, 16, colors.gray)
            cv:rect(bx + 6, stY - 21, 16, 5, colors.red)
            cv:line(bx + 14, stY - 21, bx + 24, stY - 26, colors.cyan)
            cv:rect(bx + 10, stY - 8, 8, 8, colors.black)
        elseif f == "realty" then
            cv:rect(bx + 2, stY - 25, 24, 25, colors.blue)
            cv:rect(bx, stY - 27, 28, 3, colors.yellow)
            for wy = stY - 21, stY - 9, 4 do
                cv:rect(bx + 6, wy, 4, 2, colors.yellow)
                cv:rect(bx + 16, wy, 4, 2, colors.lightBlue)
            end
            cv:rect(bx + 11, stY - 7, 6, 7, colors.black)
        end
    end
end

function SKY.drawInteriorFarm(cv, pw, ph, curN, simT)
    SKY.drawWindowSky(cv, 1, 1, pw, ph)
    local flY = math.floor(ph * 0.66)
    local isSky = (curN.envType == "sky_island")
    if isSky then
        for i = 1, 5 do
            local cx = ((i * 32 - math.floor(simT * 4)) % (pw + 20)) - 10
            cv:rect(cx, ph - 5 + (i % 3), 16, 3, colors.white)
        end
        cv:rect(6, flY, pw - 12, 8, colors.green)
        cv:rect(12, flY + 8, pw - 24, 5, colors.brown)
    else
        cv:rect(1, flY, pw, ph - flY + 1, colors.green)
    end
    for ry = flY + 2, flY + 7, 2 do
        for rx = 8, pw - 12, 6 do
            cv:rect(rx, ry, 4, 1, colors.yellow)
        end
    end
    cv:rect(10, flY - 12, 20, 12, colors.red)
    cv:tri(7, flY - 12, 33, flY - 12, 20, flY - 18, colors.brown)
    cv:rect(16, flY - 7,  8,  7,  colors.black)
    local wx, wy = pw - 26, flY - 18
    cv:rect(wx - 3, wy, 7, 18, colors.white)
    cv:rect(wx - 4, wy - 2, 9, 3, colors.brown)
    local ang = simT * 1.8
    for b = 0, 3 do
        local a = ang + b * 1.57
        cv:line(wx, wy, wx + math.floor(math.cos(a) * 10), wy + math.floor(math.sin(a) * 10), colors.yellow)
    end
end

function SKY.drawInteriorFuel(cv, pw, ph, curN, simT)
    local blink = (math.floor(simT * 2.5) % 2 == 0)
    SKY.drawWindowSky(cv, 1, 1, pw, ph)
    local flY = math.floor(ph * 0.70)
    cv:rect(1, flY, pw, ph - flY + 1, colors.gray)
    cv:rect(1, flY, pw, 2, colors.yellow)
    cv:rect(14, flY - 18, 22, 18, colors.lightGray)
    cv:rect(14, flY - 12, 22, 3,  colors.lime)
    cv:rect(42, flY - 18, 22, 18, colors.lightGray)
    cv:rect(42, flY - 12, 22, 3,  colors.lime)
    cv:rect(36, flY - 10, 6,  2,  colors.orange)
    local px = pw - 28
    cv:rect(px, flY - 12, 14, 12, colors.red)
    cv:rect(px + 2, flY - 10, 10, 4, blink and colors.lime or colors.yellow)
    cv:rect(px + 14, flY - 8, 3, 6, colors.black)
end

-- ============================================================
-- 【Keep Driving 沉浸式像素室内场景群】：酒馆 / 商店 / 改船厂车间 / 报废场 / 军火坊 / 荒野营地
-- 墙上海报直接贴在各店铺/车间/围墙上，融入游戏世界!
-- ============================================================
function SKY.drawInteriorTavern(cv, pw, ph, curN, simT)
    -- 【Keep Driving 风格路边酒馆/小酒馆】：左侧昏暗夜窗+点唱机+木卡座旅人，右侧黑板酒单+暖光吊灯+墙上海报
    local blink = (math.floor(simT * 2.2) % 2 == 0)
    local splitX = math.floor(pw * 0.50)
    cv:rect(1, 1, pw, ph, colors.black)
    -- 左半边：深沉木墙 + 路边夜窗 (透出深蓝夜空与远灯)
    cv:ditherRect(2, 2, splitX - 3, ph - 3, colors.black, colors.brown, 1)
    cv:rect(6, 5, 28, 13, colors.blue)
    cv:ditherRect(6, 12, 28, 6, colors.blue, colors.purple, 2)
    cv:rect(19, 5, 1, 13, colors.black); cv:rect(6, 11, 28, 1, colors.black) -- 窗格
    cv:set(12, 8, colors.yellow); cv:set(26, 7, colors.white) -- 窗外远星/路灯
    -- 复古霓虹点唱机 (Jukebox)
    local jx = splitX - 16
    cv:rect(jx, 9, 12, 16, colors.brown)
    cv:rect(jx + 1, 10, 10, 5, blink and colors.orange or colors.yellow)
    cv:rect(jx + 2, 16, 8, 7, colors.gray)
    cv:rect(jx + 3, 17, 6, 2, colors.cyan)
    -- 卡座木桌 + 两位落座旅人剪影 + 暖光桌灯
    local by = math.floor(ph * 0.62)
    cv:ditherRect(8, by - 8, 26, 10, colors.brown, colors.orange, 1)
    cv:rect(6,  by - 5, 5, 10, colors.red)   -- 卡座皮椅左
    cv:rect(30, by - 5, 5, 10, colors.red)   -- 卡座皮椅右
    cv:rect(11, by,     19, 3, colors.brown) -- 木桌
    cv:rect(19, by - 3, 3, 3, colors.yellow) -- 桌灯
    cv:rect(12, by - 7, 4, 4, colors.lightBlue) -- 旅人A
    cv:rect(25, by - 7, 4, 4, colors.magenta)   -- 旅人B
    -- 右半边：深炭色黑板酒单区 + 顶部暖光吊灯 + 墙角贴纸海报
    cv:rect(splitX, 2, pw - splitX - 1, ph - 3, colors.gray)
    cv:rect(splitX + 2, 4, pw - splitX - 5, ph - 7, colors.black)
    -- 顶部一排微小暖灯
    for lx = splitX + 8, pw - 10, 14 do
        cv:rect(lx, 3, 3, 1, blink and colors.yellow or colors.orange)
    end
end

function SKY.drawInteriorShop(cv, pw, ph, curN, simT)
    -- 【Keep Driving 风格大界面货架商店】：左侧大幅双排木质货架商品陈列(含像素图标)，右侧收银台+店主+墙海报
    local blink = (math.floor(simT * 2.2) % 2 == 0)
    local splitX = math.floor(pw * 0.64)
    cv:rect(1, 1, pw, ph, colors.gray)
    -- 顶部复古商店红白/橙白遮阳条
    for sx = 1, pw, 8 do
        cv:rect(sx, 1, 4, 2, colors.orange)
        cv:rect(sx + 4, 1, 4, 2, colors.white)
    end
    -- 左侧大货架展示框 (2行3列 6格商品展位，每格带不同商品像素图标!)
    cv:rect(2, 4, splitX - 3, ph - 5, colors.black)
    local icons = { colors.yellow, colors.cyan, colors.lime, colors.red, colors.orange, colors.lightBlue }
    local cw = math.floor((splitX - 9) / 3)
    local ch = math.floor((ph - 10) / 2)
    for i = 1, 6 do
        local c = (i - 1) % 3
        local r = math.floor((i - 1) / 3)
        local ix = 4 + c * (cw + 1)
        local iy = 6 + r * (ch + 1)
        cv:rect(ix, iy, cw, ch, colors.gray)
        cv:rect(ix, iy + ch - 2, cw, 2, colors.brown) -- 木货架托板
        cv:rect(ix + 2, iy + 2, 5, 4, icons[i])       -- 商品像素缩略图
        cv:rect(ix + 3, iy + 2, 2, 1, colors.white)   -- 高光
    end
    -- 右侧：收银柜台 + 店主 + 墙海报框
    cv:rect(splitX, 4, pw - splitX - 1, ph - 5, colors.black)
    local cY = math.floor(ph * 0.62)
    cv:rect(splitX + 6, cY - 9, 5, 4, colors.orange) -- 店主头
    cv:rect(splitX + 4, cY - 5, 9, 5, colors.cyan)   -- 围裙
    cv:rect(splitX + 16, cY - 5, 7, 5, colors.yellow) -- 收银机
    cv:rect(splitX + 2, cY, pw - splitX - 5, 3, colors.lightGray)
    cv:rect(splitX + 2, cY + 3, pw - splitX - 5, ph - cY - 4, colors.blue)
    -- 墙上海报小框
    cv:rect(pw - 18, 6, 14, 10, blink and colors.yellow or colors.cyan)
    cv:rect(pw - 17, 7, 12, 8, colors.black)
    cv:rect(pw - 15, 9, 8, 2, colors.orange)
end

function SKY.drawInteriorGarage(cv, pw, ph, curN, hullIdx, pCol, tCol, simT)
    local spark = (math.floor(simT * 9) % 5 == 0)
    local blink = (math.floor(simT * 2.5) % 2 == 0)
    -- 1. 波纹钢板机库墙面
    cv:rect(1, 1, pw, ph, colors.black)
    for gx = 1, pw, 6 do
        cv:rect(gx, 1, 4, ph - 10, colors.gray)
    end
    -- 顶部黄黑警示龙门吊梁 & 钢索挂钩
    for hx = 1, pw, 8 do
        cv:rect(hx, 2, 4, 3, colors.yellow)
        cv:rect(hx + 4, 2, 4, 3, colors.black)
    end
    local cx = math.floor(pw * 0.48)
    cv:line(cx - 10, 5, cx - 10, 14, colors.lightGray)
    cv:line(cx + 10, 5, cx + 10, 14, colors.lightGray)

    -- 2. 左侧红色工具柜 + 扳手洞洞板 + 电焊火花
    cv:rect(4, 12, 16, 14, colors.lightGray) -- 洞洞板
    for tx = 6, 17, 4 do cv:rect(tx, 15, 2, 8, colors.gray) end
    local flY = math.floor(ph * 0.72)
    cv:rect(4, flY - 12, 16, 12, colors.red) -- 红工具箱
    cv:rect(5, flY - 10, 14, 2, colors.yellow)
    cv:rect(5, flY - 6,  14, 2, colors.yellow)
    if spark then
        cv:rect(cx - 16, flY - 8, 2, 2, colors.white)
        cv:rect(cx - 18, flY - 6, 2, 1, colors.cyan)
        cv:rect(cx - 14, flY - 5, 2, 1, colors.yellow)
    end

    -- 3. 右侧车间墙面：蓝图/豪船宣传海报
    local px, py = pw - 26, 9
    cv:rect(px, py, 21, 15, blink and colors.cyan or colors.lightBlue)
    cv:rect(px + 1, py + 1, 19, 13, colors.blue)
    cv:rect(px + 4, py + 6, 13, 3, colors.white)
    cv:rect(px + 6, py + 10, 9, 1, colors.yellow)

    -- 4. 机库混凝土地面 & 液压升降台 + 停在里面的主角座驾!
    cv:rect(1, flY, pw, ph - flY + 1, colors.lightGray)
    cv:rect(1, flY, pw, 2, colors.yellow)
    cv:rect(cx - 18, flY - 2, 36, 3, colors.orange) -- 升降台
    cv:rect(cx - 12, flY + 1, 4, 5, colors.gray)
    cv:rect(cx + 8,  flY + 1, 4, 5, colors.gray)
    SKY.drawShipSideView(cv, cx, flY - 8, hullIdx, pCol, tCol, 1.0, simT, true)
end

function SKY.drawInteriorScrapyard(cv, pw, ph, curN, simT)
    local blink = (math.floor(simT * 2.0) % 2 == 0)
    SKY.drawWindowSky(cv, 1, 1, pw, ph)
    local flY = math.floor(ph * 0.68)

    -- 1. 锈铁皮围墙 (Keep Driving 报废场经典外壳感!)
    for fx = 1, pw, 7 do
        cv:rect(fx, flY - 12, 6, 12, (fx % 14 == 0) and colors.brown or colors.gray)
    end
    -- 2. 报废废船壳 & 锈蚀机翼/螺旋桨山堆
    cv:rect(8,  flY - 18, 28, 18, colors.brown)
    cv:rect(14, flY - 22, 16, 6,  colors.orange) -- 断裂飞艇壳
    cv:rect(20, flY - 14, 14, 4,  colors.lightGray) -- 破机翼
    cv:rect(42, flY - 14, 24, 14, colors.gray)
    cv:rect(46, flY - 19, 14, 6,  colors.brown)
    cv:line(48, flY - 20, 56, flY - 25, colors.lightGray) -- 翘起的锈尾翼

    -- 3. 电磁废料吊车 (微微晃动)
    local crX = math.floor(pw * 0.56)
    local sw = math.floor(math.sin(simT * 1.6) * 3)
    cv:rect(crX + 12, flY - 28, 4, 28, colors.orange)
    cv:line(crX + 12, flY - 28, crX - 4, flY - 24, colors.yellow)
    cv:line(crX - 4, flY - 24, crX - 4 + sw, flY - 13, colors.lightGray)
    cv:rect(crX - 8 + sw, flY - 13, 9, 3, colors.red) -- 电磁吸盘

    -- 4. 钉在锈铁围墙上的旧铁皮广告牌
    local px, py = pw - 26, flY - 19
    cv:rect(px, py, 21, 13, blink and colors.orange or colors.yellow)
    cv:rect(px + 1, py + 1, 19, 11, colors.brown)
    cv:rect(px + 3, py + 4, 15, 2, colors.yellow)
    cv:rect(px + 4, py + 8, 12, 2, colors.lime)

    -- 5. 泥土碎石地面 & 闪烁警示灯
    cv:rect(1, flY, pw, ph - flY + 1, colors.brown)
    for rx = 6, pw - 8, 11 do
        cv:rect(rx, flY + 3 + (rx % 4), 4, 2, colors.gray)
    end
    cv:rect(pw - 6, flY - 22, 3, 3, blink and colors.orange or colors.red)
end

function SKY.drawInteriorArmory(cv, pw, ph, curN, simT)
    local pulse = (math.floor(simT * 4) % 2 == 0)
    -- 1. 混凝土军火掩体墙面
    cv:rect(1, 1, pw, ph, colors.black)
    cv:rect(1, 3, pw, ph - 12, colors.gray)
    local flY = math.floor(ph * 0.72)

    -- 2. 墙面武器挂架：重炮管 + 发光激光发射器!
    for _, wy in ipairs({ 10, 19 }) do
        cv:rect(6, wy, 48, 2, colors.black)
        cv:rect(10, wy - 3, 18, 3, colors.lightGray)
        cv:rect(28, wy - 2, 4,  2, pulse and colors.red or colors.orange) -- 激光枪口
        cv:rect(36, wy - 3, 14, 3, colors.blue)
        cv:rect(50, wy - 2, 4,  2, pulse and colors.cyan or colors.white)
    end

    -- 3. 堆叠的军绿/黄色弹药箱
    cv:rect(10, flY - 8, 14, 8, colors.green); cv:rect(12, flY - 6, 10, 2, colors.yellow)
    cv:rect(26, flY - 6, 12, 6, colors.green); cv:rect(28, flY - 4, 8,  2, colors.orange)
    cv:rect(16, flY - 13, 10, 5, colors.brown)

    -- 4. 墙上的军火/激光特惠海报
    local px, py = pw - 26, 9
    cv:rect(px, py, 21, 14, pulse and colors.red or colors.orange)
    cv:rect(px + 1, py + 1, 19, 12, colors.black)
    cv:rect(px + 3, py + 4, 15, 2, colors.red)
    cv:rect(px + 4, py + 8, 13, 2, colors.cyan)

    -- 5. 钢板地面
    cv:rect(1, flY, pw, ph - flY + 1, colors.lightGray)
    cv:rect(1, flY, pw, 2, colors.red)
end

function SKY.drawInteriorWild(cv, pw, ph, curN, hullIdx, pCol, tCol, simT)
    local flk = (math.floor(simT * 6) % 2 == 0)
    SKY.drawWindowSky(cv, 1, 1, pw, ph)
    local bId = SKY.getBiome(curN.x, curN.y)
    local gCol = (bId == "desert") and colors.brown or (bId == "snow") and colors.white or (bId == "canyon") and colors.orange or colors.green
    local flY = math.floor(ph * 0.68)
    cv:rect(1, flY, pw, ph - flY + 1, gCol)

    -- 帆布尖顶帐篷
    local tx = 10
    cv:tri(tx, flY, tx + 20, flY, tx + 10, flY - 13, colors.orange)
    cv:tri(tx + 3, flY, tx + 17, flY, tx + 10, flY - 10, colors.brown)
    cv:rect(tx + 8, flY - 5, 4,  5, colors.black)

    -- 哔剥作响的篝火 + 暖橙抖动光晕
    local fx = 42
    cv:ditherRect(fx - 10, flY - 6, 21, 7, gCol, colors.orange, 1)
    cv:ditherRect(fx - 5,  flY - 4, 11, 5, colors.orange, colors.yellow, 1)
    cv:rect(fx - 3, flY - 1, 7, 2, colors.brown)
    cv:rect(fx - 2, flY - 4, 5, 3, colors.orange)
    cv:rect(fx - 1, flY - (flk and 7 or 6), 3, 3, colors.yellow)
    cv:rect(fx + (flk and 1 or -1), flY - 10, 1, 1, colors.yellow)

    -- 停在草地/营地旁的主角座驾
    SKY.drawShipSideView(cv, math.floor(pw * 0.70), flY - 4, hullIdx, pCol, tCol, 0.95, simT, true)
end

-- 右侧双层 Bento 航电遥测 & Pixel Hi-Fi 电台浮岛渲染器
function SKY.renderCabinSideBento(rx, ry, rw, th, curHull, maxFuel, maxCargo, ss, isFlying, curMapNode)
    local isTight = (th <= 16)
    local r1H = isTight and 9 or math.max(10, math.floor((th - 1) * 0.50))
    local r2Y = ry + r1H + 1
    local r2H = math.max(5, th - r1H - 1)
    local bId, bNm = SKY.getBiome(curMapNode.x, curMapNode.y)

    -- [浮岛 B: 右上 · 巨型数字航电 + 人工地平仪 + 三联玻璃液柱管]
    drawCard(rx, ry, rw, r1H, colors.gray, colors.black,
        isFlying and "✦ 航电飞行遥测" or "✦ 资产与座驾状态",
        isFlying and colors.cyan or colors.yellow,
        utf8Trunc(bNm, 8), colors.lightBlue)

    if isFlying then
        local spdStr = tostring(S.airspeed or 48) .. "KT"
        drawBigNum(rx + 2, ry + 1, spdStr, colors.cyan, colors.yellow, colors.gray, rw - 11)
        if rw >= 24 then
            drawAttitudeMini(rx + rw - 10, ry + 1, S.helmRoll or 0, S.heading or 45, colors.gray)
        end
        local wm = S.worldMap
        local dstN = wm and wm.dstNode and SKY.MAP_NODES[wm.dstNode]
        drawText(rx + 2, ry + 4, "✈ → " .. (dstN and dstN.short or "巡航中") .. " " .. math.floor((wm and wm.prog or 0) * 100) .. "%", colors.lime, colors.gray, rw - 11)
    else
        drawBigNum(rx + 2, ry + 1, fmtMoney(S.cash), colors.yellow, colors.orange, colors.gray, rw - 4)
        drawText(rx + 2, ry + 4, "净值 " .. fmtMoney(getNetWorth()), colors.white, colors.gray, math.floor(rw * 0.55))
        drawText(rx + math.floor(rw * 0.55), ry + 4, "+" .. fmtMoney(getPassivePerSec()) .. "/s", colors.lime, colors.gray, rw - math.floor(rw * 0.55) - 2, "right")
    end

    -- 3 根 3x 垂直亚像素玻璃液柱管 (油 / 机 / 擎) + 右侧参数
    local tubeY = isTight and (ry + 5) or (ry + 6)
    local tubeH = isTight and 2 or clamp(r1H - 8, 2, 4)
    local fFrac = clamp((ss.fuel or 0) / math.max(1, maxFuel), 0, 1)
    local hFrac = clamp((ss.hullHP or 100) / 100, 0, 1)
    local eFrac = clamp((ss.engHP or 100) / 100, 0, 1)
    local fCol = (fFrac < 0.25) and colors.red or ((fFrac < 0.5) and colors.orange or colors.lime)
    drawFluidTube(rx + 2,  tubeY, 3, tubeH, fFrac, fCol, colors.black)
    drawFluidTube(rx + 6,  tubeY, 3, tubeH, hFrac, colors.cyan, colors.black)
    drawFluidTube(rx + 10, tubeY, 3, tubeH, eFrac, colors.yellow, colors.black)
    drawText(rx + 2,  tubeY + tubeH, "油", fCol, colors.gray, 3, "center")
    drawText(rx + 6,  tubeY + tubeH, "机", colors.cyan, colors.gray, 3, "center")
    drawText(rx + 10, tubeY + tubeH, "擎", colors.yellow, colors.gray, 3, "center")

    local infoX = rx + 14
    local infoW = rw - 16
    if infoW >= 8 then
        local cg = S.worldMap and S.worldMap.cargo
        drawText(infoX, tubeY,     string.format("油 %.0f/%d", ss.fuel or 0, maxFuel), fCol, colors.gray, infoW)
        drawText(infoX, tubeY + 1, string.format("舱 %d/%dt", (cg and cg.tons) or 0, maxCargo), colors.yellow, colors.gray, infoW)
        if tubeH >= 3 then
            drawText(infoX, tubeY + 2, string.format("高 %dm", curMapNode.alt or 220), colors.lightBlue, colors.gray, infoW)
        end
        if tubeH >= 4 then
            drawText(infoX, tubeY + 3, string.format("弹 %d · 客%d/%d", (S.ammo ~= nil) and S.ammo or 12, #(S.passengers or {}), curHull.seats or 1), colors.orange, colors.gray, infoW)
        end
    end

    -- [浮岛 C: 右中 · Pixel Hi-Fi 旋转黑胶频谱电台 + 副驾商情/舱室]
    drawCard(rx, r2Y, rw, r2H, colors.gray, colors.black)
    SKY.ensureTapes()
    local tp = SKY.TAPES[S.tapeIdx or 1] or SKY.TAPES[1]
    local isPlay = (S.tapePlaying == true) or (S.music and S.music.enabled == true)
    local rOff = (r2H <= 6) and 0 or 1
    drawVinylDisc(rx + 2, r2Y + rOff, (S.simTime or 0) * (isPlay and 3.6 or 0.4), isPlay, isPlay and colors.lime or colors.purple, colors.gray)
    addHit("tape_tog", rx + 2, r2Y + rOff, 7, 5)

    local mrX = rx + 10
    local mrW = math.max(6, rw - 12)
    drawText(mrX, r2Y + rOff,     isPlay and "♪ HI-FI ON AIR" or "♪ PIXEL RADIO", isPlay and colors.lime or colors.lightBlue, colors.gray, mrW)
    drawText(mrX, r2Y + rOff + 1, (tp.name or "公路夕阳") .. " >|", isPlay and colors.yellow or colors.white, colors.gray, mrW)
    addHit("tape_next", mrX, r2Y + rOff, mrW, 2)

    -- 实时 20Hz 玫瑰粉峰值亚像素音频频谱仪
    local specH = (r2H >= 11) and 3 or 2
    local nBars = clamp(math.floor((mrW + 1) / 2), 4, 10)
    drawSpectrum(mrX, r2Y + rOff + 2, nBars, 1, 1, specH, S.simTime or 0, isPlay, colors.cyan, colors.lime, colors.pink, colors.gray)

    local ctrlY = r2Y + rOff + 2 + specH
    if ctrlY <= r2Y + r2H - 1 then
        if r2H <= 6 then
            drawKeycap("tape_tog",  mrX,     ctrlY, 6, isPlay and "||停" or "▶播", colors.black, isPlay and colors.orange or colors.lime)
            drawKeycap("fw_go",     mrX + 7, ctrlY, math.max(6, mrW - 7), "★烟花", colors.yellow, colors.lightGray)
        else
            drawKeycap("tape_tog",  rx + 2,  ctrlY, 7, isPlay and "||停" or "▶播", colors.black, isPlay and colors.orange or colors.lime)
            drawKeycap("tape_next", rx + 10, ctrlY, 7, ">|换", colors.white, colors.lightGray)
            drawKeycap("fw_go",     rx + 18, ctrlY, math.max(6, rw - 20), "★烟花", colors.yellow, colors.lightGray)
        end
    end

    -- 底部商情提示 & 船上生活舱室快捷门 (仅在浮岛高度充裕时渲染, 绝不贴近底栏)
    local tipY = ctrlY + 2
    if tipY <= r2Y + r2H - 2 then
        local rg = SKY.REGION_GOODS and SKY.REGION_GOODS[bId]
        local tipTxt = rg and ("✦ 商机:" .. rg.good .. "→" .. rg.demandName .. string.format(" %.1fx", rg.mul)) or ("✦ " .. (curHull.desc or "自由巡航"))
        drawText(rx + 2, tipY, tipTxt, colors.cyan, colors.gray, rw - 4)
    end
    local rmY = r2Y + r2H - 1
    if rmY >= ctrlY + 2 then
        local btns = {}
        if curHull.hasBedroom then btns[#btns + 1] = { id = "cb_home",   lbl = "卧室", col = colors.orange } end
        if curHull.hasTavern  then btns[#btns + 1] = { id = "cb_tavern", lbl = "酒馆", col = colors.yellow } end
        if curHull.hasGarden  then btns[#btns + 1] = { id = "cb_garden", lbl = "温室", col = colors.lime   } end
        if #btns > 0 then
            local bw = math.floor((rw - 4 - (#btns - 1)) / #btns)
            local bx = rx + 2
            for _, b in ipairs(btns) do
                drawKeycap(b.id, bx, rmY, bw, b.lbl, b.col, colors.lightGray)
                bx = bx + bw + 1
            end
        else
            drawKeycap("cb_showcase", rx + 2, rmY, rw - 4, "◈ 360° 全景鉴赏与换涂装", colors.purple, colors.lightGray)
        end
    end
end

function SKY.renderPageCabin(y, h)
    local isWide = (W >= 68 and h >= 20)
    local cmdH = isWide and 6 or 5
    local topH = isWide and math.max(12, h - cmdH - 1) or math.max(8, h - cmdH)
    local cmdY = isWide and (y + topH + 1) or (y + topH)
    local mainW = isWide and math.floor((W - 3) * 0.62) or W
    local vpX = isWide and 3 or 1
    local vpY = y + 1
    local vpW = isWide and (mainW - 2) or W
    local vpH = math.max(6, topH - 2)
    local stageH = vpH

    if not SKY.cabinCanvas or SKY.cabinCanvas.cw ~= vpW or SKY.cabinCanvas.ch ~= vpH then
        SKY.cabinCanvas = SubCanvas.new(vpW, vpH, colors.black)
    end
    local cv = SKY.cabinCanvas; local pw, ph = cv.pw, cv.ph
    local room = S.cabinTab or "cockpit"
    if room == "cat" then room = "home" elseif room == "gard" then room = "garden" elseif room == "tav" then room = "tavern" elseif room == "wth" then room = "cockpit" end
    local tmpH = SKY.HULLS[S.flagship.hullIdx or 1] or SKY.HULLS[1]
    if (room == "home" and not tmpH.hasBedroom) or (room == "tavern" and not tmpH.hasTavern) or (room == "garden" and not tmpH.hasGarden) then
        room = "cockpit"; S.cabinTab = "cockpit"
    end
    local curMapNode = SKY.MAP_NODES[(S.worldMap and S.worldMap.curNode) or 1] or SKY.MAP_NODES[1]
    if (room == "casino" or room == "wheel") and curMapNode.role ~= "casino" then
        room = "map"; S.cabinTab = "map"
    end
    if room == "dock" and curMapNode.role ~= "shipyard_port" then
        room = "map"; S.cabinTab = "map"
    end
    local wallCol = S.cabinLights and colors.gray or colors.black
    local trimCol = S.cabinLights and colors.lightGray or colors.gray
    local curHullIdx = S.flagship.hullIdx or 1
    local curHull, maxFuel, maxCargo, spdMul, burnMul = SKY.getShipStats(curHullIdx)
    local ss = S.shipSys or { fuel = 60, hullHP = 100, upg = {}, jobs = { 1, 2, 3 } }
    local pCol = (SKY.PAINTS[S.flagship.paintIdx] or SKY.PAINTS[1]).col
    local tCol = (SKY.TRAILS[S.flagship.trailIdx] or SKY.TRAILS[1]).col
    local viewMode = S.viewMode or "fpv"

    if isWide then
        drawCard(2, y, mainW, topH, colors.gray, colors.black)
    end
    cv:clear(wallCol)

    local isFlying = (S.worldMap and S.worldMap.dstNode ~= nil)
    if room == "build" and isFlying then room = "cockpit"; S.cabinTab = "cockpit" end
    local pStage = S.portStage or "apron"
    if room == "build" then
        SKY.drawDockedPortScene(cv, pw, ph, curMapNode, curHullIdx, pCol, tCol, S.simTime)
    elseif room == "cockpit" then
        if not isFlying then
            local ov = S.portOverlay
            if pStage == "apron" then
                SKY.drawDockedPortScene(cv, pw, ph, curMapNode, curHullIdx, pCol, tCol, S.simTime)
            elseif ov == "tavern" then
                SKY.drawInteriorTavern(cv, pw, ph, curMapNode, S.simTime)
            elseif ov == "shop" then
                SKY.drawInteriorShop(cv, pw, ph, curMapNode, S.simTime)
            elseif ov == "garage" then
                SKY.drawInteriorGarage(cv, pw, ph, curMapNode, curHullIdx, pCol, tCol, S.simTime)
            elseif ov == "scrap" then
                SKY.drawInteriorScrapyard(cv, pw, ph, curMapNode, S.simTime)
            elseif ov == "armory" then
                SKY.drawInteriorArmory(cv, pw, ph, curMapNode, S.simTime)
            elseif ov == "wild" then
                SKY.drawInteriorWild(cv, pw, ph, curMapNode, curHullIdx, pCol, tCol, S.simTime)
            elseif ov == "farm" then
                SKY.drawInteriorFarm(cv, pw, ph, curMapNode, S.simTime)
            elseif ov == "fuel" then
                SKY.drawInteriorFuel(cv, pw, ph, curMapNode, S.simTime)
            else
                SKY.drawPortStreetScene(cv, pw, ph, curMapNode, S.simTime)
            end
        elseif viewMode == "tpv" then
            SKY.drawWindowSky(cv, 1, 1, pw, ph)
            for cx = 1, pw, 16 do
                local cy = ph - 4 + math.floor(math.sin(cx * 0.2 + S.simTime * 1.4) * 1.2)
                cv:rect((cx - math.floor(S.simTime * 10)) % pw, cy, 14, 4, colors.white)
            end
            SKY.drawShipSideView(cv, math.floor(pw / 2) + 4, math.floor(ph * 0.56), curHullIdx, pCol, tCol, 1.15, S.simTime, false)
        else
            SKY.drawFpvSteampunkDeck(cv, pw, ph, pCol, tCol, S.simTime)
        end

    elseif room == "map" then
        local wm = S.worldMap
        if wm.camX == nil or wm.dstNode then SKY.centerMapOn(wm.curNode) end
        local camX, camY = wm.camX or 0, wm.camY or 0
        local viewW, viewH = SKY.getMapViewSize(); local curZ = (wm.zoom or 1)
        local function toScr(wx, wy)
            return math.floor((wx - camX) * pw / viewW), math.floor((wy - camY) * ph / viewH)
        end
        -- 【Keep Driving 风 5 大生态地貌分区渲染】：草地 / 海边 / 沙漠 / 废土 / 雪原极光!
        local stepX, stepY = 2, 2
        for gy = 1, ph, stepY do
            local wy = camY + (gy * viewH / ph)
            for gx = 1, pw, stepX do
                local wx = camX + (gx * viewW / pw)
                local bId, _, _, bDot = SKY.getBiome(wx, wy)
                local cellCol = (bId == "coast") and colors.blue
                    or (bId == "snow") and colors.white
                    or (bId == "taiga") and colors.lightBlue
                    or (bId == "rainforest") and colors.green
                    or (bId == "swamp") and colors.cyan
                    or (bId == "grass") and colors.green
                    or (bId == "canyon") and colors.orange
                    or (bId == "desert") and colors.brown
                    or (bId == "waste") and colors.gray
                    or colors.red -- volcano
                -- 热带雨林与草原做微妙纹理区分，海岸线画浅蓝浪边
                if bId == "rainforest" and ((gx + gy) % 6 == 0) then cellCol = colors.lime
                elseif bId == "desert" and ((gx + gy * 2) % 8 == 0) then cellCol = colors.yellow
                elseif bId == "snow" and ((gx + gy) % 8 == 0) then cellCol = colors.lightBlue end
                cv:rect(gx, gy, stepX, stepY, cellCol)
                if ((gx + gy) % 13 == 0) then cv:set(gx + 1, gy + 1, bDot) end
            end
        end
        for _, n in ipairs(SKY.MAP_NODES) do
            local x1, y1 = toScr(n.x, n.y)
            for _, nid in ipairs(n.adj) do
                if nid > n.id then
                    local nb = SKY.MAP_NODES[nid]
                    local x2, y2 = toScr(nb.x, nb.y)
                    if (x1 >= -20 and x1 <= pw + 20 and y1 >= -20 and y1 <= ph + 20)
                    or (x2 >= -20 and x2 <= pw + 20 and y2 >= -20 and y2 <= ph + 20) then
                        local activeRoute = (wm.dstNode and ((wm.curNode == n.id and wm.dstNode == nid) or (wm.curNode == nid and wm.dstNode == n.id)))
                        cv:line(x1, y1, x2, y2, activeRoute and colors.yellow or colors.lightGray)
                    end
                end
            end
        end
        for _, n in ipairs(SKY.MAP_NODES) do
            local nx, ny = toScr(n.x, n.y)
            local isHoriz = (n.id == (SKY.HORIZON_NODE or 80))
            if isHoriz and nx >= 4 and nx <= pw - 4 and ny >= 4 and ny <= ph - 4 then
                local pulse = ((math.floor((S.simTime or 0) * 3) % 2) == 0)
                cv:rect(nx - 3, ny - 3, 7, 7, pulse and colors.lime or colors.yellow)
                cv:rect(nx - 2, ny - 2, 5, 5, colors.black)
            end
            if nx >= 4 and nx <= pw - 4 and ny >= 4 and ny <= ph - 4 and (curZ == 1 or isHoriz or n.id == wm.curNode or n.id == wm.selNode or (curZ == 2 and (n.id % 2 == 1))) then
                local isCur = (n.id == wm.curNode)
                local isSel = (n.id == wm.selNode)
                local bCnt = SKY.getPortBuildCount(n.id)
                if curZ >= 3 then
                    cv:rect(nx - 1, ny - 1, 3, 3, isCur and colors.lime or (isSel and colors.yellow or n.col))
                elseif curZ == 2 then
                    cv:rect(nx - 2, ny - 1, 5, 3, isCur and colors.lime or (isSel and colors.yellow or colors.black))
                    cv:rect(nx - 1, ny - 1, 3, 2, n.col)
                else
                    cv:rect(nx - 3, ny - 2, 7, 5, isCur and colors.lime or (isSel and colors.yellow or colors.gray))
                    cv:rect(nx - 2, ny - 1, 5, 3, n.col)
                end
                if bCnt > 0 then
                    cv:rect(nx - 1, ny - 4, 3, 2, colors.yellow)
                    cv:set(nx, ny - 5, colors.orange)
                end
                addHit("map_sel", vpX + math.max(0, math.floor((nx - 5) / 2)), vpY + math.max(0, math.floor((ny - 2) / 3)), 6, 3, n.id)
            end
        end
        local curN = SKY.MAP_NODES[wm.curNode] or SKY.MAP_NODES[1]
        local px, py2 = toScr(curN.x, curN.y)
        if wm.dstNode then
            local dstN = SKY.MAP_NODES[wm.dstNode] or curN
            local x1, y1 = toScr(curN.x, curN.y)
            local x2, y2 = toScr(dstN.x, dstN.y)
            px = math.floor(x1 + (x2 - x1) * wm.prog)
            py2 = math.floor(y1 + (y2 - y1) * wm.prog)
            if px >= 2 and px <= pw - 2 and py2 >= 2 and py2 <= ph - 2 then
                cv:rect(px - 2, py2 - 1, 5, 3, colors.orange); cv:set(px, py2, colors.white)
            end
        else
            if px >= 5 and px <= pw - 5 and py2 >= 5 and py2 <= ph - 5 then
                local pulse = (math.floor(S.simTime * 5) % 2 == 0)
                local ringCol = pulse and colors.white or colors.yellow
                cv:circle(px, py2, pulse and 5.5 or 4.5, ringCol)
                cv:fillCircle(px, py2, 2.8, colors.orange)
                cv:fillCircle(px, py2, 1.2, colors.white)
            end
        end

    elseif room == "showcase" then
        -- 【极限竞速：地平线 360° 真 3D 旋转载具展台】
        SKY.draw3DShipTurnTable(cv, pw, ph, curHullIdx, pCol, tCol, S.ttYaw or 0.45, S.ttPitch or 0.24, S.simTime)

    elseif room == "casino" or room == "wheel" then
        local cas = SKY.ensureCasino()
        if room == "wheel" then cas.mode = "wheel"; room = "casino"; S.cabinTab = "casino" end
        local cm = cas.mode or "slot"
        cv:rect(1, 1, pw, ph, colors.black)
        local blink = (math.floor(S.simTime * 6) % 2 == 0)
        cv:rect(2, 2, pw - 2, 1, blink and colors.yellow or colors.red)
        cv:rect(2, ph - 1, pw - 2, 1, blink and colors.red or colors.yellow)
        if cm == "slot" then
            local sx = math.floor(pw / 2) - 24; local sy = 4
            cv:rect(sx, sy, 48, ph - 6, colors.red); cv:rect(sx + 2, sy + 2, 44, ph - 10, colors.gray)
            cv:rect(sx + 4, sy + 5, 40, 10, colors.black)
            for r = 1, 3 do cv:rect(sx + 6 + (r - 1) * 13, sy + 6, 10, 8, colors.white) end
            cv:rect(sx + 48, sy + 8, 4, 2, colors.yellow); cv:rect(sx + 50, sy + 4, 3, 6, colors.orange)
        elseif cm == "wheel" then
            local cx, cy = math.floor(pw / 2), math.floor(ph / 2)
            local w = S.wheel
            local activeIdx = (math.floor(w.angle or 0) % #SKY.WHEEL_PRIZES) + 1
            local R = math.min(13, math.floor(ph * 0.40))
            cv:circle(cx, cy, R + 3, colors.yellow)
            for i, pz in ipairs(SKY.WHEEL_PRIZES) do
                local a = (i - 1) * (math.pi * 2 / #SKY.WHEEL_PRIZES) - math.pi / 2
                local gx = cx + math.floor(math.cos(a) * R * 1.55)
                local gy = cy + math.floor(math.sin(a) * R * 0.82)
                local isHi = (i == activeIdx)
                cv:fillCircle(gx, gy, isHi and 3.8 or 3.0, isHi and colors.white or pz.col)
                if isHi then cv:fillCircle(gx, gy, 2.4, pz.col) end
            end
            cv:fillCircle(cx, cy, 4.2, colors.yellow)
            cv:fillCircle(cx, cy, 2.4, colors.orange)
        elseif cm == "bj" then
            cv:rect(8, 4, pw - 14, ph - 6, colors.green)
            cv:rect(10, 5, pw - 18, ph - 8, colors.gray)
            cv:rect(12, 6, pw - 22, ph - 10, colors.green)
        elseif cm == "dice" then
            cv:rect(10, 4, pw - 18, ph - 6, colors.gray)
            local mid = math.floor(pw / 2)
            for i = 1, 3 do
                local dx = mid - 26 + (i - 1) * 20
                cv:rect(dx, math.floor(ph / 2) - 5, 14, 10, colors.white)
                cv:rect(dx + 1, math.floor(ph / 2) - 4, 12, 8, colors.lightBlue)
            end
        elseif cm == "crash" then
            local cr = cas.crash
            cv:rect(6, 4, pw - 10, ph - 6, colors.gray)
            cv:rect(8, 5, pw - 14, ph - 8, colors.black)
            local pts = cr.pts or {}
            local maxM = math.max(2.5, (cr.mult or 1.0) * 1.15)
            local lx, ly = nil, nil
            for i, mv in ipairs(pts) do
                local gx = 10 + math.floor((i - 1) * (pw - 22) / math.max(1, #pts))
                local gy = (ph - 5) - math.floor(((mv - 1.0) / math.max(0.5, maxM - 1.0)) * (ph - 12))
                gy = clamp(gy, 6, ph - 5)
                local col = cr.busted and colors.red or ((mv >= 3.0) and colors.yellow or colors.lime)
                if lx then cv:line(lx, ly, gx, gy, col) end
                lx, ly = gx, gy
            end
            if lx and ly then
                cv:rect(lx - 2, ly - 1, 5, 3, cr.busted and colors.red or colors.orange)
            end
        end

    elseif room == "assets" then
        -- 【空港与重资产全景图】：实时生长你买下的跑道、私人空港、炼油厂、造船厂、物流塔与金融总部!
        SKY.drawWindowSky(cv, 1, 1, pw, ph)
        local gY = ph - 6
        cv:rect(1, gY, pw, 6, colors.gray); cv:rect(1, gY, pw, 1, colors.green)
        local as = S.assets or {}
        if as.airstrip then
            cv:rect(4, gY + 1, 28, 3, colors.lightGray)
            for rx = 6, 28, 5 do cv:rect(rx, gY + 2, 3, 1, colors.white) end
        end
        if as.skyport then
            cv:rect(18, gY - 8, 16, 8, colors.blue); cv:rect(20, gY - 6, 12, 2, colors.cyan); cv:rect(24, gY - 12, 4, 4, colors.lightGray)
        end
        if as.refinery then
            cv:rect(40, gY - 9, 10, 9, colors.lightGray); cv:rect(42, gY - 13, 2, 4, colors.brown); cv:rect(46, gY - 12, 2, 3, colors.brown)
            cv:set(42, gY - 14, colors.orange)
        end
        if as.shipyard then
            cv:rect(56, gY - 11, 24, 11, colors.blue); cv:rect(56, gY - 11, 24, 2, colors.magenta)
            cv:rect(60, gY - 8, 16, 6, colors.black); cv:rect(63, gY - 6, 10, 3, colors.yellow) -- 船坞内建造中的飞艇
        end
        if as.logistics then
            cv:rect(86, gY - 15, 10, 15, colors.lightGray); cv:rect(84, gY - 13, 14, 2, colors.orange)
        end
        if as.hq_tower then
            cv:rect(102, gY - 20, 14, 20, colors.blue); cv:rect(104, gY - 18, 10, 16, colors.cyan); cv:rect(107, gY - 23, 4, 3, colors.yellow)
        end
        SKY.drawShipSideView(cv, math.floor(pw * 0.35), math.floor(ph * 0.34), curHullIdx, pCol, tCol, 0.75, S.simTime)

    elseif room == "dock" or room == "cargo" then
        -- 【造船厂 4S 展厅】：3D 360° 全方位旋转展示当前选购的飞机或飞艇!
        local showIdx = (room == "dock") and clamp(S.dockSel or 2, 1, #SKY.HULLS) or curHullIdx
        SKY.draw3DShipTurnTable(cv, pw, ph, showIdx, pCol, tCol, S.ttYaw or 0.45, S.ttPitch or 0.24, S.simTime)

    elseif room == "bag" then
        local splitPx = math.floor(pw * 0.50)
        cv:rect(1, 1, pw, ph, colors.gray)
        cv:rect(2, 2, splitPx - 3, ph - 3, colors.black)
        cv:rect(splitPx, 2, pw - splitPx - 1, ph - 3, colors.black)
        cv:rect(2, ph - 4, splitPx - 3, 1, colors.blue)
        SKY.drawShipSideView(cv, math.floor(splitPx * 0.50), math.floor(ph * 0.62), curHullIdx, pCol, tCol, 1.0, S.simTime, true)

    elseif room == "home" then
        local flY = ph - 7
        cv:rect(1, 1, pw, flY, wallCol); cv:rect(1, flY, pw, 7, colors.brown); cv:rect(1, flY, pw, 1, colors.lightGray)
        local w1x1, w1x2 = 10, math.floor(pw * 0.44); local w2x1, w2x2 = math.floor(pw * 0.56), pw - 10
        SKY.drawWindowSky(cv, w1x1, 4, w1x2, flY - 5); SKY.drawWindowSky(cv, w2x1, 4, w2x2, flY - 5)
        cv:rect(w1x1 - 1, 3, w1x2 - w1x1 + 3, 1, trimCol); cv:rect(w1x1 - 1, flY - 4, w1x2 - w1x1 + 3, 1, trimCol)
        cv:rect(w2x1 - 1, 3, w2x2 - w2x1 + 3, 1, trimCol); cv:rect(w2x1 - 1, flY - 4, w2x2 - w2x1 + 3, 1, trimCol)
        local bx = math.floor(pw * 0.46)
        cv:rect(bx, 5, math.max(8, w2x1 - bx - 2), flY - 5, colors.lightGray)
        local mCols = { colors.yellow, colors.cyan, colors.lime, colors.orange, colors.pink, colors.purple }
        local ci = 1
        for _, it in ipairs(COLLECTIBLES) do
            if S.museum[it.id] and ci <= 6 then
                cv:rect(bx + 2 + ((ci - 1) % 2) * 4, 7 + math.floor((ci - 1) / 2) * 3, 2, 2, mCols[ci]); ci = ci + 1
            end
        end
        if S.cabinLights then cv:rect(4, flY - 11, 4, 2, colors.yellow); cv:set(5, flY - 9, colors.orange) end
        cv:rect(5, flY - 9, 1, 9, colors.lightGray); cv:rect(14, flY - 5, 10, 5, colors.lightGray); cv:rect(16, flY - 7, 3, 2, colors.white)
        cv:rect(26, flY - 6, 8, 6, colors.gray); cv:rect(28, flY - 5, 4, 2, S.music.enabled and colors.cyan or colors.brown)
        cv:rect(math.floor(pw * 0.54), flY + 2, math.floor(pw * 0.34), 3, colors.red)
        local cat = S.cat; local cx = clamp(math.floor(cat.x * (pw / 100)), 18, pw - 16); local cy = flY - 1
        if cat.sleepLeft > 0 then cv:rect(cx - 2, cy, 5, 2, colors.orange); cv:set(cx + 2, cy - 1, colors.yellow)
        else cv:rect(cx - 2, cy - 1, 5, 2, colors.orange); cv:set(cx - 2, cy - 2, colors.orange); cv:set(cx + 2, cy - 2, colors.orange); cv:set(cx + cat.dir * 2, cy - 1, colors.white) end
        addHit("cat_pet", vpX + math.max(0, math.floor((cx - 4) / 2)), vpY + math.max(0, math.floor((cy - 2) / 3)), 6, 3)

    elseif room == "tavern" then
        -- 【RPG 冒险者酒馆】：石砌壁炉跃动火焰 + 羊皮纸悬赏公告板 + 橡木酒桶 + 吧台酒保 + 兜帽神秘委托人
        local barY = ph - 7
        cv:rect(1, 1, pw, ph, colors.gray)
        cv:rect(1, 1, pw, 2, colors.blue) -- 顶部橡木横梁
        for bx = 18, pw - 18, 28 do cv:rect(bx, 1, 2, barY, colors.blue) end
        -- 中央拱形观景窗 (透出窗外天空!)
        local wx1, wx2 = math.floor(pw * 0.30), math.floor(pw * 0.68)
        SKY.drawWindowSky(cv, wx1, 4, wx2, barY - 5)
        cv:rect(wx1 - 1, 3, wx2 - wx1 + 3, 1, colors.magenta); cv:rect(wx1 - 1, barY - 4, wx2 - wx1 + 3, 1, colors.magenta)
        -- 左侧：石砌壁炉 + 噼啪跃动的火苗
        local fpX = 4
        cv:rect(fpX, barY - 11, 16, 11, colors.lightGray)
        cv:rect(fpX - 1, barY - 11, 18, 2, colors.brown) -- 壁炉台面
        cv:rect(fpX + 3, barY - 7, 10, 7, colors.black)
        local ff = (math.floor(S.simTime * 8) % 2 == 0)
        cv:rect(fpX + 5, barY - 4, 6, 4, colors.orange)
        cv:rect(fpX + 6 + (ff and 0 or 1), barY - 6, 3, 4, colors.yellow)
        cv:set(fpX + 7, barY - 2, colors.white)
        -- 右侧后墙：RPG 木框悬赏公告板 (钉着3张羊皮纸委托!)
        local qbX = math.floor(pw * 0.74)
        cv:rect(qbX, 4, 22, 10, colors.magenta); cv:rect(qbX + 1, 5, 20, 8, colors.blue)
        cv:rect(qbX + 3,  6, 4, 5, colors.yellow); cv:set(qbX + 5,  6, colors.red)
        cv:rect(qbX + 9,  6, 4, 4, colors.white);  cv:set(qbX + 11, 6, colors.red)
        cv:rect(qbX + 15, 7, 4, 5, colors.yellow); cv:set(qbX + 17, 7, colors.red)
        -- 摇曳吊灯
        local sway = math.floor(math.sin(S.simTime * 1.6) * 1.2)
        for _, lx in ipairs({ math.floor(pw * 0.36), math.floor(pw * 0.62) }) do
            cv:line(lx, 2, lx + sway, 5, colors.brown); cv:rect(lx + sway - 1, 5, 3, 2, colors.yellow)
        end
        -- 厚重实木吧台 + 橡木麦酒桶 + 酒保 + 兜帽RPG委托人
        cv:rect(22, barY, pw - 26, 2, colors.magenta)
        cv:rect(24, barY + 2, pw - 30, 5, colors.blue)
        cv:rect(24, barY - 3, 5, 3, colors.brown); cv:rect(24, barY - 2, 5, 1, colors.lightGray) -- 橡木酒桶
        local bartX = math.floor(pw * 0.42)
        cv:rect(bartX, barY - 5, 4, 5, colors.white); cv:rect(bartX + 1, barY - 7, 2, 2, colors.orange) -- 酒保
        local gX = math.floor(pw * 0.66)
        cv:rect(gX, barY - 5, 5, 5, colors.purple); cv:rect(gX + 1, barY - 7, 3, 2, colors.yellow) -- 兜帽RPG委托人
        cv:set(gX + 2, barY - 9, (math.floor(S.simTime * 4) % 2 == 0) and colors.yellow or colors.orange) -- RPG 头顶金色感叹号!

    else
        local flY = ph - 6
        SKY.drawWindowSky(cv, 3, 2, pw - 2, flY - 1)
        cv:rect(1, 1, pw, 1, trimCol)
        for rx = math.floor(pw * 0.2), math.floor(pw * 0.8), math.floor(pw * 0.2) do cv:rect(rx, 2, 1, flY - 2, colors.lightGray) end
        cv:rect(1, flY, pw, 6, colors.gray); cv:rect(1, flY, pw, 1, pCol)
        local spanW = math.floor((pw - 24) / 4)
        for i = 1, 4 do
            local px = 12 + (i - 1) * spanW
            cv:rect(px, flY - 2, 10, 2, colors.brown)
            local g = S.garden[i]
            if g and g.plantIdx > 0 then
                local def = SKY.PLANTS[g.plantIdx]; local gh = math.max(2, math.floor(g.prog * 8))
                cv:rect(px + 4, flY - 2 - gh, 2, gh, colors.lime)
                if g.prog >= 0.7 then
                    cv:fillCircle(px + 5, flY - 3 - gh, 2.8, def.col)
                    cv:set(px + 5, flY - 3 - gh, colors.white)
                end
            end
        end
    end

    if S.cannonFX then
        for _, fx in ipairs(S.cannonFX) do
            cv:rect(math.floor(pw / 2 + fx.x) - 1, math.floor(ph * 0.58 + fx.y), 3, 2, fx.smoke and colors.white or colors.orange)
        end
    end
    if S.confetti then
        for _, cf in ipairs(S.confetti) do cv:rect(math.floor(cf.x), math.floor(cf.y), 2, 2, cf.col) end
    end
    cv:render(vpX, vpY)

    -- [浮岛 A 顶栏与底栏] 彻底消灭在蓝天画布上盖黑底文字疤痕的问题!
    local skyNames = { blue = "蔚蓝晴空", sunset = "落日余晖", black = "深邃黑夜", aurora = "翡翠极光" }
    local effSky = SKY.getEffectiveSky()
    local _, bNm0 = SKY.getBiome(curMapNode.x, curMapNode.y)
    local hdrBg = isWide and colors.gray or colors.black
    local hdrX = isWide and 4 or 2
    local hdrRight = isWide and (2 + mainW - 2) or (W - 1)
    drawText(hdrX, y, "✦ " .. curHull.short .. " · " .. (skyNames[effSky] or "晴空"), colors.yellow, hdrBg, math.max(8, hdrRight - hdrX - 24))
    if S.shootingStar then
        drawKeycap("wish_star", hdrRight - 27, y, 6, "★许愿", colors.black, colors.yellow)
    end
    drawKeycap("tog_view",  hdrRight - 20, y, 6, viewMode == "tpv" and "1人称" or "3人称", colors.cyan, colors.lightGray)
    drawKeycap("sky_cycle", hdrRight - 13, y, 6, "天色", colors.yellow, colors.lightGray)
    drawKeycap("fs_enter",  hdrRight - 6,  y, 6, "全屏", colors.black, colors.lime)

    -- 视口内场景叠加层 (全部精准对齐 vpX, vpY, vpW, vpH)
    local vpFootY = y + topH - 1
    if room == "build" then
        local bCnt, bLvs = SKY.getPortBuildCount(curMapNode.id)
        local bMax = SKY.getPortMaxSlots(curMapNode)
        local pPps = SKY.getPortNodePassive(curMapNode.id)
        drawText(hdrX, vpFootY, string.format("🏗 实地开发【%s·%s】地块 %d/%d座 (总L%d) · 本港 +%s/s",
            curMapNode.name, bNm0, bCnt, bMax, bLvs, fmtMoney(pPps)), colors.yellow, hdrBg, mainW - 4)
    elseif room == "cockpit" and not isFlying then
        local ov = S.portOverlay
        local bRowY = vpY + math.max(2, math.floor(vpH * 0.44))
        if pStage == "apron" then
            local dockVerb = (curHull.kind == "飞机") and "停机坪" or "停泊塔"
            drawText(hdrX, vpFootY, string.format("★ %s【%s·%s】海拔%dm (%s)",
                dockVerb, curMapNode.name, bNm0, curMapNode.alt or 220, curMapNode.envName or "停机坪"), colors.yellow, hdrBg, mainW - 4)
        elseif not ov then
            drawText(hdrX, vpFootY, string.format("★ 【%s · %s】点击建筑大门进入", curMapNode.name, curMapNode.roleName or ""), colors.yellow, hdrBg, mainW - 4)
            local facs = SKY.getPortFacilities(curMapNode.role)
            local facMeta = {
                tavern = { lbl = "进入酒馆", col = colors.orange },
                shop   = { lbl = "进入商店", col = colors.cyan   },
                garage = { lbl = "进改船厂", col = colors.yellow },
                casino = { lbl = "进入赌场", col = colors.pink   },
                armory = { lbl = "进军火坊", col = colors.red    },
                realty = { lbl = "进地产局", col = colors.yellow },
            }
            for idx, f in ipairs(facs) do
                local fm = facMeta[f]
                if fm then
                    local bx = vpX + math.floor(vpW * (idx / (#facs + 1))) - 5
                    drawKeycap("port_act", clamp(bx, vpX + 1, vpX + vpW - 11), bRowY, 10, fm.lbl, colors.black, fm.col, nil, f)
                end
            end
        else
            local titleMap = {
                tavern = "★ 酒馆内【" .. curMapNode.name .. "】· 暖灯吧台与酒保",
                shop   = "★ 补给商店【" .. curMapNode.name .. "】· 特产:" .. curMapNode.good,
                garage = "★ 改船厂车间【" .. curMapNode.name .. "】· 液压台与龙门吊",
                scrap  = "★ 报废场【" .. curMapNode.name .. "】· 锈铁废船壳与磁力吊车",
                armory = "★ 军火激光坊【" .. curMapNode.name .. "】· 激光挂架与弹药库",
                wild   = "★ 荒野空地【" .. curMapNode.name .. "】· 帐篷与篝火",
                farm   = "★ 农田【" .. curMapNode.name .. "】· 麦浪风车 (" .. curMapNode.good .. ")",
                fuel   = "★ 航空加油站【" .. curMapNode.name .. "】· 7折供油",
            }
            drawText(hdrX, vpFootY, titleMap[ov] or curMapNode.name, colors.yellow, hdrBg, mainW - 16)
            if ov == "tavern" or ov == "shop" or ov == "garage" or ov == "armory" or ov == "scrap" then
                drawKeycap("port_act", hdrRight - 9, vpFootY, 9, "看墙海报", colors.black, colors.yellow, nil, "poster")
            end
            if ov == "tavern" and not S.wallPosterOpen then
                local tr = SKY.getPortTraveler(curMapNode.id)
                local sx = vpX + math.floor(vpW * 0.50)
                local rwT = (vpX + vpW - 1) - sx
                drawText(vpX + 1, vpY + 1, string.format("搭客:%s", tr.name), colors.lime, colors.black, math.floor(vpW * 0.48))
                drawText(vpX + 1, vpY + 2, "[" .. tr.buff .. "]", colors.yellow, colors.black, math.floor(vpW * 0.48))
                drawKeycap("pick_pax",  sx, vpY + 2, rwT, string.format("★捎去%s+$%d", utf8Trunc(tr.dstName, 4), tr.fare), colors.black, colors.lime)
                drawKeycap("tav_ale",   sx, vpY + 4, rwT, "麦酒$35(+15%货)", colors.black, colors.yellow)
                drawKeycap("tav_rumor", sx, vpY + 6, rwT, "打听情报/看海报", colors.black, colors.cyan)
            elseif ov == "shop" and not S.wallPosterOpen then
                local sw = math.floor(vpW * 0.68)
                local cw = math.max(7, math.floor((sw - 2) / 3))
                local shelf = {
                    { id = "map_load", lbl = utf8Trunc(curMapNode.good, 6), sub = "买货装舱", col = colors.yellow, d = nil },
                    { id = "map_prom", lbl = "托运委托",   sub = "0垫资接单", col = colors.cyan,   d = nil },
                    { id = "ship_fuel",lbl = "航空燃油",   sub = "加满油箱",  col = colors.lime,   d = nil },
                    { id = "bag_buy",  lbl = "急救绷带",   sub = "点购 $26",  col = colors.red,    d = "bandage" },
                    { id = "bag_buy",  lbl = "冰镇啤酒",   sub = "点购 $28",  col = colors.orange, d = "beer" },
                    { id = "tape_buy", lbl = utf8Trunc((SKY.TAPES[(curMapNode.id % #SKY.TAPES) + 1] or SKY.TAPES[2]).name, 6), sub = "磁带$" .. (SKY.TAPES[(curMapNode.id % #SKY.TAPES) + 1] or SKY.TAPES[2]).price, col = colors.pink, d = (curMapNode.id % #SKY.TAPES) + 1 },
                }
                for i, it in ipairs(shelf) do
                    local c = (i - 1) % 3; local r = math.floor((i - 1) / 3)
                    local ix = vpX + 1 + c * cw; local iy = vpY + 2 + r * 4
                    drawSquircle(it.id, ix, iy, cw - 1, 2, it.lbl, it.sub, colors.lightGray, it.col, colors.white, colors.black, it.d)
                end
                local rxS = vpX + sw + 1
                local cg = S.worldMap and S.worldMap.cargo
                local rg0 = SKY.REGION_GOODS and SKY.REGION_GOODS[SKY.getBiome(curMapNode.x, curMapNode.y)]
                drawText(rxS, vpY + 2, "货舱:" .. ((cg and cg.tons > 0) and (cg.tons .. "t") or "空"), colors.yellow, colors.black, vpX + vpW - rxS)
                if rg0 then drawText(rxS, vpY + 4, "卖" .. rg0.demandName, colors.lime, colors.black, vpX + vpW - rxS) end
                if rg0 then drawText(rxS, vpY + 5, string.format("%.1fx高价!", rg0.mul), colors.yellow, colors.black, vpX + vpW - rxS) end
            elseif ov == "garage" and not S.wallPosterOpen then
                local gx = vpX + math.floor(vpW * 0.56)
                local gw = (vpX + vpW - 1) - gx
                drawSquircle("enter_dock", gx, vpY + 2, gw, 2, "★ 买飞机/飞艇", "19艘全系4S展厅", colors.yellow, colors.black, colors.black, colors.black)
                drawSquircle("cb_bag",     gx, vpY + 5, gw, 2, "⚙ 改引擎/武装", "升级改装配件", colors.cyan,   colors.black, colors.black, colors.black)
                drawSquircle("ship_rep",   gx, vpY + 8, gw, 2, "🔧 船体大修",   "恢复满状态",   colors.lime,   colors.black, colors.black, colors.black)
            end
        end

        if S.wallPosterOpen then
            local ads = SKY.PORT_ADS or {}
            local ad = ads[S.portAdIdx or 1] or ads[1]
            local py0 = vpY + vpH - 4
            drawCard(vpX + 1, py0, vpW - 2, 4, colors.gray, colors.black)
            drawText(vpX + 3, py0,     string.format("%s %s", ad.tag, ad.title), ad.col or colors.yellow, colors.gray, vpW - 6)
            drawText(vpX + 3, py0 + 1, ad.line1, colors.white, colors.gray, vpW - 6)
            drawText(vpX + 3, py0 + 2, ad.line2, colors.lightBlue, colors.gray, vpW - 6)
            drawKeycap("ad_next",  vpX + vpW - 28, py0 + 3, 8,  "下张海报",   colors.cyan,   colors.lightGray)
            drawKeycap("ad_jump",  vpX + vpW - 19, py0 + 3, 10, "顺路去看看", colors.black,  ad.col or colors.yellow)
            drawKeycap("port_act", vpX + vpW - 8,  py0 + 3, 6,  "收起",       colors.white,  colors.red, nil, "poster")
        end
    elseif room == "cockpit" and viewMode ~= "tpv" then
        local hdg = math.floor(S.heading or 45) % 360
        local dirs = { [0]="N", [45]="NE", [90]="E", [135]="SE", [180]="S", [225]="SW", [270]="W", [315]="NW" }
        local comp = {}
        for off = -45, 45, 15 do
            local d = (math.floor((hdg + off) / 15) * 15) % 360
            comp[#comp + 1] = dirs[d] or string.format("%03d", d)
        end
        local wm = S.worldMap
        local dstN = wm and wm.dstNode and SKY.MAP_NODES[wm.dstNode]
        local curAlt = math.floor((curMapNode.alt or 220) + ((dstN and (dstN.alt or 220) or (curMapNode.alt or 220)) - (curMapNode.alt or 220)) * (wm and wm.prog or 0))
        local climbTag = (wm and (wm.dAlt or 0) > 80) and "▲爬升" or ((wm and (wm.dAlt or 0) < -80) and "▼滑降" or "平飞")
        drawText(hdrX, vpFootY, "◀ " .. table.concat(comp, "·") .. " ▶  " .. curAlt .. "m " .. climbTag, colors.lime, hdrBg, mainW - 4, "center")
    elseif room == "map" then
        local wm = S.worldMap
        local camX, camY = wm.camX or 0, wm.camY or 0
        local viewW, viewH = SKY.getMapViewSize(); local curZ = (wm.zoom or 1)
        for _, n in ipairs(SKY.MAP_NODES) do
            local nx = math.floor((n.x - camX) * pw / viewW)
            local ny = math.floor((n.y - camY) * ph / viewH)
            if nx >= 4 and nx <= pw - 4 and ny >= 4 and ny <= ph - 4 then
                local isCur = (n.id == wm.curNode)
                local isSel = (n.id == wm.selNode)
                local showLbl = isCur or isSel or (n.tier == "city") or (curZ <= 2 and n.tier == "town") or (curZ == 1)
                if showLbl then
                    local tx = clamp(vpX + math.floor(nx / 2) - 1, vpX, vpX + vpW - 7)
                    local ty2 = clamp(vpY + math.floor(ny / 3) + 1, vpY + 1, vpY + vpH - 2)
                    local bCnt2 = SKY.getPortBuildCount(n.id)
                    local prefix = isCur and "★" or ((bCnt2 > 0) and "▲" or ((n.tier == "city") and "◆" or ((n.tier == "town") and "▪" or "·")))
                    local fg = isCur and colors.black or ((bCnt2 > 0) and colors.yellow or (isSel and colors.yellow or ((n.tier == "city") and colors.yellow or ((n.tier == "town") and colors.white or colors.lightBlue))))
                    local bg = isCur and colors.lime or colors.black
                    drawText(tx, ty2, prefix .. n.short, fg, bg)
                end
            end
        end
        local mzX = vpX + vpW - 31
        drawKeycap("map_zoom", mzX,      vpY, 4, "放+", colors.black,  colors.cyan,      nil, -1)
        drawKeycap("map_zoom", mzX + 5,  vpY, 4, "缩-", colors.black,  colors.orange,    nil,  1)
        drawKeycap("map_pan",  mzX + 10, vpY, 3, "◀",   colors.yellow, colors.gray,      nil, "L")
        drawKeycap("map_pan",  mzX + 14, vpY, 3, "▲",   colors.yellow, colors.gray,      nil, "U")
        drawKeycap("map_pan",  mzX + 18, vpY, 3, "▼",   colors.yellow, colors.gray,      nil, "D")
        drawKeycap("map_pan",  mzX + 22, vpY, 3, "▶",   colors.yellow, colors.gray,      nil, "R")
        drawKeycap("map_pan",  mzX + 26, vpY, 5, "回位", colors.black,  colors.lime,      nil, "C")
        local curN0 = SKY.MAP_NODES[wm.curNode] or SKY.MAP_NODES[1]; local _, bName = SKY.getBiome(curN0.x, curN0.y)
        drawText(hdrX, vpFootY, string.format("【%s】★%s(%dx) | ◆大城 ▪镇 ·荒野", bName, curN0.name, curZ), colors.yellow, hdrBg, mainW - 4)

    elseif room == "bag" then
        local halfW = math.floor(vpW * 0.50)
        drawText(vpX + 1, vpY + 1, "★ 实机挂载预览 · " .. (curHull.perkName or ""), colors.yellow, colors.black, halfW - 2)
        local rxB = vpX + halfW + 1
        local rwB = (vpX + vpW - 1) - rxB
        drawText(rxB, vpY + 1, string.format("✦ 4大外挂槽 · 弹:%d", (S.ammo ~= nil) and S.ammo or 12), colors.cyan, colors.black, rwB)
        for i, sl in ipairs({ "引擎", "货舱", "装甲", "武装" }) do
            local eqId = S.parts and S.parts[sl]
            local eqName = "原厂"
            if eqId then for _, p in ipairs(SKY.PARTS) do if p.id == eqId then eqName = p.name; break end end end
            drawText(rxB, vpY + 1 + i, string.format("[%s]%s", sl, eqName), eqId and colors.lime or colors.lightBlue, colors.black, rwB)
        end
        drawText(rxB, vpY + 6, "✦ 补给库存:", colors.yellow, colors.black, rwB)
        for i = 1, math.min(6, #SKY.ITEMS) do
            local it = SKY.ITEMS[i]
            local cnt = (S.bag and S.bag[it.id]) or 0
            local cOff = ((i - 1) % 2) * math.floor(rwB / 2)
            local rOff = math.floor((i - 1) / 2)
            drawText(rxB + cOff, vpY + 7 + rOff, string.format("%s×%d", utf8Trunc(it.name, 4), cnt), cnt > 0 and colors.lime or colors.lightGray, colors.black, math.floor(rwB / 2))
        end
        local cg = S.worldMap and S.worldMap.cargo
        drawText(hdrX, vpFootY, "货舱: " .. ((cg and cg.tons > 0) and (cg.name .. " " .. cg.tons .. "t") or ("空舱 (上限 " .. maxCargo .. "t)")), colors.orange, hdrBg, mainW - 4)

    elseif room == "showcase" then
        drawText(hdrX, vpFootY, string.format("360°展厅 · %s · ★%s: %s", curHull.short, curHull.perkName or "", curHull.perkDesc or ""), colors.yellow, hdrBg, mainW - 28)
        local rxS = hdrRight - 24
        drawKeycap("tt_rot", rxS,      vpFootY, 4, "◀转", colors.cyan,   colors.lightGray, nil, "L")
        drawKeycap("tt_rot", rxS + 5,  vpFootY, 6, S.ttPaused and "▶自转" or "⏸停", colors.lime, colors.lightGray, nil, "P")
        drawKeycap("tt_rot", rxS + 12, vpFootY, 4, "转▶", colors.cyan,   colors.lightGray, nil, "R")
        drawKeycap("tt_rot", rxS + 17, vpFootY, 7, "切俯仰", colors.yellow, colors.lightGray, nil, "T")

    elseif room == "casino" then
        local cas = SKY.ensureCasino()
        local cm = cas.mode or "slot"
        drawText(hdrX, vpFootY, string.format("★ 云海不夜城 · 奖池 %s · 欠贷 %s · 连胜×%d", fmtMoney(cas.jackpot or 1280), fmtMoney(cas.debt or 0), cas.streak or 0), colors.yellow, hdrBg, mainW - 4)
        local midX = vpX + math.floor(vpW / 2)
        if cm == "slot" then
            local sl = S.slot or { reels = { "7", "★", "♦" } }
            drawText(midX - 10, vpY + 4, "[  " .. (sl.reels[1] or "7") .. "  |  " .. (sl.reels[2] or "★") .. "  |  " .. (sl.reels[3] or "♦") .. "  ]", colors.black, colors.white)
            drawText(midX - 12, vpY + 2, "★ 超级三轴老虎机 ★", colors.yellow, colors.red)
        elseif cm == "wheel" then
            local w = S.wheel; local activeIdx = (math.floor(w.angle or 0) % #SKY.WHEEL_PRIZES) + 1
            local cx, cy = midX, vpY + math.floor(vpH / 2)
            for i, pz in ipairs(SKY.WHEEL_PRIZES) do
                local a = (i - 1) * (math.pi * 2 / #SKY.WHEEL_PRIZES) - math.pi / 2
                local tx = clamp(cx + math.floor(math.cos(a) * math.min(14, vpW * 0.30)) - 2, vpX + 1, vpX + vpW - 5)
                local ty2 = clamp(cy + math.floor(math.sin(a) * math.min(5, vpH * 0.34)), vpY + 1, vpY + vpH - 2)
                drawText(tx, ty2, pz.short, (i == activeIdx) and colors.black or colors.white, (i == activeIdx) and colors.yellow or pz.col)
            end
            drawText(cx - 2, cy, "★转盘", colors.black, colors.yellow)
        elseif cm == "bj" then
            local bj = cas.bj
            local dCards, pCards = {}, {}
            for i, c in ipairs(bj.dealer or {}) do dCards[#dCards + 1] = (bj.active and i == 2) and "[??]" or ("[" .. c.txt .. "]") end
            for _, c in ipairs(bj.player or {}) do pCards[#pCards + 1] = "[" .. c.txt .. "]" end
            drawText(vpX + 3, vpY + 3, "庄家: " .. (#dCards > 0 and table.concat(dCards, " ") or "待发牌") .. (not bj.active and #bj.dealer > 0 and ("(" .. SKY.bjScore(bj.dealer) .. ")") or ""), colors.white, colors.green, vpW - 6)
            drawText(vpX + 3, vpY + 6, "你的: " .. (#pCards > 0 and table.concat(pCards, " ") or "点下方发牌") .. (#bj.player > 0 and ("(" .. SKY.bjScore(bj.player) .. ")") or ""), colors.yellow, colors.green, vpW - 6)
            drawText(vpX + 3, vpY + 8, bj.msg or "", colors.white, colors.black, vpW - 6)
        elseif cm == "dice" then
            local dc = cas.dice
            drawText(midX - 11, vpY + 3, "★ 骰宝 · 大小2x 豹子18x ★", colors.yellow, colors.gray)
            drawText(midX - 10, vpY + math.floor(vpH / 2), string.format("[ %d ]  [ %d ]  [ %d ]", dc.d[1] or 1, dc.d[2] or 2, dc.d[3] or 3), colors.black, colors.white)
            drawText(vpX + 3, vpY + vpH - 2, dc.msg or "", colors.yellow, colors.black, vpW - 6)
        elseif cm == "crash" then
            local cr = cas.crash
            local bigTxt = cr.busted and string.format("💥 BOOM! %.2fx", cr.mult) or string.format("🚀 %.2fx", cr.mult or 1.0)
            drawText(midX - 6, vpY + 3, bigTxt, cr.busted and colors.red or colors.lime, colors.black)
            drawText(vpX + 3, vpY + vpH - 2, cr.msg or "", cr.busted and colors.red or colors.yellow, colors.black, vpW - 6)
        end
    else
        drawText(hdrX, vpFootY, string.format("✦ %s · %s · 海拔%dm", curHull.name, curMapNode.name, curMapNode.alt or 220), colors.lightBlue, hdrBg, mainW - 4)
    end

    if S.story and S.story.activeEnding and SKY.ENDINGS and SKY.ENDINGS[S.story.activeEnding] then
        local ed = SKY.ENDINGS[S.story.activeEnding]
        local ew = math.max(32, vpW - 4)
        local eh = math.min(vpH - 2, 8)
        local ex = vpX + math.floor((vpW - ew) / 2)
        local ey = vpY + math.max(1, math.floor((vpH - eh) / 2))
        drawCard(ex, ey, ew, eh, colors.black, colors.gray)
        drawText(ex + 2, ey + 1, "★ " .. ed.title .. " ★", ed.col or colors.yellow, colors.black, ew - 4, "center")
        drawText(ex + 2, ey + 3, ed.l1 or "", colors.white, colors.black, ew - 4, "center")
        drawText(ex + 2, ey + 4, ed.l2 or "", colors.lightBlue, colors.black, ew - 4, "center")
        local ec = (SKY.getUnlockedEndingCount and SKY.getUnlockedEndingCount()) or 1
        drawKeycap("end_close",   ex + 3,                     ey + eh - 2, math.floor((ew - 8) / 2), "▶ 继续云海漫游", colors.black, colors.lime)
        drawKeycap("end_gallery", ex + math.floor(ew / 2) + 1, ey + eh - 2, math.floor((ew - 8) / 2), string.format("◈ 结局图鉴 (%d/6)", ec), colors.yellow, colors.gray)
    elseif (S.celebrateLeft or 0) > 0 then
        local by = vpY + math.floor(vpH / 2) - 2
        drawCard(vpX + 2, by, vpW - 4, 4, colors.gray, colors.black)
        drawText(vpX + 4, by + 1, "★ 砰!! 恭喜提船: " .. (S.celebrateShip or "") .. " ★", colors.yellow, colors.gray, vpW - 8, "center")
        drawText(vpX + 4, by + 2, S.celebrateSub or "", colors.lime, colors.gray, vpW - 8, "center")
    end

    if room == "cockpit" and isFlying then
        addHit("helm_steer", vpX, vpY + 1, math.floor(vpW * 0.30), vpH - 2, "L")
        addHit("helm_steer", vpX + math.floor(vpW * 0.35), vpY + 1, math.floor(vpW * 0.30), vpH - 2, "C")
        addHit("helm_steer", vpX + math.floor(vpW * 0.70), vpY + 1, math.floor(vpW * 0.30), vpH - 2, "R")
    end

    -- 渲染右侧双层 Bento 遥测与电台浮岛 (仅大屏模式)
    if isWide then
        SKY.renderCabinSideBento(2 + mainW + 1, y, W - (2 + mainW + 1), topH, curHull, maxFuel, maxCargo, ss, isFlying, curMapNode)
    end

    -- [Keep Driving 式开局大信笺 · 铺在驾驶台上的泛黄航空信，可随时从背包重读]
    if S.story and S.story.letterOpen then
        local lw = clamp(W - 8, 44, 78)
        local lh = clamp(topH, 11, 13)
        local lx = math.max(3, math.floor((W - lw) / 2) + 1)
        local ly = y + math.max(0, math.floor((topH - lh) / 2))
        -- 暗色阴影底框 + 象牙信纸主体
        fillRect(lx - 1, ly, lw + 2, lh, colors.black)
        fillRect(lx, ly, lw, lh, colors.white)
        drawText(lx + 2, ly, "✉ 航空挂号信 · 莫奈云港邮政", colors.brown, colors.white, lw - 26)
        drawText(lx + lw - 24, ly, "[★ 邮戳: 80号极光终极港]", colors.red, colors.white, 23, "right")
        drawText(lx + 2, ly + 1, string.rep("-", lw - 4), colors.lightGray, colors.white, lw - 4)
        drawText(lx + 2, ly + 2, "致 雏鸟草坪的新船长：", colors.black, colors.white, lw - 4)
        drawText(lx + 2, ly + 4, "老伙计的旧艇已停在停机坪，货舱里还压着一封寄往邻港的急件。", colors.black, colors.white, lw - 4)
        drawText(lx + 2, ly + 5, "今年云海季最后一场【极光盛典】，将在最远端的 80号·极光终极港 点亮。", colors.black, colors.white, lw - 4)
        drawText(lx + 2, ly + 6, "去跑商、去打捞、去换更好的船，也别忘了捎上云雾里招手的陌生人——", colors.black, colors.white, lw - 4)
        drawText(lx + 2, ly + 7, "一路上的每一次抉择都会改变命运，终点等待你的结局由你自己写下。", colors.black, colors.white, lw - 4)
        local hDistL = (SKY.getHorizonDist and SKY.getHorizonDist()) or 396
        local seenN = 0
        if S.story.seen then for _ in pairs(S.story.seen) do seenN = seenN + 1 end end
        local edN = (SKY.getUnlockedEndingCount and SKY.getUnlockedEndingCount()) or 0
        if lh >= 12 then
            drawText(lx + 2, ly + 9,  "● 火漆封缄", colors.red, colors.white, 12)
            drawText(lx + 14, ly + 9, "—— 极光终极港 · 老守塔人 寄", colors.brown, colors.white, lw - 16, "right")
            drawText(lx + 2, ly + 10, string.format("航程注记: 距极光终极港 %dkm · 沿途旅人 %d/6 · 结局 %d/6", hDistL, seenN, edN), colors.gray, colors.white, lw - 4, "center")
        else
            drawText(lx + 2, ly + 8,  "● 极光终极港 · 老守塔人 寄", colors.brown, colors.white, lw - 4, "right")
        end
        local btnW = math.min(30, lw - 8)
        local btnX = lx + math.floor((lw - btnW) / 2)
        drawKeycap("letter_close", btnX, ly + lh - 1, btnW, "✉ 折好信件放进背包 · 启航", colors.white, colors.red)
    end

    -- [浮岛 D: 底部全宽真圆角 Bento 操控舱]
    drawCard(2, cmdY, W - 2, cmdH, colors.gray, colors.black)
    local py = cmdY + 1
    local ph2 = math.max(1, cmdH - 2)

    if room == "build" then
        local bList = SKY.PORT_BUILDINGS or {}
        local selI = clamp(S.portBuildSel or 1, 1, #bList)
        local bDef = bList[selI] or bList[1]
        local curLv = SKY.getPortBuildLv(curMapNode.id, bDef.id)
        local canB = SKY.canPortBuild(curMapNode, bDef)
        local cost = SKY.getPortBuildCost(bDef, curLv)
        local bCnt = SKY.getPortBuildCount(curMapNode.id)
        local bMax = SKY.getPortMaxSlots(curMapNode)
        drawText(4, cmdY, string.format("🏗 [%s Lv.%d/%d] %s", bDef.name, curLv, bDef.maxLv, bDef.desc), bDef.col or colors.yellow, colors.gray, W - 16)
        drawKeycap("cb_cockpit", W - 12, cmdY, 10, "◀ 回停机坪", colors.white, colors.lightGray)
        local bx = 4
        local bw = math.floor((W - 26) / math.max(1, #bList))
        for i, b in ipairs(bList) do
            local lv = SKY.getPortBuildLv(curMapNode.id, b.id)
            local okB = SKY.canPortBuild(curMapNode, b)
            local isSel = (i == selI)
            local lbl = (not okB) and ("🔒" .. b.short) or ((lv > 0) and (b.short .. "L" .. lv) or b.short)
            drawKeycap("pb_sel", bx, py + 1, bw - 1, lbl,
                isSel and colors.black or (lv > 0 and colors.lime or (okB and colors.white or colors.brown)),
                isSel and colors.yellow or colors.black,
                lv > 0 and colors.lime or nil, i)
            bx = bx + bw
        end
        local actLbl = (not canB) and "仅大城/起步镇" or ((curLv >= bDef.maxLv) and "★ 已满级" or (((curLv == 0) and "建造 " or "升级 ") .. fmtMoney(cost)))
        local canAct = canB and curLv < bDef.maxLv and (curLv > 0 or bCnt < bMax) and S.cash >= cost
        drawSquircle("pb_buy", W - 21, py + 1, 19, 3, actLbl, canB and ("当前地块 " .. bCnt .. "/" .. bMax) or "不可建于荒野/小镇",
            canAct and colors.lime or colors.lightGray,
            canAct and colors.black or colors.yellow,
            canAct and colors.black or colors.lightBlue, colors.gray, bDef.id)
        local perks = {}
        if SKY.getPortBuildLv(curMapNode.id, "depot") > 0 then perks[#perks + 1] = "油库L" .. SKY.getPortBuildLv(curMapNode.id, "depot") end
        if SKY.getPortBuildLv(curMapNode.id, "workshop") > 0 then perks[#perks + 1] = "工坊L" .. SKY.getPortBuildLv(curMapNode.id, "workshop") end
        if SKY.getPortBuildLv(curMapNode.id, "terminal") > 0 then perks[#perks + 1] = "航站L" .. SKY.getPortBuildLv(curMapNode.id, "terminal") end
        if SKY.getPortBuildLv(curMapNode.id, "greenhouse") > 0 then perks[#perks + 1] = "生态L" .. SKY.getPortBuildLv(curMapNode.id, "greenhouse") end
        if SKY.getPortBuildLv(curMapNode.id, "turret") > 0 then perks[#perks + 1] = "防空L" .. SKY.getPortBuildLv(curMapNode.id, "turret") end
        if SKY.getPortBuildLv(curMapNode.id, "monument") > 0 then perks[#perks + 1] = "总部塔L" .. SKY.getPortBuildLv(curMapNode.id, "monument") end
        drawText(4, py + 3, "本港已建: " .. (#perks > 0 and table.concat(perks, " · ") or "暂无建筑 (点击上方建造立刻生长天际线!)"), colors.lightBlue, colors.gray, W - 27)

    elseif room == "cockpit" then
        local thrNames = { "怠速", "巡航", "加力!" }
        local rowY = cmdY + 1
        local curN0 = SKY.MAP_NODES[(S.worldMap and S.worldMap.curNode) or 1] or SKY.MAP_NODES[1]
        local _, bNm = SKY.getBiome(curN0.x, curN0.y)
        local hDist = (SKY.getHorizonDist and SKY.getHorizonDist()) or 0
        local edCnt = (SKY.getUnlockedEndingCount and SKY.getUnlockedEndingCount()) or 0
        local hTag = (hDist > 0) and (" · 距极光终极港 " .. hDist .. "km") or " · ★ 已抵极光终极港"
        drawText(4, cmdY, isFlying and ("✦ 航电驾驶操控 · " .. bNm .. hTag) or ("✦ " .. curN0.name .. " (" .. (curN0.roleName or "") .. ")" .. hTag), colors.orange, colors.gray, W - 26)
        local skx = W - 24
        drawKeycap("sky_blue",   skx,      cmdY, 4, "蓝天", S.skyMode == "blue"   and colors.black or colors.lightBlue, S.skyMode == "blue"   and colors.cyan   or colors.lightGray)
        drawKeycap("sky_sunset", skx + 5,  cmdY, 4, "落日", S.skyMode == "sunset" and colors.black or colors.lightBlue, S.skyMode == "sunset" and colors.yellow or colors.lightGray)
        drawKeycap("sky_black",  skx + 10, cmdY, 4, "黑夜", S.skyMode == "black"  and colors.black or colors.lightBlue, S.skyMode == "black"  and colors.white  or colors.lightGray)
        drawKeycap("sky_aurora", skx + 15, cmdY, 4, "极光", S.skyMode == "aurora" and colors.black or colors.lightBlue, S.skyMode == "aurora" and colors.lime   or colors.lightGray)
        drawKeycap("sky_auto",   skx + 20, cmdY, 3, "自",   S.skyMode == "auto"   and colors.black or colors.lightBlue, S.skyMode == "auto"   and colors.orange or colors.lightGray)
        drawKeycap("letter_open", W - 12, rowY, 11, "✉ 极光信", colors.yellow, colors.lightGray)
        if edCnt > 0 then
            drawKeycap("end_gallery", W - 25, rowY, 12, string.format("◈结局%d/6", edCnt), colors.lime, colors.lightGray)
        end

        local bY = cmdY + 2
        if not isFlying then
            local ov = S.portOverlay
            if pStage == "apron" then
                local walkBtn = (curN0.role == "farmland") and "▶ 走去农田"
                    or (curN0.role == "salvage_port") and "⚓ 进打捞站"
                    or (curN0.role == "scrap") and "▶ 进报废场"
                    or (curN0.role == "wild") and "▶ 下机扎营"
                    or (curN0.role == "fuel") and "▶ 去加油台"
                    or "▶ 走出空港"
                local bCnt0, bMax0 = SKY.getPortBuildCount(curN0.id), SKY.getPortMaxSlots(curN0)
                local bw5 = math.floor((W - 10) / 5)
                drawSquircle("port_act",  4,             bY, bw5, 3, walkBtn,        "探索本港设施", colors.lime,      colors.black, colors.black, colors.gray, "walk_out")
                drawSquircle("cb_build",  4 + bw5 + 1,   bY, bw5, 3, "🏗 实地建造",   string.format("已建%d/%d座", bCnt0, bMax0), colors.yellow, colors.black, colors.black, colors.gray)
                drawSquircle("cb_map",    4 + (bw5+1)*2, bY, bw5, 3, "✈ 选航线起飞", "80港大航图",   colors.cyan,      colors.black, colors.black, colors.gray)
                drawSquircle("ship_fuel", 4 + (bw5+1)*3, bY, bw5, 3, "⛽ 加满燃油",   string.format("%.0f/%d 油", ss.fuel or 0, maxFuel), colors.blue, colors.yellow, colors.white, colors.gray)
                drawSquircle("ship_rep",  4 + (bw5+1)*4, bY, W - 2 - (4 + (bw5+1)*4), 3, "🔧 机务检修", string.format("机%.0f%% 擎%.0f%%", ss.hullHP or 100, ss.engHP or 100), colors.lightGray, colors.orange, colors.lightBlue, colors.gray)
            elseif not ov then
                local bw4 = math.floor((W - 9) / 4)
                drawSquircle("port_act", 4,             bY, bw4, 3, "◀ 回停机坪",   "登机准备起飞", colors.cyan,   colors.black, colors.black, colors.gray, "back_apron")
                drawSquircle("cb_build", 4 + bw4 + 1,   bY, bw4, 3, "🏗 实地建造",   "拿地盖楼升级", colors.yellow, colors.black, colors.black, colors.gray)
                drawSquircle("cb_map",   4 + (bw4+1)*2, bY, bw4, 3, "✈ 打开大航图", "规划下段航线", colors.lime,   colors.black, colors.black, colors.gray)
                drawSquircle("cb_bag",   4 + (bw4+1)*3, bY, W - 2 - (4 + (bw4+1)*3), 3, "▤ 整备改装", "道具与外挂件", colors.lightGray, colors.orange, colors.lightBlue, colors.gray)
            elseif ov == "tavern" then
                local bw3 = math.floor((W - 8) / 3)
                drawSquircle("tav_ale",    4,           bY, bw3, 3, "🍺 星港麦酒 $35", "下趟货运+15%", colors.yellow, colors.black, colors.black, colors.gray)
                drawSquircle("tav_rumor",  4 + bw3 + 1, bY, bw3, 3, "💬 打听酒馆情报", "小费与传闻",   colors.lime,   colors.black, colors.black, colors.gray)
                drawSquircle("port_close", 4 + (bw3+1)*2, bY, W - 2 - (4 + (bw3+1)*2), 3, "◀ 走出酒馆", "返回街道", colors.lightGray, colors.white, colors.cyan, colors.gray)
            elseif ov == "shop" then
                local bw5 = math.floor((W - 10) / 5)
                drawSquircle("map_load",   4,             bY, bw5, 3, "📦 买特产", "装满货舱", colors.yellow, colors.black, colors.black, colors.gray)
                drawSquircle("map_prom",   4 + bw5 + 1,   bY, bw5, 3, "📜 接托运", "0垫资跑商", colors.lime,  colors.black, colors.black, colors.gray)
                drawSquircle("cb_bag",     4 + (bw5+1)*2, bY, bw5, 3, "⚙ 买配件", "引擎/货舱", colors.cyan,   colors.black, colors.black, colors.gray)
                drawSquircle("go_trade",   4 + (bw5+1)*3, bY, bw5, 3, "$ 交易所", "实时K线盘", colors.orange, colors.black, colors.black, colors.gray)
                drawSquircle("port_close", 4 + (bw5+1)*4, bY, W - 2 - (4 + (bw5+1)*4), 3, "◀ 出商店", "返回街道", colors.lightGray, colors.white, colors.cyan, colors.gray)
            elseif ov == "garage" then
                local bw4 = math.floor((W - 10) / 4)
                drawSquircle("enter_dock", 4,             bY, bw4, 3, "★ 买飞机/飞艇", "19艘载具展厅", colors.yellow, colors.black, colors.black, colors.gray)
                drawSquircle("cb_bag",     4 + bw4 + 1,   bY, bw4, 3, "⚙ 改引擎/货舱", "改装性能升级", colors.cyan,   colors.black, colors.black, colors.gray)
                drawSquircle("ship_rep",   4 + (bw4+1)*2, bY, bw4, 3, "🔧 修船体",     "恢复满耐久",   colors.orange, colors.black, colors.black, colors.gray)
                drawSquircle("port_close", 4 + (bw4+1)*3, bY, W - 2 - (4 + (bw4+1)*3), 3, "◀ 出改船厂", "返回街道", colors.lightGray, colors.white, colors.cyan, colors.gray)
            elseif ov == "scrap" then
                local bw3 = math.floor((W - 8) / 3)
                drawSquircle("scrap_dig",  4,           bY, bw3, 3, "★ 翻找废船壳 $15", "淘金寻宝零件", colors.orange, colors.black, colors.black, colors.gray)
                drawSquircle("cb_bag",     4 + bw3 + 1, bY, bw3, 3, "⚙ 淘旧涡轮配件",   "低价狠货引擎", colors.yellow, colors.black, colors.black, colors.gray)
                drawSquircle("port_close", 4 + (bw3+1)*2, bY, W - 2 - (4 + (bw3+1)*2), 3, "◀ 返回停机坪", "登机离港", colors.lightGray, colors.white, colors.cyan, colors.gray)
            elseif ov == "armory" then
                local bw3 = math.floor((W - 8) / 3)
                drawSquircle("cb_bag",     4,           bY, bw3, 3, "★ 买激光/舰炮", "高阶武装阵列", colors.red,    colors.white, colors.yellow, colors.gray)
                drawSquircle("buy_ammo",   4 + bw3 + 1, bY, bw3, 3, "🔥 补弹药箱 $30", "+20发高爆弹",  colors.yellow, colors.black, colors.black, colors.gray)
                drawSquircle("port_close", 4 + (bw3+1)*2, bY, W - 2 - (4 + (bw3+1)*2), 3, "◀ 出军火坊", "返回街道", colors.lightGray, colors.white, colors.cyan, colors.gray)
            elseif ov == "farm" then
                local bw3 = math.floor((W - 8) / 3)
                drawSquircle("map_load",   4,           bY, bw3, 3, "🌾 收购农田特产", "装舱跨洲倒卖", colors.yellow, colors.black, colors.black, colors.gray)
                drawSquircle("map_prom",   4 + bw3 + 1, bY, bw3, 3, "📜 接农产托运",   "零垫资稳定赚", colors.lime,   colors.black, colors.black, colors.gray)
                drawSquircle("port_close", 4 + (bw3+1)*2, bY, W - 2 - (4 + (bw3+1)*2), 3, "◀ 返回停机坪", "登机离港", colors.lightGray, colors.white, colors.cyan, colors.gray)
            elseif ov == "fuel" then
                local bw2 = math.floor((W - 7) / 2)
                drawSquircle("ship_fuel",  4,         bY, bw2, 3, "★ 7折加满航空煤油!", "炼油站专属特惠", colors.lime, colors.black, colors.black, colors.gray)
                drawSquircle("port_close", 5 + bw2,   bY, W - 2 - (5 + bw2), 3, "◀ 返回停机坪", "登机准备起飞", colors.lightGray, colors.white, colors.cyan, colors.gray)
            elseif ov == "wild" then
                local bw2 = math.floor((W - 7) / 2)
                drawSquircle("wild_camp",  4,         bY, bw2, 3, "★ 篝火休整扎营", "免费清疲惫+修12%", colors.lime, colors.black, colors.black, colors.gray)
                drawSquircle("port_close", 5 + bw2,   bY, W - 2 - (5 + bw2), 3, "◀ 返回停机坪", "继续踏上航程", colors.lightGray, colors.white, colors.cyan, colors.gray)
            end
        else
            local bw5 = math.floor((W - 10) / 5)
            local ammoN = (S.ammo ~= nil) and S.ammo or 12
            drawSquircle("helm_steer", 4,             bY, bw5, 3, "◀ 左满舵", "倾斜左转", colors.blue,   colors.cyan,  colors.lightBlue, colors.gray, "L")
            drawSquircle("helm_steer", 4 + bw5 + 1,   bY, bw5, 3, "▲ 航向回正", "稳定平飞", colors.lightGray, colors.lime, colors.white, colors.gray, "C")
            drawSquircle("helm_steer", 4 + (bw5+1)*2, bY, bw5, 3, "右满舵 ▶", "倾斜右转", colors.blue,   colors.cyan,  colors.lightBlue, colors.gray, "R")
            drawSquircle("set_thr",    4 + (bw5+1)*3, bY, bw5, 3, "⚡ " .. thrNames[S.throttle or 2], "切换油门档", colors.orange, colors.black, colors.black, colors.gray)
            drawSquircle("fire_can",   4 + (bw5+1)*4, bY, W - 2 - (4 + (bw5+1)*4), 3, "🔥 开炮!", "弹药:" .. ammoN, ammoN > 0 and colors.red or colors.lightGray, colors.white, colors.yellow, colors.gray)
        end

    elseif room == "map" then
        local wm = S.worldMap
        local curN = SKY.MAP_NODES[wm.curNode]
        if wm.enc then
            local opts = SKY.getEncOptions(wm.enc)
            drawText(3, py - 1, string.format("【%s】%s", wm.enc.speaker or "云海遭遇", wm.enc.dialog or ""), colors.yellow, colors.gray, W - 5)
            if opts.G then
                local bw4 = math.floor((W - 8) / 4)
                drawKeycap("enc_g", 3,           py + 1, bw4 - 1, opts.G.lbl, colors.black,  colors.lime,  colors.yellow)
                drawKeycap("enc_a", 3 + bw4,     py + 1, bw4 - 1, opts.A.lbl, colors.orange, colors.black, colors.red)
                drawKeycap("enc_b", 3 + bw4 * 2, py + 1, bw4 - 1, opts.B.lbl, colors.cyan,   colors.black, colors.lime)
                drawKeycap("enc_c", 3 + bw4 * 3, py + 1, W - 3 - (3 + bw4 * 3), opts.C.lbl, colors.white, colors.black, colors.yellow)
            else
                local bw3 = math.floor((W - 8) / 3)
                drawKeycap("enc_a", 3,           py + 1, bw3 - 1, opts.A.lbl, colors.orange, colors.black, colors.red)
                drawKeycap("enc_b", 3 + bw3,     py + 1, bw3 - 1, opts.B.lbl, colors.cyan,   colors.black, colors.lime)
                drawKeycap("enc_c", 3 + bw3 * 2, py + 1, bw3 - 1, opts.C.lbl, colors.white,  colors.black, colors.yellow)
            end
        elseif wm.dstNode then
            local dstN = SKY.MAP_NODES[wm.dstNode]
            drawText(4, py, string.format("▪ 正在飞往 [%s] · 进度 %d%% · 剩余 %ds · 货舱: %s",
                dstN.name, math.floor(wm.prog * 100), math.ceil(wm.totalTime * (1 - wm.prog)), (wm.cargo.tons > 0) and (wm.cargo.name .. " " .. wm.cargo.tons .. "t") or "空载"), colors.lime, colors.gray, W - 6)
            local bw = W - 10
            drawSubBar(4, py + 2, bw, clamp(wm.prog or 0, 0, 1), colors.lime, colors.lightGray, colors.gray)
            local actGads = {}
            for _, gid in ipairs({ "slipstream_compass", "guild_whistle", "steam_welder" }) do
                if SKY.hasGadget and SKY.hasGadget(gid) then
                    local g = SKY.getGadgetDef(gid)
                    if g then actGads[#actGads + 1] = g end
                end
            end
            if #actGads > 0 then
                local gx = 4
                local gw = math.min(24, math.floor((W - 8) / #actGads) - 1)
                for _, g in ipairs(actGads) do
                    local cd = (S.gadgetCd and S.gadgetCd[g.id]) or 0
                    local lbl = (cd > 0.1) and (g.short .. " " .. math.ceil(cd) .. "s") or ("★" .. g.short .. "·启动")
                    drawKeycap("gad_use", gx, py + 4, gw, lbl, (cd > 0.1) and colors.brown or colors.black, (cd > 0.1) and colors.black or colors.lime, (cd > 0.1) and nil or colors.yellow, g.id)
                    gx = gx + gw + 1
                end
            else
                drawText(4, py + 4, "提示: 在 [整备→云海秘具] 购入云涡罗盘/避雷风筝，可跳过航程或免伤过奇遇!", colors.lightBlue, colors.gray, W - 6)
            end
        else
            local selId = clamp(wm.selNode or 2, 1, #SKY.MAP_NODES)
            local selN = SKY.MAP_NODES[selId]
            local okRoute = SKY.canRoute(wm.curNode, selId)
            -- 【欧卡2 / ETS2 风格航图交互】：点地图任意港口选中目标，再点下方单一主按钮【前往此处】起飞!
            local nextHop, hops = SKY.findNextHop(wm.curNode, selId)
            local legDst = okRoute and selId or nextHop
            local selBuildCnt = SKY.getPortBuildCount(selId)
            local selBuildTag = (selBuildCnt > 0) and string.format(" [▲%d座 +%s/s]", selBuildCnt, fmtMoney(SKY.getPortNodePassive(selId))) or ""
            if selId == wm.curNode then
                drawText(3, py - 1, string.format("▪ 当前停靠: [%s %dm · %s]%s · 点航点选目的地",
                    curN.name, curN.alt or 220, curN.roleName or "", selBuildTag), colors.lime, colors.gray, W - 6)
                drawKeycap("cb_build", 3, py, 24, "🏗 在本港实地建造大楼", colors.black, colors.yellow)
            elseif legDst then
                local legN = SKY.MAP_NODES[legDst]
                local _, sec, fNeed, dAlt, fDelta, wTag = SKY.routeCalc(wm.curNode, legDst)
                local wTxt = (wTag == 1) and "顺风" or ((wTag == -1) and "逆风" or "平风")
                local altTag = ((fDelta > 0) and string.format("▲爬升+%d", fDelta) or ((fDelta < 0) and string.format("▼滑降%d", fDelta) or "平飞")) .. "·" .. wTxt
                if okRoute then
                    drawText(3, py - 1, string.format("▪ 目的地: [%s·%s %dm]%s · 直飞 %ds · 油%d(%s)",
                        selN.tierName or "镇", selN.name, selN.alt or 220, selBuildTag, sec, fNeed, altTag), colors.yellow, colors.gray, W - 6)
                    drawKeycap("map_go", 3, py, 26, "✈ 前往此处: " .. selN.short .. " (" .. fNeed .. "油)", colors.white, colors.black, colors.lime, selId)
                else
                    drawText(3, py - 1, string.format("▪ 远途: [%s %dm]%s (%d跳 · 先飞%s %ds 油%d)",
                        selN.name, selN.alt or 220, selBuildTag, hops or 2, legN.short, sec, fNeed), colors.cyan, colors.gray, W - 6)
                    drawKeycap("map_go", 3, py, 28, "✈ GPS导航: 先飞" .. legN.short .. " (" .. fNeed .. "油)", colors.white, colors.black, colors.orange, legDst)
                end
            end
            drawKeycap("cb_build",  W - 35, py, 7, "🏗建港", colors.black,  colors.yellow)
            drawKeycap("map_load",  W - 27, py, 7, "买货",  colors.yellow, colors.lightGray, colors.yellow)
            drawKeycap("map_prom",  W - 19, py, 7, "接单",  colors.cyan,   colors.lightGray, colors.cyan)
            drawKeycap("ship_fuel", W - 11, py, 9, "加油",  colors.lime,   colors.lightGray, colors.lime)
            if curN.role == "shipyard_port" then
                drawKeycap("enter_dock", 4,  py + 2, 26, "★ 进入船坞 (买19艘船/升级)", colors.yellow, colors.lightGray, colors.yellow)
                drawKeycap("go_bag_tab", 31, py + 2, 22, "买船厂引擎/货舱配件", colors.cyan, colors.black, colors.cyan)
                drawText(54, py + 2, "【" .. curN.name .. "】", colors.cyan, colors.gray, W - 56)
            elseif curN.role == "casino" then
                drawKeycap("cb_casino", 4,  py + 2, 30, "★ 进入不夜城赌场 (5大上瘾赌局!)", colors.pink, colors.lightGray, colors.yellow)
                drawText(36, py + 2, "老虎机/转盘/21点/骰宝/爆点逃顶!", colors.yellow, colors.gray, W - 38)
            elseif curN.role == "armory" then
                drawKeycap("go_bag_tab", 3, py + 2, 26, "★ 军火/激光武器坊买炮", colors.red, colors.lightGray, colors.orange)
                drawKeycap("buy_ammo", 30, py + 2, 22, "补弹药箱($30/+20发)", colors.yellow, colors.black, colors.yellow)
                drawText(53, py + 2, "弹药:" .. ((S.ammo ~= nil) and S.ammo or 12), colors.orange, colors.gray, W - 55)
            elseif curN.role == "realty" then
                drawKeycap("go_ast_tab", 4, py + 2, 26, "★ 进入地产中心买空港/船厂", colors.yellow, colors.black, colors.yellow)
                drawText(32, py + 2, "当前位于【" .. curN.name .. "】!", colors.yellow, colors.gray, W - 34)
            elseif curN.role == "salvage_port" then
                drawKeycap("enter_salvage", 4, py + 2, 28, "⚓ 进入声纳打捞站 (云海寻宝!)", colors.cyan, colors.lightGray, colors.cyan)
                drawText(34, py + 2, "【" .. curN.name .. "】 声纳扫频 + 机械抓钩!", colors.lightBlue, colors.gray, W - 36)
            elseif curN.role == "scrap" then
                drawKeycap("scrap_dig",  4,  py + 2, 24, "★ 翻找垃圾废料堆 ($15)", colors.orange, colors.lightGray, colors.yellow)
                drawKeycap("go_bag_tab", 29, py + 2, 22, "淘低价垃圾场旧涡轮", colors.brown, colors.black, colors.orange)
                drawText(52, py + 2, "【" .. curN.name .. "】", colors.brown, colors.gray, W - 54)
            elseif curN.role == "wild" then
                drawKeycap("wild_camp", 4, py + 2, 26, "★ 荒野空地免费扎营修整", colors.lime, colors.lightGray, colors.lime)
                drawText(32, py + 2, "无商业设施 · 免费清疲惫并抢修船体+12%!", colors.lightBlue, colors.gray, W - 34)
            elseif curN.role == "fuel" then
                drawKeycap("ship_fuel", 4, py + 2, 26, "★ 炼油站 7折特惠加满油!", colors.lime, colors.lightGray, colors.yellow)
                drawText(32, py + 2, "当前位于【" .. curN.name .. "】油价直降30%!", colors.lime, colors.gray, W - 34)
            else
                drawText(3, py + 2, "点节点飞往各地 · 当前: [" .. curN.name .. "·" .. curN.roleName .. "] · 船员 " .. #(S.crew or {}) .. "/" .. (curHull.seats or 1), colors.lightBlue, colors.gray, W - 6)
            end
        end

    elseif room == "bag" then
        local dbList = {}
        if S.debuffs then for _, v in pairs(S.debuffs) do dbList[#dbList + 1] = v end end
        local dbTxt = (#dbList > 0) and table.concat(dbList, "/") or "健康无异常"
        local bm = S.bagMode or "parts"
        drawText(4, cmdY, string.format("✦ 整备工坊 · 船员%d/%d · [%s]", #(S.crew or {}), curHull.seats or 1, dbTxt), (#dbList > 0) and colors.red or colors.lime, colors.gray, W - 38)
        drawKeycap("bag_mode", W - 35, cmdY, 10, "云海秘具", bm == "gadgets" and colors.black or colors.lightBlue, bm == "gadgets" and colors.lime or colors.lightGray, nil, "gadgets")
        drawKeycap("bag_mode", W - 24, cmdY, 10, "外挂改装", bm == "parts" and colors.black or colors.lightBlue, bm == "parts" and colors.cyan or colors.lightGray, nil, "parts")
        drawKeycap("bag_mode", W - 13, cmdY, 10, "随身补给", bm == "items" and colors.black or colors.lightBlue, bm == "items" and colors.yellow or colors.lightGray, nil, "items")

        if bm == "gadgets" then
            local gx = 4; local gw = math.floor((W - 8) / 6)
            for _, g in ipairs(SKY.GADGETS or {}) do
                local own = SKY.hasGadget and SKY.hasGadget(g.id)
                local cd = (S.gadgetCd and S.gadgetCd[g.id]) or 0
                local sub = own and (g.active and ((cd > 0.1) and ("冷却" .. math.ceil(cd) .. "s") or "✓就绪·点用") or "★已配·自动") or ("购" .. fmtMoney(g.price))
                drawSquircle("gad_buy", gx, py + 1, gw - 1, 3, g.short, sub,
                    own and ((cd > 0.1) and colors.blue or colors.lime) or colors.lightGray,
                    own and ((cd > 0.1) and colors.lightBlue or colors.black) or colors.white,
                    own and ((cd > 0.1) and colors.white or colors.black) or colors.yellow, colors.gray, g.id)
                gx = gx + gw
            end
        elseif bm == "items" then
            local ix = 4; local iw = math.floor((W - 8) / 6)
            for _, it in ipairs(SKY.ITEMS) do
                local cnt = (S.bag and S.bag[it.id]) or 0
                drawKeycap("bag_use", ix, py + 1, iw - 1, utf8Trunc(it.name, 4) .. "x" .. cnt, cnt > 0 and colors.yellow or colors.brown, colors.black, cnt > 0 and colors.lime or nil, it.id)
                ix = ix + iw
            end
            drawKeycap("bag_buy", 4,  py + 3, 14, "买吉他$85", colors.orange, colors.black, colors.orange, "guitar")
            drawKeycap("bag_buy", 19, py + 3, 14, "买啤酒$28", colors.yellow, colors.black, colors.yellow, "beer")
            drawKeycap("bag_buy", 34, py + 3, 14, "买止痛$32", colors.cyan,   colors.black, colors.cyan,   "painkiller")
            drawKeycap("bag_buy", 49, py + 3, 14, "买绷带$26", colors.lime,   colors.black, colors.lime,   "bandage")
            drawKeycap("bag_buy",     64, py + 3, 12, "买油桶$48", colors.white, colors.black, colors.white, "jerrycan")
            if W >= 80 then
                drawKeycap("letter_open", 77, py + 3, W - 79, "✉ 极光信", colors.yellow, colors.lightGray)
            else
                drawKeycap("letter_open", W - 13, py + 3, 11, "✉ 极光信", colors.yellow, colors.lightGray)
            end
        else
            local curN = SKY.MAP_NODES[(S.worldMap and S.worldMap.curNode) or 1] or SKY.MAP_NODES[1]
            local pg = clamp(S.bagPartPage or 1, 1, 3)
            local startI = (pg - 1) * 4 + 1
            drawKeycap("bag_pg", 4, py + 1, 8, string.format("P%d/3 ▶", pg), colors.black, colors.cyan)
            local px = 13; local pw4 = math.floor((W - 15) / 4)
            for i = startI, math.min(#SKY.PARTS, startI + 3) do
                local p = SKY.PARTS[i]
                local isEq = (S.parts and S.parts[p.slot] == p.id)
                local isOwn = isEq or (S.ownedParts and S.ownedParts[p.id])
                local canBuy = (S.assets and S.assets.shipyard) or (curN.role == p.where)
                local subTxt = isEq and "★已装·点卸" or (isOwn and "✓已拥有·点装" or (canBuy and ("购 " .. fmtMoney(p.price)) or ("需" .. (p.where == "armory" and "军火" or (p.where == "scrap" and "废场" or "船厂")))))
                drawSquircle("part_buy", px, py + 1, pw4 - 1, 3, "[" .. p.slot .. "]" .. utf8Trunc(p.name, 5), subTxt,
                    isEq and colors.lime or (isOwn and colors.blue or (canBuy and colors.lightGray or colors.black)),
                    isEq and colors.black or (isOwn and colors.yellow or (canBuy and colors.white or colors.brown)),
                    isEq and colors.black or colors.lightBlue, colors.gray, p.id)
                px = px + pw4
            end
        end

    elseif room == "showcase" then
        local facilities = {}
        if curHull.hasBedroom then facilities[#facilities + 1] = "卧室" end
        if curHull.hasTavern  then facilities[#facilities + 1] = "酒馆" end
        if curHull.hasGarden  then facilities[#facilities + 1] = "种植" end
        local facStr = (#facilities > 0) and table.concat(facilities, "+") or "极速纯机舱"
        drawText(4, py, string.format("▪ [%s·%s] 速%.1fx 舱%dt · %s · ★%s",
            curHull.name, curHull.kind, curHull.speed, maxCargo, facStr, curHull.perkName or ""), colors.yellow, colors.gray, W - 6)
        local px = 4; local pw2 = math.floor((W - 8) / #SKY.PAINTS)
        for i, pt in ipairs(SKY.PAINTS) do
            local isO = (S.ownedPaints and S.ownedPaints[i]) or (pt.price == 0)
            local isEq = (S.flagship.paintIdx == i)
            local lbl = isEq and ("★" .. utf8Trunc(pt.name, 4)) or (isO and utf8Trunc(pt.name, 6) or (utf8Trunc(pt.name, 4) .. fmtMoney(pt.price)))
            drawKeycap("paint_buy", px, py + 2, pw2 - 1, lbl, isEq and colors.yellow or pt.col, isEq and colors.lightGray or colors.black, isEq and colors.yellow or (isO and colors.lime or nil), i)
            px = px + pw2
        end
        drawText(4, py + 4, "点击上方色卡购买或换装专属涂装 (右上角可随时切换 蓝天/落日/黑夜/极光 与 全屏欣赏!)", colors.lightBlue, colors.gray, W - 6)

    elseif room == "casino" then
        local cas = SKY.ensureCasino(); local cm = cas.mode or "slot"
        drawKeycap("cas_mode", 4,  py, 9,  "老虎机",   cm == "slot"  and colors.white or colors.brown, cm == "slot"  and colors.red    or colors.black, cm == "slot"  and colors.yellow or nil, "slot")
        drawKeycap("cas_mode", 14, py, 9,  "大转盘",   cm == "wheel" and colors.white or colors.brown, cm == "wheel" and colors.purple or colors.black, cm == "wheel" and colors.cyan   or nil, "wheel")
        drawKeycap("cas_mode", 24, py, 9,  "21点",     cm == "bj"    and colors.white or colors.brown, cm == "bj"    and colors.green  or colors.black, cm == "bj"    and colors.lime   or nil, "bj")
        drawKeycap("cas_mode", 34, py, 9,  "骰宝18x",  cm == "dice"  and colors.white or colors.brown, cm == "dice"  and colors.orange or colors.black, cm == "dice"  and colors.yellow or nil, "dice")
        drawKeycap("cas_mode", 44, py, 11, "飞艇爆点!",cm == "crash" and colors.white or colors.brown, cm == "crash" and colors.red    or colors.black, cm == "crash" and colors.lime   or nil, "crash")
        drawKeycap("cas_loan", 57, py, 13, "借高利贷+$500", colors.red, colors.black, colors.red)
        drawKeycap("cb_map",   W - 10, py, 8, "离开", colors.white, colors.black, nil)

        drawText(4, py + 2, "筹码:" .. fmtMoney(cas.bet or 50), colors.yellow, colors.gray, 13)
        drawKeycap("cas_bet", 18, py + 2, 7, "$25",    cas.bet == 25  and colors.yellow or colors.brown, colors.black, nil, 25)
        drawKeycap("cas_bet", 26, py + 2, 8, "$100",   cas.bet == 100 and colors.yellow or colors.brown, colors.black, nil, 100)
        drawKeycap("cas_bet", 35, py + 2, 8, "$500",   cas.bet == 500 and colors.yellow or colors.brown, colors.black, nil, 500)
        drawKeycap("cas_bet", 44, py + 2, 11, "ALL IN!", colors.white, colors.red, colors.yellow, "allin")
        drawText(57, py + 2, "现金:" .. fmtMoney(S.cash), colors.lime, colors.gray, W - 59)

        if cm == "slot" then
            drawKeycap("slot_go", 4,  py + 4, 22, "★ 拉动老虎机 (" .. fmtMoney(cas.bet) .. ")", colors.orange, colors.lightGray, colors.yellow, "cur")
            drawKeycap("slot_go", 28, py + 4, 18, "梭哈全押拉杆!!", colors.white, colors.red, colors.yellow, "allin")
            drawText(48, py + 4, (S.slot and S.slot.msg) or "三星爆自动机!", colors.yellow, colors.gray, W - 50)
        elseif cm == "wheel" then
            local w = S.wheel or { tickets = 0 }
            drawKeycap("wheel_go", 4, py + 4, 26, (w.tickets or 0) > 0 and "用券免费摇大转盘!" or "花 $120 摇幸运大转盘!", colors.pink, colors.lightGray, colors.cyan)
            drawText(32, py + 4, "雷达Lv." .. (S.upgrades.radar or 0) .. "/3 · " .. (w.lastPrize or "唯一产出事件雷达!"), colors.cyan, colors.gray, W - 34)
        elseif cm == "bj" then
            local bj = cas.bj
            if not bj.active then
                drawKeycap("bj_deal", 4, py + 4, 24, "★ 发牌开局 (" .. fmtMoney(cas.bet) .. ")", colors.lime, colors.lightGray, colors.yellow)
                drawText(30, py + 4, "天胡 21 点直接 2.5 倍派彩!", colors.yellow, colors.gray, W - 32)
            else
                drawKeycap("bj_hit",   4,  py + 4, 16, "要牌 (HIT)",    colors.lime,   colors.lightGray, colors.lime)
                drawKeycap("bj_stand", 22, py + 4, 16, "停牌 (STAND)",  colors.yellow, colors.lightGray, colors.yellow)
                drawKeycap("bj_dbl",   40, py + 4, 20, "加倍梭哈 (2x!)",colors.white,  colors.red,       colors.yellow)
            end
        elseif cm == "dice" then
            drawKeycap("dice_go", 4,  py + 4, 20, "押大 11-17 (2x)", colors.orange, colors.lightGray, colors.yellow, "big")
            drawKeycap("dice_go", 26, py + 4, 20, "押小 4-10 (2x)",  colors.cyan,   colors.lightGray, colors.cyan,   "small")
            drawKeycap("dice_go", 48, py + 4, 24, "★ 押豹子围骰 (18x!!)", colors.white, colors.red, colors.yellow, "triple")
        elseif cm == "crash" then
            local cr = cas.crash
            if not cr.active then
                drawKeycap("crash_go", 4, py + 4, 28, "🚀 押 " .. fmtMoney(cas.bet) .. " 点火起飞!", colors.lime, colors.lightGray, colors.yellow)
                drawText(34, py + 4, "倍率随时暴涨，晚0.1秒坠毁归零!", colors.orange, colors.gray, W - 36)
            else
                drawKeycap("crash_out", 4, py + 4, 34, string.format("★ 立刻跳伞落袋! (+%s)", fmtMoney(math.floor(cr.bet * cr.mult))), colors.black, colors.yellow, colors.lime)
                drawText(40, py + 4, "心跳加速中... 别贪心!!", colors.red, colors.gray, W - 42)
            end
        end

    elseif room == "dock" then
        -- 【造船厂双产线 4S 商店】：独立 [✈ 飞机线] vs [🎈 飞艇线]，两条线均可从低价入门款自由选购!
        local cat = S.dockCat or "plane"
        local list = {}
        for idx, hItem in ipairs(SKY.HULLS) do
            if (cat == "plane" and hItem.kind == "飞机") or (cat == "airship" and hItem.kind == "飞艇") then
                list[#list + 1] = { idx = idx, h = hItem }
            end
        end
        table.sort(list, function(a, b) return a.h.price < b.h.price end)
        local dPage = clamp(S.dockPage or 1, 1, math.max(1, math.ceil(#list / 5)))
        local selIdx = clamp(S.dockSel or list[1].idx, 1, #SKY.HULLS)
        local inCat = false
        for _, it in ipairs(list) do if it.idx == selIdx then inCat = true; break end end
        if not inCat and list[1] then selIdx = list[1].idx; S.dockSel = selIdx end
        local sh = SKY.HULLS[selIdx]
        local owned = S.ownedShips and S.ownedShips[selIdx]
        local effP = SKY.getShipPrice(selIdx)

        -- 第 1 行：飞机线 / 飞艇线独立切换 + 当前选中载具完整规格与专属特性
        drawKeycap("dock_cat", 4,  cmdY, 13, "✈ 飞机(7)", cat == "plane"   and colors.black or colors.lightBlue, cat == "plane"   and colors.cyan   or colors.lightGray, nil, "plane")
        drawKeycap("dock_cat", 18, cmdY, 13, "🎈 飞艇(12)", cat == "airship" and colors.black or colors.lightBlue, cat == "airship" and colors.orange or colors.lightGray, nil, "airship")
        local fac = {}
        if sh.hasBedroom then fac[#fac+1]="卧" end
        if sh.hasTavern  then fac[#fac+1]="酒" end
        if sh.hasGarden  then fac[#fac+1]="种" end
        local facS = (#fac > 0) and ("["..table.concat(fac,"/").."]") or "[纯机舱]"
        drawText(33, cmdY, string.format("%s %s 速%.1fx 舱%dt %s", sh.name, facS, sh.speed, sh.cargo, fmtMoney(effP)), colors.yellow, colors.gray, W - 44)
        drawKeycap("cb_map", W - 10, cmdY, 8, "回地图", colors.white, colors.black, nil)
        drawText(4, py, string.format("★特性【%s】%s", sh.perkName or "标准", sh.perkDesc or sh.desc or ""), colors.lime, colors.gray, W - 6)

        -- 第 2 行：本产线商品列表 (按价格从便宜到顶配排开) + 购买/登舰按钮
        local startI = (dPage - 1) * 5 + 1
        local endI = math.min(#list, startI + 4)
        drawKeycap("dock_pg", 4, py + 2, 7, string.format("P%d/%d▶", dPage, math.max(1, math.ceil(#list / 5))), colors.cyan, colors.black, colors.cyan)
        local sx = 12; local sw = math.floor((W - 31) / 5)
        for i = startI, endI do
            local it = list[i]; local hItem = it.h
            local isO = S.ownedShips and S.ownedShips[it.idx]; local isSel = (it.idx == selIdx)
            local lbl = (isO and "✓" or "") .. hItem.short .. (isO and "" or ("$" .. hItem.price))
            drawKeycap("dock_sel", sx, py + 2, sw - 1, utf8Trunc(lbl, sw - 2), isSel and colors.yellow or (isO and colors.lime or colors.white), isSel and colors.lightGray or colors.black, isSel and colors.yellow or (isO and colors.lime or nil), it.idx)
            sx = sx + sw
        end
        local actLbl = owned and (curHullIdx == selIdx and "正在驾驶" or "登舰驾驶") or ("买 " .. fmtMoney(effP))
        drawKeycap("dock_buy", W - 18, py + 2, 16, actLbl, owned and colors.lime or colors.orange, colors.lightGray, owned and colors.lime or colors.yellow, selIdx)

        -- 第 3 行：船体基础升级 (引擎/油箱/货舱/护甲)
        local ux = 4; local uw = math.floor((W - 8) / 4)
        for _, uDef in ipairs(SKY.SHIP_UPGS) do
            local lv = (ss.upg and ss.upg[uDef.id]) or 0
            local cost = math.floor(uDef.base * (uDef.mul ^ lv))
            local ulbl = (lv >= uDef.max) and (uDef.name .. " MAX") or (uDef.name .. "L" .. lv .. " " .. fmtMoney(cost))
            drawKeycap("ship_upg", ux, py + 4, uw - 1, ulbl, lv >= uDef.max and colors.yellow or colors.cyan, colors.black, lv >= uDef.max and colors.yellow or colors.cyan, uDef.id)
            ux = ux + uw
        end

    elseif room == "assets" then
        -- 【空港与重资产收购】：从草地跑道 -> 私人云空港 -> 炼油厂 -> 造船厂 -> 物流塔 -> 金融总部
        local aIdx = clamp(S.assetSel or 1, 1, #SKY.ASSETS)
        local aDef = SKY.ASSETS[aIdx]
        local owned = S.assets and S.assets[aDef.id]
        drawText(4, py, string.format("▪ [%s] %s · 被动总收入 +%s/s", aDef.name, aDef.desc, fmtMoney(getPassivePerSec())), colors.yellow, colors.gray, W - 6)
        local ax = 4; local aw = math.floor((W - 24) / #SKY.ASSETS)
        for i, a in ipairs(SKY.ASSETS) do
            local isO = S.assets and S.assets[a.id]; local isSel = (i == aIdx)
            drawKeycap("ast_sel", ax, py + 2, aw - 1, (isO and "✓" or "") .. a.short,
                isSel and colors.yellow or (isO and colors.lime or colors.white),
                isSel and colors.lightGray or colors.black,
                isSel and colors.yellow or (isO and colors.lime or nil), i)
            ax = ax + aw
        end
        drawKeycap("ast_buy", W - 18, py + 2, 16, owned and "已拥有收益" or ("买 " .. fmtMoney(aDef.price)),
            owned and colors.lime or colors.orange, colors.lightGray, owned and colors.lime or colors.yellow, aDef.id)
        drawText(4, py + 4, "提示: 初期靠小飞机运货+稳健炒股积累启动资金，买下跑道/空港/船厂后即开启被动帝国!", colors.lightBlue, colors.gray, W - 6)

    elseif room == "cargo" then
        -- 【货运远征 + 油费/耐久维护】
        if ss.job then
            local j = ss.job
            local pct = clamp(1 - j.left / math.max(1, j.total), 0, 1)
            drawText(4, py, string.format("▪ 远征运货中: [%s] (%dt) · 预计收益 +%s · 剩余 %ds", j.name, j.tons, fmtMoney(j.pay), math.ceil(j.left)), colors.lime, colors.gray, W - 6)
            local bw = W - 10
            drawSubBar(4, py + 2, bw, pct, colors.lime, colors.lightGray, colors.gray)
            drawText(4, py + 4, string.format("当前油量 %.0f/%d · 船体耐久 %.0f%% · 返航后自动结算货款", ss.fuel or 0, maxFuel, ss.hullHP or 100), colors.lightBlue, colors.gray, W - 30)
            drawKeycap("ship_fuel", W - 25, py + 4, 11, "加油", colors.lime, colors.lightGray, colors.lime)
            drawKeycap("ship_rep",  W - 13, py + 4, 11, "大修", colors.orange, colors.lightGray, colors.orange)
        else
            local fCost = math.max(4, math.ceil(math.max(0, maxFuel - (ss.fuel or 0)) * SKY.getFuelUnitCost()))
            local rCost = SKY.getRepairCost()
            drawText(4, py, string.format("▪ 货运委托板 · 货舱 %dt · 油量 %.0f/%d · 耐久 %.0f%% %s",
                maxCargo, ss.fuel or 0, maxFuel, ss.hullHP or 100, ((ss.tavernBuff or 0) > 0) and "[酒馆+15%]" or ""), colors.yellow, colors.gray, W - 6)
            local jw = math.floor((W - 8) / 3)
            for s = 1, 3 do
                local def = SKY.CARGO_POOL[(ss.jobs and ss.jobs[s]) or s] or SKY.CARGO_POOL[1]
                local nFuel = math.max(5, math.ceil(def.fuel * burnMul))
                local ok = (def.tons <= maxCargo) and ((ss.fuel or 0) >= nFuel) and ((ss.hullHP or 100) >= 20)
                local jx = 4 + (s - 1) * (jw + 1)
                drawText(jx, py + 1, string.format("%s %dt 油%d", def.name, def.tons, nFuel), ok and colors.white or colors.red, colors.gray, jw)
                drawKeycap("cargo_go", jx, py + 2, jw - 1, (ok and "起航 +" or "缺舱/油 +") .. fmtMoney(def.pay), ok and colors.lime or colors.brown, colors.lightGray, ok and colors.lime or colors.red, s)
            end
            drawKeycap("ship_fuel",  4,  py + 4, 22, "加满燃油 " .. fmtMoney(fCost), colors.lime,   colors.black, colors.lime)
            drawKeycap("ship_rep",   28, py + 4, 22, "船体维护 " .. fmtMoney(rCost), colors.orange, colors.black, colors.orange)
            drawKeycap("cargo_ref",  52, py + 4, W - 54, "刷新货单", colors.cyan, colors.black, colors.cyan)
        end

    elseif room == "home" then
        if not curHull.hasBedroom then
            drawText(4, py, "▪ 当前座驾 [" .. curHull.name .. "] 没有独立卧室!", colors.red, colors.gray, W - 6)
            drawText(4, py + 2, "飞机速度快但无生活设施；换购带卧室的飞艇 (燕雀/邮艇/齐柏林等) 即可解锁起居室与橘猫!", colors.lightBlue, colors.gray, W - 6)
            return
        end
        local cat = S.cat
        drawText(4, py, "▪ 家里起居室 · 机械橘猫: " .. cat.status, colors.orange, colors.gray, W - 6)
        local curTp = (SKY.TAPES and SKY.TAPES[S.tapeIdx or 1]) or { name = "公路夕阳" }
        local musOn = (S.tapePlaying == true) or (S.music and S.music.enabled == true)
        drawText(4, py + 1, string.format("心情 %d%% (≥75%%叼金币) · 云海小鱼 %d 条 · 留声机: %s",
            math.floor(cat.mood), S.fish.catches or 0, musOn and curTp.name or "静音"), colors.lightBlue, colors.gray, W - 6)
        drawKeycap("cat_pet",   4,  py + 3, 15, "摸摸橘猫 +10%", colors.orange, colors.lightGray, colors.orange)
        drawKeycap("cat_feed",  21, py + 3, 16, "喂云海小鱼", (S.fish.catches or 0) > 0 and colors.yellow or colors.brown, colors.lightGray, (S.fish.catches or 0) > 0 and colors.yellow or nil)
        drawKeycap("drink_esp", 39, py + 3, 16, "喝意式浓缩$30", colors.white, colors.lightGray, colors.orange)
        drawKeycap("mus_tog",   57, py + 3, W - 58, S.music.enabled and "● 留声机:开" or "○ 留声机:关", S.music.enabled and colors.lime or colors.brown, colors.lightGray, S.music.enabled and colors.lime or nil)

    elseif room == "tavern" then
        if not curHull.hasTavern then
            drawText(4, py, "▪ 当前座驾 [" .. curHull.name .. "] 没有酒馆舱!", colors.red, colors.gray, W - 6)
            drawText(4, py + 2, "飞机速度快但无舱室；请攒钱在[船坞]换购带酒馆的飞艇 (如 齐柏林 / 大货艇 / 炮舰 / 维多利亚)!", colors.lightBlue, colors.gray, W - 6)
            return
        end
        if S.tavernRecruits and #S.tavernRecruits > 0 and not S.worldMap.dstNode then
            local r1 = S.tavernRecruits[1]
            drawKeycap("crew_rec", W - 30, py + 1, 28, "招募:" .. r1.name .. " " .. fmtMoney(r1.cost), colors.lime, colors.black, colors.lime, 1)
        end
        -- 【RPG 冒险者酒馆面板】：剧情对话框 + 委托分支 + 喝麦酒Buff + 打听情报
        local tv = S.tavern; local g = SKY.TAVERN_GUESTS[tv.guestIdx or 1]
        drawText(4, py, string.format("▪ [RPG酒馆] 兜帽访客【%s】(%ds): 「%s」", g.name, math.ceil(tv.left or 30), g.line), colors.yellow, colors.gray, W - 6)
        drawText(4, py + 1, "酒馆见闻: " .. (ss.rumor or ""), colors.lightBlue, colors.gray, W - 6)
        if tv.served then
            drawText(4, py + 3, "当前委托已完结，喝杯麦酒或打听情报等下一位冒险者吧~", colors.brown, colors.gray, W - 40)
        else
            drawKeycap("tav_a", 4,  py + 3, 20, g.optA, colors.yellow, colors.lightGray, colors.orange)
            drawKeycap("tav_b", 26, py + 3, 16, g.optB, colors.lime,   colors.lightGray, colors.lime)
        end
        drawKeycap("tav_ale",   W - 36, py + 3, 17, "麦酒$35(+15%货)", colors.orange, colors.lightGray, colors.yellow)
        drawKeycap("tav_rumor", W - 18, py + 3, 16, "打听酒馆情报",   colors.cyan,   colors.lightGray, colors.cyan)

    else
        if not curHull.hasGarden then
            drawText(4, py, "▪ 当前座驾 [" .. curHull.name .. "] 没有高空种植园!", colors.red, colors.gray, W - 6)
            drawText(4, py + 2, "仅大型生态/旗舰飞艇 (信风双囊 / 温室方舟 / 雷神 / 东方 / 维多利亚) 配备穹顶种植园!", colors.lightBlue, colors.gray, W - 6)
            return
        end
        drawText(4, py, "▪ 玻璃穹顶温室 (极光下生长+35% · 点击播种 / 浇水 / 采摘)", colors.lime, colors.gray, W - 6)
        local gw = math.floor((W - 8) / 4)
        for i = 1, 4 do
            local gx = 4 + (i - 1) * (gw + 1); local g = S.garden[i]
            if g.plantIdx == 0 then
                drawKeycap("gd_act", gx, py + 3, gw - 1, "#" .. i .. " 播种奇花", colors.lime, colors.lightGray, colors.lime, i)
            else
                local def = SKY.PLANTS[g.plantIdx]
                drawText(gx, py + 1, def.name, def.col, colors.gray, gw)
                local lbl = g.prog >= 1.0 and ("采摘" .. fmtMoney(def.sell)) or ("浇水" .. math.floor(g.prog * 100) .. "%")
                drawKeycap("gd_act", gx, py + 3, gw - 1, lbl, g.prog >= 1.0 and colors.yellow or colors.cyan, colors.lightGray, g.prog >= 1.0 and colors.yellow or colors.cyan, i)
            end
        end
    end
end

end
