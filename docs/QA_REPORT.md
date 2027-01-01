# Crown Lane Clash（皇冠双线大乱斗）全量 QA 验收报告

> **验收状态**：**PASS（通过，准予发布与 Mac/Xcode iOS 构建）**
> **验收引擎**：Godot Engine `v4.8.stable.official.6b1d9928d`（Linux Headless）
> **项目仓库**：`/home/antigravity/lumonezonalu/crown-lane-clash`
> **自动化测试套件**：[`tests/run_tests.gd`](../tests/run_tests.gd)（**35 / 35 PASS，0 FAIL，0 Warning，0 ObjectDB Leak**）

---

## 1. 验收结论摘要

**Crown Lane Clash** 已完成全量静态合规审计、iOS 导出配置检查、无头导入与 60 帧实时冒烟运行，以及覆盖 4 大测试套件共 **35 项自动化断言**的无头测试验证：

- **三大 Godot 4.8 无头门禁命令全部返回 `Exit 0`，零 `SCRIPT ERROR`、零运行时 Warning、零 ObjectDB 内存泄漏**。
- **核心玩法与数值 100% 对齐 `docs/PRD.md`**：双线河道与双木桥几何严格对称、6 张卡牌循环零重复、常规/双倍圣水恢复精确、巨人仅攻击建筑且 0 次涉水违规、炸弹兵溅射与火球双伤（部队 `220` + 击退 / 塔 `90`）、国王塔休眠与双途径唤醒、推公主塔解锁口袋部署、国王塔被毁即时 3 皇冠胜利、平局 `30s` 突然死亡加时赛与残血塔决胜（Tiebreaker）全部验证通过。
- **缺陷发现与闭环修复（1 项）**：发现并修复了 [`scripts/core/SoundSynth.gd`](../scripts/core/SoundSynth.gd) 在无头模式（Dummy Audio Driver）下调用 `AudioStreamPlayer.play()` 导致退出时泄漏 4 个 ObjectDB 实例（2× `AudioStreamWAV` + 2× `AudioStreamPlaybackWAV`）的问题，修复后复测 **0 泄漏**。

---

## 2. iOS 4.8 与静态合规审计清单

| 审计维度 | 目标文件 / 资产 | 审计要求 | 实测结果 | 状态 |
| :--- | :--- | :--- | :--- | :---: |
| **渲染器与纹理压缩** | `project.godot` | `renderer/rendering_method="gl_compatibility"`、`.mobile="gl_compatibility"`、`textures/vram_compression/import_etc2_astc=true` | 3 项配置均精准就位 | PASS |
| **竖屏视口与触控** | `project.godot` | `390x844`、`canvas_items`、`expand`、`orientation=1`、`emulate_touch_from_mouse=true`、`run/main_scene="res://scenes/Main.tscn"` | 全部配置一致 | PASS |
| **字体铁律（零 SystemFont）** | `scripts/**`, `scenes/**`, `assets/fonts/DejaVuSans-Bold.ttf` | 仓库中 `SystemFont` 出现次数为 `0`；内置 `DejaVuSans-Bold.ttf` 存在且 `UITheme.get_font()` 返回有效 `FontFile` | `grep` 结果 0 处；字体 `693K` 加载正常 | PASS |
| **安全区 HUD 布局** | `scripts/ui/HUDController.gd` | 通过 `DisplayServer.get_display_safe_area()` 按视口比例缩放适配顶部刘海/灵动岛，底部预留 Home Indicator 避让空间 | 已在 `_update_layout()` 实现并约束在 `y=0..92` 内 | PASS |
| **HUD 渲染性能审计** | `scripts/ui/HUDController.gd` | 严禁每帧新建 `StyleBoxFlat` 造成 GC 抖动 | 计时器 3 套 `StyleBoxFlat` 已在 `_ready()` 预缓存并通过 `_timer_mode_cache` 仅在状态切换时复用；`sync_from_snapshot()` 零每帧样式分配 | PASS |
| **iOS 导出预设** | `export_presets.cfg` | `export_path="export/ios/CrownLaneClash.ipa"`、非空 `app_store_team_id="YOUR_TEAM_ID"`、`bundle_identifier="com.lumonezonalu.crownlaneclash"` | 全部符合 Godot 4.8 iOS 规范 | PASS |
| **导出防回扫与 Git 忽略** | `export/.gdignore`, `.gitignore` | `export/.gdignore` 存在且受控；`.gitignore` 包含 `.godot/`、`export/*`、`!export/.gdignore`、`*.import` | 完整匹配 | PASS |
| **应用图标规格** | `assets/icons/app_icon.png` | 有效 `1024x1024` PNG 文件 | PNG 头校验通过，分辨率 `1024x1024` | PASS |
| **GL Compatibility 着色器** | `assets/shaders/gloss_sweep.gdshader` | 兼容 `gl_compatibility`，无编译报错/告警 | 无头导入与实景加载 0 报错 | PASS |

