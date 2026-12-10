extends "res://scripts/critter.gd"



var ear_rest: Array = []

var look: = {}
var torso: Node3D
var head: Node3D
var tail: Node3D
var legs: Array = []
var ears: Array = []
var wings: Array = []
var claws: Array = []
var pincers: Array = []
var state: = "idle"
var timer: = 1.0
var target: = Vector3.ZERO
var y: = 0.0
var vy: = 0.0
var gait: = 0.0
var quirk: = ""
var quirk_t: = 0.0
var speed: = 1.6
var hip: = 0.5
var hops: = false
var head_r: = 0.2
var moving: = 0.0

var segs: Array = []
var tail_tip: Node3D
var frill: Node3D
var jaw: Node3D

var pitch: = 0.0
var pitch_c: = Vector3.ZERO
var rear_c: = Vector3.ZERO
var lift: = 0.0
var hx: = 0.0
var hy: = 0.0
var frill_k: = 0.0
var jaw_k: = 0.0
var curl: = 0.0
var spat: = false


func build() -> void :
	var c: Color = look["color"]
	var c2: Color = look.get("color2", c.darkened(0.35))
	speed = look.get("speed", 1.6)
	head_r = look.get("head", 0.2)
	match look["body"]:
		"quadrupede": _quad(c, c2)
		"saltitante": _hopper(c, c2)
		"ave": _bird(c, c2)
		"alado": _winged(c, c2)
		"comprido": _long(c, c2)
		"mole": _mole(c, c2)
		"aquatico": _swimmer(c, c2)
	_extras()
	_extras_ferro(c, c2)

	for n: Node3D in ears + legs + wings + pincers + claws + [frill, jaw, tail_tip, tail, head] + segs + [torso]:
		if n != null:
			L.bake(n)

	for n: Node3D in ears + legs + wings + claws + [tail, tail_tip, frill, jaw]:
		if n != null:
			_no_shadow(n)

	var er: float = head_r * look.get("eye", 0.36)
	if look["body"] == "comprido":

		add_eye(head, Vector3(head_r * 0.52, head_r * 0.5, head_r * 0.22), er, 0.45, Vector3(0.75, 0.45, 0.6), Vector2(-0.3, 0.3))
		add_eye(head, Vector3( - head_r * 0.54, head_r * 0.46, head_r * 0.2), er * 0.85, 0.5, Vector3(-0.75, 0.45, 0.6), Vector2(0.4, -0.3))
	else:
		var ez: = head_r * 0.78
		add_eye(head, Vector3(head_r * 0.45, head_r * 0.28, ez), er, 0.45, Vector3(0.3, 0.05, 1), Vector2(-0.4, 0.3))
		add_eye(head, Vector3( - head_r * 0.47, head_r * 0.22, ez), er * 0.8, 0.5, Vector3(-0.3, 0.05, 1), Vector2(0.5, -0.4))
	for e: Eye in eyes:
		_no_shadow(e.node)
	timer = rng.randf_range(0.5, 3.0)


func has_own_shadow() -> bool:
	return look.get("body", "") == "alado"


func _no_shadow(n: Node) -> void :
	for mi: Node in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _skin(c: Color, c2: Color) -> ShaderMaterial:
	var o: = {"rim": 0.45}
	if look.has("pat"):
		o["p"] = {"malhas": L.P_SPOTS, "listras": L.P_STRIPES, "pintas": L.P_DOTS, "mescla": L.P_MOTTLE}[look["pat"]]
		o["c2"] = c2
		o["s"] = look.get("pat_s", 4.0)
	return L.mat(c, o)



func _quad(c: Color, c2: Color) -> void :
	var r: float = look.get("fat", 0.3)
	var ln: float = look.get("len", 0.45)
	var leg: float = look.get("leg", 0.28)
	hip = leg + r * 0.8
	bubble_h = hip + r + 0.75
	var skin: = _skin(c, c2)
	var m2: = L.mat(look.get("face", c2))
	torso = L.pivot(body, Vector3(0, hip, 0))
	L.part(torso, L.sph(r, 12), skin, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.95, ln / r))
	if look.get("wool", false):
		var r2: = RandomNumberGenerator.new()
		r2.seed = 11
		for i in 13:
			var dir: = Vector3(r2.randfn(), abs(r2.randfn()) * 0.9 - 0.15, r2.randfn()).normalized()
			L.part(torso, L.sph(r2.randf_range(0.13, 0.19), 6), skin, dir * Vector3(r * 0.85, r * 0.8, ln * 0.9))
	if look.has("belly"):
		L.part(torso, L.sph(r * 0.8, 10), L.mat(look["belly"]), Vector3(0, - r * 0.25, 0), Vector3.ZERO, Vector3(0.9, 0.8, ln / r * 0.85))

	var humps: int = look.get("hump", 0)
	for i in humps:
		var hz: float = 0.0 if humps == 1 else ln * (0.38 - 0.76 * i)
		L.part(torso, L.sph(r * 0.58, 10), skin, Vector3(0, r * 0.78, hz), Vector3.ZERO, Vector3(0.85, 1.05, 1.0))
		L.part(torso, L.sph(r * 0.22, 8), L.mat(look.get("tip", c2)), Vector3(0, r * 1.35, hz), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))

	if look.has("shell"):
		var sc: Color = look["shell"]
		var sm: = L.mat(sc, {"p": L.P_DOTS, "c2": sc.darkened(0.2), "s": 9.0, "gloss": 0.5, "rim": 0.5})
		L.part(torso, L.sph(r * 1.08, 14), sm, Vector3(0, r * 0.12, 0), Vector3.ZERO, Vector3(1.0, 0.92, ln / r * 1.04))
		var band: = L.mat(sc.darkened(0.35), {"gloss": 0.4})
		for i in 5:
			var bz: = ln * (-0.56 + 0.28 * i)
			var f: = sqrt(maxf(0.05, 1.0 - pow(bz / (ln * 1.04), 2.0)))
			L.part(torso, L.torus(r * 1.0 * f, r * 1.12 * f), band, Vector3(0, r * 0.12, bz), Vector3(90, 0, 0), Vector3(1.0, 1.0, 0.92))
	if look.get("spikes", false):
		_spikes(r, ln)
	for sz in [1, -1]:
		for sx in [1, -1]:
			var p: = L.pivot(body, Vector3(sx * r * 0.55, leg + 0.05, sz * ln * 0.55))
			L.part(p, L.cap(0.05 + r * 0.06, leg + 0.12), m2, Vector3(0, - leg * 0.5, 0))
			legs.append(p)
	rear_c = Vector3(0, leg + 0.05, - ln * 0.55)

	var neck: float = look.get("neck", 0.0)
	head = L.pivot(body, Vector3(0, hip + r * 0.5 + neck, ln + head_r * 0.45 + neck * 0.45))
	if neck > 0.0:
		var a: = Vector3(0, r * 0.35, ln * 0.75)
		var b: = head.position - Vector3(0, hip, 0) + Vector3(0, - head_r * 0.3, - head_r * 0.3)
		var dv: = b - a
		L.part(torso, L.cap(r * 0.3, dv.length() + r * 0.5), skin, (a + b) * 0.5, Vector3(rad_to_deg(atan2(dv.z, dv.y)), 0, 0))
	_head(c, c2)
	tail = L.pivot(body, Vector3(0, hip + r * 0.35, - ln - r * 0.05))
	_tail(c, c2)


func _hopper(c: Color, c2: Color) -> void :
	var r: float = look.get("fat", 0.24)
	hops = true
	hip = r * 1.05
	bubble_h = hip + r + 0.95
	var skin: = _skin(c, c2)
	torso = L.pivot(body, Vector3(0, hip, 0))
	L.part(torso, L.sph(r, 12), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 1.1, 1.1))
	L.part(torso, L.sph(r * 0.7, 10), L.mat(look.get("belly", c.lightened(0.5))), Vector3(0, - r * 0.1, r * 0.5), Vector3.ZERO, Vector3(0.9, 1.0, 0.7))

	for sx in [1, -1]:
		L.part(torso, L.sph(r * 0.24, 8), skin, Vector3(sx * r * 0.45, - r * 0.3, r * 0.95))

	for sx in [1, -1]:
		var p: = L.pivot(body, Vector3(sx * r * 0.7, 0.06, - r * 0.1))
		L.part(p, L.sph(r * 0.42, 10), skin, Vector3(0, 0, r * 0.45), Vector3.ZERO, Vector3(0.65, 0.4, 1.7))
		legs.append(p)
	head = L.pivot(body, Vector3(0, hip + r * 1.15, r * 0.4))
	_head(c, c2)
	tail = L.pivot(body, Vector3(0, hip - r * 0.2, - r * 1.05))
	_tail(c, c2)


