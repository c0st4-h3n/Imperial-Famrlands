extends "res://scripts/minigames/base.gd"













const DADOS = preload("res://scripts/minigames/expedicao_dados.gd")
const ART = preload("res://scripts/minigames/expedicao_arte.gd")

const INFO: = {"name": "Expedição", "genre": "roguelike de texto", "level": 2, "island": "", 
	"desc": "Leve até 3 bichos pelo Brejo, pela Mina e pela Torre do Corvo. Uma bênção por andar.", 
	"cost": {"energia": 1}, "hint": "moedas, ovos, leite, relíquias e, na Toca do Barão, uma Chave de Ponte"}

const MAX_TEAM: = 3
const MAX_ROUNDS: = 60
const DELAY: = 0.42
const CHAVE_LEVEL: = 12
const OIL_PER_FLOOR: = 6
const DIFF_TIER: = 0.33
const DIFF_FLOOR: = 0.5
const PREVIEW_LEVELS: = [1, 4, 6, 14, 15, 26]

const WORLDS: = [
	{"name": "Brejo", "from": 1, "to": 12, "stars_needed": 0, "bg": Color(0.24, 0.42, 0.34), "accent": Color(0.55, 0.85, 0.4)}, 
	{"name": "Mina", "from": 13, "to": 24, "stars_needed": 18, "bg": Color(0.14, 0.1, 0.08), "accent": Color(1.0, 0.75, 0.25)}, 
	{"name": "Torre do Corvo", "from": 25, "to": 36, "stars_needed": 42, "bg": Color(0.16, 0.14, 0.26), "accent": Color(0.75, 0.55, 0.98)}, 
]
const SHOP: = [
	{"id": "cantil", "name": "Cantil de Leite", "kind": "perm", "price": 10, 
		"desc": "Relíquia: o descanso entre andares cura o dobro."}, 
	{"id": "lanterna", "name": "Lanterna de Vagalume", "kind": "perm", "price": 8, 
		"desc": "Relíquia: +60% de óleo nas fases no escuro e +25% de ouro."}, 
	{"id": "mochila", "name": "Mochila de Explorador", "kind": "mecanica", "price": 15, 
		"desc": "+1 espaço de relíquia: leve 2 relíquias em cada expedição."}, 
	{"id": "cinto", "name": "Cinto de Relíquias", "kind": "mecanica", "price": 30, 
		"desc": "+1 espaço de relíquia (com a Mochila, 3 por expedição)."}, 
	{"id": "racao", "name": "Ração Reforçada", "kind": "boost", "price": 3, "n": 2, 
		"desc": "Ligue antes de partir: +25% de vida máxima para a equipe numa expedição."}, 
	{"id": "dado", "name": "Dado de Osso", "kind": "boost", "price": 2, "n": 2, 
		"desc": "Sorteia de novo as bênçãos oferecidas num andar."}, 
]

static var _levels: Array = []


static func levels() -> Array:
	if _levels.is_empty():
		_levels = DADOS.build_levels()
	return _levels


var phase: = "team"
var lv: = {}
var run: = {}
var cands: Array = []
var picked: Array = []
var relic_on: Array = []
var curse_on: Array = []
var racao_on: = false
var owned: Array = []
var slots: = 1
var team: Array = []
var enemy: = {}
var queue: Array = []
var logs: Array = []
var offers: Array = []
var ev_kind: = ""
var ev_opts: Array = []
var picks_left: = 0
var rerolled: = false
var hover: = -1
var step_t: = 0.0
var phase_t: = 0.0
var speed: = 1.0
var auto: = false
var auto_t: = 0.0
var t: = 0.0
var hint_txt: = ""
var end_info: = {}
var new_relic: = ""

var d_hp: Array = []
var d_max: Array = []
var d_ehp: = 0
var d_shield: = 0
var d_oil: = -1
var d_gold: = 0
var d_cleared: = 0
var fx_lunge: = PackedFloat32Array([0, 0, 0, 0, 0, 0])
var fx_hit: = PackedFloat32Array([0, 0, 0, 0, 0, 0])
var floaters: Array = []
var canvas: Control
var bg_layer: Control
var art: ART
var go_btn: Button
var speed_btn: Button
var take_btn: Button
var dice_btn: Button
var font: Font
var hits: Array = []
var sb_card: StyleBoxFlat
var sb_card_on: StyleBoxFlat
var sb_card_off: StyleBoxFlat
var sb_log: StyleBoxFlat
var sb_shadow: StyleBoxFlat
var sb_chip: StyleBoxFlat
var sb_chip_on: StyleBoxFlat
var sb_curse_on: StyleBoxFlat

const INK: = Color(0.2, 0.1, 0.07)




static func role_of(kind: String) -> String:
	if DADOS.ROLE_OF.has(kind):
		return DADOS.ROLE_OF[kind]
	var lk: Dictionary = D.ANIMALS[kind].get("look", {}) if D.ANIMALS.has(kind) else {}
	var body_t: = String(lk.get("body", ""))
	var fat: = float(lk.get("fat", 0.25))
	if body_t in ["ave", "mole"]:
		return "cura"
	if body_t == "aquatico" or (body_t == "quadrupede" and fat >= 0.33):
		return "tanque"
	return "dano"


static func unit_for(kind: String, lvl: int, name: String) -> Dictionary:
	var role: = role_of(kind)
	var s: Array = DADOS.STATS.get(kind, DADOS.ROLE_STATS[role])
	var hp: = int(round(s[0] * (1.0 + 0.4 * (lvl - 1))))
	var col: = Color(0.8, 0.68, 0.5)
	if kind == "galinha" or kind == "vaca":
		col = Color(1.0, 0.97, 0.9) if kind == "galinha" else Color(0.98, 0.97, 0.95)
	elif D.ANIMALS.has(kind) and D.ANIMALS[kind].has("look"):
		col = D.ANIMALS[kind]["look"].get("color", col)
	return {"name": name, "kind": kind, "role": role, "lvl": lvl, "hp": hp, "max": hp, 
		"atk": int(round(s[1] * (1.0 + 0.3 * (lvl - 1)))), "spd": int(s[2]), "color": col}



static func emperor_hen() -> Dictionary:
	var u: = unit_for("galinha", 1, "Galinha do Imperador")
	u["hp"] = 30;u["max"] = 30;u["atk"] = 5;u["spd"] = 5
	u["color"] = Color(1.0, 0.86, 0.45)
	return u



static func make_cart(tier: int) -> Dictionary:
	var hp: = 50 + tier * 9
	return {"name": "Carroça", "kind": "carroca", "role": "carroca", "lvl": 1, "hp": hp, "max": hp, "atk": 0, "spd": 0, 
		"color": Color(0.72, 0.48, 0.25)}



static func candidates(animals: Array, items: Dictionary) -> Array:
	var out: = []
	var count: = {}
	for a: Dictionary in animals:
		var kind: String = a["kind"]
		var home: int = int(a["home"])
		var lvl: = 1
		if items.has(home):
			lvl = int(items[home].get("level", 1))
		count[kind] = count.get(kind, 0) + 1
		var nm: String = D.ANIMALS[kind]["name"] if D.ANIMALS.has(kind) else kind.capitalize()
		if count[kind] > 1:
			nm += " %d" % count[kind]
		var u: = unit_for(kind, lvl, nm)
		u["aid"] = int(a["id"])
		out.append(u)
	out.sort_custom( func(x: Dictionary, y: Dictionary) -> bool: return power(x) > power(y))
	return out


static func power(u: Dictionary) -> float:
	return u["max"] * 0.5 + u["atk"] * 4.0 + u["spd"]



static func make_team(chosen: Array) -> Array:
	var out: = []
	for u: Dictionary in chosen.slice(0, MAX_TEAM):
		out.append(u.duplicate())
	if out.is_empty():
		out.append(emperor_hen())
	return out



static func auto_team(cs: Array) -> Array:
	var out: = []
	if cs.is_empty():
		return out
	out.append(0)
	for want: String in ["tanque", "cura", "dano"]:
		if out.size() >= MAX_TEAM:
			break
		var has: = false
		for i: int in out:
			if cs[i]["role"] == want:
				has = true
		if has:
			continue
		for i in cs.size():
			if not i in out and cs[i]["role"] == want:
				out.append(i)
				break
	for i in cs.size():
		if out.size() >= MAX_TEAM:
			break
		if not i in out:
			out.append(i)
	return out


static func base_mods() -> Dictionary:
	return {"dmg": 1.0, "atk": 0, "shield": 0, "extra": 0.0, "taken": 1.0, "crit": 0.05, "regen": 0, 
		"steal": 0.0, "stun": 0.0, "thorns": 0.0, "revive": 0, "heal": 1.0, "rest": 0.1, "offers": 3, 
		"e_atk": 1.0, "e_hp": 1.0, "oil": -1, "gold": 1.0, "falls": 0}




static func diff_of(tier: int, i: int) -> float:
	var k: = tier - 1
	return 1.0 + mini(k, 24) * DIFF_TIER + maxi(0, k - 24) * DIFF_TIER * 0.6 + i * DIFF_FLOOR


static func make_enemy(kind: String, x: float, elite: = false, e_hp: = 1.0, e_atk: = 1.0) -> Dictionary:
	var e: Dictionary = DADOS.ENEMIES[kind]
	var hp: = int(round((10 + x * 7 + x * x * 2.0) * float(e["hp"]) * (1.45 if elite else 1.0) * e_hp))
	var atk: = int(round((2 + x * 1.9 + x * x * 0.04) * float(e["atk"]) * (1.15 if elite else 1.0) * e_atk))
	var nm: String = e["name"]
	if elite:
		nm = "Grande " + nm
	return {"kind": kind, "name": nm, "hp": hp, "max": hp, "atk": maxi(1, atk), "boss": bool(e.get("boss", false)), 
		"elite": elite, "trait": String(e.get("trait", "")), "rage": false}



