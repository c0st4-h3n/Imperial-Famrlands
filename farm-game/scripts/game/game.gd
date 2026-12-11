extends Node3D


const State = preload("res://scripts/game/state.gd")
const D = preload("res://scripts/game/data.gd")
const Island = preload("res://scripts/game/island.gd")
const Models = preload("res://scripts/game/models.gd")
const L = preload("res://scripts/lib.gd")
const Props = preload("res://scripts/props.gd")
const Chicken = preload("res://scripts/chicken.gd")
const Ui = preload("res://scripts/game/ui.gd")
const Icons = preload("res://scripts/game/icons.gd")
const Beaver = preload("res://scripts/beaver.gd")
const Cow = preload("res://scripts/cow.gd")
const Beast = preload("res://scripts/game/beast.gd")
const MG = preload("res://scripts/minigames/registry.gd")
const Goose = preload("res://scripts/goose.gd")
const Critter = preload("res://scripts/critter.gd")
const Flow = preload("res://scripts/park/flow.gd")

const YAW: = PI / 4.0
var cam_yaw: = PI / 4.0
var pinch_a: = 0.0
var rmb: = false
const PITCH: = 0.72
const DIST_MIN: = 16.0
const DIST_MAX: = 62.0
const TAP_SLOP: = 14.0
const BOUNDS: = 14.5

var st: RefCounted
var island: Node3D
var cam: Camera3D
var cam_target: = Vector3(0, 0, 1.0)
var cam_dist: = 40.0
var cam_dist_goal: = 40.0
var cam_vel: = Vector3.ZERO

var views: = {}
var sigs: = {}
var selected: = 0
var sel_ring: MeshInstance3D
var name_tag: Label3D

var touches: = {}
var press_pos: = Vector2.ZERO
var moved: = false
var pinch_d: = 0.0

var ui: CanvasLayer
var icons: Node


var mode: = ""
var ghost: Node3D
var ghost_kind: = ""
var ghost_cell: = Vector2i.ZERO
var ghost_rot: = 0
var ghost_id: = 0
var ghost_drag: = false
var grab_off: = Vector3.ZERO
var chain: Array = []
var chain_from: = Vector2i.ZERO
var plates: Array = []
var plate_ok: StandardMaterial3D
var plate_bad: StandardMaterial3D
var beavers: = {}
var beaver_job: = {}

# "px" (Fase 7): teto da resolução 3D interna, em pixels do lado menor da tela.
# Num celular 1080p a Média fica nos mesmos 0.75 (810 px); em telas maiores
# (1440p, tablets) a escala desce até dar esses pixels, em vez de renderizar
# 1.8x mais pixels com a mesma GPU de celular.
const QUALITY: = [
	{"name": "Baixa", "scale": 0.55, "px": 640, "msaa": Viewport.MSAA_DISABLED, "shadow": 1024, "soft": RenderingServer.SHADOW_QUALITY_HARD, "splits": DirectionalLight3D.SHADOW_ORTHOGONAL, "glow": false}, 
	{"name": "Média", "scale": 0.75, "px": 900, "msaa": Viewport.MSAA_DISABLED, "shadow": 2048, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "splits": DirectionalLight3D.SHADOW_ORTHOGONAL, "glow": true}, 
	{"name": "Alta", "scale": 1.0, "px": 1200, "msaa": Viewport.MSAA_2X, "shadow": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_HIGH, "splits": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "glow": true}, 
]
var quality: = 2
var quality_auto: = true
var scale_extra: = 1.0
var fps_t: = 0.0
var fps_n: = 0
var fps_low: = 0
var fps_now: = 0.0
var sun: DirectionalLight3D
var env: Environment
# Fase 7: os moldes (modelos já mesclados) e os terrenos ficam em L.keep, que
# sobrevive à troca de cena: voltar da vilinha não remonta tudo de novo.
var molds: Dictionary = L.keep("molds")
var critters: = {}
var helpers: = {}
var marks: = {}
var geese: Array = []
var hud_t: = 0.0
var ctx_key: = ""
var armed: = ""
var sweep: = ""
var blocked: = {}
var sel_press: = false

const MSG: = {"ocupado": "Aí não cabe!", "limite": "Limite atingido. Evolua o Palácio!", "castores": "Os castores estão ocupados!", "invalido": "Isso não pode.", 
	"bloqueado": "Ainda não liberado.", "verde": "Ainda não está maduro.", "cheio": "Armazém cheio!", "sem_casa": "Falta casa para esse bicho.", "sem_ponte": "Ainda não há ponte até lá.", "outra_ilha": "Isso só existe em outra ilha.", "em_obra": "Está em obras: fora de uso até terminar.", "sem_energia": "Sem energia de festival. Ela volta com o tempo.", "sem_festival": "Construa a Barraca do Festival primeiro.", "nivel_baixo": "Essa receita pede a oficina num nível maior.", "nada": "Nada a fazer aqui.", 
	"maximo": "Nível máximo desta fase.", "incompleto": "Decreto ainda não cumprido.", 
	"longe": "Abra antes uma faixa vizinha.", "fila_cheia": "A oficina está com as três vagas ocupadas.", "sem_banca": "Construa a Banca da Feira para vender.", "tem_bichos": "Ainda tem bicho morando aí."}

var save_path: = "user://fazenda.json"
var dirty: = false
var save_t: = 0.0
var cloud_nodes: = {}
var live_root: Node3D
var sel_region: = 0
var bounds: = BOUNDS
var bounds0: = BOUNDS
const HL_YELLOW: = Color(1.0, 0.82, 0.1)
const HL_RED: = Color(1.0, 0.22, 0.15)
var hl_on: = {}
var hl_t: = 0.0
var tut_shown: = -1
var tut_target: = {}
var tut_focus: = 0



const TUTORIAL: = [
	"Bem-vindo, fazendeiro! Vamos montar a fazenda. Siga a seta: Construir, depois Canteiro, depois Confirmar.", 
	"O castor faz a obra. Quando terminar, toque no canteiro e escolha Cenoura.", 
	"A cenoura leva 2 minutos. Quando ela dançar, toque nela para colher. Colheita vira grãos.", 
	"Agora madeira: toque no tronco ou na árvore que a seta mostra e depois em Limpar.", 
	"Moedas vêm de vender. Construa a Banca da Feira.", 
	"Toque na Banca, depois em Vender, e venda uns grãos. É assim que se faz dinheiro.", 
	"O Imperador quer dar ordens. Construa o Mural de Decretos.", 
	"Toque em Decretos e depois em Receber. Decreto paga mais que a Banca pelo mesmo produto.", 
	"Hora dos súditos: construa um Galinheiro. Custa madeira e grãos.", 
	"Galinheiro pronto! Toque nele e compre uma galinha. Ela custa grãos.", 
	"Galinha come milho e bota ovo. Toque no galinheiro, Alimentar, e depois colete o ovo. Ovo vale bem mais que grão.", 
	"Agora uma oficina: construa o Moinho. Oficina transforma colheita em produto que vale mais.", 
	"Toque no Moinho, Produzir, e escolha Farinha. Quando ficar pronta, toque no Moinho para coletar. Farinha vale mais que os grãos que gastou.", 
	"Pronto, você sabe o essencial! Junte recursos e toque no Palácio para Evoluir. Tocar num recurso lá em cima explica de onde ele vem.", 
]

var test_mode: = false
var clock_t: = 0.0
var booted: = false



func _load() -> bool:
	if save_path == "" or not FileAccess.file_exists(save_path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false

	var fresh: = State.new()
	if not fresh.from_dict(parsed) or fresh.centre().is_empty():
		return false
	st = fresh
	return true


func save_now() -> void :
	dirty = false
	if save_path == "":
		return
	var f: = FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(st.to_dict()))
	f.close()

	DirAccess.rename_absolute(save_path + ".tmp", save_path)


func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if st != null and booted:
			save_now()


func _welcome_back(r: Dictionary) -> void :
	if r["away"] < 60.0:
		return
	var lines: = ["Você ficou fora por %s." % Ui.fmt_time(r["away"])]
	var got: = []
	if r["obras"] > 0:
		got.append("%d obra%s concluída%s" % [r["obras"], "s" if r["obras"] > 1 else "", "s" if r["obras"] > 1 else ""])
	if r["maduros"] > 0:
		got.append("%d canteiro%s pronto%s para colher" % [r["maduros"], "s" if r["maduros"] > 1 else "", "s" if r["maduros"] > 1 else ""])
	if r["produtos"] > 0:
		got.append("%d produto%s esperando nas casas" % [r["produtos"], "s" if r["produtos"] > 1 else ""])
	lines.append("; ".join(got) + "." if not got.is_empty() else "Nada mudou. O Imperador reclamou do tédio.")
	ui.dialog("Bem-vindo de volta!", lines, {}, [["fechar", "Vamos lá", Ui.GREEN]])



func _tut_done(step: int) -> bool:
	match step:
		0: return st.count("canteiro") >= 1
		1:
			for it: Dictionary in st.items.values():
				if it["crop"] != "":
					return true
			return st.counters["harvest"] >= 1
		2: return st.counters["harvest"] >= 1
		3: return st.counters["clear"] >= 1
		4: return st.count("banca") >= 1
		5: return st.counters["sold"] >= 1
		6: return st.count("mural") >= 1
		7: return st.counters["decrees"] >= 1
		8: return st.count("galinheiro") >= 1
		9: return st.animals.size() >= 1
		10: return st.counters["collect"] >= 1
		11: return st.count("moinho") >= 1
		12: return st.counters["taken"] >= 1
	return false


func _first(kind: String, built: = true) -> int:
	for it: Dictionary in st.items.values():
		if it["kind"] == kind and ( not built or it["job"] == ""):
			return it["id"]
	return 0



func _tt_build(kind: String) -> Dictionary:
	if mode == "place":
		return {"ctl": "btn_confirm"} if ghost_kind == kind else {"ctl": "btn_cancel"}
	if not st.can_afford(D.ITEMS[kind]["cost"]):
		return _tt_get(st.missing(D.ITEMS[kind]["cost"]))
	if ui.shop.visible:
		return {"ctl": "card_" + kind} if ui.shop_tab == "build" else {"ctl": "tab_build"}
	return {"ctl": "btn_shop"}



func _tt_get(res_name: String) -> Dictionary:
	if res_name == "madeira" or res_name == "pedra":
		return _tt_clear(res_name)
	if res_name == "graos" or res_name == "milho":
		return _tt_crop("trigo" if res_name == "graos" else "milho")
	return {}


func _tt_clear(res_name: String) -> Dictionary:
	if selected != 0 and st.items.has(selected) and D.ITEMS[st.items[selected]["kind"]]["cat"] == "obs" and st.items[selected]["job"] == "":
		return {"ctl": "act_limpar"}
	if not st.builder_free():
		return {}
	var best: = 0
	var best_d: = 9999.0
	for it: Dictionary in st.items.values():
		var def: Dictionary = D.ITEMS[it["kind"]]
		if def["cat"] != "obs" or it["job"] != "" or not def["yield"].has(res_name) or not st.can_afford(def["cost"]):
			continue

		var dist: float = item_pos(it).length() + (0.0 if def["cost"].is_empty() else 6.0)
		if dist < best_d:
			best_d = dist
			best = it["id"]
	return {"item": best} if best != 0 else {}


func _tt_crop(crop: String) -> Dictionary:
	var empty: = 0
	for it: Dictionary in st.items.values():
		if it["kind"] != "canteiro" or it["job"] != "":
			continue
		if st.crop_stage(it) == 2 and not ui.seeds.visible:
			return {"item": it["id"]}
		if it["crop"] == "" and empty == 0:
			empty = it["id"]
	if ui.seeds.visible:
		if armed == "":
			return {"ctl": "seed_" + crop}

		return {"item": empty} if empty != 0 else {"ctl": "btn_seeds_close"}
	return {"item": empty} if empty != 0 else {}


func _tt_harvest() -> Dictionary:
	if ui.seeds.visible:
		return {"ctl": "btn_seeds_close"}
	for it: Dictionary in st.items.values():
		if it["kind"] == "canteiro" and st.crop_stage(it) == 2:
			return {"item": it["id"]}
	return {}



func focus_on(p: Vector3) -> void :
	cam_vel = Vector3.ZERO
	create_tween().tween_property(self, "cam_target", Vector3(p.x, 0, p.z + 1.5), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)




func _tut_target() -> Dictionary:
	if ui.dlg.visible:
		return {}
	var t: = _tut_step_target()
	var c: String = t.get("ctl", "")
	if ui.shop.visible and not (c.begins_with("card_") or c.begins_with("tab_")):
		return {"ctl": "btn_shop_close"}
	if ui.market.visible and not c.begins_with("sell_"):
		return {"ctl": "btn_market_close"}
	if ui.craft.visible and not (c.begins_with("recipe_") or c == "btn_craft_take" or (t.is_empty() and st.tutorial == 12)):
		return {"ctl": "btn_craft_close"}
	if ui.decrees.visible and not c.begins_with("claim_"):
		return {"ctl": "btn_decrees_close"}
	if ui.seeds.visible and not (c.begins_with("seed_") or c == "btn_seeds_close" or (t.has("item") and armed != "")):
		return {"ctl": "btn_seeds_close"}
	return t


func _tut_step_target() -> Dictionary:
	match st.tutorial:
		0: return _tt_build("canteiro")
		1: return _tt_crop("cenoura")
		2: return _tt_harvest()
		3: return _tt_clear("madeira")
		4: return _tt_build("banca")
		5:
			var stall: = _first("banca")
			if stall == 0:
				return {}
			if ui.market.visible:
				return {"ctl": "sell_graos_10"} if st.res["graos"] >= 10 else {"ctl": "sell_graos_1"}
			return {"ctl": "act_vender"} if selected == stall else {"item": stall}
		6:
			if ui.market.visible:
				return {"ctl": "btn_market_close"}
			return _tt_build("mural")
		7:
			if not ui.decrees.visible:
				return {"ctl": "btn_decrees"}
			for i in st.decrees.size():
				if st.decree_done(st.decrees[i]):
					return {"ctl": "claim_%d" % i}
			return {}
		8:
			if ui.decrees.visible:
				return {"ctl": "btn_decrees_close"}
			return _tt_build("galinheiro")
		9:
			var coop: = _first("galinheiro")
			if coop == 0:
				return {}
			if not st.can_afford(D.ANIMALS["galinha"]["cost"]):
				return _tt_get("graos")
			return {"ctl": "act_comprar_bicho"} if selected == coop else {"item": coop}
		10:
			var coop2: = _first("galinheiro")
			if coop2 == 0:
				return {}
			var hs: Dictionary = st.house_status(coop2)
			if hs["pronto"] > 0:
				return {"item": coop2}
			if hs["fome"] > 0:
				if st.res["milho"] < 1:
					return _tt_get("milho")
				return {"ctl": "act_alimentar"} if selected == coop2 else {"item": coop2}
		11: return _tt_build("moinho")
		12:
			var mill: = _first("moinho")
			if mill == 0:
				return {}
			var mit: Dictionary = st.items[mill]
			if ui.craft.visible:
				if mit["queue"].is_empty() and mit["shelf"].is_empty():
					return {"ctl": "recipe_farinha"} if st.res["graos"] >= 10 else _tt_get("graos")
				return {"ctl": "btn_craft_take"} if not mit["shelf"].is_empty() else {}
			if not mit["shelf"].is_empty():
				return {"item": mill}
			if not mit["queue"].is_empty():
				return {}
			if st.res["graos"] < 10:
				return _tt_get("graos")
			return {"ctl": "act_produzir"} if selected == mill else {"item": mill}
	return {}



func _tutorial_pointer() -> void :
	if st.tutorial >= TUTORIAL.size() - 1 or not ui.tut.visible:
		if ui.pointer_on:
			ui.hide_pointer()
		return
	tut_target = _tut_target()
	if tut_target.has("ctl"):
		if not ui.point_at_control(tut_target["ctl"]):
			ui.hide_pointer()
	elif tut_target.has("item") and views.has(tut_target["item"]):
		var it: Dictionary = st.items[tut_target["item"]]
		var sp: = screen_of(item_pos(it))
		var vs: = get_viewport().get_visible_rect().size
		if tut_focus != it["id"] and touches.is_empty() and OS.get_environment("FARM_NOFOCUS") == "":

			tut_focus = it["id"]
			if not Rect2(vs * Vector2(0.15, 0.3), vs * Vector2(0.7, 0.45)).has_point(sp):
				focus_on(item_pos(it))
		ui.point_at(screen_of(item_pos(it) + Vector3(0, 0.8 + max(item_size(it).x, item_size(it).y) * 0.35, 0)))
	else:
		ui.hide_pointer()




const TIPS: = [
	["material", "Madeira e pedra acabam rápido. Construa uma Serraria e uma Pedreira: elas produzem sozinhas, é só coletar."], 
	["evoluir", "Palácio nível 2! Agora suas construções podem evoluir: toque numa delas e use Evoluir. Ela fica fora de uso durante a obra."], 
	["lenhador", "A Cabana do Lenhador tem um castor que limpa o mato sozinho, sem ocupar os outros castores."], 
	["mapa", "Palácio nível 3! Abra o Mapa: o Imperador tem um decreto especial para construir uma ponte."], 
	["travessia", "A ponte está aberta. Arraste a tela para o lado para atravessar, e abra bem o zoom para ver as duas ilhas."], 
	["vila", "Era da Vila! Há plantas, bichos e oficinas novas na loja, e as construções agora chegam ao nível 3."], 
]
var tips_on: = false
var tip_now: = ""

