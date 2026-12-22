-- ============================================================
-- pad_gfx.lua · 2x3 亚像素矢量渲染引擎、圆角 Bento 卡片、
-- 黑胶唱片、实时频谱仪、高清数字时钟与 iPadOS 悬浮 Dock
-- ============================================================

local FN      = CTX.FN
local GFX     = CTX.GFX
local osState = CTX.state
local CONFIG  = CTX.CONFIG

local PX_BLIT = {
    [colors.white]     = "0", [colors.orange]    = "1", [colors.magenta]   = "2", [colors.lightBlue] = "3",
    [colors.yellow]    = "4", [colors.lime]      = "5", [colors.pink]      = "6", [colors.gray]      = "7",
    [colors.lightGray] = "8", [colors.cyan]      = "9", [colors.purple]    = "a", [colors.blue]      = "b",
    [colors.brown]     = "c", [colors.green]     = "d", [colors.red]       = "e", [colors.black]     = "f",
}
GFX.BLIT = PX_BLIT

-- [1. 调色板与双缓冲画布]
local bufWin = nil
local bufW, bufH = 0, 0

local function applyPalMap(target, pal)
    if not target or not target.isColor or not target.isColor() or not target.setPaletteColor then return end
    for col, hex in pairs(pal) do
        pcall(target.setPaletteColor, col, hex)
    end
end

function GFX.applyPalette()
    local pal = (osState.app == "gemini") and CTX.GEM_PALETTE or CTX.THEMES[osState.themeIdx].palette
    if term.native then applyPalMap(term.native(), pal) end
    applyPalMap(term.current(), pal)
    if bufWin then applyPalMap(bufWin, pal) end
end

function GFX.applyCustomPalette(pal)
    if term.native then applyPalMap(term.native(), pal) end
    applyPalMap(term.current(), pal)
    if bufWin then applyPalMap(bufWin, pal) end
end

function GFX.resetCanvas()
    bufWin = nil
end

function GFX.restorePalette()
    local cur = term.current()
    if not cur or not cur.isColor or not cur.isColor() or not cur.setPaletteColor or not cur.nativePaletteColor then return end
    for col in pairs(PX_BLIT) do
        pcall(function() cur.setPaletteColor(col, cur.nativePaletteColor(col)) end)
    end
end

function GFX.getCanvas()
    local parent = term.current()
    local w, h = parent.getSize()
    if window and window.create then
        if not bufWin or bufW ~= w or bufH ~= h then
            bufWin = window.create(parent, 1, 1, w, h, false)
            bufW, bufH = w, h
            local pal = (osState.app == "gemini") and CTX.GEM_PALETTE or CTX.THEMES[osState.themeIdx].palette
            applyPalMap(bufWin, pal)
        end
        return bufWin, w, h, true
    end
    return parent, w, h, false
end

-- [2. 基础绘图原语]
function GFX.fillRect(win, x, y, w, h, bg)
    if w <= 0 or h <= 0 then return end
    win.setBackgroundColor(bg)
    local blank = string.rep(" ", w)
    for row = y, y + h - 1 do
        win.setCursorPos(x, row)
        win.write(blank)
    end
end

function GFX.drawText(win, x, y, txt, fg, bg, maxW)
    if maxW and maxW <= 0 then return end
    win.setCursorPos(x, y)
    if bg then win.setBackgroundColor(bg) end
    if fg then win.setTextColor(fg) end
    local s = maxW and FN.utf8Truncate(txt, maxW) or tostring(txt or "")
    win.write(s)
end

-- 精确 64 态 2x3 亚像素编码器（严格保证字符在 128..159）
function GFX.encodeCell(b0, b1, b2, b3, b4, b5, fgCol, bgCol)
    local c0 = (b0 and b0 ~= 0) and 1 or 0
    local c1 = (b1 and b1 ~= 0) and 1 or 0
    local c2 = (b2 and b2 ~= 0) and 1 or 0
    local c3 = (b3 and b3 ~= 0) and 1 or 0
    local c4 = (b4 and b4 ~= 0) and 1 or 0
    local c5 = (b5 and b5 ~= 0) and 1 or 0
    local bf = PX_BLIT[fgCol or colors.white] or "0"
    local bb = PX_BLIT[bgCol or colors.black] or "f"
    if c5 == 0 then
        return string.char(128 + c0 + c1 * 2 + c2 * 4 + c3 * 8 + c4 * 16), bf, bb
    else
        return string.char(128 + (1 - c0) + (1 - c1) * 2 + (1 - c2) * 4 + (1 - c3) * 8 + (1 - c4) * 16), bb, bf
    end
