-- ============================================================
-- 莫奈云港 · 模块 8: skyport/salvage.lua
-- 云海残骸声纳打捞仪 (亚像素声纳扫描 + 摆锤绞盘抓取 + 雷暴矿规避 + 3系工业升级)
-- ============================================================
return function(_ENV)

-- 6 类云海打捞目标配置 (按稀有度/重量/收益/联动奖励区分)
local TARGET_DEFS = {
    {
        id = "blackbox", name = "失落黑匣子", short = "黑匣",
        col = colors.cyan, rim = colors.white,
        r = 3, weight = 1.25, minVal = 145, maxVal = 260,
        minDepth = 0.42, maxDepth = 0.90, chance = 14,
        desc = "高价航空黑匣子 + 顺带破译空域行情"
    },
    {
        id = "gold_crate", name = "沉没金砖箱", short = "金砖",
        col = colors.yellow, rim = colors.orange,
        r = 4, weight = 2.15, minVal = 230, maxVal = 420,
        minDepth = 0.55, maxDepth = 0.92, chance = 11,
        desc = "极重贵金属货柜，收益最高但收钩很慢"
    },
    {
        id = "engine_core", name = "古董涡轮核", short = "涡轮",
        col = colors.orange, rim = colors.yellow,
        r = 3, weight = 1.60, minVal = 160, maxVal = 280,
        minDepth = 0.35, maxDepth = 0.85, chance = 15,
        desc = "稀有引擎核心，额外修复引擎 +8%"
    },
    {
        id = "supply_pod", name = "军用空投舱", short = "空投",
        col = colors.lime, rim = colors.white,
        r = 3, weight = 0.95, minVal = 65, maxVal = 120,
        minDepth = 0.22, maxDepth = 0.72, chance = 22,
        desc = "轻盈补给舱，额外送燃油 +6 与随机背包道具"
    },
    {
        id = "scrap_plate", name = "铆钉废钢板", short = "废钢",
        col = colors.lightGray, rim = colors.white,
        r = 3, weight = 0.85, minVal = 35, maxVal = 75,
        minDepth = 0.20, maxDepth = 0.68, chance = 22,
        desc = "常见残骸钢板，回收并修补船体 +5%"
    },
    {
        id = "storm_mine", name = "漂浮雷暴矿", short = "雷矿",
        col = colors.red, rim = colors.orange,
        r = 3, weight = 1.00, minVal = 0, maxVal = 0,
        minDepth = 0.28, maxDepth = 0.86, chance = 16,
        isMine = true,
        desc = "高危静电雷矿！抓中会引爆断缆并损伤船体"
    },
}

local BAG_BONUS_POOL = {
    { id = "jerrycan",   name = "备用油桶" },
    { id = "kit",        name = "应急修补包" },
    { id = "painkiller", name = "止痛片" },
    { id = "beer",       name = "冰镇啤酒" },
    { id = "bandage",    name = "急救绷带" },
}

local SALVAGE_UPGRADES = {
    { id = "winchLv", name = "绞盘电机", base = 220, scale = 1.75, maxLv = 5, desc = "收放缆速度+22%/级" },
    { id = "sonarLv", name = "声纳阵列", base = 260, scale = 1.80, maxLv = 5, desc = "扫频范围+高价残骸率" },
    { id = "clawLv",  name = "磁力抓爪", base = 240, scale = 1.78, maxLv = 5, desc = "抓取判定+价值+15%/级" },
}

