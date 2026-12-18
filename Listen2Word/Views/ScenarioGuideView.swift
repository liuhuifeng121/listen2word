import SwiftUI

/// 各聊天场景的可实现范围与用户配合操作说明（App 内常驻说明页）。
struct ScenarioGuideView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                card(title: "① 手机通话（打电话）",
                     icon: "phone.fill",
                     color: .blue,
                     supports: ["✅ 自己的话", "✅ 对方的话（需开免提）"],
                     steps: ["先拨通电话", "点「免提」（扬声器）", "回到本 App 开始转写"],
                     limits: "iOS 不允许任何 App 拦截通话音频流。通话界面会覆盖本 App，iOS 13 起系统支持『画中画/后台』仅限音视频类，转写页会退到后台继续运行——请在控制中心确认录音点仍亮着。",
                     coop: "必须全程开免提外放；佩戴耳机时对方声音不会经过麦克风，无法转写。")

                card(title: "② 微信语音通话",
                     icon: "bubble.left.and.bubble.right.fill",
                     color: .green,
                     supports: ["✅ 自己的话", "✅ 对方的话（需开免提）"],
                     steps: ["接通微信语音", "打开免提（扬声器）", "切到本 App 开始转写"],
                     limits: "微信没有向第三方开放音频流接口，且通话中切换 App 会短暂中断画面但通话保持。声音经扬声器外放后由本 App 拾取。",
                     coop: "开免提；手机尽量放稳（别捂住扬声器）；环境安静时效果最好。")

                card(title: "③ 腾讯会议",
                     icon: "person.3.fill",
                     color: .purple,
                     supports: ["✅ 会议内多人发言（外放时）", "⭐ 官方云录制-转写更佳"],
                     steps: ["首选：会议内开启『云录制』，会后获取官方转写", "旁路方案：会议声音外放 + 本 App 转写"],
                     limits: "腾讯会议自身提供录制与转写能力，准确率更高且能区分参会人，应优先使用。本 App 适合你没有录制权限、或需要在本地留存文字记录的情况。",
                     coop: "外放播放会议音频；人多发言切换频繁时，说话人标签需在详情页手动校正。")

                card(title: "④ 说话人区分怎么用",
                     icon: "person.2.wave.2.fill",
                     color: .orange,
                     supports: [],
                     steps: ["App 用『音量骤降 + 停顿』启发式猜测轮次切换（不保证准确）", "说话人标签旁出现 ? 表示置信度低", "转写中：点底部按钮手动切换", "转写后：详情页左滑片段改说话人"],
                     limits: "iOS 公开 API 无说话人分离能力，本方案是尽力而为的辅助。手动校正后体验最佳。",
                     coop: "如果发现自动判断频繁出错，关掉自动切换，改为每次换人时点一下底部按钮。")

                card(title: "⑤ 隐私与合规",
                     icon: "lock.shield.fill",
                     color: .gray,
                     supports: [],
                     steps: ["所有音频与文字仅存于本机 Documents 目录，无云端上传", "优先使用端上识别（设备支持时离线可用）", "录音/转写他人前请告知并取得同意"],
                     limits: "未经同意录制他人对话可能违反当地法律法规及微信/腾讯会议用户协议，请合法合规使用。",
                     coop: "")
            }
            .padding()
        }
        .navigationTitle("场景使用说明")
    }

    private func card(title: String, icon: String, color: Color,
                      supports: [String], steps: [String], limits: String, coop: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(color)
            ForEach(supports, id: \.self) { Text($0).font(.subheadline) }
            ForEach(steps, id: \.self) { s in
                Label(s, systemImage: "chevron.right")
                    .font(.subheadline)
            }
            Text(limits)
                .font(.footnote)
                .foregroundStyle(.secondary)
            if !coop.isEmpty {
                Text("需要你配合：\(coop)")
                    .font(.footnote)
                    .foregroundStyle(.blue)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.08))
        .cornerRadius(12)
    }
}
