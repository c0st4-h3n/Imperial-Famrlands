extends Node3D


const L = preload("res://scripts/lib.gd")

class Eye:
	var node: Node3D
	var pupil: Node3D
	var prev: Vector3
	var o: = Vector2.ZERO
	var v: = Vector2.ZERO
	var rest: = Vector2.ZERO
	var maxr: = 0.1
	var z: = 0.1

var body: Node3D
var squash: = 0.0
var squash_v: = 0.0
var eyes: Array = []
var t: = 0.0
var bubble: Label3D
var bubble_tw: Tween
var bubble_h: = 1.6
var bubble_scale: = 1.0
var home: = Vector3.ZERO
var home_r: = 2.0
var busy: = false
var rng: = RandomNumberGenerator.new()



var lite: = false
var ground_blob: MeshInstance3D
var lod_wake_ms: = 0
const LOD_PART_END: = 60.0
const LOD_ALL_END: = 90.0
static var _blob_mesh: PlaneMesh
static var _blob_mat: ShaderMaterial


func _ready() -> void :
	rng.randomize()
	t = rng.randf() * 10.0
	add_to_group("critters")
	body = L.pivot(self)
	build()
	if lite:
		_make_lite()


func build() -> void :
	pass


func _make_lite() -> void :
	var inv: = global_transform.affine_inverse()
	var parts: Array = []
	var vols: Array = []
	var big: = 0.0
	var foot: = AABB()
	for n: Node in find_children("*", "GeometryInstance3D", true, false):
		if n is Label3D or n is CPUParticles3D or n is GPUParticles3D:
			continue
		var gi: = n as GeometryInstance3D
		var ab: AABB = (inv * gi.global_transform) * gi.get_aabb()
		var v: = ab.size.x * ab.size.y * ab.size.z
		parts.append(gi)
		vols.append(v)
		big = maxf(big, v)
		foot = ab if foot.size == Vector3.ZERO else foot.merge(ab)
	var eye_nodes: = {}
	for e: Eye in eyes:
		eye_nodes[e.node] = true
	for i in parts.size():
		var gi: GeometryInstance3D = parts[i]
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var small: bool = vols[i] < big * 0.12 or eye_nodes.has(gi.get_parent())
		gi.visibility_range_end = LOD_PART_END if small else LOD_ALL_END
		gi.visibility_range_end_margin = L.LOD_FADE
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

	if has_own_shadow():
		return
	if _blob_mesh == null:
		_blob_mesh = PlaneMesh.new()
		_blob_mesh.size = Vector2(2, 2)
		var sh: = Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;\ninstance uniform vec3 hl_color : source_color = vec3(1.0, 0.82, 0.1);\ninstance uniform float hl = 0.0;\nvoid fragment() {\n\tfloat d = length(UV * 2.0 - 1.0);\n\tALBEDO = mix(vec3(0.1, 0.08, 0.16), hl_color, hl * 0.3);\n\tALPHA = 0.42 * (1.0 - smoothstep(0.35, 1.0, d));\n}"








		_blob_mat = ShaderMaterial.new()
		_blob_mat.shader = sh
	var blob: = MeshInstance3D.new()
	blob.name = "sombra"
	blob.mesh = _blob_mesh
	blob.material_override = _blob_mat
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blob.visibility_range_end = LOD_ALL_END
	blob.visibility_range_end_margin = L.LOD_FADE
	blob.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	var r: = clampf(maxf(foot.size.x, foot.size.z) * 0.5, 0.2, 1.6)
	var c: = foot.get_center()
	blob.position = Vector3(c.x, 0.04, c.z)
	blob.scale = Vector3(r, 1.0, r)
	add_child(blob)
	ground_blob = blob



func has_own_shadow() -> bool:
	return false



func set_awake(on: bool) -> void :
	if is_processing() != on:
		set_process(on)
		set_physics_process(on)


func tick(_d: float) -> void :
	pass


func _process(d: float) -> void :
	d = min(d, 0.05)
	t += d
	squash_v += ( - squash * 140.0 - squash_v * 7.5) * d
	squash += squash_v * d
	var s: float = clamp(squash, -0.5, 0.55)
	body.scale = Vector3(1.0 + s * 0.55, 1.0 - s, 1.0 + s * 0.55)
	tick(d)
	_update_eyes(d)


func kick(v: float) -> void :
	squash_v += v


func add_eye(parent: Node3D, pos: Vector3, r: float, pupil: = 0.5, look: = Vector3(0, 0, 1), rest: = Vector2.ZERO) -> Eye:
	var e: = Eye.new()
	e.node = L.pivot(parent, pos)
	e.node.basis = Basis.looking_at( - look.normalized(), Vector3.UP)
	L.part(e.node, L.sph(r, 16), L.mat(Color(1, 1, 1), {"gloss": 0.6, "rim": 0.1, "grad": 0.08}), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.75))
	e.z = r * 0.58
	e.maxr = r * (0.92 - pupil)
	e.rest = rest * e.maxr
	e.o = e.rest
	e.pupil = L.part(e.node, L.sph(r * pupil, 12), L.mat(Color(0.06, 0.05, 0.08), {"gloss": 1.0, "rim": 0.0}), Vector3(0, 0, e.z), Vector3.ZERO, Vector3(1, 1, 0.5))
	e.prev = Vector3.ZERO
	eyes.append(e)
	return e


func _update_eyes(d: float) -> void :
	for e: Eye in eyes:
		var gp: = e.node.global_position
		if e.prev == Vector3.ZERO:
			e.prev = gp
		var vel: = (gp - e.prev) / d
		e.prev = gp
		var gb: = e.node.global_transform.basis
		if gb.determinant() < 0.0001:
			continue
		var lv: = gb.orthonormalized().inverse() * vel
		var target: = e.rest + Vector2( - lv.x, - lv.y) * 0.03
		e.v += ((target - e.o) * 260.0 - e.v * 8.0) * d
		e.o += e.v * d
		if e.o.length() > e.maxr:
			e.o = e.o.normalized() * e.maxr
			e.v *= -0.4
		e.pupil.position = Vector3(e.o.x, e.o.y, e.z)


func say(txt: String, dur: = 2.2) -> void :
	if bubble == null:
		bubble = Label3D.new()
		bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bubble.font = L.font(800)
		bubble.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		bubble.font_size = 96
		bubble.line_spacing = -34.0
		bubble.outline_size = 34
		bubble.pixel_size = 0.0045 * bubble_scale
		bubble.modulate = Color(1, 0.98, 0.9)
		bubble.outline_modulate = Color(0.2, 0.1, 0.08)
		bubble.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
		bubble.render_priority = 5
		bubble.outline_render_priority = 4
		bubble.scale = Vector3.ONE * 0.01
		add_child(bubble)
	bubble.position = Vector3(0, bubble_h, 0)
	bubble.text = txt
	if bubble_tw:
		bubble_tw.kill()
	bubble_tw = create_tween()
	bubble_tw.tween_property(bubble, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	bubble_tw.tween_interval(dur)
	bubble_tw.tween_property(bubble, "scale", Vector3.ONE * 0.01, 0.15)


func face(dir: Vector3, d: float, speed: = 8.0) -> void :
	if dir.length() < 0.001:
		return
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), min(1.0, d * speed))



var nav: = Callable()


func random_home_point() -> Vector3:
	if nav.is_valid():
		return nav.call(self)
	var a: = rng.randf() * TAU
	var r: = sqrt(rng.randf()) * home_r
	return home + Vector3(cos(a) * r, 0, sin(a) * r)



func poke() -> void :
	kick(7.0)
