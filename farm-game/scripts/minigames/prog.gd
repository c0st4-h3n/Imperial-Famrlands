extends RefCounted

# ============================================================================
# PROGRESSÃO COMUM DOS MINIGAMES (Fase 6)
# ============================================================================
# Regras puras (sem nó, sem estado global): nível do jogador por jogo (1–30),
# Trilha de recompensas, heróis (nível 1–10, cartas + fichas), baús,
# equipamentos (nível 1–5, até 3 espaços) e travas. Quem guarda os números é
# state.gd em st.mg_progress[id].meta (veja ensure()); quem desenha é shell.gd
# e hero_art.gd. O contrato que cada jogo declara está no topo de base.gd.
#
# Chaves em meta (todas criadas por ensure()):
#   xp: int              XP total do jogador neste jogo
#   plv: int             nível do jogador (1..30), sempre = level_of(xp)
#   trail_claimed: []    níveis da Trilha já recebidos
#   heroes: {hid: {lv, cards}}   lv 0 = ainda trancado (cartas guardadas)
#   hero_sel: String     herói escolhido no menu
#   gear: {gid: lv}      equipamentos comprados (1..5)
#   gear_eq: [gid]       equipados (até slots(plv))
#   bosses: {boss_id: n} chefes vencidos
#   chests: [{tier, src}]  baús por abrir (os da Trilha; o do fim de partida
#                          abre na hora, no cartão de fim)
#   visuals: [vid]       visuais ganhos na Trilha (pedestal do herói)
#   migrated6: true      migração da Fase 5 já feita
# ============================================================================

const MGR = preload("res://scripts/minigames/registry.gd")

const MAX_PLV: = 30
const HERO_MAX: = 10
const GEAR_MAX: = 5
const MAX_SLOTS: = 3
# nível do jogador que abre cada espaço de equipamento
const SLOT_AT: = [1, 6, 12]
# custo para subir o herói do nível i+1 para i+2 (índice 0 = 1 -> 2)
const UP_CARDS: = [2, 4, 8, 12, 20, 30, 50, 80, 120]
const UP_FICHAS: = [2, 4, 8, 12, 18, 26, 36, 50, 70]
# níveis em que o visual do herói muda / ganha poder
const LOOK_AT: = [3, 5, 7, 10]
const POWER_AT: = [5, 10]

const RARITIES: = ["comum", "raro", "epico"]
const RARITY_NAME: = {"comum": "Comum", "raro": "Raro", "epico": "Épico"}
const RARITY_COLOR: = {"comum": Color(0.45, 0.72, 0.3), "raro": Color(0.25, 0.55, 0.95), "epico": Color(0.68, 0.32, 0.9)}
# peso da raridade nas cartas dos baús (herói raro ganha menos cartas)
const RARITY_CARDS: = {"comum": 1.0, "raro": 0.55, "epico": 0.3}

const CHEST_NAME: = {"comum": "Baú Comum", "raro": "Baú Raro", "epico": "Baú Épico"}
const CHEST_COLOR: = {"comum": Color(0.72, 0.5, 0.28), "raro": Color(0.3, 0.58, 0.95), "epico": Color(0.66, 0.3, 0.88)}
# cartas no total, pilhas (heróis diferentes) e fichas [min, max]
const CHEST: = {
	"comum": {"cards": 5, "stacks": 1, "fichas": [2, 4]},
	"raro": {"cards": 12, "stacks": 2, "fichas": [5, 9]},
	"epico": {"cards": 28, "stacks": 3, "fichas": [12, 20]},
}

# Herói-padrão para os jogos que ainda não declararam ROSTER (onda 0): os baús
# dão cartas dele e ele sobe de nível normalmente; o jogo só ignora os números.
const DEFAULT_HERO: = {"id": "mascote", "name": "Mascote da Barraca", "rarity": "comum", "lock": {},
	"base": {"forca": 10, "sorte": 5}, "growth": {"forca": 2, "sorte": 1},
	"powers": {5: {"id": "faro", "name": "Faro de Baú", "desc": "Mais chance de baú melhor."},
		10: {"id": "estrela", "name": "Estrela da Feira", "desc": "Brilha no balcão e assusta o azar."}},
	"desc": "O mascote da barraca torce por você em toda partida.", "generic": true}

