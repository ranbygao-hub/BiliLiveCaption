import AVFoundation
import Foundation
import Speech

enum SpeechRecognitionError: LocalizedError {
    case unavailable(String)

    var errorDescription: String? {
        switch self {
        case .unavailable(let language):
            return "当前系统没有可用的 \(language) 语音识别器。"
        }
    }
}

final class SpeechRecognitionService {
    typealias ResultHandler = (SFTranscription, Bool) -> Void

    private let queue = DispatchQueue(label: "BiliLiveCaption.speech")
    private var recognizer: SFSpeechRecognizer?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var generation = UUID()
    private var running = false
    private var resultHandler: ResultHandler?

    static func requestAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    func start(languageIdentifier: String, onResult: @escaping ResultHandler) throws {
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: languageIdentifier)),
              recognizer.isAvailable else {
            throw SpeechRecognitionError.unavailable(languageIdentifier)
        }

        stop()
        self.recognizer = recognizer
        self.resultHandler = onResult
        running = true
        beginRecognitionTask()
    }

    func append(_ buffer: AVAudioPCMBuffer) {
        // ScreenCaptureKit's no-copy PCM buffer is only valid while its sample-buffer
        // callback is executing. Append synchronously so Speech has consumed it before
        // that callback returns.
        queue.sync { [weak self] in
            guard let self, self.running else { return }
            self.request?.append(buffer)
        }
    }

    func stop() {
        queue.sync {
            running = false
            generation = UUID()
            request?.endAudio()
            task?.cancel()
            request = nil
            task = nil
            recognizer = nil
            resultHandler = nil
        }
    }

    private func beginRecognitionTask() {
        queue.async { [weak self] in
            guard let self, self.running, let recognizer = self.recognizer else { return }

            let token = UUID()
            self.generation = token
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            request.addsPunctuation = true
            if recognizer.supportsOnDeviceRecognition {
                request.requiresOnDeviceRecognition = true
            }
            self.request = request

            self.task = recognizer.recognitionTask(with: request) { [weak self] result, error in
                guard let self else { return }
                self.queue.async {
                    guard self.running, self.generation == token else { return }

                    if let result {
                        self.resultHandler?(result.bestTranscription, result.isFinal)
                    }

                    if result?.isFinal == true || error != nil {
                        self.request?.endAudio()
                        self.request = nil
                        self.task = nil
                        self.generation = UUID()
                        self.queue.asyncAfter(deadline: .now() + 0.25) { [weak self] in
                            self?.beginRecognitionTask()
                        }
                    }
                }
            }
        }
    }
}
