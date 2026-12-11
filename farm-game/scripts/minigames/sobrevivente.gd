extends "res://scripts/minigames/base.gd"















const NT = preload("res://scripts/minigames/sobrevivente_noites.gd")

const INFO: = {"name": "Espantalho Sobrevivente", "genre": "sobrevivência", "level": 3, "island": "", 
	"desc": "Sobreviva às noites da horta, do milharal e do cemitério. O Espantalho atira sozinho!", 
	"cost": {"energia": 1}, "hint": "moedas, grãos e milho"}

const WORLDS: = [
	{"name": "Horta", "from": 1, "to": 12, "stars_needed": 0, "bg": Color(0.24, 0.42, 0.18), "accent": Color(0.98, 0.78, 0.2)}, 
	{"name": "Milharal", "from": 13, "to": 24, "stars_needed": 18, "bg": Color(0.5, 0.42, 0.16), "accent": Color(0.95, 0.6, 0.15)}, 
	{"name": "Cemitério de Abóboras", "from": 25, "to": 36, "stars_needed": 45, "bg": Color(0.16, 0.14, 0.24), "accent": Color(0.98, 0.5, 0.12)}, 
	{"name": "Desafio do Dia", "from": 37, "to": 37, "stars_needed": 0, "bg": Color(0.14, 0.24, 0.36), "accent": Color(0.4, 0.8, 0.95)}, 
]
const SHOP: = [
	{"id": "heroi_vaca", "name": "Vaca-Tanque", "kind": "skin", "slot": "heroi", "price": 20, 
		"desc": "Heroína: 160 de vida e couro grosso (-30% de dano), mas anda devagar. Começa com a Abóbora Rolante."}, 
	{"id": "heroi_pato", "name": "Pato-Ninja", "kind": "skin", "slot": "heroi", "price": 24, 
		"desc": "Herói: muito rápido, ímã grande e desvia de 1 em 4 tiros, mas só 75 de vida. Começa com Espigas Teleguiadas."}, 
	{"id": "perm_vida", "name": "Chapéu de Couro", "kind": "perm", "price": 8, 
		"desc": "+25 de vida máxima em todas as noites."}, 
	{"id": "perm_ima", "name": "Bolso Imantado", "kind": "perm", "price": 6, 
		"desc": "Os grãos de milho vêm de mais longe (+60 de ímã)."}, 
	{"id": "perm_botas", "name": "Botinas Novas", "kind": "perm", "price": 10, 
		"desc": "Anda 10% mais rápido em todas as noites."}, 
	{"id": "perm_arma", "name": "Arma Afiada", "kind": "perm", "price": 16, 
		"desc": "A arma inicial do herói já começa no nível 2."}, 
]
const HEROES: = {
	"espantalho": {"name": "Espantalho", "hp": 100.0, "speed": 185.0, "magnet": 120.0, "armor": 0.0, "dodge": 0.0, "start": "bodoque"}, 
	"heroi_vaca": {"name": "Vaca-Tanque", "hp": 160.0, "speed": 158.0, "magnet": 120.0, "armor": 0.3, "dodge": 0.0, "start": "abobora"}, 
	"heroi_pato": {"name": "Pato-Ninja", "hp": 75.0, "speed": 240.0, "magnet": 175.0, "armor": 0.0, "dodge": 0.25, "start": "espiga"}, 
}
const PERKS: = ["perm_vida", "perm_ima", "perm_botas", "perm_arma"]

# Fase 6 (modelo provisório): os 3 heróis que o jogo já tinha viram ROSTER.
# A onda 1 troca por 7 personagens com poderes de verdade; aqui os atributos
# já valem na partida (ctx.run.hero.stats) e os poderes ainda são só texto.
const ROSTER: = [
	{"id": "espantalho", "name": "Espantalho", "rarity": "comum", "lock": {},
		"base": {"hp": 100.0, "speed": 185.0, "magnet": 120.0}, "growth": {"hp": 8.0, "speed": 2.0, "magnet": 4.0},
		"powers": {5: {"id": "palha_dupla", "name": "Palha Dupla", "desc": "O bodoque atira um grão a mais."},
			10: {"id": "rei_da_horta", "name": "Rei da Horta", "desc": "Pragas fogem quando a vida está cheia."}},
		"desc": "O guardião da horta. Equilibrado e cheio de palha."},
	{"id": "heroi_vaca", "name": "Vaca-Tanque", "rarity": "raro", "lock": {"lvl": 3},
		"base": {"hp": 160.0, "speed": 158.0, "magnet": 120.0, "armor": 0.3}, "growth": {"hp": 12.0, "speed": 1.5, "armor": 0.01},
		"powers": {5: {"id": "muu_atordoante", "name": "Muu Atordoante", "desc": "Um mugido que paralisa as pragas por perto."},
			10: {"id": "estouro", "name": "Estouro da Boiada", "desc": "Atropela tudo numa corrida curta."}},
		"desc": "Couro grosso e muita vida, mas anda devagar."},
	{"id": "heroi_pato", "name": "Pato-Ninja", "rarity": "epico", "lock": {"lvl": 6, "pimenta": 1},
		"base": {"hp": 75.0, "speed": 240.0, "magnet": 175.0, "dodge": 0.25}, "growth": {"hp": 5.0, "speed": 3.0, "dodge": 0.01},
		"powers": {5: {"id": "bomba_fumaca", "name": "Bomba de Fumaça", "desc": "Some por um instante e as pragas se perdem."},
			10: {"id": "mil_penas", "name": "Mil Penas", "desc": "Uma chuva de penas afiadas em volta."}},
		"desc": "Rapidíssimo, ímã grande e desvia de tiros. Pouca vida."},
]
const GEAR: = [
	{"id": "gear_chapeu", "name": "Chapéu Remendado", "rarity": "comum", "lock": {}, "max_level": 5,
		"prices": [5, 10, 18, 30, 45], "stats": {"hp": [10.0, 20.0, 32.0, 45.0, 60.0]},
		"effects": ["+10 de vida", "+20 de vida", "+32 de vida", "+45 de vida", "+60 de vida"],
		"desc": "Um chapéu cheio de remendos que aguenta bicada de corvo."},
	{"id": "gear_botas", "name": "Botas de Corrida", "rarity": "comum", "lock": {"lvl": 3}, "max_level": 5,
		"prices": [6, 12, 20, 32, 48], "stats": {"speed": [6.0, 12.0, 18.0, 26.0, 34.0]},
		"effects": ["+6 de velocidade", "+12 de velocidade", "+18 de velocidade", "+26 de velocidade", "+34 de velocidade"],
		"desc": "Solado de borracha de pneu de trator."},
	{"id": "gear_ima", "name": "Ímã de Ferradura", "rarity": "raro", "lock": {"pimenta": 1}, "max_level": 5,
		"prices": [8, 15, 25, 40, 60], "stats": {"magnet": [20.0, 40.0, 60.0, 85.0, 110.0]},
		"effects": ["+20 de ímã", "+40 de ímã", "+60 de ímã", "+85 de ímã", "+110 de ímã"],
		"desc": "Puxa os grãos de milho de bem longe."},
]
const BOSS_NAMES: = {"corvo_rei": "Corvo-Rei", "toupeira_gigante": "Toupeira Gigante", "abobora_assombrada": "Abóbora Assombrada"}


static func levels() -> Array:
	return NT.list()


const MAX_E: = 150
const MAX_P: = 100
const MAX_B: = 120
const MAX_G: = 220
const ARENA: = Rect2(-1100, -720, 2200, 1440)
const DEMO_PACE: = 3.0
const PREVIEW_PACE: = 2.5
const PR: = 16.0
const CROP_R: = 44.0
const FINAL: = 0.0



const K_NAME: = ["Corvo", "Lagarta", "Gafanhoto", "Toupeira", "Corvo-Rei", "Rato", "Fantasma", "Toupeira Gigante", "Abóbora Assombrada"]
const K_SPD: = [104.0, 40.0, 92.0, 62.0, 70.0, 140.0, 66.0, 150.0, 55.0]
const K_HP: = [9.0, 42.0, 5.0, 28.0, 700.0, 8.0, 22.0, 900.0, 1000.0]
const K_DPS: = [9.0, 13.0, 6.0, 11.0, 26.0, 7.0, 10.0, 28.0, 26.0]
const K_R: = [16.0, 19.0, 12.0, 18.0, 44.0, 11.0, 17.0, 46.0, 50.0]
const K_XP: = [1, 3, 1, 2, 30, 1, 2, 30, 30]
const BOSSES: = [4, 7, 8]

const MEDALS: = [25, 100, 400]
const MEDALS_BOSS: = [1, 3, 10]


const WEAPONS: = ["bodoque", "forcado", "ovo", "regador", "espiga", "cerca", "abobora"]
const PASSIVES: = ["vida", "botas", "ima"]
const UPG: = {
	"bodoque": {"name": "Bodoque de Milho", "col": Color(0.98, 0.78, 0.2), 
		"desc": ["Atira grãos na praga mais perto.", "Atira mais rápido e mais forte.", "Dois grãos por tiro!"]}, 
	"forcado": {"name": "Forcado Giratório", "col": Color(0.62, 0.66, 0.74), 
		"desc": ["Um forcado gira em volta do herói.", "Dois forcados girando.", "Três forcados e mais força!", 
			"Quatro forcados, girando mais longe!", "Cinco forcados: moedor de pragas!"]}, 
	"ovo": {"name": "Ovo-Bomba", "col": Color(1.0, 0.97, 0.88), 
		"desc": ["Joga um ovo que estoura em área.", "Estouro maior e mais forte.", "Dois ovos de cada vez!"]}, 
	"regador": {"name": "Regador Turbo", "col": Color(0.35, 0.68, 0.95), 
		"desc": ["Jato em cone que molha e atrasa.", "Jato mais longo e frequente.", "Enxurrada! Dano dobrado."]}, 
	"espiga": {"name": "Espigas Teleguiadas", "col": Color(1.0, 0.85, 0.3), 
		"desc": ["Uma espiga que persegue pragas.", "Duas espigas teleguiadas.", "Três espigas, mais dano."]}, 
	"cerca": {"name": "Cerca de Estacas", "col": Color(0.72, 0.5, 0.28), 
		"desc": ["Ergue uma roda de estacas que barra pragas.", "Mais estacas, dura mais.", "Cercado completo e espinhudo!"]}, 
	"abobora": {"name": "Abóbora Rolante", "col": Color(0.98, 0.55, 0.15), 
		"desc": ["Uma abóbora rola atropelando tudo.", "Abóbora maior e mais pesada.", "Duas abóboras de uma vez!"]}, 
	"vida": {"name": "Sopa da Vovó", "col": Color(0.92, 0.3, 0.3), 
		"desc": ["+25 de vida máxima e cura.", "+25 de vida máxima e cura.", "+25 de vida máxima e cura."]}, 
	"botas": {"name": "Botas de Palha", "col": Color(0.6, 0.42, 0.25), 
		"desc": ["Anda 12% mais rápido.", "Anda mais 12% mais rápido.", "Corre como o vento!"]}, 
	"ima": {"name": "Ímã de Milho", "col": Color(0.85, 0.25, 0.3), 
		"desc": ["Puxa os grãos de mais longe.", "Puxa de mais longe ainda.", "Grão nenhum escapa!"]}, 
	"cura": {"name": "Pipoca Quentinha", "col": Color(1.0, 0.92, 0.7), 
		"desc": ["Cura 40 de vida.", "Cura 40 de vida.", "Cura 40 de vida."]}, 
}

const ROBOT_ORDER: = ["forcado", "abobora", "bodoque", "espiga", "regador", "vida", "ovo", "cerca", "botas", "ima", "cura"]



static func spawn_rate(c: float) -> float:
	return Sim.spawn_rate(c)


static func hp_mult(c: float) -> float:
	return Sim.hp_mult(c)


static func pick_kind(c: float, r: float, map: = 0) -> int:
	return Sim.pick_kind(c, r, map)


static func xp_need(level: int) -> int:
	return Sim.xp_need(level)


static func roll_choices(lv: Dictionary, r: RandomNumberGenerator, forks: = false) -> Array:
	return Sim.roll_choices(lv, r, forks)


static func is_boss(k: int) -> bool:
	return Sim.is_boss(k)


static func rewards_for(kills: int, clock: float, win: bool, map: = 0, boss: = false) -> Dictionary:
	var r: = {"moedas": mini(240, int(kills / 3.0 + clock / 2.0)), "graos": mini(90, int(kills / 8.0 + clock / 6.0))}
	if win:
		r["moedas"] += 40 + map * 20
		r["milho"] = 6 + map * 3
		if boss:
			r["girassol"] = 4 + map * 2
	return r


static func score_for(kills: int, clock: float, win: bool, stars: = 0) -> int:
	return kills * 10 + int(clock) * 2 + (1000 if win else 0) + stars * 250



static func stars_for(won: bool, hp_frac: float, bonus: bool) -> int:
	return Sim.stars_for(won, hp_frac, bonus)



static func medals(k: int, n: int) -> int:
	var th: Array = MEDALS_BOSS if is_boss(k) else MEDALS
	var m: = 0
	for x: int in th:
		if n >= x:
			m += 1
	return m



static func almanac_add(old: Dictionary, got: Dictionary) -> Array:
	var out: = old.duplicate()
	var new_m: = 0
	for k: int in got:
		var key: = str(k)
		var before: = int(old.get(key, 0))
		var after: = before + int(got[k])
		out[key] = after
		new_m += medals(k, after) - medals(k, before)
	return [out, new_m]


static func robot_pick(s: Sim) -> int:
	var best: = 0
	var best_v: = -999.0
	for i in s.choices.size():
		var id: String = s.choices[i]
		var v: float = 20.0 - ROBOT_ORDER.find(id)
		if id == "vida" and s.hp < s.max_hp * 0.5:
			v += 15.0
		if int(s.lv.get(id, 0)) > 0 and id in WEAPONS:
			v += 3.0
		if v > best_v:
			best_v = v
			best = i
	return best




static func robot_dir(s: Sim) -> Vector2:
	var push: = Vector2.ZERO
	for i in s.e_pos.size():
		if s.e_hp[i] <= 0.0:
			continue
		var d: Vector2 = s.pos - s.e_pos[i]
		var l2: = d.length_squared()
		var k: int = s.e_kind[i]
		if l2 > (90000.0 if k == 7 else 62500.0):
			continue
		var w: = 1.0
		if is_boss(k):
			w = 5.0
			if k == 7 and fmod(s.e_t[i], 7.0) >= 2.6 and fmod(s.e_t[i], 7.0) < 3.8:
				w = 14.0
		elif k == 1:
			w = 1.4
		elif k == 3 and s.e_t[i] < 0.0:
			w = 0.6
		elif k == 6 and not s.alive(i):
			w = 0.5
		if s.e_tgt[i] == 1:
			w *= 0.3
		push += d / max(l2, 64.0) * w
	for i in s.b_pos.size():
		var d: Vector2 = s.pos - s.b_pos[i]
		var l2: = d.length_squared()
		if l2 < 14400.0:
			push += d / max(l2, 64.0) * 1.2
	var home: = s.crop_pos if s.crop_on else Vector2.ZERO
	var orbit: = 120.0 if s.crop_on else 320.0
	var rel: = s.pos - home
	var r: float = rel.length()
	var tang: Vector2 = Vector2( - rel.y, rel.x) / r if r > 1.0 else Vector2.RIGHT
	var radial: Vector2 = - rel / max(r, 1.0) * clampf((r - orbit) / 150.0, -1.0, 1.0)
	var dir: Vector2 = tang * 0.7 + radial * 0.7 + push * 110.0
	if s.crop_on:
		dir = tang * 0.4 + radial * 1.6 + push * 60.0
	if push.length() < 0.006:
		var gi: = -1
		var gd: = 240.0 * 240.0
		for j in s.g_pos.size():
			var l: float = (s.g_pos[j] - s.pos).length_squared()
			if l < gd:
				gd = l
				gi = j
		if gi >= 0:
			dir += (s.g_pos[gi] - s.pos).normalized() * 0.8
	return dir.normalized() if dir.length() > 0.01 else Vector2.ZERO



static func robot_night(night: Dictionary, seed: int, hero: = "espantalho", perks: Array = [], dt: = 0.05, limit: = 400.0) -> Dictionary:
	var s: = Sim.new(seed)
	s.fx_on = false
	s.setup(night, hero, perks)
	var i: = 0
	while not s.over and s.clock < limit:
		if not s.choices.is_empty():
			s.choose(robot_pick(s))
		if i % 2 == 0:
			s.move = robot_dir(s)
		s.step(dt)
		i += 1
	return {"won": s.won, "stars": s.stars(night), "clock": s.clock, "kills": s.kills, "level": s.level, 
		"hp": s.hp / s.max_hp, "why": s.why, "crop": s.crop_hp / s.crop_max if s.crop_on else 1.0}



