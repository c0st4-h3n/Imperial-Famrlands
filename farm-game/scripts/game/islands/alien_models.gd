extends RefCounted



const L = preload("res://scripts/lib.gd")
const Props = preload("res://scripts/props.gd")
const Models = preload("res://scripts/game/models.gd")

const CYAN: = Color(0.4, 0.95, 1.0)
const PINK: = Color(1.0, 0.45, 0.85)
const PURPLE: = Color(0.55, 0.32, 0.8)
const SILVER: = Color(0.8, 0.83, 0.9)
const NEON: = Color(0.4, 1.0, 0.5)


static func make(kind: String, _level: = 1) -> Node3D:
	match kind:
		"obs_cristal": return crystals()
		"obs_cratera": return crater()
		"obs_disco": return buried_ufo()
		"obs_tentaculo": return wild_tentacles()
		"obs_rocha_flut": return floating_rock()
		"hangar": return hangar()
		"tanque_gel": return jelly_tank()
		"aquario": return space_tank()
		"curral_disco": return ufo_pen()
	return null


static func product(name: String) -> Node3D:
	var n: = Node3D.new()
	match name:
		"cristal":
			_crystal(n, Vector3.ZERO, 0.1, 0.4, CYAN, Vector3(0, 0, 8))
			_crystal(n, Vector3(0.1, -0.05, 0.04), 0.06, 0.24, PINK, Vector3(0, 0, -30))
		"gel":
			L.part(n, L.sph(0.2, 14), glass(Color(0.35, 1.0, 0.7), 0.7, 0.4), Vector3.ZERO, Vector3.ZERO, Vector3(1.1, 0.8, 1.0))
			L.part(n, L.sph(0.05, 8), L.mat(Color(1, 1, 1), {"emit": 0.6}), Vector3(0.08, 0.1, 0.12))
		"tinta_cosmica":
			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.14, -0.2), Vector2(0.15, 0.05), Vector2(0.06, 0.14), Vector2(0.06, 0.22), Vector2(0.0, 0.22)], 12), L.mat(Color(0.3, 0.2, 0.6), {"p": L.P_DOTS, "c2": Color(1.0, 0.95, 0.6), "s": 10.0, "gloss": 1.0, "emit": 0.2}))
			L.part(n, L.cyl(0.07, 0.07, 0.05, 10), L.mat(SILVER, {"gloss": 1.0}), Vector3(0, 0.24, 0))
		"la_estelar":
			var wm: = L.mat(Color(0.75, 0.8, 1.0), {"p": L.P_DOTS, "c2": Color(1.0, 1.0, 0.7), "s": 8.0, "rim": 0.8, "emit": 0.25})
			L.part(n, L.sph(0.16, 10), wm)
			for k in 5:
				var a: = TAU * k / 5.0
				L.part(n, L.sph(0.1, 8), wm, Vector3(cos(a) * 0.13, sin(k * 1.7) * 0.07, sin(a) * 0.13))
		"leite_lunar":
			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.14, -0.2), Vector2(0.15, 0.05), Vector2(0.07, 0.16), Vector2(0.07, 0.24), Vector2(0.0, 0.24)], 12), L.mat(Color(0.85, 0.95, 1.0), {"gloss": 0.9, "rim": 0.7, "emit": 0.2}))
			L.part(n, L.cyl(0.08, 0.08, 0.05, 10), L.mat(NEON, {"gloss": 0.6, "emit": 0.4}), Vector3(0, 0.26, 0))
		"suco_cosmico":
			L.part(n, L.lathe([Vector2(0.0, -0.2), Vector2(0.15, -0.2), Vector2(0.16, 0.08), Vector2(0.11, 0.14), Vector2(0.0, 0.14)], 10), L.mat(Color(0.85, 0.35, 1.0), {"gloss": 1.0, "rim": 0.5, "emit": 0.3}))
			L.part(n, L.cyl(0.12, 0.12, 0.06, 10), L.mat(SILVER, {"p": L.P_STRIPES, "c2": CYAN, "s": 8.0}), Vector3(0, 0.18, 0))
		"orbe":
			L.part(n, L.sph(0.18, 14), L.mat(Color(0.95, 0.4, 0.95), {"gloss": 1.0, "rim": 0.8, "emit": 0.3}))
			L.part(n, L.torus(0.2, 0.25), L.mat(CYAN, {"emit": 0.5}), Vector3.ZERO, Vector3(20, 0, 15), Vector3(1.0, 0.3, 1.0))
		_:
			n.free()
			return null
	return n


