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
const SECTORS: = 8             # fatias do cenário fixo (culling por fatia)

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
var life: = {}
var life_t: = 0.0


# Câmera PARADA em cima do chafariz (Fase 6): altura, inclinação e zoom fixos.
# Só gira em volta (arrastar para o lado, com inércia) e encaixa de frente para
# a barraca mais próxima ao soltar. Ângulos em graus, na convenção de Props.at
# (0 = roda-gigante ao norte, 180 = entrada, sentido horário visto de cima).
const EYE: = Vector3(0, 3.3, 0)      # olho da câmera (logo acima do chafariz)
const PITCH_DEG: = -3.0               # inclinação fixa (um pouco para baixo)
const FOV: = 44.0                     # campo de visão vertical fixo
const SPRING_W: = 7.5                 # rigidez do encaixe (mola crítica)
const THROW_T: = 0.42                 # quanto a inércia "joga" a vista para a frente (s)
const THROW_MAX: = 200.0              # ... no máximo (graus)
const TAP_SLOP: = 14.0
const TAP_TIME: = 0.45
const CAUGHT_VEL: = 25.0              # tocar girando acima disso (°/s) só segura a vista
var look: = 15.0                      # para onde a câmera olha agora
var look_vel: = 0.0                   # °/s
var goal_look: = 15.0                 # para onde a mola leva a vista
var snapping: = false
var facing: = ""                      # barraca em frente (ou "")
var stall_a: = {}                     # id -> ângulo da barraca (graus)

var touch_id: = -1
var dragging: = false
var press_pos: = Vector2.ZERO
var press_ms: = 0
var last_pos: = Vector2.ZERO
var last_ms: = 0
var last_frame: = 0
var press_look: = 0.0
var moved: = false
var caught: = false
var multi: = false                    # um segundo dedo encostou: o gesto vira nada
var blocked: = {}



var ui: CanvasLayer
var root: Control
var energy_lbl: Label
var back_btn: Button
var card: PanelContainer
var card_name: Label
var card_genre: Label
var card_feat: Label
var card_desc: Label
var card_best: Label
var play_btn: Button
var preview_vp: SubViewport
var preview_mg: Control = null
var preview_tex: TextureRect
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
	# (se a ilha não tiver adiantado) os minigames carregam numa thread
	L.prefetch(MGR.LIST.values())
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
		# cada barraca numa vaga do anel, de frente para o caminho de pedra (e o centro)
		var pos: = Props.at(Props.SLOTS[i], Props.STALL_R)
		var front: = - Vector3(pos.x, 0, pos.z).normalized()
		var s: = Props.stall(casters, flat, id, ACCENT[id], MGR.info(id)["name"])
		s.position = pos
		s.rotation.y = atan2(front.x, front.z)
		stalls[id] = {"pos": pos, "front": front, "yaw": atan2(front.x, front.z), "node": s}
		stall_a[id] = float(Props.SLOTS[i])
		if i % 3 == 2:
			progress.emit(0.2 + 0.5 * float(i) / ORDER.size())
			await get_tree().process_frame
	Props.plaza(casters, flat, stalls)
	progress.emit(0.75)
	await get_tree().process_frame
	# Fase 7: em fatias (8 de 45° + o miolo): a câmera do chafariz vê ~1/3 do
	# anel, e as fatias de trás deixam de ser desenhadas (e de fazer sombra)
	L.bake(casters, L.cell_sector(SECTORS, Props.PLAZA_R + 1.0, 30.0))
	Props.shadow_proxy(casters)
	await get_tree().process_frame
	L.bake(flat, L.cell_sector(SECTORS, Props.PLAZA_R + 1.0, 30.0))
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
	life = Props.life(world, stalls)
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
	# luz de fim de tarde: céu alaranjado no horizonte, sol baixo e quente
	sky_mat.sky_top_color = Color(0.32, 0.48, 0.9)
	sky_mat.sky_horizon_color = Color(1.0, 0.72, 0.52)
	sky_mat.ground_horizon_color = Color(1.0, 0.72, 0.52)
	sky_mat.ground_bottom_color = Color(0.45, 0.6, 0.85)
	sky_mat.sky_curve = 0.12
	var sky: = Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.64, 0.8)
	env.ambient_light_energy = 0.85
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
	sun.rotation_degrees = Vector3(-30, -38, 0)
	sun.light_color = Color(1.0, 0.8, 0.58)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_bias = 0.05
	world.add_child(sun)
	cam = Camera3D.new()
	cam.fov = FOV
	cam.near = 0.3
	cam.far = 220.0
	world.add_child(cam)