const STAT_NAME: = {"hp": "Vida", "speed": "Velocidade", "magnet": "Ímã", "armor": "Couro", "dodge": "Desvio",
	"forca": "Força", "sorte": "Sorte", "dano": "Dano", "tempo": "Tempo", "pontos": "Pontos"}
const STAT_PCT: = ["armor", "dodge"]

# Equipamentos que todo jogo ganha (a moldura aplica o efeito no fim da partida).
const GEAR_TREVO: = "gear_trevo"
const GEAR_LUPA: = "gear_lupa"
const GENERIC_GEAR: = [
	{"id": GEAR_TREVO, "name": "Trevo de 4 Folhas", "rarity": "comum", "lock": {"lvl": 2}, "max_level": 5,
		"prices": [6, 12, 22, 36, 55], "xp_pct": [5, 10, 15, 22, 30],
		"effects": ["+5% de XP", "+10% de XP", "+15% de XP", "+22% de XP", "+30% de XP"],
		"desc": "Cada partida rende mais XP para o seu nível neste jogo."},
	{"id": GEAR_LUPA, "name": "Lupa de Baú", "rarity": "raro", "lock": {"lvl": 4}, "max_level": 5,
		"prices": [10, 18, 30, 48, 70], "chest_pct": [8, 14, 20, 27, 35],
		"effects": ["8% de baú melhor", "14% de baú melhor", "20% de baú melhor", "27% de baú melhor", "35% de baú melhor"],
		"desc": "Chance de o baú do fim de partida subir uma raridade."},
]

const VISUAL_NAME: = {"pedestal_prata": "Pedestal de Prata", "pedestal_ouro": "Pedestal de Ouro"}


# ---------------------------------------------------------------- nível do jogador

# XP para ir do nível plv ao plv+1 (0 no nível máximo).
static func xp_need(plv: int) -> int:
	if plv >= MAX_PLV:
		return 0
	return int(round(55.0 + 5.2 * pow(float(maxi(plv, 1) - 1), 1.72)))


# XP total para chegar ao nível plv.
static func xp_total(plv: int) -> int:
	var t: = 0
	for l in range(1, clampi(plv, 1, MAX_PLV)):
		t += xp_need(l)
	return t


static func level_of(xp: int) -> int:
	var l: = 1
	var acc: = 0
	while l < MAX_PLV and acc + xp_need(l) <= xp:
		acc += xp_need(l)
		l += 1
	return l


# [xp dentro do nível, xp do nível] para a barra.
static func level_bar(xp: int) -> Array:
	var l: = level_of(xp)
	if l >= MAX_PLV:
		return [1, 1]
	return [xp - xp_total(l), xp_need(l)]


# XP de uma partida (se o jogo não mandar extra.xp): tempo, vitória, Pimenta, chefes.
static func match_xp(secs: float, win: bool, pim: int, bosses: int, daily: = false) -> int:
	var mins: = clampf(secs / 60.0, 0.0, 10.0)
	var x: = (20.0 + 8.0 * mins) * (1.25 if win else 1.0) * (1.0 + 0.1 * clampi(pim, 0, 5))
	return int(round(x)) + 12 * maxi(0, bosses) + (20 if daily and win else 0)


static func slots(plv: int) -> int:
	var n: = 0
	for at: int in SLOT_AT:
		if plv >= at:
			n += 1
	return n


# ---------------------------------------------------------------- declarações do jogo

static var _cm_cache: = {}


static func _consts(id: String) -> Dictionary:
	if not MGR.LIST.has(id):
		return {}
	if not _cm_cache.has(id):
		_cm_cache[id] = MGR.script_of(id).get_script_constant_map()
	return _cm_cache[id]


# Para testes e para o robô de balanço: troca o ROSTER/GEAR de um jogo sem
# mexer no script dele ({game_id: [..]}).
static var override_roster: = {}
static var override_gear: = {}


static func has_roster(id: String) -> bool:
	if override_roster.has(id):
		return true
	var r: Variant = _consts(id).get("ROSTER", [])
	return r is Array and not (r as Array).is_empty()


static func roster(id: String) -> Array:
	if override_roster.has(id):
		return override_roster[id]
	var r: Variant = _consts(id).get("ROSTER", [])
	if r is Array and not (r as Array).is_empty():
		return r
	return [DEFAULT_HERO]


static func hero_def(id: String, hid: String) -> Dictionary:
	for h: Dictionary in roster(id):
		if String(h["id"]) == hid:
			return h
	return {}


