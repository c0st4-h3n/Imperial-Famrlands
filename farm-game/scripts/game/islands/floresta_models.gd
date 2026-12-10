extends RefCounted


const L = preload("res://scripts/lib.gd")
const Props = preload("res://scripts/props.gd")
const Models = preload("res://scripts/game/models.gd")
const WOOD: = Models.WOOD
const DARKWOOD: = Models.DARKWOOD

const CAP_RED: = Color(0.9, 0.25, 0.22)
const STEM: = Color(0.98, 0.94, 0.84)
const GLOW: = Color(0.45, 1.0, 0.75)
const MOSS: = Color(0.3, 0.55, 0.3)
const BARK: = Color(0.4, 0.3, 0.24)


static func bark_mat() -> ShaderMaterial:
	return L.mat(BARK, {"p": L.P_PLANKS, "c2": Color(0.26, 0.19, 0.15), "s": 4.0})


static func glow_mat(c: = GLOW, e: = 0.9) -> ShaderMaterial:
	return L.mat(c, {"emit": e, "rim": 0.8})


static func make(kind: String, _level: = 1) -> Node3D:
	match kind:
		"obs_cogumelo_gigante": return giant_mushroom()
		"obs_tronco_oco": return hollow_log()
		"obs_toco_luminoso": return glowing_stump()
		"obs_pedra_liquen": return lichen_rock()
		"obs_espinheiro": return bramble()
		"oco_esquilo": return squirrel_stump()
		"toca_ourico": return hedgehog_den()
		"clareira_alce": return moose_clearing()
	return null


static func product(name: String) -> Node3D:
	var n: = Node3D.new()
	match name:
		"cogumelo":
			mushroom(n, Vector3(0, -0.15, 0), 0.9, CAP_RED)
		"framboesa":
			var fm: = L.mat(Color(0.92, 0.25, 0.45), {"p": L.P_DOTS, "c2": Color(0.75, 0.12, 0.3), "s": 14.0, "gloss": 0.6, "rim": 0.5})
			L.part(n, L.sph(0.16, 12), fm, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.15, 1.0))
			L.part(n, L.sph(0.08, 6), L.mat(Color(0.3, 0.6, 0.3)), Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(1.4, 0.3, 1.4))
		"avela", "noz":
			var nc: = Color(0.7, 0.48, 0.28) if name == "avela" else Color(0.75, 0.55, 0.32)
			L.part(n, L.sph(0.17, 12), L.mat(nc, {"gloss": 0.9 if name == "noz" else 0.4, "rim": 0.5, "p": L.P_RIBS, "c2": nc.darkened(0.2), "s": 6.0}), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.95, 1.0))
			L.part(n, L.cyl(0.0, 0.07, 0.1, 6), L.mat(nc.darkened(0.3)), Vector3(0, 0.19, 0))
			if name == "noz":
				L.part(n, L.sph(0.04, 6), L.mat(Color(1, 1, 1), {"emit": 0.6}), Vector3(0.08, 0.08, 0.12))
		"bolota":
			acorn(n, Vector3.ZERO, 1.0)
		"agulha":
			for k in 3:
				L.part(n, L.cyl(0.0, 0.025, 0.42, 5), L.mat([Color(0.5, 0.38, 0.28), Color(0.92, 0.86, 0.75), Color(0.42, 0.3, 0.22)][k]), Vector3((k - 1) * 0.06, 0, 0), Vector3(0, 0, (k - 1) * 15))
			L.part(n, L.torus(0.06, 0.1), L.mat(Color(0.86, 0.2, 0.17)), Vector3(0, -0.12, 0), Vector3(90, 0, 0))
		"leite_alce":
			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.14, -0.2), Vector2(0.15, 0.05), Vector2(0.07, 0.16), Vector2(0.07, 0.24), Vector2(0.0, 0.24)], 12), L.mat(Color(0.96, 0.93, 0.85), {"gloss": 0.9, "rim": 0.6}))
			L.part(n, L.cyl(0.08, 0.08, 0.05, 10), L.mat(Color(0.42, 0.28, 0.2), {"gloss": 0.6}), Vector3(0, 0.26, 0))
			L.part(n, L.cyl(0.152, 0.152, 0.08, 12), L.mat(Color(0.42, 0.28, 0.2)), Vector3(0, -0.05, 0))
		"creme_avela":
			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.15, -0.2), Vector2(0.16, 0.08), Vector2(0.11, 0.14), Vector2(0.0, 0.14)], 10), L.mat(Color(0.48, 0.3, 0.18), {"gloss": 1.0, "rim": 0.5}))
			L.part(n, L.cyl(0.12, 0.12, 0.06, 10), L.mat(Color(0.95, 0.9, 0.8), {"p": L.P_STRIPES, "c2": Color(0.7, 0.48, 0.28), "s": 8.0}), Vector3(0, 0.18, 0))
			L.part(n, L.sph(0.06, 8), L.mat(Color(0.7, 0.48, 0.28), {"gloss": 0.6}), Vector3(0, 0.26, 0))
		_:
			n.free()
			return null
	return n