static func enemy_at(l: Dictionary, i: int, m: Dictionary) -> Dictionary:
	var dg: Dictionary = DADOS.DUNGEONS[int(l["world"])]
	var x: = diff_of(int(l["tier"]), i)
	var ft: String = l["plan"][i]
	if ft == "chefe":
		return make_enemy(l["boss"], x, false, m["e_hp"], m["e_atk"])
	var ens: Array = dg["enemies"]
	return make_enemy(ens[(int(l["tier"]) + i) % ens.size()], x, ft == "elite", m["e_hp"], m["e_atk"])


static func apply_blessing(id: String, tm: Array, m: Dictionary) -> void :
	match id:
		"ovo": m["dmg"] += 0.3
		"leite":
			for u: Dictionary in tm:
				if u["hp"] > 0:
					u["hp"] = mini(u["max"], u["hp"] + maxi(1, roundi(u["max"] * 0.35)))
		"lama": m["shield"] += 20
		"suina": m["atk"] += 3
		"pena": m["extra"] += 0.2
		"casca": m["taken"] *= 0.8
		"milho": m["crit"] += 0.15
		"alface": m["regen"] += 3
		"trufa": m["steal"] += 0.2
		"la":
			for u: Dictionary in tm:
				u["max"] += 20
				if u["hp"] > 0:
					u["hp"] += 20
		"sino": m["stun"] += 0.12
		"pimenta": m["thorns"] += 0.3
		"abobora": m["revive"] += 1
		"chifre":
			for u: Dictionary in tm:
				if u["role"] == "tanque":
					var add: = roundi(u["max"] * 0.4)
					u["max"] += add
					if u["hp"] > 0:
						u["hp"] += add
			m["chifre"] = int(m.get("chifre", 0)) + 1
		"ninho": m["heal"] *= 2.0


static func apply_relic(id: String, tm: Array, m: Dictionary) -> void :
	match id:
		"cantil": m["rest"] = 0.2
		"lanterna": m["gold"] *= 1.25
		"gosma": m["regen"] += 2
		"monoculo": m["dmg"] += 0.15
		"picareta": m["atk"] += 2
		"capacete": m["shield"] += 15
		"asa": m["extra"] += 0.12
		"pena_conde": m["revive"] += 1


static func apply_curse(id: String, m: Dictionary) -> void :
	match id:
		"furia": m["e_atk"] *= 1.25
		"couro": m["e_hp"] *= 1.3
		"fome": m["rest"] = 0.0
		"pobreza": m["offers"] = 2


static func curse_bonus(curses: Array) -> float:
	var b: = 0.0
	for c: String in curses:
		b += float(DADOS.CURSES[c]["bonus"])
	return b



static func offer(r: RandomNumberGenerator, n: = 3) -> Array:
	var pool: Array = DADOS.BLESS_ORDER.duplicate()
	var out: = []
	for i in n:
		out.append(pool.pop_at(r.randi() % pool.size()))
	return out


static func team_frac(tm: Array) -> float:
	var hp: = 0
	var mx: = 0
	for u: Dictionary in tm:
		hp += u["hp"]
		mx += u["max"]
	return hp / float(maxi(1, mx))


static func has_role(tm: Array, role: String) -> bool:
	for u: Dictionary in tm:
		if u["role"] == role and u["hp"] > 0:
			return true
	return false



static func auto_choice(choices: Array, tm: Array, m: Dictionary) -> int:
	const PRIO: = {"ovo": 40, "suina": 36, "casca": 33, "trufa": 30, "lama": 28, "pena": 27, "milho": 25, 
		"la": 24, "alface": 22, "pimenta": 20, "sino": 18, "leite": 10, "abobora": 26, "chifre": 12, "ninho": 12}
	var low: = team_frac(tm) < 0.55
	var best: = 0
	var best_v: = -1.0
	for i in choices.size():
		var id: String = choices[i]
		var v: float = PRIO.get(id, 0)
		if low and id == "leite":
			v = 100.0
		if low and id == "la":
			v += 20.0
		if id == "abobora" and m["revive"] > 0:
			v = 5.0
		if id == "chifre" and has_role(tm, "tanque"):
			v = 31.0
		if id == "ninho" and has_role(tm, "cura"):
			v = 29.0
		if v > best_v:
			best_v = v
			best = i
	return best


static func _line(lines: Dictionary, kind: String, r: RandomNumberGenerator, a: String, b: String, d: int) -> String:
	var opts: Array = lines.get(kind, lines.get("", ["{a} bate em {b}: -{d}"]))
	var s: String = opts[r.randi() % opts.size()]
	return s.format({"a": a, "b": b, "d": d})


static func _ev(type: String, text: String, src: int, dst: int, dmg: int, crit: bool, tm: Array, en: Dictionary, shield: int, m: Dictionary) -> Dictionary:
	var hp: = []
	var mx: = []
	for u: Dictionary in tm:
		hp.append(u["hp"])
		mx.append(u["max"])
	return {"type": type, "text": text, "src": src, "dst": dst, "dmg": dmg, "crit": crit, "hp": hp, "max": mx, 
		"ehp": en["hp"], "shield": shield, "oil": m["oil"]}


static func alive(tm: Array) -> Array:
	var out: = []
	for i in tm.size():
		if tm[i]["hp"] > 0:
			out.append(i)
	return out



static func lost(tm: Array) -> bool:
	var fighters: = false
	for u: Dictionary in tm:
		if u["role"] == "carroca":
			if u["hp"] <= 0:
				return true
		elif u["hp"] > 0:
			fighters = true
	return not fighters



static func pick_target(tm: Array, r: RandomNumberGenerator) -> int:
	var total: = 0.0
	var al: = alive(tm)
	for i: int in al:
		total += _weight(tm[i])
	var x: = r.randf() * total
	for i: int in al:
		x -= _weight(tm[i])
		if x <= 0.0:
			return i
	return al[al.size() - 1]


static func _weight(u: Dictionary) -> float:
	match String(u["role"]):
		"tanque": return 3.0
		"carroca": return 1.5
	return 1.0


static func _most_hurt(tm: Array) -> int:
	var best: = -1
	var best_f: = 0.999
	for i in tm.size():
		var u: Dictionary = tm[i]
		if u["hp"] <= 0:
			continue
		var f: float = u["hp"] / float(maxi(1, u["max"]))
		if f < best_f:
			best_f = f
			best = i
	return best



static func _down(tm: Array, i: int, m: Dictionary, out: Array, en: Dictionary, shield: int) -> void :
	var u: Dictionary = tm[i]
	if u["hp"] > 0:
		return
	if m["revive"] > 0 and u["role"] != "carroca":
		m["revive"] -= 1
		u["hp"] = maxi(1, u["max"] / 2)
		out.append(_ev("heal", "%s levantou com a Abóbora Reserva!" % u["name"], -9, i, 0, false, tm, en, shield, m))
	else:
		m["falls"] += 1
		var txt: = "A Carroça do Tesouro quebrou!" if u["role"] == "carroca" else "%s desmaiou de forma dramática." % u["name"]
		out.append(_ev("fall", txt, -9, i, 0, false, tm, en, shield, m))