static func first_hero(id: String) -> String:
	return String(roster(id)[0]["id"])


# Equipamentos do jogo + os genéricos (sem repetir id).
static func gear_list(id: String) -> Array:
	var own: Variant = override_gear[id] if override_gear.has(id) else _consts(id).get("GEAR", [])
	var out: Array = (own as Array).duplicate() if own is Array else []
	var seen: = {}
	for g: Dictionary in out:
		seen[String(g["id"])] = true
	for g: Dictionary in GENERIC_GEAR:
		if not seen.has(String(g["id"])):
			out.append(g)
	return out


static func gear_def(id: String, gid: String) -> Dictionary:
	for g: Dictionary in gear_list(id):
		if String(g["id"]) == gid:
			return g
	return {}


static func gear_max(g: Dictionary) -> int:
	return clampi(int(g.get("max_level", (g.get("prices", []) as Array).size())), 1, GEAR_MAX)


# Item da loja (kind "gear", aba Equipamentos) a partir do equipamento.
static func gear_shop_item(g: Dictionary) -> Dictionary:
	var it: = g.duplicate(true)
	it["kind"] = "gear"
	it["tab"] = "equip"
	it["prices"] = (g.get("prices", []) as Array).slice(0, gear_max(g))
	it["price"] = int(it["prices"][0]) if not (it["prices"] as Array).is_empty() else 0
	return it


static func trail_decl(id: String) -> Dictionary:
	var t: Variant = _consts(id).get("TRAIL", {})
	return t if t is Dictionary else {}


static func boss_name(id: String, boss: String) -> String:
	var bn: Variant = _consts(id).get("BOSS_NAMES", {})
	if bn is Dictionary and (bn as Dictionary).has(boss):
		return String(bn[boss])
	return boss.replace("_", " ").capitalize()


# ---------------------------------------------------------------- heróis

static func hero_stats(h: Dictionary, lv: int) -> Dictionary:
	var out: = {}
	var base: Dictionary = h.get("base", {})
	var gr: Dictionary = h.get("growth", {})
	for k: Variant in base:
		out[k] = float(base[k]) + float(gr.get(k, 0.0)) * float(maxi(lv, 1) - 1)
	for k: Variant in gr:
		if not out.has(k):
			out[k] = float(gr[k]) * float(maxi(lv, 1) - 1)
	return out


# Poderes liberados até o nível lv: [{id, name, desc, at}].
static func hero_powers(h: Dictionary, lv: int) -> Array:
	var out: Array = []
	var pw: Dictionary = h.get("powers", {})
	for at: int in POWER_AT:
		var p: Variant = pw.get(at, pw.get(str(at), null))
		if p is Dictionary:
			var d: Dictionary = (p as Dictionary).duplicate()
			d["at"] = at
			d["on"] = lv >= at
			out.append(d)
	return out


# Custo para subir do nível lv para lv+1: {cards, fichas}; {} se já está no máximo.
static func up_cost(lv: int) -> Dictionary:
	if lv < 1 or lv >= HERO_MAX:
		return {}
	return {"cards": UP_CARDS[lv - 1], "fichas": UP_FICHAS[lv - 1]}


# Estágio visual (0..4) do nível: muda em 3, 5, 7 e 10.
static func look_stage(lv: int) -> int:
	var s: = 0
	for at: int in LOOK_AT:
		if lv >= at:
			s += 1
	return s


static func fmt_stat(k: String, v: float) -> String:
	if k in STAT_PCT:
		return "%d%%" % int(round(v * 100.0))
	if absf(v - round(v)) < 0.05:
		return str(int(round(v)))
	return ("%.1f" % v).replace(".", ",")


# ---------------------------------------------------------------- travas

# ctx = {plv, bosses: {id: n}, pim_max, col}
static func lock_ok(lock: Dictionary, ctx: Dictionary) -> bool:
	return lock_missing(lock, ctx).is_empty()


# O que falta, em frases curtas ("Nível 5 do jogador", ...). Vazio = livre.
static func lock_missing(lock: Dictionary, ctx: Dictionary, id: = "") -> Array:
	var out: Array = []
	if lock.has("lvl") and int(ctx.get("plv", 1)) < int(lock["lvl"]):
		out.append("Nível %d do jogador" % int(lock["lvl"]))
	if lock.has("boss"):
		var b: = String(lock["boss"])
		var bs: Dictionary = ctx.get("bosses", {})
		if int(bs.get(b, 0)) <= 0:
			out.append("Vença o chefe %s" % boss_name(id, b))
	if lock.has("pimenta") and int(ctx.get("pim_max", 0)) < int(lock["pimenta"]):
		out.append("Alcance a Pimenta %d" % int(lock["pimenta"]))
	if lock.has("col") and int(ctx.get("col", 0)) < int(lock["col"]):
		out.append("Junte %d peças da coleção" % int(lock["col"]))
	return out