static func mushroom(parent: Node3D, pos: Vector3, s: float, cap: Color, glow: = false) -> void :
	L.part(parent, L.cyl(0.07 * s, 0.1 * s, 0.32 * s, 8), L.mat(STEM, {"rim": 0.5}), pos + Vector3(0, 0.16 * s, 0))
	var o: = {"p": L.P_DOTS, "c2": Color(1, 1, 1), "s": 6.0, "gloss": 0.5, "rim": 0.5}
	if glow:
		o["emit"] = 0.45
	L.part(parent, L.sph(0.22 * s, 12), L.mat(cap, o), pos + Vector3(0, 0.34 * s, 0), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))


static func acorn(parent: Node3D, pos: Vector3, s: float) -> void :
	L.part(parent, L.sph(0.13 * s, 10), L.mat(Color(0.75, 0.55, 0.3), {"gloss": 0.7, "rim": 0.4}), pos + Vector3(0, -0.04 * s, 0), Vector3.ZERO, Vector3(0.9, 1.2, 0.9))
	L.part(parent, L.sph(0.13 * s, 10), L.mat(Color(0.45, 0.32, 0.2), {"p": L.P_DOTS, "c2": Color(0.32, 0.22, 0.14), "s": 12.0}), pos + Vector3(0, 0.07 * s, 0), Vector3.ZERO, Vector3(1.05, 0.55, 1.05))
	L.part(parent, L.cyl(0.015 * s, 0.02 * s, 0.08 * s, 5), L.mat(DARKWOOD), pos + Vector3(0, 0.16 * s, 0))





static func giant_mushroom() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 0.9, 0.03, 0.2)
	var stem: = L.mat(STEM, {"p": L.P_RIBS, "c2": Color(0.88, 0.82, 0.7), "s": 6.0, "rim": 0.5})
	L.part(b, L.lathe([Vector2(0.38, 0.0), Vector2(0.3, 0.2), Vector2(0.24, 0.9), Vector2(0.28, 1.3), Vector2(0.0, 1.3)], 14), stem)
	L.part(b, L.torus(0.22, 0.36), stem, Vector3(0, 0.95, 0), Vector3.ZERO, Vector3(1.0, 1.4, 1.0))
	var cap: = L.mat(CAP_RED, {"p": L.P_DOTS, "c2": Color(1, 0.98, 0.92), "s": 3.2, "gloss": 0.6, "rim": 0.5, "emit": 0.08})
	L.part(b, L.lathe([Vector2(0.95, 0.0), Vector2(0.9, 0.18), Vector2(0.7, 0.42), Vector2(0.4, 0.58), Vector2(0.0, 0.64)], 20), cap, Vector3(0, 1.25, 0), Vector3(0, 0, 4))
	L.part(b, L.cyl(0.92, 0.5, 0.06, 20), L.mat(Color(0.95, 0.88, 0.78), {"p": L.P_RIBS, "c2": Color(0.8, 0.7, 0.6), "s": 20.0}), Vector3(0, 1.24, 0))

	mushroom(root, Vector3(0.65, 0, 0.5), 0.9, Color(0.55, 0.5, 1.0), true)
	mushroom(root, Vector3(-0.6, 0, 0.55), 0.7, CAP_RED)
	mushroom(root, Vector3(0.5, 0, -0.65), 0.6, Color(0.55, 0.5, 1.0), true)
	return root



