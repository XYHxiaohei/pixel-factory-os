-- ============================================================
-- kos_logistics.lua · 莫奈智能厨房 硬件扫描、冰箱物流、理仓与外卖速递
-- ============================================================

local lastPushErr = ""
local expReceiptSeq = 0

function FN.isExcluded(name)
    for _, ex in ipairs(CONFIG.EXCLUDE_PERIPHERALS or {}) do
        if ex == name then return true end
    end
    return false
end

function FN.classifyKitchenPeripheral(name, pType)
    local low = (tostring(name) .. " " .. tostring(pType)):lower()
    if low:find("stockpot") then
        return "stockpot"
    elseif low:find("cooking_pot") or low:find("soup_pot") or low:find("cauldron") then
        return "pot"
    elseif low:find("kaleidoscope_cookery:pot") or low:find("skillet") or low:find("frying_pan") or low:find("wok") or low:find("stove") or low:find("grill") then
        return "skillet"
    elseif low:find("cutting_board") or low:find("chopping") then
        return "board"
    elseif low:find("ferment") or low:find("keg") or low:find("wine") or low:find("vinery") or low:find("aging") or low:find("brew") then
        return "barrel"
    elseif low:find("smoker") or low:find("furnace") or low:find("oven") then
        return "oven"
    end
    return nil
end

function FN.isWokDeployerStation(st)
    if not st then return false end
    local inN = tostring(st.input or ""):lower()
    local nm  = tostring(st.name or ""):lower()
    return (inN:find("deployer") ~= nil) or (nm:find("deployer") ~= nil)
end

function FN.isStationReady(kind)
    local st = STATIONS[kind]
    if not st then return false end
    if (kind == "skillet" or kind == "stockpot") and st.inWrap ~= nil and FN.isWokDeployerStation(st) then
        return true
    end
    return (st.wrap ~= nil) or (st.inWrap ~= nil and st.outWrap ~= nil)
end

function FN.hasServeBox()
    return SERVE_BOX ~= nil and SERVE_BOX.wrap ~= nil
end

function FN.getActiveDestLabel()
    if state.outputDest == "chest" and FN.hasServeBox() then
        return FN.tr("Serve Box", "指定出餐箱")
    end
    return FN.tr("Fridge", "主冰箱")
end

