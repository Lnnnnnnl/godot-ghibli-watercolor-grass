class_name GhibliGrassMultiMeshBuilder
extends SceneTree
## Generic Godot 4.x Mobile Ghibli/Anime Watercolor Grass & Reeds/Flowers MultiMesh Baker.
##
## Features:
##   1. Strict 12-verts / 8-tris chamfered V-crossed grass card (70 deg cross, 10 deg top splay,
##      0.58m x 0.44m, NO ARRAY_COLOR so MultiMesh.use_colors passes atlas cell + wind phase + mirror cleanly).
##   2. Strict 6-verts / 4-tris single 2-segment gently bowed chamfered accent card (reeds & wildflowers).
##   3. Fast Bridson 2D Poisson-disk scatter with pluggable height, smooth normal, exclusion & border-edging callbacks.
##   4. Encodes smooth terrain normals into INSTANCE_CUSTOM.rgb so wind_grass_wave.gdshader locks shading to the hill.
##
## Offline CLI Usage (IMPORTANT: run WITHOUT --headless so RenderingServer serializes MultiMesh.buffer!):
##   godot --path <your_godot_project> --resolution 128x72 \
##     --script res://scripts/build_grass_multimesh_template.gd -- \
##     --out-dir=res://meadow_baked --span=20.0 --min-dist=0.18
##
## Programmatic / @tool Usage:
##   var tuft_mesh := GhibliGrassMultiMeshBuilder.build_chamfered_grass_cards_mesh(grass_mat)
##   var grass_mm := GhibliGrassMultiMeshBuilder.bake_meadow_multimesh(
##       tuft_mesh, 20.0, 0.18, Vector2(0.86, 0.51), my_height_fn, my_normal_fn, my_clearance_fn
##   )

const DEFAULT_OUT_DIR: String = "res://meadow_baked"
const DEFAULT_GRASS_MAT: String = "res://examples/mat_anime_grass_meadow.tres"
const DEFAULT_REEDS_MAT: String = "res://examples/mat_anime_reeds_flowers.tres"
const DEFAULT_WIND_DIR := Vector2(0.86, 0.51)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = _parse_str_arg(args, "--out-dir=", DEFAULT_OUT_DIR)
	var span: float = _parse_float_arg(args, "--span=", 20.0)
	var min_dist: float = _parse_float_arg(args, "--min-dist=", 0.18)
	var grass_mat_path: String = _parse_str_arg(args, "--grass-mat=", DEFAULT_GRASS_MAT)
	var reeds_mat_path: String = _parse_str_arg(args, "--reeds-mat=", DEFAULT_REEDS_MAT)

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))

	var grass_mat: Material = ResourceLoader.load(grass_mat_path) as Material if ResourceLoader.exists(grass_mat_path) else null
	var reeds_mat: Material = ResourceLoader.load(reeds_mat_path) as Material if ResourceLoader.exists(reeds_mat_path) else null

	# 1) Build 12-verts / 8-tris chamfered crossed meadow grass card mesh
	var tuft_mesh: ArrayMesh = build_chamfered_grass_cards_mesh(grass_mat)
	var tuft_path: String = out_dir.path_join("grass_chamfered_tuft.res")
	if ResourceSaver.save(tuft_mesh, tuft_path, ResourceSaver.FLAG_COMPRESS) != OK:
		push_error("Failed saving " + tuft_path)
		quit(1)
		return
	var tuft_ref: Mesh = ResourceLoader.load(tuft_path, "", ResourceLoader.CACHE_MODE_REPLACE)

	# 2) Build 6-verts / 4-tris single arched chamfered reeds & wildflowers card mesh
	var accent_mesh: ArrayMesh = build_reeds_flowers_card_mesh(reeds_mat)
	var accent_path: String = out_dir.path_join("reeds_flowers_card.res")
	if ResourceSaver.save(accent_mesh, accent_path, ResourceSaver.FLAG_COMPRESS) != OK:
		push_error("Failed saving " + accent_path)
		quit(1)
		return
	var accent_ref: Mesh = ResourceLoader.load(accent_path, "", ResourceLoader.CACHE_MODE_REPLACE)

	# 3) Bake Poisson-disk main meadow grass MultiMesh
	var height_fn: Callable = Callable(GhibliGrassMultiMeshBuilder, "default_sample_height")
	var normal_fn: Callable = Callable(GhibliGrassMultiMeshBuilder, "default_sample_normal")
	var clearance_fn: Callable = Callable(GhibliGrassMultiMeshBuilder, "default_clearance")

	var grass_mm: MultiMesh = bake_meadow_multimesh(
		tuft_ref, span, min_dist, DEFAULT_WIND_DIR, height_fn, normal_fn, clearance_fn
	)
	if grass_mm.buffer.size() != grass_mm.instance_count * 20:
		push_error("MultiMesh buffer size=%d (expected %d). Run WITHOUT --headless so GPU buffers serialize!" % [
			grass_mm.buffer.size(), grass_mm.instance_count * 20
		])
		quit(1)
		return
	var grass_mm_path: String = out_dir.path_join("meadow_grass_multimesh.res")
	if ResourceSaver.save(grass_mm, grass_mm_path, ResourceSaver.FLAG_COMPRESS) != OK:
		push_error("Failed saving " + grass_mm_path)
		quit(1)
		return

	# 4) Bake accent reeds & starry white flowers MultiMesh (example drifts)
	var half: float = span * 0.42
	var reed_clusters: Array = [
		[ half * 0.65,  half * 0.10, 1.5, 1.2, 16],
		[-half * 0.70, -half * 0.45, 1.6, 1.4, 16],
		[ half * 0.45, -half * 0.65, 1.6, 1.3, 14],
	]
	var flower_drifts: Array = [
		[ half * 0.45,  half * 0.40, 1.8, 1.4, 24],
		[-half * 0.55,  half * 0.35, 1.8, 1.4, 24],
		[ 0.0,         -half * 0.25, 1.6, 1.3, 20],
	]
	var accent_mm: MultiMesh = bake_accents_multimesh(
		accent_ref, span, DEFAULT_WIND_DIR, reed_clusters, flower_drifts, height_fn, normal_fn, clearance_fn
	)
	var accent_mm_path: String = out_dir.path_join("reeds_flowers_multimesh.res")
	if ResourceSaver.save(accent_mm, accent_mm_path, ResourceSaver.FLAG_COMPRESS) != OK:
		push_error("Failed saving " + accent_mm_path)
		quit(1)
		return

	print("[GHIBLI GRASS BAKE OK] grass=%d clumps (%d tris) | accents=%d (%d tris) | out=%s" % [
		grass_mm.instance_count, grass_mm.instance_count * 8,
		accent_mm.instance_count, accent_mm.instance_count * 4,
		out_dir,
	])
	quit(0)


