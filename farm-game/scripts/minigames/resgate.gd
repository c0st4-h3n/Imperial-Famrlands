extends "res://scripts/minigames/base.gd"







const INFO: = {"name": "Resgate do Pino", "genre": "puxe o pino", "level": 2, "island": "", 
	"desc": "Puxe os pinos na ordem certa: a ração tem que chegar ao bicho, a lava não!", 
	"cost": {"energia": 1}, "hint": "moedas e grãos"}

const C: = 40.0
const COLS: = 12
const ROWS: = 14
const RAD: = 9.0
const CROW_RAD: = 17.0
const GRAV: = 1500.0
const DT: = 1.0 / 60.0
const PIN_H: = 12.0
const PIN_SPEED: = 1100.0
const PHASES: = 3
const TRIES: = 2

enum {RACAO, LAVA, LODO, AGUA, PEDRA, CORVO}
const KIND_OF: = {"R": RACAO, "L": LAVA, "S": LODO, "W": AGUA, "P": PEDRA, "C": CORVO}
const DANGER: = [LAVA, LODO, CORVO]




const FUNIL: = ["\\........../", "#\\......../#", "##\\....../##", "###GGGGGG###", "###GGGGGG###", "###GGGGGG###"]
const LEVELS: = [
	{"name": "Escolha certa", "tier": 1, "order": [1], "wrong": [2], "top": [
		"............", "............", "RRRRR##LLLLL", "RRRRR##LLLLL", "11111##22222", "............", "............", "............"]}, 
	{"name": "Lodo do lado", "tier": 1, "order": [2], "wrong": [1], "top": [
		"....#..#....", "SSSS#..#RRRR", "SSSS#..#RRRR", "1111#..#2222", "....#..#....", "............", "............", "............"]}, 
	{"name": "Duas portas", "tier": 1, "order": [1, 3], "wrong": [2, 1, 3], "top": [
		"......#.....", "RRRRRR#LLLLL", "RRRRRR#LLLLL", "111111#22222", "......#.....", "......#.....", "333333#.....", "............"]}, 
	{"name": "Pedra no caminho", "tier": 1, "order": [1, 2], "wrong": [3], "top": [
		"..PPPP#.....", "..PPPP#SSSS.", "##1111#SSSS.", "RRRRRR#3333#", "RRRRRR#.....", "222222#.....", "............", "............"]}, 
	{"name": "Água apaga a lava", "tier": 2, "order": [1, 2, 3], "wrong": [2, 1, 3], "top": [
		".....#WWWWWW", "RRRR.#WWWWWW", "RRRR.#111111", "RRRR.#LLLLLL", "33333#222222", "............", "............", "............"]}, 
	{"name": "Corvo guloso", "tier": 2, "order": [1, 2, 3], "wrong": [2, 3], "top": [
		"WWW.#RRRR###", "WWW.#RRRR###", "111.#2222###", "\\...........", "#\\......./##", "##...C....##", "##33333333##", "............"]}, 
	{"name": "Lodo por cima", "tier": 2, "order": [2], "wrong": [1, 2], "top": [
		"...#SSSS####", "...#SSSS####", "...#1111####", "...#RRRR####", "...#RRRR####", "...#2222####", "............", "............"]}, 
	{"name": "Chuva de lava", "tier": 2, "order": [3, 1, 2], "wrong": [1, 2], "top": [
		"LLLLL#WWWWW#", "LLLLL#WWWWW#", "11111#33333#", "....../.....", "RRRRR#......", "RRRRR#......", "22222#......", "............"]}, 
	{"name": "Corvo e lava", "tier": 3, "order": [2, 1, 3, 4], "wrong": [3, 2, 1, 4], "top": [
		".WW.#.RRRR.#", "1111#.RRRR.#", "LLLL#333333#", "2222#......#", "\\..........#", "#\\......../#", "##\\.C..../##", "###444444###"]}, 
	{"name": "Sanduíche", "tier": 3, "order": [1, 2, 3], "wrong": [2, 1, 3], "top": [
		"...#WWWW####", "...#1111####", "...#LLLL####", "...#2222####", "SSS#RRRR####", "SSS#RRRR####", "444#3333####", "............"]}, 
	{"name": "Três andares", "tier": 3, "order": [4, 2, 3], "wrong": [2, 3], "top": [
		"###SSSS#....", "###1111#WWW#", "###RRRR#WWW#", "###RRRR#444#", "###2222#...#", "###LLLLLLLL#", "###33333333#", "............"]}, 
	{"name": "Corvos gêmeos", "tier": 3, "order": [1, 3, 2, 4], "wrong": [1, 2, 4], "top": [
		"##RRRRRRRR##", "##22222222##", "WW#......#WW", "11#......#33", "\\.#......#./", "#\\...##.../#", "##.C.##.C.##", "##444##444##"]}, 
	{"name": "Fundo falso", "tier": 3, "order": [1, 3, 2], "wrong": [2, 1, 3], "top": [
		"RRRRRR#WWWWW", "RRRRRR#WWWWW", "111111#33333", "......#LLLLL", "......#LLLLL", "......#22222", "............", "............"]}, 
]



