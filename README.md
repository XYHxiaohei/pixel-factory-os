# Pixel Factory OS

基于 **Create（机械动力）** 与 **CC: Tweaked** 构建的仓库面板和自己的播放器。

## 运行环境与依赖模组

| 类型 | 模组名称 | 说明 | 
| ----- | ----- | ----- | 
| 必需 MOD | **CC: Tweaked**、**Create** | 核心运行依赖 | 
| 可选 MOD | **Lingua Peripherals** | 添加了复述和翻牌显示器（注意：如果 CC: Tweaked Unicode Support 无法安装，此模组可以充当翻译器） | 
| 可选 MOD | **CC: Tweaked Unicode Support** | 开启中文界面（`ENABLE_CN_UI = true`） | 

## 仓库文件结构

| 文件 / 目录 | 说明 | 
| ----- | ----- | 
| `install.lua` | 一键安装器与二、三级扩展包管理器 | 
| `startup.lua` | 电脑开机自启引导脚本 | 
| `code_artifact.lua` | 工厂主控与大屏仓库核心程序 | 
| `factory_vault.lua` | 2 号机独立仓库终端程序（独立进出箱 + 有线网同步主机汉化） | 
| `factory_pad.lua` | 高级袖珍电脑无线终端程序 | 
| `factory_config.lua` | 硬件外设 ID、红石规则与主题/语言配置 | 
| `factory_dict.lua` | Minecraft 1.21.1 全量原版物品/方块/流体基础汉化字典 | 
| `factory_recipes.lua` | Create + Minecraft 1.21.1 全量原版基础配方库 | 
| `cc.lua` | 独立像素音乐盒程序 | 
| `cc_pixel_material_you.html` | 离线网页工作台（模组 JAR 汉化提取 + 可视化配方生成） | 
| `dicts/` | 模块化模组汉化包目录 | 
| `recipes/` | 模块化模组配方包目录 | 

## 快速安装：游戏内一键部署

在 Minecraft 的任意 **高级电脑** 或 **高级袖珍电脑** 终端中执行：

```
wget run https://raw.githubusercontent.com/<YOUR_GITHUB_USER>/<YOUR_REPO_NAME>/main/install.lua

```

* **袖珍电脑** 会自动识别并直接安装 `startup.lua` 与 `factory_pad.lua`。

* **普通/高级电脑** 会进入主菜单：

| 选项 | 功能说明 | 
| ----- | ----- | 
| `[1] Factory Host (Full suite)` | 全量安装工厂主机（不会清除已有配置项） | 
| `[2] Pocket Terminal (PAD)` | 安装袖珍电脑无线终端 | 
| `[3] Pixel Music Jukebox` | 安装像素音乐盒 | 
| `[4] Update Host Only (keep config)` | 仅更新主机核心程序与启动脚本，保留本地配置与扩展包 | 
| `[5] Vault Terminal #2 (Standalone)` | 安装 2 号机独立仓库终端（自带崩溃守护与主机汉化自动同步） | 
| `[6] Mod Packs (Dicts & Recipes) >` | 进入二级/三级扩展包菜单，按分类扫描并下载 `/dicts/*.lua`、`/recipes/*.lua` 或更新原版基础库 | 

## 配置与中文界面切换

安装完成后，请在主机电脑上编辑 `factory_config.lua`：使用有线调制解调器连接到有线网络，此时聊天框会弹出设备名，将已连接的显示器、木桶/仓库、工作盆、粉碎轮、动力锯、红石继电器与应力表等外设名称填入配置即可（也可在电脑终端运行 `peripherals` 查看）。

### 开启中文界面

系统默认 `ENABLE_CN_UI = false`（纯英文 ASCII 模式，避免未装字库模组时出现乱码）。若已安装 **CC: Tweaked Unicode Support**，可在以下文件顶部将开关改为 `true`：

* `factory_config.lua` → 主控端（`code_artifact.lua` 读取）

* `factory_pad.lua` → 袖珍电脑终端

* `cc.lua` → 像素音乐盒

> 以下为纯 AI 生成，看不看随你，反正是教你下汉化包和创建自定义配方的。

## 制作与安装模组扩展包

### 使用网页工作台一键生成

直接在浏览器中打开仓库里的 `cc_pixel_material_you.html`：

1. **提取模组汉化包**：切到 **模组 JAR 提取** 标签，拖入一个或多个模组 `.jar` 文件（自动读取 `zh_cn.json`，缺失时回退 `zh_tw.json`），选择 `/dicts 独立包` 格式导出为 `<modid>.lua`。

2. **制作模组配方包**：在 **配方编辑器** 中配置原料与产物，切到 `/recipes 独立包` 标签导出为 `<modid>.lua`。

3. **发布到仓库**：将导出的 `.lua` 文件分别上传到 GitHub 仓库的 `dicts/` 和 `recipes/` 目录，游戏内运行 `install.lua` → `[5]` 即可自动扫描并下载。

### 手动编写格式参考

**汉化包 (`/dicts/<modid>.lua`)** 返回键值对表即可自动合并：

```
return {
    ["modid:example_item"] = "示例物品",
    ["modid:example_block"] = "示例方块",
}

```

**配方包 (`/recipes/<modid>.lua`)** 返回接收模块上下文的函数（同名配方按加载顺序覆盖）：

```
return function(M)
    -- 使用主程序注入的注册函数添加配方
end

```

下载新汉化包后，点击大屏上的 **扫描/刷新** 即可生效；下载新配方包后，重启主控电脑即可加载。
