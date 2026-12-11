extends RefCounted

# Regras puras da Expedição (Fase 6): monta a partida pela semente (masmorra,
# clima, mapa de salas, chefes), resolve as lutas (equipe x grupo de bichos),
# eventos, fogueiras, tesouros, relíquias com sinergia e equipamentos.
# Tudo estático e determinístico dado o RandomNumberGenerator, para o jogo
# (expedicao.gd), o robô (bot_run) e os testes usarem a mesma lógica.
#
# Codificação de quem age nos eventos de luta (src/dst):
#   0..2 = membro da equipe (0 é o herói), 10+j = bicho j,
#   -2 = equipe toda, -3 = bichos todos, -9 = ninguém (narrador).

const DADOS = preload("res://scripts/minigames/expedicao_dados.gd")
const D = preload("res://scripts/game/data.gd")

const MAX_ROUNDS: = 40
const MAX_FOES: = 4
const ACTS: = 2
const FOE: = 10

# Poderes dos heróis (ids iguais aos do ROSTER em expedicao.gd)
const HERO_AGGRO: = {"galinha_paladina": 3.0, "vaca_guardia": 4.5, "porco_barbaro": 2.0, "ovelha_curandeira": 1.0,
	"raposa_ladina": 1.0, "coruja_maga": 0.8, "bode_cacador": 1.2}

# Armas por classe: no dono rendem muito mais.
const WEAPON_OF: = {"arma_espada": "galinha_paladina", "arma_sino": "vaca_guardia", "arma_machado": "porco_barbaro",
	"arma_cajado": "ovelha_curandeira", "arma_adaga": "raposa_ladina", "arma_varinha": "coruja_maga", "arma_arco": "bode_cacador"}
const WEAPON_OWN: = [0.10, 0.16, 0.22, 0.30, 0.40]
const WEAPON_OTHER: = [0.04, 0.06, 0.08, 0.10, 0.13]
const PERG_FOGO: = [0.08, 0.11, 0.14, 0.18, 0.22]
const PERG_CURA: = [0.25, 0.30, 0.35, 0.42, 0.50]
const PERG_ESCUDO: = [10, 15, 20, 27, 35]
const PET_PINTINHO: = [3, 5, 7, 10, 13]
const PET_CACHORRO_OURO: = [0.10, 0.17, 0.25, 0.32, 0.40]
const PET_CACHORRO_SORTE: = [0.06, 0.10, 0.14, 0.19, 0.25]
const PET_VAGALUME: = [2, 3, 4, 5, 7]


# ================================================================ montar a partida

# Masmorras abertas para o nível do jogador (o Castelo das Nuvens no 20).
static func dungeons_open(plv: int) -> Array:
	var out: = []
	for i in DADOS.DUNGEONS.size():
		if plv >= int(DADOS.DUNGEONS[i]["plv"]):
			out.append(i)
	return out


static func pick_dungeon(seed: int, plv: int) -> int:
	var r: = RandomNumberGenerator.new()
	r.seed = seed * 31 + 7
	var open: = dungeons_open(plv)
	return int(open[r.randi() % open.size()])


# Salas por andar (fora o chefe): 5 minutos = 5, 10 minutos = 8.
static func steps_for(minutes: int) -> int:
	return clampi(3 + minutes / 2, 5, 8)


static func _weighted(r: RandomNumberGenerator, w: Dictionary, skip: Array) -> String:
	var tot: = 0.0
	for k: String in w:
		if not k in skip:
			tot += float(w[k])
	var x: = r.randf() * tot
	for k: String in w:
		if k in skip:
			continue
		x -= float(w[k])
		if x <= 0.0:
			return k
	for k: String in w:
		if not k in skip:
			return k
	return "luta"


# Mapa: ACTS andares, cada um com `steps` fileiras de 2 portas e o chefe no fim.
static func gen_map(seed: int, steps: int, clima: String, mini: String, final: String) -> Array:
	var r: = RandomNumberGenerator.new()
	r.seed = seed * 131 + 17
	var w: Dictionary = DADOS.ROOM_WEIGHT.duplicate()
	if clima == "festa":
		w["evento"] = int(w["evento"]) * 2
		w["tesouro"] = int(w["tesouro"]) * 2
	elif clima == "sombra":
		w["elite"] = int(w["elite"]) * 2
	var acts: = []
	for a in ACTS:
		var rows: = []
		for k in steps:
			var skip: = []
			if k < 2:
				skip += ["elite", "tesouro"]
			if k < 3:
				skip.append("fogueira")
			var t1: String
			if k == 0:
				t1 = "luta"
			elif k == steps - 1:
				t1 = "fogueira"
			else:
				t1 = _weighted(r, w, skip)
			var t2: = _weighted(r, w, skip + [t1, "fogueira"] if k == steps - 1 else skip + [t1])
			var row: = [{"type": t1, "seed": r.randi()}, {"type": t2, "seed": r.randi()}]
			if r.randf() < 0.5:
				row.reverse()
			rows.append(row)
		rows.append([{"type": "chefe", "seed": r.randi(), "boss": mini if a == 0 else final}])
		acts.append(rows)
	return acts


# opts: {seed, pim, minutes, plv, hero: {id, name, level, stats, powers},
#        gear: {gid: nível}, companions: [unidades], relics: [ids], racao}
static func new_run(opts: Dictionary) -> Dictionary:
	var seed: = int(opts.get("seed", 7))
	var pim: = clampi(int(opts.get("pim", 0)), 0, 5)
	var r: = RandomNumberGenerator.new()
	r.seed = seed * 7 + 3
	var dg: = int(opts["dungeon"]) if opts.has("dungeon") else pick_dungeon(seed, int(opts.get("plv", 1)))
	var dd: Dictionary = DADOS.DUNGEONS[dg]
	var clima: String = DADOS.CLIMA_ORDER[r.randi() % DADOS.CLIMA_ORDER.size()]
	var minis: Array = dd["minis"]
	var finals: Array = dd["finals"]
	var mini: String = minis[r.randi() % minis.size()]
	var fi: = r.randi() % finals.size()
	if pim >= 3 and r.randf() < 0.5:
		fi = finals.size() - 1
	var final: String = finals[fi]
	var steps: = steps_for(int(opts.get("minutes", 5)))
	var h: Dictionary = opts.get("hero", {})
	var hero: = hero_unit(h)
	var team: = [hero]
	for u: Dictionary in opts.get("companions", []):
		if team.size() >= 3:
			break
		team.append(u.duplicate())
	if bool(opts.get("racao", false)):
		for u: Dictionary in team:
			u["max"] = roundi(u["max"] * 1.25)
			u["hp"] = u["max"]
	var powers: Array = (h.get("powers", []) as Array).duplicate()
	var rn: = {"seed": seed, "pim": pim, "dungeon": dg, "clima": clima, "steps": steps, "mini": mini, "final": final,
		"map": gen_map(seed, steps, clima, mini, final), "act": 0, "step": 0, "room": {}, "team": team,
		"hero_id": String(hero["hid"]), "powers": powers, "gear": (opts.get("gear", {}) as Dictionary).duplicate(),
		"relics": [], "lost": [], "held": [], "found": [], "got": {}, "buff": {"atk": 0, "taken": 1.0},
		"revive": 0, "hp_added": 0, "gold": 0, "kills": 0, "rooms": 0, "bosses": [], "col": [], "falls": 0,
		"stats": {"inimigos": 0, "reliquias": 0, "bombas": 0, "gamba": 0, "salas": 0}, "won": false, "over": false,
		"foes": []}
	calc_mods(rn)
	for id: String in opts.get("relics", []):
		if DADOS.RELICS.has(id) and not id in rn["relics"]:
			gain_relic(rn, id, false)
	for u: Dictionary in team:
		u["hp"] = u["max"]
	return rn


static func hero_unit(h: Dictionary) -> Dictionary:
	var hid: = String(h.get("id", "galinha_paladina"))
	var s: Dictionary = h.get("stats", {})
	var hp: = roundi(float(s.get("hp", 70.0)))
	return {"name": String(h.get("name", "Herói")), "kind": "heroi", "hid": hid, "role": "heroi", "lvl": int(h.get("level", 1)),
		"hp": hp, "max": hp, "atk": roundi(float(s.get("dano", 7.0))), "spd": 4, "armor": float(s.get("armor", 0.0)),
		"dodge": float(s.get("dodge", 0.0)), "crit": float(s.get("sorte", 5.0)) / 100.0, "cura": float(s.get("cura", 0.0)),
		"aggro": float(HERO_AGGRO.get(hid, 1.0)), "color": Color(1, 1, 1)}


static func has_power(rn: Dictionary, p: String) -> bool:
	return p in (rn.get("powers", []) as Array)


# ================================================================ bichos da fazenda (companheiros)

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
	var hp: = int(round(s[0] * (1.0 + 0.3 * (lvl - 1))))
	var col: = Color(0.8, 0.68, 0.5)
	if kind == "galinha" or kind == "vaca":
		col = Color(1.0, 0.97, 0.9) if kind == "galinha" else Color(0.98, 0.97, 0.95)
	elif D.ANIMALS.has(kind) and D.ANIMALS[kind].has("look"):
		col = D.ANIMALS[kind]["look"].get("color", col)
	return {"name": name, "kind": kind, "role": role, "lvl": lvl, "hp": hp, "max": hp,
		"atk": int(round(s[1] * (1.0 + 0.2 * (lvl - 1)))), "spd": int(s[2]), "color": col, "armor": 0.0, "dodge": 0.0,
		"crit": 0.0, "aggro": 3.0 if role == "tanque" else 1.0}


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
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return power(x) > power(y))
	return out