class Sim extends RefCounted:
	var solid: = PackedByteArray()
	var pins: Array = []
	var px: = PackedFloat32Array()
	var py: = PackedFloat32Array()
	var ox: = PackedFloat32Array()
	var oy: = PackedFloat32Array()
	var k: = PackedInt32Array()
	var a: = PackedByteArray()
	var t: = PackedFloat32Array()
	var cage: = Rect2()
	var need: = 1
	var ration0: = 0
	var lost: = ""
	var calm: = 0.0
	var time: = 0.0
	var fx: Array = []
	var eaten: = 0

	func w() -> float:
		return COLS * C

	func h() -> float:
		return ROWS * C

	func add(kind: int, x: float, y: float) -> void :
		px.append(x);py.append(y);ox.append(x);oy.append(y)
		k.append(kind);a.append(1);t.append(0.0)

	func radius(i: int) -> float:
		return CROW_RAD if k[i] == CORVO else RAD

	func pin(id: int) -> Dictionary:
		for p: Dictionary in pins:
			if p["id"] == id:
				return p
		return {}

	func pull(id: int) -> bool:
		var p: = pin(id)
		if p.is_empty() or p["pulling"]:
			return false
		p["pulling"] = true
		return true

	func pins_left() -> int:
		var n: = 0
		for p: Dictionary in pins:
			if not p["pulling"]:
				n += 1
		return n

	func pin_rect(p: Dictionary) -> Rect2:
		var sx: float = p["slide"] * p["side"]
		return Rect2(p["x0"] + sx, p["y"] - PIN_H * 0.5, p["x1"] - p["x0"], PIN_H)

	func count(kind: int) -> int:
		var n: = 0
		for i in k.size():
			if a[i] and k[i] == kind:
				n += 1
		return n

	func in_cage(kind: int) -> int:
		var n: = 0
		for i in k.size():
			if a[i] and k[i] == kind and cage.has_point(Vector2(px[i], py[i])):
				n += 1
		return n

	func step(dt: float) -> void :
		time += dt
		var moving: = false
		for p: Dictionary in pins:
			if p["pulling"] and not p["gone"]:
				p["slide"] += PIN_SPEED * dt
				moving = true
				if p["slide"] > p["x1"] - p["x0"] + 30.0:
					p["gone"] = true
		var n: = px.size()
		var maxv: = 0.0
		var lim: = 9.0
		for i in n:
			if not a[i]:
				continue
			var vx: float = (px[i] - ox[i]) * 0.995
			var vy: float = (py[i] - oy[i]) * 0.995 + GRAV * dt * dt
			vx = clampf(vx, - lim, lim)
			vy = clampf(vy, - lim, lim)
			ox[i] = px[i];oy[i] = py[i]
			px[i] += vx;py[i] += vy
			if t[i] > 0.0:
				t[i] -= dt
		for it in 3:
			_pairs()
			for i in n:
				if a[i]:
					_walls(i)
		for i in n:
			if not a[i]:
				continue
			var sp: float = maxf(absf(px[i] - ox[i]), absf(py[i] - oy[i])) / dt
			maxv = maxf(maxv, sp)
			if k[i] in DANGER and lost == "" and cage.has_point(Vector2(px[i], py[i])):
				lost = ["", "lava", "lodo", "", "", "corvo"][k[i]]
		calm = calm + dt if maxv < 30.0 and not moving else 0.0

	func _react(i: int, j: int) -> void :
		var ki: = k[i]
		var kj: = k[j]
		if ki > kj:
			_react(j, i)
			return
		var mid: = Vector2((px[i] + px[j]) * 0.5, (py[i] + py[j]) * 0.5)
		if ki == LAVA and kj == AGUA:
			k[i] = PEDRA;t[i] = 0.3;a[j] = 0
			fx.append(["vapor", mid])
		elif ki == LAVA and kj == PEDRA and t[j] > 0.0:
			k[i] = PEDRA;t[i] = 0.25
			if randi() % 4 == 0:
				fx.append(["vapor", mid])
		elif ki == RACAO and kj == LAVA:
			a[i] = 0
			fx.append(["fumaca", Vector2(px[i], py[i])])
		elif ki == RACAO and kj == CORVO:
			if t[j] <= 0.0:
				a[i] = 0;t[j] = 0.07;eaten += 1
				fx.append(["migalha", Vector2(px[i], py[i])])
		elif kj == CORVO and ki in [LAVA, AGUA]:
			a[j] = 0
			fx.append(["voa", Vector2(px[j], py[j])])

	# grade espacial em vetores (cabeça/próximo) em vez de Dictionary de Arrays:
	# sem alocação por passo. A ordem das colisões é a MESMA de antes (células na
	# ordem em que aparecem, partículas em ordem crescente), então a simulação
	# continua idêntica bit a bit.
	var g_head: = PackedInt32Array()
	var g_tail: = PackedInt32Array()
	var g_next: = PackedInt32Array()
	var g_order: = PackedInt32Array()

	func _pairs() -> void :
		var n: = px.size()
		var cs: = RAD * 2.0 + 0.5
		var gw: = int(w() / cs) + 2
		var gsz: = gw * (int(h() / cs) + 4)
		if g_head.size() != gsz:
			g_head.resize(gsz)
			g_head.fill(-1)
			g_tail.resize(gsz)
		if g_next.size() < n:
			g_next.resize(n)
		g_order.clear()
		var crows: = []
		for i in n:
			if not a[i]:
				continue
			if k[i] == CORVO:
				crows.append(i)
				continue
			var key: = int(px[i] / cs) + 1 + (int(py[i] / cs) + 1) * gw
			if key < 0 or key + gw + 1 >= gsz:
				# fora da grade (não deveria acontecer): caminho antigo
				for kk: int in g_order:
					g_head[kk] = -1
				_pairs_dict()
				return
			g_next[i] = -1
			if g_head[key] == -1:
				g_head[key] = i
				g_order.append(key)
			else:
				g_next[g_tail[key]] = i
			g_tail[key] = i
		var offs: = PackedInt32Array([0, 1, gw - 1, gw, gw + 1])
		for key: int in g_order:
			for dyx: int in offs:
				var oh: = g_head[key + dyx]
				if oh == -1:
					continue
				var i: = g_head[key]
				while i != -1:
					var j: = oh
					while j != -1:
						if not (dyx == 0 and j <= i):
							_collide(i, j, RAD * 2.0)
						j = g_next[j]
					i = g_next[i]
		for kk: int in g_order:
			g_head[kk] = -1
		for c: int in crows:
			for j in n:
				if j != c and a[j] and a[c]:
					_collide(c, j, CROW_RAD + radius(j))

	func _pairs_dict() -> void :
		var n: = px.size()
		var cs: = RAD * 2.0 + 0.5
		var gw: = int(w() / cs) + 2
		var grid: = {}
		var crows: = []
		for i in n:
			if not a[i]:
				continue
			if k[i] == CORVO:
				crows.append(i)
				continue
			var key: = int(px[i] / cs) + 1 + (int(py[i] / cs) + 1) * gw
			if grid.has(key):
				grid[key].append(i)
			else:
				grid[key] = [i]
		for key: int in grid:
			var cell: Array = grid[key]
			for dyx in [0, 1, gw - 1, gw, gw + 1]:
				var other: Array = grid.get(key + dyx, [])
				if other.is_empty():
					continue
				for i: int in cell:
					for j: int in other:
						if dyx == 0 and j <= i:
							continue
						_collide(i, j, RAD * 2.0)
		for c: int in crows:
			for j in n:
				if j != c and a[j] and a[c]:
					_collide(c, j, CROW_RAD + radius(j))

	func _collide(i: int, j: int, rr: float) -> void :
		if not a[i] or not a[j]:
			return
		var dx: float = px[j] - px[i]
		var dy: float = py[j] - py[i]
		var d2: = dx * dx + dy * dy
		if d2 >= (rr + 1.5) * (rr + 1.5) or d2 < 0.0001:
			return
		if k[i] != k[j]:
			_react(i, j)
			if not a[i] or not a[j]:
				return
		if d2 >= rr * rr:
			return
		var d: = sqrt(d2)
		var pen: = (rr - d) / d
		var mi: = 6.0 if k[i] == CORVO else (2.0 if k[i] == PEDRA else 1.0)
		var mj: = 6.0 if k[j] == CORVO else (2.0 if k[j] == PEDRA else 1.0)
		var wi: = mj / (mi + mj)
		var wj: = mi / (mi + mj)
		px[i] -= dx * pen * wi;py[i] -= dy * pen * wi
		px[j] += dx * pen * wj;py[j] += dy * pen * wj

	func _walls(i: int) -> void :
		var r: = radius(i)
		var x: float = px[i]
		var y: float = py[i]
		var c0: = int(floor((x - r) / C))
		var c1: = int(floor((x + r) / C))
		var r0: = int(floor((y - r) / C))
		var r1: = int(floor((y + r) / C))
		for cy in range(maxi(r0, 0), mini(r1, ROWS - 1) + 1):
			for cx in range(maxi(c0, 0), mini(c1, COLS - 1) + 1):
				var s: = solid[cy * COLS + cx]
				if s == 0:
					continue
				var bx: = cx * C
				var by: = cy * C
				var q: = Vector2(x, y)
				if s == 1:
					q = _out_rect(x, y, r, bx, by, bx + C, by + C)
				else:
					var p0: = Vector2(bx, by + C) if s == 2 else Vector2(bx, by)
					var p1: = Vector2(bx + C, by) if s == 2 else Vector2(bx + C, by + C)
					var nrm: = Vector2(-1, -1).normalized() if s == 2 else Vector2(1, -1).normalized()
					q = _out_slope(x, y, r, p0, p1, nrm)
				x = q.x;y = q.y
		for p: Dictionary in pins:
			if p["gone"]:
				continue
			var pr: = pin_rect(p)
			if x > pr.position.x and x < pr.end.x and y + r > pr.position.y and y - r < pr.end.y:

				y = pr.position.y - r if oy[i] <= pr.get_center().y else pr.end.y + r
			else:
				var q2: = _out_rect(x, y, r, pr.position.x, pr.position.y, pr.end.x, pr.end.y)
				x = q2.x;y = q2.y
		x = clampf(x, r, w() - r)
		y = clampf(y, r, h() - r)
		px[i] = x;py[i] = y

	static func _out_rect(x: float, y: float, r: float, x0: float, y0: float, x1: float, y1: float) -> Vector2:
		var cx: = clampf(x, x0, x1)
		var cy: = clampf(y, y0, y1)
		var dx: = x - cx
		var dy: = y - cy
		var d2: = dx * dx + dy * dy
		if d2 >= r * r:
			return Vector2(x, y)
		if d2 > 0.0001:
			var d: = sqrt(d2)
			return Vector2(x, y) + Vector2(dx, dy) / d * (r - d)

		var l: = x - x0
		var rr: = x1 - x
		var u: = y - y0
		var dd: = y1 - y
		var m: = minf(minf(l, rr), minf(u, dd))
		if m == u:
			return Vector2(x, y0 - r)
		if m == l:
			return Vector2(x0 - r, y)
		if m == rr:
			return Vector2(x1 + r, y)
		return Vector2(x, y1 + r)

	static func _out_slope(x: float, y: float, r: float, p0: Vector2, p1: Vector2, nrm: Vector2) -> Vector2:
		var p: = Vector2(x, y)
		var s: = (p - p0).dot(nrm)
		var seg: = p1 - p0
		var u: = clampf((p - p0).dot(seg) / seg.length_squared(), 0.0, 1.0)
		var q: = p0 + seg * u
		if s < 0.0:
			return p + nrm * (r - s)
		var d: = p.distance_to(q)
		if d < r and d > 0.0001:
			return q + (p - q) / d * r
		return p


	func judge() -> String:
		if lost != "":
			return "perdeu"
		if calm < 0.4:
			return ""
		if in_cage(RACAO) >= need:
			return "salvo"
		if pins_left() == 0 or count(RACAO) < need:
			return "perdeu"
		return ""


