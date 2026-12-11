extends "res://scripts/minigames/base.gd"





const INFO: = {"name": "Bando do Imperador", "genre": "corredor de multidão", "level": 2, "island": "", 
	"desc": "Guie o bando pelos portões certos, desvie das armadilhas e derrote o Corvo-Rei.", 
	"cost": {"energia": 1}, "hint": "ovos e moedas"}

const W: = 4.0
const F: = 855.0
const CAM_H: = 4.0
const CAM_BACK: = 9.0
const SPEED: = 13.0
const MAX_SHOW: = 90
const MAX_N: = 999
const SPACING: = 22.0
const FIRST_Z: = 34.0
const PATTERN: = ["gates", "obst", "gates", "crows", "gates", "obst", "crows", "gates", "obst", "gates", "crows", "gates"]
const AUTO_LIMIT: = 44.0

const INK: = Color(0.2, 0.1, 0.07)
const SPR = preload("res://scripts/minigames/sprites.gd")
const MIP: = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
# enfeite da beira da estrada (k % 4) -> sprite IA e altura (em unidades de s)
const DECOR_IA: = [["arbusto", 1.3], ["girassol", 1.9], ["feno", 0.95], ["arbusto_fruta", 1.3]]
const GOOD: = Color(0.24, 0.58, 1.0)
const BAD: = Color(0.95, 0.3, 0.24)

var track: Array = []
var n: = 5
var start_n: = 5
var at_boss: = 0
var ev_i: = 0
var bz: = 0.0
var cx: = 0.0
var steer: = 0.0
var state: = "intro"
var timer: = 0.8
var t: = 0.0
var auto: = false
var auto_t: = 0.0
var auto_cache: = {}
var win: = false
var foe: = 0
var foe_z: = 0.0
var tick_acc: = 0.0
var step_k: = 1
var boss_hit: = 0.0
var off: = PackedVector2Array()
var vel: = PackedVector2Array()
var age: = PackedFloat32Array()
var parts: Array = []
var dragging: = false
var canvas: Control
var font: Font
var sb_badge: StyleBoxFlat
var sb_badge_red: StyleBoxFlat
var sb_panel: StyleBoxFlat
var hor: = 130.0
var mid: = 640.0
var tris: = Tris.new()
var hills: Array = []
var hills_sz: = Vector2.ZERO
var hills_hor: = -1.0



static func count_hens(animals: Array) -> int:
	var c: = 0
	for a: Dictionary in animals:
		if str(a.get("kind", "")) == "galinha":
			c += 1
	return maxi(5, c)


static func apply_op(v: int, op: String, k: int) -> int:
	var r: = v
	match op:
		"+": r = v + k
		"x": r = v * k
		"-": r = v - k
		"/": r = int(v / float(k))
	return clampi(r, 0, MAX_N)


static func op_text(op: Array) -> String:
	var sym: = {"+": "+", "x": "×", "-": "−", "/": "÷"}
	return "%s%d" % [sym[op[0]], int(op[1])]


static func op_good(op: Array) -> bool:
	return op[0] == "+" or op[0] == "x"


static func best_gate(v: int, ops: Array) -> int:
	return 0 if apply_op(v, ops[0][0], ops[0][1]) >= apply_op(v, ops[1][0], ops[1][1]) else 1



static func spread(m: int) -> float:
	return minf(0.34, 2.3 / sqrt(maxf(1.0, m)))


static func slot(i: int, m: int) -> Vector2:
	var r: = spread(m) * sqrt(i + 0.5)
	var a: = i * 2.39996
	return Vector2(cos(a) * r, sin(a) * r * 0.62)


static func radius_for(m: int) -> float:
	return spread(m) * sqrt(m + 0.5)


static func shown(v: int) -> int:
	return mini(v, MAX_SHOW)



static func hazard(ob: Dictionary, tm: float) -> Vector2:
	if ob["type"] == "scare":
		var half: float = float(ob["L"]) * absf(cos(float(ob["ph"]) + float(ob["w"]) * tm))
		return Vector2(float(ob["cx"]) - half, float(ob["cx"]) + half)
	return Vector2(float(ob["x0"]), float(ob["x1"]))



static func obstacle_loss(ob: Dictionary, xs: Array, v: int, tm: float) -> Dictionary:
	var hz: = hazard(ob, tm)
	var hit: = []
	for i in xs.size():
		var x: float = xs[i]
		if x >= hz.x - 0.12 and x <= hz.y + 0.12:
			hit.append(i)
	if ob["type"] == "mud":

		var keep: = []
		for j in hit.size():
			if j % 2 == 0:
				keep.append(hit[j])
		hit = keep
	var lost: = 0
	if not xs.is_empty() and not hit.is_empty():
		lost = mini(v, ceili(v * float(hit.size()) / xs.size()))
	return {"lost": lost, "hit": hit}



static func fight(a: int, b: int) -> Array:
	return [maxi(0, a - b), maxi(0, b - a)]


static func rewards_for(final_n: int, won: bool) -> Dictionary:
	if final_n <= 0:
		return {}
	var m: = 2 if won else 1
	return {"ovos": clampi(ceili(final_n / 4.0), 1, 30) * m, "moedas": mini(150, final_n * 2) * m}


static func _gate_pair(r: RandomNumberGenerator) -> Array:
	var good: = [["+", 5 + 5 * r.randi_range(0, 3)], ["x", 2], ["+", 8], ["x", 2]]
	if r.randf() < 0.2:
		good.append(["x", 3])
	var bad: = [["-", 4 + 2 * r.randi_range(0, 4)], ["/", 2], ["-", 8]]
	var a: Array = good[r.randi() % good.size()]
	var b: Array
	if r.randf() < 0.55:
		b = bad[r.randi() % bad.size()]
	else:
		b = good[r.randi() % good.size()]
		while b == a:
			b = ["+", 3 + r.randi_range(1, 12)]
	return [a, b] if r.randf() < 0.5 else [b, a]



static func make_track(seed_v: int, start: int) -> Array:
	var r: = RandomNumberGenerator.new()
	r.seed = seed_v
	var ev: = []
	var z: = FIRST_Z
	for p: String in PATTERN:
		match p:
			"gates":
				ev.append({"type": "gates", "z": z, "ops": _gate_pair(r)})
			"crows":
				var sofar: = simulate(ev, start, true)
				ev.append({"type": "crows", "z": z, "n": maxi(2, int(int(sofar["n"]) * r.randf_range(0.2, 0.32)))})
			"obst":
				var k: = r.randi() % 3
				if k == 0:
					var side: = r.randi() % 3
					var x0: = - W
					var x1: = r.randf_range(-0.6, 0.4)
					if side == 1:
						x0 = r.randf_range(-0.4, 0.6)
						x1 = W
					elif side == 2:
						x0 = r.randf_range(-1.4, -1.0)
						x1 = - x0
					ev.append({"type": "fence", "z": z, "x0": x0, "x1": x1})
				elif k == 1:
					var c2: = r.randf_range(-2.2, 2.2)
					ev.append({"type": "mud", "z": z, "x0": c2 - 1.25, "x1": c2 + 1.25})
				else:
					ev.append({"type": "scare", "z": z, "cx": r.randf_range(-1.6, 1.6), "L": 2.3, "w": 2.1, "ph": r.randf() * TAU})
		z += SPACING
	var fin: = simulate(ev, start, true)
	ev.append({"type": "boss", "z": z + 4.0, "hp": maxi(4, int(int(fin["n"]) * 0.72))})
	return ev



