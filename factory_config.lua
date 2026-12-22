-- ============================================================
-- Pixel Factory OS · Hardware & Workstation Configuration (factory_config.lua)
-- 万能自动加工中心 · 独立硬件与工位位置配置文件
--
-- How to find peripheral IDs / 如何获取外设 ID：
--   Connect machines via Wired Modems + Networking Cables, then right-click
--   the Wired Modem on each block (it prints the ID in chat, e.g. "create:depot_0"),
--   or run `peripherals` in the ComputerCraft terminal.
--   Leave any unused station as "" to disable it.
--   After editing, click [Refresh] on the main monitor to hot-reload (no reboot needed).
-- ============================================================

return {
    -- [UI Language & Wireless / 界面语言与无线频道]
    -- false = Pure ASCII English (default, works on ALL modpacks with zero garbled text)
    -- true  = Chinese UI (requires the "CC: Tweaked Unicode Support" mod)
    ENABLE_CN_UI        = true,
    CN_CHAR_WIDTH       = 2,      -- Width per CJK char when ENABLE_CN_UI = true (2 = full-width)
    WIRELESS_CHANNEL    = 6699,   -- Wireless/Ender Modem channel shared with factory_pad.lua (0-65535)

    -- [Storage & Fluid Tanks / 仓储与流体储罐]
    -- Leave as {} to auto-scan all connected vaults, chests, barrels, drawers & fluid tanks.
    -- 保持空表 {} 即可自动扫描网线上的保险库/箱子/抽屉和流体储罐（已自动屏蔽加工机器）
    STORAGE        = {},
    FLUID_TANKS    = {},

    -- [Create Stressometers, Speedometers & Speed Controllers / 机械动力应力计、转速计与转速控制器]
    -- Leave as {} to auto-scan all connected gauges & Rotation Speed Controllers on the wired network.
    -- Optional custom labels: { { id = "Create_RotationSpeedController_0", label = "主轴" } }
    STRESSOMETERS     = { "Create_Stressometer_1" },
    SPEEDOMETERS      = { "Create_Speedometer_1" },
    SPEED_CONTROLLERS = {},       -- 留空 {} 自动扫描网线上所有转速控制器

    -- [Monitors / 多屏分显设置]
    MONITOR_MAIN   = "monitor_3", -- Main control monitor ID (e.g. "monitor_0"); "" = auto-pick 1st monitor
    MONITOR_VAULT  = "nil",       -- Secondary vault/fluid monitor ID ("nil"/"none" = disabled, handled by Vault PC #3)

    -- [External Dedicated Vault Node / 独立副屏仓库电脑减负模式]
    -- true = 打包机缓冲秒传、自动入库箱、锅炉自动补料、红石阈值产线、高频仓检均已交给独立仓库电脑 (3号机)，
    --        1 号主控机只专注生产加工、配方检索、购物车与无线主机服务，大幅降低主控卡顿！
    -- false = 单机模式（由 1 号机自己负责全部后台仓储任务）
    EXTERNAL_VAULT_NODE = true,

    -- [Output & Auto-Intake Chests / 出货箱与自动入库箱]
    OUTPUT_CHEST   = "minecraft:barrel_7", -- Output chest/barrel for finished orders & kits
    INPUT_CHEST    = "minecraft:barrel_6",                   -- Optional auto-intake dump chest/barrel; "" = disabled
    INTAKE_INTERVAL = 2,                   -- Auto-intake polling interval in seconds / 入库箱轮询间隔（秒）

    -- [Create 6.0 Packager Buffer Instant Relay / 打包机出口缓冲容器 -> 指定取货箱秒传]
    -- 把每个仓库打包机出口接网线的缓冲木桶/箱子/置物台 ID 填进下面列表（可填多个，系统会自动排除它们不当成主仓库）：
    PACKAGER_BUFFERS  = { "minecraft:barrel_9" },
    PACKAGER_TARGET   = "",  -- 留空 "" = 默认秒传到上面的 OUTPUT_CHEST (minecraft:barrel_0)；也可填单独的取货箱或拆包打包机 ID
    PACKAGER_INTERVAL = 0.5, -- 缓冲容器扫描转运间隔（秒）

    -- [Create 6.0 Express Delivery Addresses / 机械动力 6.0 速递收货地址（蛙港/邮箱名称）]
    -- 把下面引号里的名字改成你实际的货物蛙港/邮箱名，保存后在屏幕点【刷新】即可热重载
    EXPRESS_ADDRESSES = { "工地", "宿舍", "停机坪", "仓库" },

    -- [Core Depot Workstations / 台面核心工位]
    DEPOT_DEPLOYER = "create:depot_14",     -- Depot directly under the Mechanical Deployer
    DEPLOYER       = "create:deployer_3",  -- Mechanical Deployer itself
    DEPOT_PRESS    = "create:depot_13",     -- Depot under the Mechanical Press
    DEPOT_SPOUT    = "create:depot_16",     -- Depot under the Spout
    SPOUT          = "create:spout_2",     -- Spout itself

    -- [Basin Workstations & Blaze Burners / 工作盆工位与烈焰人燃烧室]
    BASIN_COMPACT  = "create:basin_3",
    BURNER_COMPACT = "createaddition:liquid_blaze_burner_3",
    BASIN_MIXER    = "create:basin_4",
    BURNER_MIXER   = "createaddition:liquid_blaze_burner_4",

    -- [Encased Fan Bulk Processing Depots / 四个鼓风粒子加工置物台]
    DEPOT_WASH     = "create:depot_17",     -- Bulk Washing depot (Water / 鼓风水洗)
    DEPOT_SMELT    = "create:depot_18",     -- Bulk Blasting depot (Lava / 鼓风熔炼)
    DEPOT_SMOKE    = "create:depot_19",     -- Bulk Smoking depot (Campfire/Fire / 鼓风烟熏)
    DEPOT_HAUNT    = "create:depot_20",     -- Bulk Haunting depot (Soul Fire / 鼓风缠魂)

    -- [Crushing Wheels & Mechanical Saw / 粉碎轮与动力锯]
    CRUSHER_IN     = "create:crushing_wheel_controller_1",
    CRUSHER_OUT    = "minecraft:barrel_8",
    SAW_IN         = "create:saw_1",
    SAW_OUT        = "create:basin_3",

    -- [5x5 Mechanical Crafter Array / 5x5 动力合成器阵列]
    -- Fill each slot from top-to-bottom (row 1..5), left-to-right (col 1..5).
    CRAFTER_GRID = {
        { "create:mechanical_crafter_62", "create:mechanical_crafter_63", "create:mechanical_crafter_64", "create:mechanical_crafter_65", "create:mechanical_crafter_66" }, -- Row 1 (top,    col 1..5)
        { "create:mechanical_crafter_57", "create:mechanical_crafter_58", "create:mechanical_crafter_59", "create:mechanical_crafter_60", "create:mechanical_crafter_61" }, -- Row 2 (        col 1..5)
        { "create:mechanical_crafter_52", "create:mechanical_crafter_53", "create:mechanical_crafter_54", "create:mechanical_crafter_55", "create:mechanical_crafter_56" }, -- Row 3 (middle, col 1..5)
        { "create:mechanical_crafter_47",  "create:mechanical_crafter_48",  "create:mechanical_crafter_49",  "create:mechanical_crafter_50",  "create:mechanical_crafter_51"  }, -- Row 4 (        col 1..5)
        { "create:mechanical_crafter_42",  "create:mechanical_crafter_43",  "create:mechanical_crafter_44",  "create:mechanical_crafter_45",  "create:mechanical_crafter_46"  }, -- Row 5 (bottom, col 1..5)
    },
    CRAFTER_OUT            = "create:depot_21",  -- Output depot/chest at the end of the Crafter chain
    CRAFTER_REDSTONE_RELAY = "redstone_relay_4", -- Optional wired Redstone Relay ID; "" = use computer side
    CRAFTER_REDSTONE_SIDE  = "top",              -- Redstone pulse side to trigger crafting

    -- [Blaze Burner Fuel Settings / 烈焰人燃料设置]
    USE_BURNER_FLUID = true,               -- true = pump lava via fluid tank; false = feed solid coal/blaze cake
    BURNER_FLUID     = "minecraft:lava",
    BURNER_FLUID_MB  = 100,
    FUEL_HEATED      = "minecraft:coal",
    FUEL_SUPERHEATED = "create:blaze_cake",

    -- [Boiler & Diesel Generator Auto-Feeder / 锅炉与柴油发电机后台自动供料]
    -- 填入接了有线调制解调器的燃料缓冲箱/储罐外设名（系统会自动屏蔽它们，不会当成总仓抽走燃料）
    -- 固体燃料箱支持简写 "minecraft:barrel_5"，或完整写法自定义燃料表与阈值：
    --   { target = "minecraft:barrel_5", items = { "createdieselgenerators:chip_wood_block", "minecraft:coal" }, min = 32, targetQty = 128, onlyWhenRunning = false }
    BOILER_FUEL_CHESTS = {"minecraft:barrel_2"},
    BOILER_DEFAULT_FUELS = {
        "createdieselgenerators:chip_wood_block",
},
    -- 液体动力缓存罐支持简写 "create:fluid_tank_2"，或完整写法：
    --   { target = "create:fluid_tank_2", fluids = { "createdieselgenerators:biodiesel", "createdieselgenerators:diesel", "minecraft:lava" }, minMb = 2000, targetMb = 8000, onlyWhenRunning = false }
    BOILER_FLUID_TANKS = {"createpropulsion:liquid_burner_block_entity_0","createpropulsion:liquid_burner_block_entity_1","createpropulsion:liquid_burner_block_entity_2","createpropulsion:liquid_burner_block_entity_3","createpropulsion:liquid_burner_block_entity_4","createpropulsion:liquid_burner_block_entity_5","create:fluid_tank_6"},
    BOILER_DEFAULT_FLUIDS = {
        "createdieselgenerators:biodiesel",
        "createdieselgenerators:diesel",
        "createdieselgenerators:gasoline",
        "minecraft:lava",
    },

    -- [Voice & Flap Display Integration / 语音与翻牌屏联动]
    ENABLE_VOICE        = true,            -- Lingua Peripherals / ChatBox voice announcements
    VOICE_RADIUS        = 48,
    VOICE_COOLDOWN      = 15,
    ENABLE_FLAP_DISPLAY = true,            -- Auto-sync order status to Create Display Boards

    -- [Runtime & Batch Parameters / 运行与批量参数]
    BATCH_SIZE          = 16,
    POLL_INTERVAL       = 0.05,
    DEFAULT_TARGET      = 16,
    AUTO_CHECK_INTERVAL = 5,
    LOW_FLUID_PCT       = 15,

    -- [Low-Stock Alerts / 原矿与耗材低库存警戒线]
    -- Highlights low items on the vault monitor and Pocket Pad; can also be toggled in-game.
    STOCK_ALERTS = {
        ["minecraft:iron_ingot"]   = 64,
        ["minecraft:copper_ingot"] = 64,
        ["create:zinc_ingot"]      = 32,
        ["minecraft:gold_ingot"]   = 32,
        ["minecraft:redstone"]     = 64,
        ["minecraft:coal"]         = 64,
        ["minecraft:andesite"]     = 128
    },

    -- [Passive-Line Redstone Switches / 被动产线红石开关（库存阈值自动启停）]
    -- Turns a farm/line ON when stock < min, and OFF when stock >= stopAt (hysteresis).
    -- target formats:
    --   1. Computer side: "top" | "bottom" | "left" | "right" | "front" | "back"
    --   2. Wired Redstone Relay (CC 1.21.1): "redstone_relay_0:top"
    -- invert = false : outputs high redstone when low on stock (active-high switch)
    -- invert = true  : outputs low redstone when low on stock (ideal for Create Clutch!)
    REDSTONE_RULES = {
        -- Uncomment and replace target with your computer side or redstone_relay ID:
        -- { name = "刷铁产线", en = "Iron Line",  item = "minecraft:iron_ingot",  min = 128, stopAt = 256, target = "back",                 invert = true  },
        -- { name = "刷金产线", en = "Gold Line",  item = "minecraft:gold_ingot",  min = 64,  stopAt = 192, target = "redstone_relay_0:top", invert = true  },
        { name = "圆石产线", en = "Cobble Gen", item = "minecraft:cobblestone", min = 256, stopAt = 512, target = "redstone_relay_3:left", invert = false },
    },

    -- [Builder Loadout Presets / 施工套装预设]
    -- One-click withdraw to OUTPUT_CHEST from Vault Monitor or Pocket Pad.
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