-- 懒加载状态 (零存档兼容性风险)
local function ensureSalvageState()
    if not S then return nil end
    if type(S.salvage) ~= "table" then S.salvage = {} end
    local sv = S.salvage
    if sv.winchLv     == nil then sv.winchLv     = 1 end
    if sv.sonarLv     == nil then sv.sonarLv     = 1 end
    if sv.clawLv      == nil then sv.clawLv      = 1 end
    if sv.totalProfit == nil then sv.totalProfit = 0 end
    if sv.totalCaught == nil then sv.totalCaught = 0 end
    if sv.bestCatch   == nil then sv.bestCatch   = 0 end
    if sv.combo       == nil then sv.combo       = 0 end
    if sv.state       == nil then sv.state       = "swing" end
    if sv.angle       == nil then sv.angle       = 0 end
    if sv.swingPhase  == nil then sv.swingPhase  = 0 end
    if sv.cableLen    == nil then sv.cableLen    = 0 end
    if sv.maxCable    == nil then sv.maxCable    = 1.0 end
    if sv.turboOn     == nil then sv.turboOn     = false end
    if sv.stunLeft    == nil then sv.stunLeft    = 0 end
    if sv.pingRadius  == nil then sv.pingRadius  = -1 end
    if sv.pingCd      == nil then sv.pingCd      = 0 end
    if sv.pingReveal  == nil then sv.pingReveal  = 0 end
    if type(sv.targets) ~= "table" then sv.targets = {} end
    if type(sv.logs)    ~= "table" then sv.logs    = {} end
    return sv
end

local function pushSalvageLog(sv, txt, col)
    table.insert(sv.logs, 1, { txt = txt, col = col or colors.white })
    while #sv.logs > 5 do table.remove(sv.logs) end
end

local function pickTargetDef(sonarLv, forceMine)
    if forceMine then
        for _, d in ipairs(TARGET_DEFS) do if d.isMine then return d end end
    end
    local total = 0
    local weights = {}
    for i, d in ipairs(TARGET_DEFS) do
        local w = d.chance
        if d.id == "blackbox" or d.id == "gold_crate" or d.id == "engine_core" then
            w = w + (sonarLv - 1) * 3
        elseif d.isMine then
            w = math.max(8, w - (sonarLv - 1) * 1)
        end
        weights[i] = w
        total = total + w
    end
    local roll = math.random() * total
    local acc = 0
    for i, d in ipairs(TARGET_DEFS) do
        acc = acc + weights[i]
        if roll <= acc then return d end
    end
    return TARGET_DEFS[1]
end

-- 生成一片全新的云海残骸区 (8~11 个目标, 避开重叠)
function SKY.spawnSalvageField(freeSpawn)
    local sv = ensureSalvageState()
    if not sv then return end
    if not freeSpawn then
        local fuelCost = 3
        if S.shipSys and (S.shipSys.fuel or 0) < fuelCost then
            setNotice("燃油不足 3 单位，无法转移至新残骸区！", colors.red, 2.5)
            playSfx("alert")
            return
        end
        if S.shipSys then S.shipSys.fuel = math.max(0, (S.shipSys.fuel or 0) - fuelCost) end
    end

    local curNode = (S.worldMap and S.worldMap.curNode) or 1
    sv.fieldNode  = curNode
    sv.state      = "swing"
    sv.cableLen   = 0
    sv.caught     = nil
    sv.turboOn    = false
    sv.stunLeft   = 0
    sv.pingRadius = 0.02 -- 进入新区域自动发一发初始扫描波
    sv.pingReveal = 4.5
    sv.targets    = {}

    local count = 8 + math.min(3, math.floor((sv.sonarLv or 1) / 2))
    local placedMines = 0
    for i = 1, count do
        local wantMine = (i == count and placedMines == 0)
        local def = pickTargetDef(sv.sonarLv or 1, wantMine)
        if def.isMine then placedMines = placedMines + 1 end
        local nx, ny
        for _ = 1, 16 do
            nx = 0.12 + math.random() * 0.76
            ny = def.minDepth + math.random() * (def.maxDepth - def.minDepth)
            local ok = true
            for _, t in ipairs(sv.targets) do
                local dx, dy = t.nx - nx, t.ny - ny
                if (dx * dx + dy * dy) < 0.013 then ok = false; break end
            end
            if ok then break end
        end
        local baseVal = 0
        if not def.isMine then
            baseVal = math.random(def.minVal, def.maxVal)
        end
        sv.targets[#sv.targets + 1] = {
            def      = def,
            nx       = nx,
            ny       = ny,
            val      = baseVal,
            revealed = (sv.sonarLv >= 4 and def.isMine) or false,
            driftDir = (math.random() > 0.5) and 1 or -1,
            driftSpd = def.isMine and (0.018 + math.random() * 0.015) or (0.004 + math.random() * 0.005),
            phase    = math.random() * 6.28,
        }
    end
    if not freeSpawn then
        playSfx("tick")
        pushSalvageLog(sv, "已转移至新云海残骸区 (-3油)", colors.cyan)
    end
