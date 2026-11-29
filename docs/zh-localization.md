# 中文本地化说明（非官方）

本分支在 PocketRA 基础上加入简体中文支持。所有中文化都在 Godot 层完成，
不改动 C++ 模拟层，因而不影响多人对局的确定性。

## 已完成

| 内容 | 位置 | 条目 |
|---|---|---|
| 界面文案 | `game/i18n/strings.csv` 的 `zh` 列 → `strings.zh.translation` | 785 |
| 单位/建筑名 | `game/i18n/actor_names_zh.csv`（`Names` 读取） | 96 |
| 单位描述 | `game/i18n/descriptions.csv` 的 `zh` 列（`ActorInfo` 读取） | 96 |
| 任务消息 | `game/i18n/messages_zh.json`（`MissionApi.get_message`） | 286 |
| 任务简报 | `game/i18n/ftl_zh/<地图>.map.zh.ftl`（`_ftl_for()` 优先读取） | 67 个文件 |
| 地图名 | `game/i18n/maps_zh.json`（`MapNames.title`） | 142 |
| 字体 | `game/fonts/NotoSansSC-Regular.ttf`，设为全局默认字体 | — |
| 语言切换 | `lang.gd` 支持 `de/en/zh`，设置页循环切换 | — |

## 待办：把中文名烘焙进建造栏图标

**现状**：建造栏图标是 64×48 的 cameo 图片，单位英文名（如 `ORE REFINERY`）
已经**画在图片底部的 6 像素区域**里，不是文字层。

德语版的做法是 `tools/cameo_de_labels.py`：从已有德语 cameo 里提取**像素字模**，
再用同样的位图字体重新叠字。这条路对中文不成立——6 像素高放不下汉字
（可读性至少要 10–12 像素），而且没有现成的中文字模。

目前采用的是**运行时覆盖**：`build_bar.gd` 在图标底部画一条深色条，
再用内嵌的 Noto Sans SC 写中文名。优点是零图像处理；缺点是图标本身仍是英文图。

### 方案 B：重绘图标（推荐，若必须"文字进图"）

1. 准备 cameo 源图：仓库里只有 `game/data/atlas/*.recipe`（图集配方），
   真正的 cameo 位图来自免费素材包，需要先在本地跑一遍内容生成流程
   （`tools/mixextract.py` → `tools/cameos2atlas.py`）。
2. 把 cameo 尺寸从 `64×48` 放大到 `96×72`（或 `128×96`），给文字留出 14–18 像素。
3. 用 Pillow + Noto Sans SC 把中文名渲染到底部条带：
   字号 11–13 px，2–4 字最佳（`轻型坦克`、`矿石精炼厂` 需要缩字或简写）。
4. 重新生成图集与 recipe，同步修改 `build_bar.gd` 的
   `SLOT_W_DP` / `SLOT_H_DP` 和槽位布局。
5. 风险：图集帧数与索引要一致；放大后 9-patch 边框会变粗；
   竖屏建造栏高度增加，可能挤占小地图空间。

### 方案 C：两套图标

保留英文图标，另生成一套中文图标，运行时按语言选择。
实现简单（复制图集 + 切语言时换引用），但安装包体积约 +10 MB。

## 已知限制

- cameo 图标内的英文名在方案 B/C 落地前仍存在，只是被中文条盖住。
- 语音、过场影片、音乐不涉及翻译。
- 中文文本长度普遍短于德语，个别按钮在极窄屏可能出现省略号。

## 素材与许可（重要）

本仓库**不包含任何 EA / Westwood 的游戏素材**，与上游一致。

| 内容 | 是否入库 | 说明 |
|---|---|---|
| 游戏素材（SHP/MIX 等） | ❌ | 玩家首次运行时由应用自行下载免费素材包 |
| 中文 cameo 图标 | ❌（构建期生成） | `tools/zh_cameos.py` 在构建机上从免费素材包生成，产物目录 `game/i18n/cameos_zh/` 已被 `.gitignore` 忽略 |
| 中文字体 | ✅ | Noto Sans SC，SIL Open Font License 1.1，见 `game/fonts/LICENSE-NotoSansSC.txt` |
| 译文（csv/json/ftl） | ✅ | 由本项目翻译，遵循上级仓库的 GPL-3.0-or-later |
| 地图名/任务名表 | ✅ | 仅名称字符串，用于替换官方内容包内烘焙的标题 |

译文来自 OpenRA 的规则与任务文本（GPL-3.0-or-later），中文翻译同样以 GPL-3.0-or-later 发布。
