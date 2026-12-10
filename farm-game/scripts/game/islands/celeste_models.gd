extends RefCounted



const L = preload("res://scripts/lib.gd")
const Props = preload("res://scripts/props.gd")
const Models = preload("res://scripts/game/models.gd")
const WOOD: = Models.WOOD
const DARKWOOD: = Models.DARKWOOD

const HONEY: = Color(1.0, 0.68, 0.1)
const CANDY: = Color(1.0, 0.7, 0.86)
const STRAW: = Color(0.95, 0.76, 0.36)
const RAINBOW: = [Color(0.95, 0.25, 0.3), Color(1.0, 0.6, 0.15), Color(1.0, 0.9, 0.25), Color(0.4, 0.85, 0.35), Color(0.3, 0.6, 1.0), Color(0.62, 0.4, 0.95)]


static func planks(c: = WOOD, s: = 2.0) -> ShaderMaterial:
	return Models.planks(c, s)


static func make(kind: String, _level: = 1) -> Node3D:
	match kind:
		"obs_nuvem": return stuck_cloud()
		"obs_arco_iris": return broken_rainbow()
		"obs_pena": return giant_feather()
		"obs_pedra_flutuante": return floating_rock()
		"obs_ninho": return nest()
		"colmeia": return hive()
		"curral_nuvens": return cloud_pen()
		"rochedo": return goat_cliff()
	return null


static func product(name: String) -> Node3D:
	var n: = Node3D.new()
	match name:
		"mel":
			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.15, -0.2), Vector2(0.18, -0.05), Vector2(0.15, 0.12), Vector2(0.11, 0.16), Vector2(0.0, 0.16)], 14), L.mat(HONEY, {"gloss": 1.0, "rim": 0.7, "emit": 0.15}))
			L.part(n, L.cyl(0.15, 0.13, 0.08, 12), L.mat(Color(0.9, 0.2, 0.2), {"p": L.P_DOTS, "c2": Color(1, 1, 1), "s": 12.0}), Vector3(0, 0.19, 0))
			L.part(n, L.torus(0.11, 0.135), L.mat(Color(0.95, 0.85, 0.6)), Vector3(0, 0.15, 0))
		"la_nuvem":
			var wm: = L.mat(Color(0.95, 0.97, 1.0), {"emit": 0.35, "rim": 0.8})
			for k in 5:
				var a: = k * TAU / 5.0
				L.part(n, L.sph(0.12, 10), wm, Vector3(cos(a) * 0.12, (k % 2) * 0.05, sin(a) * 0.1))
			L.part(n, L.sph(0.14, 10), wm, Vector3(0, 0.08, 0))
			L.part(n, L.sph(0.04, 6), L.mat(Color(0.55, 0.75, 1.0), {"emit": 0.6}), Vector3(0.14, 0.2, 0.08))
		"algodao_doce":
			L.part(n, L.cyl(0.02, 0.02, 0.32, 6), L.mat(Color(1, 0.97, 0.9)), Vector3(0, -0.12, 0))
			var cm: = L.mat(CANDY, {"p": L.P_MOTTLE, "c2": Color(1.0, 0.86, 0.94), "s": 6.0, "rim": 0.7})
			L.part(n, L.sph(0.16, 10), cm, Vector3(0, 0.1, 0))
			L.part(n, L.sph(0.1, 8), cm, Vector3(0.1, 0.15, 0.04))
			L.part(n, L.sph(0.1, 8), cm, Vector3(-0.09, 0.16, -0.03))
		"bolo_mel":
			L.part(n, L.cyl(0.2, 0.21, 0.18, 16), L.mat(Color(0.86, 0.56, 0.22), {"p": L.P_MOTTLE, "c2": Color(0.7, 0.42, 0.16), "s": 6.0}), Vector3(0, -0.06, 0))
			L.part(n, L.cyl(0.205, 0.205, 0.04, 16), L.mat(Color(1, 0.95, 0.85)), Vector3(0, -0.04, 0))
			L.part(n, L.cyl(0.2, 0.2, 0.05, 16), L.mat(HONEY, {"gloss": 1.0, "rim": 0.6}), Vector3(0, 0.05, 0))
			for k in 6:
				var a: = k * TAU / 6.0
				L.part(n, L.cap(0.025, 0.1 + (k % 2) * 0.05), L.mat(HONEY, {"gloss": 1.0}), Vector3(cos(a) * 0.2, 0.0, sin(a) * 0.2))
			L.part(n, L.sph(0.05, 8), L.mat(Color(0.95, 0.15, 0.2), {"gloss": 0.8}), Vector3(0, 0.11, 0))
		_:
			n.free()
			return null
	return n



