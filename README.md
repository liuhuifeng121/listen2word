# 听写 Lite（Listen2Word）

在 iPhone 上对**手机通话 / 微信语音 / 腾讯会议 / 面对面交流**进行实时逐字稿转写：
麦克风采集 → 实时语音识别 → 说话人区分（启发式+手动校正）→ 时间戳标注 → 编辑/搜索 → 按会话保存导出。

---

## 一、如何在 iPhone 上安装（三种路线）

- **没有 Mac（推荐先看这个）**：GitHub 云端 Mac 编译 + Windows 上 Sideloadly 签名安装，全程免费——详见 [docs/无Mac安装指南.md](docs/无Mac安装指南.md)（含一键编译 workflow `.github/workflows/build-ios.yml`）。
- **有 Mac**：安装 [XcodeGen](https://github.com/yonaskolb/XcodeGen)（`brew install xcodegen`）→ 工程根目录执行 `xcodegen generate` → 用 Xcode 打开、插 iPhone、点 Run。免费 Apple ID 签名 7 天有效，到期重新 Run。

系统要求：iOS 16.0+，iPhone（`TARGETED_DEVICE_FAMILY=1`，未适配 iPad）。

## 二、iOS 系统限制下各场景的可实现范围（重要）

| 场景 | 能转写谁 | 用户需要配合的操作 | 说明 |
|---|---|---|---|
| 手机通话 | 自己 + 对方 | **拨通后开免提** | iOS 不允许 App 拦截通话音频流（CallKit 无此能力，CallRecorder 属私有授权）。唯一方案：对方声音经扬声器外放、由麦克风拾取。转写期间本 App 在后台运行，请留意状态栏录音指示灯。 |
| 微信语音 | 自己 + 对方 | **接通后开免提** | 微信未向第三方开放任何音频接口。切到本 App 时通话保持不断，声音外放被拾取。戴耳机 = 对方声音完全录不到。 |
| 腾讯会议 | 会议全部发言人（外放时） | 优先用**官方云录制-转写** | 会议自带录制/转写且能区分参会人，效果更好；本 App 适用于无录制权限时的本地旁路记录。 |
| 面对面 | 现场所有人 | 无 | 3~5 米内拾音良好，但所有人在同一音轨，说话人靠手动切换。 |

**通用硬限制（无法绕过）：**
1. **音频流拦截**：苹果不提供任何公开 API 读取通话或其他 App 的内部音频，"外放+麦克风"是全部方案的基石。
2. **说话人分离**：Speech 框架无 diarization 能力。App 采用"音量骤降+停顿"启发式 + 转写中手动切换 + 事后逐条校正。
3. **识别精度**：扬声器外放后二次拾音会损失音质（回声、混响），准确率低于直接输入；官方录制/原声场景更高。
4. **识别任务时长**：苹果对单次识别任务有限制（约 1~2 分钟被终止），本 App 已实现"话语级分段自动重启"以支持长会话。
5. **耳机模式**：任何场景下戴耳机，对方声音都不会进麦克风（只能转写你自己说的）。

## 三、架构

```
Listen2Word/
├── Listen2WordApp.swift            入口
├── Models/TranscriptModels.swift   会话/片段/说话人数据模型
├── Services/
│   ├── PermissionManager.swift     麦克风+语音识别权限（含拒绝后引导设置）
│   ├── AudioCaptureService.swift   AVAudioEngine 采集（playAndRecord+外放、RMS 电平、WAV 落盘）
│   ├── TranscriptionService.swift  SFSpeechRecognizer 缓冲流识别 + 分段重启
│   ├── SessionRecorder.swift       总控：时间戳、说话人启发式、保存
│   └── ExportManager.swift         TXT/Markdown/CSV 导出 + 分享面板
├── Storage/SessionStore.swift      本机 Documents JSON 存储、全局搜索
└── Views/
    ├── HomeView.swift              权限引导、场景选择、历史入口
    ├── LiveSessionView.swift       实时转写页（流式滚动、说话人切换、场景提示）
    ├── SessionViews.swift          历史列表（全局搜索）、详情（编辑/校正/导出）
    └── ScenarioGuideView.swift     App 内场景说明页
```

**数据流**：`AVAudioEngine inputTap → SFSpeechAudioBufferRecognitionRequest → (partial) 实时上屏 / (final) 生成带时间戳片段 → 说话人判定 → JSON+WAV 落盘 → 编辑/搜索/导出`。

## 四、权限与隐私

- `NSMicrophoneUsageDescription` / `NSSpeechRecognitionUsageDescription` 已写入 `project.yml`，首次启动用会出现明确授权弹窗；被拒绝后首页提供"去系统设置"入口。
- 音频与转写结果**只存在本机** Documents 目录，无云端上传；设备支持端上识别时优先离线识别。
- 隐私合规提醒：录制/转写他人对话前应取得对方同意；未经同意偷录可能违反法律与微信/会议平台用户协议。

## 五、后续可演进方向

- WhisperKit（端上 Whisper 模型）替代 Speech 框架，提升噪声鲁棒性，探索真正的本地 diarization；
- 蓝牙双通道实验（部分蓝牙耳机可分离麦克风/听筒路径，效果不稳定，未纳入首版）；
- 会话标记/摘要生成（接入端上 LLM）。