## Strict 12-verts / 8-tris chamfered 2-card V-crossed anime grass tuft:
## - Two chamfered hexagons (6 verts / 4 tris each) crossed at 70 deg (-35 / +35 deg around +X)
##   so both cards' +U direction aligns along local +X (essential for Cell 1 wind-combed tufts).
## - Gentle 10 deg top outward splay keeps aerial views plush without paper-thin lines.
## - Tight corner chamfer trims ~22% transparent pixel overdraw on mobile tile-based GPUs.
## - Deliberately omits ARRAY_COLOR so MultiMesh.use_colors passes COLOR.r/g/b cleanly.
static func build_chamfered_grass_cards_mesh(
	mat: Material = null,
	card_width: float = 0.58,
	card_height: float = 0.44,
	root_sink_y: float = -0.03
) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idxs := PackedInt32Array()

	const V_MID: float = 0.30
	const V_TOP: float = 0.02
	const U_TL: float = 0.16
	const U_TR: float = 0.86
	var splay_tan: float = tan(deg_to_rad(10.0))

	# [yaw_deg, outward_sign, z_micro_offset]
	var cards: Array = [
		[-35.0, -1.0, -0.015],
		[ 35.0,  1.0,  0.015],
	]

	for c in cards:
		var ang: float = deg_to_rad(float(c[0]))
		var out_s: float = float(c[1])
		var z_off: float = float(c[2])

		var tx := Vector3(cos(ang), 0.0, -sin(ang))
		var out_n := Vector3(sin(ang), 0.0, cos(ang)) * out_s
		var center_off := Vector3(0.0, 0.0, z_off)

		var hex_uvs: Array[Vector2] = [
			Vector2(0.00, 1.00),  # 0: BL
			Vector2(1.00, 1.00),  # 1: BR
			Vector2(0.00, V_MID), # 2: ML
			Vector2(1.00, V_MID), # 3: MR
			Vector2(U_TL, V_TOP), # 4: TL
			Vector2(U_TR, V_TOP), # 5: TR
		]

		var base_i: int = verts.size()
		for uv_p: Vector2 in hex_uvs:
			var h_norm: float = 1.0 - uv_p.y
			var y_local: float = root_sink_y + h_norm * card_height
			var x_along: float = (uv_p.x - 0.5) * card_width
			var splay_off: Vector3 = out_n * (splay_tan * h_norm * card_height)
			verts.append(tx * x_along + center_off + splay_off + Vector3(0.0, y_local, 0.0))
			norms.append(Vector3.UP)
			uvs.append(uv_p)

		idxs.append(base_i + 0); idxs.append(base_i + 1); idxs.append(base_i + 3)
		idxs.append(base_i + 0); idxs.append(base_i + 3); idxs.append(base_i + 2)
		idxs.append(base_i + 2); idxs.append(base_i + 3); idxs.append(base_i + 5)
		idxs.append(base_i + 2); idxs.append(base_i + 5); idxs.append(base_i + 4)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idxs

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_name(0, "anime_grass_chamfered_cards")
	if mat != null:
		mesh.surface_set_material(0, mat)
	return mesh


