QTY_SLIDER_STEPS = QTY_SLIDER_STEPS or { 1, 4, 8, 12, 16, 24, 32, 48, 64, 80, 96, 112, 128, 160, 192, 224, 256 }
function FN.applyQtySlider(tx, b)
if not b or not tx then return end
local span = math.max(1, (b.x2 or tx) - (b.x1 or tx))
local ratio = math.max(0, math.min(1, (tx - (b.x1 or tx)) / span))
local idx = math.floor(ratio * (#QTY_SLIDER_STEPS - 1) + 0.5) + 1
idx = math.max(1, math.min(#QTY_SLIDER_STEPS, idx))
uiState.targetStock = QTY_SLIDER_STEPS[idx]
end
function FN.moveSelection(delta)
local filtered = FN.getFilteredRecipes()
if #filtered == 0 then return end
local curPos = 1
local curOut = (RECIPES[uiState.selectedIdx] and RECIPES[uiState.selectedIdx].output) or nil
for pos, entry in ipairs(filtered) do
if entry.idx == uiState.selectedIdx then
curPos = pos
break
elseif curOut and curOut ~= "" and entry.rec and entry.rec.output == curOut then
curPos = pos
end
end
local nextPos = math.max(1, math.min(#filtered, curPos + delta))
uiState.selectedIdx = filtered[nextPos].idx
uiState._pinSelected = false
local perPage = uiState._menuPerPage or uiState._menuListRows
if not perPage or perPage < 2 then
local src = monitor or term.current()
local w, h = src.getSize()
local rows = (w >= 48 and h >= 15) and math.max(3, h - 8) or math.max(3, h - 9)
local lW = math.floor((w - 3) * 0.54)
local cols = (w >= 48 and h >= 15 and lW >= 42 and uiState.menuTwoCol ~= false) and 2 or 1
perPage = rows * cols
end
uiState.page = math.floor((nextPos - 1) / perPage) + 1
end
local function resolveRemoteRecIdx(msg)
if type(msg) ~= "table" then return nil end
if type(msg.name) == "string" and msg.name ~= "" then
for i, r in ipairs(RECIPES) do
if r.name == msg.name then return i end
end
end
local idx = tonumber(msg.recIdx)
if not idx then return nil end
if not uiState.padToHostIdx then FN.rebuildPadRecipeMap() end
return (uiState.padToHostIdx and uiState.padToHostIdx[idx]) or idx
end
function FN.handleHostRemoteCmd(msg)
local act = msg.action
if act == "sync_req" then
FN.broadcastState(true, true)
elseif act == "add_cart" then
local hostIdx = resolveRemoteRecIdx(msg)
local _, txt = FN.addToCart(hostIdx, msg.qty)
FN.setToast("Pad: " .. txt, 2.5)
FN.drawUI(true)
elseif act == "cart_clear" then
uiState.cart = {}
FN.drawUI(true)
elseif act == "cart_sub" and msg.idx and uiState.cart[msg.idx] then
local step = uiState.cart[msg.idx].qty > 16 and 16 or 1
uiState.cart[msg.idx].qty = math.max(1, uiState.cart[msg.idx].qty - step)
FN.drawUI(true)
elseif act == "cart_add" and msg.idx and uiState.cart[msg.idx] then
local step = uiState.cart[msg.idx].qty >= 16 and 16 or 1
uiState.cart[msg.idx].qty = uiState.cart[msg.idx].qty + step
FN.drawUI(true)
elseif act == "cart_del" and msg.idx and uiState.cart[msg.idx] then
table.remove(uiState.cart, msg.idx)
FN.drawUI(true)
elseif act == "dest_storage" then
uiState.outputDest = "storage"
FN.drawUI(true)
elseif act == "dest_chest" then
if FN.hasOutputChest() then uiState.outputDest = "chest" end
FN.drawUI(true)
elseif act == "toggle_dest" then
if uiState.outputDest == "storage" and FN.hasOutputChest() then
uiState.outputDest = "chest"
else
uiState.outputDest = "storage"
end
FN.drawUI(true)
elseif act == "rescan" then
FN.scanNetwork()
FN.configureMonitor()
buffers = {}
FN.applyAllPalettes()
uiState.stockCache.idx = -1
FN.broadcastState(true, true)
FN.drawUI(true)
elseif act == "start_cart" then
if #uiState.cart > 0 and #STORAGES > 0 then FN.runCartProduction() end
elseif act == "vault_sync" then
FN.broadcastState(true, true)
elseif act == "vault_pickup" then
if msg.itemId and msg.qty then
FN.deliverToOutputChest(msg.itemId, msg.qty)
FN.broadcastState(true, true)
FN.drawUI(true)
end
elseif act == "express_send" then
if msg.itemId and msg.qty then
local itName = msg.name or FN.itemDisplayName(msg.itemId)
local okExp = FN.sendExpressOrder({ id = msg.itemId, name = itName }, msg.qty, msg.addr, tr("PAD", "PAD远程"))
FN.sendWireless({ kind = "factory_toast", msg = uiState.toast or (okExp and ("已速递 -> " .. tostring(msg.addr or "")) or "速递失败") })
FN.broadcastState(true, true)
FN.drawUI(true)
end
elseif act == "vault_toggle_vfav" then
if msg.itemId then
FN.toggleVaultFav(msg.itemId)
FN.broadcastState(true, true)
FN.drawUI(true)
end
elseif act == "vault_deposit" then
FN.depositFromOutputChest()
FN.broadcastState(true, true)
FN.drawUI(true)
elseif act == "vault_defrag" then
FN.defragmentStorages()
FN.broadcastState(true, true)
FN.drawUI(true)
elseif act == "kit_take" and msg.kitIdx then
local ks = FN.getAllKits()
if ks[msg.kitIdx] then FN.deliverLoadoutKit(ks[msg.kitIdx]) end
FN.broadcastState(true, true)
FN.drawUI(true)
elseif act == "kit_express" and msg.kitIdx then
local ks = FN.getAllKits()
if ks[msg.kitIdx] then
local okK = FN.expressLoadoutKit(ks[msg.kitIdx], msg.addr, tr("PAD", "PAD远程"))
FN.sendWireless({ kind = "factory_toast", msg = uiState.toast or (okK and ("套装已速递 -> " .. tostring(msg.addr or "")) or "套装速递失败") })
end
FN.broadcastState(true, true)
FN.drawUI(true)
elseif act == "kit_cart" and msg.kitIdx then
local ks = FN.getAllKits()
if ks[msg.kitIdx] then FN.queueMissingKitItems(ks[msg.kitIdx]) end
FN.broadcastState(true, true)
FN.drawUI(true)
elseif act == "toggle_fav" and msg.name then
FN.toggleFavorite(msg.name)
FN.broadcastState(false, true)
FN.drawUI(true)
elseif act == "speed_ctrl" and msg.idx then
FN.adjustSpeedController(msg.idx, msg.mode, msg.delta)
FN.broadcastState(true, true)
FN.drawUI(true)
elseif act == "toggle_idle_zero" then
FN.toggleIdleZero()
FN.broadcastState(true, true)
FN.drawUI(true)
elseif act == "dict_req" then
FN.sendDictSync()
elseif act == "stock_dirty" then
if FN.invalidateStockSnap then FN.invalidateStockSnap() end
uiState.stockCache.idx = -1
uiState.vaultDirty = true
elseif act == "add_cart_by_item" and msg.itemId then
local rIdx = FN.findRecipeIdxByOutput(msg.itemId)
if rIdx then
local _, txt = FN.addToCart(rIdx, msg.qty or 1)
FN.setToast("Vault: " .. tostring(txt), 2.5)
FN.broadcastState(true, true)
FN.drawUI(true)
end
elseif act == "start_single" then
local hostIdx = resolveRemoteRecIdx(msg)
local rec = hostIdx and RECIPES[hostIdx] or nil
if rec and getMissingStation(rec) == nil and #STORAGES > 0 then
if msg.qty ~= nil then uiState.targetStock = msg.qty end
FN.runProduction(rec)
end
end
end
function FN.handleButton(id, maxPage, grp)
local isSide = (grp == "vault")
if id:sub(1, 4) == "sel_" then uiState.selectedIdx = tonumber(id:sub(5)) or 1 uiState._pinSelected = false uiState.menuSearching = false return
elseif id:sub(1, 4) == "cat_" then uiState.category = id:sub(5) uiState._pinSelected = false uiState.recipeModPicker = false uiState.page = 1 uiState.menuSearching = false return
elseif id == "rmod_picker_toggle" then
uiState.recipeModPicker = not uiState.recipeModPicker
uiState.page = 1
return
elseif id == "rmod_picker_close" then
uiState.recipeModPicker = false
uiState.page = 1
return
elseif id == "rmod_cycle" or id == "rmod_prev" then
local mods = FN.getRecipeMods()
local cur = uiState.recipeModFilter or "fav"
local curIdx = 1
for i, m in ipairs(mods) do
if m == cur then curIdx = i break end
end
local nextIdx = (id == "rmod_prev") and (((curIdx - 2) % #mods) + 1) or ((curIdx % #mods) + 1)
uiState.recipeModFilter = mods[nextIdx]
uiState.menuUsesItem = nil
uiState.menuUsesIsFluid = false
uiState.recipeModPicker = false
uiState.recipeSubCat = nil
uiState.page = 1
uiState.menuSearching = false
return
elseif id:sub(1, 5) == "rmod_" then
uiState.recipeModFilter = id:sub(6)
uiState.menuUsesItem = nil
uiState.menuUsesIsFluid = false
uiState._pinSelected = false
uiState.recipeModPicker = false
uiState.recipeSubCat = nil
uiState.page = 1
uiState.menuSearching = false
return
elseif id == "rsub_back" then
uiState.recipeSubCat = nil
uiState.page = 1
return
elseif id:sub(1, 5) == "rsub_" then
uiState.recipeSubCat = id:sub(6)
uiState.page = 1
return
elseif id == "m_focus_search" then
if uiState.menuTouchKb then
uiState.menuTouchKb = false
uiState.menuSearching = false
else
uiState.menuTouchKb = true
uiState.menuSearching = true
uiState.recipeModPicker = false
end
return
elseif id == "toggle_touch_kb" then
uiState.menuTouchKb = not uiState.menuTouchKb
uiState.menuSearching = uiState.menuTouchKb
if uiState.menuTouchKb then uiState.recipeModPicker = false end
return
elseif id == "kb_close" then
uiState.menuTouchKb = false
uiState.menuSearching = false
return
elseif id == "kb_bs" then
local ms = uiState.menuSearch or ""
local len = #ms
while len > 0 do
local b = ms:byte(len)
len = len - 1
if b < 128 or b >= 192 then break end
end
uiState.menuSearch = ms:sub(1, len)
uiState._pinSelected = false
uiState.page = 1
return
elseif id:sub(1, 6) == "kb_ch_" then
local ch = id:sub(7)
if ch and #ch > 0 then
uiState.menuSearch = (uiState.menuSearch or "") .. ch
uiState.menuSearching = true
uiState._pinSelected = false
uiState.page = 1
end
return
elseif id == "m_clear_search" then
uiState.menuSearch = ""
if not uiState.menuTouchKb then uiState.menuSearching = false end
uiState._pinSelected = false
uiState.page = 1
return
elseif id == "toggle_grid_cols" then
uiState.menuTwoCol = not (uiState.menuTwoCol ~= false)
uiState.page = 1
return
elseif id == "uses_sel" then
local r = RECIPES[uiState.selectedIdx]
if r and r.output and r.output ~= "" then
if uiState.menuUsesItem == r.output then
uiState.menuUsesItem = nil
uiState.menuUsesIsFluid = false
else
uiState.menuUsesItem = r.output
uiState.menuUsesIsFluid = (FN.isFluidRecipe and FN.isFluidRecipe(r)) == true
uiState.recipeModPicker = false
uiState.menuSearch = ""
uiState._pinSelected = false
end
uiState.page = 1
end
return
elseif id:sub(1, 9) == "uses_ing_" then
local idx = tonumber(id:sub(10))
local u = idx and uiState.usesIngs and uiState.usesIngs[idx]
if u and u.id and u.id ~= "" then
if uiState.menuUsesItem == u.id then
uiState.menuUsesItem = nil
uiState.menuUsesIsFluid = false
else
uiState.menuUsesItem = u.id
uiState.menuUsesIsFluid = (u.isFluid == true)
uiState.recipeModPicker = false
uiState.menuSearch = ""
uiState._pinSelected = false
end
uiState.page = 1
end
return
elseif id == "clear_uses" then
uiState.menuUsesItem = nil
uiState.menuUsesIsFluid = false
uiState.page = 1
return
elseif id == "hide_rec" then
local r = RECIPES[uiState.selectedIdx]
if r then
FN.hideRecipe(r.name)
local f = FN.getFilteredRecipes()
if #f > 0 then uiState.selectedIdx = f[1].idx end
end
return
elseif id == "hide_mod" then
FN.hideMod(uiState.recipeModFilter)
return
elseif id == "unhide_all" then
FN.clearHidden()
return
elseif id == "toggle_craftable" then
uiState.onlyCraftable = not uiState.onlyCraftable
uiState.page = 1
local f = FN.getFilteredRecipes()
if #f > 0 then uiState.selectedIdx = f[1].idx end
FN.setToast(uiState.onlyCraftable and tr("Filter: Craftable only", "已开启：仅显示原料足够的配方") or tr("Filter: All recipes", "已关闭：显示全部配方"), 2.2, "info")
return
elseif id == "cycle_alt_rec" then
local r = RECIPES[uiState.selectedIdx]
if r then FN.cycleAltRecipe(r) end
return
elseif id == "toggle_fav" then
local r = RECIPES[uiState.selectedIdx]
if r then
if role == "remote" then
uiState.favRecipes[r.name] = (not uiState.favRecipes[r.name]) or nil
FN.sendWireless({ kind = "factory_cmd", action = "toggle_fav", name = r.name })
else
FN.toggleFavorite(r.name)
end
end
return
elseif id == "theme" then uiState.themeIdx = (uiState.themeIdx % #THEMES) + 1 FN.applyAllPalettes() return
elseif id == "prev_page" then
local cur = maxPage and math.min(maxPage, uiState.page) or uiState.page
uiState.page = math.max(1, cur - 1)
return
elseif id == "next_page" then
local nxt = uiState.page + 1
uiState.page = maxPage and math.min(maxPage, nxt) or nxt
return
elseif id == "prev_page5" then
local cur = maxPage and math.min(maxPage, uiState.page) or uiState.page
uiState.page = math.max(1, cur - 5)
return
elseif id == "next_page5" then
local nxt = uiState.page + 5
uiState.page = maxPage and math.min(maxPage, nxt) or nxt
return
elseif id:sub(1, 9) == "page_set_" then
local p = tonumber(id:sub(10))
if p then
uiState.page = maxPage and math.max(1, math.min(maxPage, p)) or math.max(1, p)
end
return
elseif id == "t_m16" then uiState.targetStock = math.max(0, uiState.targetStock - 16) return
elseif id == "t_m1" then uiState.targetStock = math.max(0, uiState.targetStock - 1) return
elseif id == "t_p1" then uiState.targetStock = uiState.targetStock + 1 return
elseif id == "t_p16" then uiState.targetStock = uiState.targetStock + 16 return
elseif id == "t_set16" then uiState.targetStock = 16 return
elseif id == "t_set64" then uiState.targetStock = 64 return
elseif id == "t_inf" then uiState.targetStock = 0 return
elseif id == "open_cart" then uiState.mode = "cart" uiState.cartPage = 1 return
elseif id == "close_cart" then uiState.mode = "menu" return
elseif id == "open_auto" then uiState.mode = "auto" uiState.autoPage = 1 return
elseif id == "open_history" then uiState.mode = "history" uiState.histPage = 1 return
elseif id == "close_history" then uiState.mode = "menu" return
elseif id == "h_tab_jobs" then uiState.histTab = "jobs" uiState.histPage = 1 return
elseif id == "h_tab_exp" then uiState.histTab = "express" uiState.histPage = 1 return
elseif id == "h_tab_news" then uiState.histTab = "news" uiState.newsPage = 1 return
elseif id == "h_news_prev" then uiState.newsPage = math.max(1, uiState.newsPage - 1) return
elseif id == "h_news_next" then uiState.newsPage = math.min(2, uiState.newsPage + 1) return
elseif id == "h_toggle_autonews" then
uiState.autoNews = not uiState.autoNews
FN.setToast(uiState.autoNews and tr("Daily Newspaper Auto-Print: ON (06:00)", "每日06:00自动印早报: 已开启") or tr("Daily Newspaper Auto-Print: OFF", "每日自动印早报: 已关闭"), 2.5)
return
elseif id == "h_toggle_printlang" then
uiState.printLang = (uiState.printLang == "en") and "cn" or "en"
FN.setToast((uiState.printLang == "en") and "Print Language: English" or "打印语言: 中文", 2.0)
return
elseif id == "h_print_news" then
FN.printMonetDaily(true)
return
elseif id == "h_toggle_detail" then uiState.histDetail = not uiState.histDetail return
elseif id:sub(1, 10) == "h_exp_sel_" then
local idx = tonumber(id:sub(11))
if idx then
uiState.expHistSelIdx = idx
uiState.histDetail = true
end
return
elseif id == "h_print_sel" then
local sel = uiState.expOrders and uiState.expOrders[uiState.expHistSelIdx]
if sel then
FN.printExpressReceipt(sel, true)
else
FN.setToast(tr("No receipt selected", "请先选择一张快递小票"), 2.0, "warn")
end
return
elseif id == "hist_clear" then
if uiState.histTab == "express" then
uiState.expOrders = {}
uiState.expHistSelIdx = 1
uiState.histPage = 1
FN.setToast(tr("Receipts cleared", "快递小票记录已清空"), 2)
else
uiState.jobHistory = {}
FN.saveJobHistory()
uiState.histPage = 1
FN.setToast(tr("History cleared", "工单历史已清空"), 2)
end
return
elseif id == "h_prev" then uiState.histPage = math.max(1, uiState.histPage - 1) return
elseif id == "h_next" then uiState.histPage = uiState.histPage + 1 return
elseif id == "open_bom" then
uiState.mode = "bom"
uiState.bomViewMode = uiState.bomViewMode or "graph"
uiState.bomPage = 1
uiState.bomRightPage = 1
uiState.bomSelNode = 0
uiState.bomGraphSel = 0
uiState.bomZoomStack = {}
uiState.bomRightTab = nil
uiState.bomVaultPick = false
return
elseif id == "close_bom" then
uiState.mode = "menu"
uiState.bomSelNode = 0
uiState.bomGraphSel = 0
uiState.bomZoomStack = {}
uiState.bomVaultPick = false
return
elseif id == "open_rec_new" then
uiState.recEdit = {
origName = nil,
name = "",
kind = "craft",
output = "",
outCount = 1,
inputs = {},
grid = {{},{},{},{},{}},
palette = {},
brush = nil,
heat = "none",
isCustom = false,
picking = nil,
pickPage = 1,
}
uiState.mode = "recedit"
return
elseif id == "open_rec_edit" then
local r = RECIPES[uiState.selectedIdx]
if r then
if r.kind == "sequence" then
FN.setToast(tr("Sequenced Assembly cannot be edited in visual editor", "序列装配步骤复杂，暂不支持可视化改写"), 3.0, "warn")
return
end
local inpsCopy = {}
local pal, seenP = {}, {}
if r.kind == "deploy" and r.base and r.held then
table.insert(inpsCopy, { r.base, 1 })
table.insert(inpsCopy, { r.held, 1 })
seenP[r.base] = true; table.insert(pal, r.base)
if not seenP[r.held] then seenP[r.held] = true; table.insert(pal, r.held) end
else
for _, inp in ipairs(r.inputs or {}) do
table.insert(inpsCopy, { inp[1], inp[2] or 1 })
if inp[1] and not seenP[inp[1]] then seenP[inp[1]] = true; table.insert(pal, inp[1]) end
end
end
local fluidsCopy = nil
if type(r.fluids) == "table" and #r.fluids > 0 then
fluidsCopy = {}
for _, fl in ipairs(r.fluids) do
if type(fl) == "table" and fl[1] then
table.insert(fluidsCopy, { fl[1], fl[2] or 100 })
end
end
end
local gridCopy = {{},{},{},{},{}}
for _, cell in ipairs(r.grid or {}) do
if cell.row and cell.col and cell.item and gridCopy[cell.row] then
gridCopy[cell.row][cell.col] = cell.item
if not seenP[cell.item] then seenP[cell.item] = true; table.insert(pal, cell.item) end
end
end
uiState.recEdit = {
origName = r.name,
name = r.name,
kind = r.kind or "craft",
output = r.output or "",
outCount = r.outCount or 1,
inputs = inpsCopy,
fluids = fluidsCopy,
base = r.base,
held = r.held,
grid = gridCopy,
palette = pal,
brush = pal[1],
heat = r.heat or "none",
isCustom = (r._custom == true),
picking = nil,
pickPage = 1,
}
uiState.mode = "recedit"
end
return
elseif id == "ed_close" then
uiState.recEdit = nil
uiState.mode = "menu"
return
elseif id == "ed_save" then
local ed = uiState.recEdit
if ed and FN.upsertCustomRecipe and FN.upsertCustomRecipe(ed, ed.origName) then
uiState.recEdit = nil
uiState.mode = "menu"
uiState.recipeModFilter = "all"
uiState.category = "all"
uiState._scrollToSel = true
end
return
elseif id == "ed_del" then
local ed = uiState.recEdit
if ed and ed.origName and FN.deleteCustomRecipe then
FN.deleteCustomRecipe(ed.origName)
uiState.recEdit = nil
uiState.mode = "menu"
end
return
elseif id == "ed_scan" then
if uiState.recEdit and FN.scanChestForEditor then
FN.scanChestForEditor(uiState.recEdit)
end
return
elseif id == "ed_pick_out" then
if uiState.recEdit then
if #(uiState.vaultItems or {}) == 0 and FN.refreshVaultIndex then pcall(FN.refreshVaultIndex) end
uiState.recEdit.picking = "output"
uiState.recEdit.pickPage = 1
end
return
elseif id == "ed_pick_in" then
if uiState.recEdit then
if #(uiState.vaultItems or {}) == 0 and FN.refreshVaultIndex then pcall(FN.refreshVaultIndex) end
uiState.recEdit.picking = "input"
uiState.recEdit.pickPage = 1
end
return
elseif id == "ed_pick_cancel" then
if uiState.recEdit then uiState.recEdit.picking = nil end
return
elseif id == "ed_pick_prev" then
if uiState.recEdit then uiState.recEdit.pickPage = math.max(1, (uiState.recEdit.pickPage or 1) - 1) end
return
elseif id == "ed_pick_next" then
if uiState.recEdit then uiState.recEdit.pickPage = (uiState.recEdit.pickPage or 1) + 1 end
return
elseif id == "ed_out_m1" then
if uiState.recEdit then uiState.recEdit.outCount = math.max(1, (uiState.recEdit.outCount or 1) - 1) end
return
elseif id == "ed_out_p1" then
if uiState.recEdit then uiState.recEdit.outCount = (uiState.recEdit.outCount or 1) + 1 end
return
elseif id == "ed_out_p4" then
if uiState.recEdit then uiState.recEdit.outCount = (uiState.recEdit.outCount or 1) + 4 end
return
elseif id == "ed_out_p16" then
if uiState.recEdit then uiState.recEdit.outCount = (uiState.recEdit.outCount or 1) + 16 end
return
elseif id == "ed_heat" then
if uiState.recEdit then
local cur = uiState.recEdit.heat or "none"
uiState.recEdit.heat = (cur == "none") and "heated" or ((cur == "heated") and "superheated" or "none")
end
return
elseif id:sub(1, 8) == "ed_kind_" then
if uiState.recEdit then uiState.recEdit.kind = id:sub(9) end
return
elseif id:sub(1, 13) == "ed_pick_item_" then
local ed = uiState.recEdit
local idx = tonumber(id:sub(14))
local it = idx and (uiState.vaultItems or {})[idx]
if ed and it and it.id then
if ed.picking == "output" then
ed.output = it.id
if not ed.origName or ed.origName == "" then ed.name = FN.itemDisplayName(it.id) end
else
if ed.kind == "craft" then
ed.palette = ed.palette or {}
local exists = false
for _, pid in ipairs(ed.palette) do if pid == it.id then exists = true break end end
if not exists then table.insert(ed.palette, it.id) end
ed.brush = it.id
else
ed.inputs = ed.inputs or {}
local found = false
for _, inp in ipairs(ed.inputs) do
if inp[1] == it.id then inp[2] = (inp[2] or 1) + 1; found = true; break end
end
if not found then table.insert(ed.inputs, { it.id, 1 }) end
end
end
ed.picking = nil
end
return
elseif id == "ed_grid_clear" then
local ed = uiState.recEdit
if ed then
ed.grid = {{},{},{},{},{}}
if FN.syncEditorGridInputs then FN.syncEditorGridInputs(ed) end
end
return
elseif id == "ed_scan_crafter" then
if uiState.recEdit and FN.scanCrafterForEditor then FN.scanCrafterForEditor(uiState.recEdit) end
return
elseif id == "ed_brush_erase" then
if uiState.recEdit then uiState.recEdit.brush = "__ERASE__" end
return
elseif id:sub(1, 9) == "ed_brush_" then
local ed = uiState.recEdit
local pi = tonumber(id:sub(10))
if ed and pi and ed.palette and ed.palette[pi] then ed.brush = ed.palette[pi] end
return
elseif id:sub(1, 5) == "ed_g_" then
local ed = uiState.recEdit
local r, c = id:match("^ed_g_(%d+)_(%d+)$")
r, c = tonumber(r), tonumber(c)
if ed and r and c and r >= 1 and r <= 5 and c >= 1 and c <= 5 then
ed.grid = ed.grid or {{},{},{},{},{}}
ed.grid[r] = ed.grid[r] or {}
if ed.brush == "__ERASE__" then
ed.grid[r][c] = nil
elseif ed.brush and ed.brush ~= "" then
if ed.grid[r][c] == ed.brush then ed.grid[r][c] = nil else ed.grid[r][c] = ed.brush end
elseif ed.grid[r][c] then
ed.grid[r][c] = nil
else
FN.setToast(tr("Pick a brush (+Item) first!", "请先点「+画笔」选原料（或点「扫台」）"), 2.2, "warn")
end
if FN.syncEditorGridInputs then FN.syncEditorGridInputs(ed) end
end
return
elseif id:sub(1, 8) == "ed_in_m_" then
local idx = tonumber(id:sub(9))
local inp = uiState.recEdit and (uiState.recEdit.inputs or {})[idx]
if inp then inp[2] = math.max(1, (inp[2] or 1) - 1) end
return
elseif id:sub(1, 8) == "ed_in_p_" then
local idx = tonumber(id:sub(9))
local inp = uiState.recEdit and (uiState.recEdit.inputs or {})[idx]
if inp then inp[2] = (inp[2] or 1) + 1 end
return
elseif id:sub(1, 8) == "ed_in_d_" then
local idx = tonumber(id:sub(9))
if uiState.recEdit and uiState.recEdit.inputs and idx then
table.remove(uiState.recEdit.inputs, idx)
end
return
elseif id:sub(1, 8) == "ed_fl_m_" then
local idx = tonumber(id:sub(9))
local fl = uiState.recEdit and (uiState.recEdit.fluids or {})[idx]
if fl then fl[2] = math.max(50, (fl[2] or 250) - (((fl[2] or 250) <= 250) and 50 or 250)) end
return
elseif id:sub(1, 8) == "ed_fl_p_" then
local idx = tonumber(id:sub(9))
local fl = uiState.recEdit and (uiState.recEdit.fluids or {})[idx]
if fl then fl[2] = (fl[2] or 0) + 250 end
return
elseif id:sub(1, 8) == "ed_fl_d_" then
local idx = tonumber(id:sub(9))
if uiState.recEdit and uiState.recEdit.fluids and idx then
table.remove(uiState.recEdit.fluids, idx)
end
return
elseif id == "tree_toggle_view" then
uiState.bomViewMode = (uiState.bomViewMode == "list") and "graph" or "list"
uiState.bomPage = 1
uiState.bomRightPage = 1
uiState.bomSelNode = 0
uiState.bomGraphSel = 0
uiState.bomRightTab = nil
uiState.bomVaultPick = false
return
elseif id == "graph_sel_parent" then
uiState.bomGraphSel = (uiState.bomGraphSel == -1) and 0 or -1
uiState.bomRightTab = nil
uiState.bomRightPage = 1
uiState.bomVaultPick = false
return
elseif id:sub(1, 16) == "graph_sel_child_" then
local cIdx = tonumber(id:sub(17)) or 0
uiState.bomGraphSel = (uiState.bomGraphSel == cIdx) and 0 or cIdx
uiState.bomRightTab = nil
uiState.bomRightPage = 1
uiState.bomVaultPick = false
return
elseif id:sub(1, 13) == "tree_zoom_in_" or id == "tree_zoom_sel" then
local ch = nil
if id == "tree_zoom_sel" then
ch = uiState._activeTreeNode
else
local cIdx = tonumber(id:sub(14)) or 0
local chs = uiState._graphChildren or {}
ch = chs[cIdx]
end
if ch and ch.rec then
uiState.bomZoomStack = uiState.bomZoomStack or {}
table.insert(uiState.bomZoomStack, {
itemId = ch.itemId,
need = ch.need,
tag = ch.tag,
isFluid = (ch.nodeType == "fluid"),
})
uiState.bomPage = 1
uiState.bomGraphSel = 0
uiState.bomRightTab = nil
uiState.bomRightPage = 1
uiState.bomVaultPick = false
end
return
elseif id == "tree_zoom_up" then
if type(uiState.bomZoomStack) == "table" and #uiState.bomZoomStack > 0 then
table.remove(uiState.bomZoomStack)
end
uiState.bomPage = 1
uiState.bomGraphSel = 0
uiState.bomRightTab = nil
uiState.bomRightPage = 1
uiState.bomVaultPick = false
return
elseif id == "b_prev" then uiState.bomPage = math.max(1, (uiState.bomPage or 1) - 1) return
elseif id == "b_next" then uiState.bomPage = (uiState.bomPage or 1) + 1 return
elseif id == "b_rprev" then uiState.bomRightPage = math.max(1, (uiState.bomRightPage or 1) - 1) return
elseif id == "b_rnext" then uiState.bomRightPage = (uiState.bomRightPage or 1) + 1 return
elseif id == "tree_clear_sel" then
uiState.bomSelNode = 0
uiState.bomGraphSel = 0
uiState.bomRightTab = nil
uiState.bomRightPage = 1
uiState.bomVaultPick = false
return
elseif id == "tree_tab_tag" then
uiState.bomRightTab = "tag"
uiState.bomRightPage = 1
return
elseif id == "tree_tab_route" then
uiState.bomRightTab = "route"
uiState.bomRightPage = 1
return
elseif id == "tree_vault_pick_toggle" then
uiState.bomVaultPick = not uiState.bomVaultPick
uiState.bomRightPage = 1
return
elseif id == "tree_reset_tag" then
local nd = uiState._activeTreeNode
if nd and nd.tag then
FN.resetTagIngredient(nd.tag)
uiState.bomVaultPick = false
uiState.bomRightPage = 1
end
return
elseif id:sub(1, 9) == "tree_sel_" then
local idx = tonumber(id:sub(10)) or 0
if uiState.bomSelNode == idx then
uiState.bomSelNode = 0
uiState.bomRightTab = nil
else
uiState.bomSelNode = idx
uiState.bomRightTab = nil
end
uiState.bomRightPage = 1
uiState.bomVaultPick = false
return
elseif id:sub(1, 14) == "tree_pick_tag_" then
local cIdx = tonumber(id:sub(15)) or 0
local nd = uiState._activeTreeNode
local cands = uiState._treeTagCands or {}
local picked = cands[cIdx]
if nd and nd.tag and picked and picked.id then
FN.setTagIngredient(nd.tag, picked.id)
uiState.bomVaultPick = false
end
return
elseif id:sub(1, 16) == "tree_pick_route_" then
local rIdx = tonumber(id:sub(17)) or 0
local nd = uiState._activeTreeNode
local alts = uiState._treeAltRoutes or {}
local picked = alts[rIdx]
if nd and picked and picked.name then
FN.setPreferredRecipe(nd.itemId, picked.name, nd.isRoot)
uiState.bomSelNode = 0
uiState.bomGraphSel = 0
uiState.bomRightTab = nil
uiState.bomRightPage = 1
end
return
elseif id == "open_vault" or id == "open_vault_fld" or id == "open_vault_kin" or id == "open_vault_alrt" then
uiState.mode = "vault"
uiState.vaultSearching = false
if id == "open_vault_fld" then
uiState.vaultSubTab = "fluids"
FN.refreshFluidTelemetry()
elseif id == "open_vault_kin" then
uiState.vaultSubTab = "capacity"
uiState.capView = "kinetic"
uiState.capPage = 1
FN.refreshKineticTelemetry()
elseif id == "open_vault_alrt" then
uiState.vaultSubTab = "capacity"
uiState.capView = "alerts"
uiState.capPage = 1
FN.refreshVaultIndex()
else
if (os.clock() - uiState.lastSnapTime) > 3 then
FN.refreshVaultIndex()
FN.refreshFluidTelemetry()
end
end
return
elseif id == "close_vault" then
uiState.mode = "menu"
uiState.vaultSearching = false
return
elseif id == "v_tab_str" then
if isSide then uiState.secVaultSubTab = "storage" else uiState.vaultSubTab = "storage" end
uiState.vaultSearching = false
FN.refreshVaultIndex()
return
elseif id == "v_tab_fld" then
if isSide then uiState.secVaultSubTab = "fluids" else uiState.vaultSubTab = "fluids" end
uiState.vaultSearching = false
FN.refreshFluidTelemetry()
return
elseif id == "v_tab_cap" then
if isSide then uiState.secVaultSubTab = "capacity" else uiState.vaultSubTab = "capacity" end
uiState.vaultSearching = false
FN.refreshVaultIndex()
FN.refreshKineticTelemetry()
return
elseif id == "v_jump_kin" then
if isSide then
uiState.secVaultSubTab = "capacity"
uiState.secCapView = "kinetic"
else
uiState.vaultSubTab = "capacity"
uiState.capView = "kinetic"
end
uiState.capPage = 1
uiState.vaultSearching = false
FN.refreshKineticTelemetry()
return
elseif id == "v_cap_kin" then
local hasK = (uiState.kinetic and uiState.kinetic.hasAny)
local curV = isSide and uiState.secCapView or uiState.capView
local nxtV
if curV == "storage" then
nxtV = hasK and "kinetic" or "alerts"
elseif curV == "kinetic" then
nxtV = "alerts"
elseif curV == "alerts" then
nxtV = "redstone"
elseif curV == "redstone" then
nxtV = "logs"
else
nxtV = "storage"
end
if isSide then uiState.secCapView = nxtV else uiState.capView = nxtV end
uiState.capPage = 1
FN.refreshKineticTelemetry()
FN.updateRedstoneLines()
return
elseif id:sub(1, 7) == "rs_tog_" then
local idx = tonumber(id:sub(8))
if idx then FN.cycleRedstoneRuleMode(idx) end
return
elseif id == "v_toggle_idle0" then
FN.toggleIdleZero()
return
elseif id == "v_clear_logs" then
uiState.factoryLogs = {}
uiState.capPage = 1
FN.saveFactoryLogs()
FN.setToast(tr("Factory logs cleared", "已清空厂房多日日志缓存"), 2.2, "ok")
return
elseif id == "jump_miss" then
if uiState.jumpMiss then
FN.jumpToItemTarget(uiState.jumpMiss.id, uiState.jumpMiss.qty, uiState.jumpMiss.isFluid)
end
return
elseif id:sub(1, 9) == "swap_tag_" then
local idx = tonumber(id:sub(10))
local entry = idx and uiState.swapTags and uiState.swapTags[idx] or nil
if entry then
FN.cycleTagIngredient(entry.tag, entry.curItem)
end
return
elseif id:sub(1, 9) == "jump_ing_" then
local idx = tonumber(id:sub(10))
local target = idx and uiState.jumpIngs and uiState.jumpIngs[idx] or nil
if target then
FN.jumpToItemTarget(target.id, target.qty, target.isFluid)
end
return
elseif id:sub(1, 3) == "sc_" then
FN.handleSpeedCtrlButton(id)
return
elseif id == "v_toggle_vfav" then
if uiState.vaultSelId then FN.toggleVaultFav(uiState.vaultSelId) end
return
elseif id == "v_toggle_alert" then
if uiState.vaultSelId then
local _, msg = FN.toggleItemAlert(uiState.vaultSelId, uiState.vaultQty)
FN.setToast(msg, 2.5)
end
return
elseif id == "v_tab_kit" then
if isSide then uiState.secVaultSubTab = "kits" else uiState.vaultSubTab = "kits" end
uiState.vaultSearching = false
FN.refreshVaultIndex()
return
elseif id == "v_tab_exp" then
if isSide then uiState.secVaultSubTab = "express" else uiState.vaultSubTab = "express" end
uiState.vaultSearching = false
FN.refreshExpressStock()
return
elseif id:sub(1, 4) == "exp_" then
FN.handleExpressButton(id)
return
elseif id == "v_mod_picker_toggle" then
uiState.vaultModPicker = not uiState.vaultModPicker
uiState.vaultPage = 1
return
elseif id == "v_mod_picker_close" then
uiState.vaultModPicker = false
uiState.vaultPage = 1
return
elseif id == "v_mod_filter" or id == "v_mod_prev" then
local mods = uiState.vaultMods or { "all" }
local cur = 1
for idx, m in ipairs(mods) do if m == uiState.vaultModFilter then cur = idx break end end
local nxt = (id == "v_mod_prev") and (((cur - 2) % #mods) + 1) or ((cur % #mods) + 1)
uiState.vaultModFilter = mods[nxt] or "all"
uiState.vaultModPicker = false
if uiState.vaultSubCat ~= nil then uiState.vaultSubCat = "FOLDERS" end
uiState.vaultPage = 1
return
elseif id:sub(1, 10) == "v_mod_set_" then
uiState.vaultModFilter = id:sub(11)
uiState.vaultModPicker = false
if uiState.vaultSubCat ~= nil then uiState.vaultSubCat = "FOLDERS" end
uiState.vaultPage = 1
return
elseif id == "v_mod_reset" then
uiState.vaultModFilter = "all"
uiState.vaultModPicker = false
uiState.vaultSubCat = nil
uiState.vaultPage = 1
return
elseif id == "v_cat_toggle" then
uiState.vaultSubCat = (uiState.vaultSubCat == nil) and "FOLDERS" or nil
uiState.vaultPage = 1
return
elseif id == "v_sub_back" then
uiState.vaultSubCat = "FOLDERS"
uiState.vaultPage = 1
return
elseif id:sub(1, 6) == "v_sub_" then
uiState.vaultSubCat = id:sub(7)
uiState.vaultPage = 1
return
elseif id == "v_top_hogs" then
uiState.vaultTopHogs = not uiState.vaultTopHogs
uiState.vaultPage = 1
return
elseif id:sub(1, 7) == "vk_sel_" then
local idx = tonumber(id:sub(8))
if idx then uiState.kitSelIdx = idx end
return
elseif id == "v_kit_take" then
local ks = FN.getAllKits()
if ks[uiState.kitSelIdx] then FN.deliverLoadoutKit(ks[uiState.kitSelIdx]) end
return
elseif id == "v_kit_express" then
local ks = FN.getAllKits()
local addrs = (type(uiState.expAddrs) == "table" and #uiState.expAddrs > 0) and uiState.expAddrs or { "工地" }
local addr = addrs[uiState.expAddrIdx] or addrs[1] or "工地"
if ks[uiState.kitSelIdx] then FN.expressLoadoutKit(ks[uiState.kitSelIdx], addr) end
return
elseif id == "v_kit_cart" then
local ks = FN.getAllKits()
if ks[uiState.kitSelIdx] then FN.queueMissingKitItems(ks[uiState.kitSelIdx]) end
return
elseif id == "v_kit_record" then
FN.recordKitFromOutputChest()
return
elseif id == "v_kit_del" then
local ks = FN.getAllKits()
local k = ks[uiState.kitSelIdx]
if k and k.custom and k.customIdx then
table.remove(uiState.customKits, k.customIdx)
FN.saveCustomKits()
uiState.kitSelIdx = math.max(1, uiState.kitSelIdx - 1)
FN.setToast(tr("Custom kit deleted", "已删除自定义套装"), 2.2)
end
return
elseif id == "vc_prev" then uiState.capPage = math.max(1, uiState.capPage - 1) return
elseif id == "vc_next" then uiState.capPage = uiState.capPage + 1 return
elseif id == "v_defrag" then
FN.defragmentStorages()
return
elseif id == "v_toggle_print" then
uiState.autoPrint = not uiState.autoPrint
FN.setToast(uiState.autoPrint and tr("Auto-Print Receipt: ON", "快递自动打单: 已开启") or tr("Auto-Print Receipt: OFF", "快递自动打单: 已关闭"), 2.0)
return
elseif id == "v_refresh" then
FN.loadExternalDict()
FN.scanNetwork()
FN.refreshVaultIndex()
FN.refreshFluidTelemetry()
FN.refreshKineticTelemetry()
FN.setToast(tr("Vault & fluids refreshed!", "仓储与流体已刷新"))
return
elseif id == "v_focus_search" then
uiState.vaultSearching = not uiState.vaultSearching
return
elseif id == "v_clear_search" then
uiState.vaultSearch = ""
uiState.vaultSearching = false
uiState.vaultPage = 1
return
elseif id == "v_toggle_sort" then
uiState.vaultSort = (uiState.vaultSort == "count") and "slots" or ((uiState.vaultSort == "slots") and "name" or "count")
FN.refreshVaultIndex()
return
elseif id == "v_prev" then
local cur = maxPage and math.min(maxPage, uiState.vaultPage) or uiState.vaultPage
uiState.vaultPage = math.max(1, cur - 1)
return
elseif id == "v_next" then
local nxt = uiState.vaultPage + 1
uiState.vaultPage = maxPage and math.min(maxPage, nxt) or nxt
return
elseif id == "vf_prev" then uiState.fluidPage = math.max(1, uiState.fluidPage - 1) return
elseif id == "vf_next" then uiState.fluidPage = uiState.fluidPage + 1 return
elseif id == "vq_m16" then uiState.vaultQty = math.max(1, uiState.vaultQty - 16) return
elseif id == "vq_m1" then uiState.vaultQty = math.max(1, uiState.vaultQty - 1) return
elseif id == "vq_p1" then uiState.vaultQty = uiState.vaultQty + 1 return
elseif id == "vq_p16" then uiState.vaultQty = uiState.vaultQty + 16 return
elseif id == "vq_1" then uiState.vaultQty = 1 return
elseif id == "vq_64" then uiState.vaultQty = 64 return
elseif id == "vq_all" then
for _, it in ipairs(uiState.vaultItems) do
if it.id == uiState.vaultSelId then uiState.vaultQty = it.count break end
end
return
elseif id:sub(1, 6) == "v_sel_" then
local idx = tonumber(id:sub(7))
local f = FN.getFilteredVaultItems()
if idx and f[idx] then
uiState.vaultSelId = f[idx].id
uiState.vaultSearching = false
end
return
elseif id == "v_pickup" then
if uiState.vaultSelId then FN.deliverToOutputChest(uiState.vaultSelId, uiState.vaultQty) end
return
elseif id == "v_deposit" then
FN.depositFromOutputChest()
return
elseif id == "v_craft_cart" then
if uiState.vaultSelId then
local rIdx, rec = FN.findRecipeIdxByOutput(uiState.vaultSelId)
if rIdx and rec then
if role == "remote" then
FN.sendWireless({ kind = "factory_cmd", action = "add_cart", recIdx = rIdx, qty = uiState.vaultQty })
FN.setVaultFeedback("craft_cart", "ok", tr("Queued x", "已加购 x") .. tostring(uiState.vaultQty), 2.2)
else
local ok, msg = FN.addToCart(rIdx, uiState.vaultQty)
FN.setVaultFeedback("craft_cart", ok and "ok" or "err", ok and (tr("Cart +", "已加购 x") .. tostring(uiState.vaultQty)) or msg, 2.2)
FN.setToast(msg, 2.5)
end
end
end
return
elseif id == "v_craft_now" then
if uiState.vaultSelId then
local rIdx, rec = FN.findRecipeIdxByOutput(uiState.vaultSelId)
if rIdx and rec then
if role == "remote" then
FN.sendWireless({ kind = "factory_cmd", action = "start_single", recIdx = rIdx, qty = uiState.vaultQty })
FN.setVaultFeedback("craft_now", "ok", tr("Started!", "已开产!"), 2.0)
else
local missSt = getMissingStation(rec)
if missSt then
FN.setVaultFeedback("craft_now", "err", tr("Need ", "缺工位 ") .. missSt, 2.5)
FN.setToast(tr("Missing station: ", "缺少工位: ") .. missSt, 3)
elseif #STORAGES == 0 then
FN.setVaultFeedback("craft_now", "err", tr("No Storage", "未接仓库"), 2.5)
else
uiState.selectedIdx = rIdx
uiState.targetStock = uiState.vaultQty
FN.setVaultFeedback("craft_now", "ok", tr("Crafting...", "正在补产..."), 2.0)
FN.runProduction(rec)
end
end
end
end
return
elseif id == "close_auto" then uiState.mode = "menu" return
elseif id == "c_prev" then uiState.cartPage = math.max(1, uiState.cartPage - 1) return
elseif id == "c_next" then uiState.cartPage = uiState.cartPage + 1 return
elseif id == "a_prev" then uiState.autoPage = math.max(1, uiState.autoPage - 1) return
elseif id == "a_next" then uiState.autoPage = uiState.autoPage + 1 return
end
if role == "remote" then
local selRec = RECIPES[uiState.selectedIdx]
if id == "rescan" then FN.scanNetwork() FN.sendWireless({ kind = "factory_cmd", action = "sync_req" })
elseif id == "add_cart" then FN.sendWireless({ kind = "factory_cmd", action = "add_cart", recIdx = uiState.selectedIdx, name = selRec and selRec.name or nil, qty = uiState.targetStock })
elseif id == "cart_clear" then FN.sendWireless({ kind = "factory_cmd", action = "cart_clear" })
elseif id:sub(1, 6) == "c_sub_" then FN.sendWireless({ kind = "factory_cmd", action = "cart_sub", idx = tonumber(id:sub(7)) })
elseif id:sub(1, 6) == "c_add_" then FN.sendWireless({ kind = "factory_cmd", action = "cart_add", idx = tonumber(id:sub(7)) })
elseif id:sub(1, 6) == "c_del_" then FN.sendWireless({ kind = "factory_cmd", action = "cart_del", idx = tonumber(id:sub(7)) })
elseif id == "toggle_dest" or id == "dest_storage" or id == "dest_chest" then FN.sendWireless({ kind = "factory_cmd", action = id })
elseif id == "start_cart" then FN.sendWireless({ kind = "factory_cmd", action = "start_cart" })
elseif id == "start" then FN.sendWireless({ kind = "factory_cmd", action = "start_single", recIdx = uiState.selectedIdx, name = selRec and selRec.name or nil, qty = uiState.targetStock })
elseif id == "stop" then uiState.stopRequested = true FN.sendWireless({ kind = "factory_cmd", action = "stop" })
end
return
end
if id == "toggle_dest" then
if uiState.outputDest == "storage" then
if FN.hasOutputChest() then
uiState.outputDest = "chest"
FN.setToast(tr("Output -> Designated Chest", "出货已切换为：指定出货箱"))
else
FN.setToast(tr("Set CONFIG.OUTPUT_CHEST first!", "请先在顶部配置 OUTPUT_CHEST"), 3)
end
else
uiState.outputDest = "storage"
FN.setToast(tr("Output -> Main Storage", "出货已切换为：主仓库"))
end
elseif id == "dest_storage" then
uiState.outputDest = "storage"
elseif id == "dest_chest" then
if FN.hasOutputChest() then uiState.outputDest = "chest"
else FN.setToast(tr("Set CONFIG.OUTPUT_CHEST first!", "请先配置 OUTPUT_CHEST"), 3) end
elseif id == "add_cart" then
local okC, msg = FN.addToCart(uiState.selectedIdx, uiState.targetStock)
if okC and FN.recordCraftFreq and RECIPES[uiState.selectedIdx] then
FN.recordCraftFreq(RECIPES[uiState.selectedIdx], 1)
end
FN.setToast(msg, 2.5)
elseif id == "cart_clear" then
uiState.cart = {}
uiState.cartPage = 1
elseif id:sub(1, 6) == "c_sub_" then
local idx = tonumber(id:sub(7))
if idx and uiState.cart[idx] then
local step = uiState.cart[idx].qty > 16 and 16 or 1
uiState.cart[idx].qty = math.max(1, uiState.cart[idx].qty - step)
end
elseif id:sub(1, 6) == "c_add_" then
local idx = tonumber(id:sub(7))
if idx and uiState.cart[idx] then
local step = uiState.cart[idx].qty >= 16 and 16 or 1
uiState.cart[idx].qty = uiState.cart[idx].qty + step
end
elseif id:sub(1, 6) == "c_del_" then
local idx = tonumber(id:sub(7))
if idx and uiState.cart[idx] then table.remove(uiState.cart, idx) end
elseif id == "auto_master" then
uiState.autoEnabled = not uiState.autoEnabled
FN.saveAutoConfig()
FN.setToast(uiState.autoEnabled and tr("Passive Auto-Stock ON", "被动自动补货已开启") or tr("Passive Auto-Stock OFF", "被动自动补货已关闭"))
elseif id == "auto_add_sel" then
local _, msg = FN.addAutoRule(uiState.selectedIdx, uiState.targetStock)
FN.setToast(msg, 2.5)
elseif id == "auto_check_now" then
if not FN.checkAndRunPassive() then
FN.setToast(tr("All passive stocks OK!", "当前所有被动规则库存充足"), 2.5)
end
elseif id:sub(1, 6) == "a_tog_" then
local idx = tonumber(id:sub(7))
if idx and uiState.autoRules[idx] then
uiState.autoRules[idx].enabled = not uiState.autoRules[idx].enabled
FN.saveAutoConfig()
end
elseif id:sub(1, 6) == "a_sub_" then
local idx = tonumber(id:sub(7))
if idx and uiState.autoRules[idx] then
local step = uiState.autoRules[idx].minStock > 16 and 16 or 1
uiState.autoRules[idx].minStock = math.max(1, uiState.autoRules[idx].minStock - step)
FN.saveAutoConfig()
end
elseif id:sub(1, 6) == "a_add_" then
local idx = tonumber(id:sub(7))
if idx and uiState.autoRules[idx] then
local step = uiState.autoRules[idx].minStock >= 16 and 16 or 1
uiState.autoRules[idx].minStock = uiState.autoRules[idx].minStock + step
FN.saveAutoConfig()
end
elseif id:sub(1, 6) == "a_del_" then
local idx = tonumber(id:sub(7))
if idx and uiState.autoRules[idx] then
table.remove(uiState.autoRules, idx)
FN.saveAutoConfig()
end
elseif id == "start_cart" then
if #uiState.cart > 0 and #STORAGES > 0 then FN.runCartProduction() end
elseif id == "rescan" then
FN.loadExternalDict()
FN.scanNetwork()
FN.configureMonitor()
buffers = {}
FN.applyAllPalettes()
uiState.stockCache.idx = -1
FN.broadcastState(true, true)
FN.setToast(tr("Network rescanned!", "外设网络已重新扫描"))
elseif id == "start" then
local rec = RECIPES[uiState.selectedIdx]
if rec and getMissingStation(rec) == nil and #STORAGES > 0 then
FN.runProduction(rec)
end
end
end
local BOOT_STATIONS = {
{ key = "deploy", label = "Deployer", cn = "机械手" },
{ key = "press", label = "Press", cn = "压板机" },
{ key = "spout", label = "Spout", cn = "注液器" },
{ key = "mix", label = "Mixer", cn = "搅拌盆" },
{ key = "compact", label = "Compactor", cn = "辊压盆" },
{ key = "wash", label = "Wash Fan", cn = "水洗台" },
{ key = "smelt", label = "Smelt Fan", cn = "熔炼台" },
{ key = "smoke", label = "Smoke Fan", cn = "烟熏台" },
{ key = "haunt", label = "Haunt Fan", cn = "缠魂台" },
{ key = "crush", label = "Crusher", cn = "粉碎轮" },
{ key = "saw", label = "Mech Saw", cn = "动力锯" },
{ key = "craft", label = "Crafter 5x5", cn = "5x5合成器" },
{ key = "speedctrl", label = "Speed Ctrl", cn = "转速控制" },
{ key = "printer", label = "CC Printer", cn = "打印机" },
}
function FN.renderBootFrame(win, w, h, boot)
win.setBackgroundColor(colors.black)
win.setTextColor(colors.white)
win.clear()
local padX = (w >= 44) and 3 or 1
local cardW = w - (padX - 1) * 2
local topY = (h >= 19) and 2 or 1
drawText(win, padX, topY, string.rep("\140", cardW), colors.orange, colors.black)
local titleY = topY + 1
local title = ico("", "⚙ ") .. tr("PIXEL FACTORY OS", "莫奈自动加工中心 OS")
local sub = tr("CREATE AUTOMATION CONTROLLER", "机械动力全工位调度系统")
drawText(win, padX + math.floor(math.max(0, cardW - utf8Width(title)) / 2), titleY, title, colors.yellow, colors.black)
drawText(win, padX + math.floor(math.max(0, cardW - utf8Width(sub)) / 2), titleY + 1, sub, colors.brown, colors.black)
local progY = titleY + 3
FN.fillRect(win, padX, progY, cardW, 3, colors.gray)
local pctStr = string.format("%d%%", math.floor(boot.pct * 100 + 0.5))
drawText(win, padX + 1, progY, boot.stepText, colors.white, colors.gray, cardW - #pctStr - 3)
drawText(win, padX + cardW - #pctStr - 1, progY, pctStr, boot.pct >= 1 and colors.lime or colors.orange, colors.gray)
local barW = math.max(4, cardW - 2)
FN.fillRect(win, padX + 1, progY + 1, barW, 1, colors.lightGray)
local fillW = math.floor(barW * math.min(1, math.max(0, boot.pct)) + 0.5)
if fillW > 0 then
FN.fillRect(win, padX + 1, progY + 1, fillW, 1, boot.pct >= 1 and colors.lime or colors.orange)
end
local rescueStr = (boot.rescued > 0)
and string.format("%s %d", tr("Evacuated stuck items:", "已吸出残留物品:"), boot.rescued)
or boot.subText
drawText(win, padX + 1, progY + 2, rescueStr,
boot.rescued > 0 and colors.lime or colors.cyan, colors.gray, cardW - 2)
local gridY = progY + 4
local gridH = h - gridY - 1
if gridH >= 4 then
FN.fillRect(win, padX, gridY, cardW, gridH, colors.gray)
drawCardHeader(win, padX, gridY, cardW, tr(" STATION SWEEP", " 工位巡检与清台"),
string.format("%s:%d %s:%d", tr("Vlt", "仓"), #STORAGES, tr("Tnk", "罐"), #TANKS), colors.brown, colors.orange)
local twoCol = (cardW >= 38)
local maxRows = math.max(1, gridH - 1)
for i, info in ipairs(BOOT_STATIONS) do
local col = twoCol and ((i - 1) % 2) or 0
local row = twoCol and math.floor((i - 1) / 2) or (i - 1)
if row < maxRows then
local colW = twoCol and math.floor((cardW - 3) / 2) or (cardW - 2)
local cx = padX + 1 + col * (colW + 1)
local cy = gridY + 1 + row
local stState = boot.states[info.key]
local dot, dotCol, badge, badgeCol = "\7", colors.lightGray, "...", colors.brown
if stState == "scan" then
dot, dotCol, badge, badgeCol = "\16", colors.yellow, tr("SWEEP", "清理"), colors.yellow
elseif stState == "off" then
dot, dotCol, badge, badgeCol = "-", colors.lightGray, tr("OFF", "未接"), colors.brown
elseif type(stState) == "number" and stState > 0 then
dot, dotCol, badge, badgeCol = "\7", colors.orange, "+" .. stState, colors.orange
elseif stState == "ok" then
dot, dotCol, badge, badgeCol = "\7", colors.lime, tr("CLEAN", "已净"), colors.lime
elseif type(stState) == "string" and stState:sub(1, 4) == "rpm:" then
local rVal = tonumber(stState:sub(5)) or 0
local rStr = (rVal > 0) and ("+" .. tostring(rVal)) or tostring(rVal)
dot = "\7"
dotCol = (rVal < 0) and colors.orange or ((rVal > 0) and colors.cyan or colors.lightGray)
badge = rStr .. "R"
badgeCol = dotCol
elseif type(stState) == "string" and stState:sub(1, 3) == "pr:" then
local pCnt, iCnt = stState:match("^pr:(%d+):(%d+)$")
pCnt, iCnt = tonumber(pCnt) or 0, tonumber(iCnt) or 0
dot = "\7"
if pCnt <= 0 and iCnt <= 0 then
dotCol, badge, badgeCol = colors.red, tr("EMPTY", "缺纸墨"), colors.red
elseif pCnt <= 0 then
dotCol, badge, badgeCol = colors.orange, tr("NOPAP", "缺纸"), colors.orange
elseif iCnt <= 0 then
dotCol, badge, badgeCol = colors.orange, tr("NOINK", "缺墨"), colors.orange
else
dotCol = (pCnt < 8 or iCnt < 8) and colors.yellow or colors.lime
badge = string.format("%d/%d", pCnt, iCnt)
badgeCol = dotCol
end
end
local lbl = CONFIG.ENABLE_CN_UI and info.cn or info.label
local bw = utf8Width(badge)
drawText(win, cx, cy, dot, dotCol, colors.gray)
drawText(win, cx + 2, cy, lbl, stState == "off" and colors.brown or colors.white, colors.gray, colW - bw - 3)
drawText(win, cx + colW - bw, cy, badge, badgeCol, colors.gray)
end
end
end
local wl = wirelessModem and ("WL:" .. CONFIG.WIRELESS_CHANNEL) or "WL:Off"
local foot = string.format("%s  %s:%d  %s:%d", wl, tr("Rules", "被动"), #uiState.autoRules, tr("Rec", "配方"), #RECIPES)
drawText(win, padX + math.floor(math.max(0, cardW - utf8Width(foot)) / 2), h, foot, colors.brown, colors.black, cardW)
end
function FN.drawBoot(boot)
local fn = function(win, w, h) FN.renderBootFrame(win, w, h, boot) end
renderTo("term", term, fn)
if monitor then renderTo("monitor", monitor, fn) end
end
function FN.runBootSequence()
if role ~= "host" then return end
local boot = {
pct = 0.05,
stepText = tr("Initializing core...", "正在初始化系统..."),
subText = tr("Mounting storage & fluid network...", "挂载仓储与流体网络..."),
rescued = 0,
states = {}
}
FN.drawBoot(boot)
sleep(0.18)
boot.pct = 0.22
boot.stepText = tr("Storage & network online", "仓储与网络已就绪")
boot.subText = string.format("%s:%d  %s:%d%s",
tr("Vaults", "保险库"), #STORAGES, tr("Tanks", "储罐"), #TANKS,
(#SPEED_CONTROLLERS > 0) and string.format("  %s:%d", tr("Ctrl", "调速"), #SPEED_CONTROLLERS) or "")
FN.drawBoot(boot)
sleep(0.20)
local totalSt = #BOOT_STATIONS
for i, info in ipairs(BOOT_STATIONS) do
boot.pct = 0.25 + (i / totalSt) * 0.70
if info.key == "speedctrl" then
if #SPEED_CONTROLLERS > 0 then
boot.states[info.key] = "scan"
boot.stepText = tr("Checking ", "检测动力: ") .. (CONFIG.ENABLE_CN_UI and info.cn or info.label)
boot.subText = string.format(tr("Found %d speed controller(s)...", "已接入 %d 个转速控制器..."), #SPEED_CONTROLLERS)
FN.drawBoot(boot)
sleep(0.06)
local okT, tgt = pcall(SPEED_CONTROLLERS[1].wrap.getTargetSpeed)
if okT and type(tgt) == "number" then
local tRpm = math.floor(tgt + (tgt >= 0 and 0.5 or -0.5))
boot.states[info.key] = "rpm:" .. tostring(tRpm)
else
boot.states[info.key] = "ok"
end
FN.drawBoot(boot)
sleep(0.07)
else
boot.states[info.key] = "off"
FN.drawBoot(boot)
sleep(0.03)
end
elseif info.key == "printer" then
local pr = peripheral.find("printer")
if pr then
boot.states[info.key] = "scan"
boot.stepText = tr("Checking ", "检测外设: ") .. (CONFIG.ENABLE_CN_UI and info.cn or info.label)
boot.subText = tr("Reading paper & ink level...", "读取打印机纸张与墨水余量...")
FN.drawBoot(boot)
sleep(0.06)
local okP, pap = pcall(pr.getPaperLevel)
local okI, ink = pcall(pr.getInkLevel)
pap = (okP and tonumber(pap)) or 0
ink = (okI and tonumber(ink)) or 0
boot.states[info.key] = string.format("pr:%d:%d", pap, ink)
boot.subText = string.format(tr("Printer online (Paper:%d Ink:%d)", "打印机已在线 (纸:%d 墨:%d)"), pap, ink)
FN.drawBoot(boot)
sleep(0.07)
else
boot.states[info.key] = "off"
FN.drawBoot(boot)
sleep(0.03)
end
else
local ready = FN.isStationReady(info.key)
if ready then
boot.states[info.key] = "scan"
boot.stepText = tr("Sweeping ", "巡检清台: ") .. (CONFIG.ENABLE_CN_UI and info.cn or info.label)
boot.subText = tr("Checking for stuck materials...", "检查残留卡住的物料...")
FN.drawBoot(boot)
local got = FN.cleanSingleStation(STATIONS[info.key])
boot.rescued = boot.rescued + got
boot.states[info.key] = (got > 0) and got or "ok"
FN.drawBoot(boot)
sleep(0.07)
else
boot.states[info.key] = "off"
FN.drawBoot(boot)
sleep(0.03)
end
end
end
boot.pct = 1.0
boot.stepText = tr("System Ready!", "自检完成，系统就绪!")
boot.subText = (boot.rescued > 0)
and string.format("%s %d", tr("Recovered stuck items:", "已回收残留物品:"), boot.rescued)
or tr("All workstations verified clean", "所有工位均已清空")
FN.drawBoot(boot)
if boot.rescued > 0 then
FN.speak(string.format("开机自检完成，已清理工位残留物品%d个", boot.rescued), true)
FN.setToast(string.format("%s %d", tr("Boot rescued:", "开机回收残留:"), boot.rescued), 5)
else
FN.speak("万能自动加工中心已就绪", true)
FN.setToast(tr("Boot complete: all clean", "开机自检完成：工位已清空"), 3)
end
sleep(0.6)
end
FN.configureMonitor()
FN.applyAllPalettes()
if role == "remote" then
FN.sendWireless({ kind = "factory_cmd", action = "sync_req" })
else
FN.loadIdleZeroState()
FN.runBootSequence()
FN.refreshVaultIndex()
FN.refreshFluidTelemetry()
FN.refreshKineticTelemetry()
if uiState.idleZeroEnabled then FN.sleepSpeedControllers(true) end
if FN.applySmartDefaultRecipeTab then FN.applySmartDefaultRecipeTab() end
end
FN.drawUI(true)
local function getIntakeSec() return math.max(0.5, tonumber(CONFIG.INTAKE_INTERVAL) or 2) end
local function getAutoSec() return math.max(1.0, tonumber(CONFIG.AUTO_CHECK_INTERVAL) or 5) end
local function getPackagerSec() return FN.getPackagerSec() end
local autoTimer = (role == "host") and os.startTimer(getAutoSec()) or nil
local intakeTimer = (role == "host" and not CONFIG.EXTERNAL_VAULT_NODE) and os.startTimer(getIntakeSec()) or nil
local pkgTimer = (role == "host" and (not CONFIG.EXTERNAL_VAULT_NODE) and FN.hasPackagerBuffers()) and os.startTimer(getPackagerSec()) or nil
local autoArmedAt = os.clock()
local intakeArmedAt = os.clock()
local pkgArmedAt = os.clock()
local function rearmHostTimers(evElapsed)
if role ~= "host" then return end
local now = os.clock()
local inSec = getIntakeSec()
local auSec = getAutoSec()
if (not CONFIG.EXTERNAL_VAULT_NODE) and FN.hasPackagerBuffers() then
local pkSec = getPackagerSec()
if (now - pkgArmedAt) >= pkSec then
if pkgTimer and os.cancelTimer then pcall(os.cancelTimer, pkgTimer) end
if uiState.mode ~= "run" then
local moved = FN.flushPackagerBuffers(false)
if moved > 0 then FN.drawUI(true) end
end
pkgTimer = os.startTimer(pkSec)
pkgArmedAt = os.clock()
elseif evElapsed >= 0.04 or not pkgTimer then
if pkgTimer and os.cancelTimer then pcall(os.cancelTimer, pkgTimer) end
local rem = math.max(0.2, pkSec - (now - pkgArmedAt))
pkgTimer = os.startTimer(rem)
end
elseif pkgTimer then
if os.cancelTimer then pcall(os.cancelTimer, pkgTimer) end
pkgTimer = nil
end
if not CONFIG.EXTERNAL_VAULT_NODE then
if (now - intakeArmedAt) >= inSec then
if intakeTimer and os.cancelTimer then pcall(os.cancelTimer, intakeTimer) end
if CONFIG.INPUT_CHEST and CONFIG.INPUT_CHEST ~= "" and uiState.mode ~= "run" then
local moved = FN.intakeFromInputChest()
if moved > 0 then FN.drawUI(true) end
end
intakeTimer = os.startTimer(inSec)
intakeArmedAt = os.clock()
elseif evElapsed >= 0.04 or not intakeTimer then
if intakeTimer and os.cancelTimer then pcall(os.cancelTimer, intakeTimer) end
local rem = math.max(0.2, inSec - (now - intakeArmedAt))
intakeTimer = os.startTimer(rem)
end
elseif intakeTimer then
if os.cancelTimer then pcall(os.cancelTimer, intakeTimer) end
intakeTimer = nil
end
if (now - autoArmedAt) >= auSec then
if autoTimer and os.cancelTimer then pcall(os.cancelTimer, autoTimer) end
autoTimer = os.startTimer(auSec)
autoArmedAt = os.clock()
elseif evElapsed >= 0.04 or not autoTimer then
if autoTimer and os.cancelTimer then pcall(os.cancelTimer, autoTimer) end
local rem = math.max(0.5, auSec - (now - autoArmedAt))
autoTimer = os.startTimer(rem)
end
end
if role == "host" then FN.loadFactoryLogs() end
if role == "host" then
for _, bbPath in ipairs({ "/miner_blackbox_last.dat", "/disk/miner_blackbox_last.dat", "/disk2/miner_blackbox_last.dat" }) do
if fs.exists(bbPath) then
local bf = fs.open(bbPath, "r")
if bf then
local okB, bData = pcall(textutils.unserialize, bf.readAll())
bf.close()
if okB and type(bData) == "table" then
uiState.minerSummary = bData
break
end
end
end
end
end
while true do
local ev, p1, p2, p3, p4 = os.pullEvent()
local evStartClock = os.clock()
if ev == "timer" and p1 == feedbackTimer then
feedbackTimer = nil
FN.drawUI(false)
elseif ev == "timer" and p1 == pkgTimer then
if role == "host" and uiState.mode ~= "run" and FN.hasPackagerBuffers() then
local moved = FN.flushPackagerBuffers(false)
if moved > 0 then FN.drawUI(true) end
end
pkgTimer = (role == "host" and FN.hasPackagerBuffers()) and os.startTimer(getPackagerSec()) or nil
pkgArmedAt = os.clock()
elseif ev == "timer" and p1 == intakeTimer then
if role == "host" and CONFIG.INPUT_CHEST and CONFIG.INPUT_CHEST ~= "" and uiState.mode ~= "run" then
local moved = FN.intakeFromInputChest()
if moved > 0 then FN.drawUI(true) end
end
intakeTimer = os.startTimer(getIntakeSec())
intakeArmedAt = os.clock()
elseif ev == "timer" and p1 == autoTimer then
FN.checkDailyNewspaper()
if role == "host" and uiState.mode ~= "run" then
local extVault = (CONFIG.EXTERNAL_VAULT_NODE == true)
if not extVault then
FN.refreshVaultIndex()
pcall(FN.tickBoilerFuelers, false)
FN.sleepSpeedControllers(false)
FN.refreshKineticTelemetry()
else
local snapAge = os.clock() - (uiState.lastSnapTime or 0)
if uiState.autoEnabled or (uiState.vaultDirty and snapAge >= 15) or snapAge >= 30 then
FN.refreshVaultIndex()
uiState.vaultDirty = false
end
FN.sleepSpeedControllers(false)
if uiState.mode == "vault" or uiState.screensaver then
FN.refreshKineticTelemetry()
end
end
if uiState.mode == "menu" and not uiState.menuSearching and not uiState.menuTouchKb and not uiState.screensaver then
if (os.clock() - (uiState.lastUserAct or 0)) >= (uiState.saverIdleSec or 180) then
uiState.screensaver = true
FN.drawUI(false)
end
end
if uiState.screensaver then
FN.drawUI(false)
elseif (uiState.mode == "vault" and uiState.vaultSubTab == "fluids") or (vaultMonitor and uiState.secVaultSubTab == "fluids") then
FN.refreshFluidTelemetry()
FN.drawUI(false)
elseif uiState.mode == "auto" or ((not extVault) and uiState.kinetic and uiState.kinetic.hasAny) then
FN.drawUI(false)
end
if uiState.autoEnabled then
FN.checkAndRunPassive()
end
end
autoTimer = os.startTimer(getAutoSec())
autoArmedAt = os.clock()
elseif ev == "monitor_touch" or ev == "mouse_click" then
uiState.lastUserAct = os.clock()
if uiState.screensaver and not (ev == "monitor_touch" and vaultMonitorName and p1 == vaultMonitorName) then
uiState.screensaver = false
FN.drawUI(false)
else
local btns, grp = nil, "term"
if ev == "monitor_touch" then
if vaultMonitorName and p1 == vaultMonitorName then
btns, grp = uiState.vaultMonButtons, "vault"
elseif monitorName and p1 == monitorName then
btns, grp = uiState.monButtons, "main"
end
else
btns, grp = uiState.termButtons, "term"
end
if btns then
local tx, ty = p2, p3
for _, b in ipairs(btns) do
if tx >= b.x1 and tx <= b.x2 and ty >= b.y1 and ty <= b.y2 then
local skipDup = false
if ev == "monitor_touch" then
local nowT = os.clock()
local lt = uiState.lastTouch
if lt and lt.grp == grp and lt.btn == b.id and (nowT - lt.t) < 0.16 then
skipDup = true
else
uiState.lastTouch = { grp = grp, btn = b.id, t = nowT }
end
end
if not skipDup then
local needSync = (b.id == "add_cart" or b.id == "cart_clear" or b.id:sub(1, 2) == "c_"
or b.id == "toggle_dest" or b.id == "dest_storage" or b.id == "dest_chest"
or b.id == "rescan" or b.id == "v_pickup" or b.id == "v_deposit" or b.id == "v_defrag" or b.id == "v_craft_cart" or b.id == "v_craft_now" or b.id == "v_kit_take" or b.id == "v_kit_express" or b.id == "v_toggle_print" or b.id == "v_kit_cart" or b.id == "v_kit_record" or b.id == "v_kit_del" or b.id == "v_toggle_alert" or b.id == "toggle_fav")
if b.id == "qty_slider" then
FN.applyQtySlider(tx, b)
else
FN.handleButton(b.id, b.maxPage, grp)
end
FN.drawUI(needSync)
end
break
end
end
end
end
elseif ev == "mouse_drag" then
uiState.lastUserAct = os.clock()
if uiState.mode == "menu" and not uiState.screensaver then
local tx, ty = p2, p3
for _, b in ipairs(uiState.termButtons or {}) do
if b.id == "qty_slider" and tx >= b.x1 and tx <= b.x2 and ty >= b.y1 and ty <= b.y2 then
FN.applyQtySlider(tx, b)
FN.drawUI(false)
break
end
end
end
elseif ev == "mouse_scroll" then
uiState.lastUserAct = os.clock()
if uiState.screensaver then
uiState.screensaver = false
FN.drawUI(false)
else
if uiState.mode == "menu" then
if uiState.recipeModPicker == true then
local maxP = uiState._menuTotalPages or 99
uiState.page = math.max(1, math.min(maxP, (uiState.page or 1) + p1))
else
FN.moveSelection(p1 * (uiState._menuCols or 1))
end
FN.drawUI()
elseif uiState.mode == "cart" then
uiState.cartPage = math.max(1, uiState.cartPage + p1)
FN.drawUI()
elseif uiState.mode == "auto" then
uiState.autoPage = math.max(1, uiState.autoPage + p1)
FN.drawUI()
elseif uiState.mode == "history" then
uiState.histPage = math.max(1, uiState.histPage + p1)
FN.drawUI()
elseif uiState.mode == "bom" then
uiState.bomPage = math.max(1, uiState.bomPage + p1)
FN.drawUI()
elseif uiState.mode == "vault" then
if uiState.vaultSubTab == "storage" then
uiState.vaultPage = math.max(1, uiState.vaultPage + p1)
elseif uiState.vaultSubTab == "capacity" then
uiState.capPage = math.max(1, uiState.capPage + p1)
else
uiState.fluidPage = math.max(1, uiState.fluidPage + p1)
end
FN.drawUI()
end
end
elseif ev == "disk" and role == "host" then
if FN.importBlackBoxDisk(p1) then
FN.drawUI()
end
elseif ev == "monitor_resize" or ev == "term_resize" then
buffers = {}
FN.applyAllPalettes()
FN.drawUI()
elseif ev == "modem_message" and p2 == CONFIG.WIRELESS_CHANNEL and type(p4) == "table" then
local msg = p4
if role == "host" and msg.kind == "miner_hub_summary" then
uiState.minerSummary = msg
elseif role == "host" and msg.kind == "miner_alert" and type(msg.msg) == "string" then
FN.recordFactoryLog("矿队", msg.msg, msg.level or "warn")
elseif role == "host" and msg.kind == "factory_cmd" then
FN.handleHostRemoteCmd(msg)
elseif role == "remote" and msg.kind == "factory_state" then
uiState.hostSynced = true
uiState.outputDest = msg.outputDest or uiState.outputDest
uiState.remoteHasChest = msg.hasChest == true
uiState.remoteStorages = msg.storages or 0
uiState.remoteTanks = msg.tanks or 0
uiState.cart = msg.cart or {}
uiState.cartActive = msg.cartActive == true
uiState.cartOrderIdx = msg.cartOrderIdx or 0
uiState.cartOrderTot = msg.cartOrderTot or 0
uiState.runGoal = msg.runGoal or 0
uiState.runCount = msg.runCount or 0
uiState.runCountMode = msg.runCountMode or "stock"
uiState.status = msg.status or "Ready"
uiState.mainTask = msg.mainTask or "-"
uiState.subTask = msg.subTask or "-"
uiState.progress = msg.progress or "Idle"
uiState.success = msg.success or 0
uiState.fail = msg.fail or 0
uiState.currentBatch = msg.currentBatch or 1
uiState.elapsedSec = msg.elapsedSec or 0
uiState.stopRequested = msg.stopRequested == true
uiState.logs = msg.logs or {}
if type(msg.favs) == "table" then uiState.favRecipes = msg.favs end
if msg.mainTask and msg.mainTaskCn and msg.mainTaskCn ~= "" then
CN_NAMES[msg.mainTask] = msg.mainTaskCn
end
if msg.recipes then
RECIPES = msg.recipes
for _, r in ipairs(RECIPES) do
if r.name and r.cnName and r.cnName ~= "" then
CN_NAMES[r.name] = r.cnName
end
end
if uiState.selectedIdx > #RECIPES then uiState.selectedIdx = 1 end
end
if msg.hostMode == "run" then
uiState.mode = "run"
elseif uiState.mode == "run" then
uiState.mode = "menu"
end
FN.drawUI()
end
elseif ev == "char" or ev == "paste" then
local txtIn = tostring(p1 or "")
if uiState.vaultSearching then
uiState.vaultSearch = uiState.vaultSearch .. txtIn
uiState.vaultPage = 1
if uiState.mode == "vault" then FN.drawUI() else FN.redrawVaultImmediate() end
elseif uiState.mode == "menu" and uiState.menuSearching then
uiState.menuSearch = uiState.menuSearch .. txtIn
uiState.page = 1
FN.drawUI()
end
elseif ev == "key" then
uiState.lastUserAct = os.clock()
if uiState.screensaver then
uiState.screensaver = false
FN.drawUI(false)
elseif uiState.vaultSearching and uiState.mode ~= "vault" then
if p1 == keys.backspace then
local s = uiState.vaultSearch
local len = #s
while len > 0 do
local b = s:byte(len)
len = len - 1
if b < 128 or b >= 192 then break end
end
uiState.vaultSearch = s:sub(1, len)
uiState.vaultPage = 1
FN.redrawVaultImmediate()
elseif p1 == keys.enter or p1 == keys.escape then
uiState.vaultSearching = false
FN.redrawVaultImmediate()
end
elseif uiState.mode == "menu" and not uiState.menuSearching and p1 == keys.s then
uiState.screensaver = true
FN.drawUI(false)
elseif uiState.mode == "run" and role == "remote" and p1 == keys.q then
FN.handleButton("stop")
FN.drawUI()
elseif uiState.mode == "cart" then
if p1 == keys.c or p1 == keys.backspace or p1 == keys.q then
FN.handleButton("close_cart")
FN.drawUI()
elseif p1 == keys.enter then
FN.handleButton("start_cart")
FN.drawUI()
end
elseif uiState.mode == "auto" then
if p1 == keys.p or p1 == keys.backspace or p1 == keys.q then
FN.handleButton("close_auto")
FN.drawUI()
end
elseif uiState.mode == "vault" then
if uiState.vaultSearching then
if p1 == keys.backspace then
local s = uiState.vaultSearch
local len = #s
while len > 0 do
local b = s:byte(len)
len = len - 1
if b < 128 or b >= 192 then break end
end
uiState.vaultSearch = s:sub(1, len)
uiState.vaultPage = 1
FN.drawUI()
elseif p1 == keys.enter or p1 == keys.escape then
uiState.vaultSearching = false
FN.drawUI()
end
else
if p1 == keys.escape or p1 == keys.q then
FN.handleButton("close_vault")
FN.drawUI()
elseif p1 == keys.slash then
uiState.vaultSubTab = "storage"
uiState.vaultSearching = true
FN.drawUI()
elseif p1 == keys.tab then
FN.handleButton(uiState.vaultSubTab == "storage" and "v_tab_fld" or (uiState.vaultSubTab == "fluids" and "v_tab_cap" or "v_tab_str"))
FN.drawUI()
end
end
elseif uiState.mode == "menu" then
if uiState.menuSearching then
if p1 == keys.backspace then
local ms = uiState.menuSearch
local len = #ms
while len > 0 do
local b = ms:byte(len)
len = len - 1
if b < 128 or b >= 192 then break end
end
uiState.menuSearch = ms:sub(1, len)
uiState.page = 1
FN.drawUI()
elseif p1 == keys.enter or p1 == keys.escape then
uiState.menuSearching = false
if p1 == keys.escape then uiState.menuTouchKb = false end
FN.drawUI()
end
elseif p1 == keys.slash then
uiState.menuSearching = true
FN.drawUI()
elseif p1 == keys.u then
FN.handleButton("uses_sel")
FN.drawUI()
elseif p1 == keys.f then
FN.handleButton("toggle_fav")
FN.drawUI(true)
elseif p1 == keys.h or p1 == keys.delete then
FN.handleButton("hide_rec")
FN.drawUI(true)
elseif p1 == keys.up then
FN.moveSelection(-(uiState._menuCols or 1))
FN.drawUI()
elseif p1 == keys.down then
FN.moveSelection(uiState._menuCols or 1)
FN.drawUI()
elseif p1 == keys.left then
FN.handleButton("prev_page")
FN.drawUI()
elseif p1 == keys.right then
FN.handleButton("next_page")
FN.drawUI()
elseif p1 == keys.c then
FN.handleButton("open_cart")
FN.drawUI()
elseif p1 == keys.p then
FN.handleButton("open_auto")
FN.drawUI()
elseif p1 == keys.a then
FN.handleButton("add_cart")
FN.drawUI()
elseif p1 == keys.enter then
if #uiState.cart > 0 then
FN.handleButton("start_cart")
else
FN.handleButton("start")
end
FN.drawUI()
end
end
end
rearmHostTimers(os.clock() - evStartClock)
end
