import AppKit
import os

let log = Logger(subsystem: LoginItem.label, category: "app")

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let useInstalledAppKey = "useInstalledApp"
    private let hasLaunchedKey = "hasLaunched"
    private var shownDay: Int?
    private var lastOpenUptime = -Double.infinity
    private var timer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let inBackground = CommandLine.arguments.contains("--background")

        let others = NSRunningApplication.runningApplications(withBundleIdentifier: LoginItem.label)
            .filter { $0 != NSRunningApplication.current }
        if !others.isEmpty {
            log.notice("Already running; this copy is quitting")
            NSApp.terminate(nil)
            return
        }

        // Login is handled by LoginItem. Without this, macOS could also reopen
        // the app itself, which would open a calendar window at every login.
        NSApp.disableRelaunchOnLogin()

        watchForDateChanges()
        refresh()
        setUpLoginItem()
        if !inBackground { openCalendar() }
    }

    /// Runs each time the Dock icon is clicked while the app is running.
    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool {
        openCalendar()
        return false
    }

    // MARK: Date

    private func watchForDateChanges() {
        let names: [Notification.Name] = [
            .NSCalendarDayChanged, .NSSystemClockDidChange, .NSSystemTimeZoneDidChange,
        ]
        for name in names {
            NotificationCenter.default.addObserver(
                forName: name, object: nil, queue: .main) { [weak self] _ in self?.refresh() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) {
            [weak self] _ in self?.refresh()
        }
        // Safety net in case a notification is missed.
        let timer = Timer(timeInterval: 60, repeats: true) { [weak self] _ in self?.refresh() }
        timer.tolerance = 10
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func refresh() {
        NSTimeZone.resetSystemTimeZone()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = NSTimeZone.system
        let day = calendar.component(.day, from: Date())
        guard day != shownDay else { return }
        shownDay = day
        NSApp.applicationIconImage = IconRenderer.image(day: day)
        log.notice("Icon now shows \(day, privacy: .public)")
    }

    // MARK: Opening the calendar

    @objc private func openCalendar() {
        // A double-click counts as one request.
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastOpenUptime > 1 else { return }
        lastOpenUptime = now

        let preferApp = UserDefaults.standard.bool(forKey: useInstalledAppKey)
        CalendarOpener.open(preferInstalledApp: preferApp) { [weak self] place, error in
            if let error = error {
                log.error("Could not open calendar: \(error.localizedDescription, privacy: .public)")
                self?.lastOpenUptime = -.infinity
                self?.showAlert("Google Calendar could not be opened",
                                "\(error.localizedDescription)\n\nClick the Dock icon to try again.")
            } else {
                log.notice("Opened calendar in \(place, privacy: .public)")
            }
        }
    }

    // MARK: Dock menu

    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let menu = NSMenu()
        menu.autoenablesItems = false

        let title = DateFormatter.localizedString(from: Date(), dateStyle: .full, timeStyle: .none)
        menu.addItem(withTitle: title, action: nil, keyEquivalent: "").isEnabled = false
        menu.addItem(.separator())

        let useApp = UserDefaults.standard.bool(forKey: useInstalledAppKey)
        add("Open in Browser", #selector(chooseBrowser), checked: !useApp, to: menu)
        if CalendarOpener.installedApp() != nil {
            add("Open in Installed Google Calendar App", #selector(chooseInstalledApp),
                checked: useApp, to: menu)
        }
        menu.addItem(.separator())
        add("Start at Login", #selector(toggleLogin), checked: LoginItem.isEnabled, to: menu)
        return menu
    }

    private func add(_ title: String, _ action: Selector, checked: Bool, to menu: NSMenu) {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        item.target = self
        item.state = checked ? .on : .off
    }

    @objc private func chooseBrowser() {
        UserDefaults.standard.set(false, forKey: useInstalledAppKey)
    }

    @objc private func chooseInstalledApp() {
        UserDefaults.standard.set(true, forKey: useInstalledAppKey)
    }

    // MARK: Login

    private func setUpLoginItem() {
        if LoginItem.isRunningFromTemporaryPath {
            showAlert("Move Dock Date to your Applications folder",
                      "Quit Dock Date, drag it into Applications, then open it again. "
                      + "It can start at login once it is there.")
            return
        }
        // On for a first launch. Afterwards, keep the user's choice and only
        // update the saved path in case the app has moved.
        let firstLaunch = !UserDefaults.standard.bool(forKey: hasLaunchedKey)
        guard firstLaunch || LoginItem.isEnabled else { return }
        do {
            try LoginItem.enable()
            UserDefaults.standard.set(true, forKey: hasLaunchedKey)
        } catch {
            log.error("Could not set start at login: \(error.localizedDescription, privacy: .public)")
        }
    }

    @objc private func toggleLogin() {
        do {
            if LoginItem.isEnabled { try LoginItem.disable() } else { try LoginItem.enable() }
        } catch {
            showAlert("Start at Login could not be changed", error.localizedDescription)
        }
    }

    private func showAlert(_ message: String, _ detail: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = detail
        alert.runModal()
    }
}

// `DockDate --render <day|blank> <pixels> <file.png>` writes an icon and exits.
// The build uses it to make the app's own icon.
if CommandLine.arguments.dropFirst().first == "--render" {
    let args = CommandLine.arguments
    guard args.count == 5, let pixels = Int(args[3]), (16...2048).contains(pixels),
          args[2] == "blank" || (1...31).contains(Int(args[2]) ?? 0) else {
        FileHandle.standardError.write(
            Data("usage: DockDate --render <1-31|blank> <16-2048> <file.png>\n".utf8))
        exit(64)
    }
    let png = IconRenderer.bitmap(day: Int(args[2]), pixels: pixels)
        .representation(using: .png, properties: [:])!
    do { try png.write(to: URL(fileURLWithPath: args[4])) } catch {
        FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
        exit(1)
    }
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)

let menuBar = NSMenu()
let appItem = menuBar.addItem(withTitle: "", action: nil, keyEquivalent: "")
let appMenu = NSMenu()
appMenu.addItem(withTitle: "About Dock Date",
                action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
appMenu.addItem(.separator())
appMenu.addItem(withTitle: "Quit Dock Date",
                action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
appItem.submenu = appMenu
app.mainMenu = menuBar

app.run()
