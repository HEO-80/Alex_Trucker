"""Alex, el mismo a pie, empujando y sentado en el toro. Lo usan traspaletas.py y toro.py.

Mira a +X y Z es arriba. `g` es el grupo donde va cada pieza y `X`, lo que se echa hacia delante a
cada altura.
"""
import math


def lofteado(t, nombre, donde, mat, cortes, desde=0.0, hasta=360.0, y=0.0, n=20, cuadrado=2.6):
    """Un cuerpo por cortes (alto, x, radio en x, radio en y). Con `desde` y `hasta`, abierto por delante."""
    def h(bm):
        entero = hasta - desde >= 360
        angulos = [math.radians(desde + (hasta - desde) * k / (n if entero else n - 1)) for k in range(n)]
        filas = []
        for z, x, rx, ry in cortes:
            f = []
            for a in angulos:
                c, s = math.cos(a), math.sin(a)
                r = (abs(c) ** cuadrado + abs(s) ** cuadrado) ** (-1 / cuadrado)
                f.append(bm.verts.new((x + rx * r * c, y + ry * r * s, z)))
            filas.append(f)
        for a, b in zip(filas, filas[1:]):
            for i in range(n if entero else n - 1):
                j = (i + 1) % n
                bm.faces.new((a[i], a[j], b[j], b[i]))
        if entero:
            bm.faces.new(filas[0]); bm.faces.new(filas[-1])
    o = t.pon(nombre, donde, mat, t.malla(h), 0, True)
    if hasta - desde < 360:
        g = o.modifiers.new("grueso", "SOLIDIFY")
        g.thickness, g.offset = 1.6, 0
    return o


def tronco(t, g, X, z):
    """La cadera, la camiseta y el chaleco. `z`: lo que sube o baja respecto a estar de pie, quieto."""
    lofteado(t, "cadera", g, "vaquero", [(41 + z, 0, 6.2, 10.6), (49 + z, 0, 7.2, 11.2)])
    lofteado(t, "camiseta", g, "amarillo", [(46 + z, X(46), 7.3, 10.8), (58 + z, X(58), 7.4, 11), (72 + z, X(72), 7.2, 11.4), (79 + z, X(79), 5, 7), (81 + z, X(81), 4, 5)])
    lofteado(t, "chaleco", g, "tela", [(45 + z, X(46), 8.5, 12.4), (58 + z, X(58), 8.7, 12.4), (71 + z, X(71), 8.6, 12.6), (77 + z, X(77), 6.6, 9.4), (80 + z, X(80), 5.4, 6.8)], 21, 339, n=30)
    lofteado(t, "cuello", g, "tela", [(77.5 + z, X(78), 5.8, 7.2), (82.5 + z, X(82) - 0.6, 6.2, 7.6)], 38, 322, n=20)
    for s in (-1, 1):
        t.prisma("solapa", g, "tela", [(8.0 + X(68), 66 + z), (8.0 + X(68), 69 + z), (9.5 + X(68), 69 + z), (9.5 + X(68), 66 + z)], s * 7.4 - 2.2, s * 7.4 + 2.2, 0.3)