class Sim:
	extends RefCounted
	const GC: = 64.0
	const GW: = 30
	const GH: = 22

	var rng: = RandomNumberGenerator.new()
	var pace: = 1.0
	var spawning: = true
	var fx_on: = true
	var t: = 0.0
	var clock: = 0.0
	var frame: = 0
	var over: = false
	var won: = false
	var why: = ""

	var goal: = "sobreviva"
	var goal_t: = 60.0
	var goal_n: = 0
	var mod: = ""
	var map: = 0
	var d0: = 0.0
	var ramp: = 1.0
	var xp_k: = 1.0
	var boss_kind: = 4
	var boss_at: Array = []
	var boss_t0: = -1.0
	var boss_dead_at: = -1.0
	var light_r: = 0.0
	var forks_only: = false
	var crop_on: = false
	var crop_pos: = Vector2.ZERO
	var crop_hp: = 0.0
	var crop_max: = 20.0
	var crop_hurt: = 0.0
	var view: = Vector2(640, 322)

	var hero: = "espantalho"
	var armor: = 0.0
	var dodge: = 0.0
	var pos: = Vector2.ZERO
	var move: = Vector2.ZERO
	var face: = Vector2.RIGHT
	var hp: = 100.0
	var max_hp: = 100.0
	var speed: = 185.0
	var magnet: = 120.0
	var hurt_t: = 0.0
	var xp: = 0
	var level: = 1
	var choices: Array = []
	var queued: = 0
	var kills: = 0
	var kills_by: = {}
	var boss_next: = 0
	var boss_alive: = 0
	var lv: = {"bodoque": 1}
	var wt: = {}
	var hits: = {}
	var news: Array = []
	var spawn_acc: = 0.0
	var swarm_t: = 10.0
	var mole_t: = 5.0
	var fork_a: = 0.0
	var spray_t: = 0.0
	var spray_dir: = Vector2.RIGHT
	var spray_tick: = 0.0
	var e_pos: = PackedVector2Array()
	var e_kb: = PackedVector2Array()
	var e_hp: = PackedFloat32Array()
	var e_max: = PackedFloat32Array()
	var e_kind: = PackedInt32Array()
	var e_t: = PackedFloat32Array()
	var e_flash: = PackedFloat32Array()
	var e_cd: = PackedFloat32Array()
	var e_slow: = PackedFloat32Array()
	var e_cell: = PackedInt32Array()
	var e_tgt: = PackedByteArray()
	var p_pos: = PackedVector2Array()
	var p_vel: = PackedVector2Array()
	var p_from: = PackedVector2Array()
	var p_kind: = PackedInt32Array()
	var p_life: = PackedFloat32Array()
	var p_max: = PackedFloat32Array()
	var p_dmg: = PackedFloat32Array()
	var p_r: = PackedFloat32Array()
	var b_pos: = PackedVector2Array()
	var b_vel: = PackedVector2Array()
	var b_life: = PackedFloat32Array()
	var g_pos: = PackedVector2Array()
	var g_val: = PackedInt32Array()
	var g_fly: = PackedByteArray()
	var f_pos: = PackedVector2Array()
	var f_life: = PackedFloat32Array()
	var f_max: = PackedFloat32Array()
	var fx: Array = []
	var g_start: = PackedInt32Array()
	var g_items: = PackedInt32Array()
	var g_o: = Vector2.ZERO


	static func spawn_rate(c: float) -> float:
		return 0.9 + c * 0.028

	static func hp_mult(c: float) -> float:
		return 1.0 + c / 110.0


	static func pick_kind(c: float, r: float, map: = 0) -> int:
		match map:
			1:
				var w_rat: float = 0.0 if c < 15.0 else 0.38
				var w_lag: float = 0.0 if c < 60.0 else 0.14
				if r < w_rat:
					return 5
				return 1 if r < w_rat + w_lag else 0
			2:
				var w_gh: float = 0.4
				var w_lag: float = 0.0 if c < 40.0 else 0.15
				if r < w_gh:
					return 6
				return 1 if r < w_gh + w_lag else 0
		var w_l: float = 0.0 if c < 25.0 else min(0.4, 0.12 + c / 700.0)
		return 1 if r < w_l else 0

	static func is_boss(k: int) -> bool:
		return k == 4 or k == 7 or k == 8

	static func stars_for(won: bool, hp_frac: float, bonus: bool) -> int:
		if not won:
			return 0
		return 1 + (1 if hp_frac >= 0.5 else 0) + (1 if bonus else 0)

	static func xp_need(level: int) -> int:
		return 3 + level * 2 + int(level * level / 8.0)

	static func max_lv(id: String, forks: bool) -> int:
		return 5 if forks and id == "forcado" else 3



	static func roll_choices(lv: Dictionary, r: RandomNumberGenerator, forks: = false) -> Array:
		var pool: = []
		for id: String in (["forcado"] if forks else WEAPONS) + PASSIVES:
			if int(lv.get(id, 0)) < max_lv(id, forks):
				pool.append(id)
		var out: = []
		while out.size() < 3 and not pool.is_empty():
			out.append(pool.pop_at(r.randi() % pool.size()))
		while out.size() < 3:
			out.append("cura")
		return out

	func _init(seed: = 7, pace_: = 1.0) -> void :
		rng.seed = seed
		pace = pace_
		g_start.resize(GW * GH)


	func setup(night: Dictionary, hero_id: = "espantalho", perks: Array = []) -> void :
		goal = String(night.get("goal", "sobreviva"))
		goal_t = float(night.get("t", 60.0))
		goal_n = int(night.get("n", 0))
		mod = String(night.get("mod", ""))
		map = int(night.get("map", 0))
		d0 = float(night.get("d0", 0.0))
		ramp = float(night.get("ramp", 1.0))
		xp_k = 1.0 + d0 / 150.0
		boss_kind = int(night.get("boss", NT.BOSS_OF_MAP[map]))
		boss_at = []
		if goal == "chefe":
			boss_at = [[NT.BOSS_WARM, 1.0]]
		elif night.get("mini", false):
			boss_at = [[goal_t * 0.45, 0.45]]
		light_r = 270.0 if mod == "lanterna" else 0.0
		forks_only = mod == "garfos"
		crop_on = goal == "proteja"
		if crop_on:
			crop_hp = crop_max
			pos = Vector2(0, 110)
		hero = hero_id if HEROES.has(hero_id) else "espantalho"
		var h: Dictionary = HEROES[hero]
		max_hp = float(h["hp"])
		speed = float(h["speed"])
		magnet = float(h["magnet"])
		armor = float(h["armor"])
		dodge = float(h["dodge"])
		if "perm_vida" in perks:
			max_hp += 25.0
		if "perm_ima" in perks:
			magnet += 60.0
		if "perm_botas" in perks:
			speed *= 1.1
		hp = max_hp
		var start: String = "forcado" if forks_only else String(h["start"])
		lv = {start: 2 if "perm_arma" in perks else 1}


	func dclock() -> float:
		return d0 * clampf(0.3 + clock / 40.0, 0.3, 1.0) + clock * ramp

	func time_left() -> float:
		return maxf(0.0, goal_t - clock)


	func bonus_ok(night: Dictionary) -> bool:
		match goal:
			"derrote":
				return won and clock <= float(night.get("star_t", goal_t * 0.7))
			"proteja":
				return crop_hp / crop_max >= float(night.get("star_crop", 0.6))
			"chefe":
				return boss_dead_at >= 0.0 and boss_dead_at - boss_t0 <= float(night.get("star_t", 75.0))
		return kills >= int(night.get("star_n", 30))

	func stars(night: Dictionary) -> int:
		return stars_for(won, hp / max_hp, bonus_ok(night))


	func step(dt: float) -> void :
		if over or not choices.is_empty():
			return
		t += dt
		frame += 1
		clock += dt * pace
		hurt_t = maxf(0.0, hurt_t - dt)
		crop_hurt = maxf(0.0, crop_hurt - dt)
		_player(dt)
		if spawning:
			_spawn(dt)
		_grid()
		_enemies(dt)
		_weapons(dt)
		_projectiles(dt)
		_bullets(dt)
		_fences(dt)
		_contact(dt)
		_gems(dt)
		_cleanup()
		if fx_on:
			_fx(dt)
		_check()

	func _check() -> void :
		if hp <= 0.0:
			hp = 0.0
			_end(false, "vida")
		elif crop_on and crop_hp <= 0.0:
			crop_hp = 0.0
			_end(false, "plantacao")
		else:
			match goal:
				"sobreviva", "proteja":
					if clock >= goal_t:
						_end(true, "")
				"derrote":
					if kills >= goal_n:
						_end(true, "")
					elif clock >= goal_t:
						_end(false, "tempo")
				"chefe":
					if boss_dead_at >= 0.0:
						_end(true, "")

	func eaters() -> int:
		var n: = 0
		for i in e_tgt.size():
			if e_tgt[i] == 1:
				n += 1
		return n

	func _end(win: bool, reason: String) -> void :
		over = true
		won = win
		why = reason

	func _player(dt: float) -> void :
		var m: = move.limit_length(1.0)
		if m.length() > 0.05:
			face = m.normalized()
		pos += m * speed * dt
		pos.x = clampf(pos.x, ARENA.position.x + 24.0, ARENA.end.x - 24.0)
		pos.y = clampf(pos.y, ARENA.position.y + 30.0, ARENA.end.y - 24.0)
		hp = minf(max_hp, hp + 0.4 * dt)

	func ring_point() -> Vector2:
		var a: = rng.randf() * TAU
		var d: = Vector2(cos(a), sin(a))

		var k: = minf(absf((view.x + 60.0) / d.x) if absf(d.x) > 0.001 else 9999.0, absf((view.y + 60.0) / d.y) if absf(d.y) > 0.001 else 9999.0)
		return pos + d * k

	func add_enemy(k: int, p: Vector2, hp_scale: = 1.0) -> int:
		var h: float = K_HP[k] * hp_mult(dclock()) * hp_scale
		e_pos.append(p)
		e_kb.append(Vector2.ZERO)
		e_hp.append(h)
		e_max.append(h)
		e_kind.append(k)
		e_t.append(-1.1 if k == 3 else rng.randf() * 3.0)
		e_flash.append(0.0)
		e_cd.append(0.0)
		e_slow.append(0.0)
		e_cell.append(-1)
		e_tgt.append(0)
		if is_boss(k):
			boss_alive += 1
		return e_pos.size() - 1

	func _spawn(dt: float) -> void :
		while boss_next < boss_at.size() and clock >= float(boss_at[boss_next][0]):
			var b: = add_enemy(boss_kind, ring_point(), float(boss_at[boss_next][1]))
			e_t[b] = 0.0
			boss_next += 1
			if goal == "chefe":
				boss_t0 = clock
			news.append("chefe")
		var c: = dclock()
		var rate: = spawn_rate(c)
		var enx: = mod == "enxame"
		if enx:
			rate *= 1.6
		if goal == "chefe" and boss_alive > 0:
			rate *= 0.45
		spawn_acc += rate * dt
		while spawn_acc >= 1.0:
			spawn_acc -= 1.0
			if e_pos.size() < MAX_E:
				var j: = add_enemy(pick_kind(c, rng.randf(), map), ring_point(), 0.7 if enx else 1.0)

				if crop_on and clock > 6.0 and K_HP[e_kind[j]] < 30.0 and eaters() < 3 and rng.randf() < 0.3:
					e_tgt[j] = 1
		if c >= 45.0:
			swarm_t -= dt
			if swarm_t <= 0.0:
				swarm_t = 13.0
				var cc: = ring_point()
				var n: = 7 + int(c / 50.0)
				var sk: int = [2, 5, 0][map]
				if map == 1:
					n += 3
				for i in n:
					if e_pos.size() < MAX_E:
						add_enemy(sk, cc + Vector2(rng.randf_range(-50, 50), rng.randf_range(-50, 50)), 0.7 if enx else 1.0)
		if c >= 80.0:
			mole_t -= dt
			if mole_t <= 0.0:
				mole_t = maxf(3.5, 7.0 - c / 80.0)
				if e_pos.size() < MAX_E:
					var a: = rng.randf() * TAU
					var p: = pos + Vector2(cos(a), sin(a)) * rng.randf_range(150.0, 240.0)
					p.x = clampf(p.x, ARENA.position.x + 40.0, ARENA.end.x - 40.0)
					p.y = clampf(p.y, ARENA.position.y + 40.0, ARENA.end.y - 40.0)
					add_enemy(3, p)


	func _grid() -> void :

		g_o = pos - Vector2(GW, GH) * GC * 0.5
		g_start.fill(-1)
		var n: = e_pos.size()
		g_items.resize(n)
		var ox: = g_o.x
		var oy: = g_o.y
		for i in n:
			var p: = e_pos[i]
			var cx: = int((p.x - ox) / GC)
			var cy: = int((p.y - oy) / GC)
			var c: = -1
			if p.x >= ox and p.y >= oy and cx < GW and cy < GH:
				c = cy * GW + cx
			e_cell[i] = c
			if c >= 0:
				g_items[i] = g_start[c]
				g_start[c] = i


	func near(p: Vector2, r: float) -> PackedInt32Array:
		var out: = PackedInt32Array()
		var x0: = maxi(0, int(floorf((p.x - r - g_o.x) / GC)))
		var x1: = mini(GW - 1, int(floorf((p.x + r - g_o.x) / GC)))
		var y0: = maxi(0, int(floorf((p.y - r - g_o.y) / GC)))
		var y1: = mini(GH - 1, int(floorf((p.y + r - g_o.y) / GC)))
		for cy in range(y0, y1 + 1):
			for cx in range(x0, x1 + 1):
				var j: = g_start[cy * GW + cx]
				while j >= 0:
					out.append(j)
					j = g_items[j]
		return out


	func alive(i: int) -> bool:
		if e_hp[i] <= 0.0:
			return false
		match e_kind[i]:
			3:
				return e_t[i] >= 0.0
			6:
				return fmod(e_t[i], 3.2) < 2.3
			7:
				return fmod(e_t[i], 7.0) >= 3.8
		return true


	func _enemies(dt: float) -> void :
		var n: = e_pos.size()
		var damp: = maxf(0.0, 1.0 - 7.0 * dt)
		for i in n:
			e_t[i] += dt
			if e_flash[i] > 0.0:
				e_flash[i] -= dt
			if e_cd[i] > 0.0:
				e_cd[i] -= dt
			if e_slow[i] > 0.0:
				e_slow[i] -= dt
			var k: = e_kind[i]
			if k == 3 and e_t[i] < 0.0:
				continue
			var p: = e_pos[i]
			var goal_p: = crop_pos if e_tgt[i] == 1 else pos
			var to: = goal_p - p
			var d: = to.length()
			if d > 1500.0 and not is_boss(k):
				e_pos[i] = ring_point()
				continue
			var dir: = to / maxf(d, 0.01)
			var sp: float = K_SPD[k]
			if e_slow[i] > 0.0:
				sp *= 0.45
			match k:
				0:
					dir = dir.rotated(sin(e_t[i] * 2.6 + i) * 0.4)
				2:
					sp *= 0.3 + 1.4 * maxf(0.0, sin(e_t[i] * 7.0 + i))
				5:
					dir = dir.rotated(sin(e_t[i] * 9.0 + i) * 0.5)
				6:
					dir = dir.rotated(sin(e_t[i] * 1.3 + i) * 0.6)
				4:
					var ph: = fmod(e_t[i], 5.0)
					if ph > 4.0:
						sp = 290.0
					elif ph > 3.2:
						sp = 0.0
					if fmod(e_t[i], 7.0) < dt and e_t[i] > 1.0:
						for j in 3:
							if e_pos.size() < MAX_E + 2:
								add_enemy(0, p + Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60)))
				7:
					var ph: = fmod(e_t[i], 7.0)
					if ph < 3.0:
						sp = 175.0
					elif ph < 3.8:
						sp = 0.0
					else:
						sp = 45.0
					if ph >= 3.8 and ph - dt < 3.8:
						_quake(i, p)
				8:
					if d < 230.0:
						dir = dir.rotated(1.25)
					var half: = e_hp[i] < e_max[i] * 0.5
					var per: = 1.8 if half else 2.7
					if fmod(e_t[i], per) < dt and e_t[i] > 1.0:
						var nb: = 12 if half else 9
						for j in nb:
							_fire(p, Vector2.RIGHT.rotated(TAU * j / nb + e_t[i]) * 165.0)
					if fmod(e_t[i], 9.0) < dt and e_t[i] > 2.0:
						for j in 3:
							if e_pos.size() < MAX_E + 2:
								add_enemy(6, p + Vector2(rng.randf_range(-70, 70), rng.randf_range(-70, 70)))

			if e_tgt[i] == 1:
				sp *= 0.6
				if d < K_R[k] + CROP_R and alive(i):
					crop_hp -= 1.0
					crop_hurt = 0.35
					e_tgt[i] = 0
					e_kb[i] = - dir * 260.0
					news.append("roubo")
			var vel: = dir * sp + e_kb[i]
			e_kb[i] = e_kb[i] * damp

			var c: = e_cell[i]
			if c >= 0 and (i + frame) % 3 == 0:
				var j: = g_start[c]
				var left: = 6
				while j >= 0 and left > 0:
					left -= 1
					var nj: = g_items[j]
					if j == i:
						j = nj
						continue
					var dd: = p - e_pos[j]
					var rr: float = (K_R[k] + K_R[e_kind[j]]) * 0.8
					var l2: = dd.length_squared()
					if l2 < rr * rr and l2 > 0.01:
						var l: = sqrt(l2)
						vel += dd / l * (rr - l) * 14.0
			e_pos[i] = p + vel * dt


	func _quake(i: int, p: Vector2) -> void :
		if (pos - p).length() < 120.0 and rng.randf() >= dodge:
			hp -= 18.0 * (1.0 - armor)
			hurt_t = 0.4
		add_fx(p, 0.6, 5, 120.0)
		news.append("terremoto")
		for j in 2:
			if e_pos.size() < MAX_E + 2:
				var m: = add_enemy(3, p + Vector2.RIGHT.rotated(rng.randf() * TAU) * 70.0)
				e_t[m] = 0.0

	func _fire(p: Vector2, v: Vector2) -> void :
		if b_pos.size() >= MAX_B:
			return
		b_pos.append(p)
		b_vel.append(v)
		b_life.append(4.0)

	func _bullets(dt: float) -> void :
		var i: = b_pos.size() - 1
		while i >= 0:
			b_life[i] -= dt
			b_pos[i] += b_vel[i] * dt
			var hit: = (b_pos[i] - pos).length_squared() < (PR + 7.0) * (PR + 7.0)
			if hit and rng.randf() >= dodge:
				hp -= 7.0 * (1.0 - armor)
				hurt_t = 0.25
			if hit or b_life[i] <= 0.0:
				var last: = b_pos.size() - 1
				b_pos[i] = b_pos[last]
				b_vel[i] = b_vel[last]
				b_life[i] = b_life[last]
				b_pos.resize(last)
				b_vel.resize(last)
				b_life.resize(last)
			i -= 1

	func hurt(i: int, dmg: float, kb: Vector2, src: String) -> void :
		if e_hp[i] <= 0.0:
			return
		e_hp[i] -= dmg
		e_flash[i] = 0.12
		e_kb[i] += kb * (0.15 if is_boss(e_kind[i]) else 1.0)
		hits[src] = int(hits.get(src, 0)) + 1
		if e_hp[i] <= 0.0:
			_killed(i)

	func _killed(i: int) -> void :
		kills += 1
		var k: = e_kind[i]
		kills_by[k] = int(kills_by.get(k, 0)) + 1
		var p: = e_pos[i]
		if is_boss(k):
			boss_alive -= 1
			for j in 8:
				drop(p + Vector2(cos(j * 0.8), sin(j * 0.8)) * 40.0, 5)
			add_fx(p, 0.9, 4, 90.0)
			if goal == "chefe" and boss_next >= boss_at.size() and boss_alive == 0:
				boss_dead_at = clock
			news.append("chefe_caiu")
		else:
			drop(p, K_XP[k])
			add_fx(p, 0.4, 0, K_R[k])

	func drop(p: Vector2, v: int) -> void :
		if g_pos.size() >= MAX_G:
			var j: = rng.randi() % g_pos.size()
			g_val[j] += v
			return
		g_pos.append(p)
		g_val.append(v)
		g_fly.append(0)

	func add_fx(p: Vector2, life: float, kind: int, r: float) -> void :
		if fx_on and fx.size() < 80:
			fx.append([p, 0.0, life, kind, r])


	func nearest(from: Vector2, rng_max: float) -> int:
		var best: = -1
		var bd: = rng_max * rng_max
		for i in e_pos.size():
			if not alive(i):
				continue
			var l: = (e_pos[i] - from).length_squared()
			if e_tgt[i] == 1:
				l *= 0.3
			if l < bd:
				bd = l
				best = i
		return best


	func reach(r: float) -> float:
		return minf(r, light_r + 40.0) if light_r > 0.0 else r

	func _ready_w(id: String, dt: float, cd: float) -> bool:
		var left: float = wt.get(id, 0.4) - dt
		if left > 0.0:
			wt[id] = left
			return false
		wt[id] = cd
		return true

	func shoot(kind: int, from: Vector2, vel: Vector2, life: float, dmg: float, r: = 6.0) -> void :
		if p_pos.size() >= MAX_P:
			return
		p_pos.append(from)
		p_vel.append(vel)
		p_from.append(Vector2.INF if kind == 2 else from)
		p_kind.append(kind)
		p_life.append(life)
		p_max.append(life)
		p_dmg.append(dmg)
		p_r.append(r)

	func fork_r() -> float:
		return 108.0 if int(lv.get("forcado", 0)) >= 4 else 92.0

	func _weapons(dt: float) -> void :
		var l: int = lv.get("bodoque", 0)
		if l > 0 and wt.get("bodoque", 0.0) - dt <= 0.0:
			var tg: = nearest(pos, reach(480.0))
			if tg >= 0:
				_ready_w("bodoque", dt, [0.7, 0.55, 0.45][l - 1])
				var dir: = (e_pos[tg] - pos).normalized()
				var n: int = [1, 1, 2][l - 1]
				for s in n:
					shoot(0, pos, dir.rotated((s - (n - 1) * 0.5) * 0.18) * 560.0, 1.0, [10.0, 14.0, 17.0][l - 1], 5.0)
		elif l > 0:
			wt["bodoque"] = wt.get("bodoque", 0.0) - dt
		l = lv.get("forcado", 0)
		if l > 0:
			fork_a += dt * 3.3
			var nf: = l
			var dmg: float = [14.0, 17.0, 24.0, 28.0, 34.0][l - 1]
			var fr: = fork_r()
			for f in nf:
				var fp: = pos + Vector2.RIGHT.rotated(fork_a + TAU * f / nf) * fr
				for j in near(fp, 50.0):
					if alive(j) and e_cd[j] <= 0.0 and (e_pos[j] - fp).length() < K_R[e_kind[j]] + 24.0:
						e_cd[j] = 0.35
						hurt(j, dmg, (e_pos[j] - pos).normalized() * 260.0, "forcado")
		l = lv.get("ovo", 0)
		if l > 0 and _ready_w("ovo", dt, [2.4, 2.0, 1.6][l - 1]):
			var cand: = []
			var rr: = reach(420.0)
			for j in e_pos.size():
				if alive(j) and (e_pos[j] - pos).length_squared() < rr * rr:
					cand.append(j)
			for s in [1, 1, 2][l - 1]:
				if cand.is_empty():
					break
				var j: int = cand[rng.randi() % cand.size()]

				shoot(1, pos, e_pos[j], 0.65, [26.0, 36.0, 50.0][l - 1], [70.0, 85.0, 100.0][l - 1])
		l = lv.get("regador", 0)
		if l > 0:
			if spray_t <= 0.0 and _ready_w("regador", dt, [2.2, 1.9, 1.5][l - 1]):
				var tg: = nearest(pos, 300.0)
				spray_dir = (e_pos[tg] - pos).normalized() if tg >= 0 else face
				spray_t = 0.7
				spray_tick = 0.0
			if spray_t > 0.0:
				spray_t -= dt
				spray_tick -= dt
				if spray_tick <= 0.0:
					spray_tick = 0.1
					var rr: float = spray_range()
					var dmg: float = [5.0, 7.0, 13.0][l - 1]
					for j in near(pos, rr + 20.0):
						if not alive(j):
							continue
						var d: = e_pos[j] - pos
						var dl: = d.length()
						if dl < rr + K_R[e_kind[j]] and absf(d.angle_to(spray_dir)) < 0.55:
							e_slow[j] = 1.0
							hurt(j, dmg, d / maxf(dl, 1.0) * 70.0, "regador")
		l = lv.get("espiga", 0)
		if l > 0 and _ready_w("espiga", dt, [1.7, 1.45, 1.2][l - 1]):
			for s in l:
				var a: = face.angle() + (s - (l - 1) * 0.5) * 0.7 + PI
				shoot(2, pos, Vector2.RIGHT.rotated(a) * 300.0, 3.0, [18.0, 24.0, 32.0][l - 1], 9.0)
		l = lv.get("cerca", 0)
		if l > 0 and _ready_w("cerca", dt, [7.0, 6.0, 5.0][l - 1]):
			f_pos.clear()
			f_life.clear()
			f_max.clear()
			var np: int = [6, 8, 10][l - 1]
			var life: float = [3.0, 3.5, 4.0][l - 1]
			for s in np:
				f_pos.append(pos + Vector2.RIGHT.rotated(TAU * s / np) * 125.0)
				f_life.append(life)
				f_max.append(life)
		l = lv.get("abobora", 0)
		if l > 0 and _ready_w("abobora", dt, [3.2, 2.7, 2.2][l - 1]):
			var tg: = nearest(pos, reach(400.0))
			var base: = (e_pos[tg] - pos).angle() if tg >= 0 else rng.randf() * TAU
			for s in [1, 1, 2][l - 1]:
				shoot(3, pos, Vector2.RIGHT.rotated(base + s * PI) * 250.0, 3.0, [30.0, 42.0, 58.0][l - 1], [24.0, 28.0, 32.0][l - 1])

	func spray_range() -> float:
		return [170.0, 200.0, 235.0][maxi(1, lv.get("regador", 1)) - 1]

	func _projectiles(dt: float) -> void :
		for i in p_pos.size():
			if p_life[i] <= 0.0:
				continue
			p_life[i] -= dt
			var k: = p_kind[i]
			if k == 1:
				var u: = 1.0 - p_life[i] / p_max[i]
				p_pos[i] = p_from[i].lerp(p_vel[i], minf(1.0, u))
				if p_life[i] <= 0.0:
					var c: = p_pos[i]
					var rr: = p_r[i]
					for j in near(c, rr + 50.0):
						if alive(j) and (e_pos[j] - c).length() < rr + K_R[e_kind[j]]:
							hurt(j, p_dmg[i], (e_pos[j] - c).normalized() * 200.0, "ovo")
					add_fx(c, 0.45, 1, rr)
				continue
			var p: = p_pos[i]
			var v: = p_vel[i]
			if k == 2:

				if (frame + i) % 6 == 0:
					var tg: = nearest(p, reach(420.0))
					p_from[i] = e_pos[tg] if tg >= 0 else Vector2.INF
				if p_from[i].x < 1e+20:
					var want: = (p_from[i] - p).angle()
					var a: = v.angle()
					var turn: = clampf(wrapf(want - a, - PI, PI), -5.0 * dt, 5.0 * dt)
					v = v.rotated(turn)
			elif k == 3:
				if p.x < ARENA.position.x + 30.0 or p.x > ARENA.end.x - 30.0:
					v.x = - v.x
				if p.y < ARENA.position.y + 30.0 or p.y > ARENA.end.y - 30.0:
					v.y = - v.y
			p += v * dt
			p_pos[i] = p
			p_vel[i] = v
			var r: = p_r[i]
			for j in near(p, r + 50.0):
				if not alive(j):
					continue
				var d: = e_pos[j] - p
				if d.length() < r + K_R[e_kind[j]]:
					if k == 3:
						if e_cd[j] <= 0.0:
							e_cd[j] = 0.4
							hurt(j, p_dmg[i], v.normalized() * 240.0, "abobora")
					else:
						hurt(j, p_dmg[i], v.normalized() * 90.0, "bodoque" if k == 0 else "espiga")
						p_life[i] = 0.0
						if fx_on:
							add_fx(p, 0.2, 2, 8.0)
						break

	func _fences(dt: float) -> void :
		if f_pos.is_empty():
			return
		var l: int = maxi(1, lv.get("cerca", 1))
		var dmg: float = [10.0, 14.0, 18.0][l - 1]
		for i in f_pos.size():
			f_life[i] -= dt
			if f_life[i] <= 0.0:
				continue
			var fp: = f_pos[i]
			for j in near(fp, 60.0):
				if not alive(j):
					continue
				var d: = e_pos[j] - fp
				var dl: = d.length()
				var rr: float = K_R[e_kind[j]] + 15.0
				if dl < rr:
					var n: = d / maxf(dl, 0.1) if dl > 0.1 else Vector2.RIGHT
					if not is_boss(e_kind[j]):
						e_pos[j] = fp + n * rr
					if e_cd[j] <= 0.0:
						e_cd[j] = 0.4
						hurt(j, dmg, n * 200.0, "cerca")
		if f_life[0] <= 0.0:
			f_pos.clear()
			f_life.clear()
			f_max.clear()

	func _contact(dt: float) -> void :
		for j in near(pos, 80.0):
			if not alive(j):
				continue
			var k: = e_kind[j]
			if (e_pos[j] - pos).length() < K_R[k] + PR:
				hp -= K_DPS[k] * dt * (1.0 - armor)
				hurt_t = 0.25

	func _gems(dt: float) -> void :
		var i: = 0
		while i < g_pos.size():
			var d: = pos - g_pos[i]
			var l: = d.length()
			if l < 24.0:
				xp += int(round(g_val[i] * pace * xp_k))
				var last: = g_pos.size() - 1
				g_pos[i] = g_pos[last]
				g_val[i] = g_val[last]
				g_fly[i] = g_fly[last]
				g_pos.resize(last)
				g_val.resize(last)
				g_fly.resize(last)
				continue
			if g_fly[i] == 1 or l < magnet:
				g_fly[i] = 1
				g_pos[i] += d / l * minf(l, (360.0 + speed) * dt)
			i += 1
		while xp >= xp_need(level):
			xp -= xp_need(level)
			level += 1
			queued += 1
			news.append("nivel")
		if choices.is_empty() and queued > 0:
			queued -= 1
			choices = roll_choices(lv, rng, forks_only)

	func choose(i: int) -> void :
		if i < 0 or i >= choices.size():
			return
		var id: String = choices[i]
		if id == "cura":
			hp = minf(max_hp, hp + 40.0)
		else:
			lv[id] = int(lv.get(id, 0)) + 1
			match id:
				"vida":
					max_hp += 25.0
					hp = minf(max_hp, hp + 35.0)
				"botas":
					speed *= 1.12
				"ima":
					magnet += 60.0
		choices = []
		if queued > 0:
			queued -= 1
			choices = roll_choices(lv, rng, forks_only)

	func _cleanup() -> void :
		var i: = e_pos.size() - 1
		while i >= 0:
			if e_hp[i] <= 0.0:
				var last: = e_pos.size() - 1
				if i != last:
					e_pos[i] = e_pos[last];e_kb[i] = e_kb[last];e_hp[i] = e_hp[last];e_max[i] = e_max[last]
					e_kind[i] = e_kind[last];e_t[i] = e_t[last];e_flash[i] = e_flash[last];e_cd[i] = e_cd[last]
					e_slow[i] = e_slow[last];e_cell[i] = e_cell[last];e_tgt[i] = e_tgt[last]
				e_pos.resize(last);e_kb.resize(last);e_hp.resize(last);e_max.resize(last);e_kind.resize(last)
				e_t.resize(last);e_flash.resize(last);e_cd.resize(last);e_slow.resize(last);e_cell.resize(last)
				e_tgt.resize(last)
			i -= 1
		i = p_pos.size() - 1
		while i >= 0:
			if p_life[i] <= 0.0 or (p_kind[i] == 0 and (p_pos[i] - pos).length_squared() > 1200.0 * 1200.0):
				var last: = p_pos.size() - 1
				if i != last:
					p_pos[i] = p_pos[last];p_vel[i] = p_vel[last];p_from[i] = p_from[last];p_kind[i] = p_kind[last]
					p_life[i] = p_life[last];p_max[i] = p_max[last];p_dmg[i] = p_dmg[last];p_r[i] = p_r[last]
				p_pos.resize(last);p_vel.resize(last);p_from.resize(last);p_kind.resize(last)
				p_life.resize(last);p_max.resize(last);p_dmg.resize(last);p_r.resize(last)
			i -= 1

	func _fx(dt: float) -> void :
		var i: = fx.size() - 1
		while i >= 0:
			fx[i][1] += dt
			if fx[i][1] >= fx[i][2]:
				fx.remove_at(i)
			i -= 1

	func count_kind(k: int) -> int:
		var n: = 0
		for i in e_kind.size():
			if e_kind[i] == k and e_hp[i] > 0.0:
				n += 1
		return n

	func boss_index() -> int:
		for i in e_kind.size():
			if is_boss(e_kind[i]) and e_hp[i] > 0.0:
				return i
		return -1



