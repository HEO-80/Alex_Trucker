extends Control
## Presenta el minijuego corto que toca entre dos pedidos (cortos.gd) y lo pone en marcha.
## Habla el jefe, con las frases de datos/encargos.json; si no tiene para ese, un cuadro.

const TITULOS := {
	"tuberia": ["SE HA ROTO LA TUBERÍA", "El almacén se está inundando."],
	"bateria": ["CAMBIO DE BATERÍA", "Antes de seguir, cambia la batería del toro."],
	"aparcar": ["MARCHA ATRÁS", "Antes de cargar, mete el camión en el muelle."],
	"torre": ["LA TORRE", "El camión se retrasa."],
	"moto": ["PAQUETE URGENTE", "Hay que llevarlo en moto."],
}

@onready var _jefe: TextureRect = $Figuras/Jefe
@onready var _alex: TextureRect = $Figuras/Alex


func _ready() -> void:
	Sonido.tocar("almacen")
	Cortos.activo = false
	Cortos.ganado = false
	_jefe.texture = load("res://assets/sprites/jefe_accion.png")
	_alex.texture = load("res://assets/sprites/alex_frente.png")
	_alex.modulate = Color(0.6, 0.6, 0.68)
	var interfaz := Control.new()
	interfaz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(interfaz)
	Ui.ajustar_a_zona_segura(interfaz)
	var cual := Cortos.cual()
	var frase := _frase(cual)
	$Figuras.visible = not frase.is_empty()
	if frase:
		var d := Dialogo.new([frase])
		interfaz.add_child(d)
		await d.terminado
		d.queue_free()
		_jugar(cual)
		return
	var c := Ui.cuadro(interfaz, TITULOS[cual][0], [], [["EMPEZAR", func() -> void:
		interfaz.queue_free()
		_jugar(cual)]], -1, false)
	Ui.poner_mensaje(c, TITULOS[cual][1])


## Las de aparcar hablan del destino: aquí no valen.
func _frase(cual: String) -> Dictionary:
	if Partida.propio() or cual == "aparcar":
		return {}
	var frases: Array = JSON.parse_string(FileAccess.get_file_as_string("res://datos/encargos.json")).get(cual, [])
	return {} if frases.is_empty() else frases[-1].merged({"nombre": "JEFE"})


func _jugar(cual: String) -> void:
	var grado := Vueltas.grado(int(Guardado.leer("pedido")))
	Cortos.activo = true
	match cual:
		"tuberia":
			var a := Averia.new()
			a.reto = true
			a.tipo = "tuberia"
			a.nivel = Ajustes.NIVEL_AVERIA[grado]
			add_child(a)
			await a.acabada
			Cortos.acabar(get_tree())
		"bateria":
			await Bateria.abrir(self)
			Cortos.acabar(get_tree())
		"torre":
			Torre.desde_menu = true
			Torre.maquina = ""
			get_tree().change_scene_to_file("res://escenas/torre.tscn")
		"moto":
			load("res://scripts/moto.gd").desde_menu = true
			get_tree().change_scene_to_file("res://escenas/moto.tscn")
		"aparcar":
			load("res://scripts/aparcar.gd").reto_de = Ajustes.PATIOS[grado]
			get_tree().change_scene_to_file("res://escenas/aparcar.tscn")
