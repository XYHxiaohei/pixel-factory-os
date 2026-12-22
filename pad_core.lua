-- ============================================================
-- pad_core.lua · Monet Pad OS 核心状态、6大奢华调色板、拼音检索、
-- 无线协议栈 (6699/6688/6677) 与 16 频段实时音频频谱 DSP
-- ============================================================

local CONFIG = {
    ENABLE_CN_UI    = false,
    CN_CHAR_WIDTH   = 2,
    FACTORY_CHANNEL = 6699,
    MUSIC_CHANNEL   = 6688,
    DRONE_CHANNEL   = 6677,
    DRONE_TIMEOUT   = 6.0,
    DEFAULT_QTY     = 16,
    SYNC_INTERVAL   = 2.0,
}
CTX.CONFIG = CONFIG

local FN = CTX.FN

-- [1. 6 套 Material You / 工业奢华莫奈调色板]
-- 颜色槽语义：
--   black=深邃画布底 | gray=悬浮卡片底 | lightGray=浮起胶囊/Dock/槽底
--   brown=柔和次级字 | white=高对比主字 | blue=选中容器/强调底
--   green=高对比深字 | lime=主品牌强调 | cyan=遥测/流体/频谱点缀
--   lightBlue=边框/描边 | yellow=香槟金高亮 | orange=琥珀暖强调
--   red=珊瑚红告警/急停 | pink=频谱峰值/玫瑰粉 | purple=次强调烟紫 | magenta=兰紫
CTX.THEMES = {
    {
        name = "Brass",
        cn   = "拉丝黄铜",
        swatches = { colors.lime, colors.cyan, colors.yellow, colors.pink },
        palette = {
            [colors.black]     = 0x111317,
            [colors.gray]      = 0x1B1E25,
            [colors.lightGray] = 0x282C36,
            [colors.brown]     = 0x9097A6,
            [colors.white]     = 0xF0EDE6,
            [colors.blue]      = 0x292D48,
            [colors.green]     = 0xFFE3D8,
            [colors.lime]      = 0xE0BC75,
            [colors.cyan]      = 0x76C5C4,
            [colors.lightBlue] = 0x8694EC,
            [colors.yellow]    = 0xF0D284,
            [colors.orange]    = 0xE29863,
            [colors.red]       = 0xDC5574,
            [colors.pink]      = 0xF298B2,
            [colors.purple]    = 0x7A6CD6,
            [colors.magenta]   = 0xC2AEF2,
        }
    },
    {
        name = "Emerald",
        cn   = "翡翠霓虹",
        swatches = { colors.lime, colors.cyan, colors.yellow, colors.purple },
        palette = {
            [colors.black]     = 0x0E131A,
            [colors.gray]      = 0x17202B,
            [colors.lightGray] = 0x253242,
            [colors.brown]     = 0x8596AE,
            [colors.white]     = 0xF1F6FA,
            [colors.blue]      = 0x22304C,
            [colors.green]     = 0xFFE3D8,
            [colors.lime]      = 0x34D399,
            [colors.cyan]      = 0x38BDF8,
            [colors.lightBlue] = 0x8494EC,
            [colors.yellow]    = 0xF5CB5C,
            [colors.orange]    = 0xE59342,
            [colors.red]       = 0xE1526E,
            [colors.pink]      = 0xF78BA8,
            [colors.purple]    = 0x7E6BE0,
            [colors.magenta]   = 0xC4AEF6,
        }
    },
    {
        name = "Monet",
        cn   = "睡莲莫奈",
        swatches = { colors.lime, colors.cyan, colors.pink, colors.yellow },
        palette = {
            [colors.black]     = 0x101619,
            [colors.gray]      = 0x192328,
            [colors.lightGray] = 0x27353C,
            [colors.brown]     = 0x8EA4AE,
            [colors.white]     = 0xEDF3F5,
            [colors.blue]      = 0x24364C,
            [colors.green]     = 0xFFE3D8,
            [colors.lime]      = 0x9AD4A8,
            [colors.cyan]      = 0x84C5D8,
            [colors.lightBlue] = 0x8696EC,
            [colors.yellow]    = 0xEAE2A6,
            [colors.orange]    = 0xE7AF82,
            [colors.red]       = 0xD85E7A,
            [colors.pink]      = 0xF2A2B6,
            [colors.purple]    = 0x7C6ED4,
            [colors.magenta]   = 0xC6B2F0,
        }
    },
    {
        name = "Vinyl",
        cn   = "绯夜黑胶",
        swatches = { colors.orange, colors.pink, colors.yellow, colors.cyan },
        palette = {
            [colors.black]     = 0x151113,
            [colors.gray]      = 0x221B1E,
            [colors.lightGray] = 0x33282D,
            [colors.brown]     = 0xA8959B,
            [colors.white]     = 0xF5ECEF,
            [colors.blue]      = 0x362842,
            [colors.green]     = 0xFFE3D8,
            [colors.lime]      = 0xF09D63,
            [colors.cyan]      = 0x8AC4C8,
            [colors.lightBlue] = 0x8C94E6,
            [colors.yellow]    = 0xF3D39C,
            [colors.orange]    = 0xE58454,
            [colors.red]       = 0xE05872,
            [colors.pink]      = 0xF091A6,
            [colors.purple]    = 0x866EC8,
            [colors.magenta]   = 0xD2AEE8,
        }
    },
    {
        name = "Sage",
        cn   = "鼠尾草林",
        swatches = { colors.lime, colors.cyan, colors.yellow, colors.orange },
        palette = {
            [colors.black]     = 0x101411,
            [colors.gray]      = 0x1A211C,
            [colors.lightGray] = 0x27312A,
            [colors.brown]     = 0x8B9B90,
            [colors.white]     = 0xECF1ED,
            [colors.blue]      = 0x263544,
            [colors.green]     = 0xFFE3D8,
            [colors.lime]      = 0x9ED6A1,
            [colors.cyan]      = 0x7EC8D2,
            [colors.lightBlue] = 0x8494E4,
            [colors.yellow]    = 0xE6DF9E,
            [colors.orange]    = 0xE4AD6B,
            [colors.red]       = 0xD45870,
            [colors.pink]      = 0xF09AA8,
            [colors.purple]    = 0x7A6CC8,
            [colors.magenta]   = 0xC4AEEC,
        }
    },
    {
        name = "Nebula",
        cn   = "双子星云",
        swatches = { colors.lime, colors.pink, colors.yellow, colors.cyan },
        palette = {
            [colors.black]     = 0x12101B,
            [colors.gray]      = 0x1E1A2C,
            [colors.lightGray] = 0x2E2842,
            [colors.brown]     = 0x9A91B5,
            [colors.white]     = 0xF2EFFA,
            [colors.blue]      = 0x352B54,
            [colors.green]     = 0xFFE3D8,
            [colors.lime]      = 0xC4A7FF,
            [colors.cyan]      = 0x8CCBF0,
            [colors.lightBlue] = 0x8896EE,
            [colors.yellow]    = 0xF4C15D,
            [colors.orange]    = 0xEA9E6B,
            [colors.red]       = 0xDF5A7A,
            [colors.pink]      = 0xF296C8,
            [colors.purple]    = 0x7C6AD8,
            [colors.magenta]   = 0xD4A8F2,
        }
    },
}

-- Gemini 立绘室专用高还原 16 色调色板 V2（brown="c" 映射为柔粉肤色 0xFFE5DC）
CTX.GEM_PALETTE = {
    [colors.black]     = 0x0F0E17,
    [colors.gray]      = 0x1D1A2B,
    [colors.lightGray] = 0x312A48,
    [colors.white]     = 0xFCF7F8,
    [colors.brown]     = 0xFFE5DC,
    [colors.lightBlue] = 0x8E9AF5,
    [colors.cyan]      = 0xBBC8FF,
    [colors.blue]      = 0x483E82,
    [colors.purple]    = 0x6E63C7,
    [colors.magenta]   = 0xDC8AE8,
    [colors.pink]      = 0xF598B6,
    [colors.yellow]    = 0xF7CD64,
    [colors.orange]    = 0xE59A6E,
    [colors.lime]      = 0x38D9A3,
    [colors.red]       = 0xD14778,
    [colors.green]     = 0x8C587A,
}

CTX.GEM_QUIPS_CN = {
    "盯着你呢，别忘了检查应力够不够用。",
    "有事直接点单就行，我帮你在后台看着仓库。",
    "紫瞳是 DeepMind，金瞳是 Brain，合起来就是双子哦～",
    "再戳我头上的四角星，我可要把你的齿轮藏起来咯。",
    "换上 56×28 掌上平板之后，视野一下子宽敞多了吧！",
    "仓库太乱的话直接点理仓，强迫症看了会很舒服。",
    "20Hz 怎么了？并发盘点一开照样丝滑得像 120 帧！",
    "产线歇着时我已经把转速归零了，安静又省应力。",
    "黑胶唱片转起来配着实时频谱，工坊氛围直接拉满～",
    "放心，15 耐久的砂纸也能继续帮你磨玫瑰石英。",
    "外面吵吵闹闹的随它去，把自己的厂房调顺最实在。",
    "肝完这波记得放首喜欢的收尾曲去睡，别老熬夜哦。",
    "戳我一下合成成功率 +10%（其实是心理安慰啦）。",
    "再戳我就偷偷把转速控制器反转成 -256 RPM 咯～",
    "5x5 动力合成 25 个格子现在一瞬间并发塞满，超解压。",
    "缺料的时候别慌，点一下补产就能顺藤摸瓜补齐。",
    "拉丝黄铜黑配机械动力，工业审美这块咱就没输过。",
    "刚才帮你在后台扫了一圈流体罐，岩浆和牛奶都安好。",
    "有时候什么都不干，光站着听齿轮咔哒响也很治愈呢。",
    "购物车塞满再一键开工，看着进度条狂飙最舒服了。",
    "要不要顺手在音乐台点首歌？干活哪能没有 BGM～",
    "如果哪天觉得太累了，关掉产线去吹吹风也挺好的。",
    "随时待命！不管造电子管还是查矿队，叫我就行。",
    "圆盘声呐雷达一转，哪只矿龟在偷懒都逃不过法眼！",
    "海龟带个空桶下井舀岩浆，简直是地下永动机呀～",
    "今天也辛苦啦，记得顺手看看《莫奈早报》哦～",
    "要不要抽一签？说不定今天下矿第一铲就能撞见大钻石簇！",
}
CTX.GEM_QUIPS_EN = {
    "Watching your factory closely. Keep an eye on SU!",
    "Queue anything you need, I'll watch the vaults.",
    "Purple for DeepMind, gold for Brain -- true Gemini~",
    "Keep poking my star hairpin and I'll hide your cogs!",
    "56x28 Tablet Canvas feels like an iPad Pro, right?",
    "Vaults getting messy? Tap Tidy and I'll defrag it.",
    "Idle-Zero keeps the whole hall quiet at 0 RPM.",
    "Spinning vinyl + live 16-band spectrum -- pure Hi-Fi vibes~",
    "Brass Dark + Create brass: peak industrial aesthetic.",
    "Checked your fluid tanks -- lava and milk look good.",
    "Load up the cart and watch the whole line wake up!",
    "Want a track from the jukebox while we build?",
    "Whenever you're tired, idle the line and take a break.",
    "Always on standby -- from tubes to vaults, I'm here.",
    "Try drawing a fortune -- maybe a giant diamond vein awaits!",
}
CTX.GEM_FORTUNES_CN = {
    "上上签：今日宜下探深层，第一簇就是八连钻石矿！",
    "大吉签：岩浆源头管够，矿队油表永远满格！",
    "上吉签：蜂巢连下三城，零卡死零基岩，丝滑收工！",
    "中吉签：主轴应力稳如老狗，产线与矿队齐头并进。",
    "小吉签：宜插黑匣印特刊，战利品榜再创新高！",
    "上上签：今日全队化身卷王，摸鱼榜空无一人！",
    "吉签：宜配一首好听的 BGM，看看黑胶频谱发发呆。",
    "大吉签：紫水晶与红石双丰收，大仓又该扩建啦！",
}
CTX.GEM_FORTUNES_EN = {
    "GREAT: Dig deep today -- an 8-vein diamond cluster awaits!",
    "LUCKY: Endless lava pools; every turtle's tank stays full!",
    "GOOD: Three sectors cleared in a row with zero stalls!",
    "FAIR: Stress steady, vaults tidy, fleet humming along.",
    "GREAT: Zero slackers today -- full MVP fleet energy!",
    "CHILL: Queue a nice track and enjoy the live spectrum.",
    "LUCKY: Redstone & copper overflow -- time to expand vaults!",
}

