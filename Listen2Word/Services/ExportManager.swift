import Foundation
import SwiftUI

/// 导出为文本文件并通过系统分享面板发送（微信/AirDrop/邮件/文件 App 等）。
enum ExportManager {
    enum Format: String, CaseIterable, Identifiable {
        case txt = "纯文本 (.txt)"
        case markdown = "Markdown (.md)"
        case csv = "表格 (.csv)"

        var id: String { rawValue }

        var fileExtension: String {
            switch self {
            case .txt: return "txt"
            case .markdown: return "md"
            case .csv: return "csv"
            }
        }
    }

    static func render(session: TranscriptSession, format: Format) -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd HH:mm"
        switch format {
        case .txt:
            return """
            \(session.title)
            时间：\(df.string(from: session.createdAt))   时长：\(formatDuration(session.duration))
            场景：\(session.scenario.rawValue)

            \(session.plainText)
            """
        case .markdown:
            let body = session.segments.map {
                "| \($0.timecode) | \($0.speaker.rawValue) | \($0.text) |"
            }.joined(separator: "\n")
            return """
            # \(session.title)

            - 时间：\(df.string(from: session.createdAt))
            - 时长：\(formatDuration(session.duration))
            - 场景：\(session.scenario.rawValue)

            | 时间 | 说话人 | 内容 |
            |---|---|---|
            \(body)
            """
        case .csv:
            var rows = ["时间,说话人,内容"]
            for seg in session.segments {
                let text = seg.text.replacingOccurrences(of: "\"", with: "\"\"")
                rows.append("\(seg.timecode),\(seg.speaker.rawValue),\"\(text)\"")
            }
            return rows.joined(separator: "\n")
        }
    }

    static func export(session: TranscriptSession, format: Format) -> URL? {
        let content = render(session: session, format: format)
        let safeTitle = session.title.replacingOccurrences(of: "/", with: "-")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(safeTitle).\(format.fileExtension)")
        do {
            try content.data(using: .utf8)?.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    static func formatDuration(_ t: TimeInterval) -> String {
        let s = Int(t)
        return String(format: "%02d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60)
    }
}

/// SwiftUI 分享面板包装
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
