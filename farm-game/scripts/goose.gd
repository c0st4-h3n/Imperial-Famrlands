extends "res://scripts/critter.gd"


var idx: = 0
var count: = 1
var clumsy: = false
var leader: = false
var center: = Vector3.ZERO
var radius: = 3.4
var ang: = 0.0
var neck: Node3D
var neck2: Node3D
var head: Node3D
var leg_l: Node3D
var leg_r: Node3D
var wing_l: Node3D
var wing_r: Node3D
var lag: = 0.0
var fall: = 0.0
var state: = "march"
var timer: = 0.0
var lift: = 0.0
var nv: = 0.0
var na: = 0.0
const SPEED: = 0.42


func build() -> void :
	bubble_h = 1.9
	var white: = L.mat(Color(0.97, 0.97, 0.99), {"p": L.P_MOTTLE, "c2": Color(0.86, 0.88, 0.93), "s": 3.0})
	var orange: = L.mat(Color(1.0, 0.55, 0.08), {"gloss": 0.4})
	var metal: = L.mat(Color(0.6, 0.63, 0.7), {"gloss": 1.0, "rim": 0.6})
	leg_l = L.pivot(self, Vector3(0.12, 0.36, 0))
	leg_r = L.pivot(self, Vector3(-0.12, 0.36, 0))
	for leg in [leg_l, leg_r]:
		L.part(leg, L.cyl(0.03, 0.03, 0.34, 8), orange, Vector3(0, -0.17, 0))
		L.part(leg, L.rbox(Vector3(0.16, 0.04, 0.24), 0.02), orange, Vector3(0, -0.33, 0.06))
	body.position = Vector3(0, 0.3, 0)
	var torso: = L.pivot(body, Vector3(0, 0.32, 0))
	L.part(torso, L.sph(0.34), white, Vector3(0, 0, -0.05), Vector3(-12, 0, 0), Vector3(0.9, 0.85, 1.35))
	L.part(torso, L.cyl(0.0, 0.15, 0.3, 8), white, Vector3(0, 0.12, -0.52), Vector3(-60, 0, 0))
	wing_l = L.pivot(torso, Vector3(0.28, 0.08, -0.05))
	wing_r = L.pivot(torso, Vector3(-0.28, 0.08, -0.05))
	L.part(wing_l, L.sph(0.2, 12), white, Vector3(0.02, -0.06, -0.08), Vector3.ZERO, Vector3(0.25, 0.8, 1.5))
	L.part(wing_r, L.sph(0.2, 12), white, Vector3(-0.02, -0.06, -0.08), Vector3.ZERO, Vector3(0.25, 0.8, 1.5))

	neck = L.pivot(torso, Vector3(0, 0.12, 0.3))
	L.part(neck, L.cap(0.09, 0.45), white, Vector3(0, 0.18, 0))
	neck2 = L.pivot(neck, Vector3(0, 0.36, 0))
	L.part(neck2, L.cap(0.08, 0.42), white, Vector3(0, 0.16, 0))
	head = L.pivot(neck2, Vector3(0, 0.36, 0.02))
	L.part(head, L.sph(0.14), white, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1.15))
	L.part(head, L.rbox(Vector3(0.13, 0.08, 0.26), 0.035), orange, Vector3(0, -0.03, 0.2))
	add_eye(head, Vector3(0.1, 0.05, 0.05), 0.06, 0.5, Vector3(1, 0.15, 0.5))
	add_eye(head, Vector3(-0.1, 0.05, 0.05), 0.06, 0.5, Vector3(-1, 0.15, 0.5))

	var pot: = L.pivot(head, Vector3(0, 0.1, -0.01), Vector3(-8, 0, 6))
	L.part(pot, L.lathe([Vector2(0.17, 0.0), Vector2(0.17, 0.1), Vector2(0.14, 0.15), Vector2(0.0, 0.16)], 16), metal)
	L.part(pot, L.cyl(0.02, 0.02, 0.2, 6), L.mat(Color(0.2, 0.2, 0.22)), Vector3(0, 0.06, -0.26), Vector3(90, 0, 0))
	if leader:

		var pole: = L.pivot(wing_r, Vector3(-0.08, 0, 0.1))
		L.part(pole, L.cyl(0.02, 0.02, 1.9, 6), L.mat(Color(0.5, 0.33, 0.18)), Vector3(0, 0.7, 0))
		L.part(pole, L.cloth(0.6, 0.4), L.mat(Color(0.9, 0.15, 0.2), {"flag": 0.25, "foff": 0.3, "p": L.P_STRIPES, "c2": Color(1, 0.85, 0.2), "s": 2.5}), Vector3(0.3, 1.42, 0))
	else:

		var spoon: = L.pivot(wing_r, Vector3(-0.08, -0.05, 0.1), Vector3(15, 0, 0))
		var wood: = L.mat(Color(0.72, 0.5, 0.28))
		L.part(spoon, L.cyl(0.02, 0.02, 0.9, 6), wood, Vector3(0, 0.3, 0))
		L.part(spoon, L.sph(0.08, 10), wood, Vector3(0, 0.8, 0), Vector3.ZERO, Vector3(1, 1.4, 0.4))
	ang = - TAU * idx / 14.0
	if clumsy:
		scale = Vector3.ONE * 0.72
		timer = 4.0
	_place()


