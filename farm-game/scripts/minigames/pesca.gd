extends "res://scripts/minigames/base.gd"

# ============================================================================
# PESCARIA (Fase 6) — partida sorteada
# ============================================================================
# A semente (ctx.run.seed) sorteia uma ROTA de pontos de pesca (águas de
# sempre e de bônus), com clima, eventos (cardume, tempestade), um chefe no
# meio e o CHEFE FINAL. Vitória = pescar o chefe final. Cada peixe que escapa
# gasta uma linha do carretel; sem linha, a partida acaba.
#   regras e dados ........ pesca_dados.gd (PD)  — puro, testável
#   pescadores e loja ..... pesca_arte.gd (ART) — desenho dos 7 heróis e itens
#   este arquivo .......... fases da partida, toque, desenho do lago
# ============================================================================

const PD = preload("res://scripts/minigames/pesca_dados.gd")
const ART = preload("res://scripts/minigames/pesca_arte.gd")
const SPR = preload("res://scripts/minigames/sprites.gd")

const INFO: = {"name": "Pescaria", "genre": "pesca de timing", "level": 1, "island": "",
	"desc": "Viaje por lagos, rios, mares e águas mágicas, fisgue na hora certa e pesque o chefe no fim.",
	"cost": {"energia": 1}, "hint": "peixes e moedas"}

const RUN_MODE: = true

# tema do menu (uma "fase" só: a partida sorteada)
const WORLDS: = [
	{"name": "Pescaria", "from": 1, "to": 1, "stars_needed": 0, "bg": Color(0.2, 0.4, 0.2), "accent": Color(0.45, 0.85, 0.35)},
]
# itens antigos da loja (continuam valendo; os novos são GEAR)
const SHOP: = [
	{"id": "vara_reforcada", "name": "Vara Reforçada", "kind": "mecanica", "price": 14,
		"desc": "Vara de bambu com fita isolante: a faixa verde fica 25% maior em toda briga."},
	{"id": "boia_sino", "name": "Boia com Sininho", "kind": "mecanica", "price": 10,
		"desc": "Plim! Avisa um instante antes da mordida e dá mais tempo para fisgar."},
	{"id": "minhocao", "name": "Minhocão Premium", "kind": "boost", "price": 4, "n": 2,
		"desc": "Isca para um ponto de pesca: peixes raros e lendários aparecem bem mais. Toque nela antes de lançar."},
	{"id": "linha_aco", "name": "Linha de Aço", "kind": "boost", "price": 5, "n": 2,
		"desc": "Para uma partida: o primeiro peixe que escapar não gasta linha."},
	{"id": "boia_patinho", "name": "Boia de Patinho", "kind": "skin", "price": 12, "slot": "skin",
		"desc": "Troca a boia por um patinho de borracha. Os peixes acham ridículo (e mordem igual)."},
]

const ROSTER: = PD.ROSTER
const GEAR: = PD.GEAR
const BOSS_NAMES: = PD.BOSS_NAMES
const TRAIL: = PD.TRAIL
const FISH: = PD.FISH
const RARITY: = PD.RARITY
const MODS: = PD.MODS
const ROD_K: = PD.ROD_K
const BELL_WARN: = 0.55
const BOSS_MARKS: = PD.BOSS_MARKS
const CAST_T: = PD.CAST_T
const DT: = PD.DT
# robô: passos de lógica por quadro (a partida de 5–10 min cabe no teste)
const AUTO_PACE: = 8
const PREVIEW_PACE: = 1


static func levels() -> Array:
	return [{"name": "Partida sorteada"}]


static func missions() -> Array:
	return PD.MISSIONS


static func collection() -> Array:
	var out: Array = []
	for f: Dictionary in PD.all_fish():
		out.append({"id": "peixe_" + String(f["id"]), "name": String(f["name"]), "color": f["color"],
			"color2": f.get("color2", f["color"]), "rare": String(f.get("rarity", "comum")), "shape": "peixe"})
	return out


static func draw_hero(ci: CanvasItem, hero_id: String, level: int, rect: Rect2, t: float) -> void:
	ART.draw_hero(ci, hero_id, level, rect, t)


static func draw_shop_item(ci: CanvasItem, item_id: String, rect: Rect2, t: float) -> bool:
	return ART.draw_shop_item(ci, item_id, rect, t)


static func species(id: String) -> Dictionary:
	return PD.species(id)


static func kg_text(kg: float) -> String:
	return PD.kg_text(kg)


static func difficulty(rarity: String) -> Dictionary:
	return PD.RARITY[rarity]


static func inside(z: Dictionary, fy: float) -> bool:
	return PD.inside(z, fy)


static func wind_at(fg: Dictionary) -> float:
	return PD.wind_at(fg)


static func dex_total() -> int:
	return PD.dex_total()


# ---------------------------------------------------------------- layout

const LEFT: = Rect2(16, 12, 236, 616)
const SCENE: = Rect2(266, 12, 760, 616)
const BAR: = Rect2(1040, 12, 224, 616)
const TRACK: = Rect2(1070, 74, 84, 470)
const PROG: = Rect2(1176, 74, 30, 470)
const POND_C: = Vector2(646, 282)
const POND_R: = Vector2(322, 212)
const ROD_BASE: = Vector2(662, 590)
const ROD_TIP: = Vector2(724, 446)
const BAIT_BTN: = Rect2(30, 500, 208, 50)
const DEX_BTN: = Rect2(30, 560, 208, 54)
const DEX_CARD: = Rect2(40, 10, 1200, 620)
const HERO_R: = Rect2(532, 462, 156, 156)
const INK: = Color(0.2, 0.1, 0.07)

# ---------------------------------------------------------------- estado da partida

var plan: Dictionary = {}
var kit: Dictionary = {}
var spot_i: = 0
var spot: Dictionary = {}
var wi: = 0
var mod: = ""
var event: = ""
var cast_i: = 0
var spot_casts: = 0
var boss_pending: = false
var boss_cast: = false
var boss_kind: = ""
var boss_try: = 0
var chances: = 3
var lines: = 4
var lines0: = 4
var free_esc: = 0
var lost: = false
var win: = false
var stars: = 0
var catches: Array = []
var bosses_won: Array = []
var school_n: = 0
var extra_n: = 0
var treasure_now: = 0
var fish_rng: = RandomNumberGenerator.new()
var hero_look: = "pato"
var hero_lv: = 1

var phase: = "intro"
var pt: = 0.0
var fish: Dictionary = {}
var kg_now: = 0.0
var fight: Dictionary = {}
var holding: = false
var auto: = false
var demo: = false
var react: = 0.25
var wait_t: = 2.0
var nibble_t: = 0.0
var bob: = Vector2.ZERO
var bob_from: = ROD_TIP
var msg: = ""
var last: = ""
var pecked: = false
var hit_msg: = ""
var hit_t: = 0.0
var rings: Array = []
var drops: Array = []
var time: = 0.0
var dex0: Dictionary = {}
var dex: Dictionary = {}
var new_ids: Array = []
var rec_ids: Array = []
var dex_open: = false
var dex_new: = false
var dex_rec: = false

var rod: = false
var bell: = false
var duck: = false
var bait_on: = false

var canvas: Control
# partes vivas do painel da esquerda (posições achadas ao refazer a "foto")
var lp_dyn: Array = []
var bgl: Control
var font: Font
var sb_paper: StyleBoxFlat
var sb_frame: StyleBoxFlat
var sb_card: StyleBoxFlat
var pads: Array = []
var pond_cache: = {}
var drops_rain: Array = []
static var _unit: = {}


func build() -> void:
	font = L.font(800)
	sb_paper = Ui.sbox(Ui.PAPER, INK, 18, 3)
	sb_frame = Ui.sbox(Color(0.54, 0.35, 0.2), INK, 18, 4)
	sb_card = Ui.sbox(Ui.PAPER, INK, 22, 4)
	var run: = run_ctx()
	var seed: = int(run.get("seed", ctx.get("seed", 7)))
	var pim: = pimenta()
	var minutes: = int(run.get("minutes_target", 5 + pim))
	rod = has_item("vara_reforcada")
	bell = has_item("boia_sino")
	duck = equipped("skin") == "boia_patinho"
	var linha: = item_count("linha_aco") > 0 and use_item("linha_aco")
	var gear: = {}
	var gv: Variant = run.get("gear", [])
	if gv is Array:
		for e: Variant in gv:
			if e is Dictionary:
				gear[String(e.get("id", ""))] = int(e.get("level", 0))
	var hero: = run_hero()
	if ctx.get("preview", false) and hero.is_empty():
		# prévia no Parque: um pescador diferente a cada vez
		var hd: Dictionary = PD.ROSTER[absi(seed) % PD.ROSTER.size()]
		var hl: = 1 + absi(seed / 7) % 10
		hero = {"id": hd["id"], "level": hl, "stats": prog_stats(hd, hl), "powers": []}
	hero_look = String(hero.get("id", "pato"))
	if PD.hero_def(hero_look).is_empty() or hero_look == "":
		hero_look = "pato"
	hero_lv = int(hero.get("level", 1))
	kit = PD.make_kit(hero, gear, pim, {"rod": rod, "bell": bell, "linha": linha})
	var meta: Dictionary = progress().get("meta", {})
	dex0 = (meta.get("dex", {}) as Dictionary).duplicate(true) if meta.get("dex") is Dictionary else {}
	dex = dex0.duplicate(true)
	var col: Dictionary = meta.get("col", {}) if meta.get("col") is Dictionary else {}
	plan = PD.gen_run(seed, pim, minutes, kit, {"dex_n": PD.dex_count(dex0, col)})
	lines = int(plan["lines"])
	lines0 = lines
	chances = int(plan["chances"])
	free_esc = int(kit.get("free_escape", 0))
	fish_rng.seed = seed + 1
	rng.seed = seed
	var deco: = RandomNumberGenerator.new()
	deco.seed = 5
	for i in 70:
		drops_rain.append([deco.randf(), deco.randf(), deco.randf_range(0.7, 1.3)])
	bgl = add_layer(_paint_bg)
	bgl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(bgl.queue_redraw)
	canvas = Control.new()
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.draw.connect(_paint)
	canvas.gui_input.connect(_input_lake)
	body.add_child(canvas)
	var first: = 0
	if ctx.get("preview", false):
		first = absi(seed) % maxi(1, PD.spot_count(plan) - 1)
	_start_spot(first)
	set_process(true)


static func prog_stats(hd: Dictionary, lv: int) -> Dictionary:
	var out: = {}
	for k: Variant in hd.get("base", {}):
		out[k] = float(hd["base"][k]) + float(hd.get("growth", {}).get(k, 0.0)) * (lv - 1)
	return out


func _start_spot(i: int) -> void:
	spot_i = i
	spot = plan["spots"][i]
	wi = int(spot["water"])
	mod = String(spot["mod"])
	event = String(spot["event"])
	cast_i = 0
	spot_casts = int(spot["casts"]) + (PD.SCHOOL_CASTS + int(kit.get("net_long", 0)) if event == "cardume" else 0)
	boss_kind = String(spot["boss_kind"])
	boss_pending = boss_kind != ""
	boss_try = 0
	boss_cast = false
	bait_on = false
	fight = {}
	pond_cache.clear()
	pads.clear()
	var deco: = RandomNumberGenerator.new()
	deco.seed = 5 + wi
	for p: Array in [[-0.62, -0.38, 30.0, true], [0.7, -0.2, 26.0, false], [-0.78, 0.3, 24.0, false], [0.52, 0.48, 32.0, true],
			[-0.25, 0.7, 20.0, false], [0.18, -0.72, 22.0, false], [0.84, 0.28, 18.0, true], [-0.48, -0.72, 18.0, false]]:
		pads.append([POND_C + Vector2(p[0] * POND_R.x, p[1] * POND_R.y), p[2], deco.randf() * TAU, p[3]])
	for k: float in [1.12, 1.1, 1.0, 0.84, 0.66, 0.48, 0.3]:
		pond_cache[k] = _pond_pts(k)
	if bgl:
		bgl.queue_redraw()
	_to("intro")


func school() -> bool:
	return event == "cardume" and not boss_cast


func water() -> Dictionary:
	return PD.WATERS[wi]


func dark() -> bool:
	if int(kit.get("night_vision", 0)) > 0:
		return false
	return bool(MODS[mod].get("dark", false)) or bool(PD.WATER_FX.get(wi, {}).get("dark", false))


func _to(p: String) -> void:
	phase = p
	pt = 0.0
	match p:
		"intro": msg = String(water()["name"])
		"chefe": msg = "CHEFE: %s!" % String(PD.BOSS_NAMES.get(spot["boss"], "?"))
		"pronto": msg = ("Toque para lançar no chefe!" if _boss_next() else "Toque no lago para lançar a linha")
		"lancando": msg = "Lá vai!"
		"esperando": msg = "Cardume! Já vai morder..." if school() else "Espere a boia afundar..."
		"mordeu": msg = "FISGA! Toque já!"
		"briga": msg = "CHEFE! Segure firme!" if fight.get("boss", false) else "Segure para subir a faixa verde!"
		"cedo": msg = "Cedo demais! O peixe riu da sua cara."


func _boss_next() -> bool:
	return boss_pending and cast_i >= spot_casts


func _input_lake(ev: InputEvent) -> void:
	if done or auto:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		holding = ev.pressed
		if not ev.pressed:
			return
		var p: Vector2 = ev.position
		if dex_open:
			dex_open = false
			holding = false
			return
		if _dex_ok() and DEX_BTN.has_point(p):
			dex_open = true
			holding = false
			return
		if _bait_ok() and BAIT_BTN.has_point(p):
			use_bait()
			holding = false
			return
		tap()


func _dex_ok() -> bool:
	return phase in ["intro", "pronto", "resultado"]


func _bait_ok() -> bool:
	return not bait_on and phase in ["intro", "pronto"] and item_count("minhocao") > 0 and not _boss_next()


func use_bait() -> bool:
	if bait_on or not use_item("minhocao"):
		return false
	bait_on = true
	msg = "Minhocão na linha: os raros estão de olho!"
	return true


func tap() -> void:
	match phase:
		"intro":
			if pt > 0.3:
				_after_intro()
		"chefe":
			if pt > 0.3:
				_to("pronto")
		"pronto":
			_cast()
		"esperando":
			_to("cedo")
		"mordeu":
			_hook()
		"resultado":
			if pt > 0.6:
				_next()


func _after_intro() -> void:
	if _boss_next():
		_to("chefe")
	else:
		_to("pronto")


func _cast() -> void:
	boss_cast = _boss_next()
	if boss_cast:
		fish = PD.species(String(spot["boss"]))
		wait_t = rng.randf_range(1.0, 1.6)
	else:
		fish = PD.pick_fish(spot, kit, fish_rng, bait_on, school())
		wait_t = PD.wait_time(rng, kit, school())
		if auto:
			wait_t = minf(wait_t, rng.randf_range(0.8, 1.6))
	fight = {}
	pecked = false
	bob_from = ROD_TIP
	bob = POND_C + Vector2(rng.randf_range(-210, 190), rng.randf_range(-150, 20))
	nibble_t = rng.randf_range(0.5, 1.0)
	_to("lancando")


func _hook() -> void:
	if not boss_cast and PD.peck(fish, kit, rng):
		pecked = true
		_splash(bob, 12)
		_land("pego")
		return
	fight = PD.fight_new(fish, rng, spot, kit, boss_kind if boss_cast else "", school())
	_splash(bob, 10)
	_to("briga")


func _add_catch(f: Dictionary) -> void:
	var c: = {"f": f, "kg": PD.roll_kg(f, fish_rng), "w": wi, "coin": float(kit.get("coin", 1.0)),
		"ice2": wi == PD.W_GELO and int(kit.get("ice_king", 0)) > 0}
	catches.append(c)
	var dx: = PD.dex_add(dex, [c])
	dex = dx["dex"]
	if not dx["novos"].is_empty() and not f["id"] in dex0 and not f["id"] in new_ids:
		new_ids.append(f["id"])


