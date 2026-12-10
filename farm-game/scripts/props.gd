extends RefCounted


const L = preload("res://scripts/lib.gd")
const Anim = preload("res://scripts/anim.gd")

const RED: = Color(0.86, 0.2, 0.17)
const CREAM: = Color(0.98, 0.93, 0.8)
const WOOD: = Color(0.66, 0.44, 0.26)
const DARKWOOD: = Color(0.42, 0.27, 0.17)
const STONE: = Color(0.74, 0.72, 0.76)
const GOLD: = Color(1.0, 0.78, 0.15)
const LEAF: = Color(0.36, 0.72, 0.25)
const ROOF: = Color(0.36, 0.33, 0.45)


static func anim(parent: Node, pos: Vector3, mode: String, speed: float, amp: float, phase: = 0.0) -> Node3D:
	var n: = Anim.new()
	n.position = pos
	n.mode = mode
	n.speed = speed
	n.amp = amp
	n.phase = phase
	parent.add_child(n)
	return n


static func barn() -> Node3D:
	var root: = Node3D.new()
	var b: = anim(root, Vector3.ZERO, "breathe", 1.6, 0.012)
	var red: = L.mat(RED, {"p": L.P_PLANKS, "c2": Color(0.5, 0.1, 0.1), "s": 1.2})
	var white: = L.mat(Color(1, 0.98, 0.94))
	var roof: = L.mat(ROOF, {"p": L.P_SHINGLES, "c2": Color(0.2, 0.18, 0.28), "s": 1.3})
	L.part(b, L.rbox(Vector3(3.1, 0.3, 2.5), 0.08), L.mat(STONE, {"p": L.P_BRICKS, "c2": Color(0.5, 0.48, 0.52), "s": 1.5}), Vector3(0, 0.15, 0))
	L.part(b, L.rbox(Vector3(2.9, 1.6, 2.3), 0.06), red, Vector3(0, 1.05, 0))
	L.part(b, L.prism([Vector2(-1.45, 0), Vector2(-1.1, 0.66), Vector2(0, 1.15), Vector2(1.1, 0.66), Vector2(1.45, 0)], 2.74), red, Vector3(0, 1.8, 0))
	L.part(b, L.prism([Vector2(-1.68, -0.08), Vector2(-1.22, 0.74), Vector2(0, 1.3), Vector2(1.22, 0.74), Vector2(1.68, -0.08), Vector2(1.5, -0.08), Vector2(1.1, 0.62), Vector2(0, 1.1), Vector2(-1.1, 0.62), Vector2(-1.5, -0.08)].slice(0, 5), 2.7), roof, Vector3(0, 1.86, 0))
	for sx in [-1, 1]:
		L.part(b, L.rbox(Vector3(0.14, 1.65, 0.14), 0.03), white, Vector3(sx * 1.42, 1.05, 1.12))
	L.part(b, L.rbox(Vector3(3.0, 0.12, 0.1), 0.03), white, Vector3(0, 1.84, 1.14))

	var door: = L.pivot(b, Vector3(0, 0.95, 1.16))
	L.part(door, L.rbox(Vector3(1.3, 1.3, 0.08), 0.03), white)
	L.part(door, L.rbox(Vector3(1.1, 1.1, 0.1), 0.02), L.mat(Color(0.7, 0.14, 0.13), {"p": L.P_PLANKS, "c2": Color(0.45, 0.08, 0.08), "s": 1.5}))
	L.part(door, L.rbox(Vector3(1.5, 0.1, 0.12), 0.02), white, Vector3.ZERO, Vector3(0, 0, 45))
	L.part(door, L.rbox(Vector3(1.5, 0.1, 0.12), 0.02), white, Vector3.ZERO, Vector3(0, 0, -45))

	L.part(b, L.cyl(0.3, 0.3, 0.08, 20), white, Vector3(0, 2.3, 1.36), Vector3(90, 0, 0))
	L.part(b, L.cyl(0.22, 0.22, 0.1, 20), L.mat(Color(0.15, 0.12, 0.2)), Vector3(0, 2.3, 1.37), Vector3(90, 0, 0))
	L.part(b, L.sph(0.2, 12), L.mat(Color(0.95, 0.8, 0.3), {"p": L.P_STRAW, "c2": Color(0.8, 0.6, 0.15)}), Vector3(0, 2.2, 1.36), Vector3.ZERO, Vector3(1, 0.6, 0.5))

	L.part(b, L.cyl(0.025, 0.025, 0.6, 6), L.mat(Color(0.2, 0.2, 0.25)), Vector3(0, 3.4, 0.6))
	var vane: = anim(b, Vector3(0, 3.7, 0.6), "spin_y", 0.8, 0.0)
	var blk: = L.mat(Color(0.18, 0.18, 0.22), {"gloss": 0.6})
	L.part(vane, L.rbox(Vector3(0.7, 0.04, 0.04), 0.01), blk)
	L.part(vane, L.cyl(0.0, 0.08, 0.18, 4), blk, Vector3(0.4, 0, 0), Vector3(0, 0, -90))
	L.part(vane, L.sph(0.13, 10), blk, Vector3(0, 0.16, 0), Vector3.ZERO, Vector3(1.3, 1, 0.3))
	L.part(vane, L.sph(0.07, 8), L.mat(RED), Vector3(0.12, 0.3, 0), Vector3.ZERO, Vector3(1, 1, 0.3))
	return root


