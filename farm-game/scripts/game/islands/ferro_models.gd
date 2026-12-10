extends RefCounted



const L = preload("res://scripts/lib.gd")
const Props = preload("res://scripts/props.gd")
const Models = preload("res://scripts/game/models.gd")
const WOOD: = Models.WOOD
const DARKWOOD: = Models.DARKWOOD

const RUBBER: = Color(0.27, 0.27, 0.31)
const TIN: = Color(0.72, 0.75, 0.8)
const RUST: = Color(0.66, 0.34, 0.18)


static func planks(c: = WOOD, s: = 2.0) -> ShaderMaterial:
	return Models.planks(c, s)


static func make(kind: String, _level: = 1) -> Node3D:
	match kind:
		"obs_pneus": return tire_pile()
		"obs_carro": return old_car()
		"obs_geladeira": return fridge()
		"obs_arame": return wire_reel()
		"obs_latas": return can_pile()
		"rataria": return rat_can()
		"galinheiro_lata": return tin_coop()
		"cercado_sucata": return junk_pen()
	return null


static func product(name: String) -> Node3D:
	var n: = Node3D.new()
	match name:
		"sucata":
			L.part(n, L.cyl(0.1, 0.1, 0.22, 10), can_mat(Color(0.85, 0.25, 0.2)), Vector3(-0.08, -0.04, 0), Vector3(0, 0, 70))
			L.part(n, L.torus(0.03, 0.08), metal(), Vector3(0.1, 0.06, 0.05), Vector3(70, 0, 0))
			L.part(n, L.rbox(Vector3(0.16, 0.04, 0.12), 0.01), L.mat(RUST, {"p": L.P_MOTTLE, "c2": RUST.darkened(0.3), "s": 8.0}), Vector3(0.08, -0.12, -0.04), Vector3(0, 30, 10))
		"parafuso":
			L.part(n, L.cyl(0.05, 0.05, 0.3, 8), L.mat(TIN, {"p": L.P_RIBS, "c2": TIN.darkened(0.35), "s": 14.0, "gloss": 1.0}), Vector3(0, -0.04, 0))
			L.part(n, L.cyl(0.13, 0.13, 0.07, 6), metal(), Vector3(0, 0.14, 0))
		"ovo_lata":
			L.part(n, L.sph(0.2, 14), L.mat(TIN, {"gloss": 1.0, "rim": 0.6}), Vector3.ZERO, Vector3.ZERO, Vector3(0.85, 1.12, 0.85))
			L.part(n, L.torus(0.15, 0.18), L.mat(Color(0.95, 0.8, 0.3), {"gloss": 1.0}), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.0))
		"palha_aco":
			var pm: = L.mat(Color(0.7, 0.72, 0.76), {"p": L.P_STRAW, "c2": Color(0.5, 0.52, 0.56), "s": 10.0, "gloss": 0.8, "rim": 0.6})
			L.part(n, L.sph(0.17, 10), pm)
			for k in 4:
				var a: = TAU * k / 4.0
				L.part(n, L.sph(0.1, 8), pm, Vector3(cos(a) * 0.12, sin(k * 1.3) * 0.06, sin(a) * 0.12))
		"doce_lata":
			L.part(n, L.cyl(0.15, 0.15, 0.3, 14), can_mat(Color(0.85, 0.35, 0.5)))
			L.part(n, L.cyl(0.15, 0.15, 0.02, 14), metal(), Vector3(0, 0.16, 0))
		"abopneu":
			L.part(n, L.torus(0.1, 0.22), L.mat(RUBBER, {"p": L.P_RIBS, "c2": RUBBER.lightened(0.15), "s": 12.0}), Vector3.ZERO, Vector3(90, 0, 0))
			L.part(n, L.cyl(0.11, 0.11, 0.1, 10), L.mat(Color(1.0, 0.55, 0.15)), Vector3.ZERO, Vector3(90, 0, 0))
			L.part(n, L.cyl(0.015, 0.02, 0.1, 5), L.mat(Color(0.35, 0.55, 0.2)), Vector3(0, 0.26, 0))
		_:
			n.free()
			return null
	return n


