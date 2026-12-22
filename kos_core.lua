-- ============================================================
-- kos_core.lua · 莫奈智能厨房 核心配置、主题、拼音与持久化层
-- ============================================================

FN = FN or {}

CONFIG = {
    ENABLE_CN_UI        = false,
    CN_CHAR_WIDTH       = 2,
    MONITOR             = "",
    MONITOR_TEXT_SCALE  = 0.5,
    SERVE_CHEST         = "",
    INPUT_CHEST         = "",
    INTAKE_INTERVAL     = 3,
    PACKAGER_BUFFERS    = {},
    PACKAGER_TARGET     = "",
    PACKAGER_INTERVAL   = 0.8,
    EXPRESS_ADDRESSES   = { "工地", "宿舍", "停机坪", "仓库" },
    STORAGES            = {},
    EXCLUDE_PERIPHERALS = {},
    STATIONS = {
        pot      = { name = "", input = "", containerInput = "", output = "", containerSlot = 8, outSlot = 9, inSlots = {1,2,3,4,5,6}, rsRelay = "", rsSide = "" },
        skillet  = { name = "", input = "", containerInput = "", output = "", containerSlot = 0, outSlot = 0, inSlots = {1},           rsRelay = "", rsSide = "" },
        stockpot = { name = "", input = "", containerInput = "", output = "", containerSlot = 0, outSlot = 0, inSlots = {1},           rsRelay = "", rsSide = "" },
        board    = { name = "", input = "", containerInput = "", output = "", containerSlot = 0, outSlot = 0, inSlots = {1},           rsRelay = "", rsSide = "" },
        barrel   = { name = "", input = "", containerInput = "", output = "", containerSlot = 0, outSlot = 0, inSlots = {1,2,3,4},     rsRelay = "", rsSide = "" },
        oven     = { name = "", input = "", containerInput = "", output = "", containerSlot = 0, outSlot = 3, fuelSlot = 2, inSlots = {1}, rsRelay = "", rsSide = "" },
    },
    POLL_INTERVAL       = 0.30,
    COOK_TIMEOUT        = 45,
    AUTO_REFRESH_SEC    = 12,
    AUTO_CHECK_INTERVAL = 8,
    DEFAULT_TARGET      = 8,
    RECIPES_SAVE_FILE   = "/kitchen_recipes.cfg",
    FAVS_SAVE_FILE      = "/kitchen_favs.cfg",
    RECENT_SAVE_FILE    = "/kitchen_recent.cfg",
    FREQ_SAVE_FILE      = "/kitchen_freq.cfg",
    HIDDEN_SAVE_FILE    = "/kitchen_hidden.cfg",
    STATIONS_SAVE_FILE  = "/kitchen_stations.cfg",
    SWAPS_SAVE_FILE     = "/kitchen_swaps.cfg",
    AUTO_SAVE_FILE      = "/kitchen_auto.cfg",
    VFAVS_SAVE_FILE     = "/kitchen_vfavs.cfg",
    LOGS_SAVE_FILE      = "/kitchen_logs.cfg",
    PREF_OUT_SAVE_FILE  = "/kitchen_pref_out.cfg",
    CONFIG_FILE         = "kitchen_config.lua",
    RECIPES_MODULE_FILE = "kitchen_recipes.lua",
}

