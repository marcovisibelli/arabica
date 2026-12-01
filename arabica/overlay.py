"""Drives the native caption bar (bin/arabica-overlay) over a JSON-lines pipe."""

from __future__ import annotations

import json
import queue
import subprocess
import threading
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HELPER = ROOT / "bin" / "arabica-overlay"
SOURCE = ROOT / "capture" / "CaptionOverlay.swift"


def ensure_built() -> None:
    if not HELPER.exists() or HELPER.stat().st_mtime < SOURCE.stat().st_mtime:
        print("Building caption overlay…")
        subprocess.run(["swiftc", "-O", "-o", str(HELPER), str(SOURCE)], check=True)


class Overlay:
    def __init__(self, events: queue.Queue, font_size: int = 26, history: int = 2,
                 status: str = "Arabica · listening…", badge: str = "", recording: bool = False):
        ensure_built()
        self.events = events
        self.proc = subprocess.Popen(
            [str(HELPER), str(history), str(font_size), status, badge, "rec" if recording else ""],
            stdin=subprocess.PIPE, text=True, encoding="utf-8",
        )

    def _pump(self):
        while self.proc.poll() is None:
            try:
                kind, text = self.events.get(timeout=0.3)
            except queue.Empty:
                continue
            if kind == "eof":
                continue  # keep the last captions on screen until the user closes it
            if kind == "error":
                kind, text = "status", f"⚠ {text}"
            try:
                self.proc.stdin.write(json.dumps({"type": kind, "text": text}) + "\n")
                self.proc.stdin.flush()
            except (BrokenPipeError, OSError):
                return

    def run(self):
        threading.Thread(target=self._pump, daemon=True).start()
        try:
            self.proc.wait()  # returns when the user closes the caption bar
        except KeyboardInterrupt:
            self.proc.terminate()
