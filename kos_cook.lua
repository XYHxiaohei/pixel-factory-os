-- ============================================================
-- kos_cook.lua · 莫奈智能厨房 配方树规划、6工位烹饪与被动备餐引擎
-- ============================================================

local ALL_RS_SIDES = { "bottom", "top", "front", "back", "left", "right" }

-- ============================================================
-- 1. 食材代换与嵌套依赖规划
-- ============================================================
function FN.getIngredientCandidates(inp)
    local rawId = inp[1]
    local cands, seen = {}, {}
    local function addC(id)
        if id and id ~= "" and id:sub(1, 1) ~= "#" and not seen[id] then
            seen[id] = true
            table.insert(cands, id)
        end
    end
    if type(rawId) == "string" and rawId:sub(1, 1) == "#" then
        for _, id in ipairs(TAGS[rawId] or {}) do addC(id) end
    else
        addC(rawId)
    end
    if type(inp.alts) == "table" then
        for _, id in ipairs(inp.alts) do addC(id) end
    end
    if type(rawId) == "string" and ITEM_TO_TAGS[rawId] then
        for _, tName in ipairs(ITEM_TO_TAGS[rawId]) do
            for _, id in ipairs(TAGS[tName] or {}) do addC(id) end
        end
    end
    return cands
end

function FN.resolveIngredient(rec, idx, inp)
    local cands = FN.getIngredientCandidates(inp)
    local key = tostring(rec.name or "") .. "#" .. tostring(idx)
    local manual = state.swaps[key]
    if manual and manual ~= "" then return manual, cands, true end
    local gKey = "global:" .. tostring(inp[1] or "")
    local gManual = state.swaps[gKey]
    if gManual and gManual ~= "" then return gManual, cands, true end
    local need = math.max(1, inp[2] or 1)
    local defId = cands[1] or inp[1]
    if (state.stock[defId] or 0) >= need then return defId, cands, false end
    if rec.kind ~= "board" and rec.kind ~= "oven" then
        for _, cid in ipairs(cands) do
            if (state.stock[cid] or 0) >= need then return cid, cands, false end
        end
    end
    return defId, cands, false
end

function FN.buildSwapModalList(inp)
    local out, seen = {}, {}
    local rawId = tostring(inp[1] or "")
    local rawShort = (rawId:match(":(.+)$") or rawId):lower()
    local rawName = FN.itemLabel(rawId):lower()
    local tagCands = FN.getIngredientCandidates(inp)
    local tagSet = {}
    for _, cid in ipairs(tagCands) do tagSet[cid] = true end

    local function pushEntry(id, isTag)
        if not id or id == "" or seen[id] then return end
        seen[id] = true
        local cnt = state.stock[id] or 0
        local short = (id:match(":(.+)$") or id):lower()
        local lbl = FN.itemLabel(id)
        local score = (isTag and 100 or 0) + (cnt > 0 and 50 or 0)
            + ((short:find(rawShort, 1, true) or rawShort:find(short, 1, true)) and 80 or 0)
            + ((rawName ~= "" and lbl:lower():find(rawName, 1, true)) and 60 or 0)
        table.insert(out, { id = id, name = lbl, count = cnt, isTag = isTag, score = score })
    end
    for _, cid in ipairs(tagCands) do pushEntry(cid, true) end
    for _, pit in ipairs(state.pantryList or {}) do pushEntry(pit.id, tagSet[pit.id] == true) end
    table.sort(out, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        if a.count ~= b.count then return a.count > b.count end
        return a.name < b.name
    end)
    return out
end

function FN.checkStationPrereq(rec, simStock)
    if not rec then return false, "无配方" end
    if not FN.isStationReady(rec.kind) then
        local m = STATION_META[rec.kind]
        return false, "缺工位:" .. (m and m.cn or rec.kind)
    end
    if rec.kind == "oven" and state.ovenFuel and state.ovenFuel.detectable and state.ovenFuel.count <= 0 and not FN.hasPantryFuel() then
        return false, "烤炉缺燃料"
    end
    if rec.kind == "skillet" and FN.isWokDeployerStation(STATIONS.skillet) then
        local haveShovel = (simStock[WOK_SHOVEL_ID] or 0) + (state.deployerHasShovel and 1 or 0)
        if haveShovel < 1 then return false, FN.itemLabel(WOK_SHOVEL_ID) .. " 0/1" end
    end
    if rec.kind == "stockpot" then
        local haveLid = (simStock[STOCKPOT_LID_ID] or 0) + (state.deployerHasLid and 1 or 0)
        if haveLid < 1 then return false, FN.itemLabel(STOCKPOT_LID_ID) .. " 0/1" end
    end
    return true, nil
end

function FN.findReadySubRecipes(itemId, simStock)
    local out, seen = {}, {}
    local function addFrom(id)
        local prefName = state.prefByOut[id]
        if prefName and state.recByName[prefName] then
            local pr = state.recByName[prefName]
            if pr.output == id and not seen[pr] and FN.checkStationPrereq(pr, simStock) then
                seen[pr] = true; table.insert(out, pr)
            end
        end
        for _, r in ipairs(state.outIndex[id] or {}) do
            if not seen[r] and FN.checkStationPrereq(r, simStock) then
                seen[r] = true; table.insert(out, r)
            end
        end
    end
    addFrom(itemId)
    for _, tag in ipairs(ITEM_TO_TAGS[itemId] or {}) do
        for _, aliasId in ipairs(TAGS[tag] or {}) do
            if aliasId ~= itemId then addFrom(aliasId) end
        end
    end
    return out
end

function FN.hasReadySubFor(itemId)
    return #FN.findReadySubRecipes(itemId, state.stock) > 0
end

local planRecRecursive