static func metal() -> ShaderMaterial:
	return L.mat(TIN, {"gloss": 1.0, "rim": 0.5})


static func can_mat(c: Color) -> ShaderMaterial:
	return L.mat(c, {"p": L.P_STRIPES, "c2": TIN, "s": 3.0, "gloss": 0.8, "rim": 0.4})


static func rubber() -> ShaderMaterial:
	return L.mat(RUBBER, {"p": L.P_RIBS, "c2": RUBBER.lightened(0.12), "s": 10.0, "rim": 0.35})



static func tire(parent: Node3D, pos: Vector3, r: = 0.4, rot: = Vector3.ZERO) -> void :
	L.part(parent, L.torus(r * 0.5, r), rubber(), pos, rot, Vector3(1.0, 1.6, 1.0))



static func tire_pile() -> Node3D:
	var root: = Node3D.new()
	for k in 3:
		tire(root, Vector3(sin(k * 1.7) * 0.05, 0.1 + k * 0.17, cos(k * 2.3) * 0.05), 0.36 - (k % 2) * 0.02, Vector3(sin(k * 2.0) * 6, 0, cos(k * 1.3) * 6))
	tire(root, Vector3(0.38, 0.3, 0.25), 0.3, Vector3(75, 30, 0))

	L.part(root, L.torus(0.18, 0.37), L.mat(Color(0.95, 0.95, 0.92), {"p": L.P_STRIPES, "c2": Color(0.3, 0.6, 0.95), "s": 3.0, "rim": 0.5}), Vector3(0, 0.61, 0), Vector3.ZERO, Vector3(1.0, 1.6, 1.0))
	L.part(root, L.cyl(0.22, 0.22, 0.06, 10), L.mat(Color(0.4, 0.28, 0.2)), Vector3(0, 0.63, 0))
	var g: = Props.anim(root, Vector3(0, 0.65, 0), "sway", 1.7, 0.08)
	var leaf: = L.mat(Color(0.45, 0.7, 0.3), {"wind": 0.05, "rim": 0.4})
	for k in 3:
		L.part(g, L.sph(0.1, 6), leaf, Vector3(cos(k * 2.1) * 0.08, 0.1, sin(k * 2.1) * 0.08), Vector3(0, - k * 120, 50), Vector3(0.25, 1.4, 0.6))
		L.part(g, L.sph(0.06, 6), L.mat([Color(1, 0.4, 0.5), Color(1, 0.85, 0.2), Color(0.7, 0.5, 1)][k], {"rim": 0.5}), Vector3(cos(k * 2.1 + 1.0) * 0.1, 0.22 + k * 0.04, sin(k * 2.1 + 1.0) * 0.1))
	return root



