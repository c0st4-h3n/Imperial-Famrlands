extends "res://scripts/minigames/base.gd"






const INFO: = {"name": "Cozinha Corrida", "genre": "gerenciamento de tempo", "level": 4, "island": "", 
	"desc": "Os bichos estão com fome! Monte os pedidos com o que tem no estoque, antes que a paciência acabe.", 
	"cost": {"energia": 1}, "hint": "moedas e gorjetas"}

const TURN: = 90.0
const MAX_PER_ING: = 12
const MAX_BINS: = 8
const SLOTS: = 3
const QUEUE: = 2
const BURNERS: = 3
const PLATE_MAX: = 3
const AUTO_SPEED: = 2.0
const MAX_COINS: = 400


const ING: = {
	"tomate": {"name": "Tomate", "price": 4}, 
	"alface": {"name": "Alface", "price": 5}, 
	"repolho": {"name": "Repolho", "price": 6}, 
	"pao": {"name": "Pão", "price": 8}, 
	"queijo": {"name": "Queijo", "price": 12}, 
	"maca": {"name": "Maçã", "price": 5}, 
	"leite": {"name": "Leite", "price": 10}, 
	"milho": {"name": "Milho assado", "price": 6, "cook": 4.0, "burn": 9.0}, 
	"ovos": {"name": "Ovo frito", "price": 9, "cook": 3.0, "burn": 8.0}, 
	"graos": {"name": "Mingau", "price": 4, "cook": 5.0, "burn": 11.0}, 
	"batata": {"name": "Batata assada", "price": 7, "cook": 6.0, "burn": 12.0}, 
}
const ING_ORDER: = ["tomate", "alface", "repolho", "pao", "queijo", "maca", "leite", "milho", "ovos", "graos", "batata"]

const TIE: = ["tomate", "ovos", "pao", "milho", "queijo", "repolho", "graos", "alface", "maca", "batata", "leite"]



static func needs_fire(k: String) -> bool:
	return ING[k].has("cook")




static func pantry_from(res: Dictionary) -> Dictionary:
	var have: = []
	for k: String in ING_ORDER:
		var n: int = int(res.get(k, 0))
		if n > 0:
			have.append([k, n])
	have.sort_custom( func(a: Array, b: Array) -> bool: return a[1] > b[1] or (a[1] == b[1] and TIE.find(a[0]) < TIE.find(b[0])))
	var out: = {}
	for i in mini(have.size(), MAX_BINS):
		out[have[i][0]] = mini(int(have[i][1]), MAX_PER_ING)
	return out


static func count_of(items: Array) -> Dictionary:
	var c: = {}
	for k: String in items:
		c[k] = c.get(k, 0) + 1
	return c



static func can_make(free: Dictionary, items: Array) -> bool:
	var c: = count_of(items)
	for k: String in c:
		if int(free.get(k, 0)) < int(c[k]):
			return false
	return true



static func make_order(r: RandomNumberGenerator, free: Dictionary, max_items: int) -> Array:
	var keys: = []
	for k: String in free:
		if int(free[k]) > 0:
			keys.append(k)
	if keys.is_empty():
		return []
	keys.sort()
	for attempt in 16:
		var n: = r.randi_range(1, max_items)
		var items: = []
		for i in n:
			items.append(keys[r.randi() % keys.size()])
		if can_make(free, items):
			items.sort()
			return items
	return [keys[r.randi() % keys.size()]]


static func cook_state(k: String, t: float) -> String:
	if not needs_fire(k):
		return "pronto"
	if t < float(ING[k]["cook"]):
		return "cru"
	if t < float(ING[k]["burn"]):
		return "pronto"
	return "queimado"


static func same_dish(order: Array, plate: Array) -> bool:
	var a: = order.duplicate()
	var b: = plate.duplicate()
	a.sort()
	b.sort()
	return a == b



static func pay(order: Array, patience_frac: float) -> Dictionary:
	var coins: = 0
	for k: String in order:
		coins += int(ING[k]["price"])
	var tip: = int(round(coins * 0.6 * clampf(patience_frac, 0.0, 1.0)))
	return {"coins": coins, "tip": tip}



static func serve(order: Array, plate: Array, patience_frac: float) -> Dictionary:
	if plate.is_empty() or not same_dish(order, plate):
		return {"ok": false, "coins": 0, "tip": 0}
	var p: = pay(order, patience_frac)
	return {"ok": true, "coins": p["coins"], "tip": p["tip"]}



static func patience_tick(p: float, dt: float, at_counter: bool) -> float:
	return maxf(0.0, p - dt * (1.0 if at_counter else 0.3))


static func patience_for(elapsed: float) -> float:
	return maxf(22.0, 34.0 - elapsed * 0.14)


static func max_items_for(elapsed: float) -> int:
	if elapsed < 15.0:
		return 1
	if elapsed < 45.0:
		return 2
	return 3


static func rewards_for(coins: int) -> Dictionary:
	return {"moedas": mini(MAX_COINS, coins)}



const CRITTERS: = [
	{"name": "Galinha", "body": Color(1.0, 0.98, 0.94), "belly": Color(1, 1, 1), "ears": "crista", "snout": "bico"}, 
	{"name": "Porco", "body": Color(1.0, 0.68, 0.74), "belly": Color(1.0, 0.82, 0.86), "ears": "pontuda", "snout": "focinho"}, 
	{"name": "Vaca", "body": Color(0.98, 0.96, 0.92), "belly": Color(0.25, 0.2, 0.2), "ears": "chifre", "snout": "focinho"}, 
	{"name": "Coelho", "body": Color(0.93, 0.9, 0.86), "belly": Color(1, 1, 1), "ears": "longa", "snout": "nariz"}, 
	{"name": "Ovelha", "body": Color(0.99, 0.97, 0.93), "belly": Color(0.3, 0.25, 0.28), "ears": "lateral", "snout": "nariz"}, 
	{"name": "Pato", "body": Color(1.0, 0.93, 0.45), "belly": Color(1.0, 0.98, 0.75), "ears": "", "snout": "bico"}, 
	{"name": "Gato", "body": Color(0.96, 0.62, 0.24), "belly": Color(1, 0.97, 0.92), "ears": "pontuda", "snout": "nariz"}, 
	{"name": "Cachorro", "body": Color(0.85, 0.6, 0.34), "belly": Color(0.99, 0.96, 0.9), "ears": "caida", "snout": "nariz"}, 
	{"name": "Peru", "body": Color(0.55, 0.38, 0.28), "belly": Color(0.75, 0.5, 0.3), "ears": "crista", "snout": "bico"}, 
]
const INK: = Color(0.2, 0.1, 0.07)
const SPR = preload("res://scripts/minigames/sprites.gd")
# cliente -> índice dos sprites IA cli_<i>_<0 normal | 1 impaciente | 2 bravo>
const CLI_IA: = {"Galinha": 0, "Porco": 1, "Vaca": 2, "Coelho": 3, "Ovelha": 4, "Pato": 5, "Gato": 6, "Cachorro": 7, "Peru": 8}
const SLOT_X: = [410.0, 650.0, 890.0]
const QUEUE_X: = [1080.0, 1190.0]
const FEET_Y: = 292.0
const CRIT_S: = 1.5

