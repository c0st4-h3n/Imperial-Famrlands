extends "res://scripts/minigames/base.gd"












const FASES = preload("res://scripts/minigames/combo_fases.gd")


const WORLDS: = [
	{"name": "Feira da Vila", "from": 1, "to": 20, "stars_needed": 0, "bg": Color(0.2, 0.42, 0.2), "accent": Color(0.98, 0.74, 0.12)}, 
	{"name": "Feira do Porto", "from": 21, "to": 40, "stars_needed": 25, "bg": Color(0.13, 0.3, 0.45), "accent": Color(0.35, 0.78, 0.95)}, 
	{"name": "Feira Imperial", "from": 41, "to": 60, "stars_needed": 60, "bg": Color(0.36, 0.14, 0.34), "accent": Color(0.95, 0.45, 0.75)}, 
]
const SHOP: = [
	{"id": "galinha_bomba", "name": "Galinha-bomba", "kind": "boost", "price": 4, "n": 1, 
		"desc": "Começa a fase com uma galinha-bomba no tabuleiro: troque com qualquer vizinha e ela explode tudo em volta (3 x 3)."}, 
	{"id": "mais5", "name": "+5 jogadas", "kind": "boost", "price": 6, "n": 1, 
		"desc": "Cinco jogadas a mais na fase (ou 15 segundos nas fases de relógio). As estrelas contam só o normal."}, 
	{"id": "skin_noite", "name": "Feira à Noite", "kind": "skin", "price": 20, "slot": "skin", 
		"desc": "Tabuleiro de festa noturna, com grama azulada e lanternas."}, 
	{"id": "chuva", "name": "Chuva", "kind": "boost", "price": 7, "n": 1, 
		"desc": "Uma chuvarada no começo da fase: 3 colheitas viram Regadores."}, 
	{"id": "bilhete", "name": "Bilhete da Sorte", "kind": "perm", "price": 30, 
		"desc": "Para sempre: +1 Fita da Feira em toda vitória e +2 em cada baú de prêmio."}, 
]
const BAU_EVERY: = 10
const SEC_PER_MOVE: = 3.0

static func levels() -> Array:
	return FASES.FASES

const INFO: = {"name": "Feira do Combo", "genre": "match-3", "level": 1, "island": "", 
	"desc": "Troque colheitas vizinhas e junte 3 ou mais. Cumpra a meta antes de acabar as jogadas.", 
	"cost": {"energia": 1}, "hint": "moedas e colheitas"}

const N: = 8
const CROPS: = ["tomate", "cenoura", "repolho", "milho", "uva", "abobora"]
const NAMES: = {"tomate": "tomates", "cenoura": "cenouras", "repolho": "repolhos", "milho": "milhos", "uva": "uvas", 
	"abobora": "abóboras", "corvo": "corvos", "lagarta": "lagartas", "caixote": "caixotes", "gelo": "gelos", 
	"ouro": "colheitas de ouro", "cadeado": "cadeados", "chefe": "vida do chefe"}

const META_RES: = {"tomate": "tomate", "cenoura": "graos", "repolho": "repolho", "milho": "milho", "uva": "uva", 
	"abobora": "abobora", "corvo": "graos", "lagarta": "repolho", "caixote": "madeira", "gelo": "leite", 
	"ouro": "moedas", "cadeado": "pedra", "chefe": "torta"}
const S_NONE: = 0
const S_ROW: = 1
const S_COL: = 2
const S_BOMB: = 3
const S_TRATOR: = 4
const S_GALINHA: = 5
const O_NONE: = 0
const O_CORVO: = 1
const O_LAGARTA: = 2
const O_CAIXOTE: = 3
const PEST: = ["", "corvo", "lagarta", "caixote"]

const BOSSES: = {
	"corvo_rei": {"name": "Corvo-Rei", "every": 3, "act": "solta corvos", "col": Color(0.24, 0.22, 0.36)}, 
	"porco": {"name": "Porco Glutão", "every": 3, "act": "come uma fileira", "col": Color(0.96, 0.6, 0.66)}, 
	"raposa": {"name": "Raposa Sorrateira", "every": 3, "act": "tranca colheitas", "col": Color(0.95, 0.5, 0.16)}, 
}

const BOOSTS: = [
	{"id": "regador", "name": "Regador", "s": S_ROW, "res": "tomate", "n": 8}, 
	{"id": "espantalho", "name": "Espantalho", "s": S_BOMB, "res": "milho", "n": 8}, 
	{"id": "trator", "name": "Trator", "s": S_TRATOR, "res": "abobora", "n": 6}, 
]



class Board:
	var c: Array = []
	var s: Array = []
	var o: Array = []
	var hp: Array = []
	var ice: Array = []
	var gold: Array = []
	var lock: Array = []
	var ncol: = 5
	var gold_p: = 0.0
	var boss: = ""
	var boss_t: = 0
	var got: = {}
	var lag_hit: = false
	var record: = true
	var steps: Array = []
	var spawned: = 0
	var rng: = RandomNumberGenerator.new()

	func _init(k: = 5, sd: = 1, fill: = true) -> void :
		ncol = k
		rng.seed = sd
		if fill:
			for i in 64:
				c.append(-1)
				s.append(0)
				o.append(0)
				hp.append(0)
				ice.append(0)
				gold.append(false)
				lock.append(0)

	func copy() -> RefCounted:
		var b = get_script().new(ncol, 1, false)
		b.c = c.duplicate()
		b.s = s.duplicate()
		b.o = o.duplicate()
		b.hp = hp.duplicate()
		b.ice = ice.duplicate()
		b.gold = gold.duplicate()
		b.lock = lock.duplicate()
		b.gold_p = gold_p
		b.boss = boss
		b.boss_t = boss_t
		b.got = got.duplicate()
		b.rng.state = rng.state
		return b

	func snap() -> Array:
		return [c.duplicate(), s.duplicate(), o.duplicate(), hp.duplicate(), ice.duplicate(), gold.duplicate(), lock.duplicate()]

	func add(k: String, n: = 1) -> void :
		got[k] = got.get(k, 0) + n


static func board_from(rows: Array, k: = 5) -> Board:


	var b: = Board.new(k, 3)
	for y in N:
		var cells: PackedStringArray = (rows[y] as String).split(" ", false)
		for x in N:
			var t: String = cells[x]
			var i: = y * N + x
			match t[0]:
				"C":
					b.o[i] = O_CORVO;b.hp[i] = 1
				"L":
					b.o[i] = O_LAGARTA;b.hp[i] = 1
				"X":
					b.o[i] = O_CAIXOTE;b.hp[i] = 2
				"T":
					b.s[i] = S_TRATOR
				"G":
					b.s[i] = S_GALINHA
				_:
					b.c[i] = int(t[0])
					if t.length() > 1:
						b.s[i] = {"h": S_ROW, "v": S_COL, "b": S_BOMB}[t[1]]
	return b



static func adjacent(a: int, d: int) -> bool:
	var ax: = a % N
	var dx: = d % N
	return (abs(a - d) == 1 and int(a / N) == int(d / N)) or (abs(a - d) == N and ax == dx)


static func neighbors(i: int) -> Array:
	var r: = []
	var x: = i % N
	var y: = int(i / N)
	if x > 0: r.append(i - 1)
	if x < N - 1: r.append(i + 1)
	if y > 0: r.append(i - N)
	if y < N - 1: r.append(i + N)
	return r



static func line_at(b: Board, i: int) -> int:
	var k: int = b.c[i]
	if k < 0:
		return 0
	var x: = i % N
	var y: = int(i / N)
	var h: = 1
	var e: = x - 1
	while e >= 0 and b.c[y * N + e] == k:
		h += 1;e -= 1
	e = x + 1
	while e < N and b.c[y * N + e] == k:
		h += 1;e += 1
	var v: = 1
	e = y - 1
	while e >= 0 and b.c[e * N + x] == k:
		v += 1;e -= 1
	e = y + 1
	while e < N and b.c[e * N + x] == k:
		v += 1;e += 1
	return max(h, v)


static func _swap(b: Board, a: int, d: int) -> void :
	var t: int = b.c[a];b.c[a] = b.c[d];b.c[d] = t
	t = b.s[a];b.s[a] = b.s[d];b.s[d] = t
	var g: bool = b.gold[a];b.gold[a] = b.gold[d];b.gold[d] = g



static func swap_ok(b: Board, a: int, d: int) -> bool:
	if a < 0 or d < 0 or a >= N * N or d >= N * N or not adjacent(a, d):
		return false
	if b.o[a] != O_NONE or b.o[d] != O_NONE or b.lock[a] != 0 or b.lock[d] != 0:
		return false
	if b.s[a] >= S_TRATOR or b.s[d] >= S_TRATOR:
		return true
	if b.s[a] != S_NONE and b.s[d] != S_NONE:
		return true
	if b.c[a] == b.c[d]:
		return false
	_swap(b, a, d)
	var ok: = line_at(b, a) >= 3 or line_at(b, d) >= 3
	_swap(b, a, d)
	return ok


static func moves_list(b: Board) -> Array:
	var r: = []
	for i in N * N:
		if i % N < N - 1 and swap_ok(b, i, i + 1):
			r.append([i, i + 1])
		if i < N * (N - 1) and swap_ok(b, i, i + N):
			r.append([i, i + N])
	return r


static func has_move(b: Board) -> bool:
	for i in N * N:
		if i % N < N - 1 and swap_ok(b, i, i + 1):
			return true
		if i < N * (N - 1) and swap_ok(b, i, i + N):
			return true
	return false



static func find_groups(b: Board) -> Array:
	var runs: = []
	for y in N:
		var x: = 0
		while x < N:
			var k: int = b.c[y * N + x]
			var e: = x
			while e + 1 < N and k >= 0 and b.c[y * N + e + 1] == k:
				e += 1
			if k >= 0 and e - x >= 2:
				var cells: = []
				for j in range(x, e + 1):
					cells.append(y * N + j)
				runs.append({"cells": cells, "h": true})
			x = e + 1
	for x in N:
		var y: = 0
		while y < N:
			var k: int = b.c[y * N + x]
			var e: = y
			while e + 1 < N and k >= 0 and b.c[(e + 1) * N + x] == k:
				e += 1
			if k >= 0 and e - y >= 2:
				var cells: = []
				for j in range(y, e + 1):
					cells.append(j * N + x)
				runs.append({"cells": cells, "h": false})
			y = e + 1
	var groups: = []
	for r: Dictionary in runs:
		var hit: = []
		for g: Dictionary in groups:
			for cell: int in r["cells"]:
				if g["cells"].has(cell):
					hit.append(g)
					break
		var g2: Dictionary
		if hit.is_empty():
			g2 = {"cells": {}, "runs": [], "color": b.c[r["cells"][0]]}
			groups.append(g2)
		else:
			g2 = hit[0]
			for j in range(1, hit.size()):
				var other: Dictionary = hit[j]
				g2["cells"].merge(other["cells"])
				g2["runs"].append_array(other["runs"])
				groups.erase(other)
		for cell: int in r["cells"]:
			g2["cells"][cell] = true
		g2["runs"].append(r)
	return groups



static func special_for(g: Dictionary) -> int:
	var longest: = 0
	var has_h: = false
	var has_v: = false
	var long_h: = false
	for r: Dictionary in g["runs"]:
		var n: int = r["cells"].size()
		if r["h"]:
			has_h = true
		else:
			has_v = true
		if n > longest:
			longest = n
			long_h = r["h"]
	if longest >= 5:
		return S_TRATOR
	if has_h and has_v:
		return S_BOMB
	if longest == 4:
		return S_ROW if long_h else S_COL
	return S_NONE


static func spawn_pos(g: Dictionary, moved: Array) -> int:
	for m: int in moved:
		if g["cells"].has(m):
			return m
	var hs: = {}
	for r: Dictionary in g["runs"]:
		if r["h"]:
			for cell: int in r["cells"]:
				hs[cell] = true
	for r: Dictionary in g["runs"]:
		if not r["h"]:
			for cell: int in r["cells"]:
				if hs.has(cell):
					return cell
	var best: Array = []
	for r: Dictionary in g["runs"]:
		if (r["cells"] as Array).size() > best.size():
			best = r["cells"]
	return best[int(best.size() / 2)]


static func _most_common(b: Board, skip: Dictionary) -> int:
	var cnt: = [0, 0, 0, 0, 0, 0]
	for i in N * N:
		if b.c[i] >= 0 and not skip.has(i):
			cnt[b.c[i]] += 1
	var best: = 0
	for k in 6:
		if cnt[k] > cnt[best]:
			best = k
	return best



static func _blast(b: Board, queue: Array, clear: Dictionary, hits: Dictionary, fx: Array) -> void :
	var qi: = 0
	while qi < queue.size():
		var i: int = queue[qi]
		qi += 1
		if clear.has(i):
			continue
		if b.o[i] != O_NONE:
			hits[i] = true
			continue
		if b.c[i] < 0 and b.s[i] == S_NONE:
			continue
		clear[i] = true
		var x: = i % N
		var y: = int(i / N)
		match b.s[i]:
			S_ROW:
				fx.append(["row", i])
				for j in N:
					queue.append(y * N + j)
			S_COL:
				fx.append(["col", i])
				for j in N:
					queue.append(j * N + x)
			S_BOMB:
				fx.append(["bomb", i, 1])
				_area(queue, x, y, 1)
			S_GALINHA:
				fx.append(["galinha", i, 1])
				_area(queue, x, y, 1)
			S_TRATOR:
				var k: = _most_common(b, clear)
				fx.append(["trator", i, k])
				for j in N * N:
					if b.c[j] == k:
						queue.append(j)


static func _area(queue: Array, x: int, y: int, r: int) -> void :
	for yy in range(y - r, y + r + 1):
		for xx in range(x - r, x + r + 1):
			if xx >= 0 and yy >= 0 and xx < N and yy < N:
				queue.append(yy * N + xx)



static func _combo(b: Board, p: int, q: int, queue: Array, pre: Dictionary, fx: Array) -> void :
	var sp: int = b.s[p]
	var sq: int = b.s[q]
	var x: = p % N
	var y: = int(p / N)
	if sp == S_GALINHA or sq == S_GALINHA:

		var gp: = p if sp == S_GALINHA else q
		var rad: = 2 if sp == sq else 1
		pre[gp] = true
		fx.append(["galinha", gp, rad])
		_area(queue, gp % N, int(gp / N), rad)
		return
	if sp == S_TRATOR and sq == S_TRATOR:
		pre[p] = true;pre[q] = true
		fx.append(["all", p])
		for j in N * N:
			queue.append(j)
	elif sp == S_TRATOR or sq == S_TRATOR:
		var t: = p if sp == S_TRATOR else q
		var other: = q if t == p else p
		var so: int = b.s[other]
		var k: int = b.c[other]
		pre[t] = true
		fx.append(["trator", t, k])
		for j in N * N:
			if b.c[j] == k and b.o[j] == O_NONE:
				if so != S_NONE and b.s[j] == S_NONE:
					b.s[j] = (S_ROW if j % 2 == 0 else S_COL) if so != S_BOMB else S_BOMB
				queue.append(j)
	else:
		pre[p] = true;pre[q] = true
		var stripes: = int(sp != S_BOMB) + int(sq != S_BOMB)
		if stripes == 2:
			fx.append(["row", p]);fx.append(["col", p])
			for j in N:
				queue.append(y * N + j)
				queue.append(j * N + x)
		elif stripes == 1:
			for d in [-1, 0, 1]:
				if y + d >= 0 and y + d < N:
					fx.append(["row", (y + d) * N + x])
					for j in N:
						queue.append((y + d) * N + j)
				if x + d >= 0 and x + d < N:
					fx.append(["col", y * N + x + d])
					for j in N:
						queue.append(j * N + x + d)
		else:
			fx.append(["bomb", p, 2])
			_area(queue, x, y, 2)




static func play(b: Board, a: int, d: int, max_steps: = 99) -> bool:
	if not swap_ok(b, a, d):
		return false
	b.steps = []
	b.lag_hit = false
	b.spawned = 0
	_swap(b, a, d)
	var queue: = []
	var pre: = {}
	var fx: = []
	var sp: int = b.s[d]
	var sq: int = b.s[a]
	if sp >= S_TRATOR or sq >= S_TRATOR or (sp != S_NONE and sq != S_NONE):
		_combo(b, d, a, queue, pre, fx)
	resolve(b, queue, pre, fx, [d, a], max_steps)
	if max_steps > 1:
		lagarta_eats(b)
		boss_act(b)
		if not has_move(b):
			shuffle(b)
	return true


