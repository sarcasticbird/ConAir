#!/usr/bin/swift

import Foundation

class ConAirDaemon {
    private let logPath: String
    private let maxLogSize: UInt64 = 1_048_576 // 1MB

    init() {
        let daemonDir = "\(FileManager.default.homeDirectoryForCurrentUser.path)/.conair_daemon"
        logPath = "\(daemonDir)/conair_daemon.log"
        log("Initializing ConAir Daemon...")
    }

    func start() {
        log("Starting ConAir Daemon...")

        let process = Process()
        let pipe = Pipe()

        process.executableURL = URL(fileURLWithPath: "/usr/bin/log")
        process.arguments = ["stream", "--predicate", "eventMessage contains \"input mute candidate\""]
        process.standardOutput = pipe
        process.terminationHandler = { [weak self] _ in
            self?.log("Process terminated, restarting...")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self?.start()
            }
        }

        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty,
                  let logMessage = String(data: data, encoding: .utf8) else { return }

            if logMessage.contains("input mute candidate") &&
               logMessage.contains("com.apple.coreaudio") {
                self?.postNotification()
            }
        }

        do {
            try process.run()
        } catch {
            log("Failed to start log stream: \(error)")
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
                self?.start()
            }
        }
    }

    private func postNotification() {
        log("Sending ConAirButtonPressed Darwin notification...")

        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/notifyutil")
        task.arguments = ["-p", "ConAirButtonPressed"]
        do {
            try task.run()
        } catch {
            log("Failed to post notification: \(error)")
        }
    }

    private func log(_ message: String) {
        let logMessage = "[\(Date())] \(message)\n"
        let url = URL(fileURLWithPath: logPath)

        guard let data = logMessage.data(using: .utf8) else { return }

        if FileManager.default.fileExists(atPath: logPath) {
            rotateIfNeeded()
            if let handle = try? FileHandle(forWritingTo: url) {
                handle.seekToEndOfFile()
                handle.write(data)
                handle.closeFile()
            }
        } else {
            try? data.write(to: url)
        }
    }

    private func rotateIfNeeded() {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: logPath),
              let size = attrs[.size] as? UInt64,
              size > maxLogSize else { return }

        let url = URL(fileURLWithPath: logPath)
        guard let content = try? String(contentsOf: url, encoding: .utf8) else { return }

        let lines = content.components(separatedBy: "\n")
        let tail = lines.suffix(200).joined(separator: "\n")
        try? tail.write(to: url, atomically: true, encoding: .utf8)
    }
}

let daemon = ConAirDaemon()
daemon.start()

RunLoop.main.run()
