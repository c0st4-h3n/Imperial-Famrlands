extends RefCounted

# ============================================================================
# PARTIDA SORTEADA do Espantalho Sobrevivente (Fase 6, RUN_MODE)
# ============================================================================
# Uma partida = várias noites em sequência + chefe intermediário + chefe final.
# Tudo sai da semente (ctx.run.seed): mesma semente = mesmas noites, mapas,
# objetivos, modificadores e chefes (o Desafio do Dia depende disso).
#   plan(seed, pimenta, minutes) -> {nights: [noite...], mid, final, ...}
# Noite (o que Sim.start_night lê):
#   {name, map, goal: sobreviva|derrote|proteja|chefe, t, n, mod, d0, ramp,
#    boss: tipo do chefe, boss_scale, warm, mid: bool, final: bool, idx}
# A dificuldade (d0/ramp) sobe a cada noite; a Pimenta empurra tudo para cima
# (o Sim ainda multiplica vida/dano/quantidade das pragas pela Pimenta).
# ============================================================================

const MAP_NAMES: = ["Horta", "Milharal", "Cemitério de Abóboras"]
const BOSS_KINDS: = [4, 7, 8, 15, 16, 17]
const BOSS_IDS: = {4: "corvo_rei", 7: "toupeira_gigante", 8: "abobora_assombrada",
	15: "rei_gafanhoto", 16: "javali_ferro", 17: "espantalho_sombrio"}
const BOSS_NAME: = {4: "Corvo-Rei", 7: "Toupeira Gigante", 8: "Abóbora Assombrada",
	15: "Rei Gafanhoto", 16: "Javali de Ferro", 17: "Espantalho Sombrio"}
const BOSS_FEM: = [7, 8]
# mapa de casa de cada chefe (a noite dele acontece lá)
const BOSS_HOME: = {4: 0, 7: 1, 8: 2, 15: 0, 16: 1, 17: 2}
# o chefe intermediário sai dos três "clássicos" (mais fracos)
const MID_KINDS: = [4, 7, 8]
const MID_SCALE: = 0.34
const MID_WARM: = 18.0
const FINAL_WARM: = 26.0
# tempo reservado para as duas lutas de chefe (aquecimento + luta)
const BOSS_BUDGET: = 170.0

const MODS: = ["lanterna", "enxame", "farta"]
const MOD_TEXT: = {"": "", "lanterna": "Noite escura: só dá para ver em volta da lanterna.",
	"enxame": "Enxame: o dobro de pragas, mas mais fraquinhas.",
	"farta": "Colheita farta: as pragas soltam muito mais grãos."}
const MOD_SHORT: = {"": "", "lanterna": "Noite escura", "enxame": "Enxame", "farta": "Colheita farta"}

const NAMES: = [
	["Horta em Alerta", "Canteiro Cercado", "Couve Corajosa", "Lua na Horta", "Cenouras Nervosas", "Tomate Valente"],
	["Entre os Pés de Milho", "Paiol Barulhento", "Pipoca Assustada", "Labirinto de Milho", "Espiga Teimosa", "Moinho Rangendo"],
	["Lua Cheia", "Cripta Curiosa", "Abóboras do Vovô", "Velório da Plantação", "Lápide Torta", "Neblina Gelada"],
]


static func boss_name(k: int, article: = false) -> String:
	var n: String = BOSS_NAME.get(k, "chefe")
	if article:
		return ("a " if k in BOSS_FEM else "o ") + n
	return n


static func clock_txt(s: float) -> String:
	var n: = int(ceilf(maxf(0.0, s)))
	return "%d:%02d" % [n / 60, n % 60]


# Quantas pragas aparecem em t segundos (mesma conta do Sim, sem Pimenta).
static func expected_spawns(t: float, d0: float, ramp: float, enx: bool) -> float:
	var n: = 0.9 * t + 0.028 * (d0 * t + ramp * t * t * 0.5)
	return n * (1.6 if enx else 1.0)