var canvas: Control
var wall_l: Control
var font: Font
var stock: = {}
var start_stock: = {}
var bins: Array = []
var customers: Array = []
var burners: Array = []
var plate: Array = []
var time_left: = TURN
var elapsed: = 0.0
var coins: = 0
var tips: = 0
var served: = 0
var angry: = 0
var wasted: = 0
var spawn_t: = 0.5
var next_id: = 1
var no_more: = false
var phase: = "abrindo"
var phase_t: = 0.0
var popups: Array = []
var anim_t: = 0.0
var speed: = 1.0
var auto: = false
var hand: = Vector2(-100, -100)
var hand_on: = false
var hand_press: = 0.0
var shake_bin: = ""
var shake_t: = 0.0


func build() -> void :
	font = L.font(800)
	stock = pantry_from(st.res if st != null else {})
	start_stock = stock.duplicate()
	bins = []
	for k: String in ING_ORDER:
		if stock.has(k):
			bins.append(k)
	for i in BURNERS:
		burners.append({"k": "", "t": 0.0})
	canvas = Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.draw.connect(_paint)
	canvas.gui_input.connect(_input)
	wall_l = add_layer(_wall)
	body.add_child(canvas)
	if bins.is_empty():
		phase = "vazia"
	set_process(true)



func free_stock() -> Dictionary:
	var f: = stock.duplicate()
	for b: Dictionary in burners:
		if b["k"] != "" and cook_state(b["k"], b["t"]) != "queimado":
			f[b["k"]] = f.get(b["k"], 0) + 1
	for k: String in plate:
		f[k] = f.get(k, 0) + 1
	for c: Dictionary in customers:
		if c["state"] in ["fila", "espera"]:
			for k: String in c["order"]:
				f[k] = f.get(k, 0) - 1
	return f


func _process(d: float) -> void :
	anim_t += d
	hand_press = maxf(0.0, hand_press - d)
	shake_t = maxf(0.0, shake_t - d)
	for p: Dictionary in popups:
		p["t"] += d
	popups = popups.filter( func(p: Dictionary) -> bool: return p["t"] < 1.2)
	var dt: = d * speed
	phase_t += d
	if not done:
		match phase:
			"abrindo":
				if phase_t > 1.4:
					phase = "aberto"
					phase_t = 0.0
			"aberto":
				_tick(dt)
			"fim":
				if phase_t > 1.8:
					_end()
			"vazia":
				if phase_t > 3.5:
					finish(false, {}, 0)
	_walk(d)
	canvas.queue_redraw()


func _tick(dt: float) -> void :
	time_left -= dt
	elapsed += dt
	for b: Dictionary in burners:
		if b["k"] != "":
			b["t"] += dt

	var waiting: = 0
	for c: Dictionary in customers:
		if c["state"] in ["fila", "espera"]:
			waiting += 1
	spawn_t -= dt
	if spawn_t <= 0.0 and waiting < SLOTS + QUEUE and time_left > 8.0:
		var order: = make_order(rng, free_stock(), max_items_for(elapsed))
		if order.is_empty() or not can_make(free_stock(), order):
			no_more = true
		else:
			var pm: = patience_for(elapsed)
			customers.append({"kind": rng.randi() % CRITTERS.size(), "order": order, "pat": pm, "pat_max": pm, 
				"state": "fila", "x": 1380.0, "slot": -1, "t": 0.0, "id": next_id, "bob": rng.randf() * 6.0})
			next_id += 1
		spawn_t = rng.randf_range(4.0, 7.0) if elapsed > 10.0 else 2.5

	for c: Dictionary in customers:
		if c["state"] == "fila" or c["state"] == "espera":
			var at_counter: bool = c["slot"] >= 0 and absf(c["x"] - SLOT_X[c["slot"]]) < 4.0
			c["state"] = "espera" if at_counter else "fila"
			c["pat"] = patience_tick(c["pat"], dt, at_counter)
			if c["pat"] <= 0.0:
				_leave(c, false)
				_pop("Cansei!", Vector2(c["x"], 150), Ui.RED)

	var used: = []
	for c: Dictionary in customers:
		if c["state"] in ["fila", "espera"] and c["slot"] >= 0:
			used.append(c["slot"])
	for c: Dictionary in customers:
		if c["state"] == "fila" and c["slot"] < 0:
			for s in SLOTS:
				if not s in used:
					c["slot"] = s
					used.append(s)
					break
	var present: = 0
	for c: Dictionary in customers:
		if c["state"] in ["fila", "espera"]:
			present += 1
	if time_left <= 0.0 or (no_more and present == 0):
		time_left = maxf(time_left, 0.0)
		phase = "fim"
		phase_t = 0.0



func _walk(d: float) -> void :
	var qi: = 0
	for c: Dictionary in customers:
		c["t"] += d
		var target: float
		if c["state"] in ["feliz", "bravo"]:
			target = -160.0
		elif c["slot"] >= 0:
			target = SLOT_X[c["slot"]]
		else:
			target = QUEUE_X[mini(qi, QUEUE - 1)] + maxf(0, qi - QUEUE + 1) * 60.0
			qi += 1
		var sp: = 330.0 * d * (speed if auto else 1.0)
		c["x"] = move_toward(c["x"], target, sp)
	customers = customers.filter( func(c: Dictionary) -> bool: return c["x"] > -150.0)


func _leave(c: Dictionary, happy: bool) -> void :
	c["state"] = "feliz" if happy else "bravo"
	c["slot"] = -1
	c["t"] = 0.0
	if not happy:
		angry += 1


func _end() -> void :
	var total: = coins + tips
	finish(served > 0, rewards_for(total), total)


func _pop(text: String, pos: Vector2, col: Color) -> void :
	popups.append({"text": text, "pos": pos, "t": 0.0, "col": col})



func bin_rect(i: int) -> Rect2:
	return Rect2(Vector2(826 + (i % 4) * 110, 350 + (i / 4) * 144), Vector2(102, 134))


func burner_pos(i: int) -> Vector2:
	return Vector2(90 + i * 120, 418)


const PLATE_C: = Vector2(640, 470)
const PLATE_R: = 92.0
const TRASH_C: = Vector2(450, 560)


func plate_spot(i: int, n: int) -> Vector2:
	if n == 1:
		return PLATE_C
	var a: = - PI * 0.5 + TAU * i / n + (PI / 6.0 if n == 3 else 0.0)
	return PLATE_C + Vector2(cos(a), sin(a)) * 40.0


func customer_at(pos: Vector2) -> Dictionary:
	for c: Dictionary in customers:
		if c["state"] == "espera" and Rect2(c["x"] - 105, 10, 210, 290).has_point(pos):
			return c
	return {}



func _input(ev: InputEvent) -> void :
	if done or auto:
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		tap(ev.position)


func tap(pos: Vector2) -> void :
	if phase != "aberto":
		return
	for i in bins.size():
		if bin_rect(i).has_point(pos):
			tap_bin(bins[i])
			return
	for i in BURNERS:
		if burner_pos(i).distance_to(pos) < 60.0:
			tap_burner(i)
			return
	if TRASH_C.distance_to(pos) < 40.0:
		if not plate.is_empty():
			wasted += plate.size()
			plate.clear()
			_pop("Lixo!", TRASH_C + Vector2(0, -40), INK)
		return
	var c: = customer_at(pos)
	if not c.is_empty():
		deliver(c)


