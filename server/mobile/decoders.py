"""Les modèles découpés pour ONNX Runtime sur le téléphone.

Pourquoi découper ? Un modèle « encodeur-décodeur » (manga-ocr, opus-mt)
écrit sa réponse un morceau à la fois : à chaque pas, le décodeur relit
l'image (ou la phrase japonaise) et tout ce qu'il a déjà écrit, puis choisit
le morceau suivant. Sur le PC, la bibliothèque transformers gère cette boucle
(model.generate). Sur le téléphone, c'est l'appli qui la fait tourner ; il
lui faut donc deux graphes ONNX :

1. l'ENCODEUR, lancé une seule fois : image (ou phrase) -> vecteurs. On en
   tire aussitôt, pour chaque couche du décodeur, les clés K et valeurs V de
   l'attention croisée (« cross_k », « cross_v ») : elles ne changent plus
   pendant toute la génération ;
2. le PAS DE DÉCODEUR, lancé une fois par morceau écrit : dernier morceau +
   sa position + mémoire -> les morceaux suivants les plus probables (avec
   leur log-probabilité) + mémoire mise à jour.

Recherche en faisceau (« beam search »), comme model.generate : au lieu de
garder à chaque pas LE morceau le plus probable, on garde les K meilleures
phrases en cours (K = 4 pour manga-ocr). Le pas de décodeur traite donc K
phrases à la fois (dimension B), et reçoit beam_idx : de quelle phrase de
l'étape d'avant chacune descend (pour recopier la bonne mémoire).

La « mémoire » (cache K/V) : sans elle, chaque pas recalculerait les clés et
valeurs de tous les morceaux déjà écrits (coût en n², trop lent sur un
téléphone). Avec elle, chaque pas ne calcule que le nouveau morceau. Ici la
mémoire est un tableau de taille FIXE (max_len positions), rempli au fur et à
mesure : la position `pos` reçoit le nouveau K/V, et un masque empêche de
regarder les positions pas encore écrites. Une taille fixe évite les tenseurs
de taille 0 au premier pas et garde des formes simples pour ONNX Runtime.

Le décodeur est réécrit couche par couche avec les poids du vrai modèle
(mêmes calculs que transformers) : c'est plus long qu'un export automatique,
mais chaque opération est visible, et c'est la base pour l'alléger plus tard
(distillation, moins de couches…). La vérification est dans
scripts/export_mobile.py : sortie ONNX == sortie de model.generate.

Formes des tenseurs (L couches, H têtes, dh = taille d'une tête, B phrases) :
- self_k, self_v  : [L, B, H, max_len, dh]   mémoire du décodeur
- cross_k, cross_v: [L, 1, H, S, dh]         S = longueur de l'entrée encodée
- top_logp, top_ids : [B, TOP]               les TOP meilleurs morceaux suivants
"""

from __future__ import annotations

import math

import torch
from torch import nn

# Nombre de candidats renvoyés par phrase : assez pour un faisceau de 4
# (HF garde 2 x 4 candidats) même si quelques-uns sont interdits par la règle
# « pas de répétition de n-grammes ».
TOP = 16


