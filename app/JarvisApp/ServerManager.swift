import Foundation

/// Pilnuje że Python backend (jarvis_server.py) działa.
/// Korzysta z launchd LaunchAgent zainstalowanego przez install_service.sh.
final class ServerManager {
    static let shared = ServerManager()
    private let plistPath = NSHomeDirectory() + "/Library/LaunchAgents/com.jarvis.server.plist"

    func ensureRunning() {
        Task.detached {
            if await JarvisAPI.shared.health() == nil {
                self.loadLaunchAgent()
            }
        }
    }

    func restart() {
        Task.detached {
            self.runLaunchctl(["unload", self.plistPath])
            try? await Task.sleep(nanoseconds: 500_000_000)
            self.runLaunchctl(["load", "-w", self.plistPath])
        }
    }

    private func loadLaunchAgent() {
        guard FileManager.default.fileExists(atPath: plistPath) else {
            NSLog("Brak \(plistPath) — uruchom install_service.sh w Desktop/jarvis/")
            return
        }
        runLaunchctl(["load", "-w", plistPath])
    }

    @discardableResult
    private func runLaunchctl(_ args: [String]) -> Int32 {
        let task = Process()
        task.launchPath = "/bin/launchctl"
        task.arguments = args
        do {
            try task.run()
            task.waitUntilExit()
            return task.terminationStatus
        } catch {
            NSLog("launchctl failed: \(error)")
            return -1
        }
    }
}
