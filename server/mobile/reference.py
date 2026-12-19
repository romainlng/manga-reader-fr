"""Le traitement fait par l'appli autour des modèles, en Python pur.

Chaque fonction ici a sa jumelle en Dart (app/lib/local/…). Le script
d'export s'en sert pour vérifier, sur le PC, que « modèle ONNX + ce
traitement » donne le même résultat que la bibliothèque d'origine
(manga-ocr, transformers). Les tests Dart et Python utilisent les mêmes
exemples.
"""

from __future__ import annotations

import math
import re

# ---------------------------------------------------------------- OCR


def ocr_decode(ids: list[int], vocab: list[str], special: set[int]) -> str:
    """Numéros -> texte : on saute les jetons spéciaux ([CLS], [SEP]…)."""
    return "".join(vocab[i].removeprefix("##") for i in ids if i not in special)


def ocr_postprocess(text: str) -> str:
    """Même nettoyage que manga_ocr.ocr.post_process :
    espaces retirés, « … » -> « ... », suites de points, puis lettres et
    chiffres latins en pleine chasse (A -> Ａ, . -> ．)."""
    text = "".join(text.split())
    text = text.replace("…", "...")
    text = re.sub("[・.]{2,}", lambda m: (m.end() - m.start()) * ".", text)
    return "".join(chr(ord(c) + 0xFEE0) if "!" <= c <= "~" else c for c in text)


# ---------------------------------------------------------------- traduction

_REPEATS = re.compile(r"([…‥・ー～〜!！?？])\1{2,}")
UNK_PENALTY = 10.0


def clean_for_translation(text: str) -> str:
    """Copie de server.translate.clean_for_translation (voir ce fichier)."""
    text = re.sub(r"\s+", "", text)
    return _REPEATS.sub(r"\1\1", text)


def spm_normalize(text: str) -> str:
    """Une petite partie de la normalisation NFKC de SentencePiece, celle qui
    compte pour les bulles : caractères latins pleine chasse -> ASCII
    (！ -> !, ．-> .), espace japonaise -> espace, … -> ..."""
    out = []
    for c in text:
        o = ord(c)
        if 0xFF01 <= o <= 0xFF5E:
            out.append(chr(o - 0xFEE0))
        elif c == "\u3000":
            out.append(" ")
        elif c == "…":
            out.append("...")
        elif c == "‥":
            out.append("..")
        else:
            out.append(c)
    return "".join(out)


def unigram_pieces(text: str, scores: dict[str, float]) -> list[str | None]:
    """Découpage SentencePiece « unigram » (celui d'opus-mt).

    Chaque morceau connu a un score (log-probabilité). Parmi toutes les façons
    de couper le texte en morceaux connus, on garde celle dont la somme des
    scores est la plus haute : c'est l'algorithme de Viterbi (programmation
    dynamique : best[i] = meilleur score pour couper les i premiers caractères).
    Un caractère inconnu devient None (le jeton <unk>), avec une pénalité.
    """
    text = "▁" + spm_normalize(text).strip().replace(" ", "▁")
    n = len(text)
    max_len = max(map(len, scores), default=1)
    unk = min(scores.values(), default=0.0) - UNK_PENALTY
    best = [-math.inf] * (n + 1)
    best[0] = 0.0
    back: list[tuple[int, str | None]] = [(0, None)] * (n + 1)
    for i in range(n):
        if best[i] == -math.inf:
            continue
        found_single = False
        for length in range(1, min(max_len, n - i) + 1):
            piece = text[i:i + length]
            s = scores.get(piece)
            if s is None:
                continue
            found_single |= length == 1
            if best[i] + s > best[i + length]:
                best[i + length] = best[i] + s
                back[i + length] = (i, piece)
        if not found_single and best[i] + unk > best[i + 1]:
            best[i + 1] = best[i] + unk
            back[i + 1] = (i, None)
    pieces: list[str | None] = []
    i = n
    while i > 0:
        start, piece = back[i]
        pieces.append(piece)
        i = start
    pieces.reverse()
    # Comme SentencePiece : des inconnus qui se suivent ne font qu'un <unk>.
    merged: list[str | None] = []
    for p in pieces:
        if p is None and merged and merged[-1] is None:
            continue
        merged.append(p)
    return merged


def marian_encode(text: str, scores: dict[str, float], vocab: dict[str, int],
                  unk_id: int, eos_id: int) -> list[int]:
    """Texte japonais -> numéros pour l'encodeur, terminés par </s>."""
    ids = [vocab.get(p, unk_id) if p is not None else unk_id
           for p in unigram_pieces(text, scores)]
    return ids + [eos_id]


def marian_decode(ids: list[int], tokens: list[str], special: set[int]) -> str:
    """Numéros -> français : « ▁ » marque le début d'un mot (une espace)."""
    text = "".join(tokens[i] for i in ids if i not in special)
    return text.replace("▁", " ").strip()


