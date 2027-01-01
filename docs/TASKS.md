# Crown Lane Clash（皇冠双线大乱斗）工程任务拆解表（TASKS）

> **执行原则**：严格遵守 `docs/PRD.md` 第 6 节的**零冲突文件所有权**与**精确方法签名契约**。所有任务均以中文描述需求，技术标识符采用英文，所有游戏内渲染文本采用英文街机文案并使用 `res://assets/fonts/DejaVuSans-Bold.ttf`（严禁 `SystemFont`）。

---

## 0. 并行执行依赖图

```text
Stage 1 (完全并行，零文件交叉):
  ├── [DEV-CORE]     T1.1 ~ T1.4  (项目配置 + GameConfig + SaveManager + SoundSynth)
  └── [ART]          T2.1 ~ T2.5  (ArtPalette + SupercellDraw + UITheme + Shader + 4大渲染器)

Stage 2 (依赖 Stage 1 契约落盘):
  └── [DEV-GAMEPLAY] T3.1 ~ T3.5  (实体 + DeckManager + AIOpponent + GameManager + HUD + Main.tscn)

Stage 3 (依赖 Stage 2 完整可运行):
  └── [QA]           T4.1 ~ T4.2  (自动化无头测试套件 + 全量 QA 验收报告)
```

---

## 1. `[DEV-CORE]` 核心配置、数值与底层服务

**专属文件所有权**：
- `project.godot`
- `export_presets.cfg`
- `.gitignore`
- `export/.gdignore`
- `README.md`
- `scripts/core/GameConfig.gd`
- `scripts/core/SaveManager.gd`
- `scripts/core/SoundSynth.gd`

### [x] T1.1 项目脚手架与 iOS 导出合规配置
- **目标文件**：`project.godot`、`export_presets.cfg`、`.gitignore`、`export/.gdignore`、`README.md`
- **任务要点**：
  1. 配置 `project.godot`（Godot 4.8-stable，`config/features=PackedStringArray("4.8", "GL Compatibility")`）：
     - `run/main_scene="res://scenes/Main.tscn"`
     - `application/config/name="Crown Lane Clash"`
     - `application/config/icon="res://assets/icons/app_icon.png"`
     - `window/size/viewport_width=390`、`window/size/viewport_height=844`
     - `window/stretch/mode="canvas_items"`、`window/stretch/aspect="expand"`、`window/handheld/orientation=1`
     - `input_devices/pointing/emulate_touch_from_mouse=true`
     - `renderer/rendering_method="gl_compatibility"`、`renderer/rendering_method.mobile="gl_compatibility"`、`textures/vram_compression/import_etc2_astc=true`
  2. 配置 `export_presets.cfg`（iOS Preset）：
     - `export_path="export/ios/CrownLaneClash.ipa"`
     - `application/bundle_identifier="com.lumonezonalu.crownlaneclash"`
     - `application/app_store_team_id="YOUR_TEAM_ID"`
     - `application/icon_interpolation=4` 及指向 `res://assets/icons/app_icon.png` 的应用图标项。
  3. 创建空文件 `export/.gdignore`，并在 `.gitignore` 中忽略 `.godot/`、`export/*`、`!export/.gdignore`、`*.import`、`.DS_Store`。
  4. 编写简洁实用的 `README.md`：包含玩法简介、6 张卡牌一览、无头测试命令，以及 Mac + Xcode 首次部署与 30 秒 `.pck` 热更新步骤。
- **验收标准**：
  - `project.godot` 与 `export_presets.cfg` 无语法错误，且不存在 Autoload 冲突。
  - `export/.gdignore` 存在且可被 Git 追踪。