THEMES = {
    {
        name = "Brass", cn = "黄铜黑",
        pal = {
            [colors.black]     = 0x161412, [colors.gray]      = 0x24201C,
            [colors.lightGray] = 0x38322B, [colors.white]     = 0xF5EFE6,
            [colors.brown]     = 0xB5A695, [colors.lime]      = 0x6EE7B7,
            [colors.green]     = 0x1E6F50, [colors.cyan]      = 0x7DD3FC,
            [colors.blue]      = 0x3B4C63, [colors.lightBlue] = 0x93C5FD,
            [colors.yellow]    = 0xF6C95E, [colors.orange]    = 0xE68A3C,
            [colors.red]       = 0xE05252, [colors.pink]      = 0xF9A8D4,
            [colors.purple]    = 0x9D7CD8, [colors.magenta]   = 0xD896FF,
        }
    },
    {
        name = "Sage", cn = "鼠尾草",
        pal = {
            [colors.black]     = 0x111715, [colors.gray]      = 0x1D2723,
            [colors.lightGray] = 0x2F3E38, [colors.white]     = 0xEEF6F2,
            [colors.brown]     = 0x9BB0A7, [colors.lime]      = 0x74E3A8,
            [colors.green]     = 0x257A53, [colors.cyan]      = 0x67D5E8,
            [colors.blue]      = 0x2D4B59, [colors.lightBlue] = 0x89C4E1,
            [colors.yellow]    = 0xF2CC60, [colors.orange]    = 0xE5904B,
            [colors.red]       = 0xDE5858, [colors.pink]      = 0xF497B6,
            [colors.purple]    = 0x9B82DB, [colors.magenta]   = 0xC89CFF,
        }
    },
    {
        name = "Tea", cn = "暖茶屋",
        pal = {
            [colors.black]     = 0x1A1512, [colors.gray]      = 0x2B221D,
            [colors.lightGray] = 0x42352D, [colors.white]     = 0xFAF3EB,
            [colors.brown]     = 0xC4AD9B, [colors.lime]      = 0x8CE08A,
            [colors.green]     = 0x3A7D44, [colors.cyan]      = 0x7EC8E3,
            [colors.blue]      = 0x4E4239, [colors.lightBlue] = 0xA8D5E5,
            [colors.yellow]    = 0xF7CE68, [colors.orange]    = 0xEB8A44,
            [colors.red]       = 0xD94E4E, [colors.pink]      = 0xF29CB8,
            [colors.purple]    = 0xA78BFA, [colors.magenta]   = 0xDDA0DD,
        }
    },
    {
        name = "Rose", cn = "松林玫",
        pal = {
            [colors.black]     = 0x191724, [colors.gray]      = 0x26233A,
            [colors.lightGray] = 0x393552, [colors.white]     = 0xE0DEF4,
            [colors.brown]     = 0x908CAA, [colors.lime]      = 0x9CCFD8,
            [colors.green]     = 0x31748F, [colors.cyan]      = 0xA6E3E9,
            [colors.blue]      = 0x403D52, [colors.lightBlue] = 0xC4A7E7,
            [colors.yellow]    = 0xF6C177, [colors.orange]    = 0xEA9A97,
            [colors.red]       = 0xEB6F92, [colors.pink]      = 0xF2A2C6,
            [colors.purple]    = 0xC4A7E7, [colors.magenta]   = 0xE6B3FF,
        }
    },
}

STATION_META = {
    pot      = { tag = "POT", cn = "厨锅", fullCn = "农夫厨锅", short = "锅", bg = colors.orange, fg = colors.black },
    skillet  = { tag = "WOK", cn = "炒锅", fullCn = "森罗炒锅", short = "炒", bg = colors.yellow, fg = colors.black },
    stockpot = { tag = "SUP", cn = "汤锅", fullCn = "森罗汤锅", short = "汤", bg = colors.cyan,   fg = colors.black },
    board    = { tag = "CUT", cn = "砧板", fullCn = "切菜砧板", short = "切", bg = colors.lime,   fg = colors.black },
    barrel   = { tag = "BRW", cn = "酿桶", fullCn = "发酵酿桶", short = "酿", bg = colors.purple, fg = colors.white },
    oven     = { tag = "OVN", cn = "烤炉", fullCn = "烟熏烤炉", short = "烤", bg = colors.red,    fg = colors.white },
}
STATION_ORDER = { "pot", "skillet", "stockpot", "board", "barrel", "oven" }

