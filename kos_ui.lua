-- ============================================================
-- kos_ui.lua · 莫奈智能厨房 工厂同款 Pixel 渲染引擎 (8大视图 + 后台停靠栏)
-- ============================================================

local buffers = {}
local SPINNERS = { "|", "/", "-", "\\" }

local PX_BLIT = {
    [colors.white] = "0", [colors.orange] = "1", [colors.magenta] = "2", [colors.lightBlue] = "3",
    [colors.yellow] = "4", [colors.lime] = "5", [colors.pink] = "6", [colors.gray] = "7",
    [colors.lightGray] = "8", [colors.cyan] = "9", [colors.purple] = "a", [colors.blue] = "b",
    [colors.brown] = "c", [colors.green] = "d", [colors.red] = "e", [colors.black] = "f",
}

local PX_BIG_DIGITS = {
    ["0"] = { "111", "101", "101", "101", "101", "101", "111" },
    ["1"] = { "001", "001", "001", "001", "001", "001", "001" },
    ["2"] = { "111", "001", "001", "111", "100", "100", "111" },
    ["3"] = { "111", "001", "001", "111", "001", "001", "111" },
    ["4"] = { "101", "101", "101", "111", "001", "001", "001" },
    ["5"] = { "111", "100", "100", "111", "001", "001", "111" },
    ["6"] = { "111", "100", "100", "111", "101", "101", "111" },
    ["7"] = { "111", "001", "001", "001", "001", "001", "001" },
    ["8"] = { "111", "101", "101", "111", "101", "101", "111" },
    ["9"] = { "111", "101", "101", "111", "001", "001", "111" },
    ["%"] = { "101", "001", "001", "010", "100", "100", "101" },
}

-- ============================================================
-- 1. 调色板与基础像素原语（与 5 号工厂 OS 1:1 一致）
-- ============================================================
function FN.applyPaletteTo(tgt)
    if not tgt or not tgt.setPaletteColor then return end
    local pal = (THEMES[state.themeIdx] or THEMES[1]).pal
    for col, hex in pairs(pal) do pcall(tgt.setPaletteColor, col, hex) end
end

function FN.applyPalettes()
    FN.applyPaletteTo(term)
    if term.native then FN.applyPaletteTo(term.native()) end
    if monitor then FN.applyPaletteTo(monitor) end
    for _, b in pairs(buffers) do
        if b and b.win then FN.applyPaletteTo(b.win) end
    end
end

function FN.resetBuffers() buffers = {} end

function FN.fillRect(win, x, y, w, h, bg)
    if w <= 0 or h <= 0 then return end
    win.setBackgroundColor(bg)
    local blank = string.rep(" ", w)
    for row = y, y + h - 1 do
        win.setCursorPos(x, row)
        win.write(blank)
    end
end

function FN.drawText(win, x, y, txt, fg, bg, maxW)
    if maxW and maxW <= 0 then return end
    win.setCursorPos(x, y)
    if fg then win.setTextColor(fg) end
    if bg then win.setBackgroundColor(bg) end
    win.write(maxW and FN.utf8Trunc(txt, maxW) or tostring(txt or ""))
end

function FN.drawBtn(win, btns, id, x, y, w, lbl, bg, fg, extra)
    if w <= 0 then return end
    FN.fillRect(win, x, y, w, 1, bg)
    local s = FN.utf8Trunc(lbl, w)
    local ox = x + math.floor(math.max(0, w - FN.utf8Width(s)) / 2)
    FN.drawText(win, ox, y, s, fg or colors.white, bg)
    if btns and id then
        local rec = { id = id, x1 = x, y1 = y, x2 = x + w - 1, y2 = y }
        if extra then for k, v in pairs(extra) do rec[k] = v end end
        table.insert(btns, rec)
    end
end

function FN.pxDrawPill(win, btns, id, x, y, w, lbl, bg, fg, outerBg, extra)
    if w <= 0 then return end
    local obg = outerBg or colors.black
    local bBg = PX_BLIT[bg or colors.lightGray] or "8"
    local bOut = PX_BLIT[obg] or "f"
    if w >= 3 then
        if w > 2 then FN.fillRect(win, x + 1, y, w - 2, 1, bg) end
        win.setCursorPos(x, y); win.blit("\149", bOut, bBg)
        win.setCursorPos(x + w - 1, y); win.blit("\149", bBg, bOut)
    else
        FN.fillRect(win, x, y, w, 1, bg)
    end
    local clean = tostring(lbl or ""):match("^%s*(.-)%s*$")
    local clipped = FN.utf8Trunc(clean, (w >= 4) and (w - 2) or w)
    local ox = x + math.floor(math.max(0, w - FN.utf8Width(clipped)) / 2)
    FN.drawText(win, ox, y, clipped, fg or colors.white, bg)
    if btns and id then
        local rec = { id = id, x1 = x, y1 = y, x2 = x + w - 1, y2 = y }
        if extra then for k, v in pairs(extra) do rec[k] = v end end
        table.insert(btns, rec)
    end
end

function FN.pxDrawCardRails(win, x, yStart, w, yEnd, bdrCol, fillCol, outerCol)
    if w < 3 or yEnd < yStart then return end
    local bBdr = PX_BLIT[bdrCol or colors.lightGray] or "8"
    local bFill = PX_BLIT[fillCol or colors.gray] or "7"
    local bOut = PX_BLIT[outerCol or colors.black] or "f"
    for r = yStart, yEnd do
        win.setCursorPos(x, r); win.blit("\149", bBdr, bFill)
        win.setCursorPos(x + w - 1, r); win.blit("\149", bBdr, bOut)
    end
end

function FN.drawCardHeader(win, x, y, w, title, rightTxt, rightFg, accentCol)
    FN.fillRect(win, x, y, w, 1, colors.gray)
    local bAcc = PX_BLIT[accentCol or colors.lime] or "5"
    local bBdr = PX_BLIT[colors.lightGray] or "8"
    local bGry = PX_BLIT[colors.gray] or "7"
    local bBlk = PX_BLIT[colors.black] or "f"
    win.setCursorPos(x, y); win.blit("\149", bAcc, bGry)
    win.setCursorPos(x + w - 1, y); win.blit("\149", bBdr, bBlk)
    FN.drawText(win, x + 1, y, title, colors.white, colors.gray, w - 2)
    if rightTxt and #rightTxt > 0 then
        local rw = FN.utf8Width(rightTxt)
        if rw < w - FN.utf8Width(title) - 2 then
            FN.drawText(win, x + w - rw - 1, y, rightTxt, rightFg or colors.brown, colors.gray)
        end
    end
end

function FN.pxDrawSubBar(win, x, y, w, ratio, fillCol, trackCol, bgCol, showThumb)
    if w <= 0 then return end
    ratio = math.max(0, math.min(1, ratio or 0))
    local pw = w * 2
    local fillPx = math.floor(ratio * pw + 0.5)
    local bFill = PX_BLIT[fillCol or colors.lime] or "5"
    local bTrk = PX_BLIT[trackCol or colors.lightGray] or "8"
    local bBg = PX_BLIT[bgCol or colors.gray] or "7"
    local bWht = PX_BLIT[colors.white] or "0"
    local thumbPx = showThumb and math.max(1, math.min(pw - 1, math.floor(ratio * math.max(0, pw - 2) + 0.5) + 1)) or -10
    local chArr, fgArr, bgArr = {}, {}, {}
    for c = 1, w do
        local pxL = (c - 1) * 2 + 1
        local pxR = pxL + 1
        local tL = (showThumb and (pxL == thumbPx or pxL == thumbPx + 1))
        local tR = (showThumb and (pxR == thumbPx or pxR == thumbPx + 1))
        if tL or tR then
            local mask = (tL and 5 or 0) + (tR and 10 or 0)
            chArr[c] = string.char(128 + mask); fgArr[c] = bWht; bgArr[c] = bBg
        else
            local fL, fR = (pxL <= fillPx), (pxR <= fillPx)
            if fL and fR then chArr[c] = "\140"; fgArr[c] = bFill
            elseif (not fL) and (not fR) then chArr[c] = "\140"; fgArr[c] = bTrk
            else chArr[c] = "\132"; fgArr[c] = bFill end
            bgArr[c] = bBg
        end
    end
    win.setCursorPos(x, y)
    win.blit(table.concat(chArr), table.concat(fgArr), table.concat(bgArr))
end

function FN.pxDrawBigDigits(win, xCol, yRow, str, fgCol, bgCol)
    str = tostring(str or "")
    local bFg = PX_BLIT[fgCol or colors.yellow] or "4"
    local bBg = PX_BLIT[bgCol or colors.black] or "f"
    local curCol = xCol
    for i = 1, #str do
        local ch = str:sub(i, i)
        local g = PX_BIG_DIGITS[ch]
        if not g then
            curCol = curCol + 1
        else
            local gw = #g[1]
            local cellW = (gw == 1) and 1 or 2
            for cr = 0, 2 do
                local cStr, fStr, gStr = {}, {}, {}
                for cc = 0, cellW - 1 do
                    local mask = 0
                    for dy = 0, 2 do
                        local rowStr = g[cr * 3 + dy + 1]
                        if rowStr then
                            for dx = 0, 1 do
                                local gc = cc * 2 + dx + 1
                                if gc <= gw and rowStr:sub(gc, gc) == "1" then
                                    mask = mask + ((dy == 0 and (dx == 0 and 1 or 2)) or (dy == 1 and (dx == 0 and 4 or 8)) or (dx == 0 and 16 or 0))
                                end
                            end
                        end
                    end
                    cStr[cc + 1] = (mask == 0) and " " or string.char(128 + mask)
                    fStr[cc + 1] = bFg; gStr[cc + 1] = bBg
                end
                win.setCursorPos(curCol, yRow + cr)
                win.blit(table.concat(cStr), table.concat(fStr), table.concat(gStr))
            end
            curCol = curCol + cellW
        end
    end
end

function FN.drawTouchKb(win, btns, x, y, w, prefix, bsId, clrId, closeId)
    local kbRows = {
        { "a","b","c","d","e","f","g","h","i","j","k","l","m" },
        { "n","o","p","q","r","s","t","u","v","w","x","y","z" },
    }
    local kw, stride = 1, 1
    if w >= 43 then kw, stride = 2, 3
    elseif w >= 29 then kw, stride = 2, 2 end
    local span = 12 * stride + kw
    local actX = x + span + ((w > span + 2) and 1 or 0)
    local actW = math.max(2, (x + w) - actX)
    for rIdx = 1, 2 do
        local ky = y + rIdx - 1
        FN.fillRect(win, x, ky, w, 1, colors.gray)
        for kIdx, ch in ipairs(kbRows[rIdx]) do
            local kx = x + (kIdx - 1) * stride
            local kBg = (stride > kw) and colors.black or (((kIdx % 2) == 1) and colors.black or colors.lightGray)
            local kFg = (stride > kw) and colors.yellow or (((kIdx % 2) == 1) and colors.yellow or colors.white)
            FN.drawBtn(win, btns, prefix .. ch, kx, ky, kw, ch:upper(), kBg, kFg)
        end
        if actW >= 2 and actX + actW - 1 <= x + w - 1 then
            if rIdx == 1 then
                if actW >= 7 then
                    local bsW = math.floor((actW - 1) / 2)
                    FN.drawBtn(win, btns, bsId, actX, ky, bsW, "←退", colors.orange, colors.black)
                    FN.drawBtn(win, btns, clrId, actX + bsW + 1, ky, actW - bsW - 1, "清空", colors.red, colors.white)
                else
                    FN.drawBtn(win, btns, bsId, actX, ky, actW, "<-", colors.orange, colors.black)
                end
            else
                FN.drawBtn(win, btns, closeId, actX, ky, actW, (actW >= 6) and "▲收起" or "^", colors.blue, colors.yellow)
            end
        end
    end
end

-- ============================================================
-- 2. 菜谱筛选、同成品折叠、模组统计与智能排序（工厂同款）
-- ============================================================
function FN.countHidden()
    local n = 0
    for _ in pairs(state.hiddenRecs or {}) do n = n + 1 end
    for _ in pairs(state.hiddenMods or {}) do n = n + 1 end
    return n
end

function FN.isRecipeVisible(r, ignoreCookable)
    if not r then return false end
    if state.hiddenRecs and state.hiddenRecs[r.name] then return false end
    local m = FN.getRecipeMod(r)
    if state.hiddenMods and state.hiddenMods[m] then return false end
    if (not ignoreCookable) and state.onlyCookable then
        local maxC = select(1, FN.calcMaxCookable(r))
        if maxC <= 0 then return false end
    end
    return true
end

function FN.recipeUsesItem(r, targetId)
    if not targetId or targetId == "" then return true end
    if r.container == targetId then return true end
    if r.kind == "stockpot" then
        local br = (r.broth and r.broth ~= "") and r.broth or STOCKPOT_DEFAULT_BROTH
        if br == targetId then return true end
    elseif r.kind == "skillet" and not r.noOil and targetId == WOK_OIL_ID then
        return true
    end
    for idx, inp in ipairs(r.inputs or {}) do
        local curId, cands = FN.resolveIngredient(r, idx, inp)
        if curId == targetId or inp[1] == targetId then return true end
        for _, cid in ipairs(cands or {}) do if cid == targetId then return true end end
    end
    return false
end

function FN.recipeMatchesQuery(r, q)
    if q == "" then return true end
    local nm = tostring(r.name or "")
    if nm:lower():find(q, 1, true) or FN.toPinyinInitials(nm):find(q, 1, true) then return true end
    if tostring(r.output or ""):lower():find(q, 1, true) then return true end
    for idx, inp in ipairs(r.inputs or {}) do
        local id = FN.resolveIngredient(r, idx, inp)
        local lbl = FN.itemLabel(id)
        if tostring(id):lower():find(q, 1, true) or lbl:lower():find(q, 1, true) or FN.toPinyinInitials(lbl):find(q, 1, true) then
            return true
        end
    end
    return false
end

function FN.getAltRecipeInfo(rec)
    if not rec or not rec.output or rec.output == "" then return { rec }, 1, 1 end
    local list = state.outIndex[rec.output] or { rec }
    local idx = 1
    for i, r in ipairs(list) do if r == rec then idx = i; break end end
    return list, idx, #list
end

