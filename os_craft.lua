local STOCK_SNAP_TTL = 0.8
local stockSnap = { items = nil, itemAt = 0, fluids = nil, fluidAt = 0 }
function FN.invalidateStockSnap(itemsOnly)
stockSnap.items = nil
stockSnap.itemAt = 0
if not itemsOnly then
stockSnap.fluids = nil
stockSnap.fluidAt = 0
end
end
function FN.seedItemSnap(map)
if type(map) == "table" then
local copy = {}
for k, v in pairs(map) do
if v and v > 0 then copy[k] = v end
end
stockSnap.items = copy
stockSnap.itemAt = os.clock()
end
end
function FN.seedFluidSnap(fMap)
if type(fMap) == "table" then
local copy = {}
for k, v in pairs(fMap) do
local amt = (type(v) == "table") and (v.amount or 0) or (tonumber(v) or 0)
if amt > 0 then copy[k] = amt end
end
stockSnap.fluids = copy
stockSnap.fluidAt = os.clock()
end
end
function FN.adjustItemSnap(itemName, delta)
if not stockSnap.items or not itemName or not delta or delta == 0 then return end
local cur = (stockSnap.items[itemName] or 0) + delta
if cur <= 0 then
stockSnap.items[itemName] = nil
else
stockSnap.items[itemName] = cur
end
end
function FN.adjustFluidSnap(fluidName, delta)
if not stockSnap.fluids or not fluidName or not delta or delta == 0 then return end
local cur = (stockSnap.fluids[fluidName] or 0) + delta
if cur <= 0 then
stockSnap.fluids[fluidName] = nil
else
stockSnap.fluids[fluidName] = cur
end
end
function FN.refreshItemSnap()
local map = {}
local lists = {}
local tasks = {}
for idx, st in ipairs(STORAGES) do
table.insert(tasks, function()
local ok, list = pcall(st.wrap.list)
if ok and list then lists[idx] = list end
end)
end
FN.parallelRun(tasks)
for idx = 1, #STORAGES do
local list = lists[idx]
if list then
for _, item in pairs(list) do
if item and item.name and (item.count or 0) > 0 then
map[item.name] = (map[item.name] or 0) + item.count
end
end
end
end
stockSnap.items = map
stockSnap.itemAt = os.clock()
return map
end
function FN.refreshFluidSnap()
local fMap = {}
local tLists = {}
local tasks = {}
for idx, tk in ipairs(TANKS) do
table.insert(tasks, function()
local ok, tanks = pcall(tk.wrap.tanks)
if ok and tanks then tLists[idx] = tanks end
end)
end
FN.parallelRun(tasks)
for idx = 1, #TANKS do
local tanks = tLists[idx]
if tanks then
for _, t in pairs(tanks) do
if t and t.name and t.name ~= "" and (t.amount or 0) > 0 then
fMap[t.name] = (fMap[t.name] or 0) + t.amount
end
end
end
end
stockSnap.fluids = fMap
stockSnap.fluidAt = os.clock()
return fMap
end
countItem = function(itemName, forceFresh)
local now = os.clock()
if forceFresh or not stockSnap.items or (now - stockSnap.itemAt) > STOCK_SNAP_TTL then
FN.refreshItemSnap()
end
return (stockSnap.items and stockSnap.items[itemName]) or 0
end
function FN.countFluid(fluidName, forceFresh)
local now = os.clock()
if forceFresh or not stockSnap.fluids or (now - stockSnap.fluidAt) > STOCK_SNAP_TTL then
FN.refreshFluidSnap()
end
return (stockSnap.fluids and stockSnap.fluids[fluidName]) or 0
end
function FN.countRecipeOutput(rec, forceFresh)
if not rec or not rec.output then return 0 end
if FN.isFluidRecipe and FN.isFluidRecipe(rec) then
return FN.countFluid(rec.output, forceFresh)
end
return countItem(rec.output, forceFresh)
end
function FN.pushItemsFromStorage(targetName, itemName, count)
if uiState.mode == "run" and FN.pollRunEvents() then return false, 0, "stopped" end
local remain = count
local lastErr = nil
for _, st in ipairs(STORAGES) do
if remain <= 0 then break end
local ok, list = pcall(st.wrap.list)
if ok and list then
for slot, item in pairs(list) do
if remain <= 0 then break end
if item.name == itemName then
local okP, moved = pcall(st.wrap.pushItems, targetName, slot, remain)
if okP and type(moved) == "number" then
remain = remain - moved
elseif not okP then
lastErr = tostring(moved)
end
end
end
end
end
local movedQty = count - remain
if movedQty > 0 then FN.adjustItemSnap(itemName, -movedQty) end
return remain == 0, movedQty, lastErr
end
function FN.snapshotStorageAvail()
local snap = {}
local snapTasks = {}
for sIdx, stor in ipairs(STORAGES) do
table.insert(snapTasks, function()
local okL, list = pcall(stor.wrap.list)
if okL and list then snap[sIdx] = list end
end)
end
FN.parallelRun(snapTasks)
local avail = {}
for sIdx = 1, #STORAGES do
if snap[sIdx] then
avail[sIdx] = {}
for slot, item in pairs(snap[sIdx]) do
if item and item.name and (item.count or 0) > 0 then
avail[sIdx][slot] = { name = item.name, count = item.count }
end
end
end
end
return avail
end
function FN.pushFromAvail(avail, targetName, itemName, count)
if uiState.mode == "run" and FN.pollRunEvents() then return false end
local remain = count
if avail then
for sIdx = 1, #STORAGES do
if remain <= 0 then break end
local sMap = avail[sIdx]
if sMap then
for slot, entry in pairs(sMap) do
if remain <= 0 then break end
if entry.name == itemName and entry.count > 0 then
local want = math.min(remain, entry.count)
local okP, moved = pcall(STORAGES[sIdx].wrap.pushItems, targetName, slot, want)
moved = (okP and moved) or 0
entry.count = math.max(0, entry.count - want)
if moved > 0 then
remain = remain - moved
FN.adjustItemSnap(itemName, -moved)
end
end
end
end
end
end
if remain > 0 then
return FN.pushItemsFromStorage(targetName, itemName, remain)
end
return true
end
function FN.pushBatchFromStorage(requests)
if not requests or #requests == 0 then return true end
if uiState.mode == "run" and FN.pollRunEvents() then return false end
if #requests == 1 and #STORAGES <= 1 then
return FN.pushItemsFromStorage(requests[1].target, requests[1].item, requests[1].count)
end
local avail = FN.snapshotStorageAvail()
local movedByReq = {}
local pushTasks = {}
for rIdx, req in ipairs(requests) do
movedByReq[rIdx] = 0
local remain = req.count or 0
for sIdx = 1, #STORAGES do
if remain <= 0 then break end
local sMap = avail[sIdx]
if sMap then
for slot, entry in pairs(sMap) do
if remain <= 0 then break end
if entry.name == req.item and entry.count > 0 then
local take = math.min(remain, entry.count)
entry.count = entry.count - take
remain = remain - take
local pStor, pSlot, pTarget, pTake, pItem, idx = STORAGES[sIdx], slot, req.target, take, req.item, rIdx
table.insert(pushTasks, function()
local okP, moved = pcall(pStor.wrap.pushItems, pTarget, pSlot, pTake)
moved = (okP and moved) or 0
if moved > 0 then
movedByReq[idx] = movedByReq[idx] + moved
FN.adjustItemSnap(pItem, -moved)
end
end)
end
end
end
end
end
FN.parallelRun(pushTasks)
for rIdx, req in ipairs(requests) do
local short = (req.count or 0) - (movedByReq[rIdx] or 0)
if short > 0 then
if not FN.pushItemsFromStorage(req.target, req.item, short) then
return false
end
end
end
return true
end
function FN.buildStorageAffinityMap()
local hasMap = {}
if #STORAGES == 0 then return hasMap end
local lists = {}
local tasks = {}
for idx, st in ipairs(STORAGES) do
table.insert(tasks, function()
local sOk, sList = pcall(st.wrap.list)
if sOk and sList then lists[idx] = sList end
end)
end
FN.parallelRun(tasks)
for idx, st in ipairs(STORAGES) do
local sList = lists[idx]
if sList then
local seen = {}
for _, sItem in pairs(sList) do
if sItem and sItem.name and not seen[sItem.name] then
seen[sItem.name] = true
if not hasMap[sItem.name] then hasMap[sItem.name] = {} end
table.insert(hasMap[sItem.name], st)
end
end
end
end
return hasMap
end
function FN.pullAllToStorage(fromName, fromWrap, destItemName, preList, storageHasMap)
if not fromWrap or not fromWrap.list or not fromWrap.pushItems then return 0 end
local list = preList
if list == nil then
local ok, l = pcall(fromWrap.list)
if not ok or not l then return 0 end
list = l
end
if next(list) == nil then return 0 end
local useChest = (not uiState.autoActive) and (destItemName ~= nil) and (uiState.outputDest == "chest") and FN.hasOutputChest()
local slots = {}
local needStorageScan = false
for slot, item in pairs(list) do
if item and item.name and (item.count or 0) > 0 then
local toChest = useChest and (item.name == destItemName)
if not toChest then needStorageScan = true end
table.insert(slots, { slot = slot, item = item, toChest = toChest, moved = 0 })
end
end
if #slots == 0 then return 0 end
local hasMap = storageHasMap
if needStorageScan and not hasMap then
hasMap = FN.buildStorageAffinityMap()
end
local firstTasks = {}
for _, entry in ipairs(slots) do
local e = entry
if e.toChest then
table.insert(firstTasks, function()
e.moved = e.moved + (fromWrap.pushItems(outputChest.name, e.slot) or 0)
end)
else
local prefList = hasMap and hasMap[e.item.name]
local firstTarget = (prefList and prefList[1]) or STORAGES[1]
if firstTarget then
e.firstTriedName = firstTarget.name
table.insert(firstTasks, function()
local okP, n = pcall(fromWrap.pushItems, firstTarget.name, e.slot)
if okP and n then e.moved = e.moved + n end
end)
end
end
end
FN.parallelRun(firstTasks)
local grandTotal = 0
for _, e in ipairs(slots) do
local slot, item = e.slot, e.item
local movedTotal = e.moved
if e.toChest then
while movedTotal < item.count and not uiState.stopRequested do
FN.setStatus("Output Chest Full!", true)
FN.speak("出货箱已满，请及时取走成品")
FN.smartSleep(1)
local okP, n = pcall(fromWrap.pushItems, outputChest.name, slot)
if okP and n then movedTotal = movedTotal + n end
end
else
if movedTotal < item.count and hasMap and hasMap[item.name] then
for _, st in ipairs(hasMap[item.name]) do
if st.name ~= e.firstTriedName then
local okP, n = pcall(fromWrap.pushItems, st.name, slot)
if okP and n then movedTotal = movedTotal + n end
if movedTotal >= item.count then break end
end
end
end
if movedTotal < item.count then
for _, st in ipairs(STORAGES) do
local okP, n = pcall(fromWrap.pushItems, st.name, slot)
if okP and n then movedTotal = movedTotal + n end
if movedTotal >= item.count then break end
end
end
local fullRetries = 0
while movedTotal < item.count and not uiState.stopRequested do
fullRetries = fullRetries + 1
if #STORAGES == 0 or (uiState.mode ~= "run" and fullRetries > 3) or fullRetries > 12 then
FN.setToast(tr("Storage full or unreachable!", "仓库已满或无法推入，已中止等待"), 3.0, "err")
break
end
FN.setStatus("Storage Full!", true)
FN.speak("仓库已满，请及时清理空间")
FN.smartSleep(1)
local anyOk = false
for _, st in ipairs(STORAGES) do
local okP, n = pcall(fromWrap.pushItems, st.name, slot)
if okP then anyOk = true end
if okP and n and n > 0 then movedTotal = movedTotal + n end
if movedTotal >= item.count then break end
end
if not anyOk then
FN.setToast(tr("Push failed: check wired network", "推入仓库失败，请检查有线网络"), 3.0, "err")
break
end
end
if movedTotal > 0 then FN.adjustItemSnap(item.name, movedTotal) end
end
grandTotal = grandTotal + movedTotal
end
return grandTotal
end
function FN.pushFluidToTarget(targetName, targetWrap, fluidName, amountMb, checkExisting)
local need = amountMb
if checkExisting and targetWrap and targetWrap.tanks then
local ok, tList = pcall(targetWrap.tanks)
if ok and tList then
for _, t in pairs(tList) do
if t.name == fluidName then
need = math.max(0, need - (t.amount or 0))
elseif (t.amount or 0) > 0 then
return false, "Wrong fluid in machine!"
end
end
end
end
if need <= 0 then return true end
if FN.countFluid(fluidName) < need then
return false, "Need Fluid: " .. shortName(fluidName)
end
local remain = need
for _, tk in ipairs(TANKS) do
if remain <= 0 then break end
local ok, tList = pcall(tk.wrap.tanks)
if ok and tList then
for _, t in pairs(tList) do
if t.name == fluidName and (t.amount or 0) > 0 then
local moved = 0
if type(tk.wrap.pushFluid) == "function" then
local okP, m = pcall(tk.wrap.pushFluid, targetName, remain, fluidName)
if okP and type(m) == "number" and m > 0 then moved = m end
end
if moved == 0 and targetWrap and type(targetWrap.pullFluid) == "function" then
local okP, m = pcall(targetWrap.pullFluid, tk.name, remain, fluidName)
if okP and type(m) == "number" and m > 0 then moved = m end
end
remain = remain - moved
if remain <= 0 then break end
end
end
end
end
local movedMb = need - remain
if movedMb > 0 then FN.adjustFluidSnap(fluidName, -movedMb) end
return remain == 0, remain > 0 and "Fluid push failed!" or nil, movedMb
end
function FN.pullFluidsToTanks(srcName, srcWrap)
if not srcWrap or type(srcWrap.tanks) ~= "function" or #TANKS == 0 then return 0 end
local okT, tList = pcall(srcWrap.tanks)
if not okT or type(tList) ~= "table" then return 0 end
local totalDrained = 0
for _, fl in pairs(tList) do
local fName = fl and fl.name
local remain = tonumber(fl and fl.amount) or 0
if type(fName) == "string" and fName ~= "" and remain > 0 then
local sameTanks, otherTanks = {}, {}
for _, tk in ipairs(TANKS) do
if tk.name ~= srcName and tk.wrap then
local hasSame = false
if type(tk.wrap.tanks) == "function" then
local okK, kList = pcall(tk.wrap.tanks)
if okK and type(kList) == "table" then
for _, kf in pairs(kList) do
if kf and kf.name == fName and (tonumber(kf.amount) or 0) > 0 then
hasSame = true
break
end
end
end
end
if hasSame then table.insert(sameTanks, tk) else table.insert(otherTanks, tk) end
end
end
local movedThisFluid = 0
local function tryPushList(list)
for _, tk in ipairs(list) do
if remain <= 0 then break end
local moved = 0
if type(srcWrap.pushFluid) == "function" then
local okP, m = pcall(srcWrap.pushFluid, tk.name, remain, fName)
if okP and type(m) == "number" and m > 0 then moved = m end
end
if moved == 0 and type(tk.wrap.pullFluid) == "function" then
local okP, m = pcall(tk.wrap.pullFluid, srcName, remain, fName)
if okP and type(m) == "number" and m > 0 then moved = m end
end
if moved > 0 then
remain = remain - moved
movedThisFluid = movedThisFluid + moved
totalDrained = totalDrained + moved
end
end
end
tryPushList(sameTanks)
if remain > 0 then tryPushList(otherTanks) end
if movedThisFluid > 0 then
FN.adjustFluidSnap(fName, movedThisFluid)
end
end
end
return totalDrained
end
local lastFuelTime = {
mix = { heated = -999, superheated = -999 },
compact = { heated = -999, superheated = -999 }
}
function FN.ensureBurnerHeat(stationKey, heatLevel)
if not heatLevel then return true end
local st = STATIONS[stationKey]
if not st or not st.feeder then return true end
local now = os.clock()
local timers = lastFuelTime[stationKey]
if CONFIG.USE_BURNER_FLUID then
if heatLevel == "heated" then
if (now - timers.heated) < 60 then return true end
FN.setStatus("Fueling Burner (Fluid)...")
local ok, err = FN.pushFluidToTarget(st.feederName, st.feeder, CONFIG.BURNER_FLUID, CONFIG.BURNER_FLUID_MB, false)
if ok then
timers.heated = os.clock()
return true
end
FN.setStatus(err or "Low Burner Fluid!")
FN.speak("烈焰人岩浆燃料不足")
return false
elseif heatLevel == "superheated" then
FN.setStatus("Need Superheat (Cake)!")
FN.speak("需要超级加热燃料")
return false
end
return true
end
if heatLevel == "heated" then
if (now - timers.heated) < 60 or (now - timers.superheated) < 120 then return true end
FN.setStatus("Fueling Burner (Coal)...")
if FN.pushItemsFromStorage(st.feederName, CONFIG.FUEL_HEATED, 1) then
local waited = 0
while next(st.feeder.list()) ~= nil and waited < 3 and not uiState.stopRequested do
FN.smartSleep(CONFIG.POLL_INTERVAL)
waited = waited + CONFIG.POLL_INTERVAL
end
if uiState.stopRequested then return false end
timers.heated = os.clock()
return true
end
FN.setStatus("Low Fuel: Coal!")
FN.speak("烈焰人煤炭燃料不足")
return false
elseif heatLevel == "superheated" then
if (now - timers.superheated) < 120 then return true end
FN.setStatus("Superheating Burner...")
if FN.pushItemsFromStorage(st.feederName, CONFIG.FUEL_SUPERHEATED, 1) then
local waited = 0
while next(st.feeder.list()) ~= nil and waited < 3 and not uiState.stopRequested do
FN.smartSleep(CONFIG.POLL_INTERVAL)
waited = waited + CONFIG.POLL_INTERVAL
end
if uiState.stopRequested then return false end
timers.superheated = os.clock()
return true
end
FN.setStatus("Low Fuel: Blaze Cake!")
FN.speak("烈焰人蛋糕不足")
return false
end
return true
end
function FN.collectStationInventories(st, outList, seen)
if not st then return end
local function addInv(name, wrap)
if not wrap or not wrap.list or not wrap.pushItems then return end
local key = name or tostring(wrap)
if seen then
if seen[key] then return end
seen[key] = true
end
table.insert(outList, { name = name, wrap = wrap })
end
addInv(st.depotName, st.depot)
addInv(st.toolName, st.tool)
addInv(st.basinName, st.basin)
addInv(st.inName, st.inWrap)
addInv(st.outName, st.outWrap)
if st.grid then
for r = 1, 5 do
if st.grid[r] then
for c = 1, 5 do
local cell = st.grid[r][c]
if cell and cell.wrap then
addInv(cell.name, cell.wrap)
end
end
end
end
end
end
function FN.cleanInventoryList(invs)
if not invs or #invs == 0 then return 0 end
local nonEmpty = {}
local scanTasks = {}
for _, inv in ipairs(invs) do
local target = inv
table.insert(scanTasks, function()
local ok, list = pcall(target.wrap.list)
if ok and list and next(list) ~= nil then
table.insert(nonEmpty, { name = target.name, wrap = target.wrap, list = list })
end
end)
end
FN.parallelRun(scanTasks)
if #nonEmpty == 0 then return 0 end
local hasMap = FN.buildStorageAffinityMap()
local rescued = 0
local pullTasks = {}
for _, itemInv in ipairs(nonEmpty) do
local target = itemInv
table.insert(pullTasks, function()
rescued = rescued + (FN.pullAllToStorage(target.name, target.wrap, nil, target.list, hasMap) or 0)
end)
end
FN.parallelRun(pullTasks)
return rescued
end
function FN.cleanSingleStation(st)
if not st then return 0 end
local invs = {}
FN.collectStationInventories(st, invs, {})
return FN.cleanInventoryList(invs)
end
function FN.cleanAllStations()
FN.setStatus("Cleaning stations...")
local invs = {}
local seen = {}
for _, st in pairs(STATIONS) do
FN.collectStationInventories(st, invs, seen)
end
return FN.cleanInventoryList(invs)
end
function FN.evacuateOnCancel()
uiState.subTask = tr("Evacuating...", "吸出工位残留")
uiState.progress = tr("Pass 1/2", "第1次清理")
FN.setStatus("Evacuating stations...")
local rescued = FN.cleanAllStations()
uiState.progress = tr("Waiting drop...", "等待残留落位")
FN.drawUI(true)
FN.smartSleep(0.8, true)
uiState.progress = tr("Pass 2/2", "第2次清理")
rescued = rescued + FN.cleanAllStations()
FN.refreshVaultIndex()
if rescued > 0 then
FN.setToast(string.format("%s x%d", tr("Cancelled, evacuated", "已取消生产，吸出残留"), rescued), 3.5, "warn")
FN.speak(string.format("生产已取消，已吸出%d个残留物品", rescued), true)
else
FN.setToast(tr("Cancelled, all stations clean", "已取消生产，工位已清空"), 3, "warn")
FN.speak("生产已取消，工位已清空", true)
end
return rescued
end
function FN.getRecipeRequirements(rec)
local reqItems = {}
local reqFluids = {}
local function addI(id, cnt) reqItems[id] = (reqItems[id] or 0) + cnt end
local function addF(id, mb) reqFluids[id] = (reqFluids[id] or 0) + mb end
if rec.kind == "sequence" then
addI(rec.base, 1)
for _ = 1, rec.loops do
for _, step in ipairs(rec.steps) do
if step.type == "deploy" then addI(step.item, 1)
elseif step.type == "spout" then addF(step.fluid, step.amount) end
end
end
else
if rec.inputs then
for _, inp in ipairs(rec.inputs) do addI(inp[1], inp[2]) end
end
if rec.fluids then
for _, fl in ipairs(rec.fluids) do addF(fl[1], fl[2]) end
end
end
return reqItems, reqFluids
end
diagnoseRecipeCached = function(rec, wantItems, compactMode)
if not rec then
return { ok = false, wantItems = 0, maxItems = 0, missText = "", subText = "" }
end
local outPer = math.max(1, rec.outCount or 1)
wantItems = math.max(outPer, wantItems or outPer)
local wantTimes = math.ceil(wantItems / outPer)
local maxDepth = compactMode and 2 or 4
local stepLimit = compactMode and 20 or 64
local function makeFluidMap()
local fm = {}
for _, f in ipairs(uiState.fluidList or {}) do
fm[f.id] = (fm[f.id] or 0) + (f.amount or 0)
end
return fm
end
local function simCan(r, times, vItems, vFluids, stack, missI, missF, subs, depth, budget)
depth = depth or 0
if depth > maxDepth then return false end
budget = budget or { n = 0 }
budget.n = budget.n + 1
if budget.n > stepLimit then return false end
if getMissingStation(r) then return false end
local sKey = r.output or r.name
if not sKey or stack[sKey] then return false end
stack[sKey] = true
local reqI, reqF = FN.getRecipeRequirements(r)
local okAll = true
for flId, mb in pairs(reqF) do
local need = mb * times
local have = vFluids[flId] or 0
if have < need then
local deficit = need - have
vFluids[flId] = 0
local subRec = FN.getSubRecipe and FN.getSubRecipe(flId) or nil
local subKey = subRec and (subRec.output or subRec.name) or nil
if subRec and subKey and (not stack[subKey]) and depth < maxDepth and budget.n < stepLimit then
local subOut = math.max(1, subRec.outCount or 1)
local subTimes = math.ceil(deficit / subOut)
if subs then subs[subRec.name] = (subs[subRec.name] or 0) + (subTimes * subOut) end
if not simCan(subRec, subTimes, vItems, vFluids, stack, missI, missF, subs, depth + 1, budget) then
okAll = false
end
vFluids[flId] = (subTimes * subOut) - deficit
else
okAll = false
if missF then missF[flId] = (missF[flId] or 0) + deficit end
end
else
vFluids[flId] = have - need
end
end
for itemId, cnt in pairs(reqI) do
local need = cnt * times
local have = vItems[itemId]
if have == nil then have = uiState.itemCounts[itemId] or 0 end
if have < need then
local deficit = need - have
vItems[itemId] = 0
local subRec = FN.getSubRecipe and FN.getSubRecipe(itemId) or nil
local subKey = subRec and (subRec.output or subRec.name) or nil
if subRec and subKey and (not stack[subKey]) and depth < maxDepth and budget.n < stepLimit then
local subOut = math.max(1, subRec.outCount or 1)
local subTimes = math.ceil(deficit / subOut)
if subs then subs[subRec.name] = (subs[subRec.name] or 0) + (subTimes * subOut) end
if not simCan(subRec, subTimes, vItems, vFluids, stack, missI, missF, subs, depth + 1, budget) then
okAll = false
end
vItems[itemId] = (subTimes * subOut) - deficit
else
okAll = false
if missI then missI[itemId] = (missI[itemId] or 0) + deficit end
end
else
vItems[itemId] = have - need
end
end
stack[sKey] = nil
return okAll
end
local maxTimes = 0
local missI, missF, subs = {}, {}, {}
local okTarget = false
if compactMode then
okTarget = simCan(rec, wantTimes, {}, makeFluidMap(), {}, missI, missF, nil, 0, { n = 0 })
if okTarget then
maxTimes = wantTimes
elseif wantTimes > 1 and simCan(rec, 1, {}, makeFluidMap(), {}, nil, nil, nil, 0, { n = 0 }) then
maxTimes = 1
end
else
local lo, hi = 1, math.min(256, math.max(64, wantTimes))
if simCan(rec, 1, {}, makeFluidMap(), {}, nil, nil, nil, 0, { n = 0 }) then
maxTimes = 1
lo = 2
while lo <= hi do
local mid = math.floor((lo + hi) / 2)
if simCan(rec, mid, {}, makeFluidMap(), {}, nil, nil, nil, 0, { n = 0 }) then
maxTimes = mid
lo = mid + 1
else
hi = mid - 1
end
end
end
okTarget = simCan(rec, wantTimes, {}, makeFluidMap(), {}, missI, missF, subs, 0, { n = 0 })
end
local mEntries = {}
for id, cnt in pairs(missI) do
table.insert(mEntries, { text = FN.itemDisplayName(id) .. "x" .. tostring(cnt), id = id, qty = cnt, isFluid = false })
end
for id, mb in pairs(missF) do
table.insert(mEntries, { text = FN.fluidDisplayName(id) .. tostring(mb) .. "mB", id = id, qty = mb, isFluid = true })
end
table.sort(mEntries, function(a, b) return a.text < b.text end)
local mParts = {}
for _, e in ipairs(mEntries) do table.insert(mParts, e.text) end
local firstMiss = mEntries[1]
local sParts = {}
if not compactMode then
for nm, cnt in pairs(subs) do
table.insert(sParts, recLabel(nm) .. "x" .. tostring(cnt))
end
table.sort(sParts)
end
return {
ok = okTarget,
wantItems = wantTimes * outPer,
maxItems = maxTimes * outPer,
missText = table.concat(mParts, " "),
missFirstId = firstMiss and firstMiss.id or nil,
missFirstQty = firstMiss and firstMiss.qty or nil,
missIsFluid = firstMiss and firstMiss.isFluid or false,
subText = table.concat(sParts, " ")
}
end
function FN.jumpToItemTarget(itemId, wantQty, isFluid)
if not itemId or itemId == "" then return false end
local targetIdx, targetRec = FN.findRecipeIdxByOutput(itemId)
if targetIdx and targetRec then
local m = FN.getRecipeMod(targetRec)
if uiState.seenMods and m and not uiState.seenMods[m] then
uiState.seenMods[m] = true
if FN.invalidateRecipeViewCache then FN.invalidateRecipeViewCache() end
end
uiState.mode = "menu"
uiState.category = "all"
uiState.recipeModFilter = "all"
uiState.recipeModPicker = false
uiState.recipeSubCat = nil
uiState.menuUsesItem = nil
uiState.menuUsesIsFluid = false
uiState.menuSearch = ""
uiState.menuSearching = false
uiState.menuTouchKb = false
uiState.onlyCraftable = false
uiState.selectedIdx = targetIdx
uiState._pinSelected = true
uiState._scrollToSel = true
if wantQty and wantQty > 0 then
uiState.targetStock = wantQty
end
local filtered = FN.getFilteredRecipes()
local pos = 1
for i, e in ipairs(filtered) do
if e.idx == targetIdx or (e.rec and targetRec.output and e.rec.output == targetRec.output) then
pos = i
uiState.selectedIdx = e.idx
break
end
end
local perPage = uiState._menuPerPage or uiState._menuListRows
if not perPage or perPage < 2 then
local curW, curH = term.getSize()
if monitor then curW, curH = monitor.getSize() end
local rows = math.max(3, curH - 8)
local lW = math.floor((curW - 3) * 0.54)
local cols = (curW >= 48 and curH >= 15 and lW >= 42 and uiState.menuTwoCol ~= false) and 2 or 1
perPage = rows * cols
end
uiState.page = math.floor((pos - 1) / perPage) + 1
local qTxt = (wantQty and wantQty > 0) and (" x" .. tostring(wantQty)) or ""
FN.setToast(tr("Jump -> ", "跳转配方: ") .. recLabel(targetRec) .. qTxt, 2.5)
return true
end
if isFluid then
uiState.mode = "vault"
uiState.vaultSubTab = "fluids"
uiState.vaultSearching = false
FN.refreshFluidTelemetry()
FN.setToast(tr("Missing fluid: ", "缺流体: ") .. FN.fluidDisplayName(itemId), 2.5)
return true
end
uiState.mode = "vault"
uiState.vaultSubTab = "storage"
uiState.vaultModFilter = "all"
uiState.vaultModPicker = false
uiState.vaultSubCat = nil
uiState.vaultTopHogs = false
uiState.vaultSearching = false
uiState.vaultSearch = FN.itemDisplayName(itemId)
uiState.vaultSelId = itemId
uiState.vaultPage = 1
FN.refreshVaultIndex()
FN.setToast(tr("No recipe -> Vault: ", "无配方，已查仓: ") .. FN.itemDisplayName(itemId), 2.5)
return true
end
function FN.canCraftVirtual(rec, times, vItems, vFluids, stack, depth, budget)
if not rec then return false, "Invalid recipe" end
depth = (depth or 0) + 1
if depth > 5 then return false, shortName(rec.output or rec.name) end
budget = budget or { n = 0 }
budget.n = budget.n + 1
if budget.n > 80 then return false, shortName(rec.output or rec.name) end
if getMissingStation(rec) then return false, "No " .. getMissingStation(rec) end
local sKey = rec.output or rec.name
if not sKey or stack[sKey] then return false, "Cycle: " .. shortName(sKey or "?") end
stack[sKey] = true
local reqItems, reqFluids = FN.getRecipeRequirements(rec)
for flId, mb in pairs(reqFluids) do
local needMb = mb * times
if vFluids[flId] == nil then vFluids[flId] = FN.countFluid(flId) end
if vFluids[flId] < needMb then
local deficitMb = needMb - vFluids[flId]
local subRec = FN.getSubRecipe and FN.getSubRecipe(flId) or nil
if not subRec then
stack[sKey] = nil
return false, "Fluid: " .. shortName(flId)
end
local subOut = math.max(1, subRec.outCount or 1)
local subTimes = math.ceil(deficitMb / subOut)
local ok, miss = FN.canCraftVirtual(subRec, subTimes, vItems, vFluids, stack, depth, budget)
if not ok then
stack[sKey] = nil
return false, miss
end
vFluids[flId] = vFluids[flId] + subTimes * subOut
end
vFluids[flId] = vFluids[flId] - needMb
end
for itemId, cnt in pairs(reqItems) do
local need = cnt * times
if vItems[itemId] == nil then vItems[itemId] = countItem(itemId) end
if vItems[itemId] < need then
local deficit = need - vItems[itemId]
local subRec = FN.getSubRecipe and FN.getSubRecipe(itemId) or nil
if not subRec then
stack[sKey] = nil
return false, shortName(itemId)
end
local subOut = math.max(1, subRec.outCount or 1)
local subTimes = math.ceil(deficit / subOut)
local ok, miss = FN.canCraftVirtual(subRec, subTimes, vItems, vFluids, stack, depth, budget)
if not ok then
stack[sKey] = nil
return false, miss
end
vItems[itemId] = vItems[itemId] + subTimes * subOut
end
vItems[itemId] = vItems[itemId] - need
end
stack[sKey] = nil
return true, nil
end
function FN.getStationBatchLimit(rec)
if rec.kind == "sequence" or rec.kind == "craft" then return 1 end
local maxB = math.max(1, CONFIG.BATCH_SIZE or 16)
if FN.isFluidRecipe and FN.isFluidRecipe(rec) then
maxB = math.min(maxB, math.max(1, math.floor(1000 / math.max(1, rec.outCount or 1))))
else
maxB = math.min(maxB, math.max(1, math.floor(64 / math.max(1, rec.outCount or 1))))
end
if rec.inputs then
for _, inp in ipairs(rec.inputs) do
if inp[2] and inp[2] > 0 then
maxB = math.min(maxB, math.max(1, math.floor(64 / inp[2])))
end
end
end
if (rec.kind == "mix" or rec.kind == "compact") and rec.fluids then
for _, fl in ipairs(rec.fluids) do
if fl[2] and fl[2] > 0 then
maxB = math.min(maxB, math.max(1, math.floor(1000 / fl[2])))
end
end
end
return maxB
end
function FN.getPlanningBatchLimit(rec)
local maxB = math.max(1, CONFIG.BATCH_SIZE or 16)
if rec.kind == "sequence" or rec.kind == "craft" then return maxB end
return FN.getStationBatchLimit(rec)
end
function FN.findMaxCraftableBatch(rec, desiredBatch)
local maxTry = math.max(1, math.min(desiredBatch, FN.getPlanningBatchLimit(rec)))
local ok, miss = FN.canCraftVirtual(rec, maxTry, {}, {}, {})
if ok then return maxTry, nil end
if maxTry == 1 then return 0, miss end
local lo, hi, best = 1, maxTry - 1, 0
while lo <= hi do
local mid = math.floor((lo + hi) / 2)
if FN.canCraftVirtual(rec, mid, {}, {}, {}) then
best = mid
lo = mid + 1
else
hi = mid - 1
end
end
if best > 0 then return best, nil end
local _, miss1 = FN.canCraftVirtual(rec, 1, {}, {}, {})
return 0, miss1
end
function FN.getDepotSignature(depotWrap)
local ok, list = pcall(depotWrap.list)
if not ok or not list then return "" end
local parts = {}
for slot, item in pairs(list) do
table.insert(parts, slot .. ":" .. item.name .. ":" .. item.count .. ":" .. tostring(item.nbt or ""))
end
table.sort(parts)
return table.concat(parts, "|")
end
function FN.waitDepotChange(depotWrap, oldSig, timeout)
local waited = 0
while waited < (timeout or 15) and not FN.pollRunEvents() do
local curSig = FN.getDepotSignature(depotWrap)
if curSig ~= oldSig and curSig ~= "" then return true end
FN.smartSleep(CONFIG.POLL_INTERVAL)
waited = waited + CONFIG.POLL_INTERVAL
end
return false
end
function FN.waitDepotInputDone(depotWrap, inItem, timeout, onTick)
local waited = 0
while waited < (timeout or 25) and not FN.pollRunEvents() do
if onTick then onTick() end
local ok, list = pcall(depotWrap.list)
if ok and list then
local hasInput = false
local hasAny = false
for _, item in pairs(list) do
hasAny = true
if item.name == inItem then hasInput = true end
end
if hasAny and not hasInput then return true end
end
FN.smartSleep(CONFIG.POLL_INTERVAL)
waited = waited + CONFIG.POLL_INTERVAL
end
return false
end
function FN.pulseCrafterRedstone()
local side = CONFIG.CRAFTER_REDSTONE_SIDE
if not side or side == "" then return end
local relay = FN.wrapOpt(CONFIG.CRAFTER_REDSTONE_RELAY)
local rs = (relay and relay.setOutput) and relay or ((redstone and redstone.setOutput) and redstone or nil)
if not rs then return end
pcall(rs.setOutput, side, false)
FN.smartSleep(0.1)
pcall(rs.setOutput, side, true)
FN.smartSleep(0.3)
pcall(rs.setOutput, side, false)
end
function FN.executeSingleRecipe(rec, batch, isTopLevel)
batch = math.max(1, batch or 1)
uiState.currentBatch = batch
local bTag = batch > 1 and (" x" .. batch) or ""
uiState.subTask = recLabel(rec) .. bTag
local destItem = isTopLevel and rec.output or nil
FN.drawUI()
if rec.kind == "press" or rec.kind == "spout" or rec.kind == "wash"
or rec.kind == "smelt" or rec.kind == "smoke" or rec.kind == "haunt" then
local st = STATIONS[rec.kind]
local spoutFluid, spoutNeed = nil, 0
local spoutMaxTotal, spoutAccounted = 0, 0
local function getSpoutCurFluid(fName)
local cur = 0
if st.spout and st.spout.tanks then
local okT, tks = pcall(st.spout.tanks)
if okT and tks then
for _, t in pairs(tks) do
if t.name == fName then cur = cur + (t.amount or 0) end
end
end
end
return cur
end
if rec.kind == "spout" and rec.fluids and rec.fluids[1] then
spoutFluid = rec.fluids[1][1]
spoutNeed = rec.fluids[1][2]
spoutMaxTotal = spoutNeed * batch
local preExisting = getSpoutCurFluid(spoutFluid)
spoutAccounted = preExisting
uiState.progress = "Fluid " .. shortName(spoutFluid) .. bTag
FN.setStatus("Pushing Fluid...")
local initWant = math.min(1000, spoutMaxTotal)
if initWant > preExisting then
local ok, err = FN.pushFluidToTarget(st.spoutName, st.spout, spoutFluid, initWant, true)
if not ok then FN.setStatus(err or "Fluid Error") return false end
spoutAccounted = initWant
end
end
local inItem = rec.inputs[1][1]
uiState.progress = rec.kind .. " " .. shortName(inItem) .. bTag
FN.setStatus(rec.kind == "spout" and "Spouting..." or "Processing...")
if st.depot and st.depot.list then
local okD, dList = pcall(st.depot.list)
if okD and type(dList) == "table" and next(dList) ~= nil then
FN.pullAllToStorage(st.depotName, st.depot, nil)
end
end
local pushOk, pushedQty, pushErr = FN.pushItemsFromStorage(st.depotName, inItem, batch)
if not pushOk and (pushedQty or 0) <= 0 then
local curStk = countItem(inItem, true)
FN.pushLog(string.format("Push 0/%d %s -> %s (Stk:%d%s)",
batch, shortName(inItem), tostring(st.depotName), curStk,
pushErr and (" Err:" .. pushErr) or ""))
return false
end
if batch == 1 then
local oldSig = FN.getDepotSignature(st.depot)
FN.waitDepotChange(st.depot, oldSig, 20)
else
local onTick = nil
if spoutFluid then
onTick = function()
local budgetLeft = spoutMaxTotal - spoutAccounted
if budgetLeft <= 0 then return end
local curMb = getSpoutCurFluid(spoutFluid)
local targetMb = math.min(1000, spoutNeed * 2)
local addMb = math.min(budgetLeft, math.max(0, targetMb - curMb))
if addMb > 0 then
local ok = FN.pushFluidToTarget(st.spoutName, st.spout, spoutFluid, curMb + addMb, true)
if ok then spoutAccounted = spoutAccounted + addMb end
end
end
end
FN.waitDepotInputDone(st.depot, inItem, 20 + batch * 2.5, onTick)
end
if uiState.stopRequested then
FN.pullAllToStorage(st.depotName, st.depot, nil)
return false
end
FN.smartSleep(0.15)
FN.pullAllToStorage(st.depotName, st.depot, uiState.stopRequested and nil or destItem)
return not uiState.stopRequested
elseif rec.kind == "deploy" then
local st = STATIONS.deploy
uiState.progress = "Deploy " .. shortName(rec.held) .. bTag
FN.setStatus("Deploying...")
local oldSig = nil
if batch > 1 then
local okBatch = FN.pushBatchFromStorage({
{ target = st.depotName, item = rec.base, count = batch },
{ target = st.toolName, item = rec.held, count = batch }
})
if not okBatch then
FN.cleanSingleStation(st)
return false
end
else
if not FN.pushItemsFromStorage(st.depotName, rec.base, batch) then return false end
oldSig = FN.getDepotSignature(st.depot)
if not FN.pushItemsFromStorage(st.toolName, rec.held, batch) then
FN.pullAllToStorage(st.depotName, st.depot)
return false
end
end
if batch == 1 then
FN.waitDepotChange(st.depot, oldSig, 10)
else
FN.waitDepotInputDone(st.depot, rec.base, 10 + batch * 1.5)
end
if uiState.stopRequested then
FN.pullAllToStorage(st.toolName, st.tool, nil)
FN.pullAllToStorage(st.depotName, st.depot, nil)
return false
end
FN.smartSleep(0.1)
FN.pullAllToStorage(st.toolName, st.tool)
FN.pullAllToStorage(st.depotName, st.depot, uiState.stopRequested and nil or destItem)
return not uiState.stopRequested
elseif rec.kind == "mix" or rec.kind == "compact" then
local st = STATIONS[rec.kind]
if rec.heat then
if not FN.ensureBurnerHeat(rec.kind, rec.heat) then return false end
end
if rec.fluids and #rec.fluids > 0 then
if #rec.fluids == 1 then
local fl = rec.fluids[1]
local ok, err = FN.pushFluidToTarget(st.basinName, st.basin, fl[1], fl[2] * batch, true)
if not ok then FN.setStatus(err or "Basin Fluid Err") return false end
else
local flErr = nil
local flTasks = {}
for _, fl in ipairs(rec.fluids) do
local fId, fAmt = fl[1], fl[2] * batch
table.insert(flTasks, function()
local ok, err = FN.pushFluidToTarget(st.basinName, st.basin, fId, fAmt, true)
if not ok and not flErr then flErr = err or "Basin Fluid Err" end
end)
end
FN.parallelRun(flTasks)
if flErr then FN.setStatus(flErr) return false end
end
end
uiState.progress = rec.kind .. " basin" .. bTag
FN.setStatus("Loading Basin...")
local basinReqs = {}
for _, inp in ipairs(rec.inputs or {}) do
table.insert(basinReqs, { target = st.basinName, item = inp[1], count = inp[2] * batch })
end
if not FN.pushBatchFromStorage(basinReqs) then
FN.pullAllToStorage(st.basinName, st.basin)
return false
end
FN.setStatus("Waiting Basin...")
local waited = 0
local done = false
local expectedOut = (rec.outCount or 1) * batch
local maxWait = 25 + batch * 2
while waited < maxWait and not FN.pollRunEvents() do
local outCnt = 0
local ok, list = pcall(st.basin.list)
if ok and type(list) == "table" then
for _, item in pairs(list) do
if item and item.name == rec.output then outCnt = outCnt + (item.count or 0) end
end
end
if outCnt == 0 and st.basin and type(st.basin.tanks) == "function" then
local okT, tList = pcall(st.basin.tanks)
if okT and type(tList) == "table" then
for _, fl in pairs(tList) do
if fl and fl.name == rec.output then outCnt = outCnt + (tonumber(fl.amount) or 0) end
end
end
end
if outCnt >= expectedOut then done = true break end
FN.smartSleep(CONFIG.POLL_INTERVAL)
waited = waited + CONFIG.POLL_INTERVAL
end
if uiState.stopRequested then
FN.pullAllToStorage(st.basinName, st.basin, nil)
pcall(FN.pullFluidsToTanks, st.basinName, st.basin)
return false
end
FN.smartSleep(0.15)
FN.pullAllToStorage(st.basinName, st.basin, uiState.stopRequested and nil or destItem)
pcall(FN.pullFluidsToTanks, st.basinName, st.basin)
return done and not uiState.stopRequested
elseif rec.kind == "crush" or rec.kind == "saw" then
local st = STATIONS[rec.kind]
local inItem = rec.inputs[1][1]
FN.pullAllToStorage(st.outName, st.outWrap)
uiState.progress = rec.kind .. " " .. shortName(inItem) .. bTag
FN.setStatus("Feeding " .. rec.kind .. "...")
if not FN.pushItemsFromStorage(st.inName, inItem, batch) then return false end
local waited = 0
local collectedOut = 0
local gotAny = false
local expectedOut = (rec.outCount or 1) * batch
local idleTime = 0
local maxWait = 30 + batch * 3
while waited < maxWait and not FN.pollRunEvents() do
local ok, list = pcall(st.outWrap.list)
if ok and list and next(list) ~= nil then
gotAny = true
idleTime = 0
for _, item in pairs(list) do
if item.name == rec.output then collectedOut = collectedOut + item.count end
end
FN.pullAllToStorage(st.outName, st.outWrap, destItem)
uiState.progress = string.format("%s %d/%d", rec.kind, collectedOut, expectedOut)
FN.drawUI()
if collectedOut >= expectedOut then
FN.smartSleep(0.35)
FN.pullAllToStorage(st.outName, st.outWrap, destItem)
break
end
else
local inputEmpty = true
if st.inWrap and st.inWrap.list then
local iOk, iList = pcall(st.inWrap.list)
if iOk and iList and next(iList) ~= nil then inputEmpty = false end
end
if gotAny and inputEmpty then
idleTime = idleTime + CONFIG.POLL_INTERVAL
if idleTime >= 3.5 then break end
end
end
FN.smartSleep(CONFIG.POLL_INTERVAL)
waited = waited + CONFIG.POLL_INTERVAL
end
if uiState.stopRequested then
if st.inWrap then FN.pullAllToStorage(st.inName, st.inWrap, nil) end
if st.outWrap then FN.pullAllToStorage(st.outName, st.outWrap, nil) end
return false
end
return gotAny
elseif rec.kind == "sequence" then
local firstStep = rec.steps[1]
local curStation = firstStep.type
local curDepotName = STATIONS[curStation].depotName
local curDepotWrap = STATIONS[curStation].depot
uiState.progress = "Base " .. shortName(rec.base)
FN.setStatus("Placing Base...")
local seqAvail = FN.snapshotStorageAvail()
local prefillSpoutFluid, prefillSpoutAmt = nil, 0
if firstStep.type ~= "spout" and STATIONS.spout and STATIONS.spout.spout then
local uniqueFl = {}
for _, step in ipairs(rec.steps) do
if step.type == "spout" and step.fluid then
uniqueFl[step.fluid] = (uniqueFl[step.fluid] or 0) + (step.amount or 0) * (rec.loops or 1)
end
end
local flCnt = 0
for fId, fTot in pairs(uniqueFl) do
flCnt = flCnt + 1
prefillSpoutFluid, prefillSpoutAmt = fId, math.min(1000, fTot)
end
if flCnt ~= 1 then prefillSpoutFluid = nil end
end
local baseOk = false
if prefillSpoutFluid and prefillSpoutAmt > 0 then
FN.parallelRun({
function() baseOk = FN.pushFromAvail(seqAvail, curDepotName, rec.base, 1) end,
function() FN.pushFluidToTarget(STATIONS.spout.spoutName, STATIONS.spout.spout, prefillSpoutFluid, prefillSpoutAmt, true) end
})
else
baseOk = FN.pushFromAvail(seqAvail, curDepotName, rec.base, 1)
end
if not baseOk then return false end
for r = 1, rec.loops do
for s, step in ipairs(rec.steps) do
if uiState.stopRequested then
FN.pullAllToStorage(curDepotName, curDepotWrap)
return false
end
local targetSt = STATIONS[step.type]
if step.type ~= curStation then
local ok, list = pcall(curDepotWrap.list)
if ok and list then
for slot, _ in pairs(list) do
curDepotWrap.pushItems(targetSt.depotName, slot)
end
end
curStation = step.type
curDepotName = targetSt.depotName
curDepotWrap = targetSt.depot
end
local oldSig = FN.getDepotSignature(curDepotWrap)
uiState.progress = string.format("R%d/%d S%d/%d %s", r, rec.loops, s, #rec.steps, step.type)
FN.setStatus("Sequencing...")
if step.type == "deploy" then
if not FN.pushFromAvail(seqAvail, targetSt.toolName, step.item, 1) then
FN.pullAllToStorage(curDepotName, curDepotWrap)
return false
end
FN.waitDepotChange(curDepotWrap, oldSig, 10)
FN.pullAllToStorage(targetSt.toolName, targetSt.tool)
elseif step.type == "press" then
FN.waitDepotChange(curDepotWrap, oldSig, 10)
elseif step.type == "spout" then
local ok, err = FN.pushFluidToTarget(targetSt.spoutName, targetSt.spout, step.fluid, step.amount, true)
if not ok then
FN.setStatus(err or "Spout Fluid Err")
FN.pullAllToStorage(curDepotName, curDepotWrap)
return false
end
FN.waitDepotChange(curDepotWrap, oldSig, 12)
end
end
end
if uiState.stopRequested then
FN.pullAllToStorage(curDepotName, curDepotWrap, nil)
return false
end
FN.smartSleep(0.15)
local gotSuccess = false
local ok, list = pcall(curDepotWrap.list)
if ok and list then
for _, item in pairs(list) do
if item.name == rec.output then gotSuccess = true end
end
end
FN.pullAllToStorage(curDepotName, curDepotWrap, uiState.stopRequested and nil or destItem)
return gotSuccess and not uiState.stopRequested
elseif rec.kind == "craft" then
local st = STATIONS.craft
FN.cleanSingleStation(st)
uiState.progress = string.format("5x5 (%d slots)", #(rec.grid or {}))
FN.setStatus("Crafting 5x5...")
local craftReqs = {}
for _, cell in ipairs(rec.grid or {}) do
local slotObj = st.grid[cell.row] and st.grid[cell.row][cell.col]
if not slotObj then
FN.cleanSingleStation(st)
return false
end
table.insert(craftReqs, { target = slotObj.name, item = cell.item, count = 1 })
end
if not FN.pushBatchFromStorage(craftReqs) then
FN.cleanSingleStation(st)
return false
end
FN.smartSleep(uiState.idleZeroEnabled and 0.45 or 0.25)
FN.pulseCrafterRedstone()
local waited = 0
local gotOut = false
local repulseCount = 0
local firstSlotWrap = nil
for _, cell in ipairs(rec.grid or {}) do
local slotObj = st.grid[cell.row] and st.grid[cell.row][cell.col]
if slotObj and slotObj.wrap then firstSlotWrap = slotObj.wrap break end
end
while waited < 25 and not FN.pollRunEvents() do
local ok, list = pcall(st.outWrap.list)
if ok and list and next(list) ~= nil then
gotOut = true
break
end
if (repulseCount == 0 and waited >= 1.5) or (repulseCount == 1 and waited >= 4.0) then
repulseCount = repulseCount + 1
local stillIdle = true
if firstSlotWrap and firstSlotWrap.list then
local okS, sList = pcall(firstSlotWrap.list)
if okS and (not sList or next(sList) == nil) then stillIdle = false end
end
if stillIdle then FN.pulseCrafterRedstone() end
end
FN.smartSleep(CONFIG.POLL_INTERVAL)
waited = waited + CONFIG.POLL_INTERVAL
end
if uiState.stopRequested then
FN.cleanSingleStation(st)
return false
end
FN.smartSleep(0.2)
FN.pullAllToStorage(st.outName, st.outWrap, uiState.stopRequested and nil or destItem)
return gotOut and not uiState.stopRequested
end
return false
end
function FN.craftRecursive(rec, times, isTopLevel, onChunkDone, visiting, depth)
if not rec then return 0 end
depth = (depth or 0) + 1
if depth > 6 then return 0 end
times = math.max(1, times or 1)
if FN.pollRunEvents() then return 0 end
visiting = visiting or {}
local sKey = rec.output or rec.name
if sKey and visiting[sKey] then return 0 end
if sKey then visiting[sKey] = true end
local function leave(val)
if sKey then visiting[sKey] = nil end
return val
end
local reqItems, reqFluids = FN.getRecipeRequirements(rec)
for flId, needPerMb in pairs(reqFluids) do
local totalNeedMb = needPerMb * times
local noGainTries = 0
while FN.countFluid(flId) < totalNeedMb do
if uiState.stopRequested then return leave(0) end
local subRec = FN.getSubRecipe and FN.getSubRecipe(flId) or nil
if not subRec or getMissingStation(subRec) then return leave(0) end
local subKey = subRec.output or subRec.name
if subKey and visiting[subKey] then return leave(0) end
local beforeMb = FN.countFluid(flId)
local deficitMb = totalNeedMb - beforeMb
local subTimes = math.ceil(deficitMb / math.max(1, subRec.outCount or 1))
local doneSub = FN.craftRecursive(subRec, subTimes, false, nil, visiting, depth)
if doneSub <= 0 then return leave(0) end
if FN.countFluid(flId, true) <= beforeMb then
noGainTries = noGainTries + 1
if noGainTries >= 2 then return leave(0) end
else
noGainTries = 0
end
end
end
for itemId, needPer in pairs(reqItems) do
local totalNeed = needPer * times
local noGainTries = 0
while countItem(itemId) < totalNeed do
if uiState.stopRequested then return leave(0) end
local subRec = FN.getSubRecipe and FN.getSubRecipe(itemId) or nil
if not subRec or getMissingStation(subRec) then return leave(0) end
local subKey = subRec.output or subRec.name
if subKey and visiting[subKey] then return leave(0) end
local beforeCnt = countItem(itemId)
local deficit = totalNeed - beforeCnt
local subTimes = math.ceil(deficit / math.max(1, subRec.outCount or 1))
local doneSub = FN.craftRecursive(subRec, subTimes, false, nil, visiting, depth)
if doneSub <= 0 then return leave(0) end
if countItem(itemId, true) <= beforeCnt then
noGainTries = noGainTries + 1
if noGainTries >= 2 then return leave(0) end
else
noGainTries = 0
end
end
end
local maxB = FN.getStationBatchLimit(rec)
local remain = times
local totalDone = 0
while remain > 0 do
if uiState.stopRequested then break end
local chunk = math.min(remain, maxB)
if not FN.executeSingleRecipe(rec, chunk, isTopLevel) then break end
remain = remain - chunk
totalDone = totalDone + chunk
if onChunkDone then onChunkDone(chunk) end
end
return leave(totalDone)
end
function FN.runProduction(rec)
local isFluidOut = (FN.isFluidRecipe and FN.isFluidRecipe(rec)) == true
local toChest = (not isFluidOut) and (uiState.outputDest == "chest" and FN.hasOutputChest())
uiState.prevMode = uiState.mode
uiState.mode = "run"
FN.wakeSpeedControllers()
pcall(FN.tickBoilerFuelers, true)
uiState.cartActive = false
uiState.autoActive = false
uiState.mainTask = rec.name
uiState.subTask = recLabel(rec)
uiState.progress = "Starting..."
uiState.runGoal = uiState.targetStock
uiState.runCountMode = toChest and "crafted" or "stock"
uiState.runCount = toChest and 0 or FN.countRecipeOutput(rec)
uiState.stock = uiState.runCount
uiState.success = 0
uiState.fail = 0
uiState.currentBatch = 1
uiState.runStartTime = os.clock()
uiState.logs = {}
uiState.stopRequested = false
FN.pushLog("Start " .. rec.name .. " -> " .. getActiveDestLabel())
FN.drawUI(true)
local cnName = getCnName(rec.name)
FN.speak("开始生产" .. cnName, true)
local announcedReached = false
FN.cleanAllStations()
FN.invalidateStockSnap()
FN.runWithVaultTouch(function()
while not uiState.stopRequested do
if not toChest then
uiState.runCount = FN.countRecipeOutput(rec)
uiState.stock = uiState.runCount
end
if uiState.runGoal > 0 and uiState.runCount >= uiState.runGoal then
uiState.subTask = "-"
uiState.progress = "Done"
FN.setStatus("Target Reached!", true)
if not announcedReached then
FN.speak(cnName .. (toChest and "已全部送达出货箱" or "已达到目标库存"), true)
announcedReached = true
end
FN.smartSleep(1.5)
break
else
announcedReached = false
local desiredBatch = FN.getPlanningBatchLimit(rec)
if uiState.runGoal > 0 then
local needItems = uiState.runGoal - uiState.runCount
desiredBatch = math.min(desiredBatch, math.max(1, math.ceil(needItems / (rec.outCount or 1))))
end
local batch, missing = FN.findMaxCraftableBatch(rec, desiredBatch)
if batch <= 0 then
uiState.subTask = "-"
uiState.progress = "Waiting"
FN.setStatus("Need: " .. tostring(missing))
FN.speak("缺少原料，暂停生产" .. cnName)
FN.smartSleep(1)
else
local doneCount = FN.craftRecursive(rec, batch, true, function(chunk)
uiState.success = uiState.success + chunk
local produced = chunk * (rec.outCount or 1)
if toChest then
uiState.runCount = uiState.runCount + produced
uiState.stock = uiState.runCount
else
uiState.runCount = FN.countRecipeOutput(rec)
uiState.stock = uiState.runCount
end
FN.pushLog(string.format("Done +%d (%s)", produced, rec.name))
FN.drawUI(true)
end)
if doneCount == 0 and not uiState.stopRequested then
FN.invalidateStockSnap()
uiState.fail = uiState.fail + 1
FN.pushLog("Step failed, retrying...")
FN.drawUI(true)
FN.smartSleep(0.8)
end
end
end
end
end)
local elapsed = math.floor(os.clock() - (uiState.runStartTime or os.clock()))
local producedQty = uiState.success * (rec.outCount or 1)
if uiState.stopRequested then
FN.recordJobHistory("manual", rec.name, producedQty, elapsed, "cancel")
FN.evacuateOnCancel()
else
FN.recordJobHistory("manual", rec.name, producedQty > 0 and producedQty or uiState.runCount, elapsed, "ok")
FN.cleanAllStations()
FN.refreshVaultIndex()
if isFluidOut then FN.refreshFluidTelemetry() end
FN.setToast(string.format("%s %s x%d", tr("Done:", "✓ 已完成"), recLabel(rec), uiState.runCount), 3.5, "ok")
end
uiState.mode = "menu"
uiState.stopRequested = false
uiState.stockCache.idx = -1
FN.sleepSpeedControllers(true)
FN.drawUI(true)
end
function FN.runCartProduction()
if #uiState.cart == 0 then return end
local queue = {}
for _, item in ipairs(uiState.cart) do
table.insert(queue, { recIdx = item.recIdx, qty = item.qty })
end
uiState.prevMode = uiState.mode
uiState.mode = "run"
FN.wakeSpeedControllers()
uiState.cartActive = true
uiState.autoActive = false
uiState.cartOrderTot = #queue
uiState.cartOrderIdx = 1
uiState.runCountMode = "crafted"
uiState.success = 0
uiState.fail = 0
uiState.currentBatch = 1
uiState.runStartTime = os.clock()
uiState.logs = {}
uiState.stopRequested = false
FN.pushLog(string.format("Cart start (%d orders)", #queue))
FN.drawUI(true)
FN.speak(string.format("开始购物车批量生产，共%d项订单", #queue), true)
FN.cleanAllStations()
local completedOrders = 0
FN.invalidateStockSnap()
FN.runWithVaultTouch(function()
for idx, order in ipairs(queue) do
if uiState.stopRequested then break end
local rec = RECIPES[order.recIdx]
if rec and getMissingStation(rec) == nil then
uiState.cartOrderIdx = idx
uiState.mainTask = rec.name
uiState.subTask = recLabel(rec)
uiState.runGoal = order.qty
uiState.runCount = 0
uiState.stock = 0
FN.pushLog(string.format("Order %d/%d: %s x%d", idx, #queue, rec.name, order.qty))
FN.drawUI(true)
while uiState.runCount < order.qty and not uiState.stopRequested do
local needItems = order.qty - uiState.runCount
local desiredBatch = math.min(FN.getPlanningBatchLimit(rec), math.max(1, math.ceil(needItems / (rec.outCount or 1))))
local batch, missing = FN.findMaxCraftableBatch(rec, desiredBatch)
if batch <= 0 then
uiState.subTask = "-"
uiState.progress = "Waiting"
FN.setStatus("Need: " .. tostring(missing))
FN.speak("缺少原料，暂停生产" .. getCnName(rec.name))
FN.smartSleep(1)
else
local doneCount = FN.craftRecursive(rec, batch, true, function(chunk)
uiState.success = uiState.success + chunk
local produced = chunk * (rec.outCount or 1)
uiState.runCount = uiState.runCount + produced
uiState.stock = uiState.runCount
FN.pushLog(string.format("Done +%d (%s)", produced, rec.name))
FN.drawUI(true)
end)
if doneCount == 0 and not uiState.stopRequested then
FN.invalidateStockSnap()
uiState.fail = uiState.fail + 1
FN.pushLog("Step failed, retrying...")
FN.drawUI(true)
end
end
end
if uiState.runCount >= order.qty then
completedOrders = completedOrders + 1
for ci = #uiState.cart, 1, -1 do
if uiState.cart[ci].recIdx == order.recIdx then
table.remove(uiState.cart, ci)
break
end
end
end
end
end
end)
if not uiState.stopRequested then
FN.cleanAllStations()
uiState.subTask = "-"
uiState.progress = "All Done"
FN.setStatus("Cart Completed!", true)
local cEl = math.floor(os.clock() - (uiState.runStartTime or os.clock()))
FN.recordJobHistory("cart", string.format("%s(%d)", tr("Cart", "购物车"), completedOrders), uiState.success, cEl, "ok")
FN.speak("购物车全部订单已完成", true)
FN.smartSleep(1.5)
FN.setToast(string.format("%s %d", tr("Cart done:", "队列完成:"), completedOrders), 4)
else
local cEl = math.floor(os.clock() - (uiState.runStartTime or os.clock()))
FN.recordJobHistory("cart", string.format("%s(%d)", tr("Cart", "购物车"), completedOrders), uiState.success, cEl, "cancel")
FN.evacuateOnCancel()
end
uiState.cartActive = false
uiState.mode = "menu"
uiState.stopRequested = false
uiState.stockCache.idx = -1
FN.sleepSpeedControllers(true)
FN.drawUI(true)
end
function FN.checkAndRunPassive()
if role ~= "host" or not uiState.autoEnabled or #STORAGES == 0 or #uiState.autoRules == 0 then
return false
end
for _, rule in ipairs(uiState.autoRules) do
if rule.enabled then
local rec = RECIPE_BY_NAME[rule.recipeName]
if rec and getMissingStation(rec) == nil then
local curStock = FN.countRecipeOutput(rec)
if curStock < rule.minStock then
local needItems = rule.minStock - curStock
local desiredBatch = math.min(FN.getPlanningBatchLimit(rec), math.max(1, math.ceil(needItems / (rec.outCount or 1))))
local batch = FN.findMaxCraftableBatch(rec, desiredBatch)
if batch > 0 then
local returnMode = (uiState.mode == "auto") and "auto" or "menu"
uiState.mode = "run"
FN.wakeSpeedControllers()
uiState.autoActive = true
uiState.cartActive = false
uiState.mainTask = rec.name
uiState.subTask = recLabel(rec)
uiState.progress = "Auto Restock"
uiState.runGoal = rule.minStock
uiState.runCountMode = "stock"
uiState.runCount = curStock
uiState.stock = curStock
uiState.success = 0
uiState.fail = 0
uiState.currentBatch = batch
uiState.runStartTime = os.clock()
uiState.logs = {}
uiState.stopRequested = false
FN.pushLog("Auto restock " .. rec.name .. " -> " .. rule.minStock)
FN.drawUI(true)
FN.speak("被动补货开始生产" .. getCnName(rec.name))
FN.cleanAllStations()
FN.invalidateStockSnap()
FN.runWithVaultTouch(function()
while FN.countRecipeOutput(rec) < rule.minStock and not uiState.stopRequested do
local rem = rule.minStock - FN.countRecipeOutput(rec)
local want = math.min(FN.getPlanningBatchLimit(rec), math.max(1, math.ceil(rem / (rec.outCount or 1))))
local b = FN.findMaxCraftableBatch(rec, want)
if b <= 0 then
FN.pushLog("Materials low, pausing rule")
break
end
local doneCount = FN.craftRecursive(rec, b, true, function(chunk)
uiState.success = uiState.success + chunk
uiState.runCount = FN.countRecipeOutput(rec)
uiState.stock = uiState.runCount
FN.pushLog(string.format("Restocked +%d", chunk * (rec.outCount or 1)))
FN.drawUI(true)
end)
if doneCount == 0 then break end
end
end)
local aEl = math.floor(os.clock() - (uiState.runStartTime or os.clock()))
local aQty = uiState.success * (rec.outCount or 1)
if uiState.stopRequested then
FN.recordJobHistory("auto", rec.name, aQty, aEl, "cancel")
FN.evacuateOnCancel()
uiState.autoEnabled = false
FN.saveAutoConfig()
FN.setToast(tr("Passive paused & evacuated", "已取消并关闭被动补货"), 3.2, "warn")
else
FN.recordJobHistory("auto", rec.name, aQty, aEl, (FN.countRecipeOutput(rec) >= rule.minStock) and "ok" or "short")
FN.cleanAllStations()
if FN.isFluidRecipe and FN.isFluidRecipe(rec) then FN.refreshFluidTelemetry() end
FN.setToast(string.format("%s %s", tr("Restocked", "已补货"), recLabel(rec)), 3)
end
uiState.autoActive = false
uiState.stopRequested = false
uiState.mode = returnMode
uiState.stockCache.idx = -1
FN.drawUI(true)
return true
end
end
end
end
end
return false
end