# ---------------------------------------------------------------- détecteur


def decode_detections(logits, boxes, width: int, height: int, labels: list[str],
                      threshold: float = 0.25) -> list[tuple[float, float, float, float, float, str]]:
    """Sorties brutes de RT-DETR -> cadres (x0, y0, x1, y1, score, classe) en pixels.

    Comme post_process_object_detection de transformers (perte « focale ») :
    score = sigmoïde du logit, pour chaque requête ET chaque classe ; on garde
    ce qui dépasse le seuil. Les cadres sortent en (centre, taille) en
    fractions de l'image : on les remet en coins et en pixels.
    """
    out = []
    for q, row in enumerate(logits):
        cx, cy, w, h = boxes[q]
        for c, logit in enumerate(row):
            score = 1 / (1 + math.exp(-logit))
            if score < threshold:
                continue
            out.append(((cx - w / 2) * width, (cy - h / 2) * height,
                        (cx + w / 2) * width, (cy + h / 2) * height, score, labels[c]))
    return out


# ---------------------------------------------------------------- recherche en faisceau


def banned_tokens(seq: list[int], n: int) -> set[int]:
    """Règle « pas de répétition de n-grammes » (no_repeat_ngram_size) :
    interdit le morceau qui recréerait une suite de n morceaux déjà écrite.
    Avec n = 3 et « ちゅうう » déjà écrit, après « うう » on ne peut plus
    remettre ce qui suivait « うう » la première fois."""
    if n <= 0 or len(seq) + 1 < n:
        return set()
    prefix = tuple(seq[len(seq) - n + 1:]) if n > 1 else ()
    return {seq[i + n - 1] for i in range(len(seq) - n + 1) if tuple(seq[i:i + n - 1]) == prefix}


def beam_search(run, start: int, eos: int, max_len: int, search: dict) -> list[int]:
    """Recherche en faisceau, comme model.generate de transformers.

    run(tokens, pos, beam_idx) lance le pas de décodeur sur les phrases en
    cours (une par élément de tokens) et renvoie, pour chacune, ses TOP
    meilleurs morceaux suivants : (log-probabilités, numéros).

    À chaque pas : chaque phrase propose ses meilleurs morceaux ; on garde
    les 2K meilleures suites (score = somme des log-probabilités) ; celles
    qui finissent (fin de texte) rejoignent les phrases terminées, avec un
    score divisé par longueur ** length_penalty (sinon les phrases courtes
    gagneraient toujours) ; les K meilleures autres continuent.
    num_beams = 1 donne la recherche « gloutonne ». forced_eos (Marian) :
    le dernier morceau permis par max_length est forcément la fin de texte.
    """
    k = int(search.get("num_beams", 1) or 1)
    ngram = int(search.get("no_repeat_ngram_size", 0) or 0)
    lp = float(search.get("length_penalty", 1.0))
    early = search.get("early_stopping", False) is True
    forced_eos = bool(search.get("forced_eos", False))
    limit = min(int(search.get("max_length", max_len + 1) or max_len + 1), max_len + 1)
    beams: list[tuple[list[int], float]] = [([start], 0.0)]
    parents = [0]
    finished: list[tuple[float, list[int]]] = []
    for pos in range(max_len):
        logp, ids = run([seq[-1] for seq, _ in beams], pos, parents)
        new_len = len(beams[0][0]) + 1
        cands = []
        if forced_eos and new_len >= limit:
            # Dernier morceau possible : Marian impose la fin de texte.
            cands = [(score, b, eos) for b, (_, score) in enumerate(beams)]
        for b, (seq, score) in enumerate(beams if not cands else []):
            banned = banned_tokens(seq, ngram)
            for value, token in zip(logp[b], ids[b]):
                if token not in banned and value != -math.inf:
                    cands.append((score + value, b, token))
        cands.sort(key=lambda c: -c[0])
        next_beams, next_parents = [], []
        for rank, (score, b, token) in enumerate(cands[:2 * k]):
            seq = beams[b][0] + [token]
            if token == eos or new_len >= limit:
                if rank < k and not (early and len(finished) >= k):
                    finished.append((score / ((new_len - 1) ** lp), seq))
            elif len(next_beams) < k:
                next_beams.append((seq, score))
                next_parents.append(b)
        finished = sorted(finished, key=lambda f: -f[0])[:k]
        if not next_beams:
            break
        if len(finished) >= k:
            best_possible = next_beams[0][1] / ((new_len - 1) ** lp)
            if early or best_possible <= finished[-1][0]:
                break
        beams, parents = next_beams, next_parents
    best = finished[0][1] if finished else beams[0][0]
    return [t for t in best[1:] if t != eos]