CTX.CN_NAMES = {
    ["Golden Sheet"] = "金板", ["Iron Sheet"] = "铁板", ["Copper Sheet"] = "铜板",
    ["Brass Sheet"] = "黄铜板", ["Andesite Casing"] = "安山机壳", ["Brass Casing"] = "黄铜机壳",
    ["Copper Casing"] = "铜机壳", ["Blaze Cake"] = "烈焰人蛋糕", ["Mud"] = "泥巴",
    ["Milk Bucket"] = "牛奶桶", ["Brass Ingot"] = "黄铜锭", ["Blaze Cake Base"] = "烈焰人蛋糕胚",
    ["Clay Ball"] = "黏土球", ["Stone"] = "石头", ["Baked Potato"] = "烤马铃薯",
    ["Soul Sand"] = "灵魂沙", ["Obsidian Dust"] = "黑曜石粉", ["Cinder Flour"] = "余烬面粉",
    ["Stripped Oak"] = "去皮橡木原木", ["Oak Planks"] = "橡木木板", ["Precision Mech"] = "精密构件",
    ["Sturdy Sheet"] = "坚固板", ["Train Track"] = "列车轨道", ["iron_ingot"] = "铁锭",
}

CTX.CATEGORIES = {
    { id = "all",       short = "Al", cn = "全" },
    { id = "parts",     short = "Pt", cn = "件" },
    { id = "kinetic",   short = "Kn", cn = "动" },
    { id = "fluid",     short = "Fl", cn = "液" },
    { id = "logistics", short = "Lg", cn = "物" },
    { id = "redstone",  short = "Rd", cn = "电" },
    { id = "build",     short = "Bd", cn = "建" },
}

CTX.PURPOSE_RULES = {
    { id = "fluid", kws = {
        "pipe", "pump", "tank", "spout", "hose", "drain", "fluid", "valve", "bucket", "steam", "boiler", "blaze_cake",
        "管", "泵", "储罐", "流体", "注液", "阀", "桶", "锅炉", "水", "熔岩", "液"
    }},
    { id = "logistics", kws = {
        "funnel", "tunnel", "chute", "vault", "chest", "barrel", "packager", "frogport", "chain_conveyor", "conveyor",
        "depot", "belt", "package", "toolbox", "mailbox", "stock", "crate", "hopper",
        "漏斗", "隧道", "溜槽", "保险库", "箱", "木桶", "打包", "蛙港", "传送带", "置物台", "邮筒", "物流", "仓储"
    }},
    { id = "redstone", kws = {
        "redstone", "electron", "tube", "link", "display", "nixie", "pulse", "repeater", "comparator", "sensor",
        "observer", "switch", "lever", "button", "torch", "circuit", "chip", "board", "cpu", "computer", "monitor",
        "modem", "speaker", "clock", "contact", "detector", "controller",
        "红石", "电子", "链接", "显示", "辉光", "脉冲", "中继", "比较", "传感", "开关", "电路", "芯片", "电脑", "调制解调"
    }},
    { id = "kinetic", kws = {
        "cogwheel", "shaft", "gear", "gearbox", "clutch", "encased", "press", "mixer", "basin", "saw", "drill",
        "deployer", "crafter", "crushing", "millstone", "wheel", "windmill", "fan", "motor", "flywheel", "bearing",
        "piston", "gantry", "pulley", "harvester", "plough", "sail", "turbine", "engine", "propeller", "speed", "stress",
        "齿轮", "传动", "轴", "压板", "搅拌", "工作盆", "动力", "锯", "钻", "机械手", "合成器", "粉碎", "石磨", "水车", "风车", "鼓风", "马达", "飞轮", "轴承", "引擎", "螺旋桨"
    }},
    { id = "parts", kws = {
        "sheet", "plate", "ingot", "nugget", "rod", "wire", "alloy", "brass", "andesite_alloy", "zinc", "copper",
        "iron", "gold", "steel", "mechanism", "casing", "dust", "crushed", "powder", "raw_", "coal", "coke", "quartz",
        "rose_quartz", "dough", "pulp", "rubber", "plastic", "silicon", "fiber", "string", "leather",
        "板", "锭", "粒", "杆", "丝", "合金", "黄铜", "安山", "锌", "铜", "铁", "金", "钢", "构件", "机壳", "粉", "粗", "石英", "面团", "橡胶", "塑料", "硅"
    }},
}

CTX.KIND_META = {
    press    = { tag = "PRS", bg = colors.orange,    fg = colors.black },
    deploy   = { tag = "DPL", bg = colors.yellow,    fg = colors.black },
    spout    = { tag = "SPT", bg = colors.cyan,      fg = colors.black },
    mix      = { tag = "MIX", bg = colors.lightBlue, fg = colors.black },
    compact  = { tag = "CMP", bg = colors.orange,    fg = colors.black },
    wash     = { tag = "WSH", bg = colors.cyan,      fg = colors.black },
    smelt    = { tag = "SML", bg = colors.red,       fg = colors.white },
    smoke    = { tag = "SMK", bg = colors.orange,    fg = colors.black },
    haunt    = { tag = "HNT", bg = colors.magenta,   fg = colors.black },
    crush    = { tag = "CRS", bg = colors.purple,    fg = colors.white },
    saw      = { tag = "SAW", bg = colors.lime,      fg = colors.black },
    sequence = { tag = "SEQ", bg = colors.purple,    fg = colors.white },
    craft    = { tag = "CRF", bg = colors.yellow,    fg = colors.black },
}

CTX.PLAY_MODES    = { "ALL", "ONE", "RND" }
CTX.PLAY_MODES_CN = { "列表", "单曲", "随机" }
CTX.SPEED_PRESETS = { 0.75, 0.85, 1.0, 1.25, 1.5, 2.0 }
CTX.SLIDER_STEPS  = { 1, 4, 8, 16, 32, 64, 128, 256, 0 }
CTX.VSLIDER_STEPS = { 1, 8, 16, 32, 64, 128, 256, 512 }

-- [2. 全局 OS 状态]
local specInit, peaksInit = {}, {}
for i = 1, 16 do specInit[i] = 0; peaksInit[i] = 0 end

CTX.state = {
    running  = true,
    app      = "home", -- "home" | "factory" | "cart" | "vault" | "fluids" | "music" | "miner" | "drone" | "gemini" | "settings"
    themeIdx = 1,      -- 默认 1: 拉丝黄铜 (Brass)
    spin     = 0,
    animTick = 0,
    toast    = "",
    toastUntil = 0,
    buttons  = {},
    minerAlert = nil,

    gem = {
        pokeUntil  = 0,
        patUntil   = 0,
        heartUntil = 0,
        poseMode   = "auto", -- "auto" | 1(喵爪) | 2(摸头) | 3(比心)
        quipIdx    = 0,
        manual     = false,
        mode       = "auto",
        fortuneTxt = nil,
        xp         = 0,
        lv         = 1,
    },

    drone = {
        lastSeen = -999,
        subTab   = "hud",
        stepSize = 10,
        wp1      = nil,
        wp2      = nil,
        armed    = false,
        mode     = "GOTO",
        locked   = false,
        x = 0, y = 0, z = 0,
        tx = 0, ty = 0, tz = 0,
        vy = 0, tilt = 0, hdg = 0, hz = 0, mass = 0, trim = 0,
        status = "OFFLINE",
    },

    miner = {
        subTab      = "overview", -- "overview" | "turtles" | "track" | "loot"
        summary     = nil,
        lastSummary = 0,
        turtles     = {},
        order       = {},
        selId       = nil,
        page        = 1,
        alerts      = {},
        sonarSound  = true,
        lastBeepAt  = 0,
        dock        = { set = false, x = 0, y = 64, z = 0, dir = 0 },
        calMode     = false,
        calField    = nil,
        calBuf      = { x = "0", y = "64", z = "0", dir = 0 },
        gpsOk       = false,
        gpsPos      = nil,
        gpsAt       = 0,
    },

    fac = {
        subTab         = "list",
        synced         = false,
        category       = "all",
        modFilter      = "fav",
        subCat         = nil,
        dirLevel       = "fav",
        vaultDirLevel  = "items",
        onlyCraftable  = false,
        search         = "",
        searching      = false,
        touchKb        = false,
        favs           = {},
        page           = 1,
        cartPage       = 1,
        selectedIdx    = 1,
        qty            = CONFIG.DEFAULT_QTY,
        hostMode       = "menu",
        outputDest     = "storage",
        hasChest       = false,
        storages       = 0,
        tanks          = 0,
        recipes        = {},
        cart           = {},
        cartActive     = false,
        cartOrderIdx   = 0,
        cartOrderTot   = 0,
        runGoal        = 0,
        runCount       = 0,
        runCountMode   = "stock",
        status         = "Idle",
        mainTask       = "-",
        subTask        = "-",
        progress       = "Idle",
        success        = 0,
        fail           = 0,
        currentBatch   = 1,
        elapsedSec     = 0,
        stopRequested  = false,
        logs           = {},
        vaultItems     = {},
        vaultFavs      = {},
        vaultRecent    = {},
        vaultUsed      = 0,
        vaultTotal     = 0,
        vaultSearch    = "",
        vaultSearching = false,
        vaultTouchKb   = false,
        vaultSubView   = "items",
        vaultModFilter = "all",
        vaultSubCat    = nil,
        vaultTopHogs   = false,
        vaultPage      = 1,
        vaultSelId     = nil,
        vaultQty       = 64,
        expressReady   = false,
        expressAddrs   = { "工地", "宿舍", "停机坪", "仓库" },
        expressAddrIdx = 1,
        kitList        = {},
        kitSelIdx      = 1,
        fluidList      = {},
        fluidPage      = 1,
        kinetic        = { hasAny = false, maxPct = 0, over = false, mainRpm = nil, mainRaw = nil, stressList = {}, speedList = {}, ctrlList = {} },
        fluidSubTab    = "fluids",
        kinPage        = 1,
        lowStock       = {},
        history        = {},
        modLabels      = {},
    },

    mus = {
        subTab          = "player",
        synced          = false,
        songs           = {},
        selectedIdx     = 1,
        playingIdx      = 1,
        page            = 1,
        playing         = false,
        paused          = false,
        volume          = 1.5,
        modeIdx         = 1,
        speedIdx        = 3,
        speed           = 1.0,
        status          = "Ready",
        nowTitle        = "-",
        localAudio      = true,
        folders         = { "ALL" },
        folderFilter    = "ALL",
        folderRecursive = true,
        browsePath      = "",
        listView        = "folders",
        folderPage      = 1,
        posBytes        = 0,
        totalBytes      = 0,
        draggingSeek    = false,
        dragRatio       = 0,
        dragBar         = nil,
        draggingVol     = false,
        dragVolBar      = nil,
        spec            = specInit,
        peaks           = peaksInit,
        lastAudioAt     = 0,
        vinylAngle      = 0,
    },
}

