"""Speech (Arabic, Italian, Spanish, Portuguese, Chinese, Japanese, English, or
auto-detected) -> English, locally with Whisper on MLX. English speech is simply
transcribed (English -> English captions)."""

from __future__ import annotations

import re

import numpy as np

DEFAULT_MODEL = "mlx-community/whisper-large-v3-mlx"

LANGUAGES = {
    "ar": "Arabic",
    "it": "Italian",
    "es": "Spanish",
    "pt": "Portuguese",
    "zh": "Chinese",
    "ja": "Japanese",
    "en": "English",  # plain transcription: English -> English captions
    "auto": "Auto-detect",  # Whisper language detection; keep last
}

# Things Whisper likes to "hear" in silence / music / noise.
_HALLUCINATIONS = re.compile(
    r"^(thank(s| you)( very much)?( for watching| for listening)?|"
    r"please subscribe.*|subscribe.*|you|bye\.?|"
    r"translated by.*|subtitles by.*|subtitled by.*|sottotitoli.*|subt[ií]tulos (por|realizados por).*|"
    r"legendas (por|pela).*|.*\bamara\.org( community)?|字幕.*|ご視聴ありがとうございました|"
    r"music|\[.*\]|\(.*\)|\.+)[.!。]*$",
    re.IGNORECASE,
)


class Translator:
    def __init__(self, model: str = DEFAULT_MODEL, source_lang: str = "ar"):
        import mlx_whisper  # heavy import, keep it lazy

        self._whisper = mlx_whisper
        self.model = model
        self.lang = None if source_lang == "auto" else source_lang

    def warm_up(self) -> None:
        """Download (first run only) and load the model before audio arrives."""
        self._run(np.zeros(16_000, np.float32), "translate")

    def translate(self, audio: np.ndarray) -> tuple[str, str]:
        """-> (english_text, detected_language_code)"""
        return self._run(audio, "transcribe" if self.lang == "en" else "translate")

    def transcribe(self, audio: np.ndarray, lang: str | None = None) -> str:
        """Original-language text (for the recorded transcript)."""
        return self._run(audio, "transcribe", lang)[0]

    def _run(self, audio: np.ndarray, task: str, lang: str | None = None) -> tuple[str, str]:
        result = self._whisper.transcribe(
            audio,
            path_or_hf_repo=self.model,
            task=task,
            language=lang or self.lang,
            temperature=0.0,
            condition_on_previous_text=False,
            no_speech_threshold=0.6,
            compression_ratio_threshold=2.4,
            verbose=None,
        )
        parts = []
        for seg in result.get("segments", []):
            text = seg["text"].strip()
            if not text:
                continue
            if seg.get("no_speech_prob", 0) > 0.6 and seg.get("avg_logprob", 0) < -0.8:
                continue
            if seg.get("compression_ratio", 0) > 2.4:  # repetition loop
                continue
            if _HALLUCINATIONS.match(text):
                continue
            parts.append(text)
        return " ".join(parts).strip(), result.get("language") or (lang or self.lang or "")