func _land(res: String) -> void:
	last = res
	dex_new = false
	dex_rec = false
	extra_n = 0
	treasure_now = 0
	if boss_cast:
		boss_try += 1
		if res == "pego":
			kg_now = 0.0
			_add_catch(fish)
			kg_now = float(catches[-1]["kg"])
			bosses_won.append(String(fish["id"]))
			boss_pending = false
			dex_new = String(fish["id"]) in new_ids
			if boss_kind == "final":
				win = true
			_splash(bob, 20)
		else:
			if boss_kind == "meio":
				boss_pending = false
				res = "chefe_fugiu"
			else:
				chances -= 1
				if chances <= 0:
					lost = true
				res = "chefe_fugiu"
	else:
		cast_i += 1
		if res == "pego":
			var had: bool = fish["id"] in dex
			var prev_kg: = float(dex.get(fish["id"], {}).get("kg", 0.0))
			_add_catch(fish)
			kg_now = float(catches[-1]["kg"])
			dex_new = not had and not fish["id"] in dex0
			dex_rec = had and kg_now > prev_kg
			if dex_rec and not fish["id"] in rec_ids:
				rec_ids.append(fish["id"])
			if school():
				school_n += 1
				var more: = int(kit.get("net", 0)) + int(kit.get("school_double", 0))
				for k in more:
					_add_catch(PD.pick_fish(spot, kit, fish_rng, false, true))
					school_n += 1
					extra_n += 1
			if rng.randf() < float(kit.get("treasure", 0.0)):
				treasure_now = 40
				catches[-1]["bonus"] = treasure_now
			_splash(bob, 14)
		elif res == "fugiu":
			if free_esc > 0:
				free_esc -= 1
				res = "salvo"
			else:
				lines -= 1
				if lines <= 0:
					lost = true
	last = res
	_to("resultado")
	match res:
		"pego": msg = "Pegou no bico!" if pecked else "Pegou!"
		"fugiu": msg = "Escapou! -1 linha"
		"salvo": msg = "Escapou, mas a linha aguentou!"
		"isca": msg = "O peixe roubou a isca!"
		"chefe_fugiu": msg = "O chefe escapou!" if boss_kind == "final" else "O chefe do meio fugiu!"


func _next() -> void:
	if win or lost:
		stars = 0
		if win:
			stars = 1 + (1 if lines >= lines0 - 1 else 0) + (1 if boss_try <= 1 else 0)
		_to("fim")
		msg = "Chefe pescado!" if win else ("Acabou a linha!" if lines <= 0 else "O chefe venceu desta vez!")
		return
	if cast_i < spot_casts or boss_pending:
		if _boss_next() and boss_try == 0:
			_to("chefe")
		else:
			_to("pronto")
		return
	if spot_i + 1 < PD.spot_count(plan):
		_start_spot(spot_i + 1)
	else:
		_to("fim")


func casts_left() -> int:
	return maxi(0, spot_casts - cast_i)


func _end() -> void:
	var tk: = new_ids.size()
	for b: String in bosses_won:
		if not b in dex0:
			tk += 2
	if "ronronar" in (kit.get("powers", []) as Array):
		tk += new_ids.size()
	var col: Array = []
	for c: Dictionary in catches:
		var cid: = "peixe_" + String(c["f"]["id"])
		if not cid in col:
			col.append(cid)
	var extra: = {"stars": stars, "tickets": tk, "progress_meta": {"dex": dex}, "col": col,
		"stats": PD.run_stats(catches, bosses_won, school_n), "bosses": bosses_won.duplicate(), "time": time}
	finish(win, PD.rewards_for(catches), PD.score_for(catches, lines if win else 0), extra)


func _splash(p: Vector2, n: int) -> void:
	rings.append([p, 0.0])
	for i in n:
		var a: = rng.randf_range(PI * 1.1, PI * 1.9)
		drops.append([p, Vector2(cos(a), sin(a)) * rng.randf_range(60, 170), rng.randf_range(0.35, 0.6)])


func _process(d: float) -> void:
	if canvas == null:
		return
	d = minf(d, 0.05)
	var steps: = 1
	if auto:
		steps = PREVIEW_PACE if ctx.get("preview", false) else AUTO_PACE
	for s in steps:
		_tick(d)
		if done:
			break
	canvas.queue_redraw()


func _tick(d: float) -> void:
	time += d
	pt += d
	hit_t = maxf(0.0, hit_t - d)
	for rg: Array in rings:
		rg[1] += d
	rings = rings.filter(func(rg: Array) -> bool: return rg[1] < 1.4)
	for dp: Array in drops:
		dp[0] += dp[1] * d
		dp[1].y += 420.0 * d
		dp[2] -= d
	drops = drops.filter(func(dp: Array) -> bool: return dp[2] > 0.0)
	if done or dex_open:
		return
	match phase:
		"intro":
			if pt > (1.0 if auto else 3.2):
				_after_intro()
		"chefe":
			if pt > (1.2 if auto else 3.0):
				_to("pronto")
		"pronto":
			if auto and pt > 0.4:
				tap()
		"lancando":
			if pt >= CAST_T:
				_splash(bob, 6)
				_to("esperando")
		"esperando":
			nibble_t -= d
			if nibble_t <= 0.0:
				rings.append([bob, 0.6])
				nibble_t = rng.randf_range(0.6, 1.2)
			if pt >= wait_t:
				_splash(bob, 8)
				_to("mordeu")
		"mordeu":
			if auto and pt >= react:
				tap()
			elif pt >= PD.bite_window(spot, fish, kit) * (1.0 if not boss_cast else 1.3):
				_land("isca")
		"briga":
			if auto or demo:
				holding = PD.auto_hold(fight)
			var res: = PD.fight_step(fight, holding, d, rng)
			var hit: = String(fight.get("last_hit", ""))
			if hit != "":
				fight["last_hit"] = ""
				_boss_hit(hit)
			if fmod(time, 0.35) < d:
				rings.append([bob, 0.3])
			if res != "":
				_land(res)
		"cedo":
			if pt > 1.2:
				_to("pronto")
		"resultado":
			if (auto and pt > 1.2) or pt > 4.0:
				_next()
		"fim":
			if pt > 2.2:
				_end()


const HIT_TEXT: = {"puxao": "O tubarão puxou a faixa!", "roubo": "O polvo roubou a barra!", "tinta": "Jato de tinta!",
	"choque": "Choque! A faixa encolheu!", "acordou": "A baleia acordou!", "dormiu": "Zzz... dormiu de novo",
	"falhou": "A Capivara acalmou o chefe!", "patada": "PATADA!"}


func _boss_hit(hit: String) -> void:
	hit_msg = String(HIT_TEXT.get(hit, ""))
	hit_t = 1.4
	if hit in ["roubo", "choque", "puxao", "patada"]:
		_splash(bob, 8)


# Para testes e prints: monta uma cena da água w (e, com boss_id, já na briga
# contra o chefe). ev/md trocam evento e clima do ponto.
func test_scene(w: int, boss_id: = "", ev: = "", md: = "") -> void:
	var sp: Dictionary = (plan["spots"][spot_i] as Dictionary).duplicate()
	sp["water"] = w
	sp["event"] = ev
	sp["mod"] = md
	sp["boss"] = boss_id
	sp["boss_kind"] = "final" if boss_id != "" else ""
	sp["casts"] = 0 if boss_id != "" else 4
	plan["spots"][spot_i] = sp
	demo = true
	_start_spot(spot_i)
	if boss_id != "":
		_to("pronto")
		_cast()
		_hook()
	else:
		_to("pronto")


func autoplay() -> void:
	auto = true
	react = rng.randf_range(0.2, 0.32)
	while not done:
		await get_tree().process_frame


# ============================================================================ desenho

func _ext() -> Rect2:
	var k: = maxf(0.01, _frame_k)
	var sz: = size if size.x > 1.0 else LOGICAL
	return Rect2( - body.position / k, sz / k).grow(2.0)


func _text(pos: Vector2, s: String, sz: int, col: Color, w: = 0.0, outline: = 0, ocol: = INK, cv: CanvasItem = null) -> void :
	var c: = cv if cv != null else canvas
	var al: = HORIZONTAL_ALIGNMENT_CENTER if w > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	var x: = pos.x - w * 0.5 if w > 0.0 else pos.x
	if outline > 0:
		c.draw_string_outline(font, Vector2(x, pos.y), s, al, w if w > 0.0 else -1.0, sz, outline, ocol)
	c.draw_string(font, Vector2(x, pos.y), s, al, w if w > 0.0 else -1.0, sz, col)


static func _unit_circle(n: int) -> PackedVector2Array:
	var u: PackedVector2Array = _unit.get(n, PackedVector2Array())
	if u.is_empty():
		for i in n:
			var a: = TAU * i / n
			u.append(Vector2(cos(a), sin(a)))
		_unit[n] = u
	return u


static func _ellipse(c: Vector2, r: Vector2, n: = 28, rot: = 0.0) -> PackedVector2Array:
	var u: = _unit_circle(n)
	var pts: = PackedVector2Array()
	pts.resize(n)
	if rot == 0.0:
		for i in n:
			pts[i] = c + u[i] * r
	else:
		for i in n:
			pts[i] = c + (u[i] * r).rotated(rot)
	return pts


func _blob(pts: PackedVector2Array, fill: Color, line: = INK, w: = 3.0, cv: CanvasItem = null) -> void :
	var c: = cv if cv != null else canvas
	c.draw_colored_polygon(pts, fill)
	if w > 0.0:
		var closed: = pts.duplicate()
		closed.append(pts[0])
		c.draw_polyline(closed, line, w, true)



func _pond_pts(k: float, n: = 64) -> PackedVector2Array:
	var pts: = PackedVector2Array()
	for i in n:
		var a: = TAU * i / n
		var p: Vector2
		if wi == 3:
			var cx: = cos(a)
			var sy: = sin(a)
			p = Vector2(signf(cx) * pow(absf(cx), 0.45), signf(sy) * pow(absf(sy), 0.45))
		elif wi == PD.W_GELO:
			# buraco no gelo: borda quebrada em lascas
			var jag: = 1.0 + (0.05 if i % 4 == 0 else 0.0) + 0.03 * sin(7.0 * a)
			p = Vector2(cos(a), sin(a)) * jag
		elif wi == PD.W_NUVENS:
			# lago de nuvem: borda fofinha
			var puff: = 1.0 + 0.06 * absf(sin(6.0 * a))
			p = Vector2(cos(a), sin(a)) * puff
		else:
			var wob: = 1.0 + 0.05 * sin(3.0 * a + 1.0) + 0.03 * sin(5.0 * a + 2.0)
			p = Vector2(cos(a), sin(a)) * wob
		pts.append(POND_C + p * POND_R * k)
	return pts


func _pond(k: float) -> PackedVector2Array:
	if not pond_cache.has(k):
		pond_cache[k] = _pond_pts(k)
	return pond_cache[k]


const WATER: = [
	[Color(0.56, 0.88, 0.92), Color(0.38, 0.75, 0.9), Color(0.26, 0.62, 0.87), Color(0.18, 0.5, 0.8), Color(0.13, 0.41, 0.72)], 
	[Color(0.5, 0.82, 0.78), Color(0.34, 0.7, 0.72), Color(0.24, 0.58, 0.66), Color(0.17, 0.48, 0.6), Color(0.12, 0.4, 0.54)], 
	[Color(0.45, 0.78, 0.95), Color(0.3, 0.62, 0.9), Color(0.2, 0.5, 0.84), Color(0.14, 0.4, 0.75), Color(0.1, 0.32, 0.66)], 
	[Color(0.6, 0.9, 0.88), Color(0.42, 0.8, 0.82), Color(0.3, 0.68, 0.78), Color(0.22, 0.56, 0.72), Color(0.16, 0.46, 0.66)], 
	[Color(0.7, 0.92, 0.98), Color(0.5, 0.8, 0.94), Color(0.34, 0.66, 0.88), Color(0.22, 0.52, 0.8), Color(0.14, 0.4, 0.7)], 
	[Color(0.36, 0.3, 0.58), Color(0.28, 0.22, 0.5), Color(0.2, 0.16, 0.42), Color(0.15, 0.11, 0.34), Color(0.1, 0.07, 0.26)], 
	[Color(0.5, 0.6, 0.32), Color(0.4, 0.5, 0.26), Color(0.32, 0.42, 0.22), Color(0.25, 0.34, 0.18), Color(0.2, 0.27, 0.15)], 
	[Color(1.0, 0.92, 0.98), Color(0.92, 0.86, 1.0), Color(0.82, 0.8, 1.0), Color(0.72, 0.76, 1.0), Color(0.62, 0.7, 0.98)], 
]



# Sprite de IA centrado em p, cabendo em w x h (flip < 0 espelha, rot em
# radianos). Devolve false se o sprite não existe (aí vale o desenho antigo).
func _spr(cv: CanvasItem, nome: String, p: Vector2, w: float, h: float, flip: = 1.0, rot: = 0.0, mod: = Color.WHITE) -> bool:
	var sp: = SPR.tex("pesca", nome)
	if sp == null:
		return false
	var sz: = sp.get_size()
	var sc: = sz * minf(w / sz.x, h / sz.y)
	if flip >= 0.0 and rot == 0.0:
		cv.draw_texture_rect(sp, Rect2(p - sc * 0.5, sc), false, mod)
	else:
		cv.draw_set_transform(p, rot, Vector2(-1.0 if flip < 0.0 else 1.0, 1.0))
		cv.draw_texture_rect(sp, Rect2(-sc * 0.5, sc), false, mod)
		cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


func _paint_bg() -> void :
	var ext: = _ext()
	var c: CanvasItem = bgl
	var r: = RandomNumberGenerator.new()
	r.seed = 31 + wi
	match wi:
		0: _bg_lago(c, ext, r)
		1: _bg_rio(c, ext, r)
		2: _bg_mar(c, ext, r)
		3: _bg_palacio(c, ext, r)
		4: _bg_gelo(c, ext, r)
		5: _bg_caverna(c, ext, r)
		6: _bg_pantano(c, ext, r)
		_: _bg_nuvens(c, ext, r)
	if event == "tempestade":
		c.draw_rect(ext, Color(0.18, 0.2, 0.32, 0.38))
	if mod == "noite":
		c.draw_rect(ext, Color(0.04, 0.05, 0.22, 0.5))
		for i in 40:
			var p: = Vector2(r.randf_range(ext.position.x, ext.end.x), r.randf_range(ext.position.y, ext.position.y + 140))
			c.draw_circle(p, r.randf_range(1.0, 2.4), Color(1, 1, 0.85, 0.8))
		var moon: = Vector2(ext.end.x - 90, ext.position.y + 70)
		c.draw_circle(moon, 46, Color(1, 1, 0.8, 0.15))
		c.draw_circle(moon, 32, Color(1.0, 0.97, 0.8))
		c.draw_circle(moon + Vector2(12, -6), 28, Color(0.1, 0.12, 0.3, 0.9))
	elif mod == "chuva":
		c.draw_rect(ext, Color(0.25, 0.3, 0.42, 0.32))
	elif mod == "vento":
		c.draw_rect(ext, Color(0.95, 0.85, 0.6, 0.08))


func _grass_fill(c: CanvasItem, ext: Rect2, r: RandomNumberGenerator, gcol: Color) -> void :
	c.draw_rect(ext, gcol)
	var n: = int(ext.size.x * ext.size.y / 9000.0)
	for i in n:
		var tp: = Vector2(r.randf_range(ext.position.x, ext.end.x), r.randf_range(ext.position.y, ext.end.y))
		var gc: = gcol.darkened(0.25)
		c.draw_line(tp, tp + Vector2(-5, -9), gc, 3.0, true)
		c.draw_line(tp, tp + Vector2(0, -12), gc, 3.0, true)
		c.draw_line(tp, tp + Vector2(5, -9), gc, 3.0, true)


func _bush(c: CanvasItem, p: Vector2, s: float, col: Color) -> void :
	if _spr(c, "moita", p + Vector2(0, -4) * s, 70.0 * s, 60.0 * s, 1.0, 0.0, Color(0.78, 0.85, 0.55) if wi == 6 else Color.WHITE):
		return
	for b: Vector3 in [Vector3(-18, 4, 20), Vector3(14, 2, 22), Vector3(-2, -12, 24)]:
		c.draw_circle(p + Vector2(b.x, b.y) * s, (b.z + 3.0) * s, INK)
	for b: Vector3 in [Vector3(-18, 4, 20), Vector3(14, 2, 22), Vector3(-2, -12, 24)]:
		c.draw_circle(p + Vector2(b.x, b.y) * s, b.z * s, col)
	c.draw_circle(p + Vector2(-8, -20) * s, 7.0 * s, col.lightened(0.25))



func _side_bushes(c: CanvasItem, ext: Rect2, r: RandomNumberGenerator, col: Color) -> void :
	var y: = ext.position.y + 40.0
	while y < ext.end.y:
		for side in 2:
			var x: = ext.position.x + r.randf_range(10, 60) if side == 0 else ext.end.x - r.randf_range(10, 60)
			if x > -20.0 and x < 1300.0 and absf(x - POND_C.x) < 560.0:
				continue
			_bush(c, Vector2(x, y), r.randf_range(0.8, 1.3), col)
		y += r.randf_range(70, 110)


func _pond_water(c: CanvasItem, rim: Color, rimw: float) -> void :
	_blob(_pond(1.1), rim, INK, rimw, c)
	var bands: Array = WATER[wi]
	var ks: = [1.0, 0.84, 0.66, 0.48, 0.3]
	for i in bands.size():
		c.draw_colored_polygon(_pond(ks[i]), bands[i])
	var edge: = _pond(1.0).duplicate()
	edge.append(edge[0])
	c.draw_polyline(edge, Color(1, 1, 1, 0.75), 3.0, true)


