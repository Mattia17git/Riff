<div align="center">

<img src="../assets/icon.png" width="128" alt="Riff">

# Riff

### どんな曲も、すぐに弾ける。

Spotify から曲を選ぶだけで、Riff がギターでの弾き方を教えてくれます。コード、キー、テンポ、カポ、チューニング、ストローク、そして同期する歌詞。<br>
チューナーとメトロノームも入っています。

[![Release](https://img.shields.io/github/v/release/Mattia17git/Riff?style=for-the-badge&logo=github&color=FF6B3D)](https://github.com/Mattia17git/Riff/releases/latest)
[![Build](https://img.shields.io/github/actions/workflow/status/Mattia17git/Riff/build.yml?style=for-the-badge&label=build&logo=githubactions&logoColor=white)](https://github.com/Mattia17git/Riff/actions)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-000000?style=for-the-badge&logo=apple&logoColor=white)

[English](../../README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [简体中文](README.zh-CN.md) · 日本語 · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md)

<br>

<img src="../assets/banner.svg" width="100%" alt="Riff">

</div>

## 機能

- いろいろな弾き方：カポを使ったいちばん簡単なバージョン、原曲キー、半音下げ、パワーコード。
- デバイス上でのコード検出：キー、テンポ、試聴に合わせて光るコード進行。
- カポとチューニングを解説：何フレットに付けるか、どの弦を合わせ直すか。チューナーは設定済みで開きます。
- 同期する歌詞：Spotify の再生に合わせて1行ずつ表示。
- 本格チューナー：弦の自動検出、10種類のチューニング、基準音、425〜455 Hz のキャリブレーション。
- コードとスケール：12のルート × 10種類のコード、すべての押さえ方、指板マップ、弦をはじく音。
- メトロノーム：タップテンポ、2/4 から 6/8 まで対応。
- 色を使わないブラックとホワイトのテーマ、iOS 26 では Liquid Glass も。
- 12言語：ウェルカム画面からすぐに切り替え可能。
- 左利きモード、ドレミ表記、シャープ／フラット表記。

## スクリーンショット

<div align="center">
<table>
<tr>
<td align="center"><img src="../assets/screen-welcome.svg" width="220" alt="ようこそ"><br><sub>ようこそ</sub></td>
<td align="center"><img src="../assets/screen-discover.svg" width="220" alt="見つける"><br><sub>見つける</sub></td>
<td align="center"><img src="../assets/screen-song.svg" width="220" alt="曲"><br><sub>曲</sub></td>
</tr>
<tr>
<td align="center"><img src="../assets/screen-tuner.svg" width="220" alt="チューナー"><br><sub>チューナー</sub></td>
<td align="center"><img src="../assets/screen-chords.svg" width="220" alt="コード"><br><sub>コード</sub></td>
<td align="center"><img src="../assets/screen-lyrics.svg" width="220" alt="歌詞"><br><sub>歌詞</sub></td>
</tr>
</table>
</div>

## しくみ

<img src="../assets/how-it-works.svg" width="100%" alt="しくみ">

Riff は30秒の試聴音源を取得し、iPhone 上で解析します。FFT によるクロマグラム、キー検出、Viterbi によるコード追跡、テンポ推定。そのうえで0〜7フレットのカポ位置と半音下げチューニングを評価し、いちばん弾きやすい方法を提案します。音声がアップロードされることはありません。

## テーマ

<img src="../assets/themes.svg" width="100%" alt="テーマ">

Riff はモノクロです。ブラックかホワイトのテーマを選べます。iOS 26 では Liquid Glass も使えます。

## インストール

iPhone でインストールページを開いてください：[mattia17git.github.io/Riff](https://mattia17git.github.io/Riff/)。AltStore、SideStore、TrollStore からワンタップでインストールでき、新しいバージョンが出ると Riff が知らせてくれます。

1. [Releases](https://github.com/Mattia17git/Riff/releases/latest) から最新の `Riff-x.y.z-N.ipa` をダウンロードします。
2. [AltStore](https://altstore.io)、[SideStore](https://sidestore.io)、[Sideloadly](https://sideloadly.io)、[TrollStore](https://github.com/opa334/TrollStore) のいずれかでインストールします。
3. Riff を開き、ウェルカム画面の案内に従います。

> [!NOTE]
> IPA は未署名です。サイドロードツールがあなたの Apple ID で署名します。

## Spotify と連携

Spotify がなくても Riff は使えます。検索は公開音楽カタログを使い、チューナー、コード、メトロノームにアカウントは不要です。

<details>
<summary>Spotify Client ID の設定</summary>

1. [Spotify Developer Dashboard](https://developer.spotify.com/dashboard) を開き、Web API を有効にしたアプリを作成します。
2. Redirect URI に `riff://callback` を追加します。
3. Client ID を Riff（設定 → Spotify）に貼り付けるか、リポジトリの secret `SPOTIFY_CLIENT_ID` として保存します。
4. User Management に、アプリを使う Spotify アカウントを追加します。

> [!IMPORTANT]
> Spotify の Personal プランでは、アプリのオーナーに Spotify Premium が必要で、追加できるユーザーは最大5人です。再生の操作にも Premium が必要です。

</details>

## ビルド

`main` に push するたびに GitHub Actions が動きます。`macos-26` ランナー上で XcodeGen によりプロジェクトを生成し、署名なしでビルドして `.ipa` にまとめ、Releases に公開します。Mac の場合：

```bash
brew install xcodegen
xcodegen generate
open Riff.xcodeproj
```

## ライセンス

[MIT](../../LICENSE)。歌詞は [LRCLIB](https://lrclib.net)、試聴音源は iTunes Search API、音楽データは Spotify Web API から取得しています。Riff は Spotify および Apple とは関係ありません。
