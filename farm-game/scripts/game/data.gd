extends RefCounted


static var RES: = ["moedas", "graos", "madeira", "pedra", "milho", "repolho", "ovos", "leite", "girassol", "abobora", "farinha", "racao", "pao", "oleo", "torta", 
	"alface", "feijao", "maca", "la", "trufa", "pelo", 
	"tomate", "batata", "cana", "mandioca", "cebola", "morango", "laranja", "uva", "pimenta", "plumas", "molho", "pure", "tapioca", "suco", "geleia", "queijo", "manteiga", "peixe"]
static var RES_NAME: = {"moedas": "Moedas", "graos": "Grãos", "madeira": "Madeira", "pedra": "Pedra", "milho": "Milho", "repolho": "Repolho", "ovos": "Ovos", "leite": "Leite", 
	"girassol": "Girassol", "abobora": "Abóbora", "farinha": "Farinha", "racao": "Ração", "pao": "Pão", "oleo": "Óleo", "torta": "Torta", 
	"alface": "Alface", "feijao": "Feijão", "maca": "Maçã", "la": "Lã", "trufa": "Trufa", "pelo": "Pelo Fofo", 
	"tomate": "Tomate", "batata": "Batata", "cana": "Cana", "mandioca": "Mandioca", "cebola": "Cebola", "morango": "Morango", "laranja": "Laranja", "uva": "Uva", "pimenta": "Pimenta", "plumas": "Plumas", "molho": "Molho", "pure": "Purê", "tapioca": "Tapioca", "suco": "Suco", "geleia": "Geleia", "queijo": "Queijo", "manteiga": "Manteiga", "peixe": "Peixe"}
static var SILO_ITEMS: = ["graos", "milho", "repolho", "girassol", "abobora", "alface", "feijao", "maca", "tomate", "batata", "cana", "mandioca", "cebola", "morango", "laranja", "uva", "pimenta"]
static var BARN_ITEMS: = ["madeira", "pedra", "ovos", "leite", "farinha", "racao", "pao", "oleo", "torta", "la", "trufa", "pelo", "plumas", "molho", "pure", "tapioca", "suco", "geleia", "queijo", "manteiga", "peixe"]
const BASE_CAP: = 100
const CAP_PER_STORE: = 200

static var START: = {"moedas": 150, "graos": 60, "madeira": 60, "pedra": 0, "milho": 3, "repolho": 0, "ovos": 0, "leite": 0, 
	"girassol": 0, "abobora": 0, "farinha": 0, "racao": 0, "pao": 0, "oleo": 0, "torta": 0, "alface": 0, "feijao": 0, "maca": 0, "la": 0, "trufa": 0, "pelo": 0, 
	"tomate": 0, "batata": 0, "cana": 0, "mandioca": 0, "cebola": 0, "morango": 0, "laranja": 0, "uva": 0, "pimenta": 0, "plumas": 0, "molho": 0, "pure": 0, "tapioca": 0, "suco": 0, "geleia": 0, "queijo": 0, "manteiga": 0, "peixe": 0}

static var HOW: = {"moedas": "venda produtos na Banca da Feira e cumpra decretos", "graos": "plante trigo ou cenoura e colha", "madeira": "limpe árvores e troncos", 
	"pedra": "limpe pedras e pedregulhos", "milho": "plante milho", "repolho": "plante repolho (Palácio nível 2)", "ovos": "alimente as galinhas com milho", 
	"leite": "alimente as vacas com repolho", "girassol": "plante girassol (Palácio nível 2)", "abobora": "plante abóbora (Palácio nível 3)", 
	"farinha": "moa grãos no Moinho", "racao": "misture milho e grãos no Moinho", "pao": "asse farinha na Padaria", "oleo": "prense girassol na Prensa", 
	"torta": "asse farinha, abóbora e ovo na Padaria", "alface": "plante alface", "feijao": "plante feijão", "maca": "plante uma macieira (Palácio nível 2)", 
	"la": "alimente as ovelhas do Redil com alface", "trufa": "alimente os porcos do Chiqueiro com ração", "pelo": "alimente os coelhos da Toca com maçã", 
	"tomate": "plante tomate (Palácio nível 4)", "batata": "plante batata (Palácio nível 4)", "cana": "plante cana (Palácio nível 4)", "mandioca": "plante mandioca (Palácio nível 5)", "cebola": "plante cebola (Palácio nível 5)", "morango": "plante morango (Palácio nível 5)", "laranja": "plante uma laranjeira (Palácio nível 6)", "uva": "plante uva (Palácio nível 6)", "pimenta": "plante pimenta (Palácio nível 6)", "plumas": "alimente os perus do Terreiro com feijão", "molho": "cozinhe tomate e pimenta na Cozinha", "pure": "cozinhe batata e cebola na Cozinha", "tapioca": "faça de mandioca na Cozinha", "suco": "esprema laranja na Prensa", "geleia": "cozinhe morango e cana na Cozinha", "queijo": "faça de leite na Queijaria", "manteiga": "bata leite na Queijaria", "peixe": "pesque na Pescaria, na Barraca do Festival"}
