-- ============================================================
-- 莫奈云港 · 车间 1：配置与数据表
-- 调色板、品种、18艘船型、涂装、配件、背包、地图、资产表
-- ============================================================
return function(_ENV)

CONFIG = {
    MONITOR            = "",      -- 主屏外设名（留空自动选最大显示器）
    SUB_MONITOR        = "",      -- 副屏外设名（留空自动选第二块独立物理显示器，填 "none" 关闭副屏）
    MONITOR_TEXT_SCALE = 0.5,
    CN_CHAR_WIDTH      = 2,       -- 中文字符显示宽度 (与莫奈OS一致)
    TICK_RATE          = 0.05,    -- 20Hz 刷新周期
    CANDLE_SEC         = 2.0,     -- 基础 K 线周期 (秒)
    SCREENSAVER_SEC    = 60,      -- 无操作自动进入工业屏保秒数
    RS_OUT_SIDE        = "back",  -- 红石警报灯输出方向
    SAVE_FILE          = "/skyport_v7_save.dat",
    AUTO_SAVE_SEC      = 15,
}

-- ============================================================
-- [1. 莫奈高定 85/15 工业仪表调色板 (拉丝黄铜 / 翡翠鼠尾 / 京都茶屋 / 莫奈睡莲 / 星夜黑金)]
-- ============================================================
THEMES = {
    {
        id = "braun", name = "拉丝黄铜",
        pal = {
            -- 85% 深邃黑曜石基底 & 阳极拉丝工业材料色 (与 Monet Pad OS 同源极高立体层次)
            [colors.black]     = 0x090B10, -- L0 纯粹深邃黑曜石底 / 夜空
            [colors.gray]      = 0x161923, -- L1 Bento 悬浮卡片面
            [colors.lightGray] = 0x262C3C, -- L2 胶囊按键底 / 枪灰钢构
            [colors.lightBlue] = 0x9AA8BE, -- L3 拉丝浅铝高光 / 云雾高光
            [colors.white]     = 0xF5F0E6, -- L4 暖象牙白主字与刻度
            [colors.blue]      = 0x234766, -- 真实北欧峡湾海蓝 / 晴空天顶蓝
            [colors.green]     = 0x255B46, -- 真实北欧松林草地绿
            [colors.brown]     = 0x7A5C44, -- 胡桃原木 / 暖砂岩 / 次级说明
            [colors.magenta]   = 0xC4965E, -- 阳极拉丝黄铜 / 铆钉古铜
            -- 15% Braun / Hasselblad 高纯度功能信号色
            [colors.orange]    = 0xEC7334, -- Braun 信号琥珀橙 (主交互焦点)
            [colors.yellow]    = 0xF0C45C, -- 香槟流金 / 仪表暖金
            [colors.lime]      = 0x52D694, -- 示波薄荷翠绿 (就绪/起飞/盈利)
            [colors.cyan]      = 0x5AC2DC, -- 航电冷青 HUD / 白昼晴空
            [colors.red]       = 0xE04F5F, -- 信号绯红 (警报/武装)
            [colors.purple]    = 0x846EC2, -- 暮光紫晶 (黄昏/云海浮岛)
            [colors.pink]      = 0xE27298, -- 落日玫粉 (霞光/赌场)
        },
    },
    {
        id = "sage", name = "翡翠鼠尾",
        pal = {
            [colors.black]     = 0x0C1210,
            [colors.gray]      = 0x151F1C,
            [colors.lightGray] = 0x253530,
            [colors.lightBlue] = 0x9AB2A8,
            [colors.white]     = 0xEFF5F1,
            [colors.blue]      = 0x224A5E,
            [colors.green]     = 0x286048,
            [colors.brown]     = 0x755B45,
            [colors.magenta]   = 0xB8905E,
            [colors.orange]    = 0xE87638,
            [colors.yellow]    = 0xEEC65A,
            [colors.lime]      = 0x56D896,
            [colors.cyan]      = 0x5CC6D8,
            [colors.red]       = 0xDE5258,
            [colors.purple]    = 0x8474B6,
            [colors.pink]      = 0xE0769A,
        },
    },
    {
        id = "tea", name = "京都茶屋",
        pal = {
            [colors.black]     = 0x120F0D,
            [colors.gray]      = 0x1E1916,
            [colors.lightGray] = 0x332B25,
            [colors.lightBlue] = 0xB8ACA0,
            [colors.white]     = 0xF6F0E6,
            [colors.blue]      = 0x2A4A62,
            [colors.green]     = 0x345C45,
            [colors.brown]     = 0x805C42,
            [colors.magenta]   = 0xC2925C,
            [colors.orange]    = 0xE86E30,
            [colors.yellow]    = 0xF0C256,
            [colors.lime]      = 0x5ECA90,
            [colors.cyan]      = 0x62B8CE,
            [colors.red]       = 0xDA5054,
            [colors.purple]    = 0x8870A8,
            [colors.pink]      = 0xDC7494,
        },
    },
    {
        id = "monet", name = "莫奈睡莲",
        pal = {
            [colors.black]     = 0x0D111A,
            [colors.gray]      = 0x161D2B,
            [colors.lightGray] = 0x263247,
            [colors.lightBlue] = 0x9EB4CE,
            [colors.white]     = 0xF2F4F8,
            [colors.blue]      = 0x274F73,
            [colors.green]     = 0x286252,
            [colors.brown]     = 0x786252,
            [colors.magenta]   = 0xC29B68,
            [colors.orange]    = 0xEA7A44,
            [colors.yellow]    = 0xF0CA68,
            [colors.lime]      = 0x56D8A2,
            [colors.cyan]      = 0x62CBE4,
            [colors.red]       = 0xE0566A,
            [colors.purple]    = 0x8E78CC,
            [colors.pink]      = 0xE47AA6,
        },
    },
    {
        id = "noir", name = "星夜黑金",
        pal = {
            [colors.black]     = 0x08090C,
            [colors.gray]      = 0x12141B,
            [colors.lightGray] = 0x222633,
            [colors.lightBlue] = 0x98A4B8,
            [colors.white]     = 0xF7F3EA,
            [colors.blue]      = 0x1F4260,
            [colors.green]     = 0x225642,
            [colors.brown]     = 0x745840,
            [colors.magenta]   = 0xCC9E62,
            [colors.orange]    = 0xF07832,
            [colors.yellow]    = 0xF5CA5B,
            [colors.lime]      = 0x50D892,
            [colors.cyan]      = 0x58C4E0,
            [colors.red]       = 0xE44D5C,
            [colors.purple]    = 0x866EC6,
            [colors.pink]      = 0xE47096,
        },
    },
}

-- ============================================================
-- [5. 数据定义：品种、事件链、远航、基建、策略、气象、AI基金]
-- ============================================================
COMMODITIES = {
    { id = "CU", name = "铜锭", base = 24,   vol = 0.022, rev = 0.055, minP = 8,   maxP = 95   },
    { id = "RS", name = "红石", base = 68,   vol = 0.036, rev = 0.048, minP = 20,  maxP = 260  },
    { id = "BL", name = "烈焰", base = 165,  vol = 0.050, rev = 0.042, minP = 45,  maxP = 680  },
    { id = "EP", name = "珍珠", base = 420,  vol = 0.068, rev = 0.036, minP = 110, maxP = 1800 },
    { id = "SD", name = "星尘", base = 1280, vol = 0.092, rev = 0.030, minP = 280, maxP = 5800 },
}

MARKET_EVENTS = {
    { id = "rs_boom",  target = 2, drift =  0.052, volMul = 2.0, dir =  1,
      rumor = "传闻: 红石主矿脉疑似塌方", confirm = "实锤! 红石断供现货暴涨", debunk = "证伪! 红石产能无碍多头踩踏" },
    { id = "cu_order", target = 1, drift =  0.038, volMul = 1.6, dir =  1,
      rumor = "传闻: 皇家舰队拟大宗采购铜材", confirm = "实锤! 巨额铜材军单落地", debunk = "证伪! 军方取消采购铜价回吐" },
    { id = "ep_dump",  target = 4, drift = -0.054, volMul = 2.1, dir = -1,
      rumor = "传闻: 黑市大批珍珠走私入港", confirm = "实锤! 珍珠倾销价格闪崩", debunk = "证伪! 走私船被扣珍珠报复反弹" },
    { id = "bl_glut",  target = 3, drift = -0.044, volMul = 1.7, dir = -1,
      rumor = "传闻: 下界熔炉扩产致烈焰过剩", confirm = "实锤! 烈焰库存积压阴跌", debunk = "证伪! 熔炉故障烈焰急拉逼空" },
    { id = "sd_surge", target = 5, drift =  0.066, volMul = 2.5, dir =  1,
      rumor = "传闻: 星界裂隙出现高纯星尘潮", confirm = "实锤! 星尘共振暴力拉升", debunk = "证伪! 裂隙提前闭合星尘雪崩" },
    { id = "sd_crash", target = 5, drift = -0.060, volMul = 2.5, dir = -1,
      rumor = "传闻: 神秘巨鲸正清仓星尘头寸", confirm = "实锤! 巨鲸砸盘引发连锁爆仓", debunk = "证伪! 巨鲸实为换仓反手拉盘" },
    { id = "all_bull", target = 0, drift =  0.030, volMul = 1.5, dir =  1,
      rumor = "传闻: 云港议会拟减免贸易关税", confirm = "实锤! 减税生效全市场普涨", debunk = "证伪! 议案搁浅大盘获利回吐" },
    { id = "all_bear", target = 0, drift = -0.028, volMul = 1.7, dir = -1,
      rumor = "传闻: 高空强磁暴逼近恐将锁航", confirm = "实锤! 航线停摆资金避险撤离", debunk = "证伪! 磁暴绕行市场绝地反攻" },
}

EXPEDITIONS = {
    { id = "cloud", name = "云海巡航", desc = "低风险稳健摸金", cost = 180,  dur = 25, minR = 260,  maxR = 460,  lootIdx = 2, lootMax = 2, risk = 0.04 },
    { id = "storm", name = "风暴遗迹", desc = "中风险高倍回报", cost = 950,  dur = 45, minR = 1450, maxR = 3200, lootIdx = 4, lootMax = 2, risk = 0.12 },
    { id = "rift",  name = "星界裂隙", desc = "深空稀有星尘矿", cost = 4500, dur = 70, minR = 7600, maxR = 19500,lootIdx = 5, lootMax = 3, risk = 0.22 },
}

