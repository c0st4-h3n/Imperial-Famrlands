extends RefCounted


const L = preload("res://scripts/lib.gd")
const Props = preload("res://scripts/props.gd")
const Models = preload("res://scripts/game/models.gd")
const WOOD: = Models.WOOD
const DARKWOOD: = Models.DARKWOOD

const SNOW: = Color(0.96, 0.98, 1.0)
const ICE: = Color(0.62, 0.86, 1.0)
const PINE: = Color(0.12, 0.42, 0.32)


static func snow_mat() -> ShaderMaterial:
	return L.mat(SNOW, {"p": L.P_MOTTLE, "c2": Color(0.84, 0.9, 0.98), "s": 4.0, "rim": 0.6})


static func ice_mat(c: = ICE) -> ShaderMaterial:
	return L.mat(c, {"gloss": 1.0, "rim": 0.9, "emit": 0.12, "grad": 0.35})


static func make(kind: String, _level: = 1) -> Node3D:
	match kind:
		"obs_pinheiro_neve": return snowy_pine()
		"obs_boneco_neve": return snowman()
		"obs_bloco_gelo": return ice_block()
		"obs_pedra_neve": return snowy_rock()
		"obs_monte_neve": return snow_pile()
		"iglu": return igloo()
		"estabulo_gelo": return ice_stable()
		"toca_neve": return snow_den()
		"caverna_urso": return bear_cave()
	return null


static func product(name: String) -> Node3D:
	var n: = Node3D.new()
	match name:
		"pinha":
			pine_cone(n, Vector3.ZERO, 1.0)
		"gelo":
			L.part(n, L.rbox(Vector3(0.3, 0.3, 0.3), 0.04), ice_mat(), Vector3.ZERO, Vector3(10, 30, 8))
			L.part(n, L.rbox(Vector3(0.08, 0.2, 0.02), 0.01), L.mat(Color(1, 1, 1), {"emit": 0.5}), Vector3(-0.06, 0.04, 0.16), Vector3(10, 30, 8))
		"peixe":
			fish(n, Vector3.ZERO, 1.0)
		"la_iaque":
			var wm: = L.mat(Color(0.45, 0.32, 0.24), {"p": L.P_MOTTLE, "c2": Color(0.3, 0.2, 0.15), "s": 5.0, "rim": 0.5})
			L.part(n, L.sph(0.18, 10), wm)
			for k in 5:
				var a: = TAU * k / 5.0
				L.part(n, L.sph(0.11, 8), wm, Vector3(cos(a) * 0.14, sin(k * 1.7) * 0.07, sin(a) * 0.14))
			L.part(n, L.torus(0.015, 0.05), L.mat(Color(0.9, 0.2, 0.2)), Vector3(0, 0.17, 0), Vector3(90, 0, 0))
		"cristal":
			var cm: = ice_mat(Color(0.6, 0.95, 1.0))
			L.part(n, L.cyl(0.0, 0.09, 0.42, 6), cm, Vector3(0, 0.05, 0))
			L.part(n, L.cyl(0.0, 0.06, 0.3, 6), cm, Vector3(0.1, -0.02, 0.02), Vector3(0, 0, -30))
			L.part(n, L.cyl(0.0, 0.06, 0.26, 6), cm, Vector3(-0.09, -0.04, 0.03), Vector3(0, 0, 32))
		"bola_neve":
			L.part(n, L.sph(0.2, 14), snow_mat())

			L.part(n, L.cyl(0.06, 0.06, 0.02, 10), L.mat(Models.GOLD, {"gloss": 1.0}), Vector3(0.0, 0.05, 0.19), Vector3(75, 0, 0))
		"sorvete":
			L.part(n, L.cyl(0.11, 0.0, 0.3, 10), L.mat(Color(0.86, 0.62, 0.36), {"p": L.P_BRICKS, "c2": Color(0.7, 0.46, 0.24), "s": 6.0}), Vector3(0, -0.08, 0))
			L.part(n, L.sph(0.13, 10), L.mat(Color(0.55, 0.5, 0.9), {"rim": 0.5}), Vector3(0, 0.1, 0))
			L.part(n, L.sph(0.1, 10), L.mat(Color(0.98, 0.96, 0.92), {"rim": 0.5}), Vector3(0, 0.24, 0))
			L.part(n, L.sph(0.04, 8), L.mat(Color(0.3, 0.36, 0.85), {"gloss": 0.8}), Vector3(0.02, 0.34, 0.02))
		"mirtilo":
			for k in 3:
				L.part(n, L.sph(0.11, 10), L.mat(Color(0.3, 0.36, 0.85), {"gloss": 0.7, "rim": 0.5}), Vector3(cos(k * 2.1) * 0.1, (k % 2) * 0.06, sin(k * 2.1) * 0.1))
			L.part(n, L.sph(0.06, 6), L.mat(Color(0.2, 0.5, 0.38)), Vector3(0.02, 0.14, 0), Vector3(0, 0, -30), Vector3(1.3, 0.3, 0.7))
		"nabo":
			L.part(n, L.sph(0.17, 12), L.mat(Color(0.95, 0.92, 0.96), {"gloss": 0.4}), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.9, 1.0))
			L.part(n, L.sph(0.15, 10), L.mat(Color(0.7, 0.35, 0.75)), Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1.02, 0.5, 1.02))
			L.part(n, L.cyl(0.0, 0.03, 0.14, 5), L.mat(Color(0.95, 0.92, 0.96)), Vector3(0, -0.2, 0), Vector3(180, 0, 0))
			for k in 3:
				L.part(n, L.sph(0.07, 6), L.mat(Color(0.35, 0.68, 0.4)), Vector3((k - 1) * 0.05, 0.22, 0), Vector3(0, 0, (1 - k) * 25), Vector3(0.4, 1.4, 0.3))
		"batata_roxa":
			L.part(n, L.sph(0.17, 10), L.mat(Color(0.55, 0.25, 0.62), {"p": L.P_DOTS, "c2": Color(0.4, 0.15, 0.45), "s": 9.0}), Vector3.ZERO, Vector3(0, 0, 20), Vector3(1.3, 0.85, 0.9))
		_:
			n.free()
			return null
	return n


