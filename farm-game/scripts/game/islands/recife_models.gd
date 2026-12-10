extends RefCounted



const L = preload("res://scripts/lib.gd")
const Props = preload("res://scripts/props.gd")
const Models = preload("res://scripts/game/models.gd")
const WOOD: = Models.WOOD
const DARKWOOD: = Models.DARKWOOD

const SAND: = Color(0.97, 0.88, 0.66)
const CORAL: = Color(1.0, 0.45, 0.55)
const CORAL2: = Color(1.0, 0.62, 0.42)
const CORAL3: = Color(0.85, 0.4, 0.85)
const SEA: = Color(0.2, 0.78, 0.82)
const SHELL: = Color(1.0, 0.86, 0.78)
const STAR: = Color(1.0, 0.55, 0.22)
const ROCK: = Color(0.62, 0.66, 0.7)
const WEED: = Color(0.25, 0.6, 0.42)


static func planks(c: = WOOD, s: = 2.0) -> ShaderMaterial:
	return Models.planks(c, s)


static func make(kind: String, _level: = 1) -> Node3D:
	match kind:
		"obs_coral": return coral_branch()
		"obs_concha": return giant_shell()
		"obs_pedra_estrela": return star_rock()
		"obs_capim_mar": return sea_grass()
		"obs_barril": return barrel_anchor()
		"aquario_coral": return aquarium()
		"viveiro_siri": return crab_pen()
		"bercario": return nursery()
	return null


