import Cocoa
import SwiftUI

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {
    var micStatus = MicStatusManager.shared

    func applicationDidBecomeActive(_ notification: Notification) {
        micStatus.refreshMicState()
    }
}

@MainActor
class MicStatusManager: ObservableObject {
    static let shared = MicStatusManager()
    @Published var isMuted: Bool = false
    private var lastToggleTime: Date = Date.distantPast

    private init() {
        refreshMicState() // Get correct mic state at launch
        listenForConAirDaemon()
    }
    
    func toggleMic() {
        let now = Date()
        if now.timeIntervalSince(lastToggleTime) > 0.3 {
            isMuted = CoreAudioManager.shared.toggleMute()
            lastToggleTime = now
        }
    }

    func refreshMicState() {
        isMuted = CoreAudioManager.shared.isMuted()
    }
    
    private nonisolated func listenForConAirDaemon() {
        let callback: CFNotificationCallback = { _, observer, _, _, _ in
            let manager = Unmanaged<MicStatusManager>.fromOpaque(observer!).takeUnretainedValue()
            Task { @MainActor in
                manager.toggleMic()
            }
        }

        let observer = UnsafeRawPointer(Unmanaged.passUnretained(self).toOpaque())
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            observer,
            callback,
            "ConAirButtonPressed" as CFString,
            nil,
            .deliverImmediately
        )
    }
    
}