static var USE: = {"moedas": "sementes, limpar terreno, decoração e a compra de vacas", "graos": "comprar bichos e construir o galinheiro", "madeira": "quase toda construção", 
	"pedra": "silo, celeiro, curral e evoluir o Palácio", "milho": "ração das galinhas", "repolho": "ração das vacas", "ovos": "decretos e evoluir o Palácio", 
	"leite": "decretos e evoluir o Palácio", "girassol": "vender ou prensar em óleo", "abobora": "vender ou assar em torta", 
	"farinha": "pão e torta", "racao": "vender; mais tarde, alimentar outros bichos", "pao": "vender e decretos", "oleo": "vender e decretos", "torta": "vender e decretos", 
	"alface": "alimentar ovelhas e vender", "feijao": "vender; mais tarde, ração de peru", "maca": "alimentar coelhos e vender", 
	"la": "vender; mais tarde, tecidos", "trufa": "vender; vale muito", "pelo": "vender; mais tarde, tecidos", 
	"tomate": "molho e venda", "batata": "purê e venda", "cana": "geleia e venda", "mandioca": "tapioca e venda", "cebola": "purê e venda", "morango": "geleia e venda", "laranja": "suco e venda", "uva": "vender; vale bem", "pimenta": "molho e venda", "plumas": "vender e evoluir o Palácio", "molho": "vender e evoluir o Palácio", "pure": "vender e decretos", "tapioca": "vender e decretos", "suco": "vender e decretos", "geleia": "vender e evoluir o Palácio", "queijo": "vender e evoluir o Palácio", "manteiga": "vender e decretos", "peixe": "vender; o gato agradece"}


static var PRICE: = {"graos": 1, "milho": 3, "repolho": 6, "ovos": 10, "leite": 30, "madeira": 2, "pedra": 2, "girassol": 10, "abobora": 80, "alface": 5, "feijao": 5, "maca": 6, "la": 24, "trufa": 60, "pelo": 16, 
	"tomate": 9, "batata": 7, "cana": 12, "mandioca": 15, "cebola": 10, "morango": 11, "laranja": 9, "uva": 18, "pimenta": 30, "plumas": 40, "peixe": 12}
const CRAFT_MARGIN: = 1.25
const CRAFT_PER_MIN: = 3.0
const SLOTS: = 3
static var SELL_ORDER: = ["graos", "milho", "repolho", "alface", "feijao", "maca", "girassol", "abobora", "tomate", "batata", "cana", "mandioca", "cebola", "morango", "laranja", "uva", "pimenta", "ovos", "pelo", "la", "leite", "trufa", "plumas", "peixe", "farinha", "racao", "pao", "oleo", "torta", "molho", "pure", "tapioca", "suco", "geleia", "queijo", "manteiga", "madeira", "pedra"]
const REFUND: = 0.5
static var VALUE: = {"graos": 1, "madeira": 2, "pedra": 3, "milho": 4, "repolho": 8, "ovos": 12, "leite": 40, "girassol": 13, "abobora": 100, "alface": 7, "feijao": 7, "maca": 8, "la": 30, "trufa": 75, "pelo": 20, 
	"tomate": 12, "batata": 9, "cana": 16, "mandioca": 20, "cebola": 13, "morango": 14, "laranja": 12, "uva": 23, "pimenta": 39, "plumas": 52, "peixe": 16}
const SPAWN_EVERY: = 100.0

const REGION_BASE: = {"moedas": 80, "madeira": 25}
const REGION_STEP: = {"moedas": 70, "madeira": 20, "pedra": 15}
const RING1: = 6
const RING2: = 8
const MAX_OBSTACLES: = 40


