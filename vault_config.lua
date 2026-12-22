-- ============================================================
-- Pixel Factory OS · 独立副屏仓库控制机配置 (vault_config.lua)
-- 放置于 3 号副屏仓库电脑根目录；修改后在屏幕点【刷新】即可热重载
-- 已接管主电脑 (1号机) 的全部仓储后台任务：
--   1. 打包机出口缓冲秒传 (barrel_4 -> barrel_0)
--   2. 自动入库箱扫入主仓 (barrel_5 -> 主仓)
--   3. 锅炉/柴油机固体+液体自动补料 (barrel_2 + 7个液燃/储罐)
--   4. 被动产线红石阈值开关 (圆石产线 redstone_relay_3:left)
--   5. 低库存警戒 / Create 6.0 速递 / 仓库理仓 / 流体 / 动力调速 / 套组
-- ============================================================

return {
    ENABLE_CN_UI        = true,
    CN_CHAR_WIDTH       = 2,
    WIRELESS_CHANNEL    = 6699,

    -- 显示器：留空自动选副屏，并强制排除 1 号主控机的大屏 monitor_0
    MONITOR             = "monitor_4",
    EXCLUDE_MONITORS    = { "monitor_3" },
    MONITOR_TEXT_SCALE  = 0.5,

    -- 共享出货/取货木桶 & 自动入库箱
    IO_CHEST            = "minecraft:barrel_7",
    INPUT_CHEST         = "minecraft:barrel_6",
    INTAKE_INTERVAL     = 2,

    -- Create 6.0 打包机出口缓冲容器 -> 自动秒传到 IO_CHEST (minecraft:barrel_0)
    PACKAGER_BUFFERS    = { "minecraft:barrel_9" },
    PACKAGER_TARGET     = "", -- 留空默认传到 IO_CHEST
    PACKAGER_INTERVAL   = 0.5,

    -- 后台刷新 & 锅炉补料周期（秒）
    AUTO_REFRESH_SEC    = 10,
    BOILER_INTERVAL     = 5,

    -- 仓储与储罐留空 {} 自动扫描网线（下方 EXCLUDE_PERIPHERALS 已屏蔽所有加工工位与缓冲容器）
    STORAGES            = {},
    FLUID_TANKS         = {},

    -- 机械动力应力计、转速计与转速控制器
    STRESSOMETERS       = { "Create_Stressometer_0" },
    SPEEDOMETERS        = { "Create_Speedometer_0" },
    SPEED_CONTROLLERS   = {},

    -- Create 6.0 速递收货地址（蛙港/邮箱名）
    EXPRESS_ADDRESSES   = { "工地", "宿舍", "停机坪", "仓库" },

    -- 锅炉与柴油发电机后台自动补料（已从 1 号机迁入）
    BOILER_FUEL_CHESTS  = { "minecraft:barrel_2" },
    BOILER_DEFAULT_FUELS = {
        "createdieselgenerators:chip_wood_block",
    },
    BOILER_FLUID_TANKS  = {
        "createpropulsion:liquid_burner_block_entity_0",
        "createpropulsion:liquid_burner_block_entity_1",
        "createpropulsion:liquid_burner_block_entity_2",
        "createpropulsion:liquid_burner_block_entity_3",
        "createpropulsion:liquid_burner_block_entity_4",
        "createpropulsion:liquid_burner_block_entity_5",
        "create:fluid_tank_6",
    },
    BOILER_DEFAULT_FLUIDS = {
        "createdieselgenerators:biodiesel",
        "createdieselgenerators:diesel",
        "createdieselgenerators:gasoline",
        "minecraft:lava",
    },

    -- 被动产线红石阈值开关（已从 1 号机迁入）
    REDSTONE_RULES = {
        { name = "圆石产线", en = "Cobble Gen", item = "minecraft:cobblestone", min = 256, stopAt = 512, target = "redstone_relay_3:left", invert = false },
    },

    -- 低库存警戒线
    STOCK_ALERTS = {
        ["minecraft:iron_ingot"]   = 64,
        ["minecraft:copper_ingot"] = 64,
        ["create:zinc_ingot"]      = 32,
        ["minecraft:gold_ingot"]   = 32,
        ["minecraft:redstone"]     = 64,
        ["minecraft:coal"]         = 64,
        ["minecraft:andesite"]     = 128,
    },

    -- 预设施工套装
    LOADOUT_PRESETS = {
        {
            name = "动力传动包", en = "Kinetic Kit",
            items = {
                { "create:shaft", 32 },
                { "create:cogwheel", 16 },
                { "create:large_cogwheel", 8 },
                { "create:gearbox", 4 },
                { "create:encased_chain_drive", 8 },
                { "create:wrench", 1 },
            },
        },
        {
            name = "传送带物流包", en = "Logistics Kit",
            items = {
                { "create:belt_connector", 16 },
                { "create:andesite_funnel", 8 },
                { "create:brass_funnel", 4 },
                { "create:chute", 8 },
                { "create:depot", 4 },
            },
        },
        {
            name = "流体管道包", en = "Fluid Kit",
            items = {
                { "create:fluid_pipe", 32 },
                { "create:mechanical_pump", 4 },
                { "create:fluid_tank", 8 },
                { "create:fluid_valve", 4 },
                { "create:wrench", 1 },
            },
        },
        {
            name = "建筑基础包", en = "Builder Kit",
            items = {
                { "minecraft:torch", 64 },
                { "minecraft:scaffolding", 64 },
                { "minecraft:cobblestone", 64 },
                { "minecraft:oak_planks", 64 },
            },
        },
    },

    -- 严格排除 1 号主控机的全部加工工位与专用容器，避免被误认为主仓库/主液罐
    EXCLUDE_PERIPHERALS = {
        "minecraft:barrel_0",
        "minecraft:barrel_2",
        "minecraft:barrel_4",
        "minecraft:barrel_5",
        "create:fluid_tank_6",
        "createpropulsion:liquid_burner_block_entity_0",
        "createpropulsion:liquid_burner_block_entity_1",
        "createpropulsion:liquid_burner_block_entity_2",
        "createpropulsion:liquid_burner_block_entity_3",
        "createpropulsion:liquid_burner_block_entity_4",
        "createpropulsion:liquid_burner_block_entity_5",
        "create:depot_1", "create:depot_2", "create:depot_3", "create:depot_5",
        "create:depot_6", "create:depot_7", "create:depot_8", "create:depot_9", "create:depot_12",
        "create:deployer_2", "create:spout_1",
        "create:basin_1", "create:basin_2",
        "createaddition:liquid_blaze_burner_0", "createaddition:liquid_blaze_burner_1",
        "create:crushing_wheel_controller_0", "create:chute_0", "create:saw_0",
        "create:mechanical_crafter_0",  "create:mechanical_crafter_1",  "create:mechanical_crafter_2",  "create:mechanical_crafter_3",  "create:mechanical_crafter_4",
        "create:mechanical_crafter_5",  "create:mechanical_crafter_6",  "create:mechanical_crafter_7",  "create:mechanical_crafter_8",  "create:mechanical_crafter_9",
        "create:mechanical_crafter_10", "create:mechanical_crafter_11", "create:mechanical_crafter_12", "create:mechanical_crafter_13", "create:mechanical_crafter_14",
        "create:mechanical_crafter_15", "create:mechanical_crafter_16", "create:mechanical_crafter_17", "create:mechanical_crafter_18", "create:mechanical_crafter_19",
        "create:mechanical_crafter_20", "create:mechanical_crafter_21", "create:mechanical_crafter_22", "create:mechanical_crafter_23", "create:mechanical_crafter_24",
    },
}
