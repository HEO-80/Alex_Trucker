class_name Lecciones
extends RefCounted
## Lo que explica el jefe la primera vez que toca hacer algo con las manos o con las máquinas: qué
## es y con qué botón. Sale una vez, con el juego parado, justo cuando hace falta. Se guarda en
## "explicado", como lo demás. El nivel es pantalla_1.gd.

## Entre llaves, el botón: cambia con el teclado, el mando y el dedo
const TEXTOS := {
	"l_subir": ["Ponte al lado de la máquina. Cuando se le ponga el borde amarillo, {montar} y es tuya. Para bajarte, lo mismo."],
	"l_coger": ["Mete las púas debajo y {horquilla}: se levanta. Para dejarlo, {horquilla} otra vez."],
	"l_descargar": ["Descargar es al revés: entra en el camión, {horquilla} para coger un palet, sal marcha atrás y déjalo en un sitio marcado."],
	"l_toro_pie": ["La batería se cambia a pie y con otra máquina. Deja el toro en su recuadro, mirando hacia arriba, y {bajar}."],
	"l_llave": ["Lo que tenga el borde amarillo se puede tocar. Primero, la llave: por la izquierda del toro, {usar} y se apaga."],
	"l_puerta": ["Ahora, por la derecha del toro: {usar} para abrir la puerta y otra vez para desenchufar la batería.", "Si la levantas enchufada, chispazo. Tú verás."],
	"l_sacar": ["Coge la traspaleta: a su lado, {montar}. Entra por la derecha del toro hasta tener las púas debajo de la batería y {horquilla} para levantarla."],
	"l_dejar": ["Esa está gastada. Llévala al sitio libre, debajo del cargador, y {horquilla} para bajarla."],
	"l_cargar": ["Bájate: {bajar}. Ponte al lado de la gastada y {usar} para enchufarla al cargador. Así estará llena la próxima vez."],
	"l_buena": ["La de la luz verde está llena. Desenchúfala: {usar}. Después vuelve a la máquina y levántala con las púas."],
	"l_meter": ["Métela en el toro por la derecha, despacio. Cuando salga el aviso, {horquilla} para bajarla.", "Si te quedas corto o te pasas no encaja: levántala y prueba otra vez."],
	"l_cerrar": ["Ya está encajada. Bájate y, por la derecha del toro, {usar} para enchufarla y otra vez para cerrar la puerta."],
	"l_arrancar": ["Solo queda la llave. Por la izquierda del toro, {usar} y arranca."],
}
const DE_BATERIA: Array[String] = ["l_llave", "l_puerta", "l_sacar", "l_dejar", "l_cargar", "l_buena", "l_meter", "l_cerrar", "l_arrancar"]
## Para el botón "!": el cambio entero, en corto
const PASOS := "1. Apaga el toro. 2. Abre la puerta y desenchufa la batería. 3. Sácala con otra máquina y déjala bajo el cargador libre. 4. Enchúfala y desenchufa la de la luz verde. 5. Mete la cargada hasta que encaje. 6. Enchúfala, cierra y enciende."


static func frases(cual: String, nivel: Node) -> Array:
	return TEXTOS[cual].map(func(t: String) -> String: return t.format({
		"montar": _boton("montar", "SUBIR" if nivel.a_pie() and nivel._para_montar() in nivel.TOROS else "COGER"),
		"bajar": _boton("montar", "BAJAR"), "usar": _boton("usar", ""), "horquilla": _boton("horquilla", "SUBIR / BAJAR")}))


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
	if not c.encajada:
		return ""
	if c.carga > Ajustes.BATERIA_AVISO:
		return "l_cerrar" if c.puerta else "l_arrancar"
	return "l_puerta" if c.enchufada else "l_sacar"