static func hollow_log() -> Node3D:
	var root: = Node3D.new()
	var bark: = bark_mat()
	L.part(root, L.cyl(0.34, 0.38, 1.7, 12), bark, Vector3(0, 0.34, 0), Vector3(0, 0, 90))
	L.part(root, L.torus(0.24, 0.36), L.mat(Color(0.78, 0.62, 0.42), {"p": L.P_RIBS, "c2": Color(0.6, 0.46, 0.3), "s": 6.0}), Vector3(0.85, 0.34, 0), Vector3(0, 0, 90))
	L.part(root, L.cyl(0.25, 0.25, 0.05, 12), L.mat(Color(0.05, 0.04, 0.06)), Vector3(0.82, 0.34, 0), Vector3(0, 0, 90))
	var eye: = glow_mat(Color(1.0, 0.95, 0.5), 1.0)
	L.part(root, L.sph(0.04, 6), eye, Vector3(0.86, 0.38, -0.07))
	L.part(root, L.sph(0.04, 6), eye, Vector3(0.86, 0.38, 0.07))
	L.part(root, L.cyl(0.36, 0.36, 0.03, 12), L.mat(Color(0.78, 0.62, 0.42), {"p": L.P_RIBS, "c2": Color(0.6, 0.46, 0.3), "s": 6.0}), Vector3(-0.86, 0.34, 0), Vector3(0, 0, 90))
	var moss: = L.mat(MOSS, {"p": L.P_MOTTLE, "c2": MOSS.darkened(0.3), "s": 6.0, "rim": 0.5})
	L.part(root, L.sph(0.35, 10), moss, Vector3(-0.2, 0.62, 0), Vector3.ZERO, Vector3(1.6, 0.35, 0.9))
	mushroom(root, Vector3(-0.45, 0.6, 0.12), 0.45, Color(0.55, 0.5, 1.0), true)
	mushroom(root, Vector3(-0.3, 0.6, -0.12), 0.35, Color(0.55, 0.5, 1.0), true)
	return root



static func glowing_stump() -> Node3D:
	var root: = Node3D.new()
	var bark: = bark_mat()
	L.part(root, L.lathe([Vector2(0.4, 0.0), Vector2(0.32, 0.1), Vector2(0.28, 0.45), Vector2(0.0, 0.45)], 10), bark)
	L.part(root, L.cyl(0.27, 0.27, 0.03, 12), L.mat(Color(0.78, 0.62, 0.42), {"p": L.P_RIBS, "c2": Color(0.6, 0.46, 0.3), "s": 6.0}), Vector3(0, 0.46, 0))
	var gm: = glow_mat(GLOW, 0.7)
	L.part(root, L.sph(0.2, 10), gm, Vector3(0.1, 0.46, 0.05), Vector3.ZERO, Vector3(1.3, 0.35, 1.0))
	L.part(root, L.sph(0.16, 8), gm, Vector3(-0.3, 0.12, 0.2), Vector3.ZERO, Vector3(1.4, 0.5, 1.0))
	L.part(root, L.sph(0.12, 8), gm, Vector3(0.28, 0.08, -0.22), Vector3.ZERO, Vector3(1.4, 0.5, 1.0))

	var fly: = Props.anim(root, Vector3(0, 0.8, 0), "bob", 1.4, 0.1, 0.5)
	for k in 3:
		L.part(fly, L.sph(0.035, 6), glow_mat(Color(1.0, 0.95, 0.4), 1.2), Vector3(cos(k * 2.1) * 0.3, k * 0.08, sin(k * 2.1) * 0.3))
	return root


static func lichen_rock() -> Node3D:
	var root: = Models._scaled(Props.rock(17), 0.85)
	L.part(root, L.sph(0.2, 8), L.mat(Color(0.85, 0.75, 0.25), {"p": L.P_DOTS, "c2": Color(0.7, 0.58, 0.15), "s": 10.0}), Vector3(0.12, 0.32, 0.12), Vector3.ZERO, Vector3(1.4, 0.3, 1.0))
	L.part(root, L.sph(0.16, 8), L.mat(Color(0.95, 0.55, 0.25), {"p": L.P_DOTS, "c2": Color(0.8, 0.4, 0.15), "s": 10.0}), Vector3(-0.18, 0.28, -0.08), Vector3.ZERO, Vector3(1.3, 0.3, 1.1))
	L.part(root, L.sph(0.18, 8), L.mat(Color(0.55, 0.75, 0.6), {"p": L.P_MOTTLE, "c2": Color(0.4, 0.6, 0.45), "s": 8.0}), Vector3(-0.05, 0.36, 0.2), Vector3.ZERO, Vector3(1.2, 0.3, 1.0))
	return root



