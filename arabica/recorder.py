"""Per-session output: transcript.txt, captions.srt and (optionally) audio.wav.

Everything lands in sessions/<YYYY-MM-DD_HH-MM-SS>/. Timestamps in the
transcript and the .srt are relative to the start of the session, so the .srt
plays in sync with audio.wav in any player (QuickTime, VLC, IINA, ...).
"""

from __future__ import annotations

import threading
import wave
from datetime import datetime, timedelta
from pathlib import Path

import numpy as np

from .audio import SR


def _clock(seconds: float, srt: bool = False) -> str:
    ms = int(round(seconds * 1000))
    h, ms = divmod(ms, 3_600_000)
    m, ms = divmod(ms, 60_000)
    s, ms = divmod(ms, 1000)
    return f"{h:02d}:{m:02d}:{s:02d},{ms:03d}" if srt else f"{h:02d}:{m:02d}:{s:02d}"


class Session:
    def __init__(self, root: Path, source_label: str, record_audio: bool):
        self.started = datetime.now()
        self.dir = root / f"{self.started:%Y-%m-%d_%H-%M-%S}"
        self.dir.mkdir(parents=True, exist_ok=True)
        self.lock = threading.Lock()
        self.cue = 0

        self.txt = (self.dir / "transcript.txt").open("a", encoding="utf-8", buffering=1)
        self.txt.write(f"Arabica session — {self.started:%Y-%m-%d %H:%M} — {source_label} → English\n\n")
        self.srt = (self.dir / "captions.srt").open("a", encoding="utf-8", buffering=1)

        self.wav = None
        if record_audio:
            self.wav = wave.open(str(self.dir / "audio.wav"), "wb")
            self.wav.setnchannels(1)
            self.wav.setsampwidth(2)
            self.wav.setframerate(SR)

    def write_audio(self, block: np.ndarray) -> None:
        if self.wav is not None:
            pcm = (np.clip(block, -1.0, 1.0) * 32767).astype("<i2")
            with self.lock:
                self.wav.writeframes(pcm.tobytes())

    def add(self, start: float, end: float, english: str,
            original: str = "", lang: str = "") -> None:
        if not english:
            return
        with self.lock:
            wall = self.started + timedelta(seconds=start)
            self.txt.write(f"[{_clock(start)} · {wall:%H:%M:%S}]")
            if lang:
                self.txt.write(f" ({lang})")
            self.txt.write("\n")
            if original and original != english:
                self.txt.write(f"  {original}\n")
            self.txt.write(f"  EN: {english}\n\n")

            self.cue += 1
            self.srt.write(f"{self.cue}\n{_clock(start, True)} --> {_clock(end, True)}\n{english}\n\n")

    def close(self) -> None:
        with self.lock:
            if self.txt.closed:
                return
            self.txt.close()
            self.srt.close()
            seconds = 0.0
            if self.wav is not None:
                seconds = self.wav.getnframes() / SR
                self.wav.close()
                self.wav = None
            # Nothing was said and nothing worth keeping was recorded: don't
            # leave an empty folder behind (e.g. a start that failed on permissions).
            if self.cue == 0 and seconds < 2:
                for f in self.dir.iterdir():
                    f.unlink()
                self.dir.rmdir()
                self.dir = None

    @property
    def saved(self) -> bool:
        return self.dir is not None