static var ITEMS: = {
	"palacio": {"name": "Palácio do Galinheiro", "size": [4, 4], "cat": "base"}, 
	"posto": {"name": "Posto Imperial", "size": [3, 3], "cat": "build", "cost": {}, "time": 0, "desc": "A bandeira do Imperador nesta ilha. O Palácio fica na Ilha Central."}, 
	"cabana": {"name": "Cabana dos Castores", "size": [2, 2], "cat": "build", "cost": {"moedas": 300}, "time": 0, "limit": [2, 2, 3, 3, 4, 4], "desc": "Cada cabana abriga um castor construtor."}, 


	"serraria": {"name": "Serraria", "size": [3, 3], "cat": "build", "cost": {"madeira": 60, "pedra": 20}, "time": 60, "limit": [1, 1, 2, 2, 3, 3], 
		"makes": {"res": "madeira", "n": 4, "every": 60, "hold": 60}, "desc": "Produz madeira devagar e sempre. Toque para coletar."}, 
	"pedreira": {"name": "Pedreira", "size": [3, 3], "cat": "build", "cost": {"madeira": 80}, "time": 90, "limit": [1, 1, 2, 2, 3, 3], 
		"makes": {"res": "pedra", "n": 3, "every": 60, "hold": 45}, "desc": "Produz pedra devagar e sempre. Toque para coletar."}, 

	"cabana_auto": {"name": "Cabana do Lenhador", "size": [2, 2], "cat": "build", "cost": {"moedas": 400, "madeira": 80}, "time": 120, "limit": [0, 1, 1, 2, 2, 2], 
		"auto": {"slow": 3.0}, "desc": "O castor lenhador limpa o mato sozinho: sem pressa, sem cobrar e sem ocupar os outros castores."}, 
	"canteiro": {"name": "Canteiro", "size": [2, 2], "cat": "build", "cost": {"madeira": 10}, "time": 8, "limit": [6, 10, 16, 20, 24, 28], "desc": "Terra arada para plantar."}, 
	"galinheiro": {"name": "Galinheiro", "size": [3, 3], "cat": "build", "cost": {"madeira": 40, "graos": 20}, "time": 45, "limit": [1, 2, 2, 3, 3, 3], "desc": "Casa de até 3 galinhas."}, 
	"curral": {"name": "Curral", "size": [4, 4], "cat": "build", "cost": {"madeira": 120, "pedra": 50}, "time": 150, "limit": [0, 1, 2, 2, 3, 3], "desc": "Casa de até 2 vacas."}, 
	"toca": {"name": "Toca", "size": [2, 2], "cat": "build", "cost": {"madeira": 40, "graos": 30}, "time": 40, "limit": [0, 1, 2, 2, 3, 3], "desc": "Casa de até 4 coelhos."}, 
	"redil": {"name": "Redil", "size": [3, 3], "cat": "build", "cost": {"madeira": 80, "pedra": 20}, "time": 90, "limit": [0, 1, 2, 2, 3, 3], "desc": "Casa de até 3 ovelhas."}, 
	"chiqueiro": {"name": "Chiqueiro", "size": [3, 3], "cat": "build", "cost": {"madeira": 90, "pedra": 30}, "time": 120, "limit": [0, 1, 2, 2, 2, 3], "desc": "Casa de até 2 porcos."}, 
	"terreiro": {"name": "Terreiro", "size": [3, 3], "cat": "build", "cost": {"madeira": 120, "pedra": 60}, "time": 150, "limit": [0, 0, 0, 1, 2, 2], "desc": "Casa de até 3 perus."}, 
	"silo": {"name": "Silo", "size": [2, 2], "cat": "build", "cost": {"madeira": 40, "pedra": 15}, "time": 60, "limit": [1, 2, 3, 4, 5, 6], "desc": "Guarda mais grãos, milho e repolho."}, 
	"celeiro": {"name": "Celeiro", "size": [4, 3], "cat": "build", "cost": {"madeira": 80, "pedra": 40}, "time": 120, "limit": [1, 1, 2, 3, 4, 5], "desc": "Guarda mais madeira, pedra, ovos e leite."}, 
	"festival": {"name": "Barraca do Festival", "size": [3, 3], "cat": "build", "cost": {"madeira": 40}, "time": 20, "limit": [1, 1, 1, 1, 1, 1], "desc": "Os minigames da fazenda. Cada barraca construída dá +1 de energia de festival máxima."}, 
	"banca": {"name": "Banca da Feira", "size": [2, 2], "cat": "build", "cost": {"madeira": 15}, "time": 10, "limit": [1, 1, 1, 1, 1, 1], "desc": "Venda aqui o que a fazenda produz e ganhe moedas."}, 
	"moinho": {"name": "Moinho", "size": [3, 3], "cat": "build", "cost": {"madeira": 40}, "time": 40, "limit": [1, 1, 1, 1, 1, 1], "desc": "Mói grãos em farinha e mistura ração."}, 
	"padaria": {"name": "Padaria", "size": [3, 3], "cat": "build", "cost": {"madeira": 60, "pedra": 20}, "time": 90, "limit": [1, 1, 1, 1, 1, 1], "desc": "Assa pão e torta."}, 
	"prensa": {"name": "Prensa de Óleo", "size": [2, 2], "cat": "build", "cost": {"madeira": 50, "pedra": 25}, "time": 60, "limit": [0, 1, 1, 1, 1, 1], "desc": "Prensa girassol em óleo."}, 
	"cozinha": {"name": "Cozinha da Vila", "size": [3, 3], "cat": "build", "cost": {"madeira": 150, "pedra": 100}, "time": 180, "limit": [0, 0, 0, 1, 1, 1], "desc": "Faz molho, purê, tapioca e geleia."}, 
	"queijaria": {"name": "Queijaria", "size": [3, 3], "cat": "build", "cost": {"madeira": 200, "pedra": 150}, "time": 240, "limit": [0, 0, 0, 0, 1, 1], "desc": "Transforma leite em queijo e manteiga."}, 
	"mural": {"name": "Mural de Decretos", "size": [2, 1], "cat": "build", "cost": {"madeira": 15}, "time": 10, "limit": [1, 1, 1, 1, 1, 1], "desc": "Onde o Imperador afixa suas ordens."}, 
	"cerca": {"name": "Cerca", "size": [1, 1], "cat": "decor", "cost": {"moedas": 5}, "chain": true}, 
	"caminho_terra": {"name": "Caminho de terra", "size": [1, 1], "cat": "decor", "cost": {"moedas": 2}, "chain": true, "flat": true}, 
	"caminho_pedra": {"name": "Caminho de pedra", "size": [1, 1], "cat": "decor", "cost": {"moedas": 4}, "chain": true, "flat": true}, 
	"flores": {"name": "Canteiro de flores", "size": [1, 1], "cat": "decor", "cost": {"moedas": 10}}, 
	"arbusto": {"name": "Arbusto", "size": [1, 1], "cat": "decor", "cost": {"moedas": 8}}, 
	"feno": {"name": "Monte de feno", "size": [1, 1], "cat": "decor", "cost": {"moedas": 12}}, 
	"placa": {"name": "Placa", "size": [1, 1], "cat": "decor", "cost": {"moedas": 15}}, 
	"lampiao": {"name": "Lampião", "size": [1, 1], "cat": "decor", "cost": {"moedas": 20}}, 
	"banco": {"name": "Banco", "size": [2, 1], "cat": "decor", "cost": {"moedas": 18}}, 
	"barril": {"name": "Barril", "size": [1, 1], "cat": "decor", "cost": {"moedas": 10}}, 
	"bandeira": {"name": "Bandeira imperial", "size": [1, 1], "cat": "decor", "cost": {"moedas": 25}}, 
	"poco": {"name": "Poço", "size": [2, 2], "cat": "decor", "cost": {"moedas": 60}}, 
	"obs_macieira": {"name": "Macieira", "size": [2, 2], "cat": "obs", "cost": {"moedas": 10}, "time": 20, "yield": {"madeira": 22}}, 
	"obs_pinheiro": {"name": "Pinheiro", "size": [2, 2], "cat": "obs", "cost": {"moedas": 10}, "time": 20, "yield": {"madeira": 18}}, 
	"obs_pedra": {"name": "Pedra", "size": [1, 1], "cat": "obs", "cost": {"moedas": 15}, "time": 30, "yield": {"pedra": 15}}, 
	"obs_pedregulho": {"name": "Pedregulho", "size": [2, 2], "cat": "obs", "cost": {"moedas": 40}, "time": 60, "yield": {"pedra": 40}}, 
	"obs_moita": {"name": "Moita", "size": [1, 1], "cat": "obs", "cost": {}, "time": 5, "yield": {"graos": 3}}, 
	"obs_tronco": {"name": "Tronco caído", "size": [2, 1], "cat": "obs", "cost": {}, "time": 8, "yield": {"madeira": 10}}, 

}
static var BUILD_ORDER: = ["canteiro", "banca", "festival", "galinheiro", "moinho", "padaria", "silo", "celeiro", "mural", "curral", "toca", "redil", "chiqueiro", "terreiro", "prensa", "cozinha", "queijaria", "cabana", "serraria", "pedreira", "cabana_auto"]
const DECOR_ORDER: = ["cerca", "caminho_terra", "caminho_pedra", "flores", "arbusto", "feno", "placa", "lampiao", "banco", "barril", "bandeira", "poco"]






