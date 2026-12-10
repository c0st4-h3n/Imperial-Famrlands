extends RefCounted








const MAP_NAMES: = ["Horta", "Milharal", "Cemitério de Abóboras"]
const BOSS_OF_MAP: = [4, 7, 8]
const BOSS_WARM: = 40.0
const DAILY: = 37

const NOITES: = [

	["Primeira Noite", "sobreviva", 60, 0, "", 0, ""], 
	["Corvos Famintos", "derrote", 90, 35, "", 8, ""], 
	["Canteiro de Alface", "proteja", 70, 0, "", 12, ""], 
	["Noite Sem Lua", "sobreviva", 75, 0, "lanterna", 18, ""], 
	["Só Garfos", "sobreviva", 70, 0, "garfos", 20, ""], 
	["Lagartas em Fila", "derrote", 100, 60, "", 30, ""], 
	["Nuvem de Gafanhotos", "sobreviva", 80, 0, "enxame", 35, ""], 
	["Salve as Cenouras", "proteja", 90, 0, "", 42, ""], 
	["Breu na Horta", "derrote", 110, 70, "lanterna", 50, ""], 
	["Visita do Corvo-Rei", "sobreviva", 100, 0, "", 55, "mini"], 
	["Forcado e Coragem", "proteja", 90, 0, "garfos", 62, ""], 
	["O Corvo-Rei", "chefe", 0, 0, "", 55, ""], 

	["Entre os Pés de Milho", "sobreviva", 75, 0, "", 95, ""], 
	["Ratos no Paiol", "derrote", 100, 60, "", 100, ""], 
	["Espigas em Perigo", "proteja", 80, 0, "", 105, ""], 
	["Milharal no Escuro", "sobreviva", 85, 0, "lanterna", 113, ""], 
	["Estouro de Ratos", "sobreviva", 85, 0, "enxame", 117, ""], 
	["Garfada no Milharal", "derrote", 110, 70, "garfos", 123, ""], 
	["Guardião do Paiol", "proteja", 95, 0, "", 130, ""], 
	["Labirinto Escuro", "derrote", 120, 80, "lanterna", 137, ""], 
	["A Terra Treme", "sobreviva", 105, 0, "", 143, "mini"], 
	["Praga Sem Fim", "sobreviva", 110, 0, "enxame", 150, ""], 
	["Garfo no Paiol", "proteja", 100, 0, "garfos", 155, ""], 
	["Toupeira Gigante", "chefe", 0, 0, "", 150, ""], 

	["Lua Cheia", "sobreviva", 80, 0, "", 140, ""], 
	["Fantasmas Curiosos", "derrote", 110, 70, "", 145, ""], 
	["Abóboras do Vovô", "proteja", 85, 0, "", 152, ""], 
	["Cripta Escura", "sobreviva", 90, 0, "lanterna", 160, ""], 
	["Só Garfos, Sem Medo", "sobreviva", 90, 0, "garfos", 165, ""], 
	["Revoada da Meia-Noite", "derrote", 120, 90, "enxame", 172, ""], 
	["Velório da Plantação", "proteja", 100, 0, "lanterna", 180, ""], 
	["Cemitério Lotado", "sobreviva", 110, 0, "enxame", 188, ""], 
	["Visita Assombrada", "sobreviva", 110, 0, "", 195, "mini"], 
	["Garfo Bento", "derrote", 130, 100, "garfos", 205, ""], 
	["A Última Colheita", "proteja", 110, 0, "", 212, ""], 
	["Abóbora Assombrada", "chefe", 0, 0, "", 200, ""], 
]

const MOD_TEXT: = {"": "", "lanterna": "Noite escura: só dá para ver em volta da lanterna.", 
	"garfos": "Só garfos: o Forcado é a única arma (e vai até o nível 5).", 
	"enxame": "Enxame: o dobro de pragas, mas mais fraquinhas."}


static func spawn_rate(c: float) -> float:
	return 0.9 + c * 0.028



static func expected_spawns(t: float, d0: float, ramp: float, enx: bool) -> float:
	var n: = 0.9 * t + 0.028 * (d0 * t + ramp * t * t * 0.5)
	return n * (1.6 if enx else 1.0)


static func make(i: int, row: Array) -> Dictionary:
	var map: = int(i / 12)
	var goal: String = row[1]
	var d0: = float(row[5])
	var ramp: = 1.0 + map * 0.1
	var lv: = {"name": row[0], "map": map, "goal": goal, "t": float(row[2]), "n": int(row[3]), "mod": row[4], 
		"d0": d0, "ramp": ramp, "mini": row[6] == "mini", "boss": BOSS_OF_MAP[map], "night": i % 12 + 1}
	match goal:
		"sobreviva":
			lv["star_n"] = int(round(expected_spawns(lv["t"], d0, ramp, row[4] == "enxame") * 0.62 / 5.0)) * 5
		"derrote":
			lv["star_t"] = round(lv["t"] * 0.55)
		"proteja":
			lv["star_crop"] = 0.6
		"chefe":
			lv["star_t"] = 75.0
	return lv


static func list() -> Array:
	var out: = []
	for i in NOITES.size():
		out.append(make(i, NOITES[i]))
	out.append({"name": "Desafio do Dia", "daily": true, "map": 0, "goal": "sobreviva", "night": 0})
	return out



static func daily(day: int) -> Dictionary:
	var r: = RandomNumberGenerator.new()
	r.seed = day * 7919 + 13
	var map: = day % 3
	var goals: = ["sobreviva", "derrote", "proteja"]
	var mods: = ["lanterna", "garfos", "enxame"]
	var goal: String = goals[r.randi() % 3]
	var mod: String = mods[(day / 3) % 3]
	var t: = 100.0
	var n: = 0
	if goal == "derrote":
		t = 120.0
		n = 80
	var lv: = make(map * 12 + 6, ["Desafio do Dia", goal, t, n, mod, 90 + map * 40, ""])
	lv["name"] = "Desafio do Dia"
	lv["daily"] = true
	lv["day"] = day
	lv["seed"] = day * 31 + 7
	return lv



static func goal_text(lv: Dictionary) -> String:
	match String(lv.get("goal", "sobreviva")):
		"derrote":
			return "Derrote %d pragas em %s." % [lv["n"], clock_txt(lv["t"])]
		"proteja":
			return "Proteja a plantação do meio por %s." % clock_txt(lv["t"])
		"chefe":
			return "Aguente o aquecimento e derrote %s!" % boss_name(int(lv.get("boss", 4)), true)
	return "Sobreviva por %s." % clock_txt(lv.get("t", 60.0))


static func bonus_text(lv: Dictionary) -> String:
	match String(lv.get("goal", "sobreviva")):
		"derrote":
			return "termine em até %s" % clock_txt(lv.get("star_t", 60.0))
		"proteja":
			return "plantação com %d%% ou mais" % int(lv.get("star_crop", 0.6) * 100)
		"chefe":
			return "derrote o chefe em até %s" % clock_txt(lv.get("star_t", 75.0))
	return "derrote %d pragas" % int(lv.get("star_n", 30))


static func boss_name(k: int, article: = false) -> String:
	var n: String = {4: "Corvo-Rei", 7: "Toupeira Gigante", 8: "Abóbora Assombrada"}.get(k, "chefe")
	if article:
		return ("o " if k == 4 else "a ") + n
	return n


static func clock_txt(s: float) -> String:
	var n: = int(ceilf(s))
	return "%d:%02d" % [n / 60, n % 60]