static func glass(c: Color, a: = 0.35, glow: = 0.0) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(c.r, c.g, c.b, a)
	m.roughness = 0.1
	m.metallic_specular = 0.9
	m.rim_enabled = true
	m.rim = 0.7
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


static func silver() -> ShaderMaterial:
	return L.mat(SILVER, {"gloss": 1.0, "rim": 0.6})


static func _no_shadow(mi: MeshInstance3D) -> MeshInstance3D:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi



static func _crystal(parent: Node3D, pos: Vector3, r: float, h: float, c: Color, rot: = Vector3.ZERO) -> void :
	var p: = L.pivot(parent, pos, rot)
	var m: = L.mat(c, {"gloss": 1.0, "rim": 0.9, "emit": 0.35, "grad": 0.4})
	L.part(p, L.cyl(r, r * 0.9, h, 6), m, Vector3(0, h * 0.5, 0))
	L.part(p, L.cyl(0.0, r, r * 1.6, 6), m, Vector3(0, h + r * 0.8, 0))



static func crystals() -> Node3D:
	var root: = Node3D.new()
	L.part(root, L.sph(0.38, 8), L.mat(Color(0.35, 0.25, 0.45), {"p": L.P_MOTTLE, "c2": Color(0.25, 0.18, 0.35), "s": 5.0}), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1.1, 0.35, 1.0))
	_crystal(root, Vector3(0, 0.05, 0), 0.13, 0.7, CYAN, Vector3(0, 0, 5))
	_crystal(root, Vector3(0.18, 0.05, 0.1), 0.09, 0.42, PINK, Vector3(10, 0, -28))
	_crystal(root, Vector3(-0.17, 0.05, 0.08), 0.08, 0.36, Color(0.7, 0.5, 1.0), Vector3(-5, 0, 30))
	_crystal(root, Vector3(0.0, 0.05, -0.2), 0.07, 0.3, CYAN.lightened(0.3), Vector3(-30, 0, 0))
	return root



