extends CanvasLayer



signal picked(kind: String)
signal action(name: String)

const D = preload("res://scripts/game/data.gd")
const L = preload("res://scripts/lib.gd")

const INK: = Color(0.2, 0.1, 0.07)
const PAPER: = Color(1.0, 0.96, 0.84)
const GREEN: = Color(0.3, 0.72, 0.25)
const RED: = Color(0.86, 0.26, 0.2)
const BLUE: = Color(0.22, 0.56, 0.9)
const WOOD: = Color(0.72, 0.5, 0.28)
const GOLD: = Color(0.98, 0.74, 0.12)
static var RES_COLOR: = {"moedas": Color(1.0, 0.8, 0.15), "graos": Color(0.95, 0.75, 0.3), "madeira": Color(0.62, 0.4, 0.22), "pedra": Color(0.62, 0.62, 0.68), 
	"milho": Color(1.0, 0.88, 0.25), "repolho": Color(0.5, 0.8, 0.35), "ovos": Color(1.0, 0.97, 0.9), "leite": Color(0.85, 0.92, 1.0), 
	"girassol": Color(1.0, 0.7, 0.05), "abobora": Color(1.0, 0.52, 0.1), "farinha": Color(0.97, 0.94, 0.86), "racao": Color(0.75, 0.56, 0.3), 
	"pao": Color(0.86, 0.6, 0.3), "oleo": Color(0.98, 0.84, 0.25), "torta": Color(0.95, 0.5, 0.2), 
	"alface": Color(0.65, 0.9, 0.4), "feijao": Color(0.5, 0.22, 0.45), "maca": Color(0.95, 0.15, 0.15), 
	"la": Color(0.97, 0.96, 0.92), "trufa": Color(0.36, 0.25, 0.2), "pelo": Color(0.96, 0.84, 0.82), 
	"tomate": Color(0.95, 0.2, 0.15), "batata": Color(0.85, 0.7, 0.45), "cana": Color(0.75, 0.9, 0.45), "mandioca": Color(0.6, 0.42, 0.28), 
	"cebola": Color(0.8, 0.5, 0.75), "morango": Color(1.0, 0.25, 0.4), "laranja": Color(1.0, 0.6, 0.1), "uva": Color(0.5, 0.25, 0.7), 
	"pimenta": Color(0.95, 0.12, 0.1), "plumas": Color(0.75, 0.45, 0.2), "molho": Color(0.9, 0.2, 0.12), "pure": Color(0.95, 0.85, 0.55), 
	"tapioca": Color(0.98, 0.96, 0.9), "suco": Color(1.0, 0.62, 0.1), "geleia": Color(0.85, 0.15, 0.4), "queijo": Color(1.0, 0.82, 0.25), 
	"manteiga": Color(1.0, 0.92, 0.55), "peixe": Color(0.5, 0.75, 0.95)}


static func _static_init() -> void :

	for k: String in D.RES_COLOR:
		RES_COLOR[k] = D.RES_COLOR[k]

var st: RefCounted
var icons: = {}
var root: Control
var shop: PanelContainer
var shop_cards: HBoxContainer
var shop_tab: = "build"
var tab_btns: = {}
var shop_btn: Button
var place_bar: HBoxContainer
var place_hint: Label
var ctx_bar: PanelContainer
var ctx_title: Label
var ctx_info: Label
var ctx_btns: HBoxContainer
var toast_lbl: Label
var toast_tw: Tween
var hud: HBoxContainer
var pills: = {}
var seen: = {}
var tut: PanelContainer
var tut_text: Label
var tut_pic: TextureRect
var tut_btn: Button
var dlg: PanelContainer
var dlg_box: VBoxContainer
var decrees_btn: Button
var decrees: PanelContainer
var decrees_box: VBoxContainer
var decrees_sig: = ""
var seeds: PanelContainer
var seed_cards: HBoxContainer
var seeds_title: Label
var craft: PanelContainer
var craft_box: VBoxContainer
var craft_sig: = ""
var craft_id: = 0
var market: PanelContainer
var market_box: VBoxContainer
var market_sig: = ""
var pointer: Node2D
var pointer_tw: Tween
var pointer_on: = false
var view_btn: Button
var perf_btn: Button
var builders_lbl: Label
var level_lbl: Label



static func sbox(bg: Color, border: Color, radius: = 16, bw: = 3) -> StyleBoxFlat:
	var s: = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.border_width_bottom = bw + 3
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 10
	s.anti_aliasing = true
	return s


static func label(text: String, size: = 20, color: = INK, weight: = 700) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_override("font", L.font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, color: Color, size: = 24) -> Button:
	var b: = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", L.font(800))
	b.add_theme_font_size_override("font_size", size)
	for st_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st_name, Color(1, 1, 1))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.6))
	b.add_theme_color_override("font_outline_color", color.darkened(0.6))
	b.add_theme_constant_override("outline_size", 6)
	b.add_theme_stylebox_override("normal", sbox(color, color.darkened(0.45), 14))
	b.add_theme_stylebox_override("hover", sbox(color.lightened(0.08), color.darkened(0.45), 14))
	var p: = sbox(color.darkened(0.15), color.darkened(0.45), 14)
	p.border_width_bottom = 3
	p.content_margin_top = 11
	p.content_margin_bottom = 7
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("disabled", sbox(Color(0.6, 0.6, 0.62), Color(0.35, 0.35, 0.4), 14))
	b.custom_minimum_size = Vector2(118, 54)
	return b



func cost_row(cost: Dictionary, size: = 17) -> HBoxContainer:
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if cost.is_empty():
		h.add_child(label("Grátis", size, GREEN.darkened(0.3), 800))
	for k: String in cost:
		h.add_child(res_dot(k, size))
		var lacking: bool = st.res[k] < cost[k]
		h.add_child(label(str(cost[k]), size, RED if lacking else INK, 800))
	return h



func res_dot(name: String, size: = 18) -> Panel:
	var p: = Panel.new()
	p.set_meta("res", name)
	p.add_to_group("res_icons")
	p.ready.connect( func(): _fill_icon(p))
	size = int(size * 1.55)
	p.custom_minimum_size = Vector2(size, size)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var s: = StyleBoxFlat.new()
	s.bg_color = RES_COLOR[name]
	s.border_color = RES_COLOR[name].darkened(0.5)
	s.set_border_width_all(2)
	s.set_corner_radius_all(4 if name in ["madeira", "pedra"] else int(size / 2.0))
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.tooltip_text = D.RES_NAME[name]
	return p



func setup(state: RefCounted) -> void :
	st = state
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_hud()
	_build_shop()
	_build_bars()
	_build_seeds()
	_build_decrees()
	_build_market()
	_build_craft()
	_build_dialog()
	_build_tutorial()
	_build_view_btn()
	_build_map()
	_build_festival()
	_build_map_panel()
	_build_hub()
	_build_toast()
	_build_pointer()
	_apply_safe_area()


