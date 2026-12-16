---
name: godot-ghibli-watercolor-grass
description: >-
  Builds Studio Ghibli and Breath of the Wild style hand-painted watercolor grass seas,
  wind-swept reeds, and starry wildflower accents in Godot 4.x Mobile using world-space
  cloud-shadow flow, 100% locked terrain normals, chamfered MultiMesh cards, and a sub-4KB
  mobile shader. Use when the user asks to create stylized anime grass, painterly meadows,
  mobile-optimized foliage shaders, terrain-blended grass fields, or fix plastic/noisy 3D
  grass in Godot 4.
---

# Godot 4.x Mobile Ghibli Watercolor Grass Sea

A production-tested workflow for rendering lush, painterly, wind-swept anime meadows at a rock-solid **60 FPS** on Godot 4.x `Mobile` (`Vulkan Forward Mobile`) — including integrated GPUs and mid-range phones — in just **2 Draw Calls** (`1 DC` main meadow + `1 DC` reeds & wildflowers) and a single **`<= 4 KB`** shader.

---

## 1. When to Activate

Use this skill when the user wants to:
- Build Studio Ghibli / *Breath of the Wild* / anime-style painterly grass hills in Godot 4.x.
- Eliminate "plastic scallion blades", dark alpha fringes, high-contrast noisy clumps, or harsh grass-to-terrain seams.
- Sync animated cloud shadows across both terrain and grass blades with O(1) distance fade for open-world maps.
- Add wind-swept pampas reeds, starry white meadow flowers, and real-time player grass trampling within strict mobile draw-call, shader-size, and VRAM budgets.

---

## 2. Core 4-Step Implementation Pipeline

### Step 1: Prepare or Generate the 3-Texture Suite
Use the ready-made textures in [`resources/textures/`](./resources/textures/) or regenerate custom biomes (`spring`, `autumn`, `snow`, or custom RGB palettes) via [`scripts/generate_anime_grass_textures.ps1`](./scripts/generate_anime_grass_textures.ps1):

```powershell
powershell -ExecutionPolicy Bypass -File scripts/generate_anime_grass_textures.ps1 -OutDir "./textures" -Biome spring
```

Required Godot import settings for **all three PNGs**:
- `compress/mode = 2` (**VRAM Compressed** — ETC2/ASTC on mobile)
- `mipmaps/generate = true`
- `process/fix_alpha_border = true` (mandatory on `tex_anime_grass_cards.png` and `tex_anime_reeds_flowers.png` to prevent dark fringes!)

### Step 2: Wire the Unified `<= 4 KB` Shader & Sync the Terrain
1. Copy [`resources/shaders/wind_grass_wave.gdshader`](./resources/shaders/wind_grass_wave.gdshader) into the Godot project.
2. Create two `ShaderMaterial` instances (see ready-made templates in [`examples/mat_anime_grass_meadow.tres`](./examples/mat_anime_grass_meadow.tres) and [`examples/mat_anime_reeds_flowers.tres`](./examples/mat_anime_reeds_flowers.tres)):
   - **Main Meadow**: `inherit_meadow_flow = true`, `atlas_grid = Vector2(2, 2)`, `card_texture = tex_anime_grass_cards.png`, `meadow_flow_texture = tex_meadow_watercolor_flow.png`.
   - **Reeds & Wildflowers**: `inherit_meadow_flow = false`, `atlas_grid = Vector2(2, 1)`, `card_texture = tex_anime_reeds_flowers.png`, `meadow_flow_texture = tex_meadow_watercolor_flow.png`.
3. Lock the terrain shader to the **exact same** world-space XZ scrolling UV formula and cel-diffuse lighting parameters documented in [`references/terrain_sync_recipe.md`](./references/terrain_sync_recipe.md).

### Step 3: Bake Chamfered `MultiMeshInstance3D` Grass & Accents
Use [`scripts/build_grass_multimesh_template.gd`](./scripts/build_grass_multimesh_template.gd) (either via CLI or by calling its static builders from an editor `@tool` script) to:
1. Generate the **`12 verts / 8 tris`** chamfered V-crossed grass card (`70°` cross, `10°` top splay, **no `ARRAY_COLOR`**) and **`6 verts / 4 tris`** bowed accent card (**no `ARRAY_COLOR`**).
2. Scatter clumps via Bridson 2D Poisson-disk sampling with snug **`0.62×–0.82×`** tender border grass around paths, rocks, and building foundations.
3. Write per-instance metadata:
   - `COLOR = Color(atlas_cell_r, random_wind_phase, mirror_flag, 1.0)` (keep directional Cell 1 grass and Cell 0 reeds **unmirrored** with `mirror_flag = 0.0` aligned to `flow_wind_dir`!).
   - `INSTANCE_CUSTOM = Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, rand)` where `n` is the **smooth terrain normal**.
4. Assign both `.res` `MultiMesh` resources to `MultiMeshInstance3D` nodes with **`cast_shadow = SHADOW_CASTING_SETTING_OFF`**.

