import AppKit
import Foundation
import SafariServices
import Speech

@MainActor
final class CaptionCoordinator: ObservableObject {
    struct LanguageChoice {
        let name: String
        let identifier: String
    }

    static let supportedLanguageChoices = [
        LanguageChoice(name: "普通话（简体）", identifier: "zh-CN"),
        LanguageChoice(name: "粤语", identifier: "yue-CN"),
        LanguageChoice(name: "英语（美国）", identifier: "en-US"),
        LanguageChoice(name: "日语", identifier: "ja-JP")
    ]

    @Published var transcript = ""
    @Published var statusText = "未运行"
    @Published var errorMessage: String?
    @Published var isRunning = false
    @Published var isBusy = false
    @Published var languageIdentifier = "zh-CN"

    private let captionServer = LocalCaptionServer()
    private let speechService = SpeechRecognitionService()
    private let audioCapture = SafariAudioCapture()

    init() {
        do {
            try captionServer.start()
            captionServer.setStatus(.idle)
        } catch {
            errorMessage = "无法启动本机字幕接口：\(error.localizedDescription)"
        }

        audioCapture.onAudioBuffer = { [weak self] buffer in
            self?.speechService.append(buffer)
        }
        audioCapture.onStoppedWithError = { [weak self] error in
            Task { @MainActor in
                guard let self else { return }
                await self.audioCapture.stop()
                self.speechService.stop()
                self.fail(with: error.localizedDescription)
            }
        }
    }

    func toggle() {
        if isRunning {
            Task { await stop() }
        } else {
            Task { await start() }
        }
    }

    func start() async {
        guard !isBusy, !isRunning else { return }
        isBusy = true
        errorMessage = nil
        statusText = "请求权限…"
        captionServer.reset(language: languageIdentifier)
        captionServer.setStatus(.requestingPermission, language: languageIdentifier)

        let authorization = await SpeechRecognitionService.requestAuthorization()
        guard authorization == .authorized else {
            fail(with: speechAuthorizationMessage(for: authorization))
            return
        }

        do {
            statusText = "启动识别器…"
            captionServer.setStatus(.starting, language: languageIdentifier)
            try speechService.start(languageIdentifier: languageIdentifier) { [weak self] transcription, isFinal in
                guard let self else { return }
                let text = CaptionFormatter.liveText(from: transcription)
                Task { @MainActor in
                    self.transcript = text
                    self.captionServer.publish(
                        text: text,
                        isFinal: isFinal,
                        language: self.languageIdentifier
                    )
                }
            }

            statusText = "捕获 Safari 音频…"
            try await audioCapture.start()
            isRunning = true
            isBusy = false
            statusText = "识别中"
            captionServer.setStatus(.running, language: languageIdentifier)
        } catch {
            await audioCapture.stop()
            speechService.stop()
            fail(with: permissionAwareMessage(for: error))
        }
    }

    func stop() async {
        guard isRunning || isBusy else { return }
        isBusy = true
        await audioCapture.stop()
        speechService.stop()
        isRunning = false
        isBusy = false
        statusText = "已停止"
        captionServer.setStatus(.idle, language: languageIdentifier)
    }

    func openSafariExtensionPreferences() {
        SFSafariApplication.showPreferencesForExtension(
            withIdentifier: SharedConfig.extensionBundleIdentifier
        ) { [weak self] error in
            guard let error else { return }
            Task { @MainActor in
                self?.errorMessage = "无法打开 Safari 扩展设置：\(error.localizedDescription)"
            }
        }
    }

    private func fail(with message: String) {
        isRunning = false
        isBusy = false
        statusText = "需要处理"
        errorMessage = message
        captionServer.setStatus(.error, language: languageIdentifier, error: message)
    }

    private func speechAuthorizationMessage(for status: SFSpeechRecognizerAuthorizationStatus) -> String {
        switch status {
        case .denied:
            return "语音识别权限已拒绝。请到“系统设置 → 隐私与安全性 → 语音识别”中允许本应用。"
        case .restricted:
            return "这台 Mac 限制了语音识别功能。"
        case .notDetermined:
            return "尚未获得语音识别权限，请重试。"
        case .authorized:
            return ""
        @unknown default:
            return "无法确认语音识别权限。"
        }
    }

    private func permissionAwareMessage(for error: Error) -> String {
        let description = error.localizedDescription
        if description.localizedCaseInsensitiveContains("permission") ||
            description.localizedCaseInsensitiveContains("denied") {
            return "无法捕获 Safari 音频。请到“系统设置 → 隐私与安全性 → 屏幕与系统音频录制”中允许本应用，然后重新启动应用。"
        }
        return description
    }
}
