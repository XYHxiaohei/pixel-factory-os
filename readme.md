# Pixel Factory OS

基于 **Create（机械动力）** 与 **CC: Tweaked** 构建的 Minecraft 1.21.1 全套像素级工业中控、厨房自动化、无线终端、Hi-Fi 音乐盒与云海飞艇大亨（莫奈云港）套件。

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)

![莫奈云港 · 拉丝黄铜大屏实机](docs/skyport_preview.png)

## 实机预览

| 工厂主控 OS（莫奈加工中心） | 2 号机独立仓库终端 |
| :---: | :---: |
| ![工厂主控 OS](docs/factory_preview.png) | ![2 号机独立仓库终端](docs/vault_preview.png) |
| **厨房自动化 OS（莫奈智能厨房）** | **独立像素音乐盒（Pixel 音乐）** |
| ![厨房自动化 OS](docs/kitchen_preview.png) | ![独立像素音乐盒](docs/music_preview.png) |

## 核心套件总览

本仓库包含五大可独立部署或联动的 CC: Tweaked 程序套件：

| 套件 | 入口 / 核心文件 | 功能亮点 |
| ----- | ----- | ----- |
| **工厂主控 OS** | `code_artifact.lua`、`os_*.lua`、`factory_config.lua`、`startup.lua` | 机械动力大屏仓储、自动合成、工作盆 / 粉碎轮 / 动力锯 / 红石继电器与应力监控 |
| **2 号机独立仓库终端** | `factory_vault.lua`、`vault_config.lua`、`startup_vault.lua` | 独立进出箱终端，自带崩溃守护与有线网主机汉化自动同步 |
| **厨房自动化 OS** | `kitchen_os.lua`、`kos_*.lua`、`kitchen_config.lua`、`kitchen_recipes.lua`、`startup_kitchen.lua` | 面向料理与食品产线的模块化点单、烹饪调度与物流面板 |
| **袖珍电脑无线终端 (PAD)** | `factory_pad.lua`、`pad_*.lua`、`startup_pad.lua` | 高级袖珍电脑掌上终端，远程查看库存与下发控制指令 |
| **莫奈云港 & 像素音乐盒** | `skyport_tycoon.lua`、`skyport/`、`startup_skyport.lua`、`cc.lua`、`music_list.lua` | 80 港飞艇跑商与地产经营、声纳打捞站、云海秘具、6 种独立多结局、48kHz DFPWM 磁带电台与独立像素音乐盒 |

## 运行环境与依赖模组

| 类型 | 模组名称 | 说明 |
| ----- | ----- | ----- |
| **必需** | **CC: Tweaked**、**Create（机械动力）** | 核心运行与外设联动依赖 |
| **可选** | **CC: Tweaked Unicode Support** | 开启高清中文界面（`ENABLE_CN_UI = true`） |
| **可选** | **Lingua Peripherals** | 提供复述与翻牌显示器；未安装 Unicode Support 时可辅助翻译显示 |

## 快速安装：游戏内一键部署

在 Minecraft 的任意 **高级电脑** 或 **高级袖珍电脑** 终端中执行：

```bash
wget run https://raw.githubusercontent.com/XYHxiaohei/pixel-factory-os/main/install.lua
```

* **高级袖珍电脑**：安装器会自动识别设备，直接部署 `startup.lua` 与 `factory_pad.lua` 等掌上终端模块。
* **普通 / 高级电脑**：进入交互式安装菜单：

| 选项 | 功能说明 |
| ----- | ----- |
| `[1] Factory Host (Full suite)` | 全量安装工厂主机（保留已有本地配置项） |
| `[2] Pocket Terminal (PAD)` | 安装袖珍电脑无线终端 |
| `[3] Pixel Music Jukebox` | 安装独立像素音乐盒（`cc.lua` 与 `music_list.lua`，保留已有自定义歌单） |
| `[4] Update Host Only (keep config)` | 仅更新主机核心程序与启动脚本，保留本地配置与扩展包 |
| `[5] Vault Terminal #2 (Standalone)` | 安装 2 号机独立仓库终端（含崩溃守护与汉化同步） |
| `[6] Kitchen OS (Monet Kitchen)` | 安装厨房自动化系统（保留已有厨房配置） |
| `[7] Skyport OS v7 (Tycoon Game)` | 安装《莫奈云港》飞艇大亨与全部 6 盒 48kHz DFPWM 原声磁带 |
| `[8] Mod Packs (Dicts & Recipes) >` | 进入扩展包菜单，按分类扫描并下载 `dicts/*.lua`、`recipes/*.lua` 或更新原版基础库 |

## 硬件配置与中文界面

### 1. 绑定有线网络外设