static func product(name: String) -> Node3D:
	var n: = Node3D.new()
	match name:
		"alga":

			var gm: = L.mat(Color(0.3, 0.7, 0.45), {"p": L.P_RIBS, "c2": Color(0.2, 0.5, 0.35), "s": 6.0, "rim": 0.5})
			for k in 5:
				var a: = TAU * k / 5.0
				L.part(n, L.cap(0.045, 0.42), gm, Vector3(cos(a) * 0.06, 0.0, sin(a) * 0.06), Vector3(sin(a) * 18.0, 0, cos(a) * 18.0), Vector3(1.0, 1.0, 0.4))
			L.part(n, L.sph(0.09, 8), L.mat(Color(0.2, 0.5, 0.35)), Vector3(0, -0.18, 0), Vector3.ZERO, Vector3(1.2, 0.6, 1.2))
		"coco":

			var husk: = L.mat(Color(0.55, 0.36, 0.2), {"p": L.P_STRAW, "c2": Color(0.4, 0.25, 0.14), "s": 6.0, "rim": 0.4})
			L.part(n, L.sph(0.2, 14), husk, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(1.0, 0.9, 1.0))
			L.part(n, L.cyl(0.16, 0.16, 0.02, 14), L.mat(Color(1.0, 0.98, 0.94), {"rim": 0.4}), Vector3(0, 0.15, 0))
			L.part(n, L.cyl(0.11, 0.11, 0.025, 14), L.mat(Color(0.9, 0.96, 0.92), {"gloss": 1.0}), Vector3(0, 0.155, 0))
			L.part(n, L.cyl(0.015, 0.015, 0.3, 6), L.mat(Color(1.0, 0.4, 0.6), {"p": L.P_STRIPES, "c2": Color(1, 1, 1), "s": 10.0}), Vector3(0.05, 0.27, 0), Vector3(0, 0, -18))
		"abacaxi_mar":

			L.part(n, L.sph(0.16, 12), L.mat(Color(1.0, 0.55, 0.62), {"p": L.P_SHINGLES, "c2": Color(0.85, 0.32, 0.45), "s": 6.0, "gloss": 0.4, "rim": 0.5}), Vector3(0, -0.05, 0), Vector3.ZERO, Vector3(1.0, 1.3, 1.0))
			var lm: = L.mat(Color(0.3, 0.62, 0.5), {"rim": 0.5})
			for k in 6:
				var a: = TAU * k / 6.0
				L.part(n, L.cyl(0.0, 0.04, 0.22, 4), lm, Vector3(cos(a) * 0.03, 0.24, sin(a) * 0.03), Vector3(sin(a) * 25.0, 0, - cos(a) * 25.0), Vector3(1.0, 1.0, 0.4))
		"perola":

			var sm: = L.mat(SHELL, {"p": L.P_RIBS, "c2": CORAL, "s": 7.0, "rim": 0.5})
			L.part(n, L.sph(0.22, 12), sm, Vector3(0, -0.12, 0), Vector3.ZERO, Vector3(1.0, 0.25, 0.9))
			L.part(n, L.sph(0.22, 12), sm, Vector3(0, 0.04, -0.12), Vector3(-60, 0, 0), Vector3(1.0, 0.25, 0.9))
			L.part(n, L.sph(0.11, 14), L.mat(Color(0.98, 0.95, 1.0), {"gloss": 1.0, "rim": 0.9, "emit": 0.12}), Vector3(0, -0.02, 0.03))
		"concha":

			var cm: = L.mat(Color(1.0, 0.72, 0.62), {"p": L.P_STRIPES, "c2": Color(0.9, 0.45, 0.4), "s": 7.0, "gloss": 0.5, "rim": 0.5})
			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.17, -0.12), Vector2(0.15, 0.04), Vector2(0.09, 0.14), Vector2(0.03, 0.22), Vector2(0.0, 0.24)], 12), cm, Vector3.ZERO, Vector3(0, 0, 25))
			L.part(n, L.sph(0.1, 10), L.mat(Color(1.0, 0.85, 0.82), {"gloss": 0.6}), Vector3(0.06, -0.1, 0.1), Vector3.ZERO, Vector3(1.0, 1.2, 0.5))
		"luz_viva":

			var glass: = StandardMaterial3D.new()
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.albedo_color = Color(0.8, 0.95, 1.0, 0.35)
			glass.roughness = 0.1
			glass.rim_enabled = true
			L.part(n, L.sph(0.11, 12), L.mat(Color(0.55, 0.95, 1.0), {"emit": 1.0, "rim": 0.8}), Vector3(0, -0.02, 0))
			var jar: = L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.17, -0.2), Vector2(0.18, 0.1), Vector2(0.12, 0.16), Vector2(0.0, 0.16)], 14), glass)
			jar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			L.part(n, L.cyl(0.13, 0.13, 0.06, 12), L.mat(Color(1.0, 0.55, 0.85), {"rim": 0.4}), Vector3(0, 0.19, 0))
		"agua_coco":

			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.11, -0.2), Vector2(0.14, 0.16), Vector2(0.0, 0.16)], 12), L.mat(Color(0.9, 0.96, 0.88), {"gloss": 0.9, "rim": 0.6}))
			L.part(n, L.cyl(0.015, 0.015, 0.34, 6), L.mat(Color(0.2, 0.75, 0.8), {"p": L.P_STRIPES, "c2": Color(1, 1, 1), "s": 10.0}), Vector3(0.04, 0.22, 0), Vector3(0, 0, -15))
			L.part(n, L.sph(0.08, 10), L.mat(Color(0.55, 0.36, 0.2), {"p": L.P_STRAW, "c2": Color(0.4, 0.25, 0.14), "s": 5.0}), Vector3(-0.12, 0.15, 0), Vector3(0, 0, 30), Vector3(1.0, 0.45, 1.0))
		_:
			n.free()
			return null
	return n


static func _rock_mat(c: = ROCK) -> ShaderMaterial:
	return L.mat(c, {"p": L.P_MOTTLE, "c2": c.darkened(0.2), "s": 3.0, "rim": 0.4, "grad": 0.35})



static func _coral(parent: Node3D, pos: Vector3, c: Color, h: = 0.8, sd: = 1) -> void :
	var cm: = L.mat(c, {"p": L.P_DOTS, "c2": c.lightened(0.3), "s": 9.0, "rim": 0.55})
	var r: = RandomNumberGenerator.new()
	r.seed = sd
	L.part(parent, L.cap(0.07, h * 0.5), cm, pos + Vector3(0, h * 0.22, 0))
	for k in 4:
		var a: = TAU * k / 4.0 + r.randf() * 0.8
		var tilt: = 25.0 + r.randf() * 20.0
		var l: = h * (0.4 + r.randf() * 0.25)
		var dir: = Vector3(sin(deg_to_rad(tilt)) * cos(a), cos(deg_to_rad(tilt)), sin(deg_to_rad(tilt)) * sin(a))
		var base: = pos + Vector3(0, h * 0.35, 0)
		var b: = L.pivot(parent, base, Vector3(0, - rad_to_deg(a), - tilt))
		L.part(b, L.cap(0.055, l), cm, Vector3(0, l * 0.45, 0))
		L.part(parent, L.sph(0.07, 8), cm, base + dir * l * 0.9)