func _reeds(c: CanvasItem, angles: Array) -> void :
	for a: float in angles:
		var base: = POND_C + Vector2(cos(a) * POND_R.x, sin(a) * POND_R.y) * 1.06
		if _spr(c, "taboa", base + Vector2(0, -30), 46.0, 66.0, 1.0 if cos(a) < 0.0 else -1.0):
			continue
		for k in 3:
			var b: = base + Vector2((k - 1) * 9, 0)
			var tip: = b + Vector2((k - 1) * 3.0, -48 - k * 8)
			c.draw_line(b, tip, INK, 6.0, true)
			c.draw_line(b, tip, Color(0.4, 0.7, 0.25), 3.5, true)
			if k != 1:
				_blob(_ellipse(tip + Vector2(0, 10), Vector2(5, 11)), Color(0.55, 0.32, 0.18), INK, 2.0, c)


func _pier(c: CanvasItem, col: Color) -> void :
	var r: = Rect2(586, 470, 120, 640 - 470)
	c.draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0.05, 0.2, 0.35, 0.3))
	c.draw_style_box(sbox_cached(col, INK, 6, 3), r)
	for i in range(1, int(r.size.y / 22.0) + 1):
		var y: = r.position.y + i * 22
		c.draw_line(Vector2(r.position.x + 4, y), Vector2(r.end.x - 4, y), col.darkened(0.3), 2.0)
	for p: Vector2 in [r.position + Vector2(8, 10), Vector2(r.end.x - 8, r.position.y + 10)]:
		c.draw_circle(p, 9, col.darkened(0.15))
		c.draw_arc(p, 9, 0, TAU, 16, INK, 2.5, true)


func _bg_lago(c: CanvasItem, ext: Rect2, r: RandomNumberGenerator) -> void :
	_grass_fill(c, ext, r, Color(0.47, 0.76, 0.33))
	_side_bushes(c, ext, r, Color(0.3, 0.6, 0.25))

	var bp: = Vector2(330, 60)
	if not _spr(c, "celeiro", bp + Vector2(0, 4), 100.0, 96.0):
		_blob(PackedVector2Array([bp + Vector2(-40, 0), bp + Vector2(0, -34), bp + Vector2(40, 0), bp + Vector2(40, 46), bp + Vector2(-40, 46)]), Color(0.82, 0.28, 0.2), INK, 3.0, c)
		c.draw_rect(Rect2(bp + Vector2(-12, 18), Vector2(24, 28)), Color(0.98, 0.92, 0.8))
	_pond_water(c, Color(0.95, 0.86, 0.6), 4.0)
	_reeds(c, [2.6, 2.9, 3.3, 0.2, 0.5, 5.9, 3.9])
	_pier(c, Color(0.74, 0.52, 0.3))


func _bg_rio(c: CanvasItem, ext: Rect2, r: RandomNumberGenerator) -> void :
	_grass_fill(c, ext, r, Color(0.42, 0.7, 0.32))
	var top: = PackedVector2Array()
	var bot: = PackedVector2Array()
	var n: = 40
	for i in n + 1:
		var x: = ext.position.x + ext.size.x * i / n
		top.append(Vector2(x, 70.0 + sin(x * 0.012) * 18.0 + sin(x * 0.031) * 8.0))
		bot.append(Vector2(x, 500.0 + sin(x * 0.01 + 2.0) * 20.0 + sin(x * 0.027) * 7.0))
	var sand: = PackedVector2Array()
	for p: Vector2 in top:
		sand.append(p + Vector2(0, -16))
	var rb: = bot.duplicate()
	rb.reverse()
	for p: Vector2 in rb:
		sand.append(p + Vector2(0, 16))
	c.draw_colored_polygon(sand, Color(0.86, 0.78, 0.58))
	var bands: Array = WATER[1]
	for b in bands.size():
		var inset: = b * 34.0
		var poly: = PackedVector2Array()
		for p: Vector2 in top:
			poly.append(p + Vector2(0, inset))
		for p: Vector2 in rb:
			poly.append(p - Vector2(0, inset))
		c.draw_colored_polygon(poly, bands[b])
	c.draw_polyline(top, INK, 3.0, true)
	c.draw_polyline(bot, INK, 3.0, true)

	for p: Vector2 in [Vector2(380, 130), Vector2(900, 160), Vector2(330, 430), Vector2(960, 420), Vector2(520, 110)]:
		if _spr(c, "pedra", p + Vector2(0, -6), 64.0, 44.0):
			continue
		_blob(_ellipse(p, Vector2(26, 15)), Color(0.6, 0.6, 0.64), INK, 3.0, c)
		c.draw_arc(p + Vector2(-6, -4), 12, PI * 1.1, PI * 1.6, 8, Color(1, 1, 1, 0.5), 3.0, true)
	_side_bushes(c, ext, r, Color(0.26, 0.52, 0.24))
	for x in [ext.position.x + 120.0, 260.0, 1080.0, ext.end.x - 100.0]:
		_bush(c, Vector2(x, 30), 1.0, Color(0.26, 0.52, 0.24))
	_pier(c, Color(0.66, 0.46, 0.28))


func _bg_mar(c: CanvasItem, ext: Rect2, r: RandomNumberGenerator) -> void :
	var hz: = 52.0
	c.draw_polygon(PackedVector2Array([ext.position, Vector2(ext.end.x, ext.position.y), Vector2(ext.end.x, hz), Vector2(ext.position.x, hz)]), 
		PackedColorArray([Color(0.45, 0.72, 0.98), Color(0.45, 0.72, 0.98), Color(0.85, 0.94, 1.0), Color(0.85, 0.94, 1.0)]))

	var ip: = Vector2(1000, hz)
	if not _spr(c, "ilha", ip + Vector2(0, -26), 150.0, 84.0):
		_blob(_ellipse(ip, Vector2(70, 18), 20), Color(0.95, 0.85, 0.55), INK, 2.5, c)
		c.draw_line(ip, ip + Vector2(10, -46), Color(0.5, 0.33, 0.18), 5.0, true)
		for a: float in [-2.6, -2.0, -1.2, -0.5]:
			c.draw_line(ip + Vector2(10, -46), ip + Vector2(10, -46) + Vector2(cos(a), sin(a) * 0.6 + 0.4) * 30.0, Color(0.3, 0.6, 0.25), 5.0, true)
	var bands: Array = WATER[2]
	var ys: = [hz, 150.0, 260.0, 380.0, 500.0]
	for b in bands.size():
		var y0: float = ys[b]
		c.draw_rect(Rect2(ext.position.x, y0, ext.size.x, ext.end.y - y0), bands[bands.size() - 1 - b].lightened(0.0 if b == 0 else 0.02 * b))
	for i in 26:
		var p: = Vector2(r.randf_range(ext.position.x, ext.end.x), r.randf_range(hz + 20, ext.end.y))
		c.draw_arc(p, 14, PI * 1.15, PI * 1.85, 8, Color(1, 1, 1, 0.35), 2.5, true)

	var bw: = PackedVector2Array([Vector2(520, 660), Vector2(540, 520), Vector2(646, 470), Vector2(752, 520), Vector2(772, 660)])
	_blob(bw, Color(0.75, 0.3, 0.22), INK, 4.0, c)
	_blob(PackedVector2Array([Vector2(552, 660), Vector2(566, 540), Vector2(646, 500), Vector2(726, 540), Vector2(740, 660)]), Color(0.78, 0.6, 0.38), INK, 3.0, c)
	for i in 5:
		var y: = 540.0 + i * 24.0
		c.draw_line(Vector2(566 - i * 2, y), Vector2(726 + i * 2, y), Color(0.6, 0.42, 0.24), 2.0)

	for p: Vector2 in [Vector2(320, 140), Vector2(980, 330)]:
		if _spr(c, "boia_mar", p + Vector2(0, -8), 46.0, 54.0):
			continue
		_blob(_ellipse(p, Vector2(14, 18)), Ui.RED, INK, 3.0, c)
		c.draw_rect(Rect2(p + Vector2(-14, -2), Vector2(28, 6)), Color(1, 1, 1))


func _bg_palacio(c: CanvasItem, ext: Rect2, r: RandomNumberGenerator) -> void :
	c.draw_rect(ext, Color(0.93, 0.86, 0.8))
	var t: = 64.0
	var x0: = floorf(ext.position.x / t) * t
	var y0: = floorf(ext.position.y / t) * t
	var x: = x0
	while x < ext.end.x:
		var y: = y0
		while y < ext.end.y:
			if int((x - x0) / t + (y - y0) / t) % 2 == 0:
				c.draw_rect(Rect2(x, y, t, t), Color(0.86, 0.76, 0.72))
			y += t
		x += t

	for k in 2:
		var px: = 646.0 + (k * 2 - 1) * 250.0
		if _spr(c, "pagode", Vector2(px, 30), 110.0, 104.0):
			continue
		var roof: = PackedVector2Array([Vector2(px - 90, 50), Vector2(px - 60, 18), Vector2(px + 60, 18), Vector2(px + 90, 50)])
		_blob(roof, Color(0.75, 0.2, 0.25), INK, 3.0, c)
		c.draw_rect(Rect2(px - 60, 50, 120, 20), Color(0.95, 0.85, 0.5))

	for p: Vector2 in [Vector2(300, 590), Vector2(990, 590), Vector2(-60, 300), Vector2(1340, 300)]:
		if _spr(c, "lanterna_p", p + Vector2(0, 18), 60.0, 100.0, 1.0 if p.x < 646.0 else -1.0):
			continue
		c.draw_line(p + Vector2(0, 30), p + Vector2(0, 70), INK, 6.0)
		_blob(_ellipse(p, Vector2(18, 24)), Color(1.0, 0.45, 0.3), INK, 3.0, c)
		c.draw_circle(p, 9, Color(1, 0.9, 0.5, 0.8))
	_side_bushes(c, ext, r, Color(0.35, 0.6, 0.35))
	_pond_water(c, Color(0.78, 0.76, 0.82), 5.0)
	_blob(_pond(1.12), Color(0, 0, 0, 0), INK, 3.0, c)
	_pier(c, Color(0.88, 0.84, 0.86))



# ---------------------------------------------------------------- águas de bônus

func _bg_gelo(c: CanvasItem, ext: Rect2, r: RandomNumberGenerator) -> void:
	# lago congelado: neve, placas de gelo, iglu e pinheiros nevados
	c.draw_rect(ext, Color(0.9, 0.95, 1.0))
	for i in int(ext.size.x * ext.size.y / 7000.0):
		var p: = Vector2(r.randf_range(ext.position.x, ext.end.x), r.randf_range(ext.position.y, ext.end.y))
		c.draw_circle(p, r.randf_range(2.0, 5.0), Color(0.78, 0.86, 0.96))
	_blob(_pond(1.3), Color(0.72, 0.86, 0.98), INK, 3.0, c)
	for k in 14:
		var a: = TAU * k / 14.0
		var p: = POND_C + Vector2(cos(a) * POND_R.x, sin(a) * POND_R.y) * 1.2
		c.draw_line(p, p + Vector2(cos(a + 0.6), sin(a + 0.6)) * 26.0, Color(1, 1, 1, 0.8), 2.5, true)
	for tp: Vector2 in [Vector2(330, 120), Vector2(990, 140), Vector2(300, 470), Vector2(1000, 470), Vector2(-40, 260), Vector2(1330, 300)]:
		if _spr(c, "pinheiro", tp + Vector2(0, -20), 84.0, 100.0):
			continue
		_blob(PackedVector2Array([tp + Vector2(0, -62), tp + Vector2(34, 10), tp + Vector2(-34, 10)]), Color(0.2, 0.45, 0.35), INK, 3.0, c)
		_blob(PackedVector2Array([tp + Vector2(0, -62), tp + Vector2(18, -26), tp + Vector2(-18, -26)]), Color(1, 1, 1), INK, 2.0, c)
		c.draw_rect(Rect2(tp + Vector2(-5, 10), Vector2(10, 14)), Color(0.45, 0.3, 0.2))
	var ig: = Vector2(400, 40)
	if not _spr(c, "iglu", ig + Vector2(0, -12), 120.0, 80.0):
		_blob(_ellipse(ig, Vector2(54, 40), 24).slice(12, 25), Color(0.96, 0.98, 1.0), INK, 3.0, c)
		for k in 3:
			c.draw_arc(ig, 18.0 + k * 12.0, PI, TAU, 12, Color(0.7, 0.8, 0.92), 2.0, true)
	_pond_water(c, Color(0.92, 0.97, 1.0), 4.0)
	_pier(c, Color(0.7, 0.78, 0.86))


func _bg_caverna(c: CanvasItem, ext: Rect2, r: RandomNumberGenerator) -> void:
	# caverna: pedra roxa, estalactites e cristais que brilham
	c.draw_rect(ext, Color(0.2, 0.15, 0.28))
	for i in 40:
		var p: = Vector2(r.randf_range(ext.position.x, ext.end.x), r.randf_range(ext.position.y, ext.end.y))
		_blob(_ellipse(p, Vector2(r.randf_range(20, 46), r.randf_range(12, 26)), 12), Color(0.26, 0.2, 0.36), Color(0, 0, 0, 0), 0.0, c)
	var x: = ext.position.x
	while x < ext.end.x:
		var h: = r.randf_range(30, 80)
		if not _spr(c, "estalactite", Vector2(x + 17, ext.position.y + (20 + h) * 0.5), 40.0, 20 + h, 1.0 if int(x) % 2 == 0 else -1.0):
			_blob(PackedVector2Array([Vector2(x, ext.position.y), Vector2(x + 34, ext.position.y), Vector2(x + 17, ext.position.y + 20 + h)]), Color(0.32, 0.25, 0.42), INK, 2.5, c)
		x += r.randf_range(40, 80)
	for cp: Vector2 in [Vector2(320, 500), Vector2(980, 520), Vector2(300, 160), Vector2(1000, 180), Vector2(-50, 420), Vector2(1330, 420)]:
		if _spr(c, "cristais", cp + Vector2(0, -28), 96.0, 84.0):
			continue
		for k in 3:
			var b: = cp + Vector2((k - 1) * 18, 0)
			var ht: = 40.0 + (8 - k * 10) * (1 if k != 1 else -2)
			var col: = Color(0.6, 0.85, 1.0) if k != 1 else Color(0.85, 0.5, 1.0)
			_blob(PackedVector2Array([b + Vector2(-9, 0), b + Vector2(0, -ht), b + Vector2(9, 0)]), col, INK, 2.0, c)
		c.draw_circle(cp + Vector2(0, -20), 40, Color(0.7, 0.5, 1.0, 0.12))
	_pond_water(c, Color(0.42, 0.36, 0.5), 5.0)
	_pier(c, Color(0.5, 0.42, 0.36))


func _bg_pantano(c: CanvasItem, ext: Rect2, r: RandomNumberGenerator) -> void:
	# pântano: lama, raízes de mangue, cogumelos e névoa
	_grass_fill(c, ext, r, Color(0.36, 0.45, 0.2))
	for i in 30:
		var p: = Vector2(r.randf_range(ext.position.x, ext.end.x), r.randf_range(ext.position.y, ext.end.y))
		_blob(_ellipse(p, Vector2(r.randf_range(18, 40), r.randf_range(8, 16)), 12), Color(0.38, 0.3, 0.18), Color(0, 0, 0, 0), 0.0, c)
	for tp: Vector2 in [Vector2(330, 90), Vector2(970, 110), Vector2(-40, 330), Vector2(1330, 330), Vector2(320, 520), Vector2(990, 540)]:
		if _spr(c, "mangue", tp + Vector2(0, -8), 116.0, 110.0, 1.0 if tp.x < 646.0 else -1.0):
			_spr(c, "cogumelo", tp + Vector2(40, 40), 28.0, 28.0)
			continue
		for k in 4:
			var rt: = tp + Vector2(-30 + k * 20, 40)
			c.draw_line(tp + Vector2(0, -10), rt, INK, 7.0, true)
			c.draw_line(tp + Vector2(0, -10), rt, Color(0.45, 0.33, 0.2), 4.0, true)
		_bush(c, tp + Vector2(0, -30), 1.1, Color(0.3, 0.45, 0.18))
		_blob(_ellipse(tp + Vector2(36, 34), Vector2(10, 6)), Color(0.85, 0.3, 0.25), INK, 2.0, c)
		c.draw_line(tp + Vector2(36, 38), tp + Vector2(36, 48), Color(0.95, 0.9, 0.8), 4.0)
	_pond_water(c, Color(0.42, 0.35, 0.2), 4.0)
	_reeds(c, [2.5, 2.8, 3.4, 0.3, 0.6, 6.0, 4.0, 5.2])
	_pier(c, Color(0.5, 0.38, 0.22))