const INK: = Color(0.2, 0.1, 0.07)
const WHITE: = Color(1, 1, 1)
const DARK: = Color(0.03, 0.03, 0.1, 0.93)

const MAP_GRASS: = [Color(0.46, 0.73, 0.3), Color(0.76, 0.69, 0.33), Color(0.2, 0.3, 0.31)]
const MAP_SOIL: = [Color(0.6, 0.4, 0.23), Color(0.56, 0.42, 0.25), Color(0.31, 0.23, 0.29)]
const MAP_FURROW: = [Color(0.5, 0.32, 0.18), Color(0.47, 0.34, 0.2), Color(0.24, 0.17, 0.23)]
const MAP_WOOD: = [Color(0.72, 0.5, 0.28), Color(0.7, 0.52, 0.3), Color(0.44, 0.4, 0.46)]
const SOIL_TILE: = Vector2i(760, 640)
const SOIL_OFF: = Vector2(47.5, 40.0)
const GRASS_TILE: = Vector2i(440, 440)
const HUD_SZ: = Vector2(1280, 644)
const LOD_N: = 70

var sim: Sim
var night: = {}
var canvas: Control
var hud: Control
var ci: CanvasItem
var font: Font
var anim: = 0.0
var robot: = false
var time_scale: = 1.0
var cam: = Vector2.ZERO
var shake: = 0.0
var joy_on: = false
var joy_o: = Vector2.ZERO
var joy_p: = Vector2.ZERO
var banner: = ""
var banner_t: = 0.0
var end_t: = -1.0
var phase: = "intro"
var hot: = -1
var card_rects: Array = []
var sb_card: StyleBoxFlat
var sb_panel: StyleBoxFlat
var sb_slot: StyleBoxFlat
var sb_hot: StyleBoxFlat
var sb_new: StyleBoxFlat
var sb_top: = {}
var tex_soil: Texture2D
var tex_grass: Texture2D
var tex_dark: Texture2D
var tile_map: = 0
var intro: Control
var unit: = PackedVector2Array()
var drawn_simple: = 0
var new_medals: = 0


static func today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)



static func night_for(lvl: int, day: = -1) -> Dictionary:
	var defs: = levels()
	var n: Dictionary = defs[clampi(lvl, 1, defs.size()) - 1]
	if n.get("daily", false):
		return NT.daily(day if day >= 0 else today())
	return n


func hero_id() -> String:
	var rh: = String(run_hero().get("id", ""))
	if HEROES.has(rh):
		return rh
	var h: = equipped("heroi")
	return h if HEROES.has(h) and has_item(h) else "espantalho"


# Fase 6: nível do herói e equipamentos somam nos atributos (diferença para a base).
func _apply_hero_stats() -> void :
	var st6: Variant = run_hero().get("stats", {})
	if not st6 is Dictionary or (st6 as Dictionary).is_empty():
		return
	var h: Dictionary = HEROES[sim.hero]
	var d_hp: = float(st6.get("hp", h["hp"])) - float(h["hp"])
	sim.max_hp += d_hp
	sim.hp = sim.max_hp
	sim.speed += float(st6.get("speed", h["speed"])) - float(h["speed"])
	sim.magnet += float(st6.get("magnet", h["magnet"])) - float(h["magnet"])
	sim.armor = clampf(sim.armor + float(st6.get("armor", h["armor"])) - float(h["armor"]), 0.0, 0.7)
	sim.dodge = clampf(sim.dodge + float(st6.get("dodge", h["dodge"])) - float(h["dodge"]), 0.0, 0.6)


func perks() -> Array:
	var out: = []
	for id: String in PERKS:
		if has_item(id):
			out.append(id)
	return out


func build() -> void :
	night = night_for(cur_level())
	sim = Sim.new(int(night.get("seed", ctx.get("seed", 7))), 1.0)
	sim.setup(night, hero_id(), perks())
	_apply_hero_stats()
	font = L.font(800)
	for k in 20:
		unit.append(Vector2(cos(TAU * k / 20.0), sin(TAU * k / 20.0)))
	sb_card = Ui.sbox(Ui.PAPER, INK, 22, 4)
	sb_panel = Ui.sbox(Color(0.2, 0.12, 0.08, 0.82), INK, 14, 3)
	sb_slot = Ui.sbox(Color(1.0, 0.96, 0.84, 0.92), INK, 12, 3)
	sb_hot = Ui.sbox(Ui.GOLD, Ui.GOLD.darkened(0.3), 28, 0)
	sb_new = Ui.sbox(Ui.RED, Ui.RED.darkened(0.4), 12, 2)
	for id: String in UPG:
		var col: Color = UPG[id]["col"]
		sb_top[id] = Ui.sbox(col.lerp(WHITE, 0.45), col.darkened(0.35), 16, 3)
	tile_map = sim.map
	tex_soil = _render_tile(SOIL_TILE, _paint_soil_tile)
	tex_grass = _render_tile(GRASS_TILE, _paint_grass_tile)
	if sim.light_r > 0.0:
		tex_dark = _dark_tex()
	canvas = Control.new()
	canvas.name = "sob_world"
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.clip_contents = true
	canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	canvas.size = body.size
	canvas.draw.connect(_paint)
	canvas.gui_input.connect(_input_board)
	body.add_child(canvas)
	hud = add_layer(_paint_hud, true)
	hud.name = "sob_hud"
	_fit()
	if night.get("daily", false):
		set_title("Desafio do Dia")
	else:
		set_title("Noite %d: %s" % [int(night.get("night", 1)), night.get("name", "")])
	if ctx.get("preview", false):
		_start()
	else:
		_intro_card()
	set_process(true)