func _tip_due(id: String) -> bool:
	match id:
		"material": return st.count("serraria") + st.count("pedreira") == 0
		"evoluir": return st.palace_level() >= 2
		"lenhador": return st.palace_level() >= 2 and st.count("cabana_auto") == 0
		"mapa": return st.palace_level() >= 3 and far_offset() == Vector3.ZERO
		"travessia": return far_offset() != Vector3.ZERO
		"vila": return st.era() >= 2
	return false


func _tutorial_tick() -> void :
	if st.tutorial >= TUTORIAL.size():
		if tips_on and tip_now == "" and ui.dlg != null and not ui.dlg.visible:
			for tp: Array in TIPS:
				if not st.tips.has(tp[0]) and _tip_due(tp[0]):
					tip_now = tp[0]
					tut_shown = -3
					ui.show_tutorial(tp[1], true)
					return
		if tut_shown != -2 and tip_now == "":
			tut_shown = -2
			ui.show_tutorial("")
		return
	while st.tutorial < TUTORIAL.size() - 1 and _tut_done(st.tutorial):
		st.tutorial += 1
		dirty = true
	if tut_shown != st.tutorial and icons.ready_all:
		tut_shown = st.tutorial
		ui.show_tutorial(TUTORIAL[st.tutorial], st.tutorial == TUTORIAL.size() - 1)



func skip(sec: float) -> void :
	clock_t += sec



var sandbox: = false
var sb_base: = -1.0
var sb_real0: = 0.0
const SANDBOX_SPEED: = 10.0

func clock() -> float:
	if test_mode:
		return clock_t
	var real: = Time.get_unix_time_from_system()
	if not sandbox:
		return real
	if sb_base < 0.0:

		sb_base = max(real, st.now if st != null else real)
		sb_real0 = real
	return sb_base + (real - sb_real0) * SANDBOX_SPEED


func _sandbox_setup(fresh: bool) -> void :
	st.sandbox = true
	st.tutorial = 99
	st.tick(st.now)
	if fresh:
		st.palace()["level"] = D.PALACE.size()
		for id: String in D.ISLAND_ORDER:
			if id != "central":
				st.open_bridge(id)
		st.events.clear()


func _ready() -> void :
	test_mode = OS.get_environment("FARM_TEST") != ""
	clock_t = 1000000.0
	_setup_env()
	_load_config()
	if OS.get_environment("FARM_CLOCK") != "":
		clock_t = float(OS.get_environment("FARM_CLOCK"))
	if test_mode:
		save_path = OS.get_environment("FARM_SAVE")
	st = State.new()
	var report: = {}
	sandbox = OS.has_feature("sandbox") or OS.get_environment("FARM_SANDBOX") != ""

	var back: = Flow.take("island")
	if not back.is_empty():
		st = back["st"]
		if test_mode:
			clock_t = float(back["clock"])
		st.events.clear()
		if sandbox:
			_sandbox_setup(false)
	elif not _load():
		st.new_game(clock())
		if test_mode and OS.get_environment("FARM_TUT") == "":
			st.tutorial = 99
		if sandbox:
			_sandbox_setup(true)
	else:
		if sandbox:
			_sandbox_setup(false)
		report = st.offline_report(clock())
		st.events.clear()
	live_root = Node3D.new()
	live_root.name = "ilha_viva"
	add_child(live_root)
	island = _terrain(st)
	live_root.add_child(island)
	_apply_theme()
	_build_far()
	_build_clouds()
	_recalc_bounds()
	_setup_markers()
	_scenery()
	ui = Ui.new()
	add_child(ui)
	ui.setup(st)
	ui.picked.connect(_on_pick)
	ui.action.connect(_on_action)
	icons = Icons.new()
	add_child(icons)
	icons.done.connect( func(): ui.icons = icons.textures;ui.refresh_shop();ui.apply_icons())
	ui.animate = not test_mode
	tips_on = ( not test_mode and not sandbox) or OS.get_environment("FARM_TIPS") != ""
	icons.build.call_deferred()
	sync()

	if not back.is_empty() and not Flow.island_cam.is_empty():
		var cv: Dictionary = Flow.island_cam
		cam_yaw = float(cv["yaw"])
		cam_target = cv["target"]
		cam_dist_goal = clampf(float(cv["dist"]), DIST_MIN, dist_max())
	Flow.island_cam = {}
	_update_cam(0.0)
	set_quality(quality)
	_intro()
	booted = true
	# scripts dos minigames: compilados numa thread enquanto se joga (a vilinha e
	# os minigames abrem sem travar) e guardados para a sessão
	L.prefetch(MG.LIST.values())
	if test_mode and OS.get_environment("FARM_MG") != "":
		open_minigame.call_deferred(OS.get_environment("FARM_MG"), true, false, int(OS.get_environment("FARM_MG_LEVEL")) if OS.get_environment("FARM_MG_LEVEL") != "" else -1)
	if sandbox:
		ui.toast("VERSÃO DE TESTE: tudo liberado, estoque cheio, tempo 10x mais rápido", false)
	elif not report.is_empty():
		_welcome_back(report)



func _setup_env() -> void :
	var sky_mat: = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.5, 0.95)
	sky_mat.sky_horizon_color = Color(0.72, 0.9, 1.0)
	sky_mat.ground_horizon_color = Color(0.72, 0.9, 1.0)
	sky_mat.ground_bottom_color = Color(0.45, 0.72, 0.98)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_curve = 0.06
	var sky: = Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.95)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.06
	var we: = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 20, 0)
	sun.light_color = Color(1.0, 0.95, 0.84)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 90.0
	sun.shadow_bias = 0.05
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 26.0
	cam.near = 1.0
	cam.far = 300.0
	add_child(cam)



func set_quality(q: int) -> void :
	quality = clampi(q, 0, QUALITY.size() - 1)
	var c: Dictionary = QUALITY[quality]
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	RenderingServer.directional_shadow_atlas_set_size(c["shadow"], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(c["soft"])
	sun.directional_shadow_mode = c["splits"]
	_apply_quality()
	if ui:
		ui.set_perf(fps_now, _quality_label())





var q_drop: = 0
func _apply_quality() -> void :
	var c: Dictionary = QUALITY[quality]
	var lo: Dictionary = QUALITY[maxi(0, quality - 1)] if q_drop > 0 else c
	var vp: = get_viewport()
	var short: = float(mini(vp.get_window().size.x, vp.get_window().size.y)) if vp.get_window() else 720.0
	var base: = minf(float(c["scale"]), float(c["px"]) / maxf(short, 1.0))
	vp.scaling_3d_scale = base * scale_extra * dyn_scale * (TRAVEL_SCALE if q_drop == 2 else 1.0)
	vp.msaa_3d = lo["msaa"]
	env.glow_enabled = lo["glow"]
	sun.directional_shadow_max_distance = TRAVEL_SHADOW if q_drop == 2 else (90.0 if quality == 2 else 75.0)


func _quality_label() -> String:
	return ("Auto: " if quality_auto else "") + QUALITY[quality]["name"]


func _load_config() -> void :

	quality = 1 if OS.has_feature("mobile") else 2
	if test_mode:
		quality = 2
		quality_auto = false
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://config.json")) if FileAccess.file_exists("user://config.json") else null
	if typeof(parsed) == TYPE_DICTIONARY:
		quality = int(parsed.get("quality", quality))
		quality_auto = bool(parsed.get("auto", true))
		scale_extra = clampf(float(parsed.get("scale_extra", 1.0)), 0.6, 1.0)


func _save_config() -> void :
	if test_mode:
		return
	var f: = FileAccess.open("user://config.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"quality": quality, "auto": quality_auto, "scale_extra": scale_extra}))






const LOD_AWAKE: = 60.0
const ANIM_AWAKE: = 90.0
const SHADOW_OFF: = 60.0
const TRAVEL_SCALE: = 0.85
const TRAVEL_SHADOW: = 45.0
const LOD_EVERY: = 0.2
const CROP_END: = 130.0
var lod_t: = 0.0


func _lod_tick(d: float, force: = false) -> void :
	lod_t += d
	if lod_t < LOD_EVERY and not force:
		return
	lod_t = 0.0

	if cam_dist > SHADOW_OFF + 2.0:
		sun.shadow_enabled = false
	elif cam_dist < SHADOW_OFF - 2.0:
		sun.shadow_enabled = true
	var flat: = Vector2(cam_target.x, cam_target.z)
	var transit: = fly_goal != Vector3.INF or ( not fars.is_empty() and flat.length() > bounds + 1.0)
	var drop: = 2 if transit else (1 if cam_dist > SHADOW_OFF else 0)
	if drop != q_drop:
		q_drop = drop
		_apply_quality()
	var eye: = cam.global_position
	var planes: = cam.get_frustum()
	var vp: = get_viewport()
	var now: = Time.get_ticks_msec()

	var pre_node: Node3D = pre["node"] if not pre.is_empty() and pre["done"] else null
	for id: String in fars:
		var fnode: Node3D = fars[id]
		if pre_node != null and pre["id"] == id and fnode != pre_node:
			continue
		var r: float = far_bounds_of.get(id, BOUNDS) + ISLAND_DEPTH + 4.0
		var c: = fnode.position + Vector3(0, -3.0, 0)
		fnode.visible = _in_view(planes, c, r) and eye.distance_to(c) - r < cam.far
	if pre_node != null and not fars.values().has(pre_node):
		var r2: float = far_bounds_of.get(pre["id"], BOUNDS) + ISLAND_DEPTH + 4.0
		pre_node.visible = _in_view(planes, pre_node.position + Vector3(0, -3.0, 0), r2)
	for n: Node in get_tree().get_nodes_in_group("lod_critter"):
		var c: = n as Node3D
		var p: = c.global_position
		c.set_awake(now < int(c.lod_wake_ms) or (c.is_visible_in_tree() and eye.distance_to(p) < LOD_AWAKE and _in_view(planes, p, 2.0)))
	for n: Node in get_tree().get_nodes_in_group("anim"):
		var a: = n as Node3D
		if a.get_viewport() != vp:
			continue
		var p2: = a.global_position
		var on: = eye.distance_to(p2) < ANIM_AWAKE and _in_view(planes, p2, 4.0)
		if a.is_processing() != on:
			a.set_process(on)


static func _in_view(planes: Array, p: Vector3, r: float) -> bool:
	for pl: Plane in planes:
		if pl.distance_to(p) > r:
			return false
	return true



func _farm_critter(c: Node3D) -> void :
	c.lite = true
	c.add_to_group("lod_critter")



# Resolução dinâmica (Fase 7, só no modo Auto): mede o tempo de GPU do quadro e,
# se passar do orçamento de 60 qps, baixa a resolução 3D em passos de 5% (até
# DYN_MIN); com folga, sobe de volta. Não é salvo. GPU que não informa o tempo
# (0) fica de fora, e com o 3D desligado (minigame) não mexe.
const DYN_MIN: = 0.8
const GPU_HIGH_MS: = 14.0
const GPU_LOW_MS: = 9.5
var dyn_scale: = 1.0
var gpu_acc: = 0.0
var gpu_n: = 0
var gpu_on: = false


func _dyn_res_tick() -> void :
	var vp: = get_viewport()
	if not quality_auto and dyn_scale != 1.0:
		dyn_scale = 1.0
		_apply_quality()
	if not quality_auto or vp.disable_3d or Flow.busy:
		gpu_acc = 0.0
		gpu_n = 0
		return
	if not gpu_on:
		gpu_on = true
		RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
		return
	gpu_acc += RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
	gpu_n += 1


func _dyn_res_window() -> void :
	if gpu_n < 30:
		return
	var gpu_ms: = gpu_acc / gpu_n
	gpu_acc = 0.0
	gpu_n = 0
	if gpu_ms <= 0.0:
		return
	var want: = dyn_scale
	if gpu_ms > GPU_HIGH_MS:
		want = maxf(DYN_MIN, dyn_scale - 0.05)
	elif gpu_ms < GPU_LOW_MS:
		want = minf(1.0, dyn_scale + 0.05)
	if not is_equal_approx(want, dyn_scale):
		dyn_scale = want
		_apply_quality()


func _perf_tick(d: float) -> void :
	fps_t += d
	fps_n += 1
	_dyn_res_tick()
	if fps_t < 2.0:
		return
	fps_now = fps_n / fps_t
	fps_t = 0.0
	fps_n = 0
	ui.set_perf(fps_now, _quality_label())
	# minigame aberto (3D desligado) não conta: lentidão de um jogo 2D não deve
	# baixar a qualidade da ilha para sempre
	if not quality_auto or not booted or get_viewport().disable_3d:
		fps_low = 0
		return
	_dyn_res_window()
	fps_low = fps_low + 1 if fps_now < 27.0 else 0
	if fps_low >= 2:
		fps_low = 0
		if quality > 0:
			set_quality(quality - 1)
		elif scale_extra > 0.6:
			scale_extra = max(0.6, scale_extra - 0.15)
			set_quality(0)
		_save_config()



func cloud_mat() -> ShaderMaterial:
	return L.mat(theme()["cloud"], {"emit": 0.5, "rim": 0.25, "grad": 0.28, "wind": 0.03})



func theme() -> Dictionary:
	return D.ISLANDS[st.island]["theme"]


var theme_nodes: Array = []
func _apply_theme() -> void :
	_apply_light()
	for n: Node in theme_nodes:
		n.free()
	theme_nodes.clear()
	var pud: = _puddles(live_root)
	if pud != null:
		theme_nodes.append(pud)


func _apply_light() -> void :
	var th: = theme()
	env.ambient_light_color = th["ambient"]
	sun.light_color = th["sun"]
	var sky: = env.sky.sky_material as ProceduralSkyMaterial
	sky.sky_top_color = th["sky_top"]
	sky.sky_horizon_color = th["sky_horizon"]
	sky.ground_horizon_color = th["sky_horizon"]



func _puddles(parent: Node) -> Node:
	var th: = theme()
	var count: int = th.get("puddles", 0)
	if count <= 0:
		return null
	var r: = RandomNumberGenerator.new()
	r.seed = D.ISLANDS[st.island]["seed"] * 131 + 7
	var cells: Array = st.all_land.keys()
	var xf: Array = []
	for i in count:
		var c: Vector2i = cells[r.randi() % cells.size()]
		var sc: = r.randf_range(0.7, 1.5)
		xf.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(sc * r.randf_range(0.8, 1.4), 0.03, sc)), Island.cell_center(c.x + 0.5, c.y + 0.5) + Vector3(0, 0.012, 0)))
	var mm: = L.multimesh(parent, L.sph(1.0, 12), L.mat(th["puddle"], {"gloss": 1.0, "rim": 0.3}), xf)
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm.name = "pocas"
	return mm




func _build_clouds(parent: Node3D = null) -> void :
	var live: = parent == null
	if live:
		parent = live_root
	var r: = RandomNumberGenerator.new()
	r.seed = 311
	_spots = _bridge_spots()
	var per: = {}
	for c: Vector2i in st.all_land:
		var reg: int = st.all_land[c]
		if reg == 0 or st.opened.has(reg) or posmod(c.x, 2) != 0 or posmod(c.y, 2) != 0:
			continue
		if not per.has(reg):
			per[reg] = []
		var p: = Island.cell_center(c.x + 1.0, c.y + 1.0) + Vector3(r.randf_range(-0.5, 0.5), r.randf_range(0.7, 1.5), r.randf_range(-0.5, 0.5))
		var sc: = r.randf_range(1.5, 2.2)
		if _near_bridge(p, 3.2):
			continue
		per[reg].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(sc, sc * 0.6, sc)), p))
	_spots = []
	for reg: int in per:
		var mm: = L.multimesh(parent, L.sph(1.0, 8), cloud_mat(), per[reg])
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mm.name = "nuvens_%d" % reg
		if live:
			cloud_nodes[reg] = mm
	if live:
		_build_sea()





func _build_sea() -> void :
	var sea: Array = []
	var ids: Array = [st.island]
	var centers: Array = [Vector3.ZERO]
	for id: String in neighbors():
		if st.islands.has(id):
			ids.append(id)
			centers.append(neighbor_offset(id))
	_spots = _bridge_spots()
	for k in ids.size():
		var r: = RandomNumberGenerator.new()
		r.seed = 977 + int(D.ISLANDS[ids[k]]["seed"]) * 7919
		for i in 140:
			var a: = r.randf() * TAU
			var rad: = r.randf_range(31.0, 62.0)
			var sc: = r.randf_range(3.0, 6.0)
			var rot: = r.randf() * TAU
			var y: = r.randf_range(-4.0, -0.5)
			var sp: Vector3 = Vector3(cos(a) * rad, 0, sin(a) * rad) + centers[k]
			if _near_bridge(sp, 7.0):
				continue
			var clear: = true
			for c: Vector3 in centers:
				if (sp - c).length() < 31.0:
					clear = false
					break
			if clear:
				sea.append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(sc, sc * 0.5, sc)), Vector3(sp.x, y, sp.z)))
	_spots = []
	# Fase 7: o mar (~1300 nuvens, 48 mil triângulos) em quadrados de 40 m, um
	# MultiMesh cada: inteiro, nunca saía da tela e era desenhado todo sempre
	var sea_root: = Node3D.new()
	sea_root.name = "mar_de_nuvens"
	add_child(sea_root)
	for mm: MultiMeshInstance3D in L.multimesh_split(sea_root, L.sph(1.0, 6), cloud_mat(), sea, L.cell_grid(40.0)):
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF



var _spots: Array = []
func _bridge_spots() -> Array:
	var out: = []
	for id: String in neighbors():
		var spot: = bridge_spot_to(id)
		out.append([spot["pos"], Vector3(sin(spot["yaw"]), 0, cos(spot["yaw"]))])
	return out



func _near_bridge(p: Vector3, dist: float) -> bool:
	for sp: Array in (_spots if not _spots.is_empty() else _bridge_spots()):
		var a: Vector3 = sp[0]
		var dirv: Vector3 = sp[1]
		var t: float = clamp((p - a).dot(dirv), 0.0, GAP)
		var q: = a + dirv * t
		if Vector2(p.x - q.x, p.z - q.z).length() < dist:
			return true
	return false


func _rebuild_clouds() -> void :
	for reg: int in cloud_nodes:
		cloud_nodes[reg].free()
	cloud_nodes.clear()
	var sea: = get_node_or_null("mar_de_nuvens")
	if sea != null:
		sea.free()
	_build_clouds()


func _recalc_bounds() -> void :
	var far: = 0.0
	var far0: = 0.0
	for c: Vector2i in st.all_land:
		var d: = Island.cell_center(c.x + 0.5, c.y + 0.5).length()
		if st.all_land[c] == 0:
			far0 = max(far0, d)
		if st.land.has(c):
			far = max(far, d)
	bounds0 = far0
	bounds = far


func dist_max() -> float:

	var d: float = DIST_MAX + max(0.0, bounds - bounds0) * 2.6 + (GAP * 1.9 if not fars.is_empty() else 0.0)
	if fars.is_empty() or cam == null:
		return d



	var dir: = cam_dir()
	var hz: = cos(PITCH)
	var m: float = - (cam_target.dot(dir)) - bounds * hz - ISLAND_DEPTH
	for id: String in fars:
		m = min(m, (neighbor_offset(id) - cam_target).dot(dir) - float(far_bounds_of.get(id, BOUNDS)) * hz - ISLAND_DEPTH)
	return clampf(cam.far - 6.0 + m, DIST_MAX, d)


func region_center(region: int) -> Vector3:
	var sum: = Vector3.ZERO
	var cells: Array = st.region_cells(region)
	for c: Vector2i in cells:
		sum += Island.cell_center(c.x + 0.5, c.y + 0.5)
	return sum / max(1, cells.size())


func select_region(region: int) -> void :
	select(0)
	_disarm()
	sel_region = region
	var cost: Dictionary = st.region_cost()
	var can: bool = st.region_reachable(region)
	var info: = "Abrir libera espaço novo, com árvores e pedras para limpar." if can else "Abra antes uma faixa vizinha a esta."
	ui.show_ctx("Terra sob nuvens", info, [["abrir_faixa", "Abrir · %s" % _cost_text(cost), Ui.GREEN, can]])


func _open_region_fx(region: int) -> void :
	if cloud_nodes.has(region):
		var n: MultiMeshInstance3D = cloud_nodes[region]
		cloud_nodes.erase(region)
		hl_on.erase(n)
		set_highlight(n, HL_YELLOW, 0.0)

		var tw: = create_tween().set_parallel()
		tw.tween_property(n, "position:y", 7.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "transparency", 1.0, 1.3)
		tw.chain().tween_callback(n.queue_free)
	var c: = region_center(region)
	for k in 5:
		_confetti(c + Vector3(cos(k * 1.3) * 3.0, 0.5, sin(k * 1.3) * 3.0))
	_recalc_bounds()
	ui.toast("Terra nova aberta!", false)
	focus_on(c)


func _scenery() -> void :
	var r: = RandomNumberGenerator.new()
	r.seed = 99
	for i in 12:
		var a: = TAU * i / 12.0 + r.randf() * 0.4
		var rad: = r.randf_range(46.0, 70.0)
		var cl: = Props.cloud(i)
		cl.position = Vector3(cos(a) * rad, r.randf_range(-12.0, -5.0), sin(a) * rad)
		cl.scale = Vector3.ONE * r.randf_range(1.2, 2.6)
		add_child(cl)
		L.bake(cl)


func _setup_markers() -> void :
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 0.45)
	plate_ok = m.duplicate()
	plate_ok.albedo_color = Color(0.35, 1.0, 0.4, 0.55)
	plate_bad = m.duplicate()
	plate_bad.albedo_color = Color(1.0, 0.25, 0.2, 0.6)
	sel_ring = MeshInstance3D.new()
	sel_ring.mesh = L.rbox(Vector3(1, 0.04, 1), 0.02)
	sel_ring.material_override = m
	sel_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sel_ring.visible = false
	add_child(sel_ring)
	name_tag = Label3D.new()
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_tag.font = font(800)
	name_tag.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	name_tag.font_size = 72
	name_tag.outline_size = 22
	name_tag.pixel_size = 0.008
	name_tag.modulate = Color(1, 0.98, 0.9)
	name_tag.outline_modulate = Color(0.2, 0.1, 0.08)
	name_tag.no_depth_test = true
	name_tag.fixed_size = false
	name_tag.visible = false
	add_child(name_tag)


static func font(weight: int) -> Font:
	return L.font(weight)



func item_size(it: Dictionary) -> Vector2i:
	return st.size_of(it["kind"], it["rot"])


func item_pos(it: Dictionary) -> Vector3:
	return Island.footprint_center(it["x"], it["y"], item_size(it))


func _sig(it: Dictionary) -> String:
	return "%s|%d|%s|%d|%s|%d|%d|%d" % [it["kind"], it["rot"], it["job"], it["level"], it["crop"], st.crop_stage(it), _fence_mask(it), st.era()]



func _fence_mask(it: Dictionary) -> int:
	if it["kind"] != "cerca":
		return 0
	var mask: = 0
	var dirs: = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for i in 4:
		var n: int = st.item_at(Vector2i(it["x"], it["y"]) + dirs[i])
		if n != 0 and st.items[n]["kind"] == "cerca":
			mask |= 1 << i
	return mask


func sync() -> void :
	for id: int in views.keys():
		if not st.items.has(id):
			_remove_view(id)
	for id: int in st.items:
		var it: Dictionary = st.items[id]
		var s: = _sig(it)
		if not views.has(id):
			var holder: = Node3D.new()
			live_root.add_child(holder)
			views[id] = holder
			sigs[id] = ""
			if booted:
				_pop(holder)
		var v: Node3D = views[id]
		if not (mode == "move" and id == ghost_id):
			v.position = item_pos(it)
		if sigs[id] != s:
			sigs[id] = s
			_rebuild(v, it)
	_sync_beavers()
	_sync_animals()
	_sync_bridge()


func _rebuild(v: Node3D, it: Dictionary) -> void :
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()
	var model: Node3D
	if it["job"] == "build":

		var sz: = item_size(it)
		model = mold("site|%d|%d" % [sz.x, sz.y], func() -> Node3D: return Models.site(sz))
		model.set_meta("site", true)
	else:
		var kind: String = it["kind"]
		var lvl: int = it["level"]
		var mask: = _fence_mask(it)
		var era: int = st.era()
		model = mold("%s|%d|%d|%d" % [kind, lvl, mask, era], func() -> Node3D: return Models.make(kind, lvl, mask, era))
		model.rotation.y = 0.0 if it["kind"] == "cerca" else - it["rot"] * PI / 2.0
	v.add_child(model)
	if it["kind"] == "canteiro" and it["crop"] != "" and it["job"] == "":
		var stage: int = st.crop_stage(it)
		var crop: String = it["crop"]
		v.add_child(mold("crop|%s|%d" % [crop, stage], func() -> Node3D: return Models.crop(crop, stage)))
		if stage == 2:

			var out: Dictionary = D.CROPS[it["crop"]]["out"]
			var mark: = Props.anim(v, Vector3(0, 2.75 if D.CROPS[crop]["look"]["form"] == "arvore" else 1.9, 0), "bob", 4.0, 0.12)
			mark.name = "ripe"
			var res_name: String = out.keys()[0]

			var ball: = L.part(mark, L.sph(0.22, 12), L.mat(Ui.RES_COLOR[res_name], {"gloss": 0.8, "rim": 0.6, "emit": 0.25}), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.45))
			ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if it["job"] == "upgrade":
		var sz2: = item_size(it)
		var sc: = mold("site|%d|%d" % [sz2.x, sz2.y], func() -> Node3D: return Models.site(sz2))
		sc.scale = Vector3(1.0, 1.6, 1.0)
		v.add_child(sc)
	if it["kind"] == "palacio":
		var emp: = Chicken.new()
		emp.emperor = true
		emp.position = Models.throne(it["level"])
		emp.scale = Vector3.ONE * 0.8
		emp.bubble_scale = 1.7
		_farm_critter(emp)
		model.add_child(emp)
	if it["job"] != "":
		var tl: = Label3D.new()
		tl.name = "timer"
		tl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tl.font = font(800)
		tl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tl.font_size = 64
		tl.outline_size = 20
		tl.pixel_size = 0.008
		tl.modulate = Color(1, 0.95, 0.6)
		tl.outline_modulate = Color(0.2, 0.1, 0.08)
		tl.no_depth_test = true
		tl.position = Vector3(0, 1.6 + max(item_size(it).x, item_size(it).y) * 0.5, 0)
		v.add_child(tl)



func set_highlight(n: Node3D, color: Color, strength: float) -> void :
	for mi: Node in n.find_children("*", "GeometryInstance3D", true, false):
		var g: = mi as GeometryInstance3D
		g.set_instance_shader_parameter("hl", strength)
		g.set_instance_shader_parameter("hl_color", color)
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).set_instance_shader_parameter("hl", strength)
		(n as GeometryInstance3D).set_instance_shader_parameter("hl_color", color)






func _update_highlights(d: float) -> void :
	hl_t += d
	var want: = {}
	var pulse: = 0.5 + 0.5 * sin(hl_t * 7.0)
	for id: int in st.items:
		if st.items[id]["job"] != "" and views.has(id):
			want[views[id]] = [HL_YELLOW, 0.12 + 0.22 * pulse]
	if selected != 0 and views.has(selected):
		want[views[selected]] = [HL_YELLOW, 0.2]
	if sel_region != 0 and cloud_nodes.has(sel_region):
		want[cloud_nodes[sel_region]] = [HL_YELLOW, 0.6 + 0.25 * pulse]
	if ghost != null and is_instance_valid(ghost):
		want[ghost] = [HL_YELLOW if ghost_valid() else HL_RED, 0.45 + 0.4 * pulse]
	for n: Node3D in hl_on.keys():
		if not is_instance_valid(n):
			hl_on.erase(n)
		elif not want.has(n):
			set_highlight(n, HL_YELLOW, 0.0)
			hl_on.erase(n)
	for n: Node3D in want:
		set_highlight(n, want[n][0], want[n][1])
		hl_on[n] = true




func mold(key: String, builder: Callable) -> Node3D:
	return _mold_tpl(key, builder).duplicate()



func _mold_tpl(key: String, builder: Callable) -> Node3D:
	if not molds.has(key):
		var m: Node3D = builder.call()
		L.bake(m)


		var parts: = key.split("|")
		var crop_ns: bool = parts[0] == "crop" and D.CROPS[parts[1]]["look"]["form"] != "arvore"
		L.lod_tag(m, crop_ns, CROP_END if parts[0] == "crop" else 0.0)
		molds[key] = m
	return molds[key]


func _exit_tree() -> void :
	# os moldes (e o cache de maquete, que aponta para as malhas deles) ficam
	# para a próxima ilha; são puros (dependem só da chave)
	pass


static func fmt_time(sec: float) -> String:
	var t: = int(ceil(max(sec, 0.0)))
	if t >= 3600:
		return "%dh %02dmin" % [int(t / 3600.0), int((t % 3600) / 60.0)]
	return "%d:%02d" % [int(t / 60.0), t % 60]


func _update_timers() -> void :
	for id: int in st.items:
		var it: Dictionary = st.items[id]
		if it["job"] == "" or not views.has(id):
			continue
		var tl: = views[id].get_node_or_null("timer") as Label3D
		if tl:
			tl.text = fmt_time(it["job_end"] - st.now)



func home_point(home_id: int) -> Vector3:
	var it: Dictionary = st.items[home_id]
	var s: = item_size(it)

	var front: = Vector3(0, 0, s.y * 0.5 + 1.2).rotated(Vector3.UP, - it["rot"] * PI / 2.0)
	return item_pos(it) + front


var waking: = false
var wake_left: = 999
var wake_pending: = false


var to_free: Array = []


func _wake_tick() -> void :
	wake_left = 1
	wake_pending = false
	_sync_beavers()
	_sync_animals()
	if not wake_pending:
		waking = false
		wake_left = 999


func _sync_animals() -> void :
	var alive: = {}
	for a: Dictionary in st.animals:
		alive[a["id"]] = true
		if not st.items.has(a["home"]):
			continue
		var hp: = home_point(a["home"])
		if not critters.has(a["id"]):

			if wake_left <= 0:
				wake_pending = true
				continue
			wake_left -= 1
			var c: Node3D
			if D.ANIMALS[a["kind"]].has("look"):

				c = Beast.new()
				c.look = D.ANIMALS[a["kind"]]["look"]
			elif a["kind"] == "galinha":
				c = Chicken.new()
				c.calm = true
			else:
				c = Cow.new()
			c.bubble_scale = 1.5
			c.scale = Vector3.ONE * (0.72 if a["kind"] == "vaca" else (0.8 if a["kind"] == "galinha" else 0.9))
			c.home = hp
			c.home_r = 3.2
			c.nav = _nav
			c.position = free_point_near(hp)
			c.rotation.y = randf() * TAU
			_farm_critter(c)
			add_child(c)
			critters[a["id"]] = c
			if booted:
				_pop(c)
				_dust(c.position)
		var cr: Node3D = critters[a["id"]]
		if cr.home.distance_to(hp) > 0.01:

			cr.home = hp
			cr.position = free_point_near(hp)
			_pop(cr)
	for id: int in critters.keys():
		if not alive.has(id):
			critters[id].queue_free()
			critters.erase(id)
	_sync_helpers()
	_sync_geese()



func helper_home(kind: String) -> Vector3:
	var want: Array = ["silo", "celeiro"] if D.HELPERS[kind]["near"] == "armazem" else []
	if want.is_empty():
		for k: String in D.ANIMALS:
			want.append(D.ANIMALS[k]["home"])
	var best: = 0
	for it: Dictionary in st.items.values():
		if it["kind"] in want and it["job"] == "" and (best == 0 or it["id"] < best):
			best = it["id"]
	return home_point(best if best != 0 else st.centre()["id"])


func _sync_helpers() -> void :

	if st.island != "central":
		for kind: String in helpers.keys():
			helpers[kind].queue_free()
		helpers.clear()
		return
	for kind: String in st.helpers:
		var hp: = helper_home(kind)
		if not helpers.has(kind):
			var c: = Beast.new()
			c.look = D.HELPERS[kind]["look"]
			c.bubble_scale = 1.5
			c.scale = Vector3.ONE * 0.9
			c.home = hp
			c.home_r = 5.0
			c.nav = _nav
			c.position = free_point_near(hp)
			c.rotation.y = randf() * TAU
			_farm_critter(c)
			add_child(c)
			helpers[kind] = c
			if booted:
				_pop(c)
				_dust(c.position)
		helpers[kind].home = hp
	for kind: String in helpers.keys():
		if not st.helpers.has(kind):
			helpers[kind].queue_free()
			helpers.erase(kind)


func cell_blocked(p: Vector3) -> bool:
	var c: = Island.world_to_cell(p)
	if not st.land.has(c):
		return true
	var id: int = st.item_at(c)
	return id != 0 and not D.ITEMS[st.items[id]["kind"]].get("flat", false)


func free_point_near(p: Vector3) -> Vector3:
	for r in 20:
		for i in 8:
			var a: = TAU * i / 8.0 + r * 0.7
			var q: = p + Vector3(cos(a), 0, sin(a)) * (r * 0.45)
			if not cell_blocked(q):
				return q
	return p



func _nav(c: Node3D) -> Vector3:


	var start: Vector3 = c.position
	start.y = 0
	var escaping: = cell_blocked(start)
	for i in 14:
		var a: = randf() * TAU
		var r: float = sqrt(randf()) * c.home_r
		var q: Vector3 = c.home + Vector3(cos(a) * r, 0, sin(a) * r)
		if cell_blocked(q):
			continue
		var from: Vector3 = c.position
		from.y = 0
		var steps: int = int(from.distance_to(q) / 0.12) + 1
		var clear: = true
		for k in range(1, steps + 1):
			if not escaping and cell_blocked(from.lerp(q, float(k) / steps)):
				clear = false
				break
		if clear:
			return q
	var stay: Vector3 = c.position
	stay.y = 0
	return stay


