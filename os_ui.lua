local function translateStatusCn(st)
if st == "Ready" then return "待机就绪" end
if st == "Target Reached!" then return "已达目标库存" end
if st == "Cart Completed!" then return "购物车全部完成" end
if st == "Storage Full!" then return "仓库已满!" end
if st == "Output Chest Full!" then return "出货箱已满!" end
if st == "Cleaning stations..." then return "清理工位中" end
if st == "Stopping after step..." then return "正在停机..." end
if st == "Cancelling & evacuating..." then return "正在取消并吸出物品..." end
if st == "Evacuating stations..." then return "正在吸出工位残留..." end
if st:sub(1, 5) == "Need:" then return "缺料: " .. st:sub(7) end
if st == "Processing..." or st == "Deploying..." or st == "Sequencing..." then return "正在加工" end
if st == "Crafting 5x5..." then return "5x5动力合成中" end
if st == "Loading Basin..." or st == "Waiting Basin..." then return "工作盆加工中" end
if st:sub(1, 7) == "Feeding" then return "机器投料中" end
if st == "Pushing Fluid..." or st == "Spouting..." then return "正在注液" end
if st:find("Burner") then return "烈焰人加热中" end
return st
end
function FN.updateFlapDisplay()
if role ~= "host" or not CONFIG.ENABLE_FLAP_DISPLAY or not flapDisplay then return end
local lines = {}
if uiState.mode ~= "run" then
local selRec = RECIPES[uiState.selectedIdx]
local selCn = selRec and getCnName(selRec.name) or "无"
local orders = #uiState.cart
lines[1] = "== 万能自动加工中心 =="
lines[2] = orders > 0 and string.format("购物车: %d 项待产", orders)
or (uiState.autoEnabled and string.format("被动补货: 监控 %d 项", #uiState.autoRules) or "状态: 待机就绪")
lines[3] = "已选: " .. selCn
lines[4] = string.format("出货:%s 仓:%d", (uiState.outputDest == "chest" and FN.hasOutputChest()) and "指定箱" or "主仓库", #STORAGES)
else
local tgtStr = uiState.runGoal == 0 and "无限" or tostring(uiState.runGoal)
local prefix = uiState.autoActive and "[被动]"
or (uiState.cartActive and string.format("[%d/%d]", uiState.cartOrderIdx, uiState.cartOrderTot) or "生产:")
lines[1] = prefix .. " " .. getCnName(uiState.mainTask)
lines[2] = "状态: " .. translateStatusCn(uiState.status)
lines[3] = string.format("%s: %d / %s", uiState.runCountMode == "crafted" and "进度" or "库存", uiState.runCount, tgtStr)
lines[4] = string.format("完成:%d  去向:%s", uiState.success, (not uiState.autoActive and uiState.outputDest == "chest" and FN.hasOutputChest()) and "指定箱" or "主仓库")
end
for i = 1, 4 do
if lastFlapLines[i] ~= lines[i] then
lastFlapLines[i] = lines[i]
pcall(function()
if flapDisplay.writeLine then
flapDisplay.writeLine(i, lines[i])
elseif flapDisplay.setLine then
flapDisplay.setLine(i, lines[i])
end
end)
end
end
end
function FN.configureOneMonitor(m)
if not m then return end
pcall(function()
m.setTextScale(1)
local w, h = m.getSize()
if w < 48 or h < 18 then
m.setTextScale(0.5)
end
end)
FN.applyPalette(m)
end
function FN.configureMonitor()
FN.configureOneMonitor(monitor)
FN.configureOneMonitor(vaultMonitor)
end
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
[":"] = { "0", "0", "1", "0", "1", "0", "0" },
["%"] = { "101", "001", "001", "010", "100", "100", "101" },
}
local function pxDrawSubBar(win, x, y, w, ratio, fillCol, trackCol, bgCol, showThumb)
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
local mask = 0
if tL then mask = mask + 1 + 4 end
if tR then mask = mask + 2 + 8 end
chArr[c] = string.char(128 + mask)
fgArr[c] = bWht
bgArr[c] = bBg
else
local fL = (pxL <= fillPx)
local fR = (pxR <= fillPx)
if fL and fR then
chArr[c] = "\140"
fgArr[c] = bFill
bgArr[c] = bBg
elseif (not fL) and (not fR) then
chArr[c] = "\140"
fgArr[c] = bTrk
bgArr[c] = bBg
else
chArr[c] = "\132"
fgArr[c] = bFill
bgArr[c] = bBg
end
end
end
win.setCursorPos(x, y)
win.blit(table.concat(chArr), table.concat(fgArr), table.concat(bgArr))
end
local function pxDrawFluidTube(win, x, y, w, h, pct, hasAmount, fillCol, emptyCol)
if w <= 0 or h <= 0 then return end
local totalSub = h * 3
local fillSub = math.floor((math.max(0, math.min(100, pct or 0)) / 100) * totalSub + 0.5)
if hasAmount and fillSub == 0 then fillSub = 1 end
local bFill = PX_BLIT[fillCol or colors.cyan] or "9"
local bEmpty = PX_BLIT[emptyCol or colors.black] or "f"
local blankRow = string.rep(" ", w)
local fgEmpty = string.rep(bEmpty, w)
local bgFill = string.rep(bFill, w)
local bgEmpty = string.rep(bEmpty, w)
local ch1of3 = string.rep("\143", w)
local ch2of3 = string.rep("\131", w)
for row = 0, h - 1 do
local fromBot = h - row
local rowTopSub = fromBot * 3
local rowBotSub = rowTopSub - 2
win.setCursorPos(x, y + row)
if fillSub >= rowTopSub then
win.blit(blankRow, bgFill, bgFill)
elseif fillSub < rowBotSub then
win.blit(blankRow, bgEmpty, bgEmpty)
else
local rem = fillSub - rowBotSub + 1
if rem == 1 then
win.blit(ch1of3, fgEmpty, bgFill)
else
win.blit(ch2of3, fgEmpty, bgFill)
end
end
end
end
local function pxDrawRoundFrame(win, x, y, w, h, bdrCol, bgCol)
if w < 3 or h < 2 then return end
local bBdr = PX_BLIT[bdrCol or colors.lightGray] or "8"
local bBg = PX_BLIT[bgCol or colors.black] or "f"
local midW = w - 2
local topCh = "\130" .. string.rep("\131", midW) .. "\129"
local topFg = string.rep(bBdr, w)
local topBg = string.rep(bBg, w)
win.setCursorPos(x, y)
win.blit(topCh, topFg, topBg)
win.setCursorPos(x, y + h - 1)
win.blit(topCh, topFg, topBg)
for r = y + 1, y + h - 2 do
win.setCursorPos(x, r)
win.blit("\149", bBdr, bBg)
win.setCursorPos(x + w - 1, r)
win.blit("\149", bBdr, bBg)
end
end
local function pxMeasureBigDigits(str)
str = tostring(str or "")
local cols = 0
for i = 1, #str do
local g = PX_BIG_DIGITS[str:sub(i, i)]
cols = cols + ((g and #g[1] == 1) and 1 or 2)
end
return cols
end
local function pxDrawBigDigits(win, xCol, yRow, str, fgCol, bgCol)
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
local colFg = (ch == ":") and (PX_BLIT[colors.cyan] or "9") or bFg
for cr = 0, 2 do
local cStr, fStr, gStr = {}, {}, {}
for cc = 0, cellW - 1 do
local mask = 0
for dy = 0, 2 do
local gr = cr * 3 + dy + 1
local rowStr = g[gr]
if rowStr then
for dx = 0, 1 do
local gc = cc * 2 + dx + 1
if gc <= gw and rowStr:sub(gc, gc) == "1" then
local bit = (dy == 0 and (dx == 0 and 1 or 2))
or (dy == 1 and (dx == 0 and 4 or 8))
or (dx == 0 and 16 or 0)
mask = mask + bit
end
end
end
end
cStr[cc + 1] = (mask == 0) and " " or string.char(128 + mask)
fStr[cc + 1] = colFg
gStr[cc + 1] = bBg
end
win.setCursorPos(curCol, yRow + cr)
win.blit(table.concat(cStr), table.concat(fStr), table.concat(gStr))
end
curCol = curCol + cellW
end
end
end
local function pxDrawPill(win, btns, id, x, y, w, label, bg, fg, outerBg)
if w <= 0 then return end
local obg = outerBg or colors.black
local bBg = PX_BLIT[bg or colors.lightGray] or "8"
local bOut = PX_BLIT[obg] or "f"
if w >= 3 then
if w > 2 then
FN.fillRect(win, x + 1, y, w - 2, 1, bg)
end
win.setCursorPos(x, y)
win.blit("\149", bOut, bBg)
win.setCursorPos(x + w - 1, y)
win.blit("\149", bBg, bOut)
else
FN.fillRect(win, x, y, w, 1, bg)
end
local cleanLbl = tostring(label or ""):match("^%s*(.-)%s*$")
local innerMax = (w >= 4) and (w - 2) or w
local clipped = utf8Truncate(cleanLbl, innerMax)
local visW = utf8Width(clipped)
local leftPad = math.floor(math.max(0, w - visW) / 2)
win.setCursorPos(x + leftPad, y)
win.setBackgroundColor(bg)
win.setTextColor(fg)
win.write(clipped)
if btns and id then
table.insert(btns, { id = id, x1 = x, y1 = y, x2 = x + w - 1, y2 = y })
end
end
local function pxDrawCardRails(win, x, yStart, w, yEnd, bdrCol, fillCol, outerCol)
if w < 3 or yEnd < yStart then return end
local bBdr = PX_BLIT[bdrCol or colors.lightGray] or "8"
local bFill = PX_BLIT[fillCol or colors.gray] or "7"
local bOut = PX_BLIT[outerCol or colors.black] or "f"
for r = yStart, yEnd do
win.setCursorPos(x, r)
win.blit("\149", bBdr, bFill)
win.setCursorPos(x + w - 1, r)
win.blit("\149", bBdr, bOut)
end
end
function FN.fillRect(win, x, y, w, h, bg)
if w <= 0 or h <= 0 then return end
win.setBackgroundColor(bg)
local blank = string.rep(" ", w)
for row = y, y + h - 1 do
win.setCursorPos(x, row)
win.write(blank)
end
end
function drawText(win, x, y, txt, fg, bg, maxW)
if maxW and maxW <= 0 then return end
win.setCursorPos(x, y)
if bg then win.setBackgroundColor(bg) end
if fg then win.setTextColor(fg) end
local s = maxW and utf8Truncate(txt, maxW) or tostring(txt or "")
win.write(s)
end
local function drawButton(win, btns, id, x, y, w, label, bg, fg, h)
h = h or 1
if w <= 0 or h <= 0 then return end
FN.fillRect(win, x, y, w, h, bg)
local textY = y + math.floor((h - 1) / 2)
local clipped = utf8Truncate(label, w)
local visW = utf8Width(clipped)
local leftPad = math.floor(math.max(0, w - visW) / 2)
win.setCursorPos(x + leftPad, textY)
win.setBackgroundColor(bg)
win.setTextColor(fg)
win.write(clipped)
if btns and id then
table.insert(btns, { id = id, x1 = x, y1 = y, x2 = x + w - 1, y2 = y + h - 1 })
end
end
local cachedModCntKey, cachedModCntVal = nil, nil
function FN.getRecipeModCounts()
local cKey = tostring(#RECIPES) .. "|" .. tostring(uiState._recViewVer or 0) .. "|"
.. tostring(uiState.onlyCraftable == true) .. "|" .. tostring(uiState.craftableCacheVer or 0)
if cachedModCntKey == cKey and cachedModCntVal then
return cachedModCntVal
end
local counts = {}
for _, rec in ipairs(RECIPES) do
if FN.isRecipeVisible(rec) then
local m = FN.getRecipeMod(rec)
counts[m] = (counts[m] or 0) + 1
end
end
cachedModCntKey = cKey
cachedModCntVal = counts
return counts
end
function FN.getVaultModCounts()
local counts = {}
for _, it in ipairs(uiState.vaultItems or {}) do
local m = tostring(it.id or ""):match("^([^:]+):") or "minecraft"
counts[m] = (counts[m] or 0) + 1
end
return counts
end
function FN.drawSlidingModBar(win, btns, modList, activeMod, xStart, xEnd, y, opts)
if not modList or #modList == 0 then return end
local items = {}
local actIdx = 1
local totalW = 0
for i, mid in ipairs(modList) do
local lbl = opts.labelFn(mid)
local w = utf8Width(lbl) + (opts.pad and 2 or 0)
items[i] = { mid = mid, lbl = lbl, w = w }
if mid == activeMod then actIdx = i end
totalW = totalW + w + ((i > 1) and 1 or 0)
end
local availW = xEnd - xStart + 1
if totalW <= availW and not opts.pickerOpen then
local cx = xStart
for _, it in ipairs(items) do
local isAct = (it.mid == activeMod)
local txt = opts.pad and (" " .. it.lbl .. " ") or it.lbl
drawButton(win, btns, opts.btnPrefix .. it.mid, cx, y, it.w, txt, opts.bgFn(it.mid, isAct), opts.fgFn(it.mid, isAct))
cx = cx + it.w + 1
end
return
end
if opts.pickerId then
local quickSet = {}
local quickList = opts.quickIds or {}
for _, qid in ipairs(quickList) do quickSet[qid] = true end
local realMods = {}
local actRealIdx = 0
for _, mid in ipairs(modList) do
if not quickSet[mid] then
table.insert(realMods, mid)
if mid == activeMod then actRealIdx = #realMods end
end
end
local cx = xStart
local reserveMin = 12
for _, qid in ipairs(quickList) do
local found = false
for _, mid in ipairs(modList) do if mid == qid then found = true break end end
if found then
local qlbl = opts.labelFn(qid)
local qw = utf8Width(qlbl) + (opts.pad and 2 or 0)
if cx + qw + reserveMin <= xEnd + 1 then
local isAct = (activeMod == qid) and (not opts.pickerOpen)
local txt = opts.pad and (" " .. qlbl .. " ") or qlbl
drawButton(win, btns, opts.btnPrefix .. qid, cx, y, qw, txt, opts.bgFn(qid, isAct), opts.fgFn(qid, isAct))
cx = cx + qw + 1
end
end
end
local remW = xEnd - cx + 1
if remW >= 8 then
local showArrows = (remW >= 14) and (#realMods > 1)
local pickX = cx
local pickW = remW
if showArrows then
drawButton(win, btns, opts.prevId, cx, y, 2, "\17", colors.blue, colors.white)
drawButton(win, btns, opts.nextId, xEnd - 1, y, 2, "\16", colors.blue, colors.white)
pickX = cx + 3
pickW = remW - 6
end
local pickBg, pickFg, pickTxt
if opts.pickerOpen then
pickBg = colors.orange
pickFg = colors.black
pickTxt = (pickW >= 12) and tr("^ Close Mods", "▲ 收起模组") or tr("^ Close", "▲收起")
elseif actRealIdx > 0 then
pickBg = opts.bgFn(activeMod, true)
pickFg = opts.fgFn(activeMod, true)
local mLbl = opts.labelFn(activeMod)
local idxTag = string.format("(%d/%d)", actRealIdx, #realMods)
local prefix = ico("v ", "▾ ")
if utf8Width(prefix .. mLbl .. " " .. idxTag) <= pickW then
pickTxt = prefix .. mLbl .. " " .. idxTag
else
pickTxt = prefix .. mLbl
end
else
pickBg = colors.blue
pickFg = colors.white
pickTxt = (pickW >= 13)
and string.format("%s%s(%d)", ico("v ", "▾ "), tr("Mods", "选模组"), #realMods)
or string.format("%s%d", ico("v", "▾"), #realMods)
end
drawButton(win, btns, opts.pickerId, pickX, y, pickW, pickTxt, pickBg, pickFg)
end
return
end
local rx = xEnd - 3
local function calcEnd(sIdx)
local cx = (sIdx > 1) and (xStart + 3) or xStart
local lastI = sIdx - 1
for i = sIdx, #items do
if cx + items[i].w - 1 <= rx then
cx = cx + items[i].w + 1
lastI = i
else
break
end
end
if lastI < sIdx then lastI = sIdx end
return lastI
end
local startIdx = 1
while startIdx < actIdx do
local endI = calcEnd(startIdx)
if actIdx <= endI then break end
startIdx = startIdx + 1
end
local endIdx = calcEnd(startIdx)
if startIdx > 1 then
drawButton(win, btns, opts.prevId, xStart, y, 2, "\17", colors.blue, colors.white)
end
local cx = (startIdx > 1) and (xStart + 3) or xStart
for i = startIdx, endIdx do
local it = items[i]
local isAct = (it.mid == activeMod)
local drawW = math.min(it.w, math.max(2, rx - cx + 1))
local txt = opts.pad and (" " .. it.lbl .. " ") or it.lbl
drawButton(win, btns, opts.btnPrefix .. it.mid, cx, y, drawW, txt, opts.bgFn(it.mid, isAct), opts.fgFn(it.mid, isAct))
cx = cx + drawW + 1
end
drawButton(win, btns, opts.nextId, xEnd - 1, y, 2, "\16", colors.blue, colors.white)
end
function FN.drawModPickerGrid(win, btns, modList, activeMod, x, y, w, rows, curPage, opts)
local quickSet = {}
for _, qid in ipairs(opts.quickIds or {}) do quickSet[qid] = true end
local q = tostring(opts.searchQuery or ""):lower()
local countMap = opts.countMap or {}
local realMods = {}
for _, mid in ipairs(modList or {}) do
if not quickSet[mid] then
local lbl = opts.labelFn(mid)
local ok = true
if q ~= "" then
ok = mid:lower():find(q, 1, true) ~= nil
or lbl:lower():find(q, 1, true) ~= nil
or (FN.toPinyinInitials and FN.toPinyinInitials(lbl):find(q, 1, true) ~= nil)
end
if ok then
table.insert(realMods, { mid = mid, lbl = lbl, cnt = countMap[mid] or 0 })
end
end
end
table.sort(realMods, function(a, b)
if a.mid == "create" then return true end
if b.mid == "create" then return false end
if a.mid == "minecraft" then return true end
if b.mid == "minecraft" then return false end
if a.cnt ~= b.cnt then return a.cnt > b.cnt end
return a.mid < b.mid
end)
local cols = (w >= 28) and 2 or 1
local perPage = math.max(1, rows * cols)
local totalPages = math.max(1, math.ceil(math.max(1, #realMods) / perPage))
local page = math.max(1, math.min(totalPages, curPage or 1))
local startIdx = (page - 1) * perPage + 1
local endIdx = math.min(#realMods, startIdx + perPage - 1)
if #realMods == 0 then
drawText(win, x + 1, y + 1, tr("No matching mods", "未找到匹配模组"), colors.brown, colors.gray, w - 2)
return 1, 0
end
local colW = (cols == 2) and math.floor((w - 1) / 2) or w
for idx = startIdx, endIdx do
local rel = idx - startIdx
local r = math.floor(rel / cols)
local c = rel % cols
local item = realMods[idx]
local cellX = x + c * (colW + 1)
local cellY = y + r
local cellW = (c == cols - 1) and (x + w - cellX) or colW
local isAct = (item.mid == activeMod)
local bg = isAct and (opts.activeBg or colors.lime) or colors.lightGray
local fg = isAct and (opts.activeFg or colors.black) or colors.white
local cntStr = (item.cnt > 0) and string.format("(%d)", item.cnt) or ""
FN.fillRect(win, cellX, cellY, cellW, 1, bg)
if isAct then
drawText(win, cellX, cellY, "\149", colors.orange, bg)
end
local maxLblW = math.max(2, cellW - #cntStr - 2)
drawText(win, cellX + 1, cellY, item.lbl, fg, bg, maxLblW)
if #cntStr > 0 and cellW > #cntStr + 3 then
drawText(win, cellX + cellW - #cntStr, cellY, cntStr, isAct and colors.black or colors.cyan, bg)
end
table.insert(btns, { id = opts.btnPrefix .. item.mid, x1 = cellX, y1 = cellY, x2 = cellX + cellW - 1, y2 = cellY })
end
return totalPages, #realMods
end
function drawCardHeader(win, x, y, w, title, rightTxt, rightFg, accentCol)
FN.fillRect(win, x, y, w, 1, colors.gray)
local bAcc = PX_BLIT[accentCol or colors.lime] or "5"
local bBdr = PX_BLIT[colors.lightGray] or "8"
local bGry = PX_BLIT[colors.gray] or "7"
local bBlk = PX_BLIT[colors.black] or "f"
win.setCursorPos(x, y)
win.blit("\149", bAcc, bGry)
win.setCursorPos(x + w - 1, y)
win.blit("\149", bBdr, bBlk)
drawText(win, x + 1, y, title, colors.white, colors.gray, w - 2)
if rightTxt and #rightTxt > 0 then
local rw = utf8Width(rightTxt)
local tw = utf8Width(title)
if rw < w - tw - 2 then
drawText(win, x + w - rw - 1, y, rightTxt, rightFg or colors.brown, colors.gray)
end
end
end
local function formatDuration(sec)
sec = math.max(0, math.floor(sec or 0))
local m = math.floor(sec / 60)
local s = sec % 60
if m >= 60 then
local hr = math.floor(m / 60)
m = m % 60
return string.format("%02d:%02d:%02d", hr, m, s)
end
return string.format("%02d:%02d", m, s)
end
function FN.computeRecipeBOM(rec, targetItems)
local qty = (targetItems and targetItems > 0) and targetItems or (CONFIG.DEFAULT_TARGET or 16)
local rawItems = {}
local rawOrder = {}
local rawFluids = {}
local fluidOrder = {}
local subSteps = {}
local stepMap = {}
local estSec = 0
local STATION_SEC = {
press = 1.2, deploy = 1.0, spout = 1.4, mix = 2.2, compact = 2.2,
wash = 3.5, smelt = 3.5, smoke = 3.5, haunt = 3.5,
crush = 2.6, saw = 1.6, sequence = 4.5, craft = 3.5
}
local function addRawItem(id, n)
if not rawItems[id] then
rawItems[id] = 0
table.insert(rawOrder, id)
end
rawItems[id] = rawItems[id] + n
end
local function addRawFluid(id, mb)
if not rawFluids[id] then
rawFluids[id] = 0
table.insert(fluidOrder, id)
end
rawFluids[id] = rawFluids[id] + mb
end
local visitCount = 0
local function expand(r, needItems, depth, visiting)
if not r or depth > 6 then return end
visitCount = visitCount + 1
if visitCount > 80 then return end
local batches = math.max(1, math.ceil(needItems / math.max(1, r.outCount or 1)))
local batchLimit = (r.kind == "craft" or r.kind == "sequence") and 1 or (CONFIG.BATCH_SIZE or 16)
local cycles = math.max(1, math.ceil(batches / batchLimit))
estSec = estSec + cycles * (STATION_SEC[r.kind] or 2.0)
if depth > 0 then
if not stepMap[r.name] then
stepMap[r.name] = { name = r.name, rec = r, qty = 0 }
table.insert(subSteps, stepMap[r.name])
end
stepMap[r.name].qty = stepMap[r.name].qty + batches * (r.outCount or 1)
end
local nextVis = {}
for k, v in pairs(visiting) do nextVis[k] = v end
nextVis[r.output or r.name] = true
local function consumeInput(itemId, count)
if not itemId or itemId == "" or count <= 0 then return end
local subRec = FN.getSubRecipe and FN.getSubRecipe(itemId) or nil
if subRec and not nextVis[itemId] and depth < 5 and visitCount < 80 then
expand(subRec, count, depth + 1, nextVis)
else
addRawItem(itemId, count)
end
end
local function consumeFluid(flId, mb)
if not flId or flId == "" or mb <= 0 then return end
local subRec = FN.getSubRecipe and FN.getSubRecipe(flId) or nil
if subRec and not nextVis[flId] and depth < 5 and visitCount < 80 then
expand(subRec, mb, depth + 1, nextVis)
else
addRawFluid(flId, mb)
end
end
if r.kind == "sequence" then
consumeInput(r.base, batches)
local loops = r.loops or 1
for _, st in ipairs(r.steps or {}) do
local sType = st.type or st.kind
local sItem = st.item or st.held
if sType == "deploy" and sItem then
consumeInput(sItem, batches * loops)
elseif sType == "spout" and st.fluid then
consumeFluid(st.fluid, (st.amount or 0) * batches * loops)
end
end
else
for _, inp in ipairs(r.inputs or {}) do
consumeInput(inp[1], (inp[2] or 1) * batches)
end
for _, fl in ipairs(r.fluids or {}) do
consumeFluid(fl[1], (fl[2] or 0) * batches)
end
end
end
expand(rec, qty, 0, {})
local itemsOut = {}
for _, id in ipairs(rawOrder) do
local need = rawItems[id]
local have = uiState.itemCounts[id] or 0
table.insert(itemsOut, {
id = id,
name = FN.itemDisplayName(id),
need = need,
have = have,
short = math.max(0, need - have)
})
end
table.sort(itemsOut, function(a, b)
if (a.short > 0) ~= (b.short > 0) then return a.short > 0 end
return a.need > b.need
end)
local fluidHave = {}
for _, f in ipairs(uiState.fluidList or {}) do fluidHave[f.id] = f.amount or 0 end
local fluidsOut = {}
for _, id in ipairs(fluidOrder) do
local need = rawFluids[id]
local have = fluidHave[id] or 0
table.insert(fluidsOut, {
id = id,
name = FN.fluidDisplayName(id),
need = need,
have = have,
short = math.max(0, need - have)
})
end
return {
qty = qty,
items = itemsOut,
fluids = fluidsOut,
steps = subSteps,
estSec = math.max(1, math.floor(estSec + 0.5))
}
end
function FN.renderMenu(win, w, h, btns)
win.setBackgroundColor(colors.black)
win.setTextColor(colors.white)
win.clear()
local isRemote = (role == "remote")
local themeObj = THEMES[uiState.themeIdx]
FN.fillRect(win, 1, 1, w, 1, colors.black)
drawText(win, 2, 1, ico("\7", "⚙"), colors.lime, colors.black)
local titleTxt = isRemote and tr(" PAD", " 遥控")
or (w >= 48 and tr(" PIXEL FACTORY", " 莫奈加工中心") or tr(" FACTORY", " 加工中心"))
drawText(win, 3, 1, titleTxt, colors.white, colors.black)
local scanLbl = isRemote and tr("Sync", "同步") or tr("Scan", "刷新")
local scanW = 6
pxDrawPill(win, btns, "rescan", w - scanW, 1, scanW, scanLbl, colors.lightGray, colors.white, colors.black)
local curRight = w - scanW - 1
if w >= 48 then
local themeLabel = CONFIG.ENABLE_CN_UI and themeObj.cn or themeObj.name
local themeW = math.max(6, utf8Width(themeLabel) + 2)
pxDrawPill(win, btns, "theme", curRight - themeW, 1, themeW, themeLabel, colors.blue, colors.yellow, colors.black)
curRight = curRight - themeW - 1
end
local cartCount = #uiState.cart
local cartLbl = string.format("%s:%d", tr("Cart", "车"), cartCount)
local cartW = math.max(6, utf8Width(cartLbl) + 2)
pxDrawPill(win, btns, "open_cart", curRight - cartW, 1, cartW, cartLbl,
cartCount > 0 and colors.orange or colors.lightGray,
cartCount > 0 and colors.black or colors.white, colors.black)
curRight = curRight - cartW - 1
if not isRemote then
local autoLbl = uiState.autoEnabled and (ico("", "◆") .. tr("Auto", "被动")) or tr("Auto", "被动")
local autoW = math.max(6, utf8Width(autoLbl) + 2)
pxDrawPill(win, btns, "open_auto", curRight - autoW, 1, autoW, autoLbl,
uiState.autoEnabled and colors.lime or colors.lightGray,
uiState.autoEnabled and colors.black or colors.brown, colors.black)
curRight = curRight - autoW - 1
local vltLbl = tr("Vault", "仓液")
local vltW = math.max(6, utf8Width(vltLbl) + 2)
if curRight - vltW > 14 then
pxDrawPill(win, btns, "open_vault", curRight - vltW, 1, vltW, vltLbl, colors.cyan, colors.black, colors.black)
curRight = curRight - vltW - 1
end
end
if w >= 64 then
local rawT = textutils.formatTime(os.time(), true)
local clkTxt = rawT:match("^(%d+:%d+)") or "00:00"
if #clkTxt == 4 then clkTxt = "0" .. clkTxt end
local clkW = 7
if curRight - clkW > 18 then
pxDrawPill(win, nil, nil, curRight - clkW, 1, clkW, clkTxt, colors.gray, colors.lime, colors.black)
end
end
FN.fillRect(win, 1, 2, w, 1, colors.black)
local tabX = (w >= 34) and 2 or 1
for _, cat in ipairs(CATEGORIES) do
local isAct = (uiState.category == cat.id)
local raw = CONFIG.ENABLE_CN_UI and cat.cn or ((w >= 40) and cat.label or cat.short)
local lw = utf8Width(raw) + ((w >= 40) and 2 or 0)
if tabX + lw - 1 <= w then
pxDrawPill(win, btns, "cat_" .. cat.id, tabX, 2, lw, raw,
isAct and colors.lime or colors.gray,
isAct and colors.black or colors.brown, colors.black)
tabX = tabX + lw + 1
end
end
local filtered = FN.getFilteredRecipes()
local selPos = nil
local curSelOut = (RECIPES[uiState.selectedIdx] and RECIPES[uiState.selectedIdx].output) or nil
for pos, entry in ipairs(filtered) do
if entry.idx == uiState.selectedIdx then
selPos = pos
break
elseif (not selPos) and curSelOut and curSelOut ~= "" and entry.rec and entry.rec.output == curSelOut then
selPos = pos
if not uiState._pinSelected then
uiState.selectedIdx = entry.idx
end
end
end
if not selPos and #filtered > 0 then
if not (uiState._pinSelected and RECIPES[uiState.selectedIdx]) then
uiState.selectedIdx = filtered[1].idx
selPos = 1
end
end
local selRec = RECIPES[uiState.selectedIdx]
local hasStorage = FN.getStorageCount() > 0
local canStartSingle = selRec and (getMissingStation(selRec) == nil) and hasStorage
local hasCartOrders = (cartCount > 0) and hasStorage
local destIsChest = (uiState.outputDest == "chest" and FN.hasOutputChest())
if w >= 48 and h >= 15 then
local topY = 3
local botY = h - 1
local panelH = botY - topY
local leftX = 2
local leftW = math.floor((w - 3) * 0.54)
local rightX = leftX + leftW + 1
local rightW = w - rightX
local canTwoCol = (leftW >= 42)
local useTwoCol = canTwoCol and (uiState.menuTwoCol ~= false)
FN.fillRect(win, leftX, topY, leftW, panelH, colors.gray)
local cntBadge = string.format("%d", #filtered)
drawCardHeader(win, leftX, topY, leftW, tr(" RECIPES", " 配方目录"), cntBadge, colors.brown)
local hdrCurX = leftX + leftW - (#cntBadge + 2)
if not isRemote and leftW >= 24 then
local addRLbl = tr("+New", "+配方")
local addRW = utf8Width(addRLbl) + 2
if hdrCurX - addRW >= leftX + 11 then
pxDrawPill(win, btns, "open_rec_new", hdrCurX - addRW, topY, addRW, addRLbl, colors.lime, colors.black, colors.gray)
hdrCurX = hdrCurX - addRW - 1
end
end
if canTwoCol then
local colLbl = useTwoCol and tr("2Col", "双列") or tr("1Col", "单列")
local colWBtn = utf8Width(colLbl) + 2
if hdrCurX - colWBtn >= leftX + 11 then
pxDrawPill(win, btns, "toggle_grid_cols", hdrCurX - colWBtn, topY, colWBtn, colLbl,
useTwoCol and colors.lightGray or colors.blue,
useTwoCol and colors.cyan or colors.yellow, colors.gray)
hdrCurX = hdrCurX - colWBtn - 1
end
end
local hidCnt = FN.countHiddenEntries()
if not isRemote and hidCnt > 0 and leftW >= 26 then
local uhLbl = tr("Unhide(" .. hidCnt .. ")", "恢复(" .. hidCnt .. ")")
local uhW = utf8Width(uhLbl) + 1
if hdrCurX - uhW >= leftX + 11 then
drawButton(win, btns, "unhide_all", hdrCurX - uhW, topY, uhW, uhLbl, colors.lightGray, colors.orange)
hdrCurX = hdrCurX - uhW - 1
end
end
local navY = topY + panelH - 1
pxDrawCardRails(win, leftX, topY + 1, leftW, navY - 1, colors.lightGray, colors.gray, colors.black)
local sbY = topY + 1
local hasQ = (uiState.menuSearch ~= "")
local rightToolsW = 0
if not isRemote and leftW >= 24 then
local cLbl = uiState.onlyCraftable and tr("Ready*", "仅可造*") or tr("Ready", "仅可造")
local cW = utf8Width(cLbl) + 2
drawButton(win, btns, "toggle_craftable", leftX + leftW - 1 - cW, sbY, cW, cLbl,
uiState.onlyCraftable and colors.lime or colors.lightGray,
uiState.onlyCraftable and colors.black or colors.white)
rightToolsW = cW + 1
end
if leftW >= 30 then
local kbLbl = uiState.menuTouchKb and tr("KB*", "收键") or "ABC"
local kbW = math.max(5, utf8Width(kbLbl) + 1)
drawButton(win, btns, "toggle_touch_kb", leftX + leftW - 1 - rightToolsW - kbW, sbY, kbW, kbLbl,
uiState.menuTouchKb and colors.yellow or colors.lightGray,
uiState.menuTouchKb and colors.black or colors.cyan)
rightToolsW = rightToolsW + kbW + 1
end
local sbW = math.max(8, (hasQ and (leftW - 5) or (leftW - 2)) - rightToolsW)
local sbBg = (uiState.menuSearching or uiState.menuTouchKb) and colors.blue or colors.black
local sbTxt = hasQ
and (uiState.menuSearch .. ((uiState.menuSearching or uiState.menuTouchKb) and "_" or ""))
or ((uiState.menuSearching or uiState.menuTouchKb)
and tr("Tap A-Z or type..._", "点下方字母或键入拼音..._")
or (ico("/ ", "⌕ ") .. tr("Tap for A-Z / Search", "点此弹拼音键盘 / 搜配方")))
drawButton(win, btns, "m_focus_search", leftX + 1, sbY, sbW, sbTxt, sbBg,
hasQ and colors.white or ((uiState.menuSearching or uiState.menuTouchKb) and colors.yellow or colors.brown))
if hasQ then
drawButton(win, btns, "m_clear_search", leftX + 1 + sbW + 1, sbY, 2, "X", colors.red, colors.white)
end
local modBarY = topY + 2
local modList = FN.getRecipeMods()
local barQuickIds = { "fav", "recent", "all", "create", "minecraft" }
local modCountsMap = FN.getRecipeModCounts()
local bestExtraMod, bestExtraCnt = nil, 0
for _, mid in ipairs(modList) do
if mid ~= "fav" and mid ~= "recent" and mid ~= "all" and mid ~= "create" and mid ~= "minecraft" then
local mc = modCountsMap[mid] or 0
if mc > bestExtraCnt then
bestExtraCnt = mc
bestExtraMod = mid
end
end
end
if bestExtraMod then table.insert(barQuickIds, bestExtraMod) end
local usesActive = (type(uiState.menuUsesItem) == "string" and uiState.menuUsesItem ~= "")
FN.drawSlidingModBar(win, btns, modList, usesActive and "__uses__" or (uiState.recipeModFilter or "fav"), leftX + 1, leftX + leftW - 2, modBarY, {
btnPrefix = "rmod_",
prevId = "rmod_prev",
nextId = "rmod_cycle",
pickerId = "rmod_picker_toggle",
pickerOpen = uiState.recipeModPicker == true,
quickIds = barQuickIds,
pad = true,
labelFn = function(mid) return FN.getRecipeModLabel(mid) end,
bgFn = function(mid, isAct)
if not isAct then return colors.lightGray end
if mid == "fav" then return colors.yellow end
if mid == "recent" then return colors.cyan end
return colors.lime
end,
fgFn = function(_, isAct) return isAct and colors.black or colors.white end,
})
local curModF = uiState.recipeModFilter or "fav"
local showModPicker = (uiState.recipeModPicker == true)
local listStartY = topY + 3
local listRows = math.max(3, panelH - 4)
if showModPicker then
FN.fillRect(win, leftX + 1, listStartY, leftW - 2, 1, colors.gray)
local realCnt = math.max(0, #modList - 3)
drawText(win, leftX + 2, listStartY, string.format("%s (%d)", tr("Select Mod", "点击选择模组"), realCnt), colors.yellow, colors.gray, leftW - 10)
local clsLbl = tr("Close", "关闭")
local clsW = utf8Width(clsLbl) + 2
drawButton(win, btns, "rmod_picker_close", leftX + leftW - clsW - 1, listStartY, clsW, clsLbl, colors.red, colors.white)
listStartY = listStartY + 1
listRows = math.max(2, listRows - 1)
elseif usesActive then
FN.fillRect(win, leftX + 1, listStartY, leftW - 2, 1, colors.purple)
local uTargetName = uiState.menuUsesIsFluid and FN.fluidDisplayName(uiState.menuUsesItem) or FN.itemDisplayName(uiState.menuUsesItem)
local exitLbl = tr("x Exit", "×退出")
local exitW = utf8Width(exitLbl) + 2
local uBanner = string.format("%s%s (%d)", tr("Uses: ", "用途: "), uTargetName, #filtered)
drawText(win, leftX + 2, listStartY, uBanner, colors.yellow, colors.purple, math.max(6, leftW - exitW - 4))
drawButton(win, btns, "clear_uses", leftX + leftW - 1 - exitW, listStartY, exitW, exitLbl, colors.red, colors.white)
listStartY = listStartY + 1
listRows = math.max(2, listRows - 1)
elseif (not isRemote) and curModF ~= "fav" and curModF ~= "recent" and curModF ~= "all" and curModF ~= "minecraft" and curModF ~= "create" and leftW >= 24 then
FN.fillRect(win, leftX + 1, listStartY, leftW - 2, 1, colors.gray)
local modLbl = FN.getRecipeModLabel(curModF)
local hmLbl = tr("HideMod", "屏蔽此模组")
local hmW = utf8Width(hmLbl) + 1
drawText(win, leftX + 2, listStartY, tr("Mod: ", "模组: ") .. modLbl, colors.cyan, colors.gray, leftW - hmW - 4)
drawButton(win, btns, "hide_mod", leftX + leftW - hmW - 1, listStartY, hmW, hmLbl, colors.red, colors.white)
listStartY = listStartY + 1
listRows = math.max(2, listRows - 1)
end
if (not showModPicker) and uiState.menuTouchKb and listRows >= 5 then
local kbRows = {
{ "a","b","c","d","e","f","g","h","i","j","k","l","m" },
{ "n","o","p","q","r","s","t","u","v","w","x","y","z" },
}
local inX = leftX + 1
local inW = leftW - 2
local kw, stride
if inW >= 43 then
kw, stride = 2, 3
elseif inW >= 29 then
kw, stride = 2, 2
else
kw, stride = 1, 1
end
local lettersSpan = 12 * stride + kw
local actX = inX + lettersSpan + ((inW > lettersSpan + 2) and 1 or 0)
local actW = math.max(2, (inX + inW) - actX)
for rIdx = 1, 2 do
local ky = listStartY + rIdx - 1
FN.fillRect(win, inX, ky, inW, 1, colors.gray)
local keysRow = kbRows[rIdx]
for kIdx, ch in ipairs(keysRow) do
local kx = inX + (kIdx - 1) * stride
local kBg = (stride > kw) and colors.black or (((kIdx % 2) == 1) and colors.black or colors.lightGray)
local kFg = (stride > kw) and colors.yellow or (((kIdx % 2) == 1) and colors.yellow or colors.white)
drawButton(win, btns, "kb_ch_" .. ch, kx, ky, kw, ch:upper(), kBg, kFg)
end
if actW >= 2 and actX + actW - 1 <= inX + inW - 1 then
if rIdx == 1 then
if actW >= 7 then
local bsW = math.floor((actW - 1) / 2)
local clrW = actW - bsW - 1
drawButton(win, btns, "kb_bs", actX, ky, bsW, tr("<-", "←退"), colors.orange, colors.black)
drawButton(win, btns, "m_clear_search", actX + bsW + 1, ky, clrW, tr("Clr", "清空"), colors.red, colors.white)
else
drawButton(win, btns, "kb_bs", actX, ky, actW, "<-", colors.orange, colors.black)
end
else
local hideLbl = (actW >= 6) and tr("^Hide", "▲收起") or "^"
drawButton(win, btns, "kb_close", actX, ky, actW, hideLbl, colors.blue, colors.yellow)
end
end
end
listStartY = listStartY + 2
listRows = math.max(2, listRows - 2)
end
local totalPages = 1
local gridCols = 1
local perPage = listRows
if showModPicker then
totalPages = FN.drawModPickerGrid(win, btns, modList, curModF, leftX + 1, listStartY, leftW - 2, listRows, uiState.page, {
btnPrefix = "rmod_",
quickIds = { "fav", "recent", "all" },
labelFn = function(mid) return FN.getRecipeModLabel(mid) end,
countMap = modCountsMap,
searchQuery = uiState.menuSearch,
activeBg = colors.lime,
activeFg = colors.black,
})
elseif #filtered == 0 then
if usesActive then
drawText(win, leftX + 2, listStartY + 1, tr("No recipe uses this item", "当前分类下没有消耗该原料的配方"), colors.brown, colors.gray, leftW - 4)
elseif curModF == "fav" and not hasQ then
drawText(win, leftX + 2, listStartY + 1, tr("No favorite recipes yet", "暂无收藏配方（点右侧 ★ 即可收藏）"), colors.brown, colors.gray, leftW - 4)
local browseLbl = tr(" Browse All Recipes ", " 浏览全部 / 按模组选配方 ")
local bw = math.min(leftW - 4, utf8Width(browseLbl))
drawButton(win, btns, "rmod_all", leftX + 2, listStartY + 3, bw, browseLbl, colors.blue, colors.white)
else
drawText(win, leftX + 2, listStartY + 1, hasQ and tr("No match", "未找到匹配配方") or tr("No recipes", "当前分类无配方"), colors.brown, colors.gray, leftW - 4)
end
else
gridCols = useTwoCol and 2 or 1
perPage = listRows * gridCols
totalPages = math.max(1, math.ceil(math.max(1, #filtered) / perPage))
if uiState._scrollToSel and selPos then
uiState.page = math.floor((selPos - 1) / perPage) + 1
uiState._scrollToSel = false
end
local curPage = math.max(1, math.min(totalPages, uiState.page))
local startPos = (curPage - 1) * perPage + 1
local endPos = math.min(#filtered, startPos + perPage - 1)
if gridCols == 2 then
local inX = leftX + 1
local inW = leftW - 2
local c1W = math.floor((inW - 1) / 2)
local divX = inX + c1W
local c2X = divX + 1
local c2W = inW - c1W - 1
local usedRows = math.ceil((endPos - startPos + 1) / 2)
for rOff = 0, usedRows - 1 do
local rowY = listStartY + rOff
win.setCursorPos(divX, rowY)
win.blit("\149", PX_BLIT[colors.lightGray] or "8", PX_BLIT[colors.gray] or "7")
for colIdx = 0, 1 do
local pos = startPos + rOff * 2 + colIdx
if pos <= endPos then
local entry = filtered[pos]
local rec = entry.rec
local cellX = (colIdx == 0) and inX or c2X
local cellW = (colIdx == 0) and c1W or c2W
local missing = getMissingStation(rec)
local isSel = (entry.idx == uiState.selectedIdx)
or (curSelOut and curSelOut ~= "" and rec.output == curSelOut)
local isFav = (FN.isRecipeFav and FN.isRecipeFav(rec)) or (uiState.favRecipes[rec.name] == true)
local inCartQty = FN.getCartQtyForRecipe(entry.idx)
local cellBg = isSel and colors.blue or colors.gray
local meta = KIND_META[rec.kind] or { tag = "???", bg = colors.lightGray, fg = colors.white }
FN.fillRect(win, cellX, rowY, cellW, 1, cellBg)
win.setCursorPos(cellX, rowY)
win.blit("\149", PX_BLIT[meta.bg] or "8", PX_BLIT[cellBg] or "7")
drawText(win, cellX + 1, rowY, meta.tag, isSel and colors.white or colors.brown, cellBg)
local rightTag, rightCol = "", colors.orange
if inCartQty > 0 then
rightTag = "+" .. tostring(inCartQty)
rightCol = colors.orange
elseif (entry.altCount or 1) > 1 then
rightTag = "x" .. tostring(entry.altCount)
rightCol = isSel and colors.cyan or colors.brown
end
local nameX = cellX + 5
local nameMaxW = cellW - 6 - #rightTag
if isFav then
local favIco = ico("*", "★")
local fw = utf8Width(favIco)
drawText(win, nameX, rowY, favIco, colors.yellow, cellBg)
nameX = nameX + fw
nameMaxW = nameMaxW - fw
end
local nameFg = missing and colors.pink or (isSel and colors.yellow or colors.white)
drawText(win, nameX, rowY, recLabel(rec), nameFg, cellBg, math.max(2, nameMaxW))
if #rightTag > 0 then
local rx = cellX + cellW - 1 - #rightTag
if rightTag:sub(1, 1) == "x" then
drawText(win, rx, rowY, "x", colors.brown, cellBg)
drawText(win, rx + 1, rowY, rightTag:sub(2), isSel and colors.cyan or colors.white, cellBg)
else
drawText(win, rx, rowY, rightTag, rightCol, cellBg)
end
end
drawText(win, cellX + cellW - 1, rowY, missing and "!" or "\7",
missing and colors.red or colors.lime, cellBg)
table.insert(btns, { id = "sel_" .. entry.idx, x1 = cellX, y1 = rowY, x2 = cellX + cellW - 1, y2 = rowY })
end
end
end
else
for pos = startPos, endPos do
local entry = filtered[pos]
local rec = entry.rec
local rowY = listStartY + (pos - startPos)
local missing = getMissingStation(rec)
local isSel = (entry.idx == uiState.selectedIdx)
or (curSelOut and curSelOut ~= "" and rec.output == curSelOut)
local isFav = (FN.isRecipeFav and FN.isRecipeFav(rec)) or (uiState.favRecipes[rec.name] == true)
local inCartQty = FN.getCartQtyForRecipe(entry.idx)
local rowBg = isSel and colors.blue or colors.gray
local meta = KIND_META[rec.kind] or { tag = "???", bg = colors.lightGray, fg = colors.white }
FN.fillRect(win, leftX, rowY, leftW, 1, rowBg)
if isSel then
drawText(win, leftX, rowY, "\149", colors.orange, rowBg)
win.setCursorPos(leftX + leftW - 1, rowY)
win.blit("\149", PX_BLIT[colors.orange] or "1", PX_BLIT[colors.black] or "f")
else
win.setCursorPos(leftX, rowY)
win.blit("\149", PX_BLIT[colors.lightGray] or "8", PX_BLIT[colors.gray] or "7")
win.setCursorPos(leftX + leftW - 1, rowY)
win.blit("\149", PX_BLIT[colors.lightGray] or "8", PX_BLIT[colors.black] or "f")
end
win.setCursorPos(leftX + 1, rowY)
win.blit("\149", PX_BLIT[meta.bg] or "8", PX_BLIT[rowBg] or "7")
drawText(win, leftX + 2, rowY, meta.tag, isSel and colors.white or colors.brown, rowBg)
local rightTag, rightCol = "", colors.orange
if inCartQty > 0 then
rightTag = "+" .. tostring(inCartQty)
rightCol = colors.orange
elseif (entry.altCount or 1) > 1 then
rightTag = "x" .. tostring(entry.altCount)
rightCol = isSel and colors.cyan or colors.brown
end
local nameX = leftX + 6
local nameMaxW = leftW - 8 - (#rightTag > 0 and (#rightTag + 1) or 0)
if isFav then
drawText(win, nameX, rowY, ico("*", "★"), colors.yellow, rowBg)
nameX = nameX + utf8Width(ico("*", "★"))
nameMaxW = nameMaxW - utf8Width(ico("*", "★"))
end
local nameFg = missing and colors.pink or (isSel and colors.yellow or colors.white)
drawText(win, nameX, rowY, recLabel(rec), nameFg, rowBg, math.max(2, nameMaxW))
if #rightTag > 0 then
local rx = leftX + leftW - #rightTag - 2
if rightTag:sub(1, 1) == "x" then
drawText(win, rx, rowY, "x", colors.brown, rowBg)
drawText(win, rx + 1, rowY, rightTag:sub(2), isSel and colors.cyan or colors.white, rowBg)
else
drawText(win, rx, rowY, rightTag, rightCol, rowBg)
end
end
drawText(win, leftX + leftW - 2, rowY, missing and "!" or "\7",
missing and colors.red or colors.lime, rowBg)
table.insert(btns, { id = "sel_" .. entry.idx, x1 = leftX, y1 = rowY, x2 = leftX + leftW - 1, y2 = rowY })
end
end
end
uiState._menuListRows = listRows
uiState._menuCols = (not showModPicker) and gridCols or 1
uiState._menuPerPage = (not showModPicker) and perPage or listRows
uiState._menuTotalPages = totalPages
FN.fillRect(win, leftX, navY, leftW, 1, colors.lightGray)
local dispPage = math.max(1, math.min(totalPages, uiState.page))
local showFast5 = (totalPages > 4 and leftW >= 28)
local trackX, trackW
if showFast5 then
drawButton(win, btns, "prev_page5", leftX, navY, 3, "\17\17",
dispPage > 1 and colors.cyan or colors.gray,
dispPage > 1 and colors.black or colors.brown)
btns[#btns].maxPage = totalPages
drawButton(win, btns, "prev_page", leftX + 3, navY, 4, "\17",
dispPage > 1 and colors.blue or colors.gray,
dispPage > 1 and colors.white or colors.brown)
btns[#btns].maxPage = totalPages
drawButton(win, btns, "next_page", leftX + leftW - 7, navY, 4, "\16",
dispPage < totalPages and colors.blue or colors.gray,
dispPage < totalPages and colors.white or colors.brown)
btns[#btns].maxPage = totalPages
drawButton(win, btns, "next_page5", leftX + leftW - 3, navY, 3, "\16\16",
dispPage < totalPages and colors.cyan or colors.gray,
dispPage < totalPages and colors.black or colors.brown)
btns[#btns].maxPage = totalPages
trackX = leftX + 7
trackW = leftW - 14
else
drawButton(win, btns, "prev_page", leftX, navY, 5, "\17",
dispPage > 1 and colors.blue or colors.gray,
dispPage > 1 and colors.white or colors.brown)
btns[#btns].maxPage = totalPages
drawButton(win, btns, "next_page", leftX + leftW - 5, navY, 5, "\16",
dispPage < totalPages and colors.blue or colors.gray,
dispPage < totalPages and colors.white or colors.brown)
btns[#btns].maxPage = totalPages
trackX = leftX + 5
trackW = leftW - 10
end
local thumbX1, thumbX2 = -1, -1
if totalPages > 1 and trackW >= 6 then
local thumbW = math.max(2, math.min(trackW, math.ceil(trackW / totalPages)))
local thumbOff = math.floor(((dispPage - 1) / math.max(1, totalPages - 1)) * (trackW - thumbW) + 0.5)
thumbX1 = trackX + thumbOff
thumbX2 = thumbX1 + thumbW - 1
FN.fillRect(win, thumbX1, navY, thumbW, 1, colors.blue)
local segs = math.min(trackW, totalPages)
for s = 1, segs do
local sx1 = trackX + math.floor((s - 1) * trackW / segs)
local sx2 = (s == segs) and (trackX + trackW - 1) or (trackX + math.floor(s * trackW / segs) - 1)
local targetP = (segs == totalPages) and s
or math.max(1, math.min(totalPages, math.floor(((s - 1) / math.max(1, segs - 1)) * (totalPages - 1) + 0.5) + 1))
if sx2 >= sx1 then
table.insert(btns, { id = "page_set_" .. targetP, x1 = sx1, y1 = navY, x2 = sx2, y2 = navY, maxPage = totalPages })
end
end
end
local pageStr = string.format("%d/%d", dispPage, totalPages)
local pStartX = trackX + math.floor((trackW - #pageStr) / 2)
for ci = 1, #pageStr do
local cx = pStartX + ci - 1
if cx >= trackX and cx < trackX + trackW then
local onThumb = (cx >= thumbX1 and cx <= thumbX2)
drawText(win, cx, navY, pageStr:sub(ci, ci), onThumb and colors.yellow or colors.white, onThumb and colors.blue or colors.lightGray)
end
end
local ctrlH = 6
local detailH = math.max(5, panelH - ctrlH - 1)
local ctrlY = topY + detailH + 1
FN.fillRect(win, rightX, topY, rightW, detailH, colors.gray)
drawCardHeader(win, rightX, topY, rightW, tr(" INSPECTOR", " 配方详情"), nil)
if selRec then
if uiState._lastRecTrack ~= selRec.name then
uiState._lastRecTrack = selRec.name
if FN.recordRecentRecipe then FN.recordRecentRecipe(selRec) end
end
local isFavSel = (FN.isRecipeFav and FN.isRecipeFav(selRec)) or (uiState.favRecipes[selRec.name] == true)
local favLbl = isFavSel and (ico("*", "★") .. tr("Pin", "已置顶")) or (ico("+", "☆") .. tr("Pin", "置顶"))
local favW = math.max(5, utf8Width(favLbl) + 1)
drawButton(win, btns, "toggle_fav", rightX + rightW - favW, topY, favW, favLbl,
isFavSel and colors.yellow or colors.lightGray,
isFavSel and colors.black or colors.white)
if not isRemote then
local curX = rightX + rightW - favW
local minX = rightX + 10
local hdLbl = tr("Hide", "屏蔽")
local hdW = math.max(4, utf8Width(hdLbl) + 1)
if curX - hdW - 1 >= minX then
curX = curX - hdW - 1
drawButton(win, btns, "hide_rec", curX, topY, hdW, hdLbl, colors.lightGray, colors.pink)
end
local edLbl = tr("Edit", "编辑")
local edW = math.max(4, utf8Width(edLbl) + 1)
if curX - edW - 1 >= minX then
curX = curX - edW - 1
drawButton(win, btns, "open_rec_edit", curX, topY, edW, edLbl, colors.lightGray, colors.yellow)
end
local bomLbl = tr("Tree", "配方树")
local bomW = math.max(4, utf8Width(bomLbl) + 1)
if curX - bomW - 1 >= minX then
curX = curX - bomW - 1
drawButton(win, btns, "open_bom", curX, topY, bomW, bomLbl, colors.blue, colors.cyan)
end
end
local meta = KIND_META[selRec.kind] or { tag = "???", label = selRec.kind, cn = selRec.kind, bg = colors.lightGray, fg = colors.white }
local missing = getMissingStation(selRec)
local _, altIdx, altTotal = FN.getAltRecipeInfo(selRec)
if not isRemote and altTotal > 1 then
local altLbl = string.format("%s%d/%d", tr("Alt ", "换配方"), altIdx, altTotal)
local altW = math.max(6, utf8Width(altLbl) + 1)
local isDef = (RECIPE_BY_OUTPUT[selRec.output] == selRec)
drawText(win, rightX + 1, topY + 1, recLabel(selRec), colors.yellow, colors.gray, math.max(4, rightW - altW - 3))
drawButton(win, btns, "cycle_alt_rec", rightX + rightW - altW - 1, topY + 1, altW, altLbl,
isDef and colors.cyan or colors.orange, colors.black)
else
drawText(win, rightX + 1, topY + 1, recLabel(selRec), colors.yellow, colors.gray, rightW - 2)
end
drawText(win, rightX + 1, topY + 2, CONFIG.ENABLE_CN_UI and meta.cn or meta.label, colors.brown, colors.gray, rightW - 8)
local stBadge = missing and tr("MISS", "缺机") or tr("READY", "就绪")
local stW = utf8Width(stBadge)
drawText(win, rightX + rightW - stW - 1, topY + 2, stBadge,
missing and colors.white or colors.black,
missing and colors.red or colors.lime)
local curStock = 0
if detailH >= 4 and not isRemote then
curStock = FN.getSelectedStockCached(selRec, false)
local isFlRec = (FN.isFluidRecipe and FN.isFluidRecipe(selRec)) == true
local stkDisp = isFlRec and FN.formatMb(curStock) or tostring(curStock)
local outTxt = isFlRec and FN.formatMb(selRec.outCount or 1) or ("x" .. tostring(selRec.outCount or 1))
local uBtnReserve = 0
if selRec.output and selRec.output ~= "" and rightW >= 20 then
local isSelUses = (uiState.menuUsesItem == selRec.output)
local uLbl = isSelUses and tr("Uses*", "用途*") or tr("Uses", "查用途")
local uW = utf8Width(uLbl) + 2
local uX = rightX + rightW - #outTxt - uW - 2
if uX > rightX + 9 then
drawButton(win, btns, "uses_sel", uX, topY + 3, uW, uLbl,
isSelUses and colors.purple or colors.lightGray,
isSelUses and colors.yellow or colors.cyan)
uBtnReserve = uW + 1
end
end
drawText(win, rightX + 1, topY + 3, tr("Stock:", "库存:") .. stkDisp, colors.cyan, colors.gray, math.max(4, rightW - #outTxt - uBtnReserve - 3))
drawText(win, rightX + rightW - #outTxt - 1, topY + 3, outTxt, colors.brown, colors.gray)
end
local curY = topY + 4
local maxY = topY + detailH - 1
local preflightLines = (not isRemote and detailH >= 9) and 2 or 0
local ingMaxY = maxY - preflightLines
if curY <= ingMaxY then
drawText(win, rightX + 1, curY, string.rep("\140", rightW - 2), colors.lightGray, colors.gray)
curY = curY + 1
end
if not isRemote then
uiState.jumpIngs = {}
uiState.usesIngs = {}
uiState.swapTags = {}
uiState.jumpMiss = nil
local useTagLbl = tr("U", "用")
local useTagW = math.max(3, utf8Width(useTagLbl) + 1)
if selRec.kind == "sequence" then
if curY <= ingMaxY then
local hasBaseRec = (selRec.base and FN.findRecipeIdxByOutput(selRec.base) ~= nil)
local showBaseUses = (selRec.base and selRec.base ~= "" and rightW >= 20)
local uX = rightX + rightW - (hasBaseRec and 3 or 1) - useTagW
local reserveRight = (hasBaseRec and 4 or 2) + (showBaseUses and (useTagW + 1) or 0)
drawText(win, rightX + 1, curY, tr("Base: ", "底板:") .. FN.itemDisplayName(selRec.base), colors.white, colors.gray, math.max(4, rightW - reserveRight))
if showBaseUses then
local isU = (uiState.menuUsesItem == selRec.base)
table.insert(uiState.usesIngs, { id = selRec.base, isFluid = false })
drawButton(win, btns, "uses_ing_" .. #uiState.usesIngs, uX, curY, useTagW, useTagLbl,
isU and colors.purple or colors.lightGray, isU and colors.yellow or colors.cyan)
end
if hasBaseRec then
drawText(win, rightX + rightW - 2, curY, ico(">", "▶"), colors.cyan, colors.gray)
table.insert(uiState.jumpIngs, { id = selRec.base, qty = nil, isFluid = false })
local jEnd = showBaseUses and (uX - 1) or (rightX + rightW - 2)
if jEnd >= rightX + 1 then
table.insert(btns, { id = "jump_ing_" .. #uiState.jumpIngs, x1 = rightX + 1, y1 = curY, x2 = jEnd, y2 = curY })
end
table.insert(btns, { id = "jump_ing_" .. #uiState.jumpIngs, x1 = rightX + rightW - 2, y1 = curY, x2 = rightX + rightW - 1, y2 = curY })
end
curY = curY + 1
end
if curY <= ingMaxY then
drawText(win, rightX + 1, curY, string.format("%s:%d (%d)", tr("Loops", "循环"), selRec.loops or 1, #(selRec.steps or {})), colors.purple, colors.gray, rightW - 2)
curY = curY + 1
end
else
if selRec.inputs then
for _, inp in ipairs(selRec.inputs) do
if curY > ingMaxY then break end
local hasSubRec = (FN.findRecipeIdxByOutput(inp[1]) ~= nil)
local hasTag = (type(inp.tag) == "string" and inp.tag ~= "")
local showIngUses = (inp[1] and inp[1] ~= "" and rightW >= 20)
local curRightEdge = rightX + rightW - (hasSubRec and 3 or 1)
local useX = curRightEdge
if showIngUses then
useX = curRightEdge - useTagW
curRightEdge = useX - 1
end
local swapW, swapX = 0, curRightEdge
if hasTag then
local sLbl = tr("Swap", "换料")
swapW = math.max(4, utf8Width(sLbl) + 1)
swapX = curRightEdge - swapW
curRightEdge = swapX - 1
end
local nameMaxW = math.max(4, curRightEdge - (rightX + 1) + 1)
drawText(win, rightX + 1, curY, string.format("%dx %s", inp[2], FN.itemDisplayName(inp[1])), colors.white, colors.gray, nameMaxW)
if hasTag then
table.insert(uiState.swapTags, { tag = inp.tag, curItem = inp[1] })
drawButton(win, btns, "swap_tag_" .. #uiState.swapTags, swapX, curY, swapW, tr("Swap", "换料"), colors.orange, colors.black)
end
if showIngUses then
local isU = (uiState.menuUsesItem == inp[1])
table.insert(uiState.usesIngs, { id = inp[1], isFluid = false })
drawButton(win, btns, "uses_ing_" .. #uiState.usesIngs, useX, curY, useTagW, useTagLbl,
isU and colors.purple or colors.lightGray, isU and colors.yellow or colors.cyan)
end
if hasSubRec then
drawText(win, rightX + rightW - 2, curY, ico(">", "▶"), colors.cyan, colors.gray)
table.insert(uiState.jumpIngs, { id = inp[1], qty = nil, isFluid = false })
if curRightEdge >= rightX + 1 then
table.insert(btns, { id = "jump_ing_" .. #uiState.jumpIngs, x1 = rightX + 1, y1 = curY, x2 = curRightEdge, y2 = curY })
end
table.insert(btns, { id = "jump_ing_" .. #uiState.jumpIngs, x1 = rightX + rightW - 2, y1 = curY, x2 = rightX + rightW - 1, y2 = curY })
end
curY = curY + 1
end
end
if selRec.fluids then
for _, fl in ipairs(selRec.fluids) do
if curY > ingMaxY then break end
local showFlUses = (fl[1] and fl[1] ~= "" and rightW >= 20)
local flMaxW = showFlUses and math.max(4, rightW - useTagW - 3) or (rightW - 2)
drawText(win, rightX + 1, curY, string.format("%dmB %s", fl[2], FN.fluidDisplayName(fl[1])), colors.cyan, colors.gray, flMaxW)
if showFlUses then
local isU = (uiState.menuUsesItem == fl[1])
table.insert(uiState.usesIngs, { id = fl[1], isFluid = true })
drawButton(win, btns, "uses_ing_" .. #uiState.usesIngs, rightX + rightW - 1 - useTagW, curY, useTagW, useTagLbl,
isU and colors.purple or colors.lightGray, isU and colors.yellow or colors.cyan)
end
curY = curY + 1
end
end
if selRec.heat and curY <= ingMaxY then
drawText(win, rightX + 1, curY, tr("Heat: ", "加热:") .. tostring(selRec.heat), colors.orange, colors.gray, rightW - 2)
curY = curY + 1
end
end
if preflightLines == 2 and diagnoseRecipeCached then
local wantItems = uiState.targetStock
if wantItems == 0 then
wantItems = selRec.outCount or 1
elseif not destIsChest then
wantItems = math.max(selRec.outCount or 1, wantItems - curStock)
end
local dKey = tostring(selRec.name) .. "|" .. tostring(wantItems) .. "|"
.. tostring(uiState.craftableCacheVer or 0) .. "|" .. tostring(uiState.lastSnapTime or 0)
.. "|" .. tostring(uiState._recViewVer or 0)
local diag
if uiState._diagCacheKey == dKey and uiState._diagCacheVal then
diag = uiState._diagCacheVal
else
diag = diagnoseRecipeCached(selRec, wantItems, false)
uiState._diagCacheKey = dKey
uiState._diagCacheVal = diag
end
local line1Y = maxY - 1
local line2Y = maxY
if missing then
drawText(win, rightX + 1, line1Y, tr("Station missing: ", "缺少工位: ") .. missing, colors.pink, colors.gray, rightW - 2)
elseif diag.ok then
drawText(win, rightX + 1, line1Y,
string.format("%s %s x%d", ico("+", "✓"), tr("OK · Max", "原料充足·最多可产"), diag.maxItems),
colors.lime, colors.gray, rightW - 2)
if diag.subText ~= "" then
drawText(win, rightX + 1, line2Y, tr("Auto:", "自动预制:") .. diag.subText, colors.cyan, colors.gray, rightW - 2)
else
drawText(win, rightX + 1, line2Y, tr("Ready to craft", "底层原料齐备，可直接开产"), colors.brown, colors.gray, rightW - 2)
end
else
local col1 = (diag.maxItems > 0) and colors.orange or colors.red
drawText(win, rightX + 1, line1Y,
string.format("%s %s x%d/%d", ico("!", "✕"), tr("Short · Max", "缺料·最多可产"), diag.maxItems, diag.wantItems),
col1, colors.gray, rightW - 2)
local jumpTag, jumpCol = "", colors.cyan
if diag.missFirstId then
uiState.jumpMiss = { id = diag.missFirstId, qty = diag.missFirstQty, isFluid = diag.missIsFluid }
if FN.findRecipeIdxByOutput(diag.missFirstId) ~= nil then
jumpTag = ico(">", "▶") .. tr("GO", "去造")
jumpCol = colors.lime
elseif diag.missIsFluid then
jumpTag = ico(">", "▶") .. tr("FLD", "流体")
jumpCol = colors.cyan
else
jumpTag = ico(">", "▶") .. tr("VLT", "查仓")
jumpCol = colors.yellow
end
end
local tagW = (jumpTag ~= "") and (utf8Width(jumpTag) + 1) or 0
drawText(win, rightX + 1, line2Y,
tr("Miss:", "缺:") .. (diag.missText ~= "" and diag.missText or "?"),
colors.pink, colors.gray, math.max(6, rightW - 2 - tagW))
if jumpTag ~= "" then
drawText(win, rightX + rightW - utf8Width(jumpTag) - 1, line2Y, jumpTag, jumpCol, colors.gray)
table.insert(btns, { id = "jump_miss", x1 = rightX + 1, y1 = line2Y, x2 = rightX + rightW - 2, y2 = line2Y })
end
end
elseif missing and curY <= maxY then
drawText(win, rightX + 1, maxY, tr("Need: ", "缺工位:") .. missing, colors.pink, colors.gray, rightW - 2)
end
end
end
FN.fillRect(win, rightX, ctrlY, rightW, ctrlH, colors.gray)
local tgtStr = uiState.targetStock == 0 and tr("INF", "无限") or tostring(uiState.targetStock)
local innerW = rightW - 2
local bx = rightX + 1
local bigW = 8
local useBig = (innerW >= 30 and ctrlH >= 6)
drawCardHeader(win, rightX, ctrlY, rightW, tr(" QTY / OUT", " 数量/出货"), useBig and nil or tgtStr,
uiState.targetStock == 0 and colors.magenta or colors.yellow)
pxDrawCardRails(win, rightX, topY + 1, rightW, topY + detailH - 1, colors.lightGray, colors.gray, colors.black)
pxDrawCardRails(win, rightX, ctrlY + 1, rightW, ctrlY + ctrlH - 2, colors.lightGray, colors.gray, colors.black)
local tgtVal = uiState.targetStock or 0
local sldRatio = 1
if tgtVal > 0 then
local steps = QTY_SLIDER_STEPS or { 1, 4, 8, 12, 16, 24, 32, 48, 64, 80, 96, 112, 128, 160, 192, 224, 256 }
local nSteps = #steps
if tgtVal <= steps[1] then
sldRatio = 0
elseif tgtVal >= steps[nSteps] then
sldRatio = 1
else
for si = 1, nSteps - 1 do
local a, b = steps[si], steps[si + 1]
if tgtVal >= a and tgtVal <= b then
local frac = (b > a) and ((tgtVal - a) / (b - a)) or 0
sldRatio = ((si - 1) + frac) / math.max(1, nSteps - 1)
break
end
end
end
end
local sldCol = (tgtVal == 0) and colors.purple or colors.cyan
local bRow1 = ctrlY + 1
local bRow2 = ctrlY + 2
if useBig then
if tgtVal == 0 then
local lbl = tr("INF", "无限")
drawText(win, bx + math.floor((bigW - utf8Width(lbl)) / 2), ctrlY + 2, lbl, colors.magenta, colors.gray)
else
local s = tostring(tgtVal)
local sw = pxMeasureBigDigits(s)
if sw <= bigW then
pxDrawBigDigits(win, bx + math.floor((bigW - sw) / 2), ctrlY + 1, s, colors.yellow, colors.gray)
else
drawText(win, bx + math.floor(math.max(0, bigW - #s) / 2), ctrlY + 2, s, colors.yellow, colors.gray, bigW)
end
end
local cx = bx + bigW + 1
local cw = innerW - bigW - 1
local bw1 = math.max(3, math.floor((cw - 3) / 4))
pxDrawPill(win, btns, "t_m16", cx, bRow1, bw1, "-16", colors.lightGray, colors.pink, colors.gray)
pxDrawPill(win, btns, "t_m1", cx + bw1 + 1, bRow1, bw1, "-1", colors.lightGray, colors.orange, colors.gray)
pxDrawPill(win, btns, "t_p1", cx + (bw1 + 1) * 2, bRow1, bw1, "+1", colors.lightGray, colors.lime, colors.gray)
pxDrawPill(win, btns, "t_p16", cx + (bw1 + 1) * 3, bRow1, math.max(3, cw - (bw1 + 1) * 3), "+16", colors.lightGray, colors.yellow, colors.gray)
local bw2 = math.max(4, math.floor((cw - 2) / 3))
pxDrawPill(win, btns, "t_set16", cx, bRow2, bw2, "16", colors.lightGray, colors.white, colors.gray)
pxDrawPill(win, btns, "t_set64", cx + bw2 + 1, bRow2, bw2, "64", colors.lightGray, colors.white, colors.gray)
pxDrawPill(win, btns, "t_inf", cx + (bw2 + 1) * 2, bRow2, math.max(4, cw - (bw2 + 1) * 2), tr("Inf", "无限"), colors.blue, colors.yellow, colors.gray)
pxDrawSubBar(win, cx, ctrlY + 3, cw, sldRatio, sldCol, colors.lightGray, colors.gray, tgtVal > 0)
if type(btns) == "table" and cw >= 4 then
table.insert(btns, { id = "qty_slider", x1 = cx, y1 = ctrlY + 3, x2 = cx + cw - 1, y2 = ctrlY + 3 })
end
else
local bw1 = math.max(3, math.floor((innerW - 3) / 4))
pxDrawPill(win, btns, "t_m16", bx, bRow1, bw1, "-16", colors.lightGray, colors.pink, colors.gray)
pxDrawPill(win, btns, "t_m1", bx + bw1 + 1, bRow1, bw1, "-1", colors.lightGray, colors.orange, colors.gray)
pxDrawPill(win, btns, "t_p1", bx + (bw1 + 1) * 2, bRow1, bw1, "+1", colors.lightGray, colors.lime, colors.gray)
pxDrawPill(win, btns, "t_p16", bx + (bw1 + 1) * 3, bRow1, math.max(3, innerW - (bw1 + 1) * 3), "+16", colors.lightGray, colors.yellow, colors.gray)
local bw2 = math.max(4, math.floor((innerW - 2) / 3))
pxDrawPill(win, btns, "t_set16", bx, bRow2, bw2, "16", colors.lightGray, colors.white, colors.gray)
pxDrawPill(win, btns, "t_set64", bx + bw2 + 1, bRow2, bw2, "64", colors.lightGray, colors.white, colors.gray)
pxDrawPill(win, btns, "t_inf", bx + (bw2 + 1) * 2, bRow2, math.max(4, innerW - (bw2 + 1) * 2), tr("Inf", "无限"), colors.blue, colors.yellow, colors.gray)
pxDrawSubBar(win, bx, ctrlY + 3, innerW, sldRatio, sldCol, colors.lightGray, colors.gray, tgtVal > 0)
if type(btns) == "table" and innerW >= 4 then
table.insert(btns, { id = "qty_slider", x1 = bx, y1 = ctrlY + 3, x2 = bx + innerW - 1, y2 = ctrlY + 3 })
end
end
local bRow3 = ctrlY + 4
local destLbl = destIsChest and tr("Out: CHEST", "出货: 指定箱")
or tr("Out: STORAGE", "出货: 主仓库")
pxDrawPill(win, btns, "toggle_dest", bx, bRow3, innerW, destLbl,
destIsChest and colors.orange or colors.cyan, colors.black, colors.gray)
local startY = ctrlY + ctrlH - 1
local addW = math.floor((rightW - 1) * 0.44)
local goW = rightW - addW - 1
pxDrawPill(win, btns, "add_cart", rightX, startY, addW, tr("+Cart", "+加购"),
canStartSingle and colors.blue or colors.lightGray,
canStartSingle and colors.yellow or colors.brown, colors.black)
local playIco = ico("\16", "▶")
if hasCartOrders then
pxDrawPill(win, btns, "start_cart", rightX + addW + 1, startY, goW,
string.format("%s %s(%d)", playIco, tr("CART", "队列"), cartCount), colors.lime, colors.black, colors.black)
else
local startLabel = canStartSingle and (playIco .. " " .. tr("START", "开始"))
or (not hasStorage and tr("NO VLT", "无仓库") or tr("NO STN", "缺工位"))
pxDrawPill(win, btns, "start", rightX + addW + 1, startY, goW, startLabel,
canStartSingle and colors.lime or colors.red, canStartSingle and colors.black or colors.white, colors.black)
end
else
local listTop = 3
local modBarY = listTop
local modList = FN.getRecipeMods()
FN.fillRect(win, 1, modBarY, w, 1, colors.black)
FN.drawSlidingModBar(win, btns, modList, uiState.recipeModFilter or "fav", 1, w - 1, modBarY, {
btnPrefix = "rmod_",
prevId = "rmod_prev",
nextId = "rmod_cycle",
pickerId = "rmod_picker_toggle",
pickerOpen = uiState.recipeModPicker == true,
quickIds = { "fav", "all" },
pad = false,
labelFn = function(mid) return FN.getRecipeModLabel(mid) end,
bgFn = function(mid, isAct) return isAct and ((mid == "fav") and colors.yellow or colors.lime) or colors.gray end,
fgFn = function(_, isAct) return isAct and colors.black or colors.white end,
})
listTop = listTop + 1
local listRows = math.max(3, h - 9)
local totalPages = 1
local dispPage = 1
FN.fillRect(win, 1, listTop, w, listRows, colors.gray)
if uiState.recipeModPicker == true then
totalPages = FN.drawModPickerGrid(win, btns, modList, uiState.recipeModFilter or "fav", 1, listTop, w, listRows, uiState.page, {
btnPrefix = "rmod_",
quickIds = { "fav", "recent", "all" },
labelFn = function(mid) return FN.getRecipeModLabel(mid) end,
countMap = FN.getRecipeModCounts(),
searchQuery = uiState.menuSearch,
activeBg = colors.lime,
activeFg = colors.black,
})
dispPage = math.max(1, math.min(totalPages, uiState.page))
else
totalPages = math.max(1, math.ceil(math.max(1, #filtered) / listRows))
dispPage = math.max(1, math.min(totalPages, uiState.page))
if #filtered == 0 and (uiState.recipeModFilter or "fav") == "fav" then
drawText(win, 2, listTop, tr("No favorites yet", "暂无收藏配方"), colors.brown, colors.gray, w - 2)
drawButton(win, btns, "rmod_all", 2, listTop + 1, math.min(w - 2, 16), tr(" Browse All ", " 浏览全部配方 "), colors.blue, colors.white)
end
local startPos = (dispPage - 1) * listRows + 1
local endPos = math.min(#filtered, startPos + listRows - 1)
for pos = startPos, endPos do
local entry = filtered[pos]
local rec = entry.rec
local rowY = listTop + (pos - startPos)
local missing = getMissingStation(rec)
local isSel = (entry.idx == uiState.selectedIdx)
local rowBg = isSel and colors.blue or colors.gray
local meta = KIND_META[rec.kind] or { tag = "???", bg = colors.lightGray, fg = colors.white }
FN.fillRect(win, 1, rowY, w, 1, rowBg)
if isSel then drawText(win, 1, rowY, "\149", colors.orange, rowBg) end
drawText(win, 2, rowY, meta.tag, meta.fg, meta.bg)
drawText(win, 6, rowY, recLabel(rec), missing and colors.pink or (isSel and colors.yellow or colors.white), rowBg, w - 7)
drawText(win, w, rowY, missing and "!" or "\7", missing and colors.red or colors.lime, rowBg)
table.insert(btns, { id = "sel_" .. entry.idx, x1 = 1, y1 = rowY, x2 = w, y2 = rowY })
end
end
uiState._menuListRows = listRows
uiState._menuCols = 1
uiState._menuPerPage = listRows
uiState._menuTotalPages = totalPages
local navY = h - 4
FN.fillRect(win, 1, navY, w, 1, colors.lightGray)
drawButton(win, btns, "prev_page", 1, navY, 4, "\17", colors.blue, colors.white)
btns[#btns].maxPage = totalPages
local pStr = string.format("%d/%d", dispPage, totalPages)
drawText(win, math.floor((w - #pStr) / 2) + 1, navY, pStr, colors.white, colors.lightGray)
drawButton(win, btns, "next_page", w - 3, navY, 4, "\16", colors.blue, colors.white)
btns[#btns].maxPage = totalPages
local tgtY = h - 3
local tgtStr = uiState.targetStock == 0 and tr("Inf", "无限") or tostring(uiState.targetStock)
drawText(win, 1, tgtY, "Q:" .. tgtStr, colors.yellow, colors.black)
local bx = math.max(7, w - 19)
drawButton(win, btns, "t_m16", bx, tgtY, 4, "-16", colors.red, colors.white)
drawButton(win, btns, "t_m1", bx + 5, tgtY, 3, "-1", colors.orange, colors.black)
drawButton(win, btns, "t_p1", bx + 9, tgtY, 3, "+1", colors.lime, colors.black)
drawButton(win, btns, "t_p16", bx + 13, tgtY, 4, "+16", colors.green, colors.white)
drawButton(win, btns, "t_inf", bx + 18, tgtY, 2, "I", colors.purple, colors.white)
local destY = h - 2
drawButton(win, btns, "toggle_dest", 1, destY, w,
destIsChest and tr("Out: DESIGNATED CHEST", "出货: 指定出货箱") or tr("Out: MAIN STORAGE", "出货: 主仓库"),
destIsChest and colors.orange or colors.cyan, colors.black)
local actY = h
local addW = math.floor(w * 0.40)
drawButton(win, btns, "add_cart", 1, actY, addW, tr("+Cart", "+加购"), colors.purple, colors.white)
if hasCartOrders then
drawButton(win, btns, "start_cart", addW + 2, actY, w - addW - 1,
string.format("\16 %s(%d)", tr("CART", "队列"), cartCount), colors.green, colors.white)
else
drawButton(win, btns, "start", addW + 2, actY, w - addW - 1,
canStartSingle and tr("\16 START", "\16 生产") or tr("MISS", "缺机"),
canStartSingle and colors.green or colors.red, colors.white)
end
return
end
FN.fillRect(win, 1, h, w, 1, colors.gray)
if uiState.toast ~= "" and os.clock() < uiState.toastUntil then
local tBg = (uiState.toastLevel == "err") and colors.red or colors.gray
local tFg = (uiState.toastLevel == "err") and colors.white or ((uiState.toastLevel == "warn") and colors.orange or colors.lime)
if tBg ~= colors.gray then FN.fillRect(win, 1, h, w, 1, tBg) end
drawText(win, 2, h, "\7 " .. uiState.toast, tFg, tBg, w - 3)
else
local logLbl = tr("Log", "日志")
local logW = math.max(4, utf8Width(logLbl) + 2)
drawButton(win, btns, "open_history", w - logW + 1, h, logW, logLbl, colors.lightGray, colors.yellow)
local hintAuto = tr("P:Auto", "P:被动")
local hintCart = tr("C:Cart", "C:车")
local hintTotalW = utf8Width(hintAuto) + 1 + utf8Width(hintCart) + 1
local rightLimit = w - logW
if w - logW - hintTotalW > 16 then
local hx1 = w - logW - hintTotalW
local aw = utf8Width(hintAuto)
local hx2 = hx1 + aw + 1
local cw = utf8Width(hintCart)
drawText(win, hx1, h, hintAuto, colors.lightGray, colors.gray)
drawText(win, hx2, h, hintCart, colors.lightGray, colors.gray)
table.insert(btns, { id = "open_auto", x1 = hx1, y1 = h, x2 = hx1 + aw - 1, y2 = h })
table.insert(btns, { id = "open_cart", x1 = hx2, y1 = h, x2 = hx2 + cw - 1, y2 = h })
rightLimit = hx1 - 1
end
local curX = 2
local vltTxt = string.format("%s:%d", tr("Vlt", "仓"), FN.getStorageCount())
local vltW = utf8Width(vltTxt)
if curX + vltW <= rightLimit then
drawText(win, curX, h, vltTxt, colors.brown, colors.gray)
table.insert(btns, { id = "open_vault", x1 = curX, y1 = h, x2 = curX + vltW - 1, y2 = h })
curX = curX + vltW + 1
end
local tnkTxt = string.format("%s:%d", tr("Tnk", "罐"), FN.getTankCount())
local tnkW = utf8Width(tnkTxt)
if curX + tnkW <= rightLimit then
drawText(win, curX, h, tnkTxt, colors.brown, colors.gray)
table.insert(btns, { id = "open_vault_fld", x1 = curX, y1 = h, x2 = curX + tnkW - 1, y2 = h })
curX = curX + tnkW + 1
end
if uiState.autoEnabled then
local autoTxt = string.format("%s:%d", tr("Auto", "被动"), #uiState.autoRules)
local autoW = utf8Width(autoTxt)
if curX + autoW <= rightLimit then
drawText(win, curX, h, autoTxt, colors.brown, colors.gray)
table.insert(btns, { id = "open_auto", x1 = curX, y1 = h, x2 = curX + autoW - 1, y2 = h })
curX = curX + autoW + 1
end
end
if wirelessModem then
if curX + 2 <= rightLimit then
drawText(win, curX, h, "WL", colors.brown, colors.gray)
curX = curX + 3
end
end
local kin = uiState.kinetic
if kin and kin.hasAny then
local kParts = {}
local kCol = colors.lime
if #(kin.stressList or {}) > 0 then
if kin.over then
table.insert(kParts, tr("SU:OVER!", "应力:过载!"))
kCol = colors.red
else
table.insert(kParts, string.format("SU:%d%%", kin.maxPct or 0))
if (kin.maxPct or 0) >= 85 then kCol = colors.red
elseif (kin.maxPct or 0) >= 70 then kCol = colors.orange end
end
end
local showRpm = (kin.mainRaw ~= nil) and kin.mainRaw or kin.mainRpm
if showRpm ~= nil then
local rStr = (showRpm == math.floor(showRpm)) and tostring(math.floor(showRpm)) or string.format("%.1f", showRpm)
table.insert(kParts, rStr .. "RPM")
if showRpm < 0 and kCol == colors.lime then kCol = colors.orange end
end
local kTxt = table.concat(kParts, " ")
local kW = utf8Width(kTxt)
if kW > 0 and curX + kW <= rightLimit then
drawText(win, curX, h, kTxt, kCol, colors.gray)
table.insert(btns, { id = "open_vault_kin", x1 = curX, y1 = h, x2 = curX + kW - 1, y2 = h })
curX = curX + kW + 1
end
end
local _, lowAlerts = FN.getStockAlertLists()
if #lowAlerts > 0 then
local aTxt = string.format("!%s:%d", tr("Low", "缺矿"), #lowAlerts)
local aW = utf8Width(aTxt)
if curX + aW <= rightLimit then
drawText(win, curX, h, aTxt, colors.orange, colors.gray)
table.insert(btns, { id = "open_vault_alrt", x1 = curX, y1 = h, x2 = curX + aW - 1, y2 = h })
end
end
end
end
function FN.renderCart(win, w, h, btns)
win.setBackgroundColor(colors.black)
win.setTextColor(colors.white)
win.clear()
local orders, totalPcs = FN.getCartTotals()
local destIsChest = (uiState.outputDest == "chest" and FN.hasOutputChest())
FN.fillRect(win, 1, 1, w, 1, colors.purple)
drawText(win, 2, 1, string.format("\7 %s (%d)", tr("CART", "购物车"), orders), colors.white, colors.purple, w - 14)
drawButton(win, btns, "cart_clear", w - 11, 1, 5, tr("Clr", "清空"), colors.red, colors.white)
drawButton(win, btns, "close_cart", w - 5, 1, 5, tr("Back", "返回"), colors.blue, colors.white)
local padX = (w >= 40) and 2 or 1
local cardW = w - (padX - 1) * 2
local listTop = 3
local listH = math.max(5, h - 6)
FN.fillRect(win, padX, listTop, cardW, listH, colors.gray)
drawCardHeader(win, padX, listTop, cardW, tr(" QUEUE", " 待产队列"), string.format("%d", totalPcs), colors.yellow, colors.purple)
local listRows = math.max(2, listH - 2)
local totalPages = math.max(1, math.ceil(math.max(1, orders) / listRows))
if uiState.cartPage > totalPages then uiState.cartPage = totalPages end
if uiState.cartPage < 1 then uiState.cartPage = 1 end
if orders == 0 then
drawText(win, padX + 2, listTop + 2, tr("Cart is empty.", "购物车为空，请在主菜单点 +加购"), colors.brown, colors.gray, cardW - 4)
else
local sIdx = (uiState.cartPage - 1) * listRows + 1
local eIdx = math.min(orders, sIdx + listRows - 1)
for i = sIdx, eIdx do
local entry = uiState.cart[i]
local rec = RECIPES[entry.recIdx]
local rowY = listTop + 1 + (i - sIdx)
local meta = rec and KIND_META[rec.kind] or { tag = "???", bg = colors.lightGray, fg = colors.white }
local rowBg = ((i % 2) == 0) and colors.gray or colors.black
FN.fillRect(win, padX, rowY, cardW, 1, rowBg)
if cardW >= 34 then drawText(win, padX + 1, rowY, meta.tag, meta.fg, meta.bg) end
local nameX = (cardW >= 34) and (padX + 5) or (padX + 1)
local ctrlRight = padX + cardW - 1
local delW = (cardW >= 34) and 3 or 1
local pmW = (cardW >= 34) and 3 or 1
local delX = ctrlRight - delW + 1
local plusX = delX - pmW - 1
local qtyStr = string.format("x%d", entry.qty)
local qtyX = plusX - #qtyStr - 1
local minusX = qtyX - pmW - 1
drawText(win, nameX, rowY, rec and recLabel(rec) or "?", colors.white, rowBg, math.max(3, minusX - nameX - 1))
drawButton(win, btns, "c_sub_" .. i, minusX, rowY, pmW, "-", colors.orange, colors.black)
drawText(win, qtyX, rowY, qtyStr, colors.yellow, rowBg)
drawButton(win, btns, "c_add_" .. i, plusX, rowY, pmW, "+", colors.lime, colors.black)
drawButton(win, btns, "c_del_" .. i, delX, rowY, delW, "X", colors.red, colors.white)
end
end
local navY = listTop + listH - 1
FN.fillRect(win, padX, navY, cardW, 1, colors.lightGray)
drawButton(win, btns, "c_prev", padX, navY, 4, "\17", uiState.cartPage > 1 and colors.blue or colors.gray, colors.white)
local pStr = string.format("%d/%d", uiState.cartPage, totalPages)
drawText(win, padX + math.floor((cardW - #pStr) / 2), navY, pStr, colors.white, colors.lightGray)
drawButton(win, btns, "c_next", padX + cardW - 4, navY, 4, "\16", uiState.cartPage < totalPages and colors.blue or colors.gray, colors.white)
local destY = h - 2
local halfW = math.floor((cardW - 1) / 2)
drawButton(win, btns, "dest_storage", padX, destY, halfW,
(not destIsChest and "\7 " or "") .. tr("STORAGE", "主仓库"),
not destIsChest and colors.cyan or colors.gray,
not destIsChest and colors.black or colors.brown)
local chestLbl = FN.hasOutputChest()
and ((destIsChest and "\7 " or "") .. tr("CHEST", "指定出货箱"))
or tr("CHEST(No)", "出货箱(未设)")
drawButton(win, btns, "dest_chest", padX + halfW + 1, destY, cardW - halfW - 1,
chestLbl,
destIsChest and colors.orange or colors.gray,
destIsChest and colors.black or colors.brown)
local canRunCart = (orders > 0) and (FN.getStorageCount() > 0)
local startLbl = canRunCart
and string.format("\16 %s (%d -> %s)", tr("CRAFT ALL", "批量生产"), orders, getActiveDestLabel())
or tr("CART EMPTY", "购物车为空")
drawButton(win, btns, "start_cart", padX, h, cardW, startLbl,
canRunCart and colors.green or colors.lightGray,
canRunCart and colors.white or colors.brown)
end
function FN.renderAuto(win, w, h, btns)
win.setBackgroundColor(colors.black)
win.setTextColor(colors.white)
win.clear()
local hdrBg = uiState.autoEnabled and colors.green or colors.blue
FN.fillRect(win, 1, 1, w, 1, hdrBg)
drawText(win, 2, 1, "\7 " .. tr("PASSIVE AUTO-STOCK", "被动自动补货面板"), colors.white, hdrBg, w - 16)
drawButton(win, btns, "auto_master", w - 12, 1, 6,
uiState.autoEnabled and tr("ON", "已开") or tr("OFF", "已关"),
uiState.autoEnabled and colors.lime or colors.red,
uiState.autoEnabled and colors.black or colors.white)
drawButton(win, btns, "close_auto", w - 5, 1, 5, tr("Back", "返回"), colors.lightGray, colors.white)
local padX = (w >= 40) and 2 or 1
local cardW = w - (padX - 1) * 2
local listTop = 3
local listH = math.max(5, h - 6)
FN.fillRect(win, padX, listTop, cardW, listH, colors.gray)
drawCardHeader(win, padX, listTop, cardW,
tr(" MONITORED RULES", " 自动补货阈值列表"),
string.format("%ds", CONFIG.AUTO_CHECK_INTERVAL or 5), colors.cyan, colors.lime)
local listRows = math.max(2, listH - 2)
local ruleCnt = #uiState.autoRules
local totalPages = math.max(1, math.ceil(math.max(1, ruleCnt) / listRows))
if uiState.autoPage > totalPages then uiState.autoPage = totalPages end
if uiState.autoPage < 1 then uiState.autoPage = 1 end
if ruleCnt == 0 then
drawText(win, padX + 2, listTop + 2, tr("No passive rules yet.", "暂无被动补货规则"), colors.brown, colors.gray, cardW - 4)
drawText(win, padX + 2, listTop + 3, tr("Tap button below to add selected item.", "点击下方按钮即可添加当前选中配方"), colors.lightGray, colors.gray, cardW - 4)
else
local sIdx = (uiState.autoPage - 1) * listRows + 1
local eIdx = math.min(ruleCnt, sIdx + listRows - 1)
for i = sIdx, eIdx do
local rule = uiState.autoRules[i]
local rec = RECIPE_BY_NAME[rule.recipeName]
local rowY = listTop + 1 + (i - sIdx)
local rowBg = ((i % 2) == 0) and colors.gray or colors.black
FN.fillRect(win, padX, rowY, cardW, 1, rowBg)
drawButton(win, btns, "a_tog_" .. i, padX + 1, rowY, 3,
rule.enabled and "ON" or "--",
rule.enabled and colors.lime or colors.lightGray,
rule.enabled and colors.black or colors.brown)
local curStk = rec and FN.getCachedStock(rec.output) or 0
local low = curStk < rule.minStock
local stkStr = string.format("%d/%d", curStk, rule.minStock)
local ctrlRight = padX + cardW - 1
local delW = (cardW >= 38) and 3 or 1
local pmW = (cardW >= 38) and 3 or 1
local delX = ctrlRight - delW + 1
local plusX = delX - pmW - 1
local stkX = plusX - #stkStr - 1
local minusX = stkX - pmW - 1
drawText(win, padX + 5, rowY, recLabel(rule.recipeName),
rule.enabled and colors.white or colors.brown, rowBg, math.max(4, minusX - (padX + 6)))
drawButton(win, btns, "a_sub_" .. i, minusX, rowY, pmW, "-", colors.orange, colors.black)
drawText(win, stkX, rowY, stkStr, low and colors.orange or colors.lime, rowBg)
drawButton(win, btns, "a_add_" .. i, plusX, rowY, pmW, "+", colors.lime, colors.black)
drawButton(win, btns, "a_del_" .. i, delX, rowY, delW, "X", colors.red, colors.white)
end
end
local navY = listTop + listH - 1
FN.fillRect(win, padX, navY, cardW, 1, colors.lightGray)
drawButton(win, btns, "a_prev", padX, navY, 4, "\17", uiState.autoPage > 1 and colors.blue or colors.gray, colors.white)
local pStr = string.format("%d/%d", uiState.autoPage, totalPages)
drawText(win, padX + math.floor((cardW - #pStr) / 2), navY, pStr, colors.white, colors.lightGray)
drawButton(win, btns, "a_next", padX + cardW - 4, navY, 4, "\16", uiState.autoPage < totalPages and colors.blue or colors.gray, colors.white)
local selRec = RECIPES[uiState.selectedIdx]
local addMin = (uiState.targetStock > 0) and uiState.targetStock or (CONFIG.DEFAULT_TARGET or 16)
local addLbl = selRec
and string.format("+ %s %s (>= %d)", tr("Add", "添加"), recLabel(selRec), addMin)
or tr("Select a recipe first", "请先在主菜单选择配方")
drawButton(win, btns, "auto_add_sel", padX, h - 2, cardW, addLbl, colors.purple, colors.white)
local checkLbl = uiState.autoEnabled
and tr("\16 CHECK & RESTOCK NOW", "\16 立即巡检并补货")
or tr("ENABLE PASSIVE AUTO-STOCK", "开启被动自动补货总开关")
drawButton(win, btns, uiState.autoEnabled and "auto_check_now" or "auto_master", padX, h, cardW, checkLbl,
uiState.autoEnabled and colors.green or colors.orange,
uiState.autoEnabled and colors.white or colors.black)
end
local SPINNERS = { "|", "/", "-", "\\" }
function FN.getStatusColor(st, stopping)
if stopping then return colors.orange, colors.black end
if st == "Target Reached!" or st == "Cart Completed!" then return colors.cyan, colors.black end
if st == "Storage Full!" or st == "Output Chest Full!" or st:sub(1, 5) == "Need:" or st:find("Low ") or st:find("Err") or st:find("Wrong") then
return colors.red, colors.white
end
if st:find("Burner") or st:find("Superheat") or st == "Cleaning stations..." then
return colors.orange, colors.black
end
return colors.lime, colors.black
end
function FN.renderRun(win, w, h, btns)
win.setBackgroundColor(colors.black)
win.setTextColor(colors.white)
win.clear()
uiState.spinFrame = (uiState.spinFrame % #SPINNERS) + 1
local spin = uiState.stopRequested and "!" or SPINNERS[uiState.spinFrame]
local isReached = (uiState.status == "Target Reached!" or uiState.status == "Cart Completed!")
local hdrBg = uiState.stopRequested and colors.orange
or (isReached and colors.cyan
or (uiState.autoActive and colors.blue or colors.lime))
local hdrFg = (hdrBg == colors.blue) and colors.yellow or colors.black
FN.fillRect(win, 1, 1, w, 1, hdrBg)
local orderTag = uiState.autoActive and tr("[AUTO] ", "[被动] ")
or (uiState.cartActive and string.format("[%d/%d] ", uiState.cartOrderIdx, uiState.cartOrderTot) or "")
local hdrTitle = string.format(" %s %s%s", spin, orderTag, recLabel(uiState.mainTask))
local elapsedVal = (role == "remote") and uiState.elapsedSec or (os.clock() - (uiState.runStartTime or os.clock()))
local elapsedStr = formatDuration(elapsedVal) .. " "
local minLbl = tr("Dock", "收起后台")
local minW = utf8Width(minLbl) + 2
local minX = w - #elapsedStr - minW - 1
if minX > 12 then
drawText(win, 1, 1, hdrTitle, hdrFg, hdrBg, minX - 2)
pxDrawPill(win, btns, "run_minimize", minX, 1, minW, minLbl, colors.black, colors.white, hdrBg)
else
drawText(win, 1, 1, hdrTitle, hdrFg, hdrBg, w - #elapsedStr - 1)
end
drawText(win, w - #elapsedStr + 1, 1, elapsedStr, hdrFg, hdrBg)
local padX = (w >= 40) and 2 or 1
local cardW = w - (padX - 1) * 2
local progY = 3
FN.fillRect(win, padX, progY, cardW, 3, colors.gray)
local tgt = uiState.runGoal
local pctText = ""
local ratio = 0
if tgt > 0 then
ratio = math.min(1, math.max(0, uiState.runCount / tgt))
pctText = string.format("%d%%", math.floor(ratio * 100))
else
pctText = tr("INF", "无限")
end
local progTitle = uiState.autoActive and tr(" AUTO RESTOCK", " 被动补货进度")
or (uiState.cartActive and tr(" CART PROGRESS", " 购物车进度") or tr(" PRODUCTION", " 生产进度"))
drawCardHeader(win, padX, progY, cardW, progTitle, pctText,
tgt > 0 and (ratio >= 1 and colors.cyan or colors.lime) or colors.magenta)
local barX = padX + 1
local barW = math.max(4, cardW - 2)
local barY = progY + 1
if tgt > 0 then
pxDrawSubBar(win, barX, barY, barW, ratio, ratio >= 1 and colors.cyan or colors.lime, colors.lightGray, colors.gray, true)
else
pxDrawSubBar(win, barX, barY, barW, 0, colors.purple, colors.lightGray, colors.gray, false)
local segW = math.max(3, math.floor(barW / 4))
local offset = (uiState.spinFrame * 2) % math.max(1, barW - segW + 1)
pxDrawSubBar(win, barX + offset, barY, segW, 1, colors.purple, colors.lightGray, colors.gray, false)
end
local tgtStr = tgt == 0 and tr("Inf", "无限") or tostring(tgt)
local cntLbl = (uiState.runCountMode == "crafted") and tr("Done", "已产") or tr("Stk", "库存")
drawText(win, padX + 1, progY + 2, string.format("%s:%d/%s", cntLbl, uiState.runCount, tgtStr), colors.white, colors.gray)
local destTag = getActiveDestLabel() .. " x" .. tostring(uiState.currentBatch or 1)
drawText(win, padX + cardW - utf8Width(destTag) - 1, progY + 2, destTag,
(not uiState.autoActive and uiState.outputDest == "chest" and FN.hasOutputChest()) and colors.orange or colors.brown, colors.gray)
local pipeY = 7
if h >= 16 then
local kpiY = 7
local gap = 1
local kW = math.floor((cardW - gap * 2) / 3)
local kW3 = cardW - kW * 2 - gap * 2
local function drawKpi(x, kw, label, val, valFg)
FN.fillRect(win, x, kpiY, kw, 2, colors.gray)
drawText(win, x + 1, kpiY, label, colors.brown, colors.gray, kw - 2)
drawText(win, x + 1, kpiY + 1, tostring(val), valFg, colors.gray, kw - 2)
end
if uiState.cartActive then
drawKpi(padX, kW, tr("ORDER", "订单"), string.format("%d/%d", uiState.cartOrderIdx, uiState.cartOrderTot), colors.purple)
else
drawKpi(padX, kW, cntLbl, uiState.runCount, colors.cyan)
end
drawKpi(padX + kW + gap, kW, tr("OK", "成功"), uiState.success, colors.lime)
drawKpi(padX + (kW + gap) * 2, kW3, tr("FAIL", "失败"), uiState.fail, uiState.fail > 0 and colors.red or colors.brown)
pipeY = 10
end
local stopBtnH = (h >= 16) and 2 or 1
local stopBtnY = h - stopBtnH + 1
local pipeH = math.max(4, stopBtnY - pipeY - 1)
FN.fillRect(win, padX, pipeY, cardW, pipeH, colors.gray)
drawCardHeader(win, padX, pipeY, cardW, tr(" PIPELINE", " 产线状态"), nil)
local stBg, stFg = FN.getStatusColor(uiState.status, uiState.stopRequested)
local stDisplay = CONFIG.ENABLE_CN_UI and translateStatusCn(uiState.status) or uiState.status
local valX = padX + (cardW >= 32 and 9 or 6)
drawText(win, padX + 1, pipeY + 1, tr("Status  ", "状态:   "), colors.brown, colors.gray)
drawText(win, valX, pipeY + 1, " " .. tostring(stDisplay) .. " ", stFg, stBg, cardW - (valX - padX) - 1)
drawText(win, padX + 1, pipeY + 2, tr("SubTask ", "子任务: "), colors.brown, colors.gray)
drawText(win, valX, pipeY + 2, uiState.subTask, colors.yellow, colors.gray, cardW - (valX - padX) - 1)
drawText(win, padX + 1, pipeY + 3, tr("Step    ", "步骤:   "), colors.brown, colors.gray)
drawText(win, valX, pipeY + 3, uiState.progress, colors.cyan, colors.gray, cardW - (valX - padX) - 1)
local logStart = pipeY + 5
local logMax = pipeY + pipeH - 1
if logStart <= logMax then
drawText(win, padX + 1, pipeY + 4, string.rep("\140", cardW - 2), colors.lightGray, colors.gray)
for i = 1, math.min(#uiState.logs, logMax - logStart + 1) do
local entry = uiState.logs[i]
drawText(win, padX + 1, logStart + i - 1, entry.ts .. " " .. entry.msg, colors.brown, colors.gray, cardW - 2)
end
end
drawButton(win, btns, "stop", padX, stopBtnY, cardW,
uiState.stopRequested and tr("CANCELLING & EVACUATING...", "正在取消并吸出残留物品...") or (ico("", "■ ") .. tr("CANCEL & EVACUATE (Q/Esc)", "取消生产并吸出物品 (Q/Esc)")),
uiState.stopRequested and colors.orange or colors.red, uiState.stopRequested and colors.black or colors.white, stopBtnH)
end
local lastRenderErr = {}
renderTo = function(key, target, renderFn, extraArg)
if not target then return end
local win, w, h
local btns = {}
local ok, err = pcall(function()
win, w, h = FN.getBuffer(key, target)
win.setVisible(false)
renderFn(win, w, h, btns, extraArg)
win.setVisible(true)
end)
if ok then
lastRenderErr[key] = nil
else
local msg = tostring(err)
pcall(function()
if win then
win.setVisible(true)
win.setCursorPos(1, h or 1)
win.setBackgroundColor(colors.red)
win.setTextColor(colors.white)
local line = " UI ERR: " .. msg
win.write(line:sub(1, w or #line) .. string.rep(" ", math.max(0, (w or 0) - #line)))
end
end)
if lastRenderErr[key] ~= msg then
lastRenderErr[key] = msg
pcall(FN.recordFactoryLog, "界面", "[" .. key .. "] " .. msg, "err")
end
end
if key == "term" then
uiState.termButtons = btns
elseif key == "vaultMon" then
uiState.vaultMonButtons = btns
else
uiState.monButtons = btns
end
end
local function formatCount(n)
if n >= 100000 then return string.format("%.0fk", n / 1000) end
if n >= 10000 then return string.format("%.1fk", n / 1000) end
return tostring(n)
end
function FN.formatMb(mb)
if mb >= 1000000 then return string.format("%.1fM", mb / 1000000) end
if mb >= 1000 then return string.format("%.1fB", mb / 1000) end
return tostring(mb) .. "mB"
end
function FN.getFluidColor(id)
local low = (id or ""):lower()
if low:find("lava") then return colors.orange end
if low:find("water") then return colors.cyan end
if low:find("milk") then return colors.white end
if low:find("exp") then return colors.lime end
if low:find("honey") or low:find("oil") then return colors.yellow end
if low:find("choc") then return colors.brown end
return colors.magenta
end
function FN.getVaultSubFolders()
local mFilter = uiState.vaultModFilter or "all"
local recentSet = nil
if mFilter == "__vrecent__" then
recentSet = {}
for _, rid in ipairs(uiState.vaultRecent or {}) do recentSet[rid] = true end
end
local counts, total = {}, 0
for _, it in ipairs(uiState.vaultItems) do
local matchMod = (mFilter == "all")
or (mFilter == "__vfav__" and uiState.vaultFavs and uiState.vaultFavs[it.id] == true)
or (mFilter == "__vrecent__" and recentSet and recentSet[it.id] == true)
or (it.mod == mFilter)
if matchMod then
local sc = it.subcat or FN.getRecipeSubCat({ output = it.id })
counts[sc] = (counts[sc] or 0) + 1
total = total + 1
end
end
local order = { "tech", "mat", "tools", "decor", "build", "food", "misc" }
local folders = {}
if total > 0 then table.insert(folders, { id = "__ALL__", count = total }) end
for _, sc in ipairs(order) do
if (counts[sc] or 0) > 0 then table.insert(folders, { id = sc, count = counts[sc] }) end
end
return folders
end
function FN.getFilteredVaultItems()
local q = uiState.vaultSearch:lower()
local mFilter = uiState.vaultModFilter or "all"
local scFilter = uiState.vaultSubCat
local out = {}
if mFilter == "__vrecent__" then
local byId = {}
for _, it in ipairs(uiState.vaultItems) do byId[it.id] = it end
for _, rid in ipairs(uiState.vaultRecent or {}) do
local it = byId[rid]
if it then
local okSub = true
if q == "" and (not uiState.vaultTopHogs) and scFilter and scFilter ~= "FOLDERS" and scFilter ~= "__ALL__" then
okSub = ((it.subcat or FN.getRecipeSubCat({ output = it.id })) == scFilter)
end
local okQ = (q == "") or it.name:lower():find(q, 1, true) or it.id:lower():find(q, 1, true) or FN.toPinyinInitials(it.name):find(q, 1, true)
if okSub and okQ then
table.insert(out, it)
end
end
end
else
for _, it in ipairs(uiState.vaultItems) do
local okMod = (mFilter == "all")
or (mFilter == "__vfav__" and uiState.vaultFavs and uiState.vaultFavs[it.id] == true)
or (it.mod == mFilter)
local okSub = true
if q == "" and (not uiState.vaultTopHogs) and scFilter and scFilter ~= "FOLDERS" and scFilter ~= "__ALL__" then
okSub = ((it.subcat or FN.getRecipeSubCat({ output = it.id })) == scFilter)
end
local okQ = (q == "") or it.name:lower():find(q, 1, true) or it.id:lower():find(q, 1, true) or FN.toPinyinInitials(it.name):find(q, 1, true)
if okMod and okSub and okQ then
table.insert(out, it)
end
end
end
if uiState.vaultTopHogs then
table.sort(out, function(a, b)
local sa, sb = a.slots or 1, b.slots or 1
if sa == sb then
if a.count == b.count then return a.name:lower() < b.name:lower() end
return a.count > b.count
end
return sa > sb
end)
local top = {}
for i = 1, math.min(10, #out) do top[i] = out[i] end
return top
end
return out
end
renderVault = function(win, w, h, btns, isSideScreen)
win.setBackgroundColor(colors.black)
win.setTextColor(colors.white)
win.clear()
local tab = isSideScreen and (uiState.secVaultSubTab or "storage") or uiState.vaultSubTab
local isStr = (tab == "storage")
local isFld = (tab == "fluids")
local isCap = (tab == "capacity")
local isKit = (tab == "kits")
local totPct = (uiState.vaultTotal > 0) and math.min(100, math.floor((uiState.vaultUsed / uiState.vaultTotal) * 100 + 0.5)) or 0
local kin = uiState.kinetic or {}
local kinWarn = kin.hasAny and (kin.over or (kin.maxPct or 0) >= 85)
local allAlerts, lowAlerts = FN.getStockAlertLists()
local lowWarn = (#lowAlerts > 0)
local capWarn = (totPct >= 85) or kinWarn or lowWarn
FN.fillRect(win, 1, 1, w, 1, colors.black)
local tw = (w >= 56) and 9 or ((w >= 44) and 7 or 5)
drawButton(win, btns, "v_tab_str", 2, 1, tw, (tw >= 9) and tr("STORAGE", "全仓检索") or tr("ITEM", "全仓"),
isStr and colors.lime or colors.gray, isStr and colors.black or colors.brown)
drawButton(win, btns, "v_tab_fld", 2 + tw + 1, 1, tw, (tw >= 9) and tr("FLUIDS", "流体监控") or tr("FLD", "流体"),
isFld and colors.cyan or colors.gray, isFld and colors.black or colors.brown)
local capLbl = (tw >= 9) and (capWarn and tr("CAP!", "容量理仓!") or tr("CAPACITY", "容量理仓")) or tr(capWarn and "CAP!" or "CAP", capWarn and "容量!" or "容量")
local capBg = isCap and (capWarn and colors.red or colors.orange) or (capWarn and colors.red or colors.gray)
local capFg = (capBg == colors.red) and colors.white or (isCap and colors.black or colors.brown)
drawButton(win, btns, "v_tab_cap", 2 + (tw + 1) * 2, 1, tw, capLbl, capBg, capFg)
drawButton(win, btns, "v_tab_kit", 2 + (tw + 1) * 3, 1, tw, (tw >= 9) and tr("LOADOUT", "施工套装") or tr("KITS", "套装"),
isKit and colors.purple or colors.gray, isKit and colors.white or colors.brown)
if isSideScreen then
drawButton(win, btns, "v_refresh", w - 6, 1, 6, tr("Scan", "刷新"), colors.lightGray, colors.white)
else
drawButton(win, btns, "v_refresh", w - 11, 1, 5, tr("Scan", "刷新"), colors.lightGray, colors.white)
drawButton(win, btns, "close_vault", w - 5, 1, 5, tr("Back", "返回"), colors.blue, colors.yellow)
end
if isStr then
local searchW = math.max(12, w - 18)
local sbBg = uiState.vaultSearching and colors.blue or colors.gray
local sbTxt = (uiState.vaultSearch == "")
and (uiState.vaultSearching and tr("Type keyword..._", "输入拼音/中/英文..._") or (ico("/", "⌕ ") .. tr("Search (/)", "点此或按 / 搜索")))
or (uiState.vaultSearch .. (uiState.vaultSearching and "_" or ""))
drawButton(win, btns, "v_focus_search", 2, 2, searchW, sbTxt, sbBg,
uiState.vaultSearch == "" and (uiState.vaultSearching and colors.yellow or colors.brown) or colors.white)
if uiState.vaultSearch ~= "" then
drawButton(win, btns, "v_clear_search", 2 + searchW + 1, 2, 3, "X", colors.red, colors.white)
end
local sortLbl = (uiState.vaultSort == "count") and tr("Qty v", "数量↓")
or ((uiState.vaultSort == "slots") and tr("Slot v", "占格↓") or tr("Name", "名称"))
drawButton(win, btns, "v_toggle_sort", w - 8, 2, 8, sortLbl, colors.lightGray, colors.yellow)
local hogLbl = uiState.vaultTopHogs and tr("Top10*", "大户*") or tr("Top10", "大户")
local hogW = utf8Width(hogLbl) + 2
local vCatOn = (uiState.vaultSubCat ~= nil)
local vCatLbl = vCatOn and tr("Dirs*", "分类*") or tr("Dirs", "分类")
local vCatW = utf8Width(vCatLbl) + 2
local rightReserved = hogW + vCatW + 2
drawButton(win, btns, "v_top_hogs", w - hogW, 3, hogW, hogLbl,
uiState.vaultTopHogs and colors.orange or colors.gray,
uiState.vaultTopHogs and colors.black or colors.pink)
drawButton(win, btns, "v_cat_toggle", w - hogW - vCatW - 1, 3, vCatW, vCatLbl,
vCatOn and colors.lime or colors.gray,
vCatOn and colors.black or colors.white)
local vMods = uiState.vaultMods or { "__vfav__", "__vrecent__", "all" }
FN.drawSlidingModBar(win, btns, vMods, uiState.vaultModFilter or "all", 2, w - rightReserved - 1, 3, {
btnPrefix = "v_mod_set_",
prevId = "v_mod_prev",
nextId = "v_mod_filter",
pickerId = "v_mod_picker_toggle",
pickerOpen = uiState.vaultModPicker == true,
quickIds = { "__vfav__", "__vrecent__", "all" },
pad = true,
labelFn = function(mid)
if mid == "__vfav__" then return tr("*Pin", "★常用") end
if mid == "__vrecent__" then return tr("Recent", "最近") end
if mid == "all" then return tr("All", "全部") end
return FN.getRecipeModLabel(mid)
end,
bgFn = function(mid, isAct)
if not isAct then return colors.gray end
if mid == "__vfav__" then return colors.yellow end
if mid == "__vrecent__" then return colors.purple end
return colors.cyan
end,
fgFn = function(mid, isAct)
if not isAct then
if mid == "__vfav__" then return colors.yellow end
return colors.white
end
if mid == "__vrecent__" then return colors.white end
return colors.black
end,
})
local filtered = FN.getFilteredVaultItems()
local selItem = nil
for _, it in ipairs(filtered) do
if it.id == uiState.vaultSelId then selItem = it break end
end
if not selItem and #filtered > 0 then
selItem = filtered[1]
uiState.vaultSelId = selItem.id
end
local topY = 4
local bodyH = h - 5
if w >= 48 then
local leftX = 2
local leftW = math.floor((w - 3) * 0.56)
local rightX = leftX + leftW + 1
local rightW = w - rightX
FN.fillRect(win, leftX, topY, leftW, bodyH, colors.gray)
drawCardHeader(win, leftX, topY, leftW, tr(" VAULT ITEMS", " 仓储物品"),
string.format("%d/%d", uiState.vaultUsed, uiState.vaultTotal), colors.brown, colors.lime)
local vHasQ = (uiState.vaultSearch ~= "")
local vShowFolders = (not vHasQ) and (not uiState.vaultTopHogs) and (uiState.vaultSubCat == "FOLDERS")
local vListTop = topY + 1
local listRows = math.max(3, bodyH - 2)
if (not vShowFolders) and (not vHasQ) and (not uiState.vaultTopHogs) and uiState.vaultSubCat and uiState.vaultSubCat ~= "FOLDERS" then
local backLbl = tr(" < Dirs ", " < 返回分类 ")
local backW = utf8Width(backLbl)
drawButton(win, btns, "v_sub_back", leftX + 1, vListTop, backW, backLbl, colors.blue, colors.white)
local mTxt = (uiState.vaultModFilter == "all") and tr("All", "全仓") or FN.getRecipeModLabel(uiState.vaultModFilter)
drawText(win, leftX + 2 + backW, vListTop, mTxt .. " > " .. FN.getSubCatLabel(uiState.vaultSubCat), colors.cyan, colors.gray, leftW - backW - 3)
vListTop = vListTop + 1
listRows = math.max(2, listRows - 1)
end
local totalPages = 1
if uiState.vaultModPicker == true then
FN.fillRect(win, leftX, vListTop, leftW, 1, colors.gray)
drawText(win, leftX + 2, vListTop, tr("Select Vault Mod", "点击选择仓库模组"), colors.yellow, colors.gray, leftW - 10)
local clsLbl = tr("Close", "关闭")
local clsW = utf8Width(clsLbl) + 2
drawButton(win, btns, "v_mod_picker_close", leftX + leftW - clsW - 1, vListTop, clsW, clsLbl, colors.red, colors.white)
totalPages = FN.drawModPickerGrid(win, btns, vMods, uiState.vaultModFilter or "all", leftX + 1, vListTop + 1, leftW - 2, math.max(2, listRows - 1), uiState.vaultPage, {
btnPrefix = "v_mod_set_",
quickIds = { "__vfav__", "__vrecent__", "all" },
labelFn = function(mid) return FN.getRecipeModLabel(mid) end,
countMap = FN.getVaultModCounts(),
searchQuery = uiState.vaultSearch,
activeBg = colors.cyan,
activeFg = colors.black,
})
elseif vShowFolders then
local folders = FN.getVaultSubFolders()
totalPages = math.max(1, math.ceil(math.max(1, #folders) / listRows))
local curVPage = math.max(1, math.min(totalPages, uiState.vaultPage))
local fStart = (curVPage - 1) * listRows + 1
local fEnd = math.min(#folders, fStart + listRows - 1)
if #folders == 0 then
drawText(win, leftX + 2, vListTop + 1, tr("Vault is empty", "仓库暂无物品"), colors.brown, colors.gray, leftW - 4)
else
for fpos = fStart, fEnd do
local fd = folders[fpos]
local rowY = vListTop + (fpos - fStart)
local isAllDir = (fd.id == "__ALL__")
local rowBg = isAllDir and colors.lightGray or colors.gray
FN.fillRect(win, leftX, rowY, leftW, 1, rowBg)
drawText(win, leftX + 1, rowY, isAllDir and ico("*", "◆") or ico(">", "▸"),
isAllDir and colors.lime or colors.yellow, rowBg)
local cStr = string.format("(%d)", fd.count)
drawText(win, leftX + 3, rowY, FN.getSubCatLabel(fd.id),
isAllDir and colors.lime or colors.white, rowBg, leftW - #cStr - 5)
drawText(win, leftX + leftW - #cStr - 1, rowY, cStr, colors.cyan, rowBg)
table.insert(btns, { id = "v_sub_" .. fd.id, x1 = leftX, y1 = rowY, x2 = leftX + leftW - 1, y2 = rowY })
end
end
elseif #filtered == 0 then
local emptyMsg = tr("No matching items", "未找到匹配物品")
if uiState.vaultModFilter == "__vfav__" and uiState.vaultSearch == "" then
emptyMsg = tr("No pinned items (click * on right)", "暂无常用物品，选定物品后点右侧 ★")
elseif uiState.vaultModFilter == "__vrecent__" and uiState.vaultSearch == "" then
emptyMsg = tr("No recent pickups yet", "暂无取货记录，取货后自动记在这里")
end
drawText(win, leftX + 2, vListTop + 1, emptyMsg, colors.brown, colors.gray, leftW - 4)
else
totalPages = math.max(1, math.ceil(math.max(1, #filtered) / listRows))
local curVPage = math.max(1, math.min(totalPages, uiState.vaultPage))
local sIdx = (curVPage - 1) * listRows + 1
local eIdx = math.min(#filtered, sIdx + listRows - 1)
for i = sIdx, eIdx do
local it = filtered[i]
local rowY = vListTop + (i - sIdx)
local isSel = (it.id == uiState.vaultSelId)
local rowBg = isSel and colors.blue or colors.gray
FN.fillRect(win, leftX, rowY, leftW, 1, rowBg)
if isSel then drawText(win, leftX, rowY, ico("|", "▎"), colors.lime, rowBg) end
local showSlots = uiState.vaultTopHogs or (uiState.vaultSort == "slots")
local cntStr = showSlots
and string.format("%d%s x%s", it.slots or 1, tr("s", "格"), formatCount(it.count))
or ("x" .. formatCount(it.count))
local cntW = utf8Width(cntStr)
local isVPin = (uiState.vaultFavs and uiState.vaultFavs[it.id] == true)
local hasRec = (FN.findRecipeIdxByOutput(it.id) ~= nil)
local nameX = leftX + 2
if isVPin then
drawText(win, nameX, rowY, ico("*", "★"), colors.yellow, rowBg)
nameX = nameX + (CONFIG.ENABLE_CN_UI and 2 or 1)
elseif hasRec then
drawText(win, nameX, rowY, ico("*", "◆"), colors.orange, rowBg)
nameX = nameX + (CONFIG.ENABLE_CN_UI and 2 or 1)
end
drawText(win, nameX, rowY, it.name, isSel and colors.yellow or colors.white, rowBg, (leftX + leftW - cntW - 2) - nameX)
local cntCol = (showSlots and (it.slots or 1) >= 5) and colors.orange or colors.cyan
drawText(win, leftX + leftW - cntW - 1, rowY, cntStr, cntCol, rowBg)
table.insert(btns, { id = "v_sel_" .. i, x1 = leftX, y1 = rowY, x2 = leftX + leftW - 1, y2 = rowY })
end
end
local navY = topY + bodyH - 1
FN.fillRect(win, leftX, navY, leftW, 1, colors.lightGray)
local dispVPage = math.max(1, math.min(totalPages, uiState.vaultPage))
drawButton(win, btns, "v_prev", leftX, navY, 4, ico("<", "◀"), dispVPage > 1 and colors.blue or colors.gray, colors.white)
btns[#btns].maxPage = totalPages
local pStr = string.format("%d/%d", dispVPage, totalPages)
drawText(win, leftX + math.floor((leftW - #pStr) / 2), navY, pStr, colors.white, colors.lightGray)
drawButton(win, btns, "v_next", leftX + leftW - 4, navY, 4, ico(">", "▶"), dispVPage < totalPages and colors.blue or colors.gray, colors.white)
btns[#btns].maxPage = totalPages
local selRecIdx, selRec = nil, nil
if selItem then selRecIdx, selRec = FN.findRecipeIdxByOutput(selItem.id) end
FN.fillRect(win, rightX, topY, rightW, bodyH, colors.gray)
drawCardHeader(win, rightX, topY, rightW,
selRec and tr(" PICKUP & CRAFT", " 取货 / 补产") or tr(" PICKUP", " 一键取货"),
selRec and ico("*", "◆") or nil, selRec and colors.orange or nil, colors.cyan)
if selItem then
drawText(win, rightX + 1, topY + 2, selItem.name, colors.yellow, colors.gray, rightW - 2)
drawText(win, rightX + 1, topY + 3, selItem.id, colors.brown, colors.gray, rightW - 2)
local effA = FN.getEffectiveAlerts()
local curMin = effA[selItem.id]
local invTxt = tr("In Vault: ", "总库存: ") .. tostring(selItem.count)
if curMin then invTxt = invTxt .. " <" .. tostring(curMin) end
local isSelPin = (uiState.vaultFavs and uiState.vaultFavs[selItem.id] == true)
drawText(win, rightX + 1, topY + 4, invTxt, (curMin and selItem.count < curMin) and colors.orange or colors.cyan, colors.gray, rightW - 12)
drawButton(win, btns, "v_toggle_vfav", rightX + rightW - 10, topY + 4, 4, isSelPin and ico("*!", "★") or ico("*", "☆"),
isSelPin and colors.yellow or colors.lightGray,
isSelPin and colors.black or colors.brown)
drawButton(win, btns, "v_toggle_alert", rightX + rightW - 5, topY + 4, 4, curMin and tr("Alrt", "警*") or tr("Alrt", "警"),
curMin and ((selItem.count < curMin) and colors.red or colors.orange) or colors.lightGray,
curMin and ((selItem.count < curMin) and colors.white or colors.black) or colors.brown)
end
local qY = math.max(topY + (selRec and 6 or 5), topY + bodyH - 7)
if selRec and qY >= topY + 6 then
local missSt = getMissingStation(selRec)
if missSt then
drawText(win, rightX + 1, topY + 5, tr("Need: ", "缺工位: ") .. missSt, colors.pink, colors.gray, rightW - 2)
else
local diag = diagnoseRecipeCached and diagnoseRecipeCached(selRec, uiState.vaultQty, true) or nil
if diag and diag.maxItems > 0 then
drawText(win, rightX + 1, topY + 5, ico("*", "◆") .. tr(" Craftable: x", " 可补产: 最多x") .. tostring(diag.maxItems), colors.lime, colors.gray, rightW - 2)
elseif diag and diag.missText ~= "" then
drawText(win, rightX + 1, topY + 5, tr("Lack: ", "缺料: ") .. diag.missText, colors.orange, colors.gray, rightW - 2)
else
drawText(win, rightX + 1, topY + 5, ico("*", "◆") .. tr(" Craftable", " 支持产线补产"), colors.lime, colors.gray, rightW - 2)
end
end
end
if uiState.expTickerName and selItem and qY >= topY + 8 then
local expY = qY - 2
local addrs = uiState.expAddrs or { "工地", "宿舍", "停机坪", "仓库" }
local curAddr = addrs[uiState.expAddrIdx or 1] or "工地"
local bxE = rightX + 1
local innerE = rightW - 2
local sendW = math.min(10, math.max(6, math.floor(innerE * 0.34)))
local addrBarW = innerE - sendW - 1
if addrBarW >= 10 then
local midW = math.max(4, addrBarW - 6)
drawButton(win, btns, "exp_addr_prev", bxE, expY, 3, ico("<", "◀"), colors.lightGray, colors.white)
drawButton(win, btns, "exp_addr_next", bxE + 3, expY, midW, tr("To:", "发往:") .. curAddr, colors.blue, colors.cyan)
drawButton(win, btns, "exp_addr_next", bxE + 3 + midW, expY, 3, ico(">", "▶"), colors.lightGray, colors.white)
drawButton(win, btns, "exp_vault_send", bxE + addrBarW + 1, expY, sendW, tr("Mail", "速递"), colors.yellow, colors.black)
else
drawButton(win, btns, "exp_vault_send", bxE, expY, innerE, tr("Send -> ", "速递发往:") .. curAddr, colors.yellow, colors.black)
end
end
drawText(win, rightX + 1, qY, (selRec and tr("Qty: ", "数量: ") or tr("Take Qty: ", "取货数量: ")) .. tostring(uiState.vaultQty), colors.white, colors.gray, rightW - 2)
local innerW = rightW - 2
local bx = rightX + 1
local bw = math.max(3, math.floor((innerW - 3) / 4))
drawButton(win, btns, "vq_m16", bx, qY + 1, bw, "-16", colors.lightGray, colors.pink)
drawButton(win, btns, "vq_m1", bx + bw + 1, qY + 1, bw, "-1", colors.lightGray, colors.orange)
drawButton(win, btns, "vq_p1", bx + (bw + 1)*2, qY + 1, bw, "+1", colors.lightGray, colors.lime)
drawButton(win, btns, "vq_p16", bx + (bw + 1)*3, qY + 1, math.max(3, innerW - (bw + 1)*3), "+16", colors.lightGray, colors.yellow)
local bw2 = math.max(4, math.floor((innerW - 2) / 3))
local q2Y = math.min(qY + 3, topY + bodyH - 3)
if q2Y > qY + 1 then
drawButton(win, btns, "vq_1", bx, q2Y, bw2, "1", colors.lightGray, colors.white)
drawButton(win, btns, "vq_64", bx + bw2 + 1, q2Y, bw2, "64", colors.lightGray, colors.white)
drawButton(win, btns, "vq_all", bx + (bw2 + 1)*2, q2Y, math.max(4, innerW - (bw2 + 1)*2), tr("All", "全部"), colors.blue, colors.yellow)
end
local fb = (uiState.vaultFeedback and os.clock() < uiState.vaultFeedback.untilTime) and uiState.vaultFeedback or nil
local function fbColors(state, okBg)
if state == "busy" then return colors.yellow, colors.black end
if state == "ok" then return okBg, colors.black end
if state == "warn" then return colors.orange, colors.black end
return colors.red, colors.white
end
local canTake = (selItem ~= nil) and FN.hasOutputChest()
if selRec then
local halfW = math.floor((innerW - 1) / 2)
local pkLbl = canTake and (ico(">", "▶") .. tr(" TAKE", " 取货")) or (not FN.hasOutputChest() and tr("NO BOX", "无出货箱") or tr("NO ITEM", "无物品"))
local pkBg, pkFg = canTake and colors.lime or colors.red, canTake and colors.black or colors.white
if fb and fb.kind == "pickup" then
pkLbl = fb.text
pkBg, pkFg = fbColors(fb.state, colors.cyan)
end
drawButton(win, btns, "v_pickup", bx, topY + bodyH - 2, halfW, pkLbl, pkBg, pkFg)
local dpLbl = ico("<", "◀") .. tr(" PUT", " 存回")
local dpBg, dpFg = colors.lightGray, colors.cyan
if fb and fb.kind == "deposit" then
dpLbl = fb.text
dpBg, dpFg = fbColors(fb.state, colors.lime)
end
drawButton(win, btns, "v_deposit", bx + halfW + 1, topY + bodyH - 2, innerW - halfW - 1, dpLbl, dpBg, dpFg)
local missSt = getMissingStation(selRec)
local cnLbl = missSt and tr("NO STN", "缺工位") or (ico("*", "◆") .. tr(" CRAFT", " 补产"))
local cnBg, cnFg = missSt and colors.red or colors.orange, missSt and colors.white or colors.black
if fb and fb.kind == "craft_now" then
cnLbl = fb.text
cnBg, cnFg = fbColors(fb.state, colors.lime)
end
drawButton(win, btns, "v_craft_now", bx, topY + bodyH - 1, halfW, cnLbl, cnBg, cnFg)
local ccLbl = tr("+CART", "+加购")
local ccBg, ccFg = missSt and colors.gray or colors.purple, colors.white
if fb and fb.kind == "craft_cart" then
ccLbl = fb.text
ccBg, ccFg = fbColors(fb.state, colors.lime)
end
drawButton(win, btns, "v_craft_cart", bx + halfW + 1, topY + bodyH - 1, innerW - halfW - 1, ccLbl, ccBg, ccFg)
else
local pkLbl = canTake and (ico(">", "▶") .. " " .. tr("TAKE TO CHEST", "一键取货到箱"))
or (not FN.hasOutputChest() and tr("SET OUTPUT_CHEST", "未设 OUTPUT_CHEST") or tr("NO ITEM", "无物品"))
local pkBg, pkFg = canTake and colors.lime or colors.red, canTake and colors.black or colors.white
if fb and fb.kind == "pickup" then
pkLbl = fb.text
pkBg, pkFg = fbColors(fb.state, colors.cyan)
end
drawButton(win, btns, "v_pickup", bx, topY + bodyH - 2, innerW, pkLbl, pkBg, pkFg)
local dpLbl = ico("<", "◀") .. " " .. tr("DEPOSIT CHEST", "存回箱内物品")
local dpBg, dpFg = colors.lightGray, colors.cyan
if fb and fb.kind == "deposit" then
dpLbl = fb.text
dpBg, dpFg = fbColors(fb.state, colors.lime)
end
drawButton(win, btns, "v_deposit", bx, topY + bodyH - 1, innerW, dpLbl, dpBg, dpFg)
end
else
local listRows = math.max(3, bodyH - 3)
local totalPages = math.max(1, math.ceil(math.max(1, #filtered) / listRows))
if uiState.vaultPage > totalPages then uiState.vaultPage = totalPages end
FN.fillRect(win, 1, topY, w, listRows, colors.gray)
local sIdx = (uiState.vaultPage - 1) * listRows + 1
local eIdx = math.min(#filtered, sIdx + listRows - 1)
for i = sIdx, eIdx do
local it = filtered[i]
local rowY = topY + (i - sIdx)
local isSel = (it.id == uiState.vaultSelId)
local rowBg = isSel and colors.blue or colors.gray
FN.fillRect(win, 1, rowY, w, 1, rowBg)
local cntStr = "x" .. formatCount(it.count)
drawText(win, 2, rowY, it.name, isSel and colors.yellow or colors.white, rowBg, w - #cntStr - 3)
drawText(win, w - #cntStr, rowY, cntStr, colors.cyan, rowBg)
table.insert(btns, { id = "v_sel_" .. i, x1 = 1, y1 = rowY, x2 = w, y2 = rowY })
end
local fb = (uiState.vaultFeedback and os.clock() < uiState.vaultFeedback.untilTime) and uiState.vaultFeedback or nil
local selRecIdx, selRec = nil, nil
if selItem then selRecIdx, selRec = FN.findRecipeIdxByOutput(selItem.id) end
local pkLbl, pkBg, pkFg = tr("TAKE x", "取货x") .. uiState.vaultQty, colors.lime, colors.black
if fb and fb.kind == "pickup" then
pkLbl = fb.text
pkBg = (fb.state == "busy") and colors.yellow or ((fb.state == "ok") and colors.cyan or ((fb.state == "warn") and colors.orange or colors.red))
pkFg = (fb.state == "err") and colors.white or colors.black
end
local dpLbl, dpBg, dpFg = tr("PUT", "存回"), colors.lightGray, colors.cyan
if fb and fb.kind == "deposit" then
dpLbl = fb.text
dpBg = (fb.state == "busy") and colors.yellow or ((fb.state == "ok") and colors.lime or ((fb.state == "warn") and colors.orange or colors.red))
dpFg = (fb.state == "err") and colors.white or colors.black
end
if selRec then
local t1 = math.floor((w - 2) / 3)
local t2 = math.floor((w - 2) / 3)
local t3 = w - t1 - t2 - 2
drawButton(win, btns, "v_pickup", 1, h - 2, t1, pkLbl, pkBg, pkFg)
drawButton(win, btns, "v_deposit", t1 + 2, h - 2, t2, dpLbl, dpBg, dpFg)
drawButton(win, btns, "v_craft_now", t1 + t2 + 3, h - 2, t3, ico("*", "◆") .. tr("CRFT", "补产"), colors.orange, colors.black)
else
local half = math.floor((w - 1) / 2)
drawButton(win, btns, "v_pickup", 1, h - 2, half, pkLbl, pkBg, pkFg)
drawButton(win, btns, "v_deposit", half + 2, h - 2, w - half - 1, dpLbl, dpBg, dpFg)
end
end
elseif isKit then
local kits = FN.getAllKits()
if uiState.kitSelIdx > #kits then uiState.kitSelIdx = math.max(1, #kits) end
local selKit = kits[uiState.kitSelIdx]
local topY = 3
local bodyH = h - 4
local fb = (uiState.vaultFeedback and os.clock() < uiState.vaultFeedback.untilTime) and uiState.vaultFeedback or nil
local function fbCol(state, okBg)
if state == "busy" then return colors.yellow, colors.black end
if state == "ok" then return okBg, colors.black end
if state == "warn" then return colors.orange, colors.black end
return colors.red, colors.white
end
if w >= 48 then
local leftX = 2
local leftW = math.floor((w - 3) * 0.44)
local rightX = leftX + leftW + 1
local rightW = w - rightX
FN.fillRect(win, leftX, topY, leftW, bodyH, colors.gray)
drawCardHeader(win, leftX, topY, leftW, tr(" LOADOUT KITS", " 施工套装列表"), tostring(#kits), colors.purple, colors.purple)
local listRows = math.max(3, bodyH - 3)
local totalPages = math.max(1, math.ceil(math.max(1, #kits) / listRows))
if uiState.kitPage > totalPages then uiState.kitPage = totalPages end
local sIdx = (uiState.kitPage - 1) * listRows + 1
local eIdx = math.min(#kits, sIdx + listRows - 1)
for i = sIdx, eIdx do
local k = kits[i]
local rowY = topY + 1 + (i - sIdx)
local isSel = (i == uiState.kitSelIdx)
local rowBg = isSel and colors.blue or colors.gray
FN.fillRect(win, leftX, rowY, leftW, 1, rowBg)
if isSel then drawText(win, leftX, rowY, ico("|", "▎"), colors.purple, rowBg) end
local tag = k.custom and tr("*", "★") or ""
local cStr = string.format("%d%s", #k.items, tr("i", "项"))
local cW = utf8Width(cStr)
drawText(win, leftX + 2, rowY, tag .. kitDisplayName(k, i), isSel and colors.yellow or colors.white, rowBg, leftW - cW - 4)
drawText(win, leftX + leftW - cW - 1, rowY, cStr, colors.brown, rowBg)
table.insert(btns, { id = "vk_sel_" .. i, x1 = leftX, y1 = rowY, x2 = leftX + leftW - 1, y2 = rowY })
end
local recY = topY + bodyH - 1
local recLbl = tr("+ RECORD BOX", "+ 录出货箱为套装")
local recBg, recFg = colors.lightGray, colors.yellow
if fb and fb.kind == "kit_rec" then
recLbl = fb.text
recBg, recFg = fbCol(fb.state, colors.lime)
end
if selKit and selKit.custom then
local rw = leftW - 9
drawButton(win, btns, "v_kit_record", leftX + 1, recY, rw, recLbl, recBg, recFg)
drawButton(win, btns, "v_kit_del", leftX + rw + 2, recY, 6, tr("Del", "删除"), colors.red, colors.white)
else
drawButton(win, btns, "v_kit_record", leftX + 1, recY, leftW - 2, recLbl, recBg, recFg)
end
FN.fillRect(win, rightX, topY, rightW, bodyH, colors.gray)
drawCardHeader(win, rightX, topY, rightW,
selKit and (" " .. kitDisplayName(selKit, uiState.kitSelIdx)) or tr(" MANIFEST", " 套装清单"),
selKit and (tostring(#selKit.items) .. tr(" itms", "项")) or nil, colors.cyan, colors.lime)
if selKit then
local maxRows = math.max(2, bodyH - 4)
for idx = 1, math.min(#selKit.items, maxRows) do
local entry = selKit.items[idx]
local itemId, wantQty = entry[1], tonumber(entry[2]) or 1
local have = uiState.itemCounts[itemId] or 0
local ok = (have >= wantQty)
local canCraft = (not ok) and (FN.findRecipeIdxByOutput(itemId) ~= nil)
local ry = topY + 1 + idx
local statStr = string.format("%s/%d", formatCount(have), wantQty)
local prefix = canCraft and (ico("*", "◆") .. " ") or ""
drawText(win, rightX + 1, ry, prefix .. FN.itemDisplayName(itemId), ok and colors.white or colors.yellow, colors.gray, rightW - #statStr - 3)
drawText(win, rightX + rightW - #statStr - 1, ry, statStr, ok and colors.lime or colors.orange, colors.gray)
end
if #selKit.items > maxRows then
drawText(win, rightX + 1, topY + 1 + maxRows + 1,
string.format("... +%d %s", #selKit.items - maxRows, tr("more", "项未展开")), colors.brown, colors.gray, rightW - 2)
end
end
local innerW = rightW - 2
local bx = rightX + 1
if uiState.expTickerName and selKit and bodyH >= 8 then
local keY = topY + bodyH - 3
local addrs = (type(uiState.expAddrs) == "table" and #uiState.expAddrs > 0) and uiState.expAddrs or { "工地" }
if uiState.expAddrIdx < 1 or uiState.expAddrIdx > #addrs then uiState.expAddrIdx = 1 end
local curAddr = addrs[uiState.expAddrIdx]
local keSendW = math.min(12, math.max(8, math.floor(innerW * 0.38)))
local keAddrW = math.max(4, innerW - keSendW - 5)
drawButton(win, btns, "exp_addr_prev", bx, keY, 2, "\17", colors.lightGray, colors.yellow)
FN.fillRect(win, bx + 2, keY, keAddrW, 1, colors.black)
drawText(win, bx + 2, keY, tr("To:", "发:") .. curAddr, colors.yellow, colors.black, keAddrW)
table.insert(btns, { id = "exp_addr_next", x1 = bx + 2, y1 = keY, x2 = bx + 1 + keAddrW, y2 = keY })
drawButton(win, btns, "exp_addr_next", bx + 2 + keAddrW, keY, 2, "\16", colors.lightGray, colors.yellow)
local keLbl = ico(">", "▶") .. tr("EXPR", "整套速递")
local keBg, keFg = colors.cyan, colors.black
if fb and fb.kind == "kit_exp" then
keLbl = fb.text
keBg, keFg = fbCol(fb.state, colors.cyan)
end
drawButton(win, btns, "v_kit_express", bx + innerW - keSendW, keY, keSendW, keLbl, keBg, keFg)
end
local tkLbl = ico(">", "▶") .. " " .. tr("TAKE FULL KIT", "一键整包取货")
local tkBg, tkFg = (selKit and FN.hasOutputChest()) and colors.lime or colors.red, (selKit and FN.hasOutputChest()) and colors.black or colors.white
if fb and fb.kind == "kit_take" then
tkLbl = fb.text
tkBg, tkFg = fbCol(fb.state, colors.cyan)
end
drawButton(win, btns, "v_kit_take", bx, topY + bodyH - 2, innerW, tkLbl, tkBg, tkFg)
local kcLbl = ico("*", "◆") .. " " .. tr("QUEUE MISSING TO CART", "缺件一键加入购物车")
local kcBg, kcFg = colors.purple, colors.white
if fb and fb.kind == "kit_cart" then
kcLbl = fb.text
kcBg, kcFg = fbCol(fb.state, colors.lime)
end
drawButton(win, btns, "v_kit_cart", bx, topY + bodyH - 1, innerW, kcLbl, kcBg, kcFg)
else
local hasExpK = (uiState.expTickerName ~= nil)
local listRows = math.max(3, bodyH - (hasExpK and 4 or 3))
FN.fillRect(win, 1, topY, w, listRows, colors.gray)
for i = 1, math.min(#kits, listRows) do
local k = kits[i]
local rowY = topY + i - 1
local isSel = (i == uiState.kitSelIdx)
local rowBg = isSel and colors.blue or colors.gray
FN.fillRect(win, 1, rowY, w, 1, rowBg)
drawText(win, 2, rowY, kitDisplayName(k, i), isSel and colors.yellow or colors.white, rowBg, w - 7)
drawText(win, w - 4, rowY, tostring(#k.items) .. tr("i", "项"), colors.cyan, rowBg)
table.insert(btns, { id = "vk_sel_" .. i, x1 = 1, y1 = rowY, x2 = w, y2 = rowY })
end
if hasExpK then
local addrs = (type(uiState.expAddrs) == "table" and #uiState.expAddrs > 0) and uiState.expAddrs or { "工地" }
if uiState.expAddrIdx < 1 or uiState.expAddrIdx > #addrs then uiState.expAddrIdx = 1 end
local curAddr = addrs[uiState.expAddrIdx]
local keSendW = 8
local keAddrW = math.max(4, w - keSendW - 5)
drawButton(win, btns, "exp_addr_prev", 1, h - 3, 2, "\17", colors.lightGray, colors.yellow)
FN.fillRect(win, 3, h - 3, keAddrW, 1, colors.gray)
drawText(win, 3, h - 3, tr("To:", "发:") .. curAddr, colors.yellow, colors.gray, keAddrW)
drawButton(win, btns, "exp_addr_next", 3 + keAddrW, h - 3, 2, "\16", colors.lightGray, colors.yellow)
drawButton(win, btns, "v_kit_express", w - keSendW + 1, h - 3, keSendW, ico(">", "▶") .. tr("SEND", "套速递"), colors.cyan, colors.black)
end
local half = math.floor((w - 1) / 2)
drawButton(win, btns, "v_kit_take", 1, h - 2, half, ico(">", "▶") .. tr("TAKE KIT", "整包取货"), colors.lime, colors.black)
drawButton(win, btns, "v_kit_cart", half + 2, h - 2, w - half - 1, ico("*", "◆") .. tr("QUEUE", "缺件加购"), colors.purple, colors.white)
end
elseif isCap then
local padX, topY, cardW, cardH = 2, 3, w - 2, h - 4
FN.fillRect(win, padX, topY, cardW, cardH, colors.gray)
local capCol = (totPct >= 85) and colors.red or ((totPct >= 70) and colors.orange or colors.lime)
local hdrRight = string.format("%s%d%%", capWarn and "!" or "", totPct)
drawCardHeader(win, padX, topY, cardW, tr(" STORAGE CAPACITY & DEFRAG", " 仓储容量监控 & 一键理仓"),
hdrRight, capCol, capCol)
local sumY = topY + 1
local hasKin = (kin.hasAny == true)
local rsList = uiState.rsStates or {}
local rsActiveCnt = 0
for _, st in ipairs(rsList) do if st.active then rsActiveCnt = rsActiveCnt + 1 end end
local curCapView = isSideScreen and (uiState.secCapView or "storage") or uiState.capView
local isKinView = hasKin and (curCapView == "kinetic")
local isAlrtView = (curCapView == "alerts")
local isRsView = (curCapView == "redstone")
local isLogView = (curCapView == "logs")
local fLogs = uiState.factoryLogs or {}
local tgW = (cardW >= 44) and 10 or 7
local nextLbl = isLogView and tr("Vaults", "看仓储")
or (isRsView and tr("Logs", "多日日志")
or (isAlrtView and (rsActiveCnt > 0 and tr("RS:" .. rsActiveCnt, "产线:" .. rsActiveCnt) or tr("RS Line", "产线红石"))
or (isKinView and (lowWarn and tr("Low!", "缺矿!") or tr("Alerts", "低库警戒"))
or (hasKin and (kinWarn and tr("SU!", "应力!") or tr("Kinetic", "动力遥测"))
or (lowWarn and tr("Low!", "缺矿!") or tr("Alerts", "低库警戒"))))))
local nextBg = isLogView and colors.lime
or (isRsView and colors.yellow
or (isAlrtView and (rsActiveCnt > 0 and colors.purple or colors.blue)
or (isKinView and (lowWarn and colors.red or colors.orange)
or (hasKin and (kinWarn and colors.red or colors.cyan) or (lowWarn and colors.red or colors.orange)))))
local nextFg = (nextBg == colors.red or nextBg == colors.purple or nextBg == colors.blue) and colors.white or colors.black
local sumTxt = isLogView
and string.format("%s: %d %s", tr("Multi-Day Logs", "厂房多日日志"), #fLogs, tr("rec", "条"))
or (isRsView
and string.format("%s: %d/%d %s", tr("Passive RS", "产线红石"), rsActiveCnt, #rsList, tr("ON", "条运行"))
or (isAlrtView
and string.format("%s: %d/%d %s", tr("Low Stock", "低库警戒"), #lowAlerts, #allAlerts, tr("alert", "项告急"))
or (isKinView
and string.format("%s %s/%s SU (%s)", tr("Stress", "总应力"), FN.formatSu(kin.totalStress), FN.formatSu(kin.totalCap),
kin.over and tr("OVER!", "过载!") or (tostring(kin.maxPct or 0) .. "%"))
or string.format("%s %d/%d  %s:%d", tr("Total", "总占用"), uiState.vaultUsed, uiState.vaultTotal, tr("Frag", "碎格"), uiState.vaultFrags or 0))))
local idleBtnW = 0
if isKinView and #(kin.ctrlList or {}) > 0 and cardW >= 40 then
local izOn = (uiState.idleZeroEnabled == true)
local izLbl = (cardW >= 50)
and (izOn and tr("Idle0:ON", "待机0速:开") or tr("Idle0:OFF", "待机0速:关"))
or (izOn and tr("I0:ON", "0速:开") or tr("I0:OF", "0速:关"))
idleBtnW = utf8Width(izLbl) + 2
drawButton(win, btns, "v_toggle_idle0", padX + cardW - tgW - idleBtnW - 2, sumY, idleBtnW, izLbl,
izOn and colors.lime or colors.lightGray, izOn and colors.black or colors.white)
idleBtnW = idleBtnW + 1
end
drawText(win, padX + 1, sumY, sumTxt, (isAlrtView and lowWarn or (isKinView and kinWarn or capWarn)) and colors.pink or colors.white, colors.gray, cardW - tgW - idleBtnW - 3)
drawButton(win, btns, "v_cap_kin", padX + cardW - tgW - 1, sumY, tgW, nextLbl, nextBg, nextFg)
local barX = padX + 1
local barW = math.max(8, cardW - 2)
if isLogView then
local lRatio = math.min(1, (#fLogs / math.max(1, MAX_FACTORY_LOGS)))
pxDrawSubBar(win, barX, sumY + 1, barW, lRatio, colors.yellow, colors.lightGray, colors.gray, false)
elseif isRsView then
local rRatio = (#rsList > 0) and (rsActiveCnt / #rsList) or 0
local rCol = (rsActiveCnt > 0) and colors.lime or colors.lightGray
pxDrawSubBar(win, barX, sumY + 1, barW, rRatio, rCol, colors.lightGray, colors.gray, false)
elseif isAlrtView then
local okCnt = math.max(0, #allAlerts - #lowAlerts)
local aRatio = (#allAlerts > 0) and (okCnt / #allAlerts) or 1
local aCol = (#lowAlerts == 0) and colors.lime or ((aRatio < 0.5) and colors.red or colors.orange)
pxDrawSubBar(win, barX, sumY + 1, barW, aRatio, aCol, colors.lightGray, colors.gray, false)
elseif isKinView then
local kRatio = math.min(1, (kin.maxPct or 0) / 100)
local kCol = (kin.over or (kin.maxPct or 0) >= 85) and colors.red or (((kin.maxPct or 0) >= 70) and colors.orange or colors.lime)
pxDrawSubBar(win, barX, sumY + 1, barW, kRatio, kCol, colors.lightGray, colors.gray, true)
else
local tRatio = math.min(1, (totPct or 0) / 100)
pxDrawSubBar(win, barX, sumY + 1, barW, tRatio, capCol, colors.lightGray, colors.gray, true)
end
local listTop = sumY + 3
if not isKinView and not isAlrtView and not isRsView and (hasKin or lowWarn or rsActiveCnt > 0) then
local parts = {}
local sCol = colors.cyan
if hasKin then
local rpmPart = (kin.mainRpm ~= nil) and (" " .. tostring(kin.mainRpm) .. "RPM") or ""
table.insert(parts, string.format("SU:%s%s", kin.over and tr("OVER!", "过载!") or ((kin.maxPct or 0) .. "%"), rpmPart))
if kinWarn then sCol = colors.pink end
end
if rsActiveCnt > 0 then
table.insert(parts, string.format("%s:%d", tr("RS ON", "产线开"), rsActiveCnt))
end
if lowWarn then
table.insert(parts, string.format("!%s:%s(%d/%d)%s", tr("Low", "缺矿"), lowAlerts[1].name, lowAlerts[1].have, lowAlerts[1].min,
#lowAlerts > 1 and (" +" .. (#lowAlerts - 1)) or ""))
if not kinWarn then sCol = colors.orange end
end
drawText(win, padX + 1, sumY + 2, ico("*", "◆ ") .. table.concat(parts, "  "), sCol, colors.gray, cardW - 2)
else
drawText(win, padX + 1, sumY + 2, string.rep("\140", cardW - 2), colors.lightGray, colors.gray)
end
local listRows = math.max(1, (topY + cardH - 2) - listTop + 1)
local totalPages = 1
if isRsView then
totalPages = math.max(1, math.ceil(math.max(1, #rsList) / listRows))
if uiState.capPage > totalPages then uiState.capPage = totalPages end
if uiState.capPage < 1 then uiState.capPage = 1 end
if #rsList == 0 then
drawText(win, padX + 2, listTop, tr("No REDSTONE_RULES configured.", "暂未配置被动产线红石规则"), colors.brown, colors.gray, cardW - 4)
if listRows >= 2 then
drawText(win, padX + 2, listTop + 1, tr("Edit REDSTONE_RULES in factory_config.lua", "在 factory_config.lua 中取消 REDSTONE_RULES 注释即可"), colors.cyan, colors.gray, cardW - 4)
end
else
local sIdx = (uiState.capPage - 1) * listRows + 1
local eIdx = math.min(#rsList, sIdx + listRows - 1)
local btnW = (cardW >= 44) and 6 or 5
local stW = (cardW >= 44) and 11 or 6
local cntW = (cardW >= 44) and 12 or 8
local lblW = math.max(6, cardW - btnW - stW - cntW - 5)
for i = sIdx, eIdx do
local r = rsList[i]
local ry = listTop + (i - sIdx)
local stTxt = (not r.ok) and tr("OFFL", "离线")
or (r.active and (r.signal and tr("ON RS1", "运行 1") or tr("ON RS0", "运行 0"))
or (r.signal and tr("ID RS1", "待机 1") or tr("ID RS0", "待机 0")))
local stCol = (not r.ok) and colors.red or (r.active and colors.lime or colors.brown)
local cntTxt = (r.stopAt > r.min)
and string.format("%s/%d-%d", formatCount(r.count), r.min, r.stopAt)
or string.format("%s/%d", formatCount(r.count), r.min)
local mLbl = (r.mode == "force_on") and tr("F:ON", "强开")
or ((r.mode == "force_off") and tr("F:OF", "强关") or tr("AUTO", "自动"))
local mBg = (r.mode == "force_on") and colors.lime
or ((r.mode == "force_off") and colors.red or colors.blue)
local mFg = (mBg == colors.lime) and colors.black or colors.white
drawText(win, padX + 1, ry, r.name, r.active and colors.yellow or colors.white, colors.gray, lblW)
drawText(win, padX + 1 + lblW + 1, ry, cntTxt, r.count < r.min and colors.orange or colors.cyan, colors.gray, cntW)
drawText(win, padX + 1 + lblW + cntW + 2, ry, stTxt, stCol, colors.gray, stW)
drawButton(win, btns, "rs_tog_" .. i, padX + cardW - btnW - 1, ry, btnW, mLbl, mBg, mFg)
end
end
elseif isAlrtView then
totalPages = math.max(1, math.ceil(math.max(1, #allAlerts) / listRows))
if uiState.capPage > totalPages then uiState.capPage = totalPages end
if uiState.capPage < 1 then uiState.capPage = 1 end
if #allAlerts == 0 then
drawText(win, padX + 2, listTop, tr("No stock alerts set.", "暂未设置低库存警戒项"), colors.brown, colors.gray, cardW - 4)
else
local sIdx = (uiState.capPage - 1) * listRows + 1
local eIdx = math.min(#allAlerts, sIdx + listRows - 1)
local lblW = (cardW >= 46) and 11 or 8
local statW = (cardW >= 46) and 12 or 7
local trackX = padX + 1 + lblW + 1
local trackW = math.max(6, cardW - lblW - statW - 4)
for i = sIdx, eIdx do
local a = allAlerts[i]
local ry = listTop + (i - sIdx)
local aCol = (not a.isLow) and colors.lime or ((a.pct < 50) and colors.red or colors.orange)
drawText(win, padX + 1, ry, a.name, a.isLow and colors.yellow or colors.white, colors.gray, lblW)
FN.fillRect(win, trackX, ry, trackW, 1, colors.black)
local fw = math.floor((a.pct / 100) * trackW + 0.4)
if a.have > 0 and fw == 0 then fw = 1 end
if fw > 0 then FN.fillRect(win, trackX, ry, math.min(trackW, fw), 1, aCol) end
local rTxt = string.format("%s/%d", formatCount(a.have), a.min)
drawText(win, trackX + trackW + 1, ry, rTxt, a.isLow and colors.orange or colors.lime, colors.gray, statW + 1)
end
end
elseif isKinView then
local kRows = {}
for _, g in ipairs(kin.stressList or {}) do
table.insert(kRows, { kind = "stress", data = g })
end
for _, g in ipairs(kin.ctrlList or {}) do
table.insert(kRows, { kind = "ctrl", data = g })
end
for _, g in ipairs(kin.speedList or {}) do
table.insert(kRows, { kind = "speed", data = g })
end
totalPages = math.max(1, math.ceil(math.max(1, #kRows) / listRows))
if uiState.capPage > totalPages then uiState.capPage = totalPages end
if uiState.capPage < 1 then uiState.capPage = 1 end
local sIdx = (uiState.capPage - 1) * listRows + 1
local eIdx = math.min(#kRows, sIdx + listRows - 1)
local lblW = (cardW >= 46) and 11 or 8
local statW = (cardW >= 46) and 14 or 6
local trackX = padX + 1 + lblW + 1
local trackW = math.max(6, cardW - lblW - statW - 4)
for i = sIdx, eIdx do
local item = kRows[i]
local ry = listTop + (i - sIdx)
if item.kind == "stress" then
local g = item.data
local cCol = (g.over or g.pct >= 85) and colors.red or ((g.pct >= 70) and colors.orange or colors.lime)
drawText(win, padX + 1, ry, g.label, colors.white, colors.gray, lblW)
FN.fillRect(win, trackX, ry, trackW, 1, colors.black)
local fw = math.floor((math.min(100, g.pct) / 100) * trackW + 0.4)
if g.stress > 0 and fw == 0 then fw = 1 end
if fw > 0 then FN.fillRect(win, trackX, ry, math.min(trackW, fw), 1, cCol) end
local rTxt = (cardW >= 46)
and string.format("%s %s/%s", g.over and "!" or (g.pct .. "%"), FN.formatSu(g.stress), FN.formatSu(g.cap))
or (g.over and "OVER" or (g.pct .. "%"))
drawText(win, trackX + trackW + 1, ry, rTxt, (g.over or g.pct >= 85) and colors.pink or colors.cyan, colors.gray, statW + 1)
elseif item.kind == "ctrl" then
local g = item.data
local tgt = g.target or 0
local rpmStr = (tgt > 0) and ("+" .. tostring(tgt)) or tostring(tgt)
local rpmCol = (tgt < 0) and colors.orange or ((tgt > 0) and colors.lime or colors.lightGray)
local invBg = (tgt < 0) and colors.orange or colors.purple
local invFg = (tgt < 0) and colors.black or colors.white
if cardW >= 46 then
local btnTotal = 28
local valW = 5
local cLblW = math.max(6, cardW - btnTotal - valW - 4)
local bx = padX + cardW - btnTotal - 1
drawText(win, padX + 1, ry, g.label, colors.cyan, colors.gray, cLblW)
drawText(win, bx - valW - 1, ry, string.format("%4s", rpmStr), rpmCol, colors.gray, valW)
drawButton(win, btns, "sc_m64_" .. g.idx, bx, ry, 4, "-64", colors.blue, colors.white)
drawButton(win, btns, "sc_m16_" .. g.idx, bx + 5, ry, 4, "-16", colors.lightBlue, colors.black)
drawButton(win, btns, "sc_inv_" .. g.idx, bx + 10, ry, 4, tr("REV", "反转"), invBg, invFg)
drawButton(win, btns, "sc_p16_" .. g.idx, bx + 15, ry, 4, "+16", colors.lime, colors.black)
drawButton(win, btns, "sc_p64_" .. g.idx, bx + 20, ry, 4, "+64", colors.green, colors.white)
drawButton(win, btns, "sc_stp_" .. g.idx, bx + 25, ry, 3, "0", (tgt == 0) and colors.lightGray or colors.red, (tgt == 0) and colors.black or colors.white)
else
local btnTotal = 15
local valW = 5
local cLblW = math.max(5, cardW - btnTotal - valW - 3)
local bx = padX + cardW - btnTotal - 1
drawText(win, padX + 1, ry, g.label, colors.cyan, colors.gray, cLblW)
drawText(win, bx - valW - 1, ry, string.format("%4s", rpmStr), rpmCol, colors.gray, valW)
drawButton(win, btns, "sc_m16_" .. g.idx, bx, ry, 3, "-", colors.lightBlue, colors.black)
drawButton(win, btns, "sc_inv_" .. g.idx, bx + 4, ry, 3, tr("~", "反"), invBg, invFg)
drawButton(win, btns, "sc_p16_" .. g.idx, bx + 8, ry, 3, "+", colors.lime, colors.black)
drawButton(win, btns, "sc_stp_" .. g.idx, bx + 12, ry, 3, "0", (tgt == 0) and colors.lightGray or colors.red, (tgt == 0) and colors.black or colors.white)
end
else
local g = item.data
local rPct = math.min(100, math.floor((g.rpm / 256) * 100 + 0.5))
local isRev = (g.raw or 0) < 0
local barCol = isRev and colors.orange or colors.cyan
drawText(win, padX + 1, ry, g.label, colors.yellow, colors.gray, lblW)
FN.fillRect(win, trackX, ry, trackW, 1, colors.black)
local fw = math.floor((rPct / 100) * trackW + 0.4)
if g.rpm > 0 and fw == 0 then fw = 1 end
if fw > 0 then FN.fillRect(win, trackX, ry, math.min(trackW, fw), 1, barCol) end
local rStr = (g.raw ~= nil and g.raw < 0) and (tostring(g.raw) .. " RPM") or (tostring(g.rpm) .. " RPM")
drawText(win, trackX + trackW + 1, ry, rStr, barCol, colors.gray, statW + 1)
end
end
elseif isLogView then
totalPages = math.max(1, math.ceil(math.max(1, #fLogs) / listRows))
if uiState.capPage > totalPages then uiState.capPage = totalPages end
if uiState.capPage < 1 then uiState.capPage = 1 end
if #fLogs == 0 then
drawText(win, padX + 2, listTop, tr("No logs archived yet.", "暂无多日日志记录"), colors.brown, colors.gray, cardW - 4)
else
local sIdx = (uiState.capPage - 1) * listRows + 1
local eIdx = math.min(#fLogs, sIdx + listRows - 1)
for i = sIdx, eIdx do
local lg = fLogs[i]
local ry = listTop + (i - sIdx)
local lCol = (lg.level == "err") and colors.red
or ((lg.level == "warn") and colors.orange
or ((lg.level == "ok") and colors.lime or colors.white))
local line = string.format("[D%d %s][%s] %s", lg.d or 1, lg.t or "--:--", lg.tag or "厂", lg.msg or "")
drawText(win, padX + 1, ry, line, lCol, colors.gray, cardW - 2)
end
end
else
local stats = uiState.vaultStats or {}
totalPages = math.max(1, math.ceil(math.max(1, #stats) / listRows))
if uiState.capPage > totalPages then uiState.capPage = totalPages end
if uiState.capPage < 1 then uiState.capPage = 1 end
if #stats == 0 then
drawText(win, padX + 2, listTop, tr("No storage detected.", "未检测到仓储容器"), colors.brown, colors.gray, cardW - 4)
else
local sIdx = (uiState.capPage - 1) * listRows + 1
local eIdx = math.min(#stats, sIdx + listRows - 1)
local lblW = (cardW >= 46) and 11 or 8
local statW = (cardW >= 46) and 12 or 5
local trackX = padX + 1 + lblW + 1
local trackW = math.max(6, cardW - lblW - statW - 4)
for i = sIdx, eIdx do
local st = stats[i]
local ry = listTop + (i - sIdx)
local cCol = (st.pct >= 85) and colors.red or ((st.pct >= 70) and colors.orange or colors.lime)
drawText(win, padX + 1, ry, st.label, colors.white, colors.gray, lblW)
FN.fillRect(win, trackX, ry, trackW, 1, colors.black)
local fw = math.floor((st.pct / 100) * trackW + 0.4)
if st.used > 0 and fw == 0 then fw = 1 end
if fw > 0 then FN.fillRect(win, trackX, ry, math.min(trackW, fw), 1, cCol) end
local rTxt = (cardW >= 46)
and string.format("%3d%% %d/%d", st.pct, st.used, st.total)
or string.format("%3d%%", st.pct)
drawText(win, trackX + trackW + 1, ry, rTxt, (st.pct >= 85) and colors.pink or colors.cyan, colors.gray, statW + 1)
end
end
end
local actY = topY + cardH - 1
local fb = (uiState.vaultFeedback and os.clock() < uiState.vaultFeedback.untilTime) and uiState.vaultFeedback or nil
local dfLbl = ico("*", "✦ ") .. tr("DEFRAG VAULTS", "一键理仓 (合并碎格)")
local dfBg, dfFg = colors.lime, colors.black
if fb and fb.kind == "defrag" then
dfLbl = fb.text
dfBg = (fb.state == "busy") and colors.yellow or ((fb.state == "ok") and colors.cyan or colors.orange)
dfFg = colors.black
end
local midId = isLogView and "v_clear_logs" or "v_defrag"
local midLbl = isLogView and tr("CLEAR LOGS", "清空多日日志缓存") or dfLbl
local midBg = isLogView and colors.red or dfBg
local midFg = isLogView and colors.white or dfFg
if totalPages > 1 then
drawButton(win, btns, "vc_prev", padX + 1, actY, 4, ico("<", "◀"), uiState.capPage > 1 and colors.blue or colors.lightGray, colors.white)
drawButton(win, btns, midId, padX + 6, actY, math.max(10, cardW - 12), midLbl, midBg, midFg)
drawButton(win, btns, "vc_next", padX + cardW - 5, actY, 4, ico(">", "▶"), uiState.capPage < totalPages and colors.blue or colors.lightGray, colors.white)
else
drawButton(win, btns, midId, padX + 1, actY, cardW - 2, midLbl, midBg, midFg)
end
else
local padX, topY, cardW, cardH = 2, 3, w - 2, h - 4
FN.fillRect(win, padX, topY, cardW, cardH, colors.gray)
drawCardHeader(win, padX, topY, cardW, tr(" FLUID TANK TELEMETRY", " 流体罐区实时液位"),
string.format("%s:%d", tr("Tanks", "储罐"), #TANKS), colors.cyan, colors.cyan)
if #uiState.fluidList == 0 then
drawText(win, padX + 2, topY + 2, tr("No fluid detected.", "当前未检测到含液体的储罐"), colors.brown, colors.gray, cardW - 4)
else
local colW = (cardW >= 46) and 9 or 7
local perPage = math.max(1, math.floor((cardW - 2) / (colW + 1)))
local totalPages = math.max(1, math.ceil(#uiState.fluidList / perPage))
if uiState.fluidPage > totalPages then uiState.fluidPage = totalPages end
local sIdx = (uiState.fluidPage - 1) * perPage + 1
local eIdx = math.min(#uiState.fluidList, sIdx + perPage - 1)
local shown = eIdx - sIdx + 1
local totalGridW = shown * colW + (shown - 1)
local startX = padX + math.floor(math.max(1, (cardW - totalGridW) / 2))
local barTop = topY + 3
local barH = math.max(3, cardH - 7)
for idx = sIdx, eIdx do
local f = uiState.fluidList[idx]
local cx = startX + (idx - sIdx) * (colW + 1)
local isLow = (CONFIG.LOW_FLUID_PCT or 0) > 0 and f.pct <= CONFIG.LOW_FLUID_PCT
local fCol = isLow and colors.red or FN.getFluidColor(f.id)
local pctTxt = isLow and ("!" .. f.pct .. "%") or (f.pct .. "%")
drawText(win, cx + math.floor(math.max(0, colW - #pctTxt) / 2), topY + 2, pctTxt,
isLow and colors.pink or colors.white, colors.gray)
local tubeW = math.max(3, colW - 2)
local tx = cx + math.floor((colW - tubeW) / 2)
pxDrawFluidTube(win, tx, barTop, tubeW, barH, f.pct, (f.amount or 0) > 0, fCol, colors.black)
local amtStr = FN.formatMb(f.amount)
drawText(win, cx + math.floor(math.max(0, colW - #amtStr) / 2), barTop + barH + 1, amtStr, colors.cyan, colors.gray)
local nTxt = utf8Truncate(f.name, colW)
drawText(win, cx + math.floor(math.max(0, colW - utf8Width(nTxt)) / 2), barTop + barH + 2, nTxt, colors.yellow, colors.gray)
end
if totalPages > 1 then
local navY = topY + cardH - 1
drawButton(win, btns, "vf_prev", padX + 1, navY, 4, ico("<", "◀"), colors.blue, colors.white)
local pStr = string.format("%d/%d", uiState.fluidPage, totalPages)
drawText(win, padX + math.floor((cardW - #pStr) / 2), navY, pStr, colors.brown, colors.gray)
drawButton(win, btns, "vf_next", padX + cardW - 5, navY, 4, ico(">", "▶"), colors.blue, colors.white)
end
end
end
if uiState.toast ~= "" and os.clock() < uiState.toastUntil then
local tBg = (uiState.toastLevel == "err") and colors.red
or ((uiState.toastLevel == "warn") and colors.orange or colors.lime)
local tFg = (uiState.toastLevel == "err") and colors.white or colors.black
FN.fillRect(win, 1, h, w, 1, tBg)
drawText(win, 2, h, ico("* ", "● ") .. uiState.toast, tFg, tBg, w - 3)
else
FN.fillRect(win, 1, h, w, 1, colors.gray)
local rightLim = w - 1
local boxTxt = string.format("%s:%s", tr("Box", "取货箱"), FN.hasOutputChest() and tr("OK", "就绪") or tr("Unset", "未设"))
local boxW = utf8Width(boxTxt)
if rightLim - boxW >= 18 then
local boxX = math.max(18, w - boxW - 2)
drawText(win, boxX, h, boxTxt, colors.brown, colors.gray)
rightLim = boxX - 2
end
local curX = 2
local vltTxt = string.format("%s:%d", tr("Vlt", "仓"), #STORAGES)
local vltW = utf8Width(vltTxt)
if curX + vltW <= rightLim then
drawText(win, curX, h, vltTxt, isStr and colors.lime or colors.brown, colors.gray)
table.insert(btns, { id = "v_tab_str", x1 = curX, y1 = h, x2 = curX + vltW - 1, y2 = h })
curX = curX + vltW + 2
end
local tnkTxt = string.format("%s:%d", tr("Tnk", "罐"), #TANKS)
local tnkW = utf8Width(tnkTxt)
if curX + tnkW <= rightLim then
drawText(win, curX, h, tnkTxt, isFld and colors.cyan or colors.brown, colors.gray)
table.insert(btns, { id = "v_tab_fld", x1 = curX, y1 = h, x2 = curX + tnkW - 1, y2 = h })
curX = curX + tnkW + 2
end
if kin and kin.hasAny then
local kParts = {}
local kCol = colors.lime
if #(kin.stressList or {}) > 0 then
if kin.over then
table.insert(kParts, tr("SU:OVER!", "应力:过载!"))
kCol = colors.red
else
table.insert(kParts, string.format("SU:%d%%", kin.maxPct or 0))
if (kin.maxPct or 0) >= 85 then kCol = colors.red
elseif (kin.maxPct or 0) >= 70 then kCol = colors.orange end
end
end
local showRpm = (kin.mainRaw ~= nil) and kin.mainRaw or kin.mainRpm
if showRpm ~= nil then
local rStr = (showRpm == math.floor(showRpm)) and tostring(math.floor(showRpm)) or string.format("%.1f", showRpm)
table.insert(kParts, rStr .. "RPM")
if showRpm < 0 and kCol == colors.lime then kCol = colors.orange end
end
local kTxt = table.concat(kParts, " ")
local kW = utf8Width(kTxt)
if kW > 0 and curX + kW <= rightLim then
drawText(win, curX, h, kTxt, kCol, colors.gray)
table.insert(btns, { id = "v_jump_kin", x1 = curX, y1 = h, x2 = curX + kW - 1, y2 = h })
end
end
end
end
function FN.renderHistory(win, w, h, btns)
win.setBackgroundColor(colors.black)
win.setTextColor(colors.white)
win.clear()
local isExpTab = (uiState.histTab == "express")
local isNewsTab = (uiState.histTab == "news")
local isJobsTab = (not isExpTab) and (not isNewsTab)
FN.fillRect(win, 1, 1, w, 1, colors.blue)
local tabW = (w >= 58) and 9 or 7
drawButton(win, btns, "h_tab_jobs", 2, 1, tabW, (tabW >= 9) and tr("PROD LOG", "生产记录") or tr("JOBS", "生产"),
isJobsTab and colors.lime or colors.gray, isJobsTab and colors.black or colors.brown)
drawButton(win, btns, "h_tab_exp", 2 + tabW + 1, 1, tabW, (tabW >= 9) and tr("RECEIPTS", "快递小票") or tr("EXPR", "小票"),
isExpTab and colors.cyan or colors.gray, isExpTab and colors.black or colors.brown)
drawButton(win, btns, "h_tab_news", 2 + (tabW + 1) * 2, 1, tabW, (tabW >= 9) and tr("DAILY", "莫奈早报") or tr("NEWS", "早报"),
isNewsTab and colors.yellow or colors.gray, isNewsTab and colors.black or colors.brown)
if isExpTab and w >= 56 then
local dLbl = uiState.histDetail and tr("Det:ON", "详情:开") or tr("Det:--", "详情:关")
drawButton(win, btns, "h_toggle_detail", 2 + (tabW + 1) * 3, 1, 8, dLbl,
uiState.histDetail and colors.yellow or colors.gray, uiState.histDetail and colors.black or colors.brown)
end
if not isNewsTab then
drawButton(win, btns, "hist_clear", w - 12, 1, 6, tr("Clear", "清空"), colors.red, colors.white)
end
drawButton(win, btns, "close_history", w - 5, 1, 5, tr("Back", "返回"), colors.lightGray, colors.white)
local padX, topY, cardW, cardH = 2, 3, w - 2, h - 4
if isNewsTab then
FN.fillRect(win, padX, topY, cardW, cardH, colors.gray)
local pages = FN.buildMonetDailyPages()
if uiState.newsPage > #pages then uiState.newsPage = #pages end
if uiState.newsPage < 1 then uiState.newsPage = 1 end
local pg = pages[uiState.newsPage]
drawCardHeader(win, padX, topY, cardW, " " .. (pg and pg.title or "莫奈早报"),
string.format("%d/%d版", uiState.newsPage, #pages), colors.yellow, colors.yellow)
local rx, rw = padX + 1, cardW - 2
local maxRows = math.max(3, cardH - 4)
if pg and pg.rows then
for i = 1, math.min(maxRows, #pg.rows) do
local row = pg.rows[i]
local ry = topY + i
local isHdr = row.text:find("【", 1, true) or row.text:find("★", 1, true)
local col = isHdr and colors.yellow or (row.text:sub(1, 1) == "!" and colors.orange or colors.white)
if row.right and row.right ~= "" then
local rW = utf8Width(row.right)
drawText(win, rx, ry, row.text, col, colors.gray, math.max(4, rw - rW - 1))
drawText(win, rx + rw - rW, ry, row.right, colors.lime, colors.gray)
else
drawText(win, rx, ry, row.text, col, colors.gray, rw)
end
end
end
local ctrlY = topY + cardH - 1
FN.fillRect(win, padX, ctrlY, cardW, 1, colors.lightGray)
drawButton(win, btns, "h_news_prev", padX, ctrlY, 3, "\17", uiState.newsPage > 1 and colors.blue or colors.gray, colors.white)
drawButton(win, btns, "h_news_next", padX + 4, ctrlY, 3, "\16", uiState.newsPage < #pages and colors.blue or colors.gray, colors.white)
local langW = 7
local langLbl = (uiState.printLang == "en") and "印:EN" or "印:中文"
drawButton(win, btns, "h_toggle_printlang", padX + 8, ctrlY, langW, langLbl,
(uiState.printLang == "en") and colors.yellow or colors.purple,
(uiState.printLang == "en") and colors.black or colors.white)
local remW = cardW - 17
local anW = math.floor(remW / 2)
local anLbl = uiState.autoNews and tr("Auto:ON", "每日印:开") or tr("Auto:OFF", "每日印:关")
drawButton(win, btns, "h_toggle_autonews", padX + 16, ctrlY, anW, anLbl,
uiState.autoNews and colors.lime or colors.gray,
uiState.autoNews and colors.black or colors.white)
local hasPr = (peripheral.find("printer") ~= nil)
drawButton(win, btns, "h_print_news", padX + 17 + anW, ctrlY, remW - anW,
hasPr and (ico(">", "▶") .. tr(" PRINT", " 印早报")) or tr("NO PRTR", "无打印机"),
hasPr and colors.cyan or colors.gray,
hasPr and colors.black or colors.brown)
return
end
if isJobsTab then
FN.fillRect(win, padX, topY, cardW, cardH, colors.gray)
local list = uiState.jobHistory or {}
drawCardHeader(win, padX, topY, cardW, tr(" RECENT PRODUCTION RUNS", " 最近生产记录"), tostring(#list), colors.cyan, colors.cyan)
local listRows = math.max(3, cardH - 3)
local totalPages = math.max(1, math.ceil(math.max(1, #list) / listRows))
if uiState.histPage > totalPages then uiState.histPage = totalPages end
if uiState.histPage < 1 then uiState.histPage = 1 end
if #list == 0 then
drawText(win, padX + 2, topY + 2, tr("No completed jobs yet.", "暂无生产历史记录"), colors.brown, colors.gray, cardW - 4)
else
local sIdx = (uiState.histPage - 1) * listRows + 1
local eIdx = math.min(#list, sIdx + listRows - 1)
for i = sIdx, eIdx do
local it = list[i]
local ry = topY + 1 + (i - sIdx)
local srcTag = (it.src == "auto") and tr("[AUT]", "[被动]")
or ((it.src == "cart") and tr("[CRT]", "[车单]") or tr("[MAN]", "[手动]"))
local srcCol = (it.src == "auto") and colors.cyan or ((it.src == "cart") and colors.purple or colors.lime)
local resTag = (it.result == "ok") and tr("OK", "完成")
or ((it.result == "cancel") and tr("STOP", "取消") or tr("LOW", "缺料"))
local resCol = (it.result == "ok") and colors.lime or ((it.result == "cancel") and colors.orange or colors.pink)
drawText(win, padX + 1, ry, srcTag, srcCol, colors.gray)
local nameX = padX + 1 + utf8Width(srcTag) + 1
local rightInfo = string.format("x%-4d %s %s", it.qty or 0, formatDuration(it.elapsed or 0), resTag)
local rw = utf8Width(rightInfo)
local dispName = CONFIG.ENABLE_CN_UI and getCnName(it.name) or it.name
drawText(win, nameX, ry, dispName, colors.white, colors.gray, math.max(4, cardW - (nameX - padX) - rw - 2))
drawText(win, padX + cardW - rw - 1, ry, rightInfo, resCol, colors.gray)
end
end
local navY = topY + cardH - 1
FN.fillRect(win, padX, navY, cardW, 1, colors.lightGray)
drawButton(win, btns, "h_prev", padX, navY, 5, "\17", uiState.histPage > 1 and colors.blue or colors.gray, colors.white)
local pStr = string.format("%d/%d", uiState.histPage, totalPages)
drawText(win, padX + math.floor((cardW - #pStr) / 2), navY, pStr, colors.white, colors.lightGray)
drawButton(win, btns, "h_next", padX + cardW - 5, navY, 5, "\16", uiState.histPage < totalPages and colors.blue or colors.gray, colors.white)
return
end
local orders = uiState.expOrders or {}
if #orders == 0 then
uiState.expHistSelIdx = 1
elseif (uiState.expHistSelIdx or 1) > #orders then
uiState.expHistSelIdx = #orders
elseif (uiState.expHistSelIdx or 1) < 1 then
uiState.expHistSelIdx = 1
end
local showSplit = uiState.histDetail and (w >= 48)
local leftW = showSplit and math.floor((cardW - 1) * 0.50) or cardW
local rightX = padX + leftW + 1
local rightW = cardW - leftW - 1
FN.fillRect(win, padX, topY, leftW, cardH, colors.gray)
drawCardHeader(win, padX, topY, leftW, tr(" EXPRESS LOGS", " 速递发货记录"), tostring(#orders), colors.cyan, colors.cyan)
local listRows = math.max(3, cardH - 3)
local totalPages = math.max(1, math.ceil(math.max(1, #orders) / listRows))
if uiState.histPage > totalPages then uiState.histPage = totalPages end
if uiState.histPage < 1 then uiState.histPage = 1 end
if #orders == 0 then
drawText(win, padX + 2, topY + 2, tr("No express orders yet.", "暂无速递记录(发货后自动生成)"), colors.brown, colors.gray, leftW - 3)
else
local sIdx = (uiState.histPage - 1) * listRows + 1
local eIdx = math.min(#orders, sIdx + listRows - 1)
for i = sIdx, eIdx do
local od = orders[i]
local ry = topY + 1 + (i - sIdx)
local isSel = (i == uiState.expHistSelIdx)
local rBg = isSel and colors.blue or colors.gray
FN.fillRect(win, padX, ry, leftW, 1, rBg)
if isSel then drawText(win, padX, ry, "\149", colors.yellow, rBg) end
local tag = string.format("#%02d %s", (od.seq or i) % 100, od.time or "")
local qTxt = (od.ok and ("x" .. tostring(od.totalSent or od.sent or 0)) or tr("FAIL", "失败"))
local rCol = od.ok and colors.lime or colors.pink
local lineTxt = string.format("%s %s->%s", tag, tostring(od.name or "?"), tostring(od.addr or "?"))
drawText(win, padX + 1, ry, lineTxt, isSel and colors.yellow or colors.white, rBg, math.max(4, leftW - utf8Width(qTxt) - 3))
drawText(win, padX + leftW - utf8Width(qTxt) - 1, ry, qTxt, rCol, rBg)
table.insert(btns, { id = "h_exp_sel_" .. i, x1 = padX, y1 = ry, x2 = padX + leftW - 1, y2 = ry })
end
end
local navY = topY + cardH - 1
FN.fillRect(win, padX, navY, leftW, 1, colors.lightGray)
drawButton(win, btns, "h_prev", padX, navY, 4, "\17", uiState.histPage > 1 and colors.blue or colors.gray, colors.white)
local pStr = string.format("%d/%d", uiState.histPage, totalPages)
drawText(win, padX + math.floor((leftW - #pStr) / 2), navY, pStr, colors.white, colors.lightGray)
drawButton(win, btns, "h_next", padX + leftW - 4, navY, 4, "\16", uiState.histPage < totalPages and colors.blue or colors.gray, colors.white)
if showSplit then
FN.fillRect(win, rightX, topY, rightW, cardH, colors.gray)
local sel = orders[uiState.expHistSelIdx]
local seqTag = sel and string.format("#%04d", sel.seq or uiState.expHistSelIdx) or "---"
drawCardHeader(win, rightX, topY, rightW, tr(" DIGITAL RECEIPT", " 电子速递小票"), seqTag, colors.yellow, colors.yellow)
local rx = rightX + 1
local rw = rightW - 2
if not sel then
drawText(win, rx, topY + 2, tr("Select an order to view.", "点击左侧单号查看电子小票"), colors.brown, colors.gray, rw)
else
local cy = topY + 1
drawText(win, rx, cy, string.format("%s %s  %s %s", tr("Time:", "时间:"), sel.time or "-", tr("Src:", "来源:"), sel.source or tr("Host", "中控台")), colors.cyan, colors.gray, rw)
cy = cy + 1
drawText(win, rx, cy, string.format("%s %s", tr("To:", "发往蛙港:"), tostring(sel.addr or "-")), colors.yellow, colors.gray, rw)
cy = cy + 1
if sel.kitName and sel.kitName ~= "" then
drawText(win, rx, cy, tr("Kit: ", "施工套装: ") .. tostring(sel.kitName), colors.magenta, colors.gray, rw)
cy = cy + 1
end
drawText(win, rx, cy, string.rep("-", rw), colors.brown, colors.gray, rw)
cy = cy + 1
local items = sel.items or { { name = sel.name, qty = sel.totalSent or sel.sent or 0 } }
local maxItemY = topY + cardH - 4
for idx, it in ipairs(items) do
if cy > maxItemY then
drawText(win, rx, maxItemY, string.format("... +%d %s", #items - idx + 1, tr("more", "项")), colors.brown, colors.gray, rw)
break
end
local qStr = "x" .. tostring(it.qty or 0)
local qW = utf8Width(qStr)
drawText(win, rx, cy, tostring(idx) .. ". " .. tostring(it.name or it.id or "?"), colors.white, colors.gray, math.max(4, rw - qW - 1))
drawText(win, rx + rw - qW, cy, qStr, colors.lime, colors.gray)
cy = cy + 1
end
local sumY = topY + cardH - 3
drawText(win, rx, sumY, string.format("%s %d%s / %d%s  [%s]",
tr("Total:", "总计:"), #items, tr("k", "项"), sel.totalSent or sel.sent or 0, tr("pcs", "件"),
sel.ok and tr("SENT", "已发") or tr("FAIL", "失败")),
sel.ok and colors.lime or colors.pink, colors.gray, rw)
end
local ctrlY = topY + cardH - 1
local langW = 6
local langLbl = (uiState.printLang == "en") and "EN" or "中文"
drawButton(win, btns, "h_toggle_printlang", rx, ctrlY, langW, langLbl,
(uiState.printLang == "en") and colors.yellow or colors.purple,
(uiState.printLang == "en") and colors.black or colors.white)
local remR = rw - langW - 2
local apW = math.floor(remR / 2)
local apLbl = uiState.autoPrint and tr("Auto:ON", "自动:开") or tr("Auto:OFF", "自动:关")
drawButton(win, btns, "v_toggle_print", rx + langW + 1, ctrlY, apW, apLbl,
uiState.autoPrint and colors.lime or colors.lightGray,
uiState.autoPrint and colors.black or colors.white)
local hasPr = (peripheral.find("printer") ~= nil)
local canManPr = (sel ~= nil) and hasPr
drawButton(win, btns, "h_print_sel", rx + langW + 2 + apW, ctrlY, remR - apW,
hasPr and (ico(">", "▶") .. tr(" PRT", " 打印")) or tr("NO PR", "无印"),
canManPr and colors.cyan or colors.lightGray,
canManPr and colors.black or colors.brown)
else
local ctrlY = topY + cardH - 2
if ctrlY > topY + 1 then
local apLbl = uiState.autoPrint and tr("Auto-Print: ON", "自动打印小票: 开") or tr("Auto-Print: OFF", "自动打印小票: 关")
drawButton(win, btns, "v_toggle_print", padX + 1, ctrlY, math.min(20, leftW - 2), apLbl,
uiState.autoPrint and colors.lime or colors.lightGray,
uiState.autoPrint and colors.black or colors.white)
end
end
end
function FN.buildRecipeTree(rec, targetItems)
local qty = (targetItems and targetItems > 0) and targetItems or (CONFIG.DEFAULT_TARGET or 16)
local nodes = {}
local fluidHave = {}
for _, f in ipairs(uiState.fluidList or {}) do fluidHave[f.id] = f.amount or 0 end
local function countAlts(outId)
local alts = outId and RECIPES_BY_OUTPUT[outId]
return (type(alts) == "table") and #alts or 0
end
local function collectChildren(r, batches)
local children = {}
local seenIdx = {}
local function addChild(kind, id, need, tag)
if not id or id == "" or need <= 0 then return end
local k = kind .. "|" .. id .. "|" .. tostring(tag or "")
if seenIdx[k] then
children[seenIdx[k]].need = children[seenIdx[k]].need + need
else
table.insert(children, { kind = kind, id = id, need = need, tag = tag })
seenIdx[k] = #children
end
end
if r.kind == "sequence" then
addChild("item", r.base, batches, r.baseTag)
local loops = r.loops or 1
for _, st in ipairs(r.steps or {}) do
local sType = st.type or st.kind
local sItem = st.item or st.held
if sType == "deploy" and sItem then
addChild("item", sItem, batches * loops, st.itemTag)
elseif sType == "spout" and st.fluid then
addChild("fluid", st.fluid, (st.amount or 0) * batches * loops, nil)
end
end
elseif r.kind == "deploy" then
addChild("item", r.base, batches, r.baseTag)
addChild("item", r.held, batches, r.heldTag)
else
for _, inp in ipairs(r.inputs or {}) do
if type(inp) == "table" and inp[1] then
addChild("item", inp[1], (inp[2] or 1) * batches, inp.tag)
end
end
for _, fl in ipairs(r.fluids or {}) do
if type(fl) == "table" and fl[1] then
addChild("fluid", fl[1], (fl[2] or 0) * batches, nil)
end
end
end
return children
end
local function walk(r, needItems, depth, prefix, isLast, tagOnNode, visiting)
if not r or depth > 5 then return end
local batches = math.max(1, math.ceil(needItems / math.max(1, r.outCount or 1)))
local outId = r.output or r.name
local have = uiState.itemCounts[outId] or 0
local branch = (depth == 0) and "" or (prefix .. (isLast and ico("`-", "└") or ico("|-", "├")))
table.insert(nodes, {
id = #nodes + 1,
depth = depth,
prefix = branch,
nodeType = "recipe",
itemId = outId,
name = FN.itemDisplayName(outId),
need = needItems,
have = have,
short = math.max(0, needItems - have),
rec = r,
altCount = countAlts(outId),
tag = tagOnNode,
isRoot = (depth == 0),
})
local nextVis = {}
for k, v in pairs(visiting) do nextVis[k] = v end
nextVis[outId] = true
local childPrefix = (depth == 0) and "" or (prefix .. (isLast and "  " or ico("| ", "│ ")))
local children = collectChildren(r, batches)
for ci, ch in ipairs(children) do
local chLast = (ci == #children)
local chBranch = childPrefix .. (chLast and ico("`-", "└") or ico("|-", "├"))
if ch.kind == "fluid" then
local _, subFlRec = FN.findRecipeIdxByOutput(ch.id)
if subFlRec and not nextVis[ch.id] and depth < 4 then
walk(subFlRec, ch.need, depth + 1, childPrefix, chLast, nil, nextVis)
else
local fh = fluidHave[ch.id] or 0
table.insert(nodes, {
id = #nodes + 1,
depth = depth + 1,
prefix = chBranch,
nodeType = "fluid",
itemId = ch.id,
name = FN.fluidDisplayName(ch.id),
need = ch.need,
have = fh,
short = math.max(0, ch.need - fh),
altCount = countAlts(ch.id),
tag = nil,
isRoot = false,
})
end
else
local _, subRec = FN.findRecipeIdxByOutput(ch.id)
if subRec and not nextVis[ch.id] and depth < 4 then
walk(subRec, ch.need, depth + 1, childPrefix, chLast, ch.tag, nextVis)
else
local ih = uiState.itemCounts[ch.id] or 0
table.insert(nodes, {
id = #nodes + 1,
depth = depth + 1,
prefix = chBranch,
nodeType = "item",
itemId = ch.id,
name = FN.itemDisplayName(ch.id),
need = ch.need,
have = ih,
short = math.max(0, ch.need - ih),
altCount = countAlts(ch.id),
tag = ch.tag,
isRoot = false,
})
end
end
end
end
walk(rec, qty, 0, "", true, nil, {})
return nodes
end
local function summarizeRecipeInputsShort(r)
if not r then return "" end
local parts = {}
if r.kind == "sequence" then
if r.base then table.insert(parts, FN.itemDisplayName(r.base)) end
table.insert(parts, string.format("%d%s", #(r.steps or {}), tr("st", "步")))
else
for _, inp in ipairs(r.inputs or {}) do
if type(inp) == "table" and inp[1] then
table.insert(parts, FN.itemDisplayName(inp[1]) .. "x" .. tostring(inp[2] or 1))
end
end
for _, fl in ipairs(r.fluids or {}) do
if type(fl) == "table" and fl[1] then
table.insert(parts, FN.fluidDisplayName(fl[1]) .. " " .. FN.formatMb(fl[2] or 0))
end
end
end
return table.concat(parts, "+")
end
function FN.getDirectTreeChildren(r, needItems)
if not r then return {} end
local batches = math.max(1, math.ceil((needItems or 1) / math.max(1, r.outCount or 1)))
local fluidHave = {}
for _, f in ipairs(uiState.fluidList or {}) do fluidHave[f.id] = f.amount or 0 end
local out = {}
local seen = {}
local function pushChild(kind, id, need, tag)
if not id or id == "" or need <= 0 then return end
local k = kind .. "|" .. id .. "|" .. tostring(tag or "")
if seen[k] then
out[seen[k]].need = out[seen[k]].need + need
out[seen[k]].short = math.max(0, out[seen[k]].need - out[seen[k]].have)
return
end
local have, name, subRec, altCount
local _, sr = FN.findRecipeIdxByOutput(id)
subRec = sr
local alts = RECIPES_BY_OUTPUT[id]
altCount = (type(alts) == "table") and #alts or 0
if kind == "fluid" then
have = fluidHave[id] or 0
name = FN.fluidDisplayName(id)
else
have = uiState.itemCounts[id] or 0
name = FN.itemDisplayName(id)
end
table.insert(out, {
nodeType = (kind == "fluid") and "fluid" or (subRec and "recipe" or "item"),
itemId = id,
name = name,
need = need,
have = have,
short = math.max(0, need - have),
rec = subRec,
altCount = altCount,
tag = tag,
isRoot = false,
})
seen[k] = #out
end
if r.kind == "sequence" then
pushChild("item", r.base, batches, r.baseTag)
local loops = r.loops or 1
for _, st in ipairs(r.steps or {}) do
local sType = st.type or st.kind
local sItem = st.item or st.held
if sType == "deploy" and sItem then
pushChild("item", sItem, batches * loops, st.itemTag)
elseif sType == "spout" and st.fluid then
pushChild("fluid", st.fluid, (st.amount or 0) * batches * loops, nil)
end
end
elseif r.kind == "deploy" then
pushChild("item", r.base, batches, r.baseTag)
pushChild("item", r.held, batches, r.heldTag)
else
for _, inp in ipairs(r.inputs or {}) do
if type(inp) == "table" and inp[1] then
pushChild("item", inp[1], (inp[2] or 1) * batches, inp.tag)
end
end
for _, fl in ipairs(r.fluids or {}) do
if type(fl) == "table" and fl[1] then
pushChild("fluid", fl[1], (fl[2] or 0) * batches, nil)
end
end
end
return out
end
local function boxBranchChar(up, down, left, right)
if up and down and left and right then return ico("+", "┼") end
if up and left and right then return ico("+", "┴") end
if down and left and right then return ico("+", "┬") end
if up and down and right then return ico("+", "├") end
if up and down and left then return ico("+", "┤") end
if down and right then return ico("+", "┌") end
if down and left then return ico("+", "┐") end
if up and right then return ico("+", "└") end
if up and left then return ico("+", "┘") end
if up or down then return ico("|", "│") end
return ico("-", "─")
end
function FN.renderBom(win, w, h, btns)
win.setBackgroundColor(colors.black)
win.setTextColor(colors.white)
win.clear()
local rootRec = RECIPES[uiState.selectedIdx]
local targetQty = (uiState.targetStock and uiState.targetStock > 0) and uiState.targetStock or (CONFIG.DEFAULT_TARGET or 16)
local bom = rootRec and FN.computeRecipeBOM(rootRec, targetQty) or nil
local treeNodes = rootRec and FN.buildRecipeTree(rootRec, targetQty) or {}
uiState._treeNodesCache = treeNodes
FN.fillRect(win, 1, 1, w, 1, colors.blue)
local hdr = rootRec and (ico("*", "◆ ") .. tr("TREE: ", "配方树: ") .. recLabel(rootRec) .. " x" .. tostring(targetQty)) or tr("TREE", "配方树")
drawText(win, 2, 1, hdr, colors.yellow, colors.blue, w - 18)
if bom then
local estTxt = "~" .. formatDuration(bom.estSec)
drawText(win, w - 6 - #estTxt, 1, estTxt, colors.cyan, colors.blue)
end
drawButton(win, btns, "close_bom", w - 5, 1, 5, tr("Back", "返回"), colors.lightGray, colors.white)
local topY, bodyH = 3, h - 5
if not bom then
drawText(win, 2, 4, tr("No recipe selected.", "未选择配方"), colors.brown, colors.black)
return
end
local treeView = uiState.bomViewMode or "graph"
local selNode = nil
if w >= 48 then
local leftX = 2
local leftW = math.floor((w - 3) * 0.60)
local rightX = leftX + leftW + 1
local rightW = w - rightX
FN.fillRect(win, leftX, topY, leftW, bodyH, colors.gray)
local modeToggleLbl = (treeView == "graph") and tr("List", "切列表") or tr("Graph", "切图形")
local mtW = utf8Width(modeToggleLbl) + 2
if treeView == "graph" then
uiState.bomZoomStack = uiState.bomZoomStack or {}
local focusRec = rootRec
local focusNeed = targetQty
local focusIsRoot = true
local focusTag = nil
local validStack = {}
for _, entry in ipairs(uiState.bomZoomStack) do
local _, sr = FN.findRecipeIdxByOutput(entry.itemId)
if sr then
table.insert(validStack, entry)
focusRec = sr
focusNeed = entry.need or 1
focusIsRoot = false
focusTag = entry.tag
else
break
end
end
uiState.bomZoomStack = validStack
local focusOutId = focusRec.output or focusRec.name
local focusIsFluid = (#validStack > 0 and validStack[#validStack].isFluid == true)
local focusHave = uiState.itemCounts[focusOutId] or 0
if focusIsFluid then
focusHave = 0
for _, fl in ipairs(uiState.fluidList or {}) do
if fl.id == focusOutId then focusHave = fl.amount or 0; break end
end
end
local focusAlts = RECIPES_BY_OUTPUT[focusOutId]
local focusNode = {
nodeType = focusIsFluid and "fluid" or "recipe",
itemId = focusOutId,
name = focusIsFluid and FN.fluidDisplayName(focusOutId) or FN.itemDisplayName(focusOutId),
need = focusNeed,
have = focusHave,
short = math.max(0, focusNeed - focusHave),
rec = focusRec,
altCount = (type(focusAlts) == "table") and #focusAlts or 0,
tag = focusTag,
isRoot = focusIsRoot,
}
local children = FN.getDirectTreeChildren(focusRec, focusNeed)
uiState._graphFocusNode = focusNode
uiState._graphChildren = children
local gSel = tonumber(uiState.bomGraphSel) or 0
if gSel == -1 then
selNode = focusNode
elseif gSel >= 1 and gSel <= #children then
selNode = children[gSel]
else
uiState.bomGraphSel = 0
selNode = nil
end
drawCardHeader(win, leftX, topY, leftW, tr(" VISUAL TREE", " 可视化配方树"), "", colors.lime, colors.lime)
drawButton(win, btns, "tree_toggle_view", leftX + leftW - mtW, topY, mtW, modeToggleLbl, colors.lightGray, colors.cyan)
local canvasY = topY + 1
if #validStack > 0 then
local upLbl = tr(" < Up ", " < 返回上层 ")
local upW = utf8Width(upLbl)
drawButton(win, btns, "tree_zoom_up", leftX + 1, canvasY, upW, upLbl, colors.blue, colors.white)
local crumb = recLabel(rootRec)
for _, st in ipairs(validStack) do
crumb = crumb .. ">" .. FN.itemDisplayName(st.itemId)
end
drawText(win, leftX + 2 + upW, canvasY, crumb, colors.cyan, colors.gray, leftW - upW - 3)
canvasY = canvasY + 1
end
local pCardW = math.min(leftW - 4, 28)
local pCardX = leftX + math.floor((leftW - pCardW) / 2)
local pCardY = canvasY + ((bodyH >= 15 and #validStack == 0) and 1 or 0)
local pIsSel = (gSel == -1)
local pBg = pIsSel and colors.blue or colors.black
local pMeta = KIND_META[focusRec.kind] or { cn = focusRec.kind, label = focusRec.kind }
local pKindTxt = CONFIG.ENABLE_CN_UI and (pMeta.cn or focusRec.kind) or (pMeta.label or focusRec.kind)
FN.fillRect(win, pCardX, pCardY, pCardW, 3, pBg)
drawText(win, pCardX, pCardY, "\149", pIsSel and colors.yellow or colors.lime, pBg)
drawText(win, pCardX, pCardY + 1, "\149", pIsSel and colors.yellow or colors.lime, pBg)
drawText(win, pCardX, pCardY + 2, "\149", pIsSel and colors.yellow or colors.lime, pBg)
local pQtyStr = focusIsFluid and FN.formatMb(focusNeed) or ("x" .. tostring(focusNeed))
drawText(win, pCardX + 2, pCardY, focusNode.name, colors.yellow, pBg, pCardW - #pQtyStr - 4)
drawText(win, pCardX + pCardW - #pQtyStr - 1, pCardY, pQtyStr, colors.lime, pBg)
local pAltTag = (focusNode.altCount > 1) and (ico("<>", "⇄") .. tostring(focusNode.altCount)) or ""
drawText(win, pCardX + 2, pCardY + 1, "[" .. pKindTxt .. "]", colors.cyan, pBg, pCardW - utf8Width(pAltTag) - 4)
if #pAltTag > 0 then
drawText(win, pCardX + pCardW - utf8Width(pAltTag) - 1, pCardY + 1, pAltTag, colors.purple, pBg)
end
local fmtAmt = focusIsFluid and FN.formatMb or formatCount
local pStkTxt = (focusNode.short == 0)
and (tr("Stock:", "库存:") .. fmtAmt(focusHave))
or (tr("Need:", "缺:") .. fmtAmt(focusNode.short) .. " " .. tr("Stk:", "存:") .. fmtAmt(focusHave))
drawText(win, pCardX + 2, pCardY + 2, pStkTxt, focusNode.short == 0 and colors.lime or colors.orange, pBg, pCardW - 3)
table.insert(btns, { id = "graph_sel_parent", x1 = pCardX, y1 = pCardY, x2 = pCardX + pCardW - 1, y2 = pCardY + 2 })
local maxCols = (leftW >= 36) and 3 or 2
local totalChildPages = math.max(1, math.ceil(math.max(1, #children) / maxCols))
uiState.bomPage = math.max(1, math.min(totalChildPages, uiState.bomPage or 1))
local cStart = (uiState.bomPage - 1) * maxCols + 1
local cEnd = math.min(#children, cStart + maxCols - 1)
local pageCnt = math.max(0, cEnd - cStart + 1)
local pCenterX = pCardX + math.floor(pCardW / 2)
local stemY = pCardY + 3
local busY = pCardY + 4
local dropY = pCardY + 5
local childY = pCardY + 6
if pageCnt == 0 then
drawText(win, leftX + 2, busY, tr("No ingredients listed", "无子原料"), colors.brown, colors.gray, leftW - 4)
else
local cW = math.min(18, math.floor((leftW - 2 - (pageCnt - 1)) / pageCnt))
local rowW = pageCnt * cW + (pageCnt - 1)
local startX = leftX + math.floor((leftW - rowW) / 2)
local mids = {}
local midSet = {}
for k = 1, pageCnt do
local cx = startX + (k - 1) * (cW + 1)
local mx = cx + math.floor(cW / 2)
mids[k] = mx
midSet[mx] = true
end
drawText(win, pCenterX, stemY, ico("|", "│"), colors.lightGray, colors.gray)
local xMin = math.min(pCenterX, mids[1])
local xMax = math.max(pCenterX, mids[pageCnt])
for bx = xMin, xMax do
local ch = boxBranchChar(bx == pCenterX, midSet[bx] == true, bx > xMin, bx < xMax)
drawText(win, bx, busY, ch, colors.lightGray, colors.gray)
end
for k = 1, pageCnt do
local cIdx = cStart + k - 1
local isSelC = (gSel == cIdx)
drawText(win, mids[k], dropY, ico("v", "▼"), isSelC and colors.yellow or colors.lightGray, colors.gray)
end
local cardH = math.min(4, math.max(3, topY + bodyH - 1 - childY))
for k = 1, pageCnt do
local cIdx = cStart + k - 1
local ch = children[cIdx]
local cx = startX + (k - 1) * (cW + 1)
local isSelC = (gSel == cIdx)
local cBg = isSelC and colors.blue or colors.lightGray
local accent = (ch.nodeType == "fluid") and colors.cyan
or ((ch.short == 0) and colors.lime or colors.orange)
FN.fillRect(win, cx, childY, cW, cardH, cBg)
for rr = 0, cardH - 1 do
drawText(win, cx, childY + rr, "\149", isSelC and colors.yellow or accent, cBg)
end
drawText(win, cx + 1, childY, ch.name, isSelC and colors.yellow or colors.white, cBg, cW - 1)
local qTxt
if ch.nodeType == "fluid" then
qTxt = FN.formatMb(ch.need) .. (ch.short > 0 and "!" or "")
else
qTxt = (ch.short == 0)
and (string.format("x%d (%s)", ch.need, formatCount(ch.have)))
or (string.format("x%d -%d", ch.need, ch.short))
end
drawText(win, cx + 1, childY + 1, qTxt, ch.short == 0 and colors.lime or colors.orange, cBg, cW - 1)
local bTxt, bFg
if ch.tag then
bTxt = "#" .. tr("Tag", "可换料")
bFg = colors.yellow
elseif ch.altCount > 1 then
bTxt = ico("<>", "⇄") .. tostring(ch.altCount) .. tr("Alt", "路线")
bFg = colors.purple
elseif ch.rec then
bTxt = ico("v ", "▸ ") .. tr("Sub", "半成品")
bFg = colors.cyan
else
bTxt = (ch.nodeType == "fluid") and tr("Fluid", "流体") or tr("Raw", "底层料")
bFg = colors.brown
end
drawText(win, cx + 1, childY + 2, bTxt, bFg, cBg, cW - 1)
if cardH >= 4 and ch.rec then
local zLbl = ico("v ", "▼ ") .. tr("Expand", "展开子树")
drawButton(win, btns, "tree_zoom_in_" .. tostring(cIdx), cx + 1, childY + 3, cW - 1, zLbl,
colors.cyan, colors.black)
table.insert(btns, { id = "graph_sel_child_" .. tostring(cIdx), x1 = cx, y1 = childY, x2 = cx + cW - 1, y2 = childY + 2 })
else
table.insert(btns, { id = "graph_sel_child_" .. tostring(cIdx), x1 = cx, y1 = childY, x2 = cx + cW - 1, y2 = childY + cardH - 1 })
end
end
end
local navY = topY + bodyH - 1
if totalChildPages > 1 then
drawButton(win, btns, "b_prev", leftX, navY, 4, "\17", uiState.bomPage > 1 and colors.blue or colors.lightGray, colors.white)
local ps = string.format("%s %d/%d", tr("Grp", "原料组"), uiState.bomPage, totalChildPages)
drawText(win, leftX + math.floor((leftW - utf8Width(ps)) / 2), navY, ps, colors.white, colors.gray)
drawButton(win, btns, "b_next", leftX + leftW - 4, navY, 4, "\16", uiState.bomPage < totalChildPages and colors.blue or colors.lightGray, colors.white)
else
drawText(win, leftX + 1, navY, tr("Tap card to swap; Expand for sub-tree", "点卡片换料/换配方 · 点展开看下层"), colors.brown, colors.gray, leftW - 2)
end
else
local selIdx = tonumber(uiState.bomSelNode) or 0
if selIdx < 1 or selIdx > #treeNodes then selIdx = 0; uiState.bomSelNode = 0 end
selNode = (selIdx > 0) and treeNodes[selIdx] or nil
drawCardHeader(win, leftX, topY, leftW, tr(" RECIPE TREE", " 列表配方树"), "", colors.lime, colors.lime)
drawButton(win, btns, "tree_toggle_view", leftX + leftW - mtW, topY, mtW, modeToggleLbl, colors.lightGray, colors.cyan)
local maxRows = math.max(3, bodyH - 2)
local totalPages = math.max(1, math.ceil(math.max(1, #treeNodes) / maxRows))
if (uiState.bomPage or 1) > totalPages then uiState.bomPage = totalPages end
if (uiState.bomPage or 1) < 1 then uiState.bomPage = 1 end
local sIdx = (uiState.bomPage - 1) * maxRows + 1
local eIdx = math.min(#treeNodes, sIdx + maxRows - 1)
for i = sIdx, eIdx do
local nd = treeNodes[i]
local ry = topY + 1 + (i - sIdx)
local isSel = (i == selIdx)
local rowBg = isSel and colors.blue or colors.gray
FN.fillRect(win, leftX, ry, leftW, 1, rowBg)
local statStr = (nd.nodeType == "fluid") and FN.formatMb(nd.need)
or ((nd.short == 0) and ("x" .. tostring(nd.need)) or ("-" .. tostring(nd.short)))
local statFg = (nd.short == 0) and colors.lime or colors.orange
local badges = ""
if nd.tag then badges = badges .. "#" end
if nd.altCount > 1 then badges = badges .. ico("<>", "⇄") .. tostring(nd.altCount) end
local rightReserved = #statStr + 2 + ((#badges > 0) and (utf8Width(badges) + 1) or 0)
local preW = utf8Width(nd.prefix)
if preW > 0 then
drawText(win, leftX + 1, ry, nd.prefix, isSel and colors.cyan or colors.lightGray, rowBg)
end
local nameFg = isSel and colors.yellow or (nd.nodeType == "fluid" and colors.cyan or (nd.short == 0 and colors.white or colors.orange))
drawText(win, leftX + 1 + preW, ry, nd.name, nameFg, rowBg, math.max(2, leftW - preW - rightReserved - 1))
local rx = leftX + leftW - #statStr - 1
if #badges > 0 then
local bw = utf8Width(badges)
drawText(win, rx - bw - 1, ry, badges, nd.tag and colors.yellow or colors.purple, rowBg)
end
drawText(win, rx, ry, statStr, statFg, rowBg)
table.insert(btns, { id = "tree_sel_" .. tostring(i), x1 = leftX, y1 = ry, x2 = leftX + leftW - 1, y2 = ry })
end
local navY = topY + bodyH - 1
if totalPages > 1 then
drawButton(win, btns, "b_prev", leftX, navY, 4, "\17", uiState.bomPage > 1 and colors.blue or colors.lightGray, colors.white)
local ps = string.format("%d/%d", uiState.bomPage, totalPages)
drawText(win, leftX + math.floor((leftW - #ps) / 2), navY, ps, colors.white, colors.gray)
drawButton(win, btns, "b_next", leftX + leftW - 4, navY, 4, "\16", uiState.bomPage < totalPages and colors.blue or colors.lightGray, colors.white)
else
drawText(win, leftX + 1, navY, tr("#=Tag  <>=Alt routes", "#可换料  ⇄可换配方"), colors.brown, colors.gray, leftW - 2)
end
end
uiState._activeTreeNode = selNode
FN.fillRect(win, rightX, topY, rightW, bodyH, colors.gray)
if not selNode then
drawCardHeader(win, rightX, topY, rightW, tr(" RAW BOM", " 底层原料总账"), tostring(#bom.items + #bom.fluids), colors.cyan, colors.cyan)
local allRows = {}
for _, it in ipairs(bom.items) do table.insert(allRows, { kind = "item", d = it }) end
for _, fl in ipairs(bom.fluids) do table.insert(allRows, { kind = "fluid", d = fl }) end
local rMax = math.max(3, bodyH - 2)
local rPages = math.max(1, math.ceil(math.max(1, #allRows) / rMax))
uiState.bomRightPage = math.max(1, math.min(rPages, uiState.bomRightPage or 1))
local rs = (uiState.bomRightPage - 1) * rMax + 1
local re = math.min(#allRows, rs + rMax - 1)
for i = rs, re do
local row = allRows[i]
local ry = topY + 1 + (i - rs)
local d = row.d
local ok = (d.short == 0)
local statStr = (row.kind == "fluid")
and string.format("%s/%s", FN.formatMb(d.have), FN.formatMb(d.need))
or (ok and string.format("%s/%d", formatCount(d.have), d.need) or string.format("-%d(%d)", d.short, d.need))
drawText(win, rightX + 1, ry, d.name, ok and colors.white or colors.yellow, colors.gray, rightW - #statStr - 3)
drawText(win, rightX + rightW - #statStr - 1, ry, statStr, ok and colors.lime or colors.orange, colors.gray)
end
if rPages > 1 then
local rNavY = topY + bodyH - 1
drawButton(win, btns, "b_rprev", rightX, rNavY, 3, "\17", uiState.bomRightPage > 1 and colors.blue or colors.lightGray, colors.white)
local rps = string.format("%d/%d", uiState.bomRightPage, rPages)
drawText(win, rightX + math.floor((rightW - #rps) / 2), rNavY, rps, colors.white, colors.gray)
drawButton(win, btns, "b_rnext", rightX + rightW - 3, rNavY, 3, "\16", uiState.bomRightPage < rPages and colors.blue or colors.lightGray, colors.white)
end
else
local hasTag = (selNode.tag ~= nil and selNode.tag ~= "")
local hasAlts = (selNode.altCount > 1)
local rTab = uiState.bomRightTab or (hasTag and "tag" or (hasAlts and "route" or "info"))
if rTab == "tag" and not hasTag then rTab = hasAlts and "route" or "info" end
if rTab == "route" and not hasAlts then rTab = hasTag and "tag" or "info" end
uiState.bomRightTab = rTab
local backBomLbl = tr("BOM", "总账")
local backBomW = utf8Width(backBomLbl) + 2
drawCardHeader(win, rightX, topY, rightW, " " .. selNode.name, "", colors.yellow, colors.yellow)
drawButton(win, btns, "tree_clear_sel", rightX + rightW - backBomW, topY, backBomW, backBomLbl, colors.lightGray, colors.white)
local curY = topY + 1
if hasTag and hasAlts then
local t1 = tr("Material", "换原料")
local t2 = string.format("%s(%d)", tr("Route", "换配方"), selNode.altCount)
local w1 = utf8Width(t1) + 2
local w2 = utf8Width(t2) + 2
drawButton(win, btns, "tree_tab_tag", rightX + 1, curY, w1, t1,
rTab == "tag" and colors.yellow or colors.lightGray,
rTab == "tag" and colors.black or colors.white)
drawButton(win, btns, "tree_tab_route", rightX + 2 + w1, curY, w2, t2,
rTab == "route" and colors.purple or colors.lightGray, colors.white)
curY = curY + 1
end
if rTab == "tag" and hasTag then
local shortTag = selNode.tag:match(":(.+)$") or selNode.tag
local vpOn = (uiState.bomVaultPick == true)
local vpLbl = vpOn and tr("TagList", "看候选") or tr("AllVault", "仓库任选")
local vpW = utf8Width(vpLbl) + 2
local hasCustomTag = (type(uiState.prefTags) == "table" and uiState.prefTags[selNode.tag] ~= nil)
local rstW = 0
if hasCustomTag then
local rstLbl = tr("Reset", "恢复")
rstW = utf8Width(rstLbl) + 2
drawButton(win, btns, "tree_reset_tag", rightX + rightW - vpW - rstW - 2, curY, rstW, rstLbl, colors.red, colors.white)
rstW = rstW + 1
end
drawText(win, rightX + 1, curY, "#" .. shortTag, colors.yellow, colors.gray, math.max(4, rightW - vpW - rstW - 3))
drawButton(win, btns, "tree_vault_pick_toggle", rightX + rightW - vpW - 1, curY, vpW, vpLbl,
vpOn and colors.orange or colors.blue, vpOn and colors.black or colors.white)
curY = curY + 1
local cands = {}
if vpOn then
for id, cnt in pairs(uiState.itemCounts or {}) do
if cnt and cnt > 0 then
table.insert(cands, { id = id, stock = cnt })
end
end
table.sort(cands, function(a, b)
if a.stock ~= b.stock then return a.stock > b.stock end
return a.id < b.id
end)
else
cands = FN.getTagCandidates(selNode.tag, selNode.itemId)
end
uiState._treeTagCands = cands
local rMax = math.max(2, topY + bodyH - curY - 1)
local rPages = math.max(1, math.ceil(math.max(1, #cands) / rMax))
uiState.bomRightPage = math.max(1, math.min(rPages, uiState.bomRightPage or 1))
local rs = (uiState.bomRightPage - 1) * rMax + 1
local re = math.min(#cands, rs + rMax - 1)
if #cands == 0 then
drawText(win, rightX + 1, curY + 1, tr("No candidates found", "暂无候选，点右上「仓库任选」"), colors.brown, colors.gray, rightW - 2)
else
for i = rs, re do
local c = cands[i]
local ry = curY + (i - rs)
local isCur = (c.id == selNode.itemId)
local bg = isCur and colors.lime or ((c.stock > 0) and colors.lightGray or colors.gray)
local fg = isCur and colors.black or ((c.stock > 0) and colors.white or colors.brown)
FN.fillRect(win, rightX + 1, ry, rightW - 2, 1, bg)
local stkStr = formatCount(c.stock or 0)
local mark = isCur and ico("*", "✓") or " "
drawText(win, rightX + 1, ry, mark .. FN.itemDisplayName(c.id), fg, bg, rightW - #stkStr - 4)
drawText(win, rightX + rightW - #stkStr - 1, ry, stkStr, isCur and colors.black or ((c.stock > 0) and colors.lime or colors.brown), bg)
table.insert(btns, { id = "tree_pick_tag_" .. tostring(i), x1 = rightX + 1, y1 = ry, x2 = rightX + rightW - 2, y2 = ry })
end
end
if rPages > 1 then
local rNavY = topY + bodyH - 1
drawButton(win, btns, "b_rprev", rightX, rNavY, 3, "\17", uiState.bomRightPage > 1 and colors.blue or colors.lightGray, colors.white)
local rps = string.format("%d/%d", uiState.bomRightPage, rPages)
drawText(win, rightX + math.floor((rightW - #rps) / 2), rNavY, rps, colors.white, colors.gray)
drawButton(win, btns, "b_rnext", rightX + rightW - 3, rNavY, 3, "\16", uiState.bomRightPage < rPages and colors.blue or colors.lightGray, colors.white)
end
elseif rTab == "route" and hasAlts then
local alts = RECIPES_BY_OUTPUT[selNode.itemId] or {}
uiState._treeAltRoutes = alts
drawText(win, rightX + 1, curY, string.format("%s (%d)", tr("Choose Route", "选择合成路线"), #alts), colors.cyan, colors.gray, rightW - 2)
curY = curY + 1
local availH = math.max(2, topY + bodyH - curY - 1)
local perPage = math.max(1, math.floor(availH / 2))
local rPages = math.max(1, math.ceil(math.max(1, #alts) / perPage))
uiState.bomRightPage = math.max(1, math.min(rPages, uiState.bomRightPage or 1))
local rs = (uiState.bomRightPage - 1) * perPage + 1
local re = math.min(#alts, rs + perPage - 1)
for i = rs, re do
local ar = alts[i]
local ry = curY + (i - rs) * 2
local isCur = (selNode.rec == ar) or (RECIPE_BY_OUTPUT[selNode.itemId] == ar)
local bg = isCur and colors.blue or colors.lightGray
local meta = KIND_META[ar.kind] or { tag = "???", cn = ar.kind, label = ar.kind }
FN.fillRect(win, rightX + 1, ry, rightW - 2, 2, bg)
local title = string.format("%s[%s] -> x%d", isCur and ico("* ", "✓ ") or "",
CONFIG.ENABLE_CN_UI and (meta.cn or ar.kind) or (meta.label or ar.kind), ar.outCount or 1)
drawText(win, rightX + 2, ry, title, isCur and colors.yellow or colors.white, bg, rightW - 4)
local inSum = summarizeRecipeInputsShort(ar)
drawText(win, rightX + 2, ry + 1, inSum, isCur and colors.lime or colors.cyan, bg, rightW - 4)
table.insert(btns, { id = "tree_pick_route_" .. tostring(i), x1 = rightX + 1, y1 = ry, x2 = rightX + rightW - 2, y2 = ry + 1 })
end
if rPages > 1 then
local rNavY = topY + bodyH - 1
drawButton(win, btns, "b_rprev", rightX, rNavY, 3, "\17", uiState.bomRightPage > 1 and colors.blue or colors.lightGray, colors.white)
local rps = string.format("%d/%d", uiState.bomRightPage, rPages)
drawText(win, rightX + math.floor((rightW - #rps) / 2), rNavY, rps, colors.white, colors.gray)
drawButton(win, btns, "b_rnext", rightX + rightW - 3, rNavY, 3, "\16", uiState.bomRightPage < rPages and colors.blue or colors.lightGray, colors.white)
end
else
drawText(win, rightX + 1, curY, tr("ID: ", "物品ID: ") .. tostring(selNode.itemId), colors.brown, colors.gray, rightW - 2)
drawText(win, rightX + 1, curY + 2, string.format("%s: %s", tr("Need", "需求数量"),
selNode.nodeType == "fluid" and FN.formatMb(selNode.need) or tostring(selNode.need)), colors.white, colors.gray, rightW - 2)
drawText(win, rightX + 1, curY + 3, string.format("%s: %s", tr("In Stock", "当前库存"),
selNode.nodeType == "fluid" and FN.formatMb(selNode.have) or formatCount(selNode.have)),
selNode.short == 0 and colors.lime or colors.orange, colors.gray, rightW - 2)
if selNode.rec and not selNode.isRoot and treeView == "graph" then
local expLbl = ico("v ", "▼ ") .. tr("Inspect Sub-Recipe", "展开查看子配方")
local expW = math.min(rightW - 2, utf8Width(expLbl) + 2)
drawButton(win, btns, "tree_zoom_sel", rightX + 1, curY + 5, expW, expLbl, colors.cyan, colors.black)
else
drawText(win, rightX + 1, curY + 5, tr("No sub-recipe in library", "配方库暂无此原料的合成配方"), colors.brown, colors.gray, rightW - 2)
end
end
end
else
FN.fillRect(win, 1, topY, w, bodyH, colors.gray)
for i = 1, math.min(#treeNodes, bodyH) do
local nd = treeNodes[i]
local sStr = (nd.nodeType == "fluid") and FN.formatMb(nd.need) or ((nd.short == 0) and ("x" .. nd.need) or ("-" .. nd.short))
drawText(win, 2, topY + i - 1, nd.prefix .. nd.name, nd.short == 0 and colors.white or colors.yellow, colors.gray, w - #sStr - 3)
drawText(win, w - #sStr, topY + i - 1, sStr, nd.short == 0 and colors.lime or colors.orange, colors.gray)
end
end
local actY = h - 1
local half = math.floor((w - 3) / 2)
drawButton(win, btns, "add_cart", 2, actY, half, tr("+ADD TO CART", "+加入购物车"), colors.purple, colors.white)
drawButton(win, btns, "start", 3 + half, actY, w - half - 3, ico(">", "▶") .. " " .. tr("START CRAFT", "直接开工"), colors.lime, colors.black)
end
local SAVER_DIGITS = {
["0"] = { "###", "# #", "# #", "# #", "###" },
["1"] = { "  #", "  #", "  #", "  #", "  #" },
["2"] = { "###", "  #", "###", "#  ", "###" },
["3"] = { "###", "  #", "###", "  #", "###" },
["4"] = { "# #", "# #", "###", "  #", "  #" },
["5"] = { "###", "#  ", "###", "  #", "###" },
["6"] = { "###", "#  ", "###", "# #", "###" },
["7"] = { "###", "  #", "  #", "  #", "  #" },
["8"] = { "###", "# #", "###", "# #", "###" },
["9"] = { "###", "# #", "###", "  #", "###" },
[":"] = { "   ", " # ", "   ", " # ", "   " },
}
function FN.renderScreensaver(win, w, h, btns)
win.setBackgroundColor(colors.black)
win.setTextColor(colors.white)
win.clear()
local boxW = math.min(w - 4, math.max(26, math.floor(w * 0.72)))
local bx = math.floor((w - boxW) / 2) + 1
local midY = math.floor(h / 2)
local topY = math.max(2, midY - 5)
local botY = math.min(h - 1, midY + 5)
pxDrawRoundFrame(win, bx, topY, boxW, botY - topY + 1, colors.lightGray, colors.black)
local hdr = CONFIG.ENABLE_CN_UI and "莫奈加工中心  //  待机铭牌" or "PIXEL FACTORY OS  //  STANDBY"
drawText(win, bx + math.floor(math.max(0, boxW - utf8Width(hdr)) / 2), topY + 1, hdr, colors.brown, colors.black, boxW - 2)
local rawTime = textutils.formatTime(os.time(), true)
local hhmm = rawTime:match("^(%d+:%d+)") or "00:00"
if #hhmm == 4 then hhmm = "0" .. hhmm end
local clockW = pxMeasureBigDigits(hhmm)
if boxW >= clockW + 4 and (botY - topY) >= 6 then
local cx = bx + math.floor((boxW - clockW) / 2)
local cy = midY - 1
pxDrawBigDigits(win, cx, cy, hhmm, colors.yellow, colors.black)
else
drawText(win, bx + math.floor(math.max(0, boxW - #hhmm) / 2), midY, hhmm, colors.yellow, colors.black)
end
local kin = uiState.kinetic or {}
local suPct = kin.maxPct or 0
local rpm = 0
if kin.speedList and kin.speedList[1] then rpm = kin.speedList[1].rpm or 0 end
local vPct = (uiState.vaultTotal > 0) and math.floor(uiState.vaultUsed / uiState.vaultTotal * 100 + 0.5) or 0
local tele = string.format("SU:%d%%   %d RPM   VAULT:%d%%", suPct, rpm, vPct)
local teleY = math.min(botY - 2, midY + 4)
if teleY > topY + 1 then
drawText(win, bx + math.floor(math.max(0, boxW - #tele) / 2), teleY, tele, colors.lime, colors.black, boxW)
end
local motto = "This world is way too gentle."
if botY - 1 > teleY then
drawText(win, bx + math.floor(math.max(0, boxW - #motto) / 2), botY - 1, motto, colors.lightGray, colors.black, boxW)
end
end
local EDITOR_KINDS = {
{ id = "craft", cn = "动力合成" },
{ id = "press", cn = "动力压板" },
{ id = "mix", cn = "搅拌盆" },
{ id = "compact", cn = "辊压盆" },
{ id = "crush", cn = "粉碎轮" },
{ id = "saw", cn = "动力锯" },
{ id = "deploy", cn = "机械手" },
{ id = "spout", cn = "注液器" },
{ id = "wash", cn = "水洗" },
{ id = "smelt", cn = "熔炼" },
{ id = "smoke", cn = "烟熏" },
{ id = "haunt", cn = "缠魂" },
}
function FN.renderRecEdit(win, w, h, btns)
win.setBackgroundColor(colors.black)
win.setTextColor(colors.white)
win.clear()
local ed = uiState.recEdit
if not ed then
uiState.mode = "menu"
return FN.renderMenu(win, w, h, btns)
end
FN.fillRect(win, 1, 1, w, 1, colors.black)
local title = (ed.origName and ed.origName ~= "")
and tr(" EDIT RECIPE", " 编辑配方")
or tr(" NEW RECIPE", " 新建配方")
drawText(win, 2, 1, ico("+", "✎") .. title, colors.yellow, colors.black)
local closeW = 6
pxDrawPill(win, btns, "ed_close", w - closeW, 1, closeW, tr("Back", "返回"), colors.lightGray, colors.white, colors.black)
local rx = w - closeW - 1
local saveW = 10
pxDrawPill(win, btns, "ed_save", rx - saveW, 1, saveW, tr("Save", "保存生效"), colors.lime, colors.black, colors.black)
rx = rx - saveW - 1
local scanW = 10
pxDrawPill(win, btns, "ed_scan", rx - scanW, 1, scanW, tr("ScanBox", "扫箱填入"), colors.cyan, colors.black, colors.black)
rx = rx - scanW - 1
if ed.isCustom and ed.origName and rx > 22 then
local delW = 6
pxDrawPill(win, btns, "ed_del", rx - delW, 1, delW, tr("Del", "删除"), colors.red, colors.white, colors.black)
end
local topY = 3
local panelH = math.max(10, h - 4)
local leftX = 2
local leftW = math.floor((w - 3) * 0.48)
local rightX = leftX + leftW + 1
local rightW = w - rightX
FN.fillRect(win, leftX, topY, leftW, panelH, colors.gray)
drawCardHeader(win, leftX, topY, leftW, tr(" OUTPUT & MACHINE", " 成品与加工方式"), nil, nil, colors.yellow)
pxDrawCardRails(win, leftX, topY + 1, leftW, topY + panelH - 1, colors.lightGray, colors.gray, colors.black)
local outDisp = (ed.output and ed.output ~= "") and FN.itemDisplayName(ed.output) or tr("(Not set)", "(未选择成品)")
drawText(win, leftX + 2, topY + 1, tr("Out: ", "成品: ") .. outDisp,
(ed.output and ed.output ~= "") and colors.lime or colors.orange, colors.gray, leftW - 12)
pxDrawPill(win, btns, "ed_pick_out", leftX + leftW - 10, topY + 1, 9, tr("Pick", "选成品"), colors.blue, colors.yellow, colors.gray)
if ed.output and ed.output ~= "" then
drawText(win, leftX + 2, topY + 2, ed.output, colors.brown, colors.gray, leftW - 4)
else
drawText(win, leftX + 2, topY + 2, tr("Or put in chest & click ScanBox", "或放进出货箱后点「扫箱填入」"), colors.brown, colors.gray, leftW - 4)
end
local qtyY = topY + 4
drawText(win, leftX + 2, qtyY, string.format("%s: x%d", tr("Qty", "产出"), ed.outCount or 1), colors.white, colors.gray, 12)
local qx = leftX + 14
if qx + 15 <= leftX + leftW - 1 then
pxDrawPill(win, btns, "ed_out_m1", qx, qtyY, 4, "-1", colors.lightGray, colors.pink, colors.gray)
pxDrawPill(win, btns, "ed_out_p1", qx + 4, qtyY, 4, "+1", colors.lightGray, colors.lime, colors.gray)
pxDrawPill(win, btns, "ed_out_p4", qx + 8, qtyY, 4, "+4", colors.lightGray, colors.cyan, colors.gray)
pxDrawPill(win, btns, "ed_out_p16", qx + 12, qtyY, 5, "+16", colors.lightGray, colors.yellow, colors.gray)
end
local kTop = topY + 6
drawText(win, leftX + 2, kTop, tr("Machine:", "加工机器:"), colors.brown, colors.gray)
local cols = (leftW >= 34) and 3 or 2
local cw = math.floor((leftW - 4 - (cols - 1)) / cols)
for idx, km in ipairs(EDITOR_KINDS) do
local r0 = math.floor((idx - 1) / cols)
local c0 = (idx - 1) % cols
local ky = kTop + 1 + r0
if ky <= topY + panelH - 3 then
local isCur = (ed.kind == km.id)
pxDrawPill(win, btns, "ed_kind_" .. km.id,
leftX + 2 + c0 * (cw + 1), ky, cw,
CONFIG.ENABLE_CN_UI and km.cn or km.id,
isCur and colors.lime or colors.lightGray,
isCur and colors.black or colors.white, colors.gray)
end
end
local heatY = topY + panelH - 1
local heatVal = ed.heat or "none"
local heatLbl = (heatVal == "superheated") and tr("Heat: SUPER", "加热: 超级烈焰")
or ((heatVal == "heated") and tr("Heat: BLAZE", "加热: 烈焰人") or tr("Heat: NONE", "加热: 无需加热"))
pxDrawPill(win, btns, "ed_heat", leftX + 2, heatY, leftW - 4, heatLbl,
(heatVal ~= "none") and colors.orange or colors.lightGray,
(heatVal ~= "none") and colors.black or colors.white, colors.gray)
FN.fillRect(win, rightX, topY, rightW, panelH, colors.gray)
pxDrawCardRails(win, rightX, topY + 1, rightW, topY + panelH - 1, colors.lightGray, colors.gray, colors.black)
if ed.picking then
local pickTitle = (ed.picking == "output") and tr(" PICK OUTPUT FROM VAULT", " 从仓库选择成品") or tr(" PICK INGREDIENT FROM VAULT", " 从仓库添加原料")
drawCardHeader(win, rightX, topY, rightW, pickTitle, nil, nil, colors.cyan)
pxDrawPill(win, btns, "ed_pick_cancel", rightX + rightW - 8, topY, 7, tr("Cancel", "取消"), colors.red, colors.white, colors.gray)
local items = uiState.vaultItems or {}
local pRows = math.max(3, panelH - 3)
local totalP = math.max(1, math.ceil(math.max(1, #items) / pRows))
ed.pickPage = math.max(1, math.min(totalP, ed.pickPage or 1))
if #items == 0 then
drawText(win, rightX + 2, topY + 2, tr("Vault empty. Click ScanBox!", "仓库暂无缓存物品，请点「扫箱填入」"), colors.brown, colors.gray, rightW - 4)
else
local sI = (ed.pickPage - 1) * pRows + 1
local eI = math.min(#items, sI + pRows - 1)
for idx = sI, eI do
local it = items[idx]
local ry = topY + 1 + (idx - sI)
local nm = FN.itemDisplayName(it.id)
local cntS = tostring(it.count or 0)
drawText(win, rightX + 2, ry, "+ " .. nm, colors.white, colors.gray, rightW - #cntS - 5)
drawText(win, rightX + rightW - #cntS - 2, ry, cntS, colors.brown, colors.gray)
table.insert(btns, { id = "ed_pick_item_" .. idx, x1 = rightX + 1, y1 = ry, x2 = rightX + rightW - 2, y2 = ry })
end
end
local navY = topY + panelH - 1
pxDrawPill(win, btns, "ed_pick_prev", rightX + 1, navY, 4, "\17", ed.pickPage > 1 and colors.blue or colors.lightGray, colors.white, colors.gray)
local pStr = string.format("%d/%d", ed.pickPage, totalP)
drawText(win, rightX + math.floor((rightW - #pStr) / 2), navY, pStr, colors.brown, colors.gray)
pxDrawPill(win, btns, "ed_pick_next", rightX + rightW - 5, navY, 4, "\16", ed.pickPage < totalP and colors.blue or colors.lightGray, colors.white, colors.gray)
elseif ed.kind == "craft" then
local PAL_COLS = { colors.lime, colors.cyan, colors.yellow, colors.orange, colors.pink, colors.magenta, colors.lightBlue, colors.purple }
ed.grid = ed.grid or {{},{},{},{},{}}
ed.palette = ed.palette or {}
local palMap = {}
for pi, pid in ipairs(ed.palette) do palMap[pid] = pi end
local filledCnt = 0
for r = 1, 5 do
local row = ed.grid[r]
if type(row) == "table" then
for c = 1, 5 do if row[c] and row[c] ~= "" then filledCnt = filledCnt + 1 end end
end
end
drawCardHeader(win, rightX, topY, rightW, tr(" 5x5 CRAFTER", " 5x5 合成摆位"), tostring(filledCnt), colors.cyan, colors.cyan)
local hrx = rightX + rightW - 2 - #tostring(filledCnt)
local clrW = 6
if hrx - clrW > rightX + 12 then
pxDrawPill(win, btns, "ed_grid_clear", hrx - clrW, topY, clrW, tr("Clr", "清空"), colors.red, colors.white, colors.gray)
hrx = hrx - clrW - 1
end
local scW = 6
if hrx - scW > rightX + 12 then
pxDrawPill(win, btns, "ed_scan_crafter", hrx - scW, topY, scW, tr("Scan", "扫台"), colors.cyan, colors.black, colors.gray)
hrx = hrx - scW - 1
end
local addBW = 7
if hrx - addBW > rightX + 11 then
pxDrawPill(win, btns, "ed_pick_in", hrx - addBW, topY, addBW, tr("+Item", "+画笔"), colors.lime, colors.black, colors.gray)
end
local bx = rightX + 2
local by = topY + 1
local maxPal = math.min(#ed.palette, (rightW >= 34) and 8 or 5)
for pi = 1, maxPal do
local pid = ed.palette[pi]
local pCol = PAL_COLS[((pi - 1) % #PAL_COLS) + 1]
local isActB = (ed.brush == pid)
local pw = 3
if bx + pw <= rightX + rightW - 7 then
pxDrawPill(win, btns, "ed_brush_" .. pi, bx, by, pw, tostring(pi), isActB and pCol or colors.lightGray, isActB and colors.black or pCol, colors.gray)
bx = bx + pw + 1
end
end
local erAct = (ed.brush == "__ERASE__")
pxDrawPill(win, btns, "ed_brush_erase", rightX + rightW - 7, by, 6, tr("Ers", "橡皮"), erAct and colors.red or colors.lightGray, erAct and colors.white or colors.pink, colors.gray)
local bInfo = tr("Click +Item or Scan", "点「+画笔」选原料或点「扫台」")
local bCol = colors.brown
if ed.brush == "__ERASE__" then
bInfo = tr("Brush: ERASER (tap cell to clear)", "当前画笔: 橡皮 (点格子擦除)")
bCol = colors.pink
elseif ed.brush and ed.brush ~= "" then
local pIdx = palMap[ed.brush] or 1
bInfo = string.format("[%d] %s", pIdx, FN.itemDisplayName(ed.brush))
bCol = PAL_COLS[((pIdx - 1) % #PAL_COLS) + 1]
end
drawText(win, rightX + 2, topY + 2, bInfo, bCol, colors.gray, rightW - 4)
local cellW = (rightW >= 34) and 4 or 3
local gridW = cellW * 5 + 4
local gridX = rightX + 2
local gridY = topY + 4
for r = 1, 5 do
local row = ed.grid[r] or {}
local ry = gridY + (r - 1)
for c = 1, 5 do
local cx = gridX + (c - 1) * (cellW + 1)
local cid = row[c]
local isCenter3 = (r >= 2 and r <= 4 and c >= 2 and c <= 4)
local bg, fg, lbl
if cid and cid ~= "" then
local pi = palMap[cid] or 1
bg = PAL_COLS[((pi - 1) % #PAL_COLS) + 1]
fg = colors.black
lbl = tostring(pi)
else
bg = isCenter3 and colors.lightGray or colors.black
fg = isCenter3 and colors.gray or colors.lightGray
lbl = "."
end
FN.fillRect(win, cx, ry, cellW, 1, bg)
drawText(win, cx + math.floor((cellW - #lbl) / 2), ry, lbl, fg, bg, cellW)
table.insert(btns, { id = "ed_g_" .. r .. "_" .. c, x1 = cx, y1 = ry, x2 = cx + cellW - 1, y2 = ry })
end
end
local legX = gridX + gridW + 2
local legW = rightX + rightW - 1 - legX
if legW >= 10 then
for pi = 1, math.min(#ed.palette, 5) do
local pid = ed.palette[pi]
local cnt = 0
for _, inp in ipairs(ed.inputs or {}) do if inp[1] == pid then cnt = inp[2] or 0 break end end
local pCol = PAL_COLS[((pi - 1) % #PAL_COLS) + 1]
drawText(win, legX, gridY + pi - 1, string.format("%d:%s", pi, FN.itemDisplayName(pid)), pCol, colors.gray, legW - 3)
if cnt > 0 then
local cs = "x" .. tostring(cnt)
drawText(win, rightX + rightW - #cs - 1, gridY + pi - 1, cs, colors.white, colors.gray)
end
end
else
local ly = gridY + 6
for pi = 1, math.min(#ed.palette, math.max(0, topY + panelH - 1 - ly)) do
local pid = ed.palette[pi]
local cnt = 0
for _, inp in ipairs(ed.inputs or {}) do if inp[1] == pid then cnt = inp[2] or 0 break end end
local pCol = PAL_COLS[((pi - 1) % #PAL_COLS) + 1]
drawText(win, rightX + 2, ly + pi - 1, string.format("[%d] %s x%d", pi, FN.itemDisplayName(pid), cnt), pCol, colors.gray, rightW - 4)
end
end
local tipY = topY + panelH - 1
drawText(win, rightX + 2, tipY, tr("Tap cell=place/clear | Light=3x3 center", "点格子摆/擦 | 浅色为3x3中心区 | 可点「扫台」"), colors.brown, colors.gray, rightW - 4)
else
local inps = ed.inputs or {}
local fls = ed.fluids or {}
drawCardHeader(win, rightX, topY, rightW, tr(" INGREDIENTS", " 所需原料列表"), tostring(#inps + #fls), colors.cyan, colors.cyan)
pxDrawPill(win, btns, "ed_pick_in", rightX + rightW - 12, topY, 10, tr("+Vault", "+加原料"), colors.lime, colors.black, colors.gray)
local maxRows = math.max(3, panelH - 3)
local drawnRows = 0
if #inps == 0 and #fls == 0 then
drawText(win, rightX + 2, topY + 2, tr("No ingredients yet.", "暂无原料："), colors.brown, colors.gray, rightW - 4)
drawText(win, rightX + 2, topY + 3, tr("1. Click +Vault to pick", "1. 点右上「+加原料」从仓库点选"), colors.white, colors.gray, rightW - 4)
drawText(win, rightX + 2, topY + 4, tr("2. Or put items in Output Chest", "2. 或把成品放第1格、原料放后面"), colors.cyan, colors.gray, rightW - 4)
drawText(win, rightX + 2, topY + 5, tr("   and click ScanBox!", "   然后点顶部「扫箱填入」一键导入"), colors.cyan, colors.gray, rightW - 4)
else
for i = 1, math.min(#inps, maxRows) do
local inp = inps[i]
local ry = topY + 1 + (i - 1)
drawnRows = drawnRows + 1
local nm = FN.itemDisplayName(inp[1])
local rolePfx = (ed.kind == "deploy") and ((i == 1) and tr("[Base] ", "[底板] ") or ((i == 2) and tr("[Held] ", "[手持] ") or "")) or ""
local label = string.format("%s%dx %s", rolePfx, inp[2] or 1, nm)
drawText(win, rightX + 2, ry, label, colors.white, colors.gray, rightW - 14)
pxDrawPill(win, btns, "ed_in_m_" .. i, rightX + rightW - 12, ry, 3, "-", colors.lightGray, colors.orange, colors.gray)
pxDrawPill(win, btns, "ed_in_p_" .. i, rightX + rightW - 9, ry, 3, "+", colors.lightGray, colors.lime, colors.gray)
pxDrawPill(win, btns, "ed_in_d_" .. i, rightX + rightW - 6, ry, 4, "X", colors.red, colors.white, colors.gray)
end
for fi = 1, #fls do
if drawnRows >= maxRows then break end
local fl = fls[fi]
if type(fl) == "table" and fl[1] then
drawnRows = drawnRows + 1
local ry = topY + 1 + (drawnRows - 1)
drawText(win, rightX + 2, ry, string.format("%dmB %s", fl[2] or 0, FN.fluidDisplayName(fl[1])), colors.cyan, colors.gray, rightW - 14)
pxDrawPill(win, btns, "ed_fl_m_" .. fi, rightX + rightW - 12, ry, 3, "-", colors.lightGray, colors.orange, colors.gray)
pxDrawPill(win, btns, "ed_fl_p_" .. fi, rightX + rightW - 9, ry, 3, "+", colors.lightGray, colors.lime, colors.gray)
pxDrawPill(win, btns, "ed_fl_d_" .. fi, rightX + rightW - 6, ry, 4, "X", colors.red, colors.white, colors.gray)
end
end
end
local tipY = topY + panelH - 1
local edTip = tr("Tip: Slot1=Output, Slot2+=Inputs -> ScanBox", "提示: 出货箱第1格放成品, 后面放原料 -> 扫箱填入")
if ed.kind == "deploy" then
edTip = tr("Tip: Row1 = Depot Base, Row2 = Deployer Held", "提示: 机械手需2项原料（第1行底板，第2行抓持物）")
elseif ed.kind == "spout" then
edTip = tr("Tip: 1 Base item + Fluid bucket -> auto fluid", "提示: 注液器添加底板物品+对应流体桶即可自动转流体")
end
drawText(win, rightX + 2, tipY, edTip, colors.brown, colors.gray, rightW - 4)
end
if uiState.toast ~= "" and os.clock() < uiState.toastUntil then
local tBg = (uiState.toastLevel == "err") and colors.red or ((uiState.toastLevel == "warn") and colors.orange or colors.lime)
local tFg = (uiState.toastLevel == "err") and colors.white or colors.black
FN.fillRect(win, 1, h, w, 1, tBg)
drawText(win, 2, h, ico("* ", "● ") .. uiState.toast, tFg, tBg, w - 3)
end
end
function FN.renderRunDock(win, w, h, btns)
if not win or h < 3 then return end
if type(btns) == "table" then
for i = #btns, 1, -1 do
local b = btns[i]
if b and b.y1 and b.y2 then
if b.y1 >= h then
table.remove(btns, i)
elseif b.y2 >= h then
b.y2 = h - 1
end
end
end
end
uiState.spinFrame = (uiState.spinFrame % #SPINNERS) + 1
local spin = uiState.stopRequested and "!" or SPINNERS[uiState.spinFrame]
local isReached = (uiState.status == "Target Reached!" or uiState.status == "Cart Completed!")
local accBg = uiState.stopRequested and colors.orange
or (isReached and colors.cyan
or (uiState.autoActive and colors.blue or colors.lime))
local accFg = (accBg == colors.blue) and colors.yellow or colors.black
FN.fillRect(win, 1, h, w, 1, colors.gray)
local stopLbl = tr("Stop", "■停")
local stopW = math.max(5, utf8Width(stopLbl) + 2)
local stopX = w - stopW + 1
pxDrawPill(win, btns, "stop", stopX, h, stopW, stopLbl, colors.red, colors.white, colors.gray)
local expLbl = tr("Full", "详情")
local expW = math.max(5, utf8Width(expLbl) + 2)
local expX = stopX - expW - 1
pxDrawPill(win, btns, "run_expand", expX, h, expW, expLbl, colors.cyan, colors.black, colors.gray)
FN.fillRect(win, 1, h, 3, 1, accBg)
drawText(win, 2, h, spin, accFg, accBg, 1)
local tgt = uiState.runGoal or 0
local cnt = uiState.runCount or 0
local ratio = (tgt > 0) and math.max(0, math.min(1, cnt / tgt)) or 0
local pctTxt = (tgt > 0) and string.format("%d/%d %d%%", cnt, tgt, math.floor(ratio * 100))
or string.format("%d/%s", cnt, tr("INF", "无限"))
local orderTag = uiState.autoActive and tr("[A]", "[被]")
or (uiState.cartActive and string.format("[%d/%d]", uiState.cartOrderIdx or 1, uiState.cartOrderTot or 1) or "")
local taskName = recLabel(uiState.mainTask)
local availLeft = math.max(10, expX - 5)
local nameCap = math.max(6, math.min(16, availLeft - #pctTxt - utf8Width(orderTag) - 3))
local shortName = utf8Truncate(taskName, nameCap)
local infoStr = string.format(" %s%s %s", orderTag, shortName, pctTxt)
local infoW = math.min(availLeft, utf8Width(infoStr))
drawText(win, 4, h, infoStr, colors.white, colors.gray, infoW)
local midX = 4 + infoW + 1
local midW = expX - midX - 1
if midW >= 8 then
if uiState.toast ~= "" and os.clock() < uiState.toastUntil then
local tFg = (uiState.toastLevel == "err") and colors.red
or ((uiState.toastLevel == "warn") and colors.orange or colors.lime)
drawText(win, midX, h, ico("* ", "● ") .. uiState.toast, tFg, colors.gray, midW)
elseif tgt > 0 then
local fillCol = uiState.stopRequested and colors.orange or (ratio >= 1 and colors.cyan or colors.lime)
pxDrawSubBar(win, midX, h, midW, ratio, fillCol, colors.lightGray, colors.gray, true)
else
pxDrawSubBar(win, midX, h, midW, 0, colors.purple, colors.lightGray, colors.gray, false)
local segW = math.max(3, math.floor(midW / 4))
local offset = (uiState.spinFrame * 2) % math.max(1, midW - segW + 1)
pxDrawSubBar(win, midX + offset, h, segW, 1, colors.purple, colors.lightGray, colors.gray, false)
end
end
if type(btns) == "table" and expX > 2 then
table.insert(btns, { id = "run_expand", x1 = 1, y1 = h, x2 = expX - 1, y2 = h })
end
end
function FN.drawUI(forceBroadcast, forceAll)
local now = os.clock()
if uiState.mode == "run" and not forceAll then
if (now - lastRunDrawAt) < RUN_DRAW_INTERVAL then
runDrawPending = true
return
end
end
runDrawPending = false
if uiState.mode == "run" then
lastRunDrawAt = now
end
local fn = FN.renderMenu
if uiState.mode == "run" then
uiState.screensaver = false
if uiState.runDockMode ~= false then
local subMode = uiState.runSubMode or "menu"
local subFn = FN.renderMenu
if subMode == "cart" then subFn = FN.renderCart
elseif subMode == "auto" then subFn = FN.renderAuto
elseif subMode == "vault" then subFn = renderVault
elseif subMode == "history" then subFn = FN.renderHistory
elseif subMode == "bom" then subFn = FN.renderBom
elseif subMode == "recedit" then subFn = FN.renderRecEdit
end
fn = function(win, w, h, btns)
subFn(win, w, h, btns)
FN.renderRunDock(win, w, h, btns)
end
else
fn = FN.renderRun
end
elseif uiState.screensaver then
fn = FN.renderScreensaver
elseif uiState.mode == "cart" then
fn = FN.renderCart
elseif uiState.mode == "auto" then
fn = FN.renderAuto
elseif uiState.mode == "vault" then
fn = renderVault
elseif uiState.mode == "history" then
fn = FN.renderHistory
elseif uiState.mode == "bom" then
fn = FN.renderBom
elseif uiState.mode == "recedit" then
fn = FN.renderRecEdit
end
renderTo("term", term, fn)
if monitor then
renderTo("monitor", monitor, fn)
end
if vaultMonitor then
local needVault = forceAll or (uiState.mode ~= "run") or uiState.vaultDirty or ((now - lastVaultDrawAt) >= VAULT_RUN_HEARTBEAT)
if needVault then
renderTo("vaultMon", vaultMonitor, renderVault, true)
uiState.vaultDirty = false
lastVaultDrawAt = now
end
end
FN.updateFlapDisplay()
if role == "host" then
FN.broadcastState(false, forceBroadcast)
end
end
function FN.flushPendingRunDraw()
if uiState.mode == "run" and runDrawPending and (os.clock() - lastRunDrawAt) >= RUN_DRAW_INTERVAL then
FN.drawUI(false, false)
end
end
function FN.setStatus(msg, forceNow)
uiState.status = msg
FN.pushLog(msg)
if uiState.mode == "run" then
FN.drawUI(forceNow and true or false, forceNow and true or false)
else
FN.drawUI(true, true)
end
end
function FN.requestStop()
if uiState.mode ~= "run" then return end
if not uiState.stopRequested then
uiState.stopRequested = true
FN.setStatus("Cancelling & evacuating...", true)
end
end
local function utf8PopLast(s)
s = tostring(s or "")
local len = #s
while len > 0 do
local b = s:byte(len)
len = len - 1
if b < 128 or b >= 192 then break end
end
return s:sub(1, len)
end
function FN.handleRunEvent(ev, p1, p2, p3, p4, fromVaultBg)
if ev == "timer" and p1 == feedbackTimer then
feedbackTimer = nil
if uiState.mode == "run" and uiState.runDockMode ~= false then
FN.drawUI(false, true)
else
FN.redrawVaultImmediate()
end
return false
elseif (ev == "char" or ev == "paste") and uiState.vaultSearching then
uiState.vaultSearch = uiState.vaultSearch .. tostring(p1 or "")
uiState.vaultPage = 1
if uiState.mode == "vault" or (uiState.mode == "run" and uiState.runDockMode ~= false and uiState.runSubMode == "vault") then
FN.drawUI(false, true)
else
FN.redrawVaultImmediate()
end
return false
elseif ev == "monitor_resize" or ev == "term_resize" then
buffers = {}
uiState.vaultDirty = true
FN.applyAllPalettes()
FN.drawUI(false, true)
return false
elseif ev == "modem_message" and p2 == CONFIG.WIRELESS_CHANNEL and type(p4) == "table" then
local msg = p4
if role == "host" and msg.kind == "miner_hub_summary" then
uiState.minerSummary = msg
elseif role == "host" and msg.kind == "miner_alert" and type(msg.msg) == "string" then
FN.recordFactoryLog("矿队", msg.msg, msg.level or "warn")
elseif role == "host" and msg.kind == "factory_cmd" then
if msg.action == "sync_req" then
FN.broadcastState(true, true)
elseif msg.action == "stop" and uiState.mode == "run" then
FN.requestStop()
return true
elseif msg.action == "vault_pickup" and msg.itemId and msg.qty then
FN.deliverToOutputChest(msg.itemId, msg.qty)
FN.broadcastState(true, true)
elseif msg.action == "express_send" and msg.itemId and msg.qty then
local itName = msg.name or FN.itemDisplayName(msg.itemId)
local okExp = FN.sendExpressOrder({ id = msg.itemId, name = itName }, msg.qty, msg.addr, tr("PAD", "PAD远程"))
FN.sendWireless({ kind = "factory_toast", msg = uiState.toast or (okExp and ("已速递 -> " .. tostring(msg.addr or "")) or "速递失败") })
FN.broadcastState(true, true)
elseif msg.action == "vault_deposit" then
FN.depositFromOutputChest()
FN.broadcastState(true, true)
elseif msg.action == "vault_defrag" then
FN.defragmentStorages()
FN.broadcastState(true, true)
elseif msg.action == "kit_take" and msg.kitIdx then
local ks = FN.getAllKits()
if ks[msg.kitIdx] then FN.deliverLoadoutKit(ks[msg.kitIdx]) end
FN.broadcastState(true, true)
elseif msg.action == "kit_express" and msg.kitIdx then
local ks = FN.getAllKits()
if ks[msg.kitIdx] then
local okK = FN.expressLoadoutKit(ks[msg.kitIdx], msg.addr, tr("PAD", "PAD远程"))
FN.sendWireless({ kind = "factory_toast", msg = uiState.toast or (okK and ("套装已速递 -> " .. tostring(msg.addr or "")) or "套装速递失败") })
end
FN.broadcastState(true, true)
elseif msg.action == "kit_cart" and msg.kitIdx then
local ks = FN.getAllKits()
if ks[msg.kitIdx] then FN.queueMissingKitItems(ks[msg.kitIdx]) end
FN.broadcastState(true, true)
elseif msg.action == "dict_req" then
FN.sendDictSync()
elseif msg.action == "stock_dirty" then
if FN.invalidateStockSnap then FN.invalidateStockSnap() end
uiState.stockCache.idx = -1
uiState.vaultDirty = true
elseif msg.action == "add_cart_by_item" and msg.itemId then
local rIdx = FN.findRecipeIdxByOutput(msg.itemId)
if rIdx then
local _, txt = FN.addToCart(rIdx, msg.qty or 1)
FN.setToast("Vault: " .. tostring(txt), 2.5)
FN.broadcastState(true, true)
end
end
end
return false
elseif uiState.mode == "run" then
if (ev == "char" or ev == "paste") and uiState.runDockMode ~= false and uiState.menuSearching then
uiState.menuSearch = (uiState.menuSearch or "") .. tostring(p1 or "")
uiState.page = 1
FN.drawUI(false, true)
return false
elseif ev == "mouse_drag" and uiState.runDockMode ~= false and (uiState.runSubMode or "menu") == "menu" then
local tx, ty = p2, p3
for _, b in ipairs(uiState.termButtons or {}) do
if b.id == "qty_slider" and tx >= b.x1 and tx <= b.x2 and ty >= b.y1 and ty <= b.y2 then
if FN.applyQtySlider then FN.applyQtySlider(tx, b) end
FN.drawUI(false, true)
break
end
end
return false
elseif ev == "mouse_scroll" and uiState.runDockMode ~= false then
local subM = uiState.runSubMode or "menu"
if subM == "menu" then
if uiState.recipeModPicker == true then
local maxP = uiState._menuTotalPages or 99
uiState.page = math.max(1, math.min(maxP, (uiState.page or 1) + p1))
elseif FN.moveSelection then
FN.moveSelection(p1 * (uiState._menuCols or 1))
end
elseif subM == "cart" then
uiState.cartPage = math.max(1, (uiState.cartPage or 1) + p1)
elseif subM == "auto" then
uiState.autoPage = math.max(1, (uiState.autoPage or 1) + p1)
elseif subM == "history" then
uiState.histPage = math.max(1, (uiState.histPage or 1) + p1)
elseif subM == "bom" then
uiState.bomPage = math.max(1, (uiState.bomPage or 1) + p1)
elseif subM == "vault" then
if uiState.vaultSubTab == "storage" then
uiState.vaultPage = math.max(1, (uiState.vaultPage or 1) + p1)
elseif uiState.vaultSubTab == "capacity" then
uiState.capPage = math.max(1, (uiState.capPage or 1) + p1)
else
uiState.fluidPage = math.max(1, (uiState.fluidPage or 1) + p1)
end
end
FN.drawUI(false, true)
return false
elseif ev == "key" then
if uiState.runDockMode ~= false then
local subM = uiState.runSubMode or "menu"
if uiState.vaultSearching then
if p1 == keys.backspace then
uiState.vaultSearch = utf8PopLast(uiState.vaultSearch)
uiState.vaultPage = 1
if subM == "vault" then FN.drawUI(false, true) else FN.redrawVaultImmediate() end
elseif p1 == keys.enter or p1 == keys.escape then
uiState.vaultSearching = false
if subM == "vault" then FN.drawUI(false, true) else FN.redrawVaultImmediate() end
end
return false
elseif uiState.menuSearching then
if p1 == keys.backspace then
uiState.menuSearch = utf8PopLast(uiState.menuSearch)
uiState.page = 1
FN.drawUI(false, true)
elseif p1 == keys.enter or p1 == keys.escape then
uiState.menuSearching = false
if p1 == keys.escape then uiState.menuTouchKb = false end
FN.drawUI(false, true)
end
return false
elseif p1 == keys.escape and subM ~= "menu" then
uiState.runSubMode = "menu"
FN.drawUI(false, true)
return false
elseif subM == "menu" then
if p1 == keys.slash then
uiState.menuSearching = true
FN.drawUI(false, true)
elseif p1 == keys.u and FN.handleButton then
FN.handleButton("uses_sel")
FN.drawUI(false, true)
elseif p1 == keys.f and FN.handleButton then
FN.handleButton("toggle_fav")
FN.drawUI(true, true)
elseif p1 == keys.up and FN.moveSelection then
FN.moveSelection(-(uiState._menuCols or 1))
FN.drawUI(false, true)
elseif p1 == keys.down and FN.moveSelection then
FN.moveSelection(uiState._menuCols or 1)
FN.drawUI(false, true)
elseif p1 == keys.left and FN.handleButton then
FN.handleButton("prev_page", uiState._menuTotalPages)
FN.drawUI(false, true)
elseif p1 == keys.right and FN.handleButton then
FN.handleButton("next_page", uiState._menuTotalPages)
FN.drawUI(false, true)
end
return false
end
return false
elseif p1 == keys.q or p1 == keys.escape or p1 == keys.backspace then
FN.requestStop()
return true
end
elseif ev == "monitor_touch" or ev == "mouse_click" then
local tx, ty = p2, p3
if ev == "monitor_touch" and vaultMonitorName and p1 == vaultMonitorName then
if uiState.vaultBgActive and not fromVaultBg then return false end
for _, b in ipairs(uiState.vaultMonButtons) do
if tx >= b.x1 and tx <= b.x2 and ty >= b.y1 and ty <= b.y2 then
if b.id == "v_tab_str" then uiState.secVaultSubTab = "storage" FN.refreshVaultIndex()
elseif b.id == "v_tab_fld" then uiState.secVaultSubTab = "fluids" FN.refreshFluidTelemetry()
elseif b.id == "v_tab_cap" then uiState.secVaultSubTab = "capacity" FN.refreshVaultIndex() FN.refreshKineticTelemetry()
elseif b.id == "v_jump_kin" then uiState.secVaultSubTab = "capacity" uiState.secCapView = "kinetic" uiState.capPage = 1 FN.refreshKineticTelemetry()
elseif b.id == "v_cap_kin" then
local hasK = (uiState.kinetic and uiState.kinetic.hasAny)
if uiState.secCapView == "storage" then
uiState.secCapView = hasK and "kinetic" or "alerts"
elseif uiState.secCapView == "kinetic" then
uiState.secCapView = "alerts"
elseif uiState.secCapView == "alerts" then
uiState.secCapView = "redstone"
elseif uiState.secCapView == "redstone" then
uiState.secCapView = "logs"
else
uiState.secCapView = "storage"
end
uiState.capPage = 1
FN.refreshKineticTelemetry()
FN.updateRedstoneLines()
elseif b.id:sub(1, 7) == "rs_tog_" then
local idx = tonumber(b.id:sub(8))
if idx then FN.cycleRedstoneRuleMode(idx) end
elseif b.id == "v_toggle_idle0" then
FN.toggleIdleZero()
elseif b.id:sub(1, 3) == "sc_" then
FN.handleSpeedCtrlButton(b.id)
elseif b.id == "v_toggle_vfav" and uiState.vaultSelId then
FN.toggleVaultFav(uiState.vaultSelId)
elseif b.id == "v_toggle_alert" and uiState.vaultSelId then
local _, msg = FN.toggleItemAlert(uiState.vaultSelId, uiState.vaultQty)
FN.setToast(msg, 2.5)
elseif b.id == "v_tab_kit" then uiState.secVaultSubTab = "kits" FN.refreshVaultIndex()
elseif b.id == "v_tab_exp" then uiState.secVaultSubTab = "express" FN.refreshExpressStock()
elseif b.id:sub(1, 4) == "exp_" then FN.handleExpressButton(b.id)
elseif b.id == "v_focus_search" then uiState.vaultSearching = not uiState.vaultSearching
elseif b.id == "v_clear_search" then uiState.vaultSearch = "" uiState.vaultSearching = false uiState.vaultPage = 1
elseif b.id == "v_mod_picker_toggle" then
uiState.vaultModPicker = not uiState.vaultModPicker
uiState.vaultPage = 1
elseif b.id == "v_mod_picker_close" then
uiState.vaultModPicker = false
uiState.vaultPage = 1
elseif b.id == "v_mod_filter" or b.id == "v_mod_prev" then
local mods = uiState.vaultMods or { "all" }
local cur = 1
for idx, m in ipairs(mods) do if m == uiState.vaultModFilter then cur = idx break end end
local nxt = (b.id == "v_mod_prev") and (((cur - 2) % #mods) + 1) or ((cur % #mods) + 1)
uiState.vaultModFilter = mods[nxt] or "all"
uiState.vaultModPicker = false
if uiState.vaultSubCat ~= nil then uiState.vaultSubCat = "FOLDERS" end
uiState.vaultPage = 1
elseif b.id:sub(1, 10) == "v_mod_set_" then
uiState.vaultModFilter = b.id:sub(11)
uiState.vaultModPicker = false
if uiState.vaultSubCat ~= nil then uiState.vaultSubCat = "FOLDERS" end
uiState.vaultPage = 1
elseif b.id == "v_mod_reset" then
uiState.vaultModFilter = "all"
uiState.vaultModPicker = false
uiState.vaultSubCat = nil
uiState.vaultPage = 1
elseif b.id == "v_cat_toggle" then
uiState.vaultSubCat = (uiState.vaultSubCat == nil) and "FOLDERS" or nil
uiState.vaultPage = 1
elseif b.id == "v_sub_back" then
uiState.vaultSubCat = "FOLDERS"
uiState.vaultPage = 1
elseif b.id:sub(1, 6) == "v_sub_" then
uiState.vaultSubCat = b.id:sub(7)
uiState.vaultPage = 1
elseif b.id == "v_top_hogs" then
uiState.vaultTopHogs = not uiState.vaultTopHogs
uiState.vaultPage = 1
elseif b.id:sub(1, 7) == "vk_sel_" then
local idx = tonumber(b.id:sub(8))
if idx then uiState.kitSelIdx = idx end
elseif b.id == "v_kit_take" then
local ks = FN.getAllKits()
if ks[uiState.kitSelIdx] then FN.deliverLoadoutKit(ks[uiState.kitSelIdx]) end
elseif b.id == "v_kit_express" then
local ks = FN.getAllKits()
local addrs = (type(uiState.expAddrs) == "table" and #uiState.expAddrs > 0) and uiState.expAddrs or { "工地" }
local addr = addrs[uiState.expAddrIdx] or addrs[1] or "工地"
if ks[uiState.kitSelIdx] then FN.expressLoadoutKit(ks[uiState.kitSelIdx], addr) end
elseif b.id == "v_kit_cart" then
local ks = FN.getAllKits()
if ks[uiState.kitSelIdx] then FN.queueMissingKitItems(ks[uiState.kitSelIdx]) end
elseif b.id == "v_kit_record" then
FN.recordKitFromOutputChest()
elseif b.id == "v_kit_del" then
local ks = FN.getAllKits()
local k = ks[uiState.kitSelIdx]
if k and k.custom and k.customIdx then
table.remove(uiState.customKits, k.customIdx)
FN.saveCustomKits()
uiState.kitSelIdx = math.max(1, uiState.kitSelIdx - 1)
end
elseif b.id == "vc_prev" then uiState.capPage = math.max(1, uiState.capPage - 1)
elseif b.id == "vc_next" then uiState.capPage = uiState.capPage + 1
elseif b.id == "v_clear_logs" then
uiState.factoryLogs = {}
uiState.capPage = 1
FN.saveFactoryLogs()
FN.setToast(tr("Factory logs cleared", "已清空厂房多日日志缓存"), 2.2, "ok")
elseif b.id == "v_defrag" then FN.defragmentStorages()
elseif b.id == "v_refresh" then FN.refreshVaultIndex() FN.refreshFluidTelemetry()
elseif b.id == "v_toggle_print" then
uiState.autoPrint = not uiState.autoPrint
FN.setToast(uiState.autoPrint and tr("Auto-Print Receipt: ON", "快递自动打单: 已开启") or tr("Auto-Print Receipt: OFF", "快递自动打单: 已关闭"), 2.0)
elseif b.id == "v_prev" then uiState.vaultPage = math.max(1, (b.maxPage and math.min(b.maxPage, uiState.vaultPage) or uiState.vaultPage) - 1)
elseif b.id == "v_next" then uiState.vaultPage = b.maxPage and math.min(b.maxPage, uiState.vaultPage + 1) or (uiState.vaultPage + 1)
elseif b.id == "vf_prev" then uiState.fluidPage = math.max(1, uiState.fluidPage - 1)
elseif b.id == "vf_next" then uiState.fluidPage = uiState.fluidPage + 1
elseif b.id == "vq_m16" then uiState.vaultQty = math.max(1, uiState.vaultQty - 16)
elseif b.id == "vq_m1" then uiState.vaultQty = math.max(1, uiState.vaultQty - 1)
elseif b.id == "vq_p1" then uiState.vaultQty = uiState.vaultQty + 1
elseif b.id == "vq_p16" then uiState.vaultQty = uiState.vaultQty + 16
elseif b.id == "vq_1" then uiState.vaultQty = 1
elseif b.id == "vq_64" then uiState.vaultQty = 64
elseif b.id == "vq_all" then
for _, it in ipairs(uiState.vaultItems) do
if it.id == uiState.vaultSelId then uiState.vaultQty = it.count break end
end
elseif b.id == "v_toggle_sort" then
uiState.vaultSort = (uiState.vaultSort == "count") and "slots" or ((uiState.vaultSort == "slots") and "name" or "count")
FN.refreshVaultIndex()
elseif b.id:sub(1, 6) == "v_sel_" then
local idx = tonumber(b.id:sub(7))
local f = FN.getFilteredVaultItems()
if idx and f[idx] then uiState.vaultSelId = f[idx].id end
elseif b.id == "v_pickup" and uiState.vaultSelId then
FN.deliverToOutputChest(uiState.vaultSelId, uiState.vaultQty)
elseif b.id == "v_deposit" then
FN.depositFromOutputChest()
elseif (b.id == "v_craft_cart" or b.id == "v_craft_now") and uiState.vaultSelId then
local rIdx = FN.findRecipeIdxByOutput(uiState.vaultSelId)
if rIdx then
local ok, msg = FN.addToCart(rIdx, uiState.vaultQty)
local kind = (b.id == "v_craft_now") and "craft_now" or "craft_cart"
local txt = (b.id == "v_craft_now" and ok)
and tr("Busy->Cart", "产线忙,已加购") or msg
FN.setVaultFeedback(kind, ok and "ok" or "err", txt, 2.5)
FN.setToast(txt, 2.5)
end
end
renderTo("vaultMon", vaultMonitor, renderVault, true)
uiState.vaultDirty = false
lastVaultDrawAt = os.clock()
break
end
end
elseif (ev == "mouse_click") or (monitorName and p1 == monitorName) then
local btns = (ev == "monitor_touch") and uiState.monButtons or uiState.termButtons
for _, b in ipairs(btns) do
if tx >= b.x1 and tx <= b.x2 and ty >= b.y1 and ty <= b.y2 then
if b.id == "stop" then
FN.requestStop()
return true
elseif b.id == "run_expand" then
uiState.runDockMode = false
FN.drawUI(false, true)
return false
elseif b.id == "run_minimize" then
uiState.runDockMode = true
FN.drawUI(false, true)
return false
elseif uiState.runDockMode ~= false then
if b.id == "qty_slider" and FN.applyQtySlider then
FN.applyQtySlider(tx, b)
FN.drawUI(false, true)
return false
elseif b.id == "start" then
local ok, msg = FN.addToCart(uiState.selectedIdx, uiState.targetStock)
if ok and FN.recordCraftFreq and RECIPES[uiState.selectedIdx] then
FN.recordCraftFreq(RECIPES[uiState.selectedIdx], 1)
end
local txt = ok and tr("Busy -> Added to Cart!", "产线运行中，已自动加入购物车") or (msg or "")
FN.setToast(txt, 2.5, ok and "ok" or "warn")
FN.drawUI(true, true)
return false
elseif b.id == "v_craft_now" then
if uiState.vaultSelId then
local rIdx = FN.findRecipeIdxByOutput(uiState.vaultSelId)
if rIdx then
local ok, msg = FN.addToCart(rIdx, uiState.vaultQty)
local txt = ok and tr("Busy -> Queued to Cart", "产线忙，已自动加入购物车") or (msg or "")
FN.setVaultFeedback("craft_now", ok and "ok" or "err", txt, 2.5)
FN.setToast(txt, 2.5, ok and "ok" or "warn")
end
end
FN.drawUI(true, true)
return false
elseif b.id == "start_cart" then
FN.setToast(tr("Busy! Wait for current job to finish.", "当前产线运行中，完成后可启动购物车"), 2.5, "warn")
FN.drawUI(false, true)
return false
elseif b.id == "auto_check_now" then
FN.setToast(tr("Busy! Passive check runs automatically after job.", "产线运行中，当前工单完工后将自动巡检补货"), 2.5, "info")
FN.drawUI(false, true)
return false
elseif FN.handleButton then
local prevSub = uiState.runSubMode or "menu"
uiState.mode = prevSub
local needSync = (b.id == "add_cart" or b.id == "cart_clear" or b.id:sub(1, 2) == "c_"
or b.id == "toggle_dest" or b.id == "dest_storage" or b.id == "dest_chest"
or b.id == "rescan" or b.id == "v_pickup" or b.id == "v_deposit" or b.id == "v_defrag"
or b.id == "v_craft_cart" or b.id == "toggle_fav")
pcall(FN.handleButton, b.id, b.maxPage, "main")
if uiState.mode ~= "run" then
uiState.runSubMode = uiState.mode
end
uiState.mode = "run"
FN.drawUI(needSync, true)
return false
end
end
end
end
end
end
end
return false
end
function FN.pollRunEvents()
if uiState.mode ~= "run" then return uiState.stopRequested end
local sentinel = "factory_poll_" .. tostring(os.clock())
os.queueEvent(sentinel)
while true do
local ev, p1, p2, p3, p4 = os.pullEvent()
if ev == sentinel then
break
end
FN.handleRunEvent(ev, p1, p2, p3, p4)
end
FN.flushPendingRunDraw()
return uiState.stopRequested
end
local lastPkgFlushAt = 0
function FN.smartSleep(sec, ignoreStop)
if not ignoreStop and uiState.mode == "run" and uiState.stopRequested then
return
end
local timerId = os.startTimer(sec)
while true do
local ev, p1, p2, p3, p4 = os.pullEvent()
if ev == "timer" and p1 == timerId then
if role == "host" and (not CONFIG.EXTERNAL_VAULT_NODE) and FN.hasPackagerBuffers() and (os.clock() - lastPkgFlushAt) >= FN.getPackagerSec() then
lastPkgFlushAt = os.clock()
pcall(FN.flushPackagerBuffers, true)
end
FN.flushPendingRunDraw()
return
end
local stoppedNow = FN.handleRunEvent(ev, p1, p2, p3, p4)
if stoppedNow and not ignoreStop then
return
end
end
end
function FN.runWithVaultTouch(workFn)
if not vaultMonitorName or not vaultMonitor or not (parallel and parallel.waitForAny) or uiState.vaultBgActive then
workFn()
return
end
uiState.vaultBgActive = true
local lastTx, lastTy, lastT = -1, -1, 0
local ok, err = pcall(function()
parallel.waitForAny(workFn, function()
while uiState.mode == "run" do
local ev, p1, p2, p3, p4 = os.pullEvent("monitor_touch")
if p1 == vaultMonitorName then
local now = os.clock()
if not (p2 == lastTx and p3 == lastTy and (now - lastT) < 0.12) then
lastTx, lastTy, lastT = p2, p3, now
pcall(FN.handleRunEvent, ev, p1, p2, p3, p4, true)
end
end
end
end)
end)
uiState.vaultBgActive = false
if not ok then error(err, 0) end
end
