"""Generates the SEO landing pages in docs/ (GitHub Pages) plus sitemap.xml.

    python3 scripts/gen_pages.py

Each page targets one search intent ("live translation for Zoom on Mac",
"Arabic to English live captions", …) with honest, specific content and links
back to the download and the main page.
"""

from __future__ import annotations

import html
import json
from datetime import date
from pathlib import Path

SITE = "https://marcovisibelli.github.io/arabica/"
DOWNLOAD = "https://github.com/marcovisibelli/arabica/releases/latest/download/Arabica-macOS-arm64.zip"
REPO = "https://github.com/marcovisibelli/arabica"
DOCS = Path(__file__).resolve().parent.parent / "docs"

STEPS_APP = [
    "Open Arabica from the menu bar (☕ captions icon).",
    "Choose the spoken language, or Auto-detect.",
    "Press <b>Start Captions</b>.",
]

PAGES = [
    {
        "slug": "zoom-live-translation-mac",
        "title": "Free live translation & captions for Zoom on Mac",
        "h1": "Live translated captions for Zoom on your Mac, free",
        "desc": "Get live English subtitles in any Zoom meeting on macOS, with no bot or plugin. On-device AI translates 99 languages. Free and open source.",
        "app": "Zoom",
        "intro": "Arabica adds real-time English captions to Zoom meetings on a Mac. It listens to the meeting audio your Mac plays, so it doesn't need to join the call, doesn't need host permission and works in every Zoom meeting, including ones you don't organise.",
        "steps": STEPS_APP + ["Join your Zoom meeting. Captions appear in a floating bar above the Zoom window."],
        "faq": [
            ("Does the meeting host need to enable anything?", "No. Arabica works on your Mac only, from the audio you hear. Nothing is added to the meeting and other participants see nothing."),
            ("Does it work with Zoom's own captions turned off?", "Yes. Arabica doesn't use Zoom's captions; it runs its own on-device speech AI."),
            ("Can I save a transcript of the Zoom call?", "Turn on <i>Record the call</i> to save the audio, a transcript with the original text and English, and an .srt subtitle file. Ask participants for consent first."),
        ],
    },
    {
        "slug": "microsoft-teams-live-translation-mac",
        "title": "Free live translation & captions for Microsoft Teams on Mac",
        "h1": "Live translated captions for Microsoft Teams on Mac",
        "desc": "Real-time English subtitles for Microsoft Teams calls on macOS, without Teams Premium. On-device AI, 99 languages, free and open source.",
        "app": "Microsoft Teams",
        "intro": "Arabica shows live English captions for Microsoft Teams meetings on a Mac, translated by an AI model that runs on your own computer. It doesn't need a Teams Premium licence or an admin setting, because it works from the audio your Mac plays.",
        "steps": STEPS_APP + ["Join the Teams meeting in the desktop app or the browser."],
        "faq": [
            ("Do I need Teams Premium for translated captions?", "Not with Arabica. It works with any Teams account because it captions the audio on your Mac."),
            ("Does it work with Teams in the browser?", "Yes. Arabica captures system audio, so the Teams app, Teams in Safari and Teams in Chrome all work."),
            ("Is the meeting audio sent anywhere?", "No. Speech recognition and translation run on your Mac. Nothing is uploaded."),
        ],
    },
    {
        "slug": "google-meet-live-translation-mac",
        "title": "Free live translated captions for Google Meet on Mac",
        "h1": "Live translated captions for Google Meet on Mac",
        "desc": "Live English subtitles for Google Meet calls in any language, on macOS. Works in any browser, no extension. On-device AI, free and open source.",
        "app": "Google Meet",
        "intro": "Arabica adds live English captions to Google Meet on a Mac, in any browser and without a Chrome extension. The on-device AI understands 99 languages, so you can follow a Meet call in Arabic, Spanish, Japanese and more.",
        "steps": STEPS_APP + ["Join your Google Meet call in Safari, Chrome, Arc, Firefox or any browser."],
        "faq": [
            ("Do I need a paid Google Workspace plan?", "No. Arabica works with any Google Meet call, including free accounts."),
            ("Is there a browser extension to install?", "No. Arabica is a Mac app that captions system audio, so it works with every browser."),
            ("Which languages can it translate?", "99 spoken languages, captioned in English. Arabic, Italian, Spanish, Portuguese, Chinese and Japanese are in the menu; the rest work through Auto-detect."),
        ],
    },
    {
        "slug": "youtube-translated-subtitles-mac",
        "title": "Live English subtitles for any video on Mac (YouTube & more)",
        "h1": "Live English subtitles for YouTube and any video on your Mac",
        "desc": "Watch YouTube, podcasts and videos in any language with live English subtitles on macOS. On-device AI, works offline, free and open source.",
        "app": "YouTube and video players",
        "intro": "Arabica turns any foreign-language video on your Mac into a subtitled one: YouTube, Vimeo, podcasts, lectures, local video files. Captions appear live in a floating bar, translated into English by an AI model running on your Mac.",
        "steps": STEPS_APP + ["Play the video in any browser or player."],
        "faq": [
            ("Does it work when a video has no subtitles?", "Yes. That's what it's for: Arabica listens to the audio and generates English subtitles itself."),
            ("Can I save the subtitles as a file?", "Every session saves a captions.srt subtitle file and a transcript."),
            ("Does it work offline?", "Yes, after the first-run download. Local video files can be captioned with no internet connection."),
        ],
    },
    {
        "slug": "arabic-to-english-live-translation",
        "title": "Arabic to English live translation on Mac: free, on-device",
        "h1": "Arabic to English live translation on your Mac",
        "desc": "Translate Arabic speech to English captions in real time on macOS, in calls, meetings and videos. On-device AI, private, free and open source.",
        "app": "Arabic calls and videos",
        "intro": "Arabica was built to follow Arabic calls. It translates spoken Arabic into live English captions for Zoom, Teams, Google Meet, WhatsApp calls, news and YouTube, with an AI model (Whisper large-v3) running privately on your Mac.",
        "steps": ["Open Arabica and choose <b>Arabic</b>.", "Press <b>Start Captions</b>.", "Join the call or play the video. Captions appear within about 1–2 seconds of each sentence."],
        "faq": [
            ("Does it understand Arabic dialects?", "It works best with Modern Standard Arabic and clear speech. Strong regional dialects are less accurate."),
            ("Can I keep the Arabic text too?", "With <i>Record the call</i> on, the transcript has the original Arabic next to each English line."),
            ("Is it free?", "Yes. Arabica is free, open source (GPL-2.0) and needs no account or subscription."),
        ],
    },
    {
        "slug": "accessibility-live-captions-mac",
        "title": "Live captions for deaf & hard-of-hearing users on Mac: any app",
        "h1": "Live captions for any audio on your Mac",
        "desc": "Free live captions for deaf and hard-of-hearing Mac users, in every app: calls, videos, podcasts. 99 languages to English, on-device and private.",
        "app": "any app",
        "intro": "Arabica captions everything your Mac plays (calls, videos, podcasts, lectures) in a large, movable caption bar. Foreign-language speech is translated to English; English speech is transcribed. It runs on your Mac, so it's private and works offline.",
        "steps": ["Open Arabica and choose the spoken language (or Auto-detect).", "Press <b>Start Captions</b>.", "Scroll on the caption bar to make the text bigger; drag it where you like."],
        "faq": [
            ("Can I make the captions bigger?", "Yes. Scroll on the caption bar to change the text size, or start with <code>--font-size</code> from the command line."),
            ("Does it caption English speech?", "Yes. Choose Auto-detect, or run <code>--from en</code> on the command line, to get English captions of English audio."),
            ("Is my audio private?", "Yes. All speech processing happens on your Mac, and nothing is uploaded."),
        ],
    },
]