### [x] T1.2 核心常量、数值平衡与部署几何工具（`GameConfig.gd`）
- **目标文件**：`scripts/core/GameConfig.gd`（`class_name GameConfig`）
- **任务要点**：
  1. 完整录入 `docs/PRD.md` 第 2 节全部 `390x844` 布局/河道/双桥/塔位常量，以及第 3 节 2 类皇家塔与 6 张卡牌（`knight`、`archers`、`giant`、`bomber`、`imp_swarm`、`fireball`）的精确字典定义。
  2. 实现并严格遵守第 6.2 节所有静态方法：`get_card`、`get_tower_stats`、`get_tower_pos`、`is_in_river`、`is_on_bridge`、`get_nearest_bridge_x`、`get_valid_deploy_rects`、`is_valid_deploy_pos`、`clamp_to_valid_deploy`。
  3. 保证 `is_valid_deploy_pos` 准确处理：
     - `fireball` 全场可放（`ARENA_RECT` 内缩 `4px`）；
     - 蓝方默认区 `y: 392..626`，敌方左/右公主塔倒塌后分别解锁对应半场 `y: 260..348` 口袋区；
     - 红方默认区 `y: 114..348`，敌方左/右公主塔倒塌后分别解锁 `y: 392..480` 口袋区；
     - 部队绝不允许落点在河道水域 `y: 350..390` 内。
- **验收标准**：
  - 所有 6 张卡字段完整无缺失，数值与 PRD 表格 100% 一致。
  - 左右桥梁与红蓝塔位几何严格对称。

### [x] T1.3 本地存档管理器（`SaveManager.gd`）
- **目标文件**：`scripts/core/SaveManager.gd`（`class_name SaveManager`）
- **任务要点**：
  1. 实现 JSON 读写持久化至 `save_path`（默认 `user://crown_lane_clash_save.json`，支持测试修改路径）。
  2. 严格实现第 6.2 节方法：`get_default_data`、`load_data`、`save_data`、`record_match`、`set_muted`、`is_muted`、`reset_data`。
  3. `record_match(won, draw, player_crowns)` 正确更新 `games_played`、`wins`/`losses`/`draws`、`win_streak`（胜 +1，负/平清零）、`best_streak`、`best_crowns`（仅胜局或全部局取最大值，确保 `0..3`）。
- **验收标准**：
  - 文件不存在或损坏时安全回退至默认数据，零报错。

### [x] T1.4 程序化内存合成音效引擎（`SoundSynth.gd`）
- **目标文件**：`scripts/core/SoundSynth.gd`（`class_name SoundSynth`）
- **任务要点**：
  1. 在 `_ready()` 中使用 `AudioStreamWAV`（16-bit PCM，22050Hz）纯代码合成 15 种清脆有辨识度的 Supercell 风格音效，并挂载 `8` 通道 `AudioStreamPlayer` 播放池。
  2. 严格实现第 6.2 节全部 17 个公开方法（含 `set_muted`、`is_muted` 与所有 `play_*`）。
  3. 静音或 `--headless` 环境下安全无报错，不产生爆音或杂音。
- **验收标准**：
  - 所有 `play_*` 方法可直接调用，无外部 `.wav`/`.ogg` 依赖。

---

## 2. `[ART]` Supercell 风格程序化视觉、UI 主题与特效

**专属文件所有权**：
- `scripts/art/ArtPalette.gd`
- `scripts/art/SupercellDraw.gd`
- `scripts/art/UITheme.gd`
- `assets/shaders/gloss_sweep.gdshader`
- `scripts/art/ArenaRenderer.gd`
- `scripts/art/UnitRenderer.gd`
- `scripts/art/TowerRenderer.gd`
- `scripts/art/VFXManager.gd`

### [x] T2.1 色彩规范、矢量绘原语与高光着色器
- **目标文件**：`scripts/art/ArtPalette.gd`、`scripts/art/SupercellDraw.gd`、`assets/shaders/gloss_sweep.gdshader`
- **任务要点**：
  1. `ArtPalette.gd`：完整定义 PRD 第 6.3 节明快阳光 Supercell 调色板与 `get_team_primary` / `get_team_light` / `get_team_dark`。
  2. `SupercellDraw.gd`：实现粗黑卡通描边（`#1B1410`）、圆角高光盒、立体糖果按钮、脚底柔影、金灿灿皇冠、紫晶圣水滴、带描边与血量的团队血条、多方向描边文字渲染（严格使用传入 `Font`）。
  3. `gloss_sweep.gdshader`：兼容 `gl_compatibility` 的 2D 斜向高光扫光着色器，用于胜利标题、卡面与 `BATTLE!` 按钮质感点缀。