static func silo() -> Node3D:
	var root: = Node3D.new()
	var b: = anim(root, Vector3.ZERO, "sway", 1.1, 0.012)
	L.part(b, L.lathe([Vector2(0.78, 0), Vector2(0.78, 0.15), Vector2(0.7, 0.2), Vector2(0.7, 2.7)], 24), L.mat(Color(0.82, 0.86, 0.92), {"p": L.P_STRIPES, "c2": Color(0.62, 0.68, 0.78), "s": 1.0, "gloss": 0.7}))
	L.part(b, L.lathe([Vector2(0.76, 2.68), Vector2(0.7, 2.95), Vector2(0.5, 3.25), Vector2(0.2, 3.42), Vector2(0.0, 3.45)], 24), L.mat(RED, {"gloss": 0.6}))
	L.part(b, L.sph(0.08, 8), L.mat(GOLD, {"gloss": 1.0}), Vector3(0, 3.5, 0))
	var metal: = L.mat(Color(0.3, 0.3, 0.36))
	for sx in [-1, 1]:
		L.part(b, L.cyl(0.02, 0.02, 2.6, 6), metal, Vector3(sx * 0.14, 1.35, 0.73))
	for i in 9:
		L.part(b, L.cyl(0.018, 0.018, 0.28, 6), metal, Vector3(0, 0.3 + i * 0.28, 0.73), Vector3(0, 0, 90))
	return root


static func windmill() -> Node3D:
	var root: = Node3D.new()
	var b: = anim(root, Vector3.ZERO, "sway", 1.4, 0.02)
	L.part(b, L.lathe([Vector2(1.15, 0), Vector2(1.1, 0.35), Vector2(1.0, 0.4), Vector2(0.68, 3.0), Vector2(0.78, 3.1)], 10, false), L.mat(CREAM, {"p": L.P_BRICKS, "c2": Color(0.78, 0.7, 0.58), "s": 1.2}))
	L.part(b, L.lathe([Vector2(0.95, 3.05), Vector2(0.55, 3.6), Vector2(0.0, 4.3)], 10, false), L.mat(RED, {"p": L.P_SHINGLES, "c2": Color(0.5, 0.1, 0.1), "s": 1.6}))
	L.part(b, L.rbox(Vector3(0.6, 0.95, 0.2), 0.08), L.mat(DARKWOOD, {"p": L.P_PLANKS, "s": 2.0}), Vector3(0, 0.6, 1.0))
	L.part(b, L.cyl(0.2, 0.2, 0.2, 14), L.mat(Color(0.25, 0.4, 0.6), {"gloss": 1.0, "emit": 0.2}), Vector3(0, 1.9, 0.8), Vector3(80, 0, 0))
	L.part(b, L.cyl(0.08, 0.08, 0.6, 10), L.mat(DARKWOOD), Vector3(0, 3.0, 0.85), Vector3(90, 0, 0))
	var hub: = anim(b, Vector3(0, 3.0, 1.15), "spin", 0.9, 0.12)
	L.part(hub, L.sph(0.16, 12), L.mat(GOLD, {"gloss": 1.0}))
	var wood: = L.mat(WOOD)
	var cloth: = L.mat(Color(1, 0.97, 0.88), {"p": L.P_STRIPES, "c2": Color(0.95, 0.5, 0.35), "s": 3.0})
	for i in 4:
		var arm: = L.pivot(hub, Vector3.ZERO, Vector3(0, 0, i * 90.0))
		L.part(arm, L.rbox(Vector3(0.09, 2.1, 0.07), 0.02), wood, Vector3(0, 1.05, 0))
		L.part(arm, L.rbox(Vector3(0.55, 1.5, 0.03), 0.015), cloth, Vector3(0.3, 1.3, 0.0), Vector3(0, 12, 0))
	return root


