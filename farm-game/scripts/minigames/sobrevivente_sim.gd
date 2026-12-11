extends RefCounted

# ============================================================================
# REGRAS do Espantalho Sobrevivente (sem desenho, roda headless nos testes)
# ============================================================================
# Um Sim vive a PARTIDA inteira: setup_hero() uma vez (herói, atributos,
# poderes, equipamentos) e start_night() a cada noite do plano
# (sobrevivente_partida.gd), mantendo nível, armas e vida entre as noites.
# Quem desenha e controla o dedo/robô é sobrevivente.gd.
#
# Heróis (jeitos de jogar diferentes; poderes dos níveis 5 e 10 em _powers):
#   espantalho  equilibrado, bodoque         | 5 palha_dupla   | 10 rei_da_horta
#   heroi_vaca  tanque lento, abóbora        | 5 muu_atordoante| 10 estouro
#   heroi_pato  rápido, desvia, espigas      | 5 bomba_fumaca  | 10 mil_penas
#   galinha     bota ovos-mina andando, ovo  | 5 ovo_duplo     | 10 chuva_ovos
#   porco       cura comendo grãos, garfo    | 5 arroto        | 10 banquete
#   bode        investida automática, foice  | 5 chifrada_dupla| 10 rolo_compressor
#   coruja      raios sozinhos, vê no escuro | 5 corrente      | 10 tempestade
# Equipamento de arma equipado: começa a partida com a arma, +10% de dano por
# nível, nível 3 = começa no 2 + truque da arma, nível 5 = arma vai ao nível 4.
# ============================================================================

const MAX_E: = 160
const MAX_P: = 140
const MAX_B: = 140
const MAX_G: = 220
const MAX_H: = 40
const ARENA: = Rect2(-1100, -720, 2200, 1440)
const PR: = 16.0
const CROP_R: = 44.0

# Pragas (índice = tipo; 0..8 são do jogo antigo e o Almanaque guarda por índice)
const K_NAME: = ["Corvo", "Lagarta", "Gafanhoto", "Toupeira", "Corvo-Rei", "Rato", "Fantasma", "Toupeira Gigante",
	"Abóbora Assombrada", "Gafanhoto do Enxame", "Lesma Ácida", "Morcego", "Javali", "Espantalho Maldito", "Mariposa",
	"Rei Gafanhoto", "Javali de Ferro", "Espantalho Sombrio"]
const K_SPD: = [104.0, 40.0, 92.0, 62.0, 70.0, 140.0, 66.0, 150.0, 55.0, 175.0, 30.0, 150.0, 70.0, 46.0, 128.0, 85.0, 62.0, 58.0]
const K_HP: = [9.0, 42.0, 5.0, 28.0, 700.0, 8.0, 22.0, 900.0, 1000.0, 4.0, 55.0, 14.0, 70.0, 85.0, 30.0, 1050.0, 1250.0, 1300.0]
const K_DPS: = [9.0, 13.0, 6.0, 11.0, 26.0, 7.0, 10.0, 28.0, 26.0, 5.0, 12.0, 9.0, 20.0, 14.0, 9.0, 24.0, 32.0, 26.0]
const K_R: = [16.0, 19.0, 12.0, 18.0, 44.0, 11.0, 17.0, 46.0, 50.0, 10.0, 18.0, 14.0, 24.0, 22.0, 16.0, 46.0, 52.0, 42.0]
const K_XP: = [1, 3, 1, 2, 30, 1, 2, 30, 30, 1, 4, 2, 5, 6, 3, 30, 30, 30]
const BOSSES: = [4, 7, 8, 15, 16, 17]
const BOSS_IDS: = {4: "corvo_rei", 7: "toupeira_gigante", 8: "abobora_assombrada",
	15: "rei_gafanhoto", 16: "javali_ferro", 17: "espantalho_sombrio"}
# a lagarta vira mariposa depois deste tempo viva
const MOTH_AT: = 13.0

const WEAPONS: = ["bodoque", "forcado", "ovo", "regador", "espiga", "cerca", "abobora"]
# só entram no sorteio com o equipamento da loja (ou o herói que começa com ela)
const EXTRA: = ["foice", "sino", "pimenta"]
const ALL_WEAPONS: = ["bodoque", "forcado", "ovo", "regador", "espiga", "cerca", "abobora", "foice", "sino", "pimenta"]
const PASSIVES: = ["vida", "botas", "ima"]
const GEAR_WEAPON: = {"arma_garfo": "forcado", "arma_bodoque": "bodoque", "arma_abobora": "abobora", "arma_espiga": "espiga",
	"arma_foice": "foice", "arma_regador": "regador", "arma_sino": "sino", "arma_pimenta": "pimenta"}
const HERO_START: = {"espantalho": "bodoque", "heroi_vaca": "abobora", "heroi_pato": "espiga", "galinha": "ovo",
	"porco": "forcado", "bode": "foice", "coruja": "sino"}
# atributos de nível 1 de cada herói (para partidas sem ctx.run, ex.: prévia do parque)
const HERO_BASE: = {
	"espantalho": {"hp": 100.0, "speed": 185.0, "magnet": 120.0, "dano": 100.0},
	"heroi_vaca": {"hp": 160.0, "speed": 158.0, "magnet": 120.0, "armor": 0.3, "dano": 100.0},
	"heroi_pato": {"hp": 75.0, "speed": 240.0, "magnet": 175.0, "dodge": 0.25, "dano": 100.0},
	"galinha": {"hp": 90.0, "speed": 195.0, "magnet": 130.0, "dano": 105.0},
	"porco": {"hp": 140.0, "speed": 165.0, "magnet": 200.0, "dano": 90.0},
	"bode": {"hp": 120.0, "speed": 200.0, "magnet": 120.0, "armor": 0.1, "dano": 110.0},
	"coruja": {"hp": 85.0, "speed": 190.0, "magnet": 150.0, "dodge": 0.1, "dano": 115.0},
}