static var CROPS: = {
	"cenoura": {"name": "Cenoura", "t": 120, "seed": 1, "out": {"graos": 5}, "level": 1, 
		"look": {"form": "raiz", "leaf": Color(0.3, 0.72, 0.25), "fruit": Color(1.0, 0.5, 0.1)}}, 
	"trigo": {"name": "Trigo", "t": 300, "seed": 2, "out": {"graos": 14}, "level": 1, 
		"look": {"form": "cereal", "leaf": Color(0.55, 0.78, 0.3), "fruit": Color(1.0, 0.82, 0.25)}}, 
	"alface": {"name": "Alface", "t": 480, "seed": 3, "out": {"alface": 3}, "level": 1, 
		"look": {"form": "rasteira", "head": "folhas", "leaf": Color(0.55, 0.85, 0.35), "fruit": Color(0.72, 0.93, 0.45)}}, 
	"feijao": {"name": "Feijão", "t": 720, "seed": 4, "out": {"feijao": 4}, "level": 1, 
		"look": {"form": "arbusto", "leaf": Color(0.28, 0.62, 0.26), "fruit": Color(0.5, 0.22, 0.45), "pod": "vagem"}}, 
	"milho": {"name": "Milho", "t": 900, "seed": 4, "out": {"milho": 3}, "level": 1, 
		"look": {"form": "pe", "leaf": Color(0.35, 0.7, 0.25), "fruit": Color(1.0, 0.85, 0.2), "top": "espiga", "h": 1.25}}, 
	"repolho": {"name": "Repolho", "t": 1800, "seed": 6, "out": {"repolho": 2}, "level": 2, 
		"look": {"form": "rasteira", "head": "repolho", "leaf": Color(0.35, 0.65, 0.28), "fruit": Color(0.62, 0.85, 0.4)}}, 
	"macieira": {"name": "Macieira", "t": 1800, "seed": 30, "out": {"maca": 4}, "level": 2, "perennial": true, "regrow": 600, 
		"look": {"form": "arvore", "leaf": Color(0.3, 0.68, 0.25), "fruit": Color(0.95, 0.15, 0.15)}}, 
	"girassol": {"name": "Girassol", "t": 3600, "seed": 8, "out": {"girassol": 3}, "level": 2, 
		"look": {"form": "pe", "leaf": Color(0.36, 0.72, 0.25), "fruit": Color(1.0, 0.82, 0.1), "top": "flor", "h": 0.6}}, 
	"abobora": {"name": "Abóbora", "t": 10800, "seed": 15, "out": {"abobora": 1}, "level": 3, 
		"look": {"form": "rasteira", "head": "abobora", "leaf": Color(0.36, 0.72, 0.25), "fruit": Color(1.0, 0.52, 0.1)}}, 

	"tomate": {"name": "Tomate", "t": 1200, "seed": 8, "out": {"tomate": 3}, "level": 4, 
		"look": {"form": "arbusto", "leaf": Color(0.3, 0.66, 0.26), "fruit": Color(0.95, 0.2, 0.15)}}, 
	"batata": {"name": "Batata", "t": 1500, "seed": 8, "out": {"batata": 4}, "level": 4, 
		"look": {"form": "raiz", "leaf": Color(0.25, 0.6, 0.3), "fruit": Color(0.85, 0.7, 0.45)}}, 
	"cana": {"name": "Cana", "t": 2400, "seed": 10, "out": {"cana": 3}, "level": 4, 
		"look": {"form": "cereal", "leaf": Color(0.45, 0.8, 0.35), "fruit": Color(0.75, 0.9, 0.45)}}, 
	"cebola": {"name": "Cebola", "t": 1800, "seed": 9, "out": {"cebola": 3}, "level": 5, 
		"look": {"form": "raiz", "leaf": Color(0.4, 0.75, 0.45), "fruit": Color(0.8, 0.5, 0.75)}}, 
	"morango": {"name": "Morango", "t": 2700, "seed": 12, "out": {"morango": 4}, "level": 5, 
		"look": {"form": "arbusto", "leaf": Color(0.25, 0.62, 0.22), "fruit": Color(1.0, 0.25, 0.4)}}, 
	"mandioca": {"name": "Mandioca", "t": 3600, "seed": 12, "out": {"mandioca": 3}, "level": 5, 
		"look": {"form": "pe", "leaf": Color(0.3, 0.62, 0.3), "fruit": Color(0.6, 0.42, 0.28), "top": "espiga", "h": 0.95}}, 
	"laranjeira": {"name": "Laranjeira", "t": 3600, "seed": 60, "out": {"laranja": 4}, "level": 6, "perennial": true, "regrow": 900, 
		"look": {"form": "arvore", "leaf": Color(0.2, 0.58, 0.28), "fruit": Color(1.0, 0.6, 0.1)}}, 
	"uva": {"name": "Uva", "t": 5400, "seed": 20, "out": {"uva": 4}, "level": 6, 
		"look": {"form": "arbusto", "leaf": Color(0.35, 0.65, 0.3), "fruit": Color(0.5, 0.25, 0.7)}}, 
	"pimenta": {"name": "Pimenta", "t": 7200, "seed": 25, "out": {"pimenta": 3}, "level": 6, 
		"look": {"form": "arbusto", "leaf": Color(0.22, 0.55, 0.25), "fruit": Color(0.95, 0.12, 0.1), "pod": "vagem"}}, 
}
static var CROP_ORDER: = ["cenoura", "trigo", "alface", "feijao", "milho", "repolho", "macieira", "girassol", "abobora", 
	"tomate", "batata", "cana", "cebola", "morango", "mandioca", "laranjeira", "uva", "pimenta"]