func tap_bin(k: String) -> bool:
	if int(stock.get(k, 0)) <= 0:
		_pop("Acabou!", _bin_center(k), Ui.RED)
		_shake(k)
		return false
	if needs_fire(k):
		for b: Dictionary in burners:
			if b["k"] == "":
				b["k"] = k
				b["t"] = 0.0
				stock[k] -= 1
				return true
		_pop("Fogão cheio!", Vector2(210, 350), Ui.RED)
		_shake(k)
		return false
	if plate.size() >= PLATE_MAX:
		_pop("Prato cheio!", PLATE_C + Vector2(0, -110), Ui.RED)
		_shake(k)
		return false
	stock[k] -= 1
	plate.append(k)
	return true


func tap_burner(i: int) -> void :
	var b: Dictionary = burners[i]
	if b["k"] == "":
		return
	var s: = cook_state(b["k"], b["t"])
	if s == "cru":
		_pop("Ainda cru!", burner_pos(i) + Vector2(0, -60), INK)
	elif s == "queimado":
		_pop("Queimou!", burner_pos(i) + Vector2(0, -60), Ui.RED)
		wasted += 1
		b["k"] = ""
	elif plate.size() >= PLATE_MAX:
		_pop("Prato cheio!", PLATE_C + Vector2(0, -110), Ui.RED)
	else:
		plate.append(b["k"])
		b["k"] = ""


func deliver(c: Dictionary) -> void :
	if plate.is_empty():
		_pop("Monte o prato!", Vector2(c["x"], 150), INK)
		return
	var r: = serve(c["order"], plate, c["pat"] / c["pat_max"])
	plate.clear()
	if r["ok"]:
		coins += r["coins"]
		tips += r["tip"]
		served += 1
		_pop("+%d" % (r["coins"] + r["tip"]), Vector2(c["x"], 140), Ui.GOLD)
		_leave(c, true)
	else:
		_pop("Não pedi isso!", Vector2(c["x"], 140), Ui.RED)
		_leave(c, false)


func _shake(k: String) -> void :
	shake_bin = k
	shake_t = 0.3


func _bin_center(k: String) -> Vector2:
	var i: = bins.find(k)
	return bin_rect(maxi(i, 0)).get_center()



func _txt(s: String, p: Vector2, size: int, col: Color, w: = -1.0, align: = HORIZONTAL_ALIGNMENT_LEFT, outline: = 0, ocol: = INK) -> void :
	if outline > 0:
		canvas.draw_string_outline(font, p, s, align, w, size, outline, ocol)
	canvas.draw_string(font, p, s, align, w, size, col)


func _paint() -> void :

	for c: Dictionary in customers:
		if c["state"] in ["feliz", "bravo"] or c["slot"] < 0:
			_customer(c)
	for c: Dictionary in customers:
		if c["state"] in ["fila", "espera"] and c["slot"] >= 0:
			_customer(c)
	_counter()
	for c: Dictionary in customers:
		if c["state"] == "espera":
			_balloon(c)
	_kitchen()
	_hud()
	for p: Dictionary in popups:
		var f: float = p["t"] / 1.2
		var pos: Vector2 = p["pos"] + Vector2(0, -40.0 * f)
		var col: Color = p["col"]
		_txt(p["text"], pos + Vector2(-150, 0), 26, Color(1, 1, 1, 1.0 - f * f), 300, HORIZONTAL_ALIGNMENT_CENTER, 8, Color(col.darkened(0.3), 1.0 - f * f))
	_banner()
	if hand_on:
		_hand(hand)


func _wall() -> void :
	var sz: = wall_l.size
	var wall: = Color(0.99, 0.86, 0.62)
	wall_l.draw_rect(Rect2(0, 0, sz.x, 300), wall)
	for x in range(0, int(sz.x), 56):
		wall_l.draw_rect(Rect2(x, 0, 28, 200), Color(1, 1, 1, 0.22))

	wall_l.draw_rect(Rect2(0, 196, sz.x, 104), Color(0.62, 0.38, 0.22))
	for x in range(0, int(sz.x), 64):
		wall_l.draw_line(Vector2(x, 200), Vector2(x, 300), Color(0.5, 0.3, 0.17), 3)
	wall_l.draw_line(Vector2(0, 198), Vector2(sz.x, 198), INK, 4)
	wall_l.draw_line(Vector2(0, 204), Vector2(sz.x, 204), Color(0.78, 0.52, 0.32), 3)

	var door: = Rect2(1068, 24, 176, 274)
	wall_l.draw_style_box(sbox_cached(Color(0.5, 0.3, 0.16), INK, 14, 4), door.grow(10))
	wall_l.draw_rect(door, Color(0.55, 0.82, 0.98))
	wall_l.draw_rect(Rect2(door.position.x, door.position.y + 170, door.size.x, 104), Color(0.47, 0.74, 0.33))
	wall_l.draw_circle(Vector2(door.position.x + 40, door.position.y + 44), 22, Color(1.0, 0.92, 0.45))
	_cloud(Vector2(door.position.x + 120, door.position.y + 70))

	for sx: float in [530.0, 770.0]:
		wall_l.draw_style_box(sbox_cached(Color(0.62, 0.38, 0.22), INK, 4, 2), Rect2(sx - 40, 150, 80, 10))
		for q in 3:
			var jc: = Vector2(sx - 24 + q * 24, 136)
			var jar: = Rect2(jc - Vector2(9, 12), Vector2(18, 24))
			wall_l.draw_rect(jar.grow(2), INK)
			wall_l.draw_rect(jar, [Color(1.0, 0.55, 0.3), Color(0.5, 0.8, 0.4), Color(0.95, 0.8, 0.3)][q])
			wall_l.draw_rect(Rect2(jar.position - Vector2(1, 4), Vector2(20, 5)), Color(0.85, 0.3, 0.25))


func _cloud(c: Vector2) -> void :
	for o in [Vector2(-20, 4), Vector2(0, -6), Vector2(22, 4)]:
		wall_l.draw_circle(c + o, 16, Color(1, 1, 1, 0.95))


func _customer(c: Dictionary) -> void :
	var an: Dictionary = CRITTERS[c["kind"]]
	var mood: = "normal"
	var frac: float = c["pat"] / c["pat_max"]
	if c["state"] == "feliz":
		mood = "feliz"
	elif c["state"] == "bravo":
		mood = "bravo"
	elif frac < 0.3:
		mood = "impaciente"
	var walking: bool = absf(c["x"] - c.get("last_x", c["x"])) > 0.05
	c["last_x"] = c["x"]
	var hop: = - absf(sin(c["t"] * 12.0)) * 10.0 if walking else sin(anim_t * 2.0 + c["bob"]) * 2.0
	var s: = CRIT_S * (0.86 if c["slot"] < 0 and c["state"] == "fila" else 1.0)
	var shake: = Vector2(sin(anim_t * 40.0) * 2.5, 0) if mood == "impaciente" and frac < 0.15 else Vector2.ZERO
	var base: = Vector2(c["x"], FEET_Y + hop) + shake
	critter(canvas, an, base, s, mood, anim_t + c["bob"])
	if mood == "bravo":
		for q in 2:
			var ph: = fmod(anim_t * 1.5 + q * 0.5, 1.0)
			canvas.draw_circle(base + Vector2(-30 + q * 60, -150 * s / CRIT_S - ph * 30), 8 + ph * 8, Color(1, 1, 1, 0.8 * (1.0 - ph)))
	elif mood == "feliz":
		for q in 2:
			var ph2: = fmod(anim_t * 1.2 + q * 0.5, 1.0)
			_heart(base + Vector2(-26 + q * 52, -150 - ph2 * 30), 9.0)


