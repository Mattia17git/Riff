<div align="center">

<img src="../assets/icon.png" width="128" alt="Riff">

# Riff

### Cada canción, lista para tocar.

Elige cualquier tema de Spotify y Riff te enseña a tocarlo con la guitarra: acordes, tonalidad, tempo, cejilla, afinación, rasgueo y letra sincronizada.<br>
También trae un afinador y un metrónomo.

[![Release](https://img.shields.io/github/v/release/Mattia17git/Riff?style=for-the-badge&logo=github&color=FF6B3D)](https://github.com/Mattia17git/Riff/releases/latest)
[![Build](https://img.shields.io/github/actions/workflow/status/Mattia17git/Riff/build.yml?style=for-the-badge&label=build&logo=githubactions&logoColor=white)](https://github.com/Mattia17git/Riff/actions)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-000000?style=for-the-badge&logo=apple&logoColor=white)

[English](../../README.md) · [Italiano](README.it.md) · Español · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md)

<br>

<img src="../assets/banner.svg" width="100%" alt="Riff">

</div>

## Funciones

- Formas de tocarla: la versión más fácil con cejilla, la tonalidad original, medio tono abajo y power chords.
- Detección de acordes en el dispositivo: tonalidad, tempo y una progresión que se ilumina mientras suena el avance.
- Cejilla y afinación explicadas: qué traste, qué cuerdas reafinar, y el afinador se abre ya configurado.
- Letra sincronizada con la reproducción de Spotify, línea por línea.
- Afinador pro: detección automática de la cuerda, 10 afinaciones, tonos de referencia y calibración de 425 a 455 Hz.
- Acordes y escalas: 10 tipos de acorde en las 12 notas, todas las posiciones, mapa del mástil y sonido de cuerda pulsada.
- Metrónomo preciso, con tap tempo y compases de 2/4 a 6/8.
- Tema negro o blanco, sin colores, y Liquid Glass en iOS 26.
- 12 idiomas, elegibles desde la pantalla de bienvenida.
- Modo zurdo, notas en Do Re Mi, sostenidos o bemoles.

## Capturas

<div align="center">
<table>
<tr>
<td align="center"><img src="../assets/screen-welcome.svg" width="220" alt="Bienvenida"><br><sub>Bienvenida</sub></td>
<td align="center"><img src="../assets/screen-discover.svg" width="220" alt="Descubrir"><br><sub>Descubrir</sub></td>
<td align="center"><img src="../assets/screen-song.svg" width="220" alt="Canción"><br><sub>Canción</sub></td>
</tr>
<tr>
<td align="center"><img src="../assets/screen-tuner.svg" width="220" alt="Afinador"><br><sub>Afinador</sub></td>
<td align="center"><img src="../assets/screen-chords.svg" width="220" alt="Acordes"><br><sub>Acordes</sub></td>
<td align="center"><img src="../assets/screen-lyrics.svg" width="220" alt="Letra"><br><sub>Letra</sub></td>
</tr>
</table>
</div>

## Cómo funciona

<img src="../assets/how-it-works.svg" width="100%" alt="Cómo funciona">

Riff descarga un avance de 30 segundos y lo analiza en tu iPhone: cromagrama con FFT, detección de tonalidad, seguimiento de acordes con Viterbi y estimación del tempo. Luego evalúa cada posición de cejilla del 0 al 7 y la afinación medio tono abajo para darte las opciones más cómodas. No se sube ningún audio.

## Temas

<img src="../assets/themes.svg" width="100%" alt="Temas">

Riff es en blanco y negro: elige el tema negro o el blanco. En iOS 26 también tienes Liquid Glass.

## Instalación

Abre la página de instalación en tu iPhone: [mattia17git.github.io/Riff](https://mattia17git.github.io/Riff/). Desde ahí instalas con AltStore, SideStore o TrollStore con un toque, y Riff te avisa cuando sale una versión nueva.

1. Descarga el último `Riff-x.y.z-N.ipa` desde [Releases](https://github.com/Mattia17git/Riff/releases/latest).
2. Instálalo con [AltStore](https://altstore.io), [SideStore](https://sidestore.io), [Sideloadly](https://sideloadly.io) o [TrollStore](https://github.com/opa334/TrollStore).
3. Abre Riff y sigue la pantalla de bienvenida.

> [!NOTE]
> El IPA no está firmado: tu herramienta de sideload lo firma con tu Apple ID.

## Conectar Spotify

Riff también funciona sin Spotify: la búsqueda usa el catálogo musical público, y el afinador, los acordes y el metrónomo no necesitan cuenta.

<details>
<summary>Configurar un Client ID de Spotify</summary>

1. Abre el [Spotify Developer Dashboard](https://developer.spotify.com/dashboard) y crea una app con la Web API activada.
2. Añade el Redirect URI `riff://callback`.
3. Pega el Client ID en Riff (Ajustes → Spotify) o guárdalo como secret del repositorio `SPOTIFY_CLIENT_ID`.
4. En User Management, añade las cuentas de Spotify que usarán la app.

> [!IMPORTANT]
> En el plan Personal de Spotify, el propietario de la app necesita Spotify Premium y puede añadir hasta cinco usuarios. Controlar la reproducción también requiere Premium.

</details>

## Compilar

Cada push a `main` lanza GitHub Actions: el proyecto se genera con XcodeGen en un runner `macos-26`, se compila sin firma, se empaqueta en un `.ipa` y se publica en Releases. En un Mac:

```bash
brew install xcodegen
xcodegen generate
open Riff.xcodeproj
```

## Licencia

[MIT](../../LICENSE). Letras de [LRCLIB](https://lrclib.net), avances de la iTunes Search API, datos musicales de la Spotify Web API. Riff no está afiliado a Spotify ni a Apple.