end

-- [3. SubCanvas 真亚像素帧缓冲（2x3 矢量绘图）]
local SubCanvasMT = {}
SubCanvasMT.__index = SubCanvasMT

function GFX.newSubCanvas(charW, charH, bgCol)
    local pw, ph = charW * 2, charH * 3
    local px = {}
    local bg = bgCol or colors.black
    for i = 1, pw * ph do px[i] = bg end
    return setmetatable({ cw = charW, ch = charH, pw = pw, ph = ph, bg = bg, px = px }, SubCanvasMT)
end

function SubCanvasMT:clear(col)
    local c = col or self.bg
    self.bg = c
    local px = self.px
    for i = 1, self.pw * self.ph do px[i] = c end
end

function SubCanvasMT:set(x, y, col)
    x = math.floor(x + 0.5)
    y = math.floor(y + 0.5)
    if x < 1 or x > self.pw or y < 1 or y > self.ph then return end
    self.px[(y - 1) * self.pw + x] = col
end

function SubCanvasMT:fillRect(x, y, w, h, col)
    local x1 = math.max(1, math.floor(x))
    local y1 = math.max(1, math.floor(y))
    local x2 = math.min(self.pw, math.floor(x + w - 1))
    local y2 = math.min(self.ph, math.floor(y + h - 1))
    local pw, px = self.pw, self.px
    for py = y1, y2 do
        local base = (py - 1) * pw
        for pxx = x1, x2 do px[base + pxx] = col end
    end
end

function SubCanvasMT:line(x0, y0, x1, y1, col)
    x0, y0 = math.floor(x0 + 0.5), math.floor(y0 + 0.5)
    x1, y1 = math.floor(x1 + 0.5), math.floor(y1 + 0.5)
    local dx = math.abs(x1 - x0)
    local sx = (x0 < x1) and 1 or -1
    local dy = -math.abs(y1 - y0)
    local sy = (y0 < y1) and 1 or -1
    local err = dx + dy
    while true do
        self:set(x0, y0, col)
        if x0 == x1 and y0 == y1 then break end
        local e2 = 2 * err
        if e2 >= dy then err = err + dy; x0 = x0 + sx end
        if e2 <= dx then err = err + dx; y0 = y0 + sy end
    end
end

function SubCanvasMT:circle(cx, cy, r, col)
    local steps = math.max(16, math.floor(r * 7))
    for i = 0, steps - 1 do
        local a = (i / steps) * math.pi * 2
        self:set(cx + math.cos(a) * r, cy + math.sin(a) * r, col)
    end
end

function SubCanvasMT:fillCircle(cx, cy, r, col)
    local r2 = r * r
    local y1 = math.max(1, math.floor(cy - r))
    local y2 = math.min(self.ph, math.ceil(cy + r))
    local x1 = math.max(1, math.floor(cx - r))
    local x2 = math.min(self.pw, math.ceil(cx + r))
    local pw, px = self.pw, self.px
    for py = y1, y2 do
        local dy = py - cy
        local dy2 = dy * dy
        local base = (py - 1) * pw
        for pxx = x1, x2 do
            local dx = pxx - cx
            if dx * dx + dy2 <= r2 then px[base + pxx] = col end
        end
    end
end

function SubCanvasMT:render(win, startX, startY)
    local cw, ch, pw, px, defaultBg = self.cw, self.ch, self.pw, self.px, self.bg
    for cy = 0, ch - 1 do
        local chArr, fgArr, bgArr = {}, {}, {}
        local py0 = cy * 3
        for cx = 0, cw - 1 do
            local px0 = cx * 2
            local c0 = px[py0 * pw + px0 + 1]
            local c1 = px[py0 * pw + px0 + 2]
            local c2 = px[(py0 + 1) * pw + px0 + 1]
            local c3 = px[(py0 + 1) * pw + px0 + 2]
            local c4 = px[(py0 + 2) * pw + px0 + 1]
            local c5 = px[(py0 + 2) * pw + px0 + 2]
            if c0 == c1 and c1 == c2 and c2 == c3 and c3 == c4 and c4 == c5 then
                local b = PX_BLIT[c0] or "f"
                chArr[cx + 1] = " "; fgArr[cx + 1] = b; bgArr[cx + 1] = b
            else
                -- 取出现最多的颜色作为背景色，其余最常见颜色作为前景色
                local bgC = c5
                local fgC = nil
                local counts = {}
                local cs = { c0, c1, c2, c3, c4, c5 }
                for i = 1, 6 do counts[cs[i]] = (counts[cs[i]] or 0) + 1 end
                local bestBg, bestBgN = defaultBg, counts[defaultBg] or 0
                for col, cnt in pairs(counts) do
                    if cnt > bestBgN then bestBg, bestBgN = col, cnt end
                end
                bgC = bestBg
                local bestFg, bestFgN = nil, 0
                for col, cnt in pairs(counts) do
                    if col ~= bgC and cnt > bestFgN then bestFg, bestFgN = col, cnt end
                end
                fgC = bestFg or bgC
                local chC, fC, bC = GFX.encodeCell(
                    c0 ~= bgC, c1 ~= bgC, c2 ~= bgC, c3 ~= bgC, c4 ~= bgC, c5 ~= bgC,
                    fgC, bgC
                )
                chArr[cx + 1] = chC; fgArr[cx + 1] = fC; bgArr[cx + 1] = bC
            end
        end
        win.setCursorPos(startX, startY + cy)
        win.blit(table.concat(chArr), table.concat(fgArr), table.concat(bgArr))
    end