安装完成后，在主机电脑上编辑 `factory_config.lua`。通过有线调制解调器连接显示器、木桶 / 仓库、工作盆、粉碎轮、动力锯、红石继电器与应力表等方块后，聊天框会提示对应外设名称（也可在电脑终端输入 `peripherals` 查看），将其填入配置文件即可。

### 2. 开启中文界面

系统默认 `ENABLE_CN_UI = false`（纯英文 ASCII 模式，避免未装字库模组时出现乱码）。安装 **CC: Tweaked Unicode Support** 后，将以下文件顶部的开关改为 `true` 即可启用中文：

* `factory_config.lua` → 工厂主控端
* `factory_pad.lua` → 袖珍电脑无线终端
* `cc.lua` → 像素音乐盒

### 3. 莫奈云港 Hi-Fi 磁带音频

《莫奈云港》内置原生 `cc.audio.dfpwm` 48kHz 磁带流式播放器。通过安装器选择 **`[7] Skyport OS v7`** 会自动下载全部 6 盒磁带到 `skyport/tapes/`（`sunset_hwy`、`nordic_fog`、`rain_night`、`desert_sun`、`cloud_jazz`、`aurora_syn`）；连接 CC: Tweaked 扬声器后即可自动识别并切带循环播放。

## 制作与安装模组扩展包

### 使用离线网页工作台一键生成

直接用浏览器打开仓库根目录的 `cc_pixel_material_you.html`：

1. **提取模组汉化包**：切换到「模组 JAR 提取」标签，拖入一个或多个模组 `.jar` 文件（优先读取 `zh_cn.json`，缺失时自动回退 `zh_tw.json`），选择 `/dicts` 独立包格式导出为 `<modid>.lua`。
2. **制作模组配方包**：在「配方编辑器」中配置原料与产物，选择 `/recipes` 独立包格式导出为 `<modid>.lua`。
3. **发布与下载**：将导出的 `.lua` 文件放入仓库的 `dicts/` 与 `recipes/` 目录后，在游戏内运行 `install.lua` → 选择 **`[8] Mod Packs (Dicts & Recipes)`** 即可自动扫描并下载。

### 手动编写格式参考

* **汉化包（`dicts/<modid>.lua`）**：返回键值对表，加载时自动合并：

  ```lua
  return {
      ["modid:example_item"] = "示例物品",
      ["modid:example_block"] = "示例方块",
  }
  ```

* **配方包（`recipes/<modid>.lua`）**：返回接收上下文 `M` 的函数（同名配方按加载顺序覆盖）：

  ```lua
  return function(M)
      -- 使用主程序注入的注册函数添加自定义配方
  end
  ```

下载新汉化包后点击大屏上的「扫描 / 刷新」即可生效；下载新配方包后重启主控电脑即可加载。

## 仓库目录结构

```text
pixel-factory-os/
├── install.lua                 # 游戏内一键安装器与扩展包管理器
├── cc_pixel_material_you.html  # 离线网页工作台（JAR 汉化提取 + 配方编辑器）
├── docs/                       # README 实机预览截图
├── factory_dict.lua            # Minecraft 1.21.1 全量原版物品/方块/流体汉化字典
├── factory_recipes.lua         # Create + Minecraft 1.21.1 全量原版基础配方库
├── dicts/                      # 模块化模组汉化扩展包
├── recipes/                    # 模块化模组配方扩展包
│
├── code_artifact.lua           # 工厂主控核心（单文件版）
├── os_*.lua                    # 工厂主控模块化组件 (core / ui / craft / logistics / main)
├── factory_config.lua          # 工厂外设、红石规则与主题配置
├── startup.lua                 # 工厂主机开机自启脚本
│
├── factory_vault.lua           # 2 号机独立仓库终端
├── vault_config.lua            # 2 号机配置文件
├── startup_vault.lua           # 2 号机开机自启脚本
│
├── kitchen_os.lua              # 厨房自动化系统入口
├── kos_*.lua                   # 厨房系统模块化组件 (core / ui / cook / logistics / main)
├── kitchen_config.lua          # 厨房系统配置
├── kitchen_recipes.lua         # 厨房配方库
├── startup_kitchen.lua         # 厨房主机开机自启脚本
│
├── factory_pad.lua             # 高级袖珍电脑终端入口
├── pad_*.lua                   # 掌上终端模块化组件 (core / home / apps / gfx / sprites / extra)
├── startup_pad.lua             # 袖珍电脑开机自启脚本
│
├── skyport_tycoon.lua          # 莫奈云港大亨入口
├── skyport/                    # 莫奈云港模块化组件 (config / ui / state / market / world / cabin / pages / salvage / tapes)
├── startup_skyport.lua         # 莫奈云港开机自启脚本
│
├── cc.lua                      # 独立像素音乐盒
├── music_list.lua              # 音乐盒曲目列表
└── mods.lua                    # 模组扩展清单
```

## 开源协议

本项目基于 [MIT License](./LICENSE) 开源。
