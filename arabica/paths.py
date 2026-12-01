"""Where Arabica finds its helpers and writes sessions.

Running from a source checkout, everything lives in the project folder. The
released Arabica.app sets ARABICA_BIN and ARABICA_SESSIONS because its bundle
is read-only.
"""

from __future__ import annotations

import os
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BIN = Path(os.environ.get("ARABICA_BIN") or ROOT / "bin")
SESSIONS = Path(os.environ.get("ARABICA_SESSIONS") or ROOT / "sessions")


def helper(name: str, source: str) -> Path:
    """Path to a Swift helper, (re)building it from source in a checkout."""
    exe = BIN / name
    src = ROOT / "capture" / source
    if src.exists() and (not exe.exists() or exe.stat().st_mtime < src.stat().st_mtime):
        print(f"Building {name}…", flush=True)
        BIN.mkdir(parents=True, exist_ok=True)
        subprocess.run(["swiftc", "-O", "-o", str(exe), str(src)], check=True)
    if not exe.exists():
        raise FileNotFoundError(f"{exe} is missing — run ./build.sh")
    return exe
