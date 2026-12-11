extends "res://scripts/minigames/base.gd"















const INFO: = {"name": "Volta do Imperador", "genre": "tabuleiro de dados", "level": 2, "island": "", 
	"desc": "Dez rolagens de dois dados em volta da ilha. Colha, junte madeira e pedra, fuja do corvo.", 
	"cost": {"energia": 1}, "hint": "moedas, grãos, madeira e pedra"}

const RING: = 24
const SPR = preload("res://scripts/minigames/sprites.gd")
const MIP: = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
const ROLLS: = 10
const BOARD: = ["partida", "colheita", "castor", "corvo", "colheita", "festa", "pedreira", "mercado", 
	"colheita", "chuva", "decreto", "corvo", 
	"castor", "colheita", "pedreira", "mercado", "festa", "colheita", "corvo", "decreto", 
	"castor", "chuva", "pedreira", "colheita"]
const NAMES: = {"partida": "Partida", "colheita": "Colheita", "castor": "Castor", "pedreira": "Pedreira", 
	"corvo": "Corvo", "festa": "Festa", "chuva": "Chuva", "mercado": "Mercado", "decreto": "Decreto"}
const COLORS: = {"partida": Color(0.96, 0.93, 0.86), "colheita": Color(0.55, 0.8, 0.3), "castor": Color(0.32, 0.72, 0.7), 
	"pedreira": Color(0.66, 0.67, 0.73), "corvo": Color(0.56, 0.42, 0.74), "festa": Color(0.98, 0.56, 0.72), 
	"chuva": Color(0.5, 0.76, 0.98), "mercado": Color(0.98, 0.62, 0.26), "decreto": Color(0.99, 0.82, 0.3)}
const PRIZE: = {"colheita": {"graos": 10, "milho": 1}, "castor": {"madeira": 6}, "pedreira": {"pedra": 4}, 
	"partida": {"moedas": 10}}
const PASS_BONUS: = {"graos": 6}
const LAP_COINS: = 15
const CROW_CUT: = 0.3
const MARKET: = [{"moedas": 30}, {"graos": 24}, {"madeira": 14}, {"pedra": 9}, {"milho": 6}]
const DECREES: = [
	{"txt": "Tire 7 ou mais", "kind": "min", "n": 7, "prize": {"moedas": 40}}, 
	{"txt": "Tire 10 ou mais", "kind": "min", "n": 10, "prize": {"moedas": 60, "pedra": 8}}, 
	{"txt": "Tire dois dados iguais", "kind": "pair", "n": 0, "prize": {"madeira": 20, "pedra": 12}}, 
]
const KEYS: = ["moedas", "graos", "milho", "madeira", "pedra"]
const VALUE: = {"moedas": 1.0, "graos": 1.2, "milho": 4.0, "madeira": 2.0, "pedra": 3.0}
const CS: = 94.0
const PANEL: = Rect2(806, 20, 454, 604)



static func new_run() -> Dictionary:
	var t: = {}
	for k: String in KEYS:
		t[k] = 0
	return {"pos": 0, "left": ROLLS, "bonus": false, "festa": false, "doubled": false, "laps": 0, 
		"rolls": 0, "pending": "", "total": t}


static func roll2(r: RandomNumberGenerator) -> Array:
	return [r.randi_range(1, 6), r.randi_range(1, 6)]



static func move(pos: int, steps: int) -> Dictionary:
	return {"pos": (pos + steps) % RING, "passed": pos + steps >= RING}



static func sum_ways(s: int) -> int:
	if s < 2 or s > 12:
		return 0
	return 6 - absi(s - 7)


static func decree_ok(dec: Dictionary, dice: Array) -> bool:
	if dec["kind"] == "pair":
		return int(dice[0]) == int(dice[1])
	return int(dice[0]) + int(dice[1]) >= int(dec["n"])


static func decree_ways(dec: Dictionary) -> int:
	var w: = 0
	for a in range(1, 7):
		for b in range(1, 7):
			if decree_ok(dec, [a, b]):
				w += 1
	return w



static func add(run: Dictionary, prize: Dictionary, festa_ok: = true) -> Dictionary:
	var mult: = 1
	run["doubled"] = false
	if festa_ok and run["festa"] and not prize.is_empty():
		mult = 2
		run["festa"] = false
		run["doubled"] = true
	var t: Dictionary = run["total"]
	var got: = {}
	for k: String in prize:
		var n: int = int(prize[k]) * mult
		t[k] = int(t.get(k, 0)) + n
		got[k] = n
	return got



static func crow(run: Dictionary) -> Dictionary:
	var t: Dictionary = run["total"]
	var best: = ""
	var best_v: = 0.0
	for k: String in KEYS:
		var v: float = int(t[k]) * float(VALUE[k])
		if v > best_v:
			best_v = v
			best = k
	if best == "":
		return {}
	var have: int = t[best]
	var n: = clampi(ceili(have * CROW_CUT), 0, have)
	if n <= 0:
		return {}
	t[best] = have - n
	return {best: n}




