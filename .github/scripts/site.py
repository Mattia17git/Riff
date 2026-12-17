import html
import re
import json
import os
import pathlib
import plistlib
import shutil
import urllib.parse
import zipfile
from datetime import datetime, timezone

dist = pathlib.Path("dist")
site = pathlib.Path("site")
site.mkdir(exist_ok=True)

repository = os.environ["REPOSITORY"]
owner, name = repository.split("/", 1)
base = f"https://{owner.lower()}.github.io/{name}/"
notes = os.environ.get("NOTES", "").strip().splitlines()
summary = notes[0].strip() if notes and notes[0].strip() else "New build of Riff."

files = sorted(dist.glob("*")) if dist.exists() else []
ipa_path = next((item for item in files if item.suffix == ".ipa" and "signed" not in item.name), None)
signed_path = next((item for item in files if item.suffix == ".ipa" and "signed" in item.name), None)
apk_path = next((item for item in files if item.suffix == ".apk"), None)

version = re.search(r'MARKETING_VERSION:\s*"?([0-9.]+)', pathlib.Path("project.yml").read_text()).group(1)
build = os.environ.get("BUILD", "").strip()
if not build:
    for item in (ipa_path, apk_path):
        match = re.search(r"-(\d+)\.(ipa|apk)$", item.name) if item else None
        if match:
            build = match.group(1)
            break
build = build or "1"
minimum = "17.0"
bundle = "app.riff.guitar"
privacy = {}

if ipa_path:
    with zipfile.ZipFile(ipa_path) as archive:
        info_path = next(item for item in archive.namelist() if item.count("/") == 2 and item.endswith(".app/Info.plist"))
        info = plistlib.loads(archive.read(info_path))
    bundle = info["CFBundleIdentifier"]
    version = info["CFBundleShortVersionString"]
    build = str(info["CFBundleVersion"])
    minimum = info.get("MinimumOSVersion", minimum)
    privacy = {key: value for key, value in info.items() if key.startswith("NS") and key.endswith("UsageDescription")}
    shutil.copy(ipa_path, site / "Riff.ipa")

if apk_path:
    shutil.copy(apk_path, site / "Riff.apk")

shutil.copy(pathlib.Path("docs/assets/icon.png"), site / "icon.png")
(site / ".nojekyll").write_text("")

now = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
ipa_url = base + "Riff.ipa"
apk_url = base + "Riff.apk"
icon_url = base + "icon.png"
description = (
    "Pick any song and Riff shows you how to play it on guitar: chords, key, tempo, capo, tuning, "
    "strumming and synced lyrics. It also has a tuner, a chord library and a metronome."
)

if ipa_path:
    size = (site / "Riff.ipa").stat().st_size
    source = {
        "name": "Riff",
        "identifier": f"io.github.{owner.lower()}.riff",
        "subtitle": "Every song, ready to play.",
        "description": description,
        "iconURL": icon_url,
        "website": base,
        "tintColor": "#000000",
        "apps": [
            {
                "name": "Riff",
                "bundleIdentifier": bundle,
                "developerName": owner,
                "subtitle": "Chords, capo and tuning for any song.",
                "localizedDescription": description,
                "iconURL": icon_url,
                "tintColor": "#000000",
                "category": "entertainment",
                "screenshots": [],
                "versions": [
                    {
                        "version": version,
                        "buildVersion": build,
                        "date": now,
                        "localizedDescription": summary,
                        "downloadURL": ipa_url,
                        "size": size,
                        "minOSVersion": minimum,
                    }
                ],
                "appPermissions": {"entitlements": [], "privacy": privacy},
                "version": version,
                "versionDate": now,
                "versionDescription": summary,
                "downloadURL": ipa_url,
                "size": size,
            }
        ],
        "news": [],
    }
    (site / "apps.json").write_text(json.dumps(source, indent=2, ensure_ascii=False), encoding="utf-8")

update = {
    "version": version,
    "build": int(build),
    "date": now,
    "notes": summary,
    "ipa": ipa_url if ipa_path else None,
    "apk": apk_url if apk_path else None,
    "signed": bool(signed_path),
}
(site / "update.json").write_text(json.dumps(update, indent=2, ensure_ascii=False), encoding="utf-8")


def encoded(url):
    return urllib.parse.quote(url, safe="")


