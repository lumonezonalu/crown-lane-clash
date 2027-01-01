# Crown Lane Clash（皇冠双线大乱斗）

一款 Supercell《皇室战争（Clash Royale）》风格的 iOS 竖屏单手实时双线卡牌对战游戏，基于 **Godot 4.8-stable**（GDScript + `GL Compatibility`）打造，零外部美术/音频素材依赖，开箱支持 Mac + Xcode 部署到个人 iPhone。

---

## 核心玩法亮点

- **原汁原味的双线河道竞技场（`390x844` 竖屏单手体验）**
  - 左右对称双木桥、碧绿流水河道、红蓝各 1 座国王塔（King Tower）+ 2 座公主塔（Princess Tower）。
  - **推塔解锁口袋部署（Pocket Deployment）**：摧毁敌方任意一侧公主塔后，立即解锁该路河对岸的口袋下兵区，打出爽快滚雪球压制。
  - **国王塔休眠与唤醒（King Tower Activation）**：开局国王塔处于休眠态，受到任意伤害（如火球波及）或己方任一公主塔被毁后立即唤醒开炮。
- **紧凑 2 分钟对局 + 双倍圣水高潮**
  - 常规对局 `2:00`，最后 `60s` 自动触发 **`2X ELIXIR!`**（圣水恢复速率翻倍）。
  - 时间归零若皇冠数相同，自动进入 **`30s SUDDEN DEATH OVERTIME`**（先破一塔即胜）；若仍平局则启动残血塔决胜（`TIEBREAKER`）。
- **单手双模式精准操控**
  - 支持 **点选卡牌 → 点击战场部署** 与 **长按卡牌拖拽 → 松手直接释放**，实时高亮有效部署区、阵型落点与火球 `66px` 爆炸范围预览。
  - 全程配有屏幕震动、命中闪白、飘字反馈、内存合成卡通音效与 iPhone 触觉反馈（Haptics）。
- **公平不作弊的 5 层智能战术 AI**
  - 与玩家共享完全一致的 `0..10` 圣水恢复速度与 6 卡循环牌库；按优先级执行：残血塔火球斩杀 → 高价值火球清场 → 分路针对防守（哥布林/弓手解巨人、炸弹兵清人海）→ 蓄费巨人推进 → 防溢水过牌。

---

## 6 张经典卡牌一览

| 卡牌 | 费 | 类型 | 数量 | 单体 HP | 伤害 | 机制与定位 |
| :--- | :-: | :-: | :-: | :-: | :-: | :--- |
| **KNIGHT**（`knight`） | 3 | 部队 | 1 | 460 | 58 | 高性价比近战半肉前排，攻守兼备 |
| **ARCHERS**（`archers`） | 3 | 部队 | 2 | 155 | 34 | 远程双人组，后排稳定输出 |
| **GIANT**（`giant`） | 5 | 部队 | 1 | 1180 | 88 | **仅攻击建筑**，推进核心坦克 |
| **BOMBER**（`bomber`） | 3 | 部队 | 1 | 175 | 72 | 抛物线范围溅射（`44px`），专克人海 |
| **GOBLINS**（`imp_swarm`） | 2 | 部队 | 3 | 95 | 28 | 极速三人组，高 DPS 速解巨人与过牌 |
| **FIREBALL**（`fireball`） | 4 | 法术 | — | — | 220 / 塔 90 | 全场释放，`66px` 爆炸范围 + 径向击退 + 强屏震 |

---

## 多模块解耦架构

```text
crown-lane-clash/
├── project.godot                  # Godot 4.8-stable, 390x844 竖屏, GL Compatibility, ETC2/ASTC
├── export_presets.cfg             # iOS 导出预设 (com.lumonezonalu.crownlaneclash)
├── scenes/
│   └── Main.tscn                  # 主场景装配
├── assets/
│   ├── fonts/DejaVuSans-Bold.ttf  # 内嵌字体（零 SystemFont，iOS 100% 不缺字）
│   ├── icons/app_icon.png         # 应用图标
│   └── shaders/gloss_sweep.gdshader
├── scripts/
│   ├── core/
│   │   ├── GameConfig.gd          # 竞技场几何、6 卡数值、塔属性、部署与过桥判定
│   │   ├── SaveManager.gd         # 本地战绩与静音持久化 (user://crown_lane_clash_save.json)
│   │   ├── SoundSynth.gd          # 内存实时合成 16-bit PCM 卡通音效 + 12 声道池 + Haptics
│   │   ├── DeckManager.gd         # 6 卡循环牌库与 1x/2x 圣水引擎
│   │   ├── AIOpponent.gd          # 5 层优先级公平战术 AI
│   │   └── GameManager.gd         # 对局状态机、胜负/加时判定、触控坐标映射
│   ├── art/                       # ArtPalette / SupercellDraw / UITheme / Arena/Unit/Tower/VFX 渲染器
│   ├── entities/                  # CrownTower / Unit / Projectile
│   └── ui/
│       └── HUDController.gd       # 灵动岛/Home 条安全区适配 HUD 与底部交互卡坞
└── tests/
    └── run_tests.gd               # 自动化无头单元测试套件
```

---

## 本地无头验证与自动化测试（Godot 4.8）

```bash
# 1. 无头资源导入校验
~/.local/bin/godot --headless --path . --import --quit

# 2. 启动冒烟测试（30 帧自动退出，检查零脚本/场景报错）
~/.local/bin/godot --headless --path . --quit-after 30

# 3. 运行全量自动化单元测试
~/.local/bin/godot --headless --path . --script res://tests/run_tests.gd
```

---

## Mac + Xcode 部署到个人 iPhone

### 首次构建与安装（无需付费开发者账号）

1. 在 Mac 上拉取仓库并在 **Godot 4.8-stable (macOS)** 中打开 `project.godot`：
   ```bash
   git clone https://github.com/lumonezonalu/crown-lane-clash.git
   ```
2. 确认已安装 `4.8.stable` iOS 导出模板（`Editor → Manage Export Templates…`；若镜像下载慢，可通过浏览器下载 `Godot_v4.8-stable_export_templates.tpz` 后点击 `Install from File`）。
3. 点击 **`Project → Export… → iOS → Export Project…`**，导出至 `export/ios/CrownLaneClash.ipa`。
   > 提示：在完成 Xcode 签名前，导出末尾若提示 `ARCHIVE FAILED` 属于正常现象，`export/ios/CrownLaneClash.xcodeproj` 已经成功生成。
4. 双击打开 `export/ios/CrownLaneClash.xcodeproj`：
   - 进入 **`Signing & Capabilities`**，勾选 **`Automatically manage signing`**。
   - 在 **`Team`** 中选择你的个人 Apple ID（Personal Team），并确保 **`Bundle Identifier`** 唯一（如 `com.lumonezonalu.crownlaneclash`）。
5. 数据线连接 iPhone（需在 iPhone `设置 → 隐私与安全性 → 开发者模式` 中开启开发者模式），在 Xcode 顶部设备栏选中你的 iPhone，点击 **Run (▶)** 即可安装运行。
   > 首次运行需在 iPhone `设置 → 通用 → VPN 与设备管理` 中信任你的开发者证书。

### 后续 30 秒极速更新（`.pck` 热更新，无需重新签名）

1. 在 Mac 仓库目录执行 `git pull`。
2. 在 Godot 4.8 中点击 **`Project → Export… → iOS → Export PCK/ZIP…`**，直接覆盖 `export/ios/CrownLaneClash.pck`。
3. 回到 Xcode 直接点击 **Run (▶)**，30 秒内完成真机更新！
