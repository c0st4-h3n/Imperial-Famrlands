extends "res://scripts/critter.gd"


var emperor: = false
var head: Node3D
var neck: Node3D
var wing_l: Node3D
var wing_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var crown: Node3D
var scepter: Node3D
var state: = "idle"
var timer: = 1.0
var target: = Vector3.ZERO
var speed: = 1.3
var peck: = 0.0
var flap: = 0.0
var hop_y: = 0.0
var hop_v: = 0.0
var crown_slip: = 0.0
var calm: = false

const WHITE: = Color(0.98, 0.96, 0.9)
const DECREES: = ["DECRETO Nº 47:\nmilho é moeda!", "Tragam-me\nMAIS MILHO!", "Declaro guerra\nà raposa!", "Ovo é\npatrimônio!", "Imposto novo:\n3 minhocas", "CÓ! (isso é lei)"]


func build() -> void :
	bubble_h = 1.5 if not emperor else 2.3
	var feather: = L.mat(WHITE if not emperor else Color(1.0, 0.93, 0.75), {"p": L.P_MOTTLE, "c2": Color(0.9, 0.86, 0.78), "s": 3.0})
	var orange: = L.mat(Color(1.0, 0.6, 0.1), {"gloss": 0.3})
	var red: = L.mat(Color(0.92, 0.16, 0.14), {"gloss": 0.3})
	leg_l = L.pivot(self, Vector3(0.13, 0.3, 0))
	leg_r = L.pivot(self, Vector3(-0.13, 0.3, 0))
	for leg in [leg_l, leg_r]:
		L.part(leg, L.cyl(0.03, 0.03, 0.3, 8), orange, Vector3(0, -0.15, 0))
		L.part(leg, L.rbox(Vector3(0.14, 0.04, 0.2), 0.02), orange, Vector3(0, -0.28, 0.05))
	body.position = Vector3(0, 0.28, 0)
	var torso: = L.pivot(body, Vector3(0, 0.32, 0))
	L.part(torso, L.sph(0.36), feather, Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 1.0, 1.15))

	for i in 3:
		L.part(torso, L.sph(0.16, 12), feather, Vector3((i - 1) * 0.12, 0.22, -0.36), Vector3(-35, (i - 1) * 20, 0), Vector3(0.5, 1.5, 0.35))
	wing_l = L.pivot(torso, Vector3(0.32, 0.08, 0))
	wing_r = L.pivot(torso, Vector3(-0.32, 0.08, 0))
	L.part(wing_l, L.sph(0.2, 12), feather, Vector3(0.03, -0.1, -0.02), Vector3.ZERO, Vector3(0.3, 1.0, 1.25))
	L.part(wing_r, L.sph(0.2, 12), feather, Vector3(-0.03, -0.1, -0.02), Vector3.ZERO, Vector3(0.3, 1.0, 1.25))
	neck = L.pivot(torso, Vector3(0, 0.22, 0.2))
	L.part(neck, L.cap(0.13, 0.42), feather, Vector3(0, 0.1, 0.02), Vector3(12, 0, 0))
	head = L.pivot(neck, Vector3(0, 0.33, 0.06))
	L.part(head, L.sph(0.2), feather)
	L.part(head, L.cyl(0.0, 0.075, 0.2, 10), orange, Vector3(0, -0.02, 0.24), Vector3(90, 0, 0))
	for i in 3:
		L.part(head, L.sph(0.07, 10), red, Vector3(0, 0.2 - abs(i - 1) * 0.03, 0.08 - i * 0.08), Vector3.ZERO, Vector3(0.6, 1.0 + (1 - abs(i - 1)) * 0.4, 1.0))
	L.part(head, L.sph(0.06, 10), red, Vector3(0, -0.15, 0.17), Vector3.ZERO, Vector3(0.7, 1.4, 0.7))
	add_eye(head, Vector3(0.15, 0.05, 0.1), 0.085, 0.5, Vector3(1, 0.1, 0.45))
	add_eye(head, Vector3(-0.15, 0.05, 0.1), 0.085, 0.5, Vector3(-1, 0.1, 0.45))
	if emperor:
		_build_regalia(torso)


func _build_regalia(torso: Node3D) -> void :
	var gold: = L.mat(Color(1.0, 0.78, 0.15), {"gloss": 1.0, "rim": 0.6})
	crown = L.pivot(head, Vector3(0, 0.2, 0))
	L.part(crown, L.cyl(0.2, 0.17, 0.12, 16), gold, Vector3(0, 0.06, 0))
	for i in 6:
		var a: = TAU * i / 6.0
		L.part(crown, L.cyl(0.0, 0.05, 0.14, 6), gold, Vector3(cos(a) * 0.17, 0.18, sin(a) * 0.17))
		L.part(crown, L.sph(0.03, 8), L.mat([Color(0.9, 0.1, 0.2), Color(0.1, 0.5, 0.95)][i % 2], {"gloss": 1.0, "emit": 0.3}), Vector3(cos(a + 0.5) * 0.19, 0.06, sin(a + 0.5) * 0.19))

	var cape: = L.mat(Color(0.75, 0.08, 0.15), {"gloss": 0.2})
	L.part(torso, L.lathe([Vector2(0.52, -0.3), Vector2(0.4, 0.05), Vector2(0.24, 0.28)], 20), cape, Vector3(0, 0, -0.08), Vector3(-8, 0, 0), Vector3(1.0, 1.0, 1.05))
	L.part(torso, L.torus(0.2, 0.3), L.mat(Color(1, 1, 1), {"p": L.P_DOTS, "c2": Color(0.1, 0.1, 0.12), "s": 4.0}), Vector3(0, 0.26, -0.03), Vector3(-8, 0, 0))

	scepter = L.pivot(wing_l, Vector3(0.1, -0.12, 0.1))
	L.part(scepter, L.cyl(0.02, 0.02, 0.7, 8), gold, Vector3(0, 0.25, 0))
	L.part(scepter, L.cap(0.08, 0.3), L.mat(Color(1.0, 0.85, 0.2), {"p": L.P_DOTS, "c2": Color(0.9, 0.65, 0.1), "s": 9.0, "gloss": 0.4}), Vector3(0, 0.68, 0))
	L.part(scepter, L.cyl(0.0, 0.07, 0.25, 6), L.mat(Color(0.4, 0.75, 0.25)), Vector3(0.05, 0.52, 0), Vector3(0, 0, -25))