static func stuck_cloud() -> Node3D:
	var root: = Node3D.new()
	var stake: = planks(DARKWOOD, 5.0)
	L.part(root, L.cyl(0.05, 0.07, 0.5, 6), stake, Vector3(0.55, 0.22, 0.5), Vector3(8, 0, -10))
	L.part(root, L.torus(0.05, 0.09), L.mat(Color(0.9, 0.8, 0.55)), Vector3(0.56, 0.4, 0.5), Vector3(90, 0, 0))

	var rope: = L.mat(Color(0.92, 0.82, 0.58), {"p": L.P_STRIPES, "c2": Color(0.7, 0.58, 0.36), "s": 30.0})
	L.part(root, L.cyl(0.018, 0.018, 0.75, 5), rope, Vector3(0.36, 0.68, 0.32), Vector3(-24, 0, 32))
	var c: = Props.anim(root, Vector3(0, 1.05, 0), "bob", 1.3, 0.07)
	var cm: = L.mat(Color(1.0, 0.94, 0.97), {"emit": 0.3, "rim": 0.7, "grad": 0.3})
	var pink: = L.mat(CANDY, {"emit": 0.2, "rim": 0.7, "grad": 0.3})
	var puffs: = [[Vector3(0, 0, 0), 0.55, cm], [Vector3(-0.45, -0.08, 0.1), 0.4, pink], [Vector3(0.42, -0.1, -0.05), 0.42, cm], 
		[Vector3(0.1, 0.25, -0.15), 0.38, pink], [Vector3(-0.1, -0.12, 0.38), 0.33, cm], [Vector3(0.2, -0.05, -0.4), 0.33, pink]]
	for p: Array in puffs:
		L.part(c, L.sph(p[1], 12), p[2], p[0], Vector3.ZERO, Vector3(1.0, 0.8, 1.0))

	var dark: = L.mat(Color(0.2, 0.18, 0.28))
	for sx in [-1, 1]:
		L.part(c, L.sph(0.05, 8), dark, Vector3(sx * 0.15, 0.06, 0.52), Vector3.ZERO, Vector3(1.0, 1.3, 0.6))
		L.part(c, L.rbox(Vector3(0.13, 0.025, 0.03), 0.01), dark, Vector3(sx * 0.15, 0.17, 0.5), Vector3(0, 0, sx * 18))
	L.part(c, L.torus(0.035, 0.055), dark, Vector3(0, -0.1, 0.52), Vector3(90, 0, 0), Vector3(1.0, 1.0, 0.5))

	L.part(root, L.cyl(0.7, 0.7, 0.01, 16), L.mat(Color(0.48, 0.66, 0.46)), Vector3(0, 0.005, 0))
	return root



static func broken_rainbow() -> Node3D:
	var root: = Node3D.new()
	var arc: = Node3D.new()
	arc.position = Vector3(0.45, 0, 0)
	root.add_child(arc)
	var bw: = 0.11
	var r0: = 0.6
	for i in RAINBOW.size():
		var m: = L.mat(RAINBOW[i], {"emit": 0.25, "rim": 0.6, "gloss": 0.4})
		var rr: = r0 + (RAINBOW.size() - 1 - i) * bw
		var n: = 9
		var a1: = PI * (0.58 + (i % 3) * 0.04)
		for k in n:
			var a: = a1 * (k + 0.5) / n
			var seg: = rr * a1 / n * 1.12
			L.part(arc, L.rbox(Vector3(bw * 1.02, seg, 0.24), 0.02), m, Vector3(cos(a) * rr, sin(a) * rr, 0), Vector3(0, 0, rad_to_deg(a)))

	for k in 7:
		var col: Color = RAINBOW[(k * 2) % RAINBOW.size()]
		L.part(root, L.rbox(Vector3(0.18, 0.1, 0.16), 0.03), L.mat(col, {"emit": 0.25, "rim": 0.6}), Vector3(-0.55 + (k % 4) * 0.2, 0.05 + (k / 4) * 0.07, -0.2 + (k % 3) * 0.18), Vector3(k * 23, k * 41, k * 17))

	var sp: = Props.anim(root, Vector3(-0.35, 0.5, 0), "bob", 2.4, 0.08)
	for k in 3:
		L.part(sp, L.sph(0.05, 6), L.mat(Color(1, 1, 0.85), {"emit": 1.0}), Vector3(k * 0.18 - 0.18, k * 0.12, 0.1))
	return root