func _spawn_animals() -> void :
	# bichos passeando pelo anel de pedra e pelos caminhos até o chafariz
	var kinds: = [["porco", D.ANIMALS], ["ovelha", D.ANIMALS], ["coelho", D.ANIMALS], ["peru", D.ANIMALS], ["cachorro", D.HELPERS]]
	var starts: = [40.0, 130.0, 200.0, 290.0, 330.0]
	for i in kinds.size():
		var table: Dictionary = kinds[i][1]
		var k: String = kinds[i][0]
		if not table.has(k) or not table[k].has("look"):
			continue
		var b: Node3D = Beast.new()
		b.look = table[k]["look"]
		var p0: = Props.at(starts[i], (Props.RING_R0 + Props.RING_R1) * 0.5)
		b.home = p0
		b.home_r = 2.0
		b.nav = func(c: Node3D) -> Vector3: return Props.walk_point(c.rng, c.position)
		b.position = p0
		b.rotation.y = randf() * TAU
		b.scale = Vector3.ONE * 1.15
		b.bubble_scale = 1.6
		b.name = "bicho_" + k
		world.add_child(b)
		animals.append(b)



# ---------------------------------------------------------------- câmera do chafariz

func _view_size() -> Vector2:
	return get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(VIEW)


# Distância focal em pixels (para converter pixels da tela em graus de giro).
func _focal() -> float:
	return _view_size().y * 0.5 / tan(deg_to_rad(FOV) * 0.5)


# Quantos graus de giro valem um pixel arrastado no centro da tela: o chão
# debaixo do dedo acompanha o dedo.
func deg_per_px() -> float:
	return rad_to_deg(1.0 / _focal())


# Barraca mais perto do ângulo a (graus); com "skip" pula ids (usado pelas setinhas).
func nearest_stall(a: float) -> String:
	var best: = ""
	var bd: = 1e9
	for id: String in stall_a:
		var dd: = absf(angle_diff(a, float(stall_a[id])))
		if dd < bd:
			bd = dd
			best = id
	return best


static func angle_diff(a: float, b: float) -> float:
	return wrapf(a - b, -180.0, 180.0)


# Gira a vista para o ângulo "to" (graus), suave, pela mola.
func spin_to(to: float) -> void:
	goal_look = look + angle_diff(to, look)
	snapping = true


# Encaixa de frente para a barraca mais próxima do ângulo "rest".
func snap_near(rest: float) -> void:
	var id: = nearest_stall(rest)
	if id != "":
		spin_to(float(stall_a[id]))


# Ao soltar um arrasto: a barraca mais próxima de onde a vista pararia; se ela
# for a mesma de onde o arrasto saiu mas o dedo levou a vista mais de 8° para
# um lado, segue para a vizinha daquele lado (no vão sem barraca, perto da
# entrada, um arrasto curto não volta para trás).
func _snap_after_drag(rest: float) -> void:
	var id: = nearest_stall(rest)
	var start: = nearest_stall(press_look)
	var moved_by: = rest - press_look
	if id != "" and id == start and absf(moved_by) > 8.0:
		var best: = ""
		var bd: = 1e9
		for o: String in stall_a:
			var dd: = angle_diff(float(stall_a[o]), float(stall_a[start])) * signf(moved_by)
			if dd > 1.0 and dd < bd:
				bd = dd
				best = o
		if best != "":
			goal_look = rest + angle_diff(float(stall_a[best]), rest)
			snapping = true
			return
	snap_near(rest)


# Gira uma barraca para a esquerda (-1) ou para a direita (+1).
func step(dir: int) -> void:
	if card != null and card.visible:
		return
	var base: = goal_look if snapping else look
	var cur: = nearest_stall(base)
	var ca: float = stall_a.get(cur, base)
	var best: = ""
	var bd: = 1e9
	for id: String in stall_a:
		var dd: = angle_diff(float(stall_a[id]), ca) * dir
		if dd > 1.0 and dd < bd:
			bd = dd
			best = id
	if best != "":
		goal_look = base + angle_diff(float(stall_a[best]), base)
		snapping = true


