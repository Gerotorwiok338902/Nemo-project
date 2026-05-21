import SwiftUI
import AppKit

@main
struct JarvisApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let floatingPanel = FloatingChatPanel()
    private let chatSize = NSSize(width: 480, height: 720)
    private let setupWindow = SetupWindowController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(
                systemSymbolName: "brain.filled.head.profile",
                accessibilityDescription: "Nemo"
            ) ?? NSImage(systemSymbolName: "brain", accessibilityDescription: "Nemo")
            button.image?.isTemplate = true
            button.action = #selector(togglePopover(_:))
            button.target = self
        }

        statusItem.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])

        if NemoConfigStore.shared.isConfigured {
            ServerManager.shared.ensureRunning()
        } else {
            setupWindow.onFinished = { [weak self] in
                ServerManager.shared.restart()
                self?.bouncePopoverHint()
            }
            setupWindow.show()
        }
    }

    private func bouncePopoverHint() {
        guard let button = statusItem.button else { return }
        floatingPanel.show(relativeTo: button, contentSize: chatSize)
    }

    @objc func togglePopover(_ sender: AnyObject?) {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp {
            showMenu()
            return
        }
        guard let button = statusItem.button else { return }
        if !NemoConfigStore.shared.isConfigured {
            setupWindow.onFinished = { [weak self] in
                ServerManager.shared.restart()
                self?.bouncePopoverHint()
            }
            setupWindow.show()
            return
        }
        floatingPanel.toggle(relativeTo: button, contentSize: chatSize)
    }

    private func showMenu() {
        let menu = NSMenu()

        menu.addItem(NSMenuItem(
            title: Localizer.shared.tr("menu.settings"),
            action: #selector(openSettings),
            keyEquivalent: ","
        ))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(
            title: Localizer.shared.tr("menu.restart"),
            action: #selector(restartBackend),
            keyEquivalent: "r"
        ))
        menu.addItem(NSMenuItem(
            title: Localizer.shared.tr("menu.logs"),
            action: #selector(showLogs),
            keyEquivalent: "l"
        ))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(
            title: Localizer.shared.tr("menu.quit"),
            action: #selector(quit),
            keyEquivalent: "q"
        ))
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc func openSettings() {
        setupWindow.onFinished = { ServerManager.shared.restart() }
        setupWindow.show()
    }

    @objc func restartBackend() {
        ServerManager.shared.restart()
    }

    @objc func showLogs() {
        NSWorkspace.shared.open(URL(fileURLWithPath: NSHomeDirectory() + "/.jarvis/server.log"))
    }

    @objc func quit() {
        NSApp.terminate(nil)
    }
}
