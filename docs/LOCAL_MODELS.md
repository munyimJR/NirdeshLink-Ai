# Local model provisioning

This Windows workspace has downloaded models under the ignored build directory. They are optional machine-local dependencies. To move them elsewhere, update the corresponding environment paths. Public clients never receive provider credentials or model files.

## Local chat

Use the Windows x64 CPU binary from llama.cpp release b12887. Extract it with its DLLs into build/local-model/runtime. Verify the release archive SHA-256 is `540f7319af587d106f64de930eeb6707d3a32a08b87becfddeb08e6068f47c4e`. Download the Q4_K_M GGUF to build/local-model/qwen2.5-1.5b-instruct-q4_k_m.gguf. Its SHA-256 is `6a1a2eb6d15622bf3c96857206351ba97e1af16c30d7a74ee38970e434e9407e`. The launcher binds llama-server to loopback port 8085 and uses a 4,096-token context.

[llama.cpp Windows CPU release](https://github.com/ggml-org/llama.cpp/releases/tag/b12887) · [Pinned Qwen model](https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/tree/91cad51170dc346986eccefdc2dd33a9da36ead9)

Set these three entries in .env for the local launcher.

```dotenv
PROVIDER_BASE_URL=http://127.0.0.1:8085/v1
LLM_MODEL=nirdesh-local
LLM_ANSWER_MODE=extractive
```

In extractive mode the LLM selects an eligible passage in the requested language. The server returns the editor-reviewed text with its original citation. In the six-question smoke test this supported grounded results on the small model. Free-form claim generation with this model failed the citation acceptance check on the four answerable prompts. Keep extractive mode for this particular model. Larger compatible providers can use the general claim-generation adapter after evaluation.

## Retrieval

Install the Python requirements-evaluation.txt extras. Place the ONNX model as model_quantized.onnx and the tokenizer as tokenizer.json in E5_MODEL_DIR. For deployment with PostgreSQL, also set EMBEDDING_MODEL to a stable identifier shared with the worker. Run the monitor to index approved passages. Changing the identifier queues passages for re-embedding. [Pinned multilingual E5 export](https://huggingface.co/Xenova/multilingual-e5-small/tree/761b726dd34fb83930e26aab4e9ac3899aa1fa78)

## Speech

Install requirements-speech.txt into the service environment. Place the model.bin, config.json, vocabulary.txt and tokenizer.json files in WHISPER_MODEL_DIR. Set TTS_BACKEND=espeak to synthesize English or Bengali MP3 in memory. The local recognizer's Bangla results were poor in the synthetic test. Production voice requires speaker and device evaluation. [Pinned multilingual Whisper tiny model](https://huggingface.co/Systran/faster-whisper-tiny/tree/d90ca5fe260221311c53c58e660288d3deb8d356)

```powershell
.\.venv\Scripts\python -m pip install -r services/ai/requirements-speech.txt -r services/ai/requirements-evaluation.txt
$env:WHISPER_MODEL_DIR = (Resolve-Path build/whisper-tiny).Path
$env:E5_MODEL_DIR = (Resolve-Path build/e5).Path
.\.venv\Scripts\python services/ai/evaluate_voice.py
.\.venv\Scripts\python services/ai/evaluate.py
```

## Larger speech model

`scripts/start-local.mjs` uses `build/whisper-small` when its `model.bin` exists. Download `config.json`, `vocabulary.txt`, `tokenizer.json` and `model.bin` from [Systran/faster-whisper-small](https://huggingface.co/Systran/faster-whisper-small/tree/536b0662742c02347bc0e980a01041f333bce120). The SHA-256 of `model.bin` downloaded for this workspace is `3e305921506d8872816023e4c273e75d2419fb89b24da97b4fe7bce14170d671`. English synthetic clips transcribed correctly in about 2 to 6 seconds. Synthetic Bangla clips did not. Real Bangla speakers have not been tested. `flutter clean` deletes the model.

On the Android emulator, run `adb emu avd hostmicon` after each emulator start to use the computer microphone.
