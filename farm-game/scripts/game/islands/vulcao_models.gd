extends RefCounted


const L = preload("res://scripts/lib.gd")
const Props = preload("res://scripts/props.gd")
const Models = preload("res://scripts/game/models.gd")
const WOOD: = Models.WOOD
const DARKWOOD: = Models.DARKWOOD

const BASALT: = Color(0.27, 0.24, 0.27)
const BASALT2: = Color(0.4, 0.36, 0.38)
const ASH: = Color(0.62, 0.6, 0.62)
const LAVA: = Color(1.0, 0.45, 0.06)
const LAVA2: = Color(1.0, 0.78, 0.18)
const OBSIDIAN: = Color(0.2, 0.14, 0.3)
const SULFUR: = Color(1.0, 0.9, 0.3)
const STEAM: = Color(0.95, 0.94, 0.96)
const WATER: = Color(0.35, 0.82, 0.86)
const CHAR: = Color(0.16, 0.13, 0.13)


static func planks(c: = WOOD, s: = 2.0) -> ShaderMaterial:
	return Models.planks(c, s)


static func make(kind: String, _level: = 1) -> Node3D:
	match kind:
		"obs_basalto": return basalt_columns()
		"obs_rocha_lava": return lava_rock()
		"obs_fumarola": return vent()
		"obs_arvore_carvao": return charred_tree()
		"obs_obsidiana": return obsidian()
		"obs_vulcaozinho": return volcano()
		"ninho_brasa": return ember_nest()
		"fonte_termal": return hot_spring()
		"forja_lava": return lava_forge()
		"charco_magma": return magma_pool()
	return null