static func pine_cone(parent: Node3D, pos: Vector3, s: float) -> void :
	var cm: = L.mat(Color(0.55, 0.36, 0.2), {"p": L.P_SHINGLES, "c2": Color(0.36, 0.22, 0.12), "s": 6.0, "rim": 0.4})
	L.part(parent, L.sph(0.14 * s, 10), cm, pos, Vector3.ZERO, Vector3(1.0, 1.5, 1.0))
	L.part(parent, L.cyl(0.02 * s, 0.02 * s, 0.08 * s, 5), L.mat(DARKWOOD), pos + Vector3(0, 0.22 * s, 0))


static func fish(parent: Node3D, pos: Vector3, s: float, rot: = Vector3.ZERO) -> void :
	var f: = L.pivot(parent, pos, rot)
	var fm: = L.mat(Color(0.55, 0.7, 0.85), {"p": L.P_STRIPES, "c2": Color(0.4, 0.55, 0.75), "s": 10.0, "gloss": 0.8, "rim": 0.6})
	L.part(f, L.sph(0.14 * s, 10), fm, Vector3.ZERO, Vector3.ZERO, Vector3(1.7, 0.85, 0.55))
	L.part(f, L.cyl(0.0, 0.11 * s, 0.14 * s, 4), fm, Vector3(-0.27 * s, 0, 0), Vector3(0, 0, 90), Vector3(1.0, 1.0, 0.3))
	L.part(f, L.sph(0.03 * s, 6), L.mat(Color(0.05, 0.05, 0.08)), Vector3(0.15 * s, 0.03 * s, 0.07 * s))





