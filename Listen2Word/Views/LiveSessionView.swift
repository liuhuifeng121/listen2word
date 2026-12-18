import SwiftUI

/// 实时转写页：电平条、计时、当前说话人切换、逐字稿流式滚动。
struct LiveSessionView: View {
    @StateObject var recorder: SessionRecorder
    @Environment(\.dismiss) private var dismiss
    @State private var confirmStop = false

    var body: some View {
        VStack(spacing: 0) {
            scenarioHint

            // 顶部状态栏
            HStack {
                Circle().fill(recorder.status == .running ? .red : .gray)
                    .frame(width: 10, height: 10)
                Text(recorder.status == .running ? "转写中" : "已结束")
                    .font(.footnote)
                Spacer()
                Text(ExportManager.formatDuration(recorder.elapsed))
                    .font(.body.monospacedDigit())
                Spacer()
                // 电平条
                Capsule()
                    .fill(.green)
                    .frame(width: CGFloat(recorder.level) * 80 + 8, height: 6)
            }
            .padding()
            .background(.bar)

            // 逐字稿
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(recorder.segments) { seg in
                            SegmentRow(segment: seg, highlight: seg.confidence < 0.8)
                        }
                        if !recorder.liveText.isEmpty {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "waveform")
                                    .foregroundStyle(.secondary)
                                Text(recorder.liveText)
                                    .foregroundStyle(.secondary)
                            }
                            .id("live")
                        }
                    }
                    .padding()
                }
                .onChange(of: recorder.segments.count) { _ in
                    withAnimation { proxy.scrollTo("live", anchor: .bottom) }
                }
                .onChange(of: recorder.liveText) { _ in
                    proxy.scrollTo("live", anchor: .bottom)
                }
            }

            // 底部控制区
            VStack(spacing: 12) {
                if recorder.speakerSwitchHint {
                    Label("检测到说话人可能切换（自动判断不保证准确）",
                          systemImage: "exclamationmark.bubble")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }
                Button {
                    recorder.manualToggleSpeaker()
                } label: {
                    Label("说话人是：\(recorder.currentSpeaker.rawValue)（点我切换）",
                          systemImage: "person.2")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(recorder.status != .running)

                if let err = recorder.errorMessage {
                    Text(err).font(.footnote).foregroundStyle(.red)
                }

                Button(role: .destructive) {
                    confirmStop = true
                } label: {
                    Label("结束并保存", systemImage: "stop.circle.fill")
                        .font(.title3.bold())
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .background(.bar)
        }
        .navigationTitle("实时转写")
        .navigationBarBackButtonHidden(recorder.status == .running)
        .interactiveDismissDisabled(recorder.status == .running)
        .confirmationDialog(
            "结束本次转写并保存到历史会话？",
            isPresented: $confirmStop, titleVisibility: .visible) {
            Button("结束并保存", role: .destructive) {
                recorder.stop()
            }
        }
        .onAppear { Task { await recorder.start() } }
    }

    /// 按场景给用户操作提示（例如"请打开免提"）
    @ViewBuilder
    private var scenarioHint: some View {
        let tip: String
        switch recorder.scenario {
        case .phoneCall:
            tip = "手机通话：请先拨通电话并打开「免提」，再开始转写。不打开免提只能录到你自己的声音。"
        case .wechat:
            tip = "微信语音：请先接通语音通话并打开「免提」（扬声器）。微信不提供任何接口给第三方 App 读取通话流，外放+麦克风是唯一方案。"
        case .tencentMeeting:
            tip = "腾讯会议：推荐直接用会议自带的「云录制-转写」功能。本 App 适用于会议无录制权限时的旁路方案，同样需要外放。"
        case .inPerson:
            tip = "面对面交流：正常手持或放在桌上即可，iPhone 麦克风可覆盖 3~5 米。"
        case .other:
            tip = "提示：对方声音需经扬声器外放才能被拾取，佩戴耳机时只能转写你自己的声音。"
        }
        Label(tip, systemImage: "info.circle")
            .font(.footnote)
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.yellow.opacity(0.15))
    }
}

/// 单条片段
struct SegmentRow: View {
    let segment: TranscriptSegment
    var highlight = false

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(segment.timecode)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 44, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(segment.speaker.rawValue)
                        .font(.caption.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(segment.speaker == .me ? .blue.opacity(0.15) : .orange.opacity(0.15))
                        .cornerRadius(4)
                    if highlight {
                        Image(systemName: "questionmark.circle")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
                Text(segment.text)
            }
        }
    }
}