func _balloon(c: Dictionary) -> void :
	var order: Array = c["order"]
	var w: = 40.0 + order.size() * 52.0
	var r: = Rect2(c["x"] - w * 0.5, 10, w, 92)
	var tail: = PackedVector2Array([Vector2(c["x"] - 12, r.end.y - 4), Vector2(c["x"] + 14, r.end.y - 4), Vector2(c["x"] + 4, r.end.y + 20)])
	canvas.draw_colored_polygon(PackedVector2Array([tail[0] + Vector2(-3, 0), tail[1] + Vector2(3, 0), tail[2] + Vector2(0, 5)]), INK)
	canvas.draw_style_box(sbox_cached(Color(1, 1, 1), INK, 18, 3), r)
	canvas.draw_colored_polygon(tail, Color(1, 1, 1))
	for i in order.size():
		_food(order[i], Vector2(r.position.x + 46 + i * 52, r.position.y + 38), 0.95, true)

	var frac: float = c["pat"] / c["pat_max"]
	var bar: = Rect2(r.position.x + 14, r.position.y + 68, r.size.x - 28, 12)
	canvas.draw_rect(bar.grow(2), INK)
	canvas.draw_rect(bar, Color(0.88, 0.85, 0.8))
	var col: = Ui.GREEN if frac > 0.55 else (Ui.GOLD if frac > 0.28 else Ui.RED)
	canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), col)


func _counter() -> void :
	var sz: = canvas.size
	canvas.draw_rect(Rect2(0, 262, sz.x, 20), Color(0.86, 0.6, 0.36))
	canvas.draw_line(Vector2(0, 264), Vector2(sz.x, 264), Color(0.95, 0.75, 0.5), 3)
	canvas.draw_rect(Rect2(0, 282, sz.x, 40), Color(0.66, 0.42, 0.24))
	for x in range(0, int(sz.x), 90):
		canvas.draw_line(Vector2(x, 284), Vector2(x, 322), Color(0.52, 0.32, 0.18), 3)
	canvas.draw_line(Vector2(0, 260), Vector2(sz.x, 260), INK, 4)
	canvas.draw_line(Vector2(0, 282), Vector2(sz.x, 282), INK, 3)
	canvas.draw_line(Vector2(0, 322), Vector2(sz.x, 322), INK, 4)


func _kitchen() -> void :
	var sz: = canvas.size

	canvas.draw_rect(Rect2(0, 324, sz.x, sz.y - 324), Color(0.86, 0.93, 0.96))
	for y in range(324, int(sz.y), 40):
		for x in range(0, int(sz.x), 40):
			if (x / 40 + y / 40) % 2 == 0:
				canvas.draw_rect(Rect2(x, y, 40, 40), Color(0.78, 0.88, 0.93))
	_stove()

	var tc: = TRASH_C
	var lixo: = SPR.tex("cozinha", "lixo")
	if lixo != null:
		SPR.draw(canvas, lixo, tc + Vector2(0, 34), 72.0)
	var can: = PackedVector2Array([tc + Vector2(-24, -22), tc + Vector2(24, -22), tc + Vector2(19, 30), tc + Vector2(-19, 30)])
	if lixo == null:
		canvas.draw_colored_polygon(can, Color(0.45, 0.6, 0.55))
		can.append(can[0])
		canvas.draw_polyline(can, INK, 3)
		for q in 3:
			canvas.draw_line(tc + Vector2(-10 + q * 10, -14), tc + Vector2(-8 + q * 8, 24), Color(0.35, 0.48, 0.44), 3)
		canvas.draw_style_box(sbox_cached(Color(0.52, 0.68, 0.62), INK, 6, 3), Rect2(tc + Vector2(-30, -34), Vector2(60, 12)))
	_txt("Lixo", tc + Vector2(-40, 54), 16, INK, 80, HORIZONTAL_ALIGNMENT_CENTER)

	canvas.draw_style_box(sbox_cached(Color(0.78, 0.55, 0.32), INK, 26, 4), Rect2(500, 352, 280, 236))
	canvas.draw_circle(PLATE_C + Vector2(4, 8), PLATE_R + 4, Color(0, 0, 0, 0.18))
	var prato: = SPR.tex("cozinha", "prato")
	if prato != null:
		SPR.draw_fit(canvas, prato, Rect2(PLATE_C - Vector2.ONE * (PLATE_R + 6), Vector2.ONE * (PLATE_R + 6) * 2.0))
	else:
		canvas.draw_circle(PLATE_C, PLATE_R + 3, INK)
		canvas.draw_circle(PLATE_C, PLATE_R, Color(1, 1, 1))
		canvas.draw_arc(PLATE_C, PLATE_R - 10, 0, TAU, 48, Color(0.35, 0.6, 0.9), 4)
		canvas.draw_arc(PLATE_C, PLATE_R - 30, PI * 1.1, PI * 1.5, 12, Color(0.9, 0.95, 1.0), 4)
	for i in plate.size():
		_food(plate[i], plate_spot(i, plate.size()), 1.15, true)
	_txt("Prato", Vector2(500, 612), 18, INK, 280, HORIZONTAL_ALIGNMENT_CENTER)

	for i in bins.size():
		var k: String = bins[i]
		var r: = bin_rect(i)
		if shake_t > 0.0 and k == shake_bin:
			r.position.x += sin(shake_t * 60.0) * 4.0
		var n: int = stock.get(k, 0)
		canvas.draw_style_box(sbox_cached(Color(0.8, 0.58, 0.34), INK, 12, 3), r)
		canvas.draw_rect(Rect2(r.position + Vector2(8, 10), Vector2(r.size.x - 16, 70)), Color(0.55, 0.35, 0.2))

		var shown: = mini(n, 3)
		for q in shown:
			_food(k, r.position + Vector2(r.size.x * 0.5 + (q - (shown - 1) * 0.5) * 18, 52 - (q % 2) * 6), 0.9, false)
		if n <= 0:
			canvas.draw_rect(Rect2(r.position + Vector2(8, 10), Vector2(r.size.x - 16, 70)), Color(0.2, 0.2, 0.2, 0.35))
		canvas.draw_line(r.position + Vector2(6, 84), r.position + Vector2(r.size.x - 6, 84), INK, 3)
		var nm: String = ING[k]["name"].split(" ")[0] if not needs_fire(k) else D.RES_NAME.get(k, k)
		_txt(nm, r.position + Vector2(0, 106), 16 if nm.length() < 9 else 14, Color(1, 1, 1), r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 5, INK)
		var bc: = Ui.RED if n == 0 else INK
		_txt("x%d" % n, r.position + Vector2(0, 127), 17, Ui.GOLD if n > 0 else Color(1, 0.6, 0.55), r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 5, bc)
		if needs_fire(k):
			_flame(r.position + Vector2(r.size.x - 16, 22), 0.7)


