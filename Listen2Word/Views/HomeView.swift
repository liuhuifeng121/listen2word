import SwiftUI

/// 首页：权限引导 + 选择场景开始转写 + 历史会话入口。
struct HomeView: View {
    @StateObject private var permissions = PermissionManager.shared
    @State private var showScenarioGuide = false
    @State private var recorder: SessionRecorder?
    @State private var selectedScenario: TranscriptSession.Scenario = .phoneCall
    @State private var showScenarioPicker = false

    var body: some View {
        List {
            // 权限状态卡
            Section {
                if permissions.allGranted {
                    Label("麦克风与语音识别权限已就绪", systemImage: "checkmark.shield.fill")
                        .foregroundStyle(.green)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("需要两项权限才能工作", systemImage: "lock.shield")
                            .font(.headline)
                        Text("· 麦克风：采集通话/语音聊天的声音\n· 语音识别：在设备上把声音转成文字\n\n转写数据只保存在你的手机里，不会上传。")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        if permissions.microphone == .denied || permissions.speech == .denied {
                            Button("去系统设置开启权限") { permissions.openSettings() }
                                .buttonStyle(.borderedProminent)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            // 开始转写
            Section("开始新的转写") {
                Picker("场景", selection: $selectedScenario) {
                    ForEach(TranscriptSession.Scenario.allCases) { Text($0.rawValue).tag($0) }
                }
                Button {
                    beginSession()
                } label: {
                    Label("开始转写", systemImage: "record.circle")
                        .font(.title3.bold())
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)

                Button("各场景怎么用？（重要说明）") { showScenarioGuide = true }
                    .font(.footnote)
            }

            // 历史会话
            Section("历史会话") {
                let sessions = SessionStore.shared.sessions
                if sessions.isEmpty {
                    Text("还没有保存的转写记录").foregroundStyle(.secondary)
                } else {
                    ForEach(sessions.prefix(10)) { s in
                        NavigationLink(s.title) {
                            SessionDetailView(session: s)
                        }
                    }
                    NavigationLink("查看全部") { SessionListView() }
                }
            }
        }
        .navigationTitle("听写 Lite")
        .navigationDestination(isPresented: Binding(
            get: { recorder != nil },
            set: { if !$0 { recorder = nil } })) {
            if let r = recorder { LiveSessionView(recorder: r) }
        }
        .sheet(isPresented: $showScenarioGuide) { ScenarioGuideView() }
        .onAppear { permissions.refresh() }
    }

    private func beginSession() {
        permissions.requestAll { granted in
            guard granted else { return }
            recorder = SessionRecorder(scenario: selectedScenario)
        }
    }
}