static func do_roll(run: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var dice: = roll2(r)
	if run["bonus"]:
		run["bonus"] = false
	else:
		run["left"] = int(run["left"]) - 1
	run["rolls"] = int(run["rolls"]) + 1
	var from: int = run["pos"]
	var steps: int = int(dice[0]) + int(dice[1])
	var mv: = move(from, steps)
	run["pos"] = mv["pos"]
	var cell: String = BOARD[mv["pos"]]
	var ev: = {"dice": dice, "from": from, "steps": steps, "to": mv["pos"], "cell": cell, 
		"lap": {}, "got": {}, "lost": {}, "x2": false}
	if mv["passed"]:
		run["laps"] = int(run["laps"]) + 1
		var lp: Dictionary = PASS_BONUS.duplicate()
		lp["moedas"] = LAP_COINS * int(run["laps"])
		ev["lap"] = add(run, lp, false)
	match cell:
		"colheita", "castor", "pedreira", "partida":
			ev["got"] = add(run, PRIZE[cell])
			ev["x2"] = run["doubled"]
		"corvo":
			ev["lost"] = crow(run)
		"festa":
			run["festa"] = true
		"chuva":
			run["bonus"] = true
		"mercado":
			var i: = r.randi_range(0, MARKET.size() - 1)
			var j: = r.randi_range(0, MARKET.size() - 2)
			if j >= i:
				j += 1
			ev["offer"] = [MARKET[i], MARKET[j]]
			run["pending"] = "mercado"
		"decreto":
			ev["decree"] = DECREES[r.randi_range(0, DECREES.size() - 1)]
			run["pending"] = "decreto"
	return ev


static func pick(run: Dictionary, ev: Dictionary, i: int) -> Dictionary:
	run["pending"] = ""
	var offer: Array = ev["offer"]
	return add(run, offer[i])


static func decree_roll(run: Dictionary, r: RandomNumberGenerator, ev: Dictionary) -> Dictionary:
	var dice: = roll2(r)
	run["pending"] = ""
	var dec: Dictionary = ev["decree"]
	var won: = decree_ok(dec, dice)
	var got: = add(run, dec["prize"]) if won else {}
	return {"dice": dice, "ok": won, "got": got, "x2": run["doubled"] if won else false}


static func over(run: Dictionary) -> bool:
	return int(run["left"]) <= 0 and not run["bonus"] and run["pending"] == ""


static func value_of(p: Dictionary) -> float:
	var v: = 0.0
	for k: String in p:
		v += int(p[k]) * float(VALUE.get(k, 1.0))
	return v


static func best_offer(offer: Array) -> int:
	return 0 if value_of(offer[0]) >= value_of(offer[1]) else 1


static func score_of(total: Dictionary) -> int:
	return int(value_of(total))


static func rewards_for(total: Dictionary) -> Dictionary:
	var rw: = {}
	for k: String in total:
		if int(total[k]) > 0:
			rw[k] = int(total[k])
	return rw


static func prize_text(p: Dictionary, pre: = "+") -> String:
	var parts: = []
	for k: String in KEYS:
		if p.has(k) and int(p[k]) > 0:
			parts.append("%s%d %s" % [pre, int(p[k]), D.RES_NAME[k]])
	return ", ".join(parts)



static func simulate(sd: int) -> Dictionary:
	var r: = RandomNumberGenerator.new()
	r.seed = sd
	var run: = new_run()
	var steps_log: = []
	while not over(run):
		var ev: = do_roll(run, r)
		if run["pending"] == "mercado":
			ev["pick"] = pick(run, ev, best_offer(ev["offer"]))
		elif run["pending"] == "decreto":
			ev["result"] = decree_roll(run, r, ev)
		steps_log.append(ev)
	return {"run": run, "log": steps_log}



var run: = {}
var state: = "idle"
var ev: = {}
var vis: = RandomNumberGenerator.new()
var dice_face: = [6, 6]
var roll_t: = 1.0
var rolling: = false
var main_roll: = false
var face_timer: = 0.0
var land_t: = 0.0
var pawn_a: = 0
var pawn_b: = 0
var hop: = 0.0
var glow_cell: = -1
var glow_t: = 0.0
var shown: = {}
var floats: = []
var msg_title: = ""
var msg_text: = ""
var clock: = 0.0
var canvas: Control
var roll_btn: Button
var offer_btns: Array = []
var font: Font
var board_o: = Vector2(26, 40)
# parte fixa da tela (moldura, casas, painel sem os dados): só redesenha quando
# algum número dela muda (antes tudo era redesenhado todo quadro)
var stat_l: Cached
var stat_sig: = ""


func build() -> void :
	run = new_run()
	shown = (run["total"] as Dictionary).duplicate()
	vis.seed = int(ctx.get("seed", 7)) + 991
	font = L.font(800)
	canvas = Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	canvas.texture_filter = MIP
	canvas.draw.connect(_paint)
	body.add_child(canvas)
	stat_l = add_cached(_paint_static, canvas, true)
	stat_l.name = "dado_fixo"
	roll_btn = Ui.button("Rolar os dados", Ui.GREEN, 26)
	roll_btn.name = "btn_mg_roll"
	roll_btn.position = PANEL.position + Vector2(52, 236)
	roll_btn.custom_minimum_size = Vector2(PANEL.size.x - 104, 62)
	roll_btn.size = roll_btn.custom_minimum_size
	roll_btn.pressed.connect(roll_pressed)
	body.add_child(roll_btn)
	var inner: = _inner()
	for i in 2:
		var b: = Ui.button("", Ui.BLUE if i == 0 else Ui.WOOD, 22)
		b.name = "btn_mg_offer%d" % i
		b.custom_minimum_size = Vector2(236, 76)
		b.size = b.custom_minimum_size
		b.position = Vector2(inner.get_center().x - 248 + i * 260, inner.position.y + 120)
		b.visible = false
		b.pressed.connect(_pick.bind(i))
		body.add_child(b)
		offer_btns.append(b)
	_say("O Imperador vai dar a volta!", "Toque em Rolar. Os números nas casas são a chance de parar ali.")
	set_process(true)


func _process(d: float) -> void :
	clock += d
	if rolling:
		face_timer -= d
		if face_timer <= 0.0:
			face_timer = 0.045 + roll_t * 0.12
			dice_face = [vis.randi_range(1, 6), vis.randi_range(1, 6)]
	land_t = max(0.0, land_t - d * 3.0)
	glow_t = max(0.0, glow_t - d)
	for f: Dictionary in floats:
		f["t"] = float(f["t"]) + d
	floats = floats.filter( func(f: Dictionary) -> bool: return float(f["t"]) < 1.6)
	var sig: = _static_sig()
	if sig != stat_sig:
		stat_sig = sig
		stat_l.dirty()
	canvas.queue_redraw()


# tudo o que a parte fixa mostra (se mudar, ela redesenha)
func _static_sig() -> String:
	var t: = "%d|%s|%d|%s" % [int(run["left"]), str(run["bonus"]), int(run["laps"]), str(run["festa"])]
	for k: String in KEYS:
		t += "|%d" % int(shown.get(k, 0))
	return t


func _say(title: String, text: String) -> void :
	msg_title = title
	msg_text = text


func _inner() -> Rect2:
	return Rect2(board_o + Vector2(CS, CS), Vector2(6 * CS, 4 * CS))



func cell_rect(i: int) -> Rect2:
	var g: = Vector2i.ZERO
	if i < 8:
		g = Vector2i(i, 0)
	elif i < 12:
		g = Vector2i(7, i - 7)
	elif i < 20:
		g = Vector2i(19 - i, 5)
	else:
		g = Vector2i(0, 24 - i)
	return Rect2(board_o + Vector2(g) * CS + Vector2(3, 3), Vector2(CS - 6, CS - 6))


func cell_center(i: int) -> Vector2:
	return cell_rect(i).get_center()


func pawn_pos() -> Vector2:
	var a: = cell_center(pawn_a) + Vector2(0, 14)
	var b: = cell_center(pawn_b) + Vector2(0, 14)
	return a.lerp(b, hop) - Vector2(0, sin(hop * PI) * 34.0)



func roll_pressed() -> void :
	if done:
		return
	match state:
		"idle":
			_turn()
		"decreto":
			_decree()
		"fim":
			_end()


func _set_btn(text: String, col: Color, on: = true) -> void :
	roll_btn.text = text
	roll_btn.disabled = not on
	roll_btn.add_theme_stylebox_override("normal", Ui.sbox(col, col.darkened(0.45), 14))
	roll_btn.add_theme_stylebox_override("hover", Ui.sbox(col.lightened(0.08), col.darkened(0.45), 14))
	roll_btn.add_theme_stylebox_override("disabled", Ui.sbox(col.lerp(Color(0.6, 0.6, 0.6), 0.6), col.darkened(0.5), 14))
	roll_btn.add_theme_color_override("font_outline_color", col.darkened(0.6))


func _turn() -> void :
	state = "busy"
	_set_btn("Rolando...", Ui.GREEN, false)
	var e: = do_roll(run, rng)
	ev = e
	_say("Rolando os dados...", "Dois dados comuns, sem truque.")
	main_roll = true
	await _roll_anim(e["dice"])
	main_roll = false
	_say("Saiu %d + %d = %d" % [e["dice"][0], e["dice"][1], e["steps"]], "Lá vai o Imperador, casa por casa!")
	var p: int = e["from"]
	for k in int(e["steps"]):
		var nx: = (p + 1) % RING
		await _hop(p, nx)
		p = nx
		if p == 0 and not (e["lap"] as Dictionary).is_empty():
			_gain_fx(e["lap"], cell_center(0), Color(1, 0.86, 0.3))
			_float("Volta %d!" % run["laps"], cell_center(0), Color(1, 1, 1), 26, Vector2(0, -60))
	await _land(e)


func _land(e: Dictionary) -> void :
	var cell: String = e["cell"]
	var at: = cell_center(e["to"])
	glow_cell = e["to"]
	glow_t = 1.2
	var lap_txt: = ""
	if not (e["lap"] as Dictionary).is_empty():
		lap_txt = "Volta %d completa: %s. " % [run["laps"], prize_text(e["lap"])]
	match cell:
		"colheita", "castor", "pedreira", "partida":
			_gain_fx(e["got"], at, Color(1, 1, 1))
			var t2: = {"colheita": "Colheita farta!", "castor": "O castor trouxe madeira!", "pedreira": "Pedra boa da pedreira!", "partida": "Parou bem na partida!"}
			_say(t2[cell], lap_txt + prize_text(e["got"]) + (" (dobrado pela festa!)" if e["x2"] else ""))
		"corvo":
			var lost: Dictionary = e["lost"]
			if lost.is_empty():
				_say("Corvo!", lap_txt + "Não achou nada para bicar.")
			else:
				_gain_fx(lost, at, Color(1, 0.55, 0.5), "-")
				_say("Corvo! Bicou %s" % prize_text(lost, ""), lap_txt + "Só do ganho da partida: o estoque está a salvo.")
		"festa":
			_float("x2!", at + Vector2(0, -30), Color(1, 0.8, 0.95), 30)
			_say("Festa no reino!", lap_txt + "O próximo prêmio de casa vale o dobro.")
		"chuva":
			_float("+1 rolagem", at + Vector2(0, -30), Color(0.8, 0.95, 1), 22)
			_say("Choveu!", lap_txt + "Rola de novo, sem gastar rolagem.")
		"mercado":
			var offer: Array = e["offer"]
			for i in 2:
				offer_btns[i].text = prize_text(offer[i])
				offer_btns[i].visible = true
			_say("Mercado: escolha um prêmio", lap_txt + "Os dois são certos: é só escolher.")
			_set_btn("Escolha no mercado", Ui.BLUE, false)
			state = "mercado"
			return
		"decreto":
			var dec: Dictionary = e["decree"]
			var w: = decree_ways(dec)
			_say("Decreto: %s!" % dec["txt"], "Chance: %d em 36 (%d%%). Prêmio: %s" % [w, roundi(w * 100.0 / 36.0), prize_text(dec["prize"])])
			_set_btn("Rolar o desafio", Ui.GOLD.darkened(0.15))
			state = "decreto"
			return
	shown = (run["total"] as Dictionary).duplicate()
	await wait(0.55)
	_after()


func _decree() -> void :
	state = "busy"
	_set_btn("Rolando...", Ui.GOLD.darkened(0.15), false)
	var res: = decree_roll(run, rng, ev)
	var dec: Dictionary = ev["decree"]
	await _roll_anim(res["dice"])
	var s: int = int(res["dice"][0]) + int(res["dice"][1])
	if res["ok"]:
		_gain_fx(res["got"], cell_center(ev["to"]), Color(1, 0.9, 0.4))
		_say("Decreto cumprido! (%d + %d)" % [res["dice"][0], res["dice"][1]], prize_text(res["got"]) + (" (dobrado pela festa!)" if res["x2"] else ""))
	else:
		_say("Não foi dessa vez (%d + %d = %d)" % [res["dice"][0], res["dice"][1], s], "%s não saiu. O Imperador dá de ombros." % dec["txt"])
	shown = (run["total"] as Dictionary).duplicate()
	await wait(0.7)
	_after()


func _pick(i: int) -> void :
	if state != "mercado" or done:
		return
	for b: Button in offer_btns:
		b.visible = false
	var got: = pick(run, ev, i)
	_gain_fx(got, cell_center(ev["to"]), Color(1, 1, 1))
	_say("Negócio fechado!", prize_text(got) + (" (dobrado pela festa!)" if run["doubled"] else ""))
	shown = (run["total"] as Dictionary).duplicate()
	state = "busy"
	await wait(0.55)
	_after()


func _after() -> void :
	shown = (run["total"] as Dictionary).duplicate()
	if over(run):
		state = "fim"
		_say("Fim da partida! O Imperador agradece.", "Prêmio: " + (prize_text(run["total"]) if score_of(run["total"]) > 0 else "nada desta vez"))
		_set_btn("Recolher prêmio", Ui.GOLD.darkened(0.15))
	else:
		state = "idle"
		_set_btn("Rolar de novo (chuva)" if run["bonus"] else "Rolar os dados", Ui.GREEN)


func _end() -> void :
	var total: Dictionary = run["total"]
	finish(score_of(total) > 0, rewards_for(total), score_of(total))


func _roll_anim(d: Array) -> void :
	rolling = true
	roll_t = 0.0
	face_timer = 0.0
	var tw: = create_tween()
	tw.tween_property(self, "roll_t", 1.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	rolling = false
	dice_face = [int(d[0]), int(d[1])]
	land_t = 1.0
	await wait(0.25)


func _hop(a: int, b: int) -> void :
	pawn_a = a
	pawn_b = b
	hop = 0.0
	var tw: = create_tween()
	tw.tween_property(self, "hop", 1.0, 0.15).set_trans(Tween.TRANS_SINE)
	await tw.finished
	pawn_a = b
	hop = 0.0


func _float(txt: String, pos: Vector2, col: Color, size: = 24, off: = Vector2.ZERO) -> void :

	pos = pos.lerp(_inner().get_center(), 0.35)
	pos.x = clampf(pos.x, board_o.x + 120.0, PANEL.position.x - 130.0)
	pos.y = clampf(pos.y, board_o.y + 100.0, board_o.y + 6 * CS - 10.0)
	pos += off
	floats.append({"txt": txt, "pos": pos, "t": 0.0, "col": col, "size": size})


func _gain_fx(p: Dictionary, pos: Vector2, col: Color, pre: = "+") -> void :
	var k: = 0
	for r: String in KEYS:
		if p.has(r) and int(p[r]) > 0:
			_float("%s%d %s" % [pre, int(p[r]), D.RES_NAME[r]], pos, col, 22, Vector2(0, - k * 26))
			shown[r] = int(shown.get(r, 0)) + (int(p[r]) if pre == "+" else - int(p[r]))
			k += 1


func autoplay() -> void :
	await wait(0.6)
	while not done:
		await get_tree().process_frame
		match state:
			"idle", "decreto":
				await wait(0.35)
				if state == "idle" or state == "decreto":
					roll_pressed()
			"mercado":
				await wait(0.8)
				_pick(best_offer(ev["offer"]))
			"fim":
				await wait(1.4)
				_end()



func _text(s: String, pos: Vector2, size: int, col: Color, w: = -1.0, align: = HORIZONTAL_ALIGNMENT_LEFT, outline: = 0) -> void :
	if outline > 0:
		canvas.draw_string_outline(font, pos, s, align, w, size, outline, Ui.INK)
	canvas.draw_string(font, pos, s, align, w, size, col)


func _oval(c: Vector2, rx: float, ry: float, col: Color, line: = 2.5, rot: = 0.0) -> void :
	var pts: = PackedVector2Array()
	for i in 28:
		var a: = TAU * i / 28.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	canvas.draw_colored_polygon(pts, col)
	if line > 0.0:
		pts.append(pts[0])
		canvas.draw_polyline(pts, Ui.INK, line, true)


func _poly(pts: PackedVector2Array, col: Color, line: = 2.5) -> void :
	canvas.draw_colored_polygon(pts, col)
	if line > 0.0:
		var p2: = pts.duplicate()
		p2.append(pts[0])
		canvas.draw_polyline(p2, Ui.INK, line, true)


func _paint_static(c: Control) -> void :
	var c0: = canvas
	canvas = c
	if c.texture_filter != MIP:
		c.texture_filter = MIP
	var full: = Rect2(board_o, Vector2(8 * CS, 6 * CS))
	canvas.draw_style_box(sbox_cached(Color(0.54, 0.35, 0.2), Ui.INK, 20, 4), full.grow(12))
	canvas.draw_style_box(sbox_cached(Color(0.33, 0.68, 0.92), Color(0.2, 0.45, 0.7), 18, 3), _inner().grow(-6))
	for i in RING:
		_cell(i, false)
	_panel(true)
	canvas = c0


func _paint() -> void :
	# moldura, casas e painel estão em stat_l (atrás deste canvas)
	_island()
	if glow_cell >= 0 and glow_t > 0.0:
		_cell(glow_cell, true)
	if state == "idle":
		_chances(run["pos"])
	elif main_roll:
		_chances(ev["from"])
	_banner()
	_emperor(pawn_pos(), 1.2)
	_panel(false)
	for f: Dictionary in floats:
		var t: float = f["t"]
		var a: = clampf(1.6 - t, 0.0, 1.0)
		var col: Color = f["col"]
		col.a = a
		var p: Vector2 = f["pos"] - Vector2(110, t * 46.0)
		var sz: int = f["size"]
		canvas.draw_string_outline(font, p, f["txt"], HORIZONTAL_ALIGNMENT_CENTER, 220, sz, 7, Color(Ui.INK, a))
		canvas.draw_string(font, p, f["txt"], HORIZONTAL_ALIGNMENT_CENTER, 220, sz, col)


func _cell(i: int, glow: bool) -> void :
	var r: = cell_rect(i)
	var kind: String = BOARD[i]
	var col: Color = COLORS[kind]
	if glow:
		var g: = 4.0 + sin(clock * 14.0) * 2.0
		canvas.draw_style_box(sbox_cached(Color(1, 0.95, 0.5, 0.9), Color(1, 0.95, 0.5, 0.0), 18, 0), r.grow(g))
	canvas.draw_style_box(sbox_cached(col, col.darkened(0.55), 14, 3), r)

	canvas.draw_rect(Rect2(r.position + Vector2(10, 6), Vector2(r.size.x - 20, 6)), Color(1, 1, 1, 0.35))
	_icon(kind, r.position + Vector2(r.size.x * 0.5, 38), 1.0)
	_text(NAMES[kind], Vector2(r.position.x, r.end.y - 9), 15, Color(1, 1, 1), r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 5)



func _chances(pos: int) -> void :
	for s in range(2, 13):
		var r: = cell_rect((pos + s) % RING)
		var pct: = roundi(sum_ways(s) * 100.0 / 36.0)
		var b: = Rect2(r.end.x - 44, r.position.y - 8, 48, 24)
		canvas.draw_style_box(sbox_cached(Color(1, 1, 1), Ui.INK, 10, 2), b)
		_text("%d%%" % pct, Vector2(b.position.x, b.position.y + 18), 15, Ui.INK, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _island() -> void :
	var inner: = _inner().grow(-6)
	for k in 9:
		var wx: = inner.position.x + 40 + fmod(k * 131.0 + clock * 12.0, inner.size.x - 80)
		var wy: = inner.position.y + 26 + fmod(k * 77.0, inner.size.y - 60)
		canvas.draw_arc(Vector2(wx, wy), 10, PI * 1.15, PI * 1.85, 8, Color(1, 1, 1, 0.55), 3.0, true)
	var ic: = Vector2(inner.get_center().x, inner.position.y + 140)
	# ilha (areia, palmeira, castelo, flores) pronta no atlas; só a bandeira mexe
	bake().put(canvas, "ilha", Rect2(ic - Vector2(252, 142), Vector2(504, 266)), func(c: Control) -> void :
		var c0: = canvas
		canvas = c
		_island_art(ic)
		canvas = c0)
	var c1: = ic + Vector2(80, -6)
	var wave: = sin(clock * 5.0) * 4.0
	_poly(PackedVector2Array([c1 + Vector2(0, -100), c1 + Vector2(34, -94 + wave), c1 + Vector2(0, -84)]), Color(0.55, 0.3, 0.75), 2.0)


func _island_art(ic: Vector2) -> void :
	_oval(ic + Vector2(0, 10), 236, 98, Color(0.96, 0.85, 0.55), 3.0)
	_oval(ic + Vector2(0, -2), 200, 74, Color(0.45, 0.78, 0.3), 2.5)
	_oval(ic + Vector2(-30, -18), 120, 32, Color(0.55, 0.85, 0.38), 0.0)

	var base: = ic + Vector2(-140, 10)
	var top: = base + Vector2(18, -96)
	canvas.draw_polyline(PackedVector2Array([base, base + Vector2(14, -50), top]), Ui.INK, 16.0, true)
	canvas.draw_polyline(PackedVector2Array([base, base + Vector2(14, -50), top]), Color(0.62, 0.4, 0.22), 10.0, true)
	for a in [-2.6, -1.9, -1.2, -0.5, 0.2]:
		_oval(top + Vector2(cos(a), sin(a) * 0.6 + 0.25) * 34, 36, 11, Color(0.3, 0.66, 0.24), 2.5, a)
	_oval(top + Vector2(-6, 6), 8, 8, Color(0.5, 0.32, 0.16), 2.0)
	_oval(top + Vector2(8, 8), 8, 8, Color(0.5, 0.32, 0.16), 2.0)

	var c0: = ic + Vector2(80, -6)
	var wall: = Rect2(c0 + Vector2(-50, -54), Vector2(100, 62))
	canvas.draw_style_box(sbox_cached(Color(0.95, 0.9, 0.82), Ui.INK, 4, 3), wall)
	for tx in [-62.0, 38.0]:
		var tw: = Rect2(c0 + Vector2(tx, -82), Vector2(26, 90))
		canvas.draw_style_box(sbox_cached(Color(0.92, 0.86, 0.78), Ui.INK, 4, 3), tw)
		_poly(PackedVector2Array([tw.position + Vector2(-5, 2), tw.position + Vector2(13, -26), tw.position + Vector2(31, 2)]), Color(0.86, 0.28, 0.25))
	canvas.draw_style_box(sbox_cached(Color(0.5, 0.32, 0.18), Ui.INK, 14, 3), Rect2(c0 + Vector2(-14, -26), Vector2(28, 34)))
	canvas.draw_line(c0 + Vector2(0, -54), c0 + Vector2(0, -100), Ui.INK, 3.0)
	_crown(c0 + Vector2(0, -36), 0.55)

	for fp in [Vector2(-60, 22), Vector2(-20, 34), Vector2(150, 20), Vector2(10, 18)]:
		var p: Vector2 = ic + fp
		for k in 5:
			canvas.draw_circle(p + Vector2(5, 0).rotated(TAU * k / 5.0), 3.5, Color(1, 0.85, 0.95))
		canvas.draw_circle(p, 2.5, Ui.GOLD)


func _banner() -> void :
	var inner: = _inner()
	var b: = Rect2(inner.position.x + 16, inner.end.y - 100, inner.size.x - 32, 86)
	canvas.draw_style_box(sbox_cached(Ui.PAPER, Ui.INK, 16, 3), b)
	_text(msg_title, b.position + Vector2(16, 34), 24, Ui.INK, b.size.x - 32, HORIZONTAL_ALIGNMENT_CENTER)
	var sz: = 17
	while sz > 12 and font.get_string_size(msg_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > b.size.x - 28:
		sz -= 1
	_text(msg_text, b.position + Vector2(14, 66), sz, Ui.WOOD.darkened(0.45), b.size.x - 28, HORIZONTAL_ALIGNMENT_CENTER)


# fixo = tudo menos os dados (que ficam no canvas, por cima)
func _panel(fixed: bool) -> void :
	var p: = PANEL
	if not fixed:
		_dice(p)
		return
	canvas.draw_style_box(sbox_cached(Ui.PAPER, Ui.INK, 22, 4), p)

	var left: int = run["left"]
	_text("Rolagens: %d de %d" % [left, ROLLS], p.position + Vector2(24, 38), 22, Ui.INK)
	for i in ROLLS:
		var r: = Rect2(p.position + Vector2(254 + (i % 5) * 36, 14 + int(i / 5.0) * 30), Vector2(26, 26))
		var on: = i < left
		canvas.draw_style_box(sbox_cached(Color(1, 1, 1) if on else Color(0.85, 0.8, 0.72), Ui.INK if on else Color(0.6, 0.55, 0.5), 6, 2), r)
		canvas.draw_circle(r.get_center() - Vector2(0, 1.5), 3.5, Ui.RED if on else Color(0.7, 0.65, 0.6))
	if run["bonus"]:
		_pill("+1 rolagem da chuva", Rect2(p.position + Vector2(24, 50), Vector2(200, 26)), Color(0.5, 0.76, 0.98))


	var y: = p.position.y + 336
	_text("Placar da partida", Vector2(p.position.x + 24, y - 12), 22, Ui.INK)
	var labels: = {"moedas": "Moedas", "graos": "Grãos", "milho": "Milho", "madeira": "Madeira", "pedra": "Pedra"}
	for k in KEYS.size():
		var key: String = KEYS[k]
		var row: = Rect2(p.position.x + 18, y + k * 40, p.size.x - 36, 36)
		if k % 2 == 0:
			canvas.draw_style_box(sbox_cached(Color(0.95, 0.88, 0.72), Color(0, 0, 0, 0), 10, 0), row)
		_res_icon(key, Vector2(row.position.x + 24, row.get_center().y))
		_text(labels[key], Vector2(row.position.x + 50, row.position.y + 26), 20, Ui.INK)
		_text(str(int(shown.get(key, 0))), Vector2(row.position.x, row.position.y + 27), 24, Ui.WOOD.darkened(0.4), row.size.x - 14, HORIZONTAL_ALIGNMENT_RIGHT)
	y += 5 * 40 + 6
	_text("Voltas: %d" % run["laps"], Vector2(p.position.x + 24, y + 22), 20, Ui.INK)
	if run["festa"]:
		_pill("Festa: próximo prêmio x2", Rect2(p.position.x + 160, y + 2, 270, 28), COLORS["festa"])
	_text("Dados comuns e honestos. Rolagem não se compra.", Vector2(p.position.x, p.end.y - 16), 14, Ui.WOOD.darkened(0.3), p.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _dice(p: Rect2) -> void :
	var shake: = (1.0 - roll_t) if rolling else 0.0
	for i in 2:
		var c: = p.position + Vector2(p.size.x * 0.5 + (i * 2 - 1) * 82, 160)
		var jump: = absf(sin(roll_t * PI * 3.0 + i)) * 46.0 * shake
		var rot: = shake * TAU * 1.5 * (1 if i == 0 else -1)
		var sq: = 1.0 + land_t * 0.12
		_die(c - Vector2(0, jump), 118.0, int(dice_face[i]), rot, Vector2(sq, 1.0 / sq))


func _pill(t: String, r: Rect2, col: Color) -> void :
	canvas.draw_style_box(sbox_cached(col, col.darkened(0.5), 12, 2), r)
	_text(t, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 6), 16, Color(1, 1, 1), r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 4)


func _die(c: Vector2, s: float, face: int, rot: float, scl: Vector2) -> void :
	canvas.draw_set_transform(c, rot, scl)
	var h: = s * 0.5
	canvas.draw_style_box(sbox_cached(Color(0.2, 0.1, 0.07, 0.25), Color(0, 0, 0, 0), 22, 0), Rect2(Vector2( - h + 6, - h + 10), Vector2(s, s)))
	var dt: = SPR.tex("dado", "dado")
	if dt != null:
		canvas.draw_texture_rect(dt, Rect2(Vector2( - h - 4, - h - 4), Vector2(s + 8, s + 8)), false)
	else:
		canvas.draw_style_box(sbox_cached(Color(1, 0.99, 0.95), Ui.INK, 22, 4), Rect2(Vector2( - h, - h), Vector2(s, s)))
		canvas.draw_rect(Rect2(Vector2( - h + 14, - h + 8), Vector2(s - 28, 7)), Color(1, 1, 1, 0.9))
	var o: = s * 0.26
	var pips: = {1: [Vector2.ZERO], 2: [Vector2(-1, -1), Vector2(1, 1)], 3: [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)], 
		4: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)], 
		5: [Vector2(-1, -1), Vector2(1, -1), Vector2.ZERO, Vector2(-1, 1), Vector2(1, 1)], 
		6: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]}
	for v: Vector2 in pips[face]:
		var pc: = v * o
		canvas.draw_circle(pc + Vector2(0, -2), s * 0.085, Ui.RED if face == 1 else Ui.INK)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _crown(c: Vector2, s: float) -> void :
	var pts: = PackedVector2Array([c + Vector2(-16, 6) * s, c + Vector2(-18, -14) * s, c + Vector2(-8, -4) * s, 
		c + Vector2(0, -20) * s, c + Vector2(8, -4) * s, c + Vector2(18, -14) * s, c + Vector2(16, 6) * s])
	_poly(pts, Ui.GOLD, 2.0)
	canvas.draw_circle(c + Vector2(0, -2) * s, 3.2 * s, Ui.RED)
	canvas.draw_circle(c + Vector2(-10, 0) * s, 2.4 * s, Ui.BLUE)
	canvas.draw_circle(c + Vector2(10, 0) * s, 2.4 * s, Ui.BLUE)
	for tip in [Vector2(-18, -14), Vector2(0, -20), Vector2(18, -14)]:
		canvas.draw_circle(c + tip * s, 2.6 * s, Color(1, 0.95, 0.7))