func _bg_nuvens(c: CanvasItem, ext: Rect2, r: RandomNumberGenerator) -> void:
	# céu com arco-íris; o lago é uma nuvem que flutua
	c.draw_polygon(PackedVector2Array([ext.position, Vector2(ext.end.x, ext.position.y), ext.end, Vector2(ext.position.x, ext.end.y)]),
		PackedColorArray([Color(0.45, 0.62, 0.98), Color(0.55, 0.7, 1.0), Color(0.98, 0.8, 0.92), Color(0.9, 0.8, 1.0)]))
	var rc: = Vector2(646, 560)
	var cols: = [Color(0.95, 0.3, 0.3), Color(1.0, 0.6, 0.2), Color(1.0, 0.9, 0.3), Color(0.4, 0.85, 0.4), Color(0.35, 0.6, 0.98), Color(0.6, 0.4, 0.9)]
	for k in cols.size():
		c.draw_arc(rc, 600.0 - k * 16.0, PI * 1.05, PI * 1.95, 48, Color(cols[k], 0.55), 16.0, true)
	for i in 14:
		var p: = Vector2(r.randf_range(ext.position.x, ext.end.x), r.randf_range(ext.position.y, ext.end.y))
		_cloud(c, p, r.randf_range(0.6, 1.4), Color(1, 1, 1, 0.85))
	_blob(_pond(1.24), Color(1, 1, 1), INK, 3.0, c)
	_pond_water(c, Color(1.0, 1.0, 1.0), 4.0)
	_pier(c, Color(0.95, 0.85, 0.6))


