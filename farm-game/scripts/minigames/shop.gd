extends Control

# Vitrine da loja de um minigame (Fase 5).
#
#   var tela: Control = load("res://scripts/minigames/shop.gd").build(st, id, ao_fechar)
#   pai.add_child(tela)
#
# Tela cheia: abas (Heróis, Equipamentos, Para sempre, Consumíveis, Visuais),
# palco grande com o item selecionado desenhado e animado (shop_art.gd), o que
# muda em números, e a grade rolável de itens com miniatura, preço e selo de
# estado. Compra e equipa pelos helpers de state.gd (mg_shop_buy, mg_equip,
# mg_buy_tickets_with_coins); itens "upgrade" gravam o nível em meta.up.
# "Voltar" chama ao_fechar e a própria tela se solta (queue_free).
#
# A lógica (abas, estado de cada item, comprar, equipar, o que muda) fica em
# funções estáticas para os testes de unidade não precisarem montar a tela.

const Ui = preload("res://scripts/game/ui.gd")
const L = preload("res://scripts/lib.gd")
const MGR = preload("res://scripts/minigames/registry.gd")
const Base = preload("res://scripts/minigames/base.gd")
const Scroll = preload("res://scripts/minigames/drag_scroll.gd")
const Art = preload("res://scripts/minigames/shop_art.gd")

const INK: = Color(0.2, 0.1, 0.07)
const PAPER: = Color(1.0, 0.96, 0.84)
const TABS: = ["herois", "equip", "sempre", "consum", "visual"]
const TAB_NAME: = {"herois": "Heróis", "equip": "Equipamentos", "sempre": "Para sempre", "consum": "Consumíveis", "visual": "Visuais"}
const TAB_ONE: = {"herois": "Herói", "equip": "Equipamento", "sempre": "Para sempre", "consum": "Consumível", "visual": "Visual"}
# Itens antigos cujo tipo não diz a aba certa (relíquias são levadas na expedição).
const TAB_OVERRIDE: = {"expedicao": {"cantil": "equip", "lanterna": "equip"}}
const MSG: = {"sem_fichas": "Faltam %s. Ganhe jogando ou troque moedas no botão +.",
	"falta_moedas": "Moedas insuficientes na fazenda.", "ja_tem": "Você já tem esse item.",
	"bloqueado": "Ainda bloqueado.", "maximo": "Já está no nível máximo.", "nada": "Item não encontrado.",
	"sem_espaco": "Os espaços de equipamento estão cheios. Tire um no menu do jogo."}
const NARROW_W: = 900.0
const C_EQUIP: = Color(0.3, 0.72, 0.25)
const C_OWNED: = Color(0.22, 0.56, 0.9)
const C_STOCK: = Color(0.9, 0.6, 0.1)
const C_LEVEL: = Color(0.58, 0.3, 0.78)
const C_LOCK: = Color(0.5, 0.48, 0.5)

var st: RefCounted
var id: = ""
var on_close: Callable
var items: Array = []
var tk: Dictionary = {}
var accent: = Ui.GOLD
var bg_col: = Base.BG_DEFAULT
var tab: = ""
var sel: = ""
var stage_t: = 0.0
var toast_t: = 0.0
var _built: = Vector2.ZERO
var _rebuild_queued: = false
var _status: = {}
var _cards: = {}
var _list_r: = Rect2()

var stage: Control
var name_lbl: Label
var tag_lbl: Label
var desc_lbl: Label
var changes_box: VBoxContainer
var price_pic: Control
var state_lbl: Label
var buy_btn: Button
var equip_btn: Button
var pill_lbl: Label
var toast_box: PanelContainer
var toast_lbl: Label
var coins_layer: Control
var scroll: ScrollContainer
var grid: GridContainer


# ================================================================ lógica (estática)

static func build(state: RefCounted, mg_id: String, close_cb: Callable, only_items: Array = []) -> Control:
	var s: Control = (load("res://scripts/minigames/shop.gd") as GDScript).new()
	s.call("setup", state, mg_id, close_cb, only_items)
	return s


static func tab_of(mg_id: String, it: Dictionary) -> String:
	var t: = String(it.get("tab", ""))
	if t in TABS:
		return t
	var ov: Dictionary = TAB_OVERRIDE.get(mg_id, {})
	if ov.has(String(it.get("id", ""))):
		return ov[String(it["id"])]
	if String(it.get("slot", "")) == "heroi":
		return "herois"
	match String(it.get("kind", "perm")):
		"boost":
			return "consum"
		"skin":
			return "visual"
		"mecanica":
			return "equip"
	return "sempre"


# Abas que têm itens, na ordem fixa.
static func tabs_for(mg_id: String, list: Array) -> Array:
	var have: = {}
	for it: Dictionary in list:
		have[tab_of(mg_id, it)] = true
	var out: Array = []
	for t: String in TABS:
		if have.has(t):
			out.append(t)
	return out


static func items_in(mg_id: String, list: Array, t: String) -> Array:
	var out: Array = []
	for it: Dictionary in list:
		if tab_of(mg_id, it) == t:
			out.append(it)
	return out


static func find_item(list: Array, item_id: String) -> Dictionary:
	for it: Dictionary in list:
		if String(it.get("id", "")) == item_id:
			return it
	return {}


static func slot_of(it: Dictionary) -> String:
	var kind: = String(it.get("kind", "perm"))
	return String(it.get("slot", "skin" if kind == "skin" else ""))


static func level_of(state: RefCounted, mg_id: String, item_id: String) -> int:
	if state.has_method("mg_gear_lv") and not (load("res://scripts/minigames/prog.gd") as GDScript).gear_def(mg_id, item_id).is_empty():
		var gl: int = state.mg_gear_lv(mg_id, item_id)
		if gl > 0:
			return gl
	var up: Variant = state.mg_progress.get(mg_id, {}).get("meta", {}).get("up", {})
	return int(up.get(item_id, 0)) if up is Dictionary else 0


static func max_level(it: Dictionary) -> int:
	var pr: Variant = it.get("prices", [])
	return (pr as Array).size() if pr is Array else 0


