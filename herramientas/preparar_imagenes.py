"""Prepara las imágenes de arte_original/ y deja el resultado en assets/.

Uso, desde la raíz del proyecto:  python herramientas/preparar_imagenes.py
Necesita: pip install pillow numpy scipy

Los originales no se modifican. Los sprites se guardan al DOBLE del tamaño que
tienen en el juego (que los muestra al 50 %) para que se vean nítidos en móviles
con más resolución que 1280x720.
Las imágenes opcionales que falten se avisan y se saltan: al añadirlas a
arte_original/ basta con volver a ejecutar el script.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

RAIZ = Path(__file__).resolve().parent.parent
ORIGEN = RAIZ / "arte_original"
SPRITES = RAIZ / "assets" / "sprites"
FONDOS = RAIZ / "assets" / "fondos"
DOBLE = 2

# Alto de Alex en el juego y lienzo común de sus fotogramas (en px de juego)
ALEX_ALTO = 108
ALEX_LIENZO = (130, 120)
ALEX_MARGEN = 6  # hueco sobre la gorra


def verdor(a):
    return a[..., 1] - np.maximum(a[..., 0], a[..., 2])


def quitar_verde(im):
    """Fondo verde a transparente, sin borde verde. El tono se mide en las esquinas."""
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    esquinas = np.concatenate([a[:12, :12].reshape(-1, 3), a[:12, -12:].reshape(-1, 3)])
    fondo = float(np.median(verdor(esquinas)))
    if fondo < 30:
        raise SystemExit("La imagen no tiene fondo verde")
    if fondo > 150:
        # Verde puro: se mira la pureza, no el brillo. Así se van también las
        # sombras y no se agujerea la furgoneta, que es de un verde apagado
        alfa = 1 - np.clip((verdor(a) / np.maximum(a[..., 1], 40) - 0.45) / 0.3, 0, 1)
    else:
        alfa = 1 - np.clip((verdor(a) - 0.2 * fondo) / (0.45 * fondo), 0, 1)
    # La franja reflectante del pantalón es amarillo verdosa: no es fondo
    alfa[a[..., 0] > 0.88 * a[..., 1]] = 1
    borde = nd.binary_dilation(alfa < 1, iterations=4)
    a[..., 1] = np.where(borde, np.minimum(a[..., 1], np.maximum(a[..., 0], a[..., 2])), a[..., 1])
    return np.dstack([a, alfa * 255])


def quitar_magenta(im):
    """Fondo magenta puro a transparente, sin borde rosa."""
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    menor = np.minimum(a[..., 0], a[..., 2])
    alfa = 1 - np.clip(((menor - a[..., 1]) / np.maximum(menor, 40) - 0.45) / 0.3, 0, 1)
    borde = nd.binary_dilation(alfa < 1, iterations=5)
    sobra = np.where(borde, np.maximum(menor - a[..., 1], 0), 0)
    a[..., 0] -= sobra
    a[..., 2] -= sobra
    return np.dstack([a, alfa * 255])


def quitar_liso(im, parecido=45, hueco=700, con_sombra=False):
    """Fondo de un color cualquiera a transparente: el de la esquina. Solo lo que está unido
    al borde y los huecos cerrados grandes de ese mismo color, para no agujerear dibujos."""
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    fondo = np.median(a[:40, :40].reshape(-1, 3), axis=0)
    lejos = np.abs(a - fondo).max(-1)
    zonas, n = nd.label(lejos < parecido)
    areas = nd.sum_labels(np.ones_like(zonas), zonas, np.arange(1, n + 1))
    dentro = np.isin(zonas, np.flatnonzero(areas > hueco) + 1)
    # La sombra del suelo es el mismo color, más oscuro: también se va
    luz = a.sum(-1) / fondo.sum() if con_sombra else np.ones(a.shape[:2])
    tono = np.abs(a - fondo * luz[..., None]).max(-1)
    sombra = (luz > 0.35) & (luz < 1) & (tono < 26)
    zonas, n = nd.label(dentro | sombra)
    quita = np.isin(zonas, np.unique(zonas[dentro])) & (zonas > 0)
    alfa = np.where(nd.binary_dilation(quita, iterations=2), 0.0, 255.0)
    return np.dstack([a, nd.gaussian_filter(alfa, 0.8) * (alfa > 0)])


def quitar_cuadricula(im):
    """Fondo claro cuadriculado de las fichas a transparente."""
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    claro = (a.min(-1) > 178) & (a.max(-1) - a.min(-1) < 45)
    zonas, n = nd.label(claro)
    bordes = set(np.unique(np.concatenate([zonas[0], zonas[-1], zonas[:, 0], zonas[:, -1]])))
    fondo = np.isin(zonas, list(bordes - {0}))
    # Huecos cerrados (entre brazo y cuerpo): tienen el tono azulado del papel
    for i, caja in enumerate(nd.find_objects(zonas), 1):
        if i in bordes:
            continue
        m = zonas[caja] == i
        if m.sum() > 120:
            r, _, b = np.median(a[caja][m], axis=0)
            if b - r >= 6 and b > 235:
                fondo[caja] |= m
    fondo = nd.binary_dilation(fondo, iterations=1)
    return np.dstack([a, np.where(fondo, 0, 255)])


def limpiar(a, minimo=60, solo_mayor=False):
    """Borra motas sueltas (o todo menos la pieza mayor) y recorta."""
    zonas, n = nd.label(a[..., 3] > 40)
    tam = nd.sum_labels(np.ones_like(zonas), zonas, np.arange(1, n + 1))
    buenas = [int(tam.argmax()) + 1] if solo_mayor else list(np.flatnonzero(tam >= minimo) + 1)
    m = np.isin(zonas, buenas)
    a = a.copy()
    a[..., 3] *= nd.binary_dilation(m, iterations=1)
    ys, xs = np.where(m)
    return a[ys.min(): ys.max() + 1, xs.min(): xs.max() + 1]


def reducir(a, escala):
    """Reduce con alfa premultiplicado, para que no aparezcan halos."""
    alto, ancho = a.shape[:2]
    tam = (max(1, round(ancho * escala)), max(1, round(alto * escala)))
    alfa = a[..., 3:4] / 255
    capas = [a[..., i] * alfa[..., 0] for i in range(3)] + [a[..., 3]]
    capas = [np.asarray(Image.fromarray(c.astype(np.float32)).resize(tam, Image.LANCZOS)) for c in capas]
    f = np.clip(capas[3], 0, 255)
    rgb = np.stack(capas[:3], -1) / np.maximum(f, 1)[..., None] * 255
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), f]).round().astype(np.uint8))


def guardar(im, nombre, carpeta=SPRITES):
    im.save(carpeta / f"{nombre}.png")
    print(f"  {nombre}.png  {im.width}x{im.height}")


def abrir(nombre):
    return Image.open(ORIGEN / nombre)


def pieza(hoja, caja, ancho, nombre):
    """Recorta un objeto de una hoja ya sin fondo y lo deja a `ancho` px de juego."""
    x0, y0, x1, y1 = caja
    a = limpiar(hoja[y0:y1, x0:x1])
    im = reducir(a, ancho * DOBLE / a.shape[1])
    guardar(im, nombre)
    return im


def rejilla(archivo, columnas, escala, nombres, quitar=quitar_verde):
    """Separa una hoja en rejilla: cada mancha va a la celda de su centro.

    `escala` es px de juego por px del original: una para toda la hoja o una lista,
    si los objetos no guardan proporción entre ellos.
    """
    h = quitar(abrir(archivo))
    filas = len(nombres) // columnas
    zonas, n = nd.label(nd.binary_dilation(h[..., 3] > 60, iterations=3))
    centros = nd.center_of_mass(np.ones_like(zonas), zonas, np.arange(1, n + 1))
    areas = nd.sum_labels(np.ones_like(zonas), zonas, np.arange(1, n + 1))
    grandes = [i for i in range(n) if areas[i] > areas.max() * 0.1]
    # Los trozos sueltos (un papel, una caja) van con el objeto grande más cercano
    cerca = [i if i in grandes else min(grandes, key=lambda g: np.hypot(*np.subtract(centros[i], centros[g])))
             for i in range(n)]
    centros = [centros[i] for i in cerca]
    celda = [0] + [int(y * filas / h.shape[0]) * columnas + int(x * columnas / h.shape[1]) + 1 for y, x in centros]
    celdas = np.array(celda)[zonas]
    for i, nombre in enumerate(nombres, 1):
        if nombre:
            a = h.copy()
            a[..., 3] *= celdas == i
            e = escala[i - 1] if isinstance(escala, list) else escala
            guardar(reducir(limpiar(a), e * DOBLE), nombre)


def vehiculos():
    print("Toro con Alex (09)")
    rejilla("09_alex_toro.png", 3, 0.18, ["toro_lado", "toro_arriba", "toro_abajo"])
    print("Camión de reparto (14)")
    rejilla("14_camion_vistas.png", 3, 0.226, [
        "reparto_lado", "reparto_diagonal_arriba", "reparto_diagonal_abajo",
        "reparto_arriba", "reparto_abajo", "reparto_accidente"])
    print("Camión nuevo (27)")
    rejilla("27_camion_nuevo.png.jpeg", 3, 0.226, [
        "nuevo_lado", "nuevo_diagonal_arriba", "nuevo_diagonal_abajo",
        "nuevo_arriba", "nuevo_abajo", None], quitar_magenta)
    rejilla("27_camion_nuevo.png.jpeg", 3, 0.62, [None] * 5 + ["camion_nuevo"], quitar_magenta)
    rejilla("27_camion_nuevo.png.jpeg", 3, 0.5, ["camion_nuevo_lado"] + [None] * 5, quitar_magenta)
    # Del mismo tamaño que el viejo, para que valga la misma cuadrícula
    guardar(Image.open(SPRITES / "camion_nuevo.png").resize(Image.open(SPRITES / "camion.png").size, Image.LANCZOS), "camion_nuevo")
    print("Los que se cruzan (15)")
    rejilla("15_se_cruzan.png", 4, 0.16, [
        "cruza_anciana", "cruza_nino", "cruza_perro", "cruza_gallina",
        "cruza_oveja", "cruza_vaca", "cruza_jabali", "cruza_anciana_enfadada"])
    print("Gato y alce (34)")
    rejilla("34_gato_alce.png.jpg", 4, [0.115, 0.115, 0.17, 0.17], [
        "cruza_gato", "cruza_gato_salta", "cruza_alce", "cruza_alce_salta"], lambda im: quitar_liso(im, 45, 400, True))
    print("Tráfico (16 y 18)")
    rejilla("16_trafico.png", 4, 0.26, [
        "trafico_azul_lado", "trafico_furgoneta_lado", "trafico_policia_lado", "trafico_rival_lado",
        "trafico_rojo_lado", "trafico_tractor_lado", "piquete_barricada", "piquete_grupo"])
    coches = ["azul", "rojo", "furgoneta", "policia", "rival", "tractor"]
    rejilla("18_trafico_frente_espaldas.png", 6, 0.21,
            [f"trafico_{c}_abajo" for c in coches] + [f"trafico_{c}_arriba" for c in coches])


def toro_diagonal():
    """El toro hacia abajo y hacia arriba en diagonal, con la horquilla en otra imagen del
    mismo tamaño para que suba y baje. Detrás de ella se alarga el mástil hacia abajo."""
    print("Toro en diagonal (55)")
    h = quitar_magenta(abrir("55_toro_diagonal.jpeg"))
    trozos = {
        "abajo": ((0, 1344), [(757, 890), (985, 745), (1030, 762), (1030, 1062), (1300, 1205), (1300, 1252), (1250, 1252),
                              (945, 1106), (861, 1148), (861, 1160), (1150, 1300), (1150, 1346), (1090, 1346), (757, 1202)]),
        "arriba": ((1344, 2688), [(2249, 612), (2320, 640), (2320, 690), (2440, 665), (2440, 705), (2320, 785), (2320, 860),
                                  (2650, 735), (2650, 805), (2310, 965), (2282, 965), (2282, 905), (2249, 878)]),
    }
    for nombre, ((x0, x1), puntos) in trozos.items():
        dibujo = Image.new("L", (h.shape[1], h.shape[0]))
        ImageDraw.Draw(dibujo).polygon(puntos, fill=1)
        dentro = np.asarray(dibujo).astype(bool)
        cuerpo, horquilla = h.copy(), h.copy()
        horquilla[..., 3] *= dentro
        cuerpo[..., 3] *= ~dentro
        if nombre == "abajo":
            for x in range(757, 954):
                ys = np.flatnonzero(dentro[:, x])
                fin = int(1192 - (x - 757) * 0.54)
                cuerpo[ys[0]:fin, x] = h[ys[0] - 8, x]
        ys, xs = np.where(h[:, x0:x1, 3] > 40)
        caja = np.s_[ys.min():ys.max() + 1, x0 + xs.min():x0 + xs.max() + 1]
        print("  esquina", x0 + xs.min(), ys.min())
        guardar(reducir(cuerpo[caja], 0.17 * DOBLE), f"toro_diagonal_{nombre}")
        guardar(reducir(horquilla[caja], 0.17 * DOBLE), f"toro_diagonal_{nombre}_horquilla")


def electrica():
    """La traspaleta eléctrica, con la horquilla aparte para que suba y baje. En la de lado se
    quita la plancha que salió sobre la pata: taparía la horquilla."""
    print("Traspaleta eléctrica (64 y 65)")
    h = quitar_magenta(abrir("64_electrica_vistas.png.jpeg"))
    h[648:779, 512:720, 3] = 0
    e = 0.158
    alto, ancho = h.shape[0] // 2, h.shape[1] // 3
    for i, vista in enumerate(["lado", "arriba", "abajo"]):
        x = slice(i * ancho, (i + 1) * ancho)
        guardar(reducir(limpiar(h[:alto + 160, x], solo_mayor=True), e * DOBLE), f"electrica_{vista}")
        guardar(reducir(limpiar(h[alto + 160:, x], solo_mayor=True), e * DOBLE), f"electrica_{vista}_horquilla")
    # Entera, para la tienda y para cuando está aparcada
    cuerpo, horquilla = (Image.open(SPRITES / f"electrica_lado{x}.png") for x in ("", "_horquilla"))
    lienzo = Image.new("RGBA", ((33 + 11) * DOBLE + horquilla.width, cuerpo.height))
    lienzo.alpha_composite(cuerpo)
    lienzo.alpha_composite(horquilla, ((33 + 11) * DOBLE, (104 - 28) * DOBLE))
    guardar(lienzo, "electrica_aparcada")
    h = quitar_magenta(abrir("65_electrica_diagonal.png.jpeg"))
    alto, ancho = 950, h.shape[1] // 2
    for i, vista in enumerate(["abajo", "arriba"]):
        x = slice(i * ancho, (i + 1) * ancho)
        guardar(reducir(limpiar(h[:alto, x], solo_mayor=True), 0.145 * DOBLE), f"electrica_diagonal_{vista}")
        guardar(reducir(limpiar(h[alto:, x], solo_mayor=True), 0.145 * DOBLE), f"electrica_diagonal_{vista}_horquilla")


def a_pie_diagonal():
    print("Traspaleta y Alex en diagonal (66 y 67)")
    h = quitar_magenta(abrir("66_traspaleta_diagonal.png.jpeg"))
    ancho = h.shape[1] // 2
    guardar(reducir(limpiar(h[:, :ancho], solo_mayor=True), 0.098 * DOBLE), "traspaleta_diagonal_abajo")
    guardar(reducir(limpiar(h[:, ancho:], solo_mayor=True), 0.098 * DOBLE), "traspaleta_diagonal_arriba")
    h = quitar_magenta(abrir("67_alex_diagonal.png.jpeg"))
    cuarto = h.shape[1] // 4
    figs = [limpiar(h[:, i * cuarto:(i + 1) * cuarto], solo_mayor=True) for i in range(4)]
    for i, nombre in enumerate(["abajo_1", "abajo_2", "arriba_1", "arriba_2"]):
        base = figs[1 if i < 2 else 3]
        gorra, centro = medidas_alex(figs[i])
        fotograma(figs[i], ALEX_ALTO * DOBLE / base.shape[0] * medidas_alex(base)[0] / gorra, centro, f"alex_diagonal_{nombre}")


def palanca():
    print("Palanca del móvil (54)")
    h = quitar_magenta(abrir("54_palanca.jpeg"))
    pieza(h, (0, 0, 1500, h.shape[0]), 232, "palanca_base")
    pieza(h, (1500, 0, h.shape[1], h.shape[0]), 96, "palanca_boton")


def flejes():
    print("Flejes, rampa y placas (24)")
    archivo = "24_flejes_rampa_placas.png"
    rejilla(archivo, 4, [0.31, 0.34, 0.5, 0.27, 0.234, 0.234, 0.234, 0.2, 0.18, 0.2, 0.25, 0.5], [
        "puesto_flejes", "enflejadora", "rampa", "estante_placas",
        "placa_madera", "placa_madera_rota", "placa_metal", "flejadora_mano",
        "cajas_desordenadas", "cajas_enflejadas", "torre_enflejada", "cartel"], quitar_magenta)
    # De la rampa solo la parte de abajo: arriba se estrecha más que el camión
    im = Image.open(SPRITES / "rampa.png")
    guardar(im.crop((0, round(im.height * 0.31), im.width, im.height)), "rampa")


def poner(lienzo, im, x, y, giro=0, ancho=None):
    """Pega `im` con el centro de su base en (x, y)."""
    if ancho:
        im = im.resize((round(ancho), round(im.height * ancho / im.width)), Image.LANCZOS)
    if giro:
        im = im.rotate(giro, Image.BICUBIC, expand=True)
    capa = Image.new("RGBA", lienzo.size)
    capa.paste(im, (round(x - im.width / 2), round(y - im.height)))
    lienzo.alpha_composite(capa)


def recortar(im):
    return im.crop(im.getchannel("A").point(lambda v: 255 * (v > 20)).getbbox())


def cajas():
    """Cajas de la tienda (25). Con cada una se monta un montón suelto, un cubo y una torre
    con flejes. El fleje se recorta de la torre enflejada de la hoja 24."""
    print("Cajas y herramientas (25)")
    c = 0.0885
    rejilla("25_cajas_herramientas.png", 4, [c, c, c, c, c, 0.12, 0.215, 0.08], [
        "caja_reforzada", "caja_reforzada_rota", "caja_plastico", "caja_plastico_rota",
        "caja_metalica", "caja_herramientas", "parche_cemento", "rollo_fleje"], quitar_magenta)
    fleje = Image.open(SPRITES / "torre_enflejada.png").crop((31, 62, 38, 205))
    for nombre, frente in (("reforzada", 0.6), ("plastico", 0.58), ("metalica", 0.68)):
        caja = Image.open(SPRITES / f"caja_{nombre}.png")
        w = 62
        h = caja.height * w / caja.width
        m = Image.new("RGBA", (240, 240))
        for x, piso, giro in ((-46, 0, 4), (48, 0, -5), (0, 0, 0), (-24, 1, -4), (27, 1, 5), (2, 2, -3)):
            poner(m, caja, 120 + x, 220 - piso * h * frente - (0 if x or piso else -5), giro, w)
        guardar(recortar(m), f"monton_{nombre}")
        for salida, columnas, alturas, w in (("cubo", 2, 2, 80), ("torre", 1, 4, 112)):
            h = caja.height * w / caja.width
            sube = h * frente
            m = Image.new("RGBA", (260, 420))
            fondo = 400
            for fila in (1, 0) if columnas > 1 else (0,):
                for piso in range(alturas):
                    for k in range(columnas):
                        poner(m, caja, 130 + (k - (columnas - 1) / 2) * w, fondo - fila * h * (1 - frente) - piso * sube, 0, w)
            arriba = recortar(m).height
            for x in ((-w / 2, w / 2) if columnas > 1 else (-w / 4, w / 4)):
                poner(m, fleje.resize((7, arriba - 4), Image.LANCZOS), 130 + x, fondo - 1)
            guardar(recortar(m), f"{salida}_{nombre}")


def metalica_rota():
    """La caja metálica rota (63), al ancho de las demás."""
    print("Caja metálica rota (63)")
    a = np.asarray(recortar(Image.fromarray(quitar_magenta(abrir("63_metalica_rota.jpeg")).round().astype(np.uint8)))).astype(np.float32)
    guardar(reducir(a, 93 / a.shape[1]), "caja_metalica_rota")


def film():
    """Film (32): el rollo suelto, la retractiladora y las cargas envueltas. En las cajas que no
    son de cartón se pone encima solo el film, sacado de las de cartón de la hoja."""
    print("Film y retractiladora (32)")
    archivo = "32_baterias_retractiladora.png.jpeg"
    rejilla(archivo, 4, [1, 1, 1, 1, 0.27, 0.165, 0.226, 1],
            [None] * 4 + ["retractiladora", "film_cubo_carton", "film_torre_carton", None], quitar_magenta)
    # La columna, a la izquierda: así se llega al plato desde el almacén
    im = Image.open(SPRITES / "retractiladora.png").transpose(Image.FLIP_LEFT_RIGHT)
    guardar(im, "retractiladora")
    hoja = quitar_magenta(abrir(archivo))
    e = hoja.shape[1] / 1400
    x0, y0, x1, y1 = (round(v * e) for v in (198, 542, 239, 640))
    guardar(recortar(reducir(limpiar(hoja[y0:y1, x0:x1], solo_mayor=True), 0.7)), "rollo_film")
    for forma, viejo in (("cubo", "cubo"), ("torre", "torre")):
        a = np.asarray(Image.open(SPRITES / f"film_{forma}_carton.png")).astype(np.float32)
        velo = np.clip((a[..., 2] - 105) / 110, 0, 0.85) * a[..., 3]
        velo = Image.fromarray(np.dstack([np.full(velo.shape + (3,), 235), velo]).astype(np.uint8))
        for nombre, caja in (("reforzada", "carton_reforzado"), ("plastico", "plastico"), ("metalica", "metalica")):
            im = Image.open(SPRITES / f"{viejo}_{nombre}.png").convert("RGBA")
            im.alpha_composite(velo.resize(im.size, Image.LANCZOS))
            guardar(im, f"film_{forma}_{caja}")


def llamadas():
    """El móvil y quien llama (38), los cambios de entrega (39) y los dos móviles (40)."""
    print("Llamadas, entregas y ánimo (38, 39 y 40)")
    rejilla("38_movil_llamadas.png.jpg", 4, [0.3, 0.25, 0.25, 0.3] + [0.4] * 8, [
        "", "icono_coger", "icono_colgar", "manos_libres",
        "cara_amigo", "cara_vecina", "cara_novia", "cara_comercial",
        "cara_desconocido", "cara_policia", "multa", "cara_alex_movil"], quitar_liso)
    rejilla("39_obras_destinos.png,.jpg", 4, [0.36, 0.42, 0.42, 0.36, 0.5, 0.5, 0.5, 0.4], [
        "obras_valla", "obras_excavadora", "obras_obreros", "obras_escombros",
        "puerta_cerrada", "puerta_abierta", "aparcamiento", ""], lambda im: quitar_liso(im, 70, 40, True))
    rejilla("40_moviles_animo.png,.jpg", 4, [0.3, 0.3] + [0.14] * 6, [
        "movil_viejo", "movil_bueno", "corazon", "corazon_roto",
        "corazon_vacio", "fiesta", "cara_contento", "cara_triste"], lambda im: quitar_liso(im, 28, 15000))
    # El brillo de la frente es del color del fondo: se tapa el agujero con lo de alrededor
    im = np.asarray(Image.open(SPRITES / "cara_triste.png").convert("RGBA")).copy()
    agujero = nd.binary_fill_holes(im[..., 3] > 200) & (im[..., 3] <= 200)
    im[agujero] = (62, 190, 255, 255)
    guardar(Image.fromarray(im), "cara_triste")
    print("Contestador (41)")
    rejilla("41_contestador_conductores.png.jpg", 3, 0.24, ["contestador"] + [""] * 4 + ["minimapa"], lambda im: quitar_liso(im, 45, 60))


def muelle_camiones():
    """Los camiones aparcados fuera, la rampa corta y la persiana (42 y 39). La trasera se
    acorta por donde es lisa, para que se vea entera la parte de abajo."""
    print("Camiones del muelle (42)")
    h = quitar_liso(abrir("42_camiones_muelle.png.jpg"), 45, 60)
    for nombre, x in (("trasera_verde", 76), ("trasera_naranja", 758), ("trasera_abierta", 1442)):
        a = h[350:950, x:x + 470]
        a = np.concatenate([a[:140], a[230:]])
        guardar(reducir(a, 0.56 * DOBLE), nombre)
    r = h[498:1000, 2158:2598]
    guardar(reducir(np.concatenate([r[:216], r[-14:]]), 200 / 440 * DOBLE), "rampa_corta")
    guardar(Image.open(SPRITES / "puerta_cerrada.png").crop((74, 140, 428, 412)).resize((334, 256), Image.LANCZOS), "persiana")
    # Los iconos de palets cargados y palets caídos
    p, c = (Image.open(SPRITES / f"{n}.png").convert("RGBA") for n in ("palet", "cajas_enflejadas"))
    im = Image.new("RGBA", (170, 210))
    im.alpha_composite(p, (5, 115))
    im.alpha_composite(c, (4, 0))
    guardar(recortar(im), "icono_palet")
    im = Image.new("RGBA", (250, 210))
    im.alpha_composite(p.rotate(58, Image.BICUBIC, True), (0, 20))
    im.alpha_composite(Image.open(SPRITES / "cajas_desordenadas.png").convert("RGBA"), (75, 62))
    guardar(recortar(im), "icono_palet_caido")


def ensanchar(im, ancho, desde, hasta):
    """Alarga un bocadillo sin deformarlo: repite en espejo su franja central.

    `desde` y `hasta` son fracciones del ancho. No deben tocar el pico y, en el
    grito, caen en dos puntas para que no se note la unión.
    """
    a = np.asarray(im)
    x0, x1 = round(a.shape[1] * desde), round(a.shape[1] * hasta)
    franja = a[:, x0:x1]
    trozos, largo = [a[:, :x1]], a.shape[1]
    while largo < ancho:
        trozos += [franja[:, ::-1], franja]
        largo += franja.shape[1] * 2
    return Image.fromarray(np.concatenate(trozos + [a[:, x1:]], 1))


def hielo():
    """Neveras, cinta, hielo, nieve, dianas, campana y trabajadores (35)."""
    print("Neveras y hielo (35)")
    rejilla("35_neveras_hielo.png.jpeg", 4, [0.21, 0.21, 0.21, 0.36, 0.36, 0.3, 0.3, 0.36, 0.4, 0.3, 0.3, 0.32], [
        "nevera", "nevera_volcada", "nevera_rota", "cinta",
        "cinta_final", "placa_hielo", "monticulo_nieve", "camion_nevado",
        "diana", "diana_dorada", "campana", "trabajadores"], quitar_magenta)


CASILLA_TUBO = 220  # px de una casilla del puzle: los tubos llegan justo hasta el borde


def tuberias():
    """Piezas del puzle, cada una en una casilla cuadrada y con las bocas en el centro de
    los lados. El curvo queda siempre de la izquierda a abajo."""
    hoja = quitar_magenta(abrir("44_tuberias.png.jpeg"))

    def tubo(nombre, caja, giro=0):
        x0, y0, x1, y1 = caja
        im = reducir(hoja[y0:y1, x0:x1], 1).resize((CASILLA_TUBO, CASILLA_TUBO), Image.LANCZOS)
        guardar(im.rotate(giro), nombre)

    def cuadro(x, y, m):
        return round(2 * (x - m)), round(2 * (y - m)), round(2 * (x + m)), round(2 * (y + m))

    tubo("tubo_recto", cuadro(128.5, 265, 88))
    tubo("tubo_rapido", cuadro(346, 265, 88))
    tubo("tubo_lento", cuadro(563.5, 265, 91))
    tubo("tubo_curvo", cuadro(812, 237, 102))
    tubo("tubo_rapido_curvo", cuadro(1030, 294, 103), 90)
    tubo("tubo_cruce", cuadro(346, 501, 90))
    # La tapa de las piezas sin descubrir: la placa de metal, puesta de frente
    placa = Image.open(SPRITES / "placa_metal.png")
    placa = placa.transform((200, 200), Image.QUAD, (27, 3, 2, 94, 223, 94, 198, 3), Image.BICUBIC)
    guardar(placa, "tubo_tapado")
    # La válvula y el manómetro sobresalen por arriba
    for nombre, x, y in (("valvula", 563.5, 545), ("manometro", 781, 543)):
        a = hoja[round(2 * (y - 132)):round(2 * (y + 44)), round(2 * (x - 88)):round(2 * (x + 88))]
        guardar(reducir(a, CASILLA_TUBO / a.shape[1]), nombre)


def moto():
    """La moto, con las dos ruedas siempre a la misma altura y el centro entre ellas.
    Las ruedas van aparte para que giren."""
    hoja = quitar_magenta(abrir("45_moto.png,.jpeg"))
    e = 0.62
    # nombre: esquinas del recorte y centro de cada rueda, en la hoja a la mitad
    for nombre, (x0, y0, x1, y1), a, b in (
            ("moto_llano", (30, 30, 300, 292), (97.5, 245), (251, 245)),
            ("moto_atras", (360, 20, 650, 292), (447.5, 243), (598, 193.5)),
            ("moto_delante", (705, 30, 960, 292), (763, 205.5), (911, 245)),
            ("moto_sola", (30, 310, 300, 500), (97, 458.5), (251.5, 458.5))):
        trozo = hoja[2 * y0:2 * y1, 2 * x0:2 * x1]
        giro = np.degrees(np.arctan2(b[1] - a[1], b[0] - a[0]))
        im = reducir(limpiar_sin_recortar(trozo), 1)
        medio = ((a[0] + b[0]) - 2 * x0, (a[1] + b[1]) - 2 * y0)
        # Lienzo grande con el centro de las ruedas en el medio, y se endereza
        lienzo = Image.new("RGBA", (800, 800))
        lienzo.paste(im, (round(400 - medio[0]), round(480 - medio[1])))
        lienzo = lienzo.rotate(giro, Image.BICUBIC, center=(400, 480))
        guardar(sin_ruedas(reducir(np.asarray(lienzo).astype(np.float32), e), nombre), nombre)
    caido = limpiar(hoja[2 * 125:2 * 300, 2 * 1020:2 * 1325])
    guardar(reducir(caido, e), "moto_caida")
    pieza(hoja, (870, 730, 1145, 990), 60, "paquete")
    pieza(hoja, (1540, 720, 1825, 990), 60, "paquete_roto")
    pieza(hoja, (2010, 700, 2600, 990), 300, "rampa_madera")
    pieza(hoja, (730, 1180, 1280, 1440), 130, "tronco")
    pieza(hoja, (1375, 1230, 1985, 1445), 200, "charco")
    pieza(hoja, (2140, 1170, 2570, 1440), 104, "roca")
    # El suelo se repite: se funde un borde con el otro
    a = hoja[2 * 551:2 * 717, 2 * 52:2 * 285]
    guardar(sin_costura(reducir(a, 0.8)), "tierra_hierba")
    guardar(sin_costura(reducir(a[130:], 0.8), True), "tierra")


def grietas():
    """Lo que hay en la carretera: tres grietas, dos hoyos y piedras."""
    hoja = quitar_magenta(abrir("49_grietas_carretera.png.jpeg"))
    for i, (nombre, ancho) in enumerate((("grieta_larga", 120), ("grieta_ancha", 124), ("grieta_red", 118),
                                         ("hoyo", 116), ("hoyo_agua", 128), ("piedras", 92))):
        x, y = i % 3 * 896, i // 3 * 756
        pieza(hoja, (x, y, x + 896, y + 756), ancho, nombre)


def mejoras_camion():
    """Las tres mejoras de la tienda, el mecánico y su furgoneta."""
    hoja = quitar_magenta(abrir("50_mejoras_camion.png.jpeg"))
    for i, (nombre, ancho) in enumerate((("mejora_direccion", 104), ("mejora_frenos", 104), ("mejora_suspension", 30),
                                         ("cara_mecanico", 85), ("furgoneta_mecanico", 150), ("cara_mecanico_apurado", 85))):
        x, y = i % 3 * 896, i // 3 * 756
        pieza(hoja, (x, y, x + 896, y + 756), ancho, nombre)


def sin_ruedas(im, nombre):
    """Quita las ruedas dibujadas, menos lo que tapan los guardabarros. De la de delante
    sale la que gira: su mitad de abajo, que está limpia, dos veces."""
    a = np.asarray(im).copy()
    ys, xs = np.mgrid[: a.shape[0], : a.shape[1]]
    cy = 299.5
    for cx, sube in ((153.0, 12), (343.5, 5)):
        r = np.hypot(xs - cx, ys - cy)
        if nombre == "moto_llano" and sube == 5:
            trozo = a[round(cy) - 35:round(cy) + 35, round(cx) - 35:round(cx) + 35].copy()
            abajo = trozo[35:]
            rueda = np.concatenate([abajo[::-1, ::-1], abajo])
            y, x = np.mgrid[:70, :70]
            rueda[np.hypot(x - 34.5, y - 34.5) > 35] = 0
            guardar(Image.fromarray(rueda), "moto_rueda")
        a[(r < 36) & (ys > cy - sube)] = 0
        a[(r < 44) & (ys > cy + 5)] = 0
        if sube == 5:
            a[r < 28] = 0
    return Image.fromarray(a)


def limpiar_sin_recortar(a, minimo=60):
    zonas, _ = nd.label(a[..., 3] > 40)
    tam = nd.sum_labels(np.ones_like(zonas), zonas, np.arange(1, zonas.max() + 1))
    m = np.isin(zonas, np.flatnonzero(tam >= minimo) + 1)
    a = a.copy()
    a[..., 3] *= nd.binary_dilation(m, iterations=1)
    return a


def sin_costura(im, tambien_alto=False, funde=40):
    """El final se funde con lo que hay antes del principio: al repetirla no se ve el corte."""
    a = np.asarray(im).astype(np.float32)
    for eje in (1, 0) if tambien_alto else (1,):
        a = np.swapaxes(a, 0, eje)
        n = len(a) - funde
        k = (np.arange(funde) / funde)[:, None, None]
        principio = a[:funde] * k + a[n:] * (1 - k)
        a = np.swapaxes(np.concatenate([principio, a[funde:n]]), 0, eje)
    return Image.fromarray(a.round().astype(np.uint8))


def patio():
    """Marcha atrás: todo visto desde arriba, a la escala de las plazas del patio."""
    hoja = quitar_magenta(abrir("47_aparcar.png,.jpeg"))
    for nombre, x in (("patio_blanco", 100), ("patio_verde", 965), ("patio_naranja", 1830)):
        pieza(hoja, (x, 110, x + 765, 465), 212, nombre)
    pieza(hoja, (140, 590, 750, 920), 150, "patio_coche")
    pieza(hoja, (930, 620, 1215, 905), 34, "patio_cono")
    pieza(hoja, (1400, 580, 1760, 940), 84, "patio_palet")
    pieza(hoja, (1925, 650, 2550, 875), 150, "patio_barrera")
    pieza(hoja, (700, 1050, 915, 1420), 62, "obrero_llama")
    pieza(hoja, (1215, 1070, 1470, 1400), 76, "obrero_alto")
    pieza(hoja, (1725, 1015, 2190, 1450), 140, "obreros_rien")
    # El volante es la rueda roja de la válvula, puesta de frente
    a = limpiar(quitar_magenta(abrir("44_tuberias.png.jpeg"))[2 * 416:2 * 459, 2 * 510:2 * 616], solo_mayor=True)
    guardar(reducir(a, 1).resize((340, 340), Image.LANCZOS), "volante")


def almacen_pequeno():
    print("Almacén pequeño, para la tienda (33)")
    pieza(quitar_magenta(abrir("33 .2_estanterias.png,.jpeg")), (490, 890, 930, 1400), 160, "tienda_almacen_pequeno")


def interfaz():
    print("Bocadillos y paneles (21)")
    nombres = ["bocadillo", "bocadillo_grito", "bocadillo_piensa", "placa_nombre",
               "placa_contador", "ventana", "ficha_producto", "barra_vacia"]
    rejilla("21_bocadillos_paneles.png", 4, 0.5, nombres, quitar_magenta)
    # Los bocadillos se enseñan al 60 %; los paneles, a su tamaño, estirando el centro
    for nombre, desde, hasta in (("bocadillo", 0.45, 0.6), ("bocadillo_grito", 0.498, 0.7), ("bocadillo_piensa", 0.4, 0.75)):
        guardar(ensanchar(Image.open(SPRITES / f"{nombre}.png"), 1600, desde, hasta), nombre)
    for nombre, escala in (("placa_nombre", 0.3), ("placa_contador", 0.4), ("ventana", 0.45), ("ficha_producto", 0.48), ("barra_vacia", 0.36)):
        im = np.asarray(Image.open(SPRITES / f"{nombre}.png")).astype(np.float32)
        guardar(reducir(im, escala), nombre)

    print("Iconos (22)")
    rejilla("22_iconos.png", 6, 0.26, [
        "icono_moneda", "icono_monedas", "icono_billetes", "icono_factura", "estrella", "estrella_vacia",
        "icono_tiempo", "icono_trofeo", "icono_brazo", "icono_caja_rota", "icono_engranaje", "icono_carrito",
        "icono_grafico", "icono_nota", "icono_altavoz", "icono_pausa", "icono_volver", "icono_candado"], quitar_magenta)
    # Las ondas del altavoz son casi del color del fondo: quedan restos sueltos
    im = np.asarray(Image.open(SPRITES / "icono_altavoz.png")).astype(np.float32)
    guardar(reducir(limpiar(im, solo_mayor=True), 1), "icono_altavoz")
    print("Tienda (23)")
    rejilla("23_tienda.png", 4, 0.34, [
        "tienda_carton", "tienda_carton_reforzado", "tienda_plastico", "tienda_metalica",
        "tienda_fleje", "tienda_maquina_flejes", "tienda_herramientas", "tienda_ayudante",
        "tienda_camion", "tienda_almacen", "tienda_muelle", "tienda_hangar"], quitar_magenta)


def objetos():
    print("Traspaletas (06)")
    h = quitar_verde(abrir("06_carga.png"))
    # Misma escala en las tres vistas: 571 px del original = 122 px de juego
    e = 122 / 571
    pieza(h, (40, 190, 640, 615), round(571 * e), "traspaleta_lado")
    pieza(h, (875, 240, 1140, 705), round(240 * e), "traspaleta_arriba")
    pieza(h, (1545, 55, 1815, 710), round(240 * e), "traspaleta_abajo")

    print("Camión y almacén (07)")
    h = quitar_verde(abrir("07_camion_almacen.png"))
    pieza(h, (60, 120, 1305, 1390), 364, "camion")
    for nombre, caja, ancho in [
        ("bache", (1335, 165, 1790, 445), 112),
        ("hueco", (1800, 165, 2255, 460), 112),
        ("cono", (2320, 140, 2580, 455), 34),
        ("caja_suelta", (1415, 620, 1725, 930), 46),
        ("cajas_monton", (1822, 585, 2220, 945), 82),
        ("caja_abierta", (2262, 615, 2615, 930), 62),
        ("pila_palets", (1370, 1050, 1770, 1445), 84),
        ("palet_gris_deco", (1808, 1160, 2237, 1445), 84),
        ("estanteria", (2287, 1020, 2625, 1455), 84),
    ]:
        pieza(h, caja, ancho, nombre)

    print("Palets y cajas (08)")
    h = quitar_verde(abrir("08_palets_cajas_toro.png"))
    pieza(h, (275, 100, 777, 402), 80, "palet")
    pieza(h, (1918, 100, 2412, 435), 80, "palet_roto")
    pieza(h, (357, 490, 695, 775), 52, "caja")
    pieza(h, (1141, 482, 1563, 780), 64, "caja_rota")
    pieza(h, (1952, 457, 2370, 775), 74, "carga_pesada")


def medidas_alex(a):
    """Ancho de la gorra (rojo) y centro de cabeza y torso, para alinear."""
    rojo = (a[..., 0] > 150) & (a[..., 1] < 80) & (a[..., 2] < 80) & (a[..., 3] > 128)
    xs = np.where(rojo.sum(0) > 3)[0]
    arriba = a[: a.shape[0] // 2, :, 3] > 128
    return xs.max() - xs.min() + 1, (np.where(arriba)[1]).mean()


def fotograma(a, escala, centro, nombre):
    im = reducir(a, escala)
    lienzo = Image.new("RGBA", (ALEX_LIENZO[0] * DOBLE, ALEX_LIENZO[1] * DOBLE))
    lienzo.paste(im, (round(lienzo.width / 2 - centro * escala), ALEX_MARGEN * DOBLE))
    guardar(lienzo, nombre)


def cintura(a):
    """Fila donde acaba la camiseta amarilla y borde delantero de la figura ahí."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    amarillo = (r > 190) & (g > 120) & (g < 0.88 * r) & (b < 90) & (a[..., 3] > 128)
    n = a.shape[0]
    filas = np.where(amarillo[int(n * 0.45):int(n * 0.58)].sum(1) > 12)[0]
    fila = int(n * 0.45) + filas.max() + 1
    return fila, np.where(amarillo[fila - 12:fila].any(0))[0].max()