static func snowy_pine() -> Node3D:
	var root: = Node3D.new()
	var trunk: = L.mat(Color(0.45, 0.3, 0.2), {"p": L.P_PLANKS, "c2": Color(0.3, 0.2, 0.13), "s": 3.0})
	L.part(root, L.cyl(0.14, 0.24, 0.7, 8), trunk, Vector3(0, 0.35, 0))
	var can: = Props.anim(root, Vector3(0, 0.5, 0), "sway", 1.2, 0.025, 0.3)
	var pine: = L.mat(PINE, {"p": L.P_MOTTLE, "c2": PINE.darkened(0.3), "s": 4.0, "rim": 0.4})
	var snow: = snow_mat()
	for i in 3:
		var w: = 0.95 - i * 0.24
		var y: = 0.45 + i * 0.62
		L.part(can, L.cyl(0.0, w, 0.95 - i * 0.1, 10), pine, Vector3(0, y, 0))

		L.part(can, L.cyl(0.0, w * 0.72, 0.5 - i * 0.05, 10), snow, Vector3(0, y + 0.25, 0))
	L.part(can, L.sph(0.13, 8), snow, Vector3(0, 2.05, 0))

	L.part(root, L.sph(0.5, 10), snow, Vector3(0.25, 0.0, 0.2), Vector3.ZERO, Vector3(1.2, 0.35, 1.0))
	return root



static func snowman() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "sway", 0.9, 0.05, 0.6)
	var snow: = snow_mat()
	L.part(b, L.sph(0.32, 14), snow, Vector3(0, 0.28, 0))
	L.part(b, L.sph(0.23, 12), snow, Vector3(0.06, 0.72, 0.02))
	var head: = L.pivot(b, Vector3(0.14, 1.06, 0.03), Vector3(0, 0, -18))
	L.part(head, L.sph(0.17, 12), snow)
	L.part(head, L.cyl(0.0, 0.04, 0.22, 6), L.mat(Color(1.0, 0.5, 0.1)), Vector3(0, -0.01, 0.25), Vector3(80, 0, 0))
	var coal: = L.mat(Color(0.08, 0.08, 0.1), {"gloss": 0.8})
	L.part(head, L.sph(0.032, 6), coal, Vector3(0.07, 0.05, 0.15))
	L.part(head, L.sph(0.026, 6), coal, Vector3(-0.07, 0.07, 0.15))
	for k in 3:
		L.part(b, L.sph(0.03, 6), coal, Vector3(0.06, 0.62 + k * 0.1, 0.22 - abs(k - 1) * 0.02))

	var hat: = L.mat(Color(0.15, 0.15, 0.2), {"gloss": 0.4})
	L.part(head, L.cyl(0.16, 0.16, 0.025, 12), hat, Vector3(-0.06, 0.15, 0), Vector3(0, 0, 25))
	L.part(head, L.cyl(0.1, 0.1, 0.2, 12), hat, Vector3(-0.1, 0.25, 0), Vector3(0, 0, 25))
	L.part(head, L.cyl(0.103, 0.103, 0.04, 12), L.mat(Color(0.86, 0.2, 0.17)), Vector3(-0.08, 0.19, 0), Vector3(0, 0, 25))

	var twig: = L.mat(DARKWOOD)
	L.part(b, L.cyl(0.015, 0.022, 0.45, 5), twig, Vector3(0.32, 0.86, 0), Vector3(0, 0, -50))
	L.part(b, L.cyl(0.015, 0.022, 0.4, 5), twig, Vector3(-0.28, 0.62, 0), Vector3(0, 0, -110))

	L.part(b, L.torus(0.13, 0.19), L.mat(Color(0.95, 0.75, 0.2), {"p": L.P_STRIPES, "c2": Color(0.86, 0.2, 0.17), "s": 8.0}), Vector3(0.1, 0.93, 0.02), Vector3(0, 0, -10), Vector3(1.0, 1.6, 1.0))
	return root