const UPG: = {
	"bodoque": {"name": "Bodoque de Milho", "col": Color(0.98, 0.78, 0.2),
		"desc": ["Atira grãos na praga mais perto.", "Atira mais rápido e mais forte.", "Dois grãos por tiro!", "Três grãos, uma metralhadora de milho!"]},
	"forcado": {"name": "Garfo Giratório", "col": Color(0.62, 0.66, 0.74),
		"desc": ["Um garfo gira em volta do herói.", "Dois garfos girando.", "Três garfos e mais força!", "Quatro garfos, girando mais longe!", "Cinco garfos: moedor de pragas!"]},
	"ovo": {"name": "Ovo-Bomba", "col": Color(1.0, 0.97, 0.88),
		"desc": ["Joga um ovo que estoura em área.", "Estouro maior e mais forte.", "Dois ovos de cada vez!", "Três ovos: omelete de pragas!"]},
	"regador": {"name": "Regador de Fogo", "col": Color(1.0, 0.45, 0.15),
		"desc": ["Jato de fogo em cone que queima e atrasa.", "Jato mais longo e frequente.", "Labareda! Dano dobrado.", "Inferno na horta: queima muito mais!"]},
	"espiga": {"name": "Espigas Teleguiadas", "col": Color(1.0, 0.85, 0.3),
		"desc": ["Uma espiga que persegue pragas.", "Duas espigas teleguiadas.", "Três espigas, mais dano.", "Quatro espigas famintas!"]},
	"cerca": {"name": "Cerca de Estacas", "col": Color(0.72, 0.5, 0.28),
		"desc": ["Ergue uma roda de estacas que barra pragas.", "Mais estacas, dura mais.", "Cercado completo e espinhudo!", "Fortaleza de estacas!"]},
	"abobora": {"name": "Abóbora Rolante", "col": Color(0.98, 0.55, 0.15),
		"desc": ["Uma abóbora rola atropelando tudo.", "Abóbora maior e mais pesada.", "Duas abóboras de uma vez!", "Três abóboras gigantes!"]},
	"foice": {"name": "Foice Bumerangue", "col": Color(0.75, 0.8, 0.9),
		"desc": ["Uma foice vai e volta cortando tudo.", "Vai mais longe e corta mais.", "Duas foices!", "Três foices em leque!"]},
	"sino": {"name": "Sino Atordoante", "col": Color(0.98, 0.8, 0.25),
		"desc": ["Dlém! Uma onda que atordoa em volta.", "Onda maior e mais forte.", "Atordoa por mais tempo.", "Badalada gigante!"]},
	"pimenta": {"name": "Pimenta Lança-Chamas", "col": Color(0.92, 0.18, 0.12),
		"desc": ["Um jato de fogo que gira em volta.", "Jato mais comprido.", "Jato mais quente!", "Dois jatos de fogo!"]},
	"vida": {"name": "Sopa da Vovó", "col": Color(0.92, 0.3, 0.3),
		"desc": ["+25 de vida máxima e cura.", "+25 de vida máxima e cura.", "+25 de vida máxima e cura."]},
	"botas": {"name": "Botas de Palha", "col": Color(0.6, 0.42, 0.25),
		"desc": ["Anda 12% mais rápido.", "Anda mais 12% mais rápido.", "Corre como o vento!"]},
	"ima": {"name": "Ímã de Milho", "col": Color(0.85, 0.25, 0.3),
		"desc": ["Puxa os grãos de mais longe.", "Puxa de mais longe ainda.", "Grão nenhum escapa!"]},
	"cura": {"name": "Pipoca Quentinha", "col": Color(1.0, 0.92, 0.7),
		"desc": ["Cura 40 de vida.", "Cura 40 de vida.", "Cura 40 de vida."]},
}

# tabelas das armas por nível da partida (1..4; o 4 só com o equipamento no nível 5)
const W_BOD_CD: = [0.7, 0.55, 0.45, 0.36]
const W_BOD_N: = [1, 1, 2, 3]
const W_BOD_DMG: = [10.0, 14.0, 17.0, 22.0]
const W_FORK_DMG: = [14.0, 17.0, 24.0, 28.0, 34.0]
const W_OVO_CD: = [2.4, 2.0, 1.6, 1.3]
const W_OVO_N: = [1, 1, 2, 3]
const W_OVO_DMG: = [26.0, 36.0, 50.0, 60.0]
const W_OVO_R: = [70.0, 85.0, 100.0, 115.0]
const W_REG_CD: = [2.2, 1.9, 1.5, 1.2]
const W_REG_DMG: = [5.0, 7.0, 13.0, 16.0]
const W_REG_RANGE: = [170.0, 200.0, 235.0, 260.0]
const W_ESP_CD: = [1.7, 1.45, 1.2, 1.0]
const W_ESP_DMG: = [18.0, 24.0, 32.0, 40.0]
const W_CER_CD: = [7.0, 6.0, 5.0, 4.5]
const W_CER_N: = [6, 8, 10, 12]
const W_CER_LIFE: = [3.0, 3.5, 4.0, 4.5]
const W_CER_DMG: = [10.0, 14.0, 18.0, 22.0]
const W_ABO_CD: = [3.2, 2.7, 2.2, 1.9]
const W_ABO_N: = [1, 1, 2, 3]
const W_ABO_DMG: = [30.0, 42.0, 58.0, 70.0]
const W_ABO_R: = [24.0, 28.0, 32.0, 36.0]
const W_FOI_CD: = [2.0, 1.7, 1.4, 1.2]
const W_FOI_N: = [1, 1, 2, 3]
const W_FOI_DMG: = [16.0, 22.0, 30.0, 38.0]
const W_FOI_REACH: = [230.0, 260.0, 290.0, 320.0]
const W_SINO_CD: = [3.2, 2.8, 2.4, 2.0]
const W_SINO_R: = [140.0, 170.0, 200.0, 240.0]
const W_SINO_DMG: = [8.0, 12.0, 16.0, 22.0]
const W_SINO_STUN: = [1.0, 1.2, 1.6, 1.8]
const W_PIM_N: = [1, 1, 1, 2]
const W_PIM_LEN: = [150.0, 180.0, 210.0, 250.0]
const W_PIM_DMG: = [6.0, 8.0, 10.0, 14.0]

# amuletos que o Sim lê
const PENA_HP: = [0.3, 0.4, 0.5, 0.6, 0.7]
const FERRADURA_XP: = [1.1, 1.18, 1.26, 1.33, 1.4]

const GC: = 64.0
const GW: = 30
const GH: = 22

var rng: = RandomNumberGenerator.new()
var pace: = 1.0
var spawning: = true
var fx_on: = true
var t: = 0.0
var clock: = 0.0
var total_clock: = 0.0
var frame: = 0
var over: = false
var won: = false
var why: = ""

# noite atual
var night: = {}
var night_idx: = 0
var final_night: = false
var goal: = "sobreviva"
var goal_t: = 60.0
var goal_n: = 0
var night_kills: = 0
var mod: = ""
var map: = 0
var d0: = 0.0
var ramp: = 1.0
var xp_k: = 1.0
var boss_kind: = 4
var boss_dmg: = 1.0
var boss_at: Array = []
var boss_t0: = -1.0
var boss_dead_at: = -1.0
var base_light: = 0.0
var light_r: = 0.0
var dark_boss: = false
var crop_on: = false
var crop_pos: = Vector2.ZERO
var crop_hp: = 0.0
var crop_max: = 20.0
var crop_hurt: = 0.0
var view: = Vector2(640, 322)

# Pimenta
var pim: = 0
var pim_hp: = 1.0
var pim_dmg: = 1.0
var pim_rate: = 1.0

# herói
var hero: = "espantalho"
var hero_lv: = 1
var powers: Array = []
var dmg_k: = 1.0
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
var slow_t: = 0.0
var invuln_t: = 0.0
var invis_t: = 0.0
var dash_t: = 0.0
var dash_dir: = Vector2.RIGHT
var dash_speed: = 0.0
var ab: = {}
var eaten: = 0.0
var revive: = 0
var revive_hp: = 0.0
var xp_gear: = 1.0
var xp: = 0
var level: = 1
var choices: Array = []
var queued: = 0
var kills: = 0
var kills_by: = {}
var bosses_dead: Array = []
var nights_won: = 0
var boss_next: = 0
var boss_alive: = 0
var lv: = {}
var shop: = {}
var pool: Array = []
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
var pim_a: = 0.0
var pim_tick: = 0.0
var bolts: Array = []