static func bramble() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "sway", 1.3, 0.04, 0.9)
	var leaf: = L.mat(Color(0.18, 0.36, 0.22), {"p": L.P_MOTTLE, "c2": Color(0.1, 0.24, 0.15), "s": 5.0, "rim": 0.4})
	L.part(b, L.sph(0.36, 10), leaf, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1.1, 0.9, 1.0))
	L.part(b, L.sph(0.24, 8), leaf, Vector3(0.22, 0.48, 0.1))
	L.part(b, L.sph(0.22, 8), leaf, Vector3(-0.22, 0.44, -0.08))
	var thorn: = L.mat(Color(0.5, 0.35, 0.25))
	var r: = RandomNumberGenerator.new()
	r.seed = 3
	for k in 16:
		var d: = Vector3(r.randf_range(-1, 1), r.randf_range(0.0, 1.0), r.randf_range(-1, 1)).normalized()
		var mi: = L.part(b, L.cyl(0.0, 0.025, 0.14, 4), thorn, Vector3(0, 0.34, 0) + d * Vector3(0.42, 0.36, 0.38))
		mi.basis = Basis(Quaternion(Vector3.UP, d))
	var berry: = L.mat(Color(0.92, 0.25, 0.45), {"gloss": 0.6, "rim": 0.5})
	for k in 6:
		var a: = TAU * k / 6.0 + 0.3
		L.part(b, L.sph(0.06, 8), berry, Vector3(cos(a) * 0.36, 0.3 + (k % 3) * 0.12, sin(a) * 0.34))
	return root





static func squirrel_stump() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.3, 0.008)
	var bark: = bark_mat()
	L.part(b, L.lathe([Vector2(0.85, 0.0), Vector2(0.68, 0.15), Vector2(0.58, 0.5), Vector2(0.55, 1.2), Vector2(0.0, 1.2)], 14), bark)
	for k in 4:
		var a: = TAU * k / 4.0 + 0.4
		L.part(b, L.sph(0.22, 8), bark, Vector3(cos(a) * 0.72, 0.06, sin(a) * 0.72), Vector3.ZERO, Vector3(1.4, 0.5, 1.0))

	var cap: = L.mat(Color(0.85, 0.45, 0.2), {"p": L.P_DOTS, "c2": Color(1, 0.95, 0.85), "s": 4.0, "rim": 0.5})
	L.part(b, L.lathe([Vector2(0.9, 0.0), Vector2(0.82, 0.18), Vector2(0.55, 0.42), Vector2(0.0, 0.52)], 18), cap, Vector3(0, 1.15, 0))

	L.part(b, L.cyl(0.26, 0.26, 0.06, 14), Models.planks(Color(0.62, 0.4, 0.22), 5.0), Vector3(0, 0.32, 0.6), Vector3(80, 0, 0))
	L.part(b, L.sph(0.035, 6), L.mat(Models.GOLD, {"gloss": 1.0}), Vector3(0.14, 0.3, 0.65))
	L.part(b, L.cyl(0.13, 0.13, 0.06, 12), glow_mat(Color(1.0, 0.85, 0.4), 0.8), Vector3(0.38, 0.82, 0.43), Vector3(80, 40, 0))
	L.part(b, L.torus(0.12, 0.16), Models.planks(DARKWOOD, 5.0), Vector3(0.38, 0.82, 0.43), Vector3(80, 40, 0))

	for k in 3:
		acorn(b, Vector3(-0.45 + k * 0.12, 0.1, 0.72 - k * 0.04), 0.8)
	return root



