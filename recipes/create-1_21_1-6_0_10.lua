-- ============================================================
-- 独立模组配方包 · 共 853 条
-- 用法：放入 CC 电脑的 /recipes/ 文件夹（如 /recipes/my_mod.lua），重启即可自动合并！
-- ============================================================
return function(M)
    M.craft({
        name     = "Cut Scorchia Wall",
        output   = "create:cut_scorchia_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_scorchia",
        }
    })

    M.craft({
        name     = "Copper Shingle Slab",
        output   = "create:copper_shingle_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:copper_shingles",
        }
    })

    M.craft({
        name     = "Cut Ochrum Brick Wall",
        output   = "create:cut_ochrum_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_ochrum_bricks",
        }
    })

    M.craft({
        name     = "Industrial Iron Window Pane",
        output   = "create:industrial_iron_window_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:industrial_iron_window",
        }
    })

    M.mix("Lava", {
        {"minecraft:cobblestone", 1}
    }, "minecraft:lava", 1, "superheated")

    M.mix("Tea", {
        {"#minecraft:leaves", 1},
        {"minecraft:milk", 1}
    }, "create:tea", 1, "heated", {
        {"minecraft:water", 250}
    })

    M.mix("Brass Ingot", {
        {"minecraft:copper_ingot", 1},
        {"create:zinc_ingot", 1}
    }, "create:brass_ingot", 2, "heated")

    M.mix("Andesite Alloy", {
        {"minecraft:andesite", 1},
        {"minecraft:iron_nugget", 1}
    }, "create:andesite_alloy", 1)

    M.mix("Chocolate", {
        {"create:bar_of_chocolate", 1}
    }, "create:chocolate", 1, "heated")

    M.mix("Mud", {
        {"#minecraft:convertable_to_mud", 1}
    }, "minecraft:mud", 1, nil, {
        {"minecraft:water", 250}
    })

    M.mix("Pulp", {
        {"#create:pulpifiable", 4}
    }, "create:pulp", 1, nil, {
        {"minecraft:water", 250}
    })

    M.mix("Honey", {
        {"minecraft:honey_block", 1}
    }, "create:honey", 1, "heated")

    M.mix("Dough", {
        {"#c:flours/wheat", 1}
    }, "create:dough", 1, nil, {
        {"minecraft:water", 1000}
    })

    M.mix("Fluix Crystal", {
        {"#c:dusts/redstone", 1},
        {"#c:gems/quartz", 1}
    }, "ae2:fluix_crystal", 2, nil, {
        {"minecraft:water", 250}
    })

    M.craft({
        name     = "Oxidized Copper Tile Slab",
        output   = "create:oxidized_copper_tile_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:oxidized_copper_tiles",
        }
    })

    M.craft({
        name     = "Waxed Exposed Copper Shingle Slab",
        output   = "create:waxed_exposed_copper_shingle_slab",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:exposed_copper_shingle_slab",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Cut Diorite Stairs",
        output   = "create:cut_diorite_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_diorite",
        }
    })

    M.craft({
        name     = "Cut Dripstone Brick Slab",
        output   = "create:cut_dripstone_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_dripstone_bricks",
        }
    })

    M.craft({
        name     = "Small Dripstone Brick Stairs",
        output   = "create:small_dripstone_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:small_dripstone_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Scoria",
        output   = "create:polished_cut_scoria",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_scoria_slab",
        }
    })

    M.craft({
        name     = "Waxed Weathered Copper Shingle Stairs",
        output   = "create:waxed_weathered_copper_shingle_stairs",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:weathered_copper_shingle_stairs",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Small Ochrum Brick Stairs",
        output   = "create:small_ochrum_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:small_ochrum_bricks",
        }
    })

    M.craft({
        name     = "Waxed Oxidized Copper Tile Slab",
        output   = "create:waxed_oxidized_copper_tile_slab",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:oxidized_copper_tile_slab",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Cut Tuff Stairs",
        output   = "create:cut_tuff_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_tuff",
        }
    })

    M.craft({
        name     = "Cut Ochrum Slab",
        output   = "create:cut_ochrum_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_ochrum",
        }
    })

    M.craft({
        name     = "Cut Dripstone Stairs",
        output   = "create:cut_dripstone_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_dripstone",
        }
    })

    M.craft({
        name     = "Cut Deepslate Bricks",
        output   = "create:cut_deepslate_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_deepslate_brick_slab",
        }
    })

    M.craft({
        name     = "Small Dripstone Brick Slab",
        output   = "create:small_dripstone_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_dripstone_bricks",
        }
    })

    M.craft({
        name     = "Waxed Exposed Copper Tile Slab",
        output   = "create:waxed_exposed_copper_tile_slab",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:exposed_copper_tile_slab",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Small Diorite Brick Stairs",
        output   = "create:small_diorite_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:small_diorite_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Dripstone Stairs",
        output   = "create:polished_cut_dripstone_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:polished_cut_dripstone",
        }
    })

    M.craft({
        name     = "Small Asurine Brick Wall",
        output   = "create:small_asurine_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:small_asurine_bricks",
        }
    })

    M.craft({
        name     = "Cut Andesite",
        output   = "create:cut_andesite",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_andesite_slab",
        }
    })

    M.craft({
        name     = "Small Asurine Brick Slab",
        output   = "create:small_asurine_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_asurine_bricks",
        }
    })

    M.craft({
        name     = "Cut Tuff Bricks",
        output   = "create:cut_tuff_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_tuff_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Crimsite Brick Slab",
        output   = "create:cut_crimsite_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_crimsite_bricks",
        }
    })

    M.craft({
        name     = "Cut Crimsite Wall",
        output   = "create:cut_crimsite_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_crimsite",
        }
    })

    M.craft({
        name     = "Polished Cut Scorchia Stairs",
        output   = "create:polished_cut_scorchia_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:polished_cut_scorchia",
        }
    })

    M.craft({
        name     = "Polished Cut Crimsite Stairs",
        output   = "create:polished_cut_crimsite_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:polished_cut_crimsite",
        }
    })

    M.craft({
        name     = "Cut Calcite Brick Slab",
        output   = "create:cut_calcite_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_calcite_bricks",
        }
    })

    M.craft({
        name     = "Small Calcite Brick Wall",
        output   = "create:small_calcite_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:small_calcite_bricks",
        }
    })

    M.craft({
        name     = "Cut Tuff Brick Stairs",
        output   = "create:cut_tuff_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_tuff_bricks",
        }
    })

    M.craft({
        name     = "Small Scorchia Brick Slab",
        output   = "create:small_scorchia_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_scorchia_bricks",
        }
    })

    M.craft({
        name     = "Cut Veridium Wall",
        output   = "create:cut_veridium_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_veridium",
        }
    })

    M.craft({
        name     = "Cut Veridium",
        output   = "create:cut_veridium",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_veridium_slab",
        }
    })

    M.craft({
        name     = "Cut Diorite Slab",
        output   = "create:cut_diorite_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_diorite",
        }
    })

    M.craft({
        name     = "Polished Cut Ochrum Stairs",
        output   = "create:polished_cut_ochrum_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:polished_cut_ochrum",
        }
    })

    M.craft({
        name     = "Small Calcite Brick Stairs",
        output   = "create:small_calcite_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:small_calcite_bricks",
        }
    })

    M.craft({
        name     = "Waxed Exposed Copper Shingle Stairs",
        output   = "create:waxed_exposed_copper_shingle_stairs",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:exposed_copper_shingle_stairs",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Cut Tuff Wall",
        output   = "create:cut_tuff_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_tuff",
        }
    })

    M.craft({
        name     = "Small Scorchia Brick Stairs",
        output   = "create:small_scorchia_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:small_scorchia_bricks",
        }
    })

    M.craft({
        name     = "Cut Calcite Stairs",
        output   = "create:cut_calcite_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_calcite",
        }
    })

    M.craft({
        name     = "Polished Cut Diorite Slab",
        output   = "create:polished_cut_diorite_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_diorite",
        }
    })

    M.craft({
        name     = "Polished Cut Dripstone Wall",
        output   = "create:polished_cut_dripstone_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:polished_cut_dripstone",
        }
    })

    M.craft({
        name     = "Warped Window Pane",
        output   = "create:warped_window_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:warped_window",
        }
    })

    M.craft({
        name     = "Waxed Copper Tile Stairs",
        output   = "create:waxed_copper_tile_stairs",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:copper_tile_stairs",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Vertical Framed Glass Pane",
        output   = "create:vertical_framed_glass_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:vertical_framed_glass",
        }
    })

    M.craft({
        name     = "Small Veridium Brick Slab",
        output   = "create:small_veridium_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_veridium_bricks",
        }
    })

    M.craft({
        name     = "Cut Granite Brick Wall",
        output   = "create:cut_granite_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_granite_bricks",
        }
    })

    M.deploy("Cogwheel", "create:shaft", "minecraft:oak_planks", "create:cogwheel")

    M.deploy("Copper Grate", "minecraft:waxed_copper_grate", "#minecraft:axes", "minecraft:copper_grate")

    M.deploy("Weathered Copper Shingle Slab", "create:oxidized_copper_shingle_slab", "#minecraft:axes", "create:weathered_copper_shingle_slab")

    M.deploy("Weathered Copper Trapdoor", "minecraft:oxidized_copper_trapdoor", "#minecraft:axes", "minecraft:weathered_copper_trapdoor")

    M.deploy("Waxed Exposed Copper Tile Slab", "create:exposed_copper_tile_slab", "minecraft:honeycomb_block", "create:waxed_exposed_copper_tile_slab")

    M.deploy("Oxidized Copper Tile Stairs", "create:waxed_oxidized_copper_tile_stairs", "#minecraft:axes", "create:oxidized_copper_tile_stairs")

    M.deploy("Waxed Exposed Copper Tiles", "create:exposed_copper_tiles", "minecraft:honeycomb_block", "create:waxed_exposed_copper_tiles")

    M.deploy("Copper Shingles", "create:exposed_copper_shingles", "#minecraft:axes", "create:copper_shingles")

    M.deploy("Weathered Cut Copper", "minecraft:oxidized_cut_copper", "#minecraft:axes", "minecraft:weathered_cut_copper")

    M.deploy("Weathered Copper", "minecraft:waxed_weathered_copper", "#minecraft:axes", "minecraft:weathered_copper")

    M.deploy("Copper Bulb", "minecraft:exposed_copper_bulb", "#minecraft:axes", "minecraft:copper_bulb")

    M.deploy("Waxed Weathered Copper Shingle Slab", "create:weathered_copper_shingle_slab", "minecraft:honeycomb_block", "create:waxed_weathered_copper_shingle_slab")

    M.deploy("Copper Tiles", "create:waxed_copper_tiles", "#minecraft:axes", "create:copper_tiles")

    M.deploy("Copper Tile Slab", "create:exposed_copper_tile_slab", "#minecraft:axes", "create:copper_tile_slab")

    M.deploy("Waxed Oxidized Copper Shingle Stairs", "create:oxidized_copper_shingle_stairs", "minecraft:honeycomb_block", "create:waxed_oxidized_copper_shingle_stairs")

    M.deploy("Waxed Oxidized Copper Grate", "minecraft:oxidized_copper_grate", "minecraft:honeycomb_block", "minecraft:waxed_oxidized_copper_grate")

    M.deploy("Waxed Oxidized Copper Tiles", "create:oxidized_copper_tiles", "minecraft:honeycomb_block", "create:waxed_oxidized_copper_tiles")

    M.deploy("Exposed Cut Copper Stairs", "minecraft:weathered_cut_copper_stairs", "#minecraft:axes", "minecraft:exposed_cut_copper_stairs")

    M.deploy("Oxidized Chiseled Copper", "minecraft:waxed_oxidized_chiseled_copper", "#minecraft:axes", "minecraft:oxidized_chiseled_copper")

    M.deploy("Waxed Exposed Copper Shingles", "create:exposed_copper_shingles", "minecraft:honeycomb_block", "create:waxed_exposed_copper_shingles")

    M.deploy("Copper Shingle Stairs", "create:exposed_copper_shingle_stairs", "#minecraft:axes", "create:copper_shingle_stairs")

    M.deploy("Waxed Copper Tile Stairs", "create:copper_tile_stairs", "minecraft:honeycomb_block", "create:waxed_copper_tile_stairs")

    M.deploy("Waxed Weathered Copper Grate", "minecraft:weathered_copper_grate", "minecraft:honeycomb_block", "minecraft:waxed_weathered_copper_grate")

    M.deploy("Oxidized Copper Door", "minecraft:waxed_oxidized_copper_door", "#minecraft:axes", "minecraft:oxidized_copper_door")

    M.deploy("Waxed Copper Shingle Slab", "create:copper_shingle_slab", "minecraft:honeycomb_block", "create:waxed_copper_shingle_slab")

    M.deploy("Exposed Cut Copper", "minecraft:weathered_cut_copper", "#minecraft:axes", "minecraft:exposed_cut_copper")

    M.deploy("Waxed Weathered Chiseled Copper", "minecraft:weathered_chiseled_copper", "minecraft:honeycomb_block", "minecraft:waxed_weathered_chiseled_copper")

    M.deploy("Oxidized Copper Grate", "minecraft:waxed_oxidized_copper_grate", "#minecraft:axes", "minecraft:oxidized_copper_grate")

    M.deploy("Large Cogwheel", "create:cogwheel", "minecraft:oak_planks", "create:large_cogwheel")

    M.deploy("Waxed Oxidized Copper", "minecraft:oxidized_copper", "minecraft:honeycomb_block", "minecraft:waxed_oxidized_copper")

    M.deploy("Waxed Copper Shingles", "create:copper_shingles", "minecraft:honeycomb_block", "create:waxed_copper_shingles")

    M.deploy("Copper Shingle Slab", "create:waxed_copper_shingle_slab", "#minecraft:axes", "create:copper_shingle_slab")

    M.deploy("Waxed Exposed Copper Bulb", "minecraft:exposed_copper_bulb", "minecraft:honeycomb_block", "minecraft:waxed_exposed_copper_bulb")

    M.deploy("Exposed Copper Tile Stairs", "create:waxed_exposed_copper_tile_stairs", "#minecraft:axes", "create:exposed_copper_tile_stairs")

    M.deploy("Cut Copper Slab", "minecraft:exposed_cut_copper_slab", "#minecraft:axes", "minecraft:cut_copper_slab")

    M.deploy("Waxed Oxidized Cut Copper Slab", "minecraft:oxidized_cut_copper_slab", "minecraft:honeycomb_block", "minecraft:waxed_oxidized_cut_copper_slab")

    M.deploy("Copper Trapdoor", "minecraft:waxed_copper_trapdoor", "#minecraft:axes", "minecraft:copper_trapdoor")

    M.deploy("Waxed Oxidized Copper Bulb", "minecraft:oxidized_copper_bulb", "minecraft:honeycomb_block", "minecraft:waxed_oxidized_copper_bulb")

    M.deploy("Exposed Cut Copper Slab", "minecraft:weathered_cut_copper_slab", "#minecraft:axes", "minecraft:exposed_cut_copper_slab")

    M.deploy("Exposed Copper Tile Slab", "create:weathered_copper_tile_slab", "#minecraft:axes", "create:exposed_copper_tile_slab")

    M.deploy("Exposed Copper Grate", "minecraft:waxed_exposed_copper_grate", "#minecraft:axes", "minecraft:exposed_copper_grate")

    M.deploy("Weathered Copper Bulb", "minecraft:waxed_weathered_copper_bulb", "#minecraft:axes", "minecraft:weathered_copper_bulb")

    M.deploy("Waxed Oxidized Chiseled Copper", "minecraft:oxidized_chiseled_copper", "minecraft:honeycomb_block", "minecraft:waxed_oxidized_chiseled_copper")

    M.deploy("Weathered Copper Tile Stairs", "create:oxidized_copper_tile_stairs", "#minecraft:axes", "create:weathered_copper_tile_stairs")

    M.deploy("Exposed Chiseled Copper", "minecraft:weathered_chiseled_copper", "#minecraft:axes", "minecraft:exposed_chiseled_copper")

    M.deploy("Exposed Copper", "minecraft:waxed_exposed_copper", "#minecraft:axes", "minecraft:exposed_copper")

    M.deploy("Waxed Copper Shingle Stairs", "create:copper_shingle_stairs", "minecraft:honeycomb_block", "create:waxed_copper_shingle_stairs")

    M.deploy("Cut Copper", "minecraft:waxed_cut_copper", "#minecraft:axes", "minecraft:cut_copper")

    M.deploy("Weathered Cut Copper Stairs", "minecraft:waxed_weathered_cut_copper_stairs", "#minecraft:axes", "minecraft:weathered_cut_copper_stairs")

    M.deploy("Exposed Copper Door", "minecraft:waxed_exposed_copper_door", "#minecraft:axes", "minecraft:exposed_copper_door")

    M.deploy("Copper Block", "minecraft:exposed_copper", "#minecraft:axes", "minecraft:copper_block")

    M.deploy("Waxed Copper Trapdoor", "minecraft:copper_trapdoor", "minecraft:honeycomb_block", "minecraft:waxed_copper_trapdoor")

    M.deploy("Waxed Copper Door", "minecraft:copper_door", "minecraft:honeycomb_block", "minecraft:waxed_copper_door")

    M.deploy("Copper Tile Stairs", "create:waxed_copper_tile_stairs", "#minecraft:axes", "create:copper_tile_stairs")

    M.deploy("Weathered Copper Door", "minecraft:oxidized_copper_door", "#minecraft:axes", "minecraft:weathered_copper_door")

    M.deploy("Oxidized Cut Copper", "minecraft:waxed_oxidized_cut_copper", "#minecraft:axes", "minecraft:oxidized_cut_copper")

    M.deploy("Waxed Copper Bulb", "minecraft:copper_bulb", "minecraft:honeycomb_block", "minecraft:waxed_copper_bulb")

    M.deploy("Exposed Copper Shingle Slab", "create:weathered_copper_shingle_slab", "#minecraft:axes", "create:exposed_copper_shingle_slab")

    M.deploy("Weathered Copper Tiles", "create:waxed_weathered_copper_tiles", "#minecraft:axes", "create:weathered_copper_tiles")

    M.deploy("Waxed Oxidized Copper Shingles", "create:oxidized_copper_shingles", "minecraft:honeycomb_block", "create:waxed_oxidized_copper_shingles")

    M.deploy("Waxed Weathered Copper Bulb", "minecraft:weathered_copper_bulb", "minecraft:honeycomb_block", "minecraft:waxed_weathered_copper_bulb")

    M.deploy("Weathered Cut Copper Slab", "minecraft:waxed_weathered_cut_copper_slab", "#minecraft:axes", "minecraft:weathered_cut_copper_slab")

    M.deploy("Waxed Copper Grate", "minecraft:copper_grate", "minecraft:honeycomb_block", "minecraft:waxed_copper_grate")

    M.deploy("Waxed Exposed Copper Door", "minecraft:exposed_copper_door", "minecraft:honeycomb_block", "minecraft:waxed_exposed_copper_door")

    M.deploy("Waxed Weathered Cut Copper", "minecraft:weathered_cut_copper", "minecraft:honeycomb_block", "minecraft:waxed_weathered_cut_copper")

    M.deploy("Waxed Exposed Copper Shingle Stairs", "create:exposed_copper_shingle_stairs", "minecraft:honeycomb_block", "create:waxed_exposed_copper_shingle_stairs")

    M.deploy("Chiseled Copper", "minecraft:exposed_chiseled_copper", "#minecraft:axes", "minecraft:chiseled_copper")

    M.deploy("Oxidized Copper Shingles", "create:waxed_oxidized_copper_shingles", "#minecraft:axes", "create:oxidized_copper_shingles")

    M.deploy("Copper Door", "minecraft:waxed_copper_door", "#minecraft:axes", "minecraft:copper_door")

    M.deploy("Weathered Copper Shingle Stairs", "create:waxed_weathered_copper_shingle_stairs", "#minecraft:axes", "create:weathered_copper_shingle_stairs")

    M.deploy("Oxidized Copper Tiles", "create:waxed_oxidized_copper_tiles", "#minecraft:axes", "create:oxidized_copper_tiles")

    M.deploy("Waxed Oxidized Cut Copper Stairs", "minecraft:oxidized_cut_copper_stairs", "minecraft:honeycomb_block", "minecraft:waxed_oxidized_cut_copper_stairs")

    M.deploy("Weathered Copper Tile Slab", "create:oxidized_copper_tile_slab", "#minecraft:axes", "create:weathered_copper_tile_slab")

    M.deploy("Exposed Copper Bulb", "minecraft:waxed_exposed_copper_bulb", "#minecraft:axes", "minecraft:exposed_copper_bulb")

    M.deploy("Waxed Weathered Copper Trapdoor", "minecraft:weathered_copper_trapdoor", "minecraft:honeycomb_block", "minecraft:waxed_weathered_copper_trapdoor")

    M.deploy("Waxed Copper Tile Slab", "create:copper_tile_slab", "minecraft:honeycomb_block", "create:waxed_copper_tile_slab")

    M.deploy("Weathered Chiseled Copper", "minecraft:waxed_weathered_chiseled_copper", "#minecraft:axes", "minecraft:weathered_chiseled_copper")

    M.deploy("Cut Copper Stairs", "minecraft:exposed_cut_copper_stairs", "#minecraft:axes", "minecraft:cut_copper_stairs")

    M.deploy("Waxed Copper Block", "minecraft:copper_block", "minecraft:honeycomb_block", "minecraft:waxed_copper_block")

    M.deploy("Waxed Oxidized Copper Door", "minecraft:oxidized_copper_door", "minecraft:honeycomb_block", "minecraft:waxed_oxidized_copper_door")

    M.deploy("Waxed Weathered Copper Tile Stairs", "create:weathered_copper_tile_stairs", "minecraft:honeycomb_block", "create:waxed_weathered_copper_tile_stairs")

    M.deploy("Oxidized Copper Trapdoor", "minecraft:waxed_oxidized_copper_trapdoor", "#minecraft:axes", "minecraft:oxidized_copper_trapdoor")

    M.deploy("Waxed Exposed Cut Copper Stairs", "minecraft:exposed_cut_copper_stairs", "minecraft:honeycomb_block", "minecraft:waxed_exposed_cut_copper_stairs")

    M.deploy("Waxed Weathered Cut Copper Stairs", "minecraft:weathered_cut_copper_stairs", "minecraft:honeycomb_block", "minecraft:waxed_weathered_cut_copper_stairs")

    M.deploy("Waxed Exposed Copper Trapdoor", "minecraft:exposed_copper_trapdoor", "minecraft:honeycomb_block", "minecraft:waxed_exposed_copper_trapdoor")

    M.deploy("Waxed Cut Copper Slab", "minecraft:cut_copper_slab", "minecraft:honeycomb_block", "minecraft:waxed_cut_copper_slab")

    M.deploy("Exposed Copper Shingles", "create:waxed_exposed_copper_shingles", "#minecraft:axes", "create:exposed_copper_shingles")

    M.deploy("Waxed Exposed Copper", "minecraft:exposed_copper", "minecraft:honeycomb_block", "minecraft:waxed_exposed_copper")

    M.deploy("Waxed Weathered Cut Copper Slab", "minecraft:weathered_cut_copper_slab", "minecraft:honeycomb_block", "minecraft:waxed_weathered_cut_copper_slab")

    M.deploy("Waxed Exposed Copper Grate", "minecraft:exposed_copper_grate", "minecraft:honeycomb_block", "minecraft:waxed_exposed_copper_grate")

    M.deploy("Oxidized Copper Shingle Stairs", "create:waxed_oxidized_copper_shingle_stairs", "#minecraft:axes", "create:oxidized_copper_shingle_stairs")

    M.deploy("Waxed Exposed Copper Tile Stairs", "create:exposed_copper_tile_stairs", "minecraft:honeycomb_block", "create:waxed_exposed_copper_tile_stairs")

    M.deploy("Weathered Copper Shingles", "create:oxidized_copper_shingles", "#minecraft:axes", "create:weathered_copper_shingles")

    M.deploy("Waxed Exposed Cut Copper", "minecraft:exposed_cut_copper", "minecraft:honeycomb_block", "minecraft:waxed_exposed_cut_copper")

    M.deploy("Waxed Weathered Copper Shingles", "create:weathered_copper_shingles", "minecraft:honeycomb_block", "create:waxed_weathered_copper_shingles")

    M.deploy("Exposed Copper Tiles", "create:waxed_exposed_copper_tiles", "#minecraft:axes", "create:exposed_copper_tiles")

    M.deploy("Waxed Exposed Cut Copper Slab", "minecraft:exposed_cut_copper_slab", "minecraft:honeycomb_block", "minecraft:waxed_exposed_cut_copper_slab")

    M.deploy("Waxed Oxidized Copper Tile Slab", "create:oxidized_copper_tile_slab", "minecraft:honeycomb_block", "create:waxed_oxidized_copper_tile_slab")

    M.deploy("Waxed Weathered Copper Shingle Stairs", "create:weathered_copper_shingle_stairs", "minecraft:honeycomb_block", "create:waxed_weathered_copper_shingle_stairs")

    M.deploy("Waxed Cut Copper", "minecraft:cut_copper", "minecraft:honeycomb_block", "minecraft:waxed_cut_copper")

    M.deploy("Oxidized Copper", "minecraft:waxed_oxidized_copper", "#minecraft:axes", "minecraft:oxidized_copper")

    M.deploy("Waxed Weathered Copper Door", "minecraft:weathered_copper_door", "minecraft:honeycomb_block", "minecraft:waxed_weathered_copper_door")

    M.deploy("Waxed Oxidized Copper Tile Stairs", "create:oxidized_copper_tile_stairs", "minecraft:honeycomb_block", "create:waxed_oxidized_copper_tile_stairs")

    M.deploy("Waxed Weathered Copper Tiles", "create:weathered_copper_tiles", "minecraft:honeycomb_block", "create:waxed_weathered_copper_tiles")

    M.deploy("Waxed Cut Copper Stairs", "minecraft:cut_copper_stairs", "minecraft:honeycomb_block", "minecraft:waxed_cut_copper_stairs")

    M.deploy("Oxidized Cut Copper Slab", "minecraft:waxed_oxidized_cut_copper_slab", "#minecraft:axes", "minecraft:oxidized_cut_copper_slab")

    M.deploy("Waxed Chiseled Copper", "minecraft:chiseled_copper", "minecraft:honeycomb_block", "minecraft:waxed_chiseled_copper")

    M.deploy("Exposed Copper Trapdoor", "minecraft:waxed_exposed_copper_trapdoor", "#minecraft:axes", "minecraft:exposed_copper_trapdoor")

    M.deploy("Oxidized Copper Shingle Slab", "create:waxed_oxidized_copper_shingle_slab", "#minecraft:axes", "create:oxidized_copper_shingle_slab")

    M.deploy("Weathered Copper Grate", "minecraft:oxidized_copper_grate", "#minecraft:axes", "minecraft:weathered_copper_grate")

    M.deploy("Waxed Oxidized Copper Trapdoor", "minecraft:oxidized_copper_trapdoor", "minecraft:honeycomb_block", "minecraft:waxed_oxidized_copper_trapdoor")

    M.deploy("Oxidized Cut Copper Stairs", "minecraft:waxed_oxidized_cut_copper_stairs", "#minecraft:axes", "minecraft:oxidized_cut_copper_stairs")

    M.deploy("Oxidized Copper Tile Slab", "create:waxed_oxidized_copper_tile_slab", "#minecraft:axes", "create:oxidized_copper_tile_slab")

    M.deploy("Waxed Exposed Chiseled Copper", "minecraft:exposed_chiseled_copper", "minecraft:honeycomb_block", "minecraft:waxed_exposed_chiseled_copper")

    M.deploy("Waxed Oxidized Cut Copper", "minecraft:oxidized_cut_copper", "minecraft:honeycomb_block", "minecraft:waxed_oxidized_cut_copper")

    M.deploy("Waxed Exposed Copper Shingle Slab", "create:exposed_copper_shingle_slab", "minecraft:honeycomb_block", "create:waxed_exposed_copper_shingle_slab")

    M.deploy("Exposed Copper Shingle Stairs", "create:waxed_exposed_copper_shingle_stairs", "#minecraft:axes", "create:exposed_copper_shingle_stairs")

    M.deploy("Waxed Weathered Copper", "minecraft:weathered_copper", "minecraft:honeycomb_block", "minecraft:waxed_weathered_copper")

    M.deploy("Waxed Oxidized Copper Shingle Slab", "create:oxidized_copper_shingle_slab", "minecraft:honeycomb_block", "create:waxed_oxidized_copper_shingle_slab")

    M.deploy("Oxidized Copper Bulb", "minecraft:waxed_oxidized_copper_bulb", "#minecraft:axes", "minecraft:oxidized_copper_bulb")

    M.deploy("Waxed Weathered Copper Tile Slab", "create:weathered_copper_tile_slab", "minecraft:honeycomb_block", "create:waxed_weathered_copper_tile_slab")

    M.deploy("Waxed Copper Tiles", "create:copper_tiles", "minecraft:honeycomb_block", "create:waxed_copper_tiles")

    M.craft({
        name     = "Polished Cut Crimsite Wall",
        output   = "create:polished_cut_crimsite_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:polished_cut_crimsite",
        }
    })

    M.craft({
        name     = "Cut Granite Brick Stairs",
        output   = "create:cut_granite_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_granite_bricks",
        }
    })

    M.craft({
        name     = "Cut Andesite Slab",
        output   = "create:cut_andesite_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_andesite",
        }
    })

    M.craft({
        name     = "Cut Calcite",
        output   = "create:cut_calcite",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_calcite_slab",
        }
    })

    M.craft({
        name     = "Polished Cut Ochrum",
        output   = "create:polished_cut_ochrum",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_ochrum_slab",
        }
    })

    M.craft({
        name     = "Small Ochrum Brick Wall",
        output   = "create:small_ochrum_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:small_ochrum_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Calcite Wall",
        output   = "create:polished_cut_calcite_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:polished_cut_calcite",
        }
    })

    M.craft({
        name     = "Small Crimsite Bricks",
        output   = "create:small_crimsite_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_crimsite_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Veridium Brick Wall",
        output   = "create:cut_veridium_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_veridium_bricks",
        }
    })

    M.craft({
        name     = "Cut Diorite Brick Wall",
        output   = "create:cut_diorite_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_diorite_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Deepslate Slab",
        output   = "create:polished_cut_deepslate_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_deepslate",
        }
    })

    M.craft({
        name     = "Polished Cut Veridium Wall",
        output   = "create:polished_cut_veridium_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:polished_cut_veridium",
        }
    })

    M.craft({
        name     = "Small Deepslate Brick Slab",
        output   = "create:small_deepslate_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_deepslate_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Veridium",
        output   = "create:polished_cut_veridium",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_veridium_slab",
        }
    })

    M.craft({
        name     = "Small Scoria Bricks",
        output   = "create:small_scoria_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_scoria_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Limestone Brick Stairs",
        output   = "create:cut_limestone_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_limestone_bricks",
        }
    })

    M.craft({
        name     = "Cut Dripstone Wall",
        output   = "create:cut_dripstone_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_dripstone",
        }
    })

    M.craft({
        name     = "Cut Ochrum Brick Slab",
        output   = "create:cut_ochrum_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_ochrum_bricks",
        }
    })

    M.crush("Wheat Seeds", "minecraft:tall_grass", "minecraft:wheat_seeds")

    M.crush("Clay Ball", "minecraft:clay", "minecraft:clay_ball", 4)

    M.crush("Pink Dye", "#botania:petals/pink", "minecraft:pink_dye")

    M.crush("Leather", "minecraft:leather_horse_armor", "minecraft:leather", 2)

    M.crush("Red Dye", "#botania:petals/red", "minecraft:red_dye")

    M.crush("Green Dye", "#botania:petals/green", "minecraft:green_dye")

    M.crush("Black Dye", "#botania:petals/black", "minecraft:black_dye")

    M.crush("Blue Dye", "#botania:petals/blue", "minecraft:blue_dye")

    M.crush("Light Gray Dye", "#botania:petals/light_gray", "minecraft:light_gray_dye")

    M.crush("Bone Meal", "minecraft:bone", "minecraft:bone_meal", 3)

    M.crush("Gravel", "minecraft:cobblestone", "minecraft:gravel")

    M.crush("Red Sand", "minecraft:granite", "minecraft:red_sand")

    M.crush("Orange Dye", "minecraft:orange_tulip", "minecraft:orange_dye", 2)

    M.crush("Sugar", "minecraft:sugar_cane", "minecraft:sugar", 2)

    M.crush("String", "#minecraft:wool", "minecraft:string", 2)

    M.crush("Light Blue Dye", "#botania:petals/light_blue", "minecraft:light_blue_dye")

    M.crush("Cobblestone", "minecraft:andesite", "minecraft:cobblestone")

    M.crush("White Dye", "#botania:petals/white", "minecraft:white_dye")

    M.crush("Yellow Dye", "#botania:petals/yellow", "minecraft:yellow_dye")

    M.crush("Magenta Dye", "#botania:petals/magenta", "minecraft:magenta_dye")

    M.crush("Sand", "minecraft:gravel", "minecraft:sand")

    M.crush("Cyan Dye", "#botania:petals/cyan", "minecraft:cyan_dye")

    M.crush("Lime Dye", "#botania:petals/lime", "minecraft:lime_dye")

    M.crush("Wheat Flour", "minecraft:wheat", "create:wheat_flour")

    M.crush("Flint", "minecraft:tuff", "minecraft:flint")

    M.crush("Brown Dye", "#botania:petals/brown", "minecraft:brown_dye")

    M.crush("Ender Dust", "#c:ender_pearls", "ae2:ender_dust")

    M.crush("Certus Quartz Dust", "#c:gems/certus_quartz", "ae2:certus_quartz_dust")

    M.crush("Gray Dye", "#botania:petals/gray", "minecraft:gray_dye")

    M.crush("Purple Dye", "#botania:petals/purple", "minecraft:purple_dye")

    M.craft({
        name     = "Cut Granite Brick Slab",
        output   = "create:cut_granite_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_granite_bricks",
        }
    })

    M.craft({
        name     = "Cut Deepslate",
        output   = "create:cut_deepslate",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_deepslate_slab",
        }
    })

    M.craft({
        name     = "Cut Asurine Slab",
        output   = "create:cut_asurine_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_asurine",
        }
    })

    M.craft({
        name     = "Cherry Window",
        output   = "create:cherry_window",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            "   ",
        },
        key = {
            A = "minecraft:cherry_planks",
            B = "#c:glass_blocks/colorless",
        }
    })

    M.craft({
        name     = "Small Ochrum Brick Slab",
        output   = "create:small_ochrum_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_ochrum_bricks",
        }
    })

    M.craft({
        name     = "Waxed Exposed Copper Tile Stairs",
        output   = "create:waxed_exposed_copper_tile_stairs",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:exposed_copper_tile_stairs",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Polished Cut Limestone Stairs",
        output   = "create:polished_cut_limestone_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:polished_cut_limestone",
        }
    })

    M.craft({
        name     = "Cut Tuff Brick Slab",
        output   = "create:cut_tuff_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_tuff_bricks",
        }
    })

    M.craft({
        name     = "Cut Asurine Stairs",
        output   = "create:cut_asurine_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_asurine",
        }
    })

    M.wash("Weathered Iron Window Pane", "create:industrial_iron_window_pane", "create:weathered_iron_window_pane")

    M.wash("Nickel Nugget", "create:crushed_raw_nickel", "thermal:nickel_nugget", 9)

    M.wash("Tin Nugget", "create:crushed_raw_tin", "thermal:tin_nugget", 9)

    M.wash("Lead Nugget", "create:crushed_raw_lead", "thermal:lead_nugget", 9)

    M.wash("Silver Nugget", "create:crushed_raw_silver", "thermal:silver_nugget", 9)

    M.wash("Iron Nugget", "create:crushed_raw_iron", "minecraft:iron_nugget", 9)

    M.wash("Gold Nugget", "minecraft:red_sand", "minecraft:gold_nugget", 3)

    M.wash("Zinc Nugget", "create:crushed_raw_zinc", "create:zinc_nugget", 9)

    M.wash("Obsidian", "minecraft:magma_block", "minecraft:obsidian")

    M.wash("Quartz", "minecraft:soul_sand", "minecraft:quartz", 4)

    M.wash("Nugget Tin", "create:crushed_raw_tin", "ic2:nugget_tin", 9)

    M.wash("Nugget Silver", "create:crushed_raw_silver", "ic2:nugget_silver", 9)

    M.wash("Nugget Aluminium", "create:crushed_raw_aluminum", "ic2:nugget_aluminium", 9)

    M.wash("Nugget Uranium", "create:crushed_raw_uranium", "ic2:nugget_uranium", 9)

    M.wash("White Wool", "#minecraft:wool", "minecraft:white_wool")

    M.wash("Nugget Lead", "create:crushed_raw_lead", "mekanism:nugget_lead", 9)

    M.wash("Nugget Osmium", "create:crushed_raw_osmium", "mekanism:nugget_osmium", 9)

    M.wash("Glass Pane", "#c:glass_panes", "minecraft:glass_pane")

    M.wash("Glass", "#c:glass_blocks", "minecraft:glass")

    M.wash("Copper Nugget", "create:crushed_raw_copper", "create:copper_nugget", 9)

    M.wash("Dough", "#c:flours/wheat", "create:dough")

    M.wash("Weathered Iron Block", "create:industrial_iron_block", "create:weathered_iron_block")

    M.wash("Packed Ice", "minecraft:ice", "minecraft:packed_ice")

    M.wash("Nugget Nickel", "create:crushed_raw_nickel", "immersiveengineering:nugget_nickel", 9)

    M.wash("Nugget Aluminum", "create:crushed_raw_aluminum", "immersiveengineering:nugget_aluminum", 9)

    M.wash("Flint", "minecraft:gravel", "minecraft:flint")

    M.wash("Clay Ball", "minecraft:sand", "minecraft:clay_ball")

    M.wash("Weathered Iron Window", "create:industrial_iron_window", "create:weathered_iron_window")

    M.craft({
        name     = "Small Tuff Brick Stairs",
        output   = "create:small_tuff_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:small_tuff_bricks",
        }
    })

    M.craft({
        name     = "Cut Crimsite Brick Wall",
        output   = "create:cut_crimsite_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_crimsite_bricks",
        }
    })

    M.craft({
        name     = "Small Scoria Brick Slab",
        output   = "create:small_scoria_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_scoria_bricks",
        }
    })

    M.craft({
        name     = "Dark Oak Window Pane",
        output   = "create:dark_oak_window_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:dark_oak_window",
        }
    })

    M.craft({
        name     = "Small Veridium Brick Wall",
        output   = "create:small_veridium_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:small_veridium_bricks",
        }
    })

    M.craft({
        name     = "Small Andesite Brick Wall",
        output   = "create:small_andesite_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:small_andesite_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Diorite Stairs",
        output   = "create:polished_cut_diorite_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:polished_cut_diorite",
        }
    })

    M.craft({
        name     = "Cut Scorchia Slab",
        output   = "create:cut_scorchia_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_scorchia",
        }
    })

    M.craft({
        name     = "Cut Crimsite Bricks",
        output   = "create:cut_crimsite_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_crimsite_brick_slab",
        }
    })

    M.craft({
        name     = "Mangrove Window",
        output   = "create:mangrove_window",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            "   ",
        },
        key = {
            A = "minecraft:mangrove_planks",
            B = "#c:glass_blocks/colorless",
        }
    })

    M.craft({
        name     = "Polished Cut Diorite Wall",
        output   = "create:polished_cut_diorite_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:polished_cut_diorite",
        }
    })

    M.craft({
        name     = "Cut Veridium Slab",
        output   = "create:cut_veridium_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_veridium",
        }
    })

    M.craft({
        name     = "Cut Granite Wall",
        output   = "create:cut_granite_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_granite",
        }
    })

    M.craft({
        name     = "Cut Ochrum",
        output   = "create:cut_ochrum",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_ochrum_slab",
        }
    })

    M.craft({
        name     = "Cut Asurine Bricks",
        output   = "create:cut_asurine_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_asurine_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Scoria Brick Slab",
        output   = "create:cut_scoria_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_scoria_bricks",
        }
    })

    M.press("Cardboard", "create:pulp", "create:cardboard")

    M.press("Dirt Path", "minecraft:grass_block", "minecraft:dirt_path")

    M.press("Brass Sheet", "create:brass_ingot", "create:brass_sheet")

    M.press("Paper", "minecraft:sugar_cane", "minecraft:paper")

    M.press("Iron Sheet", "minecraft:iron_ingot", "create:iron_sheet")

    M.press("Golden Sheet", "minecraft:gold_ingot", "create:golden_sheet")

    M.press("Copper Sheet", "minecraft:copper_ingot", "create:copper_sheet")

    M.press("Podzol Path", "minecraft:podzol", "environmental:podzol_path")

    M.press("Mycelium Path", "minecraft:mycelium", "environmental:mycelium_path")

    M.press("Warped Nylium Path", "minecraft:warped_nylium", "infernalexp:warped_nylium_path")

    M.press("Soul Soil Path", "minecraft:soul_soil", "infernalexp:soul_soil_path")

    M.press("Crimson Nylium Path", "minecraft:crimson_nylium", "infernalexp:crimson_nylium_path")

    M.press("Plate Nickel", "#c:ingots/nickel", "immersiveengineering:plate_nickel")

    M.press("Plate Uranium", "#c:ingots/uranium", "immersiveengineering:plate_uranium")

    M.press("Plate Constantan", "#c:ingots/constantan", "immersiveengineering:plate_constantan")

    M.press("Plate Silver", "#c:ingots/silver", "immersiveengineering:plate_silver")

    M.press("Plate Steel", "#c:ingots/steel", "immersiveengineering:plate_steel")

    M.press("Plate Lead", "#c:ingots/lead", "immersiveengineering:plate_lead")

    M.press("Plate Electrum", "#c:ingots/electrum", "immersiveengineering:plate_electrum")

    M.press("Plate Aluminum", "#c:ingots/aluminum", "immersiveengineering:plate_aluminum")

    M.craft({
        name     = "Small Scoria Brick Stairs",
        output   = "create:small_scoria_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:small_scoria_bricks",
        }
    })

    M.craft({
        name     = "Copper Tile Slab",
        output   = "create:copper_tile_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:copper_tiles",
        }
    })

    M.craft({
        name     = "Cut Dripstone Brick Wall",
        output   = "create:cut_dripstone_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_dripstone_bricks",
        }
    })

    M.craft({
        name     = "Cut Diorite Brick Slab",
        output   = "create:cut_diorite_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_diorite_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Limestone Slab",
        output   = "create:polished_cut_limestone_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_limestone",
        }
    })

    M.craft({
        name     = "Dark Oak Window",
        output   = "create:dark_oak_window",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            "   ",
        },
        key = {
            A = "minecraft:dark_oak_planks",
            B = "#c:glass_blocks/colorless",
        }
    })

    M.craft({
        name     = "Polished Cut Dripstone Slab",
        output   = "create:polished_cut_dripstone_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_dripstone",
        }
    })

    M.craft({
        name     = "Cut Crimsite Slab",
        output   = "create:cut_crimsite_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_crimsite",
        }
    })

    M.craft({
        name     = "Cut Limestone Slab",
        output   = "create:cut_limestone_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_limestone",
        }
    })

    M.craft({
        name     = "Cut Granite Slab",
        output   = "create:cut_granite_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_granite",
        }
    })

    M.craft({
        name     = "Small Limestone Bricks",
        output   = "create:small_limestone_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_limestone_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Andesite Bricks",
        output   = "create:cut_andesite_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_andesite_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Scoria Brick Stairs",
        output   = "create:cut_scoria_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_scoria_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Tuff Slab",
        output   = "create:polished_cut_tuff_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_tuff",
        }
    })

    M.smoke("Bread", "create:dough", "minecraft:bread")

    M.saw("Shaft", "create:andesite_alloy", "create:shaft", 6)

    M.saw("Bamboo Mosaic", "minecraft:bamboo_planks", "minecraft:bamboo_mosaic")

    M.saw("Wire Copper", "create:copper_sheet", "immersiveengineering:wire_copper", 2)

    M.saw("Wire Aluminum", "#c:plates/aluminum", "immersiveengineering:wire_aluminum", 2)

    M.saw("Wire Steel", "#c:plates/steel", "immersiveengineering:wire_steel", 2)

    M.saw("Wire Electrum", "#c:plates/electrum", "immersiveengineering:wire_electrum", 2)

    M.saw("Wire Lead", "#c:plates/lead", "immersiveengineering:wire_lead", 2)

    M.craft({
        name     = "Copper Tile Stairs",
        output   = "create:copper_tile_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:copper_tiles",
        }
    })

    M.craft({
        name     = "Polished Cut Granite Wall",
        output   = "create:polished_cut_granite_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:polished_cut_granite",
        }
    })

    M.craft({
        name     = "Polished Cut Andesite",
        output   = "create:polished_cut_andesite",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_andesite_slab",
        }
    })

    M.craft({
        name     = "Oxidized Copper Shingle Stairs",
        output   = "create:oxidized_copper_shingle_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:oxidized_copper_shingles",
        }
    })

    M.craft({
        name     = "Polished Cut Limestone Wall",
        output   = "create:polished_cut_limestone_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:polished_cut_limestone",
        }
    })

    M.craft({
        name     = "Cut Asurine Brick Slab",
        output   = "create:cut_asurine_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_asurine_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Calcite",
        output   = "create:polished_cut_calcite",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_calcite_slab",
        }
    })

    M.craft({
        name     = "Small Limestone Brick Stairs",
        output   = "create:small_limestone_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:small_limestone_bricks",
        }
    })

    M.craft({
        name     = "Cut Crimsite",
        output   = "create:cut_crimsite",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_crimsite_slab",
        }
    })

    M.craft({
        name     = "Cut Diorite Wall",
        output   = "create:cut_diorite_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_diorite",
        }
    })

    M.craft({
        name     = "Cut Tuff",
        output   = "create:cut_tuff",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_tuff_slab",
        }
    })

    M.craft({
        name     = "Small Andesite Bricks",
        output   = "create:small_andesite_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_andesite_brick_slab",
        }
    })

    M.smelt("Ingot Aluminum", "create:crushed_raw_aluminum", "immersiveengineering:ingot_aluminum")

    M.smelt("Ingot Uranium", "create:crushed_raw_uranium", "immersiveengineering:ingot_uranium")

    M.smelt("Silver Ingot", "create:crushed_raw_silver", "oreganized:silver_ingot")

    M.smelt("Ingot Lead", "create:crushed_raw_lead", "mekanism:ingot_lead")

    M.smelt("Copper Ingot", "create:crushed_raw_copper", "minecraft:copper_ingot")

    M.smelt("Ingot Osmium", "create:crushed_raw_osmium", "mekanism:ingot_osmium")

    M.smelt("Lead Ingot", "create:crushed_raw_lead", "thermal:lead_ingot")

    M.smelt("Glass", "create:framed_glass", "minecraft:glass")

    M.smelt("Zinc Ingot", "#c:raw_materials/zinc", "create:zinc_ingot")

    M.smelt("Glass Pane", "create:framed_glass_pane", "minecraft:glass_pane")

    M.smelt("Nickel Ingot", "create:crushed_raw_nickel", "thermal:nickel_ingot")

    M.smelt("Iron Ingot", "create:crushed_raw_iron", "minecraft:iron_ingot")

    M.smelt("Scoria", "minecraft:soul_sand", "create:scoria")

    M.smelt("Ingot Silver", "create:crushed_raw_silver", "immersiveengineering:ingot_silver")

    M.smelt("Ingot Tin", "create:crushed_raw_tin", "ic2:ingot_tin")

    M.smelt("Ingot Aluminium", "create:crushed_raw_aluminum", "ic2:ingot_aluminium")

    M.smelt("Tin Ingot", "create:crushed_raw_tin", "thermal:tin_ingot")

    M.smelt("Bread", "create:dough", "minecraft:bread")

    M.smelt("Ingot Nickel", "create:crushed_raw_nickel", "immersiveengineering:ingot_nickel")

    M.smelt("Gold Ingot", "create:crushed_raw_gold", "minecraft:gold_ingot")

    M.craft({
        name     = "Cut Scoria Slab",
        output   = "create:cut_scoria_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_scoria",
        }
    })

    M.craft({
        name     = "Cut Calcite Brick Stairs",
        output   = "create:cut_calcite_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_calcite_bricks",
        }
    })

    M.craft({
        name     = "Small Diorite Brick Slab",
        output   = "create:small_diorite_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_diorite_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Asurine",
        output   = "create:polished_cut_asurine",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_asurine_slab",
        }
    })

    M.craft({
        name     = "Oak Window",
        output   = "create:oak_window",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            "   ",
        },
        key = {
            A = "minecraft:oak_planks",
            B = "#c:glass_blocks/colorless",
        }
    })

    M.craft({
        name     = "Spruce Window",
        output   = "create:spruce_window",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            "   ",
        },
        key = {
            A = "minecraft:spruce_planks",
            B = "#c:glass_blocks/colorless",
        }
    })

    M.craft({
        name     = "Cut Diorite",
        output   = "create:cut_diorite",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_diorite_slab",
        }
    })

    M.craft({
        name     = "Small Deepslate Bricks",
        output   = "create:small_deepslate_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_deepslate_brick_slab",
        }
    })

    M.craft({
        name     = "Polished Cut Calcite Slab",
        output   = "create:polished_cut_calcite_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_calcite",
        }
    })

    M.craft({
        name     = "Waxed Oxidized Copper Shingle Stairs",
        output   = "create:waxed_oxidized_copper_shingle_stairs",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:oxidized_copper_shingle_stairs",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Waxed Oxidized Copper Tiles",
        output   = "create:waxed_oxidized_copper_tiles",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:oxidized_copper_tiles",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Waxed Copper Shingle Slab",
        output   = "create:waxed_copper_shingle_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:waxed_copper_shingles",
        }
    })

    M.craft({
        name     = "Waxed Oxidized Copper Shingle Slab",
        output   = "create:waxed_oxidized_copper_shingle_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:waxed_oxidized_copper_shingles",
        }
    })

    M.craft({
        name     = "Waxed Oxidized Copper Tile Stairs",
        output   = "create:waxed_oxidized_copper_tile_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:waxed_oxidized_copper_tiles",
        }
    })

    M.craft({
        name     = "Waxed Oxidized Copper Shingles",
        output   = "create:waxed_oxidized_copper_shingles",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:oxidized_copper_shingles",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Waxed Copper Tile Slab",
        output   = "create:waxed_copper_tile_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:waxed_copper_tiles",
        }
    })

    M.craft({
        name     = "Waxed Weathered Copper Tiles",
        output   = "create:waxed_weathered_copper_tiles",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:weathered_copper_tiles",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Waxed Weathered Copper Shingle Slab",
        output   = "create:waxed_weathered_copper_shingle_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:waxed_weathered_copper_shingles",
        }
    })

    M.craft({
        name     = "Waxed Exposed Copper Tiles",
        output   = "create:waxed_exposed_copper_tiles",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:exposed_copper_tiles",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Waxed Weathered Copper Tile Slab",
        output   = "create:waxed_weathered_copper_tile_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:waxed_weathered_copper_tiles",
        }
    })

    M.craft({
        name     = "Waxed Exposed Copper Shingles",
        output   = "create:waxed_exposed_copper_shingles",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:exposed_copper_shingles",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Waxed Copper Shingle Stairs",
        output   = "create:waxed_copper_shingle_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:waxed_copper_shingles",
        }
    })

    M.craft({
        name     = "Waxed Weathered Copper Shingles",
        output   = "create:waxed_weathered_copper_shingles",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:weathered_copper_shingles",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Waxed Copper Tiles",
        output   = "create:waxed_copper_tiles",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:copper_tiles",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Waxed Copper Shingles",
        output   = "create:waxed_copper_shingles",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:copper_shingles",
            B = "minecraft:honeycomb",
        }
    })

    M.craft({
        name     = "Waxed Weathered Copper Tile Stairs",
        output   = "create:waxed_weathered_copper_tile_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:waxed_weathered_copper_tiles",
        }
    })

    M.craft({
        name     = "Copper Backtank",
        output   = "create:copper_backtank",
        outCount = 1,
        pattern  = {
            "ABA",
            "CDC",
            " C ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:shaft",
            C = "minecraft:copper_ingot",
            D = "#c:storage_blocks/copper",
        }
    })

    M.craft({
        name     = "Tree Fertilizer",
        output   = "create:tree_fertilizer",
        outCount = 2,
        pattern  = {
            "AAB",
            "C  ",
            "   ",
        },
        key = {
            A = "#minecraft:small_flowers",
            B = "#create:upgrade_aquatic/coral",
            C = "minecraft:bone_meal",
        }
    })

    M.craft({
        name     = "Filter",
        output   = "create:filter",
        outCount = 1,
        pattern  = {
            "ABA",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:iron_nugget",
            B = "#minecraft:wool",
        }
    })

    M.craft({
        name     = "Cardboard Sword",
        output   = "create:cardboard_sword",
        outCount = 1,
        pattern  = {
            "A  ",
            "A  ",
            "B  ",
        },
        key = {
            A = "create:cardboard",
            B = "#c:rods/wooden",
        }
    })

    M.craft({
        name     = "Name Tag",
        output   = "minecraft:name_tag",
        outCount = 1,
        pattern  = {
            "ABC",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/black",
            B = "#c:strings",
            C = "create:cardboard",
        }
    })

    M.craft({
        name     = "Schedule",
        output   = "create:schedule",
        outCount = 4,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:plates/obsidian",
            B = "minecraft:paper",
        }
    })

    M.craft({
        name     = "Cardboard Leggings",
        output   = "create:cardboard_leggings",
        outCount = 1,
        pattern  = {
            "AAA",
            "A A",
            "A A",
        },
        key = {
            A = "create:cardboard",
        }
    })

    M.craft({
        name     = "Copper Diving Boots",
        output   = "create:copper_diving_boots",
        outCount = 1,
        pattern  = {
            "A A",
            "A A",
            "B B",
        },
        key = {
            A = "minecraft:copper_ingot",
            B = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Dough",
        output   = "create:dough",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:flours/wheat",
            B = "minecraft:water_bucket",
        }
    })

    M.craft({
        name     = "Cardboard Helmet",
        output   = "create:cardboard_helmet",
        outCount = 1,
        pattern  = {
            "AAA",
            "A A",
            "   ",
        },
        key = {
            A = "create:cardboard",
        }
    })

    M.craft({
        name     = "Linked Controller",
        output   = "create:linked_controller",
        outCount = 1,
        pattern  = {
            "AAA",
            " B ",
            "AAA",
        },
        key = {
            A = "#minecraft:wooden_buttons",
            B = "create:redstone_link",
        }
    })

    M.craft({
        name     = "Clipboard",
        output   = "create:clipboard",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "minecraft:paper",
            C = "minecraft:oak_planks",
        }
    })

    M.craft({
        name     = "Slime Ball",
        output   = "minecraft:slime_ball",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:dough",
            B = "#c:dyes/lime",
        }
    })

    M.craft({
        name     = "Crafting Blueprint",
        output   = "create:crafting_blueprint",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:painting",
            B = "minecraft:crafting_table",
        }
    })

    M.craft({
        name     = "Copper Diving Helmet",
        output   = "create:copper_diving_helmet",
        outCount = 1,
        pattern  = {
            "AAA",
            "ABA",
            "   ",
        },
        key = {
            A = "minecraft:copper_ingot",
            B = "#c:glass_blocks",
        }
    })

    M.craft({
        name     = "Chain",
        output   = "minecraft:chain",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "A  ",
        },
        key = {
            A = "create:zinc_nugget",
            B = "create:zinc_ingot",
        }
    })

    M.craft({
        name     = "Item Frame",
        output   = "minecraft:item_frame",
        outCount = 1,
        pattern  = {
            "AAA",
            "ABA",
            "AAA",
        },
        key = {
            A = "#c:rods/wooden",
            B = "create:cardboard",
        }
    })

    M.craft({
        name     = "Cardboard Chestplate",
        output   = "create:cardboard_chestplate",
        outCount = 1,
        pattern  = {
            "A A",
            "AAA",
            "AAA",
        },
        key = {
            A = "create:cardboard",
        }
    })

    M.craft({
        name     = "Package Filter",
        output   = "create:package_filter",
        outCount = 1,
        pattern  = {
            "ABA",
            "   ",
            "   ",
        },
        key = {
            A = "create:zinc_nugget",
            B = "#minecraft:wool",
        }
    })

    M.craft({
        name     = "Book",
        output   = "minecraft:book",
        outCount = 1,
        pattern  = {
            "ABB",
            "B  ",
            "   ",
        },
        key = {
            A = "create:cardboard",
            B = "minecraft:paper",
        }
    })

    M.craft({
        name     = "Attribute Filter",
        output   = "create:attribute_filter",
        outCount = 1,
        pattern  = {
            "ABA",
            "   ",
            "   ",
        },
        key = {
            A = "#c:nuggets/brass",
            B = "#minecraft:wool",
        }
    })

    M.craft({
        name     = "Cardboard Boots",
        output   = "create:cardboard_boots",
        outCount = 1,
        pattern  = {
            "A A",
            "A A",
            "   ",
        },
        key = {
            A = "create:cardboard",
        }
    })

    M.craft({
        name     = "Peculiar Bell",
        output   = "create:peculiar_bell",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "   ",
        },
        key = {
            A = "#c:storage_blocks/brass",
            B = "create:brass_sheet",
        }
    })

    M.craft({
        name     = "Minecart Coupling",
        output   = "create:minecart_coupling",
        outCount = 1,
        pattern  = {
            "  A",
            " B ",
            "A  ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:iron_sheet",
        }
    })

    M.craft({
        name     = "Brown Toolbox",
        output   = "create:brown_toolbox",
        outCount = 1,
        pattern  = {
            " A ",
            "BCB",
            " D ",
        },
        key = {
            A = "create:cogwheel",
            B = "create:golden_sheet",
            C = "#c:chests/wooden",
            D = "#c:leathers",
        }
    })

    M.craft({
        name     = "Cake",
        output   = "minecraft:cake",
        outCount = 1,
        pattern  = {
            " A ",
            "BCB",
            " D ",
        },
        key = {
            A = "minecraft:milk_bucket",
            B = "minecraft:sugar",
            C = "minecraft:egg",
            D = "#c:foods/dough",
        }
    })

    M.craft({
        name     = "Brass Block",
        output   = "create:brass_block",
        outCount = 1,
        pattern  = {
            "AAA",
            "AAA",
            "AAA",
        },
        key = {
            A = "create:brass_ingot",
        }
    })

    M.craft({
        name     = "Cardboard",
        output   = "create:cardboard",
        outCount = 4,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:bound_cardboard_block",
        }
    })

    M.craft({
        name     = "Zinc Ingot",
        output   = "create:zinc_ingot",
        outCount = 1,
        pattern  = {
            "AAA",
            "AAA",
            "AAA",
        },
        key = {
            A = "create:zinc_nugget",
        }
    })

    M.craft({
        name     = "Zinc Nugget",
        output   = "create:zinc_nugget",
        outCount = 9,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:zinc_ingot",
        }
    })

    M.craft({
        name     = "Brass Ingot",
        output   = "create:brass_ingot",
        outCount = 1,
        pattern  = {
            "AAA",
            "AAA",
            "AAA",
        },
        key = {
            A = "#c:nuggets/brass",
        }
    })

    M.craft({
        name     = "Experience Block",
        output   = "create:experience_block",
        outCount = 1,
        pattern  = {
            "AAA",
            "AAA",
            "AAA",
        },
        key = {
            A = "create:experience_nugget",
        }
    })

    M.craft({
        name     = "Andesite Alloy",
        output   = "create:andesite_alloy",
        outCount = 9,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:andesite_alloy_block",
        }
    })

    M.craft({
        name     = "Red Sand Paper",
        output   = "create:red_sand_paper",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:paper",
            B = "#c:sands/red",
        }
    })

    M.craft({
        name     = "Copper Nugget",
        output   = "create:copper_nugget",
        outCount = 9,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:copper_ingot",
        }
    })

    M.craft({
        name     = "Rose Quartz Tiles",
        output   = "create:rose_quartz_tiles",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_rose_quartz_tiles",
        }
    })

    M.craft({
        name     = "Raw Zinc",
        output   = "create:raw_zinc",
        outCount = 9,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:raw_zinc_block",
        }
    })

    M.craft({
        name     = "Small Rose Quartz Tiles",
        output   = "create:small_rose_quartz_tiles",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:rose_quartz_tiles",
        }
    })

    M.craft({
        name     = "Bound Cardboard Block",
        output   = "create:bound_cardboard_block",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cardboard_block",
            B = "#c:strings",
        }
    })

    M.craft({
        name     = "Cardboard Block",
        output   = "create:cardboard_block",
        outCount = 1,
        pattern  = {
            "AA ",
            "AA ",
            "   ",
        },
        key = {
            A = "create:cardboard",
        }
    })

    M.craft({
        name     = "Sand Paper",
        output   = "create:sand_paper",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:paper",
            B = "#c:sands/colorless",
        }
    })

    M.craft({
        name     = "Andesite Alloy Block",
        output   = "create:andesite_alloy_block",
        outCount = 1,
        pattern  = {
            "AAA",
            "AAA",
            "AAA",
        },
        key = {
            A = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Brass Nugget",
        output   = "create:brass_nugget",
        outCount = 9,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:brass_ingot",
        }
    })

    M.craft({
        name     = "Transmitter",
        output   = "create:transmitter",
        outCount = 1,
        pattern  = {
            " A ",
            "BBB",
            " C ",
        },
        key = {
            A = "minecraft:lightning_rod",
            B = "create:copper_sheet",
            C = "#c:dusts/redstone",
        }
    })

    M.craft({
        name     = "Copper Ingot",
        output   = "minecraft:copper_ingot",
        outCount = 1,
        pattern  = {
            "AAA",
            "AAA",
            "AAA",
        },
        key = {
            A = "#c:nuggets/copper",
        }
    })

    M.craft({
        name     = "Experience Nugget",
        output   = "create:experience_nugget",
        outCount = 9,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:experience_block",
        }
    })

    M.craft({
        name     = "Zinc Block",
        output   = "create:zinc_block",
        outCount = 1,
        pattern  = {
            "AAA",
            "AAA",
            "AAA",
        },
        key = {
            A = "create:zinc_ingot",
        }
    })

    M.craft({
        name     = "Raw Zinc Block",
        output   = "create:raw_zinc_block",
        outCount = 1,
        pattern  = {
            "AAA",
            "AAA",
            "AAA",
        },
        key = {
            A = "create:raw_zinc",
        }
    })

    M.craft({
        name     = "Rose Quartz",
        output   = "create:rose_quartz",
        outCount = 1,
        pattern  = {
            "ABB",
            "BBB",
            "BBB",
        },
        key = {
            A = "#c:gems/quartz",
            B = "#c:dusts/redstone",
        }
    })

    M.craft({
        name     = "Electron Tube",
        output   = "create:electron_tube",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "   ",
        },
        key = {
            A = "create:polished_rose_quartz",
            B = "create:iron_sheet",
        }
    })

    M.craft({
        name     = "Scorchia",
        output   = "create:scorchia",
        outCount = 8,
        pattern  = {
            "AAA",
            "ABA",
            "AAA",
        },
        key = {
            A = "create:scoria",
            B = "#c:dyes/black",
        }
    })

    M.craft({
        name     = "Brass Hand",
        output   = "create:brass_hand",
        outCount = 1,
        pattern  = {
            " A ",
            "BBB",
            " B ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:brass_sheet",
        }
    })

    M.craft({
        name     = "Rotation Speed Controller",
        output   = "create:rotation_speed_controller",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "   ",
        },
        key = {
            A = "create:precision_mechanism",
            B = "create:brass_casing",
        }
    })

    M.craft({
        name     = "White Sail",
        output   = "create:white_sail",
        outCount = 2,
        pattern  = {
            "AB ",
            "BC ",
            "   ",
        },
        key = {
            A = "#minecraft:wool",
            B = "#c:rods/wooden",
            C = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Orange Seat",
        output   = "create:orange_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:orange_wool",
            B = "#minecraft:wooden_slabs",
        }
    })

    M.craft({
        name     = "Cogwheel",
        output   = "create:cogwheel",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:shaft",
            B = "minecraft:oak_planks",
        }
    })

    M.craft({
        name     = "Black Seat",
        output   = "create:black_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/black",
            B = "#create:seats",
        }
    })

    M.craft({
        name     = "Steam Engine",
        output   = "create:steam_engine",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:golden_sheet",
            B = "create:andesite_alloy",
            C = "#c:storage_blocks/copper",
        }
    })

    M.craft({
        name     = "Wrench",
        output   = "create:wrench",
        outCount = 1,
        pattern  = {
            "AA ",
            "AB ",
            " C ",
        },
        key = {
            A = "create:golden_sheet",
            B = "create:cogwheel",
            C = "#c:rods/wooden",
        }
    })

    M.craft({
        name     = "Metal Girder",
        output   = "create:metal_girder",
        outCount = 8,
        pattern  = {
            "AAA",
            "BBB",
            "   ",
        },
        key = {
            A = "create:iron_sheet",
            B = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Framed Glass Door",
        output   = "create:framed_glass_door",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#minecraft:wooden_doors",
            B = "create:framed_glass",
        }
    })

    M.craft({
        name     = "Brown Seat",
        output   = "create:brown_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/brown",
            B = "#create:seats",
        }
    })

    M.craft({
        name     = "Pink Valve Handle",
        output   = "create:pink_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/pink",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Pink Seat",
        output   = "create:pink_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/pink",
            B = "#create:seats",
        }
    })

    M.craft({
        name     = "Elevator Pulley",
        output   = "create:elevator_pulley",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:brass_casing",
            B = "minecraft:dried_kelp_block",
            C = "create:iron_sheet",
        }
    })

    M.craft({
        name     = "Brown Valve Handle",
        output   = "create:brown_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/brown",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Clockwork Bearing",
        output   = "create:clockwork_bearing",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "#minecraft:wooden_slabs",
            B = "create:brass_casing",
            C = "create:electron_tube",
        }
    })

    M.craft({
        name     = "Controls",
        output   = "create:controls",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "minecraft:lever",
            B = "create:railway_casing",
            C = "create:precision_mechanism",
        }
    })

    M.craft({
        name     = "Framed Glass Trapdoor",
        output   = "create:framed_glass_trapdoor",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#minecraft:wooden_trapdoors",
            B = "create:framed_glass",
        }
    })

    M.craft({
        name     = "Mechanical Mixer",
        output   = "create:mechanical_mixer",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:cogwheel",
            B = "create:andesite_casing",
            C = "create:whisk",
        }
    })

    M.craft({
        name     = "White Seat",
        output   = "create:white_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:white_wool",
            B = "#minecraft:wooden_slabs",
        }
    })

    M.craft({
        name     = "Mechanical Crafter",
        output   = "create:mechanical_crafter",
        outCount = 3,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:electron_tube",
            B = "create:brass_casing",
            C = "minecraft:crafting_table",
        }
    })

    M.craft({
        name     = "Mechanical Harvester",
        output   = "create:mechanical_harvester",
        outCount = 1,
        pattern  = {
            "ABA",
            "ABA",
            " C ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:iron_sheet",
            C = "create:andesite_casing",
        }
    })

    M.craft({
        name     = "Purple Seat",
        output   = "create:purple_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/purple",
            B = "#create:seats",
        }
    })

    M.craft({
        name     = "Mechanical Saw",
        output   = "create:mechanical_saw",
        outCount = 1,
        pattern  = {
            " A ",
            "ABA",
            " C ",
        },
        key = {
            A = "create:iron_sheet",
            B = "minecraft:iron_ingot",
            C = "create:andesite_casing",
        }
    })

    M.craft({
        name     = "Green Valve Handle",
        output   = "create:green_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/green",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Brass Door",
        output   = "create:brass_door",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#minecraft:wooden_doors",
            B = "create:brass_casing",
        }
    })

    M.craft({
        name     = "Green Seat",
        output   = "create:green_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/green",
            B = "#create:seats",
        }
    })

    M.craft({
        name     = "Track Station",
        output   = "create:track_station",
        outCount = 2,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:railway_casing",
            B = "minecraft:compass",
        }
    })

    M.craft({
        name     = "Smart Chute",
        output   = "create:smart_chute",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:brass_sheet",
            B = "create:chute",
            C = "create:electron_tube",
        }
    })

    M.craft({
        name     = "Chute",
        output   = "create:chute",
        outCount = 4,
        pattern  = {
            "A  ",
            "B  ",
            "A  ",
        },
        key = {
            A = "create:iron_sheet",
            B = "minecraft:iron_ingot",
        }
    })

    M.craft({
        name     = "Fluid Valve",
        output   = "create:fluid_valve",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:iron_sheet",
            B = "create:fluid_pipe",
        }
    })

    M.craft({
        name     = "Item Vault",
        output   = "create:item_vault",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "A  ",
        },
        key = {
            A = "create:iron_sheet",
            B = "#c:barrels/wooden",
        }
    })

    M.craft({
        name     = "Sticker",
        output   = "create:sticker",
        outCount = 1,
        pattern  = {
            "ABA",
            "CDC",
            "   ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "#c:slimeballs",
            C = "minecraft:cobblestone",
            D = "#c:dusts/redstone",
        }
    })

    M.craft({
        name     = "Track Signal",
        output   = "create:track_signal",
        outCount = 4,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:railway_casing",
            B = "create:electron_tube",
        }
    })

    M.craft({
        name     = "Gearbox",
        output   = "create:gearbox",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:vertical_gearbox",
        }
    })

    M.craft({
        name     = "Encased Chain Drive",
        output   = "create:encased_chain_drive",
        outCount = 1,
        pattern  = {
            "ABB",
            "B  ",
            "   ",
        },
        key = {
            A = "create:andesite_casing",
            B = "create:zinc_nugget",
        }
    })

    M.craft({
        name     = "Gearshift",
        output   = "create:gearshift",
        outCount = 1,
        pattern  = {
            "ABC",
            "   ",
            "   ",
        },
        key = {
            A = "create:andesite_casing",
            B = "create:cogwheel",
            C = "#c:dusts/redstone",
        }
    })

    M.craft({
        name     = "Portable Storage Interface",
        output   = "create:portable_storage_interface",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:andesite_casing",
            B = "create:chute",
        }
    })

    M.craft({
        name     = "Water Wheel",
        output   = "create:water_wheel",
        outCount = 1,
        pattern  = {
            "AAA",
            "ABA",
            "AAA",
        },
        key = {
            A = "minecraft:oak_planks",
            B = "create:shaft",
        }
    })

    M.craft({
        name     = "Red Seat",
        output   = "create:red_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:red_wool",
            B = "#minecraft:wooden_slabs",
        }
    })

    M.craft({
        name     = "Andesite Door",
        output   = "create:andesite_door",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#minecraft:wooden_doors",
            B = "create:andesite_casing",
        }
    })

    M.craft({
        name     = "Piston Extension Pole",
        output   = "create:piston_extension_pole",
        outCount = 8,
        pattern  = {
            "A  ",
            "B  ",
            "A  ",
        },
        key = {
            A = "minecraft:oak_planks",
            B = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Large Cogwheel",
        output   = "create:large_cogwheel",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cogwheel",
            B = "minecraft:oak_planks",
        }
    })

    M.craft({
        name     = "Red Valve Handle",
        output   = "create:red_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/red",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Speedometer",
        output   = "create:speedometer",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:stressometer",
        }
    })

    M.craft({
        name     = "Lime Seat",
        output   = "create:lime_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:lime_wool",
            B = "#minecraft:wooden_slabs",
        }
    })

    M.craft({
        name     = "Super Glue",
        output   = "create:super_glue",
        outCount = 1,
        pattern  = {
            "AB ",
            "CA ",
            "   ",
        },
        key = {
            A = "#c:slimeballs",
            B = "create:iron_sheet",
            C = "minecraft:iron_nugget",
        }
    })

    M.craft({
        name     = "Turntable",
        output   = "create:turntable",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "   ",
        },
        key = {
            A = "#minecraft:wooden_slabs",
            B = "create:shaft",
        }
    })

    M.craft({
        name     = "Cyan Valve Handle",
        output   = "create:cyan_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/cyan",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Hand Crank",
        output   = "create:hand_crank",
        outCount = 1,
        pattern  = {
            "AAA",
            "  B",
            "   ",
        },
        key = {
            A = "minecraft:oak_planks",
            B = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Chain Conveyor",
        output   = "create:chain_conveyor",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            " A ",
        },
        key = {
            A = "create:andesite_casing",
            B = "create:large_cogwheel",
        }
    })

    M.craft({
        name     = "Lime Valve Handle",
        output   = "create:lime_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/lime",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Depot",
        output   = "create:depot",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:andesite_casing",
        }
    })

    M.craft({
        name     = "Windmill Bearing",
        output   = "create:windmill_bearing",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "#minecraft:wooden_slabs",
            B = "minecraft:stone",
            C = "create:shaft",
        }
    })

    M.craft({
        name     = "Hose Pulley",
        output   = "create:hose_pulley",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:copper_casing",
            B = "minecraft:dried_kelp_block",
            C = "create:copper_sheet",
        }
    })

    M.craft({
        name     = "Contraption Controls",
        output   = "create:contraption_controls",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "#minecraft:buttons",
            B = "create:andesite_casing",
            C = "create:electron_tube",
        }
    })

    M.craft({
        name     = "Metal Bracket",
        output   = "create:metal_bracket",
        outCount = 4,
        pattern  = {
            "AAA",
            "BCB",
            "   ",
        },
        key = {
            A = "minecraft:iron_nugget",
            B = "minecraft:iron_ingot",
            C = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Fluid Tank",
        output   = "create:fluid_tank",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "A  ",
        },
        key = {
            A = "create:copper_sheet",
            B = "#c:barrels/wooden",
        }
    })

    M.craft({
        name     = "Gray Seat",
        output   = "create:gray_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:gray_wool",
            B = "#minecraft:wooden_slabs",
        }
    })

    M.craft({
        name     = "Cyan Seat",
        output   = "create:cyan_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:cyan_wool",
            B = "#minecraft:wooden_slabs",
        }
    })

    M.craft({
        name     = "Mechanical Bearing",
        output   = "create:mechanical_bearing",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "#minecraft:wooden_slabs",
            B = "create:andesite_casing",
            C = "create:shaft",
        }
    })

    M.craft({
        name     = "Belt Connector",
        output   = "create:belt_connector",
        outCount = 1,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "minecraft:dried_kelp",
        }
    })

    M.craft({
        name     = "Sticky Mechanical Piston",
        output   = "create:sticky_mechanical_piston",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "   ",
        },
        key = {
            A = "#c:slimeballs",
            B = "create:mechanical_piston",
        }
    })

    M.craft({
        name     = "Mechanical Plough",
        output   = "create:mechanical_plough",
        outCount = 1,
        pattern  = {
            "AAA",
            "BBB",
            " C ",
        },
        key = {
            A = "create:iron_sheet",
            B = "create:andesite_alloy",
            C = "create:andesite_casing",
        }
    })

    M.craft({
        name     = "White Valve Handle",
        output   = "create:white_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/white",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Orange Valve Handle",
        output   = "create:orange_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/orange",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Deployer",
        output   = "create:deployer",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:electron_tube",
            B = "create:andesite_casing",
            C = "create:brass_hand",
        }
    })

    M.craft({
        name     = "Sequenced Gearshift",
        output   = "create:sequenced_gearshift",
        outCount = 1,
        pattern  = {
            "ABC",
            "   ",
            "   ",
        },
        key = {
            A = "create:brass_casing",
            B = "create:cogwheel",
            C = "create:electron_tube",
        }
    })

    M.craft({
        name     = "Smart Fluid Pipe",
        output   = "create:smart_fluid_pipe",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:brass_sheet",
            B = "create:fluid_pipe",
            C = "create:electron_tube",
        }
    })

    M.craft({
        name     = "Steam Whistle",
        output   = "create:steam_whistle",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "   ",
        },
        key = {
            A = "create:golden_sheet",
            B = "minecraft:copper_ingot",
        }
    })

    M.craft({
        name     = "Mechanical Roller",
        output   = "create:mechanical_roller",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:electron_tube",
            B = "create:andesite_casing",
            C = "create:crushing_wheel",
        }
    })

    M.craft({
        name     = "Mechanical Piston",
        output   = "create:mechanical_piston",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "#minecraft:wooden_slabs",
            B = "create:andesite_casing",
            C = "create:piston_extension_pole",
        }
    })

    M.craft({
        name     = "Wooden Bracket",
        output   = "create:wooden_bracket",
        outCount = 4,
        pattern  = {
            "AAA",
            "BCB",
            "   ",
        },
        key = {
            A = "#c:rods/wooden",
            B = "minecraft:oak_planks",
            C = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Analog Lever",
        output   = "create:analog_lever",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "   ",
        },
        key = {
            A = "#c:rods/wooden",
            B = "create:andesite_casing",
        }
    })

    M.craft({
        name     = "Purple Valve Handle",
        output   = "create:purple_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/purple",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Crafter Slot Cover",
        output   = "create:crafter_slot_cover",
        outCount = 1,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "#c:nuggets/brass",
        }
    })

    M.craft({
        name     = "Cart Assembler",
        output   = "create:cart_assembler",
        outCount = 1,
        pattern  = {
            "ABA",
            "C C",
            "   ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "#c:dusts/redstone",
            C = "minecraft:oak_log",
        }
    })

    M.craft({
        name     = "Mysterious Cuckoo Clock",
        output   = "create:mysterious_cuckoo_clock",
        outCount = 1,
        pattern  = {
            " A ",
            "ABA",
            " A ",
        },
        key = {
            A = "#c:gunpowders",
            B = "create:cuckoo_clock",
        }
    })

    M.craft({
        name     = "Shaft",
        output   = "create:shaft",
        outCount = 8,
        pattern  = {
            "A  ",
            "A  ",
            "   ",
        },
        key = {
            A = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Empty Blaze Burner",
        output   = "create:empty_blaze_burner",
        outCount = 1,
        pattern  = {
            " A ",
            "ABA",
            " A ",
        },
        key = {
            A = "create:iron_sheet",
            B = "#c:netherracks",
        }
    })

    M.craft({
        name     = "Cuckoo Clock",
        output   = "create:cuckoo_clock",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "minecraft:oak_planks",
            B = "create:andesite_casing",
            C = "minecraft:clock",
        }
    })

    M.craft({
        name     = "Stressometer",
        output   = "create:stressometer",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:speedometer",
        }
    })

    M.craft({
        name     = "Copper Valve Handle",
        output   = "create:copper_valve_handle",
        outCount = 1,
        pattern  = {
            "AAA",
            " B ",
            "   ",
        },
        key = {
            A = "create:copper_sheet",
            B = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Blue Seat",
        output   = "create:blue_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:blue_wool",
            B = "#minecraft:wooden_slabs",
        }
    })

    M.craft({
        name     = "Vertical Gearbox",
        output   = "create:vertical_gearbox",
        outCount = 1,
        pattern  = {
            "A A",
            " B ",
            "A A",
        },
        key = {
            A = "create:cogwheel",
            B = "create:andesite_casing",
        }
    })

    M.craft({
        name     = "Fluid Pipe",
        output   = "create:fluid_pipe",
        outCount = 4,
        pattern  = {
            "A  ",
            "B  ",
            "A  ",
        },
        key = {
            A = "create:copper_sheet",
            B = "minecraft:copper_ingot",
        }
    })

    M.craft({
        name     = "Magenta Valve Handle",
        output   = "create:magenta_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/magenta",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Blue Valve Handle",
        output   = "create:blue_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/blue",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Mechanical Press",
        output   = "create:mechanical_press",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:shaft",
            B = "create:andesite_casing",
            C = "#c:storage_blocks/iron",
        }
    })

    M.craft({
        name     = "Clutch",
        output   = "create:clutch",
        outCount = 1,
        pattern  = {
            "ABC",
            "   ",
            "   ",
        },
        key = {
            A = "create:andesite_casing",
            B = "create:shaft",
            C = "#c:dusts/redstone",
        }
    })

    M.craft({
        name     = "Secondary Linear Chassis",
        output   = "create:secondary_linear_chassis",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:linear_chassis",
        }
    })

    M.craft({
        name     = "Light Blue Seat",
        output   = "create:light_blue_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:light_blue_wool",
            B = "#minecraft:wooden_slabs",
        }
    })

    M.craft({
        name     = "Light Blue Valve Handle",
        output   = "create:light_blue_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/light_blue",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Controller Rail",
        output   = "create:controller_rail",
        outCount = 6,
        pattern  = {
            "A A",
            "ABA",
            "ACA",
        },
        key = {
            A = "minecraft:gold_ingot",
            B = "#c:rods/wooden",
            C = "create:electron_tube",
        }
    })

    M.craft({
        name     = "Magenta Seat",
        output   = "create:magenta_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:magenta_wool",
            B = "#minecraft:wooden_slabs",
        }
    })

    M.craft({
        name     = "Minecart",
        output   = "minecraft:minecart",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:minecart_contraption",
        }
    })

    M.craft({
        name     = "Mechanical Pump",
        output   = "create:mechanical_pump",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cogwheel",
            B = "create:fluid_pipe",
        }
    })

    M.craft({
        name     = "Light Gray Seat",
        output   = "create:light_gray_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/light_gray",
            B = "#create:seats",
        }
    })

    M.craft({
        name     = "Train Trapdoor",
        output   = "create:train_trapdoor",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#minecraft:wooden_trapdoors",
            B = "create:railway_casing",
        }
    })

    M.craft({
        name     = "Placard",
        output   = "create:placard",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:item_frame",
            B = "create:brass_sheet",
        }
    })

    M.craft({
        name     = "Furnace Minecart",
        output   = "minecraft:furnace_minecart",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:furnace_minecart_contraption",
        }
    })

    M.craft({
        name     = "Linear Chassis",
        output   = "create:linear_chassis",
        outCount = 3,
        pattern  = {
            " A ",
            "BBB",
            " A ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "minecraft:oak_log",
        }
    })

    M.craft({
        name     = "Basin",
        output   = "create:basin",
        outCount = 1,
        pattern  = {
            "A A",
            "AAA",
            "   ",
        },
        key = {
            A = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Gantry Shaft",
        output   = "create:gantry_shaft",
        outCount = 8,
        pattern  = {
            "A  ",
            "B  ",
            "A  ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "#c:dusts/redstone",
        }
    })

    M.craft({
        name     = "Sail Frame",
        output   = "create:sail_frame",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:white_sail",
        }
    })

    M.craft({
        name     = "Black Valve Handle",
        output   = "create:black_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/black",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Millstone",
        output   = "create:millstone",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:cogwheel",
            B = "create:andesite_casing",
            C = "minecraft:stone",
        }
    })

    M.craft({
        name     = "Mechanical Drill",
        output   = "create:mechanical_drill",
        outCount = 1,
        pattern  = {
            " A ",
            "ABA",
            " C ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "minecraft:iron_ingot",
            C = "create:andesite_casing",
        }
    })

    M.craft({
        name     = "Rope Pulley",
        output   = "create:rope_pulley",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:andesite_casing",
            B = "#minecraft:wool",
            C = "create:iron_sheet",
        }
    })

    M.craft({
        name     = "Gray Valve Handle",
        output   = "create:gray_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/gray",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Spout",
        output   = "create:spout",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "   ",
        },
        key = {
            A = "create:copper_casing",
            B = "minecraft:dried_kelp",
        }
    })

    M.craft({
        name     = "Rose Quartz Lamp",
        output   = "create:rose_quartz_lamp",
        outCount = 1,
        pattern  = {
            "ABC",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_rose_quartz",
            B = "#c:dusts/redstone",
            C = "create:zinc_ingot",
        }
    })

    M.craft({
        name     = "Light Gray Valve Handle",
        output   = "create:light_gray_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/light_gray",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Display Board",
        output   = "create:display_board",
        outCount = 2,
        pattern  = {
            "ABA",
            "   ",
            "   ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:electron_tube",
        }
    })

    M.craft({
        name     = "Weighted Ejector",
        output   = "create:weighted_ejector",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:golden_sheet",
            B = "create:depot",
            C = "create:cogwheel",
        }
    })

    M.craft({
        name     = "Propeller",
        output   = "create:propeller",
        outCount = 1,
        pattern  = {
            " A ",
            "ABA",
            " A ",
        },
        key = {
            A = "create:iron_sheet",
            B = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Track Observer",
        output   = "create:track_observer",
        outCount = 2,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:railway_casing",
            B = "minecraft:stone_pressure_plate",
        }
    })

    M.craft({
        name     = "Portable Fluid Interface",
        output   = "create:portable_fluid_interface",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:copper_casing",
            B = "create:chute",
        }
    })

    M.craft({
        name     = "Adjustable Chain Gearshift",
        output   = "create:adjustable_chain_gearshift",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:encased_chain_drive",
            B = "create:electron_tube",
        }
    })

    M.craft({
        name     = "Encased Fan",
        output   = "create:encased_fan",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:shaft",
            B = "create:andesite_casing",
            C = "create:propeller",
        }
    })

    M.craft({
        name     = "Train Door",
        output   = "create:train_door",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#minecraft:wooden_doors",
            B = "create:railway_casing",
        }
    })

    M.craft({
        name     = "Whisk",
        output   = "create:whisk",
        outCount = 1,
        pattern  = {
            " A ",
            "BAB",
            "BBB",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:iron_sheet",
        }
    })

    M.craft({
        name     = "Radial Chassis",
        output   = "create:radial_chassis",
        outCount = 3,
        pattern  = {
            " A ",
            "BAB",
            " A ",
        },
        key = {
            A = "minecraft:oak_log",
            B = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Yellow Valve Handle",
        output   = "create:yellow_valve_handle",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/yellow",
            B = "#create:valve_handles",
        }
    })

    M.craft({
        name     = "Nozzle",
        output   = "create:nozzle",
        outCount = 1,
        pattern  = {
            " A ",
            " B ",
            "AAA",
        },
        key = {
            A = "create:andesite_alloy",
            B = "#minecraft:wool",
        }
    })

    M.craft({
        name     = "Flywheel",
        output   = "create:flywheel",
        outCount = 1,
        pattern  = {
            "AAA",
            "ABA",
            "AAA",
        },
        key = {
            A = "create:brass_ingot",
            B = "create:shaft",
        }
    })

    M.craft({
        name     = "Item Drain",
        output   = "create:item_drain",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "   ",
        },
        key = {
            A = "minecraft:iron_bars",
            B = "create:copper_casing",
        }
    })

    M.craft({
        name     = "Yellow Seat",
        output   = "create:yellow_seat",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:yellow_wool",
            B = "#minecraft:wooden_slabs",
        }
    })

    M.craft({
        name     = "Gantry Carriage",
        output   = "create:gantry_carriage",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "#minecraft:wooden_slabs",
            B = "create:andesite_casing",
            C = "create:cogwheel",
        }
    })

    M.craft({
        name     = "Copper Door",
        output   = "create:copper_door",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#minecraft:wooden_doors",
            B = "create:copper_casing",
        }
    })

    M.craft({
        name     = "Nixie Tube",
        output   = "create:nixie_tube",
        outCount = 4,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:electron_tube",
        }
    })

    M.craft({
        name     = "Large Water Wheel",
        output   = "create:large_water_wheel",
        outCount = 1,
        pattern  = {
            "AAA",
            "ABA",
            "AAA",
        },
        key = {
            A = "minecraft:oak_planks",
            B = "create:water_wheel",
        }
    })

    M.craft({
        name     = "Goggles",
        output   = "create:goggles",
        outCount = 1,
        pattern  = {
            " A ",
            "BCB",
            "   ",
        },
        key = {
            A = "#c:strings",
            B = "#c:glass_blocks",
            C = "create:golden_sheet",
        }
    })

    M.craft({
        name     = "Mechanical Arm",
        output   = "create:mechanical_arm",
        outCount = 1,
        pattern  = {
            "AAB",
            "A  ",
            "CD ",
        },
        key = {
            A = "create:brass_sheet",
            B = "create:andesite_alloy",
            C = "create:precision_mechanism",
            D = "create:brass_casing",
        }
    })

    M.craft({
        name     = "Yellow Table Cloth",
        output   = "create:yellow_table_cloth",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/yellow",
            B = "#create:dyed_table_cloths",
        }
    })

    M.craft({
        name     = "Light Gray Table Cloth",
        output   = "create:light_gray_table_cloth",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/light_gray",
            B = "#create:dyed_table_cloths",
        }
    })

    M.craft({
        name     = "Brown Table Cloth",
        output   = "create:brown_table_cloth",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/brown",
            B = "#create:dyed_table_cloths",
        }
    })

    M.craft({
        name     = "White Postbox",
        output   = "create:white_postbox",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/white",
            B = "#create:postboxes",
        }
    })

    M.craft({
        name     = "Lime Table Cloth",
        output   = "create:lime_table_cloth",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/lime",
            B = "#create:dyed_table_cloths",
        }
    })

    M.craft({
        name     = "Yellow Postbox",
        output   = "create:yellow_postbox",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/yellow",
            B = "#create:postboxes",
        }
    })

    M.craft({
        name     = "Light Blue Postbox",
        output   = "create:light_blue_postbox",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/light_blue",
            B = "#create:postboxes",
        }
    })

    M.craft({
        name     = "Blue Table Cloth",
        output   = "create:blue_table_cloth",
        outCount = 2,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:blue_wool",
            B = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Gray Postbox",
        output   = "create:gray_postbox",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/gray",
            B = "#create:postboxes",
        }
    })

    M.craft({
        name     = "Redstone Requester",
        output   = "create:redstone_requester",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:redstone_requester",
        }
    })

    M.craft({
        name     = "Cyan Postbox",
        output   = "create:cyan_postbox",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/cyan",
            B = "#create:postboxes",
        }
    })

    M.craft({
        name     = "Light Blue Table Cloth",
        output   = "create:light_blue_table_cloth",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/light_blue",
            B = "#create:dyed_table_cloths",
        }
    })

    M.craft({
        name     = "Green Postbox",
        output   = "create:green_postbox",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/green",
            B = "#create:postboxes",
        }
    })

    M.craft({
        name     = "Stock Link",
        output   = "create:stock_link",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:stock_link",
        }
    })

    M.craft({
        name     = "Purple Postbox",
        output   = "create:purple_postbox",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/purple",
            B = "#create:postboxes",
        }
    })

    M.craft({
        name     = "Red Table Cloth",
        output   = "create:red_table_cloth",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:red_table_cloth",
        }
    })

    M.craft({
        name     = "Repackager",
        output   = "create:repackager",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:packager",
        }
    })

    M.craft({
        name     = "Content Observer",
        output   = "create:content_observer",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:electron_tube",
            B = "create:brass_casing",
            C = "minecraft:observer",
        }
    })

    M.craft({
        name     = "Pulse Timer",
        output   = "create:pulse_timer",
        outCount = 1,
        pattern  = {
            "ABC",
            "DDD",
            "   ",
        },
        key = {
            A = "minecraft:amethyst_shard",
            B = "create:brass_sheet",
            C = "minecraft:redstone_torch",
            D = "minecraft:stone",
        }
    })

    M.craft({
        name     = "Gray Table Cloth",
        output   = "create:gray_table_cloth",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/gray",
            B = "#create:dyed_table_cloths",
        }
    })

    M.craft({
        name     = "Brown Postbox",
        output   = "create:brown_postbox",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/brown",
            B = "#create:postboxes",
        }
    })

    M.craft({
        name     = "Orange Table Cloth",
        output   = "create:orange_table_cloth",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/orange",
            B = "#create:dyed_table_cloths",
        }
    })

    M.craft({
        name     = "Stock Ticker",
        output   = "create:stock_ticker",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:stock_ticker",
        }
    })

    M.craft({
        name     = "Black Table Cloth",
        output   = "create:black_table_cloth",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/black",
            B = "#create:dyed_table_cloths",
        }
    })

    M.craft({
        name     = "Factory Gauge",
        output   = "create:factory_gauge",
        outCount = 2,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:stock_link",
            B = "create:precision_mechanism",
        }
    })

    M.craft({
        name     = "Magenta Postbox",
        output   = "create:magenta_postbox",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/magenta",
            B = "#create:postboxes",
        }
    })

    M.craft({
        name     = "Purple Table Cloth",
        output   = "create:purple_table_cloth",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/purple",
            B = "#create:dyed_table_cloths",
        }
    })

    M.craft({
        name     = "Pulse Repeater",
        output   = "create:pulse_repeater",
        outCount = 1,
        pattern  = {
            "ABC",
            "DDD",
            "   ",
        },
        key = {
            A = "#c:dusts/redstone",
            B = "create:brass_sheet",
            C = "minecraft:redstone_torch",
            D = "minecraft:stone",
        }
    })

    M.craft({
        name     = "Blue Postbox",
        output   = "create:blue_postbox",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/blue",
            B = "#create:postboxes",
        }
    })

    M.craft({
        name     = "Display Link",
        output   = "create:display_link",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "   ",
        },
        key = {
            A = "create:transmitter",
            B = "create:brass_casing",
        }
    })

    M.craft({
        name     = "Pink Table Cloth",
        output   = "create:pink_table_cloth",
        outCount = 2,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:pink_wool",
            B = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Orange Postbox",
        output   = "create:orange_postbox",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/orange",
            B = "#create:postboxes",
        }
    })

    M.craft({
        name     = "Lime Postbox",
        output   = "create:lime_postbox",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "#c:dyes/lime",
            B = "minecraft:barrel",
            C = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Brass Tunnel",
        output   = "create:brass_tunnel",
        outCount = 2,
        pattern  = {
            "A  ",
            "BB ",
            "CC ",
        },
        key = {
            A = "create:electron_tube",
            B = "create:brass_ingot",
            C = "minecraft:dried_kelp",
        }
    })

    M.craft({
        name     = "Green Table Cloth",
        output   = "create:green_table_cloth",
        outCount = 2,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:green_wool",
            B = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Redstone Contact",
        output   = "create:redstone_contact",
        outCount = 2,
        pattern  = {
            " A ",
            "BCB",
            "BBB",
        },
        key = {
            A = "create:iron_sheet",
            B = "minecraft:cobblestone",
            C = "#c:dusts/redstone",
        }
    })

    M.craft({
        name     = "Cyan Table Cloth",
        output   = "create:cyan_table_cloth",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cyan_table_cloth",
        }
    })

    M.craft({
        name     = "Andesite Funnel",
        output   = "create:andesite_funnel",
        outCount = 2,
        pattern  = {
            "A  ",
            "B  ",
            "   ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "minecraft:dried_kelp",
        }
    })

    M.craft({
        name     = "White Table Cloth",
        output   = "create:white_table_cloth",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:white_table_cloth",
        }
    })

    M.craft({
        name     = "Packager",
        output   = "create:packager",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:repackager",
        }
    })

    M.craft({
        name     = "Light Gray Postbox",
        output   = "create:light_gray_postbox",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "#c:dyes/light_gray",
            B = "minecraft:barrel",
            C = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Pink Postbox",
        output   = "create:pink_postbox",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "#c:dyes/pink",
            B = "minecraft:barrel",
            C = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Black Postbox",
        output   = "create:black_postbox",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "#c:dyes/black",
            B = "minecraft:barrel",
            C = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Copper Table Cloth",
        output   = "create:copper_table_cloth",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:copper_table_cloth",
        }
    })

    M.craft({
        name     = "Stockpile Switch",
        output   = "create:stockpile_switch",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:electron_tube",
            B = "create:brass_casing",
            C = "minecraft:comparator",
        }
    })

    M.craft({
        name     = "Brass Funnel",
        output   = "create:brass_funnel",
        outCount = 2,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "create:electron_tube",
            B = "create:brass_ingot",
            C = "minecraft:dried_kelp",
        }
    })

    M.craft({
        name     = "Powered Toggle Latch",
        output   = "create:powered_toggle_latch",
        outCount = 1,
        pattern  = {
            " A ",
            " B ",
            "CCC",
        },
        key = {
            A = "minecraft:redstone_torch",
            B = "minecraft:lever",
            C = "minecraft:stone",
        }
    })

    M.craft({
        name     = "Redstone Link",
        output   = "create:redstone_link",
        outCount = 2,
        pattern  = {
            "A  ",
            "B  ",
            "   ",
        },
        key = {
            A = "create:transmitter",
            B = "create:andesite_casing",
        }
    })

    M.craft({
        name     = "Red Postbox",
        output   = "create:red_postbox",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/red",
            B = "#create:postboxes",
        }
    })

    M.craft({
        name     = "Magenta Table Cloth",
        output   = "create:magenta_table_cloth",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "#c:dyes/magenta",
            B = "#create:dyed_table_cloths",
        }
    })

    M.craft({
        name     = "Brass Table Cloth",
        output   = "create:brass_table_cloth",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:brass_table_cloth",
        }
    })

    M.craft({
        name     = "Andesite Table Cloth",
        output   = "create:andesite_table_cloth",
        outCount = 1,
        pattern  = {
            "A  ",
            "   ",
            "   ",
        },
        key = {
            A = "create:andesite_table_cloth",
        }
    })

    M.craft({
        name     = "Item Hatch",
        output   = "create:item_hatch",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "minecraft:iron_trapdoor",
        }
    })

    M.craft({
        name     = "Package Frogport",
        output   = "create:package_frogport",
        outCount = 1,
        pattern  = {
            "A  ",
            "B  ",
            "C  ",
        },
        key = {
            A = "#c:slimeballs",
            B = "create:item_vault",
            C = "create:andesite_alloy",
        }
    })

    M.craft({
        name     = "Pulse Extender",
        output   = "create:pulse_extender",
        outCount = 1,
        pattern  = {
            "  A",
            "BCA",
            "DDD",
        },
        key = {
            A = "minecraft:redstone_torch",
            B = "#c:dusts/redstone",
            C = "create:brass_sheet",
            D = "minecraft:stone",
        }
    })

    M.craft({
        name     = "Desk Bell",
        output   = "create:desk_bell",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:andesite_casing",
            B = "create:golden_sheet",
        }
    })

    M.craft({
        name     = "Andesite Tunnel",
        output   = "create:andesite_tunnel",
        outCount = 2,
        pattern  = {
            "AA ",
            "BB ",
            "   ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "minecraft:dried_kelp",
        }
    })

    M.craft({
        name     = "Powered Latch",
        output   = "create:powered_latch",
        outCount = 1,
        pattern  = {
            " A ",
            "BCB",
            "DDD",
        },
        key = {
            A = "minecraft:redstone_torch",
            B = "#c:dusts/redstone",
            C = "minecraft:lever",
            D = "minecraft:stone",
        }
    })

    M.craft({
        name     = "Schematic Table",
        output   = "create:schematic_table",
        outCount = 1,
        pattern  = {
            "AAA",
            " B ",
            " B ",
        },
        key = {
            A = "#minecraft:wooden_slabs",
            B = "minecraft:smooth_stone",
        }
    })

    M.craft({
        name     = "Schematicannon",
        output   = "create:schematicannon",
        outCount = 1,
        pattern  = {
            " A ",
            "BAB",
            "CDC",
        },
        key = {
            A = "minecraft:iron_block",
            B = "minecraft:oak_log",
            C = "minecraft:smooth_stone",
            D = "minecraft:dispenser",
        }
    })

    M.craft({
        name     = "Schematic And Quill",
        output   = "create:schematic_and_quill",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "create:empty_schematic",
            B = "#c:feathers",
        }
    })

    M.craft({
        name     = "Empty Schematic",
        output   = "create:empty_schematic",
        outCount = 1,
        pattern  = {
            "AB ",
            "   ",
            "   ",
        },
        key = {
            A = "minecraft:paper",
            B = "#c:dyes/light_blue",
        }
    })

    M.craft({
        name     = "Polished Cut Granite",
        output   = "create:polished_cut_granite",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_granite_slab",
        }
    })

    M.craft({
        name     = "Small Diorite Bricks",
        output   = "create:small_diorite_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_diorite_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Calcite Wall",
        output   = "create:cut_calcite_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_calcite",
        }
    })

    M.craft({
        name     = "Weathered Copper Tile Stairs",
        output   = "create:weathered_copper_tile_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:weathered_copper_tiles",
        }
    })

    M.craft({
        name     = "Ornate Iron Window Pane",
        output   = "create:ornate_iron_window_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:ornate_iron_window",
        }
    })

    M.craft({
        name     = "Polished Cut Scorchia",
        output   = "create:polished_cut_scorchia",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_scorchia_slab",
        }
    })

    M.craft({
        name     = "Cut Veridium Stairs",
        output   = "create:cut_veridium_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_veridium",
        }
    })

    M.craft({
        name     = "Polished Cut Scorchia Wall",
        output   = "create:polished_cut_scorchia_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:polished_cut_scorchia",
        }
    })

    M.craft({
        name     = "Cherry Window Pane",
        output   = "create:cherry_window_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cherry_window",
        }
    })

    M.craft({
        name     = "Polished Cut Limestone",
        output   = "create:polished_cut_limestone",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_limestone_slab",
        }
    })

    M.craft({
        name     = "Small Deepslate Brick Stairs",
        output   = "create:small_deepslate_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:small_deepslate_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Diorite",
        output   = "create:polished_cut_diorite",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_diorite_slab",
        }
    })

    M.craft({
        name     = "Cut Andesite Stairs",
        output   = "create:cut_andesite_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_andesite",
        }
    })

    M.craft({
        name     = "Cut Scoria Brick Wall",
        output   = "create:cut_scoria_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_scoria_bricks",
        }
    })

    M.craft({
        name     = "Small Calcite Brick Slab",
        output   = "create:small_calcite_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_calcite_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Dripstone",
        output   = "create:polished_cut_dripstone",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_dripstone_slab",
        }
    })

    M.craft({
        name     = "Small Granite Brick Slab",
        output   = "create:small_granite_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_granite_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Asurine Stairs",
        output   = "create:polished_cut_asurine_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:polished_cut_asurine",
        }
    })

    M.craft({
        name     = "Jungle Window Pane",
        output   = "create:jungle_window_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:jungle_window",
        }
    })

    M.craft({
        name     = "Cut Andesite Brick Slab",
        output   = "create:cut_andesite_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_andesite_bricks",
        }
    })

    M.craft({
        name     = "Cut Dripstone Bricks",
        output   = "create:cut_dripstone_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_dripstone_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Deepslate Brick Slab",
        output   = "create:cut_deepslate_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_deepslate_bricks",
        }
    })

    M.craft({
        name     = "Small Calcite Bricks",
        output   = "create:small_calcite_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_calcite_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Deepslate Slab",
        output   = "create:cut_deepslate_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_deepslate",
        }
    })

    M.haunt("Infested Stone", "minecraft:stone", "minecraft:infested_stone")

    M.haunt("Warped Fungus", "minecraft:brown_mushroom", "minecraft:warped_fungus")

    M.haunt("Blackstone", "minecraft:cobblestone", "minecraft:blackstone")

    M.haunt("Nether Brick", "minecraft:brick", "minecraft:nether_brick")

    M.haunt("Soul Lantern", "minecraft:lantern", "minecraft:soul_lantern")

    M.haunt("Soul Sand", "#minecraft:sand", "minecraft:soul_sand")

    M.haunt("Glow Ink Sac", "minecraft:ink_sac", "minecraft:glow_ink_sac")

    M.haunt("Poisonous Potato", "minecraft:potato", "minecraft:poisonous_potato")

    M.haunt("Infested Stone Bricks", "minecraft:stone_bricks", "minecraft:infested_stone_bricks")

    M.haunt("Crimson Fungus", "minecraft:red_mushroom", "minecraft:crimson_fungus")

    M.haunt("Soul Torch", "minecraft:torch", "minecraft:soul_torch")

    M.haunt("Infested Cracked Stone Bricks", "minecraft:cracked_stone_bricks", "minecraft:infested_cracked_stone_bricks")

    M.haunt("Soul Campfire", "minecraft:campfire", "minecraft:soul_campfire")

    M.haunt("Soul Soil", "#minecraft:dirt", "minecraft:soul_soil")

    M.haunt("Infested Mossy Stone Bricks", "minecraft:mossy_stone_bricks", "minecraft:infested_mossy_stone_bricks")

    M.haunt("Prismarine Shard", "#c:gems/lapis", "minecraft:prismarine_shard")

    M.haunt("Haunted Bell", "create:peculiar_bell", "create:haunted_bell")

    M.haunt("Infested Chiseled Stone Bricks", "minecraft:chiseled_stone_bricks", "minecraft:infested_chiseled_stone_bricks")

    M.haunt("Infested Deepslate", "minecraft:deepslate", "minecraft:infested_deepslate")

    M.haunt("Glow Berries", "minecraft:sweet_berries", "minecraft:glow_berries")

    M.haunt("Rotten Apple", "minecraft:apple", "hauntedharvest:rotten_apple")

    M.sequence({
        name       = "Precision Mechanism",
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
        base       = "#c:dusts/obsidian",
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
        name       = "Track",
        base       = "#create:sleepers",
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

    M.craft({
        name     = "Exposed Copper Tile Slab",
        output   = "create:exposed_copper_tile_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:exposed_copper_tiles",
        }
    })

    M.craft({
        name     = "Polished Cut Granite Stairs",
        output   = "create:polished_cut_granite_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:polished_cut_granite",
        }
    })

    M.craft({
        name     = "Small Tuff Brick Wall",
        output   = "create:small_tuff_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:small_tuff_bricks",
        }
    })

    M.craft({
        name     = "Small Asurine Bricks",
        output   = "create:small_asurine_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_asurine_brick_slab",
        }
    })

    M.craft({
        name     = "Small Veridium Brick Stairs",
        output   = "create:small_veridium_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:small_veridium_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Tuff Wall",
        output   = "create:polished_cut_tuff_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:polished_cut_tuff",
        }
    })

    M.craft({
        name     = "Small Granite Brick Stairs",
        output   = "create:small_granite_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:small_granite_bricks",
        }
    })

    M.craft({
        name     = "Small Tuff Brick Slab",
        output   = "create:small_tuff_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_tuff_bricks",
        }
    })

    M.craft({
        name     = "Spruce Window Pane",
        output   = "create:spruce_window_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:spruce_window",
        }
    })

    M.craft({
        name     = "Cut Crimsite Stairs",
        output   = "create:cut_crimsite_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_crimsite",
        }
    })

    M.craft({
        name     = "Cut Ochrum Brick Stairs",
        output   = "create:cut_ochrum_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_ochrum_bricks",
        }
    })

    M.craft({
        name     = "Cut Veridium Brick Stairs",
        output   = "create:cut_veridium_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_veridium_bricks",
        }
    })

    M.craft({
        name     = "Cut Granite Bricks",
        output   = "create:cut_granite_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_granite_brick_slab",
        }
    })

    M.craft({
        name     = "Bamboo Window Pane",
        output   = "create:bamboo_window_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:bamboo_window",
        }
    })

    M.craft({
        name     = "Cut Tuff Slab",
        output   = "create:cut_tuff_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_tuff",
        }
    })

    M.craft({
        name     = "Cut Deepslate Brick Wall",
        output   = "create:cut_deepslate_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_deepslate_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Scorchia Slab",
        output   = "create:polished_cut_scorchia_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_scorchia",
        }
    })

    M.craft({
        name     = "Weathered Copper Shingle Slab",
        output   = "create:weathered_copper_shingle_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:weathered_copper_shingles",
        }
    })

    M.craft({
        name     = "Cut Asurine Wall",
        output   = "create:cut_asurine_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_asurine",
        }
    })

    M.craft({
        name     = "Polished Cut Deepslate Stairs",
        output   = "create:polished_cut_deepslate_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:polished_cut_deepslate",
        }
    })

    M.craft({
        name     = "Small Scorchia Bricks",
        output   = "create:small_scorchia_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_scorchia_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Scoria Stairs",
        output   = "create:cut_scoria_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_scoria",
        }
    })

    M.craft({
        name     = "Exposed Copper Shingle Slab",
        output   = "create:exposed_copper_shingle_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:exposed_copper_shingles",
        }
    })

    M.craft({
        name     = "Jungle Window",
        output   = "create:jungle_window",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            "   ",
        },
        key = {
            A = "minecraft:jungle_planks",
            B = "#c:glass_blocks/colorless",
        }
    })

    M.craft({
        name     = "Cut Calcite Bricks",
        output   = "create:cut_calcite_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_calcite_brick_slab",
        }
    })

    M.craft({
        name     = "Polished Cut Crimsite",
        output   = "create:polished_cut_crimsite",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_crimsite_slab",
        }
    })

    M.craft({
        name     = "Weathered Copper Shingle Stairs",
        output   = "create:weathered_copper_shingle_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:weathered_copper_shingles",
        }
    })

    M.craft({
        name     = "Cut Scoria",
        output   = "create:cut_scoria",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_scoria_slab",
        }
    })

    M.craft({
        name     = "Polished Cut Asurine Wall",
        output   = "create:polished_cut_asurine_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:polished_cut_asurine",
        }
    })

    M.craft({
        name     = "Cut Andesite Wall",
        output   = "create:cut_andesite_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_andesite",
        }
    })

    M.craft({
        name     = "Polished Cut Crimsite Slab",
        output   = "create:polished_cut_crimsite_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_crimsite",
        }
    })

    M.craft({
        name     = "Cut Scorchia Brick Slab",
        output   = "create:cut_scorchia_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_scorchia_bricks",
        }
    })

    M.craft({
        name     = "Cut Ochrum Stairs",
        output   = "create:cut_ochrum_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_ochrum",
        }
    })

    M.craft({
        name     = "Small Limestone Brick Wall",
        output   = "create:small_limestone_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:small_limestone_bricks",
        }
    })

    M.craft({
        name     = "Cut Dripstone",
        output   = "create:cut_dripstone",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_dripstone_slab",
        }
    })

    M.craft({
        name     = "Small Crimsite Brick Slab",
        output   = "create:small_crimsite_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_crimsite_bricks",
        }
    })

    M.craft({
        name     = "Small Tuff Bricks",
        output   = "create:small_tuff_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_tuff_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Scoria Wall",
        output   = "create:cut_scoria_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_scoria",
        }
    })

    M.craft({
        name     = "Polished Cut Scoria Slab",
        output   = "create:polished_cut_scoria_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_scoria",
        }
    })

    M.craft({
        name     = "Small Dripstone Bricks",
        output   = "create:small_dripstone_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_dripstone_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Andesite Brick Wall",
        output   = "create:cut_andesite_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_andesite_bricks",
        }
    })

    M.craft({
        name     = "Small Ochrum Bricks",
        output   = "create:small_ochrum_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_ochrum_brick_slab",
        }
    })

    M.craft({
        name     = "Copper Shingle Stairs",
        output   = "create:copper_shingle_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:copper_shingles",
        }
    })

    M.craft({
        name     = "Acacia Window",
        output   = "create:acacia_window",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            "   ",
        },
        key = {
            A = "minecraft:acacia_planks",
            B = "#c:glass_blocks/colorless",
        }
    })

    M.craft({
        name     = "Cut Limestone Stairs",
        output   = "create:cut_limestone_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_limestone",
        }
    })

    M.craft({
        name     = "Birch Window",
        output   = "create:birch_window",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            "   ",
        },
        key = {
            A = "minecraft:birch_planks",
            B = "#c:glass_blocks/colorless",
        }
    })

    M.craft({
        name     = "Oxidized Copper Tile Stairs",
        output   = "create:oxidized_copper_tile_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:oxidized_copper_tiles",
        }
    })

    M.craft({
        name     = "Cut Ochrum Wall",
        output   = "create:cut_ochrum_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_ochrum",
        }
    })

    M.craft({
        name     = "Small Diorite Brick Wall",
        output   = "create:small_diorite_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:small_diorite_bricks",
        }
    })

    M.craft({
        name     = "Birch Window Pane",
        output   = "create:birch_window_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:birch_window",
        }
    })

    M.craft({
        name     = "Cut Granite",
        output   = "create:cut_granite",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_granite_slab",
        }
    })

    M.craft({
        name     = "Cut Deepslate Stairs",
        output   = "create:cut_deepslate_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_deepslate",
        }
    })

    M.craft({
        name     = "Polished Cut Calcite Stairs",
        output   = "create:polished_cut_calcite_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:polished_cut_calcite",
        }
    })

    M.spout("Builders Tea", "minecraft:glass_bottle", "create:builders_tea", "create:tea", 250)

    M.spout("Chocolate Glazed Berries", "minecraft:sweet_berries", "create:chocolate_glazed_berries", "create:chocolate", 250)

    M.spout("Blaze Cake", "create:blaze_cake_base", "create:blaze_cake", "minecraft:lava", 250)

    M.spout("Grass Block", "minecraft:dirt", "minecraft:grass_block", "minecraft:water", 500)

    M.spout("Lava Bottle", "minecraft:glass_bottle", "alexsmobs:lava_bottle", "minecraft:lava", 250)

    M.craft({
        name     = "Framed Glass Pane",
        output   = "create:framed_glass_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:framed_glass",
        }
    })

    M.craft({
        name     = "Polished Cut Veridium Stairs",
        output   = "create:polished_cut_veridium_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:polished_cut_veridium",
        }
    })

    M.craft({
        name     = "Small Andesite Brick Slab",
        output   = "create:small_andesite_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_andesite_bricks",
        }
    })

    M.craft({
        name     = "Warped Window",
        output   = "create:warped_window",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            "   ",
        },
        key = {
            A = "minecraft:warped_planks",
            B = "#c:glass_blocks/colorless",
        }
    })

    M.craft({
        name     = "Polished Cut Tuff",
        output   = "create:polished_cut_tuff",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_tuff_slab",
        }
    })

    M.craft({
        name     = "Cut Deepslate Wall",
        output   = "create:cut_deepslate_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_deepslate",
        }
    })

    M.craft({
        name     = "Polished Cut Andesite Wall",
        output   = "create:polished_cut_andesite_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:polished_cut_andesite",
        }
    })

    M.craft({
        name     = "Polished Cut Ochrum Slab",
        output   = "create:polished_cut_ochrum_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_ochrum",
        }
    })

    M.craft({
        name     = "Cut Scorchia",
        output   = "create:cut_scorchia",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_scorchia_slab",
        }
    })

    M.craft({
        name     = "Cut Scorchia Brick Wall",
        output   = "create:cut_scorchia_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_scorchia_bricks",
        }
    })

    M.craft({
        name     = "Small Scoria Brick Wall",
        output   = "create:small_scoria_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:small_scoria_bricks",
        }
    })

    M.craft({
        name     = "Small Asurine Brick Stairs",
        output   = "create:small_asurine_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:small_asurine_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Granite Slab",
        output   = "create:polished_cut_granite_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_granite",
        }
    })

    M.craft({
        name     = "Cut Calcite Slab",
        output   = "create:cut_calcite_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_calcite",
        }
    })

    M.craft({
        name     = "Polished Cut Veridium Slab",
        output   = "create:polished_cut_veridium_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_veridium",
        }
    })

    M.craft({
        name     = "Small Dripstone Brick Wall",
        output   = "create:small_dripstone_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:small_dripstone_bricks",
        }
    })

    M.craft({
        name     = "Cut Dripstone Slab",
        output   = "create:cut_dripstone_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_dripstone",
        }
    })

    M.craft({
        name     = "Small Veridium Bricks",
        output   = "create:small_veridium_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_veridium_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Limestone Bricks",
        output   = "create:cut_limestone_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_limestone_brick_slab",
        }
    })

    M.craft({
        name     = "Mangrove Window Pane",
        output   = "create:mangrove_window_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:mangrove_window",
        }
    })

    M.craft({
        name     = "Cut Crimsite Brick Stairs",
        output   = "create:cut_crimsite_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_crimsite_bricks",
        }
    })

    M.craft({
        name     = "Oxidized Copper Shingle Slab",
        output   = "create:oxidized_copper_shingle_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:oxidized_copper_shingles",
        }
    })

    M.craft({
        name     = "Exposed Copper Tile Stairs",
        output   = "create:exposed_copper_tile_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:exposed_copper_tiles",
        }
    })

    M.craft({
        name     = "Weathered Iron Window Pane",
        output   = "create:weathered_iron_window_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:weathered_iron_window",
        }
    })

    M.craft({
        name     = "Bamboo Window",
        output   = "create:bamboo_window",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            "   ",
        },
        key = {
            A = "minecraft:bamboo_planks",
            B = "#c:glass_blocks/colorless",
        }
    })

    M.craft({
        name     = "Cut Ochrum Bricks",
        output   = "create:cut_ochrum_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_ochrum_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Asurine",
        output   = "create:cut_asurine",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_asurine_slab",
        }
    })

    M.craft({
        name     = "Weathered Iron Window",
        output   = "create:weathered_iron_window",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            "   ",
        },
        key = {
            A = "create:weathered_iron_block",
            B = "#c:glass_blocks/colorless",
        }
    })

    M.craft({
        name     = "Cut Scorchia Bricks",
        output   = "create:cut_scorchia_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_scorchia_brick_slab",
        }
    })

    M.craft({
        name     = "Polished Cut Asurine Slab",
        output   = "create:polished_cut_asurine_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_asurine",
        }
    })

    M.craft({
        name     = "Polished Cut Andesite Stairs",
        output   = "create:polished_cut_andesite_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:polished_cut_andesite",
        }
    })

    M.craft({
        name     = "Small Crimsite Brick Wall",
        output   = "create:small_crimsite_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:small_crimsite_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Ochrum Wall",
        output   = "create:polished_cut_ochrum_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:polished_cut_ochrum",
        }
    })

    M.craft({
        name     = "Small Crimsite Brick Stairs",
        output   = "create:small_crimsite_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:small_crimsite_bricks",
        }
    })

    M.craft({
        name     = "Cut Limestone Brick Wall",
        output   = "create:cut_limestone_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_limestone_bricks",
        }
    })

    M.craft({
        name     = "Cut Veridium Brick Slab",
        output   = "create:cut_veridium_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_veridium_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Scoria Wall",
        output   = "create:polished_cut_scoria_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:polished_cut_scoria",
        }
    })

    M.craft({
        name     = "Crimson Window Pane",
        output   = "create:crimson_window_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:crimson_window",
        }
    })

    M.craft({
        name     = "Polished Cut Deepslate Wall",
        output   = "create:polished_cut_deepslate_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:polished_cut_deepslate",
        }
    })

    M.craft({
        name     = "Cut Calcite Brick Wall",
        output   = "create:cut_calcite_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_calcite_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Andesite Slab",
        output   = "create:polished_cut_andesite_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_andesite",
        }
    })

    M.craft({
        name     = "Weathered Copper Tile Slab",
        output   = "create:weathered_copper_tile_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:weathered_copper_tiles",
        }
    })

    M.craft({
        name     = "Cut Limestone Wall",
        output   = "create:cut_limestone_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_limestone",
        }
    })

    M.craft({
        name     = "Polished Cut Scoria Stairs",
        output   = "create:polished_cut_scoria_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:polished_cut_scoria",
        }
    })

    M.craft({
        name     = "Oak Window Pane",
        output   = "create:oak_window_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:oak_window",
        }
    })

    M.craft({
        name     = "Cut Limestone Brick Slab",
        output   = "create:cut_limestone_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_limestone_bricks",
        }
    })

    M.craft({
        name     = "Cut Diorite Bricks",
        output   = "create:cut_diorite_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_diorite_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Scoria Bricks",
        output   = "create:cut_scoria_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_scoria_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Scorchia Stairs",
        output   = "create:cut_scorchia_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_scorchia",
        }
    })

    M.craft({
        name     = "Cut Asurine Brick Wall",
        output   = "create:cut_asurine_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_asurine_bricks",
        }
    })

    M.craft({
        name     = "Tiled Glass Pane",
        output   = "create:tiled_glass_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:tiled_glass",
        }
    })

    M.craft({
        name     = "Small Andesite Brick Stairs",
        output   = "create:small_andesite_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:small_andesite_bricks",
        }
    })

    M.craft({
        name     = "Ornate Iron Window",
        output   = "create:ornate_iron_window",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            "   ",
        },
        key = {
            A = "minecraft:iron_nugget",
            B = "#c:glass_blocks/colorless",
        }
    })

    M.craft({
        name     = "Crushing Wheel",
        output   = "create:crushing_wheel",
        outCount = 2,
        pattern  = {
            " AAA ",
            "AABAA",
            "ABCBA",
            "AABAA",
            " AAA ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "minecraft:oak_planks",
            C = "minecraft:stone",
        }
    })

    M.craft({
        name     = "Wand Of Symmetry",
        output   = "create:wand_of_symmetry",
        outCount = 1,
        pattern  = {
            "  A  ",
            " ABA ",
            "  C  ",
            "  D  ",
            "  E  ",
        },
        key = {
            A = "#c:glass_blocks",
            B = "#c:ender_pearls",
            C = "create:precision_mechanism",
            D = "create:brass_ingot",
            E = "minecraft:obsidian",
        }
    })

    M.craft({
        name     = "Extendo Grip",
        output   = "create:extendo_grip",
        outCount = 1,
        pattern  = {
            "  A  ",
            "  B  ",
            " CCC ",
            " CCC ",
            "  D  ",
        },
        key = {
            A = "create:brass_ingot",
            B = "create:precision_mechanism",
            C = "#c:rods/wooden",
            D = "create:brass_hand",
        }
    })

    M.craft({
        name     = "Potato Cannon",
        output   = "create:potato_cannon",
        outCount = 1,
        pattern  = {
            "     ",
            "ABCCC",
            "DD   ",
            "     ",
            "     ",
        },
        key = {
            A = "create:andesite_alloy",
            B = "create:precision_mechanism",
            C = "create:fluid_pipe",
            D = "minecraft:copper_ingot",
        }
    })

    M.craft({
        name     = "Cut Granite Stairs",
        output   = "create:cut_granite_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_granite",
        }
    })

    M.craft({
        name     = "Cut Deepslate Brick Stairs",
        output   = "create:cut_deepslate_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_deepslate_bricks",
        }
    })

    M.craft({
        name     = "Small Scorchia Brick Wall",
        output   = "create:small_scorchia_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:small_scorchia_bricks",
        }
    })

    M.compact("Diorite", {
        {"minecraft:flint", 2},
        {"minecraft:calcite", 1}
    }, "minecraft:diorite", 1, nil, {
        {"minecraft:lava", 100}
    })

    M.compact("Granite", {
        {"minecraft:flint", 2},
        {"minecraft:red_sand", 1}
    }, "minecraft:granite", 1, nil, {
        {"minecraft:lava", 100}
    })

    M.compact("Ice", {
        {"minecraft:snow_block", 9}
    }, "minecraft:ice", 1)

    M.compact("Blaze Cake Base", {
        {"minecraft:egg", 1},
        {"minecraft:sugar", 1},
        {"create:cinder_flour", 1}
    }, "create:blaze_cake_base", 1)

    M.compact("Andesite", {
        {"minecraft:flint", 2},
        {"minecraft:gravel", 1}
    }, "minecraft:andesite", 1, nil, {
        {"minecraft:lava", 100}
    })

    M.compact("Honey Block", {
        {"#c:honey", 1}
    }, "minecraft:honey_block", 1)

    M.craft({
        name     = "Horizontal Framed Glass Pane",
        output   = "create:horizontal_framed_glass_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:horizontal_framed_glass",
        }
    })

    M.craft({
        name     = "Cut Andesite Brick Stairs",
        output   = "create:cut_andesite_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_andesite_bricks",
        }
    })

    M.craft({
        name     = "Small Granite Bricks",
        output   = "create:small_granite_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_granite_brick_slab",
        }
    })

    M.crush("Crushed Raw Nickel", "#c:storage_blocks/raw_nickel", "create:crushed_raw_nickel", 9)

    M.crush("Crushed Raw Osmium", "#c:raw_materials/osmium", "create:crushed_raw_osmium")

    M.crush("Coal", "minecraft:coal_ore", "minecraft:coal")

    M.crush("Crushed Raw Gold", "#c:raw_materials/gold", "create:crushed_raw_gold")

    M.crush("Crushed Raw Tin", "#c:ores/tin", "create:crushed_raw_tin")

    M.crush("Crushed Raw Copper", "#c:storage_blocks/raw_copper", "create:crushed_raw_copper", 9)

    M.crush("Quartz", "#create:stone_types/diorite", "minecraft:quartz")

    M.crush("Crushed Raw Silver", "#c:storage_blocks/raw_silver", "create:crushed_raw_silver", 9)

    M.crush("Crushed Raw Uranium", "#c:ores/uranium", "create:crushed_raw_uranium")

    M.crush("Iron Ingot", "minecraft:iron_horse_armor", "minecraft:iron_ingot", 2)

    M.crush("Crushed Raw Zinc", "#c:storage_blocks/raw_zinc", "create:crushed_raw_zinc", 9)

    M.crush("Diamond", "minecraft:diamond_ore", "minecraft:diamond")

    M.crush("Crushed Raw Iron", "minecraft:deepslate_iron_ore", "create:crushed_raw_iron", 2)

    M.crush("Powdered Obsidian", "minecraft:obsidian", "create:powdered_obsidian")

    M.crush("Crushed Raw Quicksilver", "#c:storage_blocks/raw_quicksilver", "create:crushed_raw_quicksilver", 9)

    M.crush("Crushed Raw Aluminum", "#c:ores/aluminum", "create:crushed_raw_aluminum")

    M.crush("Redstone", "minecraft:deepslate_redstone_ore", "minecraft:redstone", 7)

    M.crush("Amethyst Shard", "#create:stone_types/galosphere/amethyst", "minecraft:amethyst_shard", 4)

    M.crush("Cinder Flour", "minecraft:netherrack", "create:cinder_flour")

    M.crush("Crushed Raw Lead", "#c:raw_materials/lead", "create:crushed_raw_lead")

    M.crush("Crushed Raw Platinum", "#c:raw_materials/platinum", "create:crushed_raw_platinum")

    M.crush("Emerald", "minecraft:deepslate_emerald_ore", "minecraft:emerald", 2)

    M.crush("Lapis Lazuli", "minecraft:deepslate_lapis_ore", "minecraft:lapis_lazuli", 12)

    M.crush("Glowstone Dust", "minecraft:glowstone", "minecraft:glowstone_dust", 3)

    M.crush("Blaze Powder", "minecraft:blaze_rod", "minecraft:blaze_powder", 3)

    M.crush("Gold Ingot", "minecraft:golden_horse_armor", "minecraft:gold_ingot", 2)

    M.crush("Gold Nugget", "minecraft:nether_gold_ore", "minecraft:gold_nugget", 18)

    M.crush("Nether Wart", "minecraft:nether_wart_block", "minecraft:nether_wart")

    M.crush("Ice Cubes", "minecraft:ice", "neapolitan:ice_cubes", 3)

    M.crush("Lumiere Shard", "#create:stone_types/galosphere/lumiere", "galosphere:lumiere_shard", 4)

    M.crush("Allurite Shard", "#create:stone_types/galosphere/allurite", "galosphere:allurite_shard", 4)

    M.crush("Dust", "minecraft:sand", "exnihilosequentia:dust")

    M.crush("Moss Paste", "minecraft:moss_block", "quark:moss_paste", 2)

    M.craft({
        name     = "Small Deepslate Brick Wall",
        output   = "create:small_deepslate_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:small_deepslate_bricks",
        }
    })

    M.craft({
        name     = "Small Limestone Brick Slab",
        output   = "create:small_limestone_brick_slab",
        outCount = 6,
        pattern  = {
            "AAA",
            "   ",
            "   ",
        },
        key = {
            A = "create:small_limestone_bricks",
        }
    })

    M.craft({
        name     = "Cut Asurine Brick Stairs",
        output   = "create:cut_asurine_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_asurine_bricks",
        }
    })

    M.craft({
        name     = "Crimson Window",
        output   = "create:crimson_window",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            "   ",
        },
        key = {
            A = "minecraft:crimson_planks",
            B = "#c:glass_blocks/colorless",
        }
    })

    M.craft({
        name     = "Cut Tuff Brick Wall",
        output   = "create:cut_tuff_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:cut_tuff_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Tuff Stairs",
        output   = "create:polished_cut_tuff_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:polished_cut_tuff",
        }
    })

    M.craft({
        name     = "Acacia Window Pane",
        output   = "create:acacia_window_pane",
        outCount = 16,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:acacia_window",
        }
    })

    M.craft({
        name     = "Cut Dripstone Brick Stairs",
        output   = "create:cut_dripstone_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_dripstone_bricks",
        }
    })

    M.craft({
        name     = "Small Granite Brick Wall",
        output   = "create:small_granite_brick_wall",
        outCount = 6,
        pattern  = {
            "AAA",
            "AAA",
            "   ",
        },
        key = {
            A = "create:small_granite_bricks",
        }
    })

    M.craft({
        name     = "Industrial Iron Window",
        output   = "create:industrial_iron_window",
        outCount = 2,
        pattern  = {
            " A ",
            "ABA",
            "   ",
        },
        key = {
            A = "create:industrial_iron_block",
            B = "#c:glass_blocks/colorless",
        }
    })

    M.craft({
        name     = "Cut Diorite Brick Stairs",
        output   = "create:cut_diorite_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_diorite_bricks",
        }
    })

    M.craft({
        name     = "Polished Cut Deepslate",
        output   = "create:polished_cut_deepslate",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:polished_cut_deepslate_slab",
        }
    })

    M.craft({
        name     = "Cut Scorchia Brick Stairs",
        output   = "create:cut_scorchia_brick_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:cut_scorchia_bricks",
        }
    })

    M.craft({
        name     = "Exposed Copper Shingle Stairs",
        output   = "create:exposed_copper_shingle_stairs",
        outCount = 4,
        pattern  = {
            "A  ",
            "AA ",
            "AAA",
        },
        key = {
            A = "create:exposed_copper_shingles",
        }
    })

    M.craft({
        name     = "Cut Veridium Bricks",
        output   = "create:cut_veridium_bricks",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_veridium_brick_slab",
        }
    })

    M.craft({
        name     = "Cut Limestone",
        output   = "create:cut_limestone",
        outCount = 1,
        pattern  = {
            "AA ",
            "   ",
            "   ",
        },
        key = {
            A = "create:cut_limestone_slab",
        }
    })
end