CSS = """:root{--bg:#faf5ee;--fg:#2a160b;--muted:#7a5a40;--card:#fff;--accent:#6b3a1f;--line:#ead9c3}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){--bg:#1b110b;--fg:#f7ecdd;--muted:#c9a882;--card:#26180f;--accent:#c98b5a;--line:#3a2618}}
:root[data-theme="dark"]{--bg:#1b110b;--fg:#f7ecdd;--muted:#c9a882;--card:#26180f;--accent:#c98b5a;--line:#3a2618}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--fg);font:17px/1.6 -apple-system,BlinkMacSystemFont,"Segoe UI",Helvetica,Arial,sans-serif}
main{max-width:820px;margin:0 auto;padding:40px 16px 64px}a{color:var(--accent)}
nav{font-size:14px;margin-bottom:24px}h1{font-size:clamp(28px,4.6vw,42px);line-height:1.15;margin:8px 0 14px}
.lead{font-size:19px;color:var(--muted)}.cta{display:inline-block;background:var(--accent);color:#fff!important;text-decoration:none;padding:13px 24px;border-radius:12px;font-weight:600;margin:12px 0}
img{max-width:100%;height:auto;border-radius:12px}h2{margin-top:40px}
details{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px 18px;margin:10px 0}summary{font-weight:600;cursor:pointer}
.more{display:flex;flex-wrap:wrap;gap:8px}.more a{background:var(--card);border:1px solid var(--line);border-radius:999px;padding:6px 14px;text-decoration:none;font-size:14px}
footer{margin-top:48px;color:var(--muted);font-size:14px}"""


