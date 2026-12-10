extends Node3D


const L = preload("res://scripts/lib.gd")
const Props = preload("res://scripts/props.gd")
const Chicken = preload("res://scripts/chicken.gd")
const Cow = preload("res://scripts/cow.gd")
const Sheep = preload("res://scripts/sheep.gd")
const Pig = preload("res://scripts/pig.gd")
const Goose = preload("res://scripts/goose.gd")
const Scarecrow = preload("res://scripts/scarecrow.gd")
const Ufo = preload("res://scripts/ufo.gd")

const S: = 2.0
const R: = 4

var tiles: = {}
var used: = {}
var props: Array = []
var cam: Camera3D
var cam_attr: CameraAttributesPractical
var yaw: = 0.35
var pitch: = 0.56
var dist: = 46.0
var target: = Vector3(0, 1.2, 0)
var dragging: = false
var idle_t: = 99.0
var ufo: Node3D
var rng: = RandomNumberGenerator.new()
var shots: Array = []
var frame: = 0


func P(q: int, r: int) -> Vector3:
	return Vector3(S * sqrt(3.0) * (q + r * 0.5), 0, S * 1.5 * r)


func _ready() -> void :
	rng.seed = 2024
	_setup_env()
	_define_tiles()
	_build_terrain()
	_populate()
	_setup_ui()
	_pop_in()
	_parse_shots()



func _setup_env() -> void :
	var sky_mat: = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.5, 0.95)
	sky_mat.sky_horizon_color = Color(0.72, 0.9, 1.0)
	sky_mat.ground_horizon_color = Color(0.72, 0.9, 1.0)
	sky_mat.ground_bottom_color = Color(0.45, 0.72, 0.98)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_curve = 0.06
	sky_mat.sun_angle_max = 12.0
	var sky: = Sky.new()
	sky.sky_material = sky_mat
	var env: = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.95)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.06
	var we: = WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun: = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -38, 0)
	sun.light_color = Color(1.0, 0.95, 0.84)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 110.0
	sun.shadow_bias = 0.04
	add_child(sun)

	cam = Camera3D.new()
	cam.fov = 28.0
	cam.near = 1.0
	cam.far = 400.0
	cam_attr = CameraAttributesPractical.new()
	cam_attr.dof_blur_far_enabled = true
	cam_attr.dof_blur_near_enabled = true
	cam_attr.dof_blur_amount = 0.06
	cam.attributes = cam_attr
	add_child(cam)
	_update_cam()


func _update_cam() -> void :
	var dir: = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	cam.position = target + dir * dist
	cam.look_at(target, Vector3.UP)

	cam_attr.dof_blur_far_distance = dist + 10.0
	cam_attr.dof_blur_far_transition = 30.0
	cam_attr.dof_blur_near_distance = max(1.0, dist - 14.0)
	cam_attr.dof_blur_near_transition = 8.0



func _define_tiles() -> void :
	for q in range( - R, R + 1):
		for r in range( - R, R + 1):
			if abs(q + r) <= R:
				tiles[Vector2i(q, r)] = "grass"
	for h in [[0, 0], [1, 0], [0, 1], [-1, 1], [-1, 0], [0, -1], [1, -1]]:
		tiles[Vector2i(h[0], h[1])] = "path"
	for h in [[2, -1], [3, -1], [3, -2], [2, -2], [2, 0], [3, 0], [2, 1], [1, 2]]:
		tiles[Vector2i(h[0], h[1])] = "soil"
	for h in [[-2, 2], [-3, 2], [-3, 3], [-2, 3]]:
		tiles[Vector2i(h[0], h[1])] = "water"
	tiles[Vector2i(-1, 2)] = "mud"


func _hex_dist(h: Vector2i) -> int:
	return int(max(abs(h.x), max(abs(h.y), abs(h.x + h.y))))