UPGRADES = {
    { id = "berth",  name = "停机泊位",     desc = "扩充云港同泊空艇与远航编队席位",     baseCost = 240,   scale = 1.72, maxLv = 6 },
    { id = "radar",  name = "量子情报雷达", desc = "★极稀有 · 仅限赌场[大转盘]抽取升星", baseCost = 99999, scale = 1.0,  maxLv = 3 },
    { id = "vault",  name = "星港中央金库", desc = "扩充大宗期货总仓容并提高金库分红",   baseCost = 280,   scale = 1.65, maxLv = 8 },
    { id = "quant",  name = "超导量化算力", desc = "降低交易手续费并加快量化高频执行",   baseCost = 450,   scale = 1.80, maxLv = 6 },
    { id = "crane",  name = "磁悬浮装卸臂", desc = "提高云港急单溢价、打赏与跑商装卸效率", baseCost = 320, scale = 1.68, maxLv = 6 },
    { id = "engine", name = "深空远航核心", desc = "缩短远航舰队耗时并降低风暴折损率",   baseCost = 520,   scale = 1.78, maxLv = 5 },
}

STRATEGIES = {
    { id = "rsi",   name = "RSI逆向",  short = "RSI"  },
    { id = "ma",    name = "均线趋势", short = "MA"   },
    { id = "grid",  name = "网格套利", short = "网格" },
    { id = "event", name = "事件抢跑", short = "事件" },
    { id = "pair",  name = "配对套利", short = "配对" },
}

-- 产业链上下游传导与配对映射 (上游异动滞后传导至下游)
CHAIN_LINKS = {
    { from = 3, to = 1, weight = 0.26, desc = "烈焰→铜锭" },
    { from = 1, to = 2, weight = 0.24, desc = "铜锭→红石" },
    { from = 2, to = 4, weight = 0.22, desc = "红石→珍珠" },
    { from = 4, to = 5, weight = 0.25, desc = "珍珠→星尘" },
}
PAIR_PARTNER = { [1] = 3, [2] = 1, [3] = 1, [4] = 2, [5] = 4 }
SUB_MODES = { "RSI", "VOL", "OB", "OPT", "ARB", "SKL" }
SUB_MODE_LABELS = { RSI = "RSI", VOL = "VOL", OB = "盘口", OPT = "期权", ARB = "套利", SKL = "神技" }

COMPANY_NAMES = { "云港铜业", "红石重工", "下界能源", "末影航运", "星界矿业" }

BLACK_SWANS = {
    { title = "星港银行爆发挤兑危机", drift = -0.042, volMul = 2.2 },
    { title = "星界主航道突遭全面封锁", drift = -0.038, volMul = 2.0 },
    { title = "央库准备金审计爆出惊雷", drift = -0.045, volMul = 2.4 },
}

IPO_NAMES = { "虚空钛锭", "以太晶核", "量子红曜", "星云超导", "暗影合金" }

SHIP_CLASSES = {
    { name = "商贸货艇", hull = colors.lightBlue, trim = colors.brown,  beacon = colors.orange, tipMul = 1.0, prem = 0.28 },
    { name = "云港快艇", hull = colors.white,     trim = colors.blue,   beacon = colors.cyan,   tipMul = 1.3, prem = 0.36 },
    { name = "黄金旗舰", hull = colors.magenta,   trim = colors.yellow, beacon = colors.yellow, tipMul = 2.4, prem = 0.55 },
    { name = "量化专机", hull = colors.lightBlue, trim = colors.gray,   beacon = colors.lime,   tipMul = 1.6, prem = 0.42 },
}

WEATHERS = {
    { id = "clear",  name = "晴朗", shipMul = 1.00, goldBoost = 0.00, blDrift = 0.000, col = colors.lightBlue },
    { id = "wind",   name = "顺风", shipMul = 1.38, goldBoost = 0.04, blDrift = 0.000, col = colors.cyan },
    { id = "storm",  name = "雷暴", shipMul = 0.85, goldBoost = 0.00, blDrift = 0.012, col = colors.pink },
    { id = "aurora", name = "极光", shipMul = 1.15, goldBoost = 0.16, blDrift = 0.000, col = colors.lime },
}

TF_OPTIONS  = { { label = "2s", mult = 1 }, { label = "6s", mult = 3 }, { label = "15s", mult = 7 } }
LEV_OPTIONS = { 1, 2, 5 }

RIVAL_DEFS = {
    { id = "north", name = "北风趋势", style = "ma",    col = colors.cyan   },
    { id = "amber", name = "琥珀网格", style = "rsi",   col = colors.yellow },
    { id = "onyx",  name = "黑曜事件", style = "event", col = colors.purple },
}

LEGEND_RIVALS = {
    { name = "量子深蓝", style = "ma",    col = colors.cyan   },
    { name = "索罗斯鹰", style = "event", col = colors.purple },
    { name = "文艺复兴", style = "rsi",   col = colors.yellow },
    { name = "星界巨擘", style = "ma",    col = colors.cyan   },
    { name = "黑石资本", style = "event", col = colors.purple },
}

MACRO_REGIMES = {
    { id = "cut",  name = "降息放水", bondMul = 0.65, loanMul = 0.60, mktDrift =  0.008, col = colors.lime, desc = "信贷低息 · 风险资产走牛" },
    { id = "neut", name = "中性基准", bondMul = 1.00, loanMul = 1.00, mktDrift =  0.000, col = colors.cyan, desc = "利率均衡 · 股债平稳运行" },
    { id = "hike", name = "加息紧缩", bondMul = 1.75, loanMul = 1.70, mktDrift = -0.007, col = colors.pink, desc = "国债高息 · 高波动承压" },
}

TRADER_RANKS = {
    { minNW = 100000, title = "云港主席", col = colors.yellow },
    { minNW = 35000,  title = "华尔街狼", col = colors.orange },
    { minNW = 10000,  title = "量化巨鳄", col = colors.lime   },
    { minNW = 3000,   title = "黄金操盘", col = colors.cyan   },
    { minNW = 1000,   title = "白银游资", col = colors.white  },
    { minNW = 0,      title = "青铜散户", col = colors.brown  },
}

ACHIEVEMENTS = {
    { id = "hunt_ai",   name = "止损猎手", desc = "重仓控盘猎杀AI止损",   buff = "手续费 -10%" },
    { id = "opt_5x",    name = "末日赌神", desc = "单笔期权行权≥4倍",     buff = "期权上限10x" },
    { id = "fund_1k",   name = "私募大佬", desc = "私募AUM突破$1000",     buff = "管理费 +25%" },
    { id = "acq_first", name = "并购大亨", desc = "敌意并购1家AI基金",    buff = "底薪 +$10/s" },
    { id = "mm_200",    name = "做市宗师", desc = "做市累计盈利≥$200",    buff = "点差收益+20%" },
    { id = "nw_5k",     name = "财富自由", desc = "个人总净值突破$5000",  buff = "远航收益+15%" },
}

COLLECTIBLES = {
    { id = "braun_radio",    name = "黄金博朗电台", cost = 8000,    buff = "底薪 +$25/s"   },
    { id = "nether_watch",   name = "下界之星怀表", cost = 25000,   buff = "神技冷却-20%"  },
    { id = "holo_globe",     name = "星界全息沙盘", cost = 60000,   buff = "远航收益+25%"  },
    { id = "quant_monolith", name = "黑曜量子碑",   cost = 150000,  buff = "期权雪球+15%"  },
    { id = "sky_crown",      name = "云港主席冠冕", cost = 400000,  buff = "私募分成+30%"  },
    { id = "monet_canvas",   name = "莫奈睡莲原画", cost = 1000000, buff = "全局收益+25%"  },
}

