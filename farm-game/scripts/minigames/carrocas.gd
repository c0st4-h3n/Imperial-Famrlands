extends "res://scripts/minigames/base.gd"





const INFO: = {"name": "Carroças em Fila", "genre": "parking jam", "level": 1, "island": "", 
	"desc": "Desentupa o pátio! Cada carroça só anda para onde a seta aponta.", 
	"cost": {"energia": 1}, "hint": "moedas e madeira"}

const PHASES: = [[6, 8], [7, 12], [8, 16]]
const DIRS: = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
const ANGLES: = [0.0, PI * 0.5, PI, - PI * 0.5]
const CARGOS: = ["feno", "abobora", "ovos"]
const COLORS: = [Color(0.9, 0.3, 0.25), Color(0.25, 0.55, 0.92), Color(0.98, 0.78, 0.2), Color(0.35, 0.75, 0.3), 
	Color(0.62, 0.42, 0.85), Color(0.98, 0.55, 0.18), Color(0.2, 0.72, 0.7), Color(0.95, 0.5, 0.7)]
const DIRT: = Color(0.8, 0.62, 0.4)
const GRASS: = Color(0.47, 0.74, 0.33)
const PLANK: = Color(0.72, 0.5, 0.28)
const HAY: = Color(0.97, 0.83, 0.38)
const PUMPKIN: = Color(0.98, 0.55, 0.12)
const SPR = preload("res://scripts/minigames/sprites.gd")
const MIP: = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

var phase: = 0
var n: = 6
var cars: Array = []
var nodes: Array = []
var locks: = {}
var taps: = 0
var total_taps: = 0
var stars: Array = []
var cell: = 60.0
var ring: = 42.0
var board_o: = Vector2.ZERO
var busy: = true
var moving: = 0
var bumping: = 0
var deco: Array = []
var puffs: Array = []
var ripples: Array = []
var banner: = ""
var banner_k: = 0.0
var banner_stars: = 0
var canvas: Control
var carl: Control
var fxl: Control
var ci: CanvasItem
var sbs: = {}
var font: Font



static func make_car(x: int, y: int, l: int, dir: int, kind: = "carroca", cargo: = "feno", col: = 0) -> Dictionary:
	return {"x": x, "y": y, "len": l, "dir": dir, "kind": kind, "cargo": cargo, "col": col, "out": false}


static func cells_of(c: Dictionary) -> Array:
	var out: = []
	var d: int = c["dir"]
	var ax: = Vector2i(1, 0) if d % 2 == 0 else Vector2i(0, 1)
	var l: int = c["len"]
	var p: = Vector2i(c["x"], c["y"])
	for i in l:
		out.append(p + ax * i)
	return out


static func front_of(c: Dictionary) -> Vector2i:
	var cs: = cells_of(c)
	var d: int = c["dir"]
	return cs[cs.size() - 1] if d == 0 or d == 1 else cs[0]



static func occupancy(size: int, list: Array) -> Array:
	var occ: = []
	occ.resize(size * size)
	occ.fill(-1)
	for i in list.size():
		if list[i]["out"]:
			continue
		for p: Vector2i in cells_of(list[i]):
			occ[p.y * size + p.x] = i
	return occ


static func _ray(size: int, occ: Array, c: Dictionary) -> Dictionary:
	var p: = front_of(c)
	var d: int = c["dir"]
	var step: Vector2i = DIRS[d]
	var dist: = 0
	while true:
		p += step
		if p.x < 0 or p.y < 0 or p.x >= size or p.y >= size:
			return {"exit": true, "dist": dist, "hit": -1}
		var o: int = occ[p.y * size + p.x]
		if o >= 0:
			return {"exit": false, "dist": dist, "hit": o}
		dist += 1
	return {}



static func slide(size: int, list: Array, i: int) -> Dictionary:
	return _ray(size, occupancy(size, list), list[i])




static func solve(size: int, list: Array) -> Array:
	var cs: Array = []
	for c: Dictionary in list:
		cs.append(c.duplicate())
	var order: = []
	var progress: = true
	while progress:
		progress = false
		var occ: = occupancy(size, cs)
		for i in cs.size():
			if cs[i]["out"]:
				continue
			if _ray(size, occ, cs[i])["exit"]:
				cs[i]["out"] = true
				order.append(i)
				progress = true
				occ = occupancy(size, cs)
	return order


static func remaining(list: Array) -> int:
	var k: = 0
	for c: Dictionary in list:
		if not c["out"]:
			k += 1
	return k


static func solvable(size: int, list: Array) -> bool:
	return solve(size, list).size() == remaining(list)




static func gen_level(size: int, count: int, seed_v: int) -> Array:
	var r: = RandomNumberGenerator.new()
	var best: Array = []
	for attempt in 12:
		r.seed = seed_v * 7919 + attempt * 104729 + size * 31
		var cs: = _try_gen(size, count, r)
		if cs.size() > best.size():
			best = cs
		if best.size() >= count:
			break

	for i in best.size():
		var c: Dictionary = best[i]
		var l: int = c["len"]
		if l == 3:
			c["kind"] = "comboio" if r.randf() < 0.6 else "carroca"
		else:
			c["kind"] = "trator" if r.randf() < 0.35 else "carroca"
		c["cargo"] = CARGOS[r.randi() % CARGOS.size()]
		c["col"] = (i * 3 + r.randi() % 2) % COLORS.size()
	return best