local osState = CTX.state

-- [3. UTF-8、多语言、格式化与拼音引擎]
function FN.tr(en, cn)
    if CONFIG.ENABLE_CN_UI and cn then return cn end
    return en
end

function FN.ico(ascii, uni)
    if CONFIG.ENABLE_CN_UI and uni then return uni end
    return ascii
end

function FN.recLabel(recOrName)
    local isTbl = (type(recOrName) == "table")
    local name = isTbl and recOrName.name or recOrName
    if CONFIG.ENABLE_CN_UI then
        if isTbl and recOrName.cnName and recOrName.cnName ~= "" then
            return recOrName.cnName
        end
        return CTX.CN_NAMES[name] or name or "-"
    end
    return name or "-"
end

function FN.translateStatusCn(st)
    if not st then return "-" end
    if st == "Ready" or st == "Idle" then return "待机就绪" end
    if st == "Target Reached!" then return "已达目标" end
    if st == "Cart Completed!" then return "队列完成" end
    if st == "Storage Full!" then return "仓库已满!" end
    if st == "Output Chest Full!" then return "出货箱满!" end
    if st == "Cancelling & evacuating..." then return "取消并吸出中..." end
    if st == "Evacuating stations..." then return "吸出残留中..." end
    if st == "Cleaning stations..." then return "清理工位" end
    if st == "Stopping after step..." then return "安全停机中" end
    if st:sub(1, 5) == "Need:" then return "缺:" .. st:sub(7) end
    if st == "Processing..." or st == "Deploying..." or st == "Sequencing..." then return "正在加工" end
    if st == "Loading Basin..." or st == "Waiting Basin..." then return "工作盆中" end
    if st:sub(1, 7) == "Feeding" then return "机器投料" end
    if st == "Pushing Fluid..." or st == "Spouting..." then return "正在注液" end
    if st:find("Burner") then return "加热中" end
    return st
end

function FN.utf8Width(s)
    s = tostring(s or "")
    if not CONFIG.ENABLE_CN_UI then return #s end
    local w, i, cnW = 0, 1, CONFIG.CN_CHAR_WIDTH or 2
    while true do
        local b = s:byte(i)
        if not b then break end
        if b < 128 then w = w + 1; i = i + 1
        elseif b < 224 then w = w + cnW; i = i + 2
        elseif b < 240 then w = w + cnW; i = i + 3
        else w = w + cnW; i = i + 4 end
    end
    return w
end

function FN.utf8Truncate(s, maxW)
    s = tostring(s or "")
    if not maxW or maxW <= 0 then return "" end
    if not CONFIG.ENABLE_CN_UI then
        if #s > maxW then
            return (maxW > 2) and (s:sub(1, maxW - 1) .. ".") or s:sub(1, maxW)
        end
        return s
    end
    if FN.utf8Width(s) <= maxW then return s end
    local out, w, i, cnW = {}, 0, 1, CONFIG.CN_CHAR_WIDTH or 2
    local limit = (maxW > 2) and (maxW - 1) or maxW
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

function FN.utf8PopChar(s)
    if not s or s == "" then return "" end
    local i, lastStart = 1, 1
    while true do
        local b = s:byte(i)
        if not b then break end
        lastStart = i
        local step = (b >= 240) and 4 or ((b >= 224) and 3 or ((b >= 192) and 2 or 1))
        i = i + step
    end
    return s:sub(1, lastStart - 1)
end

function FN.wrapTextLines(str, maxW, maxLines)
    local out = {}
    local cur, curW, i = "", 0, 1
    str = tostring(str or "")
    while #out < maxLines do
        local b = str:byte(i)
        if not b then break end
        local step = (b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4))
        local ch = str:sub(i, i + step - 1)
        local cw = (step > 1) and (CONFIG.CN_CHAR_WIDTH or 2) or 1
        if curW + cw > maxW and cur ~= "" then
            table.insert(out, cur)
            cur, curW = ch, cw
        else
            cur = cur .. ch
            curW = curW + cw
        end
        i = i + step
    end
    if cur ~= "" and #out < maxLines then table.insert(out, cur) end
    return out
end

function FN.formatDuration(sec)
    sec = math.max(0, math.floor(sec or 0))
    return string.format("%02d:%02d", math.floor(sec / 60), sec % 60)
end

function FN.formatMusTime(sec)
    if not sec or sec < 0 then return "--:--" end
    local s = math.floor(sec + 0.5)
    return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end

function FN.formatCountShort(n)
    n = tonumber(n) or 0
    if n >= 1000000 then return string.format("%.1fM", n / 1000000) end
    if n >= 10000 then return string.format("%dk", math.floor(n / 1000)) end
    if n >= 1000 then return string.format("%.1fk", n / 1000) end
    return tostring(math.floor(n))
end

function FN.formatMbShort(mb)
    mb = tonumber(mb) or 0
    if mb >= 1000000 then return string.format("%.1fM", mb / 1000000) end
    if mb >= 10000 then return string.format("%dB", math.floor(mb / 1000)) end
    if mb >= 1000 then return string.format("%.1fB", mb / 1000) end
    return tostring(math.floor(mb)) .. "m"
end

function FN.getWorldTimeStr()
    local ok, t = pcall(textutils.formatTime, os.time(), true)
    if ok and t then
        if #t == 4 then t = "0" .. t end
        return t
    end
    return "12:00"
end

function FN.getFluidCol(id)
    local low = tostring(id or ""):lower()
    if low:find("lava") or low:find("magma") then return colors.orange end
    if low:find("water") then return colors.lightBlue end
    if low:find("milk") then return colors.white end
    if low:find("honey") or low:find("oil") or low:find("fuel") or low:find("diesel") then return colors.yellow end
    if low:find("steam") then return colors.lightGray end
    if low:find("blood") or low:find("red") or low:find("berry") then return colors.red end
    if low:find("xp") or low:find("exp") or low:find("slime") or low:find("bio") then return colors.lime end
    if low:find("choc") then return colors.brown end
    return colors.cyan
end

function FN.isChestOut()
    return osState.fac.outputDest == "chest" and osState.fac.hasChest
end

function FN.isDroneOnline()
    return osState.drone and (os.clock() - (osState.drone.lastSeen or -999)) <= CONFIG.DRONE_TIMEOUT
end

function FN.setToast(msg, dur)
    osState.toast = msg or ""
    osState.toastUntil = os.clock() + (dur or 2.2)
end

-- 动态三态表情选择器：自动随互动/听歌/抽签切换，或由用户手动固定 1/2/3
function FN.getActiveGemPose()
    local gem = osState.gem
    if gem.poseMode == 1 or gem.poseMode == 2 or gem.poseMode == 3 then
        return gem.poseMode
    end
    local now = os.clock()
    if now < (gem.heartUntil or 0) or (gem.mode == "fortune" and now < (gem.pokeUntil or 0)) then
        return 3
    end
    if now < (gem.patUntil or 0) or now < (gem.pokeUntil or 0) or (osState.mus.playing and not osState.mus.paused) then
        return 2
    end
    return 1
end

