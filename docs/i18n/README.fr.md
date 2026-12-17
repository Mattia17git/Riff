<div align="center">

<img src="../assets/icon.png" width="128" alt="Riff">

# Riff

### Chaque chanson, prête à jouer.

Choisis n'importe quel titre sur Spotify et Riff te montre comment le jouer à la guitare : accords, tonalité, tempo, capodastre, accordage, rythmique et paroles synchronisées.<br>
Il y a aussi un accordeur et un métronome.

[![Release](https://img.shields.io/github/v/release/Mattia17git/Riff?style=for-the-badge&logo=github&color=FF6B3D)](https://github.com/Mattia17git/Riff/releases/latest)
[![Build](https://img.shields.io/github/actions/workflow/status/Mattia17git/Riff/build.yml?style=for-the-badge&label=build&logo=githubactions&logoColor=white)](https://github.com/Mattia17git/Riff/actions)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-000000?style=for-the-badge&logo=apple&logoColor=white)

[English](../../README.md) · [Italiano](README.it.md) · [Español](README.es.md) · Français · [Deutsch](README.de.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md)

<br>

<img src="../assets/banner.svg" width="100%" alt="Riff">

</div>

## Fonctionnalités

- Plusieurs façons de jouer : la version la plus facile avec capo, la tonalité d'origine, un demi-ton plus bas et les power chords.
- Détection des accords sur l'appareil : tonalité, tempo et une grille qui s'illumine pendant l'extrait.
- Capo et accordage expliqués : quelle case, quelles cordes réaccorder, et l'accordeur s'ouvre déjà réglé.
- Paroles synchronisées avec la lecture Spotify, ligne par ligne.
- Accordeur pro : détection automatique de la corde, 10 accordages, sons de référence, diapason de 425 à 455 Hz.
- Accords et gammes : 10 types d'accords sur 12 notes, toutes les positions, la carte du manche et un son de corde pincée.
- Métronome précis, avec tap tempo et mesures de 2/4 à 6/8.
- Thème noir ou blanc, sans couleurs, et Liquid Glass sur iOS 26.
- 12 langues, à choisir dès l'écran d'accueil.
- Mode gaucher, notes en Do Ré Mi, dièses ou bémols.

## Captures d'écran

<div align="center">
<table>
<tr>
<td align="center"><img src="../assets/screen-welcome.svg" width="220" alt="Accueil"><br><sub>Accueil</sub></td>
<td align="center"><img src="../assets/screen-discover.svg" width="220" alt="Découvrir"><br><sub>Découvrir</sub></td>
<td align="center"><img src="../assets/screen-song.svg" width="220" alt="Chanson"><br><sub>Chanson</sub></td>
</tr>
<tr>
<td align="center"><img src="../assets/screen-tuner.svg" width="220" alt="Accordeur"><br><sub>Accordeur</sub></td>
<td align="center"><img src="../assets/screen-chords.svg" width="220" alt="Accords"><br><sub>Accords</sub></td>
<td align="center"><img src="../assets/screen-lyrics.svg" width="220" alt="Paroles"><br><sub>Paroles</sub></td>
</tr>
</table>
</div>

## Comment ça marche

<img src="../assets/how-it-works.svg" width="100%" alt="Comment ça marche">

Riff récupère un extrait de 30 secondes et l'analyse sur ton iPhone : chromagramme par FFT, détection de la tonalité, suivi des accords avec Viterbi et estimation du tempo. Il évalue ensuite chaque position de capo de 0 à 7 et l'accordage un demi-ton plus bas pour te proposer les options les plus confortables. Aucun son n'est envoyé en ligne.

## Thèmes

<img src="../assets/themes.svg" width="100%" alt="Thèmes">

Riff est en noir et blanc : choisis le thème noir ou le thème blanc. Sur iOS 26, il y a aussi Liquid Glass.

## Installation

Ouvre la page d'installation sur ton iPhone : [mattia17git.github.io/Riff](https://mattia17git.github.io/Riff/). Tu peux y installer Riff avec AltStore, SideStore ou TrollStore en un geste, et Riff te prévient quand une nouvelle version sort.

1. Télécharge le dernier `Riff-x.y.z-N.ipa` depuis [Releases](https://github.com/Mattia17git/Riff/releases/latest).
2. Installe-le avec [AltStore](https://altstore.io), [SideStore](https://sidestore.io), [Sideloadly](https://sideloadly.io) ou [TrollStore](https://github.com/opa334/TrollStore).
3. Ouvre Riff et suis l'écran d'accueil.

> [!NOTE]
> L'IPA n'est pas signé : ton outil de sideload le signe avec ton Apple ID.

## Connecter Spotify

Riff fonctionne aussi sans Spotify : la recherche utilise le catalogue musical public, et l'accordeur, les accords et le métronome ne demandent aucun compte.

<details>
<summary>Configurer un Client ID Spotify</summary>

1. Ouvre le [Spotify Developer Dashboard](https://developer.spotify.com/dashboard) et crée une app avec la Web API activée.
2. Ajoute le Redirect URI `riff://callback`.
3. Colle le Client ID dans Riff (Réglages → Spotify) ou enregistre-le comme secret du dépôt `SPOTIFY_CLIENT_ID`.
4. Dans User Management, ajoute les comptes Spotify qui utiliseront l'app.

> [!IMPORTANT]
> Avec l'offre Personal de Spotify, le propriétaire de l'app doit avoir Spotify Premium et peut ajouter jusqu'à cinq utilisateurs. Le contrôle de la lecture nécessite aussi Premium.

</details>

## Compiler

Chaque push sur `main` lance GitHub Actions : le projet est généré avec XcodeGen sur un runner `macos-26`, compilé sans signature, empaqueté en `.ipa` et publié dans les Releases. Sur un Mac :

```bash
brew install xcodegen
xcodegen generate
open Riff.xcodeproj
```

## Licence

[MIT](../../LICENSE). Paroles de [LRCLIB](https://lrclib.net), extraits via l'iTunes Search API, données musicales de la Spotify Web API. Riff n'est affilié ni à Spotify ni à Apple.