static func crown(parent: Node, pos: Vector3, s: float) -> Node3D:
	var c: = L.pivot(parent, pos)
	c.scale = Vector3.ONE * s
	var gold: = L.mat(GOLD, {"gloss": 1.0, "rim": 0.6})
	L.part(c, L.cyl(0.2, 0.17, 0.12, 16), gold, Vector3(0, 0.06, 0))
	for i in 6:
		var a: = TAU * i / 6.0
		L.part(c, L.cyl(0.0, 0.05, 0.14, 6), gold, Vector3(cos(a) * 0.17, 0.18, sin(a) * 0.17))
		L.part(c, L.sph(0.03, 8), L.mat([Color(0.9, 0.1, 0.2), Color(0.1, 0.5, 0.95)][i % 2], {"gloss": 1.0, "emit": 0.3}), Vector3(cos(a + 0.5) * 0.19, 0.06, sin(a + 0.5) * 0.19))
	return c



static func palace() -> Node3D:
	var root: = Node3D.new()
	var b: = anim(root, Vector3.ZERO, "breathe", 1.3, 0.008)
	var stone: = L.mat(STONE, {"p": L.P_BRICKS, "c2": Color(0.5, 0.48, 0.55), "s": 1.6})
	var planks: = L.mat(CREAM, {"p": L.P_PLANKS, "c2": Color(0.72, 0.6, 0.45), "s": 1.3})
	var roof: = L.mat(RED, {"p": L.P_SHINGLES, "c2": Color(0.5, 0.1, 0.1), "s": 2.0})
	L.part(b, L.lathe([Vector2(2.15, 0), Vector2(2.05, 0.3), Vector2(1.9, 0.4), Vector2(0, 0.4)], 6, false), stone, Vector3.ZERO, Vector3(0, 30, 0))
	L.part(b, L.rbox(Vector3(2.1, 1.5, 1.8), 0.12), planks, Vector3(0, 1.15, -0.1))

	var egg: = anim(b, Vector3(0, 1.85, -0.1), "breathe", 2.2, 0.02)
	L.part(egg, L.lathe([Vector2(1.12, 0), Vector2(1.15, 0.3), Vector2(1.0, 0.8), Vector2(0.7, 1.25), Vector2(0.35, 1.55), Vector2(0.0, 1.65)], 28), L.mat(GOLD, {"gloss": 1.0, "rim": 0.7, "p": L.P_MOTTLE, "c2": Color(1.0, 0.65, 0.1), "s": 1.5}))
	crown(egg, Vector3(0, 1.6, 0), 2.0)
	L.part(b, L.torus(1.02, 1.2), L.mat(Color(1, 0.98, 0.94)), Vector3(0, 1.9, -0.1))

	for sx in [-1, 1]:
		var tw: = L.pivot(b, Vector3(sx * 1.25, 0.4, 0.55))
		L.part(tw, L.lathe([Vector2(0.42, 0), Vector2(0.38, 0.1), Vector2(0.36, 1.9), Vector2(0.46, 2.0), Vector2(0.46, 2.15)], 12), stone)
		L.part(tw, L.lathe([Vector2(0.55, 2.12), Vector2(0.3, 2.6), Vector2(0.0, 3.1)], 12), roof)
		L.part(tw, L.cyl(0.02, 0.02, 0.7, 6), L.mat(DARKWOOD), Vector3(0, 3.4, 0))
		L.part(tw, L.cloth(0.6, 0.34), L.mat(GOLD if sx > 0 else RED, {"flag": 0.28, "foff": 0.3}), Vector3(0.3, 3.55, 0))
		L.part(tw, L.rbox(Vector3(0.18, 0.34, 0.1), 0.06), L.mat(Color(0.15, 0.12, 0.2)), Vector3(0, 1.4, 0.33))

	L.part(b, L.rbox(Vector3(0.7, 0.9, 0.1), 0.3), L.mat(Color(0.18, 0.13, 0.18)), Vector3(0, 0.82, 0.8))
	L.part(b, L.prism([Vector2(0, 0), Vector2(1.5, 0), Vector2(0, 0.42)], 0.6), L.mat(WOOD, {"p": L.P_PLANKS, "s": 2.0}), Vector3(0, 0.0, 0.95), Vector3(0, -90, 0))
	for i in 5:
		L.part(b, L.rbox(Vector3(0.62, 0.05, 0.06), 0.02), L.mat(DARKWOOD), Vector3(0, 0.39 - i * 0.075, 1.12 + i * 0.27))

	L.part(b, L.rbox(Vector3(1.3, 0.12, 0.7), 0.05), L.mat(WOOD, {"p": L.P_PLANKS, "s": 2.0}), Vector3(0, 1.62, 1.0))
	for i in 5:
		L.part(b, L.cyl(0.035, 0.035, 0.3, 6), L.mat(Color(1, 0.98, 0.94)), Vector3(-0.56 + i * 0.28, 1.82, 1.3))
	L.part(b, L.rbox(Vector3(1.3, 0.07, 0.08), 0.03), L.mat(GOLD, {"gloss": 1.0}), Vector3(0, 1.98, 1.3))

	L.part(b, L.rbox(Vector3(0.6, 0.5, 0.03), 0.01), L.mat(Color(0.75, 0.08, 0.15)), Vector3(0, 1.72, 1.37))
	L.part(b, L.sph(0.17, 12), L.mat(Color(1, 0.98, 0.9), {"gloss": 0.5}), Vector3(0, 1.72, 1.39), Vector3.ZERO, Vector3(0.7, 0.9, 0.15))

	for sx in [-1, 1]:
		L.part(b, L.cyl(0.26, 0.26, 0.1, 16), L.mat(Color(0.18, 0.13, 0.18)), Vector3(sx * 0.68, 1.0, 0.8), Vector3(90, 0, 0))
		L.part(b, L.sph(0.13, 10), L.mat(Color(1, 0.97, 0.9), {"gloss": 0.5}), Vector3(sx * 0.68, 0.93, 0.82), Vector3.ZERO, Vector3(0.85, 1.1, 0.7))
		L.part(b, L.torus(0.2, 0.3), L.mat(Color(0.95, 0.8, 0.3), {"p": L.P_STRAW, "c2": Color(0.75, 0.55, 0.15)}), Vector3(sx * 0.68, 1.0, 0.84), Vector3(90, 0, 0))
	return root