func _build_hud() -> void :
	hud = HBoxContainer.new()
	hud.name = "hud"
	hud.add_theme_constant_override("separation", 8)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	hud.anchor_left = 0.0;hud.anchor_right = 1.0
	hud.offset_left = 16;hud.offset_right = -16;hud.offset_top = 12;hud.offset_bottom = 60
	var lv: = _pill(GOLD.lightened(0.5))
	level_lbl = label("Palácio 1", 20, INK, 800)
	lv.add_child(level_lbl)
	hud.add_child(lv)
	var bp: = _pill(PAPER)
	bp.name = "pill_castores"
	var bh: = HBoxContainer.new()
	bh.add_theme_constant_override("separation", 6)
	bh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot: = Panel.new()
	dot.custom_minimum_size = Vector2(20, 20)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ds: = StyleBoxFlat.new()
	ds.bg_color = Color(1.0, 0.8, 0.1)
	ds.border_color = Color(0.5, 0.36, 0.05)
	ds.set_border_width_all(2)
	ds.corner_radius_top_left = 10;ds.corner_radius_top_right = 10
	dot.add_theme_stylebox_override("panel", ds)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bh.add_child(dot)
	builders_lbl = label("2/2", 20, INK, 800)
	builders_lbl.name = "val_castores"
	bh.add_child(builders_lbl)
	bp.add_child(bh)
	hud.add_child(bp)

	perf_btn = Button.new()
	perf_btn.name = "btn_perf"
	perf_btn.focus_mode = Control.FOCUS_NONE
	perf_btn.flat = true
	perf_btn.text = "-- qps"
	perf_btn.add_theme_font_override("font", L.font(700))
	perf_btn.add_theme_font_size_override("font_size", 15)
	for cn in ["font_color", "font_hover_color", "font_pressed_color"]:
		perf_btn.add_theme_color_override(cn, Color(1, 1, 1))
	perf_btn.add_theme_color_override("font_outline_color", INK)
	perf_btn.add_theme_constant_override("outline_size", 6)
	perf_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	perf_btn.pressed.connect( func(): action.emit("quality"))
	hud.add_child(perf_btn)
	var sp: = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(sp)
	for k: String in ["graos", "madeira", "pedra", "milho", "repolho", "ovos", "leite", "moedas"]:
		var p: = _pill(PAPER)
		p.name = "pill_" + k
		var h: = HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(res_dot(k, 20))
		var v: = label("0", 20, INK, 800)
		v.name = "val_" + k
		h.add_child(v)
		var c: = label("", 14, INK.lightened(0.35), 700)
		h.add_child(c)
		p.add_child(h)
		hud.add_child(p)

		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.gui_input.connect( func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
				action.emit("res:" + k))
		pills[k] = {"box": p, "value": v, "cap": c, "last": -1}
	refresh_hud()


func _pill(bg: Color) -> PanelContainer:
	var p: = PanelContainer.new()
	var s: = sbox(bg, INK, 14, 3)
	s.content_margin_left = 10;s.content_margin_right = 12;s.content_margin_top = 3;s.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return p


func refresh_hud() -> void :
	level_lbl.text = "Palácio %d" % st.palace_level()
	builders_lbl.text = "%d/%d" % [st.builders_total() - st.builders_busy(), st.builders_total()]
	for k: String in pills:
		var p: Dictionary = pills[k]
		var n: int = st.res[k]
		if n > 0:
			seen[k] = true
		p["box"].visible = k in ["graos", "madeira", "pedra", "moedas"] or seen.has(k)
		p["value"].text = str(n)
		p["cap"].text = "" if k == "moedas" else "/%d" % st.cap(k)
		var full: bool = k != "moedas" and n >= st.cap(k)
		p["value"].add_theme_color_override("font_color", RED.darkened(0.15) if full else INK)
		if p["last"] != -1 and p["last"] != n:
			bump(k)
		p["last"] = n
	_refresh_hud2()


func _fill_icon(p: Panel) -> void :
	var tex: Texture2D = icons.get("res_" + p.get_meta("res"))
	if tex == null or p.get_child_count() > 0:
		return
	var t: = TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(t)
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())



func apply_icons() -> void :
	for n: Node in get_tree().get_nodes_in_group("res_icons"):
		_fill_icon(n as Panel)



var hud2: HBoxContainer
var hud2_sig: = ""
var changed_at: = {}
var last_val: = {}
var change_n: = 0
func _refresh_hud2() -> void :
	if hud2 == null:
		hud2 = HBoxContainer.new()
		hud2.name = "hud2"
		hud2.add_theme_constant_override("separation", 6)
		hud2.alignment = BoxContainer.ALIGNMENT_END
		hud2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(hud2)
		hud2.anchor_left = 0.25;hud2.anchor_right = 1.0
		hud2.offset_left = 0;hud2.offset_right = -16;hud2.offset_top = 62;hud2.offset_bottom = 98
	var list: = []
	for k: String in D.RES:
		if pills.has(k):
			continue
		if last_val.get(k, 0) != st.res[k]:
			change_n += 1
			changed_at[k] = change_n
			last_val[k] = st.res[k]
		if st.res[k] > 0:
			list.append(k)
	list.sort_custom( func(a: String, b: String) -> bool: return changed_at.get(a, 0) > changed_at.get(b, 0))
	list = list.slice(0, 9)
	var sig: = ""
	for k: String in list:
		sig += "%s:%d," % [k, st.res[k]]
	if sig == hud2_sig:
		return
	hud2_sig = sig
	for c in hud2.get_children():
		hud2.remove_child(c)
		c.queue_free()
	for k: String in list:
		var p: = PanelContainer.new()
		p.name = "mini_" + k
		var sb: = sbox(PAPER, INK, 12, 2)
		sb.content_margin_left = 6;sb.content_margin_right = 8;sb.content_margin_top = 0;sb.content_margin_bottom = 2
		p.add_theme_stylebox_override("panel", sb)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h: = HBoxContainer.new()
		h.add_theme_constant_override("separation", 3)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(res_dot(k, 16))
		h.add_child(label(str(st.res[k]), 16, INK, 800))
		p.add_child(h)
		hud2.add_child(p)



var animate: = true
func pop_in(p: Control) -> void :
	if not animate:
		return
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2(0.92, 0.92)
	p.modulate.a = 0.0
	var tw: = create_tween().set_parallel(true)
	tw.tween_property(p, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 1.0, 0.12)


func set_perf(fps: float, quality: String) -> void :
	perf_btn.text = "%d qps · %s" % [roundi(fps), quality]


func bump(k: String) -> void :
	var box: Control = pills[k]["box"]
	box.pivot_offset = box.size * 0.5
	box.scale = Vector2(1.25, 1.25)
	create_tween().tween_property(box, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _build_shop() -> void :
	shop_btn = button("Construir", GREEN, 28)
	shop_btn.name = "btn_shop"
	shop_btn.custom_minimum_size = Vector2(170, 70)
	root.add_child(shop_btn)
	shop_btn.anchor_left = 1.0;shop_btn.anchor_right = 1.0;shop_btn.anchor_top = 1.0;shop_btn.anchor_bottom = 1.0
	shop_btn.offset_left = -196;shop_btn.offset_right = -20;shop_btn.offset_top = -92;shop_btn.offset_bottom = -20
	shop_btn.pressed.connect( func(): open_shop( not shop.visible))

	shop = PanelContainer.new()
	shop.name = "shop"
	shop.add_theme_stylebox_override("panel", sbox(PAPER, INK, 22, 4))
	shop.visible = false
	root.add_child(shop)
	shop.anchor_left = 0.0;shop.anchor_right = 1.0;shop.anchor_top = 1.0;shop.anchor_bottom = 1.0
	shop.offset_left = 16;shop.offset_right = -16;shop.offset_top = -300;shop.offset_bottom = -14
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	shop.add_child(v)
	var top: = HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)
	for t in [["build", "Construções"], ["decor", "Decoração"], ["animal", "Bichos"]]:
		var tb: = button(t[1], WOOD, 20)
		tb.name = "tab_" + t[0]
		tb.custom_minimum_size = Vector2(150, 44)
		tb.pressed.connect( func(): shop_tab = t[0];refresh_shop())
		top.add_child(tb)
		tab_btns[t[0]] = tb
	var sp: = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var close: = button("Fechar", RED, 20)
	close.name = "btn_shop_close"
	close.custom_minimum_size = Vector2(110, 44)
	close.pressed.connect( func(): open_shop(false))
	top.add_child(close)
	var scroll: = ScrollContainer.new()
	scroll.name = "shop_scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	shop_cards = HBoxContainer.new()
	shop_cards.add_theme_constant_override("separation", 10)
	scroll.add_child(shop_cards)