end

function GFX.mutedCol()
    return (osState.app == "gemini") and colors.lightBlue or colors.brown
end

-- [4. 真圆角 Bento 卡片、圆角胶囊与多行 Squircle 按钮]
function GFX.drawCard(win, x, y, w, h, bgCol, outerBg, accentCol, title, titleFg, badgeTxt, badgeCol)
    if w < 2 or h < 2 then return end
    bgCol = bgCol or colors.gray
    outerBg = outerBg or colors.black
    GFX.fillRect(win, x, y, w, h, bgCol)

    local bBg  = PX_BLIT[bgCol] or "7"
    local bOut = PX_BLIT[outerBg] or "f"

    -- 4 个真亚像素圆角
    win.setCursorPos(x, y);             win.blit("\129", bOut, bBg)
    win.setCursorPos(x + w - 1, y);     win.blit("\130", bOut, bBg)
    win.setCursorPos(x, y + h - 1);     win.blit("\144", bOut, bBg)
    win.setCursorPos(x + w - 1, y + h - 1); win.blit("\159", bBg, bOut)

    -- 可选顶部微光细描边（仅在不与标题冲突时画）
    if accentCol and not title and w >= 4 then
        local bAcc = PX_BLIT[accentCol] or "8"
        win.setCursorPos(x + 1, y)
        win.blit(string.rep("\131", w - 2), string.rep(bAcc, w - 2), string.rep(bBg, w - 2))
    end

    if title then
        local bw = badgeTxt and (FN.utf8Width(badgeTxt) + 1) or 0
        GFX.drawText(win, x + 2, y, title, titleFg or colors.lime, bgCol, math.max(1, w - 4 - bw))
    end
    if badgeTxt and badgeTxt ~= "" then
        local bw = FN.utf8Width(badgeTxt)
        GFX.drawText(win, x + w - bw - 2, y, badgeTxt, badgeCol or GFX.mutedCol(), bgCol)
    end
end

-- 1 行清爽齐平胶囊按钮（无凸起毛刺，100% 利用宽度不截断中文）
function GFX.pill(win, id, x, y, w, label, bg, fg, outerBg, arg)
    if w <= 0 then return end
    bg = bg or colors.lightGray
    fg = fg or colors.white
    GFX.fillRect(win, x, y, w, 1, bg)
    local clean = tostring(label or ""):match("^%s*(.-)%s*$")
    local s = FN.utf8Truncate(clean, w)
    local visW = FN.utf8Width(s)
    local lp = math.floor(math.max(0, w - visW) / 2)
    win.setCursorPos(x + lp, y)
    win.setBackgroundColor(bg)
    win.setTextColor(fg)
    win.write(s)
    if id then
        table.insert(osState.buttons, { id = id, x1 = x, y1 = y, x2 = x + w - 1, y2 = y, arg = arg })
    end
end

-- 自适应亚像素立绘绘制（支持大屏完整 44x30，小屏自动居中裁切不越界）
function GFX.drawSprite(win, x, y, spr, boxW, boxH)
    if not spr or #spr == 0 then return end
    local sprH = #spr
    local sprW = #(spr[1][1] or "")
    boxW = boxW or sprW
    boxH = boxH or sprH
    local visW = math.min(sprW, boxW)
    local visH = math.min(sprH, boxH)
    local srcX = math.max(1, math.floor((sprW - visW) / 2) + 1)
    local srcY = math.max(1, math.floor((sprH - visH) / 3) + 1)
    local dstX = x + math.floor(math.max(0, boxW - visW) / 2)
    local dstY = y + math.floor(math.max(0, boxH - visH) / 2)
    for r = 0, visH - 1 do
        local row = spr[srcY + r]
        if row then
            win.setCursorPos(dstX, dstY + r)
            win.blit(
                row[1]:sub(srcX, srcX + visW - 1),
                row[2]:sub(srcX, srcX + visW - 1),
                row[3]:sub(srcX, srcX + visW - 1)
            )
        end
    end