end

-- 发射一次主动声纳脉冲
function SKY.triggerSonarPing()
    local sv = ensureSalvageState()
    if not sv then return end
    if sv.pingCd > 0 then
        setNotice(string.format("声纳充能中 (%.1fs)", sv.pingCd), colors.yellow, 1.5)
        return
    end
    sv.pingRadius = 0.01
    sv.pingCd     = math.max(2.2, 5.0 - (sv.sonarLv - 1) * 0.6)
    sv.pingReveal = 7.0 + (sv.sonarLv - 1) * 1.5
    playSfx("tick")
    pushSalvageLog(sv, "发射声纳脉冲 · 锁定云底金属回波", colors.lime)
end

-- 放钩 / 涡轮急收 主按钮
function SKY.fireSalvageClaw()
    local sv = ensureSalvageState()
    if not sv then return end
    if #sv.targets == 0 then SKY.spawnSalvageField(true) end

    if sv.state == "stun" then
        setNotice("绞盘受雷暴干扰，正在重启！", colors.red, 1.5)
        return
    elseif sv.state == "swing" then
        sv.state    = "extend"
        sv.cableLen = 0.03
        sv.caught   = nil
        sv.turboOn  = false
        playSfx("tick")
    elseif sv.state == "retract" and not sv.turboOn then
        if S.shipSys and (S.shipSys.fuel or 0) >= 2 then
            S.shipSys.fuel = S.shipSys.fuel - 2
            sv.turboOn = true
            playSfx("profit")
            setNotice("⚡ 涡轮急收启动！(-2油, 速度2.4x)", colors.yellow, 1.8)
        else
            setNotice("燃油不足 2 单位，无法启动涡轮急收", colors.red, 1.8)
        end
    end
end

-- 升级打捞器模块
function SKY.buySalvageUpgrade(upgId)
    local sv = ensureSalvageState()
    if not sv then return end
    for _, u in ipairs(SALVAGE_UPGRADES) do
        if u.id == upgId then
            local lv = sv[u.id] or 1
            if lv >= u.maxLv then
                setNotice(u.name .. " 已达最高级！", colors.yellow, 1.8)
                return
            end
            local cost = math.floor(u.base * (u.scale ^ (lv - 1)))
            if (S.cash or 0) < cost then
                setNotice("现金不足，需要 " .. fmtMoney(cost), colors.red, 2.0)
                playSfx("alert")
                return
            end
            S.cash = S.cash - cost
            sv[u.id] = lv + 1
            playSfx("profit")
            setNotice(u.name .. " 升级至 Lv" .. (lv + 1) .. "!", colors.lime, 2.2)
            pushSalvageLog(sv, "升级 " .. u.name .. " → Lv" .. (lv + 1), colors.yellow)
            return
        end
    end
end

