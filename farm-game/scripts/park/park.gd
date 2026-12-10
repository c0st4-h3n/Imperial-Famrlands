extends Node3D










signal progress(p: float)
signal built()

const State = preload("res://scripts/game/state.gd")
const D = preload("res://scripts/game/data.gd")
const L = preload("res://scripts/lib.gd")
const Ui = preload("res://scripts/game/ui.gd")
const MGR = preload("res://scripts/minigames/registry.gd")
const Beast = preload("res://scripts/game/beast.gd")
const Flow = preload("res://scripts/park/flow.gd")
const Run = preload("res://scripts/park/mg_runner.gd")
const Props = preload("res://scripts/park/park_props.gd")


const ACCENT: = {
	"cercadinho": Color(0.45, 0.72, 0.3), "combo": Color(0.95, 0.55, 0.2), "carrocas": Color(0.7, 0.45, 0.25), 
	"dado": Color(0.85, 0.3, 0.3), "bando": Color(0.55, 0.4, 0.8), "catapulta": Color(0.95, 0.78, 0.25), 
	"sobrevivente": Color(0.4, 0.55, 0.3), "cozinha": Color(0.9, 0.4, 0.45), "resgate": Color(0.35, 0.6, 0.85), 
	"pesca": Color(0.25, 0.65, 0.8), "expedicao": Color(0.6, 0.35, 0.25), 
}
const ORDER: = ["pesca", "cercadinho", "combo", "carrocas", "dado", "bando", "catapulta", "sobrevivente", "cozinha", "resgate", "expedicao"]
const RING: = 11.0
const VIEW: = Vector2i(1280, 720)

var st: RefCounted
var save_path: = "user://fazenda.json"
var test: = false
var clock_t: = 0.0
var sb_base: = -1.0
var sb_real0: = 0.0
var is_built: = false

var world: Node3D
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var wheel: Node3D
var gondolas: Array = []
var marker: Node3D
var animals: Array = []
var stalls: = {}


var yaw: = 0.0
var pitch: = 0.66
var dist: = 48.0
var target: = Vector3(0, 2.0, -6.5)
var goal_yaw: = 0.0
var goal_pitch: = 0.66
var goal_dist: = 46.0
var goal_target: = Vector3(0, 2.0, -6.5)
const DIST_MIN: = 14.0
const DIST_MAX: = 56.0
const PITCH_MIN: = 0.42
const PITCH_MAX: = 1.12
const TAP_SLOP: = 14.0

var touches: = {}
var blocked: = {}
var press_pos: = Vector2.ZERO
var moved: = false
var pinch_d: = 0.0


var ui: CanvasLayer
var root: Control
var energy_lbl: Label
var back_btn: Button
var card: PanelContainer
var card_name: Label
var card_genre: Label
var card_feat: Label
var card_desc: Label
var card_info: Label
var card_stars: Label
var card_tickets: Label
var card_best: Label
var play_btn: Button
var shop_btn: Button
var preview_vp: SubViewport
var preview_mg: Control = null
var result_panel: PanelContainer
var toast_lbl: Label
var hint_lbl: Label
var toast_tw: Tween
var mg_layer: CanvasLayer
var mg_node: Control = null
var mg_id: = ""
var sel: = ""
var gen: = 0
var tick_t: = 0.0
var ui_t: = 0.0



func _ready() -> void :
	name = "Park"
	var c: = Flow.take("park")
	if not c.is_empty():
		st = c["st"]
		clock_t = float(c.get("clock", 0.0))
		save_path = str(c.get("save", save_path))
		test = bool(c.get("test", false))
	else:

		test = OS.get_environment("FARM_TEST") != ""
		clock_t = 1000000.0
		if test:
			save_path = OS.get_environment("FARM_SAVE")
		st = _load_state()
	st.events.clear()
	_build.call_deferred()


func _load_state() -> RefCounted:
	if save_path != "" and FileAccess.file_exists(save_path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
		if typeof(parsed) == TYPE_DICTIONARY:
			var s: = State.new()
			if s.from_dict(parsed) and not s.centre().is_empty():
				return s
	var fresh: = State.new()
	fresh.new_game(clock())
	fresh.tutorial = 99
	return fresh


func clock() -> float:
	if test:
		return clock_t
	var real: = Time.get_unix_time_from_system()
	if st == null or not st.sandbox:
		return real
	if sb_base < 0.0:
		sb_base = max(real, st.now)
		sb_real0 = real
	return sb_base + (real - sb_real0) * 10.0


func save_now() -> void :
	if save_path == "" or st == null:
		return
	var f: = FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(st.to_dict()))
	f.close()
	DirAccess.rename_absolute(save_path + ".tmp", save_path)


