"""Fabrique le son d'ouverture de Yonde (app/assets/sounds/intro.wav).

Une goutte, un souffle discret qui suit le trait du logo, puis une voix de femme
qui dit « yonde » (読んで, « lis ! »). Les bruits sont calculés. La voix est
humaine : le « yon » de 四十二 et le « de » de 留守番電話, dits par la même
personne, raccordés dans le « n ». Elle est baissée de 2,5 demi-tons, avec une
fin plus longue et descendante.

Enregistrements : Tofugu et WaniKani, CC BY-SA 4.0. Le son obtenu est donc sous
la même licence.
https://github.com/tofugu/japanese-vocabulary-pronunciation-audio

Lancer : pip install numpy scipy praat-parselmouth
         python scripts/make_intro_sound.py   (ffmpeg doit être installé)
"""

import subprocess
import urllib.parse
import urllib.request
import wave
from pathlib import Path

import numpy as np
import parselmouth
from parselmouth.praat import call
from scipy.signal import butter, sosfilt, sosfiltfilt

SOURCE = "https://raw.githubusercontent.com/tofugu/japanese-vocabulary-pronunciation-audio/master/lib/ogg/"
OUT = Path(__file__).resolve().parent.parent / "app" / "assets" / "sounds" / "intro.wav"
RATE = 48_000  # pour le calcul
OUT_RATE = 44_100  # comme les autres bruitages
LENGTH = 1.95
VOICE_AT = 0.906  # la grande forme du logo se ferme (lib/ui/intro.dart)


def recording(word: str) -> np.ndarray:
    with urllib.request.urlopen(SOURCE + urllib.parse.quote(word + ".ogg")) as r:
        ogg = r.read()
    pcm = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", "-", "-ac", "1", "-ar", str(RATE), "-f", "s16le", "-"],
        input=ogg, capture_output=True, check=True,
    ).stdout
    return np.frombuffer(pcm, "<i2") / 32768


def rms(x: np.ndarray) -> float:
    return float(np.sqrt((x**2).mean()))


def cut(x: np.ndarray, start: float, end: float) -> np.ndarray:
    return x[int(start * RATE) : int(end * RATE)]


def burst(x: np.ndarray, start: float, end: float) -> float:
    """L'instant où une consonne éclate : la plus forte montée des aigus."""
    sharp = np.diff(x, 2)
    energy = [(sharp[i : i + 240] ** 2).mean() for i in range(int(start * RATE), int(end * RATE), 48)]
    level = np.log(np.array(energy) + 1e-12)
    return start + (np.argmax(level[5:] - level[:-5]) + 5) * 48 / RATE


def splice() -> tuple[np.ndarray, float]:
    """« yon » + « de », et l'instant du raccord."""
    a, b = recording("四十二【よんじゅうに】"), recording("留守番電話【るすばんでんわ】")
    yon = cut(a, 0.06, burst(a, 0.33, 0.43) - 0.012)
    at = burst(b, 0.85, 0.96)
    de = cut(b, at - 0.030, at + 0.165)
    de = de * rms(yon[-1440:]) / rms(de[:1000])
    # Fondu de 15 ms, là où les deux ondes sont en phase.
    n = 720
    shift = max(range(400), key=lambda s: np.corrcoef(yon[-n - s : len(yon) - s], de[:n])[0, 1])
    yon = yon[: len(yon) - shift]
    w = np.linspace(0, 1, n)
    return np.concatenate([yon[:-n], yon[-n:] * (1 - w) + de[:n] * w, de[n:]]), (len(yon) - n) / RATE


