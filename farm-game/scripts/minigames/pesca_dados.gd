extends RefCounted

# ============================================================================
# PESCARIA — dados e regras puras (Fase 6)
# ============================================================================
# Tudo aqui é estático e determinístico (sem nó, sem estado global), para o
# jogo (pesca.gd), os testes e o robô usarem as MESMAS regras:
#   - 8 águas (4 de sempre + 4 de bônus: gelo, caverna, pântano, nuvens),
#     45 espécies (38 peixes + 7 chefes);
#   - 7 pescadores (ROSTER) com jeito próprio e poderes nos níveis 5 e 10;
#   - 20 equipamentos (GEAR): 6 varas, 8 iscas, 4 barcos, molinete e rede;
#   - make_kit(): junta herói + equipamentos + Pimenta num dicionário de
#     multiplicadores que a briga e o sorteio leem;
#   - gen_run(): a partida sorteada pela semente (pontos/águas, clima,
#     eventos, chefe do meio e chefe final);
#   - fight_new()/fight_step(): a briga da faixa verde, com os golpes de cada
#     chefe (polvo rouba, enguia dá choque, baleia dorme e acorda...);
#   - sim_run(): a partida inteira jogada pelo robô (testes e balanço).
# ============================================================================

const DT: = 1.0 / 30.0

# ---------------------------------------------------------------- águas

# índice = posição em FISH. bonus = água de bônus (prêmio maior, aparece menos).
const WATERS: = [
	{"id": "lago", "name": "Lago da Fazenda", "bg": Color(0.2, 0.4, 0.2), "accent": Color(0.45, 0.85, 0.35), "bonus": false},
	{"id": "rio", "name": "Rio Corredeira", "bg": Color(0.14, 0.32, 0.3), "accent": Color(0.35, 0.82, 0.75), "bonus": false},
	{"id": "mar", "name": "Mar Aberto", "bg": Color(0.1, 0.2, 0.42), "accent": Color(0.4, 0.68, 1.0), "bonus": false},
	{"id": "palacio", "name": "Lagoa do Palácio", "bg": Color(0.32, 0.16, 0.36), "accent": Color(0.98, 0.74, 0.2), "bonus": false},
	{"id": "gelo", "name": "Buraco no Gelo", "bg": Color(0.36, 0.5, 0.66), "accent": Color(0.55, 0.85, 1.0), "bonus": true,
		"desc": "Peixe lento, faixa escorrega"},
	{"id": "caverna", "name": "Caverna Brilhante", "bg": Color(0.14, 0.1, 0.22), "accent": Color(0.66, 0.46, 0.95), "bonus": true,
		"desc": "Peixe some longe da faixa"},
	{"id": "pantano", "name": "Pântano Borbulhante", "bg": Color(0.2, 0.26, 0.12), "accent": Color(0.6, 0.72, 0.25), "bonus": true,
		"desc": "Lama: a faixa sobe devagar"},
	{"id": "nuvens", "name": "Lago nas Nuvens", "bg": Color(0.5, 0.62, 0.9), "accent": Color(1.0, 0.72, 0.88), "bonus": true,
		"desc": "Faixa flutua, prêmio x2"},
]
const W_LAGO: = 0
const W_RIO: = 1
const W_MAR: = 2
const W_PALACIO: = 3
const W_GELO: = 4
const W_CAVERNA: = 5
const W_PANTANO: = 6
const W_NUVENS: = 7
const MAIN_WATERS: = [0, 1, 2, 3]
const BONUS_WATERS: = [4, 5, 6, 7]

# física de cada água (multiplicadores da briga)
const WATER_FX: = {
	4: {"speed": 0.9, "grav": 0.8},
	5: {"dark": true},
	6: {"up": 0.85, "speed": 1.05},
	7: {"grav": 0.72, "prize": 2.0},
}
const BONUS_POINTS: = 1.5

# ---------------------------------------------------------------- raridades e movimentos

