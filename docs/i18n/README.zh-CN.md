<div align="center">

<img src="../assets/icon.png" width="128" alt="Riff">

# Riff

### 每首歌，都能马上弹。

从 Spotify 选一首歌，Riff 就会告诉你怎么用吉他弹：和弦、调性、速度、变调夹、调弦、扫弦节奏和同步歌词。<br>
还自带调音器和节拍器。

[![Release](https://img.shields.io/github/v/release/Mattia17git/Riff?style=for-the-badge&logo=github&color=FF6B3D)](https://github.com/Mattia17git/Riff/releases/latest)
[![Build](https://img.shields.io/github/actions/workflow/status/Mattia17git/Riff/build.yml?style=for-the-badge&label=build&logo=githubactions&logoColor=white)](https://github.com/Mattia17git/Riff/actions)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-000000?style=for-the-badge&logo=apple&logoColor=white)

[English](../../README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Русский](README.ru.md) · 简体中文 · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md)

<br>

<img src="../assets/banner.svg" width="100%" alt="Riff">

</div>

## 功能

- 多种弹法：带变调夹的最简单版本、原调、降半音和强力和弦。
- 设备端和弦识别：调性、速度，以及随试听亮起的和弦进行。
- 变调夹与调弦说明：夹在哪一品、哪些弦要重新调，调音器打开时已自动设置好。
- 同步歌词，跟随 Spotify 播放逐行显示。
- 专业调音器：自动识别琴弦、10 种调弦、参考音、425 至 455 Hz 校准。
- 和弦与音阶：12 个根音 × 10 种和弦，全部按法、完整指板图和拨弦音色。
- 节拍器：点拍测速，支持 2/4 到 6/8。
- 无彩色的黑色或白色主题，iOS 26 上还有 Liquid Glass。
- 12 种语言，可在欢迎页面直接切换。
- 左手模式、Do Re Mi 唱名、升号或降号显示。

## 截图

<div align="center">
<table>
<tr>
<td align="center"><img src="../assets/screen-welcome.svg" width="220" alt="欢迎"><br><sub>欢迎</sub></td>
<td align="center"><img src="../assets/screen-discover.svg" width="220" alt="发现"><br><sub>发现</sub></td>
<td align="center"><img src="../assets/screen-song.svg" width="220" alt="歌曲"><br><sub>歌曲</sub></td>
</tr>
<tr>
<td align="center"><img src="../assets/screen-tuner.svg" width="220" alt="调音器"><br><sub>调音器</sub></td>
<td align="center"><img src="../assets/screen-chords.svg" width="220" alt="和弦"><br><sub>和弦</sub></td>
<td align="center"><img src="../assets/screen-lyrics.svg" width="220" alt="歌词"><br><sub>歌词</sub></td>
</tr>
</table>
</div>

## 工作原理

<img src="../assets/how-it-works.svg" width="100%" alt="工作原理">

Riff 会下载一段 30 秒的试听，并在你的 iPhone 上分析：FFT 色度图、调性识别、Viterbi 和弦追踪以及速度估计。然后它会评估 0 到 7 品的每个变调夹位置和降半音调弦，给出最顺手的弹法。音频不会上传到任何地方。

## 主题

<img src="../assets/themes.svg" width="100%" alt="主题">

Riff 只有黑白两色：选择黑色或白色主题。在 iOS 26 上还可以使用 Liquid Glass。

## 安装

在 iPhone 上打开安装页面：[mattia17git.github.io/Riff](https://mattia17git.github.io/Riff/)。在那里可以通过 AltStore、SideStore 或 TrollStore 一键安装，有新版本时 Riff 会提醒你。

1. 在 [Releases](https://github.com/Mattia17git/Riff/releases/latest) 下载最新的 `Riff-x.y.z-N.ipa`。
2. 使用 [AltStore](https://altstore.io)、[SideStore](https://sidestore.io)、[Sideloadly](https://sideloadly.io) 或 [TrollStore](https://github.com/opa334/TrollStore) 安装。
3. 打开 Riff，按照欢迎页面完成设置。

> [!NOTE]
> IPA 未签名，侧载工具会用你的 Apple ID 进行签名。

## 连接 Spotify

没有 Spotify 也能用 Riff：搜索会使用公开音乐目录，调音器、和弦和节拍器无需任何账号。

<details>
<summary>设置自己的 Spotify Client ID</summary>

1. 打开 [Spotify Developer Dashboard](https://developer.spotify.com/dashboard)，创建一个启用 Web API 的应用。
2. 添加 Redirect URI `riff://callback`。
3. 把 Client ID 粘贴到 Riff（设置 → Spotify），或保存为仓库 secret `SPOTIFY_CLIENT_ID`。
4. 在 User Management 中添加会使用该应用的 Spotify 账号。

> [!IMPORTANT]
> 在 Spotify 的 Personal 方案中，应用所有者需要 Spotify Premium，最多可添加五位用户。控制播放同样需要 Premium。

</details>

## 构建

每次推送到 `main` 都会触发 GitHub Actions：在 `macos-26` 运行器上用 XcodeGen 生成项目，无签名编译，打包成 `.ipa` 并发布到 Releases。在 Mac 上：

```bash
brew install xcodegen
xcodegen generate
open Riff.xcodeproj
```

## 许可证

[MIT](../../LICENSE)。歌词来自 [LRCLIB](https://lrclib.net)，试听来自 iTunes Search API，音乐数据来自 Spotify Web API。Riff 与 Spotify 和 Apple 无关。