static func best_x(ob: Dictionary, tm: float, m: int, cur: float) -> float:
	var lim: = W - radius_for(m) - 0.1
	var best: = cur
	var best_v: = INF
	var x: = - lim
	while x <= lim + 0.001:
		var xs: = []
		for i in m:
			xs.append(x + slot(i, m).x)
		var h: int = obstacle_loss(ob, xs, m, tm)["hit"].size()
		var v: = h * 10.0 + absf(x - cur) * 0.05
		if v < best_v:
			best_v = v
			best = x
		x += 0.1
	return best



static func simulate(tr: Array, start: int, smart: bool) -> Dictionary:
	var v: = start
	var x: = 0.0
	var tm: = 0.0
	for ev: Dictionary in tr:
		tm = float(ev["z"]) / SPEED
		match ev["type"]:
			"gates":
				var b: = best_gate(v, ev["ops"]) if smart else 0
				v = apply_op(v, ev["ops"][b][0], ev["ops"][b][1])
			"crows":
				v = fight(v, ev["n"])[0]
			"boss":
				return {"n": v, "win": v > int(ev["hp"])}
			_:
				var m: = shown(v)
				var lim: = W - radius_for(m) - 0.1
				x = best_x(ev, tm, m, x) if smart else clampf( - W, - lim, lim)
				var xs: = []
				for i in m:
					xs.append(x + slot(i, m).x)
				v -= int(obstacle_loss(ev, xs, v, tm)["lost"])
		if v <= 0:
			return {"n": 0, "win": false}
	return {"n": v, "win": false}



func build() -> void :
	font = L.font(800)
	sb_badge = Ui.sbox(Ui.PAPER, INK, 14, 3)
	sb_badge_red = Ui.sbox(Color(0.55, 0.12, 0.16), INK, 14, 3)
	sb_panel = Ui.sbox(Color(1, 0.96, 0.84, 0.92), INK, 16, 3)
	if st != null and "animals" in st:
		start_n = count_hens(st.animals)
	n = start_n
	track = make_track(int(ctx.get("seed", 7)), start_n)
	canvas = Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.clip_contents = true
	canvas.texture_filter = MIP
	canvas.draw.connect(_paint)
	canvas.gui_input.connect(_input)
	body.add_child(canvas)
	_sync_flock(Vector2.ZERO)
	set_process(true)


func _input(ev: InputEvent) -> void :
	if done:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		dragging = ev.pressed
	elif ev is InputEventMouseMotion and dragging:

		steer += ev.relative.x / (F / CAM_BACK) * 1.25


func _process(dt: float) -> void :
	if done or canvas == null:
		return
	dt = minf(dt, 0.05)
	t += dt
	if auto:
		auto_t += dt
		steer = move_toward(steer, _auto_target(), 6.5 * dt)
		if auto_t > AUTO_LIMIT and state != "end":
			_end_game(false)
	var lim: = W - radius_for(shown(n)) - 0.1
	steer = clampf(steer, - lim, lim)
	var ncx: = lerpf(cx, steer, 1.0 - exp(-9.0 * dt))
	var dx: = ncx - cx
	cx = ncx
	for i in off.size():
		off[i].x -= dx * 0.3
	match state:
		"intro":
			timer -= dt
			if timer <= 0.0:
				state = "run"
		"run":
			bz += SPEED * dt
			_check_events()
		"fight", "boss":
			_fight_tick(dt)
		"end":
			timer -= dt
			if timer <= 0.0:
				finish(win, rewards_for(at_boss, win), at_boss * (2 if win else 1))
				return
	_spring(dt)
	_tick_parts(dt)
	canvas.queue_redraw()


func _spring(dt: float) -> void :
	var m: = off.size()
	for i in m:
		var tg: = slot(i, m)
		var a: = (tg - off[i]) * 40.0 - vel[i] * 8.0
		vel[i] += a * dt
		off[i] += vel[i] * dt
		age[i] += dt


func _front() -> float:
	return radius_for(shown(n)) * 0.62



func _sync_flock(spawn: Vector2) -> void :
	var m: = shown(n)
	while off.size() < m:
		off.append(spawn + Vector2(randf_range(-0.3, 0.3), randf_range(-0.2, 0.3)))
		vel.append(Vector2(randf_range(-1, 1), 2.0))
		age.append(0.0)
	while off.size() > m:
		var k: = off.size() - 1
		_puff(_chick_screen(k), Color(1, 1, 1))
		off.remove_at(k)
		vel.remove_at(k)
		age.remove_at(k)


func _check_events() -> void :
	while ev_i < track.size():
		var ev: Dictionary = track[ev_i]
		var z: float = ev["z"]
		match ev["type"]:
			"gates":
				if bz < z:
					return
				_do_gate(ev)
			"crows":
				if bz + _front() < z - 1.1:
					return
				state = "fight"
				foe = ev["n"]
				foe_z = z
				step_k = maxi(1, ceili((n + foe) / 36.0))
				tick_acc = -0.15
				return
			"boss":
				if bz + _front() < z - 3.2:
					return
				state = "boss"
				at_boss = n
				foe = ev["hp"]
				foe_z = z
				step_k = maxi(1, ceili((n + foe) / 40.0))
				tick_acc = -0.4
				return
			_:
				if bz < z:
					return
				_do_obstacle(ev)
		ev_i += 1
		if n <= 0:
			_end_game(false)
			return


func _do_gate(ev: Dictionary) -> void :
	var side: = 0 if cx < 0.0 else 1
	var op: Array = ev["ops"][side]
	var before: = n
	n = apply_op(n, op[0], op[1])
	ev["hit"] = side
	ev["flash"] = t
	_float_text(op_text(op), _proj(cx, bz + 1.0, 2.4), GOOD if n >= before else BAD)
	_sync_flock(Vector2(0, _front()))


func _do_obstacle(ev: Dictionary) -> void :
	var xs: = []
	for i in off.size():
		xs.append(cx + off[i].x)
	var res: = obstacle_loss(ev, xs, n, t)
	ev["flash"] = t
	var hit: Array = res["hit"]
	hit.sort()
	hit.reverse()
	for i: int in hit:
		var p: = _chick_screen(i)
		parts.append({"k": "chick", "p": p, "v": Vector2(randf_range(-260, 260), randf_range(-520, -320)), "life": 1.1, "max": 1.1, "r": 0.0, "s": F / CAM_BACK})
		for j in 2:
			parts.append({"k": "feather", "p": p, "v": Vector2(randf_range(-150, 150), randf_range(-250, -60)), "life": 0.9, "max": 0.9, "r": randf() * TAU, "s": 1.0})
		off.remove_at(i)
		vel.remove_at(i)
		age.remove_at(i)
	var lost: int = res["lost"]
	if lost > 0:
		_float_text("−%d" % lost, _proj(cx, bz + 1.0, 2.4), BAD)
	n -= lost
	_sync_flock(Vector2.ZERO)