static func resolve(b: Board, queue: Array, pre: Dictionary, fx: Array, moved: Array, max_steps: = 99) -> int:
	var step: = 0
	while step < max_steps:
		var groups: = find_groups(b)
		if groups.is_empty() and queue.is_empty() and pre.is_empty():
			break
		var clear: = pre
		var hits: = {}
		var spawns: = []
		for g: Dictionary in groups:
			for i: int in g["cells"]:
				queue.append(i)
				for nb: int in neighbors(i):
					if b.o[nb] != O_NONE:
						hits[nb] = true
			var sp: = special_for(g)
			if sp != S_NONE:
				spawns.append([spawn_pos(g, moved), sp, g["color"]])
		_blast(b, queue, clear, hits, fx)
		var cells: = []
		var freed: = []
		var thaw: = []
		for i: int in clear:
			if b.lock[i] != 0:

				b.lock[i] = 0
				b.s[i] = S_NONE
				b.add("cadeado")
				freed.append(i)
				continue
			cells.append(i)
		for i: int in cells:
			if b.c[i] >= 0:
				b.add(CROPS[b.c[i]])
			if b.gold[i]:
				b.add("ouro")
				b.gold[i] = false
			if b.ice[i] > 0:
				b.ice[i] -= 1
				thaw.append(i)
				if b.ice[i] == 0:
					b.add("gelo")
			b.c[i] = -1
			b.s[i] = S_NONE
		var gone: = []
		for i: int in hits:
			b.hp[i] -= 1
			if b.hp[i] <= 0:
				b.add(PEST[b.o[i]])
				if b.o[i] == O_LAGARTA:
					b.lag_hit = true
				b.o[i] = O_NONE
				b.hp[i] = 0
				b.c[i] = -1
				gone.append(i)
		if b.boss != "":
			b.add("chefe", cells.size() + 4 * fx.size() + 3 * gone.size() + 2 * freed.size())
		var made: = []
		for sp2: Array in spawns:
			var pos: int = sp2[0]
			b.s[pos] = sp2[1]
			b.c[pos] = -1 if sp2[1] == S_TRATOR else sp2[2]
			made.append(pos)
			b.spawned += 1
		if b.record:
			b.steps.append({"t": "clear", "cells": cells, "fx": fx, "hits": hits.keys(), "gone": gone, "made": made, "freed": freed, "thaw": thaw, "snap": b.snap()})
		step += 1
		queue = []
		pre = {}
		fx = []
		moved = []
		if step >= max_steps:
			break
		gravity(b)
	return step



static func gravity(b: Board) -> void :
	var moves: = {}
	for x in N:
		var slots: = []
		for y in range(N - 1, -1, -1):
			if b.o[y * N + x] == O_NONE and b.lock[y * N + x] == 0:
				slots.append(y)
		var pieces: = []
		for y: int in slots:
			var i: int = y * N + x
			if b.c[i] >= 0 or b.s[i] != S_NONE:
				pieces.append([y, b.c[i], b.s[i], b.gold[i]])
		var fresh: = slots.size() - pieces.size()
		for j in slots.size():
			var y: int = slots[j]
			var i: int = y * N + x
			if j < pieces.size():
				var p: Array = pieces[j]
				b.c[i] = p[1]
				b.s[i] = p[2]
				b.gold[i] = p[3]
				if p[0] != y:
					moves[i] = y - p[0]
			else:
				b.c[i] = b.rng.randi() % b.ncol
				b.s[i] = S_NONE
				b.gold[i] = b.gold_p > 0.0 and b.rng.randf() < b.gold_p
				var nth: = j - pieces.size()
				moves[i] = y - (nth - fresh)
	if b.record and not moves.is_empty():
		b.steps.append({"t": "fall", "moves": moves, "snap": b.snap()})



static func lagarta_eats(b: Board) -> int:
	if b.lag_hit:
		return -1
	var cand: = []
	for i in N * N:
		if b.o[i] == O_LAGARTA:
			for nb: int in neighbors(i):
				if b.o[nb] == O_NONE and b.c[nb] >= 0 and b.s[nb] == S_NONE and b.lock[nb] == 0:
					cand.append([i, nb])
	if cand.is_empty():
		return -1
	var pick: Array = cand[b.rng.randi() % cand.size()]
	var t: int = pick[1]
	b.o[t] = O_LAGARTA
	b.hp[t] = 1
	b.c[t] = -1
	b.s[t] = S_NONE
	b.gold[t] = false
	if b.record:
		b.steps.append({"t": "eat", "from": pick[0], "to": t, "snap": b.snap()})
	return t



static func _plain(b: Board, y0: = 0, y1: = N - 1) -> Array:
	var r: = []
	for i in range(y0 * N, (y1 + 1) * N):
		if b.o[i] == O_NONE and b.c[i] >= 0 and b.s[i] == S_NONE and b.lock[i] == 0:
			r.append(i)
	return r





static func boss_act(b: Board) -> Array:
	if b.boss == "":
		return []
	b.boss_t += 1
	if b.boss_t < int(BOSSES[b.boss]["every"]):
		return []
	b.boss_t = 0
	var hit: = []
	match b.boss:
		"corvo_rei":
			var nc: = 0
			for i in N * N:
				if b.o[i] == O_CORVO:
					nc += 1
			var cand: = _plain(b, 0, 5)
			for k in mini(2, 8 - nc):
				if cand.is_empty():
					break
				var i: int = cand.pop_at(b.rng.randi() % cand.size())
				b.o[i] = O_CORVO
				b.hp[i] = 1
				b.c[i] = -1
				b.gold[i] = false
				hit.append(i)
		"porco":
			var best_y: = -1
			var best_n: = 0
			for y in range(4, N):
				var n: = _plain(b, y, y).size()
				if n > best_n:
					best_n = n
					best_y = y
			if best_y >= 0:
				hit = _plain(b, best_y, best_y)
				for i: int in hit:
					b.c[i] = -1
					b.gold[i] = false
				b.got["chefe"] = maxi(0, int(b.got.get("chefe", 0)) - hit.size())
		"raposa":
			var sp: = []
			for i in N * N:
				if b.s[i] != S_NONE and b.o[i] == O_NONE:
					sp.append(i)
			if not sp.is_empty():
				var i: int = sp[b.rng.randi() % sp.size()]
				if b.c[i] < 0:
					b.c[i] = b.rng.randi() % b.ncol
				b.s[i] = S_NONE
				hit.append(i)
			var cand: = _plain(b, 1, 6)
			for k in 2:
				if cand.is_empty():
					break
				var i: int = cand.pop_at(b.rng.randi() % cand.size())
				b.lock[i] = 1
				hit.append(i)
	if b.record and not hit.is_empty():
		b.steps.append({"t": "boss", "kind": b.boss, "cells": hit, "snap": b.snap()})
	if b.boss == "porco" and not hit.is_empty():
		gravity(b)

		if not find_groups(b).is_empty():
			b.boss = ""
			resolve(b, [], {}, [], [])
			b.boss = "porco"
	return hit



static func shuffle(b: Board) -> void :
	var cells: = []
	for i in N * N:
		if b.o[i] == O_NONE and b.s[i] == S_NONE and b.c[i] >= 0 and b.lock[i] == 0:
			cells.append(i)
	for tries in 60:
		if tries < 30:
			var cols: = []
			for i: int in cells:
				cols.append(b.c[i])
			for j in range(cols.size() - 1, 0, -1):
				var r: = b.rng.randi() % (j + 1)
				var t: int = cols[j];cols[j] = cols[r];cols[r] = t
			for j in cells.size():
				b.c[cells[j]] = cols[j]
		else:
			_fill(b, b.rng, cells)
		if find_groups(b).is_empty() and has_move(b):
			break
	if b.record:
		b.steps.append({"t": "shuffle", "snap": b.snap()})



static func _fill(b: Board, r: RandomNumberGenerator, cells: Array) -> void :
	for i: int in cells:
		b.c[i] = -1
	for i: int in cells:
		var x: = i % N
		var y: = int(i / N)
		var opts: = []
		for k in b.ncol:
			if x >= 2 and b.c[i - 1] == k and b.c[i - 2] == k:
				continue
			if y >= 2 and b.c[i - N] == k and b.c[i - 2 * N] == k:
				continue
			if x <= N - 3 and b.c[i + 1] == k and b.c[i + 2] == k:
				continue
			if y <= N - 3 and b.c[i + N] == k and b.c[i + 2 * N] == k:
				continue
			opts.append(k)
		b.c[i] = opts[r.randi() % opts.size()] if not opts.is_empty() else r.randi() % b.ncol



static func fase_count() -> int:
	return FASES.FASES.size()


static func level(fase: int) -> Dictionary:
	return FASES.FASES[clampi(fase, 1, fase_count()) - 1]


static func timed(lv: Dictionary) -> bool:
	return lv.has("tempo")



static func budget(lv: Dictionary) -> int:
	return int(lv["tempo"]) if timed(lv) else int(lv["j"])




static func make_board(fase: int, sd: int, boost: = S_NONE) -> Board:
	var lv: = level(fase)
	var b: = Board.new(lv["k"], sd)
	var lr: = RandomNumberGenerator.new()
	lr.seed = fase * 7919 + 13
	var pr: Dictionary = lv.get("pragas", {})
	for kind: String in ["caixote", "corvo", "lagarta"]:
		var n: int = pr.get(kind, 0)
		var o: = PEST.find(kind)
		var y0: = 3 if kind == "caixote" else (1 if kind == "corvo" else 2)
		var tries: = 0
		while n > 0 and tries < 400:
			tries += 1
			var x: = lr.randi() % N
			var y: = y0 + lr.randi() % (N - 1 - y0)
			var i: = y * N + x
			var m: = y * N + (N - 1 - x)
			if b.o[i] != O_NONE or b.o[m] != O_NONE:
				continue
			b.o[i] = o
			b.hp[i] = 2 if o == O_CAIXOTE else 1
			n -= 1
			if n > 0 and m != i:
				b.o[m] = o
				b.hp[m] = b.hp[i]
				n -= 1

	var ng: int = lv.get("gelo", 0)
	var ice_hp: int = lv.get("gelo_hp", 1)
	var order: = []
	for y in range(N - 1, -1, -1):
		for x in [3, 4, 2, 5, 1, 6, 0, 7]:
			order.append(y * N + x)
	for i: int in order:
		if ng <= 0:
			break
		if b.o[i] == O_NONE and (lr.randf() < 0.75 or ng >= 40):
			b.ice[i] = ice_hp
			ng -= 1
	var cells: = []
	for i in N * N:
		if b.o[i] == O_NONE:
			cells.append(i)
	for tries in 50:
		_fill(b, b.rng, cells)
		if find_groups(b).is_empty() and has_move(b):
			break

	var nl: int = lv.get("cadeado", 0)
	var tries2: = 0
	while nl > 0 and tries2 < 400:
		tries2 += 1
		var i: = (1 + lr.randi() % (N - 2)) * N + lr.randi() % N
		if b.o[i] != O_NONE or b.lock[i] != 0:
			continue
		b.lock[i] = 1
		if not has_move(b):
			b.lock[i] = 0
			continue
		nl -= 1
	b.gold_p = float(lv.get("ouro", 0.0))
	if b.gold_p > 0.0:
		var spots: = _plain(b)
		for k in 4:
			if not spots.is_empty():
				b.gold[spots.pop_at(lr.randi() % spots.size())] = true
	b.boss = String(lv.get("chefe", ""))
	if boost != S_NONE:
		place_boost(b, boost)
	return b



static func place_boost(b: Board, boost: int) -> int:
	var spots: = []
	for i in N * N:
		if b.o[i] == O_NONE and b.s[i] == S_NONE and b.lock[i] == 0 and int(i / N) >= 2 and int(i / N) <= 5 and i % N >= 2 and i % N <= 5:
			spots.append(i)
	if spots.is_empty():
		return -1
	var at: int = spots[b.rng.randi() % spots.size()]
	b.s[at] = boost
	if boost >= S_TRATOR:
		b.c[at] = -1
		b.gold[at] = false
	return at



static func place_rain(b: Board, n: = 3) -> Array:
	var spots: = _plain(b, 1, 6)
	var r: = []
	for k in n:
		if spots.is_empty():
			break
		var i: int = spots.pop_at(b.rng.randi() % spots.size())
		b.s[i] = S_ROW if k % 2 == 0 else S_COL
		r.append(i)
	return r


static func goals_met(got: Dictionary, meta: Dictionary) -> bool:
	for k: String in meta:
		if got.get(k, 0) < meta[k]:
			return false
	return true



static func turn_result(got: Dictionary, meta: Dictionary, left: int) -> String:
	if goals_met(got, meta):
		return "win"
	return "lose" if left <= 0 else ""



static func stars_for(left: int, moves: int) -> int:
	if left >= ceili(moves * 0.3):
		return 3
	if left >= ceili(moves * 0.15):
		return 2
	return 1


static func score_for(got: Dictionary, left: int, win: bool) -> int:
	var n: = 0
	for k: String in got:
		var per: = 10
		if k in PEST or k == "cadeado" or k == "gelo":
			per = 30
		elif k == "ouro":
			per = 50
		elif k == "chefe":
			per = 5
		n += maxi(0, int(got[k])) * per
	return n + (left * 50 if win else 0)


static func rewards_for(fase: int, win: bool, left: int) -> Dictionary:
	var lv: = level(fase)
	if not win:
		return {"moedas": 5}
	var st3: = stars_for(left, budget(lv))
	var r: = {"moedas": mini(200, 15 + fase * 2 + st3 * 10)}
	for k: String in lv["meta"]:
		var res: String = META_RES[k]
		r[res] = r.get(res, 0) + clampi(ceili(int(lv["meta"][k]) / 4.0), 2, 10)
	if lv.has("chefe"):
		r["moedas"] = mini(300, int(r["moedas"]) + 60)
	return r



static func cleared(prog: Dictionary, fase: int, win: bool) -> int:
	var stars: Dictionary = prog.get("stars", {})
	var n: = 0
	for k: Variant in stars:
		if int(stars[k]) > 0:
			n += 1
	if win and int(stars.get(str(fase), 0)) <= 0:
		n += 1
	return n


static func chest_count() -> int:
	return int(fase_count() / BAU_EVERY)



static func chest_prize(k: int, lucky: = false) -> Dictionary:
	return {"tickets": 2 + k + (2 if lucky else 0), "moedas": 50 * k}



static func chests_opening(prog: Dictionary, fase: int, win: bool) -> Array:
	if not win:
		return []
	var opened: = int(prog.get("meta", {}).get("baus", 0))
	var now: = mini(chest_count(), int(cleared(prog, fase, win) / BAU_EVERY))
	return [opened + 1, now] if now > opened else []




static func robot_move(b: Board, meta: Dictionary) -> Array:
	var best: = []
	var best_v: = -1.0

	var pests: = []
	var want_ice: = int(meta.get("gelo", 0)) > int(b.got.get("gelo", 0))
	var want_lock: = int(meta.get("cadeado", 0)) > int(b.got.get("cadeado", 0))
	for i in N * N:
		if b.o[i] != O_NONE and (int(meta.get(PEST[b.o[i]], 0)) > int(b.got.get(PEST[b.o[i]], 0)) or b.boss != ""):
			pests.append(i)
		elif (want_ice and b.ice[i] > 0) or (want_lock and b.lock[i] != 0):
			pests.append(i)
	var near: = []
	for i in N * N:
		var dmin: = 99
		for p: int in pests:
			dmin = mini(dmin, absi(p % N - i % N) + absi(int(p / N) - int(i / N)))
		near.append(2.5 if dmin == 0 else (2.0 / dmin if dmin < 99 else 0.0))
	for mv: Array in moves_list(b):
		var t: Board = b.copy()
		t.record = false
		t.got = {}
		play(t, mv[0], mv[1], 1)
		var v: = 0.0
		for k: String in t.got:
			var need: int = maxi(0, int(meta.get(k, 0)) - int(b.got.get(k, 0)))
			v += mini(need, int(t.got[k])) * 10.0 + int(t.got[k])
		if not pests.is_empty():
			for i in N * N:
				if t.c[i] < 0 and t.s[i] == S_NONE and t.o[i] == O_NONE:
					v += near[i]
		v += t.spawned * 8.0 + int(mv[1] / N) * 0.05
		if v > best_v:
			best_v = v
			best = mv
	return best