func _build_bars() -> void :

	var holder: = VBoxContainer.new()
	holder.name = "place"
	holder.alignment = BoxContainer.ALIGNMENT_END
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	holder.anchor_left = 0.5;holder.anchor_right = 0.5;holder.anchor_top = 1.0;holder.anchor_bottom = 1.0
	holder.offset_left = -260;holder.offset_right = 260;holder.offset_top = -130;holder.offset_bottom = -16
	place_hint = label("Arraste para posicionar", 22, Color(1, 1, 1), 800)
	place_hint.add_theme_color_override("font_outline_color", INK)
	place_hint.add_theme_constant_override("outline_size", 8)
	place_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(place_hint)
	place_bar = HBoxContainer.new()
	place_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	place_bar.add_theme_constant_override("separation", 12)
	holder.add_child(place_bar)
	for b in [["cancel", "Cancelar", RED], ["rotate", "Girar", BLUE], ["confirm", "Confirmar", GREEN]]:
		var btn: = button(b[1], b[2], 24)
		btn.name = "btn_" + b[0]
		btn.custom_minimum_size = Vector2(150, 60)
		btn.pressed.connect( func(): action.emit(b[0]))
		place_bar.add_child(btn)
	holder.visible = false


	ctx_bar = PanelContainer.new()
	ctx_bar.name = "ctx"
	ctx_bar.add_theme_stylebox_override("panel", sbox(PAPER, INK, 20, 4))
	ctx_bar.visible = false
	root.add_child(ctx_bar)
	ctx_bar.anchor_left = 0.5;ctx_bar.anchor_right = 0.5;ctx_bar.anchor_top = 1.0;ctx_bar.anchor_bottom = 1.0
	ctx_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ctx_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ctx_bar.offset_bottom = -16
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	ctx_bar.add_child(v)
	ctx_title = label("", 24, INK, 800)
	ctx_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ctx_title)
	ctx_info = label("", 17, INK.lightened(0.25))
	ctx_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ctx_info)
	ctx_btns = HBoxContainer.new()
	ctx_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	ctx_btns.add_theme_constant_override("separation", 10)
	v.add_child(ctx_btns)


func _build_seeds() -> void :
	seeds = PanelContainer.new()
	seeds.name = "seeds"
	seeds.add_theme_stylebox_override("panel", sbox(PAPER, INK, 22, 4))
	seeds.visible = false
	root.add_child(seeds)
	seeds.anchor_left = 0.5;seeds.anchor_right = 0.5;seeds.anchor_top = 1.0;seeds.anchor_bottom = 1.0
	seeds.grow_horizontal = Control.GROW_DIRECTION_BOTH
	seeds.grow_vertical = Control.GROW_DIRECTION_BEGIN
	seeds.offset_bottom = -14
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	seeds.add_child(v)
	var top: = HBoxContainer.new()
	v.add_child(top)
	seeds_title = label("Plantar o quê?", 24, INK, 800)
	seeds_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(seeds_title)
	var close: = button("Pronto", GREEN, 20)
	close.name = "btn_seeds_close"
	close.custom_minimum_size = Vector2(110, 44)
	close.pressed.connect( func(): action.emit("seeds_close"))
	top.add_child(close)

	var scroll: = ScrollContainer.new()
	scroll.name = "seed_scroll"
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 186)
	v.add_child(scroll)
	seed_cards = HBoxContainer.new()
	seed_cards.add_theme_constant_override("separation", 8)
	scroll.add_child(seed_cards)


func open_seeds(on: bool, armed: = "") -> void :
	seeds.visible = on
	if not on:
		return
	ctx_bar.visible = false
	shop.visible = false
	seeds_title.text = "Plantar o quê?" if armed == "" else "Plantando %s: toque ou arraste nos canteiros" % D.CROPS[armed]["name"].to_lower()
	var scroll: = seed_cards.get_parent() as ScrollContainer
	var keep: = scroll.scroll_horizontal
	for c in seed_cards.get_children():
		seed_cards.remove_child(c)
		c.queue_free()
	var shown: = 0
	for crop: String in D.CROP_ORDER:
		var def: Dictionary = D.CROPS[crop]

		if not st.available(def):
			continue
		shown += 1
		var b: = Button.new()
		b.name = "seed_" + crop
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(132, 168)
		var on_style: = sbox(Color(0.88, 0.97, 0.82), GREEN.darkened(0.3), 14) if crop == armed else sbox(Color(1, 1, 1), WOOD.darkened(0.2), 14)
		b.add_theme_stylebox_override("normal", on_style)
		b.add_theme_stylebox_override("hover", on_style)
		b.add_theme_stylebox_override("pressed", sbox(Color(0.9, 0.95, 0.85), GREEN.darkened(0.3), 14))
		b.add_theme_stylebox_override("disabled", sbox(Color(0.85, 0.84, 0.82), Color(0.5, 0.5, 0.5), 14))
		var v: = VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 6;v.offset_right = -6;v.offset_top = 4;v.offset_bottom = -8
		v.add_theme_constant_override("separation", -2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		var pic: = TextureRect.new()
		pic.texture = icons.get("crop_" + crop)
		pic.custom_minimum_size = Vector2(0, 72)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(pic)
		var nm: = label(def["name"], 18, INK, 800)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nm)
		if def["level"] > st.palace_level():
			b.disabled = true
			var ll: = label("Palácio nível %d" % def["level"], 14, RED.darkened(0.2), 800)
			ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(ll)
		else:
			var tt: = fmt_time(def["t"])
			if def.get("perennial", false):
				tt = "%s, depois %s" % [tt, fmt_time(def["regrow"])]
			var tl: = label(tt, 15 if tt.length() < 12 else 12, INK.lightened(0.3), 700)
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(tl)
			v.add_child(cost_row({"moedas": def["seed"]}, 16))
		b.pressed.connect( func(): picked.emit("seed:" + crop))
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.gui_input.connect(_card_input.bind(b, scroll))
		seed_cards.add_child(b)

	var n: int = shown
	scroll.custom_minimum_size.x = min(n * 140.0 - 8.0, min(6.5 * 140.0, root.size.x - 80.0))
	_dock(seeds)
	scroll.set_deferred("scroll_horizontal", keep)


static func fmt_time(sec: float) -> String:
	var t: = int(ceil(max(sec, 0.0)))
	if t >= 3600:
		var m: = int((t % 3600) / 60.0)
		return "%d h" % int(t / 3600.0) if m == 0 else "%d h %02d min" % [int(t / 3600.0), m]
	if t >= 60 and t % 60 == 0:
		return "%d min" % int(t / 60.0)
	return "%d:%02d" % [int(t / 60.0), t % 60]