static func level_map(lv: Dictionary) -> Array:
	return (lv["top"] as Array) + (lv.get("bottom", FUNIL) as Array)


static func make_sim(lv: Dictionary) -> Sim:
	var s: = Sim.new()
	var rows: = level_map(lv)
	s.solid.resize(COLS * ROWS)
	var pin_cells: = {}
	var gmin: = Vector2i(99, 99)
	var gmax: = Vector2i(-1, -1)
	for y in ROWS:
		var row: String = rows[y]
		for x in COLS:
			var ch: = row[x]
			var sol: = 0
			if ch == "#":
				sol = 1
			elif ch == "/":
				sol = 2
			elif ch == "\\":
				sol = 3
			s.solid[y * COLS + x] = sol
			if ch.is_valid_int():
				var id: = int(ch)
				if not pin_cells.has(id):
					pin_cells[id] = [y, x, x]
				pin_cells[id][1] = mini(pin_cells[id][1], x)
				pin_cells[id][2] = maxi(pin_cells[id][2], x)
			elif ch == "G":
				gmin = Vector2i(mini(gmin.x, x), mini(gmin.y, y))
				gmax = Vector2i(maxi(gmax.x, x), maxi(gmax.y, y))
			elif ch == "C":
				s.add(CORVO, (x + 0.5) * C, (y + 1.0) * C - CROW_RAD - 1.0)
			elif KIND_OF.has(ch):
				for sy in 2:
					for sx in 2:
						s.add(KIND_OF[ch], x * C + 10.0 + sx * 20.0, y * C + 10.0 + sy * 20.0)
	for id: int in pin_cells:
		var pc: Array = pin_cells[id]
		var y: int = pc[0]
		var x0: int = pc[1]
		var x1: int = pc[2]

		var right: = true
		for x in range(x1 + 1, COLS):
			if s.solid[y * COLS + x] != 1:
				right = false
		var left: = true
		for x in range(0, x0):
			if s.solid[y * COLS + x] != 1:
				left = false
		var side: = 1 if right or not left else -1
		s.pins.append({"id": id, "x0": x0 * C, "x1": (x1 + 1) * C, "y": (y + 0.5) * C, "side": side, 
			"slide": 0.0, "pulling": false, "gone": false, "cx0": x0, "cx1": x1, "row": y, "clear": right or left})
	s.pins.sort_custom( func(p: Dictionary, q: Dictionary) -> bool: return p["id"] < q["id"])
	s.cage = Rect2(gmin.x * C, gmin.y * C, (gmax.x - gmin.x + 1) * C, (gmax.y - gmin.y + 1) * C)
	s.ration0 = s.count(RACAO)
	s.need = maxi(4, int(ceil(s.ration0 * 0.4)))
	return s




static func solve(lv: Dictionary, order: Array, extra: = 0.0) -> String:
	var s: = make_sim(lv)
	var next: = 0
	var since: = 0.0
	while s.time < 40.0:
		s.step(DT)
		since += DT
		var j: = s.judge()
		if j != "":
			return j
		if next < order.size():
			if since > 0.3 + extra and (s.calm >= 0.4 + extra or since >= 3.0 + extra):
				s.pull(order[next])
				next += 1
				since = 0.0
		elif since > 6.0:
			break
	return "salvo" if s.lost == "" and s.in_cage(RACAO) >= s.need else "perdeu"



static func pick_levels(seed_v: int) -> Array:
	var r: = RandomNumberGenerator.new()
	r.seed = seed_v
	var out: = []
	for tier in [1, 2, 3]:
		var opts: = []
		for i in LEVELS.size():
			if LEVELS[i]["tier"] == tier:
				opts.append(i)
		out.append(opts[r.randi() % opts.size()])
	return out


static func reward_for(tier: int) -> Dictionary:
	return {"moedas": 20 + 10 * tier, "graos": 8 + 4 * tier}


static func rewards_total(saved_tiers: Array) -> Dictionary:
	var out: = {"moedas": 0, "graos": 0}
	for tier: int in saved_tiers:
		var r: = reward_for(tier)
		out["moedas"] += r["moedas"]
		out["graos"] += r["graos"]
	return out