local function planNeedItem(itemId, need, sim, steps, visiting, depth)
    local have = sim[itemId] or 0
    local use = math.min(have, need)
    sim[itemId] = have - use
    local rem = need - use
    if rem <= 0 then return true, nil, nil, 0 end

    for _, tag in ipairs(ITEM_TO_TAGS[itemId] or {}) do
        for _, aliasId in ipairs(TAGS[tag] or {}) do
            if aliasId ~= itemId and rem > 0 then
                local ah = sim[aliasId] or 0
                if ah > 0 then
                    local au = math.min(ah, rem)
                    sim[aliasId] = ah - au
                    rem = rem - au
                end
            end
        end
    end
    if rem <= 0 then return true, nil, nil, 0 end

    if depth >= 4 or visiting[itemId] then
        return false, FN.itemLabel(itemId) .. " " .. have .. "/" .. need, itemId, rem
    end

    local subs = FN.findReadySubRecipes(itemId, sim)
    local lastErr = FN.itemLabel(itemId) .. " " .. have .. "/" .. need
    local lastId, lastRem = itemId, rem
    for _, sub in ipairs(subs) do
        local snap = {}
        for k, v in pairs(sim) do snap[k] = v end
        local subSteps = {}
        local batches = math.ceil(rem / math.max(1, sub.outCount or 1))
        visiting[itemId] = true
        local ok, err, mId, mRem = planRecRecursive(sub, batches, snap, subSteps, visiting, depth + 1, true)
        visiting[itemId] = nil
        if ok then
            for k in pairs(sim) do sim[k] = nil end
            for k, v in pairs(snap) do sim[k] = v end
            local surplus = batches * math.max(1, sub.outCount or 1) - rem
            if surplus > 0 and sub.output then sim[sub.output] = (sim[sub.output] or 0) + surplus end
            for _, stp in ipairs(subSteps) do table.insert(steps, stp) end
            return true, nil, nil, 0
        else
            lastErr = err or lastErr
            if mId then lastId, lastRem = mId, mRem end
        end
    end
    return false, lastErr, lastId, lastRem
end

planRecRecursive = function(rec, qty, sim, steps, visiting, depth, isSub)
    local okSt, errSt = FN.checkStationPrereq(rec, sim)
    if not okSt then return false, errSt, nil, 0 end

    if rec.kind == "skillet" and FN.isWokDeployerStation(STATIONS.skillet) and not rec.noOil then
        local haveOil = sim[WOK_OIL_ID] or 0
        if haveOil < qty then return false, FN.itemLabel(WOK_OIL_ID) .. " " .. haveOil .. "/" .. qty, WOK_OIL_ID, qty - haveOil end
        sim[WOK_OIL_ID] = haveOil - qty
    end
    if rec.kind == "stockpot" then
        local brothId = (rec.broth and rec.broth ~= "") and rec.broth or STOCKPOT_DEFAULT_BROTH
        local haveBroth = sim[brothId] or 0
        if haveBroth < qty then return false, FN.itemLabel(brothId) .. " " .. haveBroth .. "/" .. qty, brothId, qty - haveBroth end
        sim[brothId] = haveBroth - qty
    end
    if rec.container and rec.container ~= "" then
        local haveC = sim[rec.container] or 0
        if haveC < qty then return false, FN.itemLabel(rec.container) .. " " .. haveC .. "/" .. qty, rec.container, qty - haveC end
        sim[rec.container] = haveC - qty
    end

    for idx, inp in ipairs(rec.inputs or {}) do
        local id = FN.resolveIngredient(rec, idx, inp)
        local need = math.max(1, inp[2] or 1) * qty
        local okI, errI, mId, mRem = planNeedItem(id, need, sim, steps, visiting, depth)
        if not okI then return false, errI, mId, mRem end
    end

    table.insert(steps, { rec = rec, qty = qty, isSub = (isSub == true) })
    return true, nil, nil, 0
end