func _place() -> void :
	var a: = ang - lag
	position = center + Vector3(cos(a) * radius, lift, sin(a) * radius)
	rotation.y = atan2( - sin(a), cos(a))


func tick(d: float) -> void :
	ang += SPEED * d
	var step: = sin(t * 9.0)
	var prev_na: = na
	nv += ( - na * 60.0 - nv * 4.0) * d
	na += nv * d
	match state:
		"march":

			leg_l.rotation.x = - max(step, 0.0) * 1.5
			leg_r.rotation.x = - max( - step, 0.0) * 1.5
			body.position.y = 0.3 + abs(step) * 0.05
			body.rotation.z = step * 0.1
			neck.rotation.x = 0.1 + na - abs(step) * 0.15
			neck2.rotation.x = -0.05 + na * 1.6 + abs(step) * 0.25
			head.rotation.x = - na * 2.0
			if clumsy:
				timer -= d
				lag = min(lag + d * 0.12, 0.6)
				if timer <= 0.0:
					state = "trip";timer = 1.6;say("quack?!", 1.0);kick(5.0)
			elif rng.randf() < d * 0.07:
				say("HONK!", 0.9);nv += 6.0;kick(3.0)
		"trip":
			timer -= d
			lag += SPEED * d
			fall = move_toward(fall, 1.0, d * 6.0)
			leg_l.rotation.x = sin(t * 30.0) * 0.8
			leg_r.rotation.x = - sin(t * 30.0) * 0.8
			if timer <= 0.0:
				state = "sprint";kick(-4.0)
		"sprint":
			fall = move_toward(fall, 0.0, d * 5.0)
			lag = move_toward(lag, 0.0, d * 0.9)
			var fs: = sin(t * 30.0)
			leg_l.rotation.x = fs * 1.2
			leg_r.rotation.x = - fs * 1.2
			wing_l.rotation.z = abs(fs) * 1.3
			wing_r.rotation.z = - abs(fs) * 1.3
			neck.rotation.x = 0.7
			neck2.rotation.x = -0.3
			body.position.y = 0.3 + abs(fs) * 0.08
			if lag <= 0.0:
				state = "march";timer = rng.randf_range(5.0, 8.0)
				wing_l.rotation.z = 0.0;wing_r.rotation.z = 0.0
				nv += 8.0
	body.rotation.x = fall * 1.45
	body.position.y -= fall * 0.12
	_place()
	if abs(prev_na) < 0.001 and rng.randf() < d * 0.3:
		nv += rng.randf_range(-2.0, 2.0)


func poke() -> void :
	super.poke()
	nv += 10.0
	say("HONK!!", 0.9)