const FORMS: = ["raiz", "cereal", "pe", "rasteira", "arbusto", "arvore"]



static var ANIMALS: = {
	"galinha": {"name": "Galinha", "home": "galinheiro", "cap": 3, "cost": {"graos": 25}, "feed": {"milho": 1}, "t": 90, "out": {"ovos": 1}}, 
	"vaca": {"name": "Vaca", "home": "curral", "cap": 2, "cost": {"graos": 80, "moedas": 100}, "feed": {"repolho": 2}, "t": 300, "out": {"leite": 1}}, 
	"coelho": {"name": "Coelho", "home": "toca", "cap": 4, "cost": {"graos": 30, "moedas": 20}, "feed": {"maca": 1}, "t": 150, "out": {"pelo": 1}, 
		"look": {"body": "saltitante", "color": Color(0.93, 0.9, 0.86), "fat": 0.25, "head": 0.2, "ears": "longa", "tail": "pompom", "snout": "nariz", 
			"nose": Color(1.0, 0.6, 0.7), "teeth": true, "says": ["nhac", "...", "!"], "quirk": "pinote", "speed": 2.4}}, 
	"ovelha": {"name": "Ovelha", "home": "redil", "cap": 3, "cost": {"graos": 60, "moedas": 60}, "feed": {"alface": 2}, "t": 240, "out": {"la": 1}, 
		"look": {"body": "quadrupede", "color": Color(0.99, 0.97, 0.93), "color2": Color(0.88, 0.86, 0.85), "pat": "mescla", "face": Color(0.22, 0.19, 0.22), 
			"wool": true, "tuft": true, "fat": 0.37, "len": 0.42, "leg": 0.22, "head": 0.19, "ears": "lateral", "tail": "toco", 
			"says": ["MÉÉÉ", "béé?", "Mé."], "quirk": "pulo", "speed": 1.2}}, 
	"porco": {"name": "Porco", "home": "chiqueiro", "cap": 2, "cost": {"graos": 80, "moedas": 120}, "feed": {"racao": 1}, "t": 480, "out": {"trufa": 1}, 
		"look": {"body": "quadrupede", "color": Color(1.0, 0.7, 0.74), "color2": Color(0.95, 0.56, 0.64), "pat": "malhas", "pat_s": 2.0, 
			"face": Color(1.0, 0.7, 0.74), "nose": Color(0.95, 0.5, 0.6), "fat": 0.38, "len": 0.5, "leg": 0.16, "head": 0.25, "ears": "pontuda", 
			"ear_in": Color(0.95, 0.5, 0.6), "tail": "enrolado", "snout": "focinho", "says": ["OINC", "oinc oinc", "Ronc."], "quirk": "rolar", "speed": 1.1}}, 
	"peru": {"name": "Peru", "home": "terreiro", "cap": 3, "cost": {"graos": 100, "moedas": 150}, "feed": {"feijao": 2}, "t": 360, "out": {"plumas": 1}, 
		"look": {"body": "ave", "color": Color(0.45, 0.3, 0.22), "color2": Color(0.75, 0.45, 0.2), "face": Color(0.55, 0.7, 0.9), "comb": Color(0.9, 0.15, 0.15), 
			"fat": 0.34, "leg": 0.26, "head": 0.15, "eye": 0.5, "tail": "leque", "says": ["GLU GLU", "glu?", "Glu."], "quirk": "bater", "speed": 1.4}}, 
}
static var ANIMAL_ORDER: = ["galinha", "coelho", "ovelha", "vaca", "porco", "peru"]



