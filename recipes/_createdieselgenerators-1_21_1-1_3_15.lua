-- ============================================================
-- 独立模组配方包 · 共 56 条
-- 用法：放入 CC 电脑的 /recipes/ 文件夹（如 /recipes/my_mod.lua），重启即可自动合并！
-- ============================================================
return function(M)
    M.craft({
        name     = "Chemical Sprayer",
        output   = "createdieselgenerators:chemical_sprayer",
        outCount = 1,
        pattern  = {
            "     ",
            "AA   ",
            "BCDE ",
            "     ",
            "     ",
        },
        key = {
            A = "createdieselgenerators:kelp_handle",
            B = "create:precision_mechanism",
            C = "minecraft:copper_block",
            D = "minecraft:dried_kelp",
            E = "create:fluid_pipe",
        }
    })

    M.craft({
        name     = "Pumpjack Crank",
        output   = "createdieselgenerators:pumpjack_crank",
        outCount = 1,
        pattern  = {
            " ABA ",
            "  C  ",
            " ABA ",
            " DCD ",
            " ADA ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:iron_sheet",
            C = "create:shaft",
            D = "create:zinc_ingot",
        }
    })

    M.mix("Purple Cement", {
        {"minecraft:purple_concrete_powder", 1}
    }, "createdieselgenerators:purple_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("Gray Cement", {
        {"minecraft:gray_concrete_powder", 1}
    }, "createdieselgenerators:gray_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("Yellow Cement", {
        {"minecraft:yellow_concrete_powder", 1}
    }, "createdieselgenerators:yellow_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("Magenta Cement", {
        {"minecraft:magenta_concrete_powder", 1}
    }, "createdieselgenerators:magenta_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("Cyan Cement", {
        {"minecraft:cyan_concrete_powder", 1}
    }, "createdieselgenerators:cyan_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("Asphalt Block", {
        {"minecraft:gravel", 2},
        {"minecraft:sand", 2}
    }, "createdieselgenerators:asphalt_block", 4, "heated", {
        {"#c:crude_oil", 100}
    })

    M.mix("Red Cement", {
        {"minecraft:red_concrete_powder", 1}
    }, "createdieselgenerators:red_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("Green Cement", {
        {"minecraft:green_concrete_powder", 1}
    }, "createdieselgenerators:green_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("Light Gray Cement", {
        {"minecraft:light_gray_concrete_powder", 1}
    }, "createdieselgenerators:light_gray_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("Black Cement", {
        {"minecraft:black_concrete_powder", 1}
    }, "createdieselgenerators:black_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("Blue Cement", {
        {"minecraft:blue_concrete_powder", 1}
    }, "createdieselgenerators:blue_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("Orange Cement", {
        {"minecraft:orange_concrete_powder", 1}
    }, "createdieselgenerators:orange_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("Lime Cement", {
        {"minecraft:lime_concrete_powder", 1}
    }, "createdieselgenerators:lime_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("White Cement", {
        {"minecraft:white_concrete_powder", 1}
    }, "createdieselgenerators:white_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("Brown Cement", {
        {"minecraft:brown_concrete_powder", 1}
    }, "createdieselgenerators:brown_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("Pink Cement", {
        {"minecraft:pink_concrete_powder", 1}
    }, "createdieselgenerators:pink_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.mix("Light Blue Cement", {
        {"minecraft:light_blue_concrete_powder", 1}
    }, "createdieselgenerators:light_blue_cement", 1, nil, {
        {"minecraft:water", 100}
    })

    M.craft({
        name     = "Oil Scanner",
        output   = "createdieselgenerators:oil_scanner",
        outCount = 1,
        pattern  = {
            "ABA",
            "CDC",
            " D ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "minecraft:clock",
            C = "create:iron_sheet",
            D = "minecraft:iron_ingot",
        }
    })

    M.craft({
        name     = "Hammer",
        output   = "createdieselgenerators:hammer",
        outCount = 1,
        pattern  = {
            "ABA",
            "BCB",
            "CBA",
        },
        key = {
            A = "create:andesite_alloy",
            B = "minecraft:iron_ingot",
            C = "minecraft:stick",
        }
    })

    M.craft({
        name     = "Asphalt Slab",
        output   = "createdieselgenerators:asphalt_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "createdieselgenerators:asphalt_block",
        }
    })

    M.craft({
        name     = "Track Layers Bag",
        output   = "createdieselgenerators:track_layers_bag",
        outCount = 1,
        pattern  = {
            " A ",
            "BBB",
            " C ",
        },
        key = {
            A = "minecraft:string",
            B = "minecraft:leather",
            C = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Pumpjack Bearing",
        output   = "createdieselgenerators:pumpjack_bearing",
        outCount = 1,
        pattern  = {
            "ABA",
            "BCB",
            "ABA",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:zinc_ingot",
            C = "create:mechanical_bearing",
        }
    })

    M.craft({
        name     = "Engine Turbocharger",
        output   = "createdieselgenerators:engine_turbocharger",
        outCount = 1,
        pattern  = {
            "ABC",
            "DED",
            "ABA",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:zinc_ingot",
            C = "create:fluid_pipe",
            D = "create:iron_sheet",
            E = "create:propeller",
        }
    })

    M.craft({
        name     = "Andesite Girder",
        output   = "createdieselgenerators:andesite_girder",
        outCount = 6,
        pattern  = {
            "ABA",
            "   ",
            "   ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:shaft",
        }
    })

    M.craft({
        name     = "Chemical Turret",
        output   = "createdieselgenerators:chemical_turret",
        outCount = 1,
        pattern  = {
            "ABC",
            " D ",
            "BEB",
        },
        key = {
            A = "create:precision_mechanism",
            B = "create:copper_sheet",
            C = "createdieselgenerators:chemical_sprayer",
            D = "create:cogwheel",
            E = "create:copper_casing",
        }
    })

    M.craft({
        name     = "Diesel Engine",
        output   = "createdieselgenerators:diesel_engine",
        outCount = 1,
        pattern  = {
            " A ",
            "BCB",
            "DED",
        },
        key = {
            A = "minecraft:flint_and_steel",
            B = "createdieselgenerators:engine_piston",
            C = "create:brass_block",
            D = "minecraft:polished_blackstone_slab",
            E = "create:fluid_tank",
        }
    })

    M.craft({
        name     = "Asphalt Block",
        output   = "createdieselgenerators:asphalt_block",
        outCount = 8,
        pattern  = {
            "AAA",
            "ABC",
            "CCC",
        },
        key = {
            A = "minecraft:sand",
            B = "createdieselgenerators:crude_oil_bucket",
            C = "minecraft:gravel",
        }
    })

    M.compact("Chip Wood Block", {
        {"createdieselgenerators:wood_chip", 4}
    }, "createdieselgenerators:chip_wood_block", 1)

    M.craft({
        name     = "Pumpjack Head",
        output   = "createdieselgenerators:pumpjack_head",
        outCount = 1,
        pattern  = {
            "A A",
            "BCB",
            "A A",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:zinc_ingot",
            C = "minecraft:dried_kelp",
        }
    })

    M.craft({
        name     = "Bulk Fermenter",
        output   = "createdieselgenerators:bulk_fermenter",
        outCount = 1,
        pattern  = {
            "ABA",
            "   ",
            "   ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "minecraft:barrel",
        }
    })

    M.craft({
        name     = "Asphalt Stairs",
        output   = "createdieselgenerators:asphalt_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "createdieselgenerators:asphalt_block",
        }
    })

    M.craft({
        name     = "Distillation Controller",
        output   = "createdieselgenerators:distillation_controller",
        outCount = 4,
        pattern  = {
            "ABA",
            "CDC",
            "   ",
        },
        key = {
            A = "create:fluid_pipe",
            B = "minecraft:clock",
            C = "create:andesite_alloy",
            D = "create:iron_sheet",
        }
    })

    M.craft({
        name     = "Large Diesel Engine",
        output   = "createdieselgenerators:large_diesel_engine",
        outCount = 1,
        pattern  = {
            " A ",
            "BCB",
            " D ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:brass_sheet",
            C = "createdieselgenerators:diesel_engine",
            D = "minecraft:polished_blackstone_slab",
        }
    })

    M.craft({
        name     = "Engine Silencer",
        output   = "createdieselgenerators:engine_silencer",
        outCount = 1,
        pattern  = {
            "ABC",
            "BDB",
            " BA",
        },
        key = {
            A = "create:iron_sheet",
            B = "minecraft:white_wool",
            C = "create:andesite_alloy",
            D = "create:fluid_pipe",
        }
    })

    M.craft({
        name     = "Wire Cutters",
        output   = "createdieselgenerators:wire_cutters",
        outCount = 1,
        pattern  = {
            " A ",
            "BCA",
            " B ",
        },
        key = {
            A = "create:iron_sheet",
            B = "minecraft:stick",
            C = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Chip Wood Beam",
        output   = "createdieselgenerators:chip_wood_beam",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "A  ",
        },
        key = {
            A = "createdieselgenerators:wood_chip",
            B = "createdieselgenerators:chip_wood_block",
        }
    })

    M.craft({
        name     = "Burner",
        output   = "createdieselgenerators:burner",
        outCount = 1,
        pattern  = {
            "ABA",
            " C ",
            "DED",
        },
        key = {
            A = "minecraft:flint_and_steel",
            B = "create:brass_ingot",
            C = "create:shaft",
            D = "create:andesite_alloy",
            E = "create:empty_blaze_burner",
        }
    })

    M.craft({
        name     = "Engine Piston",
        output   = "createdieselgenerators:engine_piston",
        outCount = 2,
        pattern  = {
            "A  ",
            " B ",
            "  C",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:shaft",
            C = "create:zinc_nugget",
        }
    })

    M.craft({
        name     = "Canister",
        output   = "createdieselgenerators:canister",
        outCount = 1,
        pattern  = {
            "A A",
            "BCB",
            " B ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:iron_sheet",
            C = "minecraft:barrel",
        }
    })

    M.craft({
        name     = "Lighter",
        output   = "createdieselgenerators:lighter",
        outCount = 1,
        pattern  = {
            " AB",
            "ACA",
            "ADA",
        },
        key = {
            A = "create:brass_sheet",
            B = "minecraft:flint_and_steel",
            C = "minecraft:string",
            D = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Pumpjack Hole",
        output   = "createdieselgenerators:pumpjack_hole",
        outCount = 1,
        pattern  = {
            " A ",
            "BCB",
            " A ",
        },
        key = {
            A = "create:fluid_pipe",
            B = "minecraft:chain",
            C = "create:copper_casing",
        }
    })

    M.craft({
        name     = "Entity Filter",
        output   = "createdieselgenerators:entity_filter",
        outCount = 1,
        pattern  = {
            "ABA",
            "   ",
            "   ",
        },
        key = {
            A = "create:copper_nugget",
            B = "minecraft:white_wool",
        }
    })

    M.craft({
        name     = "Kelp Handle",
        output   = "createdieselgenerators:kelp_handle",
        outCount = 1,
        pattern  = {
            "AAA",
            "  B",
            "   ",
        },
        key = {
            A = "minecraft:dried_kelp",
            B = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Chip Wood Slab",
        output   = "createdieselgenerators:chip_wood_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "createdieselgenerators:chip_wood_block",
        }
    })

    M.craft({
        name     = "Andesite Girder Strut",
        output   = "createdieselgenerators:andesite_girder_strut",
        outCount = 6,
        pattern  = {
            "A  ",
            "BBB",
            "  A",
        },
        key = {
            A = "create:andesite_alloy",
            B = "createdieselgenerators:andesite_girder",
        }
    })

    M.craft({
        name     = "Huge Diesel Engine",
        output   = "createdieselgenerators:huge_diesel_engine",
        outCount = 1,
        pattern  = {
            "ABA",
            "CDC",
            "EFE",
        },
        key = {
            A = "create:andesite_alloy",
            B = "minecraft:flint_and_steel",
            C = "create:brass_sheet",
            D = "create:steam_engine",
            E = "create:fluid_pipe",
            F = "create:brass_block",
        }
    })

    M.craft({
        name     = "Basin Lid",
        output   = "createdieselgenerators:basin_lid",
        outCount = 1,
        pattern  = {
            " A ",
            "BBB",
            "   ",
        },
        key = {
            A = "minecraft:clock",
            B = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Chip Wood Stairs",
        output   = "createdieselgenerators:chip_wood_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "createdieselgenerators:chip_wood_block",
        }
    })

    M.craft({
        name     = "Oil Barrel",
        output   = "createdieselgenerators:oil_barrel",
        outCount = 1,
        pattern  = {
            "ABA",
            "   ",
            "   ",
        },
        key = {
            A = "create:iron_sheet",
            B = "minecraft:barrel",
        }
    })

    M.compact("Plant Oil", {
        {"#c:seeds", 1}
    }, "createdieselgenerators:plant_oil", 1)

    M.saw("Mold", "create:iron_sheet", "createdieselgenerators:mold")

    M.saw("Wood Chip", "minecraft:stick", "createdieselgenerators:wood_chip")

    M.deploy("Chemical Sprayer Lighter", "createdieselgenerators:chemical_sprayer", "createdieselgenerators:lighter", "createdieselgenerators:chemical_sprayer_lighter")

    M.crush("Wood Chip (Casing)", "#create:casing", "createdieselgenerators:wood_chip", 31)

    -- 木屑增生闭环：4 木屑 -> 1 刨花木块 -> 粉碎轮产出 4 保底 + 2 概率额外木屑（需仓库留 >=4 个木屑作种，且出货目标选「仓库」）
    M.crush("Wood Chip Dup (木屑增生)", "createdieselgenerators:chip_wood_block", "createdieselgenerators:wood_chip", 4)
end