static func price_of(state: RefCounted, mg_id: String, it: Dictionary) -> int:
	if String(it.get("kind", "")) in ["upgrade", "gear"]:
		var lv: = level_of(state, mg_id, String(it["id"]))
		var pr: Array = it.get("prices", [])
		return int(pr[lv]) if lv < pr.size() else 0
	return int(it.get("price", 0))


static func owns(state: RefCounted, mg_id: String, item_id: String) -> bool:
	return item_id in state.mg_progress.get(mg_id, {}).get("unlocked", []) or level_of(state, mg_id, item_id) > 0


# Estado do item na loja:
#   kind, tab, owned, equipped, slot, stock, level, max, price, afford,
#   locked, lock_text, action ("buy" | "upgrade" | "owned" | "max")
static func status(state: RefCounted, mg_id: String, it: Dictionary, list: Array = []) -> Dictionary:
	var iid: = String(it.get("id", ""))
	var kind: = String(it.get("kind", "perm"))
	if kind == "gear":
		return _gear_status(state, mg_id, it)
	var p: Dictionary = state.mg_progress.get(mg_id, {})
	var slot: = slot_of(it)
	var s: = {"kind": kind, "tab": tab_of(mg_id, it), "slot": slot, "level": 0, "max": 0,
		"stock": state.mg_inv(mg_id, iid), "owned": false, "equipped": false, "locked": false, "lock_text": ""}
	s["owned"] = iid in p.get("unlocked", [])
	s["equipped"] = slot != "" and s["owned"] and String(p.get("equip", {}).get(slot, "")) == iid
	# trava: precisa de outro item, ou de uma Pimenta já aberta
	var need: = String(it.get("needs", ""))
	if need != "" and not owns(state, mg_id, need):
		s["locked"] = true
		var ni: = find_item(list, need)
		s["lock_text"] = "Precisa de %s" % String(ni.get("name", need))
	var pim: = int(it.get("pimenta", 0))
	if pim > 0 and int(p.get("meta", {}).get("pimenta_max", 0)) < pim:
		s["locked"] = true
		s["lock_text"] = "Vença a Pimenta %d" % pim
	s["price"] = price_of(state, mg_id, it)
	if kind == "upgrade":
		s["level"] = level_of(state, mg_id, iid)
		s["max"] = max_level(it)
		s["owned"] = int(s["level"]) > 0
		s["action"] = "max" if int(s["level"]) >= int(s["max"]) else "upgrade"
	elif kind == "boost":
		s["action"] = "buy"
	else:
		s["action"] = "owned" if s["owned"] else "buy"
	s["afford"] = state.mg_tickets(mg_id) >= int(s["price"])
	return s


# Fase 6: equipamento (nível 1–5, equipa num dos 3 espaços do menu).
static func _gear_status(state: RefCounted, mg_id: String, it: Dictionary) -> Dictionary:
	var gi: Dictionary = state.mg_gear_info(mg_id, String(it["id"]))
	var lv: = int(gi["lv"])
	var price: = int(gi["price"])
	var s: = {"kind": "gear", "tab": "equip", "slot": "gear", "level": lv, "max": int(gi["max"]), "stock": 0,
		"owned": lv > 0, "equipped": bool(gi["equipped"]), "locked": bool(gi["locked"]),
		"lock_text": String((gi["missing"] as Array)[0]) if not (gi["missing"] as Array).is_empty() else "",
		"price": maxi(price, 0), "action": "max" if price < 0 else "upgrade", "rarity": String(gi["rarity"])}
	s["afford"] = state.mg_tickets(mg_id) >= int(s["price"])
	return s


# Compra (ou melhora) um item. Devolve "" ou o código do erro.
static func buy(state: RefCounted, mg_id: String, it: Dictionary, list: Array) -> String:
	if it.is_empty():
		return "nada"
	if String(it.get("kind", "")) == "gear":
		return state.mg_gear_buy(mg_id, String(it["id"]))
	var s: = status(state, mg_id, it, list)
	if s["locked"]:
		return "bloqueado"
	if String(it.get("kind", "")) != "upgrade":
		return state.mg_shop_buy(mg_id, String(it["id"]), list)
	if s["action"] == "max":
		return "maximo"
	var price: = int(s["price"])
	if state.mg_tickets(mg_id) < price:
		return "sem_fichas"
	var p: Dictionary = state.mg_prog(mg_id)
	p["tickets"] = int(p["tickets"]) - price
	var meta: Dictionary = p["meta"]
	var up: Dictionary = meta.get("up", {}) if meta.get("up", {}) is Dictionary else {}
	up[String(it["id"])] = int(s["level"]) + 1
	meta["up"] = up
	state.events.append(["mg_buy", mg_id, String(it["id"])])
	return ""


# Equipa o item, ou tira se ele já está equipado.
static func toggle_equip(state: RefCounted, mg_id: String, it: Dictionary) -> String:
	if String(it.get("kind", "")) == "gear":
		var gid: = String(it["id"])
		return state.mg_gear_equip(mg_id, gid, not gid in state.mg_gear_eq(mg_id))
	var slot: = slot_of(it)
	if slot == "":
		return "nada"
	var on: = String(state.mg_progress.get(mg_id, {}).get("equip", {}).get(slot, "")) == String(it["id"])
	return state.mg_equip(mg_id, slot, "" if on else String(it["id"]))


static func _pct(x: float) -> String:
	return "%d%%" % int(round(x * 100.0))