CATEGORIES = {
    { id = "all",      label = "ALL",   short = "ALL", cn = "全部" },
    { id = "pot",      label = "POT",   short = "POT", cn = "厨锅炖菜" },
    { id = "skillet",  label = "WOK",   short = "WOK", cn = "猛火小炒" },
    { id = "stockpot", label = "SOUP",  short = "SUP", cn = "瓦罐靓汤" },
    { id = "oven",     label = "OVEN",  short = "OVN", cn = "烘焙烧烤" },
    { id = "drink",    label = "DRINK", short = "DRK", cn = "佳酿饮品" },
    { id = "board",    label = "PREP",  short = "CUT", cn = "刀工备料" },
}

MOD_CN = {
    fav                  = "★收藏",
    recent               = "最近",
    all                  = "全部",
    farmersdelight       = "农夫乐事",
    kaleidoscope_cookery = "森罗物语",
    rusticdelight        = "乡村乐事",
    minecraft            = "原版烹饪",
    vinery               = "葡园酒香",
    brainlayers          = "趣味食材",
    custom               = "私房自创",
    other                = "其他菜系",
}

KITCHEN_SLIDER_STEPS = { 1, 2, 4, 6, 8, 12, 16, 24, 32, 48, 64, 96, 128 }

WOK_OIL_ID             = "kaleidoscope_cookery:oil"
WOK_SHOVEL_ID          = "kaleidoscope_cookery:kitchen_shovel"
STOCKPOT_LID_ID        = "kaleidoscope_cookery:stockpot_lid"
STOCKPOT_DEFAULT_BROTH = "minecraft:water_bucket"
BUCKET_ID              = "minecraft:bucket"

OVEN_FUELS = {
    "minecraft:coal",
    "minecraft:charcoal",
    "minecraft:coal_block",
    "minecraft:blaze_rod",
    "minecraft:dried_kelp_block",
}

PANTRY_TOOL_SET = {
    ["minecraft:bowl"] = true, ["minecraft:glass_bottle"] = true, ["minecraft:flower_pot"] = true,
    ["minecraft:bucket"] = true, ["minecraft:water_bucket"] = true, ["minecraft:lava_bucket"] = true,
    ["minecraft:milk_bucket"] = true, ["kaleidoscope_cookery:oil"] = true,
    ["kaleidoscope_cookery:kitchen_shovel"] = true, ["kaleidoscope_cookery:stockpot_lid"] = true,
    ["minecraft:coal"] = true, ["minecraft:charcoal"] = true, ["minecraft:coal_block"] = true,
    ["minecraft:blaze_rod"] = true, ["minecraft:dried_kelp_block"] = true,
}

CN_ITEMS = {
    ["minecraft:bowl"]         = "碗",
    ["minecraft:glass_bottle"] = "玻璃瓶",
    ["minecraft:beef"]         = "生牛肉",
    ["minecraft:cooked_beef"]  = "牛排",
}
BUILTIN_RECIPES = {
    { name = "牛排(烤)", kind = "oven", output = "minecraft:cooked_beef", outCount = 1, container = nil, inputs = { {"minecraft:beef", 1} } },
}
TAGS = {}
ITEM_TO_TAGS = {}

-- 硬件运行时引用
monitor, monitorName = nil, nil
STORAGES = {}
SERVE_BOX = nil
STATIONS = {}
ALL_INVENTORIES = {}
ALL_RS_RELAYS = {}

