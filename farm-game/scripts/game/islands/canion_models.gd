extends RefCounted



const L = preload("res://scripts/lib.gd")
const Props = preload("res://scripts/props.gd")
const Models = preload("res://scripts/game/models.gd")
const WOOD: = Models.WOOD
const DARKWOOD: = Models.DARKWOOD

const SAND: = Color(0.93, 0.72, 0.45)
const ROCK: = Color(0.86, 0.48, 0.28)
const ROCK2: = Color(0.7, 0.32, 0.2)
const CREAMROCK: = Color(0.98, 0.84, 0.62)
const CACTUS: = Color(0.32, 0.62, 0.34)
const BONE: = Color(0.98, 0.95, 0.86)
const WATER: = Color(0.25, 0.68, 0.85)


static func planks(c: = WOOD, s: = 2.0) -> ShaderMaterial:
	return Models.planks(c, s)


static func make(kind: String, _level: = 1) -> Node3D:
	match kind:
		"obs_cacto": return cactus()
		"obs_arenito": return striped_rock()
		"obs_cranio": return skull()
		"obs_rolador": return tumbleweed()
		"obs_mesa": return mesa()
		"oasis": return oasis()
		"toca_pedra": return stone_burrow()
		"pedra_sol": return sun_rock()
	return null


static func product(name: String) -> Node3D:
	var n: = Node3D.new()
	match name:
		"figo":

			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.13, -0.17), Vector2(0.17, -0.02), Vector2(0.12, 0.14), Vector2(0.06, 0.2), Vector2(0.0, 0.21)], 12), L.mat(Color(0.88, 0.22, 0.48), {"p": L.P_DOTS, "c2": Color(1.0, 0.85, 0.5), "s": 10.0, "gloss": 0.5, "rim": 0.5}))
			L.part(n, L.cyl(0.05, 0.03, 0.04, 8), L.mat(Color(0.5, 0.75, 0.3)), Vector3(0, 0.22, 0))
		"babosa":
			var g: = L.mat(Color(0.55, 0.78, 0.55), {"p": L.P_DOTS, "c2": Color(0.85, 0.95, 0.85), "s": 8.0, "rim": 0.5})
			for k in 6:
				var a: = TAU * k / 6.0
				L.part(n, L.cyl(0.0, 0.07, 0.38, 6), g, Vector3(cos(a) * 0.08, 0.0, sin(a) * 0.08), Vector3(0, - rad_to_deg(a), -28 + (k % 2) * 10), Vector3(1.0, 1.0, 0.45))
			L.part(n, L.cyl(0.0, 0.07, 0.4, 6), g, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
		"tamara":
			var dm: = L.mat(Color(0.58, 0.32, 0.14), {"gloss": 0.9, "rim": 0.4})
			L.part(n, L.cyl(0.015, 0.015, 0.36, 5), L.mat(Color(0.85, 0.65, 0.3)), Vector3(0, 0.05, 0), Vector3(0, 0, 15))
			for k in 5:
				var a: = k * 1.3
				L.part(n, L.sph(0.07, 8), dm, Vector3(cos(a) * 0.08, -0.06 + k * 0.05, sin(a) * 0.08), Vector3(0, 0, 20), Vector3(0.8, 1.35, 0.8))
		"pimenta_dragao":

			var pm: = L.mat(Color(1.0, 0.36, 0.06), {"gloss": 0.9, "rim": 0.5})
			L.part(n, L.cap(0.07, 0.3), pm, Vector3(0, 0.0, 0), Vector3(0, 0, 25))
			L.part(n, L.cyl(0.0, 0.06, 0.12, 8), pm, Vector3(-0.08, -0.17, 0), Vector3(0, 0, 160))
			L.part(n, L.cyl(0.03, 0.04, 0.08, 6), L.mat(Color(0.3, 0.6, 0.2)), Vector3(0.07, 0.15, 0), Vector3(0, 0, -30))
			L.part(n, L.sph(0.06, 8), L.mat(Color(1.0, 0.85, 0.2), {"emit": 0.8}), Vector3(-0.13, -0.24, 0), Vector3.ZERO, Vector3(1.0, 1.6, 1.0))
		"leite_camelo":

			L.part(n, L.sph(0.18, 12), L.mat(Color(0.98, 0.92, 0.8), {"gloss": 0.5, "rim": 0.5}), Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(1.0, 1.1, 0.6))
			L.part(n, L.torus(0.17, 0.2), L.mat(Color(0.6, 0.38, 0.2)), Vector3(0, -0.02, 0), Vector3(90, 0, 0), Vector3(1.0, 1.0, 1.1))
			L.part(n, L.cyl(0.04, 0.05, 0.1, 8), L.mat(Color(0.6, 0.38, 0.2)), Vector3(0, 0.2, 0))
			L.part(n, L.cyl(0.06, 0.06, 0.04, 8), L.mat(Color(0.86, 0.66, 0.42)), Vector3(0, 0.26, 0))
		"escama":
			L.part(n, L.sph(0.2, 12), L.mat(Color(0.3, 0.8, 0.75), {"gloss": 1.0, "rim": 0.9, "emit": 0.15, "p": L.P_RIBS, "c2": Color(0.55, 0.45, 0.95), "s": 5.0}), Vector3.ZERO, Vector3(0, 0, 20), Vector3(0.8, 1.1, 0.22))
		"pepita":
			var gm: = L.mat(Color(1.0, 0.8, 0.2), {"gloss": 1.0, "rim": 0.7, "emit": 0.15})
			L.part(n, L.sph(0.15, 8), gm, Vector3.ZERO, Vector3(20, 30, 0), Vector3(1.2, 0.8, 1.0))
			L.part(n, L.sph(0.1, 7), gm, Vector3(0.1, 0.06, 0.03), Vector3(0, 40, 30))
			L.part(n, L.sph(0.08, 6), gm, Vector3(-0.1, 0.05, -0.04))
		"geleia_figo":
			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.15, -0.2), Vector2(0.16, 0.08), Vector2(0.11, 0.14), Vector2(0.0, 0.14)], 10), L.mat(Color(0.75, 0.12, 0.4), {"gloss": 1.0, "rim": 0.5}))
			L.part(n, L.cyl(0.12, 0.12, 0.06, 10), L.mat(Color(0.95, 0.9, 0.8), {"p": L.P_STRIPES, "c2": Color(0.88, 0.22, 0.48), "s": 8.0}), Vector3(0, 0.18, 0))
		"queijo_camelo":
			L.part(n, L.cyl(0.22, 0.22, 0.16, 14), L.mat(Color(0.96, 0.84, 0.6), {"p": L.P_DOTS, "c2": Color(0.86, 0.7, 0.45), "s": 7.0}))
			L.part(n, L.sph(0.08, 8), L.mat(Color(0.96, 0.84, 0.6)), Vector3(-0.06, 0.1, 0), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
			L.part(n, L.sph(0.08, 8), L.mat(Color(0.96, 0.84, 0.6)), Vector3(0.08, 0.1, 0), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
		_:
			n.free()
			return null
	return n


static func _rock_mat(c: = ROCK) -> ShaderMaterial:
	return L.mat(c, {"p": L.P_MOTTLE, "c2": c.darkened(0.2), "s": 3.0, "rim": 0.4, "grad": 0.35})



static func cactus() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "sway", 0.9, 0.025, 0.5)
	var cm: = L.mat(CACTUS, {"p": L.P_RIBS, "c2": CACTUS.darkened(0.3), "s": 7.0, "rim": 0.5})
	L.part(b, L.cap(0.2, 1.55), cm, Vector3(0, 0.75, 0))

	for arm: Array in [[1, 0.75, 0.5], [-1, 0.5, 0.35]]:
		var sx: int = arm[0]
		var y0: float = arm[1]
		var h: float = arm[2]
		L.part(b, L.cap(0.11, 0.34), cm, Vector3(sx * 0.24, y0, 0.0), Vector3(0, 0, 90))
		L.part(b, L.cap(0.11, h), cm, Vector3(sx * 0.36, y0 + h * 0.4, 0.0))
	var spine: = L.mat(Color(1.0, 0.96, 0.8))
	for k in 10:
		var a: = k * 2.4
		L.part(b, L.cyl(0.0, 0.012, 0.07, 3), spine, Vector3(cos(a) * 0.2, 0.25 + k * 0.11, sin(a) * 0.2), Vector3(0, - rad_to_deg(a), 90))

	var fl: = L.mat(Color(1.0, 0.45, 0.6), {"rim": 0.6})
	for k in 5:
		var a: = TAU * k / 5.0
		L.part(b, L.sph(0.06, 6), fl, Vector3(cos(a) * 0.06, 1.55, sin(a) * 0.06), Vector3.ZERO, Vector3(1.0, 0.5, 1.0))
	L.part(b, L.sph(0.04, 6), L.mat(Color(1.0, 0.85, 0.2)), Vector3(0, 1.58, 0))

	L.part(root, L.sph(0.12, 6), _rock_mat(), Vector3(0.22, 0.03, 0.2), Vector3.ZERO, Vector3(1.2, 0.6, 1.0))
	return root



static func striped_rock() -> Node3D:
	var root: = Node3D.new()
	var cols: = [ROCK2, ROCK, CREAMROCK, ROCK, ROCK2.lightened(0.1)]
	var y: = 0.0
	for i in 5:
		var w: = 0.44 - i * 0.045
		var h: = 0.12 + (i % 2) * 0.04
		L.part(root, L.cyl(w * 0.92, w, h, 9), L.mat(cols[i], {"p": L.P_MOTTLE, "c2": (cols[i] as Color).darkened(0.15), "s": 4.0, "rim": 0.35}), Vector3(sin(i * 1.7) * 0.04, y + h * 0.5, cos(i * 2.3) * 0.04), Vector3(sin(i) * 4.0, i * 20.0, cos(i) * 4.0))
		y += h
	L.part(root, L.sph(0.12, 6), _rock_mat(ROCK2), Vector3(-0.32, 0.04, 0.25), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
	return root



static func skull() -> Node3D:
	var root: = Node3D.new()
	var bone: = L.mat(BONE, {"rim": 0.5, "grad": 0.3})
	var hole: = L.mat(Color(0.2, 0.12, 0.1))
	var s: = L.pivot(root, Vector3(0, 0.0, 0), Vector3(-12, 25, 0))
	L.part(s, L.sph(0.24, 12), bone, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3(1.0, 0.85, 0.9))
	L.part(s, L.sph(0.17, 10), bone, Vector3(0, 0.12, 0.25), Vector3.ZERO, Vector3(0.75, 0.7, 1.3))
	for sx in [-1, 1]:
		L.part(s, L.sph(0.07, 8), hole, Vector3(sx * 0.11, 0.25, 0.17), Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
		L.part(s, L.sph(0.025, 6), hole, Vector3(sx * 0.05, 0.1, 0.46))

		L.part(s, L.cyl(0.04, 0.06, 0.3, 8), bone, Vector3(sx * 0.32, 0.3, 0.0), Vector3(0, 0, sx * 80))
		L.part(s, L.cyl(0.0, 0.04, 0.25, 8), L.mat(Color(0.9, 0.84, 0.7), {"rim": 0.5}), Vector3(sx * 0.48, 0.42, 0.0), Vector3(0, 0, sx * 20))

	var liz: = L.mat(Color(0.35, 0.7, 0.45), {"rim": 0.5})
	L.part(s, L.cap(0.035, 0.22), liz, Vector3(0.02, 0.4, -0.02), Vector3(90, 0, 20))
	L.part(s, L.cyl(0.0, 0.02, 0.18, 5), liz, Vector3(-0.04, 0.39, -0.17), Vector3(-90, 0, 20))
	L.part(root, L.sph(0.1, 6), _rock_mat(), Vector3(-0.3, 0.03, 0.25), Vector3.ZERO, Vector3(1.0, 0.5, 1.0))
	return root



static func tumbleweed() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3(0, 0.36, 0), "spin", 0.6, 0.15)
	var twig: = L.mat(Color(0.72, 0.55, 0.32), {"rim": 0.4})
	var twig2: = L.mat(Color(0.58, 0.42, 0.24), {"rim": 0.4})
	var r: = RandomNumberGenerator.new()
	r.seed = 77
	for k in 9:
		L.part(b, L.torus(0.27 + r.randf() * 0.06, 0.3 + r.randf() * 0.06), twig if k % 2 == 0 else twig2, Vector3(r.randf_range(-0.04, 0.04), r.randf_range(-0.04, 0.04), 0), Vector3(r.randf() * 180, r.randf() * 180, r.randf() * 180))
	L.part(b, L.sph(0.16, 8), L.mat(Color(0.6, 0.45, 0.25), {"p": L.P_STRAW, "c2": Color(0.45, 0.32, 0.18), "s": 4.0}))

	L.part(root, L.sph(0.3, 10), L.mat(SAND.darkened(0.15)), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.0, 0.05, 1.0))
	return root



static func mesa() -> Node3D:
	var root: = Node3D.new()
	var cols: = [ROCK2, ROCK, CREAMROCK, ROCK]
	var y: = 0.0
	for i in 4:
		var w: = 0.9 - i * 0.1
		var h: = 0.22
		L.part(root, L.cyl(w * 0.94, w, h, 10), L.mat(cols[i], {"p": L.P_MOTTLE, "c2": (cols[i] as Color).darkened(0.15), "s": 3.0, "rim": 0.35}), Vector3(0.05 * sin(i * 2.0), y + h * 0.5, 0.05 * cos(i * 1.4)), Vector3(0, i * 25.0, 0), Vector3(1.0, 1.0, 0.85))
		y += h

	L.part(root, L.cyl(0.12, 0.2, 0.5, 8), L.mat(CREAMROCK, {"p": L.P_MOTTLE, "c2": ROCK, "s": 3.0}), Vector3(0.25, y + 0.25, -0.1))
	L.part(root, L.sph(0.28, 9), _rock_mat(ROCK2), Vector3(0.25, y + 0.58, -0.1), Vector3(10, 20, 0), Vector3(1.3, 0.6, 1.1))

	L.part(root, L.sph(0.18, 7), _rock_mat(), Vector3(-0.7, 0.06, 0.55), Vector3.ZERO, Vector3(1.0, 0.6, 1.2))
	L.part(root, L.sph(0.12, 7), _rock_mat(ROCK2), Vector3(0.75, 0.04, 0.6), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
	return root



static func palm(h: = 1.8, lean: = 12.0) -> Node3D:
	var root: = Node3D.new()
	var trunk: = L.mat(Color(0.62, 0.45, 0.28), {"p": L.P_RIBS, "c2": Color(0.45, 0.32, 0.2), "s": 9.0})
	var t: = L.pivot(root, Vector3.ZERO, Vector3(0, 0, lean))
	L.part(t, L.cyl(0.09, 0.14, h, 8), trunk, Vector3(0, h * 0.5, 0))
	var top: = Props.anim(t, Vector3(0, h, 0), "sway", 1.1, 0.05, lean)
	var leaf: = L.mat(Color(0.35, 0.68, 0.28), {"rim": 0.45, "wind": 0.04})
	for k in 7:
		var a: = TAU * k / 7.0
		var f: = L.pivot(top, Vector3.ZERO, Vector3(0, - rad_to_deg(a), 0))
		L.part(f, L.sph(0.4, 8), leaf, Vector3(0.38, -0.08, 0), Vector3(0, 0, -25), Vector3(1.0, 0.07, 0.28))
		L.part(f, L.sph(0.28, 8), leaf, Vector3(0.72, -0.28, 0), Vector3(0, 0, -50), Vector3(1.0, 0.07, 0.22))
	for k in 4:
		L.part(top, L.sph(0.07, 8), L.mat(Color(0.58, 0.32, 0.14), {"gloss": 0.7}), Vector3(cos(k * 1.6) * 0.1, -0.12, sin(k * 1.6) * 0.1), Vector3.ZERO, Vector3(0.8, 1.3, 0.8))
	return root



static func oasis() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.3, 0.006)

	L.part(b, L.lathe([Vector2(1.25, 0.0), Vector2(1.2, 0.1), Vector2(1.0, 0.13), Vector2(0.95, 0.04), Vector2(0.0, 0.04)], 18), L.mat(CREAMROCK, {"p": L.P_MOTTLE, "c2": SAND, "s": 4.0}), Vector3(-0.45, 0, 0.45))
	L.part(b, L.cyl(1.0, 1.0, 0.04, 18), L.mat(WATER, {"gloss": 1.0, "rim": 0.5}), Vector3(-0.45, 0.07, 0.45))
	L.part(b, L.sph(0.12, 8), L.mat(Color(0.35, 0.7, 0.3)), Vector3(-0.1, 0.1, 0.7), Vector3.ZERO, Vector3(1.4, 0.15, 1.0))
	L.part(b, L.sph(0.1, 8), L.mat(Color(1.0, 0.5, 0.7)), Vector3(-0.85, 0.1, 0.2), Vector3.ZERO, Vector3(1.0, 0.5, 1.0))
	for p: Array in [[Vector3(-1.4, 0, -0.6), 1.9, -14.0], [Vector3(0.5, 0, 1.4), 1.5, 18.0]]:
		var pm: = palm(p[1], p[2])
		pm.position = p[0]
		pm.rotation.y = 0.7
		b.add_child(pm)

	var cloth: = L.mat(Color(0.95, 0.35, 0.25), {"p": L.P_STRIPES, "c2": Color(1.0, 0.9, 0.7), "s": 6.0, "rim": 0.4})
	L.part(b, L.prism([Vector2(-0.8, 0), Vector2(0, 0.95), Vector2(0.8, 0)], 1.3), cloth, Vector3(1.0, 0.0, -0.9), Vector3(0, 90, 0))
	L.part(b, L.prism([Vector2(-0.42, 0), Vector2(0, 0.55), Vector2(0.42, 0)], 0.05), L.mat(Color(0.25, 0.15, 0.12)), Vector3(1.0, 0.0, -0.22), Vector3(0, 90, 0))
	for sz in [-1, 1]:
		L.part(b, L.cyl(0.03, 0.03, 1.15, 6), planks(DARKWOOD), Vector3(1.0, 0.57, -0.9 + sz * 0.68))

	L.part(b, L.rbox(Vector3(0.9, 0.25, 0.35), 0.04), planks(WOOD, 4.0), Vector3(0.95, 0.13, 0.85))
	L.part(b, L.rbox(Vector3(0.8, 0.04, 0.27), 0.02), L.mat(WATER, {"gloss": 1.0}), Vector3(0.95, 0.24, 0.85))
	for k in 3:
		L.part(b, L.sph(0.07, 8), L.mat(Color(0.88, 0.22, 0.48), {"gloss": 0.5}), Vector3(0.62 + k * 0.1, 0.32, 0.88 - (k % 2) * 0.05))

	L.part(b, L.cyl(0.03, 0.03, 0.7, 6), L.mat(DARKWOOD), Vector3(-1.6, 0.35, 1.5))
	L.part(b, L.rbox(Vector3(0.55, 0.3, 0.05), 0.04), planks(WOOD, 5.0), Vector3(-1.6, 0.75, 1.5), Vector3(0, 30, 5))
	return root



static func stone_burrow() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.6, 0.01)
	L.part(b, L.sph(1.0, 14), L.mat(ROCK, {"p": L.P_STRIPES, "c2": ROCK2, "s": 5.0, "rim": 0.35, "grad": 0.3}), Vector3(-0.2, 0.0, -0.3), Vector3.ZERO, Vector3(1.1, 0.75, 0.95))
	L.part(b, L.sph(0.5, 10), L.mat(CREAMROCK, {"p": L.P_STRIPES, "c2": ROCK, "s": 5.0, "rim": 0.35}), Vector3(0.75, 0.0, 0.35), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
	var hole: = L.mat(Color(0.16, 0.1, 0.08))
	var rim: = L.mat(SAND.darkened(0.1), {"rim": 0.4})
	for h: Array in [[Vector3(0.1, 0.35, 0.52), 0.18], [Vector3(-0.75, 0.22, 0.3), 0.14], [Vector3(0.9, 0.12, 0.78), 0.11]]:
		L.part(b, L.torus(h[1] * 0.85, h[1] * 1.25), rim, h[0], Vector3(70, 0, 0), Vector3(1, 0.6, 1))
		L.part(b, L.cyl(h[1], h[1], 0.06, 12), hole, h[0] + Vector3(0, 0, -0.02), Vector3(70, 0, 0))

	L.part(b, L.cyl(0.04, 0.05, 1.3, 6), planks(DARKWOOD), Vector3(-0.3, 1.0, -0.4), Vector3(0, 0, 4))
	L.part(b, L.cyl(0.22, 0.22, 0.05, 10), planks(WOOD, 4.0), Vector3(-0.27, 1.65, -0.4))
	L.part(b, L.cyl(0.015, 0.015, 0.4, 4), L.mat(DARKWOOD), Vector3(-0.27, 1.88, -0.4))
	L.part(b, L.cloth(0.3, 0.18), L.mat(Color(1.0, 0.85, 0.2), {"flag": 0.25, "foff": 0.15}), Vector3(-0.12, 1.96, -0.4))

	L.part(b, L.sph(0.3, 8), L.mat(SAND, {"p": L.P_MOTTLE, "c2": SAND.darkened(0.15), "s": 5.0}), Vector3(0.55, 0.0, 1.05), Vector3.ZERO, Vector3(1.2, 0.35, 0.8))
	var gold: = L.mat(Color(1.0, 0.8, 0.2), {"gloss": 1.0, "rim": 0.7, "emit": 0.2})
	for k in 3:
		L.part(b, L.sph(0.05, 6), gold, Vector3(0.42 + k * 0.12, 0.1, 1.0 + (k % 2) * 0.08))
	return root



static func sun_rock() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.5, 0.008)
	L.part(b, L.cyl(1.2, 1.3, 0.3, 12), _rock_mat(ROCK2), Vector3(0, 0.15, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.85))
	L.part(b, L.cyl(0.85, 0.95, 0.28, 11), _rock_mat(ROCK), Vector3(-0.2, 0.44, -0.2), Vector3(0, 30, 3), Vector3(1.0, 1.0, 0.9))
	L.part(b, L.cyl(0.5, 0.58, 0.24, 10), _rock_mat(CREAMROCK), Vector3(-0.35, 0.7, -0.35), Vector3(4, 60, 0))

	var sun: = L.mat(Color(1.0, 0.8, 0.15), {"emit": 0.35, "rim": 0.4})
	L.part(b, L.cyl(0.2, 0.2, 0.02, 14), sun, Vector3(-0.35, 0.83, -0.35))
	for k in 8:
		var a: = TAU * k / 8.0
		L.part(b, L.cyl(0.0, 0.06, 0.12, 4), sun, Vector3(-0.35 + cos(a) * 0.29, 0.83, -0.35 + sin(a) * 0.29), Vector3(90, 0, rad_to_deg(a) - 90), Vector3(1.0, 1.0, 0.2))

	var lounge: = L.pivot(b, Vector3(0.75, 0.3, 0.55), Vector3(0, -30, 0))
	L.part(lounge, L.rbox(Vector3(0.36, 0.04, 0.6), 0.02), L.mat(Color(0.2, 0.6, 0.9), {"p": L.P_STRIPES, "c2": Color(1, 1, 1), "s": 6.0}), Vector3(0, 0.14, 0.05))
	L.part(lounge, L.rbox(Vector3(0.36, 0.04, 0.3), 0.02), L.mat(Color(0.2, 0.6, 0.9), {"p": L.P_STRIPES, "c2": Color(1, 1, 1), "s": 6.0}), Vector3(0, 0.27, -0.33), Vector3(-50, 0, 0))
	for sx in [-1, 1]:
		L.part(lounge, L.cyl(0.015, 0.015, 0.16, 4), L.mat(WOOD), Vector3(sx * 0.16, 0.07, 0.3))
		L.part(lounge, L.cyl(0.015, 0.015, 0.16, 4), L.mat(WOOD), Vector3(sx * 0.16, 0.07, -0.2))

	L.part(b, L.cyl(0.02, 0.02, 1.1, 5), L.mat(Color(0.95, 0.95, 0.9)), Vector3(1.05, 0.85, -0.05), Vector3(0, 0, -8))
	L.part(b, L.lathe([Vector2(0.55, 0.0), Vector2(0.0, 0.25)], 8, false), L.mat(Color(1.0, 0.4, 0.3), {"p": L.P_STRIPES, "c2": Color(1.0, 0.95, 0.85), "s": 4.0}), Vector3(1.12, 1.35, -0.05), Vector3(0, 0, -8))

	var c: = cactus()
	c.scale = Vector3.ONE * 0.45
	c.position = Vector3(-1.1, 0.0, 0.85)
	b.add_child(c)
	return root