static func power(u: Dictionary) -> float:
	return u["max"] * 0.5 + u["atk"] * 4.0 + u["spd"]


# Companheiros que completam o herói: um tanque se o herói não aguenta, um
# curandeiro se ninguém cura, senão os mais fortes.
static func auto_companions(cs: Array, hero_id: String, n: = 2) -> Array:
	var out: = []
	var want: = ["cura", "tanque", "dano"]
	if hero_id in ["vaca_guardia", "galinha_paladina"]:
		want = ["cura", "dano", "tanque"]
	elif hero_id == "ovelha_curandeira":
		want = ["tanque", "dano", "cura"]
	for wr: String in want:
		if out.size() >= n:
			break
		for i in cs.size():
			if not i in out and cs[i]["role"] == wr:
				out.append(i)
				break
	for i in cs.size():
		if out.size() >= n:
			break
		if not i in out:
			out.append(i)
	return out


# ================================================================ modificadores

static func base_mods() -> Dictionary:
	return {"dmg": 1.0, "atk": 0, "shield": 0, "extra": 0.0, "taken": 1.0, "crit": 0.05, "regen": 0,
		"steal": 0.0, "stun": 0.0, "thorns": 0.0, "heal": 1.0, "rest": 0.3, "offers": 3, "e_atk": 1.0, "e_hp": 1.0,
		"gold": 1.0, "dodge": 0.0, "e_dodge": 0.0, "elite_dmg": 0.0, "hp_add": 0, "spell": 0, "win_heal": 0.0,
		"fire": 0.0, "pintinho": 0, "vagalume": 0, "perg_cura": 0.0, "relic_luck": 0.0, "hero_dmg": 0.0, "fe": 0.0,
		"hero_armor": 0.0, "cleave": 0.0, "hero_heal": 0.0, "hero_crit": 0.0, "area": 0.0, "hunt": 0.0}


static func bless_mod(id: String, m: Dictionary) -> void:
	match id:
		"ovo": m["dmg"] += 0.3
		"lama": m["shield"] += 20
		"suina": m["atk"] += 3
		"pena": m["extra"] += 0.2
		"casca": m["taken"] *= 0.8
		"milho": m["crit"] += 0.15
		"alface": m["regen"] += 3
		"trufa": m["steal"] += 0.2
		"la": m["hp_add"] += 20
		"sino": m["stun"] += 0.12
		"pimenta": m["thorns"] += 0.3
		"ninho": m["heal"] *= 2.0


static func relic_mod(id: String, m: Dictionary) -> void:
	match id:
		"cantil": m["rest"] *= 2.0
		"queijo": m["hp_add"] += 15
		"sininho": m["stun"] += 0.1
		"gosma": m["regen"] += 2
		"sapo_pelucia": m["dodge"] += 0.1
		"torrao": m["taken"] *= 0.9
		"picareta": m["atk"] += 2
		"capacete": m["shield"] += 15
		"carvao": m["crit"] += 0.1
		"cristal_canta": m["thorns"] += 0.2
		"asa": m["extra"] += 0.12
		"vela": m["elite_dmg"] += 0.25
		"grimorio": m["spell"] += 1
		"monoculo": m["dmg"] += 0.15
		"coroa_lata":
			m["gold"] *= 1.2
			m["dmg"] += 0.05
		"anel": m["steal"] += 0.1
		"lanterna": m["gold"] *= 1.25
		"mapa": m["offers"] += 1
		"bussola": m["win_heal"] += 0.08
		"ovo_ouro":
			m["gold"] *= 1.5
			m["hp_add"] -= 10
		"algodao":
			m["shield"] += 10
			m["dodge"] += 0.05
		"pena_dourada":
			m["extra"] += 0.08
			m["crit"] += 0.08
		"harpa": m["heal"] *= 1.5


static func set_mod(sid: String, k: int, m: Dictionary) -> void:
	match sid:
		"leiteria": m["heal"] *= 1.0 + 0.25 * k
		"brejo": m["regen"] += 2 * k
		"mina": m["atk"] += 3 * k
		"torre": m["dmg"] += 0.1 * k
		"nobreza":
			m["gold"] *= 1.0 + 0.15 * k
			m["crit"] += 0.05 * k
		"explorador":
			m["gold"] *= 1.0 + 0.15 * k
			m["win_heal"] += 0.05 * k
		"nuvens": m["dodge"] += 0.08 * k


# Contagem por conjunto das relíquias ativas: {set: n}.
static func set_counts(relics: Array) -> Dictionary:
	var out: = {}
	for id: String in relics:
		var s: = String(DADOS.RELICS.get(id, {}).get("set", ""))
		if s != "":
			out[s] = int(out.get(s, 0)) + 1
	return out


static func set_level(n: int) -> int:
	return 0 if n < 2 else (1 if n == 2 else 2)


static func gear_mod(gid: String, lv: int, hero_id: String, m: Dictionary) -> void:
	if lv <= 0:
		return
	var i: = clampi(lv, 1, 5) - 1
	if WEAPON_OF.has(gid):
		var own: = String(WEAPON_OF[gid]) == hero_id
		m["hero_dmg"] += float(WEAPON_OWN[i] if own else WEAPON_OTHER[i])
		if not own:
			return
		match gid:
			"arma_espada": m["fe"] += 0.01 * lv
			"arma_sino": m["hero_armor"] += 0.03 * lv
			"arma_machado": m["cleave"] += 0.08 * lv
			"arma_cajado": m["hero_heal"] += 0.12 * lv
			"arma_adaga": m["hero_crit"] += 0.04 * lv
			"arma_varinha": m["area"] += 0.08 * lv
			"arma_arco": m["hunt"] += 0.1 * lv
		return
	match gid:
		"perg_fogo": m["fire"] += float(PERG_FOGO[i])
		"perg_cura": m["perg_cura"] = maxf(float(m["perg_cura"]), float(PERG_CURA[i]))
		"perg_escudo": m["shield"] += int(PERG_ESCUDO[i])
		"masc_pintinho": m["pintinho"] += int(PET_PINTINHO[i])
		"masc_cachorro":
			m["gold"] *= 1.0 + float(PET_CACHORRO_OURO[i])
			m["relic_luck"] += float(PET_CACHORRO_SORTE[i])
		"masc_vagalume": m["vagalume"] += int(PET_VAGALUME[i])


# Refaz os modificadores do zero (bênçãos + relíquias ativas + sinergias +
# equipamentos + clima + Pimenta). Muda rn.mods NO LUGAR (a luta guarda a
# referência) e aplica a diferença de vida máxima na equipe.
static func calc_mods(rn: Dictionary) -> Dictionary:
	var m: = base_mods()
	var got: Dictionary = rn["got"]
	for id: String in got:
		for c in int(got[id]):
			bless_mod(id, m)
	for id: String in rn["relics"]:
		relic_mod(id, m)
	var sc: = set_counts(rn["relics"])
	for sid: String in sc:
		var k: = set_level(int(sc[sid]))
		if k > 0:
			set_mod(sid, k, m)
	var gear: Dictionary = rn["gear"]
	for gid: String in gear:
		gear_mod(gid, int(gear[gid]), String(rn["hero_id"]), m)
	match String(rn["clima"]):
		"neblina":
			m["dodge"] += 0.08
			m["e_dodge"] += 0.08
		"ouro": m["gold"] *= 1.4
		"lua":
			m["e_atk"] *= 1.15
			m["offers"] += 1
		"brisa": m["regen"] += 2
	var pim: = int(rn["pim"])
	m["e_hp"] *= 1.0 + 0.2 * pim
	m["e_atk"] *= 1.0 + 0.14 * pim
	# equipe maior = bichos mais fortes (o herói sozinho não fica impossível)
	var extra: = maxi(0, (rn["team"] as Array).size() - 1)
	m["e_hp"] *= 1.0 + 0.45 * extra
	m["e_atk"] *= 1.0 + 0.12 * extra
	var bf: Dictionary = rn["buff"]
	m["atk"] += int(bf.get("atk", 0))
	m["taken"] *= float(bf.get("taken", 1.0))
	var d: = int(m["hp_add"]) - int(rn["hp_added"])
	if d != 0:
		for u: Dictionary in rn["team"]:
			u["max"] = maxi(1, int(u["max"]) + d)
			if int(u["hp"]) > 0:
				u["hp"] = clampi(int(u["hp"]) + d, 1, int(u["max"]))
		rn["hp_added"] = int(m["hp_add"])
	if rn.get("mods") is Dictionary:
		var old: Dictionary = rn["mods"]
		old.clear()
		old.merge(m)
	else:
		rn["mods"] = m
	return rn["mods"]


# ================================================================ bênçãos e relíquias

