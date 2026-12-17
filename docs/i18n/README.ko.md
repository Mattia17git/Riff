<div align="center">

<img src="../assets/icon.png" width="128" alt="Riff">

# Riff

### 모든 노래를, 바로 연주할 수 있게.

Spotify에서 곡을 고르면 Riff가 기타로 연주하는 방법을 알려 줘요. 코드, 키, 템포, 카포, 튜닝, 스트로크, 그리고 동기화된 가사까지.<br>
튜너와 메트로놈도 들어 있어요.

[![Release](https://img.shields.io/github/v/release/Mattia17git/Riff?style=for-the-badge&logo=github&color=FF6B3D)](https://github.com/Mattia17git/Riff/releases/latest)
[![Build](https://img.shields.io/github/actions/workflow/status/Mattia17git/Riff/build.yml?style=for-the-badge&label=build&logo=githubactions&logoColor=white)](https://github.com/Mattia17git/Riff/actions)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-000000?style=for-the-badge&logo=apple&logoColor=white)

[English](../../README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · 한국어 · [हिन्दी](README.hi.md) · [العربية](README.ar.md)

<br>

<img src="../assets/banner.svg" width="100%" alt="Riff">

</div>

## 기능

- 다양한 연주 방법: 카포를 쓴 가장 쉬운 버전, 원곡 키, 반음 내림, 파워 코드.
- 기기에서 코드 감지: 키, 템포, 미리 듣기에 맞춰 빛나는 코드 진행.
- 카포와 튜닝 안내: 몇 번 프렛인지, 어떤 줄을 다시 맞출지 알려 주고 튜너는 미리 설정된 상태로 열려요.
- 동기화된 가사: Spotify 재생에 맞춰 한 줄씩 표시.
- 프로 튜너: 줄 자동 감지, 10가지 튜닝, 기준음, 425~455Hz 보정.
- 코드와 스케일: 12개 근음 × 10가지 코드, 모든 운지법, 지판 지도, 줄을 튕기는 소리.
- 메트로놈: 탭 템포, 2/4부터 6/8까지.
- 색 없는 블랙 또는 화이트 테마, iOS 26에서는 Liquid Glass도.
- 12개 언어: 환영 화면에서 바로 변경.
- 왼손잡이 모드, 도레미 음이름, 샵 또는 플랫 표기.

## 스크린샷

<div align="center">
<table>
<tr>
<td align="center"><img src="../assets/screen-welcome.svg" width="220" alt="환영"><br><sub>환영</sub></td>
<td align="center"><img src="../assets/screen-discover.svg" width="220" alt="둘러보기"><br><sub>둘러보기</sub></td>
<td align="center"><img src="../assets/screen-song.svg" width="220" alt="노래"><br><sub>노래</sub></td>
</tr>
<tr>
<td align="center"><img src="../assets/screen-tuner.svg" width="220" alt="튜너"><br><sub>튜너</sub></td>
<td align="center"><img src="../assets/screen-chords.svg" width="220" alt="코드"><br><sub>코드</sub></td>
<td align="center"><img src="../assets/screen-lyrics.svg" width="220" alt="가사"><br><sub>가사</sub></td>
</tr>
</table>
</div>

## 작동 방식

<img src="../assets/how-it-works.svg" width="100%" alt="작동 방식">

Riff는 30초 미리 듣기를 받아 iPhone에서 분석해요. FFT 크로마그램, 키 감지, Viterbi 코드 추적, 템포 추정. 그다음 0~7번 프렛의 카포 위치와 반음 내림 튜닝을 평가해 가장 편한 연주 방법을 제안해요. 오디오는 어디에도 업로드되지 않아요.

## 테마

<img src="../assets/themes.svg" width="100%" alt="테마">

Riff는 흑백이에요. 블랙 또는 화이트 테마를 고르세요. iOS 26에서는 Liquid Glass도 쓸 수 있어요.

## 설치

iPhone에서 설치 페이지를 여세요: [mattia17git.github.io/Riff](https://mattia17git.github.io/Riff/). AltStore, SideStore, TrollStore로 한 번에 설치할 수 있고, 새 버전이 나오면 Riff가 알려 줘요.

1. [Releases](https://github.com/Mattia17git/Riff/releases/latest)에서 최신 `Riff-x.y.z-N.ipa`를 내려받으세요.
2. [AltStore](https://altstore.io), [SideStore](https://sidestore.io), [Sideloadly](https://sideloadly.io), [TrollStore](https://github.com/opa334/TrollStore) 중 하나로 설치하세요.
3. Riff를 열고 환영 화면을 따라가세요.

> [!NOTE]
> IPA는 서명되지 않았어요. 사이드로딩 도구가 내 Apple ID로 서명해요.

## Spotify 연결

Spotify 없이도 Riff를 쓸 수 있어요. 검색은 공개 음악 카탈로그를 사용하고, 튜너, 코드, 메트로놈은 계정이 필요 없어요.

<details>
<summary>Spotify Client ID 설정</summary>

1. [Spotify Developer Dashboard](https://developer.spotify.com/dashboard)를 열고 Web API를 켠 앱을 만드세요.
2. Redirect URI에 `riff://callback`을 추가하세요.
3. Client ID를 Riff(설정 → Spotify)에 붙여 넣거나 저장소 secret `SPOTIFY_CLIENT_ID`로 저장하세요.
4. User Management에 앱을 사용할 Spotify 계정을 추가하세요.

> [!IMPORTANT]
> Spotify Personal 요금제에서는 앱 소유자에게 Spotify Premium이 필요하고 사용자는 최대 5명까지 추가할 수 있어요. 재생 제어에도 Premium이 필요해요.

</details>

## 빌드

`main`에 push할 때마다 GitHub Actions가 실행돼요. `macos-26` 러너에서 XcodeGen으로 프로젝트를 만들고, 서명 없이 빌드한 뒤 `.ipa`로 묶어 Releases에 게시해요. Mac에서는:

```bash
brew install xcodegen
xcodegen generate
open Riff.xcodeproj
```

## 라이선스

[MIT](../../LICENSE). 가사는 [LRCLIB](https://lrclib.net), 미리 듣기는 iTunes Search API, 음악 데이터는 Spotify Web API에서 제공돼요. Riff는 Spotify 및 Apple과 관련이 없어요.
