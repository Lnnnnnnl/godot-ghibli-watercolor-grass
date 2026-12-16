# Terrain Synchronization & Open-World Distance Fade Recipe

The secret to making grass roots vanish seamlessly into the hillside — and making grass disappear cleanly at 48 meters without pop-in seams on large open-world maps — is **100% mathematical lockstep** between your terrain material and `wind_grass_wave.gdshader`.

---

## 1. World-Space Watercolor Cloud-Flow UV Equation (Must Match Exactly!)

Both the terrain shader and `wind_grass_wave.gdshader` must sample the exact same seamless `tex_meadow_watercolor_flow.png` using the exact same world-space XZ projection and drift velocity:

```glsl
// Shared uniforms on BOTH terrain shader and wind_grass_wave.gdshader:
uniform sampler2D meadow_flow_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 flow_uv_scale = vec2(0.052, 0.036);    // Broad ~19m x 28m watercolor bands
uniform vec2 flow_wind_dir = vec2(0.86, 0.51);      // Must match grass wind direction!
uniform float flow_scroll_speed = 0.32;             // Gentle drifting cloud-shadow speed

// In vertex():
varying vec3 v_world_pos;
varying vec3 v_world_normal;
void vertex() {
    v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// In fragment():
vec2 flow_uv = v_world_pos.xz * flow_uv_scale
             - normalize(flow_wind_dir + vec2(1e-4, 0.0)) * (TIME * flow_scroll_speed * 0.045);
vec3 meadow_albedo = texture(meadow_flow_texture, flow_uv).rgb;
ALBEDO = meadow_albedo;
ROUGHNESS = 0.96;
METALLIC = 0.0;
SPECULAR = 0.04; // Or 0.0 to match grass completely
```

> **Tip for Multi-Biome / Terrain3D / Splatmap Terrains**:
> Blend `meadow_albedo` only inside the grass weight channel of your terrain splatmap (e.g., `ALBEDO = mix(rock_or_dirt_albedo, meadow_albedo, grass_weight);`). Everywhere `grass_weight == 1.0`, the terrain and grass roots fuse invisibly!

---

## 2. Synchronized Cel-Diffuse & Hemisphere Bounce Lighting

Even with matching `ALBEDO`, grass will stand out as a bright or dark patch if the terrain uses Godot's default PBR Burley diffuse while the grass uses custom cel-shading. Copy this exact `light()` block onto your terrain's grassy surface (or match all 6 uniforms identically):

```glsl
// Shared lighting uniforms (IDENTICAL values on terrain & grass materials!):
uniform vec3 shadow_tint : source_color = vec3(0.24, 0.56, 0.48); // Luminous teal-emerald shade
uniform float shadow_strength = 0.78;
uniform float lit_intensity = 0.96;
uniform float cel_threshold = 0.12;
uniform float cel_smoothness = 0.34;
uniform float wrap_diffuse = 0.16;
uniform float bounce_strength = 0.14;

void light() {
    float nd = dot(NORMAL, LIGHT);
    vec3 irr = LIGHT_COLOR / PI;
    if (LIGHT_IS_DIRECTIONAL) {
        float sw = max(cel_smoothness, 0.001);
        float cel = smoothstep(cel_threshold - sw, cel_threshold + sw, nd);
        float fm = mix(1.0 - wrap_diffuse, 1.0, clamp(nd * 0.5 + 0.5, 0.0, 1.0));
        float lit = cel * ATTENUATION;
        float lu = clamp(dot(irr, vec3(0.299, 0.587, 0.114)), 0.0, 1.4);
        // Subtle meadow-green ground bounce + sky-blue upper hemisphere tint
        vec3 hm = mix(vec3(0.54, 0.64, 0.24), vec3(0.30, 0.54, 0.94), v_world_normal.y * 0.5 + 0.5);
        vec3 sh = mix(shadow_tint, shadow_tint * 0.54 + hm * 0.72, bounce_strength * 2.2) * (shadow_strength * lu);
        DIFFUSE_LIGHT += mix(sh, irr * (lit_intensity * fm), lit);
    } else {
        // Point/Spot lights (lanterns, campfires) stay soft & artifact-free
        DIFFUSE_LIGHT += irr * (clamp(nd, 0.0, 1.0) * ATTENUATION * lit_intensity);
    }
}
```