static var HELPERS: = {
	"cachorro": {"name": "Cachorro Pastor", "level": 2, "cost": {"moedas": 250, "ovos": 5}, "effect": {"animal_speed": 0.8}, 
		"desc": "Mantém os bichos na linha: todos produzem 20% mais rápido.", "near": "bichos", 
		"look": {"body": "quadrupede", "color": Color(0.85, 0.6, 0.34), "color2": Color(0.99, 0.96, 0.9), "pat": "malhas", "pat_s": 1.6, 
			"face": Color(0.85, 0.6, 0.34), "ear": Color(0.5, 0.32, 0.2), "fat": 0.25, "len": 0.42, "leg": 0.3, "head": 0.23, "ears": "caida", 
			"tail": "peludo", "snout": "nariz", "says": ["AU!", "au au", "Rrr... au?"], "quirk": "rabo", "speed": 3.2}}, 
	"gato": {"name": "Gato de Celeiro", "level": 2, "cost": {"moedas": 200, "leite": 2}, "effect": {"cap": 50}, 
		"desc": "Espanta os ratos: silo e celeiro guardam 50 a mais de cada.", "near": "armazem", 
		"look": {"body": "quadrupede", "color": Color(0.96, 0.62, 0.24), "color2": Color(0.8, 0.42, 0.12), "pat": "listras", "pat_s": 5.0, 
			"face": Color(0.96, 0.62, 0.24), "muzzle": Color(1, 0.97, 0.92), "nose": Color(1.0, 0.55, 0.6), "fat": 0.2, "len": 0.36, "leg": 0.2, 
			"head": 0.21, "eye": 0.42, "ears": "pontuda", "tail": "longo", "tip": Color(1, 0.97, 0.92), "snout": "nariz", 
			"says": ["miau", "prrr", "..."], "quirk": "soneca", "speed": 2.0}}, 
	"burro": {"name": "Burro de Carga", "level": 4, "cost": {"moedas": 600, "la": 4}, "effect": {"auto_collect": 1.0}, 
		"desc": "Passa nas casas e coleta sozinho o que os bichos produzem.", "near": "bichos", 
		"look": {"body": "quadrupede", "color": Color(0.62, 0.6, 0.62), "color2": Color(0.4, 0.38, 0.42), "face": Color(0.62, 0.6, 0.62), "muzzle": Color(0.95, 0.93, 0.9), 
			"belly": Color(0.9, 0.88, 0.86), "fat": 0.32, "len": 0.5, "leg": 0.36, "head": 0.24, "ears": "longa", "ear_in": Color(0.85, 0.75, 0.75), 
			"tail": "peludo", "tip": Color(0.3, 0.28, 0.3), "snout": "nariz", "says": ["IÓÓÓ", "ió?", "Hmpf."], "quirk": "pulo", "speed": 1.6}}, 
}
static var HELPER_ORDER: = ["cachorro", "gato", "burro"]
const BODIES: = ["quadrupede", "saltitante", "ave", "alado", "comprido", "mole", "aquatico"]

const PALACE: = [
	{}, 
	{"cost": {"madeira": 120, "pedra": 30, "ovos": 6}, "time": 120}, 
	{"cost": {"madeira": 300, "pedra": 150, "ovos": 15, "leite": 6}, "time": 480}, 

	{"cost": {"madeira": 400, "pedra": 200, "pao": 5, "la": 5}, "time": 900}, 
	{"cost": {"madeira": 600, "pedra": 500, "molho": 6, "plumas": 6}, "time": 1800}, 
	{"cost": {"madeira": 900, "pedra": 800, "queijo": 8, "geleia": 8, "trufa": 5}, "time": 3600}, 
]
const PALACE_NAME: = ["Galinheiro de Tábua", "Galinheiro com Puleiro", "Sobrado Imperial", "Casarão de Pedra", "Torre do Galo", "Castelo da Vila"]