static func giant_feather() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3(0.65, 0, 0), "sway", 1.2, 0.05, 0.4)
	var p: = L.pivot(b, Vector3.ZERO, Vector3(0, 30, 28))
	L.part(p, L.cyl(0.03, 0.05, 1.9, 6), L.mat(Color(0.96, 0.92, 0.82)), Vector3(0, 0.95, 0))
	var white: = L.mat(Color(0.97, 0.98, 1.0), {"rim": 0.6, "grad": 0.3})
	var blue: = L.mat(Color(0.5, 0.7, 1.0), {"rim": 0.6})
	L.part(p, L.sph(0.5, 14), white, Vector3(0, 1.12, 0), Vector3.ZERO, Vector3(0.62, 1.55, 0.05))
	L.part(p, L.sph(0.5, 12), blue, Vector3(0, 1.62, 0.0), Vector3.ZERO, Vector3(0.42, 0.62, 0.06))

	for k in 4:
		L.part(p, L.sph(0.5, 8), white, Vector3((k % 2 * 2 - 1) * 0.2, 0.42 + k * 0.05, 0), Vector3(0, 0, (k % 2 * 2 - 1) * 35), Vector3(0.12, 0.3, 0.04))

	L.part(p, L.rbox(Vector3(0.2, 0.05, 0.07), 0.01), L.mat(Color(0.66, 0.86, 0.6)), Vector3(0.28, 1.05, 0), Vector3(0, 0, -30))
	L.part(root, L.sph(0.18, 8), L.mat(Color(0.5, 0.4, 0.3)), Vector3(0.65, 0.0, 0), Vector3.ZERO, Vector3(1.4, 0.4, 1.2))
	return root



static func floating_rock() -> Node3D:
	var root: = Node3D.new()
	var f: = Props.anim(root, Vector3(0, 0.95, 0), "bob", 1.1, 0.1)
	f.scale = Vector3.ONE * 1.35
	var stone: = L.mat(Color(0.7, 0.66, 0.68), {"p": L.P_MOTTLE, "c2": Color(0.52, 0.48, 0.54), "s": 3.0, "grad": 0.4})
	L.part(f, L.lathe([Vector2(0.0, -0.55), Vector2(0.14, -0.45), Vector2(0.3, -0.2), Vector2(0.42, 0.05), Vector2(0.44, 0.12), Vector2(0.0, 0.14)], 9, false), stone)
	L.part(f, L.sph(0.45, 12), L.mat(Color(0.55, 0.85, 0.45), {"p": L.P_MOTTLE, "c2": Color(0.4, 0.7, 0.35), "s": 5.0, "rim": 0.5}), Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(1.0, 0.22, 1.0))
	L.part(f, L.cyl(0.015, 0.015, 0.2, 4), L.mat(Color(0.35, 0.65, 0.3)), Vector3(0.12, 0.24, 0.1))
	L.part(f, L.sph(0.06, 8), L.mat(Color(1.0, 0.85, 0.3), {"rim": 0.6}), Vector3(0.12, 0.35, 0.1))

	var orbit: = L.pivot(root, Vector3(0, 0.75, 0), Vector3(-90, 0, 0))
	var sp: = Props.anim(orbit, Vector3.ZERO, "spin", 0.8, 0.0)
	for k in 2:
		L.part(sp, L.sph(0.11, 6), stone, Vector3(cos(k * PI) * 0.75, sin(k * PI) * 0.75, 0.0))
	L.part(root, L.cyl(0.45, 0.45, 0.01, 14), L.mat(Color(0.48, 0.66, 0.46)), Vector3(0, 0.005, 0))
	return root



