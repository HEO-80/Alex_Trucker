class_name Ayuda
## Pantalla de objetivo y controles. Sale antes de cada parte y desde la pausa.
## Enseña las teclas o los botones del mando en PC y los gestos en el móvil.

const GIROS := {"derecha": 0.0, "abajo": PI / 2, "izquierda": PI, "arriba": -PI / 2}
const FLECHAS := ["arriba", "abajo", "izquierda", "derecha"]

static var automatica := true  ## Sale sola al empezar cada parte
static var vistas := {}  ## Las que ya han salido solas desde que se abrió el juego


## Si toca enseñarla. Al reintentar no vuelve a salir.
static func toca(clave: String) -> bool:
	if not automatica or vistas.has(clave):
		return false
	vistas[clave] = true
	return true


## `filas`: da una lista de [teclas o iconos, qué hacen]. Se vuelve a pedir al cambiar de mando.
static func mostrar(padre: Node, titulo: String, objetivo: String, filas: Callable, texto_boton: String, cerrar: Callable) -> Control:
	var c := Ui.cuadro(padre, titulo, [], [[texto_boton, cerrar]], -1, false)
	var columna: Control = c.get_meta("columna")
	var meta := Ui.texto(objetivo, 27)
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(meta)
	columna.move_child(meta, 1)
	_poner_filas(c, filas.call())
	Mando.al_cambiar(c, func() -> void: _poner_filas(c, filas.call()))
	return c


static func _poner_filas(c: Control, filas: Array) -> void:
	var columna: Control = c.get_meta("columna")
	for vieja: Control in c.get_meta("filas", []):
		columna.remove_child(vieja)
		vieja.queue_free()
	var lista: Array[Control] = []
	for f in filas:
		var linea := HBoxContainer.new()
		linea.add_theme_constant_override("separation", 8)
		var teclas := HBoxContainer.new()
		teclas.custom_minimum_size.x = 390
		teclas.alignment = BoxContainer.ALIGNMENT_END
		for t: String in f[0]:
			teclas.add_child(_tecla(t))
		linea.add_child(teclas)
		var que := Ui.texto("  " + f[1], 27, Ui.AMARILLO)
		que.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linea.add_child(que)
		lista.append(linea)
	for i in lista.size():
		columna.add_child(lista[i])
		columna.move_child(lista[i], 2 + i)
	c.set_meta("filas", lista)
	_encoger(c)


## Con mucho texto y muchas filas no cabría en la pantalla: se ve entero, más pequeño.
static func _encoger(c: Control) -> void:
	await c.get_tree().process_frame
	await c.get_tree().process_frame
	if not is_instance_valid(c):
		return
	c.scale = Vector2.ONE
	c.position.y = 0
	var alto: float = c.get_meta("columna").get_parent().size.y
	if alto > c.size.y - 12.0:  # al no caber, empieza en el borde de arriba
		c.pivot_offset = Vector2(c.size.x / 2, 0)
		c.scale = Vector2.ONE * (c.size.y - 12.0) / alto
		c.position.y = 6


## Si el camión va hacia donde se pulsa en la pantalla. Si no, con volante. Se cambia en Opciones.
static func apunta() -> bool:
	return Guardado.leer("conducir") == "apuntar"


static func controles_trayecto() -> Array:
	if apunta():
		if Ui.tactil:
			return [[["PALANCA"], "Hacia qué lado de la pantalla vas"], [["ACELERAR"], "Mantenlo para avanzar"], [["FRENAR"], "Frenar. Parado, marcha atrás"]]
		var filas := [[[Mando.tecla("volante")] if Mando.activo else FLECHAS, "Ir hacia ese lado de la pantalla"], [[Mando.tecla("freno")], "Frenar. Parado, marcha atrás"]]
		if not Mando.activo:
			filas.insert(1, [["WASD"], "Lo mismo"])
			filas.append([["RATÓN"], "Izquierdo: ir hacia el cursor. Derecho: frenar"])
		return filas
	if Ui.tactil:
		return [[["izquierda", "derecha"], "Girar"], [["ACELERAR"], "Acelerar"], [["FRENAR"], "Frenar. Parado, marcha atrás"]]
	if Mando.activo:
		return [[[Mando.tecla("volante")], "Girar"], [[Mando.tecla("acelerar")], "Acelerar"], [[Mando.tecla("atras")], "Frenar. Parado, marcha atrás"], [[Mando.tecla("horquilla")], "Frenar"]]
	return [[["izquierda", "derecha"], "Girar"], [["arriba"], "Acelerar"], [["abajo"], "Frenar. Parado, marcha atrás"], [["WASD"], "Lo mismo"], [[Mando.tecla("horquilla")], "Frenar"]]


static func controles_almacen() -> Array:
	if Partida.tiene("toro"):
		var filas := _controles_almacen()
		filas.insert(1, [["TORO"], "Va hacia donde pulsas, también de lado" if Partida.toro_agil() else "Gira y avanza, no va de lado. Hacia atrás, marcha atrás"])
		return filas
	return _controles_almacen()


static func _controles_almacen() -> Array:
	if Ui.tactil:
		return [[["PALANCA"], "Moverse. A medias, despacio"], [["SUBIR / BAJAR"], "Coger y soltar el palet"], [["GIRAR"], "Endereza un palet cruzado"],
			[["INCLINAR"], "Mantén y desliza: endereza la carga"], [["BAJARSE"], "Dejar la máquina, con la máquina parada, y andar"]]
	return [[FLECHAS + [Mando.tecla("moverse")], "Moverse"], [[Mando.tecla("montar")], "Subirse y bajarse, con la máquina parada"],
		[[Mando.tecla("usar")], "A pie: batería, precintar y arreglar"], [[Mando.tecla("horquilla"), Mando.tecla("bajar")], "Subir y bajar las palas"],
		[[Mando.tecla("inclinar_izquierda"), Mando.tecla("inclinar_derecha")], "Enderezar la carga"],
		[[Mando.tecla("despacio")], "A medias: ir despacio" if Mando.activo else "Mantenida: ir despacio"],
		[[Mando.tecla("girar")], "Girar un palet cruzado"], [[Mando.tecla("pausa")], "Pausa"]]


static func _tecla(nombre: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.estilo_imagen("placa_nombre", Vector4(24, 24, 24, 24), Vector4(16, 2, 16, 4)))
	p.custom_minimum_size = Vector2(56, 53)
	if nombre in GIROS:
		p.add_child(flecha(nombre, 28))
	else:
		var t := Ui.texto(nombre, 26)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(t)
	return p


## Flecha hacia un lado. Va dentro de otro control porque los contenedores quitan el giro.
static func flecha(lado: String, tam: float) -> Control:
	var marco := Control.new()
	marco.custom_minimum_size = Vector2(tam, tam)
	marco.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	marco.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var i := Ui.imagen("flecha_ruta", Vector2(tam, tam))
	i.pivot_offset = Vector2(tam, tam) / 2
	i.rotation = GIROS[lado]
	marco.add_child(i)
	return marco
