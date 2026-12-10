"""Genera la música y los efectos originales de la intro (audio/*.wav).
Uso: python herramientas/generar_audio.py   (necesita numpy)
"""
import os, wave
import numpy as np

SR = 22050
AQUI = os.path.dirname(os.path.abspath(__file__))
SALIDA = os.path.join(AQUI, "..", "audio")
rng = np.random.default_rng(7)

NOTA = {"D3": -19, "F3": -16, "G3": -14, "A3": -12, "Bb3": -11, "C4": -9, "D4": -7, "E4": -5,
        "F4": -4, "G4": -2, "A4": 0, "Bb4": 1, "C5": 3, "D5": 5, "E5": 7, "F5": 8,
        "A2": -24, "Bb2": -23, "C3": -21, "G2": -26, "F2": -28}
frec = lambda n: 440 * 2 ** (NOTA[n] / 12)

# Vals lento en re menor: Rem - Sib - Fa - Do - Rem - Solm - La - Rem
ACORDES = [("D3", ["D4", "F4", "A4"]), ("Bb2", ["D4", "F4", "Bb4"]), ("F2", ["C4", "F4", "A4"]),
           ("C3", ["C4", "E4", "G4"]), ("D3", ["D4", "F4", "A4"]), ("G2", ["D4", "G4", "Bb4"]),
           ("A2", ["C4", "E4", "A4"]), ("D3", ["D4", "F4", "A4"])]
MELODIA = [("A4", 0, 2), ("D5", 2, 1), ("F5", 3, 2), ("E5", 5, 1), ("C5", 6, 3),
           ("E5", 9, 1.5), ("D5", 10.5, .5), ("C5", 11, 1), ("D5", 12, 2), ("A4", 14, 1),
           ("Bb4", 15, 1.5), ("A4", 16.5, .5), ("G4", 17, 1), ("A4", 18, 1), ("C5", 19, 1),
           ("E5", 20, 1), ("D5", 21, 3)]
NEGRA = 0.62
BUCLE = len(ACORDES) * 3 * NEGRA


def onda(tipo, f, n):
    t = np.arange(n) / SR
    if tipo == "sine":
        return np.sin(2 * np.pi * f * t)
    fase = (f * t) % 1.0  # triangular
    return 4 * np.abs(fase - 0.5) - 1


def tono(buf, tipo, f, inicio, dur, vol, ataque=0.02):
    n = int((dur + 0.05) * SR)
    i0 = int(inicio * SR)
    t = np.arange(n) / SR
    env = np.where(t < ataque, t / ataque, np.exp(-5 * (t - ataque) / dur))
    s = onda(tipo, f, n) * env * vol
    fin = min(len(buf), i0 + n)
    buf[i0:fin] += s[: fin - i0]


def musica():
    total = int(BUCLE * 2 * SR)
    buf = np.zeros(total)
    for ciclo in range(2):
        t0 = ciclo * BUCLE
        for i, (bajo, notas) in enumerate(ACORDES):
            t = t0 + i * 3 * NEGRA
            tono(buf, "triangle", frec(bajo), t, 3 * NEGRA, 0.16, 0.05)
            for j, k in enumerate([0, 1, 2, 1, 2, 1]):
                tono(buf, "sine", frec(notas[k]), t + j * NEGRA / 2, NEGRA * 1.4, 0.05)
        for n, ini, dur in MELODIA:
            t = t0 + ini * NEGRA
            tono(buf, "triangle", frec(n), t, dur * NEGRA * 1.1, 0.09, 0.04)
            tono(buf, "sine", frec(n) * 2, t, dur * NEGRA * 0.6, 0.015, 0.04)
    # eco
    d = int(0.33 * SR)
    for i in range(d, total):
        buf[i] += 0.25 * buf[i - d]
    # el segundo ciclo ya contiene la cola del primero: es el bucle perfecto
    n = int(BUCLE * SR)
    return buf[n: 2 * n] * 1.6


def ruido_marron(n, k):
    blanco = rng.uniform(-1, 1, n)
    out = np.zeros(n)
    b = 0.0
    for i in range(n):
        b = (1 - k) * b + k * blanco[i]
        out[i] = b
    return out


def olas():
    n = 8 * SR
    r = ruido_marron(n + SR, 0.03) * 3
    # fundido cruzado para que el bucle no tenga corte
    x = np.linspace(0, 1, SR)
    r[:SR] = r[:SR] * x + r[n:n + SR] * (1 - x)
    r = r[:n]
    t = np.arange(n) / SR
    oleaje = 0.55 + 0.45 * np.sin(2 * np.pi * t / 8)  # una ola cada 8 s
    return r * oleaje * 0.5


def trueno():
    n = 4 * SR
    r = ruido_marron(n, 0.015) * 8
    t = np.arange(n) / SR
    env = np.interp(t, [0, .05, .4, .7, 3.8, 4], [0, .9, .4, .6, .01, 0])
    # filtro que se va cerrando: mezcla de ruido cada vez más suavizado
    suave = ruido_marron(n, 0.004) * 20
    mezcla = np.clip(t / 2.5, 0, 1)
    return (r * (1 - mezcla) + suave * mezcla) * env


def guardar(nombre, s):
    s = s / max(1e-9, np.max(np.abs(s))) * 0.85
    datos = (s * 32767).astype(np.int16)
    with wave.open(os.path.join(SALIDA, nombre), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(datos.tobytes())
    print("ok", nombre, round(len(s) / SR, 2), "s")


if __name__ == "__main__":
    os.makedirs(SALIDA, exist_ok=True)
    guardar("musica_intro.wav", musica())
    guardar("olas.wav", olas())
    guardar("trueno.wav", trueno())
