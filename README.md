# Music Library Exporter

macOSのMusic.appライブラリをCSV/JSON形式でエクスポートするコマンドラインツール。

iTunes Library Frameworkを使用して、再生回数やスキップ回数などのメタデータを含むライブラリ情報を定期的にエクスポートできます。

## 機能

- Music.appライブラリをCSVまたはJSON形式でエクスポート
- 再生回数、スキップ回数、最終再生日時などのメタデータを含む
- launchdによる定期実行に対応

## 必要条件

- macOS 10.15以降
- Swift 5.9以降

## ビルド

```bash
swift build -c release
```

ビルドされたバイナリは `.build/release/music-library-exporter` に生成されます。

## 使い方

```bash
# CSV形式で出力（デフォルト）
.build/release/music-library-exporter

# JSON形式で出力
.build/release/music-library-exporter --json

# 出力先を指定
.build/release/music-library-exporter --csv ~/Music/library_snapshot.csv
.build/release/music-library-exporter --json ~/Music/library_snapshot.json

# ヘルプ
.build/release/music-library-exporter --help
```

## 出力項目

| 項目 | 説明 |
|------|------|
| snapshot_date | エクスポート日時 |
| persistent_id | トラックの固有ID（16 桁の大文字 16 進数。Music Library XML の Persistent ID と同じ値） |
| title | 曲名 |
| artist | アーティスト名 |
| album_artist | アルバムアーティスト名 |
| album | アルバム名 |
| genre | ジャンル |
| kind | メディアタイプ |
| total_time | 再生時間（ミリ秒） |
| disc_number | ディスク番号 |
| disc_count | ディスク総数 |
| track_number | トラック番号 |
| track_count | トラック総数 |
| year | 年 |
| date_added | 追加日 |
| play_count | 再生回数 |
| last_played_date | 最終再生日時 |
| skip_count | スキップ回数 |
| skip_date | 最終スキップ日時 |
| rating | レーティング |
| loved | お気に入り |
| location | ファイルパス |

## 定期実行（launchd）

毎日自動でエクスポートする設定例：

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.example.music-library-exporter</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/local/bin/music-library-exporter</string>
        <string>--csv</string>
        <string>/Users/YOUR_USERNAME/Music/snapshots/library.csv</string>
    </array>
    <key>StartCalendarInterval</key>
    <dict>
        <key>Hour</key>
        <integer>23</integer>
        <key>Minute</key>
        <integer>0</integer>
    </dict>
</dict>
</plist>
```

1. 上記を `~/Library/LaunchAgents/com.example.music-library-exporter.plist` として保存
2. `launchctl load ~/Library/LaunchAgents/com.example.music-library-exporter.plist`

## ライセンス

MIT License
