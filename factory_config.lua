-- ============================================================
-- 万能自动加工中心 · 独立硬件与工位位置配置文件 (factory_config.lua)
-- 以后更新主程序 code_artifact.lua 时，无需再重复填写这里的任何外设名！
-- 修改本文件后，在主控屏点右上角「刷新」即可热重载生效，不用重启电脑。
-- ============================================================

return {
    -- [界面与无线设置]
    ENABLE_CN_UI        =  fales,  -- 没装 UTF-8 模组的整合包请改成 false（全英文纯 ASCII 防乱码）
    CN_CHAR_WIDTH       = 2,
    WIRELESS_CHANNEL    = 6699,

    -- [仓储与流体] 保持空表 {} 自动扫描网线上的保险库/箱子/抽屉和流体储罐（已自动屏蔽机器）
    STORAGE        = {},
    FLUID_TANKS    = {},

    -- [机械动力应力计 & 转速计遥测] 留空 {} 自动扫描全网应力计/转速计
    -- 如有多条独立产线想自定义中文名，可写成：{ { id = "Create_Stressometer_0", label = "主轴" } }
    STRESSOMETERS  = {Create_Stressometer_2},
    SPEEDOMETERS   = {Create_Speedometer_0},

    -- [多屏分显设置]
    MONITOR_MAIN   = "monitor_9",          -- 主控大屏（留空自动选第 1 块）
    MONITOR_VAULT  = "",                   -- 仓储/流体副屏（留空自动选第 2 块）

    -- [指定出货 / 取货箱 & 独立自动吸货入库箱]
    OUTPUT_CHEST   = "minecraft:barrel_1",
    INPUT_CHEST    = "",                   -- 独立倒货入库箱（填木桶/箱子ID后每 2 秒自动静默吸进主仓库，留空不启用）
    INTAKE_INTERVAL = 2,                   -- 入库箱后台吸货轮询间隔（秒）

    -- [台面核心工位]
    DEPOT_DEPLOYER = "create:depot_1",     -- 机械手正下方的置物台
    DEPLOYER       = "create:deployer_0",  -- 机械手本体
    DEPOT_PRESS    = "create:depot_0",     -- 动力压板机下方的置物台
    DEPOT_SPOUT    = "create:depot_4",     -- 注液器下方的置物台
    SPOUT          = "create:spout_0",     -- 注液器本体

    -- [工作盆工位 + 烈焰人加热]
    BASIN_COMPACT  = "create:basin_0",
    BURNER_COMPACT = "createaddition:liquid_blaze_burner_0",
    BASIN_MIXER    = "create:basin_1",
    BURNER_MIXER   = "createaddition:liquid_blaze_burner_1",

    -- [四个鼓风粒子加工置物台]
    DEPOT_WASH     = "create:depot_6",     -- 鼓风水洗（水）
    DEPOT_SMELT    = "create:depot_8",     -- 鼓风熔炼（岩浆）
    DEPOT_SMOKE    = "create:depot_7",     -- 鼓风烟熏（营火/火）
    DEPOT_HAUNT    = "create:depot_5",     -- 鼓风缠魂（灵魂火）

    -- [粉碎轮 & 动力锯：入料口 + 接货置物台]
    CRUSHER_IN     = "create:chute_2",
    CRUSHER_OUT    = "create:depot_9",
    SAW_IN         = "create:saw_0",
    SAW_OUT        = "create:depot_15",

      -- [5x5 动力合成器阵列（按从上到下第 1~5 行、从左到右第 1~5 列填入外设名，未接的格位留空 ""）]
    CRAFTER_GRID = {
        { "create:mechanical_crafter_20", "create:mechanical_crafter_21", "create:mechanical_crafter_22", "create:mechanical_crafter_23", "create:mechanical_crafter_24" }, -- 第 1 行 (row=1, col=1..5)
        { "create:mechanical_crafter_15", "create:mechanical_crafter_16", "create:mechanical_crafter_17", "create:mechanical_crafter_18", "create:mechanical_crafter_19" }, -- 第 2 行 (row=2, col=1..5)
        { "create:mechanical_crafter_10", "create:mechanical_crafter_11", "create:mechanical_crafter_12", "create:mechanical_crafter_13", "create:mechanical_crafter_14" }, -- 第 3 行 (row=3, col=1..5)
        { "create:mechanical_crafter_5", "create:mechanical_crafter_6", "create:mechanical_crafter_7", "create:mechanical_crafter_8", "create:mechanical_crafter_9" }, -- 第 4 行 (row=4, col=1..5)
        { "create:mechanical_crafter_0", "create:mechanical_crafter_1", "create:mechanical_crafter_2", "create:mechanical_crafter_3", "create:mechanical_crafter_4" }, -- 第 5 行 (row=5, col=1..5)
    },
    CRAFTER_OUT            = "create:depot_16", -- 动力合成器末端接货置物台/箱子外设名（如 "create:depot_16"）
    CRAFTER_REDSTONE_RELAY = "redstone_relay_1", -- 可选：网线红石中继器外设名（如 "redstone_relay_0"）；留空则使用主机本体红石面
    CRAFTER_REDSTONE_SIDE  = "top", -- 触发合成的红石脉冲方向（"top"|"bottom"|"left"|"right"|"front"|"back"，留空不发脉冲）

    -- [烈焰人燃料设置]
    USE_BURNER_FLUID = true,               -- true = 吸管灌岩浆；false = 喂煤/蛋糕
    BURNER_FLUID     = "minecraft:lava",
    BURNER_FLUID_MB  = 100,
    FUEL_HEATED      = "minecraft:coal",
    FUEL_SUPERHEATED = "create:blaze_cake",

    -- [语音与翻牌屏联动]
    ENABLE_VOICE        = true,
    VOICE_RADIUS        = 48,
    VOICE_COOLDOWN      = 15,
    ENABLE_FLAP_DISPLAY = true,

    -- [运行与批量参数]
    BATCH_SIZE          = 16,
    POLL_INTERVAL       = 0.05,
    DEFAULT_TARGET      = 16,
    AUTO_CHECK_INTERVAL = 5,
    LOW_FLUID_PCT       = 15,

    -- [原矿 / 耗材低库存警戒线（下矿提醒）] 低于阈值时副屏与平板桌面自动亮灯提醒
    -- 也可在全仓检索选中任意物品，直接点库存旁的「警」按钮一键设/取消警戒线
    STOCK_ALERTS = {
        ["minecraft:iron_ingot"]   = 64,
        ["minecraft:copper_ingot"] = 64,
        ["create:zinc_ingot"]      = 32,
        ["minecraft:gold_ingot"]   = 32,
        ["minecraft:redstone"]     = 64,
        ["minecraft:coal"]         = 64,
        ["minecraft:andesite"]     = 128
    },

    -- [被动产线红石开关 (库存阈值自动启停)]
    -- 检测到指定矿物/物品库存低于 min 时自动启动产线，补到 stopAt（防抖滞回上限，不填则等于 min）时自动关闭！
    -- target 支持两种写法：
    --   1. 电脑本机六个面: "top" / "bottom" / "left" / "right" / "front" / "back"
    --   2. 有线网络红石中继器 (CC 1.21.1 原生 Redstone Relay): "redstone_relay_0:top"（可接无限条产线！）
    -- invert = false（默认）: 缺货时输出红石高电平 (true) -> 适合直接接高电平启动的红石信号发射器/开关
    -- invert = true : 缺货时断开红石 (false)、满货时输出红石 (true) -> 完美直连机械动力「离合器 (Clutch)」，省一个反相器！
    REDSTONE_RULES = {
        -- 取消下面注释并改成你的面或中继器外设名即可启用：
        -- { name = "刷铁产线", en = "Iron Line",  item = "minecraft:iron_ingot",  min = 128, stopAt = 256, target = "back",                  invert = true  },
        -- { name = "刷金产线", en = "Gold Line",  item = "minecraft:gold_ingot",  min = 64,  stopAt = 192, target = "redstone_relay_0:top",  invert = true  },
         { name = "圆石产线", en = "Cobble Gen", item = "minecraft:cobblestone", min = 256, stopAt = 512, target = "redstone_relay_2:top", invert = false },
    },

    -- [施工套装 Presets] 在副屏/平板「施工套装」里一键整包取货到出货箱（也可在游戏里点「录箱为套装」直接录制）
    LOADOUT_PRESETS = {
        {
            name = "动力传动包", en = "Kinetic Kit",
            items = {
                { "create:shaft", 32 },
                { "create:cogwheel", 16 },
                { "create:large_cogwheel", 8 },
                { "create:gearbox", 4 },
                { "create:encased_chain_drive", 8 },
                { "create:wrench", 1 }
            }
        },
        {
            name = "传送带物流包", en = "Logistics Kit",
            items = {
                { "create:belt_connector", 16 },
                { "create:andesite_funnel", 8 },
                { "create:brass_funnel", 4 },
                { "create:chute", 8 },
                { "create:depot", 4 }
            }
        },
        {
            name = "流体管道包", en = "Fluid Kit",
            items = {
                { "create:fluid_pipe", 32 },
                { "create:mechanical_pump", 4 },
                { "create:fluid_tank", 8 },
                { "create:fluid_valve", 4 },
                { "create:wrench", 1 }
            }
        },
        {
            name = "建筑基础包", en = "Builder Kit",
            items = {
                { "minecraft:torch", 64 },
                { "minecraft:scaffolding", 64 },
                { "minecraft:cobblestone", 64 },
                { "minecraft:oak_planks", 64 }
            }
        }
    }
}