static func crater() -> Node3D:
	var root: = Node3D.new()
	var rock: = L.mat(Color(0.5, 0.38, 0.6), {"p": L.P_MOTTLE, "c2": Color(0.38, 0.28, 0.48), "s": 3.0})
	L.part(root, L.lathe([Vector2(0.95, 0.0), Vector2(0.85, 0.18), Vector2(0.7, 0.22), Vector2(0.55, 0.08), Vector2(0.0, -0.02)], 18), rock)
	L.part(root, L.cyl(0.55, 0.55, 0.02, 16), L.mat(Color(0.2, 0.14, 0.28)), Vector3(0, 0.02, 0))
	var glow: = Props.anim(root, Vector3(0.05, 0.1, 0.0), "bob", 1.4, 0.03)
	L.part(glow, L.sph(0.14, 10), L.mat(NEON, {"emit": 0.8, "gloss": 1.0}), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
	for k in 5:
		var a: = TAU * k / 5.0 + 0.4
		L.part(root, L.sph(0.08 + (k % 2) * 0.05, 6), rock, Vector3(cos(a) * 1.0, 0.05, sin(a) * 1.0))
	return root



static func buried_ufo() -> Node3D:
	var root: = Node3D.new()
	L.part(root, L.sph(0.9, 10), L.mat(Color(0.42, 0.3, 0.52), {"p": L.P_MOTTLE, "c2": Color(0.32, 0.22, 0.42), "s": 3.0}), Vector3(0, 0, 0), Vector3.ZERO, Vector3(1.0, 0.2, 0.9))
	var d: = L.pivot(root, Vector3(0.1, 0.35, 0), Vector3(25, 20, 30))
	L.part(d, L.lathe([Vector2(0.0, -0.12), Vector2(0.5, -0.1), Vector2(0.85, 0.0), Vector2(0.5, 0.1), Vector2(0.0, 0.12)], 20), silver())
	L.part(d, L.sph(0.36, 14), glass(CYAN, 0.45), Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(1.0, 0.75, 1.0))
	L.part(d, L.sph(0.12, 8), L.mat(NEON, {"emit": 0.4}), Vector3(0, 0.15, 0))
	for k in 6:
		var a: = TAU * k / 6.0
		L.part(d, L.sph(0.05, 6), L.mat([PINK, CYAN, NEON][k % 3], {"emit": 0.9}), Vector3(cos(a) * 0.72, 0.0, sin(a) * 0.72))

	var puff: = Props.anim(root, Vector3(-0.3, 0.75, 0.2), "bob", 1.0, 0.08)
	L.part(puff, L.sph(0.12, 8), L.mat(Color(0.85, 0.85, 0.9), {"rim": 0.6}))
	L.part(puff, L.sph(0.08, 8), L.mat(Color(0.85, 0.85, 0.9), {"rim": 0.6}), Vector3(0.08, 0.15, 0))
	return root



static func _tentacle(parent: Node3D, pos: Vector3, yaw: float, len: float, c: Color, phase: float) -> void :
	var sw: = Props.anim(parent, pos, "sway", 1.6, 0.18, phase)
	sw.rotation.y = yaw
	var m: = L.mat(c, {"p": L.P_DOTS, "c2": c.lightened(0.4), "s": 9.0, "rim": 0.6})
	var p: = Vector3.ZERO
	var ang: = 0.0
	var r: = 0.07
	for k in 5:
		var sl: = len / 5.0
		var dir: = Vector3(0, cos(ang), sin(ang))
		L.part(sw, L.cap(r, sl + r), m, p + dir * sl * 0.5, Vector3(rad_to_deg(ang), 0, 0))
		p += dir * sl
		ang += 0.32
		r *= 0.82



static func wild_tentacles() -> Node3D:
	var root: = Node3D.new()
	L.part(root, L.sph(0.3, 8), L.mat(Color(0.35, 0.22, 0.45)), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.0, 0.3, 1.0))
	for k in 5:
		var a: = TAU * k / 5.0
		_tentacle(root, Vector3(cos(a) * 0.12, 0.04, sin(a) * 0.12), - a + PI / 2.0, 0.6 + (k % 2) * 0.25, PURPLE if k % 2 == 0 else Color(0.75, 0.35, 0.7), k * 1.3)
	var bulb: = Props.anim(root, Vector3(0, 0.2, 0), "breathe", 2.0, 0.08)
	L.part(bulb, L.sph(0.15, 10), L.mat(PINK, {"gloss": 0.8, "rim": 0.6, "emit": 0.2}))
	L.part(bulb, L.sph(0.06, 8), L.mat(Color(1.0, 0.95, 0.5), {"emit": 0.8}), Vector3(0, 0.13, 0))
	return root



static func floating_rock() -> Node3D:
	var root: = Node3D.new()
	L.part(root, L.cyl(0.3, 0.3, 0.01, 12), L.mat(Color(0.3, 0.2, 0.38)), Vector3(0, 0.01, 0))
	var f: = Props.anim(root, Vector3(0, 0.65, 0), "bob", 1.1, 0.1)
	var spin: = Props.anim(f, Vector3.ZERO, "spin_y", 0.15, 0.0)
	var rock: = Models._scaled(Props.rock(3), 0.55)
	rock.position = Vector3(0, -0.15, 0)
	rock.rotation = Vector3(PI, 0, 0.2)
	spin.add_child(rock)
	var top: = Models._scaled(Props.rock(7), 0.4)
	top.position = Vector3(0, -0.1, 0)
	spin.add_child(top)
	_crystal(spin, Vector3(0.1, 0.12, 0.05), 0.05, 0.18, CYAN, Vector3(0, 0, -20))
	var moon: = Props.anim(root, Vector3(0.35, 0.75, 0), "bob", 2.3, 0.15, 1.0)
	L.part(moon, L.sph(0.07, 6), L.mat(Color(0.6, 0.5, 0.7), {"p": L.P_MOTTLE, "c2": Color(0.45, 0.35, 0.55), "s": 8.0}))
	return root