func _stove() -> void :
	var r: = Rect2(20, 346, 380, 290)
	canvas.draw_style_box(sbox_cached(Color(0.86, 0.3, 0.25), INK, 18, 4), r)
	canvas.draw_rect(Rect2(r.position + Vector2(10, 10), Vector2(r.size.x - 20, 130)), Color(0.22, 0.22, 0.26))

	for i in BURNERS:
		var kc: = Vector2(90 + i * 120, 510)
		canvas.draw_circle(kc, 15, INK)
		canvas.draw_circle(kc, 12, Color(0.95, 0.92, 0.85))
		var on: bool = burners[i]["k"] != ""
		var ang: = - PI * 0.5 + (0.8 if on else 0.0)
		canvas.draw_line(kc, kc + Vector2(cos(ang), sin(ang)) * 10, INK, 3)

	var door: = Rect2(46, 540, 328, 84)
	canvas.draw_style_box(sbox_cached(Color(0.75, 0.24, 0.2), INK, 10, 3), door)
	canvas.draw_rect(Rect2(door.position + Vector2(40, 22), Vector2(door.size.x - 80, 44)), Color(0.25, 0.15, 0.12))
	canvas.draw_rect(Rect2(door.position + Vector2(50, 28), Vector2(60, 10)), Color(1, 1, 1, 0.25))
	canvas.draw_line(door.position + Vector2(60, 12), door.position + Vector2(door.size.x - 60, 12), Color(0.9, 0.88, 0.85), 5)
	for i in BURNERS:
		_pan(i)


func _pan(i: int) -> void :
	var c: = burner_pos(i)
	var b: Dictionary = burners[i]
	var on: bool = b["k"] != ""
	canvas.draw_arc(c, 44, 0, TAU, 32, Color(0.45, 0.45, 0.5), 4)
	if on:
		for q in 8:
			var a: = TAU * q / 8.0 + anim_t * 0.6
			_flame(c + Vector2(cos(a), sin(a)) * 44, 0.45 + 0.1 * sin(anim_t * 12.0 + q))

	var pan: = SPR.tex("cozinha", "panela")
	if pan != null:
		var ps: = pan.get_size()
		canvas.draw_texture_rect(pan, Rect2(c.x - 48, c.y - 48, 96, 96 * ps.y / ps.x), false)
	else:
		canvas.draw_line(c + Vector2(0, 40), c + Vector2(0, 64), INK, 12)
		canvas.draw_line(c + Vector2(0, 42), c + Vector2(0, 62), Color(0.4, 0.28, 0.18), 7)
		canvas.draw_circle(c, 43, INK)
		canvas.draw_circle(c, 39, Color(0.32, 0.33, 0.38))
		canvas.draw_circle(c, 31, Color(0.24, 0.25, 0.29))
		canvas.draw_arc(c, 35, PI * 1.1, PI * 1.5, 10, Color(1, 1, 1, 0.3), 3)
	if not on:
		return
	var k: String = b["k"]
	var t: float = b["t"]
	var s: = cook_state(k, t)
	var cook: float = ING[k]["cook"]
	var burn: float = ING[k]["burn"]
	_food(k, c, 1.1, s != "cru", s == "queimado", clampf(t / cook, 0.0, 1.0))

	var ring: = 48.0
	if s == "cru":
		canvas.draw_arc(c, ring, - PI * 0.5, - PI * 0.5 + TAU * t / cook, 32, Ui.GREEN, 6)
	elif s == "pronto":
		canvas.draw_arc(c, ring, 0, TAU, 32, Ui.GREEN, 6)
		canvas.draw_arc(c, ring, - PI * 0.5, - PI * 0.5 + TAU * (t - cook) / (burn - cook), 32, Ui.RED, 6)
		if fmod(anim_t, 0.6) < 0.4:
			_txt("Pronto!", c + Vector2(-60, -50), 18, Color(1, 1, 1), 120, HORIZONTAL_ALIGNMENT_CENTER, 6, Ui.GREEN.darkened(0.4))
	else:
		for q in 3:
			var ph: = fmod(anim_t * 1.3 + q * 0.33, 1.0)
			canvas.draw_circle(c + Vector2(-14 + q * 14, -20 - ph * 50), 7 + ph * 10, Color(0.25, 0.25, 0.25, 0.7 * (1.0 - ph)))


func _flame(c: Vector2, s: float) -> void :
	var outer: = PackedVector2Array([c + Vector2(-9, 4) * s, c + Vector2(0, -18) * s, c + Vector2(9, 4) * s, c + Vector2(0, 10) * s])
	canvas.draw_colored_polygon(outer, Color(1.0, 0.45, 0.1))
	var inner: = PackedVector2Array([c + Vector2(-4, 4) * s, c + Vector2(0, -8) * s, c + Vector2(4, 4) * s, c + Vector2(0, 7) * s])
	canvas.draw_colored_polygon(inner, Color(1.0, 0.9, 0.3))


func _hud() -> void :

	var c: = Vector2(88, 94)
	var frac: = clampf(time_left / TURN, 0.0, 1.0)
	canvas.draw_circle(c + Vector2(4, 6), 74, Color(0, 0, 0, 0.2))
	canvas.draw_circle(c, 74, INK)
	canvas.draw_circle(c, 69, Color(1, 0.98, 0.92))
	var col: = Ui.GREEN if frac > 0.4 else (Ui.GOLD if frac > 0.18 else Ui.RED)
	if frac > 0.0:
		var pts: = PackedVector2Array([c])
		var n: = 40
		for i in n + 1:
			var a: = - PI * 0.5 + TAU * frac * i / n
			pts.append(c + Vector2(cos(a), sin(a)) * 60)
		canvas.draw_colored_polygon(pts, Color(col, 0.85))
	for i in 12:
		var a2: = TAU * i / 12.0
		canvas.draw_line(c + Vector2(cos(a2), sin(a2)) * 62, c + Vector2(cos(a2), sin(a2)) * 68, INK, 3)
	var ha: = - PI * 0.5 + TAU * frac
	canvas.draw_line(c, c + Vector2(cos(ha), sin(ha)) * 54, INK, 5)
	canvas.draw_circle(c, 7, INK)
	var secs: = int(ceil(time_left))
	_txt("%d:%02d" % [secs / 60, secs % 60], c + Vector2(-60, 108), 30, Color(1, 1, 1), 120, HORIZONTAL_ALIGNMENT_CENTER, 8, INK)

	canvas.draw_style_box(sbox_cached(Ui.PAPER, INK, 16, 3), Rect2(172, 12, 104, 140))
	var coin_c: = Vector2(224, 42)
	canvas.draw_circle(coin_c, 18, INK)
	canvas.draw_circle(coin_c, 15, Ui.GOLD)
	canvas.draw_circle(coin_c, 9, Ui.GOLD.darkened(0.15))
	_txt(str(coins + tips), coin_c + Vector2(-40, 50), 26, Color(1, 1, 1), 80, HORIZONTAL_ALIGNMENT_CENTER, 7, INK)
	_txt("%d servidos" % served, coin_c + Vector2(-50, 78), 15, Ui.GREEN.darkened(0.35), 100, HORIZONTAL_ALIGNMENT_CENTER)
	_txt("%d bravos" % angry, coin_c + Vector2(-50, 98), 15, Ui.RED.darkened(0.2), 100, HORIZONTAL_ALIGNMENT_CENTER)
	if speed > 1.0:
		_txt("x%d" % int(speed), c + Vector2(48, -50), 18, Color(1, 1, 1), -1, HORIZONTAL_ALIGNMENT_LEFT, 5, INK)


