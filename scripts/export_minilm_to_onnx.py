"""
export_minilm_to_onnx.py
========================
Exporta paraphrase-multilingual-MiniLM-L12-v2 a ONNX + genera el
vocabulario tokenizer en JSON para uso en Flutter/Dart sin dependencias nativas.

Requisitos (ejecutar en PC/Mac, NO en el dispositivo):
    pip install transformers torch onnx onnxruntime sentencepiece

Uso:
    python export_minilm_to_onnx.py

Salida:
    assets/models/minilm.onnx          → modelo ONNX
    assets/models/tokenizer_spm.json   → tokenizer SentencePiece/Unigram (pieza, id HF, score)
    assets/models/tokenizer_vocab.json → vocab HF (pieza -> id), intermedio
    assets/models/tokenizer_config.json→ metadatos del tokenizer

NOTA: el modelo usa SentencePiece/Unigram (NO WordPiece). El asset
tokenizer_spm.json incluye el score (log-prob) de cada pieza para reproducir
la segmentación por Viterbi en Dart (ver lib/services/unigram_tokenizer.dart).
"""

import json
import os
import torch
import numpy as np
from transformers import AutoTokenizer, AutoModel

# ─── Configuración ──────────────────────────────────────────
MODEL_NAME = "sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2"
OUTPUT_DIR = "../assets/models"
ONNX_PATH  = os.path.join(OUTPUT_DIR, "minilm.onnx")
SPM_PATH   = os.path.join(OUTPUT_DIR, "tokenizer_spm.json")
VOCAB_PATH = os.path.join(OUTPUT_DIR, "tokenizer_vocab.json")
CONFIG_PATH = os.path.join(OUTPUT_DIR, "tokenizer_config.json")

os.makedirs(OUTPUT_DIR, exist_ok=True)

# ─── Cargar modelo y tokenizer ──────────────────────────────
print("[1/4] Descargando modelo desde HuggingFace...")
tokenizer = AutoTokenizer.from_pretrained(MODEL_NAME)
model     = AutoModel.from_pretrained(MODEL_NAME)
model.eval()

# ─── Input de ejemplo para tracing ─────────────────────────
print("[2/4] Preparando input de ejemplo...")
sample_text = "sepsis manejo antibióticos emergencia"
inputs = tokenizer(
    sample_text,
    return_tensors="pt",
    padding="max_length",
    max_length=128,
    truncation=True,
)

# ─── Exportar a ONNX ────────────────────────────────────────
print("[3/4] Exportando a ONNX...")
torch.onnx.export(
    model,
    args=(inputs["input_ids"], inputs["attention_mask"], inputs["token_type_ids"]),
    f=ONNX_PATH,
    export_params=True,
    opset_version=14,
    do_constant_folding=True,
    input_names=["input_ids", "attention_mask", "token_type_ids"],
    output_names=["last_hidden_state", "pooler_output"],
    dynamic_axes={
        "input_ids":        {0: "batch", 1: "seq"},
        "attention_mask":   {0: "batch", 1: "seq"},
        "token_type_ids":   {0: "batch", 1: "seq"},
        "last_hidden_state":{0: "batch", 1: "seq"},
    },
)
print(f"    → ONNX guardado en: {ONNX_PATH}")

# ─── Exportar vocabulario (piezas SentencePiece -> id HF) ────
print("[4/5] Exportando vocabulario del tokenizer...")
vocab = tokenizer.get_vocab()           # {pieza: id}
vocab_sorted = dict(sorted(vocab.items(), key=lambda x: x[1]))

with open(VOCAB_PATH, "w", encoding="utf-8") as f:
    json.dump(vocab_sorted, f, ensure_ascii=False, indent=2)

config = {
    "model_name": MODEL_NAME,
    "max_length": 128,
    "do_lower_case": tokenizer.do_lower_case if hasattr(tokenizer, "do_lower_case") else True,
    "cls_token": tokenizer.cls_token,
    "sep_token": tokenizer.sep_token,
    "pad_token": tokenizer.pad_token,
    "unk_token": tokenizer.unk_token,
    "cls_token_id": tokenizer.cls_token_id,
    "sep_token_id": tokenizer.sep_token_id,
    "pad_token_id": tokenizer.pad_token_id,
    "unk_token_id": tokenizer.unk_token_id,
    "vocab_size": len(vocab),
    "embedding_dim": 384,
}
with open(CONFIG_PATH, "w") as f:
    json.dump(config, f, indent=2)

print(f"    → Vocab ({len(vocab)} tokens) en: {VOCAB_PATH}")
print(f"    → Config en: {CONFIG_PATH}")

# ─── Exportar tokenizer SentencePiece/Unigram (piezas + scores) ─────
# El modelo es Unigram: cada pieza tiene un score (log-prob) necesario para
# la segmentación por Viterbi. Se mapea cada pieza a su id HF vía `vocab`.
print("[5/5] Exportando tokenizer SentencePiece (Unigram)...")
from transformers import AutoTokenizer as _AutoTok
_slow = _AutoTok.from_pretrained(MODEL_NAME, use_fast=False)
_sp = _slow.sp_model  # sentencepiece.SentencePieceProcessor
_pieces = []
for _i in range(_sp.GetPieceSize()):
    if _sp.IsControl(_i) or _sp.IsUnknown(_i):
        continue
    _piece = _sp.IdToPiece(_i)
    _hid = vocab.get(_piece)
    if _hid is None:
        continue
    _pieces.append([_piece, _hid, round(_sp.GetScore(_i), 4)])

spm_asset = {
    "model_type": "unigram",
    "add_dummy_prefix": True,
    "lowercase": False,
    "unk_id": vocab["<unk>"],
    "bos_id": vocab["<s>"],
    "eos_id": vocab["</s>"],
    "pad_id": vocab["<pad>"],
    "unk_score": round(min(x[2] for x in _pieces) - 10.0, 4),
    "max_length": 128,
    "pieces": _pieces,
}
with open(SPM_PATH, "w", encoding="utf-8") as f:
    json.dump(spm_asset, f, ensure_ascii=False)
print(f"    → SPM ({len(_pieces)} piezas) en: {SPM_PATH}")

# ─── Verificación rápida ─────────────────────────────────────
print("\n[OK] Verificando ONNX con onnxruntime...")
import onnxruntime as ort

sess = ort.InferenceSession(ONNX_PATH, providers=["CPUExecutionProvider"])
feed = {
    "input_ids":       inputs["input_ids"].numpy(),
    "attention_mask":  inputs["attention_mask"].numpy(),
    "token_type_ids":  inputs["token_type_ids"].numpy(),
}
outputs = sess.run(None, feed)
last_hidden = outputs[0]  # (1, 128, 384)

# Mean pooling (igual que sentence-transformers)
mask = inputs["attention_mask"].numpy()[:, :, None]  # (1, 128, 1)
emb  = (last_hidden * mask).sum(axis=1) / mask.sum(axis=1)  # (1, 384)
norm = np.linalg.norm(emb, axis=1, keepdims=True)
emb_normalized = emb / np.maximum(norm, 1e-9)

print(f"    → Embedding shape: {emb_normalized.shape}  (esperado: (1, 384))")
print(f"    → Norma: {np.linalg.norm(emb_normalized[0]):.4f}  (esperado ≈ 1.0)")
print("\n✅ Exportación completada correctamente.")
print(f"\nArchivos generados:")
print(f"  {ONNX_PATH}  ({os.path.getsize(ONNX_PATH) / 1024 / 1024:.1f} MB)")
print(f"  {VOCAB_PATH}")
print(f"  {CONFIG_PATH}")