def con_torso(torso, piernas):
    """Une las piernas de una postura al torso que agarra la traspaleta.

    En las posturas nuevas Alex lleva los brazos caídos: así no le saltan al andar.
    """
    escala = medidas_alex(torso)[0] / medidas_alex(piernas)[0]
    p = np.asarray(reducir(piernas, escala)).astype(np.float32).copy()
    corte_t, frente_t = cintura(torso)
    corte_p, frente_p = cintura(p)
    p = p[corte_p - 4:]
    # La mano que queda sobre el pantalón se tapa con su color
    piel = (p[..., 0] > 120) & (p[..., 0] > p[..., 2] * 1.45) & (p[..., 1] < 0.86 * p[..., 0])
    piel[int(len(p) * 0.3):] = False
    p[nd.binary_dilation(piel, iterations=5) & (np.arange(len(p)) < len(p) * 0.3)[:, None], :3] = (46, 46, 50)
    dx = frente_t - frente_p
    izq = max(0, -dx)
    ancho = max(izq + torso.shape[1], izq + dx + p.shape[1])
    sal = np.zeros((corte_t - 4 + len(p), ancho, 4), np.float32)
    sal[corte_t - 4:, izq + dx:izq + dx + p.shape[1]] = p
    t = torso[:corte_t]
    zona = sal[:corte_t, izq:izq + t.shape[1]]
    alfa = t[..., 3:] / 255
    zona[:] = np.where(alfa > 0.5, t, zona)
    return sal