func _banner() -> void :
	var text: = ""
	var col: = Ui.GREEN
	match phase:
		"abrindo":
			text = "Cozinha aberta!"
		"fim":
			text = "Fim do turno! %d servidos" % served if time_left <= 0.0 else "Acabou a despensa! %d servidos" % served
			col = Ui.GOLD.darkened(0.2)
		"vazia":
			text = "Despensa vazia: colha e produza antes!"
			col = Ui.RED
	if text == "":
		return
	var size: = 36
	var w: = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 60
	var pop: = minf(1.0, phase_t * 5.0 + 0.3)
	var c: = Vector2(canvas.size.x * 0.5, 250)
	var r: = Rect2(c - Vector2(w, 76) * 0.5 * pop, Vector2(w, 76) * pop)
	canvas.draw_style_box(sbox_cached(col, col.darkened(0.5), 22, 4), r)
	if pop >= 1.0:
		_txt(text, Vector2(r.position.x, r.get_center().y + 13), size, Color(1, 1, 1), r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 8, col.darkened(0.6))


func _heart(c: Vector2, r: float) -> void :
	var col: = Color(0.95, 0.3, 0.4)
	canvas.draw_circle(c + Vector2( - r * 0.5, 0), r * 0.62, col)
	canvas.draw_circle(c + Vector2(r * 0.5, 0), r * 0.62, col)
	canvas.draw_colored_polygon(PackedVector2Array([c + Vector2( - r * 1.08, r * 0.2), c + Vector2(r * 1.08, r * 0.2), c + Vector2(0, r * 1.3)]), col)


func _hand(p: Vector2) -> void :
	var press: = hand_press > 0.0
	var o: = p + Vector2(4, 6) * (0.6 if press else 1.0)
	var skin: = Color(1.0, 0.86, 0.72)
	var pts: = PackedVector2Array([o, o + Vector2(10, 0), o + Vector2(12, 24), o + Vector2(34, 28), o + Vector2(36, 54), o + Vector2(8, 58), o + Vector2(-4, 34)])
	canvas.draw_colored_polygon(pts, skin)
	pts.append(o)
	canvas.draw_polyline(pts, INK, 3)
	if press:
		canvas.draw_arc(p, 20, 0, TAU, 24, Color(1, 1, 1, 0.8), 3)



func _food(k: String, c: Vector2, s: float, cooked: bool, burnt: = false, heat: = 0.0) -> void :
	var cv: = canvas
	var fire: = ING.has(k) and needs_fire(k)
	var sp: = SPR.tex("cozinha", "queimado" if burnt else (k + "_ok" if cooked and fire else k))
	if sp != null:
		# cru esquentando na frigideira: escurece aos poucos
		var hm: = 1.0 - (heat * 0.25 if fire and not cooked and not burnt else 0.0)
		SPR.draw_fit(cv, sp, Rect2(c - Vector2(21, 21) * s, Vector2(42, 42) * s), Color(hm, hm * 0.97, hm * 0.94))
		return
	if burnt:
		_blob(c, Vector2(17, 13) * s, Color(0.16, 0.13, 0.12))
		cv.draw_circle(c + Vector2(-5, -3) * s, 3 * s, Color(0.35, 0.3, 0.28))
		return
	match k:
		"tomate":
			_blob(c, Vector2(16, 14) * s, Color(0.93, 0.2, 0.15))
			for q in 5:
				var a: = TAU * q / 5.0 - PI * 0.5
				cv.draw_line(c + Vector2(0, -12) * s, c + Vector2(0, -12) * s + Vector2(cos(a), sin(a) * 0.6) * 8 * s, Color(0.2, 0.6, 0.2), 3 * s)
			_shine(c, s)
		"alface":
			for q in 5:
				var a2: = TAU * q / 5.0
				_blob(c + Vector2(cos(a2), sin(a2)) * 7 * s, Vector2(10, 9) * s, Color(0.55, 0.85, 0.3).darkened(q * 0.04))
			cv.draw_circle(c, 7 * s, Color(0.75, 0.95, 0.5))
		"repolho":
			_blob(c, Vector2(17, 16) * s, Color(0.4, 0.72, 0.3))
			cv.draw_arc(c + Vector2(-6, 0) * s, 12 * s, -1.0, 1.0, 8, Color(0.75, 0.92, 0.55), 2.5 * s)
			cv.draw_arc(c + Vector2(6, 0) * s, 12 * s, PI - 1.0, PI + 1.0, 8, Color(0.75, 0.92, 0.55), 2.5 * s)
			cv.draw_line(c + Vector2(0, -12) * s, c + Vector2(0, 12) * s, Color(0.75, 0.92, 0.55), 2.5 * s)
		"pao":
			_blob(c, Vector2(20, 13) * s, Color(0.88, 0.62, 0.3))
			for q in 3:
				cv.draw_line(c + Vector2(-10 + q * 9, -8) * s, c + Vector2(-5 + q * 9, 2) * s, Color(1.0, 0.85, 0.55), 3 * s)
		"queijo":
			var tri: = PackedVector2Array([c + Vector2(-18, 10) * s, c + Vector2(18, 10) * s, c + Vector2(12, -12) * s])
			var o2: = PackedVector2Array([c + Vector2(-22, 12.5) * s, c + Vector2(21, 12.5) * s, c + Vector2(13.5, -16) * s])
			cv.draw_colored_polygon(o2, INK)
			cv.draw_colored_polygon(tri, Color(1.0, 0.85, 0.3))
			cv.draw_circle(c + Vector2(4, 2) * s, 3.5 * s, Color(0.9, 0.68, 0.15))
			cv.draw_circle(c + Vector2(-6, 6) * s, 2.5 * s, Color(0.9, 0.68, 0.15))
			cv.draw_circle(c + Vector2(10, -4) * s, 2.2 * s, Color(0.9, 0.68, 0.15))
		"maca":
			_blob(c + Vector2(0, 2) * s, Vector2(15, 14) * s, Color(0.88, 0.16, 0.2))
			cv.draw_line(c + Vector2(0, -10) * s, c + Vector2(2, -18) * s, Color(0.4, 0.25, 0.12), 3 * s)
			_blob(c + Vector2(8, -16) * s, Vector2(6, 3.5) * s, Color(0.35, 0.7, 0.25))
			_shine(c, s)
		"leite":
			var r: = Rect2(c + Vector2(-10, -16) * s, Vector2(20, 32) * s)
			cv.draw_rect(r.grow(2.5 * s), INK)
			cv.draw_rect(r, Color(1, 1, 1))
			cv.draw_rect(Rect2(r.position, Vector2(r.size.x, 7 * s)), Color(0.3, 0.55, 0.95))
			cv.draw_rect(Rect2(r.position + Vector2(0, 14 * s), Vector2(r.size.x, 8 * s)), Color(0.55, 0.78, 1.0))
		"milho":
			var husk: = Color(0.45, 0.75, 0.3)
			_blob(c + Vector2(-8, 4) * s, Vector2(7, 14) * s, husk)
			_blob(c + Vector2(8, 4) * s, Vector2(7, 14) * s, husk)
			var kc: = Color(1.0, 0.85, 0.2).lerp(Color(0.95, 0.65, 0.15), heat if not cooked else 1.0)
			_blob(c + Vector2(0, -2) * s, Vector2(9, 17) * s, kc)
			for q in 4:
				cv.draw_line(c + Vector2(-6, -12 + q * 6) * s, c + Vector2(6, -12 + q * 6) * s, kc.darkened(0.2), 1.5 * s)
			if cooked:
				cv.draw_line(c + Vector2(-5, -8) * s, c + Vector2(4, -2) * s, Color(0.45, 0.25, 0.1), 3 * s)
				cv.draw_line(c + Vector2(-5, 4) * s, c + Vector2(4, 10) * s, Color(0.45, 0.25, 0.1), 3 * s)
		"ovos":
			if cooked:
				var pts: = PackedVector2Array()
				for q in 14:
					var a3: = TAU * q / 14.0
					pts.append(c + Vector2(cos(a3), sin(a3)) * (17.0 + sin(q * 2.3) * 3.0) * s)
				var outl: = PackedVector2Array()
				for p: Vector2 in pts:
					outl.append(c + (p - c) * 1.15)
				cv.draw_colored_polygon(outl, INK)
				cv.draw_colored_polygon(pts, Color(1, 1, 1))
				_blob(c + Vector2(2, -1) * s, Vector2(7, 7) * s, Color(1.0, 0.72, 0.1))
			else:
				_blob(c, Vector2(11, 15) * s, Color(1.0, 0.97, 0.9).lerp(Color(1, 1, 1), heat))
				_shine(c, s * 0.8)
		"graos":
			if cooked:
				_blob(c + Vector2(0, 4) * s, Vector2(19, 11) * s, Color(0.55, 0.35, 0.2))
				_blob(c + Vector2(0, -1) * s, Vector2(15, 6) * s, Color(1.0, 0.95, 0.8))
				cv.draw_circle(c + Vector2(4, -2) * s, 2.5 * s, Color(0.85, 0.55, 0.25))
				cv.draw_circle(c + Vector2(-5, -1) * s, 2 * s, Color(0.85, 0.55, 0.25))
			else:
				_blob(c + Vector2(0, 3) * s, Vector2(15, 13) * s, Color(0.85, 0.72, 0.5))
				cv.draw_line(c + Vector2(-8, -9) * s, c + Vector2(8, -9) * s, INK, 3 * s)
				for q in 5:
					cv.draw_circle(c + Vector2(-8 + q * 4, -12 - (q % 2) * 2) * s, 2.5 * s, Color(1.0, 0.82, 0.35))
		"batata":
			_blob(c, Vector2(17, 12) * s, Color(0.72, 0.5, 0.3).lerp(Color(0.62, 0.38, 0.2), heat if not cooked else 1.0))
			cv.draw_circle(c + Vector2(-6, -3) * s, 2 * s, Color(0.5, 0.33, 0.18))
			cv.draw_circle(c + Vector2(7, 2) * s, 2 * s, Color(0.5, 0.33, 0.18))
			if cooked:
				cv.draw_line(c + Vector2(-9, 0) * s, c + Vector2(9, 0) * s, Color(1.0, 0.95, 0.75), 5 * s)
				cv.draw_rect(Rect2(c + Vector2(-4, -6) * s, Vector2(8, 6) * s), Color(1.0, 0.88, 0.35))
		_:
			_blob(c, Vector2(14, 14) * s, Color(0.7, 0.7, 0.7))