static func offer(r: RandomNumberGenerator, n: = 3) -> Array:
	var pool: Array = DADOS.BLESS_ORDER.duplicate()
	var out: = []
	for i in mini(n, pool.size()):
		out.append(pool.pop_at(r.randi() % pool.size()))
	return out


static func choose_bless(rn: Dictionary, id: String) -> void:
	var tm: Array = rn["team"]
	match id:
		"leite":
			for u: Dictionary in tm:
				if u["hp"] > 0:
					u["hp"] = mini(u["max"], u["hp"] + maxi(1, roundi(u["max"] * 0.35)))
		"chifre":
			for u: Dictionary in tm:
				if u["role"] in ["tanque", "heroi"]:
					var add: = roundi(u["max"] * 0.3)
					u["max"] += add
					if u["hp"] > 0:
						u["hp"] += add
		"abobora":
			rn["revive"] = int(rn["revive"]) + 1
	rn["got"][id] = int(rn["got"].get(id, 0)) + 1
	calc_mods(rn)


static func relic_pool(rn: Dictionary) -> Array:
	var dg: String = DADOS.DUNGEONS[int(rn["dungeon"])]["id"]
	var out: = []
	for id: String in DADOS.RELIC_ORDER:
		if id in rn["relics"] or id in rn["lost"] or id in rn["held"]:
			continue
		var wh: = String(DADOS.RELICS[id].get("where", ""))
		if wh != "" and wh != dg:
			continue
		out.append(id)
	return out


# n relíquias sorteadas; as do conjunto da masmorra pesam o dobro.
static func relic_offer(rn: Dictionary, r: RandomNumberGenerator, n: = 3) -> Array:
	var pool: = relic_pool(rn)
	var ds: String = DADOS.DUNGEONS[int(rn["dungeon"])]["set"]
	var out: = []
	for k in n:
		if pool.is_empty():
			break
		var tot: = 0.0
		for id: String in pool:
			tot += 2.0 if String(DADOS.RELICS[id]["set"]) == ds else 1.0
		var x: = r.randf() * tot
		var pick: String = pool[pool.size() - 1]
		for id: String in pool:
			x -= 2.0 if String(DADOS.RELICS[id]["set"]) == ds else 1.0
			if x <= 0.0:
				pick = id
				break
		pool.erase(pick)
		out.append(pick)
	return out


static func gain_relic(rn: Dictionary, id: String, found: = true) -> void:
	if id == "" or id in rn["relics"]:
		return
	rn["relics"].append(id)
	if found:
		if not id in rn["found"]:
			rn["found"].append(id)
		rn["stats"]["reliquias"] = int(rn["stats"]["reliquias"]) + 1
	var cid: = "reliquia_" + id
	if not cid in rn["col"]:
		rn["col"].append(cid)
	if id == "pena_conde":
		rn["revive"] = int(rn["revive"]) + 1
	calc_mods(rn)


# ================================================================ mapa e salas

static func cur_row(rn: Dictionary) -> Array:
	var rows: Array = rn["map"][mini(int(rn["act"]), ACTS - 1)]
	return rows[mini(int(rn["step"]), rows.size() - 1)]


static func is_boss_row(rn: Dictionary) -> bool:
	return int(rn["step"]) >= int(rn["steps"])


# Dificuldade da sala atual.
static func room_x(rn: Dictionary) -> float:
	var dd: Dictionary = DADOS.DUNGEONS[int(rn["dungeon"])]
	return 1.0 + float(dd["base"]) + int(rn["act"]) * 1.5 + int(rn["step"]) * 0.32


static func enter(rn: Dictionary, idx: int) -> Dictionary:
	var row: = cur_row(rn)
	var d: Dictionary = row[clampi(idx, 0, row.size() - 1)]
	rn["room"] = d
	rn["rooms"] = int(rn["rooms"]) + 1
	rn["stats"]["salas"] = int(rn["stats"]["salas"]) + 1
	return d


static func advance(rn: Dictionary) -> void:
	rn["step"] = int(rn["step"]) + 1
	if int(rn["step"]) > int(rn["steps"]):
		rn["act"] = int(rn["act"]) + 1
		rn["step"] = 0
		if int(rn["act"]) >= ACTS:
			rn["act"] = ACTS - 1
			rn["step"] = int(rn["steps"])
			rn["won"] = true
			rn["over"] = true
			return
		# entre os andares a equipe respira
		rest(rn["team"], 0.25)


static func rest(tm: Array, k: float) -> void:
	if k <= 0.0:
		return
	for u: Dictionary in tm:
		if u["hp"] > 0:
			u["hp"] = mini(u["max"], u["hp"] + maxi(1, roundi(u["max"] * k)))


static func make_foe(kind: String, x: float, elite: bool, m: Dictionary) -> Dictionary:
	var e: Dictionary = DADOS.ENEMIES[kind]
	var hp: = maxi(1, roundi((9.0 + x * 6.0 + x * x * 1.3) * float(e["hp"]) * (1.6 if elite else 1.0) * float(m["e_hp"])))
	var atk: = maxi(1, roundi((1.8 + x * 1.35) * float(e["atk"]) * (1.15 if elite else 1.0) * float(m["e_atk"])))
	return {"kind": kind, "name": ("Grande " if elite else "") + String(e["name"]), "hp": hp, "max": hp, "atk": atk, "atk0": atk,
		"boss": bool(e.get("boss", false)), "elite": elite, "minion": bool(e.get("minion", false)), "trait": String(e.get("trait", "")),
		"ai": String(e.get("ai", "")), "rage": false, "sh": 0, "fuse": 3, "stolen": "", "flee": 0, "stun": false,
		"revived": false, "used": false, "x": x}


# Grupo de bichos da sala (sorteado pela semente da porta: mesma partida, mesmos bichos).
static func room_foes(rn: Dictionary, d: Dictionary) -> Array:
	var r: = RandomNumberGenerator.new()
	r.seed = int(d.get("seed", 1))
	var dd: Dictionary = DADOS.DUNGEONS[int(rn["dungeon"])]
	var pool: Array = dd["pool"]
	var x: = room_x(rn)
	var m: Dictionary = rn["mods"]
	var act: = int(rn["act"])
	var step: = int(rn["step"])
	var pim: = int(rn["pim"])
	var out: = []
	match String(d["type"]):
		"chefe":
			out.append(make_foe(String(d["boss"]), x, false, m))
			if act == 1 or pim >= 2:
				out.append(make_foe(pool[r.randi() % pool.size()], x * 0.85, false, m))
		"elite":
			out.append(make_foe(pool[r.randi() % pool.size()], x, true, m))
			if act == 1 or pim >= 3:
				out.append(make_foe(pool[r.randi() % pool.size()], x * 0.9, false, m))
		_:
			var n: = 1 if act == 0 and step == 0 else 2
			if act == 1 and step >= 2:
				n = 3
			if pim >= 3:
				n += 1
			n = mini(n, 3)
			for i in n:
				out.append(make_foe(pool[r.randi() % pool.size()], x * (1.0 if i == 0 else 0.85), false, m))
	return out


# ================================================================ luta

static func _ev(F: Dictionary, type: String, text: String, src: int, dst: int, dmg: = 0, crit: = false) -> void:
	var hp: = []
	var mx: = []
	for u: Dictionary in F["team"]:
		hp.append(u["hp"])
		mx.append(u["max"])
	var fhp: = []
	var fmx: = []
	var fk: = []
	var fn: = []
	var fsh: = []
	var fz: = []
	var fb: = []
	for e: Dictionary in F["foes"]:
		fhp.append(e["hp"])
		fmx.append(e["max"])
		fk.append(e["kind"])
		fn.append(e["name"])
		fsh.append(e["sh"])
		fz.append(int(e["fuse"]) if e["ai"] == "bomb" else -1)
		fb.append(2 if e["boss"] else (1 if e["elite"] else 0))
	F["out"].append({"type": type, "text": text, "src": src, "dst": dst, "dmg": dmg, "crit": crit, "hp": hp, "max": mx,
		"fhp": fhp, "fmax": fmx, "fk": fk, "fn": fn, "fsh": fsh, "fz": fz, "fb": fb, "sh": int(F["sh"])})


static func _line(lines: Dictionary, kind: String, r: RandomNumberGenerator, a: String, b: String, d: int) -> String:
	var opts: Array = lines.get(kind, lines.get("", ["{a} bate em {b}: -{d}"]))
	var s: String = opts[r.randi() % opts.size()]
	return s.format({"a": a, "b": b, "d": d})


static func alive(tm: Array) -> Array:
	var out: = []
	for i in tm.size():
		if tm[i]["hp"] > 0:
			out.append(i)
	return out


static func lost(tm: Array) -> bool:
	return alive(tm).is_empty()


static func _foes_alive(F: Dictionary) -> Array:
	return alive(F["foes"])


static func _all_dead(F: Dictionary) -> bool:
	return _foes_alive(F).is_empty()


static func team_frac(tm: Array) -> float:
	var hp: = 0
	var mx: = 0
	for u: Dictionary in tm:
		hp += maxi(0, int(u["hp"]))
		mx += int(u["max"])
	return hp / float(maxi(1, mx))


