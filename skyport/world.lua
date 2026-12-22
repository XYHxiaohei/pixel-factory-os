-- ============================================================
-- 莫奈云港 · 车间 5：航行、跑商、赌场与20Hz模拟
-- 大地图、路遇事件、背包、改装、老虎机/大转盘、资产、模拟
-- ============================================================
return function(_ENV)

-- ============================================================
-- [9. 20Hz 后台物理、昼夜气象、事件链与净值采样]
-- ============================================================
function getHarborSize()
    local bodyH = math.max(14, H - 4)
    local stageH = math.max(8, bodyH - 8)
    return W * 2, stageH * 3
end

function initSkyDecor(pw, ph)
    S.stars = {}
    for i = 1, 28 do
        S.stars[i] = { x = math.random(2, math.max(4, pw - 2)), y = math.random(1, math.max(2, math.floor(ph * 0.55))), phase = math.random() * 6.28 }
    end
    S.clouds = {}
    for i = 1, 9 do
        S.clouds[i] = { x = math.random(1, pw), y = math.random(math.max(4, math.floor(ph * 0.28)), math.max(5, ph - 6)), w = math.random(12, 24), spd = 1.4 + math.random() * 2.4 }
    end
    S.rain = {}
    for i = 1, 24 do
        S.rain[i] = { x = math.random(1, pw), y = math.random(1, ph) }
    end
end