static func ice_block() -> Node3D:
	var root: = Node3D.new()
	L.part(root, L.rbox(Vector3(0.95, 0.85, 0.85), 0.08), ice_mat(), Vector3(-0.2, 0.42, -0.15), Vector3(0, 15, 0))
	L.part(root, L.rbox(Vector3(0.6, 0.55, 0.6), 0.07), ice_mat(Color(0.7, 0.9, 1.0)), Vector3(0.45, 0.27, 0.35), Vector3(0, -20, 6))
	L.part(root, L.rbox(Vector3(0.4, 0.35, 0.4), 0.05), ice_mat(Color(0.55, 0.82, 0.98)), Vector3(-0.45, 0.17, 0.55), Vector3(0, 40, -8))

	var shine: = L.mat(Color(1, 1, 1), {"emit": 0.6})
	L.part(root, L.rbox(Vector3(0.06, 0.4, 0.02), 0.01), shine, Vector3(-0.42, 0.5, 0.27), Vector3(0, 15, 0))
	L.part(root, L.rbox(Vector3(0.04, 0.2, 0.02), 0.01), shine, Vector3(-0.32, 0.6, 0.3), Vector3(0, 15, 0))

	fish(root, Vector3(-0.15, 0.5, 0.29), 1.3, Vector3(0, 15, 10))
	L.part(root, L.sph(0.45, 10), snow_mat(), Vector3(0.0, 0.0, 0.0), Vector3.ZERO, Vector3(2.0, 0.2, 1.8))
	return root


static func snowy_rock() -> Node3D:
	var root: = Models._scaled(Props.rock(11), 0.85)
	L.part(root, L.sph(0.36, 10), snow_mat(), Vector3(0.0, 0.4, 0.0), Vector3.ZERO, Vector3(1.25, 0.35, 1.15))
	L.part(root, L.sph(0.1, 8), snow_mat(), Vector3(0.24, 0.32, 0.1))

	for k in 3:
		L.part(root, L.cyl(0.03, 0.0, 0.14 + k * 0.03, 5), ice_mat(), Vector3(-0.2 + k * 0.17, 0.25, 0.3))
	return root