state = {
    mode            = "menu",   -- "menu" | "cart" | "auto" | "bom" | "vault" | "hw" | "recedit" | "run"
    runDockMode     = true,
    runSubMode      = "menu",
    themeIdx        = 1,
    category        = "all",
    modFilter       = "all",
    modPicker       = false,
    menuTwoCol      = true,
    onlyCookable    = false,
    hidePrepInAll   = true,
    search          = "",
    searching       = false,
    touchKb         = false,
    usesItem        = nil,
    selIdx          = 1,
    page            = 1,
    _pinSel         = false,
    _scrollToSel    = false,
    _menuPerPage    = 16,
    _menuCols       = 2,
    _menuTotalPages = 1,
    targetQty       = 8,
    outputDest      = "chest",  -- "chest" | "storage"

    recipes         = {},
    recByName       = {},
    outIndex        = {},
    prefByOut       = {},
    customRecs      = {},
    favs            = {},
    recent          = {},
    cookFreq        = {},
    hiddenRecs      = {},
    hiddenMods      = {},
    swaps           = {},
    swapModal       = nil,
    cookableCache   = {},

    cart            = {},
    cartPage        = 1,
    autoEnabled     = false,
    autoRules       = {},
    autoPage        = 1,
    autoDest        = "chest",

    bomView         = "tree",   -- "tree" | "list"
    bomPage         = 1,
    bomSelIdx       = 1,

    vaultTab        = "storage", -- "storage" | "express" | "logs"
    vaultCat        = "all",     -- "fav" | "recent" | "all" | "dish" | "ing" | "tool"
    vaultSort       = "count",   -- "count" | "slots" | "name"
    vaultSearch     = "",
    vaultSearching  = false,
    vaultKb         = false,
    vaultPage       = 1,
    vaultSelId      = nil,
    vaultQty        = 16,
    vaultFavs       = {},
    vaultRecent     = {},
    pantryList      = {},
    stock           = {},
    serveStock      = {},
    slotMap         = {},
    vaultUsed       = 0,
    vaultTotal      = 0,

    expAddrs        = { "工地", "宿舍", "停机坪", "仓库" },
    expAddrIdx      = 1,
    expTickerName   = nil,
    expStock        = {},
    expTotal        = 0,
    expSelIdx       = 1,
    expPage         = 1,
    expQty          = 8,
    expCart         = {},
    expOrders       = {},
    autoPrint       = true,

    logPage         = 1,
    jobHistory      = {},
    kitchenLogs     = {},

    cooking         = false,
    stopReq         = false,
    autoActive      = false,
    cartActive      = false,
    cartOrderIdx    = 0,
    cartOrderTot    = 0,
    activeOrderName = "",
    mainTask        = "",
    subTask         = "",
    cookStatus      = "待机就绪",
    runCount        = 0,
    runGoal         = 0,
    runStartTime    = 0,
    spinFrame       = 1,
    runLogs         = {},

    hwBinds         = { potInput = "", potOutput = "", serveChest = "", stations = {} },
    hwEditKind      = "pot",
    hwPage          = 1,
    ovenFuel        = { detectable = false, count = 0, name = "", id = "" },
    ovenHadFuelAt   = 0,
    deployerHasShovel = false,
    deployerHasLid    = false,
    kinetic         = { hasAny = false, maxPct = 0, mainRpm = nil, over = false },

    jumpIngs        = {},
    usesIngs        = {},
    jumpMiss        = nil,

    ed = {
        origName   = nil,
        isCustom   = false,
        kind       = "pot",
        name       = "",
        output     = "",
        outCount   = 1,
        container  = "",
        inputs     = {},
        editField  = nil,
        pickMode   = nil,
        pickPage   = 1,
        pickSearch = "",
    },

    toast           = "",
    toastLevel      = "ok",
    toastUntil      = 0,
    termBtns        = {},
    monBtns         = {},
    lastTouchX      = 0,
    lastTouchY      = 0,
    lastTouchAt     = 0,
}

-- ============================================================
-- UTF-8 & 拼音首字母工具
-- ============================================================
function FN.tr(en, cn) return CONFIG.ENABLE_CN_UI and cn or en end
function FN.ico(ascii, uni) return CONFIG.ENABLE_CN_UI and uni or ascii end

function FN.utf8Width(s)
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

function FN.utf8Trunc(s, maxW)
    s = tostring(s or "")
    if not maxW or maxW <= 0 then return "" end
    if FN.utf8Width(s) <= maxW then return s end
    local w, i, out = 0, 1, {}
    local cnW = CONFIG.CN_CHAR_WIDTH or 2
    while true do
        local b = s:byte(i)
        if not b then break end
        local step = (b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4))
        local cw = (step <= 2) and 1 or cnW
        if w + cw > maxW then break end
        table.insert(out, s:sub(i, i + step - 1))
        w = w + cw
        i = i + step
    end
    return table.concat(out)
