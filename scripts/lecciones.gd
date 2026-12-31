class_name Lecciones
extends RefCounted
## Lo que explica el jefe la primera vez que toca hacer algo con las manos o con las máquinas: qué
## es y con qué botón. Sale una vez, con el juego parado, justo cuando hace falta. Se guarda en
## "explicado", como lo demás. El nivel es pantalla_1.gd.

## Entre llaves, el botón: cambia con el teclado, el mando y el dedo. Cortas: una frase cada una
const TEXTOS := {
	"l_subir": "Para llevar la máquina o bajarte de ella, {montar}.",
	"l_coger": "Con las púas debajo del palet, {horquilla} para levantarlo y {palas} para dejarlo.",
	"l_descargar": "Entra en el camión, {horquilla} para coger un palet y {palas} para dejarlo en un sitio marcado.",
	"l_toro_pie": "Para cambiar la batería, deja el toro en su recuadro mirando hacia arriba y {bajar}.",
	"l_llave": "Primero apágalo: por la izquierda del toro, {usar}.",
	"l_puerta": "Por la derecha del toro, {usar} para abrir la puerta y otra vez para desenchufar.",
	"l_sacar": "Coge la traspaleta, mete las púas bajo la batería por la derecha y {horquilla}.",
	"l_dejar": "Llévala al sitio libre, bajo el cargador, y {palas} para bajarla.",
	"l_cargar": "Bájate y, al lado de la gastada, {usar} para enchufarla.",
	"l_buena": "Desenchufa la de la luz verde: {usar}, y levántala con la máquina.",
	"l_meter": "Métela en el toro por la derecha, despacio, y cuando salga el aviso, {palas}.",
	"l_cerrar": "Bájate y, por la derecha del toro, {usar} para enchufarla y otra vez para cerrar.",
	"l_arrancar": "Por la izquierda del toro, {usar} y arranca.",
}
const DE_BATERIA: Array[String] = ["l_llave", "l_puerta", "l_sacar", "l_dejar", "l_cargar", "l_buena", "l_meter", "l_cerrar", "l_arrancar"]
## Para el botón "!": el cambio entero, en corto
const PASOS := "1: A pie, {usar} para apagar el toro, abrir la puerta y desenchufar. 2: Con otra máquina, {horquilla} para sacar la batería y {palas} para dejarla bajo el cargador libre. 3: A pie, {usar} para enchufarla y desenchufar la de la luz verde. 4: Con la máquina, {palas} para dejar la cargada en el toro cuando salga la luz verde. 5: A pie, {usar} para enchufarla, cerrar y encender."


static func frases(cual: String, nivel: Node) -> Array:
	return [_con_botones(TEXTOS[cual], "SUBIR" if nivel.a_pie() and nivel._para_montar() in nivel.TOROS else "COGER")]


static func pasos() -> String:
	return _con_botones(PASOS, "")


static func _con_botones(t: String, montar: String) -> String:
	return t.format({"montar": _boton("montar", montar), "bajar": _boton("montar", "BAJARSE"),
		"usar": _boton("usar", ""), "horquilla": _boton("horquilla", "SUBIR / BAJAR"), "palas": _boton("bajar", "SUBIR / BAJAR")})


static func _boton(accion: String, dedo: String) -> String:
	if Ui.tactil:
		return "toca " + dedo if dedo != "" else "toca el botón que sale"
	return "pulsa " + Mando.tecla(accion)


## La que toca ahora y aún no ha salido, o "".
static func toca(nivel: Node) -> String:
	var cual := _cual(nivel)
	return cual if cual != "" and cual not in Guardado.leer("explicado") else ""


static func _cual(n: Node) -> String:
	if n.bateria and n.sala == Nave.MAQUINAS:
		var b := _de_bateria(n, n.bateria)
		if b != "":
			return b
	if n.a_pie():
		return "l_subir" if n._para_montar() != "" else ""
	var t: Traspaleta = n.traspaleta
	if t.palet == null:
		if n.descarga and n.sala == Nave.MUELLE:
			return "l_descargar"
		var p: Palet = n.palet_en(t.punto_horquilla())
		if p and t.recta():
			return "l_coger"
	return ""


static func _de_bateria(n: Node, b: Bateria) -> String:
	if not b.toca():
		return "l_toro_pie" if n.con_toro and Bateria.avisa() and n.traspaleta.palet == null else ""
	if b.aviso != "":
		return ""
	var c := b.cambio
	var suya := b.la_de_dentro()
	var l := b.lleva()
	if l:
		return ("l_meter" if suya == null else "") if b._cargada(l) else "l_dejar"
	if c.llave:
		return "l_llave"
	if suya == null:
		var gastada := false
		for i in 2:
			var p := b.en_sitio(i)
			gastada = gastada or (p != null and not b._cargada(p) and not p.get_meta("enchufada"))
		return "l_cargar" if gastada else "l_buena"
	if c.carga > Ajustes.BATERIA_AVISO:
		return "l_cerrar" if c.puerta else "l_arrancar"
	return "l_puerta" if c.enchufada else "l_sacar"
