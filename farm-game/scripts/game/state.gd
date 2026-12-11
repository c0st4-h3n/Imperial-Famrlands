extends RefCounted



const D = preload("res://scripts/game/data.gd")
const N: = 32
const LO: = -14
const HI: = 46

var now: = 0.0
var res: = {}
var items: = {}
var grid: = {}
var land: = {}
var all_land: = {}
var opened: = {0: true}
var animals: Array = []
var helpers: = {}

var island: = "central"
var islands: = {}
var bridges: = {}
var plevel: = 1
var sandbox: = false
var mg_energy: = 5
var mg_energy_at: = 0.0
var mg_stats: = {}


var mg_progress: = {}
var mg_last: = {}
var _fest_other: = -1
var _fest_isl: = ""
var tips: = {}
var stash: = {}
var decrees: Array = []
var counters: = {"harvest": 0, "clear": 0, "decor": 0, "feed": 0, "built": 0, "decrees": 0, "collect": 0, "sold": 0, "taken": 0}
var next_id: = 1
var seed_v: = 7
var last_spawn: = 0.0
var tutorial: = 0
var events: Array = []
var rng: = RandomNumberGenerator.new()



func new_game(t: float, world_seed: = 7) -> void :
	now = t
	seed_v = world_seed
	rng.seed = world_seed
	res = D.START.duplicate()
	items.clear();grid.clear();animals.clear();stash.clear();decrees.clear();events.clear();helpers.clear()
	island = "central";islands.clear();bridges.clear();plevel = 1;tips.clear()
	mg_energy = D.MG_ENERGY_MAX;mg_energy_at = t;mg_stats.clear();mg_progress.clear();mg_last.clear();_fest_other = -1
	next_id = 1
	tutorial = 0
	opened = {0: true}
	for k: String in counters:
		counters[k] = 0
	last_spawn = t
	make_land()
	var c: = int(N / 2.0)
	_add("palacio", c - 2, c - 2, 0)
	_add("cabana", c - 6, c + 2, 0)
	_add("cabana", c + 4, c + 2, 0)
	_scatter_obstacles()

	decrees.append({"tpl": 0, "need": 5, "base": 0, "reward": {"moedas": 25, "madeira": 15}})
	while decrees.size() < 3:
		decrees.append(_gen_decree())
	events.clear()




func make_land() -> void :
	all_land.clear()
	var r: = RandomNumberGenerator.new()
	r.seed = seed_v * 977 + 11
	var ph: = [r.randf() * TAU, r.randf() * TAU, r.randf() * TAU]
	var c: = N / 2.0
	for x in range(LO, HI):
		for y in range(LO, HI):
			var dx: = x + 0.5 - c
			var dy: = y + 0.5 - c
			var a: = atan2(dy, dx)
			var dist: = sqrt(dx * dx + dy * dy)
			var wob: = sin(a * 3.0 + ph[0]) * 0.8 + sin(a * 5.0 + ph[1]) * 0.6 + sin(a * 9.0 + ph[2]) * 0.35
			if dist < 13.0 + wob:
				all_land[Vector2i(x, y)] = 0
			elif dist < 20.5 + wob * 0.8:
				all_land[Vector2i(x, y)] = 1 + int(fposmod(a, TAU) / TAU * D.RING1) % D.RING1
			elif dist < 27.5 + wob * 1.3:
				all_land[Vector2i(x, y)] = 1 + D.RING1 + int(fposmod(a + 0.2, TAU) / TAU * D.RING2) % D.RING2
	_refresh_land()


func _refresh_land() -> void :
	land.clear()
	for c: Vector2i in all_land:
		if opened.has(all_land[c]):
			land[c] = true


func region_count() -> int:
	return 1 + D.RING1 + D.RING2


func region_of(c: Vector2i) -> int:
	return all_land.get(c, -1)


func region_cells(region: int) -> Array:
	var out: = []
	for c: Vector2i in all_land:
		if all_land[c] == region:
			out.append(c)
	return out



func region_reachable(region: int) -> bool:
	var dirs: = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for c: Vector2i in all_land:
		if all_land[c] != region:
			continue
		for d: Vector2i in dirs:
			if land.has(c + d):
				return true
	return false


func region_cost() -> Dictionary:
	var k: int = opened.size() - 1
	var out: = {}
	for key: String in D.REGION_BASE:
		out[key] = D.REGION_BASE[key]
	for key: String in D.REGION_STEP:
		var v: int = D.REGION_STEP[key] * k
		if v > 0:
			out[key] = out.get(key, 0) + v
	return out


func open_region(region: int) -> String:
	if region <= 0 or region >= region_count() or opened.has(region):
		return "invalido"
	if not region_reachable(region):
		return "longe"
	var cost: = region_cost()
	if not can_afford(cost):
		return "falta_" + missing(cost)
	pay(cost)
	opened[region] = true
	_refresh_land()

	var cells: = region_cells(region)
	var kinds: Array = D.ISLANDS[island]["obstacles"]["start"].keys()
	var want: = int(cells.size() / 16.0)
	var tries: = 0
	var placed: = 0
	while placed < want and tries < 600:
		tries += 1
		var c: Vector2i = cells[rng.randi() % cells.size()]
		var k: String = kinds[rng.randi() % kinds.size()]
		if can_place(k, c.x, c.y, 0):
			_add(k, c.x, c.y, 0)
			placed += 1
	events.append(["opened", region])
	return ""


func _scatter_obstacles() -> void :

	var table: Dictionary = D.ISLANDS[island]["obstacles"]["start"]
	var kinds: Array = table.keys()
	var weights: Array = table.values()
	var total: = 0
	for w in weights:
		total += w
	var c: = N / 2.0
	var placed: = 0
	var tries: = 0
	while placed < 30 and tries < 4000:
		tries += 1
		var roll: = rng.randi() % total
		var k: = 0
		while roll >= weights[k]:
			roll -= weights[k]
			k += 1
		var x: = rng.randi() % N
		var y: = rng.randi() % N

		if Vector2(x + 0.5 - c, y + 0.5 - c).length() < 6.5:
			continue
		if can_place(kinds[k], x, y, 0):
			_add(kinds[k], x, y, 0)
			placed += 1



func size_of(kind: String, rot: int) -> Vector2i:
	var s: Array = D.ITEMS[kind]["size"]
	return Vector2i(s[1], s[0]) if rot % 2 == 1 else Vector2i(s[0], s[1])


func cells_of(kind: String, x: int, y: int, rot: int) -> Array:
	var s: = size_of(kind, rot)
	var out: = []
	for i in s.x:
		for j in s.y:
			out.append(Vector2i(x + i, y + j))
	return out


func can_place(kind: String, x: int, y: int, rot: int, ignore: = 0) -> bool:
	for c: Vector2i in cells_of(kind, x, y, rot):
		if not land.has(c):
			return false
		if grid.has(c) and grid[c] != ignore:
			return false
	return true


func item_at(c: Vector2i) -> int:
	return grid.get(c, 0)


func _occupy(it: Dictionary) -> void :
	for c: Vector2i in cells_of(it["kind"], it["x"], it["y"], it["rot"]):
		grid[c] = it["id"]


func _vacate(it: Dictionary) -> void :
	for c: Vector2i in cells_of(it["kind"], it["x"], it["y"], it["rot"]):
		if grid.get(c, 0) == it["id"]:
			grid.erase(c)


func _add(kind: String, x: int, y: int, rot: int) -> Dictionary:
	var it: = {"id": next_id, "kind": kind, "x": x, "y": y, "rot": rot, "job": "", "job_end": 0.0, "level": 1, "crop": "", "planted": 0.0, 
		"queue": [], "shelf": [], "q_end": 0.0, "grown": false, "since": now, "by": 0, "free_at": 0.0}
	next_id += 1
	items[it["id"]] = it
	_occupy(it)
	return it


func count(kind: String) -> int:
	var n: = 0
	for it: Dictionary in items.values():
		if it["kind"] == kind:
			n += 1
	return n


func count_built(kind: String) -> int:
	var n: = 0
	for it: Dictionary in items.values():
		if it["kind"] == kind and it["job"] != "build":
			n += 1
	return n


func palace() -> Dictionary:
	for it: Dictionary in items.values():
		if it["kind"] == "palacio":
			return it
	return {}



func era() -> int:
	var e: = 1
	for i in D.ERAS.size():
		if palace_level() >= D.ERAS[i]["from"]:
			e = i + 1
	return e


func palace_level() -> int:
	if island == "central":
		plevel = palace().get("level", 1)
	return plevel



func centre() -> Dictionary:
	for it: Dictionary in items.values():
		if it["kind"] in ["palacio", "posto"]:
			return it
	return {}




func _island_to_dict() -> Dictionary:
	var its: = []
	for it: Dictionary in items.values():
		its.append(it.duplicate(true))
	return {"items": its, "animals": animals.duplicate(true), "opened": opened.keys(), "seed": seed_v, "last_spawn": last_spawn, "rng": str(rng.state)}


func _island_from_dict(d: Dictionary) -> void :
	seed_v = int(d["seed"])

	opened = {0: true}
	for r: Variant in d.get("opened", []):
		opened[int(r)] = true
	make_land()
	items.clear();grid.clear()
	for raw: Dictionary in d["items"]:
		if not D.ITEMS.has(raw["kind"]):
			continue
		var it: = {"id": int(raw["id"]), "kind": raw["kind"], "x": int(raw["x"]), "y": int(raw["y"]), "rot": int(raw["rot"]), "job": raw["job"], 
			"job_end": float(raw["job_end"]), "level": int(raw["level"]), "crop": raw["crop"], "planted": float(raw["planted"]), 
			"queue": [], "shelf": [], "q_end": float(raw.get("q_end", 0.0)), "grown": bool(raw.get("grown", false)), 
			"since": float(raw.get("since", now)), "by": int(raw.get("by", 0)), "free_at": float(raw.get("free_at", 0.0))}
		if not D.CROPS.has(it["crop"]):
			it["crop"] = ""

		for rid: Variant in raw.get("queue", []):
			if D.RECIPES.has(rid):
				it["queue"].append(rid)
		for rid: Variant in raw.get("shelf", []):
			if D.RECIPES.has(rid):
				it["shelf"].append(rid)
		items[it["id"]] = it
		_occupy(it)
	animals.clear()
	for raw: Dictionary in d["animals"]:
		if not D.ANIMALS.has(raw["kind"]):
			continue
		animals.append({"id": int(raw["id"]), "kind": raw["kind"], "home": int(raw["home"]), "fed": float(raw["fed"])})
	last_spawn = float(d["last_spawn"])
	rng.seed = seed_v
	rng.state = int(d["rng"])