end

function FN.utf8Pop(s)
    if not s or s == "" then return "" end
    local i, last = 1, 1
    while true do
        local b = s:byte(i)
        if not b then break end
        last = i
        i = i + ((b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4)))
    end
    return s:sub(1, last - 1)
end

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
local PY_MAP = nil
local PY_CACHE = {}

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

function FN.cleanDishName(rec)
    local nm = tostring((type(rec) == "table" and rec.name) or rec or "")
    nm = nm:gsub("%(岩浆汤%)$", "·岩浆")
    nm = nm:gsub("%(烤%)$", "")
    nm = nm:gsub("%(切%)$", "")
    nm = nm:gsub("%(炒%)$", "")
    nm = nm:gsub("%(汤%)$", "")
    return nm
end

function FN.itemLabel(id)
    if not id or id == "" then return "-" end
    if CONFIG.ENABLE_CN_UI and CN_ITEMS[id] then return CN_ITEMS[id] end
    local short = id:match(":(.+)$") or id
    return short:gsub("_", " ")
end

function FN.resolveItemId(raw)
    local s = tostring(raw or ""):match("^%s*(.-)%s*$")
    if s == "" then return "" end
    if s:find(":", 1, true) then return s end
    for id, cn in pairs(CN_ITEMS) do
        if cn == s then return id end
    end
    for _, r in ipairs(BUILTIN_RECIPES) do
        if r.output and r.output:find(":", 1, true) then
            if r.name == s or FN.cleanDishName(r) == s then return r.output end
        end
    end
    for _, it in ipairs(state.pantryList or {}) do
        if it.name == s and it.id then return it.id end
    end
    return s
end

function FN.getRecipeMod(rec)
    if not rec then return "other" end
    if rec._custom then return "custom" end
    local outId = tostring(rec.output or "")
    local ns = outId:match("^([^:]+):")
    if ns and ns ~= "" then return ns:lower() end
    return "other"
end

function FN.getRecipeModLabel(modId)
    local low = tostring(modId or "other"):lower()
    if CONFIG.ENABLE_CN_UI and MOD_CN[low] then return MOD_CN[low] end
    return low
end

function FN.isDrinkRecipe(rec)
    if not rec then return false end
    if rec.kind == "barrel" then return true end
    if rec.container == "minecraft:glass_bottle" then return true end
    local low = (tostring(rec.output or "") .. " " .. tostring(rec.name or "")):lower()
    return low:find("coffee") ~= nil or low:find("juice") ~= nil or low:find("cider") ~= nil
        or low:find("cocoa") ~= nil or low:find("wine") ~= nil or low:find("syrup") ~= nil
end

function FN.recipeMatchesCat(rec, cat)
    if not rec or not cat or cat == "all" then return true end
    if cat == "drink" then return FN.isDrinkRecipe(rec) end
    return rec.kind == cat
end

function FN.setToast(msg, dur, level)
    state.toast = tostring(msg or "")
    state.toastLevel = level or "ok"
    state.toastUntil = os.clock() + (dur or 2.8)
end

function FN.pushRunLog(msg)
    local t = textutils.formatTime(os.time(), true)
    table.insert(state.runLogs, 1, string.format("[%s] %s", t, tostring(msg or "")))
    while #state.runLogs > 40 do table.remove(state.runLogs) end
end

function FN.recordKitchenLog(tag, msg, level)
    local t = textutils.formatTime(os.time(), true)
    local day = os.day and os.day() or 1
    table.insert(state.kitchenLogs, 1, {
        day = day, time = t, tag = tostring(tag or "厨房"),
        msg = tostring(msg or ""), level = level or "ok",
    })
    while #state.kitchenLogs > 60 do table.remove(state.kitchenLogs) end
    FN.saveKitchenLogs()
