# Contributing to Arabica

Thanks for helping. Arabica stays small, private and simple: everything runs
on the Mac, with no cloud services and no accounts.

## Good first contributions

- **New spoken languages.** Whisper supports about 100. Add one to
  `LANGUAGES` in `arabica/translator.py` and to `enum Lang` in
  `capture/app/main.swift`, then test it with `scripts/demo.sh`-style audio
  (`say -v <voice> -o test.aiff "…"` and `uv run arabica --from <code> --file test.aiff --no-ui`).
- **Caption languages other than English.** For example, a local translation
  step after Whisper.
- **Accuracy and latency.** Segmentation (`arabica/audio.py`) and
  hallucination filtering (`arabica/translator.py`).
- **README translations**, docs and screenshots.

## Development

```bash
./build.sh                                   # env + helpers + Arabica.app
uv run arabica --no-ui --file some.mp4       # quickest loop for engine changes
./scripts/release.sh 0.0.0-dev               # packages dist/Arabica-macOS-arm64.zip
```

## Pull requests

- Keep each PR focused and describe how you tested it. Paste the caption output.
- Never commit recordings, transcripts or anything from `sessions/`.
- Arabica is GPL-2.0. By contributing, you agree your work is licensed the same way.