var e_pos: = PackedVector2Array()
var e_kb: = PackedVector2Array()
var e_aux: = PackedVector2Array()
var e_hp: = PackedFloat32Array()
var e_max: = PackedFloat32Array()
var e_kind: = PackedInt32Array()
var e_t: = PackedFloat32Array()
var e_flash: = PackedFloat32Array()
var e_cd: = PackedFloat32Array()
var e_slow: = PackedFloat32Array()
var e_stun: = PackedFloat32Array()
var e_burn: = PackedFloat32Array()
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
var p_pierce: = PackedInt32Array()
var b_pos: = PackedVector2Array()
var b_vel: = PackedVector2Array()
var b_life: = PackedFloat32Array()
var g_pos: = PackedVector2Array()
var g_val: = PackedInt32Array()
var g_fly: = PackedByteArray()
var f_pos: = PackedVector2Array()
var f_life: = PackedFloat32Array()
var f_max: = PackedFloat32Array()
var h_pos: = PackedVector2Array()
var h_life: = PackedFloat32Array()
var fx: Array = []
var g_start: = PackedInt32Array()
var g_items: = PackedInt32Array()
var g_o: = Vector2.ZERO


static func _f(a: Array, l: int) -> float:
	return float(a[clampi(l - 1, 0, a.size() - 1)])


static func _i(a: Array, l: int) -> int:
	return int(a[clampi(l - 1, 0, a.size() - 1)])


static func spawn_rate(c: float) -> float:
	return 0.9 + c * 0.028


static func hp_mult(c: float) -> float:
	return 1.0 + c / 110.0


static func is_boss(k: int) -> bool:
	return k == 4 or k == 7 or k == 8 or k >= 15


static func xp_need(l: int) -> int:
	return 4 + l * 3 + int(l * l / 4.0)


# Tipo de praga sorteado (r em 0..1) pelo mapa e pela dificuldade c.
static func pick_kind(c: float, r: float, m: = 0) -> int:
	var w: Array
	match m:
		1:
			w = [[5, 0.0 if c < 15.0 else 0.34], [1, 0.0 if c < 60.0 else 0.12], [12, 0.0 if c < 40.0 else 0.1],
				[13, 0.0 if c < 90.0 else 0.06], [2, 0.0 if c < 20.0 else 0.06]]
		2:
			w = [[6, 0.36], [11, 0.0 if c < 20.0 else 0.2], [1, 0.0 if c < 40.0 else 0.1], [13, 0.0 if c < 50.0 else 0.08],
				[10, 0.0 if c < 70.0 else 0.06]]
		_:
			w = [[1, 0.0 if c < 25.0 else minf(0.3, 0.1 + c / 700.0)], [2, 0.0 if c < 10.0 else 0.12],
				[10, 0.0 if c < 40.0 else 0.1], [12, 0.0 if c < 80.0 else 0.08]]
	var acc: = 0.0
	for e: Array in w:
		acc += float(e[1])
		if r < acc:
			return int(e[0])
	return 0


func _init(seed: = 7, pace_: = 1.0) -> void :
	rng.seed = seed
	pace = pace_
	g_start.resize(GW * GH)


# ---------------------------------------------------------------- montagem

# stats: atributos do herói já com nível e equipamentos (ctx.run.hero.stats);
# gear: {gear_id: nível} dos equipados; perks: compras antigas "para sempre".
func setup_hero(hero_id: String, stats: Dictionary, pw: Array, gear: Dictionary, perks: Array = [], pimenta: = 0, hlv: = 1) -> void :
	hero = hero_id if HERO_START.has(hero_id) else "espantalho"
	hero_lv = hlv
	var base: Dictionary = HERO_BASE[hero]
	var s: Dictionary = stats if not stats.is_empty() else base
	max_hp = float(s.get("hp", base["hp"]))
	speed = float(s.get("speed", base["speed"]))
	magnet = float(s.get("magnet", base["magnet"]))
	armor = clampf(float(s.get("armor", base.get("armor", 0.0))), 0.0, 0.7)
	dodge = clampf(float(s.get("dodge", base.get("dodge", 0.0))), 0.0, 0.6)
	dmg_k = float(s.get("dano", base.get("dano", 100.0))) / 100.0
	powers = pw.duplicate()
	if "perm_vida" in perks:
		max_hp += 25.0
	if "perm_ima" in perks:
		magnet += 60.0
	if "perm_botas" in perks:
		speed *= 1.1
	hp = max_hp
	pim = clampi(pimenta, 0, 5)
	pim_hp = 1.0 + 0.16 * pim
	pim_dmg = 1.0 + 0.14 * pim
	pim_rate = 1.0 + 0.08 * pim
	shop = {}
	for gid: Variant in gear:
		if GEAR_WEAPON.has(gid):
			shop[GEAR_WEAPON[gid]] = int(gear[gid])
	var pl: = int(gear.get("gear_pena", 0))
	if pl > 0:
		revive = 1
		revive_hp = _f(PENA_HP, pl)
	var fl: = int(gear.get("gear_ferradura", 0))
	xp_gear = _f(FERRADURA_XP, fl) if fl > 0 else 1.0
	# armas iniciais: a do herói + as dos equipamentos de arma
	lv = {}
	var start: String = HERO_START[hero]
	lv[start] = 2 if "perm_arma" in perks else 1
	for w: String in shop:
		var l0: = 2 if int(shop[w]) >= 3 else 1
		lv[w] = maxi(int(lv.get(w, 0)), l0)
	if int(shop.get(start, 0)) >= 3:
		lv[start] = maxi(2, int(lv[start]))
	pool = WEAPONS.duplicate()
	for w: String in EXTRA:
		if lv.has(w) or shop.has(w):
			pool.append(w)
	ab = {}


func has_power(p: String) -> bool:
	return p in powers


func shop_lv(w: String) -> int:
	return int(shop.get(w, 0))


func max_lv(id: String) -> int:
	if id in PASSIVES or id == "cura":
		return 3
	return 4 if shop_lv(id) >= 5 else 3


func roll_choices() -> Array:
	var cand: = []
	for id: String in pool + PASSIVES:
		if int(lv.get(id, 0)) < max_lv(id):
			cand.append(id)
	var out: = []
	while out.size() < 3 and not cand.is_empty():
		out.append(cand.pop_at(rng.randi() % cand.size()))
	while out.size() < 3:
		out.append("cura")
	return out


# Começa uma noite do plano. A primeira não cura; as outras curam 30%.
func start_night(nt: Dictionary) -> void :
	var first: = night.is_empty()
	night = nt
	night_idx = int(nt.get("idx", 0))
	final_night = bool(nt.get("final", false))
	goal = String(nt.get("goal", "sobreviva"))
	goal_t = float(nt.get("t", 60.0))
	goal_n = int(nt.get("n", 0))
	if goal == "derrote" and pace > 1.0:
		# demonstração acelerada: o relógio corre `pace` vezes, as pragas não
		goal_n = int(ceil(goal_n / pace))
	mod = String(nt.get("mod", ""))
	map = int(nt.get("map", 0))
	d0 = float(nt.get("d0", 0.0))
	ramp = float(nt.get("ramp", 1.0))
	xp_k = (1.0 + d0 / 300.0) * xp_gear * (1.6 if mod == "farta" else 1.0)
	boss_kind = int(nt.get("boss", 4))
	boss_dmg = 0.55 if bool(nt.get("mid", false)) else 1.0
	boss_at = []
	if goal == "chefe":
		boss_at = [[float(nt.get("warm", 25.0)), float(nt.get("boss_scale", 1.0))]]
	base_light = 270.0 if mod == "lanterna" else 0.0
	dark_boss = false
	_light()
	crop_on = goal == "proteja"
	crop_hp = crop_max
	clock = 0.0
	boss_next = 0
	boss_alive = 0
	boss_t0 = -1.0
	boss_dead_at = -1.0
	night_kills = 0
	spawn_acc = 0.0
	swarm_t = 10.0
	mole_t = 5.0
	over = false
	won = false
	why = ""
	# limpa o campo: grãos que sobraram viram XP
	for i in g_val.size():
		xp += int(round(g_val[i] * pace * xp_k))
	# (arrays empacotados são valores: cada um é limpo no próprio campo)
	e_pos.clear(); e_kb.clear(); e_aux.clear(); e_hp.clear(); e_max.clear(); e_kind.clear(); e_t.clear()
	e_flash.clear(); e_cd.clear(); e_slow.clear(); e_stun.clear(); e_burn.clear(); e_cell.clear(); e_tgt.clear()
	p_pos.clear(); p_vel.clear(); p_from.clear(); p_kind.clear(); p_life.clear(); p_max.clear(); p_dmg.clear()
	p_r.clear(); p_pierce.clear(); b_pos.clear(); b_vel.clear(); b_life.clear(); g_pos.clear(); g_val.clear()
	g_fly.clear(); f_pos.clear(); f_life.clear(); f_max.clear(); h_pos.clear(); h_life.clear()
	fx.clear()
	bolts.clear()
	pos = Vector2(0, 110) if crop_on else Vector2.ZERO
	if not first:
		hp = minf(max_hp, hp + max_hp * 0.3)
	invuln_t = 1.0