static func robot_game(fase: int, sd: int) -> Dictionary:
	var lv: = level(fase)
	var b: = make_board(fase, sd)
	b.record = false
	var left: int = lv["j"] if not timed(lv) else int(lv["tempo"] / SEC_PER_MOVE)
	while left > 0 and not goals_met(b.got, lv["meta"]):
		var mv: = robot_move(b, lv["meta"])
		if mv.is_empty():
			break
		play(b, mv[0], mv[1])
		left -= 1
	if timed(lv):
		left = int(left * SEC_PER_MOVE)
	return {"win": goals_met(b.got, lv["meta"]), "left": left}



const CELL: = 66.0
const BO: = Vector2(376, 58)
const R: = 25.0
const COLS: = [Color(0.93, 0.22, 0.17), Color(1.0, 0.6, 0.12), Color(0.5, 0.8, 0.27), Color(1.0, 0.84, 0.2), Color(0.58, 0.3, 0.78), Color(0.93, 0.44, 0.1)]
const PEST_COL: = [Color.WHITE, Color(0.2, 0.2, 0.3), Color(0.5, 0.82, 0.25), Color(0.75, 0.52, 0.28)]
const INK: = Color(0.2, 0.1, 0.07)

const SHOWCASE: = [4, 20, 22, 25, 40, 42, 60, 13, 37, 9]
const ICE_COL: = Color(0.72, 0.92, 1.0)
const GOLD_COL: = Color(1.0, 0.82, 0.2)

var fase: = 1
var lv: = {}
var wi: = 0
var bd: Board
var left: = 0
var time_left: = 0.0
var bonus_time: = 0.0
var boost: = -1
var phase: = "intro"
var result: = ""
var busy: = false
var spd: = 1.0
var play_time: = 0.0
var dc: Array = []
var ds: Array = []
var dob: Array = []
var dhp: Array = []
var dice: Array = []
var dgold: Array = []
var dlock: Array = []
var off: Array = []
var fall_k: = 1.0
var pop: = {}
var pop_k: = 0.0
var shake: = {}
var grow: = {}
var grow_k: = 1.0
var swap_a: = -1
var swap_b: = -1
var swap_k: = 0.0
var fxs: Array = []
var sel: = -1
var press_cell: = -1
var press_pos: = Vector2.ZERO
var idle: = 0.0
var hint: Array = []
var tt: = 0.0
var word: = ""
var word_t: = 0.0
var hurt_t: = 0.0
var chest_t: = -1.0
var _fc: = 0
var scene: Control
var hud: Control
var boardc: Control
var night: = false
var bonus_moves: = 0
var item_pick: = {}
var card: PanelContainer
var boost_btns: Array = []
var font: Font
var sb_panel: StyleBoxFlat
var sb_frame: StyleBoxFlat
var sb_g1: StyleBoxFlat
var sb_g2: StyleBoxFlat
var sb_crate: StyleBoxFlat
var sb_row: StyleBoxFlat
var sb_shadow: StyleBoxFlat
var sb_crate2: StyleBoxFlat
var sb_ice: StyleBoxFlat
var sb_ice2: StyleBoxFlat


func build() -> void :
	font = L.font(800)
	fase = clampi(cur_level(), 1, fase_count())
	night = equipped("skin") == "skin_noite"
	if ctx.has("fase"):
		fase = clampi(int(ctx["fase"]), 1, fase_count())
	elif ctx.get("preview", false):
		fase = SHOWCASE[absi(int(ctx.get("seed", 7))) % SHOWCASE.size()]
	lv = level(fase)
	wi = 0
	for k in WORLDS.size():
		if fase >= int(WORLDS[k]["from"]) and fase <= int(WORLDS[k]["to"]):
			wi = k
	left = int(lv["j"])
	time_left = float(lv.get("tempo", 0))
	bd = make_board(fase, int(ctx.get("seed", 7)))
	off.resize(N * N)
	off.fill(0.0)
	set_title("Feira do Combo · Fase %d" % fase)
	sb_panel = Ui.sbox(Ui.PAPER, INK, 22, 4)
	var frame_col: Color = [Color(0.64, 0.41, 0.22), Color(0.3, 0.52, 0.7), Color(0.9, 0.7, 0.24)][wi]
	sb_frame = Ui.sbox(frame_col, INK, 24, 5)
	var g1: Color = [Color(0.82, 0.92, 0.6), Color(0.96, 0.89, 0.68), Color(0.9, 0.83, 0.95)][wi]
	var g2: Color = [Color(0.73, 0.86, 0.5), Color(0.9, 0.81, 0.58), Color(0.82, 0.73, 0.9)][wi]
	if night:
		g1 = Color(0.42, 0.5, 0.72)
		g2 = Color(0.34, 0.42, 0.64)
	sb_g1 = _flat(g1, 9)
	sb_g2 = _flat(g2, 9)
	sb_shadow = _flat(Color(0, 0, 0, 0.22), 24)
	sb_row = _flat(Color(0.93, 0.86, 0.68), 14)
	sb_crate = Ui.sbox(Color(0.8, 0.56, 0.3), INK, 8, 3)
	sb_crate2 = Ui.sbox(Color(0.66, 0.45, 0.24), INK, 8, 3)
	sb_ice = Ui.sbox(Color(ICE_COL, 0.8), Color(0.35, 0.62, 0.85), 10, 2)
	sb_ice2 = Ui.sbox(Color(0.55, 0.8, 0.98, 0.92), Color(0.2, 0.45, 0.75), 10, 4)

	scene = Control.new()
	scene.name = "combo_scene"
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.draw.connect(_paint_scene)
	scene.resized.connect(scene.queue_redraw)
	add_child(scene)
	move_child(scene, bg.get_index() + 1)

	hud = add_layer(_paint_hud, false)
	boardc = Control.new()
	boardc.position = BO
	boardc.size = Vector2(CELL * N, CELL * N)
	boardc.clip_contents = true
	boardc.mouse_filter = Control.MOUSE_FILTER_STOP
	boardc.draw.connect(_paint_board)
	boardc.gui_input.connect(_input_board)
	body.add_child(boardc)
	_sync(bd.snap())
	_intro_card()
	set_process(true)


static func _flat(col: Color, radius: int) -> StyleBoxFlat:
	var s: = StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	return s


func _sync(sn: Array) -> void :
	dc = sn[0].duplicate()
	ds = sn[1].duplicate()
	dob = sn[2].duplicate()
	dhp = sn[3].duplicate()
	dice = sn[4].duplicate()
	dgold = sn[5].duplicate()
	dlock = sn[6].duplicate()
	if hud:
		hud.queue_redraw()


func is_timed() -> bool:
	return timed(lv)


func _process(d: float) -> void :
	tt += d
	if phase == "play":
		play_time += d
		if is_timed() and not busy and not done:
			var before: = ceili(time_left)
			time_left = maxf(0.0, time_left - d)
			if ceili(time_left) != before:
				hud.queue_redraw()
			if time_left <= 0.0:
				_end_card(goals_met(bd.got, lv["meta"]))
	if phase == "play" and not busy:
		idle += d
		if idle > 5.0 and hint.is_empty():
			hint = robot_move(bd, lv["meta"])

	var n: = 0
	for f: Dictionary in fxs:
		f["t"] += d * spd
		if f["t"] < f["life"]:
			fxs[n] = f
			n += 1
	fxs.resize(n)
	if word_t > 0.0:
		word_t -= d
	if hurt_t > 0.0:
		hurt_t -= d
		hud.queue_redraw()
	if chest_t >= 0.0:
		chest_t += d

	_fc += 1
	var moving: = busy or n > 0 or sel >= 0 or word_t > 0.0 or not hint.is_empty() or chest_t >= 0.0
	if boardc and (moving or _fc % 3 == 0):
		boardc.queue_redraw()



func _meta_text() -> String:
	var parts: = []
	for k: String in lv["meta"]:
		var verb: = "colha"
		match k:
			"corvo":
				verb = "espante"
			"lagarta":
				verb = "tire"
			"caixote", "gelo":
				verb = "quebre"
			"cadeado":
				verb = "abra"
			"chefe":
				parts.append("derrote o %s (%d de vida)" % [BOSSES[lv["chefe"]]["name"], lv["meta"][k]])
				continue
		parts.append("%s %d %s" % [verb, lv["meta"][k], NAMES[k]])
	var s: = ", ".join(parts.slice(0, parts.size() - 1))
	s = (s + " e " + parts[-1]) if parts.size() > 1 else parts[0]
	return s.substr(0, 1).to_upper() + s.substr(1) + "."



func _tip_text() -> String:
	if lv.has("chefe"):
		var bo: Dictionary = BOSSES[lv["chefe"]]
		return "Chefe! A cada %d jogadas o %s %s. Combinações tiram vida; especiais tiram mais." % [bo["every"], bo["name"], bo["act"]]
	if is_timed():
		return "Fase de relógio: o tempo só corre enquanto você pensa!"
	if lv.has("cadeado"):
		return "Cadeado: a colheita presa não troca nem cai. Combine com ela para abrir."
	if lv.has("ouro"):
		return "Colheita de ouro: brilha e cai de vez em quando. Combine para guardar."
	if lv.has("gelo"):
		return "Gelo: combine em cima das casas geladas para quebrar."
	return ""


func _stock(res: String) -> int:
	if st == null:
		return 0
	return int(st.res.get(res, 0))


func _can_boost(k: int) -> bool:
	return _stock(BOOSTS[k]["res"]) >= int(BOOSTS[k]["n"])


func _new_card(h: float) -> PanelContainer:
	if card:
		card.queue_free()
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", sb_panel)
	h = minf(h, CELL * N + 40)
	card.position = BO + Vector2(CELL * N * 0.5 - 250, CELL * N * 0.5 - h * 0.5)
	card.custom_minimum_size = Vector2(500, h)
	card.size = Vector2(500, h)
	body.add_child(card)
	return card


func _intro_card() -> void :
	var tip: = _tip_text()
	var c: = _new_card(430 + (60 if _has_boost_items() else 0) + (44 if tip != "" else 0))
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(v)
	var t: = Ui.label(("Fase %d" % fase) + ("  ·  Chefe!" if lv.has("chefe") else ""), 38, Ui.WOOD.darkened(0.35), 800)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var m: = Ui.label(_meta_text(), 21, INK, 800)
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.custom_minimum_size = Vector2(460, 0)
	v.add_child(m)
	var j: = Ui.label(("%d segundos no relógio" % int(lv["tempo"])) if is_timed() else ("%d jogadas" % lv["j"]), 21, Ui.GREEN.darkened(0.3), 800)
	j.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(j)
	if tip != "":
		var tl: = Ui.label(tip, 16, Ui.BLUE.darkened(0.35), 700)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.custom_minimum_size = Vector2(460, 0)
		v.add_child(tl)
	var r: = Ui.label("Reforço (opcional): começa com um especial", 16, INK, 700)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(r)
	var h: = HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	boost_btns.clear()
	for k in BOOSTS.size():
		var bo: Dictionary = BOOSTS[k]
		var col: = VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		h.add_child(col)
		var icon: = Control.new()
		icon.custom_minimum_size = Vector2(140, 50)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sp: int = bo["s"]
		icon.draw.connect( func() -> void : _piece(icon, Vector2(70, 26), 3 if sp != S_TRATOR else -1, sp, 0, 0, 0.86))
		col.add_child(icon)
		var btn: = Ui.button("%s\n%d %s" % [bo["name"], bo["n"], NAMES[bo["res"]]], Ui.BLUE, 16)
		btn.name = "btn_boost_" + String(bo["id"])
		btn.custom_minimum_size = Vector2(140, 60)
		btn.disabled = not _can_boost(k)
		btn.pressed.connect(_pick_boost.bind(k))
		col.add_child(btn)
		var have: = Ui.label("no estoque: %d" % _stock(bo["res"]), 14, INK.lightened(0.25), 700)
		have.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(have)
		boost_btns.append(btn)

	var owned: = []
	for it: Dictionary in SHOP:
		if it["kind"] == "boost" and item_count(it["id"]) > 0:
			owned.append(it)
	if not owned.is_empty():
		var hi: = HBoxContainer.new()
		hi.alignment = BoxContainer.ALIGNMENT_CENTER
		hi.add_theme_constant_override("separation", 8)
		v.add_child(hi)
		for it: Dictionary in owned:
			var ib: = Ui.button("%s (%d)" % [it["name"], item_count(it["id"])], Ui.WOOD, 16)
			ib.name = "btn_item_" + String(it["id"])
			ib.custom_minimum_size = Vector2(150 if owned.size() > 2 else 200, 50)
			var iid: String = it["id"]
			ib.pressed.connect( func() -> void :
				item_pick[iid] = not item_pick.get(iid, false)
				var col: = Ui.GOLD.darkened(0.1) if item_pick[iid] else Ui.WOOD
				ib.add_theme_stylebox_override("normal", sbox_cached(col, col.darkened(0.45), 14))
				ib.add_theme_stylebox_override("hover", sbox_cached(col.lightened(0.08), col.darkened(0.45), 14)))
			hi.add_child(ib)
	var info: = Ui.label("O reforço é pago com colheitas do estoque. Nesta versão a feira não cobra: é cortesia!", 14, INK.lightened(0.3), 700)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.custom_minimum_size = Vector2(460, 0)
	v.add_child(info)
	var go: = Ui.button("Jogar!", Ui.GREEN, 26)
	go.name = "btn_combo_play"
	go.custom_minimum_size = Vector2(220, 56)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(_start)
	v.add_child(go)


func _has_boost_items() -> bool:
	for it: Dictionary in SHOP:
		if it["kind"] == "boost" and item_count(it["id"]) > 0:
			return true
	return false


func _pick_boost(k: int) -> void :
	boost = -1 if boost == k else k
	for i in boost_btns.size():
		var btn: Button = boost_btns[i]
		var col: = Ui.GOLD.darkened(0.1) if i == boost else Ui.BLUE
		btn.add_theme_stylebox_override("normal", sbox_cached(col, col.darkened(0.45), 14))
		btn.add_theme_stylebox_override("hover", sbox_cached(col.lightened(0.08), col.darkened(0.45), 14))


func _start() -> void :
	if phase != "intro":
		return
	if card:
		card.queue_free()
		card = null
	phase = "play"
	idle = 0.0
	if item_pick.get("mais5", false) and use_item("mais5"):
		if is_timed():
			bonus_time = 15.0
			time_left += 15.0
			_say("+15 segundos!")
		else:
			bonus_moves = 5
			left += 5
			_say("+5 jogadas!")
	var made: = {}
	if item_pick.get("galinha_bomba", false) and use_item("galinha_bomba"):
		var gb: = place_boost(bd, S_GALINHA)
		if gb >= 0:
			made[gb] = true
			_burst(gb, Color.WHITE)
			_say("Galinha-bomba!")
	if item_pick.get("chuva", false) and use_item("chuva"):
		for i: int in place_rain(bd, 3):
			made[i] = true
		fxs.append({"k": "chuva", "p": Vector2.ZERO, "t": 0.0, "life": 1.4})
		_say("Chuvarada!")
	if boost >= 0:
		var at: = place_boost(bd, BOOSTS[boost]["s"])
		if at >= 0:
			made[at] = true
			_burst(at, Ui.GOLD)
			_say("Reforço: " + String(BOOSTS[boost]["name"]) + "!")
	_sync(bd.snap())
	if not made.is_empty():
		grow = made
		await _tween("grow_k", 0.1, 1.0, 0.35, Tween.TRANS_BACK)
		grow.clear()


func _end_card(win: bool) -> void :

	if phase == "end":
		return
	phase = "end"
	result = "win" if win else "lose"
	hud.queue_redraw()
	if win and lv.has("chefe"):
		_say("%s derrotado!" % BOSSES[lv["chefe"]]["name"])
	else:
		_say("Fase concluída!" if win else ("Acabou o tempo!" if is_timed() else "Acabaram as jogadas!"))
	if win:
		for i in 14:
			_burst(rng.randi() % (N * N), COLS[i % 6])
	await wait(1.0)
	if not chests_opening(progress(), fase, win).is_empty():
		chest_t = 0.0
		_say("Baú da Feira!")
		await wait(1.8)
	_take()


