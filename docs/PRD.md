# Crown Lane Clash（皇冠双线大乱斗）产品需求文档（PRD）

> **项目定位**：Supercell《皇室战争（Clash Royale）》风格、面向 iPhone 竖屏单手操作的实时双线卡牌对战单人 MVP（玩家 vs 智能战术 AI）。
> **技术栈**：Godot 4.8-stable（GDScript，`GL Compatibility` 渲染器），目标分辨率 `390x844` 竖屏。
> **Bundle ID**：`com.lumonezonalu.crownlaneclash`
> **代码仓库**：`https://github.com/lumonezonalu/crown-lane-clash`

---

## 1. 核心体验与设计支柱

1. **原汁原味的双线河道博弈（Authentic Two-Lane Clash）**
   - 经典的阳光棋盘草坪竞技场、中央碧绿河道与左右双木桥、红蓝双方各 1 座国王塔（King Tower）+ 2 座公主塔（Princess Tower）。
   - 完整还原《皇室战争》两大标志性机制：
     - **推塔解锁口袋部署（Pocket Deployment）**：摧毁敌方任意一侧公主塔后，己方立即解锁该路河道对岸的口袋下兵区，形成极爽的滚雪球攻势。
     - **国王塔休眠与唤醒（King Tower Activation）**：开局国王塔处于休眠态；一旦受到任意伤害（如火球误伤）或己方任一公主塔被摧毁，国王塔立即唤醒开火！
2. **2 分钟紧凑快节奏 + 双倍圣水高潮**
   - 单局常规时间 `2:00`，最后 `60s` 自动进入 **`2X ELIXIR!`**（双倍圣水），平局自动触发 **`30s OVERTIME`**（突然死亡加时赛，先破一塔即胜），加时仍平则触发残血塔决胜（Tiebreaker）。
3. **iPhone 竖屏单手拇指热区体验（Portrait One-Handed UX）**
   - 全程支持 **点击选牌 → 点击战场部署** 与 **长按卡牌拖拽 → 松手直接释放** 双操作模式。
   - 选牌/拖拽时实时高亮有效部署区域（含解锁口袋）与落点预览（多单位阵型点位 / 火球 66px 爆炸范围圈），并辅以震动反馈（Haptics）、打击顿感、屏幕震动与全合成音效。
4. **零外部素材依赖与 iOS 零坑合规**
   - 全部美术采用 Supercell 风格程序化矢量绘制（粗黑描边、高光斜切、鲜艳明快配色）+ 轻量化 `gl_compatibility` 着色器；音效采用内存实时合成 `AudioStreamWAV`。
   - **字体铁律（CRITICAL）**：严禁在任何场景或脚本中使用 `SystemFont`！所有 `Label`、`Button` 与 `draw_string()` 必须统一使用项目内嵌字体 `res://assets/fonts/DejaVuSans-Bold.ttf`。由于该字体仅覆盖拉丁/ASCII 字符集，**所有游戏内 UI 渲染文案必须使用简洁响亮的英文街机文案**（如 `CROWN LANE CLASH`、`BATTLE!`、`2X ELIXIR!`、`SUDDEN DEATH!`、`VICTORY!`、`KNIGHT` 等），确保在真机 iPhone 上 100% 清晰无缺字。

---

## 2. 视口规划、竞技场几何与安全区验证（`390x844`）

### 2.1 竖屏三段式布局总览

| 区域 | 坐标范围 (`x`, `y`) | 尺寸 (`W x H`) | 功能说明与安全区策略 |
| :--- | :--- | :--- | :--- |
| **顶部安全区 HUD** | `x: 0..390`, `y: 0..92` | `390 x 92` | 通过 `DisplayServer.get_display_safe_area()` 读取顶部刘海/灵动岛高度 `safe_top`，核心 HUD 条动态排布在 `y = clamp(safe_top, 38, 48)` 至 `y = 90` 之间，绝不遮挡顶部信息或侵入竞技场。 |
| **双线河道竞技场** | `x: 16..374`, `y: 96..644` | `358 x 548` | 核心对战区（`ARENA_RECT = Rect2(16, 96, 358, 548)`），左右留白 `16px` 绘制立体石墙边框，确保拇指边缘操作不误触系统返回手势。 |
| **底部卡牌与圣水坞** | `x: 0..390`, `y: 648..844` | `390 x 196` | 底部预留 `34px`（`y = 810..844`）避让 iPhone Home Indicator。有效交互区位于 `y = 654..806`（高度 `152px`），完整落在单手拇指舒适扇形区。 |

### 2.2 竞技场精确几何与对称性验证

竞技场中心坐标为 `(195.0, 370.0)`，所有坐标严格满足左右轴对称（`x = 195`）与上下河道对称（`y = 370`）：

