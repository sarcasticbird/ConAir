import Foundation
import CoreAudio

final class CoreAudioManager: @unchecked Sendable {
    static let shared = CoreAudioManager()

    private init() {}

    private func defaultInputDevice() -> AudioDeviceID {
        var deviceID: AudioDeviceID = 0
        var propertySize = UInt32(MemoryLayout<AudioDeviceID>.size)
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            0,
            nil,
            &propertySize,
            &deviceID
        )

        return deviceID
    }

    private func mutePropertyAddress() -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
    }

    func toggleMute() -> Bool {
        let device = defaultInputDevice()
        var muted: UInt32 = 0
        var propertySize = UInt32(MemoryLayout<UInt32>.size)
        var address = mutePropertyAddress()

        let getStatus = AudioObjectGetPropertyData(device, &address, 0, nil, &propertySize, &muted)
        if getStatus != noErr { return isMuted() }

        muted = muted == 0 ? 1 : 0

        let setStatus = AudioObjectSetPropertyData(device, &address, 0, nil, propertySize, &muted)
        if setStatus != noErr { return isMuted() }

        return muted != 0
    }

    func isMuted() -> Bool {
        let device = defaultInputDevice()
        var muted: UInt32 = 0
        var propertySize = UInt32(MemoryLayout<UInt32>.size)
        var address = mutePropertyAddress()

        let status = AudioObjectGetPropertyData(device, &address, 0, nil, &propertySize, &muted)
        if status != noErr { return false }

        return muted != 0
    }
}
