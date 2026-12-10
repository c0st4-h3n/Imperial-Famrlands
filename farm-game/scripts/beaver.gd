extends "res://scripts/critter.gd"


var base: = Vector3.ZERO
var goal: = Vector3.ZERO
var state: = "idle"
var arm: Node3D
var tail: Node3D
var feet: Array = []
var tail_a: = 0.0
var tail_v: = 0.0
var swing: = 0.0
var slap: = 2.0
var face_dir: = Vector3(0, 0, 1)
const SPEED: = 4.2


func build() -> void :
	remove_from_group("critters")
	bubble_h = 1.5
	bubble_scale = 1.4
	var fur: = L.mat(Color(0.55, 0.36, 0.2), {"p": L.P_MOTTLE, "c2": Color(0.42, 0.26, 0.14), "s": 4.0, "rim": 0.4})
	var light: = L.mat(Color(0.85, 0.68, 0.45))
	var dark: = L.mat(Color(0.2, 0.14, 0.12))
	for sx in [-1, 1]:
		var f: = L.pivot(self, Vector3(sx * 0.13, 0.08, 0.02))
		L.part(f, L.sph(0.1, 8), dark, Vector3(0, 0, 0.04), Vector3.ZERO, Vector3(0.9, 0.5, 1.4))
		feet.append(f)
	body.position = Vector3(0, 0.1, 0)
	var torso: = L.pivot(body, Vector3(0, 0.34, 0))
	L.part(torso, L.sph(0.3, 16), fur, Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 1.12, 0.9))
	L.part(torso, L.sph(0.22, 12), light, Vector3(0, -0.03, 0.14), Vector3.ZERO, Vector3(0.9, 1.1, 0.6))

	tail = L.pivot(torso, Vector3(0, -0.2, -0.22))
	L.part(tail, L.rbox(Vector3(0.26, 0.05, 0.46), 0.025), L.mat(Color(0.28, 0.2, 0.16), {"p": L.P_DOTS, "c2": Color(0.18, 0.12, 0.1), "s": 9.0}), Vector3(0, 0, -0.22))
	var head: = L.pivot(torso, Vector3(0, 0.4, 0.04))
	L.part(head, L.sph(0.23, 14), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1.05, 0.95, 1.0))
	L.part(head, L.sph(0.13, 10), light, Vector3(0, -0.06, 0.17), Vector3.ZERO, Vector3(1.2, 0.8, 0.9))
	L.part(head, L.sph(0.045, 8), dark, Vector3(0, -0.01, 0.28))
	for sx in [-1, 1]:
		L.part(head, L.rbox(Vector3(0.055, 0.1, 0.03), 0.012), L.mat(Color(1, 1, 0.95), {"gloss": 0.6}), Vector3(sx * 0.032, -0.16, 0.24))
		L.part(head, L.sph(0.06, 8), fur, Vector3(sx * 0.19, 0.13, -0.04), Vector3.ZERO, Vector3(1, 1, 0.5))
	add_eye(head, Vector3(0.1, 0.05, 0.18), 0.065, 0.5, Vector3(0.25, 0.05, 1))
	add_eye(head, Vector3(-0.1, 0.05, 0.18), 0.065, 0.5, Vector3(-0.25, 0.05, 1))

	var hat: = L.mat(Color(1.0, 0.8, 0.1), {"gloss": 0.8})
	L.part(head, L.lathe([Vector2(0.25, 0.0), Vector2(0.22, 0.03), Vector2(0.21, 0.12), Vector2(0.12, 0.2), Vector2(0.0, 0.22)], 14), hat, Vector3(0, 0.1, 0), Vector3(-6, 0, 0))
	L.part(head, L.rbox(Vector3(0.3, 0.03, 0.16), 0.012), hat, Vector3(0, 0.11, 0.2), Vector3(-10, 0, 0))
	L.part(torso, L.sph(0.09, 8), fur, Vector3(-0.27, 0.05, 0.08), Vector3.ZERO, Vector3(0.8, 1.4, 0.8))

	arm = L.pivot(torso, Vector3(0.27, 0.12, 0.05))
	L.part(arm, L.sph(0.09, 8), fur, Vector3(0, -0.02, 0.06), Vector3.ZERO, Vector3(0.8, 0.8, 1.5))
	L.part(arm, L.cyl(0.022, 0.022, 0.42, 6), L.mat(Color(0.72, 0.5, 0.28)), Vector3(0, 0.16, 0.14))
	L.part(arm, L.rbox(Vector3(0.11, 0.11, 0.24), 0.025), L.mat(Color(0.5, 0.52, 0.58), {"gloss": 0.8}), Vector3(0, 0.37, 0.14))


func send_to(p: Vector3, look: Vector3) -> void :
	goal = p
	face_dir = look
	state = "go"


func send_home() -> void :
	if state == "idle" or state == "back":
		return
	goal = base
	state = "back"
	kick(-3.0)
	say(["Feito!", "Pronto!", "Obra entregue.", "Próximo!"][rng.randi() % 4], 1.2)


func tick(d: float) -> void :
	tail_v += ( - tail_a * 90.0 - tail_v * 6.0) * d
	tail_a += tail_v * d
	tail.rotation.x = 0.25 + tail_a
	match state:
		"idle":
			slap -= d
			if slap <= 0.0:
				slap = rng.randf_range(2.5, 5.0)
				tail_v -= 9.0
				kick(1.5)
			arm.rotation.x = lerp(arm.rotation.x, 0.0, d * 8.0)
			body.rotation.x = lerp(body.rotation.x, 0.0, d * 8.0)
			body.position.y = 0.1 + sin(t * 2.5) * 0.01
			_feet(0.0)
		"go", "back":
			var to: = goal - position
			to.y = 0
			if to.length() < 0.12:
				position = goal
				if state == "go":
					state = "work"
					swing = 0.0
				else:
					state = "idle"
					kick(2.5)
			else:
				face(to, d, 14.0)
				position += to.normalized() * min(SPEED * d, to.length())
				body.rotation.x = 0.3
				body.position.y = 0.1 + abs(sin(t * 16.0)) * 0.1
				_feet(sin(t * 16.0))
				arm.rotation.x = sin(t * 16.0) * 0.6
		"work":
			face(face_dir, d, 12.0)
			_feet(0.0)
			body.rotation.x = lerp(body.rotation.x, 0.12, d * 8.0)
			body.position.y = 0.1

			var prev: = swing
			swing = fmod(swing + d * 2.6, 1.0)
			var up: = smoothstep(0.0, 0.7, swing) if swing < 0.7 else 1.0 - smoothstep(0.7, 0.82, swing)
			arm.rotation.x = 1.5 - up * 2.4
			if prev < 0.82 and swing >= 0.82:
				kick(3.5)
				tail_v += 5.0
				if rng.randf() < 0.3:
					say(["TOC!", "PÁ!", "TUM!"][rng.randi() % 3], 0.5)


func _feet(s: float) -> void :
	feet[0].rotation.x = s * 0.7
	feet[1].rotation.x = - s * 0.7