end

-- 2~3 行真圆角 Squircle 立体按钮（适用于 FAB 播放键、Dock 图标、急停/开产键）
function GFX.squircleBtn(win, id, x, y, w, h, label, subLabel, bg, fg, subFg, outerBg, arg)
    h = h or 2
    if w < 2 or h < 2 then
        return GFX.pill(win, id, x, y, w, label, bg, fg, outerBg, arg)
    end
    bg = bg or colors.blue
    fg = fg or colors.white
    outerBg = outerBg or colors.black
    GFX.fillRect(win, x, y, w, h, bg)
    local bBg  = PX_BLIT[bg] or "b"
    local bOut = PX_BLIT[outerBg] or "f"
    win.setCursorPos(x, y);                 win.blit("\129", bOut, bBg)
    win.setCursorPos(x + w - 1, y);         win.blit("\130", bOut, bBg)
    win.setCursorPos(x, y + h - 1);         win.blit("\144", bOut, bBg)
    win.setCursorPos(x + w - 1, y + h - 1); win.blit("\159", bBg, bOut)

    local innerMax = math.max(1, w - 2)
    if subLabel and subLabel ~= "" and h >= 2 then
        local s1 = FN.utf8Truncate(label, innerMax)
        local s2 = FN.utf8Truncate(subLabel, innerMax)
        local ty1 = (h >= 3) and (y) or y
        local ty2 = (h >= 3) and (y + 2) or (y + 1)
        if h == 3 then ty1 = y + 1; ty2 = y + 2 end
        local lp1 = math.floor(math.max(0, w - FN.utf8Width(s1)) / 2)
        local lp2 = math.floor(math.max(0, w - FN.utf8Width(s2)) / 2)
        GFX.drawText(win, x + lp1, ty1, s1, fg, bg)
        GFX.drawText(win, x + lp2, ty2, s2, subFg or colors.brown, bg)
    else
        local s1 = FN.utf8Truncate(label, innerMax)
        local lp1 = math.floor(math.max(0, w - FN.utf8Width(s1)) / 2)
        local ty = y + math.floor((h - 1) / 2)
        GFX.drawText(win, x + lp1, ty, s1, fg, bg)
    end
    if id then
        table.insert(osState.buttons, { id = id, x1 = x, y1 = y, x2 = x + w - 1, y2 = y + h - 1, arg = arg })
    end
end

-- [5. 2x 水平亚像素进度/滑条]
function GFX.subBar(win, x, y, w, ratio, fillCol, trackCol, bgCol, showThumb)
    if w <= 0 then return end
    ratio = math.max(0, math.min(1, ratio or 0))
    local pw = w * 2
    local fillPx = math.floor(ratio * pw + 0.5)
    local bFill = PX_BLIT[fillCol or colors.lime] or "5"
    local bTrk  = PX_BLIT[trackCol or colors.lightGray] or "8"
    local bBg   = PX_BLIT[bgCol or colors.gray] or "7"
    local bWht  = PX_BLIT[colors.white] or "0"
    local thumbPx = showThumb and math.max(1, math.min(pw - 1, math.floor(ratio * math.max(0, pw - 2) + 0.5) + 1)) or -10
    local chArr, fgArr, bgArr = {}, {}, {}
    for c = 1, w do
        local pxL = (c - 1) * 2 + 1
        local pxR = pxL + 1
        local tL = (showThumb and (pxL == thumbPx or pxL == thumbPx + 1))
        local tR = (showThumb and (pxR == thumbPx or pxR == thumbPx + 1))
        if tL or tR then
            local mask = (tL and 5 or 0) + (tR and 10 or 0)
            chArr[c] = string.char(128 + mask)
            fgArr[c] = bWht; bgArr[c] = bBg
        else
            local fL = (pxL <= fillPx)
            local fR = (pxR <= fillPx)
            if fL and fR then
                chArr[c] = "\140"; fgArr[c] = bFill; bgArr[c] = bBg
            elseif (not fL) and (not fR) then
                chArr[c] = "\140"; fgArr[c] = bTrk; bgArr[c] = bBg
            else
                chArr[c] = "\132"; fgArr[c] = bFill; bgArr[c] = bBg
            end
        end
    end
    win.setCursorPos(x, y)
    win.blit(table.concat(chArr), table.concat(fgArr), table.concat(bgArr))
