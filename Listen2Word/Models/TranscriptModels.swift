import Foundation

/// 说话人标记。
/// 说明：iOS 公开 API（Speech 框架）不提供说话人分离（diarization）能力，
/// 因此采用「启发式轮次检测 + 用户手动校正」的双层策略。
enum Speaker: String, Codable, CaseIterable, Identifiable {
    case me = "我"
    case other = "对方"

    var id: String { rawValue }
}

/// 一段完整的转写片段（一句话/一口气说完的内容）。
struct TranscriptSegment: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    /// 说话人
    var speaker: Speaker
    /// 转写文本（可被用户编辑）
    var text: String
    /// 片段开始时间（自会话开始起算的秒数）
    var start: TimeInterval
    /// 片段结束时间
    var end: TimeInterval
    /// 该片段的启发式判定置信度（0-1），仅用于 UI 提示"可能不准"
    var confidence: Double = 1.0

    /// 格式化时间戳，如 03:25
    var timecode: String {
        let s = Int(start)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

/// 一次会话（通话/语音聊天）的完整转写记录。
struct TranscriptSession: Identifiable, Codable, Equatable {
    /// 使用场景
    enum Scenario: String, Codable, CaseIterable, Identifiable {
        case phoneCall = "手机通话"
        case wechat = "微信语音"
        case tencentMeeting = "腾讯会议"
        case inPerson = "面对面"
        case other = "其他"

        var id: String { rawValue }
    }

    var id: UUID = UUID()
    /// 会话标题（默认按时间生成，可编辑）
    var title: String
    var createdAt: Date
    var scenario: Scenario
    /// 识别语言 BCP-47 标识，如 zh-CN
    var language: String
    /// 会话总时长（秒）
    var duration: TimeInterval
    var segments: [TranscriptSegment]
    /// 是否保存了原始音频文件
    var hasAudioFile: Bool = false

    /// 全文（用于搜索 / 导出）
    var plainText: String {
        segments.map { "[\($0.timecode)] \($0.speaker.rawValue)：\($0.text)" }
            .joined(separator: "\n")
    }
}