func stars_now() -> int:
	if is_timed():
		return stars_for(int(maxf(0.0, time_left - bonus_time)), budget(lv))
	return stars_for(maxi(0, left - bonus_moves), lv["j"])


func _left_for_stars() -> int:
	return int(maxf(0.0, time_left - bonus_time)) if is_timed() else maxi(0, left - bonus_moves)


func _take() -> void :
	var win: = result == "win"
	var rw: = rewards_for(fase, win, _left_for_stars())
	var extra: = {"stars": stars_now() if win else 0}
	var tk: = 1 if win and has_item("bilhete") else 0
	var op: = chests_opening(progress(), fase, win)
	if not op.is_empty():
		for k in range(int(op[0]), int(op[1]) + 1):
			var pz: = chest_prize(k, has_item("bilhete"))
			tk += int(pz["tickets"])
			rw["moedas"] = int(rw.get("moedas", 0)) + int(pz["moedas"])
		extra["progress_meta"] = {"baus": int(op[1])}
	if tk > 0:
		extra["tickets"] = tk
	finish(win, rw, score_for(bd.got, int(time_left) if is_timed() else left, win), extra)



func _center(i: int) -> Vector2:
	return Vector2(i % N + 0.5, int(i / N) + 0.5) * CELL


func _cell_at(p: Vector2) -> int:
	var x: = int(floor(p.x / CELL))
	var y: = int(floor(p.y / CELL))
	if x < 0 or y < 0 or x >= N or y >= N:
		return -1
	return y * N + x


func _input_board(ev: InputEvent) -> void :
	if done or phase != "play" or busy:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		var i: = _cell_at(ev.position)
		if ev.pressed:
			if i < 0 or dob[i] != O_NONE or dlock[i] != 0:
				sel = -1
				return
			if sel >= 0 and sel != i and adjacent(sel, i):
				var a: = sel
				sel = -1
				_try(a, i)
				return
			press_cell = i
			press_pos = ev.position
		elif press_cell >= 0:
			sel = -1 if sel == press_cell else press_cell
			press_cell = -1
	elif ev is InputEventMouseMotion and press_cell >= 0:
		var dv: Vector2 = ev.position - press_pos
		if dv.length() > CELL * 0.35:
			var a: = press_cell
			press_cell = -1
			sel = -1
			var x: = a % N
			var y: = int(a / N)
			if abs(dv.x) > abs(dv.y):
				x += 1 if dv.x > 0 else -1
			else:
				y += 1 if dv.y > 0 else -1
			if x >= 0 and y >= 0 and x < N and y < N:
				_try(a, y * N + x)


func _tween(prop: String, from: float, to: float, dur: float, trans: = Tween.TRANS_QUAD, ease: = Tween.EASE_OUT) -> void :
	set(prop, from)
	var tw: = create_tween()
	tw.tween_property(self, prop, to, dur / spd).set_trans(trans).set_ease(ease)
	await tw.finished



func _try(a: int, d: int) -> bool:
	if busy or phase != "play" or done:
		return false
	busy = true
	sel = -1
	hint = []
	idle = 0.0
	swap_a = a
	swap_b = d
	await _tween("swap_k", 0.0, 1.0, 0.17, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	if not swap_ok(bd, a, d):
		await _tween("swap_k", 1.0, 0.0, 0.2, Tween.TRANS_BACK, Tween.EASE_OUT)
		swap_a = -1
		swap_b = -1
		busy = false
		return false
	var t: int = dc[a];dc[a] = dc[d];dc[d] = t
	t = ds[a];ds[a] = ds[d];ds[d] = t
	var g: bool = dgold[a];dgold[a] = dgold[d];dgold[d] = g
	swap_a = -1
	swap_b = -1
	swap_k = 0.0
	play(bd, a, d)
	if not is_timed():
		left -= 1
	hud.queue_redraw()
	await _run_steps()
	busy = false
	if phase != "play":
		return true
	var r: = turn_result(bd.got, lv["meta"], (1 if time_left > 0.0 else 0) if is_timed() else left)
	if r != "":
		await wait(0.25)
		_end_card(r == "win")
	return true


func _run_steps() -> void :
	var clears: = 0
	for stp: Dictionary in bd.steps:
		match stp["t"]:
			"clear":
				clears += 1
				pop.clear()
				shake.clear()
				for i: int in stp["cells"]:
					pop[i] = true
					_burst(i, COLS[dc[i]] if dc[i] >= 0 else Ui.GOLD)
					if dgold[i]:
						_burst(i, GOLD_COL)
				for i: int in stp["gone"]:
					pop[i] = true
					_burst(i, PEST_COL[dob[i]])
				for i: int in stp.get("thaw", []):
					fxs.append({"k": "ice", "p": _center(i), "t": 0.0, "life": 0.5, "a": rng.randf() * TAU})
				for i: int in stp.get("freed", []):
					shake[i] = true
					fxs.append({"k": "unlock", "p": _center(i), "t": 0.0, "life": 0.6})
				for i: int in stp["hits"]:
					shake[i] = true
				for f: Array in stp["fx"]:
					_fx_from(f)
				if bd.boss != "":
					hurt_t = 0.35
				await _tween("pop_k", 0.0, 1.0, 0.24, Tween.TRANS_QUAD, Tween.EASE_IN)
				pop.clear()
				shake.clear()
				_sync(stp["snap"])
				if not stp["made"].is_empty():
					grow.clear()
					for i: int in stp["made"]:
						grow[i] = true
					await _tween("grow_k", 0.2, 1.0, 0.2, Tween.TRANS_BACK)
					grow.clear()
			"fall":
				_sync(stp["snap"])
				var mx: = 0.0
				for i: int in stp["moves"]:
					off[i] = float(stp["moves"][i])
					mx = maxf(mx, off[i])
				await _tween("fall_k", 0.0, 1.0, 0.16 + 0.04 * mx, Tween.TRANS_BOUNCE, Tween.EASE_OUT)
				off.fill(0.0)
			"eat":
				shake = {stp["from"]: true}
				_burst(stp["to"], PEST_COL[O_LAGARTA])
				_sync(stp["snap"])
				grow = {stp["to"]: true}
				_say("Nhac! A lagarta comeu")
				await _tween("grow_k", 0.2, 1.0, 0.3, Tween.TRANS_BACK)
				grow.clear()
				shake.clear()
			"boss":
				await _boss_step(stp)
			"shuffle":
				_sync(stp["snap"])
				_say("Embaralhando!")
				for i in N * N:
					grow[i] = true
				await _tween("grow_k", 0.1, 1.0, 0.4, Tween.TRANS_BACK)
				grow.clear()
	if clears >= 5:
		_say("Colheita lendária!")
	elif clears >= 3:
		_say("Que fartura!")



func _boss_step(stp: Dictionary) -> void :
	var kind: String = stp["kind"]
	var cells: Array = stp["cells"]
	var y: = 0.0
	for i: int in cells:
		y += _center(i).y
	y /= maxf(1.0, cells.size())
	fxs.append({"k": "boss", "boss": kind, "p": Vector2(0, y), "t": 0.0, "life": 0.9})
	_say({"corvo_rei": "Corvo-Rei: crá-crá!", "porco": "Porco Glutão: nhoc nhoc!", "raposa": "A Raposa passou!"}[kind])
	await wait(0.45 / spd)
	if kind == "porco":
		pop.clear()
		for i: int in cells:
			pop[i] = true
		await _tween("pop_k", 0.0, 1.0, 0.24, Tween.TRANS_QUAD, Tween.EASE_IN)
		pop.clear()
	for i: int in cells:
		_burst(i, BOSSES[kind]["col"])
	_sync(stp["snap"])
	grow.clear()
	for i: int in cells:
		grow[i] = true
	await _tween("grow_k", 0.2, 1.0, 0.3, Tween.TRANS_BACK)
	grow.clear()


func _say(s: String) -> void :
	word = s
	word_t = 1.1


func _burst(i: int, col: Color) -> void :
	fxs.append({"k": "burst", "p": _center(i), "col": col, "t": 0.0, "life": 0.5, "a": rng.randf() * TAU})


func _fx_from(f: Array) -> void :
	var i: int = f[1]
	match f[0]:
		"row", "col":
			fxs.append({"k": f[0], "p": _center(i), "t": 0.0, "life": 0.45})
		"bomb":
			fxs.append({"k": "bomb", "p": _center(i), "r": float(f[2]), "t": 0.0, "life": 0.45})
		"galinha":
			fxs.append({"k": "bomb", "p": _center(i), "r": float(f[2]), "t": 0.0, "life": 0.5})
			fxs.append({"k": "penas", "p": _center(i), "t": 0.0, "life": 0.8, "a": rng.randf() * TAU})
		"trator":
			fxs.append({"k": "trator", "p": _center(i), "t": 0.0, "life": 0.7})
		"all":
			fxs.append({"k": "bomb", "p": _center(i), "r": 6.0, "t": 0.0, "life": 0.6})
			fxs.append({"k": "trator", "p": _center(i), "t": 0.0, "life": 0.7})



func autoplay() -> void :
	await wait(0.8 if ctx.get("preview", false) else 1.0)
	if phase == "intro":
		for k in BOOSTS.size():
			if _can_boost(k):
				_pick_boost(k)
				break
		await wait(0.7)
		await _start()
	await wait(0.5)
	while not done and phase == "play" and play_time < 55.0:
		if play_time > 38.0:
			spd = 2.2
		var mv: = robot_move(bd, lv["meta"])
		if mv.is_empty():
			break
		sel = mv[0]
		await wait(0.32 / spd)
		await _try(mv[0], mv[1])
		await wait(0.3 / spd)
	if phase == "play" and not done:
		_end_card(goals_met(bd.got, lv["meta"]))
	await wait(1.8)
	while not done and chest_t >= 0.0 and chest_t < 2.0:
		await wait(0.2)
	if not done:
		_take()



func _txt(ci: CanvasItem, p: Vector2, s: String, fs: int, col: Color, al: = 0, w: = -1.0, outline: = 0) -> void :

	var ha: HorizontalAlignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][al]
	var pos: Vector2 = p - Vector2([0.0, w * 0.5, w][al], 0)
	if outline > 0:
		ci.draw_string_outline(font, pos, s, ha, w, fs, outline, INK)
	ci.draw_string(font, pos, s, ha, w, fs, col)


func _ell(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, rot: = 0.0) -> void :
	var pts: = PackedVector2Array()
	for k in 24:
		var a: = TAU * k / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	ci.draw_colored_polygon(pts, col)



func _paint_scene() -> void :
	var k: = body.scale.x if body.scale.x > 0.0 else 1.0
	var o: = body.position
	var x0: = - o.x / k - 4.0
	var x1: = (scene.size.x - o.x) / k + 4.0
	var y0: = - o.y / k - 4.0
	var y1: = (scene.size.y - o.y) / k + 4.0
	scene.draw_set_transform(o, 0.0, Vector2(k, k))
	match wi:
		0:
			_scene_vila(x0, x1, y0, y1)
		1:
			_scene_porto(x0, x1, y0, y1)
		_:
			_scene_imperial(x0, x1, y0, y1)
	if night:
		scene.draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), Color(0.05, 0.06, 0.2, 0.5))
		var lx: = x0 + 40.0
		var prev: = Vector2(x0, 626)
		while lx < x1:
			var lp: = Vector2(lx, 628 + sin(lx * 0.05) * 6.0)
			scene.draw_line(prev, lp, INK, 2.0, true)
			scene.draw_circle(lp + Vector2(0, 8), 16.0, Color(1, 0.8, 0.3, 0.25))
			scene.draw_circle(lp + Vector2(0, 8), 8.0, [Color(1, 0.85, 0.4), Color(1, 0.5, 0.4), Color(0.6, 0.9, 1)][int(lx / 90.0) % 3])
			prev = lp
			lx += 90.0
		for s in 40:
			var sp: = Vector2(x0 + fmod(s * 173.3, x1 - x0), y0 + fmod(s * 97.1, 60.0) + 2.0)
			scene.draw_circle(sp, 1.5 + (s % 3) * 0.6, Color(1, 1, 0.85, 0.8))
	_bunting(x0, x1, wi)

	var bw: = CELL * N
	scene.draw_style_box(sb_shadow, Rect2(BO - Vector2(16, 8), Vector2(bw + 32, bw + 32)))
	scene.draw_style_box(sb_frame, Rect2(BO - Vector2(16, 16), Vector2(bw + 32, bw + 32)))
	if wi == 0:
		for j in 4:
			var y: = BO.y - 9 + j * (bw + 18) / 3.0
			scene.draw_line(Vector2(BO.x - 12, y), Vector2(BO.x + bw + 12, y), Color(0.5, 0.3, 0.15, 0.5), 2.0)
	elif wi == 1:

		var rr: = Rect2(BO - Vector2(9, 9), Vector2(bw + 18, bw + 18))
		scene.draw_rect(rr, Color(0.92, 0.82, 0.58), false, 5.0)
		var u: = 0.0
		while u < 4.0:
			var p: = _rect_pt(rr, u)
			scene.draw_line(p - Vector2(3, 3), p + Vector2(3, 3), Color(0.6, 0.45, 0.25), 2.0)
			u += 0.04
	else:
		scene.draw_rect(Rect2(BO - Vector2(10, 10), Vector2(bw + 20, bw + 20)), Color(1, 0.92, 0.55), false, 3.0)
	for corner: Vector2 in [Vector2(-8, -8), Vector2(bw + 8, -8), Vector2(-8, bw + 8), Vector2(bw + 8, bw + 8)]:
		if wi == 2:
			_gem(scene, BO + corner, 8.0, [Color(0.9, 0.2, 0.35), Color(0.3, 0.6, 0.95)][int(corner.x > 0) ^ int(corner.y > 0)])
		elif wi == 1:
			scene.draw_circle(BO + corner, 7.0, Color(0.9, 0.3, 0.25))
			scene.draw_circle(BO + corner, 7.0, INK, false, 2.0, true)
			scene.draw_circle(BO + corner, 3.0, Color.WHITE)
		else:
			scene.draw_circle(BO + corner, 4.0, Color(0.85, 0.8, 0.7))
			scene.draw_circle(BO + corner, 4.0, INK, false, 1.5, true)
	scene.draw_rect(Rect2(BO, Vector2(bw, bw)), [Color(0.5, 0.66, 0.33), Color(0.78, 0.66, 0.44), Color(0.6, 0.48, 0.7)][wi] if not night else Color(0.25, 0.3, 0.5))

	for i in N * N:
		var r: = Rect2(BO + Vector2(i % N, int(i / N)) * CELL + Vector2(2, 2), Vector2(CELL - 4, CELL - 4))
		scene.draw_style_box(sb_g1 if (i % N + int(i / N)) % 2 == 0 else sb_g2, r)
	scene.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _rect_pt(r: Rect2, u: float) -> Vector2:
	var side: = int(u)
	var f: = u - side
	match side:
		0:
			return r.position + Vector2(r.size.x * f, 0)
		1:
			return r.position + Vector2(r.size.x, r.size.y * f)
		2:
			return r.end - Vector2(r.size.x * f, 0)
		_:
			return r.position + Vector2(0, r.size.y * (1.0 - f))


func _scene_vila(x0: float, x1: float, y0: float, y1: float) -> void :
	scene.draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), Color(0.46, 0.71, 0.32))
	var k0: = int(floor((x0 - y1 * 0.4) / 70.0)) - 1
	var k1: = int(ceil(x1 / 70.0)) + 1
	for k in range(k0, k1):
		var x: = k * 70.0
		scene.draw_colored_polygon(PackedVector2Array([Vector2(x, y1), Vector2(x + 35, y1), Vector2(x + 35 + (y1 - y0) * 0.4, y0), Vector2(x + (y1 - y0) * 0.4, y0)]), Color(0.5, 0.75, 0.35))

	for tx: float in [-150.0, -330.0, 1430.0, 1610.0]:
		if tx + 90 > x0 and tx - 90 < x1:
			_tent(Vector2(tx, 380), [Color(0.9, 0.25, 0.2), Color(0.25, 0.5, 0.9), Color(0.95, 0.7, 0.15), Color(0.5, 0.75, 0.3)][int(absf(tx)) % 4])
	for hx: float in [-60.0, 1340.0, -240.0, 1520.0]:
		if hx + 50 > x0 and hx - 50 < x1:
			_hay(Vector2(hx, 590))