const ANIMALS: = [
	{"name": "Pintinho", "body": Color(1.0, 0.86, 0.3), "belly": Color(1.0, 0.95, 0.6), "ears": "crista", "snout": "bico"}, 
	{"name": "Leitão", "body": Color(1.0, 0.68, 0.74), "belly": Color(1.0, 0.82, 0.86), "ears": "pontuda", "snout": "focinho"}, 
	{"name": "Coelhinho", "body": Color(0.95, 0.93, 0.9), "belly": Color(1, 1, 1), "ears": "longa", "snout": "nariz"}, 
	{"name": "Bezerro", "body": Color(0.98, 0.96, 0.92), "belly": Color(0.25, 0.2, 0.2), "ears": "chifre", "snout": "focinho"}, 
	{"name": "Patinho", "body": Color(1.0, 0.93, 0.45), "belly": Color(1.0, 0.98, 0.75), "ears": "", "snout": "bico"}, 
	{"name": "Cordeirinho", "body": Color(0.99, 0.97, 0.93), "belly": Color(0.3, 0.25, 0.28), "ears": "lateral", "snout": "nariz"}, 
]
const COL: = {RACAO: Color(1.0, 0.78, 0.18), LAVA: Color(1.0, 0.36, 0.1), LODO: Color(0.45, 0.68, 0.18), 
	AGUA: Color(0.3, 0.62, 1.0), PEDRA: Color(0.55, 0.53, 0.52), CORVO: Color(0.15, 0.14, 0.2)}
const INK: = Color(0.2, 0.1, 0.07)
const SPR = preload("res://scripts/minigames/sprites.gd")
# bicho -> sprites IA a_<i>_<0 medo | 1 feliz | 2 susto>
const ANIMAL_IA: = {"Pintinho": 0, "Leitão": 1, "Coelhinho": 2, "Bezerro": 3, "Patinho": 4, "Cordeirinho": 5}
const MOOD_IA: = {"medo": 0, "feliz": 1, "susto": 2}
const WOOD_A: = Color(0.74, 0.5, 0.28)
const WOOD_B: = Color(0.6, 0.38, 0.2)
const BACK: = Color(0.98, 0.9, 0.72)

var canvas: Control
var guide_crow: = Vector2.ZERO
var sim: Sim
var phase: = 0
var picks: Array = []
var tries: = TRIES
var saved: Array = []
var state: = "jogando"
var state_t: = 0.0
var acc: = 0.0
var box_o: = Vector2(400, 42)
var animal: Dictionary = {}
var effects: Array = []
var hand: = Vector2(-100, -100)
var hand_on: = false
var hand_press: = 0.0
var anim_t: = 0.0
var auto: = false
var msg: = ""
var font: Font


func build() -> void :
	font = L.font(800)
	canvas = Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.draw.connect(_paint)
	canvas.gui_input.connect(_input)
	body.add_child(canvas)
	picks = pick_levels(int(ctx.get("seed", 7)))
	_start_phase()
	set_process(true)


func _start_phase() -> void :
	var lv: Dictionary = LEVELS[picks[phase]]
	sim = make_sim(lv)
	animal = ANIMALS[(picks[phase] * 7 + phase) % ANIMALS.size()]
	state = "jogando"
	state_t = 0.0
	effects.clear()
	msg = "Puxe um pino!"
	set_title("Resgate do Pino · fase %d de %d" % [phase + 1, PHASES])


func _process(d: float) -> void :
	anim_t += d
	hand_press = maxf(0.0, hand_press - d)
	for e: Dictionary in effects:
		e["t"] += d
	effects = effects.filter( func(e: Dictionary) -> bool: return e["t"] < e["life"])
	if done:
		canvas.queue_redraw()
		return
	if state == "jogando":
		acc = minf(acc + d, DT * 4.0)
		while acc >= DT:
			acc -= DT
			sim.step(DT)
		for f: Array in sim.fx:
			_effect(f[0], f[1])
		sim.fx.clear()
		var j: = sim.judge()
		if j == "salvo":
			state = "salvo"
			saved.append(int(LEVELS[picks[phase]]["tier"]))
			msg = "Salvo! Que banquete!"
		elif j == "perdeu":
			state = "perdeu"
			tries -= 1
			msg = {"lava": "Lava não! Que susto!", "lodo": "Eca, lodo!", "corvo": "O corvo assustou o bicho!"}.get(sim.lost, "Faltou ração...")
	else:
		state_t += d
		if state_t > 1.6 and state != "fim":
			_next()
	canvas.queue_redraw()


func _next() -> void :
	if state == "perdeu" and tries > 0:
		_start_phase()
		msg = "Mais uma tentativa!"
		return
	phase += 1
	tries = TRIES
	if phase >= PHASES:
		state = "fim"
		msg = "Fim! %d de %d bichos salvos" % [saved.size(), PHASES]
		set_title("Resgate do Pino · fim")
		await wait(1.2)
		_end()
		return
	_start_phase()


func _end() -> void :
	finish( not saved.is_empty(), rewards_total(saved), saved.size() * 100 + tries * 10)


func _effect(kind: String, p: Vector2) -> void :
	if effects.size() > 60:
		return
	effects.append({"kind": kind, "pos": p, "t": 0.0, "life": 1.4 if kind == "voa" else 0.6, "seed": randf()})



func _pin_at(pos: Vector2) -> int:
	var best: = -1
	var bd: = 34.0
	for p: Dictionary in sim.pins:
		if p["pulling"]:
			continue
		var r: = sim.pin_rect(p)
		r.position += box_o
		var hp: = _handle_pos(p)
		var d: = minf(hp.distance_to(pos), _rect_dist(r.grow_individual(0, 6, 0, 6), pos))
		if d < bd:
			bd = d
			best = p["id"]
	return best


static func _rect_dist(r: Rect2, p: Vector2) -> float:
	var q: = Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return q.distance_to(p)


func _handle_pos(p: Dictionary) -> Vector2:
	var sx: float = p["slide"] * p["side"]
	var y: float = box_o.y + p["y"]
	if p["side"] > 0:
		return Vector2(box_o.x + sim.w() + 34.0 + sx, y)
	return Vector2(box_o.x - 34.0 + sx, y)


func _input(ev: InputEvent) -> void :
	if done or auto:
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		tap(ev.position)


func tap(pos: Vector2) -> void :
	if state != "jogando":
		return
	var id: = _pin_at(pos)
	if id >= 0 and sim.pull(id):
		msg = "Lá vai!"