# compatibilidade: uma noite solta (testes antigos / robô de uma noite)
func setup(nt: Dictionary, hero_id: = "espantalho", perks: Array = []) -> void :
	setup_hero(hero_id, {}, [], {}, perks)
	start_night(nt)


func _light() -> void :
	light_r = base_light
	if dark_boss:
		light_r = 300.0 if light_r <= 0.0 else minf(light_r, 300.0)
	if light_r > 0.0 and hero == "coruja":
		light_r *= 1.6


func dclock() -> float:
	return d0 * clampf(0.3 + clock / 40.0, 0.3, 1.0) + clock * ramp


func time_left() -> float:
	return maxf(0.0, goal_t - clock)


func run_stars() -> int:
	if not won:
		return 0
	return 1 + (1 if hp >= max_hp * 0.5 else 0) + (1 if bosses_dead.size() >= 2 else 0)


# ---------------------------------------------------------------- passo

func step(dt: float) -> void :
	if over or not choices.is_empty():
		return
	t += dt
	frame += 1
	clock += dt * pace
	total_clock += dt * pace
	hurt_t = maxf(0.0, hurt_t - dt)
	crop_hurt = maxf(0.0, crop_hurt - dt)
	slow_t = maxf(0.0, slow_t - dt)
	invuln_t = maxf(0.0, invuln_t - dt)
	invis_t = maxf(0.0, invis_t - dt)
	_player(dt)
	if spawning:
		_spawn(dt)
	_grid()
	if dash_t > 0.0:
		_dash_hits()
		if dash_t <= dt:
			_dash_end()
	_enemies(dt)
	_powers(dt)
	_weapons(dt)
	_projectiles(dt)
	_bullets(dt)
	_fences(dt)
	_puddles(dt)
	_contact(dt)
	_gems(dt)
	_cleanup()
	if fx_on:
		_fx(dt)
	_check()


func _check() -> void :
	if hp <= 0.0:
		if revive > 0:
			revive = 0
			hp = max_hp * revive_hp
			invuln_t = 2.5
			news.append("revive")
			add_fx(pos, 0.9, 8, 200.0)
			for j in e_pos.size():
				var d: = e_pos[j] - pos
				if d.length() < 220.0 and not is_boss(e_kind[j]):
					e_kb[j] = d.normalized() * 600.0
			return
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
				if night_kills >= goal_n:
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
	if win:
		nights_won += 1


func _player(dt: float) -> void :
	if dash_t > 0.0:
		dash_t -= dt
		pos += dash_dir * dash_speed * dt
		face = dash_dir
	else:
		var m: = move.limit_length(1.0)
		if m.length() > 0.05:
			face = m.normalized()
		pos += m * speed * (0.6 if slow_t > 0.0 else 1.0) * dt
	pos.x = clampf(pos.x, ARENA.position.x + 24.0, ARENA.end.x - 24.0)
	pos.y = clampf(pos.y, ARENA.position.y + 30.0, ARENA.end.y - 24.0)
	hp = minf(max_hp, hp + 0.4 * dt)


func ring_point() -> Vector2:
	var a: = rng.randf() * TAU
	var d: = Vector2(cos(a), sin(a))
	var k: = minf(absf((view.x + 60.0) / d.x) if absf(d.x) > 0.001 else 9999.0, absf((view.y + 60.0) / d.y) if absf(d.y) > 0.001 else 9999.0)
	return pos + d * k


func add_enemy(k: int, p: Vector2, hp_scale: = 1.0) -> int:
	var h: float = K_HP[k] * hp_mult(dclock()) * hp_scale * pim_hp
	if is_boss(k):
		h = K_HP[k] * hp_mult(d0 * 0.6) * hp_scale * pim_hp
	e_pos.append(p)
	e_kb.append(Vector2.ZERO)
	e_aux.append((pos - p).normalized())
	e_hp.append(h)
	e_max.append(h)
	e_kind.append(k)
	e_t.append(-1.1 if k == 3 else (0.0 if is_boss(k) else rng.randf() * 3.0))
	e_flash.append(0.0)
	e_cd.append(0.0)
	e_slow.append(0.0)
	e_stun.append(0.0)
	e_burn.append(0.0)
	e_cell.append(-1)
	e_tgt.append(0)
	if is_boss(k):
		boss_alive += 1
	return e_pos.size() - 1


func _swarm(k: int, n: int, from: Vector2) -> void :
	var head: = (pos - from).normalized()
	for i in n:
		if e_pos.size() < MAX_E + 4:
			var j: = add_enemy(k, from + Vector2(rng.randf_range(-55, 55), rng.randf_range(-55, 55)), 0.7 if mod == "enxame" else 1.0)
			e_aux[j] = head.rotated(rng.randf_range(-0.12, 0.12))


func _spawn(dt: float) -> void :
	while boss_next < boss_at.size() and clock >= float(boss_at[boss_next][0]):
		var b: = add_enemy(boss_kind, ring_point(), float(boss_at[boss_next][1]))
		e_t[b] = 0.0
		boss_next += 1
		boss_t0 = clock
		news.append("chefe")
	var c: = dclock()
	var rate: = spawn_rate(c) * pim_rate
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
			var n: = 7 + int(c / 50.0)
			match map:
				0:
					_swarm(9, n + 4, ring_point())
				1:
					_swarm(5, n + 3, ring_point())
				_:
					_swarm(11, maxi(5, int(n * 0.7)), ring_point())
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


# fase de um ciclo (segundos) com deslocamento por praga
static func ph_of(et: float, per: float) -> float:
	return fmod(maxf(et, 0.0), per)