func _new_island(id: String) -> void :
	island = id
	seed_v = D.ISLANDS[id]["seed"]
	rng.seed = seed_v
	opened = {0: true}
	items.clear();grid.clear();animals.clear()
	last_spawn = now
	make_land()
	var c: = int(N / 2.0)
	_add("posto", c - 1, c - 1, 0)
	_add("cabana", c - 5, c + 2, 0)
	_scatter_obstacles()



func rule(key: String) -> float:
	return D.ISLANDS[island].get("rule", {}).get(key, 1.0)



func available(def: Dictionary) -> bool:
	return def.get("island", island) == island


func bridge_open(id: String) -> bool:
	return id == "central" or bridges.has(id)



func parent_of(id: String) -> String:
	if id == "central" or not D.ISLANDS.has(id):
		return ""
	return D.ISLANDS[id].get("from", "central")



func neighbors(of: String) -> Array:
	var out: = []
	if of != "central" and bridge_open(of):
		out.append(parent_of(of))
	for id: String in D.ISLAND_ORDER:
		if id != "central" and parent_of(id) == of and bridges.has(id):
			out.append(id)
	return out



func _ensure_island(id: String) -> void :
	if id == island or islands.has(id):
		return
	var keep: = _island_to_dict()
	var cur: = island
	_new_island(id)
	var nd: = _island_to_dict()
	nd["left"] = now
	nd["stores"] = {"silo": 0, "celeiro": 0}
	nd["visited"] = false
	islands[id] = nd
	_island_from_dict(keep)
	island = cur



func open_bridge(id: String) -> String:
	if not D.ISLANDS.has(id) or id == "central" or bridges.has(id):
		return "invalido"
	if not bridge_open(parent_of(id)):
		return "longe"
	var b: Dictionary = D.ISLANDS[id]["bridge"]
	if palace_level() < b["level"]:
		return "bloqueado"

	if res.get("chave", 0) > 0:
		res["chave"] -= 1
	elif not can_afford(b["cost"]):
		return "falta_" + missing(b["cost"])
	else:
		pay(b["cost"])
	bridges[id] = true

	_ensure_island(id)
	events.clear()
	events.append(["bridge", id])
	return ""




func peek(id: String) -> RefCounted:
	var o: RefCounted = get_script().new()
	o.now = now
	o.island = id
	o.plevel = palace_level()
	o.bridges = bridges
	o._island_from_dict(islands[id])
	return o




var last_arrival: = {}
var last_left: = ""
func travel(to: String) -> String:
	if not D.ISLANDS.has(to) or to == island:
		return "invalido"
	if not to in neighbors(island):
		return "sem_ponte"
	palace_level()
	var d: = _island_to_dict()
	d["left"] = now
	d["stores"] = {"silo": store_levels("silo"), "celeiro": store_levels("celeiro")}
	islands[island] = d
	var away: = 0.0
	var first: = not islands.has(to)
	if first:
		_new_island(to)
	else:
		first = not bool(islands[to].get("visited", true))
		away = now - float(islands[to].get("left", now))
		_island_from_dict(islands[to])
		islands.erase(to)
	last_left = island
	island = to
	events.clear()
	var before_jobs: = builders_busy()
	tick(now)
	var ripe: = 0
	var ready: = 0
	for it: Dictionary in items.values():
		if crop_stage(it) == 2:
			ripe += 1
		ready += it["shelf"].size()
	for a: Dictionary in animals:
		if animal_state(a) == "pronto":
			ready += 1
	last_arrival = {"first": first, "away": away, "obras": before_jobs - builders_busy(), "maduros": ripe, "produtos": ready}
	events.clear()
	events.append(["travel", to])
	return ""


func limit(kind: String) -> int:
	var def: Dictionary = D.ITEMS[kind]
	if not def.has("limit"):
		return -1
	return def["limit"][palace_level() - 1]



func cap(name: String) -> int:
	if name == "moedas":
		return 9999999
	if sandbox:
		return 9999

	var kind: = "silo" if name in D.SILO_ITEMS else "celeiro"
	var stores: = store_levels(kind)
	for id: String in islands:
		stores += int(islands[id].get("stores", {}).get(kind, 0))
	return D.BASE_CAP + D.CAP_PER_STORE * stores + int(bonus_add("cap"))



func store_levels(kind: String) -> int:
	var n: = 0
	for it: Dictionary in items.values():
		if it["kind"] == kind and it["job"] == "":
			n += it["level"]
	return n


func room_for(out: Dictionary) -> bool:
	for k: String in out:
		if res[k] + out[k] > cap(k):
			return false
	return true


func add_res(name: String, n: int, src: = 0) -> int:
	var before: int = res[name]
	res[name] = clampi(before + n, 0, cap(name))
	var d: int = res[name] - before
	if d != 0:
		events.append(["res", name, d, src])
	return d


func can_afford(cost: Dictionary) -> bool:
	for k: String in cost:
		if res[k] < cost[k]:
			return false
	return true


func missing(cost: Dictionary) -> String:
	for k: String in cost:
		if res[k] < cost[k]:
			return k
	return ""


func pay(cost: Dictionary) -> void :
	for k: String in cost:
		add_res(k, - cost[k])



func builders_total() -> int:
	return count_built("cabana")


func builders_busy() -> int:
	var n: = 0
	for it: Dictionary in items.values():

		if it["job"] != "" and it["by"] == 0:
			n += 1
	return n



func work_speed() -> float:
	var extra: = 0
	for it: Dictionary in items.values():
		if it["kind"] == "cabana" and it["job"] == "":
			extra += it["level"] - 1
	return max(0.6, 1.0 - D.UP_BEAVER * extra) * bonus_mul("work_speed")


func builder_free() -> bool:
	return builders_busy() < builders_total()




func buy(kind: String, x: int, y: int, rot: int) -> String:
	var def: Dictionary = D.ITEMS[kind]
	if def["cat"] == "obs" or def["cat"] == "base":
		return "invalido"
	if not available(def):
		return "outra_ilha"
	if not can_place(kind, x, y, rot):
		return "ocupado"
	var from_stash: bool = stash.get(kind, 0) > 0
	if not from_stash:
		var lim: = limit(kind)
		if lim >= 0 and count(kind) >= lim:
			return "limite"
		if not can_afford(def["cost"]):
			return "falta_" + missing(def["cost"])
		if def.get("time", 0) > 0 and not builder_free():
			return "castores"
		pay(def["cost"])
	else:
		stash[kind] -= 1
	var it: = _add(kind, x, y, rot)
	if not from_stash and def.get("time", 0) > 0:
		it["job"] = "build"
		it["job_end"] = now + def["time"] * rule("build_time") * work_speed()
	if def["cat"] == "decor":
		counters["decor"] += 1
	events.append(["placed", it["id"]])
	return ""


func move(id: int, x: int, y: int, rot: int) -> String:
	if not items.has(id):
		return "invalido"
	var it: Dictionary = items[id]
	if D.ITEMS[it["kind"]]["cat"] == "obs":
		return "invalido"
	if not can_place(it["kind"], x, y, rot, id):
		return "ocupado"
	_vacate(it)
	it["x"] = x;it["y"] = y;it["rot"] = rot
	_occupy(it)
	events.append(["moved", id])
	return ""




func price_of(name: String) -> int:
	if D.PRICE.has(name):
		return D.PRICE[name]
	if not D.RECIPES.has(name):
		return 0
	var r: Dictionary = D.RECIPES[name]
	var cost: = 0.0
	for k: String in r["in"]:
		cost += price_of(k) * r["in"][k]
	return int(round((cost * D.CRAFT_MARGIN + r["t"] / 60.0 * D.CRAFT_PER_MIN) / r["out"]))



func recipes_of(kind: String) -> Array:
	var out: = []
	for rid: String in D.RECIPE_ORDER:
		if D.RECIPES[rid]["at"] == kind:
			out.append(rid)
	return out


func is_workshop(kind: String) -> bool:
	return not recipes_of(kind).is_empty()


func slots_of(it: Dictionary) -> int:
	return D.SLOTS + it["level"] - 1


func slots_free(it: Dictionary) -> int:
	return slots_of(it) - it["queue"].size() - it["shelf"].size()



func craft_time(it: Dictionary, rid: String) -> float:
	return D.RECIPES[rid]["t"] * pow(D.UP_SPEED, it["level"] - 1)



func craft(id: int, rid: String) -> String:
	if not items.has(id) or not D.RECIPES.has(rid):
		return "invalido"
	var it: Dictionary = items[id]
	var r: Dictionary = D.RECIPES[rid]
	if it["kind"] != r["at"]:
		return "invalido"
	if it["job"] != "":
		return "em_obra"
	if it["level"] < r.get("lvl", 1):
		return "nivel_baixo"
	if slots_free(it) <= 0:
		return "fila_cheia"
	if not can_afford(r["in"]):
		return "falta_" + missing(r["in"])
	pay(r["in"])
	if it["queue"].is_empty():
		it["q_end"] = now + craft_time(it, rid)
	it["queue"].append(rid)
	events.append(["crafted", id, rid])
	return ""


func craft_left(it: Dictionary) -> float:
	return max(0.0, it["q_end"] - now) if not it["queue"].is_empty() else 0.0



func take(id: int) -> String:
	if not items.has(id):
		return "invalido"
	var it: Dictionary = items[id]
	if it["job"] != "":
		return "em_obra"
	if it["shelf"].is_empty():
		return "nada"
	var got: = 0
	while not it["shelf"].is_empty():
		var rid: String = it["shelf"][0]
		var out: = {rid: D.RECIPES[rid]["out"]}
		if not room_for(out):
			break
		add_res(rid, out[rid], id)
		it["shelf"].remove_at(0)
		got += 1
		counters["taken"] += 1
	if got == 0:
		return "cheio"
	events.append(["taken", id, got])
	return ""


func _tick_workshops() -> void :
	for it: Dictionary in items.values():

		while not it["queue"].is_empty() and it["q_end"] <= now:
			var rid: String = it["queue"].pop_front()
			it["shelf"].append(rid)
			events.append(["made", it["id"], rid])
			if not it["queue"].is_empty():
				it["q_end"] += craft_time(it, it["queue"][0])



func sell(name: String, n: int) -> String:
	if price_of(name) <= 0 or n <= 0:
		return "invalido"
	if count_built("banca") < 1:
		return "sem_banca"
	if res[name] < n:
		return "falta_" + name
	add_res(name, - n)
	add_res("moedas", n * price_of(name))
	counters["sold"] += 1
	events.append(["sold", name, n])
	return ""