func _blob(c: Vector2, rad: Vector2, col: Color) -> void :
	_oval(canvas, c, rad, col, INK)


func _shine(c: Vector2, s: float) -> void :
	canvas.draw_circle(c + Vector2(-5, -4) * s, 3.5 * s, Color(1, 1, 1, 0.7))


static func _oval(cv: CanvasItem, c: Vector2, rad: Vector2, fill: Color, line: Color) -> void :
	var pts: = PackedVector2Array()
	var outl: = PackedVector2Array()
	for i in 24:
		var a: = TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * rad.x, sin(a) * rad.y))
		outl.append(c + Vector2(cos(a) * (rad.x + 2.5), sin(a) * (rad.y + 2.5)))
	if line.a > 0.0:
		cv.draw_colored_polygon(outl, line)
	cv.draw_colored_polygon(pts, fill)


static func _ball_s(cv: CanvasItem, c: Vector2, r: float, col: Color) -> void :
	cv.draw_circle(c, r + 2.5, INK)
	cv.draw_circle(c, r, col)



static func critter(cv: CanvasItem, an: Dictionary, base: Vector2, s: float, mood: String, t: float) -> void :
	var idx: int = CLI_IA.get(an["name"], -1)
	if idx >= 0:
		var m: = 0
		var mod: = Color.WHITE
		if mood == "impaciente":
			m = 1
		elif mood == "bravo":
			# só o porco saiu bem na versão "bravo": os outros usam a impaciente avermelhada
			m = 2 if idx == 1 else 1
			mod = Color(1.0, 0.8, 0.78) if idx == 1 else Color(1.0, 0.68, 0.64)
		var sp: = SPR.tex("cozinha", "cli_%d_%d" % [idx, m])
		if sp != null:
			var sq: = 1.0 + sin(t * 2.2) * 0.02
			SPR.draw(cv, sp, base + Vector2(0, 2), 108.0 * s / sq, 1.0, mod)
			return
	var ink: = INK
	var bc: Color = an["body"]
	var belly: Color = an["belly"]
	if mood == "bravo":
		bc = bc.lerp(Color(1.0, 0.4, 0.35), 0.35)
	var body_c: = base + Vector2(0, -26) * s
	_oval(cv, body_c, Vector2(40, 28) * s, bc, ink)
	_oval(cv, body_c + Vector2(0, 6) * s, Vector2(24, 16) * s, belly if belly.v > 0.5 else bc.darkened(0.06), Color(0, 0, 0, 0))
	var hc: = base + Vector2(0, -66) * s
	var ears: String = an["ears"]
	if ears == "longa":
		for sx in [-1, 1]:
			_oval(cv, hc + Vector2(sx * 12, -34) * s, Vector2(8, 22) * s, bc, ink)
			_oval(cv, hc + Vector2(sx * 12, -32) * s, Vector2(4, 15) * s, Color(1.0, 0.7, 0.78), Color(0, 0, 0, 0))
	elif ears == "pontuda":
		for sx in [-1, 1]:
			var e: = PackedVector2Array([hc + Vector2(sx * 8, -20) * s, hc + Vector2(sx * 28, -36) * s, hc + Vector2(sx * 27, -8) * s])
			var eo: = PackedVector2Array([hc + Vector2(sx * 5, -22) * s, hc + Vector2(sx * 30, -41) * s, hc + Vector2(sx * 30, -5) * s])
			cv.draw_colored_polygon(eo, ink)
			cv.draw_colored_polygon(e, bc)
	elif ears == "chifre":
		for sx in [-1, 1]:
			cv.draw_line(hc + Vector2(sx * 14, -18) * s, hc + Vector2(sx * 22, -36) * s, ink, 9 * s)
			cv.draw_line(hc + Vector2(sx * 14, -18) * s, hc + Vector2(sx * 22, -36) * s, Color(0.98, 0.93, 0.8), 5 * s)
			_oval(cv, hc + Vector2(sx * 30, -10) * s, Vector2(11, 6) * s, bc, ink)
	elif ears == "lateral":
		for sx in [-1, 1]:
			_oval(cv, hc + Vector2(sx * 30, -6) * s, Vector2(12, 6) * s, belly, ink)
	elif ears == "caida":
		for sx in [-1, 1]:
			_oval(cv, hc + Vector2(sx * 28, 2) * s, Vector2(9, 18) * s, bc.darkened(0.3), ink)
	elif ears == "crista":
		for q in 3:
			_ball_s(cv, hc + Vector2(-8 + q * 8, -30 + absf(q - 1) * 4) * s, 7 * s, Color(0.95, 0.25, 0.2))
	_oval(cv, hc, Vector2(30, 27) * s, bc, ink)
	if ears == "lateral":
		_oval(cv, hc + Vector2(0, -6) * s, Vector2(20, 15) * s, belly, Color(0, 0, 0, 0))
	elif an["name"] == "Vaca":
		_oval(cv, hc + Vector2(-14, -14) * s, Vector2(10, 7) * s, belly, Color(0, 0, 0, 0))

	var sn: String = an["snout"]
	var mc: = hc + Vector2(0, 12) * s
	var open_m: = mood in ["bravo", "susto"]
	if sn == "bico":
		var bk: = PackedVector2Array([mc + Vector2(-10, -4) * s, mc + Vector2(10, -4) * s, mc + Vector2(0, (12 if open_m else 8)) * s])
		cv.draw_colored_polygon(bk, Color(1.0, 0.6, 0.15))
		cv.draw_polyline(PackedVector2Array([bk[0], bk[1], bk[2], bk[0]]), ink, 2.5)
	elif sn == "focinho":
		_oval(cv, mc, Vector2(14, 9) * s, bc.darkened(0.12), ink)
		_ball_s(cv, mc + Vector2(-5, 0) * s, 1.5 * s, ink)
		_ball_s(cv, mc + Vector2(5, 0) * s, 1.5 * s, ink)
	else:
		_oval(cv, mc + Vector2(0, -3) * s, Vector2(6, 4) * s, Color(1.0, 0.55, 0.65), ink)
	if mood == "feliz":
		cv.draw_arc(mc + Vector2(0, 6) * s, 8 * s, 0.3, PI - 0.3, 10, ink, 3)
	elif open_m:
		_oval(cv, mc + Vector2(0, 13) * s, Vector2(7, 6) * s, Color(0.45, 0.1, 0.1), ink)
	elif mood == "impaciente":
		cv.draw_line(mc + Vector2(-7, 11) * s, mc + Vector2(7, 9) * s, ink, 3)

	var big: = 1.2 if mood == "susto" else 1.0
	for sx in [-1, 1]:
		var ec: = hc + Vector2(sx * 12, -8) * s
		_ball_s(cv, ec, 11 * s * big, Color(1, 1, 1))
		var look: = Vector2(sin(t * 1.7 + sx) * 3.0, cos(t * 1.3) * 2.0) * s
		if mood in ["bravo", "impaciente"]:
			look = Vector2(0, 2) * s
		cv.draw_circle(ec + look, 5 * s * big, ink)
		cv.draw_circle(ec + look + Vector2(-2, -2) * s, 1.8 * s, Color(1, 1, 1))
		if mood in ["bravo", "impaciente"]:
			cv.draw_line(ec + Vector2( - sx * 12, -14) * s, ec + Vector2(sx * 6, -9) * s, ink, 4 * s)
	if mood in ["feliz", "bravo"]:
		for sx in [-1, 1]:
			_oval(cv, hc + Vector2(sx * 22, 8) * s, Vector2(6, 4) * s, Color(1.0, 0.4, 0.45, 0.7), Color(0, 0, 0, 0))