end

function FN.wrapOpt(name)
    if not name or name == "" then return nil end
    local ok, w = pcall(peripheral.wrap, name)
    return ok and w or nil
end

function FN.formatDuration(sec)
    sec = math.max(0, math.floor(sec or 0))
    local m = math.floor(sec / 60)
    local s = sec % 60
    if m >= 60 then
        return string.format("%02d:%02d:%02d", math.floor(m / 60), m % 60, s)
    end
    return string.format("%02d:%02d", m, s)
end

-- ============================================================
-- 软盘优先持久化 & 外部模块加载
-- ============================================================
function FN.getCfgPaths(basePath)
    local base = tostring(basePath or ""):gsub("^/+", "")
    local list = {}
    for _, d in ipairs({ "disk", "disk2", "disk3", "disk4" }) do
        if fs.exists(d) and fs.isDir(d) and (not fs.isReadOnly or not fs.isReadOnly(d)) then
            table.insert(list, d .. "/" .. base)
        end
    end
    table.insert(list, "/" .. base)
    return list
end

function FN.loadCfg(basePath)
    for _, p in ipairs(FN.getCfgPaths(basePath)) do
        if fs.exists(p) then
            local ok, res = pcall(function()
                local f = fs.open(p, "rb") or fs.open(p, "r")
                if not f then return nil end
                local raw = f.readAll(); f.close()
                if type(raw) ~= "string" or raw == "" then return nil end
                return textutils.unserialize(raw)
            end)
            if ok and type(res) == "table" then return res end
        end
    end
    return nil
end

function FN.saveCfg(basePath, tbl)
    local okSer, raw = pcall(textutils.serialize, tbl or {})
    if not okSer or type(raw) ~= "string" then return false, "serialize" end
    local lastErr = "disk full"
    for _, p in ipairs(FN.getCfgPaths(basePath)) do
        local okW, errW = pcall(function()
            local f, ferr = fs.open(p, "wb")
            if not f then f, ferr = fs.open(p, "w") end
            if not f then error(ferr or "open failed") end
            f.write(raw); f.close()
        end)
        if okW then return true, p end
        lastErr = tostring(errW or "write err")
    end
    return false, lastErr
end

function FN.rebuildTagIndex()
    ITEM_TO_TAGS = {}
    for tagName, list in pairs(TAGS) do
        if type(list) == "table" then
            for _, id in ipairs(list) do
                ITEM_TO_TAGS[id] = ITEM_TO_TAGS[id] or {}
                table.insert(ITEM_TO_TAGS[id], tagName)
            end
        end
    end
end

function FN.loadExternalConfig()
    local p = CONFIG.CONFIG_FILE
    if p and fs.exists(p) then
        local ok, tbl = pcall(dofile, p)
        if ok and type(tbl) == "table" then
            for k, v in pairs(tbl) do
                if k == "STATIONS" and type(v) == "table" then
                    for sk, sv in pairs(v) do
                        CONFIG.STATIONS[sk] = CONFIG.STATIONS[sk] or {}
                        for f, fv in pairs(sv) do CONFIG.STATIONS[sk][f] = fv end
                    end
                else
                    CONFIG[k] = v
                end
            end
        end
    end
    if type(CONFIG.EXPRESS_ADDRESSES) == "table" and #CONFIG.EXPRESS_ADDRESSES > 0 then
        state.expAddrs = CONFIG.EXPRESS_ADDRESSES
        if (state.expAddrIdx or 1) > #state.expAddrs then state.expAddrIdx = 1 end
    end
    if CONFIG.DEFAULT_TARGET and (state.targetQty == nil or state.targetQty < 1) then
        state.targetQty = CONFIG.DEFAULT_TARGET
    end
end

