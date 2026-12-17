<div align="center">

<img src="docs/assets/icon.png" width="128" alt="Riff app icon">

# Riff

### Every song, ready to play.

An iPhone and Android app for guitar players. Pick any track from Spotify and Riff shows you how to play it: chords, key, tempo, capo, tuning, strumming and synced lyrics.<br>
It also has a tuner and a metronome.

[![Build](https://img.shields.io/github/actions/workflow/status/Mattia17git/Riff/build.yml?style=for-the-badge&label=build&logo=githubactions&logoColor=white)](https://github.com/Mattia17git/Riff/actions)
[![Release](https://img.shields.io/github/v/release/Mattia17git/Riff?style=for-the-badge&logo=github&color=FF6B3D)](https://github.com/Mattia17git/Riff/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/Mattia17git/Riff/total?style=for-the-badge&color=8B5CF6)](https://github.com/Mattia17git/Riff/releases)
[![Stars](https://img.shields.io/github/stars/Mattia17git/Riff?style=for-the-badge&color=F5B83D)](https://github.com/Mattia17git/Riff/stargazers)

![iOS 17+](https://img.shields.io/badge/iOS-17%2B-000000?style=flat-square&logo=apple&logoColor=white)
![Android 8+](https://img.shields.io/badge/Android-8%2B-3DDC84?style=flat-square&logo=android&logoColor=white)
![Material 3](https://img.shields.io/badge/Material-3-757575?style=flat-square&logo=materialdesign&logoColor=white)
![Swift](https://img.shields.io/badge/Swift-5-F05138?style=flat-square&logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF?style=flat-square&logo=swift&logoColor=white)
![Liquid Glass](https://img.shields.io/badge/Liquid%20Glass-iOS%2026-7FDBFF?style=flat-square)
![Spotify](https://img.shields.io/badge/Spotify-connected-1DB954?style=flat-square&logo=spotify&logoColor=white)
![Languages](https://img.shields.io/badge/languages-12-FF2E6E?style=flat-square)
![License](https://img.shields.io/badge/license-MIT-22C55E?style=flat-square)

English · [Italiano](docs/i18n/README.it.md) · [Español](docs/i18n/README.es.md) · [Français](docs/i18n/README.fr.md) · [Deutsch](docs/i18n/README.de.md) · [Português](docs/i18n/README.pt.md) · [Русский](docs/i18n/README.ru.md) · [简体中文](docs/i18n/README.zh-CN.md) · [日本語](docs/i18n/README.ja.md) · [한국어](docs/i18n/README.ko.md) · [हिन्दी](docs/i18n/README.hi.md) · [العربية](docs/i18n/README.ar.md)

<br>

<img src="docs/assets/banner.svg" width="100%" alt="Riff banner">

<br>

[Download](#install) · [Features](#features) · [Screenshots](#screenshots) · [Spotify](#connect-spotify) · [Build](#build-it-yourself) · [Translations](#translations)

</div>

<br>

## Features

<table>
<tr>
<td width="50%" valign="top">

### Ways to play every song
Riff finds the easiest version with a capo, keeps the original key, suggests half step down when the song lives in E♭, and builds a power chord arrangement for rock.

</td>
<td width="50%" valign="top">

### Verified chords and on-device detection
Popular songs come with hand-checked chord sheets, split into verse and chorus. For everything else, a 30-second preview is analyzed on your iPhone to find the key, the tempo and a timed chord progression.

</td>
</tr>
<tr>
<td valign="top">

### Capo and tuning, explained
See which fret the capo goes on and which strings need retuning. One tap opens the tuner already set to the right tuning.

</td>
<td valign="top">

### Synced lyrics
Lyrics follow your Spotify playback line by line. No Spotify? You still get the full text.

</td>
</tr>
<tr>
<td valign="top">

### Pro tuner
YIN pitch detection, a smooth needle, auto string detection, 10 tunings (Drop D, Open G, DADGAD and more), reference tones and calibration from 425 to 455 Hz.

</td>
<td valign="top">

### Chords and scales
10 chord qualities × 12 roots with every voicing, finger numbers, barre markers, a full fretboard map and a plucked-string sound to hear them.

</td>
</tr>
<tr>
<td valign="top">

### Metronome
Sample-accurate clicks, accented downbeat, 2/4 to 6/8, tap tempo, and it keeps playing while you browse chords. Tap a song's BPM to load it.

</td>
<td valign="top">

### Black, white, Liquid Glass and Material You
A monochrome look with no color in the way. Pick black or white. On iOS 26 Riff also unlocks Liquid Glass, and on Android 12 Material You colors from your wallpaper.

</td>
</tr>
<tr>
<td valign="top">

### 12 languages
Switch language right from the welcome screen. English by default, with Italiano, Español, Français, Deutsch, Português, Русский, 简体中文, 日本語, 한국어, हिन्दी and العربية (RTL).

</td>
<td valign="top">

### Left-handed and Do Re Mi
Left-handed mode mirrors every diagram and the fretboard. Note names can be C D E or Do Re Mi, with sharps or flats.

</td>
</tr>
</table>

<br>

## Screenshots

<div align="center">
<table>
<tr>
<td align="center"><img src="docs/assets/screen-welcome.svg" width="230" alt="Welcome"><br><sub>Welcome · language and theme</sub></td>
<td align="center"><img src="docs/assets/screen-discover.svg" width="230" alt="Discover"><br><sub>Discover · your Spotify, search</sub></td>
<td align="center"><img src="docs/assets/screen-song.svg" width="230" alt="Song"><br><sub>Song · key, tempo, capo, ways to play</sub></td>
</tr>
<tr>
<td align="center"><img src="docs/assets/screen-tuner.svg" width="230" alt="Tuner"><br><sub>Tuner · auto detection, 10 tunings</sub></td>
<td align="center"><img src="docs/assets/screen-chords.svg" width="230" alt="Chords"><br><sub>Chords · voicings and fretboard</sub></td>
<td align="center"><img src="docs/assets/screen-lyrics.svg" width="230" alt="Lyrics"><br><sub>Lyrics · synced with Spotify</sub></td>
</tr>
</table>
</div>

<br>

## How it works

<img src="docs/assets/how-it-works.svg" width="100%" alt="How Riff works">

1. Pick a song. Search Spotify or the open music catalog, or jump straight into whatever is playing right now.
2. Grab a preview. Riff fetches a 30-second clip of the track.
3. Analyze on device. The clip is decoded, turned into a chromagram with a Hann-windowed FFT (Accelerate / vDSP), matched against major and minor chord templates and smoothed with a Viterbi pass that knows the detected key. Tempo comes from spectral-flux onset autocorrelation.
4. Play it your way. The arranger scores every capo position from 0 to 7 and the half-step-down tuning by how hard the resulting chord shapes are, then hands you the best options.

The audio is analyzed on your iPhone and never uploaded.

<br>

## Themes

<img src="docs/assets/themes.svg" width="100%" alt="Riff themes">

| Theme | Look | Availability |
|:--|:--|:--|
| Black | Pure black, high contrast | iOS 17 and later |
| White | Clean white, high contrast | iOS 17 and later |
| Liquid Glass | Neutral glass cards, buttons and tab bar | iPhone, iOS 26 and later |
| Material You | Colors from your wallpaper, Material 3 components | Android 12 and later |

<br>

## Install

Open the install page on your phone:

### [mattia17git.github.io/Riff](https://mattia17git.github.io/Riff/)

iPhone:

| Option | How it works | Updates |
|:--|:--|:--|
| Add to AltStore | One tap adds the Riff source to [AltStore](https://altstore.io) and installs the app | New versions show up in AltStore |
| Add to SideStore | Same as AltStore, using [SideStore](https://sidestore.io) | New versions show up in SideStore |
| Install with TrollStore | One tap on devices with [TrollStore](https://github.com/opa334/TrollStore) | Riff tells you when a new build is out |
| Download IPA | For [Sideloadly](https://sideloadly.io) or any other tool | Riff tells you when a new build is out |
| Install | The native "Install Riff?" prompt, no other app needed | Only on signed builds, see below |

Android:

| Option | How it works | Updates |
|:--|:--|:--|
| Download APK | Open the file and allow installs from your browser when Android asks | Riff tells you when a new build is out |
| Obtainium | One tap adds Riff to [Obtainium](https://github.com/ImranR98/Obtainium) | Obtainium installs new versions on its own |

Riff also checks GitHub for new builds by itself. You can turn this off in Settings → Updates.

<details>
<summary>Direct install with the native iOS prompt</summary>

<br>

iOS only shows its own install prompt for apps signed by Apple, so this needs a paid Apple Developer account. Every device has to be registered in that account.

1. In the Apple Developer portal create an App ID `app.riff.guitar`, register your devices and make an Ad Hoc provisioning profile with them.
2. Export your distribution certificate as a `.p12` file.
3. Add three repository secrets:
   - `IOS_CERTIFICATE_P12`: the `.p12` file in base64
   - `IOS_CERTIFICATE_PASSWORD`: its password
   - `IOS_PROVISIONING_PROFILE`: the `.mobileprovision` file in base64

On Windows you can get the base64 text with:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\path\to\file.p12")) | Set-Clipboard
```

The next build signs a second IPA and the Install button appears on the page.

</details>

> [!NOTE]
> The install page is published with GitHub Pages. Turn it on once in Settings → Pages → Source: GitHub Actions.

<br>

## Connect Spotify

Spotify is optional. When you open Riff for the first time it asks if you want to connect your account, and you can skip that step. Without Spotify you still get search, chords, capo, tuning, lyrics, the tuner and the metronome. With it you also get your library, playback control and lyrics synced to what you are playing.

<details>
<summary>Setting up your own Spotify Client ID</summary>

<br>

Spotify only lets an app's owner and up to five added users log in, so to use your own account you need your own Client ID:

1. Open the [Spotify Developer Dashboard](https://developer.spotify.com/dashboard) and create an app with Web API enabled.
2. Add the Redirect URI `riff://callback`.
3. Paste the Client ID in Riff under Settings → Spotify → Spotify Client ID, or save it as a repository secret named `SPOTIFY_CLIENT_ID`.
4. In User Management, add the Spotify accounts that will use the app.

The app owner needs Spotify Premium. Playback control from Riff also needs Premium.

</details>

<br>

## Build it yourself

The iPhone app (`Riff/`, SwiftUI) and the Android app (`android/`, Kotlin and Jetpack Compose with Material 3) live in the same repository. They share the 12 translations in `Riff/Resources/Localization` and the songbook in `Riff/Resources/Shared/songbook.json`, so a text or a chord sheet changed there changes in both apps.

### With GitHub Actions (no Mac needed)

The workflow in [`.github/workflows/build.yml`](.github/workflows/build.yml):

1. builds the iPhone app on a `macos-26` runner: XcodeGen generates the project from [`project.yml`](project.yml), Xcode builds an unsigned `.ipa`,
2. builds the Android app on Linux with Gradle into a signed `.apk`, at the same time,
3. publishes both in one GitHub Release with the same version and build number,
4. updates the install page.

It runs on every push to `main` and can be started by hand from the Actions tab.

| Secret | Required | What it does |
|:--|:--:|:--|
| `SPOTIFY_CLIENT_ID` | No | Bakes your Client ID into both apps so users don't have to paste it |
| `ANDROID_KEYSTORE` | Recommended | Base64 of your Android signing key. Without it every APK has a new key and can't update the previous install |
| `ANDROID_KEYSTORE_PASSWORD` | With the key | Its password |
| `ANDROID_KEY_ALIAS` | With the key | The key alias |

### On a Mac (iPhone)

```bash
brew install xcodegen
xcodegen generate
open Riff.xcodeproj
```

Requires Xcode 26 or later. The deployment target is iOS 17.

### On any computer (Android)

Open the `android` folder in Android Studio, or run `gradle :app:assembleDebug` from it. Requires JDK 17. The minimum version is Android 8.

<br>

## Tech stack

<p>
  <img src="https://skillicons.dev/icons?i=swift,kotlin,apple,androidstudio,githubactions" alt="Swift, Kotlin, Apple, Android, GitHub Actions">
</p>

- SwiftUI on iPhone, Kotlin with Jetpack Compose and Material 3 on Android
- AVFoundation and Accelerate on iPhone, AudioRecord, AudioTrack and MediaCodec on Android
- AuthenticationServices for Spotify sign-in with PKCE
- Spotify Web API, LRCLIB for lyrics, iTunes Search API for previews
- XcodeGen and GitHub Actions for builds

<details>
<summary>Project structure</summary>

```
android                  Android app, Kotlin and Jetpack Compose
└── app/src/main/java    audio, core, music, services, ui
Riff                     iPhone app, SwiftUI
├── App                  entry point, root view, tab bar
├── Components           chord diagrams, fretboard, shared views
├── Core
│   ├── Audio            tuner engine, synth, metronome, song analyzer, preview player
│   ├── Localization     in-app language switching
│   ├── Music            notes, chords, voicings, tunings, keys, arranger
│   ├── Services         Spotify, lyrics, catalog, library
│   ├── Settings         user preferences
│   └── Theme            themes, glass surfaces, button styles
├── Features
│   ├── Onboarding       welcome flow
│   ├── Discover         home and search
│   ├── Song             ways to play, chords, progression, lyrics
│   ├── Tuner
│   ├── Chords
│   ├── Metronome
│   ├── Settings
│   └── Spotify
└── Resources            assets, Info.plist, 12 localizations and the songbook, shared with Android
```

</details>

<br>

## Translations

The app and this README come in 12 languages. You can switch language on the welcome screen or later in Settings.

| Language | README |
|:--|:--|
| English | README.md |
| Italiano | [README.it.md](docs/i18n/README.it.md) |
| Español | [README.es.md](docs/i18n/README.es.md) |
| Français | [README.fr.md](docs/i18n/README.fr.md) |
| Deutsch | [README.de.md](docs/i18n/README.de.md) |
| Português | [README.pt.md](docs/i18n/README.pt.md) |
| Русский | [README.ru.md](docs/i18n/README.ru.md) |
| 简体中文 | [README.zh-CN.md](docs/i18n/README.zh-CN.md) |
| 日本語 | [README.ja.md](docs/i18n/README.ja.md) |
| 한국어 | [README.ko.md](docs/i18n/README.ko.md) |
| हिन्दी | [README.hi.md](docs/i18n/README.hi.md) |
| العربية (right to left) | [README.ar.md](docs/i18n/README.ar.md) |

Want to add a language? Copy `Riff/Resources/Localization/en.lproj/Localizable.strings` into a new `xx.lproj` folder, translate the values, add the language to `AppLanguage` and open a pull request.

<br>

## Roadmap

- [x] On-device key, tempo and chord detection
- [x] Capo and alternate tuning suggestions
- [x] Tuner with 10 tunings and reference tones
- [x] Synced lyrics with Spotify playback
- [x] Liquid Glass on iOS 26
- [ ] Full-song chord sheets aligned with lyrics
- [ ] Ukulele and bass modes
- [ ] Practice loops with slow-down
- [ ] Home Screen widget with the tuner

<br>

## Contributing

Issues and pull requests are welcome. If you add text to the app, add it to all 12 `Localizable.strings` files. Changes to the audio code need a test on a real iPhone.

<br>

## Star history

<a href="https://star-history.com/#Mattia17git/Riff&Date">
  <img src="https://api.star-history.com/svg?repos=Mattia17git/Riff&type=Date" width="100%" alt="Star history chart">
</a>

<br>

## License

Released under the [MIT License](LICENSE).

Lyrics come from [LRCLIB](https://lrclib.net). Song previews come from the iTunes Search API. Music data comes from the [Spotify Web API](https://developer.spotify.com/documentation/web-api). Riff is not affiliated with Spotify or Apple. Spotify is a trademark of Spotify AB.

<div align="center">
<br>
<img src="docs/assets/icon.png" width="48" alt="Riff">
</div>