func buy_price(name: String) -> int:
	return price_of(name) * D.BUY_MARKUP


func buy_res(name: String, n: int) -> String:
	if not name in D.BUY_ITEMS or n <= 0:
		return "invalido"
	if count_built("banca") < 1:
		return "sem_banca"
	if res["moedas"] < n * buy_price(name):
		return "falta_moedas"
	if res[name] + n > cap(name):
		return "cheio"
	add_res("moedas", - n * buy_price(name))
	add_res(name, n)
	events.append(["bought", name, n])
	return ""


func refund_of(kind: String) -> Dictionary:
	var out: = {}
	var cost: Dictionary = D.ITEMS[kind].get("cost", {})
	for k: String in cost:
		var v: = int(cost[k] * D.REFUND)
		if v > 0:
			out[k] = v
	return out



func demolish(id: int) -> String:
	if not items.has(id):
		return "invalido"
	var it: Dictionary = items[id]
	if D.ITEMS[it["kind"]]["cat"] != "build" or it["kind"] in ["cabana", "posto"]:
		return "invalido"
	if not animals_in(id).is_empty():
		return "tem_bichos"
	_vacate(it)
	items.erase(id)
	events.append(["removed", id, it["kind"], it["x"], it["y"]])
	var back: = refund_of(it["kind"])
	for k: String in back:
		add_res(k, back[k], id)
	return ""


func stash_item(id: int) -> String:
	if not items.has(id):
		return "invalido"
	var it: Dictionary = items[id]
	if D.ITEMS[it["kind"]]["cat"] != "decor":
		return "invalido"
	_vacate(it)
	items.erase(id)
	stash[it["kind"]] = stash.get(it["kind"], 0) + 1
	events.append(["removed", id, it["kind"], it["x"], it["y"]])
	return ""


func clear(id: int) -> String:
	if not items.has(id):
		return "invalido"
	var it: Dictionary = items[id]
	var def: Dictionary = D.ITEMS[it["kind"]]
	if def["cat"] != "obs" or it["job"] != "":
		return "invalido"
	if not can_afford(def["cost"]):
		return "falta_" + missing(def["cost"])
	if not builder_free():
		return "castores"
	pay(def["cost"])
	it["job"] = "clear"
	it["job_end"] = now + def["time"] * work_speed()
	events.append(["job", id])
	return ""


func upgrade_palace() -> String:
	var p: = palace()
	if p.is_empty():
		return "invalido"
	if p["job"] != "":
		return "invalido"
	if p["level"] >= D.PALACE.size():
		return "maximo"
	var up: Dictionary = D.PALACE[p["level"]]
	if not can_afford(up["cost"]):
		return "falta_" + missing(up["cost"])
	if not builder_free():
		return "castores"
	pay(up["cost"])
	p["job"] = "upgrade"
	p["job_end"] = now + up["time"]
	events.append(["job", p["id"]])
	return ""



func _tick_jobs() -> void :
	for id: int in items.keys():
		var it: Dictionary = items[id]
		if it["job"] == "" or it["job_end"] > now:
			continue
		match it["job"]:
			"build":
				it["job"] = ""
				it["since"] = it["job_end"]
				counters["built"] += 1
				events.append(["built", id])
			"upgrade":
				it["job"] = ""
				it["since"] = it["job_end"]
				it["level"] += 1
				events.append(["levelup", id, it["level"]])
			"clear":
				var def: Dictionary = D.ITEMS[it["kind"]]
				_vacate(it)
				items.erase(id)
				counters["clear"] += 1
				events.append(["removed", id, it["kind"], it["x"], it["y"]])
				for k: String in def["yield"]:
					add_res(k, def["yield"][k], id)



func _assign_auto() -> bool:
	var more: = false
	for cab: Dictionary in items.values():
		if not D.ITEMS[cab["kind"]].has("auto") or cab["job"] != "":
			continue
		var busy: = false
		for it: Dictionary in items.values():
			if it["by"] == cab["id"]:
				busy = true
		if busy:
			continue

		var best: = {}
		var best_d: = 1000000000.0
		for it: Dictionary in items.values():
			if D.ITEMS[it["kind"]]["cat"] != "obs" or it["job"] != "":
				continue
			var d: float = Vector2(it["x"] - cab["x"], it["y"] - cab["y"]).length()
			if d < best_d:
				best_d = d
				best = it
		if best.is_empty():
			continue
		var start: float = clamp(cab["free_at"], cab["since"], now) if cab["free_at"] > 0.0 else now
		var dur: float = D.ITEMS[best["kind"]]["time"] * D.ITEMS[cab["kind"]]["auto"]["slow"] / (1.0 + D.UP_MAKES * (cab["level"] - 1))
		best["job"] = "clear"
		best["by"] = cab["id"]
		best["job_end"] = start + dur
		cab["free_at"] = best["job_end"]
		events.append(["job", best["id"]])
		if best["job_end"] <= now:
			more = true
	return more




func makes_ready(it: Dictionary) -> int:
	var mk: Dictionary = D.ITEMS[it["kind"]].get("makes", {})
	if mk.is_empty() or it["job"] != "":
		return 0
	var mul: float = 1.0 + D.UP_MAKES * (it["level"] - 1)
	return int(min(mk["hold"] * mul, floor((now - it["since"]) / mk["every"]) * mk["n"] * mul))


func collect_made(id: int) -> String:
	if not items.has(id) or not D.ITEMS[items[id]["kind"]].has("makes"):
		return "invalido"
	var it: Dictionary = items[id]
	if it["job"] != "":
		return "em_obra"
	var n: = makes_ready(it)
	if n <= 0:
		return "nada"
	var r: String = D.ITEMS[it["kind"]]["makes"]["res"]
	var got: = add_res(r, n, id)
	if got <= 0:
		return "cheio"
	it["since"] = now
	counters["collect"] += 1
	events.append(["collected", id])
	return ""



func unlock_level(kind: String) -> int:
	var lim: Array = D.ITEMS[kind].get("limit", [1])
	for i in lim.size():
		if lim[i] > 0:
			return i + 1
	return 1


func up_palace(kind: String, level: int) -> int:
	return min(D.PALACE.size(), max(unlock_level(kind) + level - 1, D.UP_PALACE[level - 1]))


func up_cost(kind: String, level: int) -> Dictionary:
	var out: = {}
	var base: Dictionary = D.ITEMS[kind]["cost"]
	for k: String in base:
		out[k] = int(ceil(base[k] * D.UP_COST[level - 2]))
	return out


func up_time(kind: String, level: int) -> float:
	return max(30.0, D.ITEMS[kind].get("time", 0) * D.UP_TIME[level - 2]) * work_speed()



func upgrade(id: int) -> String:
	if not items.has(id):
		return "invalido"
	var it: Dictionary = items[id]
	if not it["kind"] in D.UPGRADABLE or it["job"] != "":
		return "invalido"
	if it["level"] >= D.UP_MAX:
		return "limite"
	var to: int = it["level"] + 1
	if palace_level() < up_palace(it["kind"], to):
		return "bloqueado"
	var cost: = up_cost(it["kind"], to)
	if not can_afford(cost):
		return "falta_" + missing(cost)
	if not builder_free():
		return "castores"
	pay(cost)
	it["job"] = "upgrade"
	it["job_end"] = now + up_time(it["kind"], to)
	events.append(["job", id])
	return ""

func tick(t: float) -> void :
	now = t

	var emax: = mg_energy_max()
	if mg_energy >= emax:
		mg_energy_at = now
	else:
		var gain: = int((now - mg_energy_at) / D.MG_ENERGY_EVERY)
		if gain > 0:
			mg_energy = min(emax, mg_energy + gain)
			mg_energy_at += gain * D.MG_ENERGY_EVERY
	_tick_jobs()

	var guard_auto: = 0
	while _assign_auto() and guard_auto < 60:
		guard_auto += 1
		_tick_jobs()
	if sandbox:
		for k: String in D.RES:
			res[k] = max(res[k], 99999 if k == "moedas" else 2000)

	if bonus_add("auto_collect") > 0.0:
		var homes: = {}
		for a: Dictionary in animals:
			if animal_state(a) == "pronto":
				homes[a["home"]] = true
		for h: int in homes:
			collect(h)
	_tick_workshops()


	var every: float = D.SPAWN_EVERY * (0.6 if era() >= 2 else 1.0)
	var guard: = 0
	while now - last_spawn >= every and guard < 12:
		last_spawn += every
		guard += 1
		_spawn_obstacle()
	if now - last_spawn >= every:
		last_spawn = now


func _spawn_obstacle() -> void :
	var n: = 0
	for it: Dictionary in items.values():
		if D.ITEMS[it["kind"]]["cat"] == "obs":
			n += 1
	if n >= D.MAX_OBSTACLES:
		return
	var obs: Dictionary = D.ISLANDS[island]["obstacles"]
	var kinds: Array = obs["spawn"]
	if era() >= 2 and obs.has("spawn_vila"):

		kinds = obs["spawn_vila"]
	for i in 30:
		var k: String = kinds[rng.randi() % kinds.size()]
		var x: = rng.randi_range(LO, HI - 1)
		var y: = rng.randi_range(LO, HI - 1)
		if can_place(k, x, y, 0):
			var it: = _add(k, x, y, 0)
			events.append(["placed", it["id"]])
			return




func crop_time(it: Dictionary) -> float:
	var c: Dictionary = D.CROPS[it["crop"]]
	return (c["regrow"] if it["grown"] and c.get("perennial", false) else c["t"]) * rule("crop_time") * bonus_mul("crop_speed")


func crop_stage(it: Dictionary) -> int:
	if it["crop"] == "":
		return -1
	var f: float = (now - it["planted"]) / crop_time(it)
	if f >= 1.0:
		return 2

	if it["grown"]:
		return 1
	return 1 if f >= 0.4 else 0


func crop_left(it: Dictionary) -> float:
	if it["crop"] == "":
		return 0.0
	return max(0.0, it["planted"] + crop_time(it) - now)


func plant(id: int, crop: String) -> String:
	if not items.has(id) or not D.CROPS.has(crop):
		return "invalido"
	var it: Dictionary = items[id]
	if it["kind"] != "canteiro" or it["job"] != "" or it["crop"] != "":
		return "invalido"
	var c: Dictionary = D.CROPS[crop]
	if not available(c):
		return "outra_ilha"
	if c["level"] > palace_level():
		return "bloqueado"
	if res["moedas"] < c["seed"]:
		return "falta_moedas"
	add_res("moedas", - c["seed"])
	it["crop"] = crop
	it["planted"] = now
	it["grown"] = false
	events.append(["planted", id])
	return ""


