extends RefCounted



const L = preload("res://scripts/lib.gd")
const Props = preload("res://scripts/props.gd")
const Models = preload("res://scripts/game/models.gd")
const WOOD: = Models.WOOD
const DARKWOOD: = Models.DARKWOOD


static func planks(c: = WOOD, s: = 2.0) -> ShaderMaterial:
	return Models.planks(c, s)


static func _scaled(n: Node3D, s: float) -> Node3D:
	return Models._scaled(n, s)


static func make(kind: String, _level: = 1) -> Node3D:
	match kind:
		"obs_cipreste": return cypress()
		"obs_junco": return reeds()
		"obs_pedra_limo": return mossy_rock()
		"obs_toco_musgo": return mossy_stump()
		"obs_poca": return puddle()
		"lagoa": return pond()
		"lamacal": return mud_pit()
	return null


static func product(name: String) -> Node3D:
	var n: = Node3D.new()
	match name:
		"arroz":
			L.part(n, L.lathe([Vector2(0.0, -0.12), Vector2(0.14, -0.1), Vector2(0.22, 0.06), Vector2(0.0, 0.04)], 12), L.mat(Color(0.5, 0.65, 0.9), {"gloss": 0.8}))
			L.part(n, L.sph(0.19, 10), L.mat(Color(0.98, 0.96, 0.88), {"p": L.P_DOTS, "c2": Color(0.9, 0.86, 0.75), "s": 14.0}), Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
		"gosma":
			L.part(n, L.sph(0.2, 12), L.mat(Color(0.45, 0.85, 0.35), {"gloss": 1.0, "rim": 0.8, "emit": 0.2}), Vector3.ZERO, Vector3.ZERO, Vector3(1.1, 0.75, 1.0))
			L.part(n, L.sph(0.09, 8), L.mat(Color(0.45, 0.85, 0.35), {"gloss": 1.0, "rim": 0.8}), Vector3(0.14, -0.08, 0.05))
		"lagrima":

			L.part(n, L.lathe([Vector2(0.0, -0.17), Vector2(0.12, -0.13), Vector2(0.15, -0.03), Vector2(0.09, 0.1), Vector2(0.0, 0.24)], 12), L.mat(Color(0.55, 0.85, 1.0), {"gloss": 1.0, "rim": 0.9, "emit": 0.2}))
			L.part(n, L.sph(0.04, 6), L.mat(Color(1, 1, 1), {"emit": 0.6}), Vector3(-0.05, 0.0, 0.1))
			L.part(n, L.rbox(Vector3(0.36, 0.02, 0.36), 0.02), L.mat(Color(1, 1, 1), {"p": L.P_STRIPES, "c2": Color(0.55, 0.85, 1.0), "s": 5.0}), Vector3(0, -0.18, 0), Vector3(0, 30, 0))
		"bolinho":
			for k in 3:
				L.part(n, L.sph(0.12, 10), L.mat(Color(0.9, 0.72, 0.4), {"p": L.P_DOTS, "c2": Color(0.75, 0.55, 0.28), "s": 12.0}), Vector3(cos(k * 2.1) * 0.11, (k % 2) * 0.05, sin(k * 2.1) * 0.11))
		_:
			n.free()
			return null
	return n


const MOSS: = Color(0.45, 0.68, 0.25)
const MURK: = Color(0.16, 0.36, 0.38)


static func cypress() -> Node3D:
	var root: = Node3D.new()
	var trunk: = L.mat(Color(0.42, 0.32, 0.26), {"p": L.P_PLANKS, "c2": Color(0.26, 0.19, 0.15), "s": 3.0})
	L.part(root, L.lathe([Vector2(0.55, 0.0), Vector2(0.28, 0.35), Vector2(0.17, 1.2), Vector2(0.12, 2.0), Vector2(0.0, 2.2)], 10), trunk)
	for k in 3:
		L.part(root, L.sph(0.2, 8), trunk, Vector3(cos(k * 2.1) * 0.5, 0.05, sin(k * 2.1) * 0.5), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
	var can: = Props.anim(root, Vector3(0, 1.9, 0), "breathe", 1.3, 0.03, 0.4)
	var leaf: = L.mat(Color(0.2, 0.45, 0.36), {"p": L.P_MOTTLE, "c2": Color(0.12, 0.3, 0.26), "s": 3.0, "rim": 0.4, "wind": 0.012})
	L.part(can, L.sph(0.75, 12), leaf, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3(1.25, 0.65, 1.25))
	L.part(can, L.sph(0.5, 10), leaf, Vector3(0.2, 0.75, -0.1), Vector3.ZERO, Vector3(1.1, 0.7, 1.1))
	var beard: = L.mat(MOSS.lightened(0.15), {"wind": 0.05, "rim": 0.5})
	for k in 6:
		var a: = TAU * k / 6.0 + 0.3
		L.part(can, L.cap(0.035, 0.5 + (k % 3) * 0.18), beard, Vector3(cos(a) * 0.75, -0.2 - (k % 3) * 0.08, sin(a) * 0.75))
	return root



static func reeds() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "sway", 1.6, 0.06, 1.1)
	var g: = L.mat(Color(0.5, 0.72, 0.3), {"wind": 0.05, "rim": 0.4})
	var brown: = L.mat(Color(0.45, 0.28, 0.16))
	for k in 5:
		var a: = TAU * k / 5.0
		var h: = 0.6 + (k % 3) * 0.2
		var p: = Vector3(cos(a) * 0.16, 0, sin(a) * 0.16)
		L.part(b, L.cyl(0.015, 0.022, h, 5), g, p + Vector3(0, h * 0.5, 0), Vector3(sin(a) * 6, 0, - cos(a) * 6))
		if k % 2 == 0:
			L.part(b, L.cap(0.045, 0.2), brown, p + Vector3(0, h, 0))
		else:
			L.part(b, L.sph(0.1, 6), g, p + Vector3(0, h * 0.7, 0), Vector3(0, - rad_to_deg(a), 60), Vector3(0.2, 1.4, 0.5))
	return root


static func mossy_rock() -> Node3D:
	var root: = _scaled(Props.rock(5), 0.8)
	L.part(root, L.sph(0.36, 10), L.mat(MOSS, {"p": L.P_MOTTLE, "c2": MOSS.darkened(0.3), "s": 6.0, "rim": 0.5}), Vector3(0.02, 0.36, 0.0), Vector3.ZERO, Vector3(1.25, 0.4, 1.15))
	return root


static func mossy_stump() -> Node3D:
	var root: = Node3D.new()
	var bark: = L.mat(Color(0.4, 0.3, 0.24), {"p": L.P_PLANKS, "c2": Color(0.24, 0.18, 0.14), "s": 4.0})
	L.part(root, L.cyl(0.3, 0.38, 0.4, 10), bark, Vector3(-0.4, 0.2, 0))
	L.part(root, L.cyl(0.27, 0.27, 0.03, 10), L.mat(Color(0.8, 0.66, 0.45), {"p": L.P_RIBS, "c2": Color(0.6, 0.46, 0.3), "s": 6.0}), Vector3(-0.4, 0.41, 0))
	L.part(root, L.cyl(0.2, 0.22, 0.75, 8), bark, Vector3(0.38, 0.2, 0.05), Vector3(0, 20, 90))
	var moss: = L.mat(MOSS, {"rim": 0.5})
	L.part(root, L.sph(0.22, 8), moss, Vector3(-0.5, 0.38, 0.12), Vector3.ZERO, Vector3(1.0, 0.4, 1.0))
	L.part(root, L.sph(0.2, 8), moss, Vector3(0.35, 0.4, 0.05), Vector3.ZERO, Vector3(1.6, 0.35, 0.9))

	L.part(root, L.cyl(0.03, 0.04, 0.16, 6), L.mat(Color(1, 0.97, 0.9)), Vector3(-0.1, 0.08, 0.28))
	L.part(root, L.sph(0.1, 8), L.mat(Color(0.9, 0.3, 0.25), {"p": L.P_DOTS, "c2": Color(1, 1, 1), "s": 10.0}), Vector3(-0.1, 0.18, 0.28), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
	return root



static func puddle() -> Node3D:
	var root: = Node3D.new()
	L.part(root, L.sph(0.85, 14), L.mat(MURK, {"gloss": 1.0, "rim": 0.3}), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.05, 0.05, 0.95))
	var pad: = L.mat(Color(0.35, 0.65, 0.3), {"rim": 0.4})
	L.part(root, L.cyl(0.26, 0.26, 0.03, 12), pad, Vector3(-0.35, 0.05, 0.2))
	L.part(root, L.cyl(0.18, 0.18, 0.03, 10), pad, Vector3(0.4, 0.05, -0.3))
	L.part(root, L.sph(0.08, 8), L.mat(Color(1.0, 0.7, 0.85), {"rim": 0.6}), Vector3(-0.35, 0.1, 0.2), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
	var peek: = Props.anim(root, Vector3(0.2, 0.04, 0.25), "bob", 0.7, 0.05, 0.3)
	for sx in [-1, 1]:
		L.part(peek, L.sph(0.08, 8), L.mat(Color(0.4, 0.78, 0.3)), Vector3(sx * 0.09, 0.02, 0))
		L.part(peek, L.sph(0.055, 8), L.mat(Color(1, 1, 1), {"gloss": 0.6}), Vector3(sx * 0.09, 0.06, 0.03))
		L.part(peek, L.sph(0.028, 6), L.mat(Color(0.05, 0.05, 0.08)), Vector3(sx * 0.09, 0.08, 0.07))
	return root



static func pond() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.4, 0.006)
	L.part(b, L.lathe([Vector2(1.4, 0.0), Vector2(1.36, 0.12), Vector2(1.18, 0.14), Vector2(1.1, 0.04), Vector2(0.0, 0.04)], 18), L.mat(Color(0.5, 0.42, 0.3), {"p": L.P_MOTTLE, "c2": Color(0.36, 0.3, 0.2), "s": 4.0}))
	L.part(b, L.cyl(1.14, 1.14, 0.04, 18), L.mat(Color(0.2, 0.5, 0.55), {"gloss": 1.0, "rim": 0.4}), Vector3(0, 0.08, 0))
	var pad: = L.mat(Color(0.35, 0.68, 0.3), {"rim": 0.4})
	for k in 4:
		var a: = k * 1.7 + 0.4
		L.part(b, L.cyl(0.22 + (k % 2) * 0.08, 0.22 + (k % 2) * 0.08, 0.03, 10), pad, Vector3(cos(a) * 0.6, 0.12, sin(a) * 0.6))
	L.part(b, L.sph(0.1, 8), L.mat(Color(1.0, 0.7, 0.85), {"rim": 0.6}), Vector3(cos(0.4) * 0.6, 0.18, sin(0.4) * 0.6), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))

	var wood: = planks(Color(0.7, 0.52, 0.32), 4.0)
	L.part(b, L.rbox(Vector3(0.5, 0.06, 1.1), 0.02), wood, Vector3(0.9, 0.3, 0.75), Vector3(0, 35, 4))
	for sx in [-1, 1]:
		L.part(b, L.cyl(0.04, 0.05, 0.5, 6), planks(DARKWOOD, 5.0), Vector3(0.9 + sx * 0.2, 0.16, 0.75 + sx * 0.25))

	var reed: = reeds()
	reed.position = Vector3(-1.0, 0.1, -0.7)
	b.add_child(reed)
	L.part(b, L.cyl(0.03, 0.03, 0.7, 6), L.mat(DARKWOOD), Vector3(-0.95, 0.35, 0.95))
	L.part(b, L.rbox(Vector3(0.55, 0.3, 0.05), 0.04), planks(WOOD, 5.0), Vector3(-0.95, 0.75, 0.95), Vector3(0, 20, -6))
	return root