func _sync_geese() -> void :
	var pal: Dictionary = st.palace()
	if pal.is_empty():

		for gs: Node3D in geese:
			gs.queue_free()
		geese.clear()
		return
	var center: = item_pos(pal)
	if geese.is_empty():
		for i in 3:
			var gs: = Goose.new()
			gs.idx = i * 2
			gs.leader = i == 0
			gs.radius = 3.6
			gs.center = center
			gs.bubble_scale = 1.4
			gs.scale = Vector3.ONE * 0.72
			gs.timer = 9999.0
			_farm_critter(gs)
			add_child(gs)
			geese.append(gs)
	if not (mode == "move" and ghost_id == pal["id"]):
		for gs: Node3D in geese:
			gs.center = center


func _update_geese(d: float) -> void :
	for gs: Node3D in geese:
		var flat: = gs.position
		flat.y = 0
		var id: int = st.item_at(Island.world_to_cell(flat))
		var over: bool = id != 0 and st.items[id]["kind"] != "palacio" and not D.ITEMS[st.items[id]["kind"]].get("flat", false)
		var goal: = 0.0
		if over:
			goal = 1.3 if D.ITEMS[st.items[id]["kind"]]["cat"] != "decor" else 0.8
		gs.lift = lerp(gs.lift, goal, min(1.0, d * 9.0))


func _update_marks() -> void :
	var new_marks: = 0
	for id: int in marks.keys():
		if not st.items.has(id):
			marks[id]["node"].queue_free()
			marks.erase(id)
	for id: int in st.items:
		var it: Dictionary = st.items[id]
		var is_shop: bool = st.is_workshop(it["kind"])
		var mk: Dictionary = D.ITEMS[it["kind"]].get("makes", {})
		if not is_shop and mk.is_empty() and not D.ANIMALS.values().any( func(a: Dictionary) -> bool: return a["home"] == it["kind"]):
			continue
		var key: = ""
		if not mk.is_empty():

			if st.makes_ready(it) * 2 >= mk["hold"]:
				key = "feito:" + mk["res"]
		elif is_shop:
			if not it["shelf"].is_empty():
				key = "feito:" + it["shelf"][0]
		elif it["job"] == "":
			var hs: Dictionary = st.house_status(id)
			if hs["pronto"] > 0:
				key = "pronto"
			elif hs["fome"] > 0:
				key = "fome"
			elif hs["fome"] + hs["produzindo"] + hs["pronto"] == 0:
				key = "vazio"
		var cur: String = marks[id]["key"] if marks.has(id) else ""
		if cur != key:

			if cur == "" and waking:
				if new_marks >= 4:
					continue
				new_marks += 1
			if marks.has(id):
				marks[id]["node"].queue_free()
				marks.erase(id)
			if key != "":
				var kind: = _animal_of(it["kind"])
				var made: = key.begins_with("feito:")
				var holder: = Props.anim(self, Vector3.ZERO, "bob", 4.0 if (key == "pronto" or made) else 2.2, 0.14)
				holder.name = "mark_" + ("feito" if made else key)
				if made:

					var done_icon: Node3D = Models.product(key.substr(6))
					done_icon.scale = Vector3.ONE * 1.7
					holder.add_child(done_icon)
				elif key != "vazio":
					var prod: String = D.ANIMALS[kind]["out"].keys()[0] if key == "pronto" else D.ANIMALS[kind]["feed"].keys()[0]
					var icon: Node3D = Models.product(prod)
					icon.scale = Vector3.ONE * (1.6 if key == "pronto" else 1.1)
					holder.add_child(icon)
				if key == "fome" or key == "vazio":

					var q: = Label3D.new()
					q.text = "?" if key == "fome" else "+"
					q.font = font(800)
					q.font_size = 96
					q.outline_size = 26
					q.pixel_size = 0.009
					q.billboard = BaseMaterial3D.BILLBOARD_ENABLED
					q.no_depth_test = true
					q.modulate = Color(1, 0.9, 0.5) if key == "fome" else Color(0.6, 1.0, 0.5)
					q.outline_modulate = Color(0.2, 0.1, 0.08)
					q.position = Vector3(0.55, 0.25, 0) if key == "fome" else Vector3.ZERO
					holder.add_child(q)
				marks[id] = {"node": holder, "key": key}
		if marks.has(id) and not (mode == "move" and ghost_id == id):
			var n: Node3D = marks[id]["node"]
			n.base_pos = item_pos(it) + Vector3(0, 2.9, 0)
			n.position.x = n.base_pos.x
			n.position.z = n.base_pos.z


func _animal_of(home_kind: String) -> String:
	for k: String in D.ANIMALS:
		if D.ANIMALS[k]["home"] == home_kind:
			return k
	return ""


func _poke_at(pos: Vector2) -> bool:
	var best: Node3D = null
	var best_d: = 42.0
	for c: Node3D in critters.values() + geese + beavers.values():
		var wp: = c.global_position + Vector3(0, 0.45, 0)
		if cam.is_position_behind(wp) or cam.global_position.distance_to(wp) > Critter.LOD_ALL_END:
			continue
		var d: = screen_of(wp).distance_to(pos)
		if d < best_d:
			best_d = d
			best = c
	if best:

		best.lod_wake_ms = Time.get_ticks_msec() + 4000
		best.set_awake(true)
		best.poke()
		return true
	return false



func _sync_beavers() -> void :

	for id: int in st.items:
		var it: Dictionary = st.items[id]
		if (it["kind"] == "cabana" or D.ITEMS[it["kind"]].has("auto")) and it["job"] != "build" and not beavers.has(id):

			if waking and wake_left <= 0:
				wake_pending = true
				continue
			if waking:
				wake_left -= 1
			var b: = Beaver.new()
			_farm_critter(b)
			add_child(b)
			b.position = item_pos(it) + Vector3(0.2, 0, 1.3)
			beavers[id] = b
	for id: int in beavers.keys():
		if not st.items.has(id):
			beavers[id].queue_free()
			beavers.erase(id)
			beaver_job.erase(id)
			continue
		if not (mode == "move" and ghost_id == id):
			beavers[id].base = item_pos(st.items[id]) + Vector3(0.2, 0, 1.3)
			if beavers[id].state == "idle":
				beavers[id].position = beavers[id].base

	for cab: int in beaver_job.keys():
		var job_id: int = beaver_job[cab]
		if not st.items.has(job_id) or st.items[job_id]["job"] == "":
			beaver_job.erase(cab)
			if beavers.has(cab):
				beavers[cab].send_home()

	var taken: = beaver_job.values()
	for id: int in st.items:
		var it: Dictionary = st.items[id]
		if it["job"] == "" or id in taken:
			continue
		if it["by"] != 0:

			var own: int = it["by"]
			if beavers.has(own) and not beaver_job.has(own):
				beaver_job[own] = id
				beavers[own].send_to(item_pos(it) + Vector3( - item_size(it).x * 0.5 + 0.3, 0, item_size(it).y * 0.5 + 0.35), Vector3(0.3, 0, -1))
			continue
		for cab: int in beavers:
			if D.ITEMS[st.items[cab]["kind"]].has("auto"):
				continue
			if not beaver_job.has(cab):
				beaver_job[cab] = id
				var s: = item_size(it)
				var c: = item_pos(it)
				beavers[cab].send_to(c + Vector3( - s.x * 0.5 + 0.3, 0, s.y * 0.5 + 0.35), Vector3(0.3, 0, -1))
				break