| 几何元素 | 精确坐标 / 范围 | 尺寸 / 半径 | 几何合法性校验 |
| :--- | :--- | :--- | :--- |
| **竞技场有效边界** | `x: 16..374`, `y: 96..644` | `358 x 548` | 中心 `x = (16+374)/2 = 195`，中心 `y = (96+644)/2 = 370`。 |
| **中央河道（River）** | `x: 16..374`, `y: 354..386` | 宽 `358`, 高 `32` | 河道中心 `y = 370`，上下各延展 `16px`。地面单位不可直接涉水。 |
| **左木桥（Left Bridge）** | 中心 `x = 104`, `x: 76..132`, `y: 350..390` | 宽 `56`, 高 `40` | 距中线 `91px`，距左墙 `88px`（桥左边距左墙 `60px`），木桥上下各搭接草岸 `4px`。 |
| **右木桥（Right Bridge）** | 中心 `x = 286`, `x: 258..314`, `y: 350..390` | 宽 `56`, 高 `40` | 距中线 `91px`，距右墙 `88px`，与左桥完全镜像对称。 |
| **红方国王塔（Red King）** | `(195, 134)` | 碰撞半径 `30` | 距上墙 `134 - 96 = 38px > 30px`；距河道中心 `236px`。 |
| **红方左公主塔（Red Left）** | `(104, 212)` | 碰撞半径 `24` | 对齐左桥 `x = 104`；距河道中心 `158px`；距红国王塔 `119.9px > 54px`（无重叠）。 |
| **红方右公主塔（Red Right）** | `(286, 212)` | 碰撞半径 `24` | 对齐右桥 `x = 286`；与红左公主塔完全对称。 |
| **蓝方国王塔（Blue King）** | `(195, 606)` | 碰撞半径 `30` | 距下墙 `644 - 606 = 38px > 30px`；距河道中心 `236px`。 |
| **蓝方左公主塔（Blue Left）** | `(104, 528)` | 碰撞半径 `24` | 对齐左桥 `x = 104`；距河道中心 `158px`；距蓝国王塔 `119.9px > 54px`。 |
| **蓝方右公主塔（Blue Right）** | `(286, 528)` | 碰撞半径 `24` | 对齐右桥 `x = 286`；与蓝左公主塔完全对称。 |

### 2.3 部署区域（Deploy Zone）与寻路规则

1. **蓝方（玩家）部署区域**：
   - **常规部队区**：`Rect2(26, 392, 338, 234)`（即 `x: 26..364`, `y: 392..626`），距河道下岸 `6px`，避免单位直接落水。
   - **左路口袋区（摧毁红方左公主塔后解锁）**：`Rect2(26, 260, 169, 88)`（`x: 26..195`, `y: 260..348`），视觉高亮上沿延伸至 `y = 260`（跨越河道上方至红方中场，自动跳过河道水域 `y = 350..390`）。
   - **右路口袋区（摧毁红方右公主塔后解锁）**：`Rect2(195, 260, 169, 88)`（`x: 195..364`, `y: 260..348`）。
   - **法术区（`fireball`）**：全场任意位置 `Rect2(20, 100, 350, 540)`（`x: 20..370`, `y: 100..640`）。
   - **塔体防卡位修正**：落点若与任意存活建筑圆心距离小于 `tower.radius + unit.radius + 4`，自动沿径向推出至安全边界，绝不卡死在塔内。
2. **红方（AI）部署区域（完全对称）**：
   - **常规部队区**：`Rect2(26, 114, 338, 234)`（`x: 26..364`, `y: 114..348`）。
   - **左/右路口袋区（摧毁蓝方对应公主塔后解锁）**：左 `Rect2(26, 392, 169, 88)` / 右 `Rect2(195, 392, 169, 88)`（`y: 392..480`）。
   - **法术区**：全场 `Rect2(20, 100, 350, 540)`。
3. **双桥确定性寻路规则**：
   - 当地面单位与目标处于河道异侧时，优先选择距离自身（或目标）更近的桥梁 `bridge_x ∈ {104, 286}`，先朝桥口 `(bridge_x, 388)`（蓝）或 `(bridge_x, 352)`（红）移动；横向进入 `|x - bridge_x| <= 20` 后直线过桥至对岸，随后直奔目标。
   - 远程单位（`archers`、`bomber`）若与河对岸目标直线距离 `<= attack_range`，可直接隔河攻击！
   - 地面单位间施加柔和分离推力（Separation）+ 建筑碰撞推斥，确保 `archers` 与 `imp_swarm` 自动散开呈阵型推进，不发生重叠粘连。

### 2.4 底部卡牌与圣水坞精确坐标（`y = 648..844`）

- **圣水条行（`y = 654..686`）**：
  - 圣水数值水滴徽章：`Rect2(12, 652, 36, 36)`，显示当前整数圣水 `0..10`。
  - 10 格紫晶圣水进度槽：`Rect2(52, 658, 326, 24)`，内含 10 道等分刻度线、平滑浮点填充、整点满格闪光，以及 `2X ELIXIR` 期间右侧脉冲金紫 `2X` 徽标。
- **卡牌手牌行（`y = 694..804`）**：
  - **NEXT 预告卡位**：`Rect2(10, 728, 52, 72)`（上方 `y = 708..726` 显示小号 `NEXT` 标签），展示下一张即将补入手牌的卡牌缩略图与圣水费。
  - **4 张当前手牌卡槽**（每张 `72 x 102`，间距 `6px`，选中上浮 `12px` 并触发金色外发光）：
    - Slot 0：`Rect2(70, 698, 72, 102)`
    - Slot 1：`Rect2(148, 698, 72, 102)`
    - Slot 2：`Rect2(226, 698, 72, 102)`
    - Slot 3：`Rect2(304, 698, 72, 102)`
  - 费用不足时卡面覆以半透明暗层 + 自下而上的紫色充能遮罩，玩家一眼即可判断距离可释放还差多少圣水。

