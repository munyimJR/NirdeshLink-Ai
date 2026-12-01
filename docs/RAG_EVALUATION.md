# Retrieval and voice evaluation

## Multilingual retrieval

Ran CPU inference with the quantized ONNX export of multilingual-e5-small. Each query has a gold service or clarification label and an expected answer, abstention or clarification. Positive evidence targets the E-Passport onboarding page. The authored set contains 36 situations in English, Bangla and Banglish, totalling 108 questions. Independent editorial review of the gold labels is pending.

The experiment encoded six service descriptions and two language versions of the E-Passport passage. For service accuracy, it ranked the six service descriptions. For evidence recall, it ranked all eight passages. This small corpus measures initial retrieval behaviour only.

| Language | Correct service at rank 1 | Correct evidence at rank 1 |
| --- | ---: | ---: |
| English | 27 / 31 | 5 / 5 |
| Bangla | 30 / 31 | 5 / 5 |
| Banglish | 25 / 31 | 3 / 5 |

The CPU run took 1.48 seconds with model startup included. A cosine similarity threshold of 0.80 by itself accepted 14 supported and 29 unsupported questions and missed one supported question. The API uses source status, service scope and freshness filtering. Generation checks claims against the retrieved IDs and quoted passages. Similarity alone cannot establish that an answer is supported.

Reproduce with `python services/ai/evaluate.py` after installing `requirements-evaluation.txt` and setting `E5_MODEL_DIR` to a directory containing `tokenizer.json` and `model_quantized.onnx`. The inputs are in `evaluation/questions.jsonl`. [Model and pooling instructions](https://huggingface.co/intfloat/multilingual-e5-small) · [ONNX export](https://huggingface.co/Xenova/multilingual-e5-small)

## Voice

Ran `python services/ai/evaluate_voice.py` against faster-whisper tiny (CPU INT8) and eSpeak NG. Synthesized three short utterances in memory and repeated them with deterministic additive noise. English transcription matched both runs after ignoring case. The two Bangla and two mixed-language runs produced inaccurate Latin-script transcripts. MP3 synthesis returned nonempty audio in both languages. These tests used synthetic speech. They provide no estimate of real-user accuracy or listening quality.

The local voice adapter is a development option. Review and edit every transcript before sending. Evaluate Bangladeshi speakers, code switching, speech in noisy rooms, long utterances, cancellation, microphone permissions and answer pronunciation on Android and iOS before enabling a production provider.

## Complete answers

`node scripts/evaluate-answers.mjs` (add `--model` for the local GGUF) runs the 108 questions through gateway retrieval and the AI service against the single approved passage. Bangla and Banglish questions use the Bangla interface language.

| Mode | Expected status | Answerable with correct citation | Unsupported questions answered |
| --- | ---: | ---: | ---: |
| Development adapter | 97 / 108 | 4 / 15 | 0 |
| Local model before fixes | 100 / 108 | 10 / 15 | 3 |
| Local model after fixes | 108 / 108 | 15 / 15 | 0 |

The fixes were written after inspecting the failures on this same benchmark, so the last row is not an estimate of accuracy on new questions. With one passage, it mainly tests answer or decline decisions. It does not measure conflicting sources, answer wording or token cost. Median latency was a few milliseconds because most questions are declined without a model call. The 95th percentile was about 4.8 seconds on CPU.