for screen in ["welcome", "discover", "song", "tuner", "chords", "lyrics"]:
    source_file = pathlib.Path(f"docs/assets/screen-{screen}.svg")
    if source_file.exists():
        shutil.copy(source_file, site / f"screen-{screen}.svg")

icons = {
    "install": '<path d="M12 3v12m0 0l-5-5m5 5l5-5M5 21h14" />',
    "altstore": '<path d="M12 3l9 16H3z" />',
    "sidestore": '<rect x="4" y="4" width="16" height="16" rx="4" /><path d="M9 12h6" />',
    "trollstore": '<circle cx="12" cy="12" r="8" /><path d="M9 12l2 2 4-4" />',
    "download": '<path d="M12 4v10m0 0l-4-4m4 4l4-4M6 20h12" />',
}

ios_buttons = []
if signed_path:
    shutil.copy(signed_path, site / "Riff-signed.ipa")
    manifest = {
        "items": [
            {
                "assets": [
                    {"kind": "software-package", "url": base + "Riff-signed.ipa"},
                    {"kind": "display-image", "url": icon_url},
                    {"kind": "full-size-image", "url": icon_url},
                ],
                "metadata": {"bundle-identifier": bundle, "bundle-version": version, "kind": "software", "title": "Riff"},
            }
        ]
    }
    with open(site / "manifest.plist", "wb") as handle:
        plistlib.dump(manifest, handle)
    ios_buttons.append(("Install", "itms-services://?action=download-manifest&url=" + encoded(base + "manifest.plist"), "Native iOS install", "install"))

if ipa_path:
    ios_buttons += [
        ("AltStore", "altstore://source?url=" + encoded(base + "apps.json"), "Adds the source, updates included", "altstore"),
        ("SideStore", "sidestore://source?url=" + encoded(base + "apps.json"), "Adds the source, updates included", "sidestore"),
        ("TrollStore", "apple-magnifier://install?url=" + encoded(ipa_url), "Permanent install in one tap", "trollstore"),
        ("Download IPA", ipa_url, "For Sideloadly or any other tool", "download"),
    ]

android_buttons = []
if apk_path:
    android_buttons += [
        ("Download APK", apk_url, "Android 8 or later, Material You on Android 12", "android"),
        ("Obtainium", "obtainium://add/" + f"https://github.com/{repository}", "Installs Riff and keeps it updated", "obtainium"),
    ]

icons["android"] = '<path d="M7 10h10v8a1 1 0 0 1-1 1H8a1 1 0 0 1-1-1zM7 9a5 5 0 0 1 10 0M9 6L8 4m7 2l1-2" /><circle cx="10" cy="7.5" r=".5" /><circle cx="14" cy="7.5" r=".5" />'

logos = {
    "altstore": "https://github.com/altstoreio.png?size=120",
    "sidestore": "https://github.com/SideStore.png?size=120",
    "trollstore": "https://raw.githubusercontent.com/opa334/TrollStore/main/TrollStore/Resources/AppIcon60x60@2x.png",
    "obtainium": "https://raw.githubusercontent.com/ImranR98/Obtainium/main/assets/graphics/icon_small.png",
}


def button(label, link, hint, icon, primary):
    if icon in logos:
        art = f'<img class="logo" src="{logos[icon]}" alt="" loading="lazy">'
    else:
        art = f'<svg viewBox="0 0 24 24" aria-hidden="true">{icons[icon]}</svg>'
    return f"""        <a class="btn{' primary' if primary else ''}" href="{html.escape(link)}">
          {art}
          <span><b>{html.escape(label)}</b><small>{html.escape(hint)}</small></span>
          <i>›</i>
        </a>"""

ios_rows = "\n".join(button(label, link, hint, icon, index == 0) for index, (label, link, hint, icon) in enumerate(ios_buttons))
android_rows = "\n".join(button(label, link, hint, icon, index == 0) for index, (label, link, hint, icon) in enumerate(android_buttons))
sections = ""
if ios_rows:
    sections += f"""    <section class="platform" id="ios">
      <h2>iPhone</h2>
{ios_rows}
    </section>
"""
if android_rows:
    sections += f"""    <section class="platform" id="android">
      <h2>Android</h2>
{android_rows}
    </section>
"""
shots = "\n".join(
    f'        <img src="screen-{screen}.svg" alt="{screen}" loading="lazy">'
    for screen in ["song", "tuner", "chords", "discover", "lyrics", "welcome"]
    if (site / f"screen-{screen}.svg").exists()
)
features = [
    ("Chords for any song", "Key, tempo and chords, read on your phone from a short preview."),
    ("Capo and tuning", "Which fret, which strings, and the easiest way to play it."),
    ("Tuner", "Auto string detection, 10 tunings and reference tones."),
    ("Synced lyrics", "Lyrics follow your Spotify playback line by line."),
]
feature_rows = "\n".join(
    f"""        <div class="feature"><b>{html.escape(title)}</b><span>{html.escape(text)}</span></div>"""
    for title, text in features
)