func fly(name: String, from: Vector2) -> void :
	if not pills.has(name):
		return
	var box: Control = pills[name]["box"]
	if not box.visible:
		return
	var dot: = res_dot(name, 26)
	dot.add_to_group("flyers")
	root.add_child(dot)
	dot.position = from
	var to: = box.get_global_rect().get_center() - Vector2(13, 13)
	var tw: = create_tween()
	tw.tween_property(dot, "position", from + Vector2(0, -50), 0.18).set_ease(Tween.EASE_OUT)
	tw.tween_property(dot, "position", to, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback( func(): dot.queue_free();bump(name))


func _build_decrees() -> void :
	decrees_btn = button("Decretos", GOLD.darkened(0.12), 26)
	decrees_btn.name = "btn_decrees"
	root.add_child(decrees_btn)
	decrees_btn.anchor_top = 1.0;decrees_btn.anchor_bottom = 1.0
	decrees_btn.offset_left = 20;decrees_btn.offset_right = 196;decrees_btn.offset_top = -92;decrees_btn.offset_bottom = -20
	decrees_btn.pressed.connect( func(): open_decrees( not decrees.visible))
	decrees_btn.visible = false
	decrees = PanelContainer.new()
	decrees.name = "decrees"
	decrees.add_theme_stylebox_override("panel", sbox(PAPER, INK, 22, 4))
	decrees.visible = false
	root.add_child(decrees)
	decrees_box = VBoxContainer.new()
	decrees_box.add_theme_constant_override("separation", 8)
	decrees.add_child(decrees_box)


func open_decrees(on: bool) -> void :
	decrees.visible = on
	if not on:
		return
	action.emit("deselect")
	shop.visible = false
	seeds.visible = false
	refresh_decrees()


func refresh_decrees() -> void :

	decrees_btn.visible = st.count_built("mural") > 0 and not shop.visible and not root.get_node("place").visible
	if map_btn != null:
		map_btn.visible = not shop.visible and not root.get_node("place").visible
	var ready: = 0
	for d: Dictionary in st.decrees:
		if st.decree_done(d):
			ready += 1
	decrees_btn.text = "Decretos" if ready == 0 else "Decretos (%d)" % ready
	if not decrees.visible:
		decrees_sig = ""
		return

	var sig: = ""
	for d: Dictionary in st.decrees:
		sig += "%d:%d:%d|" % [d["tpl"], st.decree_have(d), d["need"]]
	if sig == decrees_sig:
		return
	decrees_sig = sig
	for c in decrees_box.get_children():
		decrees_box.remove_child(c)
		c.queue_free()
	var top: = HBoxContainer.new()
	decrees_box.add_child(top)
	var t: = label("Decretos do Imperador", 26, INK, 800)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var close: = button("Fechar", RED, 20)
	close.name = "btn_decrees_close"
	close.custom_minimum_size = Vector2(110, 44)
	close.pressed.connect( func(): open_decrees(false))
	top.add_child(close)
	for i in st.decrees.size():
		var d: Dictionary = st.decrees[i]
		var row: = PanelContainer.new()
		row.name = "decree_%d" % i
		row.add_theme_stylebox_override("panel", sbox(Color(1, 1, 1), WOOD.darkened(0.2), 14))
		var h: = HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		row.add_child(h)
		var v: = VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 0)
		h.add_child(v)
		var txt: = label(st.decree_text(d), 19, INK, 700)
		txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		txt.custom_minimum_size = Vector2(560, 0)
		v.add_child(txt)
		var have: int = st.decree_have(d)
		var prog: = HBoxContainer.new()
		prog.add_theme_constant_override("separation", 10)
		v.add_child(prog)
		var pl: = label("%d/%d" % [have, d["need"]], 18, GREEN.darkened(0.3) if have >= d["need"] else INK.lightened(0.3), 800)
		pl.name = "prog"
		prog.add_child(pl)
		prog.add_child(label("Prêmio:", 16, INK.lightened(0.3)))
		prog.add_child(_reward_row(d["reward"]))
		var done: bool = st.decree_done(d)
		var b: = button("Receber" if done else "Em curso", GREEN if done else WOOD, 20)
		b.name = "claim_%d" % i
		b.disabled = not done
		b.custom_minimum_size = Vector2(130, 54)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect( func(): action.emit("claim:%d" % i))
		h.add_child(b)
		decrees_box.add_child(row)
	_dock(decrees)


func _reward_row(reward: Dictionary) -> HBoxContainer:
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	for k: String in reward:
		h.add_child(res_dot(k, 17))
		h.add_child(label(str(reward[k]), 17, INK, 800))
	return h


func _build_market() -> void :
	market = PanelContainer.new()
	market.name = "market"
	market.add_theme_stylebox_override("panel", sbox(PAPER, INK, 22, 4))
	market.visible = false
	root.add_child(market)
	market_box = VBoxContainer.new()
	market_box.add_theme_constant_override("separation", 6)
	market.add_child(market_box)



var map_panel: PanelContainer
var map_box: VBoxContainer


func _build_map_panel() -> void :
	map_panel = PanelContainer.new()
	map_panel.name = "mapa"
	map_panel.add_theme_stylebox_override("panel", sbox(PAPER, INK, 22, 4))
	map_panel.visible = false
	root.add_child(map_panel)
	map_box = VBoxContainer.new()
	map_box.add_theme_constant_override("separation", 10)
	map_panel.add_child(map_box)



func open_map(rows: Array, title: = "Mapa do Império") -> void :
	map_panel.visible = not rows.is_empty()
	if rows.is_empty():
		return
	shop.visible = false
	seeds.visible = false
	market.visible = false
	festival.visible = false
	ctx_bar.visible = false
	for c in map_box.get_children():
		map_box.remove_child(c)
		c.queue_free()
	var top: = HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	map_box.add_child(top)
	var t: = label(title, 26, INK, 800)
	t.name = "map_title"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var close: = button("Fechar", RED, 20)
	close.name = "btn_map_close"
	close.custom_minimum_size = Vector2(110, 44)
	close.pressed.connect( func(): map_panel.visible = false;action.emit("map_close"))
	top.add_child(close)
	var scroll: = ScrollContainer.new()
	scroll.name = "map_scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var vp: = root.get_viewport_rect().size if root.is_inside_tree() else Vector2(1280, 720)
	scroll.custom_minimum_size = Vector2(min(vp.x - 60.0, 1010.0), min(vp.y - 150.0, 520.0))
	map_box.add_child(scroll)
	var grid: = GridContainer.new()
	grid.columns = 3 if vp.x > 900.0 else 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	for r: Dictionary in rows:
		var id: String = r["id"]
		var isl: Dictionary = D.ISLANDS[id]
		var known: bool = r["action"] != "" or r.get("here", false) or not str(r["text"]).begins_with("sob as nuvens, além")
		var ground: Color = isl["theme"]["ground"] if isl.has("theme") else Color(0.45, 0.7, 0.35)
		var card: = PanelContainer.new()
		card.name = "map_card_" + id
		card.custom_minimum_size = Vector2(318, 150)
		var bg: = Color(1, 1, 1) if known else Color(0.86, 0.87, 0.9)
		card.add_theme_stylebox_override("panel", sbox(bg, GREEN.darkened(0.3) if r.get("here", false) else WOOD.darkened(0.2), 14, 4 if r.get("here", false) else 3))
		grid.add_child(card)
		var v: = VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		var head: = HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		v.add_child(head)
		var sw: = Panel.new()
		sw.custom_minimum_size = Vector2(26, 26)
		sw.add_theme_stylebox_override("panel", sbox(ground if known else Color(0.75, 0.77, 0.82), INK, 13, 2))
		head.add_child(sw)
		head.add_child(label(isl["name"] if known else "???", 20, INK, 800))
		var tl: = label(str(r["text"]).substr(0, 1).to_upper() + str(r["text"]).substr(1) + ".", 15, INK.lightened(0.2), 600)
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.custom_minimum_size = Vector2(290, 0)
		v.add_child(tl)
		if not (r["cost"] as Dictionary).is_empty():
			v.add_child(cost_row(r["cost"], 15))
		if r["action"] != "":
			var b: = button("Construir a ponte" if r["action"] == "ponte" else "Ir para lá", GOLD.darkened(0.12) if r["action"] == "ponte" else GREEN, 18)
			b.name = ("map_ponte_" if r["action"] == "ponte" else "map_ir_") + id
			b.custom_minimum_size = Vector2(0, 44)
			var act: = ("ponte_" if r["action"] == "ponte" else "ir_") + id
			b.pressed.connect( func(): action.emit(act))
			v.add_child(b)
	var sz: = map_panel.get_combined_minimum_size()
	map_panel.anchor_left = 0.5;map_panel.anchor_right = 0.5;map_panel.anchor_top = 0.5;map_panel.anchor_bottom = 0.5
	map_panel.offset_left = - sz.x * 0.5;map_panel.offset_right = sz.x * 0.5
	map_panel.offset_top = - sz.y * 0.5;map_panel.offset_bottom = sz.y * 0.5
	pop_in(map_panel)




var hub_btn: Button


func _build_hub() -> void :
	hub_btn = button("Jogos", Color(0.62, 0.36, 0.82), 20)
	hub_btn.name = "btn_hub"
	root.add_child(hub_btn)
	hub_btn.anchor_top = 1.0;hub_btn.anchor_bottom = 1.0

	hub_btn.offset_left = 20;hub_btn.offset_right = 130;hub_btn.offset_top = -204;hub_btn.offset_bottom = -156
	hub_btn.pressed.connect( func(): action.emit("hub"))



