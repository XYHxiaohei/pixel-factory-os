-- ============================================================
-- 工厂模块化配方注册表（独立配置文件：factory_recipes.lua）
-- 说明：以后新增配方只需在这里复制粘贴，重启主程序即可生效！
-- 支持：M.press / M.deploy / M.spout / M.mix / M.compact
--       M.wash / M.smelt / M.smoke / M.haunt / M.crush / M.saw / M.sequence
-- ============================================================

local function registerRecipes(M)
    -- ----- 压板配方 (M.press) -----
    M.press("Golden Sheet",  "minecraft:gold_ingot",   "create:golden_sheet")
    M.press("Iron Sheet",    "minecraft:iron_ingot",   "create:iron_sheet")
    M.press("Copper Sheet",  "minecraft:copper_ingot", "create:copper_sheet")
    M.press("Brass Sheet",   "minecraft:brass_ingot",  "create:brass_sheet")

    -- ----- 单步机械手 (M.deploy) -----
    M.deploy("Andesite Casing", "minecraft:stripped_oak_log", "create:andesite_alloy", "create:andesite_casing")
    M.deploy("Brass Casing",    "minecraft:stripped_oak_log", "create:brass_ingot",    "create:brass_casing")
    M.deploy("Copper Casing",   "minecraft:stripped_oak_log", "create:copper_ingot",   "create:copper_casing")

    -- ----- 单步注液器 (M.spout) -----
    M.spout("Blaze Cake",  "create:blaze_cake_base", "create:blaze_cake",     "minecraft:lava",  250)
    M.spout("Mud",         "minecraft:dirt",         "minecraft:mud",         "minecraft:water", 250)
    M.spout("Milk Bucket", "minecraft:bucket",       "minecraft:milk_bucket", "minecraft:milk",  1000)

    -- ----- 搅拌工作盆 (M.mix) -----
    M.mix("Brass Ingot", {
        {"minecraft:copper_ingot", 1},
        {"create:zinc_ingot", 1}
    }, "create:brass_ingot", 2, "heated")
        M.mix("andesite_alloy", {
        {"minecraft:andesite", 1},
        {"minecraft:iron_nugget", 1}
    }, "create:andesite_alloy", 1)
        M.mix("Andesite", {
        {"minecraft:cobblestone", 1},
        {"minecraft:diorite", 1}
    }, "minecraft:andesite", 1)

    -- ----- 辊压工作盆 (M.compact) -----
    M.compact("Blaze Cake Base", {
        {"minecraft:egg", 1},
        {"minecraft:sugar", 1},
        {"create:cinder_flour", 1}
    }, "create:blaze_cake_base", 1)

    -- ----- 鼓风粒子工位 (M.wash / M.smelt / M.smoke / M.haunt) -----
    M.wash("Clay Ball",     "minecraft:sand",        "minecraft:clay_ball")
    M.smelt("Stone",        "minecraft:cobblestone", "minecraft:stone")
    M.smoke("Baked Potato", "minecraft:potato",      "minecraft:baked_potato")
    M.haunt("Soul Sand",    "minecraft:sand",        "minecraft:soul_sand")
    M.smelt("iron_ingot",   "minecraft:raw_iron",    "minecraft:iron_ingot")

    -- ----- 粉碎轮 & 动力锯 (M.crush / M.saw) -----
    M.crush("Obsidian Dust", "minecraft:obsidian",         "create:powdered_obsidian")
    M.crush("Cinder Flour",  "minecraft:netherrack",       "create:cinder_flour")
    M.saw("Stripped Oak",    "minecraft:oak_log",          "minecraft:stripped_oak_log", 1)
    M.saw("Oak Planks",      "minecraft:stripped_oak_log", "minecraft:oak_planks",       6)

    -- ----- 序列装配配方 (M.sequence) -----
    M.sequence({
        name       = "Precision Mech",
        base       = "create:golden_sheet",
        output     = "create:precision_mechanism",
        incomplete = "create:incomplete_precision_mechanism",
        outCount   = 1,
        loops      = 5,
        steps      = {
            { type = "deploy", item = "create:cogwheel" },
            { type = "deploy", item = "create:large_cogwheel" },
            { type = "deploy", item = "minecraft:iron_nugget" }
        }
    })

    M.sequence({
        name       = "Sturdy Sheet",
        base       = "create:powdered_obsidian",
        output     = "create:sturdy_sheet",
        incomplete = "create:unprocessed_obsidian_sheet",
        outCount   = 1,
        loops      = 1,
        steps      = {
            { type = "spout", fluid = "minecraft:lava", amount = 500 },
            { type = "press" },
            { type = "press" }
        }
    })

    M.sequence({
        name       = "Train Track",
        base       = "minecraft:smooth_stone_slab",
        output     = "create:track",
        incomplete = "create:incomplete_track",
        outCount   = 1,
        loops      = 1,
        steps      = {
            { type = "deploy", item = "minecraft:iron_nugget" },
            { type = "deploy", item = "minecraft:iron_nugget" },
            { type = "press" }
        }
    })

    -- [5x5 动力合成器示例：MC 原版 pattern + key 写法（3x3 配方写 3 行会自动居中！）]
    M.craft({
        name     = "Crushing Wheel",
        output   = "create:crushing_wheel",
        outCount = 2,
        pattern  = {
            " AAA ",
            "AAPAA",
            "APSPA",
            "AAPAA",
            " AAA ",
        },
        key = {
            A = "create:andesite_alloy",
            P = "minecraft:oak_planks",
            S = "minecraft:stone",
        }
    })
end

-- ============================================================

return registerRecipes