static func nest() -> Node3D:
	var root: = Node3D.new()
	var twig: = L.mat(Color(0.6, 0.42, 0.25), {"p": L.P_PLANKS, "c2": Color(0.42, 0.28, 0.16), "s": 6.0})
	var twig2: = L.mat(Color(0.75, 0.56, 0.32))
	L.part(root, L.lathe([Vector2(0.0, 0.05), Vector2(0.55, 0.08), Vector2(0.75, 0.3), Vector2(0.7, 0.42), Vector2(0.52, 0.3), Vector2(0.0, 0.2)], 16), L.mat(STRAW, {"p": L.P_STRAW, "c2": Color(0.75, 0.55, 0.25), "s": 4.0}))
	for k in 18:
		var a: = TAU * k / 18.0
		var h: = 0.22 + (k % 3) * 0.08
		L.part(root, L.cyl(0.025, 0.03, 0.62, 5), twig if k % 2 == 0 else twig2, Vector3(cos(a) * 0.68, h, sin(a) * 0.68), Vector3((k % 2 * 2 - 1) * 14, 90.0 - rad_to_deg(a), 90))

	var shell: = L.mat(Color(0.75, 0.9, 1.0), {"p": L.P_DOTS, "c2": Color(0.5, 0.68, 0.9), "s": 8.0, "rim": 0.5})
	L.part(root, L.lathe([Vector2(0.0, 0.0), Vector2(0.22, 0.04), Vector2(0.3, 0.16), Vector2(0.31, 0.3), Vector2(0.27, 0.36), Vector2(0.3, 0.42), Vector2(0.25, 0.4)], 14, false), shell, Vector3(-0.05, 0.22, 0.0))
	L.part(root, L.lathe([Vector2(0.27, 0.0), Vector2(0.24, 0.16), Vector2(0.14, 0.3), Vector2(0.0, 0.34)], 12), shell, Vector3(0.62, 0.12, -0.62), Vector3(100, 20, 15))

	L.part(root, L.sph(0.5, 8), L.mat(Color(1.0, 0.92, 0.55), {"rim": 0.6}), Vector3(0.35, 0.38, -0.3), Vector3(0, 30, 20), Vector3(0.12, 0.04, 0.3))
	return root



static func hive() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.6, 0.012)
	var wood: = planks(Color(0.72, 0.52, 0.32), 3.0)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			L.part(b, L.rbox(Vector3(0.1, 0.45, 0.1), 0.03), planks(DARKWOOD, 4.0), Vector3(sx * 0.5, 0.22, sz * 0.5))
	L.part(b, L.rbox(Vector3(1.35, 0.1, 1.35), 0.04), wood, Vector3(0, 0.48, 0))

	var straw: = L.mat(Color(0.84, 0.66, 0.28), {"p": L.P_STRAW, "c2": Color(0.78, 0.55, 0.2), "s": 4.0, "rim": 0.4})
	L.part(b, L.lathe([Vector2(0.55, 0.0), Vector2(0.58, 0.3), Vector2(0.52, 0.62), Vector2(0.36, 0.86), Vector2(0.14, 0.98), Vector2(0.0, 1.0)], 16), straw, Vector3(0, 0.53, 0))
	var ring: = L.mat(Color(0.76, 0.56, 0.22), {"p": L.P_STRAW, "c2": Color(0.7, 0.48, 0.18), "s": 4.0})
	for k in 5:
		var y: = 0.06 + k * 0.19
		var rr: float = [0.56, 0.58, 0.54, 0.44, 0.27][k]
		L.part(b, L.torus(rr - 0.06, rr + 0.03), ring, Vector3(0, 0.53 + y, 0))
	L.part(b, L.sph(0.06, 8), ring, Vector3(0, 1.55, 0))

	L.part(b, L.sph(0.14, 10), L.mat(Color(0.18, 0.1, 0.06)), Vector3(0, 0.66, 0.55), Vector3.ZERO, Vector3(1.0, 0.8, 0.4))
	var honey: = L.mat(HONEY, {"gloss": 1.0, "rim": 0.6, "emit": 0.12})
	L.part(b, L.sph(0.2, 10), honey, Vector3(0.1, 0.55, 0.64), Vector3.ZERO, Vector3(1.2, 0.2, 0.7))
	L.part(b, L.cap(0.04, 0.22), honey, Vector3(0.22, 0.45, 0.68))
	L.part(b, L.cap(0.035, 0.14), honey, Vector3(-0.02, 0.48, 0.68))

	var pot: = product("mel")
	pot.position = Vector3(-0.7, 0.2, 0.62)
	pot.scale = Vector3.ONE * 1.1
	b.add_child(pot)
	for k in 4:
		var fp: = Vector3(0.75 - (k % 2) * 0.2, 0, -0.75 + k * 0.32)
		L.part(b, L.cyl(0.012, 0.012, 0.3, 4), L.mat(Color(0.35, 0.65, 0.3)), fp + Vector3(0, 0.15, 0))
		L.part(b, L.sph(0.07, 8), L.mat([Color(1, 0.5, 0.7), Color(1, 0.95, 0.4), Color(0.7, 0.55, 1.0), Color(1, 1, 1)][k], {"rim": 0.5}), fp + Vector3(0, 0.32, 0), Vector3.ZERO, Vector3(1.0, 0.5, 1.0))

	var orbit: = L.pivot(root, Vector3(0, 1.2, 0), Vector3(-90, 0, 0))
	var sp: = Props.anim(orbit, Vector3.ZERO, "spin", 1.6, 0.25)
	var yel: = L.mat(Color(1.0, 0.82, 0.15), {"emit": 0.3, "rim": 0.5})
	var blk: = L.mat(Color(0.15, 0.1, 0.1))
	for k in 3:
		var a: = k * TAU / 3.0
		var bp: = Vector3(cos(a) * 0.85, sin(a) * 0.85, (k - 1) * 0.15)
		L.part(sp, L.sph(0.07, 8), yel, bp, Vector3.ZERO, Vector3(1.0, 1.3, 1.0))
		L.part(sp, L.sph(0.045, 6), blk, bp + Vector3(0, 0.0, 0.0), Vector3.ZERO, Vector3(1.6, 0.4, 1.6))
		L.part(sp, L.sph(0.05, 6), L.mat(Color(1, 1, 1), {"emit": 0.5}), bp + Vector3(0, 0, -0.07), Vector3.ZERO, Vector3(0.6, 1.0, 0.3))
	return root