func _paint() -> void :
	var sz: = canvas.size
	box_o = Vector2(round(sz.x * 0.5 - sim.w() * 0.5), round((sz.y - sim.h()) * 0.5))
	# painéis dos lados: "foto" refeita só quando algum número deles muda
	var rw: = rewards_total(saved)
	var sig: = "%s|%s|%d|%s|%d|%d|%d|%d|%d|%d" % [str(sz), str(box_o), phase, state, saved.size(), tries, int(rw["moedas"]),
		int(rw["graos"]), sim.in_cage(RACAO), sim.need]
	for v: int in saved:
		sig += ",%d" % v
	var paint: = func(cv: Control) -> void :
		var c0: = canvas
		canvas = cv
		_side_panels()
		canvas = c0
	# (a "foto" cobre o canvas inteiro: _side_panels usa canvas.size)
	bake().snap(canvas, "paineis", sig, Rect2(Vector2.ZERO, sz), paint)
	if guide_crow != Vector2.ZERO:
		_crow(guide_crow, false, 0.75, 1.0)
	var fr: = Rect2(box_o - Vector2(22, 22), Vector2(sim.w(), sim.h()) + Vector2(44, 44))

	canvas.draw_rect(Rect2(fr.position + Vector2(8, 10), fr.size), Color(0, 0, 0, 0.3))
	canvas.draw_style_box(sbox_cached(WOOD_B, INK, 22, 4), fr)
	for i in 6:
		var yy: = fr.position.y + 30 + i * (fr.size.y - 60) / 5.0
		canvas.draw_line(Vector2(fr.position.x + 8, yy), Vector2(fr.position.x + 18, yy), WOOD_B.darkened(0.3), 3)
		canvas.draw_line(Vector2(fr.end.x - 18, yy), Vector2(fr.end.x - 8, yy), WOOD_B.darkened(0.3), 3)
	for c in [fr.position + Vector2(13, 13), Vector2(fr.end.x - 13, fr.position.y + 13), Vector2(fr.position.x + 13, fr.end.y - 16), fr.end - Vector2(13, 16)]:
		_ball(c, 5.0, Color(0.85, 0.82, 0.75))
	canvas.draw_rect(Rect2(box_o, Vector2(sim.w(), sim.h())), BACK)

	for x in range(0, COLS * 2):
		if x % 2 == 0:
			canvas.draw_rect(Rect2(box_o + Vector2(x * C * 0.5, 0), Vector2(C * 0.5, sim.h())), Color(1, 1, 1, 0.18))
	_cage_back()
	_solids()
	for i in sim.px.size():
		if sim.a[i] and sim.k[i] != CORVO:
			_particle(i)
	for i in sim.px.size():
		if sim.a[i] and sim.k[i] == CORVO:
			_crow(box_o + Vector2(sim.px[i], sim.py[i]), sim.py[i] - sim.oy[i] > 1.5, 1.0, 1.0)
	_draw_animal()
	_cage_front()
	_pins()
	_effects()
	_banner()
	if hand_on:
		_hand(hand)


func _txt(s: String, p: Vector2, size: int, col: Color, w: = -1.0, align: = HORIZONTAL_ALIGNMENT_LEFT, outline: = 0, ocol: = INK) -> void :
	if outline > 0:
		canvas.draw_string_outline(font, p, s, align, w, size, outline, ocol)
	canvas.draw_string(font, p, s, align, w, size, col)


func _side_panels() -> void :
	var lp: = Rect2(Vector2(28, 20), Vector2(box_o.x - 80, 330))
	canvas.draw_style_box(sbox_cached(Ui.PAPER, INK, 20, 3), lp)
	_txt("Fase %d de %d" % [mini(phase + 1, PHASES), PHASES], lp.position + Vector2(20, 46), 30, INK)
	var lv: Dictionary = LEVELS[picks[mini(phase, PHASES - 1)]]
	_txt(lv["name"], lp.position + Vector2(20, 82), 22, Ui.WOOD.darkened(0.35))

	for i in PHASES:
		var c: = lp.position + Vector2(36 + i * 46, 122)
		var col: = Color(0.85, 0.8, 0.7)
		if i < phase or (i == phase and state == "salvo"):
			col = Ui.GREEN if (i < saved.size() + (0 if state == "salvo" else 0)) else Ui.RED
		elif i == phase:
			col = Ui.GOLD
		_ball(c, 15.0, col)

	var done_n: = phase + (1 if state in ["salvo", "fim"] else 0)
	var ok_n: = saved.size()
	for i in mini(done_n, PHASES):
		var c2: = lp.position + Vector2(36 + i * 46, 122)
		_ball(c2, 15.0, Ui.GREEN if i < ok_n else Ui.RED)
	_txt("Tentativas: %d" % tries, lp.position + Vector2(20, 172), 20, INK)
	var rw: = rewards_total(saved)
	_txt("Prêmio: %d moedas" % rw["moedas"], lp.position + Vector2(20, 210), 20, INK)
	_txt("e %d grãos" % rw["graos"], lp.position + Vector2(20, 236), 20, INK)
	_txt("Ração na gaiola:", lp.position + Vector2(20, 278), 18, INK.lightened(0.25))
	var have: = sim.in_cage(RACAO)
	var bar: = Rect2(lp.position + Vector2(20, 290), Vector2(lp.size.x - 40, 20))
	canvas.draw_style_box(sbox_cached(Color(0.9, 0.85, 0.75), INK, 10, 2), bar)
	var f: = clampf(float(have) / sim.need, 0.0, 1.0)
	if f > 0.0:
		canvas.draw_style_box(sbox_cached(Ui.GOLD, Ui.GOLD.darkened(0.4), 10, 2), Rect2(bar.position, Vector2(maxf(20.0, bar.size.x * f), bar.size.y)))
	_txt("%d / %d" % [mini(have, sim.need), sim.need], bar.position + Vector2(0, 16), 16, INK, bar.size.x, HORIZONTAL_ALIGNMENT_CENTER)

	var rp: = Rect2(Vector2(box_o.x + sim.w() + 70, 20), Vector2(canvas.size.x - box_o.x - sim.w() - 98, 470))
	canvas.draw_style_box(sbox_cached(Ui.PAPER, INK, 20, 3), rp)
	_txt("Guia da caixa", rp.position + Vector2(18, 40), 24, INK)
	var rows: = [[RACAO, "Ração: leve ao bicho!", Ui.GREEN], [LAVA, "Lava: queima tudo", Ui.RED], [LODO, "Lodo: eca, não!", Ui.RED], 
		[AGUA, "Água: lava vira pedra", Ui.BLUE], [PEDRA, "Pedra: inofensiva", INK.lightened(0.3)], [CORVO, "Corvo: come ração", Ui.RED]]
	for i in rows.size():
		var y: = rp.position.y + 82 + i * 58
		var kind: int = rows[i][0]
		if kind == CORVO:
			guide_crow = Vector2(rp.position.x + 36, y)
		else:
			for q in 3:
				_ball_kind(kind, Vector2(rp.position.x + 24 + (q % 2) * 16, y - 6 + (q / 2) * 14 + (q % 2) * 4), 8.0)
		var lbl: String = rows[i][1]
		var parts: = lbl.split(": ")
		_txt(parts[0], Vector2(rp.position.x + 66, y - 4), 19, rows[i][2])
		_txt(parts[1], Vector2(rp.position.x + 66, y + 18), 15, INK.lightened(0.2))
	_txt("Toque num pino", Vector2(rp.position.x + 18, rp.end.y - 40), 17, Ui.WOOD.darkened(0.4))
	_txt("para puxar.", Vector2(rp.position.x + 18, rp.end.y - 18), 17, Ui.WOOD.darkened(0.4))