function FN.planOrder(rec, qty)
    if not rec or (qty or 1) < 1 then return false, {}, "无配方", nil, 0 end
    local sim = {}
    for k, v in pairs(state.stock or {}) do sim[k] = v end
    local steps, visiting = {}, {}
    if rec.output and rec.output ~= "" then visiting[rec.output] = true end
    local ok, err, mId, mRem = planRecRecursive(rec, qty, sim, steps, visiting, 0, false)
    if not ok then return false, {}, err, mId, mRem end
    local merged = {}
    for _, stp in ipairs(steps) do
        local prev = merged[#merged]
        if prev and prev.rec == stp.rec and prev.isSub == stp.isSub then
            prev.qty = prev.qty + stp.qty
        else
            table.insert(merged, { rec = stp.rec, qty = stp.qty, isSub = stp.isSub })
        end
    end
    return true, merged, nil, nil, 0
end

function FN.calcDirectCookable(rec)
    local okSt, errSt = FN.checkStationPrereq(rec, state.stock)
    if not okSt then return 0, errSt end
    local maxN, miss = 999, nil
    for idx, inp in ipairs(rec.inputs or {}) do
        local id = FN.resolveIngredient(rec, idx, inp)
        local need = math.max(1, inp[2] or 1)
        local have = state.stock[id] or 0
        local can = math.floor(have / need)
        if can < maxN then maxN = can end
        if have < need and not miss then miss = FN.itemLabel(id) .. " " .. have .. "/" .. need end
    end
    if rec.kind == "skillet" and FN.isWokDeployerStation(STATIONS.skillet) and not rec.noOil then
        local ho = state.stock[WOK_OIL_ID] or 0
        if ho < maxN then maxN = ho end
        if ho < 1 and not miss then miss = FN.itemLabel(WOK_OIL_ID) .. " 0/1" end
    end
    if rec.kind == "stockpot" then
        local brothId = (rec.broth and rec.broth ~= "") and rec.broth or STOCKPOT_DEFAULT_BROTH
        local hb = state.stock[brothId] or 0
        if hb < maxN then maxN = hb end
        if hb < 1 and not miss then miss = FN.itemLabel(brothId) .. " 0/1" end
    end
    if rec.container and rec.container ~= "" then
        local hc = state.stock[rec.container] or 0
        if hc < maxN then maxN = hc end
        if hc < 1 and not miss then miss = FN.itemLabel(rec.container) .. " 0/1" end
    end
    if maxN == 999 then maxN = 0 end
    return maxN, miss
end

function FN.calcMaxCookable(rec)
    if not rec then return 0, "无配方", 0 end
    local ck = rec.name or tostring(rec)
    local cached = state.cookableCache[ck]
    if cached then return cached[1], cached[2], cached[3] or 0 end

    local directN, miss = FN.calcDirectCookable(rec)
    local bestN, finalMiss = directN, miss
    local okNext, _, err1 = FN.planOrder(rec, directN + 1)
    if okNext then
        local lo, hi = directN + 1, 64
        while lo < hi do
            local mid = math.floor((lo + hi + 1) / 2)
            if FN.planOrder(rec, mid) then lo = mid else hi = mid - 1 end
        end
        bestN = lo; finalMiss = nil
    elseif directN == 0 then
        finalMiss = err1 or miss
    end
    state.cookableCache[ck] = { bestN, finalMiss, directN }
    return bestN, finalMiss, directN
end

function FN.diagnoseDish(rec, wantQty)
    wantQty = math.max(1, tonumber(wantQty) or 1)
    local maxC, missStr, directC = FN.calcMaxCookable(rec)
    local okP, steps, errP, mId, mRem = FN.planOrder(rec, wantQty)
    local subNames = {}
    if okP and #steps > 1 then
        for _, stp in ipairs(steps) do
            if stp.isSub then table.insert(subNames, FN.cleanDishName(stp.rec) .. "x" .. stp.qty) end
        end
    end
    return {
        ok           = okP,
        maxItems     = maxC,
        directItems  = directC,
        wantItems    = wantQty,
        subText      = table.concat(subNames, "→"),
        missText     = errP or missStr or "",
        missFirstId  = mId,
        missFirstQty = mRem or 1,
    }
end

-- ============================================================
-- 2. 可视化配方树 (BOM) & 一键跳转
-- ============================================================
function FN.computeRecipeTree(rec, wantQty)
    wantQty = math.max(1, tonumber(wantQty) or 1)
    local nodes, rawMap, rawOrder, stepList = {}, {}, {}, {}
    local function addRaw(id, need)
        if not rawMap[id] then rawMap[id] = 0; table.insert(rawOrder, id) end
        rawMap[id] = rawMap[id] + need
    end
    local function visit(r, batches, depth, prefix, visiting)
        local outAmt = batches * math.max(1, r.outCount or 1)
        table.insert(nodes, {
            depth = depth, prefix = prefix, rec = r, itemId = r.output,
            name = FN.cleanDishName(r), need = outAmt, have = state.stock[r.output or ""] or 0,
            kind = r.kind, isRec = true,
        })
        local children = {}
        for idx, inp in ipairs(r.inputs or {}) do
            local cid = FN.resolveIngredient(r, idx, inp)
            table.insert(children, { id = cid, need = math.max(1, inp[2] or 1) * batches, tag = nil })
        end
        if r.kind == "skillet" and FN.isWokDeployerStation(STATIONS.skillet) and not r.noOil then
            table.insert(children, { id = WOK_OIL_ID, need = batches, tag = "底油" })
        elseif r.kind == "stockpot" then
            table.insert(children, { id = (r.broth and r.broth ~= "") and r.broth or STOCKPOT_DEFAULT_BROTH, need = batches, tag = "汤底" })
        end
        if r.container and r.container ~= "" then
            table.insert(children, { id = r.container, need = batches, tag = "容器" })
        end
        for ci, ch in ipairs(children) do
            local isLast = (ci == #children)
            local branch = prefix .. (isLast and "└─" or "├─")
            local subPfx = prefix .. (isLast and "  " or "│ ")
            local subs = (depth < 3 and not visiting[ch.id]) and FN.findReadySubRecipes(ch.id, state.stock) or {}
            local sub = subs[1]
            if sub and (state.stock[ch.id] or 0) < ch.need then
                local subBatches = math.ceil((ch.need - (state.stock[ch.id] or 0)) / math.max(1, sub.outCount or 1))
                visiting[ch.id] = true
                visit(sub, subBatches, depth + 1, branch, visiting)
                visiting[ch.id] = nil
            else
                addRaw(ch.id, ch.need)
                table.insert(nodes, {
                    depth = depth + 1, prefix = branch, rec = sub, itemId = ch.id,
                    name = (ch.tag and ("[" .. ch.tag .. "]") or "") .. FN.itemLabel(ch.id),
                    need = ch.need, have = state.stock[ch.id] or 0, kind = sub and sub.kind or nil, isRec = false,
                })
            end
        end
        table.insert(stepList, { rec = r, qty = batches })
    end
    local visiting = {}
    if rec and rec.output then visiting[rec.output] = true end
    if rec then visit(rec, wantQty, 0, "", visiting) end
    local rawList = {}
    for _, id in ipairs(rawOrder) do
        local need, have = rawMap[id], state.stock[id] or 0
        table.insert(rawList, { id = id, name = FN.itemLabel(id), need = need, have = have, short = math.max(0, need - have) })
    end
    return { nodes = nodes, rawList = rawList, stepList = stepList }
end

function FN.findRecipeIdxByOutput(itemId)
    if not itemId or itemId == "" then return nil, nil end
    local prefName = state.prefByOut[itemId]
    if prefName and state.recByName[prefName] then
        local r = state.recByName[prefName]
        if r.output == itemId then return r._idx, r end
    end
    local list = state.outIndex[itemId]
    if list and list[1] then return list[1]._idx, list[1] end
    return nil, nil
end

function FN.jumpToItemTarget(itemId, wantQty)
    if not itemId or itemId == "" then return false end
    local tIdx, tRec = FN.findRecipeIdxByOutput(itemId)
    if tIdx and tRec then
        state.mode = "menu"
        state.category = "all"
        state.modFilter = "all"
        state.modPicker = false
        state.hidePrepInAll = false
        state.usesItem = nil
        state.search = ""
        state.searching = false
        state.touchKb = false
        state.onlyCookable = false
        state.selIdx = tIdx
        state._pinSel = true
        state._scrollToSel = true
        if wantQty and wantQty > 0 then state.targetQty = wantQty end
        FN.setToast("跳转菜谱: " .. FN.cleanDishName(tRec), 2.4, "ok")
        return true
    end
    state.mode = "vault"
    state.vaultTab = "storage"
    state.vaultCat = "all"
    state.vaultSearch = ""
    state.vaultSearching = false
    state.vaultKb = false
    state.vaultSelId = itemId
    FN.setToast("定位冰箱原料: " .. FN.itemLabel(itemId), 2.4, "ok")
    return true
end

-- ============================================================
-- 3. 购物车 & 被动常备餐规则
-- ============================================================
function FN.addToCart(recIdx, qty)
    local r = state.recipes[recIdx]
    if not r then return false, "无配方" end
    qty = math.max(1, math.floor(tonumber(qty) or 1))
    for _, q in ipairs(state.cart) do
        if q.name == r.name or q.recIdx == recIdx then
            q.recIdx = recIdx; q.name = r.name; q.qty = (q.qty or 0) + qty
            return true, string.format("✓ %s +%d (车内共 %d 份)", FN.cleanDishName(r), qty, q.qty)
        end
    end
    table.insert(state.cart, { name = r.name, recIdx = recIdx, qty = qty })
    return true, string.format("✓ 已加购: %s x%d", FN.cleanDishName(r), qty)
end

function FN.getCartQtyForRecipe(recIdx)
    local r = state.recipes[recIdx]
    local outId = r and r.output or nil
    local sum = 0
    for _, c in ipairs(state.cart or {}) do
        if c.recIdx == recIdx then
            sum = sum + (c.qty or 0)
        elseif outId and outId ~= "" then
            local cr = state.recipes[c.recIdx]
            if cr and cr.output == outId then sum = sum + (c.qty or 0) end
        end
    end
    return sum
end

function FN.getCartTotals()
    local pcs = 0
    for _, c in ipairs(state.cart or {}) do pcs = pcs + (c.qty or 0) end
    return #(state.cart or {}), pcs
end

function FN.addOrUpdateAutoRule(rec, minStock)
    if not rec or not rec.name then return false end
    minStock = math.max(1, math.floor(tonumber(minStock) or (CONFIG.DEFAULT_TARGET or 8)))
    for _, rule in ipairs(state.autoRules) do
        if rule.recipeName == rec.name then
            rule.minStock = minStock
            rule.enabled = true
            FN.saveAutoRules()
            return true, "✓ 已更新常备餐: " .. FN.cleanDishName(rec) .. " >=" .. minStock
        end
    end
    table.insert(state.autoRules, { recipeName = rec.name, minStock = minStock, enabled = true })
    FN.saveAutoRules()
    return true, "✓ 已添加常备餐: " .. FN.cleanDishName(rec) .. " >=" .. minStock
end

-- ============================================================
-- 4. 非阻塞事件等待 & 6 大厨具自动化引擎
-- ============================================================
function FN.smartCookSleep(waitSec)
    if state.stopReq then return true end
    local t = os.startTimer(waitSec)
    while true do
        local ev, p1, p2, p3 = os.pullEvent()
        if ev == "timer" and p1 == t then
            return state.stopReq
        elseif FN.handleInteractiveEvent then
            FN.handleInteractiveEvent(ev, p1, p2, p3)
            if state.stopReq then return true end
        end
    end
end

function FN.setStationRedstoneLock(st, locked)
    if not st then return false end
    local hasRelay = (st.rsRelay and st.rsRelay ~= "")
    local hasSide  = (st.rsSide and st.rsSide ~= "")
    if not hasRelay and not hasSide then return false end
    local relay = hasRelay and FN.wrapOpt(st.rsRelay) or nil
    local rs = (relay and relay.setOutput) and relay or ((not hasRelay and redstone and redstone.setOutput) and redstone or nil)
    if not rs then return false end
    local sides = (not hasSide or st.rsSide == "all") and ALL_RS_SIDES or { st.rsSide }
    for _, sd in ipairs(sides) do pcall(rs.setOutput, sd, locked == true) end
    return true
end

function FN.pulseStationRedstone(st)
    if not st or not st.rsSide or st.rsSide == "" then return false end
    local relay = FN.wrapOpt(st.rsRelay)
    local rs = (relay and relay.setOutput) and relay or ((redstone and redstone.setOutput) and redstone or nil)
    if not rs then return false end
    local sides = (st.rsSide == "all") and ALL_RS_SIDES or { st.rsSide }
    for _, sd in ipairs(sides) do pcall(rs.setOutput, sd, false) end
    sleep(0.08)
    for _, sd in ipairs(sides) do pcall(rs.setOutput, sd, true) end
    sleep(0.18)
    for _, sd in ipairs(sides) do pcall(rs.setOutput, sd, false) end
    return true
end

function FN.cleanStation(st)
    if not st then return end
    local skipFuel = (st.fuelSlot and st.fuelSlot > 0) and st.fuelSlot or nil
    for _, t in ipairs(st.targets or {}) do FN.pullToDestination(t.name, t.wrap, nil, false, skipFuel) end
    if st.inWrap then FN.pullToDestination(st.input, st.inWrap, nil, false) end
    if st.cInWrap then FN.pullToDestination(st.containerInput, st.cInWrap, nil, false) end
    if st.outWrap then FN.pullToDestination(st.output, st.outWrap, nil, false) end
end

local function deployerCountItem(depWrap, itemId)
    local ok, list = pcall(depWrap.list)
    if not (ok and type(list) == "table") then return 0, {} end
    local cnt = 0
    for _, it in pairs(list) do
        if it and it.name == itemId then cnt = cnt + (it.count or 0) end
    end
    return cnt, list
end

local function deployerPushAndConsume(depName, depWrap, itemId, qty, timeoutSec, st, pollStep)
    local step = pollStep or 0.10
    for _ = 1, qty do
        FN.setStationRedstoneLock(st, true)
        local before = deployerCountItem(depWrap, itemId)
        local moved = FN.pushFromStorages(depName, itemId, 1, nil, depWrap)
        if moved < 1 then return false, "机械手投料失败: " .. FN.itemLabel(itemId) end
        FN.setStationRedstoneLock(st, false)
        local waited, consumed = 0, false
        while waited < (timeoutSec or 8) do
            if FN.smartCookSleep(step) then FN.setStationRedstoneLock(st, true); return false, "已停火" end
            waited = waited + step
            if deployerCountItem(depWrap, itemId) <= before then
                FN.setStationRedstoneLock(st, true); consumed = true; break
            end
        end
        FN.setStationRedstoneLock(st, true)
        if not consumed then return false, "机械手未动作: " .. FN.itemLabel(itemId) end
    end
    return true, nil
end

local function setCookStatus(msg)
    state.cookStatus = msg
    FN.pushRunLog(msg)
    if FN.drawUI then FN.drawUI() end
end

local function cookWokDeployer(rec, st, toServe)
    local depName = (st.inWrap and st.input ~= "") and st.input or st.name
    local depWrap = st.inWrap or st.wrap
    if not depWrap or depName == "" then setCookStatus("缺少炒锅机械手"); return false end
    local outName = (st.outWrap and st.output ~= "") and st.output or depName
    local outWrap = st.outWrap or depWrap

    FN.setStationRedstoneLock(st, true)
    FN.pullToDestination(depName, depWrap, nil, false)
    if outWrap ~= depWrap then FN.pullToDestination(outName, outWrap, nil, false) end
    FN.refreshStock()

    if not rec.noOil then
        setCookStatus("炒锅: 机械手加油中...")
        local okOil, errOil = deployerPushAndConsume(depName, depWrap, WOK_OIL_ID, 1, 8, st, 0.10)
        if not okOil then setCookStatus(errOil or "加油失败"); FN.pullToDestination(depName, depWrap, nil, false); return false end
    end
    for inpIdx, inp in ipairs(rec.inputs or {}) do
        local itemId = FN.resolveIngredient(rec, inpIdx, inp)
        local need = math.max(1, inp[2] or 1)
        setCookStatus("炒锅: 下料 " .. FN.itemLabel(itemId) .. "...")
        local okIn, errIn = deployerPushAndConsume(depName, depWrap, itemId, need, 10, st, 0.10)
        if not okIn then setCookStatus(errIn or "下料失败"); FN.pullToDestination(depName, depWrap, nil, false); return false end
    end

    setCookStatus("炒锅: 锅铲翻炒中...")
    FN.setStationRedstoneLock(st, true)
    if deployerCountItem(depWrap, WOK_SHOVEL_ID) < 1 then
        if FN.pushFromStorages(depName, WOK_SHOVEL_ID, 1, nil, depWrap) < 1 then
            setCookStatus("缺少锅铲"); return false
        end
    end
    FN.setStationRedstoneLock(st, false)
    local stirTarget, waited, gotDish = rec.stirSec or 11, 0, false
    local hasContainer = (rec.container ~= nil and rec.container ~= "")
    while waited < stirTarget do
        if FN.smartCookSleep(0.35) then FN.setStationRedstoneLock(st, true); FN.pullToDestination(depName, depWrap, nil, false); return false end
        waited = waited + 0.35
        if not hasContainer then
            local _, dList = deployerCountItem(depWrap, WOK_SHOVEL_ID)
            for _, it in pairs(dList) do if it and it.name ~= WOK_SHOVEL_ID and (it.count or 0) > 0 then gotDish = true; break end end
            if not gotDish and outWrap ~= depWrap then
                local okO, oList = pcall(outWrap.list)
                if okO and type(oList) == "table" and next(oList) ~= nil then gotDish = true end
            end
            if gotDish then break end
        end
    end
    FN.setStationRedstoneLock(st, true)

    if hasContainer then
        FN.pullToDestination(depName, depWrap, nil, false)
        setCookStatus("炒锅: 机械手盛菜中...")
        if FN.pushFromStorages(depName, rec.container, 1, nil, depWrap) < 1 then setCookStatus("缺容器: " .. FN.itemLabel(rec.container)); return false end
        FN.setStationRedstoneLock(st, false)
        local wp = 0
        while wp < 12 do
            if FN.smartCookSleep(0.20) then FN.setStationRedstoneLock(st, true); FN.pullToDestination(depName, depWrap, nil, false); return false end
            wp = wp + 0.20
            local _, dList = deployerCountItem(depWrap, rec.container)
            for _, it in pairs(dList) do if it and it.name ~= rec.container and it.name ~= WOK_SHOVEL_ID and (it.count or 0) > 0 then gotDish = true; break end end
            if not gotDish and outWrap ~= depWrap then
                local okO, oList = pcall(outWrap.list)
                if okO and type(oList) == "table" and next(oList) ~= nil then gotDish = true end
            end
            if gotDish then break end
        end
        FN.setStationRedstoneLock(st, true)
    else
        FN.setStationRedstoneLock(st, false)
        local extra = 0
        while not gotDish and extra < 6 do
            if FN.smartCookSleep(0.20) then break end
            extra = extra + 0.20
            local _, dList = deployerCountItem(depWrap, WOK_SHOVEL_ID)
            for _, it in pairs(dList) do if it and it.name ~= WOK_SHOVEL_ID and (it.count or 0) > 0 then gotDish = true; break end end
            if not gotDish and outWrap ~= depWrap then
                local okO, oList = pcall(outWrap.list)
                if okO and type(oList) == "table" and next(oList) ~= nil then gotDish = true end
            end
        end
        FN.setStationRedstoneLock(st, true)
    end

    FN.setStationRedstoneLock(st, true)
    sleep(0.15)
    local okD, dList = pcall(depWrap.list)
    if okD and type(dList) == "table" then
        for slot, it in pairs(dList) do
            if it and (it.count or 0) > 0 then
                local isTool = (it.name == WOK_SHOVEL_ID or it.name == rec.container or it.name == WOK_OIL_ID)
                FN.pullToDestination(depName, depWrap, slot, (not isTool) and toServe)
            end
        end
    end
    if outWrap ~= depWrap then FN.pullToDestination(outName, outWrap, nil, toServe) end
    FN.refreshStock()
    if not gotDish then setCookStatus("炒锅出锅超时，已回收工具"); return false end
    return true
end

local function cookStockpotDeployer(rec, st, toServe)
    local depName = (st.inWrap and st.input ~= "") and st.input or st.name
    local depWrap = st.inWrap or st.wrap
    if not depWrap or depName == "" then setCookStatus("缺少汤锅机械手"); return false end
    local outName = (st.outWrap and st.output ~= "") and st.output or depName
    local outWrap = st.outWrap or depWrap

    FN.setStationRedstoneLock(st, true)
    FN.pullToDestination(depName, depWrap, nil, false)
    if outWrap ~= depWrap then FN.pullToDestination(outName, outWrap, nil, false) end
    FN.refreshStock()

    local brothId = (rec.broth and rec.broth ~= "") and rec.broth or STOCKPOT_DEFAULT_BROTH
    setCookStatus("汤锅: 倒汤底 " .. FN.itemLabel(brothId) .. "...")
    local okB, errB = deployerPushAndConsume(depName, depWrap, brothId, 1, 10, st, 0.10)
    if not okB then setCookStatus(errB or "倒汤底失败"); FN.pullToDestination(depName, depWrap, nil, false); return false end
    sleep(0.12); FN.pullToDestination(depName, depWrap, nil, false)

    for inpIdx, inp in ipairs(rec.inputs or {}) do
        local itemId = FN.resolveIngredient(rec, inpIdx, inp)
        local need = math.max(1, inp[2] or 1)
        setCookStatus("汤锅: 下料 " .. FN.itemLabel(itemId) .. "...")
        local okIn, errIn = deployerPushAndConsume(depName, depWrap, itemId, need, 10, st, 0.10)
        if not okIn then setCookStatus(errIn or "下料失败"); FN.pullToDestination(depName, depWrap, nil, false); return false end
    end

    setCookStatus("汤锅: 盖锅盖并锁机...")
    local okLid, errLid = deployerPushAndConsume(depName, depWrap, STOCKPOT_LID_ID, 1, 10, st, 0.08)
    FN.setStationRedstoneLock(st, true)
    if not okLid then setCookStatus(errLid or "盖锅盖失败"); FN.pullToDestination(depName, depWrap, nil, false); return false end

    local cookSec, waited = rec.cookSec or 16, 0
    while waited < cookSec do
        setCookStatus(string.format("汤锅: 锁机焖煮中 (%ds)...", math.max(1, math.ceil(cookSec - waited))))
        if FN.smartCookSleep(0.5) then FN.setStationRedstoneLock(st, true); return false end
        waited = waited + 0.5
    end

    FN.pullToDestination(depName, depWrap, nil, false)
    setCookStatus("汤锅: 开盖回收锅盖...")
    FN.setStationRedstoneLock(st, false)
    local lidTaken, waitLid = false, 0
    while waitLid < 10 do
        if FN.smartCookSleep(0.08) then FN.setStationRedstoneLock(st, true); FN.pullToDestination(depName, depWrap, nil, false); return false end
        waitLid = waitLid + 0.08
        if deployerCountItem(depWrap, STOCKPOT_LID_ID) >= 1 then FN.setStationRedstoneLock(st, true); lidTaken = true; break end
    end
    FN.setStationRedstoneLock(st, true); FN.pullToDestination(depName, depWrap, nil, false)
    if not lidTaken then setCookStatus("开盖超时(请检查锅盖/红石)"); return false end

    local hasContainer = (rec.container ~= nil and rec.container ~= "")
    local gotDish = false
    if hasContainer then
        setCookStatus("汤锅: 机械手盛汤中...")
        if FN.pushFromStorages(depName, rec.container, 1, nil, depWrap) < 1 then setCookStatus("缺容器: " .. FN.itemLabel(rec.container)); return false end
        FN.setStationRedstoneLock(st, false)
        local ws = 0
        while ws < 12 do
            if FN.smartCookSleep(0.15) then FN.setStationRedstoneLock(st, true); FN.pullToDestination(depName, depWrap, nil, false); return false end
            ws = ws + 0.15
            local _, dList = deployerCountItem(depWrap, rec.container)
            for _, it in pairs(dList) do if it and it.name ~= rec.container and it.name ~= STOCKPOT_LID_ID and it.name ~= BUCKET_ID and (it.count or 0) > 0 then gotDish = true; break end end
            if not gotDish and outWrap ~= depWrap then
                local okO, oList = pcall(outWrap.list)
                if okO and type(oList) == "table" and next(oList) ~= nil then gotDish = true end
            end
            if gotDish then break end
        end
        FN.setStationRedstoneLock(st, true)
    else
        setCookStatus("汤锅: 空手出锅中...")
        FN.setStationRedstoneLock(st, false)
        local wt = 0
        while wt < 10 do
            if FN.smartCookSleep(0.15) then FN.setStationRedstoneLock(st, true); FN.pullToDestination(depName, depWrap, nil, false); return false end
            wt = wt + 0.15
            local okD, dList = pcall(depWrap.list)
            if okD and type(dList) == "table" then
                for _, it in pairs(dList) do if it and it.name ~= STOCKPOT_LID_ID and it.name ~= BUCKET_ID and (it.count or 0) > 0 then gotDish = true; break end end
            end
            if not gotDish and outWrap ~= depWrap then
                local okO, oList = pcall(outWrap.list)
                if okO and type(oList) == "table" and next(oList) ~= nil then gotDish = true end
            end
            if gotDish then break end
        end
        FN.setStationRedstoneLock(st, true)
    end

    FN.setStationRedstoneLock(st, true); sleep(0.15)
    local okD, dList = pcall(depWrap.list)
    if okD and type(dList) == "table" then
        for slot, it in pairs(dList) do
            if it and (it.count or 0) > 0 then
                local isTool = (it.name == STOCKPOT_LID_ID or it.name == rec.container or it.name == BUCKET_ID or it.name == brothId)
                FN.pullToDestination(depName, depWrap, slot, (not isTool) and toServe)
            end
        end
    end
    if outWrap ~= depWrap then FN.pullToDestination(outName, outWrap, nil, toServe) end
    FN.refreshStock()
    if not gotDish then setCookStatus("汤锅出锅超时，已回收锅盖/容器"); return false end
    return true
end

function FN.cookOneBatch(rec, batchIdx, isSub, wantServeBox)
    local st = STATIONS[rec.kind]
    if not st or not FN.isStationReady(rec.kind) then
        setCookStatus("缺少对应厨具工位"); return false
    end
    local toServe = (not isSub) and (wantServeBox == true) and FN.hasServeBox()

    if rec.kind == "skillet" and FN.isWokDeployerStation(st) then
        return cookWokDeployer(rec, st, toServe)
    end
    if rec.kind == "stockpot" then
        return cookStockpotDeployer(rec, st, toServe)
    end

    if rec.kind == "oven" then
        local fuel = FN.refreshOvenFuel()
        if fuel.detectable and fuel.count <= 3 then
            local added, fid = FN.autoRefuelOven(4, 8)
            if added > 0 then
                FN.setToast(string.format("✓ 烤炉自动补燃: %s x%d", FN.itemLabel(fid), added), 2.0, "ok")
                fuel = FN.refreshOvenFuel()
            end
        end
        if fuel.detectable and fuel.count <= 0 then
            local recentlyLit = (batchIdx and batchIdx > 1) and ((os.clock() - (state.ovenHadFuelAt or 0)) < 60)
            if not recentlyLit then setCookStatus("烤炉缺燃料且冰箱无煤/木炭"); return false end
        end
    end

    local hasDirectPot = (rec.kind == "pot" and #(st.targets or {}) > 0)
    local useDirect = hasDirectPot or (st.inWrap == nil and st.wrap ~= nil)
    local inTargets = hasDirectPot and st.targets or (st.inWrap and { { name = st.input, wrap = st.inWrap } } or (st.targets or {}))
    local cTargets = st.cInWrap and { { name = st.containerInput, wrap = st.cInWrap } }
        or (hasDirectPot and st.targets or inTargets)
    local outTargets = {}
    if st.outWrap then table.insert(outTargets, { name = st.output, wrap = st.outWrap, isHopper = true }) end
    if hasDirectPot or not st.outWrap then
        for _, t in ipairs(st.targets or {}) do table.insert(outTargets, { name = t.name, wrap = t.wrap, isDirect = true }) end
    end
    local outSlot = (st.outSlot and st.outSlot > 0) and st.outSlot or 0

    setCookStatus("清理工位并配菜...")
    FN.cleanStation(st)

    local slotIdx = 1
    local inSlots = st.inSlots or {1}
    local strictPot = (useDirect and (rec.kind == "pot" or rec.kind == "oven"))
    local splitPerSlot = (useDirect and (rec.kind == "pot" or rec.kind == "barrel") and #inSlots > 1)
    for inpIdx, inp in ipairs(rec.inputs or {}) do
        local itemId = FN.resolveIngredient(rec, inpIdx, inp)
        local need = math.max(1, inp[2] or 1)
        local moved = 0
        if splitPerSlot then
            for _ = 1, need do
                local tSlot = inSlots[math.min(slotIdx, #inSlots)]
                local remSlots = {}
                for si = slotIdx, #inSlots do table.insert(remSlots, inSlots[si]) end
                local m1 = FN.pushToStationTargets(inTargets, itemId, 1, tSlot, remSlots, false)
                if m1 < 1 and hasDirectPot and st.inWrap then
                    m1 = FN.pushFromStorages(st.input, itemId, 1, nil, st.inWrap)
                end
                moved = moved + m1
                if m1 < 1 then break end
                slotIdx = slotIdx + 1
            end
        else
            local tSlot = useDirect and inSlots[math.min(slotIdx, #inSlots)] or nil
            moved = FN.pushToStationTargets(inTargets, itemId, need, tSlot, useDirect and inSlots or nil, not strictPot)
            slotIdx = slotIdx + 1
        end
        if moved < need then
            setCookStatus("投料失败/缺料: " .. FN.itemLabel(itemId))
            FN.cleanStation(st)
            return false
        end
    end

    if rec.container and rec.container ~= "" then
        local movedC = 0
        if st.cInWrap then
            movedC = FN.pushFromStorages(st.containerInput, rec.container, 1, nil, st.cInWrap)
        elseif hasDirectPot then
            local cSlot = (st.containerSlot and st.containerSlot > 0) and st.containerSlot or 8
            movedC = FN.pushToStationTargets(st.targets, rec.container, 1, cSlot, nil, true)
            if movedC < 1 and st.inWrap then movedC = FN.pushFromStorages(st.input, rec.container, 1, nil, st.inWrap) end
        else
            local cSlot = (useDirect and st.containerSlot and st.containerSlot > 0) and st.containerSlot or nil
            movedC = FN.pushToStationTargets(cTargets, rec.container, 1, cSlot, nil, (not strictPot) or (st.inWrap ~= nil))
        end
        if movedC < 1 then
            setCookStatus("碗槽拒收/缺容器: " .. FN.itemLabel(rec.container))
            FN.cleanStation(st)
            return false
        end
    end

    if st.rsSide and st.rsSide ~= "" then
        setCookStatus("等落料并触发红石脉冲...")
        if FN.smartCookSleep(st.inWrap and 0.9 or 0.35) then FN.cleanStation(st); return false end
        FN.pulseStationRedstone(st)
    end

    setCookStatus("正在烹饪中...")
    local waited, lastPulseAt, gotDish = 0, 0, false
    while waited < (CONFIG.COOK_TIMEOUT or 45) do
        if FN.smartCookSleep(CONFIG.POLL_INTERVAL or 0.30) then FN.cleanStation(st); return false end
        waited = waited + (CONFIG.POLL_INTERVAL or 0.30)
        for _, ot in ipairs(outTargets) do
            local ok, list = pcall(ot.wrap.list)
            if ok and type(list) == "table" then
                if ot.isDirect and outSlot > 0 then
                    local it = list[outSlot]
                    if it and it.count and it.count > 0 then gotDish = true; break end
                end
                for _, it in pairs(list) do
                    if it and it.name == rec.output and (it.count or 0) > 0 then gotDish = true; break end
                end
                if ot.isHopper and next(list) ~= nil then gotDish = true end
                if gotDish then break end
            end
        end
        if gotDish then break end
        if st.rsSide and st.rsSide ~= "" and (waited - lastPulseAt) >= 1.0 then
            lastPulseAt = waited
            FN.pulseStationRedstone(st)
        end
    end

    if not gotDish then
        setCookStatus("烹饪超时，已回收食材")
        FN.cleanStation(st)
        return false
    end

    sleep(0.15)
    local skipFuel = (st.fuelSlot and st.fuelSlot > 0) and st.fuelSlot or nil
    for _, ot in ipairs(outTargets) do
        if ot.isHopper then
            FN.pullToDestination(ot.name, ot.wrap, nil, toServe, nil)
        else
            local pulled = FN.pullToDestination(ot.name, ot.wrap, outSlot > 0 and outSlot or nil, toServe, skipFuel)
            if pulled == 0 and outSlot > 0 and rec.kind ~= "pot" then
                FN.pullToDestination(ot.name, ot.wrap, nil, toServe, skipFuel)
            end
        end
    end
    FN.refreshStock()
    return true
end

-- ============================================================
-- 5. 统一出餐调度器（单菜 / 购物车 / 被动常备餐）
-- ============================================================
local function runOrderQueueLoop(initialDirect, isAuto, wantServe)
    if state.cooking then return end
    FN.refreshStock()

    local firstOrd = initialDirect or state.cart[1]
    if not firstOrd then
        FN.setToast("点单购物车为空", 2.2, "warn"); return
    end
    local firstRec = state.recipes[firstOrd.recIdx]
    if not firstRec then FN.setToast("找不到对应菜谱", 2.5, "err"); return end

    local checkQty = (firstOrd.qty and firstOrd.qty > 0) and firstOrd.qty or 1
    local okChk, _, errChk = FN.planOrder(firstRec, checkQty)
    if not okChk then
        local msg = "✗ [" .. FN.cleanDishName(firstRec) .. "] " .. tostring(errChk or "缺料")
        state.cookStatus = msg
        FN.setToast(msg, 3.5, "err")
        if FN.drawUI then FN.drawUI() end
        return
    end

    state.runSubMode = (state.mode ~= "run") and state.mode or "menu"
    state.mode = "run"
    state.cooking = true
    state.stopReq = false
    state.autoActive = (isAuto == true)
    state.cartActive = (initialDirect == nil and not isAuto)
    state.runStartTime = os.clock()
    state.runLogs = {}

    local totalServed, hadErr = 0, nil
    local activeDirect = initialDirect
    local orderIdx = 0

    while not state.stopReq do
        local curOrd = activeDirect or ((not isAuto) and state.cart[1] or nil)
        if not curOrd then break end
        local isFromCart = (activeDirect == nil)
        activeDirect = nil
        orderIdx = orderIdx + 1
        state.cartOrderIdx = orderIdx
        state.cartOrderTot = orderIdx + #(state.cart or {}) - (isFromCart and 1 or 0)

        local rec = state.recipes[curOrd.recIdx]
        if not rec then
            if isFromCart then table.remove(state.cart, 1) end
        else
            local isInf = ((curOrd.qty or 1) == 0)
            state.mainTask = rec.name
            state.activeOrderName = rec.name
            FN.recordRecent(rec)

            local doneThisOrder = 0
            local orderFailed = false
            local loopContinue = true
            while loopContinue and not state.stopReq do
                FN.refreshStock()
                local planQty = isInf and 1 or (curOrd.qty or 1)
                local okP, steps, errP = FN.planOrder(rec, planQty)
                if not okP or #steps == 0 then
                    if isInf and doneThisOrder > 0 then
                        loopContinue = false; break
                    end
                    hadErr = "✗ [" .. FN.cleanDishName(rec) .. "] " .. tostring(errP or "缺料")
                    setCookStatus(hadErr)
                    orderFailed = true
                    break
                end

                local stepGoal = 0
                for _, stp in ipairs(steps) do stepGoal = stepGoal + (stp.qty or 1) end
                state.runGoal = isInf and 0 or stepGoal
                state.runCount = isInf and doneThisOrder or 0

                for _, stp in ipairs(steps) do
                    local sRec = stp.rec
                    if sRec then
                        state.subTask = stp.isSub and ("[前置] " .. FN.cleanDishName(sRec)) or FN.cleanDishName(sRec)
                        for bIdx = 1, (stp.qty or 1) do
                            if state.stopReq then break end
                            FN.refreshStock()
                            local ok = FN.cookOneBatch(sRec, bIdx, stp.isSub, wantServe)
                            if ok then
                                state.runCount = state.runCount + 1
                                if not stp.isSub then
                                    totalServed = totalServed + 1
                                    doneThisOrder = doneThisOrder + 1
                                    FN.recordCookFreq(rec, 1)
                                    if isFromCart and state.cart[1] == curOrd then
                                        curOrd.qty = math.max(0, (curOrd.qty or 1) - 1)
                                        if curOrd.qty <= 0 then table.remove(state.cart, 1) end
                                    end
                                end
                                if FN.drawUI then FN.drawUI() end
                            else
                                orderFailed = true
                                hadErr = state.cookStatus
                                break
                            end
                        end
                    end
                    if state.stopReq or orderFailed then break end
                end
                if not isInf or orderFailed then loopContinue = false end
            end

            if doneThisOrder > 0 then
                local elapsed = math.floor(os.clock() - state.runStartTime)
                local srcTag = isAuto and "被动" or (isFromCart and "加购" or "点单")
                table.insert(state.jobHistory, 1, {
                    src = srcTag, name = FN.cleanDishName(rec), qty = doneThisOrder,
                    elapsed = elapsed, result = orderFailed and "中断" or "完成",
                })
                while #state.jobHistory > 30 do table.remove(state.jobHistory) end
                FN.recordKitchenLog(srcTag, string.format("%s x%d (%s)", FN.cleanDishName(rec), doneThisOrder, orderFailed and "中断" or "完成"), orderFailed and "warn" or "ok")
            end
            if orderFailed then break end
        end
    end

    state.cooking = false
    state.autoActive = false
    state.cartActive = false
    state.activeOrderName = ""
    state.mode = state.runSubMode or "menu"
    FN.refreshStock()
    if state.stopReq then
        FN.setToast("已停火并回收食材（未完成订单已保留）", 3.0, "warn")
    elseif hadErr then
        FN.setToast(hadErr, 3.8, "err")
    elseif totalServed > 0 then
        FN.setToast(string.format("✓ 出餐完成！共 %d 份", totalServed), 3.0, "ok")
    end
    state.stopReq = false
    if FN.drawUI then FN.drawUI() end
end

function FN.runProduction(rec, qty)
    if not rec then return end
    local wantServe = (state.outputDest == "chest")
    runOrderQueueLoop({ name = rec.name, recIdx = rec._idx, qty = qty or 1 }, false, wantServe)
end

function FN.runCartProduction()
    local wantServe = (state.outputDest == "chest")
    runOrderQueueLoop(nil, false, wantServe)
end

function FN.checkAndRunPassive(manualTrigger)
    if state.cooking or (not state.autoEnabled and not manualTrigger) then return false end
    if #(state.autoRules or {}) == 0 then
        if manualTrigger then FN.setToast("暂无常备餐规则，请先添加菜品", 2.5, "warn") end
        return false
    end
    FN.refreshStock()
    local ranAny = false
    for _, rule in ipairs(state.autoRules) do
        if rule.enabled and rule.recipeName then
            local rec = state.recByName[rule.recipeName]
            if rec and rec.output then
                local curTotal = FN.getTotalDishStock(rec.output)
                local deficit = (rule.minStock or 8) - curTotal
                if deficit > 0 then
                    local maxC = select(1, FN.calcMaxCookable(rec))
                    if maxC > 0 then
                        local makeQty = math.min(deficit, maxC)
                        local wantServe = (state.autoDest == "chest")
                        runOrderQueueLoop({ name = rec.name, recIdx = rec._idx, qty = makeQty }, true, wantServe)
                        ranAny = true
                        if state.stopReq then break end
                    end
                end
            end
        end
    end
    if manualTrigger and not ranAny then
        FN.setToast("✓ 巡检完毕：常备餐均已充足（或暂缺原料）", 2.6, "ok")
    end
    return ranAny
end

function FN.scanPotIntoEditor()
    local ed = state.ed
    local st = STATIONS[ed.kind]
    local srcWrap = (st and st.wrap) or (st and st.inWrap) or (SERVE_BOX and SERVE_BOX.wrap)
    if not srcWrap then FN.setToast("未检测到对应厨具或出餐箱", 2.8, "err"); return end
    local ok, list = pcall(srcWrap.list)
    if not (ok and type(list) == "table") then FN.setToast("读取槽位失败", 2.5, "err"); return end
    local inMap, inOrder = {}, {}
    local cSlot = (st and st.wrap) and (st.containerSlot or 0) or 0
    local oSlot = (st and st.wrap) and (st.outSlot or 0) or 0
    for slot, it in pairs(list) do
        if it and it.name and (it.count or 0) > 0 then
            if oSlot > 0 and slot == oSlot then
                ed.output = it.name; ed.outCount = it.count
                if ed.name == "" then ed.name = FN.itemLabel(it.name) end
            elseif cSlot > 0 and slot == cSlot then
                ed.container = it.name
            else
                if not inMap[it.name] then inMap[it.name] = 0; table.insert(inOrder, it.name) end
                inMap[it.name] = inMap[it.name] + it.count
            end
        end
    end
    if #inOrder > 0 then
        ed.inputs = {}
        for _, id in ipairs(inOrder) do table.insert(ed.inputs, { id, inMap[id] }) end
    end
    FN.setToast(string.format("✓ 已扫入 %d 种食材", #ed.inputs), 2.5, "ok")
end