---

## 3. 核心数值平衡表

### 3.1 圣水与赛程节奏

| 参数标识 | 数值 | 说明 |
| :--- | :--- | :--- |
| `MATCH_DURATION` | `120.0s` (`2:00`) | 常规对战总时长 |
| `DOUBLE_ELIXIR_REMAINING` | `60.0s` (`1:00`) | 剩余 `<= 60s` 触发 **`2X ELIXIR!`**（含横幅与音效） |
| `OVERTIME_DURATION` | `30.0s` (`0:30`) | 常规时间结束若皇冠数相同，自动进入突然死亡加时赛（维持双倍圣水） |
| `MAX_ELIXIR` | `10.0` | 圣水上限（蓝红双方完全公平） |
| `START_ELIXIR` | `5.0` | 开局双方初始圣水 |
| `ELIXIR_REGEN_NORMAL` | `1.0 / 2.6s` (`0.3846/s`) | 常规阶段恢复速率 |
| `ELIXIR_REGEN_DOUBLE` | `1.0 / 1.3s` (`0.7692/s`) | 双倍圣水与加时阶段恢复速率 |

### 3.2 皇家建筑塔数值表

| 建筑类型 | ID (`tower_slot`) | 生命值 (`max_hp`) | 单次伤害 (`damage`) | 攻速 (`attack_interval`) | DPS | 射程 (`range`) | 弹速 (`projectile_speed`) | 碰撞半径 (`radius`) | 特殊机制 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **公主塔** | `princess_left` / `princess_right` | `950` | `42` | `0.85s` | `49.4` | `148px` | `380 px/s` | `24px` | 开局即激活；被摧毁给予敌方 `1` 皇冠 + 解锁该路口袋部署 + 唤醒己方国王塔。 |
| **国王塔** | `king` | `1600` | `52` | `1.00s` | `52.0` | `160px` | `360 px/s` | `30px` | 开局休眠（`is_awake = false`）；受损或任一己方公主塔被毁后立即唤醒；被摧毁立即判敌方 **3 皇冠直接胜利**！ |

### 3.3 6 张经典 Supercell 风格卡牌数值表

双方共用 6 张卡牌组成的循环卡组（4 张手牌 + 1 张 `NEXT` 预告 + 1 张队尾待抽；打出任意卡后，立即从 `NEXT` 补入该槽位，原队尾卡成为新 `NEXT`，打出的卡进入队尾，确保循环公平且零重复）：

| 卡牌 ID | UI 名称 | 圣水 (`cost`) | 类型 (`type`) | 数量 (`spawn_count`) | 单体 HP | 伤害 (`damage`) | 攻速 (`attack_interval`) | 总 DPS | 移速 (`move_speed`) | 射程 (`attack_range`) | 索敌半径 (`aggro_range`) | 溅射/范围 (`splash_radius`) | 目标偏好 (`targets`) | 部署延迟 (`deploy_delay`) | 阵型偏移 (`spawn_offsets`) / 特殊机制 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `knight` | `KNIGHT` | `3` | `troop` | `1` | `460` | `58` | `1.1s` | `52.7` | `56` | `26px` | `115px` | `0` | `any` | `0.8s` | `[Vector2.ZERO]`；高性价比近战半肉前排，攻守兼备。 |
| `archers` | `ARCHERS` | `3` | `troop` | `2` | `155` | `34` | `1.0s` | `68.0` | `60` | `120px` | `135px` | `0` | `any` | `0.8s` | `[Vector2(-14, 0), Vector2(14, 0)]`；弹速 `340`，远程双人组，后排输出主力。 |
| `giant` | `GIANT` | `5` | `troop` | `1` | `1180` | `88` | `1.5s` | `58.7` | `40` | `28px` | `999px` | `0` | `buildings` | `1.0s` | `[Vector2.ZERO]`；半径 `18px`，**仅攻击建筑**！推进核心坦克，迫使对手出兵防守。 |
| `bomber` | `BOMBER` | `3` | `troop` | `1` | `175` | `72` | `1.5s` | `48.0` | `58` | `105px` | `130px` | `44px` | `any` | `0.8s` | `[Vector2.ZERO]`；抛物线投弹（弹速 `240`），范围溅射克制人海与后排。 |
| `imp_swarm` | `GOBLINS` | `2` | `troop` | `3` | `95` | `28` | `0.9s` | `93.3` | `88` | `22px` | `115px` | `0` | `any` | `0.6s` | `[Vector2(0, -12), Vector2(-14, 10), Vector2(14, 10)]`；极速三人组，高秒伤切巨人、过牌奇袭神卡。 |
| `fireball` | `FIREBALL` | `4` | `spell` | `0` | `—` | 部队 `220` / 塔 `90` | `—` | 瞬间爆发 | 飞行 `0.45s` | 全场 | `—` | `66px` | `any` | `0.0s` | 从己方国王塔拖尾飞向目标点；命中触发径向击退（普通部队 `32px`，巨人 `14px`）+ 强屏震（`amp = 10.0, dur = 0.28s`）。 |