static var ISLANDS: = {
	"central": {"name": "Ilha Central", "seed": 7, 
		"theme": {"ground": Color(0.42, 0.76, 0.26), "cloud": Color(1, 1, 1), "ambient": Color(0.62, 0.66, 0.95), "sun": Color(1.0, 0.95, 0.84), 
			"sky_top": Color(0.22, 0.5, 0.95), "sky_horizon": Color(0.72, 0.9, 1.0), "puddles": 0}, 
		"obstacles": {"start": {"obs_macieira": 5, "obs_pinheiro": 5, "obs_pedra": 5, "obs_pedregulho": 2, "obs_moita": 7, "obs_tronco": 3}, 
			"spawn": ["obs_moita", "obs_tronco", "obs_tronco", "obs_pedra", "obs_pinheiro", "obs_macieira"], 
			"spawn_vila": ["obs_moita", "obs_tronco", "obs_tronco", "obs_tronco", "obs_pedra", "obs_pedra", "obs_pedregulho", "obs_pedregulho", "obs_pinheiro", "obs_pinheiro", "obs_macieira"]}}, 
}
static var ISLAND_ORDER: = ["central"]





const UP_MAX: = 3
const UP_COST: = [1.5, 3.0]
const UP_TIME: = [2.0, 4.0]
const UP_PALACE: = [1, 2, 4]
static var UPGRADABLE: = ["galinheiro", "curral", "toca", "redil", "chiqueiro", "terreiro", "moinho", "padaria", "prensa", "cozinha", "queijaria", 
	"silo", "celeiro", "cabana", "canteiro", "serraria", "pedreira", "cabana_auto"]

const UP_HOUSE_CAP: = 1
const UP_SPEED: = 0.85
const UP_YIELD: = 0.25
const UP_MAKES: = 1.0
const UP_BEAVER: = 0.05

const BUY_MARKUP: = 4
const BUY_ITEMS: = ["madeira", "pedra"]


const MG_ENERGY_MAX: = 5
const MG_FESTIVAL_BONUS: = 1
const MG_ENERGY_EVERY: = 900.0


const ERAS: = [{"name": "Era da Roça", "from": 1}, {"name": "Era da Vila", "from": 4}]



static var RECIPES: = {
	"farinha": {"at": "moinho", "in": {"graos": 10}, "t": 60, "out": 1}, 
	"racao": {"at": "moinho", "in": {"milho": 2, "graos": 4}, "t": 45, "out": 2}, 
	"pao": {"at": "padaria", "in": {"farinha": 2}, "t": 120, "out": 1}, 
	"torta": {"at": "padaria", "in": {"farinha": 1, "abobora": 1, "ovos": 1}, "t": 180, "out": 1, "lvl": 2}, 
	"oleo": {"at": "prensa", "in": {"girassol": 3}, "t": 90, "out": 1}, 
	"suco": {"at": "prensa", "in": {"laranja": 3}, "t": 120, "out": 1}, 
	"molho": {"at": "cozinha", "in": {"tomate": 3}, "t": 150, "out": 1}, 
	"pure": {"at": "cozinha", "in": {"batata": 3, "cebola": 1}, "t": 180, "out": 1}, 
	"tapioca": {"at": "cozinha", "in": {"mandioca": 2}, "t": 150, "out": 1}, 
	"geleia": {"at": "cozinha", "in": {"morango": 2, "cana": 1}, "t": 240, "out": 1, "lvl": 2}, 
	"queijo": {"at": "queijaria", "in": {"leite": 2}, "t": 300, "out": 1}, 
	"manteiga": {"at": "queijaria", "in": {"leite": 1}, "t": 150, "out": 1, "lvl": 2}, 
}
static var RECIPE_ORDER: = ["farinha", "racao", "pao", "torta", "oleo", "suco", "molho", "pure", "tapioca", "geleia", "queijo", "manteiga"]

