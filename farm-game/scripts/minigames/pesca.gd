extends "res://scripts/minigames/base.gd"












const INFO: = {"name": "Pescaria", "genre": "pesca de timing", "level": 1, "island": "", 
	"desc": "Lance a linha, fisgue na hora certa e segure a faixa verde em cima do peixe.", 
	"cost": {"energia": 1}, "hint": "peixes e moedas"}

const WORLDS: = [
	{"name": "Lago da Fazenda", "from": 1, "to": 10, "stars_needed": 0, "bg": Color(0.2, 0.4, 0.2), "accent": Color(0.45, 0.85, 0.35)}, 
	{"name": "Rio Corredeira", "from": 11, "to": 20, "stars_needed": 15, "bg": Color(0.14, 0.32, 0.3), "accent": Color(0.35, 0.82, 0.75)}, 
	{"name": "Mar Aberto", "from": 21, "to": 30, "stars_needed": 35, "bg": Color(0.1, 0.2, 0.42), "accent": Color(0.4, 0.68, 1.0)}, 
	{"name": "Lagoa do Palácio", "from": 31, "to": 40, "stars_needed": 60, "bg": Color(0.32, 0.16, 0.36), "accent": Color(0.98, 0.74, 0.2)}, 
]
const SHOP: = [
	{"id": "vara_reforcada", "name": "Vara Reforçada", "kind": "mecanica", "price": 14, 
		"desc": "Vara de bambu com fita isolante: a faixa verde fica 25% maior em toda briga."}, 
	{"id": "boia_sino", "name": "Boia com Sininho", "kind": "mecanica", "price": 10, 
		"desc": "Plim! Avisa um instante antes da mordida e dá mais tempo para fisgar."}, 
	{"id": "minhocao", "name": "Minhocão Premium", "kind": "boost", "price": 4, "n": 2, 
		"desc": "Isca para uma fase: peixes raros e lendários aparecem bem mais. Toque nela antes de lançar."}, 
	{"id": "linha_aco", "name": "Linha de Aço", "kind": "boost", "price": 5, "n": 2, 
		"desc": "Para uma fase: o primeiro peixe que escapar não gasta o lance."}, 
	{"id": "boia_patinho", "name": "Boia de Patinho", "kind": "skin", "price": 12, "slot": "skin", 
		"desc": "Troca a boia por um patinho de borracha. Os peixes acham ridículo (e mordem igual)."}, 
]

const DT: = 1.0 / 30.0




const RARITY: = {
	"comum": {"name": "Comum", "weight": 70, "zone": 0.3, "speed": 1.0, "gain": 0.24, "loss": 0.16, "bite": 1.0, 
		"peixe": 1, "moedas": 0, "points": 10, "color": Color(0.36, 0.72, 0.28)}, 
	"rara": {"name": "Rara", "weight": 24, "zone": 0.25, "speed": 1.4, "gain": 0.2, "loss": 0.19, "bite": 0.8, 
		"peixe": 0, "moedas": 30, "points": 30, "color": Color(0.22, 0.52, 0.92)}, 
	"lendaria": {"name": "Lendária", "weight": 6, "zone": 0.2, "speed": 1.75, "gain": 0.17, "loss": 0.22, "bite": 0.65, 
		"peixe": 0, "moedas": 100, "points": 100, "color": Color(0.95, 0.62, 0.08)}, 
	"chefe": {"name": "Chefe", "weight": 0, "zone": 0.24, "speed": 1.3, "gain": 0.12, "loss": 0.14, "bite": 1.2, 
		"peixe": 3, "moedas": 120, "points": 400, "color": Color(0.85, 0.2, 0.3)}, 
}
const RARITY_ORDER: = ["comum", "rara", "lendaria"]




const MOVES: = {
	"preguica": {"every": [1.2, 2.4], "jump": 0.35, "agil": 2.2, "far": false}, 
	"zigue": {"every": [0.5, 0.9], "jump": 0.45, "agil": 4.0, "far": false}, 
	"pulinho": {"every": [0.3, 0.6], "jump": 0.2, "agil": 8.0, "far": false}, 
	"mergulho": {"every": [1.4, 2.4], "jump": 0.8, "agil": 9.0, "far": true}, 
	"doida": {"every": [0.35, 0.7], "jump": 0.55, "agil": 6.5, "far": false}, 
	"rabugento": {"every": [1.5, 2.2], "jump": 0.8, "agil": 7.0, "far": true}, 
	"relampago": {"every": [0.3, 0.55], "jump": 0.42, "agil": 9.0, "far": false}, 
	"onda": {"every": [9.0, 9.0], "jump": 0.0, "agil": 4.0, "far": false}, 
	"imperador": {"every": [0.5, 0.9], "jump": 0.45, "agil": 5.0, "far": false}, 
}
const FISH_V: = 0.45
const WORLD_SPEED: = 0.06