-- 拼音首字母检索表
local PY_RAW = {
    a = "啊阿埃挨哎唉哀皑癌蔼矮艾碍爱隘鞍氨安俺按暗岸胺案肮昂盎凹敖熬翱袄傲奥懊澳",
    b = "芭捌扒叭吧笆八疤巴拔跋靶把耙坝霸罢爸白柏百摆佰败拜稗斑班搬扳般颁板版扮拌伴瓣半办绊邦帮梆榜膀绑棒磅蚌镑傍谤苞胞包褒剥薄雹保堡饱宝抱报暴豹鲍爆杯碑悲卑北辈背贝钡倍狈备惫焙被奔苯本笨崩绷甭泵蹦迸逼鼻比鄙笔彼碧蓖蔽毕毙毖币庇痹闭敝弊必辟壁臂避陛鞭边编贬扁便变卞辨辩辫遍标彪膘表鳖憋别瘪彬斌濒滨宾摈兵冰柄丙秉饼炳病并玻菠播拨钵波博勃搏铂箔伯帛舶脖膊渤泊驳捕卜哺补埠不布步簿部怖孢煲蝙铋钯",
    c = "擦猜裁材才财睬踩采彩菜蔡餐参蚕残惭惨灿苍舱仓沧藏操糙槽曹草厕策侧册测层蹭插叉茬茶查碴搽察岔差诧拆柴豺搀掺蝉馋谗缠铲产阐颤昌猖场尝常长偿肠厂敞畅唱倡超抄钞朝嘲潮巢吵炒车扯撤掣彻澈郴臣辰尘晨忱沉陈趁衬撑称城橙成呈乘程惩澄诚承逞骋秤吃痴持匙池迟弛驰耻齿侈尺赤翅斥炽充冲虫崇宠抽酬畴踌稠愁筹仇绸瞅丑臭初出橱厨躇锄雏滁除楚础储矗搐触处揣川穿椽传船喘串疮窗幢床闯创吹炊捶锤垂春椿醇唇淳纯蠢戳绰疵茨磁雌辞慈瓷词此刺赐次聪葱囱匆从丛凑粗醋簇促蹿篡窜摧崔催脆瘁粹淬翠村存寸磋撮搓措挫错槌",
    d = "搭达答瘩打大呆歹傣戴带殆代贷袋待逮怠耽担丹单郸掸胆旦氮但惮淡诞弹蛋当挡党荡档刀捣蹈倒岛祷导到稻悼道盗德得的蹬灯登等瞪凳邓堤低滴迪敌笛狄涤翟嫡抵底地蒂第帝弟递缔颠掂滇碘点典靛垫电佃甸店惦奠淀殿碉叼雕凋刁掉吊钓调跌爹碟蝶迭谍叠丁盯叮钉顶鼎锭定订丢东冬董懂动栋侗恫冻洞兜抖斗陡豆逗痘都督毒犊独读堵睹赌杜镀肚度渡妒端短锻段断缎堆兑队对墩吨蹲敦顿囤钝盾遁掇哆多夺垛躲朵跺舵剁惰堕炖蚪蠹邸",
    e = "蛾峨鹅俄额讹娥恶厄扼遏鄂饿恩而儿耳尔饵洱二贰锇",
    f = "发罚筏伐乏阀法珐藩帆番翻樊矾钒繁凡烦反返范贩犯饭泛坊芳方肪房防妨仿访纺放菲非啡飞肥匪诽吠肺废沸费芬酚吩氛分纷坟焚汾粉奋份忿愤粪丰封枫蜂峰锋风疯烽逢冯缝讽奉凤佛否夫敷肤孵扶拂辐幅氟符伏俘服浮涪福袱弗甫抚辅俯釜斧脯腑府腐赴副覆赋复傅付阜父腹负富讣附妇缚咐绯蝠",
    g = "噶嘎该改概钙盖溉干甘杆柑竿肝赶感秆敢赣冈刚钢缸肛纲岗港杠篙皋高膏羔糕搞镐稿告哥歌搁戈鸽胳疙割革葛格蛤阁隔铬个各给根跟耕更庚羹埂耿梗工攻功恭龚供躬公宫弓巩汞拱贡共钩勾沟苟狗垢构购够辜菇咕箍估沽孤姑鼓古蛊骨谷股故顾固雇刮瓜剐寡挂褂乖拐怪棺关官冠观管馆罐惯灌贯光广逛瑰规圭硅归龟闺轨鬼诡癸桂柜跪贵刽辊滚棍锅郭国果裹过鲑钴坩埚",
    h = "哈骸孩海氦亥害骇酣憨邯韩含涵寒函喊罕翰撼捍旱憾悍焊汗汉夯杭航壕嚎豪毫郝好耗号浩呵喝荷菏核禾和何合盒貉阂河涸赫褐鹤贺嘿黑痕很狠恨哼亨横衡恒轰哄烘虹鸿洪宏弘红喉侯猴吼厚候后呼乎忽瑚壶葫胡蝴狐糊湖弧虎唬护互沪户花哗华猾滑画划化话槐徊怀淮坏欢环桓还缓换患唤痪豢焕涣宦幻荒慌黄磺蝗簧皇凰惶煌晃幌恍谎灰挥辉徽恢蛔回毁悔慧卉惠晦贿秽会烩汇讳诲绘荤昏婚魂浑混豁活伙火获或惑霍货祸桦馄",
    j = "击圾基机畸稽积箕肌饥迹激讥鸡姬绩缉吉极棘辑籍集及急疾汲即嫉级挤几脊己蓟技冀季伎祭剂悸济寄寂计记既忌际妓继纪嘉枷夹佳家加荚颊贾甲钾假稼价架驾嫁歼监坚尖笺间煎兼肩艰奸缄茧检柬碱硷拣捡简俭剪减荐槛鉴践贱见键箭件健舰剑饯渐溅涧建僵姜将浆江疆蒋桨奖讲匠酱降蕉椒礁焦胶交郊浇骄娇嚼搅铰矫侥脚狡角饺缴绞剿教酵轿较叫窖揭接皆秸街阶截劫节桔杰捷睫竭洁结解姐戒藉芥界借介疥诫届巾筋斤金今津襟紧锦仅谨进靳晋禁近烬浸尽劲荆兢茎睛晶鲸京惊精粳经井警景颈静境敬镜径痉靖竟竞净炯窘揪究纠玖韭久灸九酒厩救旧臼舅咎就疚鞠拘狙疽居驹菊局咀矩举沮聚拒据巨具距踞锯俱句惧炬剧捐鹃娟倦眷卷绢撅攫抉掘倔爵觉决诀绝均菌钧军君峻俊竣浚郡骏戟蕨阱橘",
    k = "喀咖卡咯开揩楷凯慨刊堪勘坎砍看康慷糠扛抗亢炕考拷烤靠坷苛柯棵磕颗科壳咳可渴克刻客课肯啃垦恳坑吭空恐孔控抠口扣寇枯哭窟苦酷库裤夸垮挎跨胯块筷侩快宽款匡筐狂框矿眶旷况亏盔岿窥葵奎魁傀馈愧溃坤昆捆困括扩廓阔蝌铠骷",
    l = "垃拉喇蜡腊辣啦莱来赖蓝婪栏拦篮阑兰澜谰揽览懒缆烂滥琅榔狼廊郎朗浪捞劳牢老佬姥酪烙涝勒乐雷镭蕾磊累儡垒擂肋类泪棱楞冷厘梨犁黎篱狸离漓理李里鲤礼莉荔吏栗丽厉励砾历利傈例俐痢立粒沥隶力璃哩俩联莲连镰廉怜涟帘敛脸链恋炼练粮凉梁粱良两辆量晾亮谅撩聊僚疗燎寥辽潦了撂镣廖料列裂烈劣猎琳林磷霖临邻鳞淋凛赁吝拎玲菱零龄铃伶羚凌灵陵岭领另令溜琉榴硫馏留刘瘤流柳六龙聋咙笼窿隆垄拢陇楼娄搂篓漏陋芦卢颅庐炉掳卤虏鲁麓碌露路赂鹿潞禄录陆戮驴吕铝侣旅履屡缕虑氯律率滤绿峦挛孪滦卵乱掠略抡轮伦仑沦纶论萝螺罗逻锣箩骡裸落洛骆络髅锂铑钌",
    m = "妈麻玛码蚂马骂嘛吗埋买麦卖迈脉瞒馒蛮满蔓曼慢漫谩芒茫盲氓忙莽猫茅锚毛矛铆卯茂冒帽貌贸么玫枚梅酶霉煤没眉媒镁每美昧寐妹媚门闷们萌蒙檬盟锰猛梦孟眯醚靡糜迷谜弥米秘觅泌蜜密幂棉眠绵冕免勉娩缅面苗描瞄藐秒渺庙妙蔑灭民抿皿敏悯闽明螟鸣铭名命谬摸摹蘑模膜磨摩魔抹末莫墨默沫漠寞陌谋牟某拇牡亩姆母墓暮幕募慕木目睦牧穆哞眸莓螨焖",
    n = "拿哪呐钠那娜纳氖乃奶耐奈南男难囊挠脑恼闹淖呢馁内嫩能妮霓倪泥尼拟你匿腻逆溺蔫拈年碾撵捻念娘酿鸟尿捏聂孽啮镊镍涅您柠狞凝宁拧泞牛扭钮纽脓浓农弄奴努怒女暖虐疟挪懦糯诺弩黏",
    o = "哦欧鸥殴藕呕偶沤",
    p = "啪趴爬帕怕琶拍排牌徘湃派攀潘盘磐盼畔判叛乓庞旁耪胖抛咆刨炮袍跑泡呸胚培裴赔陪配佩沛喷盆砰抨烹澎彭蓬棚硼篷膨朋鹏捧碰坯砒霹批披劈琵毗啤脾疲皮匹痞僻屁譬篇偏片骗飘漂瓢票撇瞥拼频贫品聘乒坪苹萍平凭瓶评屏坡泼颇婆破魄迫粕剖扑铺仆莆葡菩蒲埔朴圃普浦谱曝瀑珀",
    q = "期欺栖戚妻七凄漆柒沏其棋奇歧畦崎脐齐旗祈祁骑起岂乞企启契砌器气迄弃汽泣讫掐恰洽牵扦钎铅千迁签仟谦乾黔钱钳前潜遣浅谴堑嵌欠歉枪呛腔羌墙蔷强抢橇锹敲悄桥瞧乔侨巧鞘撬翘峭俏窍切茄且怯窃钦侵亲秦琴勤芹擒禽寝沁青轻氢倾卿清擎晴氰情顷请庆琼穷秋丘邱球求囚酋泅趋区蛆曲躯屈驱渠取娶龋趣去圈颧权醛泉全痊拳犬券劝缺炔瘸却鹊榷确雀裙群犰",
    r = "然燃冉染瓤壤攘嚷让饶扰绕惹热壬仁人忍韧任认刃妊纫扔仍日戎茸蓉荣融熔溶容绒冗揉柔肉茹蠕儒孺如辱乳汝入褥软阮蕊瑞锐闰润若弱",
    s = "撒洒萨腮鳃塞赛三叁伞散桑嗓丧搔骚扫嫂瑟色涩森僧莎砂杀刹沙纱傻啥煞筛晒珊苫杉山删煽衫闪陕擅赡膳善汕扇缮墒伤商赏晌上尚裳梢捎稍烧芍勺韶少哨邵绍奢赊蛇舌舍赦摄射慑涉社设砷申呻伸身深娠绅神沈审婶甚肾慎渗声生甥牲升绳省盛剩胜圣师失狮施湿诗尸虱十石拾时什食蚀实识史矢使屎驶始式示士世柿事拭誓逝势是嗜噬适仕侍释饰氏市恃室视试收手首守寿授售受瘦兽蔬枢梳殊抒输叔舒淑疏书赎孰熟薯暑曙署蜀黍鼠属术述树束戍竖墅庶数漱恕刷耍摔衰甩帅栓拴霜双爽谁水睡税吮瞬顺舜说硕朔烁斯撕嘶思私司丝死肆寺嗣四伺似饲巳松耸怂颂送宋讼诵搜艘擞嗽苏酥俗素速粟僳塑溯宿诉肃酸蒜算虽隋随绥髓碎岁穗遂隧祟孙损笋蓑梭唆缩琐索锁所燧",
    t = "塌他它她塔獭挞蹋踏胎苔抬台泰酞太态汰坍摊贪瘫滩坛檀痰潭谭谈坦毯袒碳探叹炭汤塘搪堂棠膛唐糖倘躺淌趟烫掏涛滔绦萄桃逃淘陶讨套特藤腾疼誊梯剔踢锑提题蹄啼体替嚏惕涕剃屉天添填田甜恬舔腆挑条迢眺跳贴铁帖厅听烃汀廷停亭庭挺艇通桐酮瞳同铜彤童桶捅筒统痛偷投头透凸秃突图徒途涂屠土吐兔湍团推颓腿蜕褪退吞屯臀拖托脱鸵陀驮驼椭妥拓唾恸豚钛饨",
    w = "挖哇蛙洼娃瓦袜歪外豌弯湾玩顽丸烷完碗挽晚皖惋宛婉万腕汪王亡枉网往旺望忘妄威巍微危韦违桅围唯惟为潍维苇萎委伟伪尾纬未蔚味畏胃喂魏位渭谓尉慰卫瘟温蚊文闻纹吻稳紊问嗡翁瓮挝蜗涡窝我斡卧握沃巫呜钨乌污诬屋无芜梧吾吴毋武五捂午舞伍侮坞戊雾晤物勿务悟误鹉",
    x = "昔熙析西硒矽晰嘻吸锡牺稀息希悉膝夕惜熄烯溪汐犀檄袭席习媳喜铣洗系隙戏细瞎虾匣霞辖暇峡侠狭下厦夏吓掀锨先仙鲜纤咸贤衔舷闲涎弦嫌显险现献县腺馅羡宪陷限线相厢镶香箱襄湘乡翔祥详想响享项巷橡像向象萧硝霄削哮嚣销消宵淆晓小孝校肖啸笑效楔些歇蝎鞋协挟携邪斜胁谐写械卸蟹懈泄泻谢屑薪芯锌欣辛新忻心信衅星腥猩惺兴刑型形邢行醒幸杏性姓兄凶胸匈汹雄熊休修羞朽嗅锈秀袖绣墟戌需虚嘘须徐许蓄酗叙旭序畜恤絮婿绪续轩喧宣悬旋玄选癣眩绚靴薛学穴雪血勋熏循旬询寻驯巡殉汛训讯逊迅藓鳕",
    y = "压押鸦鸭呀丫芽牙蚜崖衙涯雅哑亚讶焉咽阉烟淹盐严研蜒岩延言颜阎炎沿奄掩眼衍演艳堰燕厌砚雁唁彦焰宴谚验殃央鸯秧杨扬佯疡羊洋阳氧仰痒养样漾邀腰妖瑶摇尧遥窑谣姚咬舀药要耀椰噎耶爷野冶也页掖业叶曳腋夜液一壹医揖铱依伊衣颐夷遗移仪胰疑沂宜姨彝椅蚁倚已乙矣以艺抑易邑屹亿役臆逸肄疫亦裔意毅忆义益溢诣议谊译异翼翌绎茵荫因殷音阴姻吟银淫寅饮尹引隐印英樱婴鹰应缨莹萤营荧蝇迎赢盈影颖硬映哟拥佣臃痈庸雍踊蛹咏泳涌永恿勇用幽优悠忧尤由邮铀犹油游酉有友右佑釉诱又幼迂淤于盂榆虞愚舆余俞逾鱼愉渝渔隅予娱雨与屿禹宇语羽玉域芋郁吁遇喻峪御愈欲狱育誉浴寓裕预豫驭鸳渊冤元垣袁原援辕园员圆猿源缘远苑愿怨院曰约越跃钥岳粤月悦阅耘云郧匀陨允运蕴酝晕韵孕曜狳疣螈鱿鹦柚",
    z = "匝砸杂栽哉灾宰载再在咱攒暂赞赃脏葬遭糟凿藻枣早澡蚤躁噪造皂灶燥责择则泽贼怎增憎曾赠扎喳渣札轧铡闸眨栅榨咋乍炸诈摘斋宅窄债寨瞻毡詹粘沾盏斩辗崭展蘸栈占战站湛绽樟章彰漳张掌涨杖丈帐账仗胀瘴障招昭找沼赵照罩兆肇召遮折哲蛰辙者锗蔗这浙珍斟真甄砧臻贞针侦枕疹诊震振镇阵蒸挣睁征狰争怔整拯正政帧症郑证芝枝支吱蜘知肢脂汁之织职直植殖执值侄址指止趾只旨纸志挚掷至致置帜峙制智秩稚质炙痔滞治窒中盅忠钟衷终种肿重仲众舟周州洲诌粥轴肘帚咒皱宙昼骤珠株蛛朱猪诸诛逐竹烛煮拄瞩嘱主著柱助蛀贮铸筑住注祝驻抓爪拽专砖转撰赚篆桩庄装妆撞壮状椎锥追赘坠缀谆准捉拙卓桌琢茁酌啄着灼浊兹咨资姿滋淄孜紫仔籽滓子自渍字鬃棕踪宗综总纵邹走奏揍租足卒族祖诅阻组钻纂嘴醉最罪尊遵昨左佐柞做作坐座赭粽",
}
local PY_MAP, PY_CACHE = nil, {}
local function ensurePinyinMap()
    if PY_MAP then return end
    PY_MAP = {}
    for letter, str in pairs(PY_RAW) do
        local i = 1
        while true do
            local b = str:byte(i)
            if not b then break end
            local step = (b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4))
            PY_MAP[str:sub(i, i + step - 1)] = letter
            i = i + step
        end
    end
    PY_RAW = nil
