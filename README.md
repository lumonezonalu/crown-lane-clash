# Crown Lane Clash（皇冠双线大乱斗）

> **当前分支：`android`（安卓手机版）｜ iPhone（iOS）版请切换至 `main` 分支**

一款 Supercell《皇室战争（Clash Royale）》风格的 **Android 竖屏单手实时双线卡牌对战游戏**，基于 **Godot 4.8-stable**（GDScript + `GL Compatibility`）打造，零外部美术/音频素材依赖，支持一键导出签名 APK、ADB 真机直装以及 GitHub Actions 云端自动构建下载。

---

## 核心玩法与安卓适配亮点

- **原汁原味的双线河道竞技场（`390x844` 竖屏单手体验）**
  - 左右对称双木桥、碧绿流水河道、红蓝各 1 座国王塔（King Tower）+ 2 座公主塔（Princess Tower）。
  - **推塔解锁口袋部署（Pocket Deployment）**：摧毁敌方任意一侧公主塔后，立即解锁该路河对岸的口袋下兵区，打出爽快滚雪球压制。
  - **国王塔休眠与唤醒（King Tower Activation）**：开局国王塔处于休眠态，受到任意伤害（如火球波及）或己方任一公主塔被毁后立即唤醒开炮。
- **紧凑 2 分钟对局 + 双倍圣水高潮**
  - 常规对局 `2:00`，最后 `60s` 自动触发 **`2X ELIXIR!`**（圣水恢复速率翻倍）。
  - 时间归零若皇冠数相同，自动进入 **`30s SUDDEN DEATH OVERTIME`**（先破一塔即胜）；若仍平局则启动残血塔决胜（`TIEBREAKER`）。
- **单手双模式精准操控**
  - 支持 **点选卡牌 → 点击战场部署** 与 **长按卡牌拖拽 → 松手直接释放**，实时高亮有效部署区、阵型落点与火球 `66px` 爆炸范围预览。
  - 全程配有屏幕震动、命中闪白、飘字反馈、内存合成卡通音效与 Android 触觉振动反馈（`VIBRATE` 权限已内置）。
- **原生安卓系统深度适配**
  - **系统返回键/手势导航（`NOTIFICATION_WM_GO_BACK_REQUEST`）**：对战中按返回键暂停，暂停时按返回键恢复，结算页按返回键回到主界面，主界面按返回键安全退出。
  - **前后台切换自动暂停**：切后台或失焦（`NOTIFICATION_APPLICATION_PAUSED` / `NOTIFICATION_APPLICATION_FOCUS_OUT`）自动暂停当前对局，防止切应用丢塔。
  - **沉浸式全面屏 & 挖孔屏安全区适配**：已开启 `immersive_mode` + `edge_to_edge`，并结合 `DisplayServer.get_display_safe_area()` 动态避让刘海/挖孔。
  - **全架构兼容**：内置 `arm64-v8a` + `armeabi-v7a`，`GL Compatibility` 渲染器 + `ETC2/ASTC` 纹理压缩，兼容绝大多数安卓机型。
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
├── project.godot                          # Godot 4.8-stable, 390x844 竖屏, GL Compatibility, ETC2/ASTC
├── export_presets.cfg                     # Android APK 导出预设 (com.lumonezonalu.crownlaneclash)
├── .github/workflows/build-android-apk.yml # GitHub Actions 自动构建并上传 CrownLaneClash.apk
├── scenes/
│   └── Main.tscn                          # 主场景装配
├── assets/
│   ├── fonts/DejaVuSans-Bold.ttf          # 内嵌字体（零 SystemFont，全机型 100% 不缺字）
│   ├── icons/app_icon.png                 # 应用图标 & 自适应图标前景/背景
│   └── shaders/gloss_sweep.gdshader
├── scripts/
│   ├── core/
│   │   ├── GameConfig.gd                  # 竞技场几何、6 卡数值、塔属性、部署与过桥判定
│   │   ├── SaveManager.gd                 # 本地战绩与静音持久化 (user://crown_lane_clash_save.json)
│   │   ├── SoundSynth.gd                  # 内存实时合成 16-bit PCM 卡通音效 + 12 声道池 + Haptics
│   │   ├── DeckManager.gd                 # 6 卡循环牌库与 1x/2x 圣水引擎
│   │   ├── AIOpponent.gd                  # 5 层优先级公平战术 AI
│   │   └── GameManager.gd                 # 对局状态机、安卓返回键与前后台自动暂停、触控坐标映射
│   ├── art/                               # ArtPalette / SupercellDraw / UITheme / Arena/Unit/Tower/VFX 渲染器
│   ├── entities/                          # CrownTower / Unit / Projectile
│   └── ui/
│       └── HUDController.gd               # 挖孔屏/安全区适配 HUD 与底部交互卡坞
└── tests/
    └── run_tests.gd                       # 自动化无头单元测试套件（含安卓预设与生命周期验证）
```

---

## 本地无头验证与自动化测试（Godot 4.8）

```bash
# 1. 无头资源导入校验
~/.local/bin/godot --headless --path . --import --quit

# 2. 启动冒烟测试（30 帧自动退出，检查零脚本/场景报错）
~/.local/bin/godot --headless --path . --quit-after 30

# 3. 运行全量自动化单元测试
~/.local/bin/godot --headless --path . -s res://tests/run_tests.gd
```

---

## Android 构建与真机安装指南

### 方式一：GitHub Actions 云端自动构建（推荐，零本地配置）

1. 每次推送到 `android` 分支（或在 GitHub 仓库 `Actions` 页手动点击 **`Build Android APK` → `Run workflow`**）会自动完成 QA 测试与 APK 签名打包。
2. 构建完成后，在对应的 Workflow Run 页面底部 **`Artifacts`** 中下载 **`CrownLaneClash-Android-APK`**，解压即可获得 `CrownLaneClash.apk`。
3. 将 APK 发送到安卓手机直接点击安装（允许“安装未知来源应用”），或通过电脑 `adb install` 安装。

### 方式二：Godot 4.8 本地一键导出 APK

1. 克隆并切换到 `android` 分支：
   ```bash
   git clone -b android https://github.com/lumonezonalu/crown-lane-clash.git
   cd crown-lane-clash
   ```
2. 在 **Godot 4.8-stable** 中打开 `project.godot`，确认已安装 `4.8.stable` 导出模板并在 `Editor → Editor Settings → Export → Android` 配置好 JDK、Android SDK 与 Debug Keystore。
3. 点击 **`Project → Export… → Android → Export Project…`**，一键导出到 `export/android/CrownLaneClash.apk`。
   > 或使用无头命令行直接构建：
   > ```bash
   > mkdir -p export/android
   > ~/.local/bin/godot --headless --path . --export-debug "Android" export/android/CrownLaneClash.apk
   > ```

### 通过 ADB 安装到安卓手机

1. 在安卓手机上开启 **`开发者选项 → USB 调试`**，并通过数据线连接电脑。
2. 执行以下命令直接安装（覆盖更新可加 `-r`）：
   ```bash
   adb install export/android/CrownLaneClash.apk
   # 覆盖安装更新：
   adb install -r export/android/CrownLaneClash.apk
   ```
