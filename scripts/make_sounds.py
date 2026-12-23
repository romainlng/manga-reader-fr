"""Fabrique les bruitages de Yonde (app/assets/sounds/*.wav).

Tout (sauf intro.wav, voir make_intro_sound.py) est calculé ici, note par note : aucun son enregistré ni téléchargé, donc
aucune licence à citer. Le timbre imite une lame de bois (marimba) : une
sinusoïde, deux partiels plus aigus qui s'éteignent vite, et une enveloppe qui
décroît. D'autres gestes ont leur timbre : corde pincée (koto) pour ce qu'on
apprend, clochette pour un kanji écrit, souffle de pinceau pour un trait,
claquoirs pour lancer un Randori. Les notes viennent d'une gamme pentatonique (ré mi sol la si) : deux
sons qui se suivent ne sonnent jamais faux.

Lancer : python scripts/make_sounds.py
Bibliothèque standard seulement.
"""

import math
import random
import struct
import wave
from pathlib import Path

RATE = 44_100
OUT = Path(__file__).resolve().parent.parent / "app" / "assets" / "sounds"

D5, E5, G5, A5, B5, D6, G6 = 587.33, 659.26, 783.99, 880.0, 987.77, 1174.66, 1567.98
E6, A6, B6 = 1318.51, 1760.0, 1975.53
G4, E4 = 392.0, 329.63


def wood(freq: float, seconds: float, gain: float = 1.0) -> list[float]:
    """Une lame de bois frappée : attaque de 2 ms puis extinction."""
    n = int(seconds * RATE)
    out = []
    for i in range(n):
        t = i / RATE
        attack = min(1.0, t / 0.002)
        # Fondu final : le son finit exactement à zéro (sinon on entend un clic).
        tail = min(1.0, (n - i) / (0.012 * RATE))
        body = math.sin(2 * math.pi * freq * t) * math.exp(-t * 5 / seconds)
        knock = 0.28 * math.sin(2 * math.pi * 3.9 * freq * t) * math.exp(-t * 70)
        shine = 0.10 * math.sin(2 * math.pi * 2 * freq * t) * math.exp(-t * 25)
        out.append(gain * attack * tail * (body + knock + shine))
    return out


def pluck(freq: float, seconds: float, gain: float = 1.0) -> list[float]:
    """Une corde pincée (Karplus-Strong) : un grain de bruit qui tourne en
    boucle dans une ligne à retard, adouci à chaque tour."""
    rng = random.Random(round(freq))  # le même fichier à chaque lancement
    line = [rng.uniform(-1, 1) for _ in range(round(RATE / freq))]
    line = [(a + b) / 2 for a, b in zip(line, line[1:] + line[:1])]  # attaque moins dure
    n = int(seconds * RATE)
    out = []
    for i in range(n):
        k = i % len(line)
        out.append(gain * min(1.0, (n - i) / (0.05 * RATE)) * line[k])
        line[k] = 0.996 * (line[k] + line[(k + 1) % len(line)]) / 2
    return out


def bell(freq: float, seconds: float, gain: float = 1.0) -> list[float]:
    """Une clochette : des partiels qui ne sont pas des multiples exacts."""
    n = int(seconds * RATE)
    partials = [(1.0, 0.6, 4), (2.76, 0.25, 7), (5.4, 0.12, 12)]
    return [
        gain
        * min(1.0, i / (0.003 * RATE), (n - i) / (0.03 * RATE))
        * sum(a * math.sin(2 * math.pi * freq * m * i / RATE) * math.exp(-i / RATE * d / seconds) for m, a, d in partials)
        for i in range(n)
    ]


def brush(seconds: float, gain: float, softness: float) -> list[float]:
    """Un pinceau sur le papier : du bruit filtré, qui enfle puis s'efface.
    softness (0 à 1) : plus il est grand, plus le son est sourd."""
    rng = random.Random(7)
    n = int(seconds * RATE)
    out, low = [], 0.0
    for i in range(n):
        low = softness * low + (1 - softness) * rng.uniform(-1, 1)
        out.append(gain * low * math.sin(math.pi * i / n) ** 2)
    return out


def good(*freqs: float) -> list[float]:
    """Réponse juste : trois lames qui montent."""
    return mix(*((0.08 * i, wood(f, 0.30 if i == 2 else 0.14, 0.7)) for i, f in enumerate(freqs)))


def mix(*notes: tuple[float, list[float]]) -> list[float]:
    """Superpose des sons : (début en secondes, son)."""
    length = max(int(start * RATE) + len(s) for start, s in notes)
    out = [0.0] * length
    for start, s in notes:
        offset = int(start * RATE)
        for i, v in enumerate(s):
            out[offset + i] += v
    return out