const FISH: = [
	[
		{"id": "lambari", "name": "Lambari Preguiçoso", "rarity": "comum", "move": "preguica", "color": Color(0.85, 0.88, 0.9), "color2": Color(0.98, 0.78, 0.3), "size": 0.8, "kg": [0.05, 0.25]}, 
		{"id": "tilapia", "name": "Tilápia Fofoqueira", "rarity": "comum", "move": "zigue", "color": Color(0.62, 0.66, 0.78), "color2": Color(0.95, 0.55, 0.6), "size": 0.95, "kg": [0.3, 1.6]}, 
		{"id": "piaba", "name": "Piaba Ansiosa", "rarity": "comum", "move": "pulinho", "color": Color(0.98, 0.7, 0.3), "color2": Color(0.95, 0.4, 0.2), "size": 0.7, "kg": [0.02, 0.12]}, 
		{"id": "bagre", "name": "Bagre Bigodudo", "rarity": "rara", "move": "mergulho", "color": Color(0.62, 0.48, 0.34), "color2": Color(0.42, 0.3, 0.22), "size": 1.1, "deco": "bigode", "kg": [1.0, 4.0]}, 
		{"id": "traira", "name": "Traíra Mal-Humorada", "rarity": "rara", "move": "zigue", "color": Color(0.5, 0.55, 0.3), "color2": Color(0.32, 0.36, 0.18), "size": 1.0, "deco": "bravo", "kg": [0.8, 3.0]}, 
		{"id": "pacu", "name": "Pacu Sorridente", "rarity": "lendaria", "move": "doida", "color": Color(0.55, 0.6, 0.66), "color2": Color(0.95, 0.45, 0.3), "size": 1.15, "deco": "dente", "kg": [3.0, 9.0]}, 
		{"id": "bagre_rabugento", "name": "Bagre Rabugento", "rarity": "chefe", "move": "rabugento", "color": Color(0.5, 0.4, 0.3), "color2": Color(0.32, 0.22, 0.16), "size": 1.45, "deco": "rabugento", "kg": [14.0, 22.0], "df": {"zone": 0.22, "speed": 1.4, "loss": 0.19}}, 
	], 
	[
		{"id": "piau", "name": "Piau Pirueta", "rarity": "comum", "move": "zigue", "color": Color(0.78, 0.8, 0.7), "color2": Color(0.3, 0.3, 0.35), "size": 0.85, "kg": [0.2, 1.2]}, 
		{"id": "mandi", "name": "Mandi Bigodinho", "rarity": "comum", "move": "pulinho", "color": Color(0.9, 0.8, 0.45), "color2": Color(0.45, 0.38, 0.25), "size": 0.75, "deco": "bigode", "kg": [0.1, 0.5]}, 
		{"id": "curimba", "name": "Curimbatá Sonolento", "rarity": "comum", "move": "preguica", "color": Color(0.7, 0.72, 0.78), "color2": Color(0.92, 0.55, 0.35), "size": 0.95, "kg": [0.5, 2.5]}, 
		{"id": "dourado", "name": "Dourado Exibido", "rarity": "rara", "move": "mergulho", "color": Color(1.0, 0.78, 0.2), "color2": Color(0.95, 0.5, 0.15), "size": 1.1, "kg": [2.0, 8.0]}, 
		{"id": "pintado", "name": "Pintado Pintor", "rarity": "rara", "move": "zigue", "color": Color(0.72, 0.74, 0.8), "color2": Color(0.22, 0.24, 0.3), "size": 1.1, "deco": "pintas", "kg": [3.0, 10.0]}, 
		{"id": "piraiba", "name": "Piraíba Saltitante", "rarity": "lendaria", "move": "doida", "color": Color(0.5, 0.56, 0.62), "color2": Color(0.92, 0.92, 0.85), "size": 1.25, "deco": "bigode", "kg": [15.0, 40.0]}, 
		{"id": "dourado_relampago", "name": "Dourado Relâmpago", "rarity": "chefe", "move": "relampago", "color": Color(1.0, 0.85, 0.25), "color2": Color(0.95, 0.42, 0.1), "size": 1.4, "deco": "raio", "kg": [25.0, 35.0], "df": {"zone": 0.21, "speed": 1.7, "loss": 0.2}}, 
	], 
	[
		{"id": "sardinha", "name": "Sardinha Apertada", "rarity": "comum", "move": "zigue", "color": Color(0.78, 0.82, 0.88), "color2": Color(0.35, 0.45, 0.65), "size": 0.75, "kg": [0.05, 0.2]}, 
		{"id": "robalo", "name": "Robalo Bocejador", "rarity": "comum", "move": "preguica", "color": Color(0.75, 0.8, 0.75), "color2": Color(0.3, 0.38, 0.32), "size": 1.0, "kg": [1.0, 5.0]}, 
		{"id": "cavala", "name": "Cavala Saltitona", "rarity": "comum", "move": "pulinho", "color": Color(0.45, 0.65, 0.85), "color2": Color(0.18, 0.3, 0.5), "size": 0.9, "deco": "pintas", "kg": [0.5, 2.0]}, 
		{"id": "garoupa", "name": "Garoupa Ranzinza", "rarity": "rara", "move": "mergulho", "color": Color(0.8, 0.45, 0.35), "color2": Color(0.5, 0.25, 0.2), "size": 1.2, "deco": "bravo", "kg": [5.0, 20.0]}, 
		{"id": "peixe_espada", "name": "Peixe-Espada Esgrimista", "rarity": "rara", "move": "zigue", "color": Color(0.82, 0.86, 0.95), "color2": Color(0.4, 0.45, 0.6), "size": 1.05, "deco": "espada", "kg": [2.0, 6.0]}, 
		{"id": "marlim", "name": "Marlim Metido", "rarity": "lendaria", "move": "doida", "color": Color(0.25, 0.4, 0.75), "color2": Color(0.55, 0.85, 1.0), "size": 1.3, "deco": "espada", "kg": [60.0, 150.0]}, 
		{"id": "tubarao", "name": "Tubarão Banguela", "rarity": "chefe", "move": "onda", "color": Color(0.55, 0.62, 0.7), "color2": Color(0.92, 0.94, 0.96), "size": 1.55, "deco": "dente", "kg": [200.0, 300.0], "df": {"zone": 0.17, "speed": 2.0, "loss": 0.225}}, 
	], 
	[
		{"id": "kinguio", "name": "Kinguio Bochechudo", "rarity": "comum", "move": "pulinho", "color": Color(1.0, 0.55, 0.2), "color2": Color(1.0, 0.85, 0.6), "size": 0.75, "kg": [0.05, 0.3]}, 
		{"id": "koi", "name": "Carpa Koi Vaidosa", "rarity": "comum", "move": "preguica", "color": Color(0.98, 0.95, 0.9), "color2": Color(0.92, 0.3, 0.2), "size": 1.0, "deco": "pintas", "kg": [1.0, 4.0]}, 
		{"id": "betta", "name": "Peixe-Leque Fofoqueiro", "rarity": "comum", "move": "zigue", "color": Color(0.55, 0.35, 0.85), "color2": Color(0.95, 0.35, 0.55), "size": 0.8, "kg": [0.02, 0.1]}, 
		{"id": "esturjao", "name": "Esturjão do Conde", "rarity": "rara", "move": "mergulho", "color": Color(0.5, 0.52, 0.5), "color2": Color(0.85, 0.8, 0.65), "size": 1.2, "deco": "bigode", "kg": [10.0, 40.0]}, 
		{"id": "baiacu", "name": "Baiacu Real", "rarity": "rara", "move": "pulinho", "color": Color(0.95, 0.85, 0.5), "color2": Color(0.6, 0.45, 0.25), "size": 0.95, "deco": "espinho", "kg": [0.5, 2.0]}, 
		{"id": "dragao", "name": "Dragão-d'água Dourado", "rarity": "lendaria", "move": "doida", "color": Color(1.0, 0.8, 0.25), "color2": Color(0.85, 0.25, 0.25), "size": 1.3, "deco": "chifre", "kg": [20.0, 50.0]}, 
		{"id": "carpa_imperador", "name": "Carpa do Imperador", "rarity": "chefe", "move": "imperador", "color": Color(1.0, 0.62, 0.15), "color2": Color(1.0, 0.95, 0.85), "size": 1.5, "deco": "coroa", "kg": [40.0, 60.0], "df": {"zone": 0.24, "speed": 1.45, "loss": 0.17}}, 
	], 
]



const MODS: = {
	"": {"name": "", "desc": ""}, 
	"chuva": {"name": "Chuva", "desc": "Mais peixes raros", "rara": 1.8, "lendaria": 2.0}, 
	"noite": {"name": "Noite", "desc": "Peixe some no escuro", "lendaria": 2.5, "bite": 0.8, "dark": true}, 
	"vento": {"name": "Vento", "desc": "O vento empurra a faixa", "wind": 1.0}, 
}
const BAIT: = {"rara": 2.0, "lendaria": 2.5}
const ROD_K: = 1.25
const BELL_K: = 1.35
const BELL_WARN: = 0.55
const TARGET_K: = 0.14


const UP_ACC: = 2.6
const GRAV: = 2.0
const ZONE_VMAX: = 1.3
const START_PROG: = 0.3
const FIGHT_MAX: = 30.0
const BOSS_MAX: = 45.0
const BOSS_MARKS: = 3


const CAST_T: = 0.7
const WAIT: = [1.3, 3.2]




const LV: = [
	["n", 2, 5, ""], ["n", 3, 5, ""], ["peso", 1.5, 5, ""], ["rara", 1, 6, "chuva"], ["especie", 1, 8, "", "traira"], 
	["tempo", 3, 60, ""], ["n", 4, 6, "noite"], ["peso", 2.5, 6, "vento"], ["rara", 2, 7, "chuva"], ["chefe", 1, 3, "", "bagre_rabugento"], 
	["n", 3, 5, ""], ["peso", 3.0, 5, ""], ["rara", 1, 5, "chuva"], ["tempo", 4, 70, ""], ["especie", 1, 8, "vento", "pintado"], 
	["n", 4, 6, "noite"], ["peso", 8.0, 6, "chuva"], ["rara", 2, 8, "vento"], ["tempo", 5, 85, "noite"], ["chefe", 1, 3, "", "dourado_relampago"], 
	["n", 4, 6, ""], ["peso", 8.0, 6, ""], ["rara", 2, 6, "chuva"], ["especie", 1, 8, "noite", "garoupa"], ["tempo", 5, 80, "vento"], 
	["n", 5, 7, "chuva"], ["peso", 20.0, 7, "noite"], ["lenda", 1, 10, "chuva"], ["tempo", 6, 95, "vento"], ["chefe", 1, 3, "", "tubarao"], 
	["n", 4, 6, ""], ["peso", 6.0, 6, "noite"], ["rara", 2, 6, "chuva"], ["especie", 1, 8, "vento", "esturjao"], ["tempo", 6, 90, ""], 
	["lenda", 1, 10, "noite"], ["n", 6, 8, "vento"], ["peso", 30.0, 8, "chuva"], ["rara", 3, 9, "noite"], ["chefe", 1, 3, "noite", "carpa_imperador"], 
]
const PREVIEW_LEVELS: = [2, 4, 13, 21, 23, 31, 33]



static var _levels_cache: Array = []


static func levels() -> Array:
	if not _levels_cache.is_empty():
		return _levels_cache
	var out: Array = []
	for i in LV.size():
		var row: Array = LV[i]
		var g: String = row[0]
		var lv: = {"goal": g, "n": float(row[1]), "casts": 0 if g == "tempo" else int(row[2]), 
			"time": float(row[2]) if g == "tempo" else 0.0, "mod": String(row[3]), 
			"target": String(row[4]) if row.size() > 4 else "", "w": int(i / 10)}
		lv["name"] = goal_text(lv)
		out.append(lv)
	_levels_cache = out
	return out


