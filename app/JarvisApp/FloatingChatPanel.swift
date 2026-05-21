import AppKit
import SwiftUI

/// NSPanel który może zostać key window — wymagane żeby TextField przyjmował klawiaturę
/// w trybie nonactivatingPanel (bo bez tego override TextField nie dostaje focusa).
final class KeyablePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

/// Floating panel z przezroczystym tłem — pozwala renderować dwa osobne wizualnie elementy
/// (główny kwadrat + pill pod nim) zamiast wszystko w jednym ramie NSPopover.
@MainActor
final class FloatingChatPanel {
    private var panel: NSPanel?
    private var outsideMonitor: Any?
    private var localMonitor: Any?
    private(set) var isShown = false

    func show(relativeTo button: NSStatusBarButton, contentSize: NSSize) {
        if panel == nil { buildPanel(contentSize: contentSize) }
        guard let panel = panel else { return }

        let buttonFrame = button.window?.convertToScreen(
            button.convert(button.bounds, to: nil)
        ) ?? .zero
        let x = buttonFrame.midX - contentSize.width / 2
        let y = buttonFrame.minY - contentSize.height - 8
        panel.setFrame(NSRect(x: x, y: y, width: contentSize.width, height: contentSize.height), display: false)

        panel.alphaValue = 0
        panel.orderFrontRegardless()
        panel.makeKey()
        NSApp.activate(ignoringOtherApps: true)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
        }

        isShown = true
        attachMonitors()
    }

    func hide() {
        guard let panel = panel, isShown else { return }
        detachMonitors()
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.15
            ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak panel] in
            panel?.orderOut(nil)
        })
        isShown = false
    }

    func toggle(relativeTo button: NSStatusBarButton, contentSize: NSSize) {
        if isShown { hide() } else { show(relativeTo: button, contentSize: contentSize) }
    }

    private func buildPanel(contentSize: NSSize) {
        let p = KeyablePanel(
            contentRect: NSRect(origin: .zero, size: contentSize),
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered, defer: false
        )
        p.isFloatingPanel = true
        p.level = .floating
        p.hasShadow = false
        p.backgroundColor = .clear
        p.isOpaque = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        p.hidesOnDeactivate = false

        let hosting = NSHostingController(rootView: ChatView())
        hosting.view.translatesAutoresizingMaskIntoConstraints = false
        let container = NSView(frame: NSRect(origin: .zero, size: contentSize))
        container.wantsLayer = true
        container.addSubview(hosting.view)
        NSLayoutConstraint.activate([
            hosting.view.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            hosting.view.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            hosting.view.topAnchor.constraint(equalTo: container.topAnchor),
            hosting.view.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
        p.contentView = container
        panel = p
    }

    private func attachMonitors() {
        outsideMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            // Jeśli klik trafił w naszą ikonę menu bar — pomiń (button sam zatoogluje)
            Task { @MainActor in
                guard let self = self else { return }
                // Sprawdź czy klik nie był na naszym panelu
                if let panel = self.panel, panel.isVisible {
                    let mouseLoc = NSEvent.mouseLocation
                    if !panel.frame.contains(mouseLoc) {
                        self.hide()
                    }
                }
            }
            _ = event
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            if event.keyCode == 53 {
                Task { @MainActor in self?.hide() }
                return nil
            }
            return event
        }
    }

    private func detachMonitors() {
        if let m = outsideMonitor { NSEvent.removeMonitor(m); outsideMonitor = nil }
        if let m = localMonitor { NSEvent.removeMonitor(m); localMonitor = nil }
    }
}
