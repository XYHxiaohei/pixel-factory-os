-- ============================================================
-- Pixel Factory OS - Hardware & Workstation Configuration (factory_config.lua)
--
-- How to find peripheral IDs:
--   Connect machines via Wired Modems + Networking Cables, then right-click
--   the Wired Modem on each block (it prints the ID in chat, e.g. "create:depot_0"),
--   or run `peripherals` in the ComputerCraft terminal.
--   Leave any unused station as "" to disable it.
--   After editing, click [Refresh] on the main monitor to hot-reload (no reboot needed).
-- ============================================================

return {
    -- [UI Language & Wireless]
    -- false = Pure ASCII English (default, works on ALL modpacks without Unicode mod)
    -- true  = Chinese UI (requires the "CC: Tweaked Unicode Support" mod)
    ENABLE_CN_UI        = false,
    CN_CHAR_WIDTH       = 2,      -- Width per CJK char when ENABLE_CN_UI = true (2 = full-width)
    WIRELESS_CHANNEL    = 6699,   -- Wireless/Ender Modem channel shared with factory_pad.lua (0-65535)

    -- [Storage & Fluid Tanks]
    -- Leave as {} to auto-scan all connected vaults, chests, barrels, drawers & fluid tanks.
    STORAGE        = {},
    FLUID_TANKS    = {},

    -- [Create Stressometers, Speedometers & Speed Controllers]
    -- Leave as {} to auto-scan all connected gauges & Rotation Speed Controllers on the network.
    STRESSOMETERS     = {},
    SPEEDOMETERS      = {},
    SPEED_CONTROLLERS = {},

    -- [Monitors]
    MONITOR_MAIN   = "",          -- Main control monitor ID (e.g. "monitor_0"); "" = auto-pick 1st monitor
    MONITOR_VAULT  = "nil",       -- Secondary vault monitor ID ("nil"/"none" = disabled)

    -- [External Dedicated Vault Node]
    -- false = Standalone single-host mode (default; handles all background storage tasks)
    -- true  = Offload vault tasks (packager relay, auto-intake, boiler feeder, redstone rules)
    --         to a separate computer running factory_vault.lua
    EXTERNAL_VAULT_NODE = false,

    -- [Output & Auto-Intake Chests]
    OUTPUT_CHEST    = "",         -- Output chest/barrel for finished orders & kits (e.g. "minecraft:barrel_0")
    INPUT_CHEST     = "",         -- Optional auto-intake dump chest/barrel; "" = disabled
    INTAKE_INTERVAL = 2,          -- Auto-intake polling interval in seconds

    -- [Create 6.0 Packager Buffer Instant Relay]
    -- Add packager exit buffer chests/barrels here (auto-excluded from main storage).
    PACKAGER_BUFFERS  = {},
    PACKAGER_TARGET   = "",       -- "" = forward to OUTPUT_CHEST
    PACKAGER_INTERVAL = 0.5,      -- Buffer scan interval in seconds

    -- [Create 6.0 Express Delivery Addresses]
    EXPRESS_ADDRESSES = { "Base", "Quarry", "Dock", "Warehouse" },

    -- [Core Depot Workstations]
    DEPOT_DEPLOYER = "",          -- Depot directly under the Mechanical Deployer
    DEPLOYER       = "",          -- Mechanical Deployer itself
    DEPOT_PRESS    = "",          -- Depot under the Mechanical Press
    DEPOT_SPOUT    = "",          -- Depot under the Spout
    SPOUT          = "",          -- Spout itself

    -- [Basin Workstations & Blaze Burners]
    BASIN_COMPACT  = "",
    BURNER_COMPACT = "",
    BASIN_MIXER    = "",
    BURNER_MIXER   = "",

    -- [Encased Fan Bulk Processing Depots]
    DEPOT_WASH     = "",          -- Bulk Washing depot (Water)
    DEPOT_SMELT    = "",          -- Bulk Blasting depot (Lava)
    DEPOT_SMOKE    = "",          -- Bulk Smoking depot (Campfire/Fire)
    DEPOT_HAUNT    = "",          -- Bulk Haunting depot (Soul Fire)

    -- [Crushing Wheels & Mechanical Saw]
    CRUSHER_IN     = "",
    CRUSHER_OUT    = "",
    SAW_IN         = "",
    SAW_OUT        = "",

    -- [5x5 Mechanical Crafter Array]
    -- Fill each slot from top-to-bottom (row 1..5), left-to-right (col 1..5).
    -- Leave empty tables {} if not built yet.
    CRAFTER_GRID = {
        { "", "", "", "", "" }, -- Row 1 (top)
        { "", "", "", "", "" }, -- Row 2
        { "", "", "", "", "" }, -- Row 3 (middle)
        { "", "", "", "", "" }, -- Row 4
        { "", "", "", "", "" }, -- Row 5 (bottom)
    },
    CRAFTER_OUT            = "",    -- Output depot/chest at the end of the Crafter chain
    CRAFTER_REDSTONE_RELAY = "",    -- Optional wired Redstone Relay ID; "" = use computer side
    CRAFTER_REDSTONE_SIDE  = "top", -- Redstone pulse side to trigger crafting

    -- [Blaze Burner Fuel Settings]
    USE_BURNER_FLUID = true,        -- true = pump lava via fluid tank; false = solid coal/blaze cake
    BURNER_FLUID     = "minecraft:lava",
    BURNER_FLUID_MB  = 100,
    FUEL_HEATED      = "minecraft:coal",
    FUEL_SUPERHEATED = "create:blaze_cake",

    -- [Boiler & Diesel Generator Auto-Feeder]
    -- Solid fuel buffer chests (auto-excluded from main storage).
    BOILER_FUEL_CHESTS = {},
    BOILER_DEFAULT_FUELS = {
        "minecraft:coal",
        "minecraft:charcoal",
    },
    -- Liquid fuel tanks/burners (auto-excluded from main storage).
    BOILER_FLUID_TANKS = {},
    BOILER_DEFAULT_FLUIDS = {
        "createdieselgenerators:biodiesel",
        "createdieselgenerators:diesel",
        "createdieselgenerators:gasoline",
        "minecraft:lava",
    },

    -- [Voice & Flap Display Integration]
    ENABLE_VOICE        = true,     -- Lingua Peripherals / ChatBox voice announcements
    VOICE_RADIUS        = 48,
    VOICE_COOLDOWN      = 15,
    ENABLE_FLAP_DISPLAY = true,     -- Auto-sync order status to Create Display Boards

    -- [Runtime & Batch Parameters]
    BATCH_SIZE          = 16,
    POLL_INTERVAL       = 0.05,
    DEFAULT_TARGET      = 16,
    AUTO_CHECK_INTERVAL = 5,
    LOW_FLUID_PCT       = 15,

    -- [Low-Stock Alerts]
    STOCK_ALERTS = {
        ["minecraft:iron_ingot"]   = 64,
        ["minecraft:copper_ingot"] = 64,
        ["create:zinc_ingot"]      = 32,
        ["minecraft:gold_ingot"]   = 32,
        ["minecraft:redstone"]     = 64,
        ["minecraft:coal"]         = 64,
        ["minecraft:andesite"]     = 128,
    },

    -- [Passive-Line Redstone Switches]
    -- Turns a farm/line ON when stock < min, and OFF when stock >= stopAt (hysteresis).
    -- target formats:
    --   1. Computer side: "top" | "bottom" | "left" | "right" | "front" | "back"
    --   2. Wired Redstone Relay: "redstone_relay_0:top"
    REDSTONE_RULES = {
        -- { name = "刷铁产线", en = "Iron Line", item = "minecraft:iron_ingot", min = 128, stopAt = 256, target = "back", invert = true },
    },

    -- [Builder Loadout Presets]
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
}
