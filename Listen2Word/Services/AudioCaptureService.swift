import Foundation
import AVFoundation

/// 麦克风采集服务。
///
/// 关键点：使用 `.playAndRecord + defaultToSpeaker`，通话/微信/会议的对方声音
/// 从扬声器外放出来，由同一个麦克风一并拾取——这是 iOS 公开 API 下唯一可行的
/// "多方声音采集"方式（系统不允许 App 拦截通话或其他 App 的内部音频流）。
final class AudioCaptureService {
    /// 每个采集到的音频缓冲（送入语音识别）
    var onBuffer: ((AVAudioPCMBuffer) -> Void)?
    /// 实时音量（RMS，0~1），用于 UI 电平条和说话人启发式判断
    var onLevel: ((Float) -> Void)?
    /// 是否同步落盘保存原始音频（WAV）
    var saveAudioToFile = false

    private let engine = AVAudioEngine()
    private var audioFile: AVAudioFile?
    private(set) var isRunning = false

    func start() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .voiceChat,
                                options: [.defaultToSpeaker, .allowBluetooth])
        try session.setPreferredSampleRate(16_000)
        try session.setPreferredIOBufferDuration(0.1)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)

        if saveAudioToFile {
            let url = SessionStore.shared.baseURL
                .appendingPathComponent(UUID().uuidString + ".wav")
            audioFile = try? AVAudioFile(forWriting: url, settings: format.settings)
        }

        input.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] buffer, _ in
            guard let self else { return }
            self.onBuffer?(buffer)
            // 计算 RMS 音量
            if let ch = buffer.floatChannelData?[0] {
                let n = Int(buffer.frameLength)
                var sum: Float = 0
                for i in stride(from: 0, to: n, by: 4) { sum += ch[i] * ch[i] }
                let rms = sqrtf(sum / Float(max(n / 4, 1)))
                self.onLevel?(min(rms * 8, 1))
            }
            if let file = self.audioFile {
                try? file.write(from: buffer)
            }
        }

        engine.prepare()
        try engine.start()
        isRunning = true
    }

    /// 停止采集，返回已保存的音频文件路径（如开启了落盘）。
    func stop() -> URL? {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        isRunning = false
        defer { audioFile = nil }
        return audioFile?.url
    }
}
