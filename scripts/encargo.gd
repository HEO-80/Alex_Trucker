extends Control
## Al volver al almacén, el jefe dice qué pasa hoy. Si es algo de aquí, como la tubería, se
## juega ahora; lo demás sale en su momento del pedido. Las frases: datos/encargos.json.

const ARCHIVO := "res://datos/encargos.json"

@onready var _jefe: TextureRect = $Figuras/Jefe
@onready var _alex: TextureRect = $Figuras/Alex


## Si el jefe tiene algo que decir, o hay algo que arreglar, antes de este pedido.
static func toca() -> bool:
	var n := int(Guardado.leer("pedido"))
	return not Probar.activa and Guardado.leer("encargo_visto") < n and (not lineas(n).is_empty() or _tuberia(n))


static func _tuberia(n: int) -> bool:
	var semilla := int(Guardado.leer("semilla"))
	return Averia.toca(n, semilla) == "tuberia" and not Averia.hecha(n, semilla)


## Lo que dice el jefe. Por su cuenta ya no hay jefe.
static func lineas(n: int) -> Array:
	var que := Vueltas.juego(n)
	var v := Vueltas.vuelta(n)
	if Partida.propio() or (que == "almacen" and v == 0) or (que == "moto" and not Guardado.leer("moto_presentada")):
		return []  # la moto, la primera vez, tiene su propia conversación
	if que == "averia":
		que = Averia.toca(n, 0)
	var frases: Array = JSON.parse_string(FileAccess.get_file_as_string(ARCHIVO)).get(que, [])
	if Pedido.dos_camiones(n):  # lo del propio pedido y, además, lo del muelle
		var todas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ARCHIVO))
		return (frases.slice(0, 1) + todas.dos_camiones).map(func(x: Dictionary) -> Dictionary: return x.merged({"nombre": "JEFE"}))
	if frases.is_empty():
		return []
	var f: Dictionary = frases[0] if v == 0 or frases.size() == 1 else frases[1 + (v - 1) % (frases.size() - 1)]
	return [f.merged({"nombre": "JEFE"})]


func _ready() -> void:
	Sonido.tocar("almacen")
	_jefe.texture = load("res://assets/sprites/jefe_accion.png")
	_alex.texture = load("res://assets/sprites/alex_frente.png")
	_alex.modulate = Color(0.6, 0.6, 0.68)
	var interfaz := Control.new()
	interfaz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(interfaz)
	Ui.ajustar_a_zona_segura(interfaz)
	var n := int(Guardado.leer("pedido"))
	var dice := lineas(n)
	if dice:
		var d := Dialogo.new(dice)
		interfaz.add_child(d)
		await d.terminado
		d.queue_free()
	else:
		$Figuras.visible = false
	if _tuberia(n):
		await Averia.abrir(self, "tuberia", n)
	Guardado.escribir("encargo_visto", float(n))
	Partida.continuar(get_tree())