static func level(i: int) -> Dictionary:
	var ls: = levels()
	return ls[clampi(i, 1, ls.size()) - 1]


static func species(id: String) -> Dictionary:
	for w: Array in FISH:
		for f: Dictionary in w:
			if f["id"] == id:
				return f
	return {}


static func fish_list(w: int) -> Array:
	return FISH[clampi(w, 0, FISH.size() - 1)]


static func pool(w: int) -> Array:
	return fish_list(w).filter( func(f: Dictionary) -> bool: return f["rarity"] != "chefe")


static func boss_of(w: int) -> Dictionary:
	for f: Dictionary in fish_list(w):
		if f["rarity"] == "chefe":
			return f
	return {}


static func kg_text(kg: float) -> String:
	if kg >= 100.0:
		return "%d kg" % roundi(kg)
	if kg >= 10.0:
		return ("%.1f kg" % kg).replace(".", ",")
	return ("%.2f kg" % kg).replace(".", ",")


static func goal_text(lv: Dictionary) -> String:
	var n: = int(lv["n"])
	match String(lv["goal"]):
		"n": return "Pegue %d peixes" % n
		"peso": return "Junte %s" % kg_text(float(lv["n"])).replace(",00", "")
		"rara": return "Pegue %d raro%s" % [n, "s" if n > 1 else ""]
		"lenda": return "Pegue um lendário"
		"especie": return "Pegue: %s" % String(species(lv["target"]).get("name", "?")).split(" ")[0]
		"tempo": return "%d peixes em %d s" % [n, int(lv["time"])]
		"chefe": return "Chefe: %s" % String(species(lv["target"]).get("name", "?"))
	return ""


static func difficulty(rarity: String) -> Dictionary:
	return RARITY[rarity]


static func mod_of(lv: Dictionary) -> Dictionary:
	return MODS.get(String(lv.get("mod", "")), MODS[""])


static func rarity_weights(lv: Dictionary, bait: bool) -> Dictionary:
	var m: = mod_of(lv)
	var wr: = {}
	for k: String in RARITY_ORDER:
		var wv: = float(RARITY[k]["weight"]) * float(m.get(k, 1.0))
		if k == "lendaria" and lv.get("goal", "") == "lenda":
			wv *= 2.0
		if bait and BAIT.has(k):
			wv *= float(BAIT[k])
		wr[k] = wv
	return wr



static func pick_fish(lv: Dictionary, r: RandomNumberGenerator, bait: = false) -> Dictionary:
	var w: = int(lv.get("w", 0))
	if lv.get("goal", "") == "chefe":
		return boss_of(w)
	var list: = pool(w)
	if lv.get("goal", "") == "especie" and r.randf() < TARGET_K:
		var tg: = species(String(lv.get("target", "")))
		if not tg.is_empty():
			return tg
	var wr: = rarity_weights(lv, bait)
	var total: = 0.0
	for k: String in RARITY_ORDER:
		total += float(wr[k])
	var roll: = r.randf() * total
	var rar: = "comum"
	for k: String in RARITY_ORDER:
		if roll < float(wr[k]):
			rar = k
			break
		roll -= float(wr[k])
	var pl: = list.filter( func(f: Dictionary) -> bool: return f["rarity"] == rar)
	return pl[r.randi() % pl.size()]



static func roll_kg(fish: Dictionary, r: RandomNumberGenerator) -> float:
	var k: Array = fish.get("kg", [0.1, 1.0])
	return snappedf(lerpf(float(k[0]), float(k[1]), pow(r.randf(), 1.6)), 0.01)


static func bite_window(lv: Dictionary, fish: Dictionary, bell: = false) -> float:
	return float(RARITY[fish["rarity"]]["bite"]) * float(mod_of(lv).get("bite", 1.0)) * (BELL_K if bell else 1.0)



static func fight_new(fish: Dictionary, r: RandomNumberGenerator, lv: = {}, rod: = false) -> Dictionary:
	var df: = difficulty(fish["rarity"])
	if fish.has("df"):
		df = df.duplicate()
		df.merge(fish["df"], true)
	var fy: = r.randf_range(0.3, 0.7)
	var w: = int(lv.get("w", 0))
	return {"fish": fish, "df": df, "t": 0.0, "prog": START_PROG, "floor": 0.0, 
		"speed": float(df["speed"]) * (1.0 + WORLD_SPEED * w), 
		"boss": fish["rarity"] == "chefe", "wind": float(mod_of(lv).get("wind", 0.0)), "wph": r.randf() * TAU, 
		"pull": r.randf_range(2.6, 3.6), 
		"zone": {"y": 0.0, "v": 0.0, "h": float(df["zone"]) * (ROD_K if rod else 1.0), "h0": float(df["zone"]) * (ROD_K if rod else 1.0)}, 
		"f": {"y": fy, "v": 0.0, "target": fy, "t": 0.4}}


static func wind_at(fg: Dictionary) -> float:
	var a: float = fg.get("wind", 0.0)
	if a == 0.0:
		return 0.0
	var t: float = fg["t"]
	return a * (sin(t * 0.9 + float(fg["wph"])) * 0.8 + sin(t * 2.3 + float(fg["wph"]) * 2.0) * 0.35)


static func step_zone(z: Dictionary, hold: bool, d: float, push: = 0.0) -> void :
	var v: float = z["v"] + ((UP_ACC if hold else - GRAV) + push) * d
	v = clamp(v, - ZONE_VMAX, ZONE_VMAX)
	var y: float = z["y"] + v * d
	var h: float = z["h"]
	if y < 0.0:
		y = 0.0
		v = - v * 0.35 if v < -0.2 else 0.0
	if y + h > 1.0:
		y = 1.0 - h
		v = 0.0
	z["y"] = y
	z["v"] = v


static func step_fish(f: Dictionary, move: String, speed: float, d: float, r: RandomNumberGenerator, clock: = 0.0) -> void :
	var m: Dictionary = MOVES[move]
	f["t"] = float(f["t"]) - d
	var y: float = f["y"]
	if move == "onda":

		f["target"] = 0.5 + 0.36 * sin(clock * 1.7) + 0.1 * sin(clock * 3.7)
	elif f["t"] <= 0.0:
		var ev: Array = m["every"]
		f["t"] = r.randf_range(ev[0], ev[1]) / sqrt(speed)
		var jump: float = m["jump"]
		if m["far"]:
			f["target"] = r.randf_range(0.06, 0.3) if y > 0.5 else r.randf_range(0.7, 0.94)
		else:
			f["target"] = clamp(y + r.randf_range( - jump, jump), 0.05, 0.95)
	var vmax: = FISH_V * speed * (1.35 if m["far"] else 1.0)
	var v: float = clamp((float(f["target"]) - y) * float(m["agil"]), - vmax, vmax)
	f["v"] = v
	f["y"] = clamp(y + v * d, 0.04, 0.96)



static func move_now(fg: Dictionary) -> String:
	var mv: String = fg["fish"]["move"]
	if mv == "imperador":
		var p: float = fg["prog"]
		return "zigue" if p < 1.0 / 3.0 else ("mergulho" if p < 2.0 / 3.0 else "doida")
	return mv


static func inside(z: Dictionary, fy: float) -> bool:
	return fy >= float(z["y"]) and fy <= float(z["y"]) + float(z["h"])


static func step_catch(prog: float, is_in: bool, df: Dictionary, d: float) -> float:
	return clamp(prog + (float(df["gain"]) if is_in else - float(df["loss"])) * d, 0.0, 1.0)