- **验收标准**：
  - 着色器在 `gl_compatibility` 下零编译告警；所有静态绘制方法无外部资源依赖。

### [x] T2.2 统一字体主题与按钮样式（`UITheme.gd`）
- **目标文件**：`scripts/art/UITheme.gd`（`class_name UITheme`）
- **任务要点**：
  1. 预加载并缓存 `res://assets/fonts/DejaVuSans-Bold.ttf`（**严禁创建或引用 `SystemFont`**！）。
  2. 实现第 6.3 节全部方法：`get_font`、`make_button_style`、`make_panel_style`、`style_button`、`style_label`、`create_gloss_material`。
  3. 按钮具备立体底部阴影厚边（Supercell 3D 凸起按键感）与按压下沉反馈。
- **验收标准**：
  - 全文件零 `SystemFont` 字样；`get_font()` 始终返回有效 `FontFile`。

### [x] T2.3 双线河道竞技场渲染器（`ArenaRenderer.gd`）
- **目标文件**：`scripts/art/ArenaRenderer.gd`（`class_name ArenaRenderer`）
- **任务要点**：
  1. 绘制 `ARENA_RECT` 内的双色棋盘草坪、连接国王塔→公主塔→双木桥的浅米色石板兵线、四周厚实石砌场馆围墙与角落装饰灌木/旗帜。
  2. 绘制动态波光碧绿河道（`y = 354..386`，随时间流动的白色高光水纹与岸边泡沫）以及左右两座带木板纹理与绳索护栏的木桥（中心 `x = 104` / `286`，宽 `56px`）。
  3. 响应 `set_deploy_preview(...)`：绘制半透明发光有效部署区（含口袋区边框脉冲）、落点幽灵预览（`archers` 显示 2 点、`imp_swarm` 显示 3 点三角、`fireball` 显示 `66px` 橙红脉冲爆炸圈，非法落点显红色警示 `X`）。
  4. 响应 `set_double_elixir_mode` / `set_overtime_mode`：为场边注入紫金/赤红能量光晕氛围。
- **验收标准**：
  - 河道、双桥、部署高亮与 `GameConfig` 几何坐标逐像素对齐。

### [x] T2.4 单位/卡面/弹道与防御塔渲染器（`UnitRenderer.gd`、`TowerRenderer.gd`）
- **目标文件**：`scripts/art/UnitRenderer.gd`、`scripts/art/TowerRenderer.gd`
- **任务要点**：
  1. `UnitRenderer.gd`：
     - `draw_unit(...)`：为 6 张卡中的 5 个兵种打造高辨识度剪影与动画（走路弹跳、挥砍/射箭/投弹攻击脉冲、受击白闪、部署环形落地进度）：
       - `knight`：亮银头盔+队色披风+长剑+圆盾；
       - `archers`：双马尾/兜帽队色斗篷+木弓；
       - `giant`：超大体型+橙棕胡须+队色肩甲+重拳；
       - `bomber`：骷髅头+飞行员护目镜+怀抱点燃导火索的黑圆炸弹；
       - `imp_swarm`：翠绿大耳哥布林+匕首+顽皮尖帽。
     - `draw_card_portrait(...)`：为全部 6 张卡（含燃烧陨石 `fireball`）绘制清晰饱满的卡牌肖像图（费用不足时适当压暗/降饱和）。
     - `draw_projectile(...)`：绘制箭矢（`arrow` / `tower_arrow`）、加农炮弹（`king_cannon`）、带火花抛物线炸弹（`bomb`）及烈焰拖尾火球（`fireball`）。
  2. `TowerRenderer.gd`：
     - `draw_tower(...)`：区分国王塔（宽石堡+金色王冠+唤醒后露出的旋转重炮/休眠态 `Zzz` 气泡）与公主塔（精致石塔+队色战旗+塔顶旋转弓手）；支持被毁后的碎石废墟形态、受击闪白、开火后坐力以及清晰的顶置血条与数字血量。
- **验收标准**：
  - 蓝红两队色彩对比一目了然，单位大小与 `GameConfig` 半径匹配。