static func well() -> Node3D:
	var root: = Node3D.new()
	var stone: = L.mat(STONE, {"p": L.P_BRICKS, "c2": Color(0.5, 0.48, 0.55), "s": 2.5})
	L.part(root, L.lathe([Vector2(0.6, 0), Vector2(0.6, 0.6), Vector2(0.45, 0.6), Vector2(0.45, 0.2)], 12, false), stone)
	L.part(root, L.cyl(0.45, 0.45, 0.02, 12), L.mat(Color(0.1, 0.4, 0.7), {"gloss": 1.0}), Vector3(0, 0.4, 0))
	for sx in [-1, 1]:
		L.part(root, L.rbox(Vector3(0.1, 1.3, 0.1), 0.03), L.mat(WOOD), Vector3(sx * 0.52, 1.0, 0))
	L.part(root, L.prism([Vector2(-0.6, 0), Vector2(0, 0.45), Vector2(0.6, 0)], 1.4), L.mat(RED, {"p": L.P_SHINGLES, "c2": Color(0.5, 0.1, 0.1), "s": 2.5}), Vector3(0, 1.6, 0), Vector3(0, 90, 0))
	var bucket: = anim(root, Vector3(0, 1.55, 0), "sway", 2.0, 0.15)
	L.part(bucket, L.cyl(0.012, 0.012, 0.6, 4), L.mat(DARKWOOD), Vector3(0, -0.3, 0))
	L.part(bucket, L.cyl(0.16, 0.12, 0.24, 10), L.mat(WOOD, {"p": L.P_PLANKS, "s": 4.0}), Vector3(0, -0.7, 0))
	return root


