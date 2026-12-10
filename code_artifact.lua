-- ============================================================
-- 万能全工位自动加工中心 · 核心调度与界面引擎 (code_artifact.lua)
-- 适用环境：CC: Tweaked + Create (机械动力)
-- 独立配置文件：factory_config.lua（硬件/语言开关）/ factory_dict.lua（词典）/ factory_recipes.lua（配方）
-- ============================================================

-- [1. 默认兜底配置] 实际硬件 ID 与中英文开关请在 factory_config.lua 中修改（本段仅作缺省兜底）
local FN = {}
local CONFIG = {
    -- 语言开关：没装 UTF-8 模组的整合包请在 factory_config.lua 中将 ENABLE_CN_UI 设为 false（纯英文防乱码）
    ENABLE_CN_UI        = false,
    CN_CHAR_WIDTH       = 2,

    -- 角色与无线频道
    ROLE                = "host",
    AUTO_POCKET_REMOTE  = true,
    WIRELESS_CHANNEL    = 6699,

    -- 外部文件与本地持久化存档
    CONFIG_FILE         = "factory_config.lua",
    DICT_FILE           = "factory_dict.lua",
    DICT_DIR            = "dicts", -- 模组独立汉化包文件夹（把模组 .lua 放进 /dicts/ 自动扫描合并）
    RECIPE_FILE         = "factory_recipes.lua",
    RECIPE_DIR          = "recipes", -- 模组独立配方文件夹（把模组 .lua 放进 /recipes/ 自动扫描合并）
    AUTO_SAVE_FILE      = "/factory_auto.cfg",
    FAVS_SAVE_FILE      = "/factory_favs.cfg",
    VAULT_FAVS_SAVE_FILE = "/factory_vfavs.cfg",
    AUTO_HIDE_UNSEEN_MODS = true, -- 自动隐藏从未在仓库中出现过的外部模组配方（始终放行原版、机械动力与★收藏）
    SEEN_MODS_SAVE_FILE  = "/factory_seen_mods.cfg",
    HIDDEN_SAVE_FILE     = "/factory_hidden.cfg",
    KITS_SAVE_FILE      = "/factory_kits.cfg",
    ALERTS_SAVE_FILE    = "/factory_alerts.cfg",
    HISTORY_SAVE_FILE   = "/factory_history.cfg",

    -- 默认低库存警戒与施工套装（可在 factory_config.lua 覆盖）
    REDSTONE_RULES      = {},
    STOCK_ALERTS        = {
        ["minecraft:iron_ingot"]   = 64,
        ["minecraft:copper_ingot"] = 64,
        ["create:zinc_ingot"]      = 32,
        ["minecraft:gold_ingot"]   = 32,
        ["minecraft:redstone"]     = 64,
        ["minecraft:coal"]         = 64,
        ["minecraft:andesite"]     = 128
    },
    LOADOUT_PRESETS     = {
        { name = "动力传动包", en = "Kinetic Kit", items = { { "create:shaft", 32 }, { "create:cogwheel", 16 }, { "create:large_cogwheel", 8 }, { "create:gearbox", 4 }, { "create:encased_chain_drive", 8 }, { "create:wrench", 1 } } },
        { name = "传送带物流包", en = "Logistics Kit", items = { { "create:belt_connector", 16 }, { "create:andesite_funnel", 8 }, { "create:brass_funnel", 4 }, { "create:chute", 8 }, { "create:depot", 4 } } },
        { name = "流体管道包", en = "Fluid Kit", items = { { "create:fluid_pipe", 32 }, { "create:mechanical_pump", 4 }, { "create:fluid_tank", 8 }, { "create:fluid_valve", 4 }, { "create:wrench", 1 } } },
        { name = "建筑基础包", en = "Builder Kit", items = { { "minecraft:torch", 64 }, { "minecraft:scaffolding", 64 }, { "minecraft:cobblestone", 64 }, { "minecraft:oak_planks", 64 } } }
    },

    -- 自动扫描与外设缺省值（具体工位名由 factory_config.lua 注入）
    STORAGE        = {},
    FLUID_TANKS    = {},
    STRESSOMETERS     = {},
    SPEEDOMETERS      = {},
    SPEED_CONTROLLERS = {},
    MONITOR_MAIN   = "",
    MONITOR_VAULT  = "",
    OUTPUT_CHEST   = "",
    INPUT_CHEST    = "",
    INTAKE_INTERVAL = 2,

    DEPOT_DEPLOYER = "", DEPLOYER = "", DEPOT_PRESS = "", DEPOT_SPOUT = "", SPOUT = "",
    BASIN_COMPACT  = "", BURNER_COMPACT = "", BASIN_MIXER = "", BURNER_MIXER = "",
    DEPOT_WASH     = "", DEPOT_SMELT = "", DEPOT_SMOKE = "", DEPOT_HAUNT = "",
    CRUSHER_IN     = "", CRUSHER_OUT = "", SAW_IN = "", SAW_OUT = "",
    CRAFTER_GRID   = {
        { "", "", "", "", "" }, { "", "", "", "", "" }, { "", "", "", "", "" },
        { "", "", "", "", "" }, { "", "", "", "", "" }
    },
    CRAFTER_OUT            = "",
    CRAFTER_REDSTONE_RELAY = "",
    CRAFTER_REDSTONE_SIDE  = "",

    USE_BURNER_FLUID    = true,
    BURNER_FLUID        = "minecraft:lava",
    BURNER_FLUID_MB     = 100,
    FUEL_HEATED         = "minecraft:coal",
    FUEL_SUPERHEATED    = "create:blaze_cake",

    ENABLE_VOICE        = true,
    VOICE_RADIUS        = 48,
    VOICE_COOLDOWN      = 15,
    ENABLE_FLAP_DISPLAY = true,

    BATCH_SIZE          = 16,
    POLL_INTERVAL       = 0.05,
    DEFAULT_TARGET      = 16,
    AUTO_CHECK_INTERVAL = 5,
    LOW_FLUID_PCT       = 15
}

-- [2. 加载外部独立配置：硬件配置 / 汉化词典 / 配方表]
local CN_NAMES = {}
local ITEM_CN  = {}
local FLUID_CN = {}

function FN.resolveConfigPath(fname)
    if fs.exists(fname) then return fname end
    if fs.exists("/" .. fname) then return "/" .. fname end
    local dir = fs.getDir(shell and shell.getRunningProgram() or "")
    local combined = fs.combine(dir, fname)
    if fs.exists(combined) then return combined end
    return nil
end

function FN.loadExternalConfig()
    local p = FN.resolveConfigPath(CONFIG.CONFIG_FILE or "factory_config.lua")
    if not p then return false, "Config file not found" end
    local ok, res = pcall(dofile, p)
    if ok and type(res) == "table" then
        for k, v in pairs(res) do
            CONFIG[k] = v
        end
        return true, nil
    end
    return false, tostring(res)
end

FN.loadExternalConfig()

MOD_CN = MOD_CN or {}

function FN.loadExternalDict()
    local newCN, newItem, newFluid, newMod = {}, {}, {}, {}

    local function mergeDictTable(res)
        if type(res) ~= "table" then return end
        local isStructured = (type(res.ITEM_CN) == "table")
            or (type(res.CN_NAMES) == "table")
            or (type(res.FLUID_CN) == "table")
            or (type(res.MOD_CN) == "table")
        if isStructured then
            if type(res.CN_NAMES) == "table" then
                for k, v in pairs(res.CN_NAMES) do newCN[k] = v end
            end
            if type(res.ITEM_CN) == "table" then
                for k, v in pairs(res.ITEM_CN) do newItem[k] = v end
            end
            if type(res.FLUID_CN) == "table" then
                for k, v in pairs(res.FLUID_CN) do newFluid[k] = v end
            end
            if type(res.MOD_CN) == "table" then
                for k, v in pairs(res.MOD_CN) do newMod[tostring(k):lower()] = v end
            end
        else
            -- 兼容扁平表格式（如网页 JAR 提取器直接导出的 /dicts/<mod>.lua）
            for k, v in pairs(res) do
                if type(k) == "string" and type(v) == "string" then
                    local mk = k:match("^mod%.(.+)$")
                    if mk and mk ~= "" then
                        newMod[mk:lower()] = v
                    else
                        local ig = k:match("^itemGroup%.([^.]+)$") or k:match("^creativetab%.([^.]+)$")
                        if ig and ig ~= "" and not newMod[ig:lower()] then
                            newMod[ig:lower()] = v
                        end
                        local fk, fmod, fname = k:match("^(fluid_type)%.([^.]+)%.(.+)$")
                        if not fk then fk, fmod, fname = k:match("^(fluid)%.([^.]+)%.(.+)$") end
                        if fk and fmod and fname then
                            local fid = fmod .. ":" .. fname
                            newFluid[fid] = v
                            newItem[fid] = v
                        else
                            local ik, imod, iname = k:match("^(item)%.([^.]+)%.(.+)$")
                            if not ik then ik, imod, iname = k:match("^(block)%.([^.]+)%.(.+)$") end
                            if ik and imod and iname then
                                newItem[imod .. ":" .. iname] = v
                            elseif k:find(":", 1, true) then
                                newItem[k] = v
                            else
                                newCN[k] = v
                            end
                        end
                    end
                end
            end
        end
    end

    -- 1. 加载主词典 factory_dict.lua
    local baseOk, baseErr = false, nil
    local p = FN.resolveConfigPath(CONFIG.DICT_FILE or "factory_dict.lua")
    if p then
        local ok, res = pcall(dofile, p)
        if ok and type(res) == "table" then
            mergeDictTable(res)
            baseOk = true
        else
            baseErr = tostring(res)
        end
    else
        baseErr = "Dict file not found"
    end

    -- 2. 自动扫描模组汉化包文件夹 /dicts/*.lua（不存在时自动创建空目录）
    local dirName = CONFIG.DICT_DIR or "dicts"
    local dictDir = FN.resolveConfigPath(dirName)
    if not dictDir then
        local selfDir = fs.getDir(shell and shell.getRunningProgram() or "")
        local targetDir = (selfDir ~= "") and fs.combine(selfDir, dirName) or ("/" .. dirName)
        pcall(fs.makeDir, targetDir)
        if fs.exists(targetDir) and fs.isDir(targetDir) then
            dictDir = targetDir
        end
    end

    local packCount = 0
    if dictDir and fs.isDir(dictDir) then
        local files = fs.list(dictDir)
        table.sort(files)
        for _, fn in ipairs(files) do
            if fn:sub(-4):lower() == ".lua" then
                local full = fs.combine(dictDir, fn)
                if not fs.isDir(full) then
                    local ok2, res2 = pcall(dofile, full)
                    if ok2 and type(res2) == "table" then
                        mergeDictTable(res2)
                        packCount = packCount + 1
                    end
                end
            end
        end
    end

    if baseOk or packCount > 0 then
        CN_NAMES = newCN
        ITEM_CN  = newItem
        FLUID_CN = newFluid
        MOD_CN   = newMod
        return true, nil
    end
    return false, baseErr
end

function FN.loadExternalRecipes(M)
    local loadedAny = false
    -- 1. 加载主配方表 factory_recipes.lua
    local p = FN.resolveConfigPath(CONFIG.RECIPE_FILE or "factory_recipes.lua")
    if p then
        local regFn = dofile(p)
        if type(regFn) == "function" then
            regFn(M)
            loadedAny = true
        end
    end

    -- 2. 自动扫描模组配方文件夹 /recipes/*.lua（不存在时自动创建空目录；按文件名排序，后者可覆盖同名配方）
    local dirName = CONFIG.RECIPE_DIR or "recipes"
    local recDir = FN.resolveConfigPath(dirName)
    if not recDir then
        local selfDir = fs.getDir(shell and shell.getRunningProgram() or "")
        local targetDir = (selfDir ~= "") and fs.combine(selfDir, dirName) or ("/" .. dirName)
        pcall(fs.makeDir, targetDir)
        if fs.exists(targetDir) and fs.isDir(targetDir) then
            recDir = targetDir
        end
    end

    if recDir and fs.isDir(recDir) then
        local files = fs.list(recDir)
        table.sort(files)
        for _, fn in ipairs(files) do
            if fn:sub(-4):lower() == ".lua" then
                local full = fs.combine(recDir, fn)
                if not fs.isDir(full) then
                    local ok, regFn = pcall(dofile, full)
                    if ok and type(regFn) == "function" then
                        local okRun = pcall(regFn, M)
                        if okRun then loadedAny = true end
                    end
                end
            end
        end
    end

    if not loadedAny then
        error("Recipe file not found: " .. tostring(CONFIG.RECIPE_FILE))
    end
end

FN.loadExternalDict()
local registerRecipes = FN.loadExternalRecipes

-- [以下为核心调度、被动补货、购物车、CC-UTF8 适配与现代 UI 引擎]
-- ============================================================

local role = CONFIG.ROLE
if CONFIG.AUTO_POCKET_REMOTE and pocket ~= nil then
    role = "remote"
end

-- [UTF-8 宽度计算与安全截断（兼容 Unicode Support 模组，ENABLE_CN_UI=false 时全英文纯 ASCII）]
local function tr(en, cn)
    if CONFIG.ENABLE_CN_UI and cn then return cn end
    return en
end

local function ico(ascii, uni)
    if CONFIG.ENABLE_CN_UI and uni then return uni end
    return ascii
end

local function recLabel(recOrName)
    local isTbl = (type(recOrName) == "table")
    local name = isTbl and recOrName.name or recOrName
    if CONFIG.ENABLE_CN_UI then
        local cn = CN_NAMES[name]
        if not cn and isTbl and recOrName.output then
            cn = ITEM_CN[recOrName.output]
        end
        if not cn and (not isTbl) and type(name) == "string" and type(RECIPES) == "table" then
            for _, r in ipairs(RECIPES) do
                if r.name == name and r.output and ITEM_CN[r.output] then
                    cn = ITEM_CN[r.output]
                    break
                end
            end
        end
        return cn or name or "-"
    end
    return name or "-"
end

local function utf8Width(s)
    s = tostring(s or "")
    if not CONFIG.ENABLE_CN_UI then return #s end
    local w = 0
    local i, len = 1, #s
    local cnW = CONFIG.CN_CHAR_WIDTH or 2
    while i <= len do
        local b = s:byte(i)
        if b < 128 then
            w = w + 1
            i = i + 1
        elseif b < 224 then
            w = w + cnW
            i = i + 2
        elseif b < 240 then
            w = w + cnW
            i = i + 3
        else
            w = w + cnW
            i = i + 4
        end
    end
    return w
end

local function utf8Truncate(s, maxW)
    s = tostring(s or "")
    if not maxW or maxW <= 0 then return "" end
    if not CONFIG.ENABLE_CN_UI then
        if #s > maxW then
            return (maxW > 2) and (s:sub(1, maxW - 1) .. ".") or s:sub(1, maxW)
        end
        return s
    end
    if utf8Width(s) <= maxW then return s end
    local out = {}
    local w = 0
    local limit = (maxW > 2) and (maxW - 1) or maxW
    local i, len = 1, #s
    local cnW = CONFIG.CN_CHAR_WIDTH or 2
    while i <= len do
        local b = s:byte(i)
        local step = (b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4))
        local cw = (b < 128) and 1 or cnW
        if w + cw > limit then break end
        table.insert(out, s:sub(i, i + step - 1))
        w = w + cw
        i = i + step
    end
    if maxW > 2 then table.insert(out, ".") end
    return table.concat(out)
end

-- [3. 配方注册表构建]
local RECIPES = {}
local RECIPE_BY_OUTPUT = {}
local RECIPE_BY_NAME = {}

-- NeoForge 1.21.1 / Forge 常见物品与流体 #tag 自动兜底映射（兼容已导出的配方包）
local TAG_FALLBACK_MAP = {
    ["c:dusts/redstone"]        = "minecraft:redstone",
    ["forge:dusts/redstone"]    = "minecraft:redstone",
    ["c:dusts/glowstone"]       = "minecraft:glowstone_dust",
    ["forge:dusts/glowstone"]   = "minecraft:glowstone_dust",
    ["c:gems/quartz"]           = "minecraft:quartz",
    ["forge:gems/quartz"]       = "minecraft:quartz",
    ["c:gems/diamond"]          = "minecraft:diamond",
    ["c:gems/emerald"]          = "minecraft:emerald",
    ["c:gems/lapis"]            = "minecraft:lapis_lazuli",
    ["c:gems/amethyst"]         = "minecraft:amethyst_shard",
    ["c:ingots/iron"]           = "minecraft:iron_ingot",
    ["forge:ingots/iron"]       = "minecraft:iron_ingot",
    ["c:ingots/gold"]           = "minecraft:gold_ingot",
    ["forge:ingots/gold"]       = "minecraft:gold_ingot",
    ["c:ingots/copper"]         = "minecraft:copper_ingot",
    ["forge:ingots/copper"]     = "minecraft:copper_ingot",
    ["c:ingots/netherite"]      = "minecraft:netherite_ingot",
    ["c:ingots/zinc"]           = "create:zinc_ingot",
    ["forge:ingots/zinc"]       = "create:zinc_ingot",
    ["c:ingots/brass"]          = "create:brass_ingot",
    ["forge:ingots/brass"]      = "create:brass_ingot",
    ["c:nuggets/iron"]          = "minecraft:iron_nugget",
    ["c:nuggets/gold"]          = "minecraft:gold_nugget",
    ["c:nuggets/copper"]        = "create:copper_nugget",
    ["c:nuggets/zinc"]          = "create:zinc_nugget",
    ["c:nuggets/brass"]         = "create:brass_nugget",
    ["c:plates/iron"]           = "create:iron_sheet",
    ["forge:plates/iron"]       = "create:iron_sheet",
    ["c:plates/gold"]           = "create:golden_sheet",
    ["forge:plates/gold"]       = "create:golden_sheet",
    ["c:plates/copper"]         = "create:copper_sheet",
    ["forge:plates/copper"]     = "create:copper_sheet",
    ["c:plates/brass"]          = "create:brass_sheet",
    ["forge:plates/brass"]      = "create:brass_sheet",
    ["c:rods/wooden"]           = "minecraft:stick",
    ["c:rods/blaze"]            = "minecraft:blaze_rod",
    ["c:strings"]               = "minecraft:string",
    ["c:feathers"]              = "minecraft:feather",
    ["c:leathers"]              = "minecraft:leather",
    ["c:slime_balls"]           = "minecraft:slime_ball",
    ["c:slimeballs"]            = "minecraft:slime_ball",
    ["c:ender_pearls"]          = "minecraft:ender_pearl",
    ["c:gunpowders"]            = "minecraft:gunpowder",
    ["c:bones"]                 = "minecraft:bone",
    ["c:eggs"]                  = "minecraft:egg",
    ["c:obsidians"]             = "minecraft:obsidian",
    ["c:sands"]                 = "minecraft:sand",
    ["c:sands/colorless"]       = "minecraft:sand",
    ["c:sands/red"]             = "minecraft:red_sand",
    ["c:sandstone"]             = "minecraft:sandstone",
    ["c:raw_materials/iron"]    = "minecraft:raw_iron",
    ["c:raw_materials/gold"]    = "minecraft:raw_gold",
    ["c:raw_materials/copper"]  = "minecraft:raw_copper",
    ["c:raw_materials/zinc"]    = "create:raw_zinc",
    ["c:fences"]                = "minecraft:oak_fence",
    ["c:fence_gates"]           = "minecraft:oak_fence_gate",
    ["c:gravels"]               = "minecraft:gravel",
    ["c:cobblestones"]          = "minecraft:cobblestone",
    ["c:stones"]                = "minecraft:stone",
    ["c:glass_blocks"]          = "minecraft:glass",
    ["c:glass_blocks/colorless"]= "minecraft:glass",
    ["c:glass_panes"]           = "minecraft:glass_pane",
    ["c:chests"]                = "minecraft:chest",
    ["c:chests/wooden"]         = "minecraft:chest",
    ["c:barrels"]               = "minecraft:barrel",
    ["c:barrels/wooden"]        = "minecraft:barrel",
    ["c:stripped_logs"]         = "minecraft:stripped_oak_log",
    ["c:stripped_woods"]        = "minecraft:stripped_oak_log",
    ["minecraft:planks"]        = "minecraft:oak_planks",
    ["minecraft:logs"]          = "minecraft:oak_log",
    ["minecraft:wooden_slabs"]  = "minecraft:oak_slab",
    ["minecraft:wool"]          = "minecraft:white_wool",
    ["minecraft:coals"]         = "minecraft:coal",
    ["minecraft:stone_crafting_materials"] = "minecraft:cobblestone",
    ["c:storage_blocks/iron"]   = "minecraft:iron_block",
    ["c:storage_blocks/gold"]   = "minecraft:gold_block",
    ["c:storage_blocks/copper"] = "minecraft:copper_block",
    ["c:storage_blocks/redstone"] = "minecraft:redstone_block",
    ["c:storage_blocks/zinc"]   = "create:zinc_block",
    ["c:storage_blocks/brass"]  = "create:brass_block",
    ["c:water"]                 = "minecraft:water",
    ["c:lava"]                  = "minecraft:lava",
    ["c:milk"]                  = "minecraft:milk",
}

local function resolveTagId(id)
    if type(id) ~= "string" then return id end
    if id:sub(1, 1) == "#" then
        local bare = id:sub(2)
        if TAG_FALLBACK_MAP[bare] then return TAG_FALLBACK_MAP[bare] end
        local dye = bare:match("^c:dyes/([%w_]+)$") or bare:match("^forge:dyes/([%w_]+)$")
        if dye then return "minecraft:" .. dye .. "_dye" end
        local ing = bare:match("^c:ingots/([%w_]+)$") or bare:match("^forge:ingots/([%w_]+)$")
        if ing then return "minecraft:" .. ing .. "_ingot" end
        local nug = bare:match("^c:nuggets/([%w_]+)$") or bare:match("^forge:nuggets/([%w_]+)$")
        if nug then return "minecraft:" .. nug .. "_nugget" end
        -- 子标签自动向上回退（如 c:sands/colorless -> c:sands，c:cobblestones/normal -> c:cobblestones）
        local parent = bare:match("^([^/]+)/")
        if parent and TAG_FALLBACK_MAP[parent] then return TAG_FALLBACK_MAP[parent] end
    end
    return id
end

local function normalizeRecipeTags(rec)
    if rec.base then rec.base = resolveTagId(rec.base) end
    if rec.held then rec.held = resolveTagId(rec.held) end
    if type(rec.inputs) == "table" then
        for _, inp in ipairs(rec.inputs) do
            if type(inp) == "table" and inp[1] then inp[1] = resolveTagId(inp[1]) end
        end
    end
    if type(rec.fluids) == "table" then
        for _, fl in ipairs(rec.fluids) do
            if type(fl) == "table" and fl[1] then fl[1] = resolveTagId(fl[1]) end
        end
    end
    if type(rec.steps) == "table" then
        for _, sp in ipairs(rec.steps) do
            if sp.item then sp.item = resolveTagId(sp.item) end
            if sp.fluid then sp.fluid = resolveTagId(sp.fluid) end
        end
    end
    if type(rec.grid) == "table" then
        for r = 1, #rec.grid do
            local cell = rec.grid[r]
            if type(cell) == "table" then
                if cell.item then
                    cell.item = resolveTagId(cell.item)
                else
                    for c = 1, #cell do
                        if cell[c] then cell[c] = resolveTagId(cell[c]) end
                    end
                end
            end
        end
    end
end

local function addRecipe(rec)
    normalizeRecipeTags(rec)
    rec.outCount = rec.outCount or 1
    local prev = RECIPE_BY_NAME[rec.name]
    if prev then
        -- 同名配方（如 /recipes/z_override.lua 魔改包）原地覆盖，避免列表重复
        for i, r in ipairs(RECIPES) do
            if r == prev then RECIPES[i] = rec; break end
        end
        if RECIPE_BY_OUTPUT[prev.output] == prev then
            RECIPE_BY_OUTPUT[prev.output] = nil
        end
        RECIPE_BY_OUTPUT[rec.output] = rec
        RECIPE_BY_NAME[rec.name] = rec
        return
    end
    table.insert(RECIPES, rec)
    if not RECIPE_BY_OUTPUT[rec.output] then
        RECIPE_BY_OUTPUT[rec.output] = rec
    end
    RECIPE_BY_NAME[rec.name] = rec
end

local Builder = {}
function Builder.press(name, input, output, outCount)
    addRecipe({ kind = "press", name = name, inputs = {{input, 1}}, output = output, outCount = outCount or 1 })
end
function Builder.deploy(name, base, held, output, outCount)
    addRecipe({ kind = "deploy", name = name, base = base, held = held, inputs = {{base, 1}, {held, 1}}, output = output, outCount = outCount or 1 })
end
function Builder.spout(name, input, output, fluid, amount, outCount)
    addRecipe({ kind = "spout", name = name, inputs = {{input, 1}}, fluids = {{fluid, amount}}, output = output, outCount = outCount or 1 })
end
function Builder.mix(name, inputs, output, outCount, heat, fluidIn)
    addRecipe({ kind = "mix", name = name, inputs = inputs, fluids = fluidIn, heat = heat, output = output, outCount = outCount or 1 })
end
function Builder.compact(name, inputs, output, outCount, heat, fluidIn)
    addRecipe({ kind = "compact", name = name, inputs = inputs, fluids = fluidIn, heat = heat, output = output, outCount = outCount or 1 })
end
function Builder.wash(name, input, output, outCount)
    addRecipe({ kind = "wash", name = name, inputs = {{input, 1}}, output = output, outCount = outCount or 1 })
end
function Builder.smelt(name, input, output, outCount)
    addRecipe({ kind = "smelt", name = name, inputs = {{input, 1}}, output = output, outCount = outCount or 1 })
end
function Builder.smoke(name, input, output, outCount)
    addRecipe({ kind = "smoke", name = name, inputs = {{input, 1}}, output = output, outCount = outCount or 1 })
end
function Builder.haunt(name, input, output, outCount)
    addRecipe({ kind = "haunt", name = name, inputs = {{input, 1}}, output = output, outCount = outCount or 1 })
end
function Builder.crush(name, input, output, outCount)
    addRecipe({ kind = "crush", name = name, inputs = {{input, 1}}, output = output, outCount = outCount or 1 })
end
function Builder.saw(name, input, output, outCount)
    addRecipe({ kind = "saw", name = name, inputs = {{input, 1}}, output = output, outCount = outCount or 1 })
end
function Builder.sequence(def)
    def.kind = "sequence"
    def.loops = def.loops or 1
    def.outCount = def.outCount or 1
    addRecipe(def)
end
function Builder.craft(def)
    def.kind = "craft"
    def.outCount = def.outCount or 1
    if type(def.pattern) == "table" and type(def.key) == "table" and (#(def.grid or {}) == 0) then
        def.grid = {}
        local rows = #def.pattern
        local maxCols = 0
        for r = 1, rows do
            local line = tostring(def.pattern[r] or "")
            if #line > maxCols then maxCols = #line end
        end
        local rowOff = math.floor((5 - rows) / 2)
        local colOff = math.floor((5 - maxCols) / 2)
        for r = 1, math.min(5, rows) do
            local line = tostring(def.pattern[r] or "")
            for c = 1, math.min(5, #line) do
                local ch = line:sub(c, c)
                if ch ~= " " and ch ~= "." and def.key[ch] and def.key[ch] ~= "" then
                    table.insert(def.grid, {
                        row  = r + rowOff,
                        col  = c + colOff,
                        item = def.key[ch]
                    })
                end
            end
        end
    else
        def.grid = def.grid or {}
    end
    local cntMap = {}
    for _, cell in ipairs(def.grid) do
        if cell.item and cell.item ~= "" then
            cntMap[cell.item] = (cntMap[cell.item] or 0) + 1
        end
    end
    def.inputs = {}
    for itemId, cnt in pairs(cntMap) do
        table.insert(def.inputs, { itemId, cnt })
    end
    addRecipe(def)
end

if role == "host" then
    registerRecipes(Builder)
end

-- [4. 外设自动绑定与无线调制解调器扫描]
function FN.wrapOpt(name)
    if not name or name == "" then return nil end
    return peripheral.wrap(name)
end

local EXCLUDED = {}
local STATIONS = {}

local function exclude(name)
    if name and name ~= "" then EXCLUDED[name] = true end
end

local excludedKeys = {
    "OUTPUT_CHEST", "INPUT_CHEST",
    "DEPOT_DEPLOYER", "DEPLOYER", "DEPOT_PRESS", "DEPOT_SPOUT", "SPOUT",
    "BASIN_COMPACT", "BURNER_COMPACT", "BASIN_MIXER", "BURNER_MIXER",
    "DEPOT_WASH", "DEPOT_SMELT", "DEPOT_SMOKE", "DEPOT_HAUNT",
    "CRUSHER_IN", "CRUSHER_OUT", "SAW_IN", "SAW_OUT", "CRAFTER_OUT"
}

function FN.rebuildStations()
    EXCLUDED = {}
    for _, k in ipairs(excludedKeys) do exclude(CONFIG[k]) end
    if type(CONFIG.CRAFTER_GRID) == "table" then
        for r = 1, 5 do
            local rowTbl = CONFIG.CRAFTER_GRID[r]
            if type(rowTbl) == "table" then
                for c = 1, 5 do exclude(rowTbl[c]) end
            end
        end
    end

    STATIONS = {}
    if role == "host" then
        STATIONS = {
            deploy  = { depotName = CONFIG.DEPOT_DEPLOYER, depot = FN.wrapOpt(CONFIG.DEPOT_DEPLOYER), toolName = CONFIG.DEPLOYER, tool = FN.wrapOpt(CONFIG.DEPLOYER) },
            press   = { depotName = CONFIG.DEPOT_PRESS,    depot = FN.wrapOpt(CONFIG.DEPOT_PRESS) },
            spout   = { depotName = CONFIG.DEPOT_SPOUT,    depot = FN.wrapOpt(CONFIG.DEPOT_SPOUT),    spoutName = CONFIG.SPOUT, spout = FN.wrapOpt(CONFIG.SPOUT) },
            compact = { basinName = CONFIG.BASIN_COMPACT,  basin = FN.wrapOpt(CONFIG.BASIN_COMPACT),  feederName = CONFIG.BURNER_COMPACT, feeder = FN.wrapOpt(CONFIG.BURNER_COMPACT) },
            mix     = { basinName = CONFIG.BASIN_MIXER,    basin = FN.wrapOpt(CONFIG.BASIN_MIXER),    feederName = CONFIG.BURNER_MIXER,   feeder = FN.wrapOpt(CONFIG.BURNER_MIXER) },
            wash    = { depotName = CONFIG.DEPOT_WASH,     depot = FN.wrapOpt(CONFIG.DEPOT_WASH) },
            smelt   = { depotName = CONFIG.DEPOT_SMELT,    depot = FN.wrapOpt(CONFIG.DEPOT_SMELT) },
            smoke   = { depotName = CONFIG.DEPOT_SMOKE,    depot = FN.wrapOpt(CONFIG.DEPOT_SMOKE) },
            haunt   = { depotName = CONFIG.DEPOT_HAUNT,    depot = FN.wrapOpt(CONFIG.DEPOT_HAUNT) },
            crush   = { inName = CONFIG.CRUSHER_IN, inWrap = FN.wrapOpt(CONFIG.CRUSHER_IN), outName = CONFIG.CRUSHER_OUT, outWrap = FN.wrapOpt(CONFIG.CRUSHER_OUT) },
            saw     = { inName = CONFIG.SAW_IN,     inWrap = FN.wrapOpt(CONFIG.SAW_IN),     outName = CONFIG.SAW_OUT,     outWrap = FN.wrapOpt(CONFIG.SAW_OUT) },
            craft   = { grid = {}, outName = CONFIG.CRAFTER_OUT, outWrap = FN.wrapOpt(CONFIG.CRAFTER_OUT), readyCount = 0 }
        }
        if type(CONFIG.CRAFTER_GRID) == "table" then
            for r = 1, 5 do
                STATIONS.craft.grid[r] = {}
                local rowTbl = CONFIG.CRAFTER_GRID[r]
                if type(rowTbl) == "table" then
                    for c = 1, 5 do
                        local nm = rowTbl[c]
                        local w = FN.wrapOpt(nm)
                        if w then
                            STATIONS.craft.grid[r][c] = { name = nm, wrap = w }
                            STATIONS.craft.readyCount = STATIONS.craft.readyCount + 1
                        end
                    end
                end
            end
        end
    end
end

FN.rebuildStations()

local STORAGES = {}
local TANKS = {}
local STRESSOMETERS = {}
local SPEEDOMETERS = {}
local SPEED_CONTROLLERS = {}
local outputChest = { name = CONFIG.OUTPUT_CHEST, wrap = nil }
local inputChest  = { name = CONFIG.INPUT_CHEST,  wrap = nil }
local wirelessModem = nil
local wiredModem = nil
local monitor = nil
local monitorName = nil
local vaultMonitor = nil
local vaultMonitorName = nil
local narrator = nil
local flapDisplay = nil
local lastFlapLines = {}

function FN.scanNetwork()
    STORAGES = {}
    TANKS = {}
    STRESSOMETERS = {}
    SPEEDOMETERS = {}
    SPEED_CONTROLLERS = {}
    wirelessModem = nil
    wiredModem = nil

    for _, name in ipairs(peripheral.getNames()) do
        if peripheral.getType(name) == "modem" then
            local m = peripheral.wrap(name)
            if m and m.open then
                pcall(m.open, CONFIG.WIRELESS_CHANNEL)
                if m.isWireless and m.isWireless() then
                    if not wirelessModem then wirelessModem = m end
                else
                    if not wiredModem then wiredModem = m end
                end
            end
        end
    end

    if role == "remote" then
        monitor = peripheral.find("monitor")
        return
    end

    FN.loadExternalConfig()
    FN.rebuildStations()

    outputChest.name = CONFIG.OUTPUT_CHEST
    outputChest.wrap = FN.wrapOpt(CONFIG.OUTPUT_CHEST)
    inputChest.name  = CONFIG.INPUT_CHEST
    inputChest.wrap  = (CONFIG.INPUT_CHEST and CONFIG.INPUT_CHEST ~= "" and CONFIG.INPUT_CHEST ~= CONFIG.OUTPUT_CHEST) and FN.wrapOpt(CONFIG.INPUT_CHEST) or nil

    if #CONFIG.STORAGE > 0 then
        for _, name in ipairs(CONFIG.STORAGE) do
            if name ~= CONFIG.OUTPUT_CHEST and name ~= CONFIG.INPUT_CHEST then
                local p = peripheral.wrap(name)
                if p and p.list and p.pushItems then
                    table.insert(STORAGES, { name = name, wrap = p })
                end
            end
        end
    else
        local MACHINE_BLOCK = {
            "saw", "depot", "basin", "chute", "deployer", "crafter", "spout",
            "burner", "millstone", "ejector", "funnel", "tunnel", "belt",
            "press", "mixer", "crusher", "hopper", "furnace", "smoker",
            "dropper", "dispenser", "brewing", "jukebox", "lectern", "composter"
        }
        local STORAGE_ALLOW = {
            "vault", "chest", "barrel", "drawer", "crate", "storage",
            "cabinet", "shulker", "box", "bin", "locker", "sack",
            "sophisticated", "functionalstorage", "dank", "interface"
        }
        local function isAutoStorage(name)
            local low = (name or ""):lower()
            local pType = (tostring(peripheral.getType(name) or "")):lower()
            local combined = low .. " " .. pType
            for _, bad in ipairs(MACHINE_BLOCK) do
                if combined:find(bad, 1, true) then return false end
            end
            for _, good in ipairs(STORAGE_ALLOW) do
                if combined:find(good, 1, true) then return true end
            end
            return false
        end
        for _, name in ipairs(peripheral.getNames()) do
            if not EXCLUDED[name] and isAutoStorage(name) then
                local p = peripheral.wrap(name)
                if p and p.list and p.pushItems then
                    table.insert(STORAGES, { name = name, wrap = p })
                end
            end
        end
    end

    if #CONFIG.FLUID_TANKS > 0 then
        for _, name in ipairs(CONFIG.FLUID_TANKS) do
            local p = peripheral.wrap(name)
            if p and p.tanks and p.pushFluid then
                table.insert(TANKS, { name = name, wrap = p })
            end
        end
    else
        local function isAutoTank(name)
            local combined = ((name or "") .. " " .. tostring(peripheral.getType(name) or "")):lower()
            if combined:find("spout", 1, true) or combined:find("basin", 1, true)
               or combined:find("burner", 1, true) or combined:find("drain", 1, true) then
                return false
            end
            return combined:find("tank", 1, true) ~= nil or combined:find("drum", 1, true) ~= nil
                or combined:find("reservoir", 1, true) ~= nil
        end
        for _, name in ipairs(peripheral.getNames()) do
            if not EXCLUDED[name] and isAutoTank(name) then
                local p = peripheral.wrap(name)
                if p and p.tanks and p.pushFluid then
                    table.insert(TANKS, { name = name, wrap = p })
                end
            end
        end
    end

    monitor = nil
    monitorName = nil
    vaultMonitor = nil
    vaultMonitorName = nil
    local allMons = {}
    for _, name in ipairs(peripheral.getNames()) do
        if peripheral.getType(name) == "monitor" then
            table.insert(allMons, name)
        end
    end
    if CONFIG.MONITOR_MAIN ~= "" then
        monitor = peripheral.wrap(CONFIG.MONITOR_MAIN)
        if monitor then monitorName = CONFIG.MONITOR_MAIN end
    elseif #allMons >= 1 then
        monitorName = allMons[1]
        monitor = peripheral.wrap(monitorName)
    end
    if CONFIG.MONITOR_VAULT ~= "" then
        if CONFIG.MONITOR_VAULT ~= monitorName then
            vaultMonitor = peripheral.wrap(CONFIG.MONITOR_VAULT)
            if vaultMonitor then vaultMonitorName = CONFIG.MONITOR_VAULT end
        end
    elseif #allMons >= 2 then
        for _, mn in ipairs(allMons) do
            if mn ~= monitorName then
                vaultMonitorName = mn
                vaultMonitor = peripheral.wrap(mn)
                break
            end
        end
    end
    -- 扫描机械动力应力计（Create_Stressometer）与转速计（Create_Speedometer）
    local function addGauge(list, entry, kind, idx)
        local id = type(entry) == "table" and entry.id or entry
        local lbl = type(entry) == "table" and entry.label or nil
        if not id or id == "" then return end
        local p = peripheral.wrap(id)
        if not p then return end
        if kind == "stress" and p.getStress and p.getStressCapacity then
            table.insert(list, { name = id, label = lbl or (tr("Stress #", "应力线 #") .. idx), wrap = p })
        elseif kind == "speed" and p.getSpeed then
            table.insert(list, { name = id, label = lbl or (tr("Speed #", "转速表 #") .. idx), wrap = p })
        elseif kind == "ctrl" and type(p.setTargetSpeed) == "function" and type(p.getTargetSpeed) == "function" then
            table.insert(list, { name = id, label = lbl or (tr("Ctrl #", "调速器 #") .. idx), wrap = p })
        end
    end
    if type(CONFIG.STRESSOMETERS) == "table" and #CONFIG.STRESSOMETERS > 0 then
        for i, entry in ipairs(CONFIG.STRESSOMETERS) do addGauge(STRESSOMETERS, entry, "stress", i) end
    else
        for _, name in ipairs(peripheral.getNames()) do
            local pType = tostring(peripheral.getType(name) or ""):lower()
            local low = name:lower()
            if pType:find("stressometer", 1, true) or low:find("stressometer", 1, true) then
                addGauge(STRESSOMETERS, name, "stress", #STRESSOMETERS + 1)
            else
                local p = peripheral.wrap(name)
                if p and p.getStress and p.getStressCapacity then
                    addGauge(STRESSOMETERS, name, "stress", #STRESSOMETERS + 1)
                end
            end
        end
    end
    if type(CONFIG.SPEEDOMETERS) == "table" and #CONFIG.SPEEDOMETERS > 0 then
        for i, entry in ipairs(CONFIG.SPEEDOMETERS) do addGauge(SPEEDOMETERS, entry, "speed", i) end
    else
        for _, name in ipairs(peripheral.getNames()) do
            local pType = tostring(peripheral.getType(name) or ""):lower()
            local low = name:lower()
            if pType:find("speedometer", 1, true) or low:find("speedometer", 1, true) then
                addGauge(SPEEDOMETERS, name, "speed", #SPEEDOMETERS + 1)
            end
        end
    end
    if type(CONFIG.SPEED_CONTROLLERS) == "table" and #CONFIG.SPEED_CONTROLLERS > 0 then
        for i, entry in ipairs(CONFIG.SPEED_CONTROLLERS) do addGauge(SPEED_CONTROLLERS, entry, "ctrl", i) end
    else
        for _, name in ipairs(peripheral.getNames()) do
            local pType = tostring(peripheral.getType(name) or ""):lower()
            local low = name:lower()
            if pType:find("speedcontroller", 1, true) or pType:find("rotation_speed", 1, true)
                or low:find("speedcontroller", 1, true) or low:find("rotation_speed", 1, true) then
                addGauge(SPEED_CONTROLLERS, name, "ctrl", #SPEED_CONTROLLERS + 1)
            else
                local p = peripheral.wrap(name)
                if p and type(p.setTargetSpeed) == "function" and type(p.getTargetSpeed) == "function" then
                    addGauge(SPEED_CONTROLLERS, name, "ctrl", #SPEED_CONTROLLERS + 1)
                end
            end
        end
    end

    narrator    = peripheral.find("narrator") or peripheral.find("creative_narrator")
    flapDisplay = peripheral.find("flap_display")
    lastFlapLines = {}
end

FN.scanNetwork()

function FN.sendWireless(payload)
    payload.ch = CONFIG.WIRELESS_CHANNEL
    if wirelessModem then
        pcall(wirelessModem.transmit, CONFIG.WIRELESS_CHANNEL, CONFIG.WIRELESS_CHANNEL, payload)
    end
    if wiredModem then
        pcall(wiredModem.transmit, CONFIG.WIRELESS_CHANNEL, CONFIG.WIRELESS_CHANNEL, payload)
    end
end

function FN.sendDictSync()
    FN.sendWireless({
        kind     = "factory_dict_sync",
        part     = "meta",
        enableCn = CONFIG.ENABLE_CN_UI == true,
        cnWidth  = CONFIG.CN_CHAR_WIDTH or 2,
        fluids   = FLUID_CN,
        mods     = MOD_CN,
    })
    local chunk, cnt = {}, 0
    for k, v in pairs(ITEM_CN) do
        chunk[k] = v
        cnt = cnt + 1
        if cnt >= 400 then
            FN.sendWireless({ kind = "factory_dict_sync", part = "items", entries = chunk, done = false })
            chunk, cnt = {}, 0
        end
    end
    FN.sendWireless({ kind = "factory_dict_sync", part = "items", entries = chunk, done = true })
end

function FN.isStationReady(kind)
    local st = STATIONS[kind]
    if not st then return false end
    if kind == "deploy" then return st.depot ~= nil and st.tool ~= nil end
    if kind == "spout"  then return st.depot ~= nil and st.spout ~= nil end
    if kind == "mix" or kind == "compact" then return st.basin ~= nil end
    if kind == "crush" or kind == "saw"   then return st.inWrap ~= nil and st.outWrap ~= nil end
    if kind == "craft"                    then return st.outWrap ~= nil and (st.readyCount or 0) > 0 end
    return st.depot ~= nil
end

local function getMissingStation(rec)
    if role == "remote" then
        return rec and rec.missing or nil
    end
    if rec.kind == "sequence" then
        for _, step in ipairs(rec.steps) do
            if not FN.isStationReady(step.type) then
                return step.type
            end
        end
        return nil
    end
    if rec.kind == "craft" then
        local st = STATIONS.craft
        if not st or not st.outWrap then return "craft" end
        for _, cell in ipairs(rec.grid or {}) do
            local r, c = cell.row, cell.col
            if not (st.grid[r] and st.grid[r][c] and st.grid[r][c].wrap) then
                return "craft"
            end
        end
        return nil
    end
    if not FN.isStationReady(rec.kind) then
        return rec.kind
    end
    return nil
end

-- [5. 现代化主题调色板、双缓冲、购物车、被动补货与 UI 状态]
local THEMES = {
    {
        name = "Sage",
        cn   = "鼠尾草",
        palette = {
            [colors.black]     = 0x101411, -- 深橄榄黑画布
            [colors.gray]      = 0x1A201C, -- 卡片表面
            [colors.lightGray] = 0x262F29, -- 卡片顶条 / 次级按钮底色
            [colors.brown]     = 0x8B9A8F, -- 柔和辅助文字
            [colors.white]     = 0xECF0EC, -- 高对比主文字
            [colors.blue]      = 0x2A4032, -- 选中行 / 柔和莫奈容器
            [colors.green]     = 0x2D7A54, -- 醒目绿底（配白字高对比）
            [colors.lime]      = 0x9ED6A1, -- 莫奈鼠尾草主强调（配黑字）
            [colors.cyan]      = 0x7EC8D2, -- 莫奈青蓝点缀（配黑字）
            [colors.lightBlue] = 0x7FAFD4, -- 天蓝（配黑字）
            [colors.yellow]    = 0xE6DF9E, -- 暖米黄高亮（配黑字）
            [colors.orange]    = 0xE4AD6B, -- 柔和暖琥珀（配黑字）
            [colors.red]       = 0xC44D56, -- 柔和珊瑚红（配白字高对比）
            [colors.pink]      = 0xF09A9E, -- 柔粉提示
            [colors.purple]    = 0x675896, -- 莫奈暮紫（配白字高对比）
            [colors.magenta]   = 0xC39EE0, -- 柔和浅紫（配黑字）
        }
    },
    {
        name = "Brass",
        cn   = "黄铜黑",
        palette = {
            [colors.black]     = 0x11151C,
            [colors.gray]      = 0x1B212C,
            [colors.lightGray] = 0x2A3343,
            [colors.brown]     = 0x8695AE,
            [colors.white]     = 0xF1F5F9,
            [colors.blue]      = 0x22324B,
            [colors.green]     = 0x1D9A61,
            [colors.lime]      = 0x34D399,
            [colors.cyan]      = 0x38BDF8,
            [colors.lightBlue] = 0x60A5FA,
            [colors.yellow]    = 0xF5CB5C,
            [colors.orange]    = 0xE09238,
            [colors.red]       = 0xD64550,
            [colors.pink]      = 0xFB7185,
            [colors.purple]    = 0x7C5CE0,
            [colors.magenta]   = 0xC084FC,
        }
    },
    {
        name = "Lavender",
        cn   = "薰衣草",
        palette = {
            [colors.black]     = 0x131118,
            [colors.gray]      = 0x1E1B26,
            [colors.lightGray] = 0x2D2838,
            [colors.brown]     = 0x9990AB,
            [colors.white]     = 0xEFEBF5,
            [colors.blue]      = 0x3A3152,
            [colors.green]     = 0x358262,
            [colors.lime]      = 0xCBB5FF,
            [colors.cyan]      = 0x93C9E8,
            [colors.lightBlue] = 0xA89CE6,
            [colors.yellow]    = 0xECE2B0,
            [colors.orange]    = 0xEBAA82,
            [colors.red]       = 0xC95264,
            [colors.pink]      = 0xF4A3B8,
            [colors.purple]    = 0x6D52A6,
            [colors.magenta]   = 0xDFA8E6,
        }
    },
    {
        name = "Ocean",
        cn   = "晴空蓝",
        palette = {
            [colors.black]     = 0x0F141A,
            [colors.gray]      = 0x19212B,
            [colors.lightGray] = 0x263240,
            [colors.brown]     = 0x8A9DB0,
            [colors.white]     = 0xEBF1F7,
            [colors.blue]      = 0x26415C,
            [colors.green]     = 0x278766,
            [colors.lime]      = 0x96C8FF,
            [colors.cyan]      = 0x82D6B8,
            [colors.lightBlue] = 0x7EB4E8,
            [colors.yellow]    = 0xE4DF9E,
            [colors.orange]    = 0xE6B076,
            [colors.red]       = 0xC9505C,
            [colors.pink]      = 0xF29CA6,
            [colors.purple]    = 0x5E62A8,
            [colors.magenta]   = 0xB8A6E8,
        }
    }
}

local CATEGORIES = {
    { id = "all",   label = "All",   cn = "全部", short = "All" },
    { id = "depot", label = "Depot", cn = "台面", short = "Dep", kinds = { press = true, deploy = true, spout = true } },
    { id = "basin", label = "Basin", cn = "工作盆", short = "Bsn", kinds = { mix = true, compact = true } },
    { id = "fan",   label = "Fan",   cn = "鼓风", short = "Fan", kinds = { wash = true, smelt = true, smoke = true, haunt = true } },
    { id = "mill",  label = "Mill",  cn = "粉碎锯", short = "Mil", kinds = { crush = true, saw = true } },
    { id = "seq",   label = "Seq",   cn = "序列合成", short = "Seq", kinds = { sequence = true, craft = true } },
}

local KIND_META = {
    press    = { tag = "PRS", label = "Mech Press",  cn = "动力压板", bg = colors.orange,    fg = colors.black },
    deploy   = { tag = "DPL", label = "Deployer",    cn = "机械手",   bg = colors.yellow,    fg = colors.black },
    spout    = { tag = "SPT", label = "Spout",       cn = "注液器",   bg = colors.cyan,      fg = colors.black },
    mix      = { tag = "MIX", label = "Mixer Basin", cn = "搅拌盆",   bg = colors.lightBlue, fg = colors.black },
    compact  = { tag = "CMP", label = "Press Basin", cn = "辊压盆",   bg = colors.orange,    fg = colors.black },
    wash     = { tag = "WSH", label = "Bulk Wash",   cn = "鼓风水洗", bg = colors.cyan,      fg = colors.black },
    smelt    = { tag = "SML", label = "Bulk Smelt",  cn = "鼓风熔炼", bg = colors.red,       fg = colors.white },
    smoke    = { tag = "SMK", label = "Bulk Smoke",  cn = "鼓风烟熏", bg = colors.orange,    fg = colors.black },
    haunt    = { tag = "HNT", label = "Bulk Haunt",  cn = "鼓风缠魂", bg = colors.magenta,   fg = colors.black },
    crush    = { tag = "CRS", label = "Crushing",    cn = "粉碎轮",   bg = colors.purple,    fg = colors.white },
    saw      = { tag = "SAW", label = "Mech Saw",    cn = "动力锯",   bg = colors.lime,      fg = colors.black },
    sequence = { tag = "SEQ", label = "Sequenced",   cn = "序列装配", bg = colors.purple,    fg = colors.white },
    craft    = { tag = "CRF", label = "Crafter 5x5", cn = "动力合成", bg = colors.yellow,    fg = colors.black },
}

local uiState = {
    mode          = "menu",    -- "menu" | "cart" | "auto" | "run"
    prevMode      = "menu",
    themeIdx      = 2,
    category        = "all",
    recipeModFilter = "fav",   -- "fav"(默认仅显示收藏) | "all"(全部) | "<modid>"(按模组归类)
    recipeSubCat    = nil,     -- 二级菜单子分类（nil = 显示文件夹目录，"__ALL__" = 展开全部，其余为子分类 ID）
    menuSearch      = "",
    menuSearching   = false,
    favRecipes      = {},      -- { [recipeName] = true }
    page          = 1,
    cartPage      = 1,
    autoPage      = 1,
    vaultSubTab   = "storage", -- "storage" | "fluids" | "capacity" | "kits"
    secVaultSubTab = "storage", -- 副屏独立标签页状态，防止主屏跳转联动副屏
    vaultSearch   = "",
    vaultSearching = false,
    vaultSort     = "count",   -- "count" | "slots" | "name"
    vaultModFilter = "all",    -- "all" | "create" | "minecraft" | ...
    vaultSubCat    = nil,      -- 仓库二级菜单（nil=平铺，"FOLDERS"=选子分类，"__ALL__"/子分类ID=展开）
    vaultMods     = { "__vfav__", "__vrecent__", "all" },
    vaultFavs     = {},
    vaultRecent   = {},
    seenMods      = { minecraft = true, create = true },
    hiddenMods    = {},
    hiddenRecipes     = {},
    onlyCraftable     = false,
    craftableCache    = {},
    craftableCacheVer = 0,
    vaultTopHogs  = false,     -- true = 仅显示最占格子的前 10 种物品
    vaultPage     = 1,
    fluidPage     = 1,
    capPage       = 1,
    kitPage       = 1,
    kitSelIdx     = 1,
    customKits    = {},        -- 游戏内从出货箱录制的自定义套装
    customAlerts  = {},        -- 游戏内自定义/屏蔽的低库存警戒 { [itemId] = minQty (0=屏蔽) }
    jobHistory    = {},        -- 最近 25 条生产工单历史
    histPage      = 1,
    bomPage       = 1,
    vaultSelId    = nil,
    vaultQty      = 64,
    vaultItems    = {},        -- { { id, name, count, slots, mod }, ... }
    itemCounts    = {},        -- 缓存全仓物品总数，UI 渲染零外设调用（彻底消除按钮延迟）
    lastSnapTime  = -999,
    vaultUsed     = 0,
    vaultTotal    = 0,
    vaultFrags    = 0,
    vaultStats    = {},        -- { { name, label, used, total, pct }, ... }
    capView       = "storage", -- "storage" | "kinetic" | "alerts" | "redstone"
    secCapView    = "storage", -- 副屏独立容量子视图
    idleZeroEnabled     = false,
    speedWorkRpm        = {},
    screensaver         = false,
    lastUserAct         = os.clock(),
    saverIdleSec        = 180, -- 待机 3 分钟自动进入极简工业铭牌屏保（菜单页按 S 可立即预览）
    idleZeroPausedUntil = 0,
    rsStates      = {},
    kinetic       = { hasAny = false, maxPct = 0, over = false, totalStress = 0, totalCap = 0, mainRpm = nil, stressList = {}, speedList = {} },
    fluidList     = {},        -- { { id, name, amount, capacity, pct }, ... }
    selectedIdx   = 1,
    targetStock   = CONFIG.DEFAULT_TARGET,
    outputDest    = "storage", -- "storage" | "chest"
    cart          = {},        -- { { recIdx = number, qty = number }, ... }
    autoEnabled   = false,     -- 被动自动补货总开关
    autoRules     = {},        -- { { recipeName = string, minStock = number, enabled = true }, ... }
    autoActive    = false,     -- 当前是否正在执行被动补货
    cartActive    = false,
    cartOrderIdx  = 0,
    cartOrderTot  = 0,
    runGoal       = 0,
    runCount      = 0,
    runCountMode  = "stock",
    status        = "Ready",
    toast         = "",
    toastUntil    = 0,
    toastLevel    = "ok",      -- "ok" | "warn" | "err"
    vaultFeedback = nil,       -- { kind = "pickup"|"deposit", state = "busy"|"ok"|"warn"|"err", text = "", untilTime = 0 }
    mainTask      = "-",
    subTask       = "-",
    progress      = "Idle",
    stock         = 0,
    success       = 0,
    fail          = 0,
    currentBatch  = 1,
    runStartTime  = 0,
    elapsedSec    = 0,
    spinFrame     = 0,
    logs          = {},
    stopRequested = false,
    termButtons   = {},
    monButtons    = {},
    vaultMonButtons = {},
    stockCache    = { idx = -1, count = 0, time = -999 },
    hostSynced    = false,
    remoteHasChest = false,
    remoteStorages = 0,
    remoteTanks    = 0
}

local buffers = {}
local countItem -- 前向声明
local renderTo, renderVault, diagnoseRecipeCached -- 前向声明
local feedbackTimer = nil
local lastBroadcastTime = -999

-- 被动生产规则持久化读写（重启电脑不丢失）
function FN.saveAutoConfig()
    if role ~= "host" or not CONFIG.AUTO_SAVE_FILE then return end
    pcall(function()
        local f = fs.open(CONFIG.AUTO_SAVE_FILE, "w")
        if f then
            f.write(textutils.serialize({
                enabled = uiState.autoEnabled,
                rules   = uiState.autoRules
            }))
            f.close()
        end
    end)
end

function FN.loadAutoConfig()
    if role ~= "host" or not CONFIG.AUTO_SAVE_FILE or not fs.exists(CONFIG.AUTO_SAVE_FILE) then return end
    pcall(function()
        local f = fs.open(CONFIG.AUTO_SAVE_FILE, "r")
        if f then
            local raw = f.readAll()
            f.close()
            local data = textutils.unserialize(raw)
            if type(data) == "table" then
                uiState.autoEnabled = (data.enabled == true)
                if type(data.rules) == "table" then
                    uiState.autoRules = {}
                    for _, r in ipairs(data.rules) do
                        if r.recipeName and RECIPE_BY_NAME[r.recipeName] then
                            table.insert(uiState.autoRules, {
                                recipeName = r.recipeName,
                                minStock   = math.max(1, tonumber(r.minStock) or 16),
                                enabled    = (r.enabled ~= false)
                            })
                        end
                    end
                end
            end
        end
    end)
end

FN.loadAutoConfig()

function FN.saveFavs()
    if role ~= "host" or not CONFIG.FAVS_SAVE_FILE then return end
    pcall(function()
        local f = fs.open(CONFIG.FAVS_SAVE_FILE, "w")
        if f then
            f.write(textutils.serialize(uiState.favRecipes))
            f.close()
        end
    end)
end

function FN.loadFavs()

function FN.saveVaultFavs()
    if role ~= "host" or not CONFIG.VAULT_FAVS_SAVE_FILE then return end
    pcall(function()
        local f = fs.open(CONFIG.VAULT_FAVS_SAVE_FILE, "w")
        if f then
            f.write(textutils.serialize(uiState.vaultFavs or {}))
            f.close()
        end
    end)
end

function FN.loadVaultFavs()

function FN.saveSeenMods()
    if role ~= "host" or not CONFIG.SEEN_MODS_SAVE_FILE then return end
    pcall(function()
        local f = fs.open(CONFIG.SEEN_MODS_SAVE_FILE, "w")
        if f then
            f.write(textutils.serialize(uiState.seenMods or {}))
            f.close()
        end
    end)
end

function FN.loadSeenMods()
    uiState.seenMods = { minecraft = true, create = true }
    if role ~= "host" or not CONFIG.SEEN_MODS_SAVE_FILE or not fs.exists(CONFIG.SEEN_MODS_SAVE_FILE) then return end
    pcall(function()
        local f = fs.open(CONFIG.SEEN_MODS_SAVE_FILE, "r")
        if f then
            local raw = f.readAll()
            f.close()
            local data = textutils.unserialize(raw)
            if type(data) == "table" then
                for k, v in pairs(data) do
                    if v then uiState.seenMods[tostring(k):lower()] = true end
                end
            end
        end
    end)
end

function FN.recordSeenMods(modCounts)
    if type(modCounts) ~= "table" then return end
    uiState.seenMods = uiState.seenMods or { minecraft = true, create = true }
    local changed = false
    for m, cnt in pairs(modCounts) do
        local low = tostring(m or ""):lower()
        if low ~= "" and (cnt or 0) > 0 and not uiState.seenMods[low] then
            uiState.seenMods[low] = true
            changed = true
        end
    end
    if changed then FN.saveSeenMods() end
end

function FN.saveHidden()
    if role ~= "host" or not CONFIG.HIDDEN_SAVE_FILE then return end
    pcall(function()
        local f = fs.open(CONFIG.HIDDEN_SAVE_FILE, "w")
        if f then
            f.write(textutils.serialize({
                mods    = uiState.hiddenMods or {},
                recipes = uiState.hiddenRecipes or {},
            }))
            f.close()
        end
    end)
end

function FN.loadHidden()
    uiState.hiddenMods = {}
    uiState.hiddenRecipes = {}
    if role ~= "host" or not CONFIG.HIDDEN_SAVE_FILE or not fs.exists(CONFIG.HIDDEN_SAVE_FILE) then return end
    pcall(function()
        local f = fs.open(CONFIG.HIDDEN_SAVE_FILE, "r")
        if f then
            local raw = f.readAll()
            f.close()
            local data = textutils.unserialize(raw)
            if type(data) == "table" then
                if type(data.mods) == "table" then uiState.hiddenMods = data.mods end
                if type(data.recipes) == "table" then uiState.hiddenRecipes = data.recipes end
            end
        end
    end)
end

function FN.countHiddenEntries()
    local n = 0
    for _, v in pairs(uiState.hiddenMods or {}) do if v then n = n + 1 end end
    for _, v in pairs(uiState.hiddenRecipes or {}) do if v then n = n + 1 end end
    return n
end

function FN.isRecipeCraftableNow(rec)
    if not rec or not rec.name then return false end
    local cache = uiState.craftableCache
    if cache and cache[rec.name] ~= nil then
        return cache[rec.name]
    end
    local items = uiState.itemCounts or {}
    local fluids = {}
    for _, f in ipairs(uiState.fluidList or {}) do
        fluids[f.id] = (fluids[f.id] or 0) + (f.amount or 0)
    end

    local function checkRec(r, depth, stack)
        if not r or depth > 4 then return false end
        if r.output and stack[r.output] then return false end
        if r.output then stack[r.output] = true end
        local reqI, reqF = FN.getRecipeRequirements(r)
        for fid, needMb in pairs(reqF or {}) do
            if (fluids[fid] or 0) < needMb then
                if r.output then stack[r.output] = nil end
                return false
            end
        end
        for iid, needCnt in pairs(reqI or {}) do
            local have = items[iid] or 0
            if have < needCnt then
                local subIdx, subRec = FN.findRecipeIdxByOutput(iid)
                if not (subRec and checkRec(subRec, depth + 1, stack)) then
                    if r.output then stack[r.output] = nil end
                    return false
                end
            end
        end
        if r.output then stack[r.output] = nil end
        return true
    end

    local ok = checkRec(rec, 0, {})
    if cache then cache[rec.name] = ok end
    return ok
end

function FN.isRecipeVisible(rec)
    if not rec then return false end
    if uiState.hiddenRecipes and uiState.hiddenRecipes[rec.name] then return false end
    local m = FN.getRecipeMod(rec)
    if uiState.hiddenMods and uiState.hiddenMods[m] then return false end
    if CONFIG.AUTO_HIDE_UNSEEN_MODS then
        if m ~= "minecraft" and m ~= "create" then
            local isFav = (uiState.favRecipes and uiState.favRecipes[rec.name] == true)
            if (not isFav) and (not (uiState.seenMods and uiState.seenMods[m])) then
                return false
            end
        end
    end
    if uiState.onlyCraftable and (not FN.isRecipeCraftableNow(rec)) then
        return false
    end
    return true
end

function FN.hideRecipe(recName)
    if not recName or recName == "" then return end
    uiState.hiddenRecipes = uiState.hiddenRecipes or {}
    uiState.hiddenRecipes[recName] = true
    FN.saveHidden()
    FN.setToast(tr("Hidden recipe: ", "已屏蔽配方: ") .. recLabel(recName), 2.6, "info")
end

function FN.hideMod(modId)
    local low = tostring(modId or ""):lower()
    if low == "" or low == "all" or low == "fav" or low == "minecraft" then
        FN.setToast(tr("Cannot hide core tab", "核心分类不可屏蔽"), 2.2, "warn")
        return
    end
    uiState.hiddenMods = uiState.hiddenMods or {}
    uiState.hiddenMods[low] = true
    FN.saveHidden()
    uiState.recipeModFilter = "all"
    uiState.recipeSubCat = nil
    uiState.page = 1
    FN.setToast(tr("Hidden mod: ", "已屏蔽模组: ") .. FN.getRecipeModLabel(low), 2.8, "info")
end

function FN.clearHidden()
    uiState.hiddenMods = {}
    uiState.hiddenRecipes = {}
    FN.saveHidden()
    FN.setToast(tr("Restored all hidden items", "已恢复全部被屏蔽的配方与模组"), 2.6, "ok")
end

FN.loadSeenMods()
FN.loadHidden()
    if role ~= "host" or not CONFIG.VAULT_FAVS_SAVE_FILE or not fs.exists(CONFIG.VAULT_FAVS_SAVE_FILE) then return end
    pcall(function()
        local f = fs.open(CONFIG.VAULT_FAVS_SAVE_FILE, "r")
        if f then
            local raw = f.readAll()
            f.close()
            local data = textutils.unserialize(raw)
            if type(data) == "table" then
                uiState.vaultFavs = data
            end
        end
    end)
end

function FN.toggleVaultFav(itemId)
    if not itemId or itemId == "" then return false end
    uiState.vaultFavs = uiState.vaultFavs or {}
    if uiState.vaultFavs[itemId] then
        uiState.vaultFavs[itemId] = nil
        FN.saveVaultFavs()
        FN.setToast(tr("Unpinned from *Pin", "已移出仓库 ★常用"), 2.2, "info")
        return false
    else
        uiState.vaultFavs[itemId] = true
        FN.saveVaultFavs()
        FN.setToast(tr("Pinned to *Pin", "已加入仓库 ★常用"), 2.2, "ok")
        return true
    end
end

function FN.recordVaultRecent(itemId)
    if not itemId or itemId == "" then return end
    local rec = uiState.vaultRecent or {}
    for i = #rec, 1, -1 do
        if rec[i] == itemId then table.remove(rec, i) end
    end
    table.insert(rec, 1, itemId)
    while #rec > 15 do table.remove(rec) end
    uiState.vaultRecent = rec
end

FN.loadVaultFavs()
    if role ~= "host" or not CONFIG.FAVS_SAVE_FILE or not fs.exists(CONFIG.FAVS_SAVE_FILE) then return end
    pcall(function()
        local f = fs.open(CONFIG.FAVS_SAVE_FILE, "r")
        if f then
            local raw = f.readAll()
            f.close()
            local data = textutils.unserialize(raw)
            if type(data) == "table" then
                uiState.favRecipes = data
            end
        end
    end)
end

FN.loadFavs()

function FN.saveCustomKits()
    if role ~= "host" or not CONFIG.KITS_SAVE_FILE then return end
    pcall(function()
        local f = fs.open(CONFIG.KITS_SAVE_FILE, "w")
        if f then
            f.write(textutils.serialize(uiState.customKits))
            f.close()
        end
    end)
end

function FN.loadCustomKits()
    if role ~= "host" or not CONFIG.KITS_SAVE_FILE or not fs.exists(CONFIG.KITS_SAVE_FILE) then return end
    pcall(function()
        local f = fs.open(CONFIG.KITS_SAVE_FILE, "r")
        if f then
            local raw = f.readAll()
            f.close()
            local data = textutils.unserialize(raw)
            if type(data) == "table" then
                uiState.customKits = data
            end
        end
    end)
end

FN.loadCustomKits()

function FN.saveCustomAlerts()
    if role ~= "host" or not CONFIG.ALERTS_SAVE_FILE then return end
    pcall(function()
        local f = fs.open(CONFIG.ALERTS_SAVE_FILE, "w")
        if f then
            f.write(textutils.serialize(uiState.customAlerts))
            f.close()
        end
    end)
end

function FN.loadCustomAlerts()
    if role ~= "host" or not CONFIG.ALERTS_SAVE_FILE or not fs.exists(CONFIG.ALERTS_SAVE_FILE) then return end
    pcall(function()
        local f = fs.open(CONFIG.ALERTS_SAVE_FILE, "r")
        if f then
            local raw = f.readAll()
            f.close()
            local data = textutils.unserialize(raw)
            if type(data) == "table" then
                uiState.customAlerts = data
            end
        end
    end)
end

FN.loadCustomAlerts()

function FN.saveJobHistory()
    if role ~= "host" or not CONFIG.HISTORY_SAVE_FILE then return end
    pcall(function()
        local f = fs.open(CONFIG.HISTORY_SAVE_FILE, "w")
        if f then
            f.write(textutils.serialize(uiState.jobHistory))
            f.close()
        end
    end)
end

function FN.loadJobHistory()
    if role ~= "host" or not CONFIG.HISTORY_SAVE_FILE or not fs.exists(CONFIG.HISTORY_SAVE_FILE) then return end
    pcall(function()
        local f = fs.open(CONFIG.HISTORY_SAVE_FILE, "r")
        if f then
            local raw = f.readAll()
            f.close()
            local data = textutils.unserialize(raw)
            if type(data) == "table" then
                uiState.jobHistory = data
            end
        end
    end)
end

FN.loadJobHistory()

function FN.recordJobHistory(srcKind, recName, qty, elapsedSec, result)
    if role ~= "host" then return end
    local dayNum = os.day and os.day() or 1
    local tVal = os.time and os.time() or 0
    local hh = math.floor(tVal) % 24
    local mm = math.floor((tVal - math.floor(tVal)) * 60) % 60
    local entry = {
        time    = string.format("D%d %02d:%02d", dayNum, hh, mm),
        src     = srcKind or "manual",
        name    = tostring(recName or "-"),
        qty     = math.max(0, math.floor(tonumber(qty) or 0)),
        elapsed = math.max(0, math.floor(tonumber(elapsedSec) or 0)),
        result  = result or "ok"
    }
    table.insert(uiState.jobHistory, 1, entry)
    while #uiState.jobHistory > 25 do
        table.remove(uiState.jobHistory)
    end
    FN.saveJobHistory()
end

function FN.getEffectiveAlerts()
    local map = {}
    if type(CONFIG.STOCK_ALERTS) == "table" then
        for id, minQ in pairs(CONFIG.STOCK_ALERTS) do
            if type(minQ) == "number" and minQ > 0 then map[id] = minQ end
        end
    end
    for id, minQ in pairs(uiState.customAlerts or {}) do
        if type(minQ) == "number" then
            if minQ > 0 then map[id] = minQ else map[id] = nil end
        end
    end
    return map
end

function FN.toggleItemAlert(itemId, qty)
    if not itemId or itemId == "" then return false, "" end
    local eff = FN.getEffectiveAlerts()
    local target = math.max(1, tonumber(qty) or 64)
    if eff[itemId] then
        -- 如果已监控：若当前数量与警戒线相同则关闭，否则更新为新阈值；若在默认配置里则写入 0 屏蔽
        if eff[itemId] == target then
            if type(CONFIG.STOCK_ALERTS) == "table" and CONFIG.STOCK_ALERTS[itemId] then
                uiState.customAlerts[itemId] = 0
            else
                uiState.customAlerts[itemId] = nil
            end
            FN.saveCustomAlerts()
            return false, tr("Alert Off: ", "已取消警戒: ") .. FN.itemDisplayName(itemId)
        else
            uiState.customAlerts[itemId] = target
            FN.saveCustomAlerts()
            return true, string.format("%s %s < %d", tr("Alert:", "更新警戒:"), FN.itemDisplayName(itemId), target)
        end
    else
        uiState.customAlerts[itemId] = target
        FN.saveCustomAlerts()
        return true, string.format("%s %s < %d", tr("Alert:", "已设警戒:"), FN.itemDisplayName(itemId), target)
    end
end

function FN.isPureAscii(s)
    if type(s) ~= "string" then return true end
    for i = 1, #s do
        if s:byte(i) > 127 then return false end
    end
    return true
end

local function kitDisplayName(k, idx)
    if not k then return "Kit" end
    if CONFIG.ENABLE_CN_UI then return k.name or k.en or ("Kit #" .. tostring(idx or 1)) end
    if k.en and k.en ~= "" then return k.en end
    if k.name and FN.isPureAscii(k.name) then return k.name end
    return "Kit #" .. tostring(idx or 1)
end

function FN.getAllKits()
    local list = {}
    if type(CONFIG.LOADOUT_PRESETS) == "table" then
        for _, k in ipairs(CONFIG.LOADOUT_PRESETS) do
            if type(k) == "table" and k.name and type(k.items) == "table" then
                table.insert(list, { name = k.name, en = k.en, items = k.items, custom = false })
            end
        end
    end
    for idx, k in ipairs(uiState.customKits) do
        if type(k) == "table" and k.name and type(k.items) == "table" then
            table.insert(list, { name = k.name, en = k.en, items = k.items, custom = true, customIdx = idx })
        end
    end
    return list
end

function FN.toggleFavorite(recName)
    if not recName or recName == "" then return end
    if uiState.favRecipes[recName] then
        uiState.favRecipes[recName] = nil
        FN.setToast(tr("Unpinned: ", "已取消置顶: ") .. recLabel(recName), 2, "warn")
    else
        uiState.favRecipes[recName] = true
        FN.setToast(tr("Pinned: ", "★ 已置顶: ") .. recLabel(recName), 2, "ok")
    end
    FN.saveFavs()
end

local function shortName(id)
    if not id then return "?" end
    local s = id:match(":(.+)$") or id
    return s:gsub("_", " ")
end

local function getCnName(engName)
    return CN_NAMES[engName] or engName or "-"
end

local RUN_DRAW_INTERVAL = 0.22
local VAULT_RUN_HEARTBEAT = 2.0
local lastRunDrawAt = 0
local lastVaultDrawAt = 0
local runDrawPending = false

function FN.markVaultDirty()
    uiState.vaultDirty = true
end

function FN.setToast(msg, dur, level)
    uiState.toast = msg or ""
    uiState.toastUntil = os.clock() + (dur or 2.5)
    uiState.toastLevel = level or "ok"
    uiState.vaultDirty = true
    feedbackTimer = os.startTimer((dur or 2.5) + 0.15)
end

function FN.redrawVaultImmediate()
    if not renderTo or not renderVault then return end
    if vaultMonitor then
        renderTo("vaultMon", vaultMonitor, renderVault, true)
        uiState.vaultDirty = false
        lastVaultDrawAt = os.clock()
    end
    if uiState.mode == "vault" then
        renderTo("term", term, renderVault)
        if monitor then renderTo("monitor", monitor, renderVault) end
    end
end

function FN.setVaultFeedback(kind, state, text, dur)
    local d = dur or 2.5
    uiState.vaultFeedback = {
        kind      = kind,
        state     = state,
        text      = text,
        untilTime = os.clock() + d
    }
    if state ~= "busy" then
        feedbackTimer = os.startTimer(d + 0.15)
    end
    FN.redrawVaultImmediate()
end

function FN.pushLog(msg)
    if not msg or msg == "" then return end
    if uiState.logs[1] and uiState.logs[1].msg == msg then return end
    local elapsed = math.max(0, math.floor(os.clock() - (uiState.runStartTime or 0)))
    local ts = string.format("%02d:%02d", math.floor(elapsed / 60), elapsed % 60)
    table.insert(uiState.logs, 1, { ts = ts, msg = msg })
    if #uiState.logs > 6 then
        table.remove(uiState.logs)
    end
end

function FN.hasOutputChest()
    if role == "remote" then return uiState.remoteHasChest end
    return outputChest.wrap ~= nil and outputChest.name ~= nil and outputChest.name ~= ""
end

function FN.getStorageCount()
    if role == "remote" then return uiState.remoteStorages end
    return #STORAGES
end

function FN.getTankCount()
    if role == "remote" then return uiState.remoteTanks end
    return #TANKS
end

local function getActiveDestLabel()
    if uiState.autoActive then
        return tr("STORAGE", "主仓库")
    end
    if uiState.outputDest == "chest" and FN.hasOutputChest() then
        return tr("CHEST", "出货箱")
    end
    return tr("STORAGE", "主仓库")
end

-- 购物车辅助操作
function FN.getCartQtyForRecipe(recIdx)
    for _, item in ipairs(uiState.cart) do
        if item.recIdx == recIdx then return item.qty end
    end
    return 0
end

function FN.getCartTotals()
    local orders = #uiState.cart
    local pcs = 0
    for _, item in ipairs(uiState.cart) do
        pcs = pcs + (item.qty or 0)
    end
    return orders, pcs
end

function FN.findRecipeIdxByOutput(itemId)
    if not itemId or itemId == "" then return nil, nil end
    local fallbackIdx, fallbackRec = nil, nil
    for i, rec in ipairs(RECIPES) do
        if rec.output == itemId then
            if getMissingStation(rec) == nil then
                return i, rec
            elseif not fallbackIdx then
                fallbackIdx, fallbackRec = i, rec
            end
        end
    end
    return fallbackIdx, fallbackRec
end

function FN.addToCart(recIdx, qty)
    local rec = RECIPES[recIdx]
    if not rec then return false, tr("Invalid recipe", "无效配方") end
    if getMissingStation(rec) then
        return false, tr("Missing ", "缺少工位 ") .. getMissingStation(rec)
    end
    local addQty = (qty and qty > 0) and qty or (CONFIG.DEFAULT_TARGET or 16)
    for _, item in ipairs(uiState.cart) do
        if item.recIdx == recIdx then
            item.qty = item.qty + addQty
            return true, string.format("+%d %s (%d)", addQty, recLabel(rec), item.qty)
        end
    end
    table.insert(uiState.cart, { recIdx = recIdx, qty = addQty })
    return true, string.format("%s %s x%d", tr("Added", "已加购"), recLabel(rec), addQty)
end

-- 被动补货规则操作
function FN.addAutoRule(recIdx, minQty)
    local rec = RECIPES[recIdx]
    if not rec then return false, tr("Invalid recipe", "无效配方") end
    local minStock = (minQty and minQty > 0) and minQty or (CONFIG.DEFAULT_TARGET or 16)
    for _, r in ipairs(uiState.autoRules) do
        if r.recipeName == rec.name then
            r.minStock = minStock
            r.enabled = true
            FN.saveAutoConfig()
            return true, string.format("%s >= %d", recLabel(rec), minStock)
        end
    end
    table.insert(uiState.autoRules, { recipeName = rec.name, minStock = minStock, enabled = true })
    FN.saveAutoConfig()
    return true, string.format("%s %s >= %d", tr("Auto:", "已设被动:"), recLabel(rec), minStock)
end

-- 主机状态无线广播（同步给手持 Pad）
-- 全仓索引、流体遥测、一键取货与存回
function FN.itemDisplayName(id)
    if CONFIG.ENABLE_CN_UI and ITEM_CN[id] then return ITEM_CN[id] end
    return shortName(id)
end

function FN.fluidDisplayName(id)
    if CONFIG.ENABLE_CN_UI and FLUID_CN[id] then return FLUID_CN[id] end
    return shortName(id)
end

function FN.storageDisplayLabel(rawName, idx)
    local low = (rawName or ""):lower()
    local num = rawName:match("_(%d+)$") or tostring(idx)
    if CONFIG.ENABLE_CN_UI then
        if low:find("vault", 1, true) then return "保险库 #" .. num end
        if low:find("barrel", 1, true) then return "木桶 #" .. num end
        if low:find("chest", 1, true) then return "箱子 #" .. num end
        if low:find("drawer", 1, true) then return "抽屉 #" .. num end
        if low:find("crate", 1, true) then return "板条箱 #" .. num end
        return "仓库 #" .. num
    end
    return shortName(rawName)
end

local unpackFn = table.unpack or unpack

function FN.parallelRun(tasks)
    if not tasks or #tasks == 0 then return end
    if #tasks == 1 then
        tasks[1]()
        return
    end
    if parallel and parallel.waitForAll then
        parallel.waitForAll(unpackFn(tasks))
    else
        for _, fn in ipairs(tasks) do fn() end
    end
end

function FN.refreshVaultIndex()
    if role ~= "host" then return end
    local map = {}
    local slotsMap = {}
    local modCounts = {}
    local partialByKey = {}
    local stats = {}
    local used, total = 0, 0
    local sizes = {}
    local lists = {}
    local tasks = {}
    for idx, st in ipairs(STORAGES) do
        table.insert(tasks, function()
            local okS, sz = pcall(st.wrap.size)
            if okS and type(sz) == "number" then sizes[idx] = sz end
        end)
        table.insert(tasks, function()
            local okL, list = pcall(st.wrap.list)
            if okL and list then lists[idx] = list end
        end)
    end
    FN.parallelRun(tasks)
    for idx, st in ipairs(STORAGES) do
        local stTotal = sizes[idx] or 0
        local stUsed = 0
        total = total + stTotal
        local list = lists[idx]
        if list then
            for _, item in pairs(list) do
                stUsed = stUsed + 1
                used = used + 1
                local cnt = item.count or 0
                map[item.name] = (map[item.name] or 0) + cnt
                slotsMap[item.name] = (slotsMap[item.name] or 0) + 1
                if cnt > 0 and cnt < 64 then
                    local key = item.name .. "|" .. tostring(item.nbt or "")
                    partialByKey[key] = (partialByKey[key] or 0) + 1
                end
            end
        end
        local pct = (stTotal > 0) and math.min(100, math.floor((stUsed / stTotal) * 100 + 0.5)) or 0
        table.insert(stats, {
            name  = st.name,
            label = FN.storageDisplayLabel(st.name, idx),
            used  = stUsed,
            total = stTotal,
            pct   = pct
        })
    end
    if FN.seedItemSnap then FN.seedItemSnap(map) end
    uiState.vaultDirty = true
    local frags = 0
    for _, c in pairs(partialByKey) do
        if c >= 2 then frags = frags + (c - 1) end
    end
    local arr = {}
    for id, cnt in pairs(map) do
        local modNs = id:match("^([^:]+):") or "other"
        modCounts[modNs] = (modCounts[modNs] or 0) + 1
        table.insert(arr, {
            id     = id,
            name   = FN.itemDisplayName(id),
            count  = cnt,
            slots  = slotsMap[id] or 1,
            mod    = modNs,
            subcat = FN.getRecipeSubCat({ output = id })
        })
    end
    FN.recordSeenMods(modCounts)
    local mods = {}
    for m, c in pairs(modCounts) do table.insert(mods, { m = m, c = c }) end
    table.sort(mods, function(a, b)
        if a.c == b.c then return a.m < b.m end
        return a.c > b.c
    end)
    local modList = { "__vfav__", "__vrecent__", "all" }
    for _, entry in ipairs(mods) do table.insert(modList, entry.m) end
    uiState.vaultMods = modList
    if uiState.vaultModFilter ~= "all" and uiState.vaultModFilter ~= "__vfav__" and uiState.vaultModFilter ~= "__vrecent__" and not modCounts[uiState.vaultModFilter] then
        uiState.vaultModFilter = "all"
    end

    if uiState.vaultSort == "name" then
        table.sort(arr, function(a, b) return a.name:lower() < b.name:lower() end)
    elseif uiState.vaultSort == "slots" then
        table.sort(arr, function(a, b)
            if a.slots == b.slots then
                if a.count == b.count then return a.name:lower() < b.name:lower() end
                return a.count > b.count
            end
            return a.slots > b.slots
        end)
    else
        table.sort(arr, function(a, b)
            if a.count == b.count then return a.name:lower() < b.name:lower() end
            return a.count > b.count
        end)
    end
    uiState.vaultItems   = arr
    uiState.itemCounts   = map
    uiState.craftableCacheVer = (uiState.craftableCacheVer or 0) + 1
    uiState.craftableCache = {}
    uiState.vaultUsed    = used
    uiState.vaultTotal   = total
    uiState.vaultFrags   = frags
    uiState.vaultStats   = stats
    uiState.lastSnapTime = os.clock()
    if FN.updateRedstoneLines then FN.updateRedstoneLines() end
end

-- 一键理仓：安全合并跨箱/同箱同类碎格（严格按 物品ID+NBT 匹配，绝不丢物）
function FN.defragmentStorages()
    if role ~= "host" or #STORAGES == 0 then return 0, 0 end
    FN.setVaultFeedback("defrag", "busy", tr("DEFRAGGING...", "正在合并碎格..."), 10)
    local beforeUsed = uiState.vaultUsed
    local groups = {}
    for sIdx, st in ipairs(STORAGES) do
        local okL, list = pcall(st.wrap.list)
        if okL and list then
            for slot, item in pairs(list) do
                if (item.count or 0) > 0 and (item.count or 0) < 64 then
                    local key = item.name .. "|" .. tostring(item.nbt or "")
                    if not groups[key] then groups[key] = {} end
                    table.insert(groups[key], {
                        sIdx  = sIdx,
                        st    = st,
                        slot  = slot,
                        count = item.count or 0
                    })
                end
            end
        end
    end

    local merges = 0
    for _, slots in pairs(groups) do
        if #slots >= 2 then
            -- 数量多的排前面作目标，数量少的排后面往里并
            table.sort(slots, function(a, b)
                if a.count == b.count then return a.sIdx < b.sIdx end
                return a.count > b.count
            end)
            local dstI = 1
            local srcI = #slots
            while dstI < srcI do
                local dst = slots[dstI]
                local src = slots[srcI]
                if src.count <= 0 then
                    srcI = srcI - 1
                elseif dst.count >= 64 then
                    dstI = dstI + 1
                else
                    local okM, moved = pcall(src.st.wrap.pushItems, dst.st.name, src.slot, nil, dst.slot)
                    moved = (okM and tonumber(moved)) or 0
                    if moved > 0 then
                        src.count = src.count - moved
                        dst.count = dst.count + moved
                        merges = merges + 1
                        if src.count <= 0 then srcI = srcI - 1 end
                    else
                        -- 目标格已达该物品真实上限（如末影珍珠 16、工具 1），换下一个目标格
                        dstI = dstI + 1
                    end
                end
            end
        end
    end

    FN.refreshVaultIndex()
    local freed = math.max(0, beforeUsed - uiState.vaultUsed)
    if freed > 0 or merges > 0 then
        FN.setVaultFeedback("defrag", "ok", string.format("%s -%d", tr("FREED SLOTS", "✓ 已释放格位"), freed), 2.8)
        FN.setToast(string.format("%s %d %s (%d)", tr("Defrag done: freed", "✓ 理仓完成：释放"), freed, tr("slots", "格"), merges), 3.2, "ok")
    else
        FN.setVaultFeedback("defrag", "warn", tr("ALREADY TIDY", "✓ 仓库已很整齐"), 2.5)
        FN.setToast(tr("Vault is already tidy", "仓库已是最紧凑状态，无需合并"), 2.6, "ok")
    end
    return freed, merges
end

function FN.refreshFluidTelemetry()
    if role ~= "host" then return end
    local fMap = {}
    local tLists = {}
    local tasks = {}
    for idx, tk in ipairs(TANKS) do
        table.insert(tasks, function()
            local ok, tList = pcall(tk.wrap.tanks)
            if ok and tList then tLists[idx] = tList end
        end)
    end
    FN.parallelRun(tasks)
    for idx = 1, #TANKS do
        local tList = tLists[idx]
        if tList then
            for _, t in pairs(tList) do
                local cap = t.capacity or 8000
                local amt = t.amount or 0
                if t.name and t.name ~= "" and amt > 0 then
                    if not fMap[t.name] then
                        fMap[t.name] = { id = t.name, name = FN.fluidDisplayName(t.name), amount = 0, capacity = 0 }
                    end
                    fMap[t.name].amount = fMap[t.name].amount + amt
                    fMap[t.name].capacity = fMap[t.name].capacity + cap
                end
            end
        end
    end
    if FN.seedFluidSnap then FN.seedFluidSnap(fMap) end
    uiState.vaultDirty = true
    local arr = {}
    for _, f in pairs(fMap) do
        f.pct = (f.capacity > 0) and math.min(100, math.floor((f.amount / f.capacity) * 100 + 0.5)) or 0
        table.insert(arr, f)
    end
    table.sort(arr, function(a, b) return a.amount > b.amount end)
    uiState.fluidList = arr
end

function FN.formatSu(n)
    n = math.floor(tonumber(n) or 0)
    if n >= 1000000 then return string.format("%.1fM", n / 1000000) end
    if n >= 1000 then return string.format("%.1fk", n / 1000) end
    return tostring(n)
end

function FN.refreshKineticTelemetry()
    if role ~= "host" then return end
    local sList, spList = {}, {}
    local totS, totC, maxPct = 0, 0, 0
    local anyOver = false
    for _, g in ipairs(STRESSOMETERS) do
        local ok1, st = pcall(g.wrap.getStress)
        local ok2, cp = pcall(g.wrap.getStressCapacity)
        if ok1 and ok2 then
            st = tonumber(st) or 0
            cp = tonumber(cp) or 0
            local over = (cp > 0 and st > cp) or (cp == 0 and st > 0)
            local pct = (cp > 0) and math.min(999, math.floor((st / cp) * 100 + 0.5)) or (st > 0 and 100 or 0)
            if pct > maxPct then maxPct = pct end
            if over then anyOver = true end
            totS = totS + st
            totC = totC + cp
            table.insert(sList, {
                name   = g.name,
                label  = g.label,
                stress = st,
                cap    = cp,
                pct    = pct,
                over   = over
            })
        end
    end
    local mainRpm = nil
    local mainRaw = nil
    for _, g in ipairs(SPEEDOMETERS) do
        local ok, rpm = pcall(g.wrap.getSpeed)
        if ok and type(rpm) == "number" then
            local absRpm = math.floor(math.abs(rpm) * 10 + 0.5) / 10
            local rawRpm = math.floor(rpm * 10 + 0.5) / 10
            if mainRpm == nil then
                mainRpm = absRpm
                mainRaw = rawRpm
            end
            table.insert(spList, {
                name  = g.name,
                label = g.label,
                rpm   = absRpm,
                raw   = rawRpm
            })
        end
    end
    local ctrlList = {}
    for i, g in ipairs(SPEED_CONTROLLERS) do
        local ok, tgt = pcall(g.wrap.getTargetSpeed)
        if ok and type(tgt) == "number" then
            local tRpm = math.floor(tgt + (tgt >= 0 and 0.5 or -0.5))
            if mainRaw == nil then
                mainRaw = tRpm
                mainRpm = math.abs(tRpm)
            end
            table.insert(ctrlList, {
                idx    = i,
                name   = g.name,
                label  = g.label,
                target = tRpm
            })
        end
    end
    uiState.kinetic = {
        hasAny      = (#sList > 0 or #spList > 0 or #ctrlList > 0),
        maxPct      = maxPct,
        over        = anyOver,
        totalStress = totS,
        totalCap    = totC,
        mainRpm     = mainRpm,
        mainRaw     = mainRaw,
        stressList  = sList,
        speedList   = spList,
        ctrlList    = ctrlList,
        idleZero    = (uiState.idleZeroEnabled == true)
    }
end

function FN.adjustSpeedController(idx, mode, delta)
    local g = SPEED_CONTROLLERS[idx]
    if not g or not g.wrap or type(g.wrap.setTargetSpeed) ~= "function" then
        FN.setToast(tr("Speed controller offline", "转速控制器离线"), 2)
        return false
    end
    local okCur, cur = pcall(g.wrap.getTargetSpeed)
    cur = (okCur and type(cur) == "number") and math.floor(cur + (cur >= 0 and 0.5 or -0.5)) or 0
    local nxt = cur
    if mode == "step" then
        nxt = cur + (tonumber(delta) or 0)
    elseif mode == "invert" then
        if cur == 0 then
            FN.setToast(g.label .. tr(": 0 RPM (cannot invert)", ": 当前为 0 RPM"), 2)
            return false
        end
        nxt = -cur
    elseif mode == "stop" then
        nxt = 0
    elseif mode == "set" then
        nxt = tonumber(delta) or 0
    end
    nxt = math.max(-256, math.min(256, math.floor(nxt + (nxt >= 0 and 0.5 or -0.5))))
    local okSet = pcall(g.wrap.setTargetSpeed, nxt)
    if not okSet then
        FN.setToast(tr("Failed to set speed", "调速写入失败"), 2)
        return false
    end
    if nxt ~= 0 then
        uiState.speedWorkRpm[g.name] = nxt
        uiState.idleZeroPausedUntil = os.clock() + 15
        if FN.saveIdleZeroState then FN.saveIdleZeroState() end
    end
    FN.refreshKineticTelemetry()
    local dirTxt = (nxt < 0) and tr(" (REV)", " (反转)") or ((nxt > 0) and tr(" (FWD)", " (正转)") or tr(" (STOP)", " (停机)"))
    local signTxt = (nxt > 0) and ("+" .. tostring(nxt)) or tostring(nxt)
    FN.setToast(string.format("%s -> %s RPM%s", g.label, signTxt, dirTxt), 2)
    return true
end

function FN.handleSpeedCtrlButton(id)
    if type(id) ~= "string" or id:sub(1, 3) ~= "sc_" then return false end
    local act, idxStr = id:match("^sc_([a-z0-9]+)_(%d+)$")
    local idx = tonumber(idxStr)
    if not act or not idx then return false end
    if act == "m64" then FN.adjustSpeedController(idx, "step", -64)
    elseif act == "m16" then FN.adjustSpeedController(idx, "step", -16)
    elseif act == "p16" then FN.adjustSpeedController(idx, "step", 16)
    elseif act == "p64" then FN.adjustSpeedController(idx, "step", 64)
    elseif act == "inv" then FN.adjustSpeedController(idx, "invert")
    elseif act == "stp" then FN.adjustSpeedController(idx, "stop")
    else return false end
    return true
end

local IDLE_ZERO_FILE = "/factory_idle_zero.cfg"

function FN.saveIdleZeroState()
    if role ~= "host" then return end
    local f = fs.open(IDLE_ZERO_FILE, "w")
    if f then
        f.write(textutils.serialize({
            enabled = uiState.idleZeroEnabled == true,
            workRpm = uiState.speedWorkRpm or {}
        }))
        f.close()
    end
end

function FN.loadIdleZeroState()
    if role ~= "host" or not fs.exists(IDLE_ZERO_FILE) then return end
    local f = fs.open(IDLE_ZERO_FILE, "r")
    if not f then return end
    local raw = f.readAll()
    f.close()
    local ok, data = pcall(textutils.unserialize, raw)
    if ok and type(data) == "table" then
        uiState.idleZeroEnabled = (data.enabled == true)
        if type(data.workRpm) == "table" then
            uiState.speedWorkRpm = data.workRpm
        end
    end
end

function FN.wakeSpeedControllers()
    if role ~= "host" or not uiState.idleZeroEnabled or #SPEED_CONTROLLERS == 0 then return end
    local changed = false
    for _, g in ipairs(SPEED_CONTROLLERS) do
        if g.wrap and type(g.wrap.setTargetSpeed) == "function" then
            local okCur, cur = pcall(g.wrap.getTargetSpeed)
            cur = (okCur and type(cur) == "number") and math.floor(cur + (cur >= 0 and 0.5 or -0.5)) or 0
            if cur == 0 then
                local want = tonumber(uiState.speedWorkRpm[g.name]) or 256
                if want == 0 then want = 256 end
                pcall(g.wrap.setTargetSpeed, want)
                changed = true
            else
                uiState.speedWorkRpm[g.name] = cur
            end
        end
    end
    if changed then FN.refreshKineticTelemetry() end
end

function FN.sleepSpeedControllers(force)
    if role ~= "host" or not uiState.idleZeroEnabled or #SPEED_CONTROLLERS == 0 then return end
    if uiState.mode == "run" then return end
    if (not force) and os.clock() < (uiState.idleZeroPausedUntil or 0) then return end
    local changed = false
    for _, g in ipairs(SPEED_CONTROLLERS) do
        if g.wrap and type(g.wrap.setTargetSpeed) == "function" then
            local okCur, cur = pcall(g.wrap.getTargetSpeed)
            cur = (okCur and type(cur) == "number") and math.floor(cur + (cur >= 0 and 0.5 or -0.5)) or 0
            if cur ~= 0 then
                uiState.speedWorkRpm[g.name] = cur
                pcall(g.wrap.setTargetSpeed, 0)
                changed = true
            end
        end
    end
    if changed then
        FN.saveIdleZeroState()
        FN.refreshKineticTelemetry()
    end
end

function FN.toggleIdleZero()
    uiState.idleZeroEnabled = not uiState.idleZeroEnabled
    uiState.idleZeroPausedUntil = 0
    if uiState.idleZeroEnabled then
        FN.sleepSpeedControllers(true)
        FN.saveIdleZeroState()
        FN.setToast(tr("Idle 0 RPM: ON", "待机 0 速停转: 已开启"), 2.5)
    else
        for _, g in ipairs(SPEED_CONTROLLERS) do
            if g.wrap and type(g.wrap.setTargetSpeed) == "function" then
                local okCur, cur = pcall(g.wrap.getTargetSpeed)
                cur = (okCur and type(cur) == "number") and math.floor(cur + (cur >= 0 and 0.5 or -0.5)) or 0
                if cur == 0 then
                    local want = tonumber(uiState.speedWorkRpm[g.name]) or 256
                    if want == 0 then want = 256 end
                    pcall(g.wrap.setTargetSpeed, want)
                end
            end
        end
        FN.saveIdleZeroState()
        FN.refreshKineticTelemetry()
        FN.setToast(tr("Idle 0 RPM: OFF", "待机 0 速停转: 已关闭"), 2.5)
    end
end

function FN.getStockAlertLists()
    local eff = FN.getEffectiveAlerts()
    local allList, lowList = {}, {}
    for id, minQ in pairs(eff) do
        local have = uiState.itemCounts[id] or 0
        local pct = math.min(100, math.floor((have / math.max(1, minQ)) * 100 + 0.5))
        local row = {
            id    = id,
            name  = FN.itemDisplayName(id),
            have  = have,
            min   = minQ,
            pct   = pct,
            isLow = (have < minQ)
        }
        table.insert(allList, row)
        if row.isLow then table.insert(lowList, row) end
    end
    local function cmp(a, b)
        if a.pct == b.pct then return a.name:lower() < b.name:lower() end
        return a.pct < b.pct
    end
    table.sort(allList, cmp)
    table.sort(lowList, cmp)
    return allList, lowList
end

local RS_SIDES = { top = true, bottom = true, left = true, right = true, front = true, back = true }

function FN.applyRedstoneOutput(targetStr, signal)
    if type(targetStr) ~= "string" or targetStr == "" then return false, "no_target" end
    local sig = (signal == true)
    local low = targetStr:lower()
    if RS_SIDES[low] then
        if redstone and redstone.setOutput then
            local ok = pcall(redstone.setOutput, low, sig)
            return ok, ok and low or "rs_err"
        end
        return false, "no_rs"
    end
    local pName, side = targetStr:match("^(.+):([A-Za-z]+)$")
    if pName and side and RS_SIDES[side:lower()] then
        if peripheral.isPresent(pName) then
            local ok = pcall(peripheral.call, pName, "setOutput", side:lower(), sig)
            return ok, ok and targetStr or "call_err"
        end
        return false, "offline"
    end
    return false, "bad_target"
end

function FN.updateRedstoneLines()
    if role ~= "host" then return 0 end
    local rules = CONFIG.REDSTONE_RULES or {}
    local prev = uiState.rsStates or {}
    local nextStates = {}
    local activeCount = 0
    for i, r in ipairs(rules) do
        local oldSt = prev[i] or {}
        local mode = oldSt.mode or "auto"
        local count = uiState.itemCounts[r.item] or 0
        local minQ = math.max(1, tonumber(r.min) or 64)
        local stopQ = math.max(minQ, tonumber(r.stopAt) or minQ)
        local active = (oldSt.active == true)
        if mode == "force_on" then
            active = true
        elseif mode == "force_off" then
            active = false
        else
            if count < minQ then
                active = true
            elseif count >= stopQ then
                active = false
            end
        end
        local inv = (r.invert == true)
        local signal = inv and (not active) or active
        local tgt = r.target or (r.relay and r.side and (r.relay .. ":" .. r.side)) or r.side or ""
        local ok = FN.applyRedstoneOutput(tgt, signal)
        if active then activeCount = activeCount + 1 end
        local dispName = CONFIG.ENABLE_CN_UI
            and (r.name or FN.itemDisplayName(r.item))
            or (r.en or (r.name and FN.isPureAscii(r.name) and r.name) or FN.itemDisplayName(r.item))
        nextStates[i] = {
            name   = dispName,
            item   = r.item,
            count  = count,
            min    = minQ,
            stopAt = stopQ,
            active = active,
            signal = signal,
            invert = inv,
            mode   = mode,
            target = tgt,
            ok     = ok
        }
    end
    uiState.rsStates = nextStates
    return activeCount
end

function FN.cycleRedstoneRuleMode(idx)
    local st = uiState.rsStates and uiState.rsStates[idx]
    if not st then return end
    if st.mode == "auto" then st.mode = "force_on"
    elseif st.mode == "force_on" then st.mode = "force_off"
    else st.mode = "auto" end
    FN.updateRedstoneLines()
end

function FN.deliverToOutputChest(itemId, wantQty)
    if not FN.hasOutputChest() then
        FN.setVaultFeedback("pickup", "err", tr("! NO CHEST", "! 未设取货箱"), 2.8)
        FN.setToast(tr("Set CONFIG.OUTPUT_CHEST first!", "请先配置顶部 OUTPUT_CHEST!"), 3, "err")
        return 0
    end
    FN.setVaultFeedback("pickup", "busy", tr("TAKING...", "正在取货..."), 5)
    local remain = wantQty
    local movedTotal = 0
    for _, st in ipairs(STORAGES) do
        if remain <= 0 then break end
        local ok, list = pcall(st.wrap.list)
        if ok and list then
            for slot, item in pairs(list) do
                if remain <= 0 then break end
                if item.name == itemId then
                    local moved = st.wrap.pushItems(outputChest.name, slot, remain) or 0
                    remain = remain - moved
                    movedTotal = movedTotal + moved
                end
            end
        end
    end
    FN.refreshVaultIndex()
    if movedTotal > 0 then
        FN.recordVaultRecent(itemId)
        FN.setVaultFeedback("pickup", "ok", string.format("%s x%d", tr("TOOK", "已取出"), movedTotal), 2.6)
        FN.setToast(string.format("%s %s x%d", tr("Delivered", "已取货"), FN.itemDisplayName(itemId), movedTotal), 3, "ok")
    else
        FN.setVaultFeedback("pickup", "err", tr("! FULL/EMPTY", "! 箱满或无货"), 2.8)
        FN.setToast(tr("Output chest full or out of stock!", "出货箱已满或库存不足!"), 3, "err")
    end
    return movedTotal
end

function FN.deliverLoadoutKit(kit)
    if not kit or type(kit.items) ~= "table" then return 0, 0 end
    if not FN.hasOutputChest() then
        FN.setVaultFeedback("kit_take", "err", tr("! NO CHEST", "! 未设取货箱"), 2.8)
        FN.setToast(tr("Set CONFIG.OUTPUT_CHEST first!", "请先配置 OUTPUT_CHEST!"), 3, "err")
        return 0, #kit.items
    end
    FN.setVaultFeedback("kit_take", "busy", tr("PACKING...", "正在整包取货..."), 8)
    local okKinds, shortKinds = 0, 0
    for _, entry in ipairs(kit.items) do
        local itemId, wantQty = entry[1], tonumber(entry[2]) or 1
        local remain = wantQty
        local moved = 0
        for _, st in ipairs(STORAGES) do
            if remain <= 0 then break end
            local okL, list = pcall(st.wrap.list)
            if okL and list then
                for slot, item in pairs(list) do
                    if remain <= 0 then break end
                    if item.name == itemId then
                        local m = st.wrap.pushItems(outputChest.name, slot, remain) or 0
                        remain = remain - m
                        moved = moved + m
                    end
                end
            end
        end
        if moved >= wantQty then okKinds = okKinds + 1 else shortKinds = shortKinds + 1 end
    end
    FN.refreshVaultIndex()
    if shortKinds == 0 then
        local txt = string.format("%s %d/%d", tr("PACKED", "已配齐"), okKinds, #kit.items)
        FN.setVaultFeedback("kit_take", "ok", txt, 2.8)
        FN.setToast(kit.name .. " " .. txt, 3, "ok")
    elseif okKinds > 0 then
        local txt = string.format("%s %d/%d", tr("PARTIAL", "部分取货"), okKinds, #kit.items)
        FN.setVaultFeedback("kit_take", "warn", txt, 3.0)
        FN.setToast(string.format("%s: %s (%d%s)", kit.name, txt, shortKinds, tr(" short", "项缺货")), 3.5, "warn")
    else
        FN.setVaultFeedback("kit_take", "err", tr("! EMPTY/FULL", "! 缺货或箱满"), 2.8)
        FN.setToast(tr("Kit items unavailable or chest full!", "套装物品无库存或出货箱已满!"), 3, "err")
    end
    return okKinds, shortKinds
end

function FN.queueMissingKitItems(kit)
    if not kit or type(kit.items) ~= "table" then return 0 end
    local added, noRec = 0, 0
    for _, entry in ipairs(kit.items) do
        local itemId, wantQty = entry[1], tonumber(entry[2]) or 1
        local have = uiState.itemCounts[itemId] or 0
        if have < wantQty then
            local need = wantQty - have
            local rIdx, rec = FN.findRecipeIdxByOutput(itemId)
            if rIdx and rec and getMissingStation(rec) == nil then
                local ok = FN.addToCart(rIdx, need)
                if ok then added = added + 1 end
            else
                noRec = noRec + 1
            end
        end
    end
    if added > 0 then
        local txt = string.format("%s %d%s", tr("Queued", "已加购"), added, tr(" itm", "项"))
        FN.setVaultFeedback("kit_cart", "ok", txt, 2.6)
        FN.setToast(kit.name .. ": " .. txt, 3, "ok")
    elseif noRec > 0 then
        FN.setVaultFeedback("kit_cart", "warn", tr("No recipes", "缺件无配方"), 2.6)
        FN.setToast(tr("Missing kit items have no ready recipe", "缺失物品暂无可用配方"), 3, "warn")
    else
        FN.setVaultFeedback("kit_cart", "ok", tr("All in stock", "库存已齐全"), 2.4)
        FN.setToast(tr("All kit items already in stock!", "该套装所有物品库存均充足!"), 2.5, "ok")
    end
    return added
end

function FN.recordKitFromOutputChest()
    if not FN.hasOutputChest() then
        FN.setVaultFeedback("kit_rec", "err", tr("! NO CHEST", "! 未设取货箱"), 2.6)
        return false
    end
    local okL, list = pcall(outputChest.wrap.list)
    if not okL or not list then return false end
    local agg = {}
    local order = {}
    for _, item in pairs(list) do
        if item.name and (item.count or 0) > 0 then
            if not agg[item.name] then
                agg[item.name] = 0
                table.insert(order, item.name)
            end
            agg[item.name] = agg[item.name] + item.count
        end
    end
    if #order == 0 then
        FN.setVaultFeedback("kit_rec", "warn", tr("! CHEST EMPTY", "! 出货箱为空"), 2.6)
        FN.setToast(tr("Put kit items into OUTPUT_CHEST first!", "请先把套装物品放入出货箱再录制!"), 3, "warn")
        return false
    end
    local items = {}
    for _, id in ipairs(order) do
        table.insert(items, { id, agg[id] })
    end
    local idx = #uiState.customKits + 1
    local kName = tr("Custom Kit #", "自定套装 #") .. tostring(idx)
    table.insert(uiState.customKits, { name = kName, items = items })
    FN.saveCustomKits()
    local all = FN.getAllKits()
    uiState.kitSelIdx = #all
    FN.setVaultFeedback("kit_rec", "ok", tr("SAVED!", "已录制!"), 2.5)
    FN.setToast(string.format("%s (%d%s)", kName, #items, tr(" itms", "种物品")), 3, "ok")
    return true
end

function FN.intakeFromInputChest()
    if role ~= "host" or not inputChest.wrap or #STORAGES == 0 then return 0 end
    if inputChest.name == CONFIG.OUTPUT_CHEST then return 0 end
    local ok, list = pcall(inputChest.wrap.list)
    if not ok or not list then return 0 end
    local movedTotal = 0
    for slot, item in pairs(list) do
        local remain = item.count or 0
        if remain > 0 then
            for _, st in ipairs(STORAGES) do
                if remain <= 0 then break end
                local okP, m = pcall(inputChest.wrap.pushItems, st.name, slot, remain)
                if okP and type(m) == "number" and m > 0 then
                    remain = remain - m
                    movedTotal = movedTotal + m
                end
            end
        end
    end
    if movedTotal > 0 then
        FN.refreshVaultIndex()
        FN.setToast(string.format("%s x%d", tr("Auto-Intake:", "入库箱已静默吸入"), movedTotal), 2.5, "ok")
    end
    return movedTotal
end

function FN.depositFromOutputChest()
    if not FN.hasOutputChest() then
        FN.setVaultFeedback("deposit", "err", tr("! NO CHEST", "! 未设取货箱"), 2.8)
        FN.setToast(tr("Set CONFIG.OUTPUT_CHEST first!", "请先配置 OUTPUT_CHEST!"), 3, "err")
        return 0
    end
    FN.setVaultFeedback("deposit", "busy", tr("DEPOSITING...", "正在存回..."), 5)
    local ok, list = pcall(outputChest.wrap.list)
    if not ok or not list then
        FN.setVaultFeedback("deposit", "err", tr("! CHEST ERR", "! 箱体读取失败"), 2.8)
        FN.setToast(tr("Failed to read output chest!", "无法读取出货箱!"), 3, "err")
        return 0
    end
    local hasItems = (next(list) ~= nil)
    local grand = 0
    for slot, item in pairs(list) do
        local moved = 0
        for _, st in ipairs(STORAGES) do
            local sOk, sList = pcall(st.wrap.list)
            local hasSame = false
            if sOk and sList then
                for _, si in pairs(sList) do
                    if si.name == item.name then hasSame = true break end
                end
            end
            if hasSame then
                moved = moved + (outputChest.wrap.pushItems(st.name, slot) or 0)
                if moved >= item.count then break end
            end
        end
        if moved < item.count then
            for _, st in ipairs(STORAGES) do
                moved = moved + (outputChest.wrap.pushItems(st.name, slot) or 0)
                if moved >= item.count then break end
            end
        end
        grand = grand + moved
    end
    FN.refreshVaultIndex()
    if grand > 0 then
        FN.setVaultFeedback("deposit", "ok", string.format("%s x%d", tr("STORED", "已存回"), grand), 2.6)
        FN.setToast(string.format("%s x%d", tr("Deposited", "已存回主仓"), grand), 3, "ok")
    elseif not hasItems then
        FN.setVaultFeedback("deposit", "warn", tr("! CHEST EMPTY", "! 出货箱为空"), 2.6)
        FN.setToast(tr("Output chest is empty", "出货箱内没有物品"), 2.8, "warn")
    else
        FN.setVaultFeedback("deposit", "err", tr("! VAULT FULL", "! 主仓空间不足"), 2.8)
        FN.setToast(tr("Main storage is full!", "主仓库已满，无法存入!"), 3, "err")
    end
    return grand
end

function FN.broadcastState(includeRecipes, force)
    if role ~= "host" or not wirelessModem then return end
    local now = os.clock()
    if not force and not includeRecipes and (now - lastBroadcastTime) < 0.25 then
        return
    end
    lastBroadcastTime = now

    local pkt = {
        kind          = "factory_state",
        hostMode      = uiState.mode,
        modLabels     = MOD_CN,
        outputDest    = uiState.outputDest,
        hasChest      = FN.hasOutputChest(),
        storages      = #STORAGES,
        tanks         = #TANKS,
        cart          = uiState.cart,
        cartActive    = uiState.cartActive,
        cartOrderIdx  = uiState.cartOrderIdx,
        cartOrderTot  = uiState.cartOrderTot,
        runGoal       = uiState.runGoal,
        runCount      = uiState.runCount,
        runCountMode  = uiState.runCountMode,
        status        = uiState.status,
        mainTask      = uiState.mainTask,
        mainTaskCn    = CONFIG.ENABLE_CN_UI and getCnName(uiState.mainTask) or uiState.mainTask,
        subTask       = uiState.subTask,
        progress      = uiState.progress,
        success       = uiState.success,
        fail          = uiState.fail,
        currentBatch  = uiState.currentBatch,
        elapsedSec    = (uiState.mode == "run") and math.max(0, math.floor(now - uiState.runStartTime)) or 0,
        stopRequested = uiState.stopRequested,
        logs          = uiState.logs,
        favs          = uiState.favRecipes,
        vaultFavs     = uiState.vaultFavs,
        vaultRecent   = uiState.vaultRecent,
        kinetic       = uiState.kinetic,
        lowStock      = select(2, FN.getStockAlertLists()),
        rsLines       = uiState.rsStates,
        history       = (function()
            local hOut = {}
            for i = 1, math.min(10, #(uiState.jobHistory or {})) do
                local it = uiState.jobHistory[i]
                table.insert(hOut, {
                    src     = it.src,
                    name    = CONFIG.ENABLE_CN_UI and getCnName(it.name) or it.name,
                    qty     = it.qty,
                    elapsed = it.elapsed,
                    result  = it.result
                })
            end
            return hOut
        end)()
    }

    if includeRecipes then
        FN.refreshVaultIndex()
        FN.refreshFluidTelemetry()
        local rList = {}
        for i, rec in ipairs(RECIPES) do
            if FN.isRecipeVisible(rec) then
                local diag = diagnoseRecipeCached and diagnoseRecipeCached(rec, rec.outCount or 1, true) or nil
                table.insert(rList, {
                name        = rec.name,
                cnName      = CN_NAMES[rec.name] or (rec.output and ITEM_CN[rec.output]) or rec.name,
                kind        = rec.kind,
                mod         = FN.getRecipeMod(rec),
                subcat      = FN.getRecipeSubCat(rec),
                output      = rec.output,
                outCount    = rec.outCount,
                missing     = getMissingStation(rec),
                maxCraft    = diag and diag.maxItems or 0,
                missSummary = diag and diag.missText or ""
                })
            end
        end
        pkt.recipes = rList
        pkt.vaultItems = uiState.vaultItems
        pkt.vaultUsed  = uiState.vaultUsed
        pkt.vaultTotal = uiState.vaultTotal
        pkt.fluidList  = uiState.fluidList
        local kList = {}
        for kIdx, k in ipairs(FN.getAllKits()) do
            local kItems = {}
            for _, it in ipairs(k.items) do
                table.insert(kItems, {
                    id   = it[1],
                    name = FN.itemDisplayName(it[1]),
                    qty  = tonumber(it[2]) or 1,
                    have = uiState.itemCounts[it[1]] or 0
                })
            end
            table.insert(kList, { name = kitDisplayName(k, kIdx), custom = k.custom, items = kItems })
        end
        pkt.kitList = kList
    end

    FN.sendWireless(pkt)
end

function FN.applyPalette(target)
    if not target or not target.isColor or not target.isColor() then return end
    if not target.setPaletteColor then return end
    local pal = THEMES[uiState.themeIdx].palette
    for col, hex in pairs(pal) do
        pcall(target.setPaletteColor, col, hex)
    end
end

function FN.applyAllPalettes()
    FN.applyPalette(term.current())
    if monitor then FN.applyPalette(monitor) end
    if vaultMonitor then FN.applyPalette(vaultMonitor) end
end

function FN.getBuffer(key, target)
    local parent = (key == "term") and term.current() or target
    local w, h = parent.getSize()
    local b = buffers[key]
    if not b or b.target ~= parent or b.w ~= w or b.h ~= h then
        local win = window.create(parent, 1, 1, w, h, false)
        b = { target = parent, win = win, w = w, h = h }
        buffers[key] = b
    end
    return b.win, w, h
end

function FN.getRecipeMod(rec)
    if not rec then return "other" end
    if rec.mod and rec.mod ~= "" then return tostring(rec.mod):lower() end
    local out = tostring(rec.output or "")
    local ns = out:match("^([^:]+):")
    return (ns and ns ~= "") and ns:lower() or "minecraft"
end

function FN.getRecipeModLabel(modId)
    if modId == "fav" then return tr("*Fav", "★收藏") end
    if modId == "all" then return tr("All", "全部") end
    local low = tostring(modId or ""):lower()
    if CONFIG.ENABLE_CN_UI and type(MOD_CN) == "table" and MOD_CN[low] then
        return MOD_CN[low]
    end
    local cnMap = {
        minecraft                   = "原版",
        create                      = "机械动力",
        createaddition              = "新纪元",
        createdieselgenerators      = "柴油动力",
        create_connected            = "机械连接",
        create_enchantment_industry = "附魔工业",
        create_new_age              = "机械新纪元",
        create_steam_n_rails        = "蒸汽铁轨",
        railways                    = "蒸汽铁轨",
        farmersdelight              = "农夫乐事",
        farm_and_charm              = "农庄物语",
        kaleidoscope_cookery        = "森罗物语",
        aeronautics                 = "航空学",
        create_aeronautics          = "航空学",
        computercraft               = "电脑",
        cc_tweaked                  = "电脑",
        linguaperipherals           = "语言外设",
        advancedperipherals         = "高级外设",
        sophisticatedstorage        = "精妙存储",
        sophisticatedbackpacks      = "精妙背包",
        storagedrawers              = "储物抽屉",
        toms_storage                = "汤姆存储",
        mekanism                    = "通用机械",
        ae2                         = "应用能源",
    }
    local enMap = {
        minecraft          = "MC",
        create             = "Create",
        createaddition     = "CA",
        farmersdelight     = "FD",
        aeronautics        = "Aero",
        create_aeronautics = "Aero",
        computercraft      = "CC",
    }
    if CONFIG.ENABLE_CN_UI and cnMap[low] then return cnMap[low] end
    if enMap[low] then return enMap[low] end
    local pretty = low:sub(1, 1):upper() .. low:sub(2)
    return (#pretty > 8) and pretty:sub(1, 8) or pretty
end

function FN.getRecipeMods()
    local seen = {}
    local mods = {}
    for _, rec in ipairs(RECIPES) do
        if FN.isRecipeVisible(rec) then
            local m = FN.getRecipeMod(rec)
            if not seen[m] then
                seen[m] = true
                table.insert(mods, m)
            end
        end
    end
    table.sort(mods, function(a, b)
        if a == "create" then return true end
        if b == "create" then return false end
        if a == "minecraft" then return true end
        if b == "minecraft" then return false end
        return a < b
    end)
    local out = { "fav", "all" }
    for _, m in ipairs(mods) do table.insert(out, m) end
    return out
end

function FN.getRecipeSubCat(rec)
    if not rec then return "misc" end
    if rec.subcat and rec.subcat ~= "" then return rec.subcat end
    local id = tostring(rec.output or ""):lower()
    local bare = id:match(":(.+)$") or id
    local kind = rec.kind or ""

    -- 1. 食物与烹饪
    if kind == "smoke" or bare:find("cooked_") or bare:find("baked_") or bare:find("bread")
        or bare:find("cake") or bare:find("pie") or bare:find("cookie") or bare:find("stew")
        or bare:find("soup") or bare:find("golden_apple") or bare:find("golden_carrot")
        or bare:find("sugar") or bare:find("honey_bottle") or bare:find("milk_bucket")
        or bare:find("chocolate") or bare:find("tea") or bare:find("dough") or bare:find("flour") then
        return "food"
    end
    -- 2. 红石、传动与机械
    if bare:find("redstone") or bare:find("piston") or bare:find("observer") or bare:find("hopper")
        or bare:find("dispenser") or bare:find("dropper") or bare:find("comparator") or bare:find("repeater")
        or bare:find("rail") or bare:find("minecart") or bare:find("lever") or bare:find("button")
        or bare:find("pressure_plate") or bare:find("target") or bare:find("tripwire") or bare:find("daylight")
        or bare:find("sculk") or bare:find("crafter") or bare:find("lamp") or bare:find("bulb")
        or bare:find("shaft") or bare:find("cogwheel") or bare:find("gear") or bare:find("belt")
        or bare:find("funnel") or bare:find("chute") or bare:find("depot") or bare:find("basin")
        or bare:find("deployer") or bare:find("press") or bare:find("mixer") or bare:find("saw")
        or bare:find("crushing") or bare:find("spout") or bare:find("fan") or bare:find("pipe")
        or bare:find("pump") or bare:find("tank") or bare:find("valve") or bare:find("engine")
        or bare:find("wheel") or bare:find("bearing") or bare:find("clutch") or bare:find("casing")
        or bare:find("track") or bare:find("mechanism") or bare:find("tube") or bare:find("burner") then
        return "tech"
    end
    -- 3. 工具、武器与装备
    if bare:find("sword") or bare:find("pickaxe") or bare:find("_axe") or bare:find("shovel")
        or bare:find("_hoe") or bare:find("helmet") or bare:find("chestplate") or bare:find("leggings")
        or bare:find("boots") or bare:find("bow") or bare:find("arrow") or bare:find("shield")
        or bare:find("shears") or bare:find("flint_and_steel") or bare:find("fishing_rod")
        or bare:find("compass") or bare:find("clock") or bare:find("spyglass") or bare:find("brush")
        or bare:find("mace") or bare:find("wrench") or bare:find("goggles") or bare:find("sand_paper")
        or bare:find("bucket") or bare:find("lead") or bare:find("boat") then
        return "tools"
    end
    -- 4. 功能方块与装饰
    if bare:find("chest") or bare:find("barrel") or bare:find("furnace") or bare:find("smoker")
        or bare:find("crafting_table") or bare:find("anvil") or bare:find("enchanting") or bare:find("brewing")
        or bare:find("cauldron") or bare:find("beacon") or bare:find("bed") or bare:find("torch")
        or bare:find("lantern") or bare:find("candle") or bare:find("banner") or bare:find("sign")
        or bare:find("shulker") or bare:find("bookshelf") or bare:find("lectern") or bare:find("loom")
        or bare:find("stonecutter") or bare:find("grindstone") or bare:find("smithing") or bare:find("cartography")
        or bare:find("composter") or bare:find("beehive") or bare:find("respawn") or bare:find("lodestone")
        or bare:find("painting") or bare:find("item_frame") or bare:find("armor_stand") or bare:find("flower_pot")
        or bare:find("jukebox") or bare:find("note_block") or bare:find("vault") then
        return "decor"
    end
    -- 5. 建筑方块（木、石、砖、玻璃、陶瓦、混凝土）
    if bare:find("planks") or bare:find("slab") or bare:find("stairs") or bare:find("fence")
        or bare:find("door") or bare:find("trapdoor") or bare:find("wall") or bare:find("brick")
        or bare:find("stone") or bare:find("deepslate") or bare:find("tuff") or bare:find("granite")
        or bare:find("diorite") or bare:find("andesite") or bare:find("quartz") or bare:find("prismarine")
        or bare:find("purpur") or bare:find("basalt") or bare:find("terracotta") or bare:find("concrete")
        or bare:find("glass") or bare:find("wool") or bare:find("carpet") or bare:find("copper")
        or bare:find("wood") or bare:find("log") or bare:find("hyphae") or bare:find("stem")
        or bare:find("bamboo") or bare:find("ladder") or bare:find("scaffolding") or bare:find("bars")
        or bare:find("chain") or bare:find("moss") or bare:find("mud") or bare:find("snow") or bare:find("ice") then
        return "build"
    end
    -- 6. 矿物、锭、染料与基础材料
    if kind == "smelt" or bare:find("ingot") or bare:find("nugget") or bare:find("sheet")
        or bare:find("dye") or bare:find("dust") or bare:find("powder") or bare:find("coal")
        or bare:find("charcoal") or bare:find("diamond") or bare:find("emerald") or bare:find("lapis")
        or bare:find("amethyst") or bare:find("netherite") or bare:find("blaze") or bare:find("ender")
        or bare:find("paper") or bare:find("book") or bare:find("stick") or bare:find("bone")
        or bare:find("leather") or bare:find("slime") or bare:find("magma") or bare:find("clay")
        or bare:find("alloy") or bare:find("raw_") or bare:find("block") then
        return "mat"
    end
    return "misc"
end

function FN.getSubCatLabel(subId)
    local map = {
        __ALL__ = { en = "All in Group",   cn = "全部展开" },
        tech    = { en = "Redstone & Tech", cn = "红石与机械" },
        tools   = { en = "Tools & Gear",   cn = "工具与装备" },
        build   = { en = "Building Blocks", cn = "建筑与石木" },
        decor   = { en = "Functional",     cn = "功能与装饰" },
        mat     = { en = "Ores & Materials", cn = "矿物与材料" },
        food    = { en = "Food & Cooking", cn = "食物与烹饪" },
        misc    = { en = "Other Items",    cn = "其他物品" },
    }
    local m = map[subId]
    if m then return tr(m.en, m.cn) end
    return tostring(subId or "-")
end

function FN.getRecipeSubFolders()
    local kinds = nil
    if uiState.category ~= "all" then
        for _, c in ipairs(CATEGORIES) do
            if c.id == uiState.category then kinds = c.kinds break end
        end
    end
    local modF = uiState.recipeModFilter or "fav"
    local counts = {}
    local total = 0
    for _, rec in ipairs(RECIPES) do
        local catOk = FN.isRecipeVisible(rec) and ((uiState.category == "all") or (kinds and kinds[rec.kind]))
        local modOk = (modF == "all") or (FN.getRecipeMod(rec) == modF)
        if catOk and modOk then
            local sc = FN.getRecipeSubCat(rec)
            counts[sc] = (counts[sc] or 0) + 1
            total = total + 1
        end
    end
    local order = { "tech", "mat", "tools", "decor", "build", "food", "misc" }
    local folders = {}
    if total > 0 then
        table.insert(folders, { id = "__ALL__", count = total })
    end
    for _, sc in ipairs(order) do
        if (counts[sc] or 0) > 0 then
            table.insert(folders, { id = sc, count = counts[sc] })
        end
    end
    return folders
end

function FN.getFilteredRecipes()
    local kinds = nil
    if uiState.category ~= "all" then
        for _, c in ipairs(CATEGORIES) do
            if c.id == uiState.category then
                kinds = c.kinds
                break
            end
        end
    end
    local q = (uiState.menuSearch or ""):lower()
    local modF = uiState.recipeModFilter or "fav"
    local favOut, normOut = {}, {}
    for i, rec in ipairs(RECIPES) do
        local catOk = FN.isRecipeVisible(rec) and ((uiState.category == "all") or (kinds and kinds[rec.kind]))
        local isFav = (uiState.favRecipes[rec.name] == true)
        local modOk = true
        if q == "" then
            -- 无搜索关键词时按收藏/模组归类过滤；输入关键词时自动跨全库检索方便快速找配方
            if modF == "fav" then
                modOk = isFav
            elseif modF ~= "all" then
                modOk = (FN.getRecipeMod(rec) == modF)
            end
        elseif modF ~= "all" and modF ~= "fav" then
            modOk = (FN.getRecipeMod(rec) == modF)
        end
        local subOk = true
        if q == "" and modF ~= "fav" and uiState.recipeSubCat and uiState.recipeSubCat ~= "__ALL__" then
            subOk = (FN.getRecipeSubCat(rec) == uiState.recipeSubCat)
        end
        if catOk and modOk and subOk then
            local matchOk = true
            if q ~= "" then
                local cn = recLabel(rec):lower()
                local en = (rec.name or ""):lower()
                local outId = (rec.output or ""):lower()
                local modId = FN.getRecipeMod(rec)
                local modLbl = FN.getRecipeModLabel(modId):lower()
                local tag = ((KIND_META[rec.kind] and KIND_META[rec.kind].tag) or ""):lower()
                matchOk = cn:find(q, 1, true) or en:find(q, 1, true) or outId:find(q, 1, true)
                    or modId:find(q, 1, true) or modLbl:find(q, 1, true) or tag:find(q, 1, true)
            end
            if matchOk then
                local entry = { idx = i, rec = rec }
                if isFav then
                    table.insert(favOut, entry)
                else
                    table.insert(normOut, entry)
                end
            end
        end
    end
    for _, e in ipairs(normOut) do table.insert(favOut, e) end
    return favOut
end

function FN.getCachedStock(itemId)
    if role == "remote" or not itemId then return 0 end
    if (os.clock() - uiState.lastSnapTime) > 12 then
        FN.refreshVaultIndex()
    end
    return uiState.itemCounts[itemId] or 0
end

function FN.getSelectedStockCached(rec, forceRefresh)
    if role == "remote" or not rec then return 0 end
    if forceRefresh then FN.refreshVaultIndex() end
    return FN.getCachedStock(rec.output)
end

-- 语音播报
local lastVoiceMsg = ""
local lastVoiceTime = -999
function FN.speak(msg, force)
    if role ~= "host" or not CONFIG.ENABLE_VOICE or not narrator or not msg or msg == "" then return end
    local now = os.clock()
    if not force and msg == lastVoiceMsg and (now - lastVoiceTime) < (CONFIG.VOICE_COOLDOWN or 15) then
        return
    end
    lastVoiceMsg = msg
    lastVoiceTime = now
    pcall(function()
        if narrator.playVoice then
            narrator.playVoice(msg, CONFIG.VOICE_RADIUS or 48)
        elseif narrator.globalVoice then
            narrator.globalVoice(msg)
        end
    end)
end

local function translateStatusCn(st)
    if st == "Ready" then return "待机就绪" end
    if st == "Target Reached!" then return "已达目标库存" end
    if st == "Cart Completed!" then return "购物车全部完成" end
    if st == "Storage Full!" then return "仓库已满!" end
    if st == "Output Chest Full!" then return "出货箱已满!" end
    if st == "Cleaning stations..." then return "清理工位中" end
    if st == "Stopping after step..." then return "正在停机..." end
    if st == "Cancelling & evacuating..." then return "正在取消并吸出物品..." end
    if st == "Evacuating stations..." then return "正在吸出工位残留..." end
    if st:sub(1, 5) == "Need:" then return "缺料: " .. st:sub(7) end
    if st == "Processing..." or st == "Deploying..." or st == "Sequencing..." then return "正在加工" end
    if st == "Crafting 5x5..." then return "5x5动力合成中" end
    if st == "Loading Basin..." or st == "Waiting Basin..." then return "工作盆加工中" end
    if st:sub(1, 7) == "Feeding" then return "机器投料中" end
    if st == "Pushing Fluid..." or st == "Spouting..." then return "正在注液" end
    if st:find("Burner") then return "烈焰人加热中" end
    return st
end

function FN.updateFlapDisplay()
    if role ~= "host" or not CONFIG.ENABLE_FLAP_DISPLAY or not flapDisplay then return end
    local lines = {}
    if uiState.mode ~= "run" then
        local selRec = RECIPES[uiState.selectedIdx]
        local selCn = selRec and getCnName(selRec.name) or "无"
        local orders = #uiState.cart
        lines[1] = "== 万能自动加工中心 =="
        lines[2] = orders > 0 and string.format("购物车: %d 项待产", orders)
            or (uiState.autoEnabled and string.format("被动补货: 监控 %d 项", #uiState.autoRules) or "状态: 待机就绪")
        lines[3] = "已选: " .. selCn
        lines[4] = string.format("出货:%s 仓:%d", (uiState.outputDest == "chest" and FN.hasOutputChest()) and "指定箱" or "主仓库", #STORAGES)
    else
        local tgtStr = uiState.runGoal == 0 and "无限" or tostring(uiState.runGoal)
        local prefix = uiState.autoActive and "[被动]"
            or (uiState.cartActive and string.format("[%d/%d]", uiState.cartOrderIdx, uiState.cartOrderTot) or "生产:")
        lines[1] = prefix .. " " .. getCnName(uiState.mainTask)
        lines[2] = "状态: " .. translateStatusCn(uiState.status)
        lines[3] = string.format("%s: %d / %s", uiState.runCountMode == "crafted" and "进度" or "库存", uiState.runCount, tgtStr)
        lines[4] = string.format("完成:%d  去向:%s", uiState.success, (not uiState.autoActive and uiState.outputDest == "chest" and FN.hasOutputChest()) and "指定箱" or "主仓库")
    end

    for i = 1, 4 do
        if lastFlapLines[i] ~= lines[i] then
            lastFlapLines[i] = lines[i]
            pcall(function()
                if flapDisplay.writeLine then
                    flapDisplay.writeLine(i, lines[i])
                elseif flapDisplay.setLine then
                    flapDisplay.setLine(i, lines[i])
                end
            end)
        end
    end
end

function FN.configureOneMonitor(m)
    if not m then return end
    pcall(function()
        m.setTextScale(1)
        local w, h = m.getSize()
        if w < 48 or h < 18 then
            m.setTextScale(0.5)
        end
    end)
    FN.applyPalette(m)
end

function FN.configureMonitor()
    FN.configureOneMonitor(monitor)
    FN.configureOneMonitor(vaultMonitor)
end

-- 绘图基础原语（全 UTF-8 宽度感知）
function FN.fillRect(win, x, y, w, h, bg)
    if w <= 0 or h <= 0 then return end
    win.setBackgroundColor(bg)
    local blank = string.rep(" ", w)
    for row = y, y + h - 1 do
        win.setCursorPos(x, row)
        win.write(blank)
    end
end

local function drawText(win, x, y, txt, fg, bg, maxW)
    if maxW and maxW <= 0 then return end
    win.setCursorPos(x, y)
    if bg then win.setBackgroundColor(bg) end
    if fg then win.setTextColor(fg) end
    local s = maxW and utf8Truncate(txt, maxW) or tostring(txt or "")
    win.write(s)
end

local function drawButton(win, btns, id, x, y, w, label, bg, fg, h)
    h = h or 1
    if w <= 0 or h <= 0 then return end
    FN.fillRect(win, x, y, w, h, bg)
    local textY = y + math.floor((h - 1) / 2)
    local clipped = utf8Truncate(label, w)
    local visW = utf8Width(clipped)
    local leftPad = math.floor(math.max(0, w - visW) / 2)
    win.setCursorPos(x + leftPad, textY)
    win.setBackgroundColor(bg)
    win.setTextColor(fg)
    win.write(clipped)
    if btns and id then
        table.insert(btns, { id = id, x1 = x, y1 = y, x2 = x + w - 1, y2 = y + h - 1 })
    end
end

function FN.drawSlidingModBar(win, btns, modList, activeMod, xStart, xEnd, y, opts)
    if not modList or #modList == 0 then return end
    local items = {}
    local actIdx = 1
    local totalW = 0
    for i, mid in ipairs(modList) do
        local lbl = opts.labelFn(mid)
        local w = utf8Width(lbl) + (opts.pad and 2 or 0)
        items[i] = { mid = mid, lbl = lbl, w = w }
        if mid == activeMod then actIdx = i end
        totalW = totalW + w + ((i > 1) and 1 or 0)
    end

    local availW = xEnd - xStart + 1
    if totalW <= availW then
        local cx = xStart
        for _, it in ipairs(items) do
            local isAct = (it.mid == activeMod)
            local txt = opts.pad and (" " .. it.lbl .. " ") or it.lbl
            drawButton(win, btns, opts.btnPrefix .. it.mid, cx, y, it.w, txt, opts.bgFn(it.mid, isAct), opts.fgFn(it.mid, isAct))
            cx = cx + it.w + 1
        end
        return
    end

    local rx = xEnd - 3
    local function calcEnd(sIdx)
        local cx = (sIdx > 1) and (xStart + 3) or xStart
        local lastI = sIdx - 1
        for i = sIdx, #items do
            if cx + items[i].w - 1 <= rx then
                cx = cx + items[i].w + 1
                lastI = i
            else
                break
            end
        end
        if lastI < sIdx then lastI = sIdx end
        return lastI
    end

    local startIdx = 1
    while startIdx < actIdx do
        local endI = calcEnd(startIdx)
        if actIdx <= endI then break end
        startIdx = startIdx + 1
    end

    local endIdx = calcEnd(startIdx)
    if startIdx > 1 then
        drawButton(win, btns, opts.prevId, xStart, y, 2, "\17", colors.blue, colors.white)
    end

    local cx = (startIdx > 1) and (xStart + 3) or xStart
    for i = startIdx, endIdx do
        local it = items[i]
        local isAct = (it.mid == activeMod)
        local drawW = math.min(it.w, math.max(2, rx - cx + 1))
        local txt = opts.pad and (" " .. it.lbl .. " ") or it.lbl
        drawButton(win, btns, opts.btnPrefix .. it.mid, cx, y, drawW, txt, opts.bgFn(it.mid, isAct), opts.fgFn(it.mid, isAct))
        cx = cx + drawW + 1
    end

    drawButton(win, btns, opts.nextId, xEnd - 1, y, 2, "\16", colors.blue, colors.white)
end

local function drawCardHeader(win, x, y, w, title, rightTxt, rightFg, accentCol)
    FN.fillRect(win, x, y, w, 1, colors.lightGray)
    win.setCursorPos(x, y)
    win.setBackgroundColor(colors.lightGray)
    win.setTextColor(accentCol or colors.lime)
    win.write("\149")
    drawText(win, x + 1, y, title, colors.white, colors.lightGray, w - 2)
    if rightTxt and #rightTxt > 0 then
        local rw = utf8Width(rightTxt)
        local tw = utf8Width(title)
        if rw < w - tw - 2 then
            drawText(win, x + w - rw - 1, y, rightTxt, rightFg or colors.brown, colors.lightGray)
        end
    end
end

local function formatDuration(sec)
    sec = math.max(0, math.floor(sec or 0))
    local m = math.floor(sec / 60)
    local s = sec % 60
    if m >= 60 then
        local hr = math.floor(m / 60)
        m = m % 60
        return string.format("%02d:%02d:%02d", hr, m, s)
    end
    return string.format("%02d:%02d", m, s)
end

-- [多层套娃原料总账（递归 BOM 展开 + 耗时估算）]
function FN.computeRecipeBOM(rec, targetItems)
    local qty = (targetItems and targetItems > 0) and targetItems or (CONFIG.DEFAULT_TARGET or 16)
    local rawItems = {}
    local rawOrder = {}
    local rawFluids = {}
    local fluidOrder = {}
    local subSteps = {}
    local stepMap = {}
    local estSec = 0

    local STATION_SEC = {
        press = 1.2, deploy = 1.0, spout = 1.4, mix = 2.2, compact = 2.2,
        wash = 3.5, smelt = 3.5, smoke = 3.5, haunt = 3.5,
        crush = 2.6, saw = 1.6, sequence = 4.5, craft = 3.5
    }

    local function addRawItem(id, n)
        if not rawItems[id] then
            rawItems[id] = 0
            table.insert(rawOrder, id)
        end
        rawItems[id] = rawItems[id] + n
    end

    local function addRawFluid(id, mb)
        if not rawFluids[id] then
            rawFluids[id] = 0
            table.insert(fluidOrder, id)
        end
        rawFluids[id] = rawFluids[id] + mb
    end

    local function expand(r, needItems, depth, visiting)
        if not r or depth > 6 then return end
        local batches = math.max(1, math.ceil(needItems / math.max(1, r.outCount or 1)))
        local batchLimit = (r.kind == "craft" or r.kind == "sequence") and 1 or (CONFIG.BATCH_SIZE or 16)
        local cycles = math.max(1, math.ceil(batches / batchLimit))
        estSec = estSec + cycles * (STATION_SEC[r.kind] or 2.0)

        if depth > 0 then
            if not stepMap[r.name] then
                stepMap[r.name] = { name = r.name, rec = r, qty = 0 }
                table.insert(subSteps, stepMap[r.name])
            end
            stepMap[r.name].qty = stepMap[r.name].qty + batches * (r.outCount or 1)
        end

        local nextVis = {}
        for k, v in pairs(visiting) do nextVis[k] = v end
        nextVis[r.output or r.name] = true

        local function consumeInput(itemId, count)
            if not itemId or itemId == "" or count <= 0 then return end
            local _, subRec = FN.findRecipeIdxByOutput(itemId)
            if subRec and not nextVis[itemId] and depth < 5 then
                expand(subRec, count, depth + 1, nextVis)
            else
                addRawItem(itemId, count)
            end
        end

        if r.kind == "sequence" then
            consumeInput(r.base, batches)
            local loops = r.loops or 1
            for _, st in ipairs(r.steps or {}) do
                if st.kind == "deploy" and st.held then
                    consumeInput(st.held, batches * loops)
                elseif st.kind == "spout" and st.fluid then
                    addRawFluid(st.fluid, (st.amount or 0) * batches * loops)
                end
            end
        else
            for _, inp in ipairs(r.inputs or {}) do
                consumeInput(inp[1], (inp[2] or 1) * batches)
            end
            for _, fl in ipairs(r.fluids or {}) do
                addRawFluid(fl[1], (fl[2] or 0) * batches)
            end
        end
    end

    expand(rec, qty, 0, {})

    local itemsOut = {}
    for _, id in ipairs(rawOrder) do
        local need = rawItems[id]
        local have = uiState.itemCounts[id] or 0
        table.insert(itemsOut, {
            id    = id,
            name  = FN.itemDisplayName(id),
            need  = need,
            have  = have,
            short = math.max(0, need - have)
        })
    end
    table.sort(itemsOut, function(a, b)
        if (a.short > 0) ~= (b.short > 0) then return a.short > 0 end
        return a.need > b.need
    end)

    local fluidHave = {}
    for _, f in ipairs(uiState.fluidList or {}) do fluidHave[f.id] = f.amount or 0 end
    local fluidsOut = {}
    for _, id in ipairs(fluidOrder) do
        local need = rawFluids[id]
        local have = fluidHave[id] or 0
        table.insert(fluidsOut, {
            id    = id,
            name  = FN.fluidDisplayName(id),
            need  = need,
            have  = have,
            short = math.max(0, need - have)
        })
    end

    return {
        qty     = qty,
        items   = itemsOut,
        fluids  = fluidsOut,
        steps   = subSteps,
        estSec  = math.max(1, math.floor(estSec + 0.5))
    }
end

-- [视图 1：主菜单渲染]
function FN.renderMenu(win, w, h, btns)
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    local isRemote = (role == "remote")
    local themeObj = THEMES[uiState.themeIdx]

    -- 1. Material You 极简悬浮顶栏（融入深色画布 + 柔和粉彩胶囊）
    FN.fillRect(win, 1, 1, w, 1, colors.black)
    drawText(win, 2, 1, ico("\7", "⚙"), colors.lime, colors.black)
    local titleTxt = isRemote and tr(" PAD", " 遥控")
        or (w >= 48 and tr(" PIXEL FACTORY", " 莫奈加工中心") or tr(" FACTORY", " 加工中心"))
    drawText(win, 3, 1, titleTxt, colors.white, colors.black)

    local scanLbl = isRemote and tr("Sync", "同步") or tr("Scan", "刷新")
    local scanW = 6
    drawButton(win, btns, "rescan", w - scanW, 1, scanW, scanLbl, colors.lightGray, colors.white)
    local curRight = w - scanW - 1

    if w >= 48 then
        local themeLabel = CONFIG.ENABLE_CN_UI and themeObj.cn or themeObj.name
        local themeW = math.max(6, utf8Width(themeLabel) + 2)
        drawButton(win, btns, "theme", curRight - themeW, 1, themeW, themeLabel, colors.blue, colors.yellow)
        curRight = curRight - themeW - 1
    end

    local cartCount = #uiState.cart
    local cartLbl = string.format("%s:%d", tr("Cart", "车"), cartCount)
    local cartW = math.max(6, utf8Width(cartLbl) + 2)
    drawButton(win, btns, "open_cart", curRight - cartW, 1, cartW, cartLbl,
        cartCount > 0 and colors.orange or colors.lightGray,
        cartCount > 0 and colors.black or colors.white)
    curRight = curRight - cartW - 1

    if not isRemote then
        local autoLbl = uiState.autoEnabled and (ico("", "◆") .. tr("Auto", "被动")) or tr("Auto", "被动")
        local autoW = math.max(6, utf8Width(autoLbl) + 2)
        drawButton(win, btns, "open_auto", curRight - autoW, 1, autoW, autoLbl,
            uiState.autoEnabled and colors.lime or colors.lightGray,
            uiState.autoEnabled and colors.black or colors.brown)
        curRight = curRight - autoW - 1

        local vltLbl = tr("Vault", "仓液")
        local vltW = math.max(6, utf8Width(vltLbl) + 2)
        if curRight - vltW > 14 then
            drawButton(win, btns, "open_vault", curRight - vltW, 1, vltW, vltLbl, colors.cyan, colors.black)
        end
    end

    -- 2. 分类筛选标签栏（第 2 行）
    FN.fillRect(win, 1, 2, w, 1, colors.black)
    local tabX = (w >= 34) and 2 or 1
    for _, cat in ipairs(CATEGORIES) do
        local isAct = (uiState.category == cat.id)
        local raw = CONFIG.ENABLE_CN_UI and cat.cn or ((w >= 40) and cat.label or cat.short)
        local lbl = (w >= 40) and (" " .. raw .. " ") or raw
        local lw = utf8Width(lbl)
        if tabX + lw - 1 <= w then
            drawButton(win, btns, "cat_" .. cat.id, tabX, 2, lw, lbl,
                isAct and colors.lime or colors.gray,
                isAct and colors.black or colors.brown)
            tabX = tabX + lw + 1
        end
    end

    local filtered = FN.getFilteredRecipes()
    local selPos = nil
    for pos, entry in ipairs(filtered) do
        if entry.idx == uiState.selectedIdx then
            selPos = pos
            break
        end
    end
    if not selPos and #filtered > 0 then
        uiState.selectedIdx = filtered[1].idx
    end

    local selRec = RECIPES[uiState.selectedIdx]
    local hasStorage = FN.getStorageCount() > 0
    local canStartSingle = selRec and (getMissingStation(selRec) == nil) and hasStorage
    local hasCartOrders = (cartCount > 0) and hasStorage
    local destIsChest = (uiState.outputDest == "chest" and FN.hasOutputChest())

    -- 3. 宽屏双栏工作台 (w >= 48)
    if w >= 48 and h >= 15 then
        local topY = 3
        local botY = h - 1
        local panelH = botY - topY
        local leftX = 2
        local leftW = math.floor((w - 3) * 0.54)
        local rightX = leftX + leftW + 1
        local rightW = w - rightX

        -- 左侧：配方目录卡片（带模糊搜索栏 + ★ 收藏置顶）
        FN.fillRect(win, leftX, topY, leftW, panelH, colors.gray)
        drawCardHeader(win, leftX, topY, leftW, tr(" RECIPES", " 配方目录"), string.format("%d", #filtered), colors.brown)
        local hidCnt = FN.countHiddenEntries()
        if not isRemote and hidCnt > 0 and leftW >= 26 then
            local uhLbl = tr("Unhide(" .. hidCnt .. ")", "恢复(" .. hidCnt .. ")")
            local uhW = utf8Width(uhLbl) + 1
            local cntW = #string.format("%d", #filtered) + 2
            drawButton(win, btns, "unhide_all", leftX + leftW - cntW - uhW - 1, topY, uhW, uhLbl, colors.lightGray, colors.orange)
        end

        local sbY = topY + 1
        local hasQ = (uiState.menuSearch ~= "")
        local craftBtnW = 0
        if not isRemote and leftW >= 24 then
            local cLbl = uiState.onlyCraftable and tr("Ready*", "仅可造*") or tr("Ready", "仅可造")
            craftBtnW = utf8Width(cLbl) + 2
            drawButton(win, btns, "toggle_craftable", leftX + leftW - craftBtnW - 1, sbY, craftBtnW, cLbl,
                uiState.onlyCraftable and colors.lime or colors.lightGray,
                uiState.onlyCraftable and colors.black or colors.white)
            craftBtnW = craftBtnW + 1
        end
        local sbW = math.max(8, (hasQ and (leftW - 5) or (leftW - 2)) - craftBtnW)
        local sbBg = uiState.menuSearching and colors.blue or colors.black
        local sbTxt = hasQ
            and (uiState.menuSearch .. (uiState.menuSearching and "_" or ""))
            or (uiState.menuSearching and tr("Type keyword..._", "输入中/英文关键词..._") or (ico("/ ", "⌕ ") .. tr("Search (/)", "点此或按 / 搜配方")))
        drawButton(win, btns, "m_focus_search", leftX + 1, sbY, sbW, sbTxt, sbBg,
            hasQ and colors.white or (uiState.menuSearching and colors.yellow or colors.brown))
        if hasQ then
            drawButton(win, btns, "m_clear_search", leftX + 1 + sbW + 1, sbY, 2, "X", colors.red, colors.white)
        end

        -- 模组归类与收藏筛选栏（最外层默认显示 ★收藏，可一键切「全部」或按模组归类）
        local modBarY = topY + 2
        local modList = FN.getRecipeMods()
        FN.drawSlidingModBar(win, btns, modList, uiState.recipeModFilter or "fav", leftX + 1, leftX + leftW - 2, modBarY, {
            btnPrefix = "rmod_",
            prevId    = "rmod_prev",
            nextId    = "rmod_cycle",
            pad       = true,
            labelFn   = function(mid) return FN.getRecipeModLabel(mid) end,
            bgFn      = function(mid, isAct) return isAct and ((mid == "fav") and colors.yellow or colors.lime) or colors.lightGray end,
            fgFn      = function(_, isAct) return isAct and colors.black or colors.white end,
        })

        local curModF = uiState.recipeModFilter or "fav"
        local showFolders = (curModF ~= "fav") and (not hasQ) and (uiState.recipeSubCat == nil)
        local listStartY = topY + 3
        local listRows = math.max(3, panelH - 4)

        if (not showFolders) and (curModF ~= "fav") and (not hasQ) and uiState.recipeSubCat then
            -- 二级菜单返回面包屑栏
            local backLbl = tr(" < Folders ", " < 返回分类 ")
            local backW = utf8Width(backLbl)
            FN.fillRect(win, leftX, listStartY, leftW, 1, colors.gray)
            drawButton(win, btns, "rsub_back", leftX + 1, listStartY, backW, backLbl, colors.lightGray, colors.white)
            local canHideMod = (not isRemote) and (curModF ~= "all") and (curModF ~= "minecraft")
            local hmW = 0
            if canHideMod and leftW >= 22 then
                local hmLbl = tr("HideMod", "屏蔽模组")
                hmW = utf8Width(hmLbl) + 1
                drawButton(win, btns, "hide_mod", leftX + leftW - hmW - 1, listStartY, hmW, hmLbl, colors.red, colors.white)
            end
            local modLbl = FN.getRecipeModLabel(curModF)
            local subLbl = FN.getSubCatLabel(uiState.recipeSubCat)
            drawText(win, leftX + 2 + backW, listStartY, modLbl .. " > " .. subLbl, colors.cyan, colors.gray, leftW - backW - hmW - 4)
            listStartY = listStartY + 1
            listRows = math.max(2, listRows - 1)
        elseif showFolders and (not isRemote) and (curModF ~= "all") and (curModF ~= "minecraft") and leftW >= 22 then
            FN.fillRect(win, leftX, listStartY, leftW, 1, colors.gray)
            local modLbl = FN.getRecipeModLabel(curModF)
            local hmLbl = tr("HideMod", "屏蔽此模组")
            local hmW = utf8Width(hmLbl) + 1
            drawText(win, leftX + 2, listStartY, modLbl, colors.cyan, colors.gray, leftW - hmW - 4)
            drawButton(win, btns, "hide_mod", leftX + leftW - hmW - 1, listStartY, hmW, hmLbl, colors.red, colors.white)
            listStartY = listStartY + 1
            listRows = math.max(2, listRows - 1)
        end

        local totalPages = 1
        if showFolders then
            local folders = FN.getRecipeSubFolders()
            totalPages = math.max(1, math.ceil(math.max(1, #folders) / listRows))
            local curPage = math.max(1, math.min(totalPages, uiState.page))
            local fStart = (curPage - 1) * listRows + 1
            local fEnd = math.min(#folders, fStart + listRows - 1)
            if #folders == 0 then
                drawText(win, leftX + 2, listStartY + 1, tr("No recipes in this mod", "当前模组无配方"), colors.brown, colors.gray, leftW - 4)
            else
                for fpos = fStart, fEnd do
                    local fd = folders[fpos]
                    local rowY = listStartY + (fpos - fStart)
                    local isAllDir = (fd.id == "__ALL__")
                    local rowBg = isAllDir and colors.lightGray or colors.gray
                    FN.fillRect(win, leftX, rowY, leftW, 1, rowBg)
                    drawText(win, leftX + 1, rowY, isAllDir and ico("*", "◆") or ico(">", "▸"),
                        isAllDir and colors.lime or colors.yellow, rowBg)
                    local cntStr = string.format("(%d)", fd.count)
                    drawText(win, leftX + 3, rowY, FN.getSubCatLabel(fd.id),
                        isAllDir and colors.lime or colors.white, rowBg, leftW - #cntStr - 5)
                    drawText(win, leftX + leftW - #cntStr - 1, rowY, cntStr, colors.cyan, rowBg)
                    table.insert(btns, { id = "rsub_" .. fd.id, x1 = leftX, y1 = rowY, x2 = leftX + leftW - 1, y2 = rowY })
                end
            end
        elseif #filtered == 0 then
            if curModF == "fav" and not hasQ then
                drawText(win, leftX + 2, listStartY + 1, tr("No favorite recipes yet", "暂无收藏配方（点右侧 ★ 即可收藏）"), colors.brown, colors.gray, leftW - 4)
                local browseLbl = tr(" Browse All Recipes ", " 浏览全部 / 按模组选配方 ")
                local bw = math.min(leftW - 4, utf8Width(browseLbl))
                drawButton(win, btns, "rmod_all", leftX + 2, listStartY + 3, bw, browseLbl, colors.blue, colors.white)
            else
                drawText(win, leftX + 2, listStartY + 1, hasQ and tr("No match", "未找到匹配配方") or tr("No recipes", "当前分类无配方"), colors.brown, colors.gray, leftW - 4)
            end
        else
            totalPages = math.max(1, math.ceil(math.max(1, #filtered) / listRows))
            local curPage = math.max(1, math.min(totalPages, uiState.page))
            local startPos = (curPage - 1) * listRows + 1
            local endPos = math.min(#filtered, startPos + listRows - 1)
            for pos = startPos, endPos do
                local entry = filtered[pos]
                local rec = entry.rec
                local rowY = listStartY + (pos - startPos)
                local missing = getMissingStation(rec)
                local isSel = (entry.idx == uiState.selectedIdx)
                local isFav = (uiState.favRecipes[rec.name] == true)
                local inCartQty = FN.getCartQtyForRecipe(entry.idx)
                local rowBg = isSel and colors.blue or colors.gray
                local meta = KIND_META[rec.kind] or { tag = "???", bg = colors.lightGray, fg = colors.white }

                FN.fillRect(win, leftX, rowY, leftW, 1, rowBg)
                if isSel then drawText(win, leftX, rowY, "\149", colors.orange, rowBg) end
                drawText(win, leftX + 1, rowY, meta.tag, meta.fg, meta.bg)

                local rightTag = (inCartQty > 0) and ("+" .. tostring(inCartQty)) or ""
                local nameX = leftX + 5
                local nameMaxW = leftW - 7 - (#rightTag > 0 and (#rightTag + 1) or 0)
                if isFav then
                    drawText(win, nameX, rowY, ico("*", "★"), colors.yellow, rowBg)
                    nameX = nameX + utf8Width(ico("*", "★"))
                    nameMaxW = nameMaxW - utf8Width(ico("*", "★"))
                end
                local nameFg = missing and colors.pink or (isSel and colors.yellow or colors.white)
                drawText(win, nameX, rowY, recLabel(rec), nameFg, rowBg, nameMaxW)

                if #rightTag > 0 then
                    drawText(win, leftX + leftW - #rightTag - 2, rowY, rightTag, colors.orange, rowBg)
                end
                drawText(win, leftX + leftW - 2, rowY, missing and "!" or "\7",
                    missing and colors.red or colors.lime, rowBg)

                table.insert(btns, { id = "sel_" .. entry.idx, x1 = leftX, y1 = rowY, x2 = leftX + leftW - 1, y2 = rowY })
            end
        end

        local navY = topY + panelH - 1
        FN.fillRect(win, leftX, navY, leftW, 1, colors.lightGray)
        local dispPage = math.max(1, math.min(totalPages, uiState.page))
        drawButton(win, btns, "prev_page", leftX, navY, 5, "\17",
            dispPage > 1 and colors.blue or colors.gray,
            dispPage > 1 and colors.white or colors.brown)
        btns[#btns].maxPage = totalPages
        local pageStr = string.format("%d/%d", dispPage, totalPages)
        drawText(win, leftX + math.floor((leftW - #pageStr) / 2), navY, pageStr, colors.white, colors.lightGray)
        drawButton(win, btns, "next_page", leftX + leftW - 5, navY, 5, "\16",
            dispPage < totalPages and colors.blue or colors.gray,
            dispPage < totalPages and colors.white or colors.brown)
        btns[#btns].maxPage = totalPages

        -- 右侧：详情 + 控制卡片
        local ctrlH = 6
        local detailH = math.max(5, panelH - ctrlH - 1)
        local ctrlY = topY + detailH + 1

        FN.fillRect(win, rightX, topY, rightW, detailH, colors.gray)
        drawCardHeader(win, rightX, topY, rightW, tr(" INSPECTOR", " 配方详情"), nil)

        if selRec then
            local isFavSel = (uiState.favRecipes[selRec.name] == true)
            local favLbl = isFavSel and (ico("*", "★") .. tr("Pin", "已置顶")) or (ico("+", "☆") .. tr("Pin", "置顶"))
            local favW = math.max(5, utf8Width(favLbl) + 1)
            drawButton(win, btns, "toggle_fav", rightX + rightW - favW, topY, favW, favLbl,
                isFavSel and colors.yellow or colors.lightGray,
                isFavSel and colors.black or colors.white)
            if not isRemote and rightW >= 24 then
                local bomLbl = tr("BOM", "总账")
                local bomW = math.max(4, utf8Width(bomLbl) + 1)
                local bomX = rightX + rightW - favW - bomW - 1
                drawButton(win, btns, "open_bom", bomX, topY, bomW, bomLbl, colors.blue, colors.cyan)
                if rightW >= 24 then
                    local hdLbl = tr("Hide", "屏蔽")
                    local hdW = math.max(4, utf8Width(hdLbl) + 1)
                    drawButton(win, btns, "hide_rec", bomX - hdW - 1, topY, hdW, hdLbl, colors.lightGray, colors.pink)
                end
            end

            local meta = KIND_META[selRec.kind] or { tag = "???", label = selRec.kind, cn = selRec.kind, bg = colors.lightGray, fg = colors.white }
            local missing = getMissingStation(selRec)

            drawText(win, rightX + 1, topY + 1, recLabel(selRec), colors.yellow, colors.gray, rightW - 2)
            drawText(win, rightX + 1, topY + 2, CONFIG.ENABLE_CN_UI and meta.cn or meta.label, colors.brown, colors.gray, rightW - 8)
            local stBadge = missing and tr("MISS", "缺机") or tr("READY", "就绪")
            local stW = utf8Width(stBadge)
            drawText(win, rightX + rightW - stW - 1, topY + 2, stBadge,
                missing and colors.white or colors.black,
                missing and colors.red or colors.lime)

            local curStock = 0
            if detailH >= 4 and not isRemote then
                curStock = FN.getSelectedStockCached(selRec, false)
                drawText(win, rightX + 1, topY + 3, tr("Stock:", "库存:") .. tostring(curStock), colors.cyan, colors.gray, rightW - 7)
                local outTxt = "x" .. tostring(selRec.outCount or 1)
                drawText(win, rightX + rightW - #outTxt - 1, topY + 3, outTxt, colors.brown, colors.gray)
            end

            local curY = topY + 4
            local maxY = topY + detailH - 1
            -- 底部预留 2 行给「递归缺料树预检」
            local preflightLines = (not isRemote and detailH >= 9) and 2 or 0
            local ingMaxY = maxY - preflightLines

            if curY <= ingMaxY then
                drawText(win, rightX + 1, curY, string.rep("\140", rightW - 2), colors.lightGray, colors.gray)
                curY = curY + 1
            end

            if not isRemote then
                uiState.jumpIngs = {}
                uiState.jumpMiss = nil
                if selRec.kind == "sequence" then
                    if curY <= ingMaxY then
                        local hasBaseRec = (selRec.base and RECIPE_BY_OUTPUT[selRec.base] ~= nil)
                        drawText(win, rightX + 1, curY, tr("Base: ", "底板:") .. FN.itemDisplayName(selRec.base), colors.white, colors.gray, rightW - (hasBaseRec and 4 or 2))
                        if hasBaseRec then
                            drawText(win, rightX + rightW - 2, curY, ico(">", "▶"), colors.cyan, colors.gray)
                            table.insert(uiState.jumpIngs, { id = selRec.base, qty = nil, isFluid = false })
                            table.insert(btns, { id = "jump_ing_" .. #uiState.jumpIngs, x1 = rightX + 1, y1 = curY, x2 = rightX + rightW - 2, y2 = curY })
                        end
                        curY = curY + 1
                    end
                    if curY <= ingMaxY then
                        drawText(win, rightX + 1, curY, string.format("%s:%d (%d)", tr("Loops", "循环"), selRec.loops or 1, #(selRec.steps or {})), colors.purple, colors.gray, rightW - 2)
                        curY = curY + 1
                    end
                else
                    if selRec.inputs then
                        for _, inp in ipairs(selRec.inputs) do
                            if curY > ingMaxY then break end
                            local hasSubRec = (RECIPE_BY_OUTPUT[inp[1]] ~= nil)
                            drawText(win, rightX + 1, curY, string.format("%dx %s", inp[2], FN.itemDisplayName(inp[1])), colors.white, colors.gray, rightW - (hasSubRec and 4 or 2))
                            if hasSubRec then
                                drawText(win, rightX + rightW - 2, curY, ico(">", "▶"), colors.cyan, colors.gray)
                                table.insert(uiState.jumpIngs, { id = inp[1], qty = nil, isFluid = false })
                                table.insert(btns, { id = "jump_ing_" .. #uiState.jumpIngs, x1 = rightX + 1, y1 = curY, x2 = rightX + rightW - 2, y2 = curY })
                            end
                            curY = curY + 1
                        end
                    end
                    if selRec.fluids then
                        for _, fl in ipairs(selRec.fluids) do
                            if curY > ingMaxY then break end
                            drawText(win, rightX + 1, curY, string.format("%dmB %s", fl[2], FN.fluidDisplayName(fl[1])), colors.cyan, colors.gray, rightW - 2)
                            curY = curY + 1
                        end
                    end
                    if selRec.heat and curY <= ingMaxY then
                        drawText(win, rightX + 1, curY, tr("Heat: ", "加热:") .. tostring(selRec.heat), colors.orange, colors.gray, rightW - 2)
                        curY = curY + 1
                    end
                end

                -- 渲染底部「递归缺料树」预检（零外设延迟，纯内存计算）
                if preflightLines == 2 and diagnoseRecipeCached then
                    local wantItems = uiState.targetStock
                    if wantItems == 0 then
                        wantItems = selRec.outCount or 1
                    elseif not destIsChest then
                        wantItems = math.max(selRec.outCount or 1, wantItems - curStock)
                    end
                    local diag = diagnoseRecipeCached(selRec, wantItems, false)
                    local line1Y = maxY - 1
                    local line2Y = maxY
                    if missing then
                        drawText(win, rightX + 1, line1Y, tr("Station missing: ", "缺少工位: ") .. missing, colors.pink, colors.gray, rightW - 2)
                    elseif diag.ok then
                        drawText(win, rightX + 1, line1Y,
                            string.format("%s %s x%d", ico("+", "✓"), tr("OK · Max", "原料充足·最多可产"), diag.maxItems),
                            colors.lime, colors.gray, rightW - 2)
                        if diag.subText ~= "" then
                            drawText(win, rightX + 1, line2Y, tr("Auto:", "自动预制:") .. diag.subText, colors.cyan, colors.gray, rightW - 2)
                        else
                            drawText(win, rightX + 1, line2Y, tr("Ready to craft", "底层原料齐备，可直接开产"), colors.brown, colors.gray, rightW - 2)
                        end
                    else
                        local col1 = (diag.maxItems > 0) and colors.orange or colors.red
                        drawText(win, rightX + 1, line1Y,
                            string.format("%s %s x%d/%d", ico("!", "✕"), tr("Short · Max", "缺料·最多可产"), diag.maxItems, diag.wantItems),
                            col1, colors.gray, rightW - 2)
                        local jumpTag, jumpCol = "", colors.cyan
                        if diag.missFirstId then
                            uiState.jumpMiss = { id = diag.missFirstId, qty = diag.missFirstQty, isFluid = diag.missIsFluid }
                            if diag.missIsFluid then
                                jumpTag = ico(">", "▶") .. tr("FLD", "流体")
                                jumpCol = colors.cyan
                            elseif RECIPE_BY_OUTPUT[diag.missFirstId] then
                                jumpTag = ico(">", "▶") .. tr("GO", "去造")
                                jumpCol = colors.lime
                            else
                                jumpTag = ico(">", "▶") .. tr("VLT", "查仓")
                                jumpCol = colors.yellow
                            end
                        end
                        local tagW = (jumpTag ~= "") and (utf8Width(jumpTag) + 1) or 0
                        drawText(win, rightX + 1, line2Y,
                            tr("Miss:", "缺:") .. (diag.missText ~= "" and diag.missText or "?"),
                            colors.pink, colors.gray, math.max(6, rightW - 2 - tagW))
                        if jumpTag ~= "" then
                            drawText(win, rightX + rightW - utf8Width(jumpTag) - 1, line2Y, jumpTag, jumpCol, colors.gray)
                            table.insert(btns, { id = "jump_miss", x1 = rightX + 1, y1 = line2Y, x2 = rightX + rightW - 2, y2 = line2Y })
                        end
                    end
                elseif missing and curY <= maxY then
                    drawText(win, rightX + 1, maxY, tr("Need: ", "缺工位:") .. missing, colors.pink, colors.gray, rightW - 2)
                end
            end
        end

        -- 右下：数量 + 出货去向 + 加购物车/一键启动
        FN.fillRect(win, rightX, ctrlY, rightW, ctrlH, colors.gray)
        local tgtStr = uiState.targetStock == 0 and tr("INF", "无限") or tostring(uiState.targetStock)
        drawCardHeader(win, rightX, ctrlY, rightW, tr(" QTY / OUT", " 数量/出货"), tgtStr,
            uiState.targetStock == 0 and colors.magenta or colors.yellow)

        local innerW = rightW - 2
        local bx = rightX + 1

        local bRow1 = ctrlY + 1
        local bw1 = math.max(3, math.floor((innerW - 3) / 4))
        drawButton(win, btns, "t_m16", bx,                 bRow1, bw1, "-16", colors.lightGray, colors.pink)
        drawButton(win, btns, "t_m1",  bx + bw1 + 1,       bRow1, bw1, "-1",  colors.lightGray, colors.orange)
        drawButton(win, btns, "t_p1",  bx + (bw1 + 1) * 2, bRow1, bw1, "+1",  colors.lightGray, colors.lime)
        drawButton(win, btns, "t_p16", bx + (bw1 + 1) * 3, bRow1, math.max(3, innerW - (bw1 + 1) * 3), "+16", colors.lightGray, colors.yellow)

        local bRow2 = ctrlY + 2
        local bw2 = math.max(4, math.floor((innerW - 2) / 3))
        drawButton(win, btns, "t_set16", bx,                 bRow2, bw2, "16",  colors.lightGray, colors.white)
        drawButton(win, btns, "t_set64", bx + bw2 + 1,       bRow2, bw2, "64",  colors.lightGray, colors.white)
        drawButton(win, btns, "t_inf",   bx + (bw2 + 1) * 2, bRow2, math.max(4, innerW - (bw2 + 1) * 2), tr("Inf", "无限"), colors.blue, colors.yellow)

        local bRow3 = ctrlY + 4
        local destLbl = destIsChest and tr("Out: CHEST", "出货: 指定箱")
            or tr("Out: STORAGE", "出货: 主仓库")
        drawButton(win, btns, "toggle_dest", bx, bRow3, innerW, destLbl,
            destIsChest and colors.orange or colors.cyan, colors.black)

        local startY = ctrlY + ctrlH - 1
        local addW = math.floor((rightW - 1) * 0.44)
        local goW = rightW - addW - 1
        drawButton(win, btns, "add_cart", rightX, startY, addW, tr("+Cart", "+加购"),
            canStartSingle and colors.blue or colors.lightGray,
            canStartSingle and colors.yellow or colors.brown)

        local playIco = ico("\16", "▶")
        if hasCartOrders then
            drawButton(win, btns, "start_cart", rightX + addW + 1, startY, goW,
                string.format("%s %s(%d)", playIco, tr("CART", "队列"), cartCount), colors.lime, colors.black)
        else
            local startLabel = canStartSingle and (playIco .. " " .. tr("START", "开始"))
                or (not hasStorage and tr("NO VLT", "无仓库") or tr("NO STN", "缺工位"))
            drawButton(win, btns, "start", rightX + addW + 1, startY, goW, startLabel,
                canStartSingle and colors.lime or colors.red, canStartSingle and colors.black or colors.white)
        end
    else
        -- 窄屏紧凑布局
        local listTop = 3
        local modBarY = listTop
        local modList = FN.getRecipeMods()
        FN.fillRect(win, 1, modBarY, w, 1, colors.black)
        FN.drawSlidingModBar(win, btns, modList, uiState.recipeModFilter or "fav", 1, w - 1, modBarY, {
            btnPrefix = "rmod_",
            prevId    = "rmod_prev",
            nextId    = "rmod_cycle",
            pad       = false,
            labelFn   = function(mid) return FN.getRecipeModLabel(mid) end,
            bgFn      = function(mid, isAct) return isAct and ((mid == "fav") and colors.yellow or colors.lime) or colors.gray end,
            fgFn      = function(_, isAct) return isAct and colors.black or colors.white end,
        })

        listTop = listTop + 1
        local listRows = math.max(3, h - 9)
        local totalPages = math.max(1, math.ceil(math.max(1, #filtered) / listRows))
        local dispPage = math.max(1, math.min(totalPages, uiState.page))

        FN.fillRect(win, 1, listTop, w, listRows, colors.gray)
        if #filtered == 0 and (uiState.recipeModFilter or "fav") == "fav" then
            drawText(win, 2, listTop, tr("No favorites yet", "暂无收藏配方"), colors.brown, colors.gray, w - 2)
            drawButton(win, btns, "rmod_all", 2, listTop + 1, math.min(w - 2, 16), tr(" Browse All ", " 浏览全部配方 "), colors.blue, colors.white)
        end
        local startPos = (dispPage - 1) * listRows + 1
        local endPos = math.min(#filtered, startPos + listRows - 1)
        for pos = startPos, endPos do
            local entry = filtered[pos]
            local rec = entry.rec
            local rowY = listTop + (pos - startPos)
            local missing = getMissingStation(rec)
            local isSel = (entry.idx == uiState.selectedIdx)
            local rowBg = isSel and colors.blue or colors.gray
            local meta = KIND_META[rec.kind] or { tag = "???", bg = colors.lightGray, fg = colors.white }

            FN.fillRect(win, 1, rowY, w, 1, rowBg)
            if isSel then drawText(win, 1, rowY, "\149", colors.orange, rowBg) end
            drawText(win, 2, rowY, meta.tag, meta.fg, meta.bg)
            drawText(win, 6, rowY, recLabel(rec), missing and colors.pink or (isSel and colors.yellow or colors.white), rowBg, w - 7)
            drawText(win, w, rowY, missing and "!" or "\7", missing and colors.red or colors.lime, rowBg)
            table.insert(btns, { id = "sel_" .. entry.idx, x1 = 1, y1 = rowY, x2 = w, y2 = rowY })
        end

        local navY = h - 4
        FN.fillRect(win, 1, navY, w, 1, colors.lightGray)
        drawButton(win, btns, "prev_page", 1, navY, 4, "\17", colors.blue, colors.white)
        btns[#btns].maxPage = totalPages
        local pStr = string.format("%d/%d", dispPage, totalPages)
        drawText(win, math.floor((w - #pStr) / 2) + 1, navY, pStr, colors.white, colors.lightGray)
        drawButton(win, btns, "next_page", w - 3, navY, 4, "\16", colors.blue, colors.white)
        btns[#btns].maxPage = totalPages

        local tgtY = h - 3
        local tgtStr = uiState.targetStock == 0 and tr("Inf", "无限") or tostring(uiState.targetStock)
        drawText(win, 1, tgtY, "Q:" .. tgtStr, colors.yellow, colors.black)
        local bx = math.max(7, w - 19)
        drawButton(win, btns, "t_m16", bx,      tgtY, 4, "-16", colors.red,    colors.white)
        drawButton(win, btns, "t_m1",  bx + 5,  tgtY, 3, "-1",  colors.orange, colors.black)
        drawButton(win, btns, "t_p1",  bx + 9,  tgtY, 3, "+1",  colors.lime,   colors.black)
        drawButton(win, btns, "t_p16", bx + 13, tgtY, 4, "+16", colors.green,  colors.white)
        drawButton(win, btns, "t_inf", bx + 18, tgtY, 2, "I",   colors.purple, colors.white)

        local destY = h - 2
        drawButton(win, btns, "toggle_dest", 1, destY, w,
            destIsChest and tr("Out: DESIGNATED CHEST", "出货: 指定出货箱") or tr("Out: MAIN STORAGE", "出货: 主仓库"),
            destIsChest and colors.orange or colors.cyan, colors.black)

        local actY = h
        local addW = math.floor(w * 0.40)
        drawButton(win, btns, "add_cart", 1, actY, addW, tr("+Cart", "+加购"), colors.purple, colors.white)
        if hasCartOrders then
            drawButton(win, btns, "start_cart", addW + 2, actY, w - addW - 1,
                string.format("\16 %s(%d)", tr("CART", "队列"), cartCount), colors.green, colors.white)
        else
            drawButton(win, btns, "start", addW + 2, actY, w - addW - 1,
                canStartSingle and tr("\16 START", "\16 生产") or tr("MISS", "缺机"),
                canStartSingle and colors.green or colors.red, colors.white)
        end
        return
    end

    -- 4. 底部状态栏
    FN.fillRect(win, 1, h, w, 1, colors.gray)
    if uiState.toast ~= "" and os.clock() < uiState.toastUntil then
        drawText(win, 2, h, "\7 " .. uiState.toast, colors.lime, colors.gray, w - 3)
    else
        local logLbl = tr("Log", "日志")
        local logW = math.max(4, utf8Width(logLbl) + 2)
        drawButton(win, btns, "open_history", w - logW + 1, h, logW, logLbl, colors.lightGray, colors.yellow)

        local hintAuto = tr("P:Auto", "P:被动")
        local hintCart = tr("C:Cart", "C:车")
        local hintTotalW = utf8Width(hintAuto) + 1 + utf8Width(hintCart) + 1
        local rightLimit = w - logW
        if w - logW - hintTotalW > 16 then
            local hx1 = w - logW - hintTotalW
            local aw = utf8Width(hintAuto)
            local hx2 = hx1 + aw + 1
            local cw = utf8Width(hintCart)
            drawText(win, hx1, h, hintAuto, colors.lightGray, colors.gray)
            drawText(win, hx2, h, hintCart, colors.lightGray, colors.gray)
            -- 隐藏快捷跳转热区：点 P:被动 / C:车 直接进入对应页面
            table.insert(btns, { id = "open_auto", x1 = hx1, y1 = h, x2 = hx1 + aw - 1, y2 = h })
            table.insert(btns, { id = "open_cart", x1 = hx2, y1 = h, x2 = hx2 + cw - 1, y2 = h })
            rightLimit = hx1 - 1
        end

        local curX = 2
        local vltTxt = string.format("%s:%d", tr("Vlt", "仓"), FN.getStorageCount())
        local vltW = utf8Width(vltTxt)
        if curX + vltW <= rightLimit then
            drawText(win, curX, h, vltTxt, colors.brown, colors.gray)
            table.insert(btns, { id = "open_vault", x1 = curX, y1 = h, x2 = curX + vltW - 1, y2 = h })
            curX = curX + vltW + 1
        end
        local tnkTxt = string.format("%s:%d", tr("Tnk", "罐"), FN.getTankCount())
        local tnkW = utf8Width(tnkTxt)
        if curX + tnkW <= rightLimit then
            drawText(win, curX, h, tnkTxt, colors.brown, colors.gray)
            table.insert(btns, { id = "open_vault_fld", x1 = curX, y1 = h, x2 = curX + tnkW - 1, y2 = h })
            curX = curX + tnkW + 1
        end
        if uiState.autoEnabled then
            local autoTxt = string.format("%s:%d", tr("Auto", "被动"), #uiState.autoRules)
            local autoW = utf8Width(autoTxt)
            if curX + autoW <= rightLimit then
                drawText(win, curX, h, autoTxt, colors.brown, colors.gray)
                table.insert(btns, { id = "open_auto", x1 = curX, y1 = h, x2 = curX + autoW - 1, y2 = h })
                curX = curX + autoW + 1
            end
        end
        if wirelessModem then
            if curX + 2 <= rightLimit then
                drawText(win, curX, h, "WL", colors.brown, colors.gray)
                curX = curX + 3
            end
        end
        local kin = uiState.kinetic
        if kin and kin.hasAny then
            local kParts = {}
            local kCol = colors.lime
            if #(kin.stressList or {}) > 0 then
                if kin.over then
                    table.insert(kParts, tr("SU:OVER!", "应力:过载!"))
                    kCol = colors.red
                else
                    table.insert(kParts, string.format("SU:%d%%", kin.maxPct or 0))
                    if (kin.maxPct or 0) >= 85 then kCol = colors.red
                    elseif (kin.maxPct or 0) >= 70 then kCol = colors.orange end
                end
            end
            local showRpm = (kin.mainRaw ~= nil) and kin.mainRaw or kin.mainRpm
            if showRpm ~= nil then
                local rStr = (showRpm == math.floor(showRpm)) and tostring(math.floor(showRpm)) or string.format("%.1f", showRpm)
                table.insert(kParts, rStr .. "RPM")
                if showRpm < 0 and kCol == colors.lime then kCol = colors.orange end
            end
            local kTxt = table.concat(kParts, " ")
            local kW = utf8Width(kTxt)
            if kW > 0 and curX + kW <= rightLimit then
                drawText(win, curX, h, kTxt, kCol, colors.gray)
                -- 隐藏快捷跳转热区：点 SU / RPM 一键直达「动力调速」页
                table.insert(btns, { id = "open_vault_kin", x1 = curX, y1 = h, x2 = curX + kW - 1, y2 = h })
                curX = curX + kW + 1
            end
        end
        local _, lowAlerts = FN.getStockAlertLists()
        if #lowAlerts > 0 then
            local aTxt = string.format("!%s:%d", tr("Low", "缺矿"), #lowAlerts)
            local aW = utf8Width(aTxt)
            if curX + aW <= rightLimit then
                drawText(win, curX, h, aTxt, colors.orange, colors.gray)
                table.insert(btns, { id = "open_vault_alrt", x1 = curX, y1 = h, x2 = curX + aW - 1, y2 = h })
            end
        end
    end
end

-- [视图 2：购物车 / 多单队列页面]
function FN.renderCart(win, w, h, btns)
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    local orders, totalPcs = FN.getCartTotals()
    local destIsChest = (uiState.outputDest == "chest" and FN.hasOutputChest())

    FN.fillRect(win, 1, 1, w, 1, colors.purple)
    drawText(win, 2, 1, string.format("\7 %s (%d)", tr("CART", "购物车"), orders), colors.white, colors.purple, w - 14)
    drawButton(win, btns, "cart_clear", w - 11, 1, 5, tr("Clr", "清空"), colors.red,  colors.white)
    drawButton(win, btns, "close_cart", w - 5,  1, 5, tr("Back", "返回"), colors.blue, colors.white)

    local padX = (w >= 40) and 2 or 1
    local cardW = w - (padX - 1) * 2

    local listTop = 3
    local listH = math.max(5, h - 6)
    FN.fillRect(win, padX, listTop, cardW, listH, colors.gray)
    drawCardHeader(win, padX, listTop, cardW, tr(" QUEUE", " 待产队列"), string.format("%d", totalPcs), colors.yellow, colors.purple)

    local listRows = math.max(2, listH - 2)
    local totalPages = math.max(1, math.ceil(math.max(1, orders) / listRows))
    if uiState.cartPage > totalPages then uiState.cartPage = totalPages end
    if uiState.cartPage < 1 then uiState.cartPage = 1 end

    if orders == 0 then
        drawText(win, padX + 2, listTop + 2, tr("Cart is empty.", "购物车为空，请在主菜单点 +加购"), colors.brown, colors.gray, cardW - 4)
    else
        local sIdx = (uiState.cartPage - 1) * listRows + 1
        local eIdx = math.min(orders, sIdx + listRows - 1)
        for i = sIdx, eIdx do
            local entry = uiState.cart[i]
            local rec = RECIPES[entry.recIdx]
            local rowY = listTop + 1 + (i - sIdx)
            local meta = rec and KIND_META[rec.kind] or { tag = "???", bg = colors.lightGray, fg = colors.white }
            local rowBg = ((i % 2) == 0) and colors.gray or colors.black

            FN.fillRect(win, padX, rowY, cardW, 1, rowBg)
            if cardW >= 34 then drawText(win, padX + 1, rowY, meta.tag, meta.fg, meta.bg) end
            local nameX = (cardW >= 34) and (padX + 5) or (padX + 1)

            local ctrlRight = padX + cardW - 1
            local delW = (cardW >= 34) and 3 or 1
            local pmW  = (cardW >= 34) and 3 or 1
            local delX = ctrlRight - delW + 1
            local plusX = delX - pmW - 1
            local qtyStr = string.format("x%d", entry.qty)
            local qtyX = plusX - #qtyStr - 1
            local minusX = qtyX - pmW - 1

            drawText(win, nameX, rowY, rec and recLabel(rec) or "?", colors.white, rowBg, math.max(3, minusX - nameX - 1))
            drawButton(win, btns, "c_sub_" .. i, minusX, rowY, pmW,  "-", colors.orange, colors.black)
            drawText(win, qtyX, rowY, qtyStr, colors.yellow, rowBg)
            drawButton(win, btns, "c_add_" .. i, plusX,  rowY, pmW,  "+", colors.lime,   colors.black)
            drawButton(win, btns, "c_del_" .. i, delX,   rowY, delW, "X", colors.red,    colors.white)
        end
    end

    local navY = listTop + listH - 1
    FN.fillRect(win, padX, navY, cardW, 1, colors.lightGray)
    drawButton(win, btns, "c_prev", padX, navY, 4, "\17", uiState.cartPage > 1 and colors.blue or colors.gray, colors.white)
    local pStr = string.format("%d/%d", uiState.cartPage, totalPages)
    drawText(win, padX + math.floor((cardW - #pStr) / 2), navY, pStr, colors.white, colors.lightGray)
    drawButton(win, btns, "c_next", padX + cardW - 4, navY, 4, "\16", uiState.cartPage < totalPages and colors.blue or colors.gray, colors.white)

    local destY = h - 2
    local halfW = math.floor((cardW - 1) / 2)
    drawButton(win, btns, "dest_storage", padX, destY, halfW,
        (not destIsChest and "\7 " or "") .. tr("STORAGE", "主仓库"),
        not destIsChest and colors.cyan or colors.gray,
        not destIsChest and colors.black or colors.brown)
    local chestLbl = FN.hasOutputChest()
        and ((destIsChest and "\7 " or "") .. tr("CHEST", "指定出货箱"))
        or tr("CHEST(No)", "出货箱(未设)")
    drawButton(win, btns, "dest_chest", padX + halfW + 1, destY, cardW - halfW - 1,
        chestLbl,
        destIsChest and colors.orange or colors.gray,
        destIsChest and colors.black or colors.brown)

    local canRunCart = (orders > 0) and (FN.getStorageCount() > 0)
    local startLbl = canRunCart
        and string.format("\16 %s (%d -> %s)", tr("CRAFT ALL", "批量生产"), orders, getActiveDestLabel())
        or tr("CART EMPTY", "购物车为空")
    drawButton(win, btns, "start_cart", padX, h, cardW, startLbl,
        canRunCart and colors.green or colors.lightGray,
        canRunCart and colors.white or colors.brown)
end

-- [视图 3：被动自动补货面板（仓库少于阈值自动生产）]
function FN.renderAuto(win, w, h, btns)
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    local hdrBg = uiState.autoEnabled and colors.green or colors.blue
    FN.fillRect(win, 1, 1, w, 1, hdrBg)
    drawText(win, 2, 1, "\7 " .. tr("PASSIVE AUTO-STOCK", "被动自动补货面板"), colors.white, hdrBg, w - 16)

    drawButton(win, btns, "auto_master", w - 12, 1, 6,
        uiState.autoEnabled and tr("ON", "已开") or tr("OFF", "已关"),
        uiState.autoEnabled and colors.lime or colors.red,
        uiState.autoEnabled and colors.black or colors.white)
    drawButton(win, btns, "close_auto", w - 5, 1, 5, tr("Back", "返回"), colors.lightGray, colors.white)

    local padX = (w >= 40) and 2 or 1
    local cardW = w - (padX - 1) * 2

    local listTop = 3
    local listH = math.max(5, h - 6)
    FN.fillRect(win, padX, listTop, cardW, listH, colors.gray)
    drawCardHeader(win, padX, listTop, cardW,
        tr(" MONITORED RULES", " 自动补货阈值列表"),
        string.format("%ds", CONFIG.AUTO_CHECK_INTERVAL or 5), colors.cyan, colors.lime)

    local listRows = math.max(2, listH - 2)
    local ruleCnt = #uiState.autoRules
    local totalPages = math.max(1, math.ceil(math.max(1, ruleCnt) / listRows))
    if uiState.autoPage > totalPages then uiState.autoPage = totalPages end
    if uiState.autoPage < 1 then uiState.autoPage = 1 end

    if ruleCnt == 0 then
        drawText(win, padX + 2, listTop + 2, tr("No passive rules yet.", "暂无被动补货规则"), colors.brown, colors.gray, cardW - 4)
        drawText(win, padX + 2, listTop + 3, tr("Tap button below to add selected item.", "点击下方按钮即可添加当前选中配方"), colors.lightGray, colors.gray, cardW - 4)
    else
        local sIdx = (uiState.autoPage - 1) * listRows + 1
        local eIdx = math.min(ruleCnt, sIdx + listRows - 1)
        for i = sIdx, eIdx do
            local rule = uiState.autoRules[i]
            local rec = RECIPE_BY_NAME[rule.recipeName]
            local rowY = listTop + 1 + (i - sIdx)
            local rowBg = ((i % 2) == 0) and colors.gray or colors.black
            FN.fillRect(win, padX, rowY, cardW, 1, rowBg)

            -- 单条开关
            drawButton(win, btns, "a_tog_" .. i, padX + 1, rowY, 3,
                rule.enabled and "ON" or "--",
                rule.enabled and colors.lime or colors.lightGray,
                rule.enabled and colors.black or colors.brown)

            local curStk = rec and FN.getCachedStock(rec.output) or 0
            local low = curStk < rule.minStock
            local stkStr = string.format("%d/%d", curStk, rule.minStock)

            local ctrlRight = padX + cardW - 1
            local delW = (cardW >= 38) and 3 or 1
            local pmW  = (cardW >= 38) and 3 or 1
            local delX = ctrlRight - delW + 1
            local plusX = delX - pmW - 1
            local stkX = plusX - #stkStr - 1
            local minusX = stkX - pmW - 1

            drawText(win, padX + 5, rowY, recLabel(rule.recipeName),
                rule.enabled and colors.white or colors.brown, rowBg, math.max(4, minusX - (padX + 6)))

            drawButton(win, btns, "a_sub_" .. i, minusX, rowY, pmW, "-", colors.orange, colors.black)
            drawText(win, stkX, rowY, stkStr, low and colors.orange or colors.lime, rowBg)
            drawButton(win, btns, "a_add_" .. i, plusX,  rowY, pmW, "+", colors.lime,   colors.black)
            drawButton(win, btns, "a_del_" .. i, delX,   rowY, delW, "X", colors.red,   colors.white)
        end
    end

    local navY = listTop + listH - 1
    FN.fillRect(win, padX, navY, cardW, 1, colors.lightGray)
    drawButton(win, btns, "a_prev", padX, navY, 4, "\17", uiState.autoPage > 1 and colors.blue or colors.gray, colors.white)
    local pStr = string.format("%d/%d", uiState.autoPage, totalPages)
    drawText(win, padX + math.floor((cardW - #pStr) / 2), navY, pStr, colors.white, colors.lightGray)
    drawButton(win, btns, "a_next", padX + cardW - 4, navY, 4, "\16", uiState.autoPage < totalPages and colors.blue or colors.gray, colors.white)

    -- 快捷添加当前选中配方为被动补货规则
    local selRec = RECIPES[uiState.selectedIdx]
    local addMin = (uiState.targetStock > 0) and uiState.targetStock or (CONFIG.DEFAULT_TARGET or 16)
    local addLbl = selRec
        and string.format("+ %s %s (>= %d)", tr("Add", "添加"), recLabel(selRec), addMin)
        or tr("Select a recipe first", "请先在主菜单选择配方")
    drawButton(win, btns, "auto_add_sel", padX, h - 2, cardW, addLbl, colors.purple, colors.white)

    -- 底部说明 / 立即巡检按钮
    local checkLbl = uiState.autoEnabled
        and tr("\16 CHECK & RESTOCK NOW", "\16 立即巡检并补货")
        or tr("ENABLE PASSIVE AUTO-STOCK", "开启被动自动补货总开关")
    drawButton(win, btns, uiState.autoEnabled and "auto_check_now" or "auto_master", padX, h, cardW, checkLbl,
        uiState.autoEnabled and colors.green or colors.orange,
        uiState.autoEnabled and colors.white or colors.black)
end

-- [视图 4：运行监控仪表盘渲染]
local SPINNERS = { "|", "/", "-", "\\" }

function FN.getStatusColor(st, stopping)
    if stopping then return colors.orange, colors.black end
    if st == "Target Reached!" or st == "Cart Completed!" then return colors.cyan, colors.black end
    if st == "Storage Full!" or st == "Output Chest Full!" or st:sub(1, 5) == "Need:" or st:find("Low ") or st:find("Err") or st:find("Wrong") then
        return colors.red, colors.white
    end
    if st:find("Burner") or st:find("Superheat") or st == "Cleaning stations..." then
        return colors.orange, colors.black
    end
    return colors.lime, colors.black
end

function FN.renderRun(win, w, h, btns)
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    uiState.spinFrame = (uiState.spinFrame % #SPINNERS) + 1
    local spin = uiState.stopRequested and "!" or SPINNERS[uiState.spinFrame]
    local isReached = (uiState.status == "Target Reached!" or uiState.status == "Cart Completed!")
    local hdrBg = uiState.stopRequested and colors.orange
        or (isReached and colors.cyan
        or (uiState.autoActive and colors.blue or colors.lime))
    local hdrFg = (hdrBg == colors.blue) and colors.yellow or colors.black

    FN.fillRect(win, 1, 1, w, 1, hdrBg)
    local orderTag = uiState.autoActive and tr("[AUTO] ", "[被动] ")
        or (uiState.cartActive and string.format("[%d/%d] ", uiState.cartOrderIdx, uiState.cartOrderTot) or "")
    local hdrTitle = string.format(" %s %s%s", spin, orderTag, recLabel(uiState.mainTask))
    local elapsedVal = (role == "remote") and uiState.elapsedSec or (os.clock() - (uiState.runStartTime or os.clock()))
    local elapsedStr = formatDuration(elapsedVal) .. " "
    drawText(win, 1, 1, hdrTitle, hdrFg, hdrBg, w - #elapsedStr - 1)
    drawText(win, w - #elapsedStr + 1, 1, elapsedStr, hdrFg, hdrBg)

    local padX = (w >= 40) and 2 or 1
    local cardW = w - (padX - 1) * 2

    local progY = 3
    FN.fillRect(win, padX, progY, cardW, 3, colors.gray)
    local tgt = uiState.runGoal
    local pctText = ""
    local ratio = 0
    if tgt > 0 then
        ratio = math.min(1, math.max(0, uiState.runCount / tgt))
        pctText = string.format("%d%%", math.floor(ratio * 100))
    else
        pctText = tr("INF", "无限")
    end
    local progTitle = uiState.autoActive and tr(" AUTO RESTOCK", " 被动补货进度")
        or (uiState.cartActive and tr(" CART PROGRESS", " 购物车进度") or tr(" PRODUCTION", " 生产进度"))
    drawCardHeader(win, padX, progY, cardW, progTitle, pctText,
        tgt > 0 and (ratio >= 1 and colors.cyan or colors.lime) or colors.magenta)

    local barX = padX + 1
    local barW = math.max(4, cardW - 2)
    local barY = progY + 1
    FN.fillRect(win, barX, barY, barW, 1, colors.lightGray)
    if tgt > 0 then
        local fillW = math.floor(barW * ratio + 0.5)
        if fillW > 0 then
            FN.fillRect(win, barX, barY, fillW, 1, ratio >= 1 and colors.cyan or colors.lime)
        end
    else
        local segW = math.max(3, math.floor(barW / 4))
        local offset = (uiState.spinFrame * 2) % math.max(1, barW - segW + 1)
        FN.fillRect(win, barX + offset, barY, segW, 1, colors.purple)
    end

    local tgtStr = tgt == 0 and tr("Inf", "无限") or tostring(tgt)
    local cntLbl = (uiState.runCountMode == "crafted") and tr("Done", "已产") or tr("Stk", "库存")
    drawText(win, padX + 1, progY + 2, string.format("%s:%d/%s", cntLbl, uiState.runCount, tgtStr), colors.white, colors.gray)
    local destTag = getActiveDestLabel() .. " x" .. tostring(uiState.currentBatch or 1)
    drawText(win, padX + cardW - utf8Width(destTag) - 1, progY + 2, destTag,
        (not uiState.autoActive and uiState.outputDest == "chest" and FN.hasOutputChest()) and colors.orange or colors.brown, colors.gray)

    local pipeY = 7
    if h >= 16 then
        local kpiY = 7
        local gap = 1
        local kW = math.floor((cardW - gap * 2) / 3)
        local kW3 = cardW - kW * 2 - gap * 2

        local function drawKpi(x, kw, label, val, valFg)
            FN.fillRect(win, x, kpiY, kw, 2, colors.gray)
            drawText(win, x + 1, kpiY, label, colors.brown, colors.gray, kw - 2)
            drawText(win, x + 1, kpiY + 1, tostring(val), valFg, colors.gray, kw - 2)
        end

        if uiState.cartActive then
            drawKpi(padX,                  kW,  tr("ORDER", "订单"), string.format("%d/%d", uiState.cartOrderIdx, uiState.cartOrderTot), colors.purple)
        else
            drawKpi(padX,                  kW,  cntLbl, uiState.runCount, colors.cyan)
        end
        drawKpi(padX + kW + gap,       kW,  tr("OK", "成功"),   uiState.success, colors.lime)
        drawKpi(padX + (kW + gap) * 2, kW3, tr("FAIL", "失败"), uiState.fail,    uiState.fail > 0 and colors.red or colors.brown)
        pipeY = 10
    end

    local stopBtnH = (h >= 16) and 2 or 1
    local stopBtnY = h - stopBtnH + 1
    local pipeH = math.max(4, stopBtnY - pipeY - 1)
    FN.fillRect(win, padX, pipeY, cardW, pipeH, colors.gray)
    drawCardHeader(win, padX, pipeY, cardW, tr(" PIPELINE", " 产线状态"), nil)

    local stBg, stFg = FN.getStatusColor(uiState.status, uiState.stopRequested)
    local stDisplay = CONFIG.ENABLE_CN_UI and translateStatusCn(uiState.status) or uiState.status
    local valX = padX + (cardW >= 32 and 9 or 6)
    drawText(win, padX + 1, pipeY + 1, tr("Status  ", "状态:   "), colors.brown, colors.gray)
    drawText(win, valX, pipeY + 1, " " .. tostring(stDisplay) .. " ", stFg, stBg, cardW - (valX - padX) - 1)

    drawText(win, padX + 1, pipeY + 2, tr("SubTask ", "子任务: "), colors.brown, colors.gray)
    drawText(win, valX, pipeY + 2, uiState.subTask, colors.yellow, colors.gray, cardW - (valX - padX) - 1)

    drawText(win, padX + 1, pipeY + 3, tr("Step    ", "步骤:   "), colors.brown, colors.gray)
    drawText(win, valX, pipeY + 3, uiState.progress, colors.cyan, colors.gray, cardW - (valX - padX) - 1)

    local logStart = pipeY + 5
    local logMax = pipeY + pipeH - 1
    if logStart <= logMax then
        drawText(win, padX + 1, pipeY + 4, string.rep("\140", cardW - 2), colors.lightGray, colors.gray)
        for i = 1, math.min(#uiState.logs, logMax - logStart + 1) do
            local entry = uiState.logs[i]
            drawText(win, padX + 1, logStart + i - 1, entry.ts .. " " .. entry.msg, colors.brown, colors.gray, cardW - 2)
        end
    end

    drawButton(win, btns, "stop", padX, stopBtnY, cardW,
        uiState.stopRequested and tr("CANCELLING & EVACUATING...", "正在取消并吸出残留物品...") or (ico("", "■ ") .. tr("CANCEL & EVACUATE (Q/Esc)", "取消生产并吸出物品 (Q/Esc)")),
        uiState.stopRequested and colors.orange or colors.red, uiState.stopRequested and colors.black or colors.white, stopBtnH)
end

renderTo = function(key, target, renderFn, extraArg)
    if not target then return end
    pcall(function()
        local win, w, h = FN.getBuffer(key, target)
        win.setVisible(false)
        local btns = {}
        renderFn(win, w, h, btns, extraArg)
        win.setVisible(true)
        if key == "term" then
            uiState.termButtons = btns
        elseif key == "vaultMon" then
            uiState.vaultMonButtons = btns
        else
            uiState.monButtons = btns
        end
    end)
end

local function formatCount(n)
    if n >= 100000 then return string.format("%.0fk", n / 1000) end
    if n >= 10000 then return string.format("%.1fk", n / 1000) end
    return tostring(n)
end

function FN.formatMb(mb)
    if mb >= 1000000 then return string.format("%.1fM", mb / 1000000) end
    if mb >= 1000 then return string.format("%.1fB", mb / 1000) end
    return tostring(mb) .. "mB"
end

function FN.getFluidColor(id)
    local low = (id or ""):lower()
    if low:find("lava") then return colors.orange end
    if low:find("water") then return colors.cyan end
    if low:find("milk") then return colors.white end
    if low:find("exp") then return colors.lime end
    if low:find("honey") or low:find("oil") then return colors.yellow end
    if low:find("choc") then return colors.brown end
    return colors.magenta
end

function FN.getVaultSubFolders()
    local mFilter = uiState.vaultModFilter or "all"
    local recentSet = nil
    if mFilter == "__vrecent__" then
        recentSet = {}
        for _, rid in ipairs(uiState.vaultRecent or {}) do recentSet[rid] = true end
    end
    local counts, total = {}, 0
    for _, it in ipairs(uiState.vaultItems) do
        local matchMod = (mFilter == "all")
            or (mFilter == "__vfav__" and uiState.vaultFavs and uiState.vaultFavs[it.id] == true)
            or (mFilter == "__vrecent__" and recentSet and recentSet[it.id] == true)
            or (it.mod == mFilter)
        if matchMod then
            local sc = it.subcat or FN.getRecipeSubCat({ output = it.id })
            counts[sc] = (counts[sc] or 0) + 1
            total = total + 1
        end
    end
    local order = { "tech", "mat", "tools", "decor", "build", "food", "misc" }
    local folders = {}
    if total > 0 then table.insert(folders, { id = "__ALL__", count = total }) end
    for _, sc in ipairs(order) do
        if (counts[sc] or 0) > 0 then table.insert(folders, { id = sc, count = counts[sc] }) end
    end
    return folders
end

function FN.getFilteredVaultItems()
    local q = uiState.vaultSearch:lower()
    local mFilter = uiState.vaultModFilter or "all"
    local scFilter = uiState.vaultSubCat
    local out = {}
    if mFilter == "__vrecent__" then
        local byId = {}
        for _, it in ipairs(uiState.vaultItems) do byId[it.id] = it end
        for _, rid in ipairs(uiState.vaultRecent or {}) do
            local it = byId[rid]
            if it then
                local okSub = true
                if q == "" and (not uiState.vaultTopHogs) and scFilter and scFilter ~= "FOLDERS" and scFilter ~= "__ALL__" then
                    okSub = ((it.subcat or FN.getRecipeSubCat({ output = it.id })) == scFilter)
                end
                local okQ = (q == "") or it.name:lower():find(q, 1, true) or it.id:lower():find(q, 1, true)
                if okSub and okQ then
                    table.insert(out, it)
                end
            end
        end
    else
        for _, it in ipairs(uiState.vaultItems) do
            local okMod = (mFilter == "all")
                or (mFilter == "__vfav__" and uiState.vaultFavs and uiState.vaultFavs[it.id] == true)
                or (it.mod == mFilter)
            local okSub = true
            if q == "" and (not uiState.vaultTopHogs) and scFilter and scFilter ~= "FOLDERS" and scFilter ~= "__ALL__" then
                okSub = ((it.subcat or FN.getRecipeSubCat({ output = it.id })) == scFilter)
            end
            local okQ = (q == "") or it.name:lower():find(q, 1, true) or it.id:lower():find(q, 1, true)
            if okMod and okSub and okQ then
                table.insert(out, it)
            end
        end
    end
    if uiState.vaultTopHogs then
        table.sort(out, function(a, b)
            local sa, sb = a.slots or 1, b.slots or 1
            if sa == sb then
                if a.count == b.count then return a.name:lower() < b.name:lower() end
                return a.count > b.count
            end
            return sa > sb
        end)
        local top = {}
        for i = 1, math.min(10, #out) do top[i] = out[i] end
        return top
    end
    return out
end

renderVault = function(win, w, h, btns, isSideScreen)
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    local tab = isSideScreen and (uiState.secVaultSubTab or "storage") or uiState.vaultSubTab
    local isStr = (tab == "storage")
    local isFld = (tab == "fluids")
    local isCap = (tab == "capacity")
    local isKit = (tab == "kits")
    local totPct = (uiState.vaultTotal > 0) and math.min(100, math.floor((uiState.vaultUsed / uiState.vaultTotal) * 100 + 0.5)) or 0
    local kin = uiState.kinetic or {}
    local kinWarn = kin.hasAny and (kin.over or (kin.maxPct or 0) >= 85)
    local allAlerts, lowAlerts = FN.getStockAlertLists()
    local lowWarn = (#lowAlerts > 0)
    local capWarn = (totPct >= 85) or kinWarn or lowWarn

    FN.fillRect(win, 1, 1, w, 1, colors.black)
    local tw = (w >= 56) and 9 or ((w >= 44) and 7 or 5)
    drawButton(win, btns, "v_tab_str", 2, 1, tw, (tw >= 9) and tr("STORAGE", "全仓检索") or tr("ITEM", "全仓"),
        isStr and colors.lime or colors.gray, isStr and colors.black or colors.brown)
    drawButton(win, btns, "v_tab_fld", 2 + tw + 1, 1, tw, (tw >= 9) and tr("FLUIDS", "流体监控") or tr("FLD", "流体"),
        isFld and colors.cyan or colors.gray, isFld and colors.black or colors.brown)
    local capLbl = (tw >= 9) and (capWarn and tr("CAP!", "容量理仓!") or tr("CAPACITY", "容量理仓")) or tr(capWarn and "CAP!" or "CAP", capWarn and "容量!" or "容量")
    local capBg = isCap and (capWarn and colors.red or colors.orange) or (capWarn and colors.red or colors.gray)
    local capFg = (capBg == colors.red) and colors.white or (isCap and colors.black or colors.brown)
    drawButton(win, btns, "v_tab_cap", 2 + (tw + 1) * 2, 1, tw, capLbl, capBg, capFg)
    drawButton(win, btns, "v_tab_kit", 2 + (tw + 1) * 3, 1, tw, (tw >= 9) and tr("LOADOUT", "施工套装") or tr("KITS", "套装"),
        isKit and colors.purple or colors.gray, isKit and colors.white or colors.brown)

    if isSideScreen then
        drawButton(win, btns, "v_refresh", w - 6, 1, 6, tr("Scan", "刷新"), colors.lightGray, colors.white)
    else
        drawButton(win, btns, "v_refresh", w - 11, 1, 5, tr("Scan", "刷新"), colors.lightGray, colors.white)
        drawButton(win, btns, "close_vault", w - 5, 1, 5, tr("Back", "返回"), colors.blue, colors.yellow)
    end

    if isStr then
        local searchW = math.max(12, w - 18)
        local sbBg = uiState.vaultSearching and colors.blue or colors.gray
        local sbTxt = (uiState.vaultSearch == "")
            and (uiState.vaultSearching and tr("Type keyword..._", "输入中/英文关键词..._") or (ico("/", "⌕ ") .. tr("Search (/)", "点此或按 / 搜索")))
            or (uiState.vaultSearch .. (uiState.vaultSearching and "_" or ""))
        drawButton(win, btns, "v_focus_search", 2, 2, searchW, sbTxt, sbBg,
            uiState.vaultSearch == "" and (uiState.vaultSearching and colors.yellow or colors.brown) or colors.white)
        if uiState.vaultSearch ~= "" then
            drawButton(win, btns, "v_clear_search", 2 + searchW + 1, 2, 3, "X", colors.red, colors.white)
        end
        local sortLbl = (uiState.vaultSort == "count") and tr("Qty v", "数量↓")
            or ((uiState.vaultSort == "slots") and tr("Slot v", "占格↓") or tr("Name", "名称"))
        drawButton(win, btns, "v_toggle_sort", w - 8, 2, 8, sortLbl, colors.lightGray, colors.yellow)

        -- 第 3 行：直达横排模组按钮（一键切换不循环） + 右侧固定「分类」「大户」开关
        local hogLbl = uiState.vaultTopHogs and tr("Top10*", "大户*") or tr("Top10", "大户")
        local hogW = utf8Width(hogLbl) + 2
        local vCatOn = (uiState.vaultSubCat ~= nil)
        local vCatLbl = vCatOn and tr("Dirs*", "分类*") or tr("Dirs", "分类")
        local vCatW = utf8Width(vCatLbl) + 2
        local rightReserved = hogW + vCatW + 2
        drawButton(win, btns, "v_top_hogs", w - hogW, 3, hogW, hogLbl,
            uiState.vaultTopHogs and colors.orange or colors.gray,
            uiState.vaultTopHogs and colors.black or colors.pink)
        drawButton(win, btns, "v_cat_toggle", w - hogW - vCatW - 1, 3, vCatW, vCatLbl,
            vCatOn and colors.lime or colors.gray,
            vCatOn and colors.black or colors.white)

        local vMods = uiState.vaultMods or { "__vfav__", "__vrecent__", "all" }
        FN.drawSlidingModBar(win, btns, vMods, uiState.vaultModFilter or "all", 2, w - rightReserved - 1, 3, {
            btnPrefix = "v_mod_set_",
            prevId    = "v_mod_prev",
            nextId    = "v_mod_filter",
            pad       = true,
            labelFn   = function(mid)
                if mid == "__vfav__" then return tr("*Pin", "★常用") end
                if mid == "__vrecent__" then return tr("Recent", "最近") end
                if mid == "all" then return tr("All", "全部") end
                return FN.getRecipeModLabel(mid)
            end,
            bgFn      = function(mid, isAct)
                if not isAct then return colors.gray end
                if mid == "__vfav__" then return colors.yellow end
                if mid == "__vrecent__" then return colors.purple end
                return colors.cyan
            end,
            fgFn      = function(mid, isAct)
                if not isAct then
                    if mid == "__vfav__" then return colors.yellow end
                    return colors.white
                end
                if mid == "__vrecent__" then return colors.white end
                return colors.black
            end,
        })

        local filtered = FN.getFilteredVaultItems()
        local selItem = nil
        for _, it in ipairs(filtered) do
            if it.id == uiState.vaultSelId then selItem = it break end
        end
        if not selItem and #filtered > 0 then
            selItem = filtered[1]
            uiState.vaultSelId = selItem.id
        end

        local topY = 4
        local bodyH = h - 5
        if w >= 48 then
            local leftX = 2
            local leftW = math.floor((w - 3) * 0.56)
            local rightX = leftX + leftW + 1
            local rightW = w - rightX

            FN.fillRect(win, leftX, topY, leftW, bodyH, colors.gray)
            drawCardHeader(win, leftX, topY, leftW, tr(" VAULT ITEMS", " 仓储物品"),
                string.format("%d/%d", uiState.vaultUsed, uiState.vaultTotal), colors.brown, colors.lime)

            local vHasQ = (uiState.vaultSearch ~= "")
            local vShowFolders = (not vHasQ) and (not uiState.vaultTopHogs) and (uiState.vaultSubCat == "FOLDERS")
            local vListTop = topY + 1
            local listRows = math.max(3, bodyH - 2)
            if (not vShowFolders) and (not vHasQ) and (not uiState.vaultTopHogs) and uiState.vaultSubCat and uiState.vaultSubCat ~= "FOLDERS" then
                local backLbl = tr(" < Dirs ", " < 返回分类 ")
                local backW = utf8Width(backLbl)
                drawButton(win, btns, "v_sub_back", leftX + 1, vListTop, backW, backLbl, colors.blue, colors.white)
                local mTxt = (uiState.vaultModFilter == "all") and tr("All", "全仓") or FN.getRecipeModLabel(uiState.vaultModFilter)
                drawText(win, leftX + 2 + backW, vListTop, mTxt .. " > " .. FN.getSubCatLabel(uiState.vaultSubCat), colors.cyan, colors.gray, leftW - backW - 3)
                vListTop = vListTop + 1
                listRows = math.max(2, listRows - 1)
            end

            local totalPages = 1
            if vShowFolders then
                local folders = FN.getVaultSubFolders()
                totalPages = math.max(1, math.ceil(math.max(1, #folders) / listRows))
                local curVPage = math.max(1, math.min(totalPages, uiState.vaultPage))
                local fStart = (curVPage - 1) * listRows + 1
                local fEnd = math.min(#folders, fStart + listRows - 1)
                if #folders == 0 then
                    drawText(win, leftX + 2, vListTop + 1, tr("Vault is empty", "仓库暂无物品"), colors.brown, colors.gray, leftW - 4)
                else
                    for fpos = fStart, fEnd do
                        local fd = folders[fpos]
                        local rowY = vListTop + (fpos - fStart)
                        local isAllDir = (fd.id == "__ALL__")
                        local rowBg = isAllDir and colors.lightGray or colors.gray
                        FN.fillRect(win, leftX, rowY, leftW, 1, rowBg)
                        drawText(win, leftX + 1, rowY, isAllDir and ico("*", "◆") or ico(">", "▸"),
                            isAllDir and colors.lime or colors.yellow, rowBg)
                        local cStr = string.format("(%d)", fd.count)
                        drawText(win, leftX + 3, rowY, FN.getSubCatLabel(fd.id),
                            isAllDir and colors.lime or colors.white, rowBg, leftW - #cStr - 5)
                        drawText(win, leftX + leftW - #cStr - 1, rowY, cStr, colors.cyan, rowBg)
                        table.insert(btns, { id = "v_sub_" .. fd.id, x1 = leftX, y1 = rowY, x2 = leftX + leftW - 1, y2 = rowY })
                    end
                end
            elseif #filtered == 0 then
                local emptyMsg = tr("No matching items", "未找到匹配物品")
                if uiState.vaultModFilter == "__vfav__" and uiState.vaultSearch == "" then
                    emptyMsg = tr("No pinned items (click * on right)", "暂无常用物品，选定物品后点右侧 ★")
                elseif uiState.vaultModFilter == "__vrecent__" and uiState.vaultSearch == "" then
                    emptyMsg = tr("No recent pickups yet", "暂无取货记录，取货后自动记在这里")
                end
                drawText(win, leftX + 2, vListTop + 1, emptyMsg, colors.brown, colors.gray, leftW - 4)
            else
                totalPages = math.max(1, math.ceil(math.max(1, #filtered) / listRows))
                local curVPage = math.max(1, math.min(totalPages, uiState.vaultPage))
                local sIdx = (curVPage - 1) * listRows + 1
                local eIdx = math.min(#filtered, sIdx + listRows - 1)
                for i = sIdx, eIdx do
                    local it = filtered[i]
                    local rowY = vListTop + (i - sIdx)
                    local isSel = (it.id == uiState.vaultSelId)
                    local rowBg = isSel and colors.blue or colors.gray
                    FN.fillRect(win, leftX, rowY, leftW, 1, rowBg)
                    if isSel then drawText(win, leftX, rowY, ico("|", "▎"), colors.lime, rowBg) end
                    local showSlots = uiState.vaultTopHogs or (uiState.vaultSort == "slots")
                    local cntStr = showSlots
                        and string.format("%d%s x%s", it.slots or 1, tr("s", "格"), formatCount(it.count))
                        or ("x" .. formatCount(it.count))
                    local cntW = utf8Width(cntStr)
                    local isVPin = (uiState.vaultFavs and uiState.vaultFavs[it.id] == true)
                    local hasRec = (FN.findRecipeIdxByOutput(it.id) ~= nil)
                    local nameX = leftX + 2
                    if isVPin then
                        drawText(win, nameX, rowY, ico("*", "★"), colors.yellow, rowBg)
                        nameX = nameX + (CONFIG.ENABLE_CN_UI and 2 or 1)
                    elseif hasRec then
                        drawText(win, nameX, rowY, ico("*", "◆"), colors.orange, rowBg)
                        nameX = nameX + (CONFIG.ENABLE_CN_UI and 2 or 1)
                    end
                    drawText(win, nameX, rowY, it.name, isSel and colors.yellow or colors.white, rowBg, (leftX + leftW - cntW - 2) - nameX)
                    local cntCol = (showSlots and (it.slots or 1) >= 5) and colors.orange or colors.cyan
                    drawText(win, leftX + leftW - cntW - 1, rowY, cntStr, cntCol, rowBg)
                    table.insert(btns, { id = "v_sel_" .. i, x1 = leftX, y1 = rowY, x2 = leftX + leftW - 1, y2 = rowY })
                end
            end

            local navY = topY + bodyH - 1
            FN.fillRect(win, leftX, navY, leftW, 1, colors.lightGray)
            local dispVPage = math.max(1, math.min(totalPages, uiState.vaultPage))
            drawButton(win, btns, "v_prev", leftX, navY, 4, ico("<", "◀"), dispVPage > 1 and colors.blue or colors.gray, colors.white)
            btns[#btns].maxPage = totalPages
            local pStr = string.format("%d/%d", dispVPage, totalPages)
            drawText(win, leftX + math.floor((leftW - #pStr) / 2), navY, pStr, colors.white, colors.lightGray)
            drawButton(win, btns, "v_next", leftX + leftW - 4, navY, 4, ico(">", "▶"), dispVPage < totalPages and colors.blue or colors.gray, colors.white)
            btns[#btns].maxPage = totalPages

            local selRecIdx, selRec = nil, nil
            if selItem then selRecIdx, selRec = FN.findRecipeIdxByOutput(selItem.id) end

            FN.fillRect(win, rightX, topY, rightW, bodyH, colors.gray)
            drawCardHeader(win, rightX, topY, rightW,
                selRec and tr(" PICKUP & CRAFT", " 取货 / 补产") or tr(" PICKUP", " 一键取货"),
                selRec and ico("*", "◆") or nil, selRec and colors.orange or nil, colors.cyan)
            if selItem then
                drawText(win, rightX + 1, topY + 2, selItem.name, colors.yellow, colors.gray, rightW - 2)
                drawText(win, rightX + 1, topY + 3, selItem.id, colors.brown, colors.gray, rightW - 2)
                local effA = FN.getEffectiveAlerts()
                local curMin = effA[selItem.id]
                local invTxt = tr("In Vault: ", "总库存: ") .. tostring(selItem.count)
                if curMin then invTxt = invTxt .. " <" .. tostring(curMin) end
                local isSelPin = (uiState.vaultFavs and uiState.vaultFavs[selItem.id] == true)
                drawText(win, rightX + 1, topY + 4, invTxt, (curMin and selItem.count < curMin) and colors.orange or colors.cyan, colors.gray, rightW - 12)
                drawButton(win, btns, "v_toggle_vfav", rightX + rightW - 10, topY + 4, 4, isSelPin and ico("*!", "★") or ico("*", "☆"),
                    isSelPin and colors.yellow or colors.lightGray,
                    isSelPin and colors.black or colors.brown)
                drawButton(win, btns, "v_toggle_alert", rightX + rightW - 5, topY + 4, 4, curMin and tr("Alrt", "警*") or tr("Alrt", "警"),
                    curMin and ((selItem.count < curMin) and colors.red or colors.orange) or colors.lightGray,
                    curMin and ((selItem.count < curMin) and colors.white or colors.black) or colors.brown)
            end

            local qY = math.max(topY + (selRec and 6 or 5), topY + bodyH - 7)
            if selRec and qY >= topY + 6 then
                local missSt = getMissingStation(selRec)
                if missSt then
                    drawText(win, rightX + 1, topY + 5, tr("Need: ", "缺工位: ") .. missSt, colors.pink, colors.gray, rightW - 2)
                else
                    local diag = diagnoseRecipeCached and diagnoseRecipeCached(selRec, uiState.vaultQty, true) or nil
                    if diag and diag.maxItems > 0 then
                        drawText(win, rightX + 1, topY + 5, ico("*", "◆") .. tr(" Craftable: x", " 可补产: 最多x") .. tostring(diag.maxItems), colors.lime, colors.gray, rightW - 2)
                    elseif diag and diag.missText ~= "" then
                        drawText(win, rightX + 1, topY + 5, tr("Lack: ", "缺料: ") .. diag.missText, colors.orange, colors.gray, rightW - 2)
                    else
                        drawText(win, rightX + 1, topY + 5, ico("*", "◆") .. tr(" Craftable", " 支持产线补产"), colors.lime, colors.gray, rightW - 2)
                    end
                end
            end

            drawText(win, rightX + 1, qY, (selRec and tr("Qty: ", "数量: ") or tr("Take Qty: ", "取货数量: ")) .. tostring(uiState.vaultQty), colors.white, colors.gray, rightW - 2)
            local innerW = rightW - 2
            local bx = rightX + 1
            local bw = math.max(3, math.floor((innerW - 3) / 4))
            drawButton(win, btns, "vq_m16", bx,              qY + 1, bw, "-16", colors.lightGray, colors.pink)
            drawButton(win, btns, "vq_m1",  bx + bw + 1,     qY + 1, bw, "-1",  colors.lightGray, colors.orange)
            drawButton(win, btns, "vq_p1",  bx + (bw + 1)*2, qY + 1, bw, "+1",  colors.lightGray, colors.lime)
            drawButton(win, btns, "vq_p16", bx + (bw + 1)*3, qY + 1, math.max(3, innerW - (bw + 1)*3), "+16", colors.lightGray, colors.yellow)

            local bw2 = math.max(4, math.floor((innerW - 2) / 3))
            local q2Y = math.min(qY + 3, topY + bodyH - 3)
            if q2Y > qY + 1 then
                drawButton(win, btns, "vq_1",   bx,               q2Y, bw2, "1",  colors.lightGray, colors.white)
                drawButton(win, btns, "vq_64",  bx + bw2 + 1,     q2Y, bw2, "64", colors.lightGray, colors.white)
                drawButton(win, btns, "vq_all", bx + (bw2 + 1)*2, q2Y, math.max(4, innerW - (bw2 + 1)*2), tr("All", "全部"), colors.blue, colors.yellow)
            end

            local fb = (uiState.vaultFeedback and os.clock() < uiState.vaultFeedback.untilTime) and uiState.vaultFeedback or nil
            local function fbColors(state, okBg)
                if state == "busy" then return colors.yellow, colors.black end
                if state == "ok"   then return okBg, colors.black end
                if state == "warn" then return colors.orange, colors.black end
                return colors.red, colors.white
            end

            local canTake = (selItem ~= nil) and FN.hasOutputChest()
            if selRec then
                local halfW = math.floor((innerW - 1) / 2)
                local pkLbl = canTake and (ico(">", "▶") .. tr(" TAKE", " 取货")) or (not FN.hasOutputChest() and tr("NO BOX", "无出货箱") or tr("NO ITEM", "无物品"))
                local pkBg, pkFg = canTake and colors.lime or colors.red, canTake and colors.black or colors.white
                if fb and fb.kind == "pickup" then
                    pkLbl = fb.text
                    pkBg, pkFg = fbColors(fb.state, colors.cyan)
                end
                drawButton(win, btns, "v_pickup", bx, topY + bodyH - 2, halfW, pkLbl, pkBg, pkFg)

                local dpLbl = ico("<", "◀") .. tr(" PUT", " 存回")
                local dpBg, dpFg = colors.lightGray, colors.cyan
                if fb and fb.kind == "deposit" then
                    dpLbl = fb.text
                    dpBg, dpFg = fbColors(fb.state, colors.lime)
                end
                drawButton(win, btns, "v_deposit", bx + halfW + 1, topY + bodyH - 2, innerW - halfW - 1, dpLbl, dpBg, dpFg)

                local missSt = getMissingStation(selRec)
                local cnLbl = missSt and tr("NO STN", "缺工位") or (ico("*", "◆") .. tr(" CRAFT", " 补产"))
                local cnBg, cnFg = missSt and colors.red or colors.orange, missSt and colors.white or colors.black
                if fb and fb.kind == "craft_now" then
                    cnLbl = fb.text
                    cnBg, cnFg = fbColors(fb.state, colors.lime)
                end
                drawButton(win, btns, "v_craft_now", bx, topY + bodyH - 1, halfW, cnLbl, cnBg, cnFg)

                local ccLbl = tr("+CART", "+加购")
                local ccBg, ccFg = missSt and colors.gray or colors.purple, colors.white
                if fb and fb.kind == "craft_cart" then
                    ccLbl = fb.text
                    ccBg, ccFg = fbColors(fb.state, colors.lime)
                end
                drawButton(win, btns, "v_craft_cart", bx + halfW + 1, topY + bodyH - 1, innerW - halfW - 1, ccLbl, ccBg, ccFg)
            else
                local pkLbl = canTake and (ico(">", "▶") .. " " .. tr("TAKE TO CHEST", "一键取货到箱"))
                    or (not FN.hasOutputChest() and tr("SET OUTPUT_CHEST", "未设 OUTPUT_CHEST") or tr("NO ITEM", "无物品"))
                local pkBg, pkFg = canTake and colors.lime or colors.red, canTake and colors.black or colors.white
                if fb and fb.kind == "pickup" then
                    pkLbl = fb.text
                    pkBg, pkFg = fbColors(fb.state, colors.cyan)
                end
                drawButton(win, btns, "v_pickup", bx, topY + bodyH - 2, innerW, pkLbl, pkBg, pkFg)

                local dpLbl = ico("<", "◀") .. " " .. tr("DEPOSIT CHEST", "存回箱内物品")
                local dpBg, dpFg = colors.lightGray, colors.cyan
                if fb and fb.kind == "deposit" then
                    dpLbl = fb.text
                    dpBg, dpFg = fbColors(fb.state, colors.lime)
                end
                drawButton(win, btns, "v_deposit", bx, topY + bodyH - 1, innerW, dpLbl, dpBg, dpFg)
            end
        else
            local listRows = math.max(3, bodyH - 3)
            local totalPages = math.max(1, math.ceil(math.max(1, #filtered) / listRows))
            if uiState.vaultPage > totalPages then uiState.vaultPage = totalPages end
            FN.fillRect(win, 1, topY, w, listRows, colors.gray)
            local sIdx = (uiState.vaultPage - 1) * listRows + 1
            local eIdx = math.min(#filtered, sIdx + listRows - 1)
            for i = sIdx, eIdx do
                local it = filtered[i]
                local rowY = topY + (i - sIdx)
                local isSel = (it.id == uiState.vaultSelId)
                local rowBg = isSel and colors.blue or colors.gray
                FN.fillRect(win, 1, rowY, w, 1, rowBg)
                local cntStr = "x" .. formatCount(it.count)
                drawText(win, 2, rowY, it.name, isSel and colors.yellow or colors.white, rowBg, w - #cntStr - 3)
                drawText(win, w - #cntStr, rowY, cntStr, colors.cyan, rowBg)
                table.insert(btns, { id = "v_sel_" .. i, x1 = 1, y1 = rowY, x2 = w, y2 = rowY })
            end
            local fb = (uiState.vaultFeedback and os.clock() < uiState.vaultFeedback.untilTime) and uiState.vaultFeedback or nil
            local selRecIdx, selRec = nil, nil
            if selItem then selRecIdx, selRec = FN.findRecipeIdxByOutput(selItem.id) end
            local pkLbl, pkBg, pkFg = tr("TAKE x", "取货x") .. uiState.vaultQty, colors.lime, colors.black
            if fb and fb.kind == "pickup" then
                pkLbl = fb.text
                pkBg = (fb.state == "busy") and colors.yellow or ((fb.state == "ok") and colors.cyan or ((fb.state == "warn") and colors.orange or colors.red))
                pkFg = (fb.state == "err") and colors.white or colors.black
            end
            local dpLbl, dpBg, dpFg = tr("PUT", "存回"), colors.lightGray, colors.cyan
            if fb and fb.kind == "deposit" then
                dpLbl = fb.text
                dpBg = (fb.state == "busy") and colors.yellow or ((fb.state == "ok") and colors.lime or ((fb.state == "warn") and colors.orange or colors.red))
                dpFg = (fb.state == "err") and colors.white or colors.black
            end
            if selRec then
                local t1 = math.floor((w - 2) / 3)
                local t2 = math.floor((w - 2) / 3)
                local t3 = w - t1 - t2 - 2
                drawButton(win, btns, "v_pickup", 1, h - 2, t1, pkLbl, pkBg, pkFg)
                drawButton(win, btns, "v_deposit", t1 + 2, h - 2, t2, dpLbl, dpBg, dpFg)
                drawButton(win, btns, "v_craft_now", t1 + t2 + 3, h - 2, t3, ico("*", "◆") .. tr("CRFT", "补产"), colors.orange, colors.black)
            else
                local half = math.floor((w - 1) / 2)
                drawButton(win, btns, "v_pickup", 1, h - 2, half, pkLbl, pkBg, pkFg)
                drawButton(win, btns, "v_deposit", half + 2, h - 2, w - half - 1, dpLbl, dpBg, dpFg)
            end
        end
    elseif isKit then
        -- 施工套装（Loadout Presets）：一键整包取货 + 缺件一键加购 + 从出货箱录制新套装
        local kits = FN.getAllKits()
        if uiState.kitSelIdx > #kits then uiState.kitSelIdx = math.max(1, #kits) end
        local selKit = kits[uiState.kitSelIdx]
        local topY = 3
        local bodyH = h - 4
        local fb = (uiState.vaultFeedback and os.clock() < uiState.vaultFeedback.untilTime) and uiState.vaultFeedback or nil
        local function fbCol(state, okBg)
            if state == "busy" then return colors.yellow, colors.black end
            if state == "ok"   then return okBg, colors.black end
            if state == "warn" then return colors.orange, colors.black end
            return colors.red, colors.white
        end

        if w >= 48 then
            local leftX = 2
            local leftW = math.floor((w - 3) * 0.44)
            local rightX = leftX + leftW + 1
            local rightW = w - rightX

            FN.fillRect(win, leftX, topY, leftW, bodyH, colors.gray)
            drawCardHeader(win, leftX, topY, leftW, tr(" LOADOUT KITS", " 施工套装列表"), tostring(#kits), colors.purple, colors.purple)

            local listRows = math.max(3, bodyH - 3)
            local totalPages = math.max(1, math.ceil(math.max(1, #kits) / listRows))
            if uiState.kitPage > totalPages then uiState.kitPage = totalPages end
            local sIdx = (uiState.kitPage - 1) * listRows + 1
            local eIdx = math.min(#kits, sIdx + listRows - 1)
            for i = sIdx, eIdx do
                local k = kits[i]
                local rowY = topY + 1 + (i - sIdx)
                local isSel = (i == uiState.kitSelIdx)
                local rowBg = isSel and colors.blue or colors.gray
                FN.fillRect(win, leftX, rowY, leftW, 1, rowBg)
                if isSel then drawText(win, leftX, rowY, ico("|", "▎"), colors.purple, rowBg) end
                local tag = k.custom and tr("*", "★") or ""
                local cStr = string.format("%d%s", #k.items, tr("i", "项"))
                local cW = utf8Width(cStr)
                drawText(win, leftX + 2, rowY, tag .. kitDisplayName(k, i), isSel and colors.yellow or colors.white, rowBg, leftW - cW - 4)
                drawText(win, leftX + leftW - cW - 1, rowY, cStr, colors.brown, rowBg)
                table.insert(btns, { id = "vk_sel_" .. i, x1 = leftX, y1 = rowY, x2 = leftX + leftW - 1, y2 = rowY })
            end

            -- 左侧底部：从出货箱录制新套装 / 删除自定义套装
            local recY = topY + bodyH - 1
            local recLbl = tr("+ RECORD BOX", "+ 录出货箱为套装")
            local recBg, recFg = colors.lightGray, colors.yellow
            if fb and fb.kind == "kit_rec" then
                recLbl = fb.text
                recBg, recFg = fbCol(fb.state, colors.lime)
            end
            if selKit and selKit.custom then
                local rw = leftW - 9
                drawButton(win, btns, "v_kit_record", leftX + 1, recY, rw, recLbl, recBg, recFg)
                drawButton(win, btns, "v_kit_del", leftX + rw + 2, recY, 6, tr("Del", "删除"), colors.red, colors.white)
            else
                drawButton(win, btns, "v_kit_record", leftX + 1, recY, leftW - 2, recLbl, recBg, recFg)
            end

            -- 右侧：选中套装物品清单 + 一键整包取货 / 缺件一键加购
            FN.fillRect(win, rightX, topY, rightW, bodyH, colors.gray)
            drawCardHeader(win, rightX, topY, rightW,
                selKit and (" " .. kitDisplayName(selKit, uiState.kitSelIdx)) or tr(" MANIFEST", " 套装清单"),
                selKit and (tostring(#selKit.items) .. tr(" itms", "项")) or nil, colors.cyan, colors.lime)

            if selKit then
                local maxRows = math.max(2, bodyH - 4)
                for idx = 1, math.min(#selKit.items, maxRows) do
                    local entry = selKit.items[idx]
                    local itemId, wantQty = entry[1], tonumber(entry[2]) or 1
                    local have = uiState.itemCounts[itemId] or 0
                    local ok = (have >= wantQty)
                    local canCraft = (not ok) and (FN.findRecipeIdxByOutput(itemId) ~= nil)
                    local ry = topY + 1 + idx
                    local statStr = string.format("%s/%d", formatCount(have), wantQty)
                    local prefix = canCraft and (ico("*", "◆") .. " ") or ""
                    drawText(win, rightX + 1, ry, prefix .. FN.itemDisplayName(itemId), ok and colors.white or colors.yellow, colors.gray, rightW - #statStr - 3)
                    drawText(win, rightX + rightW - #statStr - 1, ry, statStr, ok and colors.lime or colors.orange, colors.gray)
                end
                if #selKit.items > maxRows then
                    drawText(win, rightX + 1, topY + 1 + maxRows + 1,
                        string.format("... +%d %s", #selKit.items - maxRows, tr("more", "项未展开")), colors.brown, colors.gray, rightW - 2)
                end
            end

            local innerW = rightW - 2
            local bx = rightX + 1
            local tkLbl = ico(">", "▶") .. " " .. tr("TAKE FULL KIT", "一键整包取货")
            local tkBg, tkFg = (selKit and FN.hasOutputChest()) and colors.lime or colors.red, (selKit and FN.hasOutputChest()) and colors.black or colors.white
            if fb and fb.kind == "kit_take" then
                tkLbl = fb.text
                tkBg, tkFg = fbCol(fb.state, colors.cyan)
            end
            drawButton(win, btns, "v_kit_take", bx, topY + bodyH - 2, innerW, tkLbl, tkBg, tkFg)

            local kcLbl = ico("*", "◆") .. " " .. tr("QUEUE MISSING TO CART", "缺件一键加入购物车")
            local kcBg, kcFg = colors.purple, colors.white
            if fb and fb.kind == "kit_cart" then
                kcLbl = fb.text
                kcBg, kcFg = fbCol(fb.state, colors.lime)
            end
            drawButton(win, btns, "v_kit_cart", bx, topY + bodyH - 1, innerW, kcLbl, kcBg, kcFg)
        else
            -- 窄屏布局
            local listRows = math.max(3, bodyH - 3)
            FN.fillRect(win, 1, topY, w, listRows, colors.gray)
            for i = 1, math.min(#kits, listRows) do
                local k = kits[i]
                local rowY = topY + i - 1
                local isSel = (i == uiState.kitSelIdx)
                local rowBg = isSel and colors.blue or colors.gray
                FN.fillRect(win, 1, rowY, w, 1, rowBg)
                drawText(win, 2, rowY, kitDisplayName(k, i), isSel and colors.yellow or colors.white, rowBg, w - 7)
                drawText(win, w - 4, rowY, tostring(#k.items) .. tr("i", "项"), colors.cyan, rowBg)
                table.insert(btns, { id = "vk_sel_" .. i, x1 = 1, y1 = rowY, x2 = w, y2 = rowY })
            end
            local half = math.floor((w - 1) / 2)
            drawButton(win, btns, "v_kit_take", 1, h - 2, half, ico(">", "▶") .. tr("TAKE KIT", "整包取货"), colors.lime, colors.black)
            drawButton(win, btns, "v_kit_cart", half + 2, h - 2, w - half - 1, ico("*", "◆") .. tr("QUEUE", "缺件加购"), colors.purple, colors.white)
        end
    elseif isCap then
        -- 仓储容量横向进度条面板 + 一键理仓（碎格合并）
        local padX, topY, cardW, cardH = 2, 3, w - 2, h - 4
        FN.fillRect(win, padX, topY, cardW, cardH, colors.gray)
        local capCol = (totPct >= 85) and colors.red or ((totPct >= 70) and colors.orange or colors.lime)
        local hdrRight = string.format("%s%d%%", capWarn and "!" or "", totPct)
        drawCardHeader(win, padX, topY, cardW, tr(" STORAGE CAPACITY & DEFRAG", " 仓储容量监控 & 一键理仓"),
            hdrRight, capCol, capCol)

        -- 顶部总容量/动力/低库警戒/产线红石四态切换
        local sumY = topY + 1
        local hasKin = (kin.hasAny == true)
        local rsList = uiState.rsStates or {}
        local rsActiveCnt = 0
        for _, st in ipairs(rsList) do if st.active then rsActiveCnt = rsActiveCnt + 1 end end
        local curCapView = isSideScreen and (uiState.secCapView or "storage") or uiState.capView
        local isKinView = hasKin and (curCapView == "kinetic")
        local isAlrtView = (curCapView == "alerts")
        local isRsView = (curCapView == "redstone")
        local tgW = (cardW >= 44) and 10 or 7
        local nextLbl = isRsView and tr("Vaults", "看仓储")
            or (isAlrtView and (rsActiveCnt > 0 and tr("RS:" .. rsActiveCnt, "产线:" .. rsActiveCnt) or tr("RS Line", "产线红石"))
                or (isKinView and (lowWarn and tr("Low!", "缺矿!") or tr("Alerts", "低库警戒"))
                    or (hasKin and (kinWarn and tr("SU!", "应力!") or tr("Kinetic", "动力遥测"))
                        or (lowWarn and tr("Low!", "缺矿!") or tr("Alerts", "低库警戒")))))
        local nextBg = isRsView and colors.lime
            or (isAlrtView and (rsActiveCnt > 0 and colors.purple or colors.blue)
                or (isKinView and (lowWarn and colors.red or colors.orange)
                    or (hasKin and (kinWarn and colors.red or colors.cyan) or (lowWarn and colors.red or colors.orange))))
        local nextFg = (nextBg == colors.red or nextBg == colors.purple or nextBg == colors.blue) and colors.white or colors.black

        local sumTxt = isRsView
            and string.format("%s: %d/%d %s", tr("Passive RS", "产线红石"), rsActiveCnt, #rsList, tr("ON", "条运行"))
            or (isAlrtView
                and string.format("%s: %d/%d %s", tr("Low Stock", "低库警戒"), #lowAlerts, #allAlerts, tr("alert", "项告急"))
                or (isKinView
                    and string.format("%s %s/%s SU (%s)", tr("Stress", "总应力"), FN.formatSu(kin.totalStress), FN.formatSu(kin.totalCap),
                        kin.over and tr("OVER!", "过载!") or (tostring(kin.maxPct or 0) .. "%"))
                    or string.format("%s %d/%d  %s:%d", tr("Total", "总占用"), uiState.vaultUsed, uiState.vaultTotal, tr("Frag", "碎格"), uiState.vaultFrags or 0)))
        local idleBtnW = 0
        if isKinView and #(kin.ctrlList or {}) > 0 and cardW >= 40 then
            local izOn = (uiState.idleZeroEnabled == true)
            local izLbl = (cardW >= 50)
                and (izOn and tr("Idle0:ON", "待机0速:开") or tr("Idle0:OFF", "待机0速:关"))
                or (izOn and tr("I0:ON", "0速:开") or tr("I0:OF", "0速:关"))
            idleBtnW = utf8Width(izLbl) + 2
            drawButton(win, btns, "v_toggle_idle0", padX + cardW - tgW - idleBtnW - 2, sumY, idleBtnW, izLbl,
                izOn and colors.lime or colors.lightGray, izOn and colors.black or colors.white)
            idleBtnW = idleBtnW + 1
        end
        drawText(win, padX + 1, sumY, sumTxt, (isAlrtView and lowWarn or (isKinView and kinWarn or capWarn)) and colors.pink or colors.white, colors.gray, cardW - tgW - idleBtnW - 3)
        drawButton(win, btns, "v_cap_kin", padX + cardW - tgW - 1, sumY, tgW, nextLbl, nextBg, nextFg)

        local barX = padX + 1
        local barW = math.max(8, cardW - 2)
        FN.fillRect(win, barX, sumY + 1, barW, 1, colors.black)
        if isRsView then
            local rPct = (#rsList > 0) and math.floor((rsActiveCnt / #rsList) * 100 + 0.5) or 0
            local rCol = (rsActiveCnt > 0) and colors.lime or colors.lightGray
            local rFill = math.floor((rPct / 100) * barW + 0.4)
            if rsActiveCnt > 0 and rFill == 0 then rFill = 1 end
            if rFill > 0 then FN.fillRect(win, barX, sumY + 1, math.min(barW, rFill), 1, rCol) end
        elseif isAlrtView then
            local okCnt = math.max(0, #allAlerts - #lowAlerts)
            local aPct = (#allAlerts > 0) and math.floor((okCnt / #allAlerts) * 100 + 0.5) or 100
            local aCol = (#lowAlerts == 0) and colors.lime or ((aPct < 50) and colors.red or colors.orange)
            local aFill = math.floor((aPct / 100) * barW + 0.4)
            if aFill > 0 then FN.fillRect(win, barX, sumY + 1, math.min(barW, aFill), 1, aCol) end
        elseif isKinView then
            local kPct = math.min(100, kin.maxPct or 0)
            local kCol = (kin.over or kPct >= 85) and colors.red or ((kPct >= 70) and colors.orange or colors.lime)
            local kFill = math.floor((kPct / 100) * barW + 0.4)
            if (kin.totalStress or 0) > 0 and kFill == 0 then kFill = 1 end
            if kFill > 0 then FN.fillRect(win, barX, sumY + 1, math.min(barW, kFill), 1, kCol) end
        else
            local totFill = math.floor((totPct / 100) * barW + 0.4)
            if uiState.vaultUsed > 0 and totFill == 0 then totFill = 1 end
            if totFill > 0 then FN.fillRect(win, barX, sumY + 1, math.min(barW, totFill), 1, capCol) end
        end

        local listTop = sumY + 3
        if not isKinView and not isAlrtView and not isRsView and (hasKin or lowWarn or rsActiveCnt > 0) then
            local parts = {}
            local sCol = colors.cyan
            if hasKin then
                local rpmPart = (kin.mainRpm ~= nil) and (" " .. tostring(kin.mainRpm) .. "RPM") or ""
                table.insert(parts, string.format("SU:%s%s", kin.over and tr("OVER!", "过载!") or ((kin.maxPct or 0) .. "%"), rpmPart))
                if kinWarn then sCol = colors.pink end
            end
            if rsActiveCnt > 0 then
                table.insert(parts, string.format("%s:%d", tr("RS ON", "产线开"), rsActiveCnt))
            end
            if lowWarn then
                table.insert(parts, string.format("!%s:%s(%d/%d)%s", tr("Low", "缺矿"), lowAlerts[1].name, lowAlerts[1].have, lowAlerts[1].min,
                    #lowAlerts > 1 and (" +" .. (#lowAlerts - 1)) or ""))
                if not kinWarn then sCol = colors.orange end
            end
            drawText(win, padX + 1, sumY + 2, ico("*", "◆ ") .. table.concat(parts, "  "), sCol, colors.gray, cardW - 2)
        else
            drawText(win, padX + 1, sumY + 2, string.rep("\140", cardW - 2), colors.lightGray, colors.gray)
        end

        local listRows = math.max(1, (topY + cardH - 2) - listTop + 1)
        local totalPages = 1

        if isRsView then
            totalPages = math.max(1, math.ceil(math.max(1, #rsList) / listRows))
            if uiState.capPage > totalPages then uiState.capPage = totalPages end
            if uiState.capPage < 1 then uiState.capPage = 1 end
            if #rsList == 0 then
                drawText(win, padX + 2, listTop, tr("No REDSTONE_RULES configured.", "暂未配置被动产线红石规则"), colors.brown, colors.gray, cardW - 4)
                if listRows >= 2 then
                    drawText(win, padX + 2, listTop + 1, tr("Edit REDSTONE_RULES in factory_config.lua", "在 factory_config.lua 中取消 REDSTONE_RULES 注释即可"), colors.cyan, colors.gray, cardW - 4)
                end
            else
                local sIdx = (uiState.capPage - 1) * listRows + 1
                local eIdx = math.min(#rsList, sIdx + listRows - 1)
                local btnW = (cardW >= 44) and 6 or 5
                local stW  = (cardW >= 44) and 11 or 6
                local cntW = (cardW >= 44) and 12 or 8
                local lblW = math.max(6, cardW - btnW - stW - cntW - 5)
                for i = sIdx, eIdx do
                    local r = rsList[i]
                    local ry = listTop + (i - sIdx)
                    local stTxt = (not r.ok) and tr("OFFL", "离线")
                        or (r.active and (r.signal and tr("ON RS1", "运行 1") or tr("ON RS0", "运行 0"))
                            or (r.signal and tr("ID RS1", "待机 1") or tr("ID RS0", "待机 0")))
                    local stCol = (not r.ok) and colors.red or (r.active and colors.lime or colors.brown)
                    local cntTxt = (r.stopAt > r.min)
                        and string.format("%s/%d-%d", formatCount(r.count), r.min, r.stopAt)
                        or string.format("%s/%d", formatCount(r.count), r.min)
                    local mLbl = (r.mode == "force_on") and tr("F:ON", "强开")
                        or ((r.mode == "force_off") and tr("F:OF", "强关") or tr("AUTO", "自动"))
                    local mBg = (r.mode == "force_on") and colors.lime
                        or ((r.mode == "force_off") and colors.red or colors.blue)
                    local mFg = (mBg == colors.lime) and colors.black or colors.white
                    drawText(win, padX + 1, ry, r.name, r.active and colors.yellow or colors.white, colors.gray, lblW)
                    drawText(win, padX + 1 + lblW + 1, ry, cntTxt, r.count < r.min and colors.orange or colors.cyan, colors.gray, cntW)
                    drawText(win, padX + 1 + lblW + cntW + 2, ry, stTxt, stCol, colors.gray, stW)
                    drawButton(win, btns, "rs_tog_" .. i, padX + cardW - btnW - 1, ry, btnW, mLbl, mBg, mFg)
                end
            end
        elseif isAlrtView then
            totalPages = math.max(1, math.ceil(math.max(1, #allAlerts) / listRows))
            if uiState.capPage > totalPages then uiState.capPage = totalPages end
            if uiState.capPage < 1 then uiState.capPage = 1 end
            if #allAlerts == 0 then
                drawText(win, padX + 2, listTop, tr("No stock alerts set.", "暂未设置低库存警戒项"), colors.brown, colors.gray, cardW - 4)
            else
                local sIdx = (uiState.capPage - 1) * listRows + 1
                local eIdx = math.min(#allAlerts, sIdx + listRows - 1)
                local lblW = (cardW >= 46) and 11 or 8
                local statW = (cardW >= 46) and 12 or 7
                local trackX = padX + 1 + lblW + 1
                local trackW = math.max(6, cardW - lblW - statW - 4)
                for i = sIdx, eIdx do
                    local a = allAlerts[i]
                    local ry = listTop + (i - sIdx)
                    local aCol = (not a.isLow) and colors.lime or ((a.pct < 50) and colors.red or colors.orange)
                    drawText(win, padX + 1, ry, a.name, a.isLow and colors.yellow or colors.white, colors.gray, lblW)
                    FN.fillRect(win, trackX, ry, trackW, 1, colors.black)
                    local fw = math.floor((a.pct / 100) * trackW + 0.4)
                    if a.have > 0 and fw == 0 then fw = 1 end
                    if fw > 0 then FN.fillRect(win, trackX, ry, math.min(trackW, fw), 1, aCol) end
                    local rTxt = string.format("%s/%d", formatCount(a.have), a.min)
                    drawText(win, trackX + trackW + 1, ry, rTxt, a.isLow and colors.orange or colors.lime, colors.gray, statW + 1)
                end
            end
        elseif isKinView then
            local kRows = {}
            for _, g in ipairs(kin.stressList or {}) do
                table.insert(kRows, { kind = "stress", data = g })
            end
            for _, g in ipairs(kin.ctrlList or {}) do
                table.insert(kRows, { kind = "ctrl", data = g })
            end
            for _, g in ipairs(kin.speedList or {}) do
                table.insert(kRows, { kind = "speed", data = g })
            end
            totalPages = math.max(1, math.ceil(math.max(1, #kRows) / listRows))
            if uiState.capPage > totalPages then uiState.capPage = totalPages end
            if uiState.capPage < 1 then uiState.capPage = 1 end
            local sIdx = (uiState.capPage - 1) * listRows + 1
            local eIdx = math.min(#kRows, sIdx + listRows - 1)
            local lblW = (cardW >= 46) and 11 or 8
            local statW = (cardW >= 46) and 14 or 6
            local trackX = padX + 1 + lblW + 1
            local trackW = math.max(6, cardW - lblW - statW - 4)
            for i = sIdx, eIdx do
                local item = kRows[i]
                local ry = listTop + (i - sIdx)
                if item.kind == "stress" then
                    local g = item.data
                    local cCol = (g.over or g.pct >= 85) and colors.red or ((g.pct >= 70) and colors.orange or colors.lime)
                    drawText(win, padX + 1, ry, g.label, colors.white, colors.gray, lblW)
                    FN.fillRect(win, trackX, ry, trackW, 1, colors.black)
                    local fw = math.floor((math.min(100, g.pct) / 100) * trackW + 0.4)
                    if g.stress > 0 and fw == 0 then fw = 1 end
                    if fw > 0 then FN.fillRect(win, trackX, ry, math.min(trackW, fw), 1, cCol) end
                    local rTxt = (cardW >= 46)
                        and string.format("%s %s/%s", g.over and "!" or (g.pct .. "%"), FN.formatSu(g.stress), FN.formatSu(g.cap))
                        or (g.over and "OVER" or (g.pct .. "%"))
                    drawText(win, trackX + trackW + 1, ry, rTxt, (g.over or g.pct >= 85) and colors.pink or colors.cyan, colors.gray, statW + 1)
                elseif item.kind == "ctrl" then
                    local g = item.data
                    local tgt = g.target or 0
                    local rpmStr = (tgt > 0) and ("+" .. tostring(tgt)) or tostring(tgt)
                    local rpmCol = (tgt < 0) and colors.orange or ((tgt > 0) and colors.lime or colors.lightGray)
                    local invBg = (tgt < 0) and colors.orange or colors.purple
                    local invFg = (tgt < 0) and colors.black or colors.white
                    if cardW >= 46 then
                        -- 宽屏布局: 标签 | ±256 | [-64] [-16] [反转] [+16] [+64] [0]
                        local btnTotal = 28
                        local valW = 5
                        local cLblW = math.max(6, cardW - btnTotal - valW - 4)
                        local bx = padX + cardW - btnTotal - 1
                        drawText(win, padX + 1, ry, g.label, colors.cyan, colors.gray, cLblW)
                        drawText(win, bx - valW - 1, ry, string.format("%4s", rpmStr), rpmCol, colors.gray, valW)
                        drawButton(win, btns, "sc_m64_" .. g.idx, bx,      ry, 4, "-64", colors.blue, colors.white)
                        drawButton(win, btns, "sc_m16_" .. g.idx, bx + 5,  ry, 4, "-16", colors.lightBlue, colors.black)
                        drawButton(win, btns, "sc_inv_" .. g.idx, bx + 10, ry, 4, tr("REV", "反转"), invBg, invFg)
                        drawButton(win, btns, "sc_p16_" .. g.idx, bx + 15, ry, 4, "+16", colors.lime, colors.black)
                        drawButton(win, btns, "sc_p64_" .. g.idx, bx + 20, ry, 4, "+64", colors.green, colors.white)
                        drawButton(win, btns, "sc_stp_" .. g.idx, bx + 25, ry, 3, "0",   (tgt == 0) and colors.lightGray or colors.red, (tgt == 0) and colors.black or colors.white)
                    else
                        -- 窄屏布局: 标签 | ±256 | [-] [±] [+] [0]
                        local btnTotal = 15
                        local valW = 5
                        local cLblW = math.max(5, cardW - btnTotal - valW - 3)
                        local bx = padX + cardW - btnTotal - 1
                        drawText(win, padX + 1, ry, g.label, colors.cyan, colors.gray, cLblW)
                        drawText(win, bx - valW - 1, ry, string.format("%4s", rpmStr), rpmCol, colors.gray, valW)
                        drawButton(win, btns, "sc_m16_" .. g.idx, bx,      ry, 3, "-",  colors.lightBlue, colors.black)
                        drawButton(win, btns, "sc_inv_" .. g.idx, bx + 4,  ry, 3, tr("~", "反"), invBg, invFg)
                        drawButton(win, btns, "sc_p16_" .. g.idx, bx + 8,  ry, 3, "+",  colors.lime, colors.black)
                        drawButton(win, btns, "sc_stp_" .. g.idx, bx + 12, ry, 3, "0",  (tgt == 0) and colors.lightGray or colors.red, (tgt == 0) and colors.black or colors.white)
                    end
                else
                    local g = item.data
                    local rPct = math.min(100, math.floor((g.rpm / 256) * 100 + 0.5))
                    local isRev = (g.raw or 0) < 0
                    local barCol = isRev and colors.orange or colors.cyan
                    drawText(win, padX + 1, ry, g.label, colors.yellow, colors.gray, lblW)
                    FN.fillRect(win, trackX, ry, trackW, 1, colors.black)
                    local fw = math.floor((rPct / 100) * trackW + 0.4)
                    if g.rpm > 0 and fw == 0 then fw = 1 end
                    if fw > 0 then FN.fillRect(win, trackX, ry, math.min(trackW, fw), 1, barCol) end
                    local rStr = (g.raw ~= nil and g.raw < 0) and (tostring(g.raw) .. " RPM") or (tostring(g.rpm) .. " RPM")
                    drawText(win, trackX + trackW + 1, ry, rStr, barCol, colors.gray, statW + 1)
                end
            end
        else
            local stats = uiState.vaultStats or {}
            totalPages = math.max(1, math.ceil(math.max(1, #stats) / listRows))
            if uiState.capPage > totalPages then uiState.capPage = totalPages end
            if uiState.capPage < 1 then uiState.capPage = 1 end

            if #stats == 0 then
                drawText(win, padX + 2, listTop, tr("No storage detected.", "未检测到仓储容器"), colors.brown, colors.gray, cardW - 4)
            else
                local sIdx = (uiState.capPage - 1) * listRows + 1
                local eIdx = math.min(#stats, sIdx + listRows - 1)
                local lblW = (cardW >= 46) and 11 or 8
                local statW = (cardW >= 46) and 12 or 5
                local trackX = padX + 1 + lblW + 1
                local trackW = math.max(6, cardW - lblW - statW - 4)
                for i = sIdx, eIdx do
                    local st = stats[i]
                    local ry = listTop + (i - sIdx)
                    local cCol = (st.pct >= 85) and colors.red or ((st.pct >= 70) and colors.orange or colors.lime)
                    drawText(win, padX + 1, ry, st.label, colors.white, colors.gray, lblW)
                    FN.fillRect(win, trackX, ry, trackW, 1, colors.black)
                    local fw = math.floor((st.pct / 100) * trackW + 0.4)
                    if st.used > 0 and fw == 0 then fw = 1 end
                    if fw > 0 then FN.fillRect(win, trackX, ry, math.min(trackW, fw), 1, cCol) end
                    local rTxt = (cardW >= 46)
                        and string.format("%3d%% %d/%d", st.pct, st.used, st.total)
                        or string.format("%3d%%", st.pct)
                    drawText(win, trackX + trackW + 1, ry, rTxt, (st.pct >= 85) and colors.pink or colors.cyan, colors.gray, statW + 1)
                end
            end
        end

        -- 底部：分页 + 一键理仓按钮（带实时反馈）
        local actY = topY + cardH - 1
        local fb = (uiState.vaultFeedback and os.clock() < uiState.vaultFeedback.untilTime) and uiState.vaultFeedback or nil
        local dfLbl = ico("*", "✦ ") .. tr("DEFRAG VAULTS", "一键理仓 (合并碎格)")
        local dfBg, dfFg = colors.lime, colors.black
        if fb and fb.kind == "defrag" then
            dfLbl = fb.text
            dfBg = (fb.state == "busy") and colors.yellow or ((fb.state == "ok") and colors.cyan or colors.orange)
            dfFg = colors.black
        end
        if totalPages > 1 then
            drawButton(win, btns, "vc_prev", padX + 1, actY, 4, ico("<", "◀"), uiState.capPage > 1 and colors.blue or colors.lightGray, colors.white)
            drawButton(win, btns, "v_defrag", padX + 6, actY, math.max(10, cardW - 12), dfLbl, dfBg, dfFg)
            drawButton(win, btns, "vc_next", padX + cardW - 5, actY, 4, ico(">", "▶"), uiState.capPage < totalPages and colors.blue or colors.lightGray, colors.white)
        else
            drawButton(win, btns, "v_defrag", padX + 1, actY, cardW - 2, dfLbl, dfBg, dfFg)
        end
    else
        local padX, topY, cardW, cardH = 2, 3, w - 2, h - 4
        FN.fillRect(win, padX, topY, cardW, cardH, colors.gray)
        drawCardHeader(win, padX, topY, cardW, tr(" FLUID TANK TELEMETRY", " 流体罐区实时液位"),
            string.format("%s:%d", tr("Tanks", "储罐"), #TANKS), colors.cyan, colors.cyan)

        if #uiState.fluidList == 0 then
            drawText(win, padX + 2, topY + 2, tr("No fluid detected.", "当前未检测到含液体的储罐"), colors.brown, colors.gray, cardW - 4)
        else
            local colW = (cardW >= 46) and 9 or 7
            local perPage = math.max(1, math.floor((cardW - 2) / (colW + 1)))
            local totalPages = math.max(1, math.ceil(#uiState.fluidList / perPage))
            if uiState.fluidPage > totalPages then uiState.fluidPage = totalPages end
            local sIdx = (uiState.fluidPage - 1) * perPage + 1
            local eIdx = math.min(#uiState.fluidList, sIdx + perPage - 1)
            local shown = eIdx - sIdx + 1
            local totalGridW = shown * colW + (shown - 1)
            local startX = padX + math.floor(math.max(1, (cardW - totalGridW) / 2))
            local barTop = topY + 3
            local barH = math.max(3, cardH - 7)

            for idx = sIdx, eIdx do
                local f = uiState.fluidList[idx]
                local cx = startX + (idx - sIdx) * (colW + 1)
                local isLow = (CONFIG.LOW_FLUID_PCT or 0) > 0 and f.pct <= CONFIG.LOW_FLUID_PCT
                local fCol = isLow and colors.red or FN.getFluidColor(f.id)

                local pctTxt = isLow and ("!" .. f.pct .. "%") or (f.pct .. "%")
                drawText(win, cx + math.floor(math.max(0, colW - #pctTxt) / 2), topY + 2, pctTxt,
                    isLow and colors.pink or colors.white, colors.gray)

                local tubeW = math.max(3, colW - 2)
                local tx = cx + math.floor((colW - tubeW) / 2)
                FN.fillRect(win, tx, barTop, tubeW, barH, colors.black)
                local fillH = math.floor((f.pct / 100) * barH + 0.4)
                if f.amount > 0 and fillH == 0 then fillH = 1 end
                if fillH > 0 then FN.fillRect(win, tx, barTop + barH - fillH, tubeW, fillH, fCol) end

                local amtStr = FN.formatMb(f.amount)
                drawText(win, cx + math.floor(math.max(0, colW - #amtStr) / 2), barTop + barH + 1, amtStr, colors.cyan, colors.gray)
                local nTxt = utf8Truncate(f.name, colW)
                drawText(win, cx + math.floor(math.max(0, colW - utf8Width(nTxt)) / 2), barTop + barH + 2, nTxt, colors.yellow, colors.gray)
            end

            if totalPages > 1 then
                local navY = topY + cardH - 1
                drawButton(win, btns, "vf_prev", padX + 1, navY, 4, ico("<", "◀"), colors.blue, colors.white)
                local pStr = string.format("%d/%d", uiState.fluidPage, totalPages)
                drawText(win, padX + math.floor((cardW - #pStr) / 2), navY, pStr, colors.brown, colors.gray)
                drawButton(win, btns, "vf_next", padX + cardW - 5, navY, 4, ico(">", "▶"), colors.blue, colors.white)
            end
        end
    end

    if uiState.toast ~= "" and os.clock() < uiState.toastUntil then
        local tBg = (uiState.toastLevel == "err") and colors.red
            or ((uiState.toastLevel == "warn") and colors.orange or colors.lime)
        local tFg = (uiState.toastLevel == "err") and colors.white or colors.black
        FN.fillRect(win, 1, h, w, 1, tBg)
        drawText(win, 2, h, ico("* ", "● ") .. uiState.toast, tFg, tBg, w - 3)
    else
        FN.fillRect(win, 1, h, w, 1, colors.gray)
        local rightLim = w - 1
        local boxTxt = string.format("%s:%s", tr("Box", "取货箱"), FN.hasOutputChest() and tr("OK", "就绪") or tr("Unset", "未设"))
        local boxW = utf8Width(boxTxt)
        if rightLim - boxW >= 18 then
            local boxX = math.max(18, w - boxW - 2)
            drawText(win, boxX, h, boxTxt, colors.brown, colors.gray)
            rightLim = boxX - 2
        end
        local curX = 2
        local vltTxt = string.format("%s:%d", tr("Vlt", "仓"), #STORAGES)
        local vltW = utf8Width(vltTxt)
        if curX + vltW <= rightLim then
            drawText(win, curX, h, vltTxt, isStr and colors.lime or colors.brown, colors.gray)
            table.insert(btns, { id = "v_tab_str", x1 = curX, y1 = h, x2 = curX + vltW - 1, y2 = h })
            curX = curX + vltW + 2
        end
        local tnkTxt = string.format("%s:%d", tr("Tnk", "罐"), #TANKS)
        local tnkW = utf8Width(tnkTxt)
        if curX + tnkW <= rightLim then
            drawText(win, curX, h, tnkTxt, isFld and colors.cyan or colors.brown, colors.gray)
            table.insert(btns, { id = "v_tab_fld", x1 = curX, y1 = h, x2 = curX + tnkW - 1, y2 = h })
            curX = curX + tnkW + 2
        end
        if kin and kin.hasAny then
            local kParts = {}
            local kCol = colors.lime
            if #(kin.stressList or {}) > 0 then
                if kin.over then
                    table.insert(kParts, tr("SU:OVER!", "应力:过载!"))
                    kCol = colors.red
                else
                    table.insert(kParts, string.format("SU:%d%%", kin.maxPct or 0))
                    if (kin.maxPct or 0) >= 85 then kCol = colors.red
                    elseif (kin.maxPct or 0) >= 70 then kCol = colors.orange end
                end
            end
            local showRpm = (kin.mainRaw ~= nil) and kin.mainRaw or kin.mainRpm
            if showRpm ~= nil then
                local rStr = (showRpm == math.floor(showRpm)) and tostring(math.floor(showRpm)) or string.format("%.1f", showRpm)
                table.insert(kParts, rStr .. "RPM")
                if showRpm < 0 and kCol == colors.lime then kCol = colors.orange end
            end
            local kTxt = table.concat(kParts, " ")
            local kW = utf8Width(kTxt)
            if kW > 0 and curX + kW <= rightLim then
                drawText(win, curX, h, kTxt, kCol, colors.gray)
                table.insert(btns, { id = "v_jump_kin", x1 = curX, y1 = h, x2 = curX + kW - 1, y2 = h })
            end
        end
    end
end

-- [视图 5：生产工单历史记录]
function FN.renderHistory(win, w, h, btns)
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    FN.fillRect(win, 1, 1, w, 1, colors.blue)
    drawText(win, 2, 1, ico("# ", "▤ ") .. tr("JOB HISTORY", "生产工单历史"), colors.yellow, colors.blue, w - 16)
    drawButton(win, btns, "hist_clear", w - 12, 1, 6, tr("Clear", "清空"), colors.red, colors.white)
    drawButton(win, btns, "close_history", w - 5, 1, 5, tr("Back", "返回"), colors.lightGray, colors.white)

    local padX, topY, cardW, cardH = 2, 3, w - 2, h - 4
    FN.fillRect(win, padX, topY, cardW, cardH, colors.gray)
    local list = uiState.jobHistory or {}
    drawCardHeader(win, padX, topY, cardW, tr(" RECENT PRODUCTION RUNS", " 最近生产记录"), tostring(#list), colors.cyan, colors.cyan)

    local listRows = math.max(3, cardH - 3)
    local totalPages = math.max(1, math.ceil(math.max(1, #list) / listRows))
    if uiState.histPage > totalPages then uiState.histPage = totalPages end
    if uiState.histPage < 1 then uiState.histPage = 1 end

    if #list == 0 then
        drawText(win, padX + 2, topY + 2, tr("No completed jobs yet.", "暂无生产历史记录"), colors.brown, colors.gray, cardW - 4)
    else
        local sIdx = (uiState.histPage - 1) * listRows + 1
        local eIdx = math.min(#list, sIdx + listRows - 1)
        for i = sIdx, eIdx do
            local it = list[i]
            local ry = topY + 1 + (i - sIdx)
            local srcTag = (it.src == "auto") and tr("[AUT]", "[被动]")
                or ((it.src == "cart") and tr("[CRT]", "[车单]") or tr("[MAN]", "[手动]"))
            local srcCol = (it.src == "auto") and colors.cyan or ((it.src == "cart") and colors.purple or colors.lime)
            local resTag = (it.result == "ok") and tr("OK", "完成")
                or ((it.result == "cancel") and tr("STOP", "取消") or tr("LOW", "缺料"))
            local resCol = (it.result == "ok") and colors.lime or ((it.result == "cancel") and colors.orange or colors.pink)

            drawText(win, padX + 1, ry, srcTag, srcCol, colors.gray)
            local nameX = padX + 1 + utf8Width(srcTag) + 1
            local rightInfo = string.format("x%-4d %s %s", it.qty or 0, formatDuration(it.elapsed or 0), resTag)
            local rw = utf8Width(rightInfo)
            local dispName = CONFIG.ENABLE_CN_UI and getCnName(it.name) or it.name
            drawText(win, nameX, ry, dispName, colors.white, colors.gray, math.max(4, cardW - (nameX - padX) - rw - 2))
            drawText(win, padX + cardW - rw - 1, ry, rightInfo, resCol, colors.gray)
        end
    end

    local navY = topY + cardH - 1
    FN.fillRect(win, padX, navY, cardW, 1, colors.lightGray)
    drawButton(win, btns, "h_prev", padX, navY, 5, "\17", uiState.histPage > 1 and colors.blue or colors.gray, colors.white)
    local pStr = string.format("%d/%d", uiState.histPage, totalPages)
    drawText(win, padX + math.floor((cardW - #pStr) / 2), navY, pStr, colors.white, colors.lightGray)
    drawButton(win, btns, "h_next", padX + cardW - 5, navY, 5, "\16", uiState.histPage < totalPages and colors.blue or colors.gray, colors.white)
end

-- [视图 6：多层套娃原料总账 (BOM)]
function FN.renderBom(win, w, h, btns)
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    local rec = RECIPES[uiState.selectedIdx]
    local targetQty = (uiState.targetStock and uiState.targetStock > 0) and uiState.targetStock or (CONFIG.DEFAULT_TARGET or 16)
    local bom = rec and FN.computeRecipeBOM(rec, targetQty) or nil

    FN.fillRect(win, 1, 1, w, 1, colors.blue)
    local hdr = rec and (ico("*", "◆ ") .. tr("BOM: ", "原料总账: ") .. recLabel(rec) .. " x" .. tostring(targetQty)) or tr("BOM", "原料总账")
    drawText(win, 2, 1, hdr, colors.yellow, colors.blue, w - 18)
    if bom then
        local estTxt = "~" .. formatDuration(bom.estSec)
        drawText(win, w - 6 - #estTxt, 1, estTxt, colors.cyan, colors.blue)
    end
    drawButton(win, btns, "close_bom", w - 5, 1, 5, tr("Back", "返回"), colors.lightGray, colors.white)

    local topY, bodyH = 3, h - 5
    if not bom then
        drawText(win, 2, 4, tr("No recipe selected.", "未选择配方"), colors.brown, colors.black)
        return
    end

    if w >= 48 then
        local leftX = 2
        local leftW = math.floor((w - 3) * 0.58)
        local rightX = leftX + leftW + 1
        local rightW = w - rightX

        FN.fillRect(win, leftX, topY, leftW, bodyH, colors.gray)
        drawCardHeader(win, leftX, topY, leftW, tr(" RAW MATERIALS", " 底层原料总消耗"), tostring(#bom.items + #bom.fluids), colors.lime, colors.lime)

        local allRows = {}
        for _, it in ipairs(bom.items) do table.insert(allRows, { kind = "item", d = it }) end
        for _, fl in ipairs(bom.fluids) do table.insert(allRows, { kind = "fluid", d = fl }) end

        local maxRows = math.max(3, bodyH - 2)
        local totalPages = math.max(1, math.ceil(math.max(1, #allRows) / maxRows))
        if uiState.bomPage > totalPages then uiState.bomPage = totalPages end
        if uiState.bomPage < 1 then uiState.bomPage = 1 end

        local sIdx = (uiState.bomPage - 1) * maxRows + 1
        local eIdx = math.min(#allRows, sIdx + maxRows - 1)
        for i = sIdx, eIdx do
            local row = allRows[i]
            local ry = topY + 1 + (i - sIdx)
            local d = row.d
            local ok = (d.short == 0)
            local statStr = (row.kind == "fluid")
                and string.format("%s/%s", FN.formatMb(d.have), FN.formatMb(d.need))
                or (ok and string.format("%s/%d", formatCount(d.have), d.need) or string.format("-%d(%d)", d.short, d.need))
            drawText(win, leftX + 1, ry, d.name, ok and colors.white or colors.yellow, colors.gray, leftW - #statStr - 3)
            drawText(win, leftX + leftW - #statStr - 1, ry, statStr, ok and colors.lime or colors.orange, colors.gray)
        end

        if totalPages > 1 then
            local navY = topY + bodyH - 1
            drawButton(win, btns, "b_prev", leftX, navY, 4, "\17", uiState.bomPage > 1 and colors.blue or colors.lightGray, colors.white)
            local ps = string.format("%d/%d", uiState.bomPage, totalPages)
            drawText(win, leftX + math.floor((leftW - #ps) / 2), navY, ps, colors.white, colors.gray)
            drawButton(win, btns, "b_next", leftX + leftW - 4, navY, 4, "\16", uiState.bomPage < totalPages and colors.blue or colors.lightGray, colors.white)
        end

        FN.fillRect(win, rightX, topY, rightW, bodyH, colors.gray)
        drawCardHeader(win, rightX, topY, rightW, tr(" SUB-CRAFTS", " 自动预制半成品"), tostring(#bom.steps), colors.purple, colors.purple)
        if #bom.steps == 0 then
            drawText(win, rightX + 1, topY + 2, tr("Direct 1-step craft", "单层直出，无需半成品"), colors.brown, colors.gray, rightW - 2)
        else
            for i = 1, math.min(#bom.steps, bodyH - 2) do
                local st = bom.steps[i]
                local ry = topY + 1 + i
                local qStr = "x" .. tostring(st.qty)
                drawText(win, rightX + 1, ry, recLabel(st.rec), colors.white, colors.gray, rightW - #qStr - 3)
                drawText(win, rightX + rightW - #qStr - 1, ry, qStr, colors.cyan, colors.gray)
            end
        end
    else
        FN.fillRect(win, 1, topY, w, bodyH, colors.gray)
        for i = 1, math.min(#bom.items, bodyH) do
            local d = bom.items[i]
            local sStr = (d.short == 0) and ("x" .. d.need) or ("-" .. d.short)
            drawText(win, 2, topY + i - 1, d.name, d.short == 0 and colors.white or colors.yellow, colors.gray, w - #sStr - 3)
            drawText(win, w - #sStr, topY + i - 1, sStr, d.short == 0 and colors.lime or colors.orange, colors.gray)
        end
    end

    local actY = h - 1
    local half = math.floor((w - 3) / 2)
    drawButton(win, btns, "add_cart", 2, actY, half, tr("+ADD TO CART", "+加入购物车"), colors.purple, colors.white)
    drawButton(win, btns, "start", 3 + half, actY, w - half - 3, ico(">", "▶") .. " " .. tr("START CRAFT", "直接开工"), colors.lime, colors.black)
end

local SAVER_DIGITS = {
    ["0"] = { "###", "# #", "# #", "# #", "###" },
    ["1"] = { "  #", "  #", "  #", "  #", "  #" },
    ["2"] = { "###", "  #", "###", "#  ", "###" },
    ["3"] = { "###", "  #", "###", "  #", "###" },
    ["4"] = { "# #", "# #", "###", "  #", "  #" },
    ["5"] = { "###", "#  ", "###", "  #", "###" },
    ["6"] = { "###", "#  ", "###", "# #", "###" },
    ["7"] = { "###", "  #", "  #", "  #", "  #" },
    ["8"] = { "###", "# #", "###", "# #", "###" },
    ["9"] = { "###", "# #", "###", "  #", "###" },
    [":"] = { "   ", " # ", "   ", " # ", "   " },
}

function FN.renderScreensaver(win, w, h, btns)
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    local boxW = math.min(w - 4, math.max(26, math.floor(w * 0.72)))
    local bx = math.floor((w - boxW) / 2) + 1
    local midY = math.floor(h / 2)
    local topY = math.max(2, midY - 5)
    local botY = math.min(h - 1, midY + 5)

    -- 极简黄铜细线上下边框 + 角落铆钉点
    local rule = string.rep("\140", math.max(4, boxW - 2))
    drawText(win, bx + 1, topY, rule, colors.lightGray, colors.black)
    drawText(win, bx + 1, botY, rule, colors.lightGray, colors.black)
    drawText(win, bx,            topY, "\7", colors.yellow, colors.black)
    drawText(win, bx + boxW - 1, topY, "\7", colors.yellow, colors.black)
    drawText(win, bx,            botY, "\7", colors.yellow, colors.black)
    drawText(win, bx + boxW - 1, botY, "\7", colors.yellow, colors.black)

    -- 顶部极简工业铭牌抬头
    local hdr = CONFIG.ENABLE_CN_UI and "莫奈加工中心  //  待机铭牌" or "PIXEL FACTORY OS  //  STANDBY"
    drawText(win, bx + math.floor(math.max(0, boxW - utf8Width(hdr)) / 2), topY + 1, hdr, colors.brown, colors.black, boxW)

    -- 中央大号 3x5 像素块实时时间 (MC 世界时间 HH:MM)
    local rawTime = textutils.formatTime(os.time(), true)
    local hhmm = rawTime:match("^(%d+:%d+)") or "00:00"
    if #hhmm == 4 then hhmm = "0" .. hhmm end
    local clockW = #hhmm * 4 - 1
    if boxW >= clockW + 2 and (botY - topY) >= 8 then
        local cx = bx + math.floor((boxW - clockW) / 2)
        local cy = midY - 2
        for i = 1, #hhmm do
            local ch = hhmm:sub(i, i)
            local pat = SAVER_DIGITS[ch] or SAVER_DIGITS[":"]
            local gx = cx + (i - 1) * 4
            local col = (ch == ":") and colors.cyan or colors.yellow
            for row = 1, 5 do
                local line = pat[row]
                for colIdx = 1, 3 do
                    if line:sub(colIdx, colIdx) == "#" then
                        fillRect(win, gx + colIdx - 1, cy + row - 1, 1, 1, col)
                    end
                end
            end
        end
    else
        drawText(win, bx + math.floor(math.max(0, boxW - #hhmm) / 2), midY, hhmm, colors.yellow, colors.black)
    end

    -- 下方极简遥测一行摘要（应力 / 转速 / 仓容）
    local kin = uiState.kinetic or {}
    local suPct = kin.maxPct or 0
    local rpm = 0
    if kin.speedList and kin.speedList[1] then rpm = kin.speedList[1].rpm or 0 end
    local vPct = (uiState.vaultTotal > 0) and math.floor(uiState.vaultUsed / uiState.vaultTotal * 100 + 0.5) or 0
    local tele = string.format("SU:%d%%   %d RPM   VAULT:%d%%", suPct, rpm, vPct)
    local teleY = math.min(botY - 2, midY + 4)
    if teleY > topY + 1 then
        drawText(win, bx + math.floor(math.max(0, boxW - #tele) / 2), teleY, tele, colors.lime, colors.black, boxW)
    end

    -- 底部签名铭文
    local motto = "This world is way too gentle."
    if botY - 1 > teleY then
        drawText(win, bx + math.floor(math.max(0, boxW - #motto) / 2), botY - 1, motto, colors.lightGray, colors.black, boxW)
    end
end

function FN.drawUI(forceBroadcast, forceAll)
    local now = os.clock()
    if uiState.mode == "run" and not forceAll then
        if (now - lastRunDrawAt) < RUN_DRAW_INTERVAL then
            runDrawPending = true
            return
        end
    end
    runDrawPending = false
    if uiState.mode == "run" then
        lastRunDrawAt = now
    end

    local fn = FN.renderMenu
    if uiState.mode == "run" then
        uiState.screensaver = false
        fn = FN.renderRun
    elseif uiState.screensaver then
        fn = FN.renderScreensaver
    elseif uiState.mode == "cart" then
        fn = FN.renderCart
    elseif uiState.mode == "auto" then
        fn = FN.renderAuto
    elseif uiState.mode == "vault" then
        fn = renderVault
    elseif uiState.mode == "history" then
        fn = FN.renderHistory
    elseif uiState.mode == "bom" then
        fn = FN.renderBom
    end
    renderTo("term", term, fn)
    if monitor then
        renderTo("monitor", monitor, fn)
    end
    if vaultMonitor then
        local needVault = forceAll or (uiState.mode ~= "run") or uiState.vaultDirty or ((now - lastVaultDrawAt) >= VAULT_RUN_HEARTBEAT)
        if needVault then
            renderTo("vaultMon", vaultMonitor, renderVault, true)
            uiState.vaultDirty = false
            lastVaultDrawAt = now
        end
    end
    FN.updateFlapDisplay()
    if role == "host" then
        FN.broadcastState(false, forceBroadcast)
    end
end

function FN.flushPendingRunDraw()
    if uiState.mode == "run" and runDrawPending and (os.clock() - lastRunDrawAt) >= RUN_DRAW_INTERVAL then
        FN.drawUI(false, false)
    end
end

function FN.setStatus(msg, forceNow)
    uiState.status = msg
    FN.pushLog(msg)
    if uiState.mode == "run" then
        FN.drawUI(forceNow and true or false, forceNow and true or false)
    else
        FN.drawUI(true, true)
    end
end

-- 触发立即取消生产
function FN.requestStop()
    if uiState.mode ~= "run" then return end
    if not uiState.stopRequested then
        uiState.stopRequested = true
        FN.setStatus("Cancelling & evacuating...", true)
    end
end

-- 运行期事件处理核心（供 smartSleep 与 pollRunEvents 共用）
function FN.handleRunEvent(ev, p1, p2, p3, p4, fromVaultBg)
    if ev == "timer" and p1 == feedbackTimer then
        feedbackTimer = nil
        FN.redrawVaultImmediate()
        return false
    elseif ev == "char" and uiState.mode == "vault" and uiState.vaultSearching then
        uiState.vaultSearch = uiState.vaultSearch .. p1
        uiState.vaultPage = 1
        FN.drawUI()
        return false
    elseif ev == "monitor_resize" or ev == "term_resize" then
        buffers = {}
        uiState.vaultDirty = true
        FN.applyAllPalettes()
        FN.drawUI(false, true)
        return false
    elseif ev == "modem_message" and p2 == CONFIG.WIRELESS_CHANNEL and type(p4) == "table" then
        local msg = p4
        if role == "host" and msg.kind == "factory_cmd" then
            if msg.action == "sync_req" then
                FN.broadcastState(true, true)
            elseif msg.action == "stop" and uiState.mode == "run" then
                FN.requestStop()
                return true
            elseif msg.action == "vault_pickup" and msg.itemId and msg.qty then
                FN.deliverToOutputChest(msg.itemId, msg.qty)
                FN.broadcastState(true, true)
            elseif msg.action == "vault_deposit" then
                FN.depositFromOutputChest()
                FN.broadcastState(true, true)
            elseif msg.action == "vault_defrag" then
                FN.defragmentStorages()
                FN.broadcastState(true, true)
            elseif msg.action == "kit_take" and msg.kitIdx then
                local ks = FN.getAllKits()
                if ks[msg.kitIdx] then FN.deliverLoadoutKit(ks[msg.kitIdx]) end
                FN.broadcastState(true, true)
            elseif msg.action == "kit_cart" and msg.kitIdx then
                local ks = FN.getAllKits()
                if ks[msg.kitIdx] then FN.queueMissingKitItems(ks[msg.kitIdx]) end
                FN.broadcastState(true, true)
            elseif msg.action == "dict_req" then
                FN.sendDictSync()
            elseif msg.action == "stock_dirty" then
                if FN.invalidateStockSnap then FN.invalidateStockSnap() end
                uiState.stockCache.idx = -1
                uiState.vaultDirty = true
            elseif msg.action == "add_cart_by_item" and msg.itemId then
                local rIdx = FN.findRecipeIdxByOutput(msg.itemId)
                if rIdx then
                    local _, txt = FN.addToCart(rIdx, msg.qty or 1)
                    FN.setToast("Vault: " .. tostring(txt), 2.5)
                    FN.broadcastState(true, true)
                end
            end
        end
        return false
    elseif uiState.mode == "run" then
        if ev == "key" and (p1 == keys.q or p1 == keys.escape or p1 == keys.backspace) then
            FN.requestStop()
            return true
        elseif ev == "monitor_touch" or ev == "mouse_click" then
            local tx, ty = p2, p3
            if ev == "monitor_touch" and vaultMonitorName and p1 == vaultMonitorName then
                if uiState.vaultBgActive and not fromVaultBg then return false end
                for _, b in ipairs(uiState.vaultMonButtons) do
                    if tx >= b.x1 and tx <= b.x2 and ty >= b.y1 and ty <= b.y2 then
                        if b.id == "v_tab_str" then uiState.secVaultSubTab = "storage" FN.refreshVaultIndex()
                        elseif b.id == "v_tab_fld" then uiState.secVaultSubTab = "fluids" FN.refreshFluidTelemetry()
                        elseif b.id == "v_tab_cap" then uiState.secVaultSubTab = "capacity" FN.refreshVaultIndex() FN.refreshKineticTelemetry()
                        elseif b.id == "v_jump_kin" then uiState.secVaultSubTab = "capacity" uiState.secCapView = "kinetic" uiState.capPage = 1 FN.refreshKineticTelemetry()
                        elseif b.id == "v_cap_kin" then
                            local hasK = (uiState.kinetic and uiState.kinetic.hasAny)
                            if uiState.secCapView == "storage" then
                                uiState.secCapView = hasK and "kinetic" or "alerts"
                            elseif uiState.secCapView == "kinetic" then
                                uiState.secCapView = "alerts"
                            elseif uiState.secCapView == "alerts" then
                                uiState.secCapView = "redstone"
                            else
                                uiState.secCapView = "storage"
                            end
                            uiState.capPage = 1
                            FN.refreshKineticTelemetry()
                            FN.updateRedstoneLines()
                        elseif b.id:sub(1, 7) == "rs_tog_" then
                            local idx = tonumber(b.id:sub(8))
                            if idx then FN.cycleRedstoneRuleMode(idx) end
                        elseif b.id == "v_toggle_idle0" then
                            FN.toggleIdleZero()
                        elseif b.id:sub(1, 3) == "sc_" then
                            FN.handleSpeedCtrlButton(b.id)
                        elseif b.id == "v_toggle_vfav" and uiState.vaultSelId then
                            FN.toggleVaultFav(uiState.vaultSelId)
                        elseif b.id == "v_toggle_alert" and uiState.vaultSelId then
                            local _, msg = FN.toggleItemAlert(uiState.vaultSelId, uiState.vaultQty)
                            FN.setToast(msg, 2.5)
                        elseif b.id == "v_tab_kit" then uiState.secVaultSubTab = "kits" FN.refreshVaultIndex()
                        elseif b.id == "v_mod_filter" or b.id == "v_mod_prev" then
                            local mods = uiState.vaultMods or { "all" }
                            local cur = 1
                            for idx, m in ipairs(mods) do if m == uiState.vaultModFilter then cur = idx break end end
                            local nxt = (b.id == "v_mod_prev") and (((cur - 2) % #mods) + 1) or ((cur % #mods) + 1)
                            uiState.vaultModFilter = mods[nxt] or "all"
                            if uiState.vaultSubCat ~= nil then uiState.vaultSubCat = "FOLDERS" end
                            uiState.vaultPage = 1
                        elseif b.id:sub(1, 10) == "v_mod_set_" then
                            uiState.vaultModFilter = b.id:sub(11)
                            if uiState.vaultSubCat ~= nil then uiState.vaultSubCat = "FOLDERS" end
                            uiState.vaultPage = 1
                        elseif b.id == "v_mod_reset" then
                            uiState.vaultModFilter = "all"
                            uiState.vaultSubCat = nil
                            uiState.vaultPage = 1
                        elseif b.id == "v_cat_toggle" then
                            uiState.vaultSubCat = (uiState.vaultSubCat == nil) and "FOLDERS" or nil
                            uiState.vaultPage = 1
                        elseif b.id == "v_sub_back" then
                            uiState.vaultSubCat = "FOLDERS"
                            uiState.vaultPage = 1
                        elseif b.id:sub(1, 6) == "v_sub_" then
                            uiState.vaultSubCat = b.id:sub(7)
                            uiState.vaultPage = 1
                        elseif b.id == "v_top_hogs" then
                            uiState.vaultTopHogs = not uiState.vaultTopHogs
                            uiState.vaultPage = 1
                        elseif b.id:sub(1, 7) == "vk_sel_" then
                            local idx = tonumber(b.id:sub(8))
                            if idx then uiState.kitSelIdx = idx end
                        elseif b.id == "v_kit_take" then
                            local ks = FN.getAllKits()
                            if ks[uiState.kitSelIdx] then FN.deliverLoadoutKit(ks[uiState.kitSelIdx]) end
                        elseif b.id == "v_kit_cart" then
                            local ks = FN.getAllKits()
                            if ks[uiState.kitSelIdx] then FN.queueMissingKitItems(ks[uiState.kitSelIdx]) end
                        elseif b.id == "v_kit_record" then
                            FN.recordKitFromOutputChest()
                        elseif b.id == "v_kit_del" then
                            local ks = FN.getAllKits()
                            local k = ks[uiState.kitSelIdx]
                            if k and k.custom and k.customIdx then
                                table.remove(uiState.customKits, k.customIdx)
                                FN.saveCustomKits()
                                uiState.kitSelIdx = math.max(1, uiState.kitSelIdx - 1)
                            end
                        elseif b.id == "vc_prev" then uiState.capPage = math.max(1, uiState.capPage - 1)
                        elseif b.id == "vc_next" then uiState.capPage = uiState.capPage + 1
                        elseif b.id == "v_defrag" then FN.defragmentStorages()
                        elseif b.id == "v_refresh" then FN.refreshVaultIndex() FN.refreshFluidTelemetry()
                        elseif b.id == "v_prev" then uiState.vaultPage = math.max(1, (b.maxPage and math.min(b.maxPage, uiState.vaultPage) or uiState.vaultPage) - 1)
                        elseif b.id == "v_next" then uiState.vaultPage = b.maxPage and math.min(b.maxPage, uiState.vaultPage + 1) or (uiState.vaultPage + 1)
                        elseif b.id == "vf_prev" then uiState.fluidPage = math.max(1, uiState.fluidPage - 1)
                        elseif b.id == "vf_next" then uiState.fluidPage = uiState.fluidPage + 1
                        elseif b.id == "vq_m16" then uiState.vaultQty = math.max(1, uiState.vaultQty - 16)
                        elseif b.id == "vq_m1"  then uiState.vaultQty = math.max(1, uiState.vaultQty - 1)
                        elseif b.id == "vq_p1"  then uiState.vaultQty = uiState.vaultQty + 1
                        elseif b.id == "vq_p16" then uiState.vaultQty = uiState.vaultQty + 16
                        elseif b.id == "vq_1"   then uiState.vaultQty = 1
                        elseif b.id == "vq_64"  then uiState.vaultQty = 64
                        elseif b.id == "vq_all" then
                            for _, it in ipairs(uiState.vaultItems) do
                                if it.id == uiState.vaultSelId then uiState.vaultQty = it.count break end
                            end
                        elseif b.id == "v_toggle_sort" then
                            uiState.vaultSort = (uiState.vaultSort == "count") and "slots" or ((uiState.vaultSort == "slots") and "name" or "count")
                            FN.refreshVaultIndex()
                        elseif b.id:sub(1, 6) == "v_sel_" then
                            local idx = tonumber(b.id:sub(7))
                            local f = FN.getFilteredVaultItems()
                            if idx and f[idx] then uiState.vaultSelId = f[idx].id end
                        elseif b.id == "v_pickup" and uiState.vaultSelId then
                            FN.deliverToOutputChest(uiState.vaultSelId, uiState.vaultQty)
                        elseif b.id == "v_deposit" then
                            FN.depositFromOutputChest()
                        elseif (b.id == "v_craft_cart" or b.id == "v_craft_now") and uiState.vaultSelId then
                            local rIdx = FN.findRecipeIdxByOutput(uiState.vaultSelId)
                            if rIdx then
                                local ok, msg = FN.addToCart(rIdx, uiState.vaultQty)
                                local kind = (b.id == "v_craft_now") and "craft_now" or "craft_cart"
                                local txt = (b.id == "v_craft_now" and ok)
                                    and tr("Busy->Cart", "产线忙,已加购") or msg
                                FN.setVaultFeedback(kind, ok and "ok" or "err", txt, 2.5)
                                FN.setToast(txt, 2.5)
                            end
                        end
                        renderTo("vaultMon", vaultMonitor, renderVault, true)
                        uiState.vaultDirty = false
                        lastVaultDrawAt = os.clock()
                        break
                    end
                end
            elseif (ev == "mouse_click") or (monitorName and p1 == monitorName) then
                local btns = (ev == "monitor_touch") and uiState.monButtons or uiState.termButtons
                for _, b in ipairs(btns) do
                    if b.id == "stop" and tx >= b.x1 and tx <= b.x2 and ty >= b.y1 and ty <= b.y2 then
                        FN.requestStop()
                        return true
                    end
                end
            end
        end
    end
    return false
end

-- 非阻塞清空事件队列，确保长耗时外设调用期间的取消点击/按键绝不遗漏
function FN.pollRunEvents()
    if uiState.mode ~= "run" then return uiState.stopRequested end
    local sentinel = "factory_poll_" .. tostring(os.clock())
    os.queueEvent(sentinel)
    while true do
        local ev, p1, p2, p3, p4 = os.pullEvent()
        if ev == sentinel then
            break
        end
        FN.handleRunEvent(ev, p1, p2, p3, p4)
    end
    FN.flushPendingRunDraw()
    return uiState.stopRequested
end

-- 运行期非阻塞延时（ignoreStop=true 仅用于取消后的残留物品沉降等待）
function FN.smartSleep(sec, ignoreStop)
    if not ignoreStop and uiState.mode == "run" and uiState.stopRequested then
        return
    end
    local timerId = os.startTimer(sec)
    while true do
        local ev, p1, p2, p3, p4 = os.pullEvent()
        if ev == "timer" and p1 == timerId then
            FN.flushPendingRunDraw()
            return
        end
        local stoppedNow = FN.handleRunEvent(ev, p1, p2, p3, p4)
        if stoppedNow and not ignoreStop then
            return
        end
    end
end

-- 生产期副屏独立触摸协程：主协程忙于外设 IO 时，副屏触摸依然可实时响应
function FN.runWithVaultTouch(workFn)
    if not vaultMonitorName or not vaultMonitor or not (parallel and parallel.waitForAny) or uiState.vaultBgActive then
        workFn()
        return
    end
    uiState.vaultBgActive = true
    local lastTx, lastTy, lastT = -1, -1, 0
    local ok, err = pcall(function()
        parallel.waitForAny(workFn, function()
            while uiState.mode == "run" do
                local ev, p1, p2, p3, p4 = os.pullEvent("monitor_touch")
                if p1 == vaultMonitorName then
                    local now = os.clock()
                    if not (p2 == lastTx and p3 == lastTy and (now - lastT) < 0.12) then
                        lastTx, lastTy, lastT = p2, p3, now
                        pcall(FN.handleRunEvent, ev, p1, p2, p3, p4, true)
                    end
                end
            end
        end)
    end)
    uiState.vaultBgActive = false
    if not ok then error(err, 0) end
end

-- ============================================================
-- [6. 仓储、出货分流、流体与烈焰人底层操作]
-- ============================================================
local STOCK_SNAP_TTL = 0.8
local stockSnap = { items = nil, itemAt = 0, fluids = nil, fluidAt = 0 }

function FN.invalidateStockSnap(itemsOnly)
    stockSnap.items = nil
    stockSnap.itemAt = 0
    if not itemsOnly then
        stockSnap.fluids = nil
        stockSnap.fluidAt = 0
    end
end

function FN.seedItemSnap(map)
    if type(map) == "table" then
        local copy = {}
        for k, v in pairs(map) do
            if v and v > 0 then copy[k] = v end
        end
        stockSnap.items = copy
        stockSnap.itemAt = os.clock()
    end
end

function FN.seedFluidSnap(fMap)
    if type(fMap) == "table" then
        local copy = {}
        for k, v in pairs(fMap) do
            local amt = (type(v) == "table") and (v.amount or 0) or (tonumber(v) or 0)
            if amt > 0 then copy[k] = amt end
        end
        stockSnap.fluids = copy
        stockSnap.fluidAt = os.clock()
    end
end

function FN.adjustItemSnap(itemName, delta)
    if not stockSnap.items or not itemName or not delta or delta == 0 then return end
    local cur = (stockSnap.items[itemName] or 0) + delta
    if cur <= 0 then
        stockSnap.items[itemName] = nil
    else
        stockSnap.items[itemName] = cur
    end
end

function FN.adjustFluidSnap(fluidName, delta)
    if not stockSnap.fluids or not fluidName or not delta or delta == 0 then return end
    local cur = (stockSnap.fluids[fluidName] or 0) + delta
    if cur <= 0 then
        stockSnap.fluids[fluidName] = nil
    else
        stockSnap.fluids[fluidName] = cur
    end
end

function FN.refreshItemSnap()
    local map = {}
    local lists = {}
    local tasks = {}
    for idx, st in ipairs(STORAGES) do
        table.insert(tasks, function()
            local ok, list = pcall(st.wrap.list)
            if ok and list then lists[idx] = list end
        end)
    end
    FN.parallelRun(tasks)
    for idx = 1, #STORAGES do
        local list = lists[idx]
        if list then
            for _, item in pairs(list) do
                if item and item.name and (item.count or 0) > 0 then
                    map[item.name] = (map[item.name] or 0) + item.count
                end
            end
        end
    end
    stockSnap.items = map
    stockSnap.itemAt = os.clock()
    return map
end

function FN.refreshFluidSnap()
    local fMap = {}
    local tLists = {}
    local tasks = {}
    for idx, tk in ipairs(TANKS) do
        table.insert(tasks, function()
            local ok, tanks = pcall(tk.wrap.tanks)
            if ok and tanks then tLists[idx] = tanks end
        end)
    end
    FN.parallelRun(tasks)
    for idx = 1, #TANKS do
        local tanks = tLists[idx]
        if tanks then
            for _, t in pairs(tanks) do
                if t and t.name and t.name ~= "" and (t.amount or 0) > 0 then
                    fMap[t.name] = (fMap[t.name] or 0) + t.amount
                end
            end
        end
    end
    stockSnap.fluids = fMap
    stockSnap.fluidAt = os.clock()
    return fMap
end

countItem = function(itemName, forceFresh)
    local now = os.clock()
    if forceFresh or not stockSnap.items or (now - stockSnap.itemAt) > STOCK_SNAP_TTL then
        FN.refreshItemSnap()
    end
    return (stockSnap.items and stockSnap.items[itemName]) or 0
end

function FN.countFluid(fluidName, forceFresh)
    local now = os.clock()
    if forceFresh or not stockSnap.fluids or (now - stockSnap.fluidAt) > STOCK_SNAP_TTL then
        FN.refreshFluidSnap()
    end
    return (stockSnap.fluids and stockSnap.fluids[fluidName]) or 0
end

function FN.pushItemsFromStorage(targetName, itemName, count)
    if uiState.mode == "run" and FN.pollRunEvents() then return false end
    local remain = count
    for _, st in ipairs(STORAGES) do
        if remain <= 0 then break end
        local ok, list = pcall(st.wrap.list)
        if ok and list then
            for slot, item in pairs(list) do
                if remain <= 0 then break end
                if item.name == itemName then
                    local moved = st.wrap.pushItems(targetName, slot, remain) or 0
                    remain = remain - moved
                end
            end
        end
    end
    local movedQty = count - remain
    if movedQty > 0 then FN.adjustItemSnap(itemName, -movedQty) end
    return remain == 0
end

function FN.snapshotStorageAvail()
    local snap = {}
    local snapTasks = {}
    for sIdx, stor in ipairs(STORAGES) do
        table.insert(snapTasks, function()
            local okL, list = pcall(stor.wrap.list)
            if okL and list then snap[sIdx] = list end
        end)
    end
    FN.parallelRun(snapTasks)
    local avail = {}
    for sIdx = 1, #STORAGES do
        if snap[sIdx] then
            avail[sIdx] = {}
            for slot, item in pairs(snap[sIdx]) do
                if item and item.name and (item.count or 0) > 0 then
                    avail[sIdx][slot] = { name = item.name, count = item.count }
                end
            end
        end
    end
    return avail
end

function FN.pushFromAvail(avail, targetName, itemName, count)
    if uiState.mode == "run" and FN.pollRunEvents() then return false end
    local remain = count
    if avail then
        for sIdx = 1, #STORAGES do
            if remain <= 0 then break end
            local sMap = avail[sIdx]
            if sMap then
                for slot, entry in pairs(sMap) do
                    if remain <= 0 then break end
                    if entry.name == itemName and entry.count > 0 then
                        local want = math.min(remain, entry.count)
                        local okP, moved = pcall(STORAGES[sIdx].wrap.pushItems, targetName, slot, want)
                        moved = (okP and moved) or 0
                        entry.count = math.max(0, entry.count - want)
                        if moved > 0 then
                            remain = remain - moved
                            FN.adjustItemSnap(itemName, -moved)
                        end
                    end
                end
            end
        end
    end
    if remain > 0 then
        return FN.pushItemsFromStorage(targetName, itemName, remain)
    end
    return true
end

function FN.pushBatchFromStorage(requests)
    if not requests or #requests == 0 then return true end
    if uiState.mode == "run" and FN.pollRunEvents() then return false end
    if #requests == 1 and #STORAGES <= 1 then
        return FN.pushItemsFromStorage(requests[1].target, requests[1].item, requests[1].count)
    end

    local avail = FN.snapshotStorageAvail()
    local movedByReq = {}
    local pushTasks = {}

    for rIdx, req in ipairs(requests) do
        movedByReq[rIdx] = 0
        local remain = req.count or 0
        for sIdx = 1, #STORAGES do
            if remain <= 0 then break end
            local sMap = avail[sIdx]
            if sMap then
                for slot, entry in pairs(sMap) do
                    if remain <= 0 then break end
                    if entry.name == req.item and entry.count > 0 then
                        local take = math.min(remain, entry.count)
                        entry.count = entry.count - take
                        remain = remain - take
                        local pStor, pSlot, pTarget, pTake, pItem, idx = STORAGES[sIdx], slot, req.target, take, req.item, rIdx
                        table.insert(pushTasks, function()
                            local okP, moved = pcall(pStor.wrap.pushItems, pTarget, pSlot, pTake)
                            moved = (okP and moved) or 0
                            if moved > 0 then
                                movedByReq[idx] = movedByReq[idx] + moved
                                FN.adjustItemSnap(pItem, -moved)
                            end
                        end)
                    end
                end
            end
        end
    end

    FN.parallelRun(pushTasks)

    -- 兜底补推（处理快照与推送之间的极短变动）
    for rIdx, req in ipairs(requests) do
        local short = (req.count or 0) - (movedByReq[rIdx] or 0)
        if short > 0 then
            if not FN.pushItemsFromStorage(req.target, req.item, short) then
                return false
            end
        end
    end
    return true
end

function FN.buildStorageAffinityMap()
    local hasMap = {}
    if #STORAGES == 0 then return hasMap end
    local lists = {}
    local tasks = {}
    for idx, st in ipairs(STORAGES) do
        table.insert(tasks, function()
            local sOk, sList = pcall(st.wrap.list)
            if sOk and sList then lists[idx] = sList end
        end)
    end
    FN.parallelRun(tasks)
    for idx, st in ipairs(STORAGES) do
        local sList = lists[idx]
        if sList then
            local seen = {}
            for _, sItem in pairs(sList) do
                if sItem and sItem.name and not seen[sItem.name] then
                    seen[sItem.name] = true
                    if not hasMap[sItem.name] then hasMap[sItem.name] = {} end
                    table.insert(hasMap[sItem.name], st)
                end
            end
        end
    end
    return hasMap
end

function FN.pullAllToStorage(fromName, fromWrap, destItemName, preList, storageHasMap)
    if not fromWrap or not fromWrap.list or not fromWrap.pushItems then return 0 end
    local list = preList
    if list == nil then
        local ok, l = pcall(fromWrap.list)
        if not ok or not l then return 0 end
        list = l
    end
    if next(list) == nil then return 0 end

    local useChest = (not uiState.autoActive) and (destItemName ~= nil) and (uiState.outputDest == "chest") and FN.hasOutputChest()
    local slots = {}
    local needStorageScan = false
    for slot, item in pairs(list) do
        if item and item.name and (item.count or 0) > 0 then
            local toChest = useChest and (item.name == destItemName)
            if not toChest then needStorageScan = true end
            table.insert(slots, { slot = slot, item = item, toChest = toChest, moved = 0 })
        end
    end
    if #slots == 0 then return 0 end

    local hasMap = storageHasMap
    if needStorageScan and not hasMap then
        hasMap = FN.buildStorageAffinityMap()
    end

    -- 第一轮：所有槽位并发推向首选目标（出货箱或已有同类物品的仓库）
    local firstTasks = {}
    for _, entry in ipairs(slots) do
        local e = entry
        if e.toChest then
            table.insert(firstTasks, function()
                e.moved = e.moved + (fromWrap.pushItems(outputChest.name, e.slot) or 0)
            end)
        else
            local prefList = hasMap and hasMap[e.item.name]
            local firstTarget = (prefList and prefList[1]) or STORAGES[1]
            if firstTarget then
                e.firstTriedName = firstTarget.name
                table.insert(firstTasks, function()
                    e.moved = e.moved + (fromWrap.pushItems(firstTarget.name, e.slot) or 0)
                end)
            end
        end
    end
    FN.parallelRun(firstTasks)

    -- 第二轮：仅对未完全推空的槽位执行补推与满仓等待兜底
    local grandTotal = 0
    for _, e in ipairs(slots) do
        local slot, item = e.slot, e.item
        local movedTotal = e.moved
        if e.toChest then
            while movedTotal < item.count and not uiState.stopRequested do
                FN.setStatus("Output Chest Full!", true)
                FN.speak("出货箱已满，请及时取走成品")
                FN.smartSleep(1)
                movedTotal = movedTotal + (fromWrap.pushItems(outputChest.name, slot) or 0)
            end
        else
            if movedTotal < item.count and hasMap and hasMap[item.name] then
                for _, st in ipairs(hasMap[item.name]) do
                    if st.name ~= e.firstTriedName then
                        movedTotal = movedTotal + (fromWrap.pushItems(st.name, slot) or 0)
                        if movedTotal >= item.count then break end
                    end
                end
            end
            if movedTotal < item.count then
                for _, st in ipairs(STORAGES) do
                    movedTotal = movedTotal + (fromWrap.pushItems(st.name, slot) or 0)
                    if movedTotal >= item.count then break end
                end
            end
            while movedTotal < item.count and not uiState.stopRequested do
                FN.setStatus("Storage Full!", true)
                FN.speak("仓库已满，请及时清理空间")
                FN.smartSleep(1)
                for _, st in ipairs(STORAGES) do
                    movedTotal = movedTotal + (fromWrap.pushItems(st.name, slot) or 0)
                    if movedTotal >= item.count then break end
                end
            end
            if movedTotal > 0 then FN.adjustItemSnap(item.name, movedTotal) end
        end
        grandTotal = grandTotal + movedTotal
    end
    return grandTotal
end

function FN.pushFluidToTarget(targetName, targetWrap, fluidName, amountMb, checkExisting)
    local need = amountMb
    if checkExisting and targetWrap and targetWrap.tanks then
        local ok, tList = pcall(targetWrap.tanks)
        if ok and tList then
            for _, t in pairs(tList) do
                if t.name == fluidName then
                    need = math.max(0, need - (t.amount or 0))
                elseif (t.amount or 0) > 0 then
                    return false, "Wrong fluid in machine!"
                end
            end
        end
    end
    if need <= 0 then return true end
    if FN.countFluid(fluidName) < need then
        return false, "Need Fluid: " .. shortName(fluidName)
    end

    local remain = need
    for _, tk in ipairs(TANKS) do
        if remain <= 0 then break end
        local ok, tList = pcall(tk.wrap.tanks)
        if ok and tList then
            for _, t in pairs(tList) do
                if t.name == fluidName and (t.amount or 0) > 0 then
                    local moved = tk.wrap.pushFluid(targetName, remain, fluidName) or 0
                    remain = remain - moved
                    if remain <= 0 then break end
                end
            end
        end
    end
    local movedMb = need - remain
    if movedMb > 0 then FN.adjustFluidSnap(fluidName, -movedMb) end
    return remain == 0, remain > 0 and "Fluid push failed!" or nil
end

local lastFuelTime = {
    mix     = { heated = -999, superheated = -999 },
    compact = { heated = -999, superheated = -999 }
}

function FN.ensureBurnerHeat(stationKey, heatLevel)
    if not heatLevel then return true end
    local st = STATIONS[stationKey]
    if not st or not st.feeder then return true end

    local now = os.clock()
    local timers = lastFuelTime[stationKey]

    if CONFIG.USE_BURNER_FLUID then
        if heatLevel == "heated" then
            if (now - timers.heated) < 60 then return true end
            FN.setStatus("Fueling Burner (Fluid)...")
            local ok, err = FN.pushFluidToTarget(st.feederName, st.feeder, CONFIG.BURNER_FLUID, CONFIG.BURNER_FLUID_MB, false)
            if ok then
                timers.heated = os.clock()
                return true
            end
            FN.setStatus(err or "Low Burner Fluid!")
            FN.speak("烈焰人岩浆燃料不足")
            return false
        elseif heatLevel == "superheated" then
            FN.setStatus("Need Superheat (Cake)!")
            FN.speak("需要超级加热燃料")
            return false
        end
        return true
    end

    if heatLevel == "heated" then
        if (now - timers.heated) < 60 or (now - timers.superheated) < 120 then return true end
        FN.setStatus("Fueling Burner (Coal)...")
        if FN.pushItemsFromStorage(st.feederName, CONFIG.FUEL_HEATED, 1) then
            local waited = 0
            while next(st.feeder.list()) ~= nil and waited < 3 and not uiState.stopRequested do
                FN.smartSleep(CONFIG.POLL_INTERVAL)
                waited = waited + CONFIG.POLL_INTERVAL
            end
            if uiState.stopRequested then return false end
            timers.heated = os.clock()
            return true
        end
        FN.setStatus("Low Fuel: Coal!")
        FN.speak("烈焰人煤炭燃料不足")
        return false
    elseif heatLevel == "superheated" then
        if (now - timers.superheated) < 120 then return true end
        FN.setStatus("Superheating Burner...")
        if FN.pushItemsFromStorage(st.feederName, CONFIG.FUEL_SUPERHEATED, 1) then
            local waited = 0
            while next(st.feeder.list()) ~= nil and waited < 3 and not uiState.stopRequested do
                FN.smartSleep(CONFIG.POLL_INTERVAL)
                waited = waited + CONFIG.POLL_INTERVAL
            end
            if uiState.stopRequested then return false end
            timers.superheated = os.clock()
            return true
        end
        FN.setStatus("Low Fuel: Blaze Cake!")
        FN.speak("烈焰人蛋糕不足")
        return false
    end
    return true
end

function FN.collectStationInventories(st, outList, seen)
    if not st then return end
    local function addInv(name, wrap)
        if not wrap or not wrap.list or not wrap.pushItems then return end
        local key = name or tostring(wrap)
        if seen then
            if seen[key] then return end
            seen[key] = true
        end
        table.insert(outList, { name = name, wrap = wrap })
    end
    addInv(st.depotName, st.depot)
    addInv(st.toolName, st.tool)
    addInv(st.basinName, st.basin)
    addInv(st.inName, st.inWrap)
    addInv(st.outName, st.outWrap)
    if st.grid then
        for r = 1, 5 do
            if st.grid[r] then
                for c = 1, 5 do
                    local cell = st.grid[r][c]
                    if cell and cell.wrap then
                        addInv(cell.name, cell.wrap)
                    end
                end
            end
        end
    end
end

function FN.cleanInventoryList(invs)
    if not invs or #invs == 0 then return 0 end
    -- 1. 并发扫描所有待清理工位容器
    local nonEmpty = {}
    local scanTasks = {}
    for _, inv in ipairs(invs) do
        local target = inv
        table.insert(scanTasks, function()
            local ok, list = pcall(target.wrap.list)
            if ok and list and next(list) ~= nil then
                table.insert(nonEmpty, { name = target.name, wrap = target.wrap, list = list })
            end
        end)
    end
    FN.parallelRun(scanTasks)
    if #nonEmpty == 0 then return 0 end

    -- 2. 一次性并发构建仓库同类归档映射，再并发抽回所有非空工位
    local hasMap = FN.buildStorageAffinityMap()
    local rescued = 0
    local pullTasks = {}
    for _, itemInv in ipairs(nonEmpty) do
        local target = itemInv
        table.insert(pullTasks, function()
            rescued = rescued + (FN.pullAllToStorage(target.name, target.wrap, nil, target.list, hasMap) or 0)
        end)
    end
    FN.parallelRun(pullTasks)
    return rescued
end

function FN.cleanSingleStation(st)
    if not st then return 0 end
    local invs = {}
    FN.collectStationInventories(st, invs, {})
    return FN.cleanInventoryList(invs)
end

function FN.cleanAllStations()
    FN.setStatus("Cleaning stations...")
    local invs = {}
    local seen = {}
    for _, st in pairs(STATIONS) do
        FN.collectStationInventories(st, invs, seen)
    end
    return FN.cleanInventoryList(invs)
end

-- 取消生产后两段式彻底吸出：立刻吸出 + 等待正在下落/加工中的物品落位后二次吸出
function FN.evacuateOnCancel()
    uiState.subTask = tr("Evacuating...", "吸出工位残留")
    uiState.progress = tr("Pass 1/2", "第1次清理")
    FN.setStatus("Evacuating stations...")
    local rescued = FN.cleanAllStations()
    uiState.progress = tr("Waiting drop...", "等待残留落位")
    FN.drawUI(true)
    FN.smartSleep(0.8, true)
    uiState.progress = tr("Pass 2/2", "第2次清理")
    rescued = rescued + FN.cleanAllStations()
    FN.refreshVaultIndex()
    if rescued > 0 then
        FN.setToast(string.format("%s x%d", tr("Cancelled, evacuated", "已取消生产，吸出残留"), rescued), 3.5, "warn")
        FN.speak(string.format("生产已取消，已吸出%d个残留物品", rescued), true)
    else
        FN.setToast(tr("Cancelled, all stations clean", "已取消生产，工位已清空"), 3, "warn")
        FN.speak("生产已取消，工位已清空", true)
    end
    return rescued
end

-- [7. 递归嵌套合成与 16x 批量计算]
function FN.getRecipeRequirements(rec)
    local reqItems = {}
    local reqFluids = {}

    local function addI(id, cnt) reqItems[id] = (reqItems[id] or 0) + cnt end
    local function addF(id, mb)  reqFluids[id] = (reqFluids[id] or 0) + mb end

    if rec.kind == "sequence" then
        addI(rec.base, 1)
        for _ = 1, rec.loops do
            for _, step in ipairs(rec.steps) do
                if step.type == "deploy" then addI(step.item, 1)
                elseif step.type == "spout" then addF(step.fluid, step.amount) end
            end
        end
    else
        if rec.inputs then
            for _, inp in ipairs(rec.inputs) do addI(inp[1], inp[2]) end
        end
        if rec.fluids then
            for _, fl in ipairs(rec.fluids) do addF(fl[1], fl[2]) end
        end
    end
    return reqItems, reqFluids
end

-- 零外设延迟递归「缺料树」预检（基于内存缓存 itemCounts 与 fluidList）
diagnoseRecipeCached = function(rec, wantItems, compactMode)
    local outPer = math.max(1, rec.outCount or 1)
    wantItems = math.max(outPer, wantItems or outPer)
    local wantTimes = math.ceil(wantItems / outPer)

    local function makeFluidMap()
        local fm = {}
        for _, f in ipairs(uiState.fluidList or {}) do
            fm[f.id] = (fm[f.id] or 0) + (f.amount or 0)
        end
        return fm
    end

    local function simCan(r, times, vItems, vFluids, stack, missI, missF, subs)
        if getMissingStation(r) then return false end
        if stack[r.output] then return false end
        stack[r.output] = true
        local reqI, reqF = FN.getRecipeRequirements(r)
        local okAll = true

        for flId, mb in pairs(reqF) do
            local need = mb * times
            local have = vFluids[flId] or 0
            if have < need then
                okAll = false
                if missF then missF[flId] = (missF[flId] or 0) + (need - have) end
                vFluids[flId] = 0
            else
                vFluids[flId] = have - need
            end
        end

        for itemId, cnt in pairs(reqI) do
            local need = cnt * times
            local have = vItems[itemId]
            if have == nil then have = uiState.itemCounts[itemId] or 0 end
            if have < need then
                local deficit = need - have
                vItems[itemId] = 0
                local subRec = RECIPE_BY_OUTPUT[itemId]
                if subRec and (not getMissingStation(subRec)) and (not stack[subRec.output]) then
                    local subOut = math.max(1, subRec.outCount or 1)
                    local subTimes = math.ceil(deficit / subOut)
                    if subs then subs[subRec.name] = (subs[subRec.name] or 0) + (subTimes * subOut) end
                    if not simCan(subRec, subTimes, vItems, vFluids, stack, missI, missF, subs) then
                        okAll = false
                    end
                    vItems[itemId] = (subTimes * subOut) - deficit
                else
                    okAll = false
                    if missI then missI[itemId] = (missI[itemId] or 0) + deficit end
                end
            else
                vItems[itemId] = have - need
            end
        end

        stack[r.output] = nil
        return okAll
    end

    -- 二分查找最多可做次数（上限 64 轮，防卡顿）
    local maxTimes = 0
    local lo, hi = 1, math.max(64, wantTimes)
    if simCan(rec, 1, {}, makeFluidMap(), {}) then
        maxTimes = 1
        lo = 2
        while lo <= hi do
            local mid = math.floor((lo + hi) / 2)
            if simCan(rec, mid, {}, makeFluidMap(), {}) then
                maxTimes = mid
                lo = mid + 1
            else
                hi = mid - 1
            end
        end
    end

    local missI, missF, subs = {}, {}, {}
    local okTarget = simCan(rec, wantTimes, {}, makeFluidMap(), {}, missI, missF, subs)

    local mEntries = {}
    for id, cnt in pairs(missI) do
        table.insert(mEntries, { text = FN.itemDisplayName(id) .. "x" .. tostring(cnt), id = id, qty = cnt, isFluid = false })
    end
    for id, mb in pairs(missF) do
        table.insert(mEntries, { text = FN.fluidDisplayName(id) .. tostring(mb) .. "mB", id = id, qty = mb, isFluid = true })
    end
    table.sort(mEntries, function(a, b) return a.text < b.text end)
    local mParts = {}
    for _, e in ipairs(mEntries) do table.insert(mParts, e.text) end
    local firstMiss = mEntries[1]

    local sParts = {}
    if not compactMode then
        for nm, cnt in pairs(subs) do
            table.insert(sParts, recLabel(nm) .. "x" .. tostring(cnt))
        end
        table.sort(sParts)
    end

    return {
        ok           = okTarget,
        wantItems    = wantTimes * outPer,
        maxItems     = maxTimes * outPer,
        missText     = table.concat(mParts, " "),
        missFirstId  = firstMiss and firstMiss.id or nil,
        missFirstQty = firstMiss and firstMiss.qty or nil,
        missIsFluid  = firstMiss and firstMiss.isFluid or false,
        subText      = table.concat(sParts, " ")
    }
end

function FN.jumpToItemTarget(itemId, wantQty, isFluid)
    if not itemId or itemId == "" then return false end
    if isFluid then
        uiState.mode = "vault"
        uiState.vaultSubTab = "fluids"
        uiState.vaultSearching = false
        FN.refreshFluidTelemetry()
        FN.setToast(tr("Missing fluid: ", "缺流体: ") .. FN.fluidDisplayName(itemId), 2.5)
        return true
    end
    local targetIdx = nil
    for idx, r in ipairs(RECIPES) do
        if r.output == itemId then
            targetIdx = idx
            if not getMissingStation(r) then break end
        end
    end
    if targetIdx then
        uiState.mode = "menu"
        uiState.filter = "all"
        uiState.recipeModFilter = "all"
        uiState.recipeSubCat = nil
        uiState.searchQuery = ""
        uiState.searching = false
        uiState.onlyCraftable = false
        uiState.selectedIdx = targetIdx
        if wantQty and wantQty > 0 then
            uiState.targetStock = wantQty
        end
        local filtered = getFilteredRecipes()
        local pos = 1
        for i, e in ipairs(filtered) do
            if e.idx == targetIdx then pos = i break end
        end
        local _, curH = term.getSize()
        if monitor then _, curH = monitor.getSize() end
        local listRows = math.max(3, curH - 8)
        uiState.page = math.floor((pos - 1) / listRows) + 1
        local r = RECIPES[targetIdx]
        local qTxt = (wantQty and wantQty > 0) and (" x" .. tostring(wantQty)) or ""
        FN.setToast(tr("Jump -> ", "跳转配方: ") .. recLabel(r) .. qTxt, 2.5)
        return true
    end
    -- 无合成配方：跳转到全仓检索并直接定位该原料
    uiState.mode = "vault"
    uiState.vaultSubTab = "storage"
    uiState.vaultModFilter = "all"
    uiState.vaultSubCat = nil
    uiState.vaultSearching = false
    uiState.vaultSearch = FN.itemDisplayName(itemId)
    uiState.vaultSelId = itemId
    uiState.vaultPage = 1
    FN.refreshVaultIndex()
    FN.setToast(tr("No recipe -> Vault: ", "无配方，已查仓: ") .. FN.itemDisplayName(itemId), 2.5)
    return true
end

function FN.canCraftVirtual(rec, times, vItems, vFluids, stack)
    if getMissingStation(rec) then return false, "No " .. getMissingStation(rec) end
    if stack[rec.output] then return false, "Cycle: " .. shortName(rec.output) end
    stack[rec.output] = true

    local reqItems, reqFluids = FN.getRecipeRequirements(rec)
    for flId, mb in pairs(reqFluids) do
        local needMb = mb * times
        if vFluids[flId] == nil then vFluids[flId] = FN.countFluid(flId) end
        if vFluids[flId] < needMb then
            stack[rec.output] = nil
            return false, "Fluid: " .. shortName(flId)
        end
        vFluids[flId] = vFluids[flId] - needMb
    end

    for itemId, cnt in pairs(reqItems) do
        local need = cnt * times
        if vItems[itemId] == nil then vItems[itemId] = countItem(itemId) end
        if vItems[itemId] < need then
            local deficit = need - vItems[itemId]
            local subRec = RECIPE_BY_OUTPUT[itemId]
            if not subRec or getMissingStation(subRec) then
                stack[rec.output] = nil
                return false, shortName(itemId)
            end
            local subTimes = math.ceil(deficit / subRec.outCount)
            local ok, miss = FN.canCraftVirtual(subRec, subTimes, vItems, vFluids, stack)
            if not ok then
                stack[rec.output] = nil
                return false, miss
            end
            vItems[itemId] = vItems[itemId] + subTimes * subRec.outCount
        end
        vItems[itemId] = vItems[itemId] - need
    end

    stack[rec.output] = nil
    return true, nil
end

function FN.getStationBatchLimit(rec)
    if rec.kind == "sequence" or rec.kind == "craft" then return 1 end
    local maxB = math.max(1, CONFIG.BATCH_SIZE or 16)
    maxB = math.min(maxB, math.max(1, math.floor(64 / (rec.outCount or 1))))
    if rec.inputs then
        for _, inp in ipairs(rec.inputs) do
            if inp[2] and inp[2] > 0 then
                maxB = math.min(maxB, math.max(1, math.floor(64 / inp[2])))
            end
        end
    end
    if (rec.kind == "mix" or rec.kind == "compact") and rec.fluids then
        for _, fl in ipairs(rec.fluids) do
            if fl[2] and fl[2] > 0 then
                maxB = math.min(maxB, math.max(1, math.floor(1000 / fl[2])))
            end
        end
    end
    return maxB
end

function FN.getPlanningBatchLimit(rec)
    local maxB = math.max(1, CONFIG.BATCH_SIZE or 16)
    if rec.kind == "sequence" or rec.kind == "craft" then return maxB end
    return FN.getStationBatchLimit(rec)
end

function FN.findMaxCraftableBatch(rec, desiredBatch)
    local maxTry = math.max(1, math.min(desiredBatch, FN.getPlanningBatchLimit(rec)))
    local ok, miss = FN.canCraftVirtual(rec, maxTry, {}, {}, {})
    if ok then return maxTry, nil end
    if maxTry == 1 then return 0, miss end

    local lo, hi, best = 1, maxTry - 1, 0
    while lo <= hi do
        local mid = math.floor((lo + hi) / 2)
        if FN.canCraftVirtual(rec, mid, {}, {}, {}) then
            best = mid
            lo = mid + 1
        else
            hi = mid - 1
        end
    end
    if best > 0 then return best, nil end
    local _, miss1 = FN.canCraftVirtual(rec, 1, {}, {}, {})
    return 0, miss1
end

-- [8. 各工位执行引擎]
function FN.getDepotSignature(depotWrap)
    local ok, list = pcall(depotWrap.list)
    if not ok or not list then return "" end
    local parts = {}
    for slot, item in pairs(list) do
        table.insert(parts, slot .. ":" .. item.name .. ":" .. item.count .. ":" .. tostring(item.nbt or ""))
    end
    table.sort(parts)
    return table.concat(parts, "|")
end

function FN.waitDepotChange(depotWrap, oldSig, timeout)
    local waited = 0
    while waited < (timeout or 15) and not FN.pollRunEvents() do
        local curSig = FN.getDepotSignature(depotWrap)
        if curSig ~= oldSig and curSig ~= "" then return true end
        FN.smartSleep(CONFIG.POLL_INTERVAL)
        waited = waited + CONFIG.POLL_INTERVAL
    end
    return false
end

function FN.waitDepotInputDone(depotWrap, inItem, timeout, onTick)
    local waited = 0
    while waited < (timeout or 25) and not FN.pollRunEvents() do
        if onTick then onTick() end
        local ok, list = pcall(depotWrap.list)
        if ok and list then
            local hasInput = false
            local hasAny = false
            for _, item in pairs(list) do
                hasAny = true
                if item.name == inItem then hasInput = true end
            end
            if hasAny and not hasInput then return true end
        end
        FN.smartSleep(CONFIG.POLL_INTERVAL)
        waited = waited + CONFIG.POLL_INTERVAL
    end
    return false
end

function FN.pulseCrafterRedstone()
    local side = CONFIG.CRAFTER_REDSTONE_SIDE
    if not side or side == "" then return end
    local relay = FN.wrapOpt(CONFIG.CRAFTER_REDSTONE_RELAY)
    if relay and relay.setOutput then
        pcall(relay.setOutput, side, true)
        FN.smartSleep(0.25)
        pcall(relay.setOutput, side, false)
    elseif redstone and redstone.setOutput then
        pcall(redstone.setOutput, side, true)
        FN.smartSleep(0.25)
        pcall(redstone.setOutput, side, false)
    end
end

function FN.executeSingleRecipe(rec, batch, isTopLevel)
    batch = math.max(1, batch or 1)
    uiState.currentBatch = batch
    local bTag = batch > 1 and (" x" .. batch) or ""
    uiState.subTask = recLabel(rec) .. bTag
    local destItem = isTopLevel and rec.output or nil
    FN.drawUI()

    if rec.kind == "press" or rec.kind == "spout" or rec.kind == "wash"
       or rec.kind == "smelt" or rec.kind == "smoke" or rec.kind == "haunt" then
        local st = STATIONS[rec.kind]
        local spoutFluid, spoutNeed = nil, 0
        if rec.kind == "spout" and rec.fluids and rec.fluids[1] then
            spoutFluid = rec.fluids[1][1]
            spoutNeed  = rec.fluids[1][2]
            uiState.progress = "Fluid " .. shortName(spoutFluid) .. bTag
            FN.setStatus("Pushing Fluid...")
            local initMb = math.min(1000, spoutNeed * batch)
            local ok, err = FN.pushFluidToTarget(st.spoutName, st.spout, spoutFluid, initMb, true)
            if not ok then FN.setStatus(err or "Fluid Error") return false end
        end

        local inItem = rec.inputs[1][1]
        uiState.progress = rec.kind .. " " .. shortName(inItem) .. bTag
        FN.setStatus(rec.kind == "spout" and "Spouting..." or "Processing...")
        if not FN.pushItemsFromStorage(st.depotName, inItem, batch) then return false end

        if batch == 1 then
            local oldSig = FN.getDepotSignature(st.depot)
            FN.waitDepotChange(st.depot, oldSig, 20)
        else
            local onTick = nil
            if spoutFluid then
                onTick = function()
                    FN.pushFluidToTarget(st.spoutName, st.spout, spoutFluid, math.min(1000, spoutNeed * 2), true)
                end
            end
            FN.waitDepotInputDone(st.depot, inItem, 20 + batch * 2.5, onTick)
        end
        if uiState.stopRequested then
            FN.pullAllToStorage(st.depotName, st.depot, nil)
            return false
        end
        FN.smartSleep(0.15)
        FN.pullAllToStorage(st.depotName, st.depot, uiState.stopRequested and nil or destItem)
        return not uiState.stopRequested

    elseif rec.kind == "deploy" then
        local st = STATIONS.deploy
        uiState.progress = "Deploy " .. shortName(rec.held) .. bTag
        FN.setStatus("Deploying...")
        local oldSig = nil
        if batch > 1 then
            local okBatch = FN.pushBatchFromStorage({
                { target = st.depotName, item = rec.base, count = batch },
                { target = st.toolName,  item = rec.held, count = batch }
            })
            if not okBatch then
                FN.cleanSingleStation(st)
                return false
            end
        else
            if not FN.pushItemsFromStorage(st.depotName, rec.base, batch) then return false end
            oldSig = FN.getDepotSignature(st.depot)
            if not FN.pushItemsFromStorage(st.toolName, rec.held, batch) then
                FN.pullAllToStorage(st.depotName, st.depot)
                return false
            end
        end
        if batch == 1 then
            FN.waitDepotChange(st.depot, oldSig, 10)
        else
            FN.waitDepotInputDone(st.depot, rec.base, 10 + batch * 1.5)
        end
        if uiState.stopRequested then
            FN.pullAllToStorage(st.toolName, st.tool, nil)
            FN.pullAllToStorage(st.depotName, st.depot, nil)
            return false
        end
        FN.smartSleep(0.1)
        FN.pullAllToStorage(st.toolName, st.tool)
        FN.pullAllToStorage(st.depotName, st.depot, uiState.stopRequested and nil or destItem)
        return not uiState.stopRequested

    elseif rec.kind == "mix" or rec.kind == "compact" then
        local st = STATIONS[rec.kind]
        if rec.heat then
            if not FN.ensureBurnerHeat(rec.kind, rec.heat) then return false end
        end
        if rec.fluids and #rec.fluids > 0 then
            if #rec.fluids == 1 then
                local fl = rec.fluids[1]
                local ok, err = FN.pushFluidToTarget(st.basinName, st.basin, fl[1], fl[2] * batch, true)
                if not ok then FN.setStatus(err or "Basin Fluid Err") return false end
            else
                local flErr = nil
                local flTasks = {}
                for _, fl in ipairs(rec.fluids) do
                    local fId, fAmt = fl[1], fl[2] * batch
                    table.insert(flTasks, function()
                        local ok, err = FN.pushFluidToTarget(st.basinName, st.basin, fId, fAmt, true)
                        if not ok and not flErr then flErr = err or "Basin Fluid Err" end
                    end)
                end
                FN.parallelRun(flTasks)
                if flErr then FN.setStatus(flErr) return false end
            end
        end
        uiState.progress = rec.kind .. " basin" .. bTag
        FN.setStatus("Loading Basin...")
        local basinReqs = {}
        for _, inp in ipairs(rec.inputs or {}) do
            table.insert(basinReqs, { target = st.basinName, item = inp[1], count = inp[2] * batch })
        end
        if not FN.pushBatchFromStorage(basinReqs) then
            FN.pullAllToStorage(st.basinName, st.basin)
            return false
        end
        FN.setStatus("Waiting Basin...")
        local waited = 0
        local done = false
        local expectedOut = (rec.outCount or 1) * batch
        local maxWait = 25 + batch * 2
        while waited < maxWait and not FN.pollRunEvents() do
            local ok, list = pcall(st.basin.list)
            if ok and list then
                local outCnt = 0
                for _, item in pairs(list) do
                    if item.name == rec.output then outCnt = outCnt + item.count end
                end
                if outCnt >= expectedOut then done = true break end
            end
            FN.smartSleep(CONFIG.POLL_INTERVAL)
            waited = waited + CONFIG.POLL_INTERVAL
        end
        if uiState.stopRequested then
            FN.pullAllToStorage(st.basinName, st.basin, nil)
            return false
        end
        FN.smartSleep(0.15)
        FN.pullAllToStorage(st.basinName, st.basin, uiState.stopRequested and nil or destItem)
        return done and not uiState.stopRequested

    elseif rec.kind == "crush" or rec.kind == "saw" then
        local st = STATIONS[rec.kind]
        local inItem = rec.inputs[1][1]
        FN.pullAllToStorage(st.outName, st.outWrap)

        uiState.progress = rec.kind .. " " .. shortName(inItem) .. bTag
        FN.setStatus("Feeding " .. rec.kind .. "...")
        if not FN.pushItemsFromStorage(st.inName, inItem, batch) then return false end

        local waited = 0
        local collectedOut = 0
        local gotAny = false
        local expectedOut = (rec.outCount or 1) * batch
        local idleTime = 0
        local maxWait = 30 + batch * 3

        while waited < maxWait and not FN.pollRunEvents() do
            local ok, list = pcall(st.outWrap.list)
            if ok and list and next(list) ~= nil then
                gotAny = true
                idleTime = 0
                for _, item in pairs(list) do
                    if item.name == rec.output then collectedOut = collectedOut + item.count end
                end
                FN.pullAllToStorage(st.outName, st.outWrap, destItem)
                uiState.progress = string.format("%s %d/%d", rec.kind, collectedOut, expectedOut)
                FN.drawUI()
                if collectedOut >= expectedOut then
                    FN.smartSleep(0.35)
                    FN.pullAllToStorage(st.outName, st.outWrap, destItem)
                    break
                end
            else
                local inputEmpty = true
                if st.inWrap and st.inWrap.list then
                    local iOk, iList = pcall(st.inWrap.list)
                    if iOk and iList and next(iList) ~= nil then inputEmpty = false end
                end
                if gotAny and inputEmpty then
                    idleTime = idleTime + CONFIG.POLL_INTERVAL
                    if idleTime >= 3.5 then break end
                end
            end
            FN.smartSleep(CONFIG.POLL_INTERVAL)
            waited = waited + CONFIG.POLL_INTERVAL
        end
        if uiState.stopRequested then
            if st.inWrap then FN.pullAllToStorage(st.inName, st.inWrap, nil) end
            if st.outWrap then FN.pullAllToStorage(st.outName, st.outWrap, nil) end
            return false
        end
        return gotAny

    elseif rec.kind == "sequence" then
        local firstStep = rec.steps[1]
        local curStation = firstStep.type
        local curDepotName = STATIONS[curStation].depotName
        local curDepotWrap = STATIONS[curStation].depot

        uiState.progress = "Base " .. shortName(rec.base)
        FN.setStatus("Placing Base...")
        -- 整轮序列装配共享一次并发仓库槽位快照，并预注单流体注液器，避免每步反复全仓扫描
        local seqAvail = FN.snapshotStorageAvail()
        local prefillSpoutFluid, prefillSpoutAmt = nil, 0
        if firstStep.type ~= "spout" and STATIONS.spout and STATIONS.spout.spout then
            local uniqueFl = {}
            for _, step in ipairs(rec.steps) do
                if step.type == "spout" and step.fluid then
                    uniqueFl[step.fluid] = (uniqueFl[step.fluid] or 0) + (step.amount or 0) * (rec.loops or 1)
                end
            end
            local flCnt = 0
            for fId, fTot in pairs(uniqueFl) do
                flCnt = flCnt + 1
                prefillSpoutFluid, prefillSpoutAmt = fId, math.min(1000, fTot)
            end
            if flCnt ~= 1 then prefillSpoutFluid = nil end
        end

        local baseOk = false
        if prefillSpoutFluid and prefillSpoutAmt > 0 then
            FN.parallelRun({
                function() baseOk = FN.pushFromAvail(seqAvail, curDepotName, rec.base, 1) end,
                function() FN.pushFluidToTarget(STATIONS.spout.spoutName, STATIONS.spout.spout, prefillSpoutFluid, prefillSpoutAmt, true) end
            })
        else
            baseOk = FN.pushFromAvail(seqAvail, curDepotName, rec.base, 1)
        end
        if not baseOk then return false end

        for r = 1, rec.loops do
            for s, step in ipairs(rec.steps) do
                if uiState.stopRequested then
                    FN.pullAllToStorage(curDepotName, curDepotWrap)
                    return false
                end
                local targetSt = STATIONS[step.type]
                if step.type ~= curStation then
                    local ok, list = pcall(curDepotWrap.list)
                    if ok and list then
                        for slot, _ in pairs(list) do
                            curDepotWrap.pushItems(targetSt.depotName, slot)
                        end
                    end
                    curStation = step.type
                    curDepotName = targetSt.depotName
                    curDepotWrap = targetSt.depot
                end

                local oldSig = FN.getDepotSignature(curDepotWrap)
                uiState.progress = string.format("R%d/%d S%d/%d %s", r, rec.loops, s, #rec.steps, step.type)
                FN.setStatus("Sequencing...")

                if step.type == "deploy" then
                    if not FN.pushFromAvail(seqAvail, targetSt.toolName, step.item, 1) then
                        FN.pullAllToStorage(curDepotName, curDepotWrap)
                        return false
                    end
                    FN.waitDepotChange(curDepotWrap, oldSig, 10)
                    FN.pullAllToStorage(targetSt.toolName, targetSt.tool)
                elseif step.type == "press" then
                    FN.waitDepotChange(curDepotWrap, oldSig, 10)
                elseif step.type == "spout" then
                    local ok, err = FN.pushFluidToTarget(targetSt.spoutName, targetSt.spout, step.fluid, step.amount, true)
                    if not ok then
                        FN.setStatus(err or "Spout Fluid Err")
                        FN.pullAllToStorage(curDepotName, curDepotWrap)
                        return false
                    end
                    FN.waitDepotChange(curDepotWrap, oldSig, 12)
                end
            end
        end

        if uiState.stopRequested then
            FN.pullAllToStorage(curDepotName, curDepotWrap, nil)
            return false
        end
        FN.smartSleep(0.15)
        local gotSuccess = false
        local ok, list = pcall(curDepotWrap.list)
        if ok and list then
            for _, item in pairs(list) do
                if item.name == rec.output then gotSuccess = true end
            end
        end
        FN.pullAllToStorage(curDepotName, curDepotWrap, uiState.stopRequested and nil or destItem)
        return gotSuccess and not uiState.stopRequested

    elseif rec.kind == "craft" then
        local st = STATIONS.craft
        FN.cleanSingleStation(st)
        uiState.progress = string.format("5x5 (%d slots)", #(rec.grid or {}))
        FN.setStatus("Crafting 5x5...")
        local craftReqs = {}
        for _, cell in ipairs(rec.grid or {}) do
            local slotObj = st.grid[cell.row] and st.grid[cell.row][cell.col]
            if not slotObj then
                FN.cleanSingleStation(st)
                return false
            end
            table.insert(craftReqs, { target = slotObj.name, item = cell.item, count = 1 })
        end
        if not FN.pushBatchFromStorage(craftReqs) then
            FN.cleanSingleStation(st)
            return false
        end
        FN.pulseCrafterRedstone()
        local waited = 0
        local gotOut = false
        while waited < 25 and not FN.pollRunEvents() do
            local ok, list = pcall(st.outWrap.list)
            if ok and list and next(list) ~= nil then
                gotOut = true
                break
            end
            FN.smartSleep(CONFIG.POLL_INTERVAL)
            waited = waited + CONFIG.POLL_INTERVAL
        end
        if uiState.stopRequested then
            FN.cleanSingleStation(st)
            return false
        end
        FN.smartSleep(0.2)
        FN.pullAllToStorage(st.outName, st.outWrap, uiState.stopRequested and nil or destItem)
        return gotOut and not uiState.stopRequested
    end

    return false
end

function FN.craftRecursive(rec, times, isTopLevel, onChunkDone)
    times = math.max(1, times or 1)
    if FN.pollRunEvents() then return 0 end

    local reqItems, _ = FN.getRecipeRequirements(rec)
    for itemId, needPer in pairs(reqItems) do
        local totalNeed = needPer * times
        while countItem(itemId) < totalNeed do
            if uiState.stopRequested then return 0 end
            local subRec = RECIPE_BY_OUTPUT[itemId]
            if not subRec then return 0 end
            local deficit = totalNeed - countItem(itemId)
            local subTimes = math.ceil(deficit / (subRec.outCount or 1))
            local doneSub = FN.craftRecursive(subRec, subTimes, false)
            if doneSub <= 0 then return 0 end
        end
    end

    local maxB = FN.getStationBatchLimit(rec)
    local remain = times
    local totalDone = 0
    while remain > 0 do
        if uiState.stopRequested then break end
        local chunk = math.min(remain, maxB)
        if not FN.executeSingleRecipe(rec, chunk, isTopLevel) then break end
        remain = remain - chunk
        totalDone = totalDone + chunk
        if onChunkDone then onChunkDone(chunk) end
    end
    return totalDone
end

-- [9. 单品生产、购物车生产 & 被动自动补货执行器]
function FN.runProduction(rec)
    local toChest = (uiState.outputDest == "chest" and FN.hasOutputChest())
    uiState.prevMode = uiState.mode
    uiState.mode = "run"
    FN.wakeSpeedControllers()
    uiState.cartActive = false
    uiState.autoActive = false
    uiState.mainTask = rec.name
    uiState.subTask = recLabel(rec)
    uiState.progress = "Starting..."
    uiState.runGoal = uiState.targetStock
    uiState.runCountMode = toChest and "crafted" or "stock"
    uiState.runCount = toChest and 0 or countItem(rec.output)
    uiState.stock = uiState.runCount
    uiState.success = 0
    uiState.fail = 0
    uiState.currentBatch = 1
    uiState.runStartTime = os.clock()
    uiState.logs = {}
    uiState.stopRequested = false
    FN.pushLog("Start " .. rec.name .. " -> " .. getActiveDestLabel())
    FN.drawUI(true)

    local cnName = getCnName(rec.name)
    FN.speak("开始生产" .. cnName, true)
    local announcedReached = false

    FN.cleanAllStations()
    FN.invalidateStockSnap()

    FN.runWithVaultTouch(function()
    while not uiState.stopRequested do
        if not toChest then
            uiState.runCount = countItem(rec.output)
            uiState.stock = uiState.runCount
        end

        if uiState.runGoal > 0 and uiState.runCount >= uiState.runGoal then
            uiState.subTask = "-"
            uiState.progress = "Done"
            FN.setStatus("Target Reached!", true)
            if not announcedReached then
                FN.speak(cnName .. (toChest and "已全部送达出货箱" or "已达到目标库存"), true)
                announcedReached = true
            end
            FN.smartSleep(1.5)
            break
        else
            announcedReached = false
            local desiredBatch = FN.getPlanningBatchLimit(rec)
            if uiState.runGoal > 0 then
                local needItems = uiState.runGoal - uiState.runCount
                desiredBatch = math.min(desiredBatch, math.max(1, math.ceil(needItems / (rec.outCount or 1))))
            end

            local batch, missing = FN.findMaxCraftableBatch(rec, desiredBatch)
            if batch <= 0 then
                uiState.subTask = "-"
                uiState.progress = "Waiting"
                FN.setStatus("Need: " .. tostring(missing))
                FN.speak("缺少原料，暂停生产" .. cnName)
                FN.smartSleep(1)
            else
                local doneCount = FN.craftRecursive(rec, batch, true, function(chunk)
                    uiState.success = uiState.success + chunk
                    local produced = chunk * (rec.outCount or 1)
                    if toChest then
                        uiState.runCount = uiState.runCount + produced
                        uiState.stock = uiState.runCount
                    else
                        uiState.runCount = countItem(rec.output)
                        uiState.stock = uiState.runCount
                    end
                    FN.pushLog(string.format("Done +%d (%s)", produced, rec.name))
                    FN.drawUI(true)
                end)
                if doneCount == 0 and not uiState.stopRequested then
                    FN.invalidateStockSnap()
                    uiState.fail = uiState.fail + 1
                    FN.pushLog("Step failed, retrying...")
                    FN.drawUI(true)
                end
            end
        end
    end
    end)

    local elapsed = math.floor(os.clock() - (uiState.runStartTime or os.clock()))
    local producedQty = uiState.success * (rec.outCount or 1)
    if uiState.stopRequested then
        FN.recordJobHistory("manual", rec.name, producedQty, elapsed, "cancel")
        FN.evacuateOnCancel()
    else
        FN.recordJobHistory("manual", rec.name, producedQty > 0 and producedQty or uiState.runCount, elapsed, "ok")
        FN.cleanAllStations()
        FN.refreshVaultIndex()
        FN.setToast(string.format("%s %s x%d", tr("Done:", "✓ 已完成"), recLabel(rec), uiState.runCount), 3.5, "ok")
    end
    uiState.mode = "menu"
    uiState.stopRequested = false
    uiState.stockCache.idx = -1
    FN.sleepSpeedControllers(true)
    FN.drawUI(true)
end

function FN.runCartProduction()
    if #uiState.cart == 0 then return end

    local queue = {}
    for _, item in ipairs(uiState.cart) do
        table.insert(queue, { recIdx = item.recIdx, qty = item.qty })
    end

    uiState.prevMode = uiState.mode
    uiState.mode = "run"
    FN.wakeSpeedControllers()
    uiState.cartActive = true
    uiState.autoActive = false
    uiState.cartOrderTot = #queue
    uiState.cartOrderIdx = 1
    uiState.runCountMode = "crafted"
    uiState.success = 0
    uiState.fail = 0
    uiState.currentBatch = 1
    uiState.runStartTime = os.clock()
    uiState.logs = {}
    uiState.stopRequested = false
    FN.pushLog(string.format("Cart start (%d orders)", #queue))
    FN.drawUI(true)

    FN.speak(string.format("开始购物车批量生产，共%d项订单", #queue), true)
    FN.cleanAllStations()

    local completedOrders = 0
    FN.invalidateStockSnap()

    FN.runWithVaultTouch(function()
    for idx, order in ipairs(queue) do
        if uiState.stopRequested then break end
        local rec = RECIPES[order.recIdx]
        if rec and getMissingStation(rec) == nil then
            uiState.cartOrderIdx = idx
            uiState.mainTask = rec.name
            uiState.subTask = recLabel(rec)
            uiState.runGoal = order.qty
            uiState.runCount = 0
            uiState.stock = 0
            FN.pushLog(string.format("Order %d/%d: %s x%d", idx, #queue, rec.name, order.qty))
            FN.drawUI(true)

            while uiState.runCount < order.qty and not uiState.stopRequested do
                local needItems = order.qty - uiState.runCount
                local desiredBatch = math.min(FN.getPlanningBatchLimit(rec), math.max(1, math.ceil(needItems / (rec.outCount or 1))))
                local batch, missing = FN.findMaxCraftableBatch(rec, desiredBatch)

                if batch <= 0 then
                    uiState.subTask = "-"
                    uiState.progress = "Waiting"
                    FN.setStatus("Need: " .. tostring(missing))
                    FN.speak("缺少原料，暂停生产" .. getCnName(rec.name))
                    FN.smartSleep(1)
                else
                    local doneCount = FN.craftRecursive(rec, batch, true, function(chunk)
                        uiState.success = uiState.success + chunk
                        local produced = chunk * (rec.outCount or 1)
                        uiState.runCount = uiState.runCount + produced
                        uiState.stock = uiState.runCount
                        FN.pushLog(string.format("Done +%d (%s)", produced, rec.name))
                        FN.drawUI(true)
                    end)
                    if doneCount == 0 and not uiState.stopRequested then
                        FN.invalidateStockSnap()
                        uiState.fail = uiState.fail + 1
                        FN.pushLog("Step failed, retrying...")
                        FN.drawUI(true)
                    end
                end
            end

            if uiState.runCount >= order.qty then
                completedOrders = completedOrders + 1
                for ci = #uiState.cart, 1, -1 do
                    if uiState.cart[ci].recIdx == order.recIdx then
                        table.remove(uiState.cart, ci)
                        break
                    end
                end
            end
        end
    end
    end)

    if not uiState.stopRequested then
        FN.cleanAllStations()
        uiState.subTask = "-"
        uiState.progress = "All Done"
        FN.setStatus("Cart Completed!", true)
        local cEl = math.floor(os.clock() - (uiState.runStartTime or os.clock()))
        FN.recordJobHistory("cart", string.format("%s(%d)", tr("Cart", "购物车"), completedOrders), uiState.success, cEl, "ok")
        FN.speak("购物车全部订单已完成", true)
        FN.smartSleep(1.5)
        FN.setToast(string.format("%s %d", tr("Cart done:", "队列完成:"), completedOrders), 4)
    else
        local cEl = math.floor(os.clock() - (uiState.runStartTime or os.clock()))
        FN.recordJobHistory("cart", string.format("%s(%d)", tr("Cart", "购物车"), completedOrders), uiState.success, cEl, "cancel")
        FN.evacuateOnCancel()
    end

    uiState.cartActive = false
    uiState.mode = "menu"
    uiState.stopRequested = false
    uiState.stockCache.idx = -1
    FN.sleepSpeedControllers(true)
    FN.drawUI(true)
end

-- 被动补货单轮执行（补齐到 minStock 后自动返回原页面；缺料自动跳过下一项不卡死）
function FN.checkAndRunPassive()
    if role ~= "host" or not uiState.autoEnabled or #STORAGES == 0 or #uiState.autoRules == 0 then
        return false
    end

    for _, rule in ipairs(uiState.autoRules) do
        if rule.enabled then
            local rec = RECIPE_BY_NAME[rule.recipeName]
            if rec and getMissingStation(rec) == nil then
                local curStock = countItem(rec.output)
                if curStock < rule.minStock then
                    local needItems = rule.minStock - curStock
                    local desiredBatch = math.min(FN.getPlanningBatchLimit(rec), math.max(1, math.ceil(needItems / (rec.outCount or 1))))
                    local batch = FN.findMaxCraftableBatch(rec, desiredBatch)
                    if batch > 0 then
                        local returnMode = (uiState.mode == "auto") and "auto" or "menu"
                        uiState.mode = "run"
                        FN.wakeSpeedControllers()
                        uiState.autoActive = true
                        uiState.cartActive = false
                        uiState.mainTask = rec.name
                        uiState.subTask = recLabel(rec)
                        uiState.progress = "Auto Restock"
                        uiState.runGoal = rule.minStock
                        uiState.runCountMode = "stock"
                        uiState.runCount = curStock
                        uiState.stock = curStock
                        uiState.success = 0
                        uiState.fail = 0
                        uiState.currentBatch = batch
                        uiState.runStartTime = os.clock()
                        uiState.logs = {}
                        uiState.stopRequested = false
                        FN.pushLog("Auto restock " .. rec.name .. " -> " .. rule.minStock)
                        FN.drawUI(true)

                        FN.speak("被动补货开始生产" .. getCnName(rec.name))
                        FN.cleanAllStations()
                        FN.invalidateStockSnap()

                        FN.runWithVaultTouch(function()
                        while countItem(rec.output) < rule.minStock and not uiState.stopRequested do
                            local rem = rule.minStock - countItem(rec.output)
                            local want = math.min(FN.getPlanningBatchLimit(rec), math.max(1, math.ceil(rem / (rec.outCount or 1))))
                            local b = FN.findMaxCraftableBatch(rec, want)
                            if b <= 0 then
                                FN.pushLog("Materials low, pausing rule")
                                break
                            end
                            local doneCount = FN.craftRecursive(rec, b, true, function(chunk)
                                uiState.success = uiState.success + chunk
                                uiState.runCount = countItem(rec.output)
                                uiState.stock = uiState.runCount
                                FN.pushLog(string.format("Restocked +%d", chunk * (rec.outCount or 1)))
                                FN.drawUI(true)
                            end)
                            if doneCount == 0 then break end
                        end
                        end)

                        local aEl = math.floor(os.clock() - (uiState.runStartTime or os.clock()))
                        local aQty = uiState.success * (rec.outCount or 1)
                        if uiState.stopRequested then
                            FN.recordJobHistory("auto", rec.name, aQty, aEl, "cancel")
                            FN.evacuateOnCancel()
                            -- 手动按停止时顺便关闭被动总开关，避免 5 秒后立刻重启
                            uiState.autoEnabled = false
                            FN.saveAutoConfig()
                            FN.setToast(tr("Passive paused & evacuated", "已取消并关闭被动补货"), 3.2, "warn")
                        else
                            FN.recordJobHistory("auto", rec.name, aQty, aEl, (countItem(rec.output) >= rule.minStock) and "ok" or "short")
                            FN.cleanAllStations()
                            FN.setToast(string.format("%s %s", tr("Restocked", "已补货"), recLabel(rec)), 3)
                        end

                        uiState.autoActive = false
                        uiState.stopRequested = false
                        uiState.mode = returnMode
                        uiState.stockCache.idx = -1
                        FN.drawUI(true)
                        return true
                    end
                end
            end
        end
    end
    return false
end

-- [10. 统一按钮交互 & 无线遥控指令分发]
function FN.moveSelection(delta)
    local filtered = FN.getFilteredRecipes()
    if #filtered == 0 then return end
    local curPos = 1
    for pos, entry in ipairs(filtered) do
        if entry.idx == uiState.selectedIdx then curPos = pos break end
    end
    local nextPos = math.max(1, math.min(#filtered, curPos + delta))
    uiState.selectedIdx = filtered[nextPos].idx
    local _, h = term.current().getSize()
    local listRows = math.max(3, h - 6)
    uiState.page = math.floor((nextPos - 1) / listRows) + 1
end

function FN.handleHostRemoteCmd(msg)
    local act = msg.action
    if act == "sync_req" then
        FN.broadcastState(true, true)
    elseif act == "add_cart" then
        local _, txt = FN.addToCart(msg.recIdx, msg.qty)
        FN.setToast("Pad: " .. txt, 2.5)
        FN.drawUI(true)
    elseif act == "cart_clear" then
        uiState.cart = {}
        FN.drawUI(true)
    elseif act == "cart_sub" and msg.idx and uiState.cart[msg.idx] then
        local step = uiState.cart[msg.idx].qty > 16 and 16 or 1
        uiState.cart[msg.idx].qty = math.max(1, uiState.cart[msg.idx].qty - step)
        FN.drawUI(true)
    elseif act == "cart_add" and msg.idx and uiState.cart[msg.idx] then
        local step = uiState.cart[msg.idx].qty >= 16 and 16 or 1
        uiState.cart[msg.idx].qty = uiState.cart[msg.idx].qty + step
        FN.drawUI(true)
    elseif act == "cart_del" and msg.idx and uiState.cart[msg.idx] then
        table.remove(uiState.cart, msg.idx)
        FN.drawUI(true)
    elseif act == "dest_storage" then
        uiState.outputDest = "storage"
        FN.drawUI(true)
    elseif act == "dest_chest" then
        if FN.hasOutputChest() then uiState.outputDest = "chest" end
        FN.drawUI(true)
    elseif act == "toggle_dest" then
        if uiState.outputDest == "storage" and FN.hasOutputChest() then
            uiState.outputDest = "chest"
        else
            uiState.outputDest = "storage"
        end
        FN.drawUI(true)
    elseif act == "rescan" then
        FN.scanNetwork()
        FN.configureMonitor()
        buffers = {}
        FN.applyAllPalettes()
        uiState.stockCache.idx = -1
        FN.broadcastState(true, true)
        FN.drawUI(true)
    elseif act == "start_cart" then
        if #uiState.cart > 0 and #STORAGES > 0 then FN.runCartProduction() end
    elseif act == "vault_sync" then
        FN.broadcastState(true, true)
    elseif act == "vault_pickup" then
        if msg.itemId and msg.qty then
            FN.deliverToOutputChest(msg.itemId, msg.qty)
            FN.broadcastState(true, true)
            FN.drawUI(true)
        end
    elseif act == "vault_toggle_vfav" then
        if msg.itemId then
            FN.toggleVaultFav(msg.itemId)
            FN.broadcastState(true, true)
            FN.drawUI(true)
        end
    elseif act == "vault_deposit" then
        FN.depositFromOutputChest()
        FN.broadcastState(true, true)
        FN.drawUI(true)
    elseif act == "vault_defrag" then
        FN.defragmentStorages()
        FN.broadcastState(true, true)
        FN.drawUI(true)
    elseif act == "kit_take" and msg.kitIdx then
        local ks = FN.getAllKits()
        if ks[msg.kitIdx] then FN.deliverLoadoutKit(ks[msg.kitIdx]) end
        FN.broadcastState(true, true)
        FN.drawUI(true)
    elseif act == "kit_cart" and msg.kitIdx then
        local ks = FN.getAllKits()
        if ks[msg.kitIdx] then FN.queueMissingKitItems(ks[msg.kitIdx]) end
        FN.broadcastState(true, true)
        FN.drawUI(true)
    elseif act == "toggle_fav" and msg.name then
        FN.toggleFavorite(msg.name)
        FN.broadcastState(false, true)
        FN.drawUI(true)
    elseif act == "speed_ctrl" and msg.idx then
        FN.adjustSpeedController(msg.idx, msg.mode, msg.delta)
        FN.broadcastState(true, true)
        FN.drawUI(true)
    elseif act == "toggle_idle_zero" then
        FN.toggleIdleZero()
        FN.broadcastState(true, true)
        FN.drawUI(true)
    elseif act == "dict_req" then
        FN.sendDictSync()
    elseif act == "stock_dirty" then
        if FN.invalidateStockSnap then FN.invalidateStockSnap() end
        uiState.stockCache.idx = -1
        uiState.vaultDirty = true
    elseif act == "add_cart_by_item" and msg.itemId then
        local rIdx = FN.findRecipeIdxByOutput(msg.itemId)
        if rIdx then
            local _, txt = FN.addToCart(rIdx, msg.qty or 1)
            FN.setToast("Vault: " .. tostring(txt), 2.5)
            FN.broadcastState(true, true)
            FN.drawUI(true)
        end
    elseif act == "start_single" then
        local rec = RECIPES[msg.recIdx or 1]
        if rec and getMissingStation(rec) == nil and #STORAGES > 0 then
            if msg.qty ~= nil then uiState.targetStock = msg.qty end
            FN.runProduction(rec)
        end
    end
end

function FN.handleButton(id, maxPage, grp)
    local isSide = (grp == "vault")
    if id:sub(1, 4) == "sel_" then uiState.selectedIdx = tonumber(id:sub(5)) or 1 uiState.menuSearching = false return
    elseif id:sub(1, 4) == "cat_" then uiState.category = id:sub(5) uiState.page = 1 uiState.menuSearching = false return
    elseif id == "rmod_cycle" or id == "rmod_prev" then
        local mods = FN.getRecipeMods()
        local cur = uiState.recipeModFilter or "fav"
        local curIdx = 1
        for i, m in ipairs(mods) do
            if m == cur then curIdx = i break end
        end
        local nextIdx = (id == "rmod_prev") and (((curIdx - 2) % #mods) + 1) or ((curIdx % #mods) + 1)
        uiState.recipeModFilter = mods[nextIdx]
        uiState.recipeSubCat = nil
        uiState.page = 1
        uiState.menuSearching = false
        return
    elseif id:sub(1, 5) == "rmod_" then
        uiState.recipeModFilter = id:sub(6)
        uiState.recipeSubCat = nil
        uiState.page = 1
        uiState.menuSearching = false
        return
    elseif id == "rsub_back" then
        uiState.recipeSubCat = nil
        uiState.page = 1
        return
    elseif id:sub(1, 5) == "rsub_" then
        uiState.recipeSubCat = id:sub(6)
        uiState.page = 1
        return
    elseif id == "m_focus_search" then uiState.menuSearching = not uiState.menuSearching return
    elseif id == "m_clear_search" then uiState.menuSearch = "" uiState.menuSearching = false uiState.page = 1 return
    elseif id == "hide_rec" then
        local r = RECIPES[uiState.selectedIdx]
        if r then
            FN.hideRecipe(r.name)
            local f = FN.getFilteredRecipes()
            if #f > 0 then uiState.selectedIdx = f[1].idx end
        end
        return
    elseif id == "hide_mod" then
        FN.hideMod(uiState.recipeModFilter)
        return
    elseif id == "unhide_all" then
        FN.clearHidden()
        return
    elseif id == "toggle_craftable" then
        uiState.onlyCraftable = not uiState.onlyCraftable
        uiState.page = 1
        local f = FN.getFilteredRecipes()
        if #f > 0 then uiState.selectedIdx = f[1].idx end
        FN.setToast(uiState.onlyCraftable and tr("Filter: Craftable only", "已开启：仅显示原料足够的配方") or tr("Filter: All recipes", "已关闭：显示全部配方"), 2.2, "info")
        return
    elseif id == "toggle_fav" then
        local r = RECIPES[uiState.selectedIdx]
        if r then
            if role == "remote" then
                uiState.favRecipes[r.name] = (not uiState.favRecipes[r.name]) or nil
                FN.sendWireless({ kind = "factory_cmd", action = "toggle_fav", name = r.name })
            else
                FN.toggleFavorite(r.name)
            end
        end
        return
    elseif id == "theme" then uiState.themeIdx = (uiState.themeIdx % #THEMES) + 1 FN.applyAllPalettes() return
    elseif id == "prev_page" then
        local cur = maxPage and math.min(maxPage, uiState.page) or uiState.page
        uiState.page = math.max(1, cur - 1)
        return
    elseif id == "next_page" then
        local nxt = uiState.page + 1
        uiState.page = maxPage and math.min(maxPage, nxt) or nxt
        return
    elseif id == "t_m16" then uiState.targetStock = math.max(0, uiState.targetStock - 16) return
    elseif id == "t_m1"  then uiState.targetStock = math.max(0, uiState.targetStock - 1) return
    elseif id == "t_p1"  then uiState.targetStock = uiState.targetStock + 1 return
    elseif id == "t_p16" then uiState.targetStock = uiState.targetStock + 16 return
    elseif id == "t_set16" then uiState.targetStock = 16 return
    elseif id == "t_set64" then uiState.targetStock = 64 return
    elseif id == "t_inf"   then uiState.targetStock = 0 return
    elseif id == "open_cart"  then uiState.mode = "cart" uiState.cartPage = 1 return
    elseif id == "close_cart" then uiState.mode = "menu" return
    elseif id == "open_auto"  then uiState.mode = "auto" uiState.autoPage = 1 return
    elseif id == "open_history" then uiState.mode = "history" uiState.histPage = 1 return
    elseif id == "close_history" then uiState.mode = "menu" return
    elseif id == "hist_clear" then uiState.jobHistory = {} FN.saveJobHistory() uiState.histPage = 1 FN.setToast(tr("History cleared", "工单历史已清空"), 2) return
    elseif id == "h_prev" then uiState.histPage = math.max(1, uiState.histPage - 1) return
    elseif id == "h_next" then uiState.histPage = uiState.histPage + 1 return
    elseif id == "open_bom" then uiState.mode = "bom" uiState.bomPage = 1 return
    elseif id == "close_bom" then uiState.mode = "menu" return
    elseif id == "b_prev" then uiState.bomPage = math.max(1, uiState.bomPage - 1) return
    elseif id == "b_next" then uiState.bomPage = uiState.bomPage + 1 return
    elseif id == "open_vault" or id == "open_vault_fld" or id == "open_vault_kin" or id == "open_vault_alrt" then
        uiState.mode = "vault"
        uiState.vaultSearching = false
        if id == "open_vault_fld" then
            uiState.vaultSubTab = "fluids"
            FN.refreshFluidTelemetry()
        elseif id == "open_vault_kin" then
            uiState.vaultSubTab = "capacity"
            uiState.capView = "kinetic"
            uiState.capPage = 1
            FN.refreshKineticTelemetry()
        elseif id == "open_vault_alrt" then
            uiState.vaultSubTab = "capacity"
            uiState.capView = "alerts"
            uiState.capPage = 1
            FN.refreshVaultIndex()
        else
            if (os.clock() - uiState.lastSnapTime) > 3 then
                FN.refreshVaultIndex()
                FN.refreshFluidTelemetry()
            end
        end
        return
    elseif id == "close_vault" then
        uiState.mode = "menu"
        uiState.vaultSearching = false
        return
    elseif id == "v_tab_str" then
        if isSide then uiState.secVaultSubTab = "storage" else uiState.vaultSubTab = "storage" end
        uiState.vaultSearching = false
        FN.refreshVaultIndex()
        return
    elseif id == "v_tab_fld" then
        if isSide then uiState.secVaultSubTab = "fluids" else uiState.vaultSubTab = "fluids" end
        uiState.vaultSearching = false
        FN.refreshFluidTelemetry()
        return
    elseif id == "v_tab_cap" then
        if isSide then uiState.secVaultSubTab = "capacity" else uiState.vaultSubTab = "capacity" end
        uiState.vaultSearching = false
        FN.refreshVaultIndex()
        FN.refreshKineticTelemetry()
        return
    elseif id == "v_jump_kin" then
        if isSide then
            uiState.secVaultSubTab = "capacity"
            uiState.secCapView = "kinetic"
        else
            uiState.vaultSubTab = "capacity"
            uiState.capView = "kinetic"
        end
        uiState.capPage = 1
        uiState.vaultSearching = false
        FN.refreshKineticTelemetry()
        return
    elseif id == "v_cap_kin" then
        local hasK = (uiState.kinetic and uiState.kinetic.hasAny)
        local curV = isSide and uiState.secCapView or uiState.capView
        local nxtV
        if curV == "storage" then
            nxtV = hasK and "kinetic" or "alerts"
        elseif curV == "kinetic" then
            nxtV = "alerts"
        elseif curV == "alerts" then
            nxtV = "redstone"
        else
            nxtV = "storage"
        end
        if isSide then uiState.secCapView = nxtV else uiState.capView = nxtV end
        uiState.capPage = 1
        FN.refreshKineticTelemetry()
        FN.updateRedstoneLines()
        return
    elseif id:sub(1, 7) == "rs_tog_" then
        local idx = tonumber(id:sub(8))
        if idx then FN.cycleRedstoneRuleMode(idx) end
        return
    elseif id == "v_toggle_idle0" then
        FN.toggleIdleZero()
        return
    elseif id == "jump_miss" then
        if uiState.jumpMiss then
            FN.jumpToItemTarget(uiState.jumpMiss.id, uiState.jumpMiss.qty, uiState.jumpMiss.isFluid)
        end
        return
    elseif id:sub(1, 9) == "jump_ing_" then
        local idx = tonumber(id:sub(10))
        local target = idx and uiState.jumpIngs and uiState.jumpIngs[idx] or nil
        if target then
            FN.jumpToItemTarget(target.id, target.qty, target.isFluid)
        end
        return
    elseif id:sub(1, 3) == "sc_" then
        FN.handleSpeedCtrlButton(id)
        return
    elseif id == "v_toggle_vfav" then
        if uiState.vaultSelId then FN.toggleVaultFav(uiState.vaultSelId) end
        return
    elseif id == "v_toggle_alert" then
        if uiState.vaultSelId then
            local _, msg = FN.toggleItemAlert(uiState.vaultSelId, uiState.vaultQty)
            FN.setToast(msg, 2.5)
        end
        return
    elseif id == "v_tab_kit" then
        if isSide then uiState.secVaultSubTab = "kits" else uiState.vaultSubTab = "kits" end
        uiState.vaultSearching = false
        FN.refreshVaultIndex()
        return
    elseif id == "v_mod_filter" or id == "v_mod_prev" then
        local mods = uiState.vaultMods or { "all" }
        local cur = 1
        for idx, m in ipairs(mods) do if m == uiState.vaultModFilter then cur = idx break end end
        local nxt = (id == "v_mod_prev") and (((cur - 2) % #mods) + 1) or ((cur % #mods) + 1)
        uiState.vaultModFilter = mods[nxt] or "all"
        if uiState.vaultSubCat ~= nil then uiState.vaultSubCat = "FOLDERS" end
        uiState.vaultPage = 1
        return
    elseif id:sub(1, 10) == "v_mod_set_" then
        uiState.vaultModFilter = id:sub(11)
        if uiState.vaultSubCat ~= nil then uiState.vaultSubCat = "FOLDERS" end
        uiState.vaultPage = 1
        return
    elseif id == "v_mod_reset" then
        uiState.vaultModFilter = "all"
        uiState.vaultSubCat = nil
        uiState.vaultPage = 1
        return
    elseif id == "v_cat_toggle" then
        uiState.vaultSubCat = (uiState.vaultSubCat == nil) and "FOLDERS" or nil
        uiState.vaultPage = 1
        return
    elseif id == "v_sub_back" then
        uiState.vaultSubCat = "FOLDERS"
        uiState.vaultPage = 1
        return
    elseif id:sub(1, 6) == "v_sub_" then
        uiState.vaultSubCat = id:sub(7)
        uiState.vaultPage = 1
        return
    elseif id == "v_top_hogs" then
        uiState.vaultTopHogs = not uiState.vaultTopHogs
        uiState.vaultPage = 1
        return
    elseif id:sub(1, 7) == "vk_sel_" then
        local idx = tonumber(id:sub(8))
        if idx then uiState.kitSelIdx = idx end
        return
    elseif id == "v_kit_take" then
        local ks = FN.getAllKits()
        if ks[uiState.kitSelIdx] then FN.deliverLoadoutKit(ks[uiState.kitSelIdx]) end
        return
    elseif id == "v_kit_cart" then
        local ks = FN.getAllKits()
        if ks[uiState.kitSelIdx] then FN.queueMissingKitItems(ks[uiState.kitSelIdx]) end
        return
    elseif id == "v_kit_record" then
        FN.recordKitFromOutputChest()
        return
    elseif id == "v_kit_del" then
        local ks = FN.getAllKits()
        local k = ks[uiState.kitSelIdx]
        if k and k.custom and k.customIdx then
            table.remove(uiState.customKits, k.customIdx)
            FN.saveCustomKits()
            uiState.kitSelIdx = math.max(1, uiState.kitSelIdx - 1)
            FN.setToast(tr("Custom kit deleted", "已删除自定义套装"), 2.2)
        end
        return
    elseif id == "vc_prev" then uiState.capPage = math.max(1, uiState.capPage - 1) return
    elseif id == "vc_next" then uiState.capPage = uiState.capPage + 1 return
    elseif id == "v_defrag" then
        FN.defragmentStorages()
        return
    elseif id == "v_refresh" then
        FN.loadExternalDict()
        FN.scanNetwork()
        FN.refreshVaultIndex()
        FN.refreshFluidTelemetry()
        FN.refreshKineticTelemetry()
        FN.setToast(tr("Vault & fluids refreshed!", "仓储与流体已刷新"))
        return
    elseif id == "v_focus_search" then
        uiState.vaultSearching = not uiState.vaultSearching
        return
    elseif id == "v_clear_search" then
        uiState.vaultSearch = ""
        uiState.vaultSearching = false
        uiState.vaultPage = 1
        return
    elseif id == "v_toggle_sort" then
        uiState.vaultSort = (uiState.vaultSort == "count") and "slots" or ((uiState.vaultSort == "slots") and "name" or "count")
        FN.refreshVaultIndex()
        return
    elseif id == "v_prev" then
        local cur = maxPage and math.min(maxPage, uiState.vaultPage) or uiState.vaultPage
        uiState.vaultPage = math.max(1, cur - 1)
        return
    elseif id == "v_next" then
        local nxt = uiState.vaultPage + 1
        uiState.vaultPage = maxPage and math.min(maxPage, nxt) or nxt
        return
    elseif id == "vf_prev" then uiState.fluidPage = math.max(1, uiState.fluidPage - 1) return
    elseif id == "vf_next" then uiState.fluidPage = uiState.fluidPage + 1 return
    elseif id == "vq_m16" then uiState.vaultQty = math.max(1, uiState.vaultQty - 16) return
    elseif id == "vq_m1"  then uiState.vaultQty = math.max(1, uiState.vaultQty - 1) return
    elseif id == "vq_p1"  then uiState.vaultQty = uiState.vaultQty + 1 return
    elseif id == "vq_p16" then uiState.vaultQty = uiState.vaultQty + 16 return
    elseif id == "vq_1"   then uiState.vaultQty = 1 return
    elseif id == "vq_64"  then uiState.vaultQty = 64 return
    elseif id == "vq_all" then
        for _, it in ipairs(uiState.vaultItems) do
            if it.id == uiState.vaultSelId then uiState.vaultQty = it.count break end
        end
        return
    elseif id:sub(1, 6) == "v_sel_" then
        local idx = tonumber(id:sub(7))
        local f = FN.getFilteredVaultItems()
        if idx and f[idx] then
            uiState.vaultSelId = f[idx].id
            uiState.vaultSearching = false
        end
        return
    elseif id == "v_pickup" then
        if uiState.vaultSelId then FN.deliverToOutputChest(uiState.vaultSelId, uiState.vaultQty) end
        return
    elseif id == "v_deposit" then
        FN.depositFromOutputChest()
        return
    elseif id == "v_craft_cart" then
        if uiState.vaultSelId then
            local rIdx, rec = FN.findRecipeIdxByOutput(uiState.vaultSelId)
            if rIdx and rec then
                if role == "remote" then
                    FN.sendWireless({ kind = "factory_cmd", action = "add_cart", recIdx = rIdx, qty = uiState.vaultQty })
                    FN.setVaultFeedback("craft_cart", "ok", tr("Queued x", "已加购 x") .. tostring(uiState.vaultQty), 2.2)
                else
                    local ok, msg = FN.addToCart(rIdx, uiState.vaultQty)
                    FN.setVaultFeedback("craft_cart", ok and "ok" or "err", ok and (tr("Cart +", "已加购 x") .. tostring(uiState.vaultQty)) or msg, 2.2)
                    FN.setToast(msg, 2.5)
                end
            end
        end
        return
    elseif id == "v_craft_now" then
        if uiState.vaultSelId then
            local rIdx, rec = FN.findRecipeIdxByOutput(uiState.vaultSelId)
            if rIdx and rec then
                if role == "remote" then
                    FN.sendWireless({ kind = "factory_cmd", action = "start_single", recIdx = rIdx, qty = uiState.vaultQty })
                    FN.setVaultFeedback("craft_now", "ok", tr("Started!", "已开产!"), 2.0)
                else
                    local missSt = getMissingStation(rec)
                    if missSt then
                        FN.setVaultFeedback("craft_now", "err", tr("Need ", "缺工位 ") .. missSt, 2.5)
                        FN.setToast(tr("Missing station: ", "缺少工位: ") .. missSt, 3)
                    elseif #STORAGES == 0 then
                        FN.setVaultFeedback("craft_now", "err", tr("No Storage", "未接仓库"), 2.5)
                    else
                        uiState.selectedIdx = rIdx
                        uiState.targetStock = uiState.vaultQty
                        FN.setVaultFeedback("craft_now", "ok", tr("Crafting...", "正在补产..."), 2.0)
                        FN.runProduction(rec)
                    end
                end
            end
        end
        return
    elseif id == "close_auto" then uiState.mode = "menu" return
    elseif id == "c_prev" then uiState.cartPage = math.max(1, uiState.cartPage - 1) return
    elseif id == "c_next" then uiState.cartPage = uiState.cartPage + 1 return
    elseif id == "a_prev" then uiState.autoPage = math.max(1, uiState.autoPage - 1) return
    elseif id == "a_next" then uiState.autoPage = uiState.autoPage + 1 return
    end

    if role == "remote" then
        if id == "rescan" then FN.scanNetwork() FN.sendWireless({ kind = "factory_cmd", action = "sync_req" })
        elseif id == "add_cart" then FN.sendWireless({ kind = "factory_cmd", action = "add_cart", recIdx = uiState.selectedIdx, qty = uiState.targetStock })
        elseif id == "cart_clear" then FN.sendWireless({ kind = "factory_cmd", action = "cart_clear" })
        elseif id:sub(1, 6) == "c_sub_" then FN.sendWireless({ kind = "factory_cmd", action = "cart_sub", idx = tonumber(id:sub(7)) })
        elseif id:sub(1, 6) == "c_add_" then FN.sendWireless({ kind = "factory_cmd", action = "cart_add", idx = tonumber(id:sub(7)) })
        elseif id:sub(1, 6) == "c_del_" then FN.sendWireless({ kind = "factory_cmd", action = "cart_del", idx = tonumber(id:sub(7)) })
        elseif id == "toggle_dest" or id == "dest_storage" or id == "dest_chest" then FN.sendWireless({ kind = "factory_cmd", action = id })
        elseif id == "start_cart" then FN.sendWireless({ kind = "factory_cmd", action = "start_cart" })
        elseif id == "start" then FN.sendWireless({ kind = "factory_cmd", action = "start_single", recIdx = uiState.selectedIdx, qty = uiState.targetStock })
        elseif id == "stop" then uiState.stopRequested = true FN.sendWireless({ kind = "factory_cmd", action = "stop" })
        end
        return
    end

    -- 主机端操作
    if id == "toggle_dest" then
        if uiState.outputDest == "storage" then
            if FN.hasOutputChest() then
                uiState.outputDest = "chest"
                FN.setToast(tr("Output -> Designated Chest", "出货已切换为：指定出货箱"))
            else
                FN.setToast(tr("Set CONFIG.OUTPUT_CHEST first!", "请先在顶部配置 OUTPUT_CHEST"), 3)
            end
        else
            uiState.outputDest = "storage"
            FN.setToast(tr("Output -> Main Storage", "出货已切换为：主仓库"))
        end
    elseif id == "dest_storage" then
        uiState.outputDest = "storage"
    elseif id == "dest_chest" then
        if FN.hasOutputChest() then uiState.outputDest = "chest"
        else FN.setToast(tr("Set CONFIG.OUTPUT_CHEST first!", "请先配置 OUTPUT_CHEST"), 3) end
    elseif id == "add_cart" then
        local _, msg = FN.addToCart(uiState.selectedIdx, uiState.targetStock)
        FN.setToast(msg, 2.5)
    elseif id == "cart_clear" then
        uiState.cart = {}
        uiState.cartPage = 1
    elseif id:sub(1, 6) == "c_sub_" then
        local idx = tonumber(id:sub(7))
        if idx and uiState.cart[idx] then
            local step = uiState.cart[idx].qty > 16 and 16 or 1
            uiState.cart[idx].qty = math.max(1, uiState.cart[idx].qty - step)
        end
    elseif id:sub(1, 6) == "c_add_" then
        local idx = tonumber(id:sub(7))
        if idx and uiState.cart[idx] then
            local step = uiState.cart[idx].qty >= 16 and 16 or 1
            uiState.cart[idx].qty = uiState.cart[idx].qty + step
        end
    elseif id:sub(1, 6) == "c_del_" then
        local idx = tonumber(id:sub(7))
        if idx and uiState.cart[idx] then table.remove(uiState.cart, idx) end
    elseif id == "auto_master" then
        uiState.autoEnabled = not uiState.autoEnabled
        FN.saveAutoConfig()
        FN.setToast(uiState.autoEnabled and tr("Passive Auto-Stock ON", "被动自动补货已开启") or tr("Passive Auto-Stock OFF", "被动自动补货已关闭"))
    elseif id == "auto_add_sel" then
        local _, msg = FN.addAutoRule(uiState.selectedIdx, uiState.targetStock)
        FN.setToast(msg, 2.5)
    elseif id == "auto_check_now" then
        if not FN.checkAndRunPassive() then
            FN.setToast(tr("All passive stocks OK!", "当前所有被动规则库存充足"), 2.5)
        end
    elseif id:sub(1, 6) == "a_tog_" then
        local idx = tonumber(id:sub(7))
        if idx and uiState.autoRules[idx] then
            uiState.autoRules[idx].enabled = not uiState.autoRules[idx].enabled
            FN.saveAutoConfig()
        end
    elseif id:sub(1, 6) == "a_sub_" then
        local idx = tonumber(id:sub(7))
        if idx and uiState.autoRules[idx] then
            local step = uiState.autoRules[idx].minStock > 16 and 16 or 1
            uiState.autoRules[idx].minStock = math.max(1, uiState.autoRules[idx].minStock - step)
            FN.saveAutoConfig()
        end
    elseif id:sub(1, 6) == "a_add_" then
        local idx = tonumber(id:sub(7))
        if idx and uiState.autoRules[idx] then
            local step = uiState.autoRules[idx].minStock >= 16 and 16 or 1
            uiState.autoRules[idx].minStock = uiState.autoRules[idx].minStock + step
            FN.saveAutoConfig()
        end
    elseif id:sub(1, 6) == "a_del_" then
        local idx = tonumber(id:sub(7))
        if idx and uiState.autoRules[idx] then
            table.remove(uiState.autoRules, idx)
            FN.saveAutoConfig()
        end
    elseif id == "start_cart" then
        if #uiState.cart > 0 and #STORAGES > 0 then FN.runCartProduction() end
    elseif id == "rescan" then
        FN.loadExternalDict()
        FN.scanNetwork()
        FN.configureMonitor()
        buffers = {}
        FN.applyAllPalettes()
        uiState.stockCache.idx = -1
        FN.broadcastState(true, true)
        FN.setToast(tr("Network rescanned!", "外设网络已重新扫描"))
    elseif id == "start" then
        local rec = RECIPES[uiState.selectedIdx]
        if rec and getMissingStation(rec) == nil and #STORAGES > 0 then
            FN.runProduction(rec)
        end
    end
end

-- [11. 开机自检动画 + 意外重启残留物料自动吸出]
local BOOT_STATIONS = {
    { key = "deploy",  label = "Deployer",  cn = "机械手" },
    { key = "press",   label = "Press",     cn = "压板机" },
    { key = "spout",   label = "Spout",     cn = "注液器" },
    { key = "mix",     label = "Mixer",     cn = "搅拌盆" },
    { key = "compact", label = "Compactor", cn = "辊压盆" },
    { key = "wash",    label = "Wash Fan",  cn = "水洗台" },
    { key = "smelt",   label = "Smelt Fan", cn = "熔炼台" },
    { key = "smoke",   label = "Smoke Fan", cn = "烟熏台" },
    { key = "haunt",   label = "Haunt Fan", cn = "缠魂台" },
    { key = "crush",   label = "Crusher",   cn = "粉碎轮" },
    { key = "saw",     label = "Mech Saw",  cn = "动力锯" },
    { key = "craft",   label = "Crafter 5x5", cn = "5x5合成器" },
    { key = "speedctrl", label = "Speed Ctrl", cn = "转速控制" },
}

function FN.renderBootFrame(win, w, h, boot)
    win.setBackgroundColor(colors.black)
    win.setTextColor(colors.white)
    win.clear()

    local padX = (w >= 44) and 3 or 1
    local cardW = w - (padX - 1) * 2
    local topY = (h >= 19) and 2 or 1

    drawText(win, padX, topY, string.rep("\140", cardW), colors.orange, colors.black)

    local titleY = topY + 1
    local title = ico("", "⚙ ") .. tr("PIXEL FACTORY OS", "莫奈自动加工中心 OS")
    local sub   = tr("CREATE AUTOMATION CONTROLLER", "机械动力全工位调度系统")
    drawText(win, padX + math.floor(math.max(0, cardW - utf8Width(title)) / 2), titleY, title, colors.yellow, colors.black)
    drawText(win, padX + math.floor(math.max(0, cardW - utf8Width(sub)) / 2),   titleY + 1, sub, colors.brown, colors.black)

    local progY = titleY + 3
    FN.fillRect(win, padX, progY, cardW, 3, colors.gray)
    local pctStr = string.format("%d%%", math.floor(boot.pct * 100 + 0.5))
    drawText(win, padX + 1, progY, boot.stepText, colors.white, colors.gray, cardW - #pctStr - 3)
    drawText(win, padX + cardW - #pctStr - 1, progY, pctStr, boot.pct >= 1 and colors.lime or colors.orange, colors.gray)

    local barW = math.max(4, cardW - 2)
    FN.fillRect(win, padX + 1, progY + 1, barW, 1, colors.lightGray)
    local fillW = math.floor(barW * math.min(1, math.max(0, boot.pct)) + 0.5)
    if fillW > 0 then
        FN.fillRect(win, padX + 1, progY + 1, fillW, 1, boot.pct >= 1 and colors.lime or colors.orange)
    end

    local rescueStr = (boot.rescued > 0)
        and string.format("%s %d", tr("Evacuated stuck items:", "已吸出残留物品:"), boot.rescued)
        or boot.subText
    drawText(win, padX + 1, progY + 2, rescueStr,
        boot.rescued > 0 and colors.lime or colors.cyan, colors.gray, cardW - 2)

    local gridY = progY + 4
    local gridH = h - gridY - 1
    if gridH >= 4 then
        FN.fillRect(win, padX, gridY, cardW, gridH, colors.gray)
        drawCardHeader(win, padX, gridY, cardW, tr(" STATION SWEEP", " 工位巡检与清台"),
            string.format("%s:%d %s:%d", tr("Vlt", "仓"), #STORAGES, tr("Tnk", "罐"), #TANKS), colors.brown, colors.orange)

        local twoCol = (cardW >= 38)
        local maxRows = math.max(1, gridH - 1)
        for i, info in ipairs(BOOT_STATIONS) do
            local col = twoCol and ((i - 1) % 2) or 0
            local row = twoCol and math.floor((i - 1) / 2) or (i - 1)
            if row < maxRows then
                local colW = twoCol and math.floor((cardW - 3) / 2) or (cardW - 2)
                local cx = padX + 1 + col * (colW + 1)
                local cy = gridY + 1 + row
                local stState = boot.states[info.key]

                local dot, dotCol, badge, badgeCol = "\7", colors.lightGray, "...", colors.brown
                if stState == "scan" then
                    dot, dotCol, badge, badgeCol = "\16", colors.yellow, tr("SWEEP", "清理"), colors.yellow
                elseif stState == "off" then
                    dot, dotCol, badge, badgeCol = "-", colors.lightGray, tr("OFF", "未接"), colors.brown
                elseif type(stState) == "number" and stState > 0 then
                    dot, dotCol, badge, badgeCol = "\7", colors.orange, "+" .. stState, colors.orange
                elseif stState == "ok" then
                    dot, dotCol, badge, badgeCol = "\7", colors.lime, tr("CLEAN", "已净"), colors.lime
                elseif type(stState) == "string" and stState:sub(1, 4) == "rpm:" then
                    local rVal = tonumber(stState:sub(5)) or 0
                    local rStr = (rVal > 0) and ("+" .. tostring(rVal)) or tostring(rVal)
                    dot = "\7"
                    dotCol = (rVal < 0) and colors.orange or ((rVal > 0) and colors.cyan or colors.lightGray)
                    badge = rStr .. "R"
                    badgeCol = dotCol
                end

                local lbl = CONFIG.ENABLE_CN_UI and info.cn or info.label
                local bw = utf8Width(badge)
                drawText(win, cx, cy, dot, dotCol, colors.gray)
                drawText(win, cx + 2, cy, lbl, stState == "off" and colors.brown or colors.white, colors.gray, colW - bw - 3)
                drawText(win, cx + colW - bw, cy, badge, badgeCol, colors.gray)
            end
        end
    end

    local wl = wirelessModem and ("WL:" .. CONFIG.WIRELESS_CHANNEL) or "WL:Off"
    local foot = string.format("%s  %s:%d  %s:%d", wl, tr("Rules", "被动"), #uiState.autoRules, tr("Rec", "配方"), #RECIPES)
    drawText(win, padX + math.floor(math.max(0, cardW - utf8Width(foot)) / 2), h, foot, colors.brown, colors.black, cardW)
end

function FN.drawBoot(boot)
    local fn = function(win, w, h) FN.renderBootFrame(win, w, h, boot) end
    renderTo("term", term, fn)
    if monitor then renderTo("monitor", monitor, fn) end
end

function FN.runBootSequence()
    if role ~= "host" then return end
    local boot = {
        pct      = 0.05,
        stepText = tr("Initializing core...", "正在初始化系统..."),
        subText  = tr("Mounting storage & fluid network...", "挂载仓储与流体网络..."),
        rescued  = 0,
        states   = {}
    }

    FN.drawBoot(boot)
    sleep(0.18)

    boot.pct = 0.22
    boot.stepText = tr("Storage & network online", "仓储与网络已就绪")
    boot.subText  = string.format("%s:%d  %s:%d%s",
        tr("Vaults", "保险库"), #STORAGES, tr("Tanks", "储罐"), #TANKS,
        (#SPEED_CONTROLLERS > 0) and string.format("  %s:%d", tr("Ctrl", "调速"), #SPEED_CONTROLLERS) or "")
    FN.drawBoot(boot)
    sleep(0.20)

    local totalSt = #BOOT_STATIONS
    for i, info in ipairs(BOOT_STATIONS) do
        boot.pct = 0.25 + (i / totalSt) * 0.70
        if info.key == "speedctrl" then
            if #SPEED_CONTROLLERS > 0 then
                boot.states[info.key] = "scan"
                boot.stepText = tr("Checking ", "检测动力: ") .. (CONFIG.ENABLE_CN_UI and info.cn or info.label)
                boot.subText  = string.format(tr("Found %d speed controller(s)...", "已接入 %d 个转速控制器..."), #SPEED_CONTROLLERS)
                FN.drawBoot(boot)
                sleep(0.06)
                local okT, tgt = pcall(SPEED_CONTROLLERS[1].wrap.getTargetSpeed)
                if okT and type(tgt) == "number" then
                    local tRpm = math.floor(tgt + (tgt >= 0 and 0.5 or -0.5))
                    boot.states[info.key] = "rpm:" .. tostring(tRpm)
                else
                    boot.states[info.key] = "ok"
                end
                FN.drawBoot(boot)
                sleep(0.07)
            else
                boot.states[info.key] = "off"
                FN.drawBoot(boot)
                sleep(0.03)
            end
        else
            local ready = FN.isStationReady(info.key)
            if ready then
                boot.states[info.key] = "scan"
                boot.stepText = tr("Sweeping ", "巡检清台: ") .. (CONFIG.ENABLE_CN_UI and info.cn or info.label)
                boot.subText  = tr("Checking for stuck materials...", "检查残留卡住的物料...")
                FN.drawBoot(boot)

                local got = FN.cleanSingleStation(STATIONS[info.key])
                boot.rescued = boot.rescued + got
                boot.states[info.key] = (got > 0) and got or "ok"
                FN.drawBoot(boot)
                sleep(0.07)
            else
                boot.states[info.key] = "off"
                FN.drawBoot(boot)
                sleep(0.03)
            end
        end
    end

    boot.pct = 1.0
    boot.stepText = tr("System Ready!", "自检完成，系统就绪!")
    boot.subText  = (boot.rescued > 0)
        and string.format("%s %d", tr("Recovered stuck items:", "已回收残留物品:"), boot.rescued)
        or tr("All workstations verified clean", "所有工位均已清空")
    FN.drawBoot(boot)

    if boot.rescued > 0 then
        FN.speak(string.format("开机自检完成，已清理工位残留物品%d个", boot.rescued), true)
        FN.setToast(string.format("%s %d", tr("Boot rescued:", "开机回收残留:"), boot.rescued), 5)
    else
        FN.speak("万能自动加工中心已就绪", true)
        FN.setToast(tr("Boot complete: all clean", "开机自检完成：工位已清空"), 3)
    end
    sleep(0.6)
end

-- 主入口
FN.configureMonitor()
FN.applyAllPalettes()
if role == "remote" then
    FN.sendWireless({ kind = "factory_cmd", action = "sync_req" })
else
    FN.loadIdleZeroState()
    FN.runBootSequence()
    FN.refreshVaultIndex()
    FN.refreshFluidTelemetry()
    FN.refreshKineticTelemetry()
    if uiState.idleZeroEnabled then FN.sleepSpeedControllers(true) end
end
FN.drawUI(true)

local autoTimer   = (role == "host") and os.startTimer(CONFIG.AUTO_CHECK_INTERVAL or 5) or nil
local intakeTimer = (role == "host") and os.startTimer(CONFIG.INTAKE_INTERVAL or 2) or nil

while true do
    local ev, p1, p2, p3, p4 = os.pullEvent()
    if ev == "timer" and p1 == feedbackTimer then
        feedbackTimer = nil
        FN.drawUI(false)
    elseif ev == "timer" and p1 == intakeTimer then
        if role == "host" and inputChest.wrap and uiState.mode ~= "run" then
            local moved = FN.intakeFromInputChest()
            if moved > 0 then FN.drawUI(true) end
        end
        intakeTimer = os.startTimer(CONFIG.INTAKE_INTERVAL or 2)
    elseif ev == "timer" and p1 == autoTimer then
        if role == "host" and uiState.mode ~= "run" then
            FN.refreshVaultIndex()
            FN.sleepSpeedControllers(false)
            FN.refreshKineticTelemetry()
            if uiState.mode == "menu" and not uiState.menuSearching and not uiState.screensaver then
                if (os.clock() - (uiState.lastUserAct or 0)) >= (uiState.saverIdleSec or 180) then
                    uiState.screensaver = true
                    FN.drawUI(false)
                end
            end
            if uiState.screensaver then
                FN.drawUI(false)
            elseif (uiState.mode == "vault" and uiState.vaultSubTab == "fluids") or (vaultMonitor and uiState.secVaultSubTab == "fluids") then
                FN.refreshFluidTelemetry()
                FN.drawUI(false)
            elseif uiState.mode == "auto" or (uiState.kinetic and uiState.kinetic.hasAny) then
                FN.drawUI(false)
            end
            if uiState.autoEnabled then
                FN.checkAndRunPassive()
            end
        end
        autoTimer = os.startTimer(CONFIG.AUTO_CHECK_INTERVAL or 5)
    elseif ev == "monitor_touch" or ev == "mouse_click" then
        uiState.lastUserAct = os.clock()
        if uiState.screensaver and not (ev == "monitor_touch" and vaultMonitorName and p1 == vaultMonitorName) then
            uiState.screensaver = false
            FN.drawUI(false)
        else
        local btns, grp = nil, "term"
        if ev == "monitor_touch" then
            -- 严格匹配已绑定的主屏/副屏外设名：防止大屏同时紧贴电脑+接网线时，CC 同帧触发 "right" 和 "monitor_X" 两次事件导致连翻两页！
            if vaultMonitorName and p1 == vaultMonitorName then
                btns, grp = uiState.vaultMonButtons, "vault"
            elseif monitorName and p1 == monitorName then
                btns, grp = uiState.monButtons, "main"
            end
        else
            btns, grp = uiState.termButtons, "term"
        end
        if btns then
            local tx, ty = p2, p3
            for _, b in ipairs(btns) do
                if tx >= b.x1 and tx <= b.x2 and ty >= b.y1 and ty <= b.y2 then
                    local skipDup = false
                    if ev == "monitor_touch" then
                        local nowT = os.clock()
                        local lt = uiState.lastTouch
                        if lt and lt.grp == grp and lt.btn == b.id and (nowT - lt.t) < 0.16 then
                            skipDup = true
                        else
                            uiState.lastTouch = { grp = grp, btn = b.id, t = nowT }
                        end
                    end
                    if not skipDup then
                        local needSync = (b.id == "add_cart" or b.id == "cart_clear" or b.id:sub(1, 2) == "c_"
                            or b.id == "toggle_dest" or b.id == "dest_storage" or b.id == "dest_chest"
                            or b.id == "rescan" or b.id == "v_pickup" or b.id == "v_deposit" or b.id == "v_defrag" or b.id == "v_craft_cart" or b.id == "v_craft_now" or b.id == "v_kit_take" or b.id == "v_kit_cart" or b.id == "v_kit_record" or b.id == "v_kit_del" or b.id == "v_toggle_alert" or b.id == "toggle_fav")
                        FN.handleButton(b.id, b.maxPage, grp)
                        FN.drawUI(needSync)
                    end
                    break
                end
            end
        end
        end
    elseif ev == "mouse_scroll" then
        uiState.lastUserAct = os.clock()
        if uiState.screensaver then
            uiState.screensaver = false
            FN.drawUI(false)
        else
        if uiState.mode == "menu" then
            FN.moveSelection(p1)
            FN.drawUI()
        elseif uiState.mode == "cart" then
            uiState.cartPage = math.max(1, uiState.cartPage + p1)
            FN.drawUI()
        elseif uiState.mode == "auto" then
            uiState.autoPage = math.max(1, uiState.autoPage + p1)
            FN.drawUI()
        elseif uiState.mode == "history" then
            uiState.histPage = math.max(1, uiState.histPage + p1)
            FN.drawUI()
        elseif uiState.mode == "bom" then
            uiState.bomPage = math.max(1, uiState.bomPage + p1)
            FN.drawUI()
        elseif uiState.mode == "vault" then
            if uiState.vaultSubTab == "storage" then
                uiState.vaultPage = math.max(1, uiState.vaultPage + p1)
            elseif uiState.vaultSubTab == "capacity" then
                uiState.capPage = math.max(1, uiState.capPage + p1)
            else
                uiState.fluidPage = math.max(1, uiState.fluidPage + p1)
            end
            FN.drawUI()
        end
        end
    elseif ev == "monitor_resize" or ev == "term_resize" then
        buffers = {}
        FN.applyAllPalettes()
        FN.drawUI()
    elseif ev == "modem_message" and p2 == CONFIG.WIRELESS_CHANNEL and type(p4) == "table" then
        local msg = p4
        if role == "host" and msg.kind == "factory_cmd" then
            FN.handleHostRemoteCmd(msg)
        elseif role == "remote" and msg.kind == "factory_state" then
            uiState.hostSynced     = true
            uiState.outputDest     = msg.outputDest or uiState.outputDest
            uiState.remoteHasChest = msg.hasChest == true
            uiState.remoteStorages = msg.storages or 0
            uiState.remoteTanks    = msg.tanks or 0
            uiState.cart           = msg.cart or {}
            uiState.cartActive     = msg.cartActive == true
            uiState.cartOrderIdx   = msg.cartOrderIdx or 0
            uiState.cartOrderTot   = msg.cartOrderTot or 0
            uiState.runGoal        = msg.runGoal or 0
            uiState.runCount       = msg.runCount or 0
            uiState.runCountMode   = msg.runCountMode or "stock"
            uiState.status         = msg.status or "Ready"
            uiState.mainTask       = msg.mainTask or "-"
            uiState.subTask        = msg.subTask or "-"
            uiState.progress       = msg.progress or "Idle"
            uiState.success        = msg.success or 0
            uiState.fail           = msg.fail or 0
            uiState.currentBatch   = msg.currentBatch or 1
            uiState.elapsedSec     = msg.elapsedSec or 0
            uiState.stopRequested  = msg.stopRequested == true
            uiState.logs           = msg.logs or {}
            if type(msg.favs) == "table" then uiState.favRecipes = msg.favs end
            if msg.mainTask and msg.mainTaskCn and msg.mainTaskCn ~= "" then
                CN_NAMES[msg.mainTask] = msg.mainTaskCn
            end
            if msg.recipes then
                RECIPES = msg.recipes
                for _, r in ipairs(RECIPES) do
                    if r.name and r.cnName and r.cnName ~= "" then
                        CN_NAMES[r.name] = r.cnName
                    end
                end
                if uiState.selectedIdx > #RECIPES then uiState.selectedIdx = 1 end
            end
            if msg.hostMode == "run" then
                uiState.mode = "run"
            elseif uiState.mode == "run" then
                uiState.mode = "menu"
            end
            FN.drawUI()
        end
    elseif ev == "char" then
        if uiState.mode == "vault" and uiState.vaultSearching then
            uiState.vaultSearch = uiState.vaultSearch .. p1
            uiState.vaultPage = 1
            FN.drawUI()
        elseif uiState.mode == "menu" and uiState.menuSearching then
            uiState.menuSearch = uiState.menuSearch .. p1
            uiState.page = 1
            FN.drawUI()
        end
    elseif ev == "key" then
        uiState.lastUserAct = os.clock()
        if uiState.screensaver then
            uiState.screensaver = false
            FN.drawUI(false)
        elseif uiState.mode == "menu" and not uiState.menuSearching and p1 == keys.s then
            uiState.screensaver = true
            FN.drawUI(false)
        elseif uiState.mode == "run" and role == "remote" and p1 == keys.q then
            FN.handleButton("stop")
            FN.drawUI()
        elseif uiState.mode == "cart" then
            if p1 == keys.c or p1 == keys.backspace or p1 == keys.q then
                FN.handleButton("close_cart")
                FN.drawUI()
            elseif p1 == keys.enter then
                FN.handleButton("start_cart")
                FN.drawUI()
            end
        elseif uiState.mode == "auto" then
            if p1 == keys.p or p1 == keys.backspace or p1 == keys.q then
                FN.handleButton("close_auto")
                FN.drawUI()
            end
        elseif uiState.mode == "vault" then
            if uiState.vaultSearching then
                if p1 == keys.backspace then
                    local s = uiState.vaultSearch
                    local len = #s
                    while len > 0 do
                        local b = s:byte(len)
                        len = len - 1
                        if b < 128 or b >= 192 then break end
                    end
                    uiState.vaultSearch = s:sub(1, len)
                    uiState.vaultPage = 1
                    FN.drawUI()
                elseif p1 == keys.enter or p1 == keys.escape then
                    uiState.vaultSearching = false
                    FN.drawUI()
                end
            else
                if p1 == keys.escape or p1 == keys.q then
                    FN.handleButton("close_vault")
                    FN.drawUI()
                elseif p1 == keys.slash then
                    uiState.vaultSubTab = "storage"
                    uiState.vaultSearching = true
                    FN.drawUI()
                elseif p1 == keys.tab then
                    FN.handleButton(uiState.vaultSubTab == "storage" and "v_tab_fld" or (uiState.vaultSubTab == "fluids" and "v_tab_cap" or "v_tab_str"))
                    FN.drawUI()
                end
            end
        elseif uiState.mode == "menu" then
            if uiState.menuSearching then
                if p1 == keys.backspace then
                    local ms = uiState.menuSearch
                    local len = #ms
                    while len > 0 do
                        local b = ms:byte(len)
                        len = len - 1
                        if b < 128 or b >= 192 then break end
                    end
                    uiState.menuSearch = ms:sub(1, len)
                    uiState.page = 1
                    FN.drawUI()
                elseif p1 == keys.enter or p1 == keys.escape then
                    uiState.menuSearching = false
                    FN.drawUI()
                end
            elseif p1 == keys.slash then
                uiState.menuSearching = true
                FN.drawUI()
            elseif p1 == keys.f then
                FN.handleButton("toggle_fav")
                FN.drawUI(true)
            elseif p1 == keys.up then
                FN.moveSelection(-1)
                FN.drawUI()
            elseif p1 == keys.down then
                FN.moveSelection(1)
                FN.drawUI()
            elseif p1 == keys.left then
                FN.handleButton("prev_page")
                FN.drawUI()
            elseif p1 == keys.right then
                FN.handleButton("next_page")
                FN.drawUI()
            elseif p1 == keys.c then
                FN.handleButton("open_cart")
                FN.drawUI()
            elseif p1 == keys.p then
                FN.handleButton("open_auto")
                FN.drawUI()
            elseif p1 == keys.a then
                FN.handleButton("add_cart")
                FN.drawUI()
            elseif p1 == keys.enter then
                if #uiState.cart > 0 then
                    FN.handleButton("start_cart")
                else
                    FN.handleButton("start")
                end
                FN.drawUI()
            end
        end
    end
end