func _move_hand(to: Vector2) -> void :
	hand_on = true
	var from: = hand if hand.x > 0 else to + Vector2(80, 120)
	var steps: = 9
	for i in steps:
		hand = from.lerp(to, ease((i + 1) / float(steps), -2.0))
		await get_tree().process_frame
	hand_press = 0.2


func _auto_tap(pos: Vector2) -> void :
	await _move_hand(pos)
	tap(pos)
	await wait(0.08)


func _plate_ok_for(order: Array) -> bool:
	var need: = count_of(order)
	for k: String in plate:
		if int(need.get(k, 0)) <= 0:
			return false
		need[k] -= 1
	return true



func _auto_target() -> Dictionary:
	var best: = {}
	for c: Dictionary in customers:
		if c["state"] != "espera":
			continue
		var have: = stock.duplicate()
		for k: String in plate:
			have[k] = have.get(k, 0) + 1
		for b: Dictionary in burners:
			if b["k"] != "" and cook_state(b["k"], b["t"]) != "queimado":
				have[b["k"]] = have.get(b["k"], 0) + 1
		if not can_make(have, c["order"]):
			continue
		if best.is_empty() or c["pat"] < best["pat"]:
			best = c
	return best


func autoplay() -> void :
	auto = true
	speed = AUTO_SPEED
	while not done and phase != "aberto":
		if phase == "vazia" or phase == "fim":
			while not done:
				await get_tree().process_frame
			return
		await get_tree().process_frame
	while not done and phase == "aberto":
		var c: = _auto_target()
		if c.is_empty():
			await wait(0.15)
			continue
		var order: Array = c["order"]
		if not _plate_ok_for(order):
			await _auto_tap(TRASH_C)

		var need: = count_of(order)
		for k: String in plate:
			need[k] -= 1
		for b: Dictionary in burners:
			if b["k"] != "" and need.get(b["k"], 0) > 0 and cook_state(b["k"], b["t"]) != "queimado":
				need[b["k"]] -= 1
		var keys: = need.keys()
		keys.sort_custom( func(a: String, b: String) -> bool: return needs_fire(a) and not needs_fire(b))
		for k: String in keys:
			for q in int(need[k]):
				if done or phase != "aberto":
					break
				await _auto_tap(_bin_center(k))

		var guard: = 0.0
		while not done and phase == "aberto" and c["state"] == "espera" and not same_dish(order, plate) and guard < 15.0:
			var acted: = false
			for i in BURNERS:
				var b2: Dictionary = burners[i]
				if b2["k"] == "":
					continue
				var s: = cook_state(b2["k"], b2["t"])
				var want: bool = count_of(order).get(b2["k"], 0) > count_of(plate).get(b2["k"], 0)
				if s == "queimado" or (s == "pronto" and want):
					await _auto_tap(burner_pos(i))
					acted = true
			if not acted:

				var missing: = false
				var pc: = count_of(plate)
				for k2: String in count_of(order):
					var on_fire: = 0
					for b3: Dictionary in burners:
						if b3["k"] == k2 and cook_state(k2, b3["t"]) != "queimado":
							on_fire += 1
					if pc.get(k2, 0) + on_fire < count_of(order)[k2]:
						missing = true
				if missing:
					break
				await wait(0.1)
				guard += 0.1
		if not done and phase == "aberto" and c["state"] == "espera" and same_dish(order, plate):
			await _auto_tap(Vector2(c["x"], 200))
			await wait(0.2)
	hand_on = false
	while not done:
		await get_tree().process_frame