### [x] T2.5 粒子特效与屏震管理器（`VFXManager.gd`）
- **目标文件**：`scripts/art/VFXManager.gd`（`class_name VFXManager`）
- **任务要点**：
  1. 严格实现第 6.3 节全部方法：`spawn_deploy_ring`、`spawn_hit_sparks`、`spawn_splash_explosion`、`spawn_tower_collapse`、`spawn_floating_text`、`spawn_crown_burst`、`trigger_shake`、`get_shake_offset`、`clear_all`。
  2. 采用轻量级数组对象池在 `_process(dt)` 更新并在 `_draw()` 统一批量渲染，确保 60 FPS 无 GC 抖动。
  3. 所有飘字使用 `UITheme.get_font()`（零 `SystemFont`）。
- **验收标准**：
  - 火球爆炸具备核心白闪 + 橙红冲击波环 + 飞溅火星；破塔具备石块崩飞 + 金色皇冠升腾效果。

---

## 3. `[DEV-GAMEPLAY]` 实体逻辑、牌库、战术 AI、主控与竖屏 HUD

**专属文件所有权**：
- `scripts/entities/CrownTower.gd`
- `scripts/entities/Unit.gd`
- `scripts/entities/Projectile.gd`
- `scripts/core/DeckManager.gd`
- `scripts/core/AIOpponent.gd`
- `scripts/core/GameManager.gd`
- `scripts/ui/HUDController.gd`
- `scenes/Main.tscn`

### [x] T3.1 对战实体（`CrownTower.gd`、`Unit.gd`、`Projectile.gd`）
- **目标文件**：`scripts/entities/CrownTower.gd`、`scripts/entities/Unit.gd`、`scripts/entities/Projectile.gd`
- **任务要点**：
  1. `CrownTower.gd`：
     - 国王塔初始 `is_awake = false`，公主塔初始 `is_awake = true`。
     - `take_damage(amount)` 若为休眠国王塔立即调用 `wake_up()`；血量 `<= 0` 时置 `is_destroyed = true` 并发出 `destroyed` 信号。
     - `step_combat` 自动索敌射程内最近存活敌方单位，按 `attack_interval` 通过 `spawn_proj_cb` 发射 `tower_arrow` 或 `king_cannon`，并通过 `TowerRenderer.draw_tower` 渲染。
  2. `Unit.gd`：
     - 完整实现部署倒计时（`deploy_timer` 期间不可移动/攻击，但可受伤害）、索敌规则（`giant` 仅锁定最近存活敌方建筑塔；其余单位优先锁定 `aggro_range` 内最近敌军单位，无则锁定最近敌塔）、双桥河道寻路（异侧必经最近木桥 `x = 104` / `286`，严禁涉水）、单位间柔和防重叠分离与建筑防卡位推出、击退插值（`apply_knockback`），并通过 `UnitRenderer.draw_unit` 渲染。
  3. `Projectile.gd`：
     - 支持追踪弹道（`setup_targeted`：箭矢、炮弹、抛物线溅射炸弹）与定点法术弹道（`setup_spell`：`fireball`，`0.45s` 抛物线飞行至目标点），抵达时回调 `impact_cb` 并自动标记 `is_finished = true`，通过 `UnitRenderer.draw_projectile` 渲染。
- **验收标准**：
  - 严格对齐 PRD 第 6.4 节属性与签名；巨人绝不理会敌方小兵；地面单位 100% 沿双木桥过河。

### [x] T3.2 6 卡循环牌库与圣水引擎（`DeckManager.gd`）
- **目标文件**：`scripts/core/DeckManager.gd`（`class_name DeckManager`）
- **任务要点**：
  1. `init_deck(p_team, rng_seed)`：洗牌 6 张卡，前 4 张置入 `hand`，第 5 张置入 `next_card`，第 6 张置入 `queue`；初始 `elixir = GameConfig.START_ELIXIR`（`5.0`）。
  2. `tick_elixir(dt, is_double_elixir)`：按 `ELIXIR_REGEN_NORMAL` 或 `ELIXIR_REGEN_DOUBLE` 匀速增长至上限 `10.0`，跨整数点时返回 `true`。
  3. `play_slot(slot_idx)`：校验费用并扣除，将 `next_card` 补入 `hand[slot_idx]`，`queue.pop_front()` 补入 `next_card`，刚打出的卡 `queue.append(played_id)`，保证手牌与 `next_card` 永远互不重复。