static func old_car() -> Node3D:
	var root: = Node3D.new()
	var b: = L.pivot(root, Vector3(0, 0, 0), Vector3(0, 0, -4))
	var paint: = Color(0.3, 0.62, 0.7)
	var body: = L.mat(paint, {"p": L.P_SPOTS, "c2": RUST, "s": 2.2, "gloss": 0.5, "rim": 0.4})
	L.part(b, L.rbox(Vector3(1.8, 0.45, 1.0), 0.16), body, Vector3(0, 0.45, 0))
	L.part(b, L.rbox(Vector3(1.0, 0.42, 0.9), 0.18), body, Vector3(-0.15, 0.85, 0))
	var glass: = L.mat(Color(0.35, 0.5, 0.62), {"gloss": 1.0, "rim": 0.6})
	L.part(b, L.rbox(Vector3(0.06, 0.3, 0.78), 0.03), glass, Vector3(0.36, 0.86, 0), Vector3(0, 0, 18))
	for sz in [-1, 1]:
		L.part(b, L.rbox(Vector3(0.75, 0.26, 0.04), 0.03), glass, Vector3(-0.15, 0.88, sz * 0.46))

	L.part(b, L.rbox(Vector3(0.08, 0.12, 1.04), 0.04), metal(), Vector3(0.92, 0.34, 0))
	L.part(b, L.rbox(Vector3(0.08, 0.12, 1.04), 0.04), metal(), Vector3(-0.92, 0.34, 0))
	L.part(b, L.sph(0.09, 8), L.mat(Color(1.0, 0.95, 0.7), {"gloss": 1.0, "emit": 0.2}), Vector3(0.9, 0.52, 0.3))
	L.part(b, L.sph(0.09, 8), L.mat(Color(1.0, 0.95, 0.7), {"gloss": 1.0}), Vector3(0.95, 0.3, -0.32))

	for p: Vector3 in [Vector3(0.55, 0.22, 0.5), Vector3(-0.55, 0.22, 0.5), Vector3(-0.55, 0.22, -0.5)]:
		tire(root, p, 0.22, Vector3(90, 0, 0))
	L.part(root, L.rbox(Vector3(0.3, 0.2, 0.18), 0.02), L.mat(Color(0.75, 0.35, 0.25), {"p": L.P_BRICKS, "c2": Color(0.55, 0.25, 0.18), "s": 4.0}), Vector3(0.55, 0.1, -0.45))

	var bush: = Props.anim(b, Vector3(-0.3, 1.07, 0.1), "sway", 1.4, 0.05)
	var leaf: = L.mat(Color(0.4, 0.66, 0.28), {"p": L.P_MOTTLE, "c2": Color(0.28, 0.5, 0.2), "s": 4.0, "wind": 0.03, "rim": 0.4})
	L.part(bush, L.sph(0.2, 8), leaf, Vector3.ZERO, Vector3.ZERO, Vector3(1.2, 0.8, 1.0))
	L.part(bush, L.sph(0.14, 8), leaf, Vector3(0.15, 0.08, -0.1))
	return root



static func fridge() -> Node3D:
	var root: = Node3D.new()
	var white: = L.mat(Color(0.92, 0.93, 0.88), {"gloss": 0.7, "rim": 0.5})
	L.part(root, L.rbox(Vector3(1.6, 0.6, 0.78), 0.1), white, Vector3(0, 0.3, 0), Vector3(0, 6, 0))
	L.part(root, L.rbox(Vector3(0.05, 0.56, 0.74), 0.02), L.mat(Color(0.7, 0.72, 0.7)), Vector3(0.25, 0.32, 0.02), Vector3(0, 6, 0))

	var door: = L.pivot(root, Vector3(0.8, 0.62, -0.38), Vector3(0, 0, 0))
	L.part(door, L.rbox(Vector3(0.55, 0.06, 0.76), 0.03), white, Vector3(-0.27, 0.0, 0.38), Vector3(0, 0, -22))
	L.part(door, L.rbox(Vector3(0.3, 0.05, 0.05), 0.02), metal(), Vector3(-0.3, 0.08, 0.72), Vector3(0, 0, -22))

	for k in 3:
		L.part(root, L.sph(0.05, 6), L.mat([Color(1, 0.3, 0.3), Color(0.3, 0.6, 1), Color(1, 0.85, 0.2)][k], {"gloss": 0.8}), Vector3(-0.5 + k * 0.22, 0.61, 0.1 - k * 0.08), Vector3.ZERO, Vector3(1, 0.4, 1))

	L.part(root, L.sph(0.35, 10), L.mat(Color(0.55, 0.8, 0.3), {"gloss": 1.0, "rim": 0.5}), Vector3(0.55, 0.01, 0.55), Vector3.ZERO, Vector3(1.3, 0.06, 0.9))
	var peek: = Props.anim(root, Vector3(0.62, 0.66, 0.0), "bob", 0.8, 0.03, 0.5)
	L.part(peek, L.cyl(0.12, 0.12, 0.08, 10), L.mat(Color(1.0, 0.8, 0.25), {"p": L.P_DOTS, "c2": Color(0.9, 0.6, 0.1), "s": 6.0}), Vector3.ZERO, Vector3(0, 0, -10))
	return root