static func fight_step(fg: Dictionary, hold: bool, d: float, r: RandomNumberGenerator) -> String:
	var df: Dictionary = fg["df"]
	fg["t"] = float(fg["t"]) + d
	var push: = wind_at(fg)
	var z: Dictionary = fg["zone"]
	if fg["boss"]:
		var mv: String = fg["fish"]["move"]
		if mv == "onda":

			fg["pull"] = float(fg["pull"]) - d
			if float(fg["pull"]) <= 0.0:
				z["v"] = -1.3
				fg["pull"] = r.randf_range(2.0, 3.0)
		elif mv == "imperador":
			z["h"] = float(z["h0"]) * (0.85 if float(fg["prog"]) >= 2.0 / 3.0 else 1.0)
	step_zone(z, hold, d, push)
	step_fish(fg["f"], move_now(fg), fg["speed"], d, r, fg["t"])
	var p: = step_catch(fg["prog"], inside(z, fg["f"]["y"]), df, d)
	if fg["boss"]:

		var mark: = floorf(p * BOSS_MARKS) / BOSS_MARKS
		fg["floor"] = maxf(float(fg["floor"]), mark)
		p = maxf(p, float(fg["floor"]))
	fg["prog"] = p
	if p >= 1.0:
		return "pego"
	if p <= 0.0 or float(fg["t"]) >= (BOSS_MAX if fg["boss"] else FIGHT_MAX):
		return "fugiu"
	return ""



static func auto_hold(fg: Dictionary) -> bool:
	var z: Dictionary = fg["zone"]
	var f: Dictionary = fg["f"]
	var mid: float = z["y"] + z["h"] * 0.5
	return (float(f["y"]) + float(f["v"]) * 0.15) - (mid + float(z["v"]) * 0.28) - wind_at(fg) * 0.05 > -0.02



static func sim_fight(fish: Dictionary, sd: int, lv: = {}, rod: = false) -> Dictionary:
	var r: = RandomNumberGenerator.new()
	r.seed = sd
	var fg: = fight_new(fish, r, lv, rod)
	while true:
		var res: = fight_step(fg, auto_hold(fg), DT, r)
		if res != "":
			return {"ok": res == "pego", "t": float(fg["t"])}
	return {"ok": false, "t": 0.0}



static func goal_value(lv: Dictionary, catches: Array) -> float:
	var v: = 0.0
	for c: Dictionary in catches:
		var f: Dictionary = c["f"]
		match String(lv["goal"]):
			"peso": v += float(c["kg"])
			"rara": v += 1.0 if f["rarity"] in ["rara", "lendaria"] else 0.0
			"lenda": v += 1.0 if f["rarity"] == "lendaria" else 0.0
			"especie", "chefe": v += 1.0 if f["id"] == lv["target"] else 0.0
			_: v += 1.0
	return v


static func goal_met(lv: Dictionary, catches: Array) -> bool:
	return goal_value(lv, catches) >= float(lv["n"]) - 0.001



static func stars_for(lv: Dictionary, left: int, clock_left: = 0.0) -> int:
	if String(lv["goal"]) == "tempo":
		var fr: = clock_left / maxf(1.0, float(lv["time"]))
		return 3 if fr >= 0.3 else (2 if fr >= 0.12 else 1)
	if String(lv["goal"]) == "chefe":
		return clampi(left + 1, 1, 3)
	var casts: = int(lv["casts"])
	return 3 if left >= maxi(1, roundi(casts * 0.3)) else (2 if left >= 1 else 1)


static func rewards_for(catches: Array) -> Dictionary:
	var rw: = {"peixe": 0, "moedas": 0}
	for c: Dictionary in catches:
		var df: = difficulty(c["f"]["rarity"])
		rw["peixe"] += int(df["peixe"])
		rw["moedas"] += int(df["moedas"])
	return rw


static func score_for(catches: Array, left: = 0) -> int:
	var s: = 0
	for c: Dictionary in catches:
		s += int(difficulty(c["f"]["rarity"])["points"]) + mini(100, roundi(float(c["kg"]) * 2.0))
	return s + left * 15



static func dex_add(dex: Dictionary, catches: Array) -> Dictionary:
	var out: = dex.duplicate(true)
	var novos: Array = []
	var recs: Array = []
	for c: Dictionary in catches:
		var id: String = c["f"]["id"]
		var e: Dictionary = out.get(id, {})
		if e.is_empty():
			novos.append(id)
		elif float(c["kg"]) > float(e.get("kg", 0.0)) and not id in recs:
			recs.append(id)
		out[id] = {"n": int(e.get("n", 0)) + 1, "kg": maxf(float(e.get("kg", 0.0)), float(c["kg"]))}
	return {"dex": out, "novos": novos, "recordes": recs}


static func dex_total() -> int:
	var n: = 0
	for w: Array in FISH:
		n += w.size()
	return n



static func sim_level(lv: Dictionary, sd: int, react: = 0.3, items: = {}) -> Dictionary:
	var r: = RandomNumberGenerator.new()
	r.seed = sd
	var timed: = String(lv["goal"]) == "tempo"
	var casts: = int(lv["casts"])
	var clock: = float(lv["time"])
	var used: = 0
	var linha: bool = items.get("linha", false)
	var catches: Array = []
	var guard: = 0
	while guard < 200:
		guard += 1
		if goal_met(lv, catches):
			break
		if (timed and clock <= 0.0) or ( not timed and used >= casts):
			break
		var fish: = pick_fish(lv, r, items.get("bait", false))
		var t: = 0.5 + CAST_T + r.randf_range(WAIT[0], WAIT[1]) + react
		var res: = "isca"
		if react <= bite_window(lv, fish, items.get("bell", false)):
			var fr: = sim_fight(fish, r.randi(), lv, items.get("rod", false))
			t += float(fr["t"])
			res = "pego" if fr["ok"] else "fugiu"
		if res == "pego":
			catches.append({"f": fish, "kg": roll_kg(fish, r)})
		if res == "fugiu" and linha:
			linha = false
		else:
			used += 1
		clock -= t
	var win: = goal_met(lv, catches) and ( not timed or clock > -30.0)
	return {"win": win, "stars": stars_for(lv, casts - used, clock) if win else 0, "catches": catches, "used": used, "clock": clock}



const LEFT: = Rect2(16, 12, 236, 616)
const SCENE: = Rect2(266, 12, 760, 616)
const BAR: = Rect2(1040, 12, 224, 616)
const TRACK: = Rect2(1070, 74, 84, 470)
const PROG: = Rect2(1176, 74, 30, 470)
const POND_C: = Vector2(646, 282)
const POND_R: = Vector2(322, 212)
const ROD_BASE: = Vector2(678, 620)
const ROD_TIP: = Vector2(724, 446)
const BAIT_BTN: = Rect2(30, 500, 208, 50)
const DEX_BTN: = Rect2(30, 560, 208, 54)
const DEX_CARD: = Rect2(70, 16, 1140, 610)
const INK: = Color(0.2, 0.1, 0.07)

var lvl_i: = 1
var lv: Dictionary = {}
var wi: = 0
var mod: = ""
var timed: = false
var casts: = 5
var clock: = 0.0
var phase: = "intro"
var pt: = 0.0
var cast_n: = 0
var catches: Array = []
var results: Array = []
var fish: Dictionary = {}
var kg_now: = 0.0
var fight: Dictionary = {}
var holding: = false
var auto: = false
var react: = 0.25
var wait_t: = 2.0
var nibble_t: = 0.0
var bob: = Vector2.ZERO
var bob_from: = ROD_TIP
var msg: = ""
var last: = ""
var rings: Array = []
var drops: Array = []
var time: = 0.0
var win: = false
var stars: = 0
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
var linha: = false
var linha_used: = false

var canvas: Control
var bgl: Control
var font: Font
var sb_paper: StyleBoxFlat
var sb_frame: StyleBoxFlat
var sb_card: StyleBoxFlat
var pads: Array = []
var pond_cache: = {}
var drops_rain: Array = []
static var _unit: = {}