func harvest(id: int) -> String:
	if not items.has(id):
		return "invalido"
	var it: Dictionary = items[id]
	if it["job"] != "":
		return "em_obra"
	if crop_stage(it) != 2:
		return "verde"
	var out: = crop_out(it)
	if not room_for(out):
		return "cheio"
	for k: String in out:
		add_res(k, out[k], id)
	if D.CROPS[it["crop"]].get("perennial", false):

		it["planted"] = now
		it["grown"] = true
	else:
		it["crop"] = ""
		it["planted"] = 0.0
	counters["harvest"] += 1
	events.append(["harvested", id])
	return ""



func crop_out(it: Dictionary) -> Dictionary:
	var out: = {}
	var base: Dictionary = D.CROPS[it["crop"]]["out"]
	for k: String in base:
		out[k] = int(ceil(base[k] * (1.0 + D.UP_YIELD * (it["level"] - 1))))
	return out



func uproot(id: int) -> String:
	if not items.has(id) or items[id]["crop"] == "":
		return "invalido"
	items[id]["crop"] = ""
	items[id]["planted"] = 0.0
	items[id]["grown"] = false
	events.append(["uprooted", id])
	return ""



func animals_in(home: int) -> Array:
	var out: = []
	for a: Dictionary in animals:
		if a["home"] == home:
			out.append(a)
	return out


func animal_state(a: Dictionary) -> String:
	if a["fed"] <= 0.0:
		return "fome"
	return "pronto" if now >= a["fed"] + animal_time(a["kind"], a["home"]) else "produzindo"



func animal_time(kind: String, home: = 0) -> float:
	var t: float = D.ANIMALS[kind]["t"] * bonus_mul("animal_speed") * rule("animal_time")
	if items.has(home):
		t *= pow(D.UP_SPEED, items[home]["level"] - 1)
	return t



func house_cap(home: int) -> int:
	var it: Dictionary = items[home]
	for k: String in D.ANIMALS:
		if D.ANIMALS[k]["home"] == it["kind"]:
			return D.ANIMALS[k]["cap"] + D.UP_HOUSE_CAP * (it["level"] - 1)
	return 0



func bonus_mul(key: String) -> float:
	var m: = 1.0
	for h: String in helpers:
		m *= D.HELPERS[h]["effect"].get(key, 1.0)
	return m


func bonus_add(key: String) -> float:
	var v: = 0.0
	for h: String in helpers:
		v += D.HELPERS[h]["effect"].get(key, 0.0)
	return v


func buy_helper(kind: String) -> String:
	if not D.HELPERS.has(kind):
		return "invalido"
	var def: Dictionary = D.HELPERS[kind]
	if helpers.has(kind):
		return "limite"
	if def["level"] > palace_level():
		return "bloqueado"
	if not can_afford(def["cost"]):
		return "falta_" + missing(def["cost"])
	pay(def["cost"])
	helpers[kind] = true
	events.append(["helper", kind])
	return ""


func buy_animal(kind: String) -> String:
	var def: Dictionary = D.ANIMALS[kind]
	var home: = 0
	for it: Dictionary in items.values():
		if it["kind"] == def["home"] and it["job"] == "" and animals_in(it["id"]).size() < house_cap(it["id"]):
			home = it["id"]
			break
	if home == 0:
		return "sem_casa"
	if not can_afford(def["cost"]):
		return "falta_" + missing(def["cost"])
	pay(def["cost"])
	var a: = {"id": next_id, "kind": kind, "home": home, "fed": 0.0}
	next_id += 1
	animals.append(a)
	events.append(["animal", a["id"]])
	return ""


func house_status(home: int) -> Dictionary:
	var s: = {"fome": 0, "produzindo": 0, "pronto": 0, "left": 0.0}
	for a: Dictionary in animals_in(home):
		var st: = animal_state(a)
		s[st] += 1
		if st == "produzindo":
			var left: float = a["fed"] + animal_time(a["kind"], a["home"]) - now
			s["left"] = left if s["left"] == 0.0 else min(s["left"], left)
	return s


func feed(home: int) -> String:
	if items.has(home) and items[home]["job"] != "":
		return "em_obra"
	var fed: = 0
	var lack: = ""
	for a: Dictionary in animals_in(home):
		if animal_state(a) != "fome":
			continue
		var f: Dictionary = D.ANIMALS[a["kind"]]["feed"]
		if not can_afford(f):
			lack = missing(f)
			break
		pay(f)
		a["fed"] = now
		fed += 1
		counters["feed"] += 1
	if fed > 0:
		events.append(["fed", home, fed])
		return ""
	return "falta_" + lack if lack != "" else "nada"


func collect(home: int) -> String:
	if items.has(home) and items[home]["job"] != "":
		return "em_obra"
	var got: = 0
	var full: = false
	for a: Dictionary in animals_in(home):
		if animal_state(a) != "pronto":
			continue
		var out: Dictionary = D.ANIMALS[a["kind"]]["out"]
		if not room_for(out):
			full = true
			break
		for k: String in out:
			add_res(k, out[k], home)
		a["fed"] = 0.0
		got += 1
		counters["collect"] += 1
	if got > 0:
		events.append(["collected", home, got])
		return ""
	return "cheio" if full else "nada"



func _gen_decree() -> Dictionary:
	var lvl: = palace_level()
	var pool: = []
	for i in D.DECREES.size():
		var t: Dictionary = D.DECREES[i]
		if t["level"] > lvl:
			continue

		if t.has("needs") and count_built(t["needs"]) < 1:
			continue
		var dup: = false
		for other: Dictionary in decrees:
			if other["tpl"] == i:
				dup = true
		if not dup:
			pool.append(i)
	var pick: int = pool[rng.randi() % pool.size()]
	var tpl: Dictionary = D.DECREES[pick]


	var n: int = 0
	if tpl["level"] <= 3:
		n = int(tpl["n"][min(lvl - 1, 2)] * (1.0 + 0.5 * max(0, lvl - 3)))
	else:
		n = tpl["n"][clamp(lvl - 4, 0, 2)]
	var d: = {"tpl": pick, "need": n, "base": 0, "reward": {}}
	if tpl["type"] == "deliver":
		var unit: float = D.VALUE[tpl["item"]] if D.VALUE.has(tpl["item"]) else price_of(tpl["item"]) * 1.3
		d["reward"] = {"moedas": int(unit * n * 1.6) + 10}
	else:
		d["base"] = counters[tpl["key"]]
		d["reward"] = {"moedas": 20 + n * 6}


	if rng.randi() % 3 == 0:
		d["reward"]["pedra"] = 6 + lvl * 8
	else:
		d["reward"]["madeira"] = 12 + lvl * 12
	return d


func decree_text(d: Dictionary) -> String:
	return D.DECREES[d["tpl"]]["text"] %d["need"]


func decree_have(d: Dictionary) -> int:
	var tpl: Dictionary = D.DECREES[d["tpl"]]
	if tpl["type"] == "deliver":
		return min(res[tpl["item"]], d["need"])
	return min(counters[tpl["key"]] - d["base"], d["need"])


func decree_done(d: Dictionary) -> bool:
	return decree_have(d) >= d["need"]


func claim(i: int) -> String:
	if i < 0 or i >= decrees.size():
		return "invalido"
	var d: Dictionary = decrees[i]
	if not decree_done(d):
		return "incompleto"
	var tpl: Dictionary = D.DECREES[d["tpl"]]
	if tpl["type"] == "deliver":
		add_res(tpl["item"], - d["need"])
	for k: String in d["reward"]:
		add_res(k, d["reward"][k])
	decrees[i] = {"tpl": -1}
	decrees[i] = _gen_decree()
	counters["decrees"] += 1
	events.append(["decree", i])
	return ""



func to_dict() -> Dictionary:

	var d: = _island_to_dict()
	d.merge({"v": 1, "now": now, "res": res.duplicate(), "stash": stash.duplicate(), 
		"decrees": decrees.duplicate(true), "counters": counters.duplicate(), "next_id": next_id, 
		"tutorial": tutorial, "helpers": helpers.keys(), 
		"island": island, "islands": islands.duplicate(true), "bridges": bridges.keys(), "plevel": palace_level(), "tips": tips.keys(), 
		"mg_energy": mg_energy, "mg_energy_at": mg_energy_at, "mg_stats": mg_stats.duplicate(true), 
		"mg_progress": mg_progress.duplicate(true)})
	return d


func from_dict(d: Dictionary) -> bool:
	if int(d.get("v", 0)) != 1:
		return false
	now = d["now"]
	res = {}
	for k: String in D.RES:
		res[k] = int(d["res"].get(k, 0))
	_island_from_dict(d)

	island = d.get("island", "central")
	if not D.ISLANDS.has(island):
		island = "central"
	islands.clear()
	var saved: Dictionary = d.get("islands", {})
	for id: String in saved:
		if D.ISLANDS.has(id) and id != island:
			islands[id] = saved[id]
	bridges.clear()
	for b: Variant in d.get("bridges", []):
		if D.ISLANDS.has(b):
			bridges[b] = true
	plevel = int(d.get("plevel", 1))
	mg_energy = int(d.get("mg_energy", D.MG_ENERGY_MAX))
	mg_energy_at = float(d.get("mg_energy_at", now))
	mg_stats = {}
	var ms: Dictionary = d.get("mg_stats", {})
	for k: String in ms:
		mg_stats[k] = {"plays": int(ms[k].get("plays", 0)), "wins": int(ms[k].get("wins", 0)), "best": int(ms[k].get("best", 0))}
	_fest_other = -1
	mg_last = {}
	mg_progress_from(d.get("mg_progress", {}))
	tips.clear()
	for tp: Variant in d.get("tips", []):
		tips[str(tp)] = true
	helpers.clear()
	for h: Variant in d.get("helpers", []):
		if D.HELPERS.has(h):
			helpers[h] = true
	stash = {}
	for k: String in d["stash"]:
		stash[k] = int(d["stash"][k])
	decrees.clear()
	for raw: Dictionary in d["decrees"]:
		var rw: = {}
		for k: String in raw["reward"]:
			rw[k] = int(raw["reward"][k])
		decrees.append({"tpl": int(raw["tpl"]), "need": int(raw["need"]), "base": int(raw["base"]), "reward": rw})
	for k: String in counters:
		counters[k] = int(d["counters"].get(k, 0))
	next_id = int(d["next_id"])
	tutorial = int(d["tutorial"])
	palace_level()
	events.clear()
	return true