-- ============================================================
-- [5b. 云港生活与氛围引擎 (天际线生长 / 专属旗舰 / 空管 / 垂钓 / Lo-Fi音乐盒)]
-- ============================================================
SKY = {
    HULLS  = {
        -- 固定翼飞机产线（7艘）：高航速、高机动、战术特化，每艘独立造型与专属被动特性
        { id = "sparrow",   kind = "飞机", interior = "open_biplane",      name = "雏鸟草地超轻机", short = "雏鸟",   price = 0,     passive = 0,   cannons = 0, props = 1, speed = 1.18, cargo = 3,  fuelMax = 45,  burn = 0.70, seats = 1, hasTavern = false, hasBedroom = false, hasGarden = false, perkId = "glider",     perkName = "顺势滑翔", perkDesc = "下坡滑降额外省油35% · 荒野扎营多修15%", desc = "伞翼木框超轻机 · 滑降省油新手神器" },
        { id = "triplane",  kind = "飞机", interior = "open_biplane",      name = "绯红男爵三翼机", short = "男爵",   price = 320,   passive = 0.5, cannons = 2, props = 1, speed = 1.52, cargo = 4,  fuelMax = 58,  burn = 0.72, seats = 1, hasTavern = false, hasBedroom = false, hasGarden = false, perkId = "ace_hunter", perkName = "王牌猎手", perkDesc = "空战命中+18% · 击溃海盗赏金+45%",     desc = "传奇三层红翼战斗邮机 · 空盗克星" },
        { id = "mustang",   kind = "飞机", interior = "monoplane_cockpit", name = "银翼野马竞速机", short = "野马",   price = 780,   passive = 1.2, cannons = 1, props = 1, speed = 1.92, cargo = 4,  fuelMax = 72,  burn = 0.78, seats = 1, hasTavern = false, hasBedroom = false, hasGarden = false, perkId = "tailwind",   perkName = "破风冲刺", perkDesc = "顺风航速再+25% · 冲穿雷暴胜率+25%",   desc = "流线气泡座舱下单翼 · 极速破风跑图" },
        { id = "seaplane",  kind = "飞机", interior = "monoplane_cockpit", name = "信天翁双浮筒水机",short = "水机",  price = 1480,  passive = 2.4, cannons = 2, props = 2, speed = 1.78, cargo = 9,  fuelMax = 105, burn = 0.85, seats = 2, hasTavern = false, hasBedroom = false, hasGarden = false, perkId = "amphibious", perkName = "两栖掠海", perkDesc = "海岸/湿地靠港免磨损且售货溢价+18%",   desc = "海鸥翼船身水上飞机 · 沿海贸易专家" },
        { id = "twin_boom", kind = "飞机", interior = "monoplane_cockpit", name = "灰鹅双尾撑运输机",short = "灰鹅",  price = 2950,  passive = 4.5, cannons = 1, props = 2, speed = 1.72, cargo = 15, fuelMax = 135, burn = 0.92, seats = 2, hasTavern = false, hasBedroom = false, hasGarden = false, perkId = "courier",    perkName = "急件专列", perkDesc = "0垫资托运与货运远征报酬+35%",         desc = "双尾梁宽体货机 · 零垫资委托印钞机" },
        { id = "trimotor",  kind = "飞机", interior = "monoplane_cockpit", name = "云雀波纹三发客机",short = "云雀",  price = 6800,  passive = 10,  cannons = 2, props = 3, speed = 2.18, cargo = 18, fuelMax = 175, burn = 1.06, seats = 4, hasTavern = false, hasBedroom = false, hasGarden = false, perkId = "vip_liner",  perkName = "头等包机", perkDesc = "顺路搭客路费×1.8倍 · 旅人直付礼金",   desc = "波纹铝蒙皮三发客机 · 高速载客旗舰" },
        { id = "clipper",   kind = "飞机", interior = "monoplane_cockpit", name = "皇冠巨鸥四发飞船",short = "巨鸥",  price = 21500, passive = 30,  cannons = 3, props = 4, speed = 2.50, cargo = 28, fuelMax = 250, burn = 1.15, seats = 5, hasTavern = false, hasBedroom = false, hasGarden = false, perkId = "transocean", perkName = "跨洋霸主", perkDesc = "跨洲套利倍率+0.30x · 全程油耗-20%",   desc = "四发双层跨洋大飞船 · 固定翼航速巅峰" },
        -- 飞艇与空中母舰产线（12艘）：独立生活舱室、大货舱、重装火力与帝国光环
        { id = "balloon",   kind = "飞艇", interior = "wooden_helm",       name = "帆布热气球吊篮", short = "热气球", price = 220,   passive = 0.4, cannons = 0, props = 1, speed = 0.88, cargo = 6,  fuelMax = 68,  burn = 0.82, seats = 2, hasTavern = false, hasBedroom = true,  hasGarden = false, perkId = "thermal",    perkName = "暖流省油", perkDesc = "热气浮升 · 全航线基础油耗-18%",       desc = "条纹圆球喷火吊篮 · $220入门带卧室撸猫" },
        { id = "blimp",     kind = "飞艇", interior = "wooden_helm",       name = "燕雀流线软式飞艇",short = "燕雀",  price = 620,   passive = 1.0, cannons = 1, props = 1, speed = 0.96, cargo = 8,  fuelMax = 82,  burn = 0.90, seats = 2, hasTavern = false, hasBedroom = true,  hasGarden = false, perkId = "cushion",    perkName = "气垫缓震", perkDesc = "机身与引擎航行磨损直接减半",          desc = "水滴软式气囊飞艇 · 极低维护省心跑商" },
        { id = "mail_zep",  kind = "飞艇", interior = "wooden_helm",       name = "信风轻型快邮飞艇",short = "邮艇",  price = 1280,  passive = 2.0, cannons = 1, props = 2, speed = 1.12, cargo = 11, fuelMax = 102, burn = 0.94, seats = 2, hasTavern = false, hasBedroom = true,  hasGarden = false, perkId = "night_owl",  perkName = "星夜信标", perkDesc = "黑夜/极光航速+20% · 流星许愿×1.5倍",  desc = "背鳍信标快邮艇 · 夜航极光穿云梭" },
        { id = "zep",       kind = "飞艇", interior = "wooden_helm",       name = "琥珀刚性齐柏林", short = "齐柏林", price = 2350,  passive = 3.8, cannons = 2, props = 2, speed = 1.08, cargo = 14, fuelMax = 128, burn = 1.02, seats = 3, hasTavern = true,  hasBedroom = true,  hasGarden = false, perkId = "tavern_host",perkName = "微醺沙龙", perkDesc = "船上酒馆谢礼+40% · 船员招募费7折",    desc = "经典雪茄刚性飞艇 · 首艘解锁船上酒馆" },
        { id = "twin_zep",  kind = "飞艇", interior = "brass_cargo",       name = "双子星双体商艇", short = "双子",   price = 4400,  passive = 7,   cannons = 2, props = 3, speed = 1.04, cargo = 20, fuelMax = 155, burn = 1.10, seats = 3, hasTavern = false, hasBedroom = true,  hasGarden = true,  perkId = "high_lift",  perkName = "双囊升力", perkDesc = "高海拔爬升不减速且免额外爬坡油耗",    desc = "并联双气囊浮岛商艇 · 含卧室与种植园" },
        { id = "frigate",   kind = "飞艇", interior = "iron_warship",      name = "苍鹰护航驱逐飞艇",short = "苍鹰",  price = 7400,  passive = 11,  cannons = 5, props = 3, speed = 1.22, cargo = 18, fuelMax = 180, burn = 1.18, seats = 3, hasTavern = true,  hasBedroom = false, hasGarden = false, perkId = "deterrence", perkName = "护航威慑", perkDesc = "海盗50%直接献贡投降 · 舰炮命中+15%",  desc = "鲨鼻装甲高速驱逐艇 · 武装押运利器" },
        { id = "cargo_zep", kind = "飞艇", interior = "brass_cargo",       name = "重锤龙门集装巨艇",short = "重锤",  price = 11500, passive = 17,  cannons = 2, props = 3, speed = 0.94, cargo = 32, fuelMax = 210, burn = 1.24, seats = 4, hasTavern = true,  hasBedroom = true,  hasGarden = false, perkId = "bulk_buyer", perkName = "大宗集采", perkDesc = "全港口采购特产进货成本直降22%",       desc = "龙门吊架外挂四彩集装箱 · 跨洲吞吐巨兽" },
        { id = "gunboat",   kind = "飞艇", interior = "iron_warship",      name = "黑铁蒸汽重炮铁甲舰",short = "铁甲",price = 17200, passive = 25,  cannons = 7, props = 3, speed = 1.14, cargo = 24, fuelMax = 225, burn = 1.28, seats = 4, hasTavern = true,  hasBedroom = true,  hasGarden = false, perkId = "broadside",  perkName = "重炮齐射", perkDesc = "交火少耗1发弹药且击败海盗战利品×2",   desc = "双烟囱撞角蒸汽战舰 · 舷侧双排重炮" },
        { id = "bio_ark",   kind = "飞艇", interior = "brass_cargo",       name = "翡翠穹顶生态方舟",short = "方舟",  price = 26500, passive = 38,  cannons = 3, props = 4, speed = 1.06, cargo = 30, fuelMax = 250, burn = 1.22, seats = 5, hasTavern = true,  hasBedroom = true,  hasGarden = true,  perkId = "bio_dome",   perkName = "生态自愈", perkDesc = "温室生长×2倍 · 每次靠港自动回耐久+8%",desc = "背负发光玻璃生态穹顶 · 全舱室绿洲母舰" },
        { id = "dread",     kind = "飞艇", interior = "iron_warship",      name = "雷神双层装甲战列艇",short = "雷神",price = 39500, passive = 55,  cannons = 9, props = 4, speed = 1.22, cargo = 38, fuelMax = 295, burn = 1.36, seats = 6, hasTavern = true,  hasBedroom = true,  hasGarden = true,  perkId = "storm_lord", perkName = "雷神主宰", perkDesc = "雷暴反获顺风提速 · 冲暴与空战必胜",   desc = "上下双囊重甲战列舰 · 9门重炮镇压苍穹" },
        { id = "orient",    kind = "飞艇", interior = "royal_zep",         name = "帝国东方皇家卧铺艇",short = "东方",price = 54000, passive = 75,  cannons = 6, props = 5, speed = 1.32, cargo = 44, fuelMax = 330, burn = 1.40, seats = 7, hasTavern = true,  hasBedroom = true,  hasGarden = true,  perkId = "orient_lux", perkName = "皇家专列", perkDesc = "搭客与酒馆收益×2.2倍 · 全港售货+15%", desc = "双层鎏金红绒跨陆卧铺艇 · 奢华移动宫殿" },
        { id = "monet",     kind = "飞艇", interior = "royal_zep",         name = "莫奈睡莲号三囊母舰",short = "睡莲",price = 78000, passive = 105, cannons = 10,props = 6, speed = 1.42, cargo = 54, fuelMax = 380, burn = 1.44, seats = 8, hasTavern = true,  hasBedroom = true,  hasGarden = true,  perkId = "sovereign",  perkName = "云海主权", perkDesc = "全图自建港口建筑分红+30% · 贸易+25%", desc = "终极三囊天桥皇家母舰 · 统御80港天际线" },
    },
    PORT_BUILDINGS = {
        { id = "depot",      name = "自动储油库", short = "油库", baseCost = 320,  mul = 1.95, maxLv = 3, passive = 0.8, col = colors.lime,   desc = "本港加油5折→2.5折→免费且靠港自补油 · +$0.8/s/级" },
        { id = "workshop",   name = "特产精工坊", short = "工坊", baseCost = 420,  mul = 1.95, maxLv = 3, passive = 1.1, col = colors.orange, desc = "本港进货-12%/级 且装舱货值+15%/级 · +$1.1/s/级" },
        { id = "terminal",   name = "云港航站楼", short = "航站", baseCost = 560,  mul = 2.00, maxLv = 3, passive = 1.5, col = colors.cyan,   desc = "本港出发航速+12%/级 且搭客路费+25%/级 · +$1.5/s/级" },
        { id = "greenhouse", name = "生态浮空园", short = "生态", baseCost = 680,  mul = 1.95, maxLv = 3, passive = 1.8, col = colors.green,  desc = "靠港免费自修+10%/级 并清疲惫 · +$1.8/s/级" },
        { id = "turret",     name = "防空护航塔", short = "防空", baseCost = 850,  mul = 2.05, maxLv = 3, passive = 2.2, col = colors.red,    desc = "肃清本港航线空盗自动缴赏金 · 靠港补弹+4/级 · +$2.2/s/级" },
        { id = "monument",   name = "莫奈总部塔", short = "总部", baseCost = 2400, mul = 2.20, maxLv = 3, passive = 6.0, col = colors.yellow, cityOnly = true, desc = "★地标(大城/起步镇) 本港售货+0.20x/级 费率-4%/级 · +$6/s/级" },
    },
    ASSETS = {
        { id = "skyport",   name = "私人云空港", short = "空港", price = 1400,  passive = 2.5, desc = "解锁[资产-云港全景] · +$2.5/s · 全图运费+10%" },
        { id = "farmland",  name = "浮空耕地",   short = "耕地", price = 900,   passive = 1.5, desc = "解锁[资产-耕地] · +$1.5/s · 自动产作物" },
        { id = "shipyard",  name = "大型造船厂", short = "船厂", price = 4200,  passive = 6.5, desc = "买船85折 · 建港9折 · 修船6折 · 远程购配件 · +$6.5/s" },
        { id = "refinery",  name = "航空炼油厂", short = "炼油", price = 3200,  passive = 5.0, desc = "自产航空燃油 · +$5.0/s · 全图加油费直降35%" },
        { id = "logistics", name = "货运物流塔", short = "物流", price = 11000, passive = 16,  desc = "解锁远程升级各地建筑 · +$16/s · 远征报酬+20%" },
        { id = "hq_tower",  name = "航空金融塔", short = "总部", price = 24000, passive = 35,  desc = "天际线金融总部 · +$35/s · 炒股费率-25%" },
    },
    ITEMS = {
        { id = "guitar",    name = "民谣吉他", price = 85,  use = "弹奏舒压 · 清除[疲惫] · 士气+20%" },
        { id = "beer",      name = "冰镇啤酒", price = 28,  use = "解乏顺心 · 清除[焦虑] · 下趟货运+15%" },
        { id = "painkiller",name = "止痛药",   price = 32,  use = "治疗症状 · 立刻清除[头痛/晕船]" },
        { id = "bandage",   name = "急救绷带", price = 26,  use = "止血包扎 · 清除[擦伤] · 机身+8%" },
        { id = "kit",       name = "应急修补包",price = 55, use = "空中抢修 · 机身/引擎立刻 +18%" },
        { id = "jerrycan",  name = "应急油桶", price = 48,  use = "随时灌油 · 燃油立刻 +20" },
    },
    GADGETS = {
        { id = "lightning_kite",     name = "避雷风筝",   short = "避雷筝", price = 260, enc = "storm",      cd = 0,  desc = "雷暴100%免伤穿云且航程+18% · 自动化解高空湍流" },
        { id = "mag_harpoon",        name = "电磁抓钩炮", short = "磁抓钩", price = 320, enc = "derelict",   cd = 0,  desc = "残骸不停船100%无伤磁吸 +28油与双倍财物" },
        { id = "alch_smoke",         name = "炼金烟幕弹", short = "烟幕弹", price = 340, enc = "pirate",     cd = 0,  desc = "空贼100%免战脱身不交钱 · 顺手摸走海盗补给" },
        { id = "guild_whistle",      name = "蒸汽汽笛证", short = "汽笛证", price = 290, enc = "hitchhiker", cd = 25, active = true, desc = "旅人免座100%领赏 · 航行中吹响瞬跳25%航程" },
        { id = "steam_welder",       name = "自封焊枪",   short = "自焊枪", price = 380, enc = nil,          cd = 30, active = true, desc = "免停港免耗包 · 随时瞬修机身/引擎+35%清擦伤" },
        { id = "slipstream_compass", name = "云涡罗盘",   short = "云罗盘", price = 520, enc = nil,          cd = 45, active = true, desc = "切入平流层云涡 · 瞬间跳过60%航程(过半秒抵!)" },
    },
    HORIZON_NODE = 80, -- 极光终极港：地平线上的唯一图钉 (Keep Driving 式远方终点)
    STORY_ENCOUNTERS = {
        {
            id = "clara", speaker = "大提琴手克拉拉",
            dialog = "「船长别问了，快带我走！我只想在极光终极港拉完最后一首曲子…」",
            A = { lbl = "免费捎她追梦(浪漫)", track = "romance", pts = 3, cash = 0, mood = 25, msg = "克拉拉抱着琴箱坐进副驾，舱里多了一缕松香与旋律。" },
            B = { lbl = "按头等舱收$160路费", track = "tycoon",  pts = 1, cash = 160, msg = "她咬牙付了$160，靠着舷窗一路没再说话。" },
            C = { lbl = "摇头婉拒继续赶路",   track = "loner",   pts = 2, cash = 0, msg = "你拉上舱门继续北上，后视镜里她的琴箱越来越小。" },
        },
        {
            id = "vik", speaker = "落魄空贼独眼维克",
            dialog = "「我艇炸了，巡逻队就在云后头…藏我一程，黑市航道坐标分你一半。」",
            A = { lbl = "冒险藏他穿云(-6%甲+$180)", track = "outlaw",  pts = 3, dmg = 6, cash = 180, msg = "擦着巡逻队机翼钻进云层！维克塞给你一袋黑市金币。" },
            B = { lbl = "向空管举报领赏(+$140)",    track = "tycoon",  pts = 2, cash = 140, msg = "空管局发来嘉奖令与$140赏金，无线电里一片安静。" },
            C = { lbl = "丢他一桶油各自安好(-5油)", track = "warmth",  pts = 2, fuel = -5, msg = "维克朝你敬了个歪歪扭扭的礼，消失在暮色云雾里。" },
        },
        {
            id = "henry", speaker = "老气象员亨利",
            dialog = "「我追了十二年雷暴，只为找我哥沉在云底的飞艇…能帮我测次风暴眼吗？」",
            A = { lbl = "扎进雷云测数据(-7%甲+$150)", track = "explorer", pts = 3, dmg = 7, cash = 150, msg = "仪表盘电火花四溅，亨利颤抖着收好了风暴眼坐标纸。" },
            B = { lbl = "借道高空稳稳绕测(-4油)",     track = "explorer", pts = 2, fuel = -4, cash = 90, msg = "顺着上升气流惊险掠过风暴边缘，亨利感激地写下致谢。" },
            C = { lbl = "劝他放下执念送他回港",       track = "warmth",   pts = 2, cash = 40, msg = "老亨利沉默了很久，把一块旧黄铜气压计留在了仪表台。" },
        },
        {
            id = "evelyn", speaker = "银行家伊芙琳",
            dialog = "「收盘前我差$120救命钱…敢借我一笔，日后莫奈云港的盘面我给你留位。」",
            A = { lbl = "借她$120赌一把(下港还$320)", track = "tycoon",  pts = 3, cash = -120, debt = 320, msg = "她收好钞票深深看了你一眼：「下座港口的电汇见。」" },
            B = { lbl = "劝她脱掉西装看云海",         track = "romance", pts = 2, cash = 0, msg = "她真的把领带抛进了风里，第一次在云海里笑出声来。" },
            C = { lbl = "商海无情，冷酷拒绝",         track = "loner",   pts = 2, cash = 0, msg = "你关掉对讲机，引擎轰鸣盖过了一切讨价还价。" },
        },
        {
            id = "postman", speaker = "失落邮差与流浪猫",
            dialog = "「气球漏气了！这袋旧信里，有寄给极光港守塔人的最后一封家书…」",
            A = { lbl = "救起邮袋与猫带去极光港",     track = "warmth",   pts = 3, mood = 30, msg = "橘猫跳上仪表盘呼噜睡着，那封泛黄的家书收进了手套箱。" },
            B = { lbl = "收下绝版邮票(-$40 探索)",    track = "explorer", pts = 2, cash = -40, msg = "你挑出了几张极地绝版航邮，背面印着古老灯塔的暗记。" },
            C = { lbl = "拉人上船，旧信随风散去",     track = "loner",    pts = 2, cash = 35, msg = "数百封旧信在晚霞里散成一场雪，没人知道它们寄给谁。" },
        },
        {
            id = "beacon", speaker = "深夜幽灵电报",
            dialog = "「滋滋…十年前的莫尔斯电码在云缝里回响，一座地图外的灯塔正在闪烁…」",
            A = { lbl = "熄火靠过去听完电报(-4油+20%程)", track = "explorer", pts = 3, fuel = -4, prog = 0.20, msg = "古老电报里藏着一条平流层捷径，飞艇悄然滑向前方。" },
            B = { lbl = "把幽灵坐标卖给商会(+$210)",      track = "tycoon",   pts = 2, cash = 210, msg = "商会立刻打来$210封口费，但电台再也没响起那段电码。" },
            C = { lbl = "拉响汽笛致敬后全速北上",         track = "outlaw",   pts = 2, prog = 0.10, msg = "悠长的汽笛穿透云海，仿佛远处真有另一艘船在回应。" },
        },
    },
    ENDINGS = {
        romance = {
            id = "romance", title = "结局 I · 极光盛典的二重奏", col = colors.pink,
            l1 = "你把飞艇停在极光终极港的冰原栈桥，大提琴与磁带机在零下二十度响起。",
            l2 = "一路载过的旅人围着篝火举杯——原来这趟远行，从来不是为了赶路。",
        },
        outlaw = {
            id = "outlaw", title = "结局 II · 云海法外之王", col = colors.orange,
            l1 = "皇家巡逻队永远追不上你的尾焰，独眼维克在极光港为你升起自由黑旗。",
            l2 = "从荒野废场到北极云巅，整片莫奈云海从此只认你这一艘船的规矩。",
        },
        explorer = {
            id = "explorer", title = "结局 III · 失落灯塔的守望者", col = colors.cyan,
            l1 = "顺着老亨利的坐标与幽灵电报，你在极光深处重新点亮了沉睡十年的浮空灯塔。",
            l2 = "万丈青光刺破云层，为后来每一艘迷航的飞艇照亮了回家的航路。",
        },
        tycoon = {
            id = "tycoon", title = "结局 IV · 莫奈云港的黄金穹顶", col = colors.yellow,
            l1 = "从雏鸟草坪的一艘破旧小艇，到横跨八十港的航空金融帝国。",
            l2 = "站在极光终极港顶层俯瞰云海，每一条发光的航线都刻着你的名字。",
        },
        warmth = {
            id = "warmth", title = "结局 V · 寄给风的最后一封信", col = colors.lime,
            l1 = "你把那封迟到十年的家书交到老守塔人手里，机械橘猫蜷在仪表盘上打盹。",
            l2 = "引擎缓缓熄火，你决定就在极光下的港湾开一间听磁带的小咖啡馆。",
        },
        loner = {
            id = "loner", title = "结局 VI · 永不靠岸的独行客", col = colors.lightBlue,
            l1 = "你谁也没带，谁也没欠。极光在挡风玻璃外安静地燃烧。",
            l2 = "喝完最后一口冷咖啡，你重新推上节流阀——真正的公路片，永远没有终点。",
        },
    },
    PARTS = {
        { id = "scrap_turbo",  slot = "引擎", vis = "turbo",   name = "废土狂暴涡轮", price = 160,  spd = 0.28, burn = 0.06,  where = "scrap",         desc = "航速+28% 微增油耗" },
        { id = "carb",         slot = "引擎", vis = "carb",    name = "双腔增压化油", price = 340,  spd = 0.26, burn = -0.08, where = "shipyard_port", desc = "航速+26% 油耗-8%" },
        { id = "ion_thruster", slot = "引擎", vis = "ion",     name = "超导离子推进", price = 1180, spd = 0.52, burn = -0.14, where = "shipyard_port", desc = "蓝焰推进! 速+52% 油-14%" },
        { id = "aux_tank",     slot = "货舱", vis = "tank",    name = "流线外挂油箱", price = 290,  fuel = 55,                where = "shipyard_port", desc = "机腹副油箱 · 油+55" },
        { id = "net_bag",      slot = "货舱", vis = "pod",     name = "扩容集装吊舱", price = 380,  cargo = 8,                where = "shipyard_port", desc = "外挂货荚 · 货舱+8t" },
        { id = "mag_crane",    slot = "货舱", vis = "magpod",  name = "磁浮双效吊舱", price = 1250, cargo = 14, fuel = 40,    where = "shipyard_port", desc = "磁浮吊舱 · 舱+14t 油+40" },
        { id = "rivet",        slot = "装甲", vis = "rivet",   name = "重型黄铜铆甲", price = 280,  armor = 0.24,             where = "armory",        desc = "外覆装甲带 · 磨损-24%" },
        { id = "aegis_plate",  slot = "装甲", vis = "aegis",   name = "黑曜反应护盾", price = 1080, armor = 0.45, spd = 0.08, where = "armory",        desc = "能量护甲 · 磨损-45% 速+8%" },
        { id = "cannon2",      slot = "武装", vis = "cannon",  name = "黄铜双联炮塔", price = 460,  cannon = 2,               where = "armory",        desc = "旋转双联炮 · 火力+2" },
        { id = "plasma_gun",   slot = "武装", vis = "gatling", name = "红石速射机炮", price = 840,  cannon = 4, armor = 0.10, where = "armory",        desc = "六管机炮 · 火力+4 甲+10%" },
        { id = "laser_mk1",    slot = "武装", vis = "laser1",  name = "脉冲相位激光", price = 1450, cannon = 6,               where = "armory",        desc = "相位激光矛 · 火力+6" },
        { id = "laser_mk2",    slot = "武装", vis = "laser2",  name = "轨道重型棱镜", price = 2900, cannon = 10, armor = 0.18,where = "armory",        desc = "终极轨道激光 · 火力+10" },
    },
    CREW_POOL = {
        { name = "老机务巴顿", role = "机械师", cost = 90,  bonus = "磨损-12%", kind = "armor" },
        { name = "歌女米娅",   role = "吟游人", cost = 110, bonus = "防疲惫",   kind = "mood" },
        { name = "炮手卡尔",   role = "护卫",   cost = 120, bonus = "海盗+18%", kind = "cannon" },
        { name = "领航员林恩", role = "导航",   cost = 140, bonus = "航速+12%", kind = "speed" },
        { name = "货商阿莫",   role = "买办",   cost = 130, bonus = "货运+12%", kind = "pay" },
    },
    CARGO_POOL = {
        { name = "近郊信件包裹",   tons = 1,  fuel = 8,  dur = 12, pay = 38,   wear = 4,  tag = "起步小单" },
        { name = "新鲜农场鲜奶",   tons = 2,  fuel = 11, dur = 15, pay = 62,   wear = 5,  tag = "起步小单" },
        { name = "钟表黄铜齿轮",   tons = 4,  fuel = 16, dur = 18, pay = 125,  wear = 6,  tag = "近港急件" },
        { name = "云港锡兰红茶",   tons = 7,  fuel = 24, dur = 23, pay = 245,  wear = 8,  tag = "商路轻货" },
        { name = "高纯精炼红铜锭", tons = 12, fuel = 36, dur = 28, pay = 460,  wear = 11, tag = "重型建材" },
        { name = "蒸汽锅炉压力阀", tons = 16, fuel = 48, dur = 34, pay = 780,  wear = 14, tag = "工业远征" },
        { name = "极地观星望远镜", tons = 22, fuel = 64, dur = 40, pay = 1320, wear = 17, tag = "跨洋特运" },
        { name = "皇家金库密封箱", tons = 34, fuel = 90, dur = 50, pay = 2650, wear = 22, tag = "旗舰专列" },
    },
    SHIP_UPGS = {
        { id = "engine", name = "涡轮核心", base = 180, mul = 1.68, max = 6, desc = "航速+12%/级 油耗-7%/级" },
        { id = "tank",   name = "高压油舱", base = 150, mul = 1.62, max = 6, desc = "油箱上限 +32/级" },
        { id = "cargo",  name = "龙骨货舱", base = 210, mul = 1.72, max = 6, desc = "货舱上限 +5t/级" },
        { id = "armor",  name = "复合装甲", base = 170, mul = 1.65, max = 6, desc = "航行磨损 -13%/级" },
    },
    MAP_WORLD_W = 420,
    MAP_WORLD_H = 260,
    MAP_NODES = {
        { id =  1, name = "雏鸟草坪", short = "雏鸟", x =  24, y = 132, role = "home", roleName = "起步小港", good = "近郊信件", sellMul = 1.00, col = colors.lime, adj = { 4, 6, 10 } },
        { id =  2, name = "中心地产局", short = "地产", x =  58, y = 108, role = "realty", roleName = "买资产", good = "地契卷轴", sellMul = 1.15, col = colors.yellow, adj = { 4, 7, 18 } },
        { id =  3, name = "琥珀商港", short = "琥珀", x =  66, y = 144, role = "trade_port", roleName = "商港贸易", good = "锡兰红茶", sellMul = 1.22, col = colors.orange, adj = { 4, 5, 7, 10 } },
        { id =  4, name = "琥珀油站", short = "油站", x =  46, y = 124, role = "fuel", roleName = "7折加油站", good = "航空煤油", sellMul = 1.10, col = colors.lime, adj = { 1, 2, 3, 6, 7 } },
        { id =  5, name = "黑铁船厂", short = "黑铁", x = 104, y = 148, role = "shipyard_port", roleName = "造船厂", good = "黄铜齿轮", sellMul = 1.28, col = colors.cyan, adj = { 3, 7, 9 } },
        { id =  6, name = "微风空地", short = "微风", x =  18, y = 102, role = "wild", roleName = "荒野空地", good = "野花草药", sellMul = 1.02, col = colors.lightBlue, adj = { 1, 4, 11 } },
        { id =  7, name = "丰饶耕地", short = "丰饶", x =  82, y = 114, role = "farmland", roleName = "耕地特产", good = "麦穗谷物", sellMul = 1.20, col = colors.green, adj = { 2, 3, 4, 5, 8 } },
        { id =  8, name = "军火堡垒", short = "军火", x = 118, y = 104, role = "armory", roleName = "军火/激光", good = "炮管零件", sellMul = 1.42, col = colors.red, adj = { 7, 9, 14 } },
        { id =  9, name = "云海赌场", short = "云赌", x = 124, y = 136, role = "casino", roleName = "5合一赌场", good = "幸运筹码", sellMul = 1.36, col = colors.pink, adj = { 5, 8, 38 } },
        { id = 10, name = "风铃农港", short = "风铃", x =  34, y = 162, role = "farmland", roleName = "农港补给", good = "鲜奶芝士", sellMul = 1.12, col = colors.green, adj = { 1, 3, 21, 28 } },
        { id = 11, name = "白石海湾", short = "白石", x =  22, y =  66, role = "wild", roleName = "海滨空地", good = "白石英石", sellMul = 1.05, col = colors.lightBlue, adj = { 6, 12, 15, 18 } },
        { id = 12, name = "红铜船坞", short = "红铜", x =  44, y =  42, role = "shipyard_port", roleName = "造船厂", good = "紫铜铆钉", sellMul = 1.32, col = colors.cyan, adj = { 11, 15, 16, 18 } },
        { id = 13, name = "钟表海港", short = "钟表", x =  82, y =  52, role = "trade_port", roleName = "商港贸易", good = "精密发条", sellMul = 1.30, col = colors.orange, adj = { 14, 16, 17 } },
        { id = 14, name = "红石激光坊", short = "激光", x = 116, y =  66, role = "armory", roleName = "激光武器坊", good = "红石晶镜", sellMul = 1.48, col = colors.red, adj = { 8, 13, 17 } },
        { id = 15, name = "风车海岸", short = "风车", x =  18, y =  24, role = "farmland", roleName = "海滨牧场", good = "羊毛绒毯", sellMul = 1.18, col = colors.green, adj = { 11, 12, 16 } },
        { id = 16, name = "沉船打捞站", short = "沉捞", x =  66, y =  22, role = "salvage_port", roleName = "声纳打捞站", good = "旧引擎芯", sellMul = 1.14, col = colors.brown, adj = { 12, 13, 15, 17 } },
        { id = 17, name = "碧波补油台", short = "碧油", x = 104, y =  28, role = "fuel", roleName = "海上油站", good = "高纯燃油", sellMul = 1.16, col = colors.lime, adj = { 13, 14, 16, 19 } },
        { id = 18, name = "珍珠商栈", short = "珍珠", x =  52, y =  76, role = "trade_port", roleName = "商港贸易", good = "南海珍珠", sellMul = 1.26, col = colors.orange, adj = { 2, 11, 12 } },
        { id = 19, name = "灯塔孤屿", short = "灯塔", x = 128, y =  18, role = "wild", roleName = "海角空地", good = "海盐结晶", sellMul = 1.10, col = colors.lightBlue, adj = { 17, 29, 37 } },
        { id = 20, name = "铁锈垃圾场", short = "铁锈", x =  76, y = 186, role = "scrap", roleName = "垃圾场淘金", good = "废铜零件", sellMul = 1.08, col = colors.brown, adj = { 22, 23, 28 } },
        { id = 21, name = "迷雾沼坪", short = "沼坪", x =  24, y = 198, role = "wild", roleName = "沼泽空地", good = "迷雾草药", sellMul = 1.06, col = colors.lightBlue, adj = { 10, 22, 24, 28 } },
        { id = 22, name = "芦苇农站", short = "芦苇", x =  54, y = 214, role = "farmland", roleName = "沼泽农港", good = "野生稻米", sellMul = 1.16, col = colors.green, adj = { 20, 21, 24, 26, 28 } },
        { id = 23, name = "泥沼黑赌场", short = "泥赌", x =  98, y = 204, role = "casino", roleName = "沼泽赌坊", good = "墨绿筹码", sellMul = 1.40, col = colors.pink, adj = { 20, 25, 26, 27 } },
        { id = 24, name = "沉木船坞", short = "沉木", x =  32, y = 236, role = "shipyard_port", roleName = "湿地船厂", good = "防水桐油", sellMul = 1.30, col = colors.cyan, adj = { 21, 22, 26 } },
        { id = 25, name = "毒雾军火库", short = "毒火", x = 126, y = 224, role = "armory", roleName = "湿地军火库", good = "酸蚀炮弹", sellMul = 1.46, col = colors.red, adj = { 23, 27, 51, 55 } },
        { id = 26, name = "船坟打捞站", short = "坟捞", x =  78, y = 242, role = "salvage_port", roleName = "声纳打捞站", good = "生锈舵轮", sellMul = 1.18, col = colors.brown, adj = { 22, 23, 24, 27 } },
        { id = 27, name = "湿地商埠", short = "湿商", x = 112, y = 244, role = "trade_port", roleName = "商港贸易", good = "沉香木料", sellMul = 1.34, col = colors.orange, adj = { 23, 25, 26 } },
        { id = 28, name = "沼气油站", short = "沼油", x =  52, y = 184, role = "fuel", roleName = "7折加油站", good = "生物燃油", sellMul = 1.12, col = colors.lime, adj = { 10, 20, 21, 22 } },
        { id = 29, name = "薰衣草绿洲", short = "绿洲", x = 154, y =  44, role = "farmland", roleName = "沙漠绿洲", good = "精油香膏", sellMul = 1.24, col = colors.green, adj = { 19, 30, 34, 37 } },
        { id = 30, name = "黑金炼油港", short = "炼油", x = 184, y =  24, role = "fuel", roleName = "沙漠炼油港", good = "精炼重油", sellMul = 1.22, col = colors.lime, adj = { 29, 31, 37 } },
        { id = 31, name = "脉冲激光坊", short = "脉冲", x = 216, y =  54, role = "armory", roleName = "激光武器坊", good = "脉冲电容", sellMul = 1.54, col = colors.red, adj = { 30, 32, 35, 36 } },
        { id = 32, name = "沙海空地", short = "沙海", x = 242, y =  22, role = "wild", roleName = "沙漠空地", good = "琉璃砂石", sellMul = 1.10, col = colors.lightBlue, adj = { 31, 33, 36 } },
        { id = 33, name = "黄金码头", short = "金港", x = 264, y =  46, role = "trade_port", roleName = "沙漠商港", good = "金丝绒布", sellMul = 1.54, col = colors.orange, adj = { 32, 36, 56, 64 } },
        { id = 34, name = "沙丘垃圾场", short = "沙废", x = 174, y =  72, role = "scrap", roleName = "沙漠垃圾场", good = "风化引擎", sellMul = 1.16, col = colors.brown, adj = { 29, 35, 39 } },
        { id = 35, name = "大漠置业行", short = "漠地", x = 204, y =  78, role = "realty", roleName = "地产中心", good = "绿洲地契", sellMul = 1.32, col = colors.yellow, adj = { 31, 34, 39 } },
        { id = 36, name = "金沙不夜城", short = "金沙", x = 244, y =  74, role = "casino", roleName = "豪赌不夜城", good = "黄金筹码", sellMul = 1.50, col = colors.pink, adj = { 31, 32, 33, 43 } },
        { id = 37, name = "驼铃船厂", short = "驼坞", x = 152, y =  18, role = "shipyard_port", roleName = "沙漠船厂", good = "防沙滤网", sellMul = 1.38, col = colors.cyan, adj = { 19, 29, 30 } },
        { id = 38, name = "香料峡谷港", short = "香料", x = 156, y = 114, role = "trade_port", roleName = "商港贸易", good = "云海肉桂", sellMul = 1.34, col = colors.orange, adj = { 9, 39, 46 } },
        { id = 39, name = "云端置业行", short = "置业", x = 184, y =  98, role = "realty", roleName = "地产中心", good = "云港地契", sellMul = 1.28, col = colors.yellow, adj = { 34, 35, 38, 46 } },
        { id = 40, name = "浮空造船台", short = "浮坞", x = 198, y = 142, role = "shipyard_port", roleName = "大型船厂", good = "气囊织布", sellMul = 1.40, col = colors.cyan, adj = { 41, 42, 45, 46 } },
        { id = 41, name = "赤岩空地", short = "赤岩", x = 162, y = 156, role = "wild", roleName = "峡谷空地", good = "赤铁矿石", sellMul = 1.08, col = colors.lightBlue, adj = { 40, 46, 47 } },
        { id = 42, name = "丝绸中转站", short = "丝绸", x = 224, y = 116, role = "trade_port", roleName = "枢纽商港", good = "天鹅云缎", sellMul = 1.44, col = colors.orange, adj = { 40, 43, 44, 45 } },
        { id = 43, name = "峡谷军火库", short = "峡火", x = 252, y = 102, role = "armory", roleName = "重装军火库", good = "穿甲弹匣", sellMul = 1.56, col = colors.red, adj = { 36, 42, 44 } },
        { id = 44, name = "巨鲸修造坞", short = "巨鲸", x = 258, y = 144, role = "shipyard_port", roleName = "巨舰船厂", good = "巨舰龙骨", sellMul = 1.50, col = colors.cyan, adj = { 42, 43, 45 } },
        { id = 45, name = "向日葵梯田", short = "梯田", x = 228, y = 158, role = "farmland", roleName = "峡谷梯田", good = "葵花籽油", sellMul = 1.30, col = colors.green, adj = { 40, 42, 44, 48, 49 } },
        { id = 46, name = "赤谷油站", short = "赤油", x = 182, y = 124, role = "fuel", roleName = "7折加油站", good = "高辛烷油", sellMul = 1.20, col = colors.lime, adj = { 38, 39, 40, 41 } },
        { id = 47, name = "拆船打捞站", short = "拆捞", x = 164, y = 192, role = "salvage_port", roleName = "声纳打捞站", good = "回收钢板", sellMul = 1.15, col = colors.brown, adj = { 41, 48, 51 } },
        { id = 48, name = "旧齿轮堆场", short = "齿轮", x = 202, y = 186, role = "scrap", roleName = "垃圾场淘金", good = "古董机芯", sellMul = 1.18, col = colors.brown, adj = { 45, 47, 49, 52 } },
        { id = 49, name = "红月地下赌坊", short = "红月", x = 238, y = 196, role = "casino", roleName = "地下高倍赌", good = "暗红筹码", sellMul = 1.54, col = colors.pink, adj = { 45, 48, 50, 53 } },
        { id = 50, name = "坠机打捞站", short = "坠捞", x = 268, y = 188, role = "salvage_port", roleName = "声纳打捞站", good = "黑匣子件", sellMul = 1.26, col = colors.brown, adj = { 49, 54, 73 } },
        { id = 51, name = "废土荒野", short = "废荒", x = 154, y = 232, role = "wild", roleName = "荒野空地", good = "旧铜线束", sellMul = 1.08, col = colors.lightBlue, adj = { 25, 47, 52, 55 } },
        { id = 52, name = "重装炮塔站", short = "炮塔", x = 194, y = 224, role = "armory", roleName = "废土军火库", good = "舰炮炮栓", sellMul = 1.60, col = colors.red, adj = { 48, 51, 53, 55 } },
        { id = 53, name = "黑烟废料港", short = "黑烟", x = 232, y = 238, role = "scrap", roleName = "大型垃圾场", good = "稀有合金", sellMul = 1.30, col = colors.brown, adj = { 49, 52, 54 } },
        { id = 54, name = "铁壁商港", short = "铁商", x = 266, y = 228, role = "trade_port", roleName = "废土商港", good = "高强钢锭", sellMul = 1.46, col = colors.orange, adj = { 50, 53, 79 } },
        { id = 55, name = "废土修船厂", short = "废坞", x = 174, y = 246, role = "shipyard_port", roleName = "改装船厂", good = "焊接装甲", sellMul = 1.36, col = colors.cyan, adj = { 25, 51, 52 } },
        { id = 56, name = "熔岩油港", short = "熔油", x = 296, y =  32, role = "fuel", roleName = "地热炼油港", good = "地热重油", sellMul = 1.38, col = colors.lime, adj = { 33, 57, 62, 64 } },
        { id = 57, name = "轨道激光台", short = "轨激", x = 328, y =  48, role = "armory", roleName = "顶级激光坊", good = "激光晶核", sellMul = 1.74, col = colors.red, adj = { 56, 60, 61, 62 } },
        { id = 58, name = "黑曜石商港", short = "黑曜", x = 364, y =  26, role = "trade_port", roleName = "火山大港", good = "黑曜原矿", sellMul = 1.66, col = colors.orange, adj = { 59, 62, 63 } },
        { id = 59, name = "熔炉船厂", short = "熔坞", x = 394, y =  52, role = "shipyard_port", roleName = "火山船厂", good = "耐热钛壳", sellMul = 1.64, col = colors.cyan, adj = { 58, 61, 63 } },
        { id = 60, name = "火山灰空地", short = "灰野", x = 304, y =  74, role = "wild", roleName = "火山空地", good = "硫磺结晶", sellMul = 1.18, col = colors.lightBlue, adj = { 57, 64, 65 } },
        { id = 61, name = "红焰军火库", short = "红焰", x = 358, y =  72, role = "armory", roleName = "重型军火库", good = "等离子芯", sellMul = 1.70, col = colors.red, adj = { 57, 59, 68 } },
        { id = 62, name = "地热温室", short = "地温", x = 334, y =  18, role = "farmland", roleName = "地热农港", good = "火焰椒果", sellMul = 1.42, col = colors.green, adj = { 56, 57, 58, 63 } },
        { id = 63, name = "熔渣打捞站", short = "熔捞", x = 398, y =  20, role = "salvage_port", roleName = "声纳打捞站", good = "熔炼废钛", sellMul = 1.34, col = colors.brown, adj = { 58, 59, 62 } },
        { id = 64, name = "烈焰地产阁", short = "焰地", x = 288, y =  56, role = "realty", roleName = "火山地产", good = "矿权地契", sellMul = 1.44, col = colors.yellow, adj = { 33, 56, 60 } },
        { id = 65, name = "翡翠商栈", short = "翡翠", x = 298, y = 108, role = "trade_port", roleName = "高端商港", good = "翡翠原石", sellMul = 1.54, col = colors.orange, adj = { 60, 66, 67 } },
        { id = 66, name = "皇冠大赌场", short = "皇赌", x = 336, y = 118, role = "casino", roleName = "顶级豪赌城", good = "钻石筹码", sellMul = 1.70, col = colors.pink, adj = { 65, 67, 68 } },
        { id = 67, name = "星穹船厂", short = "星坞", x = 312, y = 152, role = "shipyard_port", roleName = "顶级船厂", good = "钛金框架", sellMul = 1.66, col = colors.cyan, adj = { 65, 66, 72 } },
        { id = 68, name = "紫晶花田", short = "紫花", x = 364, y =  98, role = "farmland", roleName = "紫晶农港", good = "星光蜜露", sellMul = 1.46, col = colors.green, adj = { 61, 66, 69 } },
        { id = 69, name = "星尘野营地", short = "星尘", x = 396, y = 116, role = "wild", roleName = "紫晶空地", good = "星尘沙砾", sellMul = 1.22, col = colors.lightBlue, adj = { 68, 70, 71 } },
        { id = 70, name = "霓虹不夜港", short = "霓赌", x = 374, y = 152, role = "casino", roleName = "霓虹大赌场", good = "霓虹筹码", sellMul = 1.76, col = colors.pink, adj = { 69, 71, 72, 75 } },
        { id = 71, name = "皇家星港", short = "星港", x = 404, y = 156, role = "trade_port", roleName = "皇家终点港", good = "金库密箱", sellMul = 1.88, col = colors.yellow, adj = { 69, 70, 75 } },
        { id = 72, name = "皇家地契阁", short = "皇地", x = 346, y = 166, role = "realty", roleName = "皇家地产", good = "皇家特许", sellMul = 1.50, col = colors.yellow, adj = { 67, 70, 74, 75 } },
        { id = 73, name = "极地燃料库", short = "极油", x = 298, y = 196, role = "fuel", roleName = "极地油站", good = "液态星油", sellMul = 1.36, col = colors.lime, adj = { 50, 74, 77, 79 } },
        { id = 74, name = "极北船坞", short = "极坞", x = 334, y = 204, role = "shipyard_port", roleName = "极地船厂", good = "抗寒装甲", sellMul = 1.62, col = colors.cyan, adj = { 72, 73, 77, 78 } },
        { id = 75, name = "风帆冰港", short = "冰港", x = 376, y = 192, role = "trade_port", roleName = "极地大商港", good = "远洋瓷器", sellMul = 1.68, col = colors.orange, adj = { 70, 71, 72, 76, 80 } },
        { id = 76, name = "极光温室站", short = "极温", x = 402, y = 212, role = "farmland", roleName = "极光农港", good = "冰霜浆果", sellMul = 1.52, col = colors.green, adj = { 75, 78, 80 } },
        { id = 77, name = "冰原激光塔", short = "冰激", x = 312, y = 236, role = "armory", roleName = "极地激光坊", good = "超导激光", sellMul = 1.78, col = colors.red, adj = { 73, 74, 78, 79 } },
        { id = 78, name = "雪原野营地", short = "雪野", x = 356, y = 238, role = "wild", roleName = "雪原空地", good = "极地冰晶", sellMul = 1.24, col = colors.lightBlue, adj = { 74, 76, 77, 80 } },
        { id = 79, name = "冰封打捞站", short = "冰捞", x = 292, y = 244, role = "salvage_port", roleName = "声纳打捞站", good = "冻存引擎", sellMul = 1.32, col = colors.brown, adj = { 54, 73, 77 } },
        { id = 80, name = "极光终极港", short = "极终", x = 404, y = 244, role = "trade_port", roleName = "极光终极港", good = "星界圣杯", sellMul = 1.98, col = colors.yellow, adj = { 75, 76, 78 } },
    },
    MINI_EVENTS = {
        "码头搬运工小歇 · 现货微幅整理",
        "例行空管换班 · 成交清淡窄幅震荡",
        "小商户补仓一批 · 买盘略增",
        "高空晴好 · 运输顺畅成本微降",
        "坊间茶馆小传闻 · 市场反应平淡",
    },
    WHEEL_PRIZES = {
        { id = "radar",  name = "★事件雷达", short = "雷达", col = colors.cyan,   w = 6  },
        { id = "cash_l", name = "大奖 $280", short = "大奖", col = colors.yellow, w = 10 },
        { id = "fuel",   name = "燃油 +40",  short = "燃油", col = colors.lime,   w = 20 },
        { id = "repair", name = "免费检修",  short = "维修", col = colors.orange, w = 18 },
        { id = "cash_s", name = "奖金 $90",  short = "奖金", col = colors.white,  w = 20 },
        { id = "bot",    name = "★自动机",   short = "机器", col = colors.lime,   w = 4  },
        { id = "cash_m", name = "红包 $150", short = "红包", col = colors.purple, w = 12 },
        { id = "miss",   name = "谢谢参与",  short = "谢谢", col = colors.brown,  w = 14 },
    },
    RPG_RUMORS = {
        "酒保擦着杯子低语：在常去港口点【实地建造】盖座自动储油库，升到Lv3后加油完全免费还躺赚油费！",
        "老机务提醒：在整备工坊装上外挂副油箱、激光炮和离子推进，不仅属性暴涨，还能在360°展厅亲眼看到挂载！",
        "壁炉旁商贩透露：雨林香料运去极北雪原、火山黑曜运去蔚蓝海岸，跨洲套利直接翻倍！大城建总部塔还能再加倍率！",
        "角落飞行员叹气：19艘飞机和飞艇各有独门特性，比如热气球省油、灰鹅送急件暴利、苍鹰能直接吓降海盗！",
    },
    PAINTS = {
        { name = "原厂拉丝",   col = colors.white,  price = 0    },
        { name = "博朗信号橙", col = colors.orange, price = 220  },
        { name = "精密翡翠绿", col = colors.lime,   price = 380  },
        { name = "皇家流金",   col = colors.yellow, price = 650  },
        { name = "午夜魅影黑", col = colors.gray,   price = 980  },
        { name = "烈焰红爵",   col = colors.red,    price = 1400 },
    },
    TRAILS = { { name = "琥珀焰", col = colors.orange }, { name = "示波青", col = colors.cyan }, { name = "极光绿", col = colors.lime }, { name = "星界紫", col = colors.purple } },
    FISH_LOOT = {
        rare   = { { "发光星尘鱼", 2.4 }, { "远古漂流箱", 3.0 }, { "云海珍珠贝", 2.6 }, { "黄金齿轮鲸", 3.4 } },
        normal = { { "云海银鱼", 1.1 }, { "赤铜水母", 1.2 }, { "风铃鳐鱼", 1.4 }, { "暖雾小蟹", 1.0 } },
    },
    TRACKS = {
        { id = "sunset_hwy", name = "公路夕阳" },
        { id = "nordic_fog", name = "北欧冷雾" },
        { id = "rain_night", name = "热带夜雨" },
        { id = "desert_sun", name = "大漠孤烟" },
        { id = "cloud_jazz", name = "云海爵士" },
        { id = "aurora_syn", name = "极光合成器" },
    },
    PLANTS = {
        { name = "发光星界兰", seed = 40,  grow = 35, sell = 120, col = colors.cyan   },
        { name = "琥珀多肉",   seed = 65,  grow = 45, sell = 210, col = colors.orange },
        { name = "云雾茶树",   seed = 110, grow = 55, sell = 360, col = colors.lime   },
        { name = "黄金向日葵", seed = 200, grow = 70, sell = 680, col = colors.yellow },
    },
    TAVERN_GUESTS = {
        { name = "老矿工巴顿", line = "听说深层矿道刚挖出一批高纯矿，请我喝一杯？",
          optA = "请喝浓缩($40)", optB = "闲聊打听", costA = 40, rewA = 145, rewB = 45 },
        { name = "走私客艾琳", line = "我船舱里多出几箱无主星港零件，你要不要顺手收了？",
          optA = "花钱买下($90)", optB = "放她一马", costA = 90, rewA = 260, rewB = 60 },
        { name = "皇家气象官", line = "高空平流层今晚格外通透，要不要我帮你调一道极光？",
          optA = "召唤极光($60)", optB = "领气象津贴", costA = 60, rewA = 110, rewB = 75, auroraA = true },
        { name = "流浪星际诗人", line = "你的旗舰在云海里像一枚琥珀勋章，赏我点盘缠写首诗？",
          optA = "打赏诗人($50)", optB = "请他听爵士", costA = 50, rewA = 175, rewB = 55 },
    },
    cabinCanvas = nil,
}


