"""Convierte 19_carretera_piezas.png y 20_rotonda.png en piezas que encajan.

Uso, desde la raíz del proyecto:  python herramientas/preparar_carretera.py

Cada pieza mide CASILLA px y se guarda con SANGRE px de más por lado, para que
al juntarlas no asome una rendija. Para que la unión no se note:
  1. Se corrige el ancho de la calzada en cada salida.
  2. Se iguala el verde de la hierba.
  3. Los últimos píxeles de cada borde se funden con un perfil común y
     simétrico, así casan en cualquier giro.
Las máscaras *_suelo.png dicen por dónde se rueda: blanco, calzada; gris,
arcén; negro, fuera.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

RAIZ = Path(__file__).resolve().parent.parent
ORIGEN = RAIZ / "arte_original"
SALIDA = RAIZ / "assets" / "carretera"
CASILLA = 576
SANGRE = 2
ARCEN = 60  # px de hierba junto a la calzada por los que aún se puede pisar
MASCARA = 4  # la máscara va a 1/4 de tamaño

# Bordes de la calzada (bordillos incluidos) sobre 573 px, medidos en las rectas
VIA = {2: (188.5, 383.5), 4: (111.0, 465.0)}
# Salidas de cada pieza sin girar: izquierda, derecha, arriba, abajo
PIEZAS = {
    "recta_2": (2, 2, 0, 0), "curva_2": (2, 0, 0, 2), "te_2": (2, 2, 0, 2), "cruce_2": (2, 2, 2, 2),
    "recta_4": (4, 4, 0, 0), "curva_4": (4, 0, 0, 4), "cruce_4": (4, 4, 2, 2), "paso_4_2": (4, 2, 0, 0),
}
HIERBA = np.array([135.0, 159.0, 72.0])


def tramos(v, minimo=50):
    v = np.concatenate([[0], v.astype(int), [0]])
    d = np.diff(v)
    return [(a, b) for a, b in zip(np.where(d == 1)[0], np.where(d == -1)[0]) if b - a >= minimo]


def es_hierba(p):
    return (p[..., 1] > p[..., 0] + 8) & (p[..., 1] > p[..., 2] + 35)


def igualar_hierba(p):
    m = es_hierba(p)
    return p + (HIERBA - np.median(p[m], axis=0)) * nd.gaussian_filter(m.astype(float), 1)[..., None]


def orientar(p, lado):
    """Gira la pieza para que `lado` quede a la izquierda. Es su propia inversa."""
    if lado == 0:
        return p
    if lado == 1:
        return p[:, ::-1]
    if lado == 2:
        return p.transpose(1, 0, 2)
    return p[::-1, ::-1].transpose(1, 0, 2)


def puntos_via(franja):
    """Filas de referencia de una salida: bordillos y rayas blancas de los lados."""
    calzada = np.where(~es_hierba(franja))[0]
    a, b = calzada.min(), calzada.max() + 1
    blanco = franja.min(1) > 165
    arriba = [i for i in range(a + 18, a + 42) if blanco[i]]
    abajo = [i for i in range(b - 42, b - 18) if blanco[i]]
    return [a, np.mean(arriba), np.mean(abajo) + 1, b]


def ensanchar(p, via, ref):
    """Lleva bordillos y rayas de la salida izquierda a su sitio, suavemente."""
    n = p.shape[0]
    origen = puntos_via(np.median(p[:, 3:22], axis=1))
    destino = ref[via]
    if np.abs(np.subtract(origen, destino)).max() < 0.5:
        return p
    largo, llano = 110, 30  # px con el ancho ya corregido antes de empezar a volver
    ys, xs = np.mgrid[0:n, 0:largo].astype(float)
    filas = np.interp(np.arange(n), [0, *destino, n], [0, *origen, n])[:, None]
    peso = 0.5 + 0.5 * np.cos(np.pi * np.clip((xs - llano) / (largo - llano), 0, 1))
    ys2 = ys + (filas - ys) * peso
    sal = p.copy()
    for c in range(3):
        sal[:, :largo, c] = nd.map_coordinates(p[..., c], [ys2, xs], order=1, mode="nearest")
    return sal


def doblar(recta, hierba):
    """Curva de izquierda a abajo hecha doblando una recta entera.

    La curva original de 4 carriles se ensancha al salir y no casaba.
    """
    n, tramo = CASILLA, 72
    ys, xs = np.mgrid[0:n, 0:n].astype(float)
    cx, cy = tramo, n - tramo
    dx, dy = xs - cx, cy - ys
    ang = np.arctan2(dx, dy)
    u = np.where(dx < 0, xs, np.where(dy < 0, n - tramo + ys - cy, tramo + ang / (np.pi / 2) * (n - 2 * tramo)))
    radio = np.where(dx < 0, dy, np.where(dy < 0, dx, np.hypot(dx, dy)))
    v = cy - radio
    p = np.dstack([nd.map_coordinates(recta[..., c], [v, u], order=1, mode="nearest") for c in range(3)])
    lejos = nd.distance_transform_edt(es_hierba(p))
    w = np.clip((lejos - 8) / 8, 0, 1)[..., None]
    return p * (1 - w) + hierba * w


def fundir_borde(p, perfil, solido=6, fin=28):
    d = np.arange(p.shape[1])
    w = np.clip((fin - d) / (fin - solido), 0, 1)
    w = (w * w * (3 - 2 * w))[None, :, None]
    return p * (1 - w) + perfil[:, None] * w


def limpiar_verde(perfil):
    """El borde de la hierba, sin matas sueltas."""
    m = es_hierba(perfil)
    perfil = perfil.copy()
    lejos = nd.binary_erosion(m, iterations=5, border_value=1)
    perfil[lejos] = HIERBA
    return perfil


def hacer_hierba(recta):
    n = CASILLA
    h = recta[4:176]
    det = h - HIERBA
    y = np.minimum(np.arange(172), 171 - np.arange(172))
    det = det * np.clip(y / 14, 0, 1)[:, None, None]
    lienzo = np.tile(HIERBA, (n, n, 1)).astype(float)
    for i, d in enumerate((det, det[:, ::-1], det[::-1, ::-1])):
        y0 = 10 + i * 190
        lienzo[y0:y0 + 172] += d
    return fundir_todo(lienzo, {})


def fundir_todo(p, perfiles):
    liso = np.tile(HIERBA, (p.shape[0], 1))
    for lado in range(4):
        q = orientar(p, lado)
        p = orientar(fundir_borde(q, perfiles.get(lado, liso)), lado)
    return p


def mascara(p):
    via = ~es_hierba(p)
    via = nd.binary_opening(nd.binary_closing(via, iterations=3), iterations=6)
    lejos = nd.distance_transform_edt(~via)
    m = np.where(via, 255, np.where(lejos < ARCEN, 128, 0)).astype(np.uint8)
    return Image.fromarray(m[MASCARA // 2::MASCARA, MASCARA // 2::MASCARA])


def guardar(p, nombre):
    s = SANGRE
    q = np.pad(p, ((s, s), (s, s), (0, 0)), mode="edge")
    Image.fromarray(np.clip(q, 0, 255).round().astype(np.uint8)).save(SALIDA / f"{nombre}.png")
    mascara(p).save(SALIDA / f"{nombre}_suelo.png")
    print(f"  {nombre}: {p.shape[1]}x{p.shape[0]}")



def nevada():
    """La carretera helada (36): las mismas piezas de 2 carriles con nieve.

    Se colocan encima de las normales, ajustando los bordes de la calzada, así que
    valen las mismas máscaras y no se vuelven a hacer.
    """
    destino = RAIZ / "assets" / "carretera_nevada"
    destino.mkdir(parents=True, exist_ok=True)
    a = np.asarray(Image.open(ORIGEN / "36_carretera_nevada.png,.jpeg").convert("RGB")).astype(float)
    pieza = ~((a[..., 0] > 170) & (a[..., 2] > 170) & (a[..., 1] < 120))
    xs, ys = tramos(pieza[300:400].mean(0) > 0.5), tramos(pieza[:, 300:400].mean(1) > 0.5)
    assert len(xs) == 4 and len(ys) == 2, "No se reconocen las 4x2 piezas nevadas"

    def oscuro(franja):
        filas = np.where(franja.max(1) < 135)[0]
        return filas.min(), filas.max() + 1

    cortes = {}
    for i, nombre in enumerate(PIEZAS):
        (y0, y1), (x0, x1) = ys[i // 4], xs[i % 4]
        im = Image.fromarray(a[y0 + 6:y1 - 6, x0 + 6:x1 - 6].astype(np.uint8))
        cortes[nombre] = np.asarray(im.resize((CASILLA, CASILLA), Image.LANCZOS)).astype(float)
    nieve = np.median(cortes["recta_2"][:80].reshape(-1, 3), axis=0)
    perfiles, ref = {}, {}
    for via in (2, 4):
        r = cortes[f"recta_{via}"]
        y0, y1 = oscuro(np.median(r[:, 200:-200], axis=1))
        r = nd.shift(r, (CASILLA / 2 - (y0 + y1) / 2, 0, 0), order=1, mode="nearest")
        cortes[f"recta_{via}"] = r
        perfil = np.median(r[:, 200:-200], axis=1)
        perfil[CASILLA // 2:] = perfil[:CASILLA // 2][::-1]
        ref[via] = oscuro(perfil)
        lejos = np.r_[0:ref[via][0] - 34, ref[via][1] + 34:CASILLA]
        perfil[lejos] = nieve
        perfiles[via] = perfil
    n = CASILLA
    for nombre, salidas in {**PIEZAS, "hierba": (0, 0, 0, 0)}.items():
        if nombre == "cruce_4":
            continue  # en la hoja sale de cuatro carriles por los cuatro lados: no casa
        if nombre == "hierba":
            p = np.tile(cortes["recta_2"][:150], (4, 1, 1))[:n]
        else:
            p = cortes[nombre]
        for lado, via in enumerate(salidas):
            if not via or nombre.startswith("recta"):
                continue
            q = orientar(p, lado)
            y0, y1 = oscuro(np.median(q[:, 3:22], axis=1))
            filas, xx = np.mgrid[0:n, 0:110].astype(float)
            va = np.interp(np.arange(n), [0, *ref[via], n], [0, y0, y1, n])[:, None]
            peso = 0.5 + 0.5 * np.cos(np.pi * np.clip((xx - 30) / 80, 0, 1))
            s = q.copy()
            for k in range(3):
                s[:, :110, k] = nd.map_coordinates(q[..., k], [filas + (va - filas) * peso, xx], order=1, mode="nearest")
            p = orientar(s, lado)
        for lado, via in enumerate(salidas):
            p = orientar(fundir_borde(orientar(p, lado), perfiles[via] if via else np.tile(nieve, (n, 1))), lado)
        q = np.pad(p, ((SANGRE, SANGRE), (SANGRE, SANGRE), (0, 0)), mode="edge")
        Image.fromarray(np.clip(q, 0, 255).round().astype(np.uint8)).save(destino / f"{nombre}.png")
        print(f"  nevada {nombre}")


def tierra():
    """El camino de tierra de los atajos (57): la recta y el paso de asfalto a tierra, con el
    asfalto a la izquierda. Los bordes se funden con el de la recta de 2 carriles."""
    a = np.asarray(Image.open(ORIGEN / "57_camino_tierra.jpeg").convert("RGB")).astype(float)
    pieza = ~((a[..., 0] > 170) & (a[..., 2] > 170) & (a[..., 1] < 120))
    xs, ys = tramos(pieza[600:700].mean(0) > 0.5), tramos(pieza[:, 400:500].mean(1) > 0.5)
    assert len(xs) == 2 and len(ys) == 1, "No se reconocen las 2 piezas de tierra"
    cortes = []
    for x0, x1 in xs:
        im = Image.fromarray(a[ys[0][0] + 6:ys[0][1] - 6, x0 + 6:x1 - 6].astype(np.uint8))
        cortes.append(igualar_hierba(np.asarray(im.resize((CASILLA, CASILLA), Image.LANCZOS)).astype(float)))
    recta = np.asarray(Image.open(SALIDA / "recta_2.png").convert("RGB")).astype(float)[SANGRE:-SANGRE, SANGRE:-SANGRE]
    asfalto = limpiar_verde(recta[:, 2:6].mean(1))
    camino = limpiar_verde(np.median(cortes[0], axis=1))
    camino[CASILLA // 2:] = camino[:CASILLA // 2][::-1]
    guardar(fundir_todo(cortes[0], {0: camino, 1: camino}), "tierra")
    guardar(fundir_todo(cortes[1], {0: asfalto, 1: camino}), "tierra_paso")


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    a = np.asarray(Image.open(ORIGEN / "19_carretera_piezas.png").convert("RGB")).astype(float)
    pieza = ~((a[..., 0] > 170) & (a[..., 2] > 170) & (a[..., 1] < 120))
    xs = tramos(pieza[300:400].mean(0) > 0.5)
    ys = tramos(pieza[:, 300:400].mean(1) > 0.5)
    assert len(xs) == 4 and len(ys) == 2, "No se reconocen las 4x2 piezas"
    cortes = {}
    for i, nombre in enumerate(PIEZAS):
        (y0, y1), (x0, x1) = ys[i // 4], xs[i % 4]
        # 6 px menos por lado: ahí se mezcla el magenta
        im = Image.fromarray(a[y0 + 6:y1 - 6, x0 + 6:x1 - 6].astype(np.uint8))
        cortes[nombre] = igualar_hierba(np.asarray(im.resize((CASILLA, CASILLA), Image.LANCZOS)).astype(float))

    # Las rectas mandan: se hacen simétricas, sin deformarlas, y dan el perfil
    perfiles, ref = {}, {}
    for via in (2, 4):
        r = cortes[f"recta_{via}"]
        franja = np.median(r[:, 60:-60], axis=1)
        a, _, _, b = puntos_via(franja)
        r = nd.shift(r, (CASILLA / 2 - (a + b) / 2, 0, 0), order=1, mode="nearest")
        r[CASILLA // 2:] = r[:CASILLA // 2][::-1]
        cortes[f"recta_{via}"] = r
        perfil = np.median(r[:, 60:-60], axis=1)
        ref[via] = puntos_via(perfil)
        if via == 4:  # sin raya discontinua: en la unión siempre hay hueco
            perfil[198:224] = perfil[232]
            perfil[CASILLA // 2:] = perfil[:CASILLA // 2][::-1]
        perfiles[via] = limpiar_verde(perfil)

    hierba = hacer_hierba(cortes["recta_2"])
    guardar(hierba, "hierba")
    listas = {}
    for nombre, salidas in PIEZAS.items():
        p = cortes[nombre]
        for lado, via in enumerate(salidas):
            if via and not nombre.startswith("recta"):
                p = orientar(ensanchar(orientar(p, lado), via, ref), lado)
        if nombre == "curva_4":
            p = doblar(listas["recta_4"], hierba)
        listas[nombre] = fundir_todo(p, {i: perfiles[v] for i, v in enumerate(salidas) if v})
        guardar(listas[nombre], nombre)

    # Rotonda: ocupa 3x3 casillas. Sus brazos se cambian por rectas de 2 carriles
    n = CASILLA * 3
    lienzo = np.tile(HIERBA, (n, n, 1)).astype(float)
    recta, c = listas["recta_2"], CASILLA
    vertical = recta.transpose(1, 0, 2)
    for f, k, t in ((0, 0, hierba), (0, 1, vertical), (0, 2, hierba[::-1]), (1, 0, recta), (1, 2, recta),
                    (2, 0, hierba[:, ::-1]), (2, 1, vertical), (2, 2, hierba[::-1, ::-1])):
        lienzo[f * c:f * c + c, k * c:k * c + c] = t
    r = Image.open(ORIGEN / "20_rotonda.png").convert("RGB")
    escala = (VIA[2][1] - VIA[2][0]) * CASILLA / 573 / (1255 - 794.5)
    lado = round(r.width * escala / 2) * 2
    r = igualar_hierba(np.asarray(r.resize((lado, lado), Image.LANCZOS)).astype(float))
    yy, xx = np.abs(np.mgrid[0:lado, 0:lado] - (lado - 1) / 2)
    largo, ancho = np.maximum(xx, yy), np.minimum(xx, yy)
    brazo = np.clip((318 - largo) / 24, 0, 1)
    campo = np.clip((lado / 2 - 8 - largo) / 40, 0, 1)
    k = np.clip((ancho - 106) / 16, 0, 1)
    w = (brazo * (1 - k) + campo * k)[..., None]
    o = (n - lado) // 2
    lienzo[o:o + lado, o:o + lado] = lienzo[o:o + lado, o:o + lado] * (1 - w) + r * w
    guardar(lienzo, "rotonda")
    nevada()
    tierra()


if __name__ == "__main__":
    main()