const RARITY: = {
	"comum": {"name": "Comum", "weight": 70, "zone": 0.3, "speed": 1.0, "gain": 0.24, "loss": 0.16, "bite": 1.0,
		"peixe": 1, "moedas": 0, "points": 10, "color": Color(0.36, 0.72, 0.28)},
	"rara": {"name": "Rara", "weight": 24, "zone": 0.25, "speed": 1.4, "gain": 0.2, "loss": 0.19, "bite": 0.8,
		"peixe": 0, "moedas": 30, "points": 30, "color": Color(0.22, 0.52, 0.92)},
	"lendaria": {"name": "Lendária", "weight": 6, "zone": 0.2, "speed": 1.75, "gain": 0.17, "loss": 0.22, "bite": 0.65,
		"peixe": 0, "moedas": 100, "points": 100, "color": Color(0.95, 0.62, 0.08)},
	"chefe": {"name": "Chefe", "weight": 0, "zone": 0.24, "speed": 1.3, "gain": 0.105, "loss": 0.14, "bite": 1.2,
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
	"polvo": {"every": [0.6, 1.1], "jump": 0.5, "agil": 5.0, "far": false},
	"enguia": {"every": [0.4, 0.8], "jump": 0.5, "agil": 7.0, "far": false},
	"baleia": {"every": [1.6, 2.6], "jump": 0.5, "agil": 3.0, "far": true},
}
const FISH_V: = 0.45

# ---------------------------------------------------------------- espécies (45)

const FISH: = [
	[ # 0 lago
		{"id": "lambari", "name": "Lambari Preguiçoso", "rarity": "comum", "move": "preguica", "color": Color(0.85, 0.88, 0.9), "color2": Color(0.98, 0.78, 0.3), "size": 0.8, "kg": [0.05, 0.25]},
		{"id": "tilapia", "name": "Tilápia Fofoqueira", "rarity": "comum", "move": "zigue", "color": Color(0.62, 0.66, 0.78), "color2": Color(0.95, 0.55, 0.6), "size": 0.95, "kg": [0.3, 1.6]},
		{"id": "piaba", "name": "Piaba Ansiosa", "rarity": "comum", "move": "pulinho", "color": Color(0.98, 0.7, 0.3), "color2": Color(0.95, 0.4, 0.2), "size": 0.7, "kg": [0.02, 0.12]},
		{"id": "bagre", "name": "Bagre Bigodudo", "rarity": "rara", "move": "mergulho", "color": Color(0.62, 0.48, 0.34), "color2": Color(0.42, 0.3, 0.22), "size": 1.1, "deco": "bigode", "kg": [1.0, 4.0]},
		{"id": "traira", "name": "Traíra Mal-Humorada", "rarity": "rara", "move": "zigue", "color": Color(0.5, 0.55, 0.3), "color2": Color(0.32, 0.36, 0.18), "size": 1.0, "deco": "bravo", "kg": [0.8, 3.0]},
		{"id": "pacu", "name": "Pacu Sorridente", "rarity": "lendaria", "move": "doida", "color": Color(0.55, 0.6, 0.66), "color2": Color(0.95, 0.45, 0.3), "size": 1.15, "deco": "dente", "kg": [3.0, 9.0]},
		{"id": "bagre_rabugento", "name": "Bagre Rabugento", "rarity": "chefe", "move": "rabugento", "color": Color(0.5, 0.4, 0.3), "color2": Color(0.32, 0.22, 0.16), "size": 1.45, "deco": "rabugento", "kg": [14.0, 22.0], "df": {"zone": 0.23, "speed": 1.1, "loss": 0.15}},
	],
	[ # 1 rio
		{"id": "piau", "name": "Piau Pirueta", "rarity": "comum", "move": "zigue", "color": Color(0.78, 0.8, 0.7), "color2": Color(0.3, 0.3, 0.35), "size": 0.85, "kg": [0.2, 1.2]},
		{"id": "mandi", "name": "Mandi Bigodinho", "rarity": "comum", "move": "pulinho", "color": Color(0.9, 0.8, 0.45), "color2": Color(0.45, 0.38, 0.25), "size": 0.75, "deco": "bigode", "kg": [0.1, 0.5]},
		{"id": "curimba", "name": "Curimbatá Sonolento", "rarity": "comum", "move": "preguica", "color": Color(0.7, 0.72, 0.78), "color2": Color(0.92, 0.55, 0.35), "size": 0.95, "kg": [0.5, 2.5]},
		{"id": "dourado", "name": "Dourado Exibido", "rarity": "rara", "move": "mergulho", "color": Color(1.0, 0.78, 0.2), "color2": Color(0.95, 0.5, 0.15), "size": 1.1, "kg": [2.0, 8.0]},
		{"id": "pintado", "name": "Pintado Pintor", "rarity": "rara", "move": "zigue", "color": Color(0.72, 0.74, 0.8), "color2": Color(0.22, 0.24, 0.3), "size": 1.1, "deco": "pintas", "kg": [3.0, 10.0]},
		{"id": "piraiba", "name": "Piraíba Saltitante", "rarity": "lendaria", "move": "doida", "color": Color(0.5, 0.56, 0.62), "color2": Color(0.92, 0.92, 0.85), "size": 1.25, "deco": "bigode", "kg": [15.0, 40.0]},
		{"id": "dourado_relampago", "name": "Dourado Relâmpago", "rarity": "chefe", "move": "relampago", "color": Color(1.0, 0.85, 0.25), "color2": Color(0.95, 0.42, 0.1), "size": 1.4, "deco": "raio", "kg": [25.0, 35.0], "df": {"zone": 0.22, "speed": 1.45, "loss": 0.18}},
	],
	[ # 2 mar
		{"id": "sardinha", "name": "Sardinha Apertada", "rarity": "comum", "move": "zigue", "color": Color(0.78, 0.82, 0.88), "color2": Color(0.35, 0.45, 0.65), "size": 0.75, "kg": [0.05, 0.2]},
		{"id": "robalo", "name": "Robalo Bocejador", "rarity": "comum", "move": "preguica", "color": Color(0.75, 0.8, 0.75), "color2": Color(0.3, 0.38, 0.32), "size": 1.0, "kg": [1.0, 5.0]},
		{"id": "cavala", "name": "Cavala Saltitona", "rarity": "comum", "move": "pulinho", "color": Color(0.45, 0.65, 0.85), "color2": Color(0.18, 0.3, 0.5), "size": 0.9, "deco": "pintas", "kg": [0.5, 2.0]},
		{"id": "garoupa", "name": "Garoupa Ranzinza", "rarity": "rara", "move": "mergulho", "color": Color(0.8, 0.45, 0.35), "color2": Color(0.5, 0.25, 0.2), "size": 1.2, "deco": "bravo", "kg": [5.0, 20.0]},
		{"id": "peixe_espada", "name": "Peixe-Espada Esgrimista", "rarity": "rara", "move": "zigue", "color": Color(0.82, 0.86, 0.95), "color2": Color(0.4, 0.45, 0.6), "size": 1.05, "deco": "espada", "kg": [2.0, 6.0]},
		{"id": "marlim", "name": "Marlim Metido", "rarity": "lendaria", "move": "doida", "color": Color(0.25, 0.4, 0.75), "color2": Color(0.55, 0.85, 1.0), "size": 1.3, "deco": "espada", "kg": [60.0, 150.0]},
		{"id": "tubarao", "name": "Tubarão Banguela", "rarity": "chefe", "move": "onda", "color": Color(0.55, 0.62, 0.7), "color2": Color(0.92, 0.94, 0.96), "size": 1.55, "deco": "dente", "kg": [200.0, 300.0], "df": {"zone": 0.2, "speed": 2.1, "loss": 0.19}},
	],
	[ # 3 palácio
		{"id": "kinguio", "name": "Kinguio Bochechudo", "rarity": "comum", "move": "pulinho", "color": Color(1.0, 0.55, 0.2), "color2": Color(1.0, 0.85, 0.6), "size": 0.75, "kg": [0.05, 0.3]},
		{"id": "koi", "name": "Carpa Koi Vaidosa", "rarity": "comum", "move": "preguica", "color": Color(0.98, 0.95, 0.9), "color2": Color(0.92, 0.3, 0.2), "size": 1.0, "deco": "pintas", "kg": [1.0, 4.0]},
		{"id": "betta", "name": "Peixe-Leque Fofoqueiro", "rarity": "comum", "move": "zigue", "color": Color(0.55, 0.35, 0.85), "color2": Color(0.95, 0.35, 0.55), "size": 0.8, "kg": [0.02, 0.1]},
		{"id": "esturjao", "name": "Esturjão do Conde", "rarity": "rara", "move": "mergulho", "color": Color(0.5, 0.52, 0.5), "color2": Color(0.85, 0.8, 0.65), "size": 1.2, "deco": "bigode", "kg": [10.0, 40.0]},
		{"id": "baiacu", "name": "Baiacu Real", "rarity": "rara", "move": "pulinho", "color": Color(0.95, 0.85, 0.5), "color2": Color(0.6, 0.45, 0.25), "size": 0.95, "deco": "espinho", "kg": [0.5, 2.0]},
		{"id": "dragao", "name": "Dragão-d'água Dourado", "rarity": "lendaria", "move": "doida", "color": Color(1.0, 0.8, 0.25), "color2": Color(0.85, 0.25, 0.25), "size": 1.3, "deco": "chifre", "kg": [20.0, 50.0]},
		{"id": "carpa_imperador", "name": "Carpa do Imperador", "rarity": "chefe", "move": "imperador", "color": Color(1.0, 0.62, 0.15), "color2": Color(1.0, 0.95, 0.85), "size": 1.5, "deco": "coroa", "kg": [40.0, 60.0], "df": {"zone": 0.26, "speed": 1.2, "loss": 0.16}},
	],
	[ # 4 gelo (bônus)
		{"id": "bacalhau", "name": "Bacalhau Friorento", "rarity": "comum", "move": "preguica", "color": Color(0.72, 0.76, 0.7), "color2": Color(0.85, 0.25, 0.25), "size": 1.0, "deco": "cachecol", "kg": [1.0, 6.0]},
		{"id": "peixe_gelo", "name": "Peixe-Gelo Transparente", "rarity": "comum", "move": "zigue", "color": Color(0.78, 0.92, 1.0), "color2": Color(0.5, 0.75, 0.95), "size": 0.85, "deco": "gelo", "kg": [0.2, 1.0]},
		{"id": "salmao", "name": "Salmão Saltador", "rarity": "rara", "move": "mergulho", "color": Color(0.98, 0.55, 0.45), "color2": Color(0.55, 0.6, 0.7), "size": 1.1, "deco": "pintas", "kg": [3.0, 12.0]},
		{"id": "narval", "name": "Narval Desafinado", "rarity": "lendaria", "move": "doida", "color": Color(0.7, 0.74, 0.86), "color2": Color(0.45, 0.5, 0.65), "size": 1.3, "deco": "chifre_narval", "kg": [80.0, 160.0]},
	],
	[ # 5 caverna (bônus)
		{"id": "peixe_cego", "name": "Peixe-Cego Tateador", "rarity": "comum", "move": "preguica", "color": Color(0.95, 0.85, 0.88), "color2": Color(0.8, 0.6, 0.7), "size": 0.85, "deco": "cego", "kg": [0.1, 0.8]},
		{"id": "lanterna", "name": "Peixe-Lanterna Medroso", "rarity": "comum", "move": "zigue", "color": Color(0.32, 0.3, 0.42), "color2": Color(0.95, 0.95, 0.4), "size": 0.9, "deco": "lanterna", "kg": [0.3, 1.5]},
		{"id": "bagre_cristal", "name": "Bagre de Cristal", "rarity": "rara", "move": "mergulho", "color": Color(0.7, 0.55, 0.95), "color2": Color(0.45, 0.85, 0.95), "size": 1.1, "deco": "cristal", "kg": [2.0, 9.0]},
		{"id": "celacanto", "name": "Celacanto Vovô", "rarity": "lendaria", "move": "doida", "color": Color(0.3, 0.38, 0.55), "color2": Color(0.85, 0.85, 0.9), "size": 1.3, "deco": "oculos", "kg": [30.0, 90.0]},
		{"id": "polvo_ladrao", "name": "Polvo Ladrão", "rarity": "chefe", "move": "polvo", "color": Color(0.85, 0.35, 0.55), "color2": Color(0.55, 0.18, 0.38), "size": 1.5, "shape": "polvo", "kg": [30.0, 55.0], "df": {"zone": 0.21, "speed": 1.65, "loss": 0.2}},
	],
	[ # 6 pântano (bônus)
		{"id": "jeju", "name": "Jeju Lamacento", "rarity": "comum", "move": "pulinho", "color": Color(0.45, 0.42, 0.25), "color2": Color(0.3, 0.5, 0.2), "size": 0.85, "deco": "musgo", "kg": [0.2, 1.2]},
		{"id": "piranha", "name": "Piranha Fofinha", "rarity": "rara", "move": "zigue", "color": Color(0.6, 0.62, 0.7), "color2": Color(0.92, 0.25, 0.2), "size": 0.9, "deco": "dente", "kg": [0.3, 1.5]},
		{"id": "pirarucu", "name": "Pirarucu Gigante", "rarity": "lendaria", "move": "doida", "color": Color(0.45, 0.5, 0.35), "color2": Color(0.85, 0.25, 0.2), "size": 1.35, "deco": "escamas", "kg": [60.0, 200.0]},
		{"id": "enguia_eletrica", "name": "Enguia Elétrica", "rarity": "chefe", "move": "enguia", "color": Color(0.35, 0.55, 0.3), "color2": Color(1.0, 0.92, 0.25), "size": 1.5, "shape": "enguia", "kg": [15.0, 25.0], "df": {"zone": 0.24, "speed": 1.25, "loss": 0.18}},
	],
	[ # 7 nuvens (bônus)
		{"id": "voador", "name": "Peixe-Voador Tagarela", "rarity": "comum", "move": "pulinho", "color": Color(0.55, 0.75, 0.98), "color2": Color(1.0, 1.0, 1.0), "size": 0.85, "deco": "asas", "kg": [0.2, 1.0]},
		{"id": "truta_arco", "name": "Truta Arco-Íris", "rarity": "rara", "move": "zigue", "color": Color(0.85, 0.9, 0.95), "color2": Color(0.95, 0.4, 0.6), "size": 1.0, "deco": "arco", "kg": [1.0, 5.0]},
		{"id": "pegaso", "name": "Peixe-Pégaso", "rarity": "lendaria", "move": "doida", "color": Color(1.0, 0.98, 0.95), "color2": Color(0.98, 0.78, 0.3), "size": 1.25, "deco": "pegaso", "kg": [10.0, 30.0]},
		{"id": "baleia_dorminhoca", "name": "Baleia Dorminhoca", "rarity": "chefe", "move": "baleia", "color": Color(0.45, 0.58, 0.85), "color2": Color(0.85, 0.9, 1.0), "size": 1.6, "shape": "baleia", "kg": [400.0, 800.0], "df": {"zone": 0.22, "speed": 1.6, "loss": 0.2}},
	],
]

# chefes: id -> água onde moram
const BOSS_HOME: = {"bagre_rabugento": 0, "dourado_relampago": 1, "tubarao": 2, "carpa_imperador": 3,
	"polvo_ladrao": 5, "enguia_eletrica": 6, "baleia_dorminhoca": 7}
const BOSS_ORDER: = ["bagre_rabugento", "dourado_relampago", "tubarao", "carpa_imperador", "polvo_ladrao", "enguia_eletrica", "baleia_dorminhoca"]
const BOSS_NAMES: = {"bagre_rabugento": "Bagre Rabugento", "dourado_relampago": "Dourado Relâmpago", "tubarao": "Tubarão Banguela",
	"carpa_imperador": "Carpa do Imperador", "polvo_ladrao": "Polvo Ladrão", "enguia_eletrica": "Enguia Elétrica",
	"baleia_dorminhoca": "Baleia Dorminhoca"}
const BOSS_TIP: = {
	"bagre_rabugento": "Mergulha fundo de repente",
	"dourado_relampago": "Rápido como um raio",
	"tubarao": "Puxa a faixa para baixo",
	"carpa_imperador": "Muda de jeito a cada marco",
	"polvo_ladrao": "Rouba a barra se o peixe estiver fora da faixa",
	"enguia_eletrica": "Dá choque: a faixa encolhe e ele pula",
	"baleia_dorminhoca": "Dormindo enche rápido; acordada foge",
}
# Enguia só aparece com a Peixedex pela metade
const ENGUIA_DEX: = 0.5

# ---------------------------------------------------------------- clima e eventos

const MODS: = {
	"": {"name": "", "desc": ""},
	"chuva": {"name": "Chuva", "desc": "Mais peixes raros", "rara": 1.8, "lendaria": 2.0},
	"noite": {"name": "Noite", "desc": "Peixe some no escuro", "lendaria": 2.5, "bite": 0.8, "dark": true},
	"vento": {"name": "Vento", "desc": "O vento empurra a faixa", "wind": 1.0},
}
const EVENTS: = {
	"": {"name": "", "desc": ""},
	"cardume": {"name": "Cardume!", "desc": "Mordem rápido, lances extras"},
	"tempestade": {"name": "Tempestade!", "desc": "Vento forte, mais raros"},
}
const SCHOOL_CASTS: = 2
const STORM: = {"wind": 1.5, "rara": 2.0, "lendaria": 2.2}

# ---------------------------------------------------------------- briga

const BAIT: = {"rara": 2.0, "lendaria": 2.5}
const ROD_K: = 1.25
const BELL_K: = 1.35
const UP_ACC: = 2.6
const GRAV: = 2.0
const ZONE_VMAX: = 1.3
const START_PROG: = 0.3
const FIGHT_MAX: = 30.0
const BOSS_MAX: = 60.0
const BOSS_MARKS: = 3
const CAST_T: = 0.7
const WAIT: = [1.3, 3.2]
const BOSS_CHANCES: = 3

# ---------------------------------------------------------------- pescadores (7)

# Atributos (pontos; 10 = normal):
#   forca   enche a barra mais rápido dentro da faixa
#   faixa   tamanho da faixa verde
#   sorte   chance de raros e lendários
#   reflexo tempo para fisgar quando a boia afunda
#   calma   a barra esvazia mais devagar fora da faixa
const ROSTER: = [
	{"id": "pato", "name": "Pato Pescador", "rarity": "comum", "lock": {},
		"base": {"forca": 10.0, "faixa": 10.0, "sorte": 2.0, "reflexo": 10.0, "calma": 2.0},
		"growth": {"forca": 0.6, "faixa": 0.6, "sorte": 0.4, "reflexo": 0.5, "calma": 0.4},
		"powers": {5: {"id": "pato_sorte", "name": "Quack da Sorte", "desc": "O primeiro peixe que escapa na partida não gasta linha."},
			10: {"id": "pato_ouro", "name": "Pato de Ouro", "desc": "Contra chefes, a barra já começa no 1º marco."}},
		"desc": "Equilibrado e prevenido: começa com uma linha a mais no carretel.", "look": "pato"},
	{"id": "urso", "name": "Urso", "rarity": "comum", "lock": {"lvl": 3},
		"base": {"forca": 16.0, "faixa": 8.0, "sorte": 0.0, "reflexo": 9.0, "calma": 0.0},
		"growth": {"forca": 1.2, "faixa": 0.3, "reflexo": 0.3, "calma": 0.3},
		"powers": {5: {"id": "patada", "name": "Patada", "desc": "Uma vez por briga, se a barra quase zerar, uma patada devolve +20%."},
			10: {"id": "abraco_urso", "name": "Abraço de Urso", "desc": "Enche a barra 30% mais rápido contra chefes."}},
		"desc": "Puxa forte: segurando com o peixe na faixa, arrasta o peixe para o meio. Faixa menor.", "look": "urso"},
	{"id": "lontra", "name": "Lontra", "rarity": "comum", "lock": {"col": 8},
		"base": {"forca": 10.0, "faixa": 10.0, "sorte": 4.0, "reflexo": 12.0, "calma": 2.0},
		"growth": {"forca": 0.5, "faixa": 0.5, "sorte": 0.5, "reflexo": 0.5, "calma": 0.3},
		"powers": {5: {"id": "mergulho_fundo", "name": "Mergulho Fundo", "desc": "Mergulha mais fundo: peixes raros 60% mais comuns."},
			10: {"id": "tesouro", "name": "Caça ao Tesouro", "desc": "Cada peixe pego tem 20% de chance de vir com um baú de moedas."}},
		"desc": "Mergulha junto: a briga já começa com a barra mais cheia e o peixe que mergulha vai menos fundo.", "look": "lontra"},
	{"id": "garca", "name": "Garça", "rarity": "raro", "lock": {"lvl": 6},
		"base": {"forca": 10.0, "faixa": 10.0, "sorte": 3.0, "reflexo": 16.0, "calma": 3.0},
		"growth": {"forca": 0.5, "faixa": 0.4, "sorte": 0.4, "reflexo": 0.8, "calma": 0.3},
		"powers": {5: {"id": "bico_certeiro", "name": "Bico Certeiro", "desc": "A bicada também pega peixes raros (20%)."},
			10: {"id": "revoada", "name": "Revoada", "desc": "No cardume, cada lance traz dois peixes."}},
		"desc": "Bica peixe raso: 30% dos peixes comuns vêm direto no bico, sem briga. Reflexo enorme.", "look": "garca"},
	{"id": "pinguim", "name": "Pinguim", "rarity": "raro", "lock": {"boss": "bagre_rabugento"},
		"base": {"forca": 10.0, "faixa": 12.0, "sorte": 2.0, "reflexo": 10.0, "calma": 4.0},
		"growth": {"forca": 0.5, "faixa": 0.6, "sorte": 0.3, "reflexo": 0.4, "calma": 0.5},
		"powers": {5: {"id": "escorrega", "name": "Escorregão", "desc": "A faixa desliza: cai 35% mais devagar em qualquer água."},
			10: {"id": "rei_gelo", "name": "Rei do Gelo", "desc": "Toda partida tem um Buraco no Gelo e os peixes de lá valem dobrado."}},
		"desc": "Em casa no gelo: o Buraco no Gelo aparece mais e lá a faixa fica enorme e o peixe lento.", "look": "pinguim"},
	{"id": "gato", "name": "Gato", "rarity": "epico", "lock": {"pimenta": 2},
		"base": {"forca": 10.0, "faixa": 11.0, "sorte": 10.0, "reflexo": 11.0, "calma": 3.0},
		"growth": {"forca": 0.5, "faixa": 0.5, "sorte": 1.2, "reflexo": 0.5, "calma": 0.3},
		"powers": {5: {"id": "ronronar", "name": "Ronronar", "desc": "Raros e lendários dão mais tempo para fisgar e lendários aparecem o dobro."},
			10: {"id": "sete_vidas", "name": "Sete Vidas", "desc": "+2 linhas no carretel."}},
		"desc": "Atrai raros com o cheirinho e enxerga no escuro (noite e caverna).", "look": "gato"},
	{"id": "capivara", "name": "Capivara", "rarity": "epico", "lock": {"col": 20},
		"base": {"forca": 9.0, "faixa": 11.0, "sorte": 2.0, "reflexo": 10.0, "calma": 10.0},
		"growth": {"forca": 0.4, "faixa": 0.6, "sorte": 0.3, "reflexo": 0.4, "calma": 1.0},
		"powers": {5: {"id": "zen", "name": "Modo Zen", "desc": "Briga sem pressa: o peixe demora 50% mais para cansar a linha."},
			10: {"id": "amiga", "name": "Amiga de Todos", "desc": "Metade dos golpes especiais dos chefes falha."}},
		"desc": "Calma total: a linha não balança, o vento não empurra e a barra quase não esvazia.", "look": "capivara"},
]

# ---------------------------------------------------------------- equipamentos (20)

# fx = efeito por nível (1..5). slot igual = um equipado por vez.
const P_COMUM: = [5, 10, 18, 30, 45]
const P_RARO: = [8, 15, 26, 42, 62]
const P_EPICO: = [12, 22, 36, 56, 80]
const GEAR: = [
	# varas
	{"id": "vara_bambu", "name": "Vara de Bambu", "rarity": "comum", "slot": "vara", "lock": {}, "max_level": 5, "prices": P_COMUM,
		"fx": [0.06, 0.1, 0.14, 0.18, 0.24], "effects": ["Faixa +6%", "Faixa +10%", "Faixa +14%", "Faixa +18%", "Faixa +24%"],
		"desc": "Bambu do quintal, flexível: a faixa verde fica maior."},
	{"id": "vara_fibra", "name": "Vara de Fibra", "rarity": "comum", "slot": "vara", "lock": {"lvl": 2}, "max_level": 5, "prices": P_COMUM,
		"fx": [0.08, 0.13, 0.18, 0.24, 0.3], "effects": ["Força +8%", "Força +13%", "Força +18%", "Força +24%", "Força +30%"],
		"desc": "Fibra de vidro azul: enche a barra mais rápido."},
	{"id": "vara_carbono", "name": "Vara de Carbono", "rarity": "raro", "slot": "vara", "lock": {"lvl": 5}, "max_level": 5, "prices": P_RARO,
		"fx": [0.15, 0.22, 0.3, 0.38, 0.48], "effects": ["Fisgada +15% e esvazia -5%", "Fisgada +22% e esvazia -7%", "Fisgada +30% e esvazia -9%", "Fisgada +38% e esvazia -11%", "Fisgada +48% e esvazia -13%"],
		"desc": "Levinha e sensível: sente a mordida antes e segura melhor."},
	{"id": "vara_telescopica", "name": "Vara Telescópica", "rarity": "raro", "slot": "vara", "lock": {"lvl": 8}, "max_level": 5, "prices": P_RARO,
		"fx": [0.2, 0.35, 0.5, 0.65, 0.85], "effects": ["Raros +20%", "Raros +35%", "Raros +50%", "Raros +65%", "Raros +85%"],
		"desc": "Estica até o meio do lago, onde moram os raros."},
	{"id": "vara_mestre", "name": "Vara do Mestre", "rarity": "epico", "slot": "vara", "lock": {"boss": "dourado_relampago"}, "max_level": 5, "prices": P_EPICO,
		"fx": [0.1, 0.15, 0.2, 0.25, 0.32], "effects": ["Chefes +10%", "Chefes +15%", "Chefes +20% e +1 chance", "Chefes +25% e +1 chance", "Chefes +32% e +1 chance"],
		"desc": "Vara dourada de quem já venceu chefe: enche mais contra chefes e dá uma chance extra."},
	{"id": "vara_arpao", "name": "Vara-Arpão", "rarity": "epico", "slot": "vara", "lock": {"pimenta": 3}, "max_level": 5, "prices": P_EPICO,
		"fx": [0.95, 0.92, 0.89, 0.86, 0.82], "effects": ["Pega com 95%", "Pega com 92%", "Pega com 89%", "Pega com 86%", "Pega com 82%"],
		"desc": "Quando a barra está quase cheia, o arpão finaliza a briga."},
	# iscas
	{"id": "isca_minhoca", "name": "Minhoca Gorda", "rarity": "comum", "slot": "isca", "lock": {}, "max_level": 5, "prices": P_COMUM,
		"fx": [0.1, 0.16, 0.22, 0.3, 0.4], "effects": ["Fisgada +10%", "Fisgada +16%", "Fisgada +22%", "Fisgada +30%", "Fisgada +40%"],
		"desc": "O peixe fica mastigando mais tempo: dá mais tempo para fisgar."},
	{"id": "isca_milho", "name": "Milho Doce", "rarity": "comum", "slot": "isca", "lock": {"lvl": 2}, "max_level": 5, "prices": P_COMUM,
		"fx": [0.15, 0.22, 0.3, 0.38, 0.45], "effects": ["Mordida 15% mais cedo", "Mordida 22% mais cedo", "Mordida 30% mais cedo", "Mordida 38% mais cedo", "Mordida 45% mais cedo"],
		"desc": "Cheiro de pamonha: os peixes mordem bem mais rápido."},
	{"id": "isca_camarao", "name": "Camarão", "rarity": "comum", "slot": "isca", "lock": {"lvl": 4}, "max_level": 5, "prices": P_COMUM,
		"fx": [0.25, 0.4, 0.55, 0.7, 0.9], "effects": ["Raros +25%", "Raros +40%", "Raros +55%", "Raros +70%", "Raros +90%"],
		"desc": "Petisco fino: peixe raro não resiste."},
	{"id": "isca_grilo", "name": "Grilo Saltitante", "rarity": "raro", "slot": "isca", "lock": {"lvl": 7}, "max_level": 5, "prices": P_RARO,
		"fx": [0.4, 0.7, 1.0, 1.4, 1.8], "effects": ["Lendários +40%", "Lendários +70%", "Lendários +100%", "Lendários +140%", "Lendários +180%"],
		"desc": "Pula na água fazendo barulho: acorda os lendários."},
	{"id": "isca_queijo", "name": "Queijo Fedido", "rarity": "raro", "slot": "isca", "lock": {"lvl": 9}, "max_level": 5, "prices": P_RARO,
		"fx": [0.1, 0.14, 0.18, 0.22, 0.27], "effects": ["Chefe esvazia -10%", "Chefe esvazia -14%", "Chefe esvazia -18%", "Chefe esvazia -22%", "Chefe esvazia -27%"],
		"desc": "Chefe tonto com o cheiro: a barra esvazia mais devagar contra ele."},
	{"id": "isca_brilho", "name": "Isca Brilhante", "rarity": "raro", "slot": "isca", "lock": {"col": 10}, "max_level": 5, "prices": P_RARO,
		"fx": [0.2, 0.3, 0.4, 0.5, 0.6], "effects": ["Enxerga no escuro, raros +20%", "Enxerga no escuro, raros +30%", "Enxerga no escuro, raros +40%", "Enxerga no escuro, raros +50%", "Enxerga no escuro, raros +60%"],
		"desc": "Brilha na noite e na caverna: o peixe não some mais."},
	{"id": "isca_lula", "name": "Lula Elétrica", "rarity": "epico", "slot": "isca", "lock": {"lvl": 14}, "max_level": 5, "prices": P_EPICO,
		"fx": [0.4, 0.55, 0.7, 0.85, 1.0], "effects": ["Vento -40%, tempestade frequente", "Vento -55%, tempestade frequente", "Vento -70%, tempestade frequente", "Vento -85%, tempestade frequente", "Sem vento, tempestade frequente"],
		"desc": "Chama a tempestade (raros!) e ainda segura a faixa no vento."},
	{"id": "isca_dourada", "name": "Isca Dourada", "rarity": "epico", "slot": "isca", "lock": {"pimenta": 4}, "max_level": 5, "prices": P_EPICO,
		"fx": [0.15, 0.25, 0.35, 0.45, 0.6], "effects": ["Moedas +15%", "Moedas +25%", "Moedas +35%", "Moedas +45%", "Moedas +60%"],
		"desc": "Peixe que morde ouro paga em ouro."},
	# barcos (mudam ONDE e O QUE se pesca)
	{"id": "barco_canoa", "name": "Canoa", "rarity": "comum", "slot": "barco", "lock": {"lvl": 3}, "max_level": 5, "prices": P_COMUM,
		"fx": [0.5, 0.8, 1.1, 1.4, 1.8], "effects": ["Rio e Pântano mais vezes", "Rio e Pântano +", "Rio e Pântano ++", "Rio e Pântano +++", "Rio e Pântano muito mais"],
		"desc": "Entra em rio estreito e pântano: mais pontos de água doce."},
	{"id": "barco_traineira", "name": "Traineira", "rarity": "raro", "slot": "barco", "lock": {"lvl": 6}, "max_level": 5, "prices": P_RARO,
		"fx": [0.15, 0.22, 0.3, 0.38, 0.46], "effects": ["Mar e cardumes (15%)", "Mar e cardumes (22%)", "Mar e cardumes (30%)", "Mar e cardumes (38%)", "Mar e cardumes (46%)"],
		"desc": "Barco de pesca de verdade: vai para o mar e acha cardumes."},
	{"id": "barco_gelo", "name": "Quebra-Gelo", "rarity": "raro", "slot": "barco", "lock": {"lvl": 10}, "max_level": 5, "prices": P_RARO,
		"fx": [0.5, 0.75, 1.0, 1.3, 1.6], "effects": ["Libera o Buraco no Gelo", "Gelo mais vezes", "Gelo mais vezes +", "Gelo mais vezes ++", "Gelo quase sempre"],
		"desc": "Quebra o gelo do lago congelado: libera a água de bônus do gelo."},
	{"id": "barco_balao", "name": "Barco-Balão", "rarity": "epico", "slot": "barco", "lock": {"lvl": 16}, "max_level": 5, "prices": P_EPICO,
		"fx": [0.5, 0.75, 1.0, 1.3, 1.6], "effects": ["Voa até o Lago nas Nuvens", "Nuvens mais vezes", "Nuvens mais vezes +", "Nuvens mais vezes ++", "Nuvens quase sempre"],
		"desc": "Um barco amarrado num balão: pesca no lago que flutua nas nuvens."},
	# acessórios
	{"id": "molinete", "name": "Molinete Automático", "rarity": "raro", "slot": "molinete", "lock": {"lvl": 5}, "max_level": 5, "prices": P_RARO,
		"fx": [0.025, 0.035, 0.045, 0.055, 0.07], "effects": ["Puxa sozinho 2,5%/s", "Puxa sozinho 3,5%/s", "Puxa sozinho 4,5%/s", "Puxa sozinho 5,5%/s", "Puxa sozinho 7%/s"],
		"desc": "Gira sozinho: a barra enche um pouquinho mesmo com o peixe fora da faixa."},
	{"id": "rede", "name": "Rede de Cardume", "rarity": "raro", "slot": "rede", "lock": {"lvl": 7}, "max_level": 5, "prices": P_RARO,
		"fx": [1, 1, 2, 2, 3], "effects": ["+1 peixe por lance no cardume", "+1 e cardume mais longo", "+2 peixes no cardume", "+2 e cardume mais longo", "+3 peixes no cardume"],
		"desc": "Joga a rede no cardume e traz peixinho de brinde."},
]

# Trilha: os equipamentos com trava de nível aparecem no nível deles (prog.gd);
# aqui os baús de sempre voltam (5, 8, 10) e o Quebra-Gelo vem de brinde no 11.
const TRAIL: = {5: {"kind": "bau", "tier": "raro"}, 8: {"kind": "bau", "tier": "comum"}, 10: {"kind": "bau", "tier": "epico"},
	11: {"kind": "equip", "gear": "barco_gelo"}, 13: {"kind": "cartas", "hero": "lontra", "n": 8}}

const MISSIONS: = [
	{"id": "psc_peixes", "text": "Pegue 15 peixes", "stat": "peixes", "goal": 15, "reward": 3},
	{"id": "psc_raros", "text": "Pegue 4 peixes raros", "stat": "raros", "goal": 4, "reward": 4},
	{"id": "psc_lenda", "text": "Pegue um lendário", "stat": "lendas", "goal": 1, "reward": 5},
	{"id": "psc_chefe", "text": "Vença 2 chefes", "stat": "chefes", "goal": 2, "reward": 5},
	{"id": "psc_kg", "text": "Junte 60 kg de peixe", "stat": "kg", "goal": 60, "reward": 3},
	{"id": "psc_bonus", "text": "Pesque numa água de bônus", "stat": "bonus", "goal": 1, "reward": 4},
	{"id": "psc_cardume", "text": "Pegue 5 peixes de cardume", "stat": "cardume", "goal": 5, "reward": 3},
	{"id": "psc_pontos", "text": "Faça %d pontos numa partida", "stat": "pontos", "goal": 0, "reward": 4, "mode": "max"},
]


# ============================================================================ consultas

static func species(id: String) -> Dictionary:
	for w: Array in FISH:
		for f: Dictionary in w:
			if f["id"] == id:
				return f
	return {}


static func fish_list(w: int) -> Array:
	return FISH[clampi(w, 0, FISH.size() - 1)]


static func pool(w: int) -> Array:
	return fish_list(w).filter(func(f: Dictionary) -> bool: return f["rarity"] != "chefe")


static func boss_of(w: int) -> Dictionary:
	for f: Dictionary in fish_list(w):
		if f["rarity"] == "chefe":
			return f
	return {}


static func all_fish() -> Array:
	var out: Array = []
	for w: Array in FISH:
		out.append_array(w)
	return out


static func dex_total() -> int:
	return all_fish().size()


static func water_of(fid: String) -> int:
	for w in FISH.size():
		for f: Dictionary in FISH[w]:
			if f["id"] == fid:
				return w
	return 0


static func difficulty(rarity: String) -> Dictionary:
	return RARITY[rarity]


static func kg_text(kg: float) -> String:
	if kg >= 100.0:
		return "%d kg" % roundi(kg)
	if kg >= 10.0:
		return ("%.1f kg" % kg).replace(".", ",")
	return ("%.2f kg" % kg).replace(".", ",")


static func roll_kg(fish: Dictionary, r: RandomNumberGenerator) -> float:
	var k: Array = fish.get("kg", [0.1, 1.0])
	return snappedf(lerpf(float(k[0]), float(k[1]), pow(r.randf(), 1.6)), 0.01)


static func gear_def(gid: String) -> Dictionary:
	for g: Dictionary in GEAR:
		if g["id"] == gid:
			return g
	return {}


# efeito do equipamento no nível (0 = não equipado)
static func gear_fx(gid: String, lvl: int) -> float:
	if lvl <= 0:
		return 0.0
	var fx: Array = gear_def(gid).get("fx", [])
	return float(fx[clampi(lvl, 1, fx.size()) - 1]) if not fx.is_empty() else 0.0


static func hero_def(hid: String) -> Dictionary:
	for h: Dictionary in ROSTER:
		if h["id"] == hid:
			return h
	return ROSTER[0]


# Peixedex pela metade? (dex = {id: {...}} e/ou col = {"peixe_id": true})
static func dex_count(dex: Dictionary, col: Dictionary = {}) -> int:
	var seen: = {}
	for k: Variant in dex:
		seen[str(k)] = true
	for k: Variant in col:
		var s: = str(k)
		if s.begins_with("peixe_"):
			seen[s.substr(6)] = true
	var n: = 0
	for f: Dictionary in all_fish():
		if seen.has(String(f["id"])):
			n += 1
	return n


static func enguia_ok(dex_n: int) -> bool:
	return dex_n >= int(ceil(dex_total() * ENGUIA_DEX))


# ============================================================================ kit (herói + equipamentos)

# hero = {id, stats: {}, powers: []}; gear = {gid: nível}; extra = {rod, bell, linha}
static func make_kit(hero: Dictionary, gear: Dictionary, pim: int, extra: = {}) -> Dictionary:
	var hid: = String(hero.get("id", "pato"))
	if hid == "":
		hid = "pato"
	var hd: = hero_def(hid)
	var st: Dictionary = hero.get("stats", {}) if hero.get("stats") is Dictionary else {}
	if st.is_empty():
		st = (hd["base"] as Dictionary).duplicate()
	var pw: Array = hero.get("powers", []) if hero.get("powers") is Array else []
	var g: = func(id: String) -> float: return gear_fx(id, int(gear.get(id, 0)))
	var forca: = float(st.get("forca", 10.0))
	var faixa: = float(st.get("faixa", 10.0))
	var sorte: = float(st.get("sorte", 0.0))
	var reflexo: = float(st.get("reflexo", 10.0))
	var calma: = float(st.get("calma", 0.0))
	var p: = clampi(pim, 0, 5)
	var k: = {"hero": hid, "powers": pw.duplicate(), "pim": p}
	k["gain"] = (1.0 + (forca - 10.0) * 0.025) * (1.0 + float(g.call("vara_fibra")))
	k["zone"] = (1.0 + (faixa - 10.0) * 0.02) * (1.0 + float(g.call("vara_bambu"))) * (ROD_K if extra.get("rod", false) else 1.0)
	k["loss"] = maxf(0.55, 1.0 - calma * 0.02) * (1.0 - float(g.call("vara_carbono")) * 0.27) * (1.0 + 0.04 * p)
	k["bite"] = maxf(0.6, 1.0 + (reflexo - 10.0) * 0.04) * (1.0 + float(g.call("isca_minhoca")) + float(g.call("vara_carbono"))) \
		* (BELL_K if extra.get("bell", false) else 1.0) * (1.0 - 0.04 * p)
	k["rare"] = (1.0 + sorte * 0.06) * (1.0 + float(g.call("isca_camarao"))) * (1.0 + float(g.call("vara_telescopica"))) \
		* (1.0 + float(g.call("isca_brilho"))) * (1.6 if "mergulho_fundo" in pw else 1.0)
	k["lend"] = float(k["rare"]) * (1.0 + float(g.call("isca_grilo"))) * (2.0 if "ronronar" in pw else 1.0)
	k["bite_rare"] = 1.4 if "ronronar" in pw else 1.0
	k["wait"] = 1.0 - float(g.call("isca_milho"))
	k["lines"] = 5 - (1 if p >= 3 else 0) + (1 if hid == "pato" else 0) + (2 if "sete_vidas" in pw else 0)
	k["free_escape"] = 1 if "pato_sorte" in pw else 0
	if extra.get("linha", false):
		k["free_escape"] = int(k["free_escape"]) + 1
	k["auto_gain"] = float(g.call("molinete"))
	k["net"] = int(round(float(g.call("rede"))))
	k["net_long"] = 1 if int(gear.get("rede", 0)) in [2, 4] else 0
	k["coin"] = 1.0 + float(g.call("isca_dourada"))
	k["timeout"] = 1.5 if "zen" in pw else 1.0
	k["boss_gain"] = (1.3 if "abraco_urso" in pw else 1.0) * (1.0 + float(g.call("vara_mestre")))
	k["boss_loss"] = 1.0 - float(g.call("isca_queijo"))
	k["boss_floor"] = 1.0 / BOSS_MARKS if "pato_ouro" in pw else 0.0
	k["boss_chances"] = BOSS_CHANCES + (1 if int(gear.get("vara_mestre", 0)) >= 3 else 0)
	k["finish_at"] = float(g.call("vara_arpao")) if int(gear.get("vara_arpao", 0)) > 0 else 1.0
	k["speed"] = (1.0 + 0.05 * p) * (0.94 if hid == "pinguim" else 1.0)
	k["grav"] = 0.65 if "escorrega" in pw else 1.0
	k["drag"] = 0.9 if hid == "urso" else 0.0
	k["patada"] = 1 if "patada" in pw else 0
	k["start"] = 0.4 if hid == "lontra" else START_PROG
	k["dive"] = 0.5 if hid == "lontra" else 1.0
	k["treasure"] = 0.2 if "tesouro" in pw else 0.0
	k["peck"] = 0.35 if hid == "garca" else 0.0
	k["peck_rare"] = 0.2 if "bico_certeiro" in pw else 0.0
	k["school_double"] = 1 if "revoada" in pw else 0
	k["calm"] = 1 if hid == "capivara" else 0
	k["wind"] = (0.0 if hid == "capivara" else 1.0) * (1.0 - float(g.call("isca_lula")))
	k["storm_k"] = 2.5 if int(gear.get("isca_lula", 0)) > 0 else 1.0
	k["fizzle"] = 0.5 if "amiga" in pw else 0.0
	k["night_vision"] = 1 if hid == "gato" or int(gear.get("isca_brilho", 0)) > 0 else 0
	k["ice_hero"] = 1 if hid == "pinguim" else 0
	k["ice_king"] = 1 if "rei_gelo" in pw else 0
	# barcos: peso extra de cada água no sorteio dos pontos
	k["boat"] = {
		W_RIO: float(g.call("barco_canoa")), W_PANTANO: float(g.call("barco_canoa")) * 0.6,
		W_MAR: float(g.call("barco_traineira")) * 4.0,
		W_GELO: float(g.call("barco_gelo")) + (0.5 if hid == "pinguim" else 0.0),
		W_NUVENS: float(g.call("barco_balao")),
	}
	k["school"] = float(g.call("barco_traineira"))
	return k


static func default_kit(pim: = 0) -> Dictionary:
	return make_kit({"id": "pato"}, {}, pim)


# ============================================================================ partida sorteada

# Partida = pontos (águas) em sequência; o último é o chefe final.
# opt = {dex_n: int}. Mesma semente + mesmo kit = mesma partida.
static func gen_run(seed: int, pim: int, minutes: int, kit: Dictionary, opt: = {}) -> Dictionary:
	var r: = RandomNumberGenerator.new()
	r.seed = seed
	var p: = clampi(pim, 0, 5)
	var mins: = clampi(minutes, 5, 10)
	var n: = mins - 1  # pontos comuns; +1 do chefe final
	var boats: Dictionary = kit.get("boat", {})
	var dex_n: = int(opt.get("dex_n", 0))
	# chefes possíveis (a Enguia só com a Peixedex pela metade)
	var bosses: Array = []
	for b: String in BOSS_ORDER:
		if b == "enguia_eletrica" and not enguia_ok(dex_n):
			continue
		bosses.append(b)
	var final_boss: String = bosses[r.randi() % bosses.size()]
	var mid_boss: = ""
	if n >= 4:
		var others: = bosses.filter(func(b: String) -> bool: return b != final_boss)
		mid_boss = others[r.randi() % others.size()]
	var mid_at: = int(n / 2.0) if mid_boss != "" else -1
	var spots: Array = []
	var ice_forced: = int(kit.get("ice_king", 0)) > 0
	var last_w: = -1
	for i in n:
		var ramp: = float(i) / maxf(1.0, float(n))
		var w: int
		if i == mid_at:
			w = int(BOSS_HOME[mid_boss])
		elif ice_forced and i == 1:
			w = W_GELO
		else:
			w = _pick_water(r, ramp, boats, last_w)
		last_w = w
		var mod: = ""
		var mr: = r.randf()
		if mr < 0.15 + 0.03 * p:
			mod = "chuva"
		elif mr < 0.27 + 0.05 * p:
			mod = "noite"
		elif mr < 0.38 + 0.06 * p:
			mod = "vento"
		var ev: = ""
		var er: = r.randf()
		var school_p: = 0.16 + float(kit.get("school", 0.0))
		var storm_p: = 0.1 * float(kit.get("storm_k", 1.0)) + 0.02 * p
		if i > 0 and i != mid_at:
			if er < school_p:
				ev = "cardume"
			elif er < school_p + storm_p:
				ev = "tempestade"
		var casts: = 4 + (r.randi() % 2)
		if i == 0:
			casts = 4
		spots.append({"water": w, "mod": mod, "event": ev, "casts": casts, "ramp": ramp,
			"boss": mid_boss if i == mid_at else "", "boss_kind": "meio" if i == mid_at else ""})
	spots.append({"water": int(BOSS_HOME[final_boss]), "mod": "noite" if p >= 4 and r.randf() < 0.5 else "", "event": "",
		"casts": 0, "ramp": 0.6, "boss": final_boss, "boss_kind": "final"})
	return {"seed": seed, "pim": p, "minutes": mins, "spots": spots, "final_boss": final_boss, "mid_boss": mid_boss,
		"lines": int(kit.get("lines", 4)), "chances": int(kit.get("boss_chances", BOSS_CHANCES))}


static func _pick_water(r: RandomNumberGenerator, ramp: float, boats: Dictionary, last_w: int) -> int:
	# começo puxa para o lago/rio, fim para o mar/palácio
	var wts: = {
		W_LAGO: 1.4 - ramp, W_RIO: 1.0 + 0.2 * ramp, W_MAR: 0.6 + 0.8 * ramp, W_PALACIO: 0.4 + ramp,
		W_CAVERNA: 0.3, W_PANTANO: 0.3, W_NUVENS: 0.06, W_GELO: 0.0,
	}
	for w: Variant in boats:
		wts[int(w)] = float(wts.get(int(w), 0.0)) + float(boats[w])
	if last_w >= 0 and wts.has(last_w):
		wts[last_w] = float(wts[last_w]) * 0.35
	var total: = 0.0
	for w: int in wts:
		total += maxf(0.0, float(wts[w]))
	var roll: = r.randf() * total
	for w: int in [0, 1, 2, 3, 4, 5, 6, 7]:
		var v: = maxf(0.0, float(wts.get(w, 0.0)))
		if roll < v:
			return w
		roll -= v
	return W_LAGO


static func spot_count(run: Dictionary) -> int:
	return (run.get("spots", []) as Array).size()


# ============================================================================ sorteio do peixe

static func rarity_weights(spot: Dictionary, kit: Dictionary, bait: = false, school: = false) -> Dictionary:
	var m: Dictionary = MODS.get(String(spot.get("mod", "")), MODS[""])
	var storm: = String(spot.get("event", "")) == "tempestade"
	var wr: = {}
	for k: String in RARITY_ORDER:
		var wv: = float(RARITY[k]["weight"]) * float(m.get(k, 1.0))
		if storm:
			wv *= float(STORM.get(k, 1.0))
		if k == "rara":
			wv *= float(kit.get("rare", 1.0))
		elif k == "lendaria":
			wv *= float(kit.get("lend", 1.0))
		if bait and BAIT.has(k):
			wv *= float(BAIT[k])
		if school and k != "comum":
			wv *= 0.15
		wr[k] = wv
	return wr


static func pick_fish(spot: Dictionary, kit: Dictionary, r: RandomNumberGenerator, bait: = false, school: = false) -> Dictionary:
	var w: = int(spot.get("water", 0))
	var list: = pool(w)
	var wr: = rarity_weights(spot, kit, bait, school)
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
	var pl: = list.filter(func(f: Dictionary) -> bool: return f["rarity"] == rar)
	if pl.is_empty():
		pl = list.filter(func(f: Dictionary) -> bool: return f["rarity"] == "comum")
	return pl[r.randi() % pl.size()]


static func bite_window(spot: Dictionary, fish: Dictionary, kit: Dictionary) -> float:
	var m: Dictionary = MODS.get(String(spot.get("mod", "")), MODS[""])
	var b: = float(RARITY[fish["rarity"]]["bite"]) * float(m.get("bite", 1.0)) * float(kit.get("bite", 1.0))
	if fish["rarity"] in ["rara", "lendaria"]:
		b *= float(kit.get("bite_rare", 1.0))
	return b


static func wait_time(r: RandomNumberGenerator, kit: Dictionary, school: bool) -> float:
	var w: = r.randf_range(WAIT[0], WAIT[1]) * float(kit.get("wait", 1.0))
	return w * 0.35 if school else w


# Garça: bicada (pega sem briga). Devolve true se pegou no bico.
static func peck(fish: Dictionary, kit: Dictionary, r: RandomNumberGenerator) -> bool:
	var rar: String = fish["rarity"]
	if rar == "comum":
		return r.randf() < float(kit.get("peck", 0.0))
	if rar == "rara":
		return r.randf() < float(kit.get("peck_rare", 0.0))
	return false


# ============================================================================ briga

# kind = "" (peixe), "meio" (chefe do meio, mais fácil) ou "final".
static func fight_new(fish: Dictionary, r: RandomNumberGenerator, spot: Dictionary, kit: Dictionary, kind: = "", school: = false) -> Dictionary:
	var df: Dictionary = (RARITY[fish["rarity"]] as Dictionary).duplicate()
	if fish.has("df"):
		df.merge(fish["df"], true)
	var w: = int(spot.get("water", 0))
	var wfx: Dictionary = WATER_FX.get(w, {})
	var ramp: = float(spot.get("ramp", 0.0))
	var pim: = int(kit.get("pim", 0))
	var boss: bool = fish["rarity"] == "chefe"
	var ice: = w == W_GELO and int(kit.get("ice_hero", 0)) > 0
	var speed: = float(df["speed"]) * (1.0 + 0.2 * ramp) * float(kit.get("speed", 1.0)) * float(wfx.get("speed", 1.0))
	var zone: = float(df["zone"]) * float(kit.get("zone", 1.0))
	var gain: = float(df["gain"]) * float(kit.get("gain", 1.0))
	var loss: = float(df["loss"]) * float(kit.get("loss", 1.0)) * (1.0 + 0.15 * ramp)
	if ice:
		speed *= 0.8
		zone *= 1.3
	if school:
		speed *= 0.8
		gain *= 1.2
	if boss:
		gain *= float(kit.get("boss_gain", 1.0))
		loss *= float(kit.get("boss_loss", 1.0))
		if kind == "meio":
			speed *= 0.85
			zone *= 1.15
			loss *= 0.8
	zone = minf(zone, 0.6)
	var m: Dictionary = MODS.get(String(spot.get("mod", "")), MODS[""])
	var wind: = float(m.get("wind", 0.0))
	if String(spot.get("event", "")) == "tempestade":
		wind = maxf(wind, float(STORM["wind"]))
	wind *= float(kit.get("wind", 1.0))
	var fy: = r.randf_range(0.3, 0.7)
	var floor0: = float(kit.get("boss_floor", 0.0)) if boss else 0.0
	var start: = float(kit.get("start", START_PROG))
	return {"fish": fish, "t": 0.0, "prog": maxf(start, floor0), "floor": floor0,
		"gain": gain, "loss": loss, "speed": speed, "boss": boss, "kind": kind,
		"wind": wind, "wph": r.randf() * TAU, "pull": r.randf_range(2.6, 3.6),
		"grav": float(kit.get("grav", 1.0)) * float(wfx.get("grav", 1.0)), "up": float(wfx.get("up", 1.0)),
		"vmax": ZONE_VMAX * (0.9 if int(kit.get("calm", 0)) > 0 else 1.0), "calm": int(kit.get("calm", 0)),
		"timeout": (BOSS_MAX if boss else FIGHT_MAX) * float(kit.get("timeout", 1.0)),
		"drag": float(kit.get("drag", 0.0)), "dive": float(kit.get("dive", 1.0)), "auto": float(kit.get("auto_gain", 0.0)),
		"finish": float(kit.get("finish_at", 1.0)), "patada": int(kit.get("patada", 0)), "fizzle": float(kit.get("fizzle", 0.0)),
		# golpes dos chefes: sp = {t: até o próximo, tell: aviso, on: duração do efeito, state}
		"sp": {"t": r.randf_range(2.5, 3.5), "tell": 0.0, "on": 0.0, "state": "sleep" if fish["move"] == "baleia" else "", "fx": "", "n": 0},
		"zone": {"y": 0.0, "v": 0.0, "h": zone, "h0": zone},
		"f": {"y": fy, "v": 0.0, "target": fy, "t": 0.4}}


static func wind_at(fg: Dictionary) -> float:
	var a: float = fg.get("wind", 0.0)
	if a == 0.0:
		return 0.0
	var t: float = fg["t"]
	return a * (sin(t * 0.9 + float(fg["wph"])) * 0.8 + sin(t * 2.3 + float(fg["wph"]) * 2.0) * 0.35)


static func step_zone(z: Dictionary, hold: bool, d: float, push: = 0.0, grav: = 1.0, up: = 1.0, vmax: = ZONE_VMAX, calm: = false) -> void:
	var v: float = z["v"] + ((UP_ACC * up if hold else -GRAV * grav) + push) * d
	v = clampf(v, -vmax, vmax)
	var y: float = z["y"] + v * d
	var h: float = z["h"]
	if y < 0.0:
		y = 0.0
		v = -v * 0.35 if v < -0.2 and not calm else 0.0
	if y + h > 1.0:
		y = 1.0 - h
		v = 0.0
	z["y"] = y
	z["v"] = v


static func step_fish(f: Dictionary, move: String, speed: float, d: float, r: RandomNumberGenerator, clock: = 0.0, dive: = 1.0) -> void:
	var m: Dictionary = MOVES.get(move, MOVES["zigue"])
	f["t"] = float(f["t"]) - d
	var y: float = f["y"]
	if move == "onda":
		f["target"] = 0.5 + 0.36 * sin(clock * 1.7) + 0.1 * sin(clock * 3.7)
	elif f["t"] <= 0.0:
		var ev: Array = m["every"]
		f["t"] = r.randf_range(ev[0], ev[1]) / sqrt(maxf(0.2, speed))
		var jump: float = m["jump"]
		if m["far"]:
			var far: = r.randf_range(0.06, 0.3) if y > 0.5 else r.randf_range(0.7, 0.94)
			f["target"] = lerpf(y, far, dive)
		else:
			f["target"] = clampf(y + r.randf_range(-jump, jump), 0.05, 0.95)
	var vmax: = FISH_V * speed * (1.35 if m["far"] else 1.0)
	var v: float = clampf((float(f["target"]) - y) * float(m["agil"]), -vmax, vmax)
	f["v"] = v
	f["y"] = clampf(y + v * d, 0.04, 0.96)


static func move_now(fg: Dictionary) -> String:
	var mv: String = fg["fish"]["move"]
	if mv == "imperador":
		var p: float = fg["prog"]
		return "zigue" if p < 1.0 / 3.0 else ("mergulho" if p < 2.0 / 3.0 else "doida")
	if mv == "baleia":
		return "preguica" if fg["sp"]["state"] == "sleep" else "mergulho"
	return mv


static func inside(z: Dictionary, fy: float) -> bool:
	return fy >= float(z["y"]) and fy <= float(z["y"]) + float(z["h"])


# Golpes especiais dos chefes. Devolve o nome do golpe que aconteceu agora ("" = nada).
static func boss_special(fg: Dictionary, d: float, r: RandomNumberGenerator) -> String:
	var mv: String = fg["fish"]["move"]
	var z: Dictionary = fg["zone"]
	var sp: Dictionary = fg["sp"]
	var hit: = ""
	match mv:
		"onda":
			fg["pull"] = float(fg["pull"]) - d
			if float(fg["pull"]) <= 0.0:
				fg["pull"] = r.randf_range(2.0, 3.0)
				if r.randf() >= float(fg["fizzle"]):
					z["v"] = -1.3
					hit = "puxao"
		"imperador":
			z["h"] = float(z["h0"]) * (0.85 if float(fg["prog"]) >= 2.0 / 3.0 else 1.0)
		"polvo", "enguia":
			sp["on"] = maxf(0.0, float(sp["on"]) - d)
			if float(sp["on"]) <= 0.0:
				sp["fx"] = ""
				z["h"] = z["h0"]
			if float(sp["tell"]) > 0.0:
				sp["tell"] = float(sp["tell"]) - d
				if float(sp["tell"]) <= 0.0:
					sp["n"] = int(sp["n"]) + 1
					if r.randf() < float(fg["fizzle"]):
						hit = "falhou"
					elif mv == "polvo":
						# tentáculo: se o peixe está fora da faixa, rouba barra; tinta esconde o peixe
						if not inside(z, float(fg["f"]["y"])):
							fg["prog"] = maxf(float(fg["floor"]), float(fg["prog"]) - 0.15)
							hit = "roubo"
						else:
							hit = "tinta"
						sp["fx"] = "tinta"
						sp["on"] = 1.5
					else:
						# choque: faixa encolhe e o peixe pula longe
						sp["fx"] = "choque"
						sp["on"] = 1.3
						z["h"] = float(z["h0"]) * 0.6
						var f: Dictionary = fg["f"]
						f["target"] = r.randf_range(0.08, 0.3) if float(f["y"]) > 0.5 else r.randf_range(0.7, 0.92)
						f["t"] = 0.8
						hit = "choque"
			else:
				sp["t"] = float(sp["t"]) - d
				if float(sp["t"]) <= 0.0:
					sp["tell"] = 0.6
					sp["t"] = r.randf_range(3.2, 4.6) if mv == "polvo" else r.randf_range(2.8, 4.2)
		"baleia":
			sp["t"] = float(sp["t"]) - d
			if sp["state"] == "sleep":
				if float(sp["t"]) <= 0.6 and float(sp["tell"]) <= 0.0:
					sp["tell"] = 0.6
				if float(sp["t"]) <= 0.0:
					sp["tell"] = 0.0
					if r.randf() < float(fg["fizzle"]):
						sp["t"] = r.randf_range(1.5, 2.2)
						hit = "falhou"
					else:
						sp["state"] = "awake"
						sp["t"] = r.randf_range(2.0, 2.6)
						hit = "acordou"
			elif float(sp["t"]) <= 0.0:
				sp["state"] = "sleep"
				sp["t"] = r.randf_range(2.8, 3.6)
				hit = "dormiu"
	return hit


static func fight_step(fg: Dictionary, hold: bool, d: float, r: RandomNumberGenerator) -> String:
	fg["t"] = float(fg["t"]) + d
	var z: Dictionary = fg["zone"]
	var f: Dictionary = fg["f"]
	if fg["boss"]:
		var hit: = boss_special(fg, d, r)
		if hit != "":
			fg["last_hit"] = hit
	step_zone(z, hold, d, wind_at(fg), float(fg["grav"]), float(fg["up"]), float(fg["vmax"]), int(fg["calm"]) > 0)
	var spd: float = fg["speed"]
	var sleep: bool = fg["fish"]["move"] == "baleia" and fg["sp"]["state"] == "sleep"
	if sleep:
		spd *= 0.45
	step_fish(f, move_now(fg), spd, d, r, fg["t"], float(fg["dive"]))
	var is_in: = inside(z, float(f["y"]))
	# Urso: segurando com o peixe na faixa, arrasta o peixe para o meio
	if hold and is_in and float(fg["drag"]) > 0.0:
		var mid: float = float(z["y"]) + float(z["h"]) * 0.5
		f["y"] = lerpf(float(f["y"]), mid, minf(1.0, float(fg["drag"]) * d))
	var g: float = fg["gain"]
	var l: float = fg["loss"]
	if fg["fish"]["move"] == "baleia":
		if sleep:
			g *= 1.15
		else:
			l *= 1.4
	var p: float = fg["prog"] + (g if is_in else -l) * d + float(fg["auto"]) * d
	p = clampf(p, 0.0, 1.0)
	# Urso 5: patada quando a barra quase zera
	if p < 0.12 and int(fg["patada"]) > 0:
		fg["patada"] = 0
		p += 0.2
		fg["last_hit"] = "patada"
	if fg["boss"]:
		var mark: = floorf(p * BOSS_MARKS) / BOSS_MARKS
		fg["floor"] = maxf(float(fg["floor"]), mark)
		p = maxf(p, float(fg["floor"]))
	fg["prog"] = p
	if p >= minf(1.0, float(fg["finish"])) - 0.0001:
		fg["prog"] = 1.0
		return "pego"
	if p <= 0.0 or float(fg["t"]) >= float(fg["timeout"]):
		return "fugiu"
	return ""


static func auto_hold(fg: Dictionary) -> bool:
	var z: Dictionary = fg["zone"]
	var f: Dictionary = fg["f"]
	var mid: float = z["y"] + z["h"] * 0.5
	return (float(f["y"]) + float(f["v"]) * 0.15) - (mid + float(z["v"]) * 0.28) - wind_at(fg) * 0.05 > -0.02


static func sim_fight(fish: Dictionary, sd: int, spot: Dictionary, kit: Dictionary, kind: = "", school: = false) -> Dictionary:
	var r: = RandomNumberGenerator.new()
	r.seed = sd
	var fg: = fight_new(fish, r, spot, kit, kind, school)
	while true:
		var res: = fight_step(fg, auto_hold(fg), DT, r)
		if res != "":
			return {"ok": res == "pego", "t": float(fg["t"])}
	return {"ok": false, "t": 0.0}


# ============================================================================ prêmios

static func catch_value(c: Dictionary) -> Dictionary:
	var df: = difficulty(c["f"]["rarity"])
	var w: = int(c.get("w", 0))
	var prize: = float(WATER_FX.get(w, {}).get("prize", 1.0))
	var peixe: = int(df["peixe"]) * (2 if c.get("ice2", false) else 1)
	return {"peixe": int(round(peixe * prize)), "moedas": int(round(int(df["moedas"]) * prize * float(c.get("coin", 1.0)))) + int(c.get("bonus", 0))}


static func rewards_for(catches: Array) -> Dictionary:
	var rw: = {"peixe": 0, "moedas": 0}
	for c: Dictionary in catches:
		var v: = catch_value(c)
		rw["peixe"] += int(v["peixe"])
		rw["moedas"] += int(v["moedas"])
	return rw


static func score_for(catches: Array, lines_left: = 0) -> int:
	var s: = 0.0
	for c: Dictionary in catches:
		var w: = int(c.get("w", 0))
		var k: = BONUS_POINTS if bool(WATERS[clampi(w, 0, WATERS.size() - 1)]["bonus"]) else 1.0
		s += (int(difficulty(c["f"]["rarity"])["points"]) + mini(100, roundi(float(c["kg"]) * 2.0))) * k
	return int(round(s)) + lines_left * 25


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


static func run_stats(catches: Array, bosses: Array, school_n: int) -> Dictionary:
	var s: = {"peixes": 0, "raros": 0, "lendas": 0, "kg": 0, "bonus": 0, "cardume": school_n}
	var kg: = 0.0
	for c: Dictionary in catches:
		var rar: String = c["f"]["rarity"]
		if rar != "chefe":
			s["peixes"] += 1
		if rar == "rara":
			s["raros"] += 1
		elif rar == "lendaria":
			s["lendas"] += 1
		kg += float(c["kg"])
		if bool(WATERS[clampi(int(c.get("w", 0)), 0, 7)]["bonus"]):
			s["bonus"] = 1
	s["kg"] = int(kg)
	return s


# ============================================================================ robô: partida inteira

# Mesma lógica de pesca.gd, sem animação. react = tempo de reação do robô.
static func sim_run(run: Dictionary, kit: Dictionary, sd: int, react: = 0.28) -> Dictionary:
	var fr: = RandomNumberGenerator.new()
	fr.seed = sd + 1
	var r: = RandomNumberGenerator.new()
	r.seed = sd
	var lines: = int(run["lines"])
	var free: = int(kit.get("free_escape", 0))
	var catches: Array = []
	var bosses: Array = []
	var clock: = 0.0
	var casts: = 0
	var school_n: = 0
	var won: = false
	var lost: = false
	for spot: Dictionary in run["spots"]:
		clock += 2.5
		var kind: String = spot["boss_kind"]
		var n: = int(spot["casts"]) + (SCHOOL_CASTS + int(kit.get("net_long", 0)) if spot["event"] == "cardume" else 0)
		for i in n:
			var school: bool = spot["event"] == "cardume"
			var fish: = pick_fish(spot, kit, fr, false, school)
			casts += 1
			clock += 0.5 + CAST_T + wait_time(r, kit, school) + react + 1.6
			var res: = "isca"
			if react <= bite_window(spot, fish, kit):
				if peck(fish, kit, r):
					res = "pego"
				else:
					var f: = sim_fight(fish, r.randi(), spot, kit, "", school)
					clock += float(f["t"])
					res = "pego" if f["ok"] else "fugiu"
			if res == "pego":
				var extra: = 1 + (int(kit.get("net", 0)) if school else 0) + (int(kit.get("school_double", 0)) if school else 0)
				for k in extra:
					var ff: = fish if k == 0 else pick_fish(spot, kit, fr, false, true)
					catches.append({"f": ff, "kg": roll_kg(ff, fr), "w": spot["water"]})
					if school:
						school_n += 1
			elif res == "fugiu":
				if free > 0:
					free -= 1
				else:
					lines -= 1
			if lines <= 0:
				lost = true
				break
		if lost:
			break
		if kind != "":
			var boss: = species(String(spot["boss"]))
			var tries: = 1 if kind == "meio" else int(run["chances"])
			var got: = false
			for t in tries:
				clock += 0.5 + CAST_T + 2.0 + react + 2.0
				var f: = sim_fight(boss, r.randi(), spot, kit, kind)
				clock += float(f["t"])
				if f["ok"]:
					got = true
					break
			if got:
				catches.append({"f": boss, "kg": roll_kg(boss, fr), "w": spot["water"]})
				bosses.append(String(spot["boss"]))
				if kind == "final":
					won = true
			elif kind == "final":
				lost = true
	return {"win": won and not lost, "why": "linhas" if lines <= 0 else ("chefe" if lost else ""), "catches": catches, "bosses": bosses, "lines": lines, "casts": casts, "time": clock,
		"school": school_n}