func _bird(c: Color, c2: Color) -> void :
	var r: float = look.get("fat", 0.3)
	var leg: float = look.get("leg", 0.26)
	var beak: = L.mat(look.get("beak", Color(1.0, 0.62, 0.1)), {"gloss": 0.5})
	hip = leg + r * 0.85
	bubble_h = hip + r + 0.9
	var skin: = _skin(c, c2)
	torso = L.pivot(body, Vector3(0, hip, 0))
	L.part(torso, L.sph(r, 12), skin, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.15))
	for sx in [1, -1]:
		var p: = L.pivot(body, Vector3(sx * r * 0.4, leg + 0.04, 0))
		L.part(p, L.cyl(0.02, 0.02, leg + 0.06, 5), beak, Vector3(0, - leg * 0.5, 0))
		L.part(p, L.sph(0.07, 6), beak, Vector3(0, - leg, 0.05), Vector3.ZERO, Vector3(1.1, 0.25, 1.6))
		legs.append(p)
		var w: = L.pivot(body, Vector3(sx * r * 0.92, hip + r * 0.2, 0))
		L.part(w, L.sph(r * 0.6, 10), L.mat(c2, {"rim": 0.4}), Vector3(sx * 0.02, - r * 0.3, - r * 0.1), Vector3.ZERO, Vector3(0.25, 0.95, 1.2))
		wings.append(w)
	if look.has("belly"):
		L.part(torso, L.sph(r * 0.86, 10), L.mat(look["belly"], {"rim": 0.4}), Vector3(0, - r * 0.1, r * 0.3), Vector3.ZERO, Vector3(0.84, 0.95, 0.85))

	var nk: float = look.get("neck", 1.0)
	head = L.pivot(body, Vector3(0, hip + r * (1.05 + 0.9 * (nk - 1.0)), r * 0.6))
	L.part(head, L.cyl(head_r * 0.45, head_r * 0.6, r * 0.9 * nk, 8), skin, Vector3(0, - r * 0.45 * nk, - r * 0.1), Vector3(-15 / nk, 0, 0))
	L.part(head, L.sph(head_r, 12), L.mat(look.get("face", c)))
	if look.get("bill", "") == "largo":
		L.part(head, L.sph(head_r * 0.55, 10), beak, Vector3(0, - head_r * 0.22, head_r * 1.05), Vector3(-8, 0, 0), Vector3(1.05, 0.32, 1.45))
	else:
		var bl: float = look.get("beak_l", 1.0)
		L.part(head, L.cyl(0.0, head_r * 0.4, head_r * 0.9 * bl, 6), beak, Vector3(0, - head_r * 0.1, head_r * (0.75 + 0.45 * bl)), Vector3(90, 0, 0))
	if look.get("tufts", false):

		for sx in [1, -1]:
			L.part(head, L.cyl(0.0, head_r * 0.32, head_r * 0.75, 4), L.mat(c2), Vector3(sx * head_r * 0.62, head_r * 0.95, - head_r * 0.1), Vector3(0, 45, - sx * 22), Vector3(1.0, 1.0, 0.55))
	if look.has("comb"):
		var red: = L.mat(look["comb"], {"gloss": 0.4})
		L.part(head, L.sph(head_r * 0.4, 8), red, Vector3(0, head_r * 0.95, 0), Vector3.ZERO, Vector3(0.5, 1.0, 1.4))
		L.part(head, L.sph(head_r * 0.35, 8), red, Vector3(0, - head_r * 0.75, head_r * 0.8), Vector3.ZERO, Vector3(0.6, 1.5, 0.6))
	tail = L.pivot(body, Vector3(0, hip + r * 0.3, - r * 1.0))
	if look.get("tail", "") == "leque":
		for k in 7:
			var a: = (k - 3) * 0.3
			L.part(tail, L.sph(r * 0.5, 8), L.mat(c2 if k % 2 == 0 else c.darkened(0.15), {"rim": 0.4}), Vector3(sin(a) * r * 0.75, cos(a) * r * 0.75, 0), Vector3(0, 0, - rad_to_deg(a)), Vector3(0.5, 1.5, 0.18))
	else:
		L.part(tail, L.sph(r * 0.4, 8), L.mat(c2), Vector3(0, r * 0.2, 0), Vector3(-30, 0, 0), Vector3(0.8, 1.2, 0.4))





func _long(c: Color, c2: Color) -> void :
	var r: float = look.get("fat", 0.16)
	var sp: float = look.get("len", 0.24)
	var leg: float = look.get("leg", 0.1)
	hip = leg + r * 0.6
	bubble_h = hip + r + 0.75
	var skin: = _skin(c, c2)
	var belly: = L.mat(look.get("belly", c.lightened(0.4)), {"rim": 0.3})
	torso = L.pivot(body, Vector3(0, hip, 0))
	L.part(torso, L.sph(r, 12), skin, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.78, sp / r * 0.8))
	L.part(torso, L.sph(r * 0.86, 10), belly, Vector3(0, - r * 0.26, 0), Vector3.ZERO, Vector3(0.96, 0.6, sp / r * 0.78))
	var front: = L.pivot(torso, Vector3(0, 0, sp * 0.55))
	L.part(front, L.sph(r * 0.95, 12), skin, Vector3(0, r * 0.02, sp * 0.45), Vector3.ZERO, Vector3(1.0, 0.8, 1.3))
	L.part(front, L.sph(r * 0.8, 10), belly, Vector3(0, - r * 0.24, sp * 0.45), Vector3.ZERO, Vector3(1.0, 0.6, 1.3))
	var rear: = L.pivot(torso, Vector3(0, 0, - sp * 0.55))
	L.part(rear, L.sph(r * 0.9, 12), skin, Vector3(0, - r * 0.02, - sp * 0.45), Vector3.ZERO, Vector3(1.0, 0.76, 1.35))
	L.part(rear, L.sph(r * 0.76, 10), belly, Vector3(0, - r * 0.26, - sp * 0.45), Vector3.ZERO, Vector3(1.0, 0.58, 1.3))
	segs = [front, rear]

	var foot: = L.mat(look.get("face", c2), {"rim": 0.4})
	for k in 2:
		var seg: Node3D = segs[k]
		var lz: float = sp * (0.6 if k == 0 else -0.5)
		for sx in [1, -1]:
			var p: = L.pivot(seg, Vector3(sx * r * 0.7, - r * 0.12, lz))
			var hl: float = hip - r * 0.12
			L.part(p, L.cap(r * 0.2, r * 1.0), skin, Vector3(sx * r * 0.38, 0.0, 0.0), Vector3(0, 0, 90))
			L.part(p, L.cap(r * 0.18, hl + r * 0.2), skin, Vector3(sx * r * 0.8, - hl * 0.5, 0.0), Vector3(0, 0, - sx * 8))
			L.part(p, L.sph(r * 0.28, 8), foot, Vector3(sx * r * 0.88, - hl + r * 0.06, r * 0.1), Vector3.ZERO, Vector3(1.15, 0.35, 1.3))
			for tk in 3:
				var ta: float = (tk - 1) * 0.55 + sx * 0.25
				L.part(p, L.sph(r * 0.1, 6), foot, Vector3(sx * r * 0.88 + sin(ta) * r * 0.36, - hl + r * 0.04, r * 0.1 + cos(ta) * r * 0.36))
			legs.append(p)
	rear_c = Vector3(0, hip - r * 0.12, - sp * 1.05)

	var tl: float = look.get("tail_len", r * 4.5)
	tail = L.pivot(rear, Vector3(0, - r * 0.08, - sp * 0.45 - r * 1.05), Vector3(-10, 0, 0))
	L.part(tail, L.cyl(r * 0.42, r * 0.72, tl * 0.5, 10), skin, Vector3(0, 0, - tl * 0.25), Vector3(-90, 0, 0))
	tail_tip = L.pivot(tail, Vector3(0, 0, - tl * 0.5), Vector3(-8, 0, 0))
	L.part(tail_tip, L.sph(r * 0.42, 8), skin)
	L.part(tail_tip, L.cyl(r * 0.05, r * 0.42, tl * 0.5, 8), skin, Vector3(0, 0, - tl * 0.25), Vector3(-90, 0, 0))
	L.part(tail_tip, L.sph(r * 0.06, 6), L.mat(look.get("tip", c2)), Vector3(0, 0, - tl * 0.5))

	if look.has("crest"):
		var cm: = L.mat(look["crest"], {"gloss": 0.3, "rim": 0.5})
		var spikes: = [[torso, Vector3(0, r * 0.74, - sp * 0.3)], [torso, Vector3(0, r * 0.76, sp * 0.15)], [front, Vector3(0, r * 0.74, sp * 0.3)], 
			[rear, Vector3(0, r * 0.7, - sp * 0.2)], [rear, Vector3(0, r * 0.66, - sp * 0.65)], [tail, Vector3(0, r * 0.62, - tl * 0.12)], 
			[tail, Vector3(0, r * 0.5, - tl * 0.34)], [tail_tip, Vector3(0, r * 0.38, - tl * 0.08)], [tail_tip, Vector3(0, r * 0.25, - tl * 0.26)]]
		for i in spikes.size():
			var sz: float = r * (0.42 if i < 5 else 0.34 - i * 0.02)
			for sx in ([-1, 1] if look.get("crest2", false) else [0]):
				L.part(spikes[i][0], L.cyl(0.0, sz * 0.55, sz, 4), cm, spikes[i][1] + Vector3(sx * r * 0.3, sz * 0.3, 0), Vector3(0, 45, - sx * 10), Vector3(0.6, 1.0, 1.0))

	if look.has("spots"):
		var spm: = L.mat(look["spots"], {"rim": 0.5})
		var r2: = RandomNumberGenerator.new()
		r2.seed = 5
		for node: Node3D in [torso, front, rear, tail]:
			for i in 3:
				var a: = r2.randf_range(-1.1, 1.1)
				var z: = r2.randf_range(-0.4, 0.4) * sp
				if node == front:
					z += sp * 0.45
				elif node == rear:
					z -= sp * 0.45
				elif node == tail:
					z = - tl * r2.randf_range(0.08, 0.42)
				var rr: float = r * (0.55 if node == tail else 0.85)
				L.part(node, L.sph(r * 0.17, 6), spm, Vector3(sin(a) * rr * 0.95, cos(a) * rr * 0.72, z), Vector3.ZERO, Vector3(1.0, 0.45, 1.0))
	head = L.pivot(front, Vector3(0, r * 0.28, sp * 0.45 + r * 1.0 + head_r * 0.35))
	_long_head(c, c2)