def alex():
    print("Alex empujando (03, 04 y 05)")
    lado = quitar_verde(abrir("03_alex_lado_1.png"))
    # Salieron cuatro figuras casi iguales; la última es la única que no toca a otra
    figuras = {1: limpiar(lado[:, 1287:], solo_mayor=True)}
    if (ORIGEN / "03_alex_lado_234.png").exists():
        h = quitar_verde(abrir("03_alex_lado_234.png"))
        zonas, n = nd.label(h[..., 3] > 128)
        tam = nd.sum_labels(np.ones_like(zonas), zonas, np.arange(1, n + 1))
        tres = sorted((np.argsort(tam)[-3:] + 1), key=lambda i: nd.find_objects(zonas)[i - 1][1].start)
        for num, i in enumerate(tres, 2):
            f = h.copy()
            f[..., 3] *= nd.binary_dilation(zonas == i)
            figuras[num] = con_torso(figuras[1], limpiar(f, solo_mayor=True))
    for num in (2, 3, 4):
        if (ORIGEN / f"03_alex_lado_{num}.png").exists():
            figuras[num] = limpiar(quitar_verde(abrir(f"03_alex_lado_{num}.png")), solo_mayor=True)
    vistas = {"lado": figuras}
    # Paso y parado de espaldas, paso y parado de frente
    h = quitar_verde(abrir("04_05_alex_arriba_abajo.png"))
    cuarto = h.shape[1] // 4
    cuatro = [limpiar(h[:, i * cuarto:(i + 1) * cuarto], solo_mayor=True) for i in range(4)]
    vistas["arriba"] = {1: cuatro[0], 2: cuatro[1]}
    vistas["abajo"] = {1: cuatro[2], 2: cuatro[3]}
    for vista, figs in vistas.items():
        faltan = [n for n in range(1, 5 if vista == "lado" else 3) if n not in figs]
        if faltan:
            print(f"  FALTAN posturas de Alex, vista {vista}: {faltan}")
        if 1 not in figs:
            continue
        base = figs[1 if vista == "lado" else 2]  # de espaldas y de frente, el parado
        gorra1, _ = medidas_alex(base)
        escala1 = ALEX_ALTO * DOBLE / base.shape[0]
        for num, f in sorted(figs.items()):
            gorra, centro = medidas_alex(f)
            fotograma(f, escala1 * gorra1 / gorra, centro, f"alex_{vista}_{num}")