static func snow_pile() -> Node3D:
	var root: = Node3D.new()
	var snow: = snow_mat()
	L.part(root, L.sph(0.42, 12), snow, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1.0, 0.65, 0.95))
	L.part(root, L.sph(0.25, 10), snow, Vector3(0.25, 0.08, 0.2), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
	L.part(root, L.sph(0.2, 10), snow, Vector3(-0.25, 0.04, 0.22), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
	var glove: = L.mat(Color(0.86, 0.2, 0.17), {"p": L.P_STRIPES, "c2": Color(0.98, 0.95, 0.9), "s": 6.0})
	L.part(root, L.sph(0.08, 8), glove, Vector3(0.08, 0.34, 0.08), Vector3(0, 0, 20), Vector3(0.9, 1.4, 0.6))
	L.part(root, L.sph(0.035, 6), glove, Vector3(0.0, 0.36, 0.1), Vector3(0, 0, 50), Vector3(0.8, 1.5, 0.7))
	L.part(root, L.cyl(0.015, 0.02, 0.4, 5), L.mat(DARKWOOD), Vector3(-0.15, 0.3, -0.1), Vector3(20, 0, 25))
	return root





static func igloo() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.2, 0.008)
	var bricks: = L.mat(Color(0.9, 0.96, 1.0), {"p": L.P_BRICKS, "c2": Color(0.62, 0.8, 0.95), "s": 3.0, "rim": 0.6})
	var prof: = []
	for k in 9:
		var a: = k / 8.0 * PI * 0.5
		prof.append(Vector2(cos(a) * 1.15, sin(a) * 1.05))
	prof.append(Vector2(0.0, 1.05))
	L.part(b, L.lathe(prof, 20), bricks)

	L.part(b, L.cyl(0.48, 0.5, 0.75, 14), bricks, Vector3(0, 0.38, 1.05), Vector3(90, 0, 0), Vector3(1.0, 1.0, 1.15))
	L.part(b, L.cyl(0.36, 0.36, 0.06, 14), L.mat(Color(0.08, 0.12, 0.2)), Vector3(0, 0.36, 1.44), Vector3(90, 0, 0), Vector3(1.0, 1.0, 1.2))

	L.part(b, L.rbox(Vector3(0.8, 0.12, 0.6), 0.04), bricks, Vector3(0, 0.04, 1.2))

	L.part(b, L.cyl(0.02, 0.02, 0.7, 5), L.mat(DARKWOOD), Vector3(0.0, 1.35, 0))
	L.part(b, L.rbox(Vector3(0.32, 0.2, 0.02), 0.02), L.mat(Color(0.86, 0.2, 0.17)), Vector3(0.17, 1.6, 0))

	L.part(b, L.cyl(0.16, 0.16, 0.05, 10), ice_mat(), Vector3(-0.72, 0.6, 0.72), Vector3(90, -45, 0))
	L.part(b, L.cyl(0.015, 0.015, 0.6, 5), L.mat(DARKWOOD), Vector3(1.1, 0.3, 0.9))
	L.part(b, L.cyl(0.012, 0.012, 0.5, 5), L.mat(DARKWOOD), Vector3(0.88, 0.58, 0.9), Vector3(0, 0, 90))
	fish(b, Vector3(0.8, 0.42, 0.9), 0.8, Vector3(0, 0, -80))

	L.part(b, L.sph(0.4, 10), snow_mat(), Vector3(-1.05, 0.0, 0.95), Vector3.ZERO, Vector3(1.2, 0.4, 1.0))
	return root



static func ice_stable() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.3, 0.006)
	var wood: = Models.planks(Color(0.55, 0.36, 0.25), 4.0)
	L.part(b, L.rbox(Vector3(2.2, 1.1, 1.7), 0.06), wood, Vector3(0, 0.55, -0.2))

	var snow: = snow_mat()
	for sx in [1, -1]:
		L.part(b, L.rbox(Vector3(1.35, 0.14, 2.0), 0.05), snow, Vector3(sx * 0.55, 1.42, -0.2), Vector3(0, 0, - sx * 32))
	L.part(b, L.prism([Vector2(-1.1, 0), Vector2(1.1, 0), Vector2(0, 0.7)], 1.66), wood, Vector3(0, 1.1, -0.2))

	var door: = Models.planks(Color(0.72, 0.5, 0.32), 5.0)
	L.part(b, L.rbox(Vector3(0.9, 0.85, 0.06), 0.03), door, Vector3(0, 0.43, 0.67))
	var trim: = L.mat(Color(0.95, 0.95, 1.0))
	L.part(b, L.rbox(Vector3(1.15, 0.06, 0.04), 0.02), trim, Vector3(0, 0.43, 0.71), Vector3(0, 0, 40))
	L.part(b, L.rbox(Vector3(1.15, 0.06, 0.04), 0.02), trim, Vector3(0, 0.43, 0.71), Vector3(0, 0, -40))

	for k in 7:
		var x: = -0.95 + k * 0.32
		L.part(b, L.cyl(0.035, 0.0, 0.18 + (k % 3) * 0.08, 5), ice_mat(), Vector3(x, 0.98 - (k % 3) * 0.04, 0.72))

	L.part(b, L.rbox(Vector3(0.5, 0.35, 0.4), 0.05), L.mat(Color(0.92, 0.82, 0.45), {"p": L.P_STRAW, "c2": Color(0.75, 0.62, 0.3), "s": 4.0}), Vector3(1.25, 0.18, 0.75), Vector3(0, 20, 0))
	L.part(b, L.sph(0.22, 8), snow, Vector3(1.25, 0.36, 0.75), Vector3.ZERO, Vector3(1.2, 0.35, 1.0))
	L.part(b, L.cyl(0.16, 0.12, 0.25, 10), L.mat(Models.STONE, {"gloss": 0.6}), Vector3(-1.2, 0.13, 0.8))
	return root