static func coral_branch() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "sway", 0.8, 0.03, 0.3)
	_coral(b, Vector3(0, 0, 0), CORAL, 0.95, 3)
	_coral(b, Vector3(0.22, 0, 0.15), CORAL2, 0.6, 7)
	_coral(b, Vector3(-0.2, 0, 0.18), CORAL3, 0.5, 11)
	L.part(root, L.sph(0.14, 7), _rock_mat(), Vector3(0.0, 0.03, 0.05), Vector3.ZERO, Vector3(2.2, 0.5, 1.8))

	var f: = Props.anim(root, Vector3(0, 0.55, 0), "spin_y", 0.6, 0.0)
	var fm: = L.mat(Color(1.0, 0.85, 0.2), {"rim": 0.5, "gloss": 0.4})
	L.part(f, L.sph(0.06, 8), fm, Vector3(0.38, 0, 0), Vector3.ZERO, Vector3(0.6, 0.9, 1.4))
	L.part(f, L.cyl(0.0, 0.05, 0.06, 4), fm, Vector3(0.38, 0, -0.1), Vector3(-90, 0, 0), Vector3(0.3, 1.0, 1.0))
	return root



static func giant_shell() -> Node3D:
	var root: = Node3D.new()
	var sm: = L.mat(SHELL, {"p": L.P_RIBS, "c2": CORAL, "s": 9.0, "rim": 0.5, "grad": 0.3})
	var sm2: = L.mat(SHELL.darkened(0.08), {"p": L.P_RIBS, "c2": CORAL2, "s": 9.0, "rim": 0.5})

	L.part(root, L.sph(0.85, 16), sm, Vector3(0, 0.12, 0.05), Vector3.ZERO, Vector3(1.0, 0.3, 0.85))

	var lid: = Props.anim(root, Vector3(0, 0.22, -0.6), "breathe", 0.7, 0.03)
	L.part(lid, L.sph(0.85, 16), sm2, Vector3(0, 0.42, 0.25), Vector3(-62, 0, 0), Vector3(1.0, 0.3, 0.85))

	L.part(root, L.prism([Vector2(-0.3, 0), Vector2(0.3, 0), Vector2(0.18, 0.25), Vector2(-0.18, 0.25)], 0.12), sm, Vector3(0, 0.1, -0.72), Vector3(-80, 0, 0))

	L.part(root, L.sph(0.22, 16), L.mat(Color(0.98, 0.95, 1.0), {"gloss": 1.0, "rim": 0.9, "emit": 0.12}), Vector3(0.05, 0.42, 0.08))
	L.part(root, L.sph(0.05, 6), L.mat(Color(1, 1, 1), {"emit": 0.6}), Vector3(0.12, 0.55, 0.22))

	L.part(root, L.sph(0.4, 10), L.mat(SAND, {"p": L.P_MOTTLE, "c2": SAND.darkened(0.12), "s": 5.0}), Vector3(0.7, 0.0, 0.55), Vector3.ZERO, Vector3(1.0, 0.3, 0.7))
	return root



static func starfish(parent: Node3D, pos: Vector3, c: Color, s: = 1.0, rot: = Vector3.ZERO) -> Node3D:
	var st: = L.pivot(parent, pos, rot)
	var sm: = L.mat(c, {"p": L.P_DOTS, "c2": c.lightened(0.4), "s": 10.0, "rim": 0.55})
	L.part(st, L.sph(0.09 * s, 10), sm, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.5, 1.0))
	for k in 5:
		var a: = TAU * k / 5.0
		L.part(st, L.cap(0.055 * s, 0.32 * s), sm, Vector3(cos(a) * 0.13 * s, 0.0, sin(a) * 0.13 * s), Vector3(0, - rad_to_deg(a), 90), Vector3(1.0, 1.0, 0.55))
	return st