static func _most_hurt(tm: Array, limit: = 0.999) -> int:
	var best: = -1
	var best_f: = limit
	for i in tm.size():
		var u: Dictionary = tm[i]
		if u["hp"] <= 0:
			continue
		var f: float = u["hp"] / float(maxi(1, u["max"]))
		if f < best_f:
			best_f = f
			best = i
	return best


static func _front(F: Dictionary) -> int:
	var al: = _foes_alive(F)
	return al[0] if not al.is_empty() else -1


static func _weakest(F: Dictionary) -> int:
	var best: = -1
	for j: int in _foes_alive(F):
		if best < 0 or F["foes"][j]["hp"] < F["foes"][best]["hp"]:
			best = j
	return best


static func _strongest(F: Dictionary) -> int:
	var best: = -1
	for j: int in _foes_alive(F):
		if best < 0 or F["foes"][j]["hp"] > F["foes"][best]["hp"]:
			best = j
	return best


# Prioridade do caçador: bomba > ladrão com relíquia > quem cura > invocador > o mais fraco.
static func _prio_target(F: Dictionary) -> int:
	var best: = -1
	var best_v: = -1.0
	for j: int in _foes_alive(F):
		var e: Dictionary = F["foes"][j]
		var v: float = 1.0 - e["hp"] / float(maxi(1, e["max"])) * 0.5
		match String(e["ai"]):
			"bomb": v += 10.0
			"thief": v += 8.0 if e["stolen"] != "" else 4.0
			"healer": v += 6.0
			"summon": v += 5.0
			"shield": v += 3.0
		if v > best_v:
			best_v = v
			best = j
	return best


static func _next_alive(F: Dictionary, j: int) -> int:
	for k: int in _foes_alive(F):
		if k != j:
			return k
	return -1


static func pick_target(tm: Array, r: RandomNumberGenerator) -> int:
	var total: = 0.0
	var al: = alive(tm)
	for i: int in al:
		total += float(tm[i].get("aggro", 1.0))
	var x: = r.randf() * total
	for i: int in al:
		x -= float(tm[i].get("aggro", 1.0))
		if x <= 0.0:
			return i
	return al[al.size() - 1]


static func gold_for(rn: Dictionary, e: Dictionary) -> int:
	var g: = 2.0 + float(e["x"]) * 0.8
	if e["boss"]:
		g *= 5.0
	elif e["elite"]:
		g *= 2.0
	elif e["minion"]:
		g *= 0.3
	if has_power(rn, "bolso_fundo"):
		g *= 1.6
	return maxi(1, int(round(g * float(rn["mods"]["gold"]))))


static func _heal(F: Dictionary, src: int, tg: int, amt: int, txt: String) -> int:
	var v: Dictionary = F["team"][tg]
	var real: = mini(maxi(0, amt), int(v["max"]) - int(v["hp"]))
	if real <= 0 or v["hp"] <= 0:
		return 0
	v["hp"] += real
	_ev(F, "heal", txt.format({"a": "", "b": v["name"], "d": real}), src, tg, real)
	return real


# Um golpe da equipe (i) num bicho (j). mul: multiplicador; force_crit: crítico garantido.
static func _strike(F: Dictionary, i: int, j: int, mul: float, can_double: = true, force_crit: = false) -> void:
	if j < 0:
		return
	var tm: Array = F["team"]
	var u: Dictionary = tm[i]
	var e: Dictionary = F["foes"][j]
	var m: Dictionary = F["m"]
	var r: RandomNumberGenerator = F["r"]
	var hid: = String(u.get("hid", ""))
	var ignore: = hid == "coruja_maga"
	var dbl: = int(u.get("spd", 4)) * 0.03 + float(m["extra"]) + (0.25 if hid == "raposa_ladina" else 0.0)
	var hits: = 2 if can_double and r.randf() < dbl else 1
	for h in hits:
		if e["hp"] <= 0:
			break
		var dodge: = (0.18 if e["trait"] == "dodge" else 0.0) + float(m["e_dodge"])
		if not ignore and r.randf() < dodge:
			_ev(F, "miss", "%s erra: %s desviou!" % [u["name"], e["name"]], i, FOE + j)
			continue
		var role: String = u["role"]
		var cc: = float(m["crit"]) + float(u.get("crit", 0.0)) + (0.08 if role == "dano" else 0.0) + (float(m["hero_crit"]) if role == "heroi" else 0.0)
		var crit: = force_crit or r.randf() < cc
		var rm: = 1.0
		match role:
			"dano": rm = 1.2
			"cura": rm = 0.8
			"heroi": rm = 1.0 + float(m["hero_dmg"])
		var dmg: = (int(u["atk"]) + int(m["atk"])) * float(m["dmg"]) * mul * rm * r.randf_range(0.85, 1.15) * (2.0 if crit else 1.0)
		if e["trait"] == "armor" and not ignore:
			dmg *= 0.7
		if e["boss"] or e["elite"]:
			dmg *= 1.0 + float(m["elite_dmg"]) + (0.5 + float(m["hunt"]) if hid == "bode_cacador" else 0.0)
		if int(u.get("sticky", 0)) > 0:
			dmg *= 0.7
		var d: = maxi(1, roundi(dmg))
		var lines: Dictionary = DADOS.HERO_LINES if role == "heroi" else DADOS.TEAM_LINES
		var txt: = _line(lines, hid if role == "heroi" else String(u["kind"]), r, u["name"], e["name"], d)
		if crit:
			txt = "CRÍTICO! " + txt
		elif h == 1:
			txt = "De novo! " + txt
		_hit_foe(F, i, j, d, crit, txt)


static func _hit_foe(F: Dictionary, src: int, j: int, dmg: int, crit: bool, txt: String) -> void:
	var e: Dictionary = F["foes"][j]
	var m: Dictionary = F["m"]
	var absorbed: = mini(int(e["sh"]), dmg)
	e["sh"] = int(e["sh"]) - absorbed
	var real: = dmg - absorbed
	e["hp"] = maxi(0, int(e["hp"]) - real)
	if absorbed > 0:
		txt += " (casco segurou %d)" % absorbed
	if e["ai"] == "berserk" and real > 0 and e["hp"] > 0 and int(e["atk"]) < int(e["atk0"]) * 2:
		e["atk"] = mini(int(e["atk0"]) * 2, int(e["atk"]) + maxi(1, roundi(int(e["atk0"]) * 0.2)))
		txt += " (ficou mais brava!)"
	if src >= 0 and src < F["team"].size():
		var u: Dictionary = F["team"][src]
		var st: = float(m["steal"])
		if String(u.get("hid", "")) == "porco_barbaro" and has_power(F["rn"], "furia_suina") and u["hp"] * 2 < u["max"]:
			st += 0.25
		if st > 0.0 and u["hp"] > 0 and u["hp"] < u["max"] and real > 0:
			u["hp"] = mini(int(u["max"]), int(u["hp"]) + maxi(1, roundi(real * st)))
		if e["trait"] == "thorns" and real > 0:
			var back: = maxi(1, roundi(real * 0.15))
			u["hp"] = maxi(1, int(u["hp"]) - back)
			txt += " (espinho: -%d)" % back
	_ev(F, "hit", txt, src, FOE + j, real, crit)
	if e["hp"] <= 0:
		_foe_down(F, j)


static func _foe_down(F: Dictionary, j: int) -> void:
	var e: Dictionary = F["foes"][j]
	var rn: Dictionary = F["rn"]
	if e["ai"] == "lich" and not e["revived"]:
		e["revived"] = true
		e["hp"] = maxi(1, int(e["max"]) / 2)
		_ev(F, "summon", "%s levantou do pó! Volta com metade da vida." % e["name"], FOE + j, FOE + j)
		return
	if not e["minion"]:
		rn["kills"] = int(rn["kills"]) + 1
		rn["stats"]["inimigos"] = int(rn["stats"]["inimigos"]) + 1
		var cid: = ("chefe_" if e["boss"] else "bicho_") + String(e["kind"])
		if not cid in rn["col"]:
			rn["col"].append(cid)
	if e["boss"]:
		rn["bosses"].append(e["kind"])
	rn["gold"] = int(rn["gold"]) + gold_for(rn, e)
	var txt: = "%s caiu!" % e["name"]
	if e["ai"] == "bomb":
		rn["stats"]["bombas"] = int(rn["stats"]["bombas"]) + 1
		txt = "%s desarmado antes do BUM!" % e["name"]
	if String(e["stolen"]) != "":
		var rel: String = e["stolen"]
		e["stolen"] = ""
		rn["held"].erase(rel)
		rn["relics"].append(rel)
		rn["stats"]["gamba"] = int(rn["stats"]["gamba"]) + 1
		calc_mods(rn)
		txt = "%s caiu e largou a %s!" % [e["name"], DADOS.RELICS[rel]["name"]]
	_ev(F, "kill", txt, -9, FOE + j)


