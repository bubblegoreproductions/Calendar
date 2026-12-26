import AppKit

/// Finds and opens Google Calendar.
enum CalendarOpener {
    static let url = URL(string: "https://calendar.google.com/")!

    /// Google Calendar installed as an app from Chrome, Edge, Brave or similar.
    static func installedApp() -> URL? {
        let files = FileManager.default
        let roots = [files.homeDirectoryForCurrentUser.appendingPathComponent("Applications"),
                     URL(fileURLWithPath: "/Applications")]
        for root in roots {
            // Browsers keep these in folders such as "Chrome Apps.localized".
            let folders = [root] + contents(of: root).filter {
                $0.lastPathComponent.contains(" Apps")
            }
            for app in folders.flatMap(contents) where app.pathExtension == "app" {
                let info = NSDictionary(
                    contentsOf: app.appendingPathComponent("Contents/Info.plist"))
                if let address = info?["CrAppModeShortcutURL"] as? String,
                   URL(string: address)?.host == url.host {
                    return app
                }
            }
        }
        return nil
    }

    static func open(preferInstalledApp: Bool, completion: @escaping (String, Error?) -> Void) {
        let configuration = NSWorkspace.OpenConfiguration()
        if preferInstalledApp, let app = installedApp() {
            NSWorkspace.shared.openApplication(at: app, configuration: configuration) { _, error in
                DispatchQueue.main.async { completion("installed app", error) }
            }
        } else {
            NSWorkspace.shared.open(url, configuration: configuration) { _, error in
                DispatchQueue.main.async { completion("browser", error) }
            }
        }
    }

    private static func contents(of folder: URL) -> [URL] {
        (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: nil)) ?? []
    }
}