func tick(d: float) -> void :
	timer -= d
	flap = move_toward(flap, 0.0, d * 1.2)
	hop_v -= 22.0 * d
	hop_y += hop_v * d
	if hop_y < 0.0:
		if hop_v < -2.0:
			kick( - hop_v * 0.9)
		hop_y = 0.0
		hop_v = 0.0
	if emperor:
		_tick_emperor(d)
	else:
		_tick_normal(d)
	var wf: = sin(t * 38.0) * flap
	wing_l.rotation.z = 0.1 + abs(wf) * 1.5
	wing_r.rotation.z = -0.1 - abs(wf) * 1.5
	body.position.y = 0.28 + hop_y + (abs(sin(t * 13.0)) * 0.05 if state == "walk" or state == "panic" else sin(t * 2.5) * 0.012)


func _tick_normal(d: float) -> void :
	match state:
		"idle":
			head.rotation.y = lerp(head.rotation.y, sin(floor(t * 1.7) * 2.4) * 0.8, d * 18.0)
			neck.rotation.x = lerp(neck.rotation.x, 0.0, d * 10.0)
			_legs(0.0)
			if timer <= 0.0:
				var r: = rng.randf()
				if r < 0.45:
					state = "walk";target = random_home_point()
				elif r < 0.85:
					state = "peck";timer = rng.randf_range(1.2, 2.4)
				elif r < 0.93 and not calm:
					state = "panic";timer = rng.randf_range(1.6, 2.6);flap = 3.0
					say(["CÓCÓCÓ!!", "A RAPOSA!", "CÓÓÓ?!"][rng.randi() % 3], 1.2)
				else:
					say(["có.", "cocoricó", "milho?"][rng.randi() % 3], 1.4);timer = 1.5
		"walk":
			var to: = target - position
			to.y = 0
			if to.length() < 0.15:
				state = "idle";timer = rng.randf_range(0.4, 1.6)
			else:
				face(to, d)
				position += to.normalized() * speed * d

				neck.rotation.x = (fmod(t * 6.5, 1.0) - 0.5) * 0.7
				body.rotation.z = sin(t * 13.0) * 0.16
				_legs(sin(t * 13.0))
		"peck":
			var ph: = fmod(t * 3.2, 1.0)
			var down: = smoothstep(0.0, 0.25, ph) * (1.0 - smoothstep(0.35, 0.6, ph))
			body.rotation.x = down * 1.05
			neck.rotation.x = down * 0.5
			_legs(0.0)
			if timer <= 0.0:
				body.rotation.x = 0.0
				state = "idle";timer = rng.randf_range(0.3, 1.0)
		"panic":
			rotation.y += d * 7.0
			position += Vector3(sin(rotation.y), 0, cos(rotation.y)) * 3.2 * d
			var off: = position - home
			off.y = 0
			if off.length() > home_r:
				position = home + off.normalized() * home_r
			flap = 1.0
			neck.rotation.x = -0.4
			head.rotation.y = sin(t * 30.0) * 0.4
			body.rotation.z = sin(t * 22.0) * 0.25
			_legs(sin(t * 28.0))
			if timer <= 0.0:
				body.rotation.z = 0.0
				state = "idle";timer = 1.0;kick(3.0)
	if state != "walk" and state != "panic":
		body.rotation.z = lerp(body.rotation.z, 0.0, d * 10.0)


func _tick_emperor(d: float) -> void :
	_legs(0.0)

	crown_slip += d * 0.035
	if crown_slip > 0.17:
		crown_slip = 0.0
		hop_v = 3.5
		flap = 0.6
		kick(-2.0)
	crown.position.y = 0.2 - crown_slip
	crown.rotation.z = crown_slip * 1.6
	head.rotation.y = sin(t * 0.7) * 0.5
	head.rotation.z = sin(t * 1.1) * 0.08
	var raise: = 0.0
	if state == "decree":
		raise = 1.0
		if timer <= 0.0:
			state = "idle";timer = rng.randf_range(4.0, 7.0)
	elif timer <= 0.0:
		state = "decree";timer = 2.6
		say(DECREES[rng.randi() % DECREES.size()], 2.4)
		kick(4.0)
	scepter.rotation.z = lerp(scepter.rotation.z, -0.3 + raise * 0.5 + sin(t * 14.0) * 0.18 * raise, d * 9.0)
	scepter.position.y = lerp(scepter.position.y, -0.12 + raise * 0.3, d * 9.0)
	wing_l.rotation.x = lerp(wing_l.rotation.x, - raise * 0.5, d * 8.0)


func _legs(s: float) -> void :
	leg_l.rotation.x = s * 0.8
	leg_r.rotation.x = - s * 0.8


func poke() -> void :
	super.poke()
	hop_v = 6.0
	flap = 1.5
	say(["CÓ!", "EI!", "Respeito!"][rng.randi() % 3] if not emperor else "INSOLÊNCIA!", 1.0)