func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_built:
			save_now()



func _build() -> void :
	world = Node3D.new()
	world.name = "world"
	add_child(world)
	_setup_env()
	progress.emit(0.1)
	await get_tree().process_frame
	var casters: = Node3D.new()
	casters.name = "fixo"
	world.add_child(casters)
	var flat: = Node3D.new()
	flat.name = "fixo_sem_sombra"
	world.add_child(flat)
	Props.ground(casters, flat)
	progress.emit(0.2)
	await get_tree().process_frame
	for i in ORDER.size():
		var id: String = ORDER[i]
		var a: = deg_to_rad(-150.0 + i * 30.0)
		var pos: = Vector3(sin(a) * RING, 0, - cos(a) * RING)
		var front: = - Vector3(pos.x, 0, pos.z).normalized()
		var s: = Props.stall(casters, flat, id, ACCENT[id], MGR.info(id)["name"])
		s.position = pos
		s.rotation.y = atan2(front.x, front.z)
		stalls[id] = {"pos": pos, "front": front, "yaw": atan2(front.x, front.z), "node": s}
		if i % 3 == 2:
			progress.emit(0.2 + 0.5 * float(i) / ORDER.size())
			await get_tree().process_frame
	Props.plaza(casters, flat, stalls)
	progress.emit(0.75)
	await get_tree().process_frame
	L.bake(casters)
	Props.shadow_proxy(casters)
	L.bake(flat)
	for n: Node in flat.get_children():
		if n is GeometryInstance3D:
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	progress.emit(0.85)
	await get_tree().process_frame
	var w: = Props.ferris_wheel(world)
	wheel = w["wheel"]
	gondolas = w["gondolas"]
	marker = Props.marker(world)
	marker.visible = false
	_spawn_animals()
	progress.emit(0.95)
	await get_tree().process_frame
	_build_ui()
	_update_cam(0.0)
	is_built = true
	progress.emit(1.0)
	built.emit()


func _setup_env() -> void :
	var sky_mat: = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.3, 0.55, 0.98)
	sky_mat.sky_horizon_color = Color(0.98, 0.85, 0.75)
	sky_mat.ground_horizon_color = Color(0.98, 0.85, 0.75)
	sky_mat.ground_bottom_color = Color(0.5, 0.7, 0.95)
	sky_mat.sky_curve = 0.12
	var sky: = Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.66, 0.95)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.05
	var we: = WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 28, 0)
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_bias = 0.05
	world.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 30.0
	cam.near = 1.0
	cam.far = 220.0
	world.add_child(cam)


func _spawn_animals() -> void :
	var kinds: = [["porco", D.ANIMALS], ["ovelha", D.ANIMALS], ["coelho", D.ANIMALS]]
	var spots: = [Vector3(-3.5, 0, 1.5), Vector3(3.2, 0, 0.5), Vector3(-1.0, 0, -3.5), Vector3(2.0, 0, 3.5)]
	for i in kinds.size():
		var table: Dictionary = kinds[i][1]
		var k: String = kinds[i][0]
		if not table.has(k) or not table[k].has("look"):
			continue
		var b: Node3D = Beast.new()
		b.look = table[k]["look"]
		b.home = spots[i]
		b.home_r = 3.0
		b.position = spots[i]
		b.rotation.y = randf() * TAU
		b.scale = Vector3.ONE * 1.15
		b.bubble_scale = 1.6
		b.name = "bicho_" + k
		world.add_child(b)
		animals.append(b)



func cam_dir() -> Vector3:
	return Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))


func _update_cam(d: float) -> void :
	var k: = 1.0 if d <= 0.0 else minf(1.0, d * 6.0)
	yaw = lerp_angle(yaw, goal_yaw, k)
	pitch = lerp(pitch, goal_pitch, k)
	dist = lerp(dist, goal_dist, k)
	target = target.lerp(goal_target, k)
	cam.position = target + cam_dir() * dist
	cam.look_at(target, Vector3.UP)


