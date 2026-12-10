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
    ENABLE_CN_UI        = false,
    CN_CHAR_WIDTH       = 2,      -- Width per CJK char when ENABLE_CN_UI = true (2 = full-width)
    WIRELESS_CHANNEL    = 6699,   -- Wireless/Ender Modem channel shared with factory_pad.lua (0-65535)

    -- [Storage & Fluid Tanks / 仓储与流体储罐]
    -- Leave as {} to auto-scan all connected vaults, chests, barrels, drawers & fluid tanks.
    -- 保持空表 {} 即可自动扫描网线上的保险库/箱子/抽屉和流体储罐（已自动屏蔽加工机器）
    STORAGE        = {},
    FLUID_TANKS    = {},

    -- [Create Stressometers, Speedometers & Speed Controllers / 机械动力应力计、转速计与转速控制器]
    -- Leave as {} to auto-scan all connected gauges & Rotation Speed Controllers on the wired network.
    -- Optional custom labels: { { id = "Create_RotationSpeedController_0", label = "Main Shaft" } }
    STRESSOMETERS     = {},
    SPEEDOMETERS      = {},
    SPEED_CONTROLLERS = {},

    -- [Monitors / 多屏分显设置]
    MONITOR_MAIN   = "",          -- Main control monitor ID (e.g. "monitor_0"); "" = auto-pick 1st monitor
    MONITOR_VAULT  = "",          -- Secondary vault/fluid monitor ID (e.g. "monitor_1"); "" = auto-pick 2nd

    -- [Output & Auto-Intake Chests / 出货箱与自动入库箱]
    OUTPUT_CHEST   = "",          -- Output chest/barrel for finished orders & kits (e.g. "minecraft:barrel_0")
    INPUT_CHEST    = "",          -- Optional auto-intake dump chest/barrel; "" = disabled
    INTAKE_INTERVAL = 2,          -- Auto-intake polling interval in seconds / 入库箱轮询间隔（秒）

    -- [Create 6.0 Express Delivery Addresses / 机械动力 6.0 速递收货地址（蛙港/邮箱名称）]
    -- 填写你的货物蛙港 / 邮箱地址，修改后在屏幕点【刷新】即可热重载生效，更新代码不会被覆盖
    EXPRESS_ADDRESSES = { "工地", "宿舍", "停机坪", "仓库" },

    -- [Core Depot Workstations / 台面核心工位]
    DEPOT_DEPLOYER = "",          -- Depot directly under the Mechanical Deployer (e.g. "create:depot_1")
    DEPLOYER       = "",          -- Mechanical Deployer itself (e.g. "create:deployer_0")
    DEPOT_PRESS    = "",          -- Depot under the Mechanical Press (e.g. "create:depot_0")
    DEPOT_SPOUT    = "",          -- Depot under the Spout (e.g. "create:depot_4")
    SPOUT          = "",          -- Spout itself (e.g. "create:spout_0")

    -- [Basin Workstations & Blaze Burners / 工作盆工位与烈焰人燃烧室]
    BASIN_COMPACT  = "",          -- Compacting Basin under Mechanical Press (e.g. "create:basin_0")
    BURNER_COMPACT = "",          -- Blaze Burner under Compacting Basin (e.g. "createaddition:liquid_blaze_burner_0")
    BASIN_MIXER    = "",          -- Mixing Basin under Mechanical Mixer (e.g. "create:basin_1")
    BURNER_MIXER   = "",          -- Blaze Burner under Mixing Basin (e.g. "createaddition:liquid_blaze_burner_1")

    -- [Encased Fan Bulk Processing Depots / 四个鼓风粒子加工置物台]
    DEPOT_WASH     = "",          -- Bulk Washing depot (Water / 鼓风水洗)
    DEPOT_SMELT    = "",          -- Bulk Blasting depot (Lava / 鼓风熔炼)
    DEPOT_SMOKE    = "",          -- Bulk Smoking depot (Campfire/Fire / 鼓风烟熏)
    DEPOT_HAUNT    = "",          -- Bulk Haunting depot (Soul Fire / 鼓风缠魂)

    -- [Crushing Wheels & Mechanical Saw / 粉碎轮与动力锯]
    CRUSHER_IN     = "",          -- Chute/funnel feeding into Crushing Wheels (e.g. "create:chute_0")
    CRUSHER_OUT    = "",          -- Output depot/chest catching crushed items (e.g. "create:depot_9")
    SAW_IN         = "",          -- Mechanical Saw or input chute/belt (e.g. "create:saw_0")
    SAW_OUT        = "",          -- Output depot/chest catching sawed items (e.g. "create:depot_10")

    -- [5x5 Mechanical Crafter Array / 5x5 动力合成器阵列]
    -- Fill each slot from top-to-bottom (row 1..5), left-to-right (col 1..5).
    -- Example: "create:mechanical_crafter_0". Leave unused slots as "".
    CRAFTER_GRID = {
        { "", "", "", "", "" },   -- Row 1 (top,    col 1..5)
        { "", "", "", "", "" },   -- Row 2 (        col 1..5)
        { "", "", "", "", "" },   -- Row 3 (middle, col 1..5)
        { "", "", "", "", "" },   -- Row 4 (        col 1..5)
        { "", "", "", "", "" },   -- Row 5 (bottom, col 1..5)
    },
    CRAFTER_OUT            = "",  -- Output depot/chest at the end of the Crafter chain (e.g. "create:depot_16")
    CRAFTER_REDSTONE_RELAY = "",  -- Optional wired Redstone Relay ID (e.g. "redstone_relay_0"); "" = use computer side
    CRAFTER_REDSTONE_SIDE  = "",  -- Redstone pulse side to trigger crafting ("top"|"bottom"|"left"|"right"|"front"|"back"; "" = off)

    -- [Blaze Burner Fuel Settings / 烈焰人燃料设置]
    USE_BURNER_FLUID = true,               -- true = pump lava via fluid tank; false = feed solid coal/blaze cake
    BURNER_FLUID     = "minecraft:lava",
    BURNER_FLUID_MB  = 100,
    FUEL_HEATED      = "minecraft:coal",
    FUEL_SUPERHEATED = "create:blaze_cake",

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
        -- { name = "圆石产线", en = "Cobble Gen", item = "minecraft:cobblestone", min = 256, stopAt = 512, target = "redstone_relay_1:top", invert = false },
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
