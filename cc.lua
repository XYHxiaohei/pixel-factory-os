-- ============================================================
-- Pixel Music — 纯 CC 多扬声器点唱机（Material You 莫奈取色设计 + 中文 UTF-8 适配）
-- 适用环境：CC: Tweaked（支持本地 .dfpwm / 在线直链 / 多扬声器 / 无线广播 / 口袋遥控）
-- 角色说明：
--   "host"     = 广播主机（本地播歌 + 无线发射音频流，默认）
--   "receiver" = 远程无线音箱（Nest Hub 风格大屏频谱，接收主机音频流同步播放）
--   "remote"   = 无线遥控器（放进口袋电脑自动切换为 Pixel 手机风格竖屏播放器）
-- ============================================================

local dfpwm = require("cc.audio.dfpwm")

-- [1. 全局配置] 只需按需修改这里
local CONFIG = {
    -- [UI Language / 界面语言开关]
    -- false = Pure ASCII English (default, zero garbled text without Unicode mod)
    -- true  = Chinese UI (requires "CC: Tweaked Unicode Support" mod)
    ENABLE_CN_UI       = false,
    CN_CHAR_WIDTH      = 2,      -- 中文字符占宽（默认 2 格全角；若字体偏窄改 1）

    -- 角色设置："host" | "receiver" | "remote"
    ROLE               = "host",

    -- [Display / 单屏显示设置]
    -- MONITOR_NAME = ""           : 自动绑定第一个检测到的外接显示器
    -- MONITOR_NAME = "monitor_0"  : 锁定唯一外接显示器（避免抢占有线网络上的其他大屏）
    -- MONITOR_ONLY = true         : 仅在外接大屏渲染完整界面，电脑本体只显示精简状态提示（未接大屏或口袋电脑时自动回退到本体）
    MONITOR_NAME       = "monitor_1",
    MONITOR_ONLY       = true,
    TOUCH_DEBOUNCE     = 0.16,   -- 160ms 大屏防抖，防止贴脸+网线双触发

    -- [Speakers / 扬声器黑白名单设置]
    -- SPEAKER_NAMES   = {}  : 留空则自动使用所有已连接的扬声器；填入如 {"speaker_0", "speaker_1"} 则只用指定扬声器
    -- IGNORE_SPEAKERS = {}  : 排除不想让播放器使用的扬声器，例如 {"speaker_2"}
    SPEAKER_NAMES      = {},
    IGNORE_SPEAKERS    = {},

    -- 放入无线/末影口袋电脑时，是否自动识别为遥控器（true = 自动切换，免改代码）
    AUTO_POCKET_REMOTE = true,

    -- 无线/末影调制解调器通讯频道（主机、音箱、遥控器必须一致，范围 0~65535）
    WIRELESS_CHANNEL   = 6688,

    -- 本地音乐文件夹路径（把转换好的 .dfpwm 文件放进这里）
    MUSIC_DIR          = "/music",

    -- 默认音量（0.0 ~ 3.0）
    DEFAULT_VOLUME     = 1.5,

    -- 音频块大小（字节，4096 约 0.68 秒，兼顾无线流畅度与切歌/频谱响应）
    CHUNK_SIZE         = 4096,

    -- [Lingua Peripherals 讲述者电台 DJ 报幕]
    -- 接上 linguaperipherals:narrator 后自动兼做扬声器 + 切歌语音报幕（屏幕右上角可一键开关）
    ENABLE_DJ_VOICE    = true,
    DJ_RADIUS          = 64,
    DJ_PREFIX_CN       = "接下来为您播放，",
    DJ_PREFIX_EN       = "Now playing, ",
    DJ_INTRO_WAIT      = 1.4,

    -- [云端歌单自动同步] 填你的 music_list.lua 直链（GitHub/Gitee 纯文本，仅几百字节！）
    -- 每次开机或点击「刷新/Scan」都会自动拉取最新歌单，音频走直链流式播放，0 字节不占电脑硬盘！
    -- [Hugging Face Storage Bucket Auto-Scan / Hugging Face 存储桶自动扫歌]
    -- Fill with your public bucket as "username/bucket_name" (e.g. "yourname/my-music")
    -- Auto-scans all .dfpwm tracks on boot/Scan and streams directly (0 bytes local storage).
    -- Leave as "" to use local /music folder or PLAYLIST_URL instead.
    HF_BUCKET          = "",

    PLAYLIST_URL       = "",
    PLAYLIST_FILE      = "/music_list.lua",

    -- 在线 .dfpwm 直链歌单（也可直接写在独立文件 music_list.lua 里）
    ONLINE_SONGS = {
        -- { name = "My Online Song", url = "https://example.com/song.dfpwm" },
    }
}

-- ============================================================
-- [2. Material You (Material Design 3) 莫奈动态色调调色板]
-- ============================================================
-- 颜色槽语义映射：
--   black     = Surface (画布底色)
--   gray      = Surface Container (卡片容器)
--   lightGray = Surface Container High (浮起胶囊 / 滑轨底槽)
--   brown     = On-Surface Variant (次级柔和文字)
--   white     = On-Surface (高对比柔和主文字)
--   lime      = Primary (莫奈主强调色 — 柔和粉彩，用于 FAB 播放键/进度条)
--   green     = On-Primary (主强调色上的深色文字)
--   blue      = Secondary Container (选中胶囊 / 导航激活底色)
--   cyan      = Tertiary (第三点缀色 — 用于频谱/波形/无线状态)
--   orange    = Tertiary Accent / Pause (柔和暖色强调)
--   yellow    = Highlight Text (当前播放曲目高亮)
--   red       = Error Container / Stop (柔和珊瑚红)
--   pink      = Peak / Soft Rose (频谱峰值柔粉)
--   purple    = Secondary Accent (循环模式 / 演示曲目)
--   magenta   = Soft Accent
--   lightBlue = Outline / Sync Pill
local THEMES = {
    {
        name = "Sage",
        cn   = "鼠尾草",
        palette = {
            [colors.black]     = 0x111411,
            [colors.gray]      = 0x1B201B,
            [colors.lightGray] = 0x262D26,
            [colors.brown]     = 0x8F9A8E,
            [colors.white]     = 0xE2E6DF,
            [colors.lime]      = 0xA6D3A0, -- Pastel Sage Primary
            [colors.green]     = 0x103814, -- Deep Forest On-Primary
            [colors.blue]      = 0x334B35, -- Secondary Container
            [colors.cyan]      = 0xA0CFD4, -- Soft Aqua Tertiary
            [colors.lightBlue] = 0x8AB4C4,
            [colors.yellow]    = 0xDCE8C4,
            [colors.orange]    = 0xE5C185,
            [colors.red]       = 0xE28E89, -- Soft Material Error
            [colors.pink]      = 0xF2B8B5,
            [colors.purple]    = 0xB8C7B4,
            [colors.magenta]   = 0xC6D8C2,
        }
    },
    {
        name = "Lavender",
        cn   = "薰衣草",
        palette = {
            [colors.black]     = 0x141218,
            [colors.gray]      = 0x1F1D26,
            [colors.lightGray] = 0x2B2834,
            [colors.brown]     = 0x9891A8,
            [colors.white]     = 0xE6E1E5,
            [colors.lime]      = 0xD0BCFF, -- Pastel Lavender Primary
            [colors.green]     = 0x381E72, -- Deep Violet On-Primary
            [colors.blue]      = 0x4A4458, -- Secondary Container
            [colors.cyan]      = 0xEFB8C8, -- Soft Rose Tertiary
            [colors.lightBlue] = 0xB6A6E8,
            [colors.yellow]    = 0xEADDFF,
            [colors.orange]    = 0xF2C099,
            [colors.red]       = 0xE48B92,
            [colors.pink]      = 0xFFD8E4,
            [colors.purple]    = 0xCCC2DC,
            [colors.magenta]   = 0xE8B4D4,
        }
    },
    {
        name = "Clay",
        cn   = "陶土暖",
        palette = {
            [colors.black]     = 0x181210,
            [colors.gray]      = 0x251D1A,
            [colors.lightGray] = 0x342925,
            [colors.brown]     = 0xA6938B,
            [colors.white]     = 0xF0E5DF,
            [colors.lime]      = 0xFFB599, -- Pastel Peach Primary
            [colors.green]     = 0x55200B, -- Deep Terracotta On-Primary
            [colors.blue]      = 0x5A3F36, -- Secondary Container
            [colors.cyan]      = 0xDEC48C, -- Warm Sand Tertiary
            [colors.lightBlue] = 0xD8A894,
            [colors.yellow]    = 0xFFDBCD,
            [colors.orange]    = 0xF4B183,
            [colors.red]       = 0xE58A85,
            [colors.pink]      = 0xF7C6B5,
            [colors.purple]    = 0xD9B9A8,
            [colors.magenta]   = 0xE6C6AE,
        }
    },
    {
        name = "Ocean",
        cn   = "晴空蓝",
        palette = {
            [colors.black]     = 0x0F1419,
            [colors.gray]      = 0x192028,
            [colors.lightGray] = 0x252F3A,
            [colors.brown]     = 0x8A99AA,
            [colors.white]     = 0xE1E8F0,
            [colors.lime]      = 0x9ECAFF, -- Pastel Sky Primary
            [colors.green]     = 0x003258, -- Deep Navy On-Primary
            [colors.blue]      = 0x34495E, -- Secondary Container
            [colors.cyan]      = 0x9CD6B5, -- Soft Mint Tertiary
            [colors.lightBlue] = 0x89BCE8,
            [colors.yellow]    = 0xD1E4FF,
            [colors.orange]    = 0xECC48E,
            [colors.red]       = 0xE58F8E,
            [colors.pink]      = 0xF5BFC4,
            [colors.purple]    = 0xB8C8DF,
            [colors.magenta]   = 0xC7D4EC,
        }
    }
}