static var DECREES: = [
	{"type": "deliver", "item": "graos", "n": [15, 30, 60], "level": 1, "text": "DECRETO: o povo exige %d grãos. O povo sou eu."}, 
	{"type": "count", "key": "harvest", "n": [4, 8, 14], "level": 1, "text": "Colha %d plantações. Minha coroa precisa de testemunhas."}, 
	{"type": "count", "key": "clear", "n": [2, 3, 5], "level": 1, "text": "Remova %d obstáculos. Eles me olham torto."}, 
	{"type": "deliver", "item": "madeira", "n": [20, 40, 80], "level": 1, "text": "Entregue %d de madeira para o novo trono reserva."}, 
	{"type": "count", "key": "decor", "n": [3, 5, 8], "level": 1, "text": "Coloque %d decorações. Império feio é república."}, 
	{"type": "deliver", "item": "milho", "n": [3, 6, 12], "level": 1, "text": "Imposto do milho: %d espigas, sem recibo."}, 
	{"type": "deliver", "item": "ovos", "n": [3, 6, 10], "level": 1, "text": "Recolha %d ovos para o Museu do Ovo."}, 
	{"type": "count", "key": "feed", "n": [3, 6, 10], "level": 1, "text": "Alimente bichos %d vezes. Súdito de barriga cheia não conspira."}, 
	{"type": "deliver", "item": "repolho", "n": [2, 4, 8], "level": 2, "text": "Tragam %d repolhos. É para um amigo."}, 
	{"type": "deliver", "item": "leite", "n": [1, 2, 4], "level": 2, "text": "O banho imperial requer %d baldes de leite."}, 
	{"type": "deliver", "item": "pedra", "n": [10, 20, 40], "level": 2, "text": "Preciso de %d pedras para atirar em repúblicas."}, 
	{"type": "deliver", "item": "farinha", "n": [2, 4, 8], "level": 1, "needs": "moinho", "text": "Quero %d sacos de farinha. Para um projeto secreto de bolo."}, 
	{"type": "deliver", "item": "pao", "n": [1, 3, 6], "level": 1, "needs": "padaria", "text": "O povo pede pão: %d. Circo eu já tenho."}, 
	{"type": "deliver", "item": "oleo", "n": [1, 2, 4], "level": 2, "needs": "prensa", "text": "Tragam %d frascos de óleo. As dobradiças do trono rangem."}, 
	{"type": "deliver", "item": "la", "n": [2, 4, 6], "level": 2, "needs": "redil", "text": "Preciso de %d novelos de lã. O trono é frio."}, 
	{"type": "deliver", "item": "tomate", "n": [6, 12, 18], "level": 4, "text": "Tragam %d tomates. Vou julgar uma peça de teatro."}, 
	{"type": "deliver", "item": "molho", "n": [2, 4, 6], "level": 4, "needs": "cozinha", "text": "A Vila exige %d potes de molho. A Vila sou eu."}, 
	{"type": "deliver", "item": "queijo", "n": [2, 3, 5], "level": 5, "needs": "queijaria", "text": "Entreguem %d queijos. É para uma armadilha de ministro."}, 
	{"type": "deliver", "item": "geleia", "n": [2, 4, 6], "level": 5, "needs": "cozinha", "text": "Quero %d potes de geleia no café da manhã imperial."}, 
]






const PACKS: = [
	"res://scripts/game/islands/pantano.gd", 
	"res://scripts/game/islands/central_extra.gd", 
	"res://scripts/game/islands/expedicao_extra.gd", 
	"res://scripts/game/islands/celeste.gd", 
	"res://scripts/game/islands/canion.gd", 
	"res://scripts/game/islands/ferro.gd", 
	"res://scripts/game/islands/alien.gd", 
	"res://scripts/game/islands/floresta.gd", 
	"res://scripts/game/islands/pico.gd", 
	"res://scripts/game/islands/recife.gd", 
	"res://scripts/game/islands/vulcao.gd", 
]
static var RES_COLOR: = {}
static var PACK_MODELS: Array = []


static func _static_init() -> void :
	for path: String in PACKS:
		merge_pack(load(path).PACK)



static func merge_pack(pk: Dictionary) -> void :

	if pk.has("island"):
		var id: String = pk["id"]
		ISLANDS[id] = pk["island"]
		if not id in ISLAND_ORDER:
			ISLAND_ORDER.append(id)
	for k: String in pk.get("res", {}):
		var r: Dictionary = pk["res"][k]
		if not k in RES:
			RES.append(k)
		RES_NAME[k] = r["name"]
		START[k] = 0
		HOW[k] = r["how"]
		USE[k] = r["use"]
		RES_COLOR[k] = r["color"]
		if r.has("price"):
			PRICE[k] = r["price"]
			VALUE[k] = r.get("value", int(round(r["price"] * 1.3)))
		var store: Array = SILO_ITEMS if r.get("store", "silo") == "silo" else BARN_ITEMS
		if not k in store:
			store.append(k)
		if not r.get("no_sell", false):
			_insert(SELL_ORDER, k, r.get("sell_after", ""))
	for k: String in pk.get("items", {}):
		ITEMS[k] = pk["items"][k]
		if ITEMS[k]["cat"] == "build":
			_insert(BUILD_ORDER, k, pk["items"][k].get("after", ""))
			if pk["items"][k].get("upgradable", false) and not k in UPGRADABLE:
				UPGRADABLE.append(k)
	for k: String in pk.get("crops", {}):
		CROPS[k] = pk["crops"][k]
		_insert(CROP_ORDER, k, pk["crops"][k].get("after", ""))
	for k: String in pk.get("animals", {}):
		ANIMALS[k] = pk["animals"][k]
		_insert(ANIMAL_ORDER, k, pk["animals"][k].get("after", ""))
	for k: String in pk.get("helpers", {}):
		HELPERS[k] = pk["helpers"][k]
		_insert(HELPER_ORDER, k, "")
	for k: String in pk.get("recipes", {}):
		RECIPES[k] = pk["recipes"][k]
		_insert(RECIPE_ORDER, k, pk["recipes"][k].get("after", ""))
	for dc: Dictionary in pk.get("decrees", []):
		DECREES.append(dc)
	if pk.has("models"):
		PACK_MODELS.append(pk["models"])


static func _insert(list: Array, k: String, after: String) -> void :
	if k in list:
		return
	var i: = list.find(after)
	if i < 0:
		list.append(k)
	else:
		list.insert(i + 1, k)
