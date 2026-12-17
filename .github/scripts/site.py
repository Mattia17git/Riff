import html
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
ipa_name = os.environ["IPA"]
signed_name = os.environ.get("SIGNED_IPA", "").strip()
notes = os.environ.get("NOTES", "").strip().splitlines()
summary = notes[0].strip() if notes else "New build of Riff."

with zipfile.ZipFile(dist / ipa_name) as archive:
    info_path = next(item for item in archive.namelist() if item.count("/") == 2 and item.endswith(".app/Info.plist"))
    info = plistlib.loads(archive.read(info_path))

bundle = info["CFBundleIdentifier"]
version = info["CFBundleShortVersionString"]
build = str(info["CFBundleVersion"])
minimum = info.get("MinimumOSVersion", "17.0")
privacy = {key: value for key, value in info.items() if key.startswith("NS") and key.endswith("UsageDescription")}

shutil.copy(dist / ipa_name, site / "Riff.ipa")
shutil.copy(pathlib.Path("docs/assets/icon.png"), site / "icon.png")
(site / ".nojekyll").write_text("")

size = (site / "Riff.ipa").stat().st_size
now = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
ipa_url = base + "Riff.ipa"
icon_url = base + "icon.png"
description = (
    "Pick any song and Riff shows you how to play it on guitar: chords, key, tempo, capo, tuning, "
    "strumming and synced lyrics. It also has a tuner, a chord library and a metronome."
)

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

update = {"version": version, "build": int(build), "date": now, "notes": summary, "ipa": ipa_url, "signed": bool(signed_name)}
(site / "update.json").write_text(json.dumps(update, indent=2, ensure_ascii=False), encoding="utf-8")


def encoded(url):
    return urllib.parse.quote(url, safe="")


buttons = []
if signed_name:
    shutil.copy(dist / signed_name, site / "Riff-signed.ipa")
    manifest = {
        "items": [
            {
                "assets": [
                    {"kind": "software-package", "url": base + "Riff-signed.ipa"},
                    {"kind": "display-image", "url": icon_url},
                    {"kind": "full-size-image", "url": icon_url},
                ],
                "metadata": {
                    "bundle-identifier": bundle,
                    "bundle-version": version,
                    "kind": "software",
                    "title": "Riff",
                },
            }
        ]
    }
    with open(site / "manifest.plist", "wb") as handle:
        plistlib.dump(manifest, handle)
    buttons.append((
        "Install",
        "itms-services://?action=download-manifest&url=" + encoded(base + "manifest.plist"),
        "Installs straight away. Works on devices registered for this build.",
        True,
    ))

buttons += [
    ("Add to AltStore", "altstore://source?url=" + encoded(base + "apps.json"), "Installs Riff and shows every new version in AltStore.", not signed_name),
    ("Add to SideStore", "sidestore://source?url=" + encoded(base + "apps.json"), "Same as AltStore, without a computer after the first setup.", False),
    ("Install with TrollStore", "apple-magnifier://install?url=" + encoded(ipa_url), "One tap on devices that have TrollStore.", False),
    ("Download IPA", ipa_url, "For Sideloadly or any other tool.", False),
]

rows = "\n".join(
    f"""      <a class="button{' primary' if primary else ''}" href="{html.escape(link)}">
        <span class="label">{html.escape(label)}</span>
        <span class="hint">{html.escape(hint)}</span>
      </a>"""
    for label, link, hint, primary in buttons
)

page = f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
  <meta name="color-scheme" content="dark">
  <title>Install Riff</title>
  <link rel="apple-touch-icon" href="icon.png">
  <link rel="icon" href="icon.png">
  <style>
    * {{ box-sizing: border-box; }}
    body {{ margin: 0; min-height: 100vh; background: #000; color: #fff; font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "Segoe UI", Roboto, sans-serif; display: flex; justify-content: center; }}
    main {{ width: 100%; max-width: 440px; padding: 56px 20px 40px; }}
    .icon {{ width: 112px; height: 112px; border-radius: 26px; display: block; margin: 0 auto 20px; }}
    h1 {{ font-size: 40px; font-weight: 800; text-align: center; margin: 0; letter-spacing: -1px; }}
    .version {{ text-align: center; color: #8e8e93; margin: 6px 0 32px; font-size: 15px; }}
    .button {{ display: block; text-decoration: none; color: #fff; background: #1c1c1e; border: 1px solid #2c2c2e; border-radius: 18px; padding: 16px 18px; margin-bottom: 12px; }}
    .button.primary {{ background: #fff; color: #000; border-color: #fff; }}
    .label {{ display: block; font-size: 17px; font-weight: 700; }}
    .hint {{ display: block; font-size: 13px; margin-top: 4px; color: #8e8e93; }}
    .primary .hint {{ color: #3a3a3c; }}
    .notes {{ color: #8e8e93; font-size: 13px; line-height: 1.5; margin-top: 28px; text-align: center; }}
    .notes a {{ color: #fff; }}
  </style>
</head>
<body>
  <main>
    <img class="icon" src="icon.png" alt="Riff">
    <h1>Riff</h1>
    <p class="version">Version {html.escape(version)} · build {html.escape(build)} · iOS {html.escape(minimum)} or later</p>
{rows}
    <p class="notes">Open this page on your iPhone. AltStore and SideStore check this page for new versions, so updates show up on their own.<br><a href="https://github.com/{html.escape(repository)}">Source code</a></p>
  </main>
</body>
</html>
"""
(site / "index.html").write_text(page, encoding="utf-8")
print(f"Site ready at {base}")
