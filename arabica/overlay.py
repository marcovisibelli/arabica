"""Drives the native caption bar (bin/arabica-overlay) over a JSON-lines pipe."""

from __future__ import annotations

import json
import queue
import subprocess
import threading

from .paths import helper


class Overlay:
    def __init__(self, events: queue.Queue, font_size: int = 26, history: int = 2,
                 status: str = "Arabica · listening…", badge: str = "", recording: bool = False):
        exe = helper("arabica-overlay", "CaptionOverlay.swift")
        self.events = events
        self.proc = subprocess.Popen(
            [str(exe), str(history), str(font_size), status, badge, "rec" if recording else ""],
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
