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
    MONITOR_NAME       = "",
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
    CHUNK_SIZE         = 2048,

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
        name = "Brass",
        cn   = "黄铜黑",
        palette = {
            [colors.black]     = 0x11151C, -- 与莫奈加工中心 100% 同款深黑蓝底
            [colors.gray]      = 0x1B212C, -- 深灰蓝卡片容器
            [colors.lightGray] = 0x2A3343, -- 浮起胶囊 / 滑轨底槽
            [colors.brown]     = 0x8695AE, -- 次级冷灰蓝字
            [colors.white]     = 0xF1F5F9, -- 柔和冷白主字
            [colors.blue]      = 0x22324B, -- 选中胶囊深蓝底
            [colors.green]     = 0x0C2D1E, -- 主按钮深绿高对比图标字
            [colors.lime]      = 0x34D399, -- 翡翠绿主强调色
            [colors.cyan]      = 0x38BDF8, -- 晴空蓝点缀
            [colors.lightBlue] = 0x60A5FA, -- 亮蓝轮廓
            [colors.yellow]    = 0xF5CB5C, -- 黄铜金高亮
            [colors.orange]    = 0xE09238, -- 琥珀橙
            [colors.red]       = 0xD64550, -- 绯红高音量区 / 停止
            [colors.pink]      = 0xFB7185, -- 频谱峰值玫瑰红
            [colors.purple]    = 0x7C5CE0, -- 紫罗兰点缀
            [colors.magenta]   = 0xC084FC, -- 柔和浅紫
        }
    },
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
            [colors.red]       = 0xEB5757, -- Crisp Material Red (High-Vol / Stop)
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
            [colors.red]       = 0xEF5B6C,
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
            [colors.red]       = 0xE8534A,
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
            [colors.red]       = 0xEB5757,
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
local SPEED_PRESETS = { 0.75, 0.85, 1.0, 1.25, 1.5, 2.0 }
local PLAY_MODES_CN = { "列表", "单曲", "随机" }