end

-- [6. 3x 垂直亚像素玻璃流体柱]
function GFX.fluidTube(win, x, y, w, h, pct, hasAmount, fillCol, emptyCol)
    if w <= 0 or h <= 0 then return end
    local totalSub = h * 3
    local fillSub = math.floor((math.max(0, math.min(100, pct or 0)) / 100) * totalSub + 0.5)
    if hasAmount and fillSub == 0 then fillSub = 1 end
    local bFill  = PX_BLIT[fillCol or colors.cyan] or "9"
    local bEmpty = PX_BLIT[emptyCol or colors.black] or "f"
    local blankRow = string.rep(" ", w)
    local bgFill   = string.rep(bFill, w)
    local bgEmpty  = string.rep(bEmpty, w)
    local ch1of3   = string.rep("\143", w)
    local ch2of3   = string.rep("\131", w)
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
            if rem == 1 then win.blit(ch1of3, bgEmpty, bgFill)
            else win.blit(ch2of3, bgEmpty, bgFill) end
        end
    end
end

-- [7. 3x 垂直亚像素音频频谱仪（含玫瑰粉峰值保持帽）]
function GFX.spectrum(win, x, y, numBars, barW, gap, h, vals, peaks, lowCol, hiCol, peakCol, bgCol)
    if h <= 0 or numBars <= 0 then return end
    local totalSub = h * 3
    local bBg   = PX_BLIT[bgCol or colors.gray] or "7"
    local bLow  = PX_BLIT[lowCol or colors.cyan] or "9"
    local bHi   = PX_BLIT[hiCol or colors.lime] or "5"
    local bPeak = PX_BLIT[peakCol or colors.pink] or "6"
    local stride = barW + gap
    local totalW = numBars * stride - gap
    for row = 0, h - 1 do
        local fromBot = h - row
        local rowTop = fromBot * 3
        local rowBot = rowTop - 2
        local chArr, fgArr, bgArr = {}, {}, {}
        local p = 1
        for bi = 1, numBars do
            local v = math.max(0, math.min(1, (vals and vals[bi]) or 0))
            local pk = math.max(v, math.min(1, (peaks and peaks[bi]) or 0))
            local fSub = math.floor(v * totalSub + 0.45)
            local pSub = (pk > 0.04) and math.max(1, math.floor(pk * totalSub + 0.5)) or 0
            local bCol = (fromBot >= h) and bHi or bLow
            local ch, fg, bg = " ", bBg, bBg
            if fSub >= rowTop then
                ch, fg, bg = " ", bCol, bCol
            elseif fSub >= rowBot then
                local rem = fSub - rowBot + 1
                if rem == 1 then ch, fg, bg = "\143", bBg, bCol
                else ch, fg, bg = "\131", bBg, bCol end
            elseif pSub >= rowBot and pSub <= rowTop then
                local rem = pSub - rowBot + 1
                if rem == 3 then ch, fg, bg = "\131", bPeak, bBg
                elseif rem == 2 then ch, fg, bg = "\140", bPeak, bBg
                else ch, fg, bg = "\143", bBg, bPeak end
            end
            for _ = 1, barW do
                chArr[p] = ch; fgArr[p] = fg; bgArr[p] = bg; p = p + 1
            end
            if bi < numBars then
                for _ = 1, gap do
                    chArr[p] = " "; fgArr[p] = bBg; bgArr[p] = bBg; p = p + 1
                end
            end
        end
        win.setCursorPos(x, y + row)
        win.blit(table.concat(chArr), table.concat(fgArr), table.concat(bgArr))
    end
end

-- [8. 2x3 亚像素大号数字时钟 (3 行高)]
local BIG_DIGITS = {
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
    [":"] = { "0",   "0",   "1",   "0",   "1",   "0",   "0"   },
}