static func product(name: String) -> Node3D:
	var n: = Node3D.new()
	match name:
		"pimenta_vulcanica":

			var pm: = L.mat(Color(1.0, 0.3, 0.08), {"gloss": 0.9, "rim": 0.5})
			L.part(n, L.cap(0.08, 0.32), pm, Vector3(0, 0.0, 0), Vector3(0, 0, -20))
			L.part(n, L.cyl(0.0, 0.07, 0.12, 8), pm, Vector3(0.07, -0.19, 0), Vector3(0, 0, 200))
			L.part(n, L.sph(0.05, 8), lava_mat(LAVA2), Vector3(0.09, -0.25, 0))
			L.part(n, L.cyl(0.035, 0.05, 0.08, 6), L.mat(Color(0.3, 0.5, 0.18)), Vector3(-0.05, 0.17, 0), Vector3(0, 0, 25))
			L.part(n, L.sph(0.05, 8), steam_mat(), Vector3(0.16, -0.18, 0.02))
		"batata_cinza":

			var bm: = L.mat(Color(0.82, 0.42, 0.5), {"p": L.P_MOTTLE, "c2": Color(0.55, 0.5, 0.52), "s": 5.0, "rim": 0.45})
			L.part(n, L.sph(0.17, 12), bm, Vector3.ZERO, Vector3(0, 0, 25), Vector3(1.5, 0.85, 0.85))
			L.part(n, L.sph(0.08, 8), L.mat(Color(1.0, 0.78, 0.3), {"emit": 0.2}), Vector3(0.04, 0.1, 0.06), Vector3(0, 0, 25), Vector3(1.6, 0.35, 0.5))
			L.part(n, L.cyl(0.0, 0.03, 0.08, 5), L.mat(Color(0.45, 0.3, 0.3)), Vector3(-0.27, -0.12, 0), Vector3(0, 0, 120))
		"cacau":

			L.part(n, L.sph(0.16, 12), L.mat(Color(0.85, 0.5, 0.18), {"p": L.P_RIBS, "c2": Color(0.62, 0.3, 0.1), "s": 8.0, "gloss": 0.5, "rim": 0.5}), Vector3.ZERO, Vector3(0, 0, 15), Vector3(0.85, 1.55, 0.85))
			L.part(n, L.cyl(0.02, 0.03, 0.08, 5), L.mat(Color(0.4, 0.28, 0.15)), Vector3(-0.07, 0.26, 0), Vector3(0, 0, 15))
		"obsidiana":
			shards(n, Vector3.ZERO, 0.5)
		"ovo_brasa":

			L.part(n, L.sph(0.16, 12), L.mat(Color(1.0, 0.55, 0.15), {"p": L.P_DOTS, "c2": Color(0.85, 0.25, 0.08), "s": 7.0, "gloss": 0.6, "rim": 0.5}), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.3, 1.0))
			L.part(n, L.torus(0.15, 0.17), lava_mat(LAVA2), Vector3(0, 0.03, 0), Vector3(8, 0, 5), Vector3(1.0, 1.0, 1.0))
			L.part(n, L.sph(0.05, 8), steam_mat(), Vector3(0.02, 0.27, 0))
			L.part(n, L.sph(0.035, 8), steam_mat(), Vector3(0.07, 0.34, 0.02))
		"leite_fervido":

			L.part(n, L.cyl(0.13, 0.12, 0.28, 12), L.mat(Color(0.92, 0.3, 0.15), {"p": L.P_STRIPES, "c2": Color(1.0, 0.9, 0.8), "s": 5.0, "gloss": 0.6, "rim": 0.5}), Vector3(0, -0.04, 0))
			L.part(n, L.torus(0.05, 0.09), L.mat(Color(0.92, 0.3, 0.15), {"gloss": 0.6}), Vector3(0.15, -0.03, 0), Vector3(90, 0, 0))
			L.part(n, L.cyl(0.115, 0.115, 0.02, 12), L.mat(Color(1.0, 0.97, 0.9)), Vector3(0, 0.1, 0))
			for k in 3:
				L.part(n, L.sph(0.05 - k * 0.01, 8), steam_mat(), Vector3(sin(k * 2.0) * 0.05, 0.17 + k * 0.08, 0))
		"brasa":

			L.part(n, L.sph(0.16, 8), L.mat(CHAR, {"p": L.P_MOTTLE, "c2": LAVA, "s": 6.0, "rim": 0.5}), Vector3.ZERO, Vector3(20, 30, 0), Vector3(1.2, 0.8, 1.0))
			L.part(n, L.sph(0.1, 8), lava_mat(), Vector3(0.05, 0.07, 0.08), Vector3.ZERO, Vector3(1.2, 0.5, 1.0))
			flame(n, Vector3(0, 0.12, 0), 0.7)
		"vidro_lava":

			L.part(n, L.sph(0.16, 14), L.mat(Color(1.0, 0.62, 0.2), {"gloss": 1.0, "rim": 0.9, "emit": 0.35}), Vector3(0, -0.04, 0))
			L.part(n, L.cyl(0.0, 0.12, 0.22, 14), L.mat(Color(1.0, 0.62, 0.2), {"gloss": 1.0, "rim": 0.9, "emit": 0.35}), Vector3(0, 0.16, 0))
			L.part(n, L.sph(0.04, 8), L.mat(Color(1, 1, 1), {"emit": 0.7}), Vector3(-0.07, 0.02, 0.12))
		"chocolate":

			L.part(n, L.rbox(Vector3(0.42, 0.08, 0.24), 0.02), L.mat(Color(0.42, 0.22, 0.12), {"p": L.P_BRICKS, "c2": Color(0.3, 0.15, 0.08), "s": 4.0, "gloss": 0.6}), Vector3(0, 0, 0), Vector3(0, 20, 10))
			L.part(n, L.rbox(Vector3(0.22, 0.1, 0.26), 0.02), L.mat(Color(0.9, 0.18, 0.12), {"p": L.P_STRIPES, "c2": LAVA2, "s": 5.0}), Vector3(-0.1, -0.005, -0.04), Vector3(0, 20, 10))
			L.part(n, L.cap(0.035, 0.14), L.mat(Color(1.0, 0.3, 0.08), {"gloss": 0.8}), Vector3(0.1, 0.08, 0.04), Vector3(0, 20, 80))
		_:
			n.free()
			return null
	return n



static func rock_mat(c: = BASALT) -> ShaderMaterial:
	return L.mat(c, {"p": L.P_MOTTLE, "c2": c.darkened(0.3), "s": 3.5, "rim": 0.45, "grad": 0.35})


