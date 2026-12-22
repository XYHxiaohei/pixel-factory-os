-- ============================================================
-- kos_main.lua · 莫奈智能厨房 交互分发、滑条拖拽、快捷键与主循环
-- ============================================================

function FN.applyQtySlider(clickX, btn)
    if not btn or not btn.x1 or not btn.x2 then return end
    local span = math.max(1, btn.x2 - btn.x1)
    local ratio = math.max(0, math.min(1, (clickX - btn.x1) / span))
    local steps = KITCHEN_SLIDER_STEPS
    local idx = math.max(1, math.min(#steps, math.floor(ratio * (#steps - 1) + 0.5) + 1))
    state.targetQty = steps[idx]
end

function FN.moveSelection(delta)
    local filtered = FN.getFilteredRecipes()
    if #filtered == 0 then return end
    local curPos = 1
    for i, e in ipairs(filtered) do
        if e.idx == state.selIdx then curPos = i; break end
    end
    local nxt = math.max(1, math.min(#filtered, curPos + delta))
    state.selIdx = filtered[nxt].idx
    state._pinSel = true
    state._scrollToSel = true
end

local function setActiveMode(m)
    if state.cooking then
        state.runSubMode = m
        state.runDockMode = true
    else
        state.mode = m
    end
end

local function getVisibleMode()
    return state.cooking and (state.runDockMode and (state.runSubMode or "menu") or "run") or state.mode
end

function FN.handleButton(id, btn, tx)
    -- 运行控制（全局最高优先级）
    if id == "stop_cook" then
        state.stopReq = true
        FN.setToast("正在停火并回收食材...", 2.5, "warn")
        return
    elseif id == "run_expand" then
        state.runDockMode = false; return
    elseif id == "run_minimize" then
        state.runDockMode = true; return
    elseif id == "close_sub" then
        setActiveMode("menu"); return
    end

    -- 顶栏按钮
    if id == "rescan" then
        if state.cooking then
            FN.setToast("烹饪进行中，请停火或出锅后再重扫外设", 2.4, "warn"); return
        end
        FN.loadExternalConfig(); FN.loadExternalRecipesModule(); FN.rebuildRecipes()
        FN.scanKitchen(); FN.refreshStock(); FN.refreshExpressStock()
        FN.setToast("✓ 厨房外设、菜谱与发报机已刷新", 2.2, "ok")
        return
    elseif id == "theme" then
        state.themeIdx = (state.themeIdx % #THEMES) + 1
        FN.applyPalettes()
        return
    elseif id == "open_cart" then setActiveMode("cart"); return
    elseif id == "open_auto" then setActiveMode("auto"); return
    elseif id == "open_hw" then
        if not state.cooking then FN.scanKitchen() end
        setActiveMode("hw"); return
    elseif id == "open_vault" then
        if not state.cooking then FN.refreshStock() end
        state.vaultTab = "storage"; setActiveMode("vault"); return
    elseif id == "open_logs" then
        state.vaultTab = "logs"; setActiveMode("vault"); return
    elseif id == "open_bom" then
        state.bomPage = 1; setActiveMode("bom"); return
    end

    -- 主菜单分类/筛选/搜索/翻页
    if id:sub(1, 4) == "cat_" then
        state.category = id:sub(5); state.page = 1; state.modPicker = false; return
    elseif id == "toggle_cookable" then
        state.onlyCookable = not state.onlyCookable; state.page = 1; return
    elseif id == "toggle_grid_cols" then
        state.menuTwoCol = not state.menuTwoCol; state.page = 1; return
    elseif id == "toggle_touch_kb" then
        state.touchKb = not state.touchKb; state.searching = state.touchKb; return
    elseif id == "m_focus_search" then
        state.touchKb = not state.touchKb; state.searching = state.touchKb; return
    elseif id == "kb_close" then
        state.touchKb = false; state.searching = false; return
    elseif id == "kb_bs" then
        state.search = FN.utf8Pop(state.search); state.page = 1; return
    elseif id:sub(1, 6) == "kb_ch_" then
        state.search = (state.search or "") .. id:sub(7); state.page = 1; return
    elseif id == "m_clear_search" then
        state.search = ""; state.searching = false; state.touchKb = false; state.usesItem = nil; state.page = 1; return
    elseif id == "clear_uses" then
        state.usesItem = nil; state.page = 1; return
    elseif id == "rmod_picker_toggle" then
        state.modPicker = not state.modPicker; state.page = 1; return
    elseif id == "rmod_picker_close" then
        state.modPicker = false; return
    elseif id:sub(1, 5) == "rmod_" then
        state.modFilter = id:sub(6); state.modPicker = false; state.usesItem = nil; state.page = 1; return
    elseif id:sub(1, 4) == "sel_" then
        state.selIdx = tonumber(id:sub(5)) or 1; state._pinSel = true; state.searching = false; return
    elseif id == "prev_page" then state.page = math.max(1, state.page - 1); return
    elseif id == "next_page" then state.page = math.min(btn.maxPage or 999, state.page + 1); return
    elseif id == "prev_page5" then state.page = math.max(1, state.page - 5); return
    elseif id == "next_page5" then state.page = math.min(btn.maxPage or 999, state.page + 5); return
    elseif id == "page_scrub" and btn and btn.totalP and btn.totalP > 1 and tx then
        local ratio = math.max(0, math.min(1, (tx - btn.x1) / math.max(1, btn.x2 - btn.x1)))
        state.page = math.max(1, math.min(btn.totalP, math.floor(ratio * (btn.totalP - 1) + 0.5) + 1))
        return
    end

    -- 菜谱详情操作（收藏/屏蔽/换做法/查用途/跳转/换料/滑条/开炒）
    if id == "toggle_fav" then
        local r = state.recipes[state.selIdx]
        if r then state.favs[r.name] = (not state.favs[r.name]) or nil; FN.saveFavs() end; return
    elseif id == "hide_rec" then
        local r = state.recipes[state.selIdx]
        if r then
            state.hiddenRecs[r.name] = true; FN.saveHidden()
            FN.setToast("已屏蔽菜谱: " .. FN.cleanDishName(r), 2.2, "ok")
        end; return
    elseif id == "unhide_all" then
        state.hiddenRecs = {}; state.hiddenMods = {}; FN.saveHidden()
        FN.setToast("✓ 已恢复全部被屏蔽的菜谱", 2.2, "ok"); return
    elseif id == "cycle_alt_rec" then
        local r = state.recipes[state.selIdx]
        if r and r.output then
            local list, curI, tot = FN.getAltRecipeInfo(r)
            if tot > 1 then
                local nxtR = list[(curI % tot) + 1]
                if nxtR then
                    state.prefByOut[r.output] = nxtR.name
                    state.selIdx = nxtR._idx
                    state._pinSel = true
                    FN.savePrefOut()
                    FN.setToast("已切换做法: " .. nxtR.name, 2.2, "ok")
                end
            end
        end; return
    elseif id == "uses_sel" then
        local r = state.recipes[state.selIdx]
        if r and r.output then
            state.usesItem = (state.usesItem == r.output) and nil or r.output
            state.page = 1; state.modPicker = false
        end; return
    elseif id:sub(1, 9) == "uses_ing_" then
        local u = state.usesIngs[tonumber(id:sub(10)) or 0]
        if u and u.id then
            state.usesItem = (state.usesItem == u.id) and nil or u.id
            state.page = 1; state.modPicker = false
        end; return
    elseif id:sub(1, 9) == "jump_ing_" then
        local j = state.jumpIngs[tonumber(id:sub(10)) or 0]
        if j and j.id then FN.jumpToItemTarget(j.id, j.qty) end; return
    elseif id == "jump_miss" and state.jumpMiss then
        FN.jumpToItemTarget(state.jumpMiss.id, state.jumpMiss.qty); return
    elseif id == "qty_slider" and tx then
        FN.applyQtySlider(tx, btn); return
    elseif id == "t_m16" then state.targetQty = math.max(1, (state.targetQty == 0 and 16 or state.targetQty) - 16); return
    elseif id == "t_m1"  then state.targetQty = math.max(1, (state.targetQty == 0 and 2 or state.targetQty) - 1); return
    elseif id == "t_p1"  then state.targetQty = (state.targetQty == 0 and 0 or state.targetQty) + 1; return
    elseif id == "t_p16" then state.targetQty = (state.targetQty == 0 and 0 or state.targetQty) + 16; return
    elseif id == "t_set8"  then state.targetQty = 8; return
    elseif id == "t_set16" then state.targetQty = 16; return
    elseif id == "t_inf"   then state.targetQty = 0; return
    elseif id == "toggle_dest" then
        if FN.hasServeBox() then
            state.outputDest = (state.outputDest == "chest") and "storage" or "chest"
        else
            state.outputDest = "storage"
            FN.setToast("请先在【工位】页绑定出餐箱", 2.4, "warn")
        end; return
    elseif id == "dest_storage" then state.outputDest = "storage"; return
    elseif id == "dest_chest" then
        if FN.hasServeBox() then state.outputDest = "chest"
        else FN.setToast("请先在【工位】页绑定出餐箱", 2.4, "warn") end; return
    elseif id == "add_cart" then
        local qty = (state.targetQty > 0) and state.targetQty or 1
        local _, msg = FN.addToCart(state.selIdx, qty)
        FN.setToast(msg, 2.2, "ok"); return
    elseif id == "start_cook" then
        local r = state.recipes[state.selIdx]
        if not r then return end
        if state.cooking then
            local qty = (state.targetQty > 0) and state.targetQty or 1
            FN.addToCart(state.selIdx, qty)
            FN.setToast("灶台忙碌中，已追单排队: " .. FN.cleanDishName(r) .. " x" .. qty, 2.5, "ok")
        else
            FN.runProduction(r, state.targetQty)
        end; return
    end

    -- 换料弹窗
    if id:sub(1, 5) == "swap_" then
        local inpIdx = tonumber(id:sub(6)) or 0
        local r = state.recipes[state.selIdx]
        if r and r.inputs and r.inputs[inpIdx] then
            if not state.cooking then FN.refreshStock() end
            state.swapModal = {
                recIdx = state.selIdx, inpIdx = inpIdx, origId = r.inputs[inpIdx][1],
                page = 1, globalMode = true, list = FN.buildSwapModalList(r.inputs[inpIdx]),
            }
        end; return
    elseif id == "sm_close" then state.swapModal = nil; return
    elseif id == "sm_mode" and state.swapModal then state.swapModal.globalMode = not state.swapModal.globalMode; return
    elseif id == "sm_prev" and state.swapModal then state.swapModal.page = math.max(1, (state.swapModal.page or 1) - 1); return
    elseif id == "sm_next" and state.swapModal then state.swapModal.page = (state.swapModal.page or 1) + 1; return
    elseif id == "sm_reset" and state.swapModal then
        local sm = state.swapModal; local r = state.recipes[sm.recIdx]
        if r then
            state.swaps[tostring(r.name or "") .. "#" .. tostring(sm.inpIdx)] = nil
            state.swaps["global:" .. tostring(sm.origId or "")] = nil
            FN.saveSwaps(); FN.setToast("✓ 已恢复默认食材", 2.2, "ok")
        end
        state.swapModal = nil; return
    elseif id:sub(1, 8) == "sm_pick_" and state.swapModal then
        local sm = state.swapModal; local pick = sm.list[tonumber(id:sub(9)) or 0]; local r = state.recipes[sm.recIdx]
        if pick and r then
            if sm.globalMode then
                state.swaps["global:" .. tostring(sm.origId or "")] = pick.id
                state.swaps[tostring(r.name or "") .. "#" .. tostring(sm.inpIdx)] = nil
            else
                state.swaps[tostring(r.name or "") .. "#" .. tostring(sm.inpIdx)] = pick.id
            end
            FN.saveSwaps()
            FN.setToast("✓ 已换料: " .. pick.name .. (sm.globalMode and " (全局)" or " (仅本菜)"), 2.4, "ok")
        end
        state.swapModal = nil; return
    end

    -- 配方树 BOM
    if id == "bom_toggle" then state.bomView = (state.bomView == "tree") and "list" or "tree"; state.bomPage = 1; return
    elseif id == "bom_prev" then state.bomPage = math.max(1, (state.bomPage or 1) - 1); return
    elseif id == "bom_next" then state.bomPage = (state.bomPage or 1) + 1; return
    elseif id == "bom_jump" and btn and btn.itemId then FN.jumpToItemTarget(btn.itemId, btn.qty); return
    end

    -- 购物车
    if id == "cart_clear" then state.cart = {}; return
    elseif id == "c_prev" then state.cartPage = math.max(1, (state.cartPage or 1) - 1); return
    elseif id == "c_next" then state.cartPage = (state.cartPage or 1) + 1; return
    elseif id:sub(1, 6) == "c_sub_" then local i = tonumber(id:sub(7)); if i and state.cart[i] then state.cart[i].qty = math.max(1, state.cart[i].qty - 1) end; return
    elseif id:sub(1, 6) == "c_add_" then local i = tonumber(id:sub(7)); if i and state.cart[i] then state.cart[i].qty = state.cart[i].qty + 1 end; return
    elseif id:sub(1, 6) == "c_del_" then local i = tonumber(id:sub(7)); if i and state.cart[i] then table.remove(state.cart, i) end; return
    elseif id == "start_cart" then
        if state.cooking then FN.setToast("灶台正在出餐中，购物车队列会自动顺延", 2.4, "ok")
        else FN.runCartProduction() end; return
    end

    -- 被动常备餐
    if id == "auto_master" then
        state.autoEnabled = not state.autoEnabled; FN.saveAutoRules()
        FN.setToast(state.autoEnabled and "◆ 被动自动备餐已开启" or "被动自动备餐已关闭", 2.2, "ok"); return
    elseif id == "auto_toggle_dest" then
        state.autoDest = (state.autoDest == "chest") and "storage" or "chest"; FN.saveAutoRules(); return
    elseif id == "auto_add_sel" then
        local r = state.recipes[state.selIdx]
        if r then
            local _, msg = FN.addOrUpdateAutoRule(r, (state.targetQty > 0) and state.targetQty or (CONFIG.DEFAULT_TARGET or 8))
            FN.setToast(msg, 2.4, "ok")
        end; return
    elseif id == "auto_check_now" then
        if state.cooking then FN.setToast("灶台忙碌中，完工后会自动巡检", 2.4, "ok")
        else FN.checkAndRunPassive(true) end; return
    elseif id == "a_prev" then state.autoPage = math.max(1, (state.autoPage or 1) - 1); return
    elseif id == "a_next" then state.autoPage = (state.autoPage or 1) + 1; return
    elseif id:sub(1, 6) == "a_tog_" then local i = tonumber(id:sub(7)); if i and state.autoRules[i] then state.autoRules[i].enabled = not state.autoRules[i].enabled; FN.saveAutoRules() end; return
    elseif id:sub(1, 6) == "a_sub_" then local i = tonumber(id:sub(7)); if i and state.autoRules[i] then state.autoRules[i].minStock = math.max(1, (state.autoRules[i].minStock or 8) - 4); FN.saveAutoRules() end; return
    elseif id:sub(1, 6) == "a_add_" then local i = tonumber(id:sub(7)); if i and state.autoRules[i] then state.autoRules[i].minStock = (state.autoRules[i].minStock or 8) + 4; FN.saveAutoRules() end; return
    elseif id:sub(1, 6) == "a_del_" then local i = tonumber(id:sub(7)); if i and state.autoRules[i] then table.remove(state.autoRules, i); FN.saveAutoRules() end; return
    end

    -- 冰箱 / 外卖速递 / 日志
    if id:sub(1, 5) == "vtab_" then
        state.vaultTab = id:sub(6)
        if state.vaultTab == "express" then FN.refreshExpressStock() elseif state.vaultTab == "storage" and not state.cooking then FN.refreshStock() end
        return
    elseif id == "v_refresh" then
        if not state.cooking then FN.refreshStock() end
        FN.refreshExpressStock(); FN.setToast("✓ 冰箱与外卖库存已刷新", 2.0, "ok"); return
    elseif id:sub(1, 5) == "vcat_" then state.vaultCat = id:sub(6); state.vaultPage = 1; return
    elseif id == "v_sort" then
        state.vaultSort = (state.vaultSort == "count") and "slots" or ((state.vaultSort == "slots") and "name" or "count")
        if not state.cooking then FN.refreshStock() end; return
    elseif id == "v_defrag" then
        if state.cooking then FN.setToast("请等待烹饪完成后再理箱", 2.2, "warn") else FN.defragmentStorages() end; return
    elseif id == "v_deposit" then FN.depositServeBox(); return
    elseif id == "v_focus_search" then state.vaultKb = not state.vaultKb; state.vaultSearching = state.vaultKb; return
    elseif id == "vkb_close" then state.vaultKb = false; state.vaultSearching = false; return
    elseif id == "vkb_bs" then state.vaultSearch = FN.utf8Pop(state.vaultSearch or ""); state.vaultPage = 1; return
    elseif id:sub(1, 7) == "vkb_ch_" then state.vaultSearch = (state.vaultSearch or "") .. id:sub(8); state.vaultPage = 1; return
    elseif id == "v_clear_search" then state.vaultSearch = ""; state.vaultKb = false; state.vaultSearching = false; state.vaultPage = 1; return
    elseif id == "v_prev" then state.vaultPage = math.max(1, (state.vaultPage or 1) - 1); return
    elseif id == "v_next" then state.vaultPage = (state.vaultPage or 1) + 1; return
    elseif id:sub(1, 6) == "v_sel_" and btn and btn.itemId then state.vaultSelId = btn.itemId; return
    elseif id == "v_toggle_fav" and state.vaultSelId then
        state.vaultFavs[state.vaultSelId] = (not state.vaultFavs[state.vaultSelId]) or nil; FN.saveVaultFavs(); return
    elseif id == "vq_m16" then state.vaultQty = math.max(1, state.vaultQty - 16); return
    elseif id == "vq_m1"  then state.vaultQty = math.max(1, state.vaultQty - 1); return
    elseif id == "vq_p1"  then state.vaultQty = state.vaultQty + 1; return
    elseif id == "vq_p16" then state.vaultQty = state.vaultQty + 16; return
    elseif id == "vq_1"   then state.vaultQty = 1; return
    elseif id == "vq_16"  then state.vaultQty = 16; return
    elseif id == "vq_all" and state.vaultSelId then state.vaultQty = math.max(1, state.stock[state.vaultSelId] or 1); return
    elseif id == "v_pickup" and state.vaultSelId then FN.deliverToServeBox(state.vaultSelId, state.vaultQty); return
    elseif id == "v_uses" and state.vaultSelId then
        state.usesItem = state.vaultSelId; state.page = 1; state.modPicker = false; setActiveMode("menu"); return
    elseif id == "v_exp_send" and state.vaultSelId then
        local addrs = state.expAddrs or { "工地" }
        FN.sendExpressOrder({ id = state.vaultSelId, name = FN.itemLabel(state.vaultSelId) }, state.vaultQty, addrs[state.expAddrIdx] or addrs[1]); return
    elseif id == "v_add_cart" and state.vaultSelId then
        local rIdx = FN.findRecipeIdxByOutput(state.vaultSelId)
        if rIdx then local _, msg = FN.addToCart(rIdx, state.vaultQty); FN.setToast(msg, 2.2, "ok") end; return
    elseif id == "v_cook_now" and state.vaultSelId then
        local rIdx, rec = FN.findRecipeIdxByOutput(state.vaultSelId)
        if rIdx and rec then
            if state.cooking then FN.addToCart(rIdx, state.vaultQty); FN.setToast("灶台忙，已自动追单排队", 2.4, "ok")
            else FN.runProduction(rec, state.vaultQty) end
        end; return
    elseif id:sub(1, 9) == "exp_addr_" then state.expAddrIdx = tonumber(id:sub(10)) or 1; return
    elseif id == "exp_scan" then
        local ok = FN.refreshExpressStock()
        FN.setToast(ok and "✓ 外卖发报机库存已同步" or "未检测到 Create_StockTicker", 2.2, ok and "ok" or "warn"); return
    elseif id == "exp_prev" then state.expPage = math.max(1, (state.expPage or 1) - 1); return
    elseif id == "exp_next" then state.expPage = (state.expPage or 1) + 1; return
    elseif id:sub(1, 8) == "exp_sel_" then state.expSelIdx = tonumber(id:sub(9)) or 1; return
    elseif id == "exp_q_m16" then state.expQty = math.max(1, state.expQty - 16); return
    elseif id == "exp_q_m1"  then state.expQty = math.max(1, state.expQty - 1); return
    elseif id == "exp_q_p1"  then state.expQty = state.expQty + 1; return
    elseif id == "exp_q_p16" then state.expQty = state.expQty + 16; return
    elseif id == "exp_cart_add" then
        local sel = (state.expStock or {})[state.expSelIdx]
        if sel then
            local q = math.max(1, math.min(sel.count, state.expQty or 8))
            local merged = false
            for _, c in ipairs(state.expCart) do
                if c.id == sel.id then c.qty = math.min(sel.count, c.qty + q); merged = true; break end
            end
            if not merged then table.insert(state.expCart, { id = sel.id, name = sel.name, nbt = sel.nbt, qty = q }) end
            FN.setToast("✓ 已装入外卖餐车: " .. sel.name .. " x" .. q, 2.0, "ok")
        end; return
    elseif id:sub(1, 7) == "exp_rm_" then local ci = tonumber(id:sub(8)); if ci and state.expCart[ci] then table.remove(state.expCart, ci) end; return
    elseif id == "exp_cart_clr" then state.expCart = {}; return
    elseif id == "exp_send_one" then
        local sel = (state.expStock or {})[state.expSelIdx]
        local addrs = state.expAddrs or { "工地" }
        FN.sendExpressOrder(sel, state.expQty, addrs[state.expAddrIdx] or addrs[1]); return
    elseif id == "exp_cart_send" then
        local addrs = state.expAddrs or { "工地" }
        FN.sendExpressCart(addrs[state.expAddrIdx] or addrs[1]); return
    elseif id == "clear_logs" then state.kitchenLogs = {}; FN.saveKitchenLogs(); FN.setToast("✓ 已清空厨房日志", 2.0, "ok"); return
    elseif id == "log_prev" then state.logPage = math.max(1, (state.logPage or 1) - 1); return
    elseif id == "log_next" then state.logPage = (state.logPage or 1) + 1; return
    end

    -- 工位接线
    if id:sub(1, 6) == "hwsel_" then state.hwEditKind = id:sub(7); return
    elseif id == "hw_prev" then state.hwPage = math.max(1, (state.hwPage or 1) - 1); return
    elseif id == "hw_next" then state.hwPage = (state.hwPage or 1) + 1; return
    elseif id == "hw_refuel" then
        local added, fid = FN.autoRefuelOven(64, 16)
        FN.setToast(added > 0 and ("✓ 已为烤炉补充 " .. FN.itemLabel(fid) .. " x" .. added) or "冰箱无燃料或烤炉已满", 2.4, added > 0 and "ok" or "warn"); return
    elseif id == "hw_pulse" then
        if state.cooking then FN.setToast("烹饪进行中，请停火后再测脉冲", 2.2, "warn"); return end
        local st = STATIONS[state.hwEditKind or "board"]
        if st and st.rsRelay and st.rsRelay ~= "" then FN.pulseStationRedstone(st); FN.setToast("✓ 已发送脉冲: " .. st.rsRelay, 2.0, "ok") end; return
    elseif id == "hw_rs_cycle" then
        if state.cooking then FN.setToast("烹饪进行中，请停火后再改接线", 2.2, "warn"); return end
        local ek = state.hwEditKind or "skillet"
        if #ALL_RS_RELAYS == 0 then FN.setToast("未检测到红石继电器", 2.4, "warn"); return end
        state.hwBinds.stations[ek] = state.hwBinds.stations[ek] or {}
        local sb = state.hwBinds.stations[ek]
        local cur = sb.rsRelay or (STATIONS[ek] and STATIONS[ek].rsRelay) or ""
        local nxt = ""
        if cur == "" then nxt = ALL_RS_RELAYS[1] else
            for i, rn in ipairs(ALL_RS_RELAYS) do if rn == cur then nxt = ALL_RS_RELAYS[i + 1] or ""; break end end
        end
        sb.rsRelay = nxt; sb.rsSide = (nxt ~= "") and "all" or ""
        FN.saveHwBinds(); FN.scanKitchen(); FN.refreshStock()
        FN.setToast(nxt ~= "" and ("✓ 红石绑定: " .. nxt) or "已取消红石绑定", 2.4, "ok"); return
    elseif id:sub(1, 5) == "hwin_" or id:sub(1, 6) == "hwcon_" or id:sub(1, 6) == "hwout_" or id:sub(1, 6) == "hwsrv_" then
        if state.cooking then FN.setToast("烹饪进行中，请停火后再改接线", 2.2, "warn"); return end
        local idx = tonumber(id:match("_(%d+)$")) or 0
        local inv = ALL_INVENTORIES[idx]
        if not inv then return end
        local ek = state.hwEditKind or "pot"
        state.hwBinds.stations[ek] = state.hwBinds.stations[ek] or {}
        local sb = state.hwBinds.stations[ek]
        if id:sub(1, 6) == "hwsrv_" then
            state.hwBinds.serveChest = (state.hwBinds.serveChest == inv.name) and "" or inv.name
        elseif id:sub(1, 6) == "hwcon_" then
            sb.containerInput = (sb.containerInput == inv.name) and "" or inv.name
        elseif id:sub(1, 5) == "hwin_" then
            local isDep = (ek == "skillet" or ek == "stockpot") and (inv.name .. " " .. (inv.pType or "")):lower():find("deployer") ~= nil
            sb.input = (sb.input == inv.name) and "" or inv.name
            if isDep then sb.output = sb.input elseif sb.output == sb.input then sb.output = "" end
            if ek == "pot" then state.hwBinds.potInput = sb.input; state.hwBinds.potOutput = sb.output or "" end
        else
            local isDep = (ek == "skillet" or ek == "stockpot") and (inv.name .. " " .. (inv.pType or "")):lower():find("deployer") ~= nil
            sb.output = (sb.output == inv.name) and "" or inv.name
            if isDep then sb.input = sb.output elseif sb.input == sb.output then sb.input = "" end
            if ek == "pot" then state.hwBinds.potInput = sb.input or ""; state.hwBinds.potOutput = sb.output end
        end
        FN.saveHwBinds(); FN.scanKitchen(); FN.refreshStock()
        FN.setToast("✓ 已更新绑定: " .. inv.name, 2.2, "ok"); return
    end

    -- 菜谱编辑器
    if id == "open_rec_new" then
        state.ed = { origName = nil, isCustom = false, kind = "pot", name = "", output = "", outCount = 1, container = "", inputs = {}, editField = nil, pickMode = nil, pickPage = 1, pickSearch = "" }
        setActiveMode("recedit"); return
    elseif id == "open_rec_edit" then
        local r = state.recipes[state.selIdx]
        if r then
            local ic = {}; for _, inp in ipairs(r.inputs or {}) do table.insert(ic, { inp[1], inp[2] or 1 }) end
            state.ed = { origName = r.name, isCustom = (r._custom == true), kind = r.kind or "pot", name = r.name or "", output = r.output or "", outCount = r.outCount or 1, container = r.container or "", inputs = ic, editField = nil, pickMode = nil, pickPage = 1, pickSearch = "" }
            setActiveMode("recedit")
        end; return
    elseif id == "ed_del" and state.ed.isCustom and state.ed.origName then
        for ci = #state.customRecs, 1, -1 do
            if state.customRecs[ci] and state.customRecs[ci].name == state.ed.origName then table.remove(state.customRecs, ci) end
        end
        FN.rebuildRecipes(); FN.saveCustomRecipes()
        FN.setToast("✓ 已删除自定义菜谱", 2.4, "ok"); setActiveMode("menu"); return
    elseif id:sub(1, 8) == "ed_kind_" then state.ed.kind = id:sub(9); return
    elseif id == "ed_scan" then FN.scanPotIntoEditor(); return
    elseif id:sub(1, 7) == "ed_fld_" then state.ed.editField = id:sub(8); return
    elseif id == "ed_pick_output" then state.ed.pickMode = "output"; state.ed.pickPage = 1; state.ed.pickSearch = ""; state.ed.editField = nil; return
    elseif id == "ed_pick_container" then state.ed.pickMode = "container"; state.ed.pickPage = 1; state.ed.pickSearch = ""; state.ed.editField = nil; return
    elseif id == "ed_pick_input" then state.ed.pickMode = "input"; state.ed.pickPage = 1; state.ed.pickSearch = ""; state.ed.editField = nil; return
    elseif id == "ed_pclose" then state.ed.pickMode = nil; return
    elseif id == "ed_pclr" then state.ed.pickSearch = ""; state.ed.pickPage = 1; return
    elseif id == "ed_pkb_bs" then state.ed.pickSearch = FN.utf8Pop(state.ed.pickSearch or ""); state.ed.pickPage = 1; return
    elseif id:sub(1, 10) == "ed_pkb_ch_" then state.ed.pickSearch = (state.ed.pickSearch or "") .. id:sub(11); state.ed.pickPage = 1; return
    elseif id == "ed_pprev" then state.ed.pickPage = math.max(1, (state.ed.pickPage or 1) - 1); return
    elseif id == "ed_pnext" then state.ed.pickPage = (state.ed.pickPage or 1) + 1; return
    elseif id:sub(1, 9) == "ed_ppick_" and btn and btn.itemId then
        local ed = state.ed
        if ed.pickMode == "output" then ed.output = btn.itemId; if ed.name == "" then ed.name = FN.itemLabel(btn.itemId) end; ed.pickMode = nil
        elseif ed.pickMode == "container" then ed.container = btn.itemId; ed.pickMode = nil
        elseif ed.pickMode == "input" then
            local found = false
            for _, inp in ipairs(ed.inputs) do if inp[1] == btn.itemId then inp[2] = (inp[2] or 1) + 1; found = true; break end end
            if not found then table.insert(ed.inputs, { btn.itemId, 1 }) end
            FN.setToast("+ " .. FN.itemLabel(btn.itemId), 1.4, "ok")
        end; return
    elseif id:sub(1, 7) == "edin_m_" then local i = tonumber(id:sub(8)); if i and state.ed.inputs[i] then state.ed.inputs[i][2] = math.max(1, (state.ed.inputs[i][2] or 1) - 1) end; return
    elseif id:sub(1, 7) == "edin_p_" then local i = tonumber(id:sub(8)); if i and state.ed.inputs[i] then state.ed.inputs[i][2] = (state.ed.inputs[i][2] or 1) + 1 end; return
    elseif id:sub(1, 7) == "edin_d_" then local i = tonumber(id:sub(8)); if i and state.ed.inputs[i] then table.remove(state.ed.inputs, i) end; return
    elseif id == "ed_save" then
        local ed = state.ed
        local outId = FN.resolveItemId(ed.output)
        local conId = (ed.container ~= "") and FN.resolveItemId(ed.container) or nil
        if ed.name == "" or outId == "" or #ed.inputs == 0 then
            FN.setToast("请填菜名、选择成品并添加食材", 2.8, "err"); return
        end
        local entry = { name = ed.name, kind = ed.kind, output = outId, outCount = ed.outCount or 1, container = conId, inputs = ed.inputs, _custom = true }
        local rep = false
        for ci, cr in ipairs(state.customRecs) do
            if cr and (cr.name == ed.name or (ed.origName and cr.name == ed.origName)) then state.customRecs[ci] = entry; rep = true; break end
        end
        if not rep then table.insert(state.customRecs, entry) end
        FN.rebuildRecipes()
        if FN.saveCustomRecipes() then FN.setToast("✓ 菜谱已保存: " .. ed.name, 2.5, "ok"); setActiveMode("menu") end
        return
    end
end

local function dispatchClick(btns, x, y)
    for _, b in ipairs(btns or {}) do
        if x >= b.x1 and x <= b.x2 and y >= b.y1 and y <= b.y2 then
            FN.handleButton(b.id, b, x)
            FN.drawUI()
            return true
        end
    end
    return false
end

function FN.handleInteractiveEvent(ev, p1, p2, p3)
    if ev == "monitor_touch" and monitorName and p1 == monitorName then
        local now = os.clock()
        if not (p2 == state.lastTouchX and p3 == state.lastTouchY and (now - state.lastTouchAt) < 0.16) then
            state.lastTouchX, state.lastTouchY, state.lastTouchAt = p2, p3, now
            dispatchClick(state.monBtns, p2, p3)
        end
    elseif ev == "mouse_click" and p1 == 1 then
        dispatchClick(state.termBtns, p2, p3)
    elseif ev == "mouse_drag" and p1 == 1 and getVisibleMode() == "menu" then
        for _, b in ipairs(state.termBtns or {}) do
            if b.id == "qty_slider" and p2 >= b.x1 and p2 <= b.x2 and p3 >= b.y1 and p3 <= b.y2 then
                FN.applyQtySlider(p2, b); FN.drawUI(); break
            end
        end
    elseif ev == "mouse_scroll" then
        local vm = getVisibleMode()
        if state.swapModal then state.swapModal.page = math.max(1, (state.swapModal.page or 1) + p1)
        elseif vm == "menu" then state.page = math.max(1, state.page + p1)
        elseif vm == "cart" then state.cartPage = math.max(1, (state.cartPage or 1) + p1)
        elseif vm == "auto" then state.autoPage = math.max(1, (state.autoPage or 1) + p1)
        elseif vm == "bom"  then state.bomPage = math.max(1, (state.bomPage or 1) + p1)
        elseif vm == "hw"   then state.hwPage = math.max(1, (state.hwPage or 1) + p1)
        elseif vm == "recedit" and state.ed.pickMode then state.ed.pickPage = math.max(1, (state.ed.pickPage or 1) + p1)
        elseif vm == "vault" then
            if state.vaultTab == "storage" then state.vaultPage = math.max(1, (state.vaultPage or 1) + p1)
            elseif state.vaultTab == "express" then state.expPage = math.max(1, (state.expPage or 1) + p1)
            else state.logPage = math.max(1, (state.logPage or 1) + p1) end
        end
        FN.drawUI()
    elseif ev == "char" or ev == "paste" then
        local txt = tostring(p1 or "")
        local vm = getVisibleMode()
        if vm == "recedit" then
            if state.ed.pickMode then state.ed.pickSearch = (state.ed.pickSearch or "") .. txt; state.ed.pickPage = 1
            elseif state.ed.editField then state.ed[state.ed.editField] = (state.ed[state.ed.editField] or "") .. txt end
            FN.drawUI()
        elseif vm == "menu" and state.searching then
            state.search = (state.search or "") .. txt; state.page = 1; FN.drawUI()
        elseif vm == "vault" and state.vaultSearching then
            state.vaultSearch = (state.vaultSearch or "") .. txt; state.vaultPage = 1; FN.drawUI()
        end
    elseif ev == "key" then
        local vm = getVisibleMode()
        if vm == "recedit" then
            if state.ed.pickMode then
                if p1 == keys.backspace then state.ed.pickSearch = FN.utf8Pop(state.ed.pickSearch or ""); state.ed.pickPage = 1; FN.drawUI()
                elseif p1 == keys.escape then state.ed.pickMode = nil; FN.drawUI() end
            elseif state.ed.editField then
                local f = state.ed.editField
                if p1 == keys.backspace then state.ed[f] = FN.utf8Pop(state.ed[f] or ""); FN.drawUI()
                elseif p1 == keys.enter or p1 == keys.escape then state.ed.editField = nil; FN.drawUI() end
            end
        elseif vm == "menu" and state.searching then
            if p1 == keys.backspace then state.search = FN.utf8Pop(state.search); state.page = 1; FN.drawUI()
            elseif p1 == keys.enter or p1 == keys.escape then state.searching = false; if p1 == keys.escape then state.touchKb = false end; FN.drawUI() end
        elseif vm == "vault" and state.vaultSearching then
            if p1 == keys.backspace then state.vaultSearch = FN.utf8Pop(state.vaultSearch or ""); state.vaultPage = 1; FN.drawUI()
            elseif p1 == keys.enter or p1 == keys.escape then state.vaultSearching = false; if p1 == keys.escape then state.vaultKb = false end; FN.drawUI() end
        elseif vm == "run" and (p1 == keys.q or p1 == keys.escape) then
            state.stopReq = true; FN.drawUI()
        elseif vm ~= "menu" and p1 == keys.escape then
            setActiveMode("menu"); FN.drawUI()
        elseif vm == "menu" then
            if p1 == keys.slash then state.searching = true; FN.drawUI()
            elseif p1 == keys.u then FN.handleButton("uses_sel"); FN.drawUI()
            elseif p1 == keys.f then FN.handleButton("toggle_fav"); FN.drawUI()
            elseif p1 == keys.c then FN.handleButton("open_cart"); FN.drawUI()
            elseif p1 == keys.p then FN.handleButton("open_auto"); FN.drawUI()
            elseif p1 == keys.up then FN.moveSelection(-(state._menuCols or 1)); FN.drawUI()
            elseif p1 == keys.down then FN.moveSelection(state._menuCols or 1); FN.drawUI()
            elseif p1 == keys.left then state.page = math.max(1, state.page - 1); FN.drawUI()
            elseif p1 == keys.right then state.page = math.min(state._menuTotalPages or 1, state.page + 1); FN.drawUI() end
        end
    elseif ev == "monitor_resize" or ev == "term_resize" then
        FN.resetBuffers(); FN.applyPalettes(); FN.drawUI()
    end
end

-- ============================================================
-- 启动初始化与主循环
-- ============================================================
FN.loadExternalConfig()
local _recLoaded = FN.loadExternalRecipesModule()
FN.loadAllPersist()
if not _recLoaded then
    FN.setToast("提示: 未找到 kitchen_recipes.lua，已用兜底菜单", 4.0, "warn")
end
FN.scanKitchen()
FN.refreshStock()
FN.refreshExpressStock()
FN.applyPalettes()
FN.drawUI()

local stockTimer  = os.startTimer(CONFIG.AUTO_REFRESH_SEC or 12)
local autoTimer   = os.startTimer(CONFIG.AUTO_CHECK_INTERVAL or 8)
local intakeTimer = (CONFIG.INPUT_CHEST and CONFIG.INPUT_CHEST ~= "") and os.startTimer(CONFIG.INTAKE_INTERVAL or 3) or nil
local pkgTimer    = (type(CONFIG.PACKAGER_BUFFERS) == "table" and #CONFIG.PACKAGER_BUFFERS > 0) and os.startTimer(CONFIG.PACKAGER_INTERVAL or 0.8) or nil

while true do
    local ev, p1, p2, p3 = os.pullEvent()
    if ev == "timer" and p1 == stockTimer then
        if not state.cooking then FN.refreshStock(); FN.refreshKinetic(); FN.drawUI() end
        stockTimer = os.startTimer(CONFIG.AUTO_REFRESH_SEC or 12)
    elseif ev == "timer" and p1 == autoTimer then
        if not state.cooking and state.autoEnabled then FN.checkAndRunPassive(false) end
        autoTimer = os.startTimer(CONFIG.AUTO_CHECK_INTERVAL or 8)
    elseif intakeTimer and ev == "timer" and p1 == intakeTimer then
        if not state.cooking and FN.intakeFromInputChest() > 0 then FN.drawUI() end
        intakeTimer = os.startTimer(CONFIG.INTAKE_INTERVAL or 3)
    elseif pkgTimer and ev == "timer" and p1 == pkgTimer then
        if not state.cooking and FN.flushPackagerBuffers() > 0 then FN.drawUI() end
        pkgTimer = os.startTimer(CONFIG.PACKAGER_INTERVAL or 0.8)
    else
        FN.handleInteractiveEvent(ev, p1, p2, p3)
    end
end
