extends Node3D


@export var mode: = "spin"
@export var speed: = 1.0
@export var amp: = 0.1
@export var phase: = 0.0
var t: = 0.0
var base_pos: = Vector3.ZERO
var base_scale: = Vector3.ONE

func _ready() -> void :
	base_pos = position
	base_scale = scale

	add_to_group("anim")

func _process(d: float) -> void :
	t += d
	var s: = sin(t * speed + phase)
	match mode:
		"spin":
			rotation.z = t * speed + sin(t * speed * 4.0) * amp
		"spin_y":
			rotation.y = sin(t * speed) * 2.5 + sin(t * speed * 3.3) * 0.6
		"dance":
			rotation.z = s * amp
			rotation.x = sin(t * speed * 2.0 + phase) * amp * 0.5
			scale.y = base_scale.y * (1.0 + abs(s) * 0.08)
		"sway":
			rotation.z = s * amp
			rotation.x = cos(t * speed * 0.7 + phase) * amp
		"breathe":
			var k: = 1.0 + s * amp
			scale = Vector3(base_scale.x * (2.0 - k), base_scale.y * k, base_scale.z * (2.0 - k))
		"bob":
			position.y = base_pos.y + s * amp
		"drift":
			position.x = base_pos.x + sin(t * speed * 0.2 + phase) * 4.0
			position.y = base_pos.y + s * amp