static func lava_mat(c: = LAVA) -> ShaderMaterial:
	return L.mat(c, {"p": L.P_MOTTLE, "c2": Color(0.95, 0.2, 0.02), "s": 4.0, "emit": 0.55, "rim": 0.6, "grad": 0.0})


static func steam_mat() -> ShaderMaterial:
	return L.mat(STEAM, {"rim": 0.6, "emit": 0.25, "grad": 0.1})



static func flame(parent: Node3D, pos: Vector3, s: float) -> void :
	var f: = Props.anim(parent, pos, "breathe", 6.0, 0.12, pos.x * 7.0)
	L.part(f, L.sph(0.09 * s, 10), lava_mat(), Vector3(0, 0.08 * s, 0), Vector3.ZERO, Vector3(1.0, 1.5, 1.0))
	L.part(f, L.cyl(0.0, 0.07 * s, 0.16 * s, 10), lava_mat(), Vector3(0, 0.22 * s, 0))
	L.part(f, L.sph(0.05 * s, 8), L.mat(LAVA2, {"emit": 0.9}), Vector3(0, 0.07 * s, 0.03 * s), Vector3.ZERO, Vector3(1.0, 1.4, 1.0))



static func puff(parent: Node3D, pos: Vector3, s: float, c: = STEAM, phase: = 0.0) -> void :
	var p: = Props.anim(parent, pos, "bob", 1.4, 0.08 * s, phase)
	var m: = L.mat(c, {"rim": 0.6, "emit": 0.2, "grad": 0.1})
	L.part(p, L.sph(0.16 * s, 10), m)
	L.part(p, L.sph(0.12 * s, 8), m, Vector3(0.14 * s, 0.07 * s, 0.02))
	L.part(p, L.sph(0.11 * s, 8), m, Vector3(-0.12 * s, 0.1 * s, -0.03))
	L.part(p, L.sph(0.1 * s, 8), m, Vector3(0.02, 0.18 * s, 0))



static func shards(parent: Node3D, pos: Vector3, s: float) -> void :
	var om: = L.mat(OBSIDIAN, {"gloss": 1.0, "rim": 0.95, "grad": 0.4, "p": L.P_STRIPES, "c2": Color(0.45, 0.3, 0.6), "s": 3.0})
	for sh: Array in [[Vector3(0, 0, 0), 0.9, Vector3(0, 10, 4)], [Vector3(0.22, 0, 0.08), 0.6, Vector3(10, 40, -24)], [Vector3(-0.2, 0, 0.1), 0.55, Vector3(-6, 70, 28)], [Vector3(0.05, 0, -0.2), 0.45, Vector3(-22, 0, -8)]]:
		var h: float = sh[1] * s
		L.part(parent, L.cyl(0.0, 0.16 * s, h, 5), om, pos + (sh[0] as Vector3) * s + Vector3(0, h * 0.45, 0), sh[2])
	L.part(parent, L.cyl(0.0, 0.03 * s, 0.3 * s, 4), L.mat(Color(0.85, 0.75, 1.0), {"emit": 0.5}), pos + Vector3(-0.04 * s, 0.42 * s, 0.09 * s), Vector3(0, 10, 4))




static func basalt_columns() -> Node3D:
	var root: = Node3D.new()
	var top: = L.mat(BASALT2, {"p": L.P_MOTTLE, "c2": ASH, "s": 4.0, "rim": 0.5})
	for c: Array in [[Vector3(0, 0, 0), 1.25, 0.2], [Vector3(0.24, 0, 0.1), 0.85, 0.17], [Vector3(-0.2, 0, 0.16), 0.65, 0.17], [Vector3(0.06, 0, -0.24), 1.0, 0.16], [Vector3(-0.24, 0, -0.14), 0.4, 0.15]]:
		var h: float = c[1]
		var r: float = c[2]
		L.part(root, L.cyl(r, r * 1.02, h, 6), rock_mat(), (c[0] as Vector3) + Vector3(0, h * 0.5, 0), Vector3(0, 15, 0))
		L.part(root, L.cyl(r * 0.96, r, 0.04, 6), top, (c[0] as Vector3) + Vector3(0, h + 0.02, 0), Vector3(0, 15, 0))

	L.part(root, L.sph(0.12, 8), lava_mat(), Vector3(0.12, 0.02, 0.3), Vector3.ZERO, Vector3(1.4, 0.3, 0.6))
	return root



