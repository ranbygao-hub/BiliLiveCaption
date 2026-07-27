import Foundation

final class CaptionStore {
    private let defaults: UserDefaults?
    private var sequence = 0

    init() {
        defaults = UserDefaults(suiteName: SharedConfig.appGroupIdentifier)
    }

    func reset(language: String) {
        sequence += 1
        defaults?.set("", forKey: SharedConfig.Key.text)
        defaults?.set(false, forKey: SharedConfig.Key.isFinal)
        defaults?.set(sequence, forKey: SharedConfig.Key.sequence)
        defaults?.set(nowMilliseconds, forKey: SharedConfig.Key.updatedAt)
        defaults?.set(language, forKey: SharedConfig.Key.language)
        defaults?.set("", forKey: SharedConfig.Key.error)
        defaults?.synchronize()
    }

    func publish(text: String, isFinal: Bool, language: String) {
        sequence += 1
        defaults?.set(text, forKey: SharedConfig.Key.text)
        defaults?.set(isFinal, forKey: SharedConfig.Key.isFinal)
        defaults?.set(sequence, forKey: SharedConfig.Key.sequence)
        defaults?.set(nowMilliseconds, forKey: SharedConfig.Key.updatedAt)
        defaults?.set(language, forKey: SharedConfig.Key.language)
        defaults?.synchronize()
    }

    func setStatus(_ status: EngineStatus, error: String? = nil) {
        defaults?.set(status.rawValue, forKey: SharedConfig.Key.status)
        defaults?.set(error ?? "", forKey: SharedConfig.Key.error)
        defaults?.set(nowMilliseconds, forKey: SharedConfig.Key.updatedAt)
        defaults?.synchronize()
    }

    private var nowMilliseconds: Double {
        Date().timeIntervalSince1970 * 1_000
    }
}