# Dano de um bicho (j) num membro da equipe (ti). Devolve o dano que entrou.
static func _hit_team(F: Dictionary, j: int, ti: int, raw: float, txt_kind: = "") -> int:
	var tm: Array = F["team"]
	var u: Dictionary = tm[ti]
	if u["hp"] <= 0:
		return 0
	var e: Dictionary = F["foes"][j]
	var m: Dictionary = F["m"]
	var r: RandomNumberGenerator = F["r"]
	if r.randf() < float(u.get("dodge", 0.0)) + float(m["dodge"]):
		_ev(F, "miss", "%s desviou de %s!" % [u["name"], e["name"]], FOE + j, ti)
		return 0
	var arm: = float(u.get("armor", 0.0)) + (float(m["hero_armor"]) if u["role"] == "heroi" else 0.0)
	var dmg: = raw * float(m["taken"]) * (1.0 - clampf(arm, 0.0, 0.6)) * (0.85 if u["role"] == "tanque" else 1.0)
	if has_power(F["rn"], "muralha_leite") and ti != 0 and tm[0]["hp"] > 0:
		dmg *= 0.8
	var d: = maxi(1, roundi(dmg))
	var absorbed: = mini(int(F["sh"]), d)
	F["sh"] = int(F["sh"]) - absorbed
	var real: = d - absorbed
	u["hp"] = maxi(0, int(u["hp"]) - real)
	var txt: = _line(DADOS.ENEMY_LINES, e["kind"] if txt_kind == "" else txt_kind, r, e["name"], u["name"], real)
	if absorbed > 0:
		txt += " (o escudo segurou %d)" % absorbed
	if e["trait"] == "vamp" and real > 0:
		e["hp"] = mini(int(e["max"]), int(e["hp"]) + maxi(1, roundi(real * 0.3)))
	_ev(F, "ehit", txt, FOE + j, ti, real)
	if float(m["thorns"]) > 0.0 and e["hp"] > 0:
		var back: = maxi(1, roundi(d * float(m["thorns"])))
		e["hp"] = maxi(0, int(e["hp"]) - back)
		_ev(F, "hit", "%s se espetou: -%d" % [e["name"], back], ti, FOE + j, back)
		if e["hp"] <= 0:
			_foe_down(F, j)
	_down(F, ti)
	return real


static func _down(F: Dictionary, i: int) -> void:
	var u: Dictionary = F["team"][i]
	if u["hp"] > 0:
		return
	var rn: Dictionary = F["rn"]
	if int(rn["revive"]) > 0:
		rn["revive"] = int(rn["revive"]) - 1
		u["hp"] = maxi(1, int(u["max"]) / 2)
		_ev(F, "heal", "%s levantou com uma força escondida!" % u["name"], -9, i)
	else:
		rn["falls"] = int(rn["falls"]) + 1
		_ev(F, "fall", "%s desmaiou de forma dramática." % u["name"], -9, i)


static func _summon(F: Dictionary, kind: String, by: Dictionary, n: int) -> int:
	var fo: Array = F["foes"]
	var made: = 0
	for k in n:
		if _foes_alive(F).size() >= MAX_FOES:
			break
		var f: = make_foe(kind, float(by["x"]) * 0.75, false, F["m"])
		f["minion"] = true
		var slot: = -1
		for j in fo.size():
			if fo[j]["hp"] <= 0 and not fo[j]["boss"]:
				slot = j
				break
		if slot >= 0:
			fo[slot] = f
		elif fo.size() < MAX_FOES:
			fo.append(f)
			slot = fo.size() - 1
		else:
			break
		made += 1
		_ev(F, "summon", "%s chamou %s!" % [by["name"], f["name"]], -9, FOE + slot)
	return made


static func _hero_act(F: Dictionary, i: int) -> void:
	var u: Dictionary = F["team"][i]
	var rn: Dictionary = F["rn"]
	var m: Dictionary = F["m"]
	var rnd: int = F["rnd"]
	var tm: Array = F["team"]
	match String(u["hid"]):
		"galinha_paladina":
			_strike(F, i, _weakest(F), 1.0)
			var fe: = roundi(u["max"] * (0.04 + float(m["fe"])) * float(m["heal"]))
			_heal(F, i, i, fe, "Fé da Paladina: {b} se cura +{d}")
			if has_power(rn, "juizo_galinha") and rnd % 4 == 0 and not _all_dead(F):
				_ev(F, "info", "JUÍZO DA GALINHA! Luz sagrada em todos os bichos!", i, -3)
				for j: int in _foes_alive(F):
					_strike(F, i, j, 1.5, false)
		"vaca_guardia":
			_strike(F, i, _front(F), 1.0)
			if has_power(rn, "mugido_atordoante") and rnd % 3 == 0 and not _all_dead(F):
				var n: = 0
				for j: int in _foes_alive(F):
					var e: Dictionary = F["foes"][j]
					if not e["boss"] or F["r"].randf() < 0.5:
						e["stun"] = true
						n += 1
				_ev(F, "info", "MUUUUU! O mugido deixou %d bicho(s) tonto(s)." % n, i, -3)
		"porco_barbaro":
			var mul: float = 1.0 + (1.0 - u["hp"] / float(maxi(1, u["max"])))
			if has_power(rn, "rodopio_lama"):
				_ev(F, "info", "Rodopio de Lama! O Porco gira e acerta todo mundo.", i, -3)
				for j: int in _foes_alive(F):
					_strike(F, i, j, mul, false)
			else:
				var j0: = _front(F)
				_strike(F, i, j0, mul)
				var k: = _next_alive(F, j0)
				if k >= 0:
					_strike(F, i, k, mul * (0.4 + float(m["cleave"])), false)
		"ovelha_curandeira":
			if has_power(rn, "la_revigorante") and not F["revived"]:
				for k in tm.size():
					if tm[k]["hp"] <= 0:
						F["revived"] = true
						tm[k]["hp"] = maxi(1, roundi(tm[k]["max"] * 0.4))
						_ev(F, "heal", "Lã Revigorante! %s levanta fofinho." % tm[k]["name"], i, k, tm[k]["hp"])
						break
			var tg: = _most_hurt(tm, 0.95)
			if tg >= 0:
				var amt: = roundi((float(u.get("cura", 8.0)) + u["atk"] * 0.5) * float(m["heal"]) * (1.0 + float(m["hero_heal"])))
				var v: Dictionary = tm[tg]
				var over: = maxi(0, amt - (int(v["max"]) - int(v["hp"])))
				_heal(F, i, tg, amt, "{a}A Ovelha canta para {b}: +{d}".format({"a": ""}))
				if has_power(rn, "nuvem_la"):
					for k2 in tm.size():
						if k2 != tg:
							_heal(F, i, k2, roundi(amt * 0.3), "Nuvem de Lã cobre {b}: +{d}")
					if over > 0:
						F["sh"] = int(F["sh"]) + over
						_ev(F, "info", "A lã que sobrou vira escudo: +%d" % over, i, -2)
			_strike(F, i, _front(F), 0.6, false)
		"raposa_ladina":
			var j: = _weakest(F)
			for k3: int in _foes_alive(F):
				if String(F["foes"][k3]["stolen"]) != "":
					j = k3
			_strike(F, i, j, 1.0, true, rnd == 1)
			if has_power(rn, "golpe_sombras"):
				for k4: int in _foes_alive(F):
					var e2: Dictionary = F["foes"][k4]
					if not e2["boss"] and e2["hp"] * 4 < e2["max"]:
						_hit_foe(F, i, k4, int(e2["hp"]) + int(e2["sh"]), true, "Golpe nas Sombras! %s some num piscar." % e2["name"])
		"coruja_maga":
			for j2: int in _foes_alive(F):
				_strike(F, i, j2, 0.6 + float(m["area"]), false)
			if has_power(rn, "bola_fogo") and rnd % 3 == 0 and not _all_dead(F):
				var s: = _strongest(F)
				_ev(F, "info", "BOLA DE FOGO na cara de %s!" % F["foes"][s]["name"], i, FOE + s)
				_strike(F, i, s, 2.0, false)
		"bode_cacador":
			_strike(F, i, _prio_target(F), 1.0)
			if has_power(rn, "chuva_flechas") and rnd % 2 == 0 and not _all_dead(F):
				_ev(F, "info", "Chuva de Flechas!", i, -3)
				for j3: int in _foes_alive(F):
					_strike(F, i, j3, 0.7, false)
		_:
			_strike(F, i, _front(F), 1.0)


static func _ally_act(F: Dictionary, i: int) -> void:
	var u: Dictionary = F["team"][i]
	var m: Dictionary = F["m"]
	if u["role"] == "cura":
		var tg: = _most_hurt(F["team"], 0.9)
		if tg >= 0:
			var amt: = maxi(2, roundi((u["atk"] * 0.7 + 2) * float(m["heal"])))
			var v: Dictionary = F["team"][tg]
			var real: = mini(amt, int(v["max"]) - int(v["hp"]))
			v["hp"] += real
			_ev(F, "heal", _line({"": DADOS.HEAL_LINES}, "", F["r"], u["name"], v["name"], real), i, tg, real)
			return
	_strike(F, i, _weakest(F) if u["role"] == "dano" else _front(F), 1.0)