static func haystack(s: = 1.0) -> Node3D:
	var root: = Node3D.new()
	var b: = anim(root, Vector3.ZERO, "breathe", 2.0, 0.02, randf() * 6.0)
	L.part(b, L.lathe([Vector2(0.0, 0), Vector2(0.62, 0.02), Vector2(0.7, 0.3), Vector2(0.6, 0.8), Vector2(0.3, 1.15), Vector2(0.0, 1.25)], 16), L.mat(Color(0.98, 0.82, 0.3), {"p": L.P_STRAW, "c2": Color(0.82, 0.6, 0.15), "s": 1.0}))
	root.scale = Vector3.ONE * s
	return root


static func tree(kind: = 0, seed_v: = 0) -> Node3D:
	var r: = RandomNumberGenerator.new()
	r.seed = seed_v * 7919 + 13
	var root: = Node3D.new()
	var trunk: = L.mat(Color(0.5, 0.33, 0.2), {"p": L.P_PLANKS, "c2": Color(0.33, 0.2, 0.12), "s": 3.0})
	if kind == 0:
		L.part(root, L.lathe([Vector2(0.28, 0), Vector2(0.17, 0.5), Vector2(0.14, 1.3), Vector2(0.0, 1.5)], 10), trunk)
		var can: = anim(root, Vector3(0, 1.2, 0), "breathe", 1.5, 0.03, r.randf() * 6.0)
		var g: = Color(0.3, 0.68, 0.25).lerp(Color(0.5, 0.78, 0.2), r.randf())
		var leaf: = L.mat(g, {"p": L.P_MOTTLE, "c2": g.darkened(0.25), "s": 3.0, "rim": 0.45, "wind": 0.012})
		L.part(can, L.sph(0.75, 16), leaf, Vector3(0, 0.55, 0))
		for i in 4:
			var a: = TAU * i / 4.0 + r.randf()
			L.part(can, L.sph(r.randf_range(0.42, 0.58), 14), leaf, Vector3(cos(a) * 0.55, 0.3 + r.randf() * 0.5, sin(a) * 0.55))
		for i in 5:
			var d: = Vector3(r.randfn(), abs(r.randfn()) * 0.6, r.randfn()).normalized()
			L.part(can, L.sph(0.09, 8), L.mat(Color(0.95, 0.15, 0.15), {"gloss": 0.8}), Vector3(0, 0.55, 0) + d * 0.82)
	else:
		L.part(root, L.cyl(0.12, 0.18, 0.6, 8), trunk, Vector3(0, 0.3, 0))
		var g2: = Color(0.16, 0.5, 0.36)
		var pine: = L.mat(g2, {"p": L.P_MOTTLE, "c2": g2.darkened(0.3), "s": 4.0, "rim": 0.4})
		var can2: = anim(root, Vector3(0, 0.4, 0), "sway", 1.3, 0.03, r.randf() * 6.0)
		for i in 3:
			L.part(can2, L.cyl(0.0, 0.8 - i * 0.2, 1.0 - i * 0.1, 8), pine, Vector3(0, 0.5 + i * 0.55, 0))
	root.scale = Vector3.ONE * r.randf_range(0.9, 1.3)
	root.rotation.y = r.randf() * TAU
	return root


static func rock(seed_v: = 0) -> Node3D:
	var r: = RandomNumberGenerator.new()
	r.seed = seed_v * 31 + 5
	var root: = Node3D.new()
	var m: = L.mat(Color(0.62, 0.62, 0.68), {"p": L.P_MOTTLE, "c2": Color(0.48, 0.47, 0.55), "s": 3.0, "grad": 0.4})
	for i in 1 + r.randi() % 3:
		L.part(root, L.sph(0.4, 7), m, Vector3(r.randf_range(-0.4, 0.4), 0.12, r.randf_range(-0.4, 0.4)), Vector3(r.randf() * 90, r.randf() * 90, 0), Vector3(r.randf_range(0.7, 1.4), r.randf_range(0.6, 1.0), r.randf_range(0.7, 1.3)))
	return root