static func star_rock() -> Node3D:
	var root: = Node3D.new()
	L.part(root, L.sph(0.4, 12), _rock_mat(), Vector3(0, 0.15, 0), Vector3(0, 20, 0), Vector3(1.1, 0.55, 0.95))
	L.part(root, L.sph(0.16, 8), _rock_mat(ROCK.darkened(0.15)), Vector3(-0.3, 0.06, 0.25), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
	var b: = Props.anim(root, Vector3(0, 0.36, 0.0), "bob", 1.3, 0.02)
	var st: = starfish(b, Vector3.ZERO, STAR, 0.9, Vector3(-10, 15, 0))

	var dark: = L.mat(Color(0.1, 0.1, 0.14), {"gloss": 1.0})
	for sx in [-1, 1]:
		L.part(st, L.cyl(0.04, 0.04, 0.02, 10), dark, Vector3(sx * 0.045, 0.05, 0.03))
	L.part(st, L.rbox(Vector3(0.05, 0.012, 0.012), 0.004), dark, Vector3(0, 0.05, 0.03))
	return root



static func sea_grass() -> Node3D:
	var root: = Node3D.new()
	var r: = RandomNumberGenerator.new()
	r.seed = 5
	for k in 7:
		var a: = TAU * k / 7.0
		var h: = 0.45 + r.randf() * 0.35
		var c: = WEED if k % 2 == 0 else WEED.lightened(0.2)
		var b: = Props.anim(root, Vector3(cos(a) * 0.14, 0, sin(a) * 0.14), "sway", 1.2 + r.randf() * 0.4, 0.12, k * 0.7)
		L.part(b, L.cap(0.04, h), L.mat(c, {"rim": 0.5, "wind": 0.1}), Vector3(0, h * 0.45, 0), Vector3(r.randf_range(-10, 10), 0, r.randf_range(-12, 12)), Vector3(1.0, 1.0, 0.35))
	L.part(root, L.sph(0.2, 8), L.mat(SAND.darkened(0.1)), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.2, 0.2, 1.2))
	return root



