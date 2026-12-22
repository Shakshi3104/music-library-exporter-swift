import Foundation
import iTunesLibrary

/// Music Library Exporter
/// iTunes Library Frameworkを使用してMusic.appのライブラリをCSV/JSONにエクスポートする
@main
struct MusicLibraryExporter {
    static func main() {
        let arguments = CommandLine.arguments

        // ヘルプ表示
        if arguments.contains("-h") || arguments.contains("--help") {
            printUsage()
            return
        }

        // 出力形式
        let format: OutputFormat = arguments.contains("--json") ? .json : .csv

        // 出力先
        let outputPath = getOutputPath(from: arguments, format: format)

        // エクスポート実行
        do {
            let exporter = LibraryExporter()
            try exporter.export(to: outputPath, format: format)
            print("エクスポート完了: \(outputPath)")
        } catch {
            fputs("エラー: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }

    static func printUsage() {
        print("""
        Music Library Exporter

        使い方:
            music-library-exporter [オプション] [出力ファイル]

        オプション:
            --csv       CSV形式で出力（デフォルト）
            --json      JSON形式で出力
            -h, --help  このヘルプを表示

        例:
            music-library-exporter
            music-library-exporter --json
            music-library-exporter --csv ~/Music/library_snapshot.csv
            music-library-exporter --json ~/Music/library_snapshot.json

        出力ファイルを指定しない場合、タイムスタンプ付きのファイル名で
        カレントディレクトリに出力されます。
        """)
    }

    static func getOutputPath(from arguments: [String], format: OutputFormat) -> String {
        // 引数から出力パスを探す
        for (index, arg) in arguments.enumerated() {
            if !arg.hasPrefix("-") && index > 0 {
                let prev = arguments[index - 1]
                if !prev.hasPrefix("-") || prev == "--csv" || prev == "--json" {
                    continue
                }
                return arg
            }
        }

        // 最後の引数がオプションでなければそれを使う
        if let last = arguments.last, !last.hasPrefix("-"), arguments.count > 1 {
            return last
        }

        // デフォルトのファイル名
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd_HHmmss"
        let timestamp = dateFormatter.string(from: Date())
        let ext = format == .json ? "json" : "csv"
        return "music_library_\(timestamp).\(ext)"
    }
}

enum OutputFormat {
    case csv
    case json
}

/// ライブラリエクスポーター
class LibraryExporter {

    func export(to path: String, format: OutputFormat) throws {
        // iTunes Libraryを読み込み
        let library = try ITLibrary(apiVersion: "1.1")

        print("ライブラリを読み込み中...")
        print("トラック数: \(library.allMediaItems.count)")

        // トラック情報を収集
        let tracks = library.allMediaItems.map { item -> TrackInfo in
            TrackInfo(
                // Music Library XML の "Persistent ID" と同じ 16 桁の大文字 16 進数にそろえる
                persistentID: String(format: "%016llX", item.persistentID.uint64Value),
                title: item.title,
                artist: item.artist?.name,
                albumArtist: item.album.albumArtist,
                album: item.album.title,
                genre: item.genre,
                kind: item.mediaKind.description,
                totalTime: item.totalTime,
                discNumber: item.album.discNumber,
                discCount: item.album.discCount,
                trackNumber: item.album.trackCount > 0 ? item.trackNumber : 0,
                trackCount: item.album.trackCount,
                year: item.year,
                dateAdded: item.addedDate,
                playCount: item.playCount,
                lastPlayedDate: item.lastPlayedDate,
                skipCount: item.skipCount,
                skipDate: item.skipDate,
                rating: item.rating,
                loved: item.isRatingComputed == false && item.rating == 100,
                location: item.location?.path
            )
        }

        // 出力
        let url = URL(fileURLWithPath: path)

        switch format {
        case .csv:
            try exportCSV(tracks: tracks, to: url)
        case .json:
            try exportJSON(tracks: tracks, to: url)
        }
    }

    private func exportCSV(tracks: [TrackInfo], to url: URL) throws {
        var csv = "snapshot_date,persistent_id,title,artist,album_artist,album,genre,kind,total_time,disc_number,disc_count,track_number,track_count,year,date_added,play_count,last_played_date,skip_count,skip_date,rating,loved,location\n"

        let dateFormatter = ISO8601DateFormatter()
        let snapshotDate = dateFormatter.string(from: Date())

        for track in tracks {
            let fields: [String] = [
                snapshotDate,
                escapeCSV(track.persistentID),
                escapeCSV(track.title),
                escapeCSV(track.artist ?? ""),
                escapeCSV(track.albumArtist ?? ""),
                escapeCSV(track.album ?? ""),
                escapeCSV(track.genre ?? ""),
                escapeCSV(track.kind),
                String(track.totalTime),
                String(track.discNumber),
                String(track.discCount),
                String(track.trackNumber),
                String(track.trackCount),
                String(track.year),
                track.dateAdded.map { dateFormatter.string(from: $0) } ?? "",
                String(track.playCount),
                track.lastPlayedDate.map { dateFormatter.string(from: $0) } ?? "",
                String(track.skipCount),
                track.skipDate.map { dateFormatter.string(from: $0) } ?? "",
                String(track.rating),
                track.loved ? "true" : "false",
                escapeCSV(track.location ?? "")
            ]
            csv += fields.joined(separator: ",") + "\n"
        }

        try csv.write(to: url, atomically: true, encoding: .utf8)
    }

    private func exportJSON(tracks: [TrackInfo], to url: URL) throws {
        let snapshot = LibrarySnapshot(
            snapshotDate: Date(),
            trackCount: tracks.count,
            tracks: tracks
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let data = try encoder.encode(snapshot)
        try data.write(to: url)
    }

    private func escapeCSV(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") {
            return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return value
    }
}

/// トラック情報
struct TrackInfo: Codable {
    let persistentID: String
    let title: String
    let artist: String?
    let albumArtist: String?
    let album: String?
    let genre: String?
    let kind: String
    let totalTime: Int
    let discNumber: Int
    let discCount: Int
    let trackNumber: Int
    let trackCount: Int
    let year: Int
    let dateAdded: Date?
    let playCount: Int
    let lastPlayedDate: Date?
    let skipCount: Int
    let skipDate: Date?
    let rating: Int
    let loved: Bool
    let location: String?
}

/// ライブラリスナップショット
struct LibrarySnapshot: Codable {
    let snapshotDate: Date
    let trackCount: Int
    let tracks: [TrackInfo]
}

/// ITLibMediaItemMediaKindの説明
extension ITLibMediaItemMediaKind: @retroactive CustomStringConvertible {
    public var description: String {
        switch self {
        case .kindUnknown: return "Unknown"
        case .kindSong: return "Song"
        case .kindMovie: return "Movie"
        case .kindPodcast: return "Podcast"
        case .kindAudiobook: return "Audiobook"
        case .kindPDFBooklet: return "PDF Booklet"
        case .kindMusicVideo: return "Music Video"
        case .kindTVShow: return "TV Show"
        case .kindInteractiveBooklet: return "Interactive Booklet"
        case .kindHomeVideo: return "Home Video"
        case .kindRingtone: return "Ringtone"
        case .kindDigitalBooklet: return "Digital Booklet"
        case .kindIOSApplication: return "iOS Application"
        case .kindVoiceMemo: return "Voice Memo"
        case .kindiTunesU: return "iTunes U"
        case .kindBook: return "Book"
        case .kindPDFBook: return "PDF Book"
        case .kindAlertTone: return "Alert Tone"
        @unknown default: return "Unknown"
        }
    }
}