static func fence(parent: Node, a: Vector3, b: Vector3) -> void :
	var wood: = L.mat(Color(0.82, 0.62, 0.4), {"p": L.P_PLANKS, "c2": Color(0.55, 0.38, 0.22), "s": 4.0})
	var d: = b - a
	var n: = int(max(1.0, round(d.length() / 0.9)))
	var yaw: = atan2(d.x, d.z)
	for i in n + 1:
		var p: = a + d * (float(i) / n)
		var post: = L.part(parent, L.rbox(Vector3(0.13, 0.75, 0.13), 0.04), wood, p + Vector3(0, 0.36, 0))
		post.rotation = Vector3(randf_range(-0.08, 0.08), yaw, randf_range(-0.08, 0.08))
	for h in [0.28, 0.56]:
		var rail: = L.part(parent, L.rbox(Vector3(0.06, 0.1, d.length()), 0.02), wood, a + d * 0.5 + Vector3(0, h, 0))
		rail.rotation.y = yaw


static func sign_post(text: String) -> Node3D:
	var root: = Node3D.new()
	var b: = anim(root, Vector3.ZERO, "sway", 2.3, 0.04)
	var wood: = L.mat(WOOD, {"p": L.P_PLANKS, "s": 3.0})
	L.part(b, L.rbox(Vector3(0.1, 1.2, 0.1), 0.03), wood, Vector3(0, 0.6, 0))
	L.part(b, L.rbox(Vector3(1.5, 0.62, 0.08), 0.04), L.mat(Color(0.95, 0.85, 0.6), {"p": L.P_PLANKS, "c2": Color(0.7, 0.55, 0.35), "s": 1.5}), Vector3(0, 1.2, 0.05), Vector3(0, 0, -4))
	var lb: = Label3D.new()
	lb.text = text
	lb.font_size = 56
	lb.pixel_size = 0.004
	lb.outline_size = 0
	lb.modulate = Color(0.25, 0.12, 0.08)
	lb.position = Vector3(0, 1.2, 0.1)
	lb.rotation_degrees = Vector3(0, 0, -4)
	b.add_child(lb)
	return root


static func sunflower(phase: float) -> Node3D:
	var root: = Node3D.new()
	var b: = anim(root, Vector3.ZERO, "dance", 5.0, 0.22, phase)
	var green: = L.mat(LEAF)
	L.part(b, L.cyl(0.035, 0.05, 1.2, 6), green, Vector3(0, 0.6, 0))
	L.part(b, L.sph(0.16, 8), green, Vector3(0.16, 0.5, 0), Vector3(0, 0, -30), Vector3(1.3, 0.2, 0.7))
	L.part(b, L.sph(0.16, 8), green, Vector3(-0.16, 0.7, 0), Vector3(0, 0, 30), Vector3(1.3, 0.2, 0.7))
	var head: = anim(b, Vector3(0, 1.25, 0.05), "dance", 10.0, 0.12, phase)
	head.rotation_degrees.x = -15
	var petal: = L.mat(Color(1.0, 0.82, 0.1), {"rim": 0.5})
	for i in 12:
		var a: = TAU * i / 12.0
		L.part(head, L.sph(0.11, 8), petal, Vector3(cos(a) * 0.27, sin(a) * 0.27, 0), Vector3(0, 0, rad_to_deg(a)), Vector3(1.5, 0.6, 0.25))
	L.part(head, L.sph(0.22, 14), L.mat(Color(0.45, 0.27, 0.12), {"p": L.P_DOTS, "c2": Color(0.3, 0.17, 0.08), "s": 6.0}), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.45))
	for sx in [-1, 1]:
		L.part(head, L.sph(0.055, 10), L.mat(Color(1, 1, 1), {"gloss": 0.6}), Vector3(sx * 0.08, 0.04, 0.09))
		L.part(head, L.sph(0.028, 8), L.mat(Color(0.05, 0.05, 0.08)), Vector3(sx * 0.085, 0.035, 0.135))
	L.part(head, L.torus(0.05, 0.075), L.mat(Color(0.1, 0.05, 0.05)), Vector3(0, -0.07, 0.085), Vector3(70, 0, 0), Vector3(1, 1, 0.6))
	return root