func _cloud(c: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	if _spr(c, "nuvem", p, 96.0 * s, 60.0 * s, 1.0, 0.0, Color(1, 1, 1, col.a)):
		return
	for b: Vector3 in [Vector3(-26, 4, 18), Vector3(0, -6, 24), Vector3(26, 4, 18), Vector3(10, 8, 16), Vector3(-12, 8, 16)]:
		c.draw_circle(p + Vector2(b.x, b.y) * s, b.z * s, col)


func _paint() -> void:
	_scene_live()
	# painel da esquerda: "foto" que só é refeita quando algo dele muda; as
	# partes que mexem (anel do ponto atual, peixes do balde) vêm por cima
	bake().snap(canvas, "painel_esq", _left_sig(), LEFT.grow(6), func(c: Control) -> void :
		var c0: = canvas
		canvas = c
		lp_dyn.clear()
		_left_panel()
		canvas = c0)
	for dd: Array in lp_dyn:
		match String(dd[0]):
			"anel":
				canvas.draw_arc(dd[1], float(dd[2]) + 4.0 + sin(time * 5.0) * 1.5, 0, TAU, 18, Color(1, 1, 1, 0.9), 2.0, true)
			"peixe":
				_fish(dd[1], 28.0, dd[2], 1.0, time * 3.0 + int(dd[3]))
			"icone":
				_mod_icon(dd[1], String(dd[2]))
	_bar_panel()
	match phase:
		"intro": _intro_card()
		"chefe": _boss_card()
		"resultado":
			if last == "pego":
				_card()
			else:
				_miss_card()
		"fim": _end_card()
	if dex_open:
		_dex_card()


func _scene_live() -> void:
	var ext: = _ext()
	match wi:
		1:
			for i in 18:
				var y: = 110.0 + (i * 53) % 360
				var x: = fmod(time * (60.0 + (i % 4) * 18.0) + i * 157.0, ext.size.x + 120.0) + ext.position.x - 60.0
				canvas.draw_line(Vector2(x, y), Vector2(x + 34, y), Color(1, 1, 1, 0.35), 3.0, true)
		2:
			for i in 14:
				var y: = 90.0 + (i * 41) % 420
				var x: = fmod(i * 137.0 + time * 14.0 * (1 + i % 3), ext.size.x + 80.0) + ext.position.x - 40.0
				var wv: = 10.0 + 4.0 * sin(time * 2.0 + i)
				canvas.draw_arc(Vector2(x, y), wv, PI * 1.15, PI * 1.85, 8, Color(1, 1, 1, 0.45), 3.0, true)
			var gx: = fmod(time * 40.0, ext.size.x + 200.0) + ext.position.x - 100.0
			var gy: = 30.0 + sin(time) * 6.0
			var fl: = sin(time * 8.0) * 6.0
			if not _spr(canvas, "gaivota", Vector2(gx, gy), 48.0, 40.0, 1.0, fl * 0.012):
				canvas.draw_polyline(PackedVector2Array([Vector2(gx - 16, gy - fl), Vector2(gx, gy), Vector2(gx + 16, gy - fl)]), INK, 3.0, true)
		4:
			# placas de gelo boiando
			for i in 6:
				var a: = i * 1.7 + time * 0.08
				var p: = POND_C + Vector2(cos(a) * POND_R.x * 0.62, sin(a * 1.2) * POND_R.y * 0.55)
				if _spr(canvas, "gelo_placa", p, 58.0 + (i % 3) * 6.0, 40.0, 1.0 if i % 2 == 0 else -1.0):
					continue
				var pts: = PackedVector2Array()
				for k in 6:
					var aa: = TAU * k / 6.0 + i
					pts.append(p + Vector2(cos(aa) * (18.0 + (k % 2) * 7.0), sin(aa) * (11.0 + (k % 3) * 3.0)))
				_blob(pts, Color(0.95, 0.98, 1.0, 0.95), INK, 2.0)
			for i in 30:
				var dr: Array = drops_rain[i]
				var sx: = ext.position.x + fmod(float(dr[0]) * ext.size.x + sin(time + i) * 30.0, ext.size.x)
				var sy: = ext.position.y + fmod(float(dr[1]) * ext.size.y + time * 50.0 * float(dr[2]), ext.size.y)
				canvas.draw_circle(Vector2(sx, sy), 3.0, Color(1, 1, 1, 0.9))
		5:
			# vagalumes de cristal
			for i in 16:
				var dr: Array = drops_rain[i]
				var p: = Vector2(ext.position.x + float(dr[0]) * ext.size.x + sin(time * 0.6 + i) * 30.0, 60.0 + float(dr[1]) * 500.0 + cos(time * 0.8 + i) * 20.0)
				var a: = 0.5 + 0.5 * sin(time * 2.5 + i * 1.3)
				canvas.draw_circle(p, 8, Color(0.7, 0.5, 1.0, 0.18 * a))
				canvas.draw_circle(p, 3, Color(0.85, 0.75, 1.0, 0.9 * a))
		6:
			# bolhas do pântano
			for i in 10:
				var k: = fmod(time * 0.6 + i * 0.37, 1.0)
				var a: = i * 2.3
				var p: = POND_C + Vector2(cos(a) * POND_R.x * 0.6, sin(a * 1.4) * POND_R.y * 0.55)
				canvas.draw_arc(p + Vector2(0, -k * 10.0), 4.0 + k * 9.0, 0, TAU, 12, Color(0.85, 0.95, 0.6, 1.0 - k), 2.5, true)
			for pd: Array in pads:
				_pad(pd[0], pd[1] * 0.8, pd[2] + sin(time * 0.8 + pd[1]) * 0.08, false)
		7:
			for i in 6:
				var x: = fmod(i * 233.0 + time * (10.0 + i * 3.0), ext.size.x + 200.0) + ext.position.x - 100.0
				_cloud(canvas, Vector2(x, 40.0 + (i * 71) % 160), 0.8, Color(1, 1, 1, 0.75))
		_:
			for i in 7:
				var a: = i * 2.1 + time * 0.12
				var p: = POND_C + Vector2(cos(a) * POND_R.x * 0.55, sin(a * 1.3) * POND_R.y * 0.5)
				var w: = 16.0 + 8.0 * sin(time * 1.7 + i)
				canvas.draw_line(p - Vector2(w, 0), p + Vector2(w, 0), Color(1, 1, 1, 0.35), 3.0, true)
			for pd: Array in pads:
				_pad(pd[0], pd[1], pd[2] + sin(time * 0.8 + pd[1]) * 0.08, pd[3])
	_bucket()
	_fishing()
	_weather(ext)
	_banner()


func _weather(ext: Rect2) -> void:
	var rain: = mod == "chuva" or event == "tempestade"
	if rain:
		for dr: Array in drops_rain:
			var x: = ext.position.x + fmod(float(dr[0]) * ext.size.x + time * 120.0 * float(dr[2]), ext.size.x)
			var y: = ext.position.y + fmod(float(dr[1]) * ext.size.y + time * 700.0 * float(dr[2]), ext.size.y)
			canvas.draw_line(Vector2(x, y), Vector2(x - 6, y + 22), Color(0.85, 0.92, 1.0, 0.55), 2.0)
	if event == "tempestade" and fmod(time, 5.0) < 0.12:
		canvas.draw_rect(ext, Color(1, 1, 0.9, 0.35))
	if mod == "vento" or event == "tempestade":
		for i in 14:
			var dr: Array = drops_rain[i]
			var w: = wind_at(fight) if not fight.is_empty() else sin(time * 0.9)
			var x: = ext.position.x + fmod(float(dr[0]) * ext.size.x + time * 260.0 * float(dr[2]), ext.size.x)
			var y: = ext.position.y + float(dr[1]) * ext.size.y + sin(time * 3.0 + i) * 20.0 - w * 10.0
			if i % 2 == 0:
				_blob(_ellipse(Vector2(x, y), Vector2(8, 4), 10, time * 4.0 + i), Color(0.55, 0.75, 0.3), INK, 1.5)
			else:
				canvas.draw_line(Vector2(x, y), Vector2(x + 50, y), Color(1, 1, 1, 0.4), 2.5, true)
	if mod == "noite":
		for i in 10:
			var dr: Array = drops_rain[i]
			var p: = Vector2(ext.position.x + float(dr[0]) * ext.size.x + sin(time * 0.7 + i) * 30.0, 100.0 + float(dr[1]) * 420.0 + cos(time * 0.9 + i) * 20.0)
			var a: = 0.5 + 0.5 * sin(time * 3.0 + i * 1.7)
			canvas.draw_circle(p, 7, Color(1, 1, 0.5, 0.2 * a))
			canvas.draw_circle(p, 3, Color(1, 1, 0.6, 0.9 * a))
	if event == "cardume" and phase in ["pronto", "lancando", "esperando", "intro"]:
		# cardume: sombras de peixinhos rodando no lago
		for i in 9:
			var a: = time * 0.9 + i * 0.25
			var p: = POND_C + Vector2(cos(a) * 140.0, sin(a) * 80.0) + Vector2(sin(i * 3.1) * 20.0, cos(i * 1.7) * 14.0)
			_fish_shadow(p, 26.0, -1.0 if sin(a) > 0.0 else 1.0, time * 10.0 + i)


func _pad(c: Vector2, r: float, cut: float, flower: bool) -> void :
	canvas.draw_colored_polygon(_ellipse(c + Vector2(3, 4), Vector2(r, r * 0.8), 16), Color(0.05, 0.2, 0.35, 0.25))
	if _spr(canvas, "vitoria_flor" if flower else "vitoria", c, r * 2.3, r * 2.0, 1.0 if cos(cut) >= 0.0 else -1.0):
		return
	var pts: = PackedVector2Array([c])
	for i in 15:
		var a: = cut + 0.4 + (TAU - 0.8) * i / 14.0
		pts.append(c + Vector2(cos(a) * r, sin(a) * r * 0.8))
	_blob(pts, Color(0.42, 0.78, 0.3) if wi != 3 else Color(0.38, 0.72, 0.42), INK, 2.5)
	canvas.draw_arc(c + Vector2( - r * 0.2, - r * 0.2), r * 0.55, PI * 1.05, PI * 1.45, 8, Color(1, 1, 1, 0.5), 2.5, true)
	if flower:
		var fc: = c + Vector2(r * 0.15, - r * 0.1)
		var pc: = Color(1.0, 0.62, 0.78) if wi != 3 else Color(1.0, 0.85, 0.95)
		for k in 6:
			var a3: = TAU * k / 6.0 + time * 0.2
			_blob(_ellipse(fc + Vector2(cos(a3), sin(a3)) * 7.0, Vector2(7, 4), 10, a3), pc, INK, 1.5)
		canvas.draw_circle(fc, 4.5, Color(1.0, 0.85, 0.2))


func _bucket() -> void :
	var bc: = Vector2(612, 592)
	canvas.draw_colored_polygon(_ellipse(bc + Vector2(3, 18), Vector2(22, 8), 16), Color(0, 0, 0, 0.2))
	if not _spr(canvas, "balde", bc + Vector2(0, -2), 56.0, 50.0):
		var bucket: = PackedVector2Array([bc + Vector2(-20, -16), bc + Vector2(20, -16), bc + Vector2(15, 18), bc + Vector2(-15, 18)])
		_blob(bucket, Color(0.55, 0.62, 0.7), INK, 3.0)
		_blob(_ellipse(bc + Vector2(0, -16), Vector2(20, 6), 16), Color(0.25, 0.5, 0.75), INK, 2.5)
	for i in mini(catches.size(), 4):
		var tp: = bc + Vector2(-10 + i * 7, -20)
		_blob(PackedVector2Array([tp, tp + Vector2(-5, -9), tp + Vector2(5, -9)]), (catches[i]["f"]["color"] as Color), INK, 1.5)



# tudo o que o painel da esquerda mostra; mudou = refaz a "foto" do painel
func _left_sig() -> String:
	return "%d|%s|%s|%s|%s|%d|%d|%d|%d|%d|%d|%s|%s|%d|%s|%s|%d|%d|%d" % [spot_i, str(_boss_next()), str(boss_cast), mod, event,
		chances, lines, lines0, free_esc, cast_i, spot_casts, str(boss_pending), boss_kind, catches.size(), str(_bait_ok()),
		str(bait_on), item_count("minhocao"), PD.dex_count(dex), int(_dex_ok())]


func _left_panel() -> void:
	canvas.draw_style_box(sb_paper, LEFT)
	var cx: = LEFT.get_center().x
	var x0: = LEFT.position.x
	var y: = LEFT.position.y
	var acc: Color = water()["accent"]
	var boss: = _boss_next() or boss_cast
	var n: = PD.spot_count(plan)
	var hr: = Rect2(x0 + 10, y + 10, LEFT.size.x - 20, 52)
	canvas.draw_style_box(sbox_cached(Ui.RED if boss else acc.darkened(0.15), INK, 14, 3), hr)
	var head: = "CHEFE FINAL" if boss_kind == "final" else ("Ponto %d de %d" % [spot_i + 1, n])
	_text(Vector2(cx, y + 34), head, 20, Color.WHITE, LEFT.size.x, 6)
	_text(Vector2(cx, y + 54), String(water()["name"]), 14, Color.WHITE, LEFT.size.x, 4)
	# rota: uma bolinha por ponto (cor da água), coroa no chefe final
	var ry: = y + 84
	var gap: = minf(24.0, (LEFT.size.x - 40) / maxf(1.0, n - 1))
	var rx0: = cx - gap * (n - 1) * 0.5
	canvas.draw_line(Vector2(rx0, ry), Vector2(rx0 + gap * (n - 1), ry), INK.lightened(0.4), 3.0)
	for i in n:
		var sp: Dictionary = plan["spots"][i]
		var p: = Vector2(rx0 + gap * i, ry)
		var col: Color = PD.WATERS[int(sp["water"])]["accent"]
		var rr: = 9.0 if i == spot_i else 6.5
		if i < spot_i:
			col = col.darkened(0.35)
		canvas.draw_circle(p, rr, col)
		canvas.draw_arc(p, rr, 0, TAU, 16, INK, 2.5 if i == spot_i else 1.5, true)
		if String(sp["boss_kind"]) == "final":
			_crown(p + Vector2(0, -15), 0.7)
		elif String(sp["boss_kind"]) == "meio":
			_text(p + Vector2(0, -12), "!", 14, Ui.RED, 20, 3, Color.WHITE)
		if i == spot_i:
			lp_dyn.append(["anel", p, rr])
	var yy: = ry + 22
	# clima e evento
	var chips: Array = []
	if mod != "":
		chips.append([mod, String(MODS[mod]["name"]), String(MODS[mod]["desc"]), Color(0.3, 0.32, 0.5) if mod == "noite" else (Color(0.45, 0.55, 0.7) if mod == "chuva" else Color(0.75, 0.68, 0.45))])
	if event != "":
		chips.append([event, String(PD.EVENTS[event]["name"]), String(PD.EVENTS[event]["desc"]), Color(0.25, 0.55, 0.75) if event == "cardume" else Color(0.4, 0.3, 0.55)])
	if bool(water()["bonus"]) and chips.size() < 2:
		chips.append(["bonus", "Água de bônus", String(water().get("desc", "")), acc.darkened(0.25)])
	for ch: Array in chips:
		var mr: = Rect2(x0 + 12, yy, LEFT.size.x - 24, 40)
		canvas.draw_style_box(sbox_cached(ch[3], INK, 12, 2), mr)
		if String(ch[0]) == "cardume":
			lp_dyn.append(["icone", mr.position + Vector2(22, 20), "cardume"])
		else:
			_mod_icon(mr.position + Vector2(22, 20), String(ch[0]))
		_text(Vector2(mr.position.x + 42, mr.position.y + 17), String(ch[1]), 15, Color.WHITE, 0.0, 4)
		_text(Vector2(mr.position.x + 42, mr.position.y + 33), String(ch[2]), 10, Color.WHITE, 0.0, 3)
		yy += 46
	# linhas do carretel (vidas) e chances contra o chefe
	yy += 4
	if boss_kind == "final" and (_boss_next() or boss_cast):
		_text(Vector2(cx, yy + 14), "Chances contra o chefe", 15, INK, LEFT.size.x)
		for i in int(plan["chances"]):
			var p: = Vector2(cx + (i - (int(plan["chances"]) - 1) * 0.5) * 34.0, yy + 36)
			_bobber(p, 0.85, Ui.RED if i < chances else Color(0.6, 0.55, 0.5), 0.0, i >= chances)
		yy += 54
	_text(Vector2(cx, yy + 14), "Linhas", 15, INK, LEFT.size.x)
	var per: = 7
	for i in lines0:
		var p: = Vector2(cx + (i % per - (mini(per, lines0) - 1) * 0.5) * 26.0, yy + 34 + int(i / float(per)) * 24)
		_spool(p, i < lines)
	yy += 34 + 24 * ceili(lines0 / float(per)) - 8
	if free_esc > 0:
		_text(Vector2(cx, yy + 6), "linha reforçada x%d" % free_esc, 12, Ui.BLUE.darkened(0.2), LEFT.size.x)
		yy += 12
	if not boss_cast and not _boss_next():
		_text(Vector2(cx, yy + 18), "Lance %d de %d" % [mini(cast_i + 1, spot_casts), spot_casts] + ("  · chefe!" if boss_pending else ""), 14, INK.lightened(0.2), LEFT.size.x)
		yy += 22
	yy += 8
	canvas.draw_line(Vector2(x0 + 20, yy), Vector2(LEFT.end.x - 20, yy), INK.lightened(0.5), 2.0)
	var room: = maxi(0, int((BAIT_BTN.position.y - 8 - (yy + 10)) / 34.0))
	if catches.is_empty():
		_text(Vector2(cx, yy + 28), "balde vazio", 15, INK.lightened(0.35), LEFT.size.x)
	var from: = maxi(0, catches.size() - room)
	for i in range(from, catches.size()):
		var c: Dictionary = catches[i]
		var cy: = yy + 26 + (i - from) * 34
		lp_dyn.append(["peixe", Vector2(x0 + 36, cy - 5), c["f"], i])
		_text(Vector2(x0 + 58, cy), String(c["f"]["name"]).split(" ")[0], 14, INK)
		_text(Vector2(LEFT.end.x - 14 - 66, cy), kg_text(float(c["kg"])), 12, (RARITY[c["f"]["rarity"]]["color"] as Color).darkened(0.25), 0.0)
	if _bait_ok() or bait_on:
		var on: = bait_on
		canvas.draw_style_box(sbox_cached(Color(0.95, 0.6, 0.55) if not on else Color(0.75, 0.9, 0.6), INK, 14, 3), BAIT_BTN)
		_worm(BAIT_BTN.position + Vector2(28, 26))
		_text(Vector2(BAIT_BTN.position.x + 52, BAIT_BTN.position.y + 22), "Minhocão" if not on else "Isca ativa!", 17, INK)
		_text(Vector2(BAIT_BTN.position.x + 52, BAIT_BTN.position.y + 41), ("toque: usar (%d)" % item_count("minhocao")) if not on else "mais raros aqui", 13, INK.lightened(0.2))
	var dex_ok: = _dex_ok()
	canvas.draw_style_box(sbox_cached(Ui.BLUE if dex_ok else Color(0.6, 0.62, 0.68), INK, 14, 3), DEX_BTN)
	_book(DEX_BTN.position + Vector2(30, 27))
	_text(Vector2(DEX_BTN.position.x + 56, DEX_BTN.position.y + 25), "Peixedex", 19, Color.WHITE, 0.0, 5)
	_text(Vector2(DEX_BTN.position.x + 56, DEX_BTN.position.y + 44), "%d / %d espécies" % [PD.dex_count(dex), dex_total()], 13, Color.WHITE, 0.0, 3)


# carretel de linha (vida): cheio ou vazio
func _spool(p: Vector2, full: bool) -> void:
	if _spr(canvas, "carretel", p, 24.0, 26.0, 1.0, 0.0, Color.WHITE if full else Color(0.5, 0.5, 0.52, 0.5)):
		return
	var col: = Color(0.85, 0.3, 0.25) if full else Color(0.78, 0.74, 0.7)
	_blob(PackedVector2Array([p + Vector2(-9, -10), p + Vector2(9, -10), p + Vector2(9, 10), p + Vector2(-9, 10)]), Color(0.75, 0.55, 0.32), INK, 2.0)
	canvas.draw_rect(Rect2(p + Vector2(-6, -7), Vector2(12, 14)), col)
	if full:
		for k in 3:
			canvas.draw_line(p + Vector2(-6, -4 + k * 4), p + Vector2(6, -4 + k * 4), col.lightened(0.35), 1.5)
	else:
		canvas.draw_line(p + Vector2(-5, -5), p + Vector2(5, 5), INK.lightened(0.4), 2.0)


func _crown(c: Vector2, s: float) -> void:
	var w: = 12.0 * s
	var h: = 10.0 * s
	_blob(PackedVector2Array([c + Vector2(-w, h * 0.5), c + Vector2(-w, -h * 0.5), c + Vector2(-w * 0.5, 0), c + Vector2(0, -h * 0.7),
		c + Vector2(w * 0.5, 0), c + Vector2(w, -h * 0.5), c + Vector2(w, h * 0.5)]), Ui.GOLD, INK, 2.0)


func _mod_icon(c: Vector2, m: String) -> void :
	if _spr(canvas, "mod_" + (m if m in ["chuva", "noite", "cardume", "tempestade", "bonus"] else "vento"), c, 34.0, 34.0):
		return
	match m:
		"chuva":
			for b: Vector3 in [Vector3(-8, 0, 9), Vector3(4, -4, 11), Vector3(12, 2, 8)]:
				canvas.draw_circle(c + Vector2(b.x, b.y - 4), b.z, Color(0.9, 0.92, 1.0))
			for i in 3:
				canvas.draw_line(c + Vector2(-8 + i * 8, 8), c + Vector2(-11 + i * 8, 16), Color(0.6, 0.85, 1.0), 2.5)
		"noite":
			canvas.draw_circle(c, 12, Color(1.0, 0.95, 0.7))
			canvas.draw_circle(c + Vector2(6, -4), 10, Color(0.3, 0.32, 0.5))
		"cardume":
			for k in 3:
				_fish(c + Vector2(-6 + k * 5, -8 + k * 7), 14.0, {"color": Color(0.8, 0.9, 1.0), "color2": Color(0.4, 0.6, 0.9), "size": 1.0}, 1.0, time * 8.0 + k)
		"tempestade":
			for b: Vector3 in [Vector3(-8, -4, 9), Vector3(4, -8, 11), Vector3(12, -2, 8)]:
				canvas.draw_circle(c + Vector2(b.x, b.y), b.z, Color(0.55, 0.55, 0.65))
			_blob(PackedVector2Array([c + Vector2(2, 0), c + Vector2(-6, 10), c + Vector2(0, 10), c + Vector2(-4, 18), c + Vector2(8, 6), c + Vector2(2, 6)]), Ui.GOLD, INK, 1.5)
		"bonus":
			_sparkle(c, 12.0)
		_:
			for i in 3:
				canvas.draw_arc(c + Vector2(-4, -8 + i * 8), 8, - PI * 0.9, PI * 0.4, 8, Color.WHITE, 3.0, true)


func _worm(c: Vector2) -> void :
	var pts: = PackedVector2Array()
	for i in 9:
		pts.append(c + Vector2(-14 + i * 3.5, sin(i * 1.1 + time * 4.0) * 5.0))
	canvas.draw_polyline(pts, INK, 9.0, true)
	canvas.draw_polyline(pts, Color(0.95, 0.5, 0.55), 6.0, true)
	canvas.draw_circle(pts[pts.size() - 1] + Vector2(1, -1), 1.5, INK)


func _book(c: Vector2) -> void :
	_blob(PackedVector2Array([c + Vector2(-16, -14), c + Vector2(16, -14), c + Vector2(16, 14), c + Vector2(-16, 14)]), Color(0.95, 0.85, 0.55), INK, 2.5)
	canvas.draw_line(c + Vector2(0, -14), c + Vector2(0, 14), INK, 2.0)
	_fish(c + Vector2(-7, 0), 12.0, {"color": Color(0.4, 0.7, 0.95), "color2": Color(0.2, 0.4, 0.8), "size": 1.0}, 1.0, 0.0)


func _chip(c: Vector2, s: String, col: Color, icon: String) -> void :
	var r: = Rect2(c - Vector2(50, 20), Vector2(100, 40))
	canvas.draw_style_box(sbox_cached(col.lightened(0.35), INK, 20, 3), r)
	if icon == "moeda":
		canvas.draw_circle(r.position + Vector2(22, 19), 12, Ui.GOLD)
		canvas.draw_circle(r.position + Vector2(22, 19), 7, Color(1.0, 0.9, 0.45))
		canvas.draw_arc(r.position + Vector2(22, 19), 12, 0, TAU, 20, INK, 2.5, true)
	else:
		_fish(r.position + Vector2(26, 20), 24.0, {"color": Color(0.55, 0.78, 0.95), "color2": Color(0.3, 0.5, 0.85), "size": 1.0}, 1.0, 0.0)
	_text(Vector2(r.position.x + 68, r.position.y + 29), s, 22, INK, 50)



func _fishing() -> void :
	var tip: = ROD_TIP
	if phase == "briga":
		tip += (bob - ROD_TIP).normalized() * 10.0 + Vector2(sin(time * 17.0) * 3.0, 0)
	var rc: = _rod_color()
	# o pescador escolhido no píer, segurando a vara
	ART.draw_hero(canvas, hero_look, hero_lv, HERO_R, time, false)
	canvas.draw_line(ROD_BASE, tip, INK, 10.0, true)
	canvas.draw_line(ROD_BASE, tip, rc, 6.0, true)
	if rod:
		for k in 3:
			var q: = ROD_BASE.lerp(tip, 0.3 + k * 0.2)
			canvas.draw_line(q - Vector2(5, 1), q + Vector2(5, 1), INK, 4.0)
	canvas.draw_line(ROD_BASE.lerp(tip, 0.1), ROD_BASE.lerp(tip, 0.6), Color(1, 0.9, 0.7, 0.6), 2.0, true)
	canvas.draw_circle(ROD_BASE.lerp(tip, 0.18), 12, Color(0.6, 0.62, 0.68))
	canvas.draw_arc(ROD_BASE.lerp(tip, 0.18), 12, 0, TAU, 20, INK, 3.0, true)
	canvas.draw_line(ROD_BASE.lerp(tip, 0.18), ROD_BASE.lerp(tip, 0.18) + Vector2(14, 4).rotated(time * (9.0 if holding and phase == "briga" else 0.5)), INK, 3.0, true)
	if phase in ["intro", "pronto", "cedo", "fim"]:
		var hang: = tip + Vector2(sin(time * 2.0) * 4.0, 46)
		canvas.draw_line(tip, hang, Color(1, 1, 1, 0.9), 2.0, true)
		_bobber(hang, 0.9, Ui.RED, 0.0, false)
		if phase == "pronto":
			var pulse: = 1.0 + sin(time * 5.0) * 0.12
			canvas.draw_arc(POND_C + Vector2(-20, -60), 34 * pulse, 0, TAU, 32, Color(1, 1, 1, 0.8), 4.0, true)
			canvas.draw_arc(POND_C + Vector2(-20, -60), 14 * pulse, 0, TAU, 24, Color(1, 1, 1, 0.8), 3.0, true)
		_rings_drops()
		return
	var pos: = bob
	var lift: = 0.0
	if phase == "lancando":
		var k: float = clamp(pt / CAST_T, 0.0, 1.0)
		pos = bob_from.lerp(bob, k)
		lift = sin(k * PI) * 90.0
	var sink: = 0.0
	var shake: = Vector2.ZERO
	if phase == "mordeu":
		sink = 0.55 + sin(pt * 30.0) * 0.12
	elif phase == "briga":
		var f: Dictionary = fight["f"]
		var amp: = 1.6 if fight["boss"] else 1.0
		shake = Vector2(sin(time * 13.0) * 9.0, cos(time * 9.0) * 5.0 - float(f["v"]) * 20.0) * amp
		sink = 0.35
	elif phase == "esperando" and nibble_t < 0.15:
		sink = 0.25
	var bp: = pos + shake - Vector2(0, lift)
	if phase in ["esperando", "mordeu", "briga"] and not fish.is_empty():
		var sz: float = 54.0 * float(fish["size"]) * (1.5 if fish["rarity"] == "chefe" else 1.0)
		var sp: = bob + shake * 1.4
		var dir: = 1.0
		if phase == "esperando":
			var k2: float = clamp(pt / wait_t, 0.0, 1.0)
			var a: = time * 1.6
			sp = bob + Vector2(cos(a), sin(a) * 0.6) * lerp(110.0, 30.0, k2)
			dir = -1.0 if sin(a) > 0.0 else 1.0
		elif phase == "briga":
			sp += Vector2(sin(time * 3.0) * 30.0, 22.0)
			dir = 1.0 if cos(time * 3.0) > 0.0 else -1.0
		else:
			sp += Vector2(0, 16)
		_fish_shadow(sp, sz, dir, time * 8.0)
	var pts: = PackedVector2Array()
	var mid: = (tip + bp) * 0.5 + Vector2(0, 0.0 if phase == "briga" else 30.0)
	for i in 13:
		var s: = i / 12.0
		pts.append(tip.lerp(mid, s).lerp(mid.lerp(bp, s), s))
	canvas.draw_polyline(pts, Color(0.1, 0.1, 0.15, 0.35), 4.0, true)
	canvas.draw_polyline(pts, Color(1, 1, 1, 0.95), 2.0, true)
	_rings_drops()
	if phase == "lancando":
		canvas.draw_colored_polygon(_ellipse(pos + Vector2(3, 6), Vector2(10, 5), 12), Color(0, 0, 0, 0.2))

	if bell and phase == "esperando" and pt >= wait_t - BELL_WARN:
		var bk: = clampf((pt - (wait_t - BELL_WARN)) / BELL_WARN, 0.0, 1.0)
		canvas.draw_arc(bp, 22 + bk * 16, 0, TAU, 24, Color(1.0, 0.85, 0.2, 1.0 - bk * 0.5), 4.0, true)
		_text(bp + Vector2(30, -26), "plim!", 20, Ui.GOLD, 0.0, 5)
	_bobber(bp, 1.0 + lift / 300.0, Ui.RED, sink, false)
	if phase == "mordeu":
		var bang: = bp + Vector2(0, -58)
		var s2: = 1.0 + sin(pt * 22.0) * 0.12
		var star: = PackedVector2Array()
		for i in 16:
			var rr: = (30.0 if i % 2 == 0 else 18.0) * s2
			star.append(bang + Vector2(cos(TAU * i / 16.0), sin(TAU * i / 16.0)) * rr)
		_blob(star, Ui.GOLD, INK, 3.0)
		_text(bang + Vector2(0, 13), "!", 36, Color(1, 1, 1), 40, 6)


func _rod_color() -> Color:
	for g: String in ["vara_arpao", "vara_mestre", "vara_telescopica", "vara_carbono", "vara_fibra", "vara_bambu"]:
		if gear_level(g) > 0:
			return ART.rod_color(g)
	return Color(0.72, 0.45, 0.22) if not rod else Color(0.55, 0.75, 0.3)


func _rings_drops() -> void :
	for rg: Array in rings:
		var age: float = rg[1]
		var a2: float = clamp(1.0 - age / 1.4, 0.0, 1.0)
		canvas.draw_arc(rg[0], 10.0 + age * 40.0, 0, TAU, 24, Color(1, 1, 1, a2 * 0.8), 3.0, true)
	for dp: Array in drops:
		canvas.draw_circle(dp[0], 4.0, Color(0.85, 0.96, 1.0, clamp(dp[2] * 2.0, 0.0, 1.0)))


func _bobber(p: Vector2, s: float, col: Color, sink: float, dim: bool) -> void :
	var r: = 12.0 * s
	if dim:
		canvas.draw_circle(p, r, Color(0.85, 0.82, 0.78))
		canvas.draw_arc(p, r, 0, TAU, 20, INK, 2.5, true)
		if col == Ui.GREEN:
			canvas.draw_line(p + Vector2(-5, 0), p + Vector2(-1, 5), Ui.GREEN.darkened(0.2), 3.0, true)
			canvas.draw_line(p + Vector2(-1, 5), p + Vector2(6, -5), Ui.GREEN.darkened(0.2), 3.0, true)
		else:
			canvas.draw_line(p + Vector2(-5, -5), p + Vector2(5, 5), Color(0.55, 0.5, 0.45), 3.0, true)
			canvas.draw_line(p + Vector2(5, -5), p + Vector2(-5, 5), Color(0.55, 0.5, 0.45), 3.0, true)
		return
	var c: = p + Vector2(0, r * sink * 1.2)
	var bnm: = "loja_boia_patinho" if duck else ("loja_boia_sino" if bell else "boia")
	var drew: = _spr(canvas, bnm, c + Vector2(r * 0.15, -r * 0.3), r * 3.2, r * 2.8) if duck else _spr(canvas, bnm, c + Vector2(0, -r * 0.55), r * 2.6, r * 3.4)
	if not drew:
		if duck:
			_blob(_ellipse(c + Vector2(0, r * 0.2), Vector2(r * 1.25, r * 0.85), 18), Color(1.0, 0.86, 0.2), INK, 2.5)
			_blob(_ellipse(c + Vector2(r * 0.55, - r * 0.75), Vector2(r * 0.62, r * 0.6), 16), Color(1.0, 0.86, 0.2), INK, 2.5)
			_blob(PackedVector2Array([c + Vector2(r * 1.05, - r * 0.8), c + Vector2(r * 1.6, - r * 0.62), c + Vector2(r * 1.05, - r * 0.5)]), Color(1.0, 0.5, 0.15), INK, 2.0)
			canvas.draw_circle(c + Vector2(r * 0.7, - r * 0.9), r * 0.14, INK)
			canvas.draw_arc(c + Vector2( - r * 0.3, r * 0.1), r * 0.5, PI * 0.1, PI * 0.8, 8, Color(0.85, 0.6, 0.1), 2.0, true)
		else:
			canvas.draw_line(c + Vector2(0, - r * 0.8), c + Vector2(0, - r * 1.9), INK, 4.0, true)
			canvas.draw_line(c + Vector2(0, - r * 0.8), c + Vector2(0, - r * 1.9), Color(1, 1, 1), 2.0, true)
			canvas.draw_circle(c + Vector2(0, - r * 1.95), r * 0.28, Color(1.0, 0.85, 0.2) if not bell else Ui.GOLD.lightened(0.3))
			canvas.draw_circle(c, r, Color(1, 1, 1))
			var half: = PackedVector2Array()
			for i in 13:
				var a: = PI * i / 12.0
				half.append(c + Vector2(cos(a), sin(a)) * r)
			canvas.draw_colored_polygon(half, col)
			canvas.draw_arc(c, r, 0, TAU, 24, INK, 2.5, true)
			canvas.draw_circle(c + Vector2( - r * 0.35, - r * 0.4), r * 0.22, Color(1, 1, 1, 0.9))
	if sink > 0.0:
		var water: = PackedVector2Array()
		for i in 13:
			var a2: = PI * i / 12.0
			water.append(c + Vector2(cos(a2) * r * 1.35, r * (1.0 - sink * 1.6) + sin(a2) * r * 0.9))
		canvas.draw_colored_polygon(water, Color(0.3, 0.62, 0.88, 0.85))
		canvas.draw_arc(p + Vector2(0, r * 0.2), r * 1.3, PI * 0.05, PI * 0.95, 12, Color(1, 1, 1, 0.8), 2.0, true)


func _fish_shadow(c: Vector2, sz: float, dir: float, wig: float) -> void :
	var col: = Color(0.04, 0.12, 0.3, 0.4)
	canvas.draw_colored_polygon(_ellipse(c, Vector2(sz * 0.5, sz * 0.22), 20), col)
	var tb: = c + Vector2( - dir * sz * 0.45, 0)
	var sw: = sin(wig) * sz * 0.08
	canvas.draw_colored_polygon(PackedVector2Array([tb, tb + Vector2( - dir * sz * 0.28, - sz * 0.2 + sw), tb + Vector2( - dir * sz * 0.28, sz * 0.2 + sw)]), col)



# Chefes com corpo próprio: polvo, enguia e baleia.
func _fish_special(c: Vector2, ln: float, f: Dictionary, dir: float, wig: float, shape: String) -> void:
	var col: Color = f.get("color", Color.WHITE)
	var col2: Color = f.get("color2", col.darkened(0.3))
	var lw: = maxf(1.5, ln * 0.035)
	match shape:
		"polvo":
			var r: = ln * 0.3
			var hc: = c + Vector2(0, -r * 0.35)
			for k in 6:
				var bx: = -r * 0.8 + k * r * 0.32
				var pts: = PackedVector2Array()
				for j in 7:
					var s: = j / 6.0
					pts.append(c + Vector2(bx + sin(wig + k * 1.3 + s * 3.0) * r * 0.25 * s, r * 0.2 + s * r * 0.9))
				canvas.draw_polyline(pts, INK, r * 0.28 + 3.0, true)
				canvas.draw_polyline(pts, col2, r * 0.28, true)
				canvas.draw_circle(pts[3], r * 0.05, col.lightened(0.4))
			_blob(_ellipse(hc, Vector2(r * 1.0, r * 0.95), 22), col, INK, lw)
			canvas.draw_colored_polygon(_ellipse(hc + Vector2(-r * 0.3, -r * 0.4), Vector2(r * 0.25, r * 0.18), 10), Color(1, 1, 1, 0.35))
			# máscara de ladrão
			var mask: = Rect2(hc + Vector2(-r * 0.85, -r * 0.05), Vector2(r * 1.7, r * 0.4))
			canvas.draw_rect(mask, INK)
			for s in [-1, 1]:
				var e: = hc + Vector2(s * r * 0.38, r * 0.15)
				canvas.draw_circle(e, r * 0.16, Color.WHITE)
				canvas.draw_circle(e + Vector2(dir * r * 0.05, 0), r * 0.08, INK)
			canvas.draw_arc(hc + Vector2(0, r * 0.55), r * 0.18, 0.2, PI - 0.2, 8, INK, lw, true)
			# saquinho de moedas roubado
			var bag: = c + Vector2(dir * r * 1.15, r * 0.5)
			_blob(_ellipse(bag, Vector2(r * 0.32, r * 0.3), 12), Color(0.85, 0.72, 0.45), INK, lw * 0.7)
			_text(bag + Vector2(0, r * 0.12), "$", int(maxf(8.0, r * 0.38)), Color(0.5, 0.35, 0.1), r)
		"enguia":
			var pts: = PackedVector2Array()
			var n: = 16
			for j in n:
				var s: = j / float(n - 1)
				pts.append(c + Vector2(dir * (s - 0.5) * ln * 1.1, sin(wig + s * 7.0) * ln * 0.09))
			canvas.draw_polyline(pts, INK, ln * 0.2 + 4.0, true)
			canvas.draw_polyline(pts, col, ln * 0.2, true)
			for j in range(2, n - 2, 3):
				canvas.draw_circle(pts[j], ln * 0.035, col2)
			var hd: = pts[n - 1]
			canvas.draw_circle(hd, ln * 0.13, col)
			canvas.draw_arc(hd, ln * 0.13, 0, TAU, 14, INK, lw, true)
			canvas.draw_circle(hd + Vector2(dir * ln * 0.03, -ln * 0.04), ln * 0.045, Color.WHITE)
			canvas.draw_circle(hd + Vector2(dir * ln * 0.04, -ln * 0.04), ln * 0.022, INK)
			# faíscas
			for k in 3:
				var sp: = pts[(k * 5 + int(wig * 2.0)) % n] + Vector2(0, -ln * 0.16)
				canvas.draw_polyline(PackedVector2Array([sp, sp + Vector2(4, -6) * ln * 0.012, sp + Vector2(-2, -9) * ln * 0.012, sp + Vector2(5, -16) * ln * 0.012]), col2, maxf(1.5, ln * 0.02), true)
		"baleia":
			var rx: = ln * 0.55
			var ry: = ln * 0.32
			var tb: = c + Vector2(-dir * rx * 0.9, -ry * 0.1)
			var sw: = sin(wig * 0.5) * ry * 0.2
			_blob(PackedVector2Array([tb, tb + Vector2(-dir * ln * 0.25, -ry * 0.8 + sw), tb + Vector2(-dir * ln * 0.12, 0), tb + Vector2(-dir * ln * 0.25, ry * 0.5 + sw)]), col.darkened(0.15), INK, lw)
			_blob(_ellipse(c, Vector2(rx, ry), 26), col, INK, lw)
			canvas.draw_colored_polygon(_ellipse(c + Vector2(dir * rx * 0.1, ry * 0.45), Vector2(rx * 0.8, ry * 0.45), 18), col2)
			for k in 4:
				canvas.draw_line(c + Vector2(dir * rx * (0.5 - k * 0.25), ry * 0.15), c + Vector2(dir * rx * (0.45 - k * 0.25), ry * 0.8), col2.darkened(0.15), lw * 0.6)
			var eye: = c + Vector2(dir * rx * 0.55, -ry * 0.1)
			var awake: bool = fight.get("sp", {}).get("state", "sleep") == "awake" and phase == "briga" and f.get("id", "") == "baleia_dorminhoca"
			if awake:
				canvas.draw_circle(eye, ry * 0.18, Color.WHITE)
				canvas.draw_circle(eye + Vector2(dir * ry * 0.05, 0), ry * 0.09, INK)
			else:
				canvas.draw_arc(eye, ry * 0.15, 0.2, PI - 0.2, 8, INK, lw, true)
			# gorro de dormir
			var hb: = c + Vector2(dir * rx * 0.1, -ry * 0.92)
			_blob(PackedVector2Array([hb + Vector2(-rx * 0.35, 0), hb + Vector2(rx * 0.35, 0), hb + Vector2(-dir * rx * 0.6, -ry * 0.7)]), Color(0.4, 0.45, 0.85), INK, lw)
			canvas.draw_circle(hb + Vector2(-dir * rx * 0.6, -ry * 0.7), ry * 0.13, Color.WHITE)
			# jato
			canvas.draw_line(c + Vector2(dir * rx * 0.2, -ry), c + Vector2(dir * rx * 0.2, -ry * 1.4), Color(0.8, 0.92, 1.0), lw * 1.5, true)


# Peixe com sprite de IA: de perfil virado para a direita, espelhado por dir.
# A ondulação vira uma leve rotação + cisalhamento; silhueta = sprite escuro.
func _fish_spr(c: Vector2, ln: float, f: Dictionary, dir: float, wig: float) -> bool:
	var fid: String = f.get("id", "")
	if fid == "":
		return false
	var sp: = SPR.tex("pesca", "f_" + fid)
	if sp == null:
		return false
	var shape: String = f.get("shape", "")
	var box: = Vector2(ln * 1.3, ln * 0.95)
	match shape:
		"enguia": box = Vector2(ln * 1.4, ln * 0.6)
		"polvo": box = Vector2(ln * 1.05, ln * 1.15)
		"baleia": box = Vector2(ln * 1.45, ln * 1.05)
	var sz: = sp.get_size()
	var sc: = sz * minf(box.x / sz.x, box.y / sz.y)
	var mod: = Color.WHITE
	if bool(f.get("sil", false)):
		mod = Color(0.17, 0.15, 0.22, 0.92)
	var awake: bool = shape == "baleia" and fid == "baleia_dorminhoca" and phase == "briga" and fight.get("sp", {}).get("state", "sleep") == "awake"
	if awake:
		var pu: = 0.7 + 0.3 * sin(time * 10.0)
		mod = Color(1.0, pu, pu)
	canvas.draw_set_transform_matrix(Transform2D(sin(wig) * 0.05 * dir, Vector2(-1.0 if dir < 0.0 else 1.0, 1.0), sin(wig * 1.3) * 0.1, c))
	canvas.draw_texture_rect(sp, Rect2(-sc * 0.5, sc), false, mod)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	if awake:
		_text(c + Vector2(0, -sc.y * 0.55), "!", int(maxf(16.0, ln * 0.3)), Ui.RED, 0.0, 4)
	return true


func _fish(c: Vector2, ln: float, f: Dictionary, dir: float, wig: float) -> void :
	if _fish_spr(c, ln, f, dir, wig):
		return
	var shape: String = f.get("shape", "")
	if shape != "":
		_fish_special(c, ln, f, dir, wig, shape)
		return
	var col: Color = f.get("color", Color(0.6, 0.75, 0.9))
	var col2: Color = f.get("color2", col.darkened(0.3))
	var rx: = ln * 0.5
	var ry: = ln * 0.3
	var sw: = sin(wig) * ry * 0.35
	var tb: = c + Vector2( - dir * rx * 0.85, 0)
	var lw: = maxf(1.5, ln * 0.035)
	_blob(PackedVector2Array([tb, tb + Vector2( - dir * ln * 0.36, - ry * 0.95 + sw), tb + Vector2( - dir * ln * 0.26, sw), tb + Vector2( - dir * ln * 0.36, ry * 0.95 + sw)]), col2, INK, lw)
	_blob(PackedVector2Array([c + Vector2( - dir * rx * 0.4, - ry * 0.8), c + Vector2(dir * rx * 0.1, - ry * 1.55), c + Vector2(dir * rx * 0.35, - ry * 0.85)]), col2, INK, maxf(1.5, ln * 0.03))
	var deco: String = f.get("deco", "")
	if deco == "espinho":
		for k in 7:
			var a: = PI * 0.15 + k * PI * 0.25
			var e: = c + Vector2(cos(a) * rx, sin(a) * ry)
			_blob(PackedVector2Array([e + Vector2(cos(a + 1.4), sin(a + 1.4)) * ry * 0.18, e + Vector2(cos(a), sin(a)) * ry * 0.45, e + Vector2(cos(a - 1.4), sin(a - 1.4)) * ry * 0.18]), col2, INK, maxf(1.0, ln * 0.02))
	var body_pts: = _ellipse(c, Vector2(rx, ry), 24)
	canvas.draw_colored_polygon(body_pts, col)
	canvas.draw_colored_polygon(_ellipse(c + Vector2(dir * rx * 0.05, ry * 0.38), Vector2(rx * 0.75, ry * 0.5), 16), col.lightened(0.35))
	if deco == "pintas":
		for k in 6:
			var sp: = c + Vector2(dir * (rx * 0.4 - (k % 3) * rx * 0.4), - ry * 0.35 + int(k / 3) * ry * 0.45)
			canvas.draw_circle(sp, ry * 0.13, Color(col2, 0.85))
	elif deco == "raio":
		canvas.draw_polyline(PackedVector2Array([c + Vector2( - dir * rx * 0.6, - ry * 0.1), c + Vector2( - dir * rx * 0.2, - ry * 0.45), c + Vector2( - dir * rx * 0.05, ry * 0.05), c + Vector2(dir * rx * 0.35, - ry * 0.35)]), col2, maxf(2.0, ln * 0.05), true)
	else:
		for k in 3:
			var sx: = c + Vector2(dir * (rx * 0.05 - k * rx * 0.3), - ry * 0.25)
			canvas.draw_colored_polygon(_ellipse(sx, Vector2(rx * 0.08, ry * 0.28), 8), Color(col2, 0.55))
	var closed: = body_pts.duplicate()
	closed.append(body_pts[0])
	canvas.draw_polyline(closed, INK, maxf(2.0, ln * 0.045), true)
	_blob(_ellipse(c + Vector2(dir * rx * 0.05, ry * 0.25), Vector2(rx * 0.22, ry * 0.3), 10, - dir * 0.6 + sin(wig * 1.3) * 0.3), col2, INK, maxf(1.2, ln * 0.025))
	canvas.draw_colored_polygon(_ellipse(c + Vector2(dir * rx * 0.1, - ry * 0.5), Vector2(rx * 0.45, ry * 0.15), 12), Color(1, 1, 1, 0.4))
	var eye: = c + Vector2(dir * rx * 0.55, - ry * 0.18)
	canvas.draw_circle(eye, ry * 0.32, Color(1, 1, 1))
	canvas.draw_arc(eye, ry * 0.32, 0, TAU, 12, INK, maxf(1.0, ln * 0.025), true)
	canvas.draw_circle(eye + Vector2(dir * ry * 0.08, 0), ry * 0.17, INK)
	canvas.draw_circle(eye + Vector2(dir * ry * 0.02, - ry * 0.08), ry * 0.06, Color(1, 1, 1))
	canvas.draw_arc(c + Vector2(dir * rx * 0.86, ry * 0.18), ry * 0.18, PI * 0.2, PI * 0.9, 6, INK, maxf(1.0, ln * 0.02), true)
	match deco:
		"bigode", "rabugento":
			for k in 2:
				var m: = c + Vector2(dir * rx * 0.9, ry * 0.15)
				canvas.draw_polyline(PackedVector2Array([m, m + Vector2(dir * ln * 0.12, ry * (0.3 + k * 0.4)), m + Vector2(dir * ln * 0.22, ry * (0.2 + k * 0.6))]), INK, maxf(1.0, ln * 0.025), true)
			if deco == "rabugento":
				canvas.draw_line(eye + Vector2( - dir * ry * 0.4, - ry * 0.3), eye + Vector2(dir * ry * 0.4, - ry * 0.55), INK, maxf(1.5, ln * 0.04), true)
		"bravo":
			canvas.draw_line(eye + Vector2( - dir * ry * 0.35, - ry * 0.5), eye + Vector2(dir * ry * 0.35, - ry * 0.3), INK, maxf(1.5, ln * 0.035), true)
		"dente":
			var mo: = c + Vector2(dir * rx * 0.62, ry * 0.32)
			canvas.draw_arc(mo, ry * 0.32, 0.1, PI - 0.1, 8, INK, maxf(1.5, ln * 0.03), true)
			for k in 3:
				var tx: = mo + Vector2((k - 1) * ry * 0.2, ry * 0.08)
				_blob(PackedVector2Array([tx + Vector2( - ry * 0.08, 0), tx + Vector2(ry * 0.08, 0), tx + Vector2(0, ry * 0.18)]), Color.WHITE, INK, maxf(1.0, ln * 0.015))
		"espada":
			var nose: = c + Vector2(dir * rx * 0.95, 0)
			canvas.draw_line(nose, nose + Vector2(dir * ln * 0.38, - ry * 0.1), INK, maxf(2.5, ln * 0.05), true)
			canvas.draw_line(nose, nose + Vector2(dir * ln * 0.38, - ry * 0.1), col2.lightened(0.3), maxf(1.2, ln * 0.025), true)
		"chifre":
			for k in 2:
				var hb: = c + Vector2(dir * rx * (0.3 + k * 0.2), - ry * 0.85)
				_blob(PackedVector2Array([hb, hb + Vector2(dir * ry * 0.4, - ry * 0.7), hb + Vector2(dir * ry * 0.3, 0)]), Ui.GOLD, INK, maxf(1.0, ln * 0.02))
		"cachecol":
			var nk: = c + Vector2(dir * rx * 0.3, 0)
			canvas.draw_line(nk + Vector2(0, -ry * 0.9), nk + Vector2(0, ry * 0.9), INK, ry * 0.42 + 2.0)
			canvas.draw_line(nk + Vector2(0, -ry * 0.9), nk + Vector2(0, ry * 0.9), col2, ry * 0.42)
			_blob(PackedVector2Array([nk + Vector2(0, ry * 0.5), nk + Vector2(-dir * rx * 0.3, ry * 1.2), nk + Vector2(-dir * rx * 0.1, ry * 1.3)]), col2, INK, maxf(1.0, ln * 0.02))
		"gelo":
			for k in 3:
				var sp: = c + Vector2(dir * (rx * 0.2 - k * rx * 0.3), -ry * 0.1 + (k % 2) * ry * 0.3)
				_sparkle(sp, ry * 0.18)
		"chifre_narval":
			var nose: = c + Vector2(dir * rx * 0.9, -ry * 0.25)
			var tipn: = nose + Vector2(dir * ln * 0.45, -ry * 0.5)
			_blob(PackedVector2Array([nose + Vector2(0, -ry * 0.1), tipn, nose + Vector2(0, ry * 0.12)]), Color(0.98, 0.95, 0.85), INK, maxf(1.0, ln * 0.02))
			for k in 3:
				var q: = nose.lerp(tipn, 0.25 + k * 0.22)
				canvas.draw_line(q + Vector2(0, -ry * 0.06), q + Vector2(-dir * ry * 0.06, ry * 0.06), INK, 1.0)
		"cego":
			canvas.draw_circle(eye, ry * 0.32, col)
			canvas.draw_line(eye + Vector2(-ry * 0.2, 0), eye + Vector2(ry * 0.2, 0), INK, maxf(1.5, ln * 0.03), true)
			canvas.draw_line(c + Vector2(dir * rx * 0.9, 0), c + Vector2(dir * rx * 1.25, -ry * 0.4), INK, maxf(1.0, ln * 0.02), true)
		"lanterna":
			var st: = c + Vector2(dir * rx * 0.3, -ry * 0.9)
			var bulb: = st + Vector2(dir * ln * 0.3, -ry * 0.5)
			canvas.draw_polyline(PackedVector2Array([st, st + Vector2(dir * ln * 0.12, -ry * 0.8), bulb]), INK, maxf(1.5, ln * 0.025), true)
			canvas.draw_circle(bulb, ry * 0.5, Color(col2, 0.3))
			canvas.draw_circle(bulb, ry * 0.22, col2)
			canvas.draw_arc(bulb, ry * 0.22, 0, TAU, 10, INK, maxf(1.0, ln * 0.02), true)
		"cristal":
			for k in 3:
				var cb2: = c + Vector2(dir * (-rx * 0.3 + k * rx * 0.3), -ry * 0.85)
				_blob(PackedVector2Array([cb2 + Vector2(-ry * 0.15, 0), cb2 + Vector2(0, -ry * (0.5 + 0.2 * (k % 2))), cb2 + Vector2(ry * 0.15, 0)]), col2, INK, maxf(1.0, ln * 0.02))
		"oculos":
			canvas.draw_arc(eye, ry * 0.42, 0, TAU, 14, INK, maxf(1.5, ln * 0.03), true)
			canvas.draw_line(eye + Vector2(-dir * ry * 0.42, 0), eye + Vector2(-dir * ry * 0.9, -ry * 0.1), INK, maxf(1.0, ln * 0.02), true)
			for k in 2:
				var m2: = c + Vector2(dir * rx * 0.85, ry * 0.2)
				canvas.draw_polyline(PackedVector2Array([m2, m2 + Vector2(dir * ln * 0.08, ry * (0.5 + k * 0.4)), m2 + Vector2(dir * ln * 0.02, ry * (0.9 + k * 0.4))]), Color(0.95, 0.95, 0.95), maxf(1.5, ln * 0.03), true)
		"musgo":
			for k in 4:
				var mp: = c + Vector2(dir * (rx * 0.3 - k * rx * 0.25), -ry * 0.75)
				canvas.draw_circle(mp, ry * 0.18, col2)
		"escamas":
			for k in 8:
				var ep: = c + Vector2(dir * (rx * 0.2 - (k % 4) * rx * 0.25), -ry * 0.2 + int(k / 4.0) * ry * 0.4)
				canvas.draw_arc(ep, ry * 0.18, PI * 0.1, PI * 0.9, 6, col2, maxf(1.5, ln * 0.03), true)
		"asas", "pegaso":
			var wb: = c + Vector2(-dir * rx * 0.1, -ry * 0.5)
			var flap: = sin(wig * 1.5) * ry * 0.5
			_blob(PackedVector2Array([wb, wb + Vector2(-dir * rx * 0.7, -ry * 1.3 - flap), wb + Vector2(-dir * rx * 0.2, -ry * 0.9 - flap), wb + Vector2(dir * rx * 0.3, -ry * 0.2)]), Color(1, 1, 1, 0.95), INK, maxf(1.2, ln * 0.025))
			if deco == "pegaso":
				var hb2: = c + Vector2(dir * rx * 0.55, -ry * 0.8)
				_blob(PackedVector2Array([hb2, hb2 + Vector2(dir * ry * 0.3, -ry * 0.9), hb2 + Vector2(dir * ry * 0.35, 0)]), col2, INK, maxf(1.0, ln * 0.02))
		"arco":
			var acs: = [Color(0.95, 0.35, 0.35), Color(1.0, 0.8, 0.3), Color(0.4, 0.85, 0.45), Color(0.4, 0.6, 1.0)]
			for k in 4:
				canvas.draw_line(c + Vector2(-dir * rx * 0.6, -ry * 0.3 + k * ry * 0.18), c + Vector2(dir * rx * 0.4, -ry * 0.3 + k * ry * 0.18), acs[k], maxf(1.5, ry * 0.15))
		"coroa":
			var cb: = c + Vector2(dir * rx * 0.2, - ry * 1.0)
			var w: = rx * 0.5
			var crown: = PackedVector2Array([cb + Vector2( - w, 0), cb + Vector2( - w, - ry * 0.7), cb + Vector2( - w * 0.5, - ry * 0.35), cb + Vector2(0, - ry * 0.85), 
				cb + Vector2(w * 0.5, - ry * 0.35), cb + Vector2(w, - ry * 0.7), cb + Vector2(w, 0)])
			_blob(crown, Ui.GOLD, INK, maxf(1.5, ln * 0.03))
			canvas.draw_circle(cb + Vector2(0, - ry * 0.25), ry * 0.1, Ui.RED)


func _banner() -> void :
	if phase in ["resultado", "fim", "intro", "chefe"]:
		return
	var w: = 480.0
	var r: = Rect2(SCENE.get_center().x - w * 0.5, SCENE.position.y + 14, w, 48)
	var col: = Ui.PAPER
	if phase == "mordeu":
		col = Ui.GOLD.lightened(0.45) if int(pt * 8.0) % 2 == 0 else Ui.GOLD.lightened(0.2)
	elif phase == "cedo":
		col = Color(1.0, 0.8, 0.75)
	elif phase == "briga" and fight.get("boss", false):
		col = Color(1.0, 0.75, 0.75)
	var t: = msg
	if hit_t > 0.0 and hit_msg != "" and phase == "briga":
		t = hit_msg
		col = Color(1.0, 0.92, 0.55) if int(hit_t * 8.0) % 2 == 0 else Color(1.0, 0.8, 0.5)
	canvas.draw_style_box(sbox_cached(col, INK, 16, 3), r)
	_text(Vector2(r.get_center().x, r.position.y + 33), t, 21, INK, w - 20)



func _bar_panel() -> void :
	canvas.draw_style_box(sb_frame, BAR)
	var fighting: = phase == "briga"
	var boss: bool = fight.get("boss", false)
	var title: = "Linha"
	if fighting:
		title = "CHEFE!" if boss else str(fish["name"]).split(" ")[0] + "!"
	_text(Vector2(BAR.get_center().x, BAR.position.y + 44), title, 24, Ui.PAPER, BAR.size.x - 10, 6)
	canvas.draw_style_box(sbox_cached(Color(0.13, 0.41, 0.72), INK, 14, 3), TRACK.grow(6))
	var tr: = TRACK
	var deep: = Color(0.1, 0.33, 0.62)
	for i in 4:
		var k: = i / 4.0
		canvas.draw_rect(Rect2(tr.position.x, tr.position.y + tr.size.y * k, tr.size.x, tr.size.y / 4.0), Color(0.2, 0.5, 0.82).lerp(deep, k))
	for i in 5:
		var by: = tr.end.y - fmod(time * 40.0 + i * 97.0, tr.size.y)
		canvas.draw_arc(Vector2(tr.position.x + 14 + (i * 23) % 56, by), 4.0, 0, TAU, 8, Color(1, 1, 1, 0.4), 1.5, true)
	var zy: = 0.0
	var zh: float = minf(0.6, float(RARITY["comum"]["zone"]) * float(kit.get("zone", 1.0)))
	var fy: = 0.5
	var prog: = 0.0
	var is_in: = false
	var has_fight: = not fight.is_empty() and (fighting or phase == "resultado")
	if has_fight:
		zy = fight["zone"]["y"]
		zh = fight["zone"]["h"]
		fy = fight["f"]["y"]
		prog = fight["prog"]
		is_in = inside(fight["zone"], fy)
	var zr: = Rect2(tr.position.x + 4, tr.end.y - (zy + zh) * tr.size.y, tr.size.x - 8, zh * tr.size.y)
	var zc: = Color(0.45, 0.92, 0.35, 0.9 if is_in else 0.7)
	if not fighting:
		zc = Color(0.6, 0.75, 0.6, 0.5)
	canvas.draw_style_box(sbox_cached(zc, Color(0.12, 0.4, 0.1), 10, 3), zr)
	canvas.draw_rect(Rect2(zr.position + Vector2(8, 6), Vector2(zr.size.x - 16, 5)), Color(1, 1, 1, 0.45))
	if has_fight:
		var fp: = Vector2(tr.get_center().x, tr.end.y - fy * tr.size.y)
		var fv: float = fight["f"]["v"]
		var tell: bool = boss and float(fight["f"]["t"]) < 0.3 and fight["fish"]["move"] != "onda"
		if tell:
			fp.x += sin(time * 60.0) * 4.0
		_fish(fp, 56.0 if boss else 46.0, fish, 1.0 if fv >= 0.0 else -1.0, time * 12.0)
		if dark() and fighting:

			var dist: = absf(fy - (zy + zh * 0.5)) - zh * 0.5
			var vis: = clampf(1.0 - dist / 0.18, 0.0, 1.0)
			vis = maxf(vis, 0.6 if fmod(time, 1.4) < 0.18 else 0.0)
			if vis < 1.0:
				canvas.draw_rect(Rect2(tr.position.x, fp.y - 34, tr.size.x, 68), Color(deep.darkened(0.3), 0.92 * (1.0 - vis)))
		if is_in and fighting:
			for k in 2:
				var sp: = fp + Vector2(cos(time * 6.0 + k * PI) * 34.0, sin(time * 6.0 + k * PI) * 14.0)
				_sparkle(sp, 6.0)
		_boss_fx(tr, fp)
	else:
		_text(Vector2(tr.get_center().x, tr.get_center().y + 10), "?", 46, Color(1, 1, 1, 0.5), 60)

	if fighting and float(fight.get("wind", 0.0)) != 0.0:
		var wv: = wind_at(fight)
		var ac: = Vector2(tr.position.x - 2, tr.get_center().y)
		var up: = - signf(wv)
		var ln: = 18.0 + absf(wv) * 30.0
		canvas.draw_line(ac, ac + Vector2(0, up * ln), Color.WHITE, 4.0, true)
		_blob(PackedVector2Array([ac + Vector2(-8, up * ln), ac + Vector2(8, up * ln), ac + Vector2(0, up * (ln + 12))]), Color.WHITE, INK, 2.0)

	canvas.draw_style_box(sbox_cached(Color(0.25, 0.18, 0.12), INK, 10, 3), PROG.grow(4))
	var ph: = PROG.size.y * prog
	var pc: = Color(0.95, 0.3, 0.2).lerp(Ui.GOLD, clamp(prog * 2.0, 0.0, 1.0)).lerp(Color(0.4, 0.88, 0.3), clamp(prog * 2.0 - 1.0, 0.0, 1.0))
	if ph > 2.0:
		canvas.draw_rect(Rect2(PROG.position.x, PROG.end.y - ph, PROG.size.x, ph), pc)
		canvas.draw_rect(Rect2(PROG.position.x + 5, PROG.end.y - ph + 4, 5, max(0.0, ph - 10)), Color(1, 1, 1, 0.4))
	if boss and has_fight:
		for m in range(1, BOSS_MARKS):
			var my: = PROG.end.y - PROG.size.y * m / float(BOSS_MARKS)
			var got: = prog >= float(m) / BOSS_MARKS
			canvas.draw_line(Vector2(PROG.position.x - 6, my), Vector2(PROG.end.x + 6, my), Ui.GOLD if got else Color.WHITE, 4.0)
			_sparkle(Vector2(PROG.end.x + 8, my), 7.0 if got else 4.0)
	var hy: = BAR.end.y - 44
	var hint: = "Segure!" if fighting else ("Toque!" if phase in ["pronto", "mordeu"] else "Espere...")
	var hc: = Ui.GOLD if (fighting and holding) or phase == "mordeu" else Ui.PAPER
	_text(Vector2(BAR.get_center().x, hy + 10), hint, 26, hc, BAR.size.x - 10, 6)
	if fighting:
		var arrow: = Vector2(BAR.get_center().x, hy - 22)
		var up2: = -1.0 if holding else 1.0
		_blob(PackedVector2Array([arrow + Vector2(-12, - up2 * 6), arrow + Vector2(12, - up2 * 6), arrow + Vector2(0, up2 * 8)]), Ui.GREEN if holding else Color(0.7, 0.7, 0.7), INK, 2.0)


# golpes dos chefes na trilha da faixa: aviso, tinta, choque, sono
func _boss_fx(tr: Rect2, fp: Vector2) -> void:
	if not fight.get("boss", false) or phase != "briga":
		return
	var sp: Dictionary = fight.get("sp", {})
	var mv: String = fight["fish"]["move"]
	if float(sp.get("tell", 0.0)) > 0.0 and mv in ["polvo", "enguia", "baleia"]:
		var blink: = int(time * 12.0) % 2 == 0
		canvas.draw_rect(tr, Color(1, 0.9, 0.2, 0.25 if blink else 0.1))
		var warn: = {"polvo": "tentáculo!", "enguia": "vai dar choque!", "baleia": "bocejo..."}
		_text(Vector2(tr.get_center().x, tr.position.y - 6), String(warn.get(mv, "!")), 15, Ui.GOLD, tr.size.x + 60, 5)
	match String(sp.get("fx", "")):
		"tinta":
			var a: = clampf(float(sp.get("on", 0.0)) / 0.6, 0.0, 1.0)
			for k in 5:
				var bp: = fp + Vector2(sin(k * 2.1) * 22.0, cos(k * 1.3) * 40.0)
				canvas.draw_circle(bp, 26.0 - k * 2.0, Color(0.1, 0.05, 0.15, 0.85 * a))
		"choque":
			var z: Dictionary = fight["zone"]
			var zy: = tr.end.y - (float(z["y"]) + float(z["h"]) * 0.5) * tr.size.y
			for k in 3:
				var x: = tr.position.x + 10 + k * 30
				var pts: = PackedVector2Array([Vector2(x, zy - 30), Vector2(x + 8, zy - 8), Vector2(x - 4, zy), Vector2(x + 10, zy + 28)])
				canvas.draw_polyline(pts, Color(1.0, 0.95, 0.3), 4.0, true)
	if mv == "baleia" and String(sp.get("state", "")) == "sleep":
		for k in 3:
			var zp: = fp + Vector2(20 + k * 10, -20 - k * 14 - fmod(time * 20.0, 14.0))
			_text(zp, "z", 14 + k * 4, Color.WHITE, 0.0, 4)


func _sparkle(p: Vector2, r: float) -> void :
	var pts: = PackedVector2Array()
	for i in 8:
		pts.append(p + Vector2(cos(TAU * i / 8.0), sin(TAU * i / 8.0)) * (r if i % 2 == 0 else r * 0.35))
	_blob(pts, Color(1.0, 0.95, 0.5), INK, 1.5)


func _star(c: Vector2, r: float, on: bool) -> void :
	var pts: = PackedVector2Array()
	for i in 10:
		var a: = - PI * 0.5 + TAU * i / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	_blob(pts, Ui.GOLD if on else Color(0.8, 0.78, 0.74), INK, 3.0)



func _shade(k: = 1.0) -> void :
	canvas.draw_rect(_ext(), Color(0, 0, 0, 0.25 * k))


func _paper(r: Rect2) -> void :
	canvas.draw_style_box(sbox_cached(Color(0, 0, 0, 0.25), Color(0, 0, 0, 0), 22, 0), Rect2(r.position + Vector2(8, 10), r.size))
	canvas.draw_style_box(sb_card, r)


func _intro_card() -> void:
	var size: = Vector2(470, 300)
	var r: = Rect2(SCENE.get_center() - size * 0.5 + Vector2(0, -20), size)
	var acc: Color = water()["accent"]
	_shade()
	_paper(r)
	var rib: = Rect2(r.position + Vector2(18, 16), Vector2(r.size.x - 36, 44))
	canvas.draw_style_box(sbox_cached(acc.darkened(0.15), INK, 12, 3), rib)
	var head: = "Ponto %d de %d" % [spot_i + 1, PD.spot_count(plan)]
	if boss_kind == "final":
		head = "Último ponto: o CHEFE!"
	_text(Vector2(rib.get_center().x, rib.position.y + 32), head, 24, Color.WHITE, rib.size.x, 6)
	var y: = r.position.y + 100
	_text(Vector2(r.get_center().x, y), String(water()["name"]), 32, INK, r.size.x - 20)
	if bool(water()["bonus"]):
		_text(Vector2(r.get_center().x, y + 28), "Água de bônus! " + String(water().get("desc", "")), 16, acc.darkened(0.45), r.size.x - 20)
	# peixes que moram aqui (silhuetas dos que ainda não foram pescados)
	var list: = PD.pool(wi)
	for i in list.size():
		var f: Dictionary = list[i]
		var x: = r.get_center().x + (i - (list.size() - 1) * 0.5) * 66.0
		var known: = dex.has(f["id"])
		_fish(Vector2(x, y + 74 + sin(time * 3.0 + i) * 4.0), 50.0, f if known else {"id": f["id"], "sil": true, "color": Color(0.35, 0.33, 0.38), "color2": Color(0.25, 0.23, 0.28), "size": 1.0}, 1.0, time * 5.0 + i)
	var line: = ""
	if event != "":
		line = "%s %s" % [String(PD.EVENTS[event]["name"]), String(PD.EVENTS[event]["desc"])]
	elif mod != "":
		line = "%s: %s" % [String(MODS[mod]["name"]), String(MODS[mod]["desc"])]
	if boss_kind == "meio":
		line = "No fim deste ponto: %s (chefe do meio)" % String(PD.BOSS_NAMES[spot["boss"]])
	if line != "":
		_text(Vector2(r.get_center().x, y + 132), line, 17, Ui.BLUE.darkened(0.3), r.size.x - 20)
	_text(Vector2(r.get_center().x, y + 158), "%d lances · %d linha%s no carretel" % [spot_casts, lines, "" if lines == 1 else "s"], 16, INK.lightened(0.3), r.size.x - 20)
	_text(Vector2(r.get_center().x, r.end.y - 14), "toque para pescar", 15, INK.lightened(0.4), r.size.x - 20)


func _boss_card() -> void:
	var size: = Vector2(480, 360)
	var r: = Rect2(SCENE.get_center() - size * 0.5 + Vector2(0, -20), size)
	var bf: = PD.species(String(spot["boss"]))
	_shade()
	_paper(r)
	var rib: = Rect2(r.position + Vector2(18, 16), Vector2(r.size.x - 36, 44))
	canvas.draw_style_box(sbox_cached(Ui.RED, INK, 12, 3), rib)
	_text(Vector2(rib.get_center().x, rib.position.y + 32), "CHEFE FINAL!" if boss_kind == "final" else "Chefe do meio!", 26, Color.WHITE, rib.size.x, 6)
	var fc: = Vector2(r.get_center().x, r.position.y + 160)
	for i in 12:
		var a: = TAU * i / 12.0 + time * 0.4
		canvas.draw_colored_polygon(PackedVector2Array([fc, fc + Vector2(cos(a - 0.12), sin(a - 0.12)) * 110.0, fc + Vector2(cos(a + 0.12), sin(a + 0.12)) * 110.0]), Color(Ui.RED, 0.15))
	_fish(fc + Vector2(0, sin(time * 3.0) * 5.0), 180.0, bf, 1.0, time * 6.0)
	_text(Vector2(r.get_center().x, r.position.y + 270), String(bf["name"]), 30, INK, r.size.x - 20)
	_text(Vector2(r.get_center().x, r.position.y + 298), String(PD.BOSS_TIP.get(bf["id"], "")), 16, Ui.RED.darkened(0.25), r.size.x - 20)
	var sub: = ("%d chance%s · a barra tem marcos: o que encheu fica" % [chances, "" if chances == 1 else "s"]) if boss_kind == "final" else "Uma chance só: vale prêmio extra"
	_text(Vector2(r.get_center().x, r.position.y + 324), sub, 15, INK.lightened(0.25), r.size.x - 20)


func _card() -> void:
	var f: = fish
	var df: = difficulty(f["rarity"])
	var rc: Color = df["color"]
	var k: float = clampf(pt * 5.0, 0.0, 1.0)
	var size: = Vector2(420, 350) * (0.94 + 0.06 * k)
	var r: = Rect2(SCENE.get_center() - size * 0.5 + Vector2(0, -10), size)
	_shade(k)
	_paper(r)
	var rib: = Rect2(r.position + Vector2(18, 16), Vector2(r.size.x - 36, 40))
	canvas.draw_style_box(sbox_cached(rc, INK, 12, 3), rib)
	_text(Vector2(rib.get_center().x, rib.position.y + 30), ("Pegou no bico! · %s" if pecked else "Pegou! · %s") % df["name"], 24, Color(1, 1, 1), rib.size.x, 6)
	var fc: = r.position + Vector2(r.size.x * 0.5, 140)
	for i in 12:
		var a: = TAU * i / 12.0 + time * 0.4
		canvas.draw_colored_polygon(PackedVector2Array([fc, fc + Vector2(cos(a - 0.12), sin(a - 0.12)) * 92.0, fc + Vector2(cos(a + 0.12), sin(a + 0.12)) * 92.0]), Color(rc, 0.18))
	_fish(fc + Vector2(0, sin(time * 3.0) * 4.0), 150.0 * clampf(float(f["size"]), 0.85, 1.1), f, 1.0, time * 5.0)
	if f["rarity"] != "comum":
		for i in 4:
			_sparkle(fc + Vector2(cos(time + i * 1.6) * 110.0, sin(time * 1.3 + i * 1.6) * 60.0), 9.0)
	_text(Vector2(r.get_center().x, r.position.y + 246), f["name"], 28, INK, r.size.x - 20)
	_text(Vector2(r.get_center().x, r.position.y + 280), kg_text(kg_now), 24, INK.lightened(0.2), r.size.x - 20)
	var v: = PD.catch_value(catches[-1 - extra_n]) if not catches.is_empty() else {"peixe": 0, "moedas": 0}
	var prize: = ("+%d Peixe" % int(v["peixe"])) if int(v["peixe"]) > 0 else ""
	if int(v["moedas"]) > 0:
		prize += ("  " if prize != "" else "") + "+%d moedas" % int(v["moedas"])
	if extra_n > 0:
		prize += "  +%d na rede" % extra_n
	_text(Vector2(r.get_center().x, r.position.y + 318), prize, 22, Ui.GREEN.darkened(0.25), r.size.x - 20)
	if treasure_now > 0:
		_text(Vector2(r.get_center().x, r.position.y + 340), "Baú da Lontra!", 16, Ui.GOLD.darkened(0.3), r.size.x - 20)
	if dex_new or dex_rec:
		var tag: = r.position + Vector2(r.size.x - 70, 78)
		var sr: = Rect2(tag - Vector2(64, 18), Vector2(128, 36))
		canvas.draw_set_transform(tag, -0.2, Vector2.ONE)
		canvas.draw_style_box(sbox_cached(Ui.RED if dex_new else Ui.BLUE, INK, 10, 3), Rect2(-sr.size * 0.5, sr.size))
		_text(Vector2(0, 8), "NOVO!" if dex_new else "Recorde!", 20, Color.WHITE, 120, 4)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _miss_card() -> void:
	var size: = Vector2(400, 200)
	var r: = Rect2(SCENE.get_center() - size * 0.5 + Vector2(0, -30), size)
	_paper(r)
	_text(Vector2(r.get_center().x, r.position.y + 50), msg, 26 if msg.length() < 26 else 18, Ui.BLUE.darkened(0.2) if last == "salvo" else Ui.RED.darkened(0.1), r.size.x - 20)
	_fish_shadow(r.position + Vector2(r.size.x * 0.5 + sin(time * 2.0) * 60.0, 100), 80.0, 1.0 if cos(time * 2.0) > 0 else -1.0, time * 9.0)
	var who: = "Isca nova, fé renovada."
	if last in ["fugiu", "salvo", "chefe_fugiu"]:
		who = "O %s mandou lembranças." % str(fish.get("name", "peixe")).split(" ")[0]
	if last == "chefe_fugiu" and boss_kind == "final" and chances > 0:
		who = "Ainda tem %d chance%s!" % [chances, "" if chances == 1 else "s"]
	_text(Vector2(r.get_center().x, r.position.y + 160), who, 19, INK, r.size.x - 20)


func _end_card() -> void:
	var size: = Vector2(500, 370)
	var r: = Rect2(SCENE.get_center() - size * 0.5 + Vector2(0, -20), size)
	_shade()
	_paper(r)
	_text(Vector2(r.get_center().x, r.position.y + 50), msg, 32, Ui.GREEN.darkened(0.3) if win else Ui.RED.darkened(0.1), r.size.x - 20)
	for i in 3:
		var pop: = clampf(pt * 3.0 - i * 0.5, 0.0, 1.0)
		_star(Vector2(r.get_center().x + (i - 1) * 64, r.position.y + 96 - (8 if i == 1 else 0)), 26.0 * (0.6 + 0.4 * pop), i < stars and pop > 0.5)
	var n: = catches.size()
	_text(Vector2(r.get_center().x, r.position.y + 150), "%d peixe%s · %d ponto%s · %d chefe%s" % [n, "" if n == 1 else "s", spot_i + 1, "" if spot_i == 0 else "s", bosses_won.size(), "" if bosses_won.size() == 1 else "s"] if n > 0 else "Nenhum peixe. Os peixes agradecem.", 18, INK.lightened(0.2), r.size.x - 20)
	var show: = mini(n, 6)
	for i in show:
		var x: = r.get_center().x + (i - (show - 1) * 0.5) * 72.0
		_fish(Vector2(x, r.position.y + 205 + sin(time * 3.0 + i) * 5.0), 52.0, catches[n - show + i]["f"], 1.0, time * 6.0 + i)
	var rw: = PD.rewards_for(catches)
	_chip(Vector2(r.get_center().x - 64, r.position.y + 290), "%d" % rw["peixe"], Ui.RES_COLOR.get("peixe", Color(0.5, 0.75, 0.95)), "peixe")
	_chip(Vector2(r.get_center().x + 64, r.position.y + 290), "%d" % rw["moedas"], Ui.GOLD, "moeda")
	if not new_ids.is_empty():
		_text(Vector2(r.get_center().x, r.end.y - 14), "+%d na Peixedex!" % new_ids.size(), 16, Ui.BLUE.darkened(0.2), r.size.x - 20)


func _dex_card() -> void:
	var ext: = _ext()
	canvas.draw_rect(ext, Color(0, 0, 0, 0.5))
	var r: = DEX_CARD
	_paper(r)
	_text(Vector2(r.get_center().x, r.position.y + 40), "Peixedex", 32, INK, r.size.x)
	var half: = int(ceil(dex_total() * PD.ENGUIA_DEX))
	var have: = PD.dex_count(dex)
	var sub: = "%d de %d espécies · toque para fechar" % [have, dex_total()]
	if have < half:
		sub += " · com %d a Enguia Elétrica aparece" % half
	_text(Vector2(r.get_center().x, r.position.y + 64), sub, 15, INK.lightened(0.3), r.size.x)
	var cw: = (r.size.x - 24) / 8.0
	for w in 8:
		var x0: = r.position.x + 12 + w * cw
		var hr: = Rect2(x0 + 3, r.position.y + 78, cw - 6, 40)
		canvas.draw_style_box(sbox_cached((PD.WATERS[w]["accent"] as Color).darkened(0.15), INK, 10, 2), hr)
		var nm: String = PD.WATERS[w]["name"]
		var parts: = nm.split(" ")
		_text(Vector2(hr.get_center().x, hr.position.y + 17), parts[0], 13, Color.WHITE, hr.size.x, 4)
		_text(Vector2(hr.get_center().x, hr.position.y + 34), " ".join(parts.slice(1)), 11, Color.WHITE, hr.size.x, 3)
		var list: Array = FISH[w]
		for i in list.size():
			var f: Dictionary = list[i]
			var y: = r.position.y + 124 + i * 70
			var got: Dictionary = dex.get(f["id"], {})
			var row: = Rect2(x0 + 3, y, cw - 6, 64)
			var boss: bool = f["rarity"] == "chefe"
			canvas.draw_style_box(sbox_cached(Color(1, 0.9, 0.88) if boss else Color(1, 1, 1, 0.6), Color(0, 0, 0, 0.2), 10, 2), row)
			var fc: = row.position + Vector2(row.size.x * 0.5, 24)
			if got.is_empty():
				_fish(fc, 40.0, {"id": f["id"], "sil": true, "color": Color(0.35, 0.33, 0.38), "color2": Color(0.25, 0.23, 0.28), "size": 1.0}, 1.0, 0.0)
				_text(Vector2(fc.x, row.position.y + 58), "???" if not boss else "Chefe ???", 12, (RARITY[f["rarity"]]["color"] as Color).darkened(0.1), row.size.x)
			else:
				_fish(fc, 40.0, f, 1.0, time * 3.0 + i)
				_text(Vector2(fc.x, row.position.y + 50), String(f["name"]).split(" ")[0], 12, INK, row.size.x)
				_text(Vector2(fc.x, row.position.y + 62), "x%d · %s" % [int(got.get("n", 0)), kg_text(float(got.get("kg", 0.0)))], 10, (RARITY[f["rarity"]]["color"] as Color).darkened(0.25), row.size.x)