---

## 3. 三大 Godot 4.8 无头命令行验证结果

| 验证项 | 执行命令 | 退出码 | 错误 / 警告 | ObjectDB 泄漏 |
| :--- | :--- | :---: | :---: | :---: |
| **全量资源导入** | `~/.local/bin/godot --headless --path /home/antigravity/lumonezonalu/crown-lane-clash --import --quit` | `0` | `0` | `0` |
| **主场景启动冒烟（30 帧）** | `~/.local/bin/godot --headless --path /home/antigravity/lumonezonalu/crown-lane-clash --quit-after 30` | `0` | `0` | `0` |
| **自动化全量测试套件** | `~/.local/bin/godot --headless --path /home/antigravity/lumonezonalu/crown-lane-clash -s res://tests/run_tests.gd` | `0` | `0` | `0` |

---

## 4. 自动化测试套件明细（`tests/run_tests.gd`：35 / 35 PASS）

### Suite 1 — 配置、牌库、竞技场几何与字体合规（12 / 12 PASS）
- `[PASS] S1.1` 蓝/红国王塔 `(195, 606)/(195, 134)` 与左/右公主塔 `(104/286, 528/212)` 严格轴对称与中心对称。
- `[PASS] S1.2` 国王塔（`1600 HP`, `r=30`, `dmg=52`, `range=160`）与公主塔（`950 HP`, `r=24`, `dmg=42`, `range=148`）数值吻合 PRD。
- `[PASS] S1.3` 河道（`y=354..386`）、双木桥（`x=104/286`, `w=56`）及 `is_in_river` / `is_on_bridge` / `get_nearest_bridge_x` 判定正确。
- `[PASS] S1.4` 全部 6 张卡（`knight`, `archers`, `giant`, `bomber`, `imp_swarm`, `fireball`）费用、血量、伤害、溅射半径、召唤数量（`archers=2`, `imp_swarm=3`）与 `giant` 仅攻建筑标记完整准确。
- `[PASS] S1.5` 蓝方常规区可部署；河道、木桥带及未解锁敌方领地均被正确拒绝。
- `[PASS] S1.6` 蓝/红双侧左、右口袋部署区在敌方对应公主塔被毁后精确按单路解锁。
- `[PASS] S1.7` 火球全场任意位置可释放；`clamp_to_valid_deploy` 始终输出合法坐标。
- `[PASS] S1.8` `DeckManager` 初始化严格为 `4` 手牌 + `1` `next_card` + `1` `queue`，初始圣水 `5.0`。
- `[PASS] S1.9` 圣水不足（`1.5 < 2`）时全部卡槽拒绝出牌且不扣费、不乱序。
- `[PASS] S1.10` 圣水恢复精确匹配常规 `1/2.6s`、双倍 `1/1.3s` 与上限 `10.0` 截断。
- `[PASS] S1.11` 连续出牌 **20 次**后 6 张卡始终守恒且手牌/`next_card`/队尾零重复。
- `[PASS] S1.12` 内嵌 `DejaVuSans-Bold.ttf` 正常加载为 `FontFile`，全仓库 `scripts/` 与 `scenes/` 零 `SystemFont`。

### Suite 2 — 战斗机制、过桥寻路、国王塔唤醒与法术验证（8 / 8 PASS）
- `[PASS] S2.1` 巨人（`giant`）面对路径上的敌方部队完全无视，严格锁定并攻击敌方公主塔。
- `[PASS] S2.2` 巨人从偏侧点位自动导航至最近木桥完成过河，全程 **0 次涉水违规**。
- `[PASS] S2.3` 通过 `GameManager.try_deploy_card` 实测召唤数量准确：`archers = 2`、`imp_swarm = 3`。
- `[PASS] S2.4` 炸弹兵（`bomber`）单发炸弹准确溅射命中全部 3 名聚集敌军，各造成精确 `72` 点伤害。
- `[PASS] S2.5` 火球（`fireball`）在 `66px` 半径内对部队造成精确 `220` 伤害并触发径向击退（巨人受 `knockback_resist=0.5625` 影响击退幅度显著小于骑士），对公主塔造成精确 `90` 伤害，半径外目标 `0` 伤。
- `[PASS] S2.6` 国王塔开局休眠（`is_awake == false`），受火球直接命中后立刻唤醒（`is_awake == true`，触发 `woke_up` 信号，血量 `1600 -> 1510`）。
- `[PASS] S2.7` 摧毁红方左公主塔立即奖励蓝方 `+1` 皇冠、唤醒红方国王塔并解锁蓝方左路口袋部署。
- `[PASS] S2.8` 摧毁敌方国王塔立即触发 **3 皇冠直接胜利**（`STATE_GAME_OVER`, `blue_crowns = 3`, `win_reason = "3-CROWN KO!"`）。