static func fight(tm: Array, en: Dictionary, m: Dictionary, r: RandomNumberGenerator) -> Array:
	var out: = []
	var shield: int = m["shield"]
	if shield > 0:
		out.append(_ev("info", "A lama vira escudo: %d" % shield, -9, -2, 0, false, tm, en, shield, m))
	if en["trait"] != "":
		out.append(_ev("info", "%s: %s." % [en["name"], DADOS.TRAIT_NAME[en["trait"]]], -9, -1, 0, false, tm, en, shield, m))
	var rnd: = 0
	while true:
		rnd += 1

		if int(m["oil"]) > 0:
			m["oil"] -= 1
			if m["oil"] == 0:
				out.append(_ev("dark", "O óleo do lampião acabou! Tudo escuro.", -9, -2, 0, false, tm, en, shield, m))
		elif int(m["oil"]) == 0:
			for i in tm.size():
				var u0: Dictionary = tm[i]
				if u0["hp"] > 0:
					u0["hp"] = maxi(0, u0["hp"] - maxi(1, roundi(u0["max"] * 0.06)))
			out.append(_ev("dark", "No escuro, todo mundo tropeça e se machuca.", -9, -2, 0, false, tm, en, shield, m))
			for i in tm.size():
				_down(tm, i, m, out, en, shield)
			if lost(tm):
				out.append(_ev("lose", "A equipe se perdeu no escuro.", -9, -2, 0, false, tm, en, shield, m))
				return out

		for i in tm.size():
			var u: Dictionary = tm[i]
			if u["hp"] <= 0 or u["role"] == "carroca":
				continue
			var role: String = u["role"]
			var hits_n: = 2 if r.randf() < u["spd"] * 0.03 + m["extra"] else 1
			for h in hits_n:
				if en["hp"] <= 0:
					break
				if en["trait"] == "dodge" and r.randf() < 0.18:
					out.append(_ev("miss", "%s erra: %s desviou!" % [u["name"], en["name"]], i, -1, 0, false, tm, en, shield, m))
					continue
				var crit: bool = r.randf() < m["crit"] + (0.08 if role == "dano" else 0.0)
				var mul: float = m["dmg"] * (1.2 if role == "dano" else (0.8 if role == "cura" else 1.0))
				var dmg: = maxi(1, roundi((u["atk"] + m["atk"]) * mul * r.randf_range(0.85, 1.15) * (2.0 if crit else 1.0) * (0.7 if en["trait"] == "armor" else 1.0)))
				en["hp"] = maxi(0, en["hp"] - dmg)
				var txt: = _line(DADOS.TEAM_LINES, u["kind"], r, u["name"], en["name"], dmg)
				if crit:
					txt = "CRÍTICO! " + txt
				elif h == 1:
					txt = "De novo! " + txt
				if m["steal"] > 0.0 and u["hp"] < u["max"]:
					u["hp"] = mini(u["max"], u["hp"] + maxi(1, roundi(dmg * m["steal"])))
				if en["trait"] == "thorns":
					var back: = maxi(1, roundi(dmg * 0.15))
					u["hp"] = maxi(1, u["hp"] - back)
					txt += " (espinho: -%d)" % back
				out.append(_ev("hit", txt, i, -1, dmg, crit, tm, en, shield, m))
		if en["hp"] <= 0:
			out.append(_ev("win", "%s foi derrotado! Andar limpo." % en["name"], -9, -1, 0, false, tm, en, shield, m))
			return out

		for i in tm.size():
			var u2: Dictionary = tm[i]
			if u2["hp"] <= 0 or u2["role"] != "cura":
				continue
			var tg: = _most_hurt(tm)
			if tg < 0:
				break
			var v: Dictionary = tm[tg]
			var amt: = mini(maxi(2, roundi((u2["atk"] * 0.7 + 2) * m["heal"])), v["max"] - v["hp"])
			v["hp"] += amt
			var who: String = "a Carroça" if v["role"] == "carroca" else String(v["name"])
			out.append(_ev("heal", _line({"": DADOS.HEAL_LINES}, "", r, u2["name"], who, amt), i, tg, amt, false, tm, en, shield, m))

		if m["regen"] > 0:
			var healed: = 0
			for u3: Dictionary in tm:
				if u3["hp"] > 0 and u3["hp"] < u3["max"]:
					u3["hp"] = mini(u3["max"], u3["hp"] + m["regen"])
					healed += 1
			if healed > 0:
				out.append(_ev("heal", "Todo mundo se cura +%d" % m["regen"], -9, -2, m["regen"], false, tm, en, shield, m))

		if r.randf() < m["stun"]:
			out.append(_ev("info", "%s ouviu o sino, ficou tonto e perdeu a vez." % en["name"], -9, -1, 0, false, tm, en, shield, m))
			continue
		if en["boss"] and not en["rage"] and en["hp"] * 2 < en["max"]:
			en["rage"] = true
			en["atk"] = roundi(en["atk"] * 1.3)
			out.append(_ev("info", "%s ficou FURIOSO! Bate mais forte agora." % en["name"], -1, -2, 0, false, tm, en, shield, m))
		var mul2: = 1.0 + maxf(0.0, rnd - (12 if en["boss"] else 8)) * 0.25
		var n_atk: = 2 if en["trait"] == "double" else 1
		for a in n_atk:
			if lost(tm):
				break
			var area: bool = en["boss"] and rnd % 3 == 0 and a == 0
			var targets: Array = alive(tm) if area else [pick_target(tm, r)]
			if area:
				out.append(_ev("info", "%s se enfurece e ataca todo mundo!" % en["name"], -1, -2, 0, false, tm, en, shield, m))
			for ti: int in targets:
				var u4: Dictionary = tm[ti]
				if u4["hp"] <= 0:
					continue
				var dmg2: = maxi(1, roundi(en["atk"] * mul2 * r.randf_range(0.85, 1.15) * m["taken"] * (0.7 if area else 1.0)
					* (0.6 if n_atk == 2 else 1.0) * (0.85 if u4["role"] == "tanque" else 1.0)))
				var absorbed: = mini(shield, dmg2)
				shield -= absorbed
				var real: = dmg2 - absorbed
				u4["hp"] = maxi(0, u4["hp"] - real)
				var who2: String = "a Carroça" if u4["role"] == "carroca" else String(u4["name"])
				var txt2: = _line(DADOS.ENEMY_LINES, en["kind"], r, en["name"], who2, real)
				if absorbed > 0:
					txt2 += " (o escudo segurou %d)" % absorbed
				if en["trait"] == "vamp" and real > 0:
					en["hp"] = mini(en["max"], en["hp"] + maxi(1, roundi(real * 0.3)))
				if m["thorns"] > 0.0:
					en["hp"] = maxi(0, en["hp"] - maxi(1, roundi(dmg2 * m["thorns"])))
				out.append(_ev("ehit", txt2, -1, ti, real, false, tm, en, shield, m))
				_down(tm, ti, m, out, en, shield)
		if en["hp"] <= 0:
			out.append(_ev("win", "A pimenta ardeu: %s foi derrotado!" % en["name"], -9, -1, 0, false, tm, en, shield, m))
			return out
		if lost(tm):
			var why: = "A carroça quebrou. Sem tesouro, sem expedição." if not alive(tm).is_empty() else "A equipe caiu no andar. Que vexame heroico."
			out.append(_ev("lose", why, -9, -2, 0, false, tm, en, shield, m))
			return out
		if rnd >= MAX_ROUNDS:
			for u5: Dictionary in tm:
				u5["hp"] = 0
			out.append(_ev("lose", "Todo mundo dormiu de cansaço. Fim da expedição.", -9, -2, 0, false, tm, en, shield, m))
			return out
	return out



static func rest(tm: Array, k: = 0.1) -> void :
	if k <= 0.0:
		return
	for u: Dictionary in tm:
		if u["hp"] > 0:
			u["hp"] = mini(u["max"], u["hp"] + maxi(1, roundi(u["max"] * k)))



static func relic_slots(prog: Dictionary) -> int:
	var un: Array = prog.get("unlocked", [])
	return 1 + (1 if "mochila" in un else 0) + (1 if "cinto" in un else 0)



static func owned_relics(prog: Dictionary) -> Array:
	var un: Array = prog.get("unlocked", [])
	var found: Array = prog.get("meta", {}).get("relics", [])
	var out: = []
	for id: String in DADOS.RELIC_ORDER:
		if id in un or id in found:
			out.append(id)
	return out


static func auto_relics(own: Array, n: int, l: Dictionary) -> Array:
	var order: = ["monoculo", "picareta", "pena_conde", "capacete", "cantil", "asa", "gosma", "lanterna"]
	if l.get("variant", "") == "lampiao":
		order.push_front("lanterna")
	var out: = []
	for id: String in order:
		if out.size() < n and id in own and not id in out:
			out.append(id)
	return out


static func new_run(li: int, chosen: Array, relics: Array, curses: Array, racao: = false) -> Dictionary:
	var l: Dictionary = levels()[clampi(li, 1, levels().size()) - 1]
	var tm: = make_team(chosen)
	var m: = base_mods()
	if racao:
		for u: Dictionary in tm:
			u["max"] = roundi(u["max"] * 1.25)
			u["hp"] = u["max"]
	for id: String in relics:
		apply_relic(id, tm, m)
	for c: String in curses:
		apply_curse(c, m)
	if l["variant"] == "escolta":
		tm.append(make_cart(int(l["tier"])))
	if l["variant"] == "lampiao":
		m["oil"] = int(round(int(l["floors"]) * OIL_PER_FLOOR * (1.6 if "lanterna" in relics else 1.0)))
	return {"li": li, "lv": l, "team": tm, "mods": m, "i": 0, "gold": 0, "cleared": 0, "got": {}, "relics": relics.duplicate(), 
		"curses": curses.duplicate(), "won": false, "over": false, "picks": int(l["world"])}


static func floor_type(rn: Dictionary) -> String:
	return String(rn["lv"]["plan"][mini(int(rn["i"]), int(rn["lv"]["floors"]) - 1)])


static func gold_drop(l: Dictionary, i: int, m: Dictionary) -> int:
	var g: = 3.0 + diff_of(int(l["tier"]), i)
	var ft: String = l["plan"][i]
	if ft == "elite":
		g *= 2.0
	elif ft == "chefe":
		g *= 4.0
	return int(round(g * m["gold"]))



static func fight_floor(rn: Dictionary, r: RandomNumberGenerator) -> Array:
	var en: = enemy_at(rn["lv"], rn["i"], rn["mods"])
	rn["enemy"] = en
	var lg: = fight(rn["team"], en, rn["mods"], r)
	if en["hp"] > 0:
		rn["over"] = true
	else:
		rn["cleared"] += 1
		rn["gold"] += gold_drop(rn["lv"], rn["i"], rn["mods"])
	return lg



static func advance(rn: Dictionary) -> void :
	rn["i"] += 1
	if rn["i"] >= int(rn["lv"]["floors"]):
		rn["won"] = true
		rn["over"] = true
		return
	rest(rn["team"], rn["mods"]["rest"])


static func choose_bless(rn: Dictionary, id: String) -> void :
	apply_blessing(id, rn["team"], rn["mods"])
	rn["got"][id] = int(rn["got"].get(id, 0)) + 1



static func event_options(rn: Dictionary, kind: String, r: RandomNumberGenerator) -> Array:
	var x: = diff_of(int(rn["lv"]["tier"]), int(rn["i"]))
	var p: = int(round(8 + x * 1.6))
	var tm: Array = rn["team"]
	var out: = []
	match kind:
		"mercador":
			var bl: = offer(r, 2)
			for k in 2:
				var b: Dictionary = DADOS.BLESS[bl[k]]
				out.append({"id": "compra", "bless": bl[k], "price": p + k * 2, "name": b["name"], "desc": b["desc"], "icon": "bless"})
			if int(rn["mods"]["oil"]) >= 0:
				out.append({"id": "oleo", "price": maxi(2, p / 2), "name": "Óleo de lampião", "desc": "+10 rodadas de luz.", "icon": "oleo"})
			else:
				out.append({"id": "petisco", "price": maxi(2, p / 2), "name": "Petisco", "desc": "Cura 30% da vida de todo mundo.", "icon": "cura"})
			out.append({"id": "embora", "price": 0, "name": "Ir embora", "desc": "Guardar o ouro para depois.", "icon": "embora"})
		"santuario":
			out.append({"id": "rezar", "price": 0, "name": "Rezar", "desc": "Quem caiu volta com 30% da vida; os outros curam 20%.", "icon": "cura"})
			out.append({"id": "pacto", "price": 0, "name": "Pacto Esquisito", "desc": "Todos perdem 25% da vida, mas ganham 2 bênçãos sorteadas.", "icon": "pacto"})
			out.append({"id": "oferenda", "price": p, "name": "Oferenda", "desc": "+2 de ataque e 10% menos dano até o fim.", "icon": "ouro"})
		"armadilha":
			var spd: = 0
			for u: Dictionary in tm:
				if u["hp"] > 0:
					spd = maxi(spd, int(u["spd"]))
			var ch: = clampf(0.35 + spd * 0.05, 0.35, 0.85)
			out.append({"id": "pular", "price": 0, "name": "Pular por cima", "desc": "Cada um perde 12% da vida.", "icon": "embora"})
			out.append({"id": "desarmar", "price": 0, "chance": ch, "name": "Desarmar", "desc": "%d%% de chance: ganha ouro. Se falhar, todos perdem 25%%." % roundi(ch * 100), "icon": "armadilha"})
			if has_role(tm, "tanque"):
				out.append({"id": "tanque", "price": 0, "name": "Tanque na frente", "desc": "O tanque segura tudo: perde 35% da vida.", "icon": "tanque"})
			out.append({"id": "ouro", "price": maxi(1, int(ceil(int(rn["gold"]) / 2.0))), "name": "Jogar ouro", "desc": "Metade do ouro trava a armadilha. Ninguém se machuca.", "icon": "ouro"})
	return out


