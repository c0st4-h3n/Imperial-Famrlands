extends RefCounted


const LIST: = {
	"cercadinho": "res://scripts/minigames/cercadinho.gd", 
	"combo": "res://scripts/minigames/combo.gd", 
	"carrocas": "res://scripts/minigames/carrocas.gd", 
	"dado": "res://scripts/minigames/dado.gd", 
	"bando": "res://scripts/minigames/bando.gd", 
	"catapulta": "res://scripts/minigames/catapulta.gd", 
	"sobrevivente": "res://scripts/minigames/sobrevivente.gd", 
	"cozinha": "res://scripts/minigames/cozinha.gd", 
	"resgate": "res://scripts/minigames/resgate.gd", 
	"pesca": "res://scripts/minigames/pesca.gd", 
	"expedicao": "res://scripts/minigames/expedicao.gd", 
}




const OPEN_ALL: = true



const TICKETS: = {
	"cercadinho": {"name": "Estaca", "plural": "Estacas", "color": Color(0.72, 0.5, 0.28)}, 
	"combo": {"name": "Fita da Feira", "plural": "Fitas da Feira", "color": Color(0.92, 0.3, 0.45)}, 
	"carrocas": {"name": "Ferradura", "plural": "Ferraduras", "color": Color(0.62, 0.64, 0.7)}, 
	"dado": {"name": "Coroa", "plural": "Coroas", "color": Color(0.98, 0.74, 0.12)}, 
	"bando": {"name": "Pena", "plural": "Penas", "color": Color(0.35, 0.62, 0.95)}, 
	"catapulta": {"name": "Ovo Dourado", "plural": "Ovos Dourados", "color": Color(1.0, 0.82, 0.25)}, 
	"sobrevivente": {"name": "Milho", "plural": "Milhos", "color": Color(0.98, 0.84, 0.3)}, 
	"cozinha": {"name": "Colher de Pau", "plural": "Colheres de Pau", "color": Color(0.8, 0.55, 0.3)}, 
	"resgate": {"name": "Pino de Ouro", "plural": "Pinos de Ouro", "color": Color(0.95, 0.7, 0.15)}, 
	"pesca": {"name": "Escama", "plural": "Escamas", "color": Color(0.3, 0.78, 0.8)}, 
	"expedicao": {"name": "Mapa do Tesouro", "plural": "Mapas do Tesouro", "color": Color(0.85, 0.7, 0.45)}, 
}


static func ids() -> Array:
	return LIST.keys()


static func script_of(id: String) -> GDScript:
	return load(LIST[id])


static func info(id: String) -> Dictionary:
	return script_of(id).INFO



static func featured(now: float) -> String:
	var all: = ids()
	if all.is_empty():
		return ""
	all.sort()
	return all[int(now / 604800.0) % all.size()]



static func _decl(id: String, cname: String, fn: String, arg: Variant = null) -> Variant:
	var sc: = script_of(id)
	var cm: = sc.get_script_constant_map()
	if cm.has(cname):
		return cm[cname]
	return sc.call(fn) if arg == null else sc.call(fn, arg)


static func levels(id: String) -> Array:
	var l: Array = _decl(id, "LEVELS", "levels")
	return l if not l.is_empty() else [{}]


static func level_count(id: String) -> int:
	return levels(id).size()



static func worlds(id: String) -> Array:
	var w: Array = _decl(id, "WORLDS", "worlds")
	if w.is_empty():
		return [{"name": "Festival", "from": 1, "to": level_count(id), "stars_needed": 0}]
	return w


static func shop(id: String) -> Array:
	return _decl(id, "SHOP", "shop")


static func ticket(id: String) -> Dictionary:
	var t: Dictionary = _decl(id, "TICKET", "ticket", id)
	var def: Dictionary = TICKETS.get(id, {"name": "Ficha", "plural": "Fichas", "color": Color(0.98, 0.74, 0.12)})
	var out: = def.duplicate()
	out.merge(t, true)
	return out



static func world_of(id: String, lvl: int) -> int:
	var ws: = worlds(id)
	for i in ws.size():
		if lvl >= int(ws[i]["from"]) and lvl <= int(ws[i]["to"]):
			return i
	return 0