## Strict 6-verts / 4-tris single 2-segment gently bowed chamfered card for wind-swept reeds & wildflowers.
## Unit dimensions (1.0m x 1.0m, y=-0.04..+0.96) so MultiMesh basis scale maps directly to meters.
static func build_reeds_flowers_card_mesh(mat: Material = null) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idxs := PackedInt32Array()

	const Y_BOT: float = -0.04
	const V_MID: float = 0.22
	const V_TOP: float = 0.02

	var hex_uvs: Array[Vector2] = [
		Vector2(0.00, 1.00),  # 0: BL
		Vector2(1.00, 1.00),  # 1: BR
		Vector2(0.00, V_MID), # 2: ML
		Vector2(1.00, V_MID), # 3: MR
		Vector2(0.14, V_TOP), # 4: TL
		Vector2(0.94, V_TOP), # 5: TR
	]

	for uv_p: Vector2 in hex_uvs:
		var h_norm: float = 1.0 - uv_p.y
		var x_pos: float = uv_p.x - 0.5
		var y_pos: float = Y_BOT + h_norm
		var z_bow: float = 0.075 * h_norm * h_norm
		verts.append(Vector3(x_pos, y_pos, z_bow))
		norms.append(Vector3.UP)
		uvs.append(uv_p)

	idxs.append(0); idxs.append(1); idxs.append(3)
	idxs.append(0); idxs.append(3); idxs.append(2)
	idxs.append(2); idxs.append(3); idxs.append(5)
	idxs.append(2); idxs.append(5); idxs.append(4)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idxs

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_name(0, "anime_reeds_flowers_card")
	if mat != null:
		mesh.surface_set_material(0, mat)
	return mesh