-- ============================================================
-- [3. UTF-8 宽度计算与多语言工具]
-- ============================================================
local function tr(en, cn)
    if CONFIG.ENABLE_CN_UI and cn then return cn end
    return en
end

local function utf8Width(s)
    s = tostring(s or "")
    if not CONFIG.ENABLE_CN_UI then return #s end
    local w = 0
    local i = 1
    local cnW = CONFIG.CN_CHAR_WIDTH or 2
    while true do
        local b = s:byte(i)
        if not b then break end
        if b < 128 then
            w = w + 1
            i = i + 1
        elseif b < 224 then
            w = w + cnW
            i = i + 2
        elseif b < 240 then
            w = w + cnW
            i = i + 3
        else
            w = w + cnW
            i = i + 4
        end
    end
    return w
end

local function utf8Truncate(s, maxW)
    s = tostring(s or "")
    if not maxW or maxW <= 0 then return "" end
    if not CONFIG.ENABLE_CN_UI then
        if #s > maxW then
            return (maxW > 2) and (s:sub(1, maxW - 1) .. ".") or s:sub(1, maxW)
        end
        return s
    end
    if utf8Width(s) <= maxW then return s end
    local out = {}
    local w = 0
    local limit = (maxW > 2) and (maxW - 1) or maxW
    local i = 1
    local cnW = CONFIG.CN_CHAR_WIDTH or 2
    while true do
        local b = s:byte(i)
        if not b then break end
        local step = (b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4))
        local cw = (b < 128) and 1 or cnW
        if w + cw > limit then break end
        table.insert(out, s:sub(i, i + step - 1))
        w = w + cw
        i = i + step
    end
    if maxW > 2 then table.insert(out, ".") end
    return table.concat(out)
end

-- ============================================================
-- [4. 自动角色识别、外设扫描与状态管理]
-- ============================================================
local role = CONFIG.ROLE
if CONFIG.AUTO_POCKET_REMOTE and pocket ~= nil then
    role = "remote"
end

local speakers = {}
local speakerNames = {}
local narrators = {}
local flapDisplays = {}
local monitor = nil
local monitorName = nil
local wirelessModem = nil
local buffers = {}

local PLAY_MODES = { "ALL", "ONE", "RND" }
local PLAY_MODES_CN = { "列表", "单曲", "随机" }

local state = {
    running     = true,
    themeIdx    = 1,
    djEnabled   = CONFIG.ENABLE_DJ_VOICE,
    pocketTab   = "player", -- 窄屏/口袋机底部导航页："player" | "list"
    songs       = {},
    selectedIdx = 1,
    playingIdx  = 1,
    page        = 1,
    playing     = false,
    paused      = false,
    volume      = CONFIG.DEFAULT_VOLUME,
    modeIdx     = 1,
    status      = "Ready",
    nowTitle    = "-",
    cmdQueue    = nil,
    spectrum    = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
    peaks       = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
    wavePhase   = 0,
    termBtns    = {},
    monBtns     = {},
    lastTouch   = {},
    hostSynced  = false
}

local function applyPalette(target)
    if not target or not target.isColor or not target.isColor() then return end
    if not target.setPaletteColor then return end
    local pal = THEMES[state.themeIdx].palette
    for col, hex in pairs(pal) do
        pcall(target.setPaletteColor, col, hex)
    end
end

local function restorePalette(target)
    if not target or not target.isColor or not target.isColor() then return end
    if not target.setPaletteColor or not target.nativePaletteColor then return end
    local allCols = {
        colors.white, colors.orange, colors.magenta, colors.lightBlue,
        colors.yellow, colors.lime, colors.pink, colors.gray,
        colors.lightGray, colors.cyan, colors.purple, colors.blue,
        colors.brown, colors.green, colors.red, colors.black
    }
    for _, col in ipairs(allCols) do
        pcall(function()
            target.setPaletteColor(col, target.nativePaletteColor(col))
        end)
    end
end

local function applyAllPalettes()
    applyPalette(term.current())
    if monitor then applyPalette(monitor) end
end

local function toNameSet(list)
    local set, count = {}, 0
    if type(list) == "table" then
        for _, v in ipairs(list) do
            if type(v) == "string" and v ~= "" then
                set[v] = true
                count = count + 1
            end
        end
    end
    return set, count
end

local function scanPeripherals()
    speakers = {}
    speakerNames = {}
    narrators = {}
    flapDisplays = {}
    monitor = nil
    monitorName = nil
    wirelessModem = nil

    local allowSpk, allowSpkCount = toNameSet(CONFIG.SPEAKER_NAMES)
    local ignoreSpk = toNameSet(CONFIG.IGNORE_SPEAKERS)
    local function canUseSpeaker(name)
        if ignoreSpk[name] then return false end
        if allowSpkCount > 0 and not allowSpk[name] then return false end
        return true
    end

    local wantedMon = (type(CONFIG.MONITOR_NAME) == "string") and CONFIG.MONITOR_NAME:gsub("^%s+", ""):gsub("%s+$", "") or ""
    if wantedMon ~= "" and peripheral.isPresent(wantedMon) and peripheral.getType(wantedMon) == "monitor" then
        monitor = peripheral.wrap(wantedMon)
        if monitor then
            monitorName = wantedMon
        end
    end

    for _, name in ipairs(peripheral.getNames()) do
        local pType = peripheral.getType(name)
        local p = peripheral.wrap(name)
        if p then
            local isNarrator = (pType == "narrator" or pType == "creative_narrator" or pType == "linguaperipherals:narrator" or p.playVoice ~= nil or p.globalVoice ~= nil)
            local isSpeaker = ((peripheral.hasType and peripheral.hasType(name, "speaker")) or pType == "speaker" or type(p.playAudio) == "function")
            if isNarrator then
                table.insert(narrators, p)
            end
            if isSpeaker and canUseSpeaker(name) then
                table.insert(speakers, p)
                table.insert(speakerNames, name)
            elseif not isNarrator and (pType == "flap_display" or pType == "create:display_board") then
                table.insert(flapDisplays, p)
            elseif pType == "monitor" and not monitor and wantedMon == "" then
                monitor = p
                monitorName = name
            elseif pType == "modem" and p.isWireless and p.isWireless() then
                if not wirelessModem then
                    wirelessModem = p
                end
            end
        end
    end

    if wirelessModem then
        pcall(wirelessModem.open, CONFIG.WIRELESS_CHANNEL)
    end

    if monitor then
        pcall(function()
            monitor.setTextScale(1)
            local w, h = monitor.getSize()
            if w < 44 or h < 16 then
                monitor.setTextScale(0.5)
            end
        end)
    end

    buffers = {}
    applyAllPalettes()
end

scanPeripherals()

local function sendWireless(payload)
    if not wirelessModem then return end
    payload.ch = CONFIG.WIRELESS_CHANNEL
    pcall(wirelessModem.transmit, CONFIG.WIRELESS_CHANNEL, CONFIG.WIRELESS_CHANNEL, payload)
end