function FN.getRecipeMods()
    local counts = {}
    for _, r in ipairs(state.recipes) do
        if FN.isRecipeVisible(r, false) then
            local m = FN.getRecipeMod(r)
            counts[m] = (counts[m] or 0) + 1
        end
    end
    local realMods = {}
    for m, cnt in pairs(counts) do if cnt > 0 then table.insert(realMods, m) end end
    table.sort(realMods, function(a, b)
        if counts[a] ~= counts[b] then return counts[a] > counts[b] end
        return a < b
    end)
    local out = { "fav", "recent", "all" }
    for _, m in ipairs(realMods) do table.insert(out, m) end
    return out, counts
end

function FN.getFilteredRecipes()
    local q = (state.search or ""):lower()
    local uId = state.usesItem
    local modF = state.modFilter or "all"
    local recentRank = {}
    for i, nm in ipairs(state.recent or {}) do recentRank[nm] = i end
    local hideBoard = (uId == nil and q == "" and state.category == "all" and modF == "all" and state.hidePrepInAll == true)

    local rawOut = {}
    for i, r in ipairs(state.recipes) do
        if FN.isRecipeVisible(r, false) then
            local isFav = (state.favs[r.name] == true)
            local modOk = (uId ~= nil)
                or (modF == "all")
                or (modF == "fav" and isFav)
                or (modF == "recent" and recentRank[r.name] ~= nil)
                or (FN.getRecipeMod(r) == modF)
            local catOk = (uId ~= nil) or (modF == "fav") or (modF == "recent")
                or (state.category == "all" and ((not hideBoard) or r.kind ~= "board" or isFav))
                or FN.recipeMatchesCat(r, state.category)
            local useOk = (uId == nil) or FN.recipeUsesItem(r, uId)
            local qOk = FN.recipeMatchesQuery(r, q)
            if modOk and catOk and useOk and qOk then
                local maxC, miss, directC = FN.calcMaxCookable(r)
                table.insert(rawOut, {
                    idx = i, rec = r, maxC = maxC, directC = directC or 0,
                    miss = miss, fav = isFav, freq = state.cookFreq[r.name] or 0,
                    recRank = recentRank[r.name] or 9999,
                })
            end
        end
    end

    -- 同成品菜谱折叠（如 乡村糖浆/甜菜糖浆、米饭/森罗米饭），保留首选路线并标注 x2
    local out, byOut = {}, {}
    for _, e in ipairs(rawOut) do
        local outKey = (e.rec.output and e.rec.output ~= "") and e.rec.output or ("__u_" .. e.idx)
        local prev = byOut[outKey]
        if not prev then
            e.altCount = 1
            byOut[outKey] = e
            table.insert(out, e)
        else
            prev.altCount = (prev.altCount or 1) + 1
            local prefName = state.prefByOut[outKey]
            local curIsPref = (prefName and e.rec.name == prefName) or (e.idx == state.selIdx)
            local prevIsPref = (prefName and prev.rec.name == prefName) or (prev.idx == state.selIdx)
            if (curIsPref and not prevIsPref) or (not prevIsPref and e.maxC > prev.maxC) then
                e.altCount = prev.altCount
                for k, v in ipairs(out) do if v == prev then out[k] = e; break end end
                byOut[outKey] = e
            end
        end
    end

    table.sort(out, function(a, b)
        if modF == "recent" and a.recRank ~= b.recRank then return a.recRank < b.recRank end
        if a.fav ~= b.fav then return a.fav end
        local ac, bc = (a.maxC > 0), (b.maxC > 0)
        if ac ~= bc then return ac end
        if a.freq ~= b.freq then return a.freq > b.freq end
        return a.idx < b.idx
    end)
    return out
end

function FN.getFilteredPantry()
    local q = (state.vaultSearch or ""):lower()
    local cat = state.vaultCat or "all"
    local recRank = {}
    for i, id in ipairs(state.vaultRecent or {}) do recRank[id] = i end
    local out = {}
    for _, it in ipairs(state.pantryList or {}) do
        local isTool = (PANTRY_TOOL_SET[it.id] == true)
        local isDish = (not isTool) and (state.outIndex[it.id] ~= nil)
        local isFav  = (state.vaultFavs[it.id] == true)
        local catOk = (cat == "all")
            or (cat == "fav" and isFav)
            or (cat == "recent" and recRank[it.id] ~= nil)
            or (cat == "tool" and isTool)
            or (cat == "dish" and isDish)
            or (cat == "ing" and (not isTool) and (not isDish))
        local qOk = (q == "") or it.name:lower():find(q, 1, true)
            or it.id:lower():find(q, 1, true) or FN.toPinyinInitials(it.name):find(q, 1, true)
        if catOk and qOk then table.insert(out, it) end
    end
    if cat == "recent" then
        table.sort(out, function(a, b) return (recRank[a.id] or 999) < (recRank[b.id] or 999) end)
    end
    return out
end

function FN.getEditorPickerList()
    local q = (state.ed.pickSearch or ""):lower()
    local out, seen = {}, {}
    local function addIt(id, cnt)
        if not id or id == "" or seen[id] then return end
        seen[id] = true
        local nm = FN.itemLabel(id)
        if q == "" or nm:lower():find(q, 1, true) or id:lower():find(q, 1, true) or FN.toPinyinInitials(nm):find(q, 1, true) then
            table.insert(out, { id = id, name = nm, count = cnt or 0 })
        end
    end
    if state.ed.pickMode == "container" then
        for _, cid in ipairs({ "minecraft:bowl", "minecraft:glass_bottle", "minecraft:flower_pot", "minecraft:bucket" }) do
            addIt(cid, state.stock[cid] or 0)
        end
    end
    for _, it in ipairs(state.pantryList or {}) do addIt(it.id, it.count) end
    for id, _ in pairs(CN_ITEMS) do addIt(id, state.stock[id] or 0) end
    table.sort(out, function(a, b)
        if (a.count > 0) ~= (b.count > 0) then return a.count > 0 end
        if a.count ~= b.count then return a.count > b.count end
        return a.name < b.name
    end)
    return out
end

