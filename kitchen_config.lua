-- ============================================================
-- 莫奈智能厨房 · 独立硬件与外卖配置 (kitchen_config.lua)
-- 修改后在主屏右上角点【刷新】即可热重载，无需重启电脑
-- 注：在屏幕【工位】页点选绑定的投料/碗槽/出菜/出餐箱会优先于本文件生效
-- ============================================================

return {
    ENABLE_CN_UI        = true,
    CN_CHAR_WIDTH       = 2,
    MONITOR             = "",       -- 留空自动连接任意显示器
    MONITOR_TEXT_SCALE  = 0.5,

    -- 出餐箱与可选自动入库箱（留空则走【工位】页绑定或自动回冰箱）
    SERVE_CHEST         = "",
    INPUT_CHEST         = "",
    INTAKE_INTERVAL     = 3,

    -- 机械动力 6.0 打包机外卖速递收货地址（蛙港/邮箱名称）
    EXPRESS_ADDRESSES   = { "工地", "宿舍", "停机坪", "仓库" },
    PACKAGER_BUFFERS    = {},       -- 可选：打包机出口缓冲箱自动秒传
    PACKAGER_TARGET     = "",
    PACKAGER_INTERVAL   = 0.8,

    -- 被动常备餐巡检间隔（秒）与默认点单份数
    AUTO_CHECK_INTERVAL = 8,
    DEFAULT_TARGET      = 8,
    COOK_TIMEOUT        = 45,
    POLL_INTERVAL       = 0.30,
    AUTO_REFRESH_SEC    = 12,

    -- 手动指定冰箱列表 / 屏蔽外设（留空自动扫描网络内所有木桶/箱子/保险库/冰箱）
    STORAGES            = {},
    EXCLUDE_PERIPHERALS = {},

    -- 可选手动覆盖 6 大工位（通常直接在屏幕【工位】页一键绑定即可）
    STATIONS            = {},
}