> **克制循环设计验证**：
> - `GIANT`（5 费）强拆建筑 → 被 `GOBLINS`（2 费，93.3 DPS）低费速解 → `GOBLINS` 与 `ARCHERS` 被 `BOMBER`（3 费溅射）与 `FIREBALL`（4 费清场）反制 → `BOMBER` 与 `ARCHERS` 被 `KNIGHT`（3 费前排）贴脸切掉。6 张卡构成完整、清晰的剪刀石头布战术闭环！

---

## 4. 智能战术 AI 对手设计（`AIOpponent.gd`）

AI 使用独立的 `DeckManager` 实例，**严格遵守与玩家完全相同的 0..10 圣水池、恢复速度与 6 卡循环机制**（绝不作弊偷费），每 `0.45s..0.75s`（双倍圣水阶段提速至 `0.35s..0.55s`）执行一次战术评估：

1. **优先级 1 — 残血塔斩杀（Finisher）**
   - 若手牌含 `fireball` 且圣水 `>= 4`，检查蓝方任意存活建筑塔是否 `hp <= 90`（优先检查国王塔，其次公主塔）。命中即刻发射火球斩杀！
2. **优先级 2 — 高价值法术解场（Value Fireball）**
   - 若手牌含 `fireball` 且圣水 `>= 4`，扫描蓝方部队聚集点（半径 `66px` 内覆盖至少 2 名非巨人部队，或覆盖 `>= 1` 名部队且同时波及蓝方存活公主塔），估算收益 `>= 4` 费则果断砸火球。
3. **优先级 3 — 分路威胁防守（Lane Defense）**
   - 分别计算左路（`x < 195`）与右路（`x >= 195`）过河或逼近桥头的蓝方单位威胁值（`y < 430`）：
     - 面对 **蓝方巨人（`giant`）**：优先在受威胁公主塔前侧（`y = 265..295`）投放 `imp_swarm` > `archers` > `knight` 高 DPS 速解。
     - 面对 **集群/人海（2+ 单位）**：优先在公主塔后侧安全位（`y = 235..260`）投放 `bomber` 溅射清理，其次 `knight` 拉扯。
     - 面对 **单体近战（`knight`）**：优先在红方中场拉扯位（`x = 158` 或 `232`, `y = 275`）投放 `knight` / `archers` 吸引至双塔火力交叉区。
4. **优先级 4 — 蓄费组织推进（Giant Beatdown Push）**
   - 若己方已有存活的 `giant` 正在前推且圣水 `>= 3`：在其身后 `36px` 处补放 `archers` 或 `bomber` 形成经典“巨人+后排”组合推进。
   - 若场上无紧迫威胁且圣水 `>= 7.0`（双倍圣水期 `>= 5.8`）：选择蓝方血量更低的一路（或未解锁口袋的一路），在红方后排（`y = 175`）沉底 `giant`；若手中无巨人则组织 `knight` + `archers`/`bomber` 桥头小推进。
5. **优先级 5 — 防满费溢出（Anti-Leak Cycle）**
   - 若圣水 `>= 9.2` 且无上述触发，在红方国王塔斜后方（`y = 165`）低费过牌（优先 `imp_swarm` / `archers` / `bomber` / `knight`），保证圣水不浪费。

---

## 5. 胜负规则、局外成长与持久化

### 5.1 胜负与皇冠判定

1. **即时 3 皇冠击杀（3-Crown KO）**：任意一方国王塔生命值归零，摧毁方皇冠数立即记为 `3`，对局即刻结束并播放全屏爆塔特效与皇冠礼花。
2. **常规时间归零（`0:00`）**：
   - 比较双方皇冠数（每摧毁一座公主塔 `+1` 皇冠），皇冠多者获胜（`win_reason = "TIME UP"`）。
   - 若双方皇冠数相等 → 自动触发 **`SUDDEN DEATH!`**（`30s OVERTIME`，保持双倍圣水）。
3. **加时赛突然死亡（Sudden Death）**：
   - 加时期间任意一方**率先摧毁敌方任意一座塔**，立即获胜（`win_reason = "OVERTIME KO!"`）。
   - 若 `30s` 加时结束仍无人破塔 → 启动 **残血塔决胜（Tiebreaker）**：分别取双方所有存活建筑塔中最低当前血量 `min_hp`，最低血量更高的一方获胜（`win_reason = "TIEBREAKER"`）；若完全相等则判平局（`DRAW`）。

### 5.2 本地数据持久化（`SaveManager.gd`）

保存路径：`user://crown_lane_clash_save.json`，持久化字段如下：
- `best_crowns: int`（历史单局最高获胜皇冠数 `0..3`）
- `wins: int`（总胜场）
- `losses: int`（总负场）
- `draws: int`（总平局）
- `win_streak: int`（当前连胜）
- `best_streak: int`（历史最高连胜）
- `games_played: int`（总对局数）
- `muted: bool`（静音开关）

---

## 6. 跨模块接口契约与零冲突文件所有权（严格遵守！）

为确保 `[DEV-CORE]`、`[ART]`、`[DEV-GAMEPLAY]`、`[QA]` 并行开发零冲突、零编译报错，所有模块必须严格实现并调用以下精确类与方法签名，且**禁止越权修改非所属文件**。

### 6.1 零冲突文件所有权总表

