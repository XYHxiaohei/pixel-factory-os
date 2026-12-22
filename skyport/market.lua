-- ============================================================
-- 莫奈云港 · 车间 4：金融交易与量化引擎
-- 盘口、期权、回测、ETF、并购、开平仓、机器人、AI对手
-- ============================================================
return function(_ENV)

-- ============================================================
-- [8. 交易引擎、盘口控盘、期权、配对套利、回测仪 & AI 对手基金]
-- ============================================================
function refreshOrderBook(idx)
    local m, c = S.market[idx], COMMODITIES[idx]
    local bk = m.book
    local p = m.price
    local spread = math.max(0.002, c.vol * 0.08)
    bk.bids = {}; bk.asks = {}
    local baseDepth = math.max(8, math.floor(18 + (6 - idx) * 6 + math.random(0, 12)))
    for lvl = 1, 3 do
        local step = spread * lvl
        local bQty = math.floor(baseDepth * (0.7 + math.random() * 0.9) * (1 + (lvl - 1) * 0.35))
        local aQty = math.floor(baseDepth * (0.7 + math.random() * 0.9) * (1 + (lvl - 1) * 0.35))
        bk.bids[lvl] = { p = clamp(p * (1 - step), c.minP, c.maxP), q = bQty }
        bk.asks[lvl] = { p = clamp(p * (1 + step), c.minP, c.maxP), q = aQty }
    end
    if bk.whale then
        bk.whale.left = bk.whale.left - 0.45
        if bk.whale.left <= 0 then
            bk.whale = nil
        else
            local lv = bk.whale.lvl
            if bk.whale.side == "bid" and bk.bids[lv] then bk.bids[lv].q = bk.bids[lv].q + bk.whale.qty
            elseif bk.whale.side == "ask" and bk.asks[lv] then bk.asks[lv].q = bk.asks[lv].q + bk.whale.qty end
        end
    elseif math.random() < 0.055 then
        local wSide = (math.random() < 0.5) and "bid" or "ask"
        local wQty = math.floor(baseDepth * (2.6 + math.random() * 1.8))
        bk.whale = { side = wSide, lvl = math.random(1, 2), qty = wQty, left = math.random(10, 18) }
    end
end

-- 资金控盘：计算吃单滑点、价格冲击并检测是否击穿 AI 基金止损线
function applyMarketImpact(idx, side, qty, isBot)
    local m, c = S.market[idx], COMMODITIES[idx]
    local bk = m.book
    local topDepth = 20
    if side == "long" and bk.asks[1] then topDepth = math.max(6, bk.asks[1].q + (bk.asks[2] and bk.asks[2].q or 0))
    elseif side == "short" and bk.bids[1] then topDepth = math.max(6, bk.bids[1].q + (bk.bids[2] and bk.bids[2].q or 0)) end

    local ratio = qty / topDepth
    local slippage = clamp(ratio * 0.014, 0, 0.025)
    local impact = clamp(ratio * 0.042, 0.001, 0.060)
    local dir = (side == "long") and 1 or -1

    -- 若撞上巨鲸冰山墙，吸收部分冲击
    if bk.whale and ((side == "long" and bk.whale.side == "ask") or (side == "short" and bk.whale.side == "bid")) then
        if qty >= bk.whale.qty * 0.55 then
            bk.whale = nil
            impact = impact * 1.35
            if not isBot then setNotice("巨鲸挂单墙被砸穿! " .. c.name .. " 加速突破", colors.orange, 3.0) end
        else
            impact = impact * 0.45
        end
    end

    m.price = clamp(m.price * (1 + dir * impact), c.minP, c.maxP)
    m.momentum = m.momentum + dir * impact * 0.55

    -- 猎杀 AI 对手基金止损线
    if not isBot and qty >= 6 then
        for _, rv in ipairs(S.rivals) do
            local rp = rv.pos[idx] or 0
            if rp ~= 0 and rv.cost[idx] > 0 then
                local rRet = (rp > 0) and ((m.price - rv.cost[idx]) / rv.cost[idx]) or ((rv.cost[idx] - m.price) / rv.cost[idx])
                if rRet <= -0.075 then
                    local val = (rp > 0) and (rp * m.price) or ((-rp) * (2 * rv.cost[idx] - m.price))
                    rv.cash = rv.cash + math.max(0, val)
                    rv.pos[idx] = 0; rv.cost[idx] = 0
                    m.price = clamp(m.price * (1 + dir * 0.018), c.minP, c.maxP)
                    setNotice("控盘猎杀! 击穿 [" .. rv.name .. "] 止损线引发踩踏", colors.yellow, 4.2)
                    playSfx("gold")
                    unlockAchievement("hunt_ai")
                    break
                end
            end
        end
    end
    return slippage
end

function buyOption(idx, optType)
    local m, c = S.market[idx], COMMODITIES[idx]
    if m.haltLeft and m.haltLeft > 0 then
        setNotice(c.name .. " 熔断冷静中，暂不可买入期权", colors.red, 2.2); return
    end
    if #S.options >= 4 then
        setNotice("期权持仓已达上限 (4份)", colors.brown, 2.2); return
    end
    local prem = clamp(math.floor(S.cash * 0.08), 18, 2500)
    if S.cash < prem then
        setNotice("现金不足，无法支付权利金 " .. fmtMoney(prem), colors.red, 2.2); return
    end
    S.cash = S.cash - prem
    local strike = (optType == "call") and clamp(m.price * 1.032, c.minP, c.maxP) or clamp(m.price * 0.968, c.minP, c.maxP)
    S.options[#S.options + 1] = {
        commIdx = idx, kind = optType, strike = strike, prem = prem, left = 30.0, total = 30.0,
    }
    setNotice(string.format("买入30s%s期权 %s 行权%s 权利金%s",
        optType == "call" and "看涨" or "看跌", c.name, fmtPrice(strike), fmtMoney(prem)),
        optType == "call" and colors.yellow or colors.pink, 3.0)
    playSfx("tick")
end

function updateOptions(dt)
    for i = #S.options, 1, -1 do
        local op = S.options[i]
        op.left = op.left - dt
        if op.left <= 0 then
            local m, c = S.market[op.commIdx], COMMODITIES[op.commIdx]
            local itm = (op.kind == "call" and m.price > op.strike) or (op.kind == "put" and m.price < op.strike)
            if itm then
                local dist = math.abs(m.price - op.strike) / math.max(0.01, op.strike)
                local maxM = (S.ach and S.ach.opt_5x) and 10.0 or 8.0
                local mult = clamp(2.1 + dist * 34, 2.1, maxM)
                local payout = math.floor(op.prem * mult * ((S.museum and S.museum.quant_monolith) and 1.15 or 1.0))
                recordHofTrade(payout - op.prem, c.name .. (op.kind == "call" and "看涨期权" or "看跌期权"))
                if mult >= 4.0 then unlockAchievement("opt_5x") end
                local net = payout - op.prem
                S.cash = S.cash + payout
                S.realizedPnL = S.realizedPnL + net
                m.realized = m.realized + net
                setNotice(string.format("期权行权大赚! %s %s %.1fx 入账 %s",
                    c.name, op.kind == "call" and "看涨" or "看跌", mult, fmtMoney(payout)), colors.yellow, 4.2)
                playSfx("gold"); pulseRedstone(2.0)
            else
                S.realizedPnL = S.realizedPnL - op.prem
                m.realized = m.realized - op.prem
                setNotice(string.format("期权到期归零 · %s %s 损失权利金 %s",
                    c.name, op.kind == "call" and "看涨" or "看跌", fmtMoney(op.prem)), colors.brown, 2.8)
            end
            table.remove(S.options, i)
        end
    end