func _long_head(c: Color, c2: Color) -> void :
	var hr: = head_r
	var face: Color = look.get("face", c)
	var skin: = _skin(c, c2)
	var sl: float = look.get("snout_l", 1.4)
	L.part(head, L.sph(hr, 12), skin, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.78, 1.0))

	var tipz: = hr * 0.85 + hr * 0.78 * sl
	L.part(head, L.sph(hr * 0.78, 12), L.mat(face, {"rim": 0.4}), Vector3(0, - hr * 0.1, hr * 0.85), Vector3.ZERO, Vector3(0.86, 0.5, sl))
	var dark: = L.mat(Color(0.12, 0.09, 0.1), {"gloss": 0.8})
	for sx in [1, -1]:
		L.part(head, L.sph(hr * 0.09, 6), dark, Vector3(sx * hr * 0.18, hr * 0.14, tipz - hr * 0.14))

		L.part(head, L.sph(hr * 0.3, 8), skin, Vector3(sx * hr * 0.5, hr * 0.42, hr * 0.12), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))

	jaw = L.pivot(head, Vector3(0, - hr * 0.32, - hr * 0.05))
	L.part(jaw, L.sph(hr * 0.7, 10), L.mat(look.get("belly", c.lightened(0.4)), {"rim": 0.3}), Vector3(0, - hr * 0.04, hr * 0.85), Vector3.ZERO, Vector3(0.84, 0.36, sl * 1.02))
	L.part(jaw, L.sph(hr * 0.6, 10), L.mat(Color(0.95, 0.45, 0.5)), Vector3(0, hr * 0.06, hr * 0.85), Vector3.ZERO, Vector3(0.82, 0.2, sl * 0.98))
	L.part(jaw, L.sph(hr * 0.22, 8), L.mat(Color(1.0, 0.6, 0.65)), Vector3(0, hr * 0.12, hr * 0.95), Vector3.ZERO, Vector3(0.9, 0.4, 1.4))
	if look.get("teeth", false):

		var tm: = L.mat(Color(1, 1, 0.95), {"gloss": 0.5})
		for k in 5:
			var z: = hr * 0.4 + (tipz - hr * 0.6) * k / 4.0
			var w: = hr * 0.62 * sqrt(maxf(0.15, 1.0 - pow((z - hr * 0.85) / (hr * 0.78 * sl), 2.0)))
			for sx in [1, -1]:
				L.part(head, L.cyl(0.0, hr * 0.07, hr * 0.2, 4), tm, Vector3(sx * w, - hr * 0.36, z), Vector3(180, 0, 0))
				L.part(jaw, L.cyl(0.0, hr * 0.06, hr * 0.17, 4), tm, Vector3(sx * w * 0.92, hr * 0.12, z + hr * 0.14))

	if look.has("frill"):
		frill = L.pivot(head, Vector3(0, - hr * 0.05, - hr * 0.4))
		var f1: = L.mat(look["frill"], {"rim": 0.5})
		var f2: = L.mat(look.get("frill2", (look["frill"] as Color).darkened(0.3)), {"rim": 0.5})
		var n: = 11
		for k in n:
			var a: = lerpf(-2.6, 2.6, k / float(n - 1))
			L.part(frill, L.sph(hr * 0.95, 8), f1 if k % 2 == 0 else f2, Vector3(sin(a) * hr * 1.15, cos(a) * hr * 1.15, - hr * 0.05 * abs(a)), Vector3(0, 0, - rad_to_deg(a)), Vector3(0.48, 1.0, 0.12))

			L.part(frill, L.cyl(hr * 0.03, hr * 0.03, hr * 1.4, 4), f2, Vector3(sin(a) * hr * 0.9, cos(a) * hr * 0.9, hr * 0.02), Vector3(0, 0, - rad_to_deg(a)))
	if look.has("crest"):
		var cm: = L.mat(look["crest"], {"gloss": 0.3, "rim": 0.5})
		L.part(head, L.cyl(0.0, hr * 0.22, hr * 0.4, 4), cm, Vector3(0, hr * 0.85, - hr * 0.3), Vector3(0, 45, 0), Vector3(0.6, 1.0, 1.0))




func _swimmer(c: Color, c2: Color) -> void :
	var r: float = look.get("fat", 0.28)
	var ln: float = look.get("len", 0.4)
	var limbs: String = look.get("limbs", "nadadeira")
	hip = r * (0.85 if limbs == "patas" else 0.8)
	bubble_h = hip + r + 0.8
	var skin: = _skin(c, c2)
	var fin: = L.mat(look.get("fin", c2), {"rim": 0.45})
	torso = L.pivot(body, Vector3(0, hip, 0))
	L.part(torso, L.sph(r, 14), skin, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.82, ln / r))
	L.part(torso, L.sph(r * 0.85, 12), L.mat(look.get("belly", c.lightened(0.45))), Vector3(0, - r * 0.3, r * 0.05), Vector3.ZERO, Vector3(0.9, 0.6, ln / r * 0.9))
	if look.has("shell"):
		var sc: Color = look["shell"]
		var flat: bool = look.get("claws", false)
		var sscale: = Vector3(1.4, 0.6, 1.0) if flat else Vector3(1.12, 0.85, ln / r * 1.05)
		var shm: = L.mat(sc, {"p": L.P_SPOTS if flat else L.P_SHINGLES, "c2": sc.darkened(0.25), "s": 3.0, "gloss": 0.2, "rim": 0.5})
		L.part(torso, L.sph(r * 1.02, 16), shm, Vector3(0, r * 0.2, 0), Vector3.ZERO, sscale)
		L.part(torso, L.cyl(r * 1.04, r * 1.08, r * 0.14, 18), L.mat(sc.darkened(0.3), {"rim": 0.3}), Vector3(0, r * 0.12, 0), Vector3.ZERO, Vector3(sscale.x, 1.0, sscale.z))
	if look.get("dorsal", false):
		L.part(torso, L.sph(r * 0.55, 10), fin, Vector3(0, r * 0.82, - ln * 0.15), Vector3(-25, 0, 0), Vector3(0.12, 0.85, 1.25))

	if limbs == "patas":
		for k in 3:
			for sx in [1, -1]:
				var p: = L.pivot(body, Vector3(sx * r * 0.9, hip - r * 0.05, (1 - k) * ln * 0.45))
				L.part(p, L.cap(0.03, r * 0.95), fin, Vector3(sx * r * 0.3, - r * 0.32, 0), Vector3(0, 0, sx * 45))
				legs.append(p)
	else:
		var rows: = [1] if limbs == "peixe" else [1, -1]
		for sz: int in rows:
			for sx in [1, -1]:
				var big: = 1.0 if sz == 1 else 0.7
				var p2: = L.pivot(body, Vector3(sx * r * 0.82, hip - r * (0.05 if limbs == "peixe" else 0.35), sz * ln * 0.45))
				L.part(p2, L.sph(r * 0.42 * big, 10), fin, Vector3(sx * r * 0.32 * big, - r * 0.08, - r * 0.1), Vector3(0, - sx * sz * 25, - sx * 18), Vector3(1.25, 0.22, 0.75))
				legs.append(p2)
	head = L.pivot(body, Vector3(0, hip + r * float(look.get("head_y", 0.15)), ln * 0.92 + head_r * 0.3))
	_head(c, c2)
	if look.get("whiskers", false):
		var wm: = L.mat(Color(0.15, 0.12, 0.12))
		for sx in [1, -1]:
			for k in 2:
				L.part(head, L.cyl(0.006, 0.006, head_r * 0.9, 4), wm, Vector3(sx * head_r * 0.55, - head_r * (0.28 + k * 0.14), head_r * 1.0), Vector3(0, 0, sx * (80 + k * 14)))
	if look.get("claws", false):
		var cm: = L.mat(look.get("claw", c), {"gloss": 0.5, "rim": 0.45})
		for sx in [1, -1]:
			var a: = L.pivot(body, Vector3(sx * r * 0.95, hip + r * 0.1, ln * 0.55), Vector3(-10, sx * 35, 0))
			L.part(a, L.cap(0.045, r * 1.0), cm, Vector3(0, 0, r * 0.4), Vector3(90, 0, 0))
			L.part(a, L.sph(r * 0.45, 12), cm, Vector3(0, r * 0.05, r * 1.0), Vector3.ZERO, Vector3(0.8, 0.75, 1.15))
			L.part(a, L.sph(r * 0.2, 8), L.mat(Color(1, 1, 1), {"gloss": 0.6}), Vector3(sx * r * 0.12, r * 0.22, r * 0.95), Vector3.ZERO, Vector3(0.6, 0.4, 0.9))
			var jaw: = L.pivot(a, Vector3( - sx * r * 0.18, r * 0.05, r * 1.3))
			L.part(jaw, L.sph(r * 0.22, 8), cm, Vector3(0, 0, r * 0.2), Vector3.ZERO, Vector3(0.55, 0.65, 1.7))
			claws.append(a)
			pincers.append(jaw)
	tail = L.pivot(body, Vector3(0, hip, - ln * 0.95))
	_tail(c, c2)



