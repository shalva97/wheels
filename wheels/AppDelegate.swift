import AppKit
import ApplicationServices
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let launchAtLoginKey = "launchAtLogin"
    private let accessibilitySettingsURL =
        URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!

    private var statusItem: NSStatusItem!
    private var retryTimer: Timer?
    private var isAccessibilityEnabled = false
    private var lastError: String?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        // Bold "W" as plain text, so no image asset is needed. The default menu-bar
        // font size keeps it aligned with other items; labelColor adapts to light/dark.
        statusItem.button?.attributedTitle = NSAttributedString(
            string: "W",
            attributes: [
                .font: NSFont.systemFont(ofSize: NSFont.systemFontSize(for: .regular), weight: .heavy),
                .foregroundColor: NSColor.labelColor,
            ]
        )
        statusItem.button?.toolTip = "Wheels"

        isAccessibilityEnabled = setupEventTap()
        if !isAccessibilityEnabled {
            // Show the system "grant Accessibility" prompt once.
            let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(options)
            startRetryTimer()
        }
        updateMenu()
    }

    // MARK: - Menu

    private func updateMenu() {
        let loginEnabled = SMAppService.mainApp.status == .enabled
        UserDefaults.standard.set(loginEnabled, forKey: launchAtLoginKey)

        let menu = NSMenu()

        if !isAccessibilityEnabled {
            menu.addItem(item("⚠️ Permission Denied", action: #selector(openAccessibilitySettings)))
            let hint = NSMenuItem(title: "Grant Accessibility permission", action: nil, keyEquivalent: "")
            hint.isEnabled = false
            menu.addItem(hint)
            menu.addItem(item("Retry Now", action: #selector(retryNow)))
            menu.addItem(.separator())
        }

        if let lastError {
            let errorItem = NSMenuItem(title: "❌ \(lastError)", action: nil, keyEquivalent: "")
            errorItem.isEnabled = false
            menu.addItem(errorItem)
            menu.addItem(.separator())
        }

        let login = item("Start at Login", action: #selector(toggleLaunchAtLogin))
        login.state = loginEnabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())

        let quit = NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)

        statusItem.menu = menu
    }

    private func item(_ title: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    // MARK: - Accessibility permission

    @objc private func openAccessibilitySettings() {
        NSWorkspace.shared.open(accessibilitySettingsURL)
    }

    @objc private func retryNow() {
        if setupEventTap() {
            isAccessibilityEnabled = true
            stopRetryTimer()
        } else {
            startRetryTimer()
        }
        updateMenu()
    }

    private func startRetryTimer() {
        stopRetryTimer()
        retryTimer = Timer.scheduledTimer(
            timeInterval: 2.0,
            target: self,
            selector: #selector(retryTimerFired),
            userInfo: nil,
            repeats: true
        )
    }

    private func stopRetryTimer() {
        retryTimer?.invalidate()
        retryTimer = nil
    }

    @objc private func retryTimerFired() {
        guard setupEventTap() else { return }
        isAccessibilityEnabled = true
        stopRetryTimer()
        updateMenu()
    }

    // MARK: - Start at Login

    @objc private func toggleLaunchAtLogin() {
        lastError = nil
        let enable = SMAppService.mainApp.status != .enabled
        UserDefaults.standard.set(enable, forKey: launchAtLoginKey)

        do {
            if enable {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            updateMenu()
        } catch {
            lastError = enable ? "Login Item registration failed" : "Login Item removal failed"
            print("\(lastError!): \(error)")
            updateMenu()

            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "Failed to update Login Items"
            alert.informativeText =
                "Wheels could not \(enable ? "enable" : "disable") 'Start at Login'. \(error.localizedDescription)"
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
    }
}
