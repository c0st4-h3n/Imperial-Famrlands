extends "res://scripts/critter.gd"


var arm_l: Node3D
var arm_r: Node3D
var top: Node3D
var crow: Node3D
var timer: = 3.0
var flail: = 0.0
const ADVICE: = ["Conselho: invada\na fazenda vizinha.", "Sugiro taxar\nas minhocas.", "Os corvos são\nnossos aliados.", "Pesquise a RODA\n(de queijo).", "Diplomacia?\nJogue abóboras.", "Construa mais\nespantalhos."]


func build() -> void :
	bubble_h = 3.1
	var wood: = L.mat(Color(0.55, 0.38, 0.22), {"p": L.P_PLANKS, "s": 4.0})
	var sack: = L.mat(Color(0.87, 0.74, 0.5), {"p": L.P_STRAW, "c2": Color(0.7, 0.56, 0.36), "s": 1.5})
	var straw: = L.mat(Color(1.0, 0.85, 0.3), {"p": L.P_STRAW, "c2": Color(0.85, 0.62, 0.15)})
	var shirt: = L.mat(Color(0.25, 0.5, 0.85), {"p": L.P_STRIPES, "c2": Color(0.9, 0.25, 0.25), "s": 2.5})
	L.part(self, L.cyl(0.05, 0.06, 1.2, 8), wood, Vector3(0, 0.6, 0))
	body.position = Vector3(0, 1.0, 0)
	top = L.pivot(body)
	L.part(top, L.rbox(Vector3(0.6, 0.75, 0.36), 0.14), shirt, Vector3(0, 0.45, 0))
	L.part(top, L.cyl(0.32, 0.38, 0.12, 10), straw, Vector3(0, 0.08, 0))
	arm_l = L.pivot(top, Vector3(0.28, 0.7, 0))
	arm_r = L.pivot(top, Vector3(-0.28, 0.7, 0))
	for arm in [arm_l, arm_r]:
		var sx: = 1.0 if arm == arm_l else -1.0
		L.part(arm, L.cap(0.09, 0.75), shirt, Vector3(sx * 0.35, 0, 0), Vector3(0, 0, 90))
		L.part(arm, L.cyl(0.02, 0.13, 0.25, 8), straw, Vector3(sx * 0.82, 0, 0), Vector3(0, 0, sx * 90))
	var head: = L.pivot(top, Vector3(0, 1.08, 0))
	L.part(head, L.sph(0.3), sack, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.05, 0.95))
	L.part(head, L.lathe([Vector2(0.62, 0.0), Vector2(0.6, 0.04), Vector2(0.3, 0.07), Vector2(0.24, 0.42), Vector2(0.0, 0.46)], 16), straw, Vector3(0, 0.16, 0), Vector3(-6, 0, 8))
	add_eye(head, Vector3(0.11, 0.05, 0.25), 0.085, 0.45, Vector3(0.2, 0, 1), Vector2(0.4, 0.3))
	add_eye(head, Vector3(-0.11, 0.07, 0.25), 0.065, 0.5, Vector3(-0.2, 0, 1), Vector2(-0.3, -0.4))
	L.part(head, L.cyl(0.0, 0.05, 0.25, 6), L.mat(Color(1.0, 0.5, 0.1)), Vector3(0, -0.03, 0.36), Vector3(90, 0, 0))
	var dark: = L.mat(Color(0.2, 0.12, 0.1))
	for i in 5:
		var x: = (i - 2) * 0.06
		L.part(head, L.rbox(Vector3(0.015, 0.06, 0.02), 0.005), dark, Vector3(x, -0.15 + abs(i - 2) * 0.018, 0.27))
	L.part(head, L.rbox(Vector3(0.3, 0.015, 0.02), 0.005), dark, Vector3(0, -0.14, 0.27))

	crow = L.pivot(arm_r, Vector3(-0.6, 0.12, 0))
	var black: = L.mat(Color(0.12, 0.12, 0.17), {"gloss": 0.5, "rim": 0.6})
	L.part(crow, L.sph(0.13, 12), black, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(1, 1, 1.3))
	L.part(crow, L.sph(0.09, 10), black, Vector3(0, 0.22, 0.08))
	L.part(crow, L.cyl(0.0, 0.035, 0.12, 6), L.mat(Color(1.0, 0.7, 0.1)), Vector3(0, 0.21, 0.2), Vector3(90, 0, 0))
	L.part(crow, L.cyl(0.0, 0.07, 0.2, 4), black, Vector3(0, 0.08, -0.2), Vector3(-100, 0, 0))
	add_eye(crow, Vector3(0.06, 0.25, 0.12), 0.04, 0.5, Vector3(0.7, 0, 1))
	add_eye(crow, Vector3(-0.06, 0.25, 0.12), 0.04, 0.5, Vector3(-0.7, 0, 1))


func tick(d: float) -> void :
	timer -= d
	flail = move_toward(flail, 0.0, d * 0.5)
	if timer <= 0.0:
		timer = rng.randf_range(5.0, 8.0)
		say(ADVICE[rng.randi() % ADVICE.size()], 2.8)
		flail = 1.5
		kick(4.0)
	var f: float = min(flail, 1.0)
	top.rotation.z = sin(t * 2.0) * 0.08 + sin(t * 9.0) * 0.3 * f
	top.rotation.x = sin(t * 1.3) * 0.05 + cos(t * 7.0) * 0.2 * f
	arm_l.rotation.z = sin(t * 2.4) * 0.1 + sin(t * 13.0) * 0.9 * f
	arm_r.rotation.z = - sin(t * 2.1) * 0.1 + sin(t * 11.0 + 1.0) * 0.9 * f
	crow.rotation.z = - arm_r.rotation.z - top.rotation.z
	crow.position.y = 0.12 + abs(sin(t * 11.0)) * 0.12 * f
	crow.rotation.y = sin(floor(t * 1.2) * 3.1) * 0.8


func poke() -> void :
	timer = 0.0