func offline_report(t: float) -> Dictionary:
	var before_jobs: = builders_busy()
	var away: = t - now
	tick(t)
	var ripe: = 0
	for it: Dictionary in items.values():
		if crop_stage(it) == 2:
			ripe += 1
	var ready: = 0
	for a: Dictionary in animals:
		if animal_state(a) == "pronto":
			ready += 1
	for it: Dictionary in items.values():
		ready += it["shelf"].size()
	return {"away": away, "obras": before_jobs - builders_busy(), "maduros": ripe, "produtos": ready}





func mg_can(info: Dictionary, open_all: = false) -> String:
	if not open_all and count_built("festival") < 1 and island == "central":
		return "sem_festival"
	if not open_all and palace_level() < info.get("level", 1):
		return "bloqueado"
	if not open_all and info.get("island", "") != "" and info["island"] != island:
		return "outra_ilha"
	var cost: Dictionary = info.get("cost", {})
	if mg_energy < cost.get("energia", 0):
		return "sem_energia"
	var res_cost: = cost.duplicate()
	res_cost.erase("energia")
	if not can_afford(res_cost):
		return "falta_" + missing(res_cost)
	return ""


func mg_start(id: String, info: Dictionary, open_all: = false) -> String:
	var err: = mg_can(info, open_all)
	if err != "":
		return err
	var cost: Dictionary = info.get("cost", {}).duplicate()
	if cost.has("energia"):
		if mg_energy >= mg_energy_max():
			mg_energy_at = now
		mg_energy -= cost["energia"]
		cost.erase("energia")
	pay(cost)
	var s: Dictionary = mg_stats.get(id, {"plays": 0, "wins": 0, "best": 0})
	s["plays"] += 1
	mg_stats[id] = s
	events.append(["mg_start", id])
	return ""






func mg_finish(id: String, result: Dictionary, featured: = false) -> Dictionary:
	var got: = {}
	var s: Dictionary = mg_stats.get(id, {"plays": 1, "wins": 0, "best": 0})
	if result.get("win", false):
		s["wins"] += 1
	s["best"] = max(s["best"], int(result.get("score", 0)))
	mg_stats[id] = s
	var rw: Dictionary = result.get("rewards", {})
	for k: String in rw:
		if not k in D.RES:
			continue
		var n: int = int(rw[k]) * (2 if featured else 1)
		var added: = add_res(k, n)
		if added > 0:
			got[k] = added
	_mg_apply_progress(id, result)
	events.append(["mg_done", id, got])
	return got


func mg_energy_left() -> float:
	if mg_energy >= mg_energy_max():
		return 0.0
	return max(0.0, mg_energy_at + D.MG_ENERGY_EVERY - now)



const MG_TICKETS_STAR: = 2
const MG_TICKETS_WIN: = 1
const MG_TICKETS_RECORD: = 1
const MG_TICKETS_GAME_MAX: = 10

const MG_COIN_PACKS: = [
	{"id": "punhado", "name": "Punhado", "n": 1, "price": 400}, 
	{"id": "saquinho", "name": "Saquinho", "n": 5, "price": 1800}, 
	{"id": "bau", "name": "Baú", "n": 12, "price": 4000}, 
]


const MG_IAP_PACKS: = [
	{"id": "iap_sacola", "name": "Sacola de fichas", "n": 25, "price": "R$ 4,90"}, 
	{"id": "iap_carroca", "name": "Carroça de fichas", "n": 80, "price": "R$ 12,90"}, 
	{"id": "iap_celeiro", "name": "Celeiro de fichas", "n": 250, "price": "R$ 29,90"}, 
]


static func mg_blank() -> Dictionary:
	return {"stars": {}, "best": {}, "tickets": 0, "unlocked": [], "equip": {}, "meta": {}}



func mg_prog(id: String) -> Dictionary:
	if not mg_progress.has(id):
		mg_progress[id] = mg_blank()
		# progresso nascido nesta versão não tem estrela antiga para converter
		mg_progress[id]["meta"]["migrated5"] = true
		_prog6().ensure(id, mg_progress[id])
	return mg_progress[id]


func mg_tickets(id: String) -> int:
	return int(mg_progress.get(id, {}).get("tickets", 0))


func mg_stars(id: String, lvl: int) -> int:
	return int(mg_progress.get(id, {}).get("stars", {}).get(str(lvl), 0))


func mg_stars_total(id: String) -> int:
	var n: = 0
	for k: String in mg_progress.get(id, {}).get("stars", {}):
		n += int(mg_progress[id]["stars"][k])
	return n


func mg_inv(id: String, item: String) -> int:
	return int(mg_progress.get(id, {}).get("meta", {}).get("inv", {}).get(item, 0))


func _mg_apply_progress(id: String, result: Dictionary) -> void :
	var p: = mg_prog(id)
	var win: bool = result.get("win", false)
	var lvl: = int(result.get("level", 0))
	var last: = {"level": lvl, "stars": 0, "old_stars": 0, "new_stars": 0, "record": false, "tickets": 0, "total": 0}
	var t: = 0
	if lvl > 0:
		var key: = str(lvl)
		var ns: = clampi(int(result.get("stars", 1 if win else 0)), 0, 3)
		if not win:
			ns = 0
		var old: = int(p["stars"].get(key, 0))
		last["stars"] = ns
		last["old_stars"] = old
		if ns > old:
			p["stars"][key] = ns
			last["new_stars"] = ns - old
			t += (ns - old) * MG_TICKETS_STAR
		var sc: = int(result.get("score", 0))
		if sc > int(p["best"].get(key, 0)):
			if p["best"].has(key) and win:
				last["record"] = true
				t += MG_TICKETS_RECORD
			p["best"][key] = sc
	if win:
		t += MG_TICKETS_WIN
	t += clampi(int(result.get("tickets", 0)), 0, MG_TICKETS_GAME_MAX)
	p["tickets"] = int(p["tickets"]) + t
	last["tickets"] = t

	var used: Dictionary = result.get("used", {})
	if not used.is_empty():
		var inv: Dictionary = p["meta"].get("inv", {})
		for k: String in used:
			inv[k] = maxi(0, int(inv.get(k, 0)) - int(used[k]))
			if inv[k] == 0:
				inv.erase(k)
		p["meta"]["inv"] = inv
	var pm: Dictionary = result.get("progress_meta", {})
	for k: String in pm:
		if k != "inv":
			p["meta"][k] = pm[k]
	last["total"] = int(p["tickets"])
	mg_last = last



func mg_buy_tickets_with_coins(id: String, pack: Variant) -> String:
	var pk: = {}
	for i in MG_COIN_PACKS.size():
		if (pack is int and i == pack) or (pack is String and MG_COIN_PACKS[i]["id"] == pack):
			pk = MG_COIN_PACKS[i]
	if pk.is_empty():
		return "nada"
	var cost: = {"moedas": int(pk["price"])}
	if not can_afford(cost):
		return "falta_moedas"
	pay(cost)
	var p: = mg_prog(id)
	p["tickets"] = int(p["tickets"]) + int(pk["n"])
	events.append(["mg_tickets", id, int(pk["n"])])
	return ""



func mg_iap_credit(id: String, pack_id: String) -> String:
	for pk: Dictionary in MG_IAP_PACKS:
		if pk["id"] == pack_id:
			var p: = mg_prog(id)
			p["tickets"] = int(p["tickets"]) + int(pk["n"])
			events.append(["mg_tickets", id, int(pk["n"])])
			return ""
	return "nada"




func mg_shop_buy(id: String, item_id: String, shop: Array = []) -> String:
	if shop.is_empty():
		shop = load("res://scripts/minigames/registry.gd").shop(id)
	var item: = {}
	for it: Dictionary in shop:
		if it["id"] == item_id:
			item = it
	if item.is_empty():
		return "nada"
	var p: = mg_prog(id)
	var kind: String = item.get("kind", "perm")
	if kind == "upgrade":
		if mg_up_price(id, item_id, shop) < 0:
			return "ja_tem"
		return "" if mg_buy_upgrade(id, item_id, shop) else "sem_fichas"
	if kind != "boost" and item_id in p["unlocked"]:
		return "ja_tem"
	var price: = int(item.get("price", 0))
	if int(p["tickets"]) < price:
		return "sem_fichas"
	p["tickets"] = int(p["tickets"]) - price
	if kind == "boost":
		var inv: Dictionary = p["meta"].get("inv", {})
		inv[item_id] = int(inv.get(item_id, 0)) + int(item.get("n", 1))
		p["meta"]["inv"] = inv
	else:
		p["unlocked"].append(item_id)
		if kind == "skin":
			p["equip"][String(item.get("slot", "skin"))] = item_id
		if String(item.get("slot", "")) == "heroi":
			# Fase 6: o herói comprado entra na tela de Heróis já escolhido
			var hs: Dictionary = mg_p6(id)["heroes"]
			var e: Dictionary = hs.get(item_id, {"lv": 0, "cards": 0})
			e["lv"] = maxi(1, int(e.get("lv", 0)))
			hs[item_id] = e
			mg_p6(id)["hero_sel"] = item_id
	events.append(["mg_buy", id, item_id])
	return ""



func mg_equip(id: String, slot: String, item: String) -> String:
	var p: = mg_prog(id)
	if item == "":
		p["equip"].erase(slot)
		return ""
	if not item in p["unlocked"]:
		return "bloqueado"
	p["equip"][slot] = item
	if slot == "heroi" and mg_hero_lv(id, item) >= 1:
		mg_p6(id)["hero_sel"] = item
	return ""




func mg_progress_from(raw: Variant) -> void :
	mg_progress = {}
	if raw is Dictionary:
		for id: Variant in raw:
			var src: Variant = raw[id]
			if not src is Dictionary:
				continue
			var p: = mg_blank()
			for k: Variant in src.get("stars", {}):
				var v: = clampi(int(src["stars"][k]), 0, 3)
				if int(str(k)) > 0 and v > 0:
					p["stars"][str(int(str(k)))] = v
			for k: Variant in src.get("best", {}):
				if int(str(k)) > 0:
					p["best"][str(int(str(k)))] = int(src["best"][k])
			p["tickets"] = maxi(0, int(src.get("tickets", 0)))
			for u: Variant in src.get("unlocked", []):
				if not str(u) in p["unlocked"]:
					p["unlocked"].append(str(u))
			var eq: Variant = src.get("equip", {})
			if eq is Dictionary:
				for k: Variant in eq:
					if str(eq[k]) in p["unlocked"]:
						p["equip"][str(k)] = str(eq[k])
			var meta: Variant = src.get("meta", {})
			if meta is Dictionary:
				p["meta"] = (meta as Dictionary).duplicate(true)
				var inv: Variant = p["meta"].get("inv", {})
				var clean: = {}
				if inv is Dictionary:
					for k: Variant in inv:
						if int(inv[k]) > 0:
							clean[str(k)] = int(inv[k])
				p["meta"]["inv"] = clean
			mg_progress[str(id)] = p
	var cw: = int(mg_stats.get("combo", {}).get("wins", 0))
	if cw > 0 and mg_stars_total("combo") == 0:
		if not mg_progress.has("combo"):
			mg_progress["combo"] = mg_blank()
		var p: Dictionary = mg_progress["combo"]
		for i in range(1, mini(cw, 60) + 1):
			p["stars"][str(i)] = 1
	mg_migrate5()
	for id: String in mg_progress:
		_prog6().ensure(id, mg_progress[id])




