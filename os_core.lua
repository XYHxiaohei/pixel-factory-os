FN = {}
CONFIG = {
ENABLE_CN_UI = false,
CN_CHAR_WIDTH = 2,
ROLE = "host",
AUTO_POCKET_REMOTE = true,
WIRELESS_CHANNEL = 6699,
CONFIG_FILE = "factory_config.lua",
EXPRESS_ADDRESSES = { "工地", "宿舍", "停机坪", "仓库" },
AUTO_PRINT_RECEIPT = false,
DICT_FILE = "factory_dict.lua",
DICT_DIR = "dicts",
RECIPE_FILE = "factory_recipes.lua",
RECIPE_DIR = "recipes",
AUTO_SAVE_FILE = "/factory_auto.cfg",
FAVS_SAVE_FILE = "/factory_favs.cfg",
VAULT_FAVS_SAVE_FILE = "/factory_vfavs.cfg",
PREF_RECIPES_SAVE_FILE = "/factory_pref_recipes.cfg",
PREF_TAGS_SAVE_FILE = "/factory_pref_tags.cfg",
AUTO_HIDE_UNSEEN_MODS = false,
SEEN_MODS_SAVE_FILE = "/factory_seen_mods.cfg",
HIDDEN_SAVE_FILE = "/factory_hidden.cfg",
KITS_SAVE_FILE = "/factory_kits.cfg",
ALERTS_SAVE_FILE = "/factory_alerts.cfg",
HISTORY_SAVE_FILE = "/factory_history.cfg",
REDSTONE_RULES = {},
STOCK_ALERTS = {
["minecraft:iron_ingot"] = 64,
["minecraft:copper_ingot"] = 64,
["create:zinc_ingot"] = 32,
["minecraft:gold_ingot"] = 32,
["minecraft:redstone"] = 64,
["minecraft:coal"] = 64,
["minecraft:andesite"] = 128
},
LOADOUT_PRESETS = {
{ name = "动力传动包", en = "Kinetic Kit", items = { { "create:shaft", 32 }, { "create:cogwheel", 16 }, { "create:large_cogwheel", 8 }, { "create:gearbox", 4 }, { "create:encased_chain_drive", 8 }, { "create:wrench", 1 } } },
{ name = "传送带物流包", en = "Logistics Kit", items = { { "create:belt_connector", 16 }, { "create:andesite_funnel", 8 }, { "create:brass_funnel", 4 }, { "create:chute", 8 }, { "create:depot", 4 } } },
{ name = "流体管道包", en = "Fluid Kit", items = { { "create:fluid_pipe", 32 }, { "create:mechanical_pump", 4 }, { "create:fluid_tank", 8 }, { "create:fluid_valve", 4 }, { "create:wrench", 1 } } },
{ name = "建筑基础包", en = "Builder Kit", items = { { "minecraft:torch", 64 }, { "minecraft:scaffolding", 64 }, { "minecraft:cobblestone", 64 }, { "minecraft:oak_planks", 64 } } }
},
STORAGE = {},
FLUID_TANKS = {},
STRESSOMETERS = {},
SPEEDOMETERS = {},
SPEED_CONTROLLERS = {},
MONITOR_MAIN = "",
MONITOR_VAULT = "",
EXTERNAL_VAULT_NODE = false,
OUTPUT_CHEST = "",
INPUT_CHEST = "",
INTAKE_INTERVAL = 2,
PACKAGER_BUFFERS = {},
PACKAGER_TARGET = "",
PACKAGER_INTERVAL = 0.5,
DEPOT_DEPLOYER = "", DEPLOYER = "", DEPOT_PRESS = "", DEPOT_SPOUT = "", SPOUT = "",
BASIN_COMPACT = "", BURNER_COMPACT = "", BASIN_MIXER = "", BURNER_MIXER = "",
DEPOT_WASH = "", DEPOT_SMELT = "", DEPOT_SMOKE = "", DEPOT_HAUNT = "",
CRUSHER_IN = "", CRUSHER_OUT = "", SAW_IN = "", SAW_OUT = "",
CRAFTER_GRID = {
{ "", "", "", "", "" }, { "", "", "", "", "" }, { "", "", "", "", "" },
{ "", "", "", "", "" }, { "", "", "", "", "" }
},
CRAFTER_OUT = "",
CRAFTER_REDSTONE_RELAY = "",
CRAFTER_REDSTONE_SIDE = "",
USE_BURNER_FLUID = true,
BURNER_FLUID = "minecraft:lava",
BURNER_FLUID_MB = 100,
FUEL_HEATED = "minecraft:coal",
FUEL_SUPERHEATED = "create:blaze_cake",
BOILER_FUEL_CHESTS = {},
BOILER_DEFAULT_FUELS = {
"createdieselgenerators:chip_wood_block",
"minecraft:coal",
"minecraft:charcoal",
"createdieselgenerators:wood_chip",
"minecraft:blaze_rod",
},
BOILER_FLUID_TANKS = {},
BOILER_DEFAULT_FLUIDS = {
"createdieselgenerators:biodiesel",
"createdieselgenerators:diesel",
"createdieselgenerators:gasoline",
"minecraft:lava",
},
TAG_OVERRIDES = {},
ENABLE_VOICE = true,
VOICE_RADIUS = 48,
VOICE_COOLDOWN = 15,
ENABLE_FLAP_DISPLAY = true,
BATCH_SIZE = 16,
POLL_INTERVAL = 0.05,
DEFAULT_TARGET = 16,
AUTO_CHECK_INTERVAL = 5,
LOW_FLUID_PCT = 15
}
CN_NAMES = {}
ITEM_CN = {}
FLUID_CN = {}
QTY_SLIDER_STEPS = { 1, 4, 8, 12, 16, 24, 32, 48, 64, 80, 96, 112, 128, 160, 192, 224, 256 }
local lastYieldClock = os.clock()
function FN.yieldTick(minGap)
local now = os.clock()
if (now - lastYieldClock) < (minGap or 1.0) then return end
lastYieldClock = now
local tok = "_yd_" .. tostring(now)
os.queueEvent(tok)
local saved = {}
while true do
local ev = { os.pullEventRaw() }
if ev[1] == "terminate" then error("Terminated", 0) end
if ev[1] == tok then break end
table.insert(saved, ev)
end
local upk = table.unpack or unpack
for _, ev in ipairs(saved) do os.queueEvent(upk(ev)) end
lastYieldClock = os.clock()
end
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
if uiState and type(CONFIG.EXPRESS_ADDRESSES) == "table" and #CONFIG.EXPRESS_ADDRESSES > 0 then
uiState.expAddrs = CONFIG.EXPRESS_ADDRESSES
if (uiState.expAddrIdx or 1) > #uiState.expAddrs then
uiState.expAddrIdx = 1
end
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
FN.yieldTick(1.0)
end
end
end
end
if baseOk or packCount > 0 then
CN_NAMES = newCN
ITEM_CN = newItem
FLUID_CN = newFluid
MOD_CN = newMod
return true, nil
end
return false, baseErr
end
function FN.loadExternalRecipes(M)
local loadedAny = false
local p = FN.resolveConfigPath(CONFIG.RECIPE_FILE or "factory_recipes.lua")
if p then
FN.yieldTick(1.0)
local regFn = dofile(p)
if type(regFn) == "function" then
regFn(M)
loadedAny = true
end
FN.yieldTick(1.0)
end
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
FN.yieldTick(1.0)
if ok and type(regFn) == "function" then
local okRun = pcall(regFn, M)
if okRun then loadedAny = true end
FN.yieldTick(1.0)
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
role = CONFIG.ROLE
if CONFIG.AUTO_POCKET_REMOTE and pocket ~= nil then
role = "remote"
end
function tr(en, cn)
if CONFIG.ENABLE_CN_UI and cn then return cn end
return en
end
function ico(ascii, uni)
if CONFIG.ENABLE_CN_UI and uni then return uni end
return ascii
end
function recLabel(recOrName)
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
function utf8Width(s)
s = tostring(s or "")
if not CONFIG.ENABLE_CN_UI then return #s end
local w = 0
local i = 1
local cnW = CONFIG.CN_CHAR_WIDTH or 2
while true do
local b = s:byte(i)
if not b then break end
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
function utf8Truncate(s, maxW)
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
local i = 1
local cnW = CONFIG.CN_CHAR_WIDTH or 2
while true do
local b = s:byte(i)
if not b then break end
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
local PY_RAW = {
a = "啊阿埃挨哎唉哀皑癌蔼矮艾碍爱隘鞍氨安俺按暗岸胺案肮昂盎凹敖熬翱袄傲奥懊澳",
b = "芭捌扒叭吧笆八疤巴拔跋靶把耙坝霸罢爸白柏百摆佰败拜稗斑班搬扳般颁板版扮拌伴瓣半办绊邦帮梆榜膀绑棒磅蚌镑傍谤苞胞包褒剥薄雹保堡饱宝抱报暴豹鲍爆杯碑悲卑北辈背贝钡倍狈备惫焙被奔苯本笨崩绷甭泵蹦迸逼鼻比鄙笔彼碧蓖蔽毕毙毖币庇痹闭敝弊必辟壁臂避陛鞭边编贬扁便变卞辨辩辫遍标彪膘表鳖憋别瘪彬斌濒滨宾摈兵冰柄丙秉饼炳病并玻菠播拨钵波博勃搏铂箔伯帛舶脖膊渤泊驳捕卜哺补埠不布步簿部怖孢煲蝙铋钯",
c = "擦猜裁材才财睬踩采彩菜蔡餐参蚕残惭惨灿苍舱仓沧藏操糙槽曹草厕策侧册测层蹭插叉茬茶查碴搽察岔差诧拆柴豺搀掺蝉馋谗缠铲产阐颤昌猖场尝常长偿肠厂敞畅唱倡超抄钞朝嘲潮巢吵炒车扯撤掣彻澈郴臣辰尘晨忱沉陈趁衬撑称城橙成呈乘程惩澄诚承逞骋秤吃痴持匙池迟弛驰耻齿侈尺赤翅斥炽充冲虫崇宠抽酬畴踌稠愁筹仇绸瞅丑臭初出橱厨躇锄雏滁除楚础储矗搐触处揣川穿椽传船喘串疮窗幢床闯创吹炊捶锤垂春椿醇唇淳纯蠢戳绰疵茨磁雌辞慈瓷词此刺赐次聪葱囱匆从丛凑粗醋簇促蹿篡窜摧崔催脆瘁粹淬翠村存寸磋撮搓措挫错槌",
d = "搭达答瘩打大呆歹傣戴带殆代贷袋待逮怠耽担丹单郸掸胆旦氮但惮淡诞弹蛋当挡党荡档刀捣蹈倒岛祷导到稻悼道盗德得的蹬灯登等瞪凳邓堤低滴迪敌笛狄涤翟嫡抵底地蒂第帝弟递缔颠掂滇碘点典靛垫电佃甸店惦奠淀殿碉叼雕凋刁掉吊钓调跌爹碟蝶迭谍叠丁盯叮钉顶鼎锭定订丢东冬董懂动栋侗恫冻洞兜抖斗陡豆逗痘都督毒犊独读堵睹赌杜镀肚度渡妒端短锻段断缎堆兑队对墩吨蹲敦顿囤钝盾遁掇哆多夺垛躲朵跺舵剁惰堕炖蚪蠹邸",
e = "蛾峨鹅俄额讹娥恶厄扼遏鄂饿恩而儿耳尔饵洱二贰锇",
f = "发罚筏伐乏阀法珐藩帆番翻樊矾钒繁凡烦反返范贩犯饭泛坊芳方肪房防妨仿访纺放菲非啡飞肥匪诽吠肺废沸费芬酚吩氛分纷坟焚汾粉奋份忿愤粪丰封枫蜂峰锋风疯烽逢冯缝讽奉凤佛否夫敷肤孵扶拂辐幅氟符伏俘服浮涪福袱弗甫抚辅俯釜斧脯腑府腐赴副覆赋复傅付阜父腹负富讣附妇缚咐绯蝠",
g = "噶嘎该改概钙盖溉干甘杆柑竿肝赶感秆敢赣冈刚钢缸肛纲岗港杠篙皋高膏羔糕搞镐稿告哥歌搁戈鸽胳疙割革葛格蛤阁隔铬个各给根跟耕更庚羹埂耿梗工攻功恭龚供躬公宫弓巩汞拱贡共钩勾沟苟狗垢构购够辜菇咕箍估沽孤姑鼓古蛊骨谷股故顾固雇刮瓜剐寡挂褂乖拐怪棺关官冠观管馆罐惯灌贯光广逛瑰规圭硅归龟闺轨鬼诡癸桂柜跪贵刽辊滚棍锅郭国果裹过鲑钴坩埚",
h = "哈骸孩海氦亥害骇酣憨邯韩含涵寒函喊罕翰撼捍旱憾悍焊汗汉夯杭航壕嚎豪毫郝好耗号浩呵喝荷菏核禾和何合盒貉阂河涸赫褐鹤贺嘿黑痕很狠恨哼亨横衡恒轰哄烘虹鸿洪宏弘红喉侯猴吼厚候后呼乎忽瑚壶葫胡蝴狐糊湖弧虎唬护互沪户花哗华猾滑画划化话槐徊怀淮坏欢环桓还缓换患唤痪豢焕涣宦幻荒慌黄磺蝗簧皇凰惶煌晃幌恍谎灰挥辉徽恢蛔回毁悔慧卉惠晦贿秽会烩汇讳诲绘荤昏婚魂浑混豁活伙火获或惑霍货祸桦馄",
j = "击圾基机畸稽积箕肌饥迹激讥鸡姬绩缉吉极棘辑籍集及急疾汲即嫉级挤几脊己蓟技冀季伎祭剂悸济寄寂计记既忌际妓继纪嘉枷夹佳家加荚颊贾甲钾假稼价架驾嫁歼监坚尖笺间煎兼肩艰奸缄茧检柬碱硷拣捡简俭剪减荐槛鉴践贱见键箭件健舰剑饯渐溅涧建僵姜将浆江疆蒋桨奖讲匠酱降蕉椒礁焦胶交郊浇骄娇嚼搅铰矫侥脚狡角饺缴绞剿教酵轿较叫窖揭接皆秸街阶截劫节桔杰捷睫竭洁结解姐戒藉芥界借介疥诫届巾筋斤金今津襟紧锦仅谨进靳晋禁近烬浸尽劲荆兢茎睛晶鲸京惊精粳经井警景颈静境敬镜径痉靖竟竞净炯窘揪究纠玖韭久灸九酒厩救旧臼舅咎就疚鞠拘狙疽居驹菊局咀矩举沮聚拒据巨具距踞锯俱句惧炬剧捐鹃娟倦眷卷绢撅攫抉掘倔爵觉决诀绝均菌钧军君峻俊竣浚郡骏戟蕨阱橘",
k = "喀咖卡咯开揩楷凯慨刊堪勘坎砍看康慷糠扛抗亢炕考拷烤靠坷苛柯棵磕颗科壳咳可渴克刻客课肯啃垦恳坑吭空恐孔控抠口扣寇枯哭窟苦酷库裤夸垮挎跨胯块筷侩快宽款匡筐狂框矿眶旷况亏盔岿窥葵奎魁傀馈愧溃坤昆捆困括扩廓阔蝌铠骷",
l = "垃拉喇蜡腊辣啦莱来赖蓝婪栏拦篮阑兰澜谰揽览懒缆烂滥琅榔狼廊郎朗浪捞劳牢老佬姥酪烙涝勒乐雷镭蕾磊累儡垒擂肋类泪棱楞冷厘梨犁黎篱狸离漓理李里鲤礼莉荔吏栗丽厉励砾历利傈例俐痢立粒沥隶力璃哩俩联莲连镰廉怜涟帘敛脸链恋炼练粮凉梁粱良两辆量晾亮谅撩聊僚疗燎寥辽潦了撂镣廖料列裂烈劣猎琳林磷霖临邻鳞淋凛赁吝拎玲菱零龄铃伶羚凌灵陵岭领另令溜琉榴硫馏留刘瘤流柳六龙聋咙笼窿隆垄拢陇楼娄搂篓漏陋芦卢颅庐炉掳卤虏鲁麓碌露路赂鹿潞禄录陆戮驴吕铝侣旅履屡缕虑氯律率滤绿峦挛孪滦卵乱掠略抡轮伦仑沦纶论萝螺罗逻锣箩骡裸落洛骆络髅锂铑钌",
m = "妈麻玛码蚂马骂嘛吗埋买麦卖迈脉瞒馒蛮满蔓曼慢漫谩芒茫盲氓忙莽猫茅锚毛矛铆卯茂冒帽貌贸么玫枚梅酶霉煤没眉媒镁每美昧寐妹媚门闷们萌蒙檬盟锰猛梦孟眯醚靡糜迷谜弥米秘觅泌蜜密幂棉眠绵冕免勉娩缅面苗描瞄藐秒渺庙妙蔑灭民抿皿敏悯闽明螟鸣铭名命谬摸摹蘑模膜磨摩魔抹末莫墨默沫漠寞陌谋牟某拇牡亩姆母墓暮幕募慕木目睦牧穆哞眸莓螨焖",
n = "拿哪呐钠那娜纳氖乃奶耐奈南男难囊挠脑恼闹淖呢馁内嫩能妮霓倪泥尼拟你匿腻逆溺蔫拈年碾撵捻念娘酿鸟尿捏聂孽啮镊镍涅您柠狞凝宁拧泞牛扭钮纽脓浓农弄奴努怒女暖虐疟挪懦糯诺弩黏",
o = "哦欧鸥殴藕呕偶沤",
p = "啪趴爬帕怕琶拍排牌徘湃派攀潘盘磐盼畔判叛乓庞旁耪胖抛咆刨炮袍跑泡呸胚培裴赔陪配佩沛喷盆砰抨烹澎彭蓬棚硼篷膨朋鹏捧碰坯砒霹批披劈琵毗啤脾疲皮匹痞僻屁譬篇偏片骗飘漂瓢票撇瞥拼频贫品聘乒坪苹萍平凭瓶评屏坡泼颇婆破魄迫粕剖扑铺仆莆葡菩蒲埔朴圃普浦谱曝瀑珀",
q = "期欺栖戚妻七凄漆柒沏其棋奇歧畦崎脐齐旗祈祁骑起岂乞企启契砌器气迄弃汽泣讫掐恰洽牵扦钎铅千迁签仟谦乾黔钱钳前潜遣浅谴堑嵌欠歉枪呛腔羌墙蔷强抢橇锹敲悄桥瞧乔侨巧鞘撬翘峭俏窍切茄且怯窃钦侵亲秦琴勤芹擒禽寝沁青轻氢倾卿清擎晴氰情顷请庆琼穷秋丘邱球求囚酋泅趋区蛆曲躯屈驱渠取娶龋趣去圈颧权醛泉全痊拳犬券劝缺炔瘸却鹊榷确雀裙群犰",
r = "然燃冉染瓤壤攘嚷让饶扰绕惹热壬仁人忍韧任认刃妊纫扔仍日戎茸蓉荣融熔溶容绒冗揉柔肉茹蠕儒孺如辱乳汝入褥软阮蕊瑞锐闰润若弱",
s = "撒洒萨腮鳃塞赛三叁伞散桑嗓丧搔骚扫嫂瑟色涩森僧莎砂杀刹沙纱傻啥煞筛晒珊苫杉山删煽衫闪陕擅赡膳善汕扇缮墒伤商赏晌上尚裳梢捎稍烧芍勺韶少哨邵绍奢赊蛇舌舍赦摄射慑涉社设砷申呻伸身深娠绅神沈审婶甚肾慎渗声生甥牲升绳省盛剩胜圣师失狮施湿诗尸虱十石拾时什食蚀实识史矢使屎驶始式示士世柿事拭誓逝势是嗜噬适仕侍释饰氏市恃室视试收手首守寿授售受瘦兽蔬枢梳殊抒输叔舒淑疏书赎孰熟薯暑曙署蜀黍鼠属术述树束戍竖墅庶数漱恕刷耍摔衰甩帅栓拴霜双爽谁水睡税吮瞬顺舜说硕朔烁斯撕嘶思私司丝死肆寺嗣四伺似饲巳松耸怂颂送宋讼诵搜艘擞嗽苏酥俗素速粟僳塑溯宿诉肃酸蒜算虽隋随绥髓碎岁穗遂隧祟孙损笋蓑梭唆缩琐索锁所燧",
t = "塌他它她塔獭挞蹋踏胎苔抬台泰酞太态汰坍摊贪瘫滩坛檀痰潭谭谈坦毯袒碳探叹炭汤塘搪堂棠膛唐糖倘躺淌趟烫掏涛滔绦萄桃逃淘陶讨套特藤腾疼誊梯剔踢锑提题蹄啼体替嚏惕涕剃屉天添填田甜恬舔腆挑条迢眺跳贴铁帖厅听烃汀廷停亭庭挺艇通桐酮瞳同铜彤童桶捅筒统痛偷投头透凸秃突图徒途涂屠土吐兔湍团推颓腿蜕褪退吞屯臀拖托脱鸵陀驮驼椭妥拓唾恸豚钛饨",
w = "挖哇蛙洼娃瓦袜歪外豌弯湾玩顽丸烷完碗挽晚皖惋宛婉万腕汪王亡枉网往旺望忘妄威巍微危韦违桅围唯惟为潍维苇萎委伟伪尾纬未蔚味畏胃喂魏位渭谓尉慰卫瘟温蚊文闻纹吻稳紊问嗡翁瓮挝蜗涡窝我斡卧握沃巫呜钨乌污诬屋无芜梧吾吴毋武五捂午舞伍侮坞戊雾晤物勿务悟误鹉",
x = "昔熙析西硒矽晰嘻吸锡牺稀息希悉膝夕惜熄烯溪汐犀檄袭席习媳喜铣洗系隙戏细瞎虾匣霞辖暇峡侠狭下厦夏吓掀锨先仙鲜纤咸贤衔舷闲涎弦嫌显险现献县腺馅羡宪陷限线相厢镶香箱襄湘乡翔祥详想响享项巷橡像向象萧硝霄削哮嚣销消宵淆晓小孝校肖啸笑效楔些歇蝎鞋协挟携邪斜胁谐写械卸蟹懈泄泻谢屑薪芯锌欣辛新忻心信衅星腥猩惺兴刑型形邢行醒幸杏性姓兄凶胸匈汹雄熊休修羞朽嗅锈秀袖绣墟戌需虚嘘须徐许蓄酗叙旭序畜恤絮婿绪续轩喧宣悬旋玄选癣眩绚靴薛学穴雪血勋熏循旬询寻驯巡殉汛训讯逊迅藓鳕",
y = "压押鸦鸭呀丫芽牙蚜崖衙涯雅哑亚讶焉咽阉烟淹盐严研蜒岩延言颜阎炎沿奄掩眼衍演艳堰燕厌砚雁唁彦焰宴谚验殃央鸯秧杨扬佯疡羊洋阳氧仰痒养样漾邀腰妖瑶摇尧遥窑谣姚咬舀药要耀椰噎耶爷野冶也页掖业叶曳腋夜液一壹医揖铱依伊衣颐夷遗移仪胰疑沂宜姨彝椅蚁倚已乙矣以艺抑易邑屹亿役臆逸肄疫亦裔意毅忆义益溢诣议谊译异翼翌绎茵荫因殷音阴姻吟银淫寅饮尹引隐印英樱婴鹰应缨莹萤营荧蝇迎赢盈影颖硬映哟拥佣臃痈庸雍踊蛹咏泳涌永恿勇用幽优悠忧尤由邮铀犹油游酉有友右佑釉诱又幼迂淤于盂榆虞愚舆余俞逾鱼愉渝渔隅予娱雨与屿禹宇语羽玉域芋郁吁遇喻峪御愈欲狱育誉浴寓裕预豫驭鸳渊冤元垣袁原援辕园员圆猿源缘远苑愿怨院曰约越跃钥岳粤月悦阅耘云郧匀陨允运蕴酝晕韵孕曜狳疣螈鱿鹦柚",
z = "匝砸杂栽哉灾宰载再在咱攒暂赞赃脏葬遭糟凿藻枣早澡蚤躁噪造皂灶燥责择则泽贼怎增憎曾赠扎喳渣札轧铡闸眨栅榨咋乍炸诈摘斋宅窄债寨瞻毡詹粘沾盏斩辗崭展蘸栈占战站湛绽樟章彰漳张掌涨杖丈帐账仗胀瘴障招昭找沼赵照罩兆肇召遮折哲蛰辙者锗蔗这浙珍斟真甄砧臻贞针侦枕疹诊震振镇阵蒸挣睁征狰争怔整拯正政帧症郑证芝枝支吱蜘知肢脂汁之织职直植殖执值侄址指止趾只旨纸志挚掷至致置帜峙制智秩稚质炙痔滞治窒中盅忠钟衷终种肿重仲众舟周州洲诌粥轴肘帚咒皱宙昼骤珠株蛛朱猪诸诛逐竹烛煮拄瞩嘱主著柱助蛀贮铸筑住注祝驻抓爪拽专砖转撰赚篆桩庄装妆撞壮状椎锥追赘坠缀谆准捉拙卓桌琢茁酌啄着灼浊兹咨资姿滋淄孜紫仔籽滓子自渍字鬃棕踪宗综总纵邹走奏揍租足卒族祖诅阻组钻纂嘴醉最罪尊遵昨左佐柞做作坐座赭粽",
}
local PY_MAP = nil
local PY_CACHE = {}
local function ensurePinyinMap()
if PY_MAP then return end
PY_MAP = {}
for letter, str in pairs(PY_RAW) do
local i = 1
while true do
local b = str:byte(i)
if not b then break end
local step = (b < 128) and 1 or ((b < 224) and 2 or ((b < 240) and 3 or 4))
PY_MAP[str:sub(i, i + step - 1)] = letter
i = i + step
end
end
PY_RAW = nil
end
function FN.toPinyinInitials(s)
if type(s) ~= "string" or s == "" then return "" end
local cached = PY_CACHE[s]
if cached ~= nil then return cached end
ensurePinyinMap()
local out = {}
local i = 1
while true do
local b = s:byte(i)
if not b then break end
if b < 128 then
if (b >= 48 and b <= 57) or (b >= 65 and b <= 90) or (b >= 97 and b <= 122) then
table.insert(out, string.char((b >= 65 and b <= 90) and (b + 32) or b))
end
i = i + 1
else
local step = (b < 224) and 2 or ((b < 240) and 3 or 4)
local ch = s:sub(i, i + step - 1)
local py = PY_MAP[ch]
if py then table.insert(out, py) end
i = i + step
end
end
local res = table.concat(out)
PY_CACHE[s] = res
return res
end
RECIPES = {}
RECIPE_BY_OUTPUT = {}
RECIPES_BY_OUTPUT = {}
RECIPE_BY_NAME = {}
TAG_FALLBACK_MAP = {
["c:dusts/redstone"] = "minecraft:redstone",
["forge:dusts/redstone"] = "minecraft:redstone",
["c:dusts/glowstone"] = "minecraft:glowstone_dust",
["forge:dusts/glowstone"] = "minecraft:glowstone_dust",
["c:gems/quartz"] = "minecraft:quartz",
["forge:gems/quartz"] = "minecraft:quartz",
["c:gems/diamond"] = "minecraft:diamond",
["c:gems/emerald"] = "minecraft:emerald",
["c:gems/lapis"] = "minecraft:lapis_lazuli",
["c:gems/amethyst"] = "minecraft:amethyst_shard",
["c:ingots/iron"] = "minecraft:iron_ingot",
["forge:ingots/iron"] = "minecraft:iron_ingot",
["c:ingots/gold"] = "minecraft:gold_ingot",
["forge:ingots/gold"] = "minecraft:gold_ingot",
["c:ingots/copper"] = "minecraft:copper_ingot",
["forge:ingots/copper"] = "minecraft:copper_ingot",
["c:ingots/netherite"] = "minecraft:netherite_ingot",
["c:ingots/zinc"] = "create:zinc_ingot",
["forge:ingots/zinc"] = "create:zinc_ingot",
["c:ingots/brass"] = "create:brass_ingot",
["forge:ingots/brass"] = "create:brass_ingot",
["c:nuggets/iron"] = "minecraft:iron_nugget",
["c:nuggets/gold"] = "minecraft:gold_nugget",
["c:nuggets/copper"] = "create:copper_nugget",
["c:nuggets/zinc"] = "create:zinc_nugget",
["c:nuggets/brass"] = "create:brass_nugget",
["c:plates/iron"] = "create:iron_sheet",
["forge:plates/iron"] = "create:iron_sheet",
["c:plates/gold"] = "create:golden_sheet",
["forge:plates/gold"] = "create:golden_sheet",
["c:plates/copper"] = "create:copper_sheet",
["forge:plates/copper"] = "create:copper_sheet",
["c:plates/brass"] = "create:brass_sheet",
["forge:plates/brass"] = "create:brass_sheet",
["c:rods/wooden"] = "minecraft:stick",
["c:rods/blaze"] = "minecraft:blaze_rod",
["c:strings"] = "minecraft:string",
["c:feathers"] = "minecraft:feather",
["c:leathers"] = "minecraft:leather",
["c:slime_balls"] = "minecraft:slime_ball",
["c:slimeballs"] = "minecraft:slime_ball",
["c:ender_pearls"] = "minecraft:ender_pearl",
["c:gunpowders"] = "minecraft:gunpowder",
["c:bones"] = "minecraft:bone",
["c:eggs"] = "minecraft:egg",
["c:obsidians"] = "minecraft:obsidian",
["c:sands"] = "minecraft:sand",
["c:sands/colorless"] = "minecraft:sand",
["c:sands/red"] = "minecraft:red_sand",
["c:sandstone"] = "minecraft:sandstone",
["c:raw_materials/iron"] = "minecraft:raw_iron",
["c:raw_materials/gold"] = "minecraft:raw_gold",
["c:raw_materials/copper"] = "minecraft:raw_copper",
["c:raw_materials/zinc"] = "create:raw_zinc",
["c:fences"] = "minecraft:oak_fence",
["c:fence_gates"] = "minecraft:oak_fence_gate",
["c:gravels"] = "minecraft:gravel",
["c:cobblestones"] = "minecraft:cobblestone",
["c:stones"] = "minecraft:stone",
["c:glass_blocks"] = "minecraft:glass",
["c:glass_blocks/colorless"]= "minecraft:glass",
["c:glass_panes"] = "minecraft:glass_pane",
["c:chests"] = "minecraft:chest",
["c:chests/wooden"] = "minecraft:chest",
["c:barrels"] = "minecraft:barrel",
["c:barrels/wooden"] = "minecraft:barrel",
["c:stripped_logs"] = "minecraft:stripped_oak_log",
["c:stripped_woods"] = "minecraft:stripped_oak_log",
["minecraft:planks"] = "minecraft:oak_planks",
["minecraft:logs"] = "minecraft:oak_log",
["minecraft:wooden_slabs"] = "minecraft:oak_slab",
["minecraft:wool"] = "minecraft:white_wool",
["minecraft:coals"] = "minecraft:coal",
["minecraft:stone_crafting_materials"] = "minecraft:cobblestone",
["c:storage_blocks/iron"] = "minecraft:iron_block",
["c:storage_blocks/gold"] = "minecraft:gold_block",
["c:storage_blocks/copper"] = "minecraft:copper_block",
["c:storage_blocks/redstone"] = "minecraft:redstone_block",
["c:storage_blocks/zinc"] = "create:zinc_block",
["c:storage_blocks/brass"] = "create:brass_block",
["c:water"] = "minecraft:water",
["c:lava"] = "minecraft:lava",
["c:milk"] = "minecraft:milk",
["create:pulpifiable"] = "minecraft:oak_sapling",
["create:sandpaper"] = "create:sand_paper",
["minecraft:saplings"] = "minecraft:oak_sapling",
["minecraft:leaves"] = "minecraft:oak_leaves",
["minecraft:logs_that_burn"] = "minecraft:oak_log",
["minecraft:wooden_buttons"] = "minecraft:oak_button",
["minecraft:wooden_pressure_plates"] = "minecraft:oak_pressure_plate",
["minecraft:wooden_stairs"] = "minecraft:oak_stairs",
["minecraft:wooden_doors"] = "minecraft:oak_door",
["minecraft:wooden_trapdoors"] = "minecraft:oak_trapdoor",
["create:stone_types/andesite"] = "minecraft:andesite",
["create:stone_types/granite"] = "minecraft:granite",
["create:stone_types/diorite"] = "minecraft:diorite",
["create:stone_types/calcite"] = "minecraft:calcite",
["create:stone_types/dripstone"] = "minecraft:dripstone_block",
["create:stone_types/deepslate"] = "minecraft:deepslate",
["create:stone_types/tuff"] = "minecraft:tuff",
["create:stone_types/limestone"] = "create:limestone",
["create:stone_types/asurine"] = "create:asurine",
["create:stone_types/crimsite"] = "create:crimsite",
["create:stone_types/ochrum"] = "create:ochrum",
["create:stone_types/veridium"] = "create:veridium",
["create:stone_types/scoria"] = "create:scoria",
["create:stone_types/scorchia"] = "create:scorchia",
}
local function resolveTagId(id)
if type(id) ~= "string" then return id end
local isHash = (id:sub(1, 1) == "#")
local bare = isHash and id:sub(2) or id
if type(CONFIG.TAG_OVERRIDES) == "table" then
local ov = CONFIG.TAG_OVERRIDES[id] or CONFIG.TAG_OVERRIDES[bare] or CONFIG.TAG_OVERRIDES["#" .. bare]
if type(ov) == "string" and ov ~= "" then return ov end
end
if TAG_FALLBACK_MAP[bare] then return TAG_FALLBACK_MAP[bare] end
if isHash then
local dye = bare:match("^c:dyes/([%w_]+)$") or bare:match("^forge:dyes/([%w_]+)$")
if dye then return "minecraft:" .. dye .. "_dye" end
local ing = bare:match("^c:ingots/([%w_]+)$") or bare:match("^forge:ingots/([%w_]+)$")
if ing then return "minecraft:" .. ing .. "_ingot" end
local nug = bare:match("^c:nuggets/([%w_]+)$") or bare:match("^forge:nuggets/([%w_]+)$")
if nug then return "minecraft:" .. nug .. "_nugget" end
local parent = bare:match("^([^/]+)/")
if parent and TAG_FALLBACK_MAP[parent] then return TAG_FALLBACK_MAP[parent] end
end
return id
end
TAG_CANDIDATES = {
["create:pulpifiable"] = {
"minecraft:oak_sapling", "minecraft:spruce_sapling", "minecraft:birch_sapling",
"minecraft:jungle_sapling", "minecraft:acacia_sapling", "minecraft:dark_oak_sapling",
"minecraft:cherry_sapling", "minecraft:mangrove_propagule",
"createdieselgenerators:wood_chip", "minecraft:bamboo", "minecraft:sugar_cane",
"minecraft:paper", "minecraft:oak_log", "minecraft:spruce_log", "minecraft:birch_log",
"minecraft:oak_planks", "minecraft:spruce_planks"
},
["minecraft:saplings"] = {
"minecraft:oak_sapling", "minecraft:spruce_sapling", "minecraft:birch_sapling",
"minecraft:jungle_sapling", "minecraft:acacia_sapling", "minecraft:dark_oak_sapling",
"minecraft:cherry_sapling", "minecraft:mangrove_propagule"
},
["minecraft:planks"] = {
"minecraft:oak_planks", "minecraft:spruce_planks", "minecraft:birch_planks",
"minecraft:jungle_planks", "minecraft:acacia_planks", "minecraft:dark_oak_planks",
"minecraft:cherry_planks", "minecraft:mangrove_planks", "minecraft:bamboo_planks"
},
["minecraft:logs"] = {
"minecraft:oak_log", "minecraft:spruce_log", "minecraft:birch_log",
"minecraft:jungle_log", "minecraft:acacia_log", "minecraft:dark_oak_log",
"minecraft:cherry_log", "minecraft:mangrove_log"
},
["minecraft:logs_that_burn"] = {
"minecraft:oak_log", "minecraft:spruce_log", "minecraft:birch_log",
"minecraft:jungle_log", "minecraft:acacia_log", "minecraft:dark_oak_log",
"minecraft:cherry_log", "minecraft:mangrove_log"
},
["c:stripped_logs"] = {
"minecraft:stripped_oak_log", "minecraft:stripped_spruce_log", "minecraft:stripped_birch_log",
"minecraft:stripped_jungle_log", "minecraft:stripped_acacia_log", "minecraft:stripped_dark_oak_log",
"minecraft:stripped_cherry_log", "minecraft:stripped_mangrove_log"
},
["minecraft:wooden_slabs"] = {
"minecraft:oak_slab", "minecraft:spruce_slab", "minecraft:birch_slab",
"minecraft:jungle_slab", "minecraft:acacia_slab", "minecraft:dark_oak_slab",
"minecraft:cherry_slab", "minecraft:bamboo_slab"
},
["minecraft:wool"] = {
"minecraft:white_wool", "minecraft:light_gray_wool", "minecraft:gray_wool", "minecraft:black_wool",
"minecraft:brown_wool", "minecraft:red_wool", "minecraft:orange_wool", "minecraft:yellow_wool",
"minecraft:lime_wool", "minecraft:green_wool", "minecraft:cyan_wool", "minecraft:light_blue_wool",
"minecraft:blue_wool", "minecraft:purple_wool", "minecraft:magenta_wool", "minecraft:pink_wool"
},
["minecraft:coals"] = { "minecraft:coal", "minecraft:charcoal" },
["c:cobblestones"] = { "minecraft:cobblestone", "minecraft:cobbled_deepslate", "minecraft:blackstone" },
["c:stones"] = { "minecraft:stone", "minecraft:andesite", "minecraft:diorite", "minecraft:granite", "minecraft:deepslate" },
["c:sands"] = { "minecraft:sand", "minecraft:red_sand" },
["c:chests"] = { "minecraft:chest", "minecraft:trapped_chest" },
["c:chests/wooden"] = { "minecraft:chest", "minecraft:trapped_chest" },
["minecraft:leaves"] = {
"minecraft:oak_leaves", "minecraft:spruce_leaves", "minecraft:birch_leaves",
"minecraft:jungle_leaves", "minecraft:acacia_leaves", "minecraft:dark_oak_leaves",
"minecraft:cherry_leaves", "minecraft:mangrove_leaves"
},
}
TAG_ORIGINAL_ITEMS = {}
FLUID_IDS = { ["minecraft:water"] = true, ["minecraft:lava"] = true, ["minecraft:milk"] = true }
function FN.resolveTagDefault(tag)
if type(tag) ~= "string" or tag == "" then return tag end
local bare = (tag:sub(1, 1) == "#") and tag:sub(2) or tag
if TAG_ORIGINAL_ITEMS[bare] then return TAG_ORIGINAL_ITEMS[bare] end
local resolved = resolveTagId("#" .. bare)
if type(resolved) == "string" and resolved:sub(1, 1) ~= "#" then
return resolved
end
if TAG_CANDIDATES[bare] and TAG_CANDIDATES[bare][1] then
return TAG_CANDIDATES[bare][1]
end
return resolved
end
function FN.isFluidRecipe(rec)
if not rec or not rec.output then return false end
if rec.isFluidOut ~= nil then return rec.isFluidOut == true end
if rec.kind ~= "mix" and rec.kind ~= "compact" then return false end
if (tonumber(rec.outCount) or 1) > 64 then return true end
if FLUID_CN[rec.output] ~= nil or FLUID_IDS[rec.output] == true then return true end
for _, f in ipairs((uiState and uiState.fluidList) or {}) do
if f.id == rec.output then return true end
end
return false
end
local function recordTagOriginal(tk, resolved)
if tk and type(resolved) == "string" and resolved ~= "" and resolved:sub(1, 1) ~= "#" then
if not TAG_ORIGINAL_ITEMS[tk] then
TAG_ORIGINAL_ITEMS[tk] = resolved
end
end
end
local function extractTagKey(id)
if type(id) ~= "string" then return nil end
if id:sub(1, 1) == "#" then return id:sub(2) end
if TAG_FALLBACK_MAP[id] or TAG_CANDIDATES[id] then return id end
if type(CONFIG.TAG_OVERRIDES) == "table" and (CONFIG.TAG_OVERRIDES[id] or CONFIG.TAG_OVERRIDES["#" .. id]) then
return id
end
return nil
end
local function normalizeRecipeTags(rec)
if rec.base then
local tk = extractTagKey(rec.base)
if tk then rec.baseTag = tk end
rec.base = resolveTagId(rec.base)
recordTagOriginal(tk, rec.base)
end
if rec.held then
local tk = extractTagKey(rec.held)
if tk then rec.heldTag = tk end
rec.held = resolveTagId(rec.held)
recordTagOriginal(tk, rec.held)
end
if type(rec.inputs) == "table" then
for _, inp in ipairs(rec.inputs) do
if type(inp) == "table" and inp[1] then
local tk = extractTagKey(inp[1])
if tk then inp.tag = tk end
inp[1] = resolveTagId(inp[1])
recordTagOriginal(tk, inp[1])
end
end
end
if type(rec.fluids) == "table" then
for _, fl in ipairs(rec.fluids) do
if type(fl) == "table" and fl[1] then
fl[1] = resolveTagId(fl[1])
if fl[1] then FLUID_IDS[fl[1]] = true end
end
end
end
if type(rec.steps) == "table" then
for _, sp in ipairs(rec.steps) do
if sp.item then
local tk = extractTagKey(sp.item)
if tk then sp.itemTag = tk end
sp.item = resolveTagId(sp.item)
recordTagOriginal(tk, sp.item)
end
if sp.fluid then
sp.fluid = resolveTagId(sp.fluid)
if sp.fluid then FLUID_IDS[sp.fluid] = true end
end
end
end
if type(rec.grid) == "table" then
rec.gridTags = rec.gridTags or {}
for r = 1, #rec.grid do
local cell = rec.grid[r]
if type(cell) == "table" then
if cell.item then
local tk = extractTagKey(cell.item)
if tk then cell.itemTag = tk end
cell.item = resolveTagId(cell.item)
recordTagOriginal(tk, cell.item)
else
for c = 1, #cell do
if cell[c] then
local tk = extractTagKey(cell[c])
if tk then
rec.gridTags[r] = rec.gridTags[r] or {}
rec.gridTags[r][c] = tk
end
cell[c] = resolveTagId(cell[c])
recordTagOriginal(tk, cell[c])
end
end
end
end
end
end
end
local function recipeRouteSig(rec)
local parts = { tostring(rec.kind or ""), tostring(rec.output or ""), tostring(rec.base or "") }
if type(rec.inputs) == "table" then
local ins = {}
for _, inp in ipairs(rec.inputs) do
if type(inp) == "table" then
table.insert(ins, tostring(inp[1] or "") .. ":" .. tostring(inp[2] or 1))
end
end
table.sort(ins)
table.insert(parts, table.concat(ins, ","))
end
if type(rec.fluids) == "table" then
local fls = {}
for _, fl in ipairs(rec.fluids) do
if type(fl) == "table" then
table.insert(fls, tostring(fl[1] or "") .. ":" .. tostring(fl[2] or 0))
end
end
table.sort(fls)
table.insert(parts, table.concat(fls, ","))
end
return table.concat(parts, "|")
end
local function isUnpackRecipe(rec)
if not rec or not rec.output then return false end
local outId = tostring(rec.output)
local outCnt = tonumber(rec.outCount) or 1
if outCnt >= 4 and type(rec.inputs) == "table" and #rec.inputs == 1 and type(rec.inputs[1]) == "table" then
local inId = tostring(rec.inputs[1][1] or "")
local inCnt = tonumber(rec.inputs[1][2]) or 1
if inCnt == 1 and (inId:find("_block", 1, true) or inId:find("block_", 1, true) or inId:find("_ingot", 1, true))
and not outId:find("_block", 1, true) then
return true
end
end
return false
end
FN.isUnpackRecipe = isUnpackRecipe
local function registerOutputAlt(rec)
if not rec.output then return end
local list = RECIPES_BY_OUTPUT[rec.output]
if not list then
list = {}
RECIPES_BY_OUTPUT[rec.output] = list
end
for i, r in ipairs(list) do
if r == rec then return end
end
table.insert(list, rec)
local cur = RECIPE_BY_OUTPUT[rec.output]
if not cur or (isUnpackRecipe(cur) and not isUnpackRecipe(rec)) then
RECIPE_BY_OUTPUT[rec.output] = rec
end
end
local function addRecipe(rec)
if (#RECIPES % 500) == 0 then FN.yieldTick(1.0) end
normalizeRecipeTags(rec)
if (rec.kind == "mix" or rec.kind == "compact") and type(rec.inputs) == "table" then
local fixedInputs = {}
for _, inp in ipairs(rec.inputs) do
local id = type(inp) == "table" and inp[1] or nil
if id and FLUID_IDS[id] then
rec.fluids = rec.fluids or {}
local rawAmt = tonumber(inp[2]) or 1
local mb = (rawAmt <= 10) and (rawAmt * 25) or rawAmt
table.insert(rec.fluids, { id, mb })
else
table.insert(fixedInputs, inp)
end
end
rec.inputs = fixedInputs
end
rec.outCount = rec.outCount or 1
rec.baseName = rec.baseName or rec.name
local prev = RECIPE_BY_NAME[rec.name]
if prev then
if recipeRouteSig(prev) == recipeRouteSig(rec) then
local pIdx = (prev._idx and RECIPES[prev._idx] == prev) and prev._idx or nil
if not pIdx then
for i, r in ipairs(RECIPES) do
if r == prev then pIdx = i; break end
end
end
if pIdx then
rec._idx = pIdx
RECIPES[pIdx] = rec
end
if prev.output and RECIPES_BY_OUTPUT[prev.output] then
for i, r in ipairs(RECIPES_BY_OUTPUT[prev.output]) do
if r == prev then RECIPES_BY_OUTPUT[prev.output][i] = rec; break end
end
end
if RECIPE_BY_OUTPUT[prev.output] == prev then
RECIPE_BY_OUTPUT[prev.output] = rec
end
RECIPE_BY_NAME[rec.name] = rec
return
else
local base = rec.name
local cand = base .. " [" .. tostring(rec.kind or "alt") .. "]"
local n = 2
while RECIPE_BY_NAME[cand] do
cand = base .. " [" .. tostring(rec.kind or "alt") .. "#" .. tostring(n) .. "]"
n = n + 1
end
rec.name = cand
end
end
table.insert(RECIPES, rec)
rec._idx = #RECIPES
registerOutputAlt(rec)
RECIPE_BY_NAME[rec.name] = rec
end
local Builder = {}
function Builder.tag(tagName, items)
if type(tagName) ~= "string" or tagName == "" or type(items) ~= "table" then return end
local key = (tagName:sub(1, 1) == "#") and tagName:sub(2) or tagName
local list = TAG_CANDIDATES[key]
if type(list) ~= "table" then
list = {}
TAG_CANDIDATES[key] = list
end
local seen = {}
for _, existing in ipairs(list) do seen[existing] = true end
for _, id in ipairs(items) do
if type(id) == "string" and id ~= "" and id:sub(1, 1) ~= "#" and not seen[id] then
seen[id] = true
table.insert(list, id)
end
end
if #list > 0 and not TAG_FALLBACK_MAP[key] then
local bestDef = nil
for _, id in ipairs(list) do
if id:sub(1, 10) == "minecraft:" then bestDef = id; break end
end
if not bestDef then
for _, id in ipairs(list) do
if id:sub(1, 7) == "create:" then bestDef = id; break end
end
end
TAG_FALLBACK_MAP[key] = bestDef or list[1]
end
end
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
row = r + rowOff,
col = c + colOff,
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
function FN.wrapOpt(name)
if not name or name == "" then return nil end
return peripheral.wrap(name)
end
local EXCLUDED = {}
STATIONS = {}
local function exclude(name)
if name and name ~= "" then EXCLUDED[name] = true end
end
local excludedKeys = {
"OUTPUT_CHEST", "INPUT_CHEST", "PACKAGER_TARGET",
"DEPOT_DEPLOYER", "DEPLOYER", "DEPOT_PRESS", "DEPOT_SPOUT", "SPOUT",
"BASIN_COMPACT", "BURNER_COMPACT", "BASIN_MIXER", "BURNER_MIXER",
"DEPOT_WASH", "DEPOT_SMELT", "DEPOT_SMOKE", "DEPOT_HAUNT",
"CRUSHER_IN", "CRUSHER_OUT", "SAW_IN", "SAW_OUT", "CRAFTER_OUT"
}
function FN.getPackagerBufferList()
local out, seen = {}, {}
local function addRaw(raw)
if type(raw) == "string" then
if raw ~= "" and not seen[raw] then
seen[raw] = true
table.insert(out, raw)
end
elseif type(raw) == "table" then
for _, entry in ipairs(raw) do
local nm = (type(entry) == "table") and (entry.source or entry.target or entry[1]) or entry
if type(nm) == "string" and nm ~= "" and not seen[nm] then
seen[nm] = true
table.insert(out, nm)
end
end
end
end
addRaw(CONFIG.PACKAGER_BUFFERS)
if CONFIG.PACKAGER_COLLECT_DEFAULT_ON ~= false then
addRaw(CONFIG.PACKAGER_COLLECT_SOURCES)
end
return out
end
function FN.hasPackagerBuffers()
return #FN.getPackagerBufferList() > 0
end
function FN.getPackagerSec()
return math.max(0.2, tonumber(CONFIG.PACKAGER_INTERVAL) or 0.5)
end
function FN.rebuildStations()
EXCLUDED = {}
for _, k in ipairs(excludedKeys) do exclude(CONFIG[k]) end
for _, bName in ipairs(FN.getPackagerBufferList()) do exclude(bName) end
if type(CONFIG.CRAFTER_GRID) == "table" then
for r = 1, 5 do
local rowTbl = CONFIG.CRAFTER_GRID[r]
if type(rowTbl) == "table" then
for c = 1, 5 do exclude(rowTbl[c]) end
end
end
end
if type(CONFIG.BOILER_FUEL_CHESTS) == "table" then
for _, entry in ipairs(CONFIG.BOILER_FUEL_CHESTS) do
exclude(type(entry) == "table" and entry.target or entry)
end
end
if type(CONFIG.BOILER_FLUID_TANKS) == "table" then
for _, entry in ipairs(CONFIG.BOILER_FLUID_TANKS) do
exclude(type(entry) == "table" and entry.target or entry)
end
end
STATIONS = {}
if role == "host" then
STATIONS = {
deploy = { depotName = CONFIG.DEPOT_DEPLOYER, depot = FN.wrapOpt(CONFIG.DEPOT_DEPLOYER), toolName = CONFIG.DEPLOYER, tool = FN.wrapOpt(CONFIG.DEPLOYER) },
press = { depotName = CONFIG.DEPOT_PRESS, depot = FN.wrapOpt(CONFIG.DEPOT_PRESS) },
spout = { depotName = CONFIG.DEPOT_SPOUT, depot = FN.wrapOpt(CONFIG.DEPOT_SPOUT), spoutName = CONFIG.SPOUT, spout = FN.wrapOpt(CONFIG.SPOUT) },
compact = { basinName = CONFIG.BASIN_COMPACT, basin = FN.wrapOpt(CONFIG.BASIN_COMPACT), feederName = CONFIG.BURNER_COMPACT, feeder = FN.wrapOpt(CONFIG.BURNER_COMPACT) },
mix = { basinName = CONFIG.BASIN_MIXER, basin = FN.wrapOpt(CONFIG.BASIN_MIXER), feederName = CONFIG.BURNER_MIXER, feeder = FN.wrapOpt(CONFIG.BURNER_MIXER) },
wash = { depotName = CONFIG.DEPOT_WASH, depot = FN.wrapOpt(CONFIG.DEPOT_WASH) },
smelt = { depotName = CONFIG.DEPOT_SMELT, depot = FN.wrapOpt(CONFIG.DEPOT_SMELT) },
smoke = { depotName = CONFIG.DEPOT_SMOKE, depot = FN.wrapOpt(CONFIG.DEPOT_SMOKE) },
haunt = { depotName = CONFIG.DEPOT_HAUNT, depot = FN.wrapOpt(CONFIG.DEPOT_HAUNT) },
crush = { inName = CONFIG.CRUSHER_IN, inWrap = FN.wrapOpt(CONFIG.CRUSHER_IN), outName = CONFIG.CRUSHER_OUT, outWrap = FN.wrapOpt(CONFIG.CRUSHER_OUT) },
saw = { inName = CONFIG.SAW_IN, inWrap = FN.wrapOpt(CONFIG.SAW_IN), outName = CONFIG.SAW_OUT, outWrap = FN.wrapOpt(CONFIG.SAW_OUT) },
craft = { grid = {}, outName = CONFIG.CRAFTER_OUT, outWrap = FN.wrapOpt(CONFIG.CRAFTER_OUT), readyCount = 0 }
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
STORAGES = {}
TANKS = {}
STRESSOMETERS = {}
SPEEDOMETERS = {}
SPEED_CONTROLLERS = {}
outputChest = { name = CONFIG.OUTPUT_CHEST, wrap = nil }
inputChest = { name = CONFIG.INPUT_CHEST, wrap = nil }
packagerBufCache = {}
wirelessModem = nil
local wiredModem = nil
monitor = nil
monitorName = nil
vaultMonitor = nil
vaultMonitorName = nil
narrator = nil
flapDisplay = nil
lastFlapLines = {}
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
if uiState then uiState._expTickerChecked = false end
if FN.invalidateRecipeViewCache then FN.invalidateRecipeViewCache() end
outputChest.name = CONFIG.OUTPUT_CHEST
outputChest.wrap = FN.wrapOpt(CONFIG.OUTPUT_CHEST)
inputChest.name = CONFIG.INPUT_CHEST
inputChest.wrap = (CONFIG.INPUT_CHEST and CONFIG.INPUT_CHEST ~= "" and CONFIG.INPUT_CHEST ~= CONFIG.OUTPUT_CHEST) and FN.wrapOpt(CONFIG.INPUT_CHEST) or nil
packagerBufCache = {}
if #CONFIG.STORAGE > 0 then
for _, name in ipairs(CONFIG.STORAGE) do
if not EXCLUDED[name] then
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
"dropper", "dispenser", "brewing", "jukebox", "lectern", "composter",
"packager", "frogport"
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
local LOCAL_SIDES = { top = true, bottom = true, left = true, right = true, front = true, back = true }
for _, name in ipairs(peripheral.getNames()) do
if (not LOCAL_SIDES[name]) and (not EXCLUDED[name]) and isAutoStorage(name) then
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
local LOCAL_SIDES_T = { top = true, bottom = true, left = true, right = true, front = true, back = true }
for _, name in ipairs(peripheral.getNames()) do
if (not LOCAL_SIDES_T[name]) and (not EXCLUDED[name]) and isAutoTank(name) then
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
local mvCfg = tostring(CONFIG.MONITOR_VAULT or ""):lower()
local mvDisabled = (mvCfg == "nil" or mvCfg == "none" or mvCfg == "off" or mvCfg == "false")
or (CONFIG.EXTERNAL_VAULT_NODE == true and mvCfg == "")
if mvDisabled then
vaultMonitor = nil
vaultMonitorName = nil
elseif CONFIG.MONITOR_VAULT ~= "" then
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
narrator = peripheral.find("narrator") or peripheral.find("creative_narrator")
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
kind = "factory_dict_sync",
part = "meta",
enableCn = CONFIG.ENABLE_CN_UI == true,
cnWidth = CONFIG.CN_CHAR_WIDTH or 2,
fluids = FLUID_CN,
mods = MOD_CN,
})
local chunk, cnt, sentChunks = {}, 0, 0
for k, v in pairs(ITEM_CN) do
chunk[k] = v
cnt = cnt + 1
if cnt >= 400 then
FN.sendWireless({ kind = "factory_dict_sync", part = "items", entries = chunk, done = false })
chunk, cnt = {}, 0
sentChunks = sentChunks + 1
if sentChunks % 12 == 0 then
local tok = "_ds_" .. tostring(sentChunks)
os.queueEvent(tok)
local saved = {}
while true do
local ev = { os.pullEventRaw() }
if ev[1] == "terminate" then error("Terminated", 0) end
if ev[1] == tok then break end
table.insert(saved, ev)
end
for _, ev in ipairs(saved) do os.queueEvent((table.unpack or unpack)(ev)) end
end
end
end
FN.sendWireless({ kind = "factory_dict_sync", part = "items", entries = chunk, done = true })
end
function FN.isStationReady(kind)
local st = STATIONS[kind]
if not st then return false end
if kind == "deploy" then return st.depot ~= nil and st.tool ~= nil end
if kind == "spout" then return st.depot ~= nil and st.spout ~= nil end
if kind == "mix" or kind == "compact" then return st.basin ~= nil end
if kind == "crush" or kind == "saw" then return st.inWrap ~= nil and st.outWrap ~= nil end
if kind == "craft" then return st.outWrap ~= nil and (st.readyCount or 0) > 0 end
return st.depot ~= nil
end
function getMissingStation(rec)
if not rec then return "invalid" end
if role == "remote" then
return rec.missing or nil
end
if rec.kind == "sequence" then
if type(rec.steps) ~= "table" or #rec.steps == 0 then return "sequence" end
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
THEMES = {
{
name = "Sage",
cn = "鼠尾草",
palette = {
[colors.black] = 0x101411,
[colors.gray] = 0x1A201C,
[colors.lightGray] = 0x262F29,
[colors.brown] = 0x8B9A8F,
[colors.white] = 0xECF0EC,
[colors.blue] = 0x2A4032,
[colors.green] = 0x2D7A54,
[colors.lime] = 0x9ED6A1,
[colors.cyan] = 0x7EC8D2,
[colors.lightBlue] = 0x7FAFD4,
[colors.yellow] = 0xE6DF9E,
[colors.orange] = 0xE4AD6B,
[colors.red] = 0xC44D56,
[colors.pink] = 0xF09A9E,
[colors.purple] = 0x675896,
[colors.magenta] = 0xC39EE0,
}
},
{
name = "Brass",
cn = "黄铜黑",
palette = {
[colors.black] = 0x11151C,
[colors.gray] = 0x1B212C,
[colors.lightGray] = 0x2A3343,
[colors.brown] = 0x8695AE,
[colors.white] = 0xF1F5F9,
[colors.blue] = 0x22324B,
[colors.green] = 0x1D9A61,
[colors.lime] = 0x34D399,
[colors.cyan] = 0x38BDF8,
[colors.lightBlue] = 0x60A5FA,
[colors.yellow] = 0xF5CB5C,
[colors.orange] = 0xE09238,
[colors.red] = 0xD64550,
[colors.pink] = 0xFB7185,
[colors.purple] = 0x7C5CE0,
[colors.magenta] = 0xC084FC,
}
},
{
name = "Lavender",
cn = "薰衣草",
palette = {
[colors.black] = 0x131118,
[colors.gray] = 0x1E1B26,
[colors.lightGray] = 0x2D2838,
[colors.brown] = 0x9990AB,
[colors.white] = 0xEFEBF5,
[colors.blue] = 0x3A3152,
[colors.green] = 0x358262,
[colors.lime] = 0xCBB5FF,
[colors.cyan] = 0x93C9E8,
[colors.lightBlue] = 0xA89CE6,
[colors.yellow] = 0xECE2B0,
[colors.orange] = 0xEBAA82,
[colors.red] = 0xC95264,
[colors.pink] = 0xF4A3B8,
[colors.purple] = 0x6D52A6,
[colors.magenta] = 0xDFA8E6,
}
},
{
name = "Ocean",
cn = "晴空蓝",
palette = {
[colors.black] = 0x0F141A,
[colors.gray] = 0x19212B,
[colors.lightGray] = 0x263240,
[colors.brown] = 0x8A9DB0,
[colors.white] = 0xEBF1F7,
[colors.blue] = 0x26415C,
[colors.green] = 0x278766,
[colors.lime] = 0x96C8FF,
[colors.cyan] = 0x82D6B8,
[colors.lightBlue] = 0x7EB4E8,
[colors.yellow] = 0xE4DF9E,
[colors.orange] = 0xE6B076,
[colors.red] = 0xC9505C,
[colors.pink] = 0xF29CA6,
[colors.purple] = 0x5E62A8,
[colors.magenta] = 0xB8A6E8,
}
}
}
CATEGORIES = {
{ id = "all", label = "All", cn = "全部", short = "All" },
{ id = "parts", label = "Parts", cn = "板材零件", short = "Prt" },
{ id = "kinetic", label = "Kinetic", cn = "传动机械", short = "Kin" },
{ id = "fluid", label = "Fluid", cn = "流体管道", short = "Fld" },
{ id = "logistics", label = "Logi", cn = "物流仓储", short = "Log" },
{ id = "redstone", label = "Logic", cn = "电子红石", short = "Red" },
{ id = "build", label = "Build", cn = "建筑其他", short = "Bld" },
}
KIND_META = {
press = { tag = "PRS", label = "Mech Press", cn = "动力压板", bg = colors.orange, fg = colors.black },
deploy = { tag = "DPL", label = "Deployer", cn = "机械手", bg = colors.yellow, fg = colors.black },
spout = { tag = "SPT", label = "Spout", cn = "注液器", bg = colors.cyan, fg = colors.black },
mix = { tag = "MIX", label = "Mixer Basin", cn = "搅拌盆", bg = colors.lightBlue, fg = colors.black },
compact = { tag = "CMP", label = "Press Basin", cn = "辊压盆", bg = colors.orange, fg = colors.black },
wash = { tag = "WSH", label = "Bulk Wash", cn = "鼓风水洗", bg = colors.cyan, fg = colors.black },
smelt = { tag = "SML", label = "Bulk Smelt", cn = "鼓风熔炼", bg = colors.red, fg = colors.white },
smoke = { tag = "SMK", label = "Bulk Smoke", cn = "鼓风烟熏", bg = colors.orange, fg = colors.black },
haunt = { tag = "HNT", label = "Bulk Haunt", cn = "鼓风缠魂", bg = colors.magenta, fg = colors.black },
crush = { tag = "CRS", label = "Crushing", cn = "粉碎轮", bg = colors.purple, fg = colors.white },
saw = { tag = "SAW", label = "Mech Saw", cn = "动力锯", bg = colors.lime, fg = colors.black },
sequence = { tag = "SEQ", label = "Sequenced", cn = "序列装配", bg = colors.purple, fg = colors.white },
craft = { tag = "CRF", label = "Crafter 5x5", cn = "动力合成", bg = colors.yellow, fg = colors.black },
}
uiState = {
mode = "menu",
prevMode = "menu",
runDockMode = true,
runSubMode = "menu",
themeIdx = 2,
category = "all",
recipeModFilter = "fav",
recipeSubCat = nil,
menuSearch = "",
menuSearching = false,
menuTouchKb = false,
menuTwoCol = nil,
menuUsesItem = nil,
menuUsesIsFluid = false,
usesIngs = {},
craftFreq = {},
favRecipes = {},
prefRecipes = {},
prefTags = {},
swapTags = {},
page = 1,
cartPage = 1,
autoPage = 1,
vaultSubTab = "storage",
secVaultSubTab = "storage",
expStock = {},
expTotal = 0,
expTickerName = nil,
autoPrint = (CONFIG.AUTO_PRINT_RECEIPT == true),
histTab = "jobs",
histDetail = true,
expHistSelIdx = 1,
autoNews = false,
lastNewsDay = -1,
newsPage = 1,
printLang = "cn",
expPage = 1,
expSelIdx = 1,
expQty = 64,
expAddrs = (type(CONFIG.EXPRESS_ADDRESSES) == "table" and #CONFIG.EXPRESS_ADDRESSES > 0) and CONFIG.EXPRESS_ADDRESSES or { "工地", "宿舍", "停机坪", "仓库" },
expAddrIdx = 1,
expOrders = {},
expCart = {},
vaultSearch = "",
vaultSearching = false,
vaultSort = "count",
vaultModFilter = "all",
vaultSubCat = nil,
vaultMods = { "__vfav__", "__vrecent__", "all" },
vaultFavs = {},
vaultRecent = {},
seenMods = { minecraft = true, create = true },
hiddenMods = {},
hiddenRecipes = {},
onlyCraftable = false,
craftableCache = {},
craftableCacheVer = 0,
vaultTopHogs = false,
vaultPage = 1,
fluidPage = 1,
capPage = 1,
kitPage = 1,
kitSelIdx = 1,
customKits = {},
customAlerts = {},
jobHistory = {},
histPage = 1,
bomPage = 1,
vaultSelId = nil,
vaultQty = 64,
vaultItems = {},
itemCounts = {},
lastSnapTime = -999,
vaultUsed = 0,
vaultTotal = 0,
vaultFrags = 0,
vaultStats = {},
capView = "storage",
secCapView = "storage",
idleZeroEnabled = false,
speedWorkRpm = {},
screensaver = false,
lastUserAct = os.clock(),
saverIdleSec = 180,
idleZeroPausedUntil = 0,
rsStates = {},
kinetic = { hasAny = false, maxPct = 0, over = false, totalStress = 0, totalCap = 0, mainRpm = nil, stressList = {}, speedList = {} },
fluidList = {},
selectedIdx = 1,
targetStock = CONFIG.DEFAULT_TARGET,
outputDest = "storage",
cart = {},
autoEnabled = false,
autoRules = {},
autoActive = false,
cartActive = false,
cartOrderIdx = 0,
cartOrderTot = 0,
runGoal = 0,
runCount = 0,
runCountMode = "stock",
status = "Ready",
toast = "",
toastUntil = 0,
toastLevel = "ok",
vaultFeedback = nil,
mainTask = "-",
subTask = "-",
progress = "Idle",
stock = 0,
success = 0,
fail = 0,
currentBatch = 1,
runStartTime = 0,
elapsedSec = 0,
spinFrame = 0,
logs = {},
stopRequested = false,
termButtons = {},
monButtons = {},
vaultMonButtons = {},
stockCache = { idx = -1, count = 0, time = -999 },
hostSynced = false,
remoteHasChest = false,
remoteStorages = 0,
remoteTanks = 0
}
buffers = {}
countItem = nil
renderTo, renderVault, diagnoseRecipeCached = nil, nil, nil
feedbackTimer = nil
lastBroadcastTime = -999