func _fight_tick(dt: float) -> void :
	tick_acc += dt
	boss_hit = maxf(0.0, boss_hit - dt)
	var target: = bz + _front() + (1.0 if state == "fight" else 2.4)
	foe_z = move_toward(foe_z, target, 6.0 * dt)
	while tick_acc >= 0.05:
		tick_acc -= 0.05
		var k: = mini(step_k, mini(n, foe))
		n -= k
		foe -= k
		var at: = _proj(cx + randf_range(-0.8, 0.8), (bz + _front() + foe_z) * 0.5, 0.4)
		if state == "boss":
			at = _proj(0.0, foe_z - 0.5, 1.6)
			boss_hit = 0.15
			for j in k:
				if off.size() > 0:
					parts.append({"k": "chick", "p": _chick_screen(off.size() - 1 - mini(j, off.size() - 1)), "v": (at - _chick_screen(0)) * 1.6 + Vector2(randf_range(-60, 60), -260), "life": 0.5, "max": 0.5, "r": 0.0, "s": F / CAM_BACK})
		_puff(at, Color(0.95, 0.95, 0.95))
		_sync_flock(Vector2.ZERO)
		if n <= 0:
			_end_game(false)
			return
		if foe <= 0:
			if state == "boss":
				_end_game(true)
			else:
				state = "run"
				ev_i += 1
			return


func _end_game(w: bool) -> void :
	if state == "end":
		return
	win = w
	if at_boss == 0:
		at_boss = n
	state = "end"
	timer = 1.8
	if win:
		var bp: = _proj(0.0, foe_z, 1.0)
		for i in 30:
			var a: = randf() * TAU
			parts.append({"k": "feather", "p": bp, "v": Vector2(cos(a), sin(a) - 0.5) * randf_range(120, 420), "life": 1.4, "max": 1.4, "r": randf() * TAU, "s": 1.0, "c": Color(0.3, 0.27, 0.42)})
		_puff(bp, Color(0.4, 0.36, 0.5))
		for i in 40:
			var c: Color = [Ui.GOLD, GOOD, BAD, Ui.GREEN, Color.WHITE][i % 5]
			parts.append({"k": "confetti", "p": Vector2(mid + randf_range(-300, 300), 220), "v": Vector2(randf_range(-300, 300), randf_range(-500, -150)), "life": 1.8, "max": 1.8, "r": randf() * TAU, "s": 1.0, "c": c})
	set_title("Bando do Imperador · %s" % ("o Corvo-Rei caiu!" if win else "o bando se dispersou"))



func _auto_target() -> float:
	if state != "run" and state != "intro":
		return steer
	for j in range(ev_i, track.size()):
		var ev: Dictionary = track[j]
		match ev["type"]:
			"gates":
				return - W * 0.5 if best_gate(n, ev["ops"]) == 0 else W * 0.5
			"crows", "boss":
				return 0.0
			_:


				var tc: = t + maxf(0.0, float(ev["z"]) - bz) / SPEED
				var key: = "%d_%d_%d" % [j, shown(n), int(tc * 4.0) if ev["type"] == "scare" else 0]
				if not auto_cache.has(key):
					auto_cache[key] = best_x(ev, tc, shown(n), steer)
				return auto_cache[key]
	return 0.0


func autoplay() -> void :
	auto = true
	while not done and is_inside_tree():
		await get_tree().process_frame



func _puff(p: Vector2, c: Color) -> void :
	parts.append({"k": "puff", "p": p, "v": Vector2(0, -30), "life": 0.4, "max": 0.4, "r": 0.0, "s": 1.0, "c": c})


func _float_text(s: String, p: Vector2, c: Color) -> void :
	parts.append({"k": "text", "p": p, "v": Vector2(0, -70), "life": 1.0, "max": 1.0, "r": 0.0, "s": 1.0, "c": c, "txt": s})


func _tick_parts(dt: float) -> void :
	var keep: = []
	for p: Dictionary in parts:
		p["life"] = float(p["life"]) - dt
		if float(p["life"]) <= 0.0:
			continue
		var v: Vector2 = p["v"]
		if p["k"] in ["chick", "feather", "confetti"]:
			v.y += (900.0 if p["k"] == "chick" else 260.0) * dt
		if p["k"] == "feather" or p["k"] == "confetti":
			v.x *= 0.98
		p["v"] = v
		p["p"] = (p["p"] as Vector2) + v * dt
		p["r"] = float(p["r"]) + dt * 6.0
		keep.append(p)
	parts = keep



func _cam_z() -> float:
	return bz - CAM_BACK


func _proj(x: float, z: float, h: = 0.0) -> Vector2:
	var d: = maxf(0.3, z - _cam_z())
	return Vector2(mid + F * x / d, hor + F * (CAM_H - h) / d)


func _scale(z: float) -> float:
	return F / maxf(0.3, z - _cam_z())


func _chick_screen(i: int) -> Vector2:
	if i < 0 or i >= off.size():
		return _proj(cx, bz)
	return _proj(cx + off[i].x, bz + off[i].y, 0.2)



func _paint() -> void :
	var sz: = canvas.size
	if sz.x < 50.0:
		return
	mid = sz.x * 0.5
	hor = sz.y * 0.2
	_sky(sz)
	_ground(sz)

	var items: = []
	var cz: = _cam_z()
	var k0: = int(floorf((cz + 6.0) / 7.0))
	for k in range(k0, k0 + 17):
		var z: = k * 7.0
		for s in [-1, 1]:
			var hsh: = absi((k * 73 + s * 31) % 5)
			var x: float = s * (W + 1.6 + (hsh % 3) * 0.9)
			items.append([z - cz, 0, [x, z, hsh]])
	for j in range(maxi(0, ev_i - 1), track.size()):
		var ev: Dictionary = track[j]
		var d: float = float(ev["z"]) - cz
		if ev["type"] in ["crows", "boss"] and j == ev_i and state in ["fight", "boss", "end"]:
			d = foe_z - cz
		if d < 6.8 or d > 130.0:
			continue
		items.append([d, 1, j])
	var m: = off.size()
	for i in m:
		items.append([bz + off[i].y - cz, 2, i])
	items.sort_custom( func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for it: Array in items:
		match it[1]:
			0: _decor(it[2])
			1: _event(it[2])
			2: _chick_i(it[2])
	_badge_flock()
	_parts_draw()
	_hud(sz)


func _sky(sz: Vector2) -> void :
	canvas.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(sz.x, 0), Vector2(sz.x, hor), Vector2(0, hor)]), 
		PackedColorArray([Color(0.38, 0.7, 1.0), Color(0.38, 0.7, 1.0), Color(0.83, 0.94, 1.0), Color(0.83, 0.94, 1.0)]))
	var sun: = Vector2(sz.x - 170, 46)
	canvas.draw_circle(sun, 52, Color(1, 0.95, 0.6, 0.35))
	var sol: = SPR.tex("bando", "sol")
	if sol != null:
		SPR.draw_fit(canvas, sol, Rect2(sun - Vector2(48, 48), Vector2(96, 96)))
	else:
		canvas.draw_circle(sun, 36, INK)
		canvas.draw_circle(sun, 33, Color(1.0, 0.86, 0.3))
		canvas.draw_circle(sun + Vector2(-9, -9), 11, Color(1, 1, 0.85))
	# nuvens: o mesmo desenho pronto no atlas, só muda a posição
	for c in 4:
		var x: = fmod(c * 360.0 + t * 12.0 + 80.0, sz.x + 300.0) - 150.0
		var y: = 30.0 + (c % 2) * 34.0
		bake().put(canvas, "nuvem", Rect2(-26, -38, 100, 70), _cloud, Vector2(x, y))

	# morros: pontos só mudam com o tamanho da tela
	if hills_sz != sz or hills_hor != hor:
		hills_sz = sz
		hills_hor = hor
		hills.clear()
		for layer in 2:
			var pts: = PackedVector2Array()
			pts.append(Vector2(0, hor + 2))
			for i in 33:
				var x: = i * sz.x / 32.0
				var y: = hor - (18.0 + layer * -8.0) - sin(i * 0.7 + layer * 2.0) * 10.0 - sin(i * 0.23 + layer) * 14.0
				pts.append(Vector2(x, minf(y, hor - 3.0)))
			pts.append(Vector2(sz.x, hor + 2))
			hills.append([pts, pts.slice(1, pts.size() - 1)])
	for layer in 2:
		var col: = Color(0.36, 0.66, 0.4) if layer == 0 else Color(0.3, 0.6, 0.3)
		canvas.draw_colored_polygon(hills[layer][0], col)
		canvas.draw_polyline(hills[layer][1], col.darkened(0.35), 2.5)

	var prog: = clampf(bz / float(track[track.size() - 1]["z"]), 0.0, 1.0)
	var cs: = 18.0 + prog * 26.0
	var base: = Vector2(mid, hor + 1)
	var dark: = Color(0.22, 0.17, 0.3)
	var cas: = SPR.tex("bando", "castelo")
	if cas != null:
		SPR.draw(canvas, cas, base + Vector2(0, 2), cs * 2.0)
		return
	for tw in [-1, 0, 1]:
		var w2: = cs * (0.32 if tw != 0 else 0.42)
		var h2: = cs * (1.0 if tw != 0 else 1.45)
		var r: = Rect2(base + Vector2(tw * cs * 0.55 - w2 * 0.5, - h2), Vector2(w2, h2))
		canvas.draw_rect(r.grow(2), INK)
		canvas.draw_rect(r, dark)
		var roof: = PackedVector2Array([r.position + Vector2(-3, 0), r.position + Vector2(w2 + 3, 0), r.position + Vector2(w2 * 0.5, - cs * 0.45)])
		canvas.draw_colored_polygon(roof, Color(0.55, 0.14, 0.2))
		canvas.draw_polyline(PackedVector2Array([roof[0], roof[2], roof[1], roof[0]]), INK, 2.0)
	canvas.draw_rect(Rect2(base + Vector2( - cs * 0.07, - cs * 0.45), Vector2(cs * 0.14, cs * 0.45)), Color(1, 0.8, 0.3))