func _scene_porto(x0: float, x1: float, y0: float, y1: float) -> void :
	scene.draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), Color(0.2, 0.55, 0.78))

	var y: = y0 + 20.0
	var row: = 0
	while y < y1:
		var x: = x0 - 40.0 + (row % 2) * 30.0
		while x < x1:
			scene.draw_arc(Vector2(x, y), 14.0, PI * 1.1, PI * 1.9, 6, Color(0.55, 0.82, 0.95, 0.7), 3.0, true)
			x += 60.0
		y += 34.0
		row += 1

	var pier: = Rect2(maxf(x0, -40.0), 24, minf(x1, 1320.0) - maxf(x0, -40.0), 610)
	scene.draw_rect(pier, Color(0.62, 0.44, 0.27))
	var px: = pier.position.x
	var plank: = 0
	while px < pier.end.x:
		scene.draw_rect(Rect2(px, pier.position.y, 44, pier.size.y), Color(0.7, 0.5, 0.3) if plank % 2 == 0 else Color(0.64, 0.45, 0.27))
		scene.draw_line(Vector2(px, pier.position.y), Vector2(px, pier.end.y), Color(0.42, 0.28, 0.16), 2.0)
		scene.draw_circle(Vector2(px + 22, pier.position.y + 12), 2.5, Color(0.35, 0.3, 0.3))
		scene.draw_circle(Vector2(px + 22, pier.end.y - 12), 2.5, Color(0.35, 0.3, 0.3))
		px += 44.0
		plank += 1
	scene.draw_rect(pier, INK, false, 3.0)
	for postx: float in [pier.position.x + 8.0, pier.end.x - 8.0]:
		for py: float in [60.0, 330.0, 600.0]:
			scene.draw_circle(Vector2(postx, py), 12.0, Color(0.45, 0.3, 0.18))
			scene.draw_circle(Vector2(postx, py), 12.0, INK, false, 2.5, true)

	for bx: float in [-150.0, 1440.0]:
		if bx + 100 > x0 and bx - 100 < x1:
			_boat(Vector2(bx, 300), bx < 0)
	for bx: float in [-260.0, 1560.0, -90.0, 1380.0]:
		if bx + 20 > x0 and bx - 20 < x1:
			var bp: = Vector2(bx, 520 + int(absf(bx)) % 60)
			scene.draw_circle(bp, 16.0, INK)
			scene.draw_circle(bp, 13.0, Color(0.95, 0.3, 0.25))
			scene.draw_rect(Rect2(bp.x - 13, bp.y - 4, 26, 8), Color.WHITE)

	for gx: float in [x0 + 60.0, 1100.0, x1 - 80.0, 250.0]:
		var gp: = Vector2(gx, 610 + fmod(gx, 17.0))
		scene.draw_arc(gp + Vector2(-8, 0), 8.0, PI * 1.15, PI * 1.85, 6, Color.WHITE, 3.0, true)
		scene.draw_arc(gp + Vector2(8, 0), 8.0, PI * 1.15, PI * 1.85, 6, Color.WHITE, 3.0, true)


func _scene_imperial(x0: float, x1: float, y0: float, y1: float) -> void :
	scene.draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), Color(0.42, 0.2, 0.42))

	var s: = 48.0
	var y: = y0
	var row: = 0
	while y < y1 + s:
		var x: = x0 - s + (row % 2) * s * 0.5
		while x < x1 + s:
			var c: = Vector2(x, y)
			scene.draw_colored_polygon(PackedVector2Array([c + Vector2(0, - s * 0.5), c + Vector2(s * 0.5, 0), c + Vector2(0, s * 0.5), c + Vector2( - s * 0.5, 0)]), Color(0.5, 0.26, 0.5))
			x += s
		y += s * 0.5
		row += 1

	scene.draw_rect(Rect2(340, y0, 600, y1 - y0), Color(0.75, 0.14, 0.2))
	scene.draw_rect(Rect2(352, y0, 576, y1 - y0), Color(0.85, 0.2, 0.25))
	for ex: float in [346.0, 934.0]:
		scene.draw_line(Vector2(ex, y0), Vector2(ex, y1), Color(1, 0.82, 0.3), 4.0)

	for cx: float in [-90.0, -260.0, 1370.0, 1540.0]:
		if cx + 50 > x0 and cx - 50 < x1:
			_column(Vector2(cx, 0), y1)
	for cx: float in [180.0, 1100.0]:
		_crown(scene, Vector2(cx, 632), 0.6)


func _bunting(x0: float, x1: float, w: int) -> void :
	var seg: = 320.0
	var sx: = floorf(x0 / seg) * seg
	var cols: Array = COLS
	if w == 1:
		cols = [Color(0.2, 0.4, 0.85), Color.WHITE, Color(0.9, 0.25, 0.2), Color(1.0, 0.8, 0.2)]
	elif w == 2:
		cols = [Color(0.98, 0.78, 0.2), Color(0.6, 0.25, 0.7), Color(0.9, 0.2, 0.35), Color(1, 0.95, 0.8)]
	var n: = 0
	while sx < x1:
		var a: = Vector2(sx, 4)
		var c: = Vector2(sx + seg, 4)
		var prev: = a
		for k in 11:
			var u: = (k + 1) / 11.0
			var p: = a.lerp(c, u) + Vector2(0, sin(u * PI) * 16.0)
			scene.draw_line(prev, p, INK if w != 1 else Color(0.85, 0.75, 0.5), 2.0 if w != 1 else 3.0, true)
			prev = p
		for k in 10:
			var u: = (k + 0.5) / 10.0
			var p: = a.lerp(c, u) + Vector2(0, sin(u * PI) * 16.0)
			var col: Color = cols[(n * 10 + k) % cols.size()]
			var tri: PackedVector2Array
			if w == 2:
				tri = PackedVector2Array([p + Vector2(-9, -1), p + Vector2(9, -1), p + Vector2(9, 26), p + Vector2(0, 19), p + Vector2(-9, 26)])
			elif w == 1:
				tri = PackedVector2Array([p + Vector2(-10, -1), p + Vector2(10, -1), p + Vector2(10, 18), p + Vector2(-10, 18)])
			else:
				tri = PackedVector2Array([p + Vector2(-11, -1), p + Vector2(11, -1), p + Vector2(0, 22)])
			scene.draw_colored_polygon(tri, col)
			var closed: = tri.duplicate()
			closed.append(tri[0])
			scene.draw_polyline(closed, INK, 2.0, true)
			if w == 1 and k % 2 == 0:
				scene.draw_rect(Rect2(p + Vector2(-4, 5), Vector2(8, 8)), cols[(n * 10 + k + 2) % cols.size()])
		sx += seg
		n += 1


func _tent(c: Vector2, col: Color) -> void :
	scene.draw_rect(Rect2(c + Vector2(-80, 0), Vector2(160, 150)), Color(0.75, 0.55, 0.32))
	scene.draw_rect(Rect2(c + Vector2(-80, 0), Vector2(160, 150)), INK, false, 3.0)
	scene.draw_rect(Rect2(c + Vector2(-70, 60), Vector2(140, 40)), Color(0.6, 0.4, 0.22))
	for k in 5:
		_crop_mini(c + Vector2(-56 + k * 28, 56), k % 6)
	for k in 6:
		var x: = c.x - 90 + k * 30.0
		var tri: = PackedVector2Array([Vector2(x, c.y - 70), Vector2(x + 30, c.y - 70), Vector2(x + 30, c.y), Vector2(x + 15, c.y + 14), Vector2(x, c.y)])
		scene.draw_colored_polygon(tri, col if k % 2 == 0 else Color.WHITE)
	scene.draw_polyline(PackedVector2Array([Vector2(c.x - 90, c.y - 70), Vector2(c.x + 90, c.y - 70), Vector2(c.x + 90, c.y), Vector2(c.x - 90, c.y), Vector2(c.x - 90, c.y - 70)]), INK, 3.0, true)


func _crop_mini(c: Vector2, k: int) -> void :
	scene.draw_circle(c, 11.0, INK)
	scene.draw_circle(c, 9.0, COLS[k])
	scene.draw_circle(c + Vector2(-3, -3), 3.0, Color(1, 1, 1, 0.6))


func _hay(c: Vector2) -> void :
	scene.draw_rect(Rect2(c + Vector2(-46, -30), Vector2(92, 52)), Color(0.93, 0.78, 0.36))
	for k in 5:
		scene.draw_line(c + Vector2(-40 + k * 20, -26), c + Vector2(-44 + k * 20, 18), Color(0.8, 0.62, 0.25), 2.0)
	scene.draw_line(c + Vector2(-46, -8), c + Vector2(46, -8), Color(0.7, 0.3, 0.2), 4.0)
	scene.draw_rect(Rect2(c + Vector2(-46, -30), Vector2(92, 52)), INK, false, 3.0)


func _boat(c: Vector2, flip: bool) -> void :
	var sg: = -1.0 if flip else 1.0
	var hull: = PackedVector2Array([c + Vector2(-90, 0), c + Vector2(90, 0), c + Vector2(60 * sg, 44), c + Vector2(-60 * sg, 44)])
	scene.draw_colored_polygon(hull, Color(0.85, 0.35, 0.25))
	var h2: = hull.duplicate()
	h2.append(hull[0])
	scene.draw_polyline(h2, INK, 3.0, true)
	scene.draw_line(c + Vector2(0, 0), c + Vector2(0, -150), Color(0.45, 0.3, 0.18), 6.0)
	var sail: = PackedVector2Array([c + Vector2(6, -140), c + Vector2(6, -16), c + Vector2(80, -16)])
	scene.draw_colored_polygon(sail, Color(0.97, 0.95, 0.88))
	var s2: = sail.duplicate()
	s2.append(sail[0])
	scene.draw_polyline(s2, INK, 3.0, true)


func _column(c: Vector2, y1: float) -> void :
	scene.draw_rect(Rect2(c.x - 34, c.y, 68, y1), Color(0.95, 0.9, 0.8))
	for k in 3:
		scene.draw_line(Vector2(c.x - 18 + k * 18, c.y), Vector2(c.x - 18 + k * 18, y1), Color(0.8, 0.74, 0.62), 4.0)
	scene.draw_rect(Rect2(c.x - 44, c.y + 20, 88, 24), Color(1, 0.82, 0.3))
	scene.draw_rect(Rect2(c.x - 44, c.y + 20, 88, 24), INK, false, 3.0)
	scene.draw_rect(Rect2(c.x - 34, c.y, 68, y1), INK, false, 3.0)


func _crown(ci: CanvasItem, c: Vector2, sc: float) -> void :
	var pts: = PackedVector2Array()
	for p: Vector2 in [Vector2(-30, 16), Vector2(-34, -14), Vector2(-16, 0), Vector2(0, -22), Vector2(16, 0), Vector2(34, -14), Vector2(30, 16)]:
		pts.append(c + p * sc)
	ci.draw_colored_polygon(pts, Ui.GOLD)
	var p2: = pts.duplicate()
	p2.append(pts[0])
	ci.draw_polyline(p2, INK, 2.5, true)
	for p: Vector2 in [Vector2(-34, -14), Vector2(0, -22), Vector2(34, -14)]:
		ci.draw_circle(c + p * sc, 4.0 * sc + 1.0, Color(0.9, 0.2, 0.3))