static func wire_reel() -> Node3D:
	var root: = Node3D.new()
	var wood: = planks(Color(0.7, 0.52, 0.32), 3.0)
	for sz in [-1, 1]:
		L.part(root, L.cyl(0.42, 0.42, 0.07, 14), wood, Vector3(0, 0.42, sz * 0.25), Vector3(90, 0, 0))
	L.part(root, L.cyl(0.28, 0.28, 0.46, 14), L.mat(Color(0.75, 0.5, 0.3), {"p": L.P_RIBS, "c2": Color(0.5, 0.32, 0.18), "s": 22.0, "gloss": 0.9}), Vector3(0, 0.42, 0), Vector3(90, 0, 0))
	L.part(root, L.cyl(0.07, 0.07, 0.62, 8), planks(DARKWOOD, 3.0), Vector3(0, 0.42, 0), Vector3(90, 0, 0))
	var wire: = L.mat(Color(0.75, 0.5, 0.3), {"gloss": 0.9})
	for k in 3:
		L.part(root, L.torus(0.1, 0.13), wire, Vector3(0.3 + k * 0.08, 0.04, 0.25 - k * 0.12), Vector3(0, 0, 20 + k * 30), Vector3(1.0, 0.4, 1.0))
	return root



static func can_pile() -> Node3D:
	var root: = Node3D.new()
	var cols: = [Color(0.85, 0.25, 0.2), Color(0.25, 0.55, 0.85), Color(0.95, 0.75, 0.2), Color(0.35, 0.7, 0.35)]
	var i: = 0
	for row in 3:
		for k in 3 - row:
			L.part(root, L.cyl(0.11, 0.11, 0.24, 10), can_mat(cols[i % 4]), Vector3((k - (2 - row) * 0.5) * 0.24, 0.12 + row * 0.25, sin(i * 1.3) * 0.04), Vector3(0, i * 40, 0))
			i += 1
	L.part(root, L.cyl(0.11, 0.11, 0.24, 10), can_mat(cols[1]), Vector3(0.2, 0.11, 0.32), Vector3(90, 30, 0))
	L.part(root, L.cyl(0.1, 0.1, 0.03, 10), metal(), Vector3(-0.3, 0.02, 0.3), Vector3(0, 0, 8))
	return root