# ---------------------------------------------------------------- trilha

# 30 entradas (índice 0 = nível 1, sem prêmio). Recompensa:
#   {kind: "fichas", n} | {kind: "bau", tier} | {kind: "cartas", hero, n}
#   {kind: "equip", gear}  (ganha o equipamento no nível 1)
#   {kind: "visual", id, name}
static func trail(id: String) -> Array:
	var out: Array = []
	out.resize(MAX_PLV)
	out[0] = {"kind": "inicio"}
	for l in range(2, MAX_PLV + 1):
		var r: Dictionary
		if l % 5 == 0:
			r = {"kind": "bau", "tier": "epico" if l % 10 == 0 else "raro"}
		elif l % 5 == 3:
			r = {"kind": "bau", "tier": "comum"}
		else:
			r = {"kind": "fichas", "n": 4 + l / 2 * 2}
		out[l - 1] = r
	out[14] = {"kind": "visual", "id": "pedestal_prata", "name": VISUAL_NAME["pedestal_prata"]}
	out[29] = {"kind": "visual", "id": "pedestal_ouro", "name": VISUAL_NAME["pedestal_ouro"]}
	# heróis e equipamentos com trava de nível aparecem no nível deles
	for h: Dictionary in roster(id):
		var hl: = int(h.get("lock", {}).get("lvl", 0))
		if hl >= 2 and hl <= MAX_PLV:
			out[hl - 1] = {"kind": "cartas", "hero": String(h["id"]), "n": 6}
	for g: Dictionary in gear_list(id):
		var gl: = int(g.get("lock", {}).get("lvl", 0))
		if gl >= 2 and gl <= MAX_PLV and String(out[gl - 1].get("kind", "")) != "cartas":
			out[gl - 1] = {"kind": "equip", "gear": String(g["id"])}
	var decl: = trail_decl(id)
	for k: Variant in decl:
		var l: = int(k)
		if l >= 2 and l <= MAX_PLV and decl[k] is Dictionary:
			out[l - 1] = decl[k]
	return out


static func reward_text(id: String, r: Dictionary, plural: = "Fichas") -> String:
	match String(r.get("kind", "")):
		"fichas":
			return "+%d %s" % [int(r.get("n", 0)), plural.to_lower()]
		"bau":
			return CHEST_NAME.get(String(r.get("tier", "comum")), "Baú")
		"cartas":
			var h: = hero_def(id, String(r.get("hero", "")))
			return "%d cartas: %s" % [int(r.get("n", 0)), String(h.get("name", r.get("hero", "")))]
		"equip":
			return String(gear_def(id, String(r.get("gear", ""))).get("name", "Equipamento"))
		"visual":
			return String(r.get("name", "Visual"))
		"inicio":
			return "Começo"
	return "?"


# ---------------------------------------------------------------- baús

# Raridade do baú do fim de partida: vitória, chefes, Pimenta e desafio somam.
static func chest_tier(win: bool, bosses: int, pim: int, daily: = false) -> String:
	var pts: = (2 if win else 0) + mini(bosses, 3) + clampi(pim, 0, 5) + (1 if daily and win else 0)
	if pts >= 6:
		return "epico"
	if pts >= 3:
		return "raro"
	return "comum"


static func tier_up(tier: String) -> String:
	return "raro" if tier == "comum" else "epico"