end

function FN.toPinyinInitials(s)
    if type(s) ~= "string" or s == "" then return "" end
    local cached = PY_CACHE[s]
    if cached ~= nil then return cached end
    ensurePinyinMap()
    local out, i = {}, 1
    while true do
        local b = s:byte(i)
        if not b then break end
        if b < 128 then
            if (b >= 48 and b <= 57) or (b >= 65 and b <= 90) or (b >= 97 and b <= 122) then
                table.insert(out, string.char((b >= 65 and b <= 90) and (b + 32) or b))
            end
            i = i + 1
        else
            local step = (b < 224) and 2 or ((b < 240) and 3 or 4)
            local py = PY_MAP[s:sub(i, i + step - 1)]
            if py then table.insert(out, py) end
            i = i + step
        end
    end
    local res = table.concat(out)
    PY_CACHE[s] = res
    return res
end

-- [4. 持久化：双子羁绊 & 矿队母站标定]
function FN.loadGemBond()
    if not fs.exists("/gem_bond.dat") then return end
    local f = fs.open("/gem_bond.dat", "r")
    if not f then return end
    local ok, d = pcall(textutils.unserialize, f.readAll())
    f.close()
    if ok and type(d) == "table" then
        osState.gem.xp = tonumber(d.xp) or 0
        osState.gem.lv = math.max(1, math.min(99, math.floor((osState.gem.xp or 0) / 5) + 1))
    end
end

function FN.addGemXp(pts)
    osState.gem.xp = (osState.gem.xp or 0) + (pts or 1)
    local newLv = math.max(1, math.min(99, math.floor(osState.gem.xp / 5) + 1))
    local leveled = (newLv > (osState.gem.lv or 1))
    osState.gem.lv = newLv
    local f = fs.open("/gem_bond.dat", "w")
    if f then
        f.write(textutils.serialize({ xp = osState.gem.xp, lv = osState.gem.lv }))
        f.close()
    end
    return leveled
end

local DOCK_FILE = "/miner_dock.dat"
CTX.DOCK_DIRS = {
    [0] = { cn = "北(-Z)", short = "北" },
    [1] = { cn = "东(+X)", short = "东" },
    [2] = { cn = "南(+Z)", short = "南" },
    [3] = { cn = "西(-X)", short = "西" },
}

function FN.loadMinerDock()
    if not fs.exists(DOCK_FILE) then return end
    local f = fs.open(DOCK_FILE, "r")
    if not f then return end
    local ok, data = pcall(textutils.unserialize, f.readAll())
    f.close()
    if ok and type(data) == "table" and data.set then
        osState.miner.dock = {
            set = true,
            x   = math.floor(tonumber(data.x) or 0),
            y   = math.floor(tonumber(data.y) or 64),
            z   = math.floor(tonumber(data.z) or 0),
            dir = (tonumber(data.dir) or 0) % 4,
        }
    end
end

function FN.saveMinerDock()
    local f = fs.open(DOCK_FILE, "w")
    if f then
        f.write(textutils.serialize(osState.miner.dock))
        f.close()
    end
end

function FN.relToWorld(tx, ty, tz)
    local d = osState.miner.dock
    if not (d and d.set) then return nil end
    local rx, ry, rz = tonumber(tx) or 0, tonumber(ty) or 0, tonumber(tz) or 0
    local wx, wz
    if d.dir == 0 then wx = d.x + rx; wz = d.z - rz
    elseif d.dir == 1 then wx = d.x + rz; wz = d.z + rx
    elseif d.dir == 2 then wx = d.x - rx; wz = d.z + rz
    else wx = d.x - rz; wz = d.z - rx end
    return math.floor(wx + 0.5), math.floor(d.y + ry + 0.5), math.floor(wz + 0.5)
end

function FN.bearingArrow8(dx, dz)
    if math.abs(dx) < 0.8 and math.abs(dz) < 0.8 then return "◎脚下", 0 end
    local hDist = math.sqrt(dx * dx + dz * dz)
    local ang = math.deg(math.atan2(dx, -dz))
    if ang < 0 then ang = ang + 360 end
    local idx = math.floor((ang + 22.5) / 45) % 8
    local arrows = {
        [0] = "↑北", [1] = "↗东北", [2] = "→东", [3] = "↘东南",
        [4] = "↓南", [5] = "↙西南", [6] = "←西", [7] = "↖西北",
    }
    return arrows[idx] or "↑北", hDist
end

function FN.tryPollGps(timeoutSec)
    if not gps or not gps.locate then return false end
    local ok, gx, gy, gz = pcall(gps.locate, timeoutSec or 0.5)
    if ok and gx and gy and gz then
        osState.miner.gpsOk  = true
        osState.miner.gpsPos = { x = gx, y = gy, z = gz }
        osState.miner.gpsAt  = os.clock()
        return true
    end
    return false
end

function FN.minerPhaseShort(t, online)
    if not online then return "失联", colors.red end
    local p = tostring(t.phase or "mining")
    if p == "mining"    then return "采矿", colors.lime end
    if p == "holding"   then return "排队", colors.yellow end
    if p == "returning" then return "返航", colors.cyan end
    if p == "unloading" then return "卸货", colors.orange end
    if p == "refueling" then return "补油", colors.yellow end
    if p == "paused"    then return "暂停", colors.lightGray end
    if p == "done"      then return "完工", colors.lime end
    if p == "bedrock"   then return "基岩", colors.purple end
    if p == "blocked"   then return "受阻", colors.red end
    return p, colors.white
end

-- [5. 配方 / 仓库 / 音乐目录检索与过滤]
function FN.getPadRecipeMod(rec)
    if not rec then return "minecraft" end
    if rec.mod and rec.mod ~= "" then return tostring(rec.mod):lower() end
    local ns = tostring(rec.output or ""):match("^([^:]+):")
    return (ns and ns ~= "") and ns:lower() or "minecraft"
end

