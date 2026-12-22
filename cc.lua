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
            [colors.black]     = 0x121316, -- 深炭黑画布底色
            [colors.gray]      = 0x1C1E23, -- 炭灰卡片容器
            [colors.lightGray] = 0x282B33, -- 浮起按钮 / 滑轨底槽
            [colors.brown]     = 0x9196A1, -- 次级柔和中性灰字
            [colors.white]     = 0xECEAE4, -- 柔和暖白主字
            [colors.blue]      = 0x2C2822, -- 选中行暖铜暗底
            [colors.green]     = 0x2A1F0B, -- 主按钮深古铜高对比字
            [colors.lime]      = 0xD9B97A, -- 柔和拉丝黄铜金主强调色
            [colors.cyan]      = 0x8CB9BF, -- 低饱和青灰点缀
            [colors.lightBlue] = 0x707A8A, -- 柔和轮廓灰蓝
            [colors.yellow]    = 0xE5CF9B, -- 柔和香槟金高亮
            [colors.orange]    = 0xD49A6A, -- 柔和暖琥珀
            [colors.red]       = 0xE07A7A, -- 柔和珊瑚红（仅超百增压/警告）
            [colors.pink]      = 0xD89BA6, -- 柔和频谱峰值玫瑰粉
            [colors.purple]    = 0xA698C4, -- 低饱和烟紫
            [colors.magenta]   = 0xBDB2D4, -- 柔和淡紫
        }
    },
    {
        name = "Auto",
        cn   = "随歌",
        auto = true,
        palette = {
            [colors.black]     = 0x121316,
            [colors.gray]      = 0x1C1E23,
            [colors.lightGray] = 0x282B33,
            [colors.brown]     = 0x9196A1,
            [colors.white]     = 0xECEAE4,
            [colors.blue]      = 0x2C2822,
            [colors.green]     = 0x2A1F0B,
            [colors.lime]      = 0xD9B97A,
            [colors.cyan]      = 0x8CB9BF,
            [colors.lightBlue] = 0x707A8A,
            [colors.yellow]    = 0xE5CF9B,
            [colors.orange]    = 0xD49A6A,
            [colors.red]       = 0xE07A7A,
            [colors.pink]      = 0xD89BA6,
            [colors.purple]    = 0xA698C4,
            [colors.magenta]   = 0xBDB2D4,
        }
    },
    {
        name = "Neon",
        cn   = "霓虹黄铜",
        colorful = true,
        palette = {
            [colors.black]     = 0x11151C, -- 经典深黑蓝底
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
    folderFilterRecursive = false,
    browsePath  = "",        -- 多级目录当前路径："" = 根目录，"歌手" = 歌手目录，"歌手/专辑" = 专辑目录
    dirEntries  = {},        -- 当前目录层级的展示条目缓存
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
    waveStyle   = 1,    -- 1=经典柱状, 2=对称声波(Mirror), 3=极简浮光(Zen), 4=实时示波(Scope)
    waveTapCnt  = 0,
    waveTapTime = 0,
    waveBadgeUntil = 0,
    oscWave     = {},   -- 实时音频示波波形缓冲 (-1.0 .. 1.0)
    titleTapCnt = 0,
    titleTapTime = 0,
    eggMsg      = nil,
    eggUntil    = 0,
    eggIdx      = 0,
    -- v2.0 弹性频谱 / 节拍呼吸 / 0.5s 调色板渐变 / 滑动过渡状态
    specVel     = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
    peakHold    = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
    beatPulse   = 0,
    lastPalSong = "",
    palFrom     = nil,
    palCur      = nil,
    palTarget   = nil,
    palMorphStart = 0,
    palMorphDur = 0.50,
    palMorphing = false,
    listSlide   = { active = false, start = 0, dur = 0.28, dir = 1, from = "folders", to = "folders" },
    pocketSlide = { active = false, start = 0, dur = 0.28, dir = 1, from = "player", to = "player" },
    animPhase   = 0
}

local ALL_CC_COLORS = {
    colors.white, colors.orange, colors.magenta, colors.lightBlue,
    colors.yellow, colors.lime, colors.pink, colors.gray,
    colors.lightGray, colors.cyan, colors.purple, colors.blue,
    colors.brown, colors.green, colors.red, colors.black
}

local function hashString(str)
    local h = 5381
    str = tostring(str or "Pixel")
    for i = 1, #str do
        h = (h * 33 + str:byte(i)) % 2147483647
    end
    return h
end

local function hexToRgb(hex)
    hex = hex or 0
    local r = math.floor(hex / 65536) % 256
    local g = math.floor(hex / 256) % 256
    local b = hex % 256
    return r, g, b
end

local function rgbToHex(r, g, b)
    r = math.max(0, math.min(255, math.floor(r + 0.5)))
    g = math.max(0, math.min(255, math.floor(g + 0.5)))
    b = math.max(0, math.min(255, math.floor(b + 0.5)))
    return r * 65536 + g * 256 + b
end

local function hslToHex(h, s, l)
    h = ((h % 360) + 360) % 360
    s = s / 100
    l = l / 100
    local a = s * math.min(l, 1 - l)
    local function f(n)
        local k = (n + h / 30) % 12
        return l - a * math.max(-1, math.min(k - 3, math.min(9 - k, 1)))
    end
    return rgbToHex(f(0) * 255, f(8) * 255, f(4) * 255)
end

-- 根据歌名确定性生成 Material 3 深色 16 色调色板（同一首歌永远同一套配色）
local function buildSongPalette(title)
    if not title or title == "" or title == "-" then
        return THEMES[1].palette -- 待机时回归克制黄铜黑
    end
    local h = hashString(title)
    local baseHue = h % 360
    local tertHue = (baseHue + 48) % 360
    local compHue = (baseHue + 180) % 360
    return {
        [colors.black]     = hslToHex(baseHue, 14, 7),
        [colors.gray]      = hslToHex(baseHue, 15, 12),
        [colors.lightGray] = hslToHex(baseHue, 16, 18),
        [colors.brown]     = hslToHex(baseHue, 12, 60),
        [colors.white]     = hslToHex(baseHue, 16, 92),
        [colors.blue]      = hslToHex(baseHue, 24, 22),
        [colors.green]     = hslToHex(baseHue, 48, 13),
        [colors.lime]      = hslToHex(baseHue, 62, 74),
        [colors.cyan]      = hslToHex(tertHue, 45, 68),
        [colors.lightBlue] = hslToHex(baseHue, 22, 48),
        [colors.yellow]    = hslToHex(baseHue, 58, 82),
        [colors.orange]    = hslToHex(tertHue, 54, 65),
        [colors.red]       = 0xE27272,
        [colors.pink]      = hslToHex(compHue, 50, 76),
        [colors.purple]    = hslToHex((baseHue + 280) % 360, 34, 68),
        [colors.magenta]   = hslToHex((baseHue + 310) % 360, 38, 76),
    }
end

local function getActiveTargetPalette()
    local themeObj = THEMES[state.themeIdx] or THEMES[1]
    if themeObj.auto then
        local curSong = state.songs[state.playingIdx]
        local title = (state.playing and (curSong and curSong.name or state.nowTitle)) or ""
        return buildSongPalette(title)
    end
    return themeObj.palette
end

local function copyPalette(pal)
    local out = {}
    for _, col in ipairs(ALL_CC_COLORS) do
        out[col] = pal[col] or 0
    end
    return out
end

local function pushPaletteToTarget(target, pal, beatBoost)
    if not target or not target.isColor or not target.isColor() then return end
    if not target.setPaletteColor then return end
    for _, col in ipairs(ALL_CC_COLORS) do
        local hex = pal[col]
        if hex then
            if beatBoost and beatBoost > 0.005 and (col == colors.lime or col == colors.pink) then
                local r, g, b = hexToRgb(hex)
                local m = 1 + beatBoost * 0.14
                hex = rgbToHex(r * m, g * m, b * m)
            end
            pcall(target.setPaletteColor, col, hex)
        end
    end
end

local function pushPaletteSynced(pal, beatBoost)
    if not (monitor and CONFIG.MONITOR_ONLY) then
        local tb = buffers and buffers["term"]
        if tb and tb.win then pushPaletteToTarget(tb.win, pal, beatBoost) end
        pushPaletteToTarget(term.current(), pal, beatBoost)
    end
    if monitor then
        local mb = buffers and buffers["monitor"]
        if mb and mb.win then pushPaletteToTarget(mb.win, pal, beatBoost) end
        pushPaletteToTarget(monitor, pal, beatBoost)
    end
end

local function applyPalette(target)
    local pal = state.palCur or getActiveTargetPalette()
    pushPaletteToTarget(target, pal, 0)
    if buffers then
        for _, b in pairs(buffers) do
            if b and b.target == target and b.win then
                pushPaletteToTarget(b.win, pal, 0)
            end
        end
    end
end

local function restorePalette(target)
    if not target or not target.isColor or not target.isColor() then return end
    if not target.setPaletteColor or not target.nativePaletteColor then return end
    for _, col in ipairs(ALL_CC_COLORS) do
        pcall(function()
            target.setPaletteColor(col, target.nativePaletteColor(col))
        end)
    end
end

local function triggerPaletteMorph(instant)
    local targetPal = getActiveTargetPalette()
    if instant or not state.palCur then
        state.palCur = copyPalette(targetPal)
        state.palFrom = copyPalette(targetPal)
        state.palTarget = copyPalette(targetPal)
        state.palMorphing = false
        applyPalette(term.current())
        if monitor then applyPalette(monitor) end
    else
        state.palFrom = copyPalette(state.palCur)
        state.palTarget = copyPalette(targetPal)
        state.palMorphStart = os.clock()
        state.palMorphing = true
    end
end

local function applyAllPalettes()
    triggerPaletteMorph(true)
end

local function stepPaletteAnim(nowClock)
    local isLive = (state.playing and not state.paused)
    local changed = false
    if state.palMorphing and state.palFrom and state.palTarget then
        local p = math.min(1, math.max(0, (nowClock - state.palMorphStart) / (state.palMorphDur or 0.50)))
        local ease = 1 - ((1 - p) ^ 3)
        state.palCur = state.palCur or {}
        for _, col in ipairs(ALL_CC_COLORS) do
            local r1, g1, b1 = hexToRgb(state.palFrom[col])
            local r2, g2, b2 = hexToRgb(state.palTarget[col])
            state.palCur[col] = rgbToHex(r1 + (r2 - r1) * ease, g1 + (g2 - g1) * ease, b1 + (b2 - b1) * ease)
        end
        if p >= 1 then state.palMorphing = false end
        changed = true
    end
    local boost = isLive and (state.beatPulse or 0) or 0
    local hadBoost = (state._lastBoost or 0) > 0.01
    if changed or boost > 0.01 or hadBoost then
        local pal = state.palCur or getActiveTargetPalette()
        pushPaletteSynced(pal, (boost > 0.01) and boost or 0)
        state._lastBoost = (boost > 0.01) and boost or 0
    end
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
            monitor.setTextScale(0.5)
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
        state.browsePath = ""
        state.folderFilterRecursive = false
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

local function folderLastSeg(f)
    if not f or f == "" or f == "ALL" then return tr("All", "全部") end
    if f == "Default" then return tr("Default", "默认") end
    return f:match("([^/]+)$") or f
end

local function folderParentPath(p)
    if not p or p == "" then return "" end
    return p:match("^(.+)/[^/]+$") or ""
end

local function folderDisplayName(f)
    if not f or f == "ALL" then return tr("All", "全部") end
    if f == "Default" then return tr("Default", "默认") end
    return folderLastSeg(f)
end

local function isSongInFolderPath(songFolder, targetPath, recursive)
    local sf = songFolder or "Default"
    if not targetPath or targetPath == "ALL" or targetPath == "" then return true end
    if sf == targetPath then return true end
    if recursive and sf:sub(1, #targetPath + 1) == (targetPath .. "/") then return true end
    return false
end

-- 构建任意层级目录（如 根目录 -> 歌手 -> 专辑）的子目录条目列表
local function getBrowseEntries(bp)
    bp = bp or ""
    local subCounts = {}
    local subHasChildren = {}
    local subOrder = {}
    local directCount = 0
    local totalUnder = 0
    local defaultCount = 0

    local prefix = (bp ~= "") and (bp .. "/") or ""
    local pLen = #prefix

    for _, s in ipairs(state.songs) do
        local sf = s.folder or "Default"
        if bp == "" then
            totalUnder = totalUnder + 1
            if sf == "Default" then
                defaultCount = defaultCount + 1
            else
                local slash = sf:find("/", 1, true)
                local top = slash and sf:sub(1, slash - 1) or sf
                if not subCounts[top] then
                    subCounts[top] = 0
                    table.insert(subOrder, top)
                end
                subCounts[top] = subCounts[top] + 1
                if slash then subHasChildren[top] = true end
            end
        else
            if sf == bp then
                directCount = directCount + 1
                totalUnder = totalUnder + 1
            elseif sf:sub(1, pLen) == prefix then
                totalUnder = totalUnder + 1
                local rest = sf:sub(pLen + 1)
                local slash = rest:find("/", 1, true)
                local childSeg = slash and rest:sub(1, slash - 1) or rest
                local childPath = bp .. "/" .. childSeg
                if not subCounts[childPath] then
                    subCounts[childPath] = 0
                    table.insert(subOrder, childPath)
                end
                subCounts[childPath] = subCounts[childPath] + 1
                if slash then subHasChildren[childPath] = true end
            end
        end
    end

    table.sort(subOrder, function(a, b) return a:lower() < b:lower() end)
    local entries = {}
    if bp == "" then
        table.insert(entries, { kind = "all", path = "ALL", label = tr("All Tracks", "全部歌曲"), count = totalUnder, recursive = true })
        for _, path in ipairs(subOrder) do
            table.insert(entries, {
                kind = subHasChildren[path] and "dir" or "leaf",
                path = path,
                label = folderLastSeg(path),
                count = subCounts[path] or 0,
                hasSub = subHasChildren[path] == true,
            })
        end
        if defaultCount > 0 and #subOrder > 0 then
            table.insert(entries, { kind = "leaf", path = "Default", label = tr("Default", "默认"), count = defaultCount, hasSub = false })
        end
    else
        if #subOrder > 0 and totalUnder > 0 then
            table.insert(entries, {
                kind = "all_here",
                path = bp,
                label = tr("All: ", "全部 · ") .. folderLastSeg(bp),
                count = totalUnder,
                recursive = true,
            })
        end
        for _, path in ipairs(subOrder) do
            table.insert(entries, {
                kind = subHasChildren[path] and "dir" or "leaf",
                path = path,
                label = folderLastSeg(path),
                count = subCounts[path] or 0,
                hasSub = subHasChildren[path] == true,
            })
        end
        if directCount > 0 and #subOrder > 0 then
            table.insert(entries, {
                kind = "direct_here",
                path = bp,
                label = tr("Singles", "单曲/直属"),
                count = directCount,
                recursive = false,
            })
        end
    end
    state.dirEntries = entries
    return entries
end

local function getVisibleSongIndices()
    local vis = {}
    for i, s in ipairs(state.songs) do
        if state.folderFilter == "ALL" or isSongInFolderPath(s.folder, state.folderFilter, state.folderFilterRecursive) then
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

-- 真实 16 频段 Goertzel 频域分析引擎（55Hz 超低音 ~ 11.2kHz 高频镲片）
-- 低中频(1..6) 8x 抗混叠降采样 (fs=6000Hz, N=192, Δf=31.25Hz) 精准分离底鼓与贝斯
-- 中高频(7..16) 2x 降采样 (fs=24000Hz, N=160, 6.7ms 瞬态窗) 捕捉军鼓、人声与高频细节
local GZ_N_LOW = 192
local GZ_N_HI  = 160
local GZ_HANN_LOW, GZ_HANN_HI = {}, {}
for i = 1, GZ_N_LOW do
    GZ_HANN_LOW[i] = 0.5 * (1 - math.cos(2 * math.pi * (i - 1) / (GZ_N_LOW - 1)))
end
for i = 1, GZ_N_HI do
    GZ_HANN_HI[i] = 0.5 * (1 - math.cos(2 * math.pi * (i - 1) / (GZ_N_HI - 1)))
end

local GZ_BANDS = {
    { f = 55,    low = true,  gain = 0.90 },
    { f = 85,    low = true,  gain = 0.95 },
    { f = 130,   low = true,  gain = 1.05 },
    { f = 200,   low = true,  gain = 1.15 },
    { f = 310,   low = true,  gain = 1.25 },
    { f = 480,   low = true,  gain = 1.38 },
    { f = 720,   low = false, gain = 1.50 },
    { f = 1050,  low = false, gain = 1.65 },
    { f = 1500,  low = false, gain = 1.85 },
    { f = 2100,  low = false, gain = 2.05 },
    { f = 2900,  low = false, gain = 2.30 },
    { f = 4000,  low = false, gain = 2.55 },
    { f = 5400,  low = false, gain = 2.85 },
    { f = 7200,  low = false, gain = 3.15 },
    { f = 9200,  low = false, gain = 3.45 },
    { f = 11200, low = false, gain = 3.80 },
}
for _, bd in ipairs(GZ_BANDS) do
    local fs = bd.low and 6000 or 24000
    bd.coeff = 2 * math.cos(2 * math.pi * bd.f / fs)
end

local activeVizBuf = nil
local specAgcPeak = 18.0
local prevBassEnergy = 0

local function clearSpectrum()
    activeVizBuf = nil
    specAgcPeak = 18.0
    prevBassEnergy = 0
    for i = 1, #state.spectrum do
        state.spectrum[i] = 0
        state.specVel[i] = 0
        state.peaks[i] = 0
        state.peakHold[i] = 0
    end
    state.beatPulse = 0
    for i = 1, 64 do
        state.oscWave[i] = 0
    end
end

local function updateSpectrumFromPCM(buffer, sliceIdx, sliceTotal)
    local n = #buffer
    local bars = #state.spectrum
    if n < 64 then return end
    local sTotal = math.max(1, sliceTotal or 1)
    local sIdx = math.max(1, math.min(sTotal, sliceIdx or 1))
    local sliceLen = math.floor(n / sTotal)
    local baseStart = (sIdx - 1) * sliceLen + 1
    local baseEnd = (sIdx == sTotal) and n or (baseStart + sliceLen - 1)
    local span = baseEnd - baseStart + 1
    if span < 64 then
        baseStart, baseEnd, span = 1, n, n
    end

    local midPt = baseStart + math.floor(span * 0.5)

    -- 1) 提取低频窗口（8x 降采样 + 4 点均值低通抗混叠，加 Hann 窗）
    local lowSpan = GZ_N_LOW * 8
    local lowStart = math.max(1, math.min(n - lowSpan + 1, midPt - math.floor(lowSpan * 0.5)))
    local xLow = {}
    local nLow = 0
    local lowDc = 0
    for i = 1, GZ_N_LOW do
        local p = lowStart + (i - 1) * 8
        if p + 3 > n then break end
        local v = ((buffer[p] or 0) + (buffer[p + 1] or 0) + (buffer[p + 2] or 0) + (buffer[p + 3] or 0)) * 0.25
        lowDc = lowDc + v
        xLow[i] = v
        nLow = i
    end
    if nLow > 0 then
        lowDc = lowDc / nLow
        for i = 1, nLow do xLow[i] = (xLow[i] - lowDc) * GZ_HANN_LOW[i] end
    end

    -- 2) 提取中高频窗口（2x 降采样，加 Hann 窗）
    local hiSpan = GZ_N_HI * 2
    local hiStart = math.max(1, math.min(n - hiSpan + 1, midPt - math.floor(hiSpan * 0.5)))
    local xHi = {}
    local nHi = 0
    local hiDc = 0
    for i = 1, GZ_N_HI do
        local p = hiStart + (i - 1) * 2
        if p > n then break end
        local v = buffer[p] or 0
        hiDc = hiDc + v
        xHi[i] = v
        nHi = i
    end
    if nHi > 0 then
        hiDc = hiDc / nHi
        for i = 1, nHi do xHi[i] = (xHi[i] - hiDc) * GZ_HANN_HI[i] end
    end

    -- 3) 逐频段 Goertzel 能量计算（无任何假正弦波）
    local rawMags = {}
    local frameMax = 0
    local sqrt = math.sqrt
    for b = 1, bars do
        local bd = GZ_BANDS[b]
        local arr = bd.low and xLow or xHi
        local cnt = bd.low and nLow or nHi
        local mag = 0
        if cnt >= 16 then
            local c = bd.coeff
            local s1, s2 = 0, 0
            for i = 1, cnt do
                local s0 = arr[i] + c * s1 - s2
                s2 = s1
                s1 = s0
            end
            local power = s1 * s1 + s2 * s2 - c * s1 * s2
            if power < 0 then power = 0 end
            mag = (sqrt(power) / (cnt * 0.5)) * bd.gain
        end
        rawMags[b] = mag
        if mag > frameMax then frameMax = mag end
    end

    -- 自适应 AGC 归一化：爆音不顶死、轻音乐也有层次
    if frameMax > specAgcPeak then
        specAgcPeak = specAgcPeak * 0.45 + frameMax * 0.55
    else
        specAgcPeak = math.max(14.0, specAgcPeak * 0.965 + frameMax * 0.035)
    end

    local bassNow = 0
    for b = 1, bars do
        local norm = rawMags[b] / specAgcPeak
        -- 去底噪门限 + 对数压缩，让鼓点和细节都干脆利落
        if norm < 0.03 then norm = 0 end
        local level = math.min(1.0, math.log(1 + norm * 7.5) / math.log(8.5))
        if b <= 3 then bassNow = bassNow + level end

        -- 快起慢落包络：鼓点瞬间顶起，回落平滑有重力感
        local cur = state.spectrum[b] or 0
        if level >= cur then
            cur = cur + (level - cur) * 0.84
        else
            cur = cur * 0.68 + level * 0.32
        end
        if cur < 0.015 then cur = 0 end
        state.spectrum[b] = cur

        if cur >= (state.peaks[b] or 0) then
            state.peaks[b] = cur
            state.peakHold[b] = 3
        else
            local hold = (state.peakHold[b] or 0)
            if hold > 0 then
                state.peakHold[b] = hold - 1
            else
                state.peaks[b] = math.max(cur, (state.peaks[b] or 0) - 0.055)
            end
        end
    end

    -- 鼓点瞬态检测（基于低频突增斜率 + 低频能量）
    local bassAvg = bassNow / 3
    local bassFlux = math.max(0, bassAvg - prevBassEnergy)
    prevBassEnergy = prevBassEnergy * 0.55 + bassAvg * 0.45
    state.beatPulse = math.max(state.beatPulse * 0.58, math.min(1.0, bassFlux * 2.6 + math.max(0, bassAvg - 0.35) * 0.9))

    -- 实时提取当前切片的示波波形（64 点直接跟随 PCM 波形起伏）
    local oscN = 64
    local oscStep = math.max(1, math.floor(span / oscN))
    for k = 1, oscN do
        local idx = baseStart + (k - 1) * oscStep
        if idx > baseEnd then idx = baseEnd end
        local peakS = 0
        local winEnd = math.min(baseEnd, idx + math.max(1, math.floor(oscStep * 0.5)))
        for j = idx, winEnd, math.max(1, math.floor((winEnd - idx) / 4)) do
            local sv = buffer[j] or 0
            if math.abs(sv) > math.abs(peakS) then peakS = sv end
        end
        local norm = math.max(-1, math.min(1, peakS / 52))
        local boosted = (norm >= 0 and 1 or -1) * (math.abs(norm) ^ 0.75)
        state.oscWave[k] = (state.oscWave[k] or 0) * 0.22 + boosted * 0.78
    end