def voice() -> np.ndarray:
    x, joint = splice()
    sound = parselmouth.Sound(x, RATE)
    end = sound.duration
    manip = call(sound, "To Manipulation", 0.005, 140, 400)
    tier = call(manip, "Extract pitch tier")
    count = call(tier, "Get number of points")
    points = [
        (call(tier, "Get time from index", i + 1), call(tier, "Get value at index", i + 1)) for i in range(count)
    ]
    # Hauteur : 2,5 demi-tons plus bas, et « de » qui descend (accent de よんで).
    top = max(hz for t, hz in points if t < joint)
    start = joint - 0.02
    at_joint = min(points, key=lambda p: abs(p[0] - start))[1]
    pitch = call("Create PitchTier", "hauteur", 0, end)
    for t, hz in points:
        if t > start:
            hz = at_joint * (0.66 * top / at_joint) ** min(1, ((t - start) / (end - start - 0.04)) ** 0.8)
        call(pitch, "Add point", t, hz * 2 ** (-2.5 / 12))
    call([manip, pitch], "Replace pitch tier")
    # Durée : la voyelle finale tenue 1,75 fois plus longtemps.
    pace = call("Create DurationTier", "duree", 0, end)
    for t, stretch in [(0, 1.12), (joint + 0.02, 1.12), (joint + 0.06, 1), (joint + 0.09, 1.75), (end, 1.75)]:
        call(pace, "Add point", t, stretch)
    call([manip, pace], "Replace duration tier")
    y = call(manip, "Get resynthesis (overlap-add)").values[0]
    fade = int(0.09 * RATE)
    y[-fade:] *= np.cos(np.linspace(0, np.pi / 2, fade)) ** 1.5
    y[:480] *= np.linspace(0, 1, 480)
    y = sosfilt(butter(2, 110, "high", fs=RATE, output="sos"), y)
    y[-2880:] *= np.linspace(1, 0, 2880)
    return y * 0.17 / rms(y[np.abs(y) > 0.05 * np.abs(y).max()])


def clock(seconds: float) -> np.ndarray:
    return np.arange(int(seconds * RATE)) / RATE


def drop(freq: float, seconds: float) -> np.ndarray:
    """Une goutte : une note courte qui monte."""
    t = clock(seconds)
    phase = 2 * np.pi * np.cumsum(freq * (1 + 0.55 * (1 - np.exp(-t * 30)))) / RATE
    x = np.sin(phase) * np.exp(-t * 24) * np.minimum(1, t / 0.003)
    x[-960:] *= np.linspace(1, 0, 960)
    return x


def brush(seconds: float) -> np.ndarray:
    """Un souffle dont la couleur monte puis redescend, comme un pinceau."""
    t = clock(seconds)
    noise = np.random.default_rng(4).normal(size=len(t))
    colour = 1 + 2.4 * np.sin(np.pi * t / seconds) ** 1.2
    out = np.zeros(len(t))
    for i, f in enumerate([500, 800, 1250, 1900, 2800]):
        band = sosfiltfilt(butter(2, [f * 0.75, f * 1.3], "band", fs=RATE, output="sos"), noise)
        out += band / band.std() * np.exp(-(((i - colour) / 0.8) ** 2))
    return out * np.sin(np.pi * t / seconds) ** 1.5


def place(events: list[tuple[float, float, np.ndarray]]) -> np.ndarray:
    out = np.zeros(int(LENGTH * RATE))
    for start, gain, x in events:
        i = int(start * RATE)
        x = x[: len(out) - i]
        out[i : i + len(x)] += gain * x
    return out


def room(x: np.ndarray, amount: float) -> np.ndarray:
    """Un peu de pièce autour du son (écho seul)."""
    t = clock(0.9)
    h = np.convolve(np.random.default_rng(2).normal(size=len(t)) * np.exp(-t * 7), np.ones(6) / 6, "same")
    h /= np.sqrt((h**2).sum())
    n = len(x) + len(h)
    return amount * np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(h, n), n)[: len(x)]


def main() -> None:
    effects = place([(0.02, 0.20, drop(520, 0.22)), (0.12, 0.035, brush(0.80)), (1.20, 0.07, drop(1040, 0.2))])
    said = place([(VOICE_AT, 1, voice())])
    x = effects + room(effects, 0.12) + said + 0.6 * room(said, 0.10)
    fade = int(0.25 * RATE)
    x[-fade:] *= np.linspace(1, 0, fade)
    x = np.interp(np.arange(0, LENGTH, 1 / OUT_RATE), np.arange(len(x)) / RATE, sosfiltfilt(
        butter(6, 19_000, fs=RATE, output="sos"), x))
    x *= 0.8 / np.abs(x).max()
    with wave.open(str(OUT), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(OUT_RATE)
        f.writeframes((x * 32767).astype("<i2").tobytes())
    print(f"{OUT.name} : {LENGTH} s, {OUT.stat().st_size // 1000} ko")


if __name__ == "__main__":
    main()