func _head(c: Color, c2: Color) -> void :
	var hr: = head_r
	var face: Color = look.get("face", c)
	var fm: = L.mat(face, {"rim": 0.4})
	L.part(head, L.sph(hr, 10), fm, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.95, 1.0))
	var dark: = L.mat(Color(0.12, 0.09, 0.1), {"gloss": 0.8})
	match look.get("snout", ""):
		"focinho":

			var sm: = L.mat(look.get("nose", face.darkened(0.18)), {"gloss": 0.4})
			L.part(head, L.cyl(hr * 0.44, hr * 0.5, hr * 0.5, 12), sm, Vector3(0, - hr * 0.1, hr * 0.9), Vector3(90, 0, 0))
			for sx in [1, -1]:
				L.part(head, L.sph(hr * 0.1, 6), dark, Vector3(sx * hr * 0.17, - hr * 0.08, hr * 1.14), Vector3.ZERO, Vector3(0.8, 1.3, 0.5))
		"pontudo":

			L.part(head, L.cyl(hr * 0.14, hr * 0.5, hr * 1.0, 10), fm, Vector3(0, - hr * 0.22, hr * 1.0), Vector3(90, 0, 0))
			L.part(head, L.sph(hr * 0.17, 8), L.mat(look.get("nose", Color(0.12, 0.09, 0.1)), {"gloss": 0.9}), Vector3(0, - hr * 0.22, hr * 1.52))
		"nariz":
			L.part(head, L.sph(hr * 0.55, 10), L.mat(look.get("muzzle", face.lightened(0.45))), Vector3(0, - hr * 0.3, hr * 0.68), Vector3.ZERO, Vector3(1.15, 0.8, 1.0))
			L.part(head, L.sph(hr * 0.2, 8), L.mat(look.get("nose", Color(0.12, 0.09, 0.1)), {"gloss": 0.9}), Vector3(0, - hr * 0.14, hr * 1.18), Vector3.ZERO, Vector3(1.2, 0.8, 0.8))
	if look.has("mask"):

		for sx in [1, -1]:
			L.part(head, L.sph(hr * 0.34, 8), L.mat(look["mask"]), Vector3(sx * hr * 0.46, hr * 0.24, hr * 0.62), Vector3(0, 0, sx * 20), Vector3(1.0, 1.25, 0.6))
	if look.has("cap"):

		L.part(head, L.sph(hr * 0.8, 10), L.mat(look["cap"], {"gloss": 0.5, "rim": 0.5}), Vector3(0, hr * 0.42, - hr * 0.05), Vector3.ZERO, Vector3(0.95, 0.55, 1.05))
	if look.get("teeth", false):
		L.part(head, L.rbox(Vector3(hr * 0.42, hr * 0.36, hr * 0.1), 0.01), L.mat(Color(1, 1, 0.96), {"gloss": 0.6}), Vector3(0, - hr * 0.62, hr * 0.92))
	if look.get("tuft", false):
		L.part(head, L.sph(hr * 0.6, 8), _skin(c, c2), Vector3(0, hr * 0.8, - hr * 0.15))
	var inner: = L.mat(look.get("ear_in", Color(1.0, 0.7, 0.75)))
	var em: = L.mat(look.get("ear", face), {"rim": 0.4})
	for sx in [1, -1]:
		var e: Node3D
		match look.get("ears", ""):
			"caida":
				e = L.pivot(head, Vector3(sx * hr * 0.8, hr * 0.5, - hr * 0.1))
				L.part(e, L.sph(hr * 0.55, 10), em, Vector3(sx * hr * 0.12, - hr * 0.5, 0), Vector3.ZERO, Vector3(0.35, 1.15, 0.8))
			"pontuda":
				e = L.pivot(head, Vector3(sx * hr * 0.55, hr * 0.7, - hr * 0.05), Vector3(0, 0, - sx * 18))
				L.part(e, L.cyl(0.0, hr * 0.42, hr * 0.8, 4), em, Vector3(0, hr * 0.3, 0), Vector3(0, 45, 0), Vector3(1.0, 1.0, 0.55))
				L.part(e, L.cyl(0.0, hr * 0.26, hr * 0.5, 4), inner, Vector3(0, hr * 0.22, hr * 0.07), Vector3(0, 45, 0), Vector3(1.0, 1.0, 0.4))
			"lateral":
				e = L.pivot(head, Vector3(sx * hr * 0.85, hr * 0.3, - hr * 0.1), Vector3(0, 0, - sx * 12))
				L.part(e, L.sph(hr * 0.42, 8), em, Vector3(sx * hr * 0.4, 0, 0), Vector3.ZERO, Vector3(1.5, 0.4, 0.85))
			"longa":
				e = L.pivot(head, Vector3(sx * hr * 0.42, hr * 0.75, - hr * 0.1), Vector3(0, 0, - sx * 8))
				L.part(e, L.cap(hr * 0.3, hr * 2.4), em, Vector3(0, hr * 1.05, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
				L.part(e, L.cap(hr * 0.17, hr * 1.9), inner, Vector3(0, hr * 1.05, hr * 0.1), Vector3.ZERO, Vector3(1.0, 1.0, 0.4))

		if e != null and look.get("ears", "") in ["caida", "longa"]:
			ears.append(e)
			ear_rest.append(e.rotation.z)
	if look.get("beard", false) is bool and look.get("beard", false):
		L.part(head, L.sph(hr * 0.22, 8), L.mat(look.get("tip", face.lightened(0.3))), Vector3(0, - hr * 0.95, hr * 0.55), Vector3(20, 0, 0), Vector3(0.8, 1.6, 0.8))
	_horns(hr)



func _horns(hr: float) -> void :
	var hm: = L.mat(look.get("horn", Color(0.9, 0.84, 0.7)), {"rim": 0.4, "gloss": 0.3})
	for sx in [1, -1]:
		match look.get("horns", ""):
			"curvo":
				L.part(head, L.cyl(hr * 0.07, hr * 0.15, hr * 0.62, 6), hm, Vector3(sx * hr * 0.35, hr * 1.0, - hr * 0.12), Vector3(-30, 0, - sx * 12))
				L.part(head, L.cyl(0.0, hr * 0.08, hr * 0.55, 6), hm, Vector3(sx * hr * 0.42, hr * 1.25, - hr * 0.52), Vector3(-80, 0, - sx * 12))
			"lado":
				L.part(head, L.cyl(hr * 0.1, hr * 0.17, hr * 0.75, 6), hm, Vector3(sx * hr * 0.95, hr * 0.68, 0), Vector3(0, 0, - sx * 75))
				L.part(head, L.cyl(0.0, hr * 0.1, hr * 0.6, 6), hm, Vector3(sx * hr * 1.38, hr * 1.02, 0), Vector3(0, 0, sx * 10))
			"galhada":

				L.part(head, L.cyl(hr * 0.08, hr * 0.12, hr * 0.6, 6), hm, Vector3(sx * hr * 0.71, hr * 0.95, - hr * 0.05), Vector3(0, 0, - sx * 60))
				var u: = Vector3(sx * 0.9, 0.42, 0.0)
				var nrm: = Vector3( - sx * 0.42, 0.9, 0.0)
				var palm: = Vector3(sx * hr * 1.45, hr * 1.33, - hr * 0.05)
				L.part(head, L.sph(hr * 0.6, 10), hm, palm, Vector3(0, 0, sx * 25), Vector3(1.25, 0.6, 0.25))
				for k in 4:
					L.part(head, L.cyl(0.0, hr * 0.09, hr * 0.5, 5), hm, palm + u * hr * (k * 0.3 - 0.4) + nrm * hr * 0.42, Vector3(0, 0, sx * (25 - k * 12)))



func _spikes(r: float, ln: float) -> void :
	var sm: = L.mat(look.get("spike", Color(0.3, 0.22, 0.16)), {"rim": 0.5})
	var tip: = L.mat(look.get("tip", Color(0.95, 0.9, 0.82)))
	var r3: = RandomNumberGenerator.new()
	r3.seed = 5
	for i in 30:
		var dir: = Vector3(r3.randf_range(-1.0, 1.0), r3.randf_range(0.1, 1.0), r3.randf_range(-1.0, 0.6)).normalized()
		var pos: = dir * Vector3(r * 0.9, r * 0.85, ln * 0.9)
		var mi: = L.part(torso, L.cyl(0.0, r * 0.13, r * 0.6, 5), sm if i % 4 != 0 else tip, pos + dir * r * 0.18)
		mi.basis = Basis(Quaternion(Vector3.UP, dir))


func _tail(c: Color, c2: Color) -> void :
	match look.get("tail", ""):
		"enrolado":
			L.part(tail, L.torus(0.035, 0.1), L.mat(look.get("nose", c.darkened(0.15))), Vector3(0, 0.06, -0.06), Vector3(0, 0, 90))
		"pompom":
			L.part(tail, L.sph(0.11, 10), L.mat(Color(1, 1, 1), {"rim": 0.6}))
		"longo":
			L.part(tail, L.cap(0.04, 0.6), _skin(c, c2), Vector3(0, 0.26, -0.08), Vector3(-18, 0, 0))
			L.part(tail, L.sph(0.055, 8), L.mat(look.get("tip", c2)), Vector3(0, 0.55, -0.17))
		"peludo":
			L.part(tail, L.cap(0.06, 0.42), _skin(c, c2), Vector3(0, 0.17, -0.1), Vector3(-32, 0, 0))
			L.part(tail, L.sph(0.085, 8), L.mat(look.get("tip", Color(1, 1, 1))), Vector3(0, 0.36, -0.22))
		"toco":
			L.part(tail, L.sph(0.09, 8), _skin(c, c2))
		"ponta":

			L.part(tail, L.cyl(0.0, 0.06, 0.4, 8), _skin(c, c2), Vector3(0, -0.06, -0.18), Vector3(-110, 0, 0))
			L.part(tail, L.sph(0.06, 8), _skin(c, c2))
		"nadadeira":

			var rf: float = look.get("fat", 0.28)
			var fm: = L.mat(look.get("fin", c2), {"rim": 0.45})
			for sy in [1, -1]:
				L.part(tail, L.sph(rf * 0.5, 10), fm, Vector3(0, sy * rf * 0.28, - rf * 0.4), Vector3(sy * -35, 0, 0), Vector3(0.14, 1.0, 0.65))
		"foca":

			var rf2: float = look.get("fat", 0.28)
			var fm2: = L.mat(look.get("fin", c2), {"rim": 0.45})
			for sx in [1, -1]:
				L.part(tail, L.sph(rf2 * 0.42, 10), fm2, Vector3(sx * rf2 * 0.22, - rf2 * 0.45, - rf2 * 0.4), Vector3(0, sx * 30, 0), Vector3(0.75, 0.18, 1.25))
		"pendente":

			L.part(tail, L.cap(0.07, 0.55), L.mat(look.get("tip", c2), {"rim": 0.4}), Vector3(0, -0.18, -0.12), Vector3(30, 0, 0), Vector3(1.0, 1.0, 0.7))
		"fofo":

			L.part(tail, L.sph(0.13, 10), _skin(c, c2), Vector3(0, -0.02, -0.2), Vector3(-60, 0, 0), Vector3(0.8, 1.9, 0.8))
			L.part(tail, L.sph(0.1, 8), L.mat(look.get("tip", Color(1, 1, 1))), Vector3(0, -0.12, -0.42), Vector3(-70, 0, 0), Vector3(0.85, 1.2, 0.85))
		"felpudo":

			var fm2: = _skin(c, c2)
			L.part(tail, L.sph(0.12, 10), fm2, Vector3(0, 0.1, -0.1), Vector3(-35, 0, 0), Vector3(0.85, 1.5, 0.85))
			L.part(tail, L.sph(0.13, 10), fm2, Vector3(0, 0.34, -0.16), Vector3(10, 0, 0), Vector3(0.9, 1.4, 0.9))
			L.part(tail, L.sph(0.1, 8), L.mat(look.get("tip", c.lightened(0.2))), Vector3(0, 0.5, -0.02), Vector3(50, 0, 0), Vector3(0.85, 1.2, 0.85))



func tick(d: float) -> void :
	if look["body"] == "alado":
		_tick_winged(d)
		return
	var prev_vy: = vy
	if not busy:
		vy -= 26.0 * d
		y += vy * d
		if y <= 0.0:
			y = 0.0
			if prev_vy < -1.5:
				kick( - prev_vy * 0.6)
			vy = 0.0
			_on_ground(d)
	var walking: = state == "move" and quirk == "" and not busy
	moving = lerp(moving, 1.0 if walking else 0.0, min(1.0, d * 8.0))
	if walking and not hops:
		gait += d * speed * 6.5
	_quirk(d)

	var bob: float = 0.0 if hops else abs(sin(gait)) * 0.05 * moving
	body.position.y = y + bob

	if pitch != 0.0 or body.position.z != 0.0:
		body.rotation.x = pitch
		var off: = pitch_c - Basis(Vector3.RIGHT, pitch) * pitch_c
		body.position.y += off.y
		body.position.z = off.z
	torso.scale = Vector3.ONE * (1.0 + sin(t * 2.2) * 0.02)
	if look["body"] == "ave":
		body.rotation.z = sin(gait) * 0.16 * moving
	var long: bool = look["body"] == "comprido"
	if long:

		var still: = 1.0 - moving
		segs[0].rotation.y = sin(gait) * 0.26 * moving
		segs[1].rotation.y = sin(gait - 1.3) * 0.3 * moving
		tail.rotation.y = sin(gait - 2.5) * 0.42 * moving + sin(t * 1.5) * 0.28 * still
		tail_tip.rotation.y = sin(gait - 3.6) * 0.6 * moving + sin(t * 1.5 - 0.9) * 0.45 * still
		tail.rotation.x = deg_to_rad(-10.0) - pitch
		if frill != null:
			var fk: = lerpf(0.5, 1.2, frill_k) * (1.0 + sin(t * 34.0) * 0.05 * frill_k)
			frill.scale = Vector3(fk, fk, 1.0)
		jaw.rotation.x = jaw_k * look.get("gape", 0.7)
	if look["body"] == "aquatico":
		_swim_anim(d)

	for i in legs.size():
		if look["body"] == "aquatico":
			break
		var ph: = 0.0 if (i == 0 or i == 3) else PI
		if hops:
			legs[i].rotation.x = lerp(legs[i].rotation.x, clamp(y * 2.2, 0.0, 1.0) * 0.9, min(1.0, d * 14.0))
		elif long:

			legs[i].rotation.y = sin(gait + ph) * 0.7 * moving + (sin(t * 30.0 + i * 2.0) * 0.9 * lift if i < 2 else 0.0)
			legs[i].rotation.x = 0.0 if i < 2 else - pitch
		else:
			legs[i].rotation.x = sin(gait + ph) * 0.65 * moving
			if lift > 0.0:

				legs[i].rotation.x = - pitch + (0.6 * lift if i < 2 else 0.0)
		legs[i].scale = Vector3.ONE * (1.0 - curl * 0.85)

	var air: float = clamp(vy * 0.1, -0.9, 0.9)
	for i in ears.size():
		var sx: = 1.0 if i == 0 else -1.0
		var base: = 0.0
		match look.get("ears", ""):
			"caida": base = air * 0.9
			"longa": base = - air * 0.5 + sin(t * 1.7 + i * 2.0) * 0.07
			_: base = sin(t * 2.6 + i) * 0.06
		ears[i].rotation.x = - abs(air) * 0.4 if look.get("ears", "") == "longa" else 0.0
		ears[i].rotation.z = ear_rest[i] + sx * base
	match look.get("tail", ""):
		"peludo":
			tail.rotation.z = sin(t * (16.0 if moving > 0.4 or quirk != "" else 7.0)) * 0.6
		"longo":
			tail.rotation.z = sin(t * 1.6) * 0.35
			tail.rotation.x = sin(t * 1.1) * 0.2
		"enrolado":
			tail.rotation.x = sin(t * 9.0) * 0.25
		"ponta":
			tail.rotation.y = sin(t * 2.0) * 0.3
		"pompom", "toco":
			tail.scale = Vector3.ONE * (1.0 + sin(t * 11.0) * 0.08 * (0.3 + moving))
		"leque":
			tail.scale = Vector3.ONE * (1.0 + sin(t * 1.3) * 0.06)
		"nadadeira":
			tail.rotation.y = sin(t * (13.0 if moving > 0.4 else 4.0)) * (0.2 + 0.35 * moving)
		"foca":
			tail.rotation.x = sin(t * (9.0 if moving > 0.4 else 2.5)) * 0.3
		"pendente":
			tail.rotation.z = sin(t * (9.0 if moving > 0.4 else 2.0)) * 0.25
		"fofo":
			tail.rotation.y = sin(t * (9.0 if moving > 0.4 else 2.5)) * 0.3
		"felpudo":
			tail.rotation.x = sin(t * 2.3) * 0.18
			tail.rotation.z = sin(t * 1.4) * 0.15
	for i in wings.size():
		var sx2: = 1.0 if i == 0 else -1.0
		wings[i].rotation.z = sx2 * (clamp(y * 3.0, 0.0, 1.2) + (abs(sin(t * 18.0)) * 0.9 if quirk == "bater" else 0.0))
	head.rotation.z = sin(t * 1.3) * 0.1
	head.rotation.x = sin(gait * 2.0) * 0.08 * moving - clamp(vy * 0.03, -0.25, 0.25) + (0.35 if quirk == "soneca" else 0.0) + hx
	head.rotation.y = hy
	if look.get("snout", "") == "focinho":
		head.rotation.y += sin(t * 7.0) * 0.07
	if long:

		head.rotation.y -= segs[0].rotation.y * 0.7
	head.scale = Vector3.ONE * (1.0 - curl * 0.45)
	if curl > 0.01:
		tail.scale = Vector3.ONE * (1.0 - curl * 0.6)
	if look["body"] == "mole":
		_mole_tick(d)
	_extras_ferro_tick(d)



func _swim_anim(_d: float) -> void :
	if quirk == "":
		body.rotation.z = sin(gait) * 0.14 * moving
	var patas: bool = look.get("limbs", "") == "patas"
	var flap: = 18.0 if quirk == "palmas" else 5.0 + 7.0 * moving
	for i in legs.size():
		var sx: = 1.0 if i % 2 == 0 else -1.0
		if patas:
			legs[i].rotation.x = sin(gait * 2.0 + i * 1.3) * 0.5 * moving
			legs[i].rotation.z = sx * sin(t * 3.0 + i) * 0.08
		else:
			var amp: = 0.9 if quirk == "palmas" and i < 2 else 0.2 + 0.4 * moving
			legs[i].rotation.z = sx * sin(t * flap + (0.0 if i < 2 else PI)) * amp
	var snap: = quirk == "beliscar"
	for i in claws.size():
		var sx2: = 1.0 if i == 0 else -1.0
		claws[i].rotation.x = - abs(sin(t * 9.0)) * 0.6 if snap else sin(t * 1.5 + i) * 0.08
		pincers[i].rotation.y = sx2 * (0.08 + abs(sin(t * (20.0 if snap else 2.0) + i)) * (0.55 if snap else 0.2))


func _on_ground(d: float) -> void :
	if quirk != "":
		return
	timer -= d
	match state:
		"idle":
			if timer <= 0.0:
				var r: = rng.randf()
				if r < 0.55:
					state = "move"
					target = random_home_point()
				elif r < 0.78:
					var says: Array = look.get("says", ["..."])
					say(says[rng.randi() % says.size()], 1.6)
					timer = 2.0
				else:
					start_quirk()
		"move":
			var to: = target - position
			to.y = 0
			if to.length() < 0.35:
				state = "idle"
				timer = rng.randf_range(1.0, 3.5)
			else:
				face(to, d, 10.0)
				if hops:
					vy = 4.6
					kick(-2.0)


func _physics_process(d: float) -> void :
	if busy or state != "move" or quirk != "":
		return
	if hops and y <= 0.0:
		return
	var to: = target - position
	to.y = 0
	if to.length() > 0.1:
		position += to.normalized() * min(speed * d, to.length())



func start_quirk() -> void :
	quirk = look.get("quirk", "pulo")
	quirk_t = 0.0
	match quirk:
		"pulo":
			vy = 7.0
			kick(-3.0)
		"pinote":
			vy = 8.5
			kick(-3.5)
		"bater":
			vy = 5.0
		"soneca":
			say("zzz", 2.6)
		"sentinela":
			say("!", 1.2)
		"gola":
			say("RAAAH!", 1.4)
			kick(-3.0)
		"bocejo":
			say("aaaah...", 1.4)
		"cuspe":
			spat = false
		"bola":
			vy = 4.0
			kick(-2.0)
		"dividir", "tinta", "casco":
			_mole_quirk_start()
		"cambalhota":
			vy = 7.5
			kick(-3.0)
		"palmas", "beliscar":
			vy = 3.0
			kick(-1.5)
		"esconder":
			say("...", 1.6)


func _quirk(d: float) -> void :
	if quirk == "":
		var ease_k: float = min(1.0, d * 8.0)
		pitch = lerpf(pitch, 0.0, ease_k)
		if abs(pitch) < 0.002:
			pitch = 0.0
		lift = lerpf(lift, 0.0, ease_k)
		hx = lerpf(hx, 0.0, ease_k)
		hy = lerpf(hy, 0.0, ease_k)
		frill_k = lerpf(frill_k, 0.0, ease_k)
		jaw_k = lerpf(jaw_k, 0.0, ease_k)
		curl = lerpf(curl, 0.0, ease_k)
		body.rotation.x = lerp(body.rotation.x, 0.0, min(1.0, d * 8.0))
		body.rotation.y = lerp_angle(body.rotation.y, 0.0, min(1.0, d * 8.0))
		if not look["body"] in ["ave", "aquatico"]:
			body.rotation.z = lerp(body.rotation.z, 0.0, min(1.0, d * 8.0))

		if look.get("sideways", false):
			body.rotation.y = lerp_angle(body.rotation.y, PI * 0.5 * moving, min(1.0, d * 8.0))
		if head.scale.x < 1.0:
			head.scale = head.scale.lerp(Vector3.ONE, min(1.0, d * 6.0))
		return
	quirk_t += d
	var dur: = 1.0
	match quirk:
		"pulo":
			dur = 0.7
		"pinote":

			dur = 0.75
			body.rotation.y = quirk_t / dur * TAU
			body.rotation.z = sin(quirk_t / dur * PI) * 0.5
		"rolar":

			dur = 1.1

			var ra: = quirk_t / dur * TAU
			body.rotation.z = ra
			body.position.x = hip * sin(ra)
			body.position.y = y + hip * (1.0 - cos(ra))
		"rabo":

			dur = 1.3
			body.rotation.y = quirk_t / dur * TAU * 2.0
		"soneca":

			dur = 3.2
			var k: float = clamp(min(quirk_t, dur - quirk_t) * 4.0, 0.0, 1.0)
			body.rotation.z = k * 1.35
			body.position.y = y - k * hip * 0.45
		"bater":
			dur = 0.9
		"sentinela":

			dur = 2.6
			var k: = smoothstep(0.0, 1.0, clamp(min(quirk_t, dur - quirk_t) * 4.0, 0.0, 1.0))
			lift = k
			pitch = - k * 1.3
			pitch_c = rear_c
			hx = k * 1.15
			hy = sin(quirk_t * 3.2) * 0.9 * k
		"gola":

			dur = 1.9
			var k: = smoothstep(0.0, 1.0, clamp(min(quirk_t, dur - quirk_t) * 5.0, 0.0, 1.0))
			frill_k = k
			jaw_k = k
			lift = k
			pitch = - k * 0.6
			pitch_c = rear_c
			hx = k * 0.25
			body.rotation.z = sin(quirk_t * 40.0) * 0.05 * k
		"bocejo":

			dur = 2.1
			if quirk_t < 1.5:
				jaw_k = smoothstep(0.0, 1.0, quirk_t / 1.2)
				hx = -0.3 * jaw_k
			elif jaw_k > 0.0:
				jaw_k = 0.0
				hx = 0.1
				kick(5.0)
				say("NHAC!", 1.2)
		"cuspe":

			dur = 1.1
			if quirk_t < 0.3:
				hx = -0.7 * quirk_t / 0.3
			else:
				hx = lerpf(0.35, 0.0, clamp((quirk_t - 0.3) / 0.8, 0.0, 1.0))
				if not spat:
					spat = true
					_spit()
		"bola":

			dur = 1.5
			curl = smoothstep(0.0, 1.0, clamp(min(quirk_t, dur - quirk_t) * 5.0, 0.0, 1.0))
			pitch = quirk_t / dur * TAU * 2.0
			pitch_c = Vector3(0, hip, 0)
		"dividir", "tinta", "casco":
			dur = MOLE_QUIRKS[quirk]
		"cambalhota":

			dur = 0.75
			var rb: float = min(quirk_t / dur, 1.0) * TAU
			body.rotation.x = - rb
			body.position.y = y + hip * (1.0 - cos(rb))
			body.position.z = hip * sin(rb)
		"palmas", "beliscar":
			dur = 1.0
		"esconder":

			dur = 2.0
			var kh: float = clamp(min(quirk_t, dur - quirk_t) * 5.0, 0.0, 1.0)
			head.scale = Vector3.ONE * (1.0 - kh * 0.75)
	if quirk_t >= dur and y <= 0.0:
		quirk = ""
		if look.get("quirk", "") == "bola":
			pitch = 0.0
		body.rotation = Vector3.ZERO
		body.position.x = 0.0
		body.position.z = 0.0
		state = "idle"
		timer = rng.randf_range(1.0, 3.0)
		if look.get("quirk", "") in ["rolar", "rabo"]:
			kick(4.0)



func _spit() -> void :
	say("PTUI!", 1.0)
	var gob: = L.part(self, L.sph(0.07, 8), L.mat(Color(0.85, 0.95, 1.0), {"gloss": 1.0, "rim": 0.7}))
	var p0: = body.position + head.position + Vector3(0, - head_r * 0.2, head_r * 1.5)
	gob.position = p0
	var tw: = create_tween()
	tw.tween_method( func(k: float) -> void :
		gob.position = p0 + Vector3(0, sin(k * PI) * 0.35 - k * p0.y * 0.9, k * 1.8)
		gob.scale = Vector3.ONE * (1.0 + k * 0.6), 0.0, 1.0, 0.55)
	tw.tween_callback(gob.queue_free)


func poke() -> void :
	if busy or quirk != "":
		return
	var says: Array = look.get("says", ["!"])
	say(says[0], 1.0)
	start_quirk()














var fly: Node3D
var hover: = 0.85
var flap: = 26.0
var blob: Node3D
var shade_off: = false
static var _glass_mats: = {}


func _winged(c: Color, c2: Color) -> void :
	var r: float = look.get("fat", 0.2)
	var ln: float = look.get("len", 1.1)
	var style: String = look.get("wings", "inseto")
	hover = look.get("hover", 0.85)
	flap = look.get("flap", {"inseto": 42.0, "pena": 26.0, "borboleta": 8.0}.get(style, 26.0))
	hip = hover
	bubble_h = hover + r * 2.0 + 0.75
	var skin: = _skin(c, c2)
	fly = L.pivot(body, Vector3(0, hover, 0))
	torso = L.pivot(fly)
	L.part(torso, L.sph(r, 14), skin, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.95, ln))
	if look.has("belly"):
		L.part(torso, L.sph(r * 0.86, 12), L.mat(look["belly"], {"rim": 0.4}), Vector3(0, - r * 0.16, r * 0.14), Vector3.ZERO, Vector3(0.9, 0.86, ln * 0.92))
	if look.has("stripes"):
		var sm: = L.mat(look["stripes"], {"rim": 0.3})
		for f: float in [-0.62, -0.2, 0.22]:
			var rr: = r * sqrt(1.0 - f * f) * 1.05
			L.part(torso, L.cyl(rr, rr, r * 0.24, 16), sm, Vector3(0, 0, f * r * ln), Vector3(90, 0, 0), Vector3(1.0, 1.0, 0.95))
	if look.get("stinger", false):
		L.part(torso, L.cyl(0.0, r * 0.17, r * 0.5, 8), L.mat(Color(0.16, 0.12, 0.12), {"gloss": 0.6}), Vector3(0, - r * 0.05, - r * ln - r * 0.18), Vector3(-90, 0, 0))
	if look.get("feet", false):
		var fm: = L.mat(look.get("beak", Color(1.0, 0.62, 0.1)))
		for sx in [1, -1]:
			L.part(torso, L.cap(r * 0.09, r * 0.45), fm, Vector3(sx * r * 0.32, - r * 0.95, r * 0.12))

	if look.get("head_pos", "frente") == "topo":
		head = L.pivot(fly, Vector3(0, r * 0.78, r * 0.12))
	else:
		head = L.pivot(fly, Vector3(0, r * 0.28, r * ln * 0.8 + head_r * 0.5))
	_head(c, c2)
	var hr: = head_r
	if look.has("beak"):
		var bl: float = look.get("beak_len", hr * 0.5)
		L.part(head, L.cyl(0.0, hr * 0.2, bl, 8), L.mat(look["beak"], {"gloss": 0.5}), Vector3(0, - hr * 0.18, hr * 0.82 + bl * 0.5), Vector3(90, 0, 0))
	if look.has("antennae"):
		var am: = L.mat(look["antennae"], {"gloss": 0.5})
		for sx in [1, -1]:
			L.part(head, L.cyl(hr * 0.05, hr * 0.07, hr * 1.1, 5), am, Vector3(sx * hr * 0.5, hr * 1.3, hr * 0.32), Vector3(25, 0, - sx * 25))
			L.part(head, L.sph(hr * 0.17, 8), am, Vector3(sx * hr * 0.74, hr * 1.78, hr * 0.56))

	match look.get("tail", ""):
		"penas", "tesoura":
			tail = L.pivot(fly, Vector3(0, r * 0.1, - r * ln * 0.85))
			var tm: = L.mat(c2, {"rim": 0.4})
			var fan: Array = [-0.5, 0.0, 0.5] if look["tail"] == "penas" else [-0.35, 0.35]
			for a: float in fan:
				L.part(tail, L.sph(0.5, 8), tm, Vector3(sin(a) * r * 0.35, 0, - r * 0.5), Vector3(-10, rad_to_deg(a), 0), Vector3(r * 0.45, r * 0.12, r * 1.4))

	var wc: Color = look.get("wing_color", c2)
	var ws: float = look.get("wing", 1.0)
	for sx in [1, -1]:
		var w: Node3D
		match style:
			"inseto":
				w = L.pivot(fly, Vector3(sx * r * 0.3, r * 0.78, - r * 0.05))
				var gm: = _glass(wc)
				var wl: = r * 1.6 * ws
				L.part(w, L.sph(0.5, 12), gm, Vector3(sx * wl * 0.48, 0.0, - wl * 0.1), Vector3(0, sx * 18, 0), Vector3(wl, 0.03, wl * 0.5))
				L.part(w, L.sph(0.5, 10), gm, Vector3(sx * wl * 0.32, -0.01, - wl * 0.4), Vector3(0, sx * 42, 0), Vector3(wl * 0.62, 0.03, wl * 0.32))

				L.part(w, L.cyl(0.008, 0.012, wl * 0.9, 4), L.mat(wc.darkened(0.45)), Vector3(sx * wl * 0.45, 0.01, - wl * 0.04), Vector3(0, sx * 18, sx * 90))
			"borboleta":
				w = L.pivot(fly, Vector3(sx * r * 0.25, r * 0.45, 0))
				var bm: = L.mat(wc, {"p": L.P_DOTS, "c2": look.get("wing_spots", c), "s": 3.0, "rim": 0.6})
				var bl2: = r * 2.4 * ws
				L.part(w, L.sph(0.5, 12), bm, Vector3(sx * bl2 * 0.45, 0, bl2 * 0.15), Vector3(0, - sx * 15, 0), Vector3(bl2, 0.04, bl2 * 0.75))
				L.part(w, L.sph(0.5, 10), bm, Vector3(sx * bl2 * 0.32, -0.01, - bl2 * 0.3), Vector3(0, sx * 30, 0), Vector3(bl2 * 0.65, 0.04, bl2 * 0.55))
			_:
				w = L.pivot(fly, Vector3(sx * r * 0.78, r * 0.25, 0))
				var pl: = r * 1.7 * ws
				L.part(w, L.sph(0.5, 12), L.mat(wc, {"rim": 0.45}), Vector3(sx * pl * 0.45, 0, - pl * 0.05), Vector3(0, sx * 12, 0), Vector3(pl, 0.09, pl * 0.46))
				L.part(w, L.sph(0.5, 10), L.mat(wc.darkened(0.25), {"rim": 0.4}), Vector3(sx * pl * 0.78, -0.01, - pl * 0.16), Vector3(0, sx * 25, 0), Vector3(pl * 0.48, 0.08, pl * 0.3))
		wings.append(w)

	blob = L.pivot(self, Vector3(0, 0.03, 0))
	var shm: = _glass(Color(0.05, 0.06, 0.1), 0.22)
	L.part(blob, L.cyl(r * 1.45, r * 1.45, 0.01, 18), shm).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	L.part(blob, L.cyl(r * 0.95, r * 0.95, 0.01, 18), shm, Vector3(0, 0.006, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _glass(c: Color, a: = 0.5) -> StandardMaterial3D:
	var key: = str(c, a)
	if not _glass_mats.has(key):
		var m: = StandardMaterial3D.new()
		m.albedo_color = Color(c.r, c.g, c.b, a)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_glass_mats[key] = m
	return _glass_mats[key]


func _tick_winged(d: float) -> void :
	if not shade_off:

		_no_shadow(body)
		shade_off = true
	if not busy and quirk == "":
		_on_ground(d)
	var flying: = state == "move" and quirk == "" and not busy
	moving = lerp(moving, 1.0 if flying else 0.0, min(1.0, d * 6.0))
	var slow: = flap < 15.0
	var pos: = Vector3(0, hover + sin(t * (2.0 if slow else 3.4)) * (0.09 if slow else 0.06), 0)
	var rot: = Vector3(moving * 0.3, 0, sin(t * 1.3) * 0.08)
	var beat: = flap
	var amp: = 0.8 if slow else 0.55
	torso.scale = Vector3.ONE * (1.0 + sin(t * 2.4) * 0.025)
	head.rotation = Vector3(sin(t * 1.1) * 0.08, sin(t * 0.7) * 0.25, sin(t * 1.3) * 0.08)
	if quirk != "":
		quirk_t += d
		var dur: = 1.5
		match quirk:
			"looping":

				dur = 1.0
				var a: = smoothstep(0.0, 1.0, quirk_t / dur) * TAU
				pos += Vector3(0, 0.55 * (1.0 - cos(a)), 0.55 * sin(a))
				rot.x = - a
				beat *= 1.3
			"disparada":

				var k: = quirk_t / dur
				if k < 0.4:
					pos.y = hover + 0.12
					rot = Vector3(-0.3, 0, 0)
					head.rotation = Vector3(-0.2, 0, 0)
					beat *= 1.5
				else:
					var k2: = (k - 0.4) / 0.6
					pos = Vector3(0, hover + 0.12 * (1.0 - k2), sin(k2 * PI) * 1.6)
					rot.x = cos(k2 * PI) * 0.5
			"giro":

				dur = 1.6
				head.rotation.y = smoothstep(0.0, 1.0, quirk_t / dur) * TAU
				amp *= 1.3
			_:

				var k3: = quirk_t / dur
				pos += Vector3(sin(k3 * TAU * 2.0) * 0.35, sin(k3 * PI) * 0.4, 0)
				rot.z = cos(k3 * TAU * 2.0) * 0.4
		if quirk_t >= dur:
			quirk = ""
			state = "idle"
			timer = rng.randf_range(1.0, 3.0)
	fly.position = pos
	fly.rotation = rot
	for i in wings.size():
		var sx: = 1.0 if i == 0 else -1.0
		wings[i].rotation.z = sx * (0.25 + sin(t * beat) * amp)
	if tail != null:
		tail.rotation.x = sin(t * 2.0) * 0.15

	blob.position = Vector3(pos.x, 0.03, pos.z)
	blob.scale = Vector3.ONE * clamp(1.25 - pos.y * 0.3, 0.45, 1.1)




func _extras() -> void :
	if look["body"] == "alado" or look["body"] == "ave":
		return
	var r: float = look.get("fat", 0.3)
	var ln: float = look.get("len", 0.45)
	if look.has("wings"):
		var wc: Color = look.get("wing_color", Color(1, 1, 1))
		var wl: float = r * 1.3 * look.get("wing", 1.0)
		for sx in [1, -1]:
			var w: = L.pivot(body, Vector3(sx * r * 0.55, hip + r * 0.7, ln * 0.15))
			for k in 3:
				var fm: = L.mat(wc if k < 2 else wc.darkened(0.15), {"rim": 0.5})
				L.part(w, L.sph(0.5, 10), fm, Vector3(sx * wl * (0.38 + k * 0.08), wl * 0.14 * k, - wl * (0.05 + k * 0.16)), Vector3(0, sx * (15 + k * 15), sx * 18), Vector3(wl * (0.85 - k * 0.14), 0.07, wl * 0.3))
			wings.append(w)

	var hr: = head_r

	if look.get("horns") is Color:
		var hm: = L.mat(look["horns"], {"gloss": 0.4, "rim": 0.4})
		for sx in [1, -1]:
			L.part(head, L.cyl(0.0, hr * 0.2, hr * 0.95, 6), hm, Vector3(sx * hr * 0.33, hr * 1.08, - hr * 0.3), Vector3(-38, 0, - sx * 14))
	if look.get("beard") is Color:
		L.part(head, L.cyl(hr * 0.2, 0.0, hr * 0.7, 6), L.mat(look["beard"], {"rim": 0.4}), Vector3(0, - hr * 1.0, hr * 0.55), Vector3(12, 0, 0))
	var fl: float = look.get("float", 0.0)
	if fl > 0.0:
		for ch: Node in body.get_children():
			(ch as Node3D).position.y += fl
		var puff: = L.pivot(body, Vector3(0, fl * 0.3, 0))
		var cm: = L.mat(Color(1, 1, 1), {"emit": 0.3, "rim": 0.6})
		for k in 6:
			var a: = k * TAU / 6.0
			L.part(puff, L.sph(0.12 + (k % 2) * 0.04, 8), cm, Vector3(cos(a) * r * 0.75, 0, sin(a) * ln * 0.85), Vector3.ZERO, Vector3(1.4, 0.6, 1.4))
		L.bake(puff)
		bubble_h += fl







const MOLE_QUIRKS: = {"dividir": 2.0, "tinta": 1.3, "casco": 2.4}
var tents: Array = []
var shell_n: Node3D
var twin: Node3D
var twin_head: Node3D
var ink: Node3D
var glow_l: OmniLight3D
var head_rest: = Vector3.ZERO
var mole_r: = 0.3


func _jelly_glass(c: Color, a: float, glow: = 0.0) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(c.r, c.g, c.b, a)
	m.roughness = 0.12
	m.metallic_specular = 0.9
	m.rim_enabled = true
	m.rim = 0.7
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


func _mole(c: Color, c2: Color) -> void :
	var r: float = look.get("fat", 0.3)
	mole_r = r
	hops = look.get("hop", false)
	var glow: float = look.get("glow", 0.0)
	var o: = {"rim": 0.55, "gloss": 0.7, "emit": glow * 0.5}
	if look.has("pat"):
		o["p"] = {"malhas": L.P_SPOTS, "listras": L.P_STRIPES, "pintas": L.P_DOTS, "mescla": L.P_MOTTLE}[look["pat"]]
		o["c2"] = c2
		o["s"] = look.get("pat_s", 4.0)
	var skin: = L.mat(c, o)
	var belly: = L.mat(look.get("belly", c.lightened(0.25)), {"rim": 0.4, "emit": glow * 0.3})
	torso = L.pivot(body, Vector3.ZERO)
	var top: = r * 1.7
	if look.has("shell"):

		L.part(torso, L.sph(r, 14), skin, Vector3(0, r * 0.32, 0), Vector3.ZERO, Vector3(0.85, 0.42, 1.9))
		L.part(torso, L.sph(r * 0.9, 12), belly, Vector3(0, r * 0.12, 0.05), Vector3.ZERO, Vector3(0.95, 0.2, 2.0))
		L.part(torso, L.sph(r * 0.55, 12), skin, Vector3(0, r * 0.75, r * 1.35), Vector3(-15, 0, 0), Vector3(0.95, 1.4, 0.95))
		head = L.pivot(body, Vector3(0, r * 1.25, r * 1.5))
		L.part(head, L.sph(head_r, 12), skin)

		for sx in [1, -1]:
			L.part(head, L.cyl(0.012, 0.02, head_r * 1.6, 5), skin, Vector3(sx * head_r * 0.35, head_r * 1.2, - head_r * 0.2), Vector3(-15, 0, - sx * 18))
			L.part(head, L.sph(head_r * 0.2, 8), belly, Vector3(sx * head_r * 0.6, head_r * 1.95, - head_r * 0.4))
		shell_n = L.pivot(body, Vector3(0, r * 0.62, - r * 0.35))
		var sc: Color = look["shell"]
		var sm: = L.mat(sc, {"p": L.P_STRIPES, "c2": sc.darkened(0.35), "s": 6.0, "gloss": 0.6, "rim": 0.5})
		L.part(shell_n, L.sph(r * 0.95, 14), sm, Vector3(0, r * 0.55, 0), Vector3(0, 0, 90), Vector3(0.75, 1.0, 1.0))
		var sd: = L.mat(sc.darkened(0.3), {"gloss": 0.5})
		for sx in [1, -1]:
			L.part(shell_n, L.torus(r * 0.32, r * 0.48), sd, Vector3(sx * r * 0.68, r * 0.6, 0), Vector3(0, 0, 90))
			L.part(shell_n, L.sph(r * 0.2, 8), sd, Vector3(sx * r * 0.7, r * 0.6, 0))
		top = r * 2.0
	elif look.get("translucent", false):

		var g: = _jelly_glass(c, 0.55, glow)
		var mi: = L.part(torso, L.sph(r, 18), g, Vector3(0, r * 0.75, 0), Vector3.ZERO, Vector3(1.05, 0.85, 1.05))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		L.part(torso, L.cyl(r * 0.9, r * 0.98, r * 0.12, 16), L.mat(c2, {"rim": 0.5, "emit": glow * 0.4}), Vector3(0, r * 0.06, 0))
		var inn: = L.pivot(torso, Vector3( - r * 0.15, r * 0.62, - r * 0.1), Vector3(10, 30, 15))
		match look.get("inside", "estrela"):
			"moeda":
				L.part(inn, L.cyl(r * 0.3, r * 0.3, r * 0.08, 14), L.mat(Color(1.0, 0.8, 0.15), {"gloss": 1.0, "rim": 0.6}), Vector3.ZERO, Vector3(80, 0, 0))
			"peixe":
				L.part(inn, L.sph(r * 0.28, 10), L.mat(Color(1.0, 0.55, 0.15), {"gloss": 0.6}), Vector3.ZERO, Vector3.ZERO, Vector3(0.6, 0.9, 1.4))
				L.part(inn, L.cyl(0.0, r * 0.22, r * 0.25, 4), L.mat(Color(1.0, 0.45, 0.1)), Vector3(0, 0, - r * 0.48), Vector3(-90, 0, 0), Vector3(0.3, 1.0, 1.0))
			_:
				var pts: Array = []
				for k in 10:
					var rr: float = r * (0.34 if k % 2 == 0 else 0.15)
					pts.append(Vector2(cos(TAU * k / 10.0 + PI / 2.0) * rr, sin(TAU * k / 10.0 + PI / 2.0) * rr))
				L.part(inn, L.prism(pts, r * 0.12), L.mat(Color(1.0, 0.9, 0.25), {"gloss": 1.0, "emit": 0.3, "rim": 0.6}))

		L.part(torso, L.sph(r * 0.16, 8), L.mat(Color(1, 1, 1), {"emit": 0.6}), Vector3(r * 0.45, r * 1.3, r * 0.35), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
		head = L.pivot(body, Vector3(0, r * 0.9, r * 0.9 - head_r * 0.78))
	else:

		var leg: = r * 0.75 if look.get("tentacles", 0) > 0 else 0.0
		L.part(torso, L.sph(r, 16), skin, Vector3(0, leg + r * 0.95, - r * 0.1), Vector3(-12, 0, 0), Vector3(1.0, 1.2, 1.05))
		L.part(torso, L.sph(r * 0.8, 12), belly, Vector3(0, leg + r * 0.4, r * 0.1), Vector3.ZERO, Vector3(1.05, 0.6, 1.05))
		head = L.pivot(body, Vector3(0, leg + r * 0.72, r * 0.95 - head_r * 0.78))
		top = leg + r * 2.1
		var n: int = look.get("tentacles", 0)
		var tm: = L.mat(c2, {"rim": 0.5, "emit": glow * 0.4})
		var dots: = L.mat(look.get("belly", c.lightened(0.35)), {"emit": glow * 0.6})
		for i in n:
			var a: = TAU * (i + 0.5) / n
			var base: = L.pivot(torso, Vector3(sin(a) * r * 0.55, leg + r * 0.2, cos(a) * r * 0.55), Vector3(0, rad_to_deg(a), 0))
			var parent: = base
			var sl: = r * 0.55
			var rad: = r * 0.17
			var chain: Array = []
			for k in 3:
				var rest: float = [0.95, -0.5, -0.6][k]
				var seg: = L.pivot(parent, Vector3(0, 0, sl if k > 0 else 0.0), Vector3(rad_to_deg(rest), 0, 0))
				L.part(seg, L.cap(rad, sl + rad), tm, Vector3(0, 0, sl * 0.5), Vector3(90, 0, 0))
				if k < 2:
					L.part(seg, L.sph(rad * 0.45, 6), dots, Vector3(0, - rad * 0.8, sl * 0.5))
				chain.append(seg)
				tents.append([seg, rest, i * 1.3 + k * 0.9])
				parent = seg
				rad *= 0.72
				sl *= 0.85

			chain.reverse()
			for seg: Node3D in chain:
				L.bake(seg)
				_no_shadow(seg)
	L.part(head, L.sph(head_r * 0.3, 8), L.mat(Color(0.25, 0.08, 0.12)), Vector3(0, - head_r * 0.45, head_r * 0.82), Vector3.ZERO, Vector3(1.3, 0.55, 0.5))
	head_rest = head.position
	hip = r
	bubble_h = top + 0.7
	if glow > 0.0:
		glow_l = OmniLight3D.new()
		glow_l.light_color = c.lightened(0.3)
		glow_l.omni_range = 1.8
		glow_l.light_energy = 0.6
		glow_l.position = Vector3(0, top * 0.5, 0)
		body.add_child(glow_l)


func _mole_tick(_d: float) -> void :
	var r: = mole_r
	var jelly: bool = look.get("translucent", false)

	if hops:
		var st: float = clamp(abs(vy) * 0.05, 0.0, 0.4) if y > 0.0 else 0.0
		torso.scale = Vector3(1.0 - st * 0.45, 1.0 + st, 1.0 - st * 0.45)
	else:
		var w: = (sin(gait) * 0.5 + 0.5) * moving
		torso.scale = Vector3(1.0 - w * 0.1, 1.0 - w * 0.18, 1.0 + w * 0.32)
		body.position.y = y
	var wob: = sin(t * (7.0 if jelly else 3.0)) * (0.05 if jelly else 0.025)
	torso.scale *= Vector3(1.0 + wob, 1.0 - wob, 1.0 + wob)
	var flare: = 0.0
	if quirk == "tinta":
		flare = sin(clamp(quirk_t / MOLE_QUIRKS["tinta"], 0.0, 1.0) * PI)
	for tn: Array in tents:
		var seg: Node3D = tn[0]
		var amp: = 0.4 if quirk == "tinta" else 0.16 + 0.18 * moving
		seg.rotation.x = tn[1] - flare * 0.7 + sin(t * (2.4 + 4.0 * moving) - tn[2]) * amp
	if glow_l != null:
		glow_l.light_energy = 0.55 + sin(t * 2.3) * 0.25
	if shell_n != null:
		shell_n.rotation.z = sin(gait * 0.5) * 0.06 * moving

	var k: float = quirk_t / MOLE_QUIRKS.get(quirk, 1.0)
	match quirk:
		"dividir":
			var stretch: float = clamp(k / 0.2, 0.0, 1.0) * (1.0 - smoothstep(0.2, 0.32, k))
			var off: float = smoothstep(0.18, 0.4, k) * (1.0 - smoothstep(0.72, 0.95, k)) * r * 1.35
			var sc: = 1.0 - 0.28 * off / (r * 1.35)
			torso.scale = Vector3(sc * (1.0 + stretch * 0.9), sc * (1.0 - stretch * 0.4), sc)
			torso.position = Vector3( - off, 0, 0)
			head.position = head_rest * sc + Vector3( - off, 0, 0)
			head.scale = Vector3.ONE * sc
			if twin != null:
				twin.visible = off > 0.02
				twin_head.visible = twin.visible
				var hop2: float = abs(sin(k * TAU * 2.0)) * 0.18 * off / (r * 1.35)
				twin.position = Vector3(off, hop2, 0)
				twin.scale = torso.scale
				twin_head.position = head_rest * sc + Vector3(off, hop2, 0)
				twin_head.scale = head.scale
				twin_head.rotation.y = sin(t * 3.0) * 0.4
		"tinta":
			body.rotation.y = smoothstep(0.0, 1.0, k) * TAU
			if ink != null:
				var s2: float = sin(clamp(k * 1.4 - 0.2, 0.0, 1.0) * PI)
				ink.scale = Vector3.ONE * max(0.01, s2)
				ink.position.y = 0.2 + k * 0.4
		"casco":
			if shell_n != null:
				var s3: float = clamp(min(quirk_t, MOLE_QUIRKS["casco"] - quirk_t) * 3.0, 0.0, 1.0)
				torso.scale = Vector3(1.0 - s3 * 0.6, 1.0 - s3 * 0.7, 1.0 - s3 * 0.85)
				head.position = head_rest.lerp(shell_n.position + Vector3(0, r * 0.4, r * 0.2), s3)
				head.scale = Vector3.ONE * max(0.05, 1.0 - s3)
				shell_n.rotation.z = sin(quirk_t * 22.0) * 0.12 * s3
				shell_n.position.y = r * 0.62 - s3 * r * 0.25
		"":
			if twin != null:
				twin.queue_free()
				twin_head.queue_free()
				twin = null
				twin_head = null
			if ink != null:
				ink.queue_free()
				ink = null
			torso.position = Vector3.ZERO
			head.position = head_rest
			head.scale = Vector3.ONE
			if shell_n != null:
				shell_n.position.y = r * 0.62


func _mole_quirk_start() -> void :
	match quirk:
		"dividir":
			twin = torso.duplicate()
			twin_head = head.duplicate()
			twin.visible = false
			twin_head.visible = false
			body.add_child(twin)
			body.add_child(twin_head)
			say("blorp!", 1.2)
			kick(4.0)
		"tinta":
			vy = 6.0
			kick(-3.0)
			ink = Node3D.new()
			var im: = L.mat(Color(0.12, 0.08, 0.2), {"rim": 0.6, "gloss": 0.4})
			for k in 5:
				var a: = TAU * k / 5.0
				L.part(ink, L.sph(0.16 + (k % 2) * 0.06, 8), im, Vector3(cos(a) * 0.22, sin(k * 1.9) * 0.1, sin(a) * 0.22))
			ink.position = Vector3(0, 0.2, 0)
			ink.scale = Vector3.ONE * 0.01
			add_child(ink)
			say("BLUP!", 1.0)
		"casco":
			say("...", 1.6)







var bits: Array = []


func _extras_ferro(_c: Color, _c2: Color) -> void :
	var hr: = head_r
	var metal: = L.mat(Color(0.55, 0.58, 0.62), {"gloss": 0.9, "rim": 0.5})
	if look.has("rivets"):
		var r2: float = look.get("fat", 0.3)
		var zs: float = 1.15 if look["body"] == "ave" else look.get("len", 0.45) / r2
		var rm: = L.mat(look["rivets"], {"gloss": 1.0, "rim": 0.6})
		L.part(torso, L.torus(r2 * 0.96, r2 * 1.05), metal, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, zs))
		for k in 10:
			var a2: = TAU * k / 10.0
			L.part(torso, L.sph(r2 * 0.07, 6), rm, Vector3(cos(a2) * r2 * 1.05, 0, sin(a2) * r2 * 1.05 * zs))
		for sx in [1, -1]:
			L.part(head, L.sph(hr * 0.12, 6), rm, Vector3(sx * hr * 0.95, - hr * 0.1, 0))
	if look.has("lamp"):
		var lp: = L.pivot(head, Vector3(0, hr * 0.72, hr * 0.45), Vector3(35, 0, 0))
		L.part(lp, L.cyl(hr * 0.22, hr * 0.26, hr * 0.25, 10), metal, Vector3(0, hr * 0.1, 0))
		L.part(lp, L.sph(hr * 0.32, 12), L.mat(look["lamp"], {"emit": 0.8, "gloss": 1.0, "rim": 0.8}), Vector3(0, hr * 0.42, 0), Vector3.ZERO, Vector3(1.0, 1.15, 1.0))
		bits.append(lp)
	if look.has("antenna"):
		var an: = L.pivot(head, Vector3(0, hr * 0.85, - hr * 0.3))
		L.part(an, L.cyl(0.012, 0.018, hr * 1.5, 5), metal, Vector3(0, hr * 0.75, 0))
		L.part(an, L.sph(max(0.04, hr * 0.24), 8), L.mat(look["antenna"], {"emit": 0.7, "gloss": 1.0}), Vector3(0, hr * 1.55, 0))
		bits.append(an)
	for bn: Node3D in bits:
		L.bake(bn)
		_no_shadow(bn)
	if look.get("helmet", false):
		var hm2: = L.part(head, L.sph(hr * 1.75, 18), _jelly_glass(Color(0.75, 0.92, 1.0), 0.28), Vector3(0, hr * 0.25, hr * 0.15))
		hm2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		L.part(head, L.torus(hr * 1.2, hr * 1.42), metal, Vector3(0, - hr * 0.95, hr * 0.1), Vector3(-10, 0, 0))
		L.part(head, L.sph(hr * 0.3, 8), L.mat(Color(1, 1, 1), {"emit": 0.6}), Vector3(hr * 0.8, hr * 1.2, hr * 0.8), Vector3.ZERO, Vector3(1.0, 0.5, 1.0))


func _extras_ferro_tick(_d: float) -> void :
	for i in bits.size():
		(bits[i] as Node3D).rotation.z = sin(t * 5.0 + i * 1.7) * 0.18 * (0.4 + moving)
