"""Optional CPU-only multilingual E5 encoder. Model files are installed separately."""

import os
from functools import lru_cache
from pathlib import Path


@lru_cache(maxsize=1)
def runtime():
    import onnxruntime as ort
    from tokenizers import Tokenizer

    directory = Path(os.environ["E5_MODEL_DIR"])
    tokenizer = Tokenizer.from_file(str(directory / "tokenizer.json"))
    tokenizer.enable_truncation(max_length=512)
    tokenizer.enable_padding(pad_id=1, pad_token="<pad>")
    options = ort.SessionOptions()
    options.intra_op_num_threads = 2
    model = ort.InferenceSession(
        str(directory / "model_quantized.onnx"),
        options,
        providers=["CPUExecutionProvider"],
    )
    return tokenizer, model


def encode(texts, kind):
    import numpy as np

    tokenizer, model = runtime()
    result = []
    for start in range(0, len(texts), 8):
        batch = tokenizer.encode_batch(
            [f"{kind}: {t}" for t in texts[start : start + 8]]
        )
        mask = np.asarray([t.attention_mask for t in batch], dtype=np.int64)
        inputs = {
            "input_ids": np.asarray([t.ids for t in batch], dtype=np.int64),
            "attention_mask": mask,
            "token_type_ids": np.zeros_like(mask),
        }
        features = model.run(
            None, {i.name: inputs[i.name] for i in model.get_inputs()}
        )[0]
        vectors = (features * mask[:, :, None]).sum(axis=1) / mask.sum(axis=1)[:, None]
        vectors /= np.linalg.norm(vectors, axis=1, keepdims=True).clip(1e-12)
        result.extend(vectors.tolist())
    return result