func _update_cam(d: float) -> void :
	if not dragging and snapping and d > 0.0:
		# mola criticamente amortecida: herda a velocidade do arrasto (inércia)
		# e para de frente para a barraca, sem quicar
		# solução exata da mola crítica (estável com qualquer d, mesmo quadro lento)
		var x: = look - goal_look
		var e: = exp(- SPRING_W * d)
		var c1: = look_vel + SPRING_W * x
		look = goal_look + (x + c1 * d) * e
		look_vel = (look_vel - SPRING_W * c1 * d) * e
		if absf(look - goal_look) < 0.02 and absf(look_vel) < 0.5:
			look = goal_look
			look_vel = 0.0
			snapping = false
	if absf(look) > 3600.0:
		var w: = wrapf(look, 0.0, 360.0)
		goal_look += w - look
		look = w
	cam.position = EYE
	cam.rotation = Vector3(deg_to_rad(PITCH_DEG), - deg_to_rad(look), 0.0)
	var f: = nearest_stall(look)
	facing = f if f != "" and absf(angle_diff(look, float(stall_a[f]))) < 12.0 else ""
	_update_facing_ui()


func screen_of(p: Vector3) -> Vector2:
	return cam.unproject_position(p)


func stall_screen(id: String) -> Vector2:
	return screen_of(stalls[id]["pos"] + Vector3(0, 2.4, 0))


func _plane_at(pos: Vector2, h: float) -> Vector3:
	var o: = cam.project_ray_origin(pos)
	var dir: = cam.project_ray_normal(pos)
	if absf(dir.y) < 0.0001 or (h - o.y) / dir.y < 0.0:
		return Vector3.INF
	return o + dir * ((h - o.y) / dir.y)


# Retângulo da barraca na tela (do chão até a placa), ou vazio se atrás da câmera.
func stall_rect(id: String) -> Rect2:
	var s: Dictionary = stalls[id]
	var pos: Vector3 = s["pos"]
	var front: Vector3 = s["front"]
	var side: = front.cross(Vector3.UP).normalized()
	var r: = Rect2()
	var first: = true
	for sx: float in [-1.9, 1.9]:
		for h: float in [0.0, Props.SIGN_Y + 0.45]:
			for dz: float in [-0.9, 1.6]:
				var w: Vector3 = pos + side * sx + front * dz + Vector3(0, h, 0)
				if cam.is_position_behind(w):
					return Rect2()
				var sp: = cam.unproject_position(w)
				if first:
					r = Rect2(sp, Vector2.ZERO)
					first = false
				else:
					r = r.expand(sp)
	return r


# Barraca debaixo do ponto da tela (a mais perto do centro do retângulo).
func stall_at(pos: Vector2) -> String:
	var best: = ""
	var bd: = 1e9
	for id: String in stalls:
		var r: = stall_rect(id)
		if r.size.x <= 0.0 or not r.has_point(pos):
			continue
		var dd: = pos.distance_to(r.get_center())
		if dd < bd:
			bd = dd
			best = id
	return best


# Ângulo que deixa a barraca no meio do espaço livre à esquerda do cartão.
func card_look(id: String) -> float:
	var vs: = _view_size()
	var free_w: = vs.x - 560.0
	var x: = free_w * 0.5
	return float(stall_a[id]) - rad_to_deg(atan((x - vs.x * 0.5) / _focal()))


func _hit(c: Control, pos: Vector2) -> bool:
	if not c.visible:
		return false
	if c.mouse_filter == Control.MOUSE_FILTER_STOP and c.get_global_rect().has_point(pos):
		return true
	for ch in c.get_children():
		if ch is Control and _hit(ch, pos):
			return true
	return false