# Mascotes e pergaminho de cura agem depois da equipe.
static func _pets(F: Dictionary) -> void:
	var m: Dictionary = F["m"]
	var tm: Array = F["team"]
	if int(m["pintinho"]) > 0 and not _all_dead(F):
		var al: = _foes_alive(F)
		var j: int = al[F["r"].randi() % al.size()]
		var d: = maxi(1, roundi(int(m["pintinho"]) * (1.0 + float(F["foes"][j]["x"]) * 0.15)))
		_hit_foe(F, -9, j, d, false, "O Pintinho Ajudante bica %s: -%d" % [F["foes"][j]["name"], d])
	if int(m["vagalume"]) > 0:
		var tg: = _most_hurt(tm, 0.95)
		if tg >= 0:
			_heal(F, -9, tg, roundi((int(m["vagalume"]) + tm[tg]["max"] * 0.03) * float(m["heal"])), "O Vagalume brilha em {b}: +{d}")
	if float(m["perg_cura"]) > 0.0 and not F["pcura"]:
		var tg2: = _most_hurt(tm, 0.35)
		if tg2 >= 0:
			F["pcura"] = true
			_heal(F, -9, tg2, roundi(tm[tg2]["max"] * float(m["perg_cura"])), "Pergaminho de Cura em {b}: +{d}")


static func _foe_attack(F: Dictionary, j: int, mul: float) -> void:
	var e: Dictionary = F["foes"][j]
	var tm: Array = F["team"]
	var r: RandomNumberGenerator = F["r"]
	var rnd: int = F["rnd"]
	var n_atk: = 2 if e["trait"] == "double" else 1
	for a in n_atk:
		if lost(tm) or e["hp"] <= 0:
			break
		var area: bool = e["boss"] and rnd % 3 == 0 and a == 0
		var targets: Array = alive(tm) if area else [pick_target(tm, r)]
		if area:
			_ev(F, "info", "%s se enfurece e ataca todo mundo!" % e["name"], FOE + j, -2)
		for ti: int in targets:
			var raw: = int(e["atk"]) * mul * r.randf_range(0.85, 1.15) * (0.7 if area else 1.0) * (0.6 if n_atk == 2 else 1.0)
			var got: = _hit_team(F, j, ti, raw)
			if got > 0 and tm[ti]["hp"] > 0:
				match String(e["ai"]):
					"poison":
						tm[ti]["poison"] = 3
						tm[ti]["pdmg"] = maxi(1, roundi(int(e["atk"]) * 0.35))
						_ev(F, "info", "%s está envenenado!" % tm[ti]["name"], FOE + j, ti)
					"sticky":
						tm[ti]["sticky"] = 2
						_ev(F, "info", "%s ficou grudento (bate mais fraco)." % tm[ti]["name"], FOE + j, ti)


static func _area(F: Dictionary, j: int, k: float, txt: String) -> void:
	_ev(F, "info", txt, FOE + j, -2)
	var e: Dictionary = F["foes"][j]
	for ti: int in alive(F["team"]):
		_hit_team(F, j, ti, int(e["atk"]) * k * F["r"].randf_range(0.9, 1.1))


static func _foe_act(F: Dictionary, j: int) -> void:
	var e: Dictionary = F["foes"][j]
	var rn: Dictionary = F["rn"]
	var tm: Array = F["team"]
	var r: RandomNumberGenerator = F["r"]
	var rnd: int = F["rnd"]
	var mul: = 1.0 + maxf(0.0, rnd - (14 if e["boss"] else 9)) * 0.25
	if e["boss"] and not e["rage"] and e["hp"] < e["max"] * (0.7 if int(rn["pim"]) >= 4 else 0.5):
		e["rage"] = true
		e["atk"] = roundi(int(e["atk"]) * 1.3)
		_ev(F, "info", "%s ficou FURIOSO! Bate mais forte agora." % e["name"], FOE + j, -2)
	match String(e["ai"]):
		"summon":
			if rnd % 3 == 2 and _summon(F, "esporo", e, 1) > 0:
				return
		"healer":
			var best: = -1
			var bf: = 0.7
			for k: int in _foes_alive(F):
				var f: Dictionary = F["foes"][k]
				var fr: float = f["hp"] / float(maxi(1, f["max"]))
				if fr < bf:
					bf = fr
					best = k
			if best >= 0:
				var f2: Dictionary = F["foes"][best]
				var amt: = mini(roundi(f2["max"] * 0.25), int(f2["max"]) - int(f2["hp"]))
				f2["hp"] += amt
				_ev(F, "eheal", "%s faz um curativo em %s: +%d" % [e["name"], f2["name"], amt], FOE + j, FOE + best, amt)
				return
		"bomb":
			e["fuse"] = int(e["fuse"]) - 1
			if int(e["fuse"]) <= 0:
				_area(F, j, 2.2, "BUUUM! %s explodiu!" % e["name"])
				e["hp"] = 0
				_ev(F, "kill", "Sobrou só o capacete do %s." % e["name"], -9, FOE + j)
			else:
				_ev(F, "info", "Tic... tac... %s explode em %d!" % [e["name"], int(e["fuse"])], FOE + j, FOE + j)
			return
		"thief":
			if String(e["stolen"]) == "" and not (rn["relics"] as Array).is_empty():
				if has_power(rn, "bolso_fundo"):
					_ev(F, "info", "%s tentou roubar, mas a Raposa segurou o bolso!" % e["name"], FOE + j, 0)
					e["ai"] = ""
					return
				var rels: Array = rn["relics"]
				var rel: String = rels[r.randi() % rels.size()]
				rels.erase(rel)
				rn["held"].append(rel)
				e["stolen"] = rel
				calc_mods(rn)
				_ev(F, "info", "%s roubou a %s! Derrube ele antes que fuja!" % [e["name"], DADOS.RELICS[rel]["name"]], FOE + j, -2)
				return
			if String(e["stolen"]) != "":
				e["flee"] = int(e["flee"]) + 1
				if int(e["flee"]) >= 3:
					var rel2: String = e["stolen"]
					rn["held"].erase(rel2)
					rn["lost"].append(rel2)
					e["stolen"] = ""
					e["hp"] = 0
					_ev(F, "kill", "%s fugiu com a %s! Perdida nesta expedição." % [e["name"], DADOS.RELICS[rel2]["name"]], -9, FOE + j)
					return
		"shield":
			if rnd % 2 == 1:
				for k2: int in _foes_alive(F):
					var f3: Dictionary = F["foes"][k2]
					f3["sh"] = int(f3["sh"]) + roundi(f3["max"] * 0.15)
				_ev(F, "info", "%s dá casco para todo mundo: escudo nos bichos!" % e["name"], FOE + j, -3)
				return
		"hypno":
			if rnd % 2 == 0:
				var al: = alive(tm)
				var ti: int = al[r.randi() % al.size()]
				tm[ti]["stun"] = true
				_ev(F, "info", "%s abre o leque: %s ficou hipnotizado!" % [e["name"], tm[ti]["name"]], FOE + j, ti)
				return
		"storm":
			if rnd % 2 == 0:
				_area(F, j, 0.6, "%s solta um TROVÃO em todo mundo!" % e["name"])
				return
		"rei":
			if not e["used"] and e["hp"] * 2 < e["max"]:
				e["used"] = true
				if _summon(F, "lodo", e, 2) > 0:
					return
		"conde":
			if rnd % 4 == 0 and _summon(F, "corvo", e, 1) > 0:
				return
		"rainha":
			if rnd % 3 == 0 and _summon(F, "aranha", e, 2) > 0:
				return
			if rnd % 3 == 1 and rnd > 1:
				var al2: = alive(tm)
				var t2: int = al2[r.randi() % al2.size()]
				tm[t2]["stun"] = true
				_ev(F, "info", "A Rainha enrola %s na teia!" % tm[t2]["name"], FOE + j, t2)
		"dragao":
			if rnd % 2 == 0:
				_area(F, j, 0.75, "%s cospe um bafo de LAMA em todo mundo!" % e["name"])
				for ti2: int in alive(tm):
					tm[ti2]["poison"] = 2
					tm[ti2]["pdmg"] = maxi(1, roundi(int(e["atk"]) * 0.2))
				return
		"lich":
			if rnd % 3 == 0 and _summon(F, "fantasma", e, 1) > 0:
				return
	_foe_attack(F, j, mul)


static func _win(F: Dictionary) -> Array:
	var m: Dictionary = F["m"]
	var tm: Array = F["team"]
	_ev(F, "win", "Sala limpa!", -9, -3)
	if float(m["win_heal"]) > 0.0:
		for u: Dictionary in tm:
			if u["hp"] > 0:
				u["hp"] = mini(u["max"], u["hp"] + maxi(1, roundi(u["max"] * float(m["win_heal"]))))
		_ev(F, "heal", "A equipe respira depois da luta.", -9, -2)
	for u2: Dictionary in tm:
		u2["stun"] = false
		u2["poison"] = 0
		u2["sticky"] = 0
	return F["out"]


