"""Prepara la música y los sonidos: de music/ y sounds/ a assets/audio/.

Necesita ffmpeg y numpy. Para cambiar una canción o un sonido, cambia su
archivo en estas listas y ejecuta: python herramientas/preparar_audio.py
Los originales no se tocan.
"""
import subprocess
from pathlib import Path

import numpy as np

RAIZ = Path(__file__).resolve().parent.parent
SALIDA = RAIZ / "assets" / "audio"
HZ = 44100

MUSICA = {
    "musica_menu": "bombinsound-retro-funky-groove-lightwight-funk-622862.mp3",
    "musica_almacen": "game music/zec53-energetic-quirky-positive-comedy-loop-2-30-sec-619871.mp3",
    "musica_carretera": "road truck music/nickpanek-neo-rockabilly-instrumental-for-barroom-vibes-237433.mp3",
    "musica_persecucion": "police persecution music/alex-morgan-cartoon-bouncy-chase-antics-578472.mp3",
}
# nombre: (archivo, segundo inicial, segundo final o None)
SONIDOS = {
    "claxon": ("audley_fergine-truck-horn-2-280800.mp3", 0, None),
    "arranque": ("freesound_community-truck-starting-83415.mp3", 0, 5.5),
    "frenazo": ("floraphonic-rubber-tire-screech-12-202584.mp3", 0.08, None),
    "frenada": ("floraphonic-rubber-tire-screech-7-202580.mp3", 0.05, None),
    "cajas_accidente": ("freesound_community-box-of-stuff-fallswav-14524.mp3", 0.3, None),
    "cajas_rotas": ("freesound_community-box-crash-106687.mp3", 0.3, 1.6),
    "palet_suelto": ("oxidvideos-dropping-cardboard-box-453026.mp3", 0.4, 1.2),
    "palet_colocado": ("liecio-bonus-points-190035.mp3", 0, None),
    "pitido": ("pwlpl-truck-reversing-beep-sound-effect-359231.mp3", 0.57, 0.86),
    "puntos": ("koiroylers-get-coin-351945.mp3", 0, 1.6),
}
BUCLES = {
    "sirena": ("11325622-police-siren-sound-effect-240674.mp3", 0.0, 6.0),
    "motor_camion": ("spinopel-vintage-truck-driving-626427.mp3", 0.2, 3.7),
    "motor_toro": ("freesound_community-forklift-62407.mp3", 14.5, 20.0),
    "marcha_atras": ("pwlpl-truck-reversing-beep-sound-effect-359231.mp3", 0.0, None),
}


def timbre():
    """El timbre del móvil: se hace aquí, porque no hay ningún archivo en sounds/."""
    t = np.arange(int(HZ * 1.5)) / HZ
    x = np.zeros_like(t, np.float32)
    for i in range(8):
        for f in ((1318, 1568) if i % 2 else (1046, 1318)):
            m = (t >= i * 0.1) & (t < i * 0.1 + 0.09)
            x[m] += 0.12 * np.sign(np.sin(2 * np.pi * f * t[m])) * np.exp(-(t[m] - i * 0.1) * 12)
    return x


def record():
    """La fanfarria del récord en el reto de la torre. También hecha aquí."""
    t = np.arange(int(HZ * 1.5)) / HZ
    x = np.zeros_like(t, np.float32)
    for i, (f, a, dur) in enumerate(((523, 0, .13), (659, .12, .13), (784, .24, .13), (1046, .36, 1.1), (784, .36, 1.1), (659, .36, 1.1))):
        m = (t >= a) & (t < a + dur)
        x[m] += 0.1 * np.sign(np.sin(2 * np.pi * f * t[m])) * np.exp(-(t[m] - a) * 3)
    return x


def liquido():
    """El líquido por las tuberías: burbujas al azar, siempre las mismas."""
    azar = np.random.default_rng(4)
    n = int(HZ * 2)
    x = np.zeros(n, np.float32)
    for _ in range(46):
        a, dur, f = azar.integers(0, n), azar.uniform(0.04, 0.1), azar.uniform(260, 620)
        t = np.arange(int(dur * HZ)) / HZ
        b = np.sin(2 * np.pi * (f * t + f * 4 * t * t)) * np.sin(np.pi * t / dur) ** 2
        x[(a + np.arange(len(b))) % n] += b * azar.uniform(0.3, 1)
    return x


def leer(archivo, desde, hasta):
    crudo = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(RAIZ / "sounds" / archivo), "-ac", "1", "-ar", str(HZ), "-f", "f32le", "-"],
        capture_output=True, check=True).stdout
    x = np.frombuffer(crudo, np.float32).copy()
    return x[int(desde * HZ):int(hasta * HZ) if hasta else None]


def igualar(x, nivel=0.14):
    """Todos a un volumen parecido, midiendo su parte fuerte y sin saturar."""
    n = HZ // 20
    trozos = np.sqrt((x[:len(x) // n * n].reshape(-1, n) ** 2).mean(1))
    x = x * nivel / np.percentile(trozos, 90)
    return x * min(1.0, 0.95 / np.abs(x).max())


def escribir(x, nombre, ext):
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(HZ), "-ac", "1", "-i", "-", "-q:a", "4", str(SALIDA / f"{nombre}.{ext}")],
        input=x.astype(np.float32).tobytes(), check=True)
    print(f"  {nombre}.{ext}  {len(x) / HZ:.1f} s")


def main():
    for nombre, archivo in MUSICA.items():
        # A 112 kb/s: los originales van a 256 y son lo que más pesa en la web
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(RAIZ / "music" / archivo), "-map", "0:a", "-map_metadata", "-1", "-b:a", "112k", str(SALIDA / f"{nombre}.mp3")], check=True)
        print(f"  {nombre}.mp3")
    for nombre, (archivo, a, b) in SONIDOS.items():
        x = igualar(leer(archivo, a, b))
        n = int(0.08 * HZ)  # final suave, por si está recortado
        x[-n:] *= np.linspace(1, 0, n)
        escribir(x, nombre, "mp3")
    for nombre, (archivo, a, b) in BUCLES.items():
        x = igualar(leer(archivo, a, b))
        if nombre != "marcha_atras":  # el final se funde con el principio
            n = int(0.4 * HZ)
            t = np.linspace(0, np.pi / 2, n)
            x[:n] = x[:n] * np.sin(t) + x[-n:] * np.cos(t)
            x = x[:-n]
        escribir(x, nombre, "ogg")  # ogg: sin el hueco que mete el mp3

    escribir(igualar(timbre()), "timbre", "ogg")
    escribir(igualar(record()), "record", "ogg")
    escribir(igualar(liquido()), "liquido", "ogg")


if __name__ == "__main__":
    main()