local function stopAllSpeakers()
    for _, sp in ipairs(speakers) do
        pcall(sp.stop)
    end
end

local function announceSongDJ(title)
    if role ~= "host" or not state.djEnabled or #narrators == 0 then return false end
    local clean = tostring(title or ""):gsub("%.dfpwm$", ""):gsub("_", " ")
    local prefix = CONFIG.ENABLE_CN_UI and (CONFIG.DJ_PREFIX_CN or "接下来为您播放，") or (CONFIG.DJ_PREFIX_EN or "Now playing, ")
    local text = prefix .. clean
    local spoken = false
    for _, n in ipairs(narrators) do
        if n.playVoice then
            local ok = pcall(n.playVoice, text, CONFIG.DJ_RADIUS or 64)
            if ok then spoken = true end
        elseif n.globalVoice then
            local ok = pcall(n.globalVoice, text)
            if ok then spoken = true end
        end
    end
    return spoken
end

local function updateFlapNowPlaying()
    if #flapDisplays == 0 then return end
    local modeTxt = (CONFIG.ENABLE_CN_UI and PLAY_MODES_CN or PLAY_MODES)[state.modeIdx] or "ALL"
    local l1 = state.playing
        and ((state.paused and tr("PAUSED", "已暂停") or tr("NOW PLAYING", "正在播放")) .. "  [" .. modeTxt .. "]")
        or tr("PIXEL MUSIC IDLE", "Pixel 音乐待机中")
    local l2 = state.playing and (state.nowTitle or "-") or tr("Ready to play", "等待点歌")
    for _, f in ipairs(flapDisplays) do
        pcall(function()
            if f.clear then f.clear() end
            if f.setLine then
                f.setLine(1, l1)
                f.setLine(2, l2)
            elseif f.write then
                if f.setCursorPos then f.setCursorPos(1, 1) end
                f.write(l1)
                if f.setCursorPos then f.setCursorPos(1, 2) end
                f.write(l2)
            end
        end)
    end
end

-- ============================================================
-- [5. 歌单管理与实时音频频谱]
-- ============================================================
local function loadSongs()
    state.songs = {}

    if not fs.exists(CONFIG.MUSIC_DIR) then
        pcall(fs.makeDir, CONFIG.MUSIC_DIR)
    end

    if fs.exists(CONFIG.MUSIC_DIR) and fs.isDir(CONFIG.MUSIC_DIR) then
        local files = fs.list(CONFIG.MUSIC_DIR)
        table.sort(files)
        for _, fname in ipairs(files) do
            if fname:lower():sub(-6) == ".dfpwm" then
                local displayName = fname:sub(1, -7)
                table.insert(state.songs, {
                    kind = "local",
                    name = displayName,
                    path = fs.combine(CONFIG.MUSIC_DIR, fname)
                })
            end
        end
    end

    -- 自动拉取 Hugging Face Storage Bucket 里的全部 .dfpwm 歌曲（支持中文/空格文件名自动编码）
    local function urlEncodePath(p)
        return (tostring(p or ""):gsub("([^%w%-_%.~/])", function(c)
            return string.format("%%%02X", c:byte())
        end))
    end

    if CONFIG.HF_BUCKET and CONFIG.HF_BUCKET ~= "" then
        local bucketSongs = nil
        if http and http.get and textutils and textutils.unserialiseJSON then
            local apiBase = "https://huggingface.co/api/buckets/" .. CONFIG.HF_BUCKET .. "/tree"
            local okB, res = pcall(http.get, apiBase .. "?recursive=true")
            if (not okB) or (not res) then
                okB, res = pcall(http.get, apiBase)
            end
            if okB and res then
                local body = res.readAll()
                res.close()
                local okJ, parsed = pcall(textutils.unserialiseJSON, body)
                if okJ and type(parsed) == "table" then
                    bucketSongs = {}
                    for _, entry in ipairs(parsed) do
                        local p = type(entry) == "table" and (entry.path or entry.name) or nil
                        if type(p) == "string" and p:lower():sub(-6) == ".dfpwm" then
                            local disp = p:match("([^/]+)$") or p
                            disp = disp:sub(1, -7)
                            table.insert(bucketSongs, {
                                name = disp,
                                url  = "https://huggingface.co/buckets/" .. CONFIG.HF_BUCKET .. "/resolve/" .. urlEncodePath(p)
                            })
                        end
                    end
                    table.sort(bucketSongs, function(a, b) return a.name:lower() < b.name:lower() end)
                    if #bucketSongs > 0 and textutils.serialise then
                        local cf = fs.open("/hf_cache.cfg", "wb")
                        if cf then cf.write(textutils.serialise(bucketSongs)) cf.close() end
                    end
                end
            end
        end
        if not bucketSongs and fs.exists("/hf_cache.cfg") and textutils and textutils.unserialise then
            local cf = fs.open("/hf_cache.cfg", "rb")
            if cf then
                local raw = cf.readAll()
                cf.close()
                local okC, cached = pcall(textutils.unserialise, raw)
                if okC and type(cached) == "table" then bucketSongs = cached end
            end
        end
        if bucketSongs then
            for _, item in ipairs(bucketSongs) do
                table.insert(state.songs, { kind = "url", name = item.name, url = item.url })
            end
        end
    end

    -- 自动拉取云端纯文本歌单 (music_list.lua)，并缓存到本地
    if CONFIG.PLAYLIST_URL and CONFIG.PLAYLIST_URL ~= "" and http and http.get then
        local okH, res = pcall(http.get, CONFIG.PLAYLIST_URL)
        if okH and res then
            local body = res.readAll()
            res.close()
            if body and #body > 4 then
                local f = fs.open(CONFIG.PLAYLIST_FILE or "/music_list.lua", "wb")
                if f then f.write(body) f.close() end
            end
        end
    end

    local plPath = CONFIG.PLAYLIST_FILE or "/music_list.lua"
    if fs.exists(plPath) then
        local fn = loadfile(plPath, "t", {})
        if fn then
            local okP, list = pcall(fn)
            if okP and type(list) == "table" then
                for _, item in ipairs(list) do
                    if type(item) == "table" and item.name and item.url and item.url ~= "" then
                        table.insert(state.songs, {
                            kind = "url",
                            name = item.name,
                            url  = item.url
                        })
                    end
                end
            end
        end
    end

    for _, item in ipairs(CONFIG.ONLINE_SONGS) do
        if item.name and item.url then
            table.insert(state.songs, {
                kind = "url",
                name = item.name,
                url  = item.url
            })
        end
    end

    table.insert(state.songs, {
        kind = "demo",
        name = "Synth Chime"
    })

    if state.selectedIdx > #state.songs then state.selectedIdx = 1 end
    if state.playingIdx > #state.songs then state.playingIdx = 1 end
end

if role == "host" then
    loadSongs()
end

local function clearSpectrum()
    for i = 1, #state.spectrum do
        state.spectrum[i] = 0
        state.peaks[i] = 0
    end
end

local function updateSpectrumFromPCM(buffer)
    local n = #buffer
    local bars = #state.spectrum
    if n < bars then return end
    state.wavePhase = state.wavePhase + 1
    local seg = math.floor(n / bars)
    for b = 1, bars do
        local startI = (b - 1) * seg + 1
        local endI = math.min(n, startI + seg - 1)
        local step = math.max(1, math.floor((endI - startI) / 64))
        local sum = 0
        local cnt = 0
        for i = startI, endI, step do
            sum = sum + math.abs(buffer[i] or 0)
            cnt = cnt + 1
        end
        local avg = cnt > 0 and (sum / cnt) or 0
        local level = math.min(1, avg / 70)
        state.spectrum[b] = state.spectrum[b] * 0.30 + level * 0.70
        if state.spectrum[b] >= state.peaks[b] then
            state.peaks[b] = state.spectrum[b]
        else
            state.peaks[b] = math.max(state.spectrum[b], state.peaks[b] - 0.10)
        end
    end
end

-- ============================================================
-- [6. Material You (Pixel Android) 双缓冲渲染引擎]
-- ============================================================
local function getBuffer(key, target)
    local parent = (key == "term") and term.current() or target
    local w, h = parent.getSize()
    local b = buffers[key]
    if not b or b.target ~= parent or b.w ~= w or b.h ~= h then
        local win = window.create(parent, 1, 1, w, h, false)
        b = { target = parent, win = win, w = w, h = h }
        buffers[key] = b
    end
    return b.win, w, h
end