func _solids() -> void :
	var wood: = WOOD_A
	var edge: = INK
	for y in ROWS:
		for x in COLS:
			var s: = sim.solid[y * COLS + x]
			var r: = Rect2(box_o + Vector2(x, y) * C, Vector2(C, C))
			if s == 1:
				canvas.draw_rect(r.grow(0.5), wood)

				for q in 3:
					var yy: = r.position.y + 8 + q * 12
					canvas.draw_line(Vector2(r.position.x, yy), Vector2(r.end.x, yy), wood.darkened(0.12), 2)
			elif s >= 2:
				var tri: = PackedVector2Array([r.position + Vector2(C, 0), r.end, r.position + Vector2(0, C)]) if s == 2\
				else PackedVector2Array([r.position, r.position + Vector2(0, C), r.end])
				canvas.draw_colored_polygon(tri, wood)

	for y in ROWS:
		for x in COLS:
			var s: = sim.solid[y * COLS + x]
			var o: = box_o + Vector2(x, y) * C
			if s == 1:
				if y > 0 and _open(x, y - 1, 1):
					canvas.draw_line(o, o + Vector2(C, 0), edge, 4)
					canvas.draw_line(o + Vector2(2, 4), o + Vector2(C - 2, 4), wood.lightened(0.3), 3)
				if y < ROWS - 1 and _open(x, y + 1, 0):
					canvas.draw_line(o + Vector2(0, C), o + Vector2(C, C), edge, 4)
				if x > 0 and _open(x - 1, y, 2):
					canvas.draw_line(o, o + Vector2(0, C), edge, 4)
				if x < COLS - 1 and _open(x + 1, y, 3):
					canvas.draw_line(o + Vector2(C, 0), o + Vector2(C, C), edge, 4)
			elif s == 2:
				canvas.draw_line(o + Vector2(0, C), o + Vector2(C, 0), edge, 4)
				canvas.draw_line(o + Vector2(4, C + 1), o + Vector2(C + 1, 4), wood.lightened(0.3), 3)
			elif s == 3:
				canvas.draw_line(o, o + Vector2(C, C), edge, 4)
				canvas.draw_line(o + Vector2(-1, 4), o + Vector2(C - 4, C + 1), wood.lightened(0.3), 3)



func _open(x: int, y: int, side: int) -> bool:
	var s: = sim.solid[y * COLS + x]
	if s == 0:
		return true
	if s == 1:
		return false

	if side == 1:
		return false
	if side == 2:
		return s == 3
	if side == 3:
		return s == 2
	return true


func _cage_back() -> void :
	var r: = Rect2(box_o + sim.cage.position, sim.cage.size)
	canvas.draw_rect(r, Color(0.86, 0.74, 0.55))

	var straw: = Color(0.98, 0.84, 0.35)
	canvas.draw_rect(Rect2(r.position.x, r.end.y - 18, r.size.x, 18), straw)
	for i in 22:
		var x: = r.position.x + 6 + i * (r.size.x - 12) / 21.0
		canvas.draw_line(Vector2(x, r.end.y - 2), Vector2(x + (i % 3 - 1) * 7, r.end.y - 22), straw.darkened(0.15), 2)


func _cage_front() -> void :
	var r: = Rect2(box_o + sim.cage.position, sim.cage.size)
	var bar: = Color(0.35, 0.36, 0.42)
	var top: = r.position.y + 8
	var n: = 9
	for i in n + 1:
		var x: = r.position.x + 4 + i * (r.size.x - 8) / n
		canvas.draw_line(Vector2(x, top), Vector2(x, r.end.y), Color(bar, 0.55), 4)
	canvas.draw_line(Vector2(r.position.x, top), Vector2(r.end.x, top), bar, 6)
	canvas.draw_line(Vector2(r.position.x, top - 1), Vector2(r.end.x, top - 1), bar.lightened(0.4), 2)
	canvas.draw_line(Vector2(r.position.x, r.end.y - 3), Vector2(r.end.x, r.end.y - 3), bar, 6)


func _draw_animal() -> void :
	var r: = Rect2(box_o + sim.cage.position, sim.cage.size)
	var mood: = "medo"
	if state == "salvo" or (state == "fim" and not saved.is_empty() and saved.size() == phase):
		mood = "feliz"
	elif state == "perdeu":
		mood = "susto"
	var base: = Vector2(r.get_center().x, r.end.y - 14)
	var shake: = Vector2(sin(anim_t * 40.0) * 3.0, 0) if mood == "susto" else Vector2.ZERO
	var hop: = absf(sin(anim_t * 8.0)) * -10.0 if mood == "feliz" else sin(anim_t * 3.0) * 1.5
	critter(canvas, animal, base + shake + Vector2(0, hop), 1.0, mood, anim_t)
	if mood == "feliz":
		for i in 3:
			var hp: = base + Vector2(-40 + i * 40, -90 - fmod(anim_t * 40.0 + i * 20, 40))
			_heart(hp, 9.0)
	elif mood == "medo" and fmod(anim_t, 1.6) < 1.1:
		var dp: = base + Vector2(34, -78)
		canvas.draw_colored_polygon(PackedVector2Array([dp + Vector2(0, -10), dp + Vector2(6, 2), dp + Vector2(0, 7), dp + Vector2(-6, 2)]), Color(0.55, 0.8, 1.0))



