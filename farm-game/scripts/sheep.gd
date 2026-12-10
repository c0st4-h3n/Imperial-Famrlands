extends "res://scripts/critter.gd"


var roll: Node3D
var state: = "idle"
var timer: = 1.0
var target: = Vector3.ZERO
var ang: = 0.0
var ang_v: = 0.0
var head: Node3D
const R: = 0.5


func build() -> void :
	bubble_h = 1.5
	var wool: = L.mat(Color(0.99, 0.97, 0.93), {"p": L.P_MOTTLE, "c2": Color(0.88, 0.86, 0.85), "s": 4.0, "rim": 0.5})
	var dark: = L.mat(Color(0.2, 0.17, 0.2))
	body.position = Vector3(0, R + 0.12, 0)
	roll = L.pivot(body)
	L.part(roll, L.sph(R * 0.86), wool)
	var r2: = RandomNumberGenerator.new()
	r2.seed = 7
	for i in 26:
		var dir: = Vector3(r2.randfn(), r2.randfn(), r2.randfn()).normalized()
		L.part(roll, L.sph(r2.randf_range(0.16, 0.24), 12), wool, dir * R * 0.78)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			L.part(roll, L.cap(0.05, 0.36), dark, Vector3(sx * 0.2, - R - 0.02, sz * 0.2))
	head = L.pivot(roll, Vector3(0, 0.12, R * 0.95))
	L.part(head, L.sph(0.2), dark, Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 1.05, 1.0))
	L.part(head, L.sph(0.08, 8), dark, Vector3(0.2, 0.02, -0.05), Vector3(0, 0, -20), Vector3(1.5, 0.4, 0.8))
	L.part(head, L.sph(0.08, 8), dark, Vector3(-0.2, 0.02, -0.05), Vector3(0, 0, 20), Vector3(1.5, 0.4, 0.8))
	L.part(head, L.sph(0.12, 10), wool, Vector3(0, 0.18, -0.04))
	add_eye(head, Vector3(0.09, 0.05, 0.15), 0.07, 0.45, Vector3(0.3, 0, 1))
	add_eye(head, Vector3(-0.09, 0.05, 0.15), 0.07, 0.45, Vector3(-0.3, 0, 1))
	timer = rng.randf_range(0.5, 4.0)


func tick(d: float) -> void :
	timer -= d
	match state:
		"idle":

			var rest: float = round(ang / TAU) * TAU
			ang_v += ((rest - ang) * 30.0 - ang_v * 3.0) * d
			ang += ang_v * d
			if timer <= 0.0:
				if rng.randf() < 0.75:
					state = "roll";target = random_home_point()
				else:
					say(["béé", "BÉÉÉ", "méé?"][rng.randi() % 3], 1.4);timer = 2.0;kick(3.0)
		"roll":
			var to: = target - position
			to.y = 0
			var dist: = to.length()
			if dist < 0.2:
				state = "idle";timer = rng.randf_range(1.5, 4.0);kick(2.0)
			else:
				face(to, d, 5.0)
				var sp: float = min(3.2, 1.0 + dist * 1.5)
				ang_v = lerp(ang_v, sp / R, d * 4.0)
				ang += ang_v * d
				position += Vector3(sin(rotation.y), 0, cos(rotation.y)) * ang_v * R * d
	roll.rotation.x = ang
	body.position.y = R + 0.12 + abs(sin(ang)) * 0.06


func poke() -> void :
	super.poke()
	ang_v += 25.0
	say("BÉÉ!", 1.0)