function SKY.getBiome(wx, wy)
    -- 【真实有机大陆地界】：北极雪原(极光区) / 西部海岸 / 中部草原与峡谷 / 南方热带雨林 / 东部沙漠与火山
    local n1 = math.sin(wx * 0.028) * 16 + math.cos(wy * 0.042) * 12
    local n2 = math.cos(wx * 0.036 + 1.1) * 14 + math.sin(wy * 0.031) * 10
    if wx + n1 < 56 then
        return "coast",      "蔚蓝海岸", colors.blue,      colors.cyan
    elseif wy + n2 < 46 then
        return "snow",       "极北雪原", colors.white,     colors.lightBlue
    elseif wy + n2 < 72 then
        return "taiga",      "北境冻林", colors.lightBlue, colors.white
    elseif wy + n1 > 186 then
        if wx + n2 > 280 then
            return "swamp",      "热带湿地", colors.green, colors.cyan
        else
            return "rainforest", "热带雨林", colors.green, colors.lime
        end
    elseif wx + n2 > 268 then
        if wx + n1 > 352 and wy < 155 then
            return "volcano", "熔岩火山", colors.red,   colors.orange
        elseif wy + n1 > 142 then
            return "waste",   "铁锈荒漠", colors.gray,  colors.brown
        else
            return "desert",  "黄金沙漠", colors.brown, colors.yellow
        end
    elseif wx + n1 > 182 then
        return "canyon", "赤红峡谷", colors.orange, colors.brown
    else
        return "grass",  "翠绿草原", colors.green,  colors.lime
    end
