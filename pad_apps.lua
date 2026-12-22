-- ============================================================
-- pad_apps.lua · Split-View 双栏平板核心应用
--   1. 莫奈工厂 Studio (配方浏览器 + 详情滑条 + 实时监控双卡)
--   2. 生产队列 Cart
--   3. 全仓与蛙港速递 Vault & Kits
--   4. Pixel Hi-Fi 音乐工作站 (黑胶 + 16段频谱 + 歌单同屏)
-- ============================================================

local FN      = CTX.FN
local GFX     = CTX.GFX
local osState = CTX.state
local CONFIG  = CTX.CONFIG

-- 公用紧凑 2 行触控 A-Z 拼音首字母键盘（适配平板/手机直接点按检索）
local function drawTouchKb(win, x, y, w, prefix, outerBg)
    local row1 = "abcdefghijklm"
    local row2 = "nopqrstuvwxyz"
    local kw = math.max(1, math.floor((w - 4) / 13))
    local function drawRow(str, ry)
        local cx = x
        for i = 1, #str do
            local ch = str:sub(i, i)
            if cx + kw - 1 <= x + w - 4 then
                GFX.drawText(win, cx, ry, ch:upper(), colors.white, colors.lightGray)
                table.insert(osState.buttons, { id = prefix .. "ch_" .. ch, x1 = cx, y1 = ry, x2 = cx + kw - 1, y2 = ry })
                cx = cx + kw
            end
        end
    end
    GFX.fillRect(win, x, y, w, 2, colors.black)
    drawRow(row1, y)
    drawRow(row2, y + 1)
    GFX.pill(win, prefix .. "bs",    x + w - 3, y,     3, "←", colors.orange, colors.black, colors.black)
    GFX.pill(win, prefix .. "close", x + w - 3, y + 1, 3, "✓", colors.lime,   colors.black, colors.black)
end