SOUNDS = {
    # Bouton : à peine un effleurement, on l'entend des centaines de fois.
    "tap": wood(G5, 0.045, 0.2),
    # Un onglet = une note.
    "tab1": wood(D5, 0.16, 0.7),
    "tab2": wood(E5, 0.16, 0.7),
    "tab3": wood(G5, 0.16, 0.7),
    "tab4": wood(A5, 0.16, 0.7),
    # Interrupteur : ça monte = activé, ça descend = coupé.
    "on": mix((0, wood(G5, 0.09, 0.6)), (0.06, wood(D6, 0.14, 0.6))),
    "off": mix((0, wood(D6, 0.09, 0.6)), (0.06, wood(G5, 0.14, 0.6))),
    # Réponse juste, réponse fausse (grave et doux, pas punitif).
    # Les bonnes réponses d'affilée montent la gamme, de good à good5.
    "good": good(G5, B5, D6),
    "good2": good(A5, B5, E6),
    "good3": good(B5, D6, G6),
    "good4": good(D6, E6, A6),
    "good5": good(D6, G6, B6),
    "wrong": mix((0, wood(G4, 0.16, 0.8)), (0.12, wood(E4, 0.26, 0.8))),
    # Un trait bien tracé, puis le kanji entier.
    "stroke": brush(0.11, 0.5, 0.75),
    "kanji": mix((0, bell(D6, 0.9, 0.5)), (0, pluck(D5, 0.7, 0.45)), (0.09, bell(A6, 0.8, 0.3))),
    # La carte se retourne.
    "flip": mix((0, brush(0.16, 0.9, 0.85)), (0.09, wood(E5, 0.08, 0.25))),
    # Un mot appris : la corde monte, la clochette répond.
    "learned": mix((0, pluck(G4, 0.5, 0.6)), (0.09, pluck(D5, 0.5, 0.6)), (0.18, pluck(G5, 0.7, 0.6)), (0.30, bell(D6, 0.7, 0.3))),
    # Début d'un Randori : deux coups de claquoirs (hyoshigi).
    "start": mix((0, wood(B5, 0.07, 0.6)), (0.17, wood(B5, 0.10, 0.65)), (0.17, wood(E5, 0.12, 0.3))),
    # Série terminée, en trois variantes.
    "win": mix(
        (0, wood(D5, 0.2, 0.6)),
        (0.10, wood(G5, 0.2, 0.6)),
        (0.20, wood(B5, 0.2, 0.6)),
        (0.30, wood(D6, 0.5, 0.6)),
        (0.42, wood(G6, 0.7, 0.5)),
    ),
    "win2": mix(
        (0, wood(G5, 0.2, 0.6)),
        (0.10, wood(E5, 0.2, 0.6)),
        (0.20, wood(G5, 0.2, 0.6)),
        (0.30, wood(A5, 0.2, 0.6)),
        (0.42, wood(D6, 0.8, 0.5)),
        (0.42, wood(G5, 0.8, 0.35)),
    ),
    "win3": mix(
        (0, pluck(D5, 0.5, 0.6)),
        (0.12, pluck(A5, 0.5, 0.6)),
        (0.24, pluck(B5, 0.5, 0.6)),
        (0.36, wood(D6, 0.8, 0.5)),
        (0.36, bell(G6, 0.9, 0.3)),
    ),
    # Leçon terminée : un petit arpège de koto, puis un accord.
    "lesson": mix(
        (0, pluck(G4, 0.6, 0.5)),
        (0.11, pluck(B5 / 2, 0.6, 0.5)),
        (0.22, pluck(D5, 0.6, 0.5)),
        (0.33, pluck(G5, 0.6, 0.5)),
        (0.52, pluck(G4, 1.3, 0.4)),
        (0.52, pluck(D5, 1.3, 0.4)),
        (0.52, pluck(B5, 1.3, 0.4)),
        (0.60, bell(D6, 1.2, 0.35)),
    ),
    # Série prolongée : trois marches qui montent, puis un accord.
    "streak": mix(
        (0, wood(D5, 0.25, 0.5)),
        (0.13, wood(G5, 0.25, 0.5)),
        (0.26, wood(B5, 0.25, 0.5)),
        (0.44, wood(G5, 0.9, 0.35)),
        (0.44, wood(B5, 0.9, 0.35)),
        (0.44, wood(D6, 1.1, 0.4)),
    ),
    # Nouveau badge : la petite musique de victoire (2,5 s), avec une basse.
    "badge": mix(
        (0.00, wood(G5, 0.18, 0.45)),
        (0.12, wood(G5, 0.18, 0.45)),
        (0.24, wood(G5, 0.18, 0.45)),
        (0.36, wood(B5, 0.45, 0.45)),
        (0.36, wood(G4, 0.5, 0.35)),
        (0.62, wood(A5, 0.2, 0.45)),
        (0.76, wood(B5, 0.2, 0.45)),
        (0.90, wood(D6, 0.5, 0.45)),
        (0.90, wood(D5, 0.5, 0.35)),
        (1.22, wood(G5, 1.3, 0.3)),
        (1.22, wood(B5, 1.3, 0.3)),
        (1.22, wood(D6, 1.3, 0.3)),
        (1.34, wood(G6, 1.2, 0.3)),
    ),
}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, samples in SOUNDS.items():
        with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            data = [int(max(-1.0, min(1.0, s * 0.8)) * 32767) for s in samples]
            w.writeframes(struct.pack(f"<{len(data)}h", *data))
        print(f"{name}.wav : {len(samples) / RATE * 1000:.0f} ms")


if __name__ == "__main__":
    main()