## Fast Bridson 2D Poisson-disk sampler on [-span/2, +span/2]^2 (uniform organic coverage, zero clumping grid).
static func poisson_disk_sample(
	span: float,
	min_dist: float,
	k_attempts: int = 24,
	rng_seed: int = 20261219
) -> Array[Vector2]:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed

	var half_span: float = span * 0.5
	var cell_sz: float = min_dist / sqrt(2.0)
	var grid_n: int = int(ceil(span / cell_sz)) + 1
	var grid := PackedInt32Array()
	grid.resize(grid_n * grid_n)
	grid.fill(-1)

	var pts: Array[Vector2] = []
	var active: Array[int] = []
	var r2: float = min_dist * min_dist

	var seeds: Array[Vector2] = [
		Vector2(-half_span * 0.65,  half_span * 0.55),
		Vector2( half_span * 0.55,  half_span * 0.55),
		Vector2(-half_span * 0.70, -half_span * 0.70),
		Vector2( half_span * 0.65, -half_span * 0.65),
		Vector2(0.0, half_span * 0.35),
	]
	for sp: Vector2 in seeds:
		var gx: int = int(floor((sp.x + half_span) / cell_sz))
		var gz: int = int(floor((sp.y + half_span) / cell_sz))
		if gx >= 0 and gx < grid_n and gz >= 0 and gz < grid_n and grid[gz * grid_n + gx] == -1:
			var idx: int = pts.size()
			pts.append(sp)
			active.append(idx)
			grid[gz * grid_n + gx] = idx

	while active.size() > 0:
		var a_i: int = rng.randi_range(0, active.size() - 1)
		var base_p: Vector2 = pts[active[a_i]]
		var found: bool = false
		for _t in range(k_attempts):
			var ang: float = rng.randf() * TAU
			var dist: float = min_dist * sqrt(rng.randf_range(1.0, 4.0))
			var cand := base_p + Vector2(cos(ang), sin(ang)) * dist
			if absf(cand.x) > half_span or absf(cand.y) > half_span:
				continue
			var cgx: int = int(floor((cand.x + half_span) / cell_sz))
			var cgz: int = int(floor((cand.y + half_span) / cell_sz))
			if cgx < 0 or cgx >= grid_n or cgz < 0 or cgz >= grid_n:
				continue
			var ok: bool = true
			for nz in range(maxi(cgz - 2, 0), mini(cgz + 2, grid_n - 1) + 1):
				for nx in range(maxi(cgx - 2, 0), mini(cgx + 2, grid_n - 1) + 1):
					var pi: int = grid[nz * grid_n + nx]
					if pi != -1 and pts[pi].distance_squared_to(cand) < r2:
						ok = false
						break
				if not ok:
					break
			if ok:
				var new_i: int = pts.size()
				pts.append(cand)
				active.append(new_i)
				grid[cgz * grid_n + cgx] = new_i
				found = true
				break
		if not found:
			active[a_i] = active[active.size() - 1]
			active.pop_back()
	return pts


## Bake Poisson-disk main meadow grass MultiMesh.
## - height_fn(x: float, z: float) -> float
## - normal_fn(x: float, z: float) -> Vector3  (smooth terrain normal; encoded into INSTANCE_CUSTOM.rgb!)
## - clearance_fn(x: float, z: float) -> float (<= 0 culls point; 0..0.34m smoothly shrinks into tender edging!)
static func bake_meadow_multimesh(
	tuft_mesh: Mesh,
	span: float,
	min_dist: float,
	wind_dir: Vector2,
	height_fn: Callable,
	normal_fn: Callable,
	clearance_fn: Callable,
	rng_seed: int = 20261219
) -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed

	var wd: Vector2 = wind_dir.normalized()
	var base_yaw: float = atan2(-wd.y, wd.x)
	var raw_pts: Array[Vector2] = poisson_disk_sample(span - 0.36, min_dist, 24, rng_seed)

	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var customs: Array[Color] = []
	var min_y: float = INF
	var max_y: float = -INF

	for wp: Vector2 in raw_pts:
		var wx: float = wp.x
		var wz: float = wp.y
		var clear_d: float = float(clearance_fn.call(wx, wz))
		if clear_d <= 0.0:
			continue

		var cell_idx: int = rng.randi_range(0, 3)
		var cell_r: float = (float(cell_idx) + 0.5) * 0.25

		var yaw: float
		var mirror_b: float
		if cell_idx == 1:
			# Cell 1 (wind-combed blades): align with wind_dir and DO NOT mirror
			var flow_deg: float = 16.0 * sin(wx * 0.35 + wz * 0.28) + rng.randf_range(-10.0, 10.0)
			yaw = base_yaw + deg_to_rad(flow_deg)
			mirror_b = 0.0
		else:
			yaw = rng.randf() * TAU
			mirror_b = 1.0 if rng.randf() >= 0.5 else 0.0

		var swell: float = 0.5 + 0.5 * (0.60 * sin(wx * 0.40 + wz * 0.34 + 0.6) + 0.40 * cos(wx * 0.26 - wz * 0.46))
		var sxz: float = lerpf(0.84, 1.24, clampf(swell * 0.55 + rng.randf() * 0.45, 0.0, 1.0))
		var sy: float = lerpf(0.78, 1.28, clampf(swell * 0.60 + rng.randf() * 0.40, 0.0, 1.0))

		# Snug tender border grass (0.62x-0.82x) hugging stones, building bases & rock edges
		if clear_d < 0.34:
			var t: float = clampf(clear_d / 0.34, 0.0, 1.0)
			var bt: float = t * t * (3.0 - 2.0 * t)
			sy = lerpf(0.62, 0.82, bt) * rng.randf_range(0.94, 1.06)
			sxz = lerpf(0.78, 0.96, bt) * rng.randf_range(0.95, 1.05)

		var wy: float = float(height_fn.call(wx, wz))
		var terr_n: Vector3 = (normal_fn.call(wx, wz) as Vector3).normalized()
		min_y = minf(min_y, wy)
		max_y = maxf(max_y, wy)

		var up_vec: Vector3 = Vector3.UP.lerp(terr_n, 0.28).normalized()
		var flow_dir := Vector3(cos(yaw), 0.0, -sin(yaw))
		var right_vec: Vector3 = (flow_dir - up_vec * flow_dir.dot(up_vec)).normalized()
		var fwd_vec: Vector3 = right_vec.cross(up_vec).normalized()
		var basis := Basis(right_vec * sxz, up_vec * sy, fwd_vec * sxz)

		transforms.append(Transform3D(basis, Vector3(wx, wy - 0.008, wz)))
		colors.append(Color(cell_r, rng.randf(), mirror_b, 1.0))
		customs.append(Color(
			clampf(terr_n.x * 0.5 + 0.5, 0.0, 1.0),
			clampf(terr_n.y * 0.5 + 0.5, 0.0, 1.0),
			clampf(terr_n.z * 0.5 + 0.5, 0.0, 1.0),
			rng.randf()
		))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = tuft_mesh
	mm.instance_count = transforms.size()
	var half: float = span * 0.5 + 1.0
	var y_lo: float = (min_y - 1.0) if transforms.size() > 0 else -2.0
	var y_hi: float = (max_y + 2.5) if transforms.size() > 0 else 2.5
	mm.custom_aabb = AABB(Vector3(-half, y_lo, -half), Vector3(half * 2.0, y_hi - y_lo, half * 2.0))
	for j: int in range(transforms.size()):
		mm.set_instance_transform(j, transforms[j])
		mm.set_instance_color(j, colors[j])
		mm.set_instance_custom_data(j, customs[j])
	return mm


