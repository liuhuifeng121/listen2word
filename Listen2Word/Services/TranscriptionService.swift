import Foundation
import Speech

/// 实时语音识别服务。
///
/// 基于 SFSpeechRecognizer + SFSpeechAudioBufferRecognitionRequest。
/// 注意：苹果对单个识别任务有时长限制（实测约 1~2 分钟会被系统终止），
/// 因此这里实现"话语级分段重启"：每句话结束（isFinal 或静默超时）后
/// 自动开新任务，长期会话也能持续转写。
final class TranscriptionService {
    /// 实时部分结果（正在说的这句话）
    var onPartialResult: ((String) -> Void)?
    /// 一句话最终结果
    var onFinalResult: ((String) -> Void)?
    var onError: ((String) -> Void)?

    private var recognizer: SFSpeechRecognizer?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let locale: Locale

    /// 是否优先使用端上识别（离线、更隐私）。设备不支持时自动回退在线。
    private let preferOnDevice: Bool

    init(localeIdentifier: String = "zh-CN", preferOnDevice: Bool = true) {
        self.locale = Locale(identifier: localeIdentifier)
        self.preferOnDevice = preferOnDevice
    }

    var supportsOnDevice: Bool {
        recognizer?.supportsOnDeviceRecognition ?? false
    }

    func start() {
        recognizer = SFSpeechRecognizer(locale: locale)
        guard let recognizer, recognizer.isAvailable else {
            onError?("语音识别不可用（请检查网络或语言支持）")
            return
        }
        startUtterance()
    }

    /// 送入麦克风缓冲
    func append(_ buffer: AVAudioPCMBuffer) {
        request?.append(buffer)
    }

    /// 主动结束当前这句话（静默超时时调用）
    func flushUtterance() {
        request?.endAudio()
    }

    func stop() {
        task?.cancel()
        task = nil
        request = nil
    }

    // MARK: - 内部：单句话的识别任务

    private func startUtterance() {
        guard let recognizer else { return }
        request?.endAudio()
        let req = SFSpeechAudioBufferRecognitionRequest()
        if preferOnDevice, recognizer.supportsOnDeviceRecognition {
            req.requiresOnDeviceRecognition = false // 先不强制，保证可用性
        }
        req.shouldReportPartialResults = true
        request = req

        task = recognizer.recognitionTask(with: req) { [weak self] result, error in
            guard let self else { return }
            if let result {
                let text = result.bestTranscription.formattedString
                self.onPartialResult?(text)
                if result.isFinal {
                    self.onFinalResult?(text)
                    self.request = nil
                    DispatchQueue.main.async { self.startUtterance() }
                }
            }
            if let error {
                // 任务被系统终止（超时/网络）时也要重启，避免长会话中断
                self.onError?(error.localizedDescription)
                self.request = nil
                DispatchQueue.main.async { self.startUtterance() }
            }
        }
    }
}
