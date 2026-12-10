extends Node


signal done

const Models = preload("res://scripts/game/models.gd")
const D = preload("res://scripts/game/data.gd")
const Beast = preload("res://scripts/game/beast.gd")
const CRITTERS: = {"galinha": "res://scripts/chicken.gd", "vaca": "res://scripts/cow.gd", "espantalho": "res://scripts/scarecrow.gd"}

var textures: = {}
var ready_all: = false


func build() -> void :
	if DisplayServer.get_name() == "headless" or OS.get_environment("FARM_NOICONS") != "":
		ready_all = true
		done.emit()
		return
	var vp: = SubViewport.new()
	vp.size = Vector2i(176, 176)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env: = Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.72, 0.95)
	env.ambient_light_energy = 0.9
	var we: = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun: = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.light_energy = 1.3
	vp.add_child(sun)
	var cam: = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var kinds: Array = D.BUILD_ORDER + D.DECOR_ORDER + CRITTERS.keys()
	for c: String in D.CROP_ORDER:
		kinds.append("crop_" + c)

	var looks: = {}
	for k: String in D.ANIMALS:
		if D.ANIMALS[k].has("look"):
			looks[k] = D.ANIMALS[k]["look"]
	for k: String in D.HELPERS:
		looks[k] = D.HELPERS[k]["look"]
	kinds.append_array(looks.keys())

	for r: String in D.RES:
		kinds.append("res_" + r)
	for kind: String in kinds:
		var m: Node3D
		if kind.begins_with("res_"):
			m = Models.product(kind.substr(4))
			m.rotation.y = 0.5
		elif looks.has(kind):
			m = Beast.new()
			m.look = looks[kind]
			m.rotation.y = 0.6
		elif kind.begins_with("crop_"):
			m = Models.plant(kind.substr(5), 2, 0)
		elif CRITTERS.has(kind):
			m = load(CRITTERS[kind]).new()
			m.rotation.y = 0.6
		else:
			m = Models.make(kind)
		vp.add_child(m)
		await get_tree().process_frame
		var box: = _aabb(m)
		var c: = box.get_center()
		cam.size = max(box.size.y, max(box.size.x, box.size.z) * 1.25) * 1.12 + (0.04 if kind.begins_with("res_") else 0.2)
		cam.position = c + Vector3(1.0, 0.75, 1.0).normalized() * 30.0
		cam.look_at(c, Vector3.UP)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		textures[kind] = ImageTexture.create_from_image(vp.get_texture().get_image())
		vp.remove_child(m)
		m.queue_free()
	vp.queue_free()
	ready_all = true
	done.emit()


func _aabb(n: Node3D) -> AABB:
	var out: = AABB()
	var first: = true
	for mi: Node in n.find_children("*", "MeshInstance3D", true, false):
		var m: = mi as MeshInstance3D
		if m.mesh == null:
			continue
		var b: = m.global_transform * m.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out