# Sorteia o conteúdo do baú. meta já passou por ensure(). lock_ctx para saber
# quais heróis trancados são "os próximos". Devolve {tier, cards: {hid: n}, fichas}.
static func roll_chest(id: String, meta: Dictionary, tier: String, seed: int, lock_ctx: = {}) -> Dictionary:
	var spec: Dictionary = CHEST.get(tier, CHEST["comum"])
	var r: = RandomNumberGenerator.new()
	r.seed = seed
	var fr: Array = spec["fichas"]
	var out: = {"tier": tier, "cards": {}, "fichas": r.randi_range(int(fr[0]), int(fr[1]))}
	# candidatos: heróis liberados que ainda sobem + o próximo trancado
	var cand: Array = []
	var weights: Array = []
	var next_locked: = ""
	var best_gap: = 999
	var heroes: Dictionary = meta.get("heroes", {})
	for h: Dictionary in roster(id):
		var hid: = String(h["id"])
		var e: Dictionary = heroes.get(hid, {})
		var lv: = int(e.get("lv", 0))
		if lv >= 1:
			if lv < HERO_MAX:
				cand.append(h)
				weights.append(RARITY_CARDS.get(String(h.get("rarity", "comum")), 1.0))
		else:
			# distância até liberar: níveis que faltam + 4 por outra condição
			var lk: Dictionary = h.get("lock", {})
			var gap: = maxi(0, int(lk.get("lvl", 0)) - int(lock_ctx.get("plv", 1)))
			for m: String in lock_missing(lk, lock_ctx):
				if not m.begins_with("Nível"):
					gap += 4
			if gap < best_gap:
				best_gap = gap
				next_locked = hid
	if next_locked != "":
		var nh: = hero_def(id, next_locked)
		cand.append(nh)
		weights.append(0.6 * float(RARITY_CARDS.get(String(nh.get("rarity", "comum")), 1.0)))
	var total: = int(spec["cards"])
	if cand.is_empty():
		out["fichas"] = int(out["fichas"]) + total / 2
		return out
	var stacks: = mini(int(spec["stacks"]), cand.size())
	var picked: Array = []
	for s in stacks:
		var sum: = 0.0
		for i in cand.size():
			if not i in picked:
				sum += float(weights[i])
		var x: = r.randf() * sum
		for i in cand.size():
			if i in picked:
				continue
			x -= float(weights[i])
			if x <= 0.0:
				picked.append(i)
				break
		if picked.size() <= s:
			for i in cand.size():
				if not i in picked:
					picked.append(i)
					break
	# divide as cartas entre as pilhas; herói raro/épico recebe menos
	var left: = total
	for s in picked.size():
		var i: int = picked[s]
		var share: = left if s == picked.size() - 1 else int(round(left * r.randf_range(0.4, 0.65)))
		left -= share
		var h: Dictionary = cand[i]
		var k: float = RARITY_CARDS.get(String(h.get("rarity", "comum")), 1.0)
		var n: = maxi(1, int(round(share * k)))
		out["cards"][String(h["id"])] = n
	return out


# ---------------------------------------------------------------- meta (save)

# Cria as chaves da Fase 6 e migra os heróis antigos (itens slot "heroi").
# p = st.mg_progress[id] inteiro (precisa de unlocked/equip para migrar).
static func ensure(id: String, p: Dictionary) -> Dictionary:
	var meta: Dictionary = p["meta"]
	if not meta.get("xp") is int and not meta.get("xp") is float:
		meta["xp"] = 0
	meta["xp"] = maxi(0, int(meta["xp"]))
	meta["plv"] = level_of(int(meta["xp"]))
	for k: String in ["trail_claimed", "gear_eq", "chests", "visuals"]:
		if not meta.get(k) is Array:
			meta[k] = []
	for k: String in ["heroes", "gear", "bosses"]:
		if not meta.get(k) is Dictionary:
			meta[k] = {}
	var heroes: Dictionary = meta["heroes"]
	var first: = first_hero(id)
	if not heroes.has(first) or int(heroes[first].get("lv", 0)) < 1:
		var c: = int(heroes.get(first, {}).get("cards", 0))
		heroes[first] = {"lv": 1, "cards": c}
	for hid: Variant in heroes.keys():
		var e: Variant = heroes[hid]
		if not e is Dictionary:
			heroes[hid] = {"lv": 0, "cards": 0}
			continue
		e["lv"] = clampi(int(e.get("lv", 0)), 0, HERO_MAX)
		e["cards"] = maxi(0, int(e.get("cards", 0)))
	if not bool(meta.get("migrated6", false)):
		# heróis comprados na loja antiga (slot "heroi") viram heróis nível 1
		var shop: Array = MGR.shop(id) if MGR.LIST.has(id) else []
		for it: Dictionary in shop:
			if String(it.get("slot", "")) == "heroi" and String(it["id"]) in p.get("unlocked", []):
				var hid: = String(it["id"])
				var e: Dictionary = heroes.get(hid, {"lv": 0, "cards": 0})
				e["lv"] = maxi(1, int(e.get("lv", 0)))
				heroes[hid] = e
		var eqh: = String(p.get("equip", {}).get("heroi", ""))
		if eqh != "" and int(heroes.get(eqh, {}).get("lv", 0)) >= 1:
			meta["hero_sel"] = eqh
		meta["migrated6"] = true
	var sel: = String(meta.get("hero_sel", ""))
	if int(heroes.get(sel, {}).get("lv", 0)) < 1:
		meta["hero_sel"] = first
	var gear: Dictionary = meta["gear"]
	for gid: Variant in gear.keys():
		gear[gid] = clampi(int(gear[gid]), 0, GEAR_MAX)
		if int(gear[gid]) <= 0:
			gear.erase(gid)
	# listas são limpas NO LUGAR: quem pegou a referência continua valendo
	var eq: Array = []
	for gid: Variant in meta["gear_eq"]:
		if gear.has(str(gid)) and not str(gid) in eq and eq.size() < slots(int(meta["plv"])):
			eq.append(str(gid))
	(meta["gear_eq"] as Array).assign(eq)
	var tc: Array = []
	for l: Variant in meta["trail_claimed"]:
		if int(l) >= 2 and int(l) <= MAX_PLV and not int(l) in tc:
			tc.append(int(l))
	(meta["trail_claimed"] as Array).assign(tc)
	var ch: Array = []
	for c: Variant in meta["chests"]:
		if c is Dictionary and String(c.get("tier", "")) in RARITIES:
			ch.append({"tier": String(c["tier"]), "src": String(c.get("src", ""))})
	(meta["chests"] as Array).assign(ch)
	return meta