function FN.getPadModLabel(modId)
    if modId == "fav" then return FN.tr("*Fav", "★藏") end
    if modId == "all" then return FN.tr("All", "全部") end
    local low = tostring(modId or ""):lower()
    if CONFIG.ENABLE_CN_UI and type(osState.fac.modLabels) == "table" and osState.fac.modLabels[low] then
        return osState.fac.modLabels[low]
    end
    local cnMap = {
        minecraft = "原版", create = "机械", createaddition = "新纪",
        createdieselgenerators = "柴油", farmersdelight = "农夫", farm_and_charm = "农庄",
        kaleidoscope_cookery = "森罗", aeronautics = "航空", create_aeronautics = "航空",
        computercraft = "电脑", sophisticatedstorage = "精妙", storagedrawers = "抽屉",
    }
    if CONFIG.ENABLE_CN_UI and cnMap[low] then return cnMap[low] end
    local pretty = low:sub(1, 1):upper() .. low:sub(2)
    return (#pretty > 6) and pretty:sub(1, 6) or pretty
end

function FN.getPadSubLabel(subId)
    local map = {
        __ALL__ = { en = "All in Group",  cn = "全部展开" },
        tech    = { en = "Redstone/Tech", cn = "红石与机械" },
        tools   = { en = "Tools & Gear",  cn = "工具与装备" },
        build   = { en = "Building",      cn = "建筑与石木" },
        decor   = { en = "Functional",    cn = "功能与装饰" },
        mat     = { en = "Ores & Mat",    cn = "矿物与材料" },
        food    = { en = "Food & Cook",   cn = "食物与烹饪" },
        misc    = { en = "Other Items",   cn = "其他物品" },
    }
    local m = map[subId]
    return m and FN.tr(m.en, m.cn) or tostring(subId or "-")
end

function FN.getPadRecipePurpose(rec)
    if not rec then return "build" end
    if rec._purpose then return rec._purpose end
    local hay = (tostring(rec.output or "") .. " " .. tostring(rec.name or "") .. " " .. tostring(FN.recLabel(rec) or "")):lower()
    for _, rule in ipairs(CTX.PURPOSE_RULES) do
        for _, kw in ipairs(rule.kws) do
            if hay:find(kw, 1, true) then
                rec._purpose = rule.id
                return rule.id
            end
        end
    end
    if rec.kind == "spout" then rec._purpose = "fluid"; return "fluid" end
    if rec.kind == "press" or rec.kind == "crush" or rec.kind == "smelt" or rec.kind == "wash" then
        rec._purpose = "parts"; return "parts"
    end
    rec._purpose = "build"
    return "build"
end

function FN.isPadFav(rec)
    if not rec then return false end
    local favs = osState.fac.favs or {}
    if favs[rec.name] == true then return true end
    if rec.output and favs["out:" .. tostring(rec.output)] == true then return true end
    return false
end

function FN.getPadRecipeModCounts()
    local fac = osState.fac
    local counts, total = {}, 0
    for _, rec in ipairs(fac.recipes) do
        if (fac.category == "all") or (FN.getPadRecipePurpose(rec) == fac.category) then
            local m = FN.getPadRecipeMod(rec)
            counts[m] = (counts[m] or 0) + 1
            total = total + 1
        end
    end
    local mods = {}
    for m, c in pairs(counts) do table.insert(mods, { id = m, count = c }) end
    table.sort(mods, function(a, b)
        if a.id == "create" then return true end
        if b.id == "create" then return false end
        if a.id == "minecraft" then return true end
        if b.id == "minecraft" then return false end
        return a.count > b.count
    end)
    local out = {}
    if total > 0 then table.insert(out, { id = "all", count = total }) end
    for _, e in ipairs(mods) do table.insert(out, e) end
    return out
end

function FN.getPadSubFolders()
    local fac = osState.fac
    local modF = fac.modFilter or "fav"
    local counts, total = {}, 0
    for _, rec in ipairs(fac.recipes) do
        local catOk = (fac.category == "all") or (FN.getPadRecipePurpose(rec) == fac.category)
        local modOk = (modF == "all") or (FN.getPadRecipeMod(rec) == modF)
        if catOk and modOk then
            local sc = rec.subcat or "misc"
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

function FN.getFilteredRecipes()
    local fac = osState.fac
    local q = (fac.search or ""):lower()
    local modF = fac.modFilter or "fav"
    local favOut, normOut = {}, {}
    for i, rec in ipairs(fac.recipes) do
        local isFav = FN.isPadFav(rec)
        local craftOk = (not fac.onlyCraftable) or ((not rec.missing) and ((rec.maxCraft or 0) > 0))
        local catOk = (q == "" and modF == "fav") or (fac.category == "all") or (FN.getPadRecipePurpose(rec) == fac.category)
        local modOk = true
        if q == "" then
            if modF == "fav" then modOk = isFav
            elseif modF ~= "all" then modOk = (FN.getPadRecipeMod(rec) == modF) end
        elseif modF ~= "all" and modF ~= "fav" then
            modOk = (FN.getPadRecipeMod(rec) == modF)
        end
        local subOk = true
        if q == "" and modF ~= "fav" and fac.category == "all" and fac.subCat and fac.subCat ~= "__ALL__" then
            subOk = ((rec.subcat or "misc") == fac.subCat)
        end
        if craftOk and catOk and modOk and subOk then
            local matchOk = true
            if q ~= "" then
                local cn = FN.recLabel(rec):lower()
                local en = (rec.name or ""):lower()
                local outId = (rec.output or ""):lower()
                local modId = FN.getPadRecipeMod(rec)
                local tag = ((CTX.KIND_META[rec.kind] and CTX.KIND_META[rec.kind].tag) or ""):lower()
                local py = FN.toPinyinInitials(FN.recLabel(rec))
                matchOk = cn:find(q, 1, true) or en:find(q, 1, true) or outId:find(q, 1, true)
                    or modId:find(q, 1, true) or tag:find(q, 1, true) or py:find(q, 1, true)
            end
            if matchOk then
                local e = { idx = i, rec = rec }
                if isFav then table.insert(favOut, e) else table.insert(normOut, e) end
            end
        end
    end
    for _, e in ipairs(normOut) do table.insert(favOut, e) end
    return favOut
end

function FN.getCartQty(recIdx)
    for _, item in ipairs(osState.fac.cart) do
        if item.recIdx == recIdx then return item.qty end
    end
    return 0
end

function FN.getCartTotals()
    local pcs = 0
    for _, item in ipairs(osState.fac.cart) do pcs = pcs + (item.qty or 0) end
    return #osState.fac.cart, pcs
end

function FN.getPadVaultModCounts()
    local counts, total, byId = {}, 0, {}
    for _, it in ipairs(osState.fac.vaultItems) do
        byId[it.id] = true
        local m = it.mod or (it.id and it.id:match("^([^:]+):")) or "other"
        counts[m] = (counts[m] or 0) + 1
        total = total + 1
    end
    local mods = {}
    for m, c in pairs(counts) do table.insert(mods, { id = m, count = c }) end
    table.sort(mods, function(a, b)
        if a.count == b.count then return a.id < b.id end
        return a.count > b.count
    end)
    local favCnt, recCnt = 0, 0
    for id, v in pairs(osState.fac.vaultFavs or {}) do if v and byId[id] then favCnt = favCnt + 1 end end
    for _, id in ipairs(osState.fac.vaultRecent or {}) do if byId[id] then recCnt = recCnt + 1 end end
    local out = {
        { id = "__vfav__", count = favCnt },
        { id = "__vrecent__", count = recCnt },
    }
    if total > 0 then table.insert(out, { id = "all", count = total }) end
    for _, e in ipairs(mods) do table.insert(out, e) end
    return out
end

function FN.getPadVaultSubFolders()
    local mf = osState.fac.vaultModFilter or "all"
    local counts, total = {}, 0
    for _, it in ipairs(osState.fac.vaultItems) do
        local m = it.mod or (it.id and it.id:match("^([^:]+):")) or "other"
        if (mf == "all") or (m == mf) then
            local sc = it.subcat or "misc"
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

function FN.getFilteredPadVault()
    local q = (osState.fac.vaultSearch or ""):lower()
    local mf = osState.fac.vaultModFilter or "all"
    local scf = osState.fac.vaultSubCat
    local out = {}
    if mf == "__vrecent__" then
        local byId = {}
        for _, it in ipairs(osState.fac.vaultItems) do byId[it.id] = it end
        for _, rid in ipairs(osState.fac.vaultRecent or {}) do
            local it = byId[rid]
            if it then
                local okQ = (q == "") or it.name:lower():find(q, 1, true) or it.id:lower():find(q, 1, true) or FN.toPinyinInitials(it.name):find(q, 1, true)
                if okQ then table.insert(out, it) end
            end
        end
    else
        for _, it in ipairs(osState.fac.vaultItems) do
            local m = it.mod or (it.id and it.id:match("^([^:]+):")) or "other"
            local okMod = (mf == "all")
                or (mf == "__vfav__" and osState.fac.vaultFavs and osState.fac.vaultFavs[it.id] == true)
                or (m == mf)
            local okSub = true
            if q == "" and (not osState.fac.vaultTopHogs) and scf and scf ~= "FOLDERS" and scf ~= "__ALL__" then
                okSub = ((it.subcat or "misc") == scf)
            end
            local okQ = (q == "") or it.name:lower():find(q, 1, true) or it.id:lower():find(q, 1, true) or FN.toPinyinInitials(it.name):find(q, 1, true)
            if okMod and okSub and okQ then table.insert(out, it) end
        end
    end
    if osState.fac.vaultTopHogs then
        table.sort(out, function(a, b)
            local sa, sb = a.slots or 1, b.slots or 1
            if sa == sb then return (a.count or 0) > (b.count or 0) end
            return sa > sb
        end)
        local top = {}
        for i = 1, math.min(10, #out) do top[i] = out[i] end
        return top
    end
    return out
end

function FN.findPadRecipeForItem(itemId)
    if not itemId or itemId == "" then return nil, nil end
    local fallbackIdx, fallbackRec = nil, nil
    for i, rec in ipairs(osState.fac.recipes) do
        if rec.output == itemId then
            if not rec.missing then return i, rec
            elseif not fallbackIdx then fallbackIdx, fallbackRec = i, rec end
        end
    end
    return fallbackIdx, fallbackRec
end

-- 音乐目录树
function FN.padNormFolder(f)
    if type(f) ~= "string" or f == "" or f == "ROOT" then return "Default" end
    return f
end

function FN.padFolderLastSeg(f)
    if not f or f == "" or f == "ALL" then return FN.tr("All", "全部") end
    if f == "Default" or f == "ROOT" then return FN.tr("Default", "默认") end
    return f:match("([^/]+)$") or f
end

function FN.padFolderParentPath(p)
    if not p or p == "" then return "" end
    return p:match("^(.+)/[^/]+$") or ""
end

function FN.padIsSongInFolderPath(songFolder, targetPath, recursive)
    local sf = FN.padNormFolder(songFolder)
    if not targetPath or targetPath == "ALL" or targetPath == "" then return true end
    local tp = FN.padNormFolder(targetPath)
    if sf == tp then return true end
    if recursive and sf:sub(1, #tp + 1) == (tp .. "/") then return true end
    return false
end

function FN.getPadMusBrowseEntries(bp)
    bp = bp or ""
    local subCounts, subHasChildren, subOrder = {}, {}, {}
    local directCount, totalUnder, defaultCount = 0, 0, 0
    local prefix = (bp ~= "") and (bp .. "/") or ""
    local pLen = #prefix
    for _, s in ipairs(osState.mus.songs or {}) do
        local sf = FN.padNormFolder(s.folder)
        if bp == "" then
            totalUnder = totalUnder + 1
            if sf == "Default" then
                defaultCount = defaultCount + 1
            else
                local slash = sf:find("/", 1, true)
                local top = slash and sf:sub(1, slash - 1) or sf
                if not subCounts[top] then subCounts[top] = 0; table.insert(subOrder, top) end
                subCounts[top] = subCounts[top] + 1
                if slash then subHasChildren[top] = true end
            end
        else
            if sf == bp then
                directCount = directCount + 1; totalUnder = totalUnder + 1
            elseif sf:sub(1, pLen) == prefix then
                totalUnder = totalUnder + 1
                local rest = sf:sub(pLen + 1)
                local slash = rest:find("/", 1, true)
                local childSeg = slash and rest:sub(1, slash - 1) or rest
                local childPath = bp .. "/" .. childSeg
                if not subCounts[childPath] then subCounts[childPath] = 0; table.insert(subOrder, childPath) end
                subCounts[childPath] = subCounts[childPath] + 1
                if slash then subHasChildren[childPath] = true end
            end
        end
    end
    table.sort(subOrder, function(a, b) return a:lower() < b:lower() end)
    local entries = {}
    if bp == "" then
        table.insert(entries, { kind = "all", path = "ALL", label = FN.tr("All Tracks", "全部歌曲"), count = totalUnder, recursive = true })
        for _, path in ipairs(subOrder) do
            table.insert(entries, {
                kind = subHasChildren[path] and "dir" or "leaf",
                path = path, label = FN.padFolderLastSeg(path),
                count = subCounts[path] or 0, hasSub = subHasChildren[path] == true,
            })
        end
        if defaultCount > 0 and #subOrder > 0 then
            table.insert(entries, { kind = "leaf", path = "Default", label = FN.tr("Default", "默认"), count = defaultCount, hasSub = false })
        end
    else
        if #subOrder > 0 and totalUnder > 0 then
            table.insert(entries, { kind = "all_here", path = bp, label = FN.tr("All: ", "全部·") .. FN.padFolderLastSeg(bp), count = totalUnder, recursive = true })
        end
        for _, path in ipairs(subOrder) do
            table.insert(entries, {
                kind = subHasChildren[path] and "dir" or "leaf",
                path = path, label = FN.padFolderLastSeg(path),
                count = subCounts[path] or 0, hasSub = subHasChildren[path] == true,
            })
        end
        if directCount > 0 and #subOrder > 0 then
            table.insert(entries, { kind = "direct_here", path = bp, label = FN.tr("Singles", "散曲/单曲"), count = directCount, recursive = false })
        end
    end
    return entries
end

function FN.rebuildPadMusFolders()
    local mus = osState.mus
    local seen, list = {}, { "ALL" }
    for _, s in ipairs(mus.songs or {}) do
        local f = FN.padNormFolder(s.folder)
        if not seen[f] then seen[f] = true; table.insert(list, f) end
    end
    mus.folders = list
    if #list <= 1 then
        mus.listView = "songs"; mus.browsePath = ""; mus.folderFilter = "ALL"; mus.folderRecursive = true
    elseif mus.browsePath and mus.browsePath ~= "" then
        if #FN.getPadMusBrowseEntries(mus.browsePath) == 0 then mus.browsePath = "" end
    end
end

function FN.getPadVisibleSongs()
    local mus, out = osState.mus, {}
    for i, s in ipairs(mus.songs or {}) do
        if FN.padIsSongInFolderPath(s.folder, mus.folderFilter, mus.folderRecursive ~= false) then
            table.insert(out, i)
        end
    end
    return out
end

-- [6. 实时 16 频段 Goertzel 频谱分析器（直接解析 6688 音频流）]
local okDfpwm, dfpwm = pcall(require, "cc.audio.dfpwm")
if not okDfpwm then dfpwm = nil end
local rxDecoder = dfpwm and dfpwm.make_decoder() or nil

local GZ_N = 96
local GZ_HANN = {}
for i = 1, GZ_N do
    GZ_HANN[i] = 0.5 * (1 - math.cos(2 * math.pi * (i - 1) / (GZ_N - 1)))
end
local GZ_BANDS = {
    { f = 70,   step = 8, gain = 0.85 }, { f = 115,  step = 8, gain = 0.92 },
    { f = 180,  step = 8, gain = 1.00 }, { f = 270,  step = 8, gain = 1.08 },
    { f = 410,  step = 8, gain = 1.18 }, { f = 620,  step = 4, gain = 1.28 },
    { f = 920,  step = 4, gain = 1.40 }, { f = 1350, step = 4, gain = 1.55 },
    { f = 1950, step = 2, gain = 1.72 }, { f = 2750, step = 2, gain = 1.92 },
    { f = 3700, step = 2, gain = 2.15 }, { f = 4900, step = 2, gain = 2.40 },
    { f = 6300, step = 2, gain = 2.65 }, { f = 7900, step = 2, gain = 2.90 },
    { f = 9600, step = 2, gain = 3.15 }, { f = 11200,step = 2, gain = 3.40 },
}
for _, bd in ipairs(GZ_BANDS) do
    local fs = 48000 / bd.step
    bd.coeff = 2 * math.cos(2 * math.pi * bd.f / fs)
end

local specAgcPeak = 22.0

function FN.updateAudioSpectrum(pcm)
    if type(pcm) ~= "table" or #pcm < 256 then return end
    local n = #pcm
    local mid = math.floor(n * 0.5)
    local mus = osState.mus
    mus.lastAudioAt = os.clock()

    local maxRaw = 8.0
    local raw = {}
    for b = 1, 16 do
        local bd = GZ_BANDS[b]
        local st = bd.step
        local span = GZ_N * st
        local s0 = math.max(1, math.min(n - span + 1, mid - math.floor(span * 0.5)))
        local coeff = bd.coeff
        local q1, q2 = 0, 0
        for i = 1, GZ_N do
            local idx = s0 + (i - 1) * st
            local x = (pcm[idx] or 0) * GZ_HANN[i]
            local q0 = coeff * q1 - q2 + x
            q2 = q1
            q1 = q0
        end
        local power = q1 * q1 + q2 * q2 - coeff * q1 * q2
        local mag = (power > 0 and math.sqrt(power) or 0) * (bd.gain / GZ_N)
        raw[b] = mag
        if mag > maxRaw then maxRaw = mag end
    end

    specAgcPeak = specAgcPeak * 0.88 + math.max(14.0, maxRaw) * 0.12
    local norm = math.max(12.0, specAgcPeak)
    for b = 1, 16 do
        local v = math.max(0, math.min(1, (raw[b] / norm) ^ 0.78))
        local cur = mus.spec[b] or 0
        mus.spec[b] = (v > cur) and (cur * 0.25 + v * 0.75) or (cur * 0.65 + v * 0.35)
        if mus.spec[b] >= (mus.peaks[b] or 0) then
            mus.peaks[b] = mus.spec[b]
        end
    end
end

function FN.stepSpectrumAnim()
    local mus = osState.mus
    local isPlay = (mus.playing and not mus.paused)
    local now = os.clock()
    if isPlay then
        mus.vinylAngle = ((mus.vinylAngle or 0) + 0.38) % (math.pi * 2)
        if (now - (mus.lastAudioAt or 0)) > 1.3 then
            -- 无音频流包时，温和律动占位
            local t = now * 3.8
            for b = 1, 16 do
                local v = 0.28 + 0.36 * math.abs(math.sin(t + b * 0.52)) + 0.22 * math.abs(math.cos(t * 1.4 - b * 0.31))
                v = math.min(0.95, v * (1.08 - b * 0.025))
                mus.spec[b] = (mus.spec[b] or 0) * 0.45 + v * 0.55
                if mus.spec[b] > (mus.peaks[b] or 0) then mus.peaks[b] = mus.spec[b] end
            end
        else
            for b = 1, 16 do
                mus.spec[b] = math.max(0, (mus.spec[b] or 0) * 0.90)
                mus.peaks[b] = math.max(mus.spec[b], (mus.peaks[b] or 0) - 0.035)
            end
        end
    else
        for b = 1, 16 do
            mus.spec[b] = math.max(0, (mus.spec[b] or 0) * 0.72)
            mus.peaks[b] = math.max(0, (mus.peaks[b] or 0) - 0.05)
        end
    end
end

-- [7. 无线调制解调器与全频道协议栈]
CTX.modem = nil
CTX.localSpeaker = nil

function FN.findModem()
    CTX.modem = nil
    CTX.localSpeaker = peripheral.find("speaker")
    if peripheral.getType("back") == "modem" then
        local m = peripheral.wrap("back")
        if m and m.isWireless and m.isWireless() then CTX.modem = m end
    end
    if not CTX.modem then
        for _, name in ipairs(peripheral.getNames()) do
            if peripheral.getType(name) == "modem" then
                local m = peripheral.wrap(name)
                if m and m.isWireless and m.isWireless() then CTX.modem = m; break end
            end
        end
    end
    if CTX.modem then
        pcall(CTX.modem.open, CONFIG.FACTORY_CHANNEL)
        pcall(CTX.modem.open, CONFIG.MUSIC_CHANNEL)
        pcall(CTX.modem.open, CONFIG.DRONE_CHANNEL)
    end
    return CTX.modem ~= nil
end

function FN.sendFactoryCmd(action, extra)
    if not CTX.modem then return false end
    local pkt = extra or {}
    pkt.kind = "factory_cmd"; pkt.action = action; pkt.ch = CONFIG.FACTORY_CHANNEL
    return pcall(CTX.modem.transmit, CONFIG.FACTORY_CHANNEL, CONFIG.FACTORY_CHANNEL, pkt)
end

function FN.sendMusicCmd(action, arg)
    if not CTX.modem then return false end
    return pcall(CTX.modem.transmit, CONFIG.MUSIC_CHANNEL, CONFIG.MUSIC_CHANNEL, {
        kind = "cmd", action = action, arg = arg, ch = CONFIG.MUSIC_CHANNEL,
    })
end

function FN.sendDroneCmd(action, extra)
    if not CTX.modem then return false end
    local pkt = extra or {}
    pkt.kind = "drone_cmd"; pkt.action = action; pkt.ch = CONFIG.DRONE_CHANNEL
    return pcall(CTX.modem.transmit, CONFIG.DRONE_CHANNEL, CONFIG.DRONE_CHANNEL, pkt)
end

function FN.sendMinerCmd(target, action)
    if not CTX.modem then return false end
    return pcall(CTX.modem.transmit, CONFIG.FACTORY_CHANNEL, CONFIG.FACTORY_CHANNEL, {
        kind = "miner_cmd", target = target or "all", action = action,
    })
end

function FN.tickSonarBeep(t)
    local mn = osState.miner
    local spk = CTX.localSpeaker
    if not (mn.sonarSound and spk and spk.playNote) then return end
    if osState.app ~= "miner" or mn.subTab ~= "track" or mn.calMode then return end
    if not (t and t.id == mn.selId and type(t.dist) == "number") then return end
    local now, d = os.clock(), t.dist
    local interval, pitch
    if d < 8 then interval, pitch = 0.35, 22
    elseif d < 20 then interval, pitch = 0.70, 18
    elseif d < 45 then interval, pitch = 1.15, 14
    elseif d < 90 then interval, pitch = 1.85, 10
    else interval, pitch = 2.60, 6 end
    if (now - (mn.lastBeepAt or 0)) >= interval then
        mn.lastBeepAt = now
        pcall(spk.playNote, "bit", 0.32, pitch)
    end
end

function FN.handleModemPacket(ch, msg, dist)
    if ch == CONFIG.DRONE_CHANNEL and msg.kind == "drone_state" then
        local dr = osState.drone
        dr.lastSeen = os.clock()
        dr.armed  = msg.armed == true
        dr.mode   = msg.mode or "GOTO"
        dr.locked = msg.locked == true
        dr.x  = tonumber(msg.x)  or dr.x
        dr.y  = tonumber(msg.y)  or dr.y
        dr.z  = tonumber(msg.z)  or dr.z
        dr.tx = tonumber(msg.tx) or dr.tx
        dr.ty = tonumber(msg.ty) or dr.ty
        dr.tz = tonumber(msg.tz) or dr.tz
        dr.vy = tonumber(msg.vy) or 0
        dr.tilt = tonumber(msg.tilt) or 0
        dr.hz   = tonumber(msg.hz)   or 0
        dr.mass = tonumber(msg.mass) or 0
        dr.trim = tonumber(msg.trim) or 0
        dr.status = tostring(msg.status or "")
        return (osState.app == "drone" or osState.app == "home")

    elseif ch == CONFIG.FACTORY_CHANNEL and msg.kind == "factory_state" then
        local fac = osState.fac
        fac.synced = true
        if type(msg.modLabels) == "table" then fac.modLabels = msg.modLabels end
        if type(msg.vaultFavs) == "table" then fac.vaultFavs = msg.vaultFavs end
        if type(msg.vaultRecent) == "table" then fac.vaultRecent = msg.vaultRecent end
        fac.hostMode      = msg.hostMode or "menu"
        fac.outputDest    = msg.outputDest or fac.outputDest
        fac.hasChest      = msg.hasChest == true
        fac.storages      = msg.storages or 0
        fac.tanks         = msg.tanks or 0
        fac.cart          = msg.cart or {}
        fac.cartActive    = msg.cartActive == true
        fac.cartOrderIdx  = msg.cartOrderIdx or 0
        fac.cartOrderTot  = msg.cartOrderTot or 0
        fac.runGoal       = msg.runGoal or 0
        fac.runCount      = msg.runCount or 0
        fac.runCountMode  = msg.runCountMode or "stock"
        fac.status        = msg.status or "Idle"
        fac.mainTask      = msg.mainTask or "-"
        fac.subTask       = msg.subTask or "-"
        fac.progress      = msg.progress or "Idle"
        fac.success       = msg.success or 0
        fac.fail          = msg.fail or 0
        fac.currentBatch  = msg.currentBatch or 1
        fac.elapsedSec    = msg.elapsedSec or 0
        fac.stopRequested = msg.stopRequested == true
        fac.logs          = msg.logs or {}
        if type(msg.favs) == "table" then fac.favs = msg.favs end
        if msg.mainTask and msg.mainTaskCn and msg.mainTaskCn ~= "" then
            CTX.CN_NAMES[msg.mainTask] = msg.mainTaskCn
        end
        if msg.recipes then
            fac.recipes = msg.recipes
            for _, r in ipairs(fac.recipes) do
                if r.name and r.cnName and r.cnName ~= "" then CTX.CN_NAMES[r.name] = r.cnName end
            end
            if fac.selectedIdx > #fac.recipes then fac.selectedIdx = 1 end
        end
        if msg.vaultItems then
            fac.vaultItems = msg.vaultItems
            fac.vaultUsed  = msg.vaultUsed or 0
            fac.vaultTotal = msg.vaultTotal or 0
        end
        if msg.fluidList then fac.fluidList = msg.fluidList end
        if msg.kitList   then fac.kitList   = msg.kitList   end
        if msg.kinetic   then fac.kinetic   = msg.kinetic   end
        if msg.lowStock  then fac.lowStock  = msg.lowStock  end
        if msg.history   then fac.history   = msg.history   end
        if msg.expressReady ~= nil then fac.expressReady = (msg.expressReady == true) end
        if type(msg.expressAddrs) == "table" and #msg.expressAddrs > 0 then
            fac.expressAddrs = msg.expressAddrs
            if fac.expressAddrIdx > #fac.expressAddrs then fac.expressAddrIdx = 1 end
        end
        return true

    elseif ch == CONFIG.FACTORY_CHANNEL and msg.kind == "factory_toast" and type(msg.msg) == "string" then
        FN.setToast(msg.msg, 3.0)
        return true

    elseif ch == CONFIG.FACTORY_CHANNEL and msg.kind == "miner_hub_summary" then
        osState.miner.summary = msg
        osState.miner.lastSummary = os.clock()
        return (osState.app == "home" or osState.app == "miner" or osState.app == "gemini")

    elseif ch == CONFIG.FACTORY_CHANNEL and msg.kind == "miner_telemetry" and msg.id then
        local mn = osState.miner
        local oldT = mn.turtles[msg.id]
        msg.lastSeen = os.clock()
        if type(dist) == "number" then
            msg.dist = dist
            if oldT and type(oldT.dist) == "number" then
                local dd = dist - oldT.dist
                if dd < -0.35 then msg.trend = "near"
                elseif dd > 0.35 then msg.trend = "far"
                else msg.trend = oldT.trend or "hold" end
            else
                msg.trend = "hold"
            end
        elseif oldT then
            msg.dist = oldT.dist; msg.trend = oldT.trend
        end
        local isNew = (oldT == nil)
        mn.turtles[msg.id] = msg
        if isNew then
            table.insert(mn.order, msg.id)
            table.sort(mn.order)
            if not mn.selId then mn.selId = msg.id end
        end
        FN.tickSonarBeep(msg)
        return (osState.app == "miner")

    elseif ch == CONFIG.FACTORY_CHANNEL and msg.kind == "miner_alert" and type(msg.msg) == "string" then
        osState.minerAlert = { msg = msg.msg, level = msg.level or "warn", untilT = os.clock() + 5.5 }
        table.insert(osState.miner.alerts, 1, {
            t = textutils.formatTime(os.time(), true), msg = msg.msg, level = msg.level or "warn",
        })
        while #osState.miner.alerts > 12 do table.remove(osState.miner.alerts) end
        FN.setToast(msg.msg, 4.5)
        if CTX.localSpeaker and CTX.localSpeaker.playNote then
            local pitch = (msg.level == "err") and 6 or ((msg.level == "ok") and 18 or 12)
            pcall(CTX.localSpeaker.playNote, "bell", 0.5, pitch)
        end
        return true

    elseif ch == CONFIG.MUSIC_CHANNEL and msg.kind == "stop" then
        if CTX.localSpeaker then pcall(CTX.localSpeaker.stop) end
        return false

    elseif ch == CONFIG.MUSIC_CHANNEL and msg.kind == "audio" and msg.data then
        if dfpwm then
            if msg.reset or not rxDecoder then rxDecoder = dfpwm.make_decoder() end
            local playLocal = (CTX.localSpeaker ~= nil and osState.mus.localAudio)
            if playLocal then
                local pcm = rxDecoder(msg.data)
                if pcm then
                    FN.updateAudioSpectrum(pcm)
                    local spd = osState.mus.speed or 1.0
                    if math.abs(spd - 1.0) >= 0.01 and #pcm >= 2 then
                        local n = #pcm
                        local outLen = math.max(1, math.floor(n / spd))
                        local res, floor = {}, math.floor
                        for i = 1, outLen do
                            local pos = (i - 1) * spd + 1
                            local idx = floor(pos)
                            if idx >= n then res[i] = pcm[n]
                            else
                                local frac = pos - idx
                                local v = pcm[idx] + (pcm[idx + 1] - pcm[idx]) * frac
                                if v > 127 then v = 127 elseif v < -128 then v = -128 end
                                res[i] = floor(v + 0.5)
                            end
                        end
                        pcm = res
                    end
                    local vol = osState.mus.volume or 1.5
                    if vol > 3.0 then
                        local gain = 1.0 + ((vol - 3.0) / 3.0) * 2.0
                        local out, floor = {}, math.floor
                        for i = 1, #pcm do
                            local v = pcm[i] * gain
                            if v > 96 then v = 96 + (v - 96) / (1 + (v - 96) / 48)
                            elseif v < -96 then v = -96 + (v + 96) / (1 - (v + 96) / 48) end
                            if v > 127 then v = 127 elseif v < -128 then v = -128 end
                            out[i] = floor(v + 0.5)
                        end
                        pcm = out
                    end
                    pcall(CTX.localSpeaker.playAudio, pcm, math.min(3.0, vol))
                end
            elseif osState.app == "home" or osState.app == "music" then
                -- 无本地扬声器时仅解码前 200 字节用于实时频谱（零卡顿）
                local slice = (#msg.data > 200) and msg.data:sub(1, 200) or msg.data
                local pcm = rxDecoder(slice)
                if pcm then FN.updateAudioSpectrum(pcm) end
            end
        end
        -- 绝不在 audio 包内同步全屏重绘，交给 8FPS 动画定时器丝滑刷新
        return false

    elseif ch == CONFIG.MUSIC_CHANNEL and msg.kind == "state" then
        local mus = osState.mus
        mus.synced     = true
        mus.playing    = msg.playing == true
        mus.paused     = msg.paused == true
        mus.playingIdx = msg.playingIdx or mus.playingIdx
        mus.volume     = msg.volume or mus.volume
        mus.modeIdx    = msg.modeIdx or mus.modeIdx
        if msg.speedIdx then mus.speedIdx = msg.speedIdx end
        if msg.speed    then mus.speed    = msg.speed    end
        mus.status     = msg.status or mus.status
        mus.nowTitle   = msg.nowTitle or "-"
        if msg.totalBytes ~= nil then mus.totalBytes = msg.totalBytes end
        if msg.posBytes ~= nil and not mus.draggingSeek then mus.posBytes = msg.posBytes end
        if msg.songs then
            mus.songs = msg.songs
            if mus.selectedIdx > #mus.songs then mus.selectedIdx = 1 end
            FN.rebuildPadMusFolders()
        end
        return true
    end
    return false
end

FN.loadGemBond()
FN.loadMinerDock()