- **验收标准**：
  - 连续出牌 20 次仍保持 6 张卡完整守恒、手牌 4 张互异且 `next_card` 不在手牌中。

### [x] T3.3 公平智能战术 AI（`AIOpponent.gd`）
- **目标文件**：`scripts/core/AIOpponent.gd`（`class_name AIOpponent`）
- **任务要点**：
  1. 实现 PRD 第 4 节 5 层优先级决策树：残血塔火球斩杀 → 高价值火球清场 → 分路威胁精准防守（对巨人用 `imp_swarm`/`archers`，对人海用 `bomber`） → 满 7 费组织 `giant` + 后排推进 → 满 9.2 费低费防溢水过牌。
  2. 所有输出位置均经 `GameConfig.clamp_to_valid_deploy(TEAM_RED, ...)` 校验，绝不越界下兵、绝不偷费作弊。
- **验收标准**：
  - 面对玩家下巨人时，AI 能在合理时间内组织有效防守；双倍圣水期攻势流畅升级。

### [x] T3.4 对局主控制器与竖屏主场景（`GameManager.gd`、`scenes/Main.tscn`）
- **目标文件**：`scripts/core/GameManager.gd`、`scenes/Main.tscn`
- **任务要点**：
  1. 在 `scenes/Main.tscn` 装配主节点树：`Main` (`GameManager`) → `WorldRoot` (`Node2D`，负责居中对齐 `390x844` 并叠加 `VFXManager.get_shake_offset()`) → `ArenaRenderer`、`TowerLayer`、`UnitLayer`、`ProjectileLayer`、`VFXManager`；以及同级 `SoundSynth` 与 `HUDController` (`CanvasLayer`)。
  2. 完整驱动状态机（`MENU` / `PLAYING` / `PAUSED` / `GAME_OVER`）、`2:00` 倒计时 → `60s` 触发 `2X ELIXIR!` → 平局触发 `30s OVERTIME` 突然死亡 → 残血塔 `TIEBREAKER`、破公主塔解锁口袋并唤醒己方国王塔、破国王塔即时 `3-CROWN KO!`、火球双重伤害（部队 `220` / 塔 `90`）+ 击退 + 屏震 + 震动反馈。
  3. 对接 `SaveManager`（局末自动记录胜负、皇冠数、连胜，开局加载静音偏好）并暴露 `get_match_snapshot()`。
  4. 完善触控输入：同时支持点选卡槽后点战场部署，以及长按卡槽拖至战场松手释放，并实时驱动 `ArenaRenderer.set_deploy_preview(...)`。
- **验收标准**：
  - 无头启动 `Main.tscn` 零报错，完整对局可自动流畅演进至胜负结算。

### [x] T3.5 竖屏单手 HUD 与交互卡坞（`HUDController.gd`）
- **目标文件**：`scripts/ui/HUDController.gd`（`class_name HUDController`）
- **任务要点**：
  1. 动态适配 `DisplayServer.get_display_safe_area()`，顶部 HUD 安全排布于 `y: 0..92`（蓝皇冠计数、居中计时器含 `2X ELIXIR!` / `OVERTIME` 变色状态、红皇冠计数、暂停与静音按钮）。
  2. 底部卡坞（`y: 648..844`，避让底部 `34px` Home Indicator）：绘制 10 格紫晶圣水条、圣水数字水滴、`NEXT` 预告小卡、4 张手牌卡槽（使用 `UnitRenderer.draw_card_portrait` 自绘角色肖像 + 圣水费徽章 + 英文卡名 + 费用不足充能遮罩 + 选中上浮发光），并精准派发点击与拖拽信号。
  3. 构建 4 个精美的 Supercell 风格界面层：标题开战界面（`CROWN LANE CLASH` + 历史战绩条 + 绿色 `BATTLE!` 按钮）、局内居中事件横幅、暂停弹窗、赛后皇冠结算面板（1–3 颗金皇冠 + 胜负原因 + 连胜记录 + `PLAY AGAIN` / `MENU`）。
  4. 全程 100% 使用 `UITheme.get_font()`（`DejaVuSans-Bold.ttf`），**零 `SystemFont`**，所有界面文案为清晰英文。