static func can_take(rn: Dictionary, opt: Dictionary) -> bool:
	return int(opt.get("price", 0)) <= int(rn["gold"]) and (opt["id"] != "ouro" or int(rn["gold"]) >= 1)


static func _hurt_all(tm: Array, k: float) -> void :
	for u: Dictionary in tm:
		if u["hp"] > 0:
			u["hp"] = maxi(1, u["hp"] - maxi(1, roundi(u["max"] * k)))



static func apply_event(rn: Dictionary, opt: Dictionary, r: RandomNumberGenerator) -> String:
	var tm: Array = rn["team"]
	var m: Dictionary = rn["mods"]
	var x: = diff_of(int(rn["lv"]["tier"]), int(rn["i"]))
	rn["gold"] -= int(opt.get("price", 0))
	rn["cleared"] += 1
	var txt: = ""
	match String(opt["id"]):
		"compra":
			choose_bless(rn, opt["bless"])
			txt = "Comprou %s do mercador." % DADOS.BLESS[opt["bless"]]["name"]
		"petisco":
			for u: Dictionary in tm:
				if u["hp"] > 0:
					u["hp"] = mini(u["max"], u["hp"] + roundi(u["max"] * 0.3))
			txt = "Petisco do mercador: todo mundo comeu e melhorou."
		"oleo":
			m["oil"] = maxi(0, int(m["oil"])) + 10
			txt = "Óleo novo no lampião: +10 rodadas de luz."
		"embora":
			txt = "O mercador ficou ofendido, mas tudo bem."
		"rezar":
			for u: Dictionary in tm:
				if u["hp"] <= 0:
					u["hp"] = maxi(1, roundi(u["max"] * 0.3))
				else:
					u["hp"] = mini(u["max"], u["hp"] + roundi(u["max"] * 0.2))
			txt = "O santuário brilhou. Todo mundo de pé!"
		"pacto":
			for u: Dictionary in tm:
				if u["hp"] > 0:
					u["hp"] = maxi(1, u["hp"] - roundi(u["hp"] * 0.25))
			var bl: = offer(r, 2)
			for id: String in bl:
				choose_bless(rn, id)
			txt = "Pacto feito: %s e %s." % [DADOS.BLESS[bl[0]]["short"], DADOS.BLESS[bl[1]]["short"]]
		"oferenda":
			m["atk"] += 2
			m["taken"] *= 0.9
			txt = "A oferenda agradou: +2 de ataque e casca mais grossa."
		"pular":
			_hurt_all(tm, 0.12)
			txt = "Pularam a armadilha. Uns tropeções, nada grave."
		"desarmar":
			if r.randf() < float(opt.get("chance", 0.5)):
				var g: = int(round(6 + x))
				rn["gold"] += g
				txt = "Desarmada! E ainda tinha %d de ouro escondido." % g
			else:
				_hurt_all(tm, 0.25)
				txt = "PLAFT! A armadilha fechou no focinho de todo mundo."
		"tanque":
			var best: = -1
			for i in tm.size():
				if tm[i]["role"] == "tanque" and tm[i]["hp"] > 0 and (best < 0 or tm[i]["hp"] > tm[best]["hp"]):
					best = i
			if best >= 0:
				var u: Dictionary = tm[best]
				u["hp"] = maxi(1, u["hp"] - roundi(u["max"] * 0.35))
				txt = "%s passou na frente e aguentou tudo." % u["name"]
		"ouro":
			txt = "O ouro travou a armadilha. Que desperdício brilhante."
	return txt



static func auto_event(rn: Dictionary, opts: Array) -> int:
	var tm: Array = rn["team"]
	var frac: = team_frac(tm)
	var idx: = {}
	for i in opts.size():
		idx[opts[i]["id"]] = i
	var fallen: = false
	for u: Dictionary in tm:
		if u["hp"] <= 0:
			fallen = true
	if idx.has("petisco") or idx.has("compra"):
		var left: = int(rn["lv"]["floors"]) - int(rn["i"])
		if idx.has("oleo") and int(rn["mods"]["oil"]) < left * 5 and can_take(rn, opts[idx["oleo"]]):
			return idx["oleo"]
		if idx.has("petisco") and frac < 0.5 and can_take(rn, opts[idx["petisco"]]):
			return idx["petisco"]
		var cand: = []
		for i in opts.size():
			if opts[i]["id"] == "compra" and can_take(rn, opts[i]):
				cand.append(opts[i]["bless"])
		if not cand.is_empty():
			var pick: String = cand[auto_choice(cand, tm, rn["mods"])]
			for i in opts.size():
				if opts[i].get("bless", "") == pick:
					return i
		return idx.get("embora", opts.size() - 1)
	if idx.has("rezar"):
		if fallen or frac < 0.55:
			return idx["rezar"]
		if can_take(rn, opts[idx["oferenda"]]):
			return idx["oferenda"]
		return idx["pacto"] if frac > 0.75 else idx["rezar"]

	if idx.has("tanque"):
		for u: Dictionary in tm:
			if u["role"] == "tanque" and u["hp"] > u["max"] * 0.6:
				return idx["tanque"]
	if float(opts[idx["desarmar"]]["chance"]) >= 0.6:
		return idx["desarmar"]
	if frac > 0.6:
		return idx["pular"]
	if int(rn["gold"]) >= 1:
		return idx["ouro"]
	return idx["pular"]




static func rewards_for(l: Dictionary, cleared: int, won: bool, gold: int, bonus: = 0.0) -> Dictionary:
	var k: = 1.0 + bonus
	var tier: = int(l.get("tier", 1))
	var rw: = {"moedas": int(round((gold + (20 + tier * 4 if won else 0)) * k)), "ovos": int(ceil(cleared * 0.5 * k)), 
		"leite": int(cleared * k / 3.0) + (2 if won and String(l.get("boss", "")) != "" else 0)}
	if won and tier == CHAVE_LEVEL:
		rw["chave"] = 1
	return rw



static func stars_for(won: bool, falls: int, curses: int) -> int:
	if not won:
		return 0
	return 1 + (1 if falls == 0 else 0) + (1 if curses > 0 else 0)


static func run_result(rn: Dictionary) -> Dictionary:
	var won: bool = rn["won"]
	var l: Dictionary = rn["lv"]
	var nc: int = rn["curses"].size()
	return {"won": won, "stars": stars_for(won, int(rn["mods"]["falls"]), nc), 
		"rewards": rewards_for(l, rn["cleared"], won, rn["gold"], curse_bonus(rn["curses"])), 
		"score": int(rn["cleared"]) * 100 + (500 + int(l["tier"]) * 20 + nc * 150 if won else 0) + int(rn["gold"]), 
		"tickets": nc if won else 0}




static func meta_after(meta: Dictionary, rn: Dictionary) -> Dictionary:
	var l: Dictionary = rn["lv"]
	var found: Array = (meta.get("relics", []) as Array).duplicate()
	if rn["won"] and String(l["relic"]) != "" and not l["relic"] in found:
		found.append(l["relic"])
	var deep: Dictionary = (meta.get("deep", {}) as Dictionary).duplicate()
	var key: = str(l["world"])
	deep[key] = maxi(int(deep.get(key, 0)), int(l["andar0"]) + int(rn["cleared"]))
	return {"relics": found, "deep": deep, "loadout": {"relics": rn["relics"].duplicate(), "curses": rn["curses"].duplicate()}, 
		"runs": int(meta.get("runs", 0)) + 1}



static func bot_run(li: int, chosen: Array, relics: Array, curses: Array, r: RandomNumberGenerator, racao: = false) -> Dictionary:
	var rn: = new_run(li, chosen, relics, curses, racao)
	for k in int(rn["picks"]):
		var ch0: = offer(r, rn["mods"]["offers"])
		choose_bless(rn, ch0[auto_choice(ch0, rn["team"], rn["mods"])])
	while not rn["over"]:
		var ft: = floor_type(rn)
		if ft.begins_with("evento:"):
			var opts: = event_options(rn, ft.substr(7), r)
			apply_event(rn, opts[auto_event(rn, opts)], r)
			advance(rn)
			continue
		fight_floor(rn, r)
		if rn["over"]:
			break
		advance(rn)
		if not rn["over"]:
			var ch: = offer(r, rn["mods"]["offers"])
			choose_bless(rn, ch[auto_choice(ch, rn["team"], rn["mods"])])
	return rn