func screen_of(p: Vector3) -> Vector2:
	return cam.unproject_position(p)


func stall_screen(id: String) -> Vector2:
	return screen_of(stalls[id]["pos"] + Vector3(0, 1.6, 0))


func _plane_at(pos: Vector2, h: float) -> Vector3:
	var o: = cam.project_ray_origin(pos)
	var dir: = cam.project_ray_normal(pos)
	if absf(dir.y) < 0.0001:
		return Vector3.INF
	return o + dir * ((h - o.y) / dir.y)



func stall_at(pos: Vector2) -> String:
	var best: = ""
	var bd: = 2.4
	for h: float in [1.0, 3.2]:
		var p: = _plane_at(pos, h)
		if p == Vector3.INF:
			continue
		for id: String in stalls:
			var sp: Vector3 = stalls[id]["pos"]
			var dd: = Vector2(p.x - sp.x, p.z - sp.z).length()
			if dd < bd:
				bd = dd
				best = id
	return best


func focus(id: String) -> void :
	var s: Dictionary = stalls[id]
	var front: Vector3 = s["front"]
	goal_yaw = atan2(front.x, front.z)
	goal_pitch = 0.68
	goal_dist = 16.0
	var right: = Vector3(cos(goal_yaw), 0, - sin(goal_yaw))

	goal_target = s["pos"] + front * 0.8 + Vector3(0, 2.7, 0) + right * 3.2


func overview() -> void :
	goal_pitch = 0.66
	goal_dist = 46.0
	goal_target = Vector3(0, 2.0, -6.5)



func _hit(c: Control, pos: Vector2) -> bool:
	if not c.visible:
		return false
	if c.mouse_filter == Control.MOUSE_FILTER_STOP and c.get_global_rect().has_point(pos):
		return true
	for ch in c.get_children():
		if ch is Control and _hit(ch, pos):
			return true
	return false


func _unhandled_input(ev: InputEvent) -> void :
	if not is_built or mg_node != null or mg_shell != null or Flow.busy:
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if _hit(root, ev.position):
				blocked[ev.index] = true
				return
			touches[ev.index] = ev.position
			if touches.size() == 1:
				press_pos = ev.position
				moved = false
			else:
				moved = true
				pinch_d = _pinch()
		else:
			if blocked.has(ev.index):
				blocked.erase(ev.index)
				return
			if not touches.has(ev.index):
				return
			touches.erase(ev.index)
			if touches.is_empty() and not moved:
				tap(ev.position)
	elif ev is InputEventScreenDrag and touches.has(ev.index):
		var prev: Vector2 = touches[ev.index]
		touches[ev.index] = ev.position
		if touches.size() == 1:
			if not moved and ev.position.distance_to(press_pos) > TAP_SLOP:
				moved = true
			if moved:
				var dlt: Vector2 = ev.position - prev
				goal_yaw = wrapf(goal_yaw - dlt.x * 0.006, - PI, PI)
				goal_pitch = clampf(goal_pitch + dlt.y * 0.004, PITCH_MIN, PITCH_MAX)
				yaw = goal_yaw
				pitch = goal_pitch
		elif touches.size() == 2:
			var nd: = _pinch()
			if pinch_d > 1.0 and nd > 1.0:
				goal_dist = clampf(goal_dist * pinch_d / nd, DIST_MIN, DIST_MAX)
				dist = goal_dist
			pinch_d = nd
	elif ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			goal_dist = clampf(goal_dist * 0.9, DIST_MIN, DIST_MAX)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			goal_dist = clampf(goal_dist * 1.1, DIST_MIN, DIST_MAX)
	elif ev is InputEventMagnifyGesture:
		goal_dist = clampf(goal_dist / ev.factor, DIST_MIN, DIST_MAX)


func _pinch() -> float:
	var ps: = touches.values()
	return (ps[0] as Vector2).distance_to(ps[1]) if ps.size() >= 2 else 0.0


func tap(pos: Vector2) -> void :
	var id: = stall_at(pos)
	if id != "":
		open_card(id)
		return

	for b: Node3D in animals:
		var p: = _plane_at(pos, 0.6)
		if p != Vector3.INF and Vector2(p.x - b.position.x, p.z - b.position.z).length() < 1.3:
			b.poke()
			var says: Array = b.look.get("says", ["!"])
			b.say(str(says[randi() % says.size()]))
			return
	if card.visible:
		close_card()