# ============================================================================
# Fase 5: partidas sorteadas, Pimenta, melhorias, coleção, missões, recorde e
# desafio do dia. Tudo mora em mg_progress[id]["meta"] (chaves do contrato:
# up, col, best_run, pimenta_max, missions, daily, migrated5; extra desta
# moldura: pimenta_sel = última Pimenta escolhida no balcão).
# ============================================================================

const MG_PIMENTA_MAX: = 5
const MG_PIMENTA_MULT: = [1.0, 1.25, 1.5, 1.75, 2.0, 2.5]
const MG_TICKETS_COL: = 2
const MG_DAILY_TICKETS: = 5
const MG_DAILY_COINS: = 150
const MG_MIGRATE_PER_STAR: = 2


# Converte as estrelas da versão com fases em fichas (2 por estrela), uma vez
# por jogo. Compras antigas (unlocked/equip/inv) ficam como estão.
func mg_migrate5() -> void :
	for id: String in mg_progress:
		var p: Dictionary = mg_progress[id]
		if bool(p["meta"].get("migrated5", false)):
			continue
		var n: = 0
		for k: String in p["stars"]:
			n += int(p["stars"][k])
		p["tickets"] = int(p["tickets"]) + n * MG_MIGRATE_PER_STAR
		p["meta"]["migrated5"] = true


# Dia local (data do aparelho), usado por missões e desafio do dia.
func mg_day(t: = -1.0) -> int:
	var when: = now if t < 0.0 else t
	var bias: = int(Time.get_time_zone_from_system().get("bias", 0))
	return int(floor((when + bias * 60.0) / 86400.0))


func mg_meta(id: String) -> Dictionary:
	return mg_prog(id)["meta"]


func mg_up_level(id: String, item: String) -> int:
	var up: Variant = mg_progress.get(id, {}).get("meta", {}).get("up", {})
	return int(up.get(item, 0)) if up is Dictionary else 0


# Preço do próximo nível da melhoria em fichas; -1 = já está no máximo (ou não existe).
func mg_up_price(id: String, item: String, shop: Array = []) -> int:
	var it: = _mg_item(id, item, shop)
	if String(it.get("kind", "")) != "upgrade":
		return -1
	var prices: Array = it.get("prices", [])
	var lv: = mg_up_level(id, item)
	return int(prices[lv]) if lv < prices.size() else -1


func mg_buy_upgrade(id: String, item: String, shop: Array = []) -> bool:
	var price: = mg_up_price(id, item, shop)
	if price < 0 or mg_tickets(id) < price:
		return false
	var p: = mg_prog(id)
	p["tickets"] = int(p["tickets"]) - price
	var up: Dictionary = p["meta"].get("up", {})
	up[item] = mg_up_level(id, item) + 1
	p["meta"]["up"] = up
	events.append(["mg_up", id, item, int(up[item])])
	return true


func _mg_item(id: String, item: String, shop: Array) -> Dictionary:
	if shop.is_empty():
		shop = load("res://scripts/minigames/registry.gd").shop(id)
	for it: Dictionary in shop:
		if String(it.get("id", "")) == item:
			return it
	return {}


func mg_pimenta_max(id: String) -> int:
	return clampi(int(mg_progress.get(id, {}).get("meta", {}).get("pimenta_max", 0)), 0, MG_PIMENTA_MAX)


func mg_pimenta_sel(id: String) -> int:
	return clampi(int(mg_progress.get(id, {}).get("meta", {}).get("pimenta_sel", 0)), 0, mg_pimenta_max(id))


func mg_set_pimenta(id: String, p: int) -> void :
	mg_meta(id)["pimenta_sel"] = clampi(p, 0, mg_pimenta_max(id))


static func mg_pimenta_mult(p: int) -> float:
	return MG_PIMENTA_MULT[clampi(p, 0, MG_PIMENTA_MAX)]


func mg_best_run(id: String) -> Dictionary:
	var b: Variant = mg_progress.get(id, {}).get("meta", {}).get("best_run", {})
	return b if b is Dictionary else {}


func mg_daily_seed(id: String, day: int) -> int:
	return absi(hash("desafio|%s|%d" % [id, day])) % 2147483647


func mg_daily_won(id: String) -> bool:
	var d: Variant = mg_progress.get(id, {}).get("meta", {}).get("daily", {})
	return d is Dictionary and int(d.get("day", -1)) == mg_day() and bool(d.get("won", false))


# Monta a partida: semente, Pimenta, melhorias. Também entrega o Kit de Partida
# (consumível grátis que volta se não for usado; veja mg_run_finish).
func mg_run_new(id: String, daily: = false, pimenta: = -1) -> Dictionary:
	var MGR: GDScript = load("res://scripts/minigames/registry.gd")
	var day: = mg_day()
	var pim: = mg_pimenta_sel(id) if pimenta < 0 else clampi(pimenta, 0, mg_pimenta_max(id))
	var seed: int
	if daily:
		seed = mg_daily_seed(id, day)
		var p: = mg_prog(id)
		var dm: Variant = p["meta"].get("daily", {})
		if not dm is Dictionary or int(dm.get("day", -1)) != day:
			p["meta"]["daily"] = {"day": day, "won": false}
	else:
		seed = absi(hash("%s|%f|%d|%d" % [id, now, int(mg_stats.get(id, {}).get("plays", 0)), Time.get_ticks_usec()])) % 2147483647
	var run: = {"seed": seed, "pimenta": pim, "daily": daily, "day": day,
		"ups": mg_prog(id)["meta"].get("up", {}).duplicate(), "minutes_target": 5 + pim}
	var kit: = mg_up_level(id, MGR.UP_KIT)
	var boost: String = MGR.first_boost(id)
	if kit > 0 and boost != "":
		var inv: Dictionary = mg_prog(id)["meta"].get("inv", {})
		inv[boost] = int(inv.get(boost, 0)) + kit
		mg_prog(id)["meta"]["inv"] = inv
		run["kit"] = {boost: kit}
	run["hero"] = mg_run_hero(id)
	run["gear"] = mg_run_gear(id)
	return run


# Missões do dia: 3 por jogo, sorteadas pela semente do dia; trocam à meia-noite local.
func mg_missions(id: String) -> Array:
	var day: = mg_day()
	var p: = mg_prog(id)
	var ms: Variant = p["meta"].get("missions", {})
	if ms is Dictionary and int(ms.get("day", -1)) == day and ms.get("list") is Array:
		return ms["list"]
	var list: = mg_missions_for(id, day)
	p["meta"]["missions"] = {"day": day, "list": list}
	return list


func mg_missions_for(id: String, day: int) -> Array:
	var MGR: GDScript = load("res://scripts/minigames/registry.gd")
	var pool: Array = []
	var best: = int(mg_stats.get(id, {}).get("best", 0))
	for m: Dictionary in MGR.missions(id):
		if String(m.get("stat", "")) == "pontos" and int(m.get("goal", 0)) <= 0:
			if best <= 0:
				continue
			var g: = maxi(10, int(round(best * 0.6 / 10.0)) * 10)
			var mm: = m.duplicate()
			mm["goal"] = g
			mm["text"] = String(m["text"]) % g if String(m["text"]).contains("%d") else String(m["text"])
			pool.append(mm)
		else:
			pool.append(m)
	var r: = RandomNumberGenerator.new()
	r.seed = absi(hash("missoes|%s|%d" % [id, day]))
	var out: = []
	var seen_stat: = {}
	while out.size() < 3 and not pool.is_empty():
		# evita duas missões do mesmo stat no dia quando ainda há opção
		var fresh_i: Array = []
		for i in pool.size():
			if not seen_stat.has(pool[i]["stat"]):
				fresh_i.append(i)
		var pick: int = fresh_i[r.randi() % fresh_i.size()] if not fresh_i.is_empty() else r.randi() % pool.size()
		var m: Dictionary = pool.pop_at(pick)
		seen_stat[m["stat"]] = true
		out.append({"id": String(m["id"]), "text": String(m.get("text", "")), "stat": String(m["stat"]),
			"goal": maxi(1, int(m.get("goal", 1))), "got": 0, "done": false, "reward": int(m.get("reward", 3)),
			"mode": String(m.get("mode", "sum"))})
	return out


# Coleção: catálogo do registro + o que o jogador tem (meta.col e o meta antigo).
func mg_col_owned(id: String) -> Dictionary:
	var MGR: GDScript = load("res://scripts/minigames/registry.gd")
	var meta: Dictionary = mg_progress.get(id, {}).get("meta", {})
	var out: = {}
	var col: Variant = meta.get("col", {})
	if col is Dictionary:
		for k: Variant in col:
			out[str(k)] = true
	for k: String in MGR.legacy_col(id, meta):
		out[k] = true
	return out