static func barrel_anchor() -> Node3D:
	var root: = Node3D.new()
	var wood: = planks(WOOD, 6.0)
	var band: = L.mat(Color(0.45, 0.42, 0.4), {"gloss": 0.6, "rim": 0.4})
	var br: = L.pivot(root, Vector3(-0.2, 0.3, 0), Vector3(0, 10, 90))
	L.part(br, L.lathe([Vector2(0.24, -0.38), Vector2(0.3, -0.15), Vector2(0.31, 0.0), Vector2(0.3, 0.15), Vector2(0.24, 0.38)], 14), wood)
	for yy in [-0.25, 0.25]:
		L.part(br, L.torus(0.29, 0.33), band, Vector3(0, yy, 0))
	L.part(br, L.cyl(0.235, 0.235, 0.02, 14), L.mat(Color(0.15, 0.1, 0.08)), Vector3(0, 0.38, 0))

	var eye: = L.mat(Color(1, 1, 1), {"emit": 0.3})
	for sz in [-1, 1]:
		L.part(br, L.sph(0.035, 6), eye, Vector3(-0.05, 0.37, sz * 0.05))

	var iron: = L.mat(Color(0.42, 0.36, 0.34), {"p": L.P_MOTTLE, "c2": Color(0.65, 0.35, 0.18), "s": 4.0, "gloss": 0.3, "rim": 0.4})
	var an: = L.pivot(root, Vector3(0.55, 0.0, 0.0), Vector3(0, -20, -12))
	L.part(an, L.cyl(0.04, 0.04, 0.85, 8), iron, Vector3(0, 0.45, 0))
	L.part(an, L.torus(0.06, 0.1), iron, Vector3(0, 0.93, 0), Vector3(90, 0, 0))
	L.part(an, L.cyl(0.03, 0.03, 0.4, 6), iron, Vector3(0, 0.72, 0), Vector3(0, 0, 90))
	for sx in [-1, 1]:
		L.part(an, L.cyl(0.035, 0.035, 0.32, 6), iron, Vector3(sx * 0.14, 0.1, 0), Vector3(0, 0, sx * 55))
		L.part(an, L.cyl(0.0, 0.07, 0.12, 4), iron, Vector3(sx * 0.27, 0.2, 0), Vector3(0, 0, - sx * 20), Vector3(1.0, 1.0, 0.4))

	L.part(root, L.torus(0.12, 0.17), L.mat(Color(0.85, 0.72, 0.5), {"p": L.P_STRAW, "c2": Color(0.65, 0.5, 0.3), "s": 8.0}), Vector3(0.3, 0.03, 0.3), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
	return root



static func _pool(parent: Node3D, pos: Vector3, r: float, y: = 0.1) -> void :
	L.part(parent, L.cyl(r, r, 0.04, 20), L.mat(SEA, {"gloss": 1.0, "rim": 0.6, "p": L.P_MOTTLE, "c2": SEA.lightened(0.3), "s": 3.0}), pos + Vector3(0, y, 0))



static func aquarium() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.4, 0.006)

	L.part(b, L.cyl(1.25, 1.35, 0.25, 20), _rock_mat(Color(0.86, 0.82, 0.76)), Vector3(0, 0.12, 0))
	L.part(b, L.cyl(1.12, 1.12, 0.1, 20), L.mat(SAND, {"p": L.P_MOTTLE, "c2": SAND.darkened(0.12), "s": 5.0}), Vector3(0, 0.3, 0))

	var water: = StandardMaterial3D.new()
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = Color(0.3, 0.85, 0.9, 0.38)
	water.roughness = 0.05
	water.metallic_specular = 0.9
	water.rim_enabled = true
	water.rim = 0.6

	_coral(b, Vector3(-0.45, 0.33, -0.3), CORAL, 0.75, 2)
	_coral(b, Vector3(0.4, 0.33, -0.4), CORAL3, 0.55, 9)
	_coral(b, Vector3(0.1, 0.33, 0.45), CORAL2, 0.45, 4)
	starfish(b, Vector3(-0.35, 0.37, 0.45), STAR, 0.6, Vector3(-80, 0, 0))
	var tank: = L.part(b, L.cyl(1.1, 1.1, 1.15, 24), water, Vector3(0, 0.9, 0))
	tank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	L.part(b, L.torus(1.06, 1.16), L.mat(CORAL, {"rim": 0.5, "gloss": 0.4}), Vector3(0, 1.48, 0), Vector3.ZERO, Vector3(1.0, 0.8, 1.0))

	var bub: = L.mat(Color(0.9, 1.0, 1.0), {"emit": 0.4, "gloss": 1.0, "rim": 0.8})
	var bb: = Props.anim(b, Vector3(0.2, 0.6, 0.1), "bob", 1.6, 0.18)
	for k in 4:
		L.part(bb, L.sph(0.05 + k * 0.012, 8), bub, Vector3(sin(k * 1.7) * 0.08, k * 0.22, 0))

	for k in 3:
		var a: = TAU * k / 3.0 + 0.4
		L.part(b, L.cyl(0.04, 0.05, 0.5, 6), L.mat(SHELL.darkened(0.1)), Vector3(cos(a) * 0.95, 1.72, sin(a) * 0.95))
	L.part(b, L.sph(1.15, 18), L.mat(SHELL, {"p": L.P_RIBS, "c2": CORAL, "s": 12.0, "rim": 0.5}), Vector3(0, 1.98, 0), Vector3.ZERO, Vector3(1.0, 0.22, 1.0))
	L.part(b, L.sph(0.14, 12), L.mat(Color(0.98, 0.95, 1.0), {"gloss": 1.0, "rim": 0.9, "emit": 0.15}), Vector3(0, 2.25, 0))
	return root