# Um dedo (ou o mouse, que vira toque) gira a vista; toque curto e parado abre
# a barraca. Pinça, segundo dedo, roda do mouse e gestos do trackpad: ignorados.
func _unhandled_input(ev: InputEvent) -> void :
	if not is_built or mg_node != null or mg_shell != null or Flow.busy:
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if touch_id != -1:
				# segundo dedo (pinça/giro de dois dedos): nada de zoom nem de
				# inclinar; o gesto inteiro é ignorado e a vista só encaixa
				blocked[ev.index] = true
				multi = true
				dragging = false
				return
			if _hit(root, ev.position):
				blocked[ev.index] = true
				return
			touch_id = ev.index
			press_pos = ev.position
			last_pos = ev.position
			press_ms = Time.get_ticks_msec()
			last_ms = press_ms
			moved = false
			multi = false
			dragging = false
			# tocar enquanto a vista gira só segura a vista (não abre barraca)
			caught = absf(look_vel) > CAUGHT_VEL
			look_vel = 0.0
			snapping = false
			press_look = look
		else:
			if blocked.has(ev.index):
				blocked.erase(ev.index)
				return
			if ev.index != touch_id:
				return
			touch_id = -1
			var was_drag: = dragging
			dragging = false
			var quick: = Time.get_ticks_msec() - press_ms <= int(TAP_TIME * 1000.0)
			if multi:
				multi = false
				look_vel = 0.0
				if not card.visible:
					snap_near(look)
				return
			if not moved and not caught and quick:
				tap(ev.position)
			if card.visible:
				return
			if was_drag:
				# parado há um tempinho antes de soltar: sem inércia (o teste de
				# quadros evita perder a inércia quando o quadro é muito lento)
				if Time.get_ticks_msec() - last_ms > 120 and Engine.get_process_frames() - last_frame > 1:
					look_vel = 0.0
				var throw: = clampf(look_vel * THROW_T, - THROW_MAX, THROW_MAX)
				_snap_after_drag(look + throw)
			elif not snapping:
				snap_near(look)
	elif ev is InputEventScreenDrag and ev.index == touch_id:
		if card.visible or multi:
			return
		if not moved and ev.position.distance_to(press_pos) > TAP_SLOP:
			# passou da folga do toque: vira arrasto, contando desde onde encostou
			moved = true
			dragging = true
			last_pos = press_pos
		if dragging:
			var dx: float = ev.position.x - last_pos.x
			var now: = Time.get_ticks_msec()
			var dt: = maxf((now - last_ms) / 1000.0, 1.0 / 120.0)
			last_frame = Engine.get_process_frames()
			var dl: = - dx * deg_per_px()
			look += dl
			goal_look = look
			look_vel = lerpf(look_vel, dl / dt, 0.6)
			last_pos = ev.position
			last_ms = now
			_update_cam(0.0)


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
	L.prefetch_tick()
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
	arrow_t += d
	for a: Button in arrows:
		if a.visible:
			a.queue_redraw()
	if wheel:
		wheel.rotation.z += d * 0.25
		Props.place_gondolas(wheel, gondolas)
	if not life.is_empty():
		life_t += d
		Props.animate(life, life_t)
	if marker.visible:
		marker.position.y = 7.8 + absf(sin(Time.get_ticks_msec() * 0.005)) * 0.5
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
	var hint: = Ui.label("Arraste para o lado para girar  ·  toque numa barraca para ver o jogo", 17, Color(1, 1, 1), 800)
	hint.name = "park_hint"
	hint.add_theme_color_override("font_outline_color", Ui.INK)
	hint.add_theme_constant_override("outline_size", 7)
	hint.anchor_top = 1.0;hint.anchor_bottom = 1.0;hint.anchor_right = 1.0
	hint.offset_top = -40;hint.offset_bottom = -10
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hint)
	hint_lbl = hint
	_build_spin_ui()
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


# Setinhas nas bordas (mostram que dá para girar; tocar gira uma barraca) e o
# nome da barraca em frente (tocar abre a prévia).
var arrows: Array = []
var facing_btn: Button
var facing_shown: = "~"
var arrow_t: = 0.0


func _build_spin_ui() -> void:
	for dir: int in [-1, 1]:
		var b: = Button.new()
		b.name = "btn_park_arrow_" + ("l" if dir < 0 else "r")
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(84, 132)
		b.size = Vector2(84, 132)
		for st_name: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st_name, StyleBoxEmpty.new())
		b.anchor_top = 0.5;b.anchor_bottom = 0.5
		if dir < 0:
			b.anchor_left = 0.0;b.anchor_right = 0.0
			b.offset_left = 6;b.offset_right = 90
		else:
			b.anchor_left = 1.0;b.anchor_right = 1.0
			b.offset_left = -90;b.offset_right = -6
		b.offset_top = -66;b.offset_bottom = 66
		b.draw.connect(_draw_arrow.bind(b, dir))
		b.pressed.connect(step.bind(dir))
		root.add_child(b)
		arrows.append(b)
	facing_btn = Ui.button("", Ui.WOOD, 26)
	facing_btn.name = "btn_park_facing"
	facing_btn.focus_mode = Control.FOCUS_NONE
	facing_btn.anchor_left = 0.5;facing_btn.anchor_right = 0.5;facing_btn.anchor_top = 1.0;facing_btn.anchor_bottom = 1.0
	facing_btn.offset_left = -170;facing_btn.offset_right = 170;facing_btn.offset_top = -108;facing_btn.offset_bottom = -48
	facing_btn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	facing_btn.pressed.connect(func() -> void:
		if facing != "":
			open_card(facing))
	root.add_child(facing_btn)