# Fecha a partida: prêmios e progresso antigo (mg_finish) + tudo da Fase 5.
# Devolve o que entrou no estoque; o resumo completo fica em mg_last.
func mg_run_finish(id: String, result: Dictionary, featured: = false, run: Dictionary = {}) -> Dictionary:
	var MGR: GDScript = load("res://scripts/minigames/registry.gd")
	var col_before: = mg_col_owned(id)
	var used: Dictionary = result.get("used", {})
	var got: = mg_finish(id, result, featured)
	var last: Dictionary = mg_last
	var p: = mg_prog(id)
	var meta: Dictionary = p["meta"]
	var win: bool = result.get("win", false)
	var quit: bool = result.get("quit", false)
	var pim: = clampi(int(run.get("pimenta", 0)), 0, MG_PIMENTA_MAX)
	var score: = int(result.get("score", 0))
	var boss_ids: Array = result.get("bosses") if result.get("bosses") is Array else []
	var bosses: = boss_ids.size() if result.get("bosses") is Array else int(result.get("bosses", 0))
	var secs: = float(result.get("time", 0.0))
	# Kit de Partida: o consumível grátis que sobrou não fica no inventário
	var kit: Dictionary = run.get("kit", {})
	for k: String in kit:
		var left: = maxi(0, int(kit[k]) - int(used.get(k, 0)))
		if left > 0:
			var inv: Dictionary = meta.get("inv", {})
			inv[k] = maxi(0, int(inv.get(k, 0)) - left)
			if int(inv[k]) == 0:
				inv.erase(k)
			meta["inv"] = inv
	# Cesto Maior: prêmios do estoque +10% por nível
	var cesto: = mg_up_level(id, MGR.UP_CESTO)
	if cesto > 0:
		for k: String in got.keys():
			var extra: = add_res(k, int(ceil(int(got[k]) * 0.1 * cesto)))
			got[k] = int(got[k]) + extra
	# Fichas: as do progresso antigo, + Bolso Fundo, x Pimenta
	var t: = int(last.get("tickets", 0))
	if win:
		t += mg_up_level(id, MGR.UP_BOLSO)
	t = int(round(t * mg_pimenta_mult(pim)))
	var bonus: = 0
	# Coleção: peças reportadas pelo jogo + as que o meta antigo ganhou agora
	var col: Dictionary = meta.get("col", {}) if meta.get("col") is Dictionary else {}
	var new_col: Array = []
	var reported: Array = result.get("col", []) if result.get("col") is Array else []
	var cat: = {}
	for c: Dictionary in MGR.collection(id):
		cat[String(c["id"])] = true
	for c: Variant in reported:
		var cid: = str(c)
		if not col_before.has(cid) and not col.has(cid) and not cid in new_col and (cat.is_empty() or cat.has(cid)):
			new_col.append(cid)
	for cid: String in mg_col_owned(id):
		if not col_before.has(cid) and not cid in new_col:
			new_col.append(cid)
	for cid: String in new_col:
		col[cid] = true
	meta["col"] = col
	bonus += new_col.size() * MG_TICKETS_COL
	# Recorde da partida
	var record: = false
	if not quit:
		var br: = mg_best_run(id)
		if score > 0 and score > int(br.get("score", 0)):
			record = not br.is_empty()
			meta["best_run"] = {"score": score, "time": snappedf(secs, 0.1), "bosses": bosses, "pimenta": pim}
	# Pimenta: a 1ª vitória abre a 1; vencer na máxima abre a próxima
	var pim_open: = 0
	if win:
		var pm: = mg_pimenta_max(id)
		if pm == 0 or (pim >= pm and pm < MG_PIMENTA_MAX):
			meta["pimenta_max"] = pm + 1
			pim_open = pm + 1
	# Desafio do dia
	var daily_bonus: = 0
	if bool(run.get("daily", false)) and win:
		var day: = int(run.get("day", mg_day()))
		var dm: Variant = meta.get("daily", {})
		if not (dm is Dictionary and int(dm.get("day", -1)) == day and bool(dm.get("won", false))):
			meta["daily"] = {"day": day, "won": true}
			daily_bonus = MG_DAILY_TICKETS
			var c: = add_res("moedas", MG_DAILY_COINS)
			if c > 0:
				got["moedas"] = int(got.get("moedas", 0)) + c
	bonus += daily_bonus
	# Missões do dia
	var stats: = {"partidas": 0 if quit else 1, "vitorias": 1 if win else 0, "pontos": score, "chefes": bosses,
		"pimenta_vitorias": 1 if win and pim > 0 else 0, "pecas": new_col.size(),
		"desafios": 1 if bool(run.get("daily", false)) and not quit else 0}
	var rs: Variant = result.get("stats", {})
	if rs is Dictionary:
		for k: Variant in rs:
			stats[str(k)] = int(stats.get(str(k), 0)) + int(rs[k])
	var done_now: Array = []
	for m: Dictionary in mg_missions(id):
		if m.get("done", false) or not stats.has(m["stat"]):
			continue
		var v: = int(stats[m["stat"]])
		if String(m.get("mode", "sum")) == "max":
			m["got"] = maxi(int(m["got"]), v)
		else:
			m["got"] = int(m["got"]) + v
		if int(m["got"]) >= int(m["goal"]):
			m["got"] = int(m["goal"])
			m["done"] = true
			bonus += int(m["reward"])
			done_now.append(m.duplicate())
	p["tickets"] = int(p["tickets"]) + (t - int(last.get("tickets", 0))) + bonus
	last["tickets"] = t + bonus
	last["tickets_run"] = t
	last["total"] = int(p["tickets"])
	last["pimenta"] = pim
	last["mult"] = mg_pimenta_mult(pim)
	last["col_new"] = new_col
	last["missions_done"] = done_now
	last["record_run"] = record
	last["score"] = score
	last["time"] = secs
	last["bosses"] = bosses
	last["daily"] = bool(run.get("daily", false))
	last["daily_bonus"] = daily_bonus
	last["pimenta_open"] = pim_open
	last["win"] = win
	last["got"] = got.duplicate()
	if not quit:
		_mg_finish6(id, result, run, last, win, pim, bosses, boss_ids, secs)
	mg_last = last
	return got





# ============================================================================
# Fase 6: nível do jogador por jogo, Trilha, heróis (cartas + fichas), baús e
# equipamentos. As regras moram em scripts/minigames/prog.gd; aqui só se lê e
# grava st.mg_progress[id].meta (chaves listadas no topo de prog.gd).
# Erros devolvidos: "" | "bloqueado" | "maximo" | "sem_cartas" | "sem_fichas" |
# "sem_espaco" | "nada".
# ============================================================================

func _prog6() -> GDScript:
	return load("res://scripts/minigames/prog.gd")


func mg_p6(id: String) -> Dictionary:
	return _prog6().ensure(id, mg_prog(id))


func mg_xp(id: String) -> int:
	return int(mg_p6(id)["xp"])


func mg_plv(id: String) -> int:
	return int(mg_p6(id)["plv"])


func mg_lock_ctx(id: String) -> Dictionary:
	var m: = mg_p6(id)
	return {"plv": int(m["plv"]), "bosses": m["bosses"], "pim_max": mg_pimenta_max(id), "col": mg_col_owned(id).size()}


func mg_hero_lv(id: String, hid: String) -> int:
	return int(mg_p6(id)["heroes"].get(hid, {}).get("lv", 0))


func mg_hero_cards(id: String, hid: String) -> int:
	return int(mg_p6(id)["heroes"].get(hid, {}).get("cards", 0))


func mg_hero_sel(id: String) -> String:
	return String(mg_p6(id)["hero_sel"])


func mg_hero_select(id: String, hid: String) -> String:
	if mg_hero_lv(id, hid) < 1:
		return "bloqueado"
	var p: = mg_prog(id)
	p["meta"]["hero_sel"] = hid
	# espelha no slot antigo "heroi" para os jogos que ainda leem equipped("heroi")
	if hid in p["unlocked"]:
		p["equip"]["heroi"] = hid
	else:
		p["equip"].erase("heroi")
	return ""


# Libera os heróis cujas travas já foram cumpridas. Devolve os ids novos.
func mg_heroes_refresh(id: String) -> Array:
	var P: = _prog6()
	var hs: Dictionary = mg_p6(id)["heroes"]
	var ctx: = mg_lock_ctx(id)
	var out: Array = []
	for h: Dictionary in P.roster(id):
		var hid: = String(h["id"])
		var e: Dictionary = hs.get(hid, {"lv": 0, "cards": 0})
		if int(e.get("lv", 0)) < 1 and P.lock_ok(h.get("lock", {}), ctx):
			e["lv"] = 1
			hs[hid] = e
			out.append(hid)
			events.append(["mg_hero_new", id, hid])
	return out


# Tudo que a tela de Heróis precisa de um herói.
func mg_hero_info(id: String, hid: String) -> Dictionary:
	var P: = _prog6()
	var h: Dictionary = P.hero_def(id, hid)
	var lv: = mg_hero_lv(id, hid)
	var cost: Dictionary = P.up_cost(lv)
	var cards: = mg_hero_cards(id, hid)
	var miss: Array = P.lock_missing(h.get("lock", {}), mg_lock_ctx(id), id) if lv < 1 else []
	return {"def": h, "id": hid, "lv": lv, "cards": cards, "unlocked": lv >= 1, "cost": cost,
		"missing": miss, "rarity": String(h.get("rarity", "comum")), "max": lv >= P.HERO_MAX,
		"stats": P.hero_stats(h, maxi(lv, 1)), "next_stats": P.hero_stats(h, mini(maxi(lv, 1) + 1, P.HERO_MAX)),
		"powers": P.hero_powers(h, lv), "selected": mg_hero_sel(id) == hid,
		"can_up": lv >= 1 and not cost.is_empty() and cards >= int(cost.get("cards", 0)) and mg_tickets(id) >= int(cost.get("fichas", 0))}


func mg_hero_up(id: String, hid: String) -> String:
	var P: = _prog6()
	var lv: = mg_hero_lv(id, hid)
	if lv < 1:
		return "bloqueado"
	var cost: Dictionary = P.up_cost(lv)
	if cost.is_empty():
		return "maximo"
	var e: Dictionary = mg_p6(id)["heroes"][hid]
	if int(e["cards"]) < int(cost["cards"]):
		return "sem_cartas"
	if mg_tickets(id) < int(cost["fichas"]):
		return "sem_fichas"
	e["cards"] = int(e["cards"]) - int(cost["cards"])
	mg_prog(id)["tickets"] = mg_tickets(id) - int(cost["fichas"])
	e["lv"] = lv + 1
	events.append(["mg_hero_up", id, hid, lv + 1])
	return ""


# Soma cartas; herói no nível máximo troca a sobra por fichas (2 cartas = 1).
func mg_cards_add(id: String, cards: Dictionary) -> int:
	var P: = _prog6()
	var hs: Dictionary = mg_p6(id)["heroes"]
	var extra: = 0
	for hid: Variant in cards:
		var k: = str(hid)
		if P.hero_def(id, k).is_empty():
			continue
		var e: Dictionary = hs.get(k, {"lv": 0, "cards": 0})
		if int(e.get("lv", 0)) >= P.HERO_MAX:
			extra += int(cards[hid]) / 2
		else:
			e["cards"] = int(e.get("cards", 0)) + int(cards[hid])
		hs[k] = e
	if extra > 0:
		mg_prog(id)["tickets"] = mg_tickets(id) + extra
	return extra


func mg_gear_lv(id: String, gid: String) -> int:
	return int(mg_p6(id)["gear"].get(gid, 0))


func mg_gear_eq(id: String) -> Array:
	return mg_p6(id)["gear_eq"]


func mg_gear_slots(id: String) -> int:
	return _prog6().slots(mg_plv(id))