- **验收标准**：
  - 竖屏 `390x844` 下所有控件互不遮挡，按钮热区 `>= 44x44`，卡槽点击与拖拽丝滑响应。

---

## 4. `[QA]` 自动化测试与全量验收

**专属文件所有权**：
- `tests/run_tests.gd`
- `docs/QA_REPORT.md`

### [x] T4.1 无头自动化测试套件（`tests/run_tests.gd`）
- **目标文件**：`tests/run_tests.gd`（继承 `SceneTree`，通过 `--script res://tests/run_tests.gd` 执行）
- **必测覆盖清单**：
  - [x] **配置与几何对称性**：验证 6 张卡关键数值与 PRD 一致、红蓝塔与双桥对称、河道不可部署、常规区与口袋解锁区（左/右）判定、`fireball` 全场可释放。
  - [x] **牌库与圣水循环**：验证初始 5 费、1x（`1/2.6`）与 2x（`1/1.3`）圣水恢复率、连续出牌 20 次后 6 卡守恒且手牌 4 张无重复。
  - [x] **核心战斗规则**：
     - `giant` 仅以敌方建筑为目标，忽略途经敌军部队，且 0 次涉水违规；
     - `archers` 生成 2 单位、`imp_swarm` 生成 3 单位；
     - `bomber` 溅射命中多名聚集敌人；`fireball` 对部队造成 `220` 伤害、对皇家塔造成 `90` 伤害并附带击退；
     - 国王塔初始休眠，受到火球伤害或任一公主塔被毁后立即唤醒（`is_awake == true`）。
  - [x] **AI 合法性与胜负规则**：
     - `AIOpponent` 严格消耗自身圣水且仅输出合法部署坐标；
     - 摧毁国王塔即时触发 3 皇冠胜利；
     - 常规结束平局进入 `30s OVERTIME`，加时破一塔立即获胜；加时结束平局正确触发残血塔 `TIEBREAKER`。
  - [x] **存档与字体安全门禁**：
     - `SaveManager` 写入/读取/连胜递增与清零/损坏 JSON 恢复测试（使用独立临时测试路径，测试后清理）；
     - 静态扫描全仓库 `scripts/` 与 `scenes/`，断言 `SystemFont` 出现次数为 `0`，断言 `res://assets/fonts/DejaVuSans-Bold.ttf` 存在。
- **验收标准**：
  - [x] 执行 `~/.local/bin/godot --headless --path /home/antigravity/lumonezonalu/crown-lane-clash -s res://tests/run_tests.gd` 全部 35 项用例 `PASS`、退出码为 `0`、0 ObjectDB 泄漏。

### [x] T4.2 端到端冒烟测试与 QA 报告（`docs/QA_REPORT.md`）
- **目标文件**：`docs/QA_REPORT.md`
- **任务要点**：
  - [x] 执行 Godot 无头导入与启动冒烟命令：
     - `~/.local/bin/godot --headless --path /home/antigravity/lumonezonalu/crown-lane-clash --import --quit`（`Exit 0`）
     - `~/.local/bin/godot --headless --path /home/antigravity/lumonezonalu/crown-lane-clash --quit-after 30`（`Exit 0`）
  - [x] 执行 `tests/run_tests.gd` 并记录详细通过清单（35/35 PASS）。
  - [x] 核查 iOS 导出配置项（`gl_compatibility`、`import_etc2_astc=true`、`export/.gdignore`、`com.lumonezonalu.crownlaneclash`、`DejaVuSans-Bold.ttf`、无 `SystemFont`、`app_icon.png 1024x1024`、`HUDController.gd` 零每帧 StyleBox 分配）。
  - [x] 在 `docs/QA_REPORT.md` 输出中文验收结论、测试日志摘要及缺陷修复闭环记录。
- **验收标准**：
  - [x] 零阻断性缺陷，所有自动化检查与冒烟命令 100% 通过。