func build() -> void :
	font = L.font(800)
	art = ART.new()
	art.font = font
	sb_card = sbox_cached(Ui.PAPER, INK, 20, 4)
	sb_card_on = sbox_cached(Color(1.0, 0.93, 0.62), Color(0.7, 0.42, 0.04), 20, 5)
	sb_card_off = sbox_cached(Color(0.78, 0.74, 0.7), INK, 20, 4)
	sb_log = sbox_cached(Color(1.0, 0.97, 0.88), INK, 16, 3)
	sb_shadow = sbox_cached(Color(0, 0, 0, 0.28), Color(0, 0, 0, 0), 20, 0)
	sb_chip = sbox_cached(Color(1.0, 0.97, 0.88), INK, 14, 3)
	sb_chip_on = sbox_cached(Color(1.0, 0.9, 0.5), Color(0.7, 0.42, 0.04), 14, 4)
	sb_curse_on = sbox_cached(Color(0.86, 0.72, 0.95), Color(0.4, 0.12, 0.5), 14, 4)
	var li: = cur_level()
	if ctx.get("preview", false):
		li = PREVIEW_LEVELS[absi(int(ctx.get("seed", 0))) % PREVIEW_LEVELS.size()]
	lv = levels()[clampi(li, 1, levels().size()) - 1]
	var st_animals: Array = st.animals if st != null else []
	var st_items: Dictionary = st.items if st != null else {}
	cands = candidates(st_animals, st_items).slice(0, 12)
	owned = owned_relics(progress())
	slots = relic_slots(progress())

	var lo: Dictionary = progress().get("meta", {}).get("loadout", {})
	for id: String in lo.get("relics", []):
		if id in owned and relic_on.size() < slots:
			relic_on.append(id)
	for c: String in lo.get("curses", []):
		if DADOS.CURSES.has(c):
			curse_on.append(c)
	bg_layer = add_layer(_paint_bg)
	resized.connect(bg_layer.queue_redraw)
	canvas = Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.draw.connect(_paint)
	canvas.gui_input.connect(_on_tap)
	body.add_child(canvas)
	art.cv = canvas
	go_btn = Ui.button("Partir!", Ui.GREEN, 26)
	go_btn.name = "btn_exp_go"
	go_btn.position = Vector2(1036, 568)
	go_btn.size = Vector2(220, 64)
	go_btn.pressed.connect(start_run)
	body.add_child(go_btn)
	speed_btn = Ui.button("Rápido ×3", Ui.BLUE, 20)
	speed_btn.name = "btn_exp_speed"

	speed_btn.anchor_left = 1.0
	speed_btn.anchor_right = 1.0
	speed_btn.offset_left = -364
	speed_btn.offset_right = -194
	speed_btn.offset_top = 8
	speed_btn.offset_bottom = 66
	speed_btn.pressed.connect( func():
		speed = 1.0 if speed > 1.0 else 3.0
		speed_btn.text = "Normal" if speed > 1.0 else "Rápido ×3")
	speed_btn.visible = false
	bar.add_child(speed_btn)
	dice_btn = Ui.button("Dado de Osso", Ui.WOOD, 20)
	dice_btn.name = "btn_exp_dice"
	dice_btn.position = Vector2(530, 560)
	dice_btn.size = Vector2(220, 56)
	dice_btn.pressed.connect(reroll)
	dice_btn.visible = false
	body.add_child(dice_btn)
	take_btn = Ui.button("Recolher prêmio", Ui.GREEN, 24)
	take_btn.name = "btn_mg_take"
	take_btn.position = Vector2(510, 470)
	take_btn.size = Vector2(260, 60)
	take_btn.pressed.connect(_collect)
	take_btn.visible = false
	body.add_child(take_btn)
	set_title("Expedição · %s · fase %d" % [DADOS.DUNGEONS[lv["world"]]["name"], lv["tier"]])
	set_process(true)



func toggle(i: int) -> void :
	if phase != "team" or i < 0 or i >= cands.size():
		return
	if i in picked:
		picked.erase(i)
	elif picked.size() < MAX_TEAM:
		picked.append(i)
	var u: Dictionary = cands[i]
	hint_txt = "%s: %s. %s" % [u["name"], DADOS.ROLE_NAME[u["role"]], DADOS.ROLE_DESC.get(u["role"], "")]
	canvas.queue_redraw()


func toggle_relic(id: String) -> void :
	if phase != "team" or not id in owned:
		return
	if id in relic_on:
		relic_on.erase(id)
	else:
		if relic_on.size() >= slots:
			relic_on.pop_front()
		relic_on.append(id)
	hint_txt = "%s: %s" % [DADOS.RELICS[id]["name"], DADOS.RELICS[id]["desc"]]
	canvas.queue_redraw()


func toggle_curse(id: String) -> void :
	if phase != "team" or not DADOS.CURSES.has(id):
		return
	if id in curse_on:
		curse_on.erase(id)
	else:
		curse_on.append(id)
	hint_txt = "Maldição %s: %s Prêmio +%d%%." % [DADOS.CURSES[id]["name"], DADOS.CURSES[id]["desc"], roundi(DADOS.CURSES[id]["bonus"] * 100)]
	canvas.queue_redraw()


func toggle_racao() -> void :
	if phase != "team":
		return
	racao_on = not racao_on and item_count("racao") > 0
	hint_txt = "Ração Reforçada: +25% de vida máxima nesta expedição." if racao_on else ""
	canvas.queue_redraw()


func start_run() -> void :
	if phase != "team":
		return
	var chosen: = []
	for i: int in picked:
		chosen.append(cands[i])
	var use_racao: = racao_on and use_item("racao")
	run = new_run(lv["tier"], chosen, relic_on, curse_on, use_racao)
	team = run["team"]
	go_btn.visible = false
	speed_btn.visible = not ctx.get("preview", false)
	_sync_display()
	d_oil = run["mods"]["oil"]
	picks_left = run["picks"]
	if picks_left > 0:
		_offer_pick()
	else:
		_begin_floor()


func _sync_display() -> void :
	d_hp.clear()
	d_max.clear()
	for u: Dictionary in team:
		d_hp.append(u["hp"])
		d_max.append(u["max"])


func _begin_floor() -> void :
	var ft: = floor_type(run)
	var n: int = run["i"] + 1
	set_title("Expedição · %s · andar %d de %d" % [lv["name"], n, lv["floors"]])
	phase = "banner"
	phase_t = 1.1
	if ft.begins_with("evento:"):
		ev_kind = ft.substr(7)
		ev_opts = event_options(run, ev_kind, rng)
		enemy = {}
		queue = []
		logs.append({"type": "floor", "text": "— Andar %d: %s —" % [int(lv["andar0"]) + n, _event_title(ev_kind)]})
	else:
		ev_kind = ""
		d_gold = run["gold"]
		d_cleared = run["cleared"]
		queue = fight_floor(run, rng)
		enemy = run["enemy"]
		d_ehp = enemy["max"]
		d_shield = 0
		var who: String = ("o chefe " if enemy["boss"] else "") + String(enemy["name"])
		logs.append({"type": "floor", "text": "— Andar %d: %s à vista! —" % [int(lv["andar0"]) + n, who]})


func _cap(x: String) -> String:
	return x.substr(0, 1).to_upper() + x.substr(1)


func _event_title(k: String) -> String:
	return {"mercador": "um mercador no caminho!", "santuario": "um santuário esquecido", "armadilha": "armadilha!"}.get(k, k)


func _process(d: float) -> void :
	t += d
	art.t = t
	var k: = d * speed
	var anim: = false
	for i in fx_lunge.size():
		if fx_lunge[i] > 0.0:
			fx_lunge[i] = maxf(0.0, fx_lunge[i] - k)
			anim = true
		if fx_hit[i] > 0.0:
			fx_hit[i] = maxf(0.0, fx_hit[i] - k)
			anim = true
	for j in range(floaters.size() - 1, -1, -1):
		var f: Dictionary = floaters[j]
		f["t"] += k
		if f["t"] >= 0.9:
			floaters.remove_at(j)
	if not floaters.is_empty():
		anim = true
	if done:
		return
	match phase:
		"team":
			if auto:
				auto_t -= d
				if auto_t <= 0.0:
					auto_t = 0.35
					_auto_team_step()
		"banner":
			phase_t -= k
			if phase_t <= 0.0:
				if ev_kind != "":
					phase = "event"
					hover = -1
					auto_t = 1.0
				else:
					phase = "fight"
					step_t = 0.0
		"fight":
			step_t -= k
			if step_t <= 0.0:
				if queue.is_empty():
					_after_fight()
				else:
					_show(queue.pop_front())
					step_t = DELAY
		"pick":
			if auto:
				auto_t -= d
				if hover < 0 and auto_t <= 0.4:
					hover = auto_choice(offers, team, run["mods"])
				if auto_t <= 0.0:
					choose(hover)
		"event":
			if auto:
				auto_t -= d
				if hover < 0 and auto_t <= 0.45:
					hover = auto_event(run, ev_opts)
				if auto_t <= 0.0:
					choose_event(hover)
		"end":
			if auto:
				auto_t -= d
				if auto_t <= 0.0:
					_collect()

	if anim or phase in ["banner", "fight", "pick", "event"]:
		canvas.queue_redraw()


func _auto_team_step() -> void :
	var want: = auto_team(cands)
	for i: int in want:
		if not i in picked:
			toggle(i)
			return
	var rel: = auto_relics(owned, slots, lv)
	for id: String in rel:
		if not id in relic_on:
			toggle_relic(id)
			return
	if item_count("racao") > 0 and not racao_on and int(lv["j"]) >= 10:
		toggle_racao()
		return
	start_run()


func _slot(who: int) -> int:
	return 5 if who == -1 else clampi(who, 0, 4)


func _show(ev: Dictionary) -> void :
	d_hp = ev["hp"].duplicate()
	d_max = ev["max"].duplicate()
	d_ehp = ev["ehp"]
	d_shield = ev["shield"]
	d_oil = ev["oil"]
	var src: int = ev["src"]
	var dst: int = ev["dst"]
	match ev["type"]:
		"hit", "ehit":
			fx_lunge[_slot(src)] = 0.3
			fx_hit[_slot(dst)] = 0.3
			var col: = Color(1.0, 0.85, 0.2) if ev["crit"] else (Color(1, 1, 1) if ev["type"] == "hit" else Color(1.0, 0.45, 0.35))
			_float(_pos_of(dst) + Vector2(0, -60), "-%d%s" % [ev["dmg"], "!" if ev["crit"] else ""], col, ev["crit"])
		"miss":
			fx_lunge[_slot(src)] = 0.3
			_float(_pos_of(-1) + Vector2(0, -80), "errou!", Color(0.8, 0.9, 1.0), false)
		"heal":
			if src >= 0:
				fx_lunge[_slot(src)] = 0.2
			for i in (range(team.size()) if dst == -2 else [dst]):
				if i < d_hp.size() and d_hp[i] > 0:
					_float(_pos_of(i) + Vector2(0, -60), "+%d" % ev["dmg"] if ev["dmg"] > 0 else "+", Color(0.5, 1.0, 0.45), false)
		"dark":
			for i in team.size():
				fx_hit[_slot(i)] = 0.3
	logs.append(ev)
	if logs.size() > 30:
		logs.pop_front()


func _float(p: Vector2, s: String, col: Color, big: bool) -> void :
	floaters.append({"p": p, "text": s, "col": col, "t": 0.0, "big": big})