# "O que muda": linhas [rótulo, antes, depois].
static func changes(state: RefCounted, mg_id: String, it: Dictionary) -> Array:
	var out: Array = []
	var iid: = String(it.get("id", ""))
	var kind: = String(it.get("kind", "perm"))
	var p: Dictionary = state.mg_progress.get(mg_id, {})
	var un: Array = p.get("unlocked", [])
	if kind == "upgrade" or kind == "gear":
		var lv: = level_of(state, mg_id, iid)
		if kind == "gear":
			lv = state.mg_gear_lv(mg_id, iid)
		var mx: = max_level(it)
		var eff: Array = it.get("effects", [])
		out.append(["Nível", "%d/%d" % [lv, mx], ("%d/%d" % [lv + 1, mx]) if lv < mx else "máximo"])
		var now: = String(eff[lv - 1]) if lv > 0 and lv - 1 < eff.size() else "nada ainda"
		var nxt: = String(eff[lv]) if lv < mx and lv < eff.size() else "tudo comprado"
		out.append(["Efeito", now, nxt])
		return out
	var cm: Dictionary = {}
	if MGR.LIST.has(mg_id):
		cm = MGR.script_of(mg_id).get_script_constant_map()
	match mg_id:
		"sobrevivente":
			var heroes: Dictionary = cm.get("HEROES", {})
			var cur_id: = String(p.get("equip", {}).get("heroi", ""))
			if not heroes.has(cur_id):
				cur_id = "espantalho"
			var cur: Dictionary = heroes.get(cur_id, {})
			if heroes.has(iid) and not cur.is_empty():
				var base: Dictionary = cur if cur_id != iid else heroes.get("espantalho", cur)
				var h: Dictionary = heroes[iid]
				var upg: Dictionary = cm.get("UPG", {})
				for row: Array in [["hp", "Vida"], ["speed", "Velocidade"], ["magnet", "Ímã"], ["armor", "Couro"], ["dodge", "Desvia tiros"]]:
					var k: String = row[0]
					var a: = float(base.get(k, 0.0))
					var b: = float(h.get(k, 0.0))
					if is_equal_approx(a, b):
						continue
					if k in ["armor", "dodge"]:
						out.append([row[1], _pct(a), _pct(b)])
					else:
						out.append([row[1], str(int(a)), str(int(b))])
				var sa: = String(base.get("start", ""))
				var sb: = String(h.get("start", ""))
				if sa != sb:
					out.append(["Arma inicial", String(upg.get(sa, {}).get("name", sa)), String(upg.get(sb, {}).get("name", sb))])
			elif not cur.is_empty():
				match iid:
					"perm_vida":
						out.append(["Vida máxima", str(int(cur["hp"])), str(int(cur["hp"]) + 25)])
					"perm_ima":
						out.append(["Ímã", str(int(cur["magnet"])), str(int(cur["magnet"]) + 60)])
					"perm_botas":
						out.append(["Velocidade", str(int(cur["speed"])), str(int(round(float(cur["speed"]) * 1.1)))])
					"perm_arma":
						out.append(["Arma inicial", "nível 1", "nível 2"])
		"pesca":
			match iid:
				"vara_reforcada":
					out.append(["Faixa verde", "100%", _pct(float(cm.get("ROD_K", 1.25)))])
				"boia_sino":
					out.append(["Aviso da mordida", "nenhum", ("%.2f s antes" % float(cm.get("BELL_WARN", 0.55))).replace(".", ",")])
				"minhocao":
					out.append(["Raros e lendários", "normal", "bem mais"])
				"linha_aco":
					out.append(["Peixe que escapa", "gasta o lance", "1º é de graça"])
		"expedicao":
			match iid:
				"mochila", "cinto":
					var n: = 1 + (1 if "mochila" in un else 0) + (1 if "cinto" in un else 0)
					if iid in un:
						n -= 1
					out.append(["Relíquias por expedição", str(n), str(n + 1)])
				"cantil":
					out.append(["Cura no descanso", "x1", "x2"])
				"lanterna":
					out.append(["Óleo no escuro", "100%", "160%"])
					out.append(["Ouro", "100%", "125%"])
				"racao":
					out.append(["Vida da equipe", "100%", "125%"])
				"dado":
					out.append(["Bênçãos do andar", "sorteio único", "sorteia de novo"])
		"combo":
			match iid:
				"bilhete":
					out.append(["Fitas por vitória", "+0", "+1"])
					out.append(["Fitas por baú", "+0", "+2"])
				"mais5":
					out.append(["Jogadas na fase", "normal", "+5"])
				"chuva":
					out.append(["Regadores no começo", "0", "3"])
				"galinha_bomba":
					out.append(["Explosão", "-", "3 x 3"])
	if kind == "boost":
		var have: int = state.mg_inv(mg_id, iid)
		out.append(["No estoque", str(have), str(have + int(it.get("n", 1)))])
	elif kind == "skin" and String(it.get("slot", "")) != "heroi":
		var cur_skin: = String(p.get("equip", {}).get(slot_of(it), ""))
		var cur_name: = "padrão"
		for o: Dictionary in (MGR.shop(mg_id) if MGR.LIST.has(mg_id) else []):
			if String(o.get("id", "")) == cur_skin:
				cur_name = String(o.get("name", cur_skin))
		out.append(["Visual", cur_name, String(it.get("name", iid))])
	return out


# ================================================================ tela

func setup(state: RefCounted, mg_id: String, close_cb: Callable, only_items: Array = []) -> void :
	st = state
	id = mg_id
	on_close = close_cb
	items = only_items.duplicate() if not only_items.is_empty() else MGR.shop(id).duplicate()
	tk = MGR.ticket(id)
	var ws: Array = MGR.worlds(id)
	var w0: Dictionary = ws[0] if not ws.is_empty() else {}
	bg_col = w0.get("bg", Base.BG_DEFAULT)
	accent = w0.get("accent", tk.get("color", Ui.GOLD))
	var tl: = tabs_for(id, items)
	tab = tl[0] if not tl.is_empty() else ""


func _ready() -> void :
	name = "mg_shop_v"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_on_resized)
	_build()


func _on_resized() -> void :
	if (size - _built).length() > 2.0 and not _rebuild_queued:
		_rebuild_queued = true
		_build.call_deferred()


func _process(d: float) -> void :
	# só o palco anima: o resto da tela é redesenhado apenas quando algo muda
	stage_t += d
	if stage and stage.is_visible_in_tree():
		stage.queue_redraw()
	if toast_t > 0.0:
		toast_t -= d
		if toast_t <= 0.0 and toast_box:
			toast_box.visible = false


func _sz() -> Vector2:
	return size if size.x > 10.0 else get_viewport_rect().size