function FN.scanKitchen()
    monitor, monitorName = nil, nil
    if CONFIG.MONITOR and CONFIG.MONITOR ~= "" then
        local m = FN.wrapOpt(CONFIG.MONITOR)
        if m and m.setTextScale then monitor, monitorName = m, CONFIG.MONITOR end
    end
    if not monitor then
        for _, n in ipairs(peripheral.getNames()) do
            if peripheral.getType(n) == "monitor" and not FN.isExcluded(n) then
                local m = FN.wrapOpt(n)
                if m then monitor, monitorName = m, n; break end
            end
        end
    end
    if monitor and monitor.setTextScale then
        pcall(monitor.setTextScale, CONFIG.MONITOR_TEXT_SCALE or 0.5)
    end

    STORAGES = {}
    SERVE_BOX = nil
    STATIONS = {}
    ALL_INVENTORIES = {}
    ALL_RS_RELAYS = {}

    local usedNames = {}
    local effServe = (state.hwBinds and state.hwBinds.serveChest ~= "") and state.hwBinds.serveChest or CONFIG.SERVE_CHEST
    if effServe and effServe ~= "" then
        local w = FN.wrapOpt(effServe)
        if w and w.list then
            SERVE_BOX = { name = effServe, wrap = w }
            usedNames[effServe] = true
        end
    end
    if CONFIG.INPUT_CHEST and CONFIG.INPUT_CHEST ~= "" then
        usedNames[CONFIG.INPUT_CHEST] = true
    end
    for _, pb in ipairs(CONFIG.PACKAGER_BUFFERS or {}) do
        if type(pb) == "string" and pb ~= "" then usedNames[pb] = true end
    end

    -- 1. 加载手动/界面绑定的 6 大工位
    for _, kind in ipairs(STATION_ORDER) do
        local cfg = CONFIG.STATIONS[kind] or {}
        local sb = (state.hwBinds and state.hwBinds.stations and state.hwBinds.stations[kind]) or {}
        local effIn  = (sb.input and sb.input ~= "") and sb.input
            or ((kind == "pot" and state.hwBinds and state.hwBinds.potInput ~= "") and state.hwBinds.potInput or (cfg.input or ""))
        local effCon = (sb.containerInput and sb.containerInput ~= "") and sb.containerInput or (cfg.containerInput or "")
        local effOut = (sb.output and sb.output ~= "") and sb.output
            or ((kind == "pot" and state.hwBinds and state.hwBinds.potOutput ~= "") and state.hwBinds.potOutput or (cfg.output or ""))
        local st = {
            kind           = kind,
            name           = cfg.name or "",
            wrap           = FN.wrapOpt(cfg.name),
            targets        = {},
            input          = effIn,
            inWrap         = FN.wrapOpt(effIn),
            containerInput = effCon,
            cInWrap        = FN.wrapOpt(effCon),
            output         = effOut,
            outWrap        = FN.wrapOpt(effOut),
            containerSlot  = cfg.containerSlot or 0,
            outSlot        = cfg.outSlot or 0,
            fuelSlot       = cfg.fuelSlot or 0,
            inSlots        = cfg.inSlots or {1},
            rsRelay        = (sb.rsRelay and sb.rsRelay ~= "") and sb.rsRelay or (cfg.rsRelay or ""),
            rsSide         = (sb.rsRelay and sb.rsRelay ~= "") and ((sb.rsSide and sb.rsSide ~= "") and sb.rsSide or "all") or (cfg.rsSide or ""),
        }
        if st.wrap then
            usedNames[st.name] = true
            table.insert(st.targets, { name = st.name, wrap = st.wrap })
        end
        if st.inWrap then usedNames[st.input] = true end
        if st.cInWrap then usedNames[st.containerInput] = true end
        if st.outWrap then usedNames[st.output] = true end
        STATIONS[kind] = st
    end

    -- 2. 自动识别网络中的厨具与冰箱容器
    local cfgStorages = {}
    for _, sn in ipairs(CONFIG.STORAGES or {}) do cfgStorages[sn] = true end
    local hasManualStorages = (#(CONFIG.STORAGES or {}) > 0)

    local seenPeriphs = {}
    for _, n in ipairs(peripheral.getNames()) do
        if not seenPeriphs[n] and not FN.isExcluded(n) then
            seenPeriphs[n] = true
            local pType = peripheral.getType(n) or ""
            local w = FN.wrapOpt(n)
            if w and type(w.list) == "function" and type(w.size) == "function" then
                local okSz, sz = pcall(w.size)
                table.insert(ALL_INVENTORIES, { name = n, pType = pType, size = (okSz and sz) or 0, wrap = w })
                if not usedNames[n] then
                    local stKind = FN.classifyKitchenPeripheral(n, pType)
                    if stKind and STATIONS[stKind] then
                        if not STATIONS[stKind].wrap then
                            STATIONS[stKind].name = n
                            STATIONS[stKind].wrap = w
                        end
                        table.insert(STATIONS[stKind].targets, { name = n, wrap = w })
                        usedNames[n] = true
                    elseif (not hasManualStorages) or cfgStorages[n] then
                        local low = (n .. " " .. pType):lower()
                        local isBox = cfgStorages[n] or low:find("chest") or low:find("barrel") or low:find("vault")
                            or low:find("drawer") or low:find("fridge") or low:find("cabinet") or low:find("pantry")
                            or low:find("shulker") or low:find("crate") or low:find("storage")
                        if isBox then
                            table.insert(STORAGES, { name = n, wrap = w })
                            usedNames[n] = true
                        end
                    end
                end
            end
        end
    end

    -- 3. 自动识别红石继电器
    local usedRelays = {}
    for _, kind in ipairs(STATION_ORDER) do
        local st = STATIONS[kind]
        if st and st.rsRelay and st.rsRelay ~= "" then usedRelays[st.rsRelay] = true end
    end
    for _, n in ipairs(peripheral.getNames()) do
        if not FN.isExcluded(n) then
            local pType = tostring(peripheral.getType(n) or ""):lower()
            local w = FN.wrapOpt(n)
            local isRs = (pType == "redstone_relay" or pType:find("redstone") or n:lower():find("redstone"))
                or (w and type(w.setOutput) == "function" and type(w.list) ~= "function")
            if isRs and w and type(w.setOutput) == "function" then
                table.insert(ALL_RS_RELAYS, n)
                for _, rk in ipairs({ "board", "stockpot", "skillet" }) do
                    if STATIONS[rk] and (STATIONS[rk].rsRelay == "" or not STATIONS[rk].rsRelay) and not usedRelays[n] then
                        STATIONS[rk].rsRelay = n
                        if not STATIONS[rk].rsSide or STATIONS[rk].rsSide == "" then STATIONS[rk].rsSide = "all" end
                        usedRelays[n] = true
                        break
                    end
                end
            end
        end
    end
    table.sort(ALL_RS_RELAYS)
    table.sort(ALL_INVENTORIES, function(a, b) return a.name < b.name end)

    -- 4. 自动识别机械动力机械手并待机红石锁停
    for _, dk in ipairs({ "skillet", "stockpot" }) do
        local st = STATIONS[dk]
        if st and st.inWrap and not st.outWrap and tostring(st.input or ""):lower():find("deployer") then
            st.output = st.input; st.outWrap = st.inWrap
        elseif st and not st.inWrap then
            for _, inv in ipairs(ALL_INVENTORIES) do
                local low = (inv.name .. " " .. (inv.pType or "")):lower()
                if low:find("deployer") and not usedNames[inv.name] then
                    st.input = inv.name; st.inWrap = inv.wrap
                    if not st.outWrap then st.output = inv.name; st.outWrap = inv.wrap end
                    usedNames[inv.name] = true
                    break
                end
            end
        end
    end
    for _, dk in ipairs({ "skillet", "stockpot" }) do
        local st = STATIONS[dk]
        if st and st.rsRelay and st.rsRelay ~= "" then
            local rel = FN.wrapOpt(st.rsRelay)
            if rel and rel.setOutput then
                local sides = (not st.rsSide or st.rsSide == "" or st.rsSide == "all")
                    and { "bottom", "top", "front", "back", "left", "right" } or { st.rsSide }
                for _, sd in ipairs(sides) do pcall(rel.setOutput, sd, true) end
            end
        end
    end

    FN.refreshKinetic()
end

function FN.refreshKinetic()
    local kin = { hasAny = false, maxPct = 0, mainRpm = nil, over = false }
    for _, n in ipairs(peripheral.getNames()) do
        if not FN.isExcluded(n) then
            local pType = tostring(peripheral.getType(n) or ""):lower()
            if pType:find("stressometer") then
                local w = FN.wrapOpt(n)
                if w and w.getStress and w.getStressCapacity then
                    local ok1, st = pcall(w.getStress)
                    local ok2, cap = pcall(w.getStressCapacity)
                    if ok1 and ok2 and type(st) == "number" and type(cap) == "number" then
                        kin.hasAny = true
                        local pct = (cap > 0) and math.floor(st / cap * 100 + 0.5) or (st > 0 and 999 or 0)
                        if pct > kin.maxPct then kin.maxPct = pct end
                        if st > cap and cap > 0 then kin.over = true end
                    end
                end
            elseif pType:find("speedometer") then
                local w = FN.wrapOpt(n)
                if w and w.getSpeed then
                    local okS, rpm = pcall(w.getSpeed)
                    if okS and type(rpm) == "number" then
                        kin.hasAny = true
                        if kin.mainRpm == nil or math.abs(rpm) > math.abs(kin.mainRpm) then
                            kin.mainRpm = rpm
                        end
                    end
                end
            end
        end
    end
    state.kinetic = kin
end

function FN.hasPantryFuel()
    for _, fid in ipairs(OVEN_FUELS) do
        if (state.stock[fid] or 0) > 0 then return true, fid end
    end
    return false, nil
end

function FN.refreshOvenFuel()
    local info = { detectable = false, count = 0, name = "", id = "" }
    local st = STATIONS.oven
    if st then
        local fSlot = (st.fuelSlot and st.fuelSlot > 0) and st.fuelSlot or 2
        local seenWrap = false
        for _, t in ipairs(st.targets or {}) do
            if t.wrap and type(t.wrap.list) == "function" then
                seenWrap = true
                local ok, list = pcall(t.wrap.list)
                if ok and type(list) == "table" then
                    local it = list[fSlot]
                    if it and it.name and (it.count or 0) > 0 then
                        info.count = info.count + (it.count or 0)
                        if info.id == "" then
                            info.id = it.name
                            info.name = FN.itemLabel(it.name)
                        end
                    end
                end
            end
        end
        info.detectable = seenWrap
    end
    state.ovenFuel = info
    if info.detectable and info.count > 0 then state.ovenHadFuelAt = os.clock() end
    return info
end

function FN.getTotalDishStock(itemId)
    if not itemId or itemId == "" then return 0 end
    return (state.stock[itemId] or 0) + (state.serveStock[itemId] or 0)
end

function FN.refreshStock()
    local map, slotsMap = {}, {}
    local used, total = 0, 0
    for _, s in ipairs(STORAGES) do
        local okSz, sz = pcall(s.wrap.size)
        if okSz and type(sz) == "number" then total = total + sz end
        local ok, list = pcall(s.wrap.list)
        if ok and type(list) == "table" then
            for _, it in pairs(list) do
                if it and it.name and (it.count or 0) > 0 then
                    used = used + 1
                    map[it.name] = (map[it.name] or 0) + (it.count or 0)
                    slotsMap[it.name] = (slotsMap[it.name] or 0) + 1
                end
            end
        end
    end
    state.stock = map
    state.slotMap = slotsMap
    state.vaultUsed = used
    state.vaultTotal = total
    state.cookableCache = {}

    -- 同步统计出餐箱现货（供被动常备餐计算“冰箱+出餐箱”总存量）
    local srvMap = {}
    if SERVE_BOX and SERVE_BOX.wrap then
        local okS, sList = pcall(SERVE_BOX.wrap.list)
        if okS and type(sList) == "table" then
            for _, it in pairs(sList) do
                if it and it.name and (it.count or 0) > 0 then
                    srvMap[it.name] = (srvMap[it.name] or 0) + (it.count or 0)
                end
            end
        end
    end
    state.serveStock = srvMap

    FN.refreshOvenFuel()
    local depHasShovel, depHasLid = false, false
    if STATIONS.skillet and STATIONS.skillet.inWrap and FN.isWokDeployerStation(STATIONS.skillet) then
        local okL, dl = pcall(STATIONS.skillet.inWrap.list)
        if okL and type(dl) == "table" then
            for _, it in pairs(dl) do
                if it and it.name == WOK_SHOVEL_ID and (it.count or 0) > 0 then depHasShovel = true; break end
            end
        end
    end
    if STATIONS.stockpot and STATIONS.stockpot.inWrap and FN.isWokDeployerStation(STATIONS.stockpot) then
        local okL, dl = pcall(STATIONS.stockpot.inWrap.list)
        if okL and type(dl) == "table" then
            for _, it in pairs(dl) do
                if it and it.name == STOCKPOT_LID_ID and (it.count or 0) > 0 then depHasLid = true; break end
            end
        end
    end
    state.deployerHasShovel = depHasShovel
    state.deployerHasLid = depHasLid

    local arr = {}
    for id, cnt in pairs(map) do
        table.insert(arr, { id = id, name = FN.itemLabel(id), count = cnt, slots = slotsMap[id] or 1 })
    end
    table.sort(arr, function(a, b)
        if state.vaultSort == "slots" then
            if a.slots ~= b.slots then return a.slots > b.slots end
        elseif state.vaultSort == "name" then
            return a.name < b.name
        end
        if a.count == b.count then return a.name < b.name end
        return a.count > b.count
    end)
    state.pantryList = arr
end

function FN.getLastPushErr() return lastPushErr end

function FN.pushFromStorages(targetName, itemId, wantCount, targetSlot, targetWrap)
    local rem = wantCount
    lastPushErr = ""
    for _, s in ipairs(STORAGES) do
        if rem <= 0 then break end
        local ok, list = pcall(s.wrap.list)
        if ok and type(list) == "table" then
            for slot, it in pairs(list) do
                if rem <= 0 then break end
                if it and it.name == itemId then
                    local beforeCnt = it.count or 0
                    local okP, moved
                    if targetSlot then
                        okP, moved = pcall(s.wrap.pushItems, targetName, slot, rem, targetSlot)
                    else
                        okP, moved = pcall(s.wrap.pushItems, targetName, slot, rem)
                    end
                    local got = (okP and type(moved) == "number") and moved or 0
                    if not okP then lastPushErr = tostring(moved) end
                    if got <= 0 and beforeCnt > 0 then
                        local okA, listA = pcall(s.wrap.list)
                        if okA and type(listA) == "table" then
                            local afterIt = listA[slot]
                            local afterCnt = (afterIt and afterIt.name == itemId) and (afterIt.count or 0) or 0
                            if beforeCnt - afterCnt > 0 then got = math.min(rem, beforeCnt - afterCnt) end
                        end
                    end
                    if got <= 0 and targetWrap and targetWrap.pullItems then
                        local okQ, movedQ
                        if targetSlot then
                            okQ, movedQ = pcall(targetWrap.pullItems, s.name, slot, rem, targetSlot)
                        else
                            okQ, movedQ = pcall(targetWrap.pullItems, s.name, slot, rem)
                        end
                        if okQ and type(movedQ) == "number" and movedQ > 0 then got = movedQ
                        elseif not okQ then lastPushErr = tostring(movedQ) end
                    end
                    if got > 0 then rem = rem - got end
                end
            end
        end
    end
    return wantCount - rem
end

function FN.pushToStationTargets(targets, itemId, wantCount, targetSlot, fallbackSlots, allowNilFallback)
    local moved = 0
    if targetSlot then
        for _, t in ipairs(targets) do
            if moved >= wantCount then break end
            moved = moved + FN.pushFromStorages(t.name, itemId, wantCount - moved, targetSlot, t.wrap)
        end
    end
    if moved < wantCount and type(fallbackSlots) == "table" then
        for _, sl in ipairs(fallbackSlots) do
            if moved >= wantCount then break end
            if sl ~= targetSlot then
                for _, t in ipairs(targets) do
                    if moved >= wantCount then break end
                    moved = moved + FN.pushFromStorages(t.name, itemId, wantCount - moved, sl, t.wrap)
                end
            end
        end
    end
    if moved < wantCount and allowNilFallback then
        for _, t in ipairs(targets) do
            if moved >= wantCount then break end
            moved = moved + FN.pushFromStorages(t.name, itemId, wantCount - moved, nil, t.wrap)
        end
    end
    return moved
end

function FN.autoRefuelOven(targetMin, pushAmt)
    local st = STATIONS.oven
    if not st or #(st.targets or {}) == 0 then return 0, nil end
    local fSlot = (st.fuelSlot and st.fuelSlot > 0) and st.fuelSlot or 2
    local cur = FN.refreshOvenFuel()
    if not cur.detectable or cur.count >= (targetMin or 4) then return 0, nil end
    local need = math.max(1, pushAmt or 8)
    for _, fid in ipairs(OVEN_FUELS) do
        local have = state.stock[fid] or 0
        if have > 0 then
            local want = math.min(need, have)
            local moved = FN.pushToStationTargets(st.targets, fid, want, fSlot, { fSlot }, false)
            if moved > 0 then
                state.stock[fid] = math.max(0, (state.stock[fid] or 0) - moved)
                FN.refreshOvenFuel()
                return moved, fid
            end
        end
    end
    return 0, nil
end

function FN.pullToDestination(srcName, srcWrap, srcSlot, toServe, skipSlot)
    if not srcWrap then return 0 end
    local destList = {}
    if toServe and SERVE_BOX then table.insert(destList, SERVE_BOX) end
    for _, s in ipairs(STORAGES) do table.insert(destList, s) end
    local total = 0
    local ok, list = pcall(srcWrap.list)
    if not (ok and type(list) == "table") then return 0 end
    for slot, it in pairs(list) do
        if (not skipSlot or skipSlot == 0 or slot ~= skipSlot) and (not srcSlot or srcSlot == 0 or slot == srcSlot) and it and it.count and it.count > 0 then
            for _, d in ipairs(destList) do
                local okM, moved = pcall(srcWrap.pushItems, d.name, slot)
                if okM and type(moved) == "number" and moved > 0 then
                    total = total + moved
                    break
                end
            end
        end
    end
    return total
end

function FN.deliverToServeBox(itemId, qty)
    if not SERVE_BOX or not SERVE_BOX.wrap then
        FN.setToast("请先在【工位】页绑定出餐箱", 2.5, "warn")
        return 0
    end
    local moved = FN.pushFromStorages(SERVE_BOX.name, itemId, math.max(1, qty or 1), nil, SERVE_BOX.wrap)
    if moved > 0 then
        FN.recordVaultRecent(itemId)
        FN.refreshStock()
        FN.setToast(string.format("✓ 已取 %s x%d 到出餐箱", FN.itemLabel(itemId), moved), 2.3, "ok")
    else
        FN.setToast("取出失败：冰箱不足或出餐箱已满", 2.5, "warn")
    end
    return moved
end

function FN.depositServeBox()
    if not SERVE_BOX or not SERVE_BOX.wrap then
        FN.setToast("请先在【工位】页绑定出餐箱", 2.5, "warn")
        return 0
    end
    local ok, list = pcall(SERVE_BOX.wrap.list)
    if not (ok and type(list) == "table") then
        FN.setToast("无法读取出餐箱", 2.5, "err")
        return 0
    end
    if next(list) == nil then
        FN.setToast("出餐箱目前是空的", 2.2, "warn")
        return 0
    end
    local total = 0
    for slot, it in pairs(list) do
        if it and it.name and (it.count or 0) > 0 then
            local moved = 0
            for _, s in ipairs(STORAGES) do
                local okS, sList = pcall(s.wrap.list)
                local hasSame = false
                if okS and type(sList) == "table" then
                    for _, sit in pairs(sList) do
                        if sit and sit.name == it.name then hasSame = true; break end
                    end
                end
                if hasSame then
                    local okM, m = pcall(SERVE_BOX.wrap.pushItems, s.name, slot)
                    if okM and type(m) == "number" and m > 0 then
                        moved = moved + m
                        if moved >= it.count then break end
                    end
                end
            end
            if moved < it.count then
                for _, s in ipairs(STORAGES) do
                    local okM, m = pcall(SERVE_BOX.wrap.pushItems, s.name, slot)
                    if okM and type(m) == "number" and m > 0 then
                        moved = moved + m
                        if moved >= it.count then break end
                    end
                end
            end
            total = total + moved
        end
    end
    FN.refreshStock()
    if total > 0 then
        FN.setToast(string.format("✓ 已从出餐箱收回 %d 件物品回冰箱", total), 2.5, "ok")
    else
        FN.setToast("冰箱空间已满，无法收回", 2.8, "err")
    end
    return total
end

function FN.defragmentStorages()
    local beforeUsed = state.vaultUsed or 0
    local partials = {}
    for sIdx, s in ipairs(STORAGES) do
        local ok, list = pcall(s.wrap.list)
        if ok and type(list) == "table" then
            for slot, it in pairs(list) do
                if it and it.name and (it.count or 0) > 0 and (it.count or 0) < 64 then
                    local key = it.name .. "|" .. tostring(it.nbt or "")
                    partials[key] = partials[key] or {}
                    table.insert(partials[key], { sIdx = sIdx, name = s.name, wrap = s.wrap, slot = slot, count = it.count })
                end
            end
        end
    end
    local ops = 0
    for _, arr in pairs(partials) do
        if #arr > 1 then
            local dst = arr[1]
            for i = #arr, 2, -1 do
                local src = arr[i]
                local okM, m = pcall(src.wrap.pushItems, dst.name, src.slot, 64, dst.slot)
                if okM and type(m) == "number" and m > 0 then ops = ops + 1 end
            end
        end
    end
    FN.refreshStock()
    local freed = math.max(0, beforeUsed - (state.vaultUsed or 0))
    FN.setToast(string.format("✓ 理箱完成：合并 %d 次，释放 %d 格", ops, freed), 2.8, "ok")
    return freed
end

function FN.intakeFromInputChest()
    if not CONFIG.INPUT_CHEST or CONFIG.INPUT_CHEST == "" then return 0 end
    local w = FN.wrapOpt(CONFIG.INPUT_CHEST)
    if not w or not w.list then return 0 end
    local moved = FN.pullToDestination(CONFIG.INPUT_CHEST, w, nil, false, nil)
    if moved > 0 then FN.refreshStock() end
    return moved
end

function FN.flushPackagerBuffers()
    if type(CONFIG.PACKAGER_BUFFERS) ~= "table" or #CONFIG.PACKAGER_BUFFERS == 0 then return 0 end
    local tgt = (CONFIG.PACKAGER_TARGET and CONFIG.PACKAGER_TARGET ~= "") and CONFIG.PACKAGER_TARGET
        or (SERVE_BOX and SERVE_BOX.name or nil)
    if not tgt then return 0 end
    local moved = 0
    for _, pb in ipairs(CONFIG.PACKAGER_BUFFERS) do
        local w = FN.wrapOpt(pb)
        if w and w.list then
            local ok, list = pcall(w.list)
            if ok and type(list) == "table" then
                for slot, it in pairs(list) do
                    if it and (it.count or 0) > 0 then
                        local okM, m = pcall(w.pushItems, tgt, slot)
                        if okM and type(m) == "number" and m > 0 then moved = moved + m end
                    end
                end
            end
        end
    end
    return moved
end

-- ============================================================
-- 机械动力 6.0 打包机外卖速递 (Create_StockTicker)
-- ============================================================
function FN.findStockTicker()
    for _, name in ipairs(peripheral.getNames()) do
        if not FN.isExcluded(name) then
            local pType = peripheral.getType(name) or ""
            local low = pType:lower()
            if pType == "Create_StockTicker" or low:find("stock_ticker", 1, true) or low:find("stockticker", 1, true) then
                local w = FN.wrapOpt(name)
                if w and w.stock then return w, name end
            end
        end
    end
    return nil, nil
end

function FN.refreshExpressStock()
    local tk, tkName = FN.findStockTicker()
    state.expTickerName = tkName
    if not tk then
        state.expStock = {}
        state.expTotal = 0
        return false
    end
    local ok, raw = pcall(tk.stock, true)
    if (not ok) or type(raw) ~= "table" then ok, raw = pcall(tk.stock) end
    if (not ok) or type(raw) ~= "table" then return false end
    local out, total = {}, 0
    for _, it in ipairs(raw) do
        if type(it) == "table" and type(it.name) == "string" and (tonumber(it.count) or 0) > 0 then
            local cnt = math.floor(tonumber(it.count) or 0)
            total = total + cnt
            local disp = FN.itemLabel(it.name)
            if (not disp or disp == it.name) and type(it.displayName) == "string" and it.displayName ~= "" then
                disp = it.displayName
            end
            table.insert(out, {
                id = it.name,
                name = disp or it.name,
                count = cnt,
                isDish = (state.outIndex[it.name] ~= nil),
                nbt = it.nbt,
            })
        end
    end
    -- 外卖列表优先把成品菜肴排在最前，方便点外卖！
    table.sort(out, function(a, b)
        if a.isDish ~= b.isDish then return a.isDish end
        if a.count ~= b.count then return a.count > b.count end
        return tostring(a.name) < tostring(b.name)
    end)
    state.expStock = out
    state.expTotal = total
    if state.expSelIdx > #out then state.expSelIdx = math.max(1, #out) end
    return true
end

function FN.printTakeoutReceipt(info, forceManual)
    if (not forceManual) and (not state.autoPrint) then return false end
    local pr = peripheral.find("printer")
    if not pr then
        if forceManual then FN.setToast("未检测到 CC 打印机", 2.5, "warn") end
        return false
    end
    local okP, paper = pcall(pr.getPaperLevel)
    local okI, ink = pcall(pr.getInkLevel)
    if (not okP or (paper or 0) <= 0) or (not okI or (ink or 0) <= 0) then
        if forceManual then FN.setToast("打印机缺纸或染料", 2.5, "warn") end
        return false
    end
    if not pcall(pr.newPage) then return false end
    local pw, ph = pr.getPageSize()
    pw, ph = pw or 25, ph or 21
    pcall(pr.setPageTitle, string.format("莫奈外卖 #%04d", info.seq or 1))
    local y = 1
    local function put(s)
        if y > ph then return end
        pcall(pr.setCursorPos, 1, y)
        pcall(pr.write, tostring(s or ""):sub(1, pw))
        y = y + 1
    end
    put(string.rep("=", pw))
    put("  ★ 莫奈智能厨房 · 外卖单")
    put(string.format("单号:#%04d  时间:%s", info.seq or 1, tostring(info.time or "")))
    put("目的地: " .. tostring(info.addr or "工地"))
    put(string.rep("-", pw))
    for i, it in ipairs(info.items or {}) do
        put(string.format("%d.%s x%d", i, tostring(it.name or "?"), it.qty or 0))
    end
    put(string.rep("-", pw))
    put(string.format("总计: %d 份 | 已发包", info.sent or 0))
    put(string.rep("=", pw))
    pcall(pr.endPage)
    return true
end

function FN.sendExpressOrder(item, qty, addr)
    if not item or not item.id then
        FN.setToast("请先选择要发外卖的菜品", 2.4, "warn")
        return false
    end
    local tk, tkName = FN.findStockTicker()
    state.expTickerName = tkName
    if not tk or not tk.requestFiltered then
        FN.setToast("未检测到仓储发报机 (Create_StockTicker)", 3.0, "err")
        return false
    end
    addr = tostring(addr or ""):match("^%s*(.-)%s*$")
    if addr == "" then addr = "工地" end
    qty = math.max(1, math.floor(tonumber(qty) or 1))
    local flt = { name = item.id, _requestCount = qty }
    if type(item.nbt) == "string" and item.nbt ~= "" then flt.nbt = item.nbt end
    local ok, sent = pcall(tk.requestFiltered, addr, flt)
    if not ok then
        FN.setToast("外卖发货失败: " .. tostring(sent), 3.0, "err")
        return false
    end
    local actual = tonumber(sent) or 0
    expReceiptSeq = expReceiptSeq + 1
    local recObj = {
        seq = expReceiptSeq, time = textutils.formatTime(os.time(), true),
        addr = addr, name = item.name, sent = actual, ok = (actual > 0),
        items = { { id = item.id, name = item.name, qty = actual } },
    }
    table.insert(state.expOrders, 1, recObj)
    while #state.expOrders > 30 do table.remove(state.expOrders) end
    if actual > 0 then
        local msg = string.format("✓ 外卖发出 %s x%d -> %s", item.name, actual, addr)
        FN.setToast(msg, 3.0, "ok")
        FN.recordKitchenLog("外卖", msg, "ok")
        FN.printTakeoutReceipt(recObj, false)
        FN.refreshExpressStock()
        return true
    else
        FN.setToast("发包失败：库存不足或打包机未就绪", 3.0, "warn")
        return false
    end
end

function FN.sendExpressCart(addr)
    local cart = state.expCart or {}
    if #cart == 0 then FN.setToast("外卖餐车是空的", 2.0, "warn"); return false end
    local tk, tkName = FN.findStockTicker()
    state.expTickerName = tkName
    if not tk or not tk.requestFiltered then
        FN.setToast("未检测到仓储发报机 (Create_StockTicker)", 3.0, "err")
        return false
    end
    addr = tostring(addr or ""):match("^%s*(.-)%s*$")
    if addr == "" then addr = "工地" end
    local filters, names, rItems = {}, {}, {}
    for _, c in ipairs(cart) do
        local q = math.max(1, math.floor(tonumber(c.qty) or 1))
        local flt = { name = c.id, _requestCount = q }
        if type(c.nbt) == "string" and c.nbt ~= "" then flt.nbt = c.nbt end
        table.insert(filters, flt)
        table.insert(rItems, { id = c.id, name = c.name, qty = q })
        if #names < 2 then table.insert(names, c.name .. "x" .. q) end
    end
    local ok, sent = pcall(tk.requestFiltered, addr, (table.unpack or unpack)(filters))
    if not ok then FN.setToast("合箱发货失败: " .. tostring(sent), 3.0, "err"); return false end
    local actual = tonumber(sent) or 0
    expReceiptSeq = expReceiptSeq + 1
    local lbl = table.concat(names, ",") .. (#filters > 2 and (" +" .. (#filters - 2)) or "")
    local recObj = {
        seq = expReceiptSeq, time = textutils.formatTime(os.time(), true),
        addr = addr, name = lbl, sent = actual, ok = (actual > 0), items = rItems,
    }
    table.insert(state.expOrders, 1, recObj)
    while #state.expOrders > 30 do table.remove(state.expOrders) end
    if actual > 0 then
        state.expCart = {}
        local msg = string.format("✓ 外卖合箱发出 %d 份 -> %s", actual, addr)
        FN.setToast(msg, 3.0, "ok")
        FN.recordKitchenLog("外卖", msg, "ok")
        FN.printTakeoutReceipt(recObj, false)
        FN.refreshExpressStock()
        return true
    else
        FN.setToast("合箱发包失败：库存不足或打包机未就绪", 3.0, "warn")
        return false
    end
end