static func rat_can() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.5, 0.01)
	L.part(b, L.rbox(Vector3(1.8, 0.1, 1.8), 0.04), L.mat(Color(0.55, 0.5, 0.45), {"p": L.P_MOTTLE, "c2": Color(0.42, 0.38, 0.34), "s": 3.0}), Vector3(0, 0.05, 0))
	L.part(b, L.cyl(0.62, 0.62, 1.4, 18), L.mat(Color(0.85, 0.25, 0.2), {"p": L.P_STRIPES, "c2": TIN, "s": 2.0, "gloss": 0.8, "rim": 0.4}), Vector3(0, 0.66, -0.1), Vector3(90, 0, 0))
	L.part(b, L.torus(0.58, 0.66), metal(), Vector3(0, 0.66, 0.6), Vector3(90, 0, 0))
	L.part(b, L.cyl(0.58, 0.58, 0.02, 18), L.mat(Color(0.25, 0.18, 0.15)), Vector3(0, 0.66, 0.58), Vector3(90, 0, 0))

	var lid: = L.pivot(b, Vector3(0.6, 0.66, 0.62), Vector3(0, 55, 0))
	L.part(lid, L.cyl(0.6, 0.6, 0.04, 18), metal(), Vector3(-0.6, 0, 0), Vector3(90, 0, 0))

	L.part(b, L.rbox(Vector3(0.36, 0.5, 0.05), 0.05), planks(Color(0.7, 0.5, 0.3), 5.0), Vector3(0, 0.4, 0.6))
	L.part(b, L.sph(0.025, 6), L.mat(Color(0.95, 0.8, 0.3)), Vector3(0.11, 0.4, 0.64))
	L.part(b, L.rbox(Vector3(0.36, 0.04, 0.4), 0.02), planks(WOOD, 5.0), Vector3(0, 0.12, 0.78), Vector3(-20, 0, 0))
	L.part(b, L.cyl(0.12, 0.12, 0.05, 10), L.mat(Color(1.0, 0.92, 0.6), {"emit": 0.3}), Vector3(0.38, 0.95, 0.6), Vector3(90, 0, 0))

	L.part(b, L.cyl(0.05, 0.05, 0.5, 6), metal(), Vector3(-0.3, 1.45, -0.4), Vector3(0, 0, 12))
	L.part(b, L.sph(0.11, 8), metal(), Vector3(-0.35, 1.72, -0.4), Vector3.ZERO, Vector3(1.0, 0.5, 1.4))

	L.part(b, L.cyl(0.03, 0.03, 0.6, 6), L.mat(DARKWOOD), Vector3(0.75, 0.35, 0.65))
	L.part(b, L.prism([Vector2(-0.18, -0.12), Vector2(0.18, -0.12), Vector2(-0.18, 0.12)], 0.08), L.mat(Color(1.0, 0.82, 0.25), {"p": L.P_DOTS, "c2": Color(0.9, 0.6, 0.1), "s": 6.0}), Vector3(0.75, 0.72, 0.65))
	return root



static func tin_coop() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.6, 0.012)
	var sheet: = L.mat(Color(0.6, 0.68, 0.74), {"p": L.P_RIBS, "c2": Color(0.45, 0.52, 0.58), "s": 9.0, "gloss": 0.7, "rim": 0.4})
	var rust: = L.mat(RUST, {"p": L.P_RIBS, "c2": RUST.darkened(0.3), "s": 8.0, "rim": 0.3})
	L.part(b, L.rbox(Vector3(2.6, 0.14, 2.4), 0.05), L.mat(Color(0.45, 0.45, 0.48), {"p": L.P_BRICKS, "c2": Color(0.35, 0.35, 0.38), "s": 2.0}), Vector3(0, 0.07, 0))
	L.part(b, L.rbox(Vector3(2.2, 1.2, 1.8), 0.05), sheet, Vector3(0, 0.75, -0.1))
	L.part(b, L.prism([Vector2(-1.3, 0), Vector2(0, 0.75), Vector2(1.3, 0)], 2.1), rust, Vector3(0, 1.35, -0.1))

	var rv: = L.mat(Color(0.95, 0.8, 0.3), {"gloss": 1.0})
	for sx in [-1, 1]:
		for k in 4:
			L.part(b, L.sph(0.04, 6), rv, Vector3(sx * 1.0, 0.35 + k * 0.28, 0.81))

	L.part(b, L.cyl(0.36, 0.36, 0.06, 16), L.mat(Color(0.3, 0.25, 0.22)), Vector3(0, 0.6, 0.82), Vector3(90, 0, 0))
	L.part(b, L.torus(0.34, 0.42), L.mat(Color(0.95, 0.8, 0.3), {"gloss": 1.0}), Vector3(0, 0.6, 0.82), Vector3(90, 0, 0))
	L.part(b, L.rbox(Vector3(0.45, 0.04, 0.7), 0.02), sheet, Vector3(0, 0.25, 1.1), Vector3(-25, 0, 0))

	var gear: = Props.anim(b, Vector3(0.75, 1.05, 0.84), "spin", 1.2, 0.1)
	L.part(gear, L.cyl(0.22, 0.22, 0.06, 8), L.mat(Color(0.85, 0.6, 0.2), {"gloss": 0.9}), Vector3.ZERO, Vector3(90, 0, 0))
	L.part(gear, L.cyl(0.08, 0.08, 0.08, 8), metal(), Vector3.ZERO, Vector3(90, 0, 0))

	L.part(b, L.cyl(0.03, 0.03, 0.5, 6), metal(), Vector3(-0.6, 1.95, -0.1))
	L.part(b, L.lathe([Vector2(0.0, 0.0), Vector2(0.25, 0.08), Vector2(0.3, 0.14), Vector2(0.0, 0.02)], 12), metal(), Vector3(-0.6, 2.2, -0.1), Vector3(-40, 0, 0))
	L.part(b, L.sph(0.05, 6), L.mat(Color(1.0, 0.25, 0.2), {"emit": 0.6}), Vector3(-0.6, 2.32, 0.0))

	L.part(b, L.cyl(0.04, 0.04, 2.0, 8), metal(), Vector3(0, 0.3, -1.15), Vector3(0, 0, 90))
	return root