func _enemies(dt: float) -> void :
	var n: = e_pos.size()
	var damp: = maxf(0.0, 1.0 - 7.0 * dt)
	for i in n:
		if e_hp[i] <= 0.0:
			continue
		e_t[i] += dt
		if e_flash[i] > 0.0:
			e_flash[i] -= dt
		if e_cd[i] > 0.0:
			e_cd[i] -= dt
		if e_slow[i] > 0.0:
			e_slow[i] -= dt
		if e_burn[i] > 0.0:
			e_burn[i] -= dt
			hurt(i, burn_dps() * dt, Vector2.ZERO, "fogo", false)
			if e_hp[i] <= 0.0:
				continue
		var k: = e_kind[i]
		if k == 3 and e_t[i] < 0.0:
			continue
		if k == 1 and e_t[i] > MOTH_AT:
			_metamorph(i)
			k = 14
		var p: = e_pos[i]
		var goal_p: = crop_pos if e_tgt[i] == 1 else pos
		if invis_t > 0.0 and e_tgt[i] == 0:
			goal_p = pos + Vector2(cos(i * 1.7 + t * 0.3), sin(i * 2.3 + t * 0.3)) * 380.0
		var to: = goal_p - p
		var d: = to.length()
		if d > 1500.0 and not is_boss(k):
			if k == 9:
				e_hp[i] = 0.0
			else:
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
			9:
				# enxame: voa reto na direção da largada, mal corrige
				e_aux[i] = e_aux[i].lerp(dir, 0.25 * dt).normalized()
				dir = e_aux[i].rotated(sin(e_t[i] * 11.0 + i) * 0.25)
				if d > 1300.0:
					e_hp[i] = 0.0
					continue
			10:
				# lesma: deixa poça ácida pelo caminho
				if fmod(e_t[i] + i * 0.37, 1.2) < dt and h_pos.size() < MAX_H:
					h_pos.append(p)
					h_life.append(5.0)
			11:
				var ph: = ph_of(e_t[i] + i * 0.7, 3.4)
				if ph < 2.4:
					var tang: = Vector2( - dir.y, dir.x)
					dir = (tang + dir * clampf((d - 170.0) / 60.0, -1.0, 1.0)).normalized()
				elif ph < 3.0:
					sp = 340.0
				else:
					dir = - dir
			12:
				var ph: = ph_of(e_t[i], 4.2)
				if ph < 2.6:
					sp = 70.0
				elif ph < 3.2:
					sp = 0.0
					e_aux[i] = dir
				elif ph < 4.0:
					sp = 420.0
					dir = e_aux[i]
				else:
					sp = 0.0
			13:
				var ph: = ph_of(e_t[i] + i * 0.5, 3.2)
				if ph >= 2.0 and ph - dt < 2.0 and d < 520.0:
					for s in 3:
						_fire(p, dir.rotated((s - 1) * 0.28) * 190.0)
			14:
				dir = dir.rotated(sin(e_t[i] * 5.0 + i) * 0.9)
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
			15:
				# Rei Gafanhoto: pula em cima do herói e chama enxames
				var half: = e_hp[i] < e_max[i] * 0.5
				var ph: = fmod(e_t[i], 6.0)
				if ph < 3.4:
					sp = 85.0
				elif ph < 4.2:
					if ph - dt < 3.4:
						e_aux[i] = pos
					var to2: = e_aux[i] - p
					sp = minf(to2.length() / maxf(dt, 0.001), 480.0)
					dir = to2.normalized() if to2.length() > 1.0 else dir
				else:
					sp = 20.0
				if ph >= 4.2 and ph - dt < 4.2:
					_slam(p, 140.0, 22.0)
				var per: = 5.0 if half else 7.5
				if fmod(e_t[i], per) < dt and e_t[i] > 1.5:
					_swarm(9, 10 if half else 7, ring_point())
			16:
				# Javali de Ferro: investidas avisadas, mais rápidas na metade
				var half: = e_hp[i] < e_max[i] * 0.5
				var per: = 2.7 if half else 3.6
				var ph: = fmod(e_t[i], per)
				if ph < per - 2.2:
					sp = 70.0
				elif ph < per - 1.4:
					sp = 0.0
					e_aux[i] = dir
				elif ph < per - 0.4:
					sp = 600.0
					dir = e_aux[i]
				else:
					sp = 0.0
				if half and fmod(e_t[i], per * 2.0) < dt and e_t[i] > 2.0:
					for j in 2:
						if e_pos.size() < MAX_E + 2:
							add_enemy(12, p + Vector2(rng.randf_range(-80, 80), rng.randf_range(-80, 80)), 0.7)
			17:
				# Espantalho Sombrio: some e aparece, espiral de palha, apaga a luz
				var half: = e_hp[i] < e_max[i] * 0.5
				var ph: = fmod(e_t[i], 5.0)
				if ph < dt and e_t[i] > 1.0:
					add_fx(p, 0.5, 9, 60.0)
					var a: = rng.randf() * TAU
					p = pos + Vector2(cos(a), sin(a)) * 280.0
					p.x = clampf(p.x, ARENA.position.x + 60.0, ARENA.end.x - 60.0)
					p.y = clampf(p.y, ARENA.position.y + 60.0, ARENA.end.y - 60.0)
					e_pos[i] = p
					add_fx(p, 0.5, 9, 60.0)
				if ph > 1.0 and ph < 3.0 and fmod(e_t[i], 0.24) < dt:
					var a: = e_t[i] * 2.4
					for j in (3 if half else 2):
						_fire(p, Vector2.RIGHT.rotated(a + TAU * j / (3 if half else 2)) * 175.0)
				if fmod(e_t[i], 9.0) < dt and e_t[i] > 2.0:
					for j in 2:
						if e_pos.size() < MAX_E + 2:
							add_enemy(13, p + Vector2(rng.randf_range(-80, 80), rng.randf_range(-80, 80)), 0.6)
				sp = 50.0 if ph > 3.0 else 0.0
				if half and not dark_boss:
					dark_boss = true
					_light()
					news.append("escuro")
		if e_stun[i] > 0.0:
			e_stun[i] -= dt
			sp = 0.0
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
		if c >= 0 and (i + frame) % 3 == 0 and k != 9:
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
				j = nj
		e_pos[i] = p + vel * dt


func _metamorph(i: int) -> void :
	e_kind[i] = 14
	var h: float = K_HP[14] * hp_mult(dclock()) * pim_hp
	e_max[i] = h
	e_hp[i] = maxf(e_hp[i], h * 0.8)
	e_t[i] = 0.0
	add_fx(e_pos[i], 0.5, 9, 30.0)


func _quake(i: int, p: Vector2) -> void :
	_slam(p, 120.0, 18.0)
	news.append("terremoto")
	for j in 2:
		if e_pos.size() < MAX_E + 2:
			var m: = add_enemy(3, p + Vector2.RIGHT.rotated(rng.randf() * TAU) * 70.0)
			e_t[m] = 0.0


func _slam(p: Vector2, r: float, dmg: float) -> void :
	if (pos - p).length() < r and invuln_t <= 0.0 and rng.randf() >= dodge:
		hp -= dmg * pim_dmg * boss_dmg * (1.0 - armor)
		hurt_t = 0.4
	add_fx(p, 0.6, 5, r)
	news.append("terremoto")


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
		var hit: = (b_pos[i] - pos).length_squared() < (PR + 7.0) * (PR + 7.0) and invuln_t <= 0.0 and dash_t <= 0.0
		if hit and rng.randf() >= dodge:
			hp -= 7.0 * pim_dmg * boss_dmg * (1.0 - armor)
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


func _puddles(dt: float) -> void :
	var i: = h_pos.size() - 1
	var inside: = false
	while i >= 0:
		h_life[i] -= dt
		if (h_pos[i] - pos).length_squared() < 30.0 * 30.0:
			inside = true
		if h_life[i] <= 0.0:
			h_pos.remove_at(i)
			h_life.remove_at(i)
		i -= 1
	if inside and invuln_t <= 0.0 and dash_t <= 0.0:
		hp -= 9.0 * pim_dmg * dt * (1.0 - armor)
		slow_t = maxf(slow_t, 0.3)
		hurt_t = 0.2


