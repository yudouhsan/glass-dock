# GlassDock

Dock に並んでいるサードパーティ製アプリのアイコンをスキャンし、統一感のあるガラス調（リキッドグラス風）スクワークルアイコンへ変換・適用できる macOS ユーティリティです。

> Transform third-party macOS Dock app icons into a cohesive glass style with one click.

## 主な機能

- **Dock アプリの自動検出**: Dock 内のサードパーティ製アプリを一覧表示し、任意のアプリを追加して個別に適用対象を選べます。
- **4 種類の変換スタイル**: 「枠消し拡大」「クリーン白」「カラーガラス」「クリアガラス」からスタイルを選び、背景除去や拡大率を調整してプレビューできます。
- **ワンクリック適用 & 元に戻す**: 選択したアプリのアイコンを一括で変換して Dock を再反映でき、いつでも元のアイコンへ復元できます。

## ビルド・起動方法

macOS 14 以降と Swift 6 以降の環境（Xcode または Command Line Tools）でビルドできます。

```sh
./build.sh
open build/GlassDock.app
```

> 一部のシステム保護されたアプリや `/Applications` 外のアクセス制限があるアプリではアイコン変更に管理者権限が必要になる場合があります。

## ライセンス

[MIT License](LICENSE)