def _heads(x: torch.Tensor, h: int) -> torch.Tensor:
    """[1, n, D] -> [1, H, n, dh] : on coupe chaque vecteur en H têtes."""
    b, n, d = x.shape
    return x.view(b, n, h, d // h).transpose(1, 2)


def _merge(x: torch.Tensor) -> torch.Tensor:
    """[1, H, n, dh] -> [1, n, D] : on recolle les têtes."""
    b, h, n, dh = x.shape
    return x.transpose(1, 2).reshape(b, n, h * dh)


def _attend(q, k, v, mask=None):
    """Attention : chaque requête q regarde toutes les clés k, et fait la
    moyenne des valeurs v pondérée par softmax(q·k / √dh)."""
    scores = q @ k.transpose(-1, -2) / math.sqrt(q.shape[-1])
    if mask is not None:
        scores = scores + mask
    return torch.softmax(scores, dim=-1) @ v


def _write(memory, new, onehot):
    """Écrit `new` ([1, H, 1, dh]) à la position marquée par `onehot` dans la
    mémoire ([1, H, max_len, dh]) ; les autres positions ne bougent pas."""
    return memory * (1 - onehot) + new * onehot


def _top(logp):
    """Les TOP meilleurs morceaux de chaque phrase : l'appli n'a pas besoin
    des ~6 000 (OCR) ou ~60 000 (traduction) scores, seulement des meilleurs."""
    values, ids = torch.topk(logp, k=min(TOP, logp.shape[-1]), dim=-1)
    return values, ids


def _step_masks(pos: torch.Tensor, max_len: int):
    """onehot : 1 à la position du pas, 0 ailleurs ; mask : 0 pour les
    positions déjà écrites (≤ pos), -inf pour les suivantes."""
    idx = torch.arange(max_len, dtype=torch.long)
    onehot = (idx == pos).to(torch.float32).view(1, 1, max_len, 1)
    mask = torch.where(idx <= pos, 0.0, float("-inf")).view(1, 1, 1, max_len)
    return onehot, mask


# ---------------------------------------------------------------- manga-ocr


class OcrEncoder(nn.Module):
    """Image 224 x 224 (valeurs de 0 à 1) -> K/V de l'attention croisée.

    La normalisation de l'image ((x - moyenne) / écart-type) est faite DANS
    le graphe : l'appli n'a qu'à envoyer les pixels divisés par 255.
    """

    def __init__(self, model, mean, std):
        super().__init__()
        self.encoder = model.encoder  # le ViT
        # Le ViT (taille 192 pour DeiT-tiny) et BERT (768) n'ont pas la même
        # largeur : transformers ajoute alors une couche de passage.
        self.proj = getattr(model, "enc_to_dec_proj", None)
        self.layers = model.decoder.bert.encoder.layer
        self.heads = model.decoder.config.num_attention_heads
        self.register_buffer("mean", torch.tensor(mean, dtype=torch.float32).view(1, 3, 1, 1))
        self.register_buffer("std", torch.tensor(std, dtype=torch.float32).view(1, 3, 1, 1))

    def forward(self, pixels):
        x = (pixels - self.mean) / self.std
        h = self.encoder(pixel_values=x).last_hidden_state  # [1, S, D_vit]
        if self.proj is not None:
            h = self.proj(h)
        ks = [_heads(layer.crossattention.self.key(h), self.heads) for layer in self.layers]
        vs = [_heads(layer.crossattention.self.value(h), self.heads) for layer in self.layers]
        return torch.stack(ks), torch.stack(vs)


class OcrDecoderStep(nn.Module):
    """Un pas du décodeur BERT de manga-ocr : écrit UN caractère.

    Entrées : token [B, 1] (dernier caractère de chaque phrase), pos [1] (sa
    position), beam_idx [B] (phrase d'origine), self_k / self_v (mémoire),
    cross_k / cross_v (sortie de OcrEncoder).
    Sorties : top_logp / top_ids [B, TOP] (meilleurs caractères suivants et
    leur log-probabilité), self_k / self_v mis à jour.
    """

    def __init__(self, model, max_len: int):
        super().__init__()
        dec = model.decoder
        self.emb = dec.bert.embeddings
        self.layers = dec.bert.encoder.layer
        self.head = dec.cls  # couche finale : vecteur -> score de chaque caractère
        self.heads = dec.config.num_attention_heads
        self.max_len = max_len

    def forward(self, token, pos, beam_idx, self_k, self_v, cross_k, cross_v):
        onehot, mask = _step_masks(pos, self.max_len)
        self_k, self_v = self_k[:, beam_idx], self_v[:, beam_idx]
        e = self.emb
        # Plongement BERT = caractère + position + « type de segment » (toujours 0).
        x = e.word_embeddings(token) + e.position_embeddings(pos).unsqueeze(0)
        x = e.LayerNorm(x + e.token_type_embeddings.weight[0])
        new_k, new_v = [], []
        for i, layer in enumerate(self.layers):
            # 1) attention sur les caractères déjà écrits (masquée).
            sa = layer.attention.self
            k = _write(self_k[i], _heads(sa.key(x), self.heads), onehot)
            v = _write(self_v[i], _heads(sa.value(x), self.heads), onehot)
            a = _merge(_attend(_heads(sa.query(x), self.heads), k, v, mask))
            x = layer.attention.output(a, x)  # projection + résidu + LayerNorm
            # 2) attention croisée sur l'image.
            ca = layer.crossattention.self
            a = _merge(_attend(_heads(ca.query(x), self.heads), cross_k[i], cross_v[i]))
            x = layer.crossattention.output(a, x)
            # 3) petit réseau à deux couches (feed-forward).
            x = layer.output(layer.intermediate(x), x)
            new_k.append(k)
            new_v.append(v)
        logits = self.head(x)[:, -1]  # [B, taille du vocabulaire]
        return (*_top(torch.log_softmax(logits, dim=-1)), torch.stack(new_k), torch.stack(new_v))


# ---------------------------------------------------------------- opus-mt (Marian)


class MarianEncoder(nn.Module):
    """Numéros des morceaux japonais [1, n] -> K/V de l'attention croisée."""

    def __init__(self, model):
        super().__init__()
        self.encoder = model.model.encoder
        self.layers = model.model.decoder.layers
        self.heads = model.config.decoder_attention_heads

    def forward(self, input_ids):
        mask = torch.ones_like(input_ids)
        h = self.encoder(input_ids=input_ids, attention_mask=mask).last_hidden_state
        ks = [_heads(layer.encoder_attn.k_proj(h), self.heads) for layer in self.layers]
        vs = [_heads(layer.encoder_attn.v_proj(h), self.heads) for layer in self.layers]
        return torch.stack(ks), torch.stack(vs)


class MarianDecoderStep(nn.Module):
    """Un pas du décodeur Marian : écrit UN morceau de français.

    Même contrat que OcrDecoderStep. Différences avec BERT : positions
    sinusoïdales (fixes, pas apprises), plongement multiplié par √D, et le
    morceau <pad> est interdit en sortie (comme dans model.generate).
    """

    def __init__(self, model, max_len: int):
        super().__init__()
        dec = model.model.decoder
        self.embed_tokens = dec.embed_tokens
        self.embed_scale = dec.embed_scale
        self.positions = dec.embed_positions.weight  # table sinusoïdale [n_pos, D]
        self.layers = dec.layers
        self.lm_head = model.lm_head
        self.register_buffer("bias", model.final_logits_bias.detach().clone())
        self.heads = model.config.decoder_attention_heads
        self.pad = model.config.pad_token_id
        self.max_len = max_len

    def forward(self, token, pos, beam_idx, self_k, self_v, cross_k, cross_v):
        onehot, mask = _step_masks(pos, self.max_len)
        self_k, self_v = self_k[:, beam_idx], self_v[:, beam_idx]
        x = self.embed_tokens(token) * self.embed_scale + self.positions[pos].unsqueeze(0)
        new_k, new_v = [], []
        for i, layer in enumerate(self.layers):
            sa = layer.self_attn
            k = _write(self_k[i], _heads(sa.k_proj(x), self.heads), onehot)
            v = _write(self_v[i], _heads(sa.v_proj(x), self.heads), onehot)
            a = _merge(_attend(_heads(sa.q_proj(x), self.heads), k, v, mask))
            x = layer.self_attn_layer_norm(x + sa.out_proj(a))
            ca = layer.encoder_attn
            a = _merge(_attend(_heads(ca.q_proj(x), self.heads), cross_k[i], cross_v[i]))
            x = layer.encoder_attn_layer_norm(x + ca.out_proj(a))
            y = layer.fc2(layer.activation_fn(layer.fc1(x)))
            x = layer.final_layer_norm(x + y)
            new_k.append(k)
            new_v.append(v)
        logits = self.lm_head(x)[:, -1] + self.bias
        # <pad> interdit en sortie, AVANT le softmax : opus-mt-ja-fr donne
        # souvent la plus forte probabilité à <pad> ; l'enlever après le
        # softmax laisserait des probabilités qui ne somment plus à 1, et la
        # recherche en faisceau comparerait des phrases sur des bases
        # différentes (traductions qui se répètent). Vérifié sur le vrai
        # modèle : mêmes traductions que le serveur v1.
        is_pad = torch.arange(logits.shape[-1]) == self.pad
        logits = torch.where(is_pad, torch.tensor(float("-inf")), logits)
        return (*_top(torch.log_softmax(logits, dim=-1)), torch.stack(new_k), torch.stack(new_v))


# ---------------------------------------------------------------- boucle de génération


def empty_memory(layers: int, heads: int, max_len: int, head_dim: int):
    """Mémoire vide (des zéros) pour le premier pas (une seule phrase)."""
    shape = (layers, 1, heads, max_len, head_dim)
    return torch.zeros(shape), torch.zeros(shape)


@torch.inference_mode()
def torch_generate(step: nn.Module, cross_k, cross_v, start: int, eos: int, head_dim: int,
                   search) -> list[int]:
    """La boucle de l'appli (reference.beam_search) avec le pas PyTorch."""
    from server.mobile.reference import beam_search

    memory = list(empty_memory(len(step.layers), step.heads, step.max_len, head_dim))

    def run(tokens, pos, beam_idx):
        logp, ids, memory[0], memory[1] = step(
            torch.tensor([[t] for t in tokens]), torch.tensor([pos]), torch.tensor(beam_idx),
            memory[0], memory[1], cross_k, cross_v)
        return logp.tolist(), ids.tolist()

    return beam_search(run, start, eos, step.max_len, search)