static func hangar() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.4, 0.01)
	L.part(b, L.cyl(1.45, 1.5, 0.14, 24), silver(), Vector3(0, 0.07, 0))
	var dome: = L.mat(Color(0.95, 0.94, 1.0), {"p": L.P_RIBS, "c2": Color(0.8, 0.78, 0.9), "s": 6.0, "gloss": 0.6, "rim": 0.6})
	L.part(b, L.lathe([Vector2(1.3, 0.0), Vector2(1.25, 0.5), Vector2(1.05, 1.0), Vector2(0.6, 1.4), Vector2(0.0, 1.5)], 24), dome, Vector3(0, 0.12, 0))

	L.part(b, L.cyl(0.45, 0.45, 0.1, 18), L.mat(Color(0.2, 0.18, 0.35)), Vector3(0, 0.55, 1.22), Vector3(78, 0, 0), Vector3(1.0, 1.0, 1.3))
	L.part(b, L.torus(0.44, 0.52), L.mat(CYAN, {"emit": 0.7, "gloss": 1.0}), Vector3(0, 0.55, 1.23), Vector3(78, 0, 0), Vector3(1.0, 1.0, 1.3))

	for k in 4:
		var a: = -0.9 + k * 0.6 + (0.3 if k >= 2 else -0.3)
		L.part(b, L.sph(0.13, 10), glass(CYAN, 0.6, 0.4), Vector3(sin(a) * 1.18, 0.75, cos(a) * 1.18), Vector3.ZERO, Vector3(1.0, 1.0, 0.5))

	L.part(b, L.cyl(0.03, 0.04, 0.6, 6), silver(), Vector3(0, 1.85, 0))
	var blink: = Props.anim(b, Vector3(0, 2.2, 0), "breathe", 4.0, 0.25)
	L.part(blink, L.sph(0.1, 10), L.mat(PINK, {"emit": 0.9, "gloss": 1.0}))

	for k in 10:
		var a2: = TAU * k / 10.0
		L.part(b, L.sph(0.05, 6), L.mat([CYAN, PINK][k % 2], {"emit": 0.9}), Vector3(cos(a2) * 1.47, 0.15, sin(a2) * 1.47))
	return root



static func jelly_tank() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.6, 0.012)
	L.part(b, L.cyl(0.8, 0.85, 0.25, 20), silver(), Vector3(0, 0.12, 0))
	L.part(b, L.cyl(0.55, 0.6, 0.9, 18), L.mat(Color(0.3, 0.95, 0.65), {"gloss": 1.0, "rim": 0.8, "emit": 0.35}), Vector3(0, 0.7, 0))
	_no_shadow(L.part(b, L.cyl(0.7, 0.7, 1.3, 20), glass(Color(0.8, 1.0, 0.95), 0.25), Vector3(0, 0.9, 0)))
	L.part(b, L.cyl(0.74, 0.74, 0.12, 20), silver(), Vector3(0, 1.6, 0))
	L.part(b, L.sph(0.3, 12), silver(), Vector3(0, 1.66, 0), Vector3.ZERO, Vector3(1.0, 0.45, 1.0))
	var bub: = Props.anim(b, Vector3(0.15, 0.9, 0.3), "bob", 1.8, 0.25)
	for k in 3:
		L.part(bub, L.sph(0.05 + k * 0.02, 8), L.mat(Color(0.85, 1.0, 0.9), {"gloss": 1.0, "emit": 0.4}), Vector3(k * 0.08 - 0.08, k * 0.18, 0))

	for sx in [-1, 1]:
		L.part(b, L.cyl(0.06, 0.06, 1.1, 8), L.mat(PURPLE, {"gloss": 0.8}), Vector3(sx * 0.78, 0.7, -0.2))
		L.part(b, L.torus(0.05, 0.1), silver(), Vector3(sx * 0.78, 1.25, -0.2))
	return root