func open_hub(_on: bool) -> void :
	pass



const MGR = preload("res://scripts/minigames/registry.gd")
var festival: PanelContainer
var festival_box: VBoxContainer


func _build_festival() -> void :
	festival = PanelContainer.new()
	festival.name = "festival"
	festival.add_theme_stylebox_override("panel", sbox(PAPER, INK, 22, 4))
	festival.visible = false
	root.add_child(festival)
	festival_box = VBoxContainer.new()
	festival_box.add_theme_constant_override("separation", 10)
	festival.add_child(festival_box)


func open_festival(on: bool) -> void :
	festival.visible = on
	if not on:
		return
	shop.visible = false
	seeds.visible = false
	market.visible = false
	ctx_bar.visible = false
	for c in festival_box.get_children():
		festival_box.remove_child(c)
		c.queue_free()
	var top: = HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	festival_box.add_child(top)
	var t: = label("Barraca do Festival", 26, INK, 800)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var en: = label("Energia %d/%d" % [st.mg_energy, st.mg_energy_max()] + ("" if st.mg_energy >= st.mg_energy_max() else "  ·  +1 em %s" % fmt_time(st.mg_energy_left())), 18, INK, 800)
	en.name = "festival_energy"
	top.add_child(en)
	var close: = button("Fechar", RED, 20)
	close.name = "btn_festival_close"
	close.custom_minimum_size = Vector2(110, 44)
	close.pressed.connect( func(): action.emit("festival_close"))
	top.add_child(close)
	var scroll: = ScrollContainer.new()
	scroll.name = "festival_scroll"
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(min(MGR.ids().size() * 250.0, 1000.0), 236)
	festival_box.add_child(scroll)
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	scroll.add_child(row)
	var feat: = MGR.featured(st.now)
	for id: String in MGR.ids():
		var inf: Dictionary = MGR.info(id)
		var b: = Button.new()
		b.name = "mg_" + id
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(240, 228)
		b.add_theme_stylebox_override("normal", sbox(Color(1, 1, 1), WOOD.darkened(0.2), 14))
		b.add_theme_stylebox_override("hover", sbox(Color(1, 1, 1), WOOD.darkened(0.2), 14))
		b.add_theme_stylebox_override("pressed", sbox(Color(0.9, 0.95, 0.85), GREEN.darkened(0.3), 14))
		b.add_theme_stylebox_override("disabled", sbox(Color(0.88, 0.87, 0.85), Color(0.5, 0.5, 0.5), 14))
		var v: = VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 12;v.offset_right = -12;v.offset_top = 10;v.offset_bottom = -10
		v.add_theme_constant_override("separation", 4)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		v.add_child(label(inf["name"], 22, INK, 800))
		v.add_child(label(inf["genre"], 15, WOOD.darkened(0.3), 800))
		var dl: = label(inf["desc"], 15, INK.lightened(0.2), 600)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(210, 0)
		v.add_child(dl)
		var err: String = st.mg_can(inf)
		var foot: = ""
		if err == "bloqueado":
			foot = "Palácio nível %d" % inf.get("level", 1)
		elif err == "outra_ilha":
			foot = "Só em %s" % D.ISLANDS[inf["island"]]["name"]
		else:
			var stt: Dictionary = st.mg_stats.get(id, {})
			foot = "Recorde %d  ·  rende %s" % [stt.get("best", 0), inf.get("hint", "")]
		var fl: = label(foot, 14, RED.darkened(0.2) if err in ["bloqueado", "outra_ilha"] else INK.lightened(0.3), 800)
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fl.custom_minimum_size = Vector2(210, 0)
		v.add_child(fl)
		if id == feat:
			v.add_child(label("Evento da semana: prêmio em dobro", 14, GOLD.darkened(0.35), 800))
		b.disabled = err in ["bloqueado", "outra_ilha"]
		b.pressed.connect( func(): picked.emit("mg:" + id))
		row.add_child(b)
	_dock(festival)


func open_market(on: bool) -> void :
	var was: = market.visible
	market.visible = on
	market_sig = ""
	if not on:
		return
	shop.visible = false
	seeds.visible = false
	decrees.visible = false
	ctx_bar.visible = false
	refresh_market()
	if not was:
		pop_in(market)



func refresh_market() -> void :
	if not market.visible:
		return
	var sig: = ""
	for k: String in D.SELL_ORDER:
		sig += "%d|" % st.res[k]
	if sig == market_sig:
		return
	market_sig = sig
	for c in market_box.get_children():
		market_box.remove_child(c)
		c.queue_free()
	var top: = HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	market_box.add_child(top)
	var t: = label("Banca da Feira", 26, INK, 800)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)

	for f: Array in [["tudo", "Tudo"], ["colheita", "Colheita"], ["bichos", "Bichos"], ["oficina", "Oficina"], ["comprar", "Comprar"]]:
		var fb: = button(f[1], BLUE if f[0] != "comprar" else GOLD.darkened(0.12), 17)
		fb.name = "mtab_" + f[0]
		fb.custom_minimum_size = Vector2(96, 42)
		fb.modulate = Color(1, 1, 1) if market_tab == f[0] else Color(0.72, 0.72, 0.72)
		fb.pressed.connect( func(): market_tab = f[0];market_sig = "";refresh_market())
		top.add_child(fb)
	var close: = button("Fechar", RED, 20)
	close.name = "btn_market_close"
	close.custom_minimum_size = Vector2(110, 44)
	close.pressed.connect( func(): action.emit("market_close"))
	top.add_child(close)
	var scroll: = ScrollContainer.new()
	scroll.name = "market_scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	market_box.add_child(scroll)
	var rows: = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var count: = 0
	if market_tab == "comprar":

		for k: String in D.BUY_ITEMS:
			count += 1
			var row: = HBoxContainer.new()
			row.name = "buyrow_" + k
			row.add_theme_constant_override("separation", 10)
			rows.add_child(row)
			row.add_child(res_dot(k, 24))
			var nm: = label("%s  ·  você tem %d de %d" % [D.RES_NAME[k], st.res[k], st.cap(k)], 20, INK, 700)
			nm.custom_minimum_size = Vector2(330, 0)
			row.add_child(nm)
			var pr: = HBoxContainer.new()
			pr.add_theme_constant_override("separation", 4)
			pr.custom_minimum_size = Vector2(120, 0)
			pr.add_child(label("custa", 16, INK.lightened(0.3)))
			pr.add_child(res_dot("moedas", 18))
			pr.add_child(label(str(st.buy_price(k)), 18, INK, 800))
			row.add_child(pr)
			for n: int in [10, 50]:
				var b: = button("Comprar %d" % n, GOLD.darkened(0.12), 18)
				b.name = "buy_%s_%d" % [k, n]
				b.custom_minimum_size = Vector2(130, 46)
				b.disabled = st.res["moedas"] < n * st.buy_price(k) or st.res[k] + n > st.cap(k)
				b.pressed.connect( func(): action.emit("buy:%s:%d" % [k, n]))
				row.add_child(b)
	else:
		for k: String in D.SELL_ORDER:
			var have: int = st.res[k]
			if have <= 0 and not seen.has(k):
				continue
			if market_tab != "tudo" and market_group(k) != market_tab:
				continue
			count += 1
			var row: = HBoxContainer.new()
			row.name = "sellrow_" + k
			row.add_theme_constant_override("separation", 10)
			rows.add_child(row)
			row.add_child(res_dot(k, 24))
			var nm: = label("%s  ·  você tem %d" % [D.RES_NAME[k], have], 20, INK, 700)
			nm.custom_minimum_size = Vector2(250, 0)
			row.add_child(nm)
			var pr: = HBoxContainer.new()
			pr.add_theme_constant_override("separation", 4)
			pr.custom_minimum_size = Vector2(110, 0)
			pr.add_child(label("vale", 16, INK.lightened(0.3)))
			pr.add_child(res_dot("moedas", 18))
			pr.add_child(label(str(st.price_of(k)), 18, INK, 800))
			row.add_child(pr)
			for n: int in [1, 10, 0]:
				var amount: int = have if n == 0 else n
				var b: = button("Tudo" if n == 0 else "Vender %d" % n, GREEN, 18)
				b.name = "sell_%s_%s" % [k, "all" if n == 0 else str(n)]
				b.custom_minimum_size = Vector2(108, 46)
				b.disabled = have < max(amount, 1)
				b.pressed.connect( func(): action.emit("sell:%s:%d" % [k, amount]))
				row.add_child(b)
	if count == 0:
		rows.add_child(label("Nada aqui ainda. Plante, colha e produza primeiro.", 19, INK.lightened(0.2)))

	scroll.custom_minimum_size = Vector2(760, min(max(count, 1), 6) * 52.0 + 4.0)
	_dock(market)


