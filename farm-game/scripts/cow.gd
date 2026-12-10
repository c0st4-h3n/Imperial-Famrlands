extends "res://scripts/critter.gd"


var head: Node3D
var ear_l: Node3D
var ear_r: Node3D
var tail: Node3D
var udder: Node3D
var jaw: Node3D
var legs: Array = []
var state: = "idle"
var timer: = 1.0
var target: = Vector3.ZERO
var y: = 0.0
var vy: = 0.0
var flip: = 0.0
var flipping: = false
var tail_a: = 0.0
var tail_v: = 0.0
var ud: = 0.0
var ud_v: = 0.0
var spin: = 0.0


func build() -> void :
	bubble_h = 2.1
	var hide: = L.mat(Color(0.99, 0.98, 0.95), {"p": L.P_SPOTS, "c2": Color(0.14, 0.12, 0.13), "s": 1.6})
	var pink: = L.mat(Color(1.0, 0.68, 0.72), {"gloss": 0.3})
	var hoof: = L.mat(Color(0.2, 0.16, 0.15))
	body.position = Vector3(0, 0.0, 0)
	var torso: = L.pivot(body, Vector3(0, 0.85, 0))
	L.part(torso, L.rbox(Vector3(0.95, 0.85, 1.35), 0.4), hide)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var leg: = L.pivot(torso, Vector3(sx * 0.3, -0.3, sz * 0.45))
			L.part(leg, L.cap(0.12, 0.5), hide, Vector3(0, -0.22, 0))
			L.part(leg, L.cyl(0.13, 0.14, 0.12, 12), hoof, Vector3(0, -0.5, 0))
			legs.append(leg)
	udder = L.pivot(torso, Vector3(0, -0.42, -0.25))
	L.part(udder, L.sph(0.2, 14), pink, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.8, 1))
	for i in 4:
		L.part(udder, L.cap(0.035, 0.14), pink, Vector3((i % 2 - 0.5) * 0.16, -0.16, (int(i / 2.0) - 0.5) * 0.16))
	tail = L.pivot(torso, Vector3(0, 0.25, -0.66))
	L.part(tail, L.cyl(0.025, 0.03, 0.55, 8), hide, Vector3(0, -0.27, 0))
	L.part(tail, L.sph(0.08, 10), hoof, Vector3(0, -0.57, 0), Vector3.ZERO, Vector3(1, 1.5, 1))
	head = L.pivot(torso, Vector3(0, 0.3, 0.72))
	L.part(head, L.rbox(Vector3(0.6, 0.6, 0.55), 0.26), hide)
	jaw = L.pivot(head, Vector3(0, -0.14, 0.2))
	L.part(jaw, L.rbox(Vector3(0.52, 0.36, 0.34), 0.17), pink, Vector3(0, 0, 0.08))
	for sx in [-1, 1]:
		L.part(jaw, L.sph(0.04, 8), L.mat(Color(0.75, 0.4, 0.45)), Vector3(sx * 0.11, 0.05, 0.25), Vector3.ZERO, Vector3(1, 1.3, 0.5))

	L.part(jaw, L.rbox(Vector3(0.12, 0.04, 0.24), 0.02), L.mat(Color(0.95, 0.35, 0.45), {"gloss": 0.5}), Vector3(0.14, -0.13, 0.2), Vector3(25, 30, 0))
	var horn: = L.mat(Color(0.95, 0.9, 0.75), {"gloss": 0.4})
	L.part(head, L.cyl(0.0, 0.06, 0.24, 8), horn, Vector3(0.22, 0.36, -0.05), Vector3(0, 0, -30))
	L.part(head, L.cyl(0.0, 0.06, 0.24, 8), horn, Vector3(-0.22, 0.36, -0.05), Vector3(0, 0, 30))
	ear_l = L.pivot(head, Vector3(0.3, 0.16, -0.08))
	ear_r = L.pivot(head, Vector3(-0.3, 0.16, -0.08))
	L.part(ear_l, L.sph(0.13, 10), hide, Vector3(0.12, 0, 0), Vector3.ZERO, Vector3(1.2, 0.35, 0.7))
	L.part(ear_r, L.sph(0.13, 10), hide, Vector3(-0.12, 0, 0), Vector3.ZERO, Vector3(1.2, 0.35, 0.7))

	add_eye(head, Vector3(0.16, 0.14, 0.26), 0.14, 0.42, Vector3(0.25, 0.05, 1), Vector2(-0.5, 0.5))
	add_eye(head, Vector3(-0.17, 0.1, 0.26), 0.1, 0.5, Vector3(-0.25, 0.05, 1), Vector2(-0.6, -0.5))

	L.part(torso, L.cyl(0.05, 0.1, 0.13, 10), L.mat(Color(1.0, 0.78, 0.15), {"gloss": 1.0}), Vector3(0, -0.12, 0.72))
	timer = rng.randf_range(0.5, 3.0)


