import AppKit
import SwiftUI

@main
struct BiliLiveCaptionApp: App {
    @StateObject private var coordinator = CaptionCoordinator()

    var body: some Scene {
        WindowGroup {
            ContentView(coordinator: coordinator)
                .frame(minWidth: 520, minHeight: 460)
                .onOpenURL { _ in
                    NSApplication.shared.activate(ignoringOtherApps: true)
                }
        }
        .windowResizability(.contentMinSize)
    }
}