-- 结算捞起的目标
local function settleCaughtTarget(sv, tgt)
    local d = tgt.def
    sv.combo = (sv.combo or 0) + 1
    local comboMul = math.min(2.0, 1.0 + (sv.combo - 1) * 0.15)
    local clawMul  = 1.0 + ((sv.clawLv or 1) - 1) * 0.15
    local gain     = math.floor(tgt.val * comboMul * clawMul + 0.5)

    S.cash = (S.cash or 0) + gain
    sv.totalProfit = (sv.totalProfit or 0) + gain
    sv.totalCaught = (sv.totalCaught or 0) + 1
    if gain > (sv.bestCatch or 0) then sv.bestCatch = gain end
    playSfx("profit")

    local extra = ""
    if d.id == "engine_core" and S.shipSys then
        S.shipSys.engHP = clamp((S.shipSys.engHP or 90) + 8, 5, 100)
        extra = " · 引擎+8%"
    elseif d.id == "scrap_plate" and S.shipSys then
        S.shipSys.hullHP = clamp((S.shipSys.hullHP or 90) + 5, 5, 100)
        extra = " · 船体+5%"
    elseif d.id == "supply_pod" then
        if S.shipSys then S.shipSys.fuel = (S.shipSys.fuel or 0) + 6 end
        local pick = BAG_BONUS_POOL[math.random(1, #BAG_BONUS_POOL)]
        if S.bag then S.bag[pick.id] = (S.bag[pick.id] or 0) + 1 end
        extra = " · +6油 & " .. pick.name
    elseif d.id == "blackbox" then
        extra = " · 破译黑匣密电!"
    end

    local msg = string.format("捞获 %s +%s (x%.2f)%s", d.name, fmtMoney(gain), comboMul, extra)
    setNotice(msg, d.col, 3.0)
    pushSalvageLog(sv, string.format("+%s %s%s", fmtMoney(gain), d.short, extra), d.col)
end

-- 20Hz 实时物理更新 (挂入主循环)
function SKY.updateSalvage(dt)
    local sv = ensureSalvageState()
    if not sv then return end

    if sv.pingCd > 0 then sv.pingCd = math.max(0, sv.pingCd - dt) end
    if sv.pingReveal > 0 then sv.pingReveal = math.max(0, sv.pingReveal - dt) end

    -- 只在打开打捞页面时推进高帧率摆锤与物理
    if S.page ~= 7 then return end

    local curNode = (S.worldMap and S.worldMap.curNode) or 1
    if #sv.targets == 0 or sv.fieldNode ~= curNode then
        SKY.spawnSalvageField(true)
    end

    -- 声纳波扩散并点亮沿途目标
    if sv.pingRadius >= 0 then
        sv.pingRadius = sv.pingRadius + dt * 0.72
        for _, t in ipairs(sv.targets) do
            local dist = math.sqrt((t.nx - 0.5) ^ 2 + (t.ny - 0.08) ^ 2)
            if dist <= sv.pingRadius then t.revealed = true end
        end
        if sv.pingRadius > 1.35 then sv.pingRadius = -1 end
    end

    -- 残骸与雷暴矿缓慢漂浮
    for _, t in ipairs(sv.targets) do
        t.phase = t.phase + dt * 2.2
        t.nx = t.nx + t.driftDir * t.driftSpd * dt
        if t.nx < 0.09 then t.nx = 0.09; t.driftDir = 1
        elseif t.nx > 0.91 then t.nx = 0.91; t.driftDir = -1 end
    end

    -- 触雷硬直倒计时
    if sv.state == "stun" then
        sv.stunLeft = sv.stunLeft - dt
        if sv.stunLeft <= 0 then
            sv.state = "swing"
            sv.cableLen = 0
        end
        return
    end

    local spdMul = 1.0 + ((sv.winchLv or 1) - 1) * 0.22
    local hitRad = 0.048 + ((sv.clawLv or 1) - 1) * 0.007

    if sv.state == "swing" then
        sv.swingPhase = sv.swingPhase + dt * (1.75 + (sv.winchLv - 1) * 0.08)
        sv.angle = math.sin(sv.swingPhase) * 1.18 -- ±67.6°
    elseif sv.state == "extend" then
        sv.cableLen = sv.cableLen + dt * 0.52 * spdMul
        local hx = 0.50 + math.sin(sv.angle) * sv.cableLen * 0.62
        local hy = 0.10 + math.cos(sv.angle) * sv.cableLen * 0.90

        -- 碰撞检测
        for idx, t in ipairs(sv.targets) do
            local dx, dy = hx - t.nx, hy - t.ny
            if math.sqrt(dx * dx + dy * dy) <= hitRad then
                table.remove(sv.targets, idx)
                if t.def.isMine then
                    -- 触雷爆炸！
                    sv.state    = "stun"
                    sv.stunLeft = 1.6
                    sv.cableLen = 0
                    sv.caught   = nil
                    sv.combo    = 0
                    if S.shipSys then
                        S.shipSys.hullHP = clamp((S.shipSys.hullHP or 90) - 12, 5, 100)
                        S.shipSys.engHP  = clamp((S.shipSys.engHP or 90) - 6, 5, 100)
                    end
                    playSfx("alert")
                    pulseRedstone(0.35)
                    setNotice("💥 抓中漂浮雷暴矿！缆绳熔断，船体-12% 引擎-6%", colors.red, 3.0)
                    pushSalvageLog(sv, "💥 触雷过载！连击清零 (船体-12%)", colors.red)
                    return
                else
                    sv.caught = t
                    sv.state  = "retract"
                    playSfx("tick")
                    return
                end
            end
        end

        -- 触底/出界则空钩收回
        if hx < 0.04 or hx > 0.96 or hy > 0.95 or sv.cableLen >= 1.05 then
            sv.state = "retract"
            sv.combo = 0
            playSfx("tick")
        end
    elseif sv.state == "retract" then
        local weight = (sv.caught and sv.caught.def.weight) or 0.72
        local turbo  = sv.turboOn and 2.4 or 1.0
        sv.cableLen = sv.cableLen - dt * (0.48 * spdMul * turbo / weight)
        if sv.cableLen <= 0.02 then
            sv.cableLen = 0
            sv.turboOn  = false
            if sv.caught then
                settleCaughtTarget(sv, sv.caught)
                sv.caught = nil
            end
            sv.state = "swing"
            -- 如果残骸区抓得只剩雷矿或 <=2 个，自动提示
            local nonMine = 0
            for _, t in ipairs(sv.targets) do if not t.def.isMine then nonMine = nonMine + 1 end end
            if nonMine == 0 then
                SKY.spawnSalvageField(true)
                pushSalvageLog(sv, "本区残骸已清空，自动巡航至新残骸带！", colors.lime)
            end
        end
    end
end

-- 点击事件处理 (挂入 handleClick)
function SKY.handleSalvageClick(id, d)
    if id == "salv_fire" or id == "salv_canvas" then
        SKY.fireSalvageClaw(); return true
    elseif id == "salv_ping" then
        SKY.triggerSonarPing(); return true
    elseif id == "salv_move" then
        SKY.spawnSalvageField(false); return true
    elseif id == "salv_upg" then
        SKY.buySalvageUpgrade(d); return true
    elseif id == "salv_back" then
        S.page = 6; S.cabinTab = "cockpit"; S.portStage = "apron"; playSfx("tick"); return true
    end
    return false
end

-- ============================================================
-- 主渲染页: Prism Horizon 非对称双浮岛声纳打捞台
-- ============================================================
local sonarCv = nil

function SKY.renderPageSalvage(bodyY, bodyH)
    local sv = ensureSalvageState()
    if not sv then return end
    local curN = SKY.MAP_NODES[(S.worldMap and S.worldMap.curNode) or 1] or SKY.MAP_NODES[1]
    if curN.role ~= "salvage_port" then S.page = 6; S.cabinTab = "cockpit"; return end
    local _, biomeName = SKY.getBiome(curN.x, curN.y)

    local isWide = (W >= 68)
    local leftW  = isWide and math.floor(W * 0.62) or (W - 2)
    local rightX = leftW + 3
    local rightW = W - rightX

    -- ========== [左浮岛] 亚像素云海声纳与绞盘实景屏 ==========
    local leftTitle = string.format("⚓ 云海残骸声纳仪 · %s (%s)", curN.short or curN.name, biomeName)
    local rightTag  = (sv.state == "stun") and "⚠ 雷暴过载" or string.format("连击 x%.2f", math.min(2.0, 1.0 + math.max(0, sv.combo - 1) * 0.15))
    local tagCol    = (sv.state == "stun") and colors.red or (sv.combo >= 3 and colors.yellow or colors.lime)
    drawCard(2, bodyY, leftW, bodyH, colors.black, colors.black, leftTitle, colors.cyan, rightTag, tagCol, colors.cyan)

    local cvX = 3
    local cvY = bodyY + 1
    local cvW = math.max(16, leftW - 2)
    local cvH = math.max(8, bodyH - 3)
    if not sonarCv or sonarCv.cw ~= cvW or sonarCv.ch ~= cvH then
        sonarCv = SubCanvas.new(cvW, cvH, colors.black)
    else
        sonarCv:clear(colors.black)
    end

    local pw, ph = sonarCv.pw, sonarCv.ph
    -- 1. 云海深度分层背景 (越深越暗，含轻微亚像素抖动层)
    local band1 = math.floor(ph * 0.34)
    local band2 = math.floor(ph * 0.68)
    sonarCv:ditherRect(1, band1, pw, 3, colors.blue, colors.black, 0.35)
    sonarCv:ditherRect(1, band2, pw, 3, colors.gray, colors.black, 0.30)

    -- 2. 深度标尺刻度与中心声纳网格
    for d = 1, 3 do
        local ly = math.floor(ph * (0.25 * d))
        for gx = 3, pw - 2, 6 do sonarCv:set(gx, ly, colors.gray) end
    end
    local shipX = math.floor(pw * 0.50)
    local shipY = math.max(4, math.floor(ph * 0.09))

    -- 3. 声纳扩散圆环
    if sv.pingRadius >= 0 then
        local pr = math.floor(sv.pingRadius * math.min(pw, ph) * 0.85)
        if pr > 2 then
            sonarCv:circle(shipX, shipY, pr, colors.lime)
            if pr > 4 then sonarCv:circle(shipX, shipY, pr - 2, colors.cyan) end
        end
    end

    -- 4. 顶部悬浮母船轮廓
    sonarCv:rect(shipX - 7, shipY - 2, 15, 3, colors.lightBlue)
    sonarCv:rect(shipX - 4, shipY - 3, 9, 2, colors.white)
    sonarCv:rect(shipX - 2, shipY + 1, 5, 2, colors.orange)

    -- 5. 云底目标 (未扫描为微弱闪烁回波，扫描后显现彩色轮廓！)
    local showAll = (sv.pingReveal > 0)
    for _, t in ipairs(sv.targets) do
        local tx = math.floor(t.nx * pw)
        local ty = math.floor(t.ny * ph)
        local pulse = (math.sin(t.phase) > 0)
        if t.revealed or showAll then
            local d = t.def
            if d.isMine then
                sonarCv:fillCircle(tx, ty, 3, pulse and colors.red or colors.orange)
                sonarCv:set(tx - 4, ty, colors.red); sonarCv:set(tx + 4, ty, colors.red)
                sonarCv:set(tx, ty - 4, colors.red); sonarCv:set(tx, ty + 4, colors.red)
            elseif d.id == "gold_crate" then
                sonarCv:rect(tx - 3, ty - 2, 7, 5, d.col)
                sonarCv:rect(tx - 2, ty - 1, 5, 3, d.rim)
            elseif d.id == "blackbox" then
                sonarCv:rect(tx - 3, ty - 2, 6, 4, d.col)
                sonarCv:set(tx, ty, pulse and colors.white or colors.orange)
            else
                sonarCv:fillCircle(tx, ty, d.r, d.col)
                sonarCv:set(tx - 1, ty - 1, d.rim)
            end
        else
            -- 未探测时仅显示隐约声纳回波点
            if pulse then
                sonarCv:set(tx, ty, colors.cyan)
                sonarCv:set(tx + 1, ty, colors.blue)
            else
                sonarCv:set(tx, ty, colors.gray)
            end
        end
    end

    -- 6. 绘制摆动机械缆绳与三爪抓钩
    local drawLen = (sv.state == "swing") and 0.10 or sv.cableLen
    local hx = math.floor(shipX + math.sin(sv.angle) * drawLen * pw * 0.62)
    local hy = math.floor(shipY + 2 + math.cos(sv.angle) * drawLen * ph * 0.90)
    if sv.state == "stun" then
        -- 雷暴过载闪烁红弧
        sonarCv:circle(shipX, shipY + 3, 5, colors.red)
    else
        local cableCol = sv.turboOn and colors.yellow or colors.lightGray
        sonarCv:line(shipX, shipY + 2, hx, hy, cableCol)
        -- 抓钩本体
        local clawCol = sv.caught and colors.lime or colors.orange
        sonarCv:rect(hx - 1, hy - 1, 3, 2, clawCol)
        sonarCv:line(hx - 1, hy + 1, hx - 3, hy + 3, clawCol)
        sonarCv:line(hx + 1, hy + 1, hx + 3, hy + 3, clawCol)
        -- 如果抓到了目标，画在抓爪上随缆绳上升！
        if sv.caught then
            sonarCv:fillCircle(hx, hy + 3, sv.caught.def.r, sv.caught.def.col)
        end
    end

    sonarCv:render(cvX, cvY)
    addHit("salv_canvas", cvX, cvY, cvW, cvH)

    -- 底部操作提示条 (紧贴声纳屏底缘)
    local hintY = bodyY + bodyH - 2
    local hintTxt = (sv.state == "swing") and "轻触声纳屏任意处 或 点右侧【放钩抓捕】发射抓钩"
        or ((sv.state == "retract") and "回收中！可点【涡轮急收】(-2油) 加速拉起重载"
        or ((sv.state == "extend") and "抓钩下潜中… 避开红色闪烁雷暴矿！" or "⚡ 雷暴电磁过载重启中…"))
    drawText(cvX, hintY, hintTxt, colors.lightBlue, colors.black, cvW, "center")

    -- 窄屏时把主控制钮叠在底行
    if not isWide then
        local bw = math.floor((W - 6) / 3)
        drawKeycap("salv_fire", 2, bodyY + bodyH - 1, bw, sv.state == "retract" and "⚡急收" or "⬇放钩", colors.black, colors.orange)
        drawKeycap("salv_ping", 3 + bw, bodyY + bodyH - 1, bw, "◎声纳", colors.black, colors.lime)
        drawKeycap("salv_move", 4 + bw * 2, bodyY + bodyH - 1, math.max(5, bw - 6), "↻换区", colors.white, colors.blue)
        drawKeycap("salv_back", W - 6, bodyY + bodyH - 1, 5, "◀回港", colors.white, colors.lightGray)
        return
    end

    -- ========== [右浮岛] 工业绞盘操控台 + 3系升级 + 打捞日志 ==========
    -- 1) 顶部遥测卡 (4行)
    local rY = bodyY
    local telH = 5
    drawCard(rightX, rY, rightW, telH, colors.gray, colors.black, "◎ 声纳遥测", colors.yellow, fmtMoney(S.cash or 0), colors.lime)
    local depthM = math.floor((sv.cableLen or 0) * 800)
    drawText(rightX + 1, rY + 1, string.format("缆深:%3dm  燃油:%d", depthM, math.floor((S.shipSys and S.shipSys.fuel) or 0)), colors.white, colors.gray, rightW - 2)
    drawText(rightX + 1, rY + 2, string.format("累计:%d件  收益:%s", sv.totalCaught or 0, fmtMoney(sv.totalProfit or 0)), colors.cyan, colors.gray, rightW - 2)
    drawSubBar(rightX + 1, rY + 3, rightW - 2, clamp(sv.cableLen or 0, 0, 1), colors.orange, colors.black, colors.gray, true)

    -- 2) 核心操纵按钮区 (5行)
    local actY = rY + telH + 1
    local mainLbl = (sv.state == "retract") and "⚡ 涡轮急收 (-2油)" or "⬇ 放钩抓捕 [点击]"
    local mainSub = (sv.state == "retract") and "重载加速 2.4x" or "瞄准摆角发射抓钩"
    local mainBg  = (sv.state == "retract") and colors.yellow or colors.orange
    drawSquircle("salv_fire", rightX, actY, rightW, 2, mainLbl, mainSub, mainBg, colors.black, colors.black, colors.black)

    local pingLbl = (sv.pingCd > 0) and string.format("充%.0fs", math.ceil(sv.pingCd)) or "◎声纳"
    local w3 = math.floor((rightW - 2) / 3)
    drawKeycap("salv_ping", rightX, actY + 3, w3, pingLbl,
        (sv.pingCd > 0) and colors.lightGray or colors.black,
        (sv.pingCd > 0) and colors.gray or colors.lime)
    drawKeycap("salv_move", rightX + w3 + 1, actY + 3, w3, "↻换区-3油", colors.white, colors.blue)
    drawKeycap("salv_back", rightX + (w3 + 1) * 2, actY + 3, rightW - (w3 + 1) * 2, "◀回停机坪", colors.white, colors.lightGray)

    -- 3) 3系打捞器升级卡 (剩余空间上半)
    local upgY = actY + 5
    local remH = (bodyY + bodyH) - upgY
    local upgH = math.min(6, math.max(5, math.floor(remH * 0.55)))
    if upgH >= 5 then
        drawCard(rightX, upgY, rightW, upgH, colors.gray, colors.black, "⚙ 打捞器升级", colors.orange)
        for i, u in ipairs(SALVAGE_UPGRADES) do
            local ly = upgY + i
            if ly < upgY + upgH - 1 then
                local lv = sv[u.id] or 1
                local cost = math.floor(u.base * (u.scale ^ (lv - 1)))
                local txt = string.format("%s Lv%d", u.name, lv)
                drawText(rightX + 1, ly, txt, colors.white, colors.gray, rightW - 10)
                local btnTxt = (lv >= u.maxLv) and "MAX" or fmtMoney(cost)
                local canBuy = (lv < u.maxLv) and ((S.cash or 0) >= cost)
                drawKeycap("salv_upg", rightX + rightW - 9, ly, 8, btnTxt,
                    canBuy and colors.black or colors.lightGray,
                    canBuy and colors.yellow or colors.black, nil, u.id)
            end
        end
    end

    -- 4) 实时打捞战利品日志 (底部剩余空间)
    local logY = upgY + upgH + 1
    local logH = (bodyY + bodyH) - logY
    if logH >= 4 then
        drawCard(rightX, logY, rightW, logH, colors.black, colors.black, "✦ 打捞日志", colors.lightBlue)
        if #sv.logs == 0 then
            drawText(rightX + 1, logY + 1, "点【声纳脉冲】扫出云底残骸，避开红雷！", colors.lightGray, colors.black, rightW - 2)
        else
            for i = 1, math.min(#sv.logs, logH - 2) do
                local item = sv.logs[i]
                drawText(rightX + 1, logY + i, item.txt, item.col, colors.black, rightW - 2)
            end
        end
    end
end

end