func _gem(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void :
	var pts: = PackedVector2Array([c + Vector2(0, - r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2( - r, 0)])
	ci.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	ci.draw_polyline(pts, INK, 2.0, true)
	ci.draw_circle(c + Vector2( - r * 0.3, - r * 0.3), r * 0.22, Color(1, 1, 1, 0.7))


func _paint_hud() -> void :
	_left_panel()
	_right_panel()


func _left_panel() -> void :
	var r: = Rect2(24, 40, 320, 580)
	hud.draw_style_box(sb_panel, r)
	var cx: = r.position.x + r.size.x * 0.5
	_txt(hud, Vector2(cx, 80), "Fase %d de %d" % [fase, fase_count()], 28, Ui.WOOD.darkened(0.35), 1, 300)
	_txt(hud, Vector2(cx, 104), WORLDS[wi]["name"], 16, INK.lightened(0.3), 1, 300)

	var jc: = Vector2(cx, 172)
	var shown: = ceili(time_left) if is_timed() else left
	var low: = 10 if is_timed() else 5
	var col: = Ui.GREEN if shown > low else (Color(1.0, 0.6, 0.1) if shown > low / 2 else Ui.RED)
	hud.draw_circle(jc + Vector2(0, 4), 52.0, col.darkened(0.45))
	hud.draw_circle(jc, 52.0, col)
	hud.draw_circle(jc, 52.0, INK, false, 3.0, true)
	if is_timed():

		var frac: = clampf(time_left / maxf(1.0, float(lv["tempo"]) + bonus_time), 0.0, 1.0)
		hud.draw_arc(jc, 44.0, - PI / 2, - PI / 2 + TAU * frac, 32, Color(1, 1, 1, 0.55), 7.0, true)
		hud.draw_circle(jc + Vector2(0, -58), 9.0, INK)
		hud.draw_circle(jc + Vector2(0, -58), 6.0, Ui.GOLD)
	hud.draw_circle(jc + Vector2(-16, -20), 12.0, Color(1, 1, 1, 0.35))
	_txt(hud, jc + Vector2(0, 18), str(shown), 50, Color.WHITE, 1, 120, 8)
	_txt(hud, jc + Vector2(0, 78), "segundos" if is_timed() else "jogadas", 19, INK, 1, 200)

	_txt(hud, Vector2(r.position.x + 24, 290), "Meta", 26, Ui.WOOD.darkened(0.35))
	var y: = 304.0
	var nm_rows: int = lv["meta"].size()
	var rh: = 58.0 if nm_rows <= 3 else 50.0
	for k: String in lv["meta"]:
		var need: int = lv["meta"][k]
		var have: = clampi(int(bd.got.get(k, 0)), 0, need)
		var row: = Rect2(r.position.x + 18, y, r.size.x - 36, rh)
		hud.draw_style_box(sb_row, row)
		var ic: = row.position + Vector2(36, rh * 0.5)
		_meta_icon(hud, k, ic, 0.85)
		if k == "chefe":

			var bar: = Rect2(row.position + Vector2(70, rh * 0.5 - 11), Vector2(row.size.x - 86, 22))
			hud.draw_style_box(flat_cached(Color(0.3, 0.2, 0.2), 11), bar)
			var fr: = 1.0 - float(have) / need
			if fr > 0.0:
				hud.draw_style_box(flat_cached(Color(0.9, 0.25, 0.2), 11), Rect2(bar.position, Vector2(maxf(22.0, bar.size.x * fr), bar.size.y)))
			hud.draw_style_box(sbox_cached(Color(0, 0, 0, 0), INK, 11, 2), bar)
			_txt(hud, bar.position + Vector2(bar.size.x * 0.5, 17), "%d" % (need - have), 17, Color.WHITE, 1, bar.size.x, 5)
		else:
			var nm: String = NAMES[k]
			if k == "ouro":
				nm = "ouro"
			_txt(hud, row.position + Vector2(72, rh * 0.5 + 8), nm.substr(0, 1).to_upper() + nm.substr(1), 20, INK)
			if have >= need:
				var c0: = row.position + Vector2(row.size.x - 40, rh * 0.5)
				hud.draw_circle(c0, 17.0, Ui.GREEN)
				hud.draw_circle(c0, 17.0, INK, false, 2.5, true)
				hud.draw_polyline(PackedVector2Array([c0 + Vector2(-8, 0), c0 + Vector2(-2, 7), c0 + Vector2(9, -7)]), Color.WHITE, 4.0, true)
			else:
				_txt(hud, row.position + Vector2(row.size.x - 16, rh * 0.5 + 9), "%d/%d" % [have, need], 22, Ui.WOOD.darkened(0.4), 2, 100)
		y += rh + 6.0

	if nm_rows <= 2:
		_txt(hud, Vector2(cx, 494), "Pontos", 18, INK.lightened(0.3), 1, 300)
		_txt(hud, Vector2(cx, 536), str(score_for(bd.got, 0, false)), 36, Ui.GOLD, 1, 300, 8)

	var n: = stars_now()
	_txt(hud, Vector2(cx, 572), "Estrelas se vencer agora", 15, INK.lightened(0.3), 1, 300)
	for i in 3:
		_star(hud, Vector2(cx + (i - 1) * 52, 600 - (5 if i == 1 else 0)), 20.0 if i == 1 else 17.0, i < n)


func _right_panel() -> void :
	var r: = Rect2(936, 40, 320, 580)
	hud.draw_style_box(sb_panel, r)
	var x: = r.position.x + 22
	var y: = 0.0
	var specs: = [[S_ROW, 0, "Regador", "4 em linha: limpa a linha"], [S_BOMB, 2, "Espantalho", "L ou T: explode 3x3"], [S_TRATOR, -1, "Trator", "5 em linha: leva um tipo todo"]]
	if lv.has("chefe"):
		var kind: String = lv["chefe"]
		var bo: Dictionary = BOSSES[kind]
		var cxb: = r.position.x + r.size.x * 0.5
		_txt(hud, Vector2(cxb, 80), String(bo["name"]), 26, Ui.RED.darkened(0.3), 1, 300)
		var shake_x: = sin(tt * 70.0) * 6.0 if hurt_t > 0.0 else 0.0
		_boss_art(hud, kind, Vector2(cxb + shake_x, 172), 1.0, hurt_t > 0.0)
		var togo: = int(bo["every"]) - bd.boss_t
		_txt(hud, Vector2(cxb, 266), "Em %d %s: %s" % [togo, "jogada" if togo == 1 else "jogadas", bo["act"]], 17, INK, 1, 300)
		y = 286.0
		for sp: Array in specs:
			_piece(hud, Vector2(x + 26, y + 24), sp[1], sp[0], 0, 0, 0.75)
			_txt(hud, Vector2(x + 60, y + 22), sp[2], 19, INK)
			_txt(hud, Vector2(x + 60, y + 42), sp[3], 14, INK.lightened(0.25))
			y += 54.0
		_txt(hud, Vector2(x, y + 20), "Especiais tiram mais vida!", 15, Ui.BLUE.darkened(0.3))
	else:
		_txt(hud, Vector2(x, 80), "Especiais", 26, Ui.WOOD.darkened(0.35))
		y = 94.0
		for sp: Array in specs:
			_piece(hud, Vector2(x + 30, y + 30), sp[1], sp[0], 0, 0, 0.9)
			_txt(hud, Vector2(x + 70, y + 26), sp[2], 21, INK)
			_txt(hud, Vector2(x + 70, y + 48), sp[3], 15, INK.lightened(0.25))
			y += 62.0
		_txt(hud, Vector2(x, y + 16), "Junte dois especiais: efeito maior!", 15, Ui.BLUE.darkened(0.3))
		y += 30.0
		_txt(hud, Vector2(x, y + 28), "Nesta fase", 24, Ui.WOOD.darkened(0.35))
		y += 38.0
		var rows: = _phase_rows()
		if rows.is_empty():
			_txt(hud, Vector2(x, y + 28), "Nada atrapalha: só colher!", 17, INK.lightened(0.2))
		for pe: Array in rows.slice(0, 3):
			_meta_icon(hud, pe[0], Vector2(x + 28, y + 26), 0.78)
			_txt(hud, Vector2(x + 62, y + 22), pe[1], 19, INK)
			_txt(hud, Vector2(x + 62, y + 42), pe[2], 14, INK.lightened(0.25))
			y += 54.0
	_chest_track(Rect2(r.position.x + 14, 530, r.size.x - 28, 80))



func _phase_rows() -> Array:
	var rows: = []
	if is_timed():
		rows.append(["relogio", "Relógio", "corre enquanto você pensa"])
	if lv.has("gelo"):
		rows.append(["gelo", "Gelo", "combine em cima para quebrar" if int(lv.get("gelo_hp", 1)) < 2 else "grosso: duas combinações"])
	if lv.has("ouro"):
		rows.append(["ouro", "Colheita de ouro", "brilha: combine para guardar"])
	if lv.has("cadeado"):
		rows.append(["cadeado", "Cadeado", "não troca; combine para abrir"])
	var pr: Dictionary = lv.get("pragas", {})
	if pr.has("corvo"):
		rows.append(["corvo", "Corvo", "sai com combinação ao lado"])
	if pr.has("lagarta"):
		rows.append(["lagarta", "Lagarta", "come uma colheita por jogada"])
	if pr.has("caixote"):
		rows.append(["caixote", "Caixote", "aguenta duas batidas"])
	return rows



func _chest_track(r: Rect2) -> void :
	hud.draw_style_box(sb_row, r)
	var done_n: = cleared(progress(), fase, result == "win")
	var opened: = int(progress().get("meta", {}).get("baus", 0))
	var nc: = chest_count()
	var nxt: = mini(nc, opened + 1)
	_txt(hud, r.position + Vector2(12, 22), "Baús da Feira", 17, Ui.WOOD.darkened(0.4))
	var txt: = "todos abertos!" if opened >= nc else "%d/%d" % [mini(done_n, nxt * BAU_EVERY), nxt * BAU_EVERY]
	_txt(hud, r.position + Vector2(r.size.x - 12, 22), txt, 16, INK.lightened(0.2), 2, 160)
	var step: = (r.size.x - 40) / (nc - 1)
	var y: = r.position.y + 54
	hud.draw_line(Vector2(r.position.x + 20, y), Vector2(r.end.x - 20, y), Color(0.6, 0.45, 0.3), 4.0)
	var fr: = clampf(float(done_n) / (nc * BAU_EVERY), 0.0, 1.0)
	hud.draw_line(Vector2(r.position.x + 20, y), Vector2(r.position.x + 20 + (r.size.x - 40) * fr, y), Ui.GOLD, 4.0)
	for k in nc:
		_chest(hud, Vector2(r.position.x + 20 + k * step, y), 0.62, k < opened, k == opened)


func _chest(ci: CanvasItem, c: Vector2, sc: float, open: bool, next: bool) -> void :
	ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
	if next:
		ci.draw_circle(Vector2.ZERO, 30.0, Color(1, 0.9, 0.4, 0.45))
	var wood: = Color(0.72, 0.45, 0.22) if (open or next) else Color(0.6, 0.55, 0.5)
	ci.draw_rect(Rect2(-22, -4, 44, 26), INK)
	ci.draw_rect(Rect2(-19, -1, 38, 20), wood)
	if open:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-22, -4), Vector2(22, -4), Vector2(26, -26), Vector2(-18, -26)]), INK)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-19, -6), Vector2(19, -6), Vector2(23, -23), Vector2(-15, -23)]), wood.lightened(0.15))
		for k in 3:
			ci.draw_circle(Vector2(-8 + k * 8, -6), 5.0, Ui.GOLD)
	else:
		ci.draw_rect(Rect2(-22, -20, 44, 18), INK)
		ci.draw_rect(Rect2(-19, -17, 38, 13), wood.lightened(0.12))
	ci.draw_rect(Rect2(-4, -8, 8, 10), Ui.GOLD if (open or next) else Color(0.75, 0.72, 0.65))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _star(ci: CanvasItem, c: Vector2, rad: float, on: bool) -> void :
	var pts: = PackedVector2Array()
	for k in 10:
		var a: = - PI / 2 + k * PI / 5.0
		var rr: = rad if k % 2 == 0 else rad * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, Ui.GOLD if on else Color(0.75, 0.7, 0.62))
	pts.append(pts[0])
	ci.draw_polyline(pts, INK, 2.5, true)
	if on:
		ci.draw_circle(c + Vector2( - rad * 0.2, - rad * 0.25), rad * 0.15, Color(1, 1, 1, 0.6))



func _meta_icon(ci: CanvasItem, k: String, c: Vector2, sc: float) -> void :
	if k in PEST:
		_piece(ci, c, -1, S_NONE, PEST.find(k), 2, sc)
	elif CROPS.has(k):
		_piece(ci, c, CROPS.find(k), S_NONE, 0, 0, sc)
	elif k == "chefe":
		_boss_art(ci, String(lv.get("chefe", "corvo_rei")), c + Vector2(0, 2) * sc, 0.34 * sc, false)
	else:
		ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
		match k:
			"gelo":
				ci.draw_style_box(sb_ice2, Rect2( - R, - R, R * 2, R * 2))
				ci.draw_line(Vector2( - R * 0.6, - R * 0.2), Vector2( - R * 0.1, - R * 0.7), Color(1, 1, 1, 0.9), 4.0, true)
				ci.draw_line(Vector2( - R * 0.5, R * 0.3), Vector2(R * 0.4, - R * 0.6), Color(1, 1, 1, 0.7), 3.0, true)
			"ouro":
				ci.draw_circle(Vector2.ZERO, R + 2.5, INK)
				ci.draw_circle(Vector2.ZERO, R, GOLD_COL.darkened(0.15))
				ci.draw_circle(Vector2(-1, -1), R * 0.78, GOLD_COL)
				_txt(ci, Vector2(0, R * 0.38), "$", 30, Color(0.75, 0.5, 0.05), 1, R * 2)
				_sparkle(ci, Vector2(R * 0.7, - R * 0.7), 8.0)
			"cadeado":
				_padlock(ci, Vector2.ZERO, 1.3)
			"relogio":
				ci.draw_circle(Vector2.ZERO, R + 2.5, INK)
				ci.draw_circle(Vector2.ZERO, R, Color.WHITE)
				ci.draw_line(Vector2.ZERO, Vector2(0, - R * 0.7), INK, 3.0, true)
				ci.draw_line(Vector2.ZERO, Vector2(R * 0.5, R * 0.1), INK, 3.0, true)
				ci.draw_circle(Vector2(0, - R - 4), 5.0, Ui.RED)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _sparkle(ci: CanvasItem, c: Vector2, r: float) -> void :
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, - r), c + Vector2(r * 0.25, - r * 0.25), c + Vector2(r, 0), c + Vector2(r * 0.25, r * 0.25), c + Vector2(0, r), c + Vector2( - r * 0.25, r * 0.25), c + Vector2( - r, 0), c + Vector2( - r * 0.25, - r * 0.25)]), Color(1, 1, 0.85))


func _padlock(ci: CanvasItem, c: Vector2, sc: float) -> void :
	var s: = sc * 10.0
	ci.draw_arc(c + Vector2(0, - s * 0.5), s * 0.85, PI, TAU, 10, INK, s * 0.55, true)
	ci.draw_arc(c + Vector2(0, - s * 0.5), s * 0.85, PI, TAU, 10, Color(0.75, 0.75, 0.8), s * 0.3, true)
	ci.draw_rect(Rect2(c + Vector2( - s * 1.25, - s * 0.6), Vector2(s * 2.5, s * 1.9)), INK)
	ci.draw_rect(Rect2(c + Vector2( - s * 1.05, - s * 0.4), Vector2(s * 2.1, s * 1.5)), Color(0.98, 0.76, 0.2))
	ci.draw_circle(c + Vector2(0, s * 0.2), s * 0.28, INK)
	ci.draw_rect(Rect2(c + Vector2( - s * 0.1, s * 0.2), Vector2(s * 0.2, s * 0.6)), INK)


func _paint_board() -> void :

	for i in N * N:
		if dice[i] > 0:
			var r: = Rect2(Vector2(i % N, int(i / N)) * CELL + Vector2(3, 3), Vector2(CELL - 6, CELL - 6))
			boardc.draw_style_box(sb_ice if dice[i] == 1 else sb_ice2, r)
			boardc.draw_line(r.position + Vector2(8, 22), r.position + Vector2(22, 8), Color(1, 1, 1, 0.8), 3.0, true)
			if dice[i] >= 2:
				boardc.draw_line(r.position + Vector2(10, 40), r.position + Vector2(40, 10), Color(1, 1, 1, 0.6), 3.0, true)
	if sel >= 0:
		var r: = Rect2(Vector2(sel % N, int(sel / N)) * CELL + Vector2(3, 3), Vector2(CELL - 6, CELL - 6))
		boardc.draw_rect(r, Color(1, 0.95, 0.5, 0.45 + 0.2 * sin(tt * 8.0)))
		boardc.draw_rect(r, Color(1, 0.85, 0.2), false, 3.0)
	for i: int in hint:
		var r: = Rect2(Vector2(i % N, int(i / N)) * CELL + Vector2(4, 4), Vector2(CELL - 8, CELL - 8))
		boardc.draw_rect(r, Color(1, 1, 1, 0.25 + 0.2 * sin(tt * 6.0)))

	for pass_ in 2:
		for i in N * N:
			var is_pest: bool = dob[i] != O_NONE
			if is_pest != (pass_ == 1):
				continue
			if not is_pest and dc[i] < 0 and ds[i] == S_NONE:
				continue
			var p: = _center(i)
			if i == swap_a:
				p = _center(swap_a).lerp(_center(swap_b), swap_k)
			elif i == swap_b:
				p = _center(swap_b).lerp(_center(swap_a), swap_k)
			if off[i] != 0.0:
				p.y -= off[i] * (1.0 - fall_k) * CELL
			var sc: = 1.0
			if pop.has(i):
				sc = (1.0 + 0.3 * sin(pop_k * PI)) * (1.0 - pop_k)
			elif grow.has(i):
				sc = grow_k
			if shake.has(i):
				p.x += sin(tt * 60.0) * 4.0
			if i == swap_a or i == swap_b:
				sc *= 1.0 + 0.12 * sin(swap_k * PI)
			if sc <= 0.02:
				continue
			if dgold[i] and not is_pest:
				boardc.draw_circle(p, R * 1.2 * sc, Color(1, 0.85, 0.25, 0.55 + 0.15 * sin(tt * 4.0 + i)))
			_piece(boardc, p, dc[i], ds[i], dob[i], dhp[i], sc)
			if dgold[i] and not is_pest:
				_sparkle(boardc, p + Vector2(R * 0.75, - R * 0.75) * sc, 7.0 + 2.0 * sin(tt * 6.0 + i))
			if dlock[i] != 0:
				boardc.draw_line(p + Vector2( - R, - R), p + Vector2(R, R), Color(0.45, 0.45, 0.5), 5.0, true)
				boardc.draw_line(p + Vector2(R, - R), p + Vector2( - R, R), Color(0.45, 0.45, 0.5), 5.0, true)
				_padlock(boardc, p + Vector2(0, R * 0.35), 1.0)
	for f: Dictionary in fxs:
		_paint_fx(f)
	if chest_t >= 0.0:
		var u: = clampf(chest_t / 0.6, 0.0, 1.0)
		var c: = Vector2(CELL * N * 0.5, CELL * N * 0.5 + 40)
		boardc.draw_circle(c, 120.0 * u, Color(1, 0.9, 0.4, 0.35))
		for k in 12:
			var a: = k * TAU / 12.0 + chest_t
			boardc.draw_line(c + Vector2(cos(a), sin(a)) * 60.0 * u, c + Vector2(cos(a), sin(a)) * 150.0 * u, Color(1, 0.9, 0.4, 0.6), 6.0, true)
		_chest(boardc, c, 3.0 * (0.4 + 0.6 * u), chest_t > 0.5, false)
	if word_t > 0.0:
		var u: = clampf(1.1 - word_t, 0.0, 1.0)
		var sz: = int(40 + 10 * minf(1.0, u * 6.0))
		var a: = clampf(word_t * 3.0, 0.0, 1.0)
		var c: = Vector2(CELL * N * 0.5, CELL * N * 0.5 - u * 30.0)
		_txt(boardc, c + Vector2(0, 14), word, sz, Color(1, 0.9, 0.3, a), 1, CELL * N, 10)