# multiplicador de dano: herói (Dano) x equipamento da arma (+10% por nível)
func wmul(src: String) -> float:
	return dmg_k * (1.0 + 0.1 * shop_lv(src))


func burn_dps() -> float:
	return 7.0 * dmg_k * (2.0 if shop_lv("regador") >= 3 else 1.0)


func hurt(i: int, dmg: float, kb: Vector2, src: String, flash: = true) -> void :
	if e_hp[i] <= 0.0:
		return
	e_hp[i] -= dmg * wmul(src)
	if flash:
		e_flash[i] = 0.12
	e_kb[i] += kb * (0.15 if is_boss(e_kind[i]) else 1.0)
	hits[src] = int(hits.get(src, 0)) + 1
	if e_hp[i] <= 0.0:
		_killed(i)


func stun(i: int, s: float) -> void:
	e_stun[i] = maxf(e_stun[i], s * (0.3 if is_boss(e_kind[i]) else 1.0))


func _killed(i: int) -> void :
	kills += 1
	night_kills += 1
	var k: = e_kind[i]
	kills_by[k] = int(kills_by.get(k, 0)) + 1
	var p: = e_pos[i]
	if is_boss(k):
		boss_alive -= 1
		bosses_dead.append(k)
		for j in 8:
			drop(p + Vector2(cos(j * 0.8), sin(j * 0.8)) * 40.0, 5)
		add_fx(p, 0.9, 4, 90.0)
		if k == 17 and dark_boss:
			dark_boss = false
			_light()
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


# fx: [pos, t, vida, tipo, raio, (alvo)]
#   0 puff  1 estouro  2 faísca  3 anel dourado  4 chefe caiu  5 terra
#   6 raio  7 badalada  8 mugido/arroto  9 fumaça roxa  10 fumaça do pato
func add_fx(p: Vector2, life: float, kind: int, r: float, to: = Vector2.ZERO) -> void :
	if fx_on and fx.size() < 90:
		fx.append([p, 0.0, life, kind, r, to])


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
	var left: float = float(wt.get(id, 0.4)) - dt
	if left > 0.0:
		wt[id] = left
		return false
	wt[id] = cd
	return true


func shoot(kind: int, from: Vector2, vel: Vector2, life: float, dmg: float, r: = 6.0, pierce: = 0) -> void :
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
	p_pierce.append(pierce)


func fork_r() -> float:
	return (108.0 if int(lv.get("forcado", 0)) >= 4 else 92.0) + (16.0 if shop_lv("forcado") >= 3 else 0.0)


func spray_range() -> float:
	return _f(W_REG_RANGE, maxi(1, int(lv.get("regador", 1))))


func pim_len() -> float:
	return _f(W_PIM_LEN, maxi(1, int(lv.get("pimenta", 1))))


func pim_beams() -> int:
	var l: = int(lv.get("pimenta", 0))
	if l <= 0:
		return 0
	return _i(W_PIM_N, l) + (1 if shop_lv("pimenta") >= 3 else 0)


func foice_reach() -> float:
	return _f(W_FOI_REACH, maxi(1, int(lv.get("foice", 1)))) + (60.0 if shop_lv("foice") >= 3 else 0.0)


func _weapons(dt: float) -> void :
	var l: int = int(lv.get("bodoque", 0))
	if l > 0 and float(wt.get("bodoque", 0.0)) - dt <= 0.0:
		var tg: = nearest(pos, reach(480.0))
		if tg >= 0:
			_ready_w("bodoque", dt, _f(W_BOD_CD, l))
			var dir: = (e_pos[tg] - pos).normalized()
			var n: = _i(W_BOD_N, l) + (1 if has_power("palha_dupla") else 0)
			for s in n:
				shoot(0, pos, dir.rotated((s - (n - 1) * 0.5) * 0.18) * 560.0, 1.0, _f(W_BOD_DMG, l), 5.0, 1 if shop_lv("bodoque") >= 3 else 0)
	elif l > 0:
		wt["bodoque"] = float(wt.get("bodoque", 0.0)) - dt
	l = int(lv.get("forcado", 0))
	if l > 0:
		fork_a += dt * 3.3
		var nf: = l + (1 if shop_lv("forcado") >= 5 else 0)
		var dmg: = _f(W_FORK_DMG, l)
		var fr: = fork_r()
		var hit_r: = 24.0 + (8.0 if shop_lv("forcado") >= 3 else 0.0)
		for f in nf:
			var fp: = pos + Vector2.RIGHT.rotated(fork_a + TAU * f / nf) * fr
			for j in near(fp, 50.0):
				if alive(j) and e_cd[j] <= 0.0 and (e_pos[j] - fp).length() < K_R[e_kind[j]] + hit_r:
					e_cd[j] = 0.35
					hurt(j, dmg, (e_pos[j] - pos).normalized() * 260.0, "forcado")
	l = int(lv.get("ovo", 0))
	if l > 0 and _ready_w("ovo", dt, _f(W_OVO_CD, l)):
		var cand: = []
		var rr: = reach(420.0)
		for j in e_pos.size():
			if alive(j) and (e_pos[j] - pos).length_squared() < rr * rr:
				cand.append(j)
		var ne: = _i(W_OVO_N, l) + (1 if has_power("ovo_duplo") else 0)
		var er: = _f(W_OVO_R, l) * (1.25 if has_power("ovo_duplo") else 1.0)
		for s in ne:
			if cand.is_empty():
				break
			var j: int = cand[rng.randi() % cand.size()]
			shoot(1, pos, e_pos[j], 0.65, _f(W_OVO_DMG, l), er)
	l = int(lv.get("regador", 0))
	if l > 0:
		if spray_t <= 0.0 and _ready_w("regador", dt, _f(W_REG_CD, l)):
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
				var dmg: = _f(W_REG_DMG, l)
				var cone: = 0.55 if shop_lv("regador") < 5 else 0.75
				for j in near(pos, rr + 20.0):
					if not alive(j):
						continue
					var d: = e_pos[j] - pos
					var dl: = d.length()
					if dl < rr + K_R[e_kind[j]] and absf(d.angle_to(spray_dir)) < cone:
						e_slow[j] = 1.0
						e_burn[j] = maxf(e_burn[j], 2.0)
						hurt(j, dmg, d / maxf(dl, 1.0) * 70.0, "regador")
	l = int(lv.get("espiga", 0))
	if l > 0 and _ready_w("espiga", dt, _f(W_ESP_CD, l)):
		for s in l:
			var a: = face.angle() + (s - (l - 1) * 0.5) * 0.7 + PI
			shoot(2, pos, Vector2.RIGHT.rotated(a) * 300.0, 3.0, _f(W_ESP_DMG, l), 9.0, 1 if shop_lv("espiga") >= 3 else 0)
	l = int(lv.get("cerca", 0))
	if l > 0 and _ready_w("cerca", dt, _f(W_CER_CD, l)):
		f_pos.clear()
		f_life.clear()
		f_max.clear()
		var np: = _i(W_CER_N, l)
		var life: = _f(W_CER_LIFE, l)
		for s in np:
			f_pos.append(pos + Vector2.RIGHT.rotated(TAU * s / np) * 125.0)
			f_life.append(life)
			f_max.append(life)
	l = int(lv.get("abobora", 0))
	if l > 0 and _ready_w("abobora", dt, _f(W_ABO_CD, l)):
		var tg: = nearest(pos, reach(400.0))
		var base: = (e_pos[tg] - pos).angle() if tg >= 0 else rng.randf() * TAU
		var na: = _i(W_ABO_N, l)
		for s in na:
			shoot(3, pos, Vector2.RIGHT.rotated(base + s * TAU / na) * 250.0, 3.0, _f(W_ABO_DMG, l), _f(W_ABO_R, l))
	l = int(lv.get("foice", 0))
	if l > 0 and _ready_w("foice", dt, _f(W_FOI_CD, l)):
		var tg: = nearest(pos, reach(420.0))
		var base: = (e_pos[tg] - pos).angle() if tg >= 0 else face.angle()
		var nfo: = _i(W_FOI_N, l)
		for s in nfo:
			# p_vel guarda a direção; o caminho é calculado em _projectiles
			shoot(4, pos, Vector2.RIGHT.rotated(base + (s - (nfo - 1) * 0.5) * 0.6), 1.5 if shop_lv("foice") < 3 else 1.3, _f(W_FOI_DMG, l), 20.0)
	l = int(lv.get("sino", 0))
	if l > 0 and _ready_w("sino", dt, _f(W_SINO_CD, l)):
		var r: = _f(W_SINO_R, l)
		var st: = _f(W_SINO_STUN, l) + (0.8 if shop_lv("sino") >= 3 else 0.0)
		for j in near(pos, r + 30.0):
			if alive(j) and (e_pos[j] - pos).length() < r + K_R[e_kind[j]]:
				stun(j, st)
				hurt(j, _f(W_SINO_DMG, l), (e_pos[j] - pos).normalized() * 160.0, "sino")
		add_fx(pos, 0.55, 7, r)
	var nb: = pim_beams()
	if nb > 0:
		var tg: = nearest(pos, pim_len() + 60.0)
		if tg >= 0:
			pim_a = lerp_angle(pim_a, (e_pos[tg] - pos).angle(), minf(1.0, 3.0 * dt))
		else:
			pim_a += 2.0 * dt
		pim_tick -= dt
		if pim_tick <= 0.0:
			pim_tick = 0.12
			var ln: = pim_len()
			var dmg: = _f(W_PIM_DMG, int(lv["pimenta"]))
			for b in nb:
				var dir: = Vector2.RIGHT.rotated(pim_a + TAU * b / nb)
				for j in near(pos + dir * ln * 0.5, ln * 0.5 + 30.0):
					if not alive(j):
						continue
					var d: = e_pos[j] - pos
					var along: = d.dot(dir)
					if along > 0.0 and along < ln + K_R[e_kind[j]] and absf(d.cross(dir)) < 20.0 + K_R[e_kind[j]]:
						e_burn[j] = maxf(e_burn[j], 1.5)
						hurt(j, dmg, dir * 40.0, "pimenta")