func _emperor(c: Vector2, s: float) -> void :
	var bob: = sin(clock * 4.0) * 1.5 if hop == 0.0 else 0.0
	var air: = sin(hop * PI)
	_oval(c + Vector2(0, 2), 24 * s * (1.0 - air * 0.3), 7 * s, Color(0, 0, 0, 0.25), 0.0)
	c.y += bob
	var em: = SPR.tex("dado", "imperador")
	if em != null:
		var sq: = 1.0 + sin(clock * 4.0) * 0.02
		SPR.draw(canvas, em, c + Vector2(0, 2), 64.0 * s / sq)
		return

	for lx in [-6.0, 6.0]:
		canvas.draw_line(c + Vector2(lx, -8) * s, c + Vector2(lx, 0) * s, Color(0.95, 0.55, 0.15), 3.5 * s)

	_poly(PackedVector2Array([c + Vector2(4, -42) * s, c + Vector2(-30, -6) * s, c + Vector2(-18, -2) * s, c + Vector2(10, -20) * s]), Color(0.55, 0.28, 0.75), 2.5)
	canvas.draw_line(c + Vector2(-30, -6) * s, c + Vector2(-18, -2) * s, Ui.GOLD, 3.0 * s)

	for k in 3:
		_oval(c + Vector2(-20, -30 + k * 6) * s, 9 * s, 5 * s, Color(1, 1, 1), 2.0, -0.6 + k * 0.3)
	_oval(c + Vector2(0, -22) * s, 21 * s, 17 * s, Color(1, 1, 1), 2.5)
	_oval(c + Vector2(-4, -22) * s, 10 * s, 7 * s, Color(0.92, 0.92, 0.95), 2.0, 0.3)

	var hc: = c + Vector2(12, -44) * s
	_oval(hc, 12 * s, 12 * s, Color(1, 1, 1), 2.5)
	_poly(PackedVector2Array([hc + Vector2(10, -3) * s, hc + Vector2(21, 2) * s, hc + Vector2(10, 6) * s]), Color(0.98, 0.62, 0.15), 2.0)
	_oval(hc + Vector2(11, 10) * s, 3.5 * s, 5 * s, Ui.RED, 1.5)
	canvas.draw_circle(hc + Vector2(4, -2) * s, 2.6 * s, Ui.INK)
	canvas.draw_circle(hc + Vector2(4.8, -2.8) * s, 0.9 * s, Color(1, 1, 1))
	_crown(hc + Vector2(-1, -12) * s, 0.75 * s)


