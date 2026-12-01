"""Optional offline speech adapters. All recording and synthesis buffers stay in memory."""

import ctypes as ct
import os
from functools import lru_cache
from pathlib import Path
from threading import Lock

from .providers import ProviderUnavailable

engine_lock = Lock()


@lru_cache(maxsize=1)
def recognizer():
    from faster_whisper import WhisperModel

    return WhisperModel(
        os.environ["WHISPER_MODEL_DIR"],
        device="cpu",
        compute_type="int8",
        cpu_threads=4,
        local_files_only=True,
    )


def readable(text):
    """Discard output in an unrelated script, which the model emits for noise."""
    letters = [c for c in text if c.isalpha()]
    known = [c for c in letters if c.isascii() or "ঀ" <= c <= "৿"]
    return text if letters and len(known) >= 0.8 * len(letters) else ""


def recognize(pcm, language):
    import numpy as np

    audio = np.frombuffer(pcm, dtype="<i2").astype(np.float32) / 32768
    if len(audio) < 1600 or np.abs(audio).max() < 0.001:
        return ""
    # Quiet microphones, common on emulators, are scaled up before recognition.
    audio = audio * min(0.9 / np.abs(audio).max(), 20.0)
    segments, _ = recognizer().transcribe(
        audio,
        language=language,
        # One greedy pass. Retrying unclear audio at higher temperatures took
        # over a minute on a laptop CPU and still produced noise.
        beam_size=1,
        temperature=0.0,
        condition_on_previous_text=False,
        without_timestamps=True,
        max_new_tokens=128,
        vad_filter=True,
    )
    return readable(" ".join(s.text.strip() for s in segments).strip())


@lru_cache(maxsize=1)
def synthesizer():
    import espeakng_loader

    lib = ct.CDLL(espeakng_loader.get_library_path())
    lib.espeak_Initialize.argtypes = [ct.c_int, ct.c_int, ct.c_char_p, ct.c_int]
    lib.espeak_Initialize.restype = ct.c_int
    root = Path(espeakng_loader.get_data_path()).parent
    # Synchronous retrieval invokes the callback before espeak_Synth returns.
    rate = lib.espeak_Initialize(2, 0, os.fsencode(root), 0x8000)
    if rate <= 0:
        raise ProviderUnavailable()
    callback_type = ct.CFUNCTYPE(
        ct.c_int, ct.POINTER(ct.c_short), ct.c_int, ct.c_void_p
    )
    lib.espeak_SetSynthCallback.argtypes = [callback_type]
    lib.espeak_SetVoiceByName.argtypes = [ct.c_char_p]
    lib.espeak_Synth.argtypes = [
        ct.c_void_p,
        ct.c_size_t,
        ct.c_uint,
        ct.c_int,
        ct.c_uint,
        ct.c_uint,
        ct.c_void_p,
        ct.c_void_p,
    ]
    return lib, rate, callback_type


def synthesize_pcm(text, language):
    with engine_lock:
        lib, rate, callback_type = synthesizer()
        if lib.espeak_SetVoiceByName(language.encode()) != 0:
            raise ProviderUnavailable()
        samples = bytearray()

        @callback_type
        def collect(pointer, count, events):
            if pointer and count > 0:
                samples.extend(ct.string_at(pointer, count * 2))
            return 0

        lib.espeak_SetSynthCallback(collect)
        data = ct.create_string_buffer(text.encode("utf-8"))
        try:
            if lib.espeak_Synth(data, len(data), 0, 1, 0, 1, None, None) != 0:
                raise ProviderUnavailable()
        finally:
            lib.espeak_SetSynthCallback(callback_type())
        return bytes(samples), rate


def synthesize(text, language):
    import lameenc

    samples, rate = synthesize_pcm(text, language)
    encoder = lameenc.Encoder()
    encoder.set_in_sample_rate(rate)
    encoder.set_channels(1)
    encoder.set_bit_rate(64)
    return bytes(encoder.encode(samples) + encoder.flush())
