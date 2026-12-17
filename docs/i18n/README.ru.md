<div align="center">

<img src="../assets/icon.png" width="128" alt="Riff">

# Riff

### Любая песня, готовая к игре.

Выбери любой трек в Spotify, и Riff покажет, как сыграть его на гитаре: аккорды, тональность, темп, каподастр, строй, бой и синхронизированный текст.<br>
Ещё есть тюнер и метроном.

[![Release](https://img.shields.io/github/v/release/Mattia17git/Riff?style=for-the-badge&logo=github&color=FF6B3D)](https://github.com/Mattia17git/Riff/releases/latest)
[![Build](https://img.shields.io/github/actions/workflow/status/Mattia17git/Riff/build.yml?style=for-the-badge&label=build&logo=githubactions&logoColor=white)](https://github.com/Mattia17git/Riff/actions)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-000000?style=for-the-badge&logo=apple&logoColor=white)

[English](../../README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · Русский · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md)

<br>

<img src="../assets/banner.svg" width="100%" alt="Riff">

</div>

## Возможности

- Разные способы сыграть: самый простой вариант с каподастром, исходная тональность, строй на полтона ниже и пауэр-аккорды.
- Распознавание аккордов на устройстве: тональность, темп и последовательность аккордов, которая подсвечивается во время превью.
- Каподастр и строй с пояснениями: какой лад, какие струны перестроить, а тюнер открывается уже настроенным.
- Синхронизированный текст под воспроизведение в Spotify, строка за строкой.
- Профессиональный тюнер: автоопределение струны, 10 строев, эталонные звуки, калибровка от 425 до 455 Гц.
- Аккорды и гаммы: 10 типов аккордов от 12 нот, все аппликатуры, карта грифа и звук щипковой струны.
- Метроном с тап-темпом и размерами от 2/4 до 6/8.
- Чёрная или белая тема без цветов и Liquid Glass на iOS 26.
- 12 языков, выбор прямо на экране приветствия.
- Режим для левши, ноты До Ре Ми, диезы или бемоли.

## Скриншоты

<div align="center">
<table>
<tr>
<td align="center"><img src="../assets/screen-welcome.svg" width="220" alt="Приветствие"><br><sub>Приветствие</sub></td>
<td align="center"><img src="../assets/screen-discover.svg" width="220" alt="Обзор"><br><sub>Обзор</sub></td>
<td align="center"><img src="../assets/screen-song.svg" width="220" alt="Песня"><br><sub>Песня</sub></td>
</tr>
<tr>
<td align="center"><img src="../assets/screen-tuner.svg" width="220" alt="Тюнер"><br><sub>Тюнер</sub></td>
<td align="center"><img src="../assets/screen-chords.svg" width="220" alt="Аккорды"><br><sub>Аккорды</sub></td>
<td align="center"><img src="../assets/screen-lyrics.svg" width="220" alt="Текст"><br><sub>Текст</sub></td>
</tr>
</table>
</div>

## Как это работает

<img src="../assets/how-it-works.svg" width="100%" alt="Как это работает">

Riff загружает 30-секундное превью и анализирует его на iPhone: хромаграмма через FFT, определение тональности, отслеживание аккордов алгоритмом Витерби и оценка темпа. Затем он оценивает каждую позицию каподастра от 0 до 7 и строй на полтона ниже и предлагает самые удобные варианты. Звук никуда не отправляется.

## Темы

<img src="../assets/themes.svg" width="100%" alt="Темы">

Riff чёрно-белый: выбери чёрную или белую тему. На iOS 26 есть ещё Liquid Glass.

## Установка

Открой страницу установки на iPhone: [mattia17git.github.io/Riff](https://mattia17git.github.io/Riff/). Там Riff ставится в одно касание через AltStore, SideStore или TrollStore, а приложение само сообщит о новой версии.

1. Скачай последний `Riff-x.y.z-N.ipa` на странице [Releases](https://github.com/Mattia17git/Riff/releases/latest).
2. Установи его через [AltStore](https://altstore.io), [SideStore](https://sidestore.io), [Sideloadly](https://sideloadly.io) или [TrollStore](https://github.com/opa334/TrollStore).
3. Открой Riff и пройди экран приветствия.

> [!NOTE]
> IPA не подписан: инструмент для сайдлоада подписывает его твоим Apple ID.

## Подключение Spotify

Riff работает и без Spotify: поиск использует открытый музыкальный каталог, а тюнеру, аккордам и метроному аккаунт не нужен.

<details>
<summary>Настройка своего Client ID Spotify</summary>

1. Открой [Spotify Developer Dashboard](https://developer.spotify.com/dashboard) и создай приложение с включённым Web API.
2. Добавь Redirect URI `riff://callback`.
3. Вставь Client ID в Riff (Настройки → Spotify) или сохрани его как секрет репозитория `SPOTIFY_CLIENT_ID`.
4. В разделе User Management добавь аккаунты Spotify, которые будут пользоваться приложением.

> [!IMPORTANT]
> На тарифе Personal владельцу приложения нужен Spotify Premium, и можно добавить до пяти пользователей. Управление воспроизведением тоже требует Premium.

</details>

## Сборка

Каждый push в `main` запускает GitHub Actions: проект генерируется XcodeGen на раннере `macos-26`, собирается без подписи, упаковывается в `.ipa` и публикуется в Releases. На Mac:

```bash
brew install xcodegen
xcodegen generate
open Riff.xcodeproj
```

## Лицензия

[MIT](../../LICENSE). Тексты песен от [LRCLIB](https://lrclib.net), превью из iTunes Search API, музыкальные данные из Spotify Web API. Riff не связан со Spotify или Apple.