func build() -> void :
	font = L.font(800)
	sb_paper = Ui.sbox(Ui.PAPER, INK, 18, 3)
	sb_frame = Ui.sbox(Color(0.54, 0.35, 0.2), INK, 18, 4)
	sb_card = Ui.sbox(Ui.PAPER, INK, 22, 4)
	lvl_i = cur_level()
	if ctx.get("preview", false):
		lvl_i = PREVIEW_LEVELS[rng.randi() % PREVIEW_LEVELS.size()]
	lv = level(lvl_i)
	wi = int(lv["w"])
	mod = String(lv["mod"])
	timed = lv["goal"] == "tempo"
	casts = int(lv["casts"])
	clock = float(lv["time"])
	rod = has_item("vara_reforcada")
	bell = has_item("boia_sino")
	duck = equipped("skin") == "boia_patinho"
	if item_count("linha_aco") > 0 and use_item("linha_aco"):
		linha = true
	var meta: Dictionary = progress().get("meta", {})
	dex0 = (meta.get("dex", {}) as Dictionary).duplicate(true)
	dex = dex0.duplicate(true)
	var deco: = RandomNumberGenerator.new()
	deco.seed = 5 + wi
	for p: Array in [[-0.62, -0.38, 30.0, true], [0.7, -0.2, 26.0, false], [-0.78, 0.3, 24.0, false], [0.52, 0.48, 32.0, true], 
			[-0.25, 0.7, 20.0, false], [0.18, -0.72, 22.0, false], [0.84, 0.28, 18.0, true], [-0.48, -0.72, 18.0, false]]:
		pads.append([POND_C + Vector2(p[0] * POND_R.x, p[1] * POND_R.y), p[2], deco.randf() * TAU, p[3]])
	for i in 70:
		drops_rain.append([deco.randf(), deco.randf(), deco.randf_range(0.7, 1.3)])
	for k: float in [1.12, 1.1, 1.0, 0.84, 0.66, 0.48, 0.3]:
		pond_cache[k] = _pond_pts(k)
	bgl = add_layer(_paint_bg)
	resized.connect(bgl.queue_redraw)
	canvas = Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.draw.connect(_paint)
	canvas.gui_input.connect(_input_lake)
	body.add_child(canvas)
	_to("intro")
	set_process(true)


func _to(p: String) -> void :
	phase = p
	pt = 0.0
	match p:
		"intro": msg = goal_text(lv)
		"pronto": msg = "Toque no lago para lançar a linha"
		"lancando": msg = "Lá vai!"
		"esperando": msg = "Espere a boia afundar..."
		"mordeu": msg = "FISGA! Toque já!"
		"briga": msg = "Segure para subir a faixa verde!" if not fight.get("boss", false) else "CHEFE! Segure firme!"
		"cedo": msg = "Cedo demais! O peixe riu da sua cara."


func _input_lake(ev: InputEvent) -> void :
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
	return not bait_on and phase in ["intro", "pronto"] and item_count("minhocao") > 0


func use_bait() -> bool:
	if bait_on or not use_item("minhocao"):
		return false
	bait_on = true
	msg = "Minhocão na linha: os raros estão de olho!"
	return true



func tap() -> void :
	match phase:
		"intro":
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


func _cast() -> void :
	fish = pick_fish(lv, rng, bait_on)
	fight = {}
	bob_from = ROD_TIP
	bob = POND_C + Vector2(rng.randf_range(-210, 190), rng.randf_range(-150, 20))
	wait_t = rng.randf_range(1.0, 2.0) if auto else rng.randf_range(WAIT[0], WAIT[1])
	nibble_t = rng.randf_range(0.5, 1.0)
	_to("lancando")


func _hook() -> void :
	fight = fight_new(fish, rng, lv, rod)
	_splash(bob, 10)
	_to("briga")


func _land(res: String) -> void :
	last = res
	if res == "fugiu" and linha and not linha_used:
		linha_used = true
		res = "linha"
	else:
		cast_n += 1
		results.append(res)
	dex_new = false
	dex_rec = false
	if res == "pego":
		kg_now = roll_kg(fish, rng)
		catches.append({"f": fish, "kg": kg_now})
		var dx: = dex_add(dex, [catches[-1]])
		dex = dx["dex"]
		dex_new = not dx["novos"].is_empty() and not fish["id"] in dex0
		dex_rec = not dx["recordes"].is_empty()
		if dex_new and not fish["id"] in new_ids:
			new_ids.append(fish["id"])
		if dex_rec and not fish["id"] in rec_ids:
			rec_ids.append(fish["id"])
		_splash(bob, 14)
	_to("resultado")
	match res:
		"pego": msg = "Pegou!"
		"fugiu": msg = "Escapou!"
		"linha": msg = "Escapou, mas a Linha de Aço devolveu o lance!"
		"isca": msg = "O peixe roubou a isca!"


func casts_left() -> int:
	return maxi(0, casts - cast_n)


func out_of_tries() -> bool:
	return clock <= 0.0 if timed else cast_n >= casts


func _next() -> void :
	if goal_met(lv, catches) or out_of_tries():
		win = goal_met(lv, catches)
		stars = stars_for(lv, casts_left(), clock) if win else 0
		_to("fim")
		msg = "Meta cumprida!" if win else "Não foi dessa vez!"
	else:
		_to("pronto")


func _end() -> void :
	var tk: = new_ids.size()
	if win and lv["goal"] == "chefe" and not String(lv["target"]) in dex0:
		tk += 2
	var extra: = {"stars": stars, "tickets": tk, "progress_meta": {"dex": dex}}
	finish(win, rewards_for(catches), score_for(catches, casts_left() if win and not timed else 0), extra)


func _splash(p: Vector2, n: int) -> void :
	rings.append([p, 0.0])
	for i in n:
		var a: = rng.randf_range(PI * 1.1, PI * 1.9)
		drops.append([p, Vector2(cos(a), sin(a)) * rng.randf_range(60, 170), rng.randf_range(0.35, 0.6)])


func _process(d: float) -> void :
	if canvas == null:
		return
	d = min(d, 0.05)
	time += d
	pt += d
	for rg: Array in rings:
		rg[1] += d
	rings = rings.filter( func(rg: Array) -> bool: return rg[1] < 1.4)
	for dp: Array in drops:
		dp[0] += dp[1] * d
		dp[1].y += 420.0 * d
		dp[2] -= d
	drops = drops.filter( func(dp: Array) -> bool: return dp[2] > 0.0)
	if not done and not dex_open:
		if timed and phase in ["pronto", "lancando", "esperando", "mordeu", "briga", "cedo"]:
			clock = maxf(0.0, clock - d)
		match phase:
			"intro":
				if pt > (1.0 if auto else 3.0):
					_to("pronto")
			"pronto":
				if timed and clock <= 0.0:
					_next()
				elif auto and pt > 0.5:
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
				elif pt >= bite_window(lv, fish, bell):
					_land("isca")
			"briga":
				if auto:
					holding = auto_hold(fight)
				var res: = fight_step(fight, holding, d, rng)
				if fmod(time, 0.35) < d:
					rings.append([bob, 0.3])
				if res != "":
					_land(res)
			"cedo":
				if pt > 1.2:
					_to("pronto")
			"resultado":
				if (auto and pt > 1.5) or pt > 4.0:
					_next()
			"fim":
				if pt > 2.2:
					_end()
	canvas.queue_redraw()


func autoplay() -> void :
	auto = true
	react = rng.randf_range(0.2, 0.35)
	while not done:
		await get_tree().process_frame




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
]



func _paint_bg() -> void :
	var ext: = _ext()
	var c: CanvasItem = bgl
	var r: = RandomNumberGenerator.new()
	r.seed = 31 + wi
	match wi:
		0: _bg_lago(c, ext, r)
		1: _bg_rio(c, ext, r)
		2: _bg_mar(c, ext, r)
		_: _bg_palacio(c, ext, r)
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
		var roof: = PackedVector2Array([Vector2(px - 90, 50), Vector2(px - 60, 18), Vector2(px + 60, 18), Vector2(px + 90, 50)])
		_blob(roof, Color(0.75, 0.2, 0.25), INK, 3.0, c)
		c.draw_rect(Rect2(px - 60, 50, 120, 20), Color(0.95, 0.85, 0.5))

	for p: Vector2 in [Vector2(300, 590), Vector2(990, 590), Vector2(-60, 300), Vector2(1340, 300)]:
		c.draw_line(p + Vector2(0, 30), p + Vector2(0, 70), INK, 6.0)
		_blob(_ellipse(p, Vector2(18, 24)), Color(1.0, 0.45, 0.3), INK, 3.0, c)
		c.draw_circle(p, 9, Color(1, 0.9, 0.5, 0.8))
	_side_bushes(c, ext, r, Color(0.35, 0.6, 0.35))
	_pond_water(c, Color(0.78, 0.76, 0.82), 5.0)
	_blob(_pond(1.12), Color(0, 0, 0, 0), INK, 3.0, c)
	_pier(c, Color(0.88, 0.84, 0.86))