function FN.loadExternalRecipesModule()
    local fname = CONFIG.RECIPES_MODULE_FILE or "kitchen_recipes.lua"
    for _, p in ipairs(FN.getCfgPaths(fname)) do
        if fs.exists(p) then
            local ok, mod = pcall(dofile, p)
            if ok and type(mod) == "table" then
                if type(mod.CN_ITEMS) == "table" then
                    for k, v in pairs(mod.CN_ITEMS) do CN_ITEMS[k] = v end
                end
                if type(mod.TAGS) == "table" then
                    TAGS = mod.TAGS
                    FN.rebuildTagIndex()
                end
                if type(mod.RECIPES) == "table" and #mod.RECIPES > 0 then
                    BUILTIN_RECIPES = mod.RECIPES
                end
                return true, p
            end
        end
    end
    return false, nil
end

function FN.rebuildRecipes()
    state.recipes = {}
    state.recByName = {}
    state.outIndex = {}
    state.cookableCache = {}
    local byName = {}
    for _, r in ipairs(BUILTIN_RECIPES) do
        table.insert(state.recipes, r)
        r._idx = #state.recipes
        if r.name then byName[r.name] = r._idx; state.recByName[r.name] = r end
    end
    for _, r in ipairs(state.customRecs or {}) do
        if type(r) == "table" and r.name and r.name ~= "" then
            r._custom = true
            if r.output and r.output ~= "" then r.output = FN.resolveItemId(r.output) end
            if r.container and r.container ~= "" then r.container = FN.resolveItemId(r.container) end
            local existIdx = byName[r.name]
            if existIdx and state.recipes[existIdx] then
                r._idx = existIdx
                state.recipes[existIdx] = r
            else
                table.insert(state.recipes, r)
                r._idx = #state.recipes
                byName[r.name] = r._idx
            end
            state.recByName[r.name] = r
        end
    end
    for _, r in ipairs(state.recipes) do
        if r.output and r.output ~= "" then
            state.outIndex[r.output] = state.outIndex[r.output] or {}
            table.insert(state.outIndex[r.output], r)
        end
    end
    -- 按菜名同步购物车索引
    for ci = #(state.cart or {}), 1, -1 do
        local q = state.cart[ci]
        if q.name and byName[q.name] then
            q.recIdx = byName[q.name]
        elseif q.recIdx and state.recipes[q.recIdx] then
            q.name = state.recipes[q.recIdx].name
        else
            table.remove(state.cart, ci)
        end
    end
end

function FN.saveHwBinds()
    local ok, err = FN.saveCfg(CONFIG.STATIONS_SAVE_FILE, state.hwBinds)
    if not ok then FN.setToast("绑定保存失败: " .. tostring(err), 3.0, "err") end
    return ok
end
function FN.saveSwaps()
    state.cookableCache = {}
    return FN.saveCfg(CONFIG.SWAPS_SAVE_FILE, state.swaps)
end
function FN.saveCustomRecipes()
    local ok, err = FN.saveCfg(CONFIG.RECIPES_SAVE_FILE, state.customRecs)
    if not ok then FN.setToast("菜谱保存失败: " .. tostring(err), 3.5, "err") end
    return ok
end
function FN.saveFavs() return FN.saveCfg(CONFIG.FAVS_SAVE_FILE, state.favs) end
function FN.saveRecent() return FN.saveCfg(CONFIG.RECENT_SAVE_FILE, state.recent) end
function FN.saveCookFreq() return FN.saveCfg(CONFIG.FREQ_SAVE_FILE, state.cookFreq) end
function FN.saveHidden()
    return FN.saveCfg(CONFIG.HIDDEN_SAVE_FILE, { recs = state.hiddenRecs, mods = state.hiddenMods })
end
function FN.savePrefOut() return FN.saveCfg(CONFIG.PREF_OUT_SAVE_FILE, state.prefByOut) end
function FN.saveVaultFavs() return FN.saveCfg(CONFIG.VFAVS_SAVE_FILE, state.vaultFavs) end
function FN.saveKitchenLogs() return FN.saveCfg(CONFIG.LOGS_SAVE_FILE, state.kitchenLogs) end
function FN.saveAutoRules()
    return FN.saveCfg(CONFIG.AUTO_SAVE_FILE, {
        enabled = state.autoEnabled,
        dest    = state.autoDest,
        rules   = state.autoRules,
    })