func _build() -> void :
	_rebuild_queued = false
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_cards.clear()
	var sz: = _sz()
	_built = sz
	_refresh_status()
	var bg: = ColorRect.new()
	bg.color = bg_col
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var deco: = Control.new()
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deco.draw.connect(_paint_deco.bind(deco))
	add_child(deco)
	_build_top(sz)
	_build_tabs(sz)
	var body: = Rect2(16, 150, sz.x - 32, sz.y - 150 - 14)
	var wide: = sz.x >= NARROW_W and sz.x >= sz.y * 1.1
	var stage_r: Rect2
	var list_r: Rect2
	if wide:
		var sw: = clampf(body.size.x * 0.42, 360.0, 640.0)
		stage_r = Rect2(body.position, Vector2(sw, body.size.y))
		list_r = Rect2(body.position + Vector2(sw + 16, 0), Vector2(body.size.x - sw - 16, body.size.y))
	else:
		var sh: = clampf(body.size.y * 0.5, 260.0, 520.0)
		stage_r = Rect2(body.position, Vector2(body.size.x, sh))
		list_r = Rect2(body.position + Vector2(0, sh + 12), Vector2(body.size.x, body.size.y - sh - 12))
	_list_r = list_r if wide else Rect2(Vector2.ZERO, sz)
	_build_stage(stage_r, wide)
	_build_list(list_r)
	toast_box = PanelContainer.new()
	toast_box.name = "shop_toast_box"
	toast_box.add_theme_stylebox_override("panel", Base.sbox_cached(Color(0.22, 0.14, 0.1, 0.94), Ui.GOLD, 20, 3))
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.visible = false
	add_child(toast_box)
	toast_lbl = Ui.label("", 21, Color.WHITE, 800)
	toast_lbl.name = "shop_toast"
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_box.add_child(toast_lbl)
	var pick: = sel
	if pick == "" or tab_of(id, find_item(items, pick)) != tab or find_item(items, pick).is_empty():
		var inn: = items_in(id, items, tab)
		pick = String(inn[0]["id"]) if not inn.is_empty() else ""
	_select(pick)
	set_process(true)


# ---------------------------------------------------------------- botões e estilos

static func _btn(text: String, col: Color, fs: = 22) -> Button:
	var b: = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", L.font(800))
	b.add_theme_font_size_override("font_size", fs)
	for k: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.6))
	b.add_theme_color_override("font_outline_color", col.darkened(0.6))
	b.add_theme_constant_override("outline_size", 6)
	_btn_color(b, col)
	return b


static func _btn_color(b: Button, col: Color) -> void :
	b.add_theme_color_override("font_outline_color", col.darkened(0.6))
	b.add_theme_stylebox_override("normal", Base.sbox_cached(col, col.darkened(0.45), 14, 3))
	b.add_theme_stylebox_override("hover", Base.sbox_cached(col.lightened(0.08), col.darkened(0.45), 14, 3))
	b.add_theme_stylebox_override("pressed", Base.sbox_cached(col.darkened(0.15), col.darkened(0.45), 14, 3))
	b.add_theme_stylebox_override("disabled", Base.sbox_cached(Color(0.6, 0.6, 0.62), Color(0.35, 0.35, 0.4), 14, 3))


func _outlined(text: String, fs: int) -> Label:
	var t: = Ui.label(text, fs, Color.WHITE, 800)
	t.add_theme_color_override("font_outline_color", INK)
	t.add_theme_constant_override("outline_size", 10)
	return t


# ---------------------------------------------------------------- topo

func _build_top(sz: Vector2) -> void :
	var h: = HBoxContainer.new()
	h.name = "shop_top"
	h.add_theme_constant_override("separation", 12)
	h.position = Vector2(16, 18)
	h.size = Vector2(sz.x - 32, 62)
	add_child(h)
	var b: = _btn("Voltar", Ui.RED, 22)
	b.name = "shop_back"
	b.custom_minimum_size = Vector2(122, 60)
	b.pressed.connect(close)
	h.add_child(b)
	var t: = _outlined("Loja · " + String(MGR.info(id).get("name", id)) if MGR.LIST.has(id) else "Loja", 32 if sz.x >= NARROW_W else 26)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(t)
	var pill: = PanelContainer.new()
	pill.name = "shop_tickets"
	pill.add_theme_stylebox_override("panel", Base.sbox_cached(PAPER, INK, 20, 3))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(pill)
	var ph: = HBoxContainer.new()
	ph.add_theme_constant_override("separation", 8)
	pill.add_child(ph)
	var ic: = Control.new()
	ic.custom_minimum_size = Vector2(34, 34)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tcol: Color = tk.get("color", Ui.GOLD)
	ic.draw.connect(func() -> void: Art.ticket(ic, Vector2(17, 17), 15.0, tcol))
	ph.add_child(ic)
	pill_lbl = Ui.label("%d" % st.mg_tickets(id), 26, INK, 800)
	pill_lbl.name = "shop_tickets_n"
	ph.add_child(pill_lbl)
	if sz.x >= NARROW_W:
		var nm: = Ui.label(String(tk.get("plural", "Fichas")), 15, INK.lightened(0.25), 800)
		nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ph.add_child(nm)
	var more: = _btn("+", Ui.GOLD.darkened(0.12), 30)
	more.name = "shop_more"
	more.tooltip_text = "Trocar moedas por " + String(tk.get("plural", "fichas")).to_lower()
	more.custom_minimum_size = Vector2(64, 60)
	more.pressed.connect(open_coins)
	h.add_child(more)