func _build_terrain() -> void :
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wst: = SurfaceTool.new()
	wst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var greens: = [Color(0.45, 0.78, 0.26), Color(0.38, 0.72, 0.24), Color(0.52, 0.82, 0.28)]
	for h: Vector2i in tiles:
		var kind: String = tiles[h]
		var c: = P(h.x, h.y)
		var top: = 0.0
		var col: Color = greens[posmod(h.x - h.y, 3)]
		var code: = 0.0
		match kind:
			"path":
				col = Color(0.98, 0.88, 0.62);code = 2.0
			"soil":
				col = Color(0.56, 0.36, 0.22);code = 1.0
			"water":
				col = Color(0.8, 0.74, 0.5);code = 2.0;top = -0.55
			"mud":
				col = Color(0.42, 0.27, 0.17);code = 2.0;top = -0.12
		var depth: float = 2.2 + (R - _hex_dist(h)) * 1.5 + rng.randf() * 1.6
		var jit: = Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
		var a: Array = []; var b: Array = []; var cc: Array = []; var dd: Array = []
		for i in 6:
			var ang: = deg_to_rad(60.0 * i + 30.0)
			var dir: = Vector3(cos(ang), 0, sin(ang))
			a.append(c + dir * S * 0.9 + Vector3(0, top, 0))
			b.append(c + dir * S * 0.975 + Vector3(0, top - 0.11, 0))
			cc.append(c + dir * S * 0.975 + Vector3(0, -1.5, 0))
			dd.append(c + jit + dir * S * 0.45 + Vector3(0, - depth, 0))
		st.set_color(col)
		var ctop: = c + Vector3(0, top, 0)
		var tip: = c + jit + Vector3(0, - depth - 1.0, 0)
		for i in 6:
			var j: = (i + 1) % 6
			var out: Vector3 = (a[i] + a[j]) * 0.5 - ctop
			st.set_uv(Vector2(1, code))
			L._tri(st, ctop, a[i], a[j], Vector3.UP)
			L._tri(st, a[i], b[i], b[j], out + Vector3.UP)
			L._tri(st, a[i], b[j], a[j], out + Vector3.UP)
			st.set_uv(Vector2(0, 0))
			L._tri(st, b[i], cc[i], cc[j], out)
			L._tri(st, b[i], cc[j], b[j], out)
			L._tri(st, cc[i], dd[i], dd[j], out)
			L._tri(st, cc[i], dd[j], cc[j], out)
			L._tri(st, dd[i], tip, dd[j], out)
		if kind == "water":
			for i in 6:
				var a0: = deg_to_rad(60.0 * i + 30.0)
				var a1: = deg_to_rad(60.0 * (i + 1) + 30.0)
				var wy: = Vector3(0, -0.2, 0)
				L._tri(wst, c + wy, c + wy + Vector3(cos(a0), 0, sin(a0)) * S * 1.0, c + wy + Vector3(cos(a1), 0, sin(a1)) * S * 1.0, Vector3.UP)
	st.generate_normals()
	var tm: = ShaderMaterial.new()
	tm.shader = load("res://shaders/terrain.gdshader")
	tm.set_shader_parameter("noise_tex", L.noise_tex())
	var terrain: = MeshInstance3D.new()
	terrain.mesh = st.commit()
	terrain.material_override = tm
	add_child(terrain)
	wst.generate_normals()
	var wm: = ShaderMaterial.new()
	wm.shader = load("res://shaders/water.gdshader")
	var water: = MeshInstance3D.new()
	water.mesh = wst.commit()
	water.material_override = wm
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)



func put(n: Node3D, pos: Vector3, yaw_deg: = 0.0, s: = 1.0) -> Node3D:
	n.position = pos
	n.rotation_degrees.y += yaw_deg
	n.scale *= s
	add_child(n)
	props.append(n)
	return n


func use(q: int, r: int) -> Vector3:
	used[Vector2i(q, r)] = true
	return P(q, r)


func ring_pts(c: Vector3, n: int, rad: float, jitter: = 0.25) -> Array:
	var out: = [c]
	for i in n:
		var a: = TAU * i / n + rng.randf() * 0.3
		out.append(c + Vector3(cos(a) * rad + rng.randf_range( - jitter, jitter), 0, sin(a) * rad + rng.randf_range( - jitter, jitter)))
	return out