local function fillRect(win, x, y, w, h, bg)
    if w <= 0 or h <= 0 then return end
    win.setBackgroundColor(bg)
    local blank = string.rep(" ", w)
    for row = y, y + h - 1 do
        win.setCursorPos(x, row)
        win.write(blank)
    end
end

local function drawText(win, x, y, txt, fg, bg, maxW)
    if maxW and maxW <= 0 then return end
    win.setCursorPos(x, y)
    if bg then win.setBackgroundColor(bg) end
    if fg then win.setTextColor(fg) end
    local s = maxW and utf8Truncate(txt, maxW) or tostring(txt or "")
    win.write(s)
end

-- Material 3 胶囊按钮（支持 1 行胶囊或 3 行大号 FAB）
local function drawPill(win, btnList, id, x, y, w, label, bg, fg, h)
    h = h or 1
    if w <= 0 or h <= 0 then return end
    fillRect(win, x, y, w, h, bg)
    local textY = y + math.floor((h - 1) / 2)
    local clipped = utf8Truncate(label, w)
    local visW = utf8Width(clipped)
    local lp = math.floor(math.max(0, w - visW) / 2)
    win.setCursorPos(x + lp, textY)
    win.setBackgroundColor(bg)
    win.setTextColor(fg)
    win.write(clipped)
    if btnList and id then
        table.insert(btnList, { id = id, x1 = x, y1 = y, x2 = x + w - 1, y2 = y + h - 1 })
    end
end

-- Material You 柔和莫奈渐变 EQ 频谱（无刺眼纯彩虹，柔和色调统一）
local function drawMaterialWave(win, x, y, w, h, bgCol)
    if h <= 0 or w <= 0 then return end
    bgCol = bgCol or colors.gray
    fillRect(win, x, y, w, h, bgCol)

    local totalBars = #state.spectrum
    local barCount = math.min(totalBars, math.max(4, math.floor(w / 2)))
    local stepW = math.max(1, math.floor(w / barCount))
    local drawW = (stepW >= 2) and (stepW - 1) or 1
    local startX = x + math.floor((w - (barCount * stepW - (stepW >= 2 and 1 or 0))) / 2)

    for b = 1, barCount do
        local srcIdx = math.min(totalBars, math.floor((b - 1) * totalBars / barCount) + 1)
        local level = state.spectrum[srcIdx] or 0
        local peak  = state.peaks[srcIdx] or 0
        local bx = startX + (b - 1) * stepW

        -- 静音时呈现 Material 3 柔和底线
        drawText(win, bx, y + h - 1, string.rep("\140", drawW), colors.lightGray, bgCol)

        local fillH = math.floor(level * h + 0.4)
        local peakRow = math.min(h, math.max(0, math.floor(peak * h + 0.5)))

        for r = 1, fillH do
            local py = y + h - r
            local ratio = r / h
            local col = colors.blue
            if ratio > 0.72 then
                col = colors.lime     -- 莫奈主强调粉彩
            elseif ratio > 0.35 then
                col = colors.cyan     -- 莫奈第三点缀色
            end
            fillRect(win, bx, py, drawW, 1, col)
        end

        if peakRow > fillH and peakRow >= 1 and peak > 0.08 then
            local py = y + h - peakRow
            drawText(win, bx, py, string.rep("\140", drawW), colors.pink, bgCol)
        end
    end
end

-- Material 3 波浪/莫奈音轨音量滑块（支持直接点击滑轨任意位置调音量！）
local function drawMaterialVolume(win, btnList, x, y, w, bgCol)
    if w < 12 then return end
    drawPill(win, btnList, "vol_dn", x, y, 3, "-", colors.lightGray, colors.white)
    drawPill(win, btnList, "vol_up", x + w - 3, y, 3, "+", colors.lightGray, colors.white)

    local volTxt = string.format("%d%%", math.floor(state.volume / 3.0 * 100 + 0.5))
    local trackX = x + 4
    local trackW = w - 8 - #volTxt - 1
    if trackW >= 4 then
        local filled = math.floor((state.volume / 3.0) * trackW + 0.5)
        for i = 1, trackW do
            local cx = trackX + i - 1
            if i == filled and filled > 0 then
                -- Material 3 滑块圆点手柄
                drawText(win, cx, y, "\7", colors.white, bgCol)
            elseif i < filled then
                drawText(win, cx, y, "\140", colors.lime, bgCol)
            else
                drawText(win, cx, y, "\140", colors.lightGray, bgCol)
            end
        end
        drawText(win, trackX + trackW + 1, y, volTxt, colors.brown, bgCol)
    else
        drawText(win, x + 4, y, volTxt, colors.lime, bgCol)
    end
end

local function getModeLabel()
    if CONFIG.ENABLE_CN_UI then
        return PLAY_MODES_CN[state.modeIdx] or "列表"
    end
    return PLAY_MODES[state.modeIdx] or "ALL"
end

local function getSongChip(song)
    if not song then return "---", colors.lightGray, colors.brown end
    if song.kind == "url"  then return tr("WEB", "网"), colors.blue, colors.cyan end
    if song.kind == "demo" then return tr("DMO", "测"), colors.lightGray, colors.yellow end
    return tr("LOC", "本"), colors.lightGray, colors.lime
end

local function getStatusText()
    if state.playing then
        return state.paused and tr("Paused", "已暂停") or tr("Playing", "正在播放")
    end
    if state.status == "Stopped" then return tr("Stopped", "已停止") end
    if state.status == "Rescanned" then return tr("Synced", "已刷新") end
    return tr("Ready", "待机就绪")
end

