extends "res://scripts/critter.gd"


var cows: Array = []
var victim: Node3D
var state: = "away"
var timer: = 9.0
var beam: MeshInstance3D
var beam_mat: ShaderMaterial
var lights: Array = []
var saucer: Node3D
var vel: = Vector3.ZERO
const AWAY: = Vector3(38, 16, -34)
const HOVER: = 6.2


func build() -> void :
	remove_from_group("critters")
	bubble_h = 1.6
	position = AWAY
	saucer = L.pivot(body)
	var metal: = L.mat(Color(0.72, 0.74, 0.85), {"gloss": 1.0, "rim": 0.7, "p": L.P_STRIPES, "c2": Color(0.55, 0.57, 0.72), "s": 3.0})
	L.part(saucer, L.lathe([Vector2(0.0, -0.35), Vector2(0.7, -0.32), Vector2(1.75, -0.02), Vector2(1.8, 0.06), Vector2(0.95, 0.3), Vector2(0.0, 0.34)], 28), metal)
	L.part(saucer, L.sph(0.8, 20), L.mat(Color(0.5, 0.95, 1.0), {"gloss": 1.0, "emit": 0.35, "rim": 1.0}), Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1, 0.8, 1))
	for i in 8:
		var a: = TAU * i / 8.0
		lights.append(L.part(saucer, L.sph(0.11, 8), L.mat([Color(1, 0.9, 0.2), Color(1, 0.3, 0.6)][i % 2], {"emit": 2.5, "rim": 0.0}), Vector3(cos(a) * 1.4, 0.02, sin(a) * 1.4)))

	var alien: = L.pivot(saucer, Vector3(0, 0.95, 0))
	var green: = L.mat(Color(0.45, 0.9, 0.35), {"gloss": 0.5, "rim": 0.6})
	L.part(alien, L.sph(0.26, 14), green, Vector3.ZERO, Vector3.ZERO, Vector3(1.2, 1, 1))
	L.part(alien, L.cyl(0.015, 0.015, 0.25, 4), green, Vector3(0, 0.32, 0))
	L.part(alien, L.sph(0.05, 8), L.mat(Color(1, 0.3, 0.3), {"emit": 2.0}), Vector3(0, 0.46, 0))
	add_eye(alien, Vector3(0.12, 0.04, 0.2), 0.11, 0.4, Vector3(0.3, 0, 1))
	add_eye(alien, Vector3(-0.12, 0.04, 0.2), 0.11, 0.4, Vector3(-0.3, 0, 1))
	beam_mat = ShaderMaterial.new()
	beam_mat.shader = load("res://shaders/beam.gdshader")
	beam = L.part(self, L.cyl(0.6, 1.5, HOVER, 24), beam_mat, Vector3(0, - HOVER * 0.5 + 0.1, 0))
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.visible = false


func call_now() -> void :
	if state == "away":
		timer = 0.0


func tick(d: float) -> void :
	timer -= d
	saucer.rotation.y += d * 2.5
	body.rotation.z = sin(t * 2.3) * 0.12
	body.rotation.x = cos(t * 1.9) * 0.1
	body.position.y = sin(t * 3.1) * 0.15
	for i in lights.size():
		lights[i].scale = Vector3.ONE * (0.7 + 0.6 * max(0.0, sin(t * 8.0 + i * 0.8)))
	match state:
		"away":
			_fly_to(AWAY, d, 0.8)
			if timer <= 0.0 and cows.size() > 0:
				victim = cows[rng.randi() % cows.size()]
				state = "approach"
		"approach":
			var goal: Vector3 = victim.position + Vector3(0, HOVER, 0)
			_fly_to(goal, d, 0.9)
			if position.distance_to(goal) < 0.25 and victim.y == 0.0:
				state = "beam"
				victim.busy = true
				victim.y = 0.01
				beam.visible = true
				victim.say("MUU?!", 1.6)
				say("hehehe", 1.5)
		"beam":
			position = position.lerp(victim.position + Vector3(0, HOVER, 0), d * 4.0)
			victim.y += (0.5 + victim.y * 0.55) * d
			victim.body.position.y = victim.y
			victim.body.rotation.y += d * (2.0 + victim.y * 2.0)
			victim.body.rotation.x = sin(t * 5.0) * 0.4
			var k: float = clamp(1.0 - (victim.y - 3.6) / 1.4, 0.05, 1.0)
			victim.body.scale = Vector3.ONE * k
			beam_mat.set_shader_parameter("power", 1.0 + sin(t * 20.0) * 0.2)
			if victim.y > 5.0:
				victim.visible = false
				beam.visible = false
				state = "leave"
				timer = 5.0
				kick(6.0)
				say("SLURP!", 1.0)
		"leave":
			if timer < 4.3:
				_fly_to(AWAY, d, 1.2)
			if timer <= 0.0:

				victim.position = victim.random_home_point()
				victim.y = 16.0
				victim.vy = -2.0
				victim.body.rotation = Vector3.ZERO
				victim.body.scale = Vector3.ONE
				victim.visible = true
				victim.busy = false
				victim.flipping = true
				victim.state = "idle"
				victim.timer = 2.5
				victim.say("MUUUUUUU!", 2.0)
				say("defeito de fábrica", 2.0)
				state = "away"
				timer = rng.randf_range(12.0, 18.0)


func _fly_to(goal: Vector3, d: float, k: float) -> void :
	var acc: = (goal - position) * 6.0 * k - vel * 4.0
	vel += acc * d
	position += vel * d
	body.rotation.z += clamp( - vel.x * 0.03, -0.5, 0.5)