static func pumpkin(s: float, phase: float) -> Node3D:
	var root: = Node3D.new()
	var b: = anim(root, Vector3.ZERO, "breathe", 2.4, 0.04, phase)
	L.part(b, L.sph(0.4, 20), L.mat(Color(1.0, 0.52, 0.1), {"p": L.P_RIBS, "c2": Color(0.82, 0.33, 0.05), "gloss": 0.35, "rim": 0.5}), Vector3(0, 0.28, 0), Vector3.ZERO, Vector3(1.15, 0.75, 1.15))
	L.part(b, L.cyl(0.03, 0.06, 0.18, 6), L.mat(Color(0.35, 0.5, 0.2)), Vector3(0, 0.62, 0), Vector3(0, 0, 12))
	L.part(b, L.sph(0.2, 8), L.mat(LEAF), Vector3(0.35, 0.06, 0.2), Vector3(0, 30, 0), Vector3(1.2, 0.15, 0.9))
	root.scale = Vector3.ONE * s
	return root


static func cabbage(s: float) -> Node3D:
	var root: = Node3D.new()
	var g: = L.mat(Color(0.62, 0.85, 0.4), {"p": L.P_RIBS, "c2": Color(0.4, 0.68, 0.3), "rim": 0.5})
	L.part(root, L.sph(0.24, 14), g, Vector3(0, 0.18, 0), Vector3.ZERO, Vector3(1, 0.85, 1))
	for i in 5:
		var a: = TAU * i / 5.0
		L.part(root, L.sph(0.22, 10), L.mat(Color(0.35, 0.65, 0.28)), Vector3(cos(a) * 0.2, 0.1, sin(a) * 0.2), Vector3(0, - rad_to_deg(a), 35), Vector3(0.3, 0.8, 1.0))
	root.scale = Vector3.ONE * s
	return root


static func wheat_mesh() -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stalk: = CylinderMesh.new()
	stalk.top_radius = 0.018
	stalk.bottom_radius = 0.025
	stalk.height = 0.8
	stalk.radial_segments = 4
	stalk.rings = 1
	st.append_from(stalk, 0, Transform3D(Basis(), Vector3(0, 0.4, 0)))
	var ear: = SphereMesh.new()
	ear.radius = 0.06
	ear.height = 0.36
	ear.radial_segments = 6
	ear.rings = 3
	st.append_from(ear, 0, Transform3D(Basis(), Vector3(0, 0.9, 0)))
	return st.commit()


static func carrot_top_mesh() -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var c: = CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.05
		c.height = 0.42
		c.radial_segments = 4
		c.rings = 1
		var bs: = Basis.from_euler(Vector3(0.45, TAU * i / 4.0, 0))
		st.append_from(c, 0, Transform3D(bs, bs * Vector3(0, 0.2, 0)))
	return st.commit()


static func cloud(seed_v: int) -> Node3D:
	var r: = RandomNumberGenerator.new()
	r.seed = seed_v * 101 + 3
	var root: = Anim.new()
	root.mode = "drift"
	root.speed = r.randf_range(0.3, 0.6)
	root.amp = 0.3
	root.phase = r.randf() * 6.0
	var m: = L.mat(Color(1, 1, 1), {"emit": 0.55, "rim": 0.2, "grad": 0.3})
	var n: = 4 + r.randi() % 3
	for i in n:
		var x: = (i - n * 0.5) * 0.9
		var rad: float = r.randf_range(0.7, 1.2) * (1.0 - abs(i - n * 0.5 + 0.5) / n * 0.8)
		L.part(root, L.sph(rad, 14), m, Vector3(x, r.randf_range(-0.1, 0.3), r.randf_range(-0.3, 0.3)), Vector3.ZERO, Vector3(1, 0.75, 1))
	return root
