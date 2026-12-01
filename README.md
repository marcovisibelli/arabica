<p align="center">
  <img src="docs/logo.png" width="128" alt="Arabica logo">
</p>

<h1 align="center">Arabica</h1>
<p align="center"><b>Free live captions for your Mac.</b><br>
Arabic or Italian speech in any call or video → English subtitles, in real time, 100% on your Mac.</p>

<p align="center">
  <img src="docs/captions.png" width="820" alt="Arabica caption bar translating Arabic to English">
</p>

---

## What it is

Arabica listens to whatever your Mac is playing (Zoom, Microsoft Teams,
Google Meet, WhatsApp, YouTube and so on) and shows **live English captions**
in a floating bar that stays on top of every window.

- **Free and private.** Speech recognition and translation run locally with
  [Whisper large-v3](https://github.com/openai/whisper) on Apple Silicon via
  [MLX](https://github.com/ml-explore/mlx). No account, no API key, no cloud:
  your calls never leave your Mac.
- **No audio setup.** It captures system audio with Apple's ScreenCaptureKit,
  so there's no virtual audio driver to install and no output routing to change.
- **Arabic, Italian or auto-detect → English.**
- **Live.** A grey draft line updates while someone speaks. When they pause,
  it becomes the final white line, about 1–2 seconds later.
- **Optional recording.** Saves the call audio, a transcript with the original
  text next to the English, and an `.srt` subtitle file that plays in sync
  with the audio.
- **Lives in the menu bar.** Start, stop, choose the language and toggle
  recording without touching the terminal.

<p align="center">
  <img src="docs/control-window.png" width="380" alt="Arabica control window">
  &nbsp;&nbsp;
  <img src="docs/menu.png" width="300" alt="Arabica menu bar menu">
</p>

## Requirements

- A Mac with **Apple Silicon** (M1 or newer) and **macOS 14.2+**.
- About **4 GB of free disk** for the speech model, and 16 GB of RAM recommended.
- [Xcode Command Line Tools](https://developer.apple.com/xcode/resources/)
  (`xcode-select --install`) and [uv](https://docs.astral.sh/uv/)
  (`brew install uv`). `ffmpeg` (`brew install ffmpeg`) is needed only for
  testing with audio files.

## Download and install

```bash
git clone https://github.com/marcovisibelli/arabica.git
cd arabica
./build.sh
open Arabica.app
```

`build.sh` sets up the Python environment, compiles the small Swift helpers,
and builds **Arabica.app**. You can drag the app to `/Applications`, but keep
the cloned folder, because the app runs the engine from there.

The **first start downloads the Whisper model** (about 3 GB, one time only).

### Permission (one time)

The first time you press **Start Captions**, macOS asks to let Arabica use
**Screen & System Audio Recording**. Arabica uses only the audio.

1. Click **Allow**, or turn on **Arabica** in System Settings → Privacy &
   Security → Screen & System Audio Recording.
2. Quit Arabica and open it again.

`build.sh` signs the app with a certificate it creates on your Mac
(*Arabica Local Signing*), so the permission survives rebuilds.

## Test it in 1 minute (no call needed)

macOS can speak Arabic and Italian, so you can test without anyone on the line:

```bash
./scripts/demo.sh            # captions in the floating bar
./scripts/demo.sh --no-ui    # captions in the terminal
```

Real output on an M4 (Whisper isn't perfect: the Arabic says "next
quarter"):

```
▶ Arabic → English
Good morning everyone. Thank you for joining this meeting.
Today we will discuss the project plan for the next week
Do you have any questions?
▶ Italian → English
Good morning everyone, thanks for being here today.
I would like to present the results of the third quarter.
Any questions?
```

To test the live path, open Arabica, press **Start Captions** and play any
Arabic or Italian video on YouTube.

## Use it in a call

1. Click the **captions icon** in the menu bar, or open Arabica.app to show its window.
2. Choose the **spoken language**: Arabic, Italian or Auto-detect.
3. Optionally turn on **Record the call**.
4. Press **Start Captions** and join your call as usual.

Caption bar: **drag** to move · **scroll** to change text size · **double-click** or **×** to close.

> Record only with the consent of the people on the call. Recording laws
> differ by country.

## What gets saved

Each session creates `sessions/<date_time>/` inside the project folder:

| File | When | Contents |
|---|---|---|
| `transcript.txt` | always | English lines with timestamps, plus the original Arabic or Italian text when recording |
| `captions.srt` | always | English subtitles |
| `audio.wav` | with recording on | the call audio (16 kHz mono, about 1.9 MB per minute) |

Open `audio.wav` in VLC or IINA with `captions.srt` to replay the call with subtitles.

## Command line

```bash
uv run arabica                      # Arabic → English, system audio, caption bar
uv run arabica --from it            # Italian → English
uv run arabica --from auto          # detect Arabic or Italian for each sentence
uv run arabica --record             # also save audio + original text
uv run arabica --file meeting.mp4   # caption a recording instead of live audio
uv run arabica --no-ui              # captions in the terminal
uv run arabica --font-size 32 --lines 3
uv run arabica --model mlx-community/whisper-medium-mlx   # faster, a bit less accurate
```

## How it works

```
system audio ─► bin/sysaudio         Swift + ScreenCaptureKit → 16 kHz mono PCM
             ─► segmenter            splits speech on pauses (energy-based)
             ─► Whisper large-v3     MLX, task = translate (ar / it → en)
             ─► bin/arabica-overlay  native floating caption bar
             └► sessions/<date>/     transcript.txt · captions.srt · audio.wav
Arabica.app — menu bar app (SwiftUI) that starts and stops the engine
```

| Path | What |
|---|---|
| `arabica/` | Python engine: audio, segmenter, translator, session recorder |
| `capture/SystemAudioCapture.swift` | system audio capture helper |
| `capture/CaptionOverlay.swift` | floating caption bar |
| `capture/app/` | menu bar app and control window |
| `assets/logo.svg` | logo and app icon source |

## Limits and tips

- **It hears all system audio.** Mute music and other videos during a call.
- Arabic accuracy is best with **Modern Standard Arabic**. Strong dialects
  are harder.
- **Auto-detect** decides the language once per sentence. If you know the
  language in advance, pick it for better results.
- On a Mac with a camera notch and a full menu bar, macOS may hide new menu
  bar icons. Arabica asks for a spot near the clock, and opening Arabica.app
  always shows its window. You can also ⌘-drag the icon wherever you like.
- If Arabica keeps asking for permission although it's switched on, run
  `tccutil reset ScreenCapture local.arabica.menubar` and allow it again.
- Logs: `~/Library/Logs/Arabica.log`.

## License

Arabica is free software, released under the
[GNU General Public License v2.0](LICENSE).

Whisper model weights are © OpenAI (MIT license) and are downloaded from
Hugging Face on first use.