func _paint_fx(f: Dictionary) -> void :
	var u: float = f["t"] / f["life"]
	var p: Vector2 = f["p"]
	match f["k"]:
		"burst":
			var col: Color = f["col"]
			boardc.draw_circle(p, 8.0 + 30.0 * u, Color(1, 1, 1, 0.6 * (1.0 - u)), false, 4.0 * (1.0 - u) + 1.0, true)
			for k in 7:
				var a: float = f["a"] + k * TAU / 7.0
				var q: = p + Vector2(cos(a), sin(a)) * (10.0 + 38.0 * u) + Vector2(0, 30.0 * u * u)
				boardc.draw_circle(q, 5.0 * (1.0 - u) + 1.0, col)
		"ice":
			for k in 6:
				var a: float = f["a"] + k * TAU / 6.0
				var q: = p + Vector2(cos(a), sin(a)) * (8.0 + 34.0 * u) + Vector2(0, 40.0 * u * u)
				boardc.draw_colored_polygon(PackedVector2Array([q + Vector2(-5, 0), q + Vector2(0, -7), q + Vector2(5, 2)]), Color(0.8, 0.95, 1.0, 1.0 - u))
		"unlock":
			_padlock(boardc, p + Vector2(0, -40.0 * u), 1.0 + u)
		"penas":
			for k in 8:
				var a: float = f["a"] + k * TAU / 8.0
				var q: = p + Vector2(cos(a), sin(a)) * (14.0 + 70.0 * u) + Vector2(sin(u * 12.0 + k) * 6.0, 30.0 * u * u)
				_ell(boardc, q, 4.0, 9.0, Color(1, 1, 1, 1.0 - u * 0.8), a + u * 3.0)
		"row", "col":
			var w: = CELL * 0.7 * (1.0 - u) + 4.0
			var rr: = Rect2(0, p.y - w * 0.5, CELL * N, w) if f["k"] == "row" else Rect2(p.x - w * 0.5, 0, w, CELL * N)
			boardc.draw_rect(rr, Color(0.55, 0.85, 1.0, 0.75 * (1.0 - u)))
			for k in 8:
				var q: = Vector2(k * CELL + CELL * 0.5, p.y + sin(k * 1.7 + u * 9.0) * 12.0) if f["k"] == "row" else Vector2(p.x + sin(k * 1.7 + u * 9.0) * 12.0, k * CELL + CELL * 0.5)
				_ell(boardc, q, 5.0, 8.0, Color(0.3, 0.6, 1.0, 1.0 - u))
		"bomb":
			var rad: float = CELL * (float(f["r"]) + 0.5) * (0.4 + 0.8 * u)
			boardc.draw_circle(p, rad, Color(1.0, 0.85, 0.4, 0.35 * (1.0 - u)))
			boardc.draw_circle(p, rad, Color(0.85, 0.55, 0.15, 1.0 - u), false, 8.0 * (1.0 - u) + 1.0, true)
		"trator":
			var x: = -60.0 + (CELL * N + 120.0) * u
			_piece(boardc, Vector2(x, p.y), -1, S_TRATOR, 0, 0, 1.4)
			boardc.draw_circle(Vector2(x - 50, p.y + 20), 10.0 + 6.0 * sin(u * 30.0), Color(0.9, 0.9, 0.9, 0.7))
		"chuva":
			for k in 40:
				var x: = fmod(k * 53.7, CELL * N)
				var y: = fmod(k * 91.3 + u * 900.0, CELL * N + 40.0) - 20.0
				boardc.draw_line(Vector2(x, y), Vector2(x - 4, y + 16), Color(0.45, 0.7, 1.0, 0.85 * (1.0 - u * 0.6)), 3.0, true)
			_ell(boardc, Vector2(CELL * N * 0.5, 24), 180.0, 34.0, Color(0.85, 0.88, 0.95, 0.9 * (1.0 - u)))
		"boss":
			var x: = -90.0 + (CELL * N + 180.0) * u
			_boss_art(boardc, f["boss"], Vector2(x, p.y + sin(u * 20.0) * 8.0), 0.6, false)



func _piece(ci: CanvasItem, c: Vector2, k: int, sp: int, o: int, hp: int, sc: float) -> void :
	ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
	if o != O_NONE:
		_pest(ci, o, hp)
	elif sp == S_TRATOR:
		_tractor(ci)
	elif sp == S_GALINHA:
		_galinha(ci)
	elif k >= 0:
		_ell(ci, Vector2(0, R * 0.92), R * 0.8, R * 0.2, Color(0, 0, 0, 0.18))
		if sp == S_BOMB:
			ci.draw_circle(Vector2.ZERO, R * 1.18, Color(1.0, 0.85, 0.35, 0.35 + 0.15 * sin(tt * 5.0)))
		_crop(ci, k)
		if sp == S_ROW or sp == S_COL:
			_regador(ci, sp == S_ROW)
		elif sp == S_BOMB:
			_hat(ci)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



func _galinha(ci: CanvasItem) -> void :
	var bob: = sin(tt * 5.0) * 1.5
	_ell(ci, Vector2(0, R * 0.95), R * 0.8, R * 0.18, Color(0, 0, 0, 0.2))
	ci.draw_circle(Vector2(0, R * 0.98 - 2), 1.0, INK)

	for sx: float in [-0.3, 0.3]:
		ci.draw_line(Vector2(R * sx, R * 0.7), Vector2(R * sx, R * 0.98), Color(1.0, 0.6, 0.1), 3.0, true)
		ci.draw_line(Vector2(R * sx, R * 0.98), Vector2(R * (sx + 0.15), R * 1.0), Color(1.0, 0.6, 0.1), 3.0, true)

	ci.draw_circle(Vector2(0, R * 0.1 + bob), R * 0.82 + 2.5, INK)
	ci.draw_circle(Vector2(0, R * 0.1 + bob), R * 0.82, Color(0.98, 0.97, 0.92))

	ci.draw_arc(Vector2(0, R * 0.1 + bob), R * 0.6, 0.3, PI - 0.3, 10, Color(0.25, 0.25, 0.3), 5.0, true)

	_ell(ci, Vector2( - R * 0.45, R * 0.25 + bob), R * 0.32, R * 0.22, Color(0.92, 0.9, 0.84), -0.4)
	ci.draw_arc(Vector2( - R * 0.45, R * 0.25 + bob), R * 0.28, 0.2, 2.6, 8, INK, 2.0, true)

	for k in 3:
		ci.draw_circle(Vector2( - R * 0.18 + k * R * 0.18, - R * 0.68 + bob), R * 0.15 + 1.5, INK)
	for k in 3:
		ci.draw_circle(Vector2( - R * 0.18 + k * R * 0.18, - R * 0.68 + bob), R * 0.15, Color(0.92, 0.2, 0.18))

	var beak: = PackedVector2Array([Vector2(R * 0.5, - R * 0.1 + bob), Vector2(R * 0.95, R * 0.02 + bob), Vector2(R * 0.5, R * 0.16 + bob)])
	ci.draw_colored_polygon(beak, Color(1.0, 0.65, 0.1))
	var b2: = beak.duplicate()
	b2.append(beak[0])
	ci.draw_polyline(b2, INK, 2.0, true)
	_ell(ci, Vector2(R * 0.55, R * 0.28 + bob), R * 0.09, R * 0.15, Color(0.92, 0.2, 0.18))
	_eye(ci, Vector2(R * 0.12, - R * 0.25 + bob), R * 0.22, 1.3)
	_eye(ci, Vector2(R * 0.42, - R * 0.3 + bob), R * 0.18, 4.1)

	var top: = Vector2(R * 0.18, - R * 0.82 + bob)
	ci.draw_polyline(PackedVector2Array([top, top + Vector2(R * 0.15, - R * 0.2), top + Vector2(R * 0.05, - R * 0.38)]), Color(0.4, 0.3, 0.2), 3.0, true)
	var sp: = top + Vector2(R * 0.05, - R * 0.42)
	var fl: = 1.0 + 0.3 * sin(tt * 20.0)
	ci.draw_circle(sp, 5.5 * fl, Color(1.0, 0.55, 0.1, 0.8))
	ci.draw_circle(sp, 3.0 * fl, Color(1.0, 0.95, 0.5))