def page(p: dict) -> str:
    url = SITE + p["slug"] + ".html"
    faq_ld = {"@context": "https://schema.org", "@type": "FAQPage", "mainEntity": [
        {"@type": "Question", "name": q, "acceptedAnswer": {"@type": "Answer", "text": a}} for q, a in p["faq"]]}
    app_ld = {"@context": "https://schema.org", "@type": "SoftwareApplication", "name": "Arabica",
              "operatingSystem": "macOS 14.2+ (Apple Silicon)", "applicationCategory": "MultimediaApplication",
              "offers": {"@type": "Offer", "price": "0", "priceCurrency": "USD"}, "downloadUrl": DOWNLOAD}
    steps = "\n".join(f"  <li>{s}</li>" for s in p["steps"])
    faqs = "\n".join(f"<details><summary>{html.escape(q)}</summary><p>{a}</p></details>" for q, a in p["faq"])
    others = "\n".join(f'  <a href="{o["slug"]}.html">{html.escape(o["title"].split(" on Mac")[0].split(":")[0])}</a>'
                       for o in PAGES if o is not p)
    return f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{html.escape(p["title"])} | Arabica</title>
<meta name="description" content="{html.escape(p["desc"])}">
<link rel="canonical" href="{url}">
<link rel="icon" href="logo.png">
<meta property="og:type" content="article">
<meta property="og:title" content="{html.escape(p["title"])}">
<meta property="og:description" content="{html.escape(p["desc"])}">
<meta property="og:image" content="{SITE}social-preview.png">
<meta property="og:url" content="{url}">
<meta name="twitter:card" content="summary_large_image">
<script type="application/ld+json">{json.dumps(faq_ld)}</script>
<script type="application/ld+json">{json.dumps(app_ld)}</script>
<style>{CSS}</style>
</head>
<body>
<main>
<nav><a href="./">☕ Arabica</a> › {html.escape(p["app"])}</nav>
<h1>{html.escape(p["h1"])}</h1>
<p class="lead">{p["intro"]}</p>
<a class="cta" href="{DOWNLOAD}">⬇ Download Arabica for Mac (free)</a>
<p><img src="demo.gif" width="820" alt="Arabica showing live English captions on a Mac"></p>

<h2>How to use it with {html.escape(p["app"])}</h2>
<ol>
{steps}
</ol>
<p>First time? Unzip, move Arabica to Applications, then allow <i>Open Anyway</i> in System Settings → Privacy &amp; Security, and allow <i>Screen &amp; System Audio Recording</i> when asked. The first start downloads the AI model (about 4 GB, once).</p>

<h2>Why Arabica</h2>
<ul>
  <li><b>On-device AI:</b> OpenAI Whisper large-v3 on Apple Silicon (MLX). Nothing leaves your Mac.</li>
  <li><b>99 languages → English</b>, including 🇸🇦 Arabic, 🇮🇹 Italian, 🇪🇸 Spanish, 🇵🇹 Portuguese, 🇨🇳 Chinese, 🇯🇵 Japanese, 🇩🇪 German, 🇫🇷 French and 🇰🇷 Korean.</li>
  <li><b>No drivers, no plugins, no bots:</b> it captures system audio with ScreenCaptureKit.</li>
  <li><b>Free and open source</b> (GPL-2.0): no account, no subscription.</li>
</ul>

<h2>FAQ</h2>
{faqs}

<h2>More ways to use Arabica</h2>
<div class="more">
{others}
</div>

<footer>Arabica is free software · <a href="{REPO}">Source code on GitHub</a> · If it helps you, please ⭐ star the repo.</footer>
</main>
</body>
</html>
"""


def main() -> None:
    for p in PAGES:
        (DOCS / f"{p['slug']}.html").write_text(page(p), encoding="utf-8")
    today = date.today().isoformat()
    urls = [SITE] + [SITE + p["slug"] + ".html" for p in PAGES]
    (DOCS / "sitemap.xml").write_text(
        '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        + "".join(f"  <url><loc>{u}</loc><lastmod>{today}</lastmod></url>\n" for u in urls)
        + "</urlset>\n", encoding="utf-8")
    (DOCS / "robots.txt").write_text(f"User-agent: *\nAllow: /\nSitemap: {SITE}sitemap.xml\n", encoding="utf-8")
    print(f"wrote {len(PAGES)} pages + sitemap.xml + robots.txt")


if __name__ == "__main__":
    main()