| 归属角色 | 专属文件列表 | 说明 |
| :--- | :--- | :--- |
| **`[DEV-CORE]`** | `project.godot`, `export_presets.cfg`, `.gitignore`, `export/.gdignore`, `README.md`, `scripts/core/GameConfig.gd`, `scripts/core/SaveManager.gd`, `scripts/core/SoundSynth.gd` | 项目配置、iOS 导出预设、核心数值表、存档与合成音效。 |
| **`[ART]`** | `scripts/art/ArtPalette.gd`, `scripts/art/SupercellDraw.gd`, `scripts/art/UITheme.gd`, `assets/shaders/gloss_sweep.gdshader`, `scripts/art/ArenaRenderer.gd`, `scripts/art/UnitRenderer.gd`, `scripts/art/TowerRenderer.gd`, `scripts/art/VFXManager.gd` | 视觉色板、程序化卡通绘图原语、UI 主题与内嵌字体加载、高光着色器、场景/单位/防御塔渲染与粒子特效。 |
| **`[DEV-GAMEPLAY]`** | `scripts/entities/CrownTower.gd`, `scripts/entities/Unit.gd`, `scripts/entities/Projectile.gd`, `scripts/core/DeckManager.gd`, `scripts/core/AIOpponent.gd`, `scripts/core/GameManager.gd`, `scripts/ui/HUDController.gd`, `scenes/Main.tscn` | 实体逻辑、牌库与圣水循环、战术 AI、对局主控、竖屏 HUD 与主场景装配。 |
| **`[QA]`** | `tests/run_tests.gd`, `docs/QA_REPORT.md` | 自动化无头单元测试脚本与全量 QA 验收报告。 |

> **协作约束**：不依赖 `project.godot` Autoload 全局单例；所有工具类通过 `class_name` 直接访问，节点型管理器（`SoundSynth`、`ArenaRenderer`、`VFXManager`、`HUDController`）统一由 `GameManager` / `Main.tscn` 实例化与注入。

---

### 6.2 `[DEV-CORE]` 模块精确签名

#### `scripts/core/GameConfig.gd`（`extends RefCounted`, `class_name GameConfig`）
```gdscript
const VIEWPORT_WIDTH: float = 390.0
const VIEWPORT_HEIGHT: float = 844.0
const HUD_TOP_HEIGHT: float = 92.0
const ARENA_RECT: Rect2 = Rect2(16.0, 96.0, 358.0, 548.0)
const DOCK_RECT: Rect2 = Rect2(0.0, 648.0, 390.0, 196.0)

const RIVER_TOP_Y: float = 354.0
const RIVER_BOTTOM_Y: float = 386.0
const RIVER_CENTER_Y: float = 370.0
const LEFT_LANE_X: float = 104.0
const RIGHT_LANE_X: float = 286.0
const CENTER_X: float = 195.0
const BRIDGE_WIDTH: float = 56.0
const BRIDGE_HALF_W: float = 28.0

const DEPLOY_X_MIN: float = 26.0
const DEPLOY_X_MAX: float = 364.0
const BLUE_DEPLOY_Y_MIN: float = 392.0
const BLUE_DEPLOY_Y_MAX: float = 626.0
const BLUE_POCKET_Y_MIN: float = 260.0
const RED_DEPLOY_Y_MIN: float = 114.0
const RED_DEPLOY_Y_MAX: float = 348.0
const RED_POCKET_Y_MAX: float = 480.0

const TEAM_BLUE: int = 0
const TEAM_RED: int = 1
const TOWER_KING: String = "king"
const TOWER_PRINCESS_LEFT: String = "princess_left"
const TOWER_PRINCESS_RIGHT: String = "princess_right"

const MATCH_DURATION: float = 120.0
const DOUBLE_ELIXIR_REMAINING: float = 60.0
const OVERTIME_DURATION: float = 30.0
const MAX_ELIXIR: float = 10.0
const START_ELIXIR: float = 5.0
const ELIXIR_REGEN_NORMAL: float = 1.0 / 2.6
const ELIXIR_REGEN_DOUBLE: float = 1.0 / 1.3
const FONT_PATH: String = "res://assets/fonts/DejaVuSans-Bold.ttf"

const CARD_ORDER: Array[String] = ["knight", "archers", "giant", "bomber", "imp_swarm", "fireball"]
const CARDS: Dictionary = { ... }       # 键为 6 张卡 ID，字段严格按第 3.3 节定义
const TOWER_STATS: Dictionary = { ... } # 键为 "king", "princess"
const TOWER_LAYOUT: Dictionary = { ... } # 键为 TEAM_BLUE, TEAM_RED

static func get_card(card_id: String) -> Dictionary
static func get_tower_stats(tower_slot: String) -> Dictionary
static func get_tower_pos(team: int, tower_slot: String) -> Vector2
static func is_in_river(pos: Vector2) -> bool
static func is_on_bridge(pos: Vector2) -> bool
static func get_nearest_bridge_x(x: float) -> float
static func get_valid_deploy_rects(team: int, card_id: String, enemy_left_down: bool, enemy_right_down: bool) -> Array[Rect2]
static func is_valid_deploy_pos(team: int, card_id: String, pos: Vector2, enemy_left_down: bool, enemy_right_down: bool) -> bool
static func clamp_to_valid_deploy(team: int, card_id: String, pos: Vector2, enemy_left_down: bool, enemy_right_down: bool) -> Vector2
```