local state = {
    running     = true,
    themeIdx    = 1,
    djEnabled   = CONFIG.ENABLE_DJ_VOICE,
    pocketTab   = "player", -- 窄屏/口袋机底部导航页："player" | "list"
    songs       = {},
    folders     = { "ALL" },
    folderCounts = {},
    folderFilter = "ALL",
    listView    = "folders", -- "folders" (分类目录) | "songs" (曲目列表)
    folderPage  = 1,
    selectedIdx = 1,
    playingIdx  = 1,
    page        = 1,
    playing     = false,
    paused      = false,
    volume      = CONFIG.DEFAULT_VOLUME,
    modeIdx     = 1,
    speedIdx    = 3, -- 1.0x
    status      = "Ready",
    nowTitle    = "-",
    cmdQueue    = nil,
    spectrum    = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
    peaks       = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
    wavePhase   = 0,
    termBtns    = {},
    monBtns     = {},
    lastTouch   = {},
    hostSynced  = false,
    posBytes    = 0,
    totalBytes  = 0,
    seekTarget  = nil,
    draggingSeek = false,
    dragRatio   = 0,
    dragBar     = nil,
    draggingVol = false,
    dragVolBar  = nil,
    lastProgSync = 0,
    waveStyle   = 1,    -- 1=经典柱状, 2=对称声波(Mirror), 3=极简浮光(Zen)
    waveTapCnt  = 0,
    waveTapTime = 0,
    waveBadgeUntil = 0,
    titleTapCnt = 0,
    titleTapTime = 0,
    eggMsg      = nil,
    eggUntil    = 0,
    eggIdx      = 0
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
local function normFolder(f)
    if type(f) ~= "string" then return "Default" end
    local s = f:gsub("\\", "/"):gsub("^/+", ""):gsub("/+$", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if s == "" or s == "ALL" then return "Default" end
    return s
end

local function rebuildFolders(resetView)
    local seenF = {}
    local namedF = {}
    local counts = { ALL = #state.songs }
    local hasDefault = false
    for _, s in ipairs(state.songs) do
        local f = normFolder(s.folder)
        s.folder = f
        counts[f] = (counts[f] or 0) + 1
        if f == "Default" then
            hasDefault = true
        elseif not seenF[f] then
            seenF[f] = true
            table.insert(namedF, f)
        end
    end
    table.sort(namedF, function(a, b) return a:lower() < b:lower() end)
    state.folders = { "ALL" }
    for _, f in ipairs(namedF) do table.insert(state.folders, f) end
    if hasDefault and #namedF > 0 then table.insert(state.folders, "Default") end
    state.folderCounts = counts

    local curValid = (state.folderFilter == "ALL")
    for _, f in ipairs(state.folders) do
        if f == state.folderFilter then curValid = true break end
    end
    if not curValid then state.folderFilter = "ALL" end

    if #state.folders <= 1 then
        state.folderFilter = "ALL"
        state.listView = "songs"
    elseif resetView or not curValid then
        state.listView = "folders"
        state.folderPage = 1
    end
end

local function loadSongs()
    state.songs = {}

    if not fs.exists(CONFIG.MUSIC_DIR) then
        pcall(fs.makeDir, CONFIG.MUSIC_DIR)
    end

    local function scanLocalDir(dirPath, relFolder, depth)
        if (depth or 0) > 4 or not fs.exists(dirPath) or not fs.isDir(dirPath) then return end
        local entries = fs.list(dirPath)
        table.sort(entries)
        for _, entry in ipairs(entries) do
            local fullPath = fs.combine(dirPath, entry)
            if fs.isDir(fullPath) then
                local nextRel = (relFolder and relFolder ~= "") and (relFolder .. "/" .. entry) or entry
                scanLocalDir(fullPath, nextRel, (depth or 0) + 1)
            elseif entry:lower():sub(-6) == ".dfpwm" then
                table.insert(state.songs, {
                    kind   = "local",
                    name   = entry:sub(1, -7),
                    path   = fullPath,
                    folder = normFolder(relFolder)
                })
            end
        end
    end
    scanLocalDir(CONFIG.MUSIC_DIR, nil, 0)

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
            local usedRecursive = true
            local nextUrl = apiBase .. "?recursive=true&limit=1000"
            local okB, res = pcall(http.get, nextUrl)
            if (not okB) or (not res) then
                usedRecursive = false
                nextUrl = apiBase
                okB, res = pcall(http.get, nextUrl)
            end
            if okB and res then
                bucketSongs = {}
                local seenPaths = {}
                local seenDirs = {}
                local function parseBucketEntries(list, prefix, depth)
                    if (depth or 0) > 4 then return end
                    for _, entry in ipairs(list) do
                        local rawP = type(entry) == "table" and (entry.path or entry.name) or nil
                        if type(rawP) == "string" then
                            local p = rawP:gsub("\\", "/"):gsub("%%2[Ff]", "/"):gsub("^/+", "")
                            if prefix and prefix ~= "" and not p:find("/", 1, true) then
                                p = prefix .. "/" .. p
                            end
                            local etype = type(entry) == "table" and tostring(entry.type or ""):lower() or ""
                            if p:lower():sub(-6) == ".dfpwm" then
                                if not seenPaths[p] then
                                    seenPaths[p] = true
                                    local disp = p:match("([^/]+)$") or p
                                    disp = disp:sub(1, -7)
                                    local hfFolder = p:match("^(.+)/[^/]+$")
                                    table.insert(bucketSongs, {
                                        name   = disp,
                                        url    = "https://huggingface.co/buckets/" .. CONFIG.HF_BUCKET .. "/resolve/" .. urlEncodePath(p),
                                        folder = normFolder(hfFolder)
                                    })
                                end
                            elseif (not usedRecursive) and (depth or 0) < 4 and not seenDirs[p]
                                   and (etype == "directory" or etype == "dir" or etype == "folder") then
                                seenDirs[p] = true
                                local okSub, subRes = pcall(http.get, apiBase .. "/" .. urlEncodePath(p))
                                if okSub and subRes then
                                    local subBody = subRes.readAll()
                                    subRes.close()
                                    local okSJ, subParsed = pcall(textutils.unserialiseJSON, subBody)
                                    if okSJ and type(subParsed) == "table" then
                                        parseBucketEntries(subParsed, p, (depth or 0) + 1)
                                    end
                                end
                            end
                        end
                    end
                end

                local pageGuard = 0
                while okB and res and pageGuard < 20 do
                    pageGuard = pageGuard + 1
                    local hdrs = (res.getResponseHeaders and res.getResponseHeaders()) or {}
                    local body = res.readAll()
                    res.close()
                    local okJ, parsed = pcall(textutils.unserialiseJSON, body)
                    if okJ and type(parsed) == "table" then
                        parseBucketEntries(parsed, nil, 0)
                    else
                        break
                    end
                    local linkHdr = hdrs["Link"] or hdrs["link"]
                    local nxt = type(linkHdr) == "string" and linkHdr:match('<([^>]+)>%s*;%s*rel="?next"?') or nil
                    if nxt and nxt ~= "" and nxt ~= nextUrl then
                        nextUrl = nxt
                        okB, res = pcall(http.get, nextUrl)
                    else
                        break
                    end
                end

                table.sort(bucketSongs, function(a, b)
                    local fa = (a.folder or ""):lower()
                    local fb = (b.folder or ""):lower()
                    if fa ~= fb then return fa < fb end
                    return a.name:lower() < b.name:lower()
                end)
                if #bucketSongs > 0 and textutils.serialise then
                    local cf = fs.open("/hf_cache.cfg", "wb")
                    if cf then cf.write(textutils.serialise(bucketSongs)) cf.close() end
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
                table.insert(state.songs, { kind = "url", name = item.name, url = item.url, folder = normFolder(item.folder) })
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
                            kind   = "url",
                            name   = item.name,
                            url    = item.url,
                            folder = normFolder(item.folder)
                        })
                    end
                end
            end
        end
    end

    for _, item in ipairs(CONFIG.ONLINE_SONGS) do
        if item.name and item.url then
            table.insert(state.songs, {
                kind   = "url",
                name   = item.name,
                url    = item.url,
                folder = normFolder(item.folder)
            })
        end
    end

    table.insert(state.songs, {
        kind   = "demo",
        name   = "Synth Chime",
        folder = "Default"
    })

    rebuildFolders(true)

    if state.selectedIdx > #state.songs then state.selectedIdx = 1 end
    if state.playingIdx > #state.songs then state.playingIdx = 1 end
end

local function folderDisplayName(f)
    if not f or f == "ALL" then return tr("All", "全部") end
    if f == "Default" then return tr("Default", "默认") end
    return f
end

local function getVisibleSongIndices()
    local vis = {}
    for i, s in ipairs(state.songs) do
        if state.folderFilter == "ALL" or (s.folder or "Default") == state.folderFilter then
            table.insert(vis, i)
        end
    end
    return vis
end

local function cycleFolder(delta)
    if #state.folders <= 1 then return end
    local cur = 1
    for i, f in ipairs(state.folders) do
        if f == state.folderFilter then cur = i break end
    end
    local nxt = ((cur - 1 + delta) % #state.folders) + 1
    state.folderFilter = state.folders[nxt]
    state.page = 1
    local vis = getVisibleSongIndices()
    if #vis > 0 then state.selectedIdx = vis[1] end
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

local function updateSpectrumFromPCM(buffer, sliceIdx, sliceTotal)
    local n = #buffer
    local bars = #state.spectrum
    if n < bars then return end
    local sTotal = math.max(1, sliceTotal or 1)
    local sIdx = math.max(1, math.min(sTotal, sliceIdx or 1))
    local sliceLen = math.floor(n / sTotal)
    local baseStart = (sIdx - 1) * sliceLen + 1
    local baseEnd = (sIdx == sTotal) and n or (baseStart + sliceLen - 1)
    local span = baseEnd - baseStart + 1
    if span < bars then
        baseStart, baseEnd, span = 1, n, n
    end

    state.wavePhase = state.wavePhase + 1
    local seg = math.floor(span / bars)
    for b = 1, bars do
        local startI = baseStart + (b - 1) * seg
        local endI = math.min(baseEnd, startI + seg - 1)
        local step = math.max(1, math.floor((endI - startI) / 48))
        local sum = 0
        local cnt = 0
        for i = startI, endI, step do
            sum = sum + math.abs(buffer[i] or 0)
            cnt = cnt + 1
        end
        local avg = cnt > 0 and (sum / cnt) or 0
        local raw = math.min(1, avg / 40)
        local level = math.min(1, (raw ^ 0.76) * (0.88 + 0.12 * math.sin(state.wavePhase * 0.65 + b * 0.7)))
        state.spectrum[b] = state.spectrum[b] * 0.42 + level * 0.58
        if state.spectrum[b] >= state.peaks[b] then
            state.peaks[b] = state.spectrum[b]
        else
            state.peaks[b] = math.max(state.spectrum[b], state.peaks[b] - 0.07)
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

-- Material You 柔和莫奈渐变 EQ 频谱（隐藏彩蛋：连点频谱 3 次或按 G 切换 经典 / 对称声波 / 极简浮光）
local function drawMaterialWave(win, x, y, w, h, bgCol, btnList)
    if h <= 0 or w <= 0 then return end
    bgCol = bgCol or colors.gray
    fillRect(win, x, y, w, h, bgCol)

    local totalBars = #state.spectrum
    local barCount = math.min(totalBars, math.max(4, math.floor(w / 2)))
    local stepW = math.max(1, math.floor(w / barCount))
    local drawW = (stepW >= 2) and (stepW - 1) or 1
    local startX = x + math.floor((w - (barCount * stepW - (stepW >= 2 and 1 or 0))) / 2)
    local peakCol = colors.pink
    local style = state.waveStyle or 1

    if style == 2 then
        -- 彩蛋模式 2：对称居中声波 (Mirror Analyzer)
        local midY = y + math.floor((h - 1) / 2)
        local halfH = math.max(1, math.floor(h / 2))
        for b = 1, barCount do
            local srcIdx = math.min(totalBars, math.floor((b - 1) * totalBars / barCount) + 1)
            local level = state.spectrum[srcIdx] or 0
            local peak  = state.peaks[srcIdx] or 0
            local bx = startX + (b - 1) * stepW
            local span = math.floor(level * halfH + 0.35)
            drawText(win, bx, midY, string.rep("\140", drawW), colors.lightGray, bgCol)
            for d = 0, span do
                local col = (d / halfH > 0.65) and colors.lime
                    or ((d / halfH > 0.3) and colors.cyan or colors.blue)
                if midY - d >= y then fillRect(win, bx, midY - d, drawW, 1, col) end
                if midY + d <= y + h - 1 then fillRect(win, bx, midY + d, drawW, 1, col) end
            end
            local pd = math.min(halfH, math.floor(peak * halfH + 0.5))
            if pd > span and peak > 0.08 then
                if midY - pd >= y then drawText(win, bx, midY - pd, string.rep("\140", drawW), peakCol, bgCol) end
                if midY + pd <= y + h - 1 then drawText(win, bx, midY + pd, string.rep("\140", drawW), peakCol, bgCol) end
            end
        end
    elseif style == 3 then
        -- 彩蛋模式 3：极简浮光点阵 (Zen Minimal)
        for b = 1, barCount do
            local srcIdx = math.min(totalBars, math.floor((b - 1) * totalBars / barCount) + 1)
            local level = state.spectrum[srcIdx] or 0
            local peak  = state.peaks[srcIdx] or 0
            local bx = startX + (b - 1) * stepW
            drawText(win, bx, y + h - 1, string.rep("\140", drawW), colors.gray, bgCol)
            local ly = y + h - math.max(1, math.min(h, math.floor(level * h + 0.5)))
            local py = y + h - math.max(1, math.min(h, math.floor(peak * h + 0.5)))
            if level > 0.05 then
                drawText(win, bx, ly, string.rep("\7", drawW), colors.cyan, bgCol)
            end
            if peak > 0.08 then
                drawText(win, bx, py, string.rep("\140", drawW), peakCol, bgCol)
            end
        end
    else
        -- 默认模式 1：经典 Material You 渐变柱状 EQ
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
                    col = colors.lime
                elseif ratio > 0.35 then
                    col = colors.cyan
                end
                fillRect(win, bx, py, drawW, 1, col)
            end

            if peakRow > fillH and peakRow >= 1 and peak > 0.08 then
                local py = y + h - peakRow
                drawText(win, bx, py, string.rep("\140", drawW), peakCol, bgCol)
            end
        end
    end

    -- 切换频谱彩蛋模式后短暂显示 1.8 秒极简角标，随后自动隐去
    if os.clock() < (state.waveBadgeUntil or 0) and w >= 12 then
        local names = CONFIG.ENABLE_CN_UI and { "经典柱状", "对称声波", "极简浮光" } or { "BARS", "MIRROR", "ZEN" }
        local tag = " " .. (names[style] or "BARS") .. " "
        drawText(win, x + w - utf8Width(tag), y, tag, colors.yellow, colors.gray)
    end

    if btnList then
        table.insert(btnList, { id = "wave_egg", x1 = x, y1 = y, x2 = x + w - 1, y2 = y + h - 1 })
    end
end

-- 博朗 / 监听级滑动窗口 LED 音量柱（0..100% 绿->黄->橙，继续向右推滑出 101..200% 红色数字增压区）
local function drawMaterialVolume(win, btnList, x, y, w, bgCol)
    if w < 12 then return end
    local pct = math.floor((state.volume / 3.0) * 100 + 0.5)
    local isBoost = (pct > 100)
    drawPill(win, btnList, "vol_dn", x, y, 3, isBoost and "\17" or "-", colors.lightGray, colors.white)
    drawPill(win, btnList, "vol_up", x + w - 3, y, 3, (pct >= 100 and pct < 200) and "\16" or "+",
        isBoost and colors.red or colors.lightGray,
        isBoost and colors.black or colors.white)

    local volTxt = string.format("%3d%%", pct)
    local segX = x + 4
    local segW = w - 8 - #volTxt - 1
    local offFg = (bgCol == colors.black) and colors.gray or colors.black

    -- 滑动视窗：0..100% 时视窗固定在 [0, 100]；超过 100% 后视窗随音量向右推 [pct-100, pct]
    local winMax = math.max(100, pct)
    local winMin = winMax - 100

    if segW >= 6 then
        for i = 1, segW do
            local bx = segX + i - 1
            local blockPct = winMin + (i / segW) * 100
            local fg = offFg
            if blockPct <= pct or (i == 1 and pct > 0) then
                if blockPct > 85 then
                    fg = colors.red       -- 85..100% 红区 + 101..200% 向右推进数字增压红区
                elseif blockPct > 70 then
                    fg = colors.orange    -- 高音量橙区 (70..85%)
                elseif blockPct > 52 then
                    fg = colors.yellow    -- 中高暖黄区 (52..70%)
                else
                    fg = colors.lime      -- 莫奈主色舒适区 (0..52%)
                end
            end
            -- \149 为自带右侧间隙的竖向 LED 色块，既饱满又颗颗分明
            drawText(win, bx, y, "\149", fg, bgCol)
        end
        local txtCol = (pct > 85) and colors.red or ((pct > 70) and colors.orange or colors.brown)
        drawText(win, segX + segW + 1, y, volTxt, txtCol, bgCol)
        if btnList then
            table.insert(btnList, {
                id = "vol_bar",
                x1 = segX,
                y1 = y,
                x2 = segX + segW - 1,
                y2 = y,
                winMin = winMin
            })
        end
    else
        drawText(win, x + 4, y, volTxt, isBoost and colors.red or colors.lime, bgCol)
    end
end

local function formatTime(sec)
    if not sec or sec < 0 then return "--:--" end
    local s = math.floor(sec + 0.5)
    return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end

local function drawMaterialProgress(win, btnList, x, y, w, bgCol)
    if w < 14 then return end
    local total = state.totalBytes or 0
    local ratio = 0
    if state.draggingSeek then
        ratio = math.max(0, math.min(1, state.dragRatio or 0))
    elseif total > 0 then
        ratio = math.max(0, math.min(1, (state.posBytes or 0) / total))
    end

    local curSec = 0
    if state.draggingSeek and total > 0 then
        curSec = (ratio * total) / 6000
    elseif state.playing or (state.posBytes or 0) > 0 then
        curSec = (state.posBytes or 0) / 6000
    end
    local leftTxt = formatTime(curSec)
    local rightTxt = (total > 0) and formatTime(total / 6000) or "--:--"

    local trackX = x + #leftTxt + 1
    local trackW = w - #leftTxt - #rightTxt - 2
    if trackW < 4 then
        drawText(win, x, y, leftTxt .. "/" .. rightTxt, colors.cyan, bgCol, w)
        return
    end

    local canSeek = (state.playing and total > 0)
    drawText(win, x, y, leftTxt, state.draggingSeek and colors.yellow or (canSeek and colors.cyan or colors.brown), bgCol)
    local knob = canSeek and (math.floor(ratio * (trackW - 1) + 0.5) + 1) or 0
    for i = 1, trackW do
        local cx = trackX + i - 1
        if i == knob and knob > 0 then
            drawText(win, cx, y, "\7", state.draggingSeek and colors.yellow or colors.white, bgCol)
        elseif i < knob then
            drawText(win, cx, y, "`", state.draggingSeek and colors.yellow or colors.lime, bgCol)
        else
            drawText(win, cx, y, "`", colors.lightGray, bgCol)
        end
    end
    drawText(win, trackX + trackW + 1, y, rightTxt, colors.brown, bgCol)

    if btnList then
        table.insert(btnList, {
            id = "seek_bar",
            x1 = trackX,
            y1 = y,
            x2 = trackX + trackW - 1,
            y2 = y
        })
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
    if state.eggMsg and os.clock() < (state.eggUntil or 0) then
        return state.eggMsg
    end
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
        table.insert(btnList, { id = "title_egg", x1 = 2, y1 = 1, x2 = 15, y2 = 1 })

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
        local curSpd = SPEED_PRESETS[state.speedIdx] or 1.0
        local spdLbl = string.format("%.2gx", curSpd)
        if not string.find(spdLbl, "%.") then spdLbl = string.format("%.1fx", curSpd) end
        drawPill(win, btnList, "speed", leftX + leftW - 14, topY + 1, 6, spdLbl,
            curSpd ~= 1.0 and colors.cyan or colors.lightGray, curSpd ~= 1.0 and colors.black or colors.white)
        drawPill(win, btnList, "mode", leftX + leftW - 7, topY + 1, 6, modeLbl, colors.lightGray, colors.yellow)

        -- 曲目标题 + 曲目序号
        drawText(win, leftX + 2, topY + 3, curName,
            state.playing and colors.white or colors.brown, colors.gray, leftW - 4)
        local subMeta = (#state.songs > 0)
            and string.format("%s %d / %d", tr("Track", "曲目"), state.playingIdx, #state.songs)
            or tr("No tracks", "暂无曲目")
        drawText(win, leftX + 2, topY + 4, subMeta, colors.brown, colors.gray, leftW - 4)

        -- 底部控件坐标：进度条 + 音量滑块 + 大号莫奈主色 Play/Pause FAB
        local volY  = topY + bodyH - 4
        local progY = (bodyH >= 15) and (topY + bodyH - 6) or (topY + bodyH - 5)

        -- 中央：柔和莫奈 EQ 波形区（高度自适应）
        local waveY = topY + 5
        local waveH = progY - waveY - 1
        if waveH >= 2 then
            if isRemote then
                fillRect(win, leftX + 2, waveY, leftW - 4, waveH, colors.black)
                local msg = state.hostSynced and tr("Pixel Wireless Remote", "无线遥控已连接") or tr("Searching Host...", "正在搜索主机...")
                drawText(win, leftX + 2 + math.floor(math.max(0, leftW - 4 - utf8Width(msg)) / 2),
                    waveY + math.floor(waveH / 2), msg, colors.cyan, colors.black, leftW - 4)
            else
                drawMaterialWave(win, leftX + 2, waveY, leftW - 4, waveH, colors.black, btnList)
            end
        end

        -- Material 3 可拖动播放进度条
        drawMaterialProgress(win, btnList, leftX + 1, progY, leftW - 2, colors.gray)

        -- Material 3 音量滑块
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

        -- ----- 右卡：Material 3 分类目录 / 播放列表容器 -----
        local hasFolders = (#state.folders > 1)
        local inFolderDir = (hasFolders and state.listView == "folders")
        local vis = getVisibleSongIndices()
        fillRect(win, rightX, topY, rightW, bodyH, colors.gray)

        local listStartY = topY + 3
        local listRows = math.max(3, bodyH - 5)
        local curPage, totalPages = 1, 1

        if inFolderDir then
            drawText(win, rightX + 2, topY + 1, tr("Folders", "分类目录"), colors.white, colors.gray)
            local dirCnt = string.format("%d %s", #state.folders - 1, tr("dirs", "个分类"))
            drawText(win, rightX + rightW - utf8Width(dirCnt) - 2, topY + 1, dirCnt, colors.cyan, colors.gray)
            drawText(win, rightX + 1, topY + 2, string.rep("\140", rightW - 2), colors.lightGray, colors.gray)

            totalPages = math.max(1, math.ceil(math.max(1, #state.folders) / listRows))
            if state.folderPage > totalPages then state.folderPage = totalPages end
            if state.folderPage < 1 then state.folderPage = 1 end
            curPage = state.folderPage

            local playFolder = (state.playing and state.songs[state.playingIdx]) and state.songs[state.playingIdx].folder or nil
            local sIdx = (curPage - 1) * listRows + 1
            local eIdx = math.min(#state.folders, sIdx + listRows - 1)
            for fi = sIdx, eIdx do
                local fName = state.folders[fi]
                local rowY = listStartY + (fi - sIdx)
                local isAct = (fName == state.folderFilter)
                local isPlayDir = (playFolder ~= nil and fName == playFolder)
                local rowBg = isAct and colors.blue or colors.gray
                local fLbl = (fName == "ALL") and tr("All Tracks", "全部歌曲") or folderDisplayName(fName)
                local fCnt = tostring(state.folderCounts[fName] or 0)

                fillRect(win, rightX + 1, rowY, rightW - 2, 1, rowBg)
                drawText(win, rightX + 2, rowY, isPlayDir and "\16" or (fName == "ALL" and "\4" or "+"),
                    isPlayDir and colors.lime or (fName == "ALL" and colors.cyan or colors.yellow), rowBg)
                drawText(win, rightX + 4, rowY, fLbl,
                    isPlayDir and colors.lime or (isAct and colors.yellow or colors.white),
                    rowBg, rightW - #fCnt - 7)
                drawText(win, rightX + rightW - #fCnt - 2, rowY, fCnt, colors.brown, rowBg)
                table.insert(btnList, { id = "fld_open_" .. fi, x1 = rightX + 1, y1 = rowY, x2 = rightX + rightW - 2, y2 = rowY })
            end
        else
            drawText(win, rightX + 2, topY + 1, tr("Up Next", "播放列表"), colors.white, colors.gray)
            local cntStr = (hasFolders and state.folderFilter ~= "ALL")
                and string.format("%d/%d", #vis, #state.songs)
                or tostring(#state.songs)
            drawText(win, rightX + rightW - #cntStr - 2, topY + 1, cntStr, colors.brown, colors.gray)

            if hasFolders then
                local fy = topY + 2
                local backW = 8
                drawPill(win, btnList, "fld_back", rightX + 1, fy, backW, tr("< Dirs", "< 分类"), colors.lightGray, colors.yellow)
                drawPill(win, btnList, "fld_prev", rightX + rightW - 8, fy, 3, "\17", colors.lightGray, colors.white)
                drawPill(win, btnList, "fld_next", rightX + rightW - 4, fy, 3, "\16", colors.lightGray, colors.white)
                local fl = folderDisplayName(state.folderFilter)
                local midW = math.max(4, rightW - backW - 11)
                drawPill(win, btnList, "fld_back", rightX + 2 + backW, fy, midW, fl, colors.cyan, colors.black)
            else
                drawText(win, rightX + 1, topY + 2, string.rep("\140", rightW - 2), colors.lightGray, colors.gray)
            end

            totalPages = math.max(1, math.ceil(math.max(1, #vis) / listRows))
            if state.page > totalPages then state.page = totalPages end
            if state.page < 1 then state.page = 1 end
            curPage = state.page

            if #vis == 0 then
                drawText(win, rightX + 2, listStartY + 1,
                    isRemote and tr("Waiting Host...", "等待同步歌单...") or tr("No tracks in folder", "当前文件夹暂无曲目"),
                    colors.brown, colors.gray, rightW - 4)
            else
                local sIdx = (curPage - 1) * listRows + 1
                local eIdx = math.min(#vis, sIdx + listRows - 1)
                for vi = sIdx, eIdx do
                    local i = vis[vi]
                    local song = state.songs[i]
                    local rowY = listStartY + (vi - sIdx)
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
        end

        -- 右下极简分页胶囊
        local navY = topY + bodyH - 1
        drawPill(win, btnList, "prev_p", rightX + 1, navY, 4, "\17",
            curPage > 1 and colors.lightGray or colors.gray,
            curPage > 1 and colors.white or colors.brown)
        local pStr = string.format("%d / %d", curPage, totalPages)
        drawText(win, rightX + math.floor((rightW - #pStr) / 2), navY, pStr, colors.brown, colors.gray)
        drawPill(win, btnList, "next_p", rightX + rightW - 5, navY, 4, "\16",
            curPage < totalPages and colors.lightGray or colors.gray,
            curPage < totalPages and colors.white or colors.brown)

        -- 底部极简提示条
        local hint = tr("Space:Play  Left/Right:Track  T:Theme  Q:Quit", "空格:播放/暂停  左右:切歌  T:莫奈换色  Q:退出")
        drawText(win, math.max(2, math.floor((w - utf8Width(hint)) / 2) + 1), h, hint, colors.brown, colors.black, w - 2)
        return
    end

    -- ========================================================
    -- B. 窄屏 / 方屏显示器 / Pixel 口袋电脑风格布局
    -- ========================================================
    -- Android 极简顶栏（第 1 行，左右 1 格对称留白）
    fillRect(win, 1, 1, w, 1, colors.black)
    drawText(win, 2, 1, "\14", colors.lime, colors.black)
    local tName = CONFIG.ENABLE_CN_UI and themeObj.cn or themeObj.name
    local tW = math.max(6, utf8Width(tName) + 2)
    local curSpd = SPEED_PRESETS[state.speedIdx] or 1.0
    local spdLbl = string.format("%.2gx", curSpd)
    if not string.find(spdLbl, "%.") then spdLbl = string.format("%.1fx", curSpd) end
    local spdW = 6
    drawText(win, 4, 1, tr("Pixel Music", "Pixel 音乐"), colors.white, colors.black, math.max(4, w - tW - spdW - 6))
    table.insert(btnList, { id = "title_egg", x1 = 2, y1 = 1, x2 = math.min(15, w - tW - spdW - 2), y2 = 1 })
    drawPill(win, btnList, "speed", w - tW - spdW - 1, 1, spdW, spdLbl,
        curSpd ~= 1.0 and colors.cyan or colors.lightGray, curSpd ~= 1.0 and colors.black or colors.white)
    drawPill(win, btnList, "theme", w - tW, 1, tW, tName, colors.blue, colors.yellow)

    if state.pocketTab == "player" then
        -- ----- 手机 / 方屏页 1：Pixel 正在播放主卡片（留白呼吸感布局）-----
        local airy = (h >= 22)
        local fabY  = airy and (h - 4) or (h - 4)
        local volY  = airy and (fabY - 2) or (fabY - 1)
        local progY = airy and (volY - 2) or (volY - 1)
        local infoY = airy and (progY - 3) or (progY - 2)
        local artY  = 3
        local artH  = math.max(4, infoY - artY - 1)

        -- 莫奈频谱 / 唱片视觉卡片
        fillRect(win, 2, artY, w - 2, artH, colors.gray)
        if not isRemote then
            drawMaterialWave(win, 3, artY + 1, w - 4, artH - 2, colors.black, btnList)
        else
            fillRect(win, 3, artY + 1, w - 4, artH - 2, colors.blue)
            local midY = artY + 1 + math.floor((artH - 3) / 2)
            local badge = state.hostSynced and (isPlayingNow and "\14  PLAYING  \14" or "\14  PIXEL AUDIO") or "SEARCHING HOST..."
            drawText(win, 3 + math.floor(math.max(0, (w - 4) - #badge) / 2), midY, badge,
                state.hostSynced and colors.lime or colors.orange, colors.blue, w - 4)
        end

        -- 歌曲标题 + 左右对齐状态副标题
        drawText(win, 2, infoY, curName, state.playing and colors.white or colors.brown, colors.black, w - 2)
        local isEggNow = (state.eggMsg ~= nil and os.clock() < (state.eggUntil or 0))
        local stDotCol = isEggNow and colors.yellow or (isPlayingNow and colors.lime or (state.paused and colors.orange or colors.brown))
        local curSongObj = state.songs[state.playingIdx]
        local curFolderTag = (curSongObj and curSongObj.folder and curSongObj.folder ~= "Default") and (" [" .. curSongObj.folder .. "]") or ""
        local stTxt = "\7 " .. getStatusText() .. curFolderTag
        local idxTxt = "0 / 0"
        if #state.songs > 0 then
            if state.folderFilter ~= "ALL" then
                local visP = getVisibleSongIndices()
                local vPos = 1
                for vi, idx in ipairs(visP) do if idx == state.playingIdx then vPos = vi break end end
                idxTxt = string.format("%d / %d", vPos, #visP)
            else
                idxTxt = string.format("%d / %d", state.playingIdx, #state.songs)
            end
        end
        if isEggNow then
            drawText(win, 2, infoY + 1, stTxt, stDotCol, colors.black, w - 2)
        else
            drawText(win, 2, infoY + 1, stTxt, stDotCol, colors.black, math.max(4, w - #idxTxt - 4))
            drawText(win, w - #idxTxt, infoY + 1, idxTxt, colors.brown, colors.black)
        end

        -- Material 3 可拖动播放进度条
        drawMaterialProgress(win, btnList, 2, progY, w - 2, colors.black)

        -- Material 3 可点击音量滑块
        drawMaterialVolume(win, btnList, 2, volY, w - 2, colors.black)

        -- 标志性大号 Material You 播放 FAB + 对称辅控胶囊
        local wideCtl = (w >= 34)
        local sideW = wideCtl and 6 or 4
        local skipW = wideCtl and 4 or 3
        local fabW  = 8
        local gap   = wideCtl and 2 or 1
        local midW  = skipW + gap + fabW + gap + skipW
        local cx    = math.floor((w - midW) / 2) + 1

        drawPill(win, btnList, "mode",   2,                      fabY + 1, sideW, modeLbl, colors.gray, colors.yellow)
        drawPill(win, btnList, "prev",   cx,                     fabY + 1, skipW, "|<", colors.gray, colors.white)
        drawPill(win, btnList, "toggle", cx + skipW + gap,       fabY,     fabW,  isPlayingNow and "||" or "\16",
            isPlayingNow and colors.orange or colors.lime, colors.green, 3)
        drawPill(win, btnList, "next",   cx + skipW + gap + fabW + gap, fabY + 1, skipW, ">|", colors.gray, colors.white)
        drawPill(win, btnList, "stop",   w - sideW,              fabY + 1, sideW, tr("STP", "停"), colors.gray, colors.red)
    else
        -- ----- 手机 / 方屏页 2：Material 3 分类目录 / 播放列表页 -----
        local hasFolders = (#state.folders > 1)
        local inFolderDir = (hasFolders and state.listView == "folders")
        local listTop = 3
        local curPage, totalPages = 1, 1

        if inFolderDir then
            fillRect(win, 2, listTop, w - 2, 1, colors.blue)
            drawText(win, 3, listTop, tr("Folders", "分类目录"), colors.white, colors.blue)
            local dirCnt = string.format("%d%s", #state.folders - 1, tr(" dirs", "个分类"))
            drawText(win, w - utf8Width(dirCnt) - 1, listTop, dirCnt, colors.cyan, colors.blue)
            listTop = 4

            local listRows = math.max(3, h - listTop - 3)
            totalPages = math.max(1, math.ceil(math.max(1, #state.folders) / listRows))
            if state.folderPage > totalPages then state.folderPage = totalPages end
            if state.folderPage < 1 then state.folderPage = 1 end
            curPage = state.folderPage

            fillRect(win, 2, listTop, w - 2, listRows, colors.gray)
            local playFolder = (state.playing and state.songs[state.playingIdx]) and state.songs[state.playingIdx].folder or nil
            local sIdx = (curPage - 1) * listRows + 1
            local eIdx = math.min(#state.folders, sIdx + listRows - 1)
            for fi = sIdx, eIdx do
                local fName = state.folders[fi]
                local rowY = listTop + (fi - sIdx)
                local isAct = (fName == state.folderFilter)
                local isPlayDir = (playFolder ~= nil and fName == playFolder)
                local rowBg = isAct and colors.blue or colors.gray
                local fLbl = (fName == "ALL") and tr("All Tracks", "全部歌曲") or folderDisplayName(fName)
                local fCnt = tostring(state.folderCounts[fName] or 0)

                fillRect(win, 2, rowY, w - 2, 1, rowBg)
                drawText(win, 3, rowY, isPlayDir and "\16" or (fName == "ALL" and "\4" or "+"),
                    isPlayDir and colors.lime or (fName == "ALL" and colors.cyan or colors.yellow), rowBg)
                drawText(win, 5, rowY, fLbl,
                    isPlayDir and colors.lime or (isAct and colors.yellow or colors.white),
                    rowBg, w - #fCnt - 7)
                drawText(win, w - #fCnt - 1, rowY, fCnt, colors.brown, rowBg)
                table.insert(btnList, { id = "fld_open_" .. fi, x1 = 2, y1 = rowY, x2 = w - 1, y2 = rowY })
            end

            local navY = listTop + listRows
            drawPill(win, btnList, "prev_p", 2,     navY, 4, "\17", colors.lightGray, colors.white)
            local pStr = string.format("%d/%d", curPage, totalPages)
            drawText(win, math.floor((w - #pStr) / 2) + 1, navY, pStr, colors.brown, colors.black)
            drawPill(win, btnList, "next_p", w - 4, navY, 4, "\16", colors.lightGray, colors.white)
        else
            local vis = getVisibleSongIndices()
            if hasFolders then
                local backW = 8
                drawPill(win, btnList, "fld_back", 2, listTop, backW, tr("< Dirs", "< 分类"), colors.lightGray, colors.yellow)
                local fTitle = folderDisplayName(state.folderFilter) .. " (" .. #vis .. ")"
                drawPill(win, btnList, "fld_next", 3 + backW, listTop, math.max(4, w - backW - 3), fTitle, colors.cyan, colors.black)
                listTop = 4
            end
            local listRows = math.max(3, h - listTop - 3)
            totalPages = math.max(1, math.ceil(math.max(1, #vis) / listRows))
            if state.page > totalPages then state.page = totalPages end
            if state.page < 1 then state.page = 1 end
            curPage = state.page

            fillRect(win, 2, listTop, w - 2, listRows, colors.gray)
            if #vis == 0 then
                drawText(win, 3, listTop + 1, isRemote and tr("Tap Sync below", "点击下方同步歌单") or tr("No tracks in folder", "当前文件夹暂无曲目"), colors.brown, colors.gray, w - 4)
            else
                local sIdx = (curPage - 1) * listRows + 1
                local eIdx = math.min(#vis, sIdx + listRows - 1)
                for vi = sIdx, eIdx do
                    local i = vis[vi]
                    local rowY = listTop + (vi - sIdx)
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
            local pStr = string.format("%d/%d", curPage, totalPages)
            drawText(win, math.floor((w - #pStr) / 2) + 1, navY, pStr, colors.brown, colors.black)
            drawPill(win, btnList, "next_p", w - 4, navY, 4, "\16", colors.lightGray, colors.white)
        end
    end

    -- Android Material 3 单行底部胶囊导航栏（去掉多余顶灰条，留出上方呼吸感）
    local nw1 = math.floor(w * 0.36)
    local nw2 = math.floor(w * 0.36)
    local nw3 = w - nw1 - nw2
    local pAct = (state.pocketTab == "player")
    drawPill(win, btnList, "ptab_player", 1,            h, nw1, tr("Player", "播放"),
        pAct and colors.blue or colors.gray, pAct and colors.lime or colors.brown)
    drawPill(win, btnList, "ptab_list",   1 + nw1,      h, nw2, tr("Queue", "歌单"),
        (not pAct) and colors.blue or colors.gray, (not pAct) and colors.lime or colors.brown)
    drawPill(win, btnList, "scan",        1 + nw1 + nw2, h, nw3, isRemote and tr("Sync", "同步") or tr("Scan", "刷新"),
        colors.gray, colors.cyan)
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
        speedIdx    = state.speedIdx,
        speed       = SPEED_PRESETS[state.speedIdx] or 1.0,
        status      = state.status,
        nowTitle    = curSong and curSong.name or "-",
        posBytes    = state.posBytes or 0,
        totalBytes  = state.totalBytes or 0
    }
    if includeSongs then
        local names = {}
        for i, s in ipairs(state.songs) do
            names[i] = { name = s.name, kind = s.kind, folder = s.folder }
        end
        pkt.songs = names
    end
    sendWireless(pkt)
end

local function applyPcmBoost(buffer, vol)
    if not vol or vol <= 3.0 then return buffer end
    -- 3.0..6.0 (100%..200%) -> 1.0x..3.0x 软件数字增压，带柔和软削波压缩防止刺耳破音
    local gain = 1.0 + ((vol - 3.0) / 3.0) * 2.0
    local out = {}
    local floor = math.floor
    for i = 1, #buffer do
        local v = buffer[i] * gain
        if v > 96 then
            v = 96 + (v - 96) / (1 + (v - 96) / 48)
        elseif v < -96 then
            v = -96 + (v + 96) / (1 - (v + 96) / 48)
        end
        if v > 127 then v = 127 elseif v < -128 then v = -128 end
        out[i] = floor(v + 0.5)
    end
    return out
end

local function applyPcmSpeed(buffer, speed)
    if not speed or math.abs(speed - 1.0) < 0.01 then return buffer end
    local n = #buffer
    if n < 2 then return buffer end
    local outLen = math.max(1, math.floor(n / speed))
    local out = {}
    local floor = math.floor
    for i = 1, outLen do
        local pos = (i - 1) * speed + 1
        local idx = floor(pos)
        if idx >= n then
            out[i] = buffer[n]
        else
            local frac = pos - idx
            local v = buffer[idx] + (buffer[idx + 1] - buffer[idx]) * frac
            if v > 127 then v = 127 elseif v < -128 then v = -128 end
            out[i] = floor(v + 0.5)
        end
    end
    return out
end

local function playBufferOnSpeakers(buffer)
    local hwVol = math.min(3.0, state.volume)
    local curSpd = SPEED_PRESETS[state.speedIdx] or 1.0
    local playBuf = applyPcmBoost(applyPcmSpeed(buffer, curSpd), state.volume)
    local slices = 3
    local curSlice = 1
    updateSpectrumFromPCM(playBuf, curSlice, slices)
    drawUI()

    if #speakers == 0 then
        local dur = math.max(0.05, #playBuf / 48000)
        local stepDur = dur / slices
        for s = 1, slices do
            if s > 1 then
                updateSpectrumFromPCM(playBuf, s, slices)
                drawUI()
            end
            local t = os.startTimer(stepDur)
            while true do
                local ev, p1 = os.pullEvent()
                if ev == "timer" and p1 == t then
                    break
                elseif ev == "jukebox_ctrl" then
                    if not state.running or not state.playing or state.paused or state.cmdQueue or state.seekTarget ~= nil then
                        return false
                    end
                end
            end
        end
        return true
    end

    local pending = {}
    for _, sp in ipairs(speakers) do
        local name = peripheral.getName(sp)
        local ok, accepted = pcall(sp.playAudio, playBuf, hwVol)
        if ok and not accepted then
            pending[name] = sp
        end
    end

    local retryTimer = next(pending) ~= nil and os.startTimer(0.5) or nil
    local animTimer  = next(pending) ~= nil and os.startTimer(0.10) or nil
    while next(pending) ~= nil do
        local ev, p1 = os.pullEvent()
        if ev == "speaker_audio_empty" and pending[p1] then
            local ok, accepted = pcall(pending[p1].playAudio, playBuf, hwVol)
            if not ok or accepted then
                pending[p1] = nil
            end
        elseif ev == "timer" and p1 == animTimer then
            curSlice = (curSlice % slices) + 1
            updateSpectrumFromPCM(playBuf, curSlice, slices)
            drawUI()
            animTimer = os.startTimer(0.10)
        elseif ev == "timer" and p1 == retryTimer then
            for name, sp in pairs(pending) do
                local ok, accepted = pcall(sp.playAudio, playBuf, hwVol)
                if not ok or accepted then
                    pending[name] = nil
                end
            end
            if next(pending) ~= nil then
                retryTimer = os.startTimer(0.5)
            end
        elseif ev == "jukebox_ctrl" then
            if not state.running or not state.playing or state.paused or state.cmdQueue or state.seekTarget ~= nil then
                return false
            end
        end
    end
    return true
end

local function waitIfPaused()
    while state.running and state.playing and state.paused and not state.cmdQueue and state.seekTarget == nil do
        os.pullEvent("jukebox_ctrl")
    end
    return state.running and state.playing and not state.cmdQueue
end

local function playDemoChime()
    local notes = { 261.63, 329.63, 392.00, 523.25, 392.00, 329.63, 440.00, 523.25 }
    local encoder = wirelessModem and dfpwm.make_encoder() or nil
    local sr = 48000
    local samplesPerNote = 18000
    local bytesPerNote = math.floor(samplesPerNote / 8)
    state.totalBytes = #notes * bytesPerNote
    state.posBytes = 0
    drawUI()
    broadcastState(false)

    local idx = 1
    while idx <= #notes do
        if state.seekTarget ~= nil then
            local target = math.max(0, math.min(state.totalBytes, math.floor(state.seekTarget)))
            state.seekTarget = nil
            idx = math.max(1, math.min(#notes, math.floor(target / bytesPerNote) + 1))
            state.posBytes = (idx - 1) * bytesPerNote
            drawUI()
            broadcastState(false)
        end
        if not waitIfPaused() then return false end
        if state.seekTarget ~= nil then
            -- 用户在暂停时拖动了进度条，回到循环顶部应用跳转
        else
            local freq = notes[idx]
            local pcm = {}
            for i = 1, samplesPerNote do
                local t = i / sr
                local env = math.min(1, i / 800) * math.max(0, 1 - i / samplesPerNote)
                pcm[i] = math.floor(math.sin(2 * math.pi * freq * t) * 90 * env)
            end
            state.posBytes = math.min(state.totalBytes, idx * bytesPerNote)
            if encoder then
                sendWireless({
                    kind  = "audio",
                    data  = encoder(pcm),
                    reset = (idx == 1),
                    title = "Synth Chime"
                })
            end
            if not playBufferOnSpeakers(pcm) then
                if state.seekTarget == nil then
                    if not waitIfPaused() then return false end
                end
            else
                idx = idx + 1
            end
        end
    end
    return true
end

local function parseHttpHeadersTotal(handle, reqOffset, respCode)
    local total = 0
    if handle and handle.getResponseHeaders then
        local ok, hdrs = pcall(handle.getResponseHeaders)
        if ok and type(hdrs) == "table" then
            for k, v in pairs(hdrs) do
                local lk = tostring(k):lower()
                if lk == "content-range" then
                    local t = tostring(v):match("/(%d+)")
                    if t then total = tonumber(t) or 0 end
                elseif lk == "content-length" and total == 0 then
                    local cl = tonumber(v) or 0
                    if cl > 0 then
                        total = (respCode == 206 and reqOffset > 0) and (reqOffset + cl) or cl
                    end
                end
            end
        end
    end
    return total
end

local function skipStreamBytes(handle, count)
    local rem = math.floor(count or 0)
    local stepCount = 0
    while rem > 0 and state.running and state.playing and not state.cmdQueue and state.seekTarget == nil do
        local n = math.min(16384, rem)
        local d = handle.read(n)
        if not d or #d == 0 then break end
        rem = rem - #d
        stepCount = stepCount + 1
        if stepCount % 8 == 0 then sleep(0) end
    end
    return count - rem
end

local function openSongStream(song, startByte, knownTotal)
    local off = math.max(0, math.floor(startByte or 0))
    if song.kind == "local" then
        local total = fs.exists(song.path) and fs.getSize(song.path) or (knownTotal or 0)
        if total > 0 and off >= total then off = math.max(0, total - CONFIG.CHUNK_SIZE) end
        local handle = fs.open(song.path, "rb")
        if not handle then return nil, total, 0, "File open error" end
        local actual = 0
        if off > 0 then
            if handle.seek then
                local ok = pcall(handle.seek, "set", off)
                actual = ok and off or skipStreamBytes(handle, off)
            else
                actual = skipStreamBytes(handle, off)
            end
        end
        return handle, total, actual, nil
    elseif song.kind == "url" then
        if not http then return nil, knownTotal or 0, 0, "HTTP disabled" end
        if knownTotal and knownTotal > 0 and off >= knownTotal then
            off = math.max(0, knownTotal - CONFIG.CHUNK_SIZE)
        end
        local hdrs = (off > 0) and { Range = "bytes=" .. off .. "-" } or nil
        local handle = http.get(song.url, hdrs, true)
        if not handle then return nil, knownTotal or 0, 0, "URL fetch failed" end
        local code = (handle.getResponseCode and handle.getResponseCode()) or 200
        local total = parseHttpHeadersTotal(handle, off, code)
        if total == 0 and knownTotal and knownTotal > 0 then total = knownTotal end
        local actual = off
        if off > 0 and code ~= 206 then
            actual = skipStreamBytes(handle, off)
        end
        return handle, total, actual, nil
    end
    return nil, 0, 0, "Unsupported track"
end

local function playDfpwmSong(song)
    if song.kind == "url" then
        state.status = "Connecting..."
        drawUI()
    end

    local initOff = state.seekTarget or 0
    state.seekTarget = nil
    local handle, total, actualOff, errMsg = openSongStream(song, initOff, 0)
    if not handle then
        state.status = errMsg or "Open failed"
        drawUI()
        return false
    end

    state.totalBytes = total
    state.posBytes = actualOff
    state.status = state.paused and "Paused" or "Playing"
    state.lastProgSync = os.clock()
    drawUI()
    broadcastState(false)

    local decoder = dfpwm.make_decoder()
    local isFirst = true
    local finishedNormally = true

    local function applyPendingSeek()
        local target = math.max(0, math.floor(state.seekTarget or 0))
        state.seekTarget = nil
        if state.totalBytes > 0 and target >= state.totalBytes then
            target = math.max(0, state.totalBytes - CONFIG.CHUNK_SIZE)
        end

        if song.kind == "local" and handle and handle.seek then
            local ok = pcall(handle.seek, "set", target)
            if ok then
                state.posBytes = target
                decoder = dfpwm.make_decoder()
                isFirst = true
                drawUI()
                broadcastState(false)
                return true
            end
        end

        pcall(handle.close)
        if song.kind == "url" then
            state.status = "Seeking..."
            drawUI()
        end
        local nh, nt, na, nerr = openSongStream(song, target, state.totalBytes)
        if not nh then
            state.status = nerr or "Seek failed"
            drawUI()
            return false
        end
        handle = nh
        if nt and nt > 0 then state.totalBytes = nt end
        state.posBytes = na
        state.status = state.paused and "Paused" or "Playing"
        decoder = dfpwm.make_decoder()
        isFirst = true
        drawUI()
        broadcastState(false)
        return true
    end

    while state.running and state.playing and not state.cmdQueue do
        if state.seekTarget ~= nil then
            if not applyPendingSeek() then
                finishedNormally = false
                break
            end
        end

        if not waitIfPaused() then
            finishedNormally = false
            break
        end

        if state.seekTarget ~= nil then
            if not applyPendingSeek() then
                finishedNormally = false
                break
            end
        else
            local chunk = handle.read(CONFIG.CHUNK_SIZE)
            if not chunk or #chunk == 0 then break end
            state.posBytes = state.posBytes + #chunk

            if wirelessModem then
                sendWireless({
                    kind  = "audio",
                    data  = chunk,
                    reset = isFirst,
                    title = song.name
                })
                local now = os.clock()
                if now - (state.lastProgSync or 0) >= 1.0 then
                    state.lastProgSync = now
                    broadcastState(false)
                end
            end
            isFirst = false

            local buffer = decoder(chunk)
            local ok = playBufferOnSpeakers(buffer)
            if not ok then
                if state.seekTarget ~= nil then
                    if not applyPendingSeek() then
                        finishedNormally = false
                        break
                    end
                elseif not waitIfPaused() then
                    finishedNormally = false
                    break
                end
            end
        end
    end

    if handle then pcall(handle.close) end
    return finishedNormally
end

local function pickNextSongIdx()
    local vis = getVisibleSongIndices()
    if #vis == 0 then return 1 end
    local mode = PLAY_MODES[state.modeIdx]
    if mode == "ONE" then
        return state.playingIdx
    elseif mode == "RND" and #vis > 1 then
        local nxt = state.playingIdx
        local tries = 0
        while nxt == state.playingIdx and tries < 12 do
            nxt = vis[math.random(1, #vis)]
            tries = tries + 1
        end
        return nxt
    else
        local pos = 0
        for vi, idx in ipairs(vis) do
            if idx == state.playingIdx then pos = vi break end
        end
        if pos == 0 then return vis[1] end
        return vis[(pos % #vis) + 1]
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
                    state.posBytes = 0
                    state.totalBytes = 0
                    state.seekTarget = nil
                    state.draggingSeek = false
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
                state.posBytes = 0
                state.totalBytes = 0
                state.seekTarget = nil
                state.draggingSeek = false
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
    elseif action == "seek" then
        local ratio = tonumber(arg)
        if ratio and state.playing and (state.totalBytes or 0) > 0 then
            ratio = math.max(0, math.min(1, ratio))
            local target = math.floor(ratio * state.totalBytes)
            state.seekTarget = target
            state.posBytes = target
            stopAllSpeakers()
            sendWireless({ kind = "stop" })
            drawUI()
            broadcastState(false)
            os.queueEvent("jukebox_ctrl")
        end
    elseif action == "prev" then
        local vis = getVisibleSongIndices()
        if #vis > 0 then
            local pos = 1
            for vi, idx in ipairs(vis) do
                if idx == state.playingIdx then pos = vi break end
            end
            local prevIdx = vis[((pos - 2) % #vis) + 1]
            queueHostCmd("play", prevIdx)
        end
    elseif action == "next" then
        local vis = getVisibleSongIndices()
        if #vis > 0 then
            local pos = 0
            for vi, idx in ipairs(vis) do
                if idx == state.playingIdx then pos = vi break end
            end
            local nextIdx = vis[(pos % #vis) + 1]
            queueHostCmd("play", nextIdx)
        end
    elseif action == "vol_dn" then
        state.volume = math.max(0.1, math.floor((state.volume - 0.3) * 10 + 0.5) / 10)
        drawUI()
        broadcastState(false)
    elseif action == "vol_up" then
        state.volume = math.min(6.0, math.floor((state.volume + 0.3) * 10 + 0.5) / 10)
        drawUI()
        broadcastState(false)
    elseif action == "vol_set" then
        local v = tonumber(arg)
        if v then
            state.volume = math.max(0.1, math.min(6.0, math.floor(v * 10 + 0.5) / 10))
            drawUI()
            broadcastState(false)
        end
    elseif action == "mode" then
        state.modeIdx = (state.modeIdx % #PLAY_MODES) + 1
        drawUI()
        broadcastState(false)
    elseif action == "speed" then
        state.speedIdx = (state.speedIdx % #SPEED_PRESETS) + 1
        drawUI()
        broadcastState(false)
    elseif action == "scan" then
        scanPeripherals()
        loadSongs()
        state.status = "Rescanned"
        drawUI()
        broadcastState(true)
    elseif action == "prev_p" then
        if #state.folders > 1 and state.listView == "folders" then
            state.folderPage = math.max(1, (state.folderPage or 1) - 1)
        else
            state.page = math.max(1, state.page - 1)
        end
        drawUI()
    elseif action == "next_p" then
        if #state.folders > 1 and state.listView == "folders" then
            state.folderPage = (state.folderPage or 1) + 1
        else
            state.page = state.page + 1
        end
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
        buffers = {}
        applyAllPalettes()
        if monitor then
            pcall(function()
                monitor.setBackgroundColor(colors.black)
                monitor.clear()
            end)
        end
        pcall(function()
            term.current().setBackgroundColor(colors.black)
            term.current().clear()
        end)
        drawUI()
        return
    elseif id == "wave_egg" then
        local now = os.clock()
        if now - (state.waveTapTime or 0) <= 1.2 then
            state.waveTapCnt = (state.waveTapCnt or 0) + 1
        else
            state.waveTapCnt = 1
        end
        state.waveTapTime = now
        if state.waveTapCnt >= 3 then
            state.waveTapCnt = 0
            state.waveStyle = ((state.waveStyle or 1) % 3) + 1
            state.waveBadgeUntil = now + 1.8
            drawUI()
        end
        return
    elseif id == "title_egg" then
        local now = os.clock()
        if now - (state.titleTapTime or 0) <= 2.0 then
            state.titleTapCnt = (state.titleTapCnt or 0) + 1
        else
            state.titleTapCnt = 1
        end
        state.titleTapTime = now
        if state.titleTapCnt >= 5 then
            state.titleTapCnt = 0
            local mottosCN = {
                "This world is way too gentle.",
                "少即是多 · 48kHz",
                "黄铜与波形永不过时",
                "形式追随功能"
            }
            local mottosEN = {
                "This world is way too gentle.",
                "48kHz Pure Restraint",
                "Brass & Waves Forever",
                "Form follows function."
            }
            local pool = CONFIG.ENABLE_CN_UI and mottosCN or mottosEN
            state.eggIdx = ((state.eggIdx or 0) % #pool) + 1
            state.eggMsg = pool[state.eggIdx]
            state.eggUntil = now + 4.0
            drawUI()
        end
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
    elseif id == "fld_back" then
        if #state.folders > 1 then
            state.listView = "folders"
            drawUI()
        end
        return
    elseif id == "fld_prev" then
        cycleFolder(-1)
        state.listView = "songs"
        drawUI()
        return
    elseif id == "fld_next" then
        cycleFolder(1)
        state.listView = "songs"
        drawUI()
        return
    elseif id:sub(1, 9) == "fld_open_" then
        local fi = tonumber(id:sub(10))
        if fi and state.folders[fi] then
            state.folderFilter = state.folders[fi]
            state.listView = "songs"
            state.page = 1
            local vis = getVisibleSongIndices()
            if #vis > 0 then state.selectedIdx = vis[1] end
            drawUI()
        end
        return
    elseif id:sub(1, 8) == "fld_set_" then
        local fi = tonumber(id:sub(9))
        if fi and state.folders[fi] then
            state.folderFilter = state.folders[fi]
            state.listView = "songs"
            state.page = 1
            local vis = getVisibleSongIndices()
            if #vis > 0 then state.selectedIdx = vis[1] end
            drawUI()
        end
        return
    end

    if role == "receiver" then
        if id == "vol_dn" then
            state.volume = math.max(0.1, math.floor((state.volume - 0.3) * 10 + 0.5) / 10)
        elseif id == "vol_up" then
            state.volume = math.min(6.0, math.floor((state.volume + 0.3) * 10 + 0.5) / 10)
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
local function calcSeekRatio(x, bar)
    if not bar or bar.x2 <= bar.x1 then return 0 end
    return math.max(0, math.min(1, (x - bar.x1) / (bar.x2 - bar.x1)))
end

local function commitSeekRatio(ratio)
    ratio = math.max(0, math.min(1, tonumber(ratio) or 0))
    if role == "remote" then
        if state.playing and (state.totalBytes or 0) > 0 then
            state.posBytes = math.floor(ratio * state.totalBytes)
            drawUI()
        end
        sendWireless({ kind = "cmd", action = "seek", arg = ratio })
    else
        handleHostAction("seek", ratio)
    end
end

local function commitVolRatio(ratio, winMin)
    ratio = math.max(0, math.min(1, tonumber(ratio) or 0))
    local basePct = tonumber(winMin) or 0
    local targetPct = math.max(3, math.min(200, basePct + ratio * 100))
    local v = math.max(0.1, math.min(6.0, math.floor((targetPct / 100 * 3.0) * 10 + 0.5) / 10))
    if role == "remote" then
        state.volume = v
        drawUI()
        sendWireless({ kind = "cmd", action = "vol_set", arg = v })
    elseif role == "receiver" then
        state.volume = v
        drawUI()
    else
        handleHostAction("vol_set", v)
    end
end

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
                        if b.id == "seek_bar" then
                            if state.playing and (state.totalBytes or 0) > 0 then
                                commitSeekRatio(calcSeekRatio(p2, b))
                            end
                        elseif b.id == "vol_bar" then
                            commitVolRatio(calcSeekRatio(p2, b), b.winMin)
                        else
                            local now = os.clock()
                            local debounce = CONFIG.TOUCH_DEBOUNCE or 0.16
                            if not state.lastTouch[b.id] or (now - state.lastTouch[b.id]) >= debounce then
                                state.lastTouch[b.id] = now
                                handleButtonClick(b.id)
                            end
                        end
                        break
                    end
                end
            end
        elseif ev == "mouse_click" then
            for _, b in ipairs(state.termBtns) do
                if p2 >= b.x1 and p2 <= b.x2 and p3 >= b.y1 and p3 <= b.y2 then
                    if b.id == "seek_bar" then
                        if state.playing and (state.totalBytes or 0) > 0 then
                            state.draggingSeek = true
                            state.dragBar = { x1 = b.x1, x2 = b.x2 }
                            state.dragRatio = calcSeekRatio(p2, state.dragBar)
                            drawUI()
                        end
                    elseif b.id == "vol_bar" then
                        state.draggingVol = true
                        state.dragVolBar = { x1 = b.x1, x2 = b.x2, winMin = b.winMin }
                        commitVolRatio(calcSeekRatio(p2, state.dragVolBar), state.dragVolBar.winMin)
                    else
                        handleButtonClick(b.id)
                    end
                    break
                end
            end
        elseif ev == "mouse_drag" then
            if state.draggingSeek and state.dragBar then
                state.dragRatio = calcSeekRatio(p2, state.dragBar)
                drawUI()
            elseif state.draggingVol and state.dragVolBar then
                commitVolRatio(calcSeekRatio(p2, state.dragVolBar), state.dragVolBar.winMin)
            end
        elseif ev == "mouse_up" then
            if state.draggingSeek then
                local r = state.dragRatio
                state.draggingSeek = false
                state.dragBar = nil
                commitSeekRatio(r)
            end
            if state.draggingVol then
                state.draggingVol = false
                state.dragVolBar = nil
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
            elseif p1 == keys.g then
                state.waveStyle = ((state.waveStyle or 1) % 3) + 1
                state.waveBadgeUntil = os.clock() + 1.8
                drawUI()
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
                if msg.totalBytes ~= nil then state.totalBytes = msg.totalBytes end
                if msg.posBytes ~= nil and not state.draggingSeek then state.posBytes = msg.posBytes end
                if msg.songs then
                    state.songs = msg.songs
                    rebuildFolders(false)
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
                    local pcm = applyPcmBoost(rxDecoder(msg.data), state.volume)
                    local hwVol = math.min(3.0, state.volume)
                    updateSpectrumFromPCM(pcm)
                    drawUI()
                    for _, sp in ipairs(speakers) do
                        pcall(sp.playAudio, pcm, hwVol)
                    end
                end
            end
        end
    end
end

-- ============================================================
-- [9.5 克制版故障解码开机动画 (ctOS x Material You)]
-- ============================================================
local function splitUtf8Chars(s)
    local out = {}
    local i = 1
    while true do
        local b = s:byte(i)
        if not b then break end
        local step = (b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4))
        table.insert(out, s:sub(i, i + step - 1))
        i = i + step
    end
    return out
end

local function runBootAnimation()
    local glyphs = { "#", "/", "%", "_", ":", "|", "-", "=", "+" }
    local titleStr = CONFIG.ENABLE_CN_UI and "Pixel 音乐" or "PIXEL AUDIO"
    local titleChars = splitUtf8Chars(titleStr)
    local specStr = wirelessModem
        and ("48kHz DFPWM  CH:" .. tostring(CONFIG.WIRELESS_CHANNEL))
        or ("48kHz DFPWM  " .. tostring(#state.songs) .. " TRK")
    local totalFrames = 18

    local function drawBootFrame(win, w, h, frame)
        win.setBackgroundColor(colors.black)
        win.setTextColor(colors.white)
        win.clear()

        local midY = math.floor(h / 2)
        local boxW = math.min(w - 2, math.max(20, math.floor(w * 0.78)))
        local bx = math.floor((w - boxW) / 2) + 1

        -- 1. 顶部与底部极细信号扫描线（前 4 帧与第 15 帧微故障闪现）
        if frame <= 4 or frame == 15 then
            local sy1 = math.max(1, midY - 3 + (frame % 3))
            local sy2 = math.min(h, midY + 3 - (frame % 2))
            local seg1 = {}
            for k = 1, boxW do
                seg1[k] = ((k + frame * 3) % 5 == 0) and glyphs[((k + frame) % #glyphs) + 1] or " "
            end
            drawText(win, bx, sy1, table.concat(seg1), (frame % 2 == 0) and colors.cyan or colors.lightGray, colors.black)
            if frame == 2 or frame == 15 then
                local gx = bx + ((frame * 5) % math.max(1, boxW - 6))
                drawText(win, gx, sy2, "///", colors.red, colors.black)
            end
        end

        -- 2. 极简上下细线框（第 3 帧起定格）
        if frame >= 3 then
            local lineCol = (frame == 15) and colors.cyan or colors.gray
            local bar = string.rep("\140", boxW)
            drawText(win, bx, math.max(1, midY - 2), bar, lineCol, colors.black)
            drawText(win, bx, math.min(h, midY + 3), bar, lineCol, colors.black)
        end

        -- 3. 主标题逐字解密定格（第 4..14 帧）
        if frame >= 4 then
            local lockCnt = math.floor(((frame - 3) / 10) * #titleChars)
            if frame >= 14 then lockCnt = #titleChars end
            local shiftX = (frame == 15) and 1 or 0
            local dispW = 2 + utf8Width(titleStr)
            local tx = math.max(2, math.floor((w - dispW) / 2) + 1 + shiftX)

            -- 音符徽标
            drawText(win, tx, midY, "\14", (frame == 15) and colors.cyan or colors.lime, colors.black)
            local cx = tx + 2
            for idx, ch in ipairs(titleChars) do
                local cw = (ch:byte(1) < 128) and 1 or (CONFIG.CN_CHAR_WIDTH or 2)
                if idx <= lockCnt then
                    local fg = (frame == 15 and idx == lockCnt) and colors.red or colors.white
                    drawText(win, cx, midY, ch, fg, colors.black)
                else
                    local g = glyphs[((idx * 7 + frame * 3) % #glyphs) + 1]
                    drawText(win, cx, midY, g, colors.cyan, colors.black)
                end
                cx = cx + cw
            end
        end

        -- 4. 副标题规格信息与底部细刻度进度（第 8 帧起）
        if frame >= 8 then
            local sx = math.max(2, math.floor((w - #specStr) / 2) + 1)
            local showLen = math.min(#specStr, math.floor(((frame - 7) / 7) * #specStr))
            local sTxt = specStr:sub(1, showLen)
            drawText(win, sx, midY + 1, sTxt, (frame >= 16) and colors.brown or colors.cyan, colors.black, boxW)

            local pW = math.min(boxW - 4, 18)
            local px = math.floor((w - pW) / 2) + 1
            local filled = math.min(pW, math.floor((frame / totalFrames) * pW + 0.5))
            for i = 1, pW do
                local col = (i <= filled) and ((frame == 15 and i == filled) and colors.red or colors.lime) or colors.lightGray
                drawText(win, px + i - 1, midY + 2, "`", col, colors.black)
            end
        end
    end

    local function renderBootAll(frame)
        if monitor and CONFIG.MONITOR_ONLY then
            renderTo("monitor", monitor, function(win, w, h) drawBootFrame(win, w, h, frame) end)
        else
            renderTo("term", term, function(win, w, h) drawBootFrame(win, w, h, frame) end)
            if monitor then
                renderTo("monitor", monitor, function(win, w, h) drawBootFrame(win, w, h, frame) end)
            end
        end
    end

    for f = 1, totalFrames do
        renderBootAll(f)
        if f == 14 and #speakers > 0 and speakers[1].playSound then
            pcall(speakers[1].playSound, "minecraft:block.note_block.bit", 0.22, 1.2)
        elseif f == 16 and #speakers > 0 and speakers[1].playSound then
            pcall(speakers[1].playSound, "minecraft:block.note_block.bit", 0.22, 1.6)
        end
        local waitDur = (f == totalFrames) and 0.26 or 0.06
        local t = os.startTimer(waitDur)
        while true do
            local ev, p1 = os.pullEvent()
            if ev == "timer" and p1 == t then
                break
            elseif ev == "key" or ev == "mouse_click" or ev == "monitor_touch" then
                return
            end
        end
    end
end

-- ============================================================
-- [10. 启动入口]
-- ============================================================
applyAllPalettes()
runBootAnimation()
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
