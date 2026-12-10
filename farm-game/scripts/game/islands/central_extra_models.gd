extends RefCounted


const L = preload("res://scripts/lib.gd")
const Props = preload("res://scripts/props.gd")
const Models = preload("res://scripts/game/models.gd")
const WOOD: = Models.WOOD
const DARKWOOD: = Models.DARKWOOD


static func make(kind: String, _level: = 1) -> Node3D:
	match kind:
		"laguinho": return duck_pond()
		"cabril": return goat_pen()
	return null


static func product(name: String) -> Node3D:
	var n: = Node3D.new()
	match name:
		"ovo_pata":
			L.part(n, L.sph(0.22, 14), L.mat(Color(0.82, 0.92, 0.88), {"gloss": 0.6, "rim": 0.5, "p": L.P_DOTS, "c2": Color(0.72, 0.84, 0.8), "s": 7.0}), Vector3.ZERO, Vector3.ZERO, Vector3(0.85, 1.15, 0.85))
		"leite_cabra":
			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.14, -0.2), Vector2(0.15, 0.05), Vector2(0.07, 0.16), Vector2(0.07, 0.24), Vector2(0.0, 0.24)], 12), L.mat(Color(0.98, 0.97, 0.9), {"gloss": 0.9, "rim": 0.6}))
			L.part(n, L.cyl(0.08, 0.08, 0.05, 10), L.mat(Color(0.35, 0.7, 0.35), {"gloss": 0.6}), Vector3(0, 0.26, 0))
			L.part(n, L.cyl(0.152, 0.152, 0.08, 12), L.mat(Color(0.35, 0.7, 0.35)), Vector3(0, -0.05, 0))
		"queijo_cabra":

			L.part(n, L.cyl(0.13, 0.13, 0.36, 14), L.mat(Color(0.98, 0.96, 0.88), {"p": L.P_DOTS, "c2": Color(0.5, 0.7, 0.35), "s": 9.0, "rim": 0.5}), Vector3.ZERO, Vector3(0, 0, 90))
			L.part(n, L.cyl(0.13, 0.13, 0.02, 14), L.mat(Color(1, 0.99, 0.95)), Vector3(0.19, 0, 0), Vector3(0, 0, 90))
		_:
			n.free()
			return null
	return n



static func duck_pond() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.4, 0.006)
	L.part(b, L.lathe([Vector2(1.35, 0.0), Vector2(1.32, 0.12), Vector2(1.15, 0.14), Vector2(1.08, 0.04), Vector2(0.0, 0.04)], 18), L.mat(Color(0.66, 0.62, 0.58), {"p": L.P_MOTTLE, "c2": Color(0.5, 0.48, 0.46), "s": 4.0}))
	L.part(b, L.cyl(1.12, 1.12, 0.04, 18), L.mat(Color(0.3, 0.62, 0.9), {"gloss": 1.0, "rim": 0.4}), Vector3(0, 0.08, 0))

	var house: = L.pivot(b, Vector3(-0.35, 0, -0.35), Vector3(0, 30, 0))
	for p: Vector3 in [Vector3(-0.3, 0, -0.25), Vector3(0.3, 0, -0.25), Vector3(-0.3, 0, 0.25), Vector3(0.3, 0, 0.25)]:
		L.part(house, L.cyl(0.035, 0.035, 0.4, 6), L.mat(DARKWOOD), p + Vector3(0, 0.2, 0))
	L.part(house, L.rbox(Vector3(0.8, 0.06, 0.7), 0.02), Models.planks(WOOD, 4.0), Vector3(0, 0.4, 0))
	L.part(house, L.rbox(Vector3(0.62, 0.45, 0.55), 0.04), Models.planks(Color(0.95, 0.85, 0.4), 4.0), Vector3(0, 0.66, 0))
	for sx in [1, -1]:
		L.part(house, L.rbox(Vector3(0.45, 0.06, 0.7), 0.03), L.mat(Models.RED, {"p": L.P_SHINGLES, "c2": Models.RED.darkened(0.3), "s": 3.0}), Vector3(sx * 0.2, 0.99, 0), Vector3(0, 0, - sx * 35))
	L.part(house, L.prism([Vector2(-0.31, 0), Vector2(0.31, 0), Vector2(0, 0.22)], 0.54), Models.planks(Color(0.95, 0.85, 0.4), 4.0), Vector3(0, 0.88, 0))
	L.part(house, L.sph(0.13, 10), L.mat(Color(0.08, 0.08, 0.1)), Vector3(0, 0.62, 0.27), Vector3.ZERO, Vector3(1.0, 1.2, 0.3))

	L.part(house, L.rbox(Vector3(0.25, 0.03, 0.7), 0.01), Models.planks(WOOD, 6.0), Vector3(0, 0.22, 0.6), Vector3(32, 0, 0))

	var duck: = Props.anim(b, Vector3(0.5, 0.12, 0.35), "bob", 1.6, 0.03)
	L.part(duck, L.sph(0.12, 10), L.mat(Color(1.0, 0.85, 0.15), {"gloss": 0.7}), Vector3.ZERO, Vector3.ZERO, Vector3(1.2, 0.8, 1.0))
	L.part(duck, L.sph(0.07, 8), L.mat(Color(1.0, 0.85, 0.15), {"gloss": 0.7}), Vector3(0.08, 0.1, 0))
	L.part(duck, L.sph(0.03, 6), L.mat(Color(1.0, 0.5, 0.1)), Vector3(0.15, 0.1, 0), Vector3.ZERO, Vector3(1.4, 0.5, 1.0))

	var reed: = L.mat(Color(0.45, 0.7, 0.3), {"wind": 0.05})
	for k in 4:
		var a: = 2.2 + k * 0.25
		var h: = 0.5 + (k % 2) * 0.2
		L.part(b, L.cyl(0.015, 0.02, h, 5), reed, Vector3(cos(a) * 1.2, h * 0.5, sin(a) * 1.2))
		L.part(b, L.cap(0.04, 0.16), L.mat(Color(0.45, 0.28, 0.16)), Vector3(cos(a) * 1.2, h, sin(a) * 1.2))
	return root