func _fit() -> void :
	var k: = maxf(body.scale.x, 0.001)
	var p: = - body.position / k
	var s: = size / k if size.x > 1.0 else body.size
	if size.x <= 1.0:
		p = Vector2.ZERO
	if canvas.position != p:
		canvas.position = p
	if canvas.size != s:
		canvas.size = s



func _render_tile(sz: Vector2i, paint: Callable) -> Texture2D:
	var vp: = SubViewport.new()
	vp.size = sz
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c: = Control.new()
	c.size = Vector2(sz)
	c.draw.connect( func() -> void : paint.call(c))
	vp.add_child(c)
	add_child(vp)
	return vp.get_texture()


func _dark_tex() -> Texture2D:
	var g: = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(DARK, 0.0), Color(DARK, 0.35), DARK])
	var gt: = GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 256
	gt.height = 256
	return gt



func _intro_card() -> void :
	phase = "intro"
	intro = PanelContainer.new()
	intro.name = "sob_intro"
	intro.add_theme_stylebox_override("panel", sb_card)
	intro.mouse_filter = Control.MOUSE_FILTER_STOP
	body.add_child(intro)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	intro.add_child(v)
	var daily: bool = night.get("daily", false)
	var t: = Ui.label("Desafio do Dia" if daily else "Noite %d: %s" % [int(night.get("night", 1)), night["name"]], 32, Ui.WOOD.darkened(0.35), 800)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub: = Ui.label(String(NT.MAP_NAMES[sim.map]) + (" · a mesma noite para todos, hoje" if daily else ""), 17, INK.lightened(0.3), 700)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	for line: Array in [[NT.goal_text(night), 24, INK], [String(NT.MOD_TEXT.get(sim.mod, "")), 19, Color(0.45, 0.2, 0.55)], 
			["Estrelas: vencer · acabar com metade da vida · " + NT.bonus_text(night), 16, Color(0.5, 0.36, 0.2)]]:
		if String(line[0]) == "":
			continue
		var l: = Ui.label(String(line[0]), int(line[1]), line[2], 800)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(560, 0)
		v.add_child(l)
	var ps: = perks()
	var names: = []
	for it: Dictionary in SHOP:
		if it["id"] in ps:
			names.append(it["name"])
	var extra: = ("  ·  " + ", ".join(names)) if not names.is_empty() else "  (mais heróis na Loja)"
	var hl: = Ui.label("Herói: %s%s" % [HEROES[sim.hero]["name"], extra], 17, Ui.GREEN.darkened(0.35), 800)
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hl.custom_minimum_size = Vector2(560, 0)
	v.add_child(hl)
	var at: = Ui.label("Almanaque de Pragas", 16, INK.lightened(0.25), 800)
	at.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(at)
	v.add_child(_almanac_strip())
	var go: = Ui.button("Jogar!", Ui.GREEN, 26)
	go.name = "btn_sob_play"
	go.custom_minimum_size = Vector2(220, 58)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(_start)
	v.add_child(go)
	intro.size = intro.get_combined_minimum_size()
	intro.position = ((HUD_SZ - intro.size) * 0.5).floor()



func _almanac_strip() -> Control:
	var alm: Dictionary = progress().get("meta", {}).get("alm", {})
	var strip: = Control.new()
	strip.name = "sob_almanaque"
	strip.custom_minimum_size = Vector2(560, 96)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var order: = [0, 1, 2, 3, 5, 6, 4, 7, 8]
	for j in order.size():
		var k: int = order[j]
		var n: = int(alm.get(str(k), 0))
		var ic: = Control.new()
		var sc: = 0.3 if is_boss(k) else 0.62
		ic.position = Vector2(j * 62.0, 0)
		ic.scale = Vector2(sc, sc)
		ic.size = Vector2(62, 56) / sc
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if n == 0:
			ic.modulate = Color(0, 0, 0, 0.35)
		ic.draw.connect( func() -> void :
			ci = ic
			_pest(k, Vector2(31, 34) / sc, 1.0, 0.0, Vector2.RIGHT, k, true))
		strip.add_child(ic)
	strip.draw.connect( func() -> void :
		ci = strip
		for j in order.size():
			var k: int = order[j]
			var n: = int(alm.get(str(k), 0))
			var cx: = j * 62.0 + 31.0
			_txt(str(n) if n > 0 else "?", cx, 76, 16, INK, 0, INK, 60)
			var m: = medals(k, n)
			for q in 3:
				_disc(Vector2(cx - 12 + q * 12, 88), 4.0, Color(1, 0.78, 0.15) if q < m else Color(0.8, 0.76, 0.68), 1.5))
	return strip


func _start() -> void :
	if phase == "play" or done:
		return
	phase = "play"
	if intro:
		intro.queue_free()
		intro = null
	match sim.goal:
		"derrote":
			_say("Derrote %d pragas!" % sim.goal_n)
		"proteja":
			_say("Proteja a plantação!")
		"chefe":
			_say("Prepare-se: o chefe vem aí!")
		_:
			_say("Aguente até amanhecer!")



func _process(d: float) -> void :
	if done:
		return
	anim += d
	banner_t = maxf(0.0, banner_t - d)
	shake = maxf(0.0, shake - d)
	_fit()
	sim.view = canvas.size * 0.5
	if end_t >= 0.0:
		end_t -= d
		if end_t < 0.0:
			_end()
		canvas.queue_redraw()
		return
	if phase == "play" and sim.choices.is_empty():
		if robot:
			sim.move = robot_dir(sim)
		elif joy_on:
			sim.move = ((joy_p - joy_o) / 60.0).limit_length(1.0)
		else:
			var k: = Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)), 
				int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
			sim.move = k.normalized()
		var left: = minf(d, 0.1) * time_scale
		while left > 0.0001 and sim.choices.is_empty() and not sim.over:
			var h: = minf(left, 1.0 / 30.0)
			sim.step(h)
			left -= h
		for n: String in sim.news:
			match n:
				"chefe":
					_say("%s chegou!" % NT.boss_name(sim.boss_kind))
				"chefe_caiu":
					if sim.goal != "chefe":
						_say("Chefe espantado!")
				"terremoto":
					shake = 0.45
		sim.news.clear()
		if sim.over:
			var res: = almanac_add(progress().get("meta", {}).get("alm", {}), sim.kills_by)
			new_medals = int(res[1])
			var msg: = ""
			if sim.won:
				msg = ("%s derrotad%s!" % [K_NAME[sim.boss_kind], "a" if sim.boss_kind == 8 else "o"]) if sim.goal == "chefe" else "Amanheceu! Noite vencida!"
			else:
				msg = String({"tempo": "Acabou o tempo!", "plantacao": "Comeram a plantação!"}.get(sim.why, "O %s caiu!" % HEROES[sim.hero]["name"]))
			_say(msg)
			end_t = 1.8
	cam = sim.pos
	var half: = canvas.size * 0.5
	cam.x = clampf(cam.x, ARENA.position.x - 90.0 + half.x, ARENA.end.x + 90.0 - half.x) if half.x * 2.0 < ARENA.size.x + 180.0 else 0.0
	cam.y = clampf(cam.y, ARENA.position.y - 90.0 + half.y, ARENA.end.y + 90.0 - half.y) if half.y * 2.0 < ARENA.size.y + 180.0 else 0.0
	if shake > 0.0:
		cam += Vector2(sin(anim * 61.0), cos(anim * 47.0)) * shake * 14.0
	canvas.queue_redraw()


func _say(s: String) -> void :
	banner = s
	banner_t = 2.4


func _end() -> void :
	var stars: = sim.stars(night)
	var rw: = rewards_for(sim.kills, sim.clock, sim.won, sim.map, sim.goal == "chefe")
	var sc: = score_for(sim.kills, sim.clock, sim.won, stars)
	var meta: Dictionary = progress().get("meta", {})
	var res: = almanac_add(meta.get("alm", {}), sim.kills_by)
	var pm: = {"alm": res[0]}
	var bonus: = int(res[1])
	if night.get("daily", false):
		var dm: Dictionary = meta.get("daily", {})
		var day: = int(night.get("day", 0))
		var won_before: = int(dm.get("won_day", -1)) == day
		var best: = int(dm.get("best", 0)) if int(dm.get("day", -1)) == day else 0
		if sim.won and not won_before:
			bonus += 3
		pm["daily"] = {"day": day, "best": maxi(best, sc), "won_day": day if (sim.won or won_before) else int(dm.get("won_day", -1))}
	if ctx.get("preview", false):
		pm = {}
		bonus = 0
	finish(sim.won, rw, sc, {"stars": stars, "tickets": bonus, "progress_meta": pm})


func pick(i: int) -> void :
	if sim.choices.is_empty():
		return
	sim.choose(i)
	hot = -1
	sim.add_fx(sim.pos, 0.6, 3, 70.0)
	canvas.queue_redraw()


func _input_board(ev: InputEvent) -> void :
	if done or robot or phase != "play":
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if not sim.choices.is_empty():
			if ev.pressed:
				var hp_: Vector2 = ev.position + canvas.position
				for i in card_rects.size():
					if (card_rects[i] as Rect2).has_point(hp_):
						pick(i)
						return
			return
		joy_on = ev.pressed
		joy_o = ev.position
		joy_p = ev.position
		if not ev.pressed:
			sim.move = Vector2.ZERO
	elif ev is InputEventMouseMotion and joy_on:
		joy_p = ev.position
		if (joy_p - joy_o).length() > 90.0:
			joy_o = joy_p - (joy_p - joy_o).normalized() * 90.0


func autoplay() -> void :
	robot = true
	sim.pace = PREVIEW_PACE if ctx.get("preview", false) else DEMO_PACE
	await wait(0.4)
	if phase == "intro":
		await wait(0.9)
		_start()
	while not done:
		await get_tree().process_frame
		if done:
			break
		if not sim.choices.is_empty() and end_t < 0.0:
			await wait(0.35)
			hot = robot_pick(sim)
			await wait(0.3)
			pick(hot)



func _w2s(p: Vector2) -> Vector2:
	return p - cam + canvas.size * 0.5


func _txt(s: String, cx: float, y: float, sz: int, col: Color, outline: = 0, ocol: = INK, w: = 900.0) -> void :
	var p: = Vector2(cx - w * 0.5, y)
	if outline > 0:
		ci.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_CENTER, w, sz, outline, ocol)
	ci.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_CENTER, w, sz, col)



func _ell(c: Vector2, rx: float, ry: float, col: Color, line: = 0.0) -> void :
	var pts: = PackedVector2Array()
	pts.resize(unit.size())
	for k in unit.size():
		pts[k] = c + Vector2(unit[k].x * rx, unit[k].y * ry)
	ci.draw_colored_polygon(pts, col)
	if line > 0.0:
		pts.append(pts[0])
		ci.draw_polyline(pts, INK, line, true)


func _disc(c: Vector2, r: float, col: Color, line: = 2.5) -> void :
	ci.draw_circle(c, r, col)
	if line > 0.0:
		ci.draw_arc(c, r, 0.0, TAU, 24, INK, line, true)


func _eye(c: Vector2, r: float, look: Vector2) -> void :
	ci.draw_circle(c, r, WHITE)
	ci.draw_arc(c, r, 0.0, TAU, 16, INK, maxf(1.5, r * 0.28), true)
	ci.draw_circle(c + look * r * 0.4, r * 0.5, INK)
	ci.draw_circle(c + look * r * 0.4 + Vector2( - r * 0.18, - r * 0.2), r * 0.16, WHITE)


static func _hash(x: int, y: int) -> int:
	var h: = (x * 73856093) ^ (y * 19349663)
	return absi(h) % 1000


func _tint(c: Color, fl: float) -> Color:
	return c.lerp(WHITE, fl * 0.8) if fl > 0.0 else c


func _post(p: Vector2, wood: Color) -> void :
	var r: = Rect2(p + Vector2(-6, -24), Vector2(12, 34))
	ci.draw_rect(r.grow(2.5), INK)
	ci.draw_rect(r, wood)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-8.5, -24), p + Vector2(0, -33), p + Vector2(8.5, -24)]), INK)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -24), p + Vector2(0, -30), p + Vector2(6, -24)]), wood.lightened(0.15))



func _paint_soil_tile(c: Control) -> void :
	ci = c
	var m: = tile_map
	var w: = float(SOIL_TILE.x)
	ci.draw_rect(Rect2(Vector2.ZERO, Vector2(SOIL_TILE)), MAP_SOIL[m])
	for row in 8:
		var y: = 40.0 + row * 80.0
		ci.draw_rect(Rect2(0, y - 14.0, w, 28.0), MAP_FURROW[m])
		ci.draw_rect(Rect2(0, y + 10.0, w, 4.0), (MAP_SOIL[m] as Color).lightened(0.12))
	for row in 8:
		for col in 8:
			var h: = _hash(col + m * 13, row + m * 7)
			if h % 5 == 0:
				continue
			var s: = Vector2(47.5 + col * 95.0 + (h % 20) - 10.0, 40.0 + row * 80.0)
			match m:
				0:
					if h % 3 == 0:
						_disc(s + Vector2(0, -4), 9.0, Color(0.55, 0.82, 0.35), 2.0)
						ci.draw_arc(s + Vector2(0, -4), 5.0, 0.4, 2.6, 8, Color(0.36, 0.6, 0.22), 2.0)
					else:
						var lc: = Color(0.3, 0.66, 0.24)
						ci.draw_line(s, s + Vector2(-7, -12), lc, 4.0)
						ci.draw_line(s, s + Vector2(0, -15), lc, 4.0)
						ci.draw_line(s, s + Vector2(7, -12), lc, 4.0)
						ci.draw_circle(s + Vector2(0, 2), 4.0, Color(0.98, 0.55, 0.15))
				1:

					var g: = Color(0.34, 0.62, 0.2)
					ci.draw_line(s + Vector2(0, 4), s + Vector2(0, -34), INK, 6.0)
					ci.draw_line(s + Vector2(0, 4), s + Vector2(0, -33), g, 3.5)
					for k in 3:
						var y: = -6.0 - k * 9.0
						var sx: = -1.0 if (k + h) % 2 == 0 else 1.0
						ci.draw_polyline(PackedVector2Array([s + Vector2(0, y), s + Vector2(sx * 10, y - 6), s + Vector2(sx * 18, y + 1)]), INK, 5.0)
						ci.draw_polyline(PackedVector2Array([s + Vector2(0, y), s + Vector2(sx * 10, y - 6), s + Vector2(sx * 17, y + 1)]), g.lightened(0.1), 2.5)
					if h % 2 == 0:
						var cob: = s + Vector2(5, -18)
						_ell(cob, 4.5, 8.0, Color(1.0, 0.84, 0.25), 2.0)
					ci.draw_line(s + Vector2(0, -34), s + Vector2(-4, -40), Color(0.95, 0.85, 0.5), 2.0)
					ci.draw_line(s + Vector2(0, -34), s + Vector2(4, -41), Color(0.95, 0.85, 0.5), 2.0)
				2:
					if h % 3 == 0:

						var o: = Color(0.95, 0.5, 0.12)
						_ell(s + Vector2(0, -6), 12.0, 9.0, o, 2.5)
						ci.draw_arc(s + Vector2(0, -6), 6.0, -1.2, 1.2, 6, o.darkened(0.3), 2.0)
						ci.draw_arc(s + Vector2(0, -6), 6.0, PI - 1.2, PI + 1.2, 6, o.darkened(0.3), 2.0)
						ci.draw_line(s + Vector2(0, -14), s + Vector2(3, -20), Color(0.3, 0.45, 0.2), 3.5)
					else:

						var g: = Color(0.3, 0.48, 0.26)
						ci.draw_arc(s + Vector2(-6, -4), 8.0, PI, TAU, 8, g, 3.0)
						ci.draw_arc(s + Vector2(8, -4), 6.0, 0.0, PI, 8, g, 3.0)
						_disc(s + Vector2(-12, -6), 4.0, g.lightened(0.15), 1.5)
						_disc(s + Vector2(13, -2), 3.5, g.lightened(0.15), 1.5)


func _paint_grass_tile(c: Control) -> void :
	ci = c
	var m: = tile_map
	var base: Color = MAP_GRASS[m]
	ci.draw_rect(Rect2(Vector2.ZERO, Vector2(GRASS_TILE)), base)
	for gy in 4:
		for gx in 4:
			var h: = _hash(gx + 40 + m * 5, gy + 80)
			var s: = Vector2(gx * 110 + 20 + h % 70, gy * 110 + 25 + (h / 7) % 70)
			var col: = base.darkened(0.2)
			ci.draw_line(s, s + Vector2(-6, -12), col, 3.0)
			ci.draw_line(s, s + Vector2(0, -15), col, 3.0)
			ci.draw_line(s, s + Vector2(6, -11), col, 3.0)
			if m == 1:
				ci.draw_line(s + Vector2(12, 4), s + Vector2(14, -14), base.darkened(0.3), 2.5)
				_ell(s + Vector2(14, -16), 2.5, 5.0, Color(0.95, 0.8, 0.35))
			if h % 9 == 0:
				var fc: Color = [Color(1, 0.95, 0.5), Color(0.92, 0.3, 0.25), Color(0.65, 0.5, 0.9)][m]
				_disc(s + Vector2(0, -16), 4.0, fc, 1.5)
			if m == 2 and h % 4 == 1:

				var p: = s + Vector2(24, -4)
				ci.draw_line(p + Vector2(0, 6), p + Vector2(1, -14), INK, 6.0)
				ci.draw_line(p + Vector2(-6, -7), p + Vector2(7, -8), INK, 6.0)
				ci.draw_line(p + Vector2(0, 5), p + Vector2(1, -13), Color(0.55, 0.52, 0.56), 3.0)
				ci.draw_line(p + Vector2(-5, -7), p + Vector2(6, -8), Color(0.55, 0.52, 0.56), 3.0)