# sprite IA desenhado dentro de uma página do atlas (o nó da página não herda o
# filtro do jogo: liga os mipmaps nele, senão o sprite reduzido serrilha)
static func _bake_spr(ci: CanvasItem, tex: Texture2D, r: Rect2, flip: = false) -> void :
	if ci.texture_filter != MIP:
		ci.texture_filter = MIP
	if flip:
		ci.draw_texture_rect(tex, Rect2(r.end.x, r.position.y, - r.size.x, r.size.y), false)
	else:
		ci.draw_texture_rect(tex, r, false)


# retângulo (pé no ponto zero) de um sprite com altura h
static func _foot_rect(tex: Texture2D, h: float) -> Rect2:
	var w: = h * tex.get_width() / float(tex.get_height())
	return Rect2(- w * 0.5, - h, w, h)


func _cloud(ci: CanvasItem) -> void :
	var nv: = SPR.tex("bando", "nuvem")
	if nv != null:
		var sz: = nv.get_size()
		var w: = 98.0
		var h: = w * sz.y / sz.x
		_bake_spr(ci, nv, Rect2(-25, 30 - h, w, h))
		return
	for pass_i in 2:
		for b: Vector3 in [Vector3(0, 0, 20), Vector3(24, -8, 24), Vector3(50, 0, 19), Vector3(25, 6, 18)]:
			ci.draw_circle(Vector2(b.x, b.y), b.z + (2.5 if pass_i == 0 else 0.0), Color(0.45, 0.6, 0.8) if pass_i == 0 else Color(1, 1, 1))


# faixas da estrada/grama vão para um lote só de triângulos (1 chamada por quadro)
func _quad(x0: float, x1: float, z0: float, z1: float, c: Color) -> void :
	tris.add_quad(_proj(x0, z0), _proj(x1, z0), _proj(x1, z1), _proj(x0, z1), c)


func _ground(sz: Vector2) -> void :
	canvas.draw_rect(Rect2(0, hor, sz.x, sz.y - hor), Color(0.42, 0.72, 0.3))
	var cz: = _cam_z()
	var far: = cz + 110.0

	canvas.draw_colored_polygon(PackedVector2Array([_proj( - W, far), _proj(W, far), Vector2(mid, hor)]), Color(0.84, 0.72, 0.52))
	var seg: = 2.0
	var z: = floorf(far / seg) * seg
	var near: = cz + 5.5
	while z > near - seg:
		var z0: = maxf(z, near)
		var z1: = z + seg
		var odd: = int(floorf(z / seg)) % 2 == 0
		var odd2: = int(floorf(z / (seg * 2))) % 2 == 0
		if z - cz > 60.0:

			_quad( - W, W, z0, z1, Color(0.84, 0.72, 0.52))
			_quad( - W - 0.35, - W, z0, z1, Color(0.97, 0.62, 0.55))
			_quad(W, W + 0.35, z0, z1, Color(0.97, 0.62, 0.55))
			z -= seg
			continue
		_quad(-70, - W - 0.35, z0, z1, Color(0.45, 0.76, 0.32) if odd2 else Color(0.39, 0.68, 0.28))
		_quad(W + 0.35, 70, z0, z1, Color(0.45, 0.76, 0.32) if odd2 else Color(0.39, 0.68, 0.28))
		_quad( - W, W, z0, z1, Color(0.86, 0.74, 0.54) if odd2 else Color(0.82, 0.7, 0.5))
		_quad( - W - 0.35, - W, z0, z1, Color(0.95, 0.3, 0.25) if odd else Color(1, 0.97, 0.9))
		_quad(W, W + 0.35, z0, z1, Color(0.95, 0.3, 0.25) if odd else Color(1, 0.97, 0.9))
		if odd:
			_quad(-0.07, 0.07, z0, z1, Color(1, 0.97, 0.88, 0.8))
		z -= seg

	tris.flush(canvas)
	for x in [-2.0, 2.0]:
		canvas.draw_line(_proj(x, far), _proj(x, near), Color(0.74, 0.6, 0.42, 0.5), 3.0)


func _decor(a: Array) -> void :
	var x: float = a[0]
	var z: float = a[1]
	var k: int = a[2]
	var s: = _scale(z)
	var p: = _proj(x, z)
	if s < 6.0:
		return
	_shadow(p, 0.7 * s)
	# enfeite pronto no atlas (por tipo e faixa de tamanho)
	var sb: = _bucket(s, 1.1)
	var kk: = k % 4
	bake().put(canvas, "enfeite|%d|%.3f" % [kk, sb], Rect2(-0.9 * sb - 4.0, -2.0 * sb - 4.0, 1.8 * sb + 8.0, 2.0 * sb + 8.0),
		func(ci: CanvasItem) -> void : _decor_draw(ci, Vector2.ZERO, kk, sb), p, s / sb)