func _draw_arrow(b: Button, dir: int) -> void:
	var c: = b.size * 0.5
	var wob: = sin(arrow_t * 4.0) * 5.0 * dir
	b.draw_circle(c + Vector2(wob, 0), 36.0, Color(0.08, 0.05, 0.06, 0.38))
	for k in 2:
		var x0: = c.x + wob + dir * (k * 16.0 - 12.0)
		var pts: = PackedVector2Array([Vector2(x0 - dir * 9.0, c.y - 20.0), Vector2(x0 + dir * 9.0, c.y), Vector2(x0 - dir * 9.0, c.y + 20.0)])
		b.draw_polyline(pts, Ui.INK, 12.0, true)
		b.draw_polyline(pts, Color(1, 0.97, 0.88, 1.0 - k * 0.35), 7.0, true)


func _update_facing_ui() -> void:
	if facing_btn == null:
		return
	var show_spin: = not card.visible
	for a: Button in arrows:
		a.visible = show_spin
	var want: = facing if show_spin else ""
	facing_btn.visible = want != ""
	if want == facing_shown:
		return
	facing_shown = want
	if want == "":
		return
	facing_btn.text = "%s  ▸" % MGR.info(want)["name"]
	var acc: Color = ACCENT.get(want, Ui.WOOD)
	for st_name: String in ["normal", "hover", "pressed", "focus"]:
		var sb: = Ui.sbox(acc if st_name != "pressed" else acc.darkened(0.15), acc.darkened(0.55), 22, 4)
		sb.content_margin_left = 22;sb.content_margin_right = 22
		facing_btn.add_theme_stylebox_override(st_name, sb)
	facing_btn.pivot_offset = facing_btn.size * 0.5
	facing_btn.scale = Vector2(0.85, 0.85)
	create_tween().tween_property(facing_btn, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Nível do jogador naquele jogo (Fase 6: meta.plv; 1 enquanto não existir).
func player_level(id: String) -> int:
	var p: Variant = st.mg_progress.get(id)
	if p is Dictionary:
		var m: Variant = (p as Dictionary).get("meta")
		if m is Dictionary:
			return maxi(1, int((m as Dictionary).get("plv", 1)))
	return 1


var card_level: Label


# Cartão de PRÉVIA: jogo rodando ao vivo, nome, gênero, nível do jogador e um
# JOGAR grande que abre o MENU do jogo (balcão), não a partida.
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
	card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(card)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var head: = HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	var names: = VBoxContainer.new()
	names.add_theme_constant_override("separation", -4)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	card_name = Ui.label("", 27, Ui.INK, 800)
	card_name.name = "park_card_name"
	# nome comprido não empurra o cartão para fora da tela
	card_name.clip_text = true
	card_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(card_name)
	card_genre = Ui.label("", 17, Ui.WOOD.darkened(0.3), 800)
	card_genre.name = "park_card_genre"
	names.add_child(card_genre)
	var lv: = PanelContainer.new()
	lv.name = "park_card_level_box"
	var ls: = Ui.sbox(Ui.GOLD, Ui.GOLD.darkened(0.5), 18, 3)
	ls.content_margin_left = 14;ls.content_margin_right = 14;ls.content_margin_top = 4;ls.content_margin_bottom = 6
	lv.add_theme_stylebox_override("panel", ls)
	lv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(lv)
	card_level = Ui.label("", 22, Ui.INK, 800)
	card_level.name = "park_card_level"
	lv.add_child(card_level)
	var x: = Ui.button("✕", Ui.RED, 24)
	x.name = "btn_park_close"
	x.custom_minimum_size = Vector2(52, 52)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.pressed.connect(close_card)
	head.add_child(x)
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
	# Fase 7: o jogo é montado em 1280x720 (size_2d_override) mas desenhado só
	# no tamanho em que a prévia aparece na tela (ver _preview_res): antes
	# renderizava 1280x720 inteiro para mostrar ~490x275 (3x mais pixels)
	preview_vp.size_2d_override = VIEW
	preview_vp.size_2d_override_stretch = true
	preview_vp.disable_3d = true
	preview_vp.gui_disable_input = true
	preview_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	frame.add_child(preview_vp)
	var tex: = TextureRect.new()
	tex.name = "park_preview"
	tex.texture = preview_vp.get_texture()
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.custom_minimum_size = Vector2(488, 274)
	preview_tex = tex
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(tex)
	var tag: = Ui.label("AO VIVO", 15, Color(1, 1, 1), 800)
	tag.add_theme_color_override("font_outline_color", Ui.RED.darkened(0.3))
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
	var prow: = HBoxContainer.new()
	prow.add_theme_constant_override("separation", 8)
	v.add_child(prow)
	card_best = _pill(prow, "park_card_best", Color(0.85, 0.95, 0.78))
	var sp: = Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sp)
	play_btn = Ui.button("JOGAR", Ui.GREEN, 36)
	play_btn.name = "btn_park_play"
	play_btn.custom_minimum_size = Vector2(0, 80)
	play_btn.pressed.connect( func() -> void : _open_view(sel, "balcao"))
	v.add_child(play_btn)


