extends RefCounted




const L = preload("res://scripts/lib.gd")

const WOOD: = Color(0.66, 0.44, 0.26)
const DARK: = Color(0.4, 0.26, 0.16)
const CREAM: = Color(0.99, 0.94, 0.82)
const WHITE: = Color(0.98, 0.97, 0.94)
const INK: = Color(0.08, 0.05, 0.06)
const GOLD: = Color(1.0, 0.78, 0.15)
const RED: = Color(0.9, 0.22, 0.2)
const BLUE: = Color(0.25, 0.55, 0.95)
const GREEN: = Color(0.35, 0.72, 0.28)
const GRASS: = Color(0.45, 0.76, 0.32)
const STONE: = Color(0.93, 0.83, 0.66)
const FLAGS: = [Color(0.95, 0.28, 0.3), Color(1.0, 0.8, 0.2), Color(0.3, 0.68, 0.98), Color(0.5, 0.82, 0.35), Color(0.8, 0.45, 0.92)]


static func planks(c: = WOOD) -> ShaderMaterial:
	return L.mat(c, {"p": L.P_PLANKS, "c2": c.darkened(0.35), "s": 2.0})


static func glow(c: Color) -> ShaderMaterial:
	return L.mat(c, {"emit": 0.9, "rim": 0.2})


static func eyes(parent: Node3D, pos: Vector3, r: float, gap: float) -> void :
	for sx in [-1.0, 1.0]:
		L.part(parent, L.sph(r, 10), L.mat(WHITE, {"gloss": 0.5}), pos + Vector3(sx * gap, 0, 0))
		L.part(parent, L.sph(r * 0.5, 8), L.mat(INK, {"gloss": 1.0, "rim": 0.0}), pos + Vector3(sx * gap + sx * r * 0.15, - r * 0.1, r * 0.72))



static func ground(casters: Node3D, flat: Node3D) -> void :
	L.part(flat, L.cyl(46.0, 46.0, 0.4, 40), L.mat(GRASS, {"p": L.P_MOTTLE, "c2": GRASS.darkened(0.15), "s": 0.4}), Vector3(0, -0.2, 0))
	L.part(flat, L.cyl(14.5, 14.5, 0.12, 40), L.mat(STONE, {"p": L.P_BRICKS, "c2": STONE.darkened(0.18), "s": 0.9}), Vector3(0, 0.04, 0))
	L.part(flat, L.cyl(5.2, 5.2, 0.14, 32), L.mat(Color(0.95, 0.6, 0.35), {"p": L.P_BRICKS, "c2": Color(0.82, 0.45, 0.28), "s": 1.2}), Vector3(0, 0.07, 0))

	L.part(flat, L.rbox(Vector3(4.0, 0.1, 18.0), 0.05), L.mat(STONE, {"p": L.P_BRICKS, "c2": STONE.darkened(0.18), "s": 0.9}), Vector3(0, 0.03, 22.0))

	var r: = RandomNumberGenerator.new()
	r.seed = 77
	var crowns: Array = []
	var trunks: Array = []
	var bushes: Array = []
	for i in 70:
		var a: = r.randf() * TAU
		var d: = r.randf_range(19.0, 36.0)
		var p: = Vector3(sin(a) * d, 0, - cos(a) * d)
		if absf(p.x) < 4.0 and p.z > 12.0:
			continue
		if absf(p.x) < 9.0 and p.z < -15.0 and p.z > -30.0:
			continue
		var s: = r.randf_range(1.2, 2.0)
		trunks.append(Transform3D(Basis().scaled(Vector3(s, s, s)), p))
		crowns.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s * 1.1, s * 1.25, s * 1.1)), p + Vector3(0, 2.1 * s, 0)))
	for i in 26:
		var a: = r.randf() * TAU
		var d: = r.randf_range(15.0, 18.0)
		var p: = Vector3(sin(a) * d, 0.2, - cos(a) * d)
		if absf(p.x) < 3.5 and p.z > 0.0:
			continue
		var s: = r.randf_range(0.7, 1.2)
		bushes.append(Transform3D(Basis().scaled(Vector3(s * 1.3, s, s * 1.3)), p))
	var mt: = L.multimesh(flat.get_parent(), L.cyl(0.18, 0.26, 2.0, 8), planks(DARK), trunks)
	mt.position.y = 1.0
	mt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mc: = L.multimesh(flat.get_parent(), L.sph(1.0, 12), L.mat(Color(0.3, 0.66, 0.26), {"p": L.P_MOTTLE, "c2": Color(0.22, 0.52, 0.2), "s": 1.3, "wind": 0.02}), crowns)
	mc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mb: = L.multimesh(flat.get_parent(), L.sph(1.0, 10), L.mat(Color(0.38, 0.72, 0.3), {"p": L.P_MOTTLE, "c2": Color(0.28, 0.6, 0.24), "s": 1.5}), bushes)
	mb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF




static func stall(casters: Node3D, flat: Node3D, id: String, c: Color, title: String) -> Node3D:
	var s: = Node3D.new()
	s.name = "barraca_" + id
	casters.add_child(s)
	var awn: = L.mat(c, {"p": L.P_STRIPES, "c2": WHITE, "s": 2.2})
	var wood: = planks()

	L.part(s, L.rbox(Vector3(3.0, 1.0, 1.0), 0.08), wood, Vector3(0, 0.5, 0.75))
	L.part(s, L.rbox(Vector3(3.08, 0.3, 1.06), 0.08), awn, Vector3(0, 0.82, 0.75))
	L.part(s, L.rbox(Vector3(3.2, 0.12, 1.2), 0.05), planks(DARK), Vector3(0, 1.04, 0.75))

	L.part(s, L.rbox(Vector3(3.0, 2.6, 0.18), 0.06), awn, Vector3(0, 1.3, -0.8))
	for sx in [-1.0, 1.0]:
		L.part(s, L.cyl(0.09, 0.11, 3.0, 8), L.mat(WHITE), Vector3(sx * 1.45, 1.5, 1.2))
		L.part(s, L.cyl(0.09, 0.11, 3.0, 8), L.mat(WHITE), Vector3(sx * 1.45, 1.5, -0.8))
		L.part(s, L.rbox(Vector3(0.12, 1.4, 1.9), 0.04), wood, Vector3(sx * 1.45, 0.7, 0.2))

	L.part(s, L.rbox(Vector3(3.5, 0.14, 2.7), 0.06), awn, Vector3(0, 3.05, 0.25), Vector3(-14, 0, 0))
	for i in 8:
		var x: = -1.6 + i * (3.2 / 7.0)
		L.part(s, L.sph(0.22, 10), L.mat(c if i % 2 == 0 else WHITE), Vector3(x, 2.66, 1.58), Vector3.ZERO, Vector3(1, 0.8, 0.5))

	L.part(s, L.rbox(Vector3(2.6, 0.72, 0.14), 0.07), L.mat(CREAM), Vector3(0, 5.35, -0.55))
	L.part(s, L.rbox(Vector3(2.76, 0.86, 0.1), 0.07), L.mat(c), Vector3(0, 5.35, -0.63))
	for sx in [-1.0, 1.0]:
		L.part(s, L.cyl(0.05, 0.05, 2.0, 6), L.mat(WHITE), Vector3(sx * 1.0, 4.2, -0.68))
	var lbl: = Label3D.new()
	lbl.text = title
	lbl.font = L.font(800)
	lbl.font_size = 64
	lbl.pixel_size = 0.0055
	lbl.modulate = c.darkened(0.55)
	lbl.outline_size = 0
	lbl.width = 440
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl.position = Vector3(0, 5.35, -0.47)
	lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var fs: = 64
	while fs > 30 and L.font(800).get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.0055 > 2.4:
		fs -= 4
	lbl.font_size = fs
	s.add_child(lbl)

	var m: = Node3D.new()
	m.name = "mascote"
	flat.add_child(m)
	mascot(m, id, c)

	m.set_meta("follow", s)

	if id in ["pesca", "dado", "cozinha", "bando"]:
		for b in 3:
			var bp: = Vector3(1.55 + b * 0.25, 4.2 + b * 0.45, 1.25 - b * 0.15)
			L.part(m, L.sph(0.3, 10), L.mat(FLAGS[(b + id.length()) % FLAGS.size()], {"gloss": 0.6}), bp, Vector3.ZERO, Vector3(1, 1.15, 1))
			L.part(m, L.cyl(0.012, 0.012, bp.y - 2.9, 4), L.mat(WHITE), Vector3(1.45, (bp.y + 2.9) * 0.5 - 0.2, 1.2))
	return s