var market_tab: = "tudo"

func market_group(k: String) -> String:
	if D.RECIPES.has(k):
		return "oficina"
	for a: String in D.ANIMALS:
		if D.ANIMALS[a]["out"].has(k):
			return "bichos"
	return "colheita"


func _build_craft() -> void :
	craft = PanelContainer.new()
	craft.name = "craft"
	craft.add_theme_stylebox_override("panel", sbox(PAPER, INK, 22, 4))
	craft.visible = false
	root.add_child(craft)
	craft_box = VBoxContainer.new()
	craft_box.add_theme_constant_override("separation", 6)
	craft.add_child(craft_box)


func open_craft(id: int) -> void :
	craft_id = id
	craft.visible = id != 0
	craft_sig = ""
	if id == 0:
		return
	shop.visible = false
	seeds.visible = false
	decrees.visible = false
	market.visible = false
	ctx_bar.visible = false
	refresh_craft()



func refresh_craft() -> void :
	if not craft.visible:
		return
	if not st.items.has(craft_id):
		craft.visible = false
		return
	var it: Dictionary = st.items[craft_id]
	var sig: = "%s|%s|%d|" % [str(it["queue"]), str(it["shelf"]), int(ceil(st.craft_left(it)))]
	for k: String in D.RES:
		sig += "%d," % st.res[k]
	if sig == craft_sig:
		return
	craft_sig = sig
	for c in craft_box.get_children():
		craft_box.remove_child(c)
		c.queue_free()
	var top: = HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	craft_box.add_child(top)
	var t: = label(D.ITEMS[it["kind"]]["name"], 26, INK, 800)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)

	for i in st.slots_of(it):
		var slot: = PanelContainer.new()
		slot.name = "slot_%d" % i
		slot.custom_minimum_size = Vector2(118 if st.slots_of(it) <= 3 else 96, 44)
		var txt: = "vaga livre"
		var col: = Color(0.9, 0.88, 0.82)
		if i < it["shelf"].size():
			txt = "%s pronto" % D.RES_NAME[it["shelf"][i]]
			col = Color(0.8, 0.95, 0.75)
		elif i - it["shelf"].size() < it["queue"].size():
			var qi: int = i - it["shelf"].size()
			var rid: String = it["queue"][qi]
			txt = "%s %s" % [D.RES_NAME[rid], fmt_time(st.craft_left(it))] if qi == 0 else "%s na fila" % D.RES_NAME[rid]
			col = Color(1.0, 0.92, 0.65)
		var sb: = sbox(col, WOOD.darkened(0.2), 10, 2)
		sb.content_margin_left = 8;sb.content_margin_right = 8;sb.content_margin_top = 2;sb.content_margin_bottom = 4
		slot.add_theme_stylebox_override("panel", sb)
		var sl: = label(txt, 15, INK, 800)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(sl)
		top.add_child(slot)
	if not it["shelf"].is_empty():
		var tk: = button("Coletar", GREEN, 20)
		tk.name = "btn_craft_take"
		tk.custom_minimum_size = Vector2(110, 44)
		tk.pressed.connect( func(): action.emit("craft_take"))
		top.add_child(tk)
	var close: = button("Fechar", RED, 20)
	close.name = "btn_craft_close"
	close.custom_minimum_size = Vector2(100, 44)
	close.pressed.connect( func(): action.emit("craft_close"))
	top.add_child(close)
	var cards: = HBoxContainer.new()
	cards.add_theme_constant_override("separation", 8)

	var rids: Array = st.recipes_of(it["kind"])
	var vw: float = root.get_viewport_rect().size.x if root.is_inside_tree() else 1280.0
	var full: = rids.size() * 258.0 - 8.0
	if full > vw - 60.0:
		var sc: = ScrollContainer.new()
		sc.name = "craft_scroll"
		sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.custom_minimum_size = Vector2(vw - 60.0, 140)
		craft_box.add_child(sc)
		sc.add_child(cards)
	else:
		craft_box.add_child(cards)
	for rid: String in rids:
		var r: Dictionary = D.RECIPES[rid]
		var b: = Button.new()
		b.name = "recipe_" + rid
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(250, 132)
		b.add_theme_stylebox_override("normal", sbox(Color(1, 1, 1), WOOD.darkened(0.2), 14))
		b.add_theme_stylebox_override("hover", sbox(Color(1, 1, 1), WOOD.darkened(0.2), 14))
		b.add_theme_stylebox_override("pressed", sbox(Color(0.9, 0.95, 0.85), GREEN.darkened(0.3), 14))
		b.add_theme_stylebox_override("disabled", sbox(Color(0.88, 0.87, 0.85), Color(0.5, 0.5, 0.5), 14))
		var low: bool = it["level"] < r.get("lvl", 1)
		b.disabled = st.slots_free(it) <= 0 or not st.can_afford(r["in"]) or low or it["job"] != ""
		var v: = VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 10;v.offset_right = -10;v.offset_top = 6;v.offset_bottom = -10
		v.add_theme_constant_override("separation", 0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		var head: = HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		head.alignment = BoxContainer.ALIGNMENT_CENTER
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(res_dot(rid, 22))
		head.add_child(label("%s%s" % [D.RES_NAME[rid], "" if r["out"] == 1 else " ×%d" % r["out"]], 20, INK, 800))
		v.add_child(head)
		var need: = label("Precisa de:" if not low else "Pede %s nível %d" % [D.ITEMS[it["kind"]]["name"], r.get("lvl", 1)], 14, INK.lightened(0.35) if not low else RED.darkened(0.2), 400 if not low else 800)
		need.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(need)
		v.add_child(cost_row(r["in"], 17))
		var foot: = HBoxContainer.new()
		foot.add_theme_constant_override("separation", 5)
		foot.alignment = BoxContainer.ALIGNMENT_CENTER
		foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.add_child(label("%s  ·  vale" % fmt_time(st.craft_time(it, rid)), 15, INK.lightened(0.3)))
		foot.add_child(res_dot("moedas", 16))
		foot.add_child(label(str(st.price_of(rid)), 16, INK, 800))
		v.add_child(foot)
		b.pressed.connect( func(): action.emit("craft:" + rid))
		cards.add_child(b)
	_dock(craft)


func _build_dialog() -> void :
	dlg = PanelContainer.new()
	dlg.name = "dialog"
	dlg.add_theme_stylebox_override("panel", sbox(PAPER, INK, 22, 4))
	dlg.visible = false
	root.add_child(dlg)
	dlg_box = VBoxContainer.new()
	dlg_box.add_theme_constant_override("separation", 8)
	dlg.add_child(dlg_box)



func dialog(title: String, lines: Array, cost: Dictionary, buttons: Array) -> void :
	for c in dlg_box.get_children():
		dlg_box.remove_child(c)
		c.queue_free()
	var t: = label(title, 28, INK, 800)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dlg_box.add_child(t)
	for line: String in lines:
		var l: = label(line, 19, INK.lightened(0.15))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(520, 0)
		dlg_box.add_child(l)
	if not cost.is_empty():
		dlg_box.add_child(cost_row(cost, 22))
	var h: = HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	dlg_box.add_child(h)
	for b: Array in buttons:
		var btn: = button(b[1], b[2], 22)
		btn.name = "dlg_" + b[0]
		btn.custom_minimum_size = Vector2(150, 56)
		btn.pressed.connect( func(): dlg.visible = false;action.emit(b[0]))
		h.add_child(btn)
	dlg.visible = true
	var sz: = dlg.get_combined_minimum_size()
	dlg.anchor_left = 0.5;dlg.anchor_right = 0.5;dlg.anchor_top = 0.5;dlg.anchor_bottom = 0.5
	dlg.offset_left = - sz.x * 0.5;dlg.offset_right = sz.x * 0.5
	dlg.offset_top = - sz.y * 0.5;dlg.offset_bottom = sz.y * 0.5
	dlg.size = sz
	pop_in(dlg)


func _build_tutorial() -> void :
	tut = PanelContainer.new()
	tut.name = "tutorial"
	tut.add_theme_stylebox_override("panel", sbox(PAPER, INK, 20, 4))
	tut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tut.visible = false
	root.add_child(tut)
	tut.offset_left = 16;tut.offset_top = 66
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tut.add_child(h)
	tut_pic = TextureRect.new()
	tut_pic.custom_minimum_size = Vector2(84, 84)
	tut_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tut_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tut_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(tut_pic)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	v.add_child(label("Espantalho Conselheiro", 15, RED.darkened(0.15), 800))
	tut_text = label("", 19, INK, 700)
	tut_text.name = "tut_text"
	tut_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tut_text.custom_minimum_size = Vector2(400, 0)
	tut_text.add_theme_constant_override("line_spacing", -4)
	v.add_child(tut_text)
	tut_btn = button("Pular", WOOD, 16)
	tut_btn.name = "btn_tut"
	tut_btn.custom_minimum_size = Vector2(84, 38)
	tut_btn.size_flags_vertical = Control.SIZE_SHRINK_END
	tut_btn.pressed.connect( func(): action.emit("tut_btn"))
	h.add_child(tut_btn)


func show_tutorial(text: String, last: = false) -> void :
	if text == "":
		tut.visible = false
		return
	tut_pic.texture = icons.get("espantalho")
	tut_text.text = text
	tut_btn.text = "Entendi" if last else "Pular"
	tut.visible = true
	tut.reset_size()
	tut.pivot_offset = Vector2(40, 40)
	tut.scale = Vector2(0.85, 0.85)
	create_tween().tween_property(tut, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)



func _apply_safe_area() -> void :
	if DisplayServer.get_name() == "headless":
		return
	var safe: = DisplayServer.get_display_safe_area()
	var win: = DisplayServer.window_get_size()
	if safe.size.x <= 0 or win.x <= 0:
		return
	var k: = get_viewport().get_visible_rect().size.x / float(win.x)
	root.offset_left = max(0, safe.position.x) * k
	root.offset_right = - max(0, win.x - safe.end.x) * k
	root.offset_top = max(0, safe.position.y) * k
	root.offset_bottom = - max(0, win.y - safe.end.y) * k



var map_btn: Button
var curtain: ColorRect
func _build_map() -> void :
	map_btn = button("Mapa", BLUE, 20)
	map_btn.name = "btn_map"
	root.add_child(map_btn)
	map_btn.anchor_top = 1.0;map_btn.anchor_bottom = 1.0

	map_btn.offset_left = 20;map_btn.offset_right = 130;map_btn.offset_top = -152;map_btn.offset_bottom = -104
	map_btn.pressed.connect( func(): action.emit("mapa"))
	curtain = ColorRect.new()
	curtain.name = "curtain"
	curtain.color = Color(1, 1, 1, 0)
	curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(curtain)



func fade(alpha: float, dur: float) -> Tween:
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP if alpha > 0.5 else Control.MOUSE_FILTER_IGNORE
	curtain.move_to_front()
	var tw: = create_tween()
	tw.tween_property(curtain, "color:a", alpha, dur)
	return tw


func _build_view_btn() -> void :
	view_btn = button("Visão padrão", BLUE, 18)
	view_btn.name = "btn_view"
	root.add_child(view_btn)
	view_btn.anchor_left = 1.0;view_btn.anchor_right = 1.0
	view_btn.offset_left = -176;view_btn.offset_right = -20;view_btn.offset_top = 66;view_btn.offset_bottom = 110
	view_btn.custom_minimum_size = Vector2(150, 44)
	view_btn.pressed.connect( func(): action.emit("reset_view"))
	view_btn.visible = false


func show_view_reset(on: bool) -> void :
	view_btn.visible = on



func _build_pointer() -> void :
	pointer = Node2D.new()
	pointer.name = "pointer"
	pointer.z_index = 50
	pointer.visible = false
	add_child(pointer)
	var bob: = Node2D.new()
	pointer.add_child(bob)
	var shape: = PackedVector2Array([Vector2(0, 0), Vector2(-26, -34), Vector2(-11, -34), Vector2(-11, -70), Vector2(11, -70), Vector2(11, -34), Vector2(26, -34)])
	var outline: = Polygon2D.new()
	outline.polygon = shape
	outline.color = INK
	outline.scale = Vector2(1.22, 1.14)
	outline.position = Vector2(0, 5)
	bob.add_child(outline)
	var arrow: = Polygon2D.new()
	arrow.polygon = shape
	arrow.color = Color(1.0, 0.82, 0.15)
	bob.add_child(arrow)
	pointer_tw = create_tween().set_loops()
	pointer_tw.tween_property(bob, "position:y", -16.0, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pointer_tw.tween_property(bob, "position:y", 0.0, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)



func point_at(pos: Vector2) -> void :
	pointer_on = true
	pointer.visible = true
	pointer.position = pos


func point_at_control(name: String) -> bool:
	var c: = root.find_child(name, true, false) as Control
	if c == null or not c.is_visible_in_tree():
		return false
	var r: = c.get_global_rect()

	if name.begins_with("card_") or name.begins_with("seed_"):
		var scroll: = c.get_parent().get_parent() as ScrollContainer
		if not scroll.get_global_rect().grow(2).encloses(r):
			scroll.ensure_control_visible(c)
			return false
	point_at(Vector2(r.get_center().x, r.position.y + 6))
	return true


func hide_pointer() -> void :
	pointer_on = false
	pointer.visible = false


func _build_toast() -> void :
	toast_lbl = label("", 30, Color(1, 1, 1), 800)
	toast_lbl.name = "toast"
	toast_lbl.add_theme_color_override("font_outline_color", INK)
	toast_lbl.add_theme_constant_override("outline_size", 12)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(toast_lbl)
	toast_lbl.anchor_left = 0.0;toast_lbl.anchor_right = 1.0;toast_lbl.anchor_top = 0.0
	toast_lbl.offset_top = 110
	toast_lbl.modulate.a = 0.0



func open_shop(on: bool) -> void :
	shop.visible = on
	shop_btn.visible = not on
	if on:
		action.emit("deselect")
		seeds.visible = false
		decrees.visible = false
		market.visible = false
		craft.visible = false
		refresh_shop()
		shop.modulate.a = 0.0
		create_tween().tween_property(shop, "modulate:a", 1.0, 0.15)
	refresh_decrees()


func refresh_shop() -> void :
	if not shop.visible:
		return
	for k: String in tab_btns:
		tab_btns[k].modulate = Color(1, 1, 1) if k == shop_tab else Color(0.8, 0.8, 0.8)
	for c in shop_cards.get_children():
		shop_cards.remove_child(c)
		c.queue_free()
	if shop_tab == "animal":

		shop_cards.add_child(_section("produtores", "Produtores", "Comem e dão produto"))
		for kind: String in D.ANIMAL_ORDER:

			if st.available(D.ITEMS[D.ANIMALS[kind]["home"]]):
				shop_cards.add_child(_animal_card(kind))
		shop_cards.add_child(_section("ajudantes", "Ajudantes", "Um de cada. Dão um efeito na fazenda toda"))
		for kind: String in D.HELPER_ORDER:
			shop_cards.add_child(_helper_card(kind))
	else:
		for kind: String in (D.BUILD_ORDER if shop_tab == "build" else D.DECOR_ORDER):
			if st.available(D.ITEMS[kind]):
				shop_cards.add_child(_card(kind))


func _card_base(id: String, title: String, tex: Texture2D) -> Array:
	var b: = Button.new()
	b.name = "card_" + id
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(158, 204)
	b.add_theme_stylebox_override("normal", sbox(Color(1, 1, 1), WOOD.darkened(0.2), 14))
	b.add_theme_stylebox_override("hover", sbox(Color(1, 1, 1), WOOD.darkened(0.2), 14))
	b.add_theme_stylebox_override("pressed", sbox(Color(0.9, 0.95, 0.85), GREEN.darkened(0.3), 14))
	b.add_theme_stylebox_override("disabled", sbox(Color(0.85, 0.84, 0.82), Color(0.5, 0.5, 0.5), 14))
	var v: = VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8;v.offset_right = -8;v.offset_top = 6;v.offset_bottom = -10
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var pic: = TextureRect.new()
	pic.texture = tex
	pic.custom_minimum_size = Vector2(0, 88)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pic)
	var nm: = label(title, 17, INK, 800)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size = Vector2(0, 46)
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nm.add_theme_constant_override("line_spacing", -6)
	v.add_child(nm)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.gui_input.connect(_card_input.bind(b))
	return [b, v]




var _card_scroll0: = 0
func _card_input(ev: InputEvent, b: Button, scroll: ScrollContainer = null) -> void :
	if scroll == null:
		scroll = shop_cards.get_parent() as ScrollContainer
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_card_scroll0 = scroll.scroll_horizontal
		elif abs(scroll.scroll_horizontal - _card_scroll0) > 8:
			b.set_block_signals(true)
			b.set_block_signals.call_deferred(false)


func _card(kind: String) -> Button:
	var def: Dictionary = D.ITEMS[kind]
	var parts: = _card_base(kind, def["name"], icons.get(kind))
	var b: Button = parts[0]
	var v: VBoxContainer = parts[1]
	var lim: int = st.limit(kind)
	var have: int = st.count(kind)
	var stored: int = st.stash.get(kind, 0)
	if stored > 0:
		v.add_child(cost_row({}))
		var sl: = label("Guardado: %d" % stored, 15, BLUE.darkened(0.2), 800)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sl)
	elif lim == 0:
		b.disabled = true
		var need: = 2
		for i in def["limit"].size():
			if def["limit"][i] > 0:
				need = i + 1
				break
		var ll: = label("Palácio nível %d" % need, 15, RED.darkened(0.2), 800)
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(ll)
	else:
		v.add_child(cost_row(def["cost"]))
		if lim > 0:
			var cl: = label("%d/%d" % [have, lim], 15, RED.darkened(0.1) if have >= lim else INK.lightened(0.3), 800)
			cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(cl)
			if have >= lim:
				b.disabled = true
	b.pressed.connect( func(): picked.emit(kind))
	return b