func _paint() -> void :
	_scene_live()
	_left_panel()
	_bar_panel()
	match phase:
		"intro": _intro_card()
		"resultado":
			if last == "pego":
				_card()
			else:
				_miss_card()
		"fim": _end_card()
	if dex_open:
		_dex_card()


func _scene_live() -> void :
	var ext: = _ext()

	if wi == 1:
		for i in 18:
			var y: = 110.0 + (i * 53) % 360
			var x: = fmod(time * (60.0 + (i % 4) * 18.0) + i * 157.0, ext.size.x + 120.0) + ext.position.x - 60.0
			canvas.draw_line(Vector2(x, y), Vector2(x + 34, y), Color(1, 1, 1, 0.35), 3.0, true)
	elif wi == 2:
		for i in 14:
			var y: = 90.0 + (i * 41) % 420
			var x: = fmod(i * 137.0 + time * 14.0 * (1 + i % 3), ext.size.x + 80.0) + ext.position.x - 40.0
			var wv: = 10.0 + 4.0 * sin(time * 2.0 + i)
			canvas.draw_arc(Vector2(x, y), wv, PI * 1.15, PI * 1.85, 8, Color(1, 1, 1, 0.45), 3.0, true)

		var gx: = fmod(time * 40.0, ext.size.x + 200.0) + ext.position.x - 100.0
		var gy: = 30.0 + sin(time) * 6.0
		var fl: = sin(time * 8.0) * 6.0
		canvas.draw_polyline(PackedVector2Array([Vector2(gx - 16, gy - fl), Vector2(gx, gy), Vector2(gx + 16, gy - fl)]), INK, 3.0, true)
	else:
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


func _weather(ext: Rect2) -> void :
	match mod:
		"chuva":
			for dr: Array in drops_rain:
				var x: = ext.position.x + fmod(float(dr[0]) * ext.size.x + time * 120.0 * float(dr[2]), ext.size.x)
				var y: = ext.position.y + fmod(float(dr[1]) * ext.size.y + time * 700.0 * float(dr[2]), ext.size.y)
				canvas.draw_line(Vector2(x, y), Vector2(x - 6, y + 22), Color(0.85, 0.92, 1.0, 0.55), 2.0)
		"vento":
			for i in 14:
				var dr: Array = drops_rain[i]
				var w: = wind_at(fight) if not fight.is_empty() else sin(time * 0.9)
				var x: = ext.position.x + fmod(float(dr[0]) * ext.size.x + time * 260.0 * float(dr[2]), ext.size.x)
				var y: = ext.position.y + float(dr[1]) * ext.size.y + sin(time * 3.0 + i) * 20.0 - w * 10.0
				if i % 2 == 0:
					_blob(_ellipse(Vector2(x, y), Vector2(8, 4), 10, time * 4.0 + i), Color(0.55, 0.75, 0.3), INK, 1.5)
				else:
					canvas.draw_line(Vector2(x, y), Vector2(x + 50, y), Color(1, 1, 1, 0.4), 2.5, true)
		"noite":
			for i in 10:
				var dr: Array = drops_rain[i]
				var p: = Vector2(ext.position.x + float(dr[0]) * ext.size.x + sin(time * 0.7 + i) * 30.0, 100.0 + float(dr[1]) * 420.0 + cos(time * 0.9 + i) * 20.0)
				var a: = 0.5 + 0.5 * sin(time * 3.0 + i * 1.7)
				canvas.draw_circle(p, 7, Color(1, 1, 0.5, 0.2 * a))
				canvas.draw_circle(p, 3, Color(1, 1, 0.6, 0.9 * a))


func _pad(c: Vector2, r: float, cut: float, flower: bool) -> void :
	canvas.draw_colored_polygon(_ellipse(c + Vector2(3, 4), Vector2(r, r * 0.8), 16), Color(0.05, 0.2, 0.35, 0.25))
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
	var bucket: = PackedVector2Array([bc + Vector2(-20, -16), bc + Vector2(20, -16), bc + Vector2(15, 18), bc + Vector2(-15, 18)])
	_blob(bucket, Color(0.55, 0.62, 0.7), INK, 3.0)
	_blob(_ellipse(bc + Vector2(0, -16), Vector2(20, 6), 16), Color(0.25, 0.5, 0.75), INK, 2.5)
	for i in mini(catches.size(), 4):
		var tp: = bc + Vector2(-10 + i * 7, -20)
		_blob(PackedVector2Array([tp, tp + Vector2(-5, -9), tp + Vector2(5, -9)]), (catches[i]["f"]["color"] as Color), INK, 1.5)



func _left_panel() -> void :
	canvas.draw_style_box(sb_paper, LEFT)
	var cx: = LEFT.get_center().x
	var x0: = LEFT.position.x
	var y: = LEFT.position.y
	var acc: Color = WORLDS[wi]["accent"]
	var boss: bool = lv["goal"] == "chefe"
	var hr: = Rect2(x0 + 10, y + 10, LEFT.size.x - 20, 52)
	canvas.draw_style_box(sbox_cached(Ui.RED if boss else acc.darkened(0.15), INK, 14, 3), hr)
	_text(Vector2(cx, y + 36), ("CHEFE · Fase %d" if boss else "Fase %d") % lvl_i, 22, Color.WHITE, LEFT.size.x, 6)
	_text(Vector2(cx, y + 55), String(WORLDS[wi]["name"]), 14, Color.WHITE, LEFT.size.x, 4)

	_text(Vector2(cx, y + 92), "Meta", 16, INK.lightened(0.35), LEFT.size.x)
	_text(Vector2(cx, y + 118), goal_text(lv) if not boss else String(species(lv["target"])["name"]), 19 if not boss else 17, INK, LEFT.size.x - 16)
	var gv: = goal_value(lv, catches)
	var gn: = float(lv["n"])
	var br: = Rect2(x0 + 22, y + 132, LEFT.size.x - 44, 22)
	canvas.draw_style_box(sbox_cached(Color(0.85, 0.8, 0.7), INK, 10, 2), br)
	var k: = clampf(gv / maxf(0.01, gn), 0.0, 1.0)
	if k > 0.02:
		canvas.draw_style_box(sbox_cached(Ui.GREEN, INK, 10, 2), Rect2(br.position, Vector2(maxf(20.0, br.size.x * k), br.size.y)))
	var gtxt: = ("%s / %s" % [kg_text(gv), kg_text(gn)]) if lv["goal"] == "peso" else "%d / %d" % [int(gv), int(gn)]
	_text(Vector2(cx, br.position.y + 17), gtxt, 15, Color.WHITE, br.size.x, 4)

	var yy: = y + 168
	if mod != "":
		var mr: = Rect2(x0 + 14, yy, LEFT.size.x - 28, 44)
		canvas.draw_style_box(sbox_cached(Color(0.3, 0.32, 0.5) if mod == "noite" else (Color(0.45, 0.55, 0.7) if mod == "chuva" else Color(0.75, 0.68, 0.45)), INK, 12, 2), mr)
		_mod_icon(mr.position + Vector2(24, 22), mod)
		_text(Vector2(mr.position.x + 44, mr.position.y + 19), String(MODS[mod]["name"]), 16, Color.WHITE, 0.0, 4)
		_text(Vector2(mr.position.x + 44, mr.position.y + 37), String(MODS[mod]["desc"]), 12, Color.WHITE, 0.0, 3)
		yy += 52

	if timed:
		var cc: = Vector2(cx, yy + 46)
		var fr: = clock / maxf(1.0, float(lv["time"]))
		canvas.draw_circle(cc, 38, Color(0.98, 0.98, 0.95))
		canvas.draw_arc(cc, 30, - PI * 0.5, - PI * 0.5 + TAU * fr, 32, Ui.RED if fr < 0.2 else Ui.GREEN, 10.0, true)
		canvas.draw_arc(cc, 38, 0, TAU, 32, INK, 3.0, true)
		_text(cc + Vector2(0, 8), "%d" % ceili(clock), 24, INK, 70)
		yy += 98
	else:
		_text(Vector2(cx, yy + 16), "Chances" if boss else "Lances", 18, INK, LEFT.size.x)
		var per: = 5
		for i in casts:
			var row: = int(i / per)
			var nrow: = mini(per, casts - row * per)
			var p: = Vector2(cx + (i % per - (nrow - 1) * 0.5) * 40.0, yy + 44 + row * 36)
			var used_i: = i < cast_n
			var col: = Color(0.6, 0.55, 0.5) if used_i else Ui.RED
			if used_i and _cast_result(i) == "pego":
				col = Ui.GREEN
			_bobber(p, 0.9, col, 0.0, used_i)
		yy += 44 + 36 * ceili(casts / float(per)) - 6
	if linha and not linha_used:
		_text(Vector2(cx, yy + 4), "Linha de Aço pronta", 13, Ui.BLUE.darkened(0.2), LEFT.size.x)

	yy += 14
	canvas.draw_line(Vector2(x0 + 20, yy), Vector2(LEFT.end.x - 20, yy), INK.lightened(0.5), 2.0)
	var room: = int((BAIT_BTN.position.y - 8 - (yy + 10)) / 40.0)
	if catches.is_empty():
		_text(Vector2(cx, yy + 30), "balde vazio", 15, INK.lightened(0.35), LEFT.size.x)
	var from: = maxi(0, catches.size() - room)
	for i in range(from, catches.size()):
		var c: Dictionary = catches[i]
		var ry: = yy + 30 + (i - from) * 40
		_fish(Vector2(x0 + 40, ry - 5), 32.0, c["f"], 1.0, time * 3.0 + i)
		_text(Vector2(x0 + 66, ry), String(c["f"]["name"]).split(" ")[0], 15, INK)
		_text(Vector2(LEFT.end.x - 14 - 70, ry), kg_text(float(c["kg"])), 13, (RARITY[c["f"]["rarity"]]["color"] as Color).darkened(0.25), 0.0)

	if _bait_ok() or bait_on:
		var on: = bait_on
		canvas.draw_style_box(sbox_cached(Color(0.95, 0.6, 0.55) if not on else Color(0.75, 0.9, 0.6), INK, 14, 3), BAIT_BTN)
		_worm(BAIT_BTN.position + Vector2(28, 26))
		_text(Vector2(BAIT_BTN.position.x + 52, BAIT_BTN.position.y + 22), "Minhocão" if not on else "Isca ativa!", 17, INK)
		_text(Vector2(BAIT_BTN.position.x + 52, BAIT_BTN.position.y + 41), ("toque: usar (%d)" % item_count("minhocao")) if not on else "mais raros", 13, INK.lightened(0.2))
	var dex_ok: = _dex_ok()
	canvas.draw_style_box(sbox_cached(Ui.BLUE if dex_ok else Color(0.6, 0.62, 0.68), INK, 14, 3), DEX_BTN)
	_book(DEX_BTN.position + Vector2(30, 27))
	_text(Vector2(DEX_BTN.position.x + 56, DEX_BTN.position.y + 25), "Peixedex", 19, Color.WHITE, 0.0, 5)
	_text(Vector2(DEX_BTN.position.x + 56, DEX_BTN.position.y + 44), "%d / %d espécies" % [dex.size(), dex_total()], 13, Color.WHITE, 0.0, 3)


