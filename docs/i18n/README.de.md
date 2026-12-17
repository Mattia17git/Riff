<div align="center">

<img src="../assets/icon.png" width="128" alt="Riff">

# Riff

### Jeder Song, bereit zum Spielen.

Wähle einen beliebigen Titel auf Spotify und Riff zeigt dir, wie du ihn auf der Gitarre spielst: Akkorde, Tonart, Tempo, Kapodaster, Stimmung, Anschlag und synchronisierte Songtexte.<br>
Ein Stimmgerät und ein Metronom sind auch dabei.

[![Release](https://img.shields.io/github/v/release/Mattia17git/Riff?style=for-the-badge&logo=github&color=FF6B3D)](https://github.com/Mattia17git/Riff/releases/latest)
[![Build](https://img.shields.io/github/actions/workflow/status/Mattia17git/Riff/build.yml?style=for-the-badge&label=build&logo=githubactions&logoColor=white)](https://github.com/Mattia17git/Riff/actions)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-000000?style=for-the-badge&logo=apple&logoColor=white)

[English](../../README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Français](README.fr.md) · Deutsch · [Português](README.pt.md) · [Русский](README.ru.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md)

<br>

<img src="../assets/banner.svg" width="100%" alt="Riff">

</div>

## Funktionen

- Verschiedene Spielweisen: die einfachste Version mit Kapodaster, die Originaltonart, einen Halbton tiefer und Powerchords.
- Akkorderkennung auf dem Gerät: Tonart, Tempo und eine Akkordfolge, die während der Hörprobe aufleuchtet.
- Kapodaster und Stimmung erklärt: welcher Bund, welche Saiten umgestimmt werden, und das Stimmgerät öffnet sich passend eingestellt.
- Synchronisierte Songtexte, Zeile für Zeile passend zur Spotify-Wiedergabe.
- Profi-Stimmgerät: automatische Saitenerkennung, 10 Stimmungen, Referenztöne, Kammerton von 425 bis 455 Hz.
- Akkorde und Skalen: 10 Akkordtypen auf 12 Grundtönen, alle Griffe, eine Griffbrett-Karte und gezupfter Saitenklang.
- Metronom mit Tap-Tempo und Taktarten von 2/4 bis 6/8.
- Schwarzes oder weißes Theme ohne Farben, dazu Liquid Glass ab iOS 26.
- 12 Sprachen, direkt auf dem Willkommensbildschirm wählbar.
- Linkshänder-Modus, Notennamen als Do Re Mi, Kreuze oder Bs.

## Screenshots

<div align="center">
<table>
<tr>
<td align="center"><img src="../assets/screen-welcome.svg" width="220" alt="Willkommen"><br><sub>Willkommen</sub></td>
<td align="center"><img src="../assets/screen-discover.svg" width="220" alt="Entdecken"><br><sub>Entdecken</sub></td>
<td align="center"><img src="../assets/screen-song.svg" width="220" alt="Song"><br><sub>Song</sub></td>
</tr>
<tr>
<td align="center"><img src="../assets/screen-tuner.svg" width="220" alt="Stimmgerät"><br><sub>Stimmgerät</sub></td>
<td align="center"><img src="../assets/screen-chords.svg" width="220" alt="Akkorde"><br><sub>Akkorde</sub></td>
<td align="center"><img src="../assets/screen-lyrics.svg" width="220" alt="Songtext"><br><sub>Songtext</sub></td>
</tr>
</table>
</div>

## So funktioniert es

<img src="../assets/how-it-works.svg" width="100%" alt="So funktioniert es">

Riff lädt eine 30-Sekunden-Hörprobe und analysiert sie auf deinem iPhone: Chromagramm per FFT, Tonartbestimmung, Akkordverfolgung mit Viterbi und Tempobestimmung. Danach bewertet es jede Kapo-Position von 0 bis 7 und die Stimmung einen Halbton tiefer und schlägt dir die bequemsten Varianten vor. Es wird kein Audio hochgeladen.

## Themes

<img src="../assets/themes.svg" width="100%" alt="Themes">

Riff ist schwarz-weiß: Wähle das schwarze oder das weiße Theme. Ab iOS 26 gibt es zusätzlich Liquid Glass.

## Installation

Öffne die Installationsseite auf deinem iPhone: [mattia17git.github.io/Riff](https://mattia17git.github.io/Riff/). Dort installierst du Riff mit einem Tipp über AltStore, SideStore oder TrollStore, und Riff meldet sich, wenn eine neue Version erscheint.

1. Lade die neueste `Riff-x.y.z-N.ipa` unter [Releases](https://github.com/Mattia17git/Riff/releases/latest) herunter.
2. Installiere sie mit [AltStore](https://altstore.io), [SideStore](https://sidestore.io), [Sideloadly](https://sideloadly.io) oder [TrollStore](https://github.com/opa334/TrollStore).
3. Öffne Riff und folge dem Willkommensbildschirm.

> [!NOTE]
> Die IPA ist nicht signiert. Dein Sideloading-Tool signiert sie mit deiner Apple-ID.

## Spotify verbinden

Riff funktioniert auch ohne Spotify: Die Suche nutzt den öffentlichen Musikkatalog, und Stimmgerät, Akkorde und Metronom brauchen kein Konto.

<details>
<summary>Eigene Spotify Client ID einrichten</summary>

1. Öffne das [Spotify Developer Dashboard](https://developer.spotify.com/dashboard) und erstelle eine App mit aktivierter Web API.
2. Füge die Redirect URI `riff://callback` hinzu.
3. Füge die Client ID in Riff ein (Einstellungen → Spotify) oder speichere sie als Repository-Secret `SPOTIFY_CLIENT_ID`.
4. Trage unter User Management die Spotify-Konten ein, die die App nutzen.

> [!IMPORTANT]
> Im Personal-Tarif von Spotify braucht der App-Besitzer Spotify Premium und kann bis zu fünf weitere Nutzer hinzufügen. Auch die Wiedergabesteuerung benötigt Premium.

</details>

## Selbst bauen

Jeder Push auf `main` startet GitHub Actions: Das Projekt wird mit XcodeGen auf einem `macos-26`-Runner erzeugt, ohne Signatur gebaut, als `.ipa` verpackt und unter Releases veröffentlicht. Auf dem Mac:

```bash
brew install xcodegen
xcodegen generate
open Riff.xcodeproj
```

## Lizenz

[MIT](../../LICENSE). Songtexte von [LRCLIB](https://lrclib.net), Hörproben über die iTunes Search API, Musikdaten von der Spotify Web API. Riff steht in keiner Verbindung zu Spotify oder Apple.