# Abre uma tela do jogo da barraca pela moldura: park.play(id, view). O JOGAR da
# prévia usa "balcao" (o menu do jogo); a partida só começa no JOGAR do menu.
func _open_view(id: String, view: String) -> bool:
	if id == "":
		return false
	return play(id, view)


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
	card_level.text = "Nível %d" % player_level(sel)
	var s: Dictionary = st.mg_stats.get(sel, {})
	card_best.text = ("Recorde: %d" % int(s.get("best", 0))) if int(s.get("plays", 0)) > 0 else "Nunca jogado"


func open_card(id: String) -> void :
	if not stalls.has(id):
		return
	var again: = card.visible and sel == id
	sel = id
	# vira a vista para a barraca, deixando-a no espaço livre à esquerda do cartão
	dragging = false
	spin_to(card_look(id))
	marker.visible = true
	marker.position = stalls[id]["pos"] + Vector3(0, 7.8, 0)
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
	_update_facing_ui()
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


# Fecha a prévia e volta ao giro, de frente para a barraca que estava aberta.
func close_card() -> void :
	gen += 1
	var was: = sel
	card.visible = false
	hint_lbl.visible = true
	marker.visible = false
	_retire(preview_mg)
	preview_mg = null
	preview_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sel = ""
	if was != "":
		spin_to(float(stall_a[was]))
	_update_facing_ui()


# Resolução da prévia = tamanho dela na tela, em pixels de verdade (com a
# escala da janela), 16:9, nunca acima de 1280x720.
func _preview_res() -> Vector2i:
	var shown: = preview_tex.size if preview_tex != null and preview_tex.size.x > 10.0 else Vector2(488, 274)
	var k: = get_tree().root.get_final_transform().get_scale().x if is_inside_tree() else 1.0
	var w: = clampi(int(ceil(shown.x * maxf(k, 0.1))), 320, VIEW.x)
	return Vector2i(w, int(round(w * float(VIEW.y) / VIEW.x)))


func _start_preview(id: String) -> void :
	gen += 1
	_retire(preview_mg)
	preview_vp.size = _preview_res()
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


# Contrato com o Parque: play(id, view) com view "play" | "shop" | "colecao" |
# "missoes" | "desafio" (e "balcao"); true = "shop" (compatibilidade).
# A moldura decide o que abrir; "play" começa a partida na hora.
func play(id: String, view: Variant = "play") -> bool:
	if id == "" or mg_node != null or mg_shell != null:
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
	mg_shell.open(view)
	return true



func mg_launch(opts: Variant = {}) -> String:
	if mg_node != null or mg_shell == null:
		return "ocupado"
	var o: Dictionary = opts if opts is Dictionary else {"level": int(opts)}
	var err: String = Run.start(st, mg_id)
	if err != "":
		return err
	var run: Dictionary = mg_shell.new_run(o)
	save_now()
	mg_node = Run.make(st, mg_id)
	mg_node.name = "minigame"
	mg_node.ctx.merge(mg_shell.game_ctx(run), true)
	mg_node.finished.connect(_mg_done)
	mg_shell.host_game(mg_node)
	return ""


func _mg_done(result: Dictionary) -> void :
	var got: Dictionary = st.mg_run_finish(mg_id, result, MGR.featured(st.now) == mg_id, mg_shell.run if mg_shell != null else {})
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