-- ============================================================
-- [APP 1: 莫奈加工中心 Factory Split-View]
-- ============================================================
function FN.renderFactoryApp(win, w, h)
    local fac = osState.fac
    local isWide = (w >= 44 and h >= 24)
    local isList = (fac.subTab == "list")

    -- 顶部子栏 (Row 2)
    GFX.fillRect(win, 1, 2, w, 1, colors.black)
    GFX.pill(win, "f_sub_list", 2, 2, isWide and 10 or 7, FN.tr("Recipes", "配方工坊"),
        isList and colors.lime or colors.gray, isList and colors.black or colors.white, colors.black)
    GFX.pill(win, "f_sub_live", isWide and 13 or 10, 2, isWide and 10 or 7,
        fac.hostMode == "run" and ("⚙" .. FN.tr("Live", "运行中")) or FN.tr("Monitor", "实时监控"),
        (not isList) and colors.lime or (fac.hostMode == "run" and colors.blue or colors.gray),
        (not isList) and colors.black or (fac.hostMode == "run" and colors.cyan or colors.white), colors.black)

    if isWide then
        local tx = 24
        for _, cat in ipairs(CTX.CATEGORIES) do
            local act = (fac.category == cat.id)
            local lbl = CONFIG.ENABLE_CN_UI and cat.cn or cat.short
            local lw = math.max(3, FN.utf8Width(lbl) + 1)
            if tx + lw <= w - 11 then
                GFX.pill(win, "f_cat_" .. cat.id, tx, 2, lw, lbl,
                    act and colors.cyan or colors.gray, act and colors.black or colors.brown, colors.black)
                tx = tx + lw
            end
        end
    end

    GFX.pill(win, "f_toggle_dest", w - 9, 2, 6, FN.isChestOut() and FN.tr("CHS", "出:箱") or FN.tr("STR", "出:仓"),
        FN.isChestOut() and colors.orange or colors.blue, FN.isChestOut() and colors.black or colors.cyan, colors.black)
    GFX.pill(win, "sync_all", w - 3, 2, 3, "↻", colors.lightGray, colors.white, colors.black)

    -- ----- 实时监控子页 -----
    if not isList then
        local topY = 4
        local bodyH = h - 5
        local running = (fac.hostMode == "run")

        if isWide then
            local lw = math.floor((w - 3) * 0.54)
            local rx = 2 + lw + 1
            local rw = w - rx

            -- 左卡：核心产线大仪表
            GFX.drawCard(win, 2, topY, lw, bodyH, colors.gray, colors.black, nil,
                running and ("⚙ " .. FN.tr("Active Job", "产线运行监控")) or ("✓ " .. FN.tr("Standby", "产线待机中")),
                running and colors.cyan or colors.lime)

            if running then
                local ordTag = fac.cartActive and string.format("[%d/%d] ", fac.cartOrderIdx, fac.cartOrderTot) or ""
                GFX.drawText(win, 4, topY + 2, ordTag .. FN.recLabel(fac.mainTask), colors.yellow, colors.gray, lw - 10)
                GFX.drawText(win, 2 + lw - 7, topY + 2, FN.formatDuration(fac.elapsedSec), colors.brown, colors.gray)

                local tgt = fac.runGoal or 0
                local ratio = (tgt > 0) and math.min(1, math.max(0, (fac.runCount or 0) / tgt)) or ((osState.animTick % 20) / 20)
                GFX.subBar(win, 4, topY + 4, lw - 4, ratio, ratio >= 1 and colors.cyan or colors.lime, colors.black, colors.gray, true)

                local cntLbl = (fac.runCountMode == "crafted") and FN.tr("Done", "已产") or FN.tr("Stock", "库存")
                local pStr = (tgt > 0) and string.format("%d%%", math.floor(ratio * 100)) or "INF"
                GFX.drawText(win, 4, topY + 5, string.format("%s: %d / %s", cntLbl, fac.runCount or 0, tgt == 0 and FN.tr("Inf", "无限") or tostring(tgt)), colors.white, colors.gray)
                GFX.drawText(win, 2 + lw - #pStr - 2, topY + 5, pStr, colors.lime, colors.gray)

                GFX.drawText(win, 4, topY + 7, string.format("✓ %s:%d   ! %s:%d   Batch x%d", FN.tr("OK", "成功"), fac.success or 0, FN.tr("Fail", "失败"), fac.fail or 0, fac.currentBatch or 1), colors.brown, colors.gray, lw - 4)

                local stDisp = CONFIG.ENABLE_CN_UI and FN.translateStatusCn(fac.status) or fac.status
                GFX.drawText(win, 4, topY + 9,  FN.tr("State: ", "状态: ") .. stDisp, colors.lime, colors.gray, lw - 4)
                GFX.drawText(win, 4, topY + 10, FN.tr("Sub:   ", "子项: ") .. tostring(fac.subTask or "-"), colors.yellow, colors.gray, lw - 4)
                GFX.drawText(win, 4, topY + 11, FN.tr("Step:  ", "步骤: ") .. tostring(fac.progress or "-"), colors.cyan, colors.gray, lw - 4)

                GFX.squircleBtn(win, "f_stop", 4, topY + bodyH - 4, lw - 4, 3,
                    fac.stopRequested and FN.tr("STOPPING...", "正在安全停机...") or ("■ " .. FN.tr("EMERGENCY STOP", "安全急停产线")),
                    nil, fac.stopRequested and colors.orange or colors.red,
                    fac.stopRequested and colors.black or colors.white, nil, colors.gray)
            else
                GFX.drawText(win, 4, topY + 3, fac.synced and FN.tr("All stations idle and ready.", "全部机械工位就绪，等待下达指令。") or FN.tr("Linking host 6699...", "正在握手加工中心主机 6699..."), colors.yellow, colors.gray, lw - 4)
                GFX.drawText(win, 4, topY + 5, string.format("▤ %s: %d    ◈ %s: %d", FN.tr("Vaults", "主仓容器"), fac.storages or 0, FN.tr("Tanks", "流体储罐"), fac.tanks or 0), colors.cyan, colors.gray, lw - 4)
                GFX.drawText(win, 4, topY + 7, string.format("★ %s: %d    + %s: %d", FN.tr("Recipes", "已同步配方"), #fac.recipes, FN.tr("Cart", "待产队列"), #fac.cart), colors.white, colors.gray, lw - 4)
                GFX.squircleBtn(win, "f_sub_list", 4, topY + bodyH - 4, lw - 4, 3,
                    "▶ " .. FN.tr("Browse Recipes", "前往配方工坊下单"), nil, colors.blue, colors.lime, nil, colors.gray)
            end

            -- 右上卡：机械动力应力仪表
            local suH = 6
            GFX.drawCard(win, rx, topY, rw, suH, colors.gray, colors.black, nil, "◈ " .. FN.tr("Kinetic SU", "动力应力"), colors.yellow)
            local kin = fac.kinetic or {}
            local kPct = math.min(100, kin.maxPct or 0)
            local kCol = (kin.over or kPct >= 85) and colors.red or ((kPct >= 70) and colors.orange or colors.lime)
            local rpmV = (kin.mainRaw ~= nil) and kin.mainRaw or kin.mainRpm
            GFX.drawText(win, rx + 2, topY + 2, string.format("SU: %s", kin.over and "OVERLOAD!" or (kPct .. "%")), kCol, colors.gray, rw - 11)
            if rpmV then GFX.drawText(win, rx + rw - 9, topY + 2, tostring(rpmV) .. "RPM", colors.cyan, colors.gray) end
            GFX.subBar(win, rx + 2, topY + 3, rw - 4, kPct / 100, kCol, colors.black, colors.gray, false)
            GFX.pill(win, "open_kinetic", rx + 2, topY + 4, rw - 4, FN.tr("Open Speed Studio >", "打开动力调速台 ▸"), colors.lightGray, colors.cyan, colors.gray)

            -- 右下卡：实时日志 & 最近完工历史
            local logY = topY + suH + 1
            local logH = bodyH - suH - 1
            GFX.drawCard(win, rx, logY, rw, logH, colors.gray, colors.black, nil,
                running and FN.tr("Live Logs", "产线日志") or FN.tr("Recent History", "最近生产记录"), colors.brown)
            local maxR = math.max(1, logH - 3)
            if running and #(fac.logs or {}) > 0 then
                for i = 1, math.min(#fac.logs, maxR) do
                    local lg = fac.logs[i]
                    GFX.drawText(win, rx + 2, logY + 1 + i, (lg.ts or "") .. " " .. (lg.msg or ""), colors.white, colors.gray, rw - 4)
                end
            elseif #(fac.history or {}) > 0 then
                for i = 1, math.min(#fac.history, maxR) do
                    local it = fac.history[i]
                    local rStr = "x" .. tostring(it.qty or 0)
                    GFX.drawText(win, rx + 2, logY + 1 + i, (it.name or "-"), colors.white, colors.gray, rw - #rStr - 5)
                    GFX.drawText(win, rx + rw - #rStr - 2, logY + 1 + i, rStr, (it.result == "ok") and colors.lime or colors.orange, colors.gray)
                end
            else
                GFX.drawText(win, rx + 2, logY + 2, FN.tr("No recent records.", "暂无记录"), colors.brown, colors.gray, rw - 4)
            end
        else
            -- 26x20 窄屏监控
            GFX.drawCard(win, 2, topY, w - 2, bodyH, colors.gray, colors.black)
            if running then
                GFX.drawText(win, 3, topY + 1, FN.recLabel(fac.mainTask), colors.yellow, colors.gray, w - 4)
                local tgt = fac.runGoal or 0
                local ratio = (tgt > 0) and math.min(1, (fac.runCount or 0) / tgt) or 0.5
                GFX.subBar(win, 3, topY + 2, w - 4, ratio, colors.lime, colors.black, colors.gray, false)
                GFX.drawText(win, 3, topY + 4, FN.translateStatusCn(fac.status), colors.cyan, colors.gray, w - 4)
                GFX.pill(win, "f_stop", 3, h - 2, w - 4, "■ " .. FN.tr("STOP", "急停"), colors.red, colors.white, colors.gray)
            else
                GFX.drawText(win, 3, topY + 2, FN.tr("Factory Ready", "加工中心待机"), colors.lime, colors.gray, w - 4)
                GFX.pill(win, "f_sub_list", 3, topY + 5, w - 4, FN.tr("Recipes", "去选配方"), colors.blue, colors.lime, colors.gray)
            end
        end
        return
    end

    -- ----- 配方列表子页 (Split-View: 左列表 + 右详情下单卡) -----
    local filtered = FN.getFilteredRecipes()
    local selFound = false
    for _, e in ipairs(filtered) do if e.idx == fac.selectedIdx then selFound = true; break end end
    if not selFound and #filtered > 0 then fac.selectedIdx = filtered[1].idx end
    local selRec = fac.recipes[fac.selectedIdx]

    local topY = 4
    local bodyH = h - 5
    local lw = isWide and math.floor((w - 3) * 0.56) or (w - 2)
    local lx = 2

    -- 左卡：配方浏览卡片
    GFX.drawCard(win, lx, topY, lw, bodyH, colors.gray, colors.black)

    -- 搜索栏 + 软键盘 + 清除 + 筛选 (row topY+1)
    local hasQ = (fac.search ~= "")
    local kbW = isWide and 3 or 0
    local clrW = hasQ and 3 or 0
    local sbW = lw - 3 - kbW - clrW - (isWide and 15 or 0)
    local sbTxt = hasQ and (fac.search .. (fac.searching and "_" or ""))
        or (fac.searching and FN.tr("Type..._", "输入..._") or ("⌕ " .. FN.tr("Search", "搜配方/拼音")))
    GFX.pill(win, "f_focus_search", lx + 1, topY + 1, math.max(8, sbW), sbTxt,
        fac.searching and colors.blue or colors.lightGray, hasQ and colors.white or colors.brown, colors.gray)
    local sx = lx + 1 + math.max(8, sbW)
    if hasQ then
        GFX.pill(win, "f_clear_search", sx, topY + 1, 3, "X", colors.red, colors.white, colors.gray)
        sx = sx + 3
    end
    if isWide then
        GFX.pill(win, "f_toggle_kb", sx, topY + 1, 3, "⌨", fac.touchKb and colors.yellow or colors.lightGray, fac.touchKb and colors.black or colors.white, colors.gray)
        sx = sx + 3
        local dl = fac.dirLevel or "fav"
        GFX.pill(win, "f_dir_fav",   sx,     topY + 1, 5, "★藏", dl == "fav" and colors.yellow or colors.lightGray, dl == "fav" and colors.black or colors.white, colors.gray)
        GFX.pill(win, "f_open_dirs", sx + 5, topY + 1, 5, "目录", dl ~= "fav" and colors.lime or colors.lightGray,   dl ~= "fav" and colors.black or colors.white, colors.gray)
        GFX.pill(win, "f_toggle_craftable", sx + 10, topY + 1, math.max(4, lx + lw - 1 - (sx + 10)), "可造",
            fac.onlyCraftable and colors.cyan or colors.lightGray, fac.onlyCraftable and colors.black or colors.brown, colors.gray)
    end

    local drawTop = topY + 2
    local kbH = (isWide and fac.touchKb) and 2 or 0
    if kbH > 0 then
        drawTouchKb(win, lx + 1, drawTop, lw - 2, "fk_", colors.gray)
        drawTop = drawTop + 2
    end

    local dl = fac.dirLevel or "fav"
    local showMods = fac.synced and (#fac.recipes > 0) and (not hasQ) and (dl == "mods")
    local showSubs = fac.synced and (#fac.recipes > 0) and (not hasQ) and (dl == "subcats")

    -- 面包屑返回条
    if fac.synced and (not hasQ) and (dl == "subcats" or dl == "items") then
        local skipSub = (dl == "items" and fac.category ~= "all")
        local backId  = (dl == "subcats" or skipSub) and "f_open_dirs" or "f_dir_back_subs"
        local backLbl = (dl == "subcats" or skipSub) and FN.tr("<Mods", "<模组") or FN.tr("<Dirs", "<分类")
        GFX.pill(win, backId, lx + 1, drawTop, 6, backLbl, colors.blue, colors.white, colors.gray)
        local crumb = (dl == "subcats" or skipSub) and FN.getPadModLabel(fac.modFilter) or FN.getPadSubLabel(fac.subCat)
        GFX.drawText(win, lx + 8, drawTop, crumb, colors.yellow, colors.gray, lw - 9)
        drawTop = drawTop + 1
    end

    local navY = topY + bodyH - (isWide and 2 or 4)
    local drawRows = math.max(2, navY - drawTop)
    local totalPages = 1

    if not fac.synced or #fac.recipes == 0 then
        GFX.drawText(win, lx + 2, drawTop + 1, FN.tr("Linking Factory 6699...", "正在连接加工中心 6699..."), colors.orange, colors.gray, lw - 4)
    elseif showMods then
        local mFolders = FN.getPadRecipeModCounts()
        totalPages = math.max(1, math.ceil(math.max(1, #mFolders) / drawRows))
        fac.page = math.max(1, math.min(totalPages, fac.page))
        local sP = (fac.page - 1) * drawRows + 1
        for p = sP, math.min(#mFolders, sP + drawRows - 1) do
            local mf = mFolders[p]
            local ry = drawTop + (p - sP)
            local isAll = (mf.id == "all")
            local rBg = isAll and colors.lightGray or colors.gray
            GFX.fillRect(win, lx + 1, ry, lw - 2, 1, rBg)
            local cStr = string.format("(%d)", mf.count)
            GFX.drawText(win, lx + 2, ry, (isAll and "◆ " or "▸ ") .. FN.getPadModLabel(mf.id), isAll and colors.lime or colors.white, rBg, lw - #cStr - 5)
            GFX.drawText(win, lx + lw - #cStr - 2, ry, cStr, colors.cyan, rBg)
            table.insert(osState.buttons, { id = "f_pick_mod_" .. mf.id, x1 = lx + 1, y1 = ry, x2 = lx + lw - 2, y2 = ry })
        end
    elseif showSubs then
        local folders = FN.getPadSubFolders()
        totalPages = math.max(1, math.ceil(math.max(1, #folders) / drawRows))
        fac.page = math.max(1, math.min(totalPages, fac.page))
        local sP = (fac.page - 1) * drawRows + 1
        for p = sP, math.min(#folders, sP + drawRows - 1) do
            local fd = folders[p]
            local ry = drawTop + (p - sP)
            local isAll = (fd.id == "__ALL__")
            local rBg = isAll and colors.lightGray or colors.gray
            GFX.fillRect(win, lx + 1, ry, lw - 2, 1, rBg)
            local cStr = string.format("(%d)", fd.count)
            GFX.drawText(win, lx + 2, ry, (isAll and "◆ " or "▸ ") .. FN.getPadSubLabel(fd.id), isAll and colors.lime or colors.white, rBg, lw - #cStr - 5)
            GFX.drawText(win, lx + lw - #cStr - 2, ry, cStr, colors.cyan, rBg)
            table.insert(osState.buttons, { id = "f_sub_" .. fd.id, x1 = lx + 1, y1 = ry, x2 = lx + lw - 2, y2 = ry })
        end
    elseif #filtered == 0 then
        GFX.drawText(win, lx + 2, drawTop + 1, (dl == "fav" and not hasQ) and FN.tr("No favorites yet", "暂无收藏配方") or FN.tr("No matching recipes", "无匹配配方"), colors.brown, colors.gray, lw - 4)
        if dl == "fav" and not hasQ then
            GFX.pill(win, "f_open_dirs", lx + 2, drawTop + 3, math.min(lw - 4, 16), FN.tr("Browse Mods", "打开模组目录"), colors.blue, colors.lime, colors.gray)
        end
    else
        totalPages = math.max(1, math.ceil(math.max(1, #filtered) / drawRows))
        fac.page = math.max(1, math.min(totalPages, fac.page))
        local sPos = (fac.page - 1) * drawRows + 1
        for pos = sPos, math.min(#filtered, sPos + drawRows - 1) do
            local entry = filtered[pos]
            local rec = entry.rec
            local ry = drawTop + (pos - sPos)
            local isSel = (entry.idx == fac.selectedIdx)
            local isFav = FN.isPadFav(rec)
            local rBg = isSel and colors.blue or colors.gray
            local meta = CTX.KIND_META[rec.kind] or { tag = "???", bg = colors.lightGray, fg = colors.white }
            local inCart = FN.getCartQty(entry.idx)
            GFX.fillRect(win, lx + 1, ry, lw - 2, 1, rBg)
            if isSel then GFX.drawText(win, lx + 1, ry, "\149", colors.lime, rBg) end
            GFX.drawText(win, lx + 2, ry, meta.tag, meta.fg, meta.bg)
            local nx = lx + 6
            local rTag = (inCart > 0) and ("+" .. inCart) or ""
            local nw = (lx + lw - 2 - #rTag) - nx
            if isFav then
                GFX.drawText(win, nx, ry, "★", colors.yellow, rBg)
                nx = nx + 2; nw = nw - 2
            end
            GFX.drawText(win, nx, ry, FN.recLabel(rec), rec.missing and colors.pink or (isSel and colors.yellow or colors.white), rBg, nw)
            if #rTag > 0 then
                GFX.drawText(win, lx + lw - #rTag - 2, ry, rTag, colors.orange, rBg)
            else
                GFX.drawText(win, lx + lw - 2, ry, rec.missing and "!" or "\7", rec.missing and colors.red or colors.lime, rBg)
            end
            table.insert(osState.buttons, { id = "f_sel_" .. entry.idx, x1 = lx + 1, y1 = ry, x2 = lx + lw - 2, y2 = ry })
        end
    end

    -- 翻页条 + 亚像素页码滑轨
    GFX.pill(win, "f_prev_p", lx + 1, navY, 4, "\17", fac.page > 1 and colors.blue or colors.lightGray, colors.white, colors.gray)
    local pStr = string.format("%d/%d", fac.page, totalPages)
    local scrubX = lx + 6
    local scrubW = lw - 12 - #pStr - 1
    if scrubW >= 4 and totalPages > 1 then
        GFX.subBar(win, scrubX, navY, scrubW, (fac.page - 1) / math.max(1, totalPages - 1), colors.cyan, colors.black, colors.gray, true)
        table.insert(osState.buttons, { id = "f_page_scrub", x1 = scrubX, y1 = navY, x2 = scrubX + scrubW - 1, y2 = navY, arg = totalPages })
        GFX.drawText(win, scrubX + scrubW + 1, navY, pStr, colors.brown, colors.gray)
    else
        GFX.drawText(win, lx + math.floor((lw - #pStr) / 2), navY, pStr, colors.white, colors.gray)
    end
    GFX.pill(win, "f_next_p", lx + lw - 5, navY, 4, "\16", fac.page < totalPages and colors.blue or colors.lightGray, colors.white, colors.gray)

    -- ===== 右卡：平板分屏配方详情与下单台 (仅 w >= 44) =====
    if isWide then
        local rx = lx + lw + 1
        local rw = w - rx
        GFX.drawCard(win, rx, topY, rw, bodyH, colors.gray, colors.black, nil, FN.tr("Inspector", "配方详情"), colors.yellow)

        if selRec then
            local meta = CTX.KIND_META[selRec.kind] or { tag = "???", bg = colors.lightGray, fg = colors.white }
            local isFavSel = FN.isPadFav(selRec)
            GFX.drawText(win, rx + 2, topY + 2, FN.recLabel(selRec), colors.white, colors.gray, rw - 7)
            GFX.pill(win, "f_fav", rx + rw - 5, topY + 2, 4, isFavSel and "★" or "☆",
                isFavSel and colors.yellow or colors.lightGray, isFavSel and colors.black or colors.white, colors.gray)

            GFX.drawText(win, rx + 2, topY + 3, meta.tag, meta.fg, meta.bg)
            GFX.drawText(win, rx + 6, topY + 3, FN.getPadModLabel(FN.getPadRecipeMod(selRec)), colors.cyan, colors.gray, rw - 8)

            -- 可造性诊断
            if selRec.missing then
                GFX.drawText(win, rx + 2, topY + 5, "! " .. FN.tr("No station:", "缺工位:") .. tostring(selRec.missing), colors.red, colors.gray, rw - 4)
            elseif selRec.missSummary and selRec.missSummary ~= "" then
                GFX.drawText(win, rx + 2, topY + 5, "! " .. FN.tr("Lack:", "缺:") .. selRec.missSummary, colors.orange, colors.gray, rw - 4)
            elseif (selRec.maxCraft or 0) > 0 then
                GFX.drawText(win, rx + 2, topY + 5, string.format("✓ %s x%d", FN.tr("Ready · Max", "原料充足·可产"), selRec.maxCraft), colors.lime, colors.gray, rw - 4)
            else
                GFX.drawText(win, rx + 2, topY + 5, "· " .. FN.tr("Tap Start to craft", "点击下方开产"), colors.brown, colors.gray, rw - 4)
            end

            -- 数量滑条与步进胶囊
            local qY = topY + 7
            local qStr = (fac.qty == 0) and FN.tr("Infinite", "无限循环") or ("x" .. tostring(fac.qty))
            GFX.drawText(win, rx + 2, qY, FN.tr("Qty:", "数量:"), colors.brown, colors.gray)
            GFX.drawText(win, rx + rw - FN.utf8Width(qStr) - 2, qY, qStr, colors.yellow, colors.gray)

            local steps = CTX.SLIDER_STEPS
            local sIdx = 4
            for i, v in ipairs(steps) do if v == fac.qty then sIdx = i; break end end
            GFX.subBar(win, rx + 2, qY + 1, rw - 4, (sIdx - 1) / (#steps - 1), colors.lime, colors.black, colors.gray, true)
            table.insert(osState.buttons, { id = "f_qty_slider", x1 = rx + 2, y1 = qY + 1, x2 = rx + rw - 3, y2 = qY + 1 })

            local qw = math.floor((rw - 5) / 4)
            GFX.pill(win, "f_m16", rx + 2,          qY + 3, qw, "-16", colors.lightGray, colors.pink,   colors.gray)
            GFX.pill(win, "f_m1",  rx + 2 + qw + 1, qY + 3, qw, "-1",  colors.lightGray, colors.orange, colors.gray)
            GFX.pill(win, "f_p1",  rx + 2 + (qw+1)*2, qY + 3, qw, "+1", colors.lightGray, colors.lime,  colors.gray)
            GFX.pill(win, "f_p16", rx + 2 + (qw+1)*3, qY + 3, rw - 4 - (qw+1)*3, "+16", colors.lightGray, colors.yellow, colors.gray)

            local pw3 = math.floor((rw - 4) / 3)
            GFX.pill(win, "f_qset_16", rx + 2,          qY + 5, pw3, "16",  fac.qty == 16 and colors.blue or colors.lightGray, colors.white, colors.gray)
            GFX.pill(win, "f_qset_64", rx + 2 + pw3 + 1, qY + 5, pw3, "64", fac.qty == 64 and colors.blue or colors.lightGray, colors.white, colors.gray)
            GFX.pill(win, "f_qset_0",  rx + 2 + (pw3+1)*2, qY + 5, rw - 4 - (pw3+1)*2, FN.tr("Inf", "无限"), fac.qty == 0 and colors.purple or colors.lightGray, colors.yellow, colors.gray)

            -- 运行中迷你监控条（不遮挡浏览）
            if fac.hostMode == "run" then
                local mY = topY + bodyH - 6
                local tgt = fac.runGoal or 0
                local pS = (tgt > 0) and string.format("%d%%", math.floor(math.min(1, (fac.runCount or 0) / tgt) * 100)) or "INF"
                GFX.fillRect(win, rx + 1, mY, rw - 2, 1, colors.blue)
                GFX.drawText(win, rx + 2, mY, "⚙" .. FN.recLabel(fac.mainTask) .. " " .. pS, colors.yellow, colors.blue, rw - 7)
                table.insert(osState.buttons, { id = "f_sub_live", x1 = rx + 2, y1 = mY, x2 = rx + rw - 6, y2 = mY })
                GFX.pill(win, "f_stop", rx + rw - 5, mY, 4, "■", colors.red, colors.white, colors.blue)
            end

            -- 底部双圆角大按钮：+加购 | ▶立即开产
            local actY = topY + bodyH - 4
            local canOne = fac.synced and (not selRec.missing) and (fac.storages > 0)
            local hw = math.floor((rw - 5) / 2)
            GFX.squircleBtn(win, "f_add_cart", rx + 2, actY, hw, 3,
                FN.tr("+ Cart", "+加购"), #fac.cart > 0 and ("车:" .. #fac.cart) or nil,
                canOne and colors.blue or colors.lightGray, canOne and colors.yellow or colors.brown, colors.cyan, colors.gray)
            local busy = (fac.hostMode == "run")
            local goId = (#fac.cart > 0 and fac.synced and not busy) and "f_start_cart" or "f_start_one"
            local goLbl = (#fac.cart > 0 and fac.synced and not busy) and ("▶队列(" .. #fac.cart .. ")")
                or (canOne and (busy and "▶追加" or "▶开产") or "等待")
            GFX.squircleBtn(win, goId, rx + 2 + hw + 1, actY, rw - 4 - hw - 1, 3,
                goLbl, nil,
                canOne and (busy and colors.cyan or colors.lime) or colors.red,
                canOne and colors.black or colors.white, nil, colors.gray)
        else
            GFX.drawText(win, rx + 2, topY + 3, FN.tr("Select a recipe", "请在左侧选择配方"), colors.brown, colors.gray, rw - 4)
        end
    else
        -- 26x20 窄屏底部精简下单条
        local actY = h - 2
        local canOne = fac.synced and selRec and (not selRec.missing) and (fac.storages > 0)
        local half = math.floor((w - 3) / 2)
        GFX.pill(win, "f_add_cart", 2, actY, half, "+加购(" .. fac.qty .. ")", colors.blue, colors.yellow, colors.gray)
        GFX.pill(win, "f_start_one", 3 + half, actY, w - 3 - half, canOne and "▶ 开产" or "等待", canOne and colors.lime or colors.red, canOne and colors.black or colors.white, colors.gray)
    end
end

-- ============================================================
-- [APP 2: 生产队列 Cart Split-View]
-- ============================================================
function FN.renderCartApp(win, w, h)
    local fac = osState.fac
    local isWide = (w >= 44 and h >= 24)
    local orders, pcs = FN.getCartTotals()
    local topY, bodyH = 3, h - 4

    local lw = isWide and math.floor((w - 3) * 0.60) or (w - 2)
    GFX.drawCard(win, 2, topY, lw, bodyH, colors.gray, colors.black, nil,
        string.format("🛒 %s (%d%s / %d%s)", FN.tr("Queue", "生产队列"), orders, FN.tr("o", "项"), pcs, FN.tr("p", "件")), colors.yellow)

    local listTop = topY + 2
    local listRows = math.max(3, bodyH - (isWide and 4 or 7))
    local totalPages = math.max(1, math.ceil(math.max(1, orders) / listRows))
    fac.cartPage = math.max(1, math.min(totalPages, fac.cartPage))

    if orders == 0 then
        GFX.drawText(win, 4, listTop + 1, FN.tr("Cart is empty.", "购物车为空，去配方工坊点 +加购 吧！"), colors.brown, colors.gray, lw - 4)
    else
        local sI = (fac.cartPage - 1) * listRows + 1
        for i = sI, math.min(orders, sI + listRows - 1) do
            local entry = fac.cart[i]
            local rec = fac.recipes[entry.recIdx]
            local ry = listTop + (i - sI)
            local rBg = ((i % 2) == 0) and colors.gray or colors.black
            GFX.fillRect(win, 3, ry, lw - 2, 1, rBg)
            local delX = 2 + lw - 2
            local plusX = delX - 2
            local qStr = "x" .. tostring(entry.qty)
            local qX = plusX - #qStr - 1
            local minX = qX - 2
            GFX.drawText(win, 4, ry, rec and FN.recLabel(rec) or ("#" .. tostring(entry.recIdx)), colors.white, rBg, math.max(4, minX - 5))
            GFX.drawText(win, minX, ry, "-", colors.orange, rBg)
            table.insert(osState.buttons, { id = "f_csub_" .. i, x1 = minX, y1 = ry, x2 = minX, y2 = ry })
            GFX.drawText(win, qX, ry, qStr, colors.yellow, rBg)
            GFX.drawText(win, plusX, ry, "+", colors.lime, rBg)
            table.insert(osState.buttons, { id = "f_cadd_" .. i, x1 = plusX, y1 = ry, x2 = plusX, y2 = ry })
            GFX.drawText(win, delX, ry, "X", colors.red, rBg)
            table.insert(osState.buttons, { id = "f_cdel_" .. i, x1 = delX, y1 = ry, x2 = delX, y2 = ry })
        end
    end

    local navY = listTop + listRows
    GFX.pill(win, "f_cprev", 3, navY, 4, "\17", fac.cartPage > 1 and colors.blue or colors.lightGray, colors.white, colors.gray)
    local pStr = string.format("%d/%d", fac.cartPage, totalPages)
    GFX.drawText(win, 2 + math.floor((lw - #pStr) / 2), navY, pStr, colors.brown, colors.gray)
    GFX.pill(win, "f_cnext", 2 + lw - 5, navY, 4, "\16", fac.cartPage < totalPages and colors.blue or colors.lightGray, colors.white, colors.gray)

    local canGo = fac.synced and (orders > 0) and (fac.storages > 0)
    if isWide then
        local rx = 2 + lw + 1
        local rw = w - rx
        GFX.drawCard(win, rx, topY, rw, bodyH, colors.gray, colors.black, nil, FN.tr("Dispatch", "派单控制"), colors.cyan)
        GFX.drawText(win, rx + 2, topY + 2, string.format("%s: %d", FN.tr("Orders", "待产项数"), orders), colors.white, colors.gray)
        GFX.drawText(win, rx + 2, topY + 3, string.format("%s: %d", FN.tr("Pieces", "合计数量"), pcs), colors.yellow, colors.gray)

        GFX.drawText(win, rx + 2, topY + 5, FN.tr("Output Destination:", "成品出货去向:"), colors.brown, colors.gray, rw - 4)
        GFX.pill(win, "f_dest_str", rx + 2, topY + 6, rw - 4, (not FN.isChestOut() and "● " or "○ ") .. FN.tr("Main Storage", "存入主仓库"),
            not FN.isChestOut() and colors.cyan or colors.lightGray, not FN.isChestOut() and colors.black or colors.white, colors.gray)
        GFX.pill(win, "f_dest_chs", rx + 2, topY + 8, rw - 4,
            fac.hasChest and ((FN.isChestOut() and "● " or "○ ") .. FN.tr("Output Chest", "发往出货箱")) or FN.tr("No Chest Set", "主机未设箱"),
            FN.isChestOut() and colors.orange or colors.lightGray, FN.isChestOut() and colors.black or colors.brown, colors.gray)

        GFX.pill(win, "f_cart_clear", rx + 2, topY + 11, rw - 4, FN.tr("Clear Queue", "清空全部队列"), colors.lightGray, colors.pink, colors.gray)

        GFX.squircleBtn(win, "f_start_cart", rx + 2, topY + bodyH - 4, rw - 4, 3,
            canGo and ("▶ " .. FN.tr("CRAFT ALL", "一键批量开产")) or FN.tr("EMPTY", "队列为空"), nil,
            canGo and colors.lime or colors.lightGray, canGo and colors.black or colors.brown, nil, colors.gray)
    else
        GFX.pill(win, "f_cart_clear", 3, h - 4, 7, "清空", colors.red, colors.white, colors.gray)
        GFX.pill(win, "f_start_cart", 11, h - 4, w - 12, canGo and "▶ 批量生产" or "队列空", canGo and colors.lime or colors.lightGray, canGo and colors.black or colors.brown, colors.gray)
    end
end

-- ============================================================
-- [APP 3: 全仓与蛙港速递 Vault & Kits Split-View]
-- ============================================================
function FN.renderVaultApp(win, w, h)
    local fac = osState.fac
    local isWide = (w >= 44 and h >= 24)
    local isKits = (fac.vaultSubView == "kits")
    local pct = (fac.vaultTotal > 0) and math.min(100, math.floor((fac.vaultUsed / fac.vaultTotal) * 100 + 0.5)) or 0
    local pCol = (pct >= 85) and colors.red or ((pct >= 65) and colors.orange or colors.lime)

    -- 顶部工具条 (Row 2)
    GFX.fillRect(win, 1, 2, w, 1, colors.black)
    GFX.drawText(win, 2, 2, string.format("▤%d%%", pct), pCol, colors.black)
    if isWide then
        GFX.subBar(win, 7, 2, 10, pct / 100, pCol, colors.gray, colors.black, false)
    end
    local tx = isWide and 18 or 7
    GFX.pill(win, "v_sub_toggle", tx, 2, isWide and 9 or 6, isKits and FN.tr("Items", "切全仓") or FN.tr("Kits", "套装包"),
        isKits and colors.lime or colors.purple, isKits and colors.black or colors.white, colors.black)
    GFX.pill(win, "v_defrag", w - 10, 2, 6, FN.tr("Tidy", "理仓"), colors.lime, colors.black, colors.black)
    GFX.pill(win, "v_sync",   w - 3,  2, 3, "↻", colors.lightGray, colors.white, colors.black)

    local topY, bodyH = 4, h - 5
    local lw = isWide and math.floor((w - 3) * 0.56) or (w - 2)
    local rx = 2 + lw + 1
    local rw = w - rx

    -- ----- 套装 Kits 视图 -----
    if isKits then
        local kits = fac.kitList or {}
        if fac.kitSelIdx > #kits then fac.kitSelIdx = math.max(1, #kits) end
        local selKit = kits[fac.kitSelIdx]

        GFX.drawCard(win, 2, topY, lw, bodyH, colors.gray, colors.black, nil, "📦 " .. FN.tr("Supply Kits", "工程套装列表"), colors.purple)
        if #kits == 0 then
            GFX.drawText(win, 4, topY + 2, FN.tr("No kits synced (Tap ↻)", "暂无套装，点右上角 ↻ 同步"), colors.brown, colors.gray, lw - 4)
        else
            for i = 1, math.min(#kits, bodyH - 3) do
                local k = kits[i]
                local ry = topY + 1 + i
                local isSel = (i == fac.kitSelIdx)
                local rBg = isSel and colors.blue or colors.gray
                GFX.fillRect(win, 3, ry, lw - 2, 1, rBg)
                GFX.drawText(win, 4, ry, k.name, isSel and colors.yellow or colors.white, rBg, lw - 9)
                GFX.drawText(win, 2 + lw - 6, ry, tostring(#k.items) .. "项", colors.cyan, rBg)
                table.insert(osState.buttons, { id = "vk_sel_" .. i, x1 = 3, y1 = ry, x2 = 2 + lw - 2, y2 = ry })
            end
        end

        if isWide then
            GFX.drawCard(win, rx, topY, rw, bodyH, colors.gray, colors.black, nil, selKit and selKit.name or FN.tr("Kit Detail", "套装清单"), colors.yellow)
            if selKit then
                local maxIt = math.max(2, bodyH - 9)
                for i = 1, math.min(#selKit.items, maxIt) do
                    local it = selKit.items[i]
                    local ok = (it.have or 0) >= (it.qty or 1)
                    local st = string.format("%s/%d", FN.formatCountShort(it.have or 0), it.qty or 1)
                    GFX.drawText(win, rx + 2, topY + 1 + i, it.name or it.id, ok and colors.white or colors.yellow, colors.gray, rw - #st - 5)
                    GFX.drawText(win, rx + rw - #st - 2, topY + 1 + i, st, ok and colors.lime or colors.orange, colors.gray)
                end
            end
            if fac.expressReady then
                local ey = topY + bodyH - 6
                local addrs = (type(fac.expressAddrs) == "table" and #fac.expressAddrs > 0) and fac.expressAddrs or { "工地" }
                fac.expressAddrIdx = math.max(1, math.min(#addrs, fac.expressAddrIdx))
                GFX.pill(win, "v_exp_prev", rx + 2, ey, 3, "\17", colors.lightGray, colors.yellow, colors.gray)
                GFX.drawText(win, rx + 6, ey, "发:" .. addrs[fac.expressAddrIdx], colors.yellow, colors.gray, rw - 12)
                GFX.pill(win, "v_exp_next", rx + rw - 5, ey, 3, "\16", colors.lightGray, colors.yellow, colors.gray)
                GFX.pill(win, "v_kit_express", rx + 2, ey + 1, rw - 4, "▶ 整套蛙港速递", (fac.synced and selKit) and colors.cyan or colors.lightGray, colors.black, colors.gray)
            end
            local hw = math.floor((rw - 5) / 2)
            GFX.squircleBtn(win, "v_kit_take", rx + 2, topY + bodyH - 3, hw, 2, "▶整包取", nil, (fac.synced and selKit and fac.hasChest) and colors.lime or colors.red, colors.black, nil, colors.gray)
            GFX.squircleBtn(win, "v_kit_cart", rx + 3 + hw, topY + bodyH - 3, rw - 5 - hw, 2, "◆缺件购", nil, colors.purple, colors.white, nil, colors.gray)
        end
        return
    end

    -- ----- 全仓物品 Split-View -----
    GFX.drawCard(win, 2, topY, lw, bodyH, colors.gray, colors.black)
    local hasQ = (fac.vaultSearch ~= "")
    local sbW = lw - (isWide and (hasQ and 19 or 16) or (hasQ and 13 or 10))
    local sbTxt = hasQ and (fac.vaultSearch .. (fac.vaultSearching and "_" or ""))
        or (fac.vaultSearching and "输入_" or "⌕ 搜库存/拼音")
    GFX.pill(win, "v_search", 3, topY + 1, math.max(7, sbW), sbTxt, fac.vaultSearching and colors.blue or colors.lightGray, hasQ and colors.white or colors.brown, colors.gray)
    local vx = 3 + math.max(7, sbW)
    if hasQ then GFX.pill(win, "v_clear", vx, topY + 1, 3, "X", colors.red, colors.white, colors.gray); vx = vx + 3 end
    if isWide then
        GFX.pill(win, "v_toggle_kb", vx, topY + 1, 3, "⌨", fac.vaultTouchKb and colors.yellow or colors.lightGray, fac.vaultTouchKb and colors.black or colors.white, colors.gray)
        vx = vx + 3
    end
    local vDirAct = (fac.vaultDirLevel ~= "items") or (fac.vaultModFilter ~= "all") or (fac.vaultSubCat ~= nil)
    GFX.pill(win, "v_open_dirs", vx, topY + 1, 5, "目录", vDirAct and colors.cyan or colors.lightGray, vDirAct and colors.black or colors.white, colors.gray)
    GFX.pill(win, "v_top_hogs", vx + 5, topY + 1, math.max(4, 2 + lw - 1 - (vx + 5)), "大户", fac.vaultTopHogs and colors.orange or colors.lightGray, fac.vaultTopHogs and colors.black or colors.pink, colors.gray)

    local drawTop = topY + 2
    if isWide and fac.vaultTouchKb then
        drawTouchKb(win, 3, drawTop, lw - 2, "vk_", colors.gray)
        drawTop = drawTop + 2
    end

    local vdl = fac.vaultDirLevel or "items"
    local vShowMods = fac.synced and (not hasQ) and (not fac.vaultTopHogs) and (vdl == "mods")
    local vShowSubs = fac.synced and (not hasQ) and (not fac.vaultTopHogs) and (vdl == "subcats")
    if fac.synced and (not hasQ) and (not fac.vaultTopHogs) and (vdl == "mods" or vdl == "subcats" or (vdl == "items" and (fac.vaultModFilter ~= "all" or fac.vaultSubCat ~= nil))) then
        local backId = (vdl == "mods") and "v_dir_all_flat" or ((vdl == "subcats") and "v_open_dirs" or "v_sub_back")
        local backLbl = (vdl == "mods") and "<全仓" or ((vdl == "subcats") and "<模组" or "<分类")
        GFX.pill(win, backId, 3, drawTop, 6, backLbl, colors.blue, colors.white, colors.gray)
        local mTxt = (fac.vaultModFilter == "__vfav__") and "★常用"
            or ((fac.vaultModFilter == "__vrecent__") and "最近取过"
            or ((fac.vaultModFilter == "all") and "全仓" or FN.getPadModLabel(fac.vaultModFilter)))
        local crumb = (vdl == "mods") and "选择模组" or ((vdl == "subcats") and mTxt or (mTxt .. ">" .. FN.getPadSubLabel(fac.vaultSubCat or "__ALL__")))
        GFX.drawText(win, 10, drawTop, crumb, colors.yellow, colors.gray, lw - 11)
        drawTop = drawTop + 1
    end

    local filtered = FN.getFilteredPadVault()
    local selItem = nil
    for _, it in ipairs(filtered) do if it.id == fac.vaultSelId then selItem = it; break end end
    if not selItem and #filtered > 0 then selItem = filtered[1]; fac.vaultSelId = selItem.id end

    local navY = topY + bodyH - (isWide and 2 or 4)
    local drawRows = math.max(2, navY - drawTop)
    local totalPages = 1

    if not fac.synced then
        GFX.drawText(win, 4, drawTop + 1, "等待连接主机 6699...", colors.orange, colors.gray, lw - 4)
    elseif vShowMods then
        local mFolders = FN.getPadVaultModCounts()
        totalPages = math.max(1, math.ceil(math.max(1, #mFolders) / drawRows))
        fac.vaultPage = math.max(1, math.min(totalPages, fac.vaultPage))
        local sP = (fac.vaultPage - 1) * drawRows + 1
        for p = sP, math.min(#mFolders, sP + drawRows - 1) do
            local mf = mFolders[p]
            local ry = drawTop + (p - sP)
            local mName = (mf.id == "__vfav__") and "★ 常用物品" or ((mf.id == "__vrecent__") and "↺ 最近取过" or ((mf.id == "all") and "◆ 全仓物品" or ("▸ " .. FN.getPadModLabel(mf.id))))
            local cStr = string.format("(%d)", mf.count)
            GFX.drawText(win, 4, ry, mName, (mf.id == "__vfav__") and colors.yellow or colors.white, colors.gray, lw - #cStr - 5)
            GFX.drawText(win, 2 + lw - #cStr - 2, ry, cStr, colors.cyan, colors.gray)
            table.insert(osState.buttons, { id = "v_pick_mod_" .. mf.id, x1 = 3, y1 = ry, x2 = 2 + lw - 2, y2 = ry })
        end
    elseif vShowSubs then
        local folders = FN.getPadVaultSubFolders()
        totalPages = math.max(1, math.ceil(math.max(1, #folders) / drawRows))
        fac.vaultPage = math.max(1, math.min(totalPages, fac.vaultPage))
        local sP = (fac.vaultPage - 1) * drawRows + 1
        for p = sP, math.min(#folders, sP + drawRows - 1) do
            local fd = folders[p]
            local ry = drawTop + (p - sP)
            local cStr = string.format("(%d)", fd.count)
            GFX.drawText(win, 4, ry, (fd.id == "__ALL__" and "◆ " or "▸ ") .. FN.getPadSubLabel(fd.id), fd.id == "__ALL__" and colors.lime or colors.white, colors.gray, lw - #cStr - 5)
            GFX.drawText(win, 2 + lw - #cStr - 2, ry, cStr, colors.cyan, colors.gray)
            table.insert(osState.buttons, { id = "v_sub_" .. fd.id, x1 = 3, y1 = ry, x2 = 2 + lw - 2, y2 = ry })
        end
    elseif #filtered == 0 then
        GFX.drawText(win, 4, drawTop + 1, "无匹配库存物品", colors.brown, colors.gray, lw - 4)
    else
        totalPages = math.max(1, math.ceil(math.max(1, #filtered) / drawRows))
        fac.vaultPage = math.max(1, math.min(totalPages, fac.vaultPage))
        local sI = (fac.vaultPage - 1) * drawRows + 1
        for i = sI, math.min(#filtered, sI + drawRows - 1) do
            local it = filtered[i]
            local ry = drawTop + (i - sI)
            local isSel = (it.id == fac.vaultSelId)
            local rBg = isSel and colors.blue or colors.gray
            GFX.fillRect(win, 3, ry, lw - 2, 1, rBg)
            if isSel then GFX.drawText(win, 3, ry, "\149", colors.lime, rBg) end
            local isPin = fac.vaultFavs and fac.vaultFavs[it.id] == true
            local hasRec = (FN.findPadRecipeForItem(it.id) ~= nil)
            local cStr = fac.vaultTopHogs and (tostring(it.slots or 1) .. "格") or ("x" .. FN.formatCountShort(it.count))
            local cW = FN.utf8Width(cStr)
            local nx = 4
            if isPin then GFX.drawText(win, nx, ry, "★", colors.yellow, rBg); nx = nx + 2
            elseif hasRec then GFX.drawText(win, nx, ry, "◆", colors.orange, rBg); nx = nx + 2 end
            GFX.drawText(win, nx, ry, it.name, isSel and colors.yellow or colors.white, rBg, (2 + lw - cW - 2) - nx)
            GFX.drawText(win, 2 + lw - cW - 2, ry, cStr, fac.vaultTopHogs and colors.orange or colors.cyan, rBg)
            table.insert(osState.buttons, { id = "v_sel_" .. i, x1 = 3, y1 = ry, x2 = 2 + lw - 2, y2 = ry })
        end
    end

    GFX.pill(win, "v_prev", 3, navY, 4, "\17", fac.vaultPage > 1 and colors.blue or colors.lightGray, colors.white, colors.gray)
    local pStr = string.format("%d/%d", fac.vaultPage, totalPages)
    local scX = 8
    local scW = lw - 12 - #pStr - 1
    if scW >= 4 and totalPages > 1 then
        GFX.subBar(win, scX, navY, scW, (fac.vaultPage - 1) / math.max(1, totalPages - 1), colors.cyan, colors.black, colors.gray, true)
        table.insert(osState.buttons, { id = "v_page_scrub", x1 = scX, y1 = navY, x2 = scX + scW - 1, y2 = navY, arg = totalPages })
        GFX.drawText(win, scX + scW + 1, navY, pStr, colors.brown, colors.gray)
    else
        GFX.drawText(win, 2 + math.floor((lw - #pStr) / 2), navY, pStr, colors.white, colors.gray)
    end
    GFX.pill(win, "v_next", 2 + lw - 5, navY, 4, "\16", fac.vaultPage < totalPages and colors.blue or colors.lightGray, colors.white, colors.gray)

    -- ===== 右卡：平板分屏库存详情 + 蛙港速递 + 补产 =====
    if isWide then
        GFX.drawCard(win, rx, topY, rw, bodyH, colors.gray, colors.black, nil, FN.tr("Item Action", "物品调度"), colors.cyan)
        if selItem then
            local isPin = fac.vaultFavs and fac.vaultFavs[selItem.id] == true
            GFX.drawText(win, rx + 2, topY + 2, selItem.name, colors.white, colors.gray, rw - 7)
            GFX.pill(win, "v_toggle_vfav", rx + rw - 5, topY + 2, 4, isPin and "★" or "☆", isPin and colors.yellow or colors.lightGray, isPin and colors.black or colors.white, colors.gray)
            GFX.drawText(win, rx + 2, topY + 3, string.format("库存: %s  (%d格)", FN.formatCountShort(selItem.count), selItem.slots or 1), colors.cyan, colors.gray, rw - 4)

            local qY = topY + 5
            GFX.drawText(win, rx + 2, qY, "取货数量: x" .. tostring(fac.vaultQty), colors.yellow, colors.gray, rw - 4)
            local steps = CTX.VSLIDER_STEPS
            local sIdx = 5
            for i, v in ipairs(steps) do if v == fac.vaultQty then sIdx = i; break end end
            GFX.subBar(win, rx + 2, qY + 1, rw - 4, (sIdx - 1) / (#steps - 1), colors.yellow, colors.black, colors.gray, true)
            table.insert(osState.buttons, { id = "v_qty_slider", x1 = rx + 2, y1 = qY + 1, x2 = rx + rw - 3, y2 = qY + 1 })

            local qw = math.floor((rw - 5) / 4)
            GFX.pill(win, "vq_m16", rx + 2,          qY + 3, qw, "-16", colors.lightGray, colors.pink,   colors.gray)
            GFX.pill(win, "vq_m1",  rx + 2 + qw + 1, qY + 3, qw, "-1",  colors.lightGray, colors.orange, colors.gray)
            GFX.pill(win, "vq_p1",  rx + 2 + (qw+1)*2, qY + 3, qw, "+1", colors.lightGray, colors.lime,  colors.gray)
            GFX.pill(win, "vq_p16", rx + 2 + (qw+1)*3, qY + 3, rw - 4 - (qw+1)*3, "+16", colors.lightGray, colors.yellow, colors.gray)

            -- 蛙港远程速递区
            local eY = qY + 5
            if fac.expressReady then
                local addrs = (type(fac.expressAddrs) == "table" and #fac.expressAddrs > 0) and fac.expressAddrs or { "工地" }
                fac.expressAddrIdx = math.max(1, math.min(#addrs, fac.expressAddrIdx))
                GFX.pill(win, "v_exp_prev", rx + 2, eY, 3, "\17", colors.lightGray, colors.yellow, colors.gray)
                GFX.drawText(win, rx + 6, eY, "发:" .. addrs[fac.expressAddrIdx], colors.yellow, colors.gray, rw - 12)
                GFX.pill(win, "v_exp_next", rx + rw - 5, eY, 3, "\16", colors.lightGray, colors.yellow, colors.gray)
                GFX.pill(win, "v_exp_send", rx + 2, eY + 1, rw - 4, "▶ 蛙港远程速递", colors.cyan, colors.black, colors.gray)
            end

            -- 补产联动（若物品有对应配方）
            local _, selRec = FN.findPadRecipeForItem(selItem.id)
            if selRec then
                local cY = topY + bodyH - 6
                local hw = math.floor((rw - 5) / 2)
                GFX.pill(win, "v_craft_now",  rx + 2,      cY, hw, selRec.missing and "缺工位" or "◆补产", selRec.missing and colors.red or colors.orange, colors.black, colors.gray)
                GFX.pill(win, "v_craft_cart", rx + 3 + hw, cY, rw - 5 - hw, "+加购", colors.purple, colors.white, colors.gray)
            end

            -- 底部直取 / 存回大按钮
            local actY = topY + bodyH - 4
            local canTake = fac.synced and fac.hasChest
            local hw = math.floor((rw - 5) / 2)
            GFX.squircleBtn(win, "v_pickup",  rx + 2,      actY, hw, 3, canTake and "▶取货" or "无箱", nil, canTake and colors.lime or colors.red, canTake and colors.black or colors.white, nil, colors.gray)
            GFX.squircleBtn(win, "v_deposit", rx + 3 + hw, actY, rw - 5 - hw, 3, "◀存回", nil, colors.blue, colors.cyan, nil, colors.gray)
        else
            GFX.drawText(win, rx + 2, topY + 3, "请选择物品", colors.brown, colors.gray)
        end
    else
        local actY = h - 2
        local canTake = fac.synced and (selItem ~= nil) and fac.hasChest
        local hw = math.floor((w - 3) / 2)
        GFX.pill(win, "v_pickup",  2,      actY, hw, canTake and "▶取货" or "无箱", canTake and colors.lime or colors.red, colors.black, colors.gray)
        GFX.pill(win, "v_deposit", 3 + hw, actY, w - 3 - hw, "◀存回", colors.lightGray, colors.cyan, colors.gray)
    end
end

-- ============================================================
-- [APP 4: Pixel Hi-Fi 音乐工作站 (黑胶 + 16段实时频谱 + 歌单同屏)]
-- ============================================================
function FN.renderMusicApp(win, w, h)
    local mus = osState.mus
    local isWide = (w >= 44 and h >= 24)
    local isPlay = (mus.playing and not mus.paused)
    local modeLbl = CONFIG.ENABLE_CN_UI and (CTX.PLAY_MODES_CN[mus.modeIdx] or "列表") or (CTX.PLAY_MODES[mus.modeIdx] or "ALL")

    local topY, bodyH = 3, h - 4
    if not isWide then
        -- 26x20 窄屏保留双子页切换
        GFX.pill(win, "m_sub_player", 2,  2, 10, "\14 播放", mus.subTab == "player" and colors.lime or colors.gray, mus.subTab == "player" and colors.black or colors.white, colors.black)
        GFX.pill(win, "m_sub_queue",  13, 2, 9,  "歌单(" .. #mus.songs .. ")", mus.subTab ~= "player" and colors.lime or colors.gray, mus.subTab ~= "player" and colors.black or colors.white, colors.black)
        GFX.pill(win, "m_sync",       w - 3, 2, 3, "↻", colors.lightGray, colors.white, colors.black)
        topY, bodyH = 4, h - 5
    end

    local showPlayer = isWide or (mus.subTab == "player")
    local showQueue  = isWide or (mus.subTab ~= "player")
    local lw = isWide and math.floor((w - 3) * 0.52) or (w - 2)
    local rx = isWide and (2 + lw + 1) or 2
    local rw = isWide and (w - rx) or (w - 2)

    -- ===== 左卡：Hi-Fi 黑胶唱机 & 16 频段实时频谱 =====
    if showPlayer then
        GFX.drawCard(win, 2, topY, lw, bodyH, colors.gray, colors.black, nil, "\14 PIXEL HI-FI", colors.lime,
            string.format("%d/%d", mus.playingIdx or 1, #mus.songs), colors.brown)

        -- 黑胶唱片 + 曲目信息区
        GFX.vinylDisc(win, 4, topY + 2, mus.vinylAngle or 0, isPlay, isPlay and colors.lime or colors.purple, colors.gray)
        local ix = 12
        local iw = lw - 11
        local curTitle = mus.playing and (mus.nowTitle or "Playing") or (mus.synced and FN.tr("Ready to play", "待机中 · 右侧点歌") or FN.tr("Linking 6688...", "连接点唱机 6688..."))
        GFX.drawText(win, ix, topY + 2, curTitle, colors.yellow, colors.gray, iw)
        GFX.drawText(win, ix, topY + 3, isPlay and "● 正在播放" or (mus.paused and "● 已暂停" or "○ 待机"), isPlay and colors.lime or colors.brown, colors.gray, iw)
        local curSpd = mus.speed or CTX.SPEED_PRESETS[mus.speedIdx] or 1.0
        GFX.pill(win, "m_mode",  ix, topY + 5, 6, modeLbl, colors.lightGray, colors.yellow, colors.gray)
        GFX.pill(win, "m_speed", ix + 7, topY + 5, 6, string.format("%.2gx", curSpd), curSpd ~= 1.0 and colors.cyan or colors.lightGray, curSpd ~= 1.0 and colors.black or colors.white, colors.gray)
        if CTX.localSpeaker then
            GFX.pill(win, "toggle_local_audio", ix, topY + 6, math.min(iw, 13), mus.localAudio and "🔈随身听:开" or "🔇随身听:关",
                mus.localAudio and colors.blue or colors.lightGray, mus.localAudio and colors.lime or colors.brown, colors.gray)
        end

        -- 16 频段亚像素频谱大屏（4 行 = 12 阶垂直亚像素！）
        local specY = topY + 8
        local specH = math.max(2, bodyH - 16)
        local numB = math.min(16, math.max(8, math.floor((lw - 4) / 1)))
        local barGap = (lw - 4 >= numB * 2 - 1) and 1 or 0
        if barGap == 1 then numB = math.min(16, math.floor((lw - 3) / 2)) end
        local specW = numB * (1 + barGap) - barGap
        local sx = 2 + math.floor((lw - specW) / 2)
        GFX.spectrum(win, sx, specY, numB, 1, barGap, specH, mus.spec, mus.peaks, colors.cyan, colors.lime, colors.pink, colors.gray)

        -- 可拖动进度条
        local progY = topY + bodyH - 7
        local total = mus.totalBytes or 0
        local ratio = mus.draggingSeek and math.max(0, math.min(1, mus.dragRatio or 0))
            or ((total > 0) and math.max(0, math.min(1, (mus.posBytes or 0) / total)) or 0)
        local curSec = mus.draggingSeek and (total > 0 and (ratio * total / 6000) or 0) or ((mus.posBytes or 0) / 6000)
        local lTxt = FN.formatMusTime(curSec)
        local rTxt = (total > 0) and FN.formatMusTime(total / 6000) or "--:--"
        GFX.drawText(win, 3, progY, lTxt, mus.draggingSeek and colors.yellow or colors.cyan, colors.gray)
        local pTrkX = 3 + #lTxt + 1
        local pTrkW = lw - #lTxt - #rTxt - 4
        if pTrkW >= 4 then
            GFX.subBar(win, pTrkX, progY, pTrkW, ratio, mus.draggingSeek and colors.yellow or colors.lime, colors.black, colors.gray, mus.playing and total > 0)
            table.insert(osState.buttons, { id = "m_seek_bar", x1 = pTrkX, y1 = progY, x2 = pTrkX + pTrkW - 1, y2 = progY })
        end
        GFX.drawText(win, 2 + lw - #rTxt - 1, progY, rTxt, colors.brown, colors.gray)

        -- 监听级音量滑轨 (0..200%)
        local volY = topY + bodyH - 5
        local pct = math.floor(((mus.volume or 1.5) / 3.0) * 100 + 0.5)
        local isBoost = (pct > 100)
        GFX.pill(win, "m_vdn", 3, volY, 3, "-", colors.lightGray, colors.white, colors.gray)
        local volTxt = string.format("%3d%%", pct)
        local vSegX = 7
        local vSegW = lw - 11 - #volTxt
        local winMax = math.max(100, pct)
        local winMin = winMax - 100
        if vSegW >= 4 then
            GFX.subBar(win, vSegX, volY, vSegW, (pct - winMin) / 100, isBoost and colors.red or colors.cyan, colors.black, colors.gray, true)
            table.insert(osState.buttons, { id = "m_vol_bar", x1 = vSegX, y1 = volY, x2 = vSegX + vSegW - 1, y2 = volY, winMin = winMin })
        end
        GFX.drawText(win, 2 + lw - #volTxt - 4, volY, volTxt, isBoost and colors.red or colors.brown, colors.gray)
        GFX.pill(win, "m_vup", 2 + lw - 4, volY, 3, "+", isBoost and colors.red or colors.lightGray, isBoost and colors.black or colors.white, colors.gray)

        -- 底部 3 行高播放控制甲板
        local fabY = topY + bodyH - 3
        local fabW = 8
        local cx = 2 + math.floor((lw - (4 + 1 + fabW + 1 + 4)) / 2)
        GFX.pill(win, "m_prev",   cx,      fabY + 1, 4, "|<", colors.lightGray, colors.white, colors.gray)
        GFX.squircleBtn(win, "m_toggle", cx + 5, fabY, fabW, 2, isPlay and "||" or "▶", nil,
            isPlay and colors.orange or colors.lime, colors.black, nil, colors.gray)
        GFX.pill(win, "m_next",   cx + 14, fabY + 1, 4, ">|", colors.lightGray, colors.white, colors.gray)
        GFX.pill(win, "m_stop",   2 + lw - 4, fabY + 1, 3, "■", colors.lightGray, colors.pink, colors.gray)
    end

    -- ===== 右卡：多级歌单与专辑目录同屏浏览 =====
    if showQueue then
        GFX.drawCard(win, rx, topY, rw, bodyH, colors.gray, colors.black, nil, FN.tr("Library", "曲库歌单"), colors.cyan)
        GFX.pill(win, "m_sync", rx + rw - 5, topY, 4, "↻", colors.lightGray, colors.white, colors.gray)

        local hasFolders = (#(mus.folders or {}) > 1)
        local isFolderMode = hasFolders and (mus.listView ~= "songs")
        local listTop = topY + 2
        local navY = topY + bodyH - 2

        if isFolderMode then
            local bp = mus.browsePath or ""
            if bp ~= "" then
                GFX.pill(win, "m_fld_up", rx + 1, listTop, 6, "<上级", colors.blue, colors.white, colors.gray)
                GFX.drawText(win, rx + 8, listTop, FN.padFolderLastSeg(bp), colors.yellow, colors.gray, rw - 9)
                listTop = listTop + 1
            end
            local entries = FN.getPadMusBrowseEntries(bp)
            local listRows = math.max(2, navY - listTop)
            local totalPages = math.max(1, math.ceil(math.max(1, #entries) / listRows))
            mus.folderPage = math.max(1, math.min(totalPages, mus.folderPage or 1))
            local sI = (mus.folderPage - 1) * listRows + 1
            for ei = sI, math.min(#entries, sI + listRows - 1) do
                local ent = entries[ei]
                local ry = listTop + (ei - sI)
                local isAll = (ent.kind == "all" or ent.kind == "all_here")
                local lead = isAll and "◆ " or ((ent.kind == "dir") and "▸ " or "\14 ")
                local cStr = string.format("(%d)", ent.count or 0)
                GFX.drawText(win, rx + 2, ry, lead .. ent.label, isAll and colors.lime or colors.white, colors.gray, rw - #cStr - 5)
                GFX.drawText(win, rx + rw - #cStr - 2, ry, cStr, colors.cyan, colors.gray)
                table.insert(osState.buttons, { id = "m_bdir", x1 = rx + 1, y1 = ry, x2 = rx + rw - 2, y2 = ry, arg = ent })
            end
            GFX.pill(win, "m_fprev_p", rx + 1, navY, 4, "\17", mus.folderPage > 1 and colors.blue or colors.lightGray, colors.white, colors.gray)
            local pS = string.format("%d/%d", mus.folderPage, totalPages)
            GFX.drawText(win, rx + math.floor((rw - #pS) / 2), navY, pS, colors.brown, colors.gray)
            GFX.pill(win, "m_fnext_p", rx + rw - 5, navY, 4, "\16", mus.folderPage < totalPages and colors.blue or colors.lightGray, colors.white, colors.gray)
        else
            local vis = FN.getPadVisibleSongs()
            if hasFolders then
                GFX.pill(win, "m_fld_back", rx + 1, listTop, 6, "<目录", colors.blue, colors.white, colors.gray)
                local curLbl = (mus.folderFilter == "ALL") and "全部歌曲" or FN.padFolderLastSeg(mus.folderFilter)
                GFX.drawText(win, rx + 8, listTop, curLbl, colors.cyan, colors.gray, rw - 9)
                listTop = listTop + 1
            end
            local listRows = math.max(2, navY - listTop)
            local totalPages = math.max(1, math.ceil(math.max(1, #vis) / listRows))
            mus.page = math.max(1, math.min(totalPages, mus.page or 1))
            local sI = (mus.page - 1) * listRows + 1
            for vi = sI, math.min(#vis, sI + listRows - 1) do
                local sIdx = vis[vi]
                local song = mus.songs[sIdx]
                local ry = listTop + (vi - sI)
                local isCur = (mus.playing and mus.playingIdx == sIdx)
                local isSel = (mus.selectedIdx == sIdx)
                local rBg = isCur and colors.blue or (isSel and colors.lightGray or colors.gray)
                GFX.fillRect(win, rx + 1, ry, rw - 2, 1, rBg)
                local lead = isCur and "\14 " or (string.format("%2d ", sIdx))
                GFX.drawText(win, rx + 2, ry, lead, isCur and colors.lime or colors.brown, rBg)
                GFX.drawText(win, rx + 5, ry, song and song.name or "-", isCur and colors.yellow or colors.white, rBg, rw - 7)
                table.insert(osState.buttons, { id = "m_song_" .. sIdx, x1 = rx + 1, y1 = ry, x2 = rx + rw - 2, y2 = ry })
            end
            GFX.pill(win, "m_prev_p", rx + 1, navY, 4, "\17", mus.page > 1 and colors.blue or colors.lightGray, colors.white, colors.gray)
            local pS = string.format("%d/%d", mus.page, totalPages)
            GFX.drawText(win, rx + math.floor((rw - #pS) / 2), navY, pS, colors.brown, colors.gray)
            GFX.pill(win, "m_next_p", rx + rw - 5, navY, 4, "\16", mus.page < totalPages and colors.blue or colors.lightGray, colors.white, colors.gray)
        end
    end
end