static func critter(cv: CanvasItem, an: Dictionary, base: Vector2, s: float, mood: String, t: float) -> void :
	var sp: = SPR.tex("resgate", "a_%d_%d" % [ANIMAL_IA.get(an["name"], -1), MOOD_IA.get(mood, 0)])
	if sp != null:
		var sq: = 1.0 + sin(t * 3.0) * 0.025
		SPR.draw(cv, sp, base + Vector2(0, 4) * s, 96.0 * s / sq)
		return
	var ink: = INK
	var bc: Color = an["body"]
	var belly: Color = an["belly"]
	var body_c: = base + Vector2(0, -26) * s
	_oval(cv, body_c, Vector2(40, 28) * s, bc, ink)
	_oval(cv, body_c + Vector2(0, 6) * s, Vector2(24, 16) * s, belly if belly.v > 0.5 else bc.darkened(0.06), Color(0, 0, 0, 0))

	for sx in [-1, 1]:
		_oval(cv, base + Vector2(sx * 20, -4) * s, Vector2(10, 6) * s, bc.darkened(0.15), ink)
	var hc: = base + Vector2(0, -66) * s
	var ears: String = an["ears"]
	if ears == "longa":
		for sx in [-1, 1]:
			_oval(cv, hc + Vector2(sx * 12, -34) * s, Vector2(8, 22) * s, bc, ink)
			_oval(cv, hc + Vector2(sx * 12, -32) * s, Vector2(4, 15) * s, Color(1.0, 0.7, 0.78), Color(0, 0, 0, 0))
	elif ears == "pontuda":
		for sx in [-1, 1]:
			var e: = PackedVector2Array([hc + Vector2(sx * 10, -20) * s, hc + Vector2(sx * 28, -34) * s, hc + Vector2(sx * 26, -10) * s])
			cv.draw_colored_polygon(e, bc)
			cv.draw_polyline(PackedVector2Array([e[0], e[1], e[2]]), ink, 3)
	elif ears == "chifre":
		for sx in [-1, 1]:
			cv.draw_line(hc + Vector2(sx * 14, -18) * s, hc + Vector2(sx * 22, -36) * s, ink, 9 * s)
			cv.draw_line(hc + Vector2(sx * 14, -18) * s, hc + Vector2(sx * 22, -36) * s, Color(0.98, 0.93, 0.8), 5 * s)
		for sx in [-1, 1]:
			_oval(cv, hc + Vector2(sx * 30, -10) * s, Vector2(11, 6) * s, bc, ink)
	elif ears == "lateral":
		for sx in [-1, 1]:
			_oval(cv, hc + Vector2(sx * 30, -6) * s, Vector2(12, 6) * s, belly, ink)
	elif ears == "crista":
		for q in 3:
			_ball_s(cv, hc + Vector2(-8 + q * 8, -30 + absf(q - 1) * 4) * s, 7 * s, Color(0.95, 0.25, 0.2))
	_oval(cv, hc, Vector2(30, 27) * s, bc, ink)
	if an.get("ears", "") == "lateral" or an["name"] == "Bezerro":
		_oval(cv, hc + Vector2(0, -6) * s, Vector2(20, 15) * s, belly if belly.v < 0.5 else bc, Color(0, 0, 0, 0))

	var sn: String = an["snout"]
	var mc: = hc + Vector2(0, 12) * s
	if sn == "bico":
		var bk: = PackedVector2Array([mc + Vector2(-10, -4) * s, mc + Vector2(10, -4) * s, mc + Vector2(0, 8 if mood != "susto" else 12) * s])
		cv.draw_colored_polygon(bk, Color(1.0, 0.6, 0.15))
		cv.draw_polyline(PackedVector2Array([bk[0], bk[1], bk[2], bk[0]]), ink, 2.5)
	elif sn == "focinho":
		_oval(cv, mc, Vector2(14, 9) * s, bc.darkened(0.12), ink)
		_ball_s(cv, mc + Vector2(-5, 0) * s, 2.5 * s, ink)
		_ball_s(cv, mc + Vector2(5, 0) * s, 2.5 * s, ink)
	else:
		_oval(cv, mc + Vector2(0, -3) * s, Vector2(6, 4) * s, Color(1.0, 0.55, 0.65), ink)
	if mood == "feliz":
		cv.draw_arc(mc + Vector2(0, 6) * s, 8 * s, 0.3, PI - 0.3, 10, ink, 3)
	elif mood == "susto":
		_oval(cv, mc + Vector2(0, 12) * s, Vector2(6, 7) * s, Color(0.4, 0.1, 0.1), ink)

	var big: = 1.25 if mood == "susto" else 1.0
	for sx in [-1, 1]:
		var ec: = hc + Vector2(sx * 12, -8) * s
		_ball_s(cv, ec, 11 * s * big, Color(1, 1, 1))
		var look: = Vector2(sin(t * 1.7 + sx) * 3.0, cos(t * 1.3) * 2.0) * s
		if mood == "susto":
			look = Vector2(sin(t * 30.0) * 2.0, 0)
		cv.draw_circle(ec + look, 5 * s * big, ink)
		cv.draw_circle(ec + look + Vector2(-2, -2) * s, 1.8 * s, Color(1, 1, 1))
	if mood == "feliz":
		for sx in [-1, 1]:
			_oval(cv, hc + Vector2(sx * 22, 8) * s, Vector2(6, 4) * s, Color(1.0, 0.5, 0.55, 0.7), Color(0, 0, 0, 0))


static func _oval(cv: CanvasItem, c: Vector2, rad: Vector2, fill: Color, line: Color) -> void :
	var pts: = PackedVector2Array()
	for i in 28:
		var a2: = TAU * i / 28.0
		pts.append(c + Vector2(cos(a2) * rad.x, sin(a2) * rad.y))
	if line.a > 0.0:
		var outl: = PackedVector2Array()
		for i in 28:
			var a3: = TAU * i / 28.0
			outl.append(c + Vector2(cos(a3) * (rad.x + 3), sin(a3) * (rad.y + 3)))
		cv.draw_colored_polygon(outl, line)
	cv.draw_colored_polygon(pts, fill)


static func _ball_s(cv: CanvasItem, c: Vector2, r: float, col: Color) -> void :
	cv.draw_circle(c, r + 2.5, INK)
	cv.draw_circle(c, r, col)


func _ball(c: Vector2, r: float, col: Color) -> void :
	_ball_s(canvas, c, r, col)


func _ball_kind(kind: int, c: Vector2, r: float) -> void :
	var col: Color = COL[kind]
	canvas.draw_circle(c, r + 1.8, col.darkened(0.6))
	canvas.draw_circle(c, r, col)
	if kind == LAVA:
		canvas.draw_circle(c + Vector2(1, 1), r * 0.55, Color(1.0, 0.75, 0.2))
	elif kind == LODO:
		canvas.draw_circle(c + Vector2(2, 2), r * 0.3, col.darkened(0.3))
	elif kind == PEDRA:
		canvas.draw_line(c + Vector2( - r * 0.4, - r * 0.2), c + Vector2(r * 0.3, r * 0.3), col.darkened(0.35), 1.5)
	canvas.draw_circle(c + Vector2( - r * 0.35, - r * 0.35), r * 0.3, Color(1, 1, 1, 0.65))


func _particle(i: int) -> void :
	var c: = box_o + Vector2(sim.px[i], sim.py[i])
	var kind: = sim.k[i]
	var r: = RAD + 0.6
	# bolinha (com o brilho da lava) pronta no atlas: 1 chamada por partícula
	bake().put(canvas, "bola|%d" % kind, Rect2(-r - 6.0, -r - 6.0, r * 2.0 + 12.0, r * 2.0 + 12.0), func(cv: Control) -> void :
		var c0: = canvas
		canvas = cv
		if kind == LAVA:
			canvas.draw_circle(Vector2.ZERO, r + 5.0, Color(1.0, 0.45, 0.1, 0.18))
		_ball_kind(kind, Vector2.ZERO, r)
		canvas = c0, c)
	if kind == PEDRA and sim.t[i] > 0.0:
		canvas.draw_circle(c, r, Color(1.0, 0.5, 0.2, sim.t[i] * 2.5))