func _decor_draw(ci: CanvasItem, p: Vector2, k: int, s: float) -> void :
	var di: Array = DECOR_IA[k % 4]
	var dt: = SPR.tex("bando", di[0])
	if dt != null:
		var r: = _foot_rect(dt, float(di[1]) * s)
		if r.size.x > 1.8 * s:
			r = _foot_rect(dt, float(di[1]) * s * 1.8 * s / r.size.x)
		_bake_spr(ci, dt, Rect2(r.position + p, r.size), k % 2 == 1)
		return
	match k % 4:
		0, 3:

			for pass_i in 2:
				for b: Vector3 in [Vector3(-0.35, -0.35, 0.42), Vector3(0.35, -0.35, 0.42), Vector3(0, -0.7, 0.5)]:
					var c: = Color(0.22, 0.52, 0.22) if k % 4 == 0 else Color(0.28, 0.58, 0.2)
					ci.draw_circle(p + Vector2(b.x, b.y) * s, b.z * s + (2.5 if pass_i == 0 else 0.0), INK if pass_i == 0 else c)
			ci.draw_circle(p + Vector2(-0.12, -0.95) * s, 0.14 * s, Color(1, 1, 1, 0.3))
			if k % 4 == 3:
				for b in [Vector2(-0.3, -0.5), Vector2(0.25, -0.8), Vector2(0.4, -0.3)]:
					ci.draw_circle(p + b * s, 0.07 * s, Color(0.95, 0.3, 0.3))
		1:

			ci.draw_line(p, p + Vector2(0, -1.4) * s, INK, 0.16 * s + 2)
			ci.draw_line(p, p + Vector2(0, -1.4) * s, Color(0.3, 0.6, 0.2), 0.12 * s)
			var hd: = p + Vector2(0, -1.5) * s
			for i in 10:
				var aa: = i * TAU / 10.0
				ci.draw_circle(hd + Vector2(cos(aa), sin(aa)) * 0.3 * s, 0.15 * s + 1.5, INK)
			for i in 10:
				var aa: = i * TAU / 10.0
				ci.draw_circle(hd + Vector2(cos(aa), sin(aa)) * 0.3 * s, 0.15 * s, Color(1.0, 0.82, 0.15))
			ci.draw_circle(hd, 0.2 * s, Color(0.45, 0.25, 0.1))
		2:

			var r: = Rect2(p + Vector2(-0.6, -0.8) * s, Vector2(1.2, 0.8) * s)
			ci.draw_rect(r.grow(2), INK)
			ci.draw_rect(r, Color(0.95, 0.8, 0.35))
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.25)), Color(1, 0.92, 0.55))
			for i in 3:
				var xx: = r.position.x + r.size.x * (0.25 + i * 0.25)
				ci.draw_line(Vector2(xx, r.position.y), Vector2(xx, r.end.y), Color(0.75, 0.55, 0.2), maxf(1.0, 0.04 * s))


func _shadow(p: Vector2, r: float) -> void :
	if r < 0.5:
		return
	var rb: = _bucket(r)
	bake().put(canvas, "sombra|%.3f" % rb, Rect2(-rb - 2.0, -rb * 0.32 - 2.0, rb * 2.0 + 4.0, rb * 0.64 + 4.0),
		func(ci: CanvasItem) -> void :
			var pts: = PackedVector2Array()
			for k in 48:
				var a: = TAU * k / 48.0
				pts.append(Vector2(cos(a) * rb, sin(a) * rb * 0.32))
			ci.draw_colored_polygon(pts, Color(0, 0, 0, 0.22)), p, r / rb)


func _txt(center: Vector2, s: String, size: int, col: Color, outline: = 8, out_col: = INK) -> void :
	size = maxi(size, 8)
	var w: = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p: = center + Vector2( - w * 0.5, size * 0.35)
	if outline > 0:
		canvas.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, out_col)
	canvas.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _event(j: int) -> void :
	var ev: Dictionary = track[j]
	var z: float = ev["z"]
	var s: = _scale(z)
	match ev["type"]:
		"gates": _gates(ev, z, s)
		"fence": _fence(ev, z, s)
		"mud": _mud(ev, z, s)
		"scare": _scare(ev, z, s)
		"crows": _crows(ev, j)
		"boss": _boss(ev, j)


func _post(x: float, z: float, h: float, s: float) -> void :
	var a: = _proj(x, z)
	var b: = _proj(x, z, h)
	var w: = 0.24 * s
	var r: = Rect2(Vector2(a.x - w * 0.5, b.y), Vector2(w, a.y - b.y))
	canvas.draw_rect(r.grow(2), INK)
	canvas.draw_rect(r, Color(0.7, 0.47, 0.25))
	canvas.draw_rect(Rect2(r.position, Vector2(w * 0.3, r.size.y)), Color(0.85, 0.62, 0.36))


func _gates(ev: Dictionary, z: float, s: float) -> void :
	var fl: = 0.0
	if ev.has("flash"):
		fl = clampf(1.0 - (t - float(ev["flash"])) / 0.5, 0.0, 1.0)
	for side in 2:
		var op: Array = ev["ops"][side]
		var col: = GOOD if op_good(op) else BAD
		var xa: = - W if side == 0 else 0.0
		var xb: = 0.0 if side == 0 else W
		var top: = _proj(xa, z, 2.7)
		var bot: = _proj(xb, z, 1.75)
		var gl: = _proj(xb, z, 0.0)
		var picked: bool = ev.get("hit", -1) == side
		var glass: = col
		glass.a = 0.22 + (0.45 * fl if picked else 0.0)
		canvas.draw_rect(Rect2(Vector2(top.x, bot.y), Vector2(gl.x - top.x, gl.y - bot.y)), glass)
		var ban: = Rect2(top, bot - top)
		canvas.draw_rect(ban.grow(3), INK)
		canvas.draw_rect(ban, col.lerp(Color.WHITE, 0.5 * fl) if picked else col)
		canvas.draw_rect(Rect2(ban.position + Vector2(4, 4), Vector2(ban.size.x - 8, ban.size.y * 0.2)), Color(1, 1, 1, 0.3))
		_txt(ban.get_center() + Vector2(0, 2), op_text(op), int(0.72 * s), Color.WHITE, maxi(2, int(0.1 * s)))
	for x in [ - W, 0.0, W]:
		_post(x, z, 2.85, s)


func _fence(ev: Dictionary, z: float, s: float) -> void :
	var x0: float = ev["x0"]
	var x1: float = ev["x1"]
	_shadow(_proj((x0 + x1) * 0.5, z), (x1 - x0) * 0.5 * s)
	for h in [0.35, 0.75]:
		var a: = _proj(x0, z, h)
		var b: = _proj(x1, z, h)
		canvas.draw_line(a, b, INK, 0.2 * s + 4)
		canvas.draw_line(a, b, Color(0.78, 0.55, 0.3), 0.2 * s)
		canvas.draw_line(a + Vector2(0, -0.05 * s), b + Vector2(0, -0.05 * s), Color(0.92, 0.72, 0.45), 0.05 * s)
	var x: = x0
	while x <= x1 + 0.01:
		_post(x, z, 1.0, s * 0.8)
		x += 0.8
	_post(x1, z, 1.0, s * 0.8)


func _mud(ev: Dictionary, z: float, s: float) -> void :
	var x0: float = ev["x0"]
	var x1: float = ev["x1"]
	var c: = (x0 + x1) * 0.5
	var hw: = (x1 - x0) * 0.5
	var pts: = PackedVector2Array()
	for i in 24:
		var a: = i * TAU / 24.0
		var wob: = 1.0 + 0.08 * sin(a * 3.0 + z)
		pts.append(_proj(c + cos(a) * hw * wob, z + sin(a) * 1.3 * wob))
	canvas.draw_colored_polygon(pts, Color(0.45, 0.3, 0.17))
	pts.append(pts[0])
	canvas.draw_polyline(pts, INK, 3.0)
	var inner: = PackedVector2Array()
	for i in 20:
		var a: = i * TAU / 20.0
		inner.append(_proj(c - 0.2 + cos(a) * hw * 0.55, z - 0.2 + sin(a) * 0.6))
	canvas.draw_colored_polygon(inner, Color(0.56, 0.4, 0.24))
	for i in 4:
		var bp: = _proj(c + (i - 1.5) * hw * 0.45, z + 0.3 * sin(i * 2.0))
		var br: = (0.08 + 0.05 * sin(t * 4.0 + i)) * s
		canvas.draw_arc(bp, br, PI, TAU, 10, Color(0.75, 0.6, 0.45), maxf(1.5, 0.03 * s))