static func mascot(m: Node3D, id: String, c: Color) -> void :
	match id:
		"pesca":

			var f: = L.pivot(m, Vector3(0, 4.75, 0.4), Vector3(0, 0, 18))
			L.part(f, L.sph(0.5, 14), L.mat(Color(0.35, 0.75, 0.98), {"p": L.P_SPOTS, "c2": Color(0.2, 0.5, 0.85), "s": 3.0, "gloss": 0.4}), Vector3.ZERO, Vector3.ZERO, Vector3(1.5, 0.95, 0.65))
			L.part(f, L.prism([Vector2(0, 0), Vector2(-0.6, 0.45), Vector2(-0.6, -0.45)], 0.12), L.mat(Color(1.0, 0.55, 0.2)), Vector3(-0.65, 0, 0))
			L.part(f, L.prism([Vector2(-0.2, 0), Vector2(0.2, 0), Vector2(0, 0.35)], 0.08), L.mat(Color(1.0, 0.55, 0.2)), Vector3(0, 0.42, 0))
			eyes(f, Vector3(0.45, 0.12, 0.2), 0.13, 0.0)
			L.part(f, L.torus(0.06, 0.12), L.mat(Color(0.9, 0.3, 0.35)), Vector3(0.74, -0.12, 0), Vector3(0, 0, 90))

			L.part(m, L.cyl(0.03, 0.05, 2.6, 6), planks(DARK), Vector3(-1.1, 2.1, 1.0), Vector3(-10, 0, -35))
			L.part(m, L.sph(0.13, 8), L.mat(RED), Vector3(-0.2, 1.4, 1.3))
		"catapulta":

			var y: = L.pivot(m, Vector3(0.95, 3.4, 0.5))
			L.part(y, L.cyl(0.1, 0.12, 1.0, 8), planks(), Vector3(0, 0.5, 0))
			for sx in [-1.0, 1.0]:
				L.part(y, L.cyl(0.08, 0.1, 0.9, 8), planks(), Vector3(sx * 0.28, 1.3, 0), Vector3(0, 0, - sx * 25))
			L.part(y, L.rbox(Vector3(0.9, 0.08, 0.08), 0.03), L.mat(Color(0.9, 0.25, 0.3)), Vector3(0, 1.55, 0.25))
			L.part(y, L.sph(0.4, 14), L.mat(CREAM, {"p": L.P_SPOTS, "c2": Color(0.92, 0.82, 0.65), "s": 4.0}), Vector3(0, 1.6, 0.55), Vector3.ZERO, Vector3(0.82, 1.05, 0.82))
			eyes(y, Vector3(0, 1.72, 0.85), 0.09, 0.12)
			L.part(m, L.sph(0.32, 12), L.mat(CREAM), Vector3(-0.9, 1.4, 1.0), Vector3.ZERO, Vector3(0.82, 1.05, 0.82))
			L.part(m, L.sph(0.32, 12), L.mat(Color(1.0, 0.55, 0.15), {"p": L.P_RIBS, "c2": Color(0.9, 0.4, 0.1), "s": 3.0}), Vector3(0.9, 1.4, 1.0))
		"sobrevivente":

			var sc: = L.pivot(m, Vector3(0, 3.7, 0.2))
			L.part(sc, L.cyl(0.07, 0.07, 2.0, 6), planks(DARK), Vector3(0, 0.8, 0))
			L.part(sc, L.cyl(0.06, 0.06, 1.8, 6), planks(DARK), Vector3(0, 1.2, 0), Vector3(0, 0, 90))
			L.part(sc, L.rbox(Vector3(0.9, 0.8, 0.4), 0.15), L.mat(Color(0.35, 0.55, 0.85), {"p": L.P_STRIPES, "c2": Color(0.85, 0.3, 0.25), "s": 4.0}), Vector3(0, 1.15, 0))
			L.part(sc, L.sph(0.38, 12), L.mat(Color(0.93, 0.8, 0.5), {"p": L.P_STRAW, "c2": Color(0.8, 0.62, 0.3), "s": 3.0}), Vector3(0, 1.85, 0))
			eyes(sc, Vector3(0, 1.92, 0.3), 0.1, 0.13)
			L.part(sc, L.cyl(0.0, 0.55, 0.6, 12), L.mat(Color(0.75, 0.55, 0.25), {"p": L.P_STRAW, "c2": Color(0.6, 0.4, 0.2), "s": 3.0}), Vector3(0, 2.38, 0))
			L.part(sc, L.cyl(0.75, 0.75, 0.06, 14), L.mat(Color(0.75, 0.55, 0.25)), Vector3(0, 2.1, 0))
			for sx in [-1.0, 1.0]:
				L.part(sc, L.sph(0.14, 8), L.mat(Color(0.98, 0.82, 0.3), {"p": L.P_STRAW, "s": 4.0}), Vector3(sx * 0.95, 1.2, 0))
		"cozinha":

			var p: = L.pivot(m, Vector3(0, 3.75, 0.5))
			L.part(p, L.cyl(0.6, 0.5, 0.75, 16), L.mat(Color(0.3, 0.3, 0.34), {"gloss": 0.6}), Vector3(0, 0.38, 0))
			L.part(p, L.cyl(0.55, 0.55, 0.06, 16), L.mat(Color(0.95, 0.45, 0.2)), Vector3(0, 0.74, 0))
			for sx in [-1.0, 1.0]:
				L.part(p, L.torus(0.06, 0.14), L.mat(Color(0.3, 0.3, 0.34)), Vector3(sx * 0.66, 0.55, 0), Vector3(90, 0, 0))
			for i in 3:
				L.part(p, L.sph(0.22 + i * 0.06, 10), L.mat(WHITE, {"rim": 0.5}), Vector3(-0.15 + i * 0.15, 1.0 + i * 0.35, 0))
			L.part(p, L.cyl(0.04, 0.04, 1.2, 6), planks(), Vector3(0.25, 1.0, 0), Vector3(0, 0, -25))

			L.part(m, L.cyl(0.25, 0.25, 0.35, 12), L.mat(WHITE), Vector3(-0.9, 1.3, 1.0))
			L.part(m, L.sph(0.33, 12), L.mat(WHITE), Vector3(-0.9, 1.6, 1.0), Vector3.ZERO, Vector3(1, 0.7, 1))
		"carrocas":

			var k: = L.pivot(m, Vector3(0, 3.65, 0.4), Vector3(0, 20, 0))
			L.part(k, L.rbox(Vector3(1.5, 0.55, 0.9), 0.1), L.mat(Color(0.95, 0.45, 0.2), {"p": L.P_PLANKS, "c2": Color(0.75, 0.3, 0.12), "s": 3.0}), Vector3(0, 0.65, 0))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					L.part(k, L.cyl(0.3, 0.3, 0.12, 14), L.mat(DARK), Vector3(sx * 0.5, 0.32, sz * 0.5), Vector3(90, 0, 0))
					L.part(k, L.cyl(0.1, 0.1, 0.14, 8), L.mat(GOLD), Vector3(sx * 0.5, 0.32, sz * 0.5), Vector3(90, 0, 0))
			L.part(k, L.prism([Vector2(0.0, 0.35), Vector2(0.0, -0.35), Vector2(0.45, 0.0)], 0.1), L.mat(GOLD), Vector3(0.35, 1.25, 0.0))
			L.part(k, L.rbox(Vector3(0.5, 0.22, 0.1), 0.04), L.mat(GOLD), Vector3(0.0, 1.25, 0.0))
		"dado":

			for i in 2:
				var dd: = L.pivot(m, Vector3(-0.5 + i * 1.05, 4.15 + i * 0.1, 0.4), Vector3(15 + i * 20, 25 - i * 50, 10))
				L.part(dd, L.rbox(Vector3(0.8, 0.8, 0.8), 0.14), L.mat(WHITE), Vector3.ZERO)
				var pips: = [[Vector3(0, 0, 0.41)], [Vector3(0.41, 0.2, 0.2), Vector3(0.41, -0.2, -0.2)], [Vector3(0.2, 0.41, 0.2), Vector3(0, 0.41, 0), Vector3(-0.2, 0.41, -0.2)]]
				for face: Array in pips:
					for pp: Vector3 in face:
						L.part(dd, L.sph(0.08, 8), L.mat(RED), pp, Vector3.ZERO, Vector3(1, 1, 1) - pp.abs().normalized() * 0.55)
		"bando":

			var cr: = L.pivot(m, Vector3(0, 3.95, 0.3))
			L.part(cr, L.cyl(0.55, 0.5, 0.45, 16), L.mat(GOLD, {"gloss": 0.7}), Vector3(0, 0.22, 0))
			for i in 6:
				var a: = TAU * i / 6.0
				L.part(cr, L.cyl(0.0, 0.14, 0.4, 6), L.mat(GOLD, {"gloss": 0.7}), Vector3(sin(a) * 0.5, 0.62, cos(a) * 0.5))
				L.part(cr, L.sph(0.07, 6), L.mat(RED), Vector3(sin(a) * 0.53, 0.25, cos(a) * 0.53))
			for i in 3:
				var ch: = L.pivot(m, Vector3(-0.9 + i * 0.9, 1.28, 1.05))
				L.part(ch, L.sph(0.22, 10), L.mat(Color(1.0, 0.88, 0.3)), Vector3.ZERO)
				L.part(ch, L.cyl(0.0, 0.06, 0.12, 6), L.mat(Color(1.0, 0.5, 0.1)), Vector3(0, -0.02, 0.24), Vector3(90, 0, 0))
				eyes(ch, Vector3(0, 0.08, 0.16), 0.06, 0.08)
		"cercadinho":

			var b: = L.pivot(m, Vector3(-0.6, 3.6, 0.4))
			var cells: = [[0, 0, GREEN], [1, 0, GREEN], [2, 0, GREEN], [2, 1, GREEN], [0, 1, Color(1.0, 0.7, 0.2)], [0, 2, Color(1.0, 0.7, 0.2)], [1, 1, Color(0.4, 0.65, 1.0)]]
			for cc: Array in cells:
				L.part(b, L.rbox(Vector3(0.52, 0.52, 0.52), 0.1), L.mat(cc[2]), Vector3(cc[0] * 0.56, cc[1] * 0.56 + 0.3, 0))

			L.part(m, L.sph(0.32, 12), L.mat(WHITE, {"p": L.P_SPOTS, "c2": Color(0.9, 0.88, 0.86), "s": 5.0}), Vector3(1.0, 1.4, 1.0), Vector3.ZERO, Vector3(1.2, 1, 1))
			L.part(m, L.sph(0.16, 10), L.mat(INK.lightened(0.15)), Vector3(1.3, 1.5, 1.2))
		"resgate":

			var p: = L.pivot(m, Vector3(0, 3.7, 0.4), Vector3(0, 0, -20))
			L.part(p, L.cyl(0.08, 0.08, 1.6, 8), L.mat(GOLD, {"gloss": 0.7}), Vector3(0, 0.8, 0))
			L.part(p, L.torus(0.1, 0.24), L.mat(GOLD, {"gloss": 0.7}), Vector3(0, 1.75, 0), Vector3(90, 0, 0))
			L.part(m, L.sph(0.34, 12), glow(Color(1.0, 0.4, 0.1)), Vector3(0.8, 4.0, 0.4), Vector3.ZERO, Vector3(1, 1.2, 1))
			L.part(m, L.sph(0.3, 12), L.mat(Color(0.75, 0.56, 0.3), {"p": L.P_SPOTS, "c2": Color(0.55, 0.38, 0.2), "s": 6.0}), Vector3(-0.8, 3.95, 0.4))
		"expedicao":

			var lp: = L.pivot(m, Vector3(-0.3, 3.65, 0.4))
			L.part(lp, L.cyl(0.3, 0.35, 0.1, 10), L.mat(DARK), Vector3(0, 0.05, 0))
			L.part(lp, L.cyl(0.24, 0.24, 0.6, 10), glow(Color(1.0, 0.82, 0.35)), Vector3(0, 0.4, 0))
			L.part(lp, L.cyl(0.05, 0.38, 0.3, 10), L.mat(DARK), Vector3(0, 0.85, 0))
			L.part(lp, L.torus(0.05, 0.12), L.mat(DARK), Vector3(0, 1.08, 0), Vector3(90, 0, 0))
			for i in 2:
				var mx: = 0.6 + i * 0.5
				L.part(m, L.cyl(0.09, 0.11, 0.4 + i * 0.2, 8), L.mat(CREAM), Vector3(mx, 3.85 + i * 0.1, 0.4))
				L.part(m, L.sph(0.3 - i * 0.05, 12), L.mat(Color(0.9, 0.25, 0.3), {"p": L.P_DOTS, "c2": WHITE, "s": 5.0}), Vector3(mx, 4.08 + i * 0.2, 0.4), Vector3.ZERO, Vector3(1, 0.6, 1))
		"combo":

			L.part(m, L.cyl(0.0, 0.3, 1.0, 10), L.mat(Color(1.0, 0.5, 0.1), {"p": L.P_RIBS, "c2": Color(0.85, 0.35, 0.05), "s": 4.0}), Vector3(-0.8, 4.2, 0.4), Vector3(180, 0, 15))
			L.part(m, L.sph(0.22, 8), L.mat(GREEN), Vector3(-0.85, 4.8, 0.4), Vector3.ZERO, Vector3(0.8, 1.2, 0.8))
			L.part(m, L.sph(0.42, 14), L.mat(Color(0.95, 0.2, 0.15), {"gloss": 0.5}), Vector3(0.05, 4.05, 0.45))
			L.part(m, L.cyl(0.0, 0.2, 0.15, 6), L.mat(GREEN), Vector3(0.05, 4.48, 0.45))
			L.part(m, L.cap(0.24, 1.0), L.mat(Color(1.0, 0.85, 0.25), {"p": L.P_DOTS, "c2": Color(0.95, 0.7, 0.1), "s": 7.0}), Vector3(0.85, 4.2, 0.4), Vector3(0, 0, -12))
			eyes(m, Vector3(0.05, 4.12, 0.84), 0.09, 0.13)
		_:
			L.part(m, L.sph(0.5, 12), L.mat(c), Vector3(0, 4.1, 0.4))