static func _try_gen(size: int, count: int, r: RandomNumberGenerator) -> Array:
	var cs: Array = []
	var occ: = []
	occ.resize(size * size)
	occ.fill(-1)
	var fails: = 0
	while cs.size() < count and fails < 40:
		var best: = {}
		var best_v: = -1.0
		for k in 30:
			var l: = 3 if r.randf() < 0.3 else 2
			var d: = r.randi() % 4
			var horiz: = d % 2 == 0
			var x: = r.randi_range(0, size - l) if horiz else r.randi_range(0, size - 1)
			var y: = r.randi_range(0, size - 1) if horiz else r.randi_range(0, size - l)
			var c: = make_car(x, y, l, d)
			var cells: = cells_of(c)
			var free: = true
			for p: Vector2i in cells:
				if occ[p.y * size + p.x] >= 0:
					free = false
					break
			if not free or not _ray(size, occ, c)["exit"]:
				continue

			var idx: = cs.size()
			for p: Vector2i in cells:
				occ[p.y * size + p.x] = idx
			var v: = r.randf() * 0.8
			for o: Dictionary in cs:
				if _ray(size, occ, o)["hit"] == idx:
					v += 1.0
			for p: Vector2i in cells:
				occ[p.y * size + p.x] = -1
			if v > best_v:
				best_v = v
				best = c
		if best.is_empty():
			fails += 1
			continue
		for p: Vector2i in cells_of(best):
			occ[p.y * size + p.x] = cs.size()
		cs.append(best)
	return cs


static func stars_for(tap_count: int, cars_count: int) -> int:
	if tap_count <= cars_count:
		return 3
	if tap_count <= cars_count + 2:
		return 2
	return 1


static func rewards_for(phase_stars: Array) -> Dictionary:
	var m: = 0
	var w: = 0
	for s: int in phase_stars:
		m += 12 + 8 * s
		w += 3 + 2 * s
	return {"moedas": m, "madeira": w}


static func score_for(phase_stars: Array) -> int:
	var s: = 0
	for k: int in phase_stars:
		s += 50 + 100 * k
	return s



func build() -> void :
	font = L.font(800)
	canvas = Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.texture_filter = MIP
	canvas.draw.connect(_paint)
	canvas.gui_input.connect(_input_board)
	body.add_child(canvas)
	carl = Control.new()
	carl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	carl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carl.texture_filter = MIP
	body.add_child(carl)
	fxl = Control.new()
	fxl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fxl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fxl.draw.connect(_paint_fx)
	body.add_child(fxl)
	set_process(true)
	_start_phase.call_deferred(0)


func _process(d: float) -> void :
	var live: = banner_k > 0.0
	for li in 2:
		var list: Array = ripples if li == 0 else puffs
		for f: Dictionary in list:
			f["t"] += d * (1.6 if li == 0 else 1.1)
		while not list.is_empty() and list[0]["t"] >= 1.0:
			list.pop_front()
		live = live or not list.is_empty()
	if live or fxl.get_meta("dirty", false):
		fxl.set_meta("dirty", live)
		fxl.queue_redraw()


func _area() -> Vector2:
	var sz: = canvas.size if canvas != null else Vector2.ZERO
	if sz.x < 100 or sz.y < 100:
		sz = Vector2(1280, 644)
	return sz


func _layout() -> void :
	var sz: = _area()
	cell = min(70.0, 520.0 / n)
	var c: = Vector2(maxf(800.0, 340.0 + ring + n * cell * 0.5 + 10.0), sz.y * 0.5)
	board_o = c - Vector2(n, n) * cell * 0.5


func _board_rect() -> Rect2:
	return Rect2(board_o, Vector2(n, n) * cell)


func _start_phase(p: int) -> void :
	busy = true
	phase = p
	n = PHASES[p][0]
	var count: int = PHASES[p][1]
	cars = gen_level(n, count, int(ctx.get("seed", 7)) + p * 1013)
	taps = 0
	locks.clear()
	_layout()
	_make_deco()
	for nd: Node in nodes:
		nd.queue_free()
	nodes.clear()
	var tw: = create_tween().set_parallel(true)
	for i in cars.size():
		var nd: = Node2D.new()
		nd.position = _car_center(cars[i])
		nd.rotation = ANGLES[int(cars[i]["dir"])]
		nd.scale = Vector2(0.01, 0.01)
		nd.draw.connect(_draw_car.bind(nd, i))
		carl.add_child(nd)
		nodes.append(nd)
		tw.tween_property(nd, "scale", Vector2.ONE, 0.35).set_delay(0.15 + i * 0.045).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback( func(): busy = false)
	set_title("Carroças em Fila · Fase %d de %d" % [p + 1, PHASES.size()])
	canvas.queue_redraw()


func _car_center(c: Dictionary) -> Vector2:
	var l: int = c["len"]
	var d: int = c["dir"]
	var ext: = Vector2(l, 1) if d % 2 == 0 else Vector2(1, l)
	return board_o + (Vector2(c["x"], c["y"]) + ext * 0.5) * cell