function spawnShip(pw, ph, berthSlot)
    local w = WEATHERS[S.weatherIdx] or WEATHERS[1]
    local roll = math.random()
    local clsIdx = (roll > (0.88 - w.goldBoost) and 3) or (roll > 0.65 and 4) or (roll > 0.38 and 2) or 1
    local cls = SHIP_CLASSES[clsIdx]
    local maxBerths = math.min(3, 1 + math.floor((S.upgrades.berth or 0) / 2))
    return {
        clsIdx = clsIdx, cls = cls,
        x = -24, y = math.max(7, math.floor(ph * 0.42) + ((berthSlot % 2 == 0) and 4 or -2)),
        targetX = math.floor(pw * (berthSlot / (maxBerths + 1))),
        berth = berthSlot, state = "arrive",
        dockLeft = 15 + math.random(4, 10),
        urgentIdx = math.random(1, #COMMODITIES),
        urgentPrem = cls.prem + (S.upgrades.crane or 0) * 0.05,
        tipCooldown = 0, bobPhase = math.random() * 6.28,
    }
end

function SKY.getCityStage()
    local upgSum = 0
    for _, v in pairs(S.upgrades) do upgSum = upgSum + (v or 0) end
    local nw = getNetWorth()
    local mCnt = 0
    for _, v in pairs(S.museum) do if v then mCnt = mCnt + 1 end end
    local stg = 0
    if upgSum >= 2 or nw >= 1000 then stg = 1 end
    if upgSum >= 6 or nw >= 3000 then stg = 2 end
    if upgSum >= 10 or nw >= 8000 then stg = 3 end
    if nw >= 20000 or mCnt >= 1 or (S.acquiredCount or 0) >= 1 then stg = 4 end
    return stg
end


function SKY.guideAtc()
    local a = S.atc
    if not a or not a.active then return end
    S.atcStreak = (S.atcStreak or 0) + 1
    S.atcDone = (S.atcDone or 0) + 1
    local combo = 1 + math.min(2.0, (S.atcStreak - 1) * 0.25)
    local rew = math.floor(a.reward * combo * getPrestigeMul())
    S.cash = S.cash + rew; S.tipProfit = S.tipProfit + rew
    S.popups[#S.popups + 1] = { x = a.x, y = a.y, text = "空管+" .. fmtMoney(rew), col = colors.lime, life = 1.6 }
    setNotice(string.format("★ 空管完美引导! 连击x%d 领空管津贴 +%s", S.atcStreak, fmtMoney(rew)), colors.lime, 3.5)
    playSfx("gold"); S.atc = nil; S.nextAtcTimer = math.random(26, 42)
end

function SKY.castFish()
    local f = S.fish
    if f.state ~= "idle" then return end
    f.state = "wait"; f.timer = 2.0 + math.random() * 2.8; f.lastCatch = "浮标已入云海，静候咬钩..."
    playSfx("tick")
end

function SKY.reelFish()
    local f = S.fish
    if f.state == "wait" then
        f.state = "idle"; f.lastCatch = "拉早了！云海里什么也没钩到"; playSfx("tick"); return
    elseif f.state ~= "bite" then return end
    local perfect = (math.abs(f.cursor - 0.5) <= 0.16)
    local pool = perfect and SKY.FISH_LOOT.rare or SKY.FISH_LOOT.normal
    local pick = pool[math.random(1, #pool)]
    local rew = math.floor((55 + getPassivePerSec() * 2.5) * pick[2] * getPrestigeMul())
    S.cash = S.cash + rew; S.tipProfit = S.tipProfit + rew; f.catches = (f.catches or 0) + 1
    f.state = "idle"
    f.lastCatch = string.format("%s钓到 [%s] +%s!", perfect and "★完美! " or "", pick[1], fmtMoney(rew))
    setNotice("云海垂钓: " .. f.lastCatch, perfect and colors.yellow or colors.lime, 3.2)
    playSfx(perfect and "gold" or "profit")
end

function SKY.update(dt, stagePW, stagePH, curW)
    -- 1. 专属旗舰巡航与尾焰
    local fl = S.flagship
    if fl then
        fl.x = fl.x + 14 * fl.dir * dt
        if fl.x > stagePW - 14 then fl.dir = -1 elseif fl.x < 14 then fl.dir = 1 end
        if math.random() < 0.45 then
            local tCol = (SKY.TRAILS[fl.trailIdx] or SKY.TRAILS[1]).col
            S.particles[#S.particles + 1] = { x = fl.x - fl.dir * 9, y = fl.y, vx = -fl.dir * 10, vy = (math.random() - 0.5) * 2, life = 0.45, col = tCol }
        end
    end

    -- 2. 空管紧急迫降调度
    if S.atc and S.atc.active then
        S.atc.left = S.atc.left - dt
        S.atc.x = clamp(S.atc.x + 6 * dt, 16, math.max(18, stagePW - 16))
        if S.atc.left <= 0 then
            S.atc = nil; S.atcStreak = 0; S.nextAtcTimer = math.random(28, 44)
            if S.page == 3 and S.assets and S.assets.skyport then setNotice("空管超时 · 求救空艇已备降外港", colors.brown, 2.4) end
        end
    else
        S.nextAtcTimer = (S.nextAtcTimer or 26.0) - dt * (curW.id == "storm" and 1.8 or 1.0)
        if S.nextAtcTimer <= 0 then
            S.atc = {
                active = true, x = math.random(20, math.max(22, math.floor(stagePW * 0.5))),
                y = math.random(5, math.max(6, math.floor(stagePH * 0.45))),
                left = 14.0, reward = math.floor(65 + getPassivePerSec() * 3.0),
            }
            if S.page == 3 and S.assets and S.assets.skyport then setNotice("★ 空管呼叫: 有空艇请求导航降落", colors.yellow, 3.0) end
            playSfx("alert")
        end
    end

    -- 3. 云海高空垂钓状态机
    local f = S.fish
    if f and f.state == "wait" then
        f.timer = f.timer - dt
        if f.timer <= 0 then
            f.state = "bite"; f.timer = 3.8; f.cursor = 0.1; f.dir = 1
            f.lastCatch = "★ 咬钩了! 指针进中间光区立刻点 [收杆]!"
            playSfx("gold")
        end
    elseif f and f.state == "bite" then
        f.timer = f.timer - dt
        f.cursor = f.cursor + f.dir * 1.15 * dt
        if f.cursor >= 0.98 then f.cursor = 0.98; f.dir = -1 elseif f.cursor <= 0.02 then f.cursor = 0.02; f.dir = 1 end
        if f.timer <= 0 then f.state = "idle"; f.lastCatch = "鱼脱钩跑掉了，再甩一杆试试" end
    end

    -- 4. CC 扬声器高保真 DFPWM 磁带流 (已移除旧版音符盒 BGM)
    if SKY.syncDfpwm then SKY.syncDfpwm(false) end

    -- 5. 云海秘具冷却计时
    if S.gadgetCd then
        for gid, left in pairs(S.gadgetCd) do
            if left and left > 0 then
                local nv = left - dt
                S.gadgetCd[gid] = (nv > 0.05) and nv or nil
            end
        end
    end

    SKY.updateCabin(dt, stagePW, stagePH)
end

function SKY.launchFireworks(count)
    local n = count or 3
    local cols = { colors.orange, colors.yellow, colors.lime, colors.cyan, colors.pink, colors.purple }
    for _ = 1, n do
        S.fireworks[#S.fireworks + 1] = {
            x = math.random(18, math.max(22, W * 2 - 18)),
            y = 32,
            targetY = math.random(5, 16),
            vy = -26 - math.random() * 10,
            col = cols[math.random(1, #cols)],
        }
    end
    playSfx("gold")
end

function SKY.petCat(feedFish)
    local c = S.cat
    if feedFish then
        if (S.fish.catches or 0) <= 0 then
            setNotice("还没有云海小鱼！先去 [云港-云海垂钓] 钓一条吧", colors.brown, 2.5); return
        end
        S.fish.catches = S.fish.catches - 1
        c.mood = clamp(c.mood + 28, 0, 100)
        c.sleepLeft = 0
        c.status = "叼着云海小鱼开心得打呼噜！"
        setNotice("投喂小鱼成功! 机械橘猫心情升至 " .. math.floor(c.mood) .. "%", colors.yellow, 2.5)
        playSfx("gold")
    else
        c.mood = clamp(c.mood + 10, 0, 100)
        c.pets = (c.pets or 0) + 1
        c.sleepLeft = 0
        c.status = "被你摸得眯起眼睛，尾巴竖成天线~"
        playSfx("tick")
    end
end

function SKY.plantOrHarvest(slot)
    local g = S.garden[slot]
    if not g then return end
    if g.plantIdx > 0 and g.prog >= 1.0 then
        local def = SKY.PLANTS[g.plantIdx]
        local val = math.floor(def.sell * getPrestigeMul())
        S.cash = S.cash + val; S.tipProfit = S.tipProfit + val
        g.plantIdx = 0; g.prog = 0
        setNotice("采摘成熟 [" .. def.name .. "] 售出 +" .. fmtMoney(val), def.col, 2.8)
        playSfx("profit")
    elseif g.plantIdx == 0 then
        -- 按当前现金自动种最合适的一株奇花（或循环选择）
        local pick = ((slot - 1) % #SKY.PLANTS) + 1
        local def = SKY.PLANTS[pick]
        if S.cash < def.seed then def = SKY.PLANTS[1]; pick = 1 end
        if S.cash < def.seed then setNotice("现金不足，无法购买花种 " .. fmtMoney(def.seed), colors.red, 2.0); return end
        S.cash = S.cash - def.seed
        g.plantIdx = pick; g.prog = 0.02
        setNotice("在温室 #" .. slot .. " 种下 [" .. def.name .. "]", def.col, 2.2)
        playSfx("tick")
    else
        -- 浇水加速
        g.prog = clamp(g.prog + 0.22, 0, 1.0)
        setNotice("给温室 #" .. slot .. " 浇水 · 生长加速!", colors.cyan, 1.8)
        playSfx("tick")
    end
end

function SKY.setWeatherManual(wIdx)
    local cost = 80
    if S.cash < cost then setNotice("人工气象调制需能耗费 $80", colors.red, 2.2); return end
    S.cash = S.cash - cost
    S.weatherIdx = clamp(wIdx, 1, #WEATHERS)
    S.weatherLeft = 55.0
    local w = WEATHERS[S.weatherIdx]
    setNotice("人工气象塔启动! 天空已切换为 [" .. w.name .. "] (55s)", w.col, 3.5)
    playSfx("gold")
end

function SKY.serveTavern(choice)
    local tv = S.tavern
    if not tv or tv.served or not tv.guestIdx then return end
    local g = SKY.TAVERN_GUESTS[tv.guestIdx]
    local perkMul = SKY.hasHullPerk("orient_lux") and 2.2 or (SKY.hasHullPerk("tavern_host") and 1.4 or 1.0)
    if choice == "A" then
        if S.cash < g.costA then setNotice("现金不足 " .. fmtMoney(g.costA), colors.red, 2.0); return end
        S.cash = S.cash - g.costA
        local rew = math.floor(g.rewA * perkMul * getPrestigeMul())
        S.cash = S.cash + rew; S.tipProfit = S.tipProfit + (rew - g.costA)
        if g.auroraA then S.weatherIdx = 4; S.weatherLeft = 50 end
        setNotice(g.name .. " 很开心! 回赠了价值 " .. fmtMoney(rew) .. " 的稀罕谢礼", colors.yellow, 3.6)
        playSfx("gold")
    else
        local rew = math.floor(g.rewB * perkMul * getPrestigeMul())
        S.cash = S.cash + rew; S.tipProfit = S.tipProfit + rew
        setNotice("与 " .. g.name .. " 畅聊片刻，获赠小费 +" .. fmtMoney(rew), colors.lime, 3.0)
        playSfx("profit")
    end
    tv.served = true; tv.left = 18.0
end


function SKY.wishShootingStar()
    if not S.shootingStar then return end
    local nightMul = SKY.hasHullPerk("night_owl") and 1.5 or 1.0
    local rew = math.floor((120 + getPassivePerSec() * 3.5) * nightMul * getPrestigeMul())
    S.cash = S.cash + rew; S.tipProfit = S.tipProfit + rew
    S.shootingStar = nil
    setNotice("★ 对流星许愿成功! 幸运星尘落入账户 +" .. fmtMoney(rew), colors.yellow, 3.8)
    playSfx("gold")
end

function SKY.drinkEspresso()
    local cost = 30
    if S.cash < cost then setNotice("现金不足 $30，煮不了浓缩咖啡", colors.brown, 2.0); return end
    S.cash = S.cash - cost
    S.cat.mood = clamp(S.cat.mood + 8, 0, 100)
    local bonus = math.floor((55 + getPassivePerSec() * 1.5) * getPrestigeMul())
    S.cash = S.cash + bonus; S.tipProfit = S.tipProfit + (bonus - cost)
    setNotice("喝了杯现磨意式浓缩，神清气爽 · 顺手灵感变现 +" .. fmtMoney(bonus), colors.orange, 3.0)
    playSfx("profit")
end

function SKY.pourCocktail()
    local cost = 45
    if S.cash < cost then setNotice("现金不足 $45，调不了星港特调", colors.brown, 2.0); return end
    S.cash = S.cash - cost
    local names = { "极光金汤力", "琥珀威士忌酸", "云海蓝柑莫吉托", "星尘马天尼" }
    local pick = names[math.random(1, #names)]
    local tip = math.floor((75 + getPassivePerSec() * 2.0) * getPrestigeMul())
    S.cash = S.cash + tip; S.tipProfit = S.tipProfit + (tip - cost)
    setNotice("在观星酒馆调了一杯 [" .. pick .. "] · 酒客喝彩打赏 +" .. fmtMoney(tip), colors.cyan, 3.2)
    playSfx("gold")
end

function SKY.updateCabin(dt, stagePW, stagePH)
    -- 0. 第一人称真实开船/开飞机物理 (航向罗盘 / 左右滚转 / 空速 / 3D展台自转)
    local thrSpd = ({ 0.35, 1.0, 1.85 })[S.throttle or 2] or 1.0
    local steer = S.helmSteer or 0
    S.helmRoll = (S.helmRoll or 0) + (steer * 1.0 - (S.helmRoll or 0)) * math.min(1, dt * 4.5)
    S.heading = ((S.heading or 45) + steer * 28 * dt) % 360
    local hDef = SKY.HULLS[S.flagship.hullIdx or 1] or SKY.HULLS[1]
    S.airspeed = math.floor(42 * (hDef.speed or 1.0) * thrSpd + math.sin(S.simTime * 2.1) * 3)
    if not S.ttPaused then
        S.ttYaw = ((S.ttYaw or 0.45) + dt * 0.65) % (math.pi * 2)
    end

    -- 0. 电能驾驶室遥测 (高度、航向、电弧核心电量、流星)
    local thr = S.throttle or 2
    S.heading = ((S.heading or 42) + (thr - 1) * 1.8 * dt) % 360
    local tgtAlt = (thr == 1) and 980 or ((thr == 2) and 1280 or 1860)
    S.alt = (S.alt or 1280) + (tgtAlt - (S.alt or 1280)) * math.min(1, dt * 1.5)
    S.battery = clamp((S.battery or 96) + ((thr == 3) and -0.35 or 0.45) * dt, 35, 100)

    if S.shootingStar then
        S.shootingStar.x = S.shootingStar.x + 38 * dt
        S.shootingStar.y = S.shootingStar.y + 14 * dt
        S.shootingStar.life = S.shootingStar.life - dt
        if S.shootingStar.life <= 0 then S.shootingStar = nil end
    elseif SKY.getEffectiveSky() ~= "blue" and math.random() < 0.0035 then
        S.shootingStar = { x = math.random(12, 60), y = math.random(2, 8), life = 2.6 }
    end

    -- 1. 机械橘猫自主巡逻、打盹与叼金币
    local c = S.cat
    if c then
        c.mood = math.max(15, c.mood - 0.18 * dt)
        if c.sleepLeft > 0 then
            c.sleepLeft = c.sleepLeft - dt
            if c.sleepLeft <= 0 then c.status = "伸了个懒腰，在起居室窗边踱步" end
        else
            c.x = c.x + 8.5 * c.dir * dt
            if c.x > 74 then c.dir = -1 elseif c.x < 16 then c.dir = 1 end
            if math.random() < 0.004 then c.sleepLeft = 6.5; c.status = "蜷在地毯暖光里打盹 Zzz..." end
        end
        if c.mood >= 75 then
            c.giftAcc = (c.giftAcc or 0) + dt
            if c.giftAcc >= 22.0 then
                c.giftAcc = 0
                local gift = math.floor((35 + getPassivePerSec() * 1.8) * getPrestigeMul())
                S.cash = S.cash + gift; S.tipProfit = S.tipProfit + gift
                c.status = "从沙发底下叼来一枚闪亮金币 +" .. fmtMoney(gift) .. "!"
            end
        end
    end

    -- 2. 屋顶星界温室植物生长
    local arkBoost = SKY.hasHullPerk("bio_dome") and 2.0 or 1.0
    for i = 1, 4 do
        local g = S.garden[i]
        if g and g.plantIdx > 0 and g.prog < 1.0 then
            local def = SKY.PLANTS[g.plantIdx]
            local wBoost = (SKY.getEffectiveSky() == "aurora") and 1.35 or 1.0
            g.prog = clamp(g.prog + (dt / def.grow) * wBoost * arkBoost, 0, 1.0)
        end
    end

    -- 3. 船长小酒馆 NPC 访客轮换
    local tv = S.tavern
    if tv then
        tv.left = tv.left - dt
        if tv.left <= 0 then
            tv.guestIdx = math.random(1, #SKY.TAVERN_GUESTS)
            tv.served = false; tv.left = 45.0
        end
    end

    -- 4. 亚像素烟花升空与星雨炸裂
    for i = #S.fireworks, 1, -1 do
        local fw = S.fireworks[i]
        fw.y = fw.y + fw.vy * dt
        S.fwSparks[#S.fwSparks + 1] = { x = fw.x, y = fw.y + 1, vx = 0, vy = 4, life = 0.25, col = colors.orange }
        if fw.y <= fw.targetY then
            for _ = 1, 18 do
                local ang = math.random() * math.pi * 2
                local spd = 8 + math.random() * 16
                S.fwSparks[#S.fwSparks + 1] = { x = fw.x, y = fw.y, vx = math.cos(ang) * spd, vy = math.sin(ang) * spd * 0.75, life = 0.85 + math.random() * 0.4, col = fw.col }
            end
            if speaker and S.hwSound then pcall(speaker.playNote, "basedrum", 2.40, 4) end
            table.remove(S.fireworks, i)
        end
    end
    for i = #S.fwSparks, 1, -1 do
        local sp = S.fwSparks[i]
        sp.x = sp.x + sp.vx * dt; sp.y = sp.y + sp.vy * dt; sp.vy = sp.vy + 14 * dt; sp.life = sp.life - dt
        if sp.life <= 0 then table.remove(S.fwSparks, i) end
    end
    -- 4a. 大地图航线飞行、随机海盗事件 & 幸运大转盘动画
    if S.worldMap and S.worldMap.dstNode then
        local wm = S.worldMap
        if not wm.enc then
            wm.prog = wm.prog + dt / math.max(1, wm.totalTime)
            -- 航行中 30%~70% 区间可能随机触发路遇事件!
            if wm.prog > 0.30 and wm.prog < 0.72 and math.random() < 0.012 then
                local storyEv = (math.random() < 0.38 and SKY.pickStoryEncounter) and SKY.pickStoryEncounter() or nil
                local roll = math.random()
                if storyEv then
                    wm.enc = storyEv
                    setNotice("✦ 航途偶遇【" .. storyEv.speaker .. "】· 请在[航图]做出抉择", colors.yellow, 4.0); playSfx("tick")
                elseif roll < 0.36 then
                    local hasTurret = (SKY.getPortBuildLv(wm.curNode, "turret") >= 1) or (SKY.getPortBuildLv(wm.dstNode, "turret") >= 1)
                    if hasTurret then
                        local bnt = math.random(45, 95)
                        S.cash = S.cash + bnt
                        setNotice("🛡 防空护航塔远程激光击退空盗! 缴获赏金 +" .. fmtMoney(bnt), colors.cyan, 3.8); playSfx("gold")
                    elseif SKY.hasHullPerk("deterrence") and math.random() < 0.50 then
                        local trib = math.random(55, 110)
                        S.cash = S.cash + trib
                        setNotice("★ [护航威慑] 空盗见苍鹰驱逐艇望风而逃，丢下贡金 +" .. fmtMoney(trib), colors.yellow, 3.8); playSfx("gold")
                    else
                        wm.enc = { kind = "pirate", speaker = "红胡子海盗", dialog = "「小子，把货舱打开！要么挨我一炮，要么留下买路钱！」", toll = math.random(28, 65) }
                        setNotice("⚠ 航线遭遇红胡子海盗! 请在[地图]对话抉择", colors.red, 4.0); playSfx("alert")
                    end
                elseif roll < 0.58 then
                    wm.enc = { kind = "hitchhiker", speaker = "云海旅人", dialog = "「船长行行好！我迷路了，顺路捎我一程，下站付你丰厚路费！」" }
                    setNotice("路遇云海旅人招手 · 请在[地图]对话抉择", colors.cyan, 3.5); playSfx("tick")
                elseif roll < 0.78 then
                    wm.enc = { kind = "derelict", speaker = "破损电台", dialog = "「滋滋…发现一艘失事废艇残骸，里面飘着油桶和零件，敢打捞吗？」" }
                    setNotice("发现漂浮废艇残骸 · 请在[地图]对话抉择", colors.yellow, 3.5); playSfx("tick")
                elseif roll < 0.92 then
                    wm.enc = { kind = "storm", speaker = "高空气象警报", dialog = "「前方云墙电闪雷鸣！凭速度硬冲省油，或者绕道避险？」" }
                    setNotice("前方突发雷暴云墙 · 请在[地图]对话抉择", colors.orange, 3.5); playSfx("alert")
                elseif roll < 0.95 then
                    wm.prog = math.min(0.95, wm.prog + 0.22)
                    setNotice("顺风气流! 飞行速度瞬间提速!", colors.cyan, 2.6); playSfx("tick")
                else
                    if SKY.hasGadget and SKY.hasGadget("lightning_kite") then
                        wm.prog = math.min(0.96, wm.prog + 0.08)
                        setNotice("⚡ [避雷风筝] 借湍流稳态滑翔 · 免伤且航程 +8%!", colors.lime, 2.6); playSfx("tick")
                    else
                        local w = math.random(3, 7)
                        S.shipSys.hullHP = math.max(5, (S.shipSys.hullHP or 100) - w)
                        setNotice("遭遇轻度高空湍流 · 机身耐久 -" .. w .. "%", colors.orange, 2.4)
                    end
                end
            end
            if wm.prog >= 1.0 then
                local dst = SKY.MAP_NODES[wm.dstNode]
                local dstBiome = SKY.getBiome(dst.x, dst.y)
                wm.curNode = wm.dstNode; wm.dstNode = nil; wm.prog = 0; wm.enc = nil; SKY.refreshStationTavern()
                if S.story and S.story.debtReturn and S.story.debtReturn > 0 then
                    local ret = S.story.debtReturn; S.story.debtReturn = nil
                    S.cash = S.cash + ret
                    setNotice("✉ 伊芙琳兑现承诺! 港口电汇汇入 +" .. fmtMoney(ret), colors.lime, 4.2); playSfx("gold")
                end
                if wm.curNode == (SKY.HORIZON_NODE or 80) and SKY.triggerHorizonEnding then
                    SKY.triggerHorizonEnding()
                end
                if S.passengers and #S.passengers > 0 then
                    local kept, paid, dropNames = {}, 0, {}
                    local paxMul = SKY.hasHullPerk("orient_lux") and 2.2 or (SKY.hasHullPerk("vip_liner") and 1.8 or 1.0)
                    for _, ps in ipairs(S.passengers) do
                        if not ps.dstId or ps.dstId == dst.id then
                            paid = paid + math.floor((ps.fare or 90) * paxMul)
                            dropNames[#dropNames + 1] = ps.name or "乘客"
                        else
                            kept[#kept + 1] = ps
                        end
                    end
                    S.passengers = kept
                    if paid > 0 then
                        S.cash = S.cash + paid
                        setNotice(string.format("搭客 %s 抵达目的地下机! 结算路费 +%s", table.concat(dropNames, "/"), fmtMoney(paid)), colors.yellow, 3.8)
                    end
                end
                local _, maxF, _, _, _, wearMul = SKY.getShipStats()
                local isAmphSafe = SKY.hasHullPerk("amphibious") and (dst.envType == "sea" or dstBiome == "coast" or dstBiome == "swamp")
                local baseWearH = isAmphSafe and 0 or math.max(1, math.floor(4 * wearMul + 0.5))
                local baseWearE = isAmphSafe and 0 or math.max(1, math.floor(4.5 * wearMul + 0.5))
                local repBonus = (SKY.hasPassengerTrait("autoRep") and 4 or 0) + (SKY.hasHullPerk("bio_dome") and 8 or 0)
                local ghLv = SKY.getPortBuildLv(dst.id, "greenhouse")
                if ghLv > 0 then
                    repBonus = repBonus + ghLv * 10
                    if S.debuffs then S.debuffs.tired = nil end
                end
                S.shipSys.hullHP = math.max(5, math.min(100, (S.shipSys.hullHP or 100) - baseWearH + repBonus))
                S.shipSys.engHP  = math.max(5, math.min(100, (S.shipSys.engHP  or 100) - baseWearE + repBonus))
                local depLv = SKY.getPortBuildLv(dst.id, "depot")
                if depLv >= 3 then
                    S.shipSys.fuel = math.min(maxF, (S.shipSys.fuel or 0) + math.ceil(maxF * 0.35))
                end
                local turLv = SKY.getPortBuildLv(dst.id, "turret")
                if turLv > 0 then
                    S.ammo = math.min(60, ((S.ammo ~= nil) and S.ammo or 12) + turLv * 4)
                end
                if wm.cargo and wm.cargo.tons > 0 then
                    local arbHit = (wm.cargo.demandBiome and wm.cargo.demandBiome == dstBiome)
                    local arbMul = arbHit and ((wm.cargo.demandMul or 2.0) + (SKY.hasHullPerk("transocean") and 0.30 or 0)) or 1.0
                    local smugMul = SKY.hasPassengerTrait("trade") and 1.20 or 1.0
                    local monMul = 1.0 + SKY.getPortBuildLv(dst.id, "monument") * 0.20
                    local hullTradeMul = 1.0
                    if isAmphSafe then hullTradeMul = hullTradeMul * 1.18 end
                    if SKY.hasHullPerk("orient_lux") then hullTradeMul = hullTradeMul * 1.15 end
                    if SKY.hasHullPerk("sovereign") then hullTradeMul = hullTradeMul * 1.25 end
                    local pay = math.floor(wm.cargo.value * dst.sellMul * arbMul * smugMul * monMul * hullTradeMul * ((S.assets and S.assets.skyport) and 1.1 or 1.0) * getPrestigeMul())
                    local gName = wm.cargo.name
                    wm.cargo = { tons = 0, name = "", value = 0 }
                    S.cash = S.cash + pay; S.expProfit = (S.expProfit or 0) + pay
                    local arbTxt = arbHit and string.format("【跨洲暴利%.2fx!】", arbMul) or ""
                    setNotice(string.format("抵达 [%s]! %s售出 [%s] 入账 +%s", dst.name, arbTxt, gName, fmtMoney(pay)), colors.lime, 4.2)
                    playSfx("gold")
                else
                    local perkTag = (depLv >= 3 and " · 油库自动补油" or "") .. (ghLv > 0 and " · 生态园自修" or "")
                    setNotice("安全抵达 [" .. dst.name .. "]" .. perkTag, colors.cyan, 2.8)
                    playSfx("profit")
                end
            end
        end
    end
    if S.wheel and S.wheel.spinning then
        local w = S.wheel
        w.timer = w.timer - dt
        w.speed = math.max(2.0, w.speed * (1 - dt * 1.1))
        w.angle = (w.angle + w.speed * dt) % #SKY.WHEEL_PRIZES
        if w.timer <= 0 then
            w.spinning = false; w.angle = w.targetIdx - 1
            local pz = SKY.WHEEL_PRIZES[w.targetIdx]
            if pz.id == "radar" then
                local curLv = S.upgrades.radar or 0
                if curLv < 3 then
                    S.upgrades.radar = curLv + 1
                    w.lastPrize = "★ 欧皇爆发! 抽出 [事件雷达] 升至 Lv." .. (curLv + 1) .. "!"
                    SKY.launchFireworks(6)
                else
                    S.cash = S.cash + 450
                    w.lastPrize = "★ 事件雷达已满级! 自动折现 +$450!"
                end
                playSfx("gold")
            elseif pz.id == "cash_l" then S.cash = S.cash + 280; w.lastPrize = "抽中头奖现金 +$280!"; playSfx("gold")
            elseif pz.id == "cash_m" then S.cash = S.cash + 150; w.lastPrize = "抽中红包现金 +$150!"; playSfx("profit")
            elseif pz.id == "cash_s" then S.cash = S.cash + 90;  w.lastPrize = "抽中现金小奖 +$90!"; playSfx("profit")
            elseif pz.id == "fuel"   then
                local _, mF = SKY.getShipStats()
                S.shipSys.fuel = math.min(mF, (S.shipSys.fuel or 0) + 40)
                w.lastPrize = "抽中航空燃油包 +40 油!"; playSfx("tick")
            elseif pz.id == "repair" then
                S.shipSys.hullHP = 100; S.shipSys.engHP = 100
                w.lastPrize = "抽中免费大修! 机身/引擎 100%!"; playSfx("profit")
            elseif pz.id == "bot" then
                if not SKY.isBotUnlocked() then
                    S.botUnlocked = true
                    w.lastPrize = "★★ 传说大奖!! 爆出【自动交易机器人】!!"
                    SKY.launchFireworks(8)
                else
                    S.cash = S.cash + 600
                    w.lastPrize = "★ 自动机器人已解锁! 自动折现 +$600!"
                end
                playSfx("gold")
            else
                w.lastPrize = "差一点点就中大奖啦，再接再厉!"; playSfx("tick")
            end
            setNotice("大转盘开奖: " .. w.lastPrize, colors.yellow, 4.0)
        end
    end
    -- 4a0. 云海赌场【飞艇爆点 CRASH】实时倍率飙升与突发坠毁!
    if S.casino and S.casino.crash and S.casino.crash.active then
        local cr = S.casino.crash
        cr.t = cr.t + dt
        cr.mult = math.floor((1.0 + cr.t * 0.38 + (cr.t ^ 2) * 0.22) * 100) / 100
        if #cr.pts == 0 or (cr.t - cr.lastPtT) >= 0.12 then
            cr.lastPtT = cr.t
            cr.pts[#cr.pts + 1] = cr.mult
            if #cr.pts > 42 then table.remove(cr.pts, 1) end
        end
        if cr.mult >= cr.crashAt then
            cr.active = false
            cr.busted = true
            cr.mult = cr.crashAt
            cr.msg = string.format("💥 BOOM!! 在 %.2fx 瞬间炸毁!! 亏光 %s!", cr.crashAt, fmtMoney(cr.bet))
            S.casino.streak = 0
            setNotice(cr.msg, colors.red, 3.5); playSfx("err")
        end
    end
    -- 4a1. 云海赌场老虎机滚动开奖
    if S.slot and S.slot.spinning then
        local sl = S.slot
        sl.timer = sl.timer - dt
        local syms = { "7", "★", "♦", "♣", "♠" }
        sl.reels = { syms[math.random(1, 5)], syms[math.random(1, 5)], syms[math.random(1, 5)] }
        if sl.timer <= 0 then
            sl.spinning = false
            local r = math.random()
            local bet = sl.bet or 50
            if r < 0.045 then
                sl.reels = { "★", "★", "★" }
                if not SKY.isBotUnlocked() then
                    S.botUnlocked = true
                    sl.msg = "★★ 三星传说大奖!! 解锁【自动交易机器人】!!"
                    SKY.launchFireworks(8)
                else
                    S.cash = S.cash + bet * 8
                    sl.msg = "★★ 三星头奖! 爆赢 +" .. fmtMoney(bet * 8) .. "!"
                end
                playSfx("gold")
            elseif r < 0.14 then
                sl.reels = { "7", "7", "7" }
                local win = bet * 4; S.cash = S.cash + win
                sl.msg = "★ 三个7! 赢得 +" .. fmtMoney(win) .. "!"; playSfx("gold")
            elseif r < 0.45 then
                sl.reels = { "♦", "♦", "♣" }
                local win = math.floor(bet * 1.8); S.cash = S.cash + win
                sl.msg = "双星小奖! 返还 +" .. fmtMoney(win); playSfx("profit")
            else
                sl.reels = { "♣", "♦", "♠" }
                sl.msg = "未中奖，再拉一次试试手气!"; playSfx("err")
            end
            setNotice("老虎机: " .. sl.msg, colors.pink, 3.2)
        end
    end
    -- 4a2. 浮空耕地自动生长
    if S.assets and S.assets.farmland and (S.farmProg or 0) < 1.0 then
        S.farmProg = math.min(1.0, (S.farmProg or 0) + dt / 40.0)
    end
    -- 4b. 飞艇/飞机货运远征倒计时与巡航微量耗油
    if S.shipSys then
        local ss = S.shipSys
        local _, maxFuel, _, _, burnMul = SKY.getShipStats()
        if (ss.fuel or 0) > 0 and (S.throttle or 2) >= 2 then
            ss.fuel = math.max(0, ss.fuel - (0.04 * (S.throttle - 1) * burnMul) * dt)
        end
        if ss.job then
            ss.job.left = ss.job.left - dt
            if ss.job.left <= 0 then
                local j = ss.job; ss.job = nil
                S.cash = S.cash + j.pay; S.expProfit = (S.expProfit or 0) + j.pay
                ss.hullHP = math.max(5, (ss.hullHP or 100) - j.wear); ss.engHP = math.max(5, (ss.engHP or 100) - math.ceil(j.wear * 1.15))
                SKY.refreshCargoJobs()
                setNotice(string.format("货运远征抵达! [%s] 结算 +%s · 船体磨损 -%d%%", j.name, fmtMoney(j.pay), j.wear), colors.lime, 4.2)
                playSfx("gold")
            end
        end
    end
    -- 5. 买船五彩斑斓礼花纸屑与庆祝倒计时
    if (S.celebrateLeft or 0) > 0 then S.celebrateLeft = math.max(0, S.celebrateLeft - dt) end
    if (S.recoilLeft or 0) > 0 then S.recoilLeft = math.max(0, S.recoilLeft - dt) end
    S.confetti = S.confetti or {}
    for i = #S.confetti, 1, -1 do
        local cf = S.confetti[i]
        cf.x = cf.x + cf.vx * dt; cf.y = cf.y + cf.vy * dt; cf.vy = cf.vy + 22 * dt; cf.life = cf.life - dt
        if cf.life <= 0 then table.remove(S.confetti, i) end
    end
    S.cannonFX = S.cannonFX or {}
    for i = #S.cannonFX, 1, -1 do
        local fx = S.cannonFX[i]
        fx.x = fx.x + fx.vx * dt; fx.y = fx.y + fx.vy * dt; fx.life = fx.life - dt
        if fx.life <= 0 then table.remove(S.cannonFX, i) end
    end
end

function SKY.hasHullPerk(perkId, hullIdx)
    local h = SKY.HULLS[hullIdx or (S.flagship and S.flagship.hullIdx) or 1]
    return (h ~= nil and h.perkId == perkId)
end

-- ============================================================
-- [实地港口拿地建造引擎 (80港可建 6 类 Lv1~3 可视化建筑)]
-- ============================================================
function SKY.getPortMaxSlots(node)
    if not node then return 2 end
    if node.tier == "city" then return 6
    elseif node.id == 1 then return 5
    elseif node.tier == "town" then return 4
    else return 2 end
end

function SKY.canPortBuild(node, bDef)
    if not node or not bDef then return false end
    if bDef.cityOnly and node.tier ~= "city" and node.id ~= 1 then return false end
    return true
end

function SKY.getPortBuildLv(nodeId, bId)
    if not S.portBuilds or not nodeId then return 0 end
    local pb = S.portBuilds[nodeId]
    return (pb and pb[bId]) or 0
end

function SKY.getPortBuildCount(nodeId)
    if not S.portBuilds or not S.portBuilds[nodeId] then return 0, 0 end
    local kinds, totLv = 0, 0
    for _, b in ipairs(SKY.PORT_BUILDINGS or {}) do
        local lv = S.portBuilds[nodeId][b.id] or 0
        if lv > 0 then kinds = kinds + 1; totLv = totLv + lv end
    end
    return kinds, totLv
end

function SKY.getPortBuildCost(bDef, curLv)
    local disc = (S.assets and S.assets.shipyard) and 0.90 or 1.0
    local _, bldsCnt = SKY.getBuiltPortCount()
    -- 帝国扩张地价温和递增 (+8%/座, 封顶2.5x), 防止低价无限平铺1级建筑滚雪球
    local landTax = math.min(2.5, 1.0 + (bldsCnt or 0) * 0.08)
    return math.floor(bDef.baseCost * (bDef.mul ^ (curLv or 0)) * landTax * disc)
end

function SKY.getPortNodePassive(nodeId)
    if not S.portBuilds or not S.portBuilds[nodeId] then return 0 end
    local node = SKY.MAP_NODES[nodeId]
    if not node then return 0 end
    local pb = S.portBuilds[nodeId]
    local bId = SKY.getBiome(node.x, node.y)
    local sum = 0
    for _, b in ipairs(SKY.PORT_BUILDINGS or {}) do
        local lv = pb[b.id] or 0
        if lv > 0 then
            local mul = 1.0
            if b.id == "depot" and node.role == "fuel" then mul = 1.5
            elseif b.id == "workshop" and (node.role == "trade_port" or node.role == "farmland") then mul = 1.4
            elseif b.id == "greenhouse" and (node.role == "farmland" or bId == "rainforest" or bId == "grass") then mul = 1.4 end
            sum = sum + b.passive * lv * mul
        end
    end
    if SKY.hasHullPerk("sovereign") then sum = sum * 1.30 end
    return sum
end

function SKY.getBuiltPortCount()
    if not S.portBuilds then return 0, 0, 0, 0 end
    local ports, blds, totLvs, monLvs = 0, 0, 0, 0
    for nid, pb in pairs(S.portBuilds) do
        local k, l = SKY.getPortBuildCount(nid)
        if k > 0 then
            ports = ports + 1
            blds = blds + k
            totLvs = totLvs + l
            monLvs = monLvs + (pb.monument or 0)
        end
    end
    return ports, blds, totLvs, monLvs
end

function SKY.getTotalPortPassive()
    if not S.portBuilds then return 0 end
    local tot = 0
    for nid, _ in pairs(S.portBuilds) do
        tot = tot + SKY.getPortNodePassive(nid)
    end
    return tot
end

function SKY.buildPortStruct(bId, targetNodeId)
    local wm = S.worldMap
    local isRemote = (targetNodeId ~= nil and (not wm or targetNodeId ~= wm.curNode))
    if not isRemote and wm and wm.dstNode then
        setNotice("航行中无法实地施工，请靠港后建造!", colors.yellow, 2.2); playSfx("err"); return
    end
    if isRemote and not (S.assets and S.assets.logistics) then
        setNotice("远程施工需拥有集团特许【货运物流塔】!", colors.yellow, 2.6); playSfx("err"); return
    end
    local nid = targetNodeId or (wm and wm.curNode) or 1
    local node = SKY.MAP_NODES[nid]
    local bDef
    for _, b in ipairs(SKY.PORT_BUILDINGS or {}) do if b.id == bId then bDef = b; break end end
    if not node or not bDef then return end
    if not SKY.canPortBuild(node, bDef) then
        setNotice("[" .. bDef.name .. "] 仅限大城市或青草起步镇建造!", colors.red, 2.6); playSfx("err"); return
    end
    S.portBuilds = S.portBuilds or {}
    S.portBuilds[nid] = S.portBuilds[nid] or {}
    local curLv = S.portBuilds[nid][bId] or 0
    if curLv >= bDef.maxLv then
        setNotice("[" .. node.short .. "·" .. bDef.name .. "] 已达满级 Lv." .. bDef.maxLv .. "!", colors.yellow, 2.2); return
    end
    local builtKinds = SKY.getPortBuildCount(nid)
    local maxSlots = SKY.getPortMaxSlots(node)
    if curLv == 0 and builtKinds >= maxSlots then
        setNotice(string.format("[%s] 地块已满 (%d/%d座)! 请升级已有建筑或去大城市开发", node.short, builtKinds, maxSlots), colors.red, 3.0); playSfx("err"); return
    end
    local cost = SKY.getPortBuildCost(bDef, curLv)
    if S.cash < cost then
        setNotice("资金不足 · 建造/升级 [" .. bDef.name .. "] 需 " .. fmtMoney(cost), colors.red, 2.4); playSfx("err"); return
    end
    S.cash = S.cash - cost
    S.portBuilds[nid][bId] = curLv + 1
    if not isRemote and S.shipSys then
        local _, maxF = SKY.getShipStats()
        if bId == "depot" then S.shipSys.fuel = math.min(maxF, (S.shipSys.fuel or 0) + 25)
        elseif bId == "greenhouse" then
            S.shipSys.hullHP = math.min(100, (S.shipSys.hullHP or 100) + 15)
            S.shipSys.engHP  = math.min(100, (S.shipSys.engHP  or 100) + 15)
        end
    end
    SKY.launchFireworks(5)
    setNotice(string.format("★ 竣工! [%s] %s 升至 Lv.%d · 本港产出 +%s/s!", node.short, bDef.name, curLv + 1, fmtMoney(SKY.getPortNodePassive(nid))), colors.yellow, 3.8)
    playSfx("gold")
    SKY.saveGame()
end

function SKY.getShipStats(hullIdx)
    local h = SKY.HULLS[hullIdx or (S.flagship and S.flagship.hullIdx) or 1] or SKY.HULLS[1]
    local u = (S.shipSys and S.shipSys.upg) or { engine = 0, tank = 0, cargo = 0, armor = 0 }
    local maxFuel  = (h.fuelMax or 60) + (u.tank or 0) * 32
    local maxCargo = (h.cargo or 4) + (u.cargo or 0) * 5
    local spdMul   = (h.speed or 1.0) * (1 + (u.engine or 0) * 0.12)
    local burnMul  = (h.burn or 1.0) * math.max(0.48, 1 - (u.engine or 0) * 0.07)
    local wearMul  = math.max(0.25, 1 - (u.armor or 0) * 0.13)
    local cannons  = h.cannons or 0
    -- 载具专属特性修正
    if h.perkId == "thermal" then burnMul = burnMul * 0.82
    elseif h.perkId == "transocean" then burnMul = burnMul * 0.80
    elseif h.perkId == "cushion" then wearMul = wearMul * 0.50 end
    -- 叠加已装备的改装配件加成
    if S.parts then
        for _, pId in pairs(S.parts) do
            for _, p in ipairs(SKY.PARTS) do
                if p.id == pId then
                    if p.spd then spdMul = spdMul * (1 + p.spd) end
                    if p.burn then burnMul = math.max(0.40, burnMul + p.burn) end
                    if p.armor then wearMul = math.max(0.20, wearMul * (1 - p.armor)) end
                    if p.fuel then maxFuel = maxFuel + p.fuel end
                    if p.cargo then maxCargo = maxCargo + p.cargo end
                    if p.cannon then cannons = cannons + p.cannon end
                end
            end
        end
    end
    -- 叠加在船船员加成
    if S.crew then
        for _, cr in ipairs(S.crew) do
            if cr.kind == "speed" then spdMul = spdMul * 1.12 end
            if cr.kind == "armor" then wearMul = math.max(0.20, wearMul * 0.88) end
            if cr.kind == "cannon" then cannons = cannons + 1 end
        end
    end
    -- 负面状态 (Debuff) 惩罚：需用背包物品解除!
    if S.debuffs then
        if S.debuffs.tired then spdMul = spdMul * 0.85 end
        if S.debuffs.headache then burnMul = burnMul * 1.15 end
    end
    return h, maxFuel, maxCargo, spdMul, burnMul, wearMul, cannons
end

function SKY.getShipPrice(idx)
    local h = SKY.HULLS[idx]; if not h then return 0 end
    local disc = (S.assets and S.assets.shipyard) and 0.85 or 1.0
    return math.floor(h.price * disc)
end

function SKY.getFuelUnitCost()
    local base = (S.assets and S.assets.refinery) and 0.78 or 1.20
    local curN = S.worldMap and SKY.MAP_NODES[S.worldMap.curNode]
    if curN and curN.role == "fuel" then base = base * 0.70 end
    if curN then
        local depLv = SKY.getPortBuildLv(curN.id, "depot")
        if depLv >= 3 then return 0
        elseif depLv == 2 then base = base * 0.25
        elseif depLv == 1 then base = base * 0.50 end
    end
    return base
end

function SKY.getRepairCost()
    local ss = S.shipSys or { hullHP = 100, engHP = 100 }
    local needH = math.max(0, 100 - (ss.hullHP or 100))
    local needE = math.max(0, 100 - (ss.engHP or 100))
    if needH + needE < 1 then return 0 end
    local mul = (S.assets and S.assets.shipyard) and 0.60 or 1.0
    return math.max(5, math.ceil((needH * 1.0 + needE * 1.1) * mul))
end

function SKY.getConditionText()
    local ss = S.shipSys or { hullHP = 100, engHP = 100 }
    local m = math.min(ss.hullHP or 100, ss.engHP or 100)
    if m >= 80 then return "机况极佳", colors.lime
    elseif m >= 50 then return "轻微磨损", colors.yellow
    elseif m >= 25 then return "引擎积碳(油耗+30%)", colors.orange
    else return "故障停飞!需检修", colors.red end
end

function SKY.refuelShip()
    local ss = S.shipSys; if not ss then return end
    local _, maxFuel = SKY.getShipStats()
    local need = math.max(0, maxFuel - (ss.fuel or 0))
    if need < 1 then setNotice("油箱已满，无需加油", colors.cyan, 1.8); return end
    local uCost = SKY.getFuelUnitCost()
    if uCost <= 0 then
        ss.fuel = maxFuel
        setNotice("★ 自建 Lv.3 储油库免费秒加满油!", colors.lime, 2.6)
        playSfx("profit"); return
    end
    local cost = math.max(4, math.ceil(need * uCost))
    if S.cash < cost then
        local canBuy = math.floor(S.cash / uCost)
        if canBuy < 2 then setNotice("资金不足以支付油费 (需 " .. fmtMoney(cost) .. ")", colors.red, 2.2); playSfx("err"); return end
        local partCost = math.ceil(canBuy * uCost)
        S.cash = S.cash - partCost; ss.fuel = math.min(maxFuel, ss.fuel + canBuy)
        setNotice("部分加油 +" .. canBuy .. " 燃油 (油费 " .. fmtMoney(partCost) .. ")", colors.yellow, 2.4)
    else
        S.cash = S.cash - cost; ss.fuel = maxFuel
        setNotice("已加满航空燃油! 支出油费 " .. fmtMoney(cost) .. ((S.assets and S.assets.refinery) and " (炼油厂65折)" or ""), colors.lime, 2.4)
    end
    playSfx("tick")
end

function SKY.repairShip()
    local ss = S.shipSys; if not ss then return end
    local cost = SKY.getRepairCost()
    if cost <= 0 then setNotice("机身与引擎状态完好 (100%)，无需检修", colors.lime, 1.8); return end
    if S.cash < cost then
        setNotice("机务检修费不足 (机身+引擎全修需 " .. fmtMoney(cost) .. ")", colors.red, 2.4); playSfx("err"); return
    end
    S.cash = S.cash - cost; ss.hullHP = 100; ss.engHP = 100
    setNotice("机务大修完成! 机身与引擎恢复 100% (花费 " .. fmtMoney(cost) .. ")", colors.cyan, 2.6)
    playSfx("profit")
end

function SKY.buyAsset(aId)
    S.assets = S.assets or {}
    local def
    for _, a in ipairs(SKY.ASSETS) do if a.id == aId then def = a; break end end
    if not def then return end
    if S.assets[aId] then setNotice("你已拥有 [" .. def.name .. "]，正在持续产生收益", colors.lime, 2.2); return end
    if S.cash < def.price then
        setNotice("资金不足 · 收购 [" .. def.name .. "] 还差 " .. fmtMoney(def.price - S.cash), colors.red, 2.6); playSfx("err"); return
    end
    S.cash = S.cash - def.price
    S.assets[aId] = true
    SKY.launchFireworks(6)
    setNotice("★ 成功收购资产 [" .. def.name .. "]! " .. def.desc, colors.yellow, 4.2)
    playSfx("gold")
    SKY.saveGame()
end

function SKY.buyShipUpgrade(uId)
    local ss = S.shipSys; if not ss then return end
    local def
    for _, u in ipairs(SKY.SHIP_UPGS) do if u.id == uId then def = u; break end end
    if not def then return end
    local lv = ss.upg[uId] or 0
    if lv >= def.max then setNotice(def.name .. " 已升至满级!", colors.yellow, 2.0); return end
    local cost = math.floor(def.base * (def.mul ^ lv))
    if S.cash < cost then setNotice("资金不足 · 升级 " .. def.name .. " 需 " .. fmtMoney(cost), colors.red, 2.4); playSfx("err"); return end
    S.cash = S.cash - cost
    ss.upg[uId] = lv + 1
    if uId == "tank" then ss.fuel = ss.fuel + 32 end
    setNotice("座驾升级成功! [" .. def.name .. "] Lv." .. (lv + 1) .. " (" .. def.desc .. ")", colors.lime, 3.0)
    playSfx("gold")
    SKY.saveGame()
end

function SKY.refreshCargoJobs()
    local ss = S.shipSys; if not ss then return end
    local _, _, maxCargo = SKY.getShipStats()
    local pool = {}
    for i, j in ipairs(SKY.CARGO_POOL) do
        if j.tons <= maxCargo + 6 then pool[#pool + 1] = i end
    end
    if #pool < 3 then pool = { 1, 2, 3 } end
    ss.jobs = {
        pool[math.random(1, #pool)],
        pool[math.random(1, #pool)],
        pool[math.random(1, #pool)],
    }
    if ss.jobs[2] == ss.jobs[1] then ss.jobs[2] = pool[(math.random(1, #pool))] end
end

function SKY.startCargoJob(slot)
    local ss = S.shipSys; if not ss then return end
    if ss.job then setNotice("当前正在远征运货中，请等待返航!", colors.yellow, 2.2); return end
    local jIdx = (ss.jobs and ss.jobs[slot]) or slot
    local def = SKY.CARGO_POOL[jIdx]
    if not def then return end
    local h, maxFuel, maxCargo, spdMul, burnMul, wearMul = SKY.getShipStats()
    local engPenalty = ((ss.engHP or 100) < 35) and 1.30 or 1.0
    local spdPenalty = ((ss.engHP or 100) < 35) and 0.75 or 1.0
    local airBonus   = (S.assets and S.assets.airstrip) and 0.90 or 1.0
    local needFuel = math.max(4, math.ceil(def.fuel * burnMul * engPenalty))
    if (ss.hullHP or 100) < 20 or (ss.engHP or 100) < 20 then
        setNotice("机身或引擎状态低于20%禁止起飞! 请先做机务检修", colors.red, 3.2); playSfx("err"); return
    end
    if def.tons > maxCargo then
        setNotice("货舱不足! 该单需 " .. def.tons .. "t，[" .. h.short .. "] 仅 " .. maxCargo .. "t (买大船或升货舱)", colors.red, 3.2); playSfx("err"); return
    end
    if (ss.fuel or 0) < needFuel then
        setNotice("燃油不足! 需 " .. needFuel .. " 油，当前仅 " .. math.floor(ss.fuel or 0) .. " (请先加油)", colors.red, 3.2); playSfx("err"); return
    end
    ss.fuel = ss.fuel - needFuel
    local dur = math.max(6, math.floor((def.dur / (spdMul * spdPenalty)) * airBonus))
    local wear = math.max(2, math.ceil(def.wear * wearMul))
    local bonus = 1.0
    if (ss.tavernBuff or 0) > 0 then bonus = bonus + 0.15; ss.tavernBuff = 0 end
    if S.assets and S.assets.skyport then bonus = bonus + 0.10 end
    if S.assets and S.assets.logistics then bonus = bonus + 0.20 end
    if SKY.hasHullPerk("courier") then bonus = bonus + 0.35 end
    local payout = math.floor(def.pay * bonus * getPrestigeMul())
    ss.job = { name = def.name, tons = def.tons, total = dur, left = dur, pay = payout, wear = wear, fuelUsed = needFuel }
    setNotice(string.format("[%s] 起飞运货: %s (%dt) · 耗油 %d · 预计 %ds", h.short, def.name, def.tons, needFuel, dur), colors.cyan, 3.2)
    playSfx("tick")
end

function SKY.tavernDrinkAle()
    if S.cash < 35 then setNotice("麦酒需 $35", colors.red, 2.0); return end
    S.cash = S.cash - 35
    if S.shipSys then
        S.shipSys.tavernBuff = 1
        S.shipSys.rumor = "你喝下一大杯冰镇星港麦酒，全身暖呼呼的！下趟货运远征收益 +15%！"
    end
    if S.cat then S.cat.mood = clamp((S.cat.mood or 75) + 12, 0, 100) end
    setNotice("干杯! 获得 RPG [微醺顺风] Buff: 下趟货运远征报酬 +15%", colors.yellow, 3.2)
    playSfx("gold")
end

function SKY.tavernAskRumor()
    local ss = S.shipSys; if not ss then return end
    ss.rumor = SKY.RPG_RUMORS[math.random(1, #SKY.RPG_RUMORS)]
    if not ss.rumorTipClaimed then
        ss.rumorTipClaimed = true
        local tip = math.random(6, 15)
        S.cash = S.cash + tip
        S.tipProfit = (S.tipProfit or 0) + tip
        setNotice("打听到酒馆情报，顺手捡到桌角小费 +" .. fmtMoney(tip), colors.lime, 2.6)
    else
        setNotice("酒馆传闻: " .. ss.rumor, colors.cyan, 2.8)
    end
    playSfx("tick")
end

function SKY.findNextHop(srcId, dstId)
    if srcId == dstId then return nil, 0 end
    local q = { { id = srcId, first = nil, hops = 0 } }
    local vis = { [srcId] = true }
    local head = 1
    while head <= #q do
        local cur = q[head]; head = head + 1
        local n = SKY.MAP_NODES[cur.id]
        if n and n.adj then
            for _, nb in ipairs(n.adj) do
                if not vis[nb] then
                    vis[nb] = true
                    local firstHop = cur.first or nb
                    if nb == dstId then return firstHop, cur.hops + 1 end
                    q[#q + 1] = { id = nb, first = firstHop, hops = cur.hops + 1 }
                end
            end
        end
    end
    return nil, 0
end

function SKY.canRoute(aId, bId)
    local a = SKY.MAP_NODES[aId]; if not a then return false end
    for _, adj in ipairs(a.adj) do if adj == bId then return true end end
    return false
end

function SKY.hasPassengerTrait(trait)
    if not S.passengers then return false end
    for _, p in ipairs(S.passengers) do
        if p.trait == trait then return true end
    end
    return false
end

function SKY.getPortTraveler(nodeId)
    local curN = SKY.MAP_NODES[nodeId] or SKY.MAP_NODES[1]
    local seed = (nodeId * 17 + math.floor((S.simTime or 0) / 180))
    local h = SKY.HITCHHIKERS[(seed % #SKY.HITCHHIKERS) + 1]
    -- 挑一个不同地界或不同城市作为搭车目的地
    local cities = {}
    for _, n in ipairs(SKY.MAP_NODES) do
        if n.id ~= nodeId and n.tier == "city" then cities[#cities + 1] = n end
    end
    local dst = cities[(seed % #cities) + 1] or SKY.MAP_NODES[(nodeId % #SKY.MAP_NODES) + 1]
    local dx, dy = dst.x - curN.x, dst.y - curN.y
    local termBoost = 1.0 + SKY.getPortBuildLv(nodeId, "terminal") * 0.25
    local fare = math.max(95, math.floor(math.sqrt(dx * dx + dy * dy) * 1.15 * termBoost))
    return {
        id = h.id, name = h.name, trait = h.trait, buff = h.buff, quote = h.quote,
        dstId = dst.id, dstName = dst.name, fare = fare,
    }
end

function SKY.pickupTraveler()
    local wm = S.worldMap; if not wm or wm.dstNode then return end
    local curHull = SKY.getShipStats()
    local seats = curHull.seats or 1
    S.passengers = S.passengers or {}
    if #S.passengers >= seats then
        setNotice("座舱已满 (" .. #S.passengers .. "/" .. seats .. "人)! 换更大载客飞艇/客机或先送达当前乘客", colors.red, 2.8)
        playSfx("err"); return
    end
    local tr = SKY.getPortTraveler(wm.curNode)
    for _, p in ipairs(S.passengers) do
        if p.id == tr.id then setNotice(tr.name .. " 已经在你的机舱里了!", colors.yellow, 2.2); return end
    end
    S.passengers[#S.passengers + 1] = tr
    local tipTxt = ""
    if SKY.hasHullPerk("vip_liner") then
        S.cash = S.cash + 35
        tipTxt = " · 头等礼金+$35"
    end
    setNotice(string.format("%s 上机! 目标[%s] 报酬+$%d%s · [%s]", tr.name, tr.dstName, tr.fare, tipTxt, tr.buff), colors.lime, 3.6)
    playSfx("gold")
end

function SKY.getRegionWind(wx, wy)
    -- 区域实时风向与真实地界天气 (随时间缓慢流转)
    local bId = SKY.getBiome(wx, wy)
    local ang = (math.floor((S.simTime or 0) / 90) * 0.85) + (wx * 0.01)
    local wdx, wdy = math.cos(ang), math.sin(ang)
    local dirs = { "东风", "东南风", "南风", "西南风", "西风", "西北风", "北风", "东北风" }
    local di = (math.floor(((ang % 6.283) / 6.283) * 8 + 0.5) % 8) + 1
    local regWth = "晴朗"
    if bId == "snow" or bId == "taiga" then regWth = (math.sin(ang) > 0.3) and "北境暴风雪" or "凛冽晴雪"
    elseif bId == "desert" or bId == "waste" then regWth = (math.cos(ang) > 0.25) and "大漠沙尘暴" or "干燥热风"
    elseif bId == "rainforest" or bId == "swamp" then regWth = (math.sin(ang + 1) > 0.1) and "热带雷雨季风" or "湿润微风"
    elseif bId == "coast" then regWth = "蔚蓝海风"
    elseif bId == "volcano" then regWth = "火山热气流" end
    return wdx, wdy, dirs[di] or "西风", regWth
end


-- ============================================================
-- 莫奈云港 · 原生 CC:Tweaked DFPWM 高保真磁带流式引擎 (48kHz)
-- 将 .dfpwm 文件放入 skyport/tapes/<id>.dfpwm 或根目录即可自动高保真循环播放
-- ============================================================
local _dfpwmMod = nil
local _dfpwmHandle = nil
local _dfpwmDecoder = nil
local _dfpwmTapeId = nil
local _dfpwmPlaying = false
local _dfpwmPendingPcm = nil

local _dfpwmScanCache = nil

local function getDfpwmMod()
    if _dfpwmMod ~= nil then return _dfpwmMod end
    if CC_DFPWM and CC_DFPWM.make_decoder then
        _dfpwmMod = CC_DFPWM
        return _dfpwmMod
    end
    if type(require) == "function" then
        local ok, m = pcall(require, "cc.audio.dfpwm")
        if ok and m and m.make_decoder then _dfpwmMod = m; return _dfpwmMod end
    end
    if fs and fs.exists("/rom/modules/main/cc/audio/dfpwm.lua") then
        local ok, m = pcall(dofile, "/rom/modules/main/cc/audio/dfpwm.lua")
        if ok and m and m.make_decoder then _dfpwmMod = m; return _dfpwmMod end
    end
    _dfpwmMod = false
    return _dfpwmMod
end

local function scanAllDfpwm()
    local found = {}
    if not fs or not fs.list then return found end
    local function walk(dir, depth)
        if depth > 4 then return end
        local ok, list = pcall(fs.list, dir)
        if not ok or type(list) ~= "table" then return end
        for _, name in ipairs(list) do
            if not (dir == "" and name == "rom") then
                local p = (dir == "") and name or (dir .. "/" .. name)
                if fs.isDir(p) then
                    walk(p, depth + 1)
                elseif name:lower():sub(-6) == ".dfpwm" then
                    local stem = name:sub(1, -7):lower()
                    if not found[stem] then found[stem] = p end
                end
            end
        end
    end
    walk("", 0)
    return found
end

function SKY.findTapeDfpwm(tapeId)
    if not fs or not tapeId then return nil end
    local baseDir = ""
    if shell and shell.getRunningProgram then
        baseDir = fs.getDir(shell.getRunningProgram()) or ""
    end
    local cands = {}
    local function addCand(p)
        if p and p ~= "" then cands[#cands + 1] = p end
    end
    if baseDir ~= "" then
        addCand(baseDir .. "/skyport/tapes/" .. tapeId .. ".dfpwm")
        addCand(baseDir .. "/tapes/" .. tapeId .. ".dfpwm")
        addCand(baseDir .. "/" .. tapeId .. ".dfpwm")
    end
    addCand("skyport/tapes/" .. tapeId .. ".dfpwm")
    addCand("tapes/" .. tapeId .. ".dfpwm")
    addCand(tapeId .. ".dfpwm")
    addCand("/skyport/tapes/" .. tapeId .. ".dfpwm")
    addCand("/tapes/" .. tapeId .. ".dfpwm")
    addCand("/" .. tapeId .. ".dfpwm")
    addCand("disk/skyport/tapes/" .. tapeId .. ".dfpwm")
    addCand("disk/tapes/" .. tapeId .. ".dfpwm")
    addCand("disk/" .. tapeId .. ".dfpwm")
    for _, p in ipairs(cands) do
        if fs.exists(p) and not fs.isDir(p) then return p end
    end
    if not _dfpwmScanCache then _dfpwmScanCache = scanAllDfpwm() end
    local hit = _dfpwmScanCache[tapeId:lower()]
    if hit and fs.exists(hit) and not fs.isDir(hit) then return hit end
    return nil
end

function SKY.stopDfpwm()
    if _dfpwmHandle then pcall(_dfpwmHandle.close); _dfpwmHandle = nil end
    _dfpwmDecoder = nil
    _dfpwmTapeId = nil
    _dfpwmPlaying = false
    _dfpwmPendingPcm = nil
    if speaker and speaker.stop then pcall(speaker.stop) end
end

local function pushDfpwmChunk()
    if not speaker or not speaker.playAudio or not _dfpwmHandle or not _dfpwmDecoder then return false end
    local pcm = _dfpwmPendingPcm
    if not pcm then
        local raw = _dfpwmHandle.read(16 * 1024)
        if not raw or #raw == 0 then
            -- 播完自动无缝重头循环
            pcall(_dfpwmHandle.close); _dfpwmHandle = nil
            local path = SKY.findTapeDfpwm(_dfpwmTapeId)
            if not path then _dfpwmPlaying = false; return false end
            _dfpwmHandle = fs.open(path, "rb")
            local mod = getDfpwmMod()
            if not _dfpwmHandle or not mod then _dfpwmPlaying = false; return false end
            _dfpwmDecoder = mod.make_decoder()
            raw = _dfpwmHandle.read(16 * 1024)
            if not raw or #raw == 0 then _dfpwmPlaying = false; return false end
        end
        pcm = _dfpwmDecoder(raw)
    end
    local ok, res = pcall(speaker.playAudio, pcm, 3.0)
    if ok and res ~= false then
        _dfpwmPendingPcm = nil
        return true
    else
        _dfpwmPendingPcm = pcm
        return false
    end
end

function SKY.syncDfpwm(forceRestart)
    if not speaker or not speaker.playAudio then return false, "未连接扬声器外设" end
    local wantPlay = (S.tapePlaying == true) or (S.music and S.music.enabled == true)
    if not wantPlay then
        if _dfpwmPlaying then SKY.stopDfpwm() end
        return false, "已暂停"
    end
    local tp = SKY.TAPES[S.tapeIdx or 1] or SKY.TAPES[1]
    local tid = tp and tp.id or "sunset_hwy"
    if _dfpwmPlaying and _dfpwmTapeId == tid and not forceRestart then
        if _dfpwmPendingPcm then pushDfpwmChunk() end
        return true
    end
    local path = SKY.findTapeDfpwm(tid)
    if not path then
        _dfpwmScanCache = scanAllDfpwm()
        path = SKY.findTapeDfpwm(tid)
    end
    if not path then
        if _dfpwmPlaying then SKY.stopDfpwm() end
        return false, "未找到 " .. tid .. ".dfpwm"
    end
    local mod = getDfpwmMod()
    if not mod then return false, "DFPWM 解码器加载失败" end
    SKY.stopDfpwm()
    _dfpwmHandle = fs.open(path, "rb")
    if not _dfpwmHandle then return false, "无法读取 " .. path end
    _dfpwmDecoder = mod.make_decoder()
    _dfpwmTapeId = tid
    _dfpwmPlaying = true
    pushDfpwmChunk()
    return true
end

function SKY.onSpeakerAudioEmpty()
    if not _dfpwmPlaying then return end
    local wantPlay = (S.tapePlaying == true) or (S.music and S.music.enabled == true)
    if not wantPlay then SKY.stopDfpwm(); return end
    pushDfpwmChunk()
end

function SKY.ensureTapes()
    if not S.ownedTapes then S.ownedTapes = { sunset_hwy = true } end
    -- 若本地已放入对应 .dfpwm 磁带文件，自动解锁可直接切歌
    if SKY.TAPES and SKY.findTapeDfpwm then
        for _, tp in ipairs(SKY.TAPES) do
            if tp and tp.id and (not S.ownedTapes[tp.id]) and SKY.findTapeDfpwm(tp.id) then
                S.ownedTapes[tp.id] = true
            end
        end
    end
    if not S.tapeIdx then S.tapeIdx = 1 end
    if S.tapePlaying == nil then S.tapePlaying = true end
end

function SKY.toggleTape()
    SKY.ensureTapes()
    S.tapePlaying = not S.tapePlaying
    if S.music then S.music.enabled = S.tapePlaying end
    local tp = SKY.TAPES[S.tapeIdx] or SKY.TAPES[1]
    if S.tapePlaying then
        local ok, err = SKY.syncDfpwm(true)
        if ok then
            setNotice("♪ Hi-Fi 磁带播放: " .. tp.name, colors.cyan, 2.2)
        else
            setNotice("♪ 播放失败: " .. (err or tp.id), colors.orange, 2.8)
        end
    else
        SKY.stopDfpwm()
        setNotice("♪ Hi-Fi 磁带已暂停", colors.brown, 2.2)
    end
    playSfx("tick")
end

function SKY.nextTape()
    SKY.ensureTapes()
    local cur = S.tapeIdx or 1
    for _ = 1, #SKY.TAPES do
        cur = (cur % #SKY.TAPES) + 1
        local tp = SKY.TAPES[cur]
        if S.ownedTapes[tp.id] then
            S.tapeIdx = cur; S.tapePlaying = true
            if S.music then S.music.enabled = true; S.music.trackIdx = ((cur - 1) % #SKY.TRACKS) + 1 end
            local ok, err = SKY.syncDfpwm(true)
            if ok then
                setNotice("♪ 切换磁带: 【" .. tp.name .. "】", colors.yellow, 2.4)
            else
                setNotice("♪ 切带失败: " .. (err or tp.id), colors.orange, 2.8)
            end
            playSfx("tick"); return
        end
    end
    setNotice("目前只有 1 盘磁带，放入 skyport/tapes/*.dfpwm 或去商店购买!", colors.lightBlue, 2.4)
end

function SKY.buyTape(idx)
    SKY.ensureTapes()
    local tp = SKY.TAPES[idx]; if not tp then return end
    if S.ownedTapes[tp.id] then setNotice("你已经收藏了卡带【" .. tp.name .. "】!", colors.lightBlue, 2.0); return end
    if S.cash < tp.price then setNotice("资金不足! 卡带【" .. tp.name .. "】需 " .. fmtMoney(tp.price), colors.red, 2.2); playSfx("err"); return end
    S.cash = S.cash - tp.price
    S.ownedTapes[tp.id] = true
    S.tapeIdx = idx; S.tapePlaying = true
    if S.music then S.music.enabled = true; S.music.trackIdx = ((idx - 1) % #SKY.TRACKS) + 1 end
    SKY.syncDfpwm(true)
    setNotice("购入并插入新卡带【" .. tp.name .. "】! 享受旅途音乐吧", colors.lime, 3.0)
    playSfx("gold")
end

function SKY.routeCalc(aId, bId)
    local a, b = SKY.MAP_NODES[aId], SKY.MAP_NODES[bId]
    if not a or not b then return 0, 0, 0, 0, 0, 0 end
    local dx, dy = b.x - a.x, b.y - a.y
    local dist = math.sqrt(dx * dx + dy * dy)
    local _, _, _, spdMul, burnMul = SKY.getShipStats()
    local engPen = ((S.shipSys and S.shipSys.engHP or 100) < 35) and 1.30 or 1.0
    local dAlt = (b.alt or 220) - (a.alt or 220)
    -- 区域实时风向计算 (顺风加速省油 / 逆风减速费油)
    local wdx, wdy = SKY.getRegionWind((a.x + b.x) * 0.5, (a.y + b.y) * 0.5)
    local dot = (dist > 0.1) and ((dx * wdx + dy * wdy) / dist) or 0
    local windTag = (dot > 0.35) and 1 or ((dot < -0.35) and -1 or 0)
    local windSpd = (windTag == 1) and (SKY.hasPassengerTrait("wind") and 1.24 or 1.14)
        or ((windTag == -1) and (SKY.hasPassengerTrait("wind") and 0.94 or 0.88) or 1.0)
    if windTag == 1 and SKY.hasHullPerk("tailwind") then windSpd = windSpd * 1.25 end
    local termSpd = 1.0 + SKY.getPortBuildLv(aId, "terminal") * 0.12
    local effSky = SKY.getEffectiveSky and SKY.getEffectiveSky() or "blue"
    local nightSpd = (SKY.hasHullPerk("night_owl") and (effSky == "black" or effSky == "aurora")) and 1.20 or 1.0
    local curW = WEATHERS[S.weatherIdx] or WEATHERS[1]
    local stormSpd = (SKY.hasHullPerk("storm_lord") and curW.id == "storm") and 1.25 or 1.0
    local bId = SKY.getBiome(b.x, b.y)
    local snowSpd = ((bId == "snow" or bId == "taiga") and SKY.hasPassengerTrait("snow")) and 1.18 or 1.0
    local climbSpdMul = (dAlt > 300) and (SKY.hasHullPerk("high_lift") and 1.0 or 0.90) or ((dAlt < -300) and 1.12 or 1.0)
    local travelSec = math.max(3, math.floor((dist * 0.22) / math.max(0.45, spdMul * climbSpdMul * windSpd * snowSpd * termSpd * nightSpd * stormSpd)))
    local baseFuel = math.max(3, math.ceil((dist * 0.22) * burnMul * engPen))
    local fuelDelta = 0
    if dAlt > 80 then
        if SKY.hasHullPerk("high_lift") then
            fuelDelta = 0
        else
            local rawClimb = math.max(1, math.floor(dAlt / 260 + 0.5))
            fuelDelta = SKY.hasPassengerTrait("climbSave") and math.max(1, math.floor(rawClimb * 0.65)) or rawClimb
        end
    elseif dAlt < -80 then
        local save = math.max(1, math.floor(math.abs(dAlt) / 320 + 0.5))
        if SKY.hasHullPerk("glider") then save = math.ceil(save * 1.35) end
        fuelDelta = -math.min(math.max(0, baseFuel - 2), save)
    end
    local windFuel = (windTag == 1) and -1 or ((windTag == -1) and (SKY.hasPassengerTrait("wind") and 1 or 2) or 0)
    local needFuel = math.max(2, baseFuel + fuelDelta + windFuel)
    return dist, travelSec, needFuel, dAlt, fuelDelta, windTag
end

function SKY.startMapTravel(dstId)
    local wm = S.worldMap; if not wm then return end
    if wm.dstNode then setNotice("正在航行途中，请等待抵达或处理路遇事件!", colors.yellow, 2.2); return end
    if dstId == wm.curNode then setNotice("你已经停靠在 [" .. SKY.MAP_NODES[dstId].name .. "]", colors.lightBlue, 2.0); return end
    if not SKY.canRoute(wm.curNode, dstId) then
        setNotice("无法直飞! 请沿黄色航线连线逐站飞行", colors.red, 2.4); playSfx("err"); return
    end
    local ss = S.shipSys
    if (ss.hullHP or 100) < 20 or (ss.engHP or 100) < 20 then
        setNotice("机况低于20%禁止起飞! 请先维修", colors.red, 2.8); playSfx("err"); return
    end
    local _, sec, fuelNeed, dAlt, fDelta = SKY.routeCalc(wm.curNode, dstId)
    if (ss.fuel or 0) < fuelNeed then
        setNotice("燃油不足! 前往该港需 " .. fuelNeed .. " 油，当前 " .. math.floor(ss.fuel or 0), colors.red, 2.8); playSfx("err"); return
    end
    ss.fuel = ss.fuel - fuelNeed
    S.portStage = "apron"; S.portOverlay = nil; S.wallPosterOpen = false
    wm.dstNode = dstId; wm.prog = 0; wm.totalTime = sec; wm.fuelNeed = fuelNeed; wm.dAlt = dAlt; wm.fuelDelta = fDelta; wm.enc = nil
    local altTxt = (fDelta > 0) and string.format("▲爬升+%dm(多耗油+%d)", dAlt, fDelta)
        or ((fDelta < 0) and string.format("▼滑降%dm(省油%d)", dAlt, fDelta) or "平飞")
    setNotice(string.format("离港起飞 -> [%s %dm] · %s · 耗油%d · %ds", SKY.MAP_NODES[dstId].name, SKY.MAP_NODES[dstId].alt or 220, altTxt, fuelNeed, sec), colors.cyan, 3.0)
    playSfx("tick")
end

function SKY.findNearestRoleNode(curId, role)
    local cur = SKY.MAP_NODES[curId] or SKY.MAP_NODES[1]
    local bestId, bestD = nil, 1e9
    for _, n in ipairs(SKY.MAP_NODES) do
        if n.role == role then
            local dx, dy = n.x - cur.x, n.y - cur.y
            local d2 = dx * dx + dy * dy
            if d2 < bestD then bestD = d2; bestId = n.id end
        end
    end
    return bestId or 5
end

function SKY.getPortFacilities(role)
    -- 严格按地点类型返回真实存在的设施列表（没有的绝不显示！）
    if role == "shipyard_port" then return { "garage", "shop" }
    elseif role == "casino"    then return { "casino", "tavern" }
    elseif role == "armory"    then return { "armory" }
    elseif role == "trade_port" or role == "home" then return { "shop", "tavern" }
    elseif role == "realty"    then return { "realty", "shop" }
    elseif role == "farmland"  then return { "farm" }
    elseif role == "scrap"     then return { "scrap" }
    elseif role == "fuel"      then return { "fuel" }
    elseif role == "wild"      then return { "wild" }
    else return { "shop" } end
end

function SKY.openPortFacility(act)
    local wm = S.worldMap; if not wm then return end
    if wm.dstNode then setNotice("航行中无法离开驾驶舱，请等待靠港停泊!", colors.yellow, 2.0); return end
    local curN = SKY.MAP_NODES[wm.curNode] or SKY.MAP_NODES[1]
    if act == "walk_out" then
        -- 从停机坪 / 停泊塔走出空港，进入对应地点街道或场地
        S.portStage = "street"
        S.wallPosterOpen = false
        if curN.role == "salvage_port" then S.page = 7; S.portOverlay = nil; S.portStage = "apron"
        elseif curN.role == "scrap" then S.portOverlay = "scrap"
        elseif curN.role == "wild" then S.portOverlay = "wild"
        elseif curN.role == "farmland" then S.portOverlay = "farm"
        elseif curN.role == "fuel" then S.portOverlay = "fuel"
        else S.portOverlay = nil end
        playSfx("tick")
    elseif act == "back_apron" then
        S.portStage = "apron"
        S.portOverlay = nil
        S.wallPosterOpen = false
        playSfx("tick")
    elseif act == "close" then
        S.wallPosterOpen = false
        if S.portOverlay == "scrap" or S.portOverlay == "wild" or S.portOverlay == "farm" or S.portOverlay == "fuel" then
            S.portOverlay = nil; S.portStage = "apron"
        else
            S.portOverlay = nil; S.portStage = "street"
        end
        playSfx("tick")
    elseif act == "poster" then
        S.wallPosterOpen = not S.wallPosterOpen
        if S.wallPosterOpen then
            local ov = S.portOverlay
            if ov == "tavern" then S.portAdIdx = (math.random(1, 2) == 1) and 2 or 6
            elseif ov == "garage" then S.portAdIdx = ({ 1, 3, 7 })[math.random(1, 3)]
            elseif ov == "armory" then S.portAdIdx = 5
            elseif ov == "scrap"  then S.portAdIdx = 4
            elseif ov == "shop"   then S.portAdIdx = 8
            elseif not S.portAdIdx then S.portAdIdx = math.random(1, #(SKY.PORT_ADS or {1})) end
        end
        playSfx("tick")
    elseif act == "tavern" or act == "shop" or act == "garage" or act == "armory" or act == "scrap" or act == "wild" or act == "farm" or act == "fuel" then
        -- 校验该地点确实拥有此设施，绝不允许凭空进入不存在的建筑
        local allowed = false
        for _, f in ipairs(SKY.getPortFacilities(curN.role)) do
            if f == act then allowed = true; break end
        end
        if not allowed then setNotice("这里没有该设施!", colors.red, 1.8); return end
        S.portStage = "street"; S.portOverlay = act; S.wallPosterOpen = false; playSfx("tick")
    elseif act == "casino" then
        if curN.role == "casino" then S.portStage = "apron"; S.portOverlay = nil; S.wallPosterOpen = false; S.cabinTab = "casino"; playSfx("tick") end
    elseif act == "realty" then
        if curN.role == "realty" then S.portStage = "apron"; S.portOverlay = nil; S.wallPosterOpen = false; S.cabinTab = "assets"; playSfx("tick") end
    end
end

function SKY.nextPortAd()
    local ads = SKY.PORT_ADS or {}
    if #ads == 0 then return end
    S.portAdIdx = ((S.portAdIdx or 1) % #ads) + 1
    playSfx("tick")
end

function SKY.jumpFromPortAd()
    local ads = SKY.PORT_ADS or {}
    local ad = ads[S.portAdIdx or 1]
    S.portStage = "apron"; S.portOverlay = nil; S.wallPosterOpen = false
    if not ad then return end
    local wm = S.worldMap; local curN = SKY.MAP_NODES[wm.curNode] or SKY.MAP_NODES[1]
    if ad.jump == "shipyard" then
        if curN.role == "shipyard_port" then S.cabinTab = "dock"
        else
            local nid = SKY.findNearestRoleNode(wm.curNode, "shipyard_port")
            S.cabinTab = "map"; wm.selNode = nid; SKY.centerMapOn(nid)
            setNotice("已为你定位最近造船厂【" .. SKY.MAP_NODES[nid].name .. "】，飞过去即可看船/改装!", colors.cyan, 3.0)
        end
    elseif ad.jump == "casino" then
        if curN.role == "casino" then S.cabinTab = "casino"
        else
            local nid = SKY.findNearestRoleNode(wm.curNode, "casino")
            S.cabinTab = "map"; wm.selNode = nid; SKY.centerMapOn(nid)
            setNotice("已为你定位最近不夜城赌场【" .. SKY.MAP_NODES[nid].name .. "】!", colors.pink, 3.0)
        end
    elseif ad.jump == "armory" then
        if curN.role == "armory" then S.cabinTab = "bag"
        else
            local nid = SKY.findNearestRoleNode(wm.curNode, "armory")
            S.cabinTab = "map"; wm.selNode = nid; SKY.centerMapOn(nid)
            setNotice("已为你定位最近军火/激光坊【" .. SKY.MAP_NODES[nid].name .. "】!", colors.orange, 3.0)
        end
    else
        S.cabinTab = "map"
    end
    playSfx("tick")
end

function SKY.takeDeliveryPromise()
    local wm = S.worldMap; if not wm or wm.dstNode then return end
    if wm.cargo and wm.cargo.tons > 0 then
        setNotice("货舱已有货物，请先送达当前货物!", colors.yellow, 2.2); return
    end
    local node = SKY.MAP_NODES[wm.curNode]
    local _, _, maxCargo = SKY.getShipStats()
    local tons = math.min(maxCargo, math.random(1, math.max(2, math.floor(maxCargo * 0.7))))
    local wsMul = 1.0 + SKY.getPortBuildLv(node.id, "workshop") * 0.12
    local courMul = SKY.hasHullPerk("courier") and 1.35 or 1.0
    local pay = math.floor((24 + tons * 14) * node.sellMul * wsMul * courMul)
    wm.cargo = { tons = tons, name = "委托承诺:" .. node.good, value = pay }
    setNotice(string.format("已接下托运承诺 [%dt %s] (0垫资) · 送达下港即赚 +%s!", tons, node.good, fmtMoney(pay)), colors.lime, 3.2)
    playSfx("tick")
end

function SKY.loadMapCargo()
    local wm = S.worldMap; if not wm or wm.dstNode then return end
    local node = SKY.MAP_NODES[wm.curNode]
    local _, _, maxCargo = SKY.getShipStats()
    local srcBiome = SKY.getBiome(node.x, node.y)
    local rg = SKY.REGION_GOODS and SKY.REGION_GOODS[srcBiome]
    local wsLv = SKY.getPortBuildLv(node.id, "workshop")
    local rawCost = math.floor(24 * maxCargo * (0.85 + 0.15 * node.sellMul))
    local buyDisc = math.max(0.45, (1 - wsLv * 0.12) * (SKY.hasHullPerk("bulk_buyer") and 0.78 or 1.0))
    local buyCost = math.max(12, math.floor(rawCost * buyDisc))
    if wm.cargo and wm.cargo.tons > 0 then
        setNotice("货舱已装有 [" .. wm.cargo.name .. "]，飞往其他港口即可卖出赚钱!", colors.yellow, 2.4); return
    end
    if S.cash < buyCost then
        -- 现金不够时允许接小额代运零单 ($0垫资，固定轻货)
        local freeTons = math.min(maxCargo, 2)
        wm.cargo = { tons = freeTons, name = node.good .. "(代运)", value = math.floor(38 * node.sellMul) }
        setNotice("资金紧张，已免费接下 [" .. wm.cargo.name .. "] · 送往下一港赚运费!", colors.lime, 2.8)
    else
        S.cash = S.cash - buyCost
        local baseVal = math.floor(rawCost * 1.58 * (1 + wsLv * 0.15))
        local cName = rg and (rg.good .. "·" .. node.good) or node.good
        wm.cargo = {
            tons = maxCargo, name = cName, value = baseVal,
            demandBiome = rg and rg.demand or nil,
            demandName = rg and rg.demandName or nil,
            demandMul = rg and rg.mul or 1.0,
        }
        local tipArb = rg and (" · 卖往[" .. rg.demandName .. "]享" .. string.format("%.1fx!", rg.mul)) or ""
        setNotice(string.format("已采购 %dt [%s] (-%s)%s", maxCargo, cName, fmtMoney(buyCost), tipArb), colors.yellow, 3.4)
    end
    playSfx("tick")
end

function SKY.ensureStory()
    if type(S.story) ~= "table" then
        S.story = { pts = {}, seen = {}, debtReturn = nil, unlockedEndings = {}, activeEnding = nil, galleryIdx = nil }
    end
    S.story.pts = type(S.story.pts) == "table" and S.story.pts or {}
    S.story.seen = type(S.story.seen) == "table" and S.story.seen or {}
    S.story.unlockedEndings = type(S.story.unlockedEndings) == "table" and S.story.unlockedEndings or {}
    return S.story
end

function SKY.getHorizonDist()
    local wm = S.worldMap
    local cur = SKY.MAP_NODES[(wm and wm.curNode) or 1] or SKY.MAP_NODES[1]
    local dst = SKY.MAP_NODES[SKY.HORIZON_NODE or 80] or SKY.MAP_NODES[#SKY.MAP_NODES]
    if not cur or not dst then return 0 end
    local dx, dy = (dst.x - cur.x), (dst.y - cur.y)
    return math.floor(math.sqrt(dx * dx + dy * dy) + 0.5)
end

function SKY.getUnlockedEndingCount()
    local st = SKY.ensureStory()
    local n = 0; for _ in pairs(st.unlockedEndings) do n = n + 1 end
    return n
end

function SKY.pickStoryEncounter()
    local st = SKY.ensureStory()
    local pool = {}
    for _, ev in ipairs(SKY.STORY_ENCOUNTERS or {}) do
        if not st.seen[ev.id] then pool[#pool + 1] = ev end
    end
    if #pool == 0 then return nil end
    local pick = pool[math.random(1, #pool)]
    return { kind = "story", storyId = pick.id, speaker = pick.speaker, dialog = pick.dialog, def = pick }
end

function SKY.evaluateEnding()
    local st = SKY.ensureStory()
    local pts = st.pts
    local scores = {
        romance  = (pts.romance  or 0),
        outlaw   = (pts.outlaw   or 0),
        explorer = (pts.explorer or 0) + ((S.salvage and (S.salvage.totalCaught or 0) >= 3) and 2 or 0),
        tycoon   = (pts.tycoon   or 0) + (((type(getNetWorth) == "function") and getNetWorth() >= 25000) and 3 or 0),
        warmth   = (pts.warmth   or 0),
        loner    = (pts.loner    or 0),
    }
    local bestId, bestV = "loner", 0
    for _, k in ipairs({ "romance", "outlaw", "explorer", "tycoon", "warmth", "loner" }) do
        if scores[k] > bestV then bestV = scores[k]; bestId = k end
    end
    return SKY.ENDINGS[bestId] or SKY.ENDINGS.loner
end

function SKY.triggerHorizonEnding()
    local st = SKY.ensureStory()
    local ed = SKY.evaluateEnding()
    if not ed then return end
    st.unlockedEndings[ed.id] = true
    st.activeEnding = ed.id
    S.page = 6; S.cabinTab = "cockpit"
    if SKY.launchFireworks then SKY.launchFireworks(6) end
    setNotice("★ 抵达极光终极港! 已解锁【" .. ed.title .. "】", ed.col or colors.yellow, 5.0)
    playSfx("gold")
end

function SKY.cycleEndingGallery()
    local st = SKY.ensureStory()
    local order = { "romance", "outlaw", "explorer", "tycoon", "warmth", "loner" }
    local owned = {}
    for _, k in ipairs(order) do if st.unlockedEndings[k] then owned[#owned + 1] = k end end
    if #owned == 0 then
        setNotice("抵达 80 号【极光终极港】即可按沿途抉择解锁专属结局!", colors.cyan, 3.0)
        playSfx("tick"); return
    end
    local idx = ((st.galleryIdx or 0) % #owned) + 1
    st.galleryIdx = idx
    st.activeEnding = owned[idx]
    S.page = 6; S.cabinTab = "cockpit"
    playSfx("tick")
end

function SKY.hasGadget(gid)
    return S.gadgets and S.gadgets[gid] == true
end

function SKY.getGadgetDef(gid)
    if not SKY.GADGETS then return nil end
    for _, g in ipairs(SKY.GADGETS) do
        if g.id == gid then return g end
    end
    return nil
end

function SKY.buyGadget(gid)
    local def = SKY.getGadgetDef(gid); if not def then return end
    S.gadgets = S.gadgets or {}
    if S.gadgets[gid] then
        if def.active then SKY.useGadget(gid)
        else setNotice("已永久持有 [" .. def.name .. "] · 遭遇对应事件自动生效!", colors.cyan, 2.6); playSfx("tick") end
        return
    end
    if S.cash < def.price then
        setNotice("资金不足! 购入 [" .. def.name .. "] 需 " .. fmtMoney(def.price), colors.red, 2.4); playSfx("err"); return
    end
    S.cash = S.cash - def.price
    S.gadgets[gid] = true
    setNotice("★ 已永久收录云海秘具 [" .. def.name .. "]! " .. def.desc, colors.lime, 3.6)
    playSfx("gold")
end

function SKY.useGadget(gid)
    local def = SKY.getGadgetDef(gid); if not def then return end
    if not SKY.hasGadget(gid) then
        setNotice("尚未拥有 [" .. def.name .. "]，请在[整备→云海秘具]购入!", colors.red, 2.4); playSfx("err"); return
    end
    if not def.active then
        setNotice("[" .. def.name .. "] 为被动/奇遇秘具，航行遇险时自动触发!", colors.cyan, 2.6); playSfx("tick"); return
    end
    S.gadgetCd = S.gadgetCd or {}
    local left = S.gadgetCd[gid] or 0
    if left > 0.1 then
        setNotice("[" .. def.name .. "] 充能中，剩余 " .. math.ceil(left) .. "s", colors.orange, 2.2); playSfx("err"); return
    end
    local wm = S.worldMap
    local ss = S.shipSys
    if gid == "slipstream_compass" then
        if not wm or not wm.dstNode then
            setNotice("[云涡罗盘] 仅可在航行途中启动以跳过航程!", colors.yellow, 2.4); playSfx("err"); return
        end
        wm.enc = nil
        local oldP = wm.prog or 0
        wm.prog = (oldP >= 0.45) and 0.99 or math.min(0.99, oldP + 0.60)
        S.gadgetCd[gid] = def.cd or 45
        setNotice((wm.prog >= 0.99) and "★ [云涡罗盘] 切入高空急流! 瞬间跃迁直抵目标港!" or "★ [云涡罗盘] 切入平流层云涡! 瞬间跳过 60% 航程!", colors.lime, 3.4)
        playSfx("gold")
    elseif gid == "guild_whistle" then
        if not wm or not wm.dstNode then
            setNotice("[蒸汽汽笛证] 航行中吹响可瞬跳 25% 航程!", colors.yellow, 2.4); playSfx("err"); return
        end
        wm.prog = math.min(0.99, (wm.prog or 0) + 0.25)
        S.gadgetCd[gid] = def.cd or 25
        setNotice("★ [蒸汽汽笛证] 借道商会顺风航路! 航程瞬间 +25%!", colors.cyan, 3.0)
        playSfx("profit")
    elseif gid == "steam_welder" then
        ss.hullHP = math.min(100, (ss.hullHP or 100) + 35)
        ss.engHP  = math.min(100, (ss.engHP  or 100) + 35)
        if S.debuffs then S.debuffs.bruise = nil; S.debuffs.hurt = nil end
        S.gadgetCd[gid] = def.cd or 30
        setNotice("★ [自封焊枪] 空中瞬时焊补! 机身/引擎 +35% 且清除外伤!", colors.lime, 3.2)
        playSfx("profit")
    end
end

function SKY.getEncOptions(enc)
    local h, _, _, spdMul = SKY.getShipStats()
    local ammo = (S.ammo ~= nil) and S.ammo or 12
    local partGun = (S.parts and S.parts["武装"])
    local gunBonus = (partGun == "laser_mk2" and 42) or (partGun == "laser_mk1" and 30) or (partGun == "plasma_gun" and 22) or (partGun == "cannon2" and 14) or 0
    if SKY.hasHullPerk("ace_hunter") then gunBonus = gunBonus + 18 end
    if SKY.hasHullPerk("deterrence") then gunBonus = gunBonus + 15 end
    if SKY.hasPassengerTrait("gunner") then gunBonus = gunBonus + 22 end
    if enc.kind == "story" and enc.def then
        return {
            A = { lbl = enc.def.A.lbl, pct = 100 },
            B = { lbl = enc.def.B.lbl, pct = 100 },
            C = { lbl = enc.def.C.lbl, pct = 100 },
        }
    elseif enc.kind == "pirate" then
        local ammoNeed = SKY.hasHullPerk("broadside") and 1 or 2
        local firePct = (ammo >= ammoNeed) and (SKY.hasHullPerk("storm_lord") and 99 or clamp(math.floor(42 + (h.cannons or 0) * 7 + gunBonus), 35, 98)) or 0
        local runPct  = clamp(math.floor(28 + (spdMul - 0.8) * 34), 25, 95)
        return {
            A = { lbl = (ammo >= ammoNeed) and ("开炮硬刚(耗" .. ammoNeed .. "弹 " .. firePct .. "%)") or "开炮(缺弹药!)", pct = firePct, ammoNeed = ammoNeed },
            B = { lbl = "全速甩开(" .. runPct .. "%)", pct = runPct },
            C = { lbl = "交" .. fmtMoney(enc.toll or 45) .. "买路(100%)", pct = 100 },
            G = SKY.hasGadget("alch_smoke") and { id = "alch_smoke", lbl = "★烟幕弹·100%脱身" } or nil,
        }
    elseif enc.kind == "hitchhiker" then
        local seats = h.seats or 1
        local used = #(S.crew or {}) + #(S.passengers or {})
        local canFit = (used < seats)
        return {
            A = { lbl = canFit and ("捎他一程(100% 赚路费)") or ("座位已满(" .. used .. "/" .. seats .. ")"), pct = canFit and 100 or 0 },
            B = { lbl = "顺便聊八卦(60%获情报)", pct = 60 },
            C = { lbl = "婉拒继续赶路(100%)", pct = 100 },
            G = SKY.hasGadget("guild_whistle") and { id = "guild_whistle", lbl = "★汽笛证·免座领赏" } or nil,
        }
    elseif enc.kind == "derelict" then
        local salvPct = clamp(math.floor(66 + (spdMul - 1.0) * 10), 60, 92)
        return {
            A = { lbl = "停船搜刮(" .. salvPct .. "% 获油/钱)", pct = salvPct },
            B = { lbl = "开炮轰开舱门(耗1弹 85%)", pct = (ammo >= 1) and 85 or 0 },
            C = { lbl = "安全绕行(100%)", pct = 100 },
            G = SKY.hasGadget("mag_harpoon") and { id = "mag_harpoon", lbl = "★磁抓钩·100%全收" } or nil,
        }
    else -- storm
        local dashBonus = SKY.hasHullPerk("tailwind") and 25 or 0
        local dashPct = SKY.hasHullPerk("storm_lord") and 100 or clamp(math.floor(38 + (spdMul - 0.9) * 32 + dashBonus), 30, 98)
        return {
            A = { lbl = "全速冲穿雷暴(" .. dashPct .. "% 无伤)", pct = dashPct },
            B = { lbl = "绕道避险(耗7油 100%)", pct = 100 },
            C = { lbl = "低空慢飘(耗3油 75%)", pct = 75 },
            G = SKY.hasGadget("lightning_kite") and { id = "lightning_kite", lbl = "★避雷筝·穿云+18%" } or nil,
        }
    end
end

function SKY.resolveEncounter(choice)
    local wm = S.worldMap; if not wm or not wm.enc then return end
    local enc = wm.enc; local opts = SKY.getEncOptions(enc); wm.enc = nil
    local h = SKY.HULLS[S.flagship.hullIdx or 1] or SKY.HULLS[1]
    local ss = S.shipSys
    if S.ammo == nil then S.ammo = 12 end

    if choice == "G" and opts.G then
        if enc.kind == "pirate" then
            local loot = math.random(38, 75)
            S.cash = S.cash + loot
            setNotice("★ [炼金烟幕弹] 致盲红胡子海盗无伤脱身! 顺手摸走 +" .. fmtMoney(loot), colors.lime, 3.4); playSfx("gold")
        elseif enc.kind == "hitchhiker" then
            local fare = math.random(95, 165)
            S.cash = S.cash + fare
            setNotice("★ [蒸汽汽笛证] 呼叫商会联运接走旅人! 免占位直接领赏 +" .. fmtMoney(fare), colors.lime, 3.4); playSfx("gold")
        elseif enc.kind == "derelict" then
            local _, mF = SKY.getShipStats()
            ss.fuel = math.min(mF, (ss.fuel or 0) + 28)
            local scrap = math.random(85, 175); S.cash = S.cash + scrap
            setNotice("★ [电磁抓钩炮] 不停船无伤磁吸! 燃油 +28 且双倍财物 +" .. fmtMoney(scrap), colors.lime, 3.5); playSfx("gold")
        else -- storm
            wm.prog = math.min(0.98, (wm.prog or 0) + 0.18)
            setNotice("★ [避雷风筝] 引雷借力冲穿雷暴! 0耗油无伤且航程 +18%!", colors.lime, 3.4); playSfx("gold")
        end
        return
    end

    if enc.kind == "story" and enc.def then
        local st = SKY.ensureStory()
        st.seen[enc.def.id] = true
        local opt = (choice == "A" and enc.def.A) or (choice == "B" and enc.def.B) or enc.def.C
        if opt then
            if opt.cash and opt.cash < 0 and S.cash < (-opt.cash) then
                setNotice("现金不足，只好遗憾错身而过…", colors.orange, 2.8); playSfx("err")
                st.pts.loner = (st.pts.loner or 0) + 1
                return
            end
            if opt.track then st.pts[opt.track] = (st.pts[opt.track] or 0) + (opt.pts or 1) end
            if opt.cash and opt.cash ~= 0 then S.cash = math.max(0, S.cash + opt.cash) end
            if opt.dmg and opt.dmg > 0 then ss.hullHP = math.max(5, (ss.hullHP or 100) - opt.dmg) end
            if opt.fuel and opt.fuel ~= 0 then
                local _, mF = SKY.getShipStats()
                ss.fuel = clamp((ss.fuel or 0) + opt.fuel, 0, mF)
            end
            if opt.prog and opt.prog > 0 and wm then wm.prog = math.min(0.98, (wm.prog or 0) + opt.prog) end
            if opt.mood and S.cat then S.cat.mood = clamp((S.cat.mood or 75) + opt.mood, 0, 100) end
            if opt.debt and opt.debt > 0 then st.debtReturn = (st.debtReturn or 0) + opt.debt end
            setNotice("✦ " .. (opt.msg or "旅途又多了一段回忆。"), colors.yellow, 4.2)
            playSfx((opt.cash or 0) > 0 and "gold" or "profit")
        end
        return
    end

    if enc.kind == "pirate" then
        if choice == "A" then
            local ammoNeed = opts.A.ammoNeed or 2
            if S.ammo < ammoNeed then
                local dmg = math.random(8, 14); ss.hullHP = math.max(5, (ss.hullHP or 100) - dmg)
                setNotice("弹药不足哑火! 被海盗擦伤耐久 -" .. dmg .. "% (快去军火库补弹!)", colors.red, 3.2); playSfx("err")
            else
                S.ammo = S.ammo - ammoNeed; SKY.fireCannons(true)
                if math.random(1, 100) <= opts.A.pct then
                    local loot = math.random(60, 130)
                    if SKY.hasHullPerk("ace_hunter") then loot = math.floor(loot * 1.45) end
                    if SKY.hasHullPerk("broadside") then loot = loot * 2 end
                    S.cash = S.cash + loot
                    setNotice("★ 炮火精准命中! 击溃海盗反缴获 +" .. fmtMoney(loot) .. "!", colors.lime, 3.4); playSfx("gold")
                else
                    local dmg = math.random(7, 14); ss.hullHP = math.max(5, (ss.hullHP or 100) - dmg)
                    setNotice("交火惜败! 船体耐久 -" .. dmg .. "%，趁乱脱离战场", colors.red, 3.0); playSfx("err")
                end
            end
        elseif choice == "B" then
            if math.random(1, 100) <= opts.B.pct then
                setNotice("★ 引擎咆哮! 凭借超快航速轻松甩开海盗!", colors.cyan, 3.0); playSfx("profit")
            else
                local dmg = math.random(6, 13); ss.hullHP = math.max(5, (ss.hullHP or 100) - dmg); S.debuffs = S.debuffs or {}; S.debuffs.bruise = "擦伤"
                setNotice("没甩掉被流弹擦伤! 耐久 -" .. dmg .. "% 挂上[擦伤]", colors.red, 3.2); playSfx("err")
            end
        else
            local pay = math.min(S.cash, enc.toll or 45); S.cash = S.cash - pay
            setNotice("交了买路钱 -" .. fmtMoney(pay) .. "，海盗挥手放行", colors.yellow, 2.6); playSfx("tick")
        end
    elseif enc.kind == "hitchhiker" then
        if choice == "A" then
            S.passengers = S.passengers or {}; S.crew = S.crew or {}
            if (#S.crew + #S.passengers) >= (h.seats or 1) then
                setNotice("船上座位数已满，旅人遗憾挥手告别", colors.red, 2.8); playSfx("err")
            else
                local names = { "流浪吉他手", "云海修女", "迷路机械师", "老赌徒杰克", "星港诗人" }
                local who = names[math.random(1, #names)]; local fare = math.random(55, 125)
                S.passengers[#S.passengers + 1] = { name = who, fare = fare }
                setNotice("★ [" .. who .. "] 登船! 抵达下站将付路费 +" .. fmtMoney(fare), colors.lime, 3.2); playSfx("profit")
            end
        elseif choice == "B" then
            if math.random(1, 100) <= 60 then
                local tip = math.random(25, 55); S.cash = S.cash + tip
                setNotice("旅人送你一张商路捷径图，顺手捡漏 +" .. fmtMoney(tip), colors.yellow, 2.8); playSfx("profit")
            else
                setNotice("聊了半天全是废话，浪费了点时间继续赶路", colors.lightBlue, 2.2); playSfx("tick")
            end
        else
            setNotice("礼貌婉拒，全速继续赶路", colors.lightBlue, 2.0); playSfx("tick")
        end
    elseif enc.kind == "derelict" then
        if choice == "A" or choice == "B" then
            local pct = (choice == "B") and opts.B.pct or opts.A.pct
            if choice == "B" then
                if S.ammo < 1 then setNotice("没有弹药轰不开舱门，只好空手离开", colors.red, 2.4); playSfx("err"); return end
                S.ammo = S.ammo - 1; SKY.fireCannons(true)
            end
            if math.random(1, 100) <= pct then
                local _, mF = SKY.getShipStats()
                ss.fuel = math.min(mF, (ss.fuel or 0) + 22)
                local scrap = math.random(40, 95); S.cash = S.cash + scrap
                setNotice("★ 打捞大丰收! 燃油 +22 且搜出财物 +" .. fmtMoney(scrap), colors.lime, 3.2); playSfx("gold")
            else
                ss.hullHP = math.max(5, (ss.hullHP or 100) - 8)
                setNotice("打捞时被锋利碎铁刮伤 · 机身耐久 -8%", colors.orange, 2.8); playSfx("err")
            end
        else
            setNotice("保持安全距离绕过废艇残骸", colors.lightBlue, 2.0); playSfx("tick")
        end
    else -- storm
        if choice == "A" then
            if math.random(1, 100) <= opts.A.pct then
                setNotice("★ 凭借优异航速贴边冲出雷暴，毫发无伤!", colors.lime, 3.0); playSfx("profit")
            else
                local dmg = math.random(7, 13); ss.hullHP = math.max(5, (ss.hullHP or 100) - dmg); S.debuffs = S.debuffs or {}; S.debuffs.headache = "头痛"
                setNotice("被雷暴拍了一下! 耐久 -" .. dmg .. "% 挂上[头痛]", colors.orange, 3.0); playSfx("err")
            end
        elseif choice == "B" then
            ss.fuel = math.max(0, (ss.fuel or 0) - 7)
            setNotice("绕道避开雷暴云墙 · 耗油 -7，平安无事", colors.cyan, 2.6); playSfx("tick")
        else
            ss.fuel = math.max(0, (ss.fuel or 0) - 3)
            if math.random(1, 100) <= 75 then
                setNotice("低空贴云慢飘脱险! 仅耗油 -3", colors.lime, 2.6); playSfx("tick")
            else
                ss.hullHP = math.max(5, (ss.hullHP or 100) - 5)
                setNotice("低空颠簸蹭掉一点漆 · 耐久 -5%", colors.orange, 2.6); playSfx("err")
            end
        end
    end
end

function SKY.spinWheel()
    local w = S.wheel; if not w or w.spinning then return end
    if (w.tickets or 0) > 0 then
        w.tickets = w.tickets - 1
    elseif S.cash >= 120 then
        S.cash = S.cash - 120
    else
        setNotice("转动大转盘需要 $120 或 1 张抽奖券!", colors.red, 2.4); playSfx("err"); return
    end
    -- 加权随机抽取目标格
    local total = 0
    for _, p in ipairs(SKY.WHEEL_PRIZES) do total = total + p.w end
    local r = math.random(1, total); local acc = 0; local idx = 1
    for i, p in ipairs(SKY.WHEEL_PRIZES) do
        acc = acc + p.w
        if r <= acc then idx = i; break end
    end
    w.spinning = true; w.timer = 2.6; w.speed = 18; w.targetIdx = idx
    playSfx("tick")
end

function SKY.hasAnyAsset()
    if not S.assets then return false end
    for _, a in ipairs(SKY.ASSETS) do if S.assets[a.id] then return true end end
    return false
end

function SKY.useBagItem(itemId)
    S.bag = S.bag or {}; S.debuffs = S.debuffs or {}
    if (S.bag[itemId] or 0) <= 0 then setNotice("背包里没有这件物品，去港口/风铃小站买点吧!", colors.red, 2.2); playSfx("err"); return end
    S.bag[itemId] = S.bag[itemId] - 1
    if itemId == "guitar" then
        S.debuffs.tired = nil
        if S.cat then S.cat.mood = clamp((S.cat.mood or 75) + 20, 0, 100) end
        setNotice("弹了一曲民谣吉他♪ 心情大好，[疲惫]状态已解除!", colors.lime, 3.0)
    elseif itemId == "beer" then
        S.debuffs.anxiety = nil
        if S.shipSys then S.shipSys.tavernBuff = 1 end
        setNotice("喝下冰镇啤酒! 烦躁尽消，下趟货运 +15%!", colors.yellow, 3.0)
    elseif itemId == "painkiller" then
        S.debuffs.headache = nil
        setNotice("服下止痛药! [头痛/晕船]已立刻解除!", colors.cyan, 2.8)
    elseif itemId == "bandage" then
        S.debuffs.bruise = nil
        S.shipSys.hullHP = math.min(100, (S.shipSys.hullHP or 100) + 8)
        setNotice("缠好急救绷带! [擦伤]已解除，机身耐久 +8%!", colors.lime, 2.8)
    elseif itemId == "kit" then
        S.shipSys.hullHP = math.min(100, (S.shipSys.hullHP or 100) + 18)
        S.shipSys.engHP  = math.min(100, (S.shipSys.engHP  or 100) + 18)
        setNotice("使用应急修补包! 机身/引擎立刻 +18%!", colors.cyan, 2.8)
    elseif itemId == "jerrycan" then
        local _, mF = SKY.getShipStats()
        S.shipSys.fuel = math.min(mF, (S.shipSys.fuel or 0) + 20)
        setNotice("倒入应急油桶! 燃油立刻 +20!", colors.lime, 2.8)
    end
    playSfx("profit")
end

function SKY.buyBagItem(itemId)
    local def; for _, it in ipairs(SKY.ITEMS) do if it.id == itemId then def = it; break end end
    if not def then return end
    if S.cash < def.price then setNotice("现金不足，购买 " .. def.name .. " 需 " .. fmtMoney(def.price), colors.red, 2.2); playSfx("err"); return end
    S.cash = S.cash - def.price
    S.bag = S.bag or {}; S.bag[itemId] = (S.bag[itemId] or 0) + 1
    setNotice("已购买 [" .. def.name .. "] 放入背包 (当前 " .. S.bag[itemId] .. ")", colors.lime, 2.4)
    playSfx("tick")
end

function SKY.buyAndEquipPart(partId)
    local def; for _, p in ipairs(SKY.PARTS) do if p.id == partId then def = p; break end end
    if not def then return end
    S.parts = S.parts or {}
    S.ownedParts = S.ownedParts or {}
    -- 兼容旧装备标记为已拥有
    for _, pid in pairs(S.parts) do if pid then S.ownedParts[pid] = true end end
    if S.ownedParts[partId] then
        if S.parts[def.slot] == partId then
            S.parts[def.slot] = nil
            setNotice("已卸下 [" .. def.slot .. "槽] " .. def.name .. " (可随时免费重新挂载)", colors.lightBlue, 2.4)
        else
            S.parts[def.slot] = partId
            setNotice("★ 已热插拔挂载 [" .. def.slot .. "槽] → " .. def.name .. " (" .. def.desc .. ")", colors.lime, 2.8)
        end
        playSfx("tick"); SKY.saveGame(); return
    end
    local curN = S.worldMap and SKY.MAP_NODES[S.worldMap.curNode]
    local canBuyHere = (S.assets and S.assets.shipyard) or (curN and curN.role == def.where)
    if not canBuyHere then
        local wName = (def.where == "armory") and "军火/激光坊" or ((def.where == "scrap") and "报废场" or "造船厂")
        setNotice("需停靠在【" .. wName .. "】或拥有[大型造船厂]才可购买此模块!", colors.yellow, 2.8); playSfx("err"); return
    end
    if S.cash < def.price then setNotice("资金不足 · 购买配件需 " .. fmtMoney(def.price), colors.red, 2.2); playSfx("err"); return end
    S.cash = S.cash - def.price
    S.ownedParts[partId] = true
    S.parts[def.slot] = partId
    setNotice("★ 已购入并实机挂载 [" .. def.slot .. "槽] → " .. def.name .. " (" .. def.desc .. ")", colors.lime, 3.4)
    playSfx("gold"); SKY.saveGame()
end

function SKY.recruitCrew(idx)
    local h = SKY.HULLS[S.flagship.hullIdx or 1] or SKY.HULLS[1]
    if not h.hasTavern then
        setNotice("当前座驾 [" .. h.short .. "] 没有酒馆舱，无法在站内招募船员!", colors.red, 3.0); playSfx("err"); return
    end
    S.crew = S.crew or {}
    if #S.crew >= (h.seats or 1) then
        setNotice("船员舱位已满 (" .. #S.crew .. "/" .. (h.seats or 1) .. ")! 请换更大飞艇", colors.red, 2.8); playSfx("err"); return
    end
    local r = S.tavernRecruits and S.tavernRecruits[idx]
    if not r then return end
    local effCost = SKY.hasHullPerk("tavern_host") and math.floor(r.cost * 0.70) or r.cost
    if S.cash < effCost then setNotice("招募费不足 " .. fmtMoney(effCost), colors.red, 2.2); return end
    S.cash = S.cash - effCost
    S.crew[#S.crew + 1] = r
    table.remove(S.tavernRecruits, idx)
    setNotice("★ [" .. r.name .. "] (" .. r.role .. ") 已登船! 效果: " .. r.bonus, colors.lime, 3.2)
    playSfx("gold")
end

function SKY.refreshStationTavern()
    if S.shipSys then S.shipSys.rumorTipClaimed = false end
    local h = SKY.HULLS[S.flagship.hullIdx or 1] or SKY.HULLS[1]
    if h.hasTavern then
        local p1 = SKY.CREW_POOL[math.random(1, #SKY.CREW_POOL)]
        local p2 = SKY.CREW_POOL[math.random(1, #SKY.CREW_POOL)]
        S.tavernRecruits = { p1, p2 }
    else
        S.tavernRecruits = {}
    end
end

function SKY.playCasino(bet)
    if S.cash < bet then setNotice("筹码不足 " .. fmtMoney(bet), colors.red, 2.0); playSfx("err"); return end
    S.cash = S.cash - bet
    local r = math.random()
    if r < 0.44 then
        local win = math.floor(bet * 2)
        S.cash = S.cash + win
        setNotice("★ 云海赌场赢牌! 下注 " .. fmtMoney(bet) .. " 赢得 +" .. fmtMoney(win) .. "!", colors.yellow, 2.8); playSfx("gold")
    elseif r < 0.50 then
        local jack = math.floor(bet * 3.5)
        S.cash = S.cash + jack
        setNotice("★★ 豹子通杀!! 爆赢 +" .. fmtMoney(jack) .. "!!", colors.lime, 3.6); playSfx("gold"); SKY.launchFireworks(3)
    else
        setNotice("手气稍差，输掉了 " .. fmtMoney(bet) .. " 筹码", colors.red, 2.4); playSfx("err")
    end
end


function SKY.buyOrEquipPaint(pIdx)
    local p = SKY.PAINTS[pIdx]; if not p then return end
    S.ownedPaints = S.ownedPaints or { [1] = true }
    if S.ownedPaints[pIdx] or (p.price or 0) == 0 then
        S.ownedPaints[pIdx] = true
        S.flagship.paintIdx = pIdx
        setNotice("已换装专属涂装 [" .. p.name .. "]!", p.col, 2.4); playSfx("tick")
        return
    end
    if S.cash < p.price then
        setNotice("资金不足 · 购买涂装 [" .. p.name .. "] 需 " .. fmtMoney(p.price), colors.red, 2.4); playSfx("err"); return
    end
    S.cash = S.cash - p.price
    S.ownedPaints[pIdx] = true
    S.flagship.paintIdx = pIdx
    SKY.launchFireworks(3)
    setNotice("★ 已购入尊享涂装 [" .. p.name .. "]! 实机外观已焕然一新!", colors.yellow, 3.6); playSfx("gold")
    SKY.saveGame()
end

function SKY.isBotUnlocked()
    return (S.botUnlocked == true) or ((S.prestige and S.prestige.season or 1) >= 2)
end

function SKY.unlockBotByCash()
    if SKY.isBotUnlocked() then return end
    if S.cash < 25000 then
        setNotice("需 $25,000 解锁，或前往【云海赌场】摇老虎机/大转盘免费爆出!", colors.red, 3.0); playSfx("err"); return
    end
    S.cash = S.cash - 25000; S.botUnlocked = true
    SKY.launchFireworks(5)
    setNotice("★ 已解锁【自动交易机器人】! 现在可随时开启全自动炒股!", colors.lime, 4.0); playSfx("gold")
    SKY.saveGame()
end

function SKY.ensureCasino()
    if not S.casino then
        S.casino = {
            mode = "slot", bet = 50, jackpot = 1280, debt = 0, streak = 0,
            bj = { active = false, player = {}, dealer = {}, bet = 0, msg = "发牌开局! 21点直接 2.5 倍派彩!" },
            dice = { d = { 3, 4, 5 }, msg = "押大/押小 2倍 · 押豹子围骰 18倍暴击!" },
            crash = { active = false, busted = false, mult = 1.0, crashAt = 2.0, bet = 0, t = 0, lastPtT = 0, pts = {}, msg = "下注起飞! 倍率狂飙时立刻跳伞落袋，晚一秒直接BOOM归零!" },
        }
    end
    return S.casino
end

function SKY.casinoSetBet(amt)
    local c = SKY.ensureCasino()
    if amt == "allin" then
        c.bet = math.max(25, math.floor(S.cash))
        setNotice("★ 梭哈模式! 当前押注已锁定为全部身家 " .. fmtMoney(c.bet), colors.red, 2.4)
    else
        c.bet = amt
        setNotice("单注筹码切换为 " .. fmtMoney(amt), colors.yellow, 1.6)
    end
    playSfx("tick")
end

function SKY.casinoLoan()
    local c = SKY.ensureCasino()
    S.cash = S.cash + 500
    c.debt = (c.debt or 0) + 600
    setNotice("⚠ 向赌场借高利贷 +$500! (连本带利欠款: " .. fmtMoney(c.debt) .. " · 继续翻本!)", colors.red, 3.6)
    playSfx("warn")
end

function SKY.pullSlot(bet)
    local c = SKY.ensureCasino()
    local sl = S.slot; if not sl or sl.spinning then return end
    local effBet = (bet == "cur") and c.bet or ((bet == "allin") and math.max(25, math.floor(S.cash)) or bet)
    if S.cash < effBet or effBet <= 0 then
        setNotice("筹码不足 " .. fmtMoney(effBet) .. "! 可点[借高利贷]翻本!", colors.red, 2.4); playSfx("err"); return
    end
    S.cash = S.cash - effBet
    c.jackpot = (c.jackpot or 1280) + math.max(5, math.floor(effBet * 0.15))
    sl.spinning = true; sl.timer = 1.25; sl.bet = effBet
    playSfx("tick")
end

-- 【21点黑杰克】
local function bjDrawCard()
    local ranks = { "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K" }
    local suits = { "♠", "♥", "♦", "♣" }
    local r = ranks[math.random(1, #ranks)]
    local s = suits[math.random(1, #suits)]
    local v = (r == "A") and 11 or ((r == "J" or r == "Q" or r == "K") and 10 or tonumber(r))
    return { txt = s .. r, val = v, isAce = (r == "A") }
end

function SKY.bjScore(hand)
    local sum, aces = 0, 0
    for _, card in ipairs(hand) do
        sum = sum + card.val
        if card.isAce then aces = aces + 1 end
    end
    while sum > 21 and aces > 0 do sum = sum - 10; aces = aces - 1 end
    return sum
end

function SKY.bjDeal()
    local c = SKY.ensureCasino(); local bj = c.bj
    if bj.active then return end
    local bet = math.min(c.bet, math.floor(S.cash))
    if bet < 10 then setNotice("筹码不足! 至少需要 $10 才能发牌 (可借高利贷)", colors.red, 2.4); playSfx("err"); return end
    S.cash = S.cash - bet
    c.jackpot = (c.jackpot or 1280) + math.max(4, math.floor(bet * 0.1))
    bj.bet = bet; bj.active = true
    bj.player = { bjDrawCard(), bjDrawCard() }
    bj.dealer = { bjDrawCard(), bjDrawCard() }
    local ps = SKY.bjScore(bj.player)
    if ps == 21 then
        bj.active = false
        local win = math.floor(bet * 2.5); S.cash = S.cash + win
        bj.msg = "★★ 天胡 BLACKJACK!! 2.5倍秒杀 +" .. fmtMoney(win) .. "!"
        SKY.launchFireworks(3); playSfx("gold")
    else
        bj.msg = "当前 " .. ps .. " 点 · 请选择 [要牌] / [停牌] / [加倍梭哈]!"
        playSfx("tick")
    end
end

function SKY.bjHit()
    local c = SKY.ensureCasino(); local bj = c.bj
    if not bj.active then return end
    bj.player[#bj.player + 1] = bjDrawCard()
    local ps = SKY.bjScore(bj.player)
    if ps > 21 then
        bj.active = false; c.streak = 0
        bj.msg = "💥 爆牌 (" .. ps .. "点)! 输掉 " .. fmtMoney(bj.bet) .. " · 再来一把翻本!"
        playSfx("err")
    elseif ps == 21 then
        SKY.bjStand()
    else
        bj.msg = "要到一张牌! 当前 " .. ps .. " 点 · 敢不敢再要一张?"
        playSfx("tick")
    end
end

function SKY.bjDouble()
    local c = SKY.ensureCasino(); local bj = c.bj
    if not bj.active then return end
    if S.cash < bj.bet then setNotice("资金不足加倍!", colors.red, 2.0); playSfx("err"); return end
    S.cash = S.cash - bj.bet; bj.bet = bj.bet * 2
    bj.player[#bj.player + 1] = bjDrawCard()
    local ps = SKY.bjScore(bj.player)
    if ps > 21 then
        bj.active = false; c.streak = 0
        bj.msg = "💥 加倍爆牌 (" .. ps .. "点)!! 血亏 " .. fmtMoney(bj.bet) .. "!"
        playSfx("err")
    else
        SKY.bjStand()
    end
end

function SKY.bjStand()
    local c = SKY.ensureCasino(); local bj = c.bj
    if not bj.active then return end
    while SKY.bjScore(bj.dealer) < 17 do bj.dealer[#bj.dealer + 1] = bjDrawCard() end
    bj.active = false
    local ps, ds = SKY.bjScore(bj.player), SKY.bjScore(bj.dealer)
    if ds > 21 or ps > ds then
        local win = bj.bet * 2; S.cash = S.cash + win; c.streak = (c.streak or 0) + 1
        bj.msg = string.format("★ 你 %d vs 庄 %d · 赢 +%s! (连胜×%d)", ps, ds, fmtMoney(win), c.streak)
        playSfx("gold")
    elseif ps == ds then
        S.cash = S.cash + bj.bet
        bj.msg = string.format("平局 (%d vs %d) · 退还筹码 %s", ps, ds, fmtMoney(bj.bet))
        playSfx("tick")
    else
        c.streak = 0
        bj.msg = string.format("庄家 %d 压死你的 %d 点 · 输掉 %s!", ds, ps, fmtMoney(bj.bet))
        playSfx("err")
    end
end

-- 【极速骰宝 (大小2x / 豹子18x)】
function SKY.playDice(pick)
    local c = SKY.ensureCasino(); local dc = c.dice
    local bet = math.min(c.bet, math.floor(S.cash))
    if bet < 10 then setNotice("筹码不足! 至少需要 $10 (可借高利贷)", colors.red, 2.2); playSfx("err"); return end
    S.cash = S.cash - bet
    c.jackpot = (c.jackpot or 1280) + math.max(3, math.floor(bet * 0.1))
    local d1, d2, d3 = math.random(1, 6), math.random(1, 6), math.random(1, 6)
    dc.d = { d1, d2, d3 }
    local sum = d1 + d2 + d3
    local isTriple = (d1 == d2 and d2 == d3)
    if pick == "triple" then
        if isTriple then
            local win = bet * 18; S.cash = S.cash + win
            dc.msg = string.format("★★ 豹子 [%d-%d-%d]!! 18倍神迹爆赢 +%s!!", d1, d2, d3, fmtMoney(win))
            SKY.launchFireworks(6); playSfx("gold")
        else
            dc.msg = string.format("开 [%d-%d-%d]=%d 非豹子 · 输掉 %s!", d1, d2, d3, sum, fmtMoney(bet))
            playSfx("err")
        end
    else
        local isBig = (sum >= 11)
        if not isTriple and ((pick == "big" and isBig) or (pick == "small" and not isBig)) then
            local win = bet * 2; S.cash = S.cash + win; c.streak = (c.streak or 0) + 1
            dc.msg = string.format("★ 开 [%d-%d-%d]=%d (%s) · 赢 +%s! (连胜×%d)", d1, d2, d3, sum, isBig and "大" or "小", fmtMoney(win), c.streak)
            playSfx("gold")
        else
            c.streak = 0
            dc.msg = string.format("开 [%d-%d-%d]=%d (%s) · 庄家通吃 -%s!", d1, d2, d3, sum, isTriple and "通杀豹子!" or (isBig and "大" or "小"), fmtMoney(bet))
            playSfx("err")
        end
    end
end

-- 【飞艇爆点 CRASH (上天逃顶倍率)】
function SKY.crashStart()
    local c = SKY.ensureCasino(); local cr = c.crash
    if cr.active then return end
    local bet = math.min(c.bet, math.floor(S.cash))
    if bet < 10 then setNotice("筹码不足! 至少需要 $10 (可借高利贷)", colors.red, 2.2); playSfx("err"); return end
    S.cash = S.cash - bet
    c.jackpot = (c.jackpot or 1280) + math.max(5, math.floor(bet * 0.12))
    local u = math.max(0.02, math.random())
    local rawCrash = math.floor((0.96 / u) * 100) / 100
    cr.crashAt = clamp(rawCrash, 1.05, 35.0)
    cr.bet = bet; cr.active = true; cr.busted = false
    cr.mult = 1.00; cr.t = 0; cr.lastPtT = 0; cr.pts = { 1.00 }
    cr.msg = "🚀 飞艇点火升空!! 随时点击【立刻跳伞落袋】!"
    playSfx("tick")
end

function SKY.crashCashout()
    local c = SKY.ensureCasino(); local cr = c.crash
    if not cr.active then return end
    cr.active = false
    local win = math.floor(cr.bet * cr.mult)
    S.cash = S.cash + win; c.streak = (c.streak or 0) + 1
    cr.msg = string.format("★ 极限跳伞 %.2fx 落袋 +%s!! (原定爆点 %.2fx)", cr.mult, fmtMoney(win), cr.crashAt)
    if cr.mult >= 4.0 then SKY.launchFireworks(4) end
    playSfx("gold")
end

-- 【大地图 50 地点相机平移与聚焦】
function SKY.getMapViewSize()
    local z = clamp((S.worldMap and S.worldMap.zoom) or 1, 1, 3)
    if z == 1 then return 108, 66
    elseif z == 2 then return 216, 132
    else return SKY.MAP_WORLD_W or 420, SKY.MAP_WORLD_H or 260 end
end

function SKY.centerMapOn(nodeId)
    local wm = S.worldMap; if not wm then return end
    local vw, vh = SKY.getMapViewSize()
    local n = SKY.MAP_NODES[nodeId or wm.curNode] or SKY.MAP_NODES[1]
    wm.camX = clamp(n.x - vw / 2, 0, math.max(0, (SKY.MAP_WORLD_W or 420) - vw))
    wm.camY = clamp(n.y - vh / 2, 0, math.max(0, (SKY.MAP_WORLD_H or 260) - vh))
end

function SKY.panMap(dx, dy)
    local wm = S.worldMap; if not wm then return end
    local vw, vh = SKY.getMapViewSize()
    local mul = (wm.zoom == 2) and 1.8 or ((wm.zoom == 3) and 0 or 1.0)
    if wm.camX == nil then SKY.centerMapOn(wm.curNode) end
    wm.camX = clamp((wm.camX or 0) + dx * mul, 0, math.max(0, (SKY.MAP_WORLD_W or 420) - vw))
    wm.camY = clamp((wm.camY or 0) + dy * mul, 0, math.max(0, (SKY.MAP_WORLD_H or 260) - vh))
end

function SKY.zoomMap(delta)
    local wm = S.worldMap; if not wm then return end
    wm.zoom = clamp((wm.zoom or 1) + delta, 1, 3)
    SKY.centerMapOn(wm.curNode)
    local zNames = { "1x 近景细节", "2x 区域中景", "3x 全球80港鸟瞰" }
    setNotice("地图缩放: " .. (zNames[wm.zoom] or "1x"), colors.cyan, 1.6)
    playSfx("tick")
end

-- 【垃圾场翻废料 & 荒野空地扎营】
function SKY.scavengeScrap()
    local curN = S.worldMap and SKY.MAP_NODES[S.worldMap.curNode]
    if not curN or curN.role ~= "scrap" then setNotice("只有停靠在【垃圾场】才能翻找废料堆!", colors.red, 2.2); return end
    if S.cash < 15 then setNotice("翻找废料入场费需 $15", colors.red, 2.0); playSfx("err"); return end
    S.cash = S.cash - 15
    local r = math.random()
    if r < 0.25 then
        local gain = math.random(55, 165)
        S.cash = S.cash + gain
        setNotice("★ 在废船堆里翻出紫铜线圈! 转手卖了 +" .. fmtMoney(gain) .. "!", colors.yellow, 3.0); playSfx("gold")
    elseif r < 0.55 then
        S.bag = S.bag or {}
        local loot = (math.random() < 0.5) and "jerrycan" or "kit"
        S.bag[loot] = (S.bag[loot] or 0) + 1
        setNotice("★ 在垃圾山捡到一桶完好的 [" .. (loot == "jerrycan" and "应急油桶" or "应急修补包") .. "]!", colors.lime, 3.0); playSfx("profit")
    elseif r < 0.80 then
        S.cash = S.cash + 22
        setNotice("翻到些旧螺栓，换了 $22 零花钱", colors.lightBlue, 2.4); playSfx("tick")
    else
        S.debuffs = S.debuffs or {}; S.debuffs.hurt = "割伤"
        setNotice("哎呀! 翻垃圾被生锈铁皮划伤了手 (挂上[割伤]，用绷带包扎!)", colors.red, 3.2); playSfx("err")
    end
end

function SKY.campWild()
    local curN = S.worldMap and SKY.MAP_NODES[S.worldMap.curNode]
    if not curN or curN.role ~= "wild" then setNotice("只有停靠在【荒野空地】才能免费扎营!", colors.red, 2.2); return end
    if S.debuffs then S.debuffs.tired = nil; S.debuffs.bored = nil end
    local rep = SKY.hasHullPerk("glider") and 27 or 12
    if S.shipSys then S.shipSys.hullHP = math.min(100, (S.shipSys.hullHP or 100) + rep) end
    setNotice("★ 在荒野空地吹风扎营 · 疲惫/烦闷全消，顺手敲打船体耐久 +" .. rep .. "%!", colors.lime, 3.2); playSfx("profit")
end


function SKY.celebrateShip(hull)
    -- 砰！五彩斑斓礼花 + 满屏彩色纸屑 + 彩虹横幅
    S.celebrateLeft = 4.8
    S.celebrateShip = hull.name
    S.celebrateSub = string.format("舰炮×%d · 螺旋桨×%d · 舰队收益 +%s/s", hull.cannons, hull.props, fmtMoney(hull.passive))
    S.confetti = S.confetti or {}
    local cols = { colors.red, colors.orange, colors.yellow, colors.lime, colors.cyan, colors.pink, colors.purple, colors.white }
    for _ = 1, 68 do
        S.confetti[#S.confetti + 1] = {
            x = math.random(4, 150),
            y = math.random(2, 22),
            vx = (math.random() - 0.5) * 32,
            vy = -12 - math.random() * 18,
            col = cols[math.random(1, #cols)],
            life = 2.8 + math.random() * 2.2,
        }
    end
    SKY.launchFireworks(8)
    if speaker and S.hwSound then
        pcall(speaker.playNote, "pling", 2.60, 12)
        pcall(speaker.playNote, "chime", 2.80, 16)
        pcall(speaker.playNote, "bell",  3.00, 19)
    end
end

function SKY.buyOrSelectShip(idx)
    local h = SKY.HULLS[idx]
    if not h then return end
    S.ownedShips = S.ownedShips or { [1] = true }
    if S.ownedShips[idx] then
        S.flagship.hullIdx = idx
        setNotice("已登舰驾驶 [" .. h.name .. "] · 点击右上角切换第一/第三人称", colors.cyan, 2.8)
        playSfx("tick")
        return
    end
    local effP = SKY.getShipPrice(idx)
    if S.cash >= effP then
        S.cash = S.cash - effP
        S.ownedShips[idx] = true
        S.flagship.hullIdx = idx
        if S.shipSys then
            local _, mF = SKY.getShipStats(idx)
            S.shipSys.fuel = mF; S.shipSys.hullHP = 100; S.shipSys.engHP = 100
        end
        S.viewMode = "tpv"
        SKY.celebrateShip(h)
        setNotice("砰！恭喜提船 [" .. h.name .. "]！已切换第三人称巡航", colors.yellow, 4.5)
        SKY.saveGame()
    else
        setNotice("资金不足 · 还差 " .. fmtMoney(effP - S.cash) .. " 才能购买 " .. h.name, colors.red, 2.8)
        playSfx("err")
    end
end

function SKY.buyAmmo()
    if S.cash < 30 then setNotice("购买弹药箱需 $30!", colors.red, 2.2); playSfx("err"); return end
    S.cash = S.cash - 30
    S.ammo = ((S.ammo ~= nil) and S.ammo or 12) + 20
    setNotice("★ 在军火库补充 20 发炮弹! 当前弹药: " .. S.ammo .. " 发", colors.yellow, 2.8); playSfx("profit")
end

function SKY.fireCannons(freeFromEvent)
    if S.ammo == nil then S.ammo = 12 end
    if not freeFromEvent then
        if S.ammo < 1 then
            setNotice("弹药耗尽! 请飞往地图上的【军火库/激光坊】补充炮弹 ($30/20发)", colors.red, 2.8); playSfx("err"); return
        end
        S.ammo = S.ammo - 1
    end
    S.recoilLeft = 0.28
    S.cannonFX = S.cannonFX or {}
    local hull = SKY.HULLS[S.flagship.hullIdx or 1] or SKY.HULLS[1]
    local n = math.max(1, math.min(6, hull.cannons or 1))
    for i = 1, n do
        local side = (i % 2 == 1) and -1 or 1
        S.cannonFX[#S.cannonFX + 1] = {
            x = (S.viewMode == "tpv") and (side * 6) or (side * 34),
            y = 0,
            vx = side * (36 + math.random() * 14),
            vy = -6 - math.random() * 8,
            life = 0.95,
            smoke = (i == 1 or i == 2),
        }
    end
    if speaker and S.hwSound then pcall(speaker.playNote, "basedrum", 3.00, 3) end
    if not freeFromEvent then
        local hasLaser = S.parts and (S.parts["武装"] == "laser_mk1" or S.parts["武装"] == "laser_mk2")
        setNotice((hasLaser and "⚡ 激光齐射!" or "💥 砰! 开炮解闷!") .. " (剩余弹药: " .. S.ammo .. " 发)", hasLaser and colors.cyan or colors.orange, 1.8)
    end
end

-- 第三人称巨型飞艇与复古螺旋桨飞机绘制器 (8款完全不同轮廓 · 零外星飞船 · 涵盖热气艇/齐柏林/货艇/炮舰/皇家旗舰/双翼机/水上机/三发客机)

function updateSimulation(dt)
    local stagePW, stagePH = getHarborSize()
    S.simTime = S.simTime + dt
    S.frameCount = S.frameCount + 1
    S.cash = S.cash + getPassivePerSec() * dt

    -- 昼夜与气象演替
    S.dayPhase = (S.dayPhase + dt / 180) % 1.0
    S.weatherLeft = S.weatherLeft - dt
    if S.weatherLeft <= 0 then
        S.weatherIdx = math.random(1, #WEATHERS)
        S.weatherLeft = math.random(35, 55)
        local w = WEATHERS[S.weatherIdx]
        if w.id == "aurora" then setNotice("气象: 极光降临云港 · 黄金旗舰概率翻倍", colors.lime, 4.0)
        elseif w.id == "storm" then setNotice("气象: 雷暴来袭 · 烈焰能源需求走强", colors.pink, 4.0) end
    end
    local curW = WEATHERS[S.weatherIdx] or WEATHERS[1]

    if S.rsPulseUntil > 0 and S.simTime >= S.rsPulseUntil then
        S.rsPulseUntil = 0
        pcall(redstone.setOutput, CONFIG.RS_OUT_SIDE, false)
    end
    if S.screensaverOn and not S.inScreensaver and (S.simTime - S.lastInputTime) >= CONFIG.SCREENSAVER_SEC then
        S.inScreensaver = true
    end

    -- 两阶段谣言→落地事件链
    if S.event then
        S.event.left = S.event.left - dt
        if S.event.left <= 0 then
            if S.event.phase == "rumor" then
                local def = S.event.def; local ok = S.event.truthWillConfirm
                S.event.phase = "verdict"; S.event.left = 16
                local pricedIn = (math.random() < 0.30)
                if ok and not pricedIn then
                    S.event.effDir = def.dir; S.event.drift = def.drift * 0.45; S.event.volMul = def.volMul * 0.95; S.event.title = def.confirm
                elseif ok and pricedIn then
                    S.event.effDir = -def.dir; S.event.drift = -def.drift * 0.35; S.event.volMul = def.volMul * 1.1; S.event.title = def.confirm .. " (利好出尽反向洗盘!)"
                else
                    S.event.effDir = -def.dir; S.event.drift = -def.drift * 0.42; S.event.volMul = def.volMul * 1.05; S.event.title = def.debunk
                end
                setNotice(S.event.title, S.event.effDir > 0 and colors.lime or colors.pink, 5.5)
                playSfx("alert"); pulseRedstone(2.5)
            else
                S.event = nil; S.nextEventTimer = math.random(120, 210)
            end
        end
    else
        S.nextEventTimer = S.nextEventTimer - dt
        if math.random() < 0.0022 then
            local cIdx = math.random(1, #COMMODITIES)
            local m = S.market[cIdx]
            if m then
                local dir = (math.random() < 0.5) and 1 or -1
                m.price = clamp(m.price * (1 + dir * 0.012), COMMODITIES[cIdx].minP, COMMODITIES[cIdx].maxP)
            end
            if S.page == 1 and (S.upgrades.radar or 0) >= 1 then setNotice("雷达快讯: " .. SKY.MINI_EVENTS[math.random(1, #SKY.MINI_EVENTS)], colors.lightBlue, 3.2) end
        end
        if S.nextEventTimer <= 0 then
            local def, truth
            if S.leakedIntel then
                def = S.leakedIntel.def
                truth = S.leakedIntel.truthWillConfirm
                S.leakedIntel = nil
            else
                def = MARKET_EVENTS[math.random(1, #MARKET_EVENTS)]
                truth = math.random() < 0.52
            end
            local conf = truth and math.random(54, 76) or math.random(30, 56)
            S.event = { phase = "rumor", def = def, truthWillConfirm = truth, radarConf = conf, effDir = def.dir, drift = def.drift * 0.12, volMul = 1.25, left = 12, title = def.rumor }
            setNotice(def.rumor .. " (核实中)", colors.yellow, 4.5)
            playSfx("tick")
        end
    end

    -- 黑市情报艇竞拍 (与 AI 对手基金实时竞价抢拍下轮绝密内幕)
    if S.auction then
        local au = S.auction
        au.left = au.left - dt
        au.aiTimer = au.aiTimer + dt
        if au.aiTimer >= 2.8 and au.left > 2.5 then
            au.aiTimer = 0
            local rv = S.rivals[math.random(1, #S.rivals)]
            local maxAiBid = math.min(au.baseBid * 2.6, rv.cash * 0.22)
            local nextBid = math.floor(au.curBid * 1.18 + 15)
            if au.bidder ~= rv.name and nextBid <= maxAiBid and math.random() < 0.55 then
                au.curBid = nextBid; au.bidder = rv.name; au.bidderIsPlayer = false
            end
        end
        if au.left <= 0 then
            if au.bidderIsPlayer then
                S.cash = math.max(0, S.cash - au.curBid)
                S.leakedIntel = { def = au.def, truthWillConfirm = au.truth, effDir = au.effDir, summary = au.summary }
                setNotice("竞拍得手! 绝密内幕: " .. au.summary, colors.yellow, 6.0)
                playSfx("gold"); pulseRedstone(2.0)
            elseif au.bidder ~= "无人出价" then
                for _, rv in ipairs(S.rivals) do
                    if rv.name == au.bidder then
                        rv.cash = math.max(0, rv.cash - au.curBid)
                        local tidx = (au.def.target > 0) and au.def.target or math.random(1, #COMMODITIES)
                        local tm = S.market[tidx]
                        local q = math.floor((rv.cash * 0.4) / math.max(0.01, tm.price))
                        if q >= 1 and rv.pos[tidx] == 0 then
                            rv.cash = rv.cash - q * tm.price; rv.pos[tidx] = au.effDir * q; rv.cost[tidx] = tm.price
                        end
                        break
                    end
                end
                setNotice("黑市情报被 [" .. au.bidder .. "] 以 " .. fmtMoney(au.curBid) .. " 拍走", colors.purple, 4.0)
            end
            S.auction = nil; S.nextAuctionTimer = math.random(42, 62)
        end
    else
        S.nextAuctionTimer = S.nextAuctionTimer - dt
        if S.nextAuctionTimer <= 0 and not S.leakedIntel then
            local def = MARKET_EVENTS[math.random(1, #MARKET_EVENTS)]
            local truth = math.random() < 0.65
            local effDir = truth and def.dir or -def.dir
            local tName = (def.target > 0) and COMMODITIES[def.target].name or "全市场"
            local baseBid = clamp(math.floor(S.cash * 0.08), 55, 1000)
            S.auction = {
                def = def, truth = truth, effDir = effDir,
                summary = string.format("下轮[%s]将%s (%s)", tName, effDir > 0 and "暴涨" or "暴跌", truth and "实锤" or "反转"),
                baseBid = baseBid, curBid = baseBid, bidder = "无人出价", bidderIsPlayer = false,
                left = 20.0, aiTimer = 0,
            }
            setNotice("★ 黑市情报艇靠港! 前往 [云港] 竞拍下轮绝密内幕", colors.yellow, 5.0)
            playSfx("gold")
        end
    end

    -- 央行加息/降息宏观周期 (每 90 秒召开议息决议)
    S.macroLeft = (S.macroLeft or 90.0) - dt
    if S.macroLeft <= 0 then
        S.macroLeft = 90.0
        local nextI = S.macroIdx
        while nextI == S.macroIdx do nextI = math.random(1, #MACRO_REGIMES) end
        S.macroIdx = nextI
        local mac = MACRO_REGIMES[S.macroIdx]
        setNotice("央行议息决议: 切换至 [" .. mac.name .. "] · " .. mac.desc, mac.col, 5.5)
        playSfx("alert"); pulseRedstone(2.0)
    end
    local curMacro = MACRO_REGIMES[S.macroIdx] or MACRO_REGIMES[2]
    if S.warCool and S.warCool > 0 then S.warCool = math.max(0, S.warCool - dt) end
    if S.boardCool and S.boardCool > 0 then S.boardCool = math.max(0, S.boardCool - dt) end

    -- 主动神技倒计时与冷却
    local sk = S.skills
    if sk then
        if sk.freezeLeft > 0 then sk.freezeLeft = math.max(0, sk.freezeLeft - dt) end
        if sk.freezeCd > 0   then sk.freezeCd   = math.max(0, sk.freezeCd   - dt) end
        if sk.shieldLeft > 0 then sk.shieldLeft = math.max(0, sk.shieldLeft - dt) end
        if sk.shieldCd > 0   then sk.shieldCd   = math.max(0, sk.shieldCd   - dt) end
        if sk.turboLeft > 0  then sk.turboLeft  = math.max(0, sk.turboLeft  - dt) end
        if sk.turboCd > 0    then sk.turboCd    = math.max(0, sk.turboCd    - dt) end
    end

    -- 神秘机构悬赏任务推进与结算
    if S.bounty then
        S.bounty.left = S.bounty.left - dt
        local curP, tgtP = getBountyProgress()
        if curP >= tgtP then
            local rw = S.bounty.reward
            S.cash = S.cash + rw; S.bountyDone = (S.bountyDone or 0) + 1
            setNotice("★ 机构悬赏完成! 领取赏金 +" .. fmtMoney(rw), colors.yellow, 4.5)
            playSfx("gold"); pulseRedstone(1.8)
            S.bounty = nil; S.nextBountyTimer = 14.0
        elseif S.bounty.left <= 0 then
            S.bounty = nil; S.nextBountyTimer = 14.0
        end
    else
        S.nextBountyTimer = (S.nextBountyTimer or 12.0) - dt
        if S.nextBountyTimer <= 0 then spawnBounty() end
    end

    runAutoRotate(dt)

    -- 黑天鹅危机与救市结算
    if S.blackSwan then
        local sw = S.blackSwan
        sw.left = sw.left - dt
        if sw.left <= 0 then
            if sw.rescued then
                local sub = math.floor(sw.rescueCost * 1.75)
                S.cash = S.cash + sub; S.rescueCount = (S.rescueCount or 0) + 1
                if S.page == 1 and (S.upgrades.radar or 0) >= 1 then setNotice("雷达播报: 黑天鹅平息，议会发放补贴 " .. fmtMoney(sub), colors.yellow, 4.0) end
                playSfx("gold"); pulseRedstone(2.5)
            else
                if S.page == 1 and (S.upgrades.radar or 0) >= 1 then setNotice("雷达播报: 黑天鹅危机消退，市场企稳", colors.cyan, 3.0) end
            end
            S.blackSwan = nil; S.nextSwanTimer = math.random(110, 150)
        end
    else
        S.nextSwanTimer = (S.nextSwanTimer or 95.0) - dt
        if S.nextSwanTimer <= 0 then
            local def = BLACK_SWANS[math.random(1, #BLACK_SWANS)]
            S.blackSwan = { title = def.title, drift = def.drift, volMul = def.volMul, left = 30.0, rescued = false, rescueCost = 0 }
            if S.page == 1 and (S.upgrades.radar or 0) >= 1 then setNotice("⚡ 雷达警报·黑天鹅: " .. def.title .. " (30s)", colors.red, 5.0) end
            playSfx("liq"); pulseRedstone(3.5)
        end
    end

    -- 限时新股 IPO 打新与首日狂飙
    if S.ipo then
        local ip = S.ipo
        ip.left = ip.left - dt
        if ip.phase == "sub" and ip.left <= 0 then
            ip.phase = "live"; ip.left = 45.0; ip.hype = (math.random() < 0.62) and 0.045 or -0.025
            setNotice("★ 新股 [" .. ip.name .. "] 正式开盘! 45s无限制暴涨暴跌，随时止盈", colors.yellow, 4.5)
            playSfx("gold")
        elseif ip.phase == "live" then
            local step = (ip.hype + (math.random() - 0.48) * 0.14) * (dt / 0.5)
            ip.hype = ip.hype * 0.985
            ip.price = clamp(ip.price * (1 + step), 12, 850)
            if ip.left <= 0 then
                if ip.shares > 0 then sellIpo() end
                S.ipo = nil; S.nextIpoTimer = math.random(60, 88)
            end
        end
    else
        S.nextIpoTimer = (S.nextIpoTimer or 38.0) - dt
        if S.nextIpoTimer <= 0 then
            local nm = IPO_NAMES[math.random(1, #IPO_NAMES)]
            S.ipo = { name = nm, phase = "sub", issueP = 100.0, price = 100.0, shares = 0, cost = 0, left = 15.0, hype = 0 }
            if S.page == 1 and (S.upgrades.radar or 0) >= 1 then setNotice("★ 雷达快讯: 新股 IPO [" .. nm .. "] 开启申购!", colors.yellow, 4.0) end
            playSfx("tick")
        end
    end

    -- 期现基差套利交割结算
    if S.arb then
        S.arb.left = S.arb.left - dt
        if S.arb.left <= 0 then
            local payout = S.arb.cap + S.arb.profit
            S.cash = S.cash + payout; S.realizedPnL = S.realizedPnL + S.arb.profit
            setNotice("期现套利到期交割! 本利入账 " .. fmtMoney(payout) .. " (锁盈+" .. fmtMoney(S.arb.profit) .. ")", colors.lime, 3.8)
            playSfx("profit"); S.arb = nil
        end
    end

    -- 产业链上下游传导偏移
    local chainDrift = { 0, 0, 0, 0, 0 }
    for _, lk in ipairs(CHAIN_LINKS) do
        chainDrift[lk.to] = chainDrift[lk.to] + (S.market[lk.from].lastRet or 0) * lk.weight
    end

    -- 20Hz 行情 + 熔断机制 + 盘口刷新
    for i, c in ipairs(COMMODITIES) do
        local m = S.market[i]
        if m.cbCool and m.cbCool > 0 then m.cbCool = math.max(0, m.cbCool - dt) end
        m.book.acc = (m.book.acc or 0) + dt
        if m.book.acc >= 0.45 or #m.book.bids == 0 then
            m.book.acc = 0; refreshOrderBook(i)
        end

        if (S.skills and S.skills.freezeLeft > 0 and S.skills.freezeIdx == i) then
            -- 锁价神技生效：价格定格
        elseif m.haltLeft and m.haltLeft > 0 then
            m.haltLeft = math.max(0, m.haltLeft - dt)
            m.momentum = m.momentum * 0.5
            if m.haltLeft <= 0 then
                m.cbRefPrice = m.price; m.cbAcc = 0
                if S.page == 1 and (S.upgrades.radar or 0) >= 1 then setNotice(c.name .. " 熔断解除，恢复自由交易", colors.cyan, 2.8) end
            end
        else
            local evDrift, evVol = (i == 3 and curW.blDrift or 0) + chainDrift[i] + curMacro.mktDrift * (i >= 4 and 1.35 or 0.85), 1.0
            if S.event and (S.event.def.target == 0 or S.event.def.target == i) then
                evDrift = evDrift + S.event.drift; evVol = S.event.volMul
            end
            if S.blackSwan then
                evDrift = evDrift + S.blackSwan.drift; evVol = math.max(evVol, S.blackSwan.volMul)
            end
            m.basis = clamp((m.basis or 0) * 0.96 + (m.momentum or 0) * 0.25 + (math.random() - 0.5) * 0.008, -0.075, 0.085)
            local meanRev = (c.base - m.price) / c.base * c.rev
            local noise = (math.random() - 0.5) * 2 * c.vol * evVol
            m.momentum = m.momentum * 0.86 + (noise * 0.35 + evDrift * 0.25)
            local step = (meanRev + evDrift + m.momentum + noise) * (dt / 0.55)
            local np = clamp(m.price * (1 + step), c.minP, c.maxP)
            m.lastRet = (m.lastRet or 0) * 0.90 + ((np - m.price) / math.max(0.01, m.price)) * 2.4
            m.price = np; m.cur.c = np
            if np > m.cur.h then m.cur.h = np end
            if np < m.cur.l then m.cur.l = np end
            m.cur.v = m.cur.v + math.abs(step) * 320

            -- K 线价格哨兵突破预警检测 (触发自动唤醒屏保)
            if m.alertHi and np >= m.alertHi then
                m.alertHi = nil; m.alertLo = nil; S.inScreensaver = false
                setNotice(string.format("🔔 哨兵预警! %s 向上突破 %s", c.name, fmtPrice(np)), colors.yellow, 4.8)
                playSfx("gold"); pulseRedstone(1.5)
            elseif m.alertLo and np <= m.alertLo then
                m.alertHi = nil; m.alertLo = nil; S.inScreensaver = false
                setNotice(string.format("🔔 哨兵预警! %s 向下跌破 %s", c.name, fmtPrice(np)), colors.pink, 4.8)
                playSfx("alert"); pulseRedstone(1.5)
            end

            -- 极端行情 10 秒熔断检测 (8秒内涨跌幅 >= 14%)
            m.cbAcc = (m.cbAcc or 0) + dt
            if m.cbAcc >= 8.0 then m.cbAcc = 0; m.cbRefPrice = np end
            local cbChg = math.abs(np - (m.cbRefPrice or np)) / math.max(0.01, m.cbRefPrice or np)
            if cbChg >= 0.14 and (m.cbCool or 0) <= 0 then
                m.haltLeft = 10.0; m.cbCool = 32.0
                if S.page == 1 and (S.upgrades.radar or 0) >= 1 then setNotice(string.format("⚡ 极端熔断! %s 剧烈异动，暂停交易 10s", c.name), colors.red, 5.0) end
                playSfx("alert"); pulseRedstone(3.0)
            end
        end

        m.tickAcc = m.tickAcc + dt
        if m.tickAcc >= CONFIG.CANDLE_SEC then
            m.tickAcc = m.tickAcc - CONFIG.CANDLE_SEC
            m.candles[#m.candles + 1] = { o = m.cur.o, h = m.cur.h, l = m.cur.l, c = m.cur.c, v = math.max(5, math.floor(m.cur.v)) }
            while #m.candles > 240 do table.remove(m.candles, 1) end
            m.cur = { o = m.price, h = m.price, l = m.price, c = m.price, v = 8 }
        end
    end

    updateOptions(dt)
    updateSnowball(dt)
    updateInstitutionalFinance(dt)
    checkLimitOrdersAndLiquidation()
    runQuantBot(dt)
    updateRivals(dt)

    -- 净值曲线采样 (含 AI 对手基金)
    S.eqAcc = S.eqAcc + dt
    if S.eqAcc >= 2.0 then
        S.eqAcc = 0
        local nw = getNetWorth()
        if nw > S.peakEquity then S.peakEquity = nw end
        local dd = (S.peakEquity > 0) and ((S.peakEquity - nw) / S.peakEquity * 100) or 0
        if dd > S.maxDrawdown then S.maxDrawdown = dd end
        if (S.bot.ddLimit or 0) > 0 and dd >= S.bot.ddLimit then
            local closedAny = false
            for ci = 1, #COMMODITIES do
                if S.market[ci].pos ~= 0 and (S.market[ci].lev or 1) > 1 then
                    closePosition(ci, math.abs(S.market[ci].pos), true); closedAny = true
                end
            end
            if closedAny or S.bot.enabled or S.mm.enabled then
                S.bot.enabled = false; S.mm.enabled = false; S.peakEquity = getNetWorth()
                setNotice(string.format("🛡 全局风控断路器触发(-%.0f%%)! 已清高杠杆并暂停量化保命", dd), colors.red, 5.5)
                playSfx("alert"); pulseRedstone(2.5)
            end
        end
        S.equityHist[#S.equityHist + 1] = nw
        while #S.equityHist > 80 do table.remove(S.equityHist, 1) end
        for _, rv in ipairs(S.rivals) do
            rv.hist[#rv.hist + 1] = getRivalNetWorth(rv)
            while #rv.hist > 80 do table.remove(rv.hist, 1) end
        end
    end

    -- 远航结算
    for i = #S.expeditions, 1, -1 do
        local ex = S.expeditions[i]; ex.left = ex.left - dt
        if ex.left <= 0 then
            local def = EXPEDITIONS[ex.idx]; local engLv = S.upgrades.engine or 0
            if math.random() < math.max(0.01, def.risk - engLv * 0.025) then
                local ref = math.floor(def.cost * 0.4)
                S.cash = S.cash + ref; S.expProfit = S.expProfit + (ref - def.cost)
                setNotice(def.name .. " 遇乱流返航 · 收回 " .. fmtMoney(ref), colors.red, 4.0)
            else
                local rew = math.floor((def.minR + math.random() * (def.maxR - def.minR)) * ((S.ach and S.ach.nw_5k) and 1.15 or 1.0) * ((S.museum and S.museum.holo_globe) and 1.25 or 1.0) * getPrestigeMul())
                S.cash = S.cash + rew; S.expDone = S.expDone + 1; S.expProfit = S.expProfit + (rew - def.cost)
                local loot = ""
                if math.random() < (0.45 + engLv * 0.1) then
                    local qty = math.min(getMaxCargo() - getTotalHold(), math.random(1, def.lootMax))
                    if qty > 0 and S.market[def.lootIdx].pos >= 0 then
                        local lm = S.market[def.lootIdx]
                        lm.avgCost = (lm.pos * lm.avgCost) / (lm.pos + qty); lm.pos = lm.pos + qty
                        loot = " +" .. COMMODITIES[def.lootIdx].name .. "×" .. qty
                    end
                end
                setNotice(def.name .. " 凯旋 · 入账 " .. fmtMoney(rew) .. loot, colors.yellow, 4.5)
                playSfx("profit")
            end
            table.remove(S.expeditions, i)
        end
    end

    -- 空艇与气象粒子
    local maxShips = math.min(3, 1 + math.floor((S.upgrades.berth or 0) / 2))
    local used = {}
    for _, sh in ipairs(S.ships) do used[sh.berth] = true end
    if #S.ships < maxShips then
        for b = 1, maxShips do
            if not used[b] then S.ships[#S.ships + 1] = spawnShip(stagePW, stagePH, b); break end
        end
    end

    for i = #S.ships, 1, -1 do
        local sh = S.ships[i]
        if sh.tipCooldown > 0 then sh.tipCooldown = sh.tipCooldown - dt end
        if sh.state == "arrive" then
            sh.x = sh.x + 22 * curW.shipMul * dt
            if sh.x >= sh.targetX then
                sh.x = sh.targetX; sh.state = "docked"
                if sh.clsIdx == 3 then playSfx("gold"); pulseRedstone(2.0) end
            end
        elseif sh.state == "docked" then
            sh.dockLeft = sh.dockLeft - dt
            if sh.dockLeft <= 0 then sh.state = "depart" end
        else
            sh.x = sh.x + 28 * curW.shipMul * dt
            if sh.x > stagePW + 26 then table.remove(S.ships, i) end
        end
        if sh.state ~= "docked" and math.random() < 0.55 then
            S.particles[#S.particles + 1] = {
                x = sh.x - 11, y = sh.y + math.sin(S.simTime * 2.5 + sh.bobPhase) * 0.9 + 1,
                vx = -14 - math.random() * 6, vy = (math.random() - 0.5) * 3,
                life = 0.45, col = (math.random() < 0.6) and colors.orange or colors.brown,
            }
        end
    end

    for _, cl in ipairs(S.clouds) do
        cl.x = cl.x - cl.spd * curW.shipMul * dt
        if cl.x + cl.w < 1 then
            cl.x = stagePW + math.random(2, 12)
            cl.y = math.random(math.max(4, math.floor(stagePH * 0.28)), math.max(5, stagePH - 6))
        end
    end
    if curW.id == "storm" then
        for _, rn in ipairs(S.rain) do
            rn.x = rn.x - 18 * dt; rn.y = rn.y + 34 * dt
            if rn.y > stagePH - 3 or rn.x < 1 then rn.x = math.random(1, stagePW); rn.y = 1 end
        end
    end

    SKY.update(dt, stagePW, stagePH, curW)

    if not S.crate and math.random() < 0.004 then
        S.crate = { x = math.random(16, math.max(18, stagePW - 16)), y = 2, vy = 2.8, reward = math.floor(45 + getPassivePerSec() * 4.5) }
    elseif S.crate then
        S.crate.y = S.crate.y + S.crate.vy * dt
        if S.crate.y > stagePH - 3 then S.crate = nil end
    end

    for i = #S.particles, 1, -1 do
        local p = S.particles[i]; p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt; p.life = p.life - dt
        if p.life <= 0 then table.remove(S.particles, i) end
    end
    for i = #S.popups, 1, -1 do
        local pop = S.popups[i]; pop.y = pop.y - 3.6 * dt; pop.life = pop.life - dt
        if pop.life <= 0 then table.remove(S.popups, i) end
    end

    S.saveAcc = S.saveAcc + dt
    if S.saveAcc >= CONFIG.AUTO_SAVE_SEC then
        S.saveAcc = 0
        SKY.saveGame()
    end
end


function SKY.steerShip(dir)
    if dir == "L" then
        S.helmSteer = clamp((S.helmSteer or 0) - 0.5, -1, 1)
        setNotice("◀ 左满舵转向 · 航向 " .. math.floor(S.heading or 0) .. "°", colors.cyan, 1.4)
    elseif dir == "R" then
        S.helmSteer = clamp((S.helmSteer or 0) + 0.5, -1, 1)
        setNotice("▶ 右满舵转向 · 航向 " .. math.floor(S.heading or 0) .. "°", colors.cyan, 1.4)
    else
        S.helmSteer = 0
        setNotice("▲ 舵轮回正 · 稳定巡航", colors.lime, 1.4)
    end
    playSfx("tick")
end

end