func _populate() -> void :

	put(Props.palace(), use(0, 0))
	var emperor: = Chicken.new()
	emperor.emperor = true
	put(emperor, P(0, 0) + Vector3(0, 1.68, 0.98))
	put(Props.barn(), use(0, -3) + Vector3(0.2, 0, 0.2), 18.0)
	put(Props.silo(), use(1, -3) + Vector3(-0.5, 0, -0.2))
	put(Props.windmill(), use(3, -3) + Vector3(-0.2, 0, 0.3), -22.0)
	put(Props.well(), use(1, 3), 20.0)
	put(Props.haystack(1.0), use(0, 3) + Vector3(-0.5, 0, 0.2))
	put(Props.haystack(0.7), P(0, 3) + Vector3(0.7, 0, -0.5))
	put(Props.haystack(0.8), P(-1, -2) + Vector3(1.0, 0, -1.0))
	put(Props.sign_post("ZONA DE\nABDUÇÃO"), P(-2, 1) + Vector3(1.1, 0, 1.2), 15.0)
	put(Props.sign_post("PROIBIDO\nRAPOSAS"), P(1, 1) + Vector3(0.4, 0, 1.3), -12.0)


	for i in 6:
		var g: = Goose.new()
		g.idx = i
		g.leader = i == 0
		g.clumsy = i == 5
		g.center = P(0, 0)
		g.radius = 3.55
		put(g, Vector3.ZERO)


	var wheat_x: Array = []
	for h in [[2, -1], [3, -1], [3, -2]]:
		var c: = use(h[0], h[1])
		for i in 150:
			var a: = rng.randf() * TAU
			var rr: = sqrt(rng.randf()) * 1.55
			if h == [3, -1] and rr < 0.45:
				continue
			var sc: = rng.randf_range(0.8, 1.25)
			wheat_x.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.3, sc, 1.3)), c + Vector3(cos(a) * rr, 0, sin(a) * rr)))
	var wheat: = L.multimesh(self, Props.wheat_mesh(), L.mat(Color(1.0, 0.82, 0.25), {"wind": 0.09, "rim": 0.5, "grad": 0.0, "p": L.P_MOTTLE, "c2": Color(0.9, 0.62, 0.12), "s": 6.0}), wheat_x)
	wheat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	props.append(wheat)
	var sc_crow: = Scarecrow.new()
	put(sc_crow, P(3, -1), -60.0)

	var ph: = 0.0
	for p in ring_pts(use(2, -2), 6, 1.05, 0.1):
		put(Props.sunflower(ph), p, rng.randf_range(-25, 25) + 20.0, rng.randf_range(0.9, 1.2))
		ph += 0.5
	for h in [[2, 0], [3, 0]]:
		var pts: = ring_pts(use(h[0], h[1]), 5, 1.0)
		for i in pts.size():
			var big: = 2.1 if (i == 0 and h == [2, 0]) else rng.randf_range(0.7, 1.15)
			put(Props.pumpkin(big, rng.randf() * 6.0), pts[i], rng.randf() * 360.0)
	var carrot_x: Array = []
	var c0: = use(2, 1)
	for row in range(-3, 4):
		for k in range(-3, 4):
			var p: = Vector3(row * 0.42, 0, k * 0.42)
			if p.length() < 1.45:
				carrot_x.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.2)), c0 + p))
	props.append(L.multimesh(self, Props.carrot_top_mesh(), L.mat(Color(0.3, 0.72, 0.25), {"wind": 0.12, "rim": 0.5}), carrot_x))
	props.append(L.multimesh(self, L.sph(0.07, 8), L.mat(Color(1.0, 0.5, 0.1), {"gloss": 0.3}), carrot_x))
	for p in ring_pts(use(1, 2), 6, 1.0, 0.1):
		put(Props.cabbage(rng.randf_range(1.1, 1.5)), p, rng.randf() * 360.0)


	for i in 5:
		var ch: = Chicken.new()
		ch.home = P(0, 2) + Vector3(0.6, 0, 0.3)
		ch.home_r = 2.3
		put(ch, ch.home + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5)), rng.randf() * 360.0, rng.randf_range(0.85, 1.05))
	used[Vector2i(0, 2)] = true
	var cows: Array = []
	for i in 3:
		var cw: = Cow.new()
		cw.home = (P(-2, 0) + P(-3, 1)) * 0.5
		cw.home_r = 3.0
		put(cw, cw.home + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2)), rng.randf() * 360.0)
		cows.append(cw)
	for h in [[-2, 0], [-3, 0], [-3, 1], [-2, 1]]:
		used[Vector2i(h[0], h[1])] = true
	for i in 3:
		var sh: = Sheep.new()
		sh.home = (P(-1, -2) + P(-2, -1)) * 0.5
		sh.home_r = 2.6
		put(sh, sh.home + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2)), rng.randf() * 360.0, rng.randf_range(0.85, 1.1))
	used[Vector2i(-1, -2)] = true
	used[Vector2i(-2, -1)] = true
	var mud: = use(-1, 2)
	var mudm: = L.part(self, L.lathe([Vector2(1.5, -0.1), Vector2(1.35, -0.02), Vector2(0.0, 0.0)], 20), L.mat(Color(0.36, 0.22, 0.13), {"gloss": 0.9, "p": L.P_MOTTLE, "c2": Color(0.28, 0.16, 0.1), "s": 2.0}), mud)
	props.append(mudm)
	var pig: = Pig.new()
	put(pig, mud + Vector3(0, -0.05, 0), 30.0)
	ufo = Ufo.new()
	ufo.cows = cows
	add_child(ufo)


	var fence_root: = Node3D.new()
	add_child(fence_root)
	var fp: = [Vector3(-9.3, 0, -1.9), Vector3(-11.9, 0, -1.3), Vector3(-11.5, 0, 1.6), Vector3(-10.1, 0, 4.1), Vector3(-7.2, 0, 4.4)]
	for i in fp.size() - 1:
		Props.fence(fence_root, fp[i], fp[i + 1])
	props.append(fence_root)


	for h in [[-2, 2], [-3, 2], [-3, 3], [-2, 3]]:
		used[Vector2i(h[0], h[1])] = true
		for i in 2:
			var lp: = P(h[0], h[1]) + Vector3(rng.randf_range(-1.0, 1.0), -0.17, rng.randf_range(-1.0, 1.0))
			var lily: = Props.anim(self, lp, "bob", 1.6, 0.02, rng.randf() * 6.0)
			L.part(lily, L.cyl(0.32, 0.3, 0.04, 12), L.mat(Color(0.3, 0.7, 0.3), {"gloss": 0.5}))
			if i == 0:
				L.part(lily, L.sph(0.1, 8), L.mat(Color(1.0, 0.6, 0.8), {"rim": 0.7}), Vector3(0.05, 0.08, 0), Vector3.ZERO, Vector3(1, 0.8, 1))
			props.append(lily)


	var tuft_x: Array = []
	var flower_x: = [[], [], []]
	var seed_i: = 0
	for h: Vector2i in tiles:
		if tiles[h] != "grass":
			continue
		var c: = P(h.x, h.y)
		seed_i += 1
		if not used.has(h):
			var roll: = rng.randf()
			var front: = h.y >= 2
			if _hex_dist(h) >= 3 and roll < (0.35 if front else 0.8):
				var n: = 1 + rng.randi() % 2
				for i in n:
					put(Props.tree(0 if rng.randf() < 0.6 else 1, seed_i * 3 + i), c + Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-0.9, 0.9)))
			elif roll < 0.9:
				put(Props.rock(seed_i), c + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8)), 0.0, rng.randf_range(0.6, 1.1))
		for i in 16:
			var a: = rng.randf() * TAU
			var rr: = sqrt(rng.randf()) * 1.6
			var p: = c + Vector3(cos(a) * rr, 0, sin(a) * rr)
			tuft_x.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, rng.randf_range(0.6, 1.5), 1)), p))
			if i < 4:
				flower_x[rng.randi() % 3].append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.7, 1.3)), p + Vector3(0.15, 0.1, 0.1)))
	var tuft: = L.multimesh(self, Props.carrot_top_mesh(), L.mat(Color(0.36, 0.7, 0.24), {"wind": 0.1, "grad": 0.0}), tuft_x)
	tuft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fcols: = [Color(1, 1, 1), Color(1.0, 0.85, 0.2), Color(1.0, 0.5, 0.7)]
	for i in 3:
		L.multimesh(self, L.sph(0.07, 6), L.mat(fcols[i], {"emit": 0.25, "rim": 0.5}), flower_x[i]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


	for i in 14:
		var a: = TAU * i / 14.0 + rng.randf() * 0.4
		var rad: = rng.randf_range(22.0, 36.0)
		var cl: = Props.cloud(i)
		cl.position = Vector3(cos(a) * rad, rng.randf_range(-9.0, 6.0), sin(a) * rad)
		cl.scale = Vector3.ONE * rng.randf_range(1.0, 2.2)
		add_child(cl)


func _pop_in() -> void :

	for n: Node3D in props:
		var fs: = n.scale
		var delay: = 0.3 + Vector2(n.position.x, n.position.z).length() * 0.09 + rng.randf() * 0.25
		n.scale = fs * 0.01
		var tw: = create_tween()
		tw.tween_interval(delay)
		tw.tween_property(n, "scale", fs, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)



func _setup_ui() -> void :
	var layer: = CanvasLayer.new()
	add_child(layer)
	var title: = Label.new()
	title.text = "FAZENDA IMPERIAL"
	title.position = Vector2(28, 18)
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(1, 0.95, 0.7))
	title.add_theme_color_override("font_outline_color", Color(0.25, 0.12, 0.08))
	title.add_theme_constant_override("outline_size", 14)
	layer.add_child(title)
	var hint: = Label.new()
	hint.text = "arraste: girar   •   scroll: zoom   •   clique nos bichos   •   ESPAÇO: chamar o OVNI   •   R: reconstruir"
	hint.position = Vector2(30, 76)
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color(1, 1, 1))
	hint.add_theme_color_override("font_outline_color", Color(0.15, 0.2, 0.35))
	hint.add_theme_constant_override("outline_size", 8)
	layer.add_child(hint)