end

SKY.PORT_ADS = {
    {
        tag = "【豪船重磅宣传】", title = "皇冠巨鸥四发飞船 —— 跨洋套利霸主!",
        line1 = "航速 2.50x · 货舱 28t · 专属特性[跨洋霸主]: 跨洲套利额外+0.30x且省油20%!",
        line2 = "四发螺旋桨+三片经典垂尾，固定翼速度之王! 售价 $21,500",
        jump = "shipyard", jumpLbl = "去船厂看这艘船", col = colors.cyan,
    },
    {
        tag = "【实地拿地盖楼】", title = "80港全面开放实地开发 · 打造你的空中帝国!",
        line1 = "在任意停机坪点击【实地建造】：储油库/精工坊/航站楼/生态园/防空塔/总部塔!",
        line2 = "亲眼看着大楼在停机坪背后拔地而起，免费加油、肃清空盗、源源不断产分红!",
        jump = "map", jumpLbl = "去大航图选址", col = colors.lime,
    },
    {
        tag = "【皇家旗舰鉴赏】", title = "莫奈睡莲号三囊母舰 —— 终极云海主权!",
        line1 = "货舱 54t · 10门重炮 · 6螺旋桨 · 全图自建港口建筑分红+30% & 贸易+25%!",
        line2 = "三囊天桥指挥塔实机建模，停在港口就是绝对焦点! 售价 $78,000",
        jump = "shipyard", jumpLbl = "导航至造船厂", col = colors.yellow,
    },
    {
        tag = "【新手省钱必看】", title = "帆布热气球吊篮 —— 仅售 $220 带卧室!",
        line1 = "专属特性[暖流省油]基础油耗-18%，货舱6t是超轻机2倍，还能进卧室撸猫!",
        line2 = "攒够 $220 即可开启飞艇产线，或先在青草起步镇盖一座自动储油库!",
        jump = "shipyard", jumpLbl = "去船厂买飞艇", col = colors.lime,
    },
    {
        tag = "【可视化武装改装】", title = "脉冲相位激光 & 轨道重型棱镜 —— 实机挂载!",
        line1 = "在军火坊购入的外挂武器、护盾、副油箱与离子推进将直接挂载到你的船身上!",
        line2 = "购买一次永久拥有，在整备工坊随时热插拔换装，360°展厅立体可见!",
        jump = "armory", jumpLbl = "导航至军火坊", col = colors.red,
    },
    {
        tag = "【赌场爆奖实录】", title = "云海不夜城惊现三星头奖，白嫖自动交易机!",
        line1 = "五合一不夜城：老虎机 / 幸运转盘 / 21点 / 骰宝 / 火箭爆点，等你翻盘!",
        line2 = "大转盘独家产出[量子情报雷达]，三星头奖更有机会直接爆出量化自动机!",
        jump = "casino", jumpLbl = "导航至不夜城", col = colors.magenta,
    },
    {
        tag = "【高空战列霸主】", title = "雷神双层装甲战列艇 —— 无视雷暴镇压苍穹!",
        line1 = "38t 货舱 + 9门重炮 · 专属特性[雷神主宰]: 雷暴反获提速且冲暴/空战必胜!",
        line2 = "自带酒馆、卧室与空中温室，纵横火山与极光雪原! 售价 $39,500",
        jump = "shipyard", jumpLbl = "去船厂围观", col = colors.orange,
    },
    {
        tag = "【跨洲暴利秘籍】", title = "看准生态特产需求 · 一趟跨洲直接翻倍!",
        line1 = "雨林香料→极北雪原2.2x · 火山黑曜→蔚蓝海岸2.25x · 冰川晶珀→黄金沙漠2.15x!",
        line2 = "再配合特产精工坊减本增效与莫奈总部塔售货加成，单趟净赚数千金币!",
        jump = "map", jumpLbl = "打开航图看商机", col = colors.lightBlue,
    },
}