func _paint() -> void :
	ci = canvas
	var sz: = canvas.size
	var view: = Rect2(cam - sz * 0.5, sz)
	var vg: = view.grow(60.0)
	_ground(view)
	_props(view)
	if sim.crop_on:
		_crop_patch(_w2s(sim.crop_pos))
	_fence_ring()
	_gems(vg)
	var lit: = sim.light_r + 60.0

	for i in sim.e_pos.size():
		var k: int = sim.e_kind[i]
		if (k == 3 and sim.e_t[i] < 0.0) and vg.has_point(sim.e_pos[i]):
			_mound(_w2s(sim.e_pos[i]), sim.e_t[i])
		elif k == 7 and fmod(sim.e_t[i], 7.0) < 3.8:
			_big_mound(_w2s(sim.e_pos[i]), fmod(sim.e_t[i], 7.0))
	_spray()
	var n_vis: = 0
	for i in sim.e_pos.size():
		if vg.has_point(sim.e_pos[i]):
			n_vis += 1
	var lod: = n_vis > LOD_N
	drawn_simple = 0
	for i in sim.e_pos.size():
		var p: Vector2 = sim.e_pos[i]
		var k: int = sim.e_kind[i]
		if not vg.has_point(p) or (k == 3 and sim.e_t[i] < 0.0) or (k == 7 and fmod(sim.e_t[i], 7.0) < 3.8):
			continue
		var dl: = (p - sim.pos).length()
		if sim.light_r > 0.0 and dl > lit and not is_boss(k):
			continue
		var fl: float = sim.e_flash[i] / 0.12
		if lod and dl > 300.0 and not is_boss(k):
			_pest_simple(k, _w2s(p), fl)
			drawn_simple += 1
			continue
		var look: = (sim.pos - p).normalized()
		_pest(k, _w2s(p), sim.e_t[i], fl, look, i, false, sim.alive(i) or k != 6, sim.e_hp[i] < sim.e_max[i] * 0.5)
	_seeds(vg)
	_hero(_w2s(sim.pos))
	_forks()
	_shots(vg)
	_effects()
	if sim.map == 2:
		_fog()
	if sim.light_r > 0.0:
		_darkness()
	_boss_arrows(view)


func _ground(view: Rect2) -> void :
	var sz: = canvas.size
	ci.draw_rect(Rect2(Vector2.ZERO, sz), MAP_GRASS[sim.map])
	ci.draw_texture_rect_region(tex_grass, Rect2(Vector2.ZERO, sz), Rect2(view.position, sz))
	var a: = ARENA.intersection(view)
	if a.size.x <= 0.0 or a.size.y <= 0.0:
		return
	ci.draw_texture_rect_region(tex_soil, Rect2(_w2s(a.position), a.size), Rect2(a.position + SOIL_OFF, a.size))



func _props(view: Rect2) -> void :
	var cell: = 300.0
	var x0: = int(floorf(view.position.x / cell)) - 1
	var y0: = int(floorf(view.position.y / cell)) - 1
	var x1: = int(floorf(view.end.x / cell)) + 1
	var y1: = int(floorf(view.end.y / cell)) + 1
	var out: = ARENA.grow(90.0)
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var h: = _hash(cx + 31, cy + 57)
			if h % 3 == 0:
				continue
			var p: = Vector2(cx * cell + 60 + h % 180, cy * cell + 60 + (h / 7) % 180)
			if out.has_point(p) or not view.grow(120.0).has_point(p):
				continue
			var s: = _w2s(p)
			var alt: = (h / 3) % 2 == 0
			match sim.map:
				0:
					if alt:
						_ell(s + Vector2(0, 36), 40, 12, Color(0, 0, 0, 0.18))
						ci.draw_rect(Rect2(s + Vector2(-9, 0), Vector2(18, 38)).grow(2.5), INK)
						ci.draw_rect(Rect2(s + Vector2(-9, 0), Vector2(18, 38)), Color(0.5, 0.32, 0.18))
						for q: Vector2 in [Vector2(-22, -14), Vector2(22, -14), Vector2(0, -34)]:
							_disc(s + q, 28.0, Color(0.3, 0.6, 0.24), 3.0)
						_disc(s + Vector2(0, -12), 26.0, Color(0.36, 0.68, 0.28), 0.0)
						for q: Vector2 in [Vector2(-12, -24), Vector2(14, -6), Vector2(4, -40)]:
							_disc(s + q, 4.5, Color(0.92, 0.25, 0.22), 1.5)
					else:
						_disc(s + Vector2(-14, 0), 18.0, Color(0.32, 0.62, 0.26), 2.5)
						_disc(s + Vector2(12, 2), 16.0, Color(0.32, 0.62, 0.26), 2.5)
						_disc(s + Vector2(0, -10), 18.0, Color(0.38, 0.7, 0.3), 2.5)
				1:
					if alt:

						_ell(s + Vector2(0, 26), 38, 10, Color(0, 0, 0, 0.18))
						_ell(s, 36.0, 28.0, Color(0.95, 0.8, 0.38), 3.0)
						for q in 3:
							ci.draw_arc(s + Vector2(8, 0), 8.0 + q * 8.0, 0.0, TAU, 18, Color(0.82, 0.64, 0.25), 2.0)
					else:

						for q in 3:
							var b: = s + Vector2(-22 + q * 22, (q % 2) * 8.0)
							ci.draw_line(b, b + Vector2(0, 34), Color(0.3, 0.55, 0.2), 4.0)
							for pt in 8:
								var a: = TAU * pt / 8.0
								_ell(b + Vector2(cos(a), sin(a)) * 10.0, 6.0, 6.0, Color(1, 0.8, 0.15), 1.5)
							_disc(b, 7.0, Color(0.45, 0.28, 0.12), 2.0)
				2:
					if alt:

						_ell(s + Vector2(0, 30), 30, 8, Color(0, 0, 0, 0.25))
						var stone: = Color(0.55, 0.55, 0.62)
						ci.draw_rect(Rect2(s + Vector2(-20, -10), Vector2(40, 40)).grow(3.0), INK)
						_disc(s + Vector2(0, -10), 23.0, INK, 0.0)
						ci.draw_rect(Rect2(s + Vector2(-20, -10), Vector2(40, 40)), stone)
						_disc(s + Vector2(0, -10), 20.0, stone, 0.0)
						_txt("RIP", s.x, s.y + 6, 16, stone.darkened(0.45), 0, INK, 60)
						ci.draw_line(s + Vector2(-14, 22), s + Vector2(14, 22), stone.darkened(0.25), 3.0)
					else:

						var br: = Color(0.3, 0.22, 0.24)
						ci.draw_polyline(PackedVector2Array([s + Vector2(0, 40), s + Vector2(-4, 0), s + Vector2(6, -30), s + Vector2(2, -54)]), INK, 12.0)
						ci.draw_polyline(PackedVector2Array([s + Vector2(0, 40), s + Vector2(-4, 0), s + Vector2(6, -30), s + Vector2(2, -54)]), br, 7.0)
						ci.draw_polyline(PackedVector2Array([s + Vector2(-3, -6), s + Vector2(-26, -24), s + Vector2(-30, -40)]), br, 5.0)
						ci.draw_polyline(PackedVector2Array([s + Vector2(4, -26), s + Vector2(24, -36), s + Vector2(34, -32)]), br, 5.0)
						_disc(s + Vector2(-30, -42), 5.0, Color(0.95, 0.5, 0.12), 1.5)


func _fog() -> void :
	var sz: = canvas.size
	for k in 6:
		var x: = fposmod(k * 260.0 + anim * (14.0 + k * 3.0) - cam.x * 0.3, sz.x + 400.0) - 200.0
		var y: = fposmod(k * 157.0 - cam.y * 0.3, sz.y + 200.0) - 100.0
		_ell(Vector2(x, y), 170.0 + k * 12.0, 46.0, Color(0.75, 0.8, 1.0, 0.07))


func _darkness() -> void :
	var c: = _w2s(sim.pos)
	var r: = sim.light_r + sin(anim * 7.0) * 4.0
	var rect: = Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
	var sz: = canvas.size
	ci.draw_texture_rect(tex_dark, rect, false)
	ci.draw_rect(Rect2(0, 0, sz.x, maxf(0.0, rect.position.y)), DARK)
	ci.draw_rect(Rect2(0, rect.end.y, sz.x, maxf(0.0, sz.y - rect.end.y)), DARK)
	ci.draw_rect(Rect2(0, rect.position.y, maxf(0.0, rect.position.x), rect.size.y), DARK)
	ci.draw_rect(Rect2(rect.end.x, rect.position.y, maxf(0.0, sz.x - rect.end.x), rect.size.y), DARK)

	for k in 10:
		var p: = Vector2(fposmod(k * 397.0 + sin(anim * 0.7 + k) * 60.0 - cam.x * 0.5, sz.x), fposmod(k * 233.0 + cos(anim * 0.9 + k) * 40.0 - cam.y * 0.5, sz.y))
		var a: = 0.5 + 0.5 * sin(anim * 3.0 + k * 1.7)
		ci.draw_circle(p, 6.0, Color(1, 0.95, 0.4, 0.18 * a))
		ci.draw_circle(p, 2.5, Color(1, 0.95, 0.5, 0.9 * a))


func _fence_ring() -> void :

	var r: = ARENA
	var sz: = canvas.size
	var wood: Color = MAP_WOOD[sim.map]
	var edges: = [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.position.x, r.end.y), r.end], 
		[r.position, Vector2(r.position.x, r.end.y)], [Vector2(r.end.x, r.position.y), r.end]]
	for e: Array in edges:
		var a: = _w2s(e[0])
		var b: = _w2s(e[1])
		if a.x == b.x and (a.x < -20 or a.x > sz.x + 20):
			continue
		if a.y == b.y and (a.y < -40 or a.y > sz.y + 40):
			continue
		var c0: = a.clamp(Vector2(-20, -40), sz + Vector2(20, 40))
		var c1: = b.clamp(Vector2(-20, -40), sz + Vector2(20, 40))
		ci.draw_line(c0 + Vector2(0, -10), c1 + Vector2(0, -10), INK, 9.0)
		ci.draw_line(c0 + Vector2(0, -10), c1 + Vector2(0, -10), wood, 5.0)
		ci.draw_line(c0 + Vector2(0, 4), c1 + Vector2(0, 4), INK, 9.0)
		ci.draw_line(c0 + Vector2(0, 4), c1 + Vector2(0, 4), wood, 5.0)
		var ln: = (c1 - c0).length()
		var dir: = (c1 - c0) / maxf(ln, 1.0)
		var off: = fposmod( - (_w2s(Vector2.ZERO) - c0).dot(dir), 70.0)
		var s: = off
		while s <= ln:
			_post(c0 + dir * s, wood)
			s += 70.0



func _crop_patch(s: Vector2) -> void :
	var m: = sim.map
	_ell(s + Vector2(0, 8), 64, 36, Color(0, 0, 0, 0.2))
	_ell(s + Vector2(0, 4), 60, 32, (MAP_FURROW[m] as Color).darkened(0.15), 3.0)
	var hurt: = sim.crop_hurt > 0.0 and fmod(anim, 0.14) < 0.07
	var spots: = [Vector2(-30, -2), Vector2(0, -10), Vector2(30, -2), Vector2(-15, 14), Vector2(16, 14)]
	var left: = ceili(5.0 * sim.crop_hp / sim.crop_max)
	for q in spots.size():
		var p: Vector2 = s + spots[q]
		if q >= left:
			_ell(p + Vector2(0, 4), 8, 4, INK.lightened(0.2))
			continue
		match m:
			0:
				_disc(p, 12.0, Color(0.55, 0.85, 0.35) if not hurt else Color(1, 0.6, 0.55), 2.5)
				ci.draw_arc(p, 7.0, 0.3, 2.8, 8, Color(0.35, 0.62, 0.22), 2.5)
				ci.draw_arc(p, 4.0, 3.4, 5.9, 8, Color(0.35, 0.62, 0.22), 2.0)
			1:
				ci.draw_line(p + Vector2(0, 6), p + Vector2(0, -26), INK, 6.0)
				ci.draw_line(p + Vector2(0, 6), p + Vector2(0, -25), Color(0.34, 0.62, 0.2), 3.5)
				_ell(p + Vector2(6, -12), 5.0, 10.0, Color(1.0, 0.84, 0.25) if not hurt else Color(1, 0.6, 0.55), 2.0)
			2:
				_ell(p, 14.0, 11.0, Color(0.96, 0.52, 0.12) if not hurt else Color(1, 0.6, 0.55), 2.5)
				ci.draw_line(p + Vector2(0, -10), p + Vector2(3, -17), Color(0.3, 0.45, 0.2), 4.0)

	var sign: = s + Vector2(58, -22)
	ci.draw_line(sign, sign + Vector2(0, 30), INK, 5.0)
	ci.draw_rect(Rect2(sign + Vector2(-20, -16), Vector2(40, 20)).grow(2.0), INK)
	ci.draw_rect(Rect2(sign + Vector2(-20, -16), Vector2(40, 20)), Color(0.95, 0.85, 0.6))
	_heart(sign + Vector2(0, -6), 0.42)


func _gems(view: Rect2) -> void :
	for i in sim.g_pos.size():
		var p: Vector2 = sim.g_pos[i]
		if not view.has_point(p):
			continue
		var s: = _w2s(p)
		var v: int = sim.g_val[i]
		var bob: = sin(anim * 5.0 + i) * 2.0
		if v >= 5:
			_cob(s + Vector2(0, bob), 0.6, 1.0)
		else:
			var r: = 5.0 if v < 3 else 7.0
			var col: = Color(1.0, 0.84, 0.2) if v < 3 else Color(1.0, 0.6, 0.15)
			ci.draw_colored_polygon(PackedVector2Array([s + Vector2( - r - 2.5, bob - 1), s + Vector2(0, bob - r * 1.6 - 3), s + Vector2(r + 2.5, bob - 1), s + Vector2(0, bob + r + 2.5)]), INK)
			ci.draw_colored_polygon(PackedVector2Array([s + Vector2( - r, bob - 1), s + Vector2(0, bob - r * 1.6), s + Vector2(r, bob - 1), s + Vector2(0, bob + r)]), col)
			ci.draw_circle(s + Vector2( - r * 0.3, bob - r * 0.5), r * 0.28, Color(1, 1, 0.85))


func _cob(s: Vector2, scale: float, alpha: float, ang: = -0.6) -> void :
	ci.draw_set_transform(s, ang, Vector2(scale, scale))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-14, 0), Vector2(-26, -10), Vector2(-20, 0), Vector2(-26, 10)]), Color(0.36, 0.66, 0.24, alpha))
	_ell(Vector2.ZERO, 17, 8, Color(1.0, 0.82, 0.22, alpha), 2.5)
	for k in 4:
		ci.draw_circle(Vector2(-8 + k * 5.5, -2.5), 1.8, Color(0.9, 0.6, 0.1, alpha))
		ci.draw_circle(Vector2(-5.5 + k * 5.5, 2.5), 1.8, Color(0.9, 0.6, 0.1, alpha))
	ci.draw_set_transform(Vector2.ZERO)


func _mound(s: Vector2, et: float) -> void :
	var shake_: = sin(anim * 40.0) * (2.0 if et > -0.5 else 0.6)
	var dirt: = Color(0.45, 0.3, 0.17)
	_ell(s + Vector2(shake_, 4), 22, 11, dirt, 2.5)
	_ell(s + Vector2(shake_, 0), 14, 7, dirt.lightened(0.12))
	for k in 3:
		var a: = k * 2.1 + 0.4
		ci.draw_line(s + Vector2(cos(a), sin(a) * 0.5) * 6.0, s + Vector2(cos(a), sin(a) * 0.5) * 16.0, INK, 2.0)
	if et > -0.4:
		ci.draw_circle(s + Vector2(rng.randf_range(-10, 10), -8 - rng.randf() * 10), 3.0, dirt)



func _big_mound(s: Vector2, ph: float) -> void :
	var dirt: = Color(0.45, 0.3, 0.17)
	if ph >= 2.6:
		var u: = clampf((ph - 2.6) / 1.2, 0.0, 1.0)
		ci.draw_circle(s, 120.0, Color(0.95, 0.2, 0.15, 0.12 + 0.12 * u))
		ci.draw_arc(s, 120.0, 0.0, TAU, 40, Color(1, 0.25, 0.2, 0.5 + 0.5 * float(fmod(anim, 0.2) < 0.1)), 5.0, true)
		ci.draw_arc(s, 120.0 * u, 0.0, TAU, 40, Color(1, 0.4, 0.3, 0.6), 3.0, true)
	var sh: = sin(anim * 50.0) * 3.0
	_ell(s + Vector2(sh, 8), 54, 24, dirt, 3.0)
	_ell(s + Vector2(sh, 0), 36, 15, dirt.lightened(0.12))
	for k in 5:
		var a: = k * 1.3 + anim * 2.0
		ci.draw_circle(s + Vector2(cos(a) * 40.0, -10.0 - absf(sin(anim * 9.0 + k)) * 22.0), 5.0, dirt.lightened(0.05))

	_ell(s + Vector2(sh, -8), 20, 10, Color(1.0, 0.82, 0.15), 2.5)



func _pest(k: int, s: Vector2, et: float, fl: float, look: Vector2, i: int, icon: = false, solid: = true, half: = false) -> void :
	var flip: = -1.0 if look.x < 0.0 else 1.0
	match k:
		0:
			_ell(s + Vector2(0, 18), 13, 5, Color(0, 0, 0, 0.18))
			_crow(s + Vector2(0, sin(et * 6.0) * 3.0), 1.0, flip, et, fl, look, false)
		1:
			_caterpillar(s, look, et, fl)
		2:
			_hopper(s, flip, et, fl, look)
		3:
			_mole(s, maxf(et, 0.31) if icon else et, fl, look)
		4:
			var ph: = fmod(et, 5.0)
			_ell(s + Vector2(0, 50), 40, 13, Color(0, 0, 0, 0.22))
			if not icon and ph > 3.2 and ph < 4.0 and fmod(anim, 0.2) < 0.1:
				ci.draw_arc(s, 62.0, 0.0, TAU, 32, Color(1, 0.2, 0.15, 0.9), 5.0, true)
			_crow(s + Vector2(0, sin(et * 3.0) * 4.0), 2.6, flip, et, fl, look, true)
		5:
			_rat(s, flip, et, fl, look)
		6:
			_ghost(s, et, fl, look, solid)
		7:
			_giant_mole(s, 4.5 if icon else fmod(et, 7.0), fl, look)
		8:
			_pumpkin_boss(s, et, fl, i, half)