func _process(d: float) -> void :
	if not is_built:
		return
	if test:
		clock_t += d
	tick_t += d
	if tick_t > 0.25:
		tick_t = 0.0
		st.tick(clock())
		st.events.clear()
	if mg_node != null or mg_shell != null:
		return
	_update_cam(d)
	if wheel:
		wheel.rotation.z += d * 0.25
		Props.place_gondolas(wheel, gondolas)
	if marker.visible:
		marker.position.y = 6.5 + absf(sin(Time.get_ticks_msec() * 0.005)) * 0.5
		marker.rotation.y += d * 2.0
	ui_t += d
	if ui_t > 0.5:
		ui_t = 0.0
		_refresh()



func _build_ui() -> void :
	ui = CanvasLayer.new()
	ui.name = "park_ui"
	add_child(ui)
	root = Control.new()
	root.name = "park_root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)

	back_btn = Ui.button("Voltar à ilha", Ui.BLUE, 22)
	back_btn.name = "btn_park_back"
	back_btn.position = Vector2(16, 12)
	back_btn.custom_minimum_size = Vector2(200, 56)
	back_btn.pressed.connect(go_back)
	root.add_child(back_btn)
	var title: = PanelContainer.new()
	title.name = "park_title"
	title.add_theme_stylebox_override("panel", Ui.sbox(Color(0.86, 0.2, 0.25), Color(0.45, 0.08, 0.1), 20, 4))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.anchor_left = 0.5;title.anchor_right = 0.5
	title.offset_left = -210;title.offset_right = 210;title.offset_top = 10;title.offset_bottom = 66
	root.add_child(title)
	var tl: = Ui.label("Parque do Festival", 30, Color(1, 0.97, 0.88), 800)
	tl.add_theme_color_override("font_outline_color", Color(0.45, 0.08, 0.1))
	tl.add_theme_constant_override("outline_size", 8)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_child(tl)
	var ep: = PanelContainer.new()
	ep.name = "park_energy_box"
	ep.add_theme_stylebox_override("panel", Ui.sbox(Ui.PAPER, Ui.INK, 18, 3))
	ep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ep.anchor_left = 1.0;ep.anchor_right = 1.0
	ep.offset_left = -330;ep.offset_right = -16;ep.offset_top = 12;ep.offset_bottom = 62
	root.add_child(ep)
	energy_lbl = Ui.label("", 20, Ui.INK, 800)
	energy_lbl.name = "park_energy"
	energy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ep.add_child(energy_lbl)
	var hint: = Ui.label("Toque numa barraca para ver o jogo  ·  arraste para girar  ·  pinça para zoom", 17, Color(1, 1, 1), 800)
	hint.name = "park_hint"
	hint.add_theme_color_override("font_outline_color", Ui.INK)
	hint.add_theme_constant_override("outline_size", 7)
	hint.anchor_top = 1.0;hint.anchor_bottom = 1.0;hint.anchor_right = 1.0
	hint.offset_top = -44;hint.offset_bottom = -12
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint)
	hint_lbl = hint
	_build_card()
	_build_result()
	toast_lbl = Ui.label("", 24, Color(1, 1, 1), 800)
	toast_lbl.name = "park_toast"
	toast_lbl.add_theme_color_override("font_outline_color", Ui.INK)
	toast_lbl.add_theme_constant_override("outline_size", 9)
	toast_lbl.anchor_left = 0.0;toast_lbl.anchor_right = 1.0;toast_lbl.anchor_top = 1.0;toast_lbl.anchor_bottom = 1.0
	toast_lbl.offset_top = -110;toast_lbl.offset_bottom = -60
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.visible = false
	root.add_child(toast_lbl)
	mg_layer = CanvasLayer.new()
	mg_layer.name = "park_mg_layer"
	mg_layer.layer = 10
	add_child(mg_layer)
	_refresh()