func mg_gear_info(id: String, gid: String) -> Dictionary:
	var P: = _prog6()
	var g: Dictionary = P.gear_def(id, gid)
	var lv: = mg_gear_lv(id, gid)
	var mx: int = P.gear_max(g) if not g.is_empty() else 0
	var prices: Array = g.get("prices", [])
	var miss: Array = P.lock_missing(g.get("lock", {}), mg_lock_ctx(id), id) if lv < 1 else []
	return {"def": g, "id": gid, "lv": lv, "max": mx, "price": int(prices[lv]) if lv < mx and lv < prices.size() else -1,
		"locked": not miss.is_empty(), "missing": miss, "equipped": gid in mg_gear_eq(id),
		"rarity": String(g.get("rarity", "comum"))}


# Compra o nível 1 ou sobe o equipamento (até 5) com fichas.
func mg_gear_buy(id: String, gid: String) -> String:
	var gi: = mg_gear_info(id, gid)
	if (gi["def"] as Dictionary).is_empty():
		return "nada"
	if gi["locked"]:
		return "bloqueado"
	if int(gi["price"]) < 0:
		return "maximo"
	if mg_tickets(id) < int(gi["price"]):
		return "sem_fichas"
	mg_prog(id)["tickets"] = mg_tickets(id) - int(gi["price"])
	mg_p6(id)["gear"][gid] = int(gi["lv"]) + 1
	events.append(["mg_gear", id, gid, int(gi["lv"]) + 1])
	# o primeiro equipamento já entra num espaço livre
	if int(gi["lv"]) == 0 and mg_gear_eq(id).size() < mg_gear_slots(id):
		mg_gear_equip(id, gid, true)
	return ""


func mg_gear_equip(id: String, gid: String, on: = true) -> String:
	var eq: Array = mg_gear_eq(id)
	if not on:
		eq.erase(gid)
		return ""
	if gid in eq:
		return ""
	if mg_gear_lv(id, gid) < 1:
		return "bloqueado"
	if eq.size() >= mg_gear_slots(id):
		return "sem_espaco"
	var slot: = String(_prog6().gear_def(id, gid).get("slot", ""))
	if slot != "":
		for o: String in eq.duplicate():
			if String(_prog6().gear_def(id, o).get("slot", "")) == slot:
				eq.erase(o)
	eq.append(gid)
	return ""


# Níveis da Trilha alcançados e ainda não recebidos.
func mg_trail_pending(id: String) -> Array:
	var m: = mg_p6(id)
	var out: Array = []
	for l in range(2, int(m["plv"]) + 1):
		if not l in m["trail_claimed"]:
			out.append(l)
	return out


# Recebe a recompensa do nível l da Trilha. Devolve o que foi dado ({} = nada).
func mg_trail_claim(id: String, l: int) -> Dictionary:
	if not l in mg_trail_pending(id):
		return {}
	var r: Dictionary = _prog6().trail(id)[l - 1]
	mg_p6(id)["trail_claimed"].append(l)
	var out: = mg_reward_apply(id, r, "trilha_%d" % l)
	events.append(["mg_trail", id, l])
	return out


func mg_reward_apply(id: String, r: Dictionary, src: = "") -> Dictionary:
	var m: = mg_p6(id)
	var out: = r.duplicate()
	match String(r.get("kind", "")):
		"fichas":
			mg_prog(id)["tickets"] = mg_tickets(id) + int(r.get("n", 0))
		"bau":
			mg_chest_add(id, String(r.get("tier", "comum")), src)
		"cartas":
			mg_cards_add(id, {String(r.get("hero", "")): int(r.get("n", 0))})
			mg_heroes_refresh(id)
		"equip":
			var gid: = String(r.get("gear", ""))
			if not _prog6().gear_def(id, gid).is_empty():
				m["gear"][gid] = maxi(1, int(m["gear"].get(gid, 0)))
				if m["gear_eq"].size() < mg_gear_slots(id) and not gid in m["gear_eq"]:
					m["gear_eq"].append(gid)
		"visual":
			var vid: = String(r.get("id", ""))
			if vid != "" and not vid in m["visuals"]:
				m["visuals"].append(vid)
	return out


const MG_CHESTS_MAX: = 12


# Guarda um baú na fila (no máximo 12; o excedente vira fichas na hora).
func mg_chest_add(id: String, tier: String, src: = "") -> bool:
	var ch: Array = mg_p6(id)["chests"]
	if ch.size() >= MG_CHESTS_MAX:
		var fr: Array = _prog6().CHEST.get(tier, _prog6().CHEST["comum"])["fichas"]
		mg_prog(id)["tickets"] = mg_tickets(id) + int(fr[0])
		return false
	ch.append({"tier": tier, "src": src})
	return true


# Abre o baú guardado idx: sorteia, aplica e devolve {tier, cards, fichas}.
func mg_chest_open(id: String, idx: = 0) -> Dictionary:
	var ch: Array = mg_p6(id)["chests"]
	if idx < 0 or idx >= ch.size():
		return {}
	var c: Dictionary = ch.pop_at(idx)
	var seed: = absi(hash("bau|%s|%s|%d|%d" % [id, String(c.get("src", "")), mg_xp(id), mg_tickets(id)]))
	var got: Dictionary = _prog6().roll_chest(id, mg_p6(id), String(c["tier"]), seed, mg_lock_ctx(id))
	mg_chest_apply(id, got)
	return got


func mg_chest_apply(id: String, got: Dictionary) -> void:
	mg_prog(id)["tickets"] = mg_tickets(id) + int(got.get("fichas", 0))
	got["fichas_extra"] = mg_cards_add(id, got.get("cards", {}))
	got["heroes_new"] = mg_heroes_refresh(id)
	events.append(["mg_chest", id, String(got.get("tier", ""))])


func mg_add_xp(id: String, n: int) -> Dictionary:
	var P: = _prog6()
	var m: = mg_p6(id)
	var x0: = int(m["xp"])
	var l0: = int(m["plv"])
	m["xp"] = x0 + maxi(0, n)
	m["plv"] = P.level_of(int(m["xp"]))
	if int(m["plv"]) > l0:
		events.append(["mg_plv", id, int(m["plv"])])
	return {"xp_from": x0, "xp_to": int(m["xp"]), "plv_from": l0, "plv_to": int(m["plv"])}


# O que a partida recebe em ctx.run.hero e ctx.run.gear.
func mg_run_hero(id: String) -> Dictionary:
	var P: = _prog6()
	var hid: = mg_hero_sel(id)
	var h: Dictionary = P.hero_def(id, hid)
	var lv: = maxi(1, mg_hero_lv(id, hid))
	var stats: Dictionary = P.hero_stats(h, lv)
	# equipamentos com "stats" somam direto nos atributos do herói
	for gid: String in mg_gear_eq(id):
		var g: Dictionary = P.gear_def(id, gid)
		var gs: Variant = g.get("stats", {})
		var glv: = mg_gear_lv(id, gid)
		if gs is Dictionary and glv > 0:
			for k: Variant in gs:
				var arr: Array = gs[k]
				stats[k] = float(stats.get(k, 0.0)) + float(arr[mini(glv, arr.size()) - 1])
	var pw: Array = []
	for p: Dictionary in P.hero_powers(h, lv):
		if p["on"]:
			pw.append(String(p["id"]))
	return {"id": hid, "level": lv, "stats": stats, "powers": pw, "rarity": String(h.get("rarity", "comum"))}


func mg_run_gear(id: String) -> Array:
	var out: Array = []
	for gid: String in mg_gear_eq(id):
		out.append({"id": gid, "level": mg_gear_lv(id, gid)})
	return out


func _gear_eq_level(id: String, gid: String) -> int:
	return mg_gear_lv(id, gid) if gid in mg_gear_eq(id) else 0


# Fim de partida da Fase 6: chefes, XP/nível, baú aberto na hora e heróis novos.
func _mg_finish6(id: String, result: Dictionary, run: Dictionary, last: Dictionary, win: bool, pim: int,
		bosses: int, boss_ids: Array, secs: float) -> void:
	var P: = _prog6()
	var m: = mg_p6(id)
	for b: Variant in boss_ids:
		m["bosses"][str(b)] = int(m["bosses"].get(str(b), 0)) + 1
	var daily: = bool(run.get("daily", false))
	var xp: int = int(result["xp"]) if result.has("xp") else P.match_xp(secs, win, pim, bosses, daily)
	var trevo: = _gear_eq_level(id, P.GEAR_TREVO)
	if trevo > 0:
		var pct: Array = P.gear_def(id, P.GEAR_TREVO).get("xp_pct", [])
		xp = int(round(xp * (1.0 + float(pct[mini(trevo, pct.size()) - 1]) / 100.0)))
	var trail_before: = mg_trail_pending(id)
	var lv: = mg_add_xp(id, xp)
	var tier: String = P.chest_tier(win, bosses, pim, daily)
	var lupa: = _gear_eq_level(id, P.GEAR_LUPA)
	var lucky: = false
	if lupa > 0 and tier != "epico":
		var pct2: Array = P.gear_def(id, P.GEAR_LUPA).get("chest_pct", [])
		var rr: = RandomNumberGenerator.new()
		rr.seed = absi(hash("lupa|%s|%d|%d" % [id, int(run.get("seed", 0)), int(m["xp"])]))
		if rr.randf() * 100.0 < float(pct2[mini(lupa, pct2.size()) - 1]):
			tier = P.tier_up(tier)
			lucky = true
	# o baú do fim entra na fila; o cartão de fim abre na hora (mg_chest_open)
	if not mg_chest_add(id, tier, "fim"):
		tier = ""
	var new_h: Array = mg_heroes_refresh(id)
	var trail_new: Array = []
	for l: int in mg_trail_pending(id):
		if not l in trail_before:
			trail_new.append(l)
	last["xp"] = xp
	last.merge(lv, true)
	last["chest_tier"] = tier
	last["chest_idx"] = (m["chests"] as Array).size() - 1 if tier != "" else -1
	last["chest_lupa"] = lucky
	last["heroes_new"] = new_h
	last["trail_new"] = trail_new
	last["boss_ids"] = boss_ids.duplicate()


func festivals_built() -> int:
	if _fest_other < 0 or _fest_isl != island:
		_fest_isl = island
		_fest_other = 0
		for isl: String in islands:
			for it: Variant in islands[isl].get("items", []):
				if it is Dictionary and it.get("kind", "") == "festival" and it.get("job", "") != "build":
					_fest_other += 1
	return count_built("festival") + _fest_other


func mg_energy_max() -> int:
	return D.MG_ENERGY_MAX + festivals_built() * D.MG_FESTIVAL_BONUS
