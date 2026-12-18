import SwiftUI

/// 全部历史会话（带全局搜索）。
struct SessionListView: View {
    @State private var query = ""
    @State private var results: [(session: TranscriptSession, hits: [TranscriptSegment])] = []

    var body: some View {
        List {
            if query.isEmpty {
                ForEach(SessionStore.shared.sessions) { s in
                    NavigationLink(s.title) { SessionDetailView(session: s) }
                }
            } else {
                if results.isEmpty {
                    Text("无匹配结果").foregroundStyle(.secondary)
                }
                ForEach(results, id: \.session.id) { item in
                    NavigationLink {
                        SessionDetailView(session: item.session, initialQuery: query)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.session.title).font(.headline)
                            if let first = item.hits.first {
                                Text("\(first.timecode) \(first.speaker.rawValue)：\(first.text)")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("历史会话")
        .searchable(text: $query, prompt: "搜索标题或转写内容")
        .onChange(of: query) { q in
            results = SessionStore.shared.search(q)
        }
    }
}

/// 会话详情：查看、编辑（改说话人/改文字/删除片段）、搜索、导出、删除会话。
struct SessionDetailView: View {
    @State var session: TranscriptSession
    var initialQuery: String = ""

    @State private var query = ""
    @State private var shareURL: URL?
    @State private var showShare = false
    @State private var showEdit = false
    @State private var editingSegment: TranscriptSegment?

    var body: some View {
        let visible = query.isEmpty
            ? session.segments
            : session.segments.filter { $0.text.localizedCaseInsensitiveContains(query) }

        List {
            Section {
                LabeledContent("时长", value: ExportManager.formatDuration(session.duration))
                LabeledContent("场景", value: session.scenario.rawValue)
                LabeledContent("片段数", value: "\(session.segments.count)")
            }

            Section("逐字稿") {
                ForEach(visible) { seg in
                    SegmentRow(segment: seg)
                        .swipeActions {
                            Button("编辑") { editingSegment = seg; showEdit = true }
                                .tint(.blue)
                            Button("删除", role: .destructive) { delete(seg) }
                            Button(seg.speaker == .me ? "改为对方" : "改为我") { toggleSpeaker(seg) }
                                .tint(.orange)
                        }
                }
            }
        }
        .navigationTitle(session.title)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Menu {
                    ForEach(ExportManager.Format.allCases) { f in
                        Button(f.rawValue) {
                            shareURL = ExportManager.export(session: session, format: f)
                            showShare = shareURL != nil
                        }
                    }
                } label: {
                    Label("导出", systemImage: "square.and.arrow.up")
                }
                Button(role: .destructive) {
                    SessionStore.shared.delete(session)
                    // 返回上一页
                } label: {
                    Label("删除会话", systemImage: "trash")
                }
            }
        }
        .searchable(text: $query, prompt: "在本会话内搜索")
        .sheet(isPresented: $showShare) {
            if let url = shareURL { ShareSheet(items: [url]) }
        }
        .sheet(isPresented: $showEdit) {
            if let seg = editingSegment {
                SegmentEditSheet(segment: seg) { updated in
                    if let idx = session.segments.firstIndex(where: { $0.id == updated.id }) {
                        session.segments[idx] = updated
                        save()
                    }
                }
            }
        }
        .onAppear {
            if !initialQuery.isEmpty { query = initialQuery }
        }
    }

    private func save() {
        SessionStore.shared.save(session)
    }

    private func toggleSpeaker(_ seg: TranscriptSegment) {
        guard let idx = session.segments.firstIndex(where: { $0.id == seg.id }) else { return }
        session.segments[idx].speaker = seg.speaker == .me ? .other : .me
        session.segments[idx].confidence = 1.0
        save()
    }

    private func delete(_ seg: TranscriptSegment) {
        session.segments.removeAll { $0.id == seg.id }
        save()
    }
}

/// 编辑单条片段：改文字、改说话人。
struct SegmentEditSheet: View {
    @State var segment: TranscriptSegment
    var onSave: (TranscriptSegment) -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Picker("说话人", selection: $segment.speaker) {
                    ForEach(Speaker.allCases) { Text($0.rawValue).tag($0) }
                }
                Section("内容") {
                    TextField("转写文本", text: $segment.text, axis: .vertical)
                        .lineLimit(4...8)
                        .focused($focused)
                }
            }
            .navigationTitle("编辑片段")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(segment)
                        dismiss()
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
            .onAppear { focused = true }
        }
    }
}