page = f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
  <meta name="color-scheme" content="dark">
  <meta name="theme-color" content="#000000">
  <title>Install Riff</title>
  <meta name="description" content="Every song, ready to play.">
  <meta property="og:title" content="Riff">
  <meta property="og:description" content="Every song, ready to play.">
  <meta property="og:image" content="{html.escape(icon_url)}">
  <link rel="apple-touch-icon" href="icon.png">
  <link rel="icon" href="icon.png">
  <style>
    * {{ box-sizing: border-box; margin: 0; }}
    html {{ background: #000; overflow-x: hidden; }}
    body {{ color: #f5f5f7; font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", "Segoe UI", Roboto, sans-serif; -webkit-font-smoothing: antialiased; }}
    main {{ max-width: 520px; margin: 0 auto; padding: calc(env(safe-area-inset-top) + 48px) 20px 48px; }}
    .hero {{ text-align: center; position: relative; }}
    .hero::before {{ content: ""; position: absolute; left: 50%; top: -40px; width: 320px; height: 320px; transform: translateX(-50%); background: radial-gradient(circle, rgba(255,255,255,0.10), transparent 65%); pointer-events: none; }}
    .icon {{ position: relative; width: 120px; height: 120px; border-radius: 28px; box-shadow: 0 0 0 1px rgba(255,255,255,0.12), 0 20px 50px rgba(0,0,0,0.6); }}
    h1 {{ font-size: 56px; font-weight: 800; letter-spacing: -2px; margin-top: 22px; }}
    .tagline {{ font-size: 21px; color: #a1a1a6; margin-top: 6px; }}
    .meta {{ display: inline-flex; gap: 8px; margin-top: 18px; flex-wrap: wrap; justify-content: center; }}
    .pill {{ font-size: 13px; font-weight: 600; color: #d1d1d6; border: 1px solid #2c2c2e; border-radius: 999px; padding: 6px 12px; }}
    .shots {{ display: flex; gap: 14px; overflow-x: auto; scroll-snap-type: x mandatory; margin: 40px -20px 0; padding: 0 20px 8px; scrollbar-width: none; }}
    .shots::-webkit-scrollbar {{ display: none; }}
    .shots img {{ width: 200px; flex: none; scroll-snap-align: center; border-radius: 30px; }}
    h2 {{ font-size: 13px; font-weight: 700; color: #8e8e93; text-transform: uppercase; letter-spacing: 1.2px; margin: 44px 4px 14px; }}
    .btn {{ display: flex; align-items: center; gap: 14px; text-decoration: none; color: inherit; background: #111; border: 1px solid #242426; border-radius: 20px; padding: 16px; margin-bottom: 10px; transition: transform .15s ease, background .15s ease; }}
    .btn:active {{ transform: scale(.98); background: #1a1a1a; }}
    .btn svg {{ width: 40px; height: 40px; padding: 9px; border-radius: 12px; background: #1f1f21; fill: none; stroke: #fff; stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; flex: none; }}
    .btn .logo {{ width: 40px; height: 40px; border-radius: 10px; flex: none; object-fit: cover; box-shadow: 0 0 0 1px rgba(255,255,255,0.08); }}
    .btn span {{ flex: 1; display: flex; flex-direction: column; }}
    .btn b {{ font-size: 17px; }}
    .btn small {{ font-size: 13px; color: #8e8e93; margin-top: 2px; }}
    .btn i {{ font-style: normal; font-size: 26px; color: #48484a; }}
    .btn.primary {{ background: #f5f5f7; color: #000; border-color: #f5f5f7; }}
    .btn.primary svg {{ background: #000; stroke: #fff; }}
    .btn.primary small {{ color: #48484a; }}
    .btn.primary i {{ color: #8e8e93; }}
    .features {{ display: grid; grid-template-columns: 1fr 1fr; gap: 10px; }}
    .feature {{ background: #111; border: 1px solid #242426; border-radius: 18px; padding: 16px; display: flex; flex-direction: column; gap: 6px; }}
    .feature b {{ font-size: 15px; }}
    .feature span {{ font-size: 13px; color: #8e8e93; line-height: 1.4; }}
    .steps {{ counter-reset: step; display: grid; gap: 10px; }}
    .step {{ display: flex; gap: 14px; align-items: flex-start; font-size: 15px; color: #d1d1d6; line-height: 1.45; }}
    .step::before {{ counter-increment: step; content: counter(step); flex: none; width: 28px; height: 28px; border-radius: 50%; background: #f5f5f7; color: #000; font-weight: 800; font-size: 14px; display: grid; place-items: center; }}
    footer {{ text-align: center; color: #636366; font-size: 13px; margin-top: 48px; line-height: 1.6; }}
    footer a {{ color: #d1d1d6; text-decoration: none; border-bottom: 1px solid #3a3a3c; }}
    .desktop-note {{ display: none; }}
    @media (min-width: 960px) {{
      main {{ max-width: 1180px; padding: 72px 48px; display: grid; grid-template-columns: 440px 1fr; column-gap: 72px; align-items: start; }}
      .left {{ position: sticky; top: 48px; }}
      .hero {{ text-align: left; }}
      .hero::before {{ left: 60px; }}
      .meta {{ justify-content: flex-start; }}
      .desktop-note {{ display: flex; gap: 12px; align-items: center; background: #111; border: 1px solid #242426; border-radius: 16px; padding: 14px 16px; margin-top: 28px; font-size: 14px; color: #a1a1a6; }}
      .desktop-note svg {{ width: 22px; height: 22px; flex: none; fill: none; stroke: #f5f5f7; stroke-width: 1.8; }}
      .right {{ grid-row: 1 / span 2; grid-column: 2; }}
      .shots {{ display: grid; grid-template-columns: repeat(3, 1fr); gap: 22px; overflow: visible; margin: 0; padding: 0; }}
      .shots img {{ width: 100%; }}
      .features {{ grid-template-columns: repeat(4, 1fr); }}
      footer {{ grid-column: 1 / span 2; }}
      .btn:hover {{ background: #1a1a1a; }}
      .btn.primary:hover {{ background: #fff; }}
    }}
  </style>
</head>
<body>
  <main>
    <div class="left">
    <section class="hero">
      <img class="icon" src="icon.png" alt="Riff">
      <h1>Riff</h1>
      <p class="tagline">Every song, ready to play.</p>
      <div class="meta">
        <span class="pill">Version {html.escape(version)}</span>
        <span class="pill">Build {html.escape(build)}</span>
        <span class="pill">iOS {html.escape(minimum)}+</span>
        <span class="pill">Android 8+</span>
      </div>
    </section>

    <div class="desktop-note">
      <svg viewBox="0 0 24 24" aria-hidden="true"><rect x="7" y="2" width="10" height="20" rx="2.5" /><path d="M11 18h2" /></svg>
      <span>Open this page on your phone to install Riff.</span>
    </div>

    <div class="installs">
{sections}    </div>

    <h2>How to install</h2>
    <div class="steps">
      <div class="step">Open this page on your phone. On iPhone, use Safari.</div>
      <div class="step">On iPhone pick AltStore, SideStore or TrollStore. On Android download the APK, or add Riff to Obtainium so it updates on its own.</div>
      <div class="step">Open Riff and follow the welcome screen.</div>
    </div>
    </div>

    <div class="right">
    <div class="shots">
{shots}
    </div>

    <h2>What it does</h2>
    <div class="features">
{feature_rows}
    </div>
    </div>

    <footer>
      {html.escape(summary)}<br>
      <a href="https://github.com/{html.escape(repository)}">Source code</a> · <a href="https://github.com/{html.escape(repository)}/releases">All releases</a>
    </footer>
  </main>
  <script>
    if (/android/i.test(navigator.userAgent)) {{
      var android = document.getElementById("android");
      if (android) android.parentNode.insertBefore(android, android.parentNode.firstChild);
    }}
  </script>
</body>
</html>
"""
(site / "index.html").write_text(page, encoding="utf-8")
print(f"Site ready at {base}")