# ---------------------------------------------------------------- simulação (n8)

# Robô de balanço: joga n partidas com um jogador que melhora com o tempo,
# abre os baús, pega a Trilha e sobe o herói escolhido sempre que dá.
# st = um State novo (descartável). Devolve a tabela de marcos.
static func simulate(st: RefCounted, id: String, n: int, seed: = 1) -> Dictionary:
	var r: = RandomNumberGenerator.new()
	r.seed = seed
	var reach: = {}
	var hero_reach: = {}
	var p: Dictionary = st.mg_prog(id)
	for k in range(1, n + 1):
		st.now += 600.0
		var mins: = minf(8.0, 4.0 + k * 0.04)
		var pim: = mini(st.mg_pimenta_max(id), k / 25)
		st.mg_set_pimenta(id, pim)
		var win: = r.randf() < minf(0.8, 0.45 + k * 0.01)
		var bosses: = (1 + (1 if pim >= 3 else 0)) if win else (1 if r.randf() < 0.3 else 0)
		var run: Dictionary = st.mg_run_new(id, false)
		var res: = {"win": win, "rewards": {}, "score": 100 * k, "level": 1, "stars": 1 if win else 0,
			"time": mins * 60.0, "bosses": bosses}
		# o jogo dá umas fichas a mais (como os jogos de hoje fazem)
		res["tickets"] = r.randi_range(1, 4) if win else 0
		st.mg_run_finish(id, res, false, run)
		# Trilha e baús guardados
		for l: int in st.mg_trail_pending(id):
			st.mg_trail_claim(id, l)
		while not (p["meta"]["chests"] as Array).is_empty():
			st.mg_chest_open(id)
		# sobe heróis: primeiro o escolhido, depois os outros que derem
		var order: Array = [st.mg_hero_sel(id)]
		for h: Dictionary in roster(id):
			if not String(h["id"]) in order:
				order.append(String(h["id"]))
		var again: = true
		while again:
			again = false
			for hid: String in order:
				if st.mg_hero_up(id, hid) == "":
					again = true
		var plv: = int(p["meta"]["plv"])
		for L: int in [2, 5, 10, 15, 20, 25, 30]:
			if plv >= L and not reach.has(L):
				reach[L] = k
		for h: Dictionary in roster(id):
			var hid: = String(h["id"])
			var lv: = int(p["meta"]["heroes"].get(hid, {}).get("lv", 0))
			for L: int in [1, 5, 10]:
				var key: = "%s@%d" % [hid, L]
				if lv >= L and not hero_reach.has(key):
					hero_reach[key] = k
	return {"plv": reach, "heroes": hero_reach, "tickets": st.mg_tickets(id), "final_plv": int(p["meta"]["plv"])}