function GFX.bigClock(win, x, y, str, fgCol, colonCol, bgCol)
    str = tostring(str or "00:00")
    local bFg  = PX_BLIT[fgCol or colors.yellow] or "4"
    local bCol = PX_BLIT[colonCol or colors.cyan] or "9"
    local bBg  = PX_BLIT[bgCol or colors.gray] or "7"
    local curX = x
    for i = 1, #str do
        local ch = str:sub(i, i)
        local g = BIG_DIGITS[ch]
        if not g then
            curX = curX + 1
        else
            local gw = #g[1]
            local cellW = (gw == 1) and 1 or 2
            local useFg = (ch == ":") and bCol or bFg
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
                    fStr[cc + 1] = useFg
                    gStr[cc + 1] = bBg
                end
                win.setCursorPos(curX, y + cr)
                win.blit(table.concat(cStr), table.concat(fStr), table.concat(gStr))
            end
            curX = curX + cellW
        end
    end
end

-- [9. 动态旋转黑胶唱片 (7x5 字符 = 14x15 亚像素)]
function GFX.vinylDisc(win, x, y, angle, spinning, accentCol, bgCol)
    local sc = GFX.newSubCanvas(7, 5, bgCol or colors.gray)
    local cx, cy = 7.5, 8.0
    -- 外圈纯黑唱片盘体
    sc:fillCircle(cx, cy, 6.4, colors.black)
    -- 唱片反光纹路（旋转动态高光弧）
    local a1 = angle or 0
    for d = -0.35, 0.35, 0.14 do
        sc:set(cx + math.cos(a1 + d) * 4.8, cy + math.sin(a1 + d) * 4.8, colors.lightGray)
        sc:set(cx + math.cos(a1 + math.pi + d) * 4.8, cy + math.sin(a1 + math.pi + d) * 4.8, colors.lightGray)
    end
    -- 中心彩色唱片贴纸 + 轴心白点
    sc:fillCircle(cx, cy, 2.5, accentCol or colors.lime)
    sc:set(cx, cy, colors.white)
    -- 右上角唱臂（播放时搭在盘面，暂停时收起）
    if spinning then
        sc:line(13, 2, 11, 8, colors.yellow)
        sc:set(13, 2, colors.white)
    else
        sc:line(13, 2, 14, 9, colors.brown)
        sc:set(13, 2, colors.lightGray)
    end
    sc:render(win, x, y)
end

-- [10. 桌面通用主题自适应 Gemini 双子全息星徽 (8x5 字符 = 16x15 亚像素)]
function GFX.holoGemAvatar(win, x, y, frame, moodCol, bgCol)
    local sc = GFX.newSubCanvas(8, 5, bgCol or colors.gray)
    local cx, cy = 8.5, 8.0
    -- 柔和星环光晕
    sc:fillCircle(cx, cy, 6.2, colors.blue)
    sc:circle(cx, cy, 6.2, colors.purple)
    -- 双子异色瞳 / 四角星主徽标（左紫 DeepMind · 右金 Brain）
    sc:fillCircle(cx - 2.2, cy, 2.2, colors.purple)
    sc:fillCircle(cx + 2.2, cy, 2.2, colors.yellow)
    sc:set(cx - 2.2, cy, colors.pink)
    sc:set(cx + 2.2, cy, colors.white)
    -- 顶部四角星芒（随帧闪烁）
    local starCol = ((frame or 0) % 2 == 0) and colors.yellow or colors.white
    sc:line(cx, 2, cx, 5, starCol)
    sc:line(cx - 2, 3, cx + 2, 3, starCol)
    -- 底部笑弧 & 情绪点缀
    sc:line(cx - 2, 12, cx + 2, 12, colors.pink)
    sc:set(14, 3, moodCol or colors.cyan)
    sc:render(win, x, y)
end

-- [11. 顶部全局菜单栏 & 底部悬浮 iPadOS Dock]
local APP_NAMES_CN = {
    home = "莫奈平板", factory = "加工中心", cart = "生产队列", vault = "全仓速递",
    fluids = "流体动力", music = "Pixel Hi-Fi", miner = "矿队雷达",
    drone = "PX4 飞控", gemini = "双子伴侣", settings = "系统设置",
}
local APP_NAMES_EN = {
    home = "Monet Pad", factory = "Factory", cart = "Cart", vault = "Vault",
    fluids = "Fluids", music = "Pixel Hi-Fi", miner = "Miners",
    drone = "PX4 Drone", gemini = "Gemini", settings = "Settings",
}

