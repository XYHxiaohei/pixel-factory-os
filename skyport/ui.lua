-- ============================================================
-- 莫奈云港 · 车间 2：硬件外设与亚像素绘图引擎
-- UTF-8 排版、双屏硬件、双缓冲、SubCanvas、drawKeycap
-- ============================================================
return function(_ENV)

-- ============================================================
-- [2. UTF-8 排版与数值格式化]
-- ============================================================
function utf8Width(s)
    s = tostring(s or "")
    local w, i = 0, 1
    local cnW = CONFIG.CN_CHAR_WIDTH or 2
    while true do
        local b = s:byte(i)
        if not b then break end
        if b < 128 then w = w + 1; i = i + 1
        elseif b < 224 then w = w + 1; i = i + 2
        elseif b < 240 then w = w + cnW; i = i + 3
        else w = w + cnW; i = i + 4 end
    end
    return w
end

function utf8Trunc(s, maxW)
    s = tostring(s or "")
    if not maxW or maxW <= 0 then return "" end
    if utf8Width(s) <= maxW then return s end
    local w, i = 0, 1
    local cnW = CONFIG.CN_CHAR_WIDTH or 2
    local out = {}
    while true do
        local b = s:byte(i)
        if not b then break end
        local step = (b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4))
        local cw = (step <= 2) and 1 or cnW
        if w + cw > maxW then break end
        out[#out + 1] = s:sub(i, i + step - 1)
        w = w + cw
        i = i + step
    end
    return table.concat(out)
end

function fmtMoney(n)
    n = tonumber(n) or 0
    local sign = n < 0 and "-" or ""
    local a = math.abs(n)
    if a >= 1e9 then return string.format("%s$%.2fB", sign, a / 1e9)
    elseif a >= 1e6 then return string.format("%s$%.2fM", sign, a / 1e6)
    elseif a >= 1e4 then return string.format("%s$%.1fk", sign, a / 1e3)
    elseif a >= 100 then return string.format("%s$%.0f", sign, a)
    else return string.format("%s$%.1f", sign, a) end
end

function fmtPrice(p)
    p = tonumber(p) or 0
    if p >= 1000 then return string.format("%.0f", p)
    elseif p >= 100 then return string.format("%.1f", p)
    else return string.format("%.2f", p) end
end

function fmtPct(v)
    v = tonumber(v) or 0
    if v >= 0 then return string.format("+%.1f%%", v)
    else return string.format("%.1f%%", v) end
end

function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

-- ============================================================
-- [3. 硬件外设 (双显示器自动分工 / Speaker / 红石灯)]
-- ============================================================
disp, dispName, isMonitor = nil, "", false
dispAliases = {}
subDisp, subDispName = nil, ""
subDispAliases = {}
speaker = nil
W, H = 82, 40
subW, subH = 0, 0
buf, subBuf = nil, nil

COLOR_BLIT = {}
for i = 0, 15 do COLOR_BLIT[2 ^ i] = string.format("%x", i) end

-- 检测两个外设句柄是否指向同一块物理显示器（防止直连方位名与有线调制解调器名重复绑定导致主副屏互抢）
function isSameMonitor(m1, m2)
    if m1 == m2 then return true end
    if not (m1 and m2 and m1.getSize and m2.getSize and m1.setCursorPos and m2.setCursorPos and m1.getCursorPos) then
        return false
    end
    local ok1, w1, h1 = pcall(m1.getSize)
    local ok2, w2, h2 = pcall(m2.getSize)
    if not (ok1 and ok2) or w1 ~= w2 or h1 ~= h2 then return false end
    local ox, oy = m1.getCursorPos()
    m1.setCursorPos(1, 1)
    m2.setCursorPos(2, 1)
    local cx, cy = m1.getCursorPos()
    m1.setCursorPos(ox, oy)
    return (cx == 2 and cy == 1)
end

function initHardware()
    local mons = {}
    disp, dispName, isMonitor, dispAliases = nil, "", false, {}
    subDisp, subDispName, subDispAliases = nil, "", {}

    for _, name in ipairs(peripheral.getNames()) do
        if peripheral.getType(name) == "monitor" then
            local m = peripheral.wrap(name)
            if m and m.setTextScale then
                pcall(m.setTextScale, CONFIG.MONITOR_TEXT_SCALE)
                local mw, mh = m.getSize()
                local dup = nil
                for _, item in ipairs(mons) do
                    if isSameMonitor(item.m, m) then
                        dup = item
                        break
                    end
                end
                if dup then
                    dup.aliases[name] = true
                else
                    mons[#mons + 1] = { name = name, m = m, area = mw * mh, aliases = { [name] = true } }
                end
            end
        end
    end
    table.sort(mons, function(a, b) return a.area > b.area end)

    if CONFIG.MONITOR ~= "" and peripheral.isPresent(CONFIG.MONITOR) then
        disp = peripheral.wrap(CONFIG.MONITOR)
        dispName = CONFIG.MONITOR
        isMonitor = true
        dispAliases = { [dispName] = true }
        for _, item in ipairs(mons) do
            if isSameMonitor(disp, item.m) then
                for k, v in pairs(item.aliases) do dispAliases[k] = v end
            end
        end
    elseif #mons >= 1 then
        disp = mons[1].m; dispName = mons[1].name; isMonitor = true
        dispAliases = mons[1].aliases
    else
        disp = term.current(); dispName = "term"; isMonitor = false
    end

    local subCfg = string.lower(tostring(CONFIG.SUB_MONITOR or ""))
    if isMonitor and subCfg ~= "none" and subCfg ~= "off" then
        if CONFIG.SUB_MONITOR ~= "" and peripheral.isPresent(CONFIG.SUB_MONITOR) then
            local sm = peripheral.wrap(CONFIG.SUB_MONITOR)
            if sm and not isSameMonitor(disp, sm) then
                subDisp = sm; subDispName = CONFIG.SUB_MONITOR
                subDispAliases = { [subDispName] = true }
                for _, item in ipairs(mons) do
                    if isSameMonitor(subDisp, item.m) then
                        for k, v in pairs(item.aliases) do subDispAliases[k] = v end
                    end
                end
            end
        else
            for _, item in ipairs(mons) do
                if not isSameMonitor(disp, item.m) then
                    subDisp = item.m; subDispName = item.name; subDispAliases = item.aliases
                    break
                end
            end
        end
    end

    if isMonitor and disp.setTextScale then pcall(disp.setTextScale, CONFIG.MONITOR_TEXT_SCALE) end
    if subDisp and subDisp.setTextScale then pcall(subDisp.setTextScale, CONFIG.MONITOR_TEXT_SCALE) end
    speaker = peripheral.find("speaker")
end

function applyPalette(themeIdx)
    local th = THEMES[themeIdx] or THEMES[1]
    if disp and disp.setPaletteColor then
        for c, hex in pairs(th.pal) do pcall(disp.setPaletteColor, c, hex) end
    end
    if subDisp and subDisp.setPaletteColor then
        for c, hex in pairs(th.pal) do pcall(subDisp.setPaletteColor, c, hex) end
    end
end

function rebuildBuffers()
    W, H = disp.getSize()
    buf = window.create(disp, 1, 1, W, H, false)
    buf.setBackgroundColor(colors.black); buf.setTextColor(colors.white); buf.clear()
    if subDisp then
        subW, subH = subDisp.getSize()
        subBuf = window.create(subDisp, 1, 1, subW, subH, false)
        subBuf.setBackgroundColor(colors.black); subBuf.setTextColor(colors.white); subBuf.clear()
    end
end

S = nil

function playSfx(kind)
    if not speaker or not S or not S.hwSound then return end
    if kind == "tick" then pcall(speaker.playNote, "hat", 1.60, 14)
    elseif kind == "profit" then pcall(speaker.playNote, "bell", 2.20, 16)
    elseif kind == "gold" then pcall(speaker.playNote, "chime", 2.60, 19)
    elseif kind == "alert" or kind == "err" then pcall(speaker.playNote, "bass", 2.60, 7)
    elseif kind == "liq" then pcall(speaker.playNote, "didgeridoo", 3.00, 4) end
end

function pulseRedstone(dur)
    if not S or not S.hwRedstone then return end
    S.rsPulseUntil = math.max(S.rsPulseUntil or 0, S.simTime + (dur or 2.5))
    pcall(redstone.setOutput, CONFIG.RS_OUT_SIDE, true)
end

-- ============================================================
-- [4. 精密绘图原语 (支持主/副双缓冲切换) & 2x3 亚像素画布]
-- ============================================================
curBuf = nil
curW, curH = 82, 40

function useTarget(targetBuf, tw, th)
    curBuf = targetBuf; curW = tw; curH = th
end

HITBOXES = {}
function addHit(id, x, y, w, h, data)
    HITBOXES[#HITBOXES + 1] = { id = id, x1 = x, y1 = y, x2 = x + w - 1, y2 = y + h - 1, data = data }
end

function fillRect(x, y, w, h, bg)
    if w <= 0 or h <= 0 then return end
    local bc = COLOR_BLIT[bg] or "f"
    local line = string.rep(" ", w)
    local fgL = string.rep("0", w)
    local bgL = string.rep(bc, w)
    for r = y, y + h - 1 do
        if r >= 1 and r <= curH then
            curBuf.setCursorPos(x, r)
            curBuf.blit(line, fgL, bgL)
        end
    end
end

function drawHLine(x, y, w, lineCol, bgCol, topEdge)
    if w <= 0 or y < 1 or y > curH then return end
    local ch = topEdge and string.char(131) or string.char(140)
    local fc = COLOR_BLIT[lineCol] or "7"
    local bc = COLOR_BLIT[bgCol] or "f"
    curBuf.setCursorPos(x, y)
    curBuf.blit(string.rep(ch, w), string.rep(fc, w), string.rep(bc, w))
end

function drawVLine(x, y, h, lineCol, bgCol)
    if h <= 0 or x < 1 or x > curW then return end
    local fc = COLOR_BLIT[lineCol] or "7"
    local bc = COLOR_BLIT[bgCol] or "f"
    for r = y, y + h - 1 do
        if r >= 1 and r <= curH then
            curBuf.setCursorPos(x, r)
            curBuf.blit("|", fc, bc)
        end
    end
end

function drawText(x, y, text, fg, bg, maxW, align)
    if y < 1 or y > curH then return end
    local s = tostring(text or "")
    if maxW then
        s = utf8Trunc(s, maxW)
        local sw = utf8Width(s)
        if align == "center" and sw < maxW then x = x + math.floor((maxW - sw) / 2)
        elseif align == "right" and sw < maxW then x = x + (maxW - sw) end
    end
    curBuf.setCursorPos(x, y)
    if fg then curBuf.setTextColor(fg) end
    if bg then curBuf.setBackgroundColor(bg) end
    curBuf.write(s)
end

-- 莫奈 Bento 四角真亚像素圆角悬浮卡片 (零断裂边框, 兼容任意高度 h>=1)
local CORNER_TL = string.char(129)
local CORNER_TR = string.char(130)
local CORNER_BL = string.char(144)
local CORNER_BR = string.char(159)
local BAR_FULL  = string.char(140)
local BAR_HALF  = string.char(132)
local LED_PIP   = string.char(136)

function drawCard(x, y, w, h, bg, outerBg, title, titleCol, rightTxt, rightCol, topRimCol)
    if w <= 0 or h <= 0 then return end
    bg = bg or colors.gray
    outerBg = outerBg or colors.black
    fillRect(x, y, w, h, bg)
    if w >= 2 and h >= 2 then
        local cBg = COLOR_BLIT[bg] or "7"
        local cOut = COLOR_BLIT[outerBg] or "f"
        if y >= 1 and y <= curH then
            curBuf.setCursorPos(x, y); curBuf.blit(CORNER_TL, cOut, cBg)
            curBuf.setCursorPos(x + w - 1, y); curBuf.blit(CORNER_TR, cOut, cBg)
            if topRimCol and not title and w >= 4 then
                local cRim = COLOR_BLIT[topRimCol] or "8"
                curBuf.setCursorPos(x + 1, y)
                curBuf.blit(string.rep("\131", w - 2), string.rep(cRim, w - 2), string.rep(cBg, w - 2))
            end
        end
        local by = y + h - 1
        if by >= 1 and by <= curH then
            curBuf.setCursorPos(x, by); curBuf.blit(CORNER_BL, cOut, cBg)
            curBuf.setCursorPos(x + w - 1, by); curBuf.blit(CORNER_BR, cBg, cOut)
        end
    end
    if title and w >= 4 then
        drawText(x + 2, y, title, titleCol or colors.orange, bg, w - 4)
    end
    if rightTxt and w >= 6 then
        drawText(x + 2, y, rightTxt, rightCol or colors.lightBlue, bg, w - 4, "right")
    end
end

-- 2~3 行真圆角 Squircle 立体彩色按键 (主交互大键专用)
function drawSquircle(id, x, y, w, h, label, subLabel, bg, fg, subFg, outerBg, data)
    h = h or 2
    if w < 2 or h < 2 then
        return drawKeycap(id, x, y, w, label, fg, bg, nil, data)
    end
    bg = bg or colors.lightGray
    fg = fg or colors.white
    outerBg = outerBg or colors.gray
    fillRect(x, y, w, h, bg)
    local cBg = COLOR_BLIT[bg] or "8"
    local cOut = COLOR_BLIT[outerBg] or "7"
    if y >= 1 and y <= curH then
        curBuf.setCursorPos(x, y); curBuf.blit(CORNER_TL, cOut, cBg)
        curBuf.setCursorPos(x + w - 1, y); curBuf.blit(CORNER_TR, cOut, cBg)
    end
    local by = y + h - 1
    if by >= 1 and by <= curH then
        curBuf.setCursorPos(x, by); curBuf.blit(CORNER_BL, cOut, cBg)
        curBuf.setCursorPos(x + w - 1, by); curBuf.blit(CORNER_BR, cBg, cOut)
    end
    local innerW = math.max(1, w - 2)
    if subLabel and subLabel ~= "" and h >= 2 then
        drawText(x + 1, y, label, fg, bg, innerW, "center")
        drawText(x + 1, y + h - 1, subLabel, subFg or colors.lightBlue, bg, innerW, "center")
    else
        drawText(x + 1, y + math.floor((h - 1) / 2), label, fg, bg, innerW, "center")
    end
    if id then addHit(id, x, y, w, h, data) end
end

-- 纤细 2x 水平亚像素进度条 (单行居中 1/3 高度, 支持可选发光白滑块游标)
function drawSubBar(x, y, w, frac, fillCol, trackCol, bgCol, showThumb)
    if w <= 0 or y < 1 or y > curH then return end
    local fc = COLOR_BLIT[fillCol or colors.lime] or "5"
    local tc = COLOR_BLIT[trackCol or colors.lightGray] or "8"
    local bc = COLOR_BLIT[bgCol or colors.gray] or "7"
    local wc = COLOR_BLIT[colors.white] or "0"
    local totalSub = w * 2
    local ratio = clamp(frac or 0, 0, 1)
    local filled = clamp(math.floor(ratio * totalSub + 0.5), 0, totalSub)
    if not showThumb then
        local fullC = math.floor(filled / 2)
        local hasHalf = (filled % 2) == 1
        local emptyC = w - fullC - (hasHalf and 1 or 0)
        local chs = string.rep(BAR_FULL, fullC) .. (hasHalf and BAR_HALF or "") .. string.rep(BAR_FULL, emptyC)
        local fgs = string.rep(fc, fullC + (hasHalf and 1 or 0)) .. string.rep(tc, emptyC)
        local bgs = string.rep(bc, w)
        curBuf.setCursorPos(x, y)
        curBuf.blit(chs, fgs, bgs)
        return
    end
    local thumbPx = clamp(math.floor(ratio * math.max(0, totalSub - 2) + 0.5) + 1, 1, math.max(1, totalSub - 1))
    local chArr, fgArr, bgArr = {}, {}, {}
    for c = 1, w do
        local pxL = (c - 1) * 2 + 1
        local pxR = pxL + 1
        local tL = (pxL == thumbPx or pxL == thumbPx + 1)
        local tR = (pxR == thumbPx or pxR == thumbPx + 1)
        if tL or tR then
            local mask = (tL and 5 or 0) + (tR and 10 or 0)
            chArr[c] = string.char(128 + mask); fgArr[c] = wc; bgArr[c] = bc
        else
            local fL, fR = (pxL <= filled), (pxR <= filled)
            if fL and fR then chArr[c] = BAR_FULL; fgArr[c] = fc; bgArr[c] = bc
            elseif (not fL) and (not fR) then chArr[c] = BAR_FULL; fgArr[c] = tc; bgArr[c] = bc
            else chArr[c] = BAR_HALF; fgArr[c] = fc; bgArr[c] = bc end
        end
    end
    curBuf.setCursorPos(x, y)
    curBuf.blit(table.concat(chArr), table.concat(fgArr), table.concat(bgArr))
end

-- 3 行高 2x3 亚像素巨型精密数字 (全 64 态 bit5 精确反转, 智能解析 $ 前缀与 k/M/KT/% 后缀)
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
    ["."] = { "0",   "0",   "0",   "0",   "0",   "1",   "1"   },
    [":"] = { "0",   "0",   "1",   "0",   "1",   "0",   "0"   },
    ["+"] = { "000", "010", "010", "111", "010", "010", "000" },
    ["-"] = { "000", "000", "000", "111", "000", "000", "000" },
}

function drawBigNum(x, y, rawStr, fgCol, unitCol, bgCol, maxW)
    local s = tostring(rawStr or "0")
    fgCol = fgCol or colors.yellow
    unitCol = unitCol or colors.cyan
    bgCol = bgCol or colors.gray
    local pre, core, suf = s:match("^([%+%-]?%$?)(%d[%d%.%:]*)(.*)$")
    if not core then
        drawText(x, y + 1, s, fgCol, bgCol, maxW)
        return x + utf8Width(s)
    end
    local needW = #pre + utf8Width(suf)
    for i = 1, #core do
        local ch = core:sub(i, i)
        needW = needW + ((ch == "." or ch == ":") and 1 or 2)
    end
    if maxW and needW > maxW then
        drawText(x, y + 1, s, fgCol, bgCol, maxW)
        return x + math.min(maxW, utf8Width(s))
    end
    local bFg = COLOR_BLIT[fgCol] or "4"
    local bBg = COLOR_BLIT[bgCol] or "7"
    local curX = x
    if pre ~= "" then
        drawText(curX, y, pre, unitCol, bgCol)
        curX = curX + #pre
    end
    for i = 1, #core do
        local ch = core:sub(i, i)
        local g = BIG_DIGITS[ch]
        if g then
            local gw = #g[1]
            local cellW = (gw == 1) and 1 or 2
            for cr = 0, 2 do
                local ry = y + cr
                if ry >= 1 and ry <= curH then
                    local cStr, fStr, gStr = {}, {}, {}
                    for cc = 0, cellW - 1 do
                        local mask = 0
                        for dy = 0, 2 do
                            local rowStr = g[cr * 3 + dy + 1]
                            if rowStr then
                                for dx = 0, 1 do
                                    local gc = cc * 2 + dx + 1
                                    if gc <= gw and rowStr:sub(gc, gc) == "1" then
                                        local bit = (dy == 0 and (dx == 0 and 1 or 2))
                                            or (dy == 1 and (dx == 0 and 4 or 8))
                                            or (dx == 0 and 16 or 32)
                                        mask = mask + bit
                                    end
                                end
                            end
                        end
                        if mask == 0 then
                            cStr[cc + 1] = " "; fStr[cc + 1] = bFg; gStr[cc + 1] = bBg
                        elseif mask >= 32 then
                            cStr[cc + 1] = string.char(128 + (63 - mask))
                            fStr[cc + 1] = bBg; gStr[cc + 1] = bFg
                        else
                            cStr[cc + 1] = string.char(128 + mask)
                            fStr[cc + 1] = bFg; gStr[cc + 1] = bBg
                        end
                    end
                    curBuf.setCursorPos(curX, ry)
                    curBuf.blit(table.concat(cStr), table.concat(fStr), table.concat(gStr))
                end
            end
            curX = curX + cellW
        end
    end
    if suf ~= "" then
        drawText(curX, y + 2, suf, unitCol, bgCol)
        curX = curX + utf8Width(suf)
    end
    return curX
end

-- 3x 垂直亚像素玻璃流体/能源柱 (燃油 / 机身 / 引擎 / 货舱)
function drawFluidTube(x, y, w, h, frac, fillCol, emptyCol)
    if w <= 0 or h <= 0 then return end
    local totalSub = h * 3
    local fillSub = clamp(math.floor(clamp(frac or 0, 0, 1) * totalSub + 0.5), 0, totalSub)
    if (frac or 0) > 0.01 and fillSub == 0 then fillSub = 1 end
    local bFill = COLOR_BLIT[fillCol or colors.cyan] or "9"
    local bEmpty = COLOR_BLIT[emptyCol or colors.black] or "f"
    local blank = string.rep(" ", w)
    local fgFill = string.rep(bFill, w)
    local fgEmpty = string.rep(bEmpty, w)
    local ch1 = string.rep("\143", w)
    local ch2 = string.rep("\131", w)
    for row = 0, h - 1 do
        local ry = y + row
        if ry >= 1 and ry <= curH then
            local fromBot = h - row
            local rowTop = fromBot * 3
            local rowBot = rowTop - 2
            curBuf.setCursorPos(x, ry)
            if fillSub >= rowTop then
                curBuf.blit(blank, fgFill, fgFill)
            elseif fillSub < rowBot then
                curBuf.blit(blank, fgEmpty, fgEmpty)
            else
                local rem = fillSub - rowBot + 1
                if rem == 1 then curBuf.blit(ch1, fgEmpty, fgFill)
                else curBuf.blit(ch2, fgEmpty, fgFill) end
            end
        end
    end
end

-- 3x 垂直亚像素实时音频频谱仪 (含玫瑰粉峰值保持帽, 零GC高速整行blit)
local _specPeaks = {}
function drawSpectrum(x, y, numBars, barW, gap, h, simT, active, lowCol, hiCol, peakCol, bgCol)
    if h <= 0 or numBars <= 0 then return end
    local totalSub = h * 3
    local bBg = COLOR_BLIT[bgCol or colors.gray] or "7"
    local bLow = COLOR_BLIT[lowCol or colors.cyan] or "9"
    local bHi = COLOR_BLIT[hiCol or colors.lime] or "5"
    local bPeak = COLOR_BLIT[peakCol or colors.pink] or "6"
    local vals = {}
    for bi = 1, numBars do
        local w1 = 0.5 + 0.5 * math.sin((simT or 0) * (3.2 + bi * 0.42) + bi * 0.9)
        local w2 = 0.5 + 0.5 * math.cos((simT or 0) * (5.1 - bi * 0.18) + bi * 0.5)
        local v = active and (0.14 + 0.84 * (w1 * 0.62 + w2 * 0.38)) or (0.08 + 0.14 * w1)
        vals[bi] = v
        local pk = _specPeaks[bi] or v
        _specPeaks[bi] = (v >= pk) and v or math.max(v, pk - 0.045)
    end
    for row = 0, h - 1 do
        local ry = y + row
        if ry >= 1 and ry <= curH then
            local fromBot = h - row
            local rowTop = fromBot * 3
            local rowBot = rowTop - 2
            local chArr, fgArr, bgArr = {}, {}, {}
            local p = 1
            for bi = 1, numBars do
                local fSub = math.floor(vals[bi] * totalSub + 0.45)
                local pSub = (_specPeaks[bi] > 0.05) and math.max(1, math.floor(_specPeaks[bi] * totalSub + 0.5)) or 0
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
                for _ = 1, barW do chArr[p] = ch; fgArr[p] = fg; bgArr[p] = bg; p = p + 1 end
                if bi < numBars then
                    for _ = 1, gap do chArr[p] = " "; fgArr[p] = bBg; bgArr[p] = bBg; p = p + 1 end
                end
            end
            curBuf.setCursorPos(x, ry)
            curBuf.blit(table.concat(chArr), table.concat(fgArr), table.concat(bgArr))
        end
    end
end

-- 升级版无断裂胶囊按键：去除破损 \149，绝不截断汉字，宽裕时自动嵌 3x3 博朗精密微灯
function drawKeycap(id, x, y, w, label, fg, bg, accentCol, data)
    if w <= 0 then return end
    fillRect(x, y, w, 1, bg)
    local sw = utf8Width(label)
    if accentCol and (w - sw >= 2) and y >= 1 and y <= curH then
        curBuf.setCursorPos(x, y)
        curBuf.blit(LED_PIP, COLOR_BLIT[accentCol] or "1", COLOR_BLIT[bg] or "7")
        drawText(x + 1, y, label, fg, bg, w - 1, "center")
    else
        drawText(x, y, label, fg, bg, w, "center")
    end
    if id then addHit(id, x, y, w, 1, data) end
end

local SEXTANT_CHAR = {}
for m = 0, 31 do SEXTANT_CHAR[m] = string.char(128 + m) end

SubCanvas = {}
SubCanvas.__index = SubCanvas

function SubCanvas.new(cw, ch, bgColor)
    local self = setmetatable({}, SubCanvas)
    self.cw = cw; self.ch = ch
    self.pw = cw * 2; self.ph = ch * 3
    self.bg = bgColor or colors.black
    self.px = {}
    self._c = {}; self._f = {}; self._b = {}
    self:clear(self.bg)
    return self
end

function SubCanvas:clear(bgColor)
    local c = bgColor or self.bg
    self.bg = c
    local px, n = self.px, self.pw * self.ph
    for i = 1, n do px[i] = c end
end

function SubCanvas:set(x, y, col)
    if not col then return end
    x = math.floor(x + 0.5); y = math.floor(y + 0.5)
    if x < 1 or x > self.pw or y < 1 or y > self.ph then return end
    self.px[(y - 1) * self.pw + x] = col
end

function SubCanvas:ditherRect(x, y, w, h, colA, colB, density)
    -- 2x2 有序抖动渐变 (Keep Driving 像素氛围天空/灯光晕染/海面反光专用!)
    local d = density or 2
    local x1 = math.max(1, math.floor(x + 0.5))
    local y1 = math.max(1, math.floor(y + 0.5))
    local x2 = math.min(self.pw, math.floor(x + w - 0.5))
    local y2 = math.min(self.ph, math.floor(y + h - 0.5))
    local px, pw = self.px, self.pw
    for py = y1, y2 do
        local base = (py - 1) * pw
        local ry = py % 2
        for pxx = x1, x2 do
            local rx = pxx % 2
            local useB
            if d == 1 then useB = (rx == 0 and ry == 0)
            elseif d == 3 then useB = not (rx == 0 and ry == 0)
            else useB = ((rx + ry) == 1) end
            px[base + pxx] = useB and colB or colA
        end
    end
end

function SubCanvas:rect(x, y, w, h, col)
    if not col then return end
    local x1 = math.max(1, math.floor(x + 0.5))
    local y1 = math.max(1, math.floor(y + 0.5))
    local x2 = math.min(self.pw, math.floor(x + w - 0.5))
    local y2 = math.min(self.ph, math.floor(y + h - 0.5))
    local px, pw = self.px, self.pw
    for py = y1, y2 do
        local base = (py - 1) * pw
        for pxx = x1, x2 do px[base + pxx] = col end
    end
end

function SubCanvas:fillCircle(cx, cy, r, col)
    if not col or r <= 0 then return end
    cx = math.floor(cx + 0.5); cy = math.floor(cy + 0.5)
    local r2 = r * r
    local px, pw, ph = self.px, self.pw, self.ph
    local y1 = math.max(1, cy - math.floor(r))
    local y2 = math.min(ph, cy + math.floor(r))
    for py = y1, y2 do
        local dy = py - cy
        local span = math.floor(math.sqrt(math.max(0, r2 - dy * dy)) + 0.25)
        local x1 = math.max(1, cx - span)
        local x2 = math.min(pw, cx + span)
        local base = (py - 1) * pw
        for pxx = x1, x2 do px[base + pxx] = col end
    end
end

function SubCanvas:circle(cx, cy, r, col)
    if not col or r <= 0 then return end
    local steps = math.max(16, math.floor(r * 6.5))
    local dAng = 6.2831853 / steps
    for i = 0, steps - 1 do
        local a = i * dAng
        self:set(cx + math.cos(a) * r, cy + math.sin(a) * r, col)
    end
end

function SubCanvas:fillEllipse(cx, cy, rx, ry, col)
    if not col or rx <= 0 or ry <= 0 then return end
    cx = math.floor(cx + 0.5); cy = math.floor(cy + 0.5)
    local px, pw, ph = self.px, self.pw, self.ph
    local y1 = math.max(1, math.floor(cy - ry + 0.5))
    local y2 = math.min(ph, math.floor(cy + ry + 0.5))
    local invRy2 = 1 / (ry * ry)
    for py = y1, y2 do
        local dy = py - cy
        local t = 1 - (dy * dy) * invRy2
        if t >= 0 then
            local span = math.floor(rx * math.sqrt(t) + 0.25)
            local x1 = math.max(1, cx - span)
            local x2 = math.min(pw, cx + span)
            local base = (py - 1) * pw
            for pxx = x1, x2 do px[base + pxx] = col end
        end
    end
end

function SubCanvas:tri(x1, y1, x2, y2, x3, y3, col)
    if not col then return end
    x1, y1 = math.floor(x1 + 0.5), math.floor(y1 + 0.5)
    x2, y2 = math.floor(x2 + 0.5), math.floor(y2 + 0.5)
    x3, y3 = math.floor(x3 + 0.5), math.floor(y3 + 0.5)
    if y1 > y2 then x1, y1, x2, y2 = x2, y2, x1, y1 end
    if y2 > y3 then x2, y2, x3, y3 = x3, y3, x2, y2 end
    if y1 > y2 then x1, y1, x2, y2 = x2, y2, x1, y1 end
    local totalH = y3 - y1
    if totalH == 0 then
        local lx = math.min(x1, x2, x3); local rx = math.max(x1, x2, x3)
        self:rect(lx, y1, rx - lx + 1, 1, col)
        return
    end
    local px, pw, ph = self.px, self.pw, self.ph
    local minY = math.max(1, y1)
    local maxY = math.min(ph, y3)
    for py = minY, maxY do
        local secondHalf = (py > y2) or (y2 == y1)
        local segH = secondHalf and (y3 - y2) or (y2 - y1)
        local alpha = (py - y1) / totalH
        local beta = (segH == 0) and 0 or ((py - (secondHalf and y2 or y1)) / segH)
        local ax = x1 + (x3 - x1) * alpha
        local bx = secondHalf and (x2 + (x3 - x2) * beta) or (x1 + (x2 - x1) * beta)
        if ax > bx then ax, bx = bx, ax end
        local sx = math.max(1, math.floor(ax + 0.5))
        local ex = math.min(pw, math.floor(bx + 0.5))
        local base = (py - 1) * pw
        for pxx = sx, ex do px[base + pxx] = col end
    end
end

function SubCanvas:line(x1, y1, x2, y2, col)
    if not col then return end
    x1 = math.floor(x1 + 0.5); y1 = math.floor(y1 + 0.5)
    x2 = math.floor(x2 + 0.5); y2 = math.floor(y2 + 0.5)
    local dx = math.abs(x2 - x1); local dy = math.abs(y2 - y1)
    local sx = (x1 < x2) and 1 or -1
    local sy = (y1 < y2) and 1 or -1
    local err = dx - dy
    while true do
        self:set(x1, y1, col)
        if x1 == x2 and y1 == y2 then break end
        local e2 = 2 * err
        if e2 > -dy then err = err - dy; x1 = x1 + sx end
        if e2 < dx then err = err + dx; y1 = y1 + sy end
    end
end

-- 零分配 64 态主导双色编码器 (支持 3 色交汇防吞线保护与全 64 种 Teletext 掩码)
function SubCanvas:render(ox, oy)
    local px, pw = self.px, self.pw
    local cw, ch = self.cw, self.ch
    local cb = COLOR_BLIT
    local bgDef = self.bg
    local chars, fgs, bgs = self._c, self._f, self._b
    local sex = SEXTANT_CHAR
    local concat = table.concat
    for cy = 0, ch - 1 do
        local py0 = cy * 3
        local r0, r1, r2 = py0 * pw, (py0 + 1) * pw, (py0 + 2) * pw
        for cx = 0, cw - 1 do
            local p = cx * 2 + 1
            local c1 = px[r0 + p] or bgDef
            local c2 = px[r0 + p + 1] or bgDef
            local c3 = px[r1 + p] or bgDef
            local c4 = px[r1 + p + 1] or bgDef
            local c5 = px[r2 + p] or bgDef
            local c6 = px[r2 + p + 1] or bgDef
            if c1 == c2 and c1 == c3 and c1 == c4 and c1 == c5 and c1 == c6 then
                chars[cx + 1] = " "; fgs[cx + 1] = "0"; bgs[cx + 1] = cb[c1] or "f"
            else
                -- 零表分配统计 6 像素中频次最高的双主色 (bgC 最多, fgC 次多)
                local u1 = c1
                local n1 = 1
                if c2 == u1 then n1 = n1 + 1 end
                if c3 == u1 then n1 = n1 + 1 end
                if c4 == u1 then n1 = n1 + 1 end
                if c5 == u1 then n1 = n1 + 1 end
                if c6 == u1 then n1 = n1 + 1 end

                local u2 = (c2 ~= u1) and c2 or ((c3 ~= u1) and c3 or ((c4 ~= u1) and c4 or ((c5 ~= u1) and c5 or c6)))
                local n2 = 0
                if c2 == u2 then n2 = n2 + 1 end
                if c3 == u2 then n2 = n2 + 1 end
                if c4 == u2 then n2 = n2 + 1 end
                if c5 == u2 then n2 = n2 + 1 end
                if c6 == u2 then n2 = n2 + 1 end

                local bgC, fgC = u1, u2
                if n2 > n1 then bgC, fgC = u2, u1; n1, n2 = n2, n1 end

                if n1 + n2 < 6 then
                    local u3 = nil
                    if c2 ~= u1 and c2 ~= u2 then u3 = c2
                    elseif c3 ~= u1 and c3 ~= u2 then u3 = c3
                    elseif c4 ~= u1 and c4 ~= u2 then u3 = c4
                    elseif c5 ~= u1 and c5 ~= u2 then u3 = c5
                    elseif c6 ~= u1 and c6 ~= u2 then u3 = c6 end
                    if u3 then
                        local n3 = 0
                        if c2 == u3 then n3 = n3 + 1 end
                        if c3 == u3 then n3 = n3 + 1 end
                        if c4 == u3 then n3 = n3 + 1 end
                        if c5 == u3 then n3 = n3 + 1 end
                        if c6 == u3 then n3 = n3 + 1 end
                        if n3 > n1 then fgC = bgC; bgC = u3
                        elseif n3 > n2 then fgC = u3 end
                    end
                end

                local mask = 0
                local keepLine = (bgC == bgDef)
                if c1 == fgC or (keepLine and c1 ~= bgC) then mask = mask + 1 end
                if c2 == fgC or (keepLine and c2 ~= bgC) then mask = mask + 2 end
                if c3 == fgC or (keepLine and c3 ~= bgC) then mask = mask + 4 end
                if c4 == fgC or (keepLine and c4 ~= bgC) then mask = mask + 8 end
                if c5 == fgC or (keepLine and c5 ~= bgC) then mask = mask + 16 end
                if c6 == fgC or (keepLine and c6 ~= bgC) then mask = mask + 32 end

                if mask >= 32 then
                    mask = 63 - mask
                    fgC, bgC = bgC, fgC
                end
                chars[cx + 1] = sex[mask]
                fgs[cx + 1] = cb[fgC] or "0"
                bgs[cx + 1] = cb[bgC] or "f"
            end
        end
        curBuf.setCursorPos(ox, oy + cy)
        curBuf.blit(concat(chars, "", 1, cw), concat(fgs, "", 1, cw), concat(bgs, "", 1, cw))
    end
end

-- 动态旋转黑胶/磁带盘 (7x5 字符 = 14x15 亚像素, 持久化复用画布零 GC)
local _vinylCv = nil
function drawVinylDisc(x, y, angle, spinning, accentCol, bgCol)
    bgCol = bgCol or colors.gray
    if not _vinylCv then _vinylCv = SubCanvas.new(7, 5, bgCol) end
    local sc = _vinylCv
    sc:clear(bgCol)
    local cx, cy = 7.5, 8.0
    sc:fillCircle(cx, cy, 6.2, colors.black)
    local a1 = angle or 0
    for d = -0.35, 0.35, 0.16 do
        sc:set(cx + math.cos(a1 + d) * 4.6, cy + math.sin(a1 + d) * 4.6, colors.lightGray)
        sc:set(cx + math.cos(a1 + math.pi + d) * 4.6, cy + math.sin(a1 + math.pi + d) * 4.6, colors.lightGray)
    end
    sc:fillCircle(cx, cy, 2.4, accentCol or colors.orange)
    sc:set(cx, cy, colors.white)
    if spinning then
        sc:line(13, 2, 11, 8, colors.yellow); sc:set(13, 2, colors.white)
    else
        sc:line(13, 2, 14, 9, colors.brown); sc:set(13, 2, colors.lightGray)
    end
    sc:render(x, y)
end

-- 微型玻璃人工地平仪 (8x5 字符 = 16x15 亚像素, 实时响应转舵滚转)
local _attCv = nil
function drawAttitudeMini(x, y, roll, hdg, bgCol)
    bgCol = bgCol or colors.gray
    if not _attCv then _attCv = SubCanvas.new(8, 5, bgCol) end
    local sc = _attCv
    sc:clear(bgCol)
    local cx, cy, r = 8.5, 8.0, 6.2
    local sRoll = math.sin(roll or 0) * 0.55
    for dy = -6, 6 do
        local span = math.floor(math.sqrt(math.max(0, r * r - dy * dy)))
        for dx = -span, span do
            local hLine = math.floor(dx * sRoll)
            local col = (dy < hLine) and colors.blue or colors.brown
            if dy == hLine then col = colors.white end
            sc:set(cx + dx, cy + dy, col)
        end
    end
    sc:circle(cx, cy, r, colors.magenta)
    sc:rect(cx - 4, cy, 3, 1, colors.orange)
    sc:rect(cx + 2, cy, 3, 1, colors.orange)
    sc:set(cx, cy, colors.yellow)
    sc:render(x, y)
end

-- AMOLED 亚像素罗盘飞翼开机动画 (约 1 秒, 轻触/按键秒跳过)
function runBootAnimation()
    if not buf then return end
    useTarget(buf, W, H)
    local totalFrames = 14
    local stepSec = 0.06
    local scW = (W >= 60) and 20 or 12
    local scH = (H >= 26) and 7 or 5
    local sc = SubCanvas.new(scW, scH, colors.black)

    local function drawFrame(frame)
        buf.setVisible(false)
        buf.setBackgroundColor(colors.black); buf.clear()
        local pct = clamp(frame / totalFrames, 0, 1)
        local isWide = (W >= 60 and H >= 26)
        sc:clear(colors.black)
        local cx, cy = sc.pw * 0.5 + 0.5, sc.ph * 0.5 + 0.5
        local rMax = math.min(sc.pw * 0.42, sc.ph * 0.44)
        local rNow = rMax * math.min(1, frame / 7)
        if rNow >= 1 then
            sc:circle(cx, cy, rNow, colors.blue)
            if frame >= 3 then sc:circle(cx, cy, rNow * 0.68, colors.magenta) end
            -- 四芒棱镜星徽 + 展开的黄铜双翼
            local wingL = rNow * 1.45 * math.min(1, math.max(0, (frame - 2) / 6))
            if wingL >= 2 then
                sc:tri(cx - rNow * 0.3, cy, cx - rNow * 0.3 - wingL, cy - 3, cx - rNow * 0.3 - wingL * 0.7, cy + 2, colors.yellow)
                sc:tri(cx + rNow * 0.3, cy, cx + rNow * 0.3 + wingL, cy - 3, cx + rNow * 0.3 + wingL * 0.7, cy + 2, colors.yellow)
            end
            sc:line(cx, cy - rNow, cx, cy + rNow, colors.cyan)
            sc:line(cx - rNow, cy, cx + rNow, cy, colors.orange)
            sc:fillCircle(cx, cy, math.max(1.4, rNow * 0.24), colors.white)
        end
        local logoX = math.max(1, math.floor((W - scW) / 2) + 1)
        local logoY = isWide and math.max(2, math.floor(H * 0.16)) or 2
        sc:render(logoX, logoY)

        local brandY = logoY + scH + 1
        if frame >= 2 then
            local brand = isWide and "✦   M O N E T   S K Y P O R T   O S   ✦" or "✦ MONET SKYPORT ✦"
            drawText(1, brandY, brand, colors.white, colors.black, W, "center")
            if isWide and frame >= 4 then
                drawText(1, brandY + 1, "P R I S M   H O R I Z O N   ·   G L A S S   C O C K P I T", colors.yellow, colors.black, W, "center")
            end
        end

        local barY = brandY + (isWide and 3 or 2)
        local bw = math.min(isWide and 36 or 22, W - 6)
        local bx = math.max(2, math.floor((W - bw) / 2) + 1)
        drawSubBar(bx, barY, bw, pct, pct >= 1 and colors.lime or colors.orange, colors.lightGray, colors.black, true)

        local cardY = barY + 2
        if isWide and cardY + 4 <= H - 1 then
            local cw = math.min(44, W - 6)
            local cx0 = math.floor((W - cw) / 2) + 1
            drawCard(cx0, cardY, cw, 4, colors.gray, colors.black)
            drawText(cx0 + 2, cardY + 1, "✈ 玻璃座舱与 3D 展台引擎", colors.white, colors.gray, cw - 12)
            drawText(cx0 + cw - 10, cardY + 1, frame >= 4 and "ONLINE" or "BOOT..", frame >= 4 and colors.lime or colors.yellow, colors.gray, 8, "right")
            drawText(cx0 + 2, cardY + 2, "▤ 彭博级盘口与量化终端", colors.white, colors.gray, cw - 12)
            drawText(cx0 + cw - 10, cardY + 2, frame >= 9 and "READY" or "SYNC..", frame >= 9 and colors.cyan or colors.orange, colors.gray, 8, "right")
        end

        drawText(1, H, "轻触屏幕或按任意键跳过动画", colors.brown, colors.black, W, "center")
        buf.setVisible(true)
    end

    drawFrame(1)
    local frame = 1
    local tId = os.startTimer(stepSec)
    while frame < totalFrames do
        local ev, p1 = os.pullEvent()
        if ev == "timer" and p1 == tId then
            frame = frame + 1
            drawFrame(frame)
            if frame < totalFrames then tId = os.startTimer(stepSec) end
        elseif ev == "monitor_touch" or ev == "mouse_click" or ev == "key" then
            break
        end
    end
    if speaker and S and S.hwSound then
        pcall(speaker.playNote, "chime", 1.8, 12)
        pcall(speaker.playNote, "chime", 1.8, 19)
    end
end

end