func car_at(pos: Vector2) -> int:
	var f: = (pos - board_o) / cell
	var p: = Vector2i(floori(f.x), floori(f.y))
	if p.x < 0 or p.y < 0 or p.x >= n or p.y >= n:
		return -1
	var occ: = occupancy(n, cars)
	return occ[p.y * n + p.x]



func car_point(i: int) -> Vector2:
	return canvas.get_global_transform() * _car_center(cars[i])


func _input_board(ev: InputEvent) -> void :
	if done or busy:
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var i: = car_at(ev.position)
		if i >= 0:
			tap(i)



func tap(i: int) -> bool:
	if done or busy or i < 0 or i >= cars.size() or cars[i]["out"] or locks.has(i):
		return false
	taps += 1
	total_taps += 1
	var nd: Node2D = nodes[i]
	ripples.append({"p": nd.position, "t": 0.0})
	var c: Dictionary = cars[i]
	var s: = slide(n, cars, i)
	var dirv: = Vector2(DIRS[int(c["dir"])])
	var l: int = c["len"]
	var dist: int = s["dist"]
	locks[i] = true
	moving += 1
	carl.move_child(nd, -1)
	var tw: = create_tween()
	tw.tween_property(nd, "scale", Vector2(1.08, 0.9), 0.06)
	tw.tween_property(nd, "scale", Vector2.ONE, 0.08)
	if s["exit"]:
		c["out"] = true
		var far: = (dist + l * 0.5 + 2.5) * cell + ring
		var dur: = 0.22 + far / 1500.0
		tw.tween_property(nd, "position", nd.position + dirv * far, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(nd, "modulate:a", 0.0, dur * 0.4).set_delay(dur * 0.45)
		tw.tween_callback( func():
			nd.hide()
			moving -= 1
			locks.erase(i))
		if remaining(cars) == 0:
			_phase_clear(dur + 0.2)
	else:
		var p0: = nd.position
		var hitp: = p0 + dirv * (dist * cell + 5.0)
		var perp: = Vector2( - dirv.y, dirv.x)
		var hit: int = s["hit"]
		bumping += 1
		tw.tween_property(nd, "position", hitp, 0.07 + dist * 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback( func(): _bump(hitp + dirv * (l * cell * 0.5), hit))
		for k in 4:
			var amp: = 4.0 - k
			tw.tween_property(nd, "position", hitp - dirv * 6.0 + perp * amp * (1 if k % 2 == 0 else -1), 0.04)
		tw.tween_property(nd, "position", p0, 0.18 + dist * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback( func():
			moving -= 1
			bumping -= 1
			locks.erase(i))
	canvas.queue_redraw()
	return s["exit"]


func _bump(at: Vector2, hit: int) -> void :
	puffs.append({"p": at, "t": 0.0})
	if hit >= 0 and not locks.has(hit):
		var o: Node2D = nodes[hit]
		var r0: = o.rotation
		var tw: = create_tween()
		tw.tween_property(o, "rotation", r0 + 0.07, 0.05)
		tw.tween_property(o, "rotation", r0 - 0.05, 0.07)
		tw.tween_property(o, "rotation", r0, 0.08)


func _phase_clear(delay: float) -> void :
	busy = true
	var count: int = PHASES[phase][1]
	var s: = stars_for(taps, count)
	stars.append(s)
	canvas.queue_redraw()
	await wait(delay)
	var last: = phase + 1 >= PHASES.size()
	banner = "Fim de festa!" if last else "Pátio limpo!"
	banner_stars = s
	var tw: = create_tween()
	tw.tween_method(_set_banner, 0.01, 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await wait(1.3)
	if last:
		finish(true, rewards_for(stars), score_for(stars))
		return
	var tw2: = create_tween()
	tw2.tween_method(_set_banner, 1.0, 0.0, 0.2)
	await wait(0.22)
	banner_k = 0.0
	_start_phase(phase + 1)


func _set_banner(v: float) -> void :
	banner_k = v
	fxl.queue_redraw()


func quit() -> void :
	if stars.is_empty():
		finish(false, {}, 0)
	else:
		finish(true, rewards_for(stars), score_for(stars))


func autoplay() -> void :
	await wait(0.6)
	var showed_bump: = false
	while not done:
		if busy or bumping > 0 or cars.is_empty():
			await get_tree().process_frame
			continue
		if not showed_bump:

			showed_bump = true
			var pick: = -1
			for i in cars.size():
				if cars[i]["out"]:
					continue
				var s: = slide(n, cars, i)
				if not s["exit"] and (pick < 0 or int(s["dist"]) > 0):
					pick = i
					if int(s["dist"]) > 0:
						break
			if pick >= 0:
				tap(pick)
				await wait(0.4)
				continue
		var order: = solve(n, cars)
		if order.is_empty():
			break
		tap(order[0])
		await wait(0.28)
	if not done:
		quit()



func _sb(fill: Color, border: Color, radius: int, bw: int) -> StyleBoxFlat:
	var key: = "%s|%s|%d|%d" % [fill.to_html(), border.to_html(), radius, bw]
	if not sbs.has(key):
		var s: = StyleBoxFlat.new()
		s.bg_color = fill
		s.border_color = border
		s.set_border_width_all(bw)
		s.set_corner_radius_all(radius)
		s.anti_aliasing = true
		sbs[key] = s
	return sbs[key]


func _rbox(r: Rect2, fill: Color, border: Color, radius: = 8, bw: = 3) -> void :
	if r.size.x <= 1 or r.size.y <= 1:
		return
	ci.draw_style_box(_sb(fill, border, radius, bw), r)


func _disc(p: Vector2, r: float, fill: Color, line: = 2.5) -> void :
	ci.draw_circle(p, r + line, Ui.INK)
	ci.draw_circle(p, r, fill)


func _ellipse(p: Vector2, rx: float, ry: float, rot: = 0.0) -> PackedVector2Array:
	var pts: = PackedVector2Array()
	for k in 16:
		var a: = TAU * k / 16.0
		pts.append(p + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts


func _text(pos: Vector2, t: String, size: int, col: Color, width: = -1.0, align: = HORIZONTAL_ALIGNMENT_LEFT, outline: = 0) -> void :
	if outline > 0:
		ci.draw_string_outline(font, pos, t, align, width, size, outline, Ui.INK)
	ci.draw_string(font, pos, t, align, width, size, col)


func _star(p: Vector2, r: float, on: bool) -> void :
	var pts: = PackedVector2Array()
	for k in 10:
		var a: = - PI * 0.5 + PI * k / 5.0
		pts.append(p + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.46))
	var shadow: = PackedVector2Array()
	for q in pts:
		shadow.append(q + Vector2(2, 4))
	ci.draw_colored_polygon(shadow, Color(0, 0, 0, 0.18))
	ci.draw_colored_polygon(pts, Ui.GOLD if on else Color(0.84, 0.78, 0.66))
	var line: = pts.duplicate()
	line.append(pts[0])
	ci.draw_polyline(line, Ui.INK, 3.0, true)
	if on:
		ci.draw_circle(p + Vector2( - r * 0.22, - r * 0.2), r * 0.16, Color(1, 1, 1, 0.7))


func _make_deco() -> void :
	var r: = RandomNumberGenerator.new()
	r.seed = int(ctx.get("seed", 7)) + phase * 77
	deco.clear()
	var br: = _board_rect()
	for k in 10 + n * 3:
		deco.append({"k": "pedra", "p": br.position + Vector2(r.randf(), r.randf()) * br.size, "r": r.randf_range(2.0, 4.5)})
	for k in n:
		deco.append({"k": "trilha", "p": br.position + Vector2(r.randf(), r.randf()) * br.size, "a": r.randf() * PI, "s": r.randf_range(18, 40)})
	var outer: = br.grow(ring)
	for k in 26 + n * 2:
		var p: = outer.position + Vector2(r.randf(), r.randf()) * outer.size
		if br.grow(8).has_point(p):
			continue
		deco.append({"k": "flor" if r.randf() < 0.3 else "tufo", "p": p, "c": r.randi() % 3})


func _paint() -> void :
	ci = canvas
	_layout()
	_paint_panel()
	var br: = _board_rect()
	var outer: = br.grow(ring)

	_rbox(Rect2(outer.position + Vector2(6, 10), outer.size), Color(0, 0, 0, 0.3), Color(0, 0, 0, 0), 26, 0)
	_rbox(outer, GRASS, Ui.INK, 26, 4)
	_rbox(outer.grow(-5), GRASS, GRASS.lightened(0.18), 22, 2)

	var gw: = cell * 1.5
	var mid: = br.get_center()
	for side in 4:
		var rr: Rect2
		match side:
			0: rr = Rect2(br.end.x - 4, mid.y - gw * 0.5, ring + 4, gw)
			1: rr = Rect2(mid.x - gw * 0.5, br.end.y - 4, gw, ring + 4)
			2: rr = Rect2(outer.position.x, mid.y - gw * 0.5, ring + 4, gw)
			_: rr = Rect2(mid.x - gw * 0.5, outer.position.y, gw, ring + 4)
		ci.draw_rect(rr, DIRT.darkened(0.06))
	for f: Dictionary in deco:
		var p: Vector2 = f["p"]
		if _deco_ia(f):
			continue
		match f["k"]:
			"tufo":
				var gc: = GRASS.darkened(0.25)
				ci.draw_line(p, p + Vector2(-4, -7), gc, 2.0, true)
				ci.draw_line(p, p + Vector2(0, -9), gc, 2.0, true)
				ci.draw_line(p, p + Vector2(4, -7), gc, 2.0, true)
			"flor":
				var fc: Color = [Color(1, 1, 1), Color(1, 0.85, 0.2), Color(0.95, 0.5, 0.7)][int(f["c"])]
				for k in 5:
					ci.draw_circle(p + Vector2(3.2, 0).rotated(TAU * k / 5.0), 2.4, fc)
				ci.draw_circle(p, 1.8, Color(0.95, 0.6, 0.1))

	_rbox(Rect2(br.position + Vector2(0, 4), br.size), DIRT.darkened(0.35), Color(0, 0, 0, 0), 12, 0)
	_rbox(br, DIRT, DIRT.darkened(0.4), 12, 3)
	for y in n:
		for x in n:
			if (x + y) % 2 == 0:
				ci.draw_rect(Rect2(br.position + Vector2(x, y) * cell, Vector2(cell, cell)).grow(-1.5), Color(1, 1, 1, 0.06))
	for f: Dictionary in deco:
		var p: Vector2 = f["p"]
		if f["k"] == "pedra" and _deco_ia(f):
			continue
		match f["k"]:
			"pedra":
				var rr: float = f["r"]
				ci.draw_circle(p + Vector2(1, 1.5), rr, DIRT.darkened(0.3))
				ci.draw_circle(p, rr, DIRT.lightened(0.22))
			"trilha":
				var a: float = f["a"]
				var s: float = f["s"]
				var v: = Vector2(cos(a), sin(a)) * s
				var o: = Vector2( - v.y, v.x).normalized() * 5.0
				ci.draw_line(p - v * 0.5 + o, p + v * 0.5 + o, DIRT.darkened(0.12), 3.0, true)
				ci.draw_line(p - v * 0.5 - o, p + v * 0.5 - o, DIRT.darkened(0.12), 3.0, true)
	_paint_fence(outer.grow( - ring * 0.32), gw)


func _deco_ia(f: Dictionary) -> bool:
	var k: String = f["k"]
	if k == "trilha":
		return false
	var t: Texture2D = SPR.tex("carrocas", k)
	if t == null:
		return false
	var p: Vector2 = f["p"]
	match k:
		"pedra":
			var rr: float = f["r"]
			SPR.draw(ci, t, p + Vector2(0, rr * 0.8), rr * 2.0)
		"flor":
			var fc: Color = [Color(1, 1, 1), Color(1, 0.9, 0.5), Color(1, 0.7, 0.85)][int(f["c"])]
			SPR.draw(ci, t, p + Vector2(0, 4), 15.0, 1.0, fc)
		_:
			SPR.draw(ci, t, p + Vector2(0, 1), 12.0)
	return true


func _paint_fence(fr: Rect2, gw: float) -> void :
	var mid: = fr.get_center()
	var corners: = [fr.position, Vector2(fr.end.x, fr.position.y), fr.end, Vector2(fr.position.x, fr.end.y)]
	for side in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var horiz: = side % 2 == 0
		var m: = Vector2(mid.x, a.y) if horiz else Vector2(a.x, mid.y)
		var u: = (b - a).normalized()
		var g0: = m - u * (gw * 0.5 + 4)
		var g1: = m + u * (gw * 0.5 + 4)
		for seg: Array in [[a, g0], [g1, b]]:
			var s0: Vector2 = seg[0]
			var s1: Vector2 = seg[1]
			ci.draw_line(s0, s1, Ui.INK, 9.0)
			ci.draw_line(s0, s1, PLANK, 5.0)
			ci.draw_line(s0 - Vector2(0, 1.2), s1 - Vector2(0, 1.2), PLANK.lightened(0.3), 1.5)
			var sl: = s0.distance_to(s1)
			var k: = maxi(1, roundi(sl / cell))
			for j in k + 1:
				var p: = s0.lerp(s1, float(j) / k)
				_rbox(Rect2(p - Vector2(6, 6), Vector2(12, 12)), PLANK.darkened(0.12), Ui.INK, 3, 2)
				ci.draw_rect(Rect2(p - Vector2(3, 4), Vector2(5, 2)), Color(1, 1, 1, 0.35))

		var out_v: = Vector2(u.y, - u.x)
		for e: Array in [[g0, -1.0], [g1, 1.0]]:
			var p: Vector2 = e[0]
			var sgn: float = e[1]
			var leaf: = p + ( - out_v + u * sgn * 0.45).normalized() * minf(gw * 0.4, ring * 0.62)
			ci.draw_line(p, leaf, Ui.INK, 8.0)
			ci.draw_line(p, leaf, Ui.WOOD.lightened(0.1), 4.0)
			_rbox(Rect2(p - Vector2(8, 8), Vector2(16, 16)), Ui.WOOD.darkened(0.2), Ui.INK, 4, 2)
			ci.draw_circle(p, 4.0, Ui.GOLD)


func _paint_panel() -> void :
	var pr: = Rect2(28, 18, 296, _area().y - 40)
	_rbox(Rect2(pr.position + Vector2(5, 8), pr.size), Color(0, 0, 0, 0.3), Color(0, 0, 0, 0), 20, 0)
	_rbox(pr, Ui.PAPER, Ui.INK, 20, 4)
	var x: = pr.position.x + 24
	var w: = pr.size.x - 48
	var count: int = PHASES[phase][1]
	_text(Vector2(x, 58), "Fase", 22, Ui.WOOD.darkened(0.35))
	_text(Vector2(x, 104), "%d de %d" % [phase + 1, PHASES.size()], 44, Ui.INK)

	for k in PHASES.size():
		var p: = Vector2(x + w - 74 + k * 37, 84)
		var col: = Color(0.8, 0.76, 0.68)
		if k < stars.size():
			col = Ui.GREEN
		elif k == phase:
			col = Ui.GOLD
		_disc(p, 13, col)
		_text(p + Vector2(-13, 7), str(k + 1), 18, Ui.PAPER if k < stars.size() else Ui.INK, 26, HORIZONTAL_ALIGNMENT_CENTER)
	ci.draw_line(Vector2(x, 126), Vector2(x + w, 126), Ui.WOOD.lightened(0.2), 2.0)
	_text(Vector2(x, 160), "Toques", 22, Ui.WOOD.darkened(0.35))
	_text(Vector2(x, 206), str(taps), 44, Ui.INK)
	_text(Vector2(x + w * 0.5, 160), "No pátio", 22, Ui.WOOD.darkened(0.35))
	_text(Vector2(x + w * 0.5, 206), "%d/%d" % [remaining(cars), count], 44, Ui.INK)

	var can: = stars_for(taps + remaining(cars), count) if not cars.is_empty() else 3
	if phase < stars.size():
		can = stars[phase]
	_text(Vector2(x, 250), "Estrelas da fase", 20, Ui.WOOD.darkened(0.35))
	for k in 3:
		_star(Vector2(x + 40 + k * 84, 292), 30, k < can)
	_text(Vector2(x, 352), "Até %d toques: 3 estrelas" % count, 17, Ui.INK.lightened(0.25))
	ci.draw_line(Vector2(x, 370), Vector2(x + w, 370), Ui.WOOD.lightened(0.2), 2.0)
	var rw: = rewards_for(stars)
	_text(Vector2(x, 402), "Prêmio até agora", 20, Ui.WOOD.darkened(0.35))
	_text(Vector2(x, 438), "%d moedas · %d madeira" % [rw["moedas"], rw["madeira"]], 22, Ui.GREEN.darkened(0.3))
	ci.draw_multiline_string(font, Vector2(x, 486), "Toque num veículo: ele anda para onde a seta aponta. Se tiver alguém na frente... PÓ!", 
		HORIZONTAL_ALIGNMENT_LEFT, w, 18, -1, Ui.INK.lightened(0.15))


func _paint_fx() -> void :
	ci = fxl
	for f: Dictionary in ripples:
		var t: float = f["t"]
		ci.draw_arc(f["p"], 10.0 + t * 36.0, 0, TAU, 28, Color(1, 1, 1, (1.0 - t) * 0.85), 4.0, true)
	for f: Dictionary in puffs:
		var t: float = f["t"]
		var p: Vector2 = f["p"]
		var a: = 1.0 - t
		for k in 6:
			var o: = Vector2(cos(TAU * k / 6.0 + 0.4), sin(TAU * k / 6.0 + 0.4)) * (6.0 + t * 26.0)
			ci.draw_circle(p + o, 9.0 + t * 8.0, Color(0.55, 0.42, 0.28, a * 0.55))
			ci.draw_circle(p + o * 0.8 - Vector2(2, 2), 6.0 + t * 6.0, Color(0.93, 0.85, 0.7, a * 0.8))
		var tp: = p + Vector2(-30, -26 - t * 34.0)
		ci.draw_string_outline(font, tp, "PÓ!", HORIZONTAL_ALIGNMENT_CENTER, 60, 30, 8, Color(Ui.INK, a))
		ci.draw_string(font, tp, "PÓ!", HORIZONTAL_ALIGNMENT_CENTER, 60, 30, Color(1.0, 0.92, 0.6, a))
	if banner_k > 0.0:
		var c: = _board_rect().get_center()
		ci.draw_set_transform(c, 0.0, Vector2.ONE * banner_k)
		var r: = Rect2(-220, -92, 440, 184)
		_rbox(Rect2(r.position + Vector2(6, 10), r.size), Color(0, 0, 0, 0.3), Color(0, 0, 0, 0), 24, 0)
		_rbox(r, Ui.PAPER, Ui.INK, 24, 5)
		_text(Vector2(-220, -30), banner, 44, Ui.GREEN.darkened(0.1), 440, HORIZONTAL_ALIGNMENT_CENTER, 0)
		for k in 3:
			_star(Vector2(-80 + k * 80, 34), 30, k < banner_stars)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



func _draw_car(nd: Node2D, i: int) -> void :
	if i >= cars.size():
		return
	ci = nd
	var c: Dictionary = cars[i]
	var l: int = c["len"]
	var lp: = l * cell - 10.0
	var w: = cell - 16.0
	var col: Color = COLORS[int(c["col"])]
	var so: = Vector2(5, 8).rotated( - nd.rotation)
	_rbox(Rect2(Vector2( - lp * 0.5, - w * 0.5 - 2) + so, Vector2(lp, w + 4)), Color(0, 0, 0, 0.2), Color(0, 0, 0, 0), 10, 0)
	var x0: = - lp * 0.5
	var x1: = lp * 0.5
	if _car_ia(c, x0, x1, w, col):
		_arrow(Vector2.ZERO if c["kind"] != "comboio" else Vector2(x0 + (lp - cell) * 0.5, 0), w)
		return
	match c["kind"]:
		"trator":
			_tractor(x0, x1, w, col)
		"comboio":
			var split: = x1 - cell * 0.95
			ci.draw_line(Vector2(split - 12, 0), Vector2(split + 6, 0), Ui.INK, 6.0)
			ci.draw_line(Vector2(split - 12, 0), Vector2(split + 6, 0), Color(0.45, 0.45, 0.48), 3.0)
			_cart(x0, split - 8, w, col.lightened(0.1), c["cargo"], false)
			_tractor(split, x1, w, col)
		_:
			_cart(x0, x1, w, col, c["cargo"], true)
	_arrow(Vector2.ZERO if c["kind"] != "comboio" else Vector2(x0 + (lp - cell) * 0.5, 0), w)


func _car_ia(c: Dictionary, x0: float, x1: float, w: float, col: Color) -> bool:
	var tr: Texture2D = SPR.tex("carrocas", "trator")
	var c2: Texture2D = SPR.tex("carrocas", "carroca2")
	var c3: Texture2D = SPR.tex("carrocas", "carroca3")
	if tr == null or c2 == null or c3 == null:
		return false
	var tint: = col.lerp(Color.WHITE, 0.12)
	match c["kind"]:
		"trator":
			ci.draw_texture_rect(tr, Rect2(x0, - w * 0.5 - 4, x1 - x0, w + 8), false, tint)
		"comboio":
			var split: = x1 - cell * 0.95
			ci.draw_line(Vector2(split - 12, 0), Vector2(split + 6, 0), Ui.INK, 6.0)
			ci.draw_line(Vector2(split - 12, 0), Vector2(split + 6, 0), Color(0.45, 0.45, 0.48), 3.0)
			_cart_ia(c2, x0, split - 4, w, col.lightened(0.1).lerp(Color.WHITE, 0.12), c["cargo"])
			ci.draw_texture_rect(tr, Rect2(split, - w * 0.5 - 4, x1 - split, w + 8), false, tint)
		_:
			_cart_ia(c2 if int(c["len"]) < 3 else c3, x0, x1, w, tint, c["cargo"])
	return true


func _cart_ia(t: Texture2D, x0: float, x1: float, w: float, tint: Color, cargo: String) -> void :
	var r: = Rect2(x0, - w * 0.5 - 3, x1 - x0, w + 6)
	ci.draw_texture_rect(t, r, false, tint)
	var ct: Texture2D = SPR.tex("carrocas", cargo)
	if ct == null:
		return
	var bed: = Rect2(r.position.x + r.size.x * 0.05, r.position.y + r.size.y * 0.2, r.size.x * 0.78, r.size.y * 0.6)
	var asp: = float(ct.get_width()) / ct.get_height()
	var cw: = bed.size.y * asp
	var k: = maxi(1, int(round(bed.size.x / cw)))
	var step: = bed.size.x / k
	for j in k:
		SPR.draw_fit(ci, ct, Rect2(bed.position.x + step * j, bed.position.y, step, bed.size.y))


func _wheel(p: Vector2, s: Vector2) -> void :
	_rbox(Rect2(p - s * 0.5, s), Color(0.2, 0.16, 0.14), Ui.INK, 4, 2)
	var k: = maxi(2, int(s.x / 6.0))
	for j in k:
		var x: = p.x - s.x * 0.5 + (j + 0.5) * s.x / k
		ci.draw_line(Vector2(x, p.y - s.y * 0.3), Vector2(x, p.y + s.y * 0.3), Color(0.42, 0.38, 0.36), 1.5)


func _tractor(x0: float, x1: float, w: float, col: Color) -> void :
	var ln: = x1 - x0
	for s: float in [-1.0, 1.0]:
		_wheel(Vector2(x0 + ln * 0.28, s * (w * 0.5 - 1)), Vector2(ln * 0.4, 13))
		_wheel(Vector2(x0 + ln * 0.8, s * w * 0.33), Vector2(ln * 0.22, 9))

	var hood: = Rect2(x0 + ln * 0.4, - w * 0.3, ln * 0.6, w * 0.6)
	_rbox(hood, col, Ui.INK, 7, 3)
	for k in 3:
		var y: = - w * 0.15 + k * w * 0.15
		ci.draw_line(Vector2(x1 - 11, y), Vector2(x1 - 4, y), col.darkened(0.45), 2.0)
	ci.draw_circle(Vector2(x1 - 6, - w * 0.24), 3.0, Color(1, 0.95, 0.6))
	ci.draw_circle(Vector2(x1 - 6, w * 0.24), 3.0, Color(1, 0.95, 0.6))
	ci.draw_line(Vector2(hood.position.x + 6, - w * 0.22), Vector2(x1 - 14, - w * 0.22), Color(1, 1, 1, 0.45), 2.0)
	_disc(Vector2(x0 + ln * 0.58, w * 0.14), 3.0, Color(0.35, 0.35, 0.38), 1.5)

	var cab: = Rect2(x0 + 2, - w * 0.44, ln * 0.48, w * 0.88)
	_rbox(cab, col.darkened(0.22), Ui.INK, 8, 3)
	_rbox(cab.grow(-5), Color(1, 0.97, 0.9), col.darkened(0.4), 6, 2)
	ci.draw_line(cab.position + Vector2(9, 9), cab.position + Vector2(cab.size.x - 9, 9), Color(1, 1, 1, 0.9), 2.0)


func _cart(x0: float, x1: float, w: float, col: Color, cargo: String, shafts: bool) -> void :
	var bx1: = x1 - (16.0 if shafts else 0.0)
	var bl: = bx1 - x0
	var wl: = minf(26.0, bl * 0.3)
	var spots: = [0.5] if bl < cell * 1.4 else [0.25, 0.75]
	for s: float in [-1.0, 1.0]:
		for f: float in spots:
			_wheel(Vector2(x0 + bl * f, s * (w * 0.5 - 1)), Vector2(wl, 11))
	if shafts:
		for s: float in [-1.0, 1.0]:
			ci.draw_line(Vector2(bx1 - 4, s * w * 0.24), Vector2(x1, s * w * 0.12), Ui.INK, 7.0)
			ci.draw_line(Vector2(bx1 - 4, s * w * 0.24), Vector2(x1, s * w * 0.12), PLANK, 3.5)
		ci.draw_line(Vector2(x1 - 2, - w * 0.16), Vector2(x1 - 2, w * 0.16), Ui.INK, 5.0)
	var bd: = Rect2(x0, - w * 0.5 + 2, bl, w - 4)
	_rbox(bd, col, Ui.INK, 8, 3)
	ci.draw_line(Vector2(x0 + 9, - w * 0.5 + 6), Vector2(bx1 - 9, - w * 0.5 + 6), Color(1, 1, 1, 0.45), 2.0)
	var bed: = bd.grow(-6)
	_rbox(bed, PLANK, PLANK.darkened(0.35), 4, 2)
	for k in 2:
		var y: = bed.position.y + bed.size.y * (k + 1) / 3.0
		ci.draw_line(Vector2(bed.position.x + 3, y), Vector2(bed.end.x - 3, y), PLANK.darkened(0.25), 1.5)
	_cargo(bed.grow(-2), cargo)


func _cargo(r: Rect2, cargo: String) -> void :
	match cargo:
		"feno":
			var k: = maxi(1, int(r.size.x / (r.size.y * 0.95)))
			var bw: = r.size.x / k
			for j in k:
				var b: = Rect2(r.position.x + j * bw + 1.5, r.position.y, bw - 3, r.size.y)
				_rbox(b, HAY, Color(0.62, 0.45, 0.12), 5, 2)
				for t in 2:
					var x: = b.position.x + b.size.x * (t + 1) / 3.0
					ci.draw_line(Vector2(x, b.position.y + 2), Vector2(x, b.end.y - 2), Color(0.66, 0.38, 0.12), 2.0)
				ci.draw_line(b.position + Vector2(4, 4), b.position + Vector2(b.size.x - 6, 4), Color(1, 1, 0.85, 0.8), 1.5)
				ci.draw_line(b.position + Vector2(5, b.size.y * 0.55), b.position + Vector2(9, b.size.y * 0.7), Color(0.8, 0.62, 0.2), 1.5)
		"abobora":
			var rad: = r.size.y * 0.42
			var k: = maxi(1, int(r.size.x / (rad * 2.1)))
			var step: = r.size.x / k
			for j in k:
				var p: = Vector2(r.position.x + step * (j + 0.5), r.get_center().y + (2.0 if j % 2 == 0 else -2.0))
				_disc(p, rad, PUMPKIN, 2.5)
				for t in 6:
					var a: = TAU * t / 6.0 + 0.3
					ci.draw_line(p + Vector2(cos(a), sin(a)) * rad * 0.3, p + Vector2(cos(a), sin(a)) * rad * 0.92, PUMPKIN.darkened(0.25), 1.5)
				ci.draw_circle(p + Vector2( - rad * 0.38, - rad * 0.38), rad * 0.2, Color(1, 1, 1, 0.5))
				_rbox(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(0.3, 0.6, 0.2), Ui.INK, 2, 1)
		_:

			_rbox(r, Color(0.95, 0.85, 0.5), Color(0.7, 0.55, 0.2), 6, 2)
			var ry: = r.size.y * 0.22
			var rx: = ry * 0.78
			var k: = maxi(1, int(r.size.x / (rx * 2.4)))
			var step: = r.size.x / k
			for j in k:
				for row in 2:
					var p: = Vector2(r.position.x + step * (j + 0.25 + row * 0.5), r.position.y + r.size.y * (0.3 + row * 0.42))
					if p.x + rx > r.end.x:
						continue
					var pts: = _ellipse(p, rx, ry, 0.3)
					ci.draw_colored_polygon(pts, Color(1, 0.97, 0.88))
					var line: = pts.duplicate()
					line.append(pts[0])
					ci.draw_polyline(line, Ui.INK, 2.0, true)
					ci.draw_circle(p + Vector2( - rx * 0.3, - ry * 0.35), rx * 0.25, Color(1, 1, 1, 0.9))


func _arrow(p: Vector2, w: float) -> void :
	var r: = w * 0.3
	ci.draw_circle(p + Vector2(1, 2), r + 3, Color(0, 0, 0, 0.25))
	_disc(p, r, Ui.PAPER, 3.0)
	var pts: = PackedVector2Array([Vector2(r * 0.68, 0), Vector2( - r * 0.05, - r * 0.6), Vector2( - r * 0.05, - r * 0.24), 
		Vector2( - r * 0.62, - r * 0.24), Vector2( - r * 0.62, r * 0.24), Vector2( - r * 0.05, r * 0.24), Vector2( - r * 0.05, r * 0.6)])
	for k in pts.size():
		pts[k] += p
	ci.draw_colored_polygon(pts, Ui.INK)