func _cast_result(i: int) -> String:
	return results[i] if i < results.size() else ""


func _mod_icon(c: Vector2, m: String) -> void :
	match m:
		"chuva":
			for b: Vector3 in [Vector3(-8, 0, 9), Vector3(4, -4, 11), Vector3(12, 2, 8)]:
				canvas.draw_circle(c + Vector2(b.x, b.y - 4), b.z, Color(0.9, 0.92, 1.0))
			for i in 3:
				canvas.draw_line(c + Vector2(-8 + i * 8, 8), c + Vector2(-11 + i * 8, 16), Color(0.6, 0.85, 1.0), 2.5)
		"noite":
			canvas.draw_circle(c, 12, Color(1.0, 0.95, 0.7))
			canvas.draw_circle(c + Vector2(6, -4), 10, Color(0.3, 0.32, 0.5))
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
	var rc: = Color(0.72, 0.45, 0.22) if not rod else Color(0.55, 0.75, 0.3)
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



func _fish(c: Vector2, ln: float, f: Dictionary, dir: float, wig: float) -> void :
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
		"coroa":
			var cb: = c + Vector2(dir * rx * 0.2, - ry * 1.0)
			var w: = rx * 0.5
			var crown: = PackedVector2Array([cb + Vector2( - w, 0), cb + Vector2( - w, - ry * 0.7), cb + Vector2( - w * 0.5, - ry * 0.35), cb + Vector2(0, - ry * 0.85), 
				cb + Vector2(w * 0.5, - ry * 0.35), cb + Vector2(w, - ry * 0.7), cb + Vector2(w, 0)])
			_blob(crown, Ui.GOLD, INK, maxf(1.5, ln * 0.03))
			canvas.draw_circle(cb + Vector2(0, - ry * 0.25), ry * 0.1, Ui.RED)


func _banner() -> void :
	if phase in ["resultado", "fim", "intro"]:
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
	canvas.draw_style_box(sbox_cached(col, INK, 16, 3), r)
	_text(Vector2(r.get_center().x, r.position.y + 33), msg, 21, INK, w - 20)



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
	var zh: float = float(RARITY["comum"]["zone"]) * (ROD_K if rod else 1.0)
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
		if MODS[mod].get("dark", false) and fighting:

			var dist: = absf(fy - (zy + zh * 0.5)) - zh * 0.5
			var vis: = clampf(1.0 - dist / 0.18, 0.0, 1.0)
			vis = maxf(vis, 0.6 if fmod(time, 1.4) < 0.18 else 0.0)
			if vis < 1.0:
				canvas.draw_rect(Rect2(tr.position.x, fp.y - 34, tr.size.x, 68), Color(deep.darkened(0.3), 0.92 * (1.0 - vis)))
		if is_in and fighting:
			for k in 2:
				var sp: = fp + Vector2(cos(time * 6.0 + k * PI) * 34.0, sin(time * 6.0 + k * PI) * 14.0)
				_sparkle(sp, 6.0)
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


func _intro_card() -> void :
	var boss: bool = lv["goal"] == "chefe"
	var size: = Vector2(460, 340 if boss else 260)
	var r: = Rect2(SCENE.get_center() - size * 0.5 + Vector2(0, -20), size)
	_shade()
	_paper(r)
	var rib: = Rect2(r.position + Vector2(18, 16), Vector2(r.size.x - 36, 44))
	canvas.draw_style_box(sbox_cached(Ui.RED if boss else (WORLDS[wi]["accent"] as Color).darkened(0.1), INK, 12, 3), rib)
	_text(Vector2(rib.get_center().x, rib.position.y + 32), ("CHEFE! Fase %d" if boss else "Fase %d") % lvl_i, 26, Color.WHITE, rib.size.x, 6)
	var y: = r.position.y + 100
	if boss:
		var bf: = boss_of(wi)
		var fc: = Vector2(r.get_center().x, y + 50)
		for i in 12:
			var a: = TAU * i / 12.0 + time * 0.4
			canvas.draw_colored_polygon(PackedVector2Array([fc, fc + Vector2(cos(a - 0.12), sin(a - 0.12)) * 100.0, fc + Vector2(cos(a + 0.12), sin(a + 0.12)) * 100.0]), Color(Ui.RED, 0.15))
		_fish(fc + Vector2(0, sin(time * 3.0) * 5.0), 170.0, bf, 1.0, time * 6.0)
		y += 130
		_text(Vector2(r.get_center().x, y + 20), String(bf["name"]), 30, INK, r.size.x - 20)
		_text(Vector2(r.get_center().x, y + 52), "3 chances · a barra tem marcos: o que encheu fica", 16, INK.lightened(0.25), r.size.x - 20)
	else:
		_text(Vector2(r.get_center().x, y + 10), goal_text(lv), 32, INK, r.size.x - 20)
		var sub: = ("em %d lances" % casts) if not timed else "antes do relógio zerar"
		_text(Vector2(r.get_center().x, y + 46), sub, 20, INK.lightened(0.25), r.size.x - 20)
		if mod != "":
			_text(Vector2(r.get_center().x, y + 86), "%s: %s" % [MODS[mod]["name"], MODS[mod]["desc"]], 18, Ui.BLUE.darkened(0.3), r.size.x - 20)
	_text(Vector2(r.get_center().x, r.end.y - 16), "toque para começar", 15, INK.lightened(0.4), r.size.x - 20)