end

function FN.recordRecent(rec)
    if not rec or not rec.name then return end
    for i = #state.recent, 1, -1 do
        if state.recent[i] == rec.name then table.remove(state.recent, i) end
    end
    table.insert(state.recent, 1, rec.name)
    while #state.recent > 24 do table.remove(state.recent) end
    FN.saveRecent()
end

function FN.recordCookFreq(rec, inc)
    if not rec or not rec.name then return end
    state.cookFreq[rec.name] = (state.cookFreq[rec.name] or 0) + (inc or 1)
    FN.saveCookFreq()
end

function FN.recordVaultRecent(itemId)
    if not itemId or itemId == "" then return end
    for i = #state.vaultRecent, 1, -1 do
        if state.vaultRecent[i] == itemId then table.remove(state.vaultRecent, i) end
    end
    table.insert(state.vaultRecent, 1, itemId)
    while #state.vaultRecent > 20 do table.remove(state.vaultRecent) end
end

function FN.loadAllPersist()
    local cr = FN.loadCfg(CONFIG.RECIPES_SAVE_FILE)
    if type(cr) == "table" then state.customRecs = cr end
    local fv = FN.loadCfg(CONFIG.FAVS_SAVE_FILE)
    if type(fv) == "table" then state.favs = fv end
    local rc = FN.loadCfg(CONFIG.RECENT_SAVE_FILE)
    if type(rc) == "table" then state.recent = rc end
    local fq = FN.loadCfg(CONFIG.FREQ_SAVE_FILE)
    if type(fq) == "table" then state.cookFreq = fq end
    local hd = FN.loadCfg(CONFIG.HIDDEN_SAVE_FILE)
    if type(hd) == "table" then
        state.hiddenRecs = type(hd.recs) == "table" and hd.recs or {}
        state.hiddenMods = type(hd.mods) == "table" and hd.mods or {}
    end
    local po = FN.loadCfg(CONFIG.PREF_OUT_SAVE_FILE)
    if type(po) == "table" then state.prefByOut = po end
    local vf = FN.loadCfg(CONFIG.VFAVS_SAVE_FILE)
    if type(vf) == "table" then state.vaultFavs = vf end
    local lg = FN.loadCfg(CONFIG.LOGS_SAVE_FILE)
    if type(lg) == "table" then state.kitchenLogs = lg end
    local au = FN.loadCfg(CONFIG.AUTO_SAVE_FILE)
    if type(au) == "table" then
        state.autoEnabled = (au.enabled == true)
        state.autoDest = (au.dest == "storage") and "storage" or "chest"
        state.autoRules = type(au.rules) == "table" and au.rules or {}
    end
    local binds = FN.loadCfg(CONFIG.STATIONS_SAVE_FILE)
    if type(binds) == "table" then
        state.hwBinds.potInput   = tostring(binds.potInput or "")
        state.hwBinds.potOutput  = tostring(binds.potOutput or "")
        state.hwBinds.serveChest = tostring(binds.serveChest or "")
        state.hwBinds.stations   = (type(binds.stations) == "table") and binds.stations or {}
        if state.hwBinds.potInput ~= "" or state.hwBinds.potOutput ~= "" then
            state.hwBinds.stations.pot = state.hwBinds.stations.pot or {}
            if (state.hwBinds.stations.pot.input or "") == "" then state.hwBinds.stations.pot.input = state.hwBinds.potInput end
            if (state.hwBinds.stations.pot.output or "") == "" then state.hwBinds.stations.pot.output = state.hwBinds.potOutput end
        end
    end
    local sw = FN.loadCfg(CONFIG.SWAPS_SAVE_FILE)
    if type(sw) == "table" then state.swaps = sw end
    FN.rebuildRecipes()
end