static func junk_pen() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.5, 0.008)
	L.part(b, L.rbox(Vector3(2.9, 0.06, 2.9), 0.03), L.mat(Color(0.55, 0.48, 0.38), {"p": L.P_MOTTLE, "c2": Color(0.45, 0.4, 0.32), "s": 3.0}), Vector3(0, 0.03, 0))
	var cols: = [Color(0.85, 0.3, 0.25), Color(0.3, 0.55, 0.8), Color(0.95, 0.8, 0.3), Color(0.4, 0.7, 0.4), Color(0.8, 0.8, 0.78)]
	var post: = planks(DARKWOOD, 5.0)
	var i: = 0
	for side in 4:
		for k in 3:
			if side == 0 and k == 1:
				continue
			var u: = (k - 1) * 0.9
			var pos: Vector3 = [Vector3(u, 0, 1.35), Vector3(1.35, 0, u), Vector3(u, 0, -1.35), Vector3(-1.35, 0, u)][side]
			var yaw: = 0.0 if side % 2 == 0 else 90.0
			var cm: = L.mat(cols[i % 5], {"p": L.P_PLANKS, "c2": (cols[i % 5] as Color).darkened(0.3), "s": 4.0, "rim": 0.3})
			L.part(b, L.rbox(Vector3(0.8, 0.5 + (i % 3) * 0.1, 0.06), 0.03), cm, pos + Vector3(0, 0.35, 0), Vector3(0, yaw, (i % 2) * 6 - 3))
			i += 1
	for p: Vector3 in [Vector3(1.35, 0, 1.35), Vector3(-1.35, 0, 1.35), Vector3(1.35, 0, -1.35), Vector3(-1.35, 0, -1.35)]:
		L.part(b, L.cyl(0.06, 0.07, 0.8, 6), post, p + Vector3(0, 0.4, 0))

	var sheet: = L.mat(Color(0.62, 0.66, 0.7), {"p": L.P_RIBS, "c2": Color(0.45, 0.5, 0.55), "s": 9.0, "gloss": 0.6})
	for sx in [-1, 1]:
		L.part(b, L.cyl(0.04, 0.04, 0.9, 6), post, Vector3(sx * 0.55, 0.45, -1.0))
	L.part(b, L.rbox(Vector3(1.4, 0.05, 0.8), 0.02), sheet, Vector3(0, 0.95, -0.85), Vector3(-12, 0, 0))

	tire(b, Vector3(0.6, 0.1, 0.35), 0.3)
	for k in 3:
		L.part(b, L.cyl(0.07, 0.07, 0.16, 8), can_mat(cols[k]), Vector3(0.6 + cos(k * 2.1) * 0.08, 0.18, 0.35 + sin(k * 2.1) * 0.08), Vector3(30, k * 50, 20))

	L.part(b, L.rbox(Vector3(0.6, 0.3, 0.05), 0.04), planks(WOOD, 5.0), Vector3(-0.7, 0.85, 1.38), Vector3(0, 0, 5))
	return root