static func lava_rock() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 2.2, 0.015)
	L.part(b, L.sph(0.34, 9), lava_mat(), Vector3(0, 0.2, 0), Vector3(10, 20, 0), Vector3(1.05, 0.72, 0.95))
	var rm: = rock_mat()
	for p: Array in [[Vector3(-0.1, 0.24, 0.05), 0.26], [Vector3(0.15, 0.22, -0.06), 0.24], [Vector3(0.02, 0.33, -0.12), 0.2], [Vector3(0.05, 0.18, 0.2), 0.2]]:
		L.part(b, L.sph(p[1], 7), rm, p[0], Vector3(15, 40, 10), Vector3(1.1, 0.8, 1.0))
	L.part(root, L.sph(0.1, 6), rock_mat(BASALT2), Vector3(0.32, 0.04, 0.22), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
	return root



static func vent() -> Node3D:
	var root: = Node3D.new()
	L.part(root, L.lathe([Vector2(0.46, 0.0), Vector2(0.38, 0.18), Vector2(0.16, 0.36), Vector2(0.1, 0.34), Vector2(0.0, 0.26)], 12), rock_mat(BASALT2))
	L.part(root, L.torus(0.1, 0.17), L.mat(SULFUR, {"p": L.P_MOTTLE, "c2": Color(0.9, 0.7, 0.2), "s": 6.0, "rim": 0.5}), Vector3(0, 0.35, 0))
	L.part(root, L.cyl(0.1, 0.1, 0.02, 10), L.mat(Color(0.12, 0.08, 0.08)), Vector3(0, 0.36, 0))
	for k in 3:
		var a: = k * 2.1
		L.part(root, L.sph(0.07, 6), L.mat(SULFUR, {"rim": 0.5}), Vector3(cos(a) * 0.3, 0.12, sin(a) * 0.3), Vector3.ZERO, Vector3(1.0, 0.5, 1.0))
	puff(root, Vector3(0, 0.6, 0), 0.9, STEAM, 0.0)
	puff(root, Vector3(0.08, 0.98, -0.04), 0.7, STEAM, 1.7)
	puff(root, Vector3(-0.04, 1.3, 0.04), 0.5, STEAM, 3.1)
	return root



static func charred_tree() -> Node3D:
	var root: = Node3D.new()
	var bark: = L.mat(CHAR, {"p": L.P_RIBS, "c2": Color(0.3, 0.24, 0.22), "s": 7.0, "rim": 0.45})
	L.part(root, L.sph(0.32, 10), L.mat(ASH, {"p": L.P_MOTTLE, "c2": ASH.darkened(0.2), "s": 5.0}), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.2, 0.25, 1.1))
	var t: = L.pivot(root, Vector3.ZERO, Vector3(0, 0, 6))
	L.part(t, L.cyl(0.08, 0.14, 1.15, 7), bark, Vector3(0, 0.57, 0))
	for br: Array in [[Vector3(0, 0.75, 0), Vector3(0, 0, -50), 0.5], [Vector3(0, 0.95, 0), Vector3(30, 0, 45), 0.42], [Vector3(0, 1.1, 0), Vector3(-35, 0, -20), 0.36], [Vector3(0, 0.55, 0), Vector3(-10, 0, 60), 0.3]]:
		var p: = L.pivot(t, br[0], br[1])
		var ln: float = br[2]
		L.part(p, L.cyl(0.02, 0.05, ln, 5), bark, Vector3(0, ln * 0.5, 0))
		L.part(p, L.sph(0.035, 6), lava_mat(), Vector3(0, ln, 0))

	L.part(t, L.sph(0.05, 6), lava_mat(), Vector3(0.0, 0.35, 0.11), Vector3.ZERO, Vector3(0.7, 1.6, 0.5))
	puff(t, Vector3(0.05, 1.35, 0), 0.4, ASH, 0.8)
	return root



