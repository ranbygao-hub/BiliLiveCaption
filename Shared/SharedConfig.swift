import Foundation

enum SharedConfig {
    static let localCaptionPort: UInt16 = 47831

    static var appGroupIdentifier: String {
        Bundle.main.object(forInfoDictionaryKey: "BLCAppGroupIdentifier") as? String
            ?? "group.io.github.ranbygao-hub.BiliLiveCaption"
    }

    static var extensionBundleIdentifier: String {
        Bundle.main.object(forInfoDictionaryKey: "BLCExtensionBundleIdentifier") as? String
            ?? "io.github.ranbygao-hub.BiliLiveCaption.Extension"
    }

    enum Key {
        static let text = "caption.text"
        static let isFinal = "caption.isFinal"
        static let sequence = "caption.sequence"
        static let updatedAt = "caption.updatedAt"
        static let status = "engine.status"
        static let language = "engine.language"
        static let error = "engine.error"
    }
}

enum EngineStatus: String {
    case idle
    case requestingPermission
    case starting
    case running
    case error
}