func _res_icon(key: String, c: Vector2) -> void :
	var rt: = SPR.tex("dado", "r_" + key)
	if rt != null:
		SPR.draw_fit(canvas, rt, Rect2(c - Vector2(16, 16), Vector2(32, 32)))
		return
	match key:
		"moedas":
			_oval(c, 13, 13, Ui.GOLD, 2.5)
			canvas.draw_arc(c, 8, 0, TAU, 20, Color(0.75, 0.5, 0.05), 2.0, true)
		"graos":
			_icon("colheita", c + Vector2(0, 2), 0.55)
		"milho":
			_oval(c + Vector2(4, 4), 6, 12, Color(0.4, 0.72, 0.25), 2.0, 0.5)
			_oval(c, 6, 12, Color(1, 0.84, 0.2), 2.0, 0.3)
		"madeira":
			_log(c, 0.7)
		"pedra":
			_icon("pedreira", c + Vector2(0, 3), 0.55)


func _log(c: Vector2, s: float) -> void :
	canvas.draw_style_box(sbox_cached(Color(0.62, 0.4, 0.22), Ui.INK, 6, 2), Rect2(c + Vector2(-18, -8) * s, Vector2(34, 16) * s))
	_oval(c + Vector2(16, 0) * s, 6 * s, 8 * s, Color(0.93, 0.76, 0.5), 2.0)
	canvas.draw_arc(c + Vector2(16, 0) * s, 3 * s, 0, TAU, 10, Color(0.62, 0.4, 0.22), 1.5)