func _build_card() -> void :
	card = PanelContainer.new()
	card.name = "park_card"
	card.visible = false
	var cs: = Ui.sbox(Ui.PAPER, Ui.INK, 24, 4)
	cs.content_margin_left = 16;cs.content_margin_right = 16
	card.add_theme_stylebox_override("panel", cs)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.anchor_left = 1.0;card.anchor_right = 1.0;card.anchor_bottom = 1.0
	card.offset_left = -544;card.offset_right = -14;card.offset_top = 78;card.offset_bottom = -14
	root.add_child(card)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var head: = HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	card_name = Ui.label("", 30, Ui.INK, 800)
	card_name.name = "park_card_name"
	head.add_child(card_name)
	card_genre = Ui.label("", 16, Ui.WOOD.darkened(0.3), 800)
	card_genre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card_genre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(card_genre)
	var frame: = PanelContainer.new()
	frame.name = "park_preview_frame"
	var fs: = Ui.sbox(Ui.INK, Ui.INK, 16, 4)
	fs.set_content_margin_all(5)
	frame.add_theme_stylebox_override("panel", fs)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(frame)
	preview_vp = SubViewport.new()
	preview_vp.name = "park_preview_vp"
	preview_vp.size = VIEW
	preview_vp.gui_disable_input = true
	preview_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	frame.add_child(preview_vp)
	var tex: = TextureRect.new()
	tex.name = "park_preview"
	tex.texture = preview_vp.get_texture()
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.custom_minimum_size = Vector2(488, 260)
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(tex)
	var tag: = Ui.label("PRÉVIA AO VIVO", 15, Color(1, 1, 1), 800)
	tag.add_theme_color_override("font_outline_color", Ui.INK)
	tag.add_theme_constant_override("outline_size", 6)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	frame.add_child(tag)
	card_feat = Ui.label("Evento da semana: prêmio em dobro!", 16, Ui.GOLD.darkened(0.45), 800)
	v.add_child(card_feat)
	card_desc = Ui.label("", 17, Ui.INK.lightened(0.12), 600)
	card_desc.name = "park_card_desc"
	card_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_desc.custom_minimum_size = Vector2(490, 0)
	v.add_child(card_desc)
	card_info = Ui.label("", 15, Ui.INK.lightened(0.3), 800)
	card_info.name = "park_card_info"
	card_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_info.custom_minimum_size = Vector2(490, 0)
	v.add_child(card_info)
	var prow: = HBoxContainer.new()
	prow.add_theme_constant_override("separation", 8)
	v.add_child(prow)
	card_stars = _pill(prow, "park_card_stars", Color(1.0, 0.86, 0.3))
	card_tickets = _pill(prow, "park_card_tickets", Color(0.75, 0.88, 1.0))
	card_best = _pill(prow, "park_card_best", Color(0.85, 0.95, 0.78))
	var sp: = Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sp)
	var btns: = HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	v.add_child(btns)
	play_btn = Ui.button("Jogar", Ui.GREEN, 28)
	play_btn.name = "btn_park_play"
	play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_btn.custom_minimum_size = Vector2(0, 62)
	play_btn.pressed.connect( func() -> void : play(sel))
	btns.add_child(play_btn)
	shop_btn = Ui.button("Loja", Ui.GOLD.darkened(0.1), 22)
	shop_btn.name = "btn_park_shop"
	shop_btn.custom_minimum_size = Vector2(110, 62)

	shop_btn.pressed.connect( func() -> void : play(sel, true))
	btns.add_child(shop_btn)
	var x: = Ui.button("Fechar", Ui.RED, 22)
	x.name = "btn_park_close"
	x.custom_minimum_size = Vector2(120, 62)
	x.pressed.connect(close_card)
	btns.add_child(x)


func _pill(parent: Control, nm: String, bg: Color) -> Label:
	var p: = PanelContainer.new()
	var s: = Ui.sbox(bg, bg.darkened(0.45), 14, 2)
	s.content_margin_top = 3;s.content_margin_bottom = 5;s.content_margin_left = 10;s.content_margin_right = 10
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	var l: = Ui.label("", 16, Ui.INK, 800)
	l.name = nm
	p.add_child(l)
	return l


func _build_result() -> void :
	result_panel = PanelContainer.new()
	result_panel.name = "park_result"
	result_panel.visible = false
	result_panel.add_theme_stylebox_override("panel", Ui.sbox(Ui.PAPER, Ui.INK, 24, 4))
	result_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	result_panel.anchor_left = 0.5;result_panel.anchor_right = 0.5;result_panel.anchor_top = 0.5;result_panel.anchor_bottom = 0.5
	result_panel.offset_left = -250;result_panel.offset_right = 250;result_panel.offset_top = -150;result_panel.offset_bottom = 150
	root.add_child(result_panel)


