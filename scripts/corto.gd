extends Control
## Presenta el minijuego corto que toca entre dos pedidos (cortos.gd) y lo pone en marcha.
## Habla el jefe, con las frases de datos/encargos.json,
## que siempre dice por qué toca ahora. Un cuadro deja empezar y, si ya se ha jugado antes, saltarlo.
## Desde la segunda ronda, se elige.

## Título, explicación y dibujo
const TITULOS := {
	"descargar": ["DESCARGAR UN CAMIÓN", "Deja los palets en el almacén pequeño.", "trasera_verde"],
	"guardar": ["GUARDAR LOS PALETS", "Llévalos del almacén pequeño a las estanterías.", "estanteria"],
	"preparar": ["PREPARAR EL PEDIDO", "Saca los palets de las estanterías y ponlos en el muelle.", "icono_palet"],
	"traer": ["PALETS DE VUELTA", "Trae al taller los palets del cliente, aparca y descárgalos.", "patio_blanco"],
	"neveras": ["NEVERAS", "Descarga las neveras del camión y lánzalas al almacén.", "nevera"],
	"tuberia": ["SE HA ROTO LA TUBERÍA", "El almacén se está inundando.", "tubo_cruce"],
	"torre": ["LA TORRE", "El camión se retrasa.", "tienda_carton"],
	"bateria": ["CAMBIO DE BATERÍA", "Antes de seguir, cambia la batería del toro.", "bateria_verde"],
	"aparcar": ["MARCHA ATRÁS", "Antes de cargar, mete el camión en el muelle.", "patio_blanco"],
	"camion": ["DESCARGAR UN CAMIÓN", "Ha llegado un camión. Vacíalo antes de cargar el tuyo.", "trasera_verde"],
	"moto": ["PAQUETE URGENTE", "Hay que llevarlo en moto.", "moto_sola"],
	"estanterias": ["EL ALMACÉN", "Prepara un pedido en las estanterías.", "estanteria"],
}

@onready var _jefe: TextureRect = $Figuras/Jefe
@onready var _alex: TextureRect = $Figuras/Alex

var _interfaz := Control.new()


func _ready() -> void:
	Sonido.tocar("almacen")
	Cortos.activo = false
	Cortos.ganado = false
	_jefe.texture = load("res://assets/sprites/jefe_accion.png")
	_alex.texture = load("res://assets/sprites/alex_frente.png")
	_alex.modulate = Color(0.6, 0.6, 0.68)
	_interfaz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_interfaz)
	Ui.ajustar_a_zona_segura(_interfaz)
	if Cortos.cual() == Cortos.ELEGIR:
		await _hablar(_frase(Cortos.ELEGIR))
		$Figuras.visible = false
		_elegir()
		return
	if Guardado.leer("corto").get("paso", "") != "":  # a medias
		$Figuras.visible = false
		_jugar.call_deferred(Cortos.cual())
		return
	await _hablar(_frase(Cortos.cual()))
	_presentar(Cortos.cual())


func _hablar(frase: Dictionary) -> void:
	$Figuras.visible = not frase.is_empty()
	if frase:
		var d := Dialogo.new([frase])
		_interfaz.add_child(d)
		await d.terminado
		d.queue_free()


## El cuadro con EMPEZAR y, si no es la primera vez, SALTAR.
func _presentar(cual: String) -> void:
	var botones := [["EMPEZAR", func() -> void:
		_interfaz.visible = false
		_jugar(cual)]]
	if not Cortos.primera_vez():
		botones.append(["SALTAR", Cortos.saltar.bind(get_tree())])
	var c := Ui.cuadro(_interfaz, TITULOS[cual][0], [], botones, -1, false)
	Ui.poner_mensaje(c, TITULOS[cual][1])
	var dibujo := Ui.imagen(TITULOS[cual][2], Vector2(120, 96))
	dibujo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var columna: Control = c.get_meta("columna")
	columna.add_child(dibujo)
	columna.move_child(dibujo, 1)


