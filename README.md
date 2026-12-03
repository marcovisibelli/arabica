<p align="center">
  <img src="docs/logo.png" width="120" alt="Arabica logo: free AI live captions and real-time translation for Mac">
</p>

<h1 align="center">Arabica: free AI live captions &amp; real-time translation for Mac</h1>

<p align="center">
  <b>Live English subtitles for any call, meeting or video on your Mac: Zoom, Microsoft Teams, Google Meet, FaceTime, WhatsApp, YouTube and more.</b><br>
  🇸🇦 Arabic · 🇮🇹 Italian · 🇪🇸 Spanish · 🇵🇹 Portuguese · 🇨🇳 Chinese · 🇯🇵 Japanese · 🇬🇧 English, and 🌍 90+ more languages → 🇬🇧 English.<br>
  🎧 System audio or 🎙️ any microphone.<br>
  On-device AI (OpenAI Whisper on Apple Silicon). Free, open source, offline and private.
</p>

<p align="center">
  <b>🇬🇧 English</b> · <a href="docs/i18n/README.it.md">🇮🇹 Italiano</a> · <a href="docs/i18n/README.es.md">🇪🇸 Español</a> · <a href="docs/i18n/README.pt.md">🇵🇹 Português</a> · <a href="docs/i18n/README.ar.md">🇸🇦 العربية</a> · <a href="docs/i18n/README.zh.md">🇨🇳 中文</a> · <a href="docs/i18n/README.ja.md">🇯🇵 日本語</a>
</p>

<p align="center">
  <a href="https://github.com/marcovisibelli/arabica/releases/latest/download/Arabica-macOS-arm64.zip"><img src="https://img.shields.io/badge/Download-Arabica%20for%20Mac-6b3a1f?style=for-the-badge&logo=apple&logoColor=white" alt="Download Arabica for Mac"></a>
</p>

<p align="center">
  <a href="https://github.com/marcovisibelli/arabica/releases/latest"><img src="https://img.shields.io/github/v/release/marcovisibelli/arabica?color=6b3a1f" alt="Latest release"></a>
  <a href="https://github.com/marcovisibelli/arabica/releases"><img src="https://img.shields.io/github/downloads/marcovisibelli/arabica/total?color=6b3a1f" alt="Downloads"></a>
  <img src="https://img.shields.io/badge/macOS-14.2%2B-black?logo=apple" alt="macOS 14.2+">
  <img src="https://img.shields.io/badge/Apple%20Silicon-M1%20%7C%20M2%20%7C%20M3%20%7C%20M4-black" alt="Apple Silicon">
  <img src="https://img.shields.io/badge/AI-on--device-2ea44f" alt="On-device AI">
  <img src="https://img.shields.io/badge/cloud-none-2ea44f" alt="No cloud">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--2.0-blue" alt="GPL-2.0 license"></a>
  <a href="https://github.com/marcovisibelli/arabica/stargazers"><img src="https://img.shields.io/github/stars/marcovisibelli/arabica?style=social" alt="GitHub stars"></a>
</p>

<p align="center">
  <img src="docs/demo.gif" width="860" alt="Arabica translating Arabic speech into live English captions on a Mac">
</p>

**Arabica** is a free **AI live translator for macOS**. It listens to the
audio your Mac is playing (or a microphone you pick), turns speech into **real-time English captions**
with an on-device speech AI, and shows them in a floating subtitle bar on top
of every app. It works in any meeting app, needs no plugin or bot in the
call, and sends nothing to the cloud.

Use it to follow a **meeting in another language**, to watch foreign-language
videos with **live translated subtitles**, to caption a talk, class or
conversation in the room through a **microphone**, or for accessibility: deaf
and hard-of-hearing users get live English captions (English → English
included) for any audio on the Mac.

## Table of contents

