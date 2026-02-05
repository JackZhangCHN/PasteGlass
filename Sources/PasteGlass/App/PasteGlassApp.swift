import SwiftUI
import SwiftData
import Carbon
import AppKit

@main
struct PasteGlassApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusBarItem: NSStatusItem!
    var popover: NSPopover!
    var historyStore: HistoryStore!
    var monitor: PasteboardMonitor!
    var hotkeyManager: HotkeyManager!
    private var anchorWindow: NSWindow?
    private var keyDownMonitor: Any?

    private let popoverSize = NSSize(width: 400, height: 600)

    func applicationDidFinishLaunching(_ notification: Notification) {
        historyStore = HistoryStore()
        monitor = PasteboardMonitor()
        hotkeyManager = HotkeyManager()

        monitor.startMonitoring(store: historyStore)

        hotkeyManager.registerRequest()
        hotkeyManager.onTrigger = { [weak self] in
            Task { @MainActor in
                self?.togglePopover(nil)
            }
        }

        let contentView = HistoryListView(store: historyStore)

        popover = NSPopover()
        popover.contentSize = popoverSize
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: contentView)

        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusBarItem.button {
            button.image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "PasteGlass")
            button.action = #selector(togglePopover(_:))
        }

        keyDownMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            if event.keyCode == 53, self.popover.isShown {
                Task { @MainActor in
                    self.closePopover()
                }
                return nil
            }
            return event
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleCloseNotification(_:)),
            name: .closePopover,
            object: nil
        )
    }

    @MainActor
    @objc func togglePopover(_ sender: AnyObject?) {
        if popover.isShown {
            closePopover()
            return
        }

        showPopoverAtMouseLocation()
    }

    @MainActor
    private func closePopover() {
        popover.performClose(nil)
        anchorWindow?.orderOut(nil)
    }

    @MainActor
    @objc private func handleCloseNotification(_ notification: Notification) {
        closePopover()
    }

    @MainActor
    private func showPopoverAtMouseLocation() {
        let mouse = NSEvent.mouseLocation
        let screen = screenForPoint(mouse) ?? NSScreen.main
        guard let screen else { return }

        let visibleFrame = screen.visibleFrame
        let desiredOrigin = CGPoint(
            x: mouse.x - popoverSize.width / 2,
            y: mouse.y - popoverSize.height / 2
        )

        let clampedOrigin = CGPoint(
            x: min(max(desiredOrigin.x, visibleFrame.minX), visibleFrame.maxX - popoverSize.width),
            y: min(max(desiredOrigin.y, visibleFrame.minY), visibleFrame.maxY - popoverSize.height)
        )

        let anchor = ensureAnchorWindow()
        anchor.setFrameOrigin(clampedOrigin)
        anchor.orderFront(nil)

        if let contentView = anchor.contentView {
            popover.show(relativeTo: contentView.bounds, of: contentView, preferredEdge: .maxY)
        }

        if let popWindow = popover.contentViewController?.view.window {
            popWindow.isOpaque = false
            popWindow.backgroundColor = .clear
            popWindow.setFrame(NSRect(origin: clampedOrigin, size: popoverSize), display: true)
            popWindow.makeKeyAndOrderFront(nil)
        }

        NSApp.activate(ignoringOtherApps: true)
    }

    @MainActor
    private func ensureAnchorWindow() -> NSWindow {
        if let anchorWindow { return anchorWindow }
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1, height: 1),
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.level = .statusBar
        window.collectionBehavior = [.transient, .canJoinAllSpaces, .ignoresCycle]
        window.contentView = NSView(frame: NSRect(x: 0, y: 0, width: 1, height: 1))
        anchorWindow = window
        return window
    }

    @MainActor
    private func screenForPoint(_ point: CGPoint) -> NSScreen? {
        return NSScreen.screens.first { $0.frame.contains(point) }
    }
}

extension Notification.Name {
    static let closePopover = Notification.Name("PasteGlassClosePopover")
}