static func fight(rn: Dictionary, foes: Array, r: RandomNumberGenerator) -> Array:
	var m: Dictionary = rn["mods"]
	var tm: Array = rn["team"]
	rn["foes"] = foes
	var F: = {"rn": rn, "team": tm, "foes": foes, "m": m, "sh": int(m["shield"]), "rnd": 0, "out": [], "r": r,
		"revived": false, "pcura": false}
	for u: Dictionary in tm:
		u["stun"] = false
		u["poison"] = 0
		u["sticky"] = 0
	for j in foes.size():
		var e: Dictionary = foes[j]
		var tag: = String(DADOS.AI_NAME.get(e["ai"], DADOS.TRAIT_NAME.get(e["trait"], "")))
		if tag != "":
			_ev(F, "info", "%s: %s." % [e["name"], tag], -9, FOE + j)
	if int(F["sh"]) > 0:
		_ev(F, "info", "Escudo da equipe: %d" % int(F["sh"]), -9, -2)
	var hero: Dictionary = tm[0]
	if has_power(rn, "ovo_bento") and hero["hp"] > 0:
		var add: = roundi(hero["max"] * 0.15)
		F["sh"] = int(F["sh"]) + add
		_ev(F, "info", "Ovo Bento: a Paladina abençoa a equipe com %d de escudo." % add, 0, -2)
	if int(m["spell"]) > 0:
		for j2: int in _foes_alive(F):
			var e2: Dictionary = foes[j2]
			_hit_foe(F, -9, j2, maxi(1, roundi(4 + float(e2["x"]) * 2.0)), false, "O Grimório morde %s" % e2["name"])
	if float(m["fire"]) > 0.0:
		for j3: int in _foes_alive(F):
			var e3: Dictionary = foes[j3]
			var d3: = maxi(1, roundi(e3["max"] * float(m["fire"]) * (0.5 if e3["boss"] else 1.0)))
			_hit_foe(F, -9, j3, d3, false, "Pergaminho de Fogo queima %s: -%d" % [e3["name"], d3])
	if has_power(rn, "armadilha_bode") and hero["hp"] > 0 and not _all_dead(F):
		var jt: = _prio_target(F)
		var et: Dictionary = foes[jt]
		var dt: = maxi(1, roundi(et["max"] * (0.1 if et["boss"] else 0.25)))
		_hit_foe(F, 0, jt, dt, false, "Armadilha do Bode pega %s: -%d" % [et["name"], dt])
	if _all_dead(F):
		return _win(F)
	var frozen: = has_power(rn, "tempo_parado")
	while true:
		F["rnd"] = int(F["rnd"]) + 1
		var rnd: int = F["rnd"]
		for i in tm.size():
			var u: Dictionary = tm[i]
			if u["hp"] <= 0:
				continue
			if u["stun"]:
				u["stun"] = false
				_ev(F, "info", "%s está tonto e perde a vez." % u["name"], i, i)
				continue
			if u["role"] == "heroi":
				_hero_act(F, i)
			else:
				_ally_act(F, i)
			if _all_dead(F):
				break
		if not _all_dead(F):
			_pets(F)
		if _all_dead(F):
			return _win(F)
		if int(m["regen"]) > 0:
			var healed: = 0
			for u3: Dictionary in tm:
				if u3["hp"] > 0 and u3["hp"] < u3["max"]:
					u3["hp"] = mini(u3["max"], u3["hp"] + int(m["regen"]))
					healed += 1
			if healed > 0:
				_ev(F, "heal", "Todo mundo se cura +%d" % int(m["regen"]), -9, -2, int(m["regen"]))
		if frozen and rnd == 1:
			_ev(F, "info", "Tempo Parado! Os bichos ficam congelados nesta rodada.", 0, -3)
		else:
			for j in foes.size():
				var e: Dictionary = foes[j]
				if e["hp"] <= 0:
					continue
				if e["stun"]:
					e["stun"] = false
					_ev(F, "info", "%s está tonto e perde a vez." % e["name"], FOE + j, FOE + j)
					continue
				if r.randf() < float(m["stun"]):
					_ev(F, "info", "%s ouviu o sino, ficou tonto e perdeu a vez." % e["name"], FOE + j, FOE + j)
					continue
				_foe_act(F, j)
				if lost(tm) or _all_dead(F):
					break
		if _all_dead(F) and not lost(tm):
			return _win(F)
		for i2 in tm.size():
			var u4: Dictionary = tm[i2]
			if u4["hp"] > 0 and int(u4.get("poison", 0)) > 0:
				u4["poison"] = int(u4["poison"]) - 1
				var pd: = mini(int(u4.get("pdmg", 1)), int(u4["hp"]))
				u4["hp"] -= pd
				_ev(F, "ehit", "O veneno arde em %s: -%d" % [u4["name"], pd], -9, i2, pd)
				_down(F, i2)
			if int(u4.get("sticky", 0)) > 0:
				u4["sticky"] = int(u4["sticky"]) - 1
		if lost(tm):
			rn["over"] = true
			_ev(F, "lose", "A equipe caiu na sala. Que vexame heroico.", -9, -2)
			return F["out"]
		if rnd >= MAX_ROUNDS:
			for u5: Dictionary in tm:
				u5["hp"] = 0
			rn["over"] = true
			_ev(F, "lose", "Todo mundo dormiu de cansaço. Fim da expedição.", -9, -2)
			return F["out"]
	return F["out"]