func show_toast(text: String) -> void :
	toast_lbl.text = text
	toast_lbl.visible = true
	toast_lbl.modulate.a = 1.0
	if toast_tw:
		toast_tw.kill()
	toast_tw = create_tween()
	toast_tw.tween_interval(2.2)
	toast_tw.tween_property(toast_lbl, "modulate:a", 0.0, 0.4)
	toast_tw.tween_callback( func() -> void : toast_lbl.visible = false)


func _refresh() -> void :
	if energy_lbl == null:
		return
	var emax: int = st.mg_energy_max()
	energy_lbl.text = "Energia %d/%d" % [st.mg_energy, emax] + ("" if st.mg_energy >= emax else "  ·  +1 em %s" % Ui.fmt_time(st.mg_energy_left()))
	if sel == "" or not card.visible:
		return
	var inf: Dictionary = MGR.info(sel)
	var cost: Dictionary = inf.get("cost", {})
	var parts: Array = []
	if cost.has("energia"):
		parts.append("Custa %d de energia" % cost["energia"])
	parts.append("Rende %s" % inf.get("hint", "prêmios"))
	card_info.text = "  ·  ".join(parts)
	var p: = Run.progress(st, sel)
	card_stars.text = "Estrelas: %d" % Run.stars(p)
	card_tickets.text = "%s: %d" % [str(inf.get("ticket", "Tíquetes")), Run.tickets(p)]
	var s: Dictionary = st.mg_stats.get(sel, {})
	card_best.text = ("Recorde: %d" % int(s.get("best", 0))) if int(s.get("plays", 0)) > 0 else "Nunca jogado"
	var err: String = st.mg_can(inf, true)
	play_btn.text = "Jogar" if err == "" else ("Sem energia" if err == "sem_energia" else "Faltam recursos")
	play_btn.disabled = err != ""



func open_card(id: String) -> void :
	if not stalls.has(id):
		return
	var again: = card.visible and sel == id
	sel = id
	focus(id)
	marker.visible = true
	marker.position = stalls[id]["pos"] + Vector3(0, 6.5, 0)
	var inf: Dictionary = MGR.info(id)
	card_name.text = inf["name"]
	card_genre.text = inf["genre"]
	card_desc.text = inf["desc"]
	card_feat.visible = MGR.featured(st.now) == id
	var acc: Color = ACCENT.get(id, Ui.WOOD)
	var cs: = Ui.sbox(Ui.PAPER, acc.darkened(0.45), 24, 5)
	cs.content_margin_left = 16;cs.content_margin_right = 16
	card.add_theme_stylebox_override("panel", cs)
	card.visible = true
	hint_lbl.visible = false
	_refresh()
	if again:
		return
	_start_preview(id)
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.9, 0.9)
	card.modulate.a = 0.0
	var tw: = create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.15)


func close_card() -> void :
	gen += 1
	card.visible = false
	hint_lbl.visible = true
	marker.visible = false
	_retire(preview_mg)
	preview_mg = null
	preview_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sel = ""
	overview()


func _start_preview(id: String) -> void :
	gen += 1
	_retire(preview_mg)
	preview_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	preview_mg = Run.make(st, id, true, randi() % 100000)
	preview_vp.add_child(preview_mg)
	var mine: = preview_mg
	var g: = gen

	mine.finished.connect( func(_r: Dictionary) -> void :
		await get_tree().create_timer(1.2).timeout
		if g == gen and preview_mg == mine and sel == id and mg_node == null:
			_start_preview(id))
	mine.autoplay()




func _retire(mg: Control) -> void :
	if mg == null or not is_instance_valid(mg):
		return
	mg.set("done", true)
	mg.visible = false
	mg.process_mode = Node.PROCESS_MODE_DISABLED
	if not is_inside_tree():
		mg.queue_free()
		return
	var limbo: = get_tree().root.get_node_or_null("mg_limbo")
	if limbo == null:
		limbo = Node.new()
		limbo.name = "mg_limbo"
		get_tree().root.add_child(limbo)
	mg.reparent(limbo, false)
	get_tree().create_timer(6.0).timeout.connect( func() -> void :
		if is_instance_valid(mg):
			mg.queue_free())