func _after_fight() -> void :
	d_gold = run["gold"]
	d_cleared = run["cleared"]
	if run["over"]:
		_end_run()
		return
	advance(run)
	_sync_display()
	if run["over"]:
		_end_run()
		return
	_offer_pick()


func _offer_pick() -> void :
	offers = offer(rng, run["mods"]["offers"])
	hover = -1
	rerolled = false
	phase = "pick"
	auto_t = 0.8
	dice_btn.visible = item_count("dado") > 0
	dice_btn.text = "Dado de Osso (%d)" % item_count("dado")


func reroll() -> void :
	if phase != "pick" or rerolled or not use_item("dado"):
		return
	rerolled = true
	offers = offer(rng, run["mods"]["offers"])
	hover = -1
	dice_btn.visible = false
	logs.append({"type": "info", "text": "O Dado de Osso rolou: bênçãos novas!"})


func choose(i: int) -> void :
	if phase != "pick" or i < 0 or i >= offers.size():
		return
	var id: String = offers[i]
	choose_bless(run, id)
	logs.append({"type": "bless", "text": "Bênção: %s. %s" % [DADOS.BLESS[id]["name"], DADOS.BLESS[id]["desc"]]})
	_sync_display()
	dice_btn.visible = false
	if picks_left > 0:
		picks_left -= 1
		if picks_left > 0:
			_offer_pick()
			return
	_begin_floor()


func choose_event(i: int) -> void :
	if phase != "event" or i < 0 or i >= ev_opts.size():
		return
	var opt: Dictionary = ev_opts[i]
	if not can_take(run, opt):
		_float(Vector2(640, 120), "Falta ouro!", Color(1.0, 0.5, 0.4), true)
		return
	var txt: = apply_event(run, opt, rng)
	logs.append({"type": "bless", "text": txt})
	_float(Vector2(640, 160), String(opt["name"]) + "!", Ui.GOLD, true)
	advance(run)
	_sync_display()
	d_gold = run["gold"]
	d_cleared = run["cleared"]
	if run["over"]:
		_end_run()
	else:
		_begin_floor()


func _end_run() -> void :
	phase = "end"
	speed_btn.visible = false
	dice_btn.visible = false
	take_btn.visible = true
	auto_t = 2.2
	end_info = run_result(run)
	var meta: Dictionary = progress().get("meta", {})
	var before: Array = meta.get("relics", [])
	new_relic = String(lv["relic"]) if run["won"] and String(lv["relic"]) != "" and not lv["relic"] in before else ""
	set_title("Expedição · %s" % ("vitória!" if run["won"] else "fim no andar %d" % (int(run["i"]) + 1)))
	canvas.queue_redraw()


func _collect() -> void :
	if phase != "end" or done:
		return
	var meta: Dictionary = progress().get("meta", {})
	finish(run["won"], end_info["rewards"], end_info["score"], {"stars": end_info["stars"], "tickets": end_info["tickets"], 
		"progress_meta": meta_after(meta, run)})


func autoplay() -> void :
	auto = true
	auto_t = 0.6
	speed = 3.0 if ctx.get("preview", false) else 8.0



func _on_tap(ev: InputEvent) -> void :
	if done or not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	for h: Array in hits:
		if (h[0] as Rect2).has_point(ev.position):
			var idx: int = h[2]
			match String(h[1]):
				"cand": toggle(idx)
				"relic": toggle_relic(DADOS.RELIC_ORDER[idx])
				"curse": toggle_curse(DADOS.CURSE_ORDER[idx])
				"racao": toggle_racao()
				"bless": choose(idx)
				"event": choose_event(idx)
			return



func _team_pos(i: int) -> Vector2:
	var n: = team.size()
	var cart: bool = n > 0 and team[n - 1]["role"] == "carroca"
	if cart and i == n - 1:
		return Vector2(110, 300)
	var m: = n - (1 if cart else 0)
	var dx: = 50.0 if cart else 0.0
	if m <= 1:
		return Vector2(320 + dx, 270)
	if m == 2:
		return [Vector2(270, 200), Vector2(330, 340)][i] + Vector2(dx, 0)
	return [Vector2(250, 165), Vector2(390, 262), Vector2(215, 352)][i] + Vector2(dx, 0)


func _pos_of(who: int) -> Vector2:
	if who == -1:
		return Vector2(1000, 280)
	if who == -2 or who >= team.size():
		return _team_pos(0)
	return _team_pos(who)



func _paint_bg() -> void :
	var k: = body.scale.x if body.scale.x > 0.0 else 1.0
	var area: = Rect2( - body.position / k, size / k) if size.x > 1.0 else Rect2(Vector2(0, - TOP), LOGICAL)
	area = area.merge(Rect2(Vector2(0, - TOP), LOGICAL))
	var a2: ART = ART.new()
	a2.cv = bg_layer
	a2.font = font
	a2.scenery(area, int(lv.get("world", 0)))


func _paint() -> void :
	hits.clear()
	if phase == "team":
		_paint_team_select()
		return
	_progress()

	if not enemy.is_empty():
		var ep: = Vector2(1000, 280)
		ep.x -= sin((1.0 - fx_lunge[5] / 0.3) * PI) * 60.0 if fx_lunge[5] > 0.0 else 0.0
		if fx_hit[5] > 0.0:
			ep.x += sin(t * 70.0) * 7.0
		var er: = 92.0 if enemy["boss"] else (80.0 if enemy["elite"] else 70.0)
		if phase != "end" or d_ehp > 0:
			art.enemy(ep + Vector2(0, sin(t * 3.0) * 4.0), er, enemy["kind"], fx_hit[5] / 0.3)
		art.bar(Rect2(870, 92, 260, 22), d_ehp, enemy["max"], Color(0.9, 0.3, 0.25))
		art.text(Vector2(1000, 84), enemy["name"], 24, Ui.PAPER, 7)
		if enemy["trait"] != "":
			_chip(Vector2(1000, 400), DADOS.TRAIT_NAME[enemy["trait"]], Color(0.45, 0.2, 0.5), true)
	elif ev_kind != "":
		art.event_icon(Vector2(1000, 270 + sin(t * 2.0) * 6.0), 80.0, ev_kind)

	for i in team.size():
		var p: = _team_pos(i)
		var sl: = _slot(i)
		if fx_lunge[sl] > 0.0:
			p.x += sin((1.0 - fx_lunge[sl] / 0.3) * PI) * 60.0
		if fx_hit[sl] > 0.0:
			p.x += sin(t * 70.0) * 7.0
		var down: bool = i < d_hp.size() and d_hp[i] <= 0
		if not down:
			p.y += sin(t * 4.0 + i * 1.7) * 3.0
		var u: Dictionary = team[i]
		if u["role"] == "carroca":
			art.cart(p, 46.0, fx_hit[sl] / 0.3, down)
		else:
			art.beast(p, 46.0, u["kind"], u["color"], 1.0, fx_hit[sl] / 0.3, down)
		var bp: = _team_pos(i)
		art.bar(Rect2(bp.x - 58, bp.y + 70, 116, 14), d_hp[i] if i < d_hp.size() else 0, d_max[i] if i < d_max.size() else 1, Color(0.35, 0.8, 0.3))
		art.text(Vector2(bp.x + 8, bp.y + 64), u["name"], 16, Ui.PAPER, 5)
		if u["role"] != "carroca":
			art.role_badge(Vector2(bp.x - 62, bp.y + 58), u["role"], 10.0)

	var cy: = 86.0
	canvas.draw_style_box(flat_cached(Color(0.1, 0.06, 0.04, 0.45), 18), Rect2(8, 12, 246, 166 if d_oil >= 0 else 116))
	_chip(Vector2(20, cy), "Ouro %d" % d_gold, Color(0.75, 0.55, 0.1))
	if d_shield > 0:
		_chip(Vector2(160, cy), "Escudo %d" % d_shield, DADOS.BLESS["lama"]["color"])
	if d_oil >= 0:
		var r: = Rect2(20, 128, 220, 16)
		art.bar(r, d_oil, maxi(d_oil, int(lv["floors"]) * OIL_PER_FLOOR), Color(1.0, 0.8, 0.2))
		art.text(Vector2(130, 164), "Óleo do lampião" if d_oil > 0 else "ESCURO!", 16, Ui.PAPER if d_oil > 0 else Color(1, 0.5, 0.4), 5)
	var rx: = 24.0
	for id: String in run.get("relics", []):
		art.relic_icon(Vector2(rx, 34), 15.0, id)
		rx += 38.0
	for c: String in run.get("curses", []):
		art.curse_icon(Vector2(rx, 34), 15.0, c, true)
		rx += 38.0
	for f: Dictionary in floaters:
		var a: float = 1.0 - f["t"] / 0.9
		var c2: Color = f["col"]
		c2.a = a
		art.text(f["p"] + Vector2(0, - f["t"] * 50.0), f["text"], 40 if f["big"] else 30, c2, 8, Color(INK, a))
	_log_panel()
	_bless_panel()
	_reward_panel()
	if phase == "banner":
		var a2: = clampf(phase_t * 3.0, 0.0, 1.0)
		art.text(Vector2(640, 250), "ANDAR %d" % (int(lv["andar0"]) + int(run["i"]) + 1), 72, Color(Ui.GOLD, a2), 12, Color(INK, a2))
		var sub: = _cap(_event_title(ev_kind)) if ev_kind != "" else ("Chefe! " if enemy["boss"] else "") + String(enemy["name"]) + " aparece!"
		art.text(Vector2(640, 300), sub, 30, Color(Ui.PAPER, a2), 8, Color(INK, a2))
		art.text(Vector2(640, 334), "%s · %d de %d nesta expedição" % [DADOS.DUNGEONS[lv["world"]]["name"], int(run["i"]) + 1, int(lv["floors"])], 20, Color(Ui.GOLD, a2), 6, Color(INK, a2))
	elif phase == "pick":
		_paint_pick()
	elif phase == "event":
		_paint_event()
	elif phase == "end":
		_paint_end()


