import Foundation

/// Starts the app at login through a LaunchAgent file in the user's Library.
/// The `--background` flag lets the app start without opening a calendar window.
enum LoginItem {
    static let label = "io.github.bubblegoreproductions.dockdate"

    static var file: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }

    static var isEnabled: Bool { FileManager.default.fileExists(atPath: file.path) }

    /// macOS runs a freshly downloaded app from a temporary path until it is moved.
    static var isRunningFromTemporaryPath: Bool {
        Bundle.main.bundlePath.contains("/AppTranslocation/")
    }

    static func enable() throws {
        guard let executable = Bundle.main.executablePath else {
            throw CocoaError(.fileNoSuchFile)
        }
        let job: [String: Any] = [
            "Label": label,
            "ProgramArguments": [executable, "--background"],
            "RunAtLoad": true,
            "LimitLoadToSessionType": "Aqua",
            "ProcessType": "Interactive",
            "AssociatedBundleIdentifiers": [label],
        ]
        let data = try PropertyListSerialization.data(
            fromPropertyList: job, format: .xml, options: 0)
        if let current = try? Data(contentsOf: file), current == data { return }
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: file, options: .atomic)
    }

    static func disable() throws {
        if isEnabled { try FileManager.default.removeItem(at: file) }
    }
}