func _unhandled_input(ev: InputEvent) -> void :
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				dragging = true
				_click(ev.position)
			else:
				dragging = false
		elif ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			dist = max(12.0, dist * 0.92)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			dist = min(80.0, dist * 1.08)
		idle_t = 0.0
	elif ev is InputEventMouseMotion and dragging:
		yaw -= ev.relative.x * 0.006
		pitch = clamp(pitch + ev.relative.y * 0.004, 0.12, 1.3)
		idle_t = 0.0
	elif ev is InputEventKey and ev.pressed:
		if ev.keycode == KEY_SPACE:
			ufo.call_now()
		elif ev.keycode == KEY_R:
			_pop_in()


func _click(mp: Vector2) -> void :
	var best: Node3D = null
	var best_d: = 70.0
	for c: Node3D in get_tree().get_nodes_in_group("critters"):
		var wp: = c.global_position + Vector3(0, 0.6, 0)
		if cam.is_position_behind(wp):
			continue
		var d: = cam.unproject_position(wp).distance_to(mp)
		if d < best_d:
			best_d = d
			best = c
	if best:
		best.poke()


func _process(d: float) -> void :
	idle_t += d
	if idle_t > 4.0 and shots.is_empty():
		yaw += d * 0.05
	_update_cam()
	_shot_step()



func _parse_shots() -> void :
	var spec: = OS.get_environment("FARM_SHOTS")
	if spec == "":
		return
	for item in spec.split(";"):
		var parts: = item.split("|")
		shots.append({"f": int(float(parts[0]) * 30.0), "cam": parts[1].split_floats(",")})
	if OS.get_environment("FARM_UFO") != "":
		ufo.timer = float(OS.get_environment("FARM_UFO"))


func _shot_step() -> void :
	if shots.is_empty():
		return
	frame += 1
	var s: Dictionary = shots[0]
	var c: PackedFloat64Array = s["cam"]
	if frame >= s["f"] - 2:
		yaw = deg_to_rad(c[0]);pitch = deg_to_rad(c[1]);dist = c[2]
		target = Vector3(c[3], c[4], c[5])
	if frame >= s["f"]:
		var path: = "%s/shot_%d.png" % [OS.get_environment("FARM_OUT"), s["f"]]
		get_viewport().get_texture().get_image().save_png(path)
		shots.pop_front()
		if shots.is_empty():
			get_tree().quit()