const MgShell = preload("res://scripts/minigames/shell.gd")
var mg_shell: Control = null


func play(id: String, shop: = false) -> bool:
	if id == "" or mg_node != null or mg_shell != null:
		return false
	var n: = MGR.level_count(id)

	if n <= 1 and not shop:
		var err: String = st.mg_can(MGR.info(id), true)
		if err != "":
			show_toast("Sem energia de festival. Ela volta com o tempo." if err == "sem_energia" else "Faltam recursos para jogar.")
			_refresh()
			return false

	gen += 1
	_retire(preview_mg)
	preview_mg = null
	preview_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	world.visible = false
	world.process_mode = Node.PROCESS_MODE_DISABLED
	root.visible = false
	get_viewport().disable_3d = true
	mg_id = id
	mg_shell = MgShell.new()
	mg_shell.setup(self, st, id)
	mg_layer.add_child(mg_shell)
	if shop:
		mg_shell.show_shop("levels")
	elif n <= 1:
		mg_shell.play(mg_shell.next_level())
	else:
		mg_shell.show_levels()
	return true



func mg_launch(level: int) -> String:
	if mg_node != null or mg_shell == null:
		return "ocupado"
	var err: String = Run.start(st, mg_id)
	if err != "":
		return err
	save_now()
	var prog: Dictionary = st.mg_progress.get(mg_id, st.mg_blank()).duplicate(true)
	mg_node = Run.make(st, mg_id)
	mg_node.name = "minigame"
	mg_node.ctx.merge({"level": level, "progress": prog, "equip": prog.get("equip", {}), "theme": mg_shell.world_theme(level), 
		"seed": int(mg_node.ctx.get("seed", 0)) + level * 101}, true)
	mg_node.finished.connect(_mg_done)
	mg_shell.host_game(mg_node)
	return ""


func _mg_done(result: Dictionary) -> void :
	var got: = Run.finish(st, mg_id, result)
	st.events.clear()
	if mg_node != null:
		mg_node.queue_free()
	mg_node = null
	save_now()
	if mg_shell != null:
		mg_shell.show_end(result, got, st.mg_last)



func mg_close() -> void :
	var id: = mg_id
	if mg_node != null:
		mg_node.queue_free()
		mg_node = null
	if mg_shell != null:
		mg_shell.queue_free()
		mg_shell = null
	mg_id = ""
	for c: Node in mg_layer.get_children():
		c.queue_free()
	get_viewport().disable_3d = false
	world.visible = true
	world.process_mode = Node.PROCESS_MODE_INHERIT
	root.visible = true
	save_now()
	if id != "":
		open_card(id)
		_start_preview(id)


func _show_result(id: String, result: Dictionary, got: Dictionary) -> void :
	for c in result_panel.get_children():
		result_panel.remove_child(c)
		c.queue_free()
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	result_panel.add_child(v)
	var t: = Ui.label(MGR.info(id)["name"], 28, Ui.INK, 800)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var win: bool = result.get("win", false)
	var l1: = Ui.label(("Fim de jogo! " if win else "Fica para a próxima! ") + "%d pontos." % int(result.get("score", 0)), 20, Ui.INK, 700)
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l1)
	var parts: Array = []
	for k: String in got:
		parts.append("%s +%d" % [D.RES_NAME.get(k, k), int(got[k])])
	var l2: = Ui.label(("Entrou no estoque: " + ", ".join(parts)) if not parts.is_empty() else "Nada entrou no estoque desta vez.", 18, Ui.GREEN.darkened(0.35) if not parts.is_empty() else Ui.INK.lightened(0.3), 800)
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l2.custom_minimum_size = Vector2(440, 0)
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l2)
	var ok: = Ui.button("Oba!", Ui.GREEN, 24)
	ok.name = "btn_park_result_ok"
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect( func() -> void : result_panel.visible = false)
	v.add_child(ok)
	result_panel.visible = true
	result_panel.move_to_front()



func go_back() -> void :
	if Flow.busy or mg_node != null or mg_shell != null:
		return
	gen += 1
	_retire(preview_mg)
	preview_mg = null
	st.tick(clock())
	st.events.clear()
	save_now()
	Flow.new().go(self, "island", st, clock(), save_path, test)