-- ============================================================
-- 3. 工厂同款主菜单视图 (FN.renderMenu)
-- ============================================================
function FN.renderMenu(win, w, h, btns)
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    -- 第 1 行：工厂同款顶栏（左标题 + 右侧胶囊功能组）
    local themeObj = THEMES[state.themeIdx] or THEMES[1]
    FN.fillRect(win, 1, 1, w, 1, colors.black)
    FN.drawText(win, 2, 1, FN.ico("*", "✦"), colors.yellow, colors.black)
    FN.drawText(win, 4, 1, (w >= 48) and "莫奈智能厨房" or "莫奈厨房", colors.white, colors.black)

    local scanW = 6
    FN.pxDrawPill(win, btns, "rescan", w - scanW, 1, scanW, "刷新", colors.lightGray, colors.white, colors.black)
    local curR = w - scanW - 1

    if w >= 52 then
        local thLbl = CONFIG.ENABLE_CN_UI and themeObj.cn or themeObj.name
        local thW = math.max(6, FN.utf8Width(thLbl) + 2)
        FN.pxDrawPill(win, btns, "theme", curR - thW, 1, thW, thLbl, colors.blue, colors.yellow, colors.black)
        curR = curR - thW - 1
    end

    local cartCnt = #(state.cart or {})
    local cartLbl = "车:" .. tostring(cartCnt)
    local cartW = math.max(6, FN.utf8Width(cartLbl) + 2)
    FN.pxDrawPill(win, btns, "open_cart", curR - cartW, 1, cartW, cartLbl,
        cartCnt > 0 and colors.orange or colors.lightGray, cartCnt > 0 and colors.black or colors.white, colors.black)
    curR = curR - cartW - 1

    local autoLbl = state.autoEnabled and "◆被动" or "被动"
    local autoW = math.max(6, FN.utf8Width(autoLbl) + 2)
    FN.pxDrawPill(win, btns, "open_auto", curR - autoW, 1, autoW, autoLbl,
        state.autoEnabled and colors.lime or colors.lightGray, state.autoEnabled and colors.black or colors.brown, colors.black)
    curR = curR - autoW - 1

    local vltW = 6
    if curR - vltW > 14 then
        FN.pxDrawPill(win, btns, "open_vault", curR - vltW, 1, vltW, "冰箱", colors.cyan, colors.black, colors.black)
        curR = curR - vltW - 1
    end

    local hwW = 6
    if curR - hwW > 14 then
        FN.pxDrawPill(win, btns, "open_hw", curR - hwW, 1, hwW, "工位", colors.lightGray, colors.yellow, colors.black)
        curR = curR - hwW - 1
    end

    if w >= 66 then
        local rawT = textutils.formatTime(os.time(), true)
        local clk = rawT:match("^(%d+:%d+)") or "00:00"
        if #clk == 4 then clk = "0" .. clk end
        if curR - 7 > 16 then
            FN.pxDrawPill(win, nil, nil, curR - 7, 1, 7, clk, colors.gray, colors.lime, colors.black)
        end
    end

    -- 第 2 行：工厂同款顶部分类胶囊条
    FN.fillRect(win, 1, 2, w, 1, colors.black)
    local tabX = 2
    for _, cat in ipairs(CATEGORIES) do
        local isAct = (state.category == cat.id)
        local lbl = CONFIG.ENABLE_CN_UI and cat.cn or cat.label
        local lw = FN.utf8Width(lbl) + ((w >= 54) and 2 or 0)
        if tabX + lw - 1 <= w - 1 then
            FN.pxDrawPill(win, btns, "cat_" .. cat.id, tabX, 2, lw, lbl,
                isAct and colors.lime or colors.gray, isAct and colors.black or colors.brown, colors.black)
            tabX = tabX + lw + 1
        end
    end

    local filtered = FN.getFilteredRecipes()
    local selPos = nil
    local curSelOut = (state.recipes[state.selIdx] and state.recipes[state.selIdx].output) or nil
    for pos, e in ipairs(filtered) do
        if e.idx == state.selIdx then selPos = pos; break
        elseif (not selPos) and curSelOut and curSelOut ~= "" and e.rec.output == curSelOut then
            selPos = pos
            if not state._pinSel then state.selIdx = e.idx end
        end
    end
    if not selPos and #filtered > 0 then
        if not (state._pinSel and state.recipes[state.selIdx]) then
            state.selIdx = filtered[1].idx; selPos = 1
        end
    end
    local selRec = state.recipes[state.selIdx]

    local topY = 3
    local botY = h - 1
    local panelH = math.max(8, botY - topY)
    local isWide = (w >= 48 and h >= 15)
    local leftX = 2
    local leftW = isWide and math.floor((w - 3) * 0.54) or (w - 2)
    local rightX = leftX + leftW + 1
    local rightW = w - rightX

    -- 左卡：菜谱目录（工厂 1:1 复刻）
    FN.fillRect(win, leftX, topY, leftW, panelH, colors.gray)
    local cntBadge = tostring(#filtered)
    FN.drawCardHeader(win, leftX, topY, leftW, " 菜谱目录", cntBadge, colors.brown, colors.lime)
    local hdrR = leftX + leftW - (#cntBadge + 2)
    if leftW >= 24 then
        local addW = 7
        if hdrR - addW >= leftX + 11 then
            FN.pxDrawPill(win, btns, "open_rec_new", hdrR - addW, topY, addW, "+菜谱", colors.lime, colors.black, colors.gray)
            hdrR = hdrR - addW - 1
        end
    end
    local canTwoCol = (leftW >= 40)
    local useTwoCol = canTwoCol and (state.menuTwoCol ~= false)
    if canTwoCol and hdrR - 6 >= leftX + 11 then
        FN.pxDrawPill(win, btns, "toggle_grid_cols", hdrR - 6, topY, 6, useTwoCol and "双列" or "单列",
            useTwoCol and colors.lightGray or colors.blue, useTwoCol and colors.cyan or colors.yellow, colors.gray)
        hdrR = hdrR - 7
    end
    local hidCnt = FN.countHidden()
    if hidCnt > 0 and hdrR - 8 >= leftX + 11 then
        local uhLbl = "恢复(" .. hidCnt .. ")"
        local uhW = FN.utf8Width(uhLbl) + 1
        FN.drawBtn(win, btns, "unhide_all", hdrR - uhW, topY, uhW, uhLbl, colors.lightGray, colors.orange)
    end

    local navY = topY + panelH - 1
    FN.pxDrawCardRails(win, leftX, topY + 1, leftW, navY - 1, colors.lightGray, colors.gray, colors.black)

    -- 搜索行（topY + 1）
    local sbY = topY + 1
    local hasQ = (state.search ~= "")
    local rToolsW = 0
    local cLbl = state.onlyCookable and "仅可做*" or "仅可做"
    local cW = FN.utf8Width(cLbl) + 2
    FN.drawBtn(win, btns, "toggle_cookable", leftX + leftW - 1 - cW, sbY, cW, cLbl,
        state.onlyCookable and colors.lime or colors.lightGray, state.onlyCookable and colors.black or colors.white)
    rToolsW = cW + 1
    if leftW >= 30 then
        local kbLbl = state.touchKb and "收键" or "ABC"
        local kbW = 5
        FN.drawBtn(win, btns, "toggle_touch_kb", leftX + leftW - 1 - rToolsW - kbW, sbY, kbW, kbLbl,
            state.touchKb and colors.yellow or colors.lightGray, state.touchKb and colors.black or colors.cyan)
        rToolsW = rToolsW + kbW + 1
    end
    local sbW = math.max(8, (hasQ and (leftW - 5) or (leftW - 2)) - rToolsW)
    local kbOpen = (state.searching or state.touchKb)
    local sbTxt = hasQ and (state.search .. (kbOpen and "_" or ""))
        or (kbOpen and "点字母或键入拼音..._" or "⌕ 点此弹拼音键盘 / 搜菜谱")
    FN.drawBtn(win, btns, "m_focus_search", leftX + 1, sbY, sbW, sbTxt,
        kbOpen and colors.blue or colors.black, hasQ and colors.white or (kbOpen and colors.yellow or colors.brown))
    if hasQ then
        FN.drawBtn(win, btns, "m_clear_search", leftX + 1 + sbW + 1, sbY, 2, "X", colors.red, colors.white)
    end

    -- 模组快捷条（topY + 2：★收藏 | 最近 | 全部 | 农夫 | 森罗 | 乡村 | ▾选模组）
    local modBarY = topY + 2
    local modList, modCounts = FN.getRecipeMods()
    local mx, mxEnd = leftX + 1, leftX + leftW - 2
    FN.fillRect(win, mx, modBarY, mxEnd - mx + 1, 1, colors.gray)
    local curMod = state.usesItem and "__uses__" or (state.modFilter or "all")
    local quickIds = { "fav", "recent", "all" }
    for _, mid in ipairs(modList) do
        if mid ~= "fav" and mid ~= "recent" and mid ~= "all" and #quickIds < 5 then
            table.insert(quickIds, mid)
        end
    end
    local mcx = mx
    for _, mid in ipairs(quickIds) do
        local ml = FN.getRecipeModLabel(mid)
        local mw = FN.utf8Width(ml) + 2
        if mcx + mw <= mxEnd - 9 then
            local act = (curMod == mid)
            local bg = act and (mid == "fav" and colors.yellow or (mid == "recent" and colors.cyan or colors.lime)) or colors.lightGray
            FN.drawBtn(win, btns, "rmod_" .. mid, mcx, modBarY, mw, ml, bg, act and colors.black or colors.white)
            mcx = mcx + mw + 1
        end
    end
    local remW = mxEnd - mcx + 1
    if remW >= 7 then
        local realCnt = math.max(0, #modList - 3)
        local pkLbl = state.modPicker and "▲收起" or ("▾模组(" .. realCnt .. ")")
        FN.drawBtn(win, btns, "rmod_picker_toggle", mcx, modBarY, remW, pkLbl,
            state.modPicker and colors.orange or colors.blue, state.modPicker and colors.black or colors.white)
    end

    local listStartY = topY + 3
    local listRows = math.max(3, panelH - 4)
    if state.modPicker then
        FN.fillRect(win, leftX + 1, listStartY, leftW - 2, 1, colors.gray)
        FN.drawText(win, leftX + 2, listStartY, "点击选择菜系模组", colors.yellow, colors.gray, leftW - 10)
        FN.drawBtn(win, btns, "rmod_picker_close", leftX + leftW - 7, listStartY, 6, "关闭", colors.red, colors.white)
        listStartY = listStartY + 1; listRows = math.max(2, listRows - 1)
    elseif state.usesItem then
        FN.fillRect(win, leftX + 1, listStartY, leftW - 2, 1, colors.purple)
        FN.drawText(win, leftX + 2, listStartY, "用途: " .. FN.itemLabel(state.usesItem) .. " (" .. #filtered .. ")", colors.yellow, colors.purple, leftW - 10)
        FN.drawBtn(win, btns, "clear_uses", leftX + leftW - 7, listStartY, 6, "×退出", colors.red, colors.white)
        listStartY = listStartY + 1; listRows = math.max(2, listRows - 1)
    end

    if (not state.modPicker) and state.touchKb and listRows >= 4 then
        FN.drawTouchKb(win, btns, leftX + 1, listStartY, leftW - 2, "kb_ch_", "kb_bs", "m_clear_search", "kb_close")
        listStartY = listStartY + 2; listRows = math.max(2, listRows - 2)
    end

    local totalPages, gridCols, perPage = 1, 1, listRows
    if state.modPicker then
        local realMods = {}
        for _, m in ipairs(modList) do if m ~= "fav" and m ~= "recent" and m ~= "all" then table.insert(realMods, m) end end
        local pCols = (leftW >= 34) and 2 or 1
        local pW = math.floor((leftW - 2 - (pCols - 1)) / pCols)
        for idx, mid in ipairs(realMods) do
            local r0 = math.floor((idx - 1) / pCols)
            local c0 = (idx - 1) % pCols
            if r0 < listRows then
                local cx = leftX + 1 + c0 * (pW + 1)
                local act = (state.modFilter == mid)
                local lbl = FN.getRecipeModLabel(mid) .. " (" .. (modCounts[mid] or 0) .. ")"
                FN.drawBtn(win, btns, "rmod_" .. mid, cx, listStartY + r0, pW, lbl,
                    act and colors.lime or colors.lightGray, act and colors.black or colors.white)
            end
        end
    elseif #filtered == 0 then
        FN.drawText(win, leftX + 2, listStartY + 1, "暂无匹配菜谱（可切换分类或清空搜索）", colors.brown, colors.gray, leftW - 4)
        FN.drawBtn(win, btns, "rmod_all", leftX + 2, listStartY + 3, math.min(18, leftW - 4), " 浏览全部菜谱 ", colors.blue, colors.white)
    else
        gridCols = useTwoCol and 2 or 1
        perPage = listRows * gridCols
        totalPages = math.max(1, math.ceil(#filtered / perPage))
        if state._scrollToSel and selPos then
            state.page = math.floor((selPos - 1) / perPage) + 1
            state._scrollToSel = false
        end
        state.page = math.max(1, math.min(totalPages, state.page))
        local sPos = (state.page - 1) * perPage + 1
        local ePos = math.min(#filtered, sPos + perPage - 1)

        local inX, inW = leftX + 1, leftW - 2
        local c1W = (gridCols == 2) and math.floor((inW - 1) / 2) or inW
        local divX = inX + c1W
        local c2X, c2W = divX + 1, inW - c1W - 1

        for pos = sPos, ePos do
            local e = filtered[pos]
            local r = e.rec
            local rel = pos - sPos
            local col = (gridCols == 2) and (rel % 2) or 0
            local row = (gridCols == 2) and math.floor(rel / 2) or rel
            local rowY = listStartY + row
            if gridCols == 2 and col == 0 then
                win.setCursorPos(divX, rowY)
                win.blit("\149", PX_BLIT[colors.lightGray] or "8", PX_BLIT[colors.gray] or "7")
            end
            local cellX = (col == 0) and inX or c2X
            local cellW = (col == 0) and c1W or c2W
            local isSel = (e.idx == state.selIdx) or (curSelOut and curSelOut ~= "" and r.output == curSelOut)
            local cellBg = isSel and colors.blue or colors.gray
            local meta = STATION_META[r.kind] or STATION_META.pot
            local stReady = FN.isStationReady(r.kind)
            FN.fillRect(win, cellX, rowY, cellW, 1, cellBg)

            local badge = (gridCols == 2 and CONFIG.ENABLE_CN_UI) and meta.short or meta.tag
            local badgeW = FN.utf8Width(badge)
            FN.drawText(win, cellX, rowY, badge, meta.fg, meta.bg)

            local inCartQ = FN.getCartQtyForRecipe(e.idx)
            local rTag, rCol = "", colors.lime
            if inCartQ > 0 then
                rTag, rCol = "+" .. inCartQ, colors.orange
            elseif e.maxC > 0 then
                rTag = ((e.directC or 0) > 0 and "x" or "~") .. tostring(e.maxC)
                rCol = (e.directC or 0) > 0 and colors.lime or colors.cyan
            elseif (e.altCount or 1) > 1 then
                rTag, rCol = "r" .. e.altCount, colors.brown
            end
            local dotCh = (not stReady) and "-" or ((e.maxC > 0) and "\7" or "·")
            local dotCol = (not stReady) and colors.red or ((e.maxC > 0) and colors.lime or colors.brown)

            local nameX = cellX + badgeW + 1
            local nameMaxW = cellW - badgeW - 2 - #rTag - 1
            if e.fav then
                FN.drawText(win, nameX, rowY, "★", colors.yellow, cellBg)
                nameX = nameX + 2; nameMaxW = nameMaxW - 2
            end
            local nameFg = isSel and colors.yellow or ((e.maxC > 0) and colors.white or colors.brown)
            FN.drawText(win, nameX, rowY, FN.cleanDishName(r), nameFg, cellBg, math.max(2, nameMaxW))
            if #rTag > 0 then FN.drawText(win, cellX + cellW - 1 - #rTag, rowY, rTag, rCol, cellBg) end
            FN.drawText(win, cellX + cellW - 1, rowY, dotCh, dotCol, cellBg)
            table.insert(btns, { id = "sel_" .. e.idx, x1 = cellX, y1 = rowY, x2 = cellX + cellW - 1, y2 = rowY })
        end
    end
    state._menuCols = gridCols
    state._menuPerPage = perPage
    state._menuTotalPages = totalPages

    -- 工厂同款底部进度翻页条（支持 ◀◀ / ◀ / 点击轨道跳页 / ▶ / ▶▶）
    FN.fillRect(win, leftX, navY, leftW, 1, colors.lightGray)
    local dispP = math.max(1, math.min(totalPages, state.page))
    local showFast = (totalPages > 4 and leftW >= 28)
    local trackX, trackW
    if showFast then
        FN.drawBtn(win, btns, "prev_page5", leftX, navY, 3, "\17\17", dispP > 1 and colors.cyan or colors.gray, dispP > 1 and colors.black or colors.brown, { maxPage = totalPages })
        FN.drawBtn(win, btns, "prev_page",  leftX + 3, navY, 4, "\17", dispP > 1 and colors.blue or colors.gray, colors.white, { maxPage = totalPages })
        FN.drawBtn(win, btns, "next_page",  leftX + leftW - 7, navY, 4, "\16", dispP < totalPages and colors.blue or colors.gray, colors.white, { maxPage = totalPages })
        FN.drawBtn(win, btns, "next_page5", leftX + leftW - 3, navY, 3, "\16\16", dispP < totalPages and colors.cyan or colors.gray, dispP < totalPages and colors.black or colors.brown, { maxPage = totalPages })
        trackX, trackW = leftX + 7, leftW - 14
    else
        FN.drawBtn(win, btns, "prev_page", leftX, navY, 5, "\17", dispP > 1 and colors.blue or colors.gray, colors.white, { maxPage = totalPages })
        FN.drawBtn(win, btns, "next_page", leftX + leftW - 5, navY, 5, "\16", dispP < totalPages and colors.blue or colors.gray, colors.white, { maxPage = totalPages })
        trackX, trackW = leftX + 5, leftW - 10
    end
    local thumbX1, thumbX2 = -1, -1
    if totalPages > 1 and trackW >= 6 then
        local thumbW = math.max(2, math.min(trackW, math.ceil(trackW / totalPages)))
        local off = math.floor(((dispP - 1) / math.max(1, totalPages - 1)) * (trackW - thumbW) + 0.5)
        thumbX1, thumbX2 = trackX + off, trackX + off + thumbW - 1
        FN.fillRect(win, thumbX1, navY, thumbW, 1, colors.blue)
        table.insert(btns, { id = "page_scrub", x1 = trackX, y1 = navY, x2 = trackX + trackW - 1, y2 = navY, totalP = totalPages })
    end
    local pStr = string.format("%d/%d", dispP, totalPages)
    local pStartX = trackX + math.floor((trackW - #pStr) / 2)
    for ci = 1, #pStr do
        local cx = pStartX + ci - 1
        if cx >= trackX and cx < trackX + trackW then
            local onT = (cx >= thumbX1 and cx <= thumbX2)
            FN.drawText(win, cx, navY, pStr:sub(ci, ci), onT and colors.yellow or colors.white, onT and colors.blue or colors.lightGray)
        end
    end

    -- 右侧上下双卡（1:1 工厂 OS 配方详情 + 数量/出餐滑条卡）
    if isWide then
        local ctrlH = 6
        local detailH = math.max(6, panelH - ctrlH - 1)
        local ctrlY = topY + detailH + 1

        -- 右上卡：菜谱详情
        FN.fillRect(win, rightX, topY, rightW, detailH, colors.gray)
        FN.drawCardHeader(win, rightX, topY, rightW, " 菜谱详情", nil, nil, selRec and (STATION_META[selRec.kind] or STATION_META.pot).bg or colors.lime)
        FN.pxDrawCardRails(win, rightX, topY + 1, rightW, topY + detailH - 1, colors.lightGray, colors.gray, colors.black)

        if selRec then
            local isFav = (state.favs[selRec.name] == true)
            local favLbl = isFav and "★置顶" or "☆置顶"
            local favW = FN.utf8Width(favLbl) + 1
            local curX = rightX + rightW - favW
            FN.drawBtn(win, btns, "toggle_fav", curX, topY, favW, favLbl, isFav and colors.yellow or colors.lightGray, isFav and colors.black or colors.white)
            local minX = rightX + 10
            if curX - 6 >= minX then curX = curX - 6; FN.drawBtn(win, btns, "hide_rec", curX, topY, 5, "屏蔽", colors.lightGray, colors.pink) end
            if curX - 6 >= minX then curX = curX - 6; FN.drawBtn(win, btns, "open_rec_edit", curX, topY, 5, "编辑", colors.lightGray, colors.yellow) end
            if curX - 8 >= minX then curX = curX - 8; FN.drawBtn(win, btns, "open_bom", curX, topY, 7, "配方树", colors.blue, colors.cyan) end

            local _, altIdx, altTot = FN.getAltRecipeInfo(selRec)
            if altTot > 1 then
                local aLbl = string.format("换做法%d/%d", altIdx, altTot)
                local aW = FN.utf8Width(aLbl) + 1
                FN.drawText(win, rightX + 2, topY + 1, FN.cleanDishName(selRec), colors.yellow, colors.gray, math.max(4, rightW - aW - 4))
                FN.drawBtn(win, btns, "cycle_alt_rec", rightX + rightW - aW - 1, topY + 1, aW, aLbl, colors.cyan, colors.black)
            else
                FN.drawText(win, rightX + 2, topY + 1, FN.cleanDishName(selRec), colors.yellow, colors.gray, rightW - 3)
            end

            local meta = STATION_META[selRec.kind] or STATION_META.pot
            local stReady = FN.isStationReady(selRec.kind)
            local stBadge = stReady and "就绪" or "缺机"
            local stBg, stFg = stReady and colors.lime or colors.red, stReady and colors.black or colors.white
            if selRec.kind == "oven" and stReady and state.ovenFuel.detectable then
                local fc = state.ovenFuel.count or 0
                stBadge = (fc <= 0) and "缺燃!" or ("燃:" .. fc)
                stBg = (fc <= 0) and colors.red or ((fc <= 3) and colors.orange or colors.lime)
                stFg = (fc <= 0) and colors.white or colors.black
            end
            FN.drawText(win, rightX + 2, topY + 2, meta.fullCn or meta.cn, colors.brown, colors.gray, rightW - FN.utf8Width(stBadge) - 4)
            FN.drawText(win, rightX + rightW - FN.utf8Width(stBadge) - 1, topY + 2, stBadge, stFg, stBg)

            local curStk = FN.getTotalDishStock(selRec.output)
            local outTxt = "x" .. tostring(selRec.outCount or 1)
            local uReserve = 0
            if selRec.output and selRec.output ~= "" and rightW >= 22 then
                local isU = (state.usesItem == selRec.output)
                local uW = 8
                local uX = rightX + rightW - #outTxt - uW - 2
                if uX > rightX + 10 then
                    FN.drawBtn(win, btns, "uses_sel", uX, topY + 3, uW, isU and "用途*" or "查用途",
                        isU and colors.purple or colors.lightGray, isU and colors.yellow or colors.cyan)
                    uReserve = uW + 1
                end
            end
            FN.drawText(win, rightX + 2, topY + 3, "库存:" .. tostring(curStk), colors.cyan, colors.gray, math.max(4, rightW - #outTxt - uReserve - 4))
            FN.drawText(win, rightX + rightW - #outTxt - 1, topY + 3, outTxt, colors.brown, colors.gray)

            -- 分割线 & 原料表（含 [换] + [用] + ▶跳转前置菜谱）
            local curY = topY + 4
            local maxY = topY + detailH - 1
            local ingMaxY = maxY - ((detailH >= 9) and 2 or 0)
            if curY <= ingMaxY then
                FN.drawText(win, rightX + 1, curY, string.rep("\140", rightW - 2), colors.lightGray, colors.gray)
                curY = curY + 1
            end

            state.jumpIngs, state.usesIngs, state.jumpMiss = {}, {}, nil
            local wantQ = (state.targetQty > 0) and state.targetQty or 1
            for inpIdx, inp in ipairs(selRec.inputs or {}) do
                if curY > ingMaxY then break end
                local curId, _, isManual = FN.resolveIngredient(selRec, inpIdx, inp)
                local needTot = math.max(1, inp[2] or 1) * wantQ
                local have = state.stock[curId] or 0
                local hasSub = (FN.findRecipeIdxByOutput(curId) ~= nil)
                local rightEdge = rightX + rightW - (hasSub and 3 or 1)
                local useX = rightEdge - 3
                rightEdge = useX - 1
                local swX = rightEdge - 3
                rightEdge = swX - 1
                local cntStr = string.format("%d/%d", have, needTot)
                local lblMax = math.max(4, rightEdge - (rightX + 2) - #cntStr)
                FN.drawText(win, rightX + 2, curY, FN.itemLabel(curId), have >= needTot and colors.white or (hasSub and colors.cyan or colors.pink), colors.gray, lblMax)
                FN.drawText(win, rightEdge - #cntStr + 1, curY, cntStr, have >= needTot and colors.lime or (hasSub and colors.cyan or colors.red), colors.gray)
                FN.drawBtn(win, btns, "swap_" .. inpIdx, swX, curY, 3, "换", isManual and colors.yellow or colors.blue, isManual and colors.black or colors.white)
                table.insert(state.usesIngs, { id = curId })
                local isU = (state.usesItem == curId)
                FN.drawBtn(win, btns, "uses_ing_" .. #state.usesIngs, useX, curY, 3, "用", isU and colors.purple or colors.lightGray, isU and colors.yellow or colors.cyan)
                if hasSub then
                    FN.drawText(win, rightX + rightW - 2, curY, "▶", colors.cyan, colors.gray)
                    table.insert(state.jumpIngs, { id = curId, qty = math.max(1, needTot - have) })
                    table.insert(btns, { id = "jump_ing_" .. #state.jumpIngs, x1 = rightX + 2, y1 = curY, x2 = swX - 1, y2 = curY })
                    table.insert(btns, { id = "jump_ing_" .. #state.jumpIngs, x1 = rightX + rightW - 2, y1 = curY, x2 = rightX + rightW - 1, y2 = curY })
                end
                curY = curY + 1
            end
            if selRec.kind == "stockpot" and curY <= ingMaxY then
                local br = (selRec.broth and selRec.broth ~= "") and selRec.broth or STOCKPOT_DEFAULT_BROTH
                local hb = state.stock[br] or 0
                local t = string.format("%d/%d", hb, wantQ)
                FN.drawText(win, rightX + 2, curY, "汤底:" .. FN.itemLabel(br), hb >= wantQ and colors.cyan or colors.orange, colors.gray, rightW - #t - 4)
                FN.drawText(win, rightX + rightW - #t - 1, curY, t, hb >= wantQ and colors.lime or colors.red, colors.gray)
                curY = curY + 1
            elseif selRec.kind == "skillet" and FN.isWokDeployerStation(STATIONS.skillet) and not selRec.noOil and curY <= ingMaxY then
                local ho = state.stock[WOK_OIL_ID] or 0
                local t = string.format("%d/%d", ho, wantQ)
                FN.drawText(win, rightX + 2, curY, "底油:" .. FN.itemLabel(WOK_OIL_ID), ho >= wantQ and colors.cyan or colors.orange, colors.gray, rightW - #t - 4)
                FN.drawText(win, rightX + rightW - #t - 1, curY, t, ho >= wantQ and colors.lime or colors.red, colors.gray)
                curY = curY + 1
            end
            if selRec.container and selRec.container ~= "" and curY <= ingMaxY then
                local hc = state.stock[selRec.container] or 0
                local t = string.format("%d/%d", hc, wantQ)
                FN.drawText(win, rightX + 2, curY, "容器:" .. FN.itemLabel(selRec.container), hc >= wantQ and colors.cyan or colors.orange, colors.gray, rightW - #t - 4)
                FN.drawText(win, rightX + rightW - #t - 1, curY, t, hc >= wantQ and colors.lime or colors.red, colors.gray)
                curY = curY + 1
            end

            -- 底部 2 行工厂同款实时预检诊断（带一键 ▶去备菜 / ▶查冰箱）
            if detailH >= 9 then
                local diag = FN.diagnoseDish(selRec, wantQ)
                local l1Y, l2Y = maxY - 1, maxY
                if not stReady then
                    FN.drawText(win, rightX + 2, l1Y, "✕ 缺少工位: " .. (meta.fullCn or meta.cn), colors.pink, colors.gray, rightW - 3)
                    FN.drawText(win, rightX + 2, l2Y, "请点顶部【工位】绑定厨具", colors.brown, colors.gray, rightW - 3)
                elseif diag.ok then
                    FN.drawText(win, rightX + 2, l1Y, string.format("✓ 食材充足·最多可做 x%d", diag.maxItems), colors.lime, colors.gray, rightW - 3)
                    if diag.subText ~= "" then
                        FN.drawText(win, rightX + 2, l2Y, "自动预制:" .. diag.subText, colors.cyan, colors.gray, rightW - 3)
                    else
                        FN.drawText(win, rightX + 2, l2Y, "底层食材齐备，可直接开炒", colors.brown, colors.gray, rightW - 3)
                    end
                else
                    FN.drawText(win, rightX + 2, l1Y, string.format("✕ 缺料·最多可做 x%d/%d", diag.maxItems, diag.wantItems),
                        diag.maxItems > 0 and colors.orange or colors.red, colors.gray, rightW - 3)
                    local jTag, jCol = "", colors.yellow
                    if diag.missFirstId then
                        state.jumpMiss = { id = diag.missFirstId, qty = diag.missFirstQty }
                        if FN.findRecipeIdxByOutput(diag.missFirstId) ~= nil then jTag, jCol = "▶去备菜", colors.lime
                        else jTag, jCol = "▶查冰箱", colors.yellow end
                    end
                    local jW = (jTag ~= "") and (FN.utf8Width(jTag) + 1) or 0
                    FN.drawText(win, rightX + 2, l2Y, "缺:" .. (diag.missText ~= "" and diag.missText or "?"), colors.pink, colors.gray, math.max(6, rightW - 3 - jW))
                    if jTag ~= "" then
                        FN.drawText(win, rightX + rightW - FN.utf8Width(jTag) - 1, l2Y, jTag, jCol, colors.gray)
                        table.insert(btns, { id = "jump_miss", x1 = rightX + 2, y1 = l2Y, x2 = rightX + rightW - 2, y2 = l2Y })
                    end
                end
            end
        end

        -- 右下卡：数量 / 出餐（6 行，1:1 工厂 OS 含滑条与出餐去向切换）
        FN.fillRect(win, rightX, ctrlY, rightW, ctrlH, colors.gray)
        local tgtStr = (state.targetQty == 0) and "无限" or tostring(state.targetQty)
        FN.drawCardHeader(win, rightX, ctrlY, rightW, " 份数/出餐", tgtStr, state.targetQty == 0 and colors.magenta or colors.yellow, colors.lime)
        FN.pxDrawCardRails(win, rightX, ctrlY + 1, rightW, ctrlY + ctrlH - 2, colors.lightGray, colors.gray, colors.black)

        local bx, iw = rightX + 1, rightW - 2
        local bw1 = math.max(3, math.floor((iw - 3) / 4))
        FN.pxDrawPill(win, btns, "t_m16", bx, ctrlY + 1, bw1, "-16", colors.lightGray, colors.pink, colors.gray)
        FN.pxDrawPill(win, btns, "t_m1",  bx + bw1 + 1, ctrlY + 1, bw1, "-1", colors.lightGray, colors.orange, colors.gray)
        FN.pxDrawPill(win, btns, "t_p1",  bx + (bw1 + 1) * 2, ctrlY + 1, bw1, "+1", colors.lightGray, colors.lime, colors.gray)
        FN.pxDrawPill(win, btns, "t_p16", bx + (bw1 + 1) * 3, ctrlY + 1, math.max(3, iw - (bw1 + 1) * 3), "+16", colors.lightGray, colors.yellow, colors.gray)

        local bw2 = math.max(4, math.floor((iw - 2) / 3))
        FN.pxDrawPill(win, btns, "t_set8",  bx, ctrlY + 2, bw2, "8", colors.lightGray, colors.white, colors.gray)
        FN.pxDrawPill(win, btns, "t_set16", bx + bw2 + 1, ctrlY + 2, bw2, "16", colors.lightGray, colors.white, colors.gray)
        FN.pxDrawPill(win, btns, "t_inf",   bx + (bw2 + 1) * 2, ctrlY + 2, math.max(4, iw - (bw2 + 1) * 2), "无限", colors.blue, colors.yellow, colors.gray)

        -- 工厂同款分段数量滑条 (qty_slider)
        local tgtVal = state.targetQty or 0
        local sldRatio = 1
        if tgtVal > 0 then
            local steps = KITCHEN_SLIDER_STEPS
            local nS = #steps
            if tgtVal <= steps[1] then sldRatio = 0
            elseif tgtVal >= steps[nS] then sldRatio = 1
            else
                for si = 1, nS - 1 do
                    local a, b = steps[si], steps[si + 1]
                    if tgtVal >= a and tgtVal <= b then
                        sldRatio = ((si - 1) + (tgtVal - a) / math.max(1, b - a)) / math.max(1, nS - 1)
                        break
                    end
                end
            end
        end
        FN.pxDrawSubBar(win, bx, ctrlY + 3, iw, sldRatio, (tgtVal == 0) and colors.purple or colors.cyan, colors.lightGray, colors.gray, tgtVal > 0)
        if iw >= 4 then table.insert(btns, { id = "qty_slider", x1 = bx, y1 = ctrlY + 3, x2 = bx + iw - 1, y2 = ctrlY + 3 }) end

        local destIsChest = (state.outputDest == "chest" and FN.hasServeBox())
        FN.pxDrawPill(win, btns, "toggle_dest", bx, ctrlY + 4, iw,
            destIsChest and "出餐: 指定出餐箱" or "出餐: 存回主冰箱",
            destIsChest and colors.orange or colors.cyan, colors.black, colors.gray)

        local addW = math.floor((rightW - 1) * 0.44)
        local goW = rightW - addW - 1
        FN.pxDrawPill(win, btns, "add_cart", rightX, ctrlY + 5, addW, state.cooking and "+追单" or "+加购", colors.blue, colors.yellow, colors.black)
        FN.pxDrawPill(win, btns, "start_cook", rightX + addW + 1, ctrlY + 5, goW,
            state.cooking and "+追单排队" or "▶ 开始",
            state.cooking and colors.cyan or colors.lime, colors.black, colors.black)
    end

    -- 底部状态栏（第 h 行）
    FN.fillRect(win, 1, h, w, 1, colors.gray)
    local stCnt = 0
    for _, k in ipairs(STATION_ORDER) do if FN.isStationReady(k) then stCnt = stCnt + 1 end end
    local fuelStr = (state.ovenFuel and state.ovenFuel.detectable) and (" 烤炉燃:" .. tostring(state.ovenFuel.count)) or ""
    local kinStr = ""
    if state.kinetic and state.kinetic.hasAny then
        kinStr = string.format(" SU:%d%%", state.kinetic.maxPct or 0)
        if state.kinetic.mainRpm then kinStr = kinStr .. " " .. math.floor(math.abs(state.kinetic.mainRpm) + 0.5) .. "RPM" end
    end
    local info = string.format("冰箱:%d 工位:%d 出餐:%s%s%s", #STORAGES, stCnt, FN.hasServeBox() and "就绪" or "回冰箱", fuelStr, kinStr)
    FN.drawText(win, 2, h, info, colors.brown, colors.gray, w - 18)
    FN.drawBtn(win, btns, "open_logs", w - 5, h, 5, "日志", colors.lightGray, colors.white)
    if w >= 54 then
        FN.drawText(win, w - 17, h, "P:被动 C:车", colors.lightGray, colors.gray)
    end
end

-- ============================================================
-- 4. 可视化配方树 (FN.renderBom)
-- ============================================================
function FN.renderBom(win, w, h, btns)
    win.setBackgroundColor(colors.black); win.setTextColor(colors.white); win.clear()
    local rec = state.recipes[state.selIdx]
    local wantQ = (state.targetQty > 0) and state.targetQty or 1
    FN.fillRect(win, 1, 1, w, 1, colors.blue)
    FN.drawText(win, 2, 1, "✦ 配方树 BOM · " .. (rec and FN.cleanDishName(rec) or "?") .. " x" .. wantQ, colors.yellow, colors.blue, w - 22)
    FN.drawBtn(win, btns, "bom_toggle", w - 16, 1, 9, state.bomView == "tree" and "切原料单" or "切层级树", colors.cyan, colors.black)
    FN.drawBtn(win, btns, "close_sub",  w - 6,  1, 6, "返回", colors.lightGray, colors.white)

    local tree = rec and FN.computeRecipeTree(rec, wantQ) or { nodes = {}, rawList = {}, stepList = {} }
    local padX, cardW, listTop, listH = 2, w - 2, 3, math.max(6, h - 5)
    FN.fillRect(win, padX, listTop, cardW, listH, colors.gray)
    FN.drawCardHeader(win, padX, listTop, cardW,
        state.bomView == "tree" and " 菜品层级依赖树（点任意行直跳）" or " 底层食材总需求清单",
        tostring(state.bomView == "tree" and #tree.nodes or #tree.rawList), colors.cyan, colors.cyan)
    FN.pxDrawCardRails(win, padX, listTop + 1, cardW, listTop + listH - 2, colors.lightGray, colors.gray, colors.black)

    local listRows = math.max(2, listH - 2)
    local items = (state.bomView == "tree") and tree.nodes or tree.rawList
    local totP = math.max(1, math.ceil(math.max(1, #items) / listRows))
    state.bomPage = math.max(1, math.min(totP, state.bomPage or 1))
    local sI = (state.bomPage - 1) * listRows + 1
    local eI = math.min(#items, sI + listRows - 1)

    for i = sI, eI do
        local it = items[i]
        local ry = listTop + 1 + (i - sI)
        local bg = (i % 2 == 0) and colors.gray or colors.black
        FN.fillRect(win, padX + 1, ry, cardW - 2, 1, bg)
        if state.bomView == "tree" then
            local m = it.kind and STATION_META[it.kind]
            local tag = m and ("[" .. m.short .. "] ") or ""
            local ok = (it.have >= it.need)
            local rStr = string.format("%d/%d", it.have, it.need)
            FN.drawText(win, padX + 2, ry, (it.prefix or "") .. tag .. (it.name or "?"),
                it.isRec and colors.yellow or (ok and colors.white or colors.pink), bg, cardW - #rStr - 6)
            FN.drawText(win, padX + cardW - #rStr - 2, ry, rStr, ok and colors.lime or colors.red, bg)
            table.insert(btns, { id = "bom_jump", x1 = padX + 1, y1 = ry, x2 = padX + cardW - 2, y2 = ry, itemId = it.itemId, qty = math.max(1, it.need - it.have) })
        else
            local ok = (it.short == 0)
            local rStr = ok and string.format("✓ %d/%d", it.have, it.need) or string.format("缺%d (%d/%d)", it.short, it.have, it.need)
            FN.drawText(win, padX + 2, ry, it.name, ok and colors.white or colors.pink, bg, cardW - FN.utf8Width(rStr) - 6)
            FN.drawText(win, padX + cardW - FN.utf8Width(rStr) - 2, ry, rStr, ok and colors.lime or colors.red, bg)
            table.insert(btns, { id = "bom_jump", x1 = padX + 1, y1 = ry, x2 = padX + cardW - 2, y2 = ry, itemId = it.id, qty = math.max(1, it.short) })
        end
    end

    local navY = listTop + listH - 1
    FN.fillRect(win, padX, navY, cardW, 1, colors.lightGray)
    FN.drawBtn(win, btns, "bom_prev", padX, navY, 4, "\17", state.bomPage > 1 and colors.blue or colors.gray, colors.white)
    local ps = string.format("%d/%d", state.bomPage, totP)
    FN.drawText(win, padX + math.floor((cardW - #ps) / 2), navY, ps, colors.white, colors.lightGray)
    FN.drawBtn(win, btns, "bom_next", padX + cardW - 4, navY, 4, "\16", state.bomPage < totP and colors.blue or colors.gray, colors.white)

    local hw = math.floor((cardW - 1) / 2)
    FN.pxDrawPill(win, btns, "add_cart", padX, h - 1, hw, "+ 加入购物车", colors.purple, colors.black, colors.black)
    FN.pxDrawPill(win, btns, "start_cook", padX + hw + 1, h - 1, cardW - hw - 1, "▶ 立即开炒 x" .. wantQ, colors.lime, colors.black, colors.black)
end

-- ============================================================
-- 5. 购物车 (FN.renderCart) & 被动常备餐 (FN.renderAuto)
-- ============================================================
function FN.renderCart(win, w, h, btns)
    win.setBackgroundColor(colors.black); win.setTextColor(colors.white); win.clear()
    local orders, totalPcs = FN.getCartTotals()
    local destIsChest = (state.outputDest == "chest" and FN.hasServeBox())
    FN.fillRect(win, 1, 1, w, 1, colors.purple)
    FN.drawText(win, 2, 1, string.format("✦ 点单购物车 (%d道 / %d份)", orders, totalPcs), colors.white, colors.purple, w - 15)
    FN.drawBtn(win, btns, "cart_clear", w - 12, 1, 5, "清空", colors.red, colors.white)
    FN.drawBtn(win, btns, "close_sub",  w - 6,  1, 6, "返回", colors.blue, colors.white)

    local padX, cardW, listTop, listH = 2, w - 2, 3, math.max(5, h - 6)
    FN.fillRect(win, padX, listTop, cardW, listH, colors.gray)
    FN.drawCardHeader(win, padX, listTop, cardW, " 待出餐队列", tostring(totalPcs) .. "份", colors.yellow, colors.purple)
    FN.pxDrawCardRails(win, padX, listTop + 1, cardW, listTop + listH - 2, colors.lightGray, colors.gray, colors.black)

    local listRows = math.max(2, listH - 2)
    local totP = math.max(1, math.ceil(math.max(1, orders) / listRows))
    state.cartPage = math.max(1, math.min(totP, state.cartPage or 1))
    if orders == 0 then
        FN.drawText(win, padX + 2, listTop + 2, "购物车为空，请在主菜单点「+加购」", colors.brown, colors.gray, cardW - 4)
    else
        local sI = (state.cartPage - 1) * listRows + 1
        local eI = math.min(orders, sI + listRows - 1)
        for i = sI, eI do
            local e = state.cart[i]
            local r = state.recipes[e.recIdx]
            local ry = listTop + 1 + (i - sI)
            local bg = (i % 2 == 0) and colors.gray or colors.black
            local meta = r and STATION_META[r.kind] or STATION_META.pot
            FN.fillRect(win, padX + 1, ry, cardW - 2, 1, bg)
            FN.drawText(win, padX + 2, ry, meta.short, meta.fg, meta.bg)
            local qStr = "x" .. tostring(e.qty)
            local delX = padX + cardW - 4
            local plusX = delX - 4
            local qtyX = plusX - #qStr - 1
            local minX = qtyX - 4
            FN.drawText(win, padX + 5, ry, r and FN.cleanDishName(r) or (e.name or "?"), colors.white, bg, math.max(4, minX - (padX + 6)))
            FN.drawBtn(win, btns, "c_sub_" .. i, minX, ry, 3, "-", colors.orange, colors.black)
            FN.drawText(win, qtyX, ry, qStr, colors.yellow, bg)
            FN.drawBtn(win, btns, "c_add_" .. i, plusX, ry, 3, "+", colors.lime, colors.black)
            FN.drawBtn(win, btns, "c_del_" .. i, delX, ry, 3, "X", colors.red, colors.white)
        end
    end

    local navY = listTop + listH - 1
    FN.fillRect(win, padX, navY, cardW, 1, colors.lightGray)
    FN.drawBtn(win, btns, "c_prev", padX, navY, 4, "\17", state.cartPage > 1 and colors.blue or colors.gray, colors.white)
    local ps = string.format("%d/%d", state.cartPage, totP)
    FN.drawText(win, padX + math.floor((cardW - #ps) / 2), navY, ps, colors.white, colors.lightGray)
    FN.drawBtn(win, btns, "c_next", padX + cardW - 4, navY, 4, "\16", state.cartPage < totP and colors.blue or colors.gray, colors.white)

    local hw = math.floor((cardW - 1) / 2)
    FN.drawBtn(win, btns, "dest_storage", padX, h - 2, hw, (not destIsChest and "● " or "") .. "存回主冰箱",
        not destIsChest and colors.cyan or colors.gray, not destIsChest and colors.black or colors.brown)
    FN.drawBtn(win, btns, "dest_chest", padX + hw + 1, h - 2, cardW - hw - 1,
        FN.hasServeBox() and ((destIsChest and "● " or "") .. "指定出餐箱") or "出餐箱(未绑)",
        destIsChest and colors.orange or colors.gray, destIsChest and colors.black or colors.brown)

    local canGo = (orders > 0) and (#STORAGES > 0)
    FN.drawBtn(win, btns, "start_cart", padX, h, cardW,
        state.cooking and "灶台出餐中（队列自动顺延）" or (canGo and string.format("▶ 批量出餐 (%d道 -> %s)", orders, FN.getActiveDestLabel()) or "购物车为空"),
        state.cooking and colors.cyan or (canGo and colors.green or colors.lightGray),
        state.cooking and colors.black or (canGo and colors.white or colors.brown))
end

function FN.renderAuto(win, w, h, btns)
    win.setBackgroundColor(colors.black); win.setTextColor(colors.white); win.clear()
    local hdrBg = state.autoEnabled and colors.green or colors.blue
    FN.fillRect(win, 1, 1, w, 1, hdrBg)
    FN.drawText(win, 2, 1, "◆ 被动自动备餐面板（常备餐托管）", colors.white, hdrBg, w - 16)
    FN.drawBtn(win, btns, "auto_master", w - 13, 1, 6, state.autoEnabled and "已开" or "已关",
        state.autoEnabled and colors.lime or colors.red, state.autoEnabled and colors.black or colors.white)
    FN.drawBtn(win, btns, "close_sub", w - 6, 1, 6, "返回", colors.lightGray, colors.white)

    local padX, cardW, listTop, listH = 2, w - 2, 3, math.max(5, h - 6)
    FN.fillRect(win, padX, listTop, cardW, listH, colors.gray)
    FN.drawCardHeader(win, padX, listTop, cardW, " 常备菜品阈值（冰箱+出餐箱合计）",
        string.format("%ds | 去向:%s", CONFIG.AUTO_CHECK_INTERVAL or 8, state.autoDest == "chest" and "出餐箱" or "冰箱"), colors.cyan, colors.lime)
    FN.pxDrawCardRails(win, padX, listTop + 1, cardW, listTop + listH - 2, colors.lightGray, colors.gray, colors.black)

    local listRows = math.max(2, listH - 2)
    local cnt = #(state.autoRules or {})
    local totP = math.max(1, math.ceil(math.max(1, cnt) / listRows))
    state.autoPage = math.max(1, math.min(totP, state.autoPage or 1))
    if cnt == 0 then
        FN.drawText(win, padX + 2, listTop + 2, "暂无常备餐规则：在主菜单选好菜品后点下方按钮添加", colors.brown, colors.gray, cardW - 4)
        FN.drawText(win, padX + 2, listTop + 3, "开启总开关后，吃少了厨房会自动开火补满！", colors.cyan, colors.gray, cardW - 4)
    else
        local sI = (state.autoPage - 1) * listRows + 1
        local eI = math.min(cnt, sI + listRows - 1)
        for i = sI, eI do
            local rule = state.autoRules[i]
            local rec = state.recByName[rule.recipeName]
            local ry = listTop + 1 + (i - sI)
            local bg = (i % 2 == 0) and colors.gray or colors.black
            FN.fillRect(win, padX + 1, ry, cardW - 2, 1, bg)
            FN.drawBtn(win, btns, "a_tog_" .. i, padX + 2, ry, 3, rule.enabled and "ON" or "--",
                rule.enabled and colors.lime or colors.lightGray, rule.enabled and colors.black or colors.brown)
            local curStk = rec and FN.getTotalDishStock(rec.output) or 0
            local stkStr = string.format("%d/%d", curStk, rule.minStock or 8)
            local delX = padX + cardW - 4
            local plusX = delX - 4
            local stkX = plusX - #stkStr - 1
            local minX = stkX - 4
            FN.drawText(win, padX + 6, ry, FN.cleanDishName(rule.recipeName), rule.enabled and colors.white or colors.brown, bg, math.max(4, minX - (padX + 7)))
            FN.drawBtn(win, btns, "a_sub_" .. i, minX, ry, 3, "-", colors.orange, colors.black)
            FN.drawText(win, stkX, ry, stkStr, curStk < (rule.minStock or 8) and colors.orange or colors.lime, bg)
            FN.drawBtn(win, btns, "a_add_" .. i, plusX, ry, 3, "+", colors.lime, colors.black)
            FN.drawBtn(win, btns, "a_del_" .. i, delX, ry, 3, "X", colors.red, colors.white)
        end
    end

    local navY = listTop + listH - 1
    FN.fillRect(win, padX, navY, cardW, 1, colors.lightGray)
    FN.drawBtn(win, btns, "a_prev", padX, navY, 4, "\17", state.autoPage > 1 and colors.blue or colors.gray, colors.white)
    local ps = string.format("%d/%d", state.autoPage, totP)
    FN.drawText(win, padX + math.floor((cardW - #ps) / 2), navY, ps, colors.white, colors.lightGray)
    FN.drawBtn(win, btns, "a_next", padX + cardW - 4, navY, 4, "\16", state.autoPage < totP and colors.blue or colors.gray, colors.white)

    local selRec = state.recipes[state.selIdx]
    local addMin = (state.targetQty > 0) and state.targetQty or (CONFIG.DEFAULT_TARGET or 8)
    local addW = math.floor(cardW * 0.66)
    FN.drawBtn(win, btns, "auto_add_sel", padX, h - 2, addW,
        selRec and ("+ 设为常备: " .. FN.cleanDishName(selRec) .. " (>=" .. addMin .. ")") or "请先选一道菜",
        colors.purple, colors.white)
    FN.drawBtn(win, btns, "auto_toggle_dest", padX + addW + 1, h - 2, cardW - addW - 1,
        state.autoDest == "chest" and "去向:出餐箱" or "去向:主冰箱", colors.blue, colors.yellow)

    FN.drawBtn(win, btns, state.autoEnabled and "auto_check_now" or "auto_master", padX, h, cardW,
        state.autoEnabled and "▶ 立即巡检并自动补餐" or "开启被动自动备餐总开关",
        state.autoEnabled and colors.green or colors.orange, state.autoEnabled and colors.white or colors.black)
end

-- ============================================================
-- 6. 冰箱检索 & 机械动力 6.0 外卖速递 & 日志 (FN.renderVault)
-- ============================================================
function FN.renderVault(win, w, h, btns)
    win.setBackgroundColor(colors.black); win.setTextColor(colors.white); win.clear()
    FN.fillRect(win, 1, 1, w, 1, colors.gray)
    local tabs = {
        { id = "vtab_storage", k = "storage", lbl = "全仓冰箱" },
        { id = "vtab_express", k = "express", lbl = "外卖速递" },
        { id = "vtab_logs",    k = "logs",    lbl = "厨房日志" },
    }
    local tx = 2
    for _, t in ipairs(tabs) do
        local tw = FN.utf8Width(t.lbl) + 2
        local act = (state.vaultTab == t.k)
        FN.pxDrawPill(win, btns, t.id, tx, 1, tw, t.lbl, act and colors.lime or colors.lightGray, act and colors.black or colors.white, colors.gray)
        tx = tx + tw + 1
    end
    FN.pxDrawPill(win, btns, "v_refresh", w - 13, 1, 6, "刷新", colors.cyan, colors.black, colors.gray)
    FN.pxDrawPill(win, btns, "close_sub", w - 6,  1, 6, "返回", colors.blue, colors.white, colors.gray)

    local topY, botY = 3, h - 1
    local panelH = math.max(7, botY - topY)

    if state.vaultTab == "storage" then
        -- 第 2 行：分类筛选 + 排序 + 理箱 + 回存
        FN.fillRect(win, 1, 2, w, 1, colors.black)
        local vcats = {
            { id = "fav", lbl = "★常用" }, { id = "recent", lbl = "最近" }, { id = "all", lbl = "全部" },
            { id = "dish", lbl = "成品菜" }, { id = "ing", lbl = "食材" }, { id = "tool", lbl = "容器燃" },
        }
        local vx = 2
        for _, vc in ipairs(vcats) do
            local vw = FN.utf8Width(vc.lbl) + 2
            if vx + vw <= w - 22 then
                local act = (state.vaultCat == vc.id)
                FN.pxDrawPill(win, btns, "vcat_" .. vc.id, vx, 2, vw, vc.lbl,
                    act and colors.orange or colors.gray, act and colors.black or colors.brown, colors.black)
                vx = vx + vw + 1
            end
        end
        local sortLbl = (state.vaultSort == "slots") and "按格" or ((state.vaultSort == "name") and "按名" or "按量")
        FN.pxDrawPill(win, btns, "v_sort",    w - 22, 2, 6, sortLbl, colors.lightGray, colors.white, colors.black)
        FN.pxDrawPill(win, btns, "v_defrag",  w - 15, 2, 6, "理箱",  colors.blue, colors.yellow, colors.black)
        FN.pxDrawPill(win, btns, "v_deposit", w - 8,  2, 8, "收出餐", colors.cyan, colors.black, colors.black)

        local isWide = (w >= 50)
        local leftX = 2
        local leftW = isWide and math.floor((w - 3) * 0.56) or (w - 2)
        local rightX, rightW = leftX + leftW + 1, w - (leftX + leftW + 1)

        FN.fillRect(win, leftX, topY, leftW, panelH, colors.gray)
        FN.pxDrawCardRails(win, leftX, topY, leftW, topY + panelH - 2, colors.lightGray, colors.gray, colors.black)
        local vkb = (state.vaultSearching or state.vaultKb)
        local vsTxt = (state.vaultSearch ~= "") and (state.vaultSearch .. (vkb and "_" or ""))
            or (vkb and "点字母或打字搜冰箱..._" or "⌕ 点此搜冰箱食材/菜品")
        FN.drawBtn(win, btns, "v_focus_search", leftX + 1, topY, leftW - 5, vsTxt, vkb and colors.blue or colors.black,
            state.vaultSearch ~= "" and colors.white or (vkb and colors.yellow or colors.brown))
        FN.drawBtn(win, btns, "v_clear_search", leftX + leftW - 3, topY, 2, "X", state.vaultSearch ~= "" and colors.red or colors.lightGray, colors.white)

        local lY, lRows = topY + 1, math.max(3, panelH - 2)
        if state.vaultKb and lRows >= 4 then
            FN.drawTouchKb(win, btns, leftX + 1, lY, leftW - 2, "vkb_ch_", "vkb_bs", "v_clear_search", "vkb_close")
            lY = lY + 2; lRows = math.max(2, lRows - 2)
        end
        local items = FN.getFilteredPantry()
        local totP = math.max(1, math.ceil(math.max(1, #items) / lRows))
        state.vaultPage = math.max(1, math.min(totP, state.vaultPage or 1))
        if not state.vaultSelId and #items > 0 then state.vaultSelId = items[1].id end
        local sI = (state.vaultPage - 1) * lRows + 1
        local eI = math.min(#items, sI + lRows - 1)
        for i = sI, eI do
            local it = items[i]
            local ry = lY + (i - sI)
            local isSel = (it.id == state.vaultSelId)
            local bg = isSel and colors.blue or colors.gray
            FN.fillRect(win, leftX + 1, ry, leftW - 2, 1, bg)
            local cStr = "x" .. tostring(it.count)
            local star = state.vaultFavs[it.id] and "★" or ""
            FN.drawText(win, leftX + 2, ry, star .. it.name, isSel and colors.yellow or colors.white, bg, math.max(4, leftW - #cStr - 5))
            FN.drawText(win, leftX + leftW - #cStr - 2, ry, cStr, colors.cyan, bg)
            table.insert(btns, { id = "v_sel_" .. i, x1 = leftX + 1, y1 = ry, x2 = leftX + leftW - 2, y2 = ry, itemId = it.id })
        end
        local navY = topY + panelH - 1
        FN.fillRect(win, leftX, navY, leftW, 1, colors.lightGray)
        FN.drawBtn(win, btns, "v_prev", leftX, navY, 4, "\17", state.vaultPage > 1 and colors.blue or colors.gray, colors.white)
        local ps = string.format("%d/%d (%d)", state.vaultPage, totP, #items)
        FN.drawText(win, leftX + math.floor((leftW - #ps) / 2), navY, ps, colors.white, colors.lightGray)
        FN.drawBtn(win, btns, "v_next", leftX + leftW - 4, navY, 4, "\16", state.vaultPage < totP and colors.blue or colors.gray, colors.white)

        if isWide then
            FN.fillRect(win, rightX, topY, rightW, panelH, colors.gray)
            FN.drawCardHeader(win, rightX, topY, rightW, " 物品操作", nil, nil, colors.cyan)
            FN.pxDrawCardRails(win, rightX, topY + 1, rightW, topY + panelH - 1, colors.lightGray, colors.gray, colors.black)
            local selId = state.vaultSelId
            if selId then
                local isVF = (state.vaultFavs[selId] == true)
                FN.drawBtn(win, btns, "v_toggle_fav", rightX + rightW - 7, topY, 6, isVF and "★常用" or "☆常用",
                    isVF and colors.yellow or colors.lightGray, isVF and colors.black or colors.white)
                local have = state.stock[selId] or 0
                local srv = state.serveStock[selId] or 0
                FN.drawText(win, rightX + 2, topY + 1, FN.itemLabel(selId), colors.yellow, colors.gray, rightW - 3)
                FN.drawText(win, rightX + 2, topY + 2, string.format("冰箱:%d  出餐箱:%d", have, srv), colors.cyan, colors.gray, rightW - 3)
                FN.drawText(win, rightX + 2, topY + 3, selId, colors.brown, colors.gray, rightW - 3)

                local qY = topY + 5
                FN.drawText(win, rightX + 2, qY, "取出数量: " .. tostring(state.vaultQty), colors.yellow, colors.gray)
                local bx, iw = rightX + 2, rightW - 4
                local bw = math.max(3, math.floor((iw - 3) / 4))
                FN.pxDrawPill(win, btns, "vq_m16", bx, qY + 1, bw, "-16", colors.lightGray, colors.pink, colors.gray)
                FN.pxDrawPill(win, btns, "vq_m1",  bx + bw + 1, qY + 1, bw, "-1", colors.lightGray, colors.orange, colors.gray)
                FN.pxDrawPill(win, btns, "vq_p1",  bx + (bw + 1) * 2, qY + 1, bw, "+1", colors.lightGray, colors.lime, colors.gray)
                FN.pxDrawPill(win, btns, "vq_p16", bx + (bw + 1) * 3, qY + 1, math.max(3, iw - (bw + 1) * 3), "+16", colors.lightGray, colors.yellow, colors.gray)

                local bw3 = math.max(4, math.floor((iw - 2) / 3))
                FN.pxDrawPill(win, btns, "vq_1",   bx, qY + 2, bw3, "1", colors.lightGray, colors.white, colors.gray)
                FN.pxDrawPill(win, btns, "vq_16",  bx + bw3 + 1, qY + 2, bw3, "16", colors.lightGray, colors.white, colors.gray)
                FN.pxDrawPill(win, btns, "vq_all", bx + (bw3 + 1) * 2, qY + 2, math.max(4, iw - (bw3 + 1) * 2), "全部", colors.blue, colors.yellow, colors.gray)

                local ay = topY + panelH - 5
                FN.pxDrawPill(win, btns, "v_pickup", bx, ay, iw, "▶ 取出到出餐箱", colors.lime, colors.black, colors.gray)
                local hw = math.floor((iw - 1) / 2)
                local hasRec = (FN.findRecipeIdxByOutput(selId) ~= nil)
                FN.pxDrawPill(win, btns, "v_uses", bx, ay + 2, hw, "查用途", colors.purple, colors.white, colors.gray)
                FN.pxDrawPill(win, btns, "v_exp_send", bx + hw + 1, ay + 2, iw - hw - 1, "发外卖", colors.orange, colors.black, colors.gray)
                if hasRec then
                    FN.pxDrawPill(win, btns, "v_add_cart", bx, ay + 4, hw, "+加购补产", colors.blue, colors.yellow, colors.gray)
                    FN.pxDrawPill(win, btns, "v_cook_now", bx + hw + 1, ay + 4, iw - hw - 1, state.cooking and "+追单" or "▶立即补产", colors.cyan, colors.black, colors.gray)
                end
            end
        end

    elseif state.vaultTab == "express" then
        -- 机械动力 6.0 外卖速递页
        local addrs = state.expAddrs or { "工地", "宿舍", "停机坪", "仓库" }
        local curAddr = addrs[state.expAddrIdx] or addrs[1] or "工地"
        FN.fillRect(win, 1, 2, w, 1, colors.black)
        FN.drawText(win, 2, 2, "收货蛙港:", colors.brown, colors.black)
        local ax = 12
        for ai, ad in ipairs(addrs) do
            local aw = FN.utf8Width(ad) + 2
            if ax + aw <= w - 12 then
                local act = (ai == (state.expAddrIdx or 1))
                FN.pxDrawPill(win, btns, "exp_addr_" .. ai, ax, 2, aw, ad, act and colors.orange or colors.gray, act and colors.black or colors.white, colors.black)
                ax = ax + aw + 1
            end
        end
        FN.pxDrawPill(win, btns, "exp_scan", w - 10, 2, 9, "刷发报机", colors.cyan, colors.black, colors.black)

        local isWide = (w >= 50)
        local leftX = 2
        local leftW = isWide and math.floor((w - 3) * 0.54) or (w - 2)
        local rightX, rightW = leftX + leftW + 1, w - (leftX + leftW + 1)

        FN.fillRect(win, leftX, topY, leftW, panelH, colors.gray)
        FN.drawCardHeader(win, leftX, topY, leftW, " 发报机可发库存", state.expTickerName and "在线" or "未连", state.expTickerName and colors.lime or colors.red, colors.orange)
        FN.pxDrawCardRails(win, leftX, topY + 1, leftW, topY + panelH - 2, colors.lightGray, colors.gray, colors.black)
        local lRows = math.max(3, panelH - 2)
        local items = state.expStock or {}
        local totP = math.max(1, math.ceil(math.max(1, #items) / lRows))
        state.expPage = math.max(1, math.min(totP, state.expPage or 1))
        if #items == 0 then
            FN.drawText(win, leftX + 2, topY + 2, state.expTickerName and "发报机物流网络暂无库存" or "未检测到 Create_StockTicker", colors.brown, colors.gray, leftW - 4)
            FN.drawText(win, leftX + 2, topY + 3, "请用有线猫连接仓储发报机后点右上【刷发报机】", colors.lightGray, colors.gray, leftW - 4)
        else
            local sI = (state.expPage - 1) * lRows + 1
            local eI = math.min(#items, sI + lRows - 1)
            for i = sI, eI do
                local it = items[i]
                local ry = topY + 1 + (i - sI)
                local isSel = (i == state.expSelIdx)
                local bg = isSel and colors.blue or colors.gray
                FN.fillRect(win, leftX + 1, ry, leftW - 2, 1, bg)
                local cStr = "x" .. tostring(it.count)
                FN.drawText(win, leftX + 2, ry, (it.isDish and "★" or "") .. it.name, isSel and colors.yellow or (it.isDish and colors.white or colors.brown), bg, leftW - #cStr - 5)
                FN.drawText(win, leftX + leftW - #cStr - 2, ry, cStr, colors.lime, bg)
                table.insert(btns, { id = "exp_sel_" .. i, x1 = leftX + 1, y1 = ry, x2 = leftX + leftW - 2, y2 = ry })
            end
        end
        local navY = topY + panelH - 1
        FN.fillRect(win, leftX, navY, leftW, 1, colors.lightGray)
        FN.drawBtn(win, btns, "exp_prev", leftX, navY, 4, "\17", state.expPage > 1 and colors.blue or colors.gray, colors.white)
        local ps = string.format("%d/%d", state.expPage, totP)
        FN.drawText(win, leftX + math.floor((leftW - #ps) / 2), navY, ps, colors.white, colors.lightGray)
        FN.drawBtn(win, btns, "exp_next", leftX + leftW - 4, navY, 4, "\16", state.expPage < totP and colors.blue or colors.gray, colors.white)

        if isWide then
            FN.fillRect(win, rightX, topY, rightW, panelH, colors.gray)
            FN.drawCardHeader(win, rightX, topY, rightW, " 外卖餐车 -> " .. curAddr, tostring(#state.expCart) .. "项", colors.yellow, colors.lime)
            FN.pxDrawCardRails(win, rightX, topY + 1, rightW, topY + panelH - 1, colors.lightGray, colors.gray, colors.black)
            local sel = items[state.expSelIdx]
            local bx, iw = rightX + 2, rightW - 4
            if sel then
                FN.drawText(win, bx, topY + 1, sel.name .. " (存" .. sel.count .. ")", colors.yellow, colors.gray, iw)
                FN.drawText(win, bx, topY + 2, "发包份数: x" .. tostring(state.expQty), colors.cyan, colors.gray, iw)
                local bw = math.max(3, math.floor((iw - 3) / 4))
                FN.pxDrawPill(win, btns, "exp_q_m16", bx, topY + 3, bw, "-16", colors.lightGray, colors.pink, colors.gray)
                FN.pxDrawPill(win, btns, "exp_q_m1",  bx + bw + 1, topY + 3, bw, "-1", colors.lightGray, colors.orange, colors.gray)
                FN.pxDrawPill(win, btns, "exp_q_p1",  bx + (bw + 1) * 2, topY + 3, bw, "+1", colors.lightGray, colors.lime, colors.gray)
                FN.pxDrawPill(win, btns, "exp_q_p16", bx + (bw + 1) * 3, topY + 3, math.max(3, iw - (bw + 1) * 3), "+16", colors.lightGray, colors.yellow, colors.gray)
                local hw = math.floor((iw - 1) / 2)
                FN.pxDrawPill(win, btns, "exp_cart_add", bx, topY + 5, hw, "+装入餐车", colors.blue, colors.yellow, colors.gray)
                FN.pxDrawPill(win, btns, "exp_send_one", bx + hw + 1, topY + 5, iw - hw - 1, "▶单点即发", colors.lime, colors.black, colors.gray)
            end
            local cy = topY + 7
            local maxCartY = topY + panelH - 3
            for ci, c in ipairs(state.expCart or {}) do
                if cy > maxCartY then break end
                FN.drawText(win, bx, cy, string.format("%d.%s x%d", ci, c.name, c.qty), colors.white, colors.gray, iw - 4)
                FN.drawBtn(win, btns, "exp_rm_" .. ci, bx + iw - 3, cy, 3, "X", colors.red, colors.white)
                cy = cy + 1
            end
            local hw = math.floor((iw - 1) / 2)
            FN.pxDrawPill(win, btns, "exp_cart_clr", bx, topY + panelH - 1, hw, "清空餐车", colors.red, colors.white, colors.gray)
            FN.pxDrawPill(win, btns, "exp_cart_send", bx + hw + 1, topY + panelH - 1, iw - hw - 1, "▶合箱发外卖", colors.orange, colors.black, colors.gray)
        end

    else
        -- 厨房日志与容量页
        local padX, cardW = 2, w - 2
        local used, tot = state.vaultUsed or 0, math.max(1, state.vaultTotal or 0)
        local pct = (state.vaultTotal or 0) > 0 and math.floor(used / tot * 100 + 0.5) or 0
        FN.fillRect(win, padX, 2, cardW, 1, colors.gray)
        FN.drawText(win, padX + 1, 2, string.format("冰箱容量: %d/%d格 (%d%%)", used, state.vaultTotal or 0, pct), colors.cyan, colors.gray)
        FN.pxDrawPill(win, btns, "clear_logs", w - 9, 2, 8, "清空日志", colors.red, colors.white, colors.gray)

        FN.fillRect(win, padX, topY, cardW, panelH, colors.gray)
        FN.drawCardHeader(win, padX, topY, cardW, " 厨房出餐 / 被动补餐 / 外卖记录", tostring(#state.kitchenLogs), colors.yellow, colors.cyan)
        FN.pxDrawCardRails(win, padX, topY + 1, cardW, topY + panelH - 2, colors.lightGray, colors.gray, colors.black)
        local lRows = math.max(3, panelH - 2)
        local logs = state.kitchenLogs or {}
        local totP = math.max(1, math.ceil(math.max(1, #logs) / lRows))
        state.logPage = math.max(1, math.min(totP, state.logPage or 1))
        local sI = (state.logPage - 1) * lRows + 1
        local eI = math.min(#logs, sI + lRows - 1)
        for i = sI, eI do
            local lg = logs[i]
            local ry = topY + 1 + (i - sI)
            local col = (lg.level == "err") and colors.red or ((lg.level == "warn") and colors.orange or colors.lime)
            FN.drawText(win, padX + 2, ry, string.format("D%d %s [%s] %s", lg.day or 1, lg.time or "", lg.tag or "", lg.msg or ""), col, colors.gray, cardW - 4)
        end
        local navY = topY + panelH - 1
        FN.fillRect(win, padX, navY, cardW, 1, colors.lightGray)
        FN.drawBtn(win, btns, "log_prev", padX, navY, 4, "\17", state.logPage > 1 and colors.blue or colors.gray, colors.white)
        local ps = string.format("%d/%d", state.logPage, totP)
        FN.drawText(win, padX + math.floor((cardW - #ps) / 2), navY, ps, colors.white, colors.lightGray)
        FN.drawBtn(win, btns, "log_next", padX + cardW - 4, navY, 4, "\16", state.logPage < totP and colors.blue or colors.gray, colors.white)
    end
end

-- ============================================================
-- 7. 工位绑定 (FN.renderHw) & 触屏菜谱编辑器 (FN.renderRecEdit)
-- ============================================================
function FN.renderHw(win, w, h, btns)
    win.setBackgroundColor(colors.black); win.setTextColor(colors.white); win.clear()
    local ek = state.hwEditKind or "pot"
    local em = STATION_META[ek] or STATION_META.pot
    FN.fillRect(win, 1, 1, w, 1, colors.gray)
    FN.drawText(win, 2, 1, "✦ 厨具工位接线与诊断 · 当前: " .. (em.fullCn or em.cn), colors.yellow, colors.gray, w - 16)
    FN.pxDrawPill(win, btns, "rescan",    w - 13, 1, 6, "重扫", colors.cyan, colors.black, colors.gray)
    FN.pxDrawPill(win, btns, "close_sub", w - 6,  1, 6, "返回", colors.blue, colors.white, colors.gray)

    local topY = 3
    FN.fillRect(win, 2, topY, w - 2, #STATION_ORDER + 1, colors.gray)
    FN.drawCardHeader(win, 2, topY, w - 2, " 点下方工位行切换绑定", nil, nil, em.bg)
    FN.pxDrawCardRails(win, 2, topY + 1, w - 2, topY + #STATION_ORDER, colors.lightGray, colors.gray, colors.black)

    if ek == "oven" and state.ovenFuel.detectable then
        FN.pxDrawPill(win, btns, "hw_refuel", w - 10, topY, 8, "一键补燃", colors.orange, colors.black, colors.gray)
    elseif ek == "skillet" or ek == "stockpot" or ek == "board" then
        local curRs = (STATIONS[ek] and STATIONS[ek].rsRelay) or ""
        local rsLbl = (curRs ~= "") and ("红:" .. curRs:sub(-7)) or "绑红石"
        local rsW = math.max(7, math.min(13, FN.utf8Width(rsLbl) + 2))
        if ek == "board" and curRs ~= "" then
            FN.pxDrawPill(win, btns, "hw_pulse", w - 10, topY, 8, "测脉冲", colors.red, colors.white, colors.gray)
            FN.pxDrawPill(win, btns, "hw_rs_cycle", w - 11 - rsW, topY, rsW, rsLbl, colors.orange, colors.black, colors.gray)
        else
            FN.pxDrawPill(win, btns, "hw_rs_cycle", w - 2 - rsW, topY, rsW, rsLbl, curRs ~= "" and colors.orange or colors.lightGray, curRs ~= "" and colors.black or colors.white, colors.gray)
        end
    end

    for idx, k in ipairs(STATION_ORDER) do
        local st, m = STATIONS[k], STATION_META[k]
        local ready, isEd = FN.isStationReady(k), (k == ek)
        local bg = isEd and colors.blue or colors.gray
        FN.fillRect(win, 3, topY + idx, w - 4, 1, bg)
        local parts = {}
        if st.input ~= "" then table.insert(parts, "投:" .. st.input) end
        if (st.containerInput or "") ~= "" then table.insert(parts, "碗:" .. st.containerInput) end
        if st.name ~= "" then table.insert(parts, "直:" .. st.name) end
        if st.output ~= "" then table.insert(parts, "出:" .. st.output) end
        if st.rsRelay and st.rsRelay ~= "" then table.insert(parts, "红:" .. st.rsRelay) end
        if k == "oven" and state.ovenFuel.detectable then
            table.insert(parts, state.ovenFuel.count <= 0 and "燃:空!" or ("燃:" .. state.ovenFuel.count))
        end
        local desc = (#parts > 0) and table.concat(parts, " ") or "未接入"
        FN.drawText(win, 4, topY + idx, string.format("%s[%s] %s", isEd and "▶ " or "  ", m.cn, desc),
            isEd and colors.yellow or (ready and colors.lime or colors.brown), bg, w - 6)
        table.insert(btns, { id = "hwsel_" .. k, x1 = 3, y1 = topY + idx, x2 = w - 2, y2 = topY + idx })
    end

    local listY = topY + #STATION_ORDER + 2
    local cardH = math.max(4, h - listY)
    local invRows = math.max(1, cardH - 2)
    local totP = math.max(1, math.ceil(math.max(1, #ALL_INVENTORIES) / invRows))
    state.hwPage = math.max(1, math.min(totP, state.hwPage or 1))
    FN.fillRect(win, 2, listY, w - 2, cardH, colors.gray)
    local tip = (ek == "pot") and " 绑定[厨锅]: 可直贴有线猫，或绑[投料][碗槽][出菜]" or (" 绑定[" .. em.cn .. "]: 点右侧 [投料][出菜][出餐]")
    FN.drawCardHeader(win, 2, listY, w - 2, tip, string.format("%d/%d", state.hwPage, totP), colors.cyan, colors.cyan)
    FN.pxDrawCardRails(win, 2, listY + 1, w - 2, listY + cardH - 2, colors.lightGray, colors.gray, colors.black)

    local curB = (state.hwBinds.stations and state.hwBinds.stations[ek]) or {}
    local sI = (state.hwPage - 1) * invRows + 1
    local eI = math.min(#ALL_INVENTORIES, sI + invRows - 1)
    for i = sI, eI do
        local inv = ALL_INVENTORIES[i]
        local ry = listY + 1 + (i - sI)
        local isIn, isCon, isOut, isSrv = (curB.input == inv.name), (curB.containerInput == inv.name), (curB.output == inv.name), (state.hwBinds.serveChest == inv.name)
        local isCookware = (FN.classifyKitchenPeripheral(inv.name, inv.pType) ~= nil)
        local showCon = (ek == "pot" and w >= 54)
        local btnZone = (not isCookware and w >= 42) and (showCon and 26 or 19) or 0
        FN.drawText(win, 4, ry, string.format("%s (%d格)", inv.name, inv.size or 0),
            (isIn or isCon or isOut or isSrv) and colors.yellow or colors.white, colors.gray, w - 6 - btnZone)
        if btnZone > 0 then
            if showCon then
                FN.pxDrawPill(win, btns, "hwin_"  .. i, w - 27, ry, 6, "投料", isIn  and colors.orange or colors.lightGray, isIn  and colors.black or colors.white, colors.gray)
                FN.pxDrawPill(win, btns, "hwcon_" .. i, w - 20, ry, 6, "碗槽", isCon and colors.yellow or colors.lightGray, isCon and colors.black or colors.white, colors.gray)
                FN.pxDrawPill(win, btns, "hwout_" .. i, w - 13, ry, 6, "出菜", isOut and colors.cyan   or colors.lightGray, isOut and colors.black or colors.white, colors.gray)
                FN.pxDrawPill(win, btns, "hwsrv_" .. i, w - 6,  ry, 5, "出餐", isSrv and colors.lime   or colors.lightGray, isSrv and colors.black or colors.white, colors.gray)
            else
                FN.pxDrawPill(win, btns, "hwin_"  .. i, w - 20, ry, 6, "投料", isIn  and colors.orange or colors.lightGray, isIn  and colors.black or colors.white, colors.gray)
                FN.pxDrawPill(win, btns, "hwout_" .. i, w - 13, ry, 6, "出菜", isOut and colors.cyan   or colors.lightGray, isOut and colors.black or colors.white, colors.gray)
                FN.pxDrawPill(win, btns, "hwsrv_" .. i, w - 6,  ry, 5, "出餐", isSrv and colors.lime   or colors.lightGray, isSrv and colors.black or colors.white, colors.gray)
            end
        end
    end
    local navY = listY + cardH - 1
    FN.fillRect(win, 2, navY, w - 2, 1, colors.lightGray)
    FN.drawBtn(win, btns, "hw_prev", 2, navY, 4, "\17", state.hwPage > 1 and colors.blue or colors.gray, colors.white)
    local ps = string.format("%d/%d (%d)", state.hwPage, totP, #ALL_INVENTORIES)
    FN.drawText(win, math.floor((w - #ps) / 2), navY, ps, colors.white, colors.lightGray)
    FN.drawBtn(win, btns, "hw_next", w - 4, navY, 4, "\16", state.hwPage < totP and colors.blue or colors.gray, colors.white)
end

function FN.renderRecEdit(win, w, h, btns)
    win.setBackgroundColor(colors.black); win.setTextColor(colors.white); win.clear()
    local ed = state.ed
    local topY, panelH = 3, math.max(10, h - 3)
    FN.fillRect(win, 1, 1, w, 1, colors.gray)
    FN.drawText(win, 2, 1, ed.origName and ("✎ 编辑菜谱: " .. ed.origName) or "✎ 新建菜谱 / 扫锅录谱", colors.yellow, colors.gray, w - 22)
    if ed.isCustom and ed.origName then
        FN.pxDrawPill(win, btns, "ed_del", w - 14, 1, 6, "删除", colors.red, colors.white, colors.gray)
    end
    FN.pxDrawPill(win, btns, "close_sub", w - 7, 1, 6, "返回", colors.blue, colors.white, colors.gray)

    FN.fillRect(win, 2, topY, w - 2, panelH, colors.gray)
    FN.pxDrawCardRails(win, 2, topY, w - 2, topY + panelH - 1, colors.lightGray, colors.gray, colors.black)

    if ed.pickMode then
        local pTitle = (ed.pickMode == "output") and "点选成品物品" or ((ed.pickMode == "container") and "点选容器" or "点选添加食材")
        FN.drawText(win, 4, topY, pTitle, colors.yellow, colors.gray, w - 16)
        FN.pxDrawPill(win, btns, "ed_pclose", w - 10, topY, 8, "返回编辑", colors.blue, colors.yellow, colors.gray)
        FN.drawText(win, 4, topY + 1, ed.pickSearch ~= "" and (ed.pickSearch .. "_") or "点下方字母或打字筛选...",
            ed.pickSearch ~= "" and colors.white or colors.brown, colors.black, w - 10)
        FN.drawBtn(win, btns, "ed_pclr", w - 5, topY + 1, 3, "X", colors.red, colors.white)
        FN.drawTouchKb(win, btns, 3, topY + 2, w - 4, "ed_pkb_ch_", "ed_pkb_bs", "ed_pclr", "ed_pclose")

        local pList = FN.getEditorPickerList()
        local pY, pRows = topY + 4, math.max(2, panelH - 6)
        local pTot = math.max(1, math.ceil(math.max(1, #pList) / pRows))
        ed.pickPage = math.max(1, math.min(pTot, ed.pickPage or 1))
        local sI = (ed.pickPage - 1) * pRows + 1
        local eI = math.min(#pList, sI + pRows - 1)
        for idx = sI, eI do
            local it = pList[idx]
            local ry = pY + (idx - sI)
            local bg = (idx % 2 == 0) and colors.lightGray or colors.gray
            FN.fillRect(win, 3, ry, w - 4, 1, bg)
            local cStr = (it.count > 0) and ("x" .. it.count) or ""
            FN.drawText(win, 4, ry, it.name .. " (" .. (it.id:match(":(.+)$") or it.id) .. ")", it.count > 0 and colors.white or colors.brown, bg, w - #cStr - 8)
            if #cStr > 0 then FN.drawText(win, w - #cStr - 3, ry, cStr, colors.lime, bg) end
            table.insert(btns, { id = "ed_ppick_" .. idx, x1 = 3, y1 = ry, x2 = w - 3, y2 = ry, itemId = it.id })
        end
        local navY = topY + panelH - 1
        FN.drawBtn(win, btns, "ed_pprev", 3, navY, 4, "\17", ed.pickPage > 1 and colors.blue or colors.lightGray, colors.white)
        local ps = string.format("%d/%d", ed.pickPage, pTot)
        FN.drawText(win, math.floor((w - #ps) / 2), navY, ps, colors.white, colors.gray)
        FN.drawBtn(win, btns, "ed_pnext", w - 6, navY, 4, "\16", ed.pickPage < pTot and colors.blue or colors.lightGray, colors.white)
    else
        local kx = 4
        for _, k in ipairs(STATION_ORDER) do
            local m = STATION_META[k]
            local kw = FN.utf8Width(m.cn) + 2
            if kx + kw <= w - 14 then
                FN.pxDrawPill(win, btns, "ed_kind_" .. k, kx, topY + 1, kw, m.cn, ed.kind == k and colors.orange or colors.lightGray, ed.kind == k and colors.black or colors.white, colors.gray)
                kx = kx + kw + 1
            end
        end
        FN.pxDrawPill(win, btns, "ed_scan", w - 13, topY + 1, 11, "扫锅录谱", colors.cyan, colors.black, colors.gray)

        local function drawFld(fid, y, lbl, val, pickId, pickLbl)
            local act = (ed.editField == fid)
            local pW = pickId and 8 or 0
            FN.drawText(win, 4, y, lbl, colors.brown, colors.gray, 7)
            local disp = ((fid == "output" or fid == "container") and val ~= "") and (FN.itemLabel(val) .. " (" .. (val:match(":(.+)$") or val) .. ")") or val
            FN.drawBtn(win, btns, "ed_fld_" .. fid, 11, y, math.max(10, w - 14 - pW),
                (disp ~= "" and disp or "(点右侧选或打字)") .. (act and "_" or ""), act and colors.blue or colors.black, act and colors.yellow or colors.white)
            if pickId then FN.pxDrawPill(win, btns, pickId, w - 10, y, 8, pickLbl, colors.blue, colors.yellow, colors.gray) end
        end
        drawFld("name",      topY + 3, "菜名:", ed.name,      nil, nil)
        drawFld("output",    topY + 4, "成品:", ed.output,    "ed_pick_output",    "选成品")
        drawFld("container", topY + 5, "容器:", ed.container, "ed_pick_container", "选容器")

        FN.drawText(win, 4, topY + 7, string.format("所需食材 (%d种):", #ed.inputs), colors.yellow, colors.gray)
        FN.pxDrawPill(win, btns, "ed_pick_input", w - 12, topY + 7, 10, "+加食材", colors.lime, colors.black, colors.gray)
        for i = 1, math.min(#ed.inputs, math.max(1, panelH - 10)) do
            local inp = ed.inputs[i]
            local ry = topY + 7 + i
            FN.drawText(win, 5, ry, string.format("%d. %s  x%d", i, FN.itemLabel(inp[1]), inp[2] or 1), colors.white, colors.gray, w - 22)
            FN.pxDrawPill(win, btns, "edin_m_" .. i, w - 15, ry, 4, "-", colors.lightGray, colors.orange, colors.gray)
            FN.pxDrawPill(win, btns, "edin_p_" .. i, w - 10, ry, 4, "+", colors.lightGray, colors.lime, colors.gray)
            FN.pxDrawPill(win, btns, "edin_d_" .. i, w - 5,  ry, 3, "X", colors.red, colors.white, colors.gray)
        end
        FN.pxDrawPill(win, btns, "ed_save", 4, topY + panelH - 1, math.max(12, w - 7), "保存菜谱生效", colors.lime, colors.black, colors.gray)
    end
end

-- ============================================================
-- 8. 换料弹窗、全屏运行大盘 & 后台停靠栏
-- ============================================================
function FN.renderSwapModal(win, w, h, btns)
    local sm = state.swapModal
    if not sm then return end
    for i = #btns, 1, -1 do btns[i] = nil end
    local mw = math.min(w - 2, math.max(36, w - 4))
    local mh = math.min(h - 3, math.max(10, h - 4))
    local mx, my = math.floor((w - mw) / 2) + 1, 2
    FN.fillRect(win, mx, my, mw, mh, colors.gray)
    FN.fillRect(win, mx, my, mw, 1, colors.blue)
    FN.drawText(win, mx + 1, my, "换料: " .. FN.itemLabel(sm.origId), colors.yellow, colors.blue, mw - 20)
    FN.drawBtn(win, btns, "sm_mode",  mx + mw - 18, my, 7, sm.globalMode and "全局" or "仅本菜", sm.globalMode and colors.lime or colors.orange, colors.black)
    FN.drawBtn(win, btns, "sm_reset", mx + mw - 10, my, 6, "默认", colors.lightGray, colors.white)
    FN.drawBtn(win, btns, "sm_close", mx + mw - 3,  my, 3, "X", colors.red, colors.white)

    local listY, listH = my + 2, math.max(3, mh - 4)
    local list = sm.list or {}
    local totP = math.max(1, math.ceil(math.max(1, #list) / listH))
    sm.page = math.max(1, math.min(sm.page or 1, totP))
    local sI = (sm.page - 1) * listH + 1
    local eI = math.min(#list, sI + listH - 1)
    for idx = sI, eI do
        local it = list[idx]
        local ry = listY + (idx - sI)
        local bg = (idx % 2 == 0) and colors.lightGray or colors.gray
        FN.fillRect(win, mx + 1, ry, mw - 2, 1, bg)
        local cStr = "x" .. tostring(it.count or 0)
        FN.drawText(win, mx + 2, ry, (it.isTag and "★ " or "  ") .. it.name .. " (" .. (it.id:match(":(.+)$") or it.id) .. ")", it.count > 0 and colors.white or colors.brown, bg, mw - #cStr - 6)
        FN.drawText(win, mx + mw - #cStr - 2, ry, cStr, it.count > 0 and colors.lime or colors.brown, bg)
        table.insert(btns, { id = "sm_pick_" .. idx, x1 = mx + 1, y1 = ry, x2 = mx + mw - 2, y2 = ry })
    end
    local navY = my + mh - 1
    FN.fillRect(win, mx, navY, mw, 1, colors.lightGray)
    FN.drawBtn(win, btns, "sm_prev", mx + 1, navY, 4, "\17", sm.page > 1 and colors.blue or colors.gray, colors.white)
    local ps = string.format("%d/%d", sm.page, totP)
    FN.drawText(win, mx + math.floor((mw - #ps) / 2), navY, ps, colors.white, colors.lightGray)
    FN.drawBtn(win, btns, "sm_next", mx + mw - 5, navY, 4, "\16", sm.page < totP and colors.blue or colors.gray, colors.white)
end

function FN.renderRun(win, w, h, btns)
    win.setBackgroundColor(colors.black); win.setTextColor(colors.white); win.clear()
    state.spinFrame = (state.spinFrame % #SPINNERS) + 1
    local spin = state.stopReq and "!" or SPINNERS[state.spinFrame]
    local hdrBg = state.stopReq and colors.orange or (state.autoActive and colors.blue or colors.lime)
    local hdrFg = (hdrBg == colors.blue) and colors.yellow or colors.black
    FN.fillRect(win, 1, 1, w, 1, hdrBg)
    local tag = state.autoActive and "[被动] " or (state.cartActive and string.format("[%d/%d] ", state.cartOrderIdx, state.cartOrderTot) or "")
    local elStr = FN.formatDuration(os.clock() - (state.runStartTime or os.clock())) .. " "
    local minX = w - #elStr - 11
    FN.drawText(win, 2, 1, string.format("%s %s%s", spin, tag, FN.cleanDishName(state.mainTask)), hdrFg, hdrBg, math.max(8, minX - 3))
    if minX > 12 then FN.pxDrawPill(win, btns, "run_minimize", minX, 1, 10, "收起后台", colors.black, colors.white, hdrBg) end
    FN.drawText(win, w - #elStr + 1, 1, elStr, hdrFg, hdrBg)

    local ratio = (state.runGoal > 0) and math.min(1, state.runCount / state.runGoal) or 0
    local pctStr = (state.runGoal > 0) and (math.floor(ratio * 100 + 0.5) .. "%") or tostring(state.runCount)
    FN.fillRect(win, 2, 3, w - 2, 6, colors.gray)
    FN.pxDrawCardRails(win, 2, 3, w - 2, 8, colors.lightGray, colors.gray, colors.black)
    FN.pxDrawBigDigits(win, 4, 4, pctStr, colors.yellow, colors.gray)
    FN.drawText(win, 18, 4, "当前工序: " .. tostring(state.subTask or ""), colors.white, colors.gray, w - 20)
    FN.drawText(win, 18, 5, "灶台状态: " .. tostring(state.cookStatus or ""), colors.cyan, colors.gray, w - 20)
    FN.drawText(win, 18, 6, string.format("完成进度: %d / %s   待做队列: %d 道", state.runCount, state.runGoal > 0 and tostring(state.runGoal) or "无限", #state.cart), colors.lime, colors.gray, w - 20)
    FN.pxDrawSubBar(win, 4, 8, w - 6, ratio, colors.lime, colors.lightGray, colors.gray, false)

    local logTop, logH = 10, math.max(3, h - 12)
    FN.fillRect(win, 2, logTop, w - 2, logH, colors.gray)
    FN.drawCardHeader(win, 2, logTop, w - 2, " 实时后厨流水", nil, nil, colors.cyan)
    FN.pxDrawCardRails(win, 2, logTop + 1, w - 2, logTop + logH - 1, colors.lightGray, colors.gray, colors.black)
    for i = 1, math.min(#state.runLogs, logH - 1) do
        FN.drawText(win, 4, logTop + i, state.runLogs[i], i == 1 and colors.white or colors.brown, colors.gray, w - 6)
    end
    FN.pxDrawPill(win, btns, "stop_cook", 2, h, w - 2, "■ 紧急停火并回收食材", colors.red, colors.white, colors.black)
end

function FN.renderRunDock(win, w, h, btns)
    if not win or h < 3 then return end
    for i = #btns, 1, -1 do
        local b = btns[i]
        if b and b.y1 and b.y2 then
            if b.y1 >= h then table.remove(btns, i) elseif b.y2 >= h then b.y2 = h - 1 end
        end
    end
    local bg = state.stopReq and colors.orange or (state.autoActive and colors.blue or colors.green)
    local fg = (bg == colors.orange) and colors.black or colors.white
    FN.fillRect(win, 1, h, w, 1, bg)
    local prog = (state.runGoal > 0) and string.format("%d/%d", state.runCount, state.runGoal) or tostring(state.runCount)
    local qTag = (#state.cart > 0) and (" [待:" .. #state.cart .. "]") or ""
    local txt = string.format("⚙ %s (%s) %s%s", FN.cleanDishName(state.mainTask), prog, tostring(state.cookStatus or ""), qTag)
    FN.drawText(win, 2, h, txt, fg, bg, w - 16)
    FN.pxDrawPill(win, btns, "run_expand", w - 14, h, 6, "详情", colors.black, colors.yellow, bg)
    FN.pxDrawPill(win, btns, "stop_cook",  w - 7,  h, 7, "■停火", colors.red, colors.white, bg)
end

-- ============================================================
-- 9. 统一双缓冲主调度 (FN.drawUI)
-- ============================================================
local function renderActive(win, w, h, btns)
    local m = state.mode
    if m == "run" then
        if state.runDockMode then
            local sub = state.runSubMode or "menu"
            if sub == "cart" then FN.renderCart(win, w, h, btns)
            elseif sub == "auto" then FN.renderAuto(win, w, h, btns)
            elseif sub == "bom" then FN.renderBom(win, w, h, btns)
            elseif sub == "vault" then FN.renderVault(win, w, h, btns)
            elseif sub == "hw" then FN.renderHw(win, w, h, btns)
            elseif sub == "recedit" then FN.renderRecEdit(win, w, h, btns)
            else FN.renderMenu(win, w, h, btns) end
            if state.swapModal then FN.renderSwapModal(win, w, h, btns) end
            FN.renderRunDock(win, w, h, btns)
            return
        else
            FN.renderRun(win, w, h, btns)
            return
        end
    elseif m == "cart" then FN.renderCart(win, w, h, btns)
    elseif m == "auto" then FN.renderAuto(win, w, h, btns)
    elseif m == "bom" then FN.renderBom(win, w, h, btns)
    elseif m == "vault" then FN.renderVault(win, w, h, btns)
    elseif m == "hw" then FN.renderHw(win, w, h, btns)
    elseif m == "recedit" then FN.renderRecEdit(win, w, h, btns)
    else FN.renderMenu(win, w, h, btns) end

    if state.swapModal then FN.renderSwapModal(win, w, h, btns) end

    if state.toast ~= "" and os.clock() < state.toastUntil then
        local tBg = (state.toastLevel == "err") and colors.red or ((state.toastLevel == "warn") and colors.orange or colors.green)
        local tFg = (state.toastLevel == "warn") and colors.black or colors.white
        FN.fillRect(win, 1, h, w, 1, tBg)
        FN.drawText(win, 2, h, state.toast, tFg, tBg, w - 2)
    end
end

local function renderTo(key, dev, btnsKey)
    if not dev then return end
    local parent = (dev == term and term.current) and term.current() or dev
    local w, h = parent.getSize()
    local b = buffers[key]
    if not b or b.w ~= w or b.h ~= h or b.parent ~= parent then
        b = { win = window.create(parent, 1, 1, w, h, false), w = w, h = h, parent = parent }
        FN.applyPaletteTo(b.win)
        buffers[key] = b
    end
    state[btnsKey] = {}
    b.win.setVisible(false)
    renderActive(b.win, w, h, state[btnsKey])
    b.win.setVisible(true)
end

function FN.drawUI()
    renderTo("term", term, "termBtns")
    if monitor then renderTo("monitor", monitor, "monBtns") end
end