end

-- 历史 K 线回测内核 (支持指定参数表，供回测仪与遗传自动寻优共用)
function simulateBacktestParams(p)
    local b = p
    local cash = 1000.0
    local initCash = 1000.0
    local pos, cost, anchor = {}, {}, {}
    local minLen = 240
    for i = 1, #COMMODITIES do
        pos[i] = 0; cost[i] = 0; anchor[i] = 0
        minLen = math.min(minLen, #S.market[i].candles)
    end
    if minLen < 25 then
        setNotice("历史K线不足，稍后再试回测", colors.brown, 2.2); return
    end

    local trades, wins, closes = 0, 0, 0
    local peak, maxDD = initCash, 0
    local curve = {}
    local rets = {}
    local prevEq = initCash
    local feeR = getFeeRate()

    for t = 18, minLen do
        for idx = 1, #COMMODITIES do
            local pc = b.perComm[idx]
            if pc and pc.enabled then
                local cds = S.market[idx].candles
                local p = cds[t].c
                if anchor[idx] == 0 then anchor[idx] = p end

                -- 快速计算 MA5, MA15, RSI9
                local s5, s15, g, l = 0, 0, 0, 0
                for k = t - 4, t do s5 = s5 + cds[k].c end
                for k = t - 14, t do s15 = s15 + cds[k].c end
                for k = t - 8, t do
                    local d = cds[k].c - cds[k - 1].c
                    if d > 0 then g = g + d else l = l - d end
                end
                local ma5, ma15 = s5 / 5, s15 / 15
                local rsi = (l == 0) and 100 or (100 - 100 / (1 + g / l))

                -- 止盈止损检查
                if pos[idx] ~= 0 and cost[idx] > 0 then
                    local isL = pos[idx] > 0
                    local pnlPct = isL and ((p - cost[idx]) / cost[idx] * 100) or ((cost[idx] - p) / cost[idx] * 100)
                    if pnlPct >= b.tpPct or (b.slPct > 0 and pnlPct <= -b.slPct) then
                        local q = math.abs(pos[idx])
                        local val = isL and (q * p) or (q * (2 * cost[idx] - p))
                        local net = val - q * p * feeR - q * cost[idx]
                        cash = cash + math.max(0, val - q * p * feeR)
                        pos[idx] = 0; cost[idx] = 0; anchor[idx] = p
                        trades = trades + 1; closes = closes + 1
                        if net >= 0 then wins = wins + 1 end
                    end
                end

                local strat = STRATEGIES[pc.stratIdx].id
                local budget = cash * (b.allocPct / 100)
                local buyQ = math.floor(budget / math.max(0.01, p * (1 + feeR)))

                local want = 0 -- 1=openLong, -1=openShort, 2=close
                if strat == "rsi" then
                    if pos[idx] == 0 and rsi <= b.rsiBuy then want = 1
                    elseif pos[idx] == 0 and b.allowShort and rsi >= b.rsiSell then want = -1
                    elseif pos[idx] > 0 and rsi >= b.rsiSell then want = 2
                    elseif pos[idx] < 0 and rsi <= b.rsiBuy then want = 2 end
                elseif strat == "ma" then
                    if pos[idx] == 0 and ma5 > ma15 * 1.008 and rsi < 72 then want = 1
                    elseif pos[idx] == 0 and b.allowShort and ma5 < ma15 * 0.992 and rsi > 28 then want = -1
                    elseif pos[idx] > 0 and ma5 < ma15 * 0.994 then want = 2
                    elseif pos[idx] < 0 and ma5 > ma15 * 1.006 then want = 2 end
                elseif strat == "grid" then
                    local chg = (p - anchor[idx]) / anchor[idx] * 100
                    if pos[idx] == 0 and chg <= -b.gridStep then want = 1
                    elseif pos[idx] > 0 and chg >= b.gridStep then want = 2 end
                elseif strat == "pair" then
                    local pidx = PAIR_PARTNER[idx] or 1
                    local pc_p = S.market[pidx].candles[t].c
                    local spread = (p / COMMODITIES[idx].base) - (pc_p / COMMODITIES[pidx].base)
                    if pos[idx] == 0 and spread <= -0.07 then want = 1
                    elseif pos[idx] == 0 and b.allowShort and spread >= 0.07 then want = -1
                    elseif pos[idx] ~= 0 and math.abs(spread) <= 0.02 then want = 2 end
                elseif strat == "event" then
                    if pos[idx] == 0 and math.abs(p - cds[t - 1].c) / cds[t - 1].c > 0.028 then
                        want = (p > cds[t - 1].c) and 1 or (b.allowShort and -1 or 0)
                    elseif pos[idx] ~= 0 and t % 6 == 0 then want = 2 end
                end

                if want == 1 and buyQ >= 1 then
                    cash = cash - buyQ * p * (1 + feeR); pos[idx] = buyQ; cost[idx] = p; anchor[idx] = p; trades = trades + 1
                elseif want == -1 and buyQ >= 1 then
                    cash = cash - buyQ * p * (1 + feeR); pos[idx] = -buyQ; cost[idx] = p; anchor[idx] = p; trades = trades + 1
                elseif want == 2 and pos[idx] ~= 0 then
                    local isL = pos[idx] > 0; local q = math.abs(pos[idx])
                    local val = isL and (q * p) or (q * (2 * cost[idx] - p))
                    local net = val - q * p * feeR - q * cost[idx]
                    cash = cash + math.max(0, val - q * p * feeR)
                    pos[idx] = 0; cost[idx] = 0; anchor[idx] = p
                    trades = trades + 1; closes = closes + 1
                    if net >= 0 then wins = wins + 1 end
                end
            end
        end

        local eq = cash
        for i = 1, #COMMODITIES do
            local p = S.market[i].candles[t].c
            if pos[i] > 0 then eq = eq + pos[i] * p
            elseif pos[i] < 0 then eq = eq + (-pos[i]) * math.max(0, 2 * cost[i] - p) end
        end
        if eq > peak then peak = eq end
        local dd = (peak > 0) and ((peak - eq) / peak * 100) or 0
        if dd > maxDD then maxDD = dd end
        rets[#rets + 1] = (eq - prevEq) / math.max(1, prevEq)
        prevEq = eq
        curve[#curve + 1] = eq
    end

    local meanR = 0
    for _, r in ipairs(rets) do meanR = meanR + r end
    meanR = (#rets > 0) and (meanR / #rets) or 0
    local varR = 0
    for _, r in ipairs(rets) do varR = varR + (r - meanR) ^ 2 end
    local stdR = (#rets > 1) and math.sqrt(varR / (#rets - 1)) or 0
    local sharpe = (stdR > 1e-6) and clamp((meanR / stdR) * math.sqrt(60), -9.9, 9.9) or 0
    local finalEq = curve[#curve] or initCash
    local retPct = (finalEq - initCash) / initCash * 100
    local wr = (closes > 0) and math.floor(wins / closes * 100) or 0

    return {
        bars = minLen - 17, retPct = retPct, winRate = wr, trades = trades,
        maxDD = maxDD, sharpe = sharpe, curve = curve, preset = b.activePreset or "C",
    }
end

function runBacktest()
    local res = simulateBacktestParams(S.bot)
    if not res then return end
    S.backtest = res
    S.quantRightTab = "bt"
    setNotice(string.format("回测完成 (%d根K线) · 收益 %s · 夏普 %.2f", res.bars, fmtPct(res.retPct), res.sharpe),
        res.retPct >= 0 and colors.lime or colors.red, 3.5)
    playSfx(res.retPct >= 0 and "profit" or "tick")
end

-- 量化自动进化器：对当前历史 K 线执行 20 组参数变异搜索，挑选夏普最高解一键填入
function runAutoOptimizer()
    local b = S.bot
    local bestRes = simulateBacktestParams(b)
    if not bestRes then return end
    local function scoreOf(r) return r.sharpe * 14 + r.retPct * 0.8 - r.maxDD * 0.45 + (r.trades >= 4 and 4 or -6) end
    local bestScore = scoreOf(bestRes)
    local bestP = {
        allocPct = b.allocPct, tpPct = b.tpPct, slPct = b.slPct,
        rsiBuy = b.rsiBuy, rsiSell = b.rsiSell, gridStep = b.gridStep,
        allowShort = b.allowShort, perComm = b.perComm, activePreset = b.activePreset,
    }

    for _ = 1, 20 do
        local cand = {
            allocPct = clamp(bestP.allocPct + math.random(-2, 2) * 10, 10, 80),
            tpPct    = clamp(bestP.tpPct + math.random(-4, 4) * 2, 6, 48),
            slPct    = clamp(bestP.slPct + math.random(-3, 3) * 2, 4, 24),
            rsiBuy   = clamp(bestP.rsiBuy + math.random(-3, 3) * 3, 18, 42),
            rsiSell  = clamp(bestP.rsiSell + math.random(-3, 3) * 3, 58, 82),
            gridStep = clamp(bestP.gridStep + math.random(-2, 2), 2, 12),
            allowShort = b.allowShort, perComm = b.perComm, activePreset = b.activePreset,
        }
        local r = simulateBacktestParams(cand)
        if r then
            local sc = scoreOf(r)
            if sc > bestScore then
                bestScore = sc; bestRes = r; bestP = cand
            end
        end
    end

    b.allocPct = bestP.allocPct; b.tpPct = bestP.tpPct; b.slPct = bestP.slPct
    b.rsiBuy = bestP.rsiBuy; b.rsiSell = bestP.rsiSell; b.gridStep = bestP.gridStep
    bestRes.optimized = true
    S.backtest = bestRes
    S.quantRightTab = "bt"
    setNotice(string.format("进化寻优完成(20代) · 收益%s 夏普%.2f 已自动填入!", fmtPct(bestRes.retPct), bestRes.sharpe), colors.yellow, 4.2)
    playSfx("gold")
end

-- 云港综合指数 ETF (SKY-5) 交易
function tradeEtf(action)
    local idxP = getSkyIndex()
    local e = S.etf
    if action == "close" then
        if e.pos == 0 then setNotice("当前未持有 SKY-5 指数仓位", colors.brown, 2.0); return end
        local pnl = getEtfUnrealized()
        local fee = math.abs(e.pos) * idxP * getFeeRate()
        local net = pnl - fee
        S.cash = S.cash + math.max(0, e.margin + net)
        S.realizedPnL = S.realizedPnL + net
        local wasL = e.pos > 0
        e.pos = 0; e.avg = 0; e.margin = 0
        setNotice(string.format("平%s SKY-5 综指 · 净盈 %s", wasL and "多" or "空", fmtMoney(net)), net >= 0 and colors.lime or colors.red, 2.8)
        playSfx(net >= 0 and "profit" or "tick")
        return
    end
    local side = (action == "long") and 1 or -1
    if e.pos ~= 0 and ((e.pos > 0 and side < 0) or (e.pos < 0 and side > 0)) then
        tradeEtf("close"); return
    end
    local budget = math.floor(S.cash * 0.25)
    local qty = math.floor(budget / math.max(1, idxP * (1 + getFeeRate())))
    if qty < 1 then setNotice("现金不足，无法交易 SKY-5 指数", colors.red, 2.2); return end
    local cost = qty * idxP
    S.cash = S.cash - cost * (1 + getFeeRate())
    local prevAbs = math.abs(e.pos)
    e.avg = (prevAbs * e.avg + qty * idxP) / (prevAbs + qty)
    e.margin = e.margin + cost
    e.pos = e.pos + side * qty
    setNotice(string.format("%s SKY-5 综指 ×%d @%.1f", side > 0 and "做多" or "做空", qty, idxP), side > 0 and colors.lime or colors.orange, 2.4)
    playSfx("tick")
end

-- 机构金融引擎：私募代客理财 + 央库信贷计息/追保 + 无风险国债复利
function updateInstitutionalFinance(dt)
    S.finAcc = (S.finAcc or 0) + dt
    if S.finAcc < 1.0 then return end
    local step = S.finAcc
    S.finAcc = 0

    local mac = MACRO_REGIMES[S.macroIdx] or MACRO_REGIMES[2]

    -- 1. 隔夜无风险国债复利 (随央行利率浮动)
    if S.bond and S.bond > 0 then
        local yld = S.bond * 0.0008 * mac.bondMul * step
        S.bond = S.bond + yld
        S.bondYield = (S.bondYield or 0) + yld
    end

    -- 2. 中央金库信贷计息 (随央行利率浮动) 与追保清算
    if S.loan and S.loan > 0 then
        local intr = S.loan * 0.0005 * mac.loanMul * step
        S.loan = S.loan + intr
        local gross = getNetWorth() + S.loan
        if gross < S.loan * 1.15 then
            local payFromBond = math.min(S.bond, S.loan)
            S.bond = S.bond - payFromBond; S.loan = S.loan - payFromBond
            local payFromCash = math.min(S.cash, S.loan)
            S.cash = S.cash - payFromCash; S.loan = S.loan - payFromCash
            setNotice("⚡ 触发信贷追保线! 已强制扣划国债与现金偿债", colors.red, 4.5)
            playSfx("liq"); pulseRedstone(2.5)
        end
    end

    -- 3. 私募基金代客理财 (管理费 + 20%高水位提成 + 15%回撤恐慌赎回)
    local f = S.fund
    if f and f.active and f.aum > 0 then
        local mFee = f.aum * 0.0006 * ((S.ach and S.ach.fund_1k) and 1.25 or 1.0) * ((S.museum and S.museum.sky_crown) and 1.30 or 1.0) * step
        S.cash = S.cash + mFee
        f.fees = f.fees + mFee
        local totalPool = getNetWorth() + f.aum
        if totalPool > f.hwm * 1.015 then
            local gain = totalPool - f.hwm
            local carry = gain * (f.aum / math.max(1, totalPool)) * 0.20
            S.cash = S.cash + carry
            f.carry = f.carry + carry
            f.hwm = totalPool
        elseif totalPool < f.hwm * 0.85 and S.cash > 60 then
            local redeem = math.min(S.cash * 0.5, math.floor(f.aum * 0.25))
            if redeem >= 20 then
                S.cash = S.cash - redeem; f.aum = math.max(0, f.aum - redeem)
                f.hwm = totalPool
                setNotice("私募回撤超15%! 投资人恐慌赎回 " .. fmtMoney(redeem), colors.pink, 4.0)
                playSfx("alert")
            end
        end
    end

    -- 4. 流动性做市商 (震荡吃买卖点差与返佣，单边暴走承受库存风险)
    if S.mm and S.mm.enabled and S.cash >= 80 then
        local m = S.market[S.selected]
        if not (m.haltLeft and m.haltLeft > 0) then
            local volAbs = math.abs(m.lastRet or 0)
            if volAbs < 0.032 then
                local gain = clamp(math.floor((S.cash * 0.0018 + 4) * ((S.ach and S.ach.mm_200) and 1.20 or 1.0)), 4, 220)
                S.cash = S.cash + gain; S.mm.profit = S.mm.profit + gain
                if S.mm.profit >= 200 then unlockAchievement("mm_200") end
            else
                local loss = clamp(math.floor(S.cash * 0.0042), 6, 360)
                S.cash = math.max(0, S.cash - loss); S.mm.profit = S.mm.profit - loss
                if loss >= 35 then setNotice("做市逆向警告! 单边暴走库存浮亏 -" .. fmtMoney(loss), colors.pink, 2.5) end
            end
        end
    end

    -- 5. 净值里程碑成就检测
    if getNetWorth() >= 5000 then unlockAchievement("nw_5k") end
end

-- 敌意并购 AI 对手基金 (净值 >= 对手 2.5x 时可收购，永久+$12/s分红并刷出传奇基金踢馆)
function acquireRival(rvIdx)
    local rv = S.rivals[rvIdx]
    if not rv then return end
    local nw = getNetWorth()
    local rnw = getRivalNetWorth(rv)
    local cost = math.floor(rnw * 1.15)
    if nw < rnw * 2.5 then
        setNotice("需个人净值达到 [" .. rv.name .. "] 的 2.5 倍才可发起并购", colors.brown, 2.6); return
    end
    if S.cash < cost then
        setNotice("现金不足 · 收购 [" .. rv.name .. "] 需要 " .. fmtMoney(cost), colors.red, 2.6); return
    end
    S.cash = S.cash - cost
    S.acquiredCount = (S.acquiredCount or 0) + 1
    local oldName = rv.name
    local nextTier = (rv.tier or 1) + 1
    local leg = LEGEND_RIVALS[((S.acquiredCount - 1) % #LEGEND_RIVALS) + 1]
    local nPos, nCost = {}, {}
    for j = 1, #COMMODITIES do nPos[j] = 0; nCost[j] = 0 end
    local startCash = math.max(1200, math.floor(nw * 0.68))
    S.rivals[rvIdx] = {
        id = "leg_" .. S.acquiredCount, name = leg.name .. "T" .. nextTier,
        style = leg.style, col = leg.col, tier = nextTier,
        cash = startCash, pos = nPos, cost = nCost, hist = { startCash }, timer = 0,
    }
    setNotice(string.format("并购成功! 收编[%s](+$12/s) · 传奇基金[%s]空降踢馆!", oldName, S.rivals[rvIdx].name), colors.yellow, 5.0)
    playSfx("gold"); pulseRedstone(2.5)
    unlockAchievement("acq_first")
end

-- K 线价格哨兵 (±4% 突破预警线)
function togglePriceSentinel(idx)
    local m, c = S.market[idx], COMMODITIES[idx]
    if m.alertHi or m.alertLo then
        m.alertHi = nil; m.alertLo = nil
        setNotice("已撤销 " .. c.name .. " 价格哨兵", colors.brown, 2.0)
        playSfx("tick")
    else
        m.alertHi = clamp(m.price * 1.04, c.minP, c.maxP)
        m.alertLo = clamp(m.price * 0.96, c.minP, c.maxP)
        setNotice(string.format("已架设 %s ±4%% 哨兵 (%s / %s)", c.name, fmtPrice(m.alertLo), fmtPrice(m.alertHi)), colors.yellow, 2.8)
        playSfx("tick")
    end
end

-- 黑天鹅逆市救市
function rescueBlackSwan()
    local sw = S.blackSwan
    if not sw or sw.rescued then return end
    local cost = clamp(math.floor(S.cash * 0.25), 150, 5000)
    if S.cash < cost then setNotice("现金不足，无法出资救市 " .. fmtMoney(cost), colors.red, 2.4); return end
    S.cash = S.cash - cost
    sw.rescued = true; sw.rescueCost = cost
    sw.drift = sw.drift * 0.35
    for i, c in ipairs(COMMODITIES) do
        S.market[i].price = clamp(S.market[i].price * 1.03, c.minP, c.maxP)
    end
    setNotice("逆市托底救市成功! 出资" .. fmtMoney(cost) .. " · 危机结束后领1.75x补贴", colors.lime, 4.2)
    playSfx("gold")
end

-- 限时新股 IPO 申购与高位止盈
function subscribeIpo()
    local ip = S.ipo
    if not ip or ip.phase ~= "sub" or ip.shares > 0 then return end
    local cost = clamp(math.floor(S.cash * 0.20), 80, 4000)
    if S.cash < cost then setNotice("现金不足，无法申购新股", colors.red, 2.2); return end
    S.cash = S.cash - cost
    ip.shares = cost / ip.issueP
    ip.cost = cost
    setNotice("新股申购中签! [" .. ip.name .. "] 投入 " .. fmtMoney(cost) .. " 等待开盘", colors.yellow, 3.0)
    playSfx("tick")
end

function sellIpo()
    local ip = S.ipo
    if not ip or ip.phase ~= "live" or ip.shares <= 0 then return end
    local val = math.floor(ip.shares * ip.price)
    local net = val - ip.cost
    S.cash = S.cash + val; S.realizedPnL = S.realizedPnL + net
    ip.shares = 0; ip.cost = 0
    if net > 0 then S.winStreak = (S.winStreak or 0) + 1 else S.winStreak = 0 end
    setNotice(string.format("新股 [%s] 止盈落袋 %s (净盈 %s)", ip.name, fmtMoney(val), fmtMoney(net)),
        net >= 0 and colors.lime or colors.red, 3.5)
    playSfx(net >= 0 and "gold" or "tick")
end

-- 30s 期现基差套利 (锁定无风险升贴水回归)
function openBasisArb(idx)
    if S.arb then setNotice("已有进行中的期现套利合约 (" .. math.ceil(S.arb.left) .. "s)", colors.brown, 2.2); return end
    local m, c = S.market[idx], COMMODITIES[idx]
    local absB = math.abs(m.basis or 0)
    if absB < 0.022 then setNotice(c.name .. " 当前基差过窄(<2.2%)，暂无无风险套利空间", colors.brown, 2.4); return end
    local cap = clamp(math.floor(S.cash * 0.25), 100, 5000)
    if S.cash < cap then setNotice("现金不足，无法锁仓套利", colors.red, 2.2); return end
    S.cash = S.cash - cap
    local lockProfit = math.max(5, math.floor(cap * absB * 1.15))
    S.arb = { commIdx = idx, cap = cap, profit = lockProfit, left = 30.0, basis = m.basis }
    setNotice(string.format("锁仓期现套利 %s · 30s到期稳赚 +%s", c.name, fmtMoney(lockProfit)), colors.cyan, 3.2)
    playSfx("tick")
end

-- AI 基金商战：发布做空研报精准狙击对手重仓
function shortReportRival(rvIdx)
    local rv = S.rivals[rvIdx]
    if not rv then return end
    if (S.warCool or 0) > 0 then setNotice("商战冷却中 (" .. math.ceil(S.warCool) .. "s)", colors.brown, 2.0); return end
    local cost = clamp(math.floor(S.cash * 0.08), 80, 1200)
    if S.cash < cost then setNotice("现金不足 · 发布做空研报需 " .. fmtMoney(cost), colors.red, 2.2); return end
    S.cash = S.cash - cost; S.warCool = 25.0
    local targetIdx, hitDir = nil, -1
    for j = 1, #COMMODITIES do
        if (rv.pos[j] or 0) ~= 0 then
            targetIdx = j; hitDir = (rv.pos[j] > 0) and -1 or 1; break
        end
    end
    if not targetIdx then targetIdx = math.random(1, #COMMODITIES) end
    local tm, tc = S.market[targetIdx], COMMODITIES[targetIdx]
    tm.price = clamp(tm.price * (1 + hitDir * 0.075), tc.minP, tc.maxP)
    tm.momentum = tm.momentum + hitDir * 0.045
    local dmg = math.floor(rv.cash * 0.12)
    rv.cash = math.max(100, rv.cash - dmg)
    setNotice(string.format("做空研报命中 [%s]! %s 瞬间%s，对手失血 %s",
        rv.name, tc.name, hitDir < 0 and "闪崩" or "逼空", fmtMoney(dmg)), colors.orange, 4.2)
    playSfx("alert")
end

-- 公司股权认购与董事会控股决议
function buyCompanyStake(idx)
    local m, c = S.market[idx], COMMODITIES[idx]
    local st = m.stake or 0
    if st >= 100 then setNotice(COMPANY_NAMES[idx] .. " 已100%全资控股", colors.yellow, 2.0); return end
    local cost = math.floor(c.base * 18 * (1 + st / 40))
    if S.cash < cost then setNotice("现金不足 · 认购20%股权需 " .. fmtMoney(cost), colors.red, 2.2); return end
    S.cash = S.cash - cost
    m.stake = st + 20
    local extra = (m.stake == 60) and " · 已拿下董事会控股权!" or ""
    setNotice(string.format("增持 [%s] 至 %d%% (+$6/s分红)%s", COMPANY_NAMES[idx], m.stake, extra), colors.yellow, 3.2)
    playSfx(m.stake >= 60 and "gold" or "profit")
end

function boardDecree(idx, dir)
    local m, c = S.market[idx], COMMODITIES[idx]
    if (m.stake or 0) < 60 then setNotice("需持股 ≥60% 控股董事会才可发布决议", colors.brown, 2.2); return end
    if (S.boardCool or 0) > 0 then setNotice("董事会决议冷却中 (" .. math.ceil(S.boardCool) .. "s)", colors.brown, 2.0); return end
    S.boardCool = 30.0
    m.price = clamp(m.price * (1 + dir * 0.10), c.minP, c.maxP)
    m.momentum = m.momentum + dir * 0.06
    setNotice(string.format("董事会决议! [%s] 宣布%s，%s 瞬间%s!",
        COMPANY_NAMES[idx], dir > 0 and "限产提价" or "扩产倾销", c.name, dir > 0 and "暴涨" or "下挫"),
        dir > 0 and colors.lime or colors.pink, 4.0)
    playSfx("gold"); pulseRedstone(2.0)
end

-- 交易员三大主动神技
function castSkill(kind)
    local sk = S.skills
    local cdMul = (S.museum and S.museum.nether_watch) and 0.80 or 1.0
    if kind == "freeze" then
        if sk.freezeCd > 0 then setNotice("锁价冷却中 (" .. math.ceil(sk.freezeCd) .. "s)", colors.brown, 1.8); return end
        sk.freezeLeft = 8.0; sk.freezeCd = 45.0 * cdMul; sk.freezeIdx = S.selected
        setNotice("⚡ 发动神技 [时间锁价 8s]! " .. COMMODITIES[S.selected].name .. " 价格已定格", colors.cyan, 3.0)
        playSfx("gold")
    elseif kind == "shield" then
        if sk.shieldCd > 0 then setNotice("护盾冷却中 (" .. math.ceil(sk.shieldCd) .. "s)", colors.brown, 1.8); return end
        sk.shieldLeft = 15.0; sk.shieldCd = 60.0 * cdMul
        setNotice("⚡ 发动神技 [强平护盾 15s]! 期间免疫一切杠杆爆仓", colors.yellow, 3.0)
        playSfx("gold")
    elseif kind == "turbo" then
        if sk.turboCd > 0 then setNotice("闪电冷却中 (" .. math.ceil(sk.turboCd) .. "s)", colors.brown, 1.8); return end
        sk.turboLeft = 20.0; sk.turboCd = 75.0 * cdMul
        setNotice("⚡ 发动神技 [高频闪电 20s]! 量化速度翻倍且全市场0手续费", colors.lime, 3.0)
        playSfx("gold")
    end
end

-- 神秘机构悬赏委托生成与结算
function spawnBounty()
    local nw = getNetWorth()
    local rew = math.floor(clamp(nw * 0.18, 180, 6000) * getPrestigeMul())
    local pick = math.random(1, 4)
    if pick == 1 then
        local tgt = math.max(80, math.floor(nw * 0.12))
        S.bounty = { kind = "profit", title = "60s内实现交易净盈利 " .. fmtMoney(tgt), base = S.realizedPnL, target = tgt, left = 60.0, reward = rew }
    elseif pick == 2 then
        S.bounty = { kind = "trades", title = "60s内完成 3 笔平仓成交", base = S.tradeCounter or 0, target = 3, left = 60.0, reward = rew }
    elseif pick == 3 then
        S.bounty = { kind = "short", title = "60s内完成 1 笔做空盈利平仓", base = S.shortWinCounter or 0, target = 1, left = 60.0, reward = rew }
    else
        local tgt = math.max(30, math.floor(nw * 0.05))
        S.bounty = { kind = "mm", title = "60s内做市商吃点差盈利 " .. fmtMoney(tgt), base = S.mm.profit or 0, target = tgt, left = 60.0, reward = rew }
    end
end

function getBountyProgress()
    local bt = S.bounty
    if not bt then return 0, 1 end
    if bt.kind == "profit" then return math.max(0, S.realizedPnL - bt.base), bt.target
    elseif bt.kind == "trades" then return math.max(0, (S.tradeCounter or 0) - bt.base), bt.target
    elseif bt.kind == "short" then return math.max(0, (S.shortWinCounter or 0) - bt.base), bt.target
    else return math.max(0, (S.mm.profit or 0) - bt.base), bt.target end
end

-- 量化全天候智能轮动 (每 15 秒按宏观/事件/波动率动态切换分品种策略)
function runAutoRotate(dt)
    local b = S.bot
    if not b.autoRotate then return end
    b.rotAcc = (b.rotAcc or 0) + dt
    if b.rotAcc < 15.0 then return end
    b.rotAcc = 0
    for i = 1, #COMMODITIES do
        local m = S.market[i]
        local newStrat = 3 -- 默认网格
        if S.leakedIntel or (S.event and (S.event.def.target == 0 or S.event.def.target == i)) then
            newStrat = 4 -- 事件抢跑
        elseif math.abs(m.lastRet or 0) > 0.022 or S.macroIdx ~= 2 then
            newStrat = (i % 2 == 0) and 2 or 5 -- 趋势或配对
        else
            newStrat = (i % 2 == 1) and 3 or 1 -- 网格或RSI
        end
        b.perComm[i].stratIdx = newStrat
    end
    pushBotLog("智能轮动: 已按当前行情自适应切换策略", colors.cyan)
end

-- 星港飞升 (二周目 Prestige)
function triggerPrestige()
    local nw = getNetWorth()
    if nw < 50000 then setNotice("需个人总净值达到 $50.0K 才可触发星港飞升", colors.brown, 2.8); return end
    if S.simTime >= (S.prestigeArmUntil or 0) then
        S.prestigeArmUntil = S.simTime + 4.0
        setNotice("4秒内再次点击 [确认飞升] 开启新赛季并领取星港金章!", colors.yellow, 4.0)
        return
    end
    local gainMedals = math.max(1, math.floor(nw / 25000))
    local nextSeason = (S.prestige.season or 1) + 1
    local totalMedals = (S.prestige.medals or 0) + gainMedals
    local bestEver = math.max(S.prestige.bestEverNW or 600, nw)
    local savedAch = S.ach; local savedMus = S.museum; local savedHof = S.hof
    local savedTheme = S.themeIdx
    S = createFreshState()
    S.prestige = { season = nextSeason, medals = totalMedals, bestEverNW = bestEver }
    S.ach = savedAch; S.museum = savedMus; S.hof = savedHof; S.themeIdx = savedTheme
    S.initCash = 600 * (1 + totalMedals); S.cash = S.initCash; S.peakEquity = S.initCash; S.equityHist = { S.initCash }
    applyPalette(S.themeIdx)
    setNotice(string.format("★ 星港飞升! 第%d赛季开启 · 金章×%d (永久收益+%.0f%%)", nextSeason, totalMedals, totalMedals * 15), colors.yellow, 6.0)
    playSfx("gold"); pulseRedstone(3.5)
end

-- 结构化雪球合约 (45s · 敲出+8%稳赚14% / 安全到期+35%票息 / 敲入-10%承担跌幅)
function buySnowball(idx)
    if S.snowball then setNotice("已有进行中的雪球合约 (" .. math.ceil(S.snowball.left) .. "s)", colors.brown, 2.2); return end
    local m, c = S.market[idx], COMMODITIES[idx]
    local cap = clamp(math.floor(S.cash * 0.25), 150, 8000)
    if S.cash < cap then setNotice("现金不足，无法认购雪球合约 " .. fmtMoney(cap), colors.red, 2.2); return end
    S.cash = S.cash - cap
    S.snowball = {
        commIdx = idx, cap = cap, entry = m.price,
        ko = m.price * 1.08, ki = m.price * 0.90,
        knockedIn = false, left = 45.0,
    }
    setNotice(string.format("认购45s雪球 [%s] %s · 敲出%s / 敲入%s", c.name, fmtMoney(cap), fmtPrice(S.snowball.ko), fmtPrice(S.snowball.ki)), colors.cyan, 3.5)
    playSfx("tick")
end

function updateSnowball(dt)
    local sb = S.snowball
    if not sb then return end
    sb.left = sb.left - dt
    local m, c = S.market[sb.commIdx], COMMODITIES[sb.commIdx]
    local boost = (S.museum and S.museum.quant_monolith) and 1.15 or 1.0
    if m.price >= sb.ko then
        local gain = math.floor(sb.cap * 0.14 * boost)
        S.cash = S.cash + sb.cap + gain; S.realizedPnL = S.realizedPnL + gain
        recordHofTrade(gain, c.name .. " 雪球提前敲出")
        setNotice("★ 雪球提前敲出! " .. c.name .. " 稳赚票息 +" .. fmtMoney(gain), colors.lime, 4.0)
        playSfx("gold"); S.snowball = nil; return
    end
    if (not sb.knockedIn) and m.price <= sb.ki then
        sb.knockedIn = true
        setNotice("⚠ 雪球已敲入(-10%)! " .. c.name .. " 需反弹回原价保本", colors.pink, 3.8)
        playSfx("alert")
    end
    if sb.left <= 0 then
        local payout, net
        if not sb.knockedIn then
            local gain = math.floor(sb.cap * 0.35 * boost)
            payout = sb.cap + gain; net = gain
            setNotice("★ 雪球安全到期! " .. c.name .. " 斩获+35%巨额票息 +" .. fmtMoney(gain), colors.yellow, 4.5)
            playSfx("gold"); pulseRedstone(2.0)
        elseif m.price >= sb.entry then
            local gain = math.floor(sb.cap * 0.05 * boost)
            payout = sb.cap + gain; net = gain
            setNotice("雪球惊险反弹回本! " .. c.name .. " 盈利 +" .. fmtMoney(gain), colors.lime, 3.8)
            playSfx("profit")
        else
            payout = math.max(10, math.floor(sb.cap * (m.price / sb.entry)))
            net = payout - sb.cap
            setNotice("雪球敲入亏损结算 · " .. c.name .. " 净亏 " .. fmtMoney(net), colors.red, 4.0)
            playSfx("tick")
        end
        S.cash = S.cash + payout; S.realizedPnL = S.realizedPnL + net
        recordHofTrade(net, c.name .. " 雪球合约结算")
        S.snowball = nil
    end
end

-- 云港稀世藏品馆购买
function buyCollectible(cid)
    if S.museum[cid] then return end
    for _, it in ipairs(COLLECTIBLES) do
        if it.id == cid then
            if S.cash < it.cost then setNotice("现金不足 · 购入 [" .. it.name .. "] 需 " .. fmtMoney(it.cost), colors.red, 2.4); return end
            S.cash = S.cash - it.cost; S.museum[cid] = true
            setNotice("★ 稀世藏品入馆! [" .. it.name .. "] · 永久特效: " .. it.buff, colors.yellow, 5.0)
            playSfx("gold"); pulseRedstone(2.5)
            return
        end
    end
end

function closePosition(idx, qty, isBot)
    local m, c = S.market[idx], COMMODITIES[idx]
    if m.haltLeft and m.haltLeft > 0 then
        if not isBot then setNotice(c.name .. " 触发熔断冷静期 (" .. math.ceil(m.haltLeft) .. "s)", colors.red, 2.0) end
        return 0
    end
    local absPos = math.abs(m.pos)
    if absPos == 0 then
        if not isBot then setNotice(c.name .. " 当前无持仓", colors.brown, 2.0) end
        return 0
    end
    local actual = math.min(qty or absPos, absPos)
    local relMargin = m.margin * (actual / absPos)
    local isLong = m.pos > 0
    local prem = isLong and getUrgentPremium(idx) or 0
    local effPrice = isLong and (m.price * (1 + prem)) or m.price
    local fee = actual * effPrice * getFeeRate()
    local grossPnL = isLong and (actual * (effPrice - m.avgCost)) or (actual * (m.avgCost - effPrice))
    local netPnL = grossPnL - fee

    S.cash = S.cash + math.max(0, relMargin + netPnL)
    S.realizedPnL = S.realizedPnL + netPnL
    m.realized = m.realized + netPnL
    S.tradeCounter = (S.tradeCounter or 0) + 1
    recordHofTrade(netPnL, (isLong and "做多" or "做空") .. c.name .. "×" .. actual)
    if (not isLong) and netPnL > 0 then S.shortWinCounter = (S.shortWinCounter or 0) + 1 end
    m.margin = m.margin - relMargin
    m.pos = isLong and (m.pos - actual) or (m.pos + actual)
    if m.pos == 0 then m.avgCost = 0; m.margin = 0; m.lev = 1 end
    m.cur.v = m.cur.v + actual * 6; m.gridAnchor = m.price
    applyMarketImpact(idx, isLong and "short" or "long", actual, isBot)

    if isBot then
        S.bot.trades = S.bot.trades + 1
        S.bot.profit = S.bot.profit + netPnL
        if netPnL >= 0 then S.bot.wins = S.bot.wins + 1 end
        pushBotLog(string.format("平%s %s×%d %s%s", isLong and "多" or "空", c.name, actual, netPnL >= 0 and "+" or "", fmtMoney(netPnL)),
            netPnL >= 0 and colors.lime or colors.red)
    else
        local tag = prem > 0 and string.format(" (急单+%d%%)", math.floor(prem * 100)) or ""
        if netPnL > 0 then S.winStreak = (S.winStreak or 0) + 1 else S.winStreak = 0 end
        local hotTag = (S.winStreak >= 3) and (" 🔥连胜x" .. S.winStreak) or ""
        setNotice(string.format("平%s %s×%d  净盈 %s%s%s", isLong and "多" or "空", c.name, actual, fmtMoney(netPnL), tag, hotTag),
            netPnL >= 0 and colors.lime or colors.red, 2.8)
        playSfx(netPnL >= 0 and "profit" or "tick")
    end
    return actual
end

function openPosition(idx, side, qty, lev, isBot)
    local m, c = S.market[idx], COMMODITIES[idx]
    if m.haltLeft and m.haltLeft > 0 then
        if not isBot then setNotice(c.name .. " 触发熔断冷静期 (" .. math.ceil(m.haltLeft) .. "s)", colors.red, 2.0) end
        return 0
    end
    if side == "long" and m.pos < 0 then return closePosition(idx, math.min(qty, -m.pos), isBot)
    elseif side == "short" and m.pos > 0 then return closePosition(idx, math.min(qty, m.pos), isBot) end

    local freeCap = getMaxCargo() - getTotalHold()
    if freeCap <= 0 then
        if not isBot then setNotice("仓位已满 · 请先平仓或升级星港金库", colors.red, 2.4) end
        return 0
    end
    local useLev = (m.pos ~= 0) and m.lev or clamp(lev or 1, 1, 5)
    local unitMargin = (m.price / useLev) + (m.price * getFeeRate())
    local actual = math.min(qty, freeCap, math.floor(S.cash / math.max(0.01, unitMargin)))
    if actual <= 0 then
        if not isBot then setNotice("保证金不足 · 无法开仓 " .. c.name, colors.red, 2.2) end
        return 0
    end
    local reqMargin = actual * (m.price / useLev)
    S.cash = S.cash - (reqMargin + actual * m.price * getFeeRate())
    local prevAbs = math.abs(m.pos)
    m.avgCost = (prevAbs * m.avgCost + actual * m.price) / (prevAbs + actual)
    m.margin = m.margin + reqMargin; m.lev = useLev
    m.pos = (side == "long") and (m.pos + actual) or (m.pos - actual)
    m.cur.v = m.cur.v + actual * 6; m.gridAnchor = m.price
    local slip = applyMarketImpact(idx, side, actual, isBot)
    if slip > 0.002 then m.avgCost = m.avgCost * (1 + (side == "long" and slip or -slip)) end

    if isBot then
        S.bot.trades = S.bot.trades + 1
        pushBotLog(string.format("%s %s×%d @%s", side == "long" and "做多" or "做空", c.name, actual, fmtPrice(m.price)),
            side == "long" and colors.lime or colors.red)
    else
        local lt = useLev > 1 and (useLev .. "x") or ""
        setNotice(string.format("%s%s %s×%d  保证金 %s", lt, side == "long" and "做多" or "做空", c.name, actual, fmtMoney(reqMargin)),
            side == "long" and colors.lime or colors.orange, 2.2)
        playSfx("tick")
    end
    return actual
end

function placeLimitOrder(idx, side)
    local m, c = S.market[idx], COMMODITIES[idx]
    local lev = LEV_OPTIONS[S.levIdx] or 1
    local targetP = side == "long" and clamp(m.price * 0.96, c.minP, c.maxP) or clamp(m.price * 1.04, c.minP, c.maxP)
    local qty = math.max(1, math.floor((S.cash * 0.25) / math.max(0.01, (targetP / lev) + targetP * getFeeRate())))
    local cnt = 0
    for _, o in ipairs(S.orders) do if o.commIdx == idx then cnt = cnt + 1 end end
    if cnt >= 2 then setNotice(c.name .. " 挂单已达上限 (2笔)", colors.brown, 2.2); return end
    S.orders[#S.orders + 1] = { commIdx = idx, side = side, targetP = targetP, qty = qty, lev = lev }
    setNotice(string.format("已挂%s单: %s @%s ×%d", side == "long" and "低吸" or "高空", c.name, fmtPrice(targetP), qty), colors.cyan, 2.6)
    playSfx("tick")
end

function checkLimitOrdersAndLiquidation()
    for i, c in ipairs(COMMODITIES) do
        local m = S.market[i]
        local liq = getLiqPrice(m)
        if liq and (not (S.skills and (S.skills.shieldLeft or 0) > 0)) and ((m.pos > 0 and m.price <= liq) or (m.pos < 0 and m.price >= liq)) then
            local lost = m.margin
            S.realizedPnL = S.realizedPnL - lost; m.realized = m.realized - lost
            recordHofTrade(-lost, c.name .. " 杠杆强平爆仓")
            m.pos = 0; m.avgCost = 0; m.margin = 0; m.lev = 1
            setNotice(string.format("强平爆仓! %s 损失保证金 %s", c.name, fmtMoney(lost)), colors.red, 5.0)
            playSfx("liq"); pulseRedstone(3.0)
        end
    end
    for i = #S.orders, 1, -1 do
        local o = S.orders[i]; local m = S.market[o.commIdx]
        if (o.side == "long" and m.price <= o.targetP) or (o.side == "short" and m.price >= o.targetP) then
            openPosition(o.commIdx, o.side, o.qty, o.lev, false)
            table.remove(S.orders, i)
        end
    end
end

function runQuantBot(dt)
    local b = S.bot
    if not b.enabled then return end
    b.timer = b.timer + dt
    if b.timer < getBotInterval() then return end
    b.timer = 0

    for idx = 1, #COMMODITIES do
        local pc = b.perComm[idx]
        if pc and pc.enabled then
            local m = S.market[idx]
            local ind = computeIndicators(m)
            local strat = STRATEGIES[pc.stratIdx].id
            local prem = (m.pos > 0) and getUrgentPremium(idx) or 0

            if m.pos ~= 0 and m.margin > 0 then
                local pnl = getUnrealizedPnL(m) + ((m.pos > 0) and (m.pos * m.price * prem) or 0)
                local pnlPct = (pnl / m.margin) * 100
                if pnlPct >= b.tpPct or (b.slPct > 0 and pnlPct <= -b.slPct) or (prem >= 0.30 and pnlPct > 5) then
                    closePosition(idx, math.abs(m.pos), true); return
                end
            end

            local budget = S.cash * (b.allocPct / 100)
            local buyQty = math.max(1, math.floor(budget / math.max(0.01, m.price * (1 + getFeeRate()))))

            if strat == "rsi" then
                if m.pos == 0 and (ind.curRsi <= b.rsiBuy or m.price <= ind.curBbLo * 1.005) and budget >= m.price then
                    if openPosition(idx, "long", buyQty, 1, true) > 0 then return end
                elseif m.pos == 0 and b.allowShort and (ind.curRsi >= b.rsiSell or m.price >= ind.curBbUp * 0.995) and budget >= m.price then
                    if openPosition(idx, "short", buyQty, 1, true) > 0 then return end
                elseif m.pos > 0 and (ind.curRsi >= b.rsiSell or m.price >= ind.curBbUp) then
                    if closePosition(idx, m.pos, true) > 0 then return end
                elseif m.pos < 0 and (ind.curRsi <= b.rsiBuy or m.price <= ind.curBbLo) then
                    if closePosition(idx, -m.pos, true) > 0 then return end
                end
            elseif strat == "ma" then
                local n = #ind.ma5
                local p5, p15 = ind.ma5[n - 1] or ind.curMa5, ind.ma15[n - 1] or ind.curMa15
                if m.pos == 0 and ((p5 <= p15 and ind.curMa5 > ind.curMa15) or ind.curMa5 > ind.curMa15 * 1.012) and ind.curRsi < 72 and budget >= m.price then
                    if openPosition(idx, "long", buyQty, 1, true) > 0 then return end
                elseif m.pos == 0 and b.allowShort and ((p5 >= p15 and ind.curMa5 < ind.curMa15) or ind.curMa5 < ind.curMa15 * 0.988) and ind.curRsi > 28 and budget >= m.price then
                    if openPosition(idx, "short", buyQty, 1, true) > 0 then return end
                elseif m.pos > 0 and ind.curMa5 < ind.curMa15 * 0.993 then
                    if closePosition(idx, m.pos, true) > 0 then return end
                elseif m.pos < 0 and ind.curMa5 > ind.curMa15 * 1.007 then
                    if closePosition(idx, -m.pos, true) > 0 then return end
                end
            elseif strat == "grid" then
                local anchor = m.gridAnchor > 0 and m.gridAnchor or m.price
                local chg = (m.price - anchor) / anchor * 100
                if chg <= -b.gridStep and budget >= m.price then
                    if openPosition(idx, "long", math.max(1, math.floor(buyQty * 0.6)), 1, true) > 0 then return end
                elseif chg >= b.gridStep and m.pos > 0 then
                    if closePosition(idx, math.max(1, math.ceil(m.pos * 0.5)), true) > 0 then return end
                end
            elseif strat == "event" then
                local ev = S.event; local radarLv = S.upgrades.radar or 0
                local wd = 0
                if S.leakedIntel and (S.leakedIntel.def.target == 0 or S.leakedIntel.def.target == idx) then
                    wd = S.leakedIntel.effDir
                elseif ev and (ev.def.target == 0 or ev.def.target == idx) then
                    if ev.phase == "verdict" then wd = ev.effDir
                    elseif ev.phase == "rumor" and radarLv >= 2 then
                        if ev.radarConf >= 65 then wd = ev.def.dir elseif ev.radarConf <= 35 then wd = -ev.def.dir end
                    end
                end
                if wd > 0 and m.pos <= 0 and budget >= m.price then
                    if openPosition(idx, "long", buyQty, 1, true) > 0 then return end
                elseif wd < 0 and m.pos >= 0 and b.allowShort and budget >= m.price then
                    if openPosition(idx, "short", buyQty, 1, true) > 0 then return end
                elseif wd < 0 and m.pos > 0 then
                    if closePosition(idx, m.pos, true) > 0 then return end
                end
            elseif strat == "pair" then
                local pidx = PAIR_PARTNER[idx] or 1
                local pm = S.market[pidx]
                local spread = (m.price / COMMODITIES[idx].base) - (pm.price / COMMODITIES[pidx].base)
                if m.pos == 0 and spread <= -0.075 and budget >= m.price then
                    if openPosition(idx, "long", buyQty, 1, true) > 0 then return end
                elseif m.pos == 0 and b.allowShort and spread >= 0.075 and budget >= m.price then
                    if openPosition(idx, "short", buyQty, 1, true) > 0 then return end
                elseif m.pos ~= 0 and math.abs(spread) <= 0.025 then
                    if closePosition(idx, math.abs(m.pos), true) > 0 then return end
                end
            end
        end
    end
end

-- AI 对手基金实时模拟 (同盘面竞速)
function updateRivals(dt)
    for rvIdx, rv in ipairs(S.rivals) do
        rv.cash = rv.cash + 3.5 * dt -- 与基础港口同等的微弱底薪
        rv.timer = rv.timer + dt
        if rv.timer >= 1.6 then
            rv.timer = 0
            local idx = math.random(1, #COMMODITIES)
            local m = S.market[idx]
            local ind = computeIndicators(m)
            local p = rv.pos[idx] or 0

            if p ~= 0 then
                local ret = (p > 0) and ((m.price - rv.cost[idx]) / rv.cost[idx]) or ((rv.cost[idx] - m.price) / rv.cost[idx])
                if ret >= 0.12 or ret <= -0.09 then
                    local val = (p > 0) and (p * m.price) or ((-p) * (2 * rv.cost[idx] - m.price))
                    rv.cash = rv.cash + math.max(0, val)
                    rv.pos[idx] = 0; rv.cost[idx] = 0
                    if S.copyRivalIdx == rvIdx and S.market[idx].pos ~= 0 then
                        local preCash = S.cash
                        closePosition(idx, math.abs(S.market[idx].pos), true)
                        local gain = S.cash - preCash
                        if gain > 20 then S.cash = S.cash - math.floor(gain * 0.10) end
                    end
                end
            else
                local want = 0
                if rv.style == "ma" then
                    if ind.curMa5 > ind.curMa15 * 1.008 then want = 1 elseif ind.curMa5 < ind.curMa15 * 0.992 then want = -1 end
                elseif rv.style == "rsi" then
                    if ind.curRsi < 36 then want = 1 end
                elseif rv.style == "event" then
                    if S.event and S.event.phase == "verdict" and (S.event.def.target == 0 or S.event.def.target == idx) then
                        want = S.event.effDir
                    elseif ind.curRsi < 32 then want = 1 end
                end
                if want ~= 0 then
                    local budget = rv.cash * 0.35
                    local q = math.floor(budget / math.max(0.01, m.price))
                    if q >= 1 then
                        rv.cash = rv.cash - q * m.price
                        rv.pos[idx] = want * q
                        rv.cost[idx] = m.price
                        if S.copyRivalIdx == rvIdx and S.market[idx].pos == 0 and S.cash >= m.price * 2 then
                            local cq = math.max(1, math.floor((S.cash * 0.15) / math.max(0.01, m.price)))
                            openPosition(idx, want > 0 and "long" or "short", cq, 1, true)
                        end
                    end
                end
            end
        end
    end
end

end