func _card() -> void :
	var f: = fish
	var df: = difficulty(f["rarity"])
	var rc: Color = df["color"]
	var k: float = clamp(pt * 5.0, 0.0, 1.0)
	var size: = Vector2(420, 350) * (0.94 + 0.06 * k)
	var r: = Rect2(SCENE.get_center() - size * 0.5 + Vector2(0, -10), size)
	_shade(k)
	_paper(r)
	var rib: = Rect2(r.position + Vector2(18, 16), Vector2(r.size.x - 36, 40))
	canvas.draw_style_box(sbox_cached(rc, INK, 12, 3), rib)
	_text(Vector2(rib.get_center().x, rib.position.y + 30), "Pegou! · %s" % df["name"], 24, Color(1, 1, 1), rib.size.x, 6)
	var fc: = r.position + Vector2(r.size.x * 0.5, 140)
	for i in 12:
		var a: = TAU * i / 12.0 + time * 0.4
		canvas.draw_colored_polygon(PackedVector2Array([fc, fc + Vector2(cos(a - 0.12), sin(a - 0.12)) * 92.0, fc + Vector2(cos(a + 0.12), sin(a + 0.12)) * 92.0]), Color(rc, 0.18))
	_fish(fc + Vector2(0, sin(time * 3.0) * 4.0), 150.0 * clamp(float(f["size"]), 0.85, 1.1), f, 1.0, time * 5.0)
	if f["rarity"] != "comum":
		for i in 4:
			_sparkle(fc + Vector2(cos(time + i * 1.6) * 110.0, sin(time * 1.3 + i * 1.6) * 60.0), 9.0)
	_text(Vector2(r.get_center().x, r.position.y + 246), f["name"], 28, INK, r.size.x - 20)
	_text(Vector2(r.get_center().x, r.position.y + 280), kg_text(kg_now), 24, INK.lightened(0.2), r.size.x - 20)
	var prize: = ("+%d Peixe" % int(df["peixe"])) if int(df["peixe"]) > 0 else ""
	if int(df["moedas"]) > 0:
		prize += ("  " if prize != "" else "") + "+%d moedas" % int(df["moedas"])
	_text(Vector2(r.get_center().x, r.position.y + 318), prize, 22, Ui.GREEN.darkened(0.25), r.size.x - 20)
	if dex_new or dex_rec:
		var tag: = r.position + Vector2(r.size.x - 70, 78)
		var sr: = Rect2(tag - Vector2(64, 18), Vector2(128, 36))
		canvas.draw_set_transform(tag, -0.2, Vector2.ONE)
		canvas.draw_style_box(sbox_cached(Ui.RED if dex_new else Ui.BLUE, INK, 10, 3), Rect2( - sr.size * 0.5, sr.size))
		_text(Vector2(0, 8), "NOVO!" if dex_new else "Recorde!", 20, Color.WHITE, 120, 4)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _miss_card() -> void :
	var size: = Vector2(400, 200)
	var r: = Rect2(SCENE.get_center() - size * 0.5 + Vector2(0, -30), size)
	_paper(r)
	_text(Vector2(r.get_center().x, r.position.y + 50), msg, 26 if msg.length() < 26 else 18, Ui.RED.darkened(0.1) if last != "fugiu" or not linha_used else Ui.BLUE.darkened(0.2), r.size.x - 20)
	_fish_shadow(r.position + Vector2(r.size.x * 0.5 + sin(time * 2.0) * 60.0, 100), 80.0, 1.0 if cos(time * 2.0) > 0 else -1.0, time * 9.0)
	var who: = "O %s mandou lembranças." % str(fish.get("name", "peixe")).split(" ")[0] if last == "fugiu" else "Isca nova, fé renovada."
	_text(Vector2(r.get_center().x, r.position.y + 160), who, 19, INK, r.size.x - 20)


func _end_card() -> void :
	var size: = Vector2(480, 340)
	var r: = Rect2(SCENE.get_center() - size * 0.5 + Vector2(0, -20), size)
	_shade()
	_paper(r)
	_text(Vector2(r.get_center().x, r.position.y + 50), msg, 32, Ui.GREEN.darkened(0.3) if win else Ui.RED.darkened(0.1), r.size.x - 20)
	for i in 3:
		var pop: = clampf(pt * 3.0 - i * 0.5, 0.0, 1.0)
		_star(Vector2(r.get_center().x + (i - 1) * 64, r.position.y + 96 - (8 if i == 1 else 0)), 26.0 * (0.6 + 0.4 * pop), i < stars and pop > 0.5)
	var n: = catches.size()
	_text(Vector2(r.get_center().x, r.position.y + 150), "%s · %d peixe%s" % [goal_text(lv), n, "" if n == 1 else "s"] if n > 0 else "Nenhum peixe. Os peixes agradecem.", 18, INK.lightened(0.2), r.size.x - 20)
	var show: = mini(n, 6)
	for i in show:
		var x: = r.get_center().x + (i - (show - 1) * 0.5) * 70.0
		_fish(Vector2(x, r.position.y + 200 + sin(time * 3.0 + i) * 5.0), 48.0, catches[n - show + i]["f"], 1.0, time * 6.0 + i)
	var rw: = rewards_for(catches)
	_chip(Vector2(r.get_center().x - 64, r.position.y + 280), "%d" % rw["peixe"], Ui.RES_COLOR.get("peixe", Color(0.5, 0.75, 0.95)), "peixe")
	_chip(Vector2(r.get_center().x + 64, r.position.y + 280), "%d" % rw["moedas"], Ui.GOLD, "moeda")
	if not new_ids.is_empty():
		_text(Vector2(r.get_center().x, r.end.y - 12), "+%d na Peixedex!" % new_ids.size(), 16, Ui.BLUE.darkened(0.2), r.size.x - 20)



func _dex_card() -> void :
	var ext: = _ext()
	canvas.draw_rect(ext, Color(0, 0, 0, 0.5))
	var r: = DEX_CARD
	_paper(r)
	_text(Vector2(r.get_center().x, r.position.y + 42), "Peixedex", 34, INK, r.size.x)
	_text(Vector2(r.get_center().x, r.position.y + 68), "%d de %d espécies · toque para fechar" % [dex.size(), dex_total()], 16, INK.lightened(0.3), r.size.x)
	var cw: = (r.size.x - 40) / 4.0
	for w in 4:
		var x0: = r.position.x + 20 + w * cw
		var hr: = Rect2(x0 + 4, r.position.y + 84, cw - 8, 34)
		canvas.draw_style_box(sbox_cached((WORLDS[w]["accent"] as Color).darkened(0.1), INK, 10, 2), hr)
		_text(Vector2(hr.get_center().x, hr.position.y + 24), String(WORLDS[w]["name"]), 16, Color.WHITE, hr.size.x, 4)
		var list: Array = FISH[w]
		for i in list.size():
			var f: Dictionary = list[i]
			var y: = r.position.y + 130 + i * 67
			var got: Dictionary = dex.get(f["id"], {})
			var row: = Rect2(x0 + 4, y, cw - 8, 61)
			var boss: bool = f["rarity"] == "chefe"
			canvas.draw_style_box(sbox_cached(Color(1, 0.9, 0.88) if boss else Color(1, 1, 1, 0.6), Color(0, 0, 0, 0.2), 10, 2), row)
			if got.is_empty():
				_fish(row.position + Vector2(36, 31), 46.0, {"color": Color(0.35, 0.33, 0.38), "color2": Color(0.25, 0.23, 0.28), "size": 1.0}, 1.0, 0.0)
				_text(row.position + Vector2(70, 27), "???", 17, INK.lightened(0.4))
				_text(row.position + Vector2(70, 48), String(RARITY[f["rarity"]]["name"]), 13, (RARITY[f["rarity"]]["color"] as Color).darkened(0.1))
			else:
				_fish(row.position + Vector2(36, 31), 46.0, f, 1.0, time * 3.0 + i)
				_text(row.position + Vector2(70, 26), String(f["name"]), 14, INK, 0.0)
				_text(row.position + Vector2(70, 47), "x%d · %s" % [int(got.get("n", 0)), kg_text(float(got.get("kg", 0.0)))], 13, (RARITY[f["rarity"]]["color"] as Color).darkened(0.25))