func _scare(ev: Dictionary, z: float, s: float) -> void :
	var c: float = ev["cx"]
	var a: float = float(ev["ph"]) + float(ev["w"]) * t
	var L2: float = ev["L"]
	_shadow(_proj(c, z), 0.6 * s)
	var esp: = SPR.tex("bando", "espantalho")
	if esp != null:
		var foot: = _proj(c, z)
		SPR.draw(canvas, esp, foot, foot.y - _proj(c, z, 2.9).y)
		var a1: = _proj(c + cos(a) * L2, z + sin(a) * L2, 1.45)
		var a2: = _proj(c - cos(a) * L2, z - sin(a) * L2, 1.45)
		canvas.draw_line(a1, a2, INK, 0.22 * s + 4)
		canvas.draw_line(a1, a2, Color(0.66, 0.42, 0.22), 0.22 * s)
		for e: Vector2 in [a1, a2]:
			canvas.draw_circle(e, 0.24 * s + 2, INK)
			canvas.draw_circle(e, 0.24 * s, Color(0.95, 0.8, 0.35))
		return
	_post(c, z, 2.3, s)

	var e1: = _proj(c + cos(a) * L2, z + sin(a) * L2, 1.1)
	var e2: = _proj(c - cos(a) * L2, z - sin(a) * L2, 1.1)
	var hub: = _proj(c, z, 1.1)
	canvas.draw_line(e1, e2, INK, 0.22 * s + 4)
	canvas.draw_line(e1, e2, Color(0.66, 0.42, 0.22), 0.22 * s)
	for e: Vector2 in [e1, e2]:
		canvas.draw_circle(e, 0.24 * s + 2, INK)
		canvas.draw_circle(e, 0.24 * s, Color(0.95, 0.8, 0.35))

	var bodyc: = _proj(c, z, 1.35)
	var rb: = Rect2(bodyc + Vector2(-0.42, -0.25) * s, Vector2(0.84, 0.75) * s)
	canvas.draw_rect(rb.grow(2), INK)
	canvas.draw_rect(rb, Color(0.3, 0.45, 0.75))
	canvas.draw_rect(Rect2(rb.position + Vector2(rb.size.x * 0.35, 0), Vector2(rb.size.x * 0.3, rb.size.y)), Color(0.85, 0.3, 0.25))
	var hd: = _proj(c, z, 2.3)
	canvas.draw_circle(hd, 0.38 * s + 2.5, INK)
	canvas.draw_circle(hd, 0.38 * s, Color(0.88, 0.75, 0.52))
	canvas.draw_circle(hd + Vector2(-0.13, -0.04) * s, 0.06 * s, INK)
	canvas.draw_circle(hd + Vector2(0.13, -0.04) * s, 0.06 * s, INK)
	canvas.draw_arc(hd + Vector2(0, 0.08) * s, 0.14 * s, 0.3, PI - 0.3, 8, INK, maxf(1.5, 0.04 * s))
	var hat: = PackedVector2Array([hd + Vector2(-0.62, -0.22) * s, hd + Vector2(0.62, -0.22) * s, hd + Vector2(0.28, -0.36) * s, hd + Vector2(0, -0.78) * s, hd + Vector2(-0.28, -0.36) * s])
	canvas.draw_colored_polygon(hat, Color(0.95, 0.78, 0.3))
	hat.append(hat[0])
	canvas.draw_polyline(hat, INK, 2.5)


func _crow(p: Vector2, s: float, ph: float, big: = false) -> void :
	var r: = 0.2 * s
	var bob: = absf(sin(t * 10.0 + ph)) * 0.05 * s
	var c: = p + Vector2(0, - r * 1.25 - bob)
	_shadow(p, r * 1.1)

	var cs: = SPR.tex("bando", "corvo")
	if cs != null and not big:
		# sprite IA (já com os pés), pronto no atlas por faixa de tamanho
		var rb0: = _bucket(r)
		var fr: = _foot_rect(cs, rb0 * 2.7)
		bake().put(canvas, "corvo_ia|%.3f" % rb0, fr.grow(2.0), func(ci: CanvasItem) -> void : _bake_spr(ci, cs, fr), p + Vector2(0, - bob), r / rb0)
		return
	for f in [-1, 1]:
		canvas.draw_line(c + Vector2(f * r * 0.35, r * 0.7), p + Vector2(f * r * 0.4, 0), Color(0.95, 0.55, 0.1), maxf(1.5, r * 0.16))
	if big:
		_crow_body(canvas, c, r, sin(t * 14.0 + ph) * r * 0.15)
		return
	# corvo comum não bate asa: corpo pronto no atlas
	var rb: = _bucket(r)
	bake().put(canvas, "corvo|%.3f" % rb, Rect2(-1.5 * rb - 4.0, -1.1 * rb - 4.0, 3.0 * rb + 8.0, 2.2 * rb + 8.0),
		func(ci: CanvasItem) -> void : _crow_body(ci, Vector2.ZERO, rb, 0.0), c, r / rb)


func _crow_body(ci: CanvasItem, c: Vector2, r: float, flap: float) -> void :
	for f in [-1, 1]:
		var wing: = c + Vector2(f * r * 0.95, r * 0.05 + flap)
		ci.draw_circle(wing, r * 0.48 + 2, INK)
		ci.draw_circle(wing, r * 0.48, Color(0.2, 0.18, 0.3))
	ci.draw_circle(c, r + 2.5, INK)
	ci.draw_circle(c, r, Color(0.26, 0.23, 0.38))
	ci.draw_circle(c + Vector2(0, r * 0.35), r * 0.55, Color(0.42, 0.4, 0.55))
	ci.draw_circle(c + Vector2( - r * 0.35, - r * 0.45), r * 0.22, Color(1, 1, 1, 0.25))

	for f in [-1, 1]:
		var e: = c + Vector2(f * r * 0.36, - r * 0.18)
		ci.draw_circle(e, r * 0.24, Color.WHITE)
		ci.draw_circle(e + Vector2( - f * r * 0.06, r * 0.04), r * 0.12, INK)
		ci.draw_line(e + Vector2( - f * r * 0.32, - r * 0.34), e + Vector2(f * r * 0.24, - r * 0.18), INK, maxf(1.5, r * 0.14))
	var bk: = PackedVector2Array([c + Vector2( - r * 0.2, r * 0.05), c + Vector2(r * 0.2, r * 0.05), c + Vector2(0, r * 0.45)])
	ci.draw_colored_polygon(bk, Color(1.0, 0.65, 0.12))
	bk.append(bk[0])
	ci.draw_polyline(bk, INK, maxf(1.0, r * 0.08))