local function initNodeAltitudes()
    local customAlt = {
        [1]  = 220,  [2]  = 740,  [3]  = 1680, [4]  = 180,  [5]  = 460,
        [6]  = 0,    [7]  = 140,  [8]  = 1180, [9]  = 1920, [10] = 20,
    }
    local biomeRanges = {
        coast      = { 0,    40   },
        rainforest = { 60,   240  },
        swamp      = { 40,   160  },
        grass      = { 180,  520  },
        desert     = { 420,  860  },
        waste      = { 620,  1040 },
        canyon     = { 980,  1560 },
        taiga      = { 880,  1350 },
        snow       = { 1320, 1960 },
        volcano    = { 1640, 2320 },
    }
    local regionPrefixes = {
        coast      = { "西湾", "白浪", "海角", "碧湾", "灯塔", "潮汐", "礁石", "海风" },
        snow       = { "极北", "雪峰", "冰川", "寒星", "白霜", "霜岭", "北境", "冰湾" },
        taiga      = { "雪松", "凛冬", "冻原", "北林", "冷杉", "霜谷", "寒松", "银林" },
        rainforest = { "雨林", "南林", "椰湾", "翠藤", "热谷", "芭蕉", "森海", "赤道" },
        swamp      = { "芦苇", "南泽", "浅滩", "水乡", "红树", "泥湾", "雾泽", "溪口" },
        grass      = { "青草", "绿野", "平川", "春风", "麦田", "牧风", "晴原", "向阳" },
        canyon     = { "赤岩", "红峡", "断崖", "丹霞", "石柱", "高崖", "风蚀", "赤壁" },
        desert     = { "金沙", "绿洲", "沙海", "大漠", "阳关", "黄沙", "驼铃", "沙丘" },
        waste      = { "铁锈", "旧钢", "荒原", "灰岩", "废铁", "赤尘", "干谷", "砾石" },
        volcano    = { "熔岩", "黑曜", "火口", "硫磺", "赤焰", "焦土", "灰烬", "地热" },
    }
    local roleMeta = {
        home          = { tier = "town", tierName = "小镇",   suf = "镇",     tag = "起步港" },
        shipyard_port = { tier = "city", tierName = "大城市", suf = "市船厂", tag = "造船厂" },
    salvage_port  = { tier = "city", tierName = "大城市", suf = "市打捞站", tag = "打捞站" },
        trade_port    = { tier = "city", tierName = "大城市", suf = "市商港", tag = "大商港" },
        casino        = { tier = "city", tierName = "大城市", suf = "市赌城", tag = "不夜城" },
        realty        = { tier = "city", tierName = "大城市", suf = "市中心", tag = "地产中心" },
        armory        = { tier = "town", tierName = "小镇",   suf = "军火镇", tag = "军火坊" },
        fuel          = { tier = "town", tierName = "小镇",   suf = "油站",   tag = "加油站" },
        farmland      = { tier = "town", tierName = "小镇",   suf = "农庄",   tag = "农田" },
        scrap         = { tier = "wild", tierName = "荒野",   suf = "废车场", tag = "报废场" },
        wild          = { tier = "wild", tierName = "荒野",   suf = "营地",   tag = "荒野空地" },
    }
    local usedIdx = {}
    for _, n in ipairs(SKY.MAP_NODES) do
        local bId = SKY.getBiome(n.x, n.y)
        usedIdx[bId] = (usedIdx[bId] or 0) + 1
        local plist = regionPrefixes[bId] or regionPrefixes.grass
        local pre = plist[((usedIdx[bId] - 1) % #plist) + 1]
        local rm = roleMeta[n.role] or { tier = "town", tierName = "小镇", suf = "镇", tag = "小镇" }
        n.tier = rm.tier
        n.tierName = rm.tierName
        n.roleName = rm.tag
        if n.id == 1 then
            n.name = "青草起步镇"; n.short = "青草镇"
        else
            n.name = pre .. rm.suf
            n.short = (rm.tier == "city") and (pre .. "市") or (pre .. ((n.role == "fuel") and "油" or (n.role == "farmland") and "农" or (n.role == "armory") and "军" or (n.role == "scrap") and "废" or (n.role == "wild") and "野" or "镇"))
        end
        if customAlt[n.id] ~= nil then
            n.alt = customAlt[n.id]
        else
            local r = biomeRanges[bId] or { 200, 600 }
            local h = ((n.id * 37 + n.x * 13 + n.y * 7) % 100) / 100
            n.alt = math.floor((r[1] + (r[2] - r[1]) * h) / 10) * 10
        end
        if n.alt <= 40 or (bId == "coast" and n.alt <= 60) then
            n.envType = "sea"; n.envName = "海面浮港"
        elseif n.alt >= 1500 then
            n.envType = "sky_island"; n.envName = "浮空云岛"
        else
            n.envType = "land"; n.envName = (n.alt >= 950) and "高原停机坪" or "陆地停机坪"
        end
    end
end
initNodeAltitudes()


-- ============================================================
-- [酒馆搭车客/副驾船员 · 跨洲特产倒卖 · 可收藏机载卡带库]
-- ============================================================
SKY.HITCHHIKERS = {
    { id = "mech",   name = "老机械师·巴克", trait = "autoRep",   buff = "航行自动微修引擎",   quote = "听这缸压就不对劲，捎我一程我顺手帮你调校。" },
    { id = "nav",    name = "领航员·艾琳",   trait = "climbSave", buff = "高空爬升省油35%",    quote = "我熟知这片空域的上升气流，带上我爬坡省油！" },
    { id = "gamble", name = "老赌棍·杰克",   trait = "luck",      buff = "赌场胜率+12%",       quote = "带我去大赌城，我教你几招看穿荷官的窍门。" },
    { id = "smug",   name = "走私商·维拉",   trait = "trade",     buff = "跨洲倒货收益+20%",   quote = "各洲黑市我都熟，带我飞一趟货价多卖两成。" },
    { id = "meteo",  name = "气象官·奥托",   trait = "wind",      buff = "逆风省半·顺风再提速", quote = "风切变全在我表里，捎我一程逆风也不费油。" },
    { id = "bard",   name = "吉他客·里昂",   trait = "charm",     buff = "遇险外交胜率+18%",   quote = "顺路载我一段吧，路上弹两首老摇滚给你解闷。" },
    { id = "gunner", name = "退役炮手·汉斯", trait = "gunner",    buff = "遇险开炮+22%且省弹", quote = "空盗见了我都要绕道，副驾留给我准没错。" },
    { id = "polar",  name = "极地向导·芙蕾", trait = "snow",      buff = "北境雪原航速+18%",   quote = "北边暴风雪我闭着眼都能飞，顺路捎我回去？" },
}

SKY.REGION_GOODS = {
    rainforest = { good = "雨林香料", demand = "snow",       demandName = "极北雪原", mul = 2.20 },
    swamp      = { good = "湿地草药", demand = "desert",     demandName = "黄金沙漠", mul = 2.10 },
    snow       = { good = "冰川晶珀", demand = "desert",     demandName = "黄金沙漠", mul = 2.15 },
    taiga      = { good = "北境松脂", demand = "rainforest", demandName = "热带雨林", mul = 2.00 },
    desert     = { good = "大漠红石", demand = "coast",      demandName = "蔚蓝海岸", mul = 2.05 },
    volcano    = { good = "黑曜晶矿", demand = "coast",      demandName = "蔚蓝海岸", mul = 2.25 },
    waste      = { good = "工业合金", demand = "grass",      demandName = "翠绿草原", mul = 1.95 },
    coast      = { good = "深海珍珠", demand = "canyon",     demandName = "赤红峡谷", mul = 1.95 },
    canyon     = { good = "赤岩铜矿", demand = "rainforest", demandName = "热带雨林", mul = 1.95 },
    grass      = { good = "草原麦酒", demand = "rainforest", demandName = "热带雨林", mul = 1.90 },
}

SKY.TAPES = {
    { id = "sunset_hwy", name = "公路夕阳",   price = 0,   inst = "harp",  notes = { 0, 4, 7, 11, 9, 7, 4, 2 } },
    { id = "nordic_fog", name = "北欧冷雾",   price = 65,  inst = "chime", notes = { 5, 9, 12, 16, 14, 12, 9, 7 } },
    { id = "rain_night", name = "热带夜雨",   price = 95,  inst = "bell",  notes = { 2, 5, 9, 12, 11, 9, 5, 4 } },
    { id = "desert_sun", name = "大漠孤烟",   price = 120, inst = "pling", notes = { 0, 1, 4, 7, 8, 7, 4, 1 } },
    { id = "cloud_jazz", name = "云海爵士",   price = 150, inst = "bass",  notes = { 3, 7, 10, 14, 12, 10, 7, 5 } },
    { id = "aurora_syn", name = "极光合成器", price = 220, inst = "bit",   notes = { 7, 11, 14, 19, 16, 14, 11, 9 } },
}

end
