local function listWritableDisks()
local res = {}
for _, d in ipairs({ "/disk", "/disk2", "/disk3", "/disk4" }) do
if fs.exists(d) and fs.isDir(d) and (not (fs.isReadOnly and fs.isReadOnly(d))) then
local free = (fs.getFreeSpace and type(fs.getFreeSpace(d)) == "number") and fs.getFreeSpace(d) or 0
table.insert(res, { dir = d, free = free })
end
end
table.sort(res, function(a, b) return a.free > b.free end)
return res
end
local function findBestDiskPath(path)
if not path then return nil end
local base = fs.getName(path)
if not base or base == "" then return nil end
local disks = listWritableDisks()
if #disks > 0 and disks[1].free >= 256 then
return disks[1].dir .. "/" .. base
end
return nil
end
local function readTextSafeTop(path)
if not path or not fs.exists(path) then return nil end
local raw = nil
pcall(function()
local f = fs.open(path, "rb") or fs.open(path, "r")
if f then
raw = f.readAll()
f.close()
end
end)
return raw
end
local function writeDirectSafeTop(path, content)
local ok, err = pcall(function()
local f, oErr = fs.open(path, "wb")
if not f then f, oErr = fs.open(path, "w") end
if not f then error(oErr or "fs.open failed") end
f.write(content)
f.close()
end)
return ok, err
end
local function saveCfgData(path, tbl)
if not path then return false, "no path" end
local okS, raw = pcall(textutils.serialize, tbl or {})
if not okS or type(raw) ~= "string" or #raw == 0 then return false, "serialize failed" end
local dir = fs.getDir(path)
if dir == "" then dir = "/" end
local freeRoot = (fs.getFreeSpace and type(fs.getFreeSpace(dir)) == "number") and fs.getFreeSpace(dir) or 999999
if freeRoot >= (#raw + 2048) then
local okW, errW = writeDirectSafeTop(path, raw)
if okW then return true, nil, path end
local dPath = findBestDiskPath(path)
if dPath then
local okD, errD = writeDirectSafeTop(dPath, raw)
if okD then return true, nil, dPath end
return false, tostring(errD or errW), nil
end
return false, tostring(errW), nil
else
local dPath = findBestDiskPath(path)
if dPath then
local okD, errD = writeDirectSafeTop(dPath, raw)
if okD then return true, nil, dPath end
return false, tostring(errD), nil
end
local okW, errW = writeDirectSafeTop(path, raw)
if okW then return true, nil, path end
return false, tostring(errW), nil
end
end
local function loadCfgData(path)
if not path then return nil end
local base = fs.getName(path)
local dir = fs.getDir(path)
if dir == "" then dir = "/" end
local freeRoot = (fs.getFreeSpace and type(fs.getFreeSpace(dir)) == "number") and fs.getFreeSpace(dir) or 999999
local candidates = {}
local function addDisks()
if base and base ~= "" then
for _, d in ipairs({ "/disk", "/disk2", "/disk3", "/disk4" }) do
if fs.exists(d) and fs.isDir(d) then
table.insert(candidates, d .. "/" .. base)
end
end
end
end
if freeRoot < 4096 then
addDisks()
table.insert(candidates, path)
table.insert(candidates, path .. ".bak")
else
table.insert(candidates, path)
table.insert(candidates, path .. ".bak")
addDisks()
end
for _, p in ipairs(candidates) do
local raw = readTextSafeTop(p)
if raw and #raw > 0 then
local okU, data = pcall(textutils.unserialize, raw)
if okU and type(data) == "table" then
return data
end
end
end
return nil
end
function FN.saveAutoConfig()
if role ~= "host" or not CONFIG.AUTO_SAVE_FILE then return end
local okW, errW = saveCfgData(CONFIG.AUTO_SAVE_FILE, {
enabled = uiState.autoEnabled,
rules = uiState.autoRules
})
if not okW and FN.setToast then
FN.setToast(tr("Save auto failed: ", "被动规则保存失败(请插软盘): ") .. tostring(errW or ""), 3.5, "err")
end
end
function FN.loadAutoConfig()
if role ~= "host" or not CONFIG.AUTO_SAVE_FILE then return end
local data = loadCfgData(CONFIG.AUTO_SAVE_FILE)
if type(data) == "table" then
uiState.autoEnabled = (data.enabled == true)
if type(data.rules) == "table" then
uiState.autoRules = {}
for _, r in ipairs(data.rules) do
if r.recipeName and RECIPE_BY_NAME[r.recipeName] then
table.insert(uiState.autoRules, {
recipeName = r.recipeName,
minStock = math.max(1, tonumber(r.minStock) or 16),
enabled = (r.enabled ~= false)
})
end
end
end
end
end
FN.loadAutoConfig()
function FN.savePrefRecipes()
if role ~= "host" or not CONFIG.PREF_RECIPES_SAVE_FILE then return end
saveCfgData(CONFIG.PREF_RECIPES_SAVE_FILE, uiState.prefRecipes or {})
end
function FN.applyPrefRecipes()
if type(uiState.prefRecipes) ~= "table" then return end
for outId, recName in pairs(uiState.prefRecipes) do
local r = RECIPE_BY_NAME[recName]
if r and r.output == outId then
RECIPE_BY_OUTPUT[outId] = r
end
end
end
function FN.loadPrefRecipes()
FN.loadPrefTags()
uiState.prefRecipes = {}
if role ~= "host" or not CONFIG.PREF_RECIPES_SAVE_FILE then return end
local data = loadCfgData(CONFIG.PREF_RECIPES_SAVE_FILE)
if type(data) == "table" then
uiState.prefRecipes = data
end
FN.applyPrefRecipes()
end
local function migrateFavForOutput(outputId, newRec)
if not outputId or not newRec or type(uiState.favRecipes) ~= "table" then return end
local hadFav = false
local alts = RECIPES_BY_OUTPUT[outputId]
if type(alts) == "table" then
for _, r in ipairs(alts) do
if r and r.name and uiState.favRecipes[r.name] then
hadFav = true
if r ~= newRec then uiState.favRecipes[r.name] = nil end
end
end
end
if hadFav and not uiState.favRecipes[newRec.name] then
uiState.favRecipes[newRec.name] = true
FN.saveFavs()
end
end
function FN.getAltRecipeInfo(rec)
if not rec or not rec.output then return nil, 0, 0 end
local raw = RECIPES_BY_OUTPUT[rec.output]
if type(raw) ~= "table" or #raw == 0 then return nil, 0, 0 end
local alts = {}
for _, r in ipairs(raw) do
if r == rec or FN.isRecipeVisible(r) then
table.insert(alts, r)
end
end
if #alts == 0 then alts = raw end
local idx = 1
for i, r in ipairs(alts) do
if r == rec or r.name == rec.name then idx = i; break end
end
return alts, idx, #alts
end
function FN.cycleAltRecipe(rec)
if not rec or not rec.output then return false end
local alts, curIdx, total = FN.getAltRecipeInfo(rec)
if not alts or total <= 1 then
FN.setToast(tr("Only 1 recipe for this item", "该物品只有 1 条可用配方"), 2.0, "info")
return false
end
local nextIdx = (curIdx % total) + 1
local nextRec = alts[nextIdx]
if not nextRec then return false end
RECIPE_BY_OUTPUT[rec.output] = nextRec
uiState.prefRecipes = uiState.prefRecipes or {}
uiState.prefRecipes[rec.output] = nextRec.name
FN.savePrefRecipes()
migrateFavForOutput(rec.output, nextRec)
for i, r in ipairs(RECIPES) do
if r == nextRec then uiState.selectedIdx = i; break end
end
uiState._pinSelected = true
uiState._scrollToSel = true
uiState.craftableCacheVer = (uiState.craftableCacheVer or 0) + 1
local meta = KIND_META[nextRec.kind] or { label = nextRec.kind, cn = nextRec.kind }
local kindTxt = CONFIG.ENABLE_CN_UI and (meta.cn or nextRec.kind) or (meta.label or nextRec.kind)
FN.setToast(string.format("%s (%d/%d): %s [%s]",
tr("Route", "已切默认配方"), nextIdx, total, recLabel(nextRec), kindTxt), 3.0, "ok")
return true
end
local function itemMatchesTagHeuristic(tag, itemId)
if type(itemId) ~= "string" then return false end
local id = itemId:lower()
if tag == "create:pulpifiable" then
return id:find("_sapling", 1, true) ~= nil or id:find("wood_chip", 1, true) ~= nil
or id:find("sawdust", 1, true) ~= nil or id:find("propagule", 1, true) ~= nil
or id == "minecraft:bamboo" or id == "minecraft:sugar_cane" or id == "minecraft:paper"
elseif tag == "minecraft:saplings" then
return id:find("_sapling", 1, true) ~= nil or id:find("propagule", 1, true) ~= nil
elseif tag == "minecraft:planks" then
return id:find("_planks", 1, true) ~= nil
elseif tag == "minecraft:logs" or tag == "minecraft:logs_that_burn" then
return (id:find("_log", 1, true) ~= nil or id:find("_stem", 1, true) ~= nil) and not id:find("stripped_", 1, true)
elseif tag == "c:stripped_logs" or tag == "c:stripped_woods" then
return id:find("stripped_", 1, true) ~= nil and (id:find("_log", 1, true) ~= nil or id:find("_wood", 1, true) ~= nil)
elseif tag == "minecraft:wooden_slabs" then
return id:find("_slab", 1, true) ~= nil and not id:find("stone", 1, true) and not id:find("brick", 1, true)
elseif tag == "minecraft:wool" then
return id:find("_wool", 1, true) ~= nil
elseif tag == "minecraft:leaves" then
return id:find("_leaves", 1, true) ~= nil
elseif tag == "minecraft:coals" then
return id == "minecraft:coal" or id == "minecraft:charcoal"
elseif tag == "c:sands" or tag == "c:sands/colorless" then
return id:find(":sand", 1, true) ~= nil or id:find("_sand", 1, true) ~= nil
end
return false
end
function FN.getTagCandidates(tag, curItem)
local seen = {}
local inStock, outStock = {}, {}
local function pushCand(id)
if type(id) ~= "string" or id == "" or seen[id] then return end
seen[id] = true
local stk = FN.getCachedStock(id) or 0
if stk > 0 then
table.insert(inStock, { id = id, stock = stk })
else
table.insert(outStock, { id = id, stock = 0 })
end
end
if type(uiState.vaultItems) == "table" and #uiState.vaultItems > 0 then
for _, it in ipairs(uiState.vaultItems) do
if it and it.id and itemMatchesTagHeuristic(tag, it.id) then
pushCand(it.id)
end
end
elseif type(uiState.itemCounts) == "table" then
for id, cnt in pairs(uiState.itemCounts) do
if cnt and cnt > 0 and itemMatchesTagHeuristic(tag, id) then
pushCand(id)
end
end
end
local presets = TAG_CANDIDATES[tag]
if type(presets) == "table" then
for _, id in ipairs(presets) do pushCand(id) end
end
if TAG_FALLBACK_MAP[tag] then pushCand(TAG_FALLBACK_MAP[tag]) end
if curItem then pushCand(curItem) end
table.sort(inStock, function(a, b)
if a.stock ~= b.stock then return a.stock > b.stock end
return a.id < b.id
end)
local res = {}
for _, x in ipairs(inStock) do table.insert(res, x) end
for _, x in ipairs(outStock) do table.insert(res, x) end
return res, #inStock
end
function FN.applyTagChoiceToRecipes(tag, itemId)
if type(tag) ~= "string" or tag == "" or type(itemId) ~= "string" or itemId == "" then return end
for _, rec in ipairs(RECIPES) do
if rec.baseTag == tag then rec.base = itemId end
if rec.heldTag == tag then rec.held = itemId end
if type(rec.inputs) == "table" then
for _, inp in ipairs(rec.inputs) do
if type(inp) == "table" and inp.tag == tag then inp[1] = itemId end
end
end
if type(rec.steps) == "table" then
for _, sp in ipairs(rec.steps) do
if sp.itemTag == tag then sp.item = itemId end
end
end
if type(rec.grid) == "table" then
for r = 1, #rec.grid do
local cell = rec.grid[r]
if type(cell) == "table" then
if cell.itemTag == tag then
cell.item = itemId
elseif rec.gridTags and rec.gridTags[r] then
for c, tk in pairs(rec.gridTags[r]) do
if tk == tag then cell[c] = itemId end
end
end
end
end
end
end
uiState.craftableCacheVer = (uiState.craftableCacheVer or 0) + 1
end
function FN.savePrefTags()
if role ~= "host" or not CONFIG.PREF_TAGS_SAVE_FILE then return end
saveCfgData(CONFIG.PREF_TAGS_SAVE_FILE, uiState.prefTags or {})
end
function FN.loadPrefTags()
uiState.prefTags = {}
if role ~= "host" or not CONFIG.PREF_TAGS_SAVE_FILE then return end
local data = loadCfgData(CONFIG.PREF_TAGS_SAVE_FILE)
if type(data) == "table" then
uiState.prefTags = data
for tk, itemId in pairs(data) do
FN.applyTagChoiceToRecipes(tk, itemId)
end
end
end
function FN.cycleTagIngredient(tag, curItem)
if type(tag) ~= "string" or tag == "" then return false end
local cands, stockCnt = FN.getTagCandidates(tag, curItem)
if #cands <= 1 then
FN.setToast(tr("No other matching items found", "未找到该标签的其他可用原料"), 2.2, "warn")
return false
end
local pool = (stockCnt >= 2) and {} or cands
if stockCnt >= 2 then
for i = 1, stockCnt do table.insert(pool, cands[i]) end
end
local curIdx = 0
for i, c in ipairs(pool) do
if c.id == curItem then curIdx = i; break end
end
local nextIdx = (curIdx % #pool) + 1
local picked = pool[nextIdx]
uiState.prefTags = uiState.prefTags or {}
uiState.tagPrevItem = uiState.tagPrevItem or {}
if uiState.tagPrevItem[tag] == nil then
local def = FN.resolveTagDefault and FN.resolveTagDefault(tag) or nil
if type(def) == "string" and def ~= "" and def:sub(1, 1) ~= "#" then
uiState.tagPrevItem[tag] = def
elseif type(curItem) == "string" and curItem ~= "" and curItem:sub(1, 1) ~= "#" then
uiState.tagPrevItem[tag] = curItem
end
end
uiState.prefTags[tag] = picked.id
FN.applyTagChoiceToRecipes(tag, picked.id)
FN.savePrefTags()
local shortTag = tag:match(":(.+)$") or tag
FN.setToast(string.format("%s [%s] (%d/%d): %s (%s:%d)",
tr("Swap", "换料"), shortTag, nextIdx, #pool, FN.itemDisplayName(picked.id), tr("Stk", "库存"), picked.stock), 3.0, "ok")
return true
end
function FN.setTagIngredient(tag, itemId)
if type(tag) ~= "string" or tag == "" or type(itemId) ~= "string" or itemId == "" then return false end
uiState.prefTags = uiState.prefTags or {}
uiState.tagPrevItem = uiState.tagPrevItem or {}
if uiState.tagPrevItem[tag] == nil then
local def = FN.resolveTagDefault and FN.resolveTagDefault(tag) or nil
if type(def) == "string" and def ~= "" and def:sub(1, 1) ~= "#" then
uiState.tagPrevItem[tag] = def
else
local fallback = uiState.prefTags[tag]
or (CONFIG.TAG_OVERRIDES and (CONFIG.TAG_OVERRIDES[tag] or CONFIG.TAG_OVERRIDES["#" .. tag]))
or TAG_FALLBACK_MAP[tag]
or (TAG_CANDIDATES[tag] and TAG_CANDIDATES[tag][1])
if type(fallback) == "string" and fallback ~= "" and fallback:sub(1, 1) ~= "#" then
uiState.tagPrevItem[tag] = fallback
end
end
end
uiState.prefTags[tag] = itemId
FN.applyTagChoiceToRecipes(tag, itemId)
FN.savePrefTags()
local stk = FN.getCachedStock(itemId) or 0
local shortTag = tag:match(":(.+)$") or tag
FN.setToast(string.format("%s [%s]: %s (%s:%d)",
tr("Picked", "已选料"), shortTag, FN.itemDisplayName(itemId), tr("Stk", "库存"), stk), 2.8, "ok")
return true
end
function FN.resetTagIngredient(tag)
if type(tag) ~= "string" or tag == "" then return false end
uiState.prefTags = uiState.prefTags or {}
uiState.prefTags[tag] = nil
FN.savePrefTags()
local def = FN.resolveTagDefault and FN.resolveTagDefault(tag) or nil
local orig = (type(def) == "string" and def ~= "" and def:sub(1, 1) ~= "#") and def
or (uiState.tagPrevItem and uiState.tagPrevItem[tag])
or (CONFIG.TAG_OVERRIDES and (CONFIG.TAG_OVERRIDES[tag] or CONFIG.TAG_OVERRIDES["#" .. tag]))
or TAG_FALLBACK_MAP[tag]
or (TAG_CANDIDATES[tag] and TAG_CANDIDATES[tag][1])
if type(orig) ~= "string" or orig == "" or orig:sub(1, 1) == "#" then
FN.setToast(tr("No default item for tag", "该标签无默认原料可恢复"), 2.2, "warn")
return false
end
FN.applyTagChoiceToRecipes(tag, orig)
local shortTag = tag:match(":(.+)$") or tag
FN.setToast(string.format("%s [%s] -> %s",
tr("Reset", "已恢复默认"), shortTag, FN.itemDisplayName(orig)), 2.5, "info")
return true
end
function FN.setPreferredRecipe(outputId, recName, isRoot)
if type(outputId) ~= "string" or type(recName) ~= "string" then return false end
local r = RECIPE_BY_NAME[recName]
if not r or r.output ~= outputId then
local alts = RECIPES_BY_OUTPUT[outputId]
if type(alts) == "table" then
for _, cand in ipairs(alts) do
if cand and cand.name == recName then r = cand; break end
end
end
end
if not r or r.output ~= outputId then return false end
RECIPE_BY_OUTPUT[outputId] = r
uiState.prefRecipes = uiState.prefRecipes or {}
uiState.prefRecipes[outputId] = r.name
FN.savePrefRecipes()
migrateFavForOutput(outputId, r)
if isRoot then
for i, cand in ipairs(RECIPES) do
if cand == r then uiState.selectedIdx = i; break end
end
uiState._pinSelected = true
uiState._scrollToSel = true
end
uiState.craftableCacheVer = (uiState.craftableCacheVer or 0) + 1
local meta = KIND_META[r.kind] or { cn = r.kind, label = r.kind }
FN.setToast(string.format("%s: %s [%s]",
tr("Route", "已切配方"), FN.itemDisplayName(outputId), CONFIG.ENABLE_CN_UI and (meta.cn or r.kind) or (meta.label or r.kind)), 2.5, "ok")
return true
end
function FN.invalidateRecipeViewCache()
uiState._recViewVer = (uiState._recViewVer or 0) + 1
end
function FN.isRecipeFav(rec)
if not rec or type(uiState.favRecipes) ~= "table" then return false end
if rec.name and uiState.favRecipes[rec.name] == true then return true end
if rec.output and uiState.favRecipes["out:" .. rec.output] == true then return true end
return false
end
function FN.saveFavs()
FN.invalidateRecipeViewCache()
if role ~= "host" or not CONFIG.FAVS_SAVE_FILE then return true end
local okW, errW = saveCfgData(CONFIG.FAVS_SAVE_FILE, uiState.favRecipes or {})
if not okW and FN.setToast then
FN.setToast(tr("Save favs failed: ", "收藏保存失败(请插软盘): ") .. tostring(errW or ""), 4.0, "err")
end
return okW
end
local RECENT_REC_FILE = "/factory_recent_rec.cfg"
function FN.saveRecentRecipes()
if role ~= "host" then return end
saveCfgData(RECENT_REC_FILE, uiState.recentRecipes or {})
end
function FN.loadRecentRecipes()
uiState.recentRecipes = uiState.recentRecipes or {}
if role ~= "host" then return end
local data = loadCfgData(RECENT_REC_FILE)
if type(data) == "table" then uiState.recentRecipes = data end
end
function FN.recordRecentRecipe(rec)
if not rec or not rec.name or rec.name == "" then return end
uiState.recentRecipes = uiState.recentRecipes or {}
if uiState.recentRecipes[1] == rec.name then return end
local list = { rec.name }
for _, name in ipairs(uiState.recentRecipes) do
if name ~= rec.name and #list < 20 then
table.insert(list, name)
end
end
uiState.recentRecipes = list
FN.invalidateRecipeViewCache()
FN.saveRecentRecipes()
end
function FN.saveVaultFavs()
if role ~= "host" or not CONFIG.VAULT_FAVS_SAVE_FILE then return end
saveCfgData(CONFIG.VAULT_FAVS_SAVE_FILE, uiState.vaultFavs or {})
end
function FN.saveSeenMods()
if role ~= "host" or not CONFIG.SEEN_MODS_SAVE_FILE then return end
saveCfgData(CONFIG.SEEN_MODS_SAVE_FILE, uiState.seenMods or {})
end
function FN.loadSeenMods()
uiState.seenMods = { minecraft = true, create = true }
if role ~= "host" or not CONFIG.SEEN_MODS_SAVE_FILE then return end
local data = loadCfgData(CONFIG.SEEN_MODS_SAVE_FILE)
if type(data) == "table" then
for k, v in pairs(data) do
if v then uiState.seenMods[tostring(k):lower()] = true end
end
end
end
function FN.recordSeenMods(modCounts)
if type(modCounts) ~= "table" then return end
uiState.seenMods = uiState.seenMods or { minecraft = true, create = true }
local changed = false
for m, cnt in pairs(modCounts) do
local low = tostring(m or ""):lower()
if low ~= "" and (cnt or 0) > 0 and not uiState.seenMods[low] then
uiState.seenMods[low] = true
changed = true
end
end
if changed then
uiState.padMapDirty = true
FN.invalidateRecipeViewCache()
FN.saveSeenMods()
end
end
function FN.saveHidden()
FN.invalidateRecipeViewCache()
if role ~= "host" or not CONFIG.HIDDEN_SAVE_FILE then return true end
local okW, errW = saveCfgData(CONFIG.HIDDEN_SAVE_FILE, {
mods = uiState.hiddenMods or {},
recipes = uiState.hiddenRecipes or {},
})
if not okW and FN.setToast then
FN.setToast(tr("Save hidden failed: ", "屏蔽保存失败(请插软盘): ") .. tostring(errW or ""), 4.0, "err")
end
return okW
end
function FN.loadHidden()
if FN.loadPrefRecipes then FN.loadPrefRecipes() end
uiState.hiddenMods = {}
uiState.hiddenRecipes = {}
if role ~= "host" or not CONFIG.HIDDEN_SAVE_FILE then return end
local data = loadCfgData(CONFIG.HIDDEN_SAVE_FILE)
if type(data) == "table" then
if type(data.mods) == "table" then uiState.hiddenMods = data.mods end
if type(data.recipes) == "table" then uiState.hiddenRecipes = data.recipes end
end
end
function FN.countHiddenEntries()
local n = 0
for _, v in pairs(uiState.hiddenMods or {}) do if v then n = n + 1 end end
for _, v in pairs(uiState.hiddenRecipes or {}) do if v then n = n + 1 end end
return n
end
function FN.isRecipeCraftableNow(rec)
if not rec or not rec.name then return false end
local cache = uiState.craftableCache
if cache and cache[rec.name] ~= nil then
return cache[rec.name]
end
if getMissingStation(rec) ~= nil then
if cache then cache[rec.name] = false end
return false
end
local items = uiState.itemCounts or {}
local curVer = uiState.craftableCacheVer or 0
local fluids = uiState._craftFluidMap
if (not fluids) or uiState._craftFluidVer ~= curVer then
fluids = {}
for _, f in ipairs(uiState.fluidList or {}) do
fluids[f.id] = (fluids[f.id] or 0) + (f.amount or 0)
end
uiState._craftFluidMap = fluids
uiState._craftFluidVer = curVer
end
local function checkRec(r, depth, stack, budget)
if not r or not r.name then return false, true end
if cache and cache[r.name] ~= nil then
return cache[r.name], false
end
if getMissingStation(r) ~= nil then
if cache then cache[r.name] = false end
return false, false
end
if depth > 4 then return false, true end
budget.n = budget.n + 1
if budget.n > 48 then return false, true end
local sKey = r.output or r.name
if sKey and stack[sKey] then return false, true end
if sKey then stack[sKey] = true end
local reqI, reqF = FN.getRecipeRequirements(r)
for fid, needMb in pairs(reqF or {}) do
if (fluids[fid] or 0) < needMb then
local subFl = FN.getSubRecipe and FN.getSubRecipe(fid) or nil
if not subFl then
if sKey then stack[sKey] = nil end
if cache then cache[r.name] = false end
return false, false
end
local okSub, truncSub = checkRec(subFl, depth + 1, stack, budget)
if not okSub then
if sKey then stack[sKey] = nil end
if (not truncSub) and cache then cache[r.name] = false end
return false, truncSub
end
end
end
for iid, needCnt in pairs(reqI or {}) do
local have = items[iid] or 0
if have < needCnt then
local subRec = FN.getSubRecipe and FN.getSubRecipe(iid) or nil
if not subRec then
if sKey then stack[sKey] = nil end
if cache then cache[r.name] = false end
return false, false
end
local okSub, truncSub = checkRec(subRec, depth + 1, stack, budget)
if not okSub then
if sKey then stack[sKey] = nil end
if (not truncSub) and cache then cache[r.name] = false end
return false, truncSub
end
end
end
if sKey then stack[sKey] = nil end
if cache then cache[r.name] = true end
return true, false
end
local ok = checkRec(rec, 0, {}, { n = 0 })
if cache and cache[rec.name] == nil then cache[rec.name] = ok end
return ok
end
function FN.isRecipeVisible(rec, ignoreCraftable)
if not rec then return false end
if uiState.hiddenRecipes and uiState.hiddenRecipes[rec.name] then return false end
local m = FN.getRecipeMod(rec)
if uiState.hiddenMods and uiState.hiddenMods[m] then return false end
if role == "host" and CONFIG.AUTO_HIDE_UNSEEN_MODS then
if m ~= "minecraft" and m ~= "create" then
local isFav = FN.isRecipeFav(rec)
if (not isFav) and (not (uiState.seenMods and uiState.seenMods[m])) then
return false
end
end
end
if (not ignoreCraftable) and uiState.onlyCraftable and (not FN.isRecipeCraftableNow(rec)) then
return false
end
return true
end
function FN.hideRecipe(recName)
if not recName or recName == "" then return end
uiState.hiddenRecipes = uiState.hiddenRecipes or {}
uiState.hiddenRecipes[recName] = true
uiState.padMapDirty = true
if FN.saveHidden() then
FN.setToast(tr("Hidden recipe: ", "已屏蔽配方: ") .. recLabel(recName), 2.6, "info")
end
end
function FN.hideMod(modId)
local low = tostring(modId or ""):lower()
if low == "" or low == "all" or low == "fav" or low == "minecraft" then
FN.setToast(tr("Cannot hide core tab", "核心分类不可屏蔽"), 2.2, "warn")
return
end
uiState.hiddenMods = uiState.hiddenMods or {}
uiState.hiddenMods[low] = true
uiState.padMapDirty = true
FN.saveHidden()
uiState.recipeModFilter = "all"
uiState.recipeSubCat = nil
uiState.page = 1
FN.setToast(tr("Hidden mod: ", "已屏蔽模组: ") .. FN.getRecipeModLabel(low), 2.8, "info")
end
function FN.clearHidden()
uiState.hiddenMods = {}
uiState.hiddenRecipes = {}
uiState.padMapDirty = true
FN.saveHidden()
FN.setToast(tr("Restored all hidden items", "已恢复全部被屏蔽的配方与模组"), 2.6, "ok")
end
FN.loadSeenMods()
FN.loadHidden()
function FN.loadVaultFavs()
if role ~= "host" or not CONFIG.VAULT_FAVS_SAVE_FILE then return end
local data = loadCfgData(CONFIG.VAULT_FAVS_SAVE_FILE)
if type(data) == "table" then
uiState.vaultFavs = data
end
end
function FN.toggleVaultFav(itemId)
if not itemId or itemId == "" then return false end
uiState.vaultFavs = uiState.vaultFavs or {}
if uiState.vaultFavs[itemId] then
uiState.vaultFavs[itemId] = nil
FN.saveVaultFavs()
FN.setToast(tr("Unpinned from *Pin", "已移出仓库 ★常用"), 2.2, "info")
return false
else
uiState.vaultFavs[itemId] = true
FN.saveVaultFavs()
FN.setToast(tr("Pinned to *Pin", "已加入仓库 ★常用"), 2.2, "ok")
return true
end
end
function FN.recordVaultRecent(itemId)
if not itemId or itemId == "" then return end
local rec = uiState.vaultRecent or {}
for i = #rec, 1, -1 do
if rec[i] == itemId then table.remove(rec, i) end
end
table.insert(rec, 1, itemId)
while #rec > 15 do table.remove(rec) end
uiState.vaultRecent = rec
end
FN.loadVaultFavs()
function FN.loadFavs()
if role ~= "host" or not CONFIG.FAVS_SAVE_FILE then return end
local data = loadCfgData(CONFIG.FAVS_SAVE_FILE)
if type(data) == "table" then
uiState.favRecipes = data
end
end
FN.loadFavs()
FN.loadRecentRecipes()
local PURPOSE_RULES = {
{ id = "fluid", kws = {
"pipe", "pump", "tank", "spout", "hose", "drain", "fluid", "valve", "bucket", "steam", "boiler", "blaze_cake",
"管", "泵", "储罐", "流体", "注液", "阀", "桶", "锅炉", "水", "熔岩", "液"
}},
{ id = "logistics", kws = {
"funnel", "tunnel", "chute", "vault", "chest", "barrel", "packager", "frogport", "chain_conveyor", "conveyor",
"depot", "belt", "package", "toolbox", "mailbox", "stock", "crate", "hopper",
"漏斗", "隧道", "溜槽", "保险库", "箱", "木桶", "打包", "蛙港", "传送带", "置物台", "邮筒", "物流", "仓储"
}},
{ id = "redstone", kws = {
"redstone", "electron", "tube", "link", "display", "nixie", "pulse", "repeater", "comparator", "sensor",
"observer", "switch", "lever", "button", "torch", "circuit", "chip", "board", "cpu", "computer", "monitor",
"modem", "speaker", "clock", "contact", "detector", "controller",
"红石", "电子", "链接", "显示", "辉光", "脉冲", "中继", "比较", "传感", "开关", "电路", "芯片", "电脑", "调制解调"
}},
{ id = "kinetic", kws = {
"cogwheel", "shaft", "gear", "gearbox", "clutch", "encased", "press", "mixer", "basin", "saw", "drill",
"deployer", "crafter", "crushing", "millstone", "wheel", "windmill", "fan", "motor", "flywheel", "bearing",
"piston", "gantry", "pulley", "harvester", "plough", "sail", "turbine", "engine", "propeller", "speed", "stress",
"齿轮", "传动", "轴", "压板", "搅拌", "工作盆", "动力", "锯", "钻", "机械手", "合成器", "粉碎", "石磨", "水车", "风车", "鼓风", "马达", "飞轮", "轴承", "引擎", "螺旋桨"
}},
{ id = "parts", kws = {
"sheet", "plate", "ingot", "nugget", "rod", "wire", "alloy", "brass", "andesite_alloy", "zinc", "copper",
"iron", "gold", "steel", "mechanism", "casing", "dust", "crushed", "powder", "raw_", "coal", "coke", "quartz",
"rose_quartz", "dough", "pulp", "rubber", "plastic", "silicon", "fiber", "string", "leather",
"板", "锭", "粒", "杆", "丝", "合金", "黄铜", "安山", "锌", "铜", "铁", "金", "钢", "构件", "机壳", "粉", "粗", "石英", "面团", "橡胶", "塑料", "硅"
}},
}
function FN.getRecipePurpose(rec)
if not rec then return "build" end
if rec._purpose then return rec._purpose end
local hay = (tostring(rec.output or "") .. " " .. tostring(rec.name or "") .. " " .. tostring(recLabel(rec) or "")):lower()
for _, rule in ipairs(PURPOSE_RULES) do
for _, kw in ipairs(rule.kws) do
if hay:find(kw, 1, true) then
rec._purpose = rule.id
return rule.id
end
end
end
if rec.kind == "spout" then rec._purpose = "fluid"; return "fluid" end
if rec.kind == "press" or rec.kind == "crush" or rec.kind == "smelt" or rec.kind == "wash" then
rec._purpose = "parts"; return "parts"
end
rec._purpose = "build"
return "build"
end
local CUSTOM_REC_FILE = "/factory_custom_recipes.cfg"
uiState.customRecipes = uiState.customRecipes or {}
function FN.rebuildRecipeIndexes()
RECIPE_BY_OUTPUT = {}
RECIPES_BY_OUTPUT = {}
RECIPE_BY_NAME = {}
for i, r in ipairs(RECIPES) do
if r then
r._idx = i
if r.name and r.name ~= "" then
RECIPE_BY_NAME[r.name] = r
end
if r.output then
local cur = RECIPE_BY_OUTPUT[r.output]
if not cur or (FN.isUnpackRecipe and FN.isUnpackRecipe(cur) and not FN.isUnpackRecipe(r)) then
RECIPE_BY_OUTPUT[r.output] = r
end
RECIPES_BY_OUTPUT[r.output] = RECIPES_BY_OUTPUT[r.output] or {}
table.insert(RECIPES_BY_OUTPUT[r.output], r)
end
end
end
uiState.padMapDirty = true
if FN.applyPrefRecipes then pcall(FN.applyPrefRecipes) end
FN.invalidateRecipeViewCache()
end
function FN.saveCustomRecipes()
if role ~= "host" then return true end
local okW, errW = saveCfgData(CUSTOM_REC_FILE, uiState.customRecipes or {})
if not okW and FN.setToast then
FN.setToast(tr("Save recipe failed: ", "配方保存失败(请插软盘): ") .. tostring(errW or ""), 4.0, "err")
end
return okW
end
local function bucketToFluidSpec(itemId, count)
if type(itemId) ~= "string" then return nil, nil end
if itemId == "minecraft:lava_bucket" then return "minecraft:lava", 1000 * (count or 1) end
if itemId == "minecraft:water_bucket" then return "minecraft:water", 1000 * (count or 1) end
if itemId == "minecraft:milk_bucket" then return "minecraft:milk", 1000 * (count or 1) end
local modNs, fBase = itemId:match("^([^:]+):(.+)_bucket$")
if modNs and fBase and fBase ~= "" then
return modNs .. ":" .. fBase, 1000 * (count or 1)
end
if FLUID_IDS and FLUID_IDS[itemId] then
local amt = tonumber(count) or 1000
return itemId, (amt <= 16) and (amt * 1000) or amt
end
return nil, nil
end
local function applyCustomRecipeEntry(cr, origName)
if not cr or not cr.name or not cr.output then return nil end
if cr.kind == "sequence" and (type(cr.steps) ~= "table" or #cr.steps == 0) then
return nil
end
if cr.kind == "deploy" and (not cr.base or not cr.held) and type(cr.inputs) == "table" and #cr.inputs > 0 then
cr.base = cr.base or (cr.inputs[1] and cr.inputs[1][1])
cr.held = cr.held or (cr.inputs[2] and cr.inputs[2][1]) or cr.base
end
cr._custom = true
cr._purpose = nil
cr._searchHay = nil
if origName and origName ~= "" then
for i, r in ipairs(RECIPES) do
if r and r.name == origName then
cr._idx = i
RECIPES[i] = cr
return i
end
end
end
for i, r in ipairs(RECIPES) do
if r and r.name == cr.name then
cr._idx = i
RECIPES[i] = cr
return i
end
end
table.insert(RECIPES, cr)
cr._idx = #RECIPES
return #RECIPES
end
function FN.loadCustomRecipes()
if role ~= "host" then return end
local data = loadCfgData(CUSTOM_REC_FILE)
if type(data) == "table" then
local cleaned = {}
for _, cr in ipairs(data) do
if applyCustomRecipeEntry(cr) then
table.insert(cleaned, cr)
end
end
uiState.customRecipes = cleaned
FN.rebuildRecipeIndexes()
end
end
function FN.syncEditorGridInputs(ed)
if not ed then return end
ed.grid = ed.grid or {{},{},{},{},{}}
ed.palette = ed.palette or {}
local seenP = {}
for _, id in ipairs(ed.palette) do seenP[id] = true end
local counts, order = {}, {}
for r = 1, 5 do
local row = ed.grid[r]
if type(row) == "table" then
for c = 1, 5 do
local id = row[c]
if id and id ~= "" then
if not counts[id] then counts[id] = 0; table.insert(order, id) end
counts[id] = counts[id] + 1
if not seenP[id] then seenP[id] = true; table.insert(ed.palette, id) end
end
end
end
end
ed.inputs = {}
for _, id in ipairs(order) do table.insert(ed.inputs, { id, counts[id] }) end
end
function FN.scanCrafterForEditor(ed)
if not ed then return false end
local st = STATIONS and STATIONS.craft
if not st or type(st.grid) ~= "table" then
FN.setToast(tr("No 5x5 Crafter connected!", "未检测到 5x5 动力合成器"), 3.0, "err")
return false
end
ed.grid = {{},{},{},{},{}}
local found = 0
for r = 1, 5 do
local row = st.grid[r]
if type(row) == "table" then
for c = 1, 5 do
local cell = row[c]
if cell and cell.wrap then
local ok, list = pcall(cell.wrap.list)
if ok and type(list) == "table" then
for _, item in pairs(list) do
if item and item.name and (item.count or 0) > 0 then
ed.grid[r][c] = item.name
found = found + 1
break
end
end
end
end
end
end
end
if found == 0 then
FN.setToast(tr("5x5 Crafter is empty!", "动力合成器里是空的，请先摆好原料再点扫台"), 3.0, "warn")
return false
end
FN.syncEditorGridInputs(ed)
if not ed.brush and ed.palette and ed.palette[1] then ed.brush = ed.palette[1] end
if (not ed.output or ed.output == "") and st.outWrap then
local okO, listO = pcall(st.outWrap.list)
if okO and type(listO) == "table" then
for _, item in pairs(listO) do
if item and item.name and (item.count or 0) > 0 then
ed.output = item.name
ed.outCount = item.count
if not ed.origName or ed.origName == "" then ed.name = FN.itemDisplayName(ed.output) end
break
end
end
end
end
ed.picking = nil
FN.setToast(string.format(tr("Scanned 5x5: %d slots", "已扫入 5x5 摆位: 共 %d 格"), found), 2.6, "ok")
return true
end
function FN.upsertCustomRecipe(recData, origName)
if not recData or not recData.output or recData.output == "" then
FN.setToast(tr("Select an output item first", "请先选择成品物品"), 2.5, "warn")
return false
end
local cleanName = (recData.name and recData.name ~= "") and recData.name or FN.itemDisplayName(recData.output)
local entry = {
name = cleanName,
kind = recData.kind or "craft",
output = recData.output,
outCount = math.max(1, math.floor(tonumber(recData.outCount) or 1)),
inputs = {},
heat = (recData.heat and recData.heat ~= "none" and recData.heat ~= "") and recData.heat or nil,
_custom = true,
}
if type(recData.fluids) == "table" and #recData.fluids > 0 then
local fCopy = {}
for _, fl in ipairs(recData.fluids) do
if type(fl) == "table" and fl[1] and (tonumber(fl[2]) or 0) > 0 then
table.insert(fCopy, { fl[1], math.max(1, math.floor(tonumber(fl[2]) or 100)) })
end
end
if #fCopy > 0 then entry.fluids = fCopy end
end
if entry.kind == "sequence" then
if type(recData.steps) == "table" and #recData.steps > 0 then
entry.base = recData.base or (recData.inputs and recData.inputs[1] and recData.inputs[1][1])
entry.steps = recData.steps
entry.loops = math.max(1, math.floor(tonumber(recData.loops) or 1))
else
FN.setToast(tr("Sequenced assembly needs steps; pick another machine", "序列装配暂不支持空建，请选择其他加工机器"), 3.0, "warn")
return false
end
elseif entry.kind == "craft" then
local gList, counts, order = {}, {}, {}
if type(recData.grid) == "table" then
for r = 1, 5 do
local row = recData.grid[r]
if type(row) == "table" then
for c = 1, 5 do
local id = row[c]
if id and id ~= "" then
table.insert(gList, { row = r, col = c, item = id })
if not counts[id] then counts[id] = 0; table.insert(order, id) end
counts[id] = counts[id] + 1
end
end
end
end
end
if #gList == 0 then
FN.setToast(tr("Place items on 5x5 grid first!", "动力合成请先在右侧 5x5 格子摆好原料（或点扫台）"), 3.0, "warn")
return false
end
entry.grid = gList
for _, id in ipairs(order) do table.insert(entry.inputs, { id, counts[id] }) end
else
if not recData.inputs or #recData.inputs == 0 then
FN.setToast(tr("Add at least 1 ingredient", "请至少添加 1 种原料"), 2.5, "warn")
return false
end
for _, inp in ipairs(recData.inputs) do
if inp[1] and inp[1] ~= "" and (tonumber(inp[2]) or 0) > 0 then
local q = math.max(1, math.floor(tonumber(inp[2]) or 1))
if entry.kind == "spout" or entry.kind == "mix" or entry.kind == "compact" then
local fId, fMb = bucketToFluidSpec(inp[1], q)
if fId and (entry.kind == "spout" or (FLUID_IDS and FLUID_IDS[inp[1]])) then
entry.fluids = entry.fluids or {}
table.insert(entry.fluids, { fId, fMb })
else
table.insert(entry.inputs, { inp[1], q })
end
else
table.insert(entry.inputs, { inp[1], q })
end
end
end
if entry.kind == "deploy" then
if #entry.inputs >= 2 then
entry.base = entry.inputs[1][1]
entry.held = entry.inputs[2][1]
entry.inputs = { { entry.base, 1 }, { entry.held, 1 } }
elseif #entry.inputs == 1 and (entry.inputs[1][2] or 1) >= 2 then
entry.base = entry.inputs[1][1]
entry.held = entry.inputs[1][1]
entry.inputs = { { entry.base, 1 }, { entry.held, 1 } }
elseif recData.base and recData.held then
entry.base = recData.base
entry.held = recData.held
entry.inputs = { { entry.base, 1 }, { entry.held, 1 } }
else
FN.setToast(tr("Deployer needs 2 items: 1st=Base, 2nd=Held", "机械手需2项原料：第1项底板，第2项手持物"), 3.2, "warn")
return false
end
elseif entry.kind == "spout" then
if #entry.inputs == 0 then
FN.setToast(tr("Spout needs 1 base item", "注液器配方需保留 1 项底板物品"), 3.0, "warn")
return false
end
if not entry.fluids or #entry.fluids == 0 then
FN.setToast(tr("Spout needs a fluid (add fluid bucket to convert)", "注液器需液体原料（可添加对应流体桶自动识别）"), 3.2, "warn")
return false
end
elseif #entry.inputs == 0 and (not entry.fluids or #entry.fluids == 0) then
FN.setToast(tr("Add at least 1 ingredient", "请至少添加 1 种原料"), 2.5, "warn")
return false
end
end
uiState.customRecipes = uiState.customRecipes or {}
local replaced = false
for i, cr in ipairs(uiState.customRecipes) do
if cr and (cr.name == cleanName or (origName and cr.name == origName)) then
uiState.customRecipes[i] = entry
replaced = true
break
end
end
if not replaced then
table.insert(uiState.customRecipes, entry)
end
local recIdx = applyCustomRecipeEntry(entry, origName)
FN.saveCustomRecipes()
FN.rebuildRecipeIndexes()
if recIdx then uiState.selectedIdx = recIdx end
FN.setToast(tr("Saved recipe: ", "已保存配方: ") .. cleanName, 2.5, "ok")
return true
end
function FN.deleteCustomRecipe(recName)
if not recName or recName == "" then return false end
local removed = false
for i = #(uiState.customRecipes or {}), 1, -1 do
if uiState.customRecipes[i] and uiState.customRecipes[i].name == recName then
table.remove(uiState.customRecipes, i)
removed = true
end
end
for i = #RECIPES, 1, -1 do
if RECIPES[i] and RECIPES[i].name == recName and RECIPES[i]._custom then
table.remove(RECIPES, i)
for ci = #(uiState.cart or {}), 1, -1 do
local cItem = uiState.cart[ci]
if cItem.recIdx == i then
table.remove(uiState.cart, ci)
elseif cItem.recIdx and cItem.recIdx > i then
cItem.recIdx = cItem.recIdx - 1
end
end
removed = true
end
end
if removed then
FN.saveCustomRecipes()
FN.rebuildRecipeIndexes()
uiState.selectedIdx = math.max(1, math.min(uiState.selectedIdx or 1, #RECIPES))
FN.setToast(tr("Deleted custom recipe", "已删除自定义配方"), 2.2, "warn")
end
return removed
end
function FN.scanChestForEditor(ed)
if not ed then return false end
local function readChest(chestObj, cfgName)
local wrap = chestObj and chestObj.wrap or nil
if (not wrap) and cfgName and cfgName ~= "" and FN.wrapOpt then
wrap = FN.wrapOpt(cfgName)
if chestObj then
chestObj.name = cfgName
chestObj.wrap = wrap
end
end
if not wrap then return false, nil end
local ok, res = pcall(wrap.list)
if (not ok or type(res) ~= "table") and cfgName and cfgName ~= "" and FN.wrapOpt then
wrap = FN.wrapOpt(cfgName)
if chestObj then chestObj.wrap = wrap end
if wrap then ok, res = pcall(wrap.list) end
end
if ok and type(res) == "table" then return true, res end
return false, nil
end
local anyConnected = false
local list = nil
local targets = {
{ obj = outputChest, name = CONFIG and CONFIG.OUTPUT_CHEST or "" },
{ obj = inputChest, name = CONFIG and CONFIG.INPUT_CHEST or "" },
}
for _, t in ipairs(targets) do
local ok, res = readChest(t.obj, t.name)
if ok then
anyConnected = true
if next(res) ~= nil then
list = res
break
end
end
end
if not anyConnected then
FN.setToast(tr("No OUTPUT_CHEST connected!", "未检测到出货箱，请检查 OUTPUT_CHEST 配置"), 3.2, "err")
return false
end
if not list then
local cname = (CONFIG and CONFIG.OUTPUT_CHEST and CONFIG.OUTPUT_CHEST ~= "") and CONFIG.OUTPUT_CHEST or "OUTPUT_CHEST"
FN.setToast(string.format(tr("Chest empty (%s): slot1=out, slot2+=in", "箱子为空(%s)：第1格放成品、后面放原料"), cname), 3.2, "warn")
return false
end
local slots = {}
for slot, item in pairs(list) do
if item and item.name and (item.count or 0) > 0 then
table.insert(slots, { slot = slot, id = item.name, count = item.count })
end
end
table.sort(slots, function(a, b) return a.slot < b.slot end)
if #slots == 0 then return false end
ed.output = slots[1].id
ed.outCount = slots[1].count
ed.picking = nil
if not ed.origName or ed.origName == "" then
ed.name = FN.itemDisplayName(ed.output)
end
if #slots >= 2 then
local merged, order = {}, {}
for i = 2, #slots do
local it = slots[i]
if not merged[it.id] then
merged[it.id] = 0
table.insert(order, it.id)
end
merged[it.id] = merged[it.id] + it.count
end
ed.inputs = {}
ed.palette = ed.palette or {}
local seenP = {}
for _, pid in ipairs(ed.palette) do seenP[pid] = true end
for _, id in ipairs(order) do
table.insert(ed.inputs, { id, merged[id] })
if not seenP[id] then seenP[id] = true; table.insert(ed.palette, id) end
end
if ed.kind == "craft" and ed.palette[1] and (not ed.brush or ed.brush == "__ERASE__") then
ed.brush = ed.palette[1]
end
end
FN.setToast(string.format(tr("Scanned: %s x%d (%d inputs)", "已扫入: %s x%d (%d 种原料)"), FN.itemDisplayName(ed.output), ed.outCount or 1, #(ed.inputs or {})), 2.5, "ok")
return true
end
FN.loadCustomRecipes()
function FN.saveCustomKits()
if role ~= "host" or not CONFIG.KITS_SAVE_FILE then return end
saveCfgData(CONFIG.KITS_SAVE_FILE, uiState.customKits)
end
function FN.loadCustomKits()
if role ~= "host" or not CONFIG.KITS_SAVE_FILE then return end
local data = loadCfgData(CONFIG.KITS_SAVE_FILE)
if type(data) == "table" then uiState.customKits = data end
end
FN.loadCustomKits()
function FN.saveCustomAlerts()
if role ~= "host" or not CONFIG.ALERTS_SAVE_FILE then return end
saveCfgData(CONFIG.ALERTS_SAVE_FILE, uiState.customAlerts)
end
function FN.loadCustomAlerts()
if role ~= "host" or not CONFIG.ALERTS_SAVE_FILE then return end
local data = loadCfgData(CONFIG.ALERTS_SAVE_FILE)
if type(data) == "table" then uiState.customAlerts = data end
end
FN.loadCustomAlerts()
function FN.saveJobHistory()
if role ~= "host" or not CONFIG.HISTORY_SAVE_FILE then return end
saveCfgData(CONFIG.HISTORY_SAVE_FILE, uiState.jobHistory)
end
function FN.loadJobHistory()
if role ~= "host" or not CONFIG.HISTORY_SAVE_FILE then return end
local data = loadCfgData(CONFIG.HISTORY_SAVE_FILE)
if type(data) == "table" then uiState.jobHistory = data end
end
FN.loadJobHistory()
local CRAFT_FREQ_FILE = "/factory_craft_freq.cfg"
function FN.saveCraftFreq()
if role ~= "host" then return end
saveCfgData(CRAFT_FREQ_FILE, uiState.craftFreq or {})
end
function FN.loadCraftFreq()
uiState.craftFreq = uiState.craftFreq or {}
if role ~= "host" then return end
local data = loadCfgData(CRAFT_FREQ_FILE)
local loaded = false
if type(data) == "table" then
uiState.craftFreq = data
loaded = true
end
if not loaded and type(uiState.jobHistory) == "table" and #uiState.jobHistory > 0 then
for _, h in ipairs(uiState.jobHistory) do
if type(h) == "table" and type(h.name) == "string" and h.name ~= "" and h.name ~= "-" then
local w = (h.src == "auto") and 1 or 2
uiState.craftFreq[h.name] = (uiState.craftFreq[h.name] or 0) + w
local r = RECIPE_BY_NAME and RECIPE_BY_NAME[h.name]
if r and r.output and r.output ~= "" then
local ok = "out:" .. r.output
uiState.craftFreq[ok] = (uiState.craftFreq[ok] or 0) + w
end
end
end
FN.saveCraftFreq()
end
end
function FN.getRecipeCraftFreq(rec)
if not rec or type(uiState.craftFreq) ~= "table" then return 0 end
local c1 = (rec.output and rec.output ~= "") and (uiState.craftFreq["out:" .. rec.output] or 0) or 0
local c2 = rec.name and (uiState.craftFreq[rec.name] or 0) or 0
return math.max(c1, c2)
end
function FN.recordCraftFreq(recOrName, delta)
if role ~= "host" or not recOrName then return end
local rec = (type(recOrName) == "table") and recOrName or (RECIPE_BY_NAME and RECIPE_BY_NAME[recOrName])
local inc = math.max(1, math.floor(tonumber(delta) or 1))
uiState.craftFreq = uiState.craftFreq or {}
if rec then
if rec.name and rec.name ~= "" then
uiState.craftFreq[rec.name] = (uiState.craftFreq[rec.name] or 0) + inc
end
if rec.output and rec.output ~= "" then
local ok = "out:" .. rec.output
uiState.craftFreq[ok] = (uiState.craftFreq[ok] or 0) + inc
end
elseif type(recOrName) == "string" and recOrName ~= "" then
uiState.craftFreq[recOrName] = (uiState.craftFreq[recOrName] or 0) + inc
end
FN.invalidateRecipeViewCache()
FN.saveCraftFreq()
end
FN.loadCraftFreq()
function FN.applySmartDefaultRecipeTab()
if (uiState.recipeModFilter or "fav") ~= "fav" then return end
local hasFav = false
for _, rec in ipairs(RECIPES or {}) do
if FN.isRecipeFav(rec) and FN.isRecipeVisible(rec, true) then
hasFav = true
break
end
end
if not hasFav then
local hasRecent = false
for _, rName in ipairs(uiState.recentRecipes or {}) do
local r = RECIPE_BY_NAME and RECIPE_BY_NAME[rName]
if r and FN.isRecipeVisible(r, true) then
hasRecent = true
break
end
end
uiState.recipeModFilter = hasRecent and "recent" or "all"
end
end
function FN.recordJobHistory(srcKind, recName, qty, elapsedSec, result)
if role ~= "host" then return end
local dayNum = os.day and os.day() or 1
local tVal = os.time and os.time() or 0
local hh = math.floor(tVal) % 24
local mm = math.floor((tVal - math.floor(tVal)) * 60) % 60
local entry = {
time = string.format("D%d %02d:%02d", dayNum, hh, mm),
src = srcKind or "manual",
name = tostring(recName or "-"),
qty = math.max(0, math.floor(tonumber(qty) or 0)),
elapsed = math.max(0, math.floor(tonumber(elapsedSec) or 0)),
result = result or "ok"
}
table.insert(uiState.jobHistory, 1, entry)
while #uiState.jobHistory > 25 do
table.remove(uiState.jobHistory)
end
FN.saveJobHistory()
if recName and recName ~= "-" then
FN.recordCraftFreq(recName, (srcKind == "auto") and 1 or 2)
end
end
function FN.getEffectiveAlerts()
local map = {}
if type(CONFIG.STOCK_ALERTS) == "table" then
for id, minQ in pairs(CONFIG.STOCK_ALERTS) do
if type(minQ) == "number" and minQ > 0 then map[id] = minQ end
end
end
for id, minQ in pairs(uiState.customAlerts or {}) do
if type(minQ) == "number" then
if minQ > 0 then map[id] = minQ else map[id] = nil end
end
end
return map
end
function FN.toggleItemAlert(itemId, qty)
if not itemId or itemId == "" then return false, "" end
local eff = FN.getEffectiveAlerts()
local target = math.max(1, tonumber(qty) or 64)
if eff[itemId] then
if eff[itemId] == target then
if type(CONFIG.STOCK_ALERTS) == "table" and CONFIG.STOCK_ALERTS[itemId] then
uiState.customAlerts[itemId] = 0
else
uiState.customAlerts[itemId] = nil
end
FN.saveCustomAlerts()
return false, tr("Alert Off: ", "已取消警戒: ") .. FN.itemDisplayName(itemId)
else
uiState.customAlerts[itemId] = target
FN.saveCustomAlerts()
return true, string.format("%s %s < %d", tr("Alert:", "更新警戒:"), FN.itemDisplayName(itemId), target)
end
else
uiState.customAlerts[itemId] = target
FN.saveCustomAlerts()
return true, string.format("%s %s < %d", tr("Alert:", "已设警戒:"), FN.itemDisplayName(itemId), target)
end
end
function FN.isPureAscii(s)
if type(s) ~= "string" then return true end
for i = 1, #s do
if s:byte(i) > 127 then return false end
end
return true
end
function kitDisplayName(k, idx)
if not k then return "Kit" end
if CONFIG.ENABLE_CN_UI then return k.name or k.en or ("Kit #" .. tostring(idx or 1)) end
if k.en and k.en ~= "" then return k.en end
if k.name and FN.isPureAscii(k.name) then return k.name end
return "Kit #" .. tostring(idx or 1)
end
function FN.getAllKits()
local list = {}
if type(CONFIG.LOADOUT_PRESETS) == "table" then
for _, k in ipairs(CONFIG.LOADOUT_PRESETS) do
if type(k) == "table" and k.name and type(k.items) == "table" then
table.insert(list, { name = k.name, en = k.en, items = k.items, custom = false })
end
end
end
for idx, k in ipairs(uiState.customKits) do
if type(k) == "table" and k.name and type(k.items) == "table" then
table.insert(list, { name = k.name, en = k.en, items = k.items, custom = true, customIdx = idx })
end
end
return list
end
function FN.toggleFavorite(recName)
if not recName or recName == "" then return end
uiState.favRecipes = uiState.favRecipes or {}
local targetRec = nil
for _, r in ipairs(RECIPES or {}) do
if r and r.name == recName then targetRec = r; break end
end
local outKey = (targetRec and targetRec.output) and ("out:" .. targetRec.output) or nil
local currentlyFav = (uiState.favRecipes[recName] == true) or (outKey and uiState.favRecipes[outKey] == true)
if currentlyFav then
uiState.favRecipes[recName] = nil
if outKey then uiState.favRecipes[outKey] = nil end
if targetRec and targetRec.output and RECIPES_BY_OUTPUT and RECIPES_BY_OUTPUT[targetRec.output] then
for _, r in ipairs(RECIPES_BY_OUTPUT[targetRec.output]) do
if r and r.name then uiState.favRecipes[r.name] = nil end
end
end
FN.setToast(tr("Unpinned: ", "已取消置顶: ") .. recLabel(recName), 2, "warn")
else
uiState.favRecipes[recName] = true
if outKey then uiState.favRecipes[outKey] = true end
FN.setToast(tr("Pinned: ", "★ 已置顶: ") .. recLabel(recName), 2, "ok")
end
FN.saveFavs()
end
function shortName(id)
if not id then return "?" end
local s = id:match(":(.+)$") or id
return s:gsub("_", " ")
end
function getCnName(engName)
return CN_NAMES[engName] or engName or "-"
end
RUN_DRAW_INTERVAL = 0.22
VAULT_RUN_HEARTBEAT = 2.0
lastRunDrawAt = 0
lastVaultDrawAt = 0
runDrawPending = false
function FN.markVaultDirty()
uiState.vaultDirty = true
end
function FN.setToast(msg, dur, level)
uiState.toast = msg or ""
uiState.toastUntil = os.clock() + (dur or 2.5)
uiState.toastLevel = level or "ok"
uiState.vaultDirty = true
feedbackTimer = os.startTimer((dur or 2.5) + 0.15)
end
function FN.redrawVaultImmediate()
if not renderTo or not renderVault then return end
if vaultMonitor then
renderTo("vaultMon", vaultMonitor, renderVault, true)
uiState.vaultDirty = false
lastVaultDrawAt = os.clock()
end
if uiState.mode == "vault" then
renderTo("term", term, renderVault)
if monitor then renderTo("monitor", monitor, renderVault) end
elseif uiState.mode == "run" and uiState.runDockMode ~= false and uiState.runSubMode == "vault" and FN.drawUI then
FN.drawUI(false, true)
end
end
function FN.setVaultFeedback(kind, state, text, dur)
local d = dur or 2.5
uiState.vaultFeedback = {
kind = kind,
state = state,
text = text,
untilTime = os.clock() + d
}
if state ~= "busy" then
feedbackTimer = os.startTimer(d + 0.15)
end
FN.redrawVaultImmediate()
end
local FACTORY_LOG_FILE = "/factory_logs.dat"
MAX_FACTORY_LOGS = 240
function FN.saveFactoryLogs()
if role ~= "host" then return end
saveCfgData(FACTORY_LOG_FILE, uiState.factoryLogs or {})
end
function FN.loadFactoryLogs()
uiState.factoryLogs = uiState.factoryLogs or {}
if role ~= "host" then return end
local data = loadCfgData(FACTORY_LOG_FILE)
if type(data) == "table" then
uiState.factoryLogs = data
end
end
function FN.recordFactoryLog(tag, msg, level)
if not msg or msg == "" then return end
uiState.factoryLogs = uiState.factoryLogs or {}
local first = uiState.factoryLogs[1]
if first and first.msg == msg and first.tag == tag then return end
local dNum = os.day and os.day() or 1
local tStr = textutils.formatTime(os.time(), true)
table.insert(uiState.factoryLogs, 1, {
d = dNum,
t = tStr,
tag = tag or "工厂",
msg = tostring(msg),
level = level or "info",
})
while #uiState.factoryLogs > MAX_FACTORY_LOGS do
table.remove(uiState.factoryLogs)
end
FN.saveFactoryLogs()
end
function FN.pushLog(msg)
if not msg or msg == "" then return end
if uiState.logs[1] and uiState.logs[1].msg == msg then return end
local elapsed = math.max(0, math.floor(os.clock() - (uiState.runStartTime or 0)))
local ts = string.format("%02d:%02d", math.floor(elapsed / 60), elapsed % 60)
table.insert(uiState.logs, 1, { ts = ts, msg = msg })
if #uiState.logs > 6 then
table.remove(uiState.logs)
end
FN.recordFactoryLog("生产", msg, "info")
end
function FN.hasOutputChest()
if role == "remote" then return uiState.remoteHasChest end
return outputChest.wrap ~= nil and outputChest.name ~= nil and outputChest.name ~= ""
end
function FN.getStorageCount()
if role == "remote" then return uiState.remoteStorages end
return #STORAGES
end
function FN.getTankCount()
if role == "remote" then return uiState.remoteTanks end
return #TANKS
end
function getActiveDestLabel()
if uiState.autoActive then
return tr("STORAGE", "主仓库")
end
if uiState.outputDest == "chest" and FN.hasOutputChest() then
return tr("CHEST", "出货箱")
end
return tr("STORAGE", "主仓库")
end
function FN.getCartQtyForRecipe(recIdx)
local rec = RECIPES[recIdx]
local outId = (rec and rec.output and rec.output ~= "") and rec.output or nil
local sum = 0
for _, item in ipairs(uiState.cart) do
if item.recIdx == recIdx then
sum = sum + (item.qty or 0)
elseif outId and item.recIdx and RECIPES[item.recIdx] and RECIPES[item.recIdx].output == outId then
sum = sum + (item.qty or 0)
end
end
return sum
end
function FN.getCartTotals()
local orders = #uiState.cart
local pcs = 0
for _, item in ipairs(uiState.cart) do
pcs = pcs + (item.qty or 0)
end
return orders, pcs
end
local function resolveRecIdx(rec)
if not rec then return nil end
if rec._idx and RECIPES[rec._idx] == rec then
return rec._idx
end
for i, r in ipairs(RECIPES) do
if r == rec then
rec._idx = i
return i
end
end
return nil
end
function FN.findRecipeIdxByOutput(itemId)
if not itemId or itemId == "" then return nil, nil end
local alts = RECIPES_BY_OUTPUT[itemId]
if type(alts) ~= "table" or #alts == 0 then
if role == "remote" then
local fallbackIdx, fallbackRec = nil, nil
for i, rec in ipairs(RECIPES) do
if rec.output == itemId then
if getMissingStation(rec) == nil then return i, rec end
if not fallbackIdx then fallbackIdx, fallbackRec = i, rec end
end
end
return fallbackIdx, fallbackRec
end
return nil, nil
end
local pref = RECIPE_BY_OUTPUT[itemId]
local userPinned = (type(uiState.prefRecipes) == "table" and uiState.prefRecipes[itemId] ~= nil)
if pref and (userPinned or getMissingStation(pref) == nil) then
local idx = resolveRecIdx(pref)
if idx then return idx, pref end
end
local anyAvailRec = nil
for _, rec in ipairs(alts) do
if getMissingStation(rec) == nil then
if not (FN.isUnpackRecipe and FN.isUnpackRecipe(rec)) then
local idx = resolveRecIdx(rec)
if idx then return idx, rec end
elseif not anyAvailRec then
anyAvailRec = rec
end
end
end
if anyAvailRec then
local idx = resolveRecIdx(anyAvailRec)
if idx then return idx, anyAvailRec end
end
local fb = pref or alts[1]
if fb then
local idx = resolveRecIdx(fb)
if idx then return idx, fb end
end
return nil, nil
end
local BASE_RAW_FLUIDS = {
["minecraft:water"] = true,
["minecraft:lava"] = true,
["minecraft:milk"] = true,
}
function FN.getSubRecipe(outputId)
if not outputId or outputId == "" then return nil end
local userPinned = (type(uiState.prefRecipes) == "table" and uiState.prefRecipes[outputId] ~= nil)
if not userPinned then
local noAuto = CONFIG and CONFIG.NO_AUTOCRAFT_FLUIDS
if (type(noAuto) == "table" and noAuto[outputId]) or BASE_RAW_FLUIDS[outputId] then
return nil
end
end
local alts = RECIPES_BY_OUTPUT[outputId]
if type(alts) ~= "table" or #alts == 0 then return nil end
local pref = RECIPE_BY_OUTPUT[outputId]
if pref and getMissingStation(pref) == nil then
if userPinned or not (FN.isUnpackRecipe and FN.isUnpackRecipe(pref)) then
return pref
end
end
for _, rec in ipairs(alts) do
if getMissingStation(rec) == nil and not (FN.isUnpackRecipe and FN.isUnpackRecipe(rec)) then
return rec
end
end
return nil
end
function FN.addToCart(recIdx, qty)
local rec = RECIPES[recIdx]
if not rec then return false, tr("Invalid recipe", "无效配方") end
if getMissingStation(rec) then
return false, tr("Missing ", "缺少工位 ") .. getMissingStation(rec)
end
local addQty = (qty and qty > 0) and qty or (CONFIG.DEFAULT_TARGET or 16)
for _, item in ipairs(uiState.cart) do
if item.recIdx == recIdx then
item.qty = item.qty + addQty
return true, string.format("+%d %s (%d)", addQty, recLabel(rec), item.qty)
end
end
table.insert(uiState.cart, { recIdx = recIdx, qty = addQty })
return true, string.format("%s %s x%d", tr("Added", "已加购"), recLabel(rec), addQty)
end
function FN.addAutoRule(recIdx, minQty)
local rec = RECIPES[recIdx]
if not rec then return false, tr("Invalid recipe", "无效配方") end
local minStock = (minQty and minQty > 0) and minQty or (CONFIG.DEFAULT_TARGET or 16)
for _, r in ipairs(uiState.autoRules) do
if r.recipeName == rec.name then
r.minStock = minStock
r.enabled = true
FN.saveAutoConfig()
return true, string.format("%s >= %d", recLabel(rec), minStock)
end
end
table.insert(uiState.autoRules, { recipeName = rec.name, minStock = minStock, enabled = true })
FN.saveAutoConfig()
return true, string.format("%s %s >= %d", tr("Auto:", "已设被动:"), recLabel(rec), minStock)
end
function FN.itemDisplayName(id)
if CONFIG.ENABLE_CN_UI and ITEM_CN[id] then return ITEM_CN[id] end
return shortName(id)
end
function FN.fluidDisplayName(id)
if CONFIG.ENABLE_CN_UI and FLUID_CN[id] then return FLUID_CN[id] end
return shortName(id)
end
function FN.storageDisplayLabel(rawName, idx)
local low = (rawName or ""):lower()
local num = rawName:match("_(%d+)$") or tostring(idx)
if CONFIG.ENABLE_CN_UI then
if low:find("vault", 1, true) then return "保险库 #" .. num end
if low:find("barrel", 1, true) then return "木桶 #" .. num end
if low:find("chest", 1, true) then return "箱子 #" .. num end
if low:find("drawer", 1, true) then return "抽屉 #" .. num end
if low:find("crate", 1, true) then return "板条箱 #" .. num end
return "仓库 #" .. num
end
return shortName(rawName)
end
local unpackFn = table.unpack or unpack
function FN.parallelRun(tasks)
if not tasks or #tasks == 0 then return end
local cos, filters, alive = {}, {}, 0
for i, fn in ipairs(tasks) do
local co = coroutine.create(fn)
local ok, param = coroutine.resume(co)
if not ok then
elseif coroutine.status(co) ~= "dead" then
cos[i] = co
filters[i] = param
alive = alive + 1
end
end
if alive == 0 then return end
local saved = {}
while alive > 0 do
local ev = { os.pullEventRaw() }
local evName = ev[1]
if evName == "terminate" then error("Terminated", 0) end
local consumed = false
for i, co in pairs(cos) do
local flt = filters[i]
if flt == nil or flt == evName then
consumed = true
local ok, param = coroutine.resume(co, unpackFn(ev))
if not ok or coroutine.status(co) == "dead" then
cos[i] = nil
filters[i] = nil
alive = alive - 1
else
filters[i] = param
end
end
end
if not consumed or evName == "monitor_touch" or evName == "mouse_click"
or evName == "mouse_scroll" or evName == "key" or evName == "char"
or evName == "modem_message" or evName == "monitor_resize" or evName == "timer" then
if evName ~= "task_complete" then
table.insert(saved, ev)
end
end
end
for _, ev in ipairs(saved) do
os.queueEvent(unpackFn(ev))
end
end
function FN.findStockTicker()
for _, name in ipairs(peripheral.getNames()) do
local pType = peripheral.getType(name) or ""
local low = pType:lower()
if pType == "Create_StockTicker" or low:find("stock_ticker", 1, true) or low:find("stockticker", 1, true) then
local wrap = peripheral.wrap(name)
if wrap and wrap.stock then
return wrap, name
end
end
end
return nil, nil
end
function FN.refreshExpressStock()
local tk, tkName = FN.findStockTicker()
uiState.expTickerName = tkName
if not tk then
uiState.expStock = {}
uiState.expTotal = 0
return false
end
local ok, raw = pcall(tk.stock, true)
if (not ok) or type(raw) ~= "table" then
ok, raw = pcall(tk.stock)
end
if (not ok) or type(raw) ~= "table" then
return false
end
local out = {}
local total = 0
for _, it in ipairs(raw) do
if type(it) == "table" and type(it.name) == "string" and (tonumber(it.count) or 0) > 0 then
local cnt = math.floor(tonumber(it.count) or 0)
total = total + cnt
local disp = FN.itemDisplayName and FN.itemDisplayName(it.name) or nil
if (not disp or disp == it.name) and type(it.displayName) == "string" and it.displayName ~= "" then
disp = it.displayName
end
table.insert(out, {
id = it.name,
name = disp or it.name,
count = cnt,
maxCount = tonumber(it.maxCount) or 64,
nbt = it.nbt
})
end
end
table.sort(out, function(a, b)
if a.count ~= b.count then return a.count > b.count end
return tostring(a.name):lower() < tostring(b.name):lower()
end)
uiState.expStock = out
uiState.expTotal = total
if uiState.expSelIdx > #out then uiState.expSelIdx = math.max(1, #out) end
return true
end
local function paperWidth(s)
s = tostring(s or "")
local w, i = 0, 1
while true do
local b = s:byte(i)
if not b then break end
local step = (b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4))
w = w + 1
i = i + step
end
return w
end
local function paperTrunc(s, maxW)
s = tostring(s or "")
if paperWidth(s) <= maxW then return s end
local out, w, i = {}, 0, 1
while true do
local b = s:byte(i)
if not b then break end
local step = (b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4))
if w + 1 > maxW then break end
table.insert(out, s:sub(i, i + step - 1))
w = w + 1
i = i + step
end
return table.concat(out)
end
local function paperCenter(s, pw)
local w = paperWidth(s)
if w >= pw then return paperTrunc(s, pw) end
return string.rep(" ", math.floor((pw - w) / 2)) .. s
end
local function itemEnName(itemId, fallback)
local raw = tostring(itemId or "")
if raw ~= "" then
local tail = raw:match(":(.+)$") or raw
tail = tail:gsub("_", " "):gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b:lower() end)
return tail
end
return tostring(fallback or "Item")
end
local function clearPrinterPage(pr, pw, ph)
local blank = string.rep(" ", pw or 25)
for y = 1, (ph or 21) do
pcall(pr.setCursorPos, 1, y)
pcall(pr.write, blank)
end
pcall(pr.setCursorPos, 1, 1)
end
local expReceiptSeq = 0
function FN.printExpressReceipt(info, forceManual)
if (not forceManual) and (not uiState.autoPrint) then return false end
local pr = peripheral.find("printer")
if not pr then
if forceManual then
FN.setToast(tr("No CC Printer found", "未检测到 CC 打印机"), 2.5, "err")
end
return false
end
local okPaper, paper = pcall(pr.getPaperLevel)
local okInk, ink = pcall(pr.getInkLevel)
if (not okPaper or (paper or 0) <= 0) or (not okInk or (ink or 0) <= 0) then
FN.setToast(tr("Printer out of paper/ink", "打印机缺纸或染料"), 2.8, "warn")
return false
end
local isEn = (uiState.printLang == "en")
local seqNo = tonumber(info.seq) or (expReceiptSeq + 1)
if seqNo > expReceiptSeq then expReceiptSeq = seqNo end
local tStr = info.time or textutils.formatTime(os.time(), true)
local addr = tostring(info.addr or (isEn and "Site" or "工地"))
local rawSrc = tostring(info.source or (isEn and "Host" or "中控台"))
local src = isEn and ((rawSrc:find("PAD", 1, true) and "PAD Remote") or "Host Console") or rawSrc
local items = info.items or {}
local totalSent = tonumber(info.totalSent or info.sent) or 0
local kitTitle = info.kitName
local okNew, started = pcall(pr.newPage)
if not okNew or not started then
FN.setToast(tr("Printer tray full", "打印机出纸槽已满，请先取走纸张"), 2.8, "warn")
return false
end
local okSz, pw, ph = pcall(pr.getPageSize)
pw = (okSz and tonumber(pw)) or 25
ph = (okSz and tonumber(ph)) or 21
clearPrinterPage(pr, pw, ph)
local sepEq = string.rep("=", pw)
local sepMn = string.rep("-", pw)
local pageIdx = 1
local function setTitle(pIdx)
local ttl = string.format("%s:%s #%03d", isEn and "EXP" or "速递", addr, seqNo)
if pIdx > 1 then ttl = ttl .. " P" .. tostring(pIdx) end
pcall(pr.setPageTitle, paperTrunc(ttl, 30))
end
local lineY = 1
local function putLine(txt)
if lineY > ph then
pcall(pr.endPage)
local okP, stP = pcall(pr.getPaperLevel)
local okI, stI = pcall(pr.getInkLevel)
if not okP or (stP or 0) <= 0 or not okI or (stI or 0) <= 0 then
return false
end
local okN, stN = pcall(pr.newPage)
if not okN or not stN then return false end
clearPrinterPage(pr, pw, ph)
pageIdx = pageIdx + 1
setTitle(pageIdx)
lineY = 1
end
pcall(pr.setCursorPos, 1, lineY)
pcall(pr.write, paperTrunc(tostring(txt or ""), pw))
lineY = lineY + 1
return true
end
setTitle(1)
putLine(sepEq)
putLine(isEn and "  MONET EXPRESS RECEIPT" or "   莫奈工业·速递出库单")
putLine(sepEq)
putLine(string.format("%s%04d  %s", isEn and "NO:#" or "单号:#", seqNo, tStr))
putLine((isEn and "TO: " or "发往: ") .. addr)
putLine((isEn and "BY: " or "来源: ") .. src)
if kitTitle and kitTitle ~= "" then
putLine((isEn and "KIT: " or "套装: ") .. tostring(kitTitle))
end
putLine(sepMn)
putLine(isEn and "ITEMS:" or "物品明细:")
for idx, it in ipairs(items) do
local qStr = "x" .. tostring(it.qty or 0)
local qLen = #qStr
local leftMax = math.max(4, pw - qLen - 1)
local dispItem = isEn and itemEnName(it.id, it.name) or tostring(it.name or it.id or "?")
local nm = paperTrunc(tostring(idx) .. "." .. dispItem, leftMax)
if not putLine(nm) then break end
local curY = lineY - 1
pcall(pr.setCursorPos, math.max(1, pw - qLen + 1), curY)
pcall(pr.write, qStr)
end
putLine(sepMn)
putLine(isEn
and string.format("TOTAL: %d items / %d pcs", #items, totalSent)
or string.format("总计: %d项 / %d件", #items, totalSent))
putLine(isEn and "STATUS: PACKED & SENT" or "状态: 已交付发报机打包")
putLine(sepEq)
pcall(pr.endPage)
if forceManual then
FN.setToast(string.format(tr("Printed #%04d", "已打印小票 #%04d"), seqNo), 2.5, "ok")
end
return true
end
local DAILY_FORTUNES = {
"上上签: 宜扩建产线，忌误拆主轴",
"大吉签: 宜远航试飞，动力满格",
"上吉签: 宜整理大仓，碎格退散",
"中吉签: 宜检修齿轮，应力平稳",
"小吉签: 宜工地速递，百发百中",
"上上签: 宜开新配方，一次出货",
"吉签: 宜听歌摸鱼，产线托管",
"中吉签: 宜勘探矿脉，红石翻倍",
"大吉签: 宜盖新厂房，黄铜生辉",
"小吉签: 宜补流体罐，熔岩长流",
"上吉签: 宜盘点套装，出门不缺",
"上上签: 万事皆宜，莫奈大顺！",
}
local DAILY_FORTUNES_EN = {
"GREAT: Expand lines today!",
"LUCKY: Smooth drone flight",
"GOOD: Tidy vaults, no clutter",
"FAIR: Check gears & stress",
"LUCKY: Express right on time",
"GREAT: New recipe 1st try!",
"CHILL: Play music, auto-run",
"FAIR: Rich redstone ahead",
"GREAT: Brass shines bright",
"GOOD: Refill lava tanks",
"LUCKY: Kits fully stocked",
"GREAT: Monet Works thrives!",
}
function FN.buildMonetDailyPages(doRefresh)
if doRefresh then
FN.refreshVaultIndex()
FN.refreshFluidTelemetry()
end
local isEn = (uiState.printLang == "en")
local pw = 25
local sepEq = string.rep("=", pw)
local sepMn = string.rep("-", pw)
local dayNum = os.day and os.day() or 1
local tStr = textutils.formatTime(os.time(), true)
local kin = uiState.kinetic or {}
local rpmStr = kin.mainRpm and (tostring(math.floor(kin.mainRpm + 0.5)) .. " RPM") or (isEn and "No Speedo" or "未接转速计")
local stPct = math.floor((kin.maxPct or 0) + 0.5)
local stTag = isEn
and (kin.over and "OVER!" or (stPct >= 85 and "HIGH" or "OK"))
or (kin.over and "过载!" or (stPct >= 85 and "偏高" or "正常"))
local vUsed = uiState.vaultUsed or 0
local vTot = math.max(1, uiState.vaultTotal or 0)
local vPct = (uiState.vaultTotal or 0) > 0 and math.min(100, math.floor(vUsed / vTot * 100 + 0.5)) or 0
local _, lowAlerts = FN.getStockAlertLists()
local expCnt = #(uiState.expOrders or {})
local lastExp = uiState.expOrders and uiState.expOrders[1]
local p1 = {
{ text = sepEq },
{ text = paperCenter(isEn and "* MONET DAILY *" or "★ 莫 奈 早 报 ★", pw) },
{ text = paperCenter(isEn and string.format("Day %04d  %s", dayNum, tStr) or string.format("第 %04d 天  %s", dayNum, tStr), pw) },
{ text = sepEq },
{ text = isEn and "[KINETIC & STORAGE]" or "【动力与仓储概览】" },
{ text = (isEn and "Speed:  " or "主轴转速: ") .. rpmStr },
{ text = isEn and string.format("Stress: %d%% (%s)", stPct, stTag) or string.format("应力负载: %d%% (%s)", stPct, stTag) },
{ text = isEn and string.format("Vault:  %d/%d (%d%%)", vUsed, uiState.vaultTotal or 0, vPct) or string.format("仓储占用: %d/%d (%d%%)", vUsed, uiState.vaultTotal or 0, vPct) },
{ text = isEn and string.format("Tanks:  %d | Vaults: %d", #TANKS, #STORAGES) or string.format("流体罐区: %d 罐 | 储物:%d", #TANKS, #STORAGES) },
{ text = sepMn },
{ text = isEn and string.format("[LOW STOCK ALERTS (%d)]", #(lowAlerts or {})) or string.format("【今日缺料预警 (%d项)】", #(lowAlerts or {})) },
}
if not lowAlerts or #lowAlerts == 0 then
table.insert(p1, { text = isEn and "All stock levels nominal!" or "全厂物料充足，产线平稳！" })
else
for i = 1, math.min(4, #lowAlerts) do
local al = lowAlerts[i]
local nm = isEn and itemEnName(al.id, al.name) or tostring(al.name or al.id or "?")
table.insert(p1, {
text = "! " .. nm,
right = string.format("%d/%d", al.have or 0, al.min or 0)
})
end
end
table.insert(p1, { text = sepMn })
table.insert(p1, { text = isEn and "[EXPRESS & JOBS]" or "【速递与工单统计】" })
table.insert(p1, { text = isEn and string.format("Express: %d | Jobs: %d", expCnt, #(uiState.jobHistory or {})) or string.format("速递记录: %d单 | 工单:%d", expCnt, #(uiState.jobHistory or {})) })
if lastExp then
local leNm = isEn and itemEnName(lastExp.items and lastExp.items[1] and lastExp.items[1].id, lastExp.name) or tostring(lastExp.name or "?")
table.insert(p1, { text = (isEn and "Last: " or "最近速递: ") .. leNm .. "->" .. tostring(lastExp.addr or "?") })
end
table.insert(p1, { text = sepEq })
local p2 = {
{ text = sepEq },
{ text = paperCenter(isEn and "MONET DAILY - PG 2" or "莫奈早报 · 副刊", pw) },
{ text = sepEq },
{ text = isEn and "[TOP 8 STORAGE ITEMS]" or "【全仓库存 TOP 8】" },
}
local vList = uiState.vaultItems or {}
if #vList == 0 then
table.insert(p2, { text = isEn and "(Vault empty)" or "(仓库暂无物品)" })
else
for i = 1, math.min(8, #vList) do
local it = vList[i]
local nm = isEn and itemEnName(it.id, it.name) or tostring(it.name or it.id or "?")
table.insert(p2, {
text = string.format("%d.%s", i, nm),
right = "x" .. tostring(it.count or 0)
})
end
end
table.insert(p2, { text = sepMn })
table.insert(p2, { text = isEn and "[FLUID TANKS]" or "【流体罐区速报】" })
local fList = uiState.fluidList or {}
if #fList == 0 then
table.insert(p2, { text = isEn and "(No fluids)" or "(暂无流体数据)" })
else
for i = 1, math.min(3, #fList) do
local fl = fList[i]
local nm = isEn and itemEnName(fl.id, fl.name) or tostring(fl.name or fl.id or "?")
table.insert(p2, {
text = nm,
right = FN.formatMb(fl.amount or 0)
})
end
end
table.insert(p2, { text = sepMn })
local fortIdx = ((dayNum - 1) % #DAILY_FORTUNES) + 1
table.insert(p2, { text = isEn and "[DAILY FORTUNE]" or "【今日工坊签】" })
table.insert(p2, { text = isEn and DAILY_FORTUNES_EN[fortIdx] or DAILY_FORTUNES[fortIdx] })
table.insert(p2, { text = sepEq })
local pages = {
{ title = isEn and string.format("Monet Daily D%d P1", dayNum) or string.format("莫奈早报 D%d 头版", dayNum), rows = p1 },
{ title = isEn and string.format("Monet Daily D%d P2", dayNum) or string.format("莫奈早报 D%d 副刊", dayNum), rows = p2 },
}
return pages
end
function FN.printMonetDaily(forceManual)
local pr = peripheral.find("printer")
if not pr then
if forceManual then FN.setToast(tr("No CC Printer found", "未检测到 CC 打印机"), 2.5, "err") end
return false
end
local okP, pap = pcall(pr.getPaperLevel)
local okI, ink = pcall(pr.getInkLevel)
if (not okP or (pap or 0) <= 0) or (not okI or (ink or 0) <= 0) then
if forceManual then FN.setToast(tr("Printer out of paper/ink", "打印机缺纸或染料"), 2.8, "warn") end
return false
end
local pages = FN.buildMonetDailyPages(true)
local printed = 0
for _, pg in ipairs(pages) do
local okN, started = pcall(pr.newPage)
if not okN or not started then
if forceManual then FN.setToast(tr("Printer tray full", "打印机出纸槽已满"), 2.8, "warn") end
break
end
local okSz, pw, ph = pcall(pr.getPageSize)
pw = (okSz and tonumber(pw)) or 25
ph = (okSz and tonumber(ph)) or 21
clearPrinterPage(pr, pw, ph)
pcall(pr.setPageTitle, paperTrunc(pg.title, 30))
for r = 1, math.min(ph, #pg.rows) do
local row = pg.rows[r]
if row.right and row.right ~= "" then
local rLen = #row.right
pcall(pr.setCursorPos, 1, r)
pcall(pr.write, paperTrunc(row.text, math.max(3, pw - rLen - 1)))
pcall(pr.setCursorPos, math.max(1, pw - rLen + 1), r)
pcall(pr.write, row.right)
else
pcall(pr.setCursorPos, 1, r)
pcall(pr.write, paperTrunc(row.text, pw))
end
end
pcall(pr.endPage)
printed = printed + 1
end
if printed > 0 then
uiState.lastNewsDay = os.day and os.day() or uiState.lastNewsDay
if forceManual then
FN.setToast(string.format("《莫奈早报》已印制 (%d版)！", printed), 2.8, "ok")
end
return true
end
return false
end
function FN.printBlackBoxSpecial(ms)
if type(ms) ~= "table" then return false end
local pr = peripheral.find("printer")
if not pr then return false, "未检测到 CC 打印机" end
local okP, pap = pcall(pr.getPaperLevel)
local okI, ink = pcall(pr.getInkLevel)
if (not okP or (pap or 0) <= 0) or (not okI or (ink or 0) <= 0) then
return false, "打印机缺纸或染料"
end
local okN, started = pcall(pr.newPage)
if not okN or not started then return false, "打印机出纸槽已满" end
local isEn = (uiState.printLang == "en")
local okSz, pw, ph = pcall(pr.getPageSize)
pw = (okSz and tonumber(pw)) or 25
ph = (okSz and tonumber(ph)) or 21
clearPrinterPage(pr, pw, ph)
local sepEq = string.rep("=", pw)
local sepMn = string.rep("-", pw)
local dNum = tonumber(ms.day) or (os.day and os.day() or 1)
local site = tostring(ms.siteName or (isEn and "Outpost" or "远征矿场"))
local hasDelta = (type(ms.deltaTotals) == "table")
local seq = tonumber(ms.exportSeq) or 0
local spanStr = (hasDelta and (tonumber(ms.prevDay) or 0) > 0)
and string.format("#%d D%d->D%d", seq, tonumber(ms.prevDay), dNum)
or string.format("%s D%d %s", seq > 0 and ("#" .. seq) or "", dNum, tostring(ms.time or ""))
local rows = {
{ text = sepEq },
{ text = paperCenter(isEn and "* BLACKBOX SPECIAL *" or "★ 莫奈早报·远征特刊 ★", pw) },
{ text = paperCenter(string.format("%s %s", site, spanStr), pw) },
{ text = sepEq },
{ text = isEn and string.format("Fleet:%d/%d Berths:%d", ms.online or 0, ms.total or 0, ms.berths or 1)
or string.format("矿龟:%d/%d  母港泊位:%d", ms.online or 0, ms.total or 0, ms.berths or 1) },
{ text = isEn and string.format("Sectors:%d Done / %d Act", ms.sectorsDone or 0, ms.sectorsActive or 0)
or string.format("区块: 完工%d / 开采%d", ms.sectorsDone or 0, ms.sectorsActive or 0) },
{ text = hasDelta
and (isEn and string.format("New:+%d Blk / +%d Ore", ms.deltaBlocks or 0, ms.deltaOres or 0)
or string.format("本期:+%d掘 / +%d矿", ms.deltaBlocks or 0, ms.deltaOres or 0))
or (isEn and string.format("Mined:%d Ores:%d", ms.sumBlocks or 0, ms.sumOres or 0)
or string.format("总掘进:%d  采矿:%d", ms.sumBlocks or 0, ms.sumOres or 0)) },
{ text = sepMn },
{ text = hasDelta
and (isEn and string.format("[NEW +%d / TOT %d]", ms.deltaLoot or 0, ms.totalLoot or 0)
or string.format("【本期+%d / 累计%d】", ms.deltaLoot or 0, ms.totalLoot or 0))
or (isEn and string.format("[EXPEDITION LOOT (%d)]", ms.totalLoot or 0)
or string.format("【黑匣战利品 (%d件)】", ms.totalLoot or 0)) },
}
local lt = hasDelta and ms.deltaTotals or (ms.lootTotals or {})
local pfx = hasDelta and "+" or "x"
local lootOrder = {
{ "diamond", "钻石", "Diamond" }, { "emerald", "绿宝", "Emerald" },
{ "debris", "残骸", "Debris" }, { "gold", "金矿", "Gold" },
{ "iron", "铁矿", "Iron" }, { "copper", "铜矿", "Copper" },
{ "zinc", "锌矿", "Zinc" }, { "redstone","红石", "Redstone"},
{ "lapis", "青金", "Lapis" }, { "coal", "煤炭", "Coal" },
{ "quartz", "石英", "Quartz" }, { "other", "其他", "Other" },
}
local shown = 0
for _, rd in ipairs(lootOrder) do
local v = tonumber(lt[rd[1]]) or 0
if v > 0 and shown < 7 then
table.insert(rows, { text = isEn and rd[3] or rd[2], right = pfx .. tostring(v) })
shown = shown + 1
end
end
if shown == 0 then
table.insert(rows, { text = isEn and "(No loot recorded)" or "(暂无战利品记录)" })
end
table.insert(rows, { text = sepMn })
if ms.mvpLabel and (ms.mvpBpm or 0) > 0 then
table.insert(rows, { text = (isEn and "MVP: " or "卷王: ") .. tostring(ms.mvpLabel) .. " (" .. tostring(ms.mvpBpm) .. "/m)" })
end
table.insert(rows, { text = isEn and "Archived to Monet Host" or "黑匣数据已归档至莫奈主厂" })
table.insert(rows, { text = sepEq })
pcall(pr.setPageTitle, paperTrunc(isEn and ("BlackBox D" .. dNum) or ("莫奈远征特刊 D" .. dNum), 30))
for r = 1, math.min(ph, #rows) do
local row = rows[r]
if row.right and row.right ~= "" then
local rLen = #row.right
pcall(pr.setCursorPos, 1, r)
pcall(pr.write, paperTrunc(row.text, math.max(3, pw - rLen - 1)))
pcall(pr.setCursorPos, math.max(1, pw - rLen + 1), r)
pcall(pr.write, row.right)
else
pcall(pr.setCursorPos, 1, r)
pcall(pr.write, paperTrunc(row.text, pw))
end
end
pcall(pr.endPage)
return true
end
function FN.importBlackBoxDisk(driveSide)
if role ~= "host" then return false end
local drv = driveSide and peripheral.wrap(driveSide) or peripheral.find("drive")
if not drv or not drv.isDiskPresent or not drv.isDiskPresent() then return false end
local mp = drv.getMountPath and drv.getMountPath()
if not mp or mp == "" then return false end
local bbPath = fs.combine(mp, "monet_blackbox.dat")
if not fs.exists(bbPath) then return false end
local f = fs.open(bbPath, "r")
if not f then return false end
local raw = f.readAll()
f.close()
local ok, data = pcall(textutils.unserialize, raw)
if not ok or type(data) ~= "table" or data.kind ~= "monet_blackbox" then
return false
end
uiState.minerSummary = data
saveCfgData("/miner_blackbox_last.dat", data)
local printed, errReason = FN.printBlackBoxSpecial(data)
local statDesc = (type(data.deltaTotals) == "table")
and string.format("#%d 本期+%d / 累%d件", tonumber(data.exportSeq) or 1, data.deltaLoot or 0, data.totalLoot or 0)
or string.format("%d件", data.totalLoot or 0)
local msg
if printed then
msg = string.format("黑匣归档(%s %s) 已印《远征特刊》!", tostring(data.siteName or "矿场"), statDesc)
FN.setToast(msg, 3.8, "ok")
else
msg = string.format("黑匣归档(%s %s)，特刊未印(%s)", tostring(data.siteName or "矿场"), statDesc, tostring(errReason or "无打印机"))
FN.setToast(msg, 3.8, "warn")
end
FN.recordFactoryLog("黑匣", msg, printed and "ok" or "warn")
FN.sendWireless({ kind = "factory_toast", msg = msg })
return true
end
local boilerWarnCooldown = {}
function FN.tickBoilerFuelers(isRunning)
if role ~= "host" or CONFIG.EXTERNAL_VAULT_NODE then return 0 end
local now = os.clock()
local totalActions = 0
if type(CONFIG.BOILER_FUEL_CHESTS) == "table" then
for idx, entry in ipairs(CONFIG.BOILER_FUEL_CHESTS) do
local cfg = (type(entry) == "table") and entry or { target = tostring(entry or "") }
local tgt = cfg.target
if type(tgt) == "string" and tgt ~= "" and ((not cfg.onlyWhenRunning) or isRunning) then
local w = FN.wrapOpt(tgt)
if w and w.list then
local fuels = (type(cfg.items) == "table" and #cfg.items > 0) and cfg.items or (CONFIG.BOILER_DEFAULT_FUELS or {})
local fuelSet = {}
for _, fid in ipairs(fuels) do fuelSet[fid] = true end
local curCnt = 0
local okL, list = pcall(w.list)
if okL and type(list) == "table" then
for _, it in pairs(list) do
if it and fuelSet[it.name] then
curCnt = curCnt + (tonumber(it.count) or 0)
end
end
end
local minQ = tonumber(cfg.min) or 32
local aimQ = math.max(minQ, tonumber(cfg.targetQty) or 128)
if curCnt < minQ then
local need = aimQ - curCnt
local fed = 0
local anyAvail = false
for _, fid in ipairs(fuels) do
if need <= 0 then break end
local avail = countItem(fid)
if avail > 0 then
anyAvail = true
local take = math.min(need, avail)
local okP, movedQ = FN.pushItemsFromStorage(tgt, fid, take)
local m = tonumber(movedQ) or (okP and take or 0)
if m > 0 then
fed = fed + m
need = need - m
end
end
end
if fed > 0 then
totalActions = totalActions + 1
FN.pushLog(string.format("Boiler +%d -> %s", fed, tgt))
elseif not anyAvail then
local wk = "solid_" .. tgt
if (now - (boilerWarnCooldown[wk] or -999)) >= 120 then
boilerWarnCooldown[wk] = now
local wMsg = "锅炉燃料不足! 总仓无可补固体燃料 (" .. tgt .. ")"
FN.recordFactoryLog("动力", wMsg, "warn")
FN.setToast(wMsg, 3.5, "warn")
end
end
end
end
end
end
end
if type(CONFIG.BOILER_FLUID_TANKS) == "table" then
for idx, entry in ipairs(CONFIG.BOILER_FLUID_TANKS) do
local cfg = (type(entry) == "table") and entry or { target = tostring(entry or "") }
local tgt = cfg.target
if type(tgt) == "string" and tgt ~= "" and ((not cfg.onlyWhenRunning) or isRunning) then
local w = FN.wrapOpt(tgt)
if w and w.tanks then
local fluids = (type(cfg.fluids) == "table" and #cfg.fluids > 0) and cfg.fluids or (CONFIG.BOILER_DEFAULT_FLUIDS or {})
local fluidSet = {}
for _, fid in ipairs(fluids) do fluidSet[fid] = true end
local curMb = 0
local capMb = 0
local okT, tks = pcall(w.tanks)
if okT and type(tks) == "table" then
for _, fl in pairs(tks) do
if fl then
if fluidSet[fl.name] then
curMb = curMb + (tonumber(fl.amount) or 0)
end
if tonumber(fl.capacity) and tonumber(fl.capacity) > 0 then
capMb = capMb + tonumber(fl.capacity)
end
end
end
end
local minMb = tonumber(cfg.minMb) or (capMb > 0 and math.min(2000, math.max(250, math.floor(capMb * 0.5))) or 2000)
local aimMb = math.max(minMb, tonumber(cfg.targetMb) or (capMb > 0 and math.min(8000, capMb) or 8000))
if curMb < minMb then
local need = aimMb - curMb
local fed = 0
local anyAvail = false
for _, fid in ipairs(fluids) do
if need <= 0 then break end
local avail = FN.countFluid(fid)
if avail > 0 then
anyAvail = true
local take = math.min(need, avail)
local okP, _, movedMb = FN.pushFluidToTarget(tgt, w, fid, take, false)
local m = tonumber(movedMb) or (okP and take or 0)
if m > 0 then
fed = fed + m
need = need - m
end
end
end
if fed > 0 then
totalActions = totalActions + 1
FN.pushLog(string.format("FuelTank +%dmB -> %s", fed, tgt))
elseif not anyAvail then
local wk = "fluid_" .. tgt
if (now - (boilerWarnCooldown[wk] or -999)) >= 120 then
boilerWarnCooldown[wk] = now
local wMsg = "动力燃料液不足! 总液库无对应燃料 (" .. tgt .. ")"
FN.recordFactoryLog("动力", wMsg, "warn")
FN.setToast(wMsg, 3.5, "warn")
end
end
end
end
end
end
end
return totalActions
end
function FN.checkDailyNewspaper()
if role ~= "host" or not uiState.autoNews then return end
local curDay = os.day and os.day() or 0
local curTime = os.time and os.time() or 0
if curDay > 0 and curDay ~= uiState.lastNewsDay and curTime >= 6.0 then
FN.printMonetDaily(false)
end
end
function FN.sendExpressOrder(item, qty, addr, source)
if not item or not item.id then
FN.setToast(tr("Select an item first", "请先选择要发货的物品"), 2.5, "warn")
return false
end
local tk, tkName = FN.findStockTicker()
uiState.expTickerName = tkName
if not tk or not tk.requestFiltered then
FN.setToast(tr("Stock Ticker not found", "未检测到仓储发报机 (Create_StockTicker)"), 3.0, "err")
return false
end
addr = tostring(addr or ""):gsub("^%s+", ""):gsub("%s+$", "")
if addr == "" then addr = "工地" end
qty = math.max(1, math.floor(tonumber(qty) or 1))
local flt = { name = item.id, _requestCount = qty }
if type(item.nbt) == "string" and item.nbt ~= "" then
flt.nbt = item.nbt
end
local ok, sent = pcall(tk.requestFiltered, addr, flt)
if not ok then
FN.setToast(tr("Order failed: ", "发货失败: ") .. tostring(sent), 3.0, "err")
return false
end
local actual = tonumber(sent) or 0
local tStr = textutils.formatTime(os.time(), true)
expReceiptSeq = expReceiptSeq + 1
local recObj = {
seq = expReceiptSeq,
time = tStr,
addr = addr,
source = source or tr("Host", "中控台"),
name = item.name,
sent = actual,
totalSent = actual,
ok = (actual > 0),
items = { { id = item.id, name = item.name, qty = actual } }
}
table.insert(uiState.expOrders, 1, recObj)
while #uiState.expOrders > 30 do table.remove(uiState.expOrders) end
if actual > 0 then
FN.setToast(string.format(tr("Sent %s x%d -> %s", "已打包发出 %s x%d -> %s"), item.name, actual, addr), 3.0)
FN.printExpressReceipt(recObj, false)
FN.refreshExpressStock()
return true
else
FN.setToast(tr("Out of stock / No packager", "库存不足或打包机未就绪"), 3.0, "warn")
return false
end
end
function FN.sendExpressCart(addr)
local cart = uiState.expCart or {}
if #cart == 0 then
FN.setToast(tr("Cart is empty", "打包车是空的"), 2.0, "warn")
return false
end
local tk, tkName = FN.findStockTicker()
uiState.expTickerName = tkName
if not tk or not tk.requestFiltered then
FN.setToast(tr("Stock Ticker not found", "未检测到仓储发报机"), 3.0, "err")
return false
end
addr = tostring(addr or ""):gsub("^%s+", ""):gsub("%s+$", "")
if addr == "" then addr = "工地" end
local filters = {}
local names = {}
local rItems = {}
for _, c in ipairs(cart) do
local qty = math.max(1, math.floor(tonumber(c.qty) or 1))
local flt = { name = c.id, _requestCount = qty }
if type(c.nbt) == "string" and c.nbt ~= "" then flt.nbt = c.nbt end
table.insert(filters, flt)
table.insert(rItems, { id = c.id, name = c.name, qty = qty })
if #names < 2 then table.insert(names, c.name .. "x" .. qty) end
end
local ok, sent = pcall(tk.requestFiltered, addr, (table.unpack or unpack)(filters))
if not ok then
FN.setToast(tr("Order failed: ", "合箱发货失败: ") .. tostring(sent), 3.0, "err")
return false
end
local actual = tonumber(sent) or 0
local lbl = table.concat(names, ",") .. (#filters > 2 and (" +" .. (#filters - 2)) or "")
expReceiptSeq = expReceiptSeq + 1
local recObj = {
seq = expReceiptSeq,
time = textutils.formatTime(os.time(), true),
addr = addr,
source = tr("Host", "中控台"),
name = lbl,
sent = actual,
totalSent = actual,
ok = (actual > 0),
items = rItems
}
table.insert(uiState.expOrders, 1, recObj)
while #uiState.expOrders > 30 do table.remove(uiState.expOrders) end
if actual > 0 then
uiState.expCart = {}
FN.setToast(string.format(tr("Sent %d items -> %s", "合箱发出 %d 件 -> %s"), actual, addr), 3.0)
FN.printExpressReceipt(recObj, false)
FN.refreshExpressStock()
return true
else
FN.setToast(tr("Out of stock / No packager", "库存不足或打包机未就绪"), 3.0, "warn")
return false
end
end
function FN.handleExpressButton(id)
local addrs = uiState.expAddrs or { "工地", "宿舍", "停机坪", "仓库" }
local sel = (uiState.expStock or {})[uiState.expSelIdx or 1]
local maxQ = (sel and sel.count and sel.count > 0) and sel.count or 9999
if id == "exp_addr_prev" then
uiState.expAddrIdx = (((uiState.expAddrIdx or 1) - 2) % #addrs) + 1
elseif id == "exp_addr_next" then
uiState.expAddrIdx = ((uiState.expAddrIdx or 1) % #addrs) + 1
elseif id:sub(1, 13) == "exp_addr_set_" then
local ai = tonumber(id:sub(14))
if ai and addrs[ai] then uiState.expAddrIdx = ai end
elseif id == "exp_prev" then
uiState.expPage = math.max(1, (uiState.expPage or 1) - 1)
elseif id == "exp_next" then
uiState.expPage = (uiState.expPage or 1) + 1
elseif id == "exp_scan" then
local ok = FN.refreshExpressStock()
FN.setToast(ok and tr("Express stock synced", "速递库存已刷新") or tr("No Stock Ticker", "未检测到仓储发报机"), 2.0, ok and "ok" or "err")
elseif id == "exp_q_1" then
uiState.expQty = 1
elseif id == "exp_q_16" then
uiState.expQty = math.min(maxQ, 16)
elseif id == "exp_q_64" then
uiState.expQty = math.min(maxQ, 64)
elseif id == "exp_q_all" then
uiState.expQty = maxQ
elseif id == "exp_q_m64" then
uiState.expQty = math.max(1, (uiState.expQty or 64) - 64)
elseif id == "exp_q_m16" then
uiState.expQty = math.max(1, (uiState.expQty or 64) - 16)
elseif id == "exp_q_m1" then
uiState.expQty = math.max(1, (uiState.expQty or 64) - 1)
elseif id == "exp_q_p1" then
uiState.expQty = math.min(maxQ, (uiState.expQty or 64) + 1)
elseif id == "exp_q_p16" then
uiState.expQty = math.min(maxQ, (uiState.expQty or 64) + 16)
elseif id == "exp_q_p64" then
uiState.expQty = math.min(maxQ, (uiState.expQty or 64) + 64)
elseif id:sub(1, 8) == "exp_sel_" then
local idx = tonumber(id:sub(9))
if idx and uiState.expStock[idx] then
uiState.expSelIdx = idx
if (uiState.expQty or 64) > uiState.expStock[idx].count then
uiState.expQty = math.max(1, uiState.expStock[idx].count)
end
end
elseif id == "exp_cart_add" then
if sel then
local q = math.max(1, math.min(maxQ, uiState.expQty or 64))
local cart = uiState.expCart or {}
uiState.expCart = cart
local merged = false
for _, c in ipairs(cart) do
if c.id == sel.id and tostring(c.nbt or "") == tostring(sel.nbt or "") then
c.qty = math.min(maxQ, (c.qty or 0) + q)
merged = true
break
end
end
if not merged then
table.insert(cart, { id = sel.id, name = sel.name, nbt = sel.nbt, qty = q })
end
FN.setToast(string.format(tr("Added %s x%d", "已加入打包车: %s x%d"), sel.name, q), 2.0)
end
elseif id:sub(1, 12) == "exp_cart_rm_" then
local ci = tonumber(id:sub(13))
if ci and uiState.expCart and uiState.expCart[ci] then
table.remove(uiState.expCart, ci)
end
elseif id == "exp_cart_clr" then
uiState.expCart = {}
FN.setToast(tr("Cart cleared", "已清空打包车"), 2.0)
elseif id == "exp_cart_send" then
local addr = addrs[uiState.expAddrIdx or 1] or "工地"
FN.sendExpressCart(addr)
elseif id == "exp_vault_send" then
local addr = addrs[uiState.expAddrIdx or 1] or "工地"
if uiState.vaultSelId then
local vName = FN.itemDisplayName and FN.itemDisplayName(uiState.vaultSelId) or uiState.vaultSelId
FN.sendExpressOrder({ id = uiState.vaultSelId, name = vName }, uiState.vaultQty or 64, addr)
else
FN.setToast(tr("Select an item first", "请先在左侧选择物品"), 2.0, "warn")
end
elseif id == "exp_send" then
local addr = addrs[uiState.expAddrIdx or 1] or "工地"
FN.sendExpressOrder(sel, uiState.expQty or 64, addr)
end
end
function FN.refreshVaultIndex()
if role ~= "host" then return end
local _, tkName = FN.findStockTicker()
uiState.expTickerName = tkName
local map = {}
local slotsMap = {}
local modCounts = {}
local partialByKey = {}
local stats = {}
local used, total = 0, 0
local sizes = {}
local lists = {}
local tasks = {}
for idx, st in ipairs(STORAGES) do
table.insert(tasks, function()
local okS, sz = pcall(st.wrap.size)
if okS and type(sz) == "number" then sizes[idx] = sz end
end)
table.insert(tasks, function()
local okL, list = pcall(st.wrap.list)
if okL and list then lists[idx] = list end
end)
end
FN.parallelRun(tasks)
for idx, st in ipairs(STORAGES) do
local stTotal = sizes[idx] or 0
local stUsed = 0
total = total + stTotal
local list = lists[idx]
if list then
for _, item in pairs(list) do
stUsed = stUsed + 1
used = used + 1
local cnt = item.count or 0
map[item.name] = (map[item.name] or 0) + cnt
slotsMap[item.name] = (slotsMap[item.name] or 0) + 1
if cnt > 0 and cnt < 64 then
local key = item.name .. "|" .. tostring(item.nbt or "")
partialByKey[key] = (partialByKey[key] or 0) + 1
end
end
end
local pct = (stTotal > 0) and math.min(100, math.floor((stUsed / stTotal) * 100 + 0.5)) or 0
table.insert(stats, {
name = st.name,
label = FN.storageDisplayLabel(st.name, idx),
used = stUsed,
total = stTotal,
pct = pct
})
end
if FN.seedItemSnap then FN.seedItemSnap(map) end
uiState.vaultDirty = true
local frags = 0
for _, c in pairs(partialByKey) do
if c >= 2 then frags = frags + (c - 1) end
end
local arr = {}
for id, cnt in pairs(map) do
local modNs = id:match("^([^:]+):") or "other"
modCounts[modNs] = (modCounts[modNs] or 0) + 1
table.insert(arr, {
id = id,
name = FN.itemDisplayName(id),
count = cnt,
slots = slotsMap[id] or 1,
mod = modNs,
subcat = FN.getRecipeSubCat({ output = id })
})
end
FN.recordSeenMods(modCounts)
local mods = {}
for m, c in pairs(modCounts) do table.insert(mods, { m = m, c = c }) end
table.sort(mods, function(a, b)
if a.c == b.c then return a.m < b.m end
return a.c > b.c
end)
local modList = { "__vfav__", "__vrecent__", "all" }
for _, entry in ipairs(mods) do table.insert(modList, entry.m) end
uiState.vaultMods = modList
if uiState.vaultModFilter ~= "all" and uiState.vaultModFilter ~= "__vfav__" and uiState.vaultModFilter ~= "__vrecent__" and not modCounts[uiState.vaultModFilter] then
uiState.vaultModFilter = "all"
end
if uiState.vaultSort == "name" then
table.sort(arr, function(a, b) return a.name:lower() < b.name:lower() end)
elseif uiState.vaultSort == "slots" then
table.sort(arr, function(a, b)
if a.slots == b.slots then
if a.count == b.count then return a.name:lower() < b.name:lower() end
return a.count > b.count
end
return a.slots > b.slots
end)
else
table.sort(arr, function(a, b)
if a.count == b.count then return a.name:lower() < b.name:lower() end
return a.count > b.count
end)
end
uiState.vaultItems = arr
uiState.itemCounts = map
uiState.craftableCacheVer = (uiState.craftableCacheVer or 0) + 1
uiState.craftableCache = {}
uiState.vaultUsed = used
uiState.vaultTotal = total
uiState.vaultFrags = frags
uiState.vaultStats = stats
uiState.lastSnapTime = os.clock()
if (not CONFIG.EXTERNAL_VAULT_NODE) and FN.updateRedstoneLines then FN.updateRedstoneLines() end
end
function FN.defragmentStorages()
if role ~= "host" or #STORAGES == 0 then return 0, 0 end
FN.setVaultFeedback("defrag", "busy", tr("DEFRAGGING...", "正在合并碎格..."), 10)
local beforeUsed = uiState.vaultUsed
local groups = {}
for sIdx, st in ipairs(STORAGES) do
local okL, list = pcall(st.wrap.list)
if okL and list then
for slot, item in pairs(list) do
if (item.count or 0) > 0 and (item.count or 0) < 64 then
local key = item.name .. "|" .. tostring(item.nbt or "")
if not groups[key] then groups[key] = {} end
table.insert(groups[key], {
sIdx = sIdx,
st = st,
slot = slot,
count = item.count or 0
})
end
end
end
end
local merges = 0
for _, slots in pairs(groups) do
if #slots >= 2 then
table.sort(slots, function(a, b)
if a.count == b.count then return a.sIdx < b.sIdx end
return a.count > b.count
end)
local dstI = 1
local srcI = #slots
while dstI < srcI do
local dst = slots[dstI]
local src = slots[srcI]
if src.count <= 0 then
srcI = srcI - 1
elseif dst.count >= 64 then
dstI = dstI + 1
else
local okM, moved = pcall(src.st.wrap.pushItems, dst.st.name, src.slot, nil, dst.slot)
moved = (okM and tonumber(moved)) or 0
if moved > 0 then
src.count = src.count - moved
dst.count = dst.count + moved
merges = merges + 1
if src.count <= 0 then srcI = srcI - 1 end
else
dstI = dstI + 1
end
end
end
end
end
FN.refreshVaultIndex()
local freed = math.max(0, beforeUsed - uiState.vaultUsed)
if freed > 0 or merges > 0 then
FN.setVaultFeedback("defrag", "ok", string.format("%s -%d", tr("FREED SLOTS", "✓ 已释放格位"), freed), 2.8)
FN.setToast(string.format("%s %d %s (%d)", tr("Defrag done: freed", "✓ 理仓完成：释放"), freed, tr("slots", "格"), merges), 3.2, "ok")
else
FN.setVaultFeedback("defrag", "warn", tr("ALREADY TIDY", "✓ 仓库已很整齐"), 2.5)
FN.setToast(tr("Vault is already tidy", "仓库已是最紧凑状态，无需合并"), 2.6, "ok")
end
return freed, merges
end
function FN.refreshFluidTelemetry()
if role ~= "host" then return end
local fMap = {}
local tLists = {}
local tasks = {}
for idx, tk in ipairs(TANKS) do
table.insert(tasks, function()
local ok, tList = pcall(tk.wrap.tanks)
if ok and tList then tLists[idx] = tList end
end)
end
FN.parallelRun(tasks)
for idx = 1, #TANKS do
local tList = tLists[idx]
if tList then
for _, t in pairs(tList) do
local cap = t.capacity or 8000
local amt = t.amount or 0
if t.name and t.name ~= "" and amt > 0 then
if not fMap[t.name] then
fMap[t.name] = { id = t.name, name = FN.fluidDisplayName(t.name), amount = 0, capacity = 0 }
end
fMap[t.name].amount = fMap[t.name].amount + amt
fMap[t.name].capacity = fMap[t.name].capacity + cap
end
end
end
end
if FN.seedFluidSnap then FN.seedFluidSnap(fMap) end
uiState.vaultDirty = true
local arr = {}
for _, f in pairs(fMap) do
f.pct = (f.capacity > 0) and math.min(100, math.floor((f.amount / f.capacity) * 100 + 0.5)) or 0
table.insert(arr, f)
end
table.sort(arr, function(a, b) return a.amount > b.amount end)
uiState.fluidList = arr
end
function FN.formatSu(n)
n = math.floor(tonumber(n) or 0)
if n >= 1000000 then return string.format("%.1fM", n / 1000000) end
if n >= 1000 then return string.format("%.1fk", n / 1000) end
return tostring(n)
end
function FN.refreshKineticTelemetry()
if role ~= "host" then return end
local sList, spList = {}, {}
local totS, totC, maxPct = 0, 0, 0
local anyOver = false
for _, g in ipairs(STRESSOMETERS) do
local ok1, st = pcall(g.wrap.getStress)
local ok2, cp = pcall(g.wrap.getStressCapacity)
if ok1 and ok2 then
st = tonumber(st) or 0
cp = tonumber(cp) or 0
local over = (cp > 0 and st > cp) or (cp == 0 and st > 0)
local pct = (cp > 0) and math.min(999, math.floor((st / cp) * 100 + 0.5)) or (st > 0 and 100 or 0)
if pct > maxPct then maxPct = pct end
if over then anyOver = true end
totS = totS + st
totC = totC + cp
table.insert(sList, {
name = g.name,
label = g.label,
stress = st,
cap = cp,
pct = pct,
over = over
})
end
end
local mainRpm = nil
local mainRaw = nil
for _, g in ipairs(SPEEDOMETERS) do
local ok, rpm = pcall(g.wrap.getSpeed)
if ok and type(rpm) == "number" then
local absRpm = math.floor(math.abs(rpm) * 10 + 0.5) / 10
local rawRpm = math.floor(rpm * 10 + 0.5) / 10
if mainRpm == nil then
mainRpm = absRpm
mainRaw = rawRpm
end
table.insert(spList, {
name = g.name,
label = g.label,
rpm = absRpm,
raw = rawRpm
})
end
end
local ctrlList = {}
for i, g in ipairs(SPEED_CONTROLLERS) do
local ok, tgt = pcall(g.wrap.getTargetSpeed)
if ok and type(tgt) == "number" then
local tRpm = math.floor(tgt + (tgt >= 0 and 0.5 or -0.5))
if mainRaw == nil then
mainRaw = tRpm
mainRpm = math.abs(tRpm)
end
table.insert(ctrlList, {
idx = i,
name = g.name,
label = g.label,
target = tRpm
})
end
end
uiState.kinetic = {
hasAny = (#sList > 0 or #spList > 0 or #ctrlList > 0),
maxPct = maxPct,
over = anyOver,
totalStress = totS,
totalCap = totC,
mainRpm = mainRpm,
mainRaw = mainRaw,
stressList = sList,
speedList = spList,
ctrlList = ctrlList,
idleZero = (uiState.idleZeroEnabled == true)
}
end
function FN.adjustSpeedController(idx, mode, delta)
local g = SPEED_CONTROLLERS[idx]
if not g or not g.wrap or type(g.wrap.setTargetSpeed) ~= "function" then
FN.setToast(tr("Speed controller offline", "转速控制器离线"), 2)
return false
end
local okCur, cur = pcall(g.wrap.getTargetSpeed)
cur = (okCur and type(cur) == "number") and math.floor(cur + (cur >= 0 and 0.5 or -0.5)) or 0
local nxt = cur
if mode == "step" then
nxt = cur + (tonumber(delta) or 0)
elseif mode == "invert" then
if cur == 0 then
FN.setToast(g.label .. tr(": 0 RPM (cannot invert)", ": 当前为 0 RPM"), 2)
return false
end
nxt = -cur
elseif mode == "stop" then
nxt = 0
elseif mode == "set" then
nxt = tonumber(delta) or 0
end
nxt = math.max(-256, math.min(256, math.floor(nxt + (nxt >= 0 and 0.5 or -0.5))))
local okSet = pcall(g.wrap.setTargetSpeed, nxt)
if not okSet then
FN.setToast(tr("Failed to set speed", "调速写入失败"), 2)
return false
end
if nxt ~= 0 then
uiState.speedWorkRpm[g.name] = nxt
uiState.idleZeroPausedUntil = os.clock() + 15
if FN.saveIdleZeroState then FN.saveIdleZeroState() end
end
FN.refreshKineticTelemetry()
local dirTxt = (nxt < 0) and tr(" (REV)", " (反转)") or ((nxt > 0) and tr(" (FWD)", " (正转)") or tr(" (STOP)", " (停机)"))
local signTxt = (nxt > 0) and ("+" .. tostring(nxt)) or tostring(nxt)
FN.setToast(string.format("%s -> %s RPM%s", g.label, signTxt, dirTxt), 2)
return true
end
function FN.handleSpeedCtrlButton(id)
if type(id) ~= "string" or id:sub(1, 3) ~= "sc_" then return false end
local act, idxStr = id:match("^sc_([a-z0-9]+)_(%d+)$")
local idx = tonumber(idxStr)
if not act or not idx then return false end
if act == "m64" then FN.adjustSpeedController(idx, "step", -64)
elseif act == "m16" then FN.adjustSpeedController(idx, "step", -16)
elseif act == "p16" then FN.adjustSpeedController(idx, "step", 16)
elseif act == "p64" then FN.adjustSpeedController(idx, "step", 64)
elseif act == "inv" then FN.adjustSpeedController(idx, "invert")
elseif act == "stp" then FN.adjustSpeedController(idx, "stop")
else return false end
return true
end
local IDLE_ZERO_FILE = "/factory_idle_zero.cfg"
function FN.saveIdleZeroState()
if role ~= "host" then return end
saveCfgData(IDLE_ZERO_FILE, {
enabled = uiState.idleZeroEnabled == true,
workRpm = uiState.speedWorkRpm or {}
})
end
function FN.loadIdleZeroState()
if role ~= "host" then return end
local data = loadCfgData(IDLE_ZERO_FILE)
if type(data) == "table" then
uiState.idleZeroEnabled = (data.enabled == true)
if type(data.workRpm) == "table" then
uiState.speedWorkRpm = data.workRpm
end
end
end
function FN.wakeSpeedControllers()
if role ~= "host" or not uiState.idleZeroEnabled or #SPEED_CONTROLLERS == 0 then return end
local changed = false
for _, g in ipairs(SPEED_CONTROLLERS) do
if g.wrap and type(g.wrap.setTargetSpeed) == "function" then
local okCur, cur = pcall(g.wrap.getTargetSpeed)
cur = (okCur and type(cur) == "number") and math.floor(cur + (cur >= 0 and 0.5 or -0.5)) or 0
if cur == 0 then
local want = tonumber(uiState.speedWorkRpm[g.name]) or 256
if want == 0 then want = 256 end
pcall(g.wrap.setTargetSpeed, want)
changed = true
else
uiState.speedWorkRpm[g.name] = cur
end
end
end
if changed then FN.refreshKineticTelemetry() end
end
function FN.sleepSpeedControllers(force)
if role ~= "host" or not uiState.idleZeroEnabled or #SPEED_CONTROLLERS == 0 then return end
if uiState.mode == "run" then return end
if (not force) and os.clock() < (uiState.idleZeroPausedUntil or 0) then return end
local changed = false
for _, g in ipairs(SPEED_CONTROLLERS) do
if g.wrap and type(g.wrap.setTargetSpeed) == "function" then
local okCur, cur = pcall(g.wrap.getTargetSpeed)
cur = (okCur and type(cur) == "number") and math.floor(cur + (cur >= 0 and 0.5 or -0.5)) or 0
if cur ~= 0 then
uiState.speedWorkRpm[g.name] = cur
pcall(g.wrap.setTargetSpeed, 0)
changed = true
end
end
end
if changed then
FN.saveIdleZeroState()
FN.refreshKineticTelemetry()
end
end
function FN.toggleIdleZero()
uiState.idleZeroEnabled = not uiState.idleZeroEnabled
uiState.idleZeroPausedUntil = 0
if uiState.idleZeroEnabled then
FN.sleepSpeedControllers(true)
FN.saveIdleZeroState()
FN.setToast(tr("Idle 0 RPM: ON", "待机 0 速停转: 已开启"), 2.5)
else
for _, g in ipairs(SPEED_CONTROLLERS) do
if g.wrap and type(g.wrap.setTargetSpeed) == "function" then
local okCur, cur = pcall(g.wrap.getTargetSpeed)
cur = (okCur and type(cur) == "number") and math.floor(cur + (cur >= 0 and 0.5 or -0.5)) or 0
if cur == 0 then
local want = tonumber(uiState.speedWorkRpm[g.name]) or 256
if want == 0 then want = 256 end
pcall(g.wrap.setTargetSpeed, want)
end
end
end
FN.saveIdleZeroState()
FN.refreshKineticTelemetry()
FN.setToast(tr("Idle 0 RPM: OFF", "待机 0 速停转: 已关闭"), 2.5)
end
end
function FN.getStockAlertLists()
local eff = FN.getEffectiveAlerts()
local allList, lowList = {}, {}
for id, minQ in pairs(eff) do
local have = uiState.itemCounts[id] or 0
local pct = math.min(100, math.floor((have / math.max(1, minQ)) * 100 + 0.5))
local row = {
id = id,
name = FN.itemDisplayName(id),
have = have,
min = minQ,
pct = pct,
isLow = (have < minQ)
}
table.insert(allList, row)
if row.isLow then table.insert(lowList, row) end
end
local function cmp(a, b)
if a.pct == b.pct then return a.name:lower() < b.name:lower() end
return a.pct < b.pct
end
table.sort(allList, cmp)
table.sort(lowList, cmp)
return allList, lowList
end
local RS_SIDES = { top = true, bottom = true, left = true, right = true, front = true, back = true }
function FN.applyRedstoneOutput(targetStr, signal)
if type(targetStr) ~= "string" or targetStr == "" then return false, "no_target" end
local sig = (signal == true)
local low = targetStr:lower()
if RS_SIDES[low] then
if redstone and redstone.setOutput then
local ok = pcall(redstone.setOutput, low, sig)
return ok, ok and low or "rs_err"
end
return false, "no_rs"
end
local pName, side = targetStr:match("^(.+):([A-Za-z]+)$")
if pName and side and RS_SIDES[side:lower()] then
if peripheral.isPresent(pName) then
local ok = pcall(peripheral.call, pName, "setOutput", side:lower(), sig)
return ok, ok and targetStr or "call_err"
end
return false, "offline"
end
return false, "bad_target"
end
function FN.updateRedstoneLines()
if role ~= "host" or CONFIG.EXTERNAL_VAULT_NODE then return 0 end
local rules = CONFIG.REDSTONE_RULES or {}
local prev = uiState.rsStates or {}
local nextStates = {}
local activeCount = 0
for i, r in ipairs(rules) do
local oldSt = prev[i] or {}
local mode = oldSt.mode or "auto"
local count = uiState.itemCounts[r.item] or 0
local minQ = math.max(1, tonumber(r.min) or 64)
local stopQ = math.max(minQ, tonumber(r.stopAt) or minQ)
local active = (oldSt.active == true)
if mode == "force_on" then
active = true
elseif mode == "force_off" then
active = false
else
if count < minQ then
active = true
elseif count >= stopQ then
active = false
end
end
local inv = (r.invert == true)
local signal = inv and (not active) or active
local tgt = r.target or (r.relay and r.side and (r.relay .. ":" .. r.side)) or r.side or ""
local ok = FN.applyRedstoneOutput(tgt, signal)
if active then activeCount = activeCount + 1 end
local dispName = CONFIG.ENABLE_CN_UI
and (r.name or FN.itemDisplayName(r.item))
or (r.en or (r.name and FN.isPureAscii(r.name) and r.name) or FN.itemDisplayName(r.item))
nextStates[i] = {
name = dispName,
item = r.item,
count = count,
min = minQ,
stopAt = stopQ,
active = active,
signal = signal,
invert = inv,
mode = mode,
target = tgt,
ok = ok
}
end
uiState.rsStates = nextStates
return activeCount
end
function FN.cycleRedstoneRuleMode(idx)
local st = uiState.rsStates and uiState.rsStates[idx]
if not st then return end
if st.mode == "auto" then st.mode = "force_on"
elseif st.mode == "force_on" then st.mode = "force_off"
else st.mode = "auto" end
FN.updateRedstoneLines()
end
function FN.deliverToOutputChest(itemId, wantQty)
if not FN.hasOutputChest() then
FN.setVaultFeedback("pickup", "err", tr("! NO CHEST", "! 未设取货箱"), 2.8)
FN.setToast(tr("Set CONFIG.OUTPUT_CHEST first!", "请先配置顶部 OUTPUT_CHEST!"), 3, "err")
return 0
end
FN.setVaultFeedback("pickup", "busy", tr("TAKING...", "正在取货..."), 5)
local remain = wantQty
local movedTotal = 0
for _, st in ipairs(STORAGES) do
if remain <= 0 then break end
local ok, list = pcall(st.wrap.list)
if ok and list then
for slot, item in pairs(list) do
if remain <= 0 then break end
if item.name == itemId then
local moved = st.wrap.pushItems(outputChest.name, slot, remain) or 0
remain = remain - moved
movedTotal = movedTotal + moved
end
end
end
end
FN.refreshVaultIndex()
if movedTotal > 0 then
FN.recordVaultRecent(itemId)
FN.setVaultFeedback("pickup", "ok", string.format("%s x%d", tr("TOOK", "已取出"), movedTotal), 2.6)
FN.setToast(string.format("%s %s x%d", tr("Delivered", "已取货"), FN.itemDisplayName(itemId), movedTotal), 3, "ok")
else
FN.setVaultFeedback("pickup", "err", tr("! FULL/EMPTY", "! 箱满或无货"), 2.8)
FN.setToast(tr("Output chest full or out of stock!", "出货箱已满或库存不足!"), 3, "err")
end
return movedTotal
end
function FN.deliverLoadoutKit(kit)
if not kit or type(kit.items) ~= "table" then return 0, 0 end
if not FN.hasOutputChest() then
FN.setVaultFeedback("kit_take", "err", tr("! NO CHEST", "! 未设取货箱"), 2.8)
FN.setToast(tr("Set CONFIG.OUTPUT_CHEST first!", "请先配置 OUTPUT_CHEST!"), 3, "err")
return 0, #kit.items
end
FN.setVaultFeedback("kit_take", "busy", tr("PACKING...", "正在整包取货..."), 8)
local okKinds, shortKinds = 0, 0
for _, entry in ipairs(kit.items) do
local itemId, wantQty = entry[1], tonumber(entry[2]) or 1
local remain = wantQty
local moved = 0
for _, st in ipairs(STORAGES) do
if remain <= 0 then break end
local okL, list = pcall(st.wrap.list)
if okL and list then
for slot, item in pairs(list) do
if remain <= 0 then break end
if item.name == itemId then
local m = st.wrap.pushItems(outputChest.name, slot, remain) or 0
remain = remain - m
moved = moved + m
end
end
end
end
if moved >= wantQty then okKinds = okKinds + 1 else shortKinds = shortKinds + 1 end
end
FN.refreshVaultIndex()
if shortKinds == 0 then
local txt = string.format("%s %d/%d", tr("PACKED", "已配齐"), okKinds, #kit.items)
FN.setVaultFeedback("kit_take", "ok", txt, 2.8)
FN.setToast(kit.name .. " " .. txt, 3, "ok")
elseif okKinds > 0 then
local txt = string.format("%s %d/%d", tr("PARTIAL", "部分取货"), okKinds, #kit.items)
FN.setVaultFeedback("kit_take", "warn", txt, 3.0)
FN.setToast(string.format("%s: %s (%d%s)", kit.name, txt, shortKinds, tr(" short", "项缺货")), 3.5, "warn")
else
FN.setVaultFeedback("kit_take", "err", tr("! EMPTY/FULL", "! 缺货或箱满"), 2.8)
FN.setToast(tr("Kit items unavailable or chest full!", "套装物品无库存或出货箱已满!"), 3, "err")
end
return okKinds, shortKinds
end
function FN.expressLoadoutKit(kit, addr, source)
if not kit or type(kit.items) ~= "table" or #kit.items == 0 then
FN.setToast(tr("Select a kit first", "请先选择施工套装"), 2.5, "warn")
return false, 0
end
local tk, tkName = FN.findStockTicker()
uiState.expTickerName = tkName
if not tk or not tk.requestFiltered then
FN.setVaultFeedback("kit_exp", "err", tr("! NO TICKER", "! 未接发报机"), 2.8)
FN.setToast(tr("Stock Ticker not found", "未检测到仓储发报机 (Create_StockTicker)"), 3.0, "err")
return false, 0
end
addr = tostring(addr or ""):gsub("^%s+", ""):gsub("%s+$", "")
if addr == "" then
addr = (uiState.expAddrs and uiState.expAddrs[uiState.expAddrIdx]) or "工地"
end
FN.setVaultFeedback("kit_exp", "busy", tr("SENDING...", "整套打包速递中..."), 8)
local filters = {}
local wantTotal = 0
for _, entry in ipairs(kit.items) do
local itemId = entry[1]
local qty = math.max(1, math.floor(tonumber(entry[2]) or 1))
if itemId and itemId ~= "" then
table.insert(filters, { name = itemId, _requestCount = qty })
wantTotal = wantTotal + qty
end
end
if #filters == 0 then return false, 0 end
local ok, sent = pcall(tk.requestFiltered, addr, (table.unpack or unpack)(filters))
if not ok then
FN.setVaultFeedback("kit_exp", "err", tr("! FAILED", "! 速递失败"), 2.8)
FN.setToast(tr("Kit express failed: ", "套装速递失败: ") .. tostring(sent), 3.0, "err")
return false, 0
end
local actual = tonumber(sent) or 0
local tStr = textutils.formatTime(os.time(), true)
expReceiptSeq = expReceiptSeq + 1
local rItems = {}
for _, entry in ipairs(kit.items) do
if entry[1] and entry[1] ~= "" then
table.insert(rItems, {
id = entry[1],
name = FN.itemDisplayName and FN.itemDisplayName(entry[1]) or entry[1],
qty = math.max(1, math.floor(tonumber(entry[2]) or 1))
})
end
end
local recObj = {
seq = expReceiptSeq,
time = tStr,
addr = addr,
source = source or tr("Host", "中控台"),
kitName = kit.name,
name = "[套]" .. tostring(kit.name or "Kit"),
sent = actual,
totalSent = actual,
ok = (actual > 0),
items = rItems
}
table.insert(uiState.expOrders, 1, recObj)
while #uiState.expOrders > 30 do table.remove(uiState.expOrders) end
if actual > 0 then
local fbTxt = string.format("%s x%d -> %s", tr("SENT", "已速递"), actual, addr)
FN.setVaultFeedback("kit_exp", (actual >= wantTotal) and "ok" or "warn", fbTxt, 3.0)
FN.setToast(string.format("%s: %s", tostring(kit.name or "Kit"), fbTxt), 3.2, (actual >= wantTotal) and "ok" or "warn")
FN.printExpressReceipt(recObj, false)
FN.refreshExpressStock()
return true, actual
else
FN.setVaultFeedback("kit_exp", "err", tr("! NO STOCK", "! 缺货/未就绪"), 2.8)
FN.setToast(tr("Kit out of stock or packager busy", "套装库存不足或打包机未就绪"), 3.0, "warn")
return false, 0
end
end
function FN.queueMissingKitItems(kit)
if not kit or type(kit.items) ~= "table" then return 0 end
local added, noRec = 0, 0
for _, entry in ipairs(kit.items) do
local itemId, wantQty = entry[1], tonumber(entry[2]) or 1
local have = uiState.itemCounts[itemId] or 0
if have < wantQty then
local need = wantQty - have
local rIdx, rec = FN.findRecipeIdxByOutput(itemId)
if rIdx and rec and getMissingStation(rec) == nil then
local ok = FN.addToCart(rIdx, need)
if ok then added = added + 1 end
else
noRec = noRec + 1
end
end
end
if added > 0 then
local txt = string.format("%s %d%s", tr("Queued", "已加购"), added, tr(" itm", "项"))
FN.setVaultFeedback("kit_cart", "ok", txt, 2.6)
FN.setToast(kit.name .. ": " .. txt, 3, "ok")
elseif noRec > 0 then
FN.setVaultFeedback("kit_cart", "warn", tr("No recipes", "缺件无配方"), 2.6)
FN.setToast(tr("Missing kit items have no ready recipe", "缺失物品暂无可用配方"), 3, "warn")
else
FN.setVaultFeedback("kit_cart", "ok", tr("All in stock", "库存已齐全"), 2.4)
FN.setToast(tr("All kit items already in stock!", "该套装所有物品库存均充足!"), 2.5, "ok")
end
return added
end
function FN.recordKitFromOutputChest()
if not FN.hasOutputChest() then
FN.setVaultFeedback("kit_rec", "err", tr("! NO CHEST", "! 未设取货箱"), 2.6)
return false
end
local okL, list = pcall(outputChest.wrap.list)
if not okL or not list then return false end
local agg = {}
local order = {}
for _, item in pairs(list) do
if item.name and (item.count or 0) > 0 then
if not agg[item.name] then
agg[item.name] = 0
table.insert(order, item.name)
end
agg[item.name] = agg[item.name] + item.count
end
end
if #order == 0 then
FN.setVaultFeedback("kit_rec", "warn", tr("! CHEST EMPTY", "! 出货箱为空"), 2.6)
FN.setToast(tr("Put kit items into OUTPUT_CHEST first!", "请先把套装物品放入出货箱再录制!"), 3, "warn")
return false
end
local items = {}
for _, id in ipairs(order) do
table.insert(items, { id, agg[id] })
end
local idx = #uiState.customKits + 1
local kName = tr("Custom Kit #", "自定套装 #") .. tostring(idx)
table.insert(uiState.customKits, { name = kName, items = items })
FN.saveCustomKits()
local all = FN.getAllKits()
uiState.kitSelIdx = #all
FN.setVaultFeedback("kit_rec", "ok", tr("SAVED!", "已录制!"), 2.5)
FN.setToast(string.format("%s (%d%s)", kName, #items, tr(" itms", "种物品")), 3, "ok")
return true
end
function FN.intakeFromInputChest()
if role ~= "host" or CONFIG.EXTERNAL_VAULT_NODE or #STORAGES == 0 then return 0 end
local inName = CONFIG.INPUT_CHEST
if not inName or inName == "" or inName == CONFIG.OUTPUT_CHEST then return 0 end
if not inputChest.wrap or inputChest.name ~= inName then
inputChest.name = inName
inputChest.wrap = FN.wrapOpt(inName)
if not inputChest.wrap then return 0 end
end
local ok, list = pcall(inputChest.wrap.list)
if not ok or not list then
inputChest.wrap = FN.wrapOpt(inName)
if not inputChest.wrap then return 0 end
ok, list = pcall(inputChest.wrap.list)
if not ok or not list then return 0 end
end
if next(list) == nil then return 0 end
local movedTotal = 0
for slot, item in pairs(list) do
local remain = item.count or 0
if remain > 0 then
for _, st in ipairs(STORAGES) do
if remain <= 0 then break end
local okP, m = pcall(inputChest.wrap.pushItems, st.name, slot, remain)
if okP and type(m) == "number" and m > 0 then
remain = remain - m
movedTotal = movedTotal + m
end
end
end
end
if movedTotal > 0 then
FN.refreshVaultIndex()
FN.setToast(string.format("%s x%d", tr("Auto-Intake:", "入库箱已静默吸入"), movedTotal), 2.5, "ok")
end
return movedTotal
end
function FN.flushPackagerBuffers(silent)
if role ~= "host" or CONFIG.EXTERNAL_VAULT_NODE then return 0 end
local bufs = FN.getPackagerBufferList()
if #bufs == 0 then return 0 end
local destName = (type(CONFIG.PACKAGER_TARGET) == "string" and CONFIG.PACKAGER_TARGET ~= "")
and CONFIG.PACKAGER_TARGET or CONFIG.OUTPUT_CHEST
if not destName or destName == "" then return 0 end
local movedTotal = 0
for _, bName in ipairs(bufs) do
if bName ~= destName then
local bWrap = packagerBufCache[bName]
if not bWrap then
bWrap = FN.wrapOpt(bName)
packagerBufCache[bName] = bWrap
end
if bWrap and bWrap.list and bWrap.pushItems then
local ok, list = pcall(bWrap.list)
if not ok or not list then
bWrap = FN.wrapOpt(bName)
packagerBufCache[bName] = bWrap
if bWrap and bWrap.list then
ok, list = pcall(bWrap.list)
end
end
if ok and list and next(list) ~= nil then
for slot, item in pairs(list) do
local cnt = item and item.count or 0
if cnt > 0 then
local okP, m = pcall(bWrap.pushItems, destName, slot, cnt)
if okP and type(m) == "number" and m > 0 then
movedTotal = movedTotal + m
end
end
end
end
end
end
end
if movedTotal > 0 then
if FN.invalidateStockSnap then FN.invalidateStockSnap(true) end
uiState.vaultDirty = true
if not silent then
FN.refreshVaultIndex()
FN.setToast(string.format("%s x%d", tr("Express -> Box:", "包裹已秒传至取货箱"), movedTotal), 2.2, "ok")
end
end
return movedTotal
end
function FN.depositFromOutputChest()
if not FN.hasOutputChest() then
FN.setVaultFeedback("deposit", "err", tr("! NO CHEST", "! 未设取货箱"), 2.8)
FN.setToast(tr("Set CONFIG.OUTPUT_CHEST first!", "请先配置 OUTPUT_CHEST!"), 3, "err")
return 0
end
FN.setVaultFeedback("deposit", "busy", tr("DEPOSITING...", "正在存回..."), 5)
local ok, list = pcall(outputChest.wrap.list)
if not ok or not list then
FN.setVaultFeedback("deposit", "err", tr("! CHEST ERR", "! 箱体读取失败"), 2.8)
FN.setToast(tr("Failed to read output chest!", "无法读取出货箱!"), 3, "err")
return 0
end
local hasItems = (next(list) ~= nil)
local grand = 0
for slot, item in pairs(list) do
local moved = 0
for _, st in ipairs(STORAGES) do
local sOk, sList = pcall(st.wrap.list)
local hasSame = false
if sOk and sList then
for _, si in pairs(sList) do
if si.name == item.name then hasSame = true break end
end
end
if hasSame then
moved = moved + (outputChest.wrap.pushItems(st.name, slot) or 0)
if moved >= item.count then break end
end
end
if moved < item.count then
for _, st in ipairs(STORAGES) do
moved = moved + (outputChest.wrap.pushItems(st.name, slot) or 0)
if moved >= item.count then break end
end
end
grand = grand + moved
end
FN.refreshVaultIndex()
if grand > 0 then
FN.setVaultFeedback("deposit", "ok", string.format("%s x%d", tr("STORED", "已存回"), grand), 2.6)
FN.setToast(string.format("%s x%d", tr("Deposited", "已存回主仓"), grand), 3, "ok")
elseif not hasItems then
FN.setVaultFeedback("deposit", "warn", tr("! CHEST EMPTY", "! 出货箱为空"), 2.6)
FN.setToast(tr("Output chest is empty", "出货箱内没有物品"), 2.8, "warn")
else
FN.setVaultFeedback("deposit", "err", tr("! VAULT FULL", "! 主仓空间不足"), 2.8)
FN.setToast(tr("Main storage is full!", "主仓库已满，无法存入!"), 3, "err")
end
return grand
end
function FN.rebuildPadRecipeMap()
local inCart = {}
for _, item in ipairs(uiState.cart or {}) do
if item.recIdx then inCart[item.recIdx] = true end
end
local padToHost, hostToPad = {}, {}
local pIdx = 0
local hugeLib = (#RECIPES > 800)
local seenOut = {}
local cands = {}
for i, rec in ipairs(RECIPES) do
if inCart[i] or FN.isRecipeVisible(rec, true) then
if not hugeLib then
pIdx = pIdx + 1
padToHost[pIdx] = i
hostToPad[i] = pIdx
else
local outK = (rec.output and rec.output ~= "") and rec.output or ("__idx_" .. i)
local pref = (rec.output and RECIPE_BY_OUTPUT) and RECIPE_BY_OUTPUT[rec.output] or nil
local isPref = (pref == nil) or (pref == rec)
if inCart[i] or isPref or (not seenOut[outK]) then
local m = FN.getRecipeMod(rec)
local prio = (inCart[i] and 1000 or 0)
+ (FN.isRecipeFav(rec) and 500 or 0)
+ math.min(200, FN.getRecipeCraftFreq(rec) * 10)
+ ((m == "create" or m == "minecraft" or (uiState.seenMods and uiState.seenMods[m])) and 50 or 0)
+ ((getMissingStation(rec) == nil) and 20 or 0)
if not seenOut[outK] then
seenOut[outK] = { idx = i, prio = prio }
table.insert(cands, seenOut[outK])
elseif inCart[i] or prio > seenOut[outK].prio then
seenOut[outK].idx = i
seenOut[outK].prio = prio
end
end
end
end
end
if hugeLib then
table.sort(cands, function(a, b)
if a.prio ~= b.prio then return a.prio > b.prio end
return a.idx < b.idx
end)
local cap = math.min(#cands, 600)
for k = 1, cap do
local hIdx = cands[k].idx
pIdx = pIdx + 1
padToHost[pIdx] = hIdx
hostToPad[hIdx] = pIdx
end
end
uiState.padToHostIdx = padToHost
uiState.hostToPadIdx = hostToPad
return padToHost, hostToPad
end
function FN.broadcastState(includeRecipes, force)
if role ~= "host" or not wirelessModem then return end
local now = os.clock()
local minGap = (uiState.mode == "run") and 0.25 or 0.60
if not force and not includeRecipes and (now - lastBroadcastTime) < minGap then
return
end
lastBroadcastTime = now
if includeRecipes or not uiState._expTickerChecked then
local _, tkName = FN.findStockTicker()
uiState.expTickerName = tkName
uiState._expTickerChecked = true
end
if includeRecipes then
FN.refreshVaultIndex()
FN.refreshFluidTelemetry()
uiState.padMapDirty = false
FN.rebuildPadRecipeMap()
else
local needRebuild = (uiState.hostToPadIdx == nil) or (uiState.padMapDirty == true)
if not needRebuild then
for _, item in ipairs(uiState.cart or {}) do
if item.recIdx and not uiState.hostToPadIdx[item.recIdx] then
needRebuild = true
break
end
end
end
if needRebuild then
uiState.padMapDirty = false
FN.rebuildPadRecipeMap()
end
end
local mappedCart = {}
for _, item in ipairs(uiState.cart or {}) do
table.insert(mappedCart, {
recIdx = (uiState.hostToPadIdx and uiState.hostToPadIdx[item.recIdx]) or item.recIdx,
qty = item.qty,
})
end
local pkt = {
kind = "factory_state",
expressReady = (uiState.expTickerName ~= nil),
expressAddrs = uiState.expAddrs,
hostMode = uiState.mode,
modLabels = includeRecipes and MOD_CN or nil,
outputDest = uiState.outputDest,
hasChest = FN.hasOutputChest(),
storages = #STORAGES,
tanks = #TANKS,
cart = mappedCart,
cartActive = uiState.cartActive,
cartOrderIdx = uiState.cartOrderIdx,
cartOrderTot = uiState.cartOrderTot,
runGoal = uiState.runGoal,
runCount = uiState.runCount,
runCountMode = uiState.runCountMode,
status = uiState.status,
mainTask = uiState.mainTask,
mainTaskCn = CONFIG.ENABLE_CN_UI and getCnName(uiState.mainTask) or uiState.mainTask,
subTask = uiState.subTask,
progress = uiState.progress,
success = uiState.success,
fail = uiState.fail,
currentBatch = uiState.currentBatch,
elapsedSec = (uiState.mode == "run") and math.max(0, math.floor(now - uiState.runStartTime)) or 0,
stopRequested = uiState.stopRequested,
logs = uiState.logs,
favs = uiState.favRecipes,
vaultFavs = uiState.vaultFavs,
vaultRecent = uiState.vaultRecent,
kinetic = uiState.kinetic,
lowStock = select(2, FN.getStockAlertLists()),
rsLines = uiState.rsStates,
history = (function()
local hOut = {}
for i = 1, math.min(10, #(uiState.jobHistory or {})) do
local it = uiState.jobHistory[i]
table.insert(hOut, {
src = it.src,
name = CONFIG.ENABLE_CN_UI and getCnName(it.name) or it.name,
qty = it.qty,
elapsed = it.elapsed,
result = it.result
})
end
return hOut
end)()
}
if includeRecipes then
local rList = {}
local padList = uiState.padToHostIdx or {}
local runFullDiag = (#padList <= 240)
for k, hostIdx in ipairs(padList) do
if (k % 150) == 0 and FN.yieldTick then FN.yieldTick(0.8) end
local rec = RECIPES[hostIdx]
if rec then
local diag = (runFullDiag and diagnoseRecipeCached) and diagnoseRecipeCached(rec, rec.outCount or 1, true) or nil
local maxC = 0
if diag then
maxC = diag.maxItems or 0
elseif getMissingStation(rec) == nil and FN.isRecipeCraftableNow(rec) then
maxC = rec.outCount or 1
end
table.insert(rList, {
hostIdx = hostIdx,
name = rec.name,
cnName = CN_NAMES[rec.name] or (rec.output and ITEM_CN[rec.output]) or rec.name,
kind = rec.kind,
mod = FN.getRecipeMod(rec),
subcat = FN.getRecipeSubCat(rec),
output = rec.output,
outCount = rec.outCount,
missing = getMissingStation(rec),
maxCraft = maxC,
missSummary = diag and diag.missText or ""
})
end
end
pkt.recipes = rList
pkt.vaultItems = uiState.vaultItems
pkt.vaultUsed = uiState.vaultUsed
pkt.vaultTotal = uiState.vaultTotal
pkt.fluidList = uiState.fluidList
local kList = {}
for kIdx, k in ipairs(FN.getAllKits()) do
local kItems = {}
for _, it in ipairs(k.items) do
table.insert(kItems, {
id = it[1],
name = FN.itemDisplayName(it[1]),
qty = tonumber(it[2]) or 1,
have = uiState.itemCounts[it[1]] or 0
})
end
table.insert(kList, { name = kitDisplayName(k, kIdx), custom = k.custom, items = kItems })
end
pkt.kitList = kList
end
FN.sendWireless(pkt)
end
function FN.applyPalette(target)
if not target or not target.isColor or not target.isColor() then return end
if not target.setPaletteColor then return end
local pal = (THEMES[uiState.themeIdx] or THEMES[1]).palette
for col, hex in pairs(pal) do
pcall(target.setPaletteColor, col, hex)
end
if buffers then
for _, b in pairs(buffers) do
if b and b.target == target and b.win and b.win.setPaletteColor then
for col, hex in pairs(pal) do
pcall(b.win.setPaletteColor, col, hex)
end
end
end
end
end
function FN.applyAllPalettes()
if buffers then
for _, b in pairs(buffers) do
if b and b.win then FN.applyPalette(b.win) end
end
end
FN.applyPalette(term.current())
if monitor then FN.applyPalette(monitor) end
if vaultMonitor then FN.applyPalette(vaultMonitor) end
end
function FN.getBuffer(key, target)
local parent = (key == "term") and term.current() or target
local w, h = parent.getSize()
local b = buffers[key]
if not b or b.target ~= parent or b.w ~= w or b.h ~= h then
local win = window.create(parent, 1, 1, w, h, false)
FN.applyPalette(win)
b = { target = parent, win = win, w = w, h = h }
buffers[key] = b
end
return b.win, w, h
end
function FN.getRecipeMod(rec)
if not rec then return "other" end
if rec._mod then return rec._mod end
local res
if rec.mod and rec.mod ~= "" then
res = tostring(rec.mod):lower()
else
local out = tostring(rec.output or "")
local ns = out:match("^([^:]+):")
res = (ns and ns ~= "") and ns:lower() or "minecraft"
end
rec._mod = res
return res
end
local MOD_CN_DEFAULT = {
minecraft = "原版",
create = "机械动力",
createaddition = "新纪元",
createdieselgenerators = "柴油动力",
create_connected = "机械连接",
create_enchantment_industry = "附魔工业",
create_new_age = "机械新纪元",
create_steam_n_rails = "蒸汽铁轨",
railways = "蒸汽铁轨",
farmersdelight = "农夫乐事",
farm_and_charm = "农庄物语",
kaleidoscope_cookery = "森罗物语",
aeronautics = "航空学",
create_aeronautics = "航空学",
computercraft = "电脑",
cc_tweaked = "电脑",
linguaperipherals = "语言外设",
advancedperipherals = "高级外设",
sophisticatedstorage = "精妙存储",
sophisticatedbackpacks = "精妙背包",
storagedrawers = "储物抽屉",
toms_storage = "汤姆存储",
mekanism = "通用机械",
ae2 = "应用能源",
}
local MOD_EN_DEFAULT = {
minecraft = "MC",
create = "Create",
createaddition = "CA",
farmersdelight = "FD",
aeronautics = "Aero",
create_aeronautics = "Aero",
computercraft = "CC",
}
function FN.getRecipeModLabel(modId)
if modId == "fav" then return tr("*Fav", "★收藏") end
if modId == "recent" then return tr("Recent", "最近") end
if modId == "all" then return tr("All", "全部") end
local low = tostring(modId or ""):lower()
if CONFIG.ENABLE_CN_UI and type(MOD_CN) == "table" and MOD_CN[low] then
return MOD_CN[low]
end
if CONFIG.ENABLE_CN_UI and MOD_CN_DEFAULT[low] then return MOD_CN_DEFAULT[low] end
if MOD_EN_DEFAULT[low] then return MOD_EN_DEFAULT[low] end
local pretty = low:sub(1, 1):upper() .. low:sub(2)
return (#pretty > 8) and pretty:sub(1, 8) or pretty
end
local cachedModsKey, cachedModsVal = nil, nil
function FN.getRecipeMods()
local cKey = tostring(#RECIPES) .. "|" .. tostring(uiState._recViewVer or 0) .. "|"
.. tostring(uiState.onlyCraftable == true) .. "|" .. tostring(uiState.craftableCacheVer or 0)
if cachedModsKey == cKey and cachedModsVal then
return cachedModsVal
end
local seen = {}
local mods = {}
for _, rec in ipairs(RECIPES) do
if FN.isRecipeVisible(rec) then
local m = FN.getRecipeMod(rec)
if not seen[m] then
seen[m] = true
table.insert(mods, m)
end
end
end
table.sort(mods, function(a, b)
if a == "create" then return true end
if b == "create" then return false end
if a == "minecraft" then return true end
if b == "minecraft" then return false end
return a < b
end)
local out = { "fav", "recent", "all" }
for _, m in ipairs(mods) do table.insert(out, m) end
cachedModsKey = cKey
cachedModsVal = out
return out
end
local function computeSubCat(rec)
local id = tostring(rec.output or ""):lower()
local bare = id:match(":(.+)$") or id
local kind = rec.kind or ""
if kind == "smoke" or bare:find("cooked_", 1, true) or bare:find("baked_", 1, true) or bare:find("bread", 1, true)
or bare:find("cake", 1, true) or bare:find("pie", 1, true) or bare:find("cookie", 1, true) or bare:find("stew", 1, true)
or bare:find("soup", 1, true) or bare:find("golden_apple", 1, true) or bare:find("golden_carrot", 1, true)
or bare:find("sugar", 1, true) or bare:find("honey_bottle", 1, true) or bare:find("milk_bucket", 1, true)
or bare:find("chocolate", 1, true) or bare:find("tea", 1, true) or bare:find("dough", 1, true) or bare:find("flour", 1, true) then
return "food"
end
if bare:find("redstone", 1, true) or bare:find("piston", 1, true) or bare:find("observer", 1, true) or bare:find("hopper", 1, true)
or bare:find("dispenser", 1, true) or bare:find("dropper", 1, true) or bare:find("comparator", 1, true) or bare:find("repeater", 1, true)
or bare:find("rail", 1, true) or bare:find("minecart", 1, true) or bare:find("lever", 1, true) or bare:find("button", 1, true)
or bare:find("pressure_plate", 1, true) or bare:find("target", 1, true) or bare:find("tripwire", 1, true) or bare:find("daylight", 1, true)
or bare:find("sculk", 1, true) or bare:find("crafter", 1, true) or bare:find("lamp", 1, true) or bare:find("bulb", 1, true)
or bare:find("shaft", 1, true) or bare:find("cogwheel", 1, true) or bare:find("gear", 1, true) or bare:find("belt", 1, true)
or bare:find("funnel", 1, true) or bare:find("chute", 1, true) or bare:find("depot", 1, true) or bare:find("basin", 1, true)
or bare:find("deployer", 1, true) or bare:find("press", 1, true) or bare:find("mixer", 1, true) or bare:find("saw", 1, true)
or bare:find("crushing", 1, true) or bare:find("spout", 1, true) or bare:find("fan", 1, true) or bare:find("pipe", 1, true)
or bare:find("pump", 1, true) or bare:find("tank", 1, true) or bare:find("valve", 1, true) or bare:find("engine", 1, true)
or bare:find("wheel", 1, true) or bare:find("bearing", 1, true) or bare:find("clutch", 1, true) or bare:find("casing", 1, true)
or bare:find("track", 1, true) or bare:find("mechanism", 1, true) or bare:find("tube", 1, true) or bare:find("burner", 1, true) then
return "tech"
end
if bare:find("sword", 1, true) or bare:find("pickaxe", 1, true) or bare:find("_axe", 1, true) or bare:find("shovel", 1, true)
or bare:find("_hoe", 1, true) or bare:find("helmet", 1, true) or bare:find("chestplate", 1, true) or bare:find("leggings", 1, true)
or bare:find("boots", 1, true) or bare:find("bow", 1, true) or bare:find("arrow", 1, true) or bare:find("shield", 1, true)
or bare:find("shears", 1, true) or bare:find("flint_and_steel", 1, true) or bare:find("fishing_rod", 1, true)
or bare:find("compass", 1, true) or bare:find("clock", 1, true) or bare:find("spyglass", 1, true) or bare:find("brush", 1, true)
or bare:find("mace", 1, true) or bare:find("wrench", 1, true) or bare:find("goggles", 1, true) or bare:find("sand_paper", 1, true)
or bare:find("bucket", 1, true) or bare:find("lead", 1, true) or bare:find("boat", 1, true) then
return "tools"
end
if bare:find("chest", 1, true) or bare:find("barrel", 1, true) or bare:find("furnace", 1, true) or bare:find("smoker", 1, true)
or bare:find("crafting_table", 1, true) or bare:find("anvil", 1, true) or bare:find("enchanting", 1, true) or bare:find("brewing", 1, true)
or bare:find("cauldron", 1, true) or bare:find("beacon", 1, true) or bare:find("bed", 1, true) or bare:find("torch", 1, true)
or bare:find("lantern", 1, true) or bare:find("candle", 1, true) or bare:find("banner", 1, true) or bare:find("sign", 1, true)
or bare:find("shulker", 1, true) or bare:find("bookshelf", 1, true) or bare:find("lectern", 1, true) or bare:find("loom", 1, true)
or bare:find("stonecutter", 1, true) or bare:find("grindstone", 1, true) or bare:find("smithing", 1, true) or bare:find("cartography", 1, true)
or bare:find("composter", 1, true) or bare:find("beehive", 1, true) or bare:find("respawn", 1, true) or bare:find("lodestone", 1, true)
or bare:find("painting", 1, true) or bare:find("item_frame", 1, true) or bare:find("armor_stand", 1, true) or bare:find("flower_pot", 1, true)
or bare:find("jukebox", 1, true) or bare:find("note_block", 1, true) or bare:find("vault", 1, true) then
return "decor"
end
if bare:find("planks", 1, true) or bare:find("slab", 1, true) or bare:find("stairs", 1, true) or bare:find("fence", 1, true)
or bare:find("door", 1, true) or bare:find("trapdoor", 1, true) or bare:find("wall", 1, true) or bare:find("brick", 1, true)
or bare:find("stone", 1, true) or bare:find("deepslate", 1, true) or bare:find("tuff", 1, true) or bare:find("granite", 1, true)
or bare:find("diorite", 1, true) or bare:find("andesite", 1, true) or bare:find("quartz", 1, true) or bare:find("prismarine", 1, true)
or bare:find("purpur", 1, true) or bare:find("basalt", 1, true) or bare:find("terracotta", 1, true) or bare:find("concrete", 1, true)
or bare:find("glass", 1, true) or bare:find("wool", 1, true) or bare:find("carpet", 1, true) or bare:find("copper", 1, true)
or bare:find("wood", 1, true) or bare:find("log", 1, true) or bare:find("hyphae", 1, true) or bare:find("stem", 1, true)
or bare:find("bamboo", 1, true) or bare:find("ladder", 1, true) or bare:find("scaffolding", 1, true) or bare:find("bars", 1, true)
or bare:find("chain", 1, true) or bare:find("moss", 1, true) or bare:find("mud", 1, true) or bare:find("snow", 1, true) or bare:find("ice", 1, true) then
return "build"
end
if kind == "smelt" or bare:find("ingot", 1, true) or bare:find("nugget", 1, true) or bare:find("sheet", 1, true)
or bare:find("dye", 1, true) or bare:find("dust", 1, true) or bare:find("powder", 1, true) or bare:find("coal", 1, true)
or bare:find("charcoal", 1, true) or bare:find("diamond", 1, true) or bare:find("emerald", 1, true) or bare:find("lapis", 1, true)
or bare:find("amethyst", 1, true) or bare:find("netherite", 1, true) or bare:find("blaze", 1, true) or bare:find("ender", 1, true)
or bare:find("paper", 1, true) or bare:find("book", 1, true) or bare:find("stick", 1, true) or bare:find("bone", 1, true)
or bare:find("leather", 1, true) or bare:find("slime", 1, true) or bare:find("magma", 1, true) or bare:find("clay", 1, true)
or bare:find("alloy", 1, true) or bare:find("raw_", 1, true) or bare:find("block", 1, true) then
return "mat"
end
return "misc"
end
function FN.getRecipeSubCat(rec)
if not rec then return "misc" end
if rec.subcat and rec.subcat ~= "" then return rec.subcat end
if rec._subcat then return rec._subcat end
local res = computeSubCat(rec)
rec._subcat = res
return res
end
local SUBCAT_LABELS = {
__ALL__ = { en = "All in Group", cn = "全部展开" },
tech = { en = "Redstone & Tech", cn = "红石与机械" },
tools = { en = "Tools & Gear", cn = "工具与装备" },
build = { en = "Building Blocks", cn = "建筑与石木" },
decor = { en = "Functional", cn = "功能与装饰" },
mat = { en = "Ores & Materials", cn = "矿物与材料" },
food = { en = "Food & Cooking", cn = "食物与烹饪" },
misc = { en = "Other Items", cn = "其他物品" },
}
function FN.getSubCatLabel(subId)
local m = SUBCAT_LABELS[subId]
if m then return tr(m.en, m.cn) end
return tostring(subId or "-")
end
local cachedFoldersKey, cachedFoldersVal = nil, nil
function FN.getRecipeSubFolders()
local modF = uiState.recipeModFilter or "fav"
local fKey = tostring(#RECIPES) .. "|" .. tostring(uiState._recViewVer or 0) .. "|"
.. tostring(uiState.category or "all") .. "|" .. tostring(modF) .. "|"
.. tostring(uiState.onlyCraftable == true) .. "|" .. tostring(uiState.craftableCacheVer or 0)
if cachedFoldersKey == fKey and cachedFoldersVal then
return cachedFoldersVal
end
local kinds = nil
if uiState.category ~= "all" then
for _, c in ipairs(CATEGORIES) do
if c.id == uiState.category then kinds = c.kinds break end
end
end
local counts = {}
local total = 0
for _, rec in ipairs(RECIPES) do
local catOk = FN.isRecipeVisible(rec) and ((uiState.category == "all") or (kinds and kinds[rec.kind]))
local modOk = (modF == "all") or (FN.getRecipeMod(rec) == modF)
if catOk and modOk then
local sc = FN.getRecipeSubCat(rec)
counts[sc] = (counts[sc] or 0) + 1
total = total + 1
end
end
local order = { "tech", "mat", "tools", "decor", "build", "food", "misc" }
local folders = {}
if total > 0 then
table.insert(folders, { id = "__ALL__", count = total })
end
for _, sc in ipairs(order) do
if (counts[sc] or 0) > 0 then
table.insert(folders, { id = sc, count = counts[sc] })
end
end
cachedFoldersKey = fKey
cachedFoldersVal = folders
return folders
end
local cachedFiltKey, cachedFiltVal = nil, nil
function FN.recipeUsesIngredient(rec, targetId)
if not rec or not targetId or targetId == "" then return false end
if rec.base == targetId or rec.held == targetId then return true end
if type(rec.inputs) == "table" then
for _, inp in ipairs(rec.inputs) do
if type(inp) == "table" and inp[1] == targetId then return true end
end
end
if type(rec.fluids) == "table" then
for _, fl in ipairs(rec.fluids) do
if type(fl) == "table" and fl[1] == targetId then return true end
end
end
if type(rec.steps) == "table" then
for _, st in ipairs(rec.steps) do
if type(st) == "table" and (st.item == targetId or st.held == targetId or st.fluid == targetId) then
return true
end
end
end
if type(rec.grid) == "table" then
for r = 1, #rec.grid do
local row = rec.grid[r]
if type(row) == "table" then
if row.item == targetId then return true end
for c = 1, #row do
if row[c] == targetId then return true end
end
end
end
end
return false
end
function FN.getFilteredRecipes()
local q = (uiState.menuSearch or ""):lower()
local modF = uiState.recipeModFilter or "fav"
local subF = uiState.recipeSubCat or ""
local usesId = uiState.menuUsesItem or ""
local filtKey = tostring(#RECIPES) .. "|" .. tostring(uiState._recViewVer or 0) .. "|"
.. tostring(uiState.category or "all") .. "|" .. tostring(modF) .. "|" .. tostring(subF) .. "|"
.. tostring(usesId) .. "|" .. q .. "|" .. tostring(uiState.onlyCraftable == true) .. "|"
.. tostring(uiState.craftableCacheVer or 0) .. "|" .. tostring(CONFIG.ENABLE_CN_UI == true)
if cachedFiltKey == filtKey and cachedFiltVal then
return cachedFiltVal
end
local recentRank = nil
if usesId == "" and modF == "recent" and q == "" then
recentRank = {}
for idx, rName in ipairs(uiState.recentRecipes or {}) do
if not recentRank[rName] then recentRank[rName] = idx end
end
end
local seenByOut = {}
local uniqueList = {}
local langTag = (CONFIG.ENABLE_CN_UI == true)
for i, rec in ipairs(RECIPES) do
local isFav = FN.isRecipeFav(rec)
local pass = false
if usesId ~= "" then
local visOk = FN.isRecipeVisible(rec)
and ((uiState.category == "all") or (FN.getRecipePurpose(rec) == uiState.category))
if visOk and FN.recipeUsesIngredient(rec, usesId) then
pass = true
end
else
local catOk
if modF == "fav" and q == "" then
catOk = FN.isRecipeVisible(rec, true)
elseif modF == "recent" and q == "" then
catOk = FN.isRecipeVisible(rec, true)
else
catOk = FN.isRecipeVisible(rec) and ((uiState.category == "all") or (FN.getRecipePurpose(rec) == uiState.category))
end
local modOk = true
if q == "" then
if modF == "fav" then
modOk = isFav
elseif modF == "recent" then
modOk = (recentRank and recentRank[rec.name] ~= nil)
elseif modF ~= "all" then
modOk = (FN.getRecipeMod(rec) == modF)
end
elseif modF ~= "all" and modF ~= "fav" and modF ~= "recent" then
modOk = (FN.getRecipeMod(rec) == modF)
end
local subOk = true
if q == "" and modF ~= "fav" and modF ~= "recent" and uiState.category == "all" and uiState.recipeSubCat and uiState.recipeSubCat ~= "__ALL__" then
subOk = (FN.getRecipeSubCat(rec) == uiState.recipeSubCat)
end
pass = (catOk and modOk and subOk)
end
if pass then
local matchOk = true
if q ~= "" then
local hay = rec._searchHay
if (not hay) or rec._searchLang ~= langTag then
local lbl = recLabel(rec)
local modId = FN.getRecipeMod(rec)
local modLbl = FN.getRecipeModLabel(modId):lower()
local tag = ((KIND_META[rec.kind] and KIND_META[rec.kind].tag) or ""):lower()
local py = FN.toPinyinInitials(lbl)
hay = lbl:lower() .. "\0" .. (rec.name or ""):lower() .. "\0" .. (rec.output or ""):lower()
.. "\0" .. modId .. "\0" .. modLbl .. "\0" .. tag .. "\0" .. py
rec._searchHay = hay
rec._searchLang = langTag
end
matchOk = (hay:find(q, 1, true) ~= nil)
end
if matchOk then
local outKey = (type(rec.output) == "string" and rec.output ~= "") and ("out:" .. rec.output) or ("idx:" .. tostring(i))
local pref = (rec.output and RECIPE_BY_OUTPUT) and RECIPE_BY_OUTPUT[rec.output] or nil
local rRank = ((pref == rec) and 4 or 0) + ((getMissingStation(rec) == nil) and 2 or 0)
local recRecent = recentRank and (recentRank[rec.name] or 999) or 999
local existing = seenByOut[outKey]
if not existing then
local entry = {
idx = i,
rec = rec,
altCount = 1,
_rRank = rRank,
_isFav = isFav,
_bestRecent = recRecent,
}
seenByOut[outKey] = entry
table.insert(uniqueList, entry)
else
existing.altCount = existing.altCount + 1
if isFav then existing._isFav = true end
if recRecent < existing._bestRecent then existing._bestRecent = recRecent end
if rRank > existing._rRank then
existing.idx = i
existing.rec = rec
existing._rRank = rRank
end
end
end
end
end
local favOut, normOut = {}, {}
local itemsSnap = uiState.itemCounts or {}
for _, e in ipairs(uniqueList) do
local r = e.rec
if r.output and RECIPES_BY_OUTPUT and RECIPES_BY_OUTPUT[r.output] and #RECIPES_BY_OUTPUT[r.output] > 1 then
local _, _, totAlts = FN.getAltRecipeInfo(r)
if totAlts and totAlts > e.altCount then e.altCount = totAlts end
end
if not recentRank then
local freq = FN.getRecipeCraftFreq(r)
local stReady = (getMissingStation(r) == nil) and 1 or 0
local matReady = 0
if stReady == 1 then
if uiState.craftableCache and uiState.craftableCache[r.name] == true then
matReady = 2
else
local okDirect = true
if r.base and (itemsSnap[r.base] or 0) <= 0 then okDirect = false end
if okDirect and type(r.inputs) == "table" then
for k = 1, #r.inputs do
local inp = r.inputs[k]
if inp and (itemsSnap[inp[1]] or 0) < (inp[2] or 1) then
okDirect = false
break
end
end
end
if okDirect then matReady = 1 end
end
end
e._freq = freq
e._ready = stReady * 4 + matReady
end
if e._isFav or recentRank then
table.insert(favOut, e)
else
table.insert(normOut, e)
end
end
if recentRank then
table.sort(favOut, function(a, b)
if a._bestRecent ~= b._bestRecent then return a._bestRecent < b._bestRecent end
return a.idx < b.idx
end)
else
local function cmpSmart(a, b)
if a._freq ~= b._freq then return a._freq > b._freq end
if a._ready ~= b._ready then return a._ready > b._ready end
return a.idx < b.idx
end
table.sort(favOut, cmpSmart)
table.sort(normOut, cmpSmart)
for _, e in ipairs(normOut) do table.insert(favOut, e) end
end
cachedFiltKey = filtKey
cachedFiltVal = favOut
return favOut
end
function FN.getCachedStock(itemId)
if role == "remote" or not itemId then return 0 end
local age = os.clock() - (uiState.lastSnapTime or 0)
local ttl = CONFIG.EXTERNAL_VAULT_NODE and (uiState.vaultDirty and 8 or 30) or 12
if age > ttl then
FN.refreshVaultIndex()
uiState.vaultDirty = false
end
return uiState.itemCounts[itemId] or 0
end
function FN.getCachedFluid(fluidId)
if role == "remote" or not fluidId then return 0 end
local sum = 0
for _, f in ipairs(uiState.fluidList or {}) do
if f.id == fluidId then sum = sum + (f.amount or 0) end
end
return sum
end
function FN.getSelectedStockCached(rec, forceRefresh)
if role == "remote" or not rec then return 0 end
if FN.isFluidRecipe and FN.isFluidRecipe(rec) then
if forceRefresh then FN.refreshFluidTelemetry() end
return FN.getCachedFluid(rec.output)
end
if forceRefresh then FN.refreshVaultIndex() end
return FN.getCachedStock(rec.output)
end
local lastVoiceMsg = ""
local lastVoiceTime = -999
function FN.speak(msg, force)
if role ~= "host" or not CONFIG.ENABLE_VOICE or not narrator or not msg or msg == "" then return end
local now = os.clock()
if not force and msg == lastVoiceMsg and (now - lastVoiceTime) < (CONFIG.VOICE_COOLDOWN or 15) then
return
end
lastVoiceMsg = msg
lastVoiceTime = now
pcall(function()
if narrator.playVoice then
narrator.playVoice(msg, CONFIG.VOICE_RADIUS or 48)
elseif narrator.globalVoice then
narrator.globalVoice(msg)
end
end)
end