#### `scripts/core/SaveManager.gd`（`extends RefCounted`, `class_name SaveManager`）
```gdscript
static var save_path: String = "user://crown_lane_clash_save.json"

static func get_default_data() -> Dictionary
static func load_data() -> Dictionary
static func save_data(data: Dictionary) -> bool
static func record_match(won: bool, draw: bool, player_crowns: int) -> Dictionary
static func set_muted(is_muted: bool) -> void
static func is_muted() -> bool
static func reset_data() -> Dictionary
```

#### `scripts/core/SoundSynth.gd`（`extends Node`, `class_name SoundSynth`）
```gdscript
func set_muted(value: bool) -> void
func is_muted() -> bool
func play_card_select() -> void
func play_card_deploy(card_id: String) -> void
func play_elixir_ready() -> void
func play_hit_melee() -> void
func play_arrow_shoot() -> void
func play_bomb_explode() -> void
func play_fireball_launch() -> void
func play_fireball_impact() -> void
func play_tower_destroy() -> void
func play_king_wake() -> void
func play_double_elixir() -> void
func play_victory() -> void
func play_defeat() -> void
func play_ui_click() -> void
func play_invalid() -> void
```

---

### 6.3 `[ART]` 模块精确签名

#### `scripts/art/ArtPalette.gd`（`extends RefCounted`, `class_name ArtPalette`）
```gdscript
const GRASS_LIGHT: Color = Color("#7EC850")
const GRASS_DARK: Color = Color("#6EB642")
const LANE_PATH: Color = Color("#E0C98F")
const LANE_PATH_EDGE: Color = Color("#C2A66B")
const STONE_WALL: Color = Color("#6B635B")
const STONE_WALL_HIGHLIGHT: Color = Color("#8D847B")
const RIVER_DEEP: Color = Color("#1B9AAA")
const RIVER_MID: Color = Color("#2EC4D6")
const RIVER_FOAM: Color = Color("#BDF4FA")
const BRIDGE_WOOD: Color = Color("#B5753C")
const BRIDGE_DARK: Color = Color("#7A4920")

const BLUE_PRIMARY: Color = Color("#2B8CFF")
const BLUE_LIGHT: Color = Color("#68B5FF")
const BLUE_DARK: Color = Color("#1553A8")
const RED_PRIMARY: Color = Color("#F04438")
const RED_LIGHT: Color = Color("#FF7A70")
const RED_DARK: Color = Color("#9E1C16")

const GOLD_BRIGHT: Color = Color("#FFE047")
const GOLD_MID: Color = Color("#F5A623")
const GOLD_DARK: Color = Color("#A86008")
const ELIXIR_BRIGHT: Color = Color("#F266FF")
const ELIXIR_MID: Color = Color("#C82CE8")
const ELIXIR_DARK: Color = Color("#6B1285")
const GREEN_PLAY: Color = Color("#46C93A")
const OUTLINE_INK: Color = Color("#1B1410")
const PANEL_BG: Color = Color("#1E283B")
const PANEL_BORDER: Color = Color("#496085")
const DEPLOY_VALID_FILL: Color = Color(0.28, 0.78, 1.0, 0.22)
const DEPLOY_VALID_BORDER: Color = Color(0.60, 0.92, 1.0, 0.78)
const DEPLOY_INVALID_FILL: Color = Color(0.98, 0.26, 0.24, 0.28)

static func get_team_primary(team: int) -> Color
static func get_team_light(team: int) -> Color
static func get_team_dark(team: int) -> Color
```

#### `scripts/art/SupercellDraw.gd`（`extends RefCounted`, `class_name SupercellDraw`）
```gdscript
static func draw_rounded_box(ci: CanvasItem, rect: Rect2, radius: float, fill: Color, border_color: Color = Color("#1B1410"), border_width: float = 2.5, top_gloss: bool = true) -> void
static func draw_glossy_button(ci: CanvasItem, rect: Rect2, base_color: Color, pressed: bool = false, radius: float = 12.0) -> void
static func draw_outlined_circle(ci: CanvasItem, center: Vector2, radius: float, fill: Color, outline_color: Color = Color("#1B1410"), outline_width: float = 2.2) -> void
static func draw_shadow(ci: CanvasItem, pos: Vector2, rx: float, ry: float, alpha: float = 0.28) -> void
static func draw_crown(ci: CanvasItem, center: Vector2, size: float, fill: Color, outlined: bool = true) -> void
static func draw_elixir_drop(ci: CanvasItem, center: Vector2, radius: float, fill: Color = Color("#D63AF9")) -> void
static func draw_hp_bar(ci: CanvasItem, center_top: Vector2, width: float, height: float, ratio: float, team: int, show_text: bool = false, font: Font = null, hp_text: String = "") -> void
static func draw_outlined_text(ci: CanvasItem, font: Font, pos: Vector2, text: String, font_size: int, fill: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, width: float = -1.0, outline_color: Color = Color("#1A120E"), outline_px: int = 2) -> void
```