# ---------------------------------------------------------------- poderes dos heróis

func _cd(id: String, dt: float, cd: float) -> bool:
	var left: float = float(ab.get(id, cd * 0.5)) - dt
	if left > 0.0:
		ab[id] = left
		return false
	ab[id] = cd
	return true


func _powers(dt: float) -> void :
	match hero:
		"espantalho":
			if has_power("rei_da_horta") and hp >= max_hp * 0.95:
				# vida cheia: as pragas em volta fogem de medo
				for j in near(pos, 170.0):
					if alive(j) and not is_boss(e_kind[j]):
						var d: = e_pos[j] - pos
						if d.length() < 170.0:
							e_kb[j] = d.normalized() * 260.0
		"heroi_vaca":
			if has_power("muu_atordoante") and _cd("muu", dt, 7.0):
				for j in near(pos, 220.0):
					if alive(j) and (e_pos[j] - pos).length() < 190.0 + K_R[e_kind[j]]:
						stun(j, 1.6)
						hurt(j, 6.0, (e_pos[j] - pos).normalized() * 200.0, "heroi")
				add_fx(pos, 0.7, 8, 190.0)
				news.append("muu")
			if has_power("estouro") and dash_t <= 0.0 and _cd("estouro", dt, 10.0):
				_dash(face, speed * 3.2, 0.7)
		"heroi_pato":
			if has_power("bomba_fumaca") and invis_t <= 0.0 and (hp < max_hp * 0.6 or near(pos, 90.0).size() >= 6):
				if _cd("fumaca", dt, 11.0):
					invis_t = 2.2
					add_fx(pos, 0.9, 10, 90.0)
			elif has_power("bomba_fumaca"):
				ab["fumaca"] = maxf(0.0, float(ab.get("fumaca", 0.0)) - dt)
			if has_power("mil_penas") and _cd("penas", dt, 5.0):
				for s in 14:
					shoot(6, pos, Vector2.RIGHT.rotated(TAU * s / 14.0 + t) * 520.0, 0.9, 14.0, 6.0, 2)
		"galinha":
			# ovos-mina pelo caminho
			if _cd("mina", dt, 1.5 if has_power("ovo_duplo") else 2.4):
				shoot(5, pos + Vector2(0, 10), Vector2.ZERO, 9.0, 28.0 + 3.0 * hero_lv, 70.0)
			if has_power("chuva_ovos") and _cd("chuva", dt, 8.0):
				for s in 10:
					var tg: = pos + Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf_range(60.0, 280.0)
					var j: = nearest(tg, 120.0)
					if j >= 0:
						tg = e_pos[j]
					shoot(1, pos, tg, 0.6 + 0.05 * s, 30.0, 80.0)
		"porco":
			if has_power("arroto") and _cd("arroto", dt, 6.0):
				for j in near(pos, 180.0):
					if alive(j) and (e_pos[j] - pos).length() < 150.0 + K_R[e_kind[j]]:
						hurt(j, 25.0, (e_pos[j] - pos).normalized() * 320.0, "heroi")
				add_fx(pos, 0.6, 8, 150.0)
		"bode":
			if dash_t <= 0.0 and _cd("investida", dt, 1.7 if has_power("chifrada_dupla") else 3.0):
				var tg: = nearest(pos, 320.0)
				if tg >= 0:
					_dash((e_pos[tg] - pos).normalized(), 640.0, 0.32)
				else:
					ab["investida"] = 0.3
		"coruja":
			if _cd("raio", dt, 1.3):
				var tg: = nearest(pos, 400.0)
				if tg >= 0:
					_bolt(pos + Vector2(0, -30), tg, 22.0)
					if has_power("corrente"):
						var hit: = [tg]
						var last: = tg
						for c in 3:
							var nx: = -1
							var bd: = 160.0 * 160.0
							for j in near(e_pos[last], 160.0):
								if alive(j) and not j in hit and (e_pos[j] - e_pos[last]).length_squared() < bd:
									bd = (e_pos[j] - e_pos[last]).length_squared()
									nx = j
							if nx < 0:
								break
							_bolt(e_pos[last], nx, 15.0)
							hit.append(nx)
							last = nx
			if has_power("tempestade") and _cd("tempestade", dt, 9.0):
				var cand: = []
				for j in e_pos.size():
					if alive(j) and (e_pos[j] - pos).length_squared() < 600.0 * 600.0:
						cand.append(j)
				for s in 12:
					if cand.is_empty():
						break
					var j: int = cand.pop_at(rng.randi() % cand.size())
					_bolt(e_pos[j] + Vector2(rng.randf_range(-40, 40), -420.0), j, 30.0)


