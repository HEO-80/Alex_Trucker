extends PantallaMenu
## Antes de cada pedido se elige con qué cajas se trabaja, entre las compradas.

var fichas: Array[Ficha] = []


func _ready() -> void:
	montar("PEDIDO %d: ELIGE LAS CAJAS" % Guardado.leer("pedido"))
	Sonido.tocar("almacen")
	for id: String in Pedido.cajas_compradas():
		var caja: TipoCaja = Pedido.CAJAS[id]
		var f := Ficha.new()
		f.poner(caja.foto, caja.nombre, "", caja.resumen, "NO SE ACABA" if id == "carton" else ("QUEDA 1 USO" if Producto.uno(id).usos() == 1 else "QUEDAN %d USOS" % Producto.uno(id).usos()), Ui.AMARILLO)
		f.pressed.connect(_elegir.bind(id))
		interfaz.add_child(f)
		fichas.append(f)
		if id == Guardado.leer("caja"):
			f.grab_focus.call_deferred()
	Ficha.repartir(fichas, 210)


func _elegir(id: String) -> void:
	Guardado.escribir("caja", id)
	get_tree().change_scene_to_file("res://escenas/pantalla_1.tscn")