end

-- ============================================================
-- [6. Pixel Music 2.0 — 2×3 子像素渲染引擎 + term.blit 脏行刷新]
-- ============================================================
local BLIT_CHAR = {
    [colors.white]     = "0",
    [colors.orange]    = "1",
    [colors.magenta]   = "2",
    [colors.lightBlue] = "3",
    [colors.yellow]    = "4",
    [colors.lime]      = "5",
    [colors.pink]      = "6",
    [colors.gray]      = "7",
    [colors.lightGray] = "8",
    [colors.cyan]      = "9",
    [colors.purple]    = "a",
    [colors.blue]      = "b",
    [colors.brown]     = "c",
    [colors.green]     = "d",
    [colors.red]       = "e",
    [colors.black]     = "f",
}

local function getBuffer(key, target)
    local parent = (key == "term") and term.current() or target
    local w, h = parent.getSize()
    local b = buffers[key]
    if not b or b.target ~= parent or b.w ~= w or b.h ~= h then
        local win = window.create(parent, 1, 1, w, h, false)
        pushPaletteToTarget(win, state.palCur or getActiveTargetPalette(), 0)
        b = { target = parent, win = win, w = w, h = h, prevCh = {}, prevFg = {}, prevBg = {}, prevTxt = {} }
        buffers[key] = b
    end
    return b.win, w, h, b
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