static func mud_pit() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.2, 0.006)
	var mud: = L.mat(Color(0.42, 0.3, 0.2), {"p": L.P_MOTTLE, "c2": Color(0.32, 0.22, 0.15), "s": 4.0, "gloss": 0.4})
	L.part(b, L.lathe([Vector2(1.38, 0.0), Vector2(1.32, 0.14), Vector2(1.1, 0.16), Vector2(1.0, 0.06), Vector2(0.0, 0.06)], 18), L.mat(Color(0.5, 0.42, 0.3), {"p": L.P_MOTTLE, "c2": Color(0.36, 0.3, 0.2), "s": 4.0}))
	L.part(b, L.cyl(1.06, 1.06, 0.05, 18), mud, Vector3(0, 0.08, 0))
	L.part(b, L.cyl(0.55, 0.55, 0.04, 14), L.mat(MURK.lightened(0.1), {"gloss": 1.0, "rim": 0.4}), Vector3(0.2, 0.11, -0.15), Vector3.ZERO, Vector3(1.2, 1.0, 0.9))

	var bub: = Props.anim(b, Vector3(-0.45, 0.12, 0.35), "bob", 2.2, 0.025)
	for k in 3:
		L.part(bub, L.sph(0.06 + k * 0.02, 8), mud, Vector3(k * 0.12, 0.0, (k % 2) * 0.1), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))

	var bark: = L.mat(Color(0.4, 0.3, 0.24), {"p": L.P_PLANKS, "c2": Color(0.24, 0.18, 0.14), "s": 4.0})
	L.part(b, L.cyl(0.14, 0.16, 1.5, 8), bark, Vector3(-0.3, 0.2, -0.55), Vector3(0, 30, 90))
	L.part(b, L.sph(0.16, 8), _moss_mat(), Vector3(-0.55, 0.32, -0.4), Vector3.ZERO, Vector3(1.3, 0.4, 1.0))

	var reed: = reeds()
	reed.position = Vector3(1.0, 0.1, -0.85)
	b.add_child(reed)
	L.part(b, L.cyl(0.2, 0.2, 0.03, 10), L.mat(Color(0.35, 0.68, 0.3), {"rim": 0.4}), Vector3(0.45, 0.14, -0.3))

	L.part(b, L.cyl(0.03, 0.03, 0.75, 6), L.mat(DARKWOOD), Vector3(-1.05, 0.37, 0.95))
	L.part(b, L.rbox(Vector3(0.6, 0.32, 0.05), 0.04), planks(Color(0.92, 0.85, 0.6), 5.0), Vector3(-1.05, 0.78, 0.95), Vector3(0, 25, -5))
	L.part(b, L.sph(0.1, 8), L.mat(Color(0.3, 0.22, 0.15)), Vector3(-0.8, 0.88, 1.06), Vector3.ZERO, Vector3(1.0, 1.0, 0.4))
	var red: = L.mat(Color(0.85, 0.15, 0.12))
	L.part(b, L.rbox(Vector3(0.36, 0.05, 0.02), 0.01), red, Vector3(-1.07, 0.78, 0.99), Vector3(0, 25, 30))
	L.part(b, L.rbox(Vector3(0.36, 0.05, 0.02), 0.01), red, Vector3(-1.07, 0.78, 0.99), Vector3(0, 25, -30))

	var bone: = L.mat(Color(0.98, 0.95, 0.86), {"rim": 0.5})
	L.part(b, L.cyl(0.03, 0.03, 0.28, 6), bone, Vector3(0.9, 0.2, 0.75), Vector3(0, 40, 90))
	for sx in [-1, 1]:
		L.part(b, L.sph(0.045, 6), bone, Vector3(0.9 + sx * 0.11, 0.2, 0.75 - sx * 0.09))
	return root


static func _moss_mat() -> ShaderMaterial:
	return L.mat(MOSS, {"rim": 0.5})