static func obsidian() -> Node3D:
	var root: = Node3D.new()
	L.part(root, L.sph(0.3, 8), rock_mat(), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1.2, 0.35, 1.1))
	shards(root, Vector3(0, 0.04, 0), 1.0)
	return root



static func volcano() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 0.9, 0.01)
	L.part(b, L.lathe([Vector2(1.45, 0.0), Vector2(1.3, 0.3), Vector2(0.9, 0.9), Vector2(0.55, 1.55), Vector2(0.48, 1.62), Vector2(0.38, 1.5), Vector2(0.0, 1.45)], 14), 
		L.mat(BASALT, {"p": L.P_MOTTLE, "c2": BASALT2, "s": 2.5, "rim": 0.45, "grad": 0.4}))

	L.part(b, L.cyl(0.4, 0.4, 0.06, 14), lava_mat(), Vector3(0, 1.5, 0))
	for k in 3:
		var a: = k * 2.3
		var bub: = Props.anim(b, Vector3(cos(a) * 0.18, 1.55, sin(a) * 0.18), "bob", 3.0 + k, 0.05, k * 1.3)
		L.part(bub, L.sph(0.07, 8), lava_mat(LAVA2))

	for side: Array in [[30.0, 0.0], [160.0, 0.3]]:
		var p: = L.pivot(b, Vector3.ZERO, Vector3(0, side[0], 0))
		L.part(p, L.sph(0.2, 8), lava_mat(), Vector3(0.62, 1.32, 0), Vector3(0, 0, 50), Vector3(1.0, 0.25, 0.8))
		L.part(p, L.sph(0.22, 8), lava_mat(), Vector3(0.95, 0.85, 0.05), Vector3(0, 0, 45), Vector3(1.4, 0.22, 0.7))
		L.part(p, L.sph(0.24, 8), lava_mat(), Vector3(1.28, 0.32, 0.1), Vector3(0, 0, 38), Vector3(1.0, 0.22, 0.8))
		L.part(p, L.sph(0.3, 8), lava_mat(), Vector3(1.48, 0.03, 0.12), Vector3.ZERO, Vector3(1.1, 0.12, 1.0))

	L.part(root, L.sph(0.22, 7), rock_mat(BASALT2), Vector3(-1.2, 0.08, 0.9), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
	L.part(root, L.sph(0.15, 7), rock_mat(), Vector3(1.1, 0.06, -1.05), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
	puff(root, Vector3(0, 1.95, 0), 1.4, ASH, 0.0)
	puff(root, Vector3(0.2, 2.5, -0.1), 1.1, ASH.darkened(0.15), 1.5)
	puff(root, Vector3(0.45, 2.95, -0.05), 0.8, ASH.darkened(0.25), 2.7)
	return root




static func ember_nest() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.4, 0.008)
	var twig: = L.mat(Color(0.32, 0.22, 0.17), {"p": L.P_STRAW, "c2": CHAR, "s": 5.0, "rim": 0.4})
	var twig2: = L.mat(Color(0.45, 0.3, 0.2), {"p": L.P_STRAW, "c2": CHAR, "s": 5.0, "rim": 0.4})
	var c: = Vector3(-0.2, 0, 0.15)
	L.part(b, L.cyl(1.0, 1.05, 0.12, 16), rock_mat(), c + Vector3(0, 0.06, 0))
	for k in 3:
		L.part(b, L.torus(0.72 - k * 0.04, 1.08 - k * 0.06), twig if k % 2 == 0 else twig2, c + Vector3(0, 0.16 + k * 0.13, 0), Vector3(0, k * 30, 0), Vector3(1.0, 1.4, 1.0))

	L.part(b, L.cyl(0.78, 0.78, 0.08, 14), lava_mat(), c + Vector3(0, 0.2, 0))
	var em: = L.mat(Color(1.0, 0.55, 0.15), {"p": L.P_DOTS, "c2": Color(0.85, 0.25, 0.08), "s": 7.0, "gloss": 0.6, "rim": 0.5})
	for k in 3:
		var a: = TAU * k / 3.0 + 0.4
		L.part(b, L.sph(0.14, 10), em, c + Vector3(cos(a) * 0.3, 0.36, sin(a) * 0.3), Vector3(10, 0, 15), Vector3(1.0, 1.3, 1.0))

	var pc: = Vector3(1.05, 0, -0.95)
	L.part(b, L.cyl(0.14, 0.17, 1.3, 6), rock_mat(), pc + Vector3(0, 0.65, 0))
	L.part(b, L.rbox(Vector3(0.9, 0.08, 0.12), 0.03), planks(DARKWOOD), pc + Vector3(-0.15, 1.2, 0), Vector3(0, 45, 0))
	flame(b, pc + Vector3(0, 1.3, 0), 1.2)
	for k in 2:
		flame(b, Vector3(-1.25 + k * 2.4, 0.0, 1.25 - k * 0.1), 0.9)
		L.part(b, L.sph(0.16, 7), rock_mat(BASALT2), Vector3(-1.25 + k * 2.4, 0.04, 1.25 - k * 0.1), Vector3.ZERO, Vector3(1.0, 0.5, 1.0))

	L.part(b, L.cyl(0.03, 0.03, 0.7, 6), L.mat(DARKWOOD), Vector3(-1.3, 0.35, -1.1))
	L.part(b, L.rbox(Vector3(0.5, 0.32, 0.05), 0.04), planks(WOOD, 5.0), Vector3(-1.3, 0.75, -1.1), Vector3(0, 35, -4))
	L.part(b, L.cyl(0.11, 0.11, 0.02, 10), L.mat(Color(1, 1, 1)), Vector3(-1.28, 0.75, -1.07), Vector3(90, 35, 0))
	L.part(b, L.cyl(0.05, 0.05, 0.03, 10), L.mat(Color(1.0, 0.75, 0.1)), Vector3(-1.27, 0.75, -1.06), Vector3(90, 35, 0))
	return root



static func hot_spring() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.2, 0.006)
	var c: = Vector3(-0.25, 0, 0.2)
	L.part(b, L.lathe([Vector2(1.2, 0.0), Vector2(1.18, 0.3), Vector2(1.0, 0.36), Vector2(0.92, 0.18), Vector2(0.0, 0.18)], 16), rock_mat(BASALT2), c)
	for k in 9:
		var a: = TAU * k / 9.0
		L.part(b, L.sph(0.2, 7), rock_mat(BASALT if k % 2 == 0 else BASALT2), c + Vector3(cos(a) * 1.08, 0.3, sin(a) * 1.08), Vector3(0, k * 40, 0), Vector3(1.2, 0.6, 1.0))
	L.part(b, L.cyl(0.95, 0.95, 0.04, 16), L.mat(WATER, {"gloss": 1.0, "rim": 0.6, "emit": 0.1}), c + Vector3(0, 0.3, 0))
	puff(b, c + Vector3(-0.3, 0.7, 0.1), 1.0, STEAM, 0.0)
	puff(b, c + Vector3(0.35, 0.95, -0.2), 0.8, STEAM, 1.6)
	puff(b, c + Vector3(0.0, 1.3, 0.2), 0.6, STEAM, 2.9)

	var duck: = Props.anim(b, c + Vector3(0.35, 0.35, 0.4), "bob", 1.6, 0.03)
	var yel: = L.mat(Color(1.0, 0.85, 0.15), {"gloss": 0.6, "rim": 0.5})
	L.part(duck, L.sph(0.12, 10), yel, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.75, 1.25))
	L.part(duck, L.sph(0.08, 10), yel, Vector3(0, 0.12, 0.08))
	L.part(duck, L.sph(0.04, 8), L.mat(Color(1.0, 0.45, 0.1)), Vector3(0, 0.11, 0.16), Vector3.ZERO, Vector3(1.0, 0.5, 1.2))

	for sx in [-1, 1]:
		L.part(b, L.cyl(0.03, 0.03, 0.95, 6), planks(DARKWOOD), Vector3(1.15, 0.47, -0.5 + sx * 0.45))
	L.part(b, L.cyl(0.015, 0.015, 0.95, 4), L.mat(DARKWOOD), Vector3(1.15, 0.92, -0.5), Vector3(90, 0, 0))
	L.part(b, L.cloth(0.55, 0.45), L.mat(Color(0.95, 0.3, 0.3), {"p": L.P_STRIPES, "c2": Color(1, 1, 1), "s": 6.0, "flag": 0.12}), Vector3(1.15, 0.68, -0.5), Vector3(0, 90, 0))

	L.part(b, L.cyl(0.16, 0.13, 0.24, 10), planks(WOOD, 6.0), Vector3(-1.25, 0.12, -1.15))
	L.part(b, L.torus(0.15, 0.17), L.mat(Color(0.55, 0.55, 0.6), {"gloss": 0.6}), Vector3(-1.25, 0.2, -1.15))
	return root