#### `scripts/art/UITheme.gd`（`extends RefCounted`, `class_name UITheme`）
> **严格禁止使用 `SystemFont`**，统一加载 `res://assets/fonts/DejaVuSans-Bold.ttf`！
```gdscript
static func get_font() -> Font
static func make_button_style(base_color: Color, pressed: bool = false, radius: int = 12) -> StyleBoxFlat
static func make_panel_style(bg_color: Color, border_color: Color, radius: int = 14, border_width: int = 3) -> StyleBoxFlat
static func style_button(btn: Button, base_color: Color, font_size: int = 16) -> void
static func style_label(lbl: Label, font_size: int = 16, text_color: Color = Color.WHITE, outline_size: int = 4) -> void
static func create_gloss_material() -> ShaderMaterial
```

#### `scripts/art/ArenaRenderer.gd`（`extends Node2D`, `class_name ArenaRenderer`）
```gdscript
func set_deploy_preview(active: bool, card_id: String, valid_rects: Array[Rect2], cursor_pos: Vector2, is_valid_pos: bool) -> void
func set_double_elixir_mode(enabled: bool) -> void
func set_overtime_mode(enabled: bool) -> void
func set_tower_ruin_state(team: int, slot: String, destroyed: bool) -> void
func reset_visuals() -> void
```

#### `scripts/art/UnitRenderer.gd`（`extends RefCounted`, `class_name UnitRenderer`）
```gdscript
static func draw_unit(ci: CanvasItem, card_id: String, team: int, pos: Vector2, facing_dir: Vector2, anim_phase: float, attack_pulse: float, hit_flash: float, deploy_progress: float, scale_factor: float = 1.0) -> void
static func draw_card_portrait(ci: CanvasItem, card_id: String, rect: Rect2, affordable: bool = true) -> void
static func draw_projectile(ci: CanvasItem, proj_type: String, team: int, pos: Vector2, velocity: Vector2, arc_height: float, radius: float, time_alive: float) -> void
```

#### `scripts/art/TowerRenderer.gd`（`extends RefCounted`, `class_name TowerRenderer`）
```gdscript
static func draw_tower(ci: CanvasItem, tower_slot: String, team: int, pos: Vector2, radius: float, hp: float, max_hp: float, is_awake: bool, is_destroyed: bool, aim_dir: Vector2, recoil: float, hit_flash: float, anim_time: float, font: Font) -> void
```

#### `scripts/art/VFXManager.gd`（`extends Node2D`, `class_name VFXManager`）
```gdscript
func spawn_deploy_ring(pos: Vector2, team: int, radius: float = 28.0) -> void
func spawn_hit_sparks(pos: Vector2, color: Color, count: int = 6) -> void
func spawn_splash_explosion(pos: Vector2, radius: float, is_fireball: bool = false) -> void
func spawn_tower_collapse(pos: Vector2, team: int, is_king: bool = false) -> void
func spawn_floating_text(pos: Vector2, text: String, color: Color, font_size: int = 15) -> void
func spawn_crown_burst(pos: Vector2, team: int) -> void
func trigger_shake(amplitude: float, duration: float) -> void
func get_shake_offset() -> Vector2
func clear_all() -> void
```

---

### 6.4 `[DEV-GAMEPLAY]` 模块精确签名

#### `scripts/entities/CrownTower.gd`（`extends Node2D`, `class_name CrownTower`）
```gdscript
signal destroyed(tower: CrownTower)
signal damaged(tower: CrownTower, amount: float)

var team: int
var tower_slot: String
var hp: float
var max_hp: float
var damage: float
var attack_interval: float
var attack_range: float
var radius: float
var projectile_speed: float
var is_awake: bool
var is_destroyed: bool

func setup(p_team: int, p_slot: String) -> void
func take_damage(amount: float) -> float
func wake_up() -> void
func step_combat(dt: float, enemies: Array, spawn_proj_cb: Callable) -> void
func get_hp_ratio() -> float
```

#### `scripts/entities/Unit.gd`（`extends Node2D`, `class_name Unit`）
```gdscript
signal died(unit: Unit)

var card_id: String
var team: int
var hp: float
var max_hp: float
var damage: float
var attack_interval: float
var move_speed: float
var attack_range: float
var aggro_range: float
var splash_radius: float
var radius: float
var targets_buildings_only: bool
var deploy_timer: float
var is_dead: bool
var facing_dir: Vector2

func setup(p_card_id: String, p_team: int, p_pos: Vector2) -> void
func take_damage(amount: float) -> float
func apply_knockback(impulse: Vector2) -> void
func is_deploying() -> bool
func step_ai(dt: float, enemy_units: Array, enemy_towers: Array, all_units: Array, all_towers: Array, attack_cb: Callable) -> void
```

#### `scripts/entities/Projectile.gd`（`extends Node2D`, `class_name Projectile`）
```gdscript
var proj_type: String
var team: int
var damage: float
var tower_damage: float
var splash_radius: float
var knockback: float
var is_finished: bool

func setup_targeted(p_type: String, p_team: int, start_pos: Vector2, target_node: Node2D, p_damage: float, p_speed: float, p_splash: float = 0.0) -> void
func setup_spell(p_type: String, p_team: int, start_pos: Vector2, target_pos: Vector2, p_troop_dmg: float, p_tower_dmg: float, p_radius: float, p_knockback: float, p_flight_time: float) -> void
func step_flight(dt: float, impact_cb: Callable) -> void
```