func _pest_simple(k: int, s: Vector2, fl: float) -> void :
	var col: Color = [Color(0.17, 0.16, 0.24), Color(0.52, 0.8, 0.26), Color(0.66, 0.86, 0.3), Color(0.5, 0.36, 0.3), Color.BLACK, 
		Color(0.6, 0.6, 0.66), Color(0.94, 0.96, 1.0)][mini(k, 6)]
	var r: float = K_R[k] * 0.75
	_disc(s, r, _tint(col, fl), 2.5)
	ci.draw_circle(s + Vector2( - r * 0.35, - r * 0.25), r * 0.3, WHITE)
	ci.draw_circle(s + Vector2(r * 0.35, - r * 0.25), r * 0.3, WHITE)
	ci.draw_circle(s + Vector2( - r * 0.3, - r * 0.2), r * 0.15, INK)
	ci.draw_circle(s + Vector2(r * 0.4, - r * 0.2), r * 0.15, INK)


func _crow(s: Vector2, sc: float, flip: float, et: float, fl: float, look: Vector2, king: bool) -> void :
	ci.draw_set_transform(s, 0.0, Vector2(sc * flip, sc))
	var bodyc: = _tint(Color(0.17, 0.16, 0.24) if not king else Color(0.3, 0.16, 0.38), fl)
	var flap: = sin(et * (16.0 if not king else 8.0))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-2, -4), Vector2(-14, -16 - flap * 10), Vector2(6, -6)]), INK)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-1, -5), Vector2(-12, -14 - flap * 9), Vector2(5, -6)]), bodyc.lightened(0.15))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(-24, -4), Vector2(-22, 6), Vector2(-12, 5)]), INK)
	if king:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-6, -8), Vector2(-22, 12), Vector2(4, 12)]), _tint(Color(0.85, 0.2, 0.2), fl))
	ci.draw_circle(Vector2.ZERO, 14.5, INK)
	ci.draw_set_transform(s, 0.0, Vector2(sc * flip, sc * 0.82))
	ci.draw_circle(Vector2.ZERO, 12.5, bodyc)
	ci.draw_set_transform(s, 0.0, Vector2(sc * flip, sc))
	ci.draw_circle(Vector2(2, 4), 6.0, bodyc.lightened(0.18))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-4, 0), Vector2(-10, -12 + flap * 10), Vector2(8, -2)]), INK)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-3, -1), Vector2(-8, -10 + flap * 9), Vector2(6, -2)]), bodyc.lightened(0.08))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(10, -3), Vector2(24, 1), Vector2(10, 6)]), INK)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(11, -1), Vector2(21, 1.5), Vector2(11, 4)]), Color(1.0, 0.62, 0.12))
	var lk: = Vector2(look.x * flip, look.y)
	_eye(Vector2(4, -9), 6.0, lk)
	_eye(Vector2(11, -8), 5.0, lk)
	ci.draw_line(Vector2(-3, 12), Vector2(-4, 17), Color(1.0, 0.62, 0.12), 2.5)
	ci.draw_line(Vector2(3, 12), Vector2(4, 17), Color(1.0, 0.62, 0.12), 2.5)
	if king:
		var gold: = Color(1.0, 0.8, 0.15)
		var cr: = PackedVector2Array([Vector2(-9, -12), Vector2(-10, -24), Vector2(-5, -18), Vector2(0, -27), Vector2(5, -18), Vector2(10, -24), Vector2(9, -12)])
		ci.draw_colored_polygon(cr, gold)
		cr.append(cr[0])
		ci.draw_polyline(cr, INK, 1.5, true)
		ci.draw_circle(Vector2(0, -16), 1.8, Color(0.9, 0.2, 0.3))
	ci.draw_set_transform(Vector2.ZERO)


func _caterpillar(s: Vector2, look: Vector2, et: float, fl: float) -> void :
	var back: = - look
	var side: = Vector2( - back.y, back.x)
	var col: = _tint(Color(0.52, 0.8, 0.26), fl)
	_ell(s + Vector2(0, 14) + back * 18, 32, 9, Color(0, 0, 0, 0.16))
	for k in range(4, 0, -1):
		var p: = s + back * k * 12.0 + side * sin(et * 6.0 - k * 0.9) * 4.0
		_disc(p, 11.0 - k * 0.6, col if k % 2 == 0 else col.darkened(0.08), 2.5)
		ci.draw_circle(p + Vector2(0, -3), 2.5, Color(1, 0.9, 0.3))
	var h: = s + Vector2(0, sin(et * 6.0) * 1.5)
	ci.draw_line(h + Vector2(-5, -10), h + Vector2(-9, -22), INK, 2.5)
	ci.draw_line(h + Vector2(5, -10), h + Vector2(9, -22), INK, 2.5)
	ci.draw_circle(h + Vector2(-9, -22), 3.5, Color(0.95, 0.35, 0.4))
	ci.draw_circle(h + Vector2(9, -22), 3.5, Color(0.95, 0.35, 0.4))
	_disc(h, 13.0, col, 2.5)
	_eye(h + Vector2(-5, -3), 5.5, look)
	_eye(h + Vector2(5, -3), 5.5, look)
	ci.draw_arc(h + Vector2(0, 5), 4.0, 0.3, PI - 0.3, 8, INK, 2.0)


func _hopper(s: Vector2, flip: float, et: float, fl: float, look: Vector2) -> void :
	var hop: = absf(sin(et * 7.0)) * 10.0
	_ell(s + Vector2(0, 12), 11, 4, Color(0, 0, 0, 0.16))
	ci.draw_set_transform(s + Vector2(0, - hop), 0.0, Vector2(flip, 1))
	var col: = _tint(Color(0.66, 0.86, 0.3), fl)
	ci.draw_polyline(PackedVector2Array([Vector2(-4, 0), Vector2(-12, -10), Vector2(-15, 8)]), INK, 3.5)
	ci.draw_polyline(PackedVector2Array([Vector2(-4, 0), Vector2(-12, -10), Vector2(-15, 8)]), col.darkened(0.2), 2.0)
	ci.draw_line(Vector2(4, 4), Vector2(6, 10), INK, 2.0)
	_ell(Vector2(-2, 0), 12.0, 6.6, INK)
	_ell(Vector2(-2, 0), 10.0, 5.5, col)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-10, -3), Vector2(4, -5), Vector2(-6, -8)]), col.darkened(0.15))
	_disc(Vector2(9, -2), 6.5, col, 2.0)
	ci.draw_line(Vector2(10, -7), Vector2(18, -16), INK, 1.5)
	_eye(Vector2(11, -5), 4.5, Vector2(look.x * flip, look.y))
	ci.draw_set_transform(Vector2.ZERO)


func _mole(s: Vector2, et: float, fl: float, look: Vector2) -> void :
	var up: = minf(1.0, et / 0.3)
	_ell(s + Vector2(0, 10), 24, 10, Color(0.45, 0.3, 0.17), 2.5)
	var b: = s + Vector2(0, (1.0 - up) * 14.0 - sin(et * 8.0) * 1.5)
	var col: = _tint(Color(0.5, 0.36, 0.3), fl)
	_disc(b, 17.0 * (0.6 + 0.4 * up), col, 2.5)
	ci.draw_circle(b + Vector2(0, 5), 9.0, col.lightened(0.2))
	_disc(b + Vector2(0, 3), 4.5, Color(0.98, 0.55, 0.62), 2.0)
	_eye(b + Vector2(-6, -6), 4.5, look)
	_eye(b + Vector2(6, -6), 4.5, look)
	for sx in [-1.0, 1.0]:
		var c: Vector2 = b + Vector2(sx * 15.0, 8.0)
		_disc(c, 5.0, Color(0.98, 0.78, 0.7), 2.0)


func _rat(s: Vector2, flip: float, et: float, fl: float, look: Vector2) -> void :
	var run: = sin(et * 22.0)
	_ell(s + Vector2(0, 10), 13, 4, Color(0, 0, 0, 0.16))
	ci.draw_set_transform(s + Vector2(0, - absf(run) * 2.0), 0.0, Vector2(flip, 1))
	var col: = _tint(Color(0.6, 0.6, 0.66), fl)
	ci.draw_polyline(PackedVector2Array([Vector2(-11, 2), Vector2(-20, -2 + run * 3), Vector2(-27, 3 - run * 3)]), Color(0.95, 0.6, 0.65), 2.5)
	ci.draw_line(Vector2(-4, 6), Vector2(-6 + run * 3, 11), INK, 2.0)
	ci.draw_line(Vector2(5, 6), Vector2(7 - run * 3, 11), INK, 2.0)
	_ell(Vector2(-2, 1), 13.0, 8.5, col, 2.5)
	_disc(Vector2(4, -8), 5.5, Color(0.95, 0.65, 0.7), 2.0)
	_disc(Vector2(10, -1), 7.5, col, 2.5)
	_disc(Vector2(10, -9), 5.0, Color(0.95, 0.65, 0.7), 2.0)
	ci.draw_circle(Vector2(17, 1), 2.5, Color(0.95, 0.45, 0.55))
	ci.draw_line(Vector2(15, 3), Vector2(22, 6), INK, 1.0)
	ci.draw_line(Vector2(15, 1), Vector2(22, 0), INK, 1.0)
	_eye(Vector2(11, -3), 3.5, Vector2(look.x * flip, look.y))
	ci.draw_set_transform(Vector2.ZERO)


func _ghost(s: Vector2, et: float, fl: float, look: Vector2, solid: bool) -> void :
	var a: = 1.0 if solid else 0.32
	var b: = s + Vector2(0, sin(et * 3.0) * 4.0 - 6.0)
	_ell(s + Vector2(0, 16), 13, 4, Color(0, 0, 0, 0.14 * a))
	var col: = _tint(Color(0.94, 0.96, 1.0), fl)
	col.a = a
	var pts: = PackedVector2Array()
	for k in 9:
		var ang: = PI + PI * k / 8.0
		pts.append(b + Vector2(cos(ang) * 16.0, sin(ang) * 16.0))
	for k in 7:
		var x: = 16.0 - k * (32.0 / 6.0)
		pts.append(b + Vector2(x, 16.0 + (5.0 if k % 2 == 0 else 0.0) + sin(et * 8.0 + k) * 2.0))
	ci.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(INK, a), 2.5, true)
	var lk: = look * 1.5
	_ell(b + Vector2(-6, -3) + lk, 3.5, 5.0, Color(INK, a))
	_ell(b + Vector2(6, -3) + lk, 3.5, 5.0, Color(INK, a))
	_ell(b + Vector2(0, 7) + lk, 3.0, 4.0, Color(0.35, 0.2, 0.3, a))
	ci.draw_circle(b + Vector2(-10, 3), 2.5, Color(1, 0.6, 0.7, 0.6 * a))
	ci.draw_circle(b + Vector2(10, 3), 2.5, Color(1, 0.6, 0.7, 0.6 * a))


func _giant_mole(s: Vector2, ph: float, fl: float, look: Vector2) -> void :
	var et: = ph - 3.8
	_ell(s + Vector2(0, 30), 60, 18, Color(0, 0, 0, 0.22))
	ci.draw_set_transform(s, 0.0, Vector2(2.5, 2.5))
	_mole(Vector2.ZERO, et, fl, look)
	var b: = Vector2(0, (1.0 - minf(1.0, et / 0.3)) * 14.0 - sin(et * 8.0) * 1.5)

	var hat: = PackedVector2Array()
	for k in 11:
		var a: = PI + PI * k / 10.0
		hat.append(b + Vector2(0, -10) + Vector2(cos(a) * 14.0, sin(a) * 10.0))
	ci.draw_colored_polygon(hat, _tint(Color(1.0, 0.82, 0.15), fl))
	hat.append(hat[0])
	ci.draw_polyline(hat, INK, 1.5, true)
	ci.draw_rect(Rect2(b + Vector2(-16, -11), Vector2(32, 3)), INK)
	_disc(b + Vector2(0, -16), 3.5, Color(1, 1, 0.7), 1.2)
	ci.draw_set_transform(Vector2.ZERO)


func _pumpkin_boss(s: Vector2, et: float, fl: float, i: int, half: bool) -> void :
	var f: = s + Vector2(0, sin(et * 2.0) * 8.0 - 20.0)
	_ell(s + Vector2(0, 34), 44, 12, Color(0, 0, 0, 0.25))

	var g: = Color(0.3, 0.5, 0.22)
	for sx in [-1.0, 1.0]:
		var w: = sin(et * 4.0 + sx) * 10.0
		var arm: = PackedVector2Array([f + Vector2(sx * 40, 4), f + Vector2(sx * 62, -6 + w), f + Vector2(sx * 74, 10 + w), f + Vector2(sx * 66, 20 + w)])
		ci.draw_polyline(arm, INK, 9.0)
		ci.draw_polyline(arm, g, 5.0)
	var o: = _tint(Color(0.96, 0.5, 0.1), fl)
	_ell(f, 50.0, 42.0, o, 4.0)
	for x in [-24.0, 0.0, 24.0]:
		ci.draw_arc(f + Vector2(x * 0.4, 0), 40.0, PI * 0.5 - 0.6 + x * 0.01, PI * 0.5 + 0.6 + x * 0.01, 10, o.darkened(0.25), 3.0)
	ci.draw_line(f + Vector2(-14, -38), f + Vector2(-14, 36), o.darkened(0.22), 3.0)
	ci.draw_line(f + Vector2(14, -38), f + Vector2(14, 36), o.darkened(0.22), 3.0)
	var glow: = Color(1.0, 0.92, 0.3) if not half else Color(1.0, 0.35, 0.25)
	var flick: = 0.8 + 0.2 * sin(anim * 17.0 + i)
	for sx in [-1.0, 1.0]:
		var e: = PackedVector2Array([f + Vector2(sx * 22, -16), f + Vector2(sx * 8, -10), f + Vector2(sx * 22, -2)])
		if sx > 0:
			e = PackedVector2Array([f + Vector2(8, -16), f + Vector2(22, -10), f + Vector2(8, -2)])
		ci.draw_colored_polygon(e, Color(glow, flick))
		e.append(e[0])
		ci.draw_polyline(e, INK, 2.5, true)
	var mouth: = PackedVector2Array([f + Vector2(-26, 10), f + Vector2(-16, 16), f + Vector2(-10, 10), f + Vector2(-2, 18), f + Vector2(6, 10), 
		f + Vector2(14, 18), f + Vector2(26, 10), f + Vector2(16, 28), f + Vector2(-16, 28)])
	ci.draw_colored_polygon(mouth, Color(glow, flick))
	mouth.append(mouth[0])
	ci.draw_polyline(mouth, INK, 2.5, true)

	var hat: = PackedVector2Array([f + Vector2(-30, -34), f + Vector2(30, -40), f + Vector2(14, -48), f + Vector2(10, -86), f + Vector2(-8, -50)])
	ci.draw_colored_polygon(hat, Color(0.36, 0.2, 0.5))
	hat.append(hat[0])
	ci.draw_polyline(hat, INK, 3.0, true)
	ci.draw_line(f + Vector2(-12, -46), f + Vector2(14, -50), Color(0.98, 0.78, 0.2), 5.0)



func _hero(s: Vector2) -> void :
	match sim.hero:
		"heroi_vaca":
			_cow(s)
		"heroi_pato":
			_duck(s)
		_:
			_scarecrow(s)


func _hero_pose() -> Array:
	var moving: = sim.move.length() > 0.1
	var bob: = absf(sin(anim * 11.0)) * 3.0 if moving else sin(anim * 2.0) * 1.0
	var flip: = -1.0 if sim.face.x < -0.1 else 1.0
	var hurt: = sim.hurt_t > 0.0 and fmod(anim, 0.12) < 0.06
	var tilt: = sin(anim * 11.0) * 0.06 if moving else 0.0
	return [moving, bob, flip, hurt, tilt]