static func lava_forge() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.6, 0.006)

	var fc: = Vector3(-0.45, 0, -0.45)
	L.part(b, L.rbox(Vector3(1.5, 1.2, 1.3), 0.12), L.mat(BASALT, {"p": L.P_BRICKS, "c2": BASALT2, "s": 3.0, "rim": 0.45, "grad": 0.35}), fc + Vector3(0, 0.6, 0))
	L.part(b, L.lathe([Vector2(0.75, 0.0), Vector2(0.5, 0.45), Vector2(0.3, 0.55), Vector2(0.0, 0.55)], 8, false), L.mat(BASALT2, {"p": L.P_BRICKS, "c2": BASALT, "s": 3.0, "rim": 0.45}), fc + Vector3(0, 1.2, 0))
	L.part(b, L.cyl(0.2, 0.24, 0.9, 8), L.mat(BASALT, {"p": L.P_BRICKS, "c2": BASALT2, "s": 3.0, "rim": 0.45}), fc + Vector3(0.15, 2.0, -0.1))
	puff(b, fc + Vector3(0.15, 2.65, -0.1), 0.9, ASH, 0.0)
	puff(b, fc + Vector3(0.35, 3.1, -0.15), 0.7, ASH.darkened(0.15), 1.9)

	L.part(b, L.prism([Vector2(-0.38, 0), Vector2(0.38, 0), Vector2(0.38, 0.42), Vector2(0, 0.62), Vector2(-0.38, 0.42)], 0.06), L.mat(Color(0.1, 0.06, 0.06)), fc + Vector3(0, 0.15, 0.66))
	L.part(b, L.prism([Vector2(-0.3, 0), Vector2(0.3, 0), Vector2(0.3, 0.36), Vector2(0, 0.52), Vector2(-0.3, 0.36)], 0.08), lava_mat(), fc + Vector3(0, 0.18, 0.67))
	flame(b, fc + Vector3(-0.1, 0.18, 0.72), 1.0)
	flame(b, fc + Vector3(0.14, 0.18, 0.72), 0.8)

	L.part(b, L.rbox(Vector3(0.3, 0.14, 1.0), 0.04), rock_mat(BASALT2), fc + Vector3(0.95, 0.07, 0.4), Vector3(0, 0, 0))
	L.part(b, L.rbox(Vector3(0.18, 0.04, 0.92), 0.02), lava_mat(), fc + Vector3(0.95, 0.14, 0.4))

	var ac: = Vector3(0.75, 0, 0.85)
	L.part(b, L.cyl(0.22, 0.26, 0.42, 10), planks(DARKWOOD, 3.0), ac + Vector3(0, 0.21, 0))
	var iron: = L.mat(Color(0.32, 0.32, 0.36), {"gloss": 0.9, "rim": 0.6})
	L.part(b, L.rbox(Vector3(0.22, 0.16, 0.2), 0.02), iron, ac + Vector3(0, 0.5, 0))
	L.part(b, L.rbox(Vector3(0.48, 0.1, 0.22), 0.03), iron, ac + Vector3(0.04, 0.62, 0))
	L.part(b, L.cyl(0.0, 0.09, 0.22, 8), iron, ac + Vector3(0.36, 0.62, 0), Vector3(0, 0, 90), Vector3(1.0, 1.0, 0.7))

	L.part(b, L.rbox(Vector3(0.24, 0.04, 0.05), 0.01), lava_mat(), ac + Vector3(-0.03, 0.69, 0.02), Vector3(0, 20, 0))
	L.part(b, L.cyl(0.02, 0.02, 0.36, 5), planks(WOOD), ac + Vector3(0.0, 0.74, -0.18), Vector3(0, 0, 80))
	L.part(b, L.rbox(Vector3(0.1, 0.1, 0.12), 0.02), iron, ac + Vector3(-0.17, 0.77, -0.18))

	var fl: = L.pivot(b, Vector3(-1.2, 0.25, 0.55), Vector3(0, 40, 0))
	L.part(fl, L.sph(0.26, 10), L.mat(Color(0.6, 0.36, 0.2), {"p": L.P_RIBS, "c2": Color(0.42, 0.24, 0.12), "s": 6.0, "rim": 0.4}), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.5, 1.3))
	L.part(fl, L.cyl(0.03, 0.06, 0.3, 6), iron, Vector3(0, 0, 0.42), Vector3(90, 0, 0))
	L.part(fl, L.cyl(0.02, 0.02, 0.3, 5), planks(WOOD), Vector3(0, 0.08, -0.45), Vector3(90, 0, 0))

	L.part(b, L.cyl(0.03, 0.03, 0.7, 6), L.mat(DARKWOOD), Vector3(1.3, 0.35, -1.2))
	L.part(b, L.rbox(Vector3(0.5, 0.3, 0.05), 0.04), planks(WOOD, 5.0), Vector3(1.3, 0.75, -1.2), Vector3(0, -30, 4))
	return root