> **Critical Baking Note**: When running CLI baking, **do NOT pass `--headless`** (use `--resolution 128x72` instead) so `RenderingServer` serializes the full `MultiMesh.buffer` (`N * 20` floats).

### Step 4: Connect Player Trample & Scale for Large Maps
- Update `player_pos` on both materials using the epsilon-guarded snippet in [`references/terrain_sync_recipe.md`](./references/terrain_sync_recipe.md).
- For large open worlds (`> 64 m`), partition grass into `32–48 m` `MultiMeshInstance3D` chunks with `visibility_range_end = fade_end + chunk_half_diagonal` so distant cards collapse via `fade_start/fade_end` (`32–48 m`) and cull cleanly.

---

## 3. Absolute Non-Negotiable Red Lines

Read [`references/architecture_and_pitfalls.md`](./references/architecture_and_pitfalls.md) for the full technical rationale. **Never violate any of these rules:**

1. **NO Per-Blade Geometry Normals or Specular `pow()`**: Always lock `NORMAL = normalize(v_tn)` from `INSTANCE_CUSTOM.rgb`, enforce `ROUGHNESS = 0.96, METALLIC = 0.0, SPECULAR = 0.0`, and set `cast_shadow = OFF` on grass `MultiMeshInstance3D` nodes.
2. **NO Solid Opaque Card Bottoms ("Sponge Walls")**: Keep grass card atlas fill airy (`~15%–22%`, bundled cards measure `15.6%–17.7%`) with distinct curving root gaps and sink bases `-0.03 m` into the ground.
3. **NO `DEPTH_TEXTURE`, `SCREEN_TEXTURE`, or Procedural `fbm` Loops**: Mobile TBDR GPUs stall on depth/screen resolves and multi-octave procedural noise. All painterly variation comes from the 2D seamless watercolor map.
4. **Strict `<= 4,096 B` Shader Ceiling**: Keep `wind_grass_wave.gdshader` lean (`<= 4 KB`), single-pass, and unified across main meadow grass and reed/wildflower accents.
5. **NO `ARRAY_COLOR` on Card Meshes**: Vertex colors on the base `ArrayMesh` override `MultiMesh.use_colors` and corrupt atlas selection, wind phase, and mirroring.

---

## 4. Verification & Sign-Off Checklist

Before declaring a meadow implementation complete, verify every item:

- [ ] **Shader Budget**: `wind_grass_wave.gdshader` is `<= 4,096 B` with `0` occurrences of `DEPTH_TEXTURE`, `SCREEN_TEXTURE`, or `fbm`.
- [ ] **Texture Import Hygiene**: All 3 textures use `VRAM Compressed`, Mipmaps ON, and `process/fix_alpha_border = true` (zero black edges at macro close-up).
- [ ] **Macro Root Fusion**: At 1.5–2 m ground close-up, grass roots melt invisibly into the terrain with zero dark plastic cards, zero harsh seams, and tidy tender border grass around stones/foundations.
- [ ] **Aerial & Backlit Continuity**: From steep overhead (`50 m+`) and backlit shadow angles, cloud shadows flow continuously across terrain + grass with no bald patches or tile seams.
- [ ] **Live Motion & Trample**: Grass waves, white reed plumes, and terrain watercolor cloud bands scroll synchronously in `flow_wind_dir`; moving the character parts nearby grass cleanly.
- [ ] **Mobile Telemetry**: Main grass sea = `1 DC`, reeds/flowers = `+1 DC`, `MultiMesh.buffer.size() == instance_count * 20`, steady `60 FPS` on target mobile / integrated GPU hardware.

---

## 5. Bundled Skill Resources

- **Deep Architecture & 5 Pitfalls**: [`references/architecture_and_pitfalls.md`](./references/architecture_and_pitfalls.md)
- **Terrain Sync & Distance Fade Recipe**: [`references/terrain_sync_recipe.md`](./references/terrain_sync_recipe.md)
- **Production Mobile Shader (`<= 4 KB`)**: [`resources/shaders/wind_grass_wave.gdshader`](./resources/shaders/wind_grass_wave.gdshader)
- **Ready-to-Import Textures**:
  - [`resources/textures/tex_anime_grass_cards.png`](./resources/textures/tex_anime_grass_cards.png)
  - [`resources/textures/tex_meadow_watercolor_flow.png`](./resources/textures/tex_meadow_watercolor_flow.png)
  - [`resources/textures/tex_anime_reeds_flowers.png`](./resources/textures/tex_anime_reeds_flowers.png)
- **Automation & Baker Scripts**:
  - [`scripts/generate_anime_grass_textures.ps1`](./scripts/generate_anime_grass_textures.ps1)
  - [`scripts/build_grass_multimesh_template.gd`](./scripts/build_grass_multimesh_template.gd)
- **Material Presets**:
  - [`examples/mat_anime_grass_meadow.tres`](./examples/mat_anime_grass_meadow.tres)
  - [`examples/mat_anime_reeds_flowers.tres`](./examples/mat_anime_reeds_flowers.tres)