def fichas():
    print("Retratos y figuras (01 y 02)")
    datos = {
        "alex": ("01_alex_ficha.jpg", {
            "cara_seguro": (365, 55, 508, 216), "cara_asustado": (518, 55, 663, 216),
            "cara_tranquilo": (670, 55, 822, 216),
            "frente": (32, 306, 332, 1100), "lado": (336, 306, 545, 1100)}),
        "jefe": ("02_jefe_ficha.jpg", {
            "cara_serio": (365, 60, 514, 220), "cara_furioso": (516, 60, 666, 220),
            "cara_sonriente": (662, 55, 820, 256),
            "frente": (22, 330, 352, 1100), "accion": (522, 330, 862, 1100)}),
    }
    for quien, (archivo, piezas) in datos.items():
        h = quitar_cuadricula(abrir(archivo))
        for nombre, (x0, y0, x1, y1) in piezas.items():
            a = limpiar(h[y0:y1, x0:x1], solo_mayor=True)
            guardar(reducir(a, 1.0), f"{quien}_{nombre}")


def menu():
    print("Piezas del menú (13)")
    h = quitar_verde(abrir("13_menu_piezas.png"))
    pieza(h, (635, 85, 2055, 750), 600, "titulo")
    pieza(h, (180, 840, 1540, 1460), 640, "camion_menu")
    for nombre, y in (("jugar", 846), ("salir", 1049), ("vacio", 1252)):
        a = limpiar(h[y:y + 200, 1788:2462], solo_mayor=True)
        # El vacío se estira por el centro en Godot (9 trozos): va a tamaño real
        d = 1 if nombre == "vacio" else DOBLE
        im = reducir(a, 350 * d / a.shape[1]).resize((350 * d, 98 * d), Image.LANCZOS)
        for estado, brillo, baja in (("", 1.0, 0), ("_pulsado", 0.72, 4)):
            b = np.asarray(im).astype(np.float32)
            b[..., :3] *= brillo
            lienzo = Image.new("RGBA", (im.width, im.height + 4 * d))
            lienzo.paste(Image.fromarray(b.astype(np.uint8)), (0, baja * d))
            guardar(lienzo, f"boton_{nombre}{estado}")