func _icon(kind: String, c: Vector2, s: float) -> void :
	var it: = SPR.tex("dado", "i_" + kind)
	if it != null:
		SPR.draw_fit(canvas, it, Rect2(c - Vector2(27, 27) * s, Vector2(54, 54) * s))
		return
	match kind:
		"partida":
			canvas.draw_line(c + Vector2(-14, 22) * s, c + Vector2(-14, -24) * s, Ui.INK, 4.0 * s)
			for gy in 3:
				for gx in 4:
					var sq: = Rect2(c + Vector2(-12 + gx * 8, -24 + gy * 8) * s, Vector2(8, 8) * s)
					canvas.draw_rect(sq, Ui.INK if (gx + gy) % 2 == 0 else Color(1, 1, 1))
			canvas.draw_rect(Rect2(c + Vector2(-12, -24) * s, Vector2(32, 24) * s), Ui.INK, false, 2.0)
			_poly(PackedVector2Array([c + Vector2(-2, 8) * s, c + Vector2(14, 8) * s, c + Vector2(14, 2) * s, c + Vector2(26, 12) * s, 
				c + Vector2(14, 22) * s, c + Vector2(14, 16) * s, c + Vector2(-2, 16) * s]), Ui.GREEN, 2.0)
		"colheita":
			for k in 3:
				var a: = (k - 1) * 0.35
				var tip: = c + Vector2(sin(a) * 26, - cos(a) * 26) * s
				var root: = c + Vector2(0, 22) * s
				canvas.draw_line(root, tip, Color(0.55, 0.42, 0.12), 2.5 * s)
				for g in 3:
					var gp: = tip.lerp(root, 0.12 + g * 0.17)
					_oval(gp, 5 * s, 8 * s, Color(1, 0.85, 0.3), 1.5, a)
			canvas.draw_line(c + Vector2(-6, 10) * s, c + Vector2(6, 10) * s, Ui.RED, 4.0 * s)
		"castor":
			_oval(c + Vector2(-14, -14) * s, 6 * s, 6 * s, Color(0.5, 0.3, 0.16), 2.0)
			_oval(c + Vector2(14, -14) * s, 6 * s, 6 * s, Color(0.5, 0.3, 0.16), 2.0)
			_oval(c, 20 * s, 18 * s, Color(0.6, 0.38, 0.2), 2.5)
			_oval(c + Vector2(0, 7) * s, 11 * s, 8 * s, Color(0.85, 0.68, 0.48), 2.0)
			canvas.draw_rect(Rect2(c + Vector2(-5, 10) * s, Vector2(10, 9) * s), Color(1, 1, 1))
			canvas.draw_rect(Rect2(c + Vector2(-5, 10) * s, Vector2(10, 9) * s), Ui.INK, false, 1.5)
			canvas.draw_line(c + Vector2(0, 10) * s, c + Vector2(0, 19) * s, Ui.INK, 1.5)
			_oval(c + Vector2(0, 3) * s, 4 * s, 3 * s, Ui.INK, 0.0)
			canvas.draw_circle(c + Vector2(-8, -5) * s, 2.6 * s, Ui.INK)
			canvas.draw_circle(c + Vector2(8, -5) * s, 2.6 * s, Ui.INK)
		"pedreira":
			_poly(PackedVector2Array([c + Vector2(-24, 18) * s, c + Vector2(-20, 0) * s, c + Vector2(-6, -8) * s, c + Vector2(4, 4) * s, c + Vector2(2, 18) * s]), Color(0.55, 0.56, 0.62))
			_poly(PackedVector2Array([c + Vector2(-4, 18) * s, c + Vector2(0, -12) * s, c + Vector2(14, -20) * s, c + Vector2(26, -4) * s, c + Vector2(24, 18) * s]), Color(0.78, 0.78, 0.84))
			canvas.draw_line(c + Vector2(4, -10) * s, c + Vector2(14, -16) * s, Color(1, 1, 1, 0.8), 3.0 * s)
		"corvo":
			_oval(c + Vector2(-4, 6) * s, 18 * s, 13 * s, Color(0.15, 0.13, 0.2), 2.0)
			_poly(PackedVector2Array([c + Vector2(-18, 4) * s, c + Vector2(-30, 14) * s, c + Vector2(-16, 14) * s]), Color(0.15, 0.13, 0.2), 2.0)
			_oval(c + Vector2(12, -10) * s, 10 * s, 10 * s, Color(0.18, 0.16, 0.24), 2.0)
			_poly(PackedVector2Array([c + Vector2(20, -12) * s, c + Vector2(32, -7) * s, c + Vector2(20, -4) * s]), Ui.GOLD, 1.5)
			canvas.draw_circle(c + Vector2(14, -12) * s, 3.0 * s, Color(1, 1, 1))
			canvas.draw_circle(c + Vector2(15, -12) * s, 1.4 * s, Ui.INK)
			_oval(c + Vector2(30, -2) * s, 3 * s, 4 * s, Color(1, 0.85, 0.3), 1.0)
		"festa":
			canvas.draw_line(c + Vector2(0, 8) * s, c + Vector2(-4, 24) * s, Ui.INK, 1.5)
			_oval(c + Vector2(0, -8) * s, 14 * s, 17 * s, Ui.RED, 2.5)
			canvas.draw_circle(c + Vector2(-5, -14) * s, 3.5 * s, Color(1, 1, 1, 0.7))
			var conf: = [[Vector2(-26, -18), Ui.GOLD], [Vector2(22, -20), Ui.BLUE], [Vector2(-22, 12), Ui.GREEN], [Vector2(24, 10), Ui.GOLD], [Vector2(18, -2), Color(1, 1, 1)], [Vector2(-18, -4), Ui.BLUE]]
			for cf: Array in conf:
				var cp: Vector2 = c + (cf[0] as Vector2) * s
				canvas.draw_set_transform(cp, cp.x * 0.1, Vector2.ONE)
				canvas.draw_rect(Rect2(Vector2(-3, -2) * s, Vector2(7, 4) * s), cf[1])
				canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"chuva":
			for dx in [-12.0, 0.0, 12.0]:
				var dp: = c + Vector2(dx, 14) * s
				_poly(PackedVector2Array([dp + Vector2(0, -6) * s, dp + Vector2(4, 2) * s, dp + Vector2(0, 5) * s, dp + Vector2(-4, 2) * s]), Ui.BLUE, 1.5)
			_oval(c + Vector2(-12, -4) * s, 12 * s, 10 * s, Color(1, 1, 1), 2.0)
			_oval(c + Vector2(12, -4) * s, 12 * s, 10 * s, Color(1, 1, 1), 2.0)
			_oval(c + Vector2(0, -12) * s, 14 * s, 13 * s, Color(1, 1, 1), 2.0)
			_oval(c + Vector2(0, -2) * s, 20 * s, 8 * s, Color(1, 1, 1), 0.0)
		"mercado":
			canvas.draw_style_box(sbox_cached(Color(0.66, 0.44, 0.25), Ui.INK, 4, 2), Rect2(c + Vector2(-22, 4) * s, Vector2(44, 18) * s))
			canvas.draw_line(c + Vector2(-20, -8) * s, c + Vector2(-20, 6) * s, Ui.INK, 2.5 * s)
			canvas.draw_line(c + Vector2(20, -8) * s, c + Vector2(20, 6) * s, Ui.INK, 2.5 * s)
			for k in 4:
				var x0: = -26.0 + k * 13.0
				_poly(PackedVector2Array([c + Vector2(x0, -22) * s, c + Vector2(x0 + 13, -22) * s, c + Vector2(x0 + 13, -8) * s, c + Vector2(x0 + 6.5, -4) * s, c + Vector2(x0, -8) * s]), 
					Ui.RED if k % 2 == 0 else Color(1, 1, 1), 1.5)
			_oval(c + Vector2(-8, 4) * s, 5 * s, 5 * s, Ui.RED, 1.5)
			_oval(c + Vector2(6, 4) * s, 5 * s, 5 * s, Color(1, 0.84, 0.2), 1.5)
		"decreto":
			canvas.draw_style_box(sbox_cached(Color(1, 0.96, 0.85), Ui.INK, 3, 2), Rect2(c + Vector2(-18, -18) * s, Vector2(36, 38) * s))
			_oval(c + Vector2(0, -20) * s, 22 * s, 5 * s, Color(0.95, 0.88, 0.7), 2.0)
			_oval(c + Vector2(0, 21) * s, 22 * s, 5 * s, Color(0.95, 0.88, 0.7), 2.0)
			for k in 3:
				canvas.draw_line(c + Vector2(-11, -8 + k * 7) * s, c + Vector2(11, -8 + k * 7) * s, Color(0.55, 0.45, 0.35), 1.5)
			_oval(c + Vector2(10, 12) * s, 7 * s, 7 * s, Ui.RED, 1.5)