static func crab_pen() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.6, 0.008)
	L.part(b, L.cyl(0.92, 0.98, 0.08, 18), L.mat(SAND, {"p": L.P_MOTTLE, "c2": SAND.darkened(0.15), "s": 5.0}), Vector3(0, 0.04, 0))
	_pool(b, Vector3(0.3, 0, 0.3), 0.32, 0.07)

	var bamboo: = L.mat(Color(0.82, 0.72, 0.42), {"p": L.P_RIBS, "c2": Color(0.62, 0.52, 0.28), "s": 5.0, "rim": 0.4})
	for k in 18:
		var a: = TAU * k / 18.0
		if abs(a - PI * 0.5) < 0.3:
			continue
		L.part(b, L.cyl(0.035, 0.04, 0.42 + (k % 2) * 0.08, 6), bamboo, Vector3(cos(a) * 0.9, 0.22, sin(a) * 0.9))

	var bucket: = L.pivot(b, Vector3(-0.35, 0.0, -0.3), Vector3(0, 20, 0))
	L.part(bucket, L.cyl(0.22, 0.16, 0.3, 12), L.mat(Color(0.25, 0.65, 0.95), {"gloss": 0.5, "rim": 0.5}), Vector3(0, 0.15, 0))
	L.part(bucket, L.torus(0.15, 0.17), L.mat(Color(1.0, 0.85, 0.2)), Vector3(0, 0.32, 0.0), Vector3(90, 0, 0), Vector3(1.0, 1.0, 1.0))

	L.part(b, L.cyl(0.02, 0.02, 0.4, 5), L.mat(Color(1.0, 0.45, 0.3)), Vector3(0.45, 0.3, -0.35), Vector3(10, 0, 15))
	L.part(b, L.rbox(Vector3(0.14, 0.16, 0.02), 0.02), L.mat(Color(1.0, 0.45, 0.3)), Vector3(0.42, 0.1, -0.36), Vector3(10, 0, 15))

	for k in 4:
		var a2: = k * 1.9
		L.part(b, L.sph(0.06, 6), L.mat(SHELL if k % 2 == 0 else CORAL2, {"rim": 0.5}), Vector3(cos(a2) * 0.55, 0.1, sin(a2) * 0.55 - 0.05), Vector3.ZERO, Vector3(1.0, 0.5, 1.0))

	L.part(b, L.cyl(0.015, 0.015, 0.9, 4), L.mat(DARKWOOD), Vector3(-0.75, 0.45, 0.4))
	L.part(b, L.cloth(0.3, 0.18), L.mat(CORAL, {"flag": 0.25, "foff": 0.3}), Vector3(-0.6, 0.82, 0.4))
	return root



static func nursery() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.5, 0.006)

	L.part(b, L.lathe([Vector2(1.35, 0.0), Vector2(1.3, 0.2), Vector2(1.1, 0.24), Vector2(1.05, 0.08), Vector2(0.0, 0.08)], 22), _rock_mat(Color(0.88, 0.84, 0.76)), Vector3(0, 0, 0))
	_pool(b, Vector3.ZERO, 1.08, 0.12)

	var cols: = [CORAL, CORAL2, CORAL3, CORAL, CORAL2]
	for k in 5:
		var a: = TAU * k / 5.0 + 0.9
		_coral(b, Vector3(cos(a) * 1.2, 0.18, sin(a) * 1.2), cols[k], 0.5 + (k % 2) * 0.2, k + 20)

	L.part(b, L.sph(0.42, 12), L.mat(SAND, {"p": L.P_MOTTLE, "c2": SAND.darkened(0.12), "s": 5.0}), Vector3(-0.35, 0.08, -0.3), Vector3.ZERO, Vector3(1.2, 0.35, 1.0))
	var egg: = L.mat(Color(1.0, 0.98, 0.92), {"gloss": 0.5, "rim": 0.5})
	for k in 4:
		var a2: = TAU * k / 4.0
		L.part(b, L.sph(0.07, 8), egg, Vector3(-0.35 + cos(a2) * 0.12, 0.25, -0.3 + sin(a2) * 0.1))

	var duck: = Props.anim(b, Vector3(0.45, 0.16, 0.35), "bob", 1.4, 0.03)
	L.part(duck, L.torus(0.12, 0.24), L.mat(Color(1.0, 0.85, 0.15), {"gloss": 0.5, "rim": 0.5}))
	L.part(duck, L.sph(0.09, 10), L.mat(Color(1.0, 0.85, 0.15), {"gloss": 0.5}), Vector3(0, 0.1, 0.2))
	L.part(duck, L.cyl(0.0, 0.04, 0.07, 6), L.mat(Color(1.0, 0.5, 0.15)), Vector3(0, 0.1, 0.31), Vector3(90, 0, 0))

	L.part(b, L.cyl(0.03, 0.03, 0.8, 6), L.mat(DARKWOOD), Vector3(1.25, 0.4, 0.9))
	L.part(b, L.rbox(Vector3(0.55, 0.3, 0.05), 0.04), planks(WOOD, 5.0), Vector3(1.25, 0.85, 0.9), Vector3(0, -30, 4))
	starfish(b, Vector3(1.25, 0.86, 0.94), STAR, 0.35, Vector3(70, -30, 0))
	return root
