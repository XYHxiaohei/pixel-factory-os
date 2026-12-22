-- ============================================================
-- Monet Kitchen OS - Hardware & Delivery Configuration (kitchen_config.lua)
-- Click [Refresh] on the main screen after editing to hot-reload.
-- Note: Stations bound directly from the in-game [Stations] page override this file.
-- ============================================================

return {
    -- false = Pure ASCII English (default, works without Unicode mod)
    -- true  = Chinese UI (requires "CC: Tweaked Unicode Support" mod)
    ENABLE_CN_UI        = false,
    CN_CHAR_WIDTH       = 2,
    MONITOR             = "",       -- "" = auto-pick any connected monitor
    MONITOR_TEXT_SCALE  = 0.5,

    -- Output serving chest & optional auto-intake chest
    SERVE_CHEST         = "",
    INPUT_CHEST         = "",
    INTAKE_INTERVAL     = 3,

    -- Create 6.0 Packager express delivery addresses
    EXPRESS_ADDRESSES   = { "Base", "Quarry", "Dock", "Warehouse" },
    PACKAGER_BUFFERS    = {},
    PACKAGER_TARGET     = "",
    PACKAGER_INTERVAL   = 0.8,

    -- Background patrol & default order quantity
    AUTO_CHECK_INTERVAL = 8,
    DEFAULT_TARGET      = 8,
    COOK_TIMEOUT        = 45,
    POLL_INTERVAL       = 0.30,
    AUTO_REFRESH_SEC    = 12,

    -- Leave {} to auto-scan all connected barrels/chests/vaults/fridges
    STORAGES            = {},
    EXCLUDE_PERIPHERALS = {},

    -- Optional manual override for cooking stations
    STATIONS            = {},
}