static func follow_mascots(flat: Node3D) -> void :
	for m: Node in flat.get_children():
		if m.has_meta("follow"):
			var s: Node3D = m.get_meta("follow")
			(m as Node3D).transform = s.transform
			m.remove_meta("follow")



static func plaza(casters: Node3D, flat: Node3D, stalls: Dictionary) -> void :
	follow_mascots(flat)

	L.part(casters, L.cyl(0.18, 0.24, 7.0, 12), L.mat(WHITE, {"p": L.P_STRIPES, "c2": RED, "s": 1.6}), Vector3(0, 3.5, 0))
	L.part(casters, L.sph(0.45, 14), L.mat(GOLD, {"gloss": 0.8}), Vector3(0, 7.2, 0))
	L.part(casters, L.cyl(1.2, 1.4, 0.5, 18), L.mat(Color(0.95, 0.6, 0.35), {"p": L.P_BRICKS, "c2": Color(0.8, 0.45, 0.28)}), Vector3(0, 0.25, 0))

	var tops: Array = []
	var n: = 8
	for i in n:
		var a: = TAU * (i + 0.5) / n
		var p: = Vector3(sin(a) * 7.2, 0, - cos(a) * 7.2)
		L.part(casters, L.cyl(0.08, 0.12, 3.2, 8), L.mat(Color(0.2, 0.32, 0.28), {"gloss": 0.4}), p + Vector3(0, 1.6, 0))
		L.part(casters, L.cyl(0.22, 0.26, 0.16, 10), L.mat(Color(0.2, 0.32, 0.28)), p + Vector3(0, 0.08, 0))
		L.part(flat, L.sph(0.3, 12), glow(Color(1.0, 0.86, 0.45)), p + Vector3(0, 3.4, 0))
		L.part(flat, L.cyl(0.05, 0.3, 0.18, 10), L.mat(Color(0.2, 0.32, 0.28)), p + Vector3(0, 3.72, 0))
		tops.append(p + Vector3(0, 3.3, 0))

	var flags: = {}
	for i in n:
		_string(flat, Vector3(0, 6.6, 0), tops[i], 0.6, flags, i)
		_string(flat, tops[i], tops[(i + 1) % n], 0.45, flags, i + 3)

	var ids: Array = stalls.keys()
	for i in ids.size() - 1:
		var a1: Vector3 = stalls[ids[i]]["pos"]
		var a2: Vector3 = stalls[ids[i + 1]]["pos"]
		_string(flat, a1 * 0.93 + Vector3(0, 4.3, 0), a2 * 0.93 + Vector3(0, 4.3, 0), 0.5, flags, i)
	var tri: = L.prism([Vector2(-0.2, 0.0), Vector2(0.2, 0.0), Vector2(0.0, -0.42)], 0.03)
	for k: int in flags:
		var mm: = L.multimesh(flat.get_parent(), tri, L.mat(FLAGS[k], {"flag": 0.12, "foff": 0.25, "rim": 0.4}), flags[k])
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mm.name = "bandeirinhas_%d" % k



