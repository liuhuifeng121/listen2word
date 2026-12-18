import Foundation

/// 会话存储：JSON 文件落盘在 Documents/Listen2Word/Sessions/ 下，
/// 原始音频（如开启）存为 WAV。不使用 iCloud/云同步，数据完全留在本机。
final class SessionStore: ObservableObject {
    static let shared = SessionStore()

    @Published private(set) var sessions: [TranscriptSession] = []

    private let fileManager = FileManager.default
    private let queue = DispatchQueue(label: "com.listen2word.store", qos: .utility)

    var baseURL: URL {
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("Listen2Word/Sessions", isDirectory: true)
    }

    private init() {
        try? fileManager.createDirectory(at: baseURL, withIntermediateDirectories: true)
        reload()
    }

    func reload() {
        queue.async { [weak self] in
            guard let self else { return }
            let urls = (try? self.fileManager.contentsOfDirectory(
                at: self.baseURL, includingPropertiesForKeys: nil))?.filter { $0.pathExtension == "json" } ?? []
            let loaded = urls.compactMap { url -> TranscriptSession? in
                guard let data = try? Data(contentsOf: url) else { return nil }
                return try? JSONDecoder().decode(TranscriptSession.self, from: data)
            }.sorted { $0.createdAt > $1.createdAt }
            DispatchQueue.main.async { self.sessions = loaded }
        }
    }

    func save(_ session: TranscriptSession) {
        queue.async { [weak self] in
            guard let self else { return }
            let url = self.baseURL.appendingPathComponent(session.id.uuidString + ".json")
            if let data = try? JSONEncoder().encode(session) {
                try? data.write(to: url, options: .atomic)
            }
        }
        reload()
    }

    func delete(_ session: TranscriptSession) {
        queue.async { [weak self] in
            guard let self else { return }
            let json = self.baseURL.appendingPathComponent(session.id.uuidString + ".json")
            let wav = self.baseURL.appendingPathComponent(session.id.uuidString + ".wav")
            try? self.fileManager.removeItem(at: json)
            try? self.fileManager.removeItem(at: wav)
        }
        reload()
    }

    func audioFileURL(for session: TranscriptSession) -> URL {
        baseURL.appendingPathComponent(session.id.uuidString + ".wav")
    }

    /// 按关键字搜索所有会话（标题 + 全文），返回 (会话, 命中片段)。
    func search(_ query: String) -> [(session: TranscriptSession, hits: [TranscriptSegment])] {
        guard !query.isEmpty else { return [] }
        var result: [(TranscriptSession, [TranscriptSegment])] = []
        for s in sessions {
            let titleHit = s.title.localizedCaseInsensitiveContains(query)
            let segHits = s.segments.filter { $0.text.localizedCaseInsensitiveContains(query) }
            if titleHit || !segHits.isEmpty {
                result.append((s, segHits))
            }
        }
        return result
    }
}