func _build_tabs(sz: Vector2) -> void :
	var h: = HBoxContainer.new()
	h.name = "shop_tabs"
	h.add_theme_constant_override("separation", 10)
	h.position = Vector2(16, 90)
	h.size = Vector2(sz.x - 32, 50)
	add_child(h)
	var tl: = tabs_for(id, items)
	var fs: = 20 if sz.x >= 1100 else 17
	for t: String in tl:
		var on: = t == tab
		var n: = items_in(id, items, t).size()
		var b: = _btn("%s  %d" % [TAB_NAME[t], n], accent.darkened(0.25) if on else Color(0.42, 0.36, 0.4), fs)
		b.name = "shop_tab_" + t
		b.custom_minimum_size = Vector2(0, 50)
		if on:
			b.add_theme_stylebox_override("normal", Base.sbox_cached(accent.darkened(0.15), INK, 14, 4))
		var tt: = t
		b.pressed.connect(func() -> void: set_tab(tt))
		h.add_child(b)
	if tl.is_empty():
		var e: = _outlined("Esta loja ainda não tem itens. Guarde suas %s: novidades em breve!" % String(tk.get("plural", "fichas")).to_lower(), 18)
		h.add_child(e)


func set_tab(t: String) -> void :
	if t == tab:
		return
	tab = t
	var inn: = items_in(id, items, tab)
	sel = String(inn[0]["id"]) if not inn.is_empty() else ""
	_build()


# ---------------------------------------------------------------- palco

func _build_stage(r: Rect2, wide: bool) -> void :
	var panel: = PanelContainer.new()
	panel.name = "shop_stage_box"
	panel.add_theme_stylebox_override("panel", Base.sbox_cached(PAPER, INK, 26, 4))
	panel.position = r.position
	panel.size = r.size
	panel.custom_minimum_size = r.size
	add_child(panel)
	var box: BoxContainer = VBoxContainer.new() if wide else HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	stage = Control.new()
	stage.name = "shop_stage"
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.custom_minimum_size = Vector2(160, 150)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	stage.draw.connect(_paint_stage)
	box.add_child(stage)
	var info: = VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not wide:
		info.size_flags_stretch_ratio = 1.3
		info.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(info)
	name_lbl = Ui.label("", 28, INK, 800)
	name_lbl.name = "shop_sel_name"
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(name_lbl)
	tag_lbl = Ui.label("", 16, accent.darkened(0.45), 800)
	tag_lbl.name = "shop_sel_tag"
	info.add_child(tag_lbl)
	desc_lbl = Ui.label("", 17, INK.lightened(0.2), 600)
	desc_lbl.name = "shop_sel_desc"
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.custom_minimum_size = Vector2(200, 0)
	info.add_child(desc_lbl)
	changes_box = VBoxContainer.new()
	changes_box.name = "shop_changes"
	changes_box.add_theme_constant_override("separation", 2)
	info.add_child(changes_box)
	var act: = HBoxContainer.new()
	act.name = "shop_actions"
	act.add_theme_constant_override("separation", 10)
	info.add_child(act)
	price_pic = Control.new()
	price_pic.name = "shop_price"
	price_pic.custom_minimum_size = Vector2(110, 56)
	price_pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_pic.draw.connect(_paint_price)
	act.add_child(price_pic)
	state_lbl = Ui.label("", 20, C_EQUIP.darkened(0.3), 800)
	state_lbl.name = "shop_sel_state"
	state_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	act.add_child(state_lbl)
	buy_btn = _btn("Comprar", Ui.GREEN, 22)
	buy_btn.name = "shop_buy"
	buy_btn.custom_minimum_size = Vector2(150, 58)
	buy_btn.pressed.connect(func() -> void: do_buy(sel))
	act.add_child(buy_btn)
	equip_btn = _btn("Equipar", C_OWNED, 22)
	equip_btn.name = "shop_equip"
	equip_btn.custom_minimum_size = Vector2(130, 58)
	equip_btn.pressed.connect(func() -> void: do_equip(sel))
	act.add_child(equip_btn)


func _paint_stage() -> void :
	var sz: = stage.size
	var c: = sz * 0.5
	# fundo do palco: holofote e chão
	stage.draw_circle(c + Vector2(0, -4), minf(sz.x, sz.y) * 0.5, Color(accent, 0.16))
	stage.draw_circle(c + Vector2(0, -4), minf(sz.x, sz.y) * 0.36, Color(1, 1, 1, 0.35))
	# tablado de madeira embaixo do item
	var m: = minf(sz.x, sz.y)
	var fy: = c.y + m * 0.4
	var pts: = PackedVector2Array()
	for k in 32:
		var a: = TAU * k / 32.0
		pts.append(Vector2(c.x + cos(a) * m * 0.46, fy + sin(a) * m * 0.075))
	var side: = pts.duplicate()
	for k in side.size():
		side[k] += Vector2(0, 8)
	stage.draw_colored_polygon(side, Ui.WOOD.darkened(0.35))
	stage.draw_colored_polygon(pts, Ui.WOOD.lightened(0.15))
	pts.append(pts[0])
	stage.draw_polyline(pts, INK, 3.0, true)
	var it: = find_item(items, sel)
	if it.is_empty():
		Art.draw_item(stage, id, "", Rect2(Vector2.ZERO, sz).grow(-10), stage_t, "mecanica")
		return
	var s: Dictionary = _status.get(sel, {})
	var art_r: = Rect2(Vector2.ZERO, sz).grow(-8)
	Art.draw_item(stage, id, String(it.get("art", it["id"])), art_r, stage_t, _art_kind(it))
	if s.get("locked", false):
		stage.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.2, 0.18, 0.2, 0.45))
		Art.lock(stage, c, minf(sz.x, sz.y) * 0.14)
	var seal: = _seal(s)
	if String(seal[0]) != "":
		_draw_pill(stage, Vector2(12, 12), String(seal[0]), seal[1], 20)


static func _art_kind(it: Dictionary) -> String:
	if String(it.get("kind", "")) == "gear":
		return "gear"
	return "heroi" if String(it.get("slot", "")) == "heroi" else String(it.get("kind", "perm"))