static func _string(parent: Node3D, a: Vector3, b: Vector3, sag: float, flags: Dictionary, color0: int) -> void :
	var segs: = 8
	var pts: Array = []
	for i in segs + 1:
		var t: = float(i) / segs
		pts.append(a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	var cm: = L.mat(Color(0.95, 0.92, 0.85))
	for i in segs:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var mid: = (p0 + p1) * 0.5
		var mi: = L.part(parent, L.cyl(0.025, 0.025, 1.0, 4), cm, mid)
		var dir: = (p1 - p0)
		var up: = dir.normalized()
		var side: = up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
		var fwd: = side.cross(up).normalized()
		mi.basis = Basis(side, up * dir.length(), fwd)
	var count: = int(a.distance_to(b) / 0.75)
	for i in count:
		var t: = (i + 0.5) / count
		var p: = a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		var dx: = (b - a)
		dx.y = 0.0
		dx = dx.normalized() if dx.length() > 0.01 else Vector3.RIGHT
		var bz: = dx.cross(Vector3.UP).normalized()
		var k: int = (color0 + i) % FLAGS.size()
		if not flags.has(k):
			flags[k] = []
		flags[k].append(Transform3D(Basis(dx, Vector3.UP, bz), p))



static func ferris_wheel(parent: Node3D) -> Dictionary:
	var base: = Node3D.new()
	base.name = "roda_gigante"
	base.position = Vector3(0, 0, -23.0)
	parent.add_child(base)
	var legs: = Node3D.new()
	base.add_child(legs)
	var hub_y: = 8.0
	var leg_m: = L.mat(Color(0.95, 0.95, 0.98), {"gloss": 0.4})
	for sz in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			var foot: = Vector3(sx * 3.4, 0, sz * 1.3)
			var top: = Vector3(0, hub_y, sz * 0.75)
			var mi: = L.part(legs, L.cyl(0.18, 0.24, 1.0, 8), leg_m, (foot + top) * 0.5)
			var up: = (top - foot)
			var side: = up.normalized().cross(Vector3.FORWARD).normalized()
			mi.basis = Basis(side, up, side.cross(up).normalized())
	L.part(legs, L.cyl(0.3, 0.3, 1.9, 12), L.mat(GOLD, {"gloss": 0.6}), Vector3(0, hub_y, 0), Vector3(90, 0, 0))
	L.part(legs, L.rbox(Vector3(9.0, 0.4, 3.4), 0.12), L.mat(Color(0.86, 0.2, 0.25), {"p": L.P_STRIPES, "c2": WHITE, "s": 1.5}), Vector3(0, 0.2, 0))
	L.bake(legs)
	shadow_proxy(legs)
	var wheel: = Node3D.new()
	wheel.name = "roda"
	wheel.position = Vector3(0, hub_y, 0)
	base.add_child(wheel)
	var r: = 6.0
	var rim: = L.mat(Color(0.95, 0.35, 0.55), {"gloss": 0.4})
	for sz in [-0.55, 0.55]:
		L.part(wheel, L.torus(r - 0.12, r + 0.12), rim, Vector3(0, 0, sz), Vector3(90, 0, 0))
		L.part(wheel, L.torus(2.0, 2.18), L.mat(GOLD), Vector3(0, 0, sz), Vector3(90, 0, 0))
	var spoke: = L.mat(WHITE)
	var bulbs: = glow(Color(1.0, 0.9, 0.5))
	for i in 10:
		var a: = TAU * i / 10.0
		for sz in [-0.55, 0.55]:
			L.part(wheel, L.cyl(0.06, 0.06, r, 6), spoke, Vector3(cos(a), sin(a), 0) * r * 0.5 + Vector3(0, 0, sz), Vector3(0, 0, rad_to_deg(a) - 90.0))
	for i in 20:
		var a: = TAU * (i + 0.5) / 20.0
		L.part(wheel, L.sph(0.16, 8), bulbs, Vector3(cos(a), sin(a), 0) * r + Vector3(0, 0, 0.6))
	L.part(wheel, L.sph(0.55, 14), L.mat(RED, {"gloss": 0.6}), Vector3(0, 0, 0.9))
	L.bake(wheel)
	shadow_proxy(wheel)

	var cab: = L.rbox(Vector3(1.1, 1.0, 1.0), 0.25)
	var gs: Array = []
	for k in 2:
		var xf: Array = []
		for i in 5:
			xf.append(Transform3D())
		var mm: = L.multimesh(base, cab, L.mat(FLAGS[k * 2] if k == 0 else BLUE, {"p": L.P_STRIPES, "c2": WHITE, "s": 2.5}), xf)
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gs.append(mm.multimesh)
	place_gondolas(wheel, gs)
	return {"wheel": wheel, "gondolas": gs}


static func place_gondolas(wheel: Node3D, gs: Array) -> void :
	var n: = 10
	for i in n:
		var a: = TAU * i / n + wheel.rotation.z
		var p: = wheel.position + Vector3(cos(a), sin(a), 0) * 6.0 + Vector3(0, -0.75, 0)
		var mm: MultiMesh = gs[i % 2]
		mm.set_instance_transform(int(i / 2.0), Transform3D(Basis(Vector3.FORWARD, sin(a * 3.0) * 0.05), p))



static func marker(parent: Node3D) -> Node3D:
	var m: = Node3D.new()
	m.name = "seta"
	parent.add_child(m)
	L.part(m, L.cyl(0.0, 0.42, 0.6, 12), glow(GOLD), Vector3(0, 0, 0), Vector3(180, 0, 0))
	L.part(m, L.cyl(0.18, 0.18, 0.5, 10), glow(GOLD), Vector3(0, 0.5, 0))
	L.bake(m)
	for c: Node in m.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m




static func shadow_proxy(root: Node3D) -> void :
	var verts: = PackedVector3Array()
	var norms: = PackedVector3Array()
	var idx: = PackedInt32Array()
	for n: Node in root.get_children():
		var mi: = n as MeshInstance3D
		if mi == null or mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		for si in mi.mesh.get_surface_count():
			var arr: = mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var base: = verts.size()
			for k in v.size():
				verts.append(mi.transform * v[k])
				norms.append((mi.transform.basis * nn[k]).normalized())
			var ii: Variant = arr[Mesh.ARRAY_INDEX]
			if ii == null:
				for k in v.size():
					idx.append(base + k)
			else:
				for k: int in ii:
					idx.append(base + k)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if verts.is_empty():
		return
	var a: = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = norms
	a[Mesh.ARRAY_INDEX] = idx
	var m: = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var out: = MeshInstance3D.new()
	out.name = "sombra"
	out.mesh = m
	out.material_override = L.mat(Color(1, 1, 1))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	root.add_child(out)