local function renderHostOrRemote(win, w, h, btnList)
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    local isRemote = (role == "remote")
    local curSong = state.songs[state.playingIdx]
    local curName = state.playing and (curSong and curSong.name or state.nowTitle) or getStatusText()
    local isPlayingNow = (state.playing and not state.paused)
    local modeLbl = getModeLabel()
    local themeObj = THEMES[state.themeIdx]

    -- ========================================================
    -- A. 宽屏 Material You 平板分栏布局 (w >= 48 且 h >= 15)
    -- ========================================================
    if w >= 48 and h >= 15 then
        -- 1. Android 极简顶栏（无厚重蓝条，融入画布 + 莫奈胶囊）
        fillRect(win, 1, 1, w, 1, colors.black)
        drawText(win, 2, 1, "\14", colors.lime, colors.black)
        drawText(win, 4, 1, tr("Pixel Music", "Pixel 音乐"), colors.white, colors.black)

        -- 右上角 Material 胶囊群：无线状态 / 莫奈色盘 / 语言 / 刷新
        local scanW = 6
        drawPill(win, btnList, "scan", w - scanW, 1, scanW, isRemote and tr("Sync", "同步") or tr("Scan", "刷新"), colors.lightGray, colors.white)
        local rx = w - scanW - 1

        local langW = 4
        drawPill(win, btnList, "lang", rx - langW, 1, langW, CONFIG.ENABLE_CN_UI and "中" or "EN", colors.lightGray, colors.cyan)
        rx = rx - langW - 1

        local tLbl = CONFIG.ENABLE_CN_UI and themeObj.cn or themeObj.name
        local tW = math.max(6, utf8Width(tLbl) + 2)
        drawPill(win, btnList, "theme", rx - tW, 1, tW, tLbl, colors.blue, colors.yellow)
        rx = rx - tW - 1

        if (not isRemote) and #narrators > 0 then
            local djLbl = state.djEnabled and tr("DJ:ON", "DJ:开") or tr("DJ:OF", "DJ:关")
            local djW = utf8Width(djLbl) + 2
            if rx - djW > 18 then
                drawPill(win, btnList, "toggle_dj", rx - djW, 1, djW, djLbl,
                    state.djEnabled and colors.purple or colors.gray,
                    state.djEnabled and colors.white or colors.brown)
                rx = rx - djW - 1
            end
        end

        local netTxt = isRemote and (state.hostSynced and tr("LINKED", "已连") or tr("WAIT", "等待"))
            or (wirelessModem and (tr("WL:", "无线:") .. #speakers) or (tr("SPK:", "音箱:") .. #speakers))
        local netW = utf8Width(netTxt) + 2
        if rx - netW > 18 then
            drawPill(win, nil, nil, rx - netW, 1, netW, netTxt,
                (isRemote and not state.hostSynced) and colors.red or colors.gray,
                (isRemote and not state.hostSynced) and colors.green or colors.lime)
        end

        -- 2. 主双栏卡片区（左：Pixel 媒体卡片，右：播放列表卡片）
        local topY = 3
        local bodyH = h - 3
        local leftX = 2
        local leftW = math.floor((w - 3) * 0.48)
        local rightX = leftX + leftW + 1
        local rightW = w - rightX

        -- ----- 左卡：Pixel 媒体控制卡 (Media Control Card) -----
        fillRect(win, leftX, topY, leftW, bodyH, colors.gray)

        -- 顶部状态小胶囊 + 模式胶囊
        local stLbl = isPlayingNow and tr(" \7 PLAYING ", " \7 播放中 ")
            or (state.paused and tr(" \7 PAUSED ", " \7 已暂停 ") or tr(" \7 IDLE ", " \7 待机中 "))
        local stBg = isPlayingNow and colors.blue or colors.lightGray
        local stFg = isPlayingNow and colors.lime or colors.brown
        drawPill(win, nil, nil, leftX + 1, topY + 1, utf8Width(stLbl), stLbl, stBg, stFg)
        drawPill(win, btnList, "mode", leftX + leftW - 7, topY + 1, 6, modeLbl, colors.lightGray, colors.yellow)

        -- 曲目标题 + 曲目序号
        drawText(win, leftX + 2, topY + 3, curName,
            state.playing and colors.white or colors.brown, colors.gray, leftW - 4)
        local subMeta = (#state.songs > 0)
            and string.format("%s %d / %d", tr("Track", "曲目"), state.playingIdx, #state.songs)
            or tr("No tracks", "暂无曲目")
        drawText(win, leftX + 2, topY + 4, subMeta, colors.brown, colors.gray, leftW - 4)

        -- 中央：柔和莫奈 EQ 波形区（高度自适应）
        local waveY = topY + 6
        local waveH = math.max(2, bodyH - 11)
        if waveY + waveH <= topY + bodyH - 5 then
            if isRemote then
                fillRect(win, leftX + 2, waveY, leftW - 4, waveH, colors.black)
                local msg = state.hostSynced and tr("Pixel Wireless Remote", "无线遥控已连接") or tr("Searching Host...", "正在搜索主机...")
                drawText(win, leftX + 2 + math.floor(math.max(0, leftW - 4 - utf8Width(msg)) / 2),
                    waveY + math.floor(waveH / 2), msg, colors.cyan, colors.black, leftW - 4)
            else
                drawMaterialWave(win, leftX + 2, waveY, leftW - 4, waveH, colors.black)
            end
        end

        -- 底部：Material 3 音量滑块 + 大号莫奈主色 Play/Pause FAB 按钮群
        local volY = topY + bodyH - 4
        drawMaterialVolume(win, btnList, leftX + 1, volY, leftW - 2, colors.gray)

        local fabY = topY + bodyH - 2
        local fabW = 7
        local sideW = 3
        local totalCtlW = sideW + 1 + fabW + 1 + sideW + 1 + 4
        local cx = leftX + math.floor(math.max(0, leftW - totalCtlW) / 2)
        drawPill(win, btnList, "prev",   cx,      fabY, sideW, "|<", colors.lightGray, colors.white)
        drawPill(win, btnList, "toggle", cx + 4,  fabY, fabW,  isPlayingNow and "||" or "\16",
            isPlayingNow and colors.orange or colors.lime, colors.green)
        drawPill(win, btnList, "next",   cx + 12, fabY, sideW, ">|", colors.lightGray, colors.white)
        drawPill(win, btnList, "stop",   cx + 16, fabY, 4,     tr("STP", "停"), colors.lightGray, colors.red)

        -- ----- 右卡：Material 3 播放列表容器 -----
        fillRect(win, rightX, topY, rightW, bodyH, colors.gray)
        drawText(win, rightX + 2, topY + 1, tr("Up Next", "播放列表"), colors.white, colors.gray)
        local cntStr = tostring(#state.songs)
        drawText(win, rightX + rightW - #cntStr - 2, topY + 1, cntStr, colors.brown, colors.gray)
        drawText(win, rightX + 1, topY + 2, string.rep("\140", rightW - 2), colors.lightGray, colors.gray)

        local listStartY = topY + 3
        local listRows = math.max(3, bodyH - 5)
        local totalPages = math.max(1, math.ceil(math.max(1, #state.songs) / listRows))
        if state.page > totalPages then state.page = totalPages end
        if state.page < 1 then state.page = 1 end

        if #state.songs == 0 then
            drawText(win, rightX + 2, listStartY + 1,
                isRemote and tr("Waiting Host...", "等待同步歌单...") or tr("Put .dfpwm in /music", "请将 .dfpwm 放入 /music"),
                colors.brown, colors.gray, rightW - 4)
        else
            local sIdx = (state.page - 1) * listRows + 1
            local eIdx = math.min(#state.songs, sIdx + listRows - 1)
            for i = sIdx, eIdx do
                local song = state.songs[i]
                local rowY = listStartY + (i - sIdx)
                local isSel = (i == state.selectedIdx)
                local isPlay = (state.playing and i == state.playingIdx)
                local rowBg = isSel and colors.blue or colors.gray
                local cTxt, cBg, cFg = getSongChip(song)

                fillRect(win, rightX + 1, rowY, rightW - 2, 1, rowBg)
                drawText(win, rightX + 2, rowY, isPlay and "\16" or "\7",
                    isPlay and colors.lime or colors.lightGray, rowBg)
                drawText(win, rightX + 4, rowY, song.name,
                    isPlay and colors.lime or (isSel and colors.yellow or colors.white),
                    rowBg, rightW - 9)
                drawText(win, rightX + rightW - utf8Width(cTxt) - 2, rowY, cTxt, cFg, isSel and colors.blue or cBg)

                table.insert(btnList, { id = "song_" .. i, x1 = rightX + 1, y1 = rowY, x2 = rightX + rightW - 2, y2 = rowY })
            end
        end

        -- 右下极简分页胶囊
        local navY = topY + bodyH - 1
        drawPill(win, btnList, "prev_p", rightX + 1, navY, 4, "\17",
            state.page > 1 and colors.lightGray or colors.gray,
            state.page > 1 and colors.white or colors.brown)
        local pStr = string.format("%d / %d", state.page, totalPages)
        drawText(win, rightX + math.floor((rightW - #pStr) / 2), navY, pStr, colors.brown, colors.gray)
        drawPill(win, btnList, "next_p", rightX + rightW - 5, navY, 4, "\16",
            state.page < totalPages and colors.lightGray or colors.gray,
            state.page < totalPages and colors.white or colors.brown)

        -- 底部极简提示条
        local hint = tr("Space:Play  Left/Right:Track  T:Theme  Q:Quit", "空格:播放/暂停  左右:切歌  T:莫奈换色  Q:退出")
        drawText(win, math.max(2, math.floor((w - utf8Width(hint)) / 2) + 1), h, hint, colors.brown, colors.black, w - 2)
        return
    end

    -- ========================================================
    -- B. 窄屏 / Pixel 口袋电脑手机风格布局 (26x20 完美适配)
    -- ========================================================
    -- Android 状态栏（第 1 行）
    fillRect(win, 1, 1, w, 1, colors.black)
    drawText(win, 2, 1, "\14", colors.lime, colors.black)
    drawText(win, 4, 1, tr("Pixel Music", "Pixel 音乐"), colors.white, colors.black, w - 11)
    local tName = CONFIG.ENABLE_CN_UI and themeObj.cn or themeObj.name
    drawPill(win, btnList, "theme", w - 6, 1, 6, tName, colors.blue, colors.yellow)

    if state.pocketTab == "player" then
        -- ----- 手机页 1：Pixel 正在播放主卡片 -----
        -- 大号莫奈专辑封面 / 波形卡片（第 3..9 行）
        local artH = math.max(5, h - 13)
        fillRect(win, 2, 3, w - 2, artH, colors.gray)

        if not isRemote then
            drawMaterialWave(win, 3, 4, w - 4, artH - 2, colors.black)
        else
            -- 遥控器专属 Pixel 风格唱片封面视觉块
            fillRect(win, 3, 4, w - 4, artH - 2, colors.blue)
            local midY = 4 + math.floor((artH - 3) / 2)
            local badge = state.hostSynced and (isPlayingNow and "\14  PLAYING  \14" or "\14  PIXEL AUDIO") or "SEARCHING HOST..."
            drawText(win, 3 + math.floor(math.max(0, (w - 4) - #badge) / 2), midY, badge,
                state.hostSynced and colors.lime or colors.orange, colors.blue, w - 4)
        end

        -- 歌曲标题 + 状态副标题
        local infoY = 3 + artH + 1
        drawText(win, 2, infoY, curName, colors.white, colors.black, w - 2)
        local subStr = string.format("%s  %s:%d/%d", getStatusText(), tr("Trk", "曲"), state.playingIdx, #state.songs)
        drawText(win, 2, infoY + 1, subStr, colors.brown, colors.black, w - 2)

        -- Material 3 音量滑块
        local volY = infoY + 3
        drawMaterialVolume(win, btnList, 2, volY, w - 2, colors.black)

        -- 标志性大号 Material You 播放 FAB（3 行高粉彩主按钮！）
        local fabY = h - 5
        local fabW = 8
        local cx = math.floor((w - (3 + 1 + fabW + 1 + 3)) / 2) + 1
        drawPill(win, btnList, "prev",   cx,      fabY + 1, 3, "|<", colors.gray, colors.white)
        drawPill(win, btnList, "toggle", cx + 4,  fabY,     fabW, isPlayingNow and "||" or "\16",
            isPlayingNow and colors.orange or colors.lime, colors.green, 3)
        drawPill(win, btnList, "next",   cx + 13, fabY + 1, 3, ">|", colors.gray, colors.white)

        -- 左右辅助胶囊（循环模式 / 停止）
        drawPill(win, btnList, "mode", 2,     fabY + 1, 4, modeLbl, colors.gray, colors.yellow)
        drawPill(win, btnList, "stop", w - 4, fabY + 1, 4, tr("STP", "停"), colors.gray, colors.red)
    else
        -- ----- 手机页 2：Material 3 播放列表页 -----
        local listTop = 3
        local listRows = math.max(4, h - 7)
        local totalPages = math.max(1, math.ceil(math.max(1, #state.songs) / listRows))
        if state.page > totalPages then state.page = totalPages end
        if state.page < 1 then state.page = 1 end

        fillRect(win, 2, listTop, w - 2, listRows, colors.gray)
        if #state.songs == 0 then
            drawText(win, 3, listTop + 1, isRemote and tr("Tap Sync below", "点击下方同步歌单") or tr("No .dfpwm files", "暂无音乐文件"), colors.brown, colors.gray, w - 4)
        else
            local sIdx = (state.page - 1) * listRows + 1
            local eIdx = math.min(#state.songs, sIdx + listRows - 1)
            for i = sIdx, eIdx do
                local rowY = listTop + (i - sIdx)
                local isSel = (i == state.selectedIdx)
                local isPlay = (state.playing and i == state.playingIdx)
                local rowBg = isSel and colors.blue or colors.gray
                fillRect(win, 2, rowY, w - 2, 1, rowBg)
                drawText(win, 3, rowY, isPlay and "\16" or "\7", isPlay and colors.lime or colors.lightGray, rowBg)
                drawText(win, 5, rowY, state.songs[i].name,
                    isPlay and colors.lime or (isSel and colors.yellow or colors.white), rowBg, w - 6)
                table.insert(btnList, { id = "song_" .. i, x1 = 2, y1 = rowY, x2 = w - 1, y2 = rowY })
            end
        end

        local navY = listTop + listRows
        drawPill(win, btnList, "prev_p", 2,     navY, 4, "\17", colors.lightGray, colors.white)
        local pStr = string.format("%d/%d", state.page, totalPages)
        drawText(win, math.floor((w - #pStr) / 2) + 1, navY, pStr, colors.brown, colors.black)
        drawPill(win, btnList, "next_p", w - 4, navY, 4, "\16", colors.lightGray, colors.white)
    end

    -- Android Material 3 底部胶囊导航栏（最后 2 行）
    fillRect(win, 1, h - 1, w, 2, colors.gray)
    local nw1 = math.floor(w * 0.36)
    local nw2 = math.floor(w * 0.36)
    local nw3 = w - nw1 - nw2
    local pAct = (state.pocketTab == "player")
    drawPill(win, btnList, "ptab_player", 1,            h, nw1, tr("Player", "播放"),
        pAct and colors.blue or colors.gray, pAct and colors.lime or colors.brown)
    drawPill(win, btnList, "ptab_list",   1 + nw1,      h, nw2, tr("Queue", "歌单"),
        (not pAct) and colors.blue or colors.gray, (not pAct) and colors.lime or colors.brown)
    drawPill(win, btnList, "scan",        1 + nw1 + nw2, h, nw3, isRemote and tr("Sync", "同步") or tr("Scan", "刷新"),
        colors.lightGray, colors.cyan)
end

-- [远程无线音箱：Nest Hub 极简莫奈大屏模式]
local function renderReceiver(win, w, h, btnList)
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    local themeObj = THEMES[state.themeIdx]
    fillRect(win, 1, 1, w, 1, colors.black)
    drawText(win, 2, 1, "\14 " .. tr("Pixel Speaker", "Pixel 无线音箱"), colors.white, colors.black, w - 16)
    local tLbl = CONFIG.ENABLE_CN_UI and themeObj.cn or themeObj.name
    drawPill(win, btnList, "theme", w - 13, 1, 6, tLbl, colors.blue, colors.yellow)
    drawPill(win, btnList, "scan",  w - 6,  1, 6, tr("Scan", "刷新"), colors.lightGray, colors.white)

    local padX = (w >= 36) and 2 or 1
    local cardW = w - (padX - 1) * 2

    -- 曲目与信号状态卡
    fillRect(win, padX, 3, cardW, 3, colors.gray)
    drawText(win, padX + 2, 4, tostring(state.nowTitle), colors.yellow, colors.gray, cardW - 14)
    local sigTxt = wirelessModem and ("CH:" .. CONFIG.WIRELESS_CHANNEL) or tr("NO MODEM", "无无线猫")
    drawPill(win, nil, nil, padX + cardW - utf8Width(sigTxt) - 3, 4, utf8Width(sigTxt) + 2, sigTxt,
        wirelessModem and colors.blue or colors.red,
        wirelessModem and colors.lime or colors.green)

    -- 全宽莫奈 EQ 频谱画布
    local specY = 7
    local specH = math.max(4, h - 10)
    fillRect(win, padX, specY, cardW, specH, colors.gray)
    drawMaterialWave(win, padX + 1, specY + 1, cardW - 2, specH - 2, colors.black)

    -- 底部音量滑块
    drawMaterialVolume(win, btnList, padX, h - 1, cardW, colors.black)
end

local function renderTo(key, target, renderFn)
    if not target then return end
    pcall(function()
        local win, w, h = getBuffer(key, target)
        win.setVisible(false)
        local btns = {}
        renderFn(win, w, h, btns)
        win.setVisible(true)
        if key == "term" then
            state.termBtns = btns
        else
            state.monBtns = btns
        end
    end)
end

local function drawTermStandby()
    state.termBtns = {}
    pcall(function()
        term.setBackgroundColor(colors.black)
        term.setTextColor(colors.lime)
        term.clear()
        term.setCursorPos(2, 2)
        term.write("Pixel Music  [Monitor Only]")
        term.setTextColor(colors.cyan)
        term.setCursorPos(2, 4)
        term.write("Monitor : " .. tostring(monitorName or "none"))
        term.setTextColor(colors.lightBlue)
        term.setCursorPos(2, 5)
        local spkList = (#speakerNames > 0) and table.concat(speakerNames, ", ") or "none"
        term.write("Speakers: " .. #speakers .. " (" .. utf8Truncate(spkList, 28) .. ")")
        term.setTextColor(colors.white)
        term.setCursorPos(2, 6)
        local song = state.songs[state.playingIdx]
        local title = song and song.name or "Idle"
        term.write("Track   : " .. utf8Truncate(title, 36))
        term.setTextColor(colors.brown)
        term.setCursorPos(2, 8)
        term.write("Keys: [Q] Quit  [T] Theme  [L] Lang")
    end)
end

local function drawUI()
    local fn = (role == "receiver") and renderReceiver or renderHostOrRemote
    if monitor and CONFIG.MONITOR_ONLY then
        renderTo("monitor", monitor, fn)
        drawTermStandby()
    else
        renderTo("term", term, fn)
        if monitor then
            renderTo("monitor", monitor, fn)
        end
    end
end

-- ============================================================
-- [7. 主机状态广播 & 音频播放引擎（与旧版协议 100% 兼容）]
-- ============================================================
local function broadcastState(includeSongs)
    if role ~= "host" or not wirelessModem then return end
    local curSong = state.songs[state.playingIdx]
    local pkt = {
        kind        = "state",
        playing     = state.playing,
        paused      = state.paused,
        playingIdx  = state.playingIdx,
        selectedIdx = state.selectedIdx,
        volume      = state.volume,
        modeIdx     = state.modeIdx,
        status      = state.status,
        nowTitle    = curSong and curSong.name or "-"
    }
    if includeSongs then
        local names = {}
        for i, s in ipairs(state.songs) do
            names[i] = { name = s.name, kind = s.kind }
        end
        pkt.songs = names
    end
    sendWireless(pkt)
end

local function playBufferOnSpeakers(buffer)
    updateSpectrumFromPCM(buffer)
    drawUI()

    if #speakers == 0 then
        local dur = math.max(0.05, #buffer / 48000)
        local t = os.startTimer(dur)
        while true do
            local ev, p1 = os.pullEvent()
            if ev == "timer" and p1 == t then
                return true
            elseif ev == "jukebox_ctrl" then
                if not state.running or not state.playing or state.paused or state.cmdQueue then
                    return false
                end
            end
        end
    end

    local pending = {}
    for _, sp in ipairs(speakers) do
        local name = peripheral.getName(sp)
        local ok, accepted = pcall(sp.playAudio, buffer, state.volume)
        if ok and not accepted then
            pending[name] = sp
        end
    end

    local retryTimer = next(pending) ~= nil and os.startTimer(0.5) or nil
    while next(pending) ~= nil do
        local ev, p1 = os.pullEvent()
        if ev == "speaker_audio_empty" and pending[p1] then
            local ok, accepted = pcall(pending[p1].playAudio, buffer, state.volume)
            if not ok or accepted then
                pending[p1] = nil
            end
        elseif ev == "timer" and p1 == retryTimer then
            for name, sp in pairs(pending) do
                local ok, accepted = pcall(sp.playAudio, buffer, state.volume)
                if not ok or accepted then
                    pending[name] = nil
                end
            end
            if next(pending) ~= nil then
                retryTimer = os.startTimer(0.5)
            end
        elseif ev == "jukebox_ctrl" then
            if not state.running or not state.playing or state.paused or state.cmdQueue then
                return false
            end
        end
    end
    return true
end

local function waitIfPaused()
    while state.running and state.playing and state.paused and not state.cmdQueue do
        os.pullEvent("jukebox_ctrl")
    end
    return state.running and state.playing and not state.cmdQueue
end

local function playDemoChime()
    local notes = { 261.63, 329.63, 392.00, 523.25, 392.00, 329.63, 440.00, 523.25 }
    local encoder = wirelessModem and dfpwm.make_encoder() or nil
    local sr = 48000
    local samplesPerNote = 18000

    for idx, freq in ipairs(notes) do
        if not waitIfPaused() then return false end
        local pcm = {}
        for i = 1, samplesPerNote do
            local t = i / sr
            local env = math.min(1, i / 800) * math.max(0, 1 - i / samplesPerNote)
            pcm[i] = math.floor(math.sin(2 * math.pi * freq * t) * 90 * env)
        end
        if encoder then
            sendWireless({
                kind  = "audio",
                data  = encoder(pcm),
                reset = (idx == 1),
                title = "Synth Chime"
            })
        end
        if not playBufferOnSpeakers(pcm) then
            if not waitIfPaused() then return false end
        end
    end
    return true
end

local function playDfpwmSong(song)
    local handle = nil
    if song.kind == "local" then
        handle = fs.open(song.path, "rb")
        if not handle then
            state.status = "File open error"
            drawUI()
            return false
        end
    elseif song.kind == "url" then
        state.status = "Connecting..."
        drawUI()
        if not http then
            state.status = "HTTP disabled"
            drawUI()
            return false
        end
        handle = http.get(song.url, nil, true)
        if not handle then
            state.status = "URL fetch failed"
            drawUI()
            return false
        end
    end

    local decoder = dfpwm.make_decoder()
    local isFirst = true
    local finishedNormally = true

    while state.running and state.playing and not state.cmdQueue do
        if not waitIfPaused() then
            finishedNormally = false
            break
        end
        local chunk = handle.read(CONFIG.CHUNK_SIZE)
        if not chunk or #chunk == 0 then break end

        if wirelessModem then
            sendWireless({
                kind  = "audio",
                data  = chunk,
                reset = isFirst,
                title = song.name
            })
        end
        isFirst = false

        local buffer = decoder(chunk)
        local ok = playBufferOnSpeakers(buffer)
        if not ok then
            if not waitIfPaused() then
                finishedNormally = false
                break
            end
        end
    end

    pcall(handle.close)
    return finishedNormally
end

local function pickNextSongIdx()
    if #state.songs == 0 then return 1 end
    local mode = PLAY_MODES[state.modeIdx]
    if mode == "ONE" then
        return state.playingIdx
    elseif mode == "RND" and #state.songs > 1 then
        local nxt = state.playingIdx
        while nxt == state.playingIdx do
            nxt = math.random(1, #state.songs)
        end
        return nxt
    else
        return (state.playingIdx % #state.songs) + 1
    end
end

local function hostAudioLoop()
    while state.running do
        if state.cmdQueue then
            local cmd = state.cmdQueue
            state.cmdQueue = nil

            if cmd.action == "play" then
                if #state.songs > 0 then
                    if state.playing then
                        stopAllSpeakers()
                        sendWireless({ kind = "stop" })
                        sleep(0.05)
                    end
                    state.playingIdx = math.max(1, math.min(#state.songs, cmd.idx or state.selectedIdx))
                    state.selectedIdx = state.playingIdx
                    state.playing = true
                    state.paused = false
                    state.status = "Playing"
                    state.nowTitle = state.songs[state.playingIdx].name
                    drawUI()
                    broadcastState(false)
                end
            elseif cmd.action == "stop" then
                stopAllSpeakers()
                sendWireless({ kind = "stop" })
                state.playing = false
                state.paused = false
                state.status = "Stopped"
                clearSpectrum()
                drawUI()
                broadcastState(false)
            end
        elseif state.playing and not state.paused then
            local song = state.songs[state.playingIdx]
            if not song then
                state.playing = false
                drawUI()
            else
                state.nowTitle = song.name
                state.status = "Playing"
                updateFlapNowPlaying()
                drawUI()
                broadcastState(false)

                if announceSongDJ(song.name) then
                    local waitEnd = os.clock() + (CONFIG.DJ_INTRO_WAIT or 1.4)
                    while os.clock() < waitEnd and state.running and state.playing and not state.cmdQueue do
                        sleep(0.1)
                    end
                end
                if not state.running or not state.playing or state.cmdQueue then
                    -- 用户在报幕期间切歌或停止，直接跳回主控判断
                else
                    local finished = (song.kind == "demo") and playDemoChime() or playDfpwmSong(song)

                    if finished and state.running and state.playing and not state.cmdQueue then
                        state.playingIdx = pickNextSongIdx()
                        state.selectedIdx = state.playingIdx
                        sleep(0.05)
                    elseif not state.playing then
                        clearSpectrum()
                        updateFlapNowPlaying()
                        drawUI()
                    end
                end
            end
        else
            os.pullEvent("jukebox_ctrl")
        end
    end
end

-- ============================================================
-- [8. 统一按钮与遥控指令处理]
-- ============================================================
local function queueHostCmd(action, idx)
    state.cmdQueue = { action = action, idx = idx }
    os.queueEvent("jukebox_ctrl")
end

local function handleHostAction(action, arg)
    if action == "play_idx" then
        queueHostCmd("play", arg)
    elseif action == "toggle" then
        if not state.playing then
            queueHostCmd("play", state.selectedIdx)
        else
            state.paused = not state.paused
            if state.paused then
                stopAllSpeakers()
                sendWireless({ kind = "stop" })
                state.status = "Paused"
                clearSpectrum()
            else
                state.status = "Playing"
            end
            drawUI()
            broadcastState(false)
            os.queueEvent("jukebox_ctrl")
        end
    elseif action == "stop" then
        queueHostCmd("stop")
    elseif action == "prev" then
        if #state.songs > 0 then
            local prevIdx = ((state.playingIdx - 2) % #state.songs) + 1
            queueHostCmd("play", prevIdx)
        end
    elseif action == "next" then
        if #state.songs > 0 then
            local nextIdx = (state.playingIdx % #state.songs) + 1
            queueHostCmd("play", nextIdx)
        end
    elseif action == "vol_dn" then
        state.volume = math.max(0.1, math.floor((state.volume - 0.2) * 10 + 0.5) / 10)
        drawUI()
        broadcastState(false)
    elseif action == "vol_up" then
        state.volume = math.min(3.0, math.floor((state.volume + 0.2) * 10 + 0.5) / 10)
        drawUI()
        broadcastState(false)
    elseif action == "mode" then
        state.modeIdx = (state.modeIdx % #PLAY_MODES) + 1
        drawUI()
        broadcastState(false)
    elseif action == "scan" then
        scanPeripherals()
        loadSongs()
        state.status = "Rescanned"
        drawUI()
        broadcastState(true)
    elseif action == "prev_p" then
        state.page = math.max(1, state.page - 1)
        drawUI()
    elseif action == "next_p" then
        state.page = state.page + 1
        drawUI()
    end
end

local function moveSelection(delta)
    if #state.songs == 0 then return end
    state.selectedIdx = math.max(1, math.min(#state.songs, state.selectedIdx + delta))
    local w, h = term.current().getSize()
    local listRows = (w >= 48 and h >= 15) and math.max(3, h - 8) or math.max(4, h - 7)
    state.page = math.floor((state.selectedIdx - 1) / listRows) + 1
end

local function handleButtonClick(id)
    if id == "theme" then
        state.themeIdx = (state.themeIdx % #THEMES) + 1
        applyAllPalettes()
        drawUI()
        return
    elseif id == "lang" then
        CONFIG.ENABLE_CN_UI = not CONFIG.ENABLE_CN_UI
        drawUI()
        return
    elseif id == "toggle_dj" then
        state.djEnabled = not state.djEnabled
        drawUI()
        return
    elseif id == "ptab_player" then
        state.pocketTab = "player"
        drawUI()
        return
    elseif id == "ptab_list" then
        state.pocketTab = "list"
        drawUI()
        return
    end

    if role == "receiver" then
        if id == "vol_dn" then
            state.volume = math.max(0.1, math.floor((state.volume - 0.2) * 10 + 0.5) / 10)
        elseif id == "vol_up" then
            state.volume = math.min(3.0, math.floor((state.volume + 0.2) * 10 + 0.5) / 10)
        elseif id == "scan" then
            scanPeripherals()
        end
        drawUI()
        return
    end

    if id:sub(1, 5) == "song_" then
        local idx = tonumber(id:sub(6))
        if idx then
            if state.selectedIdx == idx then
                if role == "remote" then
                    sendWireless({ kind = "cmd", action = "play_idx", arg = idx })
                else
                    handleHostAction("play_idx", idx)
                end
                state.pocketTab = "player"
            else
                state.selectedIdx = idx
                drawUI()
            end
        end
        return
    end

    if id == "prev_p" or id == "next_p" then
        handleHostAction(id)
        return
    end

    if role == "remote" then
        if id == "scan" then
            scanPeripherals()
            sendWireless({ kind = "cmd", action = "sync_req" })
        elseif id == "toggle" and not state.playing then
            sendWireless({ kind = "cmd", action = "play_idx", arg = state.selectedIdx })
        else
            sendWireless({ kind = "cmd", action = id })
        end
    else
        handleHostAction(id)
    end
end

-- ============================================================
-- [9. 事件监听循环]
-- ============================================================
local function uiAndNetworkLoop()
    local rxDecoder = dfpwm.make_decoder()

    if role == "remote" then
        sendWireless({ kind = "cmd", action = "sync_req" })
    end

    while state.running do
        local ev, p1, p2, p3, p4 = os.pullEvent()

        if ev == "monitor_touch" then
            if monitor and p1 == monitorName then
                for _, b in ipairs(state.monBtns) do
                    if p2 >= b.x1 and p2 <= b.x2 and p3 >= b.y1 and p3 <= b.y2 then
                        local now = os.clock()
                        local debounce = CONFIG.TOUCH_DEBOUNCE or 0.16
                        if not state.lastTouch[b.id] or (now - state.lastTouch[b.id]) >= debounce then
                            state.lastTouch[b.id] = now
                            handleButtonClick(b.id)
                        end
                        break
                    end
                end
            end
        elseif ev == "mouse_click" then
            for _, b in ipairs(state.termBtns) do
                if p2 >= b.x1 and p2 <= b.x2 and p3 >= b.y1 and p3 <= b.y2 then
                    handleButtonClick(b.id)
                    break
                end
            end
        elseif ev == "mouse_scroll" and role ~= "receiver" then
            moveSelection(p1)
            drawUI()
        elseif ev == "monitor_resize" then
            if monitor and p1 == monitorName then
                buffers = {}
                applyAllPalettes()
                drawUI()
            end
        elseif ev == "term_resize" then
            buffers = {}
            applyAllPalettes()
            drawUI()
        elseif ev == "peripheral" or ev == "peripheral_detach" then
            scanPeripherals()
            drawUI()
        elseif ev == "key" then
            if p1 == keys.q then
                state.running = false
                stopAllSpeakers()
                if role == "host" then sendWireless({ kind = "stop" }) end
                os.queueEvent("jukebox_ctrl")
                break
            elseif p1 == keys.t then
                handleButtonClick("theme")
            elseif p1 == keys.l then
                handleButtonClick("lang")
            elseif role ~= "receiver" then
                if p1 == keys.up then
                    moveSelection(-1)
                    drawUI()
                elseif p1 == keys.down then
                    moveSelection(1)
                    drawUI()
                elseif p1 == keys.enter then
                    if role == "remote" then
                        sendWireless({ kind = "cmd", action = "play_idx", arg = state.selectedIdx })
                    else
                        handleHostAction("play_idx", state.selectedIdx)
                    end
                elseif p1 == keys.space then
                    handleButtonClick("toggle")
                elseif p1 == keys.left then
                    handleButtonClick("prev")
                elseif p1 == keys.right then
                    handleButtonClick("next")
                elseif p1 == keys.equals or p1 == keys.numPadAdd then
                    handleButtonClick("vol_up")
                elseif p1 == keys.minus or p1 == keys.numPadSubtract then
                    handleButtonClick("vol_dn")
                elseif p1 == keys.m then
                    handleButtonClick("mode")
                elseif p1 == keys.r then
                    handleButtonClick("scan")
                end
            end
        elseif ev == "modem_message" and p2 == CONFIG.WIRELESS_CHANNEL and type(p4) == "table" then
            local msg = p4
            if role == "host" and msg.kind == "cmd" then
                if msg.action == "sync_req" then
                    broadcastState(true)
                else
                    handleHostAction(msg.action, msg.arg)
                end
            elseif role == "remote" and msg.kind == "state" then
                state.hostSynced = true
                state.playing    = msg.playing
                state.paused     = msg.paused
                state.playingIdx = msg.playingIdx or state.playingIdx
                state.volume     = msg.volume or state.volume
                state.modeIdx    = msg.modeIdx or state.modeIdx
                state.status     = msg.status or state.status
                state.nowTitle   = msg.nowTitle or "-"
                if msg.songs then
                    state.songs = msg.songs
                    if state.selectedIdx > #state.songs then state.selectedIdx = 1 end
                end
                drawUI()
            elseif role == "receiver" then
                if msg.kind == "stop" then
                    stopAllSpeakers()
                    clearSpectrum()
                    state.nowTitle = "Idle"
                    drawUI()
                elseif msg.kind == "audio" and msg.data then
                    if msg.reset then
                        rxDecoder = dfpwm.make_decoder()
                    end
                    state.nowTitle = msg.title or "Streaming..."
                    local pcm = rxDecoder(msg.data)
                    updateSpectrumFromPCM(pcm)
                    drawUI()
                    for _, sp in ipairs(speakers) do
                        pcall(sp.playAudio, pcm, state.volume)
                    end
                end
            end
        end
    end
end

-- ============================================================
-- [10. 启动入口]
-- ============================================================
applyAllPalettes()
drawUI()
if role == "host" then
    parallel.waitForAny(hostAudioLoop, uiAndNetworkLoop)
else
    uiAndNetworkLoop()
end

restorePalette(term.current())
if monitor then restorePalette(monitor) end
term.setBackgroundColor(colors.black)
term.setTextColor(colors.white)
term.clear()
term.setCursorPos(1, 1)
print("Pixel Music exited.")