## Bake wind-swept pampas reeds (Cell 0) + starry baby's-breath wildflowers (Cell 1) into a single +1 DC MultiMesh.
## Each cluster entry is [center_x, center_z, radius_x, radius_z, count].
static func bake_accents_multimesh(
	card_mesh: Mesh,
	span: float,
	wind_dir: Vector2,
	reed_clusters: Array,
	flower_drifts: Array,
	height_fn: Callable,
	normal_fn: Callable,
	clearance_fn: Callable,
	rng_seed: int = 20261220
) -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed

	var wd: Vector2 = wind_dir.normalized()
	var base_yaw: float = atan2(-wd.y, wd.x)
	var limit: float = span * 0.46

	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var customs: Array[Color] = []

	for rc in reed_clusters:
		var cx: float = float(rc[0]); var cz: float = float(rc[1])
		var rx: float = float(rc[2]); var rz: float = float(rc[3])
		var target_n: int = int(rc[4])
		var placed: int = 0; var tries: int = 0
		while placed < target_n and tries < target_n * 18:
			tries += 1
			var a: float = rng.randf() * TAU
			var rr: float = sqrt(rng.randf())
			var wx: float = clampf(cx + cos(a) * rx * rr, -limit, limit)
			var wz: float = clampf(cz + sin(a) * rz * rr, -limit, limit)
			if float(clearance_fn.call(wx, wz)) < 0.22:
				continue

			var sxz: float = rng.randf_range(0.65, 0.85)
			var sy: float = rng.randf_range(0.72, 0.98)
			var yaw: float = base_yaw + deg_to_rad(rng.randf_range(-18.0, 18.0))
			var wy: float = float(height_fn.call(wx, wz))
			var terr_n: Vector3 = (normal_fn.call(wx, wz) as Vector3).normalized()
			var up_vec: Vector3 = Vector3.UP.lerp(terr_n, 0.18).normalized()
			var flow_dir := Vector3(cos(yaw), 0.0, -sin(yaw))
			var right_vec: Vector3 = (flow_dir - up_vec * flow_dir.dot(up_vec)).normalized()
			var fwd_vec: Vector3 = right_vec.cross(up_vec).normalized()

			transforms.append(Transform3D(Basis(right_vec * sxz, up_vec * sy, fwd_vec * sxz), Vector3(wx, wy - 0.015, wz)))
			colors.append(Color(0.25, rng.randf(), 0.0, 1.0)) # Cell 0, wind-aligned unmirrored
			customs.append(Color(clampf(terr_n.x * 0.5 + 0.5, 0.0, 1.0), clampf(terr_n.y * 0.5 + 0.5, 0.0, 1.0), clampf(terr_n.z * 0.5 + 0.5, 0.0, 1.0), rng.randf()))
			placed += 1

	for fd in flower_drifts:
		var cx: float = float(fd[0]); var cz: float = float(fd[1])
		var rx: float = float(fd[2]); var rz: float = float(fd[3])
		var target_n: int = int(fd[4])
		var placed: int = 0; var tries: int = 0
		while placed < target_n and tries < target_n * 18:
			tries += 1
			var a: float = rng.randf() * TAU
			var rr: float = sqrt(rng.randf())
			var wx: float = clampf(cx + cos(a) * rx * rr, -limit, limit)
			var wz: float = clampf(cz + sin(a) * rz * rr, -limit, limit)
			if float(clearance_fn.call(wx, wz)) < 0.14:
				continue

			var sxz: float = rng.randf_range(0.45, 0.58)
			var sy: float = rng.randf_range(0.38, 0.52)
			var yaw: float = rng.randf() * TAU
			var wy: float = float(height_fn.call(wx, wz))
			var terr_n: Vector3 = (normal_fn.call(wx, wz) as Vector3).normalized()
			var up_vec: Vector3 = Vector3.UP.lerp(terr_n, 0.24).normalized()
			var flow_dir := Vector3(cos(yaw), 0.0, -sin(yaw))
			var right_vec: Vector3 = (flow_dir - up_vec * flow_dir.dot(up_vec)).normalized()
			var fwd_vec: Vector3 = right_vec.cross(up_vec).normalized()

			transforms.append(Transform3D(Basis(right_vec * sxz, up_vec * sy, fwd_vec * sxz), Vector3(wx, wy - 0.010, wz)))
			colors.append(Color(0.75, rng.randf(), 1.0 if rng.randf() >= 0.5 else 0.0, 1.0)) # Cell 1
			customs.append(Color(clampf(terr_n.x * 0.5 + 0.5, 0.0, 1.0), clampf(terr_n.y * 0.5 + 0.5, 0.0, 1.0), clampf(terr_n.z * 0.5 + 0.5, 0.0, 1.0), rng.randf()))
			placed += 1

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = card_mesh
	mm.instance_count = transforms.size()
	var half: float = span * 0.5 + 1.0
	mm.custom_aabb = AABB(Vector3(-half, -2.0, -half), Vector3(half * 2.0, 6.0, half * 2.0))
	for j: int in range(transforms.size()):
		mm.set_instance_transform(j, transforms[j])
		mm.set_instance_color(j, colors[j])
		mm.set_instance_custom_data(j, customs[j])
	return mm