func _crow(c: Vector2, flap: bool, s: float, alpha: float) -> void :
	var sp: = SPR.tex("resgate", "corvo_asa" if flap else "corvo")
	if sp != null:
		SPR.draw_fit(canvas, sp, Rect2(c - Vector2(32, 34) * s, Vector2(64, 60) * s), Color(1, 1, 1, alpha))
		return
	var body_c: = Color(0.17, 0.16, 0.24, alpha)
	var ink: = Color(INK, alpha)

	var wy: = -14.0 if flap else 2.0
	for sx in [-1, 1]:
		var wing: = PackedVector2Array([c + Vector2(sx * 8, -2) * s, c + Vector2(sx * 26, wy) * s, c + Vector2(sx * 20, 8) * s])
		canvas.draw_colored_polygon(wing, body_c.lightened(0.12))
		canvas.draw_polyline(PackedVector2Array([wing[0], wing[1], wing[2]]), ink, 2)
	_oval(canvas, c + Vector2(0, 2) * s, Vector2(16, 14) * s, body_c, ink)
	_oval(canvas, c + Vector2(0, -12) * s, Vector2(11, 10) * s, body_c, Color(0, 0, 0, 0))

	canvas.draw_line(c + Vector2(0, -20) * s, c + Vector2(-4, -28) * s, body_c, 3)
	canvas.draw_line(c + Vector2(2, -20) * s, c + Vector2(4, -27) * s, body_c, 3)

	var bk: = PackedVector2Array([c + Vector2(-6, -8) * s, c + Vector2(6, -8) * s, c + Vector2(0, 2) * s])
	canvas.draw_colored_polygon(bk, Color(1.0, 0.62, 0.15, alpha))
	canvas.draw_polyline(PackedVector2Array([bk[0], bk[1], bk[2], bk[0]]), ink, 1.5)
	for sx in [-1, 1]:
		var ec: = c + Vector2(sx * 6, -15) * s
		canvas.draw_circle(ec, 6 * s, Color(1, 1, 1, alpha))
		canvas.draw_circle(ec + Vector2(sin(anim_t * 2.0 + sx) * 1.5, 1.0) * s, 3 * s, ink)

	canvas.draw_line(c + Vector2(-11, -23) * s, c + Vector2(-2, -19) * s, ink, 2.5)
	canvas.draw_line(c + Vector2(11, -23) * s, c + Vector2(2, -19) * s, ink, 2.5)

	for sx in [-1, 1]:
		canvas.draw_line(c + Vector2(sx * 5, 15) * s, c + Vector2(sx * 7, 20) * s, Color(1.0, 0.62, 0.15, alpha), 3)


func _pins() -> void :
	var gold: = Ui.GOLD
	for p: Dictionary in sim.pins:
		if p["gone"]:
			continue
		var r: = sim.pin_rect(p)
		r.position += box_o
		var side: int = p["side"]

		var hp: = _handle_pos(p)
		var shaft: = Rect2(r.position, r.size)
		if side > 0:
			shaft.end = Vector2(hp.x - 14, shaft.end.y)
		else:
			shaft.position.x = hp.x + 14
			shaft.size.x = r.end.x - shaft.position.x
		canvas.draw_style_box(sbox_cached(gold, gold.darkened(0.5), 6, 2), shaft)
		canvas.draw_line(Vector2(shaft.position.x + 4, shaft.position.y + 3), Vector2(shaft.end.x - 4, shaft.position.y + 3), Color(1, 1, 0.85, 0.85), 2)

		var tip: = Vector2(shaft.position.x if side > 0 else shaft.end.x, shaft.get_center().y)
		canvas.draw_circle(tip, 7.0, gold.darkened(0.5))
		canvas.draw_circle(tip, 5.0, gold)

		var pulse: = 1.0 + (sin(anim_t * 5.0 + p["id"]) * 0.06 if not p["pulling"] else 0.0)
		canvas.draw_arc(hp, 16 * pulse, 0, TAU, 28, gold.darkened(0.55), 11)
		canvas.draw_arc(hp, 16 * pulse, 0, TAU, 28, gold, 7)
		canvas.draw_arc(hp, 16 * pulse, PI * 1.1, PI * 1.6, 8, Color(1, 1, 0.85), 2.5)

		_txt(str(p["id"]), hp + Vector2(-5, 6), 15, INK)


func _effects() -> void :
	for e: Dictionary in effects:
		var t: float = e["t"]
		var life: float = e["life"]
		var f: = t / life
		var p: Vector2 = box_o + e["pos"]
		match e["kind"]:
			"vapor":
				for q in 3:
					canvas.draw_circle(p + Vector2((q - 1) * 7, - f * 40 - q * 5), 6 + f * 8, Color(1, 1, 1, 0.7 * (1.0 - f)))
			"fumaca":
				canvas.draw_circle(p + Vector2(0, - f * 30), 5 + f * 9, Color(0.25, 0.22, 0.22, 0.6 * (1.0 - f)))
			"migalha":
				for q in 4:
					var ang: = TAU * q / 4.0 + float(e["seed"]) * 3.0
					canvas.draw_circle(p + Vector2(cos(ang), sin(ang)) * f * 18, 3, Color(1.0, 0.8, 0.2, 1.0 - f))
			"voa":
				var fp: = p + Vector2(f * 140 * (1 if float(e["seed"]) > 0.5 else -1), - f * 320)
				_crow(fp, fmod(t * 10.0, 2.0) < 1.0, 0.9, 1.0 - f * 0.6)
				_txt("Cróóó!", fp + Vector2(-30, -34), 18, Color(1, 1, 1, 1.0 - f), -1, HORIZONTAL_ALIGNMENT_LEFT, 5, Color(INK, 1.0 - f))


func _heart(c: Vector2, r: float) -> void :
	var col: = Color(0.95, 0.3, 0.4)
	canvas.draw_circle(c + Vector2( - r * 0.5, 0), r * 0.62, col)
	canvas.draw_circle(c + Vector2(r * 0.5, 0), r * 0.62, col)
	canvas.draw_colored_polygon(PackedVector2Array([c + Vector2( - r * 1.08, r * 0.2), c + Vector2(r * 1.08, r * 0.2), c + Vector2(0, r * 1.3)]), col)


func _banner() -> void :
	if msg == "":
		return
	var big: = state in ["salvo", "perdeu", "fim"]
	var size: = 34 if big else 22
	var w: = font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 44
	var c: = Vector2(box_o.x + sim.w() * 0.5, box_o.y + (sim.h() * 0.45 if big else -2))
	if not big:
		return
	var col: = Ui.GREEN if state == "salvo" or (state == "fim" and not saved.is_empty()) else Ui.RED
	var r: = Rect2(c - Vector2(w * 0.5, 34), Vector2(w, 64))
	var pop: = minf(1.0, state_t * 6.0 + 0.4)
	r = Rect2(c - r.size * 0.5 * pop, r.size * pop)
	canvas.draw_style_box(sbox_cached(col, col.darkened(0.5), 20, 4), r)
	if pop >= 1.0:
		_txt(msg, Vector2(r.position.x, r.get_center().y + 12), size, Color(1, 1, 1), r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 7, col.darkened(0.6))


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



func _move_hand(to: Vector2) -> void :
	hand_on = true
	var from: = hand if hand.x > 0 else to + Vector2(120, 160)
	for i in 14:
		hand = from.lerp(to, ease((i + 1) / 14.0, -2.0))
		await get_tree().process_frame
	hand_press = 0.25


func autoplay() -> void :
	auto = true
	await wait(0.8)
	while not done and phase < PHASES:

		while not done and state != "jogando" and state != "fim":
			await get_tree().process_frame
		if done or state == "fim":
			break
		var cur: = phase
		var cur_tries: = tries
		var lv: Dictionary = LEVELS[picks[phase]]
		var since: = 0.0
		for id: int in lv["order"]:

			since = 0.0
			while state == "jogando" and sim.calm < 0.4 and since < 3.0:
				await get_tree().process_frame
				since += get_process_delta_time()
			if state != "jogando" or done:
				break
			var p: = sim.pin(id)
			await _move_hand(_handle_pos(p))
			await wait(0.15)
			tap(_handle_pos(p))
			await wait(0.3)
		hand_on = false
		while not done and phase == cur and tries == cur_tries and state != "fim":
			await get_tree().process_frame
	if not done:
		await wait(1.5)
		_end()
