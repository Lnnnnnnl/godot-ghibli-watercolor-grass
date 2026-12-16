# Godot Ghibli Watercolor Grass (`godot-ghibli-watercolor-grass`)

[![License: MIT](https://img.shields.io/badge/License-MIT-2ea44f.svg)](./LICENSE)
[![Godot 4.x Mobile](https://img.shields.io/badge/Godot-4.x%20Mobile%20(Vulkan)-478cbf.svg)](https://godotengine.org/)
[![Shader Budget](https://img.shields.io/badge/Shader-%E2%89%A4%204%20KB%20(Zero%20Depth%2FFBM)-brightgreen.svg)](./skills/godot-ghibli-watercolor-grass/resources/shaders/wind_grass_wave.gdshader)
[![Agent Skill](https://img.shields.io/badge/Agent%20Skill-Antigravity%20%7C%20Claude%20%7C%20Cursor%20%7C%20Codex-8a5cf6.svg)](./skills/godot-ghibli-watercolor-grass/SKILL.md)

**English** | [**简体中文**](./README_CN.md)

> **Studio Ghibli & *Breath of the Wild* style hand-painted watercolor grass seas, wind-swept pampas reeds, and starry wildflowers for Godot 4.x `Mobile` — locked at 60 FPS on integrated graphics in just 2 Draw Calls and a single `<= 4 KB` shader.**
>
> Packaged as both a **drop-in Godot 4 resource kit** and a **cross-platform AI Agent Skill** (`SKILL.md`).

<p align="center">
  <img src="./docs/images/hero_panorama_clean.png" alt="Godot 4 Mobile Ghibli Watercolor Grass Sea Panorama" width="100%" />
</p>

---

## Before vs. After (Ground Macro Comparison)

Eliminate dark "plastic scallion" blade shading, noisy card clutter, and hard ground seams — while **cutting scene primitives by ~19.2k** and holding rock-solid **60 FPS** on `Intel(R) UHD Graphics`:

<p align="center">
  <img src="./docs/images/before_after_macro.png" alt="Before vs After: Per-Blade 3D Shading vs World-Space Watercolor Flow + Chamfered Cards" width="100%" />
</p>

- **Before (`122.7k Prims`)**: Standard 3D blade geometry & per-blade normals produce harsh dark-green plastic spikes that visually detach from the terrain underneath.
- **After (`103.5k Prims, 60 FPS / 16 DC`)**: Pure-white dry-brush chamfered cards (`8 tris` each) inherit 100% locked smooth terrain normals and world-space watercolor flow, melting roots invisibly into the hillside alongside delicate starry white blossoms.

---

## Live Cloud-Shadow & Wind Wave Flow

The terrain and grass blades share the **exact same** world-space XZ scrolling watercolor flow UV equation and cel-lighting model, so sunlit golden-lime bands and cool teal cloud shadows glide seamlessly across the entire meadow in real time:

<p align="center">
  <img src="./docs/images/grass_cloud_flow.gif" alt="Real-time animated cloud-shadow watercolor flow and wind-swept reeds in Godot 4 Mobile" width="85%" />
</p>

---

## Measured Mobile Performance Benchmarks

Tested cold-start on **Godot `4.7.2-stable`**, **`Vulkan 1.3 Forward Mobile`** renderer, **`Intel(R) UHD Graphics`** (integrated laptop GPU), `1280×720`, `2048` soft directional shadow, **`5,865` Poisson-disk grass clumps (`46,920 tris`, 1 DC)** + **`158` wind-swept reeds & starry flowers (`632 tris`, +1 DC)**, plus village buildings, boulders, and cloud trees:

| Real-Time Capture View (`1280×720`) | FPS | Total Draw Calls | Scene Primitives | Video Mem (VRAM) | Foliage Highlights Verified |
| :--- | :-: | :-: | :-: | :-: | :--- |
| **Ground Macro Close-Up** | **`60`** | **`16`** | `103,524` | `88.5 MB` | Invisible root-to-terrain fusion, 0 dark fringes, tender flower accents |
| **Cottage Foundation Edging** | **`60`** | **`12`** | `94,164` | `88.5 MB` | `0.62–0.82×` snug border grass hugging flagstones & stone walls |
| **Manor Steps & Wildflowers** | **`60`** | **`14`** | `95,560` | `87.7 MB` | Airy baby's-breath drifts framing boulders & stone steps |
| **Backlit Cloud Grove & Reeds** | **`60`** | **`14`** | `95,594` | `88.5 MB` | Wind-swept creamy-white/lavender pampas plumes under backlit trees |
| **Full Village Panorama** | **`60`** | **`14–19`** | `95.6k–99.8k` | `87.7–88.5 MB` | Continuous sunlit golden-lime & cool teal watercolor cloud waves |

**Strict Mobile Shader & Asset Footprint:**
- **Single Unified Shader (`wind_grass_wave.gdshader`)**: **`<= 4,096 B`** — drives both main meadow grass (`inherit_meadow_flow = true`) and reeds/wildflowers (`inherit_meadow_flow = false`) with **0** `DEPTH_TEXTURE`, **0** `SCREEN_TEXTURE`, and **0** procedural noise loops.
- **Total Foliage Texture Budget**: `512×512` grass cards + `512×512` seamless watercolor flow + `512×256` reeds/flowers (**`< 1 MB` VRAM** with ETC2/ASTC compression & mipmaps).
- **Zero Per-Frame CPU Scattering**: Static baked `MultiMeshInstance3D` (`2 Draw Calls` total) + `O(1)` GPU distance fade (`fade_start = 32 m`, `fade_end = 48 m`) + live `player_pos` trampling.

> *Note: The top-left `[F8]` performance HUD visible in the close-up gallery shots below is the unmodified live telemetry readout from the Godot Mobile benchmark testbed.*

---

## Real-Time Gallery & Texture Anatomy

<table>
  <tr>
    <td width="50%">
      <img src="./docs/images/hero_closeup_meadow.png" alt="Ground Macro Meadow Closeup" width="100%" /><br/>
      <sub><b>1. Ground Macro Fusion (60 FPS / 16 DC)</b> — Locked terrain normals + world watercolor sync dissolve card roots invisibly into the hill.</sub>
    </td>
    <td width="50%">
      <img src="./docs/images/hero_reeds_backlit.png" alt="Backlit Wind-Swept Reeds and Cloud Trees" width="100%" /><br/>
      <sub><b>2. Wind-Swept Pampas Reeds (60 FPS / 14 DC)</b> — Feathered creamy-white & soft-lavender plumes streaming downwind on sunlit ridges (+1 DC).</sub>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="./docs/images/hero_manor_flowers.png" alt="Manor Steps and Starry Wildflowers" width="100%" /><br/>
      <sub><b>3. Starry Wildflower Drifts (60 FPS / 14 DC)</b> — Restrained baby's-breath clusters accenting cliff boulders and garden steps.</sub>
    </td>
    <td width="50%">
      <img src="./docs/images/hero_cottage_edging.png" alt="Cottage Foundation Tender Grass Edging" width="100%" /><br/>
      <sub><b>4. Snug Foundation & Path Edging (60 FPS / 12 DC)</b> — Poisson clearance mask smoothly scales border grass (0.62–0.82×) around flagstones.</sub>
    </td>
  </tr>
</table>

### Procedural Texture Suite & Simulated Hill Preview

All three textures are generated by the bundled zero-dependency [`generate_anime_grass_textures.ps1`](./skills/godot-ghibli-watercolor-grass/scripts/generate_anime_grass_textures.ps1) script — complete with bleed-free 2×2 mipmap gutters, 64–128 pass RGB edge dilation (zero black borders), and torus-wrapped seamless watercolor dabs (`Spring`, `Autumn`, and `Snow` biomes built in!):

<p align="center">
  <img src="./docs/images/texture_anatomy_qa.png" alt="Procedural 4-Panel Texture Anatomy QA Sheet" width="90%" />
</p>

---

## How It Works (4 Core Pillars)

1. **Pure-White Dry-Brush Cards + World Watercolor Flow**: Grass cards store only subtle gouache brightness and clean airy alpha (`15.6%–17.7%` fill). All meadow color comes from a shared world-space XZ scrolling watercolor cloud map sampled identically by both the terrain and grass.
2. **100% Locked Smooth Terrain Normals**: During MultiMesh baking, smooth terrain normals are encoded into `INSTANCE_CUSTOM.rgb` and decoded directly into `NORMAL` in `fragment()`. Zero per-blade lighting flips, zero self-shadowing (`cast_shadow = OFF`), zero plastic `pow()` specular.
3. **8-Tris Chamfered V-Crossed Cards**: Two chamfered hexagons (`12 verts / 8 tris`) crossed at `70°` with `10°` top splay trim ~22% transparent pixel overdraw on mobile TBDR GPUs while staying lush from 55 m aerial camera angles.
4. **O(1) Open-World Distance Invisibility**: Distant clumps smoothly collapse to zero height between `fade_start` (`32 m`) and `fade_end` (`48 m`) directly into the matching scrolling terrain, eliminating open-world pop-in seams.

Dive deeper into every engineering pitfall and copy-paste terrain sync formula inside the skill's [`references/`](./skills/godot-ghibli-watercolor-grass/references/) folder.

---

## Installation & Quick Start

### Option A: Install as an AI Agent Skill (Recommended)

Clone this repo and copy `skills/godot-ghibli-watercolor-grass/` into your AI coding agent's skills directory:

| AI Coding Agent | Project-Local Path | Global User Path |
| :--- | :--- | :--- |
| **Antigravity** | `.agents/skills/godot-ghibli-watercolor-grass/` | `~/.gemini/config/skills/godot-ghibli-watercolor-grass/` |
| **Claude Code** | `.claude/skills/godot-ghibli-watercolor-grass/` | `~/.claude/skills/godot-ghibli-watercolor-grass/` |
| **Cursor** | `.cursor/skills/godot-ghibli-watercolor-grass/` | `~/.cursor/skills/godot-ghibli-watercolor-grass/` |
| **OpenAI Codex** | `.agents/skills/godot-ghibli-watercolor-grass/` | `~/.codex/skills/godot-ghibli-watercolor-grass/` |

**Antigravity CLI one-click plugin install:**
```bash
agy plugin install https://github.com/Lnnnnnnl/godot-ghibli-watercolor-grass
```

**Quick copy command (macOS / Linux / Git Bash):**
```bash
git clone https://github.com/Lnnnnnnl/godot-ghibli-watercolor-grass.git
mkdir -p /path/to/your-godot-project/.agents/skills
cp -r godot-ghibli-watercolor-grass/skills/godot-ghibli-watercolor-grass \
      /path/to/your-godot-project/.agents/skills/
```

**PowerShell (Windows):**
```powershell
git clone https://github.com/Lnnnnnnl/godot-ghibli-watercolor-grass.git
New-Item -ItemType Directory -Force -Path "C:\path\to\your-project\.agents\skills" | Out-Null
Copy-Item -Recurse -Force ".\godot-ghibli-watercolor-grass\skills\godot-ghibli-watercolor-grass" `
          "C:\path\to\your-project\.agents\skills\"
```

Once installed, simply prompt your agent:
> *"Build a Ghibli-style watercolor grass meadow with wind-swept reeds and wildflowers on my terrain mesh using the `godot-ghibli-watercolor-grass` skill, synced with my terrain shader and player trample."*

---

### Option B: Manual Godot 4.x Setup (5 Minutes)

1. **Copy Assets**: Copy the shader, textures, and example materials from [`skills/godot-ghibli-watercolor-grass/`](./skills/godot-ghibli-watercolor-grass/) into your Godot 4 project:
   - `resources/shaders/wind_grass_wave.gdshader` → `res://shaders/wind_grass_wave.gdshader`
   - `resources/textures/*.png` → `res://textures/`
   - `examples/*.tres` → `res://materials/` (adjust `ext_resource` paths if needed)
2. **Verify Texture Imports**: Select all 3 PNGs in Godot's **Import** dock → enable **`Compress: VRAM Compressed`**, **`Mipmaps: Generate`**, and **`Process -> Fix Alpha Border`** → click **Reimport**.
3. **Sync Terrain Shader**: Add the 6-line world-space UV projection & matching cel-lighting snippet from [`references/terrain_sync_recipe.md`](./skills/godot-ghibli-watercolor-grass/references/terrain_sync_recipe.md) to your terrain material.
4. **Bake MultiMesh Fields**: Drop [`scripts/build_grass_multimesh_template.gd`](./skills/godot-ghibli-watercolor-grass/scripts/build_grass_multimesh_template.gd) into your project, plug in your terrain height/normal/clearance callbacks, and bake (run **without `--headless`** if running from CLI):
   ```bash
   godot --path ./your_godot_project --resolution 128x72 \
     --script res://scripts/build_grass_multimesh_template.gd -- \
     --out-dir=res://meadow_baked --span=20.0 --min-dist=0.18
   ```
   Assign the baked `.res` files to two `MultiMeshInstance3D` nodes with **`Cast Shadow = Off`**.
5. **Custom Biomes (Optional)**: Generate Autumn Golden Fields or Winter Frost Meadows in one command (Windows PowerShell):
   ```powershell
   powershell -ExecutionPolicy Bypass -File skills/godot-ghibli-watercolor-grass/scripts/generate_anime_grass_textures.ps1 `
     -OutDir "./autumn_textures" -Biome autumn -QaOut "./autumn_qa.png"
   ```

---

## Repository Structure

```text
godot-ghibli-watercolor-grass/
├── .gitignore
├── .github/ISSUE_TEMPLATE/                      # Bug report & feature request templates
├── CONTRIBUTING.md                              # Contribution & shader-budget guidelines
├── LICENSE
├── plugin.json                                  # Google Antigravity plugin manifest (`agy plugin install`)
├── README.md
├── README_CN.md
├── assets/
│   └── logo.svg                                 # Plugin icon
├── docs/
│   └── images/                                  # Clean 1280x720 real-time screenshots, Before/After & looping GIF
└── skills/
    └── godot-ghibli-watercolor-grass/           # Drop-in cross-platform Agent Skill & Godot 4 resource pack
        ├── SKILL.md                             # Progressive-disclosure Skill workflow & mobile red lines
        ├── references/
        │   ├── architecture_and_pitfalls.md     # The 5 stylized grass pitfalls & 4 mobile performance budgets
        │   └── terrain_sync_recipe.md           # Pixel-locked terrain UV/lighting sync & O(1) distance fade guide
        ├── resources/
        │   ├── shaders/
        │   │   └── wind_grass_wave.gdshader     # <= 4 KB Godot 4 Mobile shader (meadow + reeds/flowers + trample)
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

## Acknowledgements

- Deep gratitude to **[SouthernShotty](https://www.youtube.com/@SouthernShotty)** for popularizing the stylized anime/Ghibli painted grass philosophy (broad painterly color flow, locked ground normals, and readable silhouette tufts over noisy per-blade shading), which directly inspired this Godot 4 Mobile real-time architecture.
- Built for the **Godot Engine 4.x** open-source community.

---

## License

Released under the [MIT License](./LICENSE). Free for personal, indie, and commercial games!
