"""Arabica — live English captions for Arabic, Italian, Spanish,
Portuguese, Chinese or Japanese audio playing on this Mac.

    uv run arabica                    # Arabic -> English, whatever the Mac is playing
    uv run arabica --from it          # Italian -> English
    uv run arabica --from es          # Spanish -> English (also pt, zh, ja)
    uv run arabica --from auto        # detect the language per sentence
    uv run arabica --record           # also save the call audio + original-language text
    uv run arabica --file talk.mp3    # test with a file instead
    uv run arabica --no-ui            # print captions in the terminal only
"""

from __future__ import annotations

import argparse
import queue
import signal
import sys
import threading
import time

import numpy as np

from .audio import SR, Segmenter, file_audio, list_mics, mic_audio, system_audio
from .paths import SESSIONS
from .recorder import Session
from .translator import DEFAULT_MODEL, LANGUAGES, Translator


class Pipeline:
    """Audio thread -> segmenter -> one translation worker -> UI event queue.

    While someone is talking, the in-progress audio is re-translated every
    `partial_every` seconds (shown in grey); when they pause, the finished
    segment is translated once more and committed (shown in white).
    """

    def __init__(self, source, translator: Translator, partial_every: float,
                 session: Session, keep_original: bool):
        self.source = source
        self.tr = translator
        self.partial_every = partial_every
        self.session = session
        self.keep_original = keep_original
        self.events: queue.Queue = queue.Queue()  # ("partial"|"final"|"status"|"error"|"eof", text)
        self.finals: queue.Queue = queue.Queue()
        self.partial: np.ndarray | None = None
        self.partial_lock = threading.Lock()
        self.wake = threading.Event()
        self.stop = threading.Event()

    def start(self):
        threading.Thread(target=self._worker, daemon=True).start()
        threading.Thread(target=self._capture, daemon=True).start()

    def _capture(self):
        seg = Segmenter()
        last_partial = 0.0
        try:
            for block in self.source:
                if self.stop.is_set():
                    break
                self.session.write_audio(block)
                live, done = seg.feed(block)
                if done is not None:
                    with self.partial_lock:
                        self.partial = None
                    self.finals.put(done)
                    self.wake.set()
                elif live is not None and self.partial_every > 0:
                    now = time.monotonic()
                    if len(live) >= 1.2 * SR and now - last_partial >= self.partial_every:
                        last_partial = now
                        with self.partial_lock:
                            self.partial = live
                        self.wake.set()
        except Exception as e:  # noqa: BLE001
            self.events.put(("error", f"Audio capture failed: {e}"))
        self.finals.put(None)  # end of stream
        self.wake.set()

    def _final(self, audio: np.ndarray, start: int):
        english, lang = self.tr.translate(audio)
        self.events.put(("final", english))  # show it first, bookkeeping after
        if not english:
            return
        original = ""
        if self.keep_original and lang and lang != "en":
            original = self.tr.transcribe(audio, lang)
        self.session.add(start / SR, (start + len(audio)) / SR, english, original, lang)

    def _worker(self):
        while not self.stop.is_set():
            self.wake.wait(0.5)
            self.wake.clear()
            while True:
                try:
                    item = self.finals.get_nowait()
                except queue.Empty:
                    break
                if item is None:
                    self.events.put(("status", "Audio stream ended."))
                    self.events.put(("eof", ""))
                    return
                self._final(*item)
            with self.partial_lock:
                live, self.partial = self.partial, None
            if live is not None and self.finals.empty():
                text, _ = self.tr.translate(live)
                # drop it if the segment finished while we were busy
                if self.finals.empty():
                    self.events.put(("partial", text))


def run_terminal(p: Pipeline):
    while True:
        kind, text = p.events.get()
        if kind == "partial":
            print(f"\r\033[2K\033[90m… {text[-150:]}\033[0m", end="", flush=True)
        elif kind == "final":
            print("\r\033[2K", end="")
            if text:
                print(text, flush=True)
        elif kind in ("status", "error"):
            print(f"\r\033[2K[{kind}] {text}", flush=True)
        if kind in ("eof", "error"):
            return


def main():
    ap = argparse.ArgumentParser(description="Arabica — live captions in English for Mac system audio")
    from mlx_whisper.tokenizer import LANGUAGES as WHISPER_LANGUAGES  # all ~100 Whisper languages

    all_codes = list(LANGUAGES) + [c for c in WHISPER_LANGUAGES if c not in LANGUAGES]
    ap.add_argument("--from", dest="source_lang", choices=all_codes, default="ar", metavar="LANG",
                    help="spoken language: ar (Arabic, default), it (Italian), es (Spanish), "
                         "pt (Portuguese), zh (Chinese), ja (Japanese), en (English, plain transcription), auto (detect per sentence), "
                         "or any other Whisper language code, e.g. de, fr, ko, ru, hi, tr (see README)")
    ap.add_argument("--record", action="store_true",
                    help="save the call audio (audio.wav) and original-language text in the session folder")
    ap.add_argument("--input", choices=["system", "mic"], default="system",
                    help="listen to the Mac's system audio (default) or a microphone")
    ap.add_argument("--mic", metavar="DEVICE_ID",
                    help="microphone to use with --input mic (default: system input; see --list-mics)")
    ap.add_argument("--list-mics", action="store_true", help="list microphones and exit")
    ap.add_argument("--file", help="translate an audio/video file instead of system audio (testing)")
    ap.add_argument("--model", default=DEFAULT_MODEL,
                    help="MLX Whisper model (try mlx-community/whisper-medium-mlx for speed)")
    ap.add_argument("--partial-every", type=float, default=1.5,
                    help="seconds between live (grey) updates while someone talks; 0 = off")
    ap.add_argument("--font-size", type=int, default=26)
    ap.add_argument("--lines", type=int, default=2, help="finished caption lines kept on screen")
    ap.add_argument("--no-ui", action="store_true", help="print captions in the terminal only")
    args = ap.parse_args()
    if args.list_mics:
        for dev_id, name in list_mics():
            print(f"{dev_id}\t{name}")
        return

    label = ("any language" if args.source_lang == "auto"
             else LANGUAGES.get(args.source_lang) or WHISPER_LANGUAGES[args.source_lang].title())
    print(f"Loading {args.model} (first run downloads ~3 GB)…", flush=True)
    tr = Translator(args.model, args.source_lang)
    tr.warm_up()

    session = Session(SESSIONS, label, record_audio=args.record)
    print(f"Ready — {label} → English.", flush=True)
    print(f"Saving to {session.dir}{'  (recording audio)' if args.record else ''}", flush=True)

    if args.file:
        source = file_audio(args.file)
    elif args.input == "mic":
        source = mic_audio(args.mic)
    else:
        source = system_audio()
    where = " from the microphone" if args.input == "mic" and not args.file else ""
    p = Pipeline(source, tr, args.partial_every, session, keep_original=args.record)
    p.start()

    def shutdown(*_):
        p.stop.set()
        session.close()
        sys.exit(0)

    signal.signal(signal.SIGINT, shutdown)
    signal.signal(signal.SIGTERM, shutdown)
    try:
        if args.no_ui:
            run_terminal(p)
        else:
            from .overlay import Overlay
            Overlay(p.events, font_size=args.font_size, history=args.lines,
                    status=f"Listening{where} for {label}…", badge=f"{label} → English",
                    recording=args.record).run()
    finally:
        p.stop.set()
        time.sleep(0.2)  # let the worker finish writing the last line
        session.close()
        print(f"Saved session to {session.dir}" if session.saved else "Nothing captured — no session saved.")


if __name__ == "__main__":
    main()