## Los que faltan de esta ronda, con su dibujo y su nombre.
func _elegir() -> void:
	var c := Ui.cuadro(_interfaz, "ELIGE UN TRABAJO", [], [["SALTAR", Cortos.saltar.bind(get_tree())]], -1, false)
	Ui.poner_mensaje(c, "Los que faltan de esta ronda. Cuando salgan todos, vuelven a estar.")
	var rejilla := GridContainer.new()
	rejilla.columns = 3
	rejilla.add_theme_constant_override("h_separation", 14)
	rejilla.add_theme_constant_override("v_separation", 14)
	var columna: Control = c.get_meta("columna")
	columna.add_child(rejilla)
	columna.move_child(rejilla, 2)
	for cual: String in Cortos.para_elegir(int(Guardado.leer("pedido"))):
		var b := Ui.boton(TITULOS[cual][0], 330)
		b.custom_minimum_size.y = 150
		b.add_theme_font_size_override("font_size", 22)
		b.icon = load("res://assets/sprites/%s.png" % TITULOS[cual][2])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width", 84)
		b.pressed.connect(func() -> void:
			Cortos.elegir(cual)
			_interfaz.visible = false
			_jugar(cual))
		rejilla.add_child(b)
	_enlazar(rejilla.get_children(), c.get_meta("pie").get_child(0), rejilla.columns)
	rejilla.get_child(0).grab_focus.call_deferred()


## Con mando y teclado: izquierda y derecha pasan por todos los trabajos, y a SALTAR solo se va por
## arriba o por abajo. Desde SALTAR, cualquier dirección vuelve a los trabajos.
func _enlazar(trabajos: Array, saltar: Control, columnas: int) -> void:
	var n := trabajos.size()
	for i in n:
		var b: Control = trabajos[i]
		b.focus_neighbor_left = trabajos[i - 1].get_path()
		b.focus_neighbor_right = trabajos[(i + 1) % n].get_path()
		b.focus_neighbor_top = (trabajos[i - columnas] if i >= columnas else saltar).get_path()
		b.focus_neighbor_bottom = (trabajos[i + columnas] if i + columnas < n else saltar).get_path()
		b.focus_previous = (trabajos[i - 1] if i else saltar).get_path()
		b.focus_next = (trabajos[i + 1] if i + 1 < n else saltar).get_path()
	saltar.focus_neighbor_left = trabajos[-1].get_path()
	saltar.focus_neighbor_top = trabajos[-1].get_path()
	saltar.focus_previous = trabajos[-1].get_path()
	saltar.focus_neighbor_right = trabajos[0].get_path()
	saltar.focus_neighbor_bottom = trabajos[0].get_path()
	saltar.focus_next = trabajos[0].get_path()


## Por qué toca ahora: la primera vez, la primera frase; después, la otra. Sin jefe lo dice el cuadro.
func _frase(cual: String) -> Dictionary:
	if Partida.propio():
		return {}
	var todas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://datos/encargos.json"))
	var frases: Array = todas.get("corto_" + cual, todas.get(cual, []))
	if frases.is_empty():
		return {}
	var clave := cual if cual in Existencias.TRABAJOS else "corto_" + cual
	var ya: bool = clave in Guardado.leer("explicado")
	if not ya:
		Guardado.escribir("explicado", Guardado.leer("explicado") + [clave])
	return frases[-1 if ya else 0].merged({"nombre": "JEFE"})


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
		"descargar", "guardar", "preparar", "bateria":
			get_tree().change_scene_to_file("res://escenas/trabajo.tscn")
		"neveras":
			get_tree().change_scene_to_file("res://escenas/%s.tscn" % ("curling" if Cortos.lanzando() else "trabajo"))
		"traer":
			match Guardado.leer("corto").get("paso", ""):
				"":
					Partida.empezar_vuelta()
					Partida.continuar(get_tree())
				"aparcar":
					load("res://scripts/aparcar.gd").reto_de = Ajustes.PATIOS[grado]
					get_tree().change_scene_to_file("res://escenas/aparcar.tscn")
				_:
					get_tree().change_scene_to_file("res://escenas/trabajo.tscn")
		"camion":  # es del pedido: se vacía ya en el muelle
			Cortos.acabar(get_tree())
		"estanterias":
			var e: GDScript = load("res://scripts/estanterias.gd")
			e.nivel = 2 if Partida.tiene("toro") else 1
			e.guardar = false
			e.con_premio = false
			get_tree().change_scene_to_file("res://escenas/estanterias.tscn")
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
