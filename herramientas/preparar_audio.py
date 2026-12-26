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
    "puntos": ("koiroylers-get-coin-351945.mp3", 0, 1.6),
}
BUCLES = {
    "motor_camion": ("spinopel-vintage-truck-driving-626427.mp3", 0.2, 3.7),
    "motor_toro": ("freesound_community-forklift-62407.mp3", 14.5, 20.0),
    "marcha_atras": ("pwlpl-truck-reversing-beep-sound-effect-359231.mp3", 0.0, None),
}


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
        (SALIDA / f"{nombre}.mp3").write_bytes((RAIZ / "music" / archivo).read_bytes())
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


if __name__ == "__main__":
    main()