static func magma_pool() -> Node3D:
	var root: = Node3D.new()
	L.part(root, L.lathe([Vector2(0.95, 0.0), Vector2(0.92, 0.2), Vector2(0.78, 0.26), Vector2(0.72, 0.12), Vector2(0.0, 0.12)], 14), rock_mat(BASALT))
	for k in 8:
		var a: = TAU * k / 8.0
		L.part(root, L.sph(0.15, 7), rock_mat(BASALT2 if k % 3 == 0 else BASALT), Vector3(cos(a) * 0.86, 0.2, sin(a) * 0.86), Vector3(0, k * 50, 0), Vector3(1.3, 0.6, 1.0))
	var lv: = Props.anim(root, Vector3(0, 0.17, 0), "breathe", 1.8, 0.03)
	L.part(lv, L.cyl(0.74, 0.74, 0.06, 14), lava_mat())
	for k in 4:
		var a: = k * 1.7
		var bub: = Props.anim(root, Vector3(cos(a) * 0.35, 0.22, sin(a) * 0.35), "bob", 2.5 + k * 0.7, 0.05, k * 1.1)
		L.part(bub, L.sph(0.07 - k * 0.008, 8), lava_mat(LAVA2), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.7, 1.0))

	L.part(root, L.torus(0.1, 0.18), L.mat(Color(1.0, 1.0, 1.0), {"p": L.P_STRIPES, "c2": Color(0.9, 0.2, 0.15), "s": 4.0, "rim": 0.5}), Vector3(-0.3, 0.22, -0.25), Vector3(8, 0, 6))

	L.part(root, L.cyl(0.025, 0.025, 0.6, 6), L.mat(DARKWOOD), Vector3(0.72, 0.3, 0.72))
	L.part(root, L.rbox(Vector3(0.4, 0.26, 0.04), 0.03), planks(WOOD, 5.0), Vector3(0.72, 0.62, 0.72), Vector3(0, 45, -5))
	L.part(root, L.cyl(0.08, 0.08, 0.02, 10), L.mat(Color(0.9, 0.2, 0.15)), Vector3(0.735, 0.62, 0.735), Vector3(90, 45, 0))
	L.part(root, L.rbox(Vector3(0.18, 0.03, 0.01), 0.005), L.mat(Color(1, 1, 1)), Vector3(0.745, 0.62, 0.745), Vector3(0, 45, 45))
	return root