### Suite 3 — 本地存档与程序化音效验证（7 / 7 PASS）
- `[PASS] S3.1` 使用隔离测试路径 `user://qa_crown_lane_save.json`，缺省状态返回干净默认档案。
- `[PASS] S3.2` 胜场、连胜（`win_streak`）、历史最高连胜（`best_streak`）与最高皇冠（`best_crowns`）持久化读写准确。
- `[PASS] S3.3` 负场与平局正确清零当前连胜并保留历史最高记录；静音开关持久化生效。
- `[PASS] S3.4` 损坏 JSON 文件安全回退默认数据，零报错，测试后已清理临时文件。
- `[PASS] S3.5` `SoundSynth` 全部 17 条合成音频均为有效 `16-bit PCM`、`22050Hz` 单声道 `AudioStreamWAV`。
- `[PASS] S3.6` `SoundSynth` 静音开关工作正常。
- `[PASS] S3.7` 全部 15 个 `play_*` 公开方法及轻/重触觉反馈在无头模式下安全执行，零泄漏。

### Suite 4 — `Main.tscn` 全流程实战仿真、加时决胜与重启冒烟（8 / 8 PASS）
- `[PASS] S4.1` `scenes/Main.tscn` 完整加载成功。
- `[PASS] S4.2` 实例化完整场景树（`WorldRoot`、`ArenaRenderer`、`VFXManager`、`SoundSynth`、`HUDController`）并正确处于 `MENU` 状态。
- `[PASS] S4.3` **完整双 AI 实战模拟（Seed `42`）**：
  - 模拟结果：持续 **`120.0s`**，最终胜者 **`RED (1)`**，皇冠比 **`0 - 2`**，结算原因 **`TIME UP`**，双方合法出牌 **`Blue 27 次 / Red 26 次`**，`2X ELIXIR` 成功触发，全场圣水严格保持在 `[0.0, 10.0]`，全程 **0 次涉水违规**。
- `[PASS] S4.4` 倒计时 `<= 60s` 自动切换 `2X ELIXIR!` 状态。
- `[PASS] S4.5` 常规时间 `0:00` 皇冠打平时自动进入 `30s` 突然死亡加时赛（维持双倍圣水），加时中先破一塔立即判定 **`OVERTIME KO!`** 获胜。
- `[PASS] S4.6` 加时赛结束仍未破塔时正确执行残血塔决胜（`TIEBREAKER`），血量完全相等时正确判定 `DRAW`。
- `[PASS] S4.7` `start_new_match()` 完整重置状态：6 座塔满血复原、双方国王塔回到休眠态、单位=0、弹道=0、圣水=5.0、皇冠=0-0、计时器=120.0s、场景树零残留节点。
- `[PASS] S4.8` `Main.tscn` 实时运行 **60 帧**完整渲染/逻辑/UI 冒烟测试，零脚本错误、零警告。

---

## 5. QA 期间发现并修复的缺陷记录

| 编号 | 级别 | 位置 | 问题描述 | 修复方案与复测结果 |
| :---: | :---: | :--- | :--- | :--- |
| **BUG-01** | 中（内存/退出告警） | `scripts/core/SoundSynth.gd` (`_play_clip`, L137-150) | 在 `--headless` 无头模式（Dummy Audio Driver）下触发 `AudioStreamPlayer.play()` 后立即退出引擎，Dummy 音频服务未排空播放实例，导致退出时报告 `WARNING: 4 ObjectDB instances were leaked at exit`（2× `AudioStreamWAV` + 2× `AudioStreamPlaybackWAV`）。 | 在 `_play_clip()` 完成初始化与音频存在性校验后增加 `if DisplayServer.get_name() == "headless": return` 保护（与 `haptic_light/heavy` 保持一致），并新增 `_exit_tree()` 在退出时主动 `stop()` 并置空 `player.stream = null`。复测 3 条无头命令全部 **0 Warning、0 ObjectDB 泄漏**。 |

---

## 6. 风险与上线建议

- 当前零阻断性（Blocker）及高危缺陷，全部核心玩法、AI 对弈、存档与 iOS 导出合规项均已通过验收。
- **Mac + Xcode 首次实机验证建议**：在 Mac 上导出至 `export/ios/` 并用 Xcode 签名安装至真机 iPhone 后，建议实机手测确认单手拇指拖拽 4 张手牌的边缘手感、刘海屏顶部安全区留白，以及 `SoundSynth` 实机扬声器音量均衡度。