func _remove_view(id: int) -> void :
	var v: Node3D = views[id]
	views.erase(id)
	sigs.erase(id)
	var tw: = create_tween()
	tw.tween_property(v, "scale", Vector3.ONE * 0.01, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(v.queue_free)



func _intro() -> void :
	for id: int in views:
		var v: Node3D = views[id]
		v.scale = Vector3.ONE * 0.01
		var tw: = create_tween()
		tw.tween_interval(0.15 + Vector2(v.position.x, v.position.z).length() * 0.06)
		tw.tween_property(v, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _pop(v: Node3D) -> void :
	v.scale = Vector3.ONE * 0.2
	create_tween().tween_property(v, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _boing(v: Node3D) -> void :
	var tw: = create_tween()
	tw.tween_property(v, "scale", Vector3(1.18, 0.8, 1.18), 0.08)
	tw.tween_property(v, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)



func select(id: int) -> void :
	sel_region = 0
	selected = id
	if id == 0 or not st.items.has(id):
		selected = 0
		sel_ring.visible = false
		name_tag.visible = false
		if ui:
			ui.hide_ctx()
		return
	var it: Dictionary = st.items[id]
	var s: = item_size(it)
	sel_ring.visible = false
	sel_ring.position = item_pos(it) + Vector3(0, 0.03, 0)
	sel_ring.scale = Vector3(s.x, 1, s.y)
	name_tag.text = D.ITEMS[it["kind"]]["name"]
	name_tag.position = item_pos(it) + Vector3(0, 2.2 + max(s.x, s.y) * 0.55, 0)
	name_tag.visible = true
	name_tag.scale = Vector3.ONE * 0.3
	create_tween().tween_property(name_tag, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_boing(views[id])
	_show_ctx()


func _show_ctx() -> void :
	if selected == 0 or not st.items.has(selected):
		selected = 0
		ui.hide_ctx()
		return
	var it: Dictionary = st.items[selected]
	var def: Dictionary = D.ITEMS[it["kind"]]
	var btns: = []
	var info: = ""
	if def["cat"] == "obs":
		if it["job"] == "clear":
			info = "Castor trabalhando..."
		else:
			info = "Rende %s  ·  leva %s" % [_cost_text(def["yield"]), fmt_time(def["time"])]
			var cost: Dictionary = def["cost"]
			btns.append(["limpar", "Limpar" if cost.is_empty() else "Limpar · %s" % _cost_text(cost), Ui.GREEN])
	else:
		if it["job"] == "build":
			info = "Em obra"
		elif it["kind"] == "canteiro" and it["crop"] != "":
			var cdef: Dictionary = D.CROPS[it["crop"]]
			info = "%s  ·  pronto em %s" % [cdef["name"], Ui.fmt_time(st.crop_left(it))]
			if st.crop_stage(it) == 2:
				info = "%s  ·  pronto para colher" % cdef["name"]
			btns.append(["arrancar", "Arrancar", Ui.WOOD])
		elif it["kind"] == "palacio":
			if it["job"] == "upgrade":
				info = "Evoluindo para o nível %d" % (it["level"] + 1)
			else:
				info = "Nível %d  ·  %s" % [it["level"], D.PALACE_NAME[it["level"] - 1]]
				if it["level"] < D.PALACE.size():
					btns.append(["evoluir", "Evoluir", Ui.GOLD.darkened(0.12)])
		elif it["kind"] == "mural" and it["job"] == "":
			info = def["desc"]
			btns.append(["decretos", "Ver decretos", Ui.GOLD.darkened(0.12)])
		elif _animal_of(it["kind"]) != "" and it["job"] == "":
			var ak: = _animal_of(it["kind"])
			var adef: Dictionary = D.ANIMALS[ak]
			var hs: Dictionary = st.house_status(selected)
			var total: int = hs["fome"] + hs["produzindo"] + hs["pronto"]
			ctx_key = "%d|%d" % [hs["fome"], hs["pronto"]]
			info = _house_info(ak, hs)
			if hs["pronto"] > 0:
				btns.append(["coletar", "Coletar", Ui.GREEN])
			if hs["fome"] > 0:
				btns.append(["alimentar", "Alimentar · %s" % _cost_text(adef["feed"]), Ui.GOLD.darkened(0.15)])
			if total < st.house_cap(selected):
				btns.append(["comprar_bicho", "+ %s · %s" % [adef["name"], _cost_text(adef["cost"])], Ui.WOOD])
		elif st.is_workshop(it["kind"]) and it["job"] == "":
			if not it["queue"].is_empty():
				info = "Fazendo %s  ·  %s" % [D.RES_NAME[it["queue"][0]].to_lower(), Ui.fmt_time(st.craft_left(it))]
			else:
				info = def["desc"]
			btns.append(["produzir", "Produzir", Ui.GREEN])
		elif def.has("makes") and it["job"] == "":
			var ready: int = st.makes_ready(it)
			var mul: float = 1.0 + D.UP_MAKES * (it["level"] - 1)
			ctx_key = str(ready)
			info = "Produz %d de %s por minuto  ·  guardado: %d de %d" % [int(def["makes"]["n"] * mul * 60.0 / def["makes"]["every"]), D.RES_NAME[def["makes"]["res"]].to_lower(), ready, int(def["makes"]["hold"] * mul)]
			if ready > 0:
				btns.append(["coletar_feito", "Coletar · %d" % ready, Ui.GREEN])
		elif def.has("auto") and it["job"] == "":
			info = def["desc"]
		elif it["kind"] in ["silo", "celeiro"] and it["job"] == "":

			var parts: = []
			for k: String in (D.SILO_ITEMS if it["kind"] == "silo" else D.BARN_ITEMS):
				if st.res[k] > 0:
					parts.append("%s %d" % [D.RES_NAME[k], st.res[k]])
			info = "Guarda até %d de cada.  %s" % [st.cap("graos" if it["kind"] == "silo" else "madeira"), "  ·  ".join(parts)]
		elif it["kind"] == "festival" and it["job"] == "":
			info = "Energia de festival: %d de %d%s" % [st.mg_energy, st.mg_energy_max(), "" if st.mg_energy >= st.mg_energy_max() else "  ·  +1 em %s" % Ui.fmt_time(st.mg_energy_left())]
			btns.append(["festival", "Jogar", Ui.GREEN])
		elif it["kind"] == "banca" and it["job"] == "":
			info = def["desc"]
			btns.append(["vender", "Vender", Ui.GREEN])
		elif def.has("desc"):
			info = def["desc"]

		if it["kind"] in D.UPGRADABLE and it["job"] == "":
			info = "%s  ·  nível %d" % [info, it["level"]] if info != "" else "Nível %d" % it["level"]
			if it["level"] < D.UP_MAX:
				btns.append(["melhorar", "Evoluir", Ui.GOLD.darkened(0.12)])
		elif it["job"] == "upgrade" and it["kind"] != "palacio":
			info = "Evoluindo para o nível %d: fora de uso até terminar" % (it["level"] + 1)
		btns.append(["mover", "Mover", Ui.BLUE])
		var s: Array = def["size"]
		if s[0] != s[1] or def["cat"] == "decor":
			btns.append(["girar", "Girar", Ui.WOOD])
		if def["cat"] == "decor":
			btns.append(["guardar", "Guardar", Ui.RED])
		elif def["cat"] == "build" and not it["kind"] in ["cabana", "posto"]:
			btns.append(["demolir", "Demolir", Ui.RED])
	ui.show_ctx(def["name"], info, btns)



func unlocks(next_level: int) -> Array:
	var out: = []
	for kind: String in D.BUILD_ORDER:
		var lim: Array = D.ITEMS[kind]["limit"]
		var before: int = lim[next_level - 2]
		var after: int = lim[next_level - 1]
		if before == 0 and after > 0:
			out.append(D.ITEMS[kind]["name"])
		elif after > before:
			out.append("+%d %s" % [after - before, D.ITEMS[kind]["name"].to_lower()])
	for crop: String in D.CROP_ORDER:
		if D.CROPS[crop]["level"] == next_level:
			out.append(D.CROPS[crop]["name"])
	return out



func _needed_for(res: String, left: int) -> String:
	var lvl: int = st.palace_level()
	if lvl < D.PALACE.size() and st.island == "central" and st.palace()["job"] == "":
		var need: int = D.PALACE[lvl]["cost"].get(res, 0)
		if need > 0 and left < need:
			return "evoluir o Palácio (pede %d)" % need
	for d: Dictionary in st.decrees:
		var tpl: Dictionary = D.DECREES[d["tpl"]]
		if tpl["type"] == "deliver" and tpl["item"] == res and left < d["need"]:
			return "um decreto (pede %d)" % d["need"]
	for a: Dictionary in st.animals:
		var f: Dictionary = D.ANIMALS[a["kind"]]["feed"]
		if f.has(res) and left < f[res]:
			return "alimentar %s" % D.ANIMALS[a["kind"]]["name"].to_lower()
	return ""



func _up_effect(kind: String, to: int) -> String:
	var def: Dictionary = D.ITEMS[kind]
	if _animal_of(kind) != "":
		return "Mais %d vaga e bichos %d%% mais rápidos." % [D.UP_HOUSE_CAP, int(round((1.0 - D.UP_SPEED) * 100))]
	if st.is_workshop(kind):
		var news: = []
		for rid: String in st.recipes_of(kind):
			if D.RECIPES[rid].get("lvl", 1) == to:
				news.append(D.RES_NAME[rid])
		return "Mais 1 vaga na fila e receitas %d%% mais rápidas.%s" % [int(round((1.0 - D.UP_SPEED) * 100)), "" if news.is_empty() else " Receita nova: %s." % ", ".join(news)]
	if kind in ["silo", "celeiro"]:
		return "Guarda mais %d de cada produto." % D.CAP_PER_STORE
	if kind == "canteiro":
		return "Colheita %d%% maior (no nível %d)." % [int(D.UP_YIELD * (to - 1) * 100), to]
	if def.has("makes"):
		return "Produz e guarda %d%% a mais (no nível %d)." % [int(D.UP_MAKES * (to - 1) * 100), to]
	if def.has("auto"):
		return "O castor lenhador trabalha %d%% mais rápido (no nível %d)." % [int(D.UP_MAKES * (to - 1) * 100), to]
	if kind == "cabana":
		return "Todas as obras ficam %d%% mais rápidas." % int(D.UP_BEAVER * 100)
	return ""


func _up_dialog() -> void :
	if selected == 0 or not st.items.has(selected):
		return
	var it: Dictionary = st.items[selected]
	var to: int = it["level"] + 1
	var kind: String = it["kind"]
	var need: int = st.up_palace(kind, to)
	var lines: = ["Nível %d → %d" % [it["level"], to], _up_effect(kind, to), "Obra de %s. Ocupa um castor, e a construção fica fora de uso até terminar." % Ui.fmt_time(st.up_time(kind, to))]
	if st.palace_level() < need:
		lines.append("Pede o Palácio no nível %d." % need)
		ui.dialog("Evoluir %s" % D.ITEMS[kind]["name"], lines, st.up_cost(kind, to), [["fechar", "Fechar", Ui.GREEN]])
	else:
		ui.dialog("Evoluir %s" % D.ITEMS[kind]["name"], lines, st.up_cost(kind, to), [["fechar", "Agora não", Ui.RED], ["melhorar_ok", "Evoluir", Ui.GREEN]])


func _upgrade_dialog() -> void :
	var lvl: int = st.palace_level()
	if lvl >= D.PALACE.size():
		return
	var up: Dictionary = D.PALACE[lvl]
	ui.dialog("Evoluir o Palácio", ["Nível %d: %s" % [lvl + 1, D.PALACE_NAME[lvl]], "Libera: " + ", ".join(unlocks(lvl + 1)), "Obra de %s, ocupa um castor." % Ui.fmt_time(up["time"])], 
		up["cost"], [["fechar", "Agora não", Ui.RED], ["evoluir_ok", "Evoluir", Ui.GREEN]])


func _house_info(ak: String, hs: Dictionary) -> String:
	var adef: Dictionary = D.ANIMALS[ak]
	var total: int = hs["fome"] + hs["produzindo"] + hs["pronto"]
	if total == 0:
		return "Vazio. Cabe %d." % st.house_cap(selected)
	var parts: = ["%d de %d" % [total, st.house_cap(selected)]]
	if hs["pronto"] > 0:
		parts.append("%d para coletar" % hs["pronto"])
	if hs["fome"] > 0:
		parts.append("%d com fome" % hs["fome"])
	if hs["produzindo"] > 0:
		parts.append("%d produzindo (%s)" % [hs["produzindo"], Ui.fmt_time(hs["left"])])
	return "  ·  ".join(parts)


func _cost_text(cost: Dictionary) -> String:
	var parts: = []
	for k: String in cost:
		parts.append("%d %s" % [cost[k], D.RES_NAME[k].to_lower()])
	return ", ".join(parts)


func tap(pos: Vector2) -> void :
	var cell: = Island.world_to_cell(ground_at(pos))
	if mode != "":

		var s: Vector2i = st.size_of(ghost_kind, ghost_rot)
		_set_ghost(cell - Vector2i(int(s.x / 2.0), int(s.y / 2.0)))
		return
	if ui.shop.visible:
		ui.open_shop(false)
	if _poke_at(pos):
		return

	for bid: String in bridge_nodes:
		var bn: Node3D = bridge_nodes[bid]
		if screen_of(bn.position + bn.basis.z * 2.5 + Vector3(0, 0.8, 0)).distance_to(pos) < 70.0:

			map_target = bid
			var isl: Dictionary = D.ISLANDS[bid]
			ui.dialog("Ponte para a %s" % isl["name"], [isl.get("rule_text", "A ponte está aberta.")], {}, 
				[["fechar", "Ficar", Ui.RED], ["viajar", "Ir à %s" % isl["name"], Ui.GREEN], ["mapa", "Mapa", Ui.BLUE]])
			return

	var reg: int = st.region_of(cell)
	if reg > 0 and not st.opened.has(reg):
		select_region(reg)
		return
	var id: int = st.item_at(cell)
	if id != 0 and st.items[id]["kind"] == "canteiro" and st.items[id]["job"] == "":
		_tap_plot(id)
		return
	if id != 0 and _animal_of(st.items[id]["kind"]) != "" and st.items[id]["job"] == "" and st.house_status(id)["pronto"] > 0:

		_do(st.collect(id))
		return
	if id != 0 and st.makes_ready(st.items[id]) > 0 and marks.has(id):

		_do(st.collect_made(id))
		return
	if id != 0 and not st.items[id]["shelf"].is_empty():

		_do(st.take(id))
		return
	_disarm()
	select(id)


func _tap_plot(id: int) -> void :
	var stage: int = st.crop_stage(st.items[id])
	if stage == 2:
		_do(st.harvest(id))
	elif stage == -1 and armed != "":
		_do(st.plant(id, armed))
	elif stage == -1:
		select(id)
		ui.open_seeds(true)
	else:
		_disarm()
		select(id)



func _do(err: String) -> bool:
	warn(err)
	if err == "":
		_after_change()
	return err == ""


func _disarm() -> void :
	armed = ""
	if ui.seeds.visible:
		ui.open_seeds(false)


func _sweep_at(pos: Vector2) -> void :
	var id: int = st.item_at(Island.world_to_cell(ground_at(pos)))
	if id == 0 or st.items[id]["kind"] != "canteiro" or st.items[id]["job"] != "":
		return
	var stage: int = st.crop_stage(st.items[id])
	if sweep == "harvest" and stage == 2:
		_do(st.harvest(id))
	elif sweep == "plant" and stage == -1 and armed != "":
		if st.plant(id, armed) == "":
			_after_change()


func warn(code: String) -> void :
	if code == "":
		return
	if code.begins_with("falta_"):

		var r: = code.substr(6)
		ui.toast("Falta %s! Para conseguir: %s." % [D.RES_NAME[r].to_lower(), D.HOW[r]])
	else:
		ui.toast(MSG.get(code, code))



func _on_pick(kind: String) -> void :
	if kind.begins_with("animal:"):
		var ak: = kind.substr(7)
		if _do(st.buy_animal(ak)):
			ui.toast("%s chegou à fazenda!" % D.ANIMALS[ak]["name"], false)
		return
	if kind.begins_with("mg:"):
		open_minigame(kind.substr(3))
		return
	if kind.begins_with("helper:"):
		var hk: = kind.substr(7)
		if _do(st.buy_helper(hk)):
			ui.open_shop(false)
			ui.toast("%s chegou! %s" % [D.HELPERS[hk]["name"], D.HELPERS[hk]["desc"]], false)
			if helpers.has(hk):
				focus_on(helpers[hk].position)
		return
	if kind.begins_with("seed:"):
		armed = kind.substr(5)
		if selected != 0 and st.items.has(selected) and st.items[selected]["kind"] == "canteiro":
			var id: = selected
			select(0)
			if not _do(st.plant(id, armed)):
				armed = ""
		ui.open_seeds(armed != "", armed)
		return
	_disarm()
	start_place(kind)


func start_place(kind: String) -> void :
	_end_mode()
	select(0)
	mode = "place"
	ghost_kind = kind
	ghost_rot = 0
	ghost_id = 0
	ghost = Node3D.new()
	add_child(ghost)
	ghost.add_child(Models.make(kind))
	_set_ghost(_free_cell_near(Island.world_to_cell(cam_target), kind, 0))
	_pop(ghost)
	ui.show_place(true, "Toque no início e arraste para fazer uma linha" if D.ITEMS[kind].get("chain", false) else "Arraste para posicionar")


func start_move(id: int) -> void :
	var it: Dictionary = st.items[id]
	if D.ITEMS[it["kind"]]["cat"] == "obs":
		return
	_end_mode()
	select(0)
	mode = "move"
	ghost_kind = it["kind"]
	ghost_rot = it["rot"]
	ghost_id = id
	ghost = views[id]
	_set_ghost(Vector2i(it["x"], it["y"]))
	ui.show_place(true)


func _free_cell_near(c: Vector2i, kind: String, rot: int) -> Vector2i:
	var s: Vector2i = st.size_of(kind, rot)
	var base: = c - Vector2i(int(s.x / 2.0), int(s.y / 2.0))
	for r in 16:
		for dx in range( - r, r + 1):
			for dy in range( - r, r + 1):
				if max(abs(dx), abs(dy)) != r:
					continue
				var p: = base + Vector2i(dx, dy)
				if st.can_place(kind, p.x, p.y, rot, ghost_id):
					return p
	return base


func ghost_valid() -> bool:
	return st.can_place(ghost_kind, ghost_cell.x, ghost_cell.y, ghost_rot, ghost_id)


func _set_ghost(cell: Vector2i) -> void :
	ghost_cell = cell
	chain = [cell]
	_draw_ghost()


func _draw_ghost() -> void :
	var s: Vector2i = st.size_of(ghost_kind, ghost_rot)
	ghost.position = Island.footprint_center(ghost_cell.x, ghost_cell.y, s) + Vector3(0, 0.12, 0)
	var model: = ghost.get_child(0) as Node3D
	if model and ghost_kind != "cerca":
		model.rotation.y = - ghost_rot * PI / 2.0
	var cells: = chain if chain.size() > 1 else [ghost_cell]
	while plates.size() < cells.size():
		var p: = MeshInstance3D.new()
		p.mesh = L.rbox(Vector3(1, 0.05, 1), 0.02)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		plates.append(p)
	for i in plates.size():
		var p: MeshInstance3D = plates[i]
		p.visible = i < cells.size()
		if not p.visible:
			continue
		var c: Vector2i = cells[i]
		var okc: bool = st.can_place(ghost_kind, c.x, c.y, ghost_rot, ghost_id)
		p.material_override = plate_ok if okc else plate_bad
		p.position = Island.footprint_center(c.x, c.y, s) + Vector3(0, 0.04, 0)
		p.scale = Vector3(s.x, 1, s.y)


func _ghost_hit(pos: Vector2) -> bool:
	var c: = Island.world_to_cell(ground_at(pos))
	var s: Vector2i = st.size_of(ghost_kind, ghost_rot)
	return Rect2i(ghost_cell - Vector2i(1, 1), s + Vector2i(2, 2)).has_point(c)


func _ghost_follow(pos: Vector2) -> void :
	var s: Vector2i = st.size_of(ghost_kind, ghost_rot)
	var p: = ground_at(pos) + grab_off
	var cell: = Vector2i(roundi(p.x + Island.N / 2.0 - s.x / 2.0), roundi(p.z + Island.N / 2.0 - s.y / 2.0))
	if mode == "place" and D.ITEMS[ghost_kind].get("chain", false):

		var d: = cell - chain_from
		var line: = []
		if abs(d.x) >= abs(d.y):
			for i in abs(d.x) + 1:
				line.append(chain_from + Vector2i(signi(d.x) * i, 0))
		else:
			for i in abs(d.y) + 1:
				line.append(chain_from + Vector2i(0, signi(d.y) * i))
		chain = line
		ghost_cell = line[-1]
	else:
		if cell == ghost_cell:
			return
		ghost_cell = cell
		chain = [cell]
	_draw_ghost()


func _on_action(name: String) -> void :
	if name.begins_with("res:"):
		var r: = name.substr(4)
		var lines: = ["Como conseguir: %s." % D.HOW[r], "Para que serve: %s." % D.USE[r]]
		if r != "moedas":
			lines.append("Você tem %d de %d. %s aumenta o limite." % [st.res[r], st.cap(r), "Silo" if r in D.SILO_ITEMS else "Celeiro"])
		ui.dialog(D.RES_NAME[r], lines, {}, [["fechar", "Entendi", Ui.GREEN]])
		return
	if name.begins_with("craft:"):
		if _do(st.craft(ui.craft_id, name.substr(6))):
			ui.refresh_craft()
		return
	if name.begins_with("buy:"):
		var bp: = name.split(":")
		if _do(st.buy_res(bp[1], int(bp[2]))):
			ui.toast("Comprado!  +%d de %s" % [int(bp[2]), D.RES_NAME[bp[1]].to_lower()], false)
			ui.refresh_market()
		return
	if name.begins_with("sell:") or name.begins_with("sellok:"):
		var parts: = name.split(":")

		var why: = _needed_for(parts[1], st.res[parts[1]] - int(parts[2]))
		if name.begins_with("sell:") and why != "":
			ui.dialog("Vender mesmo assim?", ["Você precisa de %s para %s." % [D.RES_NAME[parts[1]].to_lower(), why], "Vendendo %d, vai ficar com %d." % [int(parts[2]), st.res[parts[1]] - int(parts[2])]], 
				{}, [["fechar", "Guardar", Ui.GREEN], ["sellok:%s:%s" % [parts[1], parts[2]], "Vender", Ui.RED]])
			return
		var gained: int = int(parts[2]) * st.price_of(parts[1])
		if _do(st.sell(parts[1], int(parts[2]))):
			ui.toast("Vendido!  +%d moedas" % gained, false)
			ui.fly("moedas", get_viewport().get_visible_rect().size * Vector2(0.5, 0.6))
			ui.refresh_market()
		return
	if name.begins_with("ponte_") or name.begins_with("ir_"):
		ui.open_map([])
		var mid: = name.substr(name.find("_") + 1)
		if name.begins_with("ponte_"):
			if _do(st.open_bridge(mid)):
				_bridge_fx(mid)
		else:
			travel_to(mid)
		return
	if name.begins_with("claim:"):
		var i: = int(name.substr(6))
		var reward: Dictionary = st.decrees[i]["reward"].duplicate()
		if _do(st.claim(i)):
			ui.toast("Decreto cumprido!  +%s" % _cost_text(reward), false)
			for k: String in reward:
				ui.fly(k, get_viewport().get_visible_rect().size * Vector2(0.5, 0.55))
			ui.refresh_decrees()
		return
	match name:
		"produzir":
			if selected != 0:
				var wid: = selected
				select(0)
				ui.open_craft(wid)
		"craft_take":
			if _do(st.take(ui.craft_id)):
				ui.refresh_craft()
		"craft_close":
			ui.open_craft(0)
		"abrir_faixa":
			if sel_region != 0:
				var reg: = sel_region
				if _do(st.open_region(reg)):
					sel_region = 0
					ui.hide_ctx()
		"festival":
			go_park()
		"festival_close":
			ui.open_festival(false)
		"vender":
			select(0)
			ui.open_market(true)
		"market_close":
			ui.open_market(false)
		"arrancar":
			if selected != 0 and st.items.has(selected) and st.items[selected]["crop"] != "":
				var cn: String = D.CROPS[st.items[selected]["crop"]]["name"]
				ui.dialog("Arrancar %s?" % cn.to_lower(), ["O canteiro fica livre. As moedas da semente não voltam."], 
					{}, [["fechar", "Manter", Ui.GREEN], ["arrancar_ok", "Arrancar", Ui.RED]])
		"arrancar_ok":
			if selected != 0:
				_do(st.uproot(selected))
		"demolir":
			if selected != 0 and st.items.has(selected):
				var dk: String = st.items[selected]["kind"]
				var back: Dictionary = st.refund_of(dk)
				ui.dialog("Demolir %s?" % D.ITEMS[dk]["name"], ["A construção some de vez." + (" Você recebe de volta metade do custo." if not back.is_empty() else "")], 
					back, [["fechar", "Manter", Ui.GREEN], ["demolir_ok", "Demolir", Ui.RED]])
		"demolir_ok":
			if selected != 0:
				var did: = selected
				select(0)
				_do(st.demolish(did))
		"reset_view":
			reset_view()
		"quality":

			if quality_auto:
				quality_auto = false
				scale_extra = 1.0
				set_quality(0)
			elif quality < QUALITY.size() - 1:
				set_quality(quality + 1)
			else:
				quality_auto = true
				set_quality(1 if OS.has_feature("mobile") else 2)
			_save_config()
			ui.toast("Qualidade: " + _quality_label(), false)
		"tut_btn":
			if tip_now != "":

				st.tips[tip_now] = true
				tip_now = ""
				dirty = true
				ui.show_tutorial("")
				tut_shown = -2
				return
			st.tutorial = 99
			dirty = true
			_tutorial_tick()
		"deselect":
			select(0)
			_disarm()
			ui.market.visible = false
			ui.craft.visible = false
		"seeds_close":
			select(0)
			_disarm()
		"cancel":
			_end_mode()
			sync()
		"rotate":
			ghost_rot = (ghost_rot + 1) % 4
			_draw_ghost()
			_boing(ghost)
		"confirm":
			_confirm()
		"mover":
			if selected != 0:
				start_move(selected)
		"girar":
			if selected != 0:
				var it: Dictionary = st.items[selected]
				var err: String = st.move(selected, it["x"], it["y"], (it["rot"] + 1) % 4)
				warn(err)
				if err == "":
					_after_change()
					select(selected)
		"mapa":
			_map_dialog()
		"hub":
			go_park()
		"map_close":
			pass
		"ponte":
			var bid: = map_target if map_target != "" else _far_island()
			if _do(st.open_bridge(bid)):
				_bridge_fx(bid)
		"viajar":
			travel_to(map_target if map_target != "" and map_target != st.island else _far_island())
		"evoluir":
			_upgrade_dialog()
		"evoluir_ok":
			if _do(st.upgrade_palace()):
				ui.toast("O Palácio entrou em obras!", false)
				select(0)
		"fechar":
			pass
		"decretos":
			ui.open_decrees(true)
		"alimentar":
			if selected != 0 and _do(st.feed(selected)):
				_float_text(item_pos(st.items[selected]) + Vector3(0, 2.2, 0), "Nham!", Color(1.0, 0.85, 0.3))
				_show_ctx()
		"coletar":
			if selected != 0 and _do(st.collect(selected)):
				_show_ctx()
		"coletar_feito":
			if selected != 0 and _do(st.collect_made(selected)):
				_show_ctx()
		"melhorar":
			_up_dialog()
		"melhorar_ok":
			if selected != 0 and _do(st.upgrade(selected)):
				ui.toast("%s entrou em obras!" % D.ITEMS[st.items[selected]["kind"]]["name"], false)
				select(0)
		"comprar_bicho":
			if selected != 0:
				if _do(st.buy_animal(_animal_of(st.items[selected]["kind"]))):
					_show_ctx()
		"limpar":
			if selected != 0:
				var err: String = st.clear(selected)
				warn(err)
				if err == "":
					_after_change()
					_show_ctx()
		"guardar":
			if selected != 0:
				var id: = selected
				select(0)
				warn(st.stash_item(id))
				_after_change()


func _confirm() -> void :
	if mode == "move":
		var err: String = st.move(ghost_id, ghost_cell.x, ghost_cell.y, ghost_rot)
		if err != "":
			warn(err)
			return
		var id: = ghost_id
		_end_mode()
		_after_change()
		_land(views[id])
		return
	var placed: = 0
	var last_err: = ""
	for c: Vector2i in chain:
		var err: String = st.buy(ghost_kind, c.x, c.y, ghost_rot)
		if err == "":
			placed += 1
		else:
			last_err = err
	if placed == 0:
		warn(last_err)
		return
	var kind: = ghost_kind
	var rot: = ghost_rot
	var keep: bool = D.ITEMS[kind]["cat"] == "decor"
	var from: = ghost_cell
	_end_mode()
	_after_change()
	if keep and (st.stash.get(kind, 0) > 0 or st.can_afford(D.ITEMS[kind]["cost"])):

		start_place(kind)
		ghost_rot = rot
		_set_ghost(_free_cell_near(from + Vector2i(1, 0), kind, rot))


func _end_mode() -> void :
	if mode == "place" and ghost:
		ghost.queue_free()
	ghost = null
	ghost_id = 0
	ghost_drag = false
	mode = ""
	chain = []
	for p: MeshInstance3D in plates:
		p.visible = false
	if ui:
		ui.show_place(false)



func _after_change() -> void :
	var evs: Array = st.events.duplicate()
	st.events.clear()
	var where: = {}
	for id: int in views:
		where[id] = views[id].position
	sync()
	var stack: = {}
	for e: Array in evs:
		match e[0]:
			"placed":
				if views.has(e[1]):
					_land(views[e[1]])
			"built":
				if views.has(e[1]):
					_land(views[e[1]])
					_confetti(views[e[1]].position)
			"levelup":
				if st.items.has(e[1]) and st.items[e[1]]["kind"] != "palacio":

					if views.has(e[1]):
						_land(views[e[1]])
						_confetti(views[e[1]].position)
					ui.toast("%s nível %d!" % [D.ITEMS[st.items[e[1]]["kind"]]["name"], e[2]], false)
				elif views.has(e[1]):
					_land(views[e[1]])
					for k in 4:
						_confetti(views[e[1]].position + Vector3(cos(k * 1.6) * 1.6, 0.5, sin(k * 1.6) * 1.6))
					ui.toast("Palácio nível %d: %s!" % [e[2], D.PALACE_NAME[e[2] - 1]], false)
					for i in D.ERAS.size():
						if D.ERAS[i]["from"] == e[2] and i > 0:
							_new_era(i + 1)
					for gs: Node3D in geese:
						gs.poke()
			"opened":
				blen.clear()
				_open_region_fx(e[1])
			"removed":
				if where.has(e[1]):
					_dust(where[e[1]])
			"res":

				if e[2] > 0 and where.has(e[3]):
					var n: int = stack.get(e[3], 0)
					stack[e[3]] = n + 1
					_float_text(where[e[3]] + Vector3(0, 1.4 + n * 0.7, 0), "+%d %s" % [e[2], D.RES_NAME[e[1]].to_lower()], Ui.RES_COLOR[e[1]])
					ui.fly(e[1], screen_of(where[e[3]] + Vector3(0, 1.0, 0)))
	if selected != 0 and not st.items.has(selected):
		select(0)
	ui.refresh_hud()
	ui.refresh_shop()
	ui.refresh_decrees()
	ui.refresh_market()
	ui.refresh_craft()
	dirty = true


func _float_text(pos: Vector3, text: String, color: Color) -> void :
	var l: = Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font = font(800)
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.font_size = 72
	l.outline_size = 22
	l.pixel_size = 0.009
	l.modulate = color.lightened(0.35)
	l.outline_modulate = Color(0.2, 0.1, 0.08)
	l.no_depth_test = true
	l.text = text
	l.position = pos
	l.scale = Vector3.ONE * 0.3
	l.add_to_group("floaters")
	add_child(l)
	var tw: = create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "position:y", pos.y + 1.6, 1.5).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(l.queue_free)










const GAP: = 96.0
const WORLD_BUDGET_US: = 6000
const MAQ_CHUNK: = 12000
const ISLAND_DEPTH: = 8.0
var fars: = {}
var far_bounds_of: = {}
var bridge_nodes: = {}
var blen: = {}
var far_jobs: Array = []
var pre: = {}
var terrain_cache: Dictionary = L.keep("terrenos")
var sea_dirty: = false
var traveling: = false
var fly_goal: = Vector3.INF

var far_node: Node3D
var bridge_node: Node3D
var far_bounds: = BOUNDS


func neighbors() -> Array:
	return st.neighbors(st.island)


func _primary() -> String:
	var n: = neighbors()
	return n[0] if not n.is_empty() else ""



func neighbor_offset(id: String) -> Vector3:
	if st.parent_of(id) == st.island:
		var dv: Vector2 = D.ISLANDS[id]["dir"]
		return Vector3(dv.x, 0, dv.y) * GAP
	if st.parent_of(st.island) == id:
		var du: Vector2 = D.ISLANDS[st.island]["dir"]
		return - Vector3(du.x, 0, du.y) * GAP
	return Vector3.ZERO


func far_offset() -> Vector3:
	var p: = _primary()
	return neighbor_offset(p) if p != "" else Vector3.ZERO



func _far_island() -> String:
	var p: = _primary()
	if p != "":
		return p
	for id: String in D.ISLAND_ORDER:
		if id != "central" and st.parent_of(id) == st.island:
			return id
	return "central"



static func _edge(land: Dictionary, dir: Vector2) -> Vector2:
	var c: = Vector2(State.N / 2.0, State.N / 2.0)
	var last: = c
	for t in 70:
		var p: = c + dir * (t * 0.5)
		if land.has(Vector2i(int(floor(p.x)), int(floor(p.y)))):
			last = p
	return last


func bridge_spot_to(id: String) -> Dictionary:
	var off: = neighbor_offset(id)
	var dir: = Vector2(off.x, off.z).normalized()
	var last: = _edge(st.land, dir)
	var w: = Island.cell_center(last.x, last.y) + Vector3(dir.x, 0, dir.y) * 0.4
	return {"pos": w, "yaw": atan2(dir.x, dir.y)}


func bridge_spot() -> Dictionary:
	return bridge_spot_to(_far_island())


func _bridge_len(id: String) -> float:
	if blen.has(id):
		return blen[id]
	var here: float = (bridge_spot_to(id)["pos"] as Vector3).length()
	var there: = 9.0
	if st.islands.has(id):
		var off: = neighbor_offset(id)
		var dir: = - Vector2(off.x, off.z).normalized()
		var other: RefCounted = _peek(id)
		var last: = _edge(other.land, dir)
		there = (Island.cell_center(last.x, last.y) + Vector3(dir.x, 0, dir.y) * 0.4).length()
	blen[id] = max(6.0, GAP - here - there)
	return blen[id]


func bridge_length() -> float:
	return _bridge_len(_far_island())


func _sync_bridge() -> void :
	var want: = neighbors()
	for id: String in bridge_nodes.keys():
		if not id in want:
			bridge_nodes[id].queue_free()
			bridge_nodes.erase(id)
	for id: String in want:
		var ln: = snappedf(_bridge_len(id), 0.5)
		if bridge_nodes.has(id) and bridge_nodes[id].get_meta("len", 0.0) != ln:
			bridge_nodes[id].free()
			bridge_nodes.erase(id)
		if not bridge_nodes.has(id):
			var bn: = mold("ponte|%.1f" % ln, func() -> Node3D: return Models.bridge(ln))
			bn.name = "ponte_" + id
			bn.set_meta("len", ln)
			add_child(bn)
			bridge_nodes[id] = bn
		var spot: = bridge_spot_to(id)
		bridge_nodes[id].position = spot["pos"]
		bridge_nodes[id].rotation.y = spot["yaw"]
	var p: = _primary()
	bridge_node = bridge_nodes.get(p, null)

	for id: String in want:
		if not fars.has(id) and _far_job(id).is_empty():
			_far_start(id)
			sea_dirty = true




func _terrain(s: RefCounted) -> Node3D:
	var ground: Color = D.ISLANDS[s.island]["theme"]["ground"]
	var key: = "%d|%s" % [s.all_land.size(), str(ground)]
	var isl: = Island.new()
	var c: Array = terrain_cache.get(s.island, [])
	if c.is_empty() or c[0] != key:
		isl.build(s.all_land, ground)
		var mi: = isl.get_child(0) as MeshInstance3D
		terrain_cache[s.island] = [key, mi.mesh, mi.material_override]
	else:
		var mi2: = MeshInstance3D.new()
		mi2.mesh = c[1]
		mi2.material_override = c[2]
		isl.add_child(mi2)
	return isl


static func _land_radius(s: RefCounted) -> float:
	var far: = 0.0
	for c: Vector2i in s.land:
		far = max(far, Island.cell_center(c.x + 0.5, c.y + 0.5).length())
	return far




var peek_cache: = {}
func _peek(id: String) -> RefCounted:
	if not st.islands.has(id):
		st._ensure_island(id)
	if not st.islands.has(id):
		return null
	var c: Array = peek_cache.get(id, [])
	if c.is_empty() or not is_same(c[0], st.islands[id]) or c[1] != st.palace_level():
		c = [st.islands[id], st.palace_level(), st.peek(id)]
		peek_cache[id] = c
	c[2].now = st.now
	return c[2]



func _far_job(id: String) -> Dictionary:
	for j: Dictionary in far_jobs:
		if j["id"] == id:
			return j
	return {}




func _far_start(id: String, replaces: Node3D = null) -> void :
	_far_cancel(id)
	if not st.islands.has(id):
		st._ensure_island(id)
	if not st.islands.has(id):
		return
	var node: = Node3D.new()
	node.name = "ilha_distante_" + id
	node.position = neighbor_offset(id)
	node.set_meta("maquete", true)
	add_child(node)
	var j: = {"id": id, "node": node, "st": null, "items": [], "i": 0, "tools": {}, "mats": {}, "order": [], 
		"kinds": [], "replaces": replaces, "commit": 0, "mesh": ArrayMesh.new(), "chunk": 0, "cv": 0}
	if replaces != null:
		node.visible = false
	else:
		fars[id] = node
	far_jobs.append(j)


func _far_cancel(id: String) -> void :
	var j: = _far_job(id)
	if j.is_empty():
		return
	far_jobs.erase(j)
	if fars.get(id, null) == j["node"]:
		fars.erase(id)
	_reap(j["node"])



func _far_step(j: Dictionary, deadline: int) -> bool:
	var node: Node3D = j["node"]
	if j["st"] == null:

		var s: = _peek(j["id"])
		j["st"] = s
		j["items"] = s.items.values()
		far_bounds_of[j["id"]] = _land_radius(s)
		if Time.get_ticks_usec() > deadline:
			return false
	var live: = st
	st = j["st"]
	if not j.has("sig"):
		# Fase 7: a maquete pronta fica guardada (entre cenas) com a "assinatura"
		# do que ela mostra; se nada mudou, reaproveita em vez de remontar
		j["sig"] = _maq_sig()
		var hit: Array = maq_cache.get(j["id"], [])
		if not hit.is_empty() and hit[0] == j["sig"]:
			j["mesh"] = hit[1]
			j["kinds"] = hit[2].duplicate()
			j["i"] = (j["items"] as Array).size()
			j["cached"] = true
	if not j.has("terrain"):
		j["terrain"] = true
		node.add_child(_terrain(st))
	if not j.has("base") and Time.get_ticks_usec() < deadline:
		j["base"] = true
		_build_clouds(node)
		_puddles(node)
	var items: Array = j["items"]
	while j.has("base") and j["i"] < items.size() and Time.get_ticks_usec() < deadline:
		_maq_item(j, items[j["i"]])
		j["i"] += 1
	st = live
	if not j.has("base") or j["i"] < items.size():
		return false

	var order: Array = j["order"]
	while j["commit"] < order.size() and Time.get_ticks_usec() < deadline:
		var k: String = order[j["commit"]]
		var tool: SurfaceTool = j["tools"][k]
		var mesh: ArrayMesh = j["mesh"]
		tool.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, j["mats"][k])
		j["commit"] += 1
	if j["commit"] < order.size():
		return false
	var am: ArrayMesh = j["mesh"]
	if not j.has("cached"):
		maq_cache[j["id"]] = [j["sig"], am, (j["kinds"] as Array).duplicate()]
	if am.get_surface_count() > 0:

		var mi: = MeshInstance3D.new()
		mi.name = "maquete"
		mi.mesh = am
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
	node.set_meta("items", j["kinds"])
	var id: String = j["id"]
	var old: Node3D = j["replaces"]
	if old != null:
		if fars.get(id, null) == old:
			fars[id] = node
			_reap(old)
		else:

			node.free()
			return true
	node.visible = not (pre.get("id", "") == id and pre.get("done", false))
	fars[id] = node
	_sync_alias()
	return true



var maq_cache: Dictionary = L.keep("maquetes")


# Tudo o que a maquete de uma ilha distante desenha (com `st` = a ilha espiada):
# modelo, lugar, giro, obra e estágio da plantação de cada item.
func _maq_sig() -> String:
	var parts: = PackedStringArray([str(st.era()), str(D.ISLANDS[st.island]["theme"])])
	for it: Dictionary in st.items.values():
		var crop: = ""
		if it["kind"] == "canteiro" and it["crop"] != "" and it["job"] == "":
			crop = "%s%d" % [it["crop"], st.crop_stage(it)]
		parts.append("%s@%s r%s j%s %s" % [_model_key(it), item_pos(it), str(it["rot"]), it["job"], crop])
	return "\n".join(parts)


func _maq_item(j: Dictionary, it: Dictionary) -> void :
	var base: = Transform3D(Basis(), item_pos(it))
	j["kinds"].append([it["kind"], base.origin])
	var key: = _model_key(it)
	if it["job"] == "build":
		var sz: = item_size(it)
		_maq_walk(j, _mold_tpl(key, func() -> Node3D: return Models.site(sz)), base)
		return
	var kind: String = it["kind"]
	var lvl: int = it["level"]
	var mask: = _fence_mask(it)
	var era: int = st.era()
	var rot: float = 0.0 if kind == "cerca" else - it["rot"] * PI / 2.0
	_maq_walk(j, _mold_tpl(key, func() -> Node3D: return Models.make(kind, lvl, mask, era)), base * Transform3D(Basis(Vector3.UP, rot), Vector3.ZERO))
	if kind == "canteiro" and it["crop"] != "" and it["job"] == "":
		var stage: int = st.crop_stage(it)
		var crop: String = it["crop"]
		_maq_walk(j, _mold_tpl("crop|%s|%d" % [crop, stage], func() -> Node3D: return Models.crop(crop, stage)), base)
	if it["job"] == "upgrade":
		var sz2: = item_size(it)
		_maq_walk(j, _mold_tpl("site|%d|%d" % [sz2.x, sz2.y], func() -> Node3D: return Models.site(sz2)), base.scaled_local(Vector3(1.0, 1.6, 1.0)))



func _model_key(it: Dictionary) -> String:
	if it["job"] == "build":
		var sz: = item_size(it)
		return "site|%d|%d" % [sz.x, sz.y]
	return "%s|%d|%d|%d" % [it["kind"], it["level"], _fence_mask(it), st.era()]


const AnimGd = preload("res://scripts/anim.gd")


func _maq_walk(j: Dictionary, node: Node, xf: Transform3D) -> void :
	for c in node.get_children():
		if not (c is Node3D) or c is Label3D or c is CPUParticles3D or c is GPUParticles3D:
			continue
		var n: = c as Node3D
		if not n.visible:
			continue

		if n.get_script() != null and n.get_script() != AnimGd:
			continue
		var cx: = xf * n.transform
		if n is MeshInstance3D:
			_maq_add(j, n as MeshInstance3D, cx)
		elif n is MultiMeshInstance3D:
			var mmi: = n as MultiMeshInstance3D
			if mmi.multimesh != null and mmi.multimesh.mesh != null:
				for k in mmi.multimesh.instance_count:
					_maq_mesh(j, mmi.multimesh.mesh, mmi.material_override, null, cx * mmi.multimesh.get_instance_transform(k))
		_maq_walk(j, n, cx)


func _maq_add(j: Dictionary, mi: MeshInstance3D, xf: Transform3D) -> void :
	if mi.mesh == null:
		return


	if mi.visibility_range_end > 0.0 and mi.visibility_range_end < CROP_END - 1.0:
		return
	_maq_mesh(j, mi.mesh, mi.material_override, mi, xf)


func _maq_mesh(j: Dictionary, mesh: Mesh, over: Material, mi: MeshInstance3D, xf: Transform3D) -> void :
	for sfc in mesh.get_surface_count():
		var m: Material = mi.get_surface_override_material(sfc) if mi != null else null
		if m == null:
			m = over
		if m == null:
			m = mesh.surface_get_material(sfc)
		if m == null:
			continue


		var src: Mesh = L.maq_ready(mesh, sfc, m)
		var k: = "maq%d" % j["chunk"]
		var s2: = 0
		if src == null:
			m = _maq_mat(m)
			src = mesh
			s2 = sfc
			var indexed: bool = not (mesh is ArrayMesh) or ((mesh as ArrayMesh).surface_get_format(sfc) & Mesh.ARRAY_FORMAT_INDEX) != 0
			k = "%d|%d" % [m.get_instance_id(), int(indexed)]
		else:
			m = L.maq_mat()
			j["cv"] += (src as ArrayMesh).surface_get_array_len(0)
			if j["cv"] > MAQ_CHUNK:
				j["cv"] = 0
				j["chunk"] += 1
		if not j["tools"].has(k):
			var t: = SurfaceTool.new()
			t.begin(Mesh.PRIMITIVE_TRIANGLES)
			j["tools"][k] = t
			j["mats"][k] = m
			j["order"].append(k)
		(j["tools"][k] as SurfaceTool).append_from(src, s2, xf)



var maq_mats: = {}
func _maq_mat(m: Material) -> Material:
	if not m.has_meta("spec"):
		return m
	var spec: Array = m.get_meta("spec")
	var o: Dictionary = spec[1]
	if o.get("flag", 0.0) <= 0.0:
		return m
	if not maq_mats.has(m):
		var o2: = o.duplicate()
		o2.erase("flag")
		maq_mats[m] = L.mat(spec[0], o2)
	return maq_mats[m]



func _reap(n: Node) -> void :
	if n == null or not is_instance_valid(n):
		return
	if n is Node3D:
		(n as Node3D).visible = false
	n.process_mode = Node.PROCESS_MODE_DISABLED
	to_free.append(n)
	for c in n.get_children():
		to_free.append(c)



func _pre_start(id: String) -> void :
	if pre.get("id", "") == id:
		return
	_pre_cancel()
	var f: Node3D = fars.get(id, null)
	if f != null and not f.has_meta("maquete"):

		_far_cancel(id)
		fars[id] = f
		pre = {"id": id, "node": f, "done": true, "reused": true}
		return
	var s: = _peek(id)
	if s == null:
		return
	var node: = Node3D.new()
	node.name = "ilha_chegando_" + id
	node.position = neighbor_offset(id)
	node.visible = false
	add_child(node)
	pre = {"id": id, "node": node, "st": s, "items": s.items.values(), "i": 0, "done": false}


func _pre_cancel() -> void :
	if pre.is_empty():
		return
	var id: String = pre["id"]
	var node: Node3D = pre["node"]
	var reused: bool = pre.get("reused", false)
	pre = {}
	if reused:

		_far_start(id, node)
		fars[id] = node
		return
	if fars.has(id) and is_instance_valid(fars[id]):
		fars[id].visible = true
	_reap(node)


func _pre_step(deadline: int) -> void :
	var live: = st
	st = pre["st"]
	var node: Node3D = pre["node"]
	if not pre.has("base"):
		pre["base"] = true
		node.add_child(_terrain(st))
		_build_clouds(node)
		_puddles(node)
	var items: Array = pre["items"]
	while pre["i"] < items.size() and Time.get_ticks_usec() < deadline:
		var it: Dictionary = items[pre["i"]]
		var v: = Node3D.new()
		v.position = item_pos(it)
		v.set_meta("id", it["id"])
		v.set_meta("sig", _sig(it))
		node.add_child(v)
		_rebuild(v, it)
		pre["i"] += 1
	st = live
	if pre["i"] >= items.size():

		pre["done"] = true
		node.visible = true
		var f: Node3D = fars.get(pre["id"], null)
		if f != null:
			f.visible = false



func _approach() -> void :
	if fars.is_empty() or mode != "" or traveling:
		return
	var flat: = Vector2(cam_target.x, cam_target.z)
	var want: = ""
	var p: = fly_goal if fly_goal != Vector3.INF else cam_target
	if fly_goal != Vector3.INF or flat.length() > bounds - 1.0:
		var best: = 0.85
		for id: String in neighbors():
			var off: = neighbor_offset(id)
			if off == Vector3.ZERO or p.length() < 0.01:
				continue
			var c: = p.normalized().dot(off.normalized())
			if c > best:
				best = c
				want = id
	if want != "":
		_pre_start(want)
	elif not pre.is_empty() and fly_goal == Vector3.INF and flat.length() < bounds - 6.0:
		_pre_cancel()




func _far_tick() -> void :
	var deadline: = Time.get_ticks_usec() + WORLD_BUDGET_US
	_approach()
	if not pre.is_empty() and not pre["done"]:
		_pre_step(deadline)

	if sea_dirty and Time.get_ticks_usec() < deadline:
		sea_dirty = false
		var sea: = get_node_or_null("mar_de_nuvens")
		if sea != null:
			sea.free()
		_build_sea()
	while not to_free.is_empty() and Time.get_ticks_usec() < deadline:
		var n: Variant = to_free.pop_back()
		if is_instance_valid(n):
			n.free()
	while not far_jobs.is_empty() and Time.get_ticks_usec() < deadline:
		if _far_step(far_jobs[0], deadline):
			far_jobs.pop_front()


func _sync_alias() -> void :
	var p: = _primary()
	far_node = fars.get(p, null)
	far_bounds = far_bounds_of.get(p, BOUNDS)
	bridge_node = bridge_nodes.get(p, null)




func _build_far(now: = true) -> void :
	_pre_cancel()
	for j: Dictionary in far_jobs.duplicate():
		_far_cancel(j["id"])
	var want: = neighbors()
	for id: String in fars.keys():
		if now or not id in want:
			fars[id].free()
			fars.erase(id)
	for id: String in want:
		if fars.has(id):
			_far_start(id, fars[id])
		else:
			_far_start(id)
	while now and not far_jobs.is_empty():
		_far_step(far_jobs[0], 1 << 62)
		far_jobs.pop_front()
	_sync_alias()





func _cross_if_needed() -> void :
	if mode != "" or traveling:
		return
	for id: String in neighbors():
		var off: = neighbor_offset(id)
		var along: = cam_target.dot(off.normalized()) if off != Vector3.ZERO else 0.0
		if off == Vector3.ZERO or along <= GAP * 0.5:
			continue
		_pre_start(id)
		if pre.is_empty() or pre["id"] != id:
			continue
		if not pre["done"]:
			if along < GAP * 0.62:
				return
			_pre_step(1 << 62)
		traveling = true
		_disarm()
		select(0)
		if st.travel(id) == "":
			_swap_islands_to(id, off)
			cam_target -= off
			if fly_goal != Vector3.INF:
				fly_goal -= off
			_update_cam(0.0)
			_arrival(st.last_arrival)

			dirty = true
			save_t = 1.6
		traveling = false
		return


func _bridge_fx(id: String) -> void :
	blen.clear()
	_build_far(false)
	_rebuild_clouds()
	sync()
	var bn: Node3D = bridge_nodes.get(id, null)
	if bn != null:
		focus_on(bn.position)
		cam_dist_goal = 22.0
		_land(bn)
		for k in 5:
			_confetti(bn.position + bn.basis.z * (k * 1.6) + Vector3(0, 0.6, 0))
	map_target = id
	ui.dialog("Ponte aberta!", ["A ponte para a %s está pronta." % D.ISLANDS[id]["name"], "Arraste a tela pela ponte ou use o Mapa para viajar. O estoque é o mesmo em todas as ilhas."], 
		{}, [["fechar", "Depois", Ui.RED], ["viajar", "Viajar agora", Ui.GREEN]])
	save_now()





var map_target: = ""
func _map_via(par: String) -> String:
	var via: String = par if par != "" and par != st.island else st.parent_of(st.island)
	return via if via != "" and D.ISLANDS.has(via) else "central"


func _map_rows() -> Array:
	var rows: = []
	for id: String in D.ISLAND_ORDER:
		var isl: Dictionary = D.ISLANDS[id]
		var row: = {"id": id, "name": isl["name"], "action": "", "cost": {}, "text": ""}
		var par: String = st.parent_of(id)
		if id == st.island:
			row["text"] = "você está aqui"
		elif st.bridge_open(id):
			row["text"] = (str(isl.get("rule_text", "ponte aberta")).trim_suffix(".")) if id in neighbors() else "ponte aberta, pela %s" % D.ISLANDS[_map_via(par)]["name"]
			row["action"] = "ir"
		elif par != "" and not st.bridge_open(par):
			row["text"] = "sob as nuvens, além da %s" % D.ISLANDS[par]["name"]
		elif st.palace_level() < int(isl["bridge"]["level"]):
			row["text"] = "sob as nuvens (Palácio nível %d)" % int(isl["bridge"]["level"])
		else:
			row["text"] = "o Imperador decretou a ponte"

			row["cost"] = {"chave": 1} if int(st.res.get("chave", 0)) > 0 else isl["bridge"]["cost"]
			row["action"] = "ponte"
		rows.append(row)
	return rows


func _map_dialog() -> void :
	var rows: = _map_rows()
	for r: Dictionary in rows:
		r["here"] = r["id"] == st.island
	map_target = ""
	ui.open_map(rows)




func travel_to(to: String) -> void :
	if to == "" or to == st.island or not st.bridge_open(to):
		return
	var step: = to
	if not step in neighbors():

		step = st.parent_of(st.island)
		var walk: = to
		while walk != "" and walk != "central":
			if walk in neighbors():
				step = walk
				break
			walk = st.parent_of(walk)
	var off: = neighbor_offset(step)
	if off == Vector3.ZERO:
		return
	if mode != "":
		_end_mode()
	select(0)
	ui.open_shop(false)
	cam_vel = Vector3.ZERO
	travel_goal = to
	fly_goal = off + Vector3(0, 0, 1.5)
	cam_dist_goal = min(dist_max(), 34.0)


var travel_goal: = ""
func _fly(d: float) -> void :
	if fly_goal == Vector3.INF:
		if travel_goal != "" and travel_goal != st.island and not traveling:
			var g: = travel_goal
			travel_goal = ""
			travel_to(g)
		elif travel_goal == st.island:
			travel_goal = ""
		return
	if not touches.is_empty():

		fly_goal = Vector3.INF
		travel_goal = ""
		return
	var speed: = 400.0 if test_mode else 55.0
	cam_target = cam_target.move_toward(fly_goal, speed * d)
	if cam_target.distance_to(fly_goal) < 0.05:
		fly_goal = Vector3.INF



func _reload_island() -> void :
	_pre_cancel()
	for j: Dictionary in far_jobs.duplicate():
		_far_cancel(j["id"])
	for n: Node in to_free:
		if is_instance_valid(n):
			n.free()
	to_free.clear()
	views.clear();sigs.clear();hl_on.clear()
	for c: Node3D in critters.values() + helpers.values() + geese + beavers.values():
		c.free()
	critters.clear();helpers.clear();geese.clear();beavers.clear();beaver_job.clear()
	for id: int in marks:
		marks[id]["node"].free()
	marks.clear()
	cloud_nodes.clear()
	theme_nodes.clear()
	var sea: = get_node_or_null("mar_de_nuvens")
	if sea != null:
		sea.free()
	for id: String in bridge_nodes:
		bridge_nodes[id].free()
	bridge_nodes.clear()
	for id: String in fars:
		fars[id].free()
	fars.clear()
	live_root.free()
	live_root = Node3D.new()
	live_root.name = "ilha_viva"
	add_child(live_root)
	island = _terrain(st)
	live_root.add_child(island)
	_apply_theme()
	blen.clear()
	_build_far()
	_build_clouds()
	_recalc_bounds()
	sync()
	ui.refresh_hud()
	ui.refresh_shop()






func _swap_islands_to(to: String, off: Vector3) -> void :
	if pre.get("id", "") != to:
		_pre_start(to)
	if pre.is_empty():
		_reload_island()
		return
	if not pre["done"]:
		_pre_step(1 << 62)

	var prev: String = st.last_left

	for c: Node3D in critters.values() + helpers.values() + geese + beavers.values():
		_reap(c)
	critters.clear();helpers.clear();geese.clear();beavers.clear();beaver_job.clear()
	for id: int in marks:
		_reap(marks[id]["node"])
	marks.clear()
	for n: Node3D in hl_on:
		if is_instance_valid(n):
			set_highlight(n, HL_YELLOW, 0.0)
	hl_on.clear()
	if ghost:
		ghost.visible = false

	var old: = live_root
	old.name = "ilha_saindo_" + prev
	old.position = - off
	for id: int in views:
		views[id].set_meta("id", id)
		views[id].set_meta("sig", sigs.get(id, ""))
	views.clear();sigs.clear();cloud_nodes.clear();theme_nodes.clear()

	var nl: Node3D = pre["node"]
	pre = {}
	nl.name = "ilha_viva"
	nl.position = Vector3.ZERO
	nl.visible = true
	nl.process_mode = Node.PROCESS_MODE_INHERIT
	nl.remove_meta("maquete")
	live_root = nl
	for n: Node in nl.get_children():
		if n.get_script() == Island:
			island = n
		elif n.has_meta("id"):
			views[int(n.get_meta("id"))] = n
			sigs[int(n.get_meta("id"))] = str(n.get_meta("sig"))
		elif n.name.begins_with("nuvens_"):
			cloud_nodes[int(String(n.name).substr(7))] = n
		elif n.name == "pocas":
			theme_nodes.append(n)
	if fars.get(to, null) == nl:
		fars.erase(to)
	elif fars.has(to):
		_reap(fars[to])
		fars.erase(to)
	_far_cancel(to)

	var keep: = neighbors()
	for j: Dictionary in far_jobs.duplicate():
		if j["id"] in keep and j["id"] != prev:
			(j["node"] as Node3D).position -= off
		else:
			_far_cancel(j["id"])
	for id: String in fars.keys():
		if id in keep:
			fars[id].position -= off
		else:
			_reap(fars[id])
			fars.erase(id)

	fars[prev] = old
	_far_start(prev, old)
	far_bounds_of[prev] = bounds
	for id: String in keep:
		if not fars.has(id) and _far_job(id).is_empty():
			_far_start(id)

	var crossed: Node3D = bridge_nodes.get(to, null)
	bridge_nodes.erase(to)
	for id: String in bridge_nodes:
		bridge_nodes[id].free()
	bridge_nodes.clear()
	if crossed != null:
		crossed.position -= off
		bridge_nodes[prev] = crossed
	var bl: Variant = blen.get(to, null)
	blen.clear()
	if bl != null:
		blen[prev] = bl
	var sea: = get_node_or_null("mar_de_nuvens")
	if sea != null:
		sea.position -= off
	sea_dirty = true
	_apply_light()
	_recalc_bounds()
	_sync_alias()
	waking = true
	wake_left = 0
	sync()
	ui.refresh_hud()
	ui.refresh_shop()



func world_idle() -> bool:
	return (pre.is_empty() or pre["done"]) and far_jobs.is_empty() and to_free.is_empty() and not sea_dirty and not waking


func curtain_alpha() -> float:
	return ui.curtain.color.a


func _arrival(r: Dictionary) -> void :
	var title: String = D.ISLANDS[st.island]["name"]
	if r["first"]:
		var first_lines: = ["Primeira vez aqui. Está tudo por fazer: limpe o mato, construa, plante.", "O estoque é o mesmo da Ilha Central, e os armazéns das duas ilhas somam."]
		if D.ISLANDS[st.island].has("rule_text"):
			first_lines.append(D.ISLANDS[st.island]["rule_text"])
		ui.dialog(title, first_lines, {}, [["fechar", "Explorar", Ui.GREEN]])
		return
	var got: = _ready_parts(r)
	if got.is_empty():
		ui.toast("%s. Nada novo por aqui." % title, false)
	else:
		ui.dialog(title, ["Você ficou fora daqui por %s." % Ui.fmt_time(r["away"]), "; ".join(got) + "."], {}, [["fechar", "Vamos lá", Ui.GREEN]])


func _ready_parts(r: Dictionary) -> Array:
	var got: = []
	if r["obras"] > 0:
		got.append("%d obra%s concluída%s" % [r["obras"], "s" if r["obras"] > 1 else "", "s" if r["obras"] > 1 else ""])
	if r["maduros"] > 0:
		got.append("%d canteiro%s pronto%s para colher" % [r["maduros"], "s" if r["maduros"] > 1 else "", "s" if r["maduros"] > 1 else ""])
	if r["produtos"] > 0:
		got.append("%d produto%s esperando nas casas" % [r["produtos"], "s" if r["produtos"] > 1 else ""])
	return got




func go_park() -> void :
	if Flow.busy or mg_node != null or traveling:
		return
	if mode != "":
		_end_mode()
	select(0)
	_disarm()
	ui.open_festival(false)
	save_now()
	Flow.island_cam = {"target": cam_target, "dist": cam_dist_goal, "yaw": cam_yaw}
	Flow.new().go(self, "park", st, clock(), save_path, test_mode)


const MgShell = preload("res://scripts/minigames/shell.gd")
var mg_node: Control = null
var mg_id: = ""
var mg_shell: Control = null
var mg_free: = false
var mg_from_hub: = false
var mg_hidden: Array = []
var mg_world_off: Array = []





# view: "play" (começa a partida na hora) | "balcao" | "shop" | "colecao" |
# "missoes" | "desafio". level > 0 força uma fase (teste FARM_MG_LEVEL).
func open_minigame(id: String, free: = false, from_hub: = false, level: = 0, view: Variant = "play") -> bool:
	if mg_shell != null or mg_node != null or not MG.LIST.has(id):
		return false
	var info: Dictionary = MG.info(id)
	if not free:
		var err: String = st.mg_can(info, from_hub)
		# sem energia ainda abre o balcão (coleção, missões, loja); o resto barra
		if err != "" and err != "sem_energia" and not err.begins_with("falta_"):
			warn(err)
			return false
	_disarm()
	select(0)
	ui.open_hub(false)
	ui.open_festival(false)
	ui.open_shop(false)
	mg_id = id
	mg_free = free
	mg_from_hub = from_hub
	_mg_world(false)
	mg_shell = MgShell.new()
	mg_shell.setup(self, st, id)
	ui.root.add_child(mg_shell)
	ui.root.move_child(mg_shell, -1)
	if level > 0:
		mg_shell.screen = "play"
		if not mg_shell.start_run(false, level):
			mg_shell.show_balcao()
	else:
		mg_shell.open(view)
	return true



func mg_launch(opts: Variant = {}) -> String:
	if mg_node != null or mg_shell == null:
		return "ocupado"
	var o: Dictionary = opts if opts is Dictionary else {"level": int(opts)}
	var info: Dictionary = MG.info(mg_id)
	if not mg_free:
		var err: String = st.mg_start(mg_id, info, mg_from_hub)
		if err != "":
			return err
	var run: Dictionary = mg_shell.new_run(o)
	mg_node = MG.script_of(mg_id).new()
	mg_node.name = "minigame"
	mg_node.st = st
	mg_node.ctx = {"palace": st.palace_level(), "island": st.island, "featured": MG.featured(st.now) == mg_id}
	mg_node.ctx.merge(mg_shell.game_ctx(run), true)
	mg_node.finished.connect(_mg_done)
	mg_shell.host_game(mg_node)
	save_now()
	return ""



func _mg_world(on: bool) -> void :
	if not on:
		mg_hidden.clear()
		for c: Node in ui.root.get_children():
			if c is CanvasItem and (c as CanvasItem).visible:
				(c as CanvasItem).visible = false
				mg_hidden.append(c)
		mg_world_off.clear()
		for c: Node in get_children():
			if c is Node3D or c is WorldEnvironment:
				mg_world_off.append([c, c.get("visible"), c.process_mode])
				if c is Node3D:
					(c as Node3D).visible = false
				c.process_mode = Node.PROCESS_MODE_DISABLED
		get_viewport().disable_3d = true
	else:
		for c: Node in mg_hidden:
			if is_instance_valid(c):
				(c as CanvasItem).visible = true
		mg_hidden.clear()
		for e: Array in mg_world_off:
			if is_instance_valid(e[0]):
				var n: Node = e[0]
				if n is Node3D:
					(n as Node3D).visible = e[1]
				n.process_mode = e[2]
		mg_world_off.clear()
		get_viewport().disable_3d = false


func _mg_done(result: Dictionary) -> void :
	var id: = mg_id
	var got: Dictionary = st.mg_run_finish(id, result, MG.featured(st.now) == id, mg_shell.run if mg_shell != null else {})
	if mg_node != null:
		mg_node.queue_free()
	mg_node = null
	_after_change()
	save_now()
	if mg_shell != null:
		mg_shell.show_end(result, got, st.mg_last)



func mg_close() -> void :
	if mg_node != null:
		mg_node.queue_free()
		mg_node = null
	if mg_shell != null:
		mg_shell.queue_free()
		mg_shell = null
	mg_id = ""
	_mg_world(true)
	_after_change()



func _new_era(era: int) -> void :
	var pal: = item_pos(st.centre())
	focus_on(pal)
	cam_dist_goal = min(dist_max(), 34.0)
	for id: int in views:
		var v: Node3D = views[id]
		if st.items.has(id) and D.ITEMS[st.items[id]["kind"]]["cat"] == "build":
			_land(v)
			_confetti(v.position)
	for c: Node in get_tree().get_nodes_in_group("critters"):
		if c.has_method("poke"):
			c.poke()
	ui.dialog("%s!" % D.ERAS[era - 1]["name"], ["A fazenda virou vila: pedra nas paredes, ardósia azul nos telhados.", 
		"Novidades na loja: plantas, bichos, oficinas e ajudantes novos. Os limites de construção aumentaram."], {}, [["fechar", "Viva o Imperador!", Ui.GOLD.darkened(0.12)]])


func _confetti(pos: Vector3) -> void :
	for col: Color in [Color(1.0, 0.8, 0.2), Color(0.95, 0.3, 0.3), Color(0.4, 0.8, 1.0)]:
		var p: = CPUParticles3D.new()
		p.one_shot = true
		p.amount = 12
		p.lifetime = 1.1
		p.explosiveness = 0.95
		p.mesh = L.rbox(Vector3(0.12, 0.12, 0.03), 0.01)
		p.material_override = L.mat(col, {"emit": 0.6, "rim": 0.0})
		p.direction = Vector3.UP
		p.spread = 40.0
		p.initial_velocity_min = 5.0
		p.initial_velocity_max = 8.0
		p.angular_velocity_min = -400.0
		p.angular_velocity_max = 400.0
		p.gravity = Vector3(0, -12, 0)
		p.position = pos + Vector3(0, 1.0, 0)
		add_child(p)
		p.emitting = true
		get_tree().create_timer(2.0).timeout.connect(p.queue_free)


func _land(v: Node3D) -> void :
	v.scale = Vector3(0.7, 1.5, 0.7)
	var tw: = create_tween()
	tw.tween_property(v, "scale", Vector3(1.25, 0.7, 1.25), 0.09)
	tw.tween_property(v, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_dust(v.position)


func _dust(pos: Vector3) -> void :
	var p: = CPUParticles3D.new()
	p.one_shot = true
	p.amount = 14
	p.lifetime = 0.6
	p.explosiveness = 1.0
	p.mesh = L.sph(0.12, 6)
	p.material_override = L.mat(Color(0.93, 0.86, 0.7), {"emit": 0.4, "rim": 0.0})
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -5, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.position = pos + Vector3(0, 0.15, 0)
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)



func cam_dir() -> Vector3:
	return Vector3(sin(cam_yaw) * cos(PITCH), sin(PITCH), cos(cam_yaw) * cos(PITCH))


func _update_cam(d: float) -> void :
	if not fars.is_empty():
		cam_dist_goal = min(cam_dist_goal, dist_max())
	cam_dist = lerp(cam_dist, cam_dist_goal, min(1.0, d * 10.0)) if d > 0.0 else cam_dist_goal
	if touches.is_empty() and cam_vel.length() > 0.01:
		cam_target += cam_vel * d
		cam_vel = cam_vel.lerp(Vector3.ZERO, min(1.0, d * 5.0))
	var flat: = Vector2(cam_target.x, cam_target.z)
	if fars.is_empty() or mode != "":
		if flat.length() > bounds:
			flat = flat.normalized() * bounds
			cam_target = Vector3(flat.x, 0, flat.y)
			cam_vel = Vector3.ZERO
	else:

		var ok: = flat.length() <= bounds
		var best: = flat.normalized() * bounds
		for id: String in fars:
			if ok:
				break
			var o2: = Vector2(neighbor_offset(id).x, neighbor_offset(id).z)
			if o2 == Vector2.ZERO:
				continue
			var axis: = o2.normalized()
			var on_bridge: Vector2 = axis * clamp(flat.dot(axis), 0.0, GAP)
			var fb: float = far_bounds_of.get(id, BOUNDS)
			if (flat - o2).length() <= fb or (flat - on_bridge).length() <= 10.0:
				ok = true
				break
			var c2: = o2 + (flat - o2).normalized() * fb
			for c: Vector2 in [on_bridge, c2]:
				if (flat - c).length() < (flat - best).length():
					best = c
		if not ok:
			cam_target = Vector3(best.x, 0, best.y)
			cam_vel = Vector3.ZERO
	cam.position = cam_target + cam_dir() * cam_dist
	cam.look_at(cam_target, Vector3.UP)



func ground_at(pos: Vector2) -> Vector3:
	var o: = cam.project_ray_origin(pos)
	var dir: = cam.project_ray_normal(pos)
	if abs(dir.y) < 0.0001:
		return cam_target
	return o + dir * ( - o.y / dir.y)


func screen_of(world: Vector3) -> Vector2:
	return cam.unproject_position(world)


func _pan(from: Vector2, to: Vector2, d: float) -> void :

	var delta: = ground_at(from) - ground_at(to)
	cam_target += delta
	cam_vel = cam_vel.lerp(delta / max(d, 0.001), 0.5)
	_update_cam(0.0)


func zoom(factor: float) -> void :
	cam_dist_goal = clamp(cam_dist_goal * factor, DIST_MIN, dist_max())


func _unhandled_input(ev: InputEvent) -> void :
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if ui.hit(ev.position):
				blocked[ev.index] = true
				return
			touches[ev.index] = ev.position
			if touches.size() == 1:
				press_pos = ev.position
				moved = false
				cam_vel = Vector3.ZERO
				ghost_drag = mode != "" and _ghost_hit(ev.position)
				sel_press = mode == "" and selected != 0 and st.item_at(Island.world_to_cell(ground_at(ev.position))) == selected
				sweep = ""
				if mode == "":
					var pid: int = st.item_at(Island.world_to_cell(ground_at(ev.position)))
					if pid != 0 and st.items[pid]["kind"] == "canteiro" and st.items[pid]["job"] == "":
						var stg: int = st.crop_stage(st.items[pid])
						if stg == 2:
							sweep = "harvest"
						elif stg == -1 and armed != "":
							sweep = "plant"
				if ghost_drag:
					grab_off = Island.footprint_center(ghost_cell.x, ghost_cell.y, st.size_of(ghost_kind, ghost_rot)) - ground_at(ev.position)
					chain_from = ghost_cell
			else:
				moved = true
				ghost_drag = false
				pinch_d = _pinch()
				pinch_a = _pinch_angle()
		else:
			if blocked.has(ev.index):
				blocked.erase(ev.index)
				return
			if not touches.has(ev.index):

				return
			touches.erase(ev.index)
			if touches.is_empty():
				if not moved:
					tap(ev.position)
				ghost_drag = false
	elif ev is InputEventScreenDrag and touches.has(ev.index):
		var prev: Vector2 = touches[ev.index]
		touches[ev.index] = ev.position
		if touches.size() == 1:
			if not moved and ev.position.distance_to(press_pos) > TAP_SLOP:
				moved = true
				if sel_press and sweep == "":

					var id: = selected
					start_move(id)
					ghost_drag = true
					grab_off = item_pos(st.items[id]) - ground_at(press_pos)
			if moved and ghost_drag:
				_ghost_follow(ev.position)
			elif moved and sweep != "":
				_sweep_at(press_pos)
				_sweep_at(ev.position)
			elif moved:
				_pan(prev, ev.position, get_process_delta_time())
		elif touches.size() == 2:
			var nd: = _pinch()
			if pinch_d > 1.0 and nd > 1.0:
				cam_dist_goal = clamp(cam_dist_goal * pinch_d / nd, DIST_MIN, dist_max())
				cam_dist = cam_dist_goal
			pinch_d = nd

			var na: = _pinch_angle()
			rotate_view(wrapf(na - pinch_a, - PI, PI))
			pinch_a = na
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_RIGHT:
		rmb = ev.pressed
	elif ev is InputEventMouseMotion and rmb:
		rotate_view(ev.relative.x * 0.008)
	elif ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(0.9)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(1.1)
	elif ev is InputEventMagnifyGesture:
		zoom(1.0 / ev.factor)


func _pinch_angle() -> float:
	var ps: = touches.values()
	return (ps[1] - ps[0]).angle() if ps.size() >= 2 else 0.0


func rotate_view(a: float) -> void :
	cam_yaw = wrapf(cam_yaw + a, - PI, PI)
	_update_cam(0.0)
	ui.show_view_reset(abs(wrapf(cam_yaw - YAW, - PI, PI)) > 0.05)


func reset_view() -> void :
	var from: = cam_yaw
	var to: = from + wrapf(YAW - from, - PI, PI)
	var tw: = create_tween()
	tw.tween_method( func(v: float): cam_yaw = v;_update_cam(0.0), from, to, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback( func(): cam_yaw = YAW;ui.show_view_reset(false))


func _pinch() -> float:
	var ps: = touches.values()
	return ps[0].distance_to(ps[1]) if ps.size() >= 2 else 0.0


var proc_ms: = 0.0
func _process(d: float) -> void :
	var t_proc: = Time.get_ticks_usec()
	L.prefetch_tick()
	if test_mode:
		clock_t += d
	st.tick(clock())
	if not st.events.is_empty():
		_after_change()
	if mg_shell != null:
		# Fase 7: minigame na frente (ilha escondida, 3D desligado): só o relógio,
		# o contador de qps e o salvamento; câmera, LOD, destaques, gansos, HUD e
		# as ilhas distantes (até 6 ms/quadro) esperam o minigame fechar
		_perf_tick(d)
		save_t += d
		if dirty and save_t > 2.0:
			save_t = 0.0
			save_now()
		proc_ms = (Time.get_ticks_usec() - t_proc) / 1000.0
		return
	if ghost and mode == "place":
		ghost.position.y = 0.12 + sin(Time.get_ticks_msec() * 0.006) * 0.06
	_fly(d)
	_cross_if_needed()
	_far_tick()
	if waking:
		_wake_tick()
	_perf_tick(d)
	_update_highlights(d)
	_tutorial_pointer()
	_update_timers()
	_update_geese(d)
	hud_t += d
	if hud_t > 0.5:
		hud_t = 0.0
		ui.refresh_hud()

		for id: int in st.items:
			if st.items[id]["crop"] != "" and sigs.get(id, "") != _sig(st.items[id]):
				sync()
				break
		_update_marks()
		ui.refresh_decrees()
		ui.refresh_craft()
		_tutorial_tick()
		if selected != 0 and ui.ctx_bar.visible and st.items.has(selected) and _animal_of(st.items[selected]["kind"]) != "" and st.items[selected]["job"] == "":
			var hs2: Dictionary = st.house_status(selected)
			var key2: = "%d|%d" % [hs2["fome"], hs2["pronto"]]
			if key2 != ctx_key:

				_show_ctx()
			else:
				ui.ctx_info.text = "%s  ·  nível %d" % [_house_info(_animal_of(st.items[selected]["kind"]), hs2), st.items[selected]["level"]]
		if selected != 0 and ui.ctx_bar.visible and st.items.has(selected) and st.items[selected]["crop"] != "":
			ui.ctx_info.text = "%s  ·  pronto em %s" % [D.CROPS[st.items[selected]["crop"]]["name"], Ui.fmt_time(st.crop_left(st.items[selected]))]
	save_t += d
	if dirty and save_t > 2.0:
		save_t = 0.0
		save_now()
	_update_cam(d)
	_lod_tick(d)
	proc_ms = (Time.get_ticks_usec() - t_proc) / 1000.0
