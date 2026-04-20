import Cocoa
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    var micStatus = MicStatusManager.shared

    func applicationDidBecomeActive(_ notification: Notification) {
        micStatus.refreshMicState()
    }
}

class MicStatusManager: ObservableObject {
    static let shared = MicStatusManager()
    @Published var isMuted: Bool = false
    private var lastToggleTime: Date = Date.distantPast
    
    init() {
        refreshMicState() // Get correct mic state at launch
        listenForConAirDaemon()
    }
    
    func toggleMic() {
        let now = Date()
        if now.timeIntervalSince(lastToggleTime) > 0.3 {
            let newMuteState = CoreAudioManager.shared.toggleMute()
            DispatchQueue.main.async {
                self.isMuted = newMuteState
                self.objectWillChange.send()
            }
            lastToggleTime = now
        }
    }

    func refreshMicState() {
        let muted = CoreAudioManager.shared.isMuted()
        DispatchQueue.main.async {
            self.isMuted = muted
            self.objectWillChange.send()
        }
    }
    
    private func listenForConAirDaemon() {
        let callback: CFNotificationCallback = { _, observer, _, _, _ in
            let manager = Unmanaged<MicStatusManager>.fromOpaque(observer!).takeUnretainedValue()
            DispatchQueue.main.async {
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