function GFX.drawTopBar(win, w)
    GFX.fillRect(win, 1, 1, w, 1, colors.black)
    local themeObj = CTX.THEMES[osState.themeIdx]
    local isWide = (w >= 44)
    local app = osState.app

    if app == "home" then
        GFX.drawText(win, 2, 1, FN.ico("*", "✦") .. " Monet", colors.lime, colors.black)
        if isWide then
            local tLbl = FN.ico("o", "◐") .. (CONFIG.ENABLE_CN_UI and themeObj.cn or themeObj.name)
            local tw = FN.utf8Width(tLbl) + 2
            GFX.pill(win, "set_theme", 10, 1, tw, tLbl, colors.gray, colors.yellow, colors.black)
        end
    else
        local bkW = isWide and 8 or 5
        GFX.pill(win, "nav_home", 1, 1, bkW, isWide and FN.tr("<Home", "◀桌面") or "<", colors.gray, colors.lime, colors.black)
        local titleMap = CONFIG.ENABLE_CN_UI and APP_NAMES_CN or APP_NAMES_EN
        GFX.drawText(win, bkW + 2, 1, titleMap[app] or app, colors.white, colors.black, 14)
        if isWide then
            local tLbl = FN.ico("o", "◐") .. (CONFIG.ENABLE_CN_UI and themeObj.cn or themeObj.name)
            local tw = FN.utf8Width(tLbl) + 2
            GFX.pill(win, "set_theme", bkW + 15, 1, tw, tLbl, colors.gray, colors.yellow, colors.black)
        end
    end

    -- 右侧实时无线状态矩阵 + 时钟
    local clk = FN.getWorldTimeStr()
    local rx = w - 1
    local sigTxt = CTX.modem and "5G" or "NO"
    GFX.drawText(win, rx - 1, 1, sigTxt, CTX.modem and colors.lime or colors.red, colors.black)
    rx = rx - 3

    GFX.drawText(win, rx - 4, 1, clk, colors.white, colors.black)
    rx = rx - 6

    if isWide then
        if FN.isDroneOnline() then
            GFX.pill(win, "open_drone", rx - 5, 1, 6, FN.tr("FLY", "✈飞"), osState.drone.armed and colors.lime or colors.blue, osState.drone.armed and colors.black or colors.cyan, colors.black)
            rx = rx - 7
        end
        if osState.mus.playing and not osState.mus.paused then
            GFX.drawText(win, rx, 1, "\14", colors.lime, colors.black)
            table.insert(osState.buttons, { id = "open_music", x1 = rx, y1 = 1, x2 = rx, y2 = 1 })
            rx = rx - 2
        end
        if osState.fac.hostMode == "run" then
            GFX.drawText(win, rx, 1, FN.ico("*", "⚙"), colors.cyan, colors.black)
            table.insert(osState.buttons, { id = "open_factory_live", x1 = rx, y1 = 1, x2 = rx, y2 = 1 })
            rx = rx - 2
        end
        if osState.miner.summary and (osState.miner.summary.alerts or 0) > 0 then
            GFX.drawText(win, rx, 1, "!", colors.red, colors.black)
            table.insert(osState.buttons, { id = "open_miner", x1 = rx, y1 = 1, x2 = rx, y2 = 1 })
        end
    else
        -- 26x20 窄屏模式贴心提示可点击看分辨率说明
        GFX.drawText(win, rx - 1, 1, osState.mus.playing and "\14" or "", colors.lime, colors.black)
    end
end