def fondos():
    print("Fondos (10, 11 y 12)")
    for nombre, destino in (("10_fondo_muelle.png", "muelle"), ("11_fondo_intro.png", "intro"),
                            ("12_fondo_menu.png", "menu"), ("28_almacen_pequeno.png,.jpeg", "almacen_pequeno"),
                            ("28_almacen_mediano.png,.jpg", "almacen_mediano"), ("43_oficina_jefe.png,.jpg", "oficina"),
                            ("37_nave_hielo.png.jpeg", "nave_hielo"), ("46_fondo_campo.png,.jpeg", "campo"),
                            ("48_patio.png,.jpeg", "patio"),
                            ("60_sala_maquinas.jpeg", "sala_maquinas"),
                            ("62_almacen_mediano_entradas.jpeg", "almacen_mediano_entradas")):
        if not (ORIGEN / nombre).exists():
            print(f"  FALTA {nombre}")
            continue
        im = abrir(nombre).convert("RGB")
        ancho = min(1920, im.width)
        im = im.resize((ancho, round(im.height * ancho / im.width)), Image.LANCZOS)
        guardar(im, destino, FONDOS)


def antesala():
    """El almacén pequeño, con el paso de la izquierda tapado con su misma pared."""
    print("Antesala (28)")
    im = np.asarray(Image.open(FONDOS / "almacen_pequeno.png").convert("RGB")).copy()
    k = im.shape[1] / 1344
    suelo = lambda x: 375 * k + (468 * k - x) * 230 / 145  # donde la pared izquierda toca el suelo
    limpio = round(438 * k), round(462 * k)  # trozo de pared sin nada, a la derecha de la puerta
    n = limpio[1] - limpio[0]
    for x in range(round(379 * k), round(436 * k)):
        i = (x - round(379 * k)) % (2 * n - 2)
        de = limpio[0] + (i if i < n else 2 * n - 2 - i)  # ida y vuelta, sin costuras
        for y in range(round(286 * k), min(im.shape[0], round(suelo(x)) + 1)):
            im[y, x] = im[round(suelo(de) - (suelo(x) - y)), de]
    guardar(Image.fromarray(im), "antesala", FONDOS)