static func snow_den() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.5, 0.01)
	var snow: = snow_mat()
	L.part(b, L.sph(0.8, 14), snow, Vector3(0, 0.0, -0.1), Vector3.ZERO, Vector3(1.0, 0.8, 0.9))
	L.part(b, L.sph(0.4, 10), snow, Vector3(0.55, 0.05, 0.3), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
	L.part(b, L.cyl(0.24, 0.24, 0.1, 12), L.mat(Color(0.12, 0.14, 0.22)), Vector3(-0.1, 0.24, 0.6), Vector3(70, 0, 0), Vector3(1.0, 1.0, 0.9))
	L.part(b, L.torus(0.22, 0.3), snow, Vector3(-0.1, 0.25, 0.6), Vector3(70, 0, 0))

	L.part(b, L.cyl(0.025, 0.025, 0.6, 5), L.mat(DARKWOOD), Vector3(0.65, 0.3, 0.7), Vector3(0, 0, -8))
	L.part(b, L.rbox(Vector3(0.42, 0.22, 0.04), 0.03), Models.planks(WOOD, 5.0), Vector3(0.66, 0.6, 0.72), Vector3(0, -15, -10))
	L.part(b, L.sph(0.08, 6), snow, Vector3(0.66, 0.73, 0.72), Vector3.ZERO, Vector3(2.4, 0.5, 0.8))

	var cm: = ice_mat(Color(0.6, 0.95, 1.0))
	L.part(b, L.cyl(0.0, 0.07, 0.3, 6), cm, Vector3(-0.6, 0.12, 0.55), Vector3(0, 0, 15))
	L.part(b, L.cyl(0.0, 0.05, 0.22, 6), cm, Vector3(-0.5, 0.08, 0.68), Vector3(0, 0, -20))
	return root



static func bear_cave() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 0.7, 0.006)
	var rock: = L.mat(Color(0.6, 0.62, 0.7), {"p": L.P_MOTTLE, "c2": Color(0.45, 0.46, 0.55), "s": 3.0, "grad": 0.4})
	L.part(b, L.sph(1.2, 12), rock, Vector3(0, 0.25, -0.2), Vector3(0, 20, 0), Vector3(1.15, 0.95, 0.95))
	L.part(b, L.sph(0.7, 10), rock, Vector3(-0.95, 0.1, 0.2), Vector3(0, 50, 0), Vector3(1.0, 0.8, 1.0))
	L.part(b, L.sph(0.6, 10), rock, Vector3(1.0, 0.1, 0.25), Vector3(0, -30, 0), Vector3(1.0, 0.75, 1.0))

	L.part(b, L.sph(0.55, 12), L.mat(Color(0.06, 0.07, 0.12)), Vector3(0, 0.4, 0.72), Vector3.ZERO, Vector3(1.0, 1.0, 0.35))

	var snow: = snow_mat()
	L.part(b, L.sph(0.9, 12), snow, Vector3(0, 1.15, -0.2), Vector3.ZERO, Vector3(1.2, 0.35, 1.0))
	for k in 5:
		L.part(b, L.cyl(0.05, 0.0, 0.22 + (k % 2) * 0.1, 5), ice_mat(), Vector3(-0.4 + k * 0.2, 0.92 - (k % 2) * 0.05, 0.85))

	var glow: = L.mat(Color(1.0, 0.95, 0.6), {"emit": 1.0})
	L.part(b, L.sph(0.045, 6), glow, Vector3(-0.1, 0.45, 0.85))
	L.part(b, L.sph(0.045, 6), glow, Vector3(0.1, 0.45, 0.85))

	L.part(b, L.cyl(0.2, 0.16, 0.3, 10), Models.planks(WOOD, 6.0), Vector3(0.95, 0.15, 1.0))
	fish(b, Vector3(0.95, 0.35, 1.0), 0.7, Vector3(0, 30, 70))
	fish(b, Vector3(1.02, 0.33, 0.92), 0.6, Vector3(0, -40, 60))

	L.part(b, L.cyl(0.025, 0.025, 0.7, 5), L.mat(DARKWOOD), Vector3(-0.95, 0.35, 1.05))
	L.part(b, L.rbox(Vector3(0.5, 0.26, 0.04), 0.03), Models.planks(WOOD, 5.0), Vector3(-0.95, 0.72, 1.07), Vector3(0, 10, 6))
	L.part(b, L.rbox(Vector3(0.3, 0.05, 0.02), 0.01), L.mat(Color(0.86, 0.2, 0.17)), Vector3(-0.95, 0.72, 1.1), Vector3(0, 10, 6))
	return root
