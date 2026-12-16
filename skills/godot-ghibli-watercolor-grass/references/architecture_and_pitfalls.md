# Architecture & The 5 Stylized Grass Pitfalls (Godot 4.x Mobile)

Why do most 3D anime/Ghibli grass attempts end up looking like noisy plastic scallions, green paper walls, or GPU-melting slideshow carpets?

This reference distills every architectural principle and real-world failure mode discovered while engineering a **60 FPS Mobile (Intel UHD / mid-range Android)** Studio Ghibli / *Breath of the Wild* watercolor meadow in Godot 4.

---

## Core Visual Philosophy: One Painted Hillside, Not 50,000 Individual Blades

In Studio Ghibli films (and SouthernShotty's stylized anime grass workflow), a grassy hillside does **not** read as thousands of individually shaded 3D objects fighting for attention. Instead, the eye perceives:

1. **Macro Watercolor Color Bands**: Broad sunlit golden-lime ribbons, vibrant emerald mid-tones, and cool teal-blue cloud shadows gliding lazily across the terrain.
2. **Seamless Ground-to-Blade Fusion**: Grass blades inherit the **exact** world-space color and smooth terrain normal of the hill beneath them, so roots dissolve invisibly into the soil while only the delicate curving silhouettes break up ridges, stepping stones, and building foundations.
3. **Restrained Poetic Accents**: A sparse secondary layer (`+1 Draw Call`) of wind-swept creamy-white pampas reeds on sunlit crests and tiny starry baby's-breath wildflowers in quiet meadow pockets gives scale and life without cluttering the field.

---

## The 5 Fatal Stylized Grass Pitfalls (and How This Architecture Eliminates Them)

### Pitfall 1: Pre-Colored, High-Contrast Grass Clump Textures → Chaotic Visual Clutter
- **Symptom**: Using AI-generated or detailed hand-painted colored grass clumps (with dark green roots, bright yellow tips, and baked internal shadows) causes every card to scream as a separate high-contrast sticker. From eye level it looks busy and muddy; from aerial views it turns into noisy green static.
- **Root Cause**: Color variation is locked to card-local UV instead of flowing coherently across world space.
- **Fix**:
  - Paint `tex_anime_grass_cards.png` as **pure white/light-gray (`208–255`) dry-brush gouache silhouettes** with clean alpha transparency.
  - Keep `brush_contrast` gentle (`~0.22`) so the card only adds subtle brushstroke texture.
  - Drive 100% of meadow color from a seamless **world-space scrolling watercolor map** (`tex_meadow_watercolor_flow.png`) sampled identically on both the terrain and every grass card (`inherit_meadow_flow = true`).

### Pitfall 2: Solid Opaque Card Bottoms → Ugly "Green Sponge Wall" & Hard Ground Seams
- **Symptom**: Filling the bottom 30–40% of a grass card texture with a solid dome of pixels makes overlapping cards look like thick cardboard bushes or flat sponge walls, and creates dark sharp intersections against flagstones or dirt paths.
- **Root Cause**: Zero negative space at the root zone kills the airy, painterly silhouette and amplifies alpha-scissor slab edges.
- **Fix**:
  - Keep each 256×256 atlas cell airy (**~15%–22% opaque pixel fill**; the bundled dry-brush atlas measures `15.6%–17.7%`) with distinct curving individual gouache blades rising all the way from the bottom edge with open gaps between roots.
  - Sink card mesh bottoms slightly below terrain (`root_sink_y = -0.03 m`) and use **snug tender border grass (`0.62×–0.82×` scale)** within `0.34 m` of flagstones, building foundations, and cliff rocks.

### Pitfall 3: Ultra-Thin 3D Geometry Blades → Aliasing, Bald Patches & Triangle Explosion
- **Symptom**: Modeling thin 3D triangle strips per blade (e.g., 15–30 tris per tuft) creates shimmering sub-pixel aliasing on mobile displays, leaves bald ground gaps when viewed from overhead (`45°–60°`), and blows past mobile primitive budgets (`>120k–250k` primitives for a tiny courtyard).
- **Root Cause**: Thin vertical geometry vanishes edge-on and costs too many vertices for low screen-area coverage.
- **Fix**:
  - Use a **strict `12 verts / 8 tris` chamfered V-crossed card mesh** (`build_chamfered_grass_cards_mesh`): two chamfered hexagons crossed at `70°` (`-35° / +35°` around `+X` so directional wind-combed tufts always stream together!) with a **`10°` outward top splay** so steep aerial views remain soft and lush with zero thin paper lines.
  - Chamfering the empty top-left and top-right quad corners (`ML/MR @ v=0.30, TL/TR @ u=0.16..0.86, v=0.02`) trims **~22% empty alpha-discard overdraw** for free on mobile tile-based GPUs.

### Pitfall 4: Per-Blade 3D Normals + Self-Shadowing + Specular `pow()` → Dark Plastic Scallion Tubes
- **Symptom**: Leaving standard mesh normals on grass cards (or enabling `cast_shadow = ON` or adding `pow()` rim/specular highlights) causes opposite sides of each crossed card to flip between bright white-green and pitch-black shadow — the infamous "plastic leek / scallion" look.
- **Root Cause**: Crossed planes face completely different directions from the sun, shattering the illusion of a continuous painted meadow.
- **Fix**:
  - **100% Lock Smooth Terrain Normals**: During MultiMesh baking, sample the smooth terrain normal at each clump's `(x, z)` and pack it into `INSTANCE_CUSTOM.rgb = terrain_normal * 0.5 + 0.5`.
  - In `wind_grass_wave.gdshader`, decode it back into view space and assign `NORMAL = normalize(v_tn);` in `fragment()`.
  - Lock `ROUGHNESS = 0.96; METALLIC = 0.0; SPECULAR = 0.0;` with **zero `pow()`** specular/rim highlights in `light()`.
  - Set `cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF` on both grass and reeds/flowers `MultiMeshInstance3D` nodes (they still *receive* directional shadows cleanly from trees, cliffs, and buildings!).

### Pitfall 5: Unsynced Grass vs. Terrain & Hard LOD Pop-In on Large Maps
- **Symptom**: When grass cards stop rendering at 35–50 m on an open world map, a glaring rectangular border appears between the 3D grass carpet and the bare ground mesh underneath.
- **Root Cause**: Terrain uses a different static grass texture or different cel-shading curve than the grass cards, and cards disappear abruptly instead of melting down into the ground.
- **Fix**:
  - Sample the **exact same** `tex_meadow_watercolor_flow.png` with the **exact same** scrolling world-space XZ UV equation and **exact same** cel-lighting parameters on both the terrain shader and `wind_grass_wave.gdshader` (see [`terrain_sync_recipe.md`](./terrain_sync_recipe.md)).
  - In `vertex()`, shrink distant cards smoothly to zero between `fade_start` (`32.0 m`) and `fade_end` (`48.0 m`) in `O(1)` GPU math (`VERTEX *= 1.0 - smoothstep(fade_start, fade_end, dist)`). Because card color and shading match the terrain pixel-for-pixel, distant grass melts invisibly into the rolling watercolor hillside!

---

## Mobile Performance Budget Framework (Godot 4.x `Mobile` Renderer)

To hold a rock-solid **60 FPS** on integrated laptops (`Intel UHD`) and mid-range Android phones, enforce these four hard budgets:

| Budget Pillar | Target Specification | Why It Matters on Mobile GPUs |
| :--- | :--- | :--- |
| **1. Renderer & Shadows** | `Mobile` (`Vulkan Forward Mobile`) + `Jolt Physics` + Directional Shadow `≤ 2048` | Avoids Forward+ clustering overhead and massive 4K/8K shadow-map bandwidth stalls. |
| **2. Shader Lean Budget** | Single unified shader **`≤ 4,096 B`**; **0** `DEPTH_TEXTURE`, **0** `SCREEN_TEXTURE`, **0** `fbm` loops | Eliminates tile-resolve stalls on TBDR mobile GPUs (Adreno/Mali) and keeps ALU register pressure minimal. |
| **3. Draw Calls & Instancing** | `1 DC` main grass (`~5,865` clumps = `46.9k` tris) + `1 DC` reeds/flowers (`~158` instances = `0.6k` tris) | Baked static `MultiMeshInstance3D` (zero per-frame scatter scripts); single shader toggles via `inherit_meadow_flow`. |
| **4. Texture VRAM & Mips** | `512×512` cards & flow map, `512×256` accents; `VRAM Compressed (ETC2/ASTC)` + `mipmaps/generate=true` + `process/fix_alpha_border=true` | Total foliage texture VRAM is **< 1 MB**; RGB dilation + `fix_alpha_border` + 14px hi-res cell gutters guarantee **zero dark fringes** and **zero atlas bleed** at all mip levels. |

---

## Critical Godot 4 Pitfalls to Watch Out For

1. **Never put `ARRAY_COLOR` on the base card `ArrayMesh`**: If a mesh surface contains vertex colors, Godot's shader `COLOR` receives the mesh's vertex color instead of `MultiMesh.set_instance_color()`, breaking atlas cell indexing (`COLOR.r`), wind phase (`COLOR.g`), and horizontal mirroring (`COLOR.b`). Keep `has_vcol = false` on both card meshes!
2. **Never bake `MultiMesh` with `--headless`**: In Godot 4.x CLI scripts, `--headless` uses the dummy rendering driver, leaving `MultiMesh.buffer` empty (`size = 0`) when saved to `.res`. Always bake inside the Godot Editor or run CLI baking with a tiny window (`--resolution 128x72`, without `--headless`), and assert `mm.buffer.size() == mm.instance_count * 20` (`12` transform floats + `4` color floats + `4` custom_data floats).
3. **Never mirror directional wind-combed cells**: In `tex_anime_grass_cards.png`, Cell 1 leans downwind (`+U`), and in `tex_anime_reeds_flowers.png`, Cell 0 reeds stream downwind (`+U`). Set `COLOR.b = 0.0` (no horizontal flip) and align their local `+X` yaw to `atan2(-wind_dir.y, wind_dir.x)` so wind strokes and plume silhouettes flow harmoniously with the wind direction!
