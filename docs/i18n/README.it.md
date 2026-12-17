<div align="center">

<img src="../assets/icon.png" width="128" alt="Riff">

# Riff

### Ogni canzone, pronta da suonare.

Scegli un brano da Spotify e Riff ti mostra come suonarlo con la chitarra: accordi, tonalità, tempo, capotasto, accordatura, ritmica e testo sincronizzato.<br>
Dentro ci sono anche un accordatore e un metronomo.

[![Release](https://img.shields.io/github/v/release/Mattia17git/Riff?style=for-the-badge&logo=github&color=FF6B3D)](https://github.com/Mattia17git/Riff/releases/latest)
[![Build](https://img.shields.io/github/actions/workflow/status/Mattia17git/Riff/build.yml?style=for-the-badge&label=build&logo=githubactions&logoColor=white)](https://github.com/Mattia17git/Riff/actions)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-000000?style=for-the-badge&logo=apple&logoColor=white)

[English](../../README.md) · Italiano · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md)

<br>

<img src="../assets/banner.svg" width="100%" alt="Riff">

</div>

## Funzionalità

- Modi per suonarla: la versione più facile con il capotasto, la tonalità originale, mezzo tono sotto e i power chord.
- Riconoscimento accordi sul dispositivo: tonalità, tempo e giro di accordi che si illumina durante l'anteprima.
- Capotasto e accordatura spiegati: quale tasto, quali corde riaccordare, e l'accordatore si apre già impostato.
- Testo sincronizzato con la riproduzione su Spotify, riga per riga.
- Accordatore pro: rilevamento automatico della corda, 10 accordature, toni di riferimento, diapason da 425 a 455 Hz.
- Accordi e scale: 10 tipi di accordo per 12 note, tutte le posizioni, la mappa della tastiera e il suono della corda pizzicata.
- Metronomo preciso al campione, con tap tempo e tempi da 2/4 a 6/8.
- Tema nero o bianco, senza colori, e Liquid Glass su iOS 26.
- 12 lingue, scelte direttamente dalla schermata di benvenuto.
- Modalità mancino, nomi delle note in Do Re Mi, diesis o bemolle.

## Screenshot

<div align="center">
<table>
<tr>
<td align="center"><img src="../assets/screen-welcome.svg" width="220" alt="Benvenuto"><br><sub>Benvenuto</sub></td>
<td align="center"><img src="../assets/screen-discover.svg" width="220" alt="Scopri"><br><sub>Scopri</sub></td>
<td align="center"><img src="../assets/screen-song.svg" width="220" alt="Canzone"><br><sub>Canzone</sub></td>
</tr>
<tr>
<td align="center"><img src="../assets/screen-tuner.svg" width="220" alt="Accordatore"><br><sub>Accordatore</sub></td>
<td align="center"><img src="../assets/screen-chords.svg" width="220" alt="Accordi"><br><sub>Accordi</sub></td>
<td align="center"><img src="../assets/screen-lyrics.svg" width="220" alt="Testo"><br><sub>Testo</sub></td>
</tr>
</table>
</div>

## Come funziona

<img src="../assets/how-it-works.svg" width="100%" alt="Come funziona">

Riff scarica un'anteprima di 30 secondi del brano e la analizza sul tuo iPhone: cromagramma con FFT, rilevamento della tonalità, riconoscimento degli accordi con Viterbi e stima del tempo. Poi valuta ogni posizione del capotasto da 0 a 7 e l'accordatura mezzo tono sotto, e ti propone le opzioni più comode. Nessun audio viene caricato online.

## Temi

<img src="../assets/themes.svg" width="100%" alt="Temi">

Riff è in bianco e nero: scegli il tema nero o quello bianco. Su iOS 26 c'è anche Liquid Glass.

## Installazione

Apri la pagina di installazione dal tuo iPhone: [mattia17git.github.io/Riff](https://mattia17git.github.io/Riff/). Da lì installi con AltStore, SideStore o TrollStore con un tocco, e Riff ti avvisa da solo quando esce una nuova versione.

1. Scarica l'ultimo `Riff-x.y.z-N.ipa` dalla pagina [Releases](https://github.com/Mattia17git/Riff/releases/latest).
2. Installalo con [AltStore](https://altstore.io), [SideStore](https://sidestore.io), [Sideloadly](https://sideloadly.io) o [TrollStore](https://github.com/opa334/TrollStore).
3. Apri Riff e segui la schermata di benvenuto.

> [!NOTE]
> L'IPA non è firmato: lo firma il tuo strumento di sideload con il tuo Apple ID.

## Collegare Spotify

Riff funziona anche senza Spotify: la ricerca usa il catalogo musicale pubblico, mentre accordatore, accordi e metronomo non richiedono account.

<details>
<summary>Configurare un Client ID Spotify</summary>

1. Apri la [Spotify Developer Dashboard](https://developer.spotify.com/dashboard) e crea un'app con la Web API attiva.
2. Aggiungi il Redirect URI `riff://callback`.
3. Incolla il Client ID in Riff (Impostazioni → Spotify) oppure salvalo come secret del repository `SPOTIFY_CLIENT_ID`.
4. In User Management aggiungi gli account Spotify che useranno l'app.

> [!IMPORTANT]
> Con il piano Personal di Spotify il proprietario dell'app deve avere Spotify Premium e può aggiungere fino a cinque utenti. Anche il controllo della riproduzione richiede Premium.

</details>

## Compilare

Ogni push su `main` avvia GitHub Actions: il progetto viene generato con XcodeGen su un runner `macos-26`, compilato senza firma, impacchettato in un `.ipa` e pubblicato nelle Releases. Su un Mac:

```bash
brew install xcodegen
xcodegen generate
open Riff.xcodeproj
```

## Licenza

[MIT](../../LICENSE). Testi da [LRCLIB](https://lrclib.net), anteprime dall'iTunes Search API, dati musicali dalla Spotify Web API. Riff non è affiliato a Spotify o Apple.