function GFX.drawDock(win, w, h)
    local isWide = (w >= 44 and h >= 24)
    local app = osState.app

    if app == "home" and isWide then
        -- 3 行高居中悬浮 iPadOS 圆角玻璃 Dock（y = h-2 .. h）
        local dockW = math.min(w - 2, 52)
        local dx = math.floor((w - dockW) / 2) + 1
        local dy = h - 2
        GFX.drawCard(win, dx, dy, dockW, 3, colors.gray, colors.black)

        local cOrd = #osState.fac.cart
        local items = {
            { id = "open_factory",  ico = "⚙", lbl = FN.tr("Fac", "工厂"), bg = colors.blue,      fg = colors.lime },
            { id = "open_cart",     ico = "+", lbl = cOrd > 0 and ("车" .. cOrd) or FN.tr("Crt", "队列"), bg = cOrd > 0 and colors.purple or colors.lightGray, fg = cOrd > 0 and colors.yellow or colors.white },
            { id = "open_vault",    ico = "▤", lbl = FN.tr("Vlt", "全仓"), bg = colors.lightGray, fg = colors.yellow },
            { id = "open_music",    ico = "\14", lbl = FN.tr("Mus", "音乐"), bg = (osState.mus.playing and not osState.mus.paused) and colors.blue or colors.lightGray, fg = colors.lime },
            { id = "open_fluids",   ico = "◈", lbl = FN.tr("Fld", "流体"), bg = colors.lightGray, fg = colors.cyan },
            { id = "open_miner",    ico = "⛏", lbl = FN.tr("Min", "矿队"), bg = (osState.miner.summary and (osState.miner.summary.alerts or 0) > 0) and colors.red or colors.lightGray, fg = colors.orange },
            { id = "open_gemini",   ico = "✦", lbl = FN.tr("Gem", "双子"), bg = colors.purple,    fg = colors.white },
            { id = "open_settings", ico = "◐", lbl = FN.tr("Set", "设置"), bg = colors.lightGray, fg = colors.yellow },
        }
        local slotW = math.floor((dockW - 2) / #items)
        local startX = dx + math.floor((dockW - slotW * #items) / 2)
        for i, it in ipairs(items) do
            local ix = startX + (i - 1) * slotW
            local bw = slotW - 1
            GFX.pill(win, it.id, ix, dy, bw, it.ico, it.bg, it.fg, colors.gray)
            local lbl = FN.utf8Truncate(it.lbl, bw)
            local lp = math.floor(math.max(0, bw - FN.utf8Width(lbl)) / 2)
            GFX.drawText(win, ix + lp, dy + 1, lbl, colors.white, colors.gray)
            -- 底部活跃指示微点
            local isRunning = (it.id == "open_factory" and osState.fac.hostMode == "run")
                or (it.id == "open_music" and osState.mus.playing and not osState.mus.paused)
                or (it.id == "open_cart" and cOrd > 0)
            if isRunning then
                GFX.drawText(win, ix + math.floor(bw / 2), dy + 2, "\131", colors.lime, colors.gray)
            end
            table.insert(osState.buttons, { id = it.id, x1 = ix, y1 = dy, x2 = ix + bw - 1, y2 = dy + 2 })
        end
        return
    end

    if app == "home" then
        -- 26x20 窄屏底部手势条
        local barW = math.min(10, math.max(6, math.floor(w * 0.38)))
        local bx = math.floor((w - barW) / 2) + 1
        GFX.drawText(win, bx, h, string.rep("\140", barW), colors.brown, colors.black)
        return
    end

    -- 应用内底部多任务快捷切换 Dock（row h）
    GFX.fillRect(win, 1, h, w, 1, colors.gray)
    if isWide then
        local cOrd = #osState.fac.cart
        local tabs = {
            { app = "home",     id = "nav_home",      lbl = FN.tr("Home", "桌面") },
            { app = "factory",  id = "open_factory",  lbl = FN.tr("Fac",  "工厂") },
            { app = "cart",     id = "open_cart",     lbl = cOrd > 0 and ("车" .. cOrd) or FN.tr("Cart", "队列") },
            { app = "vault",    id = "open_vault",    lbl = FN.tr("Vlt",  "全仓") },
            { app = "music",    id = "open_music",    lbl = FN.tr("Mus",  "音乐") },
            { app = "fluids",   id = "open_fluids",   lbl = FN.tr("Fld",  "流体") },
            { app = "miner",    id = "open_miner",    lbl = FN.tr("Min",  "矿队") },
            { app = "gemini",   id = "open_gemini",   lbl = FN.tr("Gem",  "双子") },
            { app = "settings", id = "open_settings", lbl = FN.tr("Set",  "设置") },
        }
        local tw = math.floor(w / #tabs)
        local cx = math.floor((w - tw * #tabs) / 2) + 1
        for _, tb in ipairs(tabs) do
            local act = (app == tb.app)
            GFX.pill(win, tb.id, cx, h, tw, tb.lbl,
                act and colors.lime or colors.gray,
                act and colors.black or colors.white, colors.gray)
            cx = cx + tw
        end
    else
        local w1 = math.floor(w * 0.30)
        local w2 = math.floor(w * 0.38)
        local w3 = w - w1 - w2
        GFX.pill(win, "nav_home", 1, h, w1, FN.ico("<", "◀"), colors.gray, colors.white, colors.gray)
        GFX.pill(win, "nav_home", 1 + w1, h, w2, FN.ico("O", "●") .. FN.tr(" Home", " 主页"), colors.blue, colors.lime, colors.gray)
        if app == "music" then
            GFX.pill(win, "open_factory", 1 + w1 + w2, h, w3, FN.tr("Fac", "工厂"), colors.gray, colors.cyan, colors.gray)
        else
            GFX.pill(win, "open_music", 1 + w1 + w2, h, w3, "\14" .. FN.tr("Mus", "音乐"), colors.gray, colors.yellow, colors.gray)
        end
    end
end