func _progress() -> void :
	var n: int = lv["floors"]
	var gap: = 46.0
	var x0: = 640.0 - (n - 1) * gap * 0.5
	canvas.draw_line(Vector2(x0, 40), Vector2(x0 + (n - 1) * gap, 40), INK, 6.0)
	var cur: int = run.get("i", 0)
	canvas.draw_style_box(flat_cached(Color(0.1, 0.06, 0.04, 0.45), 18), Rect2(x0 - 34, 12, (n - 1) * gap + 68, 80))
	for i in n:
		var c: = Vector2(x0 + i * gap, 40)
		var ft: String = lv["plan"][i]
		var big: = ft == "chefe" or ft == "elite"
		var r: = 13.0 if big else 10.0
		var col: = Color(0.6, 0.6, 0.55)
		if i < d_cleared:
			col = Ui.GOLD
		elif i == cur:
			col = Color(1, 1, 1)
			r += 2.0 + sin(t * 6.0) * 1.5
		elif ft == "chefe":
			col = Color(0.85, 0.3, 0.25)
		elif ft.begins_with("evento"):
			col = Color(0.55, 0.75, 0.95)
		canvas.draw_circle(c, r + 3, INK)
		canvas.draw_circle(c, r, col)
		if ft == "chefe":
			art.crown(c + Vector2(0, - r - 6), 8.0)
		elif ft.begins_with("evento"):
			art.text(c + Vector2(0, 6), "?", 16, INK)
		elif ft == "elite":
			art.text(c + Vector2(0, 6), "!", 16, INK)
	art.text(Vector2(640, 82), "%s · andar %d de %d" % [lv["name"], mini(cur + 1, n), n], 18, Ui.PAPER, 6)


func _chip(p: Vector2, s: String, col: Color, centered: = false) -> void :
	var w: = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 24
	if centered:
		p.x -= w * 0.5
	canvas.draw_style_box(sbox_cached(col, INK, 12, 3), Rect2(p, Vector2(w, 32)))
	canvas.draw_string(font, p + Vector2(12, 23), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1))