func _bolt(from: Vector2, j: int, dmg: float) -> void :
	add_fx(from, 0.28, 6, 0.0, e_pos[j])
	stun(j, 0.25)
	hurt(j, dmg, Vector2.ZERO, "heroi")


func _dash(dir: Vector2, spd: float, dur: float) -> void :
	dash_dir = dir if dir.length() > 0.1 else Vector2.RIGHT
	dash_speed = spd
	dash_t = dur
	invuln_t = maxf(invuln_t, dur + 0.1)
	add_fx(pos, 0.4, 0, 30.0)


func _dash_hits() -> void :
	var dmg: = 60.0 if hero == "heroi_vaca" else 35.0
	for j in near(pos, 60.0):
		if alive(j) and e_cd[j] <= 0.0 and (e_pos[j] - pos).length() < K_R[e_kind[j]] + PR + 14.0:
			e_cd[j] = 0.5
			if has_power("chifrada_dupla"):
				stun(j, 1.0)
			hurt(j, dmg, ((e_pos[j] - pos).normalized() + dash_dir).normalized() * 480.0, "heroi")


func _dash_end() -> void :
	if hero == "bode" and has_power("rolo_compressor"):
		for j in near(pos, 160.0):
			if alive(j) and (e_pos[j] - pos).length() < 130.0 + K_R[e_kind[j]]:
				hurt(j, 45.0, (e_pos[j] - pos).normalized() * 300.0, "heroi")
		add_fx(pos, 0.5, 5, 130.0)


# ---------------------------------------------------------------- projéteis
# tipos: 0 grão  1 ovo (lob)  2 espiga  3 abóbora  4 foice  5 ovo-mina  6 pena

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
				_boom(p_pos[i], p_r[i], p_dmg[i], "ovo")
			continue
		if k == 4:
			# foice: vai e volta para o herói
			var u: = 1.0 - p_life[i] / p_max[i]
			var dir: = p_vel[i]
			var side: = Vector2( - dir.y, dir.x)
			var rch: = foice_reach()
			p_pos[i] = pos + dir * rch * sin(u * PI) + side * rch * 0.3 * sin(u * TAU)
			var fp: = p_pos[i]
			for j in near(fp, 60.0):
				if alive(j) and e_cd[j] <= 0.0 and (e_pos[j] - fp).length() < K_R[e_kind[j]] + p_r[i]:
					e_cd[j] = 0.3
					hurt(j, p_dmg[i], dir * 160.0, "foice")
			continue
		if k == 5:
			var mp: = p_pos[i]
			var boom: = p_life[i] <= 0.0
			if not boom and p_max[i] - p_life[i] > 0.4:
				for j in near(mp, 40.0):
					if alive(j) and (e_pos[j] - mp).length() < K_R[e_kind[j]] + 14.0:
						boom = true
						break
			if boom:
				p_life[i] = 0.0
				_boom(mp, p_r[i] * (1.3 if has_power("ovo_duplo") else 1.0), p_dmg[i], "heroi")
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
			if p_life[i] <= 0.0 and shop_lv("abobora") >= 3:
				_boom(p, 70.0, p_dmg[i] * 0.8, "abobora")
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
				elif p_pierce[i] > 0:
					if e_cd[j] <= 0.0:
						e_cd[j] = 0.2
						p_pierce[i] -= 1
						hurt(j, p_dmg[i], v.normalized() * 90.0, _src(k))
				else:
					hurt(j, p_dmg[i], v.normalized() * 90.0, _src(k))
					p_life[i] = 0.0
					if fx_on:
						add_fx(p, 0.2, 2, 8.0)
					break


static func _src(k: int) -> String:
	match k:
		0:
			return "bodoque"
		2:
			return "espiga"
	return "heroi"


func _boom(c: Vector2, rr: float, dmg: float, src: String) -> void :
	for j in near(c, rr + 50.0):
		if alive(j) and (e_pos[j] - c).length() < rr + K_R[e_kind[j]]:
			hurt(j, dmg, (e_pos[j] - c).normalized() * 200.0, src)
	add_fx(c, 0.45, 1, rr)


func _fences(dt: float) -> void :
	if f_pos.is_empty():
		return
	var l: int = maxi(1, int(lv.get("cerca", 1)))
	var dmg: = _f(W_CER_DMG, l)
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
	if invuln_t > 0.0 or invis_t > 0.0 or dash_t > 0.0:
		return
	for j in near(pos, 80.0):
		if not alive(j):
			continue
		var k: = e_kind[j]
		if (e_pos[j] - pos).length() < K_R[k] + PR:
			hp -= K_DPS[k] * pim_dmg * (boss_dmg if is_boss(k) else 1.0) * dt * (1.0 - armor)
			hurt_t = 0.25
			if k == 14:
				slow_t = maxf(slow_t, 0.8)


func _gems(dt: float) -> void :
	var i: = 0
	while i < g_pos.size():
		var d: = pos - g_pos[i]
		var l: = d.length()
		if l < 24.0:
			var v: int = g_val[i]
			xp += int(round(v * pace * xp_k))
			if hero == "porco":
				# o Porco Glutão cura comendo
				var heal: = float(v) * (2.0 if has_power("banquete") else 1.0)
				if has_power("banquete") and eaten < 150.0:
					var gain: = minf(0.3 * v, 150.0 - eaten)
					eaten += gain
					max_hp += gain
				hp = minf(max_hp, hp + heal)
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
		choices = roll_choices()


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
		choices = roll_choices()


func _cleanup() -> void :
	var i: = e_pos.size() - 1
	while i >= 0:
		if e_hp[i] <= 0.0:
			var last: = e_pos.size() - 1
			if i != last:
				e_pos[i] = e_pos[last]; e_kb[i] = e_kb[last]; e_aux[i] = e_aux[last]; e_hp[i] = e_hp[last]; e_max[i] = e_max[last]
				e_kind[i] = e_kind[last]; e_t[i] = e_t[last]; e_flash[i] = e_flash[last]; e_cd[i] = e_cd[last]
				e_slow[i] = e_slow[last]; e_stun[i] = e_stun[last]; e_burn[i] = e_burn[last]; e_cell[i] = e_cell[last]; e_tgt[i] = e_tgt[last]
			e_pos.resize(last); e_kb.resize(last); e_aux.resize(last); e_hp.resize(last); e_max.resize(last); e_kind.resize(last)
			e_t.resize(last); e_flash.resize(last); e_cd.resize(last); e_slow.resize(last); e_stun.resize(last); e_burn.resize(last)
			e_cell.resize(last); e_tgt.resize(last)
		i -= 1
	i = p_pos.size() - 1
	while i >= 0:
		if p_life[i] <= 0.0 or (p_kind[i] in [0, 6] and (p_pos[i] - pos).length_squared() > 1200.0 * 1200.0):
			var last: = p_pos.size() - 1
			if i != last:
				p_pos[i] = p_pos[last]; p_vel[i] = p_vel[last]; p_from[i] = p_from[last]; p_kind[i] = p_kind[last]
				p_life[i] = p_life[last]; p_max[i] = p_max[last]; p_dmg[i] = p_dmg[last]; p_r[i] = p_r[last]; p_pierce[i] = p_pierce[last]
			p_pos.resize(last); p_vel.resize(last); p_from.resize(last); p_kind.resize(last)
			p_life.resize(last); p_max.resize(last); p_dmg.resize(last); p_r.resize(last); p_pierce.resize(last)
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