func tick(d: float) -> void :
	var prev_vy: = vy
	if not busy:
		vy -= 26.0 * d
		y += vy * d
		if y <= 0.0:
			y = 0.0
			if prev_vy < -1.5:
				kick( - prev_vy * 0.75)
				ud_v -= prev_vy * 3.0
				tail_v += 8.0
			vy = 0.0
			if flipping:
				flipping = false
				flip = 0.0
			_on_ground(d)
		elif flipping:
			flip += d * TAU / 0.72
		body.position.y = y
		body.rotation.x = - flip
		body.rotation.y = lerp(body.rotation.y, 0.0, d * 6.0)

	tail_v += ( - tail_a * 40.0 - tail_v * 2.5) * d + sin(t * 2.1) * 3.0 * d
	tail_a += tail_v * d
	tail.rotation.z = tail_a
	tail.rotation.x = -0.35 - clamp(vy * 0.08, -0.8, 0.8)
	ud_v += ( - ud * 160.0 - ud_v * 5.0) * d
	ud += ud_v * d
	udder.scale = Vector3(1.0 - ud * 0.5, 1.0 + ud, 1.0 - ud * 0.5)
	var e: float = clamp(vy * 0.12, -1.0, 1.0)
	ear_l.rotation.z = - e + sin(t * 3.0) * 0.08
	ear_r.rotation.z = e - sin(t * 3.0) * 0.08
	jaw.position.x = sin(t * 5.0) * 0.035
	jaw.scale.y = 1.0 + sin(t * 10.0) * 0.06
	var air: float = clamp(y * 1.5, 0.0, 1.0)
	for i in legs.size():
		var front: = 1.0 if i % 2 == 1 else -1.0
		legs[i].rotation.x = lerp(legs[i].rotation.x, air * 0.7 * front, d * 14.0)
	head.rotation.z = sin(t * 1.3) * 0.12
	head.rotation.x = - clamp(vy * 0.04, -0.3, 0.3)


func _on_ground(d: float) -> void :
	timer -= d
	match state:
		"idle":
			if timer <= 0.0:
				var r: = rng.randf()
				if r < 0.6:
					state = "move";target = random_home_point()
				elif r < 0.78:
					say(["MUUU", "muu?", "MÚ.", "Muuuito bom"][rng.randi() % 4], 1.6);timer = 2.0
				else:

					vy = 9.5;flipping = true;kick(-3.0);timer = 2.0
		"move":
			var to: = target - position
			to.y = 0
			if to.length() < 0.5:
				state = "idle";timer = rng.randf_range(1.0, 3.5)
			else:
				face(to, d, 30.0)
				vy = 5.2
				kick(-2.5)


func _physics_process(d: float) -> void :
	if busy or state != "move" or y <= 0.0 or flipping:
		return
	var to: = target - position
	to.y = 0
	if to.length() > 0.1:
		position += to.normalized() * min(2.6 * d, to.length())


func poke() -> void :
	if busy:
		return
	vy = 9.5
	flipping = true
	kick(-3.0)
	say("MUUU!", 1.0)
