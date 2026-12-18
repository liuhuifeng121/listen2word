import Foundation
import AVFoundation
import Combine

enum RecorderStatus {
    case idle, running, paused, finished
}

/// 一次转写会话的总控：串联 音频采集 → 语音识别 → 说话人启发式 → 时间戳 → 保存。
@MainActor
final class SessionRecorder: ObservableObject {
    // MARK: - 驱动 UI 的状态
    @Published var status: RecorderStatus = .idle
    @Published var liveText = ""                       // 正在说的这句话（部分结果）
    @Published var segments: [TranscriptSegment] = []  // 已完成的片段
    @Published var currentSpeaker: Speaker = .me       // 当前说话人（启发式 + 手动）
    @Published var elapsed: TimeInterval = 0           // 会话时长
    @Published var level: Float = 0                    // 麦克风电平 0~1
    @Published var errorMessage: String?
    @Published var speakerSwitchHint = false           // 提示用户"检测到轮次切换，可能不准"

    let scenario: TranscriptSession.Scenario
    let language: String
    /// 是否自动切换说话人（可关掉改为纯手动）
    var autoSpeakerDetection = true

    private let capture = AudioCaptureService()
    private var transcription: TranscriptionService?
    private var timer: AnyCancellable?
    private var idleTimer: AnyCancellable?
    private var sessionStart = Date()
    private var utteranceStart: TimeInterval = 0
    private var utteranceLevels: [Float] = []
    private var previousUtteranceLevel: Float = 0
    private var savedAudioURL: URL?
    /// 手动切换过的标记：最后一次手动指定说话人后，本次会话内不再自动切换
    private var manualSpeakerLock = false

    init(scenario: TranscriptSession.Scenario, language: String = "zh-CN") {
        self.scenario = scenario
        self.language = language
    }

    // MARK: - 生命周期

    func start() async {
        do {
            transcription = TranscriptionService(localeIdentifier: language)
            transcription?.onPartialResult = { [weak self] text in
                DispatchQueue.main.async { self?.liveText = text }
            }
            transcription?.onFinalResult = { [weak self] text in
                DispatchQueue.main.async { self?.finishUtterance(text: text) }
            }
            transcription?.onError = { [weak self] msg in
                DispatchQueue.main.async { self?.errorMessage = msg }
            }

            capture.saveAudioToFile = true
            capture.onBuffer = { [weak self] buffer in
                self?.transcription?.append(buffer)
            }
            capture.onLevel = { [weak self] lvl in
                DispatchQueue.main.async {
                    self?.level = lvl
                    self?.utteranceLevels.append(lvl)
                }
            }

            sessionStart = Date()
            utteranceStart = 0
            try capture.start()
            transcription?.start()
            status = .running

            timer = Timer.publish(every: 1, on: .main, in: .common)
                .autoconnect()
                .sink { [weak self] _ in
                    guard let self else { return }
                    self.elapsed = Date().timeIntervalSince(self.sessionStart)
                    // 静默超过 2.5 秒：认为这句话说完了，主动截断识别
                    if self.level < 0.02 {
                        self.silenceTicks += 1
                        if self.silenceTicks == 3 { self.transcription?.flushUtterance() }
                    } else {
                        self.silenceTicks = 0
                    }
                }
        } catch {
            errorMessage = "无法启动麦克风：\(error.localizedDescription)"
        }
    }

    private var silenceTicks = 0

    func stop() {
        let audioURL = capture.stop()
        transcription?.stop()
        timer?.cancel()
        idleTimer?.cancel()
        // 若还有没截断的半句话，先结束
        if !liveText.isEmpty {
            finishUtterance(text: liveText)
        }
        status = .finished
        savedAudioURL = audioURL
        persistSession()
    }

    // MARK: - 片段组装

    private func finishUtterance(text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        liveText = ""
        silenceTicks = 0
        guard !trimmed.isEmpty, status == .running else { return }

        let end = Date().timeIntervalSince(sessionStart)
        let avgLevel = utteranceLevels.isEmpty ? 0
            : utteranceLevels.reduce(0, +) / Float(utteranceLevels.count)
        utteranceLevels = []

        // ---- 说话人启发式 ----
        var speaker = currentSpeaker
        var confidence = 1.0
        if autoSpeakerDetection && !manualSpeakerLock {
            // 经验规则：对方声音经扬声器外放，通常音量明显更低、更"闷"。
            // 当这句话平均电平相对上一句骤降超过 55%，且间隔较久时，判定为轮次切换。
            let gap = end - utteranceStart
            if previousUtteranceLevel > 0.05, avgLevel > 0.02,
               avgLevel < previousUtteranceLevel * 0.45, gap > 1.0 {
                speaker = speaker == .me ? .other : .me
                confidence = 0.5
                speakerSwitchHint = true
            }
        }
        previousUtteranceLevel = avgLevel

        let segment = TranscriptSegment(
            speaker: speaker,
            text: trimmed,
            start: utteranceStart,
            end: end,
            confidence: confidence)
        segments.append(segment)
        utteranceStart = end
    }

    // MARK: - 用户手动操作

    /// 手动切换当前说话人（会话进行中点按）
    func manualToggleSpeaker() {
        currentSpeaker = currentSpeaker == .me ? .other : .me
        manualSpeakerLock = true   // 手动介入后停用自动判断，避免来回跳
        speakerSwitchHint = false
    }

    // MARK: - 保存

    private func persistSession() {
        let session = TranscriptSession(
            title: defaultTitle(),
            createdAt: sessionStart,
            scenario: scenario,
            language: language,
            duration: elapsed,
            segments: segments,
            hasAudioFile: savedAudioURL != nil)
        SessionStore.shared.save(session)
    }

    private func defaultTitle() -> String {
        let df = DateFormatter()
        df.dateFormat = "MM-dd HH:mm"
        return "\(scenario.rawValue) · \(df.string(from: sessionStart))"
    }
}