func _boss_art(ci: CanvasItem, kind: String, c: Vector2, sc: float, hurt: bool) -> void :
	ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
	var bob: = sin(tt * 3.0) * 3.0
	_ell(ci, Vector2(0, 78), 70.0, 12.0, Color(0, 0, 0, 0.2))
	match kind:
		"corvo_rei":
			var plum: = Color(0.2, 0.19, 0.3) if not hurt else Color(0.6, 0.3, 0.35)

			ci.draw_colored_polygon(PackedVector2Array([Vector2(-58, -10 + bob), Vector2(58, -10 + bob), Vector2(74, 72), Vector2(-74, 72)]), INK)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-54, -6 + bob), Vector2(54, -6 + bob), Vector2(68, 68), Vector2(-68, 68)]), Color(0.75, 0.12, 0.2))
			for k in 7:
				ci.draw_circle(Vector2(-60 + k * 20, 66), 5.0, Color.WHITE)
				ci.draw_circle(Vector2(-60 + k * 20, 66), 2.0, INK)
			_ell(ci, Vector2(0, 14 + bob), 50.0 + 3, 54.0 + 3, INK)
			_ell(ci, Vector2(0, 14 + bob), 50.0, 54.0, plum)
			_ell(ci, Vector2(-34, 30 + bob), 20.0, 30.0, plum.lightened(0.15), 0.3)
			var beak: = PackedVector2Array([Vector2(8, 4 + bob), Vector2(62, 16 + bob), Vector2(8, 30 + bob)])
			ci.draw_colored_polygon(beak, Color(1.0, 0.62, 0.12))
			var b2: = beak.duplicate()
			b2.append(beak[0])
			ci.draw_polyline(b2, INK, 3.0, true)
			_eye(ci, Vector2(-18, -14 + bob), 13.0, 0.0)
			_eye(ci, Vector2(16, -16 + bob), 15.0, 2.0)
			ci.draw_line(Vector2(-32, -32 + bob), Vector2(-6, -26 + bob), INK, 5.0, true)
			ci.draw_line(Vector2(30, -34 + bob), Vector2(4, -28 + bob), INK, 5.0, true)
			_crown(ci, Vector2(0, -50 + bob), 1.0)
		"porco":
			var pink: = Color(0.98, 0.66, 0.72) if not hurt else Color(0.95, 0.4, 0.4)
			_ell(ci, Vector2(0, 26 + bob), 66.0 + 3, 50.0 + 3, INK)
			_ell(ci, Vector2(0, 26 + bob), 66.0, 50.0, pink)

			ci.draw_colored_polygon(PackedVector2Array([Vector2(-30, 28 + bob), Vector2(30, 28 + bob), Vector2(0, 66 + bob)]), Color.WHITE)
			ci.draw_polyline(PackedVector2Array([Vector2(-30, 28 + bob), Vector2(30, 28 + bob), Vector2(0, 66 + bob), Vector2(-30, 28 + bob)]), INK, 2.5, true)
			for k in 3:
				ci.draw_circle(Vector2(-12 + k * 12, 38 + bob), 3.0, Color(0.9, 0.25, 0.25))

			ci.draw_circle(Vector2(0, -16 + bob), 44.0 + 3, INK)
			ci.draw_circle(Vector2(0, -16 + bob), 44.0, pink)
			for sx: float in [-1.0, 1.0]:
				var ear: = PackedVector2Array([Vector2(28 * sx, -50 + bob), Vector2(50 * sx, -66 + bob), Vector2(44 * sx, -36 + bob)])
				ci.draw_colored_polygon(ear, pink.darkened(0.1))
				var e2: = ear.duplicate()
				e2.append(ear[0])
				ci.draw_polyline(e2, INK, 2.5, true)
			_ell(ci, Vector2(0, -2 + bob), 22.0 + 3, 15.0 + 3, INK)
			_ell(ci, Vector2(0, -2 + bob), 22.0, 15.0, pink.darkened(0.15))
			ci.draw_circle(Vector2(-8, -2 + bob), 4.0, INK)
			ci.draw_circle(Vector2(8, -2 + bob), 4.0, INK)
			_eye(ci, Vector2(-17, -30 + bob), 11.0, 0.5)
			_eye(ci, Vector2(17, -30 + bob), 11.0, 2.5)
			ci.draw_arc(Vector2(0, 14 + bob), 14.0, 0.2, PI - 0.2, 10, INK, 3.0, true)

			ci.draw_line(Vector2(62, 60), Vector2(62, -20), Color(0.7, 0.7, 0.75), 5.0, true)
			for k in 3:
				ci.draw_line(Vector2(54 + k * 8, -20), Vector2(54 + k * 8, -40), Color(0.7, 0.7, 0.75), 3.0, true)
		_:
			var orange: = Color(0.95, 0.52, 0.16) if not hurt else Color(0.9, 0.3, 0.25)

			_ell(ci, Vector2(54, 40 + bob), 30.0 + 3, 16.0 + 3, INK, -0.6)
			_ell(ci, Vector2(54, 40 + bob), 30.0, 16.0, orange, -0.6)
			_ell(ci, Vector2(74, 26 + bob), 10.0, 8.0, Color.WHITE, -0.6)
			_ell(ci, Vector2(0, 34 + bob), 42.0 + 3, 40.0 + 3, INK)
			_ell(ci, Vector2(0, 34 + bob), 42.0, 40.0, orange)
			_ell(ci, Vector2(0, 44 + bob), 24.0, 26.0, Color(1, 0.95, 0.88))

			ci.draw_circle(Vector2(-50, 40 + bob), 24.0 + 3, INK)
			ci.draw_circle(Vector2(-50, 40 + bob), 24.0, Color(0.82, 0.72, 0.5))
			_txt(ci, Vector2(-50, 50 + bob), "$", 26, Color(0.5, 0.35, 0.15), 1, 48)

			var head: = PackedVector2Array([Vector2(-44, -40 + bob), Vector2(44, -40 + bob), Vector2(0, 22 + bob)])
			for sx: float in [-1.0, 1.0]:
				var ear: = PackedVector2Array([Vector2(16 * sx, -40 + bob), Vector2(44 * sx, -40 + bob), Vector2(36 * sx, -76 + bob)])
				ci.draw_colored_polygon(ear, INK)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(20 * sx, -42 + bob), Vector2(40 * sx, -42 + bob), Vector2(35 * sx, -68 + bob)]), orange)
			_ell(ci, Vector2(0, -26 + bob), 47.0, 30.0, INK)
			_ell(ci, Vector2(0, -26 + bob), 44.0, 27.0, orange)
			ci.draw_colored_polygon(head, orange)
			ci.draw_polyline(PackedVector2Array([head[1], head[2], head[0]]), INK, 3.0, true)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-22, -6 + bob), Vector2(22, -6 + bob), Vector2(0, 22 + bob)]), Color(1, 0.95, 0.88))
			ci.draw_circle(Vector2(0, 20 + bob), 6.0, INK)

			ci.draw_rect(Rect2(-40, -36 + bob, 80, 18), Color(0.15, 0.12, 0.15))
			_eye(ci, Vector2(-17, -27 + bob), 9.0, 1.0)
			_eye(ci, Vector2(17, -27 + bob), 9.0, 3.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _crop(ci: CanvasItem, k: int) -> void :
	var col: Color = COLS[k]
	var hi: = Color(1, 1, 1, 0.7)
	match k:
		0:
			ci.draw_circle(Vector2(0, 3), R + 2.5, INK)
			ci.draw_circle(Vector2(0, 3), R, col.darkened(0.22))
			ci.draw_circle(Vector2(-2, 1), R * 0.84, col)
			_ell(ci, Vector2( - R * 0.4, - R * 0.2), R * 0.22, R * 0.13, hi, -0.6)
			for a in 5:
				var ang: = - PI / 2 + a * TAU / 5.0
				_ell(ci, Vector2(0, - R * 0.68) + Vector2(cos(ang), sin(ang) * 0.5) * R * 0.28, R * 0.22, R * 0.09, Color(0.2, 0.55, 0.15), ang)
			ci.draw_line(Vector2(0, - R * 0.7), Vector2(2, - R * 1.02), Color(0.25, 0.45, 0.12), 3.5, true)
		1:
			var pts: = PackedVector2Array()
			for j in 13:
				var a: = PI + PI * j / 12.0
				pts.append(Vector2(cos(a) * R * 0.6, - R * 0.38 + sin(a) * R * 0.32))
			pts.append(Vector2(R * 0.12, R * 0.98))
			pts.append(Vector2( - R * 0.12, R * 0.98))
			for a in [-0.45, 0.0, 0.45]:
				_ell(ci, Vector2(sin(a) * R * 0.3, - R * 0.82), R * 0.13, R * 0.34, INK, a)
				_ell(ci, Vector2(sin(a) * R * 0.3, - R * 0.82), R * 0.09, R * 0.3, Color(0.3, 0.72, 0.2), a)
			ci.draw_colored_polygon(pts, col)
			var closed: = pts.duplicate()
			closed.append(pts[0])
			ci.draw_polyline(closed, INK, 3.0, true)
			for j in 3:
				var y: = - R * 0.1 + j * R * 0.3
				var w: = R * (0.42 - j * 0.11)
				ci.draw_line(Vector2( - w, y), Vector2( - w * 0.2, y + 3), col.darkened(0.3), 2.0, true)
				ci.draw_line(Vector2(w * 0.3, y + 8), Vector2(w, y + 6), col.darkened(0.3), 2.0, true)
			_ell(ci, Vector2( - R * 0.3, - R * 0.4), R * 0.16, R * 0.08, hi, -0.3)
		2:
			ci.draw_circle(Vector2(0, 2), R + 2.5, INK)
			ci.draw_circle(Vector2(0, 2), R, col.darkened(0.25))
			ci.draw_circle(Vector2(0, 0), R * 0.8, col)
			ci.draw_circle(Vector2(0, -1), R * 0.45, col.lightened(0.3))
			for a in [0.0, 2.1, 4.2]:
				ci.draw_arc(Vector2(cos(a), sin(a)) * R * 0.25, R * 0.62, a + 0.7, a + 2.4, 10, col.darkened(0.35), 2.0, true)
			ci.draw_line(Vector2(0, -1), Vector2(0, R * 0.8), col.darkened(0.3), 2.0, true)
			_ell(ci, Vector2( - R * 0.42, - R * 0.42), R * 0.18, R * 0.1, hi, -0.7)
		3:
			for sgn in [-1.0, 1.0]:
				var leaf: = PackedVector2Array([Vector2(0, R * 0.95), Vector2(sgn * R * 0.72, R * 0.2), Vector2(sgn * R * 0.62, - R * 0.45), Vector2(sgn * R * 0.32, R * 0.4)])
				ci.draw_colored_polygon(leaf, Color(0.35, 0.7, 0.2))
				var l2: = leaf.duplicate()
				l2.append(leaf[0])
				ci.draw_polyline(l2, INK, 2.5, true)
			_ell(ci, Vector2(0, - R * 0.08), R * 0.5 + 2.5, R * 0.88 + 2.5, INK)
			_ell(ci, Vector2(0, - R * 0.08), R * 0.5, R * 0.88, col)
			for ry in 5:
				for rx in 3:
					var q: = Vector2((rx - 1) * R * 0.27, - R * 0.65 + ry * R * 0.3)
					if q.x * q.x / (R * R * 0.18) + pow(q.y + R * 0.08, 2) / (R * R * 0.6) < 1.0:
						ci.draw_circle(q, R * 0.1, col.darkened(0.18))
			_ell(ci, Vector2( - R * 0.22, - R * 0.45), R * 0.09, R * 0.2, hi)
			var husk: = PackedVector2Array([Vector2(0, R * 1.0), Vector2( - R * 0.42, R * 0.35), Vector2( - R * 0.1, R * 0.5)])
			ci.draw_colored_polygon(husk, Color(0.4, 0.78, 0.25))
			husk = PackedVector2Array([Vector2(0, R * 1.0), Vector2(R * 0.42, R * 0.35), Vector2(R * 0.1, R * 0.5)])
			ci.draw_colored_polygon(husk, Color(0.4, 0.78, 0.25))
		4:
			var g: = [Vector2(-0.44, -0.3), Vector2(0, -0.34), Vector2(0.44, -0.3), Vector2(-0.22, 0.1), Vector2(0.22, 0.1), Vector2(0, 0.5)]
			ci.draw_line(Vector2(0, - R * 0.55), Vector2(R * 0.1, - R * 0.98), Color(0.45, 0.28, 0.12), 3.5, true)
			_ell(ci, Vector2(R * 0.38, - R * 0.82), R * 0.3 + 2, R * 0.15 + 2, INK, -0.3)
			_ell(ci, Vector2(R * 0.38, - R * 0.82), R * 0.3, R * 0.15, Color(0.35, 0.72, 0.22), -0.3)
			for q: Vector2 in g:
				ci.draw_circle(q * R, R * 0.33 + 2.5, INK)
			for q: Vector2 in g:
				ci.draw_circle(q * R, R * 0.33, col.darkened(0.15))
				ci.draw_circle(q * R + Vector2(-1.5, -1.5), R * 0.25, col)
				ci.draw_circle(q * R + Vector2( - R * 0.12, - R * 0.12), R * 0.07, hi)
		5:
			for q: Vector3 in [Vector3(-0.38, 0.1, 0.48), Vector3(0.38, 0.1, 0.48), Vector3(0, 0.08, 0.5)]:
				_ell(ci, Vector2(q.x, q.y) * R, q.z * R + 2.5, R * 0.78 + 2.5, INK)
			_ell(ci, Vector2(-0.38, 0.1) * R, R * 0.48, R * 0.78, col.darkened(0.15))
			_ell(ci, Vector2(0.38, 0.1) * R, R * 0.48, R * 0.78, col.darkened(0.15))
			_ell(ci, Vector2(0, 0.08) * R, R * 0.5, R * 0.8, col)
			ci.draw_arc(Vector2( - R * 0.15, R * 0.08), R * 0.7, -0.9, 0.9, 10, col.darkened(0.35), 2.0, true)
			ci.draw_arc(Vector2(R * 0.15, R * 0.08), R * 0.7, PI - 0.9, PI + 0.9, 10, col.darkened(0.35), 2.0, true)
			ci.draw_rect(Rect2( - R * 0.1, - R * 0.95, R * 0.2, R * 0.3), Color(0.45, 0.3, 0.12))
			ci.draw_rect(Rect2( - R * 0.1, - R * 0.95, R * 0.2, R * 0.3), INK, false, 2.0)
			_ell(ci, Vector2(R * 0.3, - R * 0.8), R * 0.22, R * 0.1, Color(0.35, 0.7, 0.2), 0.4)
			_ell(ci, Vector2( - R * 0.15, - R * 0.35), R * 0.1, R * 0.2, hi, 0.2)


func _regador(ci: CanvasItem, row: bool) -> void :
	var pulse: = 2.0 * sin(tt * 6.0)
	var ax: = Vector2(1, 0) if row else Vector2(0, 1)
	var nx: = Vector2(ax.y, ax.x)
	for sgn in [-1.0, 1.0]:
		var tip: Vector2 = ax * sgn * (R * 1.0 + pulse)
		var base: Vector2 = ax * sgn * R * 0.55
		var tri: = PackedVector2Array([tip, base + nx * R * 0.28, base - nx * R * 0.28])
		ci.draw_colored_polygon(tri, Color.WHITE)
		var t2: = tri.duplicate()
		t2.append(tri[0])
		ci.draw_polyline(t2, INK, 2.5, true)
	ci.draw_line( - ax * R * 0.55, ax * R * 0.55, Color(1, 1, 1, 0.9), 5.0, true)

	var c: = Vector2(R * 0.6, R * 0.6)
	ci.draw_circle(c, R * 0.42, INK)
	ci.draw_circle(c, R * 0.36, Color(0.25, 0.58, 0.95))
	ci.draw_rect(Rect2(c + Vector2( - R * 0.2, - R * 0.1), Vector2(R * 0.3, R * 0.25)), Color.WHITE)
	ci.draw_line(c + Vector2(R * 0.1, 0), c + Vector2(R * 0.28, - R * 0.18), Color.WHITE, 2.5, true)
	ci.draw_arc(c + Vector2( - R * 0.05, - R * 0.1), R * 0.12, PI, TAU, 6, Color.WHITE, 2.0, true)


func _hat(ci: CanvasItem) -> void :
	var straw: = Color(0.97, 0.8, 0.38)
	var crown: = PackedVector2Array([Vector2( - R * 0.38, - R * 0.55), Vector2(R * 0.38, - R * 0.55), Vector2(R * 0.26, - R * 1.02), Vector2( - R * 0.26, - R * 1.02)])
	_ell(ci, Vector2(0, - R * 0.52), R * 0.82 + 2.5, R * 0.2 + 2.5, INK, -0.08)
	_ell(ci, Vector2(0, - R * 0.52), R * 0.82, R * 0.2, straw, -0.08)
	ci.draw_colored_polygon(crown, straw)
	var c2: = crown.duplicate()
	c2.append(crown[0])
	ci.draw_polyline(c2, INK, 2.5, true)
	ci.draw_rect(Rect2( - R * 0.36, - R * 0.7, R * 0.72, R * 0.13), Color(0.85, 0.2, 0.18))
	for j in 3:
		ci.draw_line(Vector2( - R * 0.75 + j * R * 0.05, - R * 0.45 + j * 3), Vector2( - R * 0.95, - R * 0.3 + j * 5), Color(0.85, 0.65, 0.25), 2.0, true)


func _tractor(ci: CanvasItem) -> void :
	for k in 6:
		var a: = tt * 2.0 + k * TAU / 6.0
		ci.draw_arc(Vector2.ZERO, R * 1.15, a, a + TAU / 6.0, 6, COLS[k], 4.0, true)
	var red: = Color(0.88, 0.2, 0.16)
	ci.draw_rect(Rect2( - R * 0.78, - R * 0.22, R * 1.5, R * 0.55), INK)
	ci.draw_rect(Rect2( - R * 0.72, - R * 0.17, R * 1.38, R * 0.45), red)
	ci.draw_rect(Rect2( - R * 0.62, - R * 0.82, R * 0.6, R * 0.66), INK)
	ci.draw_rect(Rect2( - R * 0.56, - R * 0.76, R * 0.48, R * 0.6), red.lightened(0.1))
	ci.draw_rect(Rect2( - R * 0.48, - R * 0.68, R * 0.32, R * 0.3), Color(0.7, 0.9, 1.0))
	ci.draw_rect(Rect2(R * 0.3, - R * 0.62, R * 0.12, R * 0.42), Color(0.4, 0.4, 0.45))
	ci.draw_circle(Vector2(R * 0.42, - R * 0.82), R * 0.12, Color(0.92, 0.92, 0.92, 0.8))
	ci.draw_circle(Vector2( - R * 0.4, R * 0.42), R * 0.48, INK)
	ci.draw_circle(Vector2( - R * 0.4, R * 0.42), R * 0.4, Color(0.2, 0.2, 0.22))
	ci.draw_circle(Vector2( - R * 0.4, R * 0.42), R * 0.17, Ui.GOLD)
	ci.draw_circle(Vector2(R * 0.5, R * 0.55), R * 0.3, INK)
	ci.draw_circle(Vector2(R * 0.5, R * 0.55), R * 0.23, Color(0.2, 0.2, 0.22))
	ci.draw_circle(Vector2(R * 0.5, R * 0.55), R * 0.1, Ui.GOLD)
	_ell(ci, Vector2(R * 0.1, - R * 0.1), R * 0.25, R * 0.06, Color(1, 1, 1, 0.5))


func _eye(ci: CanvasItem, c: Vector2, rad: float, seed_: float) -> void :
	ci.draw_circle(c, rad + 2.0, INK)
	ci.draw_circle(c, rad, Color.WHITE)
	var wob: = Vector2(sin(tt * 2.6 + seed_), cos(tt * 2.1 + seed_ * 1.7)) * rad * 0.35
	ci.draw_circle(c + wob, rad * 0.48, INK)
	ci.draw_circle(c + wob + Vector2( - rad * 0.15, - rad * 0.18), rad * 0.14, Color.WHITE)


func _pest(ci: CanvasItem, o: int, hp: int) -> void :
	match o:
		O_CORVO:
			var bob: = sin(tt * 3.0) * 1.5
			var plum: = Color(0.18, 0.18, 0.26)
			_ell(ci, Vector2(0, R * 0.95), R * 0.75, R * 0.18, Color(0, 0, 0, 0.2))
			for j in 3:
				var bx: = (j - 1) * R * 0.22
				ci.draw_colored_polygon(PackedVector2Array([Vector2(bx - 5, - R * 0.6 + bob), Vector2(bx + 5, - R * 0.6 + bob), Vector2(bx + (j - 1) * 4, - R * 1.0 + bob)]), plum)
			_ell(ci, Vector2(0, R * 0.08 + bob), R * 0.82 + 2.5, R * 0.75 + 2.5, INK)
			_ell(ci, Vector2(0, R * 0.08 + bob), R * 0.82, R * 0.75, plum)
			_ell(ci, Vector2( - R * 0.42, R * 0.32 + bob), R * 0.36, R * 0.22, plum.lightened(0.15), 0.5)
			ci.draw_line(Vector2( - R * 0.2, R * 0.8), Vector2( - R * 0.25, R * 1.0), Color(1.0, 0.6, 0.1), 3.0, true)
			ci.draw_line(Vector2(R * 0.2, R * 0.8), Vector2(R * 0.25, R * 1.0), Color(1.0, 0.6, 0.1), 3.0, true)
			var beak: = PackedVector2Array([Vector2(R * 0.05, R * 0.02 + bob), Vector2(R * 0.72, R * 0.2 + bob), Vector2(R * 0.08, R * 0.35 + bob)])
			ci.draw_colored_polygon(beak, Color(1.0, 0.62, 0.12))
			var b2: = beak.duplicate()
			b2.append(beak[0])
			ci.draw_polyline(b2, INK, 2.0, true)
			_eye(ci, Vector2( - R * 0.3, - R * 0.25 + bob), R * 0.27, 0.0)
			_eye(ci, Vector2(R * 0.22, - R * 0.3 + bob), R * 0.3, 2.0)
		O_LAGARTA:
			var g: = PEST_COL[O_LAGARTA]
			var segs: = [Vector3(-0.62, 0.42, 0.27), Vector3(-0.32, 0.3, 0.31), Vector3(0.0, 0.3, 0.33)]
			for q: Vector3 in segs:
				var wy: = sin(tt * 5.0 + q.x * 6.0) * 2.0
				ci.draw_circle(Vector2(q.x, q.y) * R + Vector2(0, wy), q.z * R + 2.5, INK)
				ci.draw_circle(Vector2(q.x, q.y) * R + Vector2(0, wy), q.z * R, g)
				ci.draw_circle(Vector2(q.x, q.y - 0.1) * R + Vector2(0, wy), q.z * R * 0.3, Color(1.0, 0.9, 0.3))
			var hc: = Vector2(R * 0.38, - R * 0.08)
			ci.draw_line(hc + Vector2( - R * 0.1, - R * 0.3), hc + Vector2( - R * 0.25, - R * 0.75), INK, 2.5, true)
			ci.draw_line(hc + Vector2(R * 0.12, - R * 0.3), hc + Vector2(R * 0.3, - R * 0.72), INK, 2.5, true)
			ci.draw_circle(hc + Vector2( - R * 0.25, - R * 0.75), 3.5, Ui.RED)
			ci.draw_circle(hc + Vector2(R * 0.3, - R * 0.72), 3.5, Ui.RED)
			ci.draw_circle(hc, R * 0.46 + 2.5, INK)
			ci.draw_circle(hc, R * 0.46, g.lightened(0.1))
			_eye(ci, hc + Vector2( - R * 0.17, - R * 0.1), R * 0.18, 1.0)
			_eye(ci, hc + Vector2(R * 0.19, - R * 0.12), R * 0.2, 3.0)
			ci.draw_arc(hc + Vector2(0, R * 0.08), R * 0.2, 0.3, PI - 0.3, 8, INK, 2.0, true)
		O_CAIXOTE:
			var rr: = Rect2( - R * 1.05, - R * 1.05, R * 2.1, R * 2.1)
			ci.draw_style_box(sb_crate if hp >= 2 else sb_crate2, rr)
			var dk: = Color(0.5, 0.32, 0.15)
			ci.draw_line(Vector2( - R * 0.9, - R * 0.3), Vector2(R * 0.9, - R * 0.3), dk, 2.0)
			ci.draw_line(Vector2( - R * 0.9, R * 0.35), Vector2(R * 0.9, R * 0.35), dk, 2.0)
			ci.draw_line(Vector2( - R * 0.75, R * 0.75), Vector2(R * 0.75, - R * 0.75), dk, 7.0, true)
			ci.draw_line(Vector2( - R * 0.75, R * 0.75), Vector2(R * 0.75, - R * 0.75), Color(0.88, 0.66, 0.38), 3.0, true)
			for q: Vector2 in [Vector2(-0.78, -0.78), Vector2(0.78, -0.78), Vector2(-0.78, 0.78), Vector2(0.78, 0.78)]:
				ci.draw_circle(q * R, 2.5, Color(0.35, 0.35, 0.4))
			if hp < 2:
				ci.draw_polyline(PackedVector2Array([Vector2( - R * 0.1, - R * 0.95), Vector2(R * 0.05, - R * 0.5), Vector2( - R * 0.15, - R * 0.15), Vector2(R * 0.12, R * 0.2), Vector2( - R * 0.02, R * 0.55)]), INK, 2.5, true)