func _scarecrow(s: Vector2) -> void :
	var pose: = _hero_pose()
	var bob: float = pose[1]
	var flip: float = pose[2]
	var hurt: bool = pose[3]
	_ell(s + Vector2(0, 33), 28, 9, Color(0, 0, 0, 0.22))
	ci.draw_set_transform(s + Vector2(0, - bob), pose[4], Vector2(flip, 1) * 1.3)
	var wood: = Color(0.6, 0.4, 0.22)
	ci.draw_rect(Rect2(-4, 6, 8, 20), INK)
	ci.draw_rect(Rect2(-2.5, 6, 5, 18), wood)
	ci.draw_line(Vector2(-30, -4), Vector2(30, -4), INK, 8.0)
	ci.draw_line(Vector2(-29, -4), Vector2(29, -4), wood, 4.5)
	var straw: = Color(0.98, 0.84, 0.36)
	for sx in [-1.0, 1.0]:
		for k in 3:
			var a: = (k - 1) * 0.45
			var o: = Vector2(sx * 30.0, -4)
			ci.draw_line(o, o + Vector2(sx * cos(a), sin(a)) * 10.0, INK, 4.0)
			ci.draw_line(o, o + Vector2(sx * cos(a), sin(a)) * 9.0, straw, 2.0)
	var shirt: = Color(0.86, 0.3, 0.26) if not hurt else WHITE
	var sh: = PackedVector2Array([Vector2(-16, -10), Vector2(16, -10), Vector2(13, 14), Vector2(-13, 14)])
	ci.draw_colored_polygon(sh, shirt)
	ci.draw_line(Vector2(-14, 0), Vector2(14, 0), shirt.darkened(0.25), 2.5)
	ci.draw_line(Vector2(-5, -10), Vector2(-4, 14), shirt.darkened(0.25), 2.5)
	ci.draw_line(Vector2(6, -10), Vector2(5, 14), shirt.darkened(0.25), 2.5)
	sh.append(sh[0])
	ci.draw_polyline(sh, INK, 2.5, true)
	ci.draw_rect(Rect2(4, 3, 7, 7), Color(0.35, 0.55, 0.85))
	ci.draw_rect(Rect2(4, 3, 7, 7), INK, false, 1.5)
	var head: = Vector2(0, -22)
	_disc(head, 14.0, Color(0.93, 0.82, 0.6) if not hurt else Color(1, 0.6, 0.55), 2.5)
	ci.draw_circle(head + Vector2(-5, -1), 2.8, INK)
	ci.draw_circle(head + Vector2(5, -1), 2.8, INK)
	ci.draw_circle(head + Vector2(-5.8, -1.8), 0.9, WHITE)
	ci.draw_circle(head + Vector2(4.2, -1.8), 0.9, WHITE)
	ci.draw_arc(head + Vector2(0, 3), 6.0, 0.35, PI - 0.35, 10, INK, 1.8)
	for k in 4:
		var x: = -4.5 + k * 3.0
		ci.draw_line(head + Vector2(x, 7), head + Vector2(x, 10), INK, 1.2)
	ci.draw_circle(head + Vector2(-9, 3), 2.5, Color(1, 0.55, 0.5, 0.6))
	ci.draw_circle(head + Vector2(9, 3), 2.5, Color(1, 0.55, 0.5, 0.6))
	_ell(head + Vector2(0, -9), 24, 6.5, Color(0.95, 0.78, 0.35), 2.5)
	var crown: = PackedVector2Array([head + Vector2(-12, -10), head + Vector2(12, -10), head + Vector2(9, -27), head + Vector2(-9, -27)])
	ci.draw_colored_polygon(crown, Color(0.98, 0.84, 0.42))
	ci.draw_rect(Rect2(head + Vector2(-11.5, -15), Vector2(23, 5)), Color(0.85, 0.25, 0.25))
	crown.append(crown[0])
	ci.draw_polyline(crown, INK, 2.5, true)
	ci.draw_line(head + Vector2(-26, -9), head + Vector2(-30, -7), straw, 2.0)
	ci.draw_set_transform(Vector2.ZERO)


func _cow(s: Vector2) -> void :
	var pose: = _hero_pose()
	var moving: bool = pose[0]
	var bob: float = pose[1]
	var flip: float = pose[2]
	var hurt: bool = pose[3]
	_ell(s + Vector2(0, 30), 36, 10, Color(0, 0, 0, 0.22))
	ci.draw_set_transform(s + Vector2(0, - bob), pose[4], Vector2(flip, 1) * 1.25)
	var step: = sin(anim * 14.0) * 4.0 if moving else 0.0
	for lx: float in [-14.0, -6.0, 8.0, 16.0]:
		var o: = step if int(lx) % 2 == 0 else - step
		ci.draw_rect(Rect2(lx - 3.5 + o * 0.3, 6, 7, 16).grow(2.0), INK)
		ci.draw_rect(Rect2(lx - 3.5 + o * 0.3, 6, 7, 16), Color(0.95, 0.93, 0.9))
		ci.draw_rect(Rect2(lx - 3.5 + o * 0.3, 18, 7, 4), Color(0.3, 0.22, 0.2))
	var white: = Color(0.98, 0.97, 0.94) if not hurt else Color(1, 0.6, 0.55)
	ci.draw_line(Vector2(-22, -2), Vector2(-30, 8 + step * 0.5), INK, 3.0)
	_disc(Vector2(-30, 9 + step * 0.5), 3.5, INK, 0.0)
	_ell(Vector2(0, 0), 25.0, 15.0, white, 3.0)
	_ell(Vector2(-10, -3), 7.0, 5.0, INK)
	_ell(Vector2(6, 5), 6.0, 4.0, INK)
	_ell(Vector2(12, -6), 4.0, 3.0, INK)

	ci.draw_arc(Vector2(0, 0), 15.0, PI + 0.4, TAU - 0.4, 12, Color(0.62, 0.66, 0.72), 6.0, true)
	var head: = Vector2(22, -14)
	ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-6, -8), head + Vector2(-12, -20), head + Vector2(-2, -11)]), Color(0.98, 0.9, 0.6))
	ci.draw_colored_polygon(PackedVector2Array([head + Vector2(6, -8), head + Vector2(12, -20), head + Vector2(2, -11)]), Color(0.98, 0.9, 0.6))
	_ell(head + Vector2(-13, -6), 6.0, 3.5, white, 2.0)
	_disc(head, 13.0, white, 2.5)
	_ell(head + Vector2(5, 7), 10.0, 7.0, Color(0.98, 0.7, 0.72), 2.5)
	ci.draw_circle(head + Vector2(2, 7), 1.8, INK)
	ci.draw_circle(head + Vector2(8, 7), 1.8, INK)
	ci.draw_circle(head + Vector2(-3, -3), 2.6, INK)
	ci.draw_circle(head + Vector2(6, -4), 2.6, INK)
	ci.draw_circle(head + Vector2(-3.6, -3.8), 0.9, WHITE)
	ci.draw_circle(head + Vector2(5.4, -4.8), 0.9, WHITE)

	ci.draw_rect(Rect2(head + Vector2(-11, -16), Vector2(22, 7)).grow(2.0), INK)
	ci.draw_rect(Rect2(head + Vector2(-11, -16), Vector2(22, 7)), Color(0.62, 0.66, 0.72))
	ci.draw_line(head + Vector2(11, -13), head + Vector2(20, -15), INK, 3.0)
	_disc(Vector2(14, 6), 4.5, Color(1.0, 0.8, 0.2), 2.0)
	ci.draw_set_transform(Vector2.ZERO)


func _duck(s: Vector2) -> void :
	var pose: = _hero_pose()
	var moving: bool = pose[0]
	var bob: float = pose[1]
	var flip: float = pose[2]
	var hurt: bool = pose[3]
	_ell(s + Vector2(0, 28), 24, 8, Color(0, 0, 0, 0.22))
	ci.draw_set_transform(s + Vector2(0, - bob), pose[4] * 1.5, Vector2(flip, 1) * 1.25)
	var step: = sin(anim * 18.0) * 4.0 if moving else 0.0
	var orange: = Color(1.0, 0.6, 0.12)
	ci.draw_line(Vector2(-5, 10), Vector2(-6 + step, 20), INK, 4.0)
	ci.draw_line(Vector2(5, 10), Vector2(6 - step, 20), INK, 4.0)
	_ell(Vector2(-6 + step, 21), 5.0, 2.5, orange, 1.5)
	_ell(Vector2(6 - step, 21), 5.0, 2.5, orange, 1.5)
	var yel: = Color(1.0, 0.88, 0.3) if not hurt else Color(1, 0.6, 0.55)

	ci.draw_line(Vector2(-18, -16), Vector2(8, 10), INK, 6.0)
	ci.draw_line(Vector2(-17, -15), Vector2(7, 9), Color(0.85, 0.88, 0.92), 3.0)
	ci.draw_line(Vector2(-13, -6), Vector2(-7, -12), Color(0.6, 0.2, 0.2), 4.0)
	_ell(Vector2(0, 2), 17.0, 13.0, yel, 2.5)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-14, 0), Vector2(-24, -6), Vector2(-16, 6)]), yel.darkened(0.08))
	ci.draw_arc(Vector2(-2, 4), 8.0, 0.4, 2.6, 8, yel.darkened(0.2), 2.5)
	var head: = Vector2(6, -16)
	_disc(head, 12.0, yel, 2.5)
	_ell(head + Vector2(13, 3), 8.0, 4.0, orange, 2.0)

	ci.draw_rect(Rect2(head + Vector2(-12, -6), Vector2(24, 8)), Color(0.15, 0.13, 0.2))
	ci.draw_circle(head + Vector2(-2, -2), 2.6, WHITE)
	ci.draw_circle(head + Vector2(6, -2), 2.6, WHITE)
	ci.draw_circle(head + Vector2(-1.4, -2), 1.3, INK)
	ci.draw_circle(head + Vector2(6.6, -2), 1.3, INK)
	ci.draw_rect(Rect2(head + Vector2(-12, -11), Vector2(24, 4)), Color(0.88, 0.2, 0.2))
	var fly: = sin(anim * 12.0) * 4.0
	ci.draw_polyline(PackedVector2Array([head + Vector2(-12, -9), head + Vector2(-22, -12 + fly), head + Vector2(-30, -8 - fly)]), Color(0.88, 0.2, 0.2), 3.0)
	ci.draw_polyline(PackedVector2Array([head + Vector2(-12, -9), head + Vector2(-20, -4 - fly), head + Vector2(-28, -2 + fly)]), Color(0.88, 0.2, 0.2), 3.0)
	ci.draw_set_transform(Vector2.ZERO)



func _forks() -> void :
	var l: int = sim.lv.get("forcado", 0)
	if l == 0:
		return
	var c: = _w2s(sim.pos)
	var fr: = sim.fork_r()
	ci.draw_arc(c, fr, 0.0, TAU, 48, Color(1, 1, 1, 0.12), 14.0, true)
	for f in l:
		var a: float = sim.fork_a + TAU * f / l
		var fp: = c + Vector2.RIGHT.rotated(a) * fr
		var tang: = Vector2.RIGHT.rotated(a + PI * 0.5)
		var rad: = Vector2.RIGHT.rotated(a)
		ci.draw_arc(c, fr, a - 0.7, a - 0.05, 10, Color(1, 1, 1, 0.3), 6.0, true)
		var h0: = fp - tang * 22.0
		var h1: = fp + tang * 8.0
		ci.draw_line(h0, h1, INK, 7.0)
		ci.draw_line(h0, h1, Color(0.72, 0.5, 0.28), 4.0)
		var metal: = Color(0.82, 0.85, 0.9)
		ci.draw_line(h1 - rad * 9.0, h1 + rad * 9.0, INK, 6.0)
		ci.draw_line(h1 - rad * 8.0, h1 + rad * 8.0, metal, 3.0)
		for k in 3:
			var b: = h1 + rad * (k - 1) * 8.0
			ci.draw_line(b, b + tang * 16.0, INK, 5.0)
			ci.draw_line(b, b + tang * 15.0, metal, 2.5)


func _spray() -> void :
	if sim.spray_t <= 0.0:
		return
	var c: = _w2s(sim.pos)
	var rr: = sim.spray_range()
	var d: = sim.spray_dir
	var pts: = PackedVector2Array([c])
	for k in 9:
		pts.append(c + d.rotated(-0.55 + k * 0.1375) * rr)
	ci.draw_colored_polygon(pts, Color(0.55, 0.8, 1.0, 0.28))
	for k in 22:
		var h: = _hash(k, int(anim * 20.0))
		var a: = (h % 100) / 100.0 * 1.1 - 0.55
		var dist: = fmod(anim * 400.0 + k * 37.0, rr)
		var p: = c + d.rotated(a) * dist
		_disc(p, 3.0 + (h % 4), Color(0.4, 0.7, 1.0, 0.9), 1.5)
	var hp_: = c + d * 26.0 + Vector2(0, -6)
	_disc(hp_, 9.0, Color(0.35, 0.68, 0.95), 2.0)
	ci.draw_line(hp_, hp_ + d * 16.0, INK, 5.0)
	ci.draw_line(hp_, hp_ + d * 15.0, Color(0.35, 0.68, 0.95), 2.5)



func _seeds(view: Rect2) -> void :
	for i in sim.b_pos.size():
		var p: Vector2 = sim.b_pos[i]
		if not view.has_point(p):
			continue
		var s: = _w2s(p)
		ci.draw_circle(s, 13.0, Color(0.85, 0.35, 1.0, 0.35))
		ci.draw_circle(s, 9.0, Color(1.0, 0.6, 0.2, 0.5))
		_ell(s, 7.0, 5.5, Color(0.98, 0.92, 0.7), 2.0)


func _shots(view: Rect2) -> void :
	var wood: = Color(0.72, 0.5, 0.28)
	for i in sim.f_pos.size():
		var life: float = sim.f_life[i]
		if life <= 0.0:
			continue
		var j: = (i + 1) % sim.f_pos.size()
		var a: = _w2s(sim.f_pos[i])
		var b: = _w2s(sim.f_pos[j])
		ci.draw_line(a + Vector2(0, -12), b + Vector2(0, -12), INK, 7.0)
		ci.draw_line(a + Vector2(0, -12), b + Vector2(0, -12), wood, 3.5)
	for i in sim.f_pos.size():
		if sim.f_life[i] <= 0.0:
			continue
		var up: = minf(1.0, (sim.f_max[i] - sim.f_life[i]) * 6.0) * minf(1.0, sim.f_life[i] * 3.0)
		var p: = _w2s(sim.f_pos[i]) + Vector2(0, (1.0 - up) * 20.0)
		_post(p, wood)
	for i in sim.p_pos.size():
		var p: Vector2 = sim.p_pos[i]
		if not view.has_point(p):
			continue
		var s: = _w2s(p)
		match sim.p_kind[i]:
			0:
				_disc(s, 5.5, Color(1.0, 0.84, 0.2), 2.0)
				ci.draw_circle(s + Vector2(-1.5, -1.5), 1.5, WHITE)
			1:
				var u: float = 1.0 - sim.p_life[i] / sim.p_max[i]
				var hgt: = sin(u * PI) * 80.0
				_ell(s + Vector2(0, 6), 8.0 * (1.0 - u * 0.3 + 0.3), 3.5, Color(0, 0, 0, 0.2))
				ci.draw_set_transform(s + Vector2(0, - hgt), u * 9.0, Vector2(1.0, 1.25))
				ci.draw_circle(Vector2.ZERO, 9.0, INK)
				ci.draw_circle(Vector2.ZERO, 7.0, Color(1.0, 0.97, 0.88))
				ci.draw_circle(Vector2(-2.5, -2.5), 2.0, WHITE)
				ci.draw_set_transform(Vector2.ZERO)
			2:
				_cob(s, 0.85, 1.0, (sim.p_vel[i] as Vector2).angle())
			3:
				var r: float = sim.p_r[i]
				var roll: float = sim.p_life[i] * 8.0
				_ell(s + Vector2(0, r * 0.8), r, r * 0.3, Color(0, 0, 0, 0.2))
				_disc(s, r, Color(0.98, 0.55, 0.15), 3.0)
				for k in 3:
					var o: = sin(roll + k * 2.1) * r * 0.55
					ci.draw_line(s + Vector2(o, - r * 0.85), s + Vector2(o, r * 0.85), Color(0.82, 0.4, 0.08), 2.5)
				ci.draw_circle(s + Vector2( - r * 0.35, - r * 0.4), r * 0.18, Color(1, 0.8, 0.5))
				var stem: = s + Vector2(cos(roll), sin(roll)) * r * 0.9
				ci.draw_line(s + Vector2(cos(roll), sin(roll)) * r * 0.6, stem, INK, 6.0)
				ci.draw_line(s + Vector2(cos(roll), sin(roll)) * r * 0.6, stem, Color(0.36, 0.6, 0.22), 3.5)


func _effects() -> void :
	for f: Array in sim.fx:
		var s: = _w2s(f[0])
		var u: float = f[1] / f[2]
		var r: float = f[4]
		match int(f[3]):
			0:
				for k in 6:
					var a: = k * 1.05 + r
					var p: = s + Vector2(cos(a), sin(a)) * (6.0 + u * r * 1.6)
					ci.draw_circle(p, 5.0 * (1.0 - u), Color(1, 1, 1, 0.85 * (1.0 - u)))
				ci.draw_circle(s + Vector2(0, - u * 20.0), 4.0 * (1.0 - u), Color(1, 0.84, 0.2, 1.0 - u))
			1:
				ci.draw_circle(s, r * (0.4 + u * 0.6), Color(1, 0.95, 0.6, 0.5 * (1.0 - u)))
				ci.draw_arc(s, r * (0.4 + u * 0.6), 0.0, TAU, 32, Color(1, 0.8, 0.2, 1.0 - u), 6.0 * (1.0 - u) + 1.0, true)
				for k in 8:
					var a: = k * 0.785
					ci.draw_circle(s + Vector2(cos(a), sin(a)) * r * u * 0.9, 6.0 * (1.0 - u), Color(1, 1, 1, 1.0 - u))
				_disc(s, 10.0 * (1.0 - u), Color(1, 0.8, 0.15, 1.0 - u), 0.0)
			2:
				ci.draw_circle(s, 9.0 * (1.0 - u), Color(1, 1, 0.8, 1.0 - u))
			3:
				ci.draw_arc(s, r * u + 20.0, 0.0, TAU, 32, Color(1, 0.85, 0.2, 1.0 - u), 8.0 * (1.0 - u) + 1.0, true)
			4:
				ci.draw_circle(s, r * u * 1.5, Color(1, 0.9, 0.4, 0.5 * (1.0 - u)))
				for k in 12:
					var a: = k * 0.52
					ci.draw_circle(s + Vector2(cos(a), sin(a)) * r * u * 1.8, 9.0 * (1.0 - u), Color(0.25, 0.2, 0.3, 1.0 - u))
			5:
				ci.draw_arc(s, r * (0.3 + u), 0.0, TAU, 40, Color(0.55, 0.38, 0.2, 1.0 - u), 14.0 * (1.0 - u) + 2.0, true)
				for k in 10:
					var a: = k * 0.63
					ci.draw_circle(s + Vector2(cos(a), sin(a) * 0.6) * r * u - Vector2(0, sin(u * PI) * 30.0), 7.0 * (1.0 - u), Color(0.45, 0.3, 0.17, 1.0 - u))



func _boss_arrows(view: Rect2) -> void :
	var area: = Rect2( - canvas.position, HUD_SZ)
	for i in sim.e_pos.size():
		if not is_boss(sim.e_kind[i]) or view.grow(-60).has_point(sim.e_pos[i]):
			continue
		var d: = (sim.e_pos[i] - cam).normalized()
		var c: = area.get_center()
		var p: = c + d * minf((area.size.x * 0.5 - 40.0) / maxf(absf(d.x), 0.01), (area.size.y * 0.5 - 40.0) / maxf(absf(d.y), 0.01))
		p = p.clamp(area.position + Vector2(40, 130), area.end - Vector2(40, 90))
		var tri: = PackedVector2Array([p + d * 22.0, p + d.rotated(2.4) * 18.0, p + d.rotated(-2.4) * 18.0])
		ci.draw_colored_polygon(tri, Color(0.9, 0.2, 0.2))
		tri.append(tri[0])
		ci.draw_polyline(tri, INK, 3.0, true)