static func plan(seed: int, pimenta: = 0, minutes: = 5, preview: = false) -> Dictionary:
	var r: = RandomNumberGenerator.new()
	r.seed = seed * 7 + 1013
	var pim: = clampi(pimenta, 0, 5)
	var mins: = clampi(minutes, 5, 10)
	var total: = float(mins) * 60.0
	var n: = 2 + (1 if mins >= 7 else 0) + (1 if mins >= 9 else 0)
	if preview:
		n = 1
	var t_night: = clampf((total - BOSS_BUDGET) / float(n), 50.0, 120.0)
	if preview:
		t_night = 35.0
	var final_k: int = BOSS_KINDS[r.randi() % BOSS_KINDS.size()]
	var mids: Array = []
	for k: int in MID_KINDS:
		if k != final_k:
			mids.append(k)
	var mid_k: int = mids[r.randi() % mids.size()]
	# sequência: noites comuns, chefe intermediário no meio, chefe final no fim
	var seq: Array = []
	var mid_at: = int(ceil(n / 2.0))
	for i in n:
		if i == mid_at and not preview:
			seq.append("mid")
		seq.append("night")
	seq.append("final")
	var segs: = seq.size()
	var map: = r.randi() % 3
	var nights: Array = []
	var used_names: = {}
	var num: = 0
	for s in segs:
		var kind: String = seq[s]
		var u: = float(s) / float(maxi(1, segs - 1))
		var d0: = (8.0 + 150.0 * u) * (1.0 + 0.08 * pim) + 6.0 * pim
		var ramp: = 1.0 + 0.15 * s + 0.05 * pim
		var nt: = {"idx": s, "d0": d0, "ramp": ramp, "mod": "", "n": 0, "mid": false, "final": false,
			"boss": final_k, "boss_scale": 1.0, "warm": FINAL_WARM}
		match kind:
			"mid":
				nt["map"] = int(BOSS_HOME[mid_k])
				nt["goal"] = "chefe"
				nt["boss"] = mid_k
				nt["boss_scale"] = MID_SCALE
				nt["warm"] = MID_WARM
				nt["mid"] = true
				nt["t"] = MID_WARM
				nt["name"] = "Visita d%s" % boss_name(mid_k, true)
			"final":
				nt["map"] = int(BOSS_HOME[final_k])
				nt["goal"] = "chefe"
				nt["final"] = true
				nt["t"] = FINAL_WARM
				nt["name"] = boss_name(final_k)
			_:
				if s > 0 and r.randf() < 0.6:
					map = (map + 1 + r.randi() % 2) % 3
				nt["map"] = map
				num += 1
				nt["num"] = num
				var goal: = "sobreviva"
				if s > 0:
					var x: = r.randf()
					goal = "sobreviva" if x < 0.4 else ("derrote" if x < 0.7 else "proteja")
				if s > 0 and r.randf() < 0.45:
					nt["mod"] = MODS[r.randi() % MODS.size()]
				nt["goal"] = goal
				nt["t"] = t_night
				if goal == "derrote":
					# mata n pragas em até 1,3x o tempo da noite
					nt["t"] = round(t_night * 1.3)
					var exp: = expected_spawns(t_night, d0, ramp, nt["mod"] == "enxame")
					nt["n"] = maxi(20, int(exp * 0.5 / 5.0) * 5)
				var pool: Array = NAMES[map]
				var nm: String = pool[r.randi() % pool.size()]
				var tries: = 0
				while used_names.has(nm) and tries < 8:
					nm = pool[r.randi() % pool.size()]
					tries += 1
				used_names[nm] = true
				nt["name"] = nm
		nights.append(nt)
	var est: = 0.0
	for nt: Dictionary in nights:
		est += float(nt["t"]) + (45.0 if nt["goal"] == "chefe" else 0.0)
	return {"seed": seed, "pimenta": pim, "minutes": mins, "nights": nights, "mid": mid_k, "final": final_k,
		"est": est, "preview": preview}


static func goal_text(nt: Dictionary) -> String:
	match String(nt.get("goal", "sobreviva")):
		"derrote":
			return "Derrote %d pragas em %s." % [int(nt["n"]), clock_txt(float(nt["t"]))]
		"proteja":
			return "Proteja a plantação do meio por %s." % clock_txt(float(nt["t"]))
		"chefe":
			return "Aguente o aquecimento e derrote %s!" % boss_name(int(nt.get("boss", 4)), true)
	return "Sobreviva por %s." % clock_txt(float(nt.get("t", 60.0)))


# Rótulo curto de cada noite para a trilha da partida no HUD e na abertura.
static func night_label(nt: Dictionary) -> String:
	if bool(nt.get("final", false)):
		return "Chefe final"
	if bool(nt.get("mid", false)):
		return "Chefe"
	return "Noite %d" % int(nt.get("num", int(nt.get("idx", 0)) + 1))