def muelle_bajo():
    """La pared de abajo del muelle, con sus dos entradas, hecha con los bloques oscuros de
    los lados. A 1280 de ancho; empieza en la línea en la que acaba el suelo."""
    print("Pared de abajo del muelle (10)")
    im = Image.open(FONDOS / "muelle.png").convert("RGB")
    k = im.width / 1280
    borde = im.crop((round(2 * k), round(502 * k), round(40 * k), round(516 * k)))  # el canto de arriba
    franja = im.crop((round(41 * k), round(368 * k), round(58 * k), round(500 * k)))  # amarilla y negra
    oscuro = im.getpixel((round(20 * k), round(620 * k)))
    ancho, alto = im.width, round(420 * k)
    pared = Image.new("RGBA", (ancho, alto), (0, 0, 0, 0))
    huecos = [(220, 420), (871, 1071)]
    x0 = 0
    for a, b in huecos + [(1280, 1280)]:
        x1 = round(a * k)
        pared.paste(oscuro, (x0, 0, x1, alto))
        for x in range(x0, x1, borde.width):
            pared.paste(borde.crop((0, 0, min(borde.width, x1 - x), borde.height)), (x, 0))
        canto = borde.rotate(90, expand=True)
        for y in range(0, alto, canto.height):
            if x0 > 0:
                pared.paste(canto, (x0, y))
            if x1 < ancho:
                pared.paste(canto.transpose(Image.FLIP_LEFT_RIGHT), (x1 - canto.width, y))
        x0 = round(b * k)
    tira = franja.rotate(90, expand=True)
    for a, b in huecos:
        # La franja, a los dos lados de cada entrada, en el suelo
        for x in (a - 66, b):
            t = tira.crop((0, 0, round(66 * k), tira.height))
            pared.paste(t, (round(x * k), 0))
    guardar(pared, "muelle_bajo", FONDOS)
    # El suelo que falta por debajo del dibujo: el de encima, en espejo y otra vez del derecho
    trozo = im.crop((0, im.height - round(155 * k), im.width, im.height))
    suelo = Image.new("RGB", (im.width, trozo.height * 2))
    suelo.paste(trozo.transpose(Image.FLIP_TOP_BOTTOM), (0, 0))
    suelo.paste(trozo, (0, trozo.height))
    guardar(suelo, "muelle_suelo", FONDOS)


