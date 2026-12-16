# Godot 吉卜力水彩草海技能包（`godot-ghibli-watercolor-grass`）

[![License: MIT](https://img.shields.io/badge/License-MIT-2ea44f.svg)](./LICENSE)
[![Godot 4.x Mobile](https://img.shields.io/badge/Godot-4.x%20Mobile%20(Vulkan)-478cbf.svg)](https://godotengine.org/)
[![Shader Budget](https://img.shields.io/badge/Shader-%E2%89%A4%204%20KB%20(%E9%9B%B6%E6%B7%B1%E5%BA%A6%2F%E9%9B%B6FBM)-brightgreen.svg)](./skills/godot-ghibli-watercolor-grass/resources/shaders/wind_grass_wave.gdshader)
[![Agent Skill](https://img.shields.io/badge/Agent%20Skill-Antigravity%20%7C%20Claude%20%7C%20Cursor%20%7C%20Codex-8a5cf6.svg)](./skills/godot-ghibli-watercolor-grass/SKILL.md)

[**English**](./README.md) | **简体中文**

> **专为 Godot 4.x `Mobile` 渲染器打造的《吉卜力 / 旷野之息》风格手绘水彩草海、迎风芒草穗与满天星白花方案 —— 仅需 2 个 Draw Call 与单份 `<= 4 KB` Shader，核显与移动端实测稳锁 60 FPS。**
>
> 同时提供 **Godot 4 开箱即用资产包** 与 **跨平台 AI 编程智能体标准 Skill（`SKILL.md`）**。

<p align="center">
  <img src="./docs/images/hero_panorama_clean.png" alt="Godot 4 Mobile 吉卜力水彩草海实机全景" width="100%" />
</p>

---

## 震撼对比：改造前 vs 改造后（贴地微距实拍）

彻底告别“深绿塑胶葱管”、杂乱贴片与草根硬接缝 —— 在**净削减约 19.2k 图元**的同时，核显（`Intel(R) UHD Graphics`）稳锁 **60 FPS**：

<p align="center">
  <img src="./docs/images/before_after_macro.png" alt="改造前后微距对比：逐叶3D受光 vs 世界坐标水彩流光+削角草卡" width="100%" />
</p>

- **改造前（`122.7k Prims`）**：传统 3D 细草叶 + 逐叶几何法线导致草叶阴晴剧烈撕裂，呈现生硬杂乱的塑胶尖刺，与地表完全割裂。
- **改造后（`103.5k Prims, 60 FPS / 16 DC`）**：纯白干笔水粉削角草卡（每丛仅 `8 tris`）100% 锁定平滑地形法线并继承世界坐标水彩流光，草根与山坡像素级隐形融合，辅以通透的满天星小白花点缀。

---

## 动态实拍：水彩云影流光与草浪同步吹拂

地形与草海共享**完全一致**的世界坐标 XZ 滚动水彩 UV 公式与赛璐璐光照方程，阳光金绿亮带与清透青蓝云影随风在山坡和草尖之间无缝同步游走：

<p align="center">
  <img src="./docs/images/grass_cloud_flow.gif" alt="Godot 4 Mobile 实时水彩云影流动与风浪芒草动图" width="85%" />
</p>

---

## 核显 / 移动端实测性能数据表

测试环境：**Godot `4.7.2-stable`** · **`Vulkan 1.3 Forward Mobile`** 渲染器 · **`Intel(R) UHD Graphics`** 集显 · `1280×720` · `2048` 方向光软阴影 · **`5,865` 丛泊松圆盘主草海（`46,920 tris`, 1 DC）** + **`158` 丛迎风芒草与满天星白花（`632 tris`, +1 DC）** + 完整手绘村舍、庄园、岩崖与云树林：

| 实机测试机位（`1280×720`） | 帧率 (FPS) | 全场景 Draw Calls | 场景 Primitives | 显存占用 (VRAM) | 核心视觉与性能验收点 |
| :--- | :-: | :-: | :-: | :-: | :--- |
| **贴地微距草坡** | **`60`** | **`16`** | `103,524` | `88.5 MB` | 草根隐形融地、0 黑边、0 塑胶反光、微距小白花清晰通透 |
| **村舍墙基与石板收边** | **`60`** | **`12`** | `94,164` | `88.5 MB` | `0.62–0.82×` 紧贴收边嫩草自然过渡墙脚、木桶与石板路 |
| **庄园台阶与白花群落** | **`60`** | **`14`** | `95,560` | `87.7 MB` | 克制点缀的满天星白花束与风吹芒草烘托山石台阶层次 |
| **逆光云树林与山脊芒草** | **`60`** | **`14`** | `95,594` | `88.5 MB` | 奶白/淡紫羽状芒草穗顺风轻扬，与逆光云树完美融合 |
| **全村全景视角** | **`60`** | **`14–19`** | `95.6k–99.8k` | `87.7–88.5 MB` | 阳光金绿与青翠云影带跨地形与草海连续流畅推进 |

**硬核移动端四笔账指标：**
- **单份合一精简 Shader（`wind_grass_wave.gdshader`）**：严格 **`<= 4,096 B`**，一套 Shader 通过 `inherit_meadow_flow` 开关同时驱动主草海与芒草/白花，**0** `DEPTH_TEXTURE`、**0** `SCREEN_TEXTURE`、**0** 多层 `fbm` 噪点循环。
- **超低显存纹理预算**：`512×512` 干笔草卡 + `512×512` 无缝水彩云影图 + `512×256` 芒草白花图（开启 ETC2/ASTC `VRAM Compressed` 与 Mipmaps 后全套仅占 **`< 1 MB` 显存**）。
- **零运行时 CPU 撒点开销**：静态离线烘焙 `MultiMeshInstance3D`（共 `2 Draw Calls`）+ `O(1)` 顶点远距平滑隐身（`fade_start = 32 m`, `fade_end = 48 m`）+ 角色实时 `player_pos` 踩踏交互。

> *注：下方微距实机图左上角的 `[F8]` 黑色浮窗为 Godot Mobile 基准测试演示场景自带的实时性能监测读数。*

---

## 实机画廊与程序化贴图解剖

<table>
  <tr>
    <td width="50%">
      <img src="./docs/images/hero_closeup_meadow.png" alt="贴地微距水彩草坡" width="100%" /><br/>
      <sub><b>1. 贴地微距融地（60 FPS / 16 DC）</b> — 锁定地形法线 + 世界坐标水彩同步，草根彻底消融于山坡。</sub>
    </td>
    <td width="50%">
      <img src="./docs/images/hero_reeds_backlit.png" alt="逆光云树林与迎风芒草" width="100%" /><br/>
      <sub><b>2. 山脊迎风芒草穗（60 FPS / 14 DC）</b> — 羽状奶白/淡紫芒草穗顺风舒展，仅多耗 +1 Draw Call。</sub>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="./docs/images/hero_manor_flowers.png" alt="庄园石阶与满天星白花" width="100%" /><br/>
      <sub><b>3. 满天星小白花点缀（60 FPS / 14 DC）</b> — 树冠下缘、岩脚与草坡留白处的细腻白花群落。</sub>
    </td>
    <td width="50%">
      <img src="./docs/images/hero_cottage_edging.png" alt="村舍墙基与石板嫩草收边" width="100%" /><br/>
      <sub><b>4. 石板路与屋基收边（60 FPS / 12 DC）</b> — 泊松圆盘防穿模掩码自动生成 0.62–0.82× 紧贴收边嫩草。</sub>
    </td>
  </tr>
</table>

### 零依赖一键生成程序化贴图套件

内置的 [`generate_anime_grass_textures.ps1`](./skills/godot-ghibli-watercolor-grass/scripts/generate_anime_grass_textures.ps1) 脚本无需安装任何第三方库即可直接生成全套 3 张无黑边、防 Mipmap 渗边、100% 四方连续水彩贴图，并原生内置 **`spring`（吉卜力春草）/ `autumn`（金秋麦浪）/ `snow`（冬日霜原）** 三套色板：

<p align="center">
  <img src="./docs/images/texture_anatomy_qa.png" alt="程序化四格贴图解剖与山坡合成预览" width="90%" />
</p>

---

## 核心四大技术支柱

1. **纯白干笔草卡 + 世界坐标水彩流光**：草卡贴图只记录柔和的水粉明暗笔触与透气 Alpha（实测填充率 `15.6%–17.7%`，绝无实心“海绵底”）；所有大面积色相变化由地形与草海共享的世界坐标滚动水彩云影图驱动。
2. **100% 锁定平滑地形法线**：离线烘焙 MultiMesh 时将山坡平滑法线编码进 `INSTANCE_CUSTOM.rgb`，在片元阶段直接覆盖 `NORMAL = normalize(v_tn)`；配合 `cast_shadow = OFF` 与 `0` 高光 `pow()`，彻底消灭交叉面明暗撕裂。
3. **8 三角削角 V 交叉草卡**：两张削角六边形（共 `12 顶点 / 8 三角`）呈 `70°` 交叉并带 `10°` 顶部微张，既在移动端 TBDR GPU 上白赚 ~22% 透明填充率优化，又保证 55 米高空俯视依然绒软饱满无纸片线。
4. **大地图 `O(1)` 远距无痕隐身**：顶点着色器按镜头水平距离在 `32 m .. 48 m` 区间将草卡平滑缩放归零，直接沉入同色同光照的滚动水彩地皮之中，大世界无缝过渡零弹跳接缝。

完整 5 大踩坑复盘与地形 Shader 接入代码请参阅 Skill 内置文档：[`references/architecture_and_pitfalls.md`](./skills/godot-ghibli-watercolor-grass/references/architecture_and_pitfalls.md) 与 [`references/terrain_sync_recipe.md`](./skills/godot-ghibli-watercolor-grass/references/terrain_sync_recipe.md)。

---

## 安装与快速上手

### 方式一：作为 AI 编程智能体 Skill 即插即用（推荐）

克隆本仓库并将 `skills/godot-ghibli-watercolor-grass/` 复制到对应 AI 工具的技能目录：

| AI 编程工具 | 项目级安装路径 | 全局用户安装路径 |
| :--- | :--- | :--- |
| **Antigravity** | `.agents/skills/godot-ghibli-watercolor-grass/` | `~/.gemini/config/skills/godot-ghibli-watercolor-grass/` |
| **Claude Code** | `.claude/skills/godot-ghibli-watercolor-grass/` | `~/.claude/skills/godot-ghibli-watercolor-grass/` |
| **Cursor** | `.cursor/skills/godot-ghibli-watercolor-grass/` | `~/.cursor/skills/godot-ghibli-watercolor-grass/` |
| **OpenAI Codex** | `.agents/skills/godot-ghibli-watercolor-grass/` | `~/.codex/skills/godot-ghibli-watercolor-grass/` |

**Antigravity CLI 一键插件安装：**
```bash
agy plugin install https://github.com/Lnnnnnnl/godot-ghibli-watercolor-grass
```

**Windows PowerShell 一键复制：**
```powershell
git clone https://github.com/Lnnnnnnl/godot-ghibli-watercolor-grass.git
New-Item -ItemType Directory -Force -Path "C:\path\to\your-project\.agents\skills" | Out-Null
Copy-Item -Recurse -Force ".\godot-ghibli-watercolor-grass\skills\godot-ghibli-watercolor-grass" `
          "C:\path\to\your-project\.agents\skills\"
```

**macOS / Linux / Git Bash：**
```bash
git clone https://github.com/Lnnnnnnl/godot-ghibli-watercolor-grass.git
mkdir -p /path/to/your-godot-project/.agents/skills
cp -r godot-ghibli-watercolor-grass/skills/godot-ghibli-watercolor-grass \
      /path/to/your-godot-project/.agents/skills/
```

安装完成后直接向你的 AI 助手下达指令即可：
> *“请使用 `godot-ghibli-watercolor-grass` 技能，为我的 Godot 4 地形搭建吉卜力水彩草海、迎风芒草与小白花，并与地形 Shader 和角色踩踏完成同步。”*

---

### 方式二：Godot 4.x 手动接入（5 分钟落地）

1. **拷贝核心资产**：从 [`skills/godot-ghibli-watercolor-grass/`](./skills/godot-ghibli-watercolor-grass/) 拷贝至你的 Godot 4 工程：
   - `resources/shaders/wind_grass_wave.gdshader` → `res://shaders/wind_grass_wave.gdshader`
   - `resources/textures/*.png` → `res://textures/`
   - `examples/*.tres` → `res://materials/`（按需调整 `ext_resource` 路径）
2. **核对贴图导入设置**：在 Godot 导入面板中选中全部 3 张 PNG，确认开启 **`Compress: VRAM Compressed`**、**`Mipmaps: Generate`** 以及 **`Process -> Fix Alpha Border`** 后点击 **Reimport**。
3. **同步地形 Shader**：按 [`references/terrain_sync_recipe.md`](./skills/godot-ghibli-watercolor-grass/references/terrain_sync_recipe.md) 将 6 行世界坐标流动 UV 与同步光照公式接入你的地形材质。
4. **烘焙 MultiMesh 草海与点缀**：将 [`scripts/build_grass_multimesh_template.gd`](./skills/godot-ghibli-watercolor-grass/scripts/build_grass_multimesh_template.gd) 放入工程，替换高度/法线/避让回调后执行离线烘焙（命令行烘焙时**切勿加 `--headless`**，以确保完整序列化 GPU buffer）：
   ```bash
   godot --path ./your_godot_project --resolution 128x72 \
     --script res://scripts/build_grass_multimesh_template.gd -- \
     --out-dir=res://meadow_baked --span=20.0 --min-dist=0.18
   ```
   将烘焙出的 `.res` 赋给两个 `MultiMeshInstance3D` 节点，并将两者的 **`Cast Shadow` 设为 `Off`**。
5. **一键换季调色（可选）**：使用 PowerShell 脚本快速生成秋日金草或雪原霜草贴图：
   ```powershell
   powershell -ExecutionPolicy Bypass -File skills/godot-ghibli-watercolor-grass/scripts/generate_anime_grass_textures.ps1 `
     -OutDir "./autumn_textures" -Biome autumn -QaOut "./autumn_qa.png"
   ```

---

## 仓库目录结构

```text
godot-ghibli-watercolor-grass/
├── .gitignore
├── .github/ISSUE_TEMPLATE/                      # Bug 反馈与功能建议模板
├── CONTRIBUTING.md                              # 贡献指南与移动端 Shader 预算红线
├── LICENSE
├── plugin.json                                  # Google Antigravity 插件清单（支持 agy plugin install）
├── README.md
├── README_CN.md
├── assets/
│   └── logo.svg                                 # 插件图标
├── docs/
│   └── images/                                  # 无版权风险实机高清图集、前后对比图与循环流光动图
└── skills/
    └── godot-ghibli-watercolor-grass/           # 标准跨平台 Agent Skill 与 Godot 4 即插即用资源包
        ├── SKILL.md                             # 渐进式披露技能指令、4步流水线与移动端硬红线
        ├── references/
        │   ├── architecture_and_pitfalls.md     # 5大风格化草地翻车坑复盘与移动端四笔账原理
        │   └── terrain_sync_recipe.md           # 地形像素级同步公式、踩踏接入与大地图 O(1) 远距隐身
        ├── resources/
        │   ├── shaders/
        │   │   └── wind_grass_wave.gdshader     # <= 4 KB Godot 4 Mobile 精简合一 Shader
        │   └── textures/
        │       ├── tex_anime_grass_cards.png
        │       ├── tex_meadow_watercolor_flow.png
        │       └── tex_anime_reeds_flowers.png
        ├── scripts/
        │   ├── generate_anime_grass_textures.ps1
        │   └── build_grass_multimesh_template.gd
        └── examples/
            ├── mat_anime_grass_meadow.tres
            └── mat_anime_reeds_flowers.tres
```

---

## 致谢

- 衷心感谢 **[SouthernShotty](https://www.youtube.com/@SouthernShotty)** 分享的动漫/吉卜力风格化草地美术理念（宏大水彩色块流动、锁定地面法线、透气剪影笔触而非逐叶写实受光），本套 Godot 4 Mobile 实时架构深受其启发。
- 献给开源的 **Godot Engine 4.x** 开发者社区。

---

## 开源协议

基于 [MIT License](./LICENSE) 开源发布，欢迎免费用于个人、独立及商业游戏项目！