func _crows(ev: Dictionary, j: int) -> void :
	var c: int = foe if (j == ev_i and state == "fight") else int(ev["n"])
	if c <= 0:
		return
	var z: float = foe_z if (j == ev_i and state == "fight") else float(ev["z"])
	var m: = mini(c, 60)
	var pts: = []
	for i in m:
		var sl: = slot(i, m) * 1.1
		pts.append([z + sl.y, sl.x, i])
	pts.sort_custom( func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for q: Array in pts:
		var zz: float = q[0]
		_crow(_proj(q[1], zz), _scale(zz), q[2])
	var top: = _proj(0.0, z, radius_for(m) * 0.5 + 1.3)
	_badge(top, str(c), int(_scale(z) * 0.45), true)


func _boss(ev: Dictionary, j: int) -> void :
	var fighting: = j == ev_i and state in ["boss", "end"]
	var hp: int = foe if fighting else int(ev["hp"])
	var z: float = foe_z if fighting else float(ev["z"])
	var s: = _scale(z)
	var p: = _proj(0.0, z)

	var rei: = SPR.tex("bando", "corvo_rei")
	if rei != null:
		_boss_ia(rei, ev, hp, z, s, p, fighting)
		return
	var mound: = PackedVector2Array()
	for i in 13:
		var a: = PI + i * PI / 12.0
		mound.append(_proj(cos(a) * 2.6, z + sin(a) * -0.6 + 0.6, - sin(a) * 0.35))
	canvas.draw_colored_polygon(mound, Color(0.5, 0.36, 0.25))
	canvas.draw_polyline(mound, INK, 3.0)
	if win and fighting:

		var cp: = _proj(0.4, z, 0.35)
		canvas.draw_set_transform(cp, 0.5, Vector2.ONE)
		var cw: = PackedVector2Array([Vector2(-0.45, 0.15) * s, Vector2(-0.5, -0.35) * s, Vector2(-0.25, -0.1) * s, Vector2(0, -0.45) * s, 
			Vector2(0.25, -0.1) * s, Vector2(0.5, -0.35) * s, Vector2(0.45, 0.15) * s])
		canvas.draw_colored_polygon(cw, Ui.GOLD)
		cw.append(cw[0])
		canvas.draw_polyline(cw, INK, 3.0)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var sh: = Vector2(randf_range(-4, 4), 0) if boss_hit > 0.0 else Vector2.ZERO

	var cape: = PackedVector2Array([p + sh + Vector2(-0.9, -1.6) * s, p + sh + Vector2(0.9, -1.6) * s, p + sh + Vector2(1.2, -0.1) * s, p + sh + Vector2(-1.2, -0.1) * s])
	canvas.draw_colored_polygon(cape, Color(0.8, 0.12, 0.2))
	cape.append(cape[0])
	canvas.draw_polyline(cape, INK, 3.0)
	_crow(p + sh, s * 4.2, 0.0, true)

	var cr: = p + sh + Vector2(0, -2.05) * s
	var crown: = PackedVector2Array([cr + Vector2(-0.45, 0.15) * s, cr + Vector2(-0.5, -0.35) * s, cr + Vector2(-0.25, -0.1) * s, cr + Vector2(0, -0.45) * s, 
		cr + Vector2(0.25, -0.1) * s, cr + Vector2(0.5, -0.35) * s, cr + Vector2(0.45, 0.15) * s])
	canvas.draw_colored_polygon(crown, Ui.GOLD)
	crown.append(crown[0])
	canvas.draw_polyline(crown, INK, 3.0)
	canvas.draw_circle(cr + Vector2(0, -0.02) * s, 0.08 * s, Color(0.9, 0.15, 0.3))
	canvas.draw_circle(cr + Vector2(-0.12, -0.1) * s, 0.05 * s, Color(1, 1, 0.8, 0.7))
	_badge(p + Vector2(0, -2.85) * s, "Vida %d" % hp, int(s * 0.5), true)
	_txt(p + Vector2(0, -3.55) * s, "Corvo-Rei", int(s * 0.32), Ui.GOLD, 6)


# Corvo-Rei em sprite IA: monte de terra, rei com bater de asas (squash) e
# tremor ao apanhar; derrotado sobra só a coroa no monte.
func _boss_ia(rei: Texture2D, ev: Dictionary, hp: int, z: float, s: float, p: Vector2, fighting: bool) -> void :
	var monte: = SPR.tex("bando", "monte")
	if monte != null:
		SPR.draw(canvas, monte, p + Vector2(0, 0.35 * s), 5.4 * s * monte.get_height() / float(monte.get_width()))
	if win and fighting:
		var cr: = SPR.tex("bando", "coroa")
		var cp: = _proj(0.4, z, 0.35)
		canvas.draw_set_transform(cp, 0.5, Vector2.ONE)
		if cr != null:
			SPR.draw_fit(canvas, cr, Rect2(Vector2(-0.55, -0.5) * s, Vector2(1.1, 0.9) * s))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var sh: = Vector2(randf_range(-4, 4), 0) if boss_hit > 0.0 else Vector2.ZERO
	_shadow(p, 1.1 * s)
	var fl: = sin(t * 14.0) * 0.04
	var h: = 2.5 * s * (1.0 + fl)
	var w: = h * rei.get_width() / float(rei.get_height()) * (1.0 - fl)
	var mod: = SPR.flash(boss_hit * 2.0)
	canvas.draw_texture_rect(rei, Rect2(p + sh - Vector2(w * 0.5, h - 0.1 * s), Vector2(w, h)), false, mod)
	_badge(p + Vector2(0, -2.85) * s, "Vida %d" % hp, int(s * 0.5), true)
	_txt(p + Vector2(0, -3.55) * s, "Corvo-Rei", int(s * 0.32), Ui.GOLD, 6)


func _badge(center: Vector2, s: String, size: int, red: = false) -> void :
	size = clampi(size, 14, 46)
	var w: = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var r: = Rect2(center - Vector2(w * 0.5 + 12, size * 0.62), Vector2(w + 24, size * 1.24))
	canvas.draw_style_box(sb_badge_red if red else sb_badge, r)
	_txt(r.get_center(), s, size, Color.WHITE if red else INK, 0)


func _chick_i(i: int) -> void :
	var z: = bz + off[i].y
	var s: = _scale(z)
	var p: = _proj(cx + off[i].x, z)
	var pop: = clampf(age[i] / 0.25, 0.3, 1.0)
	_chick(p, s * pop, float(i) * 1.7, state == "run" or state == "intro")



func _chick(p: Vector2, s: float, ph: float, running: = true, rot: = 0.0) -> void :
	var r: = 0.17 * s
	var run: = sin(t * 18.0 + ph) if running else 0.0
	var bob: = absf(run) * 0.06 * s
	_shadow(p, r * 1.1)
	var c: = p + Vector2(0, - r * 1.25 - bob)
	var pf: = SPR.frames("bando", "pinto")
	if pf.size() >= 2:
		var tx: Texture2D = pf[1 if run < 0.0 else 0]
		var rb: = _bucket(r)
		var fr: = _foot_rect(tx, rb * 2.9)
		if rot != 0.0:
			canvas.draw_set_transform(c, rot, Vector2(r / rb, r / rb))
			canvas.draw_texture_rect(tx, Rect2(fr.position + Vector2(0, rb * 1.3), fr.size), false)
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		bake().put(canvas, "pinto_ia|%d|%.3f" % [1 if run < 0.0 else 0, rb], fr.grow(2.0), func(ci: CanvasItem) -> void : _bake_spr(ci, tx, fr),
			p + Vector2(0, - bob), r / rb)
		return
	if rot != 0.0:
		canvas.draw_set_transform(c, rot, Vector2.ONE)
		_chick_body(canvas, Vector2.ZERO, r)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	for f in [-1, 1]:
		var lift: = maxf(0.0, run * f) * r * 0.5
		canvas.draw_line(c + Vector2(f * r * 0.35, r * 0.6), p + Vector2(f * r * 0.35, - lift), Color(0.98, 0.62, 0.1), maxf(1.5, r * 0.18))
	# corpo pronto no atlas (por faixa de tamanho): 1 chamada em vez de ~20
	var rb: = _bucket(r)
	var kb: = r / rb
	bake().put(canvas, "pinto|%.3f" % rb, Rect2(Vector2(-1.4, -1.8) * rb - Vector2(4, 4), Vector2(2.8, 2.8) * rb + Vector2(8, 8)),
		func(ci: CanvasItem) -> void : _chick_body(ci, Vector2.ZERO, rb), c, kb)


# tamanho "redondo" (degraus de 5%) para reaproveitar o desenho pronto
static func _bucket(r: float, step: = 1.05) -> float:
	return pow(step, roundf(log(maxf(r, 0.5)) / log(step)))


func _chick_body(ci: CanvasItem, c: Vector2, r: float) -> void :
	var head: = c + Vector2(r * 0.45, - r * 0.95)
	var tail: = c + Vector2( - r * 0.85, - r * 0.35)

	ci.draw_circle(tail, r * 0.45 + 2, INK)
	ci.draw_circle(c, r + 2.2, INK)
	ci.draw_circle(head, r * 0.6 + 2, INK)
	for k in 3:
		ci.draw_circle(head + Vector2((k - 1) * r * 0.22, - r * 0.6), r * 0.17 + 1.5, INK)

	for k in 3:
		ci.draw_circle(head + Vector2((k - 1) * r * 0.22, - r * 0.6), r * 0.17, Color(0.92, 0.15, 0.15))

	ci.draw_circle(tail, r * 0.45, Color(0.93, 0.93, 0.95))
	ci.draw_circle(c, r, Color(0.98, 0.98, 1.0))
	ci.draw_circle(c + Vector2(r * 0.1, r * 0.35), r * 0.6, Color(0.88, 0.88, 0.93))
	ci.draw_circle(head, r * 0.6, Color.WHITE)
	ci.draw_circle(c + Vector2( - r * 0.15, r * 0.05), r * 0.42, Color(0.92, 0.92, 0.96))
	var bk: = PackedVector2Array([head + Vector2(r * 0.45, - r * 0.12), head + Vector2(r * 0.9, r * 0.05), head + Vector2(r * 0.45, r * 0.2)])
	ci.draw_colored_polygon(bk, Color(1.0, 0.65, 0.1))
	ci.draw_circle(head + Vector2(r * 0.2, - r * 0.1), maxf(1.0, r * 0.1), INK)
	ci.draw_circle(head + Vector2(r * 0.1, r * 0.35), r * 0.12, Color(0.92, 0.2, 0.2))
	ci.draw_circle(c + Vector2( - r * 0.35, - r * 0.45), r * 0.18, Color(1, 1, 1))


func _badge_flock() -> void :
	if n <= 0:
		return
	var top: = _proj(cx, bz, radius_for(shown(n)) * 0.45 + 1.3)
	_badge(top, str(n), 34)


func _parts_draw() -> void :
	for p: Dictionary in parts:
		var a: float = float(p["life"]) / float(p["max"])
		var pos: Vector2 = p["p"]
		match p["k"]:
			"puff":
				var c: Color = p["c"]
				c.a = a * 0.9
				canvas.draw_circle(pos, 10.0 + (1.0 - a) * 26.0, c)
				canvas.draw_arc(pos, 10.0 + (1.0 - a) * 26.0, 0, TAU, 16, Color(0.2, 0.1, 0.07, a * 0.5), 2.0)
			"feather":
				canvas.draw_set_transform(pos, float(p["r"]), Vector2(1.0, 0.4))
				canvas.draw_circle(Vector2.ZERO, 7.0, Color(0.2, 0.1, 0.07, a))
				var fc: Color = p.get("c", Color.WHITE)
				fc.a = a
				canvas.draw_circle(Vector2.ZERO, 5.5, fc)
				canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"confetti":
				var cc: Color = p["c"]
				canvas.draw_set_transform(pos, float(p["r"]), Vector2(1.0, 0.5))
				canvas.draw_rect(Rect2(-6, -4, 12, 8), cc)
				canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"chick":
				_chick(pos, float(p["s"]), 0.0, false, float(p["r"]) * 1.5)
			"text":
				_txt(pos, p["txt"], 54, p["c"], 10)


func _hud(sz: Vector2) -> void :

	var r: = Rect2(sz.x * 0.5 - 260, 12, 520, 22)
	canvas.draw_style_box(sbox_cached(Color(0.2, 0.12, 0.08, 0.5), INK, 11, 3), r)
	var prog: = clampf(bz / float(track[track.size() - 1]["z"]), 0.0, 1.0)
	if prog > 0.01:
		canvas.draw_style_box(sbox_cached(Ui.GOLD, INK, 11, 0), Rect2(r.position + Vector2(3, 3), Vector2((r.size.x - 6) * prog, r.size.y - 6)))
	for ev: Dictionary in track:
		var fx: = r.position.x + r.size.x * clampf(float(ev["z"]) / float(track[track.size() - 1]["z"]), 0, 1)
		if ev["type"] == "crows":
			canvas.draw_circle(Vector2(fx, r.get_center().y), 6, Color(0.26, 0.23, 0.38))
		elif ev["type"] == "gates":
			canvas.draw_circle(Vector2(fx, r.get_center().y), 4, GOOD)
	canvas.draw_circle(Vector2(r.end.x + 4, r.get_center().y), 13, INK)
	canvas.draw_circle(Vector2(r.end.x + 4, r.get_center().y), 10.5, Ui.GOLD)
	_chick(Vector2(r.position.x + r.size.x * prog, r.end.y + 2), 60.0, 0.0, state == "run")

	var pr: = Rect2(18, 12, 200, 64)
	canvas.draw_style_box(sb_panel, pr)
	_txt(Vector2(pr.position.x + 64, pr.position.y + 20), "Bando", 18, INK, 0)
	_txt(Vector2(pr.position.x + 64, pr.position.y + 45), str(n), 30, INK, 0)
	_chick(Vector2(pr.end.x - 50, pr.end.y - 12), 120.0, 0.0, state == "run")
	if state == "intro" or (state == "run" and bz < 14.0):
		_txt(Vector2(sz.x * 0.5, sz.y * 0.36), "Arraste para os lados!", 40, Color.WHITE, 10)
	if state == "boss":
		_txt(Vector2(sz.x * 0.5, sz.y * 0.36), "Ataque ao Corvo-Rei!", 40, Ui.GOLD, 10)
	if state == "end":
		_txt(Vector2(sz.x * 0.5, sz.y * 0.4), "Vitória! Prêmio em dobro!" if win else "O Corvo-Rei venceu desta vez...", 54, Ui.GOLD if win else Color.WHITE, 12)
	if auto and state != "end":

		var fp: = Vector2(_proj(steer, bz).x, sz.y - 40)
		canvas.draw_circle(fp, 24, Color(1, 1, 1, 0.35))
		canvas.draw_arc(fp, 24, 0, TAU, 24, Color(0.2, 0.1, 0.07, 0.6), 3.0)
