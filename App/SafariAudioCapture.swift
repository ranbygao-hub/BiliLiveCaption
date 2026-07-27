import AVFoundation
import CoreMedia
import Foundation
import ScreenCaptureKit

enum SafariAudioCaptureError: LocalizedError {
    case safariNotRunning
    case displayUnavailable

    var errorDescription: String? {
        switch self {
        case .safariNotRunning:
            return "没有找到正在运行的 Safari。请先打开 Safari 和 Bilibili 视频。"
        case .displayUnavailable:
            return "没有找到可捕获的显示器。"
        }
    }
}

final class SafariAudioCapture: NSObject, SCStreamOutput, SCStreamDelegate {
    var onAudioBuffer: ((AVAudioPCMBuffer) -> Void)?
    var onStoppedWithError: ((Error) -> Void)?

    private let audioQueue = DispatchQueue(label: "BiliLiveCaption.capture.audio", qos: .userInitiated)
    private var stream: SCStream?

    func start() async throws {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        let safariBundleIdentifiers: Set<String> = [
            "com.apple.Safari",
            "com.apple.SafariTechnologyPreview"
        ]
        let safariApps = content.applications.filter {
            guard let bundleIdentifier = $0.bundleIdentifier as String? else { return false }
            return safariBundleIdentifiers.contains(bundleIdentifier)
        }
        guard !safariApps.isEmpty else {
            throw SafariAudioCaptureError.safariNotRunning
        }

        guard let display = bestDisplay(in: content, for: safariBundleIdentifiers) else {
            throw SafariAudioCaptureError.displayUnavailable
        }

        let filter = SCContentFilter(display: display, including: safariApps, exceptingWindows: [])
        let configuration = SCStreamConfiguration()
        configuration.capturesAudio = true
        configuration.excludesCurrentProcessAudio = true
        configuration.sampleRate = 48_000
        configuration.channelCount = 1
        configuration.width = 2
        configuration.height = 2
        configuration.minimumFrameInterval = CMTime(value: 1, timescale: 1)
        configuration.queueDepth = 3

        let stream = SCStream(filter: filter, configuration: configuration, delegate: self)
        try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: audioQueue)
        self.stream = stream
        try await stream.startCapture()
    }

    func stop() async {
        guard let stream else { return }
        try? await stream.stopCapture()
        try? stream.removeStreamOutput(self, type: .audio)
        self.stream = nil
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of outputType: SCStreamOutputType) {
        guard outputType == .audio, sampleBuffer.isValid else { return }

        try? sampleBuffer.withAudioBufferList { audioBufferList, _ in
            guard let description = sampleBuffer.formatDescription?.audioStreamBasicDescription,
                  let format = AVAudioFormat(
                    standardFormatWithSampleRate: description.mSampleRate,
                    channels: description.mChannelsPerFrame
                  ),
                  let pcmBuffer = AVAudioPCMBuffer(
                    pcmFormat: format,
                    bufferListNoCopy: audioBufferList.unsafePointer
                  ) else {
                return
            }
            onAudioBuffer?(pcmBuffer)
        }
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        onStoppedWithError?(error)
    }

    private func bestDisplay(in content: SCShareableContent, for safariBundleIdentifiers: Set<String>) -> SCDisplay? {
        let safariWindows = content.windows.filter { window in
            guard window.isOnScreen,
                  let bundleIdentifier = window.owningApplication?.bundleIdentifier else {
                return false
            }
            return safariBundleIdentifiers.contains(bundleIdentifier)
        }

        return content.displays.max { lhs, rhs in
            overlapArea(of: safariWindows, with: lhs.frame) < overlapArea(of: safariWindows, with: rhs.frame)
        } ?? content.displays.first
    }

    private func overlapArea(of windows: [SCWindow], with displayFrame: CGRect) -> CGFloat {
        windows.reduce(0) { area, window in
            let intersection = window.frame.intersection(displayFrame)
            guard !intersection.isNull else { return area }
            return area + intersection.width * intersection.height
        }
    }
}
