"""Fabrique les bruitages de Yonde (app/assets/sounds/*.wav).

Tout (sauf intro.wav, voir make_intro_sound.py) est calculé ici, note par note : aucun son enregistré ni téléchargé, donc
aucune licence à citer. Le timbre imite une lame de bois (marimba) : une
sinusoïde, deux partiels plus aigus qui s'éteignent vite, et une enveloppe qui
décroît. Les notes viennent d'une gamme pentatonique (ré mi sol la si) : deux
sons qui se suivent ne sonnent jamais faux.

Lancer : python scripts/make_sounds.py
Bibliothèque standard seulement.
"""

import math
import struct
import wave
from pathlib import Path

RATE = 44_100
OUT = Path(__file__).resolve().parent.parent / "app" / "assets" / "sounds"

D5, E5, G5, A5, B5, D6, G6 = 587.33, 659.26, 783.99, 880.0, 987.77, 1174.66, 1567.98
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
    # Bouton : très court et doux, on l'entend des centaines de fois.
    "tap": wood(D6, 0.07, 0.5),
    # Un onglet = une note.
    "tab1": wood(D5, 0.16, 0.7),
    "tab2": wood(E5, 0.16, 0.7),
    "tab3": wood(G5, 0.16, 0.7),
    "tab4": wood(A5, 0.16, 0.7),
    # Interrupteur : ça monte = activé, ça descend = coupé.
    "on": mix((0, wood(G5, 0.09, 0.6)), (0.06, wood(D6, 0.14, 0.6))),
    "off": mix((0, wood(D6, 0.09, 0.6)), (0.06, wood(G5, 0.14, 0.6))),
    # Réponse juste, réponse fausse (grave et doux, pas punitif).
    "good": mix((0, wood(G5, 0.14, 0.7)), (0.08, wood(B5, 0.14, 0.7)), (0.16, wood(D6, 0.30, 0.7))),
    "wrong": mix((0, wood(G4, 0.16, 0.8)), (0.12, wood(E4, 0.26, 0.8))),
    # Leçon ou série terminée.
    "win": mix(
        (0, wood(D5, 0.2, 0.6)),
        (0.10, wood(G5, 0.2, 0.6)),
        (0.20, wood(B5, 0.2, 0.6)),
        (0.30, wood(D6, 0.5, 0.6)),
        (0.42, wood(G6, 0.7, 0.5)),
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
