import SwiftUI

struct ContentView: View {
    @ObservedObject var coordinator: CaptionCoordinator

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(spacing: 12) {
                Image(systemName: "captions.bubble.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.pink)
                VStack(alignment: .leading, spacing: 3) {
                    Text("B站实时字幕")
                        .font(.title2.bold())
                    Text("Safari 音频 → macOS 语音识别 → Bilibili 字幕层")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                statusBadge
            }

            GroupBox("当前字幕") {
                ScrollView {
                    Text(coordinator.transcript.isEmpty ? "开始识别后，字幕会同时显示在这里和 Bilibili 播放器上。" : coordinator.transcript)
                        .foregroundStyle(coordinator.transcript.isEmpty ? .secondary : .primary)
                        .font(.system(size: 18, weight: .medium, design: .rounded))
                        .frame(maxWidth: .infinity, minHeight: 100, alignment: .topLeading)
                        .padding(10)
                        .textSelection(.enabled)
                }
            }

            HStack {
                Text("识别语言")
                Spacer()
                Picker("识别语言", selection: $coordinator.languageIdentifier) {
                    ForEach(CaptionCoordinator.supportedLanguageChoices, id: \.identifier) { choice in
                        Text(choice.name).tag(choice.identifier)
                    }
                }
                .labelsHidden()
                .frame(width: 180)
                .disabled(coordinator.isRunning)
            }

            if let errorMessage = coordinator.errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                    .font(.callout)
            }

            HStack(spacing: 12) {
                Button(coordinator.isRunning ? "停止识别" : "开始识别 Safari 音频") {
                    coordinator.toggle()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(coordinator.isRunning ? .red : .pink)
                .disabled(coordinator.isBusy)

                Button("打开 Safari 扩展设置") {
                    coordinator.openSafariExtensionPreferences()
                }
                .controlSize(.large)

                Spacer()
            }

            Text("首次启动会请求“屏幕与系统音频录制”和“语音识别”权限。画面不会保存或上传；ScreenCaptureKit 的屏幕权限是 macOS 捕获应用音频所必需的。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(24)
    }

    private var statusBadge: some View {
        Text(coordinator.statusText)
            .font(.caption.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(coordinator.isRunning ? Color.green : Color.secondary)
            .background(
                Capsule()
                    .fill((coordinator.isRunning ? Color.green : Color.secondary).opacity(0.12))
            )
    }
}