static func cloud_pen() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.2, 0.01)
	var cm: = L.mat(Color(0.98, 0.99, 1.0), {"emit": 0.25, "rim": 0.6, "grad": 0.3})
	var cm2: = L.mat(Color(0.88, 0.92, 1.0), {"emit": 0.2, "rim": 0.6, "grad": 0.3})

	L.part(b, L.cyl(1.35, 1.25, 0.22, 20), cm, Vector3(0, 0.12, 0))
	for k in 14:
		var a: = TAU * k / 14.0
		L.part(b, L.sph(0.32 + (k % 3) * 0.05, 10), cm if k % 2 == 0 else cm2, Vector3(cos(a) * 1.3, 0.12, sin(a) * 1.3), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))

	var wall: = L.mat(Color(0.86, 0.9, 1.0), {"p": L.P_RIBS, "c2": Color(0.7, 0.76, 0.92), "s": 4.0})
	L.part(b, L.rbox(Vector3(1.5, 0.8, 0.95), 0.06), wall, Vector3(-0.3, 0.64, -0.7))
	L.part(b, L.prism([Vector2(-0.95, 0), Vector2(0, 0.62), Vector2(0.95, 0)], 1.2), L.mat(Color(1.0, 0.8, 0.3), {"p": L.P_RIBS, "c2": Color(0.85, 0.6, 0.15), "s": 5.0, "rim": 0.4, "gloss": 0.4}), Vector3(-0.3, 1.04, -0.7))
	L.part(b, L.rbox(Vector3(0.5, 0.55, 0.06), 0.2), L.mat(Color(0.25, 0.28, 0.45)), Vector3(-0.3, 0.52, -0.21))

	var star: = Props.anim(b, Vector3(-0.3, 1.82, -0.7), "bob", 2.0, 0.05)
	L.part(star, L.sph(0.12, 8), L.mat(Color(1.0, 0.9, 0.35), {"emit": 0.6, "gloss": 0.8}), Vector3.ZERO, Vector3(0, 0, 45), Vector3(1.0, 1.0, 0.4))
	L.part(star, L.sph(0.12, 8), L.mat(Color(1.0, 0.9, 0.35), {"emit": 0.6, "gloss": 0.8}), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 0.4))

	var pen: = Node3D.new()
	pen.position = Vector3(0, 0.2, 0)
	b.add_child(pen)
	Props.fence(pen, Vector3(-1.15, 0, 1.1), Vector3(1.15, 0, 1.1))
	Props.fence(pen, Vector3(1.15, 0, 1.1), Vector3(1.15, 0, -0.3))
	pen.scale = Vector3(1, 0.55, 1)

	L.part(b, L.rbox(Vector3(0.7, 0.18, 0.3), 0.05), planks(WOOD, 4.0), Vector3(0.65, 0.32, -0.55))
	for k in 3:
		L.part(b, L.sph(0.1, 8), L.mat(Color(0.55, 0.85, 0.35), {"rim": 0.4}), Vector3(0.45 + k * 0.2, 0.43, -0.55), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
	return root



static func goat_cliff() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.5, 0.008)
	var stone: = L.mat(Color(0.78, 0.72, 0.68), {"p": L.P_MOTTLE, "c2": Color(0.6, 0.55, 0.55), "s": 3.0, "grad": 0.4})
	var grass: = L.mat(Color(0.58, 0.86, 0.5), {"p": L.P_MOTTLE, "c2": Color(0.45, 0.72, 0.4), "s": 5.0, "rim": 0.4})

	L.part(b, L.cyl(0.95, 1.15, 0.7, 9), stone, Vector3(-0.3, 0.35, -0.4))
	L.part(b, L.cyl(0.95, 0.95, 0.08, 9), grass, Vector3(-0.3, 0.72, -0.4))

	L.part(b, L.cyl(0.55, 0.7, 0.65, 8), stone, Vector3(-0.55, 1.08, -0.6))
	L.part(b, L.cyl(0.56, 0.56, 0.08, 8), grass, Vector3(-0.55, 1.42, -0.6))
	for k in 4:
		L.part(b, L.sph(0.22, 7), stone, Vector3(0.45 - k * 0.38, 0.12, 0.55 - (k % 2) * 0.2), Vector3(k * 30, k * 50, 0), Vector3(1.2, 0.7, 1.0))

	var ramp: = L.pivot(b, Vector3(0.75, 0.38, 0.25), Vector3(0, -30, 0))
	L.part(ramp, L.rbox(Vector3(0.42, 0.05, 1.1), 0.02), planks(WOOD, 5.0), Vector3.ZERO, Vector3(-38, 0, 0))
	for k in 4:
		L.part(ramp, L.rbox(Vector3(0.44, 0.04, 0.04), 0.01), planks(DARKWOOD, 5.0), Vector3(0, -0.28 + k * 0.19, 0.35 - k * 0.24), Vector3(-38, 0, 0))

	for sx in [-1, 1]:
		L.part(b, L.cyl(0.03, 0.03, 0.6, 5), planks(DARKWOOD, 4.0), Vector3(-0.55 + sx * 0.3, 1.75, -0.6))
	L.part(b, L.prism([Vector2(-0.5, 0), Vector2(0, 0.28), Vector2(0.5, 0)], 0.6), L.mat(Color(0.95, 0.45, 0.35), {"p": L.P_RIBS, "c2": Color(0.7, 0.3, 0.25), "s": 6.0}), Vector3(-0.55, 2.03, -0.6))
	var hay: = Props.haystack(0.45)
	hay.position = Vector3(-0.6, 1.46, -0.6)
	b.add_child(hay)

	L.part(b, L.cyl(0.02, 0.02, 0.8, 4), planks(DARKWOOD, 4.0), Vector3(0.1, 1.1, -0.9))
	var flag: = Props.anim(b, Vector3(0.1, 1.42, -0.9), "sway", 2.2, 0.15)
	L.part(flag, L.rbox(Vector3(0.36, 0.22, 0.02), 0.02), L.mat(Color(0.5, 0.75, 1.0)), Vector3(0.19, 0, 0))
	for sx in [-1, 1]:
		L.part(flag, L.sph(0.5, 8), L.mat(Color(1, 1, 1)), Vector3(0.19 + sx * 0.08, 0.02, 0.02), Vector3(0, 0, sx * 30), Vector3(0.12, 0.06, 0.02))
	return root