func _paint_hud() -> void :
	ci = hud
	var sz: = HUD_SZ
	if phase != "play":
		return

	var xb: = Rect2(78, 10, sz.x - 96, 24)
	ci.draw_style_box(sb_slot, xb)
	var need: = xp_need(sim.level)
	var f: = clampf(float(sim.xp) / need, 0.0, 1.0)
	if f > 0.0:
		ci.draw_rect(Rect2(xb.position + Vector2(5, 5), Vector2((xb.size.x - 10) * f, xb.size.y - 12)), Color(1.0, 0.8, 0.18))
		ci.draw_rect(Rect2(xb.position + Vector2(5, 5), Vector2((xb.size.x - 10) * f, 4)), Color(1, 0.95, 0.6))
	_disc(Vector2(50, 24), 24.0, Color(0.3, 0.72, 0.25), 3.5)
	_txt(str(sim.level), 50, 34, 26, WHITE, 6)

	var cx: = sz.x * 0.5
	ci.draw_style_box(sb_panel, Rect2(cx - 110, 42, 220, 54))
	var big: = ""
	var small: = ""
	var hurry: = false
	match sim.goal:
		"derrote":
			big = "%d / %d" % [mini(sim.kills, sim.goal_n), sim.goal_n]
			small = "pragas · faltam %s" % NT.clock_txt(sim.time_left())
			hurry = sim.time_left() < 15.0
		"chefe":
			if sim.boss_t0 < 0.0:
				big = NT.clock_txt(maxf(0.0, NT.BOSS_WARM - sim.clock))
				small = "até %s chegar" % NT.boss_name(sim.boss_kind, true)
			else:
				big = NT.clock_txt(sim.clock - sim.boss_t0)
				small = "derrote %s!" % NT.boss_name(sim.boss_kind, true)
		"proteja":
			big = NT.clock_txt(sim.time_left())
			small = "proteja a plantação"
			hurry = sim.time_left() < 10.0
		_:
			big = NT.clock_txt(sim.time_left())
			small = "até amanhecer"
			hurry = sim.time_left() < 10.0
	_txt(big, cx, 84, 36, WHITE if not hurry or fmod(anim, 0.6) < 0.4 else Color(1, 0.85, 0.3), 8)
	_txt(small, cx, 118, 19, Color(1, 0.95, 0.8), 6, INK, 500)
	var y: = 128.0
	if sim.crop_on:
		_bar(Rect2(cx - 140, y, 280, 26), sim.crop_hp / sim.crop_max, Color(0.4, 0.8, 0.3), "Plantação", sim.crop_hurt > 0.0)
		y += 34.0
	var bi: = sim.boss_index()
	if bi >= 0:
		_bar(Rect2(cx - 230, y, 460, 28), sim.e_hp[bi] / sim.e_max[bi], Color(0.9, 0.25, 0.25), K_NAME[sim.e_kind[bi]], sim.e_flash[bi] > 0.0)

	var hb: = Rect2(20, 48, 240, 30)
	ci.draw_style_box(sb_panel, hb)
	var hf: = clampf(sim.hp / sim.max_hp, 0.0, 1.0)
	ci.draw_rect(Rect2(hb.position + Vector2(36, 7), Vector2((hb.size.x - 46) * hf, 13)), Color(0.92, 0.28, 0.28))
	ci.draw_rect(Rect2(hb.position + Vector2(36, 7), Vector2((hb.size.x - 46) * hf, 4)), Color(1, 0.6, 0.6))
	_heart(hb.position + Vector2(19, 14), 1.0)
	_txt("%d / %d" % [ceili(sim.hp), int(sim.max_hp)], hb.position.x + 36 + (hb.size.x - 46) * 0.5, hb.position.y + 21, 15, WHITE, 5, INK, 200)

	var kb: = Rect2(sz.x - 200, 48, 180, 30)
	ci.draw_style_box(sb_panel, kb)
	_crow(kb.position + Vector2(22, 16), 0.65, 1.0, anim, 0.0, Vector2.RIGHT, false)
	_txt("%d pragas" % sim.kills, kb.position.x + 108, kb.position.y + 23, 19, WHITE, 5, INK, 140)
	if sim.mod != "":
		var mt: String = {"lanterna": "Noite escura", "garfos": "Só garfos", "enxame": "Enxame"}[sim.mod]
		_txt(mt, kb.get_center().x, kb.end.y + 24, 17, Color(0.85, 0.7, 1.0), 5, INK, 200)

	var x: = 20.0
	for id: String in WEAPONS + PASSIVES:
		var l: int = sim.lv.get(id, 0)
		if l == 0:
			continue
		var ml: = Sim.max_lv(id, sim.forks_only)
		var r: = Rect2(x, sz.y - 70, 56 + (ml - 3) * 12, 56)
		ci.draw_style_box(sb_slot, r)
		_icon(id, r.get_center() + Vector2(0, -4), 0.5)
		for k in ml:
			_disc(Vector2(r.position.x + 14 + k * 14, r.end.y - 7), 4.5, Color(1, 0.8, 0.15) if k < l else Color(0.7, 0.66, 0.6), 1.5)
		x += r.size.x + 6.0

	var off: = canvas.position
	if joy_on:
		ci.draw_circle(joy_o + off, 62.0, Color(1, 1, 1, 0.18))
		ci.draw_arc(joy_o + off, 62.0, 0.0, TAU, 40, Color(1, 1, 1, 0.6), 4.0, true)
		var kp: = joy_o + off + (joy_p - joy_o).limit_length(60.0)
		_disc(kp, 26.0, Color(1, 1, 1, 0.75), 3.0)
	elif robot:
		var o: = Vector2(sz.x - 110, sz.y - 100)
		ci.draw_circle(o, 62.0, Color(1, 1, 1, 0.18))
		ci.draw_arc(o, 62.0, 0.0, TAU, 40, Color(1, 1, 1, 0.6), 4.0, true)
		_disc(o + sim.move * 50.0, 26.0, Color(1, 1, 1, 0.75), 3.0)
		_txt("robô", o.x, o.y + 88, 16, WHITE, 5, INK, 200)
	elif sim.t < 4.0:
		_txt("Arraste o dedo para andar", sz.x * 0.5, sz.y - 40, 26, WHITE, 8)
	if not sim.choices.is_empty():
		_cards()
	if banner_t > 0.0:
		var a: = minf(1.0, banner_t * 2.0)
		var by: = 210.0 + (1.0 - minf(1.0, (2.4 - banner_t) * 6.0)) * -30.0
		_txt(banner, sz.x * 0.5, by, 44, Color(1, 0.92, 0.4, a), 10, Color(INK, a))
		if end_t >= 0.0 and new_medals > 0:
			_txt("Medalha nova no Almanaque!", sz.x * 0.5, by + 48, 26, Color(1, 1, 1, a), 7, Color(INK, a))
	if end_t >= 0.0:
		ci.draw_rect(Rect2( - canvas.position, canvas.size), Color(0, 0, 0, 0.25 * (1.0 - end_t / 1.8)))


func _bar(r: Rect2, f: float, col: Color, label: String, flash: bool) -> void :
	ci.draw_style_box(sb_panel, r)
	var inner: = Rect2(r.position + Vector2(6, 6), Vector2((r.size.x - 12) * clampf(f, 0.0, 1.0), r.size.y - 12))
	ci.draw_rect(inner, col if not flash else col.lightened(0.5))
	ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x, 3)), col.lightened(0.35))
	_txt(label, r.get_center().x, r.position.y + r.size.y * 0.5 + 6, 16, WHITE, 5, INK, r.size.x)


func _heart(c: Vector2, sc: float) -> void :
	ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
	var pts: = PackedVector2Array()
	for k in 24:
		var t: = k / 24.0 * TAU
		pts.append(Vector2(16 * pow(sin(t), 3), - (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) * 0.7)
	ci.draw_colored_polygon(pts, Color(0.92, 0.28, 0.28))
	pts.append(pts[0])
	ci.draw_polyline(pts, INK, 2.5, true)
	ci.draw_set_transform(Vector2.ZERO)



func _icon(id: String, c: Vector2, sc: float) -> void :
	ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
	var z: = Vector2.ZERO
	match id:
		"bodoque":
			ci.draw_polyline(PackedVector2Array([Vector2(0, 40), Vector2(0, 5), Vector2(-20, -30)]), INK, 12.0)
			ci.draw_line(Vector2(0, 5), Vector2(20, -30), INK, 12.0)
			ci.draw_polyline(PackedVector2Array([Vector2(0, 40), Vector2(0, 5), Vector2(-20, -30)]), Color(0.72, 0.5, 0.28), 7.0)
			ci.draw_line(Vector2(0, 5), Vector2(20, -30), Color(0.72, 0.5, 0.28), 7.0)
			ci.draw_polyline(PackedVector2Array([Vector2(-20, -30), Vector2(0, -8), Vector2(20, -30)]), Color(0.9, 0.3, 0.3), 3.0)
			_disc(Vector2(0, -12), 8.0, Color(1.0, 0.84, 0.2), 3.0)
		"forcado":
			ci.draw_line(Vector2(0, 42), Vector2(0, -10), INK, 10.0)
			ci.draw_line(Vector2(0, 40), Vector2(0, -10), Color(0.72, 0.5, 0.28), 6.0)
			ci.draw_line(Vector2(-18, -10), Vector2(18, -10), INK, 9.0)
			for k in 3:
				ci.draw_line(Vector2(-16 + k * 16, -10), Vector2(-16 + k * 16, -40), INK, 8.0)
				ci.draw_line(Vector2(-16 + k * 16, -10), Vector2(-16 + k * 16, -38), Color(0.82, 0.85, 0.9), 4.0)
			ci.draw_line(Vector2(-16, -10), Vector2(16, -10), Color(0.82, 0.85, 0.9), 5.0)
		"ovo":
			ci.draw_set_transform(c, 0.0, Vector2(sc, sc * 1.25))
			_disc(z, 26.0, Color(1.0, 0.97, 0.88), 4.0)
			ci.draw_circle(Vector2(-8, -8), 6.0, WHITE)
			ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
			ci.draw_polyline(PackedVector2Array([Vector2(-22, 6), Vector2(-12, -2), Vector2(-4, 8), Vector2(4, -2), Vector2(12, 8), Vector2(22, 0)]), Color(0.9, 0.5, 0.15), 4.0)
		"regador":
			ci.draw_line(Vector2(14, -4), Vector2(44, -26), INK, 11.0)
			ci.draw_line(Vector2(14, -4), Vector2(43, -25), Color(0.35, 0.68, 0.95), 6.0)
			var can: = Rect2(-30, -20, 46, 44)
			ci.draw_rect(can.grow(3.5), INK)
			ci.draw_rect(can, Color(0.35, 0.68, 0.95))
			ci.draw_rect(Rect2(-30, -20, 46, 8), Color(0.55, 0.8, 1.0))
			ci.draw_arc(Vector2(-7, -22), 16.0, PI, TAU, 12, INK, 5.0)
			for k in 3:
				ci.draw_circle(Vector2(48 + k * 4, -20 + k * 10), 4.0, Color(0.4, 0.7, 1.0))
		"espiga":
			ci.draw_set_transform(Vector2.ZERO)
			_cob(c + Vector2(4, 4) * sc, 2.0 * sc, 1.0, -0.7)
			ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
			ci.draw_arc(Vector2(-6, 14), 32.0, 1.6, 3.0, 10, Color(1, 1, 1, 0.8), 3.0)
		"cerca":
			var wood: = Color(0.72, 0.5, 0.28)
			ci.draw_line(Vector2(-40, -6), Vector2(40, -6), INK, 9.0)
			ci.draw_line(Vector2(-40, -6), Vector2(40, -6), wood, 5.0)
			ci.draw_line(Vector2(-40, 14), Vector2(40, 14), INK, 9.0)
			ci.draw_line(Vector2(-40, 14), Vector2(40, 14), wood, 5.0)
			for k in 3:
				_post(Vector2(-28 + k * 28, 26), wood)
		"abobora":
			_disc(Vector2(0, 6), 32.0, Color(0.98, 0.55, 0.15), 4.0)
			for o in [-14.0, 0.0, 14.0]:
				ci.draw_line(Vector2(o, -22), Vector2(o * 1.3, 34), Color(0.82, 0.4, 0.08), 3.0)
			ci.draw_line(Vector2(0, -24), Vector2(6, -38), INK, 9.0)
			ci.draw_line(Vector2(0, -24), Vector2(6, -37), Color(0.36, 0.6, 0.22), 5.0)
			for k in 3:
				ci.draw_line(Vector2(-46 - k * 4, -6 + k * 12), Vector2(-36, -6 + k * 12), Color(1, 1, 1, 0.8), 3.0)
		"vida", "cura":
			var bowl: = PackedVector2Array([Vector2(-36, -4), Vector2(36, -4), Vector2(22, 26), Vector2(-22, 26)])
			ci.draw_colored_polygon(bowl, Color(0.92, 0.3, 0.3) if id == "vida" else Color(0.95, 0.75, 0.3))
			bowl.append(bowl[0])
			ci.draw_polyline(bowl, INK, 4.0, true)
			_ell(Vector2(0, -4), 36, 8, Color(1.0, 0.75, 0.4) if id == "vida" else WHITE, 3.0)
			ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
			for k in 3:
				var x: = -14.0 + k * 14.0
				ci.draw_polyline(PackedVector2Array([Vector2(x, -16), Vector2(x - 5, -26), Vector2(x + 4, -36)]), Color(1, 1, 1, 0.8), 3.5)
		"botas":
			var boot: = PackedVector2Array([Vector2(-14, -36), Vector2(8, -36), Vector2(8, 10), Vector2(34, 14), Vector2(34, 30), Vector2(-16, 30)])
			ci.draw_colored_polygon(boot, Color(0.6, 0.42, 0.25))
			boot.append(boot[0])
			ci.draw_polyline(boot, INK, 4.0, true)
			ci.draw_rect(Rect2(-14, -36, 22, 10), Color(0.98, 0.84, 0.36))
			for k in 3:
				ci.draw_line(Vector2(-42, -10 + k * 14), Vector2(-24, -10 + k * 14), Color(1, 1, 1, 0.8), 3.0)
		"ima":
			ci.draw_arc(Vector2(0, 4), 24.0, PI, TAU, 16, INK, 22.0)
			ci.draw_arc(Vector2(0, 4), 24.0, PI, TAU, 16, Color(0.85, 0.25, 0.3), 15.0)
			for sx in [-1.0, 1.0]:
				ci.draw_rect(Rect2(sx * 24.0 - 9.0, 2, 18, 22).grow(3.0), INK)
				ci.draw_rect(Rect2(sx * 24.0 - 7.5, 2, 15, 20), Color(0.85, 0.25, 0.3))
				ci.draw_rect(Rect2(sx * 24.0 - 7.5, 14, 15, 8), Color(0.85, 0.87, 0.9))
			for k in 3:
				var p: = Vector2(-16 + k * 16, 42)
				ci.draw_circle(p, 5.0, INK)
				ci.draw_circle(p, 3.5, Color(1, 0.84, 0.2))
	ci.draw_set_transform(Vector2.ZERO)


func _cards() -> void :
	var sz: = HUD_SZ
	ci.draw_rect(Rect2( - canvas.position, canvas.size), Color(0.1, 0.06, 0.04, 0.72))
	_txt("Subiu de nível! Escolha uma melhoria", sz.x * 0.5, 96, 40, Color(1, 0.88, 0.35), 10)
	var w: = 320.0
	var h: = 420.0
	var gap: = 36.0
	var x0: = sz.x * 0.5 - (w * 3 + gap * 2) * 0.5
	var y0: = 122.0
	card_rects.clear()
	for i in sim.choices.size():
		var id: String = sim.choices[i]
		var u: Dictionary = UPG[id]
		var lift: = -10.0 if i == hot else 0.0
		var r: = Rect2(x0 + i * (w + gap), y0 + lift, w, h)
		card_rects.append(r)
		if i == hot:
			ci.draw_style_box(sb_hot, r.grow(10))
		ci.draw_style_box(sb_card, r)
		var top: = Rect2(r.position + Vector2(14, 14), Vector2(w - 28, 170))
		ci.draw_style_box(sb_top[id], top)
		_icon(id, top.get_center() + Vector2(0, 2), 1.3)
		var cur: int = sim.lv.get(id, 0)
		var ml: = Sim.max_lv(id, sim.forks_only)
		var nxt: = mini(ml, cur + 1)
		if cur == 0 and id != "cura":
			var tag: = Rect2(r.position + Vector2(w - 106, 22), Vector2(84, 30))
			ci.draw_style_box(sb_new, tag)
			_txt("NOVO!", tag.get_center().x, tag.position.y + 22, 18, WHITE, 4, Ui.RED.darkened(0.5), 84)
		_txt(u["name"], r.get_center().x, r.position.y + 226, 28, INK, 0, INK, w - 20)
		if id != "cura":
			var step: = 34.0 if ml <= 3 else 28.0
			for k in ml:
				_star(Vector2(r.get_center().x - step * (ml - 1) * 0.5 + k * step, r.position.y + 258), 13.0, k < nxt, k == nxt - 1)
		var descs: Array = u["desc"]
		var desc: String = descs[clampi(nxt - 1, 0, descs.size() - 1)]
		ci.draw_multiline_string(font, r.position + Vector2(24, 312), desc, HORIZONTAL_ALIGNMENT_CENTER, w - 48, 22, 3, Color(0.35, 0.22, 0.14))
		var kind: = "Arma" if id in WEAPONS else "Ajuda"
		_txt(kind + (" · nível %d" % nxt if id != "cura" else ""), r.get_center().x, r.end.y - 24, 18, Color(0.5, 0.36, 0.24), 0, INK, w - 20)


func _star(c: Vector2, r: float, on: bool, fresh: bool) -> void :
	var pts: = PackedVector2Array()
	for k in 10:
		var a: = - PI * 0.5 + k * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
	var col: = Color(1.0, 0.78, 0.15) if on else Color(0.8, 0.76, 0.68)
	if fresh and fmod(anim, 0.5) < 0.25:
		col = col.lightened(0.35)
	ci.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	ci.draw_polyline(pts, INK, 2.5, true)