### Parameter Lock Table (Terrain ↔ Grass ↔ Reeds/Flowers)

| Parameter | Terrain Material | Meadow Grass (`mat_anime_grass_meadow.tres`) | Reeds & Flowers (`mat_anime_reeds_flowers.tres`) |
| :--- | :---: | :---: | :---: |
| `flow_uv_scale` / `uv_scale` | `Vector2(0.052, 0.036)` | `Vector2(0.052, 0.036)` | `Vector2(0.052, 0.036)` |
| `flow_wind_dir` / `ground_wind_dir` | `Vector2(0.86, 0.51)` | `Vector2(0.86, 0.51)` | `Vector2(0.86, 0.51)` |
| `flow_scroll_speed` / `ground_wind_speed` | `0.32` | `0.32` | `0.32` |
| `shadow_tint` | `Color(0.24, 0.56, 0.48)` | `Color(0.24, 0.56, 0.48)` | `Color(0.24, 0.56, 0.48)` |
| `shadow_strength` | `0.78` | `0.78` | `0.78` |
| `lit_intensity` | `0.96` | `0.96` | `0.96` |
| `cel_threshold` / `cel_smoothness` | `0.12` / `0.34` | `0.12` / `0.34` | `0.12` / `0.34` |
| `wrap_diffuse` / `bounce_strength` | `0.16` / `0.14` | `0.16` / `0.14` | `0.16` / `0.14` |

---

## 3. O(1) Open-World Distance Invisibility & Chunk Streaming

In `wind_grass_wave.gdshader`, every instance evaluates its horizontal distance to the active camera in `vertex()`:

```glsl
float d = length(MODEL_MATRIX[3].xz - INV_VIEW_MATRIX[3].xz);
float ds = 1.0 - smoothstep(fade_start, fade_end, d);
VERTEX *= ds;
```

- **Between `0 m .. fade_start` (`32 m`)**: Full plush height (`ds = 1.0`), full wind sway and trample response.
- **Between `fade_start .. fade_end` (`32 m .. 48 m`)**: Grass clumps shrink smoothly down into the ground (`ds -> 0.0`). Because their albedo and locked terrain normal match the hillside beneath them, the transition is virtually invisible!
- **Beyond `fade_end` (`> 48 m`)**: Degenerate zero-area triangles are instantly discarded by the GPU rasterizer with **zero fragment overdraw**.
- **Scaling to Large Open Maps (`256 m × 256 m` to `2 km × 2 km`)**:
  1. Partition your terrain grass into **`32 m × 32 m` or `48 m × 48 m` `MultiMeshInstance3D` chunks**.
  2. Set `visibility_range_end = fade_end + chunk_half_diagonal` (e.g., `~72 m`) on each chunk's `GeometryInstance3D` so Godot frustum- and distance-culls entire far chunks on the CPU (**0 Draw Calls** for far chunks!).
  3. Because the far terrain still scrolls `tex_meadow_watercolor_flow.png` across the entire map, distant hills keep animated Ghibli cloud shadows rolling to the horizon for almost zero cost!

---

## 4. Wiring Live Player Trample (Zero Per-Frame Garbage)

Update `player_pos` on both the main meadow and reeds/flowers `ShaderMaterial` only when the player moves by more than `2 mm`:

```gdscript
extends Node3D

@export var player_node: Node3D
@export var grass_fields: Array[MultiMeshInstance3D] = []

var _last_trample_pos := Vector3(0.0, -999.0, 0.0)

func _process(_delta: float) -> void:
	if player_node == null:
		return
	var target: Vector3 = player_node.global_position
	if target.distance_squared_to(_last_trample_pos) <= 0.000004:
		return
	_last_trample_pos = target
	for field: MultiMeshInstance3D in grass_fields:
		if field == null:
			continue
		var mat := field.material_override as ShaderMaterial
		if mat == null and field.multimesh != null and field.multimesh.mesh != null and field.multimesh.mesh.get_surface_count() > 0:
			mat = field.multimesh.mesh.surface_get_material(0) as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("player_pos", target)
```

For multiplayer games, resolve the local player via your player registry (never hardcode `get_first_node_in_group("player")`) or pass an array of nearby character positions if multi-actor trampling is required.