func _animal_card(kind: String) -> Button:
	var def: Dictionary = D.ANIMALS[kind]
	var parts: = _card_base(kind, def["name"], icons.get(kind))
	var b: Button = parts[0]
	var v: VBoxContainer = parts[1]
	v.add_child(cost_row(def["cost"]))
	var total: = 0
	var room: = 0
	for it: Dictionary in st.items.values():
		if it["kind"] == def["home"] and it["job"] == "":
			room += st.house_cap(it["id"])
	for a: Dictionary in st.animals:
		if a["kind"] == kind:
			total += 1
	var cl: = label("%d/%d" % [total, room], 15, RED.darkened(0.1) if total >= room else INK.lightened(0.3), 800)
	if room == 0:

		cl.text = "Falta: %s" % D.ITEMS[def["home"]]["name"]
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cl)
	b.pressed.connect( func(): picked.emit("animal:" + kind))
	return b


func _helper_card(kind: String) -> Button:
	var def: Dictionary = D.HELPERS[kind]
	var parts: = _card_base(kind, def["name"], icons.get(kind))
	var b: Button = parts[0]
	var v: VBoxContainer = parts[1]
	if st.helpers.has(kind):
		b.disabled = true
		var ol: = label("Na fazenda", 15, GREEN.darkened(0.3), 800)
		ol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(ol)
	elif def["level"] > st.palace_level():
		b.disabled = true
		var ll: = label("Palácio nível %d" % def["level"], 15, RED.darkened(0.2), 800)
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(ll)
	else:
		v.add_child(cost_row(def["cost"]))
	b.tooltip_text = def["desc"]
	b.pressed.connect( func(): picked.emit("helper:" + kind))
	return b



