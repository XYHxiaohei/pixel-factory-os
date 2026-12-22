-- ============================================================
-- Pixel Factory OS - Standalone Vault Terminal Configuration (vault_config.lua)
-- Place in the root of your secondary vault computer alongside factory_vault.lua.
-- Click [Refresh] on screen after editing to hot-reload.
-- ============================================================

return {
    -- false = Pure ASCII English (default, works without Unicode mod)
    -- true  = Chinese UI (requires "CC: Tweaked Unicode Support" mod)
    ENABLE_CN_UI        = false,
    CN_CHAR_WIDTH       = 2,
    WIRELESS_CHANNEL    = 6699,

    -- Monitor settings ("" = auto-pick first available monitor)
    MONITOR             = "",
    EXCLUDE_MONITORS    = {},       -- Add main factory monitor ID here if sharing a wired network
    MONITOR_TEXT_SCALE  = 0.5,

    -- Shared output/pickup chest & optional auto-intake chest
    IO_CHEST            = "",
    INPUT_CHEST         = "",
    INTAKE_INTERVAL     = 2,

    -- Create 6.0 Packager buffer chests -> auto-forward to IO_CHEST
    PACKAGER_BUFFERS    = {},
    PACKAGER_TARGET     = "",       -- "" = forward to IO_CHEST
    PACKAGER_INTERVAL   = 0.5,

    -- Background refresh & boiler auto-feeder intervals (seconds)
    AUTO_REFRESH_SEC    = 10,
    BOILER_INTERVAL     = 5,

    -- Leave {} to auto-scan all connected storages and fluid tanks
    STORAGES            = {},
    FLUID_TANKS         = {},

    -- Create Stressometers, Speedometers & Speed Controllers
    STRESSOMETERS       = {},
    SPEEDOMETERS        = {},
    SPEED_CONTROLLERS   = {},

    -- Create 6.0 Express Delivery Addresses
    EXPRESS_ADDRESSES   = { "Base", "Quarry", "Dock", "Warehouse" },

    -- Boiler & Diesel Generator auto-feeder
    BOILER_FUEL_CHESTS  = {},
    BOILER_DEFAULT_FUELS = {
        "minecraft:coal",
        "minecraft:charcoal",
    },
    BOILER_FLUID_TANKS  = {},
    BOILER_DEFAULT_FLUIDS = {
        "createdieselgenerators:biodiesel",
        "createdieselgenerators:diesel",
        "createdieselgenerators:gasoline",
        "minecraft:lava",
    },

    -- Passive-line redstone threshold switches
    REDSTONE_RULES = {
        -- { name = "圆石产线", en = "Cobble Gen", item = "minecraft:cobblestone", min = 256, stopAt = 512, target = "redstone_relay_0:left", invert = false },
    },

    -- Low-stock alert thresholds
    STOCK_ALERTS = {
        ["minecraft:iron_ingot"]   = 64,
        ["minecraft:copper_ingot"] = 64,
        ["create:zinc_ingot"]      = 32,
        ["minecraft:gold_ingot"]   = 32,
        ["minecraft:redstone"]     = 64,
        ["minecraft:coal"]         = 64,
        ["minecraft:andesite"]     = 128,
    },

    -- Preset builder loadout kits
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

    -- Exclude factory workstation peripherals on a shared wired network
    EXCLUDE_PERIPHERALS = {},
}