static func hedgehog_den() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.6, 0.012)
	var cols: = [Color(0.85, 0.45, 0.18), Color(0.75, 0.3, 0.2), Color(0.9, 0.65, 0.2), Color(0.55, 0.35, 0.2)]
	L.part(b, L.sph(0.72, 14), L.mat(Color(0.7, 0.4, 0.2), {"p": L.P_MOTTLE, "c2": Color(0.5, 0.28, 0.15), "s": 5.0}), Vector3(0, 0.0, -0.05), Vector3.ZERO, Vector3(1.05, 0.85, 1.0))
	var r: = RandomNumberGenerator.new()
	r.seed = 9
	for k in 22:
		var d: = Vector3(r.randf_range(-1, 1), r.randf_range(0.15, 1.0), r.randf_range(-1, 0.6)).normalized()
		var mi: = L.part(b, L.sph(0.13, 6), L.mat(cols[k % 4], {"rim": 0.4}), d * Vector3(0.74, 0.6, 0.7) + Vector3(0, 0, -0.05))
		mi.basis = Basis(Quaternion(Vector3.UP, d)) * Basis.from_scale(Vector3(1.0, 0.25, 1.4))

	L.part(b, L.cyl(0.22, 0.22, 0.06, 12), Models.planks(Color(0.45, 0.55, 0.3), 5.0), Vector3(0, 0.24, 0.62), Vector3(75, 0, 0))
	L.part(b, L.torus(0.2, 0.26), Models.planks(DARKWOOD, 5.0), Vector3(0, 0.24, 0.63), Vector3(75, 0, 0))

	L.part(b, L.cyl(0.02, 0.02, 0.6, 5), L.mat(DARKWOOD), Vector3(0.55, 0.3, 0.55))
	L.part(b, L.sph(0.08, 8), glow_mat(Color(1.0, 0.9, 0.45), 1.0), Vector3(0.55, 0.62, 0.55))

	L.part(b, L.sph(0.12, 10), L.mat(Color(0.95, 0.15, 0.15), {"gloss": 0.8}), Vector3(0.1, 0.66, 0.0))
	return root



static func moose_clearing() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.2, 0.006)
	var logm: = bark_mat()

	for p: Vector3 in [Vector3(-0.85, 0, -0.9), Vector3(0.85, 0, -0.9), Vector3(-0.85, 0, 0.1), Vector3(0.85, 0, 0.1)]:
		var h: = 1.5 if p.z < 0 else 1.15
		L.part(b, L.cyl(0.08, 0.1, h, 8), logm, p + Vector3(0, h * 0.5, 0))
	var moss: = L.mat(MOSS, {"p": L.P_MOTTLE, "c2": MOSS.darkened(0.3), "s": 5.0, "rim": 0.5})
	L.part(b, L.rbox(Vector3(2.1, 0.14, 1.4), 0.05), Models.planks(Color(0.5, 0.36, 0.26), 4.0), Vector3(0, 1.36, -0.4), Vector3(-14, 0, 0))
	L.part(b, L.sph(0.5, 10), moss, Vector3(-0.4, 1.46, -0.45), Vector3(-14, 0, 0), Vector3(1.6, 0.25, 1.1))
	L.part(b, L.sph(0.4, 10), moss, Vector3(0.5, 1.44, -0.3), Vector3(-14, 0, 0), Vector3(1.4, 0.25, 1.0))
	mushroom(b, Vector3(0.6, 1.47, -0.55), 0.5, Color(0.55, 0.5, 1.0), true)

	for k in 4:
		L.part(b, L.cyl(0.08, 0.08, 1.7, 8), logm, Vector3(0, 0.15 + k * 0.17, -0.92), Vector3(0, 0, 90))

	L.part(b, L.rbox(Vector3(0.9, 0.22, 0.35), 0.04), Models.planks(WOOD, 5.0), Vector3(0.0, 0.14, -0.35))
	for k in 3:
		mushroom(b, Vector3(-0.25 + k * 0.25, 0.2, -0.35), 0.35, Color(0.9, 0.25, 0.22))

	for k in 3:
		var x: = -1.2 + k * 0.4 if k < 2 else 1.2
		L.part(b, L.cyl(0.04, 0.05, 0.5, 6), logm, Vector3(x, 0.25, 1.2))
	L.part(b, L.cyl(0.03, 0.03, 0.45, 6), logm, Vector3(-1.0, 0.4, 1.2), Vector3(0, 0, 90))

	L.part(b, L.cyl(0.03, 0.03, 1.1, 6), L.mat(Color(0.25, 0.25, 0.3)), Vector3(1.2, 0.55, 0.9))
	L.part(b, L.rbox(Vector3(0.18, 0.22, 0.18), 0.03), glow_mat(Color(0.65, 0.9, 1.0), 1.0), Vector3(1.2, 1.15, 0.9))
	L.part(b, L.cyl(0.0, 0.14, 0.12, 4), L.mat(Color(0.25, 0.25, 0.3)), Vector3(1.2, 1.32, 0.9), Vector3(0, 45, 0))
	return root