#### `scripts/core/DeckManager.gd`（`extends RefCounted`, `class_name DeckManager`）
```gdscript
var team: int
var elixir: float
var hand: Array[String]
var next_card: String
var queue: Array[String]

func init_deck(p_team: int, rng_seed: int = -1) -> void
func tick_elixir(dt: float, is_double_elixir: bool) -> bool
func can_play_slot(slot_idx: int) -> bool
func can_afford(card_id: String) -> bool
func play_slot(slot_idx: int) -> String
func get_slot_index(card_id: String) -> int
```

#### `scripts/core/AIOpponent.gd`（`extends RefCounted`, `class_name AIOpponent`）
```gdscript
func reset(rng_seed: int = -1) -> void
func decide_action(dt: float, ai_deck: DeckManager, blue_units: Array, red_units: Array, blue_towers: Dictionary, red_towers: Dictionary, is_double_elixir: bool) -> Dictionary
```

#### `scripts/core/GameManager.gd`（`extends Node2D`, `class_name GameManager`）
```gdscript
const STATE_MENU: String = "MENU"
const STATE_PLAYING: String = "PLAYING"
const STATE_PAUSED: String = "PAUSED"
const STATE_GAME_OVER: String = "GAME_OVER"

func start_match(rng_seed: int = -1) -> void
func toggle_pause() -> void
func toggle_mute() -> void
func restart_match() -> void
func return_to_menu() -> void
func select_card_slot(slot_idx: int) -> void
func try_deploy_card(team: int, slot_idx: int, world_pos: Vector2) -> bool
func get_match_snapshot() -> Dictionary
```

#### `scripts/ui/HUDController.gd`（`extends CanvasLayer`, `class_name HUDController`）
```gdscript
signal battle_pressed()
signal pause_pressed()
signal resume_pressed()
signal restart_pressed()
signal menu_pressed()
signal mute_pressed()
signal card_slot_selected(slot_idx: int)
signal card_drag_updated(slot_idx: int, screen_pos: Vector2, active: bool)
signal card_drag_released(slot_idx: int, screen_pos: Vector2)

func sync_from_snapshot(snapshot: Dictionary, save_stats: Dictionary, selected_slot: int, is_muted: bool) -> void
func show_banner(text: String, accent_color: Color, duration: float = 1.6) -> void
func set_screen_state(state: String) -> void
```

---

## 7. 触控、手感与视口缩放规范

1. **坐标映射一致化**：由于启用 `stretch/mode="canvas_items"` + `stretch/aspect="expand"`，在 iPhone 15 / Pro Max 等不同纵横比设备上，`GameManager` 在 `_ready()` 与视口尺寸变化时将世界根节点居中偏移 `Vector2((vp.x - 390.0) * 0.5, (vp.y - 844.0) * 0.5)`，并统一通过 `world_root.get_global_transform_with_canvas().affine_inverse() * screen_pos` 将任意触屏坐标精准转换至 `390x844` 逻辑竞技场坐标。
2. **双模式单手操控**：
   - **点选部署**：点击底部 4 张手牌之一 → 卡牌上浮发光 + 竞技场浮现蓝色半透明部署区高亮 → 点击有效区域即部署；若点击非法区域触发红色闪框 + 轻震动 + `play_invalid()`。
   - **拖拽部署**：按住手牌并向上拖离卡坞进入竞技场 → 实时显示落点预览（多兵种显示圆点阵型，火球显示 `66px` 红色/橙色爆炸半径环）→ 松手即释放；拖回底部卡坞松手则平滑取消。
3. **爽感反馈（Game Feel）**：
   - 单位落地：蓝色/红色扩散光环 + 部署倒计时环形读条 + 轻触觉反馈 `Input.vibrate_handheld(18)`。
   - 火球命中：`0.45s` 抛物线炽焰拖尾 + 爆炸多层冲击波 + 径向击退 + `10px` 屏震 + 重触觉反馈 `Input.vibrate_handheld(45)`。
   - 破塔时刻：石块飞溅 + 金色皇冠飞出粒子 + 居中横幅 + 强屏震 + 胜利号角。

---

## 8. 验收标准（Definition of Done）

- [ ] 无头导入与启动零报错：`~/.local/bin/godot --headless --path /home/antigravity/lumonezonalu/crown-lane-clash --import --quit` 与 `--quit-after 30` 退出码均为 `0` 且无 `SCRIPT ERROR`。
- [ ] 字体合规：全仓库检索 `SystemFont` 结果为 `0`，所有 UI 文本均使用 `res://assets/fonts/DejaVuSans-Bold.ttf` 且为纯英文清晰街机文案。
- [ ] 自动化测试全绿：`tests/run_tests.gd` 完整覆盖几何对称、口袋部署解锁、6 卡循环与圣水恢复、巨人仅打塔、火球双伤（220/90）、国王塔唤醒、AI 合法出牌、3 皇冠与加时决胜、存档持久化，全部 PASS。
- [ ] iOS 导出就绪：`project.godot`（`gl_compatibility`、`import_etc2_astc=true`、`emulate_touch_from_mouse=true`）、`export_presets.cfg`（`com.lumonezonalu.crownlaneclash`、`YOUR_TEAM_ID`、`export/ios/CrownLaneClash.ipa`）、`export/.gdignore` 与 `.gitignore` 配置完备。