def iconos():
    """Iconos de la interfaz de la pantalla 1, con los colores de la referencia."""
    print("Iconos de interfaz")
    n = 24
    im = Image.new("RGBA", (n, n))
    d = ImageDraw.Draw(im)
    marino, claro, luz = (24, 38, 58, 255), (160, 196, 220, 255), (214, 234, 246, 255)
    arriba = [(11, 1), (12, 1), (18, 7), (18, 8), (14, 8), (14, 10), (9, 10), (9, 8), (5, 8), (5, 7)]
    for puntos in (arriba, [(x, n - 1 - y) for x, y in arriba]):
        d.polygon(puntos, fill=claro, outline=marino)
    d.rectangle((9, 11, 14, 12), fill=luz)
    guardar(im.resize((n * 5, n * 5), Image.NEAREST), "icono_horquilla")
    amarillo = (246, 190, 52, 255)
    # Nube de humo del tubo de escape, para el menú
    im = Image.new("RGBA", (20, 20))
    d = ImageDraw.Draw(im)
    bolas = [(6, 11, 5), (13, 11, 5), (10, 7, 5), (10, 13, 5)]
    for crece, dy, tono in ((1, 0, (96, 98, 108, 255)), (0, 0, (176, 178, 186, 255)), (-2, -1, (214, 215, 220, 255))):
        for x, y, r in bolas:
            r += crece
            d.ellipse((x - r, y - r + dy, x + r, y + r + dy), fill=tono)
    guardar(im.resize((80, 80), Image.NEAREST), "humo")
    dibujos = {
        "icono_izquierda": ([[(3, 11), (12, 2), (12, 7), (20, 7), (20, 16), (12, 16), (12, 21), (3, 12)]], claro),
        "icono_acelerar": ([[(11, 2), (12, 2), (20, 10), (20, 14), (12, 7), (11, 7), (3, 14), (3, 10)],
                            [(11, 10), (12, 10), (20, 18), (20, 22), (12, 15), (11, 15), (3, 22), (3, 18)]], claro),
        "icono_frenar": ([[(7, 2), (16, 2), (21, 7), (21, 16), (16, 21), (7, 21), (2, 16), (2, 7)]], (214, 72, 60, 255)),
        "flecha_ruta": ([[(2, 3), (21, 11), (21, 12), (2, 20), (7, 12), (7, 11)]], amarillo),
        "icono_sonido": ([[(2, 8), (6, 8), (12, 3), (12, 20), (6, 15), (2, 15)],
                          [(15, 8), (17, 8), (17, 15), (15, 15)], [(19, 5), (21, 5), (21, 18), (19, 18)]], claro),
        "icono_mudo": ([[(2, 8), (6, 8), (12, 3), (12, 20), (6, 15), (2, 15)]], (120, 134, 150, 255)),
    }
    for nombre, (formas, color) in dibujos.items():
        im = Image.new("RGBA", (n, n))
        d = ImageDraw.Draw(im)
        for puntos in formas:
            d.polygon(puntos, fill=color, outline=marino)
        if nombre == "icono_frenar":
            d.rectangle((6, 10, 17, 13), fill=luz)
        im = im.resize((n * 5, n * 5), Image.NEAREST)
        guardar(im, nombre)
        if nombre == "icono_izquierda":
            guardar(im.transpose(Image.FLIP_LEFT_RIGHT), "icono_derecha")