# --- Built-in Sample Rolling Hill Callbacks (Replace with your Terrain3D / HeightMap / Raycast queries) ---

static func default_sample_height(x: float, z: float) -> float:
	var s: float = 0.48 * x + 0.877 * z
	var t: float = 0.877 * x - 0.48 * z
	var warp: float = 1.15 * sin(t * 0.34 + 0.40)
	var phase: float = (s + warp) * 0.68 - 0.55
	return 0.54 * sin(phase) + 0.14 * sin(phase * 2.0 + 0.55) + 0.16 * cos(t * 0.28 - 0.35) * cos(s * 0.22)


static func default_sample_normal(x: float, z: float) -> Vector3:
	const EPS: float = 0.02
	var dh_dx: float = (default_sample_height(x + EPS, z) - default_sample_height(x - EPS, z)) / (2.0 * EPS)
	var dh_dz: float = (default_sample_height(x, z + EPS) - default_sample_height(x, z - EPS)) / (2.0 * EPS)
	return Vector3(-dh_dx, 1.0, -dh_dz).normalized()


static func default_clearance(_x: float, _z: float) -> float:
	return 999.0


static func _parse_str_arg(args: PackedStringArray, prefix: String, fallback: String) -> String:
	for a: String in args:
		if a.begins_with(prefix):
			return a.substr(prefix.length()).strip_edges()
	return fallback


static func _parse_float_arg(args: PackedStringArray, prefix: String, fallback: float) -> float:
	for a: String in args:
		if a.begins_with(prefix):
			return float(a.substr(prefix.length()))
	return fallback
