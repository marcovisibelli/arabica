"""Audio sources and a simple energy-based speech segmenter.

Every source yields float32 mono 16 kHz numpy blocks.
"""

from __future__ import annotations

import subprocess
import time
from typing import Iterator

import numpy as np

SR = 16_000
BLOCK = 1_600  # 100 ms


def _sysaudio(*args: str) -> list[str]:
    from .paths import helper

    return [str(helper("sysaudio", "SystemAudioCapture.swift")), *args]


def system_audio() -> Iterator[np.ndarray]:
    """Everything the Mac is playing, via the ScreenCaptureKit helper."""
    proc = subprocess.Popen(_sysaudio(), stdout=subprocess.PIPE)
    try:
        yield from _read_pcm(proc)
    finally:
        proc.kill()


def mic_audio(device: str | None = None) -> Iterator[np.ndarray]:
    """A microphone (the default input when `device` is None)."""
    proc = subprocess.Popen(_sysaudio("--mic", *([device] if device else [])), stdout=subprocess.PIPE)
    try:
        yield from _read_pcm(proc)
    finally:
        proc.kill()


def list_mics() -> list[tuple[str, str]]:
    """(device id, name) for every microphone."""
    out = subprocess.run(_sysaudio("--list-mics"), capture_output=True, text=True, check=True).stdout
    return [tuple(line.split("\t", 1)) for line in out.splitlines() if "\t" in line]


def file_audio(path: str, realtime: bool = True) -> Iterator[np.ndarray]:
    """Any audio/video file (via ffmpeg), paced like a live stream — for testing."""
    proc = subprocess.Popen(
        ["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
        stdout=subprocess.PIPE,
    )
    start = time.monotonic()
    sent = 0
    try:
        for block in _read_pcm(proc):
            yield block
            sent += len(block)
            if realtime:
                ahead = sent / SR - (time.monotonic() - start)
                if ahead > 0:
                    time.sleep(ahead)
        # flush trailing speech with a bit of silence
        for _ in range(15):
            yield np.zeros(BLOCK, np.float32)
    finally:
        proc.kill()


def _read_pcm(proc: subprocess.Popen) -> Iterator[np.ndarray]:
    nbytes = BLOCK * 4
    buf = b""
    while True:
        chunk = proc.stdout.read(nbytes - len(buf))
        if not chunk:
            if proc.poll() is not None:
                code = proc.returncode
                if code not in (0, -9):
                    raise RuntimeError(f"audio source exited with code {code}")
                return
            continue
        buf += chunk
        if len(buf) == nbytes:
            yield np.frombuffer(buf, dtype=np.float32).copy()
            buf = b""


class Segmenter:
    """Splits a stream into speech segments using adaptive energy thresholds.

    feed() returns (in_progress_audio | None, (finished_segment, start_sample) | None),
    where start_sample is the segment's offset from the start of the stream.
    """

    def __init__(self, silence_end: float = 0.7, max_len: float = 12.0,
                 min_len: float = 0.6, pre_roll: float = 0.3):
        self.silence_blocks = int(silence_end * SR / BLOCK)
        self.max_samples = int(max_len * SR)
        self.min_samples = int(min_len * SR)
        self.pre_roll_blocks = int(pre_roll * SR / BLOCK)
        self.noise = 1e-3
        self.history: list[np.ndarray] = []
        self.current: list[np.ndarray] = []
        self.quiet = 0
        self.pos = 0  # samples consumed so far
        self.start = 0

    def _is_speech(self, block: np.ndarray) -> bool:
        rms = float(np.sqrt(np.mean(block * block)) + 1e-9)
        speech = rms > max(0.006, self.noise * 3.0)
        if not speech:  # track the noise floor only on non-speech
            self.noise = 0.95 * self.noise + 0.05 * rms
        return speech

    def feed(self, block: np.ndarray):
        speech = self._is_speech(block)
        self.pos += len(block)
        if not self.current:
            self.history = (self.history + [block])[-self.pre_roll_blocks:]
            if speech:
                self.current = list(self.history)
                self.start = self.pos - sum(len(b) for b in self.current)
                self.quiet = 0
            return None, None

        self.current.append(block)
        self.quiet = 0 if speech else self.quiet + 1
        n = sum(len(b) for b in self.current)
        if self.quiet >= self.silence_blocks or n >= self.max_samples:
            seg = np.concatenate(self.current)
            self.current, self.history, self.quiet = [], [], 0
            return None, ((seg, self.start) if n >= self.min_samples else None)
        return np.concatenate(self.current), None