-- UTF-8 滚动跑马灯（长歌名左右平滑循环滚动，不再硬截断）
local function marqueeText(str, maxCols, tSec)
    str = tostring(str or "")
    if maxCols <= 0 then return "" end
    if utf8Width(str) <= maxCols then return str end
    local padded = str .. "   \7   "
    local chars = {}
    local i = 1
    while i <= #padded do
        local b = padded:byte(i)
        local step = (b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4))
        chars[#chars + 1] = padded:sub(i, i + step - 1)
        i = i + step
    end
    local n = #chars
    if n == 0 then return "" end
    local shift = math.floor((tSec or 0) * 2.2) % n
    local out = {}
    local used = 0
    for k = 0, n - 1 do
        local ch = chars[((shift + k) % n) + 1]
        local cw = (ch:byte(1) < 128) and 1 or (CONFIG.CN_CHAR_WIDTH or 2)
        if used + cw > maxCols then break end
        out[#out + 1] = ch
        used = used + cw
    end
    return table.concat(out)
end

local function getClockStr()
    if os.date then
        local ok, s = pcall(os.date, "%H:%M")
        if ok and s then return s end
    end
    local ok, s = pcall(textutils.formatTime, os.time(), true)
    if ok and s then
        if #s == 4 then s = "0" .. s end
        return s
    end
    return "00:00"
end

-- ============================================================
-- 2×3 子像素离屏帧缓冲（严格 \128-\159 编码 + term.blit 脏行刷新）
-- ============================================================
-- 抗光影反色 3×7 像素大数字（第3行与第6行中列恒为0，保证任何 2×3 字符格的右下角 p6 永不被亮色占用，全字发光均匀！）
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
    ["-"] = { "000", "000", "000", "111", "000", "000", "000" },
}

local PixelCanvas = {}
PixelCanvas.__index = PixelCanvas

function PixelCanvas.new(cols, rows)
    local self = setmetatable({}, PixelCanvas)
    self.cols = cols
    self.rows = rows
    self.pw = cols * 2
    self.ph = rows * 3
    self.px = {}
    self.txtRows = {}
    self.clip = nil
    self:clear(colors.black)
    return self
end

function PixelCanvas:clear(col)
    local n = self.pw * self.ph
    local px = self.px
    for i = 1, n do px[i] = col end
    self.txtRows = {}
    self.clip = nil
end

function PixelCanvas:setClip(c1, r1, c2, r2)
    self.clip = {
        c1 = c1, r1 = r1, c2 = c2, r2 = r2,
        px1 = (c1 - 1) * 2 + 1, py1 = (r1 - 1) * 3 + 1,
        px2 = c2 * 2, py2 = r2 * 3
    }
end

function PixelCanvas:clearClip()
    self.clip = nil
end

function PixelCanvas:setPx(x, y, col)
    x = math.floor(x + 0.5)
    y = math.floor(y + 0.5)
    if x < 1 or x > self.pw or y < 1 or y > self.ph then return end
    local cl = self.clip
    if cl and (x < cl.px1 or x > cl.px2 or y < cl.py1 or y > cl.py2) then return end
    self.px[(y - 1) * self.pw + x] = col
end

-- 抗光影反色像素点：自动避开 2×3 字符格右下角 p6 位（x%2==0 且 y%3==0），保证亮色 100% 走自发光前景
function PixelCanvas:setPxEmissive(x, y, col)
    x = math.floor(x + 0.5)
    y = math.floor(y + 0.5)
    if x % 2 == 0 and y % 3 == 0 then return end
    if x < 1 or x > self.pw or y < 1 or y > self.ph then return end
    local cl = self.clip
    if cl and (x < cl.px1 or x > cl.px2 or y < cl.py1 or y > cl.py2) then return end
    self.px[(y - 1) * self.pw + x] = col
end

-- 真正 2×3 圆角卡片（四边与四角严格 2 色/格且零 p6 碰撞，光影下圆角线条亮度 100% 均匀！）
function PixelCanvas:drawRoundCard(xCol, yRow, wCols, hRows, fillCol, borderCol)
    if wCols < 3 or hRows < 2 then return end
    local x1 = (xCol - 1) * 2 + 1
    local y1 = (yRow - 1) * 3 + 1
    local x2 = (xCol + wCols - 1) * 2 - 1  -- 落在末列 dx=0，绝不碰 p6
    local y2 = (yRow + hRows - 1) * 3 - 2  -- 落在末行 dy=0，绝不碰 p6
    self:fillPxRect(x1, y1, x2 - x1, y2 - y1, fillCol)
    local bdr = borderCol or colors.lightGray
    -- 上下圆角横边（跳过四角顶点形成 1px 圆弧倒角）
    for pxx = x1 + 1, x2 - 1 do
        self:setPx(pxx, y1, bdr)
        self:setPx(pxx, y2, bdr)
    end
    -- 左右圆角竖边（dx=0，恒定走自发光前景）
    for py = y1 + 1, y2 - 1 do
        self:setPx(x1, py, bdr)
        self:setPx(x2, py, bdr)
    end
end

function PixelCanvas:fillPxRect(x, y, w, h, col)
    local x1 = math.max(1, math.floor(x))
    local y1 = math.max(1, math.floor(y))
    local x2 = math.min(self.pw, math.floor(x + w - 1))
    local y2 = math.min(self.ph, math.floor(y + h - 1))
    local cl = self.clip
    if cl then
        x1 = math.max(x1, cl.px1)
        y1 = math.max(y1, cl.py1)
        x2 = math.min(x2, cl.px2)
        y2 = math.min(y2, cl.py2)
    end
    if x2 < x1 or y2 < y1 then return end
    local px = self.px
    local pw = self.pw
    for py = y1, y2 do
        local off = (py - 1) * pw
        for pxx = x1, x2 do
            px[off + pxx] = col
        end
    end
end

function PixelCanvas:fillRoundRect(x, y, w, h, r, col)
    local x1 = math.floor(x)
    local y1 = math.floor(y)
    local x2 = math.floor(x + w - 1)
    local y2 = math.floor(y + h - 1)
    if x2 < x1 or y2 < y1 then return end
    local r2 = r * r + 0.5
    for py = y1, y2 do
        for pxx = x1, x2 do
            local skip = false
            if r >= 2 then
                local dx = (pxx < x1 + r) and (x1 + r - pxx) or ((pxx > x2 - r) and (pxx - (x2 - r)) or 0)
                local dy = (py < y1 + r) and (y1 + r - py) or ((py > y2 - r) and (py - (y2 - r)) or 0)
                if dx > 0 and dy > 0 and (dx * dx + dy * dy) > r2 then skip = true end
            elseif r == 1 then
                if (pxx == x1 or pxx == x2) and (py == y1 or py == y2) then skip = true end
            end
            if not skip then self:setPx(pxx, py, col) end
        end
    end
end

function PixelCanvas:fillCircle(cx, cy, r, col)
    local r2 = r * r
    local y1 = math.floor(cy - r)
    local y2 = math.ceil(cy + r)
    local x1 = math.floor(cx - r)
    local x2 = math.ceil(cx + r)
    for py = y1, y2 do
        local dy = py - cy
        for pxx = x1, x2 do
            local dx = pxx - cx
            if dx * dx + dy * dy <= r2 then
                self:setPx(pxx, py, col)
            end
        end
    end
end

function PixelCanvas:drawLinePx(x0, y0, x1, y1, col)
    x0 = math.floor(x0 + 0.5); y0 = math.floor(y0 + 0.5)
    x1 = math.floor(x1 + 0.5); y1 = math.floor(y1 + 0.5)
    local dx = math.abs(x1 - x0)
    local dy = math.abs(y1 - y0)
    local sx = (x0 < x1) and 1 or -1
    local sy = (y0 < y1) and 1 or -1
    local err = dx - dy
    while true do
        self:setPx(x0, y0, col)
        if x0 == x1 and y0 == y1 then break end
        local e2 = 2 * err
        if e2 > -dy then err = err - dy; x0 = x0 + sx end
        if e2 < dx then err = err + dx; y0 = y0 + sy end
    end
end

function PixelCanvas:drawBigDigits(px, py, str, col)
    -- 强制对齐到奇数列与行首 (dy=0)，确保每个数字严格避开 2×3 字符格的 p6 位
    local cx = math.floor(px)
    if cx % 2 == 0 then cx = cx + 1 end
    local sy = math.floor((py - 1) / 3) * 3 + 1
    str = tostring(str or "")
    for i = 1, #str do
        local ch = str:sub(i, i)
        local g = BIG_DIGITS[ch]
        if not g then
            cx = cx + 2
        else
            local gw = #g[1]
            local gh = #g
            for r = 1, gh do
                local rowStr = g[r]
                for c = 1, gw do
                    if rowStr:sub(c, c) == "1" then
                        self:setPx(cx + c - 1, sy + r - 1, col)
                    end
                end
            end
            -- 步进保持偶数（3+1=4 或 1+1=2），使下一个数字依然严格对齐奇数列
            cx = cx + gw + 1
        end
    end
end

-- 文字叠加层（兼容 CC: Tweaked Unicode Support 中文全角字，不会与子像素错位）
function PixelCanvas:drawText(col, row, str, fg, bg, maxW)
    col = math.floor(col)
    row = math.floor(row)
    if row < 1 or row > self.rows then return end
    local cl = self.clip
    if cl and (row < cl.r1 or row > cl.r2) then return end
    local s = maxW and utf8Truncate(str, maxW) or tostring(str or "")
    if s == "" then return end
    if cl then
        -- 水平裁剪：滑出右边界直接截断，滑出左边界则跳过前导字符
        if col > cl.c2 then return end
        local leftSkip = cl.c1 - col
        if leftSkip > 0 then
            local i, skipped = 1, 0
            while i <= #s and skipped < leftSkip do
                local b = s:byte(i)
                local step = (b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4))
                local cw = (b < 128) and 1 or (CONFIG.CN_CHAR_WIDTH or 2)
                skipped = skipped + cw
                i = i + step
            end
            s = s:sub(i)
            col = col + skipped
        end
        local avail = cl.c2 - col + 1
        if avail <= 0 or s == "" then return end
        s = utf8Truncate(s, avail)
        if s == "" then return end
    end
    local list = self.txtRows[row]
    if not list then
        list = {}
        self.txtRows[row] = list
    end
    list[#list + 1] = { x = col, s = s, fg = fg or colors.white, bg = bg }
end

-- 将 2×3 子像素缓冲压缩为 CC \128..\159 字符并用 term.blit 脏行刷新写出
function PixelCanvas:flush(win, cache)
    local cols, rows = self.cols, self.rows
    local pw = self.pw
    local px = self.px
    local blitMap = BLIT_CHAR
    local schar = string.char
    local tconcat = table.concat

    for r = 1, rows do
        local chArr, fgArr, bgArr = {}, {}, {}
        local baseY = (r - 1) * 3
        local rowOff0 = baseY * pw
        local rowOff1 = (baseY + 1) * pw
        local rowOff2 = (baseY + 2) * pw

        for c = 1, cols do
            local bx = (c - 1) * 2 + 1
            local p1 = px[rowOff0 + bx]
            local p2 = px[rowOff0 + bx + 1]
            local p3 = px[rowOff1 + bx]
            local p4 = px[rowOff1 + bx + 1]
            local p5 = px[rowOff2 + bx]
            local p6 = px[rowOff2 + bx + 1]

            if p1 == p2 and p1 == p3 and p1 == p4 and p1 == p5 and p1 == p6 then
                chArr[c] = " "
                local bch = blitMap[p1] or "f"
                fgArr[c] = bch
                bgArr[c] = bch
            else
                -- 严格遵守 CC 单字符格最多 2 色，且第 6 位（右下）固定为背景色
                local bgCol = p6
                local fgCol = nil
                -- 统计除 bgCol 外出现最多的颜色作为 fgCol
                local counts = nil
                local bestCnt = 0
                local pts = { p1, p2, p3, p4, p5 }
                for k = 1, 5 do
                    local col = pts[k]
                    if col ~= bgCol then
                        if not fgCol then
                            fgCol = col
                            bestCnt = 1
                        elseif col == fgCol then
                            bestCnt = bestCnt + 1
                        else
                            if not counts then
                                counts = { [fgCol] = bestCnt }
                            end
                            local nc = (counts[col] or 0) + 1
                            counts[col] = nc
                            if nc > bestCnt then
                                bestCnt = nc
                                fgCol = col
                            end
                        end
                    end
                end
                if not fgCol then fgCol = bgCol end
                local mask = 0
                if p1 ~= bgCol then mask = mask + 1 end
                if p2 ~= bgCol then mask = mask + 2 end
                if p3 ~= bgCol then mask = mask + 4 end
                if p4 ~= bgCol then mask = mask + 8 end
                if p5 ~= bgCol then mask = mask + 16 end
                chArr[c] = schar(128 + mask)
                fgArr[c] = blitMap[fgCol] or "0"
                bgArr[c] = blitMap[bgCol] or "f"
            end
        end

        local chStr = tconcat(chArr)
        local fgStr = tconcat(fgArr)
        local bgStr = tconcat(bgArr)

        local tList = self.txtRows[r]
        local txtSig = ""
        if tList then
            local parts = {}
            for k = 1, #tList do
                local it = tList[k]
                parts[k] = it.x .. ":" .. it.s .. ":" .. (it.fg or 0) .. ":" .. (it.bg or 0)
            end
            txtSig = tconcat(parts, "|")
        end

        if (not cache)
            or cache.prevCh[r] ~= chStr
            or cache.prevFg[r] ~= fgStr
            or cache.prevBg[r] ~= bgStr
            or cache.prevTxt[r] ~= txtSig
        then
            win.setCursorPos(1, r)
            win.blit(chStr, fgStr, bgStr)
            if tList then
                for k = 1, #tList do
                    local it = tList[k]
                    win.setCursorPos(it.x, r)
                    win.setTextColor(it.fg)
                    if it.bg then
                        win.setBackgroundColor(it.bg)
                    else
                        local sampleBg = px[rowOff2 + (it.x - 1) * 2 + 2] or colors.black
                        win.setBackgroundColor(sampleBg)
                    end
                    win.write(it.s)
                end
            end
            if cache then
                cache.prevCh[r] = chStr
                cache.prevFg[r] = fgStr
                cache.prevBg[r] = bgStr
                cache.prevTxt[r] = txtSig
            end
        end
    end
end

-- ============================================================
-- 5 套确定性生成像素封面（100% 抗光影自发光前景绘制，每首歌唯一且每次一致）
-- ============================================================
local function drawAlbumArt(cv, px, py, pw, ph, songName, playing, phase, beatPulse)
    local h = hashString(songName or "Pixel")
    local pattern = h % 5
    local colA = (math.floor(h / 5) % 2 == 0) and colors.lime or colors.cyan
    local colB = (colA == colors.lime) and colors.cyan or colors.lime

    -- 纯黑画布底 + 细圆角描边
    cv:fillPxRect(px, py, pw, ph, colors.black)
    local fx2 = px + pw - 2
    local fy2 = py + ph - 3
    if fx2 > px + 2 and fy2 > py + 2 then
        for x = px + 1, fx2 - 1 do
            cv:setPxEmissive(x, py, colors.lightGray)
            cv:setPxEmissive(x, fy2, colors.lightGray)
        end
        for y = py + 1, fy2 - 1 do
            cv:setPxEmissive(px, y, colors.lightGray)
            cv:setPxEmissive(fx2, y, colors.lightGray)
        end
    end

    local ix, iy = px + 2, py + 2
    local iw, ih = math.max(4, pw - 5), math.max(4, ph - 5)
    local cx = ix + math.floor(iw / 2)
    local cy = iy + math.floor(ih / 2)
    local rad = math.max(2, math.floor(math.min(iw, ih) / 2))

    if pattern == 0 then
        -- 风格 0：旋转黑胶唱片（同心圆纹 + 主色唱心 + 随播放旋转的高光点）
        for deg = 0, 345, 15 do
            local a = deg * math.pi / 180
            cv:setPxEmissive(cx + math.cos(a) * rad, cy + math.sin(a) * rad, colors.lightGray)
            if rad >= 4 then
                cv:setPxEmissive(cx + math.cos(a) * (rad - 2), cy + math.sin(a) * (rad - 2), colA)
            end
        end
        cv:setPxEmissive(cx, cy, colB)
        local ang = playing and (phase * 1.6) or ((h % 6) * 0.9)
        cv:setPxEmissive(cx + math.cos(ang) * (rad - 1), cy + math.sin(ang) * (rad - 1), colors.white)
    elseif pattern == 1 then
        -- 风格 1：合成波地平线落日（条纹发光落日 + 海面反光波）
        local midY = iy + math.floor(ih * 0.55)
        local sr = math.max(2, math.floor(iw * 0.34))
        for dy = -sr, 0 do
            local span = math.floor(math.sqrt(math.max(0, sr * sr - dy * dy)) + 0.5)
            local rowY = midY + dy
            if rowY % 3 ~= 0 then
                for dx = -span, span do
                    cv:setPxEmissive(cx + dx, rowY, colA)
                end
            end
        end
        for r = 1, 3 do
            local ry = midY + r * 2 - 1
            local rw = math.max(1, sr - r + 1)
            if ry <= iy + ih - 1 then
                for dx = -rw, rw do
                    cv:setPxEmissive(cx + dx, ry, colB)
                end
            end
        end
    elseif pattern == 2 then
        -- 风格 2：包豪斯几何构成（主色横条 + 辅色竖条 + 焦点圆点）
        local splitX = ix + math.floor(iw * (0.42 + (h % 3) * 0.1))
        local splitY = iy + math.floor(ih * 0.5)
        for y = iy, splitY - 1 do
            if y % 3 ~= 0 then
                for x = ix, splitX - 1 do cv:setPxEmissive(x, y, colA) end
            end
        end
        for y = splitY, iy + ih - 1 do
            if y % 3 ~= 0 then
                for x = splitX, ix + iw - 1 do cv:setPxEmissive(x, y, colB) end
            end
        end
        cv:setPxEmissive(splitX + 1, iy + 1, colors.white)
    elseif pattern == 3 then
        -- 风格 3：律动同心声波环（随节拍呼吸缩放）
        local pulse = (playing and (beatPulse or 0) > 0.42) and 1 or 0
        local r1 = math.max(2, rad - pulse)
        local r2 = math.max(1, r1 - 2)
        for dx = -r1, r1 do
            cv:setPxEmissive(cx + dx, cy - r1, colA)
            cv:setPxEmissive(cx + dx, cy + r1, colA)
        end
        for dy = -r1, r1 do
            cv:setPxEmissive(cx - r1, cy + dy, colA)
            cv:setPxEmissive(cx + r1, cy + dy, colA)
        end
        if r2 >= 1 then
            for dx = -r2, r2 do
                cv:setPxEmissive(cx + dx, cy - r2, colB)
                cv:setPxEmissive(cx + dx, cy + r2, colB)
            end
            for dy = -r2, r2 do
                cv:setPxEmissive(cx - r2, cy + dy, colB)
                cv:setPxEmissive(cx + r2, cy + dy, colB)
            end
        end
    else
        -- 风格 4：等轴棱镜菱形徽章（发光双层菱形）
        local pr = math.max(2, rad)
        for dy = -pr, pr do
            local span = pr - math.abs(dy)
            cv:setPxEmissive(cx - span, cy + dy, colA)
            cv:setPxEmissive(cx + span, cy + dy, colA)
            if span >= 2 then
                cv:setPxEmissive(cx - span + 2, cy + dy, colB)
                cv:setPxEmissive(cx + span - 2, cy + dy, colB)
            end
        end
        cv:setPxEmissive(cx, cy, colors.white)
    end
end

-- ============================================================
-- 干净平滑的半格胶囊按钮（绝无 ┤ / ├ 毛刺！）
-- ============================================================
local function drawSubPill(cv, btnList, id, x, y, w, label, bg, fg)
    if w <= 0 then return end
    local px = (x - 1) * 2 + 1
    local py = (y - 1) * 3 + 1
    if w >= 3 then
        -- 两端各缩进 1 个子像素（干净的半格平滑边缘，彻底消除 ┤ ├ 尖刺）
        cv:fillPxRect(px + 1, py, w * 2 - 2, 3, bg)
    else
        cv:fillPxRect(px, py, w * 2, 3, bg)
    end
    local innerMax = (w >= 4) and (w - 2) or w
    local clipped = utf8Truncate(label, innerMax)
    local visW = utf8Width(clipped)
    local lp = math.floor(math.max(0, w - visW) / 2)
    cv:drawText(x + lp, y, clipped, fg, bg, innerMax)
    if btnList and id then
        btnList[#btnList + 1] = { id = id, x1 = x, y1 = y, x2 = x + w - 1, y2 = y }
    end
end

-- ============================================================
-- 真正 2×3 圆形发光播放/暂停主按钮（9×8 像素圆环 + 居中 ▶/||，零 p6 碰撞，光影下全环均匀发光！）
-- ============================================================
local PLAY_CIRCLE_RING = {
    "..#####...",
    ".#.....#..",
    "#.......#.",
    "#.......#.",
    "#.......#.",
    "#.......#.",
    ".#.....#..",
    "..#####...",
    "..........",
}

local function drawCircularPlayFAB(cv, fabColCenter, fabRow, isTall, isPlayingNow, fabBg, fabFg, surfaceBg)
    -- 5×3 字符格（10×9 子像素），x0 严格对齐奇数列、y0 对齐 dy=0，圆环 0 次落入 p6 位
    local xCol = fabColCenter - 2
    local yRow = fabRow - 1
    local x0 = (xCol - 1) * 2 + 1
    local y0 = (yRow - 1) * 3 + 1
    local ringCol = fabBg or colors.lime
    local bg = surfaceBg or colors.gray
    for r = 1, 9 do
        local rowStr = PLAY_CIRCLE_RING[r]
        for c = 1, 10 do
            if rowStr:sub(c, c) == "#" then
                cv:setPx(x0 + c - 1, y0 + r - 1, ringCol)
            end
        end
    end
    -- 居中图标同为自发光前景 ringCol：暂停用严格居中的 2×3 双竖杠（x=4,6 y=4..5，四边均留 2px，零 p6），播放用居中 ▶
    if isPlayingNow then
        cv:setPx(x0 + 3, y0 + 3, ringCol)
        cv:setPx(x0 + 3, y0 + 4, ringCol)
        cv:setPx(x0 + 5, y0 + 3, ringCol)
        cv:setPx(x0 + 5, y0 + 4, ringCol)
    else
        cv:drawText(fabColCenter, fabRow, "\16", ringCol, bg, 1)
    end
end

-- ============================================================
-- 严格按列对齐的 2×3 高精波形（每柱独占完整字符列，3 倍垂直精度且绝不串色！）
-- ============================================================
local function drawSubpixelWave(cv, xCol, yRow, wCols, hRows, btnList)
    if wCols <= 0 or hRows <= 0 then return end
    local px = (xCol - 1) * 2 + 1
    local py = (yRow - 1) * 3 + 1
    local pw = wCols * 2
    local ph = hRows * 3
    cv:fillPxRect(px, py, pw, ph, colors.black)

    local innerColX = xCol + 1
    local innerCols = wCols - 2
    local innerY = py + 1
    local innerH = ph - 2
    if innerCols < 4 or innerH < 3 then return end

    local isLive = (state.playing and not state.paused)
    local style = state.waveStyle or 1
    local totalBars = #state.spectrum

    if style == 4 then
        -- 模式 4：高精实时弹跳示波器
        local innerX = (innerColX - 1) * 2 + 1
        local innerW = innerCols * 2
        local midY = innerY + math.floor(innerH / 2)
        cv:drawLinePx(innerX, midY, innerX + innerW - 1, midY, colors.gray)
        local prevX, prevY = innerX, midY
        for i = 0, innerW - 1 do
            local v = 0
            if isLive then
                local oscIdx = math.min(64, math.max(1, math.floor(i * 64 / innerW) + 1))
                local sIdx = math.min(totalBars, math.max(1, math.floor(i * totalBars / innerW) + 1))
                local specLv = state.spectrum[sIdx] or 0
                local oscV = state.oscWave[oscIdx]
                if oscV and math.abs(oscV) > 0.01 then
                    local dir = (oscV >= 0) and 1 or -1
                    v = oscV * 0.72 + dir * specLv * 0.45
                else
                    v = specLv * math.sin((state.wavePhase or 0) * 2.1 + i * 0.55)
                end
                v = math.max(-1, math.min(1, v))
            end
            local cy = math.max(innerY, math.min(innerY + innerH - 1, midY - math.floor(v * (innerH / 2 - 1) + 0.5)))
            local col = (not isLive) and colors.lightGray or colors.lime
            if i > 0 then
                cv:drawLinePx(prevX, prevY, innerX + i, cy, col)
            else
                cv:setPx(innerX + i, cy, col)
            end
            prevX, prevY = innerX + i, cy
        end
    else
        -- 柱状 / 对称 / 浮光：每根柱子严格对齐整列（2px 宽，间隔 1 整列或紧邻），彻底消除相邻柱串色！
        local useGap = (innerCols >= 16)
        local stepCol = useGap and 2 or 1
        local bars = math.min(totalBars, math.max(4, math.floor((innerCols + (useGap and 1 or 0)) / stepCol)))
        local usedCols = bars * stepCol - (useGap and 1 or 0)
        local startCol = innerColX + math.floor((innerCols - usedCols) / 2)
        local barPxW = useGap and 2 or 1

        if style == 2 then
            -- 模式 2：2×3 对称声波
            local midY = innerY + math.floor(innerH / 2)
            local halfH = math.max(1, math.floor(innerH / 2))
            for b = 1, bars do
                local idx = math.min(totalBars, math.floor((b - 1) * totalBars / bars) + 1)
                local lv = isLive and (state.spectrum[idx] or 0) or 0
                local bx = (startCol + (b - 1) * stepCol - 1) * 2 + 1
                local span = math.floor(lv * halfH)
                cv:fillPxRect(bx, midY, barPxW, 1, colors.lightGray)
                for d = 0, span do
                    local col = (d / halfH > 0.55) and colors.lime or colors.cyan
                    cv:fillPxRect(bx, midY - d, barPxW, 1, col)
                    cv:fillPxRect(bx, midY + d, barPxW, 1, col)
                end
            end
        elseif style == 3 then
            -- 模式 3：2×3 极简浮光点阵
            for b = 1, bars do
                local idx = math.min(totalBars, math.floor((b - 1) * totalBars / bars) + 1)
                local lv = isLive and (state.spectrum[idx] or 0) or 0
                local pk = isLive and (state.peaks[idx] or 0) or 0
                local bx = (startCol + (b - 1) * stepCol - 1) * 2 + 1
                cv:fillPxRect(bx, innerY + innerH - 1, barPxW, 1, colors.gray)
                if lv > 0.04 then
                    local ly = innerY + innerH - 1 - math.floor(lv * (innerH - 1))
                    cv:fillPxRect(bx, ly, barPxW, 2, colors.lime)
                end
                if pk > 0.08 then
                    local py2 = innerY + innerH - 1 - math.floor(pk * (innerH - 1))
                    cv:fillPxRect(bx, py2, barPxW, 1, colors.pink)
                end
            end
        else
            -- 默认模式 1：3 倍垂直精度弹性柱状频谱 + 缓落峰值点（纯双色格，极其利落）
            for b = 1, bars do
                local idx = math.min(totalBars, math.floor((b - 1) * totalBars / bars) + 1)
                local lv = isLive and (state.spectrum[idx] or 0) or 0
                local pk = isLive and (state.peaks[idx] or 0) or 0
                local bx = (startCol + (b - 1) * stepCol - 1) * 2 + 1
                cv:fillPxRect(bx, innerY + innerH - 1, barPxW, 1, colors.lightGray)
                local fillH = math.floor(lv * innerH)
                if fillH > 0 then
                    -- 按整行高度分色，避免同一字符格内同时出现两种柱色 + 黑底
                    local lowH = math.min(fillH, math.floor(innerH * 0.45))
                    local midH = math.min(fillH, math.floor(innerH * 0.78))
                    cv:fillPxRect(bx, innerY + innerH - lowH, barPxW, lowH, colors.blue)
                    if midH > lowH then
                        cv:fillPxRect(bx, innerY + innerH - midH, barPxW, midH - lowH, colors.cyan)
                    end
                    if fillH > midH then
                        cv:fillPxRect(bx, innerY + innerH - fillH, barPxW, fillH - midH, colors.lime)
                    end
                end
                local pkRow = math.min(innerH - 1, math.floor(pk * innerH))
                if pkRow > fillH + 1 and pk > 0.08 then
                    cv:fillPxRect(bx, innerY + innerH - 1 - pkRow, barPxW, 1, colors.pink)
                end
            end
        end
    end

    if os.clock() < (state.waveBadgeUntil or 0) and wCols >= 12 then
        local names = CONFIG.ENABLE_CN_UI and { "2×3 柱状", "对称声波", "极简浮光", "实时示波" } or { "BARS", "MIRROR", "ZEN", "SCOPE" }
        local tag = " " .. (names[style] or "BARS") .. " "
        cv:drawText(xCol + wCols - utf8Width(tag), yRow, tag, colors.white, colors.lightGray)
    end
    if btnList then
        btnList[#btnList + 1] = { id = "wave_egg", x1 = xCol, y1 = yRow, x2 = xCol + wCols - 1, y2 = yRow + hRows - 1 }
    end
end

local function drawSubVolume(cv, btnList, x, y, w, bgCol)
    if w < 12 then return end
    local pct = math.floor((state.volume / 3.0) * 100 + 0.5)
    local isBoost = (pct > 100)
    local isCol = (THEMES[state.themeIdx] and THEMES[state.themeIdx].colorful == true)
    drawSubPill(cv, btnList, "vol_dn", x, y, 3, isBoost and "\17" or "-", colors.lightGray, colors.white)
    drawSubPill(cv, btnList, "vol_up", x + w - 3, y, 3, (pct >= 100 and pct < 200) and "\16" or "+",
        isBoost and colors.red or colors.lightGray,
        isBoost and colors.black or colors.white)

    local volTxt = string.format("%3d%%", pct)
    local segX = x + 4
    local segW = w - 8 - #volTxt - 1
    local winMax = math.max(100, pct)
    local winMin = winMax - 100

    if segW >= 6 then
        local py = (y - 1) * 3 + 1
        local offCol = (bgCol == colors.black) and colors.gray or colors.black
        for i = 1, segW do
            local blockPct = winMin + (i / segW) * 100
            local col = offCol
            if blockPct <= pct or (i == 1 and pct > 0) then
                if isCol then
                    if blockPct > 85 then col = colors.red
                    elseif blockPct > 70 then col = colors.orange
                    elseif blockPct > 52 then col = colors.yellow
                    else col = colors.lime end
                else
                    col = (blockPct > 100) and colors.red or colors.lime
                end
            end
            cv:fillPxRect((segX + i - 2) * 2 + 1, py, 1, 3, col)
        end
        local txtCol = isCol
            and ((pct > 85) and colors.red or ((pct > 70) and colors.orange or colors.brown))
            or ((pct > 100) and colors.red or colors.brown)
        cv:drawText(segX + segW + 1, y, volTxt, txtCol, bgCol)
        if btnList then
            btnList[#btnList + 1] = { id = "vol_bar", x1 = segX, y1 = y, x2 = segX + segW - 1, y2 = y, winMin = winMin }
        end
    else
        cv:drawText(x + 4, y, volTxt, isBoost and colors.red or colors.lime, bgCol)
    end
end

local function formatTime(sec)
    if not sec or sec < 0 then return "--:--" end
    local s = math.floor(sec + 0.5)
    return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end

local function getPlaybackTimes()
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
    local totalSec = (total > 0) and (total / 6000) or -1
    return curSec, totalSec, ratio, (state.playing and total > 0)
end

-- 2×3 平滑子像素进度条 + 1 子像素步进圆润拖块（2×2 纯白发光滑块，绝不碰 p6，绝无 Z 字畸变！）
local function drawSubProgress(cv, btnList, x, y, w)
    if w < 8 then return end
    local _, _, ratio, canSeek = getPlaybackTimes()
    local pTrackX = (x - 1) * 2 + 1
    local pTrackW = w * 2
    local py = (y - 1) * 3 + 1
    -- 1px 精致中轴滑轨（dy=1，恒定走自发光前景）
    cv:fillPxRect(pTrackX, py + 1, pTrackW, 1, colors.lightGray)
    if canSeek or state.draggingSeek then
        local fillPx = math.floor(ratio * math.max(0, pTrackW - 2) + 0.5)
        if fillPx > 0 then
            cv:fillPxRect(pTrackX, py + 1, fillPx, 1, colors.lime)
        end
        -- 子像素级平滑移动拖块（kx 逐子像素步进，2×2 尺寸仅占 dy=0..1，绝不碰 p6！）
        local kx = pTrackX + fillPx
        -- 若滑块跨字符格（kx 为偶数），清空同格相邻 1px 轨道以严格维持每格最多 2 色，彻底杜绝串色
        if kx % 2 == 0 then
            if kx - 1 >= pTrackX then cv:setPx(kx - 1, py + 1, colors.gray) end
            if kx + 2 <= pTrackX + pTrackW - 1 then cv:setPx(kx + 2, py + 1, colors.gray) end
        end
        cv:fillPxRect(kx, py, 2, 2, colors.white)
    end
    if btnList then
        btnList[#btnList + 1] = { id = "seek_bar", x1 = x, y1 = y, x2 = x + w - 1, y2 = y }
    end
end

local function getModeLabel()
    if CONFIG.ENABLE_CN_UI then
        return PLAY_MODES_CN[state.modeIdx] or "列表"
    end
    return PLAY_MODES[state.modeIdx] or "ALL"
end

local function getSongChip(song)
    if not song then return "", colors.gray, colors.brown end
    if song.kind == "url"  then return tr("Web", "在线"), colors.gray, colors.brown end
    if song.kind == "demo" then return tr("Demo", "示例"), colors.gray, colors.brown end
    return tr("Loc", "本地"), colors.gray, colors.brown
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

-- 右卡内容（支持水平滑动偏移 offsetCols）
local function drawRightPanelContent(cv, viewType, offsetCols, rightX, topY, rightW, bodyH, isRemote, isCol, btnList)
    local rx = rightX + offsetCols
    local hasFolders = (#state.folders > 1)
    local listStartY = topY + 3
    local listRows = math.max(3, bodyH - 5)
    local curPage, totalPages = 1, 1

    if viewType == "folders" and hasFolders then
        local bp = state.browsePath or ""
        local entries = getBrowseEntries(bp)
        if bp ~= "" then
            local upW = 8
            drawSubPill(cv, btnList, "fld_up", rx + 1, topY + 1, upW, tr("< Back", "< 返回"), colors.lightGray, isCol and colors.yellow or colors.white)
            local dirTitle = folderLastSeg(bp)
            local dirCnt = string.format("%d", #entries)
            cv:drawText(rx + 2 + upW, topY + 1, dirTitle, colors.white, colors.gray, math.max(4, rightW - upW - #dirCnt - 5))
            cv:drawText(rx + rightW - #dirCnt - 2, topY + 1, dirCnt, colors.brown, colors.gray)
        else
            cv:drawText(rx + 2, topY + 1, tr("Folders", "分类目录"), colors.white, colors.gray)
            local dirCnt = string.format("%d %s", math.max(0, #entries - 1), tr("dirs", "个分类"))
            cv:drawText(rx + rightW - utf8Width(dirCnt) - 2, topY + 1, dirCnt, colors.brown, colors.gray)
        end
        cv:fillPxRect((rx) * 2 + 1, (topY + 1) * 3 + 2, (rightW - 2) * 2, 1, colors.lightGray)

        totalPages = math.max(1, math.ceil(math.max(1, #entries) / listRows))
        if state.folderPage > totalPages then state.folderPage = totalPages end
        if state.folderPage < 1 then state.folderPage = 1 end
        curPage = state.folderPage

        local playFolder = (state.playing and state.songs[state.playingIdx]) and state.songs[state.playingIdx].folder or nil
        local sIdx = (curPage - 1) * listRows + 1
        local eIdx = math.min(#entries, sIdx + listRows - 1)
        for fi = sIdx, eIdx do
            local ent = entries[fi]
            local rowY = listStartY + (fi - sIdx)
            local isAct = (ent.path == state.folderFilter and (ent.kind == "all" or ent.kind == "leaf" or ent.kind == "all_here"))
            local isPlayDir = (playFolder ~= nil and ent.kind ~= "all" and isSongInFolderPath(playFolder, ent.path, ent.hasSub or ent.recursive))
            local rowBg = isAct and colors.blue or colors.gray
            local fLbl = ent.label
            local fCnt = tostring(ent.count or 0)
            local icon = isPlayDir and "\16" or ((ent.kind == "all" or ent.kind == "all_here") and "\4" or (ent.hasSub and ">" or "+"))
            if isAct then
                cv:fillPxRect(rx * 2 + 2, (rowY - 1) * 3 + 1, (rightW - 2) * 2 - 2, 3, rowBg)
            end
            cv:drawText(rx + 2, rowY, icon, isPlayDir and colors.lime or (ent.hasSub and colors.cyan or colors.brown), rowBg)
            cv:drawText(rx + 4, rowY, fLbl, isPlayDir and colors.lime or colors.white, rowBg, rightW - #fCnt - 7)
            cv:drawText(rx + rightW - #fCnt - 2, rowY, fCnt, colors.brown, rowBg)
            if btnList then
                btnList[#btnList + 1] = { id = "fld_open_" .. fi, x1 = rightX + 1, y1 = rowY, x2 = rightX + rightW - 2, y2 = rowY }
            end
        end
    else
        local vis = getVisibleSongIndices()
        cv:drawText(rx + 2, topY + 1, tr("Up Next", "播放列表"), colors.white, colors.gray)
        local cntStr = (hasFolders and state.folderFilter ~= "ALL")
            and string.format("%d/%d", #vis, #state.songs)
            or tostring(#state.songs)
        cv:drawText(rx + rightW - #cntStr - 2, topY + 1, cntStr, colors.brown, colors.gray)

        if hasFolders then
            local fy = topY + 2
            local backW = 8
            drawSubPill(cv, btnList, "fld_back", rx + 1, fy, backW, tr("< Dirs", "< 分类"), colors.lightGray, isCol and colors.yellow or colors.white)
            drawSubPill(cv, btnList, "fld_prev", rx + rightW - 8, fy, 3, "\17", colors.lightGray, colors.white)
            drawSubPill(cv, btnList, "fld_next", rx + rightW - 4, fy, 3, "\16", colors.lightGray, colors.white)
            local fl = folderDisplayName(state.folderFilter)
            local midW = math.max(4, rightW - backW - 11)
            drawSubPill(cv, btnList, "fld_back", rx + 2 + backW, fy, midW, fl, colors.blue, colors.white)
            listStartY = topY + 4
            listRows = math.max(3, bodyH - 6)
        else
            cv:fillPxRect(rx * 2 + 1, (topY + 1) * 3 + 2, (rightW - 2) * 2, 1, colors.lightGray)
        end

        totalPages = math.max(1, math.ceil(math.max(1, #vis) / listRows))
        if state.page > totalPages then state.page = totalPages end
        if state.page < 1 then state.page = 1 end
        curPage = state.page

        if #vis == 0 then
            cv:drawText(rx + 2, listStartY + 1,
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
                local cTxt, _, cFg = getSongChip(song)
                if isSel then
                    cv:fillPxRect(rx * 2 + 2, (rowY - 1) * 3 + 1, (rightW - 2) * 2 - 2, 3, rowBg)
                end
                cv:drawText(rx + 2, rowY, isPlay and "\16" or "\7", isPlay and colors.lime or colors.lightGray, rowBg)
                cv:drawText(rx + 4, rowY, song.name, isPlay and colors.lime or colors.white, rowBg, rightW - utf8Width(cTxt) - 7)
                cv:drawText(rx + rightW - utf8Width(cTxt) - 2, rowY, cTxt, cFg, rowBg)
                if btnList then
                    btnList[#btnList + 1] = { id = "song_" .. i, x1 = rightX + 1, y1 = rowY, x2 = rightX + rightW - 2, y2 = rowY }
                end
            end
        end
    end
    return curPage, totalPages
end

-- 口袋电脑/窄屏视图（支持水平滑动偏移 offsetCols）
local function drawPocketView(cv, viewType, offsetCols, w, h, curName, isPlayingNow, isRemote, isCol, btnList)
    local ox = offsetCols
    if viewType == "player" then
        local curSec, totalSec = getPlaybackTimes()
        local artCols, artRows = 6, 4
        drawAlbumArt(cv, (1 + ox) * 2 + 1, 2 * 3 + 1, artCols * 2, artRows * 3, curName, isPlayingNow, state.animPhase, state.beatPulse)
        cv:drawBigDigits((artCols + 2 + ox) * 2 + 1, 2 * 3 + 3, formatTime(curSec), colors.lime)
        cv:drawText(artCols + 3 + ox, 6, "/ " .. formatTime(totalSec), colors.brown, colors.black, math.max(4, w - artCols - 4))

        local fabRow = h - 3
        local progY = h - 5
        local titleY = h - 6
        local waveY = 8
        local waveH = math.max(3, titleY - waveY - 1)
        if not isRemote then
            drawSubpixelWave(cv, 2 + ox, waveY, w - 2, waveH, btnList)
        else
            cv:fillRoundRect((1 + ox) * 2 + 1, (waveY - 1) * 3 + 1, (w - 2) * 2, waveH * 3, 2, colors.blue)
            local badge = state.hostSynced and (isPlayingNow and "\14 PLAYING \14" or "\14 PIXEL AUDIO") or "SEARCHING..."
            cv:drawText(2 + ox + math.floor(math.max(0, (w - 2) - #badge) / 2), waveY + math.floor(waveH / 2), badge,
                state.hostSynced and colors.lime or colors.orange, colors.blue, w - 2)
        end

        local scrollTitle = marqueeText(curName, w - 2, isPlayingNow and os.clock() or 0)
        cv:drawText(2 + ox, titleY, scrollTitle, state.playing and colors.white or colors.brown, colors.black, w - 2)
        drawSubProgress(cv, btnList, 2 + ox, progY, w - 2)

        -- 真圆形居中播放键（无停止键，严格双色零畸变）
        local fabCol = math.floor(w / 2) + 1 + ox
        drawCircularPlayFAB(cv, fabCol, fabRow, false, isPlayingNow, (isCol and isPlayingNow) and colors.orange or colors.lime, colors.green, colors.black)
        if btnList then
            btnList[#btnList + 1] = { id = "toggle", x1 = fabCol - 3, y1 = fabRow - 1, x2 = fabCol + 2, y2 = fabRow + 1 }
        end
        drawSubPill(cv, btnList, "prev", 3 + ox, fabRow, 4, "|<", colors.gray, colors.white)
        drawSubPill(cv, btnList, "next", w - 5 + ox, fabRow, 4, ">|", colors.gray, colors.white)
    else
        local hasFolders = (#state.folders > 1)
        local inFolderDir = (hasFolders and state.listView == "folders")
        local listTop = 3
        if inFolderDir then
            local bp = state.browsePath or ""
            local entries = getBrowseEntries(bp)
            if bp ~= "" then
                drawSubPill(cv, btnList, "fld_up", 2 + ox, listTop, 8, tr("< Back", "< 返回"), colors.lightGray, colors.white)
                drawSubPill(cv, btnList, "fld_up", 11 + ox, listTop, math.max(4, w - 11), folderLastSeg(bp), colors.blue, colors.white)
                listTop = 4
            end
            local listRows = math.max(3, h - listTop - 2)
            local totalPages = math.max(1, math.ceil(math.max(1, #entries) / listRows))
            if state.folderPage > totalPages then state.folderPage = totalPages end
            local sIdx = (state.folderPage - 1) * listRows + 1
            local eIdx = math.min(#entries, sIdx + listRows - 1)
            cv:fillRoundRect((1 + ox) * 2 + 1, (listTop - 1) * 3 + 1, (w - 2) * 2, listRows * 3, 2, colors.gray)
            for fi = sIdx, eIdx do
                local ent = entries[fi]
                local rowY = listTop + (fi - sIdx)
                local isAct = (ent.path == state.folderFilter)
                local rowBg = isAct and colors.blue or colors.gray
                local pfx = (ent.kind == "all" or ent.kind == "all_here") and "\4 " or (ent.hasSub and "> " or "+ ")
                if isAct then cv:fillPxRect((1 + ox) * 2 + 2, (rowY - 1) * 3 + 1, (w - 2) * 2 - 2, 3, rowBg) end
                cv:drawText(3 + ox, rowY, pfx .. ent.label, colors.white, rowBg, w - 4)
                if btnList then btnList[#btnList + 1] = { id = "fld_open_" .. fi, x1 = 2, y1 = rowY, x2 = w - 1, y2 = rowY } end
            end
        else
            local vis = getVisibleSongIndices()
            if hasFolders then
                drawSubPill(cv, btnList, "fld_back", 2 + ox, listTop, 8, tr("< Dirs", "< 分类"), colors.lightGray, colors.white)
                drawSubPill(cv, btnList, "fld_next", 11 + ox, listTop, math.max(4, w - 11), folderDisplayName(state.folderFilter), colors.blue, colors.white)
                listTop = 4
            end
            local listRows = math.max(3, h - listTop - 2)
            local totalPages = math.max(1, math.ceil(math.max(1, #vis) / listRows))
            if state.page > totalPages then state.page = totalPages end
            cv:fillRoundRect((1 + ox) * 2 + 1, (listTop - 1) * 3 + 1, (w - 2) * 2, listRows * 3, 2, colors.gray)
            local sIdx = (state.page - 1) * listRows + 1
            local eIdx = math.min(#vis, sIdx + listRows - 1)
            for vi = sIdx, eIdx do
                local i = vis[vi]
                local rowY = listTop + (vi - sIdx)
                local isPlay = (state.playing and i == state.playingIdx)
                local isSel = (i == state.selectedIdx)
                local rowBg = isSel and colors.blue or colors.gray
                if isSel then cv:fillPxRect((1 + ox) * 2 + 2, (rowY - 1) * 3 + 1, (w - 2) * 2 - 2, 3, rowBg) end
                cv:drawText(3 + ox, rowY, (isPlay and "\16 " or "\7 ") .. state.songs[i].name, isPlay and colors.lime or colors.white, rowBg, w - 4)
                if btnList then btnList[#btnList + 1] = { id = "song_" .. i, x1 = 2, y1 = rowY, x2 = w - 1, y2 = rowY } end
            end
        end
    end
end

local function renderHostOrRemote(win, w, h, btnList, cache)
    local cv = PixelCanvas.new(w, h)
    local isRemote = (role == "remote")
    local curSong = state.songs[state.playingIdx]
    local curName = state.playing and (curSong and curSong.name or state.nowTitle) or getStatusText()
    local isPlayingNow = (state.playing and not state.paused)
    local modeLbl = getModeLabel()
    local themeObj = THEMES[state.themeIdx] or THEMES[1]
    local isCol = (themeObj.colorful == true)
    local nowClock = os.clock()

    if w >= 48 and h >= 15 then
        local isTall = (h >= 32)
        -- 1. 极简顶栏 + 实时数字时钟
        cv:drawText(2, 1, "\14", colors.lime, colors.black)
        cv:drawText(4, 1, tr("Pixel Music", "Pixel 音乐"), colors.white, colors.black)
        btnList[#btnList + 1] = { id = "title_egg", x1 = 2, y1 = 1, x2 = 15, y2 = 1 }

        local scanW = 6
        drawSubPill(cv, btnList, "scan", w - scanW, 1, scanW, isRemote and tr("Sync", "同步") or tr("Scan", "刷新"), colors.lightGray, colors.white)
        local rx = w - scanW - 1

        local langW = 4
        drawSubPill(cv, btnList, "lang", rx - langW, 1, langW, CONFIG.ENABLE_CN_UI and "中" or "EN",
            colors.lightGray, isCol and colors.cyan or colors.white)
        rx = rx - langW - 1

        local tLbl = CONFIG.ENABLE_CN_UI and themeObj.cn or themeObj.name
        local tW = math.max(6, utf8Width(tLbl) + 2)
        drawSubPill(cv, btnList, "theme", rx - tW, 1, tW, tLbl,
            isCol and colors.blue or colors.lightGray, isCol and colors.yellow or colors.white)
        rx = rx - tW - 1

        local clkStr = getClockStr()
        local clkW = 7
        if rx - clkW > 18 then
            drawSubPill(cv, nil, nil, rx - clkW, 1, clkW, clkStr, colors.gray, colors.lime)
            rx = rx - clkW - 1
        end

        if (not isRemote) and #narrators > 0 then
            local djLbl = state.djEnabled and tr("DJ On", "报幕开") or tr("DJ Off", "报幕关")
            local djW = utf8Width(djLbl) + 2
            if rx - djW > 18 then
                drawSubPill(cv, btnList, "toggle_dj", rx - djW, 1, djW, djLbl,
                    state.djEnabled and (isCol and colors.purple or colors.blue) or colors.gray,
                    state.djEnabled and (isCol and colors.white or colors.lime) or colors.brown)
                rx = rx - djW - 1
            end
        end

        if w >= 68 then
            local netTxt = isRemote and (state.hostSynced and tr("Linked", "已连接") or tr("Waiting", "未连接"))
                or (wirelessModem and (tr("Net:", "无线:") .. #speakers) or (tr("Spk:", "音箱:") .. #speakers))
            local netW = utf8Width(netTxt) + 2
            if rx - netW > 18 then
                drawSubPill(cv, nil, nil, rx - netW, 1, netW, netTxt,
                    (isRemote and not state.hostSynced) and colors.red or colors.gray,
                    (isRemote and not state.hostSynced) and colors.black or colors.brown)
            end
        end

        -- 2. 双栏真 2×3 圆角卡片（抗光影自发光细圆角描边 + 暗灰内芯）
        local topY = 3
        local bodyH = h - 3
        local leftX = 2
        local leftW = math.floor((w - 3) * 0.50)
        local rightX = leftX + leftW + 1
        local rightW = w - rightX

        cv:drawRoundCard(leftX, topY, leftW + 1, bodyH + 1, colors.gray, colors.lightGray)
        cv:drawRoundCard(rightX, topY, math.min(rightW + 1, w - rightX + 1), bodyH + 1, colors.gray, colors.lightGray)

        -- ----- 左卡：状态 + 像素封面 + 跑马灯歌名 + 大号像素时间 + 弹性波形 + 圆滑块进度 + 真圆播放键 -----
        local stLbl = isPlayingNow and tr(" \7 PLAYING ", " \7 播放中 ")
            or (state.paused and tr(" \7 PAUSED ", " \7 已暂停 ") or tr(" \7 IDLE ", " \7 待机中 "))
        local stInner = isPlayingNow and tr("\7 PLAY", "\7 播放中")
            or (state.paused and tr("\7 PAUSE", "\7 已暂停") or tr("\7 IDLE", "\7 待机中"))
        drawSubPill(cv, nil, nil, leftX + 1, topY + 1, utf8Width(stInner) + 2, stInner,
            isPlayingNow and colors.blue or colors.lightGray, isPlayingNow and colors.lime or colors.brown)

        local curSpd = SPEED_PRESETS[state.speedIdx] or 1.0
        local spdLbl = string.format("%.2gx", curSpd)
        if not string.find(spdLbl, "%.") then spdLbl = string.format("%.1fx", curSpd) end
        drawSubPill(cv, btnList, "speed", leftX + leftW - 14, topY + 1, 6, spdLbl,
            curSpd ~= 1.0 and (isCol and colors.cyan or colors.blue) or colors.lightGray,
            curSpd ~= 1.0 and (isCol and colors.black or colors.lime) or colors.white)
        drawSubPill(cv, btnList, "mode", leftX + leftW - 7, topY + 1, 6, modeLbl,
            colors.lightGray, isCol and colors.yellow or colors.white)

        -- 自动生成像素封面 + 滚动歌名 + 副标题 + 大号 2×3 像素时间
        local artCols = isTall and 10 or 7
        local artRows = isTall and 6 or 5
        drawAlbumArt(cv, leftX * 2 + 1, (topY + 2) * 3 + 1, artCols * 2, artRows * 3, curName, isPlayingNow, state.animPhase, state.beatPulse)

        local metaX = leftX + artCols + 2
        local metaW = leftW - artCols - 3
        local scrollTitle = marqueeText(curName, metaW, isPlayingNow and nowClock or 0)
        cv:drawText(metaX, topY + 3, scrollTitle, state.playing and colors.white or colors.brown, colors.gray, metaW)

        local fldName = (curSong and curSong.folder) and folderDisplayName(curSong.folder) or tr("All", "全部")
        local idxTag = (#state.songs > 0) and string.format(" %d/%d", state.playingIdx, #state.songs) or " 0/0"
        local fldMax = math.max(4, metaW - utf8Width(idxTag))
        local fldDisp = utf8Truncate(fldName, fldMax)
        cv:drawText(metaX, topY + 4, fldDisp .. idxTag, colors.brown, colors.gray, metaW)

        local curSec, totalSec = getPlaybackTimes()
        cv:drawBigDigits((metaX - 1) * 2 + 1, (topY + 4) * 3 + 1, formatTime(curSec), colors.lime)
        if metaW > 10 then
            cv:drawText(metaX + 9, topY + 6, "/ " .. formatTime(totalSec), colors.brown, colors.gray, metaW - 9)
        end

        -- 2×3 高精波形区
        local waveY = topY + (isTall and 10 or 8)
        local progY = topY + bodyH - (isTall and 8 or 6)
        local volY  = topY + bodyH - (isTall and 6 or 4)
        local waveH = math.max(3, progY - waveY - 1)
        if waveH >= 3 then
            if isRemote then
                cv:fillRoundRect(leftX * 2 + 1, (waveY - 1) * 3 + 1, (leftW - 2) * 2, waveH * 3, 2, colors.black)
                local msg = state.hostSynced and tr("Pixel Wireless Remote", "无线遥控已连接") or tr("Searching Host...", "正在搜索主机...")
                cv:drawText(leftX + 1 + math.floor(math.max(0, leftW - 2 - utf8Width(msg)) / 2),
                    waveY + math.floor(waveH / 2), msg, colors.cyan, colors.black, leftW - 2)
            else
                drawSubpixelWave(cv, leftX + 1, waveY, leftW - 2, waveH, btnList)
            end
        end

        -- 平滑 2×3 进度条 + 圆形拖块
        drawSubProgress(cv, btnList, leftX + 1, progY, leftW - 2)

        -- LED 音量条
        drawSubVolume(cv, btnList, leftX + 1, volY, leftW - 2, colors.gray)

        -- 完全居中对称三键 + 真圆形播放/暂停 FAB（无停止键，严格双色零畸变）
        local fabRow = topY + bodyH - (isTall and 3 or 2)
        local fabColCenter = leftX + math.floor(leftW / 2)
        local fabBg = (isCol and isPlayingNow) and colors.orange or colors.lime
        drawCircularPlayFAB(cv, fabColCenter, fabRow, isTall, isPlayingNow, fabBg, colors.green)
        btnList[#btnList + 1] = { id = "toggle", x1 = fabColCenter - 3, y1 = fabRow - 1, x2 = fabColCenter + 2, y2 = fabRow + 1 }
        local sideOffset = isTall and 10 or 8
        drawSubPill(cv, btnList, "prev", fabColCenter - sideOffset - 2, fabRow, 4, "|<", colors.lightGray, colors.white)
        drawSubPill(cv, btnList, "next", fabColCenter + sideOffset - 2, fabRow, 4, ">|", colors.lightGray, colors.white)

        -- ----- 右卡：分类目录 / 播放列表（带平滑水平滑动过渡） -----
        local curPage, totalPages = 1, 1
        cv:setClip(rightX, topY, rightX + rightW - 1, topY + bodyH - 2)
        local ls = state.listSlide
        if ls and ls.active then
            local p = math.min(1, math.max(0, (nowClock - ls.start) / (ls.dur or 0.28)))
            local ease = 1 - ((1 - p) ^ 3)
            local outOff = math.floor(-ls.dir * ease * rightW + 0.5)
            local inOff  = math.floor(ls.dir * (1 - ease) * rightW + 0.5)
            drawRightPanelContent(cv, ls.from, outOff, rightX, topY, rightW, bodyH, isRemote, isCol, nil)
            curPage, totalPages = drawRightPanelContent(cv, ls.to, inOff, rightX, topY, rightW, bodyH, isRemote, isCol, (p > 0.7) and btnList or nil)
            if p >= 1 then ls.active = false end
        else
            curPage, totalPages = drawRightPanelContent(cv, state.listView, 0, rightX, topY, rightW, bodyH, isRemote, isCol, btnList)
        end
        cv:clearClip()

        -- 右下分页胶囊
        local navY = topY + bodyH - 1
        drawSubPill(cv, btnList, "prev_p", rightX + 1, navY, 4, "\17",
            curPage > 1 and colors.lightGray or colors.gray,
            curPage > 1 and colors.white or colors.brown)
        local pStr = string.format("%d / %d", curPage, totalPages)
        cv:drawText(rightX + math.floor((rightW - #pStr) / 2), navY, pStr, colors.brown, colors.gray)
        drawSubPill(cv, btnList, "next_p", rightX + rightW - 5, navY, 4, "\16",
            curPage < totalPages and colors.lightGray or colors.gray,
            curPage < totalPages and colors.white or colors.brown)
    else
        -- ----- 窄屏 / 口袋电脑布局（带播放页 ↔ 歌单页水平滑动过渡） -----
        cv:drawText(2, 1, "\14", colors.lime, colors.black)
        cv:drawText(4, 1, getClockStr(), colors.brown, colors.black)
        local tLbl = CONFIG.ENABLE_CN_UI and themeObj.cn or themeObj.name
        local tW = math.max(6, utf8Width(tLbl) + 2)
        drawSubPill(cv, btnList, "theme", w - tW, 1, tW, tLbl, colors.lightGray, colors.white)

        cv:setClip(1, 2, w, h - 1)
        local ps = state.pocketSlide
        if ps and ps.active then
            local p = math.min(1, math.max(0, (nowClock - ps.start) / (ps.dur or 0.28)))
            local ease = 1 - ((1 - p) ^ 3)
            local outOff = math.floor(-ps.dir * ease * w + 0.5)
            local inOff  = math.floor(ps.dir * (1 - ease) * w + 0.5)
            drawPocketView(cv, ps.from, outOff, w, h, curName, isPlayingNow, isRemote, isCol, nil)
            drawPocketView(cv, ps.to, inOff, w, h, curName, isPlayingNow, isRemote, isCol, (p > 0.7) and btnList or nil)
            if p >= 1 then ps.active = false end
        else
            drawPocketView(cv, state.pocketTab, 0, w, h, curName, isPlayingNow, isRemote, isCol, btnList)
        end
        cv:clearClip()

        local nw1 = math.floor(w * 0.36)
        local nw2 = math.floor(w * 0.36)
        local nw3 = w - nw1 - nw2
        local pAct = (state.pocketTab == "player")
        drawSubPill(cv, btnList, "ptab_player", 1,            h, nw1, tr("Player", "播放"),
            pAct and colors.blue or colors.gray, pAct and colors.lime or colors.brown)
        drawSubPill(cv, btnList, "ptab_list",   1 + nw1,      h, nw2, tr("Queue", "歌单"),
            (not pAct) and colors.blue or colors.gray, (not pAct) and colors.lime or colors.brown)
        drawSubPill(cv, btnList, "scan",        1 + nw1 + nw2, h, nw3, isRemote and tr("Sync", "同步") or tr("Scan", "刷新"),
            colors.gray, colors.brown)
    end

    cv:flush(win, cache)
end

-- [远程无线音箱：2×3 高精 Nest Hub 大屏模式]
local function renderReceiver(win, w, h, btnList, cache)
    local cv = PixelCanvas.new(w, h)
    local themeObj = THEMES[state.themeIdx] or THEMES[1]
    cv:drawText(2, 1, "\14 " .. tr("Pixel Speaker", "Pixel 无线音箱"), colors.white, colors.black, w - 16)
    local tLbl = CONFIG.ENABLE_CN_UI and themeObj.cn or themeObj.name
    drawSubPill(cv, btnList, "theme", w - 13, 1, 6, tLbl, colors.lightGray, colors.white)
    drawSubPill(cv, btnList, "scan",  w - 6,  1, 6, tr("Scan", "刷新"), colors.lightGray, colors.white)

    local padX = (w >= 36) and 2 or 1
    local cardW = w - (padX - 1) * 2
    cv:drawRoundCard(padX, 3, cardW, 4, colors.gray, colors.lightGray)
    cv:drawText(padX + 2, 4, marqueeText(tostring(state.nowTitle), cardW - 14, os.clock()), colors.white, colors.gray, cardW - 14)
    local sigTxt = wirelessModem and ("CH:" .. CONFIG.WIRELESS_CHANNEL) or tr("NO MODEM", "无无线猫")
    drawSubPill(cv, nil, nil, padX + cardW - utf8Width(sigTxt) - 3, 4, utf8Width(sigTxt) + 2, sigTxt,
        wirelessModem and colors.blue or colors.red, wirelessModem and colors.lime or colors.green)

    local specY = 7
    local specH = math.max(4, h - 9)
    cv:drawRoundCard(padX, specY, cardW, specH + 1, colors.gray, colors.lightGray)
    drawSubpixelWave(cv, padX + 1, specY + 1, cardW - 2, specH - 2, btnList)
    drawSubVolume(cv, btnList, padX, h - 1, cardW, colors.black)
    cv:flush(win, cache)
end

local function renderTo(key, target, renderFn)
    if not target then return end
    pcall(function()
        local win, w, h, cache = getBuffer(key, target)
        win.setVisible(false)
        local btns = {}
        renderFn(win, w, h, btns, cache)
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
        term.write("Pixel Music 2.3  [Monitor Only]")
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
        term.write("Keys: [Q] Quit  [T] Theme  [L] Lang  [G] Wave")
    end)
end

local function drawUI()
    -- 自动随歌取色检测：歌名变化时自动触发 0.5 秒平滑调色板渐变
    local themeObj = THEMES[state.themeIdx] or THEMES[1]
    if themeObj.auto then
        local curSong = state.songs[state.playingIdx]
        local activeTitle = (state.playing and (curSong and curSong.name or state.nowTitle)) or ""
        if activeTitle ~= state.lastPalSong then
            state.lastPalSong = activeTitle
            triggerPaletteMorph(false)
        end
    end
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
    local vizBuf = activeVizBuf or playBuf
    local vizDur = math.max(0.08, #vizBuf / 48000)
    local stepSec = 0.075
    local slices = math.max(1, math.min(24, math.floor(vizDur / stepSec + 0.5)))
    local curSlice = 1

    if #speakers == 0 then
        activeVizBuf = playBuf
        local dur = math.max(0.05, #playBuf / 48000)
        local nSl = math.max(1, math.min(24, math.floor(dur / stepSec + 0.5)))
        local stepDur = dur / nSl
        for s = 1, nSl do
            updateSpectrumFromPCM(playBuf, s, nSl)
            drawUI()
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

    updateSpectrumFromPCM(vizBuf, curSlice, slices)
    drawUI()

    local retryTimer = next(pending) ~= nil and os.startTimer(0.5) or nil
    local animTimer  = next(pending) ~= nil and os.startTimer(stepSec) or nil
    while next(pending) ~= nil do
        local ev, p1 = os.pullEvent()
        if ev == "speaker_audio_empty" and pending[p1] then
            local ok, accepted = pcall(pending[p1].playAudio, playBuf, hwVol)
            if not ok or accepted then
                pending[p1] = nil
            end
        elseif ev == "timer" and p1 == animTimer then
            if curSlice < slices then curSlice = curSlice + 1 end
            updateSpectrumFromPCM(vizBuf, curSlice, slices)
            drawUI()
            animTimer = os.startTimer(stepSec)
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
    activeVizBuf = playBuf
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
        local curSong = state.songs[state.playingIdx]
        state.lastPalSong = (state.playing and (curSong and curSong.name or state.nowTitle)) or ""
        triggerPaletteMorph(false)
        drawUI()
        return
    elseif id == "wave_egg" then
        state.waveStyle = ((state.waveStyle or 1) % 4) + 1
        state.waveBadgeUntil = os.clock() + 1.8
        drawUI()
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
        if state.pocketTab ~= "player" then
            state.pocketSlide = { active = true, start = os.clock(), dur = 0.28, dir = -1, from = state.pocketTab, to = "player" }
            state.pocketTab = "player"
            drawUI()
        end
        return
    elseif id == "ptab_list" then
        if state.pocketTab ~= "list" then
            state.pocketSlide = { active = true, start = os.clock(), dur = 0.28, dir = 1, from = state.pocketTab, to = "list" }
            state.pocketTab = "list"
            drawUI()
        end
        return
    elseif id == "fld_up" then
        if (state.browsePath or "") ~= "" then
            state.browsePath = folderParentPath(state.browsePath)
            state.folderPage = 1
            state.listSlide = { active = true, start = os.clock(), dur = 0.24, dir = -1, from = "folders", to = "folders" }
            state.listView = "folders"
            drawUI()
        end
        return
    elseif id == "fld_back" then
        if #state.folders > 1 and state.listView ~= "folders" then
            state.listSlide = { active = true, start = os.clock(), dur = 0.28, dir = -1, from = state.listView, to = "folders" }
            state.listView = "folders"
            drawUI()
        end
        return
    elseif id == "fld_prev" then
        cycleFolder(-1)
        state.folderFilterRecursive = false
        state.listView = "songs"
        drawUI()
        return
    elseif id == "fld_next" then
        cycleFolder(1)
        state.folderFilterRecursive = false
        state.listView = "songs"
        drawUI()
        return
    elseif id:sub(1, 9) == "fld_open_" then
        local fi = tonumber(id:sub(10))
        local entries = state.dirEntries
        if (not entries) or #entries == 0 then entries = getBrowseEntries(state.browsePath or "") end
        local ent = fi and entries[fi] or nil
        if ent then
            if ent.kind == "dir" then
                -- 含子文件夹（例如 歌手 -> 专辑）：钻入下一级目录
                state.browsePath = ent.path
                state.folderPage = 1
                state.listSlide = { active = true, start = os.clock(), dur = 0.24, dir = 1, from = "folders", to = "folders" }
                state.listView = "folders"
                drawUI()
            else
                -- 叶子目录 / 全部歌曲 / 歌手全部：进入曲目列表
                state.folderFilter = ent.path
                state.folderFilterRecursive = (ent.recursive == true)
                if state.listView ~= "songs" then
                    state.listSlide = { active = true, start = os.clock(), dur = 0.28, dir = 1, from = state.listView, to = "songs" }
                end
                state.listView = "songs"
                state.page = 1
                local vis = getVisibleSongIndices()
                if #vis > 0 then state.selectedIdx = vis[1] end
                drawUI()
            end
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
                state.waveStyle = ((state.waveStyle or 1) % 4) + 1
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
                drawText(win, px + i - 1, midY + 2, "\140", col, colors.black)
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
local function animLoop()
    local lastUiTick = os.clock()
    while state.running do
        local t = os.startTimer(0.05) -- 20 FPS (CC 1 tick = 50ms)
        while state.running do
            local ev, p1 = os.pullEvent("timer")
            if p1 == t then break end
        end
        if not state.running then break end
        local now = os.clock()
        local isLive = (state.playing and not state.paused)
        if isLive then
            state.animPhase = (state.animPhase or 0) + 0.22
            state.beatPulse = math.max(0, (state.beatPulse or 0) - 0.14)
        else
            state.beatPulse = math.max(0, (state.beatPulse or 0) - 0.20)
        end

        -- 0.5s 调色板平滑渐变 + 节拍微呼吸（纯改调色板，零重绘开销）
        stepPaletteAnim(now)

        -- 仅在滑动过渡期间保持 20 FPS 刷帧；播放时每 0.2s 刷一次跑马灯/黑胶/时钟（配合脏行 diff 极省性能）
        local sliding = (state.listSlide and state.listSlide.active) or (state.pocketSlide and state.pocketSlide.active)
        if sliding then
            drawUI()
            lastUiTick = now
        elseif isLive and (now - lastUiTick) >= 0.20 then
            drawUI()
            lastUiTick = now
        elseif (not isLive) and (now - lastUiTick) >= 5.0 then
            drawUI()
            lastUiTick = now
        end
    end
end

if role == "host" then
    parallel.waitForAny(hostAudioLoop, uiAndNetworkLoop, animLoop)
else
    parallel.waitForAny(uiAndNetworkLoop, animLoop)
end

restorePalette(term.current())
if monitor then restorePalette(monitor) end
term.setBackgroundColor(colors.black)
term.setTextColor(colors.white)
term.clear()
term.setCursorPos(1, 1)
print("Pixel Music exited.")