# Selo principal do item: [texto, cor].
func _seal(s: Dictionary) -> Array:
	if s.is_empty():
		return ["", Color.WHITE]
	if s.get("locked", false):
		return ["Bloqueado", C_LOCK]
	if s["kind"] == "gear" and s["equipped"]:
		return ["Equipado · Nv %d/%d" % [s["level"], s["max"]], C_EQUIP]
	if s["kind"] == "upgrade" or s["kind"] == "gear":
		if s["action"] == "max":
			return ["Nível %d/%d · máximo" % [s["level"], s["max"]], C_LEVEL]
		return ["Nível %d/%d" % [s["level"], s["max"]], C_LEVEL]
	if s["equipped"]:
		return ["Equipado", C_EQUIP]
	if s["owned"]:
		return ["Comprado", C_OWNED]
	if s["kind"] == "boost" and int(s["stock"]) > 0:
		return ["Estoque x%d" % int(s["stock"]), C_STOCK]
	return ["", Color.WHITE]


func _draw_pill(ci: CanvasItem, at: Vector2, text: String, col: Color, fs: int, right: = false) -> float:
	var f: = L.font(800)
	var w: = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 20.0
	var p: = at - Vector2(w, 0) if right else at
	var r: = Rect2(p, Vector2(w, fs + 12))
	ci.draw_style_box(Base.flat_cached(INK, 12), r.grow(2.5))
	ci.draw_style_box(Base.flat_cached(col, 11), r)
	ci.draw_string(f, p + Vector2(10, fs + 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	return w


func _paint_price() -> void :
	var it: = find_item(items, sel)
	var s: Dictionary = _status.get(sel, {})
	if it.is_empty() or s.is_empty() or s["action"] in ["owned", "max"]:
		return
	var f: = L.font(800)
	var h: = price_pic.size.y
	var tcol: Color = tk.get("color", Ui.GOLD)
	Art.ticket(price_pic, Vector2(20, h * 0.5), 16.0, tcol)
	var col: = INK if s["afford"] else Ui.RED
	price_pic.draw_string(f, Vector2(44, h * 0.5 + 10), str(int(s["price"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, col)
	var w: = f.get_string_size(str(int(s["price"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var have: = "você tem %d" % st.mg_tickets(id)
	if price_pic.size.x > 44 + w + 90:
		price_pic.draw_string(f, Vector2(50 + w, h * 0.5 + 8), have, HORIZONTAL_ALIGNMENT_LEFT, price_pic.size.x - 54 - w, 14, INK.lightened(0.35))


# ---------------------------------------------------------------- lista

func _build_list(r: Rect2) -> void :
	scroll = Scroll.new()
	scroll.name = "shop_scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.position = r.position
	scroll.size = r.size
	add_child(scroll)
	grid = GridContainer.new()
	grid.name = "shop_grid"
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sep: = 12
	grid.add_theme_constant_override("h_separation", sep)
	grid.add_theme_constant_override("v_separation", sep)
	var cols: = clampi(int((r.size.x + sep) / (200.0 + sep)), 1, 6)
	grid.columns = cols
	var cw: = floorf((r.size.x - sep * (cols - 1) - 6) / cols)
	var ch: = clampf(cw * 0.86, 160.0, 210.0)
	scroll.add_child(grid)
	for it: Dictionary in items_in(id, items, tab):
		var b: = Button.new()
		var iid: = String(it["id"])
		b.name = "shop_item_" + iid
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(cw, ch)
		b.tooltip_text = String(it.get("name", iid))
		var pic: = Control.new()
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pic.draw.connect(_paint_card.bind(pic, iid))
		b.add_child(pic)
		grid.add_child(b)
		(scroll as Scroll).tap(b, func() -> void: _select(iid))
		_cards[iid] = b
		_style_card(iid)


func _style_card(iid: String) -> void :
	var b: Button = _cards.get(iid)
	if b == null:
		return
	var on: = iid == sel
	var bgc: = PAPER.lerp(accent, 0.28) if on else PAPER
	var brd: = accent.darkened(0.45) if on else INK
	var bw: = 5 if on else 3
	for k: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, Base.sbox_cached(bgc.darkened(0.06) if k == "pressed" else bgc, brd, 20, bw))


func _paint_card(pic: Control, iid: String) -> void :
	var it: = find_item(items, iid)
	var s: Dictionary = _status.get(iid, {})
	if it.is_empty() or s.is_empty():
		return
	var sz: = pic.size
	var f: = L.font(800)
	var art_r: = Rect2(10, 8, sz.x - 20, sz.y - 70)
	Art.draw_item(pic, id, String(it.get("art", iid)), art_r, 0.0, _art_kind(it))
	if s["locked"]:
		pic.draw_rect(Rect2(6, 6, sz.x - 12, sz.y - 64), Color(0.3, 0.28, 0.3, 0.45))
		Art.lock(pic, art_r.get_center(), 18.0)
	# nome
	var nm: = String(it.get("name", iid))
	var fs: = 19
	while fs > 13 and f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > sz.x - 16:
		fs -= 1
	var w: = f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	pic.draw_string(f, Vector2(maxf(8.0, (sz.x - w) * 0.5), sz.y - 44), nm, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 16, fs, INK)
	# selo de canto (estoque / nível)
	if s["kind"] == "upgrade" or s["kind"] == "gear":
		_draw_pill(pic, Vector2(sz.x - 8, 8), "Nv %d/%d" % [s["level"], s["max"]], C_LEVEL, 15, true)
	if s["kind"] == "gear":
		var rc: Color = (load("res://scripts/minigames/prog.gd") as GDScript).RARITY_COLOR.get(String(s.get("rarity", "comum")), C_OWNED)
		pic.draw_circle(Vector2(18, 18), 9.0, INK)
		pic.draw_circle(Vector2(18, 18), 6.5, rc)
	elif s["kind"] == "boost" and int(s["stock"]) > 0:
		_draw_pill(pic, Vector2(sz.x - 8, 8), "x%d" % int(s["stock"]), C_STOCK, 16, true)
	# rodapé: preço ou estado
	var y: = sz.y - 36.0
	if s["locked"]:
		var lt: = String(s["lock_text"]) if String(s["lock_text"]) != "" else "Bloqueado"
		_center_pill(pic, y, lt, C_LOCK, 14)
	elif s["equipped"]:
		_center_pill(pic, y, "Equipado", C_EQUIP, 16)
	elif s["action"] == "owned":
		_center_pill(pic, y, "Comprado", C_OWNED, 16)
	elif s["action"] == "max":
		_center_pill(pic, y, "Máximo", C_LEVEL, 16)
	else:
		var txt: = str(int(s["price"]))
		var tw: = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var x0: = (sz.x - (tw + 34)) * 0.5
		var tcol: Color = tk.get("color", Ui.GOLD)
		Art.ticket(pic, Vector2(x0 + 12, y + 14), 12.0, tcol)
		pic.draw_string(f, Vector2(x0 + 32, y + 23), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK if s["afford"] else Ui.RED)


func _center_pill(ci: CanvasItem, y: float, text: String, col: Color, fs: int) -> void :
	var f: = L.font(800)
	var w: = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 20.0
	_draw_pill(ci, Vector2(((ci as Control).size.x - w) * 0.5, y), text, col, fs)


# ---------------------------------------------------------------- seleção e ações

func _refresh_status() -> void :
	_status.clear()
	for it: Dictionary in items:
		_status[String(it["id"])] = status(st, id, it, items)


func _select(iid: String) -> void :
	var old: = sel
	sel = iid
	_style_card(old)
	_style_card(iid)
	_fill_info()


func _fill_info() -> void :
	if name_lbl == null:
		return
	var it: = find_item(items, sel)
	for c: Node in changes_box.get_children():
		changes_box.remove_child(c)
		c.queue_free()
	if it.is_empty():
		name_lbl.text = "Nada por aqui ainda"
		tag_lbl.text = ""
		desc_lbl.text = "Guarde suas %s: novidades em breve!" % String(tk.get("plural", "fichas")).to_lower()
		buy_btn.visible = false
		equip_btn.visible = false
		state_lbl.text = ""
		price_pic.queue_redraw()
		return
	var s: Dictionary = _status.get(sel, {})
	name_lbl.text = String(it.get("name", sel))
	var tag: = String(TAB_ONE.get(s["tab"], ""))
	if s["kind"] == "boost":
		tag += " · vale para %d partida%s" % [int(it.get("n", 1)), "s" if int(it.get("n", 1)) > 1 else ""] if int(it.get("n", 1)) > 1 else " · uma partida"
	desc_lbl.text = String(it.get("desc", ""))
	tag_lbl.text = tag
	var rows: = changes(st, id, it)
	if not rows.is_empty():
		var hd: = Ui.label("O que muda", 15, accent.darkened(0.5), 800)
		changes_box.add_child(hd)
	for row: Array in rows.slice(0, 4):
		changes_box.add_child(_change_row(String(row[0]), String(row[1]), String(row[2])))
	# botões
	var act: String = s["action"]
	buy_btn.visible = act in ["buy", "upgrade", "max"] and not (act == "max")
	buy_btn.disabled = s["locked"]
	if s["kind"] == "boost":
		buy_btn.text = "Comprar +%d" % int(it.get("n", 1))
	elif s["kind"] == "upgrade" or s["kind"] == "gear":
		buy_btn.text = "Melhorar" if int(s["level"]) > 0 else "Comprar"
	else:
		buy_btn.text = "Comprar"
	_btn_color(buy_btn, Ui.GREEN if s["afford"] else Color(0.55, 0.5, 0.45))
	var can_equip: bool = s["owned"] and String(s["slot"]) != "" and s["kind"] != "upgrade"
	if s["kind"] == "gear":
		tag_lbl.text = "Equipamento %s · sobe até o nível %d" % [String((load("res://scripts/minigames/prog.gd") as GDScript).RARITY_NAME.get(String(s.get("rarity", "comum")), "")).to_lower(), int(s["max"])]
	equip_btn.visible = can_equip
	equip_btn.text = "Tirar" if s["equipped"] else "Equipar"
	_btn_color(equip_btn, Color(0.55, 0.5, 0.45) if s["equipped"] else C_OWNED)
	if s["locked"]:
		state_lbl.text = String(s["lock_text"]) if String(s["lock_text"]) != "" else "Bloqueado"
		state_lbl.add_theme_color_override("font_color", C_LOCK.darkened(0.3))
	elif act == "max":
		state_lbl.text = "Nível máximo!"
		state_lbl.add_theme_color_override("font_color", C_LEVEL.darkened(0.2))
	elif act == "owned" and not can_equip:
		state_lbl.text = "Já é seu!"
		state_lbl.add_theme_color_override("font_color", C_EQUIP.darkened(0.3))
	else:
		state_lbl.text = ""
	state_lbl.visible = state_lbl.text != ""
	price_pic.queue_redraw()


func _change_row(lbl: String, a: String, b: String) -> Control:
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var l: = Ui.label(lbl, 16, INK, 700)
	l.custom_minimum_size = Vector2(120, 0)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(_chip(a, Color(0.62, 0.58, 0.56)))
	h.add_child(Ui.label("→", 18, INK, 800))
	h.add_child(_chip(b, C_EQUIP.darkened(0.1)))
	return h


func _chip(text: String, col: Color) -> Control:
	var p: = PanelContainer.new()
	var sb: = Base.flat_cached(col, 9)
	p.add_theme_stylebox_override("panel", sb)
	var l: = Ui.label(" %s " % text, 15, Color.WHITE, 800)
	p.add_child(l)
	return p


func do_buy(iid: String) -> void :
	var it: = find_item(items, iid)
	var err: = buy(st, id, it, items)
	if err != "":
		if err == "sem_fichas":
			var falta: int = int(_status.get(iid, {}).get("price", 0)) - st.mg_tickets(id)
			toast(MSG["sem_fichas"] % ("%d %s" % [falta, String(tk.get("plural" if falta != 1 else "name", "fichas")).to_lower()]))
		else:
			toast(MSG.get(err, err))
		return
	var s: = status(st, id, it, items)
	if s["kind"] == "upgrade" or s["kind"] == "gear":
		toast("%s agora no nível %d!" % [String(it.get("name", iid)), int(s["level"])])
	elif s["kind"] == "boost":
		toast("Comprado! Estoque: %d" % int(s["stock"]))
	elif s["equipped"]:
		toast("Comprado e equipado!")
	else:
		toast("Comprado! Agora é seu.")
	_changed()


func do_equip(iid: String) -> void :
	var it: = find_item(items, iid)
	var err: = toggle_equip(st, id, it)
	if err != "":
		toast(MSG.get(err, err))
		return
	toast("Equipado!" if bool(status(st, id, it, items)["equipped"]) else "Guardado.")
	_changed()


func _changed() -> void :
	_refresh_status()
	if pill_lbl:
		pill_lbl.text = "%d" % st.mg_tickets(id)
	for k: String in _cards:
		var b: Button = _cards[k]
		if b.get_child_count() > 0:
			(b.get_child(0) as Control).queue_redraw()
	_fill_info()
	_save()


# Salva pelo dono da tela (game.gd / park.gd têm save_now), se houver.
func _save() -> void :
	var n: = get_parent()
	while n != null:
		if n.has_method("save_now"):
			n.call("save_now")
			return
		n = n.get_parent()


func toast(t: String) -> void :
	if toast_box == null:
		return
	toast_lbl.text = t
	toast_box.visible = true
	toast_box.reset_size()
	var sz: = _sz()
	# em cima da lista (no largo) para não cobrir os botões do palco
	var area: = _list_r if _list_r.size.x > 0.0 else Rect2(Vector2.ZERO, sz)
	toast_box.position = Vector2(area.get_center().x - toast_box.size.x * 0.5, area.end.y - toast_box.size.y - 26)
	toast_box.position.x = clampf(toast_box.position.x, 8.0, sz.x - toast_box.size.x - 8.0)
	move_child(toast_box, -1)
	toast_t = 2.6


func close() -> void :
	if on_close.is_valid():
		on_close.call()
	if is_instance_valid(self) and not is_queued_for_deletion():
		queue_free()


# ---------------------------------------------------------------- trocar moedas por fichas

func open_coins() -> void :
	if coins_layer and is_instance_valid(coins_layer):
		coins_layer.queue_free()
	coins_layer = Control.new()
	coins_layer.name = "shop_coins_layer"
	coins_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	coins_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(coins_layer)
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			close_coins())
	coins_layer.add_child(dim)
	var card: = PanelContainer.new()
	card.name = "shop_coins_card"
	card.add_theme_stylebox_override("panel", Base.sbox_cached(PAPER, INK, 26, 4))
	coins_layer.add_child(card)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var plural: = String(tk.get("plural", "Fichas"))
	v.add_child(Ui.label("Trocar moedas por %s" % plural.to_lower(), 24, INK, 800))
	var coins: = int(st.res.get("moedas", 0))
	var cl: = Ui.label("Você tem %d moedas" % coins, 17, INK.lightened(0.25), 700)
	cl.name = "shop_coins"
	v.add_child(cl)
	for pk: Dictionary in st.MG_COIN_PACKS:
		var n: = int(pk["n"])
		var b: = _btn("+%d %s  ·  %d moedas" % [n, String(tk["name"] if n == 1 else tk["plural"]).to_lower(), int(pk["price"])], Ui.GOLD.darkened(0.15), 19)
		b.name = "shop_coin_" + String(pk["id"])
		b.custom_minimum_size = Vector2(380, 54)
		b.disabled = coins < int(pk["price"])
		var pid: String = pk["id"]
		b.pressed.connect(func() -> void: coin_buy(pid))
		v.add_child(b)
	v.add_child(Ui.label("Pacotes de %s" % plural.to_lower(), 18, INK, 800))
	for pk: Dictionary in st.MG_IAP_PACKS:
		var b2: = _btn("%s: %d  ·  %s" % [pk["name"], pk["n"], pk["price"]], Ui.BLUE, 17)
		b2.name = "shop_iap_" + String(pk["id"])
		b2.custom_minimum_size = Vector2(380, 48)
		b2.pressed.connect(func() -> void: toast("Em breve! Os pacotes ainda não estão à venda."))
		v.add_child(b2)
	var x: = _btn("Fechar", Ui.RED, 20)
	x.name = "shop_coins_close"
	x.custom_minimum_size = Vector2(0, 52)
	x.pressed.connect(close_coins)
	v.add_child(x)
	card.reset_size()
	var sz: = _sz()
	card.position = (sz - card.get_combined_minimum_size()) * 0.5
	move_child(toast_box, -1)


func close_coins() -> void :
	if coins_layer and is_instance_valid(coins_layer):
		remove_child(coins_layer)
		coins_layer.queue_free()
	coins_layer = null


func coin_buy(pid: String) -> void :
	var err: String = st.mg_buy_tickets_with_coins(id, pid)
	if err != "":
		toast(MSG.get(err, err))
		return
	open_coins()
	toast("Trocado! Agora você tem %d %s." % [st.mg_tickets(id), String(tk.get("plural", "fichas")).to_lower()])
	_changed()


# ---------------------------------------------------------------- enfeite (desenhado uma vez)

func _paint_deco(deco: Control) -> void :
	var sz: = deco.size
	var r: = RandomNumberGenerator.new()
	r.seed = hash(id)
	for i in 22:
		var p: = Vector2(r.randf() * sz.x, r.randf() * sz.y)
		deco.draw_circle(p, r.randf_range(30, 120), bg_col.lightened(0.05 + r.randf() * 0.05))
	var cols: = [Ui.RED, Ui.GOLD, Ui.BLUE, Ui.GREEN, accent]
	var n: = int(sz.x / 46.0) + 1
	deco.draw_polyline(PackedVector2Array([Vector2(0, 2), Vector2(sz.x * 0.5, 12), Vector2(sz.x, 2)]), INK.lightened(0.1), 3.0)
	for i in n:
		var x: = i * 46.0 + 8.0
		var yy: = 2.0 + 10.0 * (1.0 - absf(x / maxf(1.0, sz.x) * 2.0 - 1.0))
		var c: Color = cols[i % cols.size()]
		var tri: = PackedVector2Array([Vector2(x, yy), Vector2(x + 30, yy), Vector2(x + 15, yy + 14)])
		deco.draw_colored_polygon(tri, c)