def bateria():
    """El cambio de batería: el toro desde atrás y lo de alrededor. El hueco de esta hoja se
    abre por detrás y no vale; si llega el que se abre por la derecha, se prepara solo."""
    print("Cambio de batería (57 y 64)")
    h = quitar_magenta(abrir("57_bateria_toro_2.jpeg"))
    pieza(h, (600, 100, 1120, 1020), 270, "bateria_toro")
    pieza(h, (1600, 1180, 1830, 1300), 130, "enchufes_unidos")
    pieza(h, (1850, 1150, 2135, 1330), 160, "enchufes_chispas")
    # Cada enchufe por separado, sin las chispas
    for x0, x1, nombre in ((1850, 1988, "enchufe_izquierdo"), (1994, 2135, "enchufe_derecho")):
        a = limpiar(h[1180:1300, x0:x1], solo_mayor=True)
        guardar(reducir(a, 72 * DOBLE / a.shape[1]), nombre)
    pieza(h, (2150, 1150, 2370, 1330), 84, "bateria_llave")
    # El otro toro, el que la saca y la mete, con la horquilla aparte; las baterías, y su soporte
    h = quitar_magenta(abrir("64_toro_auxiliar.png,.jpeg"))
    pieza(h, (440, 90, 1370, 880), 418, "bateria_otro_toro")
    pieza(h, (90, 1120, 610, 1450), 226, "bateria_horquilla")
    pieza(h, (670, 1065, 1180, 1450), 174, "bateria_verde")
    pieza(h, (1225, 1065, 1735, 1450), 174, "bateria_roja")
    pieza(h, (1920, 960, 2160, 1232), 58, "bateria_cargador")
    pieza(h, (1780, 1232, 2230, 1450), 118, "bateria_soporte")
    # El toro de lado sin nadie: el que está aparcado
    lado = quitar_magenta(abrir("57_bateria_toro_1.jpeg"))
    pieza(lado, (110, 150, 1320, 980), 190, "toro_aparcado")
    if (ORIGEN / "57_bateria_toro.png").exists():
        # La mitad derecha de la fila de arriba: abierto por el lateral, al mismo tamaño
        n = quitar_magenta(abrir("57_bateria_toro.png"))
        alto, ancho = n.shape[:2]
        cerrado, abierto = (limpiar(n[:int(alto * 0.68), a:b], solo_mayor=True) for a, b in ((0, ancho // 2), (ancho // 2, ancho)))
        guardar(reducir(abierto, 270 * DOBLE / cerrado.shape[1]), "bateria_toro_abierto")


def toro_vacio():
    """El toro sin Alex, para cuando se baja, del mismo tamaño que los otros: de lado, el aparcado;
    de espaldas, el del cambio de batería. De frente no hay imagen: es el de siempre, con el
    asiento y el volante del de espaldas en el sitio de Alex."""
    print("Toro sin nadie")
    im = lambda n: Image.open(SPRITES / f"{n}.png").convert("RGBA")
    guardar(im("toro_aparcado").resize(im("toro_lado").size, Image.LANCZOS), "toro_lado_vacio")
    detras, lleno = im("bateria_toro"), im("toro_arriba")
    vacio = lleno.crop((0, 0, lleno.width, 42))
    lienzo = Image.new("RGBA", lleno.size)
    lienzo.alpha_composite(vacio)
    lienzo.paste(detras.resize((lleno.width, lleno.height - 37), Image.LANCZOS), (0, 37))
    lienzo.alpha_composite(lleno.crop((0, 0, lleno.width, 38)))
    guardar(lienzo, "toro_arriba_vacio")
    a = np.asarray(im("toro_abajo")).copy()
    columna = a[151:176, 75:102].copy()
    a[65:89, 68:102] = a[65:89, 62:63]  # la barra de arriba, sin la gorra
    a[89:105, 56:110] = 0
    a[105:128, 56:110] = a[108, 57]
    a[128:151, 56:110] = a[172, 59]
    a[151:172, 56:110] = a[172, 59]
    f = Image.fromarray(a)
    f.alpha_composite(detras.crop((166, 465, 361, 617)).resize((48, 66), Image.LANCZOS), (59, 96))
    f.alpha_composite(detras.crop((172, 374, 308, 468)).resize((36, 25), Image.LANCZOS), (65, 132))
    f.alpha_composite(Image.fromarray(columna), (75, 151))
    guardar(f, "toro_abajo_vacio")


def alex_andando():
    """Alex a pie. La hoja con barba de unos días, como en su ficha."""
    print("Alex andando (65)")
    h = quitar_magenta(abrir("65_alex_andando_con_barba.png,.jpeg"))
    alto, ancho = h.shape[0] // 2, h.shape[1] // 4
    figs = [limpiar(h[f * alto:(f + 1) * alto, c * ancho:(c + 1) * ancho], solo_mayor=True) for f in range(2) for c in range(4)]
    for i, nombre in enumerate(["lado_1", "lado_2", "lado_3", "lado_4", "arriba_1", "arriba_2", "abajo_1", "abajo_2"]):
        base = figs[1 if i < 4 else 5 if i < 6 else 7]
        fotograma(figs[i], ALEX_ALTO * DOBLE / base.shape[0], medidas_alex(figs[i])[1], f"alex_pie_{nombre}")


def bateria_nave():
    """Lo del cambio de batería, al tamaño que tiene en la sala de máquinas."""
    print("Batería en la nave (57 y 64)")
    h = quitar_magenta(abrir("64_toro_auxiliar.png,.jpeg"))
    pieza(h, (670, 1065, 1180, 1450), 68, "nave_bateria_verde")
    pieza(h, (1225, 1065, 1735, 1450), 68, "nave_bateria_roja")
    h = quitar_magenta(abrir("57_bateria_toro_2.jpeg"))
    pieza(h, (1600, 1180, 1830, 1300), 34, "nave_enchufes")
    pieza(h, (1850, 1150, 2135, 1330), 64, "nave_chispas")
    pieza(h, (2150, 1150, 2370, 1330), 34, "nave_llave")


def estanteria():
    """Una estantería de un hueco de ancho, de la hoja de pisos sueltos: los dos extremos
    juntos, y las patas más largas para que debajo quepa un palet cargado."""
    print("Estantería (33 .2)")
    h = quitar_magenta(abrir("33 .2_estanterias.png,.jpeg"))
    m = limpiar(h[440:750, 80:690])
    ancho = m.shape[1]
    lado = 150
    a = np.concatenate([m[:, :lado], m[:, ancho - lado:]], axis=1)
    corta, trozo, veces = 160, 18, 7  # por debajo de la viga: se repite un trozo de pata
    tira = a[corta:corta + trozo]
    a = np.concatenate([a[:corta]] + [tira] * veces + [a[corta:]], axis=0)
    guardar(reducir(a, 1.0), "estanteria_hueco")


def campo_y_mejoras():
    print("Árboles y matorrales (53), motor y turbo (56)")
    rejilla("53_campo_obstaculos.jpeg", 4, 0.3, ["arbol_encina", "arbol_pino", "arbol_olivo", "arbol_cipres",
            "mata_grande", "mata_flores", "mata_seto", "mata_seca"], quitar_magenta)
    rejilla("56_motor_turbo.jpeg", 2, 0.12, ["mejora_motor", "mejora_turbo"], quitar_magenta)


if __name__ == "__main__":
    SPRITES.mkdir(parents=True, exist_ok=True)
    FONDOS.mkdir(parents=True, exist_ok=True)
    objetos()
    flejes()
    cajas()
    metalica_rota()
    film()
    llamadas()
    muelle_camiones()
    hielo()
    tuberias()
    moto()
    grietas()
    mejoras_camion()
    patio()
    almacen_pequeno()
    vehiculos()
    toro_diagonal()
    electrica()
    a_pie_diagonal()
    palanca()
    bateria()
    toro_vacio()
    alex_andando()
    bateria_nave()
    estanteria()
    campo_y_mejoras()
    interfaz()
    alex()
    fichas()
    menu()
    fondos()
    antesala()
    muelle_bajo()
    iconos()
