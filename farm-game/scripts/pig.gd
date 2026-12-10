extends "res://scripts/critter.gd"


var legs: Array = []
var tail: Node3D
var snout: Node3D
var state: = "wallow"
var timer: = 3.0
var y: = 0.0
var vy: = 0.0
var roll: = PI
var splash: CPUParticles3D


func build() -> void :
	bubble_h = 1.5
	var pink: = L.mat(Color(1.0, 0.66, 0.72), {"gloss": 0.25, "p": L.P_MOTTLE, "c2": Color(0.98, 0.58, 0.66), "s": 2.0})
	var dpink: = L.mat(Color(0.93, 0.45, 0.55), {"gloss": 0.3})
	var torso: = L.pivot(body, Vector3(0, 0.45, 0))
	L.part(torso, L.sph(0.45), pink, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.92, 1.25))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var leg: = L.pivot(torso, Vector3(sx * 0.24, -0.28, sz * 0.3))
			L.part(leg, L.cap(0.08, 0.3), pink, Vector3(0, -0.12, 0))
			L.part(leg, L.cyl(0.08, 0.085, 0.07, 10), dpink, Vector3(0, -0.27, 0))
			legs.append(leg)
	var head: = L.pivot(torso, Vector3(0, 0.1, 0.5))
	L.part(head, L.sph(0.3), pink)
	snout = L.pivot(head, Vector3(0, -0.04, 0.27))
	L.part(snout, L.cyl(0.12, 0.13, 0.12, 14), dpink, Vector3.ZERO, Vector3(90, 0, 0))
	for sx in [-1, 1]:
		L.part(snout, L.sph(0.03, 8), L.mat(Color(0.5, 0.2, 0.28)), Vector3(sx * 0.045, 0, 0.06), Vector3.ZERO, Vector3(1, 1.4, 0.4))
		L.part(head, L.cyl(0.0, 0.11, 0.2, 4), dpink, Vector3(sx * 0.2, 0.25, 0.02), Vector3(25, 0, - sx * 25))
	add_eye(head, Vector3(0.14, 0.1, 0.22), 0.075, 0.5, Vector3(0.4, 0.1, 1))
	add_eye(head, Vector3(-0.14, 0.1, 0.22), 0.075, 0.5, Vector3(-0.4, 0.1, 1))
	tail = L.pivot(torso, Vector3(0, 0.12, -0.55))
	L.part(tail, L.torus(0.05, 0.1), dpink, Vector3.ZERO, Vector3(0, 0, 90))

	splash = CPUParticles3D.new()
	splash.emitting = false
	splash.one_shot = true
	splash.amount = 28
	splash.lifetime = 0.9
	splash.explosiveness = 1.0
	splash.mesh = L.sph(0.09, 8)
	splash.material_override = L.mat(Color(0.36, 0.22, 0.13), {"gloss": 0.6})
	splash.direction = Vector3.UP
	splash.spread = 55.0
	splash.initial_velocity_min = 3.0
	splash.initial_velocity_max = 6.0
	splash.gravity = Vector3(0, -14, 0)
	splash.scale_amount_min = 0.5
	splash.scale_amount_max = 1.6
	add_child(splash)
	body.rotation.z = PI


func tick(d: float) -> void :
	timer -= d
	vy -= 24.0 * d
	y += vy * d
	if y <= 0.0:
		if vy < -3.0:
			kick( - vy * 1.1)
			splash.restart()
			say("SPLASH!", 0.9)
		y = 0.0
		vy = 0.0
	match state:
		"wallow":
			roll = lerp_angle(roll, PI * 0.72 + sin(t * 1.7) * 0.5, d * 5.0)
			for i in legs.size():
				legs[i].rotation.x = sin(t * 7.0 + i * 1.7) * 0.5
				legs[i].rotation.z = cos(t * 5.0 + i) * 0.25
			if timer <= 0.0:
				if rng.randf() < 0.6:
					state = "bomb";vy = 10.5;kick(-4.0);say("BOMBAAA!", 1.0)
				else:
					say(["oinc", "ahh, lama...", "ronc ronc"][rng.randi() % 3], 1.6);timer = rng.randf_range(2.5, 4.5)
		"bomb":
			roll += d * 13.0
			for l in legs:
				l.rotation.x = 0.9
			if y == 0.0 and vy == 0.0 and timer < -0.3:
				state = "wallow";timer = rng.randf_range(3.5, 6.0)
				roll = PI
	body.rotation.z = roll
	body.position.y = y + 0.5 + sin(t * 3.0) * 0.02
	tail.rotation.x = t * 9.0
	snout.scale = Vector3.ONE * (1.0 + sin(t * 11.0) * 0.07)


func poke() -> void :
	if state == "wallow":
		state = "bomb";vy = 10.5;timer = 0.0;kick(-4.0);say("OINC!", 0.8)