static func goat_pen() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.3, 0.006)
	var stone: = L.mat(Models.STONE, {"p": L.P_BRICKS, "c2": Color(0.55, 0.53, 0.58), "s": 3.0})
	L.part(b, L.rbox(Vector3(1.3, 0.9, 1.0), 0.06), stone, Vector3(-0.55, 0.45, -0.6))
	for sx in [1, -1]:
		L.part(b, L.rbox(Vector3(0.82, 0.08, 1.15), 0.03), Models.planks(Color(0.5, 0.36, 0.26), 4.0), Vector3(-0.55 + sx * 0.33, 1.08, -0.6), Vector3(0, 0, - sx * 35))
	L.part(b, L.prism([Vector2(-0.65, 0), Vector2(0.65, 0), Vector2(0, 0.45)], 0.98), stone, Vector3(-0.55, 0.9, -0.6))
	L.part(b, L.rbox(Vector3(0.45, 0.6, 0.05), 0.03), Models.planks(Color(0.62, 0.4, 0.22), 5.0), Vector3(-0.55, 0.3, -0.09))

	L.part(b, L.cyl(0.015, 0.015, 0.4, 5), L.mat(DARKWOOD), Vector3(-0.55, 1.5, -0.6))
	var vane: = Props.anim(b, Vector3(-0.55, 1.7, -0.6), "spin_y", 0.6, 0.0)
	L.part(vane, L.rbox(Vector3(0.3, 0.14, 0.03), 0.02), L.mat(Color(0.2, 0.2, 0.24)), Vector3.ZERO)
	L.part(vane, L.cyl(0.0, 0.025, 0.12, 5), L.mat(Color(0.2, 0.2, 0.24)), Vector3(0.12, 0.1, 0), Vector3(0, 0, -30))

	var rock: = L.mat(Color(0.6, 0.58, 0.62), {"p": L.P_MOTTLE, "c2": Color(0.46, 0.45, 0.5), "s": 3.0, "grad": 0.4})
	L.part(b, L.sph(0.5, 8), rock, Vector3(0.65, 0.2, 0.35), Vector3(10, 30, 0), Vector3(1.2, 0.75, 1.0))
	L.part(b, L.sph(0.32, 7), rock, Vector3(0.75, 0.62, 0.3), Vector3(0, 60, 10), Vector3(1.1, 0.8, 1.0))
	L.part(b, L.sph(0.18, 6), rock, Vector3(0.7, 0.9, 0.3), Vector3(20, 0, 0))

	L.part(b, L.sph(0.08, 6), L.mat(Color(0.4, 0.72, 0.3)), Vector3(0.72, 1.05, 0.3), Vector3.ZERO, Vector3(1.0, 1.5, 1.0))

	var post: = Models.planks(WOOD, 5.0)
	for k in 5:
		L.part(b, L.cyl(0.04, 0.05, 0.55, 6), post, Vector3(-1.3 + k * 0.65, 0.27, 1.3))
	L.part(b, L.rbox(Vector3(2.7, 0.06, 0.04), 0.02), post, Vector3(0, 0.4, 1.3))
	L.part(b, L.rbox(Vector3(2.7, 0.06, 0.04), 0.02), post, Vector3(0, 0.2, 1.3))

	L.part(b, L.cyl(0.15, 0.12, 0.25, 10), L.mat(Color(0.75, 0.78, 0.82), {"gloss": 0.8}), Vector3(-0.1, 0.12, 0.55))
	L.part(b, L.cyl(0.13, 0.13, 0.02, 10), L.mat(Color(1, 1, 0.98)), Vector3(-0.1, 0.24, 0.55))
	return root