- [Features](#features)
- [Download and install](#download-and-install)
- [Quick start](#quick-start)
- [Test it in one minute](#test-it-in-one-minute-no-call-needed)
- [Supported languages and platforms](#supported-languages-and-platforms)
- [What gets saved](#what-gets-saved)
- [Command line](#command-line)
- [How it works](#how-it-works)
- [FAQ](#faq)
- [Known issues](#known-issues)
- [Related projects](#related-projects)
- [Contributing](#contributing) · [License](#license)

## Features

- 🧠 **AI speech translation on your Mac.** OpenAI's
  [Whisper large-v3](https://github.com/openai/whisper) runs locally on
  Apple Silicon through Apple's [MLX](https://github.com/ml-explore/mlx).
- 🔒 **Private and offline.** No account, no API key, no subscription. Your
  audio never leaves your Mac.
- 💬 **Live captions for any app.** Zoom, Microsoft Teams, Google Meet,
  Webex, Slack huddles, FaceTime, WhatsApp, Discord, YouTube, podcasts and
  more.
- 🎧 **No virtual audio driver.** It captures system audio with Apple's
  ScreenCaptureKit, so there's no BlackHole or Loopback to install and no
  sound routing to change.
- 🎙️ **Or a microphone.** Switch **Listen to** to any microphone (built-in,
  USB, AirPods, iPhone) to caption people in the room, a talk or a lecture.
- ⚡ **Real time.** A grey draft line updates while someone speaks. About 1–2
  seconds after they pause, it becomes the final line.
- 🌍 **99 languages → English.** Six are one click away in the menu (Arabic,
  Italian, Spanish, Portuguese, Chinese, Japanese), and every other
  language works through auto-detect or `--from <code>`. Pick **English**
  for English → English live captions (accessibility, noisy calls).
- 📝 **Optional recording.** Saves the call audio, a transcript with the
  original text next to the English, and synced `.srt` subtitles.
- ☕ **Native menu bar app.** Start, stop, pick the language and toggle
  recording in one click. You can move the caption bar and resize its text.

**Popular uses:** [live translation for Zoom](https://marcovisibelli.github.io/arabica/zoom-live-translation-mac.html) ·
[Microsoft Teams](https://marcovisibelli.github.io/arabica/microsoft-teams-live-translation-mac.html) ·
[Google Meet](https://marcovisibelli.github.io/arabica/google-meet-live-translation-mac.html) ·
[YouTube & video subtitles](https://marcovisibelli.github.io/arabica/youtube-translated-subtitles-mac.html) ·
[Arabic → English](https://marcovisibelli.github.io/arabica/arabic-to-english-live-translation.html) ·
[accessibility captions](https://marcovisibelli.github.io/arabica/accessibility-live-captions-mac.html)

<p align="center">
  <img src="docs/captions.png" width="860" alt="Arabica caption bar: live AI translation of an Arabic call into English captions, centered, newest line at the bottom">
</p>

<p align="center">
  <img src="docs/splash.gif" width="520" alt="Arabica: real-time AI translation for every call on your Mac, 99 languages to English">
</p>

<p align="center">
  <img src="docs/control-window.png" width="380" alt="Arabica control window: choose the spoken language, record the call, start live captions">
  &nbsp;&nbsp;
  <img src="docs/menu.png" width="300" alt="Arabica menu bar menu">
</p>

## Download and install

### Option 1: download the app (easiest)

1. **[Download Arabica for Mac](https://github.com/marcovisibelli/arabica/releases/latest/download/Arabica-macOS-arm64.zip)**
   (about 20 MB, Apple Silicon).
2. Unzip it and drag **Arabica.app** to **Applications**.
3. Open it. Arabica isn't notarized by Apple yet, so the first time macOS
   says it can't verify the app. Go to **System Settings → Privacy &
   Security**, scroll down and click **Open Anyway**. You can also run this
   in Terminal:
   ```bash
   xattr -dr com.apple.quarantine /Applications/Arabica.app
   ```
4. Press **Start Captions**. The first start sets up the AI engine for you:
   Python and its packages (about 1 GB, 1–2 minutes), then the Whisper model
   (about 3 GB, one time only).
5. When macOS asks, allow **Screen & System Audio Recording** (Arabica only
   uses the audio). Then quit and reopen Arabica. Using a microphone instead?
   Allow **Microphone** when asked.

### Option 2: build from source

Requires the [Xcode Command Line Tools](https://developer.apple.com/xcode/resources/)
(`xcode-select --install`) and [uv](https://docs.astral.sh/uv/) (`brew install uv`).

```bash
git clone https://github.com/marcovisibelli/arabica.git
cd arabica
./build.sh          # Python environment, Swift helpers and Arabica.app
open Arabica.app
```

`build.sh` signs the app with a local certificate it creates on your Mac,
so the audio permission survives rebuilds.

### Option 3: command line only

```bash
git clone https://github.com/marcovisibelli/arabica.git && cd arabica
uv run arabica --from ar        # captions for whatever your Mac is playing
```

## Quick start

1. Click the ☕ captions icon in the menu bar, or open Arabica.app to show its window.
2. Choose what to **listen to**: system audio (calls, videos) or a microphone.
3. Pick the **spoken language** (English for English captions), or **Auto-detect**.
4. Optionally turn on **Record the call**.
5. Press **Start Captions** and join your call or play your video.

Caption bar: **drag** to move · **scroll** to change text size · **double-click** or **×** to close.

## Test it in one minute (no call needed)

macOS can speak foreign languages, so you can test without anyone on the line
(this needs a source checkout and `brew install ffmpeg`):

```bash
./scripts/demo.sh            # captions in the floating bar
./scripts/demo.sh --no-ui    # captions in the terminal
```

Real output on a MacBook with an M4 chip:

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

Whisper isn't perfect: the Arabic actually says "next *quarter*". Or simply
press **Start Captions** and play a foreign-language YouTube video.

## Supported languages and platforms

Arabica captions **99 spoken languages in English**, every language
OpenAI Whisper supports.

**In the app menu** (tested end to end):

| Spoken language | Captions | CLI flag |
|---|---|---|
| 🇸🇦 🇪🇬 🇦🇪 Arabic | 🇬🇧 English | `--from ar` |
| 🇮🇹 Italian | 🇬🇧 English | `--from it` |
| 🇪🇸 🇲🇽 🇦🇷 Spanish | 🇬🇧 English | `--from es` |
| 🇵🇹 🇧🇷 Portuguese | 🇬🇧 English | `--from pt` |
| 🇨🇳 🇹🇼 🇸🇬 Chinese (Mandarin) | 🇬🇧 English | `--from zh` |
| 🇯🇵 Japanese | 🇬🇧 English | `--from ja` |
| 🇬🇧 🇺🇸 English (live transcription) | 🇬🇧 English | `--from en` |
| 🌐 Auto-detect: any language below | 🇬🇧 English | `--from auto` |

**All other languages:** choose **Auto-detect** in the app, or pass the
language code on the command line. For example, `uv run arabica --from de`
captions German, and `--from ko` captions Korean.

<details>
<summary><b>Full list: all 100 Whisper languages and their codes</b> (click to expand)</summary>

| Language | Code | Language | Code | Language | Code | Language | Code |
|---|---|---|---|---|---|---|---|
| 🇿🇦 Afrikaans | `af` | 🇫🇮 Finnish | `fi` | 🇨🇩 Lingala | `ln` | 🇵🇰 Sindhi | `sd` |
| 🇦🇱 Albanian | `sq` | 🇫🇷 French | `fr` | 🇱🇹 Lithuanian | `lt` | 🇱🇰 Sinhala | `si` |
| 🇪🇹 Amharic | `am` | 🇪🇸 Galician | `gl` | 🇱🇺 Luxembourgish | `lb` | 🇸🇰 Slovak | `sk` |
| 🇸🇦 Arabic | `ar` | 🇬🇪 Georgian | `ka` | 🇲🇰 Macedonian | `mk` | 🇸🇮 Slovenian | `sl` |
| 🇦🇲 Armenian | `hy` | 🇩🇪 German | `de` | 🇲🇬 Malagasy | `mg` | 🇸🇴 Somali | `so` |
| 🇮🇳 Assamese | `as` | 🇬🇷 Greek | `el` | 🇲🇾 Malay | `ms` | 🇪🇸 Spanish | `es` |
| 🇦🇿 Azerbaijani | `az` | 🇮🇳 Gujarati | `gu` | 🇮🇳 Malayalam | `ml` | 🇮🇩 Sundanese | `su` |
| 🇷🇺 Bashkir | `ba` | 🇭🇹 Haitian Creole | `ht` | 🇲🇹 Maltese | `mt` | 🇹🇿 Swahili | `sw` |
| 🇪🇸 Basque | `eu` | 🇳🇬 Hausa | `ha` | 🇳🇿 Maori | `mi` | 🇸🇪 Swedish | `sv` |
| 🇧🇾 Belarusian | `be` | 🇺🇸 Hawaiian | `haw` | 🇮🇳 Marathi | `mr` | 🇵🇭 Tagalog | `tl` |
| 🇧🇩 Bengali | `bn` | 🇮🇱 Hebrew | `he` | 🇲🇳 Mongolian | `mn` | 🇹🇯 Tajik | `tg` |
| 🇧🇦 Bosnian | `bs` | 🇮🇳 Hindi | `hi` | 🇳🇵 Nepali | `ne` | 🇮🇳 Tamil | `ta` |
| 🇫🇷 Breton | `br` | 🇭🇺 Hungarian | `hu` | 🇳🇴 Norwegian | `no` | 🇷🇺 Tatar | `tt` |
| 🇧🇬 Bulgarian | `bg` | 🇮🇸 Icelandic | `is` | 🇳🇴 Norwegian Nynorsk | `nn` | 🇮🇳 Telugu | `te` |
| 🇲🇲 Burmese | `my` | 🇮🇩 Indonesian | `id` | 🇫🇷 Occitan | `oc` | 🇹🇭 Thai | `th` |
| 🇭🇰 Cantonese | `yue` | 🇮🇹 Italian | `it` | 🇦🇫 Pashto | `ps` | 🌐 Tibetan | `bo` |
| 🇦🇩 Catalan | `ca` | 🇯🇵 Japanese | `ja` | 🇮🇷 Persian | `fa` | 🇹🇷 Turkish | `tr` |
| 🇨🇳 Chinese | `zh` | 🇮🇩 Javanese | `jw` | 🇵🇱 Polish | `pl` | 🇹🇲 Turkmen | `tk` |
| 🇭🇷 Croatian | `hr` | 🇮🇳 Kannada | `kn` | 🇵🇹 Portuguese | `pt` | 🇺🇦 Ukrainian | `uk` |
| 🇨🇿 Czech | `cs` | 🇰🇿 Kazakh | `kk` | 🇮🇳 Punjabi | `pa` | 🇵🇰 Urdu | `ur` |
| 🇩🇰 Danish | `da` | 🇰🇭 Khmer | `km` | 🇷🇴 Romanian | `ro` | 🇺🇿 Uzbek | `uz` |
| 🇳🇱 Dutch | `nl` | 🇰🇷 Korean | `ko` | 🇷🇺 Russian | `ru` | 🇻🇳 Vietnamese | `vi` |
| 🇬🇧 English | `en` | 🇱🇦 Lao | `lo` | 🌐 Sanskrit | `sa` | 🏴󠁧󠁢󠁷󠁬󠁳󠁿 Welsh | `cy` |
| 🇪🇪 Estonian | `et` | 🌐 Latin | `la` | 🇷🇸 Serbian | `sr` | 🌐 Yiddish | `yi` |
| 🇫🇴 Faroese | `fo` | 🇱🇻 Latvian | `lv` | 🇿🇼 Shona | `sn` | 🇳🇬 Yoruba | `yo` |

`en` (English) is transcribed rather than translated, so you get English
captions of English speech. Each flag shows one country where the language
is widely spoken; many languages are spoken in several countries. 🌐 marks
languages with no single national flag (Latin, Sanskrit, Tibetan, Yiddish).

</details>

Quality depends on the language. Widely spoken languages (Spanish,
French, German, Italian, Portuguese, Japanese, Chinese, Russian, Korean,
Arabic and others) translate well. Languages with less training data are
less accurate. See the [Whisper paper](https://cdn.openai.com/papers/whisper.pdf)
for per-language results.

| Platform | Status |
|---|---|
| macOS 14.2 Sonoma, 15 Sequoia, 26 Tahoe on Apple Silicon (M1–M4) | ✅ supported |
| Intel Macs | ❌ MLX needs Apple Silicon |
| Windows / Linux | ❌ not yet. See [Related projects](#related-projects) |

Hardware: 16 GB of RAM recommended. On 8 GB Macs, try the lighter
`--model mlx-community/whisper-medium-mlx`. The model needs about 4 GB of disk.

## What gets saved

Each session creates a folder: `~/Documents/Arabica/<date_time>/` for the
downloaded app, or `sessions/<date_time>/` in a source checkout.

| File | When | Contents |
|---|---|---|
| `transcript.txt` | always | timestamped English lines, plus the original-language text when recording |
| `captions.srt` | always | English subtitles |
| `audio.wav` | with recording on | the call audio (16 kHz mono, about 1.9 MB per minute) |

Open `audio.wav` with `captions.srt` in VLC or IINA to replay the call with subtitles.

> Record only with the consent of the people on the call. Recording laws
> differ by country.

## Command line

```bash
uv run arabica --from es            # Spanish → English, live system audio
uv run arabica --from auto          # detect the language for each sentence
uv run arabica --record             # also save audio + original text
uv run arabica --input mic          # listen to the default microphone
uv run arabica --list-mics          # list microphones…
uv run arabica --input mic --mic BuiltInMicrophoneDevice   # …and pick one
uv run arabica --from en            # English → English captions
uv run arabica --file meeting.mp4   # caption a recording instead of live audio
uv run arabica --no-ui              # captions in the terminal
uv run arabica --font-size 32 --lines 3
uv run arabica --model mlx-community/whisper-medium-mlx   # faster, lighter
```

## How it works

```
system audio ─► sysaudio            Swift + ScreenCaptureKit → 16 kHz mono PCM
 (or a mic)                          (--mic: AVFoundation capture of any microphone)
             ─► segmenter           splits speech on pauses (energy-based detection)
             ─► Whisper large-v3    AI speech translation on MLX (task = translate → English;
                                    English speech is transcribed)
             ─► arabica-overlay     native floating caption bar
             └► session folder      transcript.txt · captions.srt · audio.wav
Arabica.app  — SwiftUI menu bar app that installs, starts and stops the engine
```

| Path | What |
|---|---|
| `arabica/` | Python engine: audio, segmenter, AI translator, session recorder |
| `capture/SystemAudioCapture.swift` | system audio (ScreenCaptureKit) and microphone capture |
| `capture/CaptionOverlay.swift` | floating caption bar |
| `capture/app/` | menu bar app and control window (SwiftUI) |
| `scripts/` | demo, release packaging, SVG renderer |

## FAQ

<details>
<summary><b>How do I get live translated captions for Zoom, Teams or Google Meet on a Mac?</b></summary>

Open Arabica, pick the spoken language and press **Start Captions**, then
join your meeting. Arabica captions the Mac's audio output, so it works with
every meeting app, without a plugin or a bot joining the call.
</details>

<details>
<summary><b>Is Arabica really free? Does it use the cloud or an API key?</b></summary>

It's free and open source (GPL-2.0). The AI runs entirely on your Mac, with
no account, no API key and no subscription. Internet is needed only once, to
download the engine and the model.
</details>

<details>
<summary><b>Does it work offline?</b></summary>

Yes. After the first-run download, Arabica works with no internet connection.
</details>

<details>
<summary><b>Do I need BlackHole, Loopback or another virtual audio device?</b></summary>

No. Arabica uses Apple's ScreenCaptureKit to capture system audio directly.
You keep hearing the call normally through your speakers or headphones.
</details>

<details>
<summary><b>Can it caption a microphone instead of system audio?</b></summary>

Yes. In **Listen to**, pick the default microphone or a specific one
(built-in, USB, AirPods, iPhone). Useful for in-person meetings, lectures and
talks. macOS asks for **Microphone** permission the first time. Command line:
`uv run arabica --input mic` (see `--list-mics` and `--mic <id>`).
</details>

<details>
<summary><b>Which AI model does it use? How accurate is it?</b></summary>

OpenAI Whisper large-v3, run with MLX on the Apple Silicon GPU. It works best
on clear speech. Strong regional dialects, overlapping speakers and noisy
audio reduce accuracy, and translations can contain mistakes (see the demo
above).
</details>

<details>
<summary><b>Which languages does Arabica support?</b></summary>

99 spoken languages, all captioned in English. Arabic, Italian, Spanish,
Portuguese, Chinese, Japanese and English (English → English captions) are
in the app menu. German, French, Korean,
Russian, Hindi, Turkish, Dutch, Polish, Ukrainian, Vietnamese, Indonesian,
Hebrew, Persian, Urdu and every other Whisper language work through
**Auto-detect** or `--from <code>`. See the
[full list](#supported-languages-and-platforms).
</details>

<details>
<summary><b>Can it translate into languages other than English?</b></summary>

Not yet. Whisper's built-in translation outputs English. Other target
languages are on the roadmap. Contributions are welcome.
</details>

<details>
<summary><b>Can I record the meeting and get a transcript?</b></summary>

Yes. Turn on **Record the call** to save the audio, a transcript with both the
original text and the English, and an `.srt` subtitle file.
</details>

<details>
<summary><b>macOS keeps saying Arabica needs permission, but it's already enabled.</b></summary>

The permission belongs to an older copy of the app. Run
`tccutil reset ScreenCapture io.github.marcovisibelli.arabica` (or
`local.arabica.menubar` for source builds), then allow it again and reopen Arabica.
</details>

## Known issues

- **It hears all system audio.** Mute music and notifications during a call,
  or switch **Listen to** to a microphone.
- Captions appear after a short pause. Long monologues with no pauses are cut
  every 12 seconds.
- **Auto-detect** decides the language once per sentence. Choosing the language
  explicitly is more reliable.
- On a Mac with a camera notch and a crowded menu bar, macOS can hide new
  menu bar icons. Arabica asks for a spot near the clock, and opening the app
  always shows its window.
- The downloadable app isn't notarized yet, so you'll see the Gatekeeper
  "Open Anyway" step on first launch.
- Logs: `~/Library/Logs/Arabica.log`.

## Related projects

Arabica builds on [OpenAI Whisper](https://github.com/openai/whisper),
[MLX](https://github.com/ml-explore/mlx) and
[mlx-whisper](https://github.com/ml-explore/mlx-examples/tree/main/whisper),
and uses [uv](https://github.com/astral-sh/uv) to set up the engine.

Other open-source live caption and translation tools worth a look:
[Buzz](https://github.com/chidiwilliams/buzz) (Whisper transcription app),
[LocalVocal](https://github.com/locaal-ai/obs-localvocal) (live captions for OBS),
[whispering](https://github.com/Sharrnah/whispering) (live speech translation),
[LiveTranslate](https://github.com/TheDeathDragon/LiveTranslate) (Windows).

## Contributing

💬 Questions, ideas or want to show how you use Arabica? Join
[GitHub Discussions](https://github.com/marcovisibelli/arabica/discussions).

Issues and pull requests are welcome, especially new languages, other caption
languages, Intel or Windows ports, and translations of this README. See
[CONTRIBUTING.md](CONTRIBUTING.md) and the
[Code of Conduct](CODE_OF_CONDUCT.md).

If Arabica helps you follow a meeting, **please ⭐ star the repo**. It helps
other people find it.

## License

Arabica is free software, released under the
[GNU General Public License v2.0](LICENSE).
Whisper model weights © OpenAI (MIT). The downloadable app bundles
[uv](https://github.com/astral-sh/uv) (MIT / Apache-2.0).

<sub>Keywords: live captions mac, real-time translation mac, live subtitles zoom, teams live translation, google meet translated captions, AI meeting translator, offline speech translation, whisper mac app, apple silicon transcription, arabic to english live translation, spanish to english live translation, german to english live captions, french to english live translation, korean to english subtitles, russian to english live translation, hindi to english captions, chinese to english subtitles, japanese to english live captions, accessibility captions for deaf and hard of hearing.</sub>
