"""Synthetic transport and speech smoke test. No microphone data is collected."""

import json
import time

import numpy as np
from nirdesh.local_speech import recognize, synthesize, synthesize_pcm

samples = [
    ("en", "Where do I start my passport application?"),
    ("bn", "পাসপোর্টের আবেদন কোথা থেকে শুরু করব?"),
    ("bn", "আমার NID card হারিয়ে গেছে।"),
]
for lang, text in samples:
    raw, rate = synthesize_pcm(text, lang)
    assert len(synthesize(text, lang)) > 100
    signal = np.frombuffer(raw, dtype="<i2")
    indices = np.arange(0, len(signal), rate / 16000)
    mono = np.interp(indices, np.arange(len(signal)), signal)
    for noisy in [False, True]:
        wave = (
            mono + np.random.default_rng(7).normal(0, 160, len(mono)) if noisy else mono
        )
        start = time.perf_counter()
        result = recognize(wave.clip(-32768, 32767).astype("<i2").tobytes(), lang)
        print(
            json.dumps(
                {
                    "language": lang,
                    "synthetic_noise": noisy,
                    "expected": text,
                    "transcribed": result,
                    "seconds": round(time.perf_counter() - start, 2),
                },
                ensure_ascii=True,
            )
        )
