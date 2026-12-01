"""Evaluate retrieval on the checked-in synthetic benchmark, using local E5."""

import json
import time
from collections import Counter
from pathlib import Path

import numpy as np
from nirdesh.local_embedding import encode

root = Path(__file__).resolve().parents[2]
cases = [
    json.loads(s)
    for s in (root / "evaluation/questions.jsonl")
    .read_text(encoding="utf-8")
    .splitlines()
]
catalogue = json.loads((root / "assets/catalogue.json").read_text(encoding="utf-8"))
seed = json.loads((root / "database/seed/passport.json").read_text(encoding="utf-8"))
topics = [f"{s['en']} · {s['bn']} · {s['aliases']}" for s in catalogue]
evidence = [seed["document"]["body_" + lang] for lang in ("en", "bn")]
start = time.perf_counter()
corpus = np.array(encode(topics + evidence, "passage"))
questions = np.array(encode([q["question"] for q in cases], "query"))
elapsed = time.perf_counter() - start
similarities = questions @ corpus.T
counts = Counter()
for q, scores in zip(cases, similarities):
    lang = q["language"]
    if q["service"]:
        counts[lang + "_service_queries"] += 1
        counts[lang + "_correct_service"] += int(
            catalogue[int(np.argmax(scores[: len(topics)]))]["slug"] == q["service"]
        )
    if q["expected_evidence"]:
        counts[lang + "_evidence_queries"] += 1
        counts[lang + "_evidence_top1"] += int(np.argmax(scores) >= len(topics))
    # Stress-test a fixed threshold against in-scope but unsupported questions.
    predicts = bool(np.max(scores[len(topics) :]) >= 0.80)
    expected = q["expected_status"] == "answer"
    counts[
        "threshold_"
        + ("true" if predicts == expected else "false")
        + ("_positive" if predicts else "_negative")
    ] += 1
print(
    json.dumps(
        {
            "model": "Xenova/multilingual-e5-small quantized ONNX",
            "questions": len(cases),
            "seconds": round(elapsed, 2),
            "counts": dict(counts),
        },
        indent=2,
    )
)