# Depois de vencer uma luta: relíquia que cai, escolha de relíquia e bênçãos.
# Devolve {drop: id|"", relics: [ofertas], bless: [ofertas]}.
static func fight_rewards(rn: Dictionary, d: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var out: = {"drop": "", "relics": [], "bless": []}
	var t: = String(d.get("type", "luta"))
	var luck: = float(rn["mods"]["relic_luck"])
	if t == "elite" or (t == "luta" and luck > 0.0 and r.randf() < luck):
		var o: = relic_offer(rn, r, 1)
		if not o.is_empty():
			out["drop"] = o[0]
			gain_relic(rn, o[0])
	elif t == "chefe" and int(rn["act"]) == 0:
		out["relics"] = relic_offer(rn, r, 3)
	if not (t == "chefe" and int(rn["act"]) == ACTS - 1):
		out["bless"] = offer(r, int(rn["mods"]["offers"]))
	return out


# ================================================================ eventos, fogueira, tesouro

static func event_kind(d: Dictionary) -> String:
	return DADOS.EVENTS[absi(int(d.get("seed", 0))) % DADOS.EVENTS.size()]


static func event_options(rn: Dictionary, kind: String, r: RandomNumberGenerator) -> Array:
	var x: = room_x(rn)
	var p: = int(round(8 + x * 2.0))
	var tm: Array = rn["team"]
	var out: = []
	match kind:
		"mercador":
			var bl: = offer(r, 2)
			for k in 2:
				var b: Dictionary = DADOS.BLESS[bl[k]]
				out.append({"id": "compra", "bless": bl[k], "price": p + k * 2, "name": b["name"], "desc": b["desc"], "icon": "bless"})
			var rel: = relic_offer(rn, r, 1)
			if not rel.is_empty():
				out.append({"id": "reliquia", "relic": rel[0], "price": p * 2, "name": DADOS.RELICS[rel[0]]["name"],
					"desc": DADOS.RELICS[rel[0]]["desc"], "icon": "relic"})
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
			var ch: = clampf(0.35 + spd * 0.05 + (0.25 if String(rn["hero_id"]) == "raposa_ladina" else 0.0), 0.35, 0.9)
			out.append({"id": "pular", "price": 0, "name": "Pular por cima", "desc": "Cada um perde 12% da vida.", "icon": "embora"})
			out.append({"id": "desarmar", "price": 0, "chance": ch, "name": "Desarmar", "desc": "%d%% de chance: ganha ouro. Se falhar, todos perdem 25%%." % roundi(ch * 100), "icon": "armadilha"})
			out.append({"id": "ouro", "price": maxi(1, int(ceil(int(rn["gold"]) / 2.0))), "name": "Jogar ouro", "desc": "Metade do ouro trava a armadilha. Ninguém se machuca.", "icon": "ouro"})
	return out


static func camp_options(rn: Dictionary) -> Array:
	var k: = float(rn["mods"]["rest"])
	return [
		{"id": "descansar", "price": 0, "name": "Descansar", "desc": "Todo mundo cura %d%% da vida e quem caiu levanta." % roundi(k * 100.0), "icon": "cura"},
		{"id": "afiar", "price": 0, "name": "Afiar as garras", "desc": "+2 de ataque para a equipe até o fim.", "icon": "forca"},
		{"id": "cozinhar", "price": 0, "name": "Cozinhar sopa", "desc": "+10 de vida máxima para todos (e cura 10).", "icon": "sopa"},
	]


static func can_take(rn: Dictionary, opt: Dictionary) -> bool:
	return int(opt.get("price", 0)) <= int(rn["gold"]) and (opt["id"] != "ouro" or int(rn["gold"]) >= 1)


static func _hurt_all(tm: Array, k: float) -> void:
	for u: Dictionary in tm:
		if u["hp"] > 0:
			u["hp"] = maxi(1, u["hp"] - maxi(1, roundi(u["max"] * k)))


static func apply_option(rn: Dictionary, opt: Dictionary, r: RandomNumberGenerator) -> String:
	var tm: Array = rn["team"]
	var x: = room_x(rn)
	rn["gold"] = int(rn["gold"]) - int(opt.get("price", 0))
	var txt: = ""
	match String(opt["id"]):
		"compra":
			choose_bless(rn, opt["bless"])
			txt = "Comprou %s do mercador." % DADOS.BLESS[opt["bless"]]["name"]
		"reliquia":
			gain_relic(rn, opt["relic"])
			txt = "Comprou a relíquia %s!" % DADOS.RELICS[opt["relic"]]["name"]
		"petisco":
			for u: Dictionary in tm:
				if u["hp"] > 0:
					u["hp"] = mini(u["max"], u["hp"] + roundi(u["max"] * 0.3))
			txt = "Petisco do mercador: todo mundo comeu e melhorou."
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
			rn["buff"]["atk"] = int(rn["buff"]["atk"]) + 2
			rn["buff"]["taken"] = float(rn["buff"]["taken"]) * 0.9
			calc_mods(rn)
			txt = "A oferenda agradou: +2 de ataque e casca mais grossa."
		"pular":
			_hurt_all(tm, 0.12)
			txt = "Pularam a armadilha. Uns tropeções, nada grave."
		"desarmar":
			if r.randf() < float(opt.get("chance", 0.5)):
				var g: = int(round(6 + x * 1.5))
				rn["gold"] = int(rn["gold"]) + g
				txt = "Desarmada! E ainda tinha %d de ouro escondido." % g
			else:
				_hurt_all(tm, 0.25)
				txt = "PLAFT! A armadilha fechou no focinho de todo mundo."
		"ouro":
			txt = "O ouro travou a armadilha. Que desperdício brilhante."
		"descansar":
			var k: = float(rn["mods"]["rest"])
			for u: Dictionary in tm:
				if u["hp"] <= 0:
					u["hp"] = maxi(1, roundi(u["max"] * k * 0.5))
				else:
					u["hp"] = mini(u["max"], u["hp"] + roundi(u["max"] * k))
			txt = "A fogueira estala. Todo mundo cochila e melhora."
		"afiar":
			rn["buff"]["atk"] = int(rn["buff"]["atk"]) + 2
			calc_mods(rn)
			txt = "Garras afiadas: +2 de ataque."
		"cozinhar":
			for u: Dictionary in tm:
				u["max"] += 10
				if u["hp"] > 0:
					u["hp"] += 10
			txt = "Sopa de abóbora! +10 de vida máxima."
		"tesouro_ouro":
			var g2: = int(round(10 + x * 3.0))
			rn["gold"] = int(rn["gold"]) + g2
			txt = "O baú só tinha ouro: +%d." % g2
	return txt


# ================================================================ robô (autoplay e testes)

const BLESS_PRIO: = {"ovo": 40, "suina": 36, "casca": 33, "trufa": 30, "lama": 28, "pena": 27, "milho": 25,
	"la": 24, "alface": 22, "pimenta": 20, "sino": 18, "leite": 10, "abobora": 26, "chifre": 22, "ninho": 14}
const RELIC_PRIO: = ["monoculo", "picareta", "pena_conde", "capacete", "torrao", "asa", "carvao", "vela", "coroa_lata",
	"pena_dourada", "anel", "queijo", "gosma", "grimorio", "algodao", "cristal_canta", "sapo_pelucia", "harpa", "sininho",
	"bussola", "cantil", "mapa", "ovo_ouro", "lanterna"]


static func auto_choice(choices: Array, tm: Array, rn: Dictionary) -> int:
	var low: = team_frac(tm) < 0.55
	var best: = 0
	var best_v: = -1.0
	for i in choices.size():
		var id: String = choices[i]
		var v: float = BLESS_PRIO.get(id, 0)
		if low and id == "leite":
			v = 100.0
		if low and id == "la":
			v += 20.0
		if id == "abobora" and int(rn["revive"]) > 0:
			v = 5.0
		if v > best_v:
			best_v = v
			best = i
	return best


# Relíquia: prefere fechar sinergia (2º ou 3º do conjunto), depois a prioridade.
static func auto_relic(choices: Array, rn: Dictionary) -> int:
	var sc: = set_counts(rn["relics"])
	var best: = 0
	var best_v: = -999.0
	for i in choices.size():
		var id: String = choices[i]
		var v: = 30.0 - RELIC_PRIO.find(id)
		var s: = String(DADOS.RELICS[id]["set"])
		if int(sc.get(s, 0)) >= 1:
			v += 12.0
		if v > best_v:
			best_v = v
			best = i
	return best


static func auto_door(rn: Dictionary, row: Array) -> int:
	var frac: = team_frac(rn["team"])
	var best: = 0
	var best_v: = -1.0
	for i in row.size():
		var v: = 0.0
		match String(row[i]["type"]):
			"fogueira": v = 100.0 if frac < 0.55 else 30.0
			"tesouro": v = 70.0
			"evento": v = 45.0 if frac < 0.7 else 38.0
			"luta": v = 40.0
			"elite": v = 55.0 if frac > 0.75 else 8.0
			"chefe": v = 50.0
		if v > best_v:
			best_v = v
			best = i
	return best


static func auto_option(rn: Dictionary, opts: Array) -> int:
	var tm: Array = rn["team"]
	var frac: = team_frac(tm)
	var idx: = {}
	for i in opts.size():
		idx[opts[i]["id"]] = i
	var fallen: = false
	for u: Dictionary in tm:
		if u["hp"] <= 0:
			fallen = true
	if idx.has("descansar"):
		if frac < 0.75 or fallen:
			return idx["descansar"]
		return idx["afiar"] if frac > 0.9 else idx["cozinhar"]
	if idx.has("petisco"):
		if frac < 0.5 and can_take(rn, opts[idx["petisco"]]):
			return idx["petisco"]
		if idx.has("reliquia") and can_take(rn, opts[idx["reliquia"]]):
			return idx["reliquia"]
		var cand: = []
		for i in opts.size():
			if opts[i]["id"] == "compra" and can_take(rn, opts[i]):
				cand.append(opts[i]["bless"])
		if not cand.is_empty():
			var pick: String = cand[auto_choice(cand, tm, rn)]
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
	if float(opts[idx["desarmar"]]["chance"]) >= 0.6:
		return idx["desarmar"]
	if frac > 0.6:
		return idx["pular"]
	if int(rn["gold"]) >= 1:
		return idx["ouro"]
	return idx["pular"]


# Joga uma partida inteira sozinho (mesma lógica da tela).
static func bot_run(opts: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var rn: = new_run(opts)
	while not rn["over"]:
		var row: = cur_row(rn)
		var d: = enter(rn, auto_door(rn, row))
		match String(d["type"]):
			"luta", "elite", "chefe":
				fight(rn, room_foes(rn, d), r)
				if rn["over"]:
					break
				var rw: = fight_rewards(rn, d, r)
				if not (rw["relics"] as Array).is_empty():
					gain_relic(rn, rw["relics"][auto_relic(rw["relics"], rn)])
				if not (rw["bless"] as Array).is_empty():
					choose_bless(rn, rw["bless"][auto_choice(rw["bless"], rn["team"], rn)])
			"evento":
				var ops: = event_options(rn, event_kind(d), r)
				apply_option(rn, ops[auto_option(rn, ops)], r)
			"tesouro":
				var of: = relic_offer(rn, r, 3)
				if of.is_empty():
					apply_option(rn, {"id": "tesouro_ouro"}, r)
				else:
					gain_relic(rn, of[auto_relic(of, rn)])
			"fogueira":
				var co: = camp_options(rn)
				apply_option(rn, co[auto_option(rn, co)], r)
		advance(rn)
	return rn


# ================================================================ fim de partida

static func rewards_for(rn: Dictionary) -> Dictionary:
	var won: bool = rn["won"]
	var dg: = int(rn["dungeon"])
	var rw: = {"moedas": int(round(int(rn["gold"]) * 2.0 + (40 + 15 * dg if won else 0))),
		"ovos": int(ceil(int(rn["kills"]) * 0.35)), "leite": int(rn["rooms"]) / 4 + (3 if won else 0)}
	if won and String(rn["final"]) == "jacare":
		rw["chave"] = 1
	return rw


static func score_for(rn: Dictionary) -> int:
	return int(rn["rooms"]) * 60 + int(rn["kills"]) * 15 + (rn["bosses"] as Array).size() * 250 + int(rn["gold"]) \
		+ (800 + int(rn["pim"]) * 200 if rn["won"] else 0)


static func stars_for(rn: Dictionary) -> int:
	if not rn["won"]:
		return 0
	return 1 + (1 if int(rn["falls"]) == 0 else 0) + (1 if int(rn["pim"]) >= 2 else 0)


static func run_result(rn: Dictionary) -> Dictionary:
	var nb: = (rn["bosses"] as Array).size()
	return {"won": rn["won"], "stars": stars_for(rn), "rewards": rewards_for(rn), "score": score_for(rn),
		"tickets": (2 if rn["won"] else 0) + nb}


# Meta antigo do jogo (relíquias achadas, recorde por masmorra, partidas).
static func meta_after(meta: Dictionary, rn: Dictionary, start_relics: Array) -> Dictionary:
	var found: Array = (meta.get("relics", []) as Array).duplicate()
	for id: String in rn["found"]:
		if not id in found:
			found.append(id)
	var deep: Dictionary = (meta.get("deep", {}) as Dictionary).duplicate()
	var key: = str(rn["dungeon"])
	deep[key] = maxi(int(deep.get(key, 0)), int(rn["rooms"]))
	return {"relics": found, "deep": deep, "loadout": {"relics": start_relics.duplicate()},
		"runs": int(meta.get("runs", 0)) + 1}