static func space_tank() -> Node3D:
	var root: = Node3D.new()
	var b: = Props.anim(root, Vector3.ZERO, "breathe", 1.3, 0.008)
	L.part(b, L.lathe([Vector2(1.45, 0.0), Vector2(1.45, 0.4), Vector2(1.32, 0.45), Vector2(1.3, 0.1), Vector2(0.0, 0.1)], 24), silver())
	L.part(b, L.cyl(1.32, 1.32, 0.05, 24), L.mat(Color(0.15, 0.3, 0.75), {"gloss": 1.0, "rim": 0.5, "emit": 0.2}), Vector3(0, 0.38, 0))
	_no_shadow(L.part(b, L.sph(1.32, 24), glass(Color(0.7, 0.9, 1.0), 0.2), Vector3(0, 0.42, 0), Vector3.ZERO, Vector3(1.0, 0.75, 1.0)))

	for k in 4:
		var a: = TAU * k / 4.0 + 0.5
		var al: = Props.anim(b, Vector3(cos(a) * 0.8, 0.4, sin(a) * 0.8), "sway", 1.3, 0.2, k)
		L.part(al, L.cap(0.05, 0.5), L.mat(Color(0.3, 0.9, 0.6), {"emit": 0.3}), Vector3(0, 0.25, 0))
	for k in 3:
		var a2: = TAU * k / 3.0
		var pts: Array = []
		for j in 10:
			var rr: = 0.16 if j % 2 == 0 else 0.07
			pts.append(Vector2(cos(TAU * j / 10.0) * rr, sin(TAU * j / 10.0) * rr))
		L.part(b, L.prism(pts, 0.04), L.mat([PINK, Color(1.0, 0.85, 0.3), CYAN][k], {"emit": 0.5}), Vector3(cos(a2) * 0.45, 0.43, sin(a2) * 0.45), Vector3(90, 0, k * 30))

	L.part(b, L.cyl(0.03, 0.03, 0.8, 6), silver(), Vector3(1.2, 0.4, 1.1))
	L.part(b, L.sph(0.14, 10), L.mat(Color(1.0, 0.6, 0.3), {"emit": 0.2}), Vector3(1.2, 0.9, 1.1))
	L.part(b, L.torus(0.17, 0.24), L.mat(CYAN, {"emit": 0.4}), Vector3(1.2, 0.9, 1.1), Vector3(25, 0, 15), Vector3(1.0, 0.3, 1.0))
	return root



static func ufo_pen() -> Node3D:
	var root: = Node3D.new()
	L.part(root, L.cyl(1.9, 1.9, 0.04, 28), L.mat(Color(0.4, 0.28, 0.55), {"p": L.P_MOTTLE, "c2": Color(0.32, 0.22, 0.45), "s": 3.0}), Vector3(0, 0.02, 0))
	var neon: = L.mat(NEON, {"emit": 0.8, "gloss": 1.0})
	for k in 12:
		if k == 3:
			continue
		var a: = TAU * k / 12.0
		L.part(root, L.cyl(0.04, 0.05, 0.6, 6), silver(), Vector3(cos(a) * 1.8, 0.3, sin(a) * 1.8))
		L.part(root, L.sph(0.07, 6), neon, Vector3(cos(a) * 1.8, 0.64, sin(a) * 1.8))
	L.part(root, L.torus(1.76, 1.82), L.mat(CYAN, {"emit": 0.5}), Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(1.0, 0.3, 1.0))

	_no_shadow(L.part(root, L.cyl(0.5, 1.0, 2.1, 20), glass(Color(0.6, 1.0, 0.8), 0.16, 0.5), Vector3(0, 1.1, -0.2)))

	var d: = Props.anim(root, Vector3(0, 2.35, -0.2), "bob", 1.2, 0.12)
	var tilt: = Props.anim(d, Vector3.ZERO, "sway", 0.8, 0.06)
	L.part(tilt, L.lathe([Vector2(0.0, -0.18), Vector2(0.6, -0.15), Vector2(1.15, 0.0), Vector2(0.6, 0.14), Vector2(0.0, 0.16)], 24), silver())
	L.part(tilt, L.sph(0.45, 16), glass(CYAN, 0.45), Vector3(0, 0.15, 0), Vector3.ZERO, Vector3(1.0, 0.75, 1.0))
	L.part(tilt, L.sph(0.2, 10), L.mat(NEON, {"emit": 0.3}), Vector3(0, 0.2, 0))
	for sx in [-1, 1]:
		L.part(tilt, L.sph(0.06, 6), L.mat(Color(0.05, 0.05, 0.08), {"gloss": 1.0}), Vector3(sx * 0.08, 0.27, 0.16))
	for k in 8:
		var a2: = TAU * k / 8.0
		L.part(tilt, L.sph(0.06, 6), L.mat([PINK, CYAN][k % 2], {"emit": 0.9}), Vector3(cos(a2) * 0.98, 0.0, sin(a2) * 0.98))

	L.part(root, L.rbox(Vector3(0.7, 0.2, 0.35), 0.05), silver(), Vector3(1.0, 0.1, 0.6))
	L.part(root, L.sph(0.14, 10), L.mat(Color(0.85, 0.88, 0.96), {"p": L.P_STRIPES, "c2": Color(0.6, 0.62, 0.75), "s": 7.0}), Vector3(0.95, 0.26, 0.6))
	return root