func _log_panel() -> void :
	var r: = Rect2(330, 452, 620, 180)
	canvas.draw_style_box(sb_log, r)
	var n: = mini(6, logs.size())
	for j in n:
		var ev: Dictionary = logs[logs.size() - n + j]
		var y: = r.position.y + 30 + j * 26
		var newest: = j == n - 1
		var col: = INK
		match ev.get("type", ""):
			"ehit", "fall", "lose", "dark": col = Color(0.72, 0.18, 0.12)
			"heal": col = Color(0.15, 0.5, 0.15)
			"win", "bless": col = Color(0.55, 0.38, 0.02)
			"floor", "info", "miss": col = Color(0.2, 0.36, 0.6)
		col.a = 1.0 if newest else 0.45 + 0.55 * j / float(maxi(1, n - 1))
		canvas.draw_circle(Vector2(r.position.x + 20, y - 6), 4, col)
		canvas.draw_string(font, Vector2(r.position.x + 32, y), ev["text"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 44, 17 if newest else 16, col)


func _bless_panel() -> void :
	var r: = Rect2(16, 452, 300, 180)
	canvas.draw_style_box(sb_log, r)
	canvas.draw_string(font, Vector2(r.position.x + 16, r.position.y + 28), "Bênçãos", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
	var got: Dictionary = run.get("got", {})
	if got.is_empty():
		canvas.draw_string(font, Vector2(r.position.x + 16, r.position.y + 62), "Nenhuma ainda.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, 0.6))
		canvas.draw_string(font, Vector2(r.position.x + 16, r.position.y + 86), "Uma a cada andar vencido.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, 0.6))
		return
	var j: = 0
	for id: String in DADOS.BLESS_ORDER:
		if not got.has(id):
			continue
		var c: = r.position + Vector2(26 + (j / 6) * 140, 52 + (j % 6) * 21)
		art.bless_icon(c, 8.0, id)
		var s: String = DADOS.BLESS[id]["short"] + (" ×%d" % got[id] if got[id] > 1 else "")
		canvas.draw_string(font, c + Vector2(14, 6), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
		j += 1


func _reward_panel() -> void :
	var r: = Rect2(966, 452, 298, 180)
	canvas.draw_style_box(sb_log, r)
	canvas.draw_string(font, Vector2(r.position.x + 16, r.position.y + 28), "Prêmio até aqui", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
	_reward_list(r.position + Vector2(26, 56), rewards_for(lv, d_cleared, false, d_gold, curse_bonus(run.get("curses", []))))



func _reward_list(p: Vector2, rw: Dictionary) -> void :
	var j: = 0
	for k: String in ["moedas", "ovos", "leite", "chave"]:
		if not rw.has(k) or rw[k] <= 0:
			continue
		var c: = p + Vector2(0, j * 22)
		canvas.draw_circle(c, 9, INK)
		canvas.draw_circle(c, 7, Ui.RES_COLOR.get(k, Color(0.8, 0.8, 0.8)))
		canvas.draw_string(font, c + Vector2(16, 6), "%s: %d" % [D.RES_NAME[k], rw[k]], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
		j += 1
	if j == 0:
		canvas.draw_string(font, p + Vector2(-10, 6), "Vença um andar para ganhar.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, 0.6))
	if run.get("curses", []).size() > 0:
		canvas.draw_string(font, p + Vector2(-10, maxi(j, 1) * 22 + 12), "Maldições: +%d%%" % roundi(curse_bonus(run["curses"]) * 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.45, 0.15, 0.55))


func _reward_row(p: Vector2, rw: Dictionary, sz: int) -> void :
	var x: = p.x
	for k: String in ["moedas", "ovos", "leite", "chave"]:
		if not rw.has(k) or rw[k] <= 0:
			continue
		var col: Color = Ui.RES_COLOR.get(k, Color(0.8, 0.8, 0.8))
		canvas.draw_circle(Vector2(x, p.y), sz * 0.6 + 2, INK)
		canvas.draw_circle(Vector2(x, p.y), sz * 0.6, col)
		var s: = "%d" % rw[k]
		canvas.draw_string(font, Vector2(x + sz * 0.8, p.y + sz * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz + 2, INK)
		x += sz * 1.6 + font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz + 2).x + 14


func _paint_team_select() -> void :
	canvas.draw_rect(Rect2(Vector2(-400, - TOP), Vector2(2080, 800)), Color(0, 0, 0, 0.3))
	var var_name: String = DADOS.VARIANT_NAME[lv["variant"]]
	var boss_txt: = ""
	if String(lv["boss"]) != "":
		boss_txt = " · Chefe: " + String(DADOS.ENEMIES[lv["boss"]]["name"])
	art.text(Vector2(640, 32), "%s %d: %s · %s" % [DADOS.DUNGEONS[lv["world"]]["name"], lv["j"], lv["name"], var_name], 28, Ui.GOLD, 8)
	var deep: Dictionary = progress().get("meta", {}).get("deep", {})
	var rec: = int(deep.get(str(lv["world"]), 0))
	art.text(Vector2(640, 62), "%d andares%s. %s%s" % [lv["floors"], boss_txt, DADOS.VARIANT_DESC[lv["variant"]], 
		("  Recorde: andar %d." % rec) if rec > 0 else ""], 17, Ui.PAPER, 5)

	if cands.is_empty():
		var c: = Rect2(560, 86, 160, 262)
		canvas.draw_style_box(sb_card_on, c)
		var hen: = emperor_hen()
		art.beast(c.position + Vector2(80, 108), 50.0, "galinha", hen["color"], 1.0, 0.0, false)
		art.crown(c.position + Vector2(80, 46), 22.0)
		art.text(c.position + Vector2(80, 196), "Galinha do", 18, INK)
		art.text(c.position + Vector2(80, 218), "Imperador", 18, INK)
		art.text(c.position + Vector2(80, 246), "Vida %d · Atq %d" % [hen["max"], hen["atk"]], 14, Color(INK, 0.75))
		art.text(Vector2(640, 382), "A fazenda ainda não tem bichos. A galinha do Imperador vai sozinha!", 18, Ui.PAPER, 6)
	var per_row: = 8
	var cw: = 140.0
	var ch: = 150.0
	var gap: = 12.0
	for i in cands.size():
		var row: = i / per_row
		var in_row: = mini(per_row, cands.size() - row * per_row)
		var x0: = 640.0 - (in_row * cw + (in_row - 1) * gap) * 0.5
		var rect: = Rect2(x0 + (i % per_row) * (cw + gap), 84 + row * (ch + 12), cw, ch)
		hits.append([rect, "cand", i])
		var on: = i in picked
		canvas.draw_style_box(sb_shadow, Rect2(rect.position + Vector2(4, 7), rect.size))
		canvas.draw_style_box(sb_card_on if on else sb_card, rect)
		var u: Dictionary = cands[i]
		art.beast(rect.position + Vector2(cw * 0.5, 50), 29.0, u["kind"], u["color"], 1.0, 0.0, false)
		art.text(rect.position + Vector2(cw * 0.5, 102), u["name"], 17, INK)
		art.text(rect.position + Vector2(cw * 0.5, 120), DADOS.ROLE_NAME[u["role"]], 14, DADOS.ROLE_COLOR[u["role"]].darkened(0.3))
		art.text(rect.position + Vector2(cw * 0.5, 137), "Nv%d · %d vida · %d atq" % [u["lvl"], u["max"], u["atk"]], 12, Color(INK, 0.75))
		art.role_badge(rect.position + Vector2(18, 20), u["role"], 10.0)
		if on:
			var cc: = rect.position + Vector2(cw - 16, 16)
			canvas.draw_circle(cc, 16, INK)
			canvas.draw_circle(cc, 13, Ui.GREEN)
			art.text(cc + Vector2(0, 7), str(picked.find(i) + 1), 19, Color(1, 1, 1))

	art.text(Vector2(640, 418), "Relíquias: leve %d (%d de %d achadas)" % [slots, owned.size(), DADOS.RELIC_ORDER.size()], 17, Ui.PAPER, 5)
	var rw: = 142.0
	var rx0: = 640.0 - (DADOS.RELIC_ORDER.size() * rw + (DADOS.RELIC_ORDER.size() - 1) * 8) * 0.5
	for k in DADOS.RELIC_ORDER.size():
		var id: String = DADOS.RELIC_ORDER[k]
		var have: = id in owned
		var r: = Rect2(rx0 + k * (rw + 8), 426, rw, 50)
		hits.append([r, "relic", k])
		canvas.draw_style_box(sb_chip_on if id in relic_on else (sb_chip if have else sb_card_off), r)
		art.relic_icon(r.position + Vector2(24, 25), 15.0, id, have)
		var nm: String = DADOS.RELICS[id]["name"] if have else ("Chefe: fase %d" % int(DADOS.RELICS[id].get("from", 0)) if DADOS.RELICS[id].has("from") else "Na loja")
		var one: = font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x <= rw - 52
		canvas.draw_multiline_string(font, r.position + Vector2(44, 30 if one else 21), nm, HORIZONTAL_ALIGNMENT_LEFT, rw - 50, 13, 2, INK if have else Color(INK, 0.55))

	art.text(Vector2(640, 498), "Maldições: mais difícil, mais prêmio e a 3ª estrela", 17, Ui.PAPER, 5)
	var cw2: = 196.0
	var n2: = DADOS.CURSE_ORDER.size() + 1
	var cx0: = 640.0 - (n2 * cw2 + (n2 - 1) * 10) * 0.5
	for k in DADOS.CURSE_ORDER.size():
		var cid: String = DADOS.CURSE_ORDER[k]
		var r: = Rect2(cx0 + k * (cw2 + 10), 506, cw2, 48)
		hits.append([r, "curse", k])
		var on: = cid in curse_on
		canvas.draw_style_box(sb_curse_on if on else sb_chip, r)
		art.curse_icon(r.position + Vector2(24, 24), 15.0, cid, on)
		canvas.draw_string(font, r.position + Vector2(44, 21), DADOS.CURSES[cid]["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
		canvas.draw_string(font, r.position + Vector2(44, 40), "+%d%% prêmio" % roundi(DADOS.CURSES[cid]["bonus"] * 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.45, 0.15, 0.55))
	var rr: = Rect2(cx0 + DADOS.CURSE_ORDER.size() * (cw2 + 10), 506, cw2, 48)
	hits.append([rr, "racao", 0])
	var nr: = item_count("racao")
	canvas.draw_style_box(sb_chip_on if racao_on else (sb_chip if nr > 0 else sb_card_off), rr)
	art.event_icon(rr.position + Vector2(24, 24), 15.0, "cura")
	canvas.draw_string(font, rr.position + Vector2(44, 21), "Ração Reforçada", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
	canvas.draw_string(font, rr.position + Vector2(44, 40), ("Ligada! (tem %d)" % nr) if racao_on else ("Você tem %d" % nr if nr > 0 else "Na loja"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(INK, 0.7))

	var hint: = hint_txt
	if hint == "":
		hint = "Toque nos bichos (até 3). Tanque segura, curandeiro cura, brigão bate." if picked.is_empty() else "%d de %d escolhidos. Toque numa relíquia para levar." % [picked.size(), MAX_TEAM]
	canvas.draw_multiline_string(font, Vector2(30, 592), hint, HORIZONTAL_ALIGNMENT_LEFT, 980, 17, 2, Ui.PAPER)


func _cards(n: int, w: float) -> Array:
	var gap: = 18.0
	var x0: = 640.0 - (n * w + (n - 1) * gap) * 0.5
	var out: = []
	for i in n:
		out.append(x0 + i * (w + gap))
	return out


func _paint_pick() -> void :
	canvas.draw_rect(Rect2(Vector2(-400, - TOP), Vector2(2080, 800)), Color(0.05, 0.03, 0.02, 0.55))
	var title: = "Andar %d de %d vencido! Escolha uma bênção" % [int(run["i"]), int(lv["floors"])]
	if picks_left > 0:
		title = "Bênção de partida (%d de %d)" % [int(run["picks"]) - picks_left + 1, int(run["picks"])]
	art.text(Vector2(640, 96), title, 34, Ui.GOLD, 9)
	var xs: = _cards(offers.size(), 300.0)
	for i in offers.size():
		var id: String = offers[i]
		var on: = i == hover
		var rect: = Rect2(xs[i], 130 - (12 if on else 0), 300, 290)
		hits.append([rect, "bless", i])
		canvas.draw_style_box(sb_shadow, Rect2(rect.position + Vector2(6, 12), rect.size))
		canvas.draw_style_box(sb_card_on if on else sb_card, rect)
		var b: Dictionary = DADOS.BLESS[id]
		var band: = Rect2(rect.position + Vector2(10, 10), Vector2(rect.size.x - 20, 130))
		canvas.draw_rect(band, Color(b["color"], 0.35))
		var cc: = band.get_center()
		for k in 12:
			var a: = k * TAU / 12.0 + t * 0.4
			canvas.draw_line(cc + Vector2.from_angle(a) * 46, cc + Vector2.from_angle(a) * 64, Color(1, 1, 1, 0.55), 4.0)
		art.bless_icon(cc, 40.0, id)
		art.text(rect.position + Vector2(150, 180), b["name"], 26, INK)
		art.wrap(rect.position + Vector2(24, 214), b["desc"], 252, 19, Color(INK, 0.8))
		var got: Dictionary = run["got"]
		if got.has(id):
			art.text(rect.position + Vector2(150, 272), "Você já tem: %d" % got[id], 16, Color(INK, 0.55))


func _paint_event() -> void :
	canvas.draw_rect(Rect2(Vector2(-400, - TOP), Vector2(2080, 800)), Color(0.05, 0.03, 0.02, 0.55))
	art.text(Vector2(640, 96), _cap(_event_title(ev_kind)), 36, Ui.GOLD, 9)
	art.text(Vector2(640, 124), "Ouro: %d" % int(run["gold"]), 20, Ui.PAPER, 5)
	var n: = ev_opts.size()
	var w: = 280.0 if n <= 3 else 250.0
	var xs: = _cards(n, w)
	for i in n:
		var o: Dictionary = ev_opts[i]
		var ok: = can_take(run, o)
		var on: = i == hover
		var rect: = Rect2(xs[i], 146 - (12 if on else 0), w, 280)
		hits.append([rect, "event", i])
		canvas.draw_style_box(sb_shadow, Rect2(rect.position + Vector2(6, 12), rect.size))
		canvas.draw_style_box(sb_card_on if on else (sb_card if ok else sb_card_off), rect)
		var band: = Rect2(rect.position + Vector2(10, 10), Vector2(w - 20, 110))
		canvas.draw_rect(band, Color(1, 1, 1, 0.3))
		if o.get("icon", "") == "bless":
			art.bless_icon(band.get_center(), 36.0, o["bless"])
		else:
			art.event_icon(band.get_center(), 40.0, o.get("icon", ""))
		art.text(rect.position + Vector2(w * 0.5, 156), o["name"], 23, INK)
		art.wrap(rect.position + Vector2(16, 186), o["desc"], w - 32, 17, Color(INK, 0.8))
		var price: = int(o.get("price", 0))
		if price > 0:
			art.text(rect.position + Vector2(w * 0.5, 266), "Custa %d de ouro" % price, 18, Color(0.55, 0.38, 0.02) if ok else Color(0.7, 0.2, 0.15))


func _paint_end() -> void :
	canvas.draw_rect(Rect2(Vector2(-400, - TOP), Vector2(2080, 800)), Color(0.05, 0.03, 0.02, 0.5))
	var won: bool = run["won"]
	var r: = Rect2(370, 60, 540, 400)
	canvas.draw_style_box(sb_shadow, Rect2(r.position + Vector2(6, 12), r.size))
	canvas.draw_style_box(sb_card_on if won else sb_card, r)
	if won:
		art.text(Vector2(640, 118), "VITÓRIA!", 56, Ui.GOLD, 10)
		var sub: = "%s concluída." % lv["name"]
		if int(lv["tier"]) == CHAVE_LEVEL:
			sub = "O Jacaré Barão entregou a Chave de Ponte!"
		art.text(Vector2(640, 152), sub, 20, INK)
	else:
		art.text(Vector2(640, 118), "A equipe caiu!", 48, Color(0.85, 0.3, 0.22), 9)
		art.text(Vector2(640, 152), "Chegou ao andar %d de %d." % [int(run["i"]) + 1, lv["floors"]], 22, INK)

	var stars: int = end_info.get("stars", 0)
	for s in 3:
		var c: = Vector2(580 + s * 60, 196)
		_star(c, 24.0, Ui.GOLD if s < stars else Color(0.7, 0.66, 0.6))
	var rules: = ["vencer", "ninguém desmaiar", "com maldição"]
	art.text(Vector2(640, 238), " · ".join(rules), 14, Color(INK, 0.6))
	for i in team.size():
		var p: = Vector2(640 + (i - (team.size() - 1) * 0.5) * 100, 288)
		if team[i]["role"] == "carroca":
			art.cart(p, 28.0, 0.0, team[i]["hp"] <= 0)
		else:
			art.beast(p, 28.0, team[i]["kind"], team[i]["color"], 1.0, 0.0, team[i]["hp"] <= 0)
	var rw: Dictionary = end_info.get("rewards", {})
	var w: = 0.0
	for k: String in rw:
		if rw[k] > 0:
			w += 20 * 1.6 + font.get_string_size(str(rw[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 14
	art.text(Vector2(640, 350), "Prêmio:" if w > 0.0 else "Nada desta vez...", 20, Color(INK, 0.75))
	_reward_row(Vector2(640 - w * 0.5 + 12, 376), rw, 20)
	if new_relic != "":
		art.relic_icon(Vector2(470, 425), 16.0, new_relic)
		canvas.draw_string(font, Vector2(494, 432), "Relíquia nova: " + String(DADOS.RELICS[new_relic]["name"]) + "!", HORIZONTAL_ALIGNMENT_LEFT, 400, 20, Color(0.5, 0.2, 0.55))


func _star(c: Vector2, r: float, col: Color) -> void :
	var pts: = PackedVector2Array()
	for k in 10:
		var a: = - PI / 2 + k * PI / 5.0
		pts.append(c + Vector2.from_angle(a) * (r if k % 2 == 0 else r * 0.45))
	art.poly(pts, col, 3.0)