func _section(id: String, title: String, sub: String) -> Control:
	var p: = PanelContainer.new()
	p.name = "sec_" + id
	p.custom_minimum_size = Vector2(118, 204)
	p.add_theme_stylebox_override("panel", sbox(WOOD.lightened(0.55), WOOD.darkened(0.2), 14))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var v: = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var t: = label(title, 19, INK, 800)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s: = label(sub, 13, INK.lightened(0.25), 700)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size = Vector2(100, 0)
	s.add_theme_constant_override("line_spacing", -4)
	v.add_child(s)
	return p



func show_place(on: bool, hint: = "Arraste para posicionar") -> void :
	root.get_node("place").visible = on
	place_hint.text = hint
	if on:
		shop.visible = false
		ctx_bar.visible = false
	if on:
		seeds.visible = false
		decrees.visible = false
	shop_btn.visible = not on and not shop.visible
	refresh_decrees()



func show_ctx(title: String, info: String, buttons: Array) -> void :
	ctx_title.text = title
	ctx_info.text = info
	ctx_info.visible = info != ""
	for c in ctx_btns.get_children():
		ctx_btns.remove_child(c)
		c.queue_free()
	for b: Array in buttons:
		var btn: = button(b[1], b[2], 21)
		btn.name = "act_" + b[0]
		btn.disabled = b.size() > 3 and not b[3]
		btn.pressed.connect( func(): action.emit(b[0]))
		ctx_btns.add_child(btn)
	ctx_btns.visible = not buttons.is_empty()
	ctx_bar.visible = true
	_dock(ctx_bar)



func _dock(p: Control) -> void :
	var sz: = p.get_combined_minimum_size()
	p.anchor_left = 0.5;p.anchor_right = 0.5;p.anchor_top = 1.0;p.anchor_bottom = 1.0
	p.offset_left = - sz.x * 0.5
	p.offset_right = sz.x * 0.5
	p.offset_top = -14.0 - sz.y
	p.offset_bottom = -14.0


func hide_ctx() -> void :
	ctx_bar.visible = false
	shop_btn.visible = not shop.visible and not root.get_node("place").visible


func toast(text: String, bad: = true) -> void :
	toast_lbl.text = text
	toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.8) if bad else Color(0.9, 1.0, 0.85))
	if toast_tw:
		toast_tw.kill()
	toast_lbl.modulate.a = 1.0
	toast_lbl.scale = Vector2.ONE
	toast_lbl.pivot_offset = toast_lbl.size * 0.5
	toast_tw = create_tween()
	toast_tw.tween_property(toast_lbl, "scale", Vector2(1.12, 1.12), 0.08)
	toast_tw.tween_property(toast_lbl, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	toast_tw.tween_interval(1.4)
	toast_tw.tween_property(toast_lbl, "modulate:a", 0.0, 0.4)



func hit(pos: Vector2) -> bool:
	return _hit(root, pos)


func _hit(c: Control, pos: Vector2) -> bool:
	if not c.visible:
		return false
	if c.mouse_filter == Control.MOUSE_FILTER_STOP and c.get_global_rect().has_point(pos):
		return true
	for ch in c.get_children():
		if ch is Control and _hit(ch, pos):
			return true
	return false