def cabeza(t, g, h):
    """Algo grande y con la barbilla recogida. `h`: su centro."""
    from mathutils import Vector as V
    cara = lofteado(t, "cara", g, "cara", [(h.z - 12.6, h.x + 1.8, 4.4, 4.6), (h.z - 10.4, h.x + 1.0, 7.0, 7.0), (h.z - 5, h.x + 0.4, 8.7, 8.9), (h.z, h.x, 9.0, 9.5), (h.z + 8, h.x, 9.0, 9.5)], n=24, cuadrado=2.2)
    # La barba de unos días: la mandíbula, un tono más oscura
    barba = lofteado(t, "barba", g, "barba", [(h.z - 12.9, h.x + 1.8, 4.5, 4.7), (h.z - 10.5, h.x + 1.1, 7.3, 7.3), (h.z - 7.4, h.x + 0.8, 8.3, 8.6), (h.z - 6.0, h.x + 0.5, 8.75, 9.0)], n=24, cuadrado=2.2)
    nariz = t.bola("nariz", g, "cara", h + V((9.0, 0, -2.8)), (1.6, 1.2, 1.8))
    boca = t.caja("boca", g, "boca", (h.x + 8.4, h.x + 9.3), (-2.6, 2.6), (h.z - 8.3, h.z - 7.5))
    for o in (barba, nariz, boca):
        o.color = cara.color  # la misma pieza: sin línea alrededor
    for s in (-1, 1):
        blanco = t.bola("blanco", g, "blanco", h + V((8.0, s * 3.9, 0.7)), (1.2, 2.1, 1.9))
        ojo = t.bola("ojo", g, "ojos", h + V((8.9, s * 3.6, 0.6)), (0.8, 1.2, 1.7))
        blanco.color = ojo.color = cara.color
        t.prisma("ceja", g, "pelo", [(h.x + 8.0, h.z + 3.2), (h.x + 8.0, h.z + 4.6), (h.x + 9.8, h.z + 4.6), (h.x + 9.8, h.z + 3.2)], s * 4.1 - 2.5, s * 4.1 + 2.5, 0.2).color = cara.color
        t.bola("oreja", g, "cara", h + V((-0.4, s * 10.0, -1.6)), (2.3, 1.7, 3.0))
        t.tubo("patilla", g, "pelo", [h + V((2.8, s * 9.2, 6)), h + V((3.2, s * 9.4, -3.0))], 1.7, 0.6).color = cara.color
        for x, y, zz, r1 in ((-3.8, 11.0, -3.8, 2.0), (-6.4, 9.8, -5.4, 2.4), (-9.2, 5.6, -6.6, 2.6)):
            t.tubo("mechon", g, "pelo", [h + V((x + 1.0, s * (y - 2.4), 2)), h + V((x - 0.8, s * y, zz))], r1 + 0.8, 0.4)
    lofteado(t, "pelo", g, "pelo", [(h.z - 5.4, h.x - 1.6, 7.8, 8.2), (h.z - 2, h.x - 1.2, 9.6, 9.9), (h.z + 8, h.x - 0.4, 10.1, 10.2)], 100, 260, n=22, cuadrado=2.2)
    t.tubo("mechon", g, "pelo", [h + V((-8.6, 0, 1)), h + V((-10.2, 0, -6.9))], 3.2, 0.5)
    for y, x in ((-6.0, 7.6), (-1.6, 9.0), (3.4, 8.8)):
        t.tubo("flequillo", g, "pelo", [h + V((x - 1.0, y, 8.6)), h + V((x + 0.4, y + 1.6, 4.9))], 2.2, 0.4)
    # La gorra, lisa, con la visera
    def copa(bm):
        import bmesh
        bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=18, radius=1)
        for v in bm.verts:
            c = max(v.co.z, 0)
            ancho = 1.0 + 0.07 * math.sin(math.pi * min(1.0, c * 1.4))  # alta por los lados, no una bola
            v.co = V((v.co.x * 10.8 * ancho, v.co.y * 10.8 * ancho, (1 - (1 - c) ** 1.35) * 10.6)) + h + V((-0.4, 0, 7.0))
    gorra = t.pon("gorra", g, "gorra", t.malla(copa), 0, True)
    lofteado(t, "banda", g, "gorra", [(h.z + 5.2, h.x - 0.4, 10.6, 10.6), (h.z + 8.0, h.x - 0.4, 10.9, 10.9)], n=28, cuadrado=2.0).color = gorra.color
    t.bola("boton", g, "gorra", h + V((-0.4, 0, 17.5)), (1.5, 1.5, 0.9))
    t.bola("hueco", g, "pelo", h + V((-10.4, 0, 8.6)), (1.2, 3.9, 2.4))  # donde se ajusta, por detrás
    def visera(bm):
        borde = [(9.0 * math.cos(a), 9.6 * math.sin(a)) for a in [math.radians(k) for k in range(-68, 69, 17)]]
        fuera = [(8.6 + 9.6 * math.cos(a), 9.4 * math.sin(a)) for a in [math.radians(k) for k in range(80, -81, -16)]]
        pts = borde + fuera
        cae = lambda x, y: 8.4 - 0.022 * y * y - 0.05 * max(0, x - 9)
        a = [bm.verts.new((h.x + x, y, h.z + cae(x, y) - 1.2)) for x, y in pts]
        b = [bm.verts.new((h.x + x, y, h.z + cae(x, y))) for x, y in pts]
        bm.faces.new(a); bm.faces.new(b)
        for i in range(len(pts)):
            j = (i + 1) % len(pts)
            bm.faces.new((a[i], a[j], b[j], b[i]))
    t.pon("visera", g, "gorra", t.malla(visera), 0, True)


def brazo(t, g, hombro, codo, mano, cerrada):
    """Con la manga amarilla. `cerrada`: la mano agarra justo ahí."""
    from mathutils import Vector as V
    manga = t.bola("hombro", g, "amarillo", hombro, (4.4, 4.0, 4.4))
    t.tubo("manga", g, "amarillo", [hombro, hombro + (codo - hombro) * 0.72], 4.3, 4.9).color = manga.color
    b = t.tubo("brazo", g, "cara", [hombro + (codo - hombro) * 0.5, codo, mano], 3.1)
    t.bola("mano", g, "cara", mano + (V((0, 0, 0)) if cerrada else (mano - codo).normalized() * 1.5), (3.3, 2.9, 3.9)).color = b.color


def bota(t, g, b, pie):
    """La bota y su suela, girada con el pie. `b`: el tobillo."""
    co, se = math.cos(pie), math.sin(pie)
    G = lambda x, z: (b.x + x * co - z * se, b.z + x * se + z * co)
    t.prisma("suela", g, "pelo", [G(-6, -8), G(-6, -6), G(12.4, -6), G(12.4, -8)], b.y - 5.0, b.y + 5.0, 0.6)
    t.prisma("bota", g, "bota", [G(-5.5, -6), G(-5.5, 3), G(4.5, 3), G(6.5, -0.5), G(11.5, -2.4), G(12, -6)], b.y - 4.5, b.y + 4.5, 1.7)
