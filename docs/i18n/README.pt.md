<div align="center">

<img src="../assets/icon.png" width="128" alt="Riff">

# Riff

### Toda música, pronta para tocar.

Escolha qualquer faixa do Spotify e o Riff mostra como tocá-la no violão ou na guitarra: acordes, tom, andamento, capotraste, afinação, batida e letra sincronizada.<br>
Também tem afinador e metrônomo.

[![Release](https://img.shields.io/github/v/release/Mattia17git/Riff?style=for-the-badge&logo=github&color=FF6B3D)](https://github.com/Mattia17git/Riff/releases/latest)
[![Build](https://img.shields.io/github/actions/workflow/status/Mattia17git/Riff/build.yml?style=for-the-badge&label=build&logo=githubactions&logoColor=white)](https://github.com/Mattia17git/Riff/actions)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-000000?style=for-the-badge&logo=apple&logoColor=white)

[English](../../README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · Português · [Русский](README.ru.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md)

<br>

<img src="../assets/banner.svg" width="100%" alt="Riff">

</div>

## Recursos

- Jeitos de tocar: a versão mais fácil com capotraste, o tom original, meio tom abaixo e power chords.
- Detecção de acordes no aparelho: tom, andamento e uma progressão que acende enquanto a prévia toca.
- Capotraste e afinação explicados: qual casa, quais cordas reafinar, e o afinador abre já configurado.
- Letra sincronizada com a reprodução do Spotify, linha por linha.
- Afinador profissional: detecção automática da corda, 10 afinações, notas de referência e calibração de 425 a 455 Hz.
- Acordes e escalas: 10 tipos de acorde nas 12 notas, todas as posições, mapa do braço e som de corda dedilhada.
- Metrônomo preciso, com tap tempo e compassos de 2/4 a 6/8.
- Tema preto ou branco, sem cores, e Liquid Glass no iOS 26.
- 12 idiomas, escolhidos direto na tela de boas-vindas.
- Modo canhoto, notas em Dó Ré Mi, sustenidos ou bemóis.

## Capturas de tela

<div align="center">
<table>
<tr>
<td align="center"><img src="../assets/screen-welcome.svg" width="220" alt="Boas-vindas"><br><sub>Boas-vindas</sub></td>
<td align="center"><img src="../assets/screen-discover.svg" width="220" alt="Descobrir"><br><sub>Descobrir</sub></td>
<td align="center"><img src="../assets/screen-song.svg" width="220" alt="Música"><br><sub>Música</sub></td>
</tr>
<tr>
<td align="center"><img src="../assets/screen-tuner.svg" width="220" alt="Afinador"><br><sub>Afinador</sub></td>
<td align="center"><img src="../assets/screen-chords.svg" width="220" alt="Acordes"><br><sub>Acordes</sub></td>
<td align="center"><img src="../assets/screen-lyrics.svg" width="220" alt="Letra"><br><sub>Letra</sub></td>
</tr>
</table>
</div>

## Como funciona

<img src="../assets/how-it-works.svg" width="100%" alt="Como funciona">

O Riff baixa uma prévia de 30 segundos e analisa no seu iPhone: cromagrama com FFT, detecção de tom, acompanhamento de acordes com Viterbi e estimativa de andamento. Depois avalia cada posição de capotraste de 0 a 7 e a afinação meio tom abaixo para sugerir as opções mais confortáveis. Nenhum áudio é enviado.

## Temas

<img src="../assets/themes.svg" width="100%" alt="Temas">

O Riff é em preto e branco: escolha o tema preto ou o branco. No iOS 26 também tem Liquid Glass.

## Instalação

Abra a página de instalação no seu iPhone: [mattia17git.github.io/Riff](https://mattia17git.github.io/Riff/). Por lá você instala com AltStore, SideStore ou TrollStore com um toque, e o Riff avisa quando sai uma versão nova.

1. Baixe o `Riff-x.y.z-N.ipa` mais recente em [Releases](https://github.com/Mattia17git/Riff/releases/latest).
2. Instale com [AltStore](https://altstore.io), [SideStore](https://sidestore.io), [Sideloadly](https://sideloadly.io) ou [TrollStore](https://github.com/opa334/TrollStore).
3. Abra o Riff e siga a tela de boas-vindas.

> [!NOTE]
> O IPA não é assinado. A ferramenta de sideload assina com o seu Apple ID.

## Conectar o Spotify

O Riff funciona sem Spotify também: a busca usa o catálogo musical público, e afinador, acordes e metrônomo não precisam de conta.

<details>
<summary>Configurar um Client ID do Spotify</summary>

1. Abra o [Spotify Developer Dashboard](https://developer.spotify.com/dashboard) e crie um app com a Web API ativada.
2. Adicione o Redirect URI `riff://callback`.
3. Cole o Client ID no Riff (Ajustes → Spotify) ou salve como secret do repositório `SPOTIFY_CLIENT_ID`.
4. Em User Management, adicione as contas do Spotify que vão usar o app.

> [!IMPORTANT]
> No plano Personal do Spotify, o dono do app precisa ter Spotify Premium e pode adicionar até cinco usuários. Controlar a reprodução também exige Premium.

</details>

## Compilar

Cada push na `main` dispara o GitHub Actions: o projeto é gerado com XcodeGen em um runner `macos-26`, compilado sem assinatura, empacotado em `.ipa` e publicado em Releases. Em um Mac:

```bash
brew install xcodegen
xcodegen generate
open Riff.xcodeproj
```

## Licença

[MIT](../../LICENSE). Letras do [LRCLIB](https://lrclib.net), prévias da iTunes Search API, dados musicais da Spotify Web API. O Riff não tem vínculo com o Spotify nem com a Apple.
